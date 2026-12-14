"""E6.3: black-box protocol tests of dpcc.LspServer.exe with the client profiles of
pytest-lsp. Every answer is checked against the capabilities of the profile; a
violation raises LspSpecificationWarning, which pytest.ini turns into an error.

One server per profile; the tests of a profile run in file order, the last one
shuts the server down."""

from __future__ import annotations

import asyncio
import warnings

import pytest
import pytest_asyncio
from lsprotocol import types as T
from pygls.protocol import default_converter
from pytest_lsp import LspSpecificationWarning

from corpus_support import all_cases, completion_items, uri_to_path
from lsp_support import (
    PROFILE_NAMES, PROJECT_DIR, cap, initialize, load_profile, start_client, stop_client, wait_until_ready,
)

# The four profiles of the plan, plus VS Code with labelDetailsSupport (the shipped
# VS Code snapshot predates it) to see labelDetails switched on.
PROFILES = PROFILE_NAMES + ["visual-studio-code+labelDetails"]
CASES = {case.path.stem: case for case in all_cases()}
TYPES_UNIT = PROJECT_DIR / "uGoldTypen.pas"


@pytest_asyncio.fixture(scope="module", loop_scope="session", params=PROFILES)
async def lsp(request):
    client = await start_client()
    try:
        await initialize(client, load_profile(request.param))
        client.ready_seconds = await wait_until_ready(client)
        for case in CASES.values():
            client.text_document_did_open(T.DidOpenTextDocumentParams(
                T.TextDocumentItem(uri=case.uri, language_id="pascal", version=1, text=case.text)))
        types_text = TYPES_UNIT.read_bytes().decode("utf-8-sig")
        client.text_document_did_open(T.DidOpenTextDocumentParams(
            T.TextDocumentItem(uri=TYPES_UNIT.as_uri(), language_id="pascal", version=1, text=types_text)))
        yield client
    finally:
        await stop_client(client)


async def ask(lsp, method: str, params):
    """Request for the functional tests: capability violations are recorded on the
    client but do not stop the test; the test_spec_* tests below raise them."""
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", LspSpecificationWarning)
        return await lsp.raw_request(method, params)


def at(stem: str, name: str) -> tuple[T.TextDocumentIdentifier, T.Position]:
    case = CASES[stem]
    cur = case.cursors[name]
    return T.TextDocumentIdentifier(uri=case.uri), T.Position(line=cur.line, character=cur.character)


async def completion(lsp, stem, name):
    doc, pos = at(stem, name)
    return await ask(lsp, "textDocument/completion", T.CompletionParams(doc, pos))


def markup_formats(caps, path) -> list[str]:
    return list(cap(caps, path) or ["plaintext"])


def expected_kind(formats: list[str]) -> str:
    return "markdown" if "markdown" in formats else "plaintext"


def doc_kind(value) -> str:
    """MarkupContent kind; a plain string counts as plaintext."""
    if isinstance(value, dict):
        return value.get("kind")
    return "plaintext"


# ---------------------------------------------------------------------------


async def test_initialize(lsp):
    assert not lsp.init_violations, lsp.init_violations
    caps = lsp.init_result["capabilities"]
    assert lsp.init_result.get("serverInfo", {}).get("name") == "dpcc"
    assert caps.get("positionEncoding", "utf-16") == "utf-16"
    assert caps["completionProvider"].get("resolveProvider") is True
    assert "." in caps["completionProvider"]["triggerCharacters"]
    assert {"(", ","} <= set(caps["signatureHelpProvider"]["triggerCharacters"])
    for provider in ("hoverProvider", "definitionProvider", "documentSymbolProvider"):
        assert caps.get(provider), provider
    # The own extensions only with initializationOptions.dpccExtensions.
    assert "dpcc" not in (caps.get("experimental") or {})


async def test_server_messages_follow_documentation(lsp):
    methods = [m["method"] for m in lsp.server_messages]
    caps = lsp.raw_caps
    # Documented: the server asks for its settings only if the client announces workspace.configuration.
    assert ("workspace/configuration" in methods) == bool(cap(caps, "workspace.configuration", False))
    # One .dproj in the folder: no question to the user.
    assert "window/showMessageRequest" not in methods
    # No own notifications without the opt-in.
    assert not [m for m in methods if m.startswith("dpcc/")], methods
    if not cap(caps, "window.workDoneProgress", False):
        assert "$/progress" not in methods


async def test_completion_after_dot(lsp):
    raw = await completion(lsp, "uCaseMembers", "record-dot")
    items = completion_items(raw)
    labels = [i["label"] for i in items]
    assert {"X", "Y", "Größe", "Laenge", "Verschieben"} <= set(labels), labels
    verschieben = next(i for i in items if i["label"] == "Verschieben")
    if cap(lsp.raw_caps, "textDocument.completion.completionItem.labelDetailsSupport", False):
        assert verschieben.get("labelDetails"), verschieben
    else:
        assert "labelDetails" not in verschieben


async def test_completion_kinds_of_declarations(lsp):
    """Global list with enum values, constants, records: kinds beyond 18 need a valueSet."""
    raw = await completion(lsp, "uCaseSignatures", "overload-open")
    labels = {i["label"] for i in completion_items(raw)}
    assert {"gfRot", "GoldStartSaldo", "TGoldPunkt", "TGoldFarbe"} <= labels


async def test_completion_resolve(lsp):
    if not cap(lsp.init_result, "capabilities.completionProvider.resolveProvider", False):
        pytest.skip("server does not announce completionItem/resolve")
    raw = await completion(lsp, "uCaseMembers", "class-dot")
    item = next(i for i in completion_items(raw) if i["label"] == "Einzahlen")
    structured = default_converter().structure(item, T.CompletionItem)
    resolved = await ask(lsp, "completionItem/resolve", structured)
    assert resolved["label"] == "Einzahlen"
    documentation = resolved.get("documentation")
    assert documentation, resolved
    formats = markup_formats(lsp.raw_caps, "textDocument.completion.completionItem.documentationFormat")
    assert doc_kind(documentation) == expected_kind(formats)
    text = documentation["value"] if isinstance(documentation, dict) else documentation
    assert "Adds an amount to the balance." in text


async def test_snippets_only_with_support(lsp):
    raw = await completion(lsp, "uCaseMembers", "postfix")
    items = completion_items(raw)
    snippets = [i for i in items if i.get("insertTextFormat") == 2]
    if cap(lsp.raw_caps, "textDocument.completion.completionItem.snippetSupport", False):
        assert [i["label"] for i in snippets] == ["tryf"], [i["label"] for i in items]
        assert "$0" in snippets[0]["textEdit"]["newText"]
    else:
        assert not snippets
        for item in items:
            text = (item.get("textEdit") or {}).get("newText", item.get("insertText", ""))
            assert "$0" not in text, item


async def test_hover_format(lsp):
    doc, pos = at("uCaseHoverDefinition", "type-name")
    raw = await ask(lsp, "textDocument/hover", T.HoverParams(doc, pos))
    assert raw is not None
    formats = markup_formats(lsp.raw_caps, "textDocument.hover.contentFormat")
    assert doc_kind(raw["contents"]) == expected_kind(formats)
    assert "TGoldKonto = class" in raw["contents"]["value"]
    if expected_kind(formats) == "plaintext":
        assert "```" not in raw["contents"]["value"]


async def test_hover_has_only_lsp_fields(lsp):
    doc, pos = at("uCaseHoverDefinition", "type-name")
    raw = await ask(lsp, "textDocument/hover", T.HoverParams(doc, pos))
    extra = sorted(set(raw) - {"contents", "range"})
    assert not extra, f"non-standard fields in the hover answer: {extra}"


async def test_signature_help(lsp):
    doc, pos = at("uCaseSignatures", "method-second")
    raw = await ask(lsp, "textDocument/signatureHelp", T.SignatureHelpParams(doc, pos))
    assert raw and raw["signatures"], raw
    sig = raw["signatures"][0]
    assert sig["label"] == "procedure Einzahlen(const ABetrag: Currency; const AText: string)"
    assert raw.get("activeParameter", sig.get("activeParameter")) == 1
    si = "textDocument.signatureHelp.signatureInformation"
    labels = []
    for par in sig["parameters"]:
        if isinstance(par["label"], list):
            assert cap(lsp.raw_caps, si + ".parameterInformation.labelOffsetSupport", False)
            start, end = par["label"]
            # offsets are UTF-16 units; the label is ASCII here
            labels.append(sig["label"][start:end])
        else:
            assert par["label"] in sig["label"]
            labels.append(par["label"])
    assert any("ABetrag" in x for x in labels) and any("AText" in x for x in labels), labels
    formats = markup_formats(lsp.raw_caps, si + ".documentationFormat")
    assert doc_kind(sig["documentation"]) == expected_kind(formats)
    assert doc_kind(sig["parameters"][0]["documentation"]) == expected_kind(formats)


async def test_definition(lsp):
    doc, pos = at("uCaseHoverDefinition", "type-name")
    raw = await ask(lsp, "textDocument/definition", T.DefinitionParams(doc, pos))
    locations = raw if isinstance(raw, list) else [raw]
    assert len(locations) == 1, raw
    loc = locations[0]
    uri = loc.get("uri") or loc.get("targetUri")
    rng = loc.get("range") or loc.get("targetSelectionRange")
    assert uri_to_path(uri).resolve() == TYPES_UNIT.resolve(), uri
    assert "%20" in uri  # the folder "Golden Corpus" has a space
    assert rng == {"start": {"line": 24, "character": 2}, "end": {"line": 24, "character": 12}}


async def test_document_symbols(lsp):
    doc = T.TextDocumentIdentifier(uri=TYPES_UNIT.as_uri())
    raw = await ask(lsp, "textDocument/documentSymbol", T.DocumentSymbolParams(doc))
    assert raw, raw
    hierarchical = cap(lsp.raw_caps, "textDocument.documentSymbol.hierarchicalDocumentSymbolSupport", False)
    names = []

    def walk(symbols, depth=0):
        for s in symbols:
            names.append(s["name"])
            if hierarchical:
                assert "selectionRange" in s and "location" not in s
            else:
                assert "location" in s and "children" not in s
                assert uri_to_path(s["location"]["uri"]).resolve() == TYPES_UNIT.resolve()
            walk(s.get("children", []) or [], depth + 1)

    walk(raw)
    assert {"TGoldPunkt", "TGoldKonto", "Einzahlen", "GoldSumme"} <= set(names), names
    if not hierarchical:
        einzahlen = [s for s in raw if s["name"] == "Einzahlen"]
        assert einzahlen and all(s.get("containerName") for s in einzahlen), einzahlen


async def test_utf16_columns(lsp):
    """Positions in requests and ranges in answers count UTF-16 code units, also for
    clients that prefer UTF-8 (Neovim)."""
    doc, pos = at("uCaseLocals", "local-clef")
    raw = await ask(lsp, "textDocument/definition", T.DefinitionParams(doc, pos))
    loc = (raw if isinstance(raw, list) else [raw])[0]
    rng = loc.get("range") or loc.get("targetSelectionRange")
    assert rng["start"] == {"line": 17, "character": 7}, rng  # "  {𝄞} " = 2 + 4 + 1 units

    doc, pos = at("uCaseUnicode", "clef-member")
    raw = await ask(lsp, "textDocument/hover", T.HoverParams(doc, pos))
    assert raw and "X: Integer" in raw["contents"]["value"], raw

    doc, pos = at("uCaseUnicode", "euro-member")
    raw = await ask(lsp, "textDocument/hover", T.HoverParams(doc, pos))
    assert raw and "Y: Integer" in raw["contents"]["value"], raw

    raw = await completion(lsp, "uCaseUnicode", "umlaut-postfix")
    tryf = [i for i in completion_items(raw) if i["label"] == "tryf"]
    if cap(lsp.raw_caps, "textDocument.completion.completionItem.snippetSupport", False):
        assert tryf, raw
    for item in tryf:
        rng = item["textEdit"].get("range") or item["textEdit"].get("replace")
        # "  Kontö.tr": the edit covers "Kontö.tr", 8 UTF-16 units (9 UTF-8 bytes)
        assert rng["start"]["character"] == 2 and rng["end"]["character"] == 10, rng


# ---------------------------------------------------------------------------
# Capability checks: here an LspSpecificationWarning is an error (pytest.ini).
# The checks are those of pytest-lsp plus the ones in lsp_support.check_result;
# they also run for the empty profile, which pytest-lsp itself leaves unchecked.
# ---------------------------------------------------------------------------

SPEC_COMPLETION_CURSORS = [
    ("uCaseMembers", "record-dot"), ("uCaseMembers", "class-dot"), ("uCaseMembers", "postfix"),
    ("uCaseMembers", "enum-assign"), ("uCaseMembers", "global-prefix"), ("uCaseSignatures", "overload-open"),
    ("uCaseUnicode", "umlaut-postfix"), ("uCaseLibrary", "stringlist-dot"),
]


async def test_spec_completion(lsp):
    for stem, name in SPEC_COMPLETION_CURSORS:
        doc, pos = at(stem, name)
        await lsp.raw_request("textDocument/completion", T.CompletionParams(doc, pos))


async def test_spec_completion_resolve(lsp):
    doc, pos = at("uCaseMembers", "class-dot")
    raw = await ask(lsp, "textDocument/completion", T.CompletionParams(doc, pos))
    converter = default_converter()
    for item in completion_items(raw)[:15]:
        await lsp.raw_request("completionItem/resolve", converter.structure(item, T.CompletionItem))


async def test_spec_hover(lsp):
    for stem, name in [("uCaseHoverDefinition", "type-name"), ("uCaseHoverDefinition", "method-call"),
                       ("uCaseLocals", "plain-local-first"), ("uCaseLibrary", "inttostr-name")]:
        doc, pos = at(stem, name)
        await lsp.raw_request("textDocument/hover", T.HoverParams(doc, pos))


async def test_spec_signature_help(lsp):
    for stem, name in [("uCaseSignatures", "overload-open"), ("uCaseSignatures", "method-second"),
                       ("uCaseLibrary", "inttostr-open")]:
        doc, pos = at(stem, name)
        await lsp.raw_request("textDocument/signatureHelp", T.SignatureHelpParams(doc, pos))


async def test_spec_definition(lsp):
    for stem, name in [("uCaseHoverDefinition", "type-name"), ("uCaseLocals", "local-clef"),
                       ("uCaseLibrary", "inttostr-name")]:
        doc, pos = at(stem, name)
        await lsp.raw_request("textDocument/definition", T.DefinitionParams(doc, pos))


async def test_spec_document_symbols(lsp):
    for uri in [TYPES_UNIT.as_uri(), CASES["uCaseMembers"].uri]:
        await lsp.raw_request("textDocument/documentSymbol", T.DocumentSymbolParams(T.TextDocumentIdentifier(uri)))


async def test_spec_server_messages(lsp):
    """Requests and notifications the server sent during the whole session."""
    assert not lsp.violations, "\n".join(lsp.violations)


async def test_shutdown_exit(lsp):
    server = lsp._server
    result = await lsp.protocol.send_request_async("shutdown", None)
    assert result is None
    lsp.exit(None)
    await asyncio.wait_for(server.wait(), 15)
    assert server.returncode == 0
