# Protocol tests for dpcc.LspServer.exe

Black-box tests of the finished server over stdio, written in Python with
[pytest-lsp](https://lsp-devtools.readthedocs.io/en/latest/). They need no Delphi compiler: the server runs as a
subprocess, as a real editor would start it. The server itself needs a Delphi installation on the machine for the
library (RTL); without one the library cases fail.

- `test_protocol.py`: the server against the client profiles of pytest-lsp (VS Code, Neovim, Emacs, empty
  capabilities). Every answer is checked against what the profile announces.
- `test_golden.py`: the golden corpus, the answers of the server at fixed cursor positions.
- `latency.py`: latency per method, cold and warm.

## Set up

Python 3.12 on Windows. From this folder:

```
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
```

## Run the tests

```
.venv\Scripts\python -m pytest
```

| Environment variable | Meaning |
|---|---|
| `DPCC_TEST_SERVER` | path of `dpcc.LspServer.exe`; default `Output\Win64\Debug\Bin\dpcc.LspServer.exe` of the repository |
| `DPCC_TEST_CACHE` | cache folder of the server (`--cache-root`); default `.cache\tests` here |
| `DPCC_TEST_READY_TIMEOUT` | seconds to wait for the index; default 900 |
| `DPCC_TEST_REQUEST_TIMEOUT` | seconds for one request; default 60 |

The tests never use the caches under `%LOCALAPPDATA%`. The first run on an empty cache reads the whole library
(about two minutes); later runs take some 20 seconds. The tests wait until the index answers instead of sleeping:
with `window.workDoneProgress` for the end of the index progress, then (for every profile) until a probe document
gets the inherited `TObject` members and the signature of `IntToStr`.

Useful options: `-k neovim` (one profile), `-k golden` (only the corpus), `-rxX` (list the expected failures).
The log of the server lies in the cache folder under `Logs\LspServer\`.

### Profiles

pytest-lsp 1.0.1 ships these snapshots; the tests take the newest of each:

| Profile | Snapshot | Notes |
|---|---|---|
| `visual-studio-code` | VS Code 1.65.2 | markdown, snippets, insert/replace edits; no `labelDetailsSupport`, no `positionEncodings` |
| `neovim` | Neovim 0.11.0 | prefers UTF-8 in `positionEncodings`; the server answers in UTF-16 |
| `emacs` | Emacs 29.1 (eglot) | no `completionItemKind.valueSet`, no `documentationFormat` for completion and signature help |
| `empty` | empty capabilities | everything at its default |
| `visual-studio-code+labelDetails` | VS Code 1.65.2 plus `labelDetailsSupport` | to see `labelDetails` switched on |

`pytest.ini` turns `LspSpecificationWarning` into an error. pytest-lsp checks completion items (snippets,
documentation format, commit characters) and the requests of the server (`window/workDoneProgress/create`,
`workspace/configuration`). `lsp_support.check_result` adds checks for `labelDetails`, insert/replace edits, tags,
completion and symbol kinds, hover and signature help formats, label offsets, `LocationLink`, hierarchical symbols,
`positionEncoding` and dynamic registration. pytest-lsp skips its checks for empty capabilities; here they run for
every profile.

The functional tests (`test_completion_*`, `test_hover_*`, …) record such violations without stopping; the
`test_spec_*` tests raise them.

### Known findings

`findings.py` lists the known deviations of the server as `(test, profile) -> reason`. Those tests are marked as
expected failures with `strict=True`: when the server is repaired, the test passes, pytest reports it as a failure
(XPASS), and the entry must be removed.

## Golden corpus

`corpus\Golden Corpus\` is a small Delphi project (`GoldenCorpus.dproj`, `uGoldTypen.pas`). The folder name has a
space on purpose. The cases in `cases\` use the types of `uGoldTypen`, so the expected answers do not depend on the
installed Delphi version; cases against the library (`uCaseLibrary.pas`) only check that certain entries are
contained.

A case is a pair:

- `uCaseX.pas`: source with cursor markers `{|name}`. A marker is a Pascal comment, so the file stays valid on
  disk. The test removes it before `didOpen`; its place is the cursor. Columns count UTF-16 code units.
- `uCaseX.json`: per marker the requests (`completion`, `hover`, `signatureHelp`, `definition`), optional
  `contains` (strings that must be in the answer: labels, signature labels, hover text, definition targets) and
  `golden` (`false`, or a list of the methods to compare). `expected` holds the stored answers.

The stored answers are normalised:

- completion: `isIncomplete` and per item `label`, `kind`, `detail`, `sortText`, `filterText`, `insertText`,
  `insertTextFormat`, `textEdit`, `labelDetails`, `additionalTextEdits`, without `data`. Items from the library are
  left out. If a list holds library items, their number shifts the `sortText` of the corpus items; then
  `sortOrder` (the rank among the corpus items) replaces `sortText`.
- hover: `contents` and `range` only.
- signature help: the whole answer.
- definition: per location the target as `corpus:<path>` or `library:<file name>` and the range.

The golden answers come from the VS Code profile.

Corpus sources are UTF-8 with BOM and CRLF; the test reads them byte for byte and refuses anything else. The JSON
files are UTF-8 without BOM, LF.

### Renew the expected answers

```
.venv\Scripts\python -m pytest test_golden.py --update-golden
```

(or `DPCC_UPDATE_GOLDEN=1`). This overwrites `expected` with the current answers of the server; `requests`,
`contains` and `golden` stay. Review the diff before you keep it: a wrong answer must not become the expected one.

To add a case, write the `.pas` with markers and the `.json` with `requests`, then renew.

## Latency

```
.venv\Scripts\python latency.py --label idle
```

One command, a few minutes. It starts the server on an empty cache folder (cold), then a second server on the
filled cache (warm start), and sends 500 requests per method to the warm server. It prints two tables and writes
`results\latency-<time>.json` (with per-cursor numbers).

- Warm: p50, p95, p99 and max in milliseconds for completion, hover, signature help, definition and document
  symbols. The requests cycle through several corpus cursors; completion includes a global list of up to 1000
  entries.
- Cold and warm start: seconds from `initialized` to the first useful answer, once for the corpus project and once
  for the library, and when the index progress ended.

Options: `--repeat N`, `--cold-runs N` (0 skips the cold run), `--keep-cache`, `--out file`. The client is a
minimal JSON-RPC client, so the numbers include little client overhead. The server gets no `didChange` between
requests.

There is no pass or fail by default. `DPCC_COMPLETION_P95_MS=50` makes the run fail (exit code 1) when the warm p95
of completion is not below 50 ms.

Measure on an idle machine: a build or test run in parallel changes the numbers a lot.
