"""E6.4: golden corpus. Each cursor of each case is asked with the methods listed in
its JSON; the normalised answer must equal the stored one. Library answers are only
checked with "contains". The client is the VS Code profile of pytest-lsp."""

from __future__ import annotations

import difflib
import json

import pytest
import pytest_asyncio
from lsprotocol import types as T

from corpus_support import all_cases, contained, normalize, write_case_json
from lsp_support import initialize, load_profile, start_client, stop_client, wait_until_ready

# Capability checks belong to test_protocol.py; here only the answers count.
pytestmark = pytest.mark.filterwarnings("ignore::pytest_lsp.checks.LspSpecificationWarning")

GOLDEN_PROFILE = "visual-studio-code"
CASES = {case.path.stem: case for case in all_cases()}
PARAMS = [
    pytest.param(stem, name, method, id=f"{stem}-{name}-{method}")
    for stem, case in CASES.items()
    for name, cursor in case.cursors.items()
    for method in cursor.spec["requests"]
]


@pytest_asyncio.fixture(scope="module", loop_scope="session")
async def golden_client():
    client = await start_client()
    try:
        await initialize(client, load_profile(GOLDEN_PROFILE))
        await wait_until_ready(client)
        for case in CASES.values():
            client.text_document_did_open(T.DidOpenTextDocumentParams(
                T.TextDocumentItem(uri=case.uri, language_id="pascal", version=1, text=case.text)))
        yield client
    finally:
        await stop_client(client)


async def ask(client, method: str, uri: str, line: int, character: int):
    doc = T.TextDocumentIdentifier(uri=uri)
    pos = T.Position(line=line, character=character)
    if method == "completion":
        params = T.CompletionParams(doc, pos)
        lsp = "textDocument/completion"
    elif method == "hover":
        params, lsp = T.HoverParams(doc, pos), "textDocument/hover"
    elif method == "signatureHelp":
        params, lsp = T.SignatureHelpParams(doc, pos), "textDocument/signatureHelp"
    elif method == "definition":
        params, lsp = T.DefinitionParams(doc, pos), "textDocument/definition"
    else:
        raise ValueError(method)
    return await client.raw_request(lsp, params)


def _dump(value) -> list[str]:
    return json.dumps(value, ensure_ascii=False, indent=2).splitlines()


INCOMPLETE_DOT_UNIT = "\r\n".join([
    "unit uIncompleteDot;", "", "interface", "", "implementation", "", "uses", "  uGoldTypen;", "",
    "procedure Typing;", "var", "  P: TGoldPunkt;", "begin", "  P.", "end;", "",
    "procedure Later;", "var", "  Lokal: TGoldPunkt;", "  Zweite: TGoldPunkt;", "begin",
    "  Lokal.X := 1;", "  Zweite.Y := 2;", "end;", "", "end.", "",
])


async def test_incomplete_dot_does_not_disturb_later_routines(golden_client):
    """While the user types "P." in one routine, hover and definition of local
    variables in a later routine must stay right (they are right without the "P.")."""
    from lsp_support import CASES_DIR

    uri = (CASES_DIR / "uIncompleteDot.pas").as_uri()  # not on disk
    golden_client.text_document_did_open(T.DidOpenTextDocumentParams(
        T.TextDocumentItem(uri=uri, language_id="pascal", version=1, text=INCOMPLETE_DOT_UNIT)))
    lines = INCOMPLETE_DOT_UNIT.split("\r\n")
    found = {}
    for name, line_text in [("Lokal", "  Lokal.X := 1;"), ("Zweite", "  Zweite.Y := 2;")]:
        line = lines.index(line_text)
        doc, pos = T.TextDocumentIdentifier(uri=uri), T.Position(line=line, character=3)
        hover = await golden_client.raw_request("textDocument/hover", T.HoverParams(doc, pos))
        definition = await golden_client.raw_request("textDocument/definition", T.DefinitionParams(doc, pos))
        found[name] = (hover["contents"]["value"] if hover else None,
                       [d["range"]["start"]["line"] for d in definition or []])
    assert found == {
        "Lokal": ("```pascal\nLokal: TGoldPunkt;\n```", [lines.index("  Lokal: TGoldPunkt;")]),
        "Zweite": ("```pascal\nZweite: TGoldPunkt;\n```", [lines.index("  Zweite: TGoldPunkt;")]),
    }


@pytest.mark.parametrize(("stem", "name", "method"), PARAMS)
async def test_golden(golden_client, update_golden, stem, name, method):
    case = CASES[stem]
    cursor = case.cursors[name]
    raw = await ask(golden_client, method, case.uri, cursor.line, cursor.character)

    contains = cursor.spec.get("contains", {}).get(method, [])
    if contains:
        found = contained(method, raw)
        if method == "hover":
            missing = [c for c in contains if not any(c in text for text in found)]
        else:
            missing = [c for c in contains if c not in found]
        assert not missing, f"{stem} {name} {method}: missing {missing}; got {found[:40]}"

    golden = cursor.spec.get("golden", True)  # true, false or a list of methods
    if golden is False or (isinstance(golden, list) and method not in golden):
        return
    actual = normalize(method, raw)
    expected_all = cursor.spec.setdefault("expected", {})
    if update_golden:
        expected_all[method] = actual
        write_case_json(case)
        return
    assert method in expected_all, f"{stem} {name}: no expected {method}; run with --update-golden"
    expected = expected_all[method]
    if actual != expected:
        diff = "\n".join(difflib.unified_diff(_dump(expected), _dump(actual), "expected", "actual", lineterm="", n=2))
        pytest.fail(f"{stem} {name} {method} differs from the golden answer:\n{diff[:6000]}")
