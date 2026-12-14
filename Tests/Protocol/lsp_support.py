"""Shared support for the protocol tests: server command, client profiles, a test
client that keeps the raw JSON of every answer and checks it against the client's
capabilities, and the wait for a ready index."""

from __future__ import annotations

import asyncio
import copy
import itertools
import json
import os
import pathlib
import time
import warnings
from importlib import resources
from typing import Any

from lsprotocol import types as T
from packaging.version import parse as parse_version
from pygls.protocol import LanguageServerProtocol, default_converter
from pytest_lsp import LanguageClient, LanguageClientProtocol, LspSpecificationWarning
from pytest_lsp.checks import RESULT_CHECKS, PARAMS_CHECKS
from pytest_lsp.client import register_lsp_features

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parent.parent
CORPUS = HERE / "corpus"
PROJECT_DIR = CORPUS / "Golden Corpus"
CASES_DIR = PROJECT_DIR / "cases"

DEFAULT_SERVER = REPO / "Output" / "Win64" / "Debug" / "Bin" / "dpcc.LspServer.exe"
DEFAULT_CACHE = HERE / ".cache" / "tests"

# Seconds to wait for the index; the first run with an empty cache reads the whole library.
READY_TIMEOUT = float(os.environ.get("DPCC_TEST_READY_TIMEOUT", "900"))
# Seconds for one request.
REQUEST_TIMEOUT = float(os.environ.get("DPCC_TEST_REQUEST_TIMEOUT", "60"))


def server_path() -> pathlib.Path:
    return pathlib.Path(os.environ.get("DPCC_TEST_SERVER", str(DEFAULT_SERVER))).resolve()


def cache_root() -> pathlib.Path:
    return pathlib.Path(os.environ.get("DPCC_TEST_CACHE", str(DEFAULT_CACHE))).resolve()


def server_command(cache: pathlib.Path | None = None) -> list[str]:
    cache = cache or cache_root()
    cache.mkdir(parents=True, exist_ok=True)
    return [str(server_path()), "--cache-root", str(cache), "--log-level", "info"]


# ---------------------------------------------------------------------------
# Client profiles
# ---------------------------------------------------------------------------

PROFILE_NAMES = ["visual-studio-code", "neovim", "emacs", "empty"]


def load_profile(name: str) -> dict[str, Any]:
    """Return {"name", "version", "clientInfo", "capabilities"} for a profile.

    The named profiles are the newest snapshot shipped with pytest-lsp; "empty" has
    empty capabilities. "visual-studio-code+labelDetails" adds labelDetailsSupport to
    the VS Code snapshot (it predates that capability)."""
    if name == "empty":
        return {
            "name": "empty",
            "version": "-",
            "clientInfo": {"name": "pytest-lsp (empty capabilities)", "version": "1"},
            "capabilities": {},
        }
    base = name.split("+")[0]
    stem = base.replace("-", "_")
    candidates = {}
    for res in resources.files("pytest_lsp.clients").iterdir():
        fname = pathlib.Path(str(res)).name
        if not fname.endswith(".json"):
            continue
        cname, version = fname[: -len(".json")].split("_v")
        if cname == stem:
            candidates[version] = res
    if not candidates:
        raise ValueError(f"no capabilities for {name!r}")
    version = sorted(candidates, key=parse_version, reverse=True)[0]
    data = json.loads(candidates[version].read_text(encoding="utf-8"))
    profile = {
        "name": name,
        "version": version,
        "clientInfo": data["clientInfo"],
        "capabilities": data["capabilities"],
    }
    if name == "visual-studio-code+labelDetails":
        item = profile["capabilities"]["textDocument"]["completion"]["completionItem"]
        item["labelDetailsSupport"] = True
    return profile


def cap(caps: dict[str, Any] | None, path: str, default: Any = None) -> Any:
    """Read a capability from the raw dict, e.g. cap(c, "textDocument.hover.contentFormat")."""
    node: Any = caps or {}
    for part in path.split("."):
        if not isinstance(node, dict) or part not in node:
            return default
        node = node[part]
    return node


# ---------------------------------------------------------------------------
# Checks against the client's capabilities (raw JSON)
# ---------------------------------------------------------------------------

DEFAULT_COMPLETION_KINDS = set(range(1, 19))  # Text .. Reference (LSP 3.17)
DEFAULT_SYMBOL_KINDS = set(range(1, 19))  # File .. Array (LSP 3.17)


def _formats(caps, path) -> list[str]:
    value = cap(caps, path)
    return list(value) if value else ["plaintext"]


def _markup_kind(value) -> str | None:
    if isinstance(value, dict) and "kind" in value:
        return value["kind"]
    return None


def check_completion_item(caps: dict, item: dict, where: str) -> list[str]:
    out = []
    ci = "textDocument.completion.completionItem"
    label = item.get("label")
    if item.get("insertTextFormat") == 2 and not cap(caps, ci + ".snippetSupport", False):
        out.append(f"{where}: snippet item {label!r} although the client has no snippetSupport")
    if "labelDetails" in item and not cap(caps, ci + ".labelDetailsSupport", False):
        out.append(f"{where}: labelDetails on {label!r} although the client has no labelDetailsSupport")
    if item.get("commitCharacters") and not cap(caps, ci + ".commitCharactersSupport", False):
        out.append(f"{where}: commitCharacters on {label!r} without commitCharactersSupport")
    edit = item.get("textEdit")
    if isinstance(edit, dict) and "insert" in edit and not cap(caps, ci + ".insertReplaceSupport", False):
        out.append(f"{where}: InsertReplaceEdit on {label!r} without insertReplaceSupport")
    if "insertTextMode" in item:
        modes = cap(caps, ci + ".insertTextModeSupport.valueSet", [])
        if item["insertTextMode"] not in modes:
            out.append(f"{where}: insertTextMode {item['insertTextMode']} on {label!r} not in {modes}")
    if item.get("tags") and not cap(caps, ci + ".tagSupport", None):
        out.append(f"{where}: tags on {label!r} without tagSupport")
    if item.get("deprecated") and not cap(caps, ci + ".deprecatedSupport", False):
        out.append(f"{where}: deprecated on {label!r} without deprecatedSupport")
    if item.get("preselect") and not cap(caps, ci + ".preselectSupport", False):
        out.append(f"{where}: preselect on {label!r} without preselectSupport")
    kind = _markup_kind(item.get("documentation"))
    if kind is not None and kind not in _formats(caps, ci + ".documentationFormat"):
        out.append(f"{where}: documentation of {label!r} as {kind!r}, client accepts "
                   f"{_formats(caps, ci + '.documentationFormat')}")
    if "kind" in item:
        kinds = set(cap(caps, "textDocument.completion.completionItemKind.valueSet", []) or DEFAULT_COMPLETION_KINDS)
        if item["kind"] not in kinds:
            out.append(f"{where}: CompletionItemKind {item['kind']} on {label!r} outside the client's "
                       f"set (no valueSet means 1..18)")
    return out


def check_result(caps: dict, method: str, result: Any) -> list[str]:
    """Return the violations of a result against the client's capabilities."""
    out: list[str] = []
    if result is None:
        return out
    if method == "initialize":
        enc = cap(result, "capabilities.positionEncoding")
        offered = cap(caps, "general.positionEncodings")
        if enc is not None:
            allowed = offered or ["utf-16"]
            if enc not in allowed:
                out.append(f"initialize: positionEncoding {enc!r} not offered by the client ({allowed})")
    elif method in ("textDocument/completion", "completionItem/resolve"):
        if method == "completionItem/resolve":
            items = [result]
        elif isinstance(result, list):
            items = result
        else:
            items = result.get("items", [])
            defaults = result.get("itemDefaults")
            if defaults:
                allowed = cap(caps, "textDocument.completion.completionList.itemDefaults", [])
                for key in defaults:
                    if key not in allowed:
                        out.append(f"{method}: itemDefaults.{key} not announced by the client")
        for item in items:
            out.extend(check_completion_item(caps, item, method))
    elif method == "textDocument/hover":
        kind = _markup_kind(result.get("contents"))
        formats = _formats(caps, "textDocument.hover.contentFormat")
        if kind is not None and kind not in formats:
            out.append(f"hover: contents as {kind!r}, client accepts {formats}")
    elif method == "textDocument/signatureHelp":
        si = "textDocument.signatureHelp.signatureInformation"
        formats = _formats(caps, si + ".documentationFormat")
        for sig in result.get("signatures", []):
            kind = _markup_kind(sig.get("documentation"))
            if kind is not None and kind not in formats:
                out.append(f"signatureHelp: documentation as {kind!r}, client accepts {formats}")
            if "activeParameter" in sig:
                if not cap(caps, si + ".activeParameterSupport", False):
                    out.append("signatureHelp: SignatureInformation.activeParameter without activeParameterSupport")
                elif sig["activeParameter"] is None and not cap(caps, si + ".noActiveParameterSupport", False):
                    out.append("signatureHelp: SignatureInformation.activeParameter null without "
                               "noActiveParameterSupport")
            for par in sig.get("parameters", []) or []:
                if isinstance(par.get("label"), list) and not cap(caps, si + ".parameterInformation.labelOffsetSupport", False):
                    out.append("signatureHelp: parameter label as offsets without labelOffsetSupport")
                kind = _markup_kind(par.get("documentation"))
                if kind is not None and kind not in formats:
                    out.append(f"signatureHelp: parameter documentation as {kind!r}, client accepts {formats}")
    elif method in ("textDocument/definition", "textDocument/declaration", "textDocument/typeDefinition"):
        links = result if isinstance(result, list) else [result]
        short = method.split("/")[1]
        for link in links:
            if isinstance(link, dict) and "targetUri" in link and not cap(caps, f"textDocument.{short}.linkSupport", False):
                out.append(f"{method}: LocationLink without linkSupport")
    elif method == "textDocument/documentSymbol":
        kinds = set(cap(caps, "textDocument.documentSymbol.symbolKind.valueSet", []) or DEFAULT_SYMBOL_KINDS)
        hierarchical = cap(caps, "textDocument.documentSymbol.hierarchicalDocumentSymbolSupport", False)

        def walk(symbols):
            for s in symbols:
                if "selectionRange" in s and not hierarchical:
                    out.append("documentSymbol: DocumentSymbol[] without hierarchicalDocumentSymbolSupport")
                if s.get("kind") not in kinds:
                    out.append(f"documentSymbol: SymbolKind {s.get('kind')} on {s.get('name')!r} outside the "
                               f"client's set (no valueSet means 1..18)")
                if s.get("tags") and not cap(caps, "textDocument.documentSymbol.tagSupport", None):
                    out.append(f"documentSymbol: tags on {s.get('name')!r} without tagSupport")
                walk(s.get("children", []) or [])

        walk(result)
    return sorted(set(out))


DYNAMIC_REGISTRATION_PATHS = {
    "workspace/didChangeWatchedFiles": "workspace.didChangeWatchedFiles.dynamicRegistration",
    "workspace/didChangeConfiguration": "workspace.didChangeConfiguration.dynamicRegistration",
    "workspace/executeCommand": "workspace.executeCommand.dynamicRegistration",
    "workspace/symbol": "workspace.symbol.dynamicRegistration",
}


def check_server_message(caps: dict, method: str, params: Any) -> list[str]:
    """Return violations of a request or notification the server sent to the client."""
    out = []
    if method == "client/registerCapability":
        for reg in (params or {}).get("registrations", []):
            m = reg.get("method", "")
            path = DYNAMIC_REGISTRATION_PATHS.get(m)
            if path is None and m.startswith("textDocument/"):
                path = "textDocument." + m.split("/")[1] + ".dynamicRegistration"
            if path is None or not cap(caps, path, False):
                out.append(f"client/registerCapability for {m!r} although the client did not announce "
                           f"{path or 'dynamic registration'}")
    elif method == "window/workDoneProgress/create":
        if not cap(caps, "window.workDoneProgress", False):
            out.append("window/workDoneProgress/create without window.workDoneProgress")
    elif method == "$/progress":
        if not cap(caps, "window.workDoneProgress", False):
            out.append("$/progress (server-initiated) without window.workDoneProgress")
    elif method == "workspace/configuration":
        if not cap(caps, "workspace.configuration", False):
            out.append("workspace/configuration although the client did not announce it")
    elif method == "workspace/workspaceFolders":
        if not cap(caps, "workspace.workspaceFolders", False):
            out.append("workspace/workspaceFolders although the client did not announce it")
    elif method == "window/showDocument":
        if not cap(caps, "window.showDocument.support", False):
            out.append("window/showDocument although the client did not announce it")
    elif method in ("workspace/semanticTokens/refresh", "workspace/inlayHint/refresh",
                    "workspace/codeLens/refresh", "workspace/diagnostic/refresh"):
        part = method.split("/")[1]
        if not cap(caps, f"workspace.{part}.refreshSupport", False):
            out.append(f"{method} without refreshSupport")
    return out


# ---------------------------------------------------------------------------
# Test client
# ---------------------------------------------------------------------------

_ids = itertools.count(1)


class DpccProtocol(LanguageClientProtocol):
    """Keeps the raw JSON of answers and of server requests, and runs the checks."""

    def structure_message(self, data):
        if isinstance(data, dict) and "jsonrpc" in data:
            client = self._server
            if "method" in data:
                client.server_messages.append(copy.deepcopy(data))
                for v in check_server_message(client.raw_caps, data["method"], data.get("params")):
                    client.violations.append(v)
            elif "id" in data:
                client.raw_results[str(data["id"])] = copy.deepcopy(data)
        return super().structure_message(data)

    def _handle_request(self, msg_id, method_name, params):
        # pytest-lsp's own params checks emit LspSpecificationWarning inside the
        # message loop, where an exception would be lost; record them instead.
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            caps = self._server.capabilities
            checker = PARAMS_CHECKS.get(method_name)
            if checker is not None and caps is not None:
                try:
                    checker(caps, params)
                except AssertionError as e:
                    self._server.violations.append(str(e))
        for w in caught:
            self._server.violations.append(str(w.message))
        return LanguageServerProtocol._handle_request(self, msg_id, method_name, params)

    def _handle_notification(self, method_name, params):
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            super()._handle_notification(method_name, params)
        for w in caught:
            if issubclass(w.category, LspSpecificationWarning):
                self._server.violations.append(str(w.message))

    async def send_request_async(self, method, params=None, msg_id=None):
        client = self._server
        msg_id = msg_id or f"t{next(_ids)}"
        started = time.perf_counter()
        result = await asyncio.wait_for(
            LanguageServerProtocol.send_request_async(self, method, params, msg_id), REQUEST_TIMEOUT
        )
        client.last_elapsed = time.perf_counter() - started
        raw = client.raw_results.pop(str(msg_id), {})
        client.last_raw = raw.get("result")
        problems = check_result(client.raw_caps, method, client.last_raw)
        # pytest-lsp's own result checks; it skips them for empty capabilities,
        # so they are called here directly for every profile.
        checker = RESULT_CHECKS.get(method)
        if checker is not None and client.capabilities is not None and result is not None:
            try:
                checker(client.capabilities, result)
            except AssertionError as e:
                problems.append(str(e))
        if problems:
            client.result_violations.extend(problems)
            shown = "\n  ".join(problems[:20]) + (f"\n  ... {len(problems) - 20} more" if len(problems) > 20 else "")
            warnings.warn(f"{method} ({len(problems)} problems):\n  {shown}", LspSpecificationWarning, stacklevel=2)
        return result


class DpccClient(LanguageClient):
    def __init__(self, *args, **kwargs):
        kwargs.setdefault("protocol_cls", DpccProtocol)
        super().__init__(*args, **kwargs)
        self.raw_caps: dict[str, Any] = {}
        self.raw_results: dict[str, Any] = {}
        self.last_raw: Any = None
        self.last_elapsed: float = 0.0
        self.server_messages: list[dict] = []
        self.violations: list[str] = []
        self.result_violations: list[str] = []
        self.init_violations: list[str] = []
        self.registrations: list[dict] = []
        self.message_requests: list[Any] = []
        self.init_result: dict | None = None
        self.profile: dict | None = None

    async def raw_request(self, method: str, params: Any) -> Any:
        """Send a request and return the raw JSON result."""
        await self.protocol.send_request_async(method, params)
        return self.last_raw


def make_client() -> DpccClient:
    client = DpccClient(converter_factory=default_converter)
    register_lsp_features(client)

    @client.feature("client/registerCapability")
    def _register(c: DpccClient, params):
        c.registrations.append(params)
        return None

    @client.feature("client/unregisterCapability")
    def _unregister(c: DpccClient, params):
        return None

    @client.feature("window/showMessageRequest")
    def _show_message_request(c: DpccClient, params):
        c.message_requests.append(params)
        return None

    @client.feature("workspace/workspaceFolders")
    def _folders(c: DpccClient, params):
        return [T.WorkspaceFolder(uri=PROJECT_DIR.as_uri(), name=PROJECT_DIR.name)]

    return client


async def start_client(cache: pathlib.Path | None = None) -> DpccClient:
    client = make_client()
    await client.start_io(*server_command(cache))
    return client


async def initialize(client: DpccClient, profile: dict, init_options: Any = None) -> dict:
    client.profile = profile
    client.raw_caps = profile["capabilities"]
    converter = default_converter()
    caps = converter.structure(profile["capabilities"], T.ClientCapabilities)
    params = T.InitializeParams(
        capabilities=caps,
        client_info=T.ClientInfo(**profile["clientInfo"]),
        root_uri=PROJECT_DIR.as_uri(),
        root_path=str(PROJECT_DIR),
        workspace_folders=[T.WorkspaceFolder(uri=PROJECT_DIR.as_uri(), name=PROJECT_DIR.name)],
        initialization_options=init_options,
        locale="en",
    )
    with warnings.catch_warnings(record=True) as caught:
        warnings.simplefilter("always")
        await client.initialize_session(params)
    client.init_violations = [str(w.message) for w in caught if issubclass(w.category, LspSpecificationWarning)]
    client.init_result = client.last_raw
    return client.init_result


async def stop_client(client: DpccClient, timeout: float = 20.0) -> int | None:
    """Shut the server down; terminate only our own process if it does not exit."""
    server = client._server
    try:
        if server is not None and server.returncode is None and client.error is None:
            await asyncio.wait_for(client.shutdown_session(), timeout)
    except Exception:
        pass
    if server is not None and server.returncode is None:
        server.terminate()
        try:
            await asyncio.wait_for(server.wait(), timeout)
        except asyncio.TimeoutError:
            server.kill()
            await server.wait()
    try:
        await asyncio.wait_for(client.stop(), timeout)
    except Exception:
        pass
    return server.returncode if server is not None else None


# ---------------------------------------------------------------------------
# Readiness
# ---------------------------------------------------------------------------

READY_PROBE_TEXT = "\r\n".join([
    "unit uReadyProbe;",
    "",
    "interface",
    "",
    "implementation",
    "",
    "uses",
    "  System.SysUtils, uGoldTypen;",
    "",
    "procedure Members;",
    "var",
    "  K: TGoldSparKonto;",
    "begin",
    "  K.",
    "end;",
    "",
    "procedure Signature;",
    "begin",
    "  IntToStr(",
    "end;",
    "",
    "end.",
    "",
])


def _progress_ended(client: DpccClient) -> bool:
    return any(
        any(isinstance(v, T.WorkDoneProgressEnd) for v in values)
        for values in client.progress_reports.values()
    )


async def wait_until_ready(client: DpccClient, timeout: float = READY_TIMEOUT) -> float:
    """Wait until the index answers for the corpus and the RTL; return seconds waited.

    With window.workDoneProgress the end of the index progress is awaited first.
    Then (for every profile) a probe document is asked until member completion of a
    corpus class includes an inherited TObject member and IntToStr has a signature."""
    started = time.perf_counter()
    deadline = started + timeout
    if cap(client.raw_caps, "window.workDoneProgress", False):
        while not _progress_ended(client):
            if time.perf_counter() > deadline:
                raise TimeoutError("no end of the index progress")
            await asyncio.sleep(0.2)
    uri = (CASES_DIR / "uReadyProbe.pas").as_uri()
    client.text_document_did_open(T.DidOpenTextDocumentParams(
        T.TextDocumentItem(uri=uri, language_id="pascal", version=1, text=READY_PROBE_TEXT)))
    doc = T.TextDocumentIdentifier(uri=uri)
    try:
        while True:
            labels = set()
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                await client.raw_request("textDocument/completion", T.CompletionParams(doc, T.Position(13, 4)))
                raw = client.last_raw
                items = raw if isinstance(raw, list) else (raw or {}).get("items", [])
                labels = {i.get("label") for i in items}
                await client.raw_request("textDocument/signatureHelp", T.SignatureHelpParams(doc, T.Position(18, 11)))
                sig = client.last_raw
            if {"Einzahlen", "Verzinsen", "ClassName"} <= labels and sig and sig.get("signatures"):
                return time.perf_counter() - started
            if time.perf_counter() > deadline:
                raise TimeoutError(f"index not ready after {timeout} s (labels: {sorted(labels)[:10]})")
            await asyncio.sleep(0.5)
    finally:
        client.text_document_did_close(T.DidCloseTextDocumentParams(doc))
