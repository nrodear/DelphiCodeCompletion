"""E7: what the editors of the configuration templates send differently from VS Code.

Read from the sources of the editors (see docs/*/editors.md), not recorded:

* languageId: Qt Creator sends an empty one for Pascal, Emacs sends "opascal" for
  opascal-mode unless the template sets it, other clients may send "delphi".
* workspace: NppLspClient sends "workspaceFolders": null and the folder of the file
  as rootUri; a client without a project sends no root at all; Helix 25.07.1 knows no
  patterns in "roots" and sends a folder above the project.

Every test starts its own server; no two of them run at the same time, except in the
test of the second instance."""

from __future__ import annotations

import asyncio
import time
import warnings

import pytest
from lsprotocol import types as T
from pygls.protocol import default_converter

from corpus_support import all_cases, completion_items
from lsp_support import (
    CASES_DIR, CORPUS, PROJECT_DIR, load_profile, start_client, stop_client, wait_until_ready,
)

CASE = {case.path.stem: case for case in all_cases()}["uCaseMembers"]
MEMBERS = {"X", "Y", "Größe", "Laenge", "Verschieben"}
# Seconds until the project of the opened file must answer.
ROOT_TIMEOUT = 60.0
# The first instance needs well under a second with a warm cache.
SECOND_INSTANCE_SECONDS = 30.0


async def members_after_dot(client, language_id: str) -> set[str]:
    cur = CASE.cursors["record-dot"]
    doc = T.TextDocumentIdentifier(uri=CASE.uri)
    client.text_document_did_open(T.DidOpenTextDocumentParams(
        T.TextDocumentItem(uri=CASE.uri, language_id=language_id, version=1, text=CASE.text)))
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            raw = await client.raw_request(
                "textDocument/completion", T.CompletionParams(doc, T.Position(cur.line, cur.character)))
        return {item["label"] for item in completion_items(raw)}
    finally:
        client.text_document_did_close(T.DidCloseTextDocumentParams(doc))


async def start(**roots):
    """Own server with the empty profile; roots as in InitializeParams."""
    profile = load_profile("empty")
    client = await start_client()
    client.profile = profile
    client.raw_caps = profile["capabilities"]
    caps = default_converter().structure(profile["capabilities"], T.ClientCapabilities)
    params = T.InitializeParams(
        capabilities=caps, client_info=T.ClientInfo(**profile["clientInfo"]), locale="en", **roots)
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        await client.initialize_session(params)
    return client


async def test_language_id_does_not_matter():
    """The server goes by the file, not by the languageId."""
    client = await start(root_uri=PROJECT_DIR.as_uri())
    try:
        await wait_until_ready(client)
        for language_id in ["", "opascal", "objectpascal", "delphi", "plaintext"]:
            assert MEMBERS <= await members_after_dot(client, language_id), repr(language_id)
    finally:
        await stop_client(client)


ROOTS = {
    # NppLspClient without "Folder as Workspace": the folder of the file, below the project.
    "folder-of-the-file": dict(root_uri=CASES_DIR.as_uri(), root_path=str(CASES_DIR), workspace_folders=None),
    # A client without a project.
    "no-root": dict(root_uri=None, root_path=None, workspace_folders=None),
    # Helix 25.07.1 (no patterns in "roots"): a folder above the project.
    "folder-above": dict(root_uri=CORPUS.as_uri(), root_path=str(CORPUS),
                         workspace_folders=[T.WorkspaceFolder(uri=CORPUS.as_uri(), name=CORPUS.name)]),
    # rootUri only, as old clients send it.
    "root-uri-only": dict(root_uri=PROJECT_DIR.as_uri(), root_path=None, workspace_folders=None),
}


@pytest.mark.parametrize("root", list(ROOTS))
async def test_project_is_found_from_the_file(root):
    """Whatever the client names as workspace: the .dproj beside or above the opened
    file is loaded, so members of a type of another unit of the project are known."""
    client = await start(**ROOTS[root])
    doc = T.TextDocumentIdentifier(uri=CASE.uri)
    try:
        # An editor keeps the file open; without a workspace the server goes by the open files.
        client.text_document_did_open(T.DidOpenTextDocumentParams(
            T.TextDocumentItem(uri=CASE.uri, language_id="pascal", version=1, text=CASE.text)))
        cur = CASE.cursors["record-dot"]
        deadline = time.perf_counter() + ROOT_TIMEOUT
        while True:
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                raw = await client.raw_request(
                    "textDocument/completion", T.CompletionParams(doc, T.Position(cur.line, cur.character)))
            labels = {item["label"] for item in completion_items(raw)}
            if MEMBERS <= labels:
                break
            assert time.perf_counter() < deadline, f"no members after {ROOT_TIMEOUT} s: {sorted(labels)[:10]}"
            await asyncio.sleep(0.5)
    finally:
        await stop_client(client)


async def test_second_instance_does_not_wait_for_an_idle_first():
    """Two servers on the same project and cache (two windows of an editor): the first
    has finished its index and holds the cache; the second must not wait for it."""
    first = await start(root_uri=PROJECT_DIR.as_uri())
    try:
        await wait_until_ready(first)
        second = await start(root_uri=PROJECT_DIR.as_uri())
        try:
            waited = await wait_until_ready(second)
            assert waited < SECOND_INSTANCE_SECONDS, f"second instance ready after {waited:.0f} s"
        finally:
            await stop_client(second)
    finally:
        await stop_client(first)
