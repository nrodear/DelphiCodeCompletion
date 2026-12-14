"""Golden corpus: case files with cursor markers and the expected answers beside them.

A case is a pair in corpus/Golden Corpus/cases:

  uCaseX.pas   source with markers {|name}; the marker is a Pascal comment, so the
               file stays valid on disk; the test removes it before didOpen and
               uses its place as the cursor.
  uCaseX.json  {"description": ..., "cursors": {name: {"requests": [...],
               "contains": {...}, "expected": {...}}}}; "requests" and "contains"
               are written by hand, "expected" is written by --update-golden.

Columns are counted in UTF-16 code units, as LSP requires.
"""

from __future__ import annotations

import json
import pathlib
import re
from dataclasses import dataclass, field
from typing import Any
from urllib.parse import unquote, urlparse

from lsp_support import CASES_DIR, CORPUS, PROJECT_DIR

MARKER = re.compile(r"\{\|([A-Za-z0-9_-]+)\}")
BOM = b"\xef\xbb\xbf"


def utf16_len(text: str) -> int:
    return len(text.encode("utf-16-le")) // 2


@dataclass
class Cursor:
    name: str
    line: int
    character: int  # UTF-16
    spec: dict[str, Any] = field(default_factory=dict)


@dataclass
class Case:
    path: pathlib.Path
    json_path: pathlib.Path
    text: str  # sent with didOpen: no BOM, CRLF kept, markers removed
    cursors: dict[str, Cursor]
    data: dict[str, Any]

    @property
    def uri(self) -> str:
        return self.path.as_uri()


def read_source(path: pathlib.Path) -> str:
    """Read a corpus source byte-exactly: UTF-8 with BOM and CRLF are required."""
    raw = path.read_bytes()
    if not raw.startswith(BOM):
        raise ValueError(f"{path.name}: no UTF-8 BOM")
    body = raw[len(BOM):]
    if b"\n" in body.replace(b"\r\n", b""):
        raise ValueError(f"{path.name}: line ends are not CRLF")
    return body.decode("utf-8", errors="strict")


def load_case(path: pathlib.Path) -> Case:
    source = read_source(path)
    lines = source.split("\r\n")
    cursors: dict[str, Cursor] = {}
    clean_lines = []
    for line_no, line in enumerate(lines):
        while True:
            m = MARKER.search(line)
            if not m:
                break
            name = m.group(1)
            if name in cursors:
                raise ValueError(f"{path.name}: marker {name!r} twice")
            cursors[name] = Cursor(name, line_no, utf16_len(line[: m.start()]))
            line = line[: m.start()] + line[m.end():]
        clean_lines.append(line)
    json_path = path.with_suffix(".json")
    data = json.loads(json_path.read_text(encoding="utf-8"))
    specs = data.get("cursors", {})
    if set(specs) != set(cursors):
        raise ValueError(f"{path.name}: markers {sorted(cursors)} do not match {json_path.name} {sorted(specs)}")
    for name, cur in cursors.items():
        cur.spec = specs[name]
    return Case(path, json_path, "\r\n".join(clean_lines), cursors, data)


def all_cases() -> list[Case]:
    return [load_case(p) for p in sorted(CASES_DIR.glob("uCase*.pas"))]


def write_case_json(case: Case) -> None:
    text = json.dumps(case.data, ensure_ascii=False, indent=2) + "\n"
    case.json_path.write_bytes(text.encode("utf-8"))


# ---------------------------------------------------------------------------
# Normalisation of answers for the golden files
# ---------------------------------------------------------------------------

def uri_to_path(uri: str) -> pathlib.Path:
    parsed = urlparse(uri)
    path = unquote(parsed.path)
    if re.match(r"^/[A-Za-z]:", path):
        path = path[1:]
    return pathlib.Path(path)


def is_corpus_path(path: pathlib.Path) -> bool:
    try:
        path.resolve().relative_to(CORPUS.resolve())
        return True
    except ValueError:
        return False


def corpus_name(uri_or_path: str) -> str:
    """A location as "corpus:<relative path>" or "library:<file name>"."""
    path = uri_to_path(uri_or_path) if "://" in uri_or_path else pathlib.Path(uri_or_path)
    if is_corpus_path(path):
        return "corpus:" + path.resolve().relative_to(CORPUS.resolve()).as_posix()
    return "library:" + path.name


def item_from_library(item: dict) -> bool:
    data = item.get("data")
    if isinstance(data, dict) and isinstance(data.get("file"), str):
        return not is_corpus_path(pathlib.Path(data["file"]))
    return False


COMPLETION_KEYS = ["label", "kind", "detail", "sortText", "filterText", "insertText",
                   "insertTextFormat", "textEdit", "labelDetails", "additionalTextEdits"]


def completion_items(raw: Any) -> list[dict]:
    if raw is None:
        return []
    return raw if isinstance(raw, list) else raw.get("items", [])


def normalize_completion(raw: Any) -> dict[str, Any]:
    """Items declared in the corpus, without data; library items (whose number
    depends on the installed Delphi) are left out and checked with "contains"."""
    items = completion_items(raw)
    mixed = any(item_from_library(i) for i in items)
    out = [
        {k: item[k] for k in COMPLETION_KEYS if k in item}
        for item in items
        if not item_from_library(item)
    ]
    if mixed:
        # With library items in the list, the sortText of a corpus item counts the
        # library items before it, which differ between Delphi versions; only the
        # order of the corpus items is kept.
        order = sorted(range(len(out)), key=lambda n: (out[n].get("sortText", out[n]["label"]), n))
        for rank, n in enumerate(order):
            out[n].pop("sortText", None)
            out[n]["sortOrder"] = rank
    return {
        "isIncomplete": None if raw is None or isinstance(raw, list) else raw.get("isIncomplete", False),
        "items": out,
    }


def contained(method: str, raw: Any) -> list[str]:
    """The strings a "contains" check looks for in an answer."""
    if raw is None:
        return []
    if method == "completion":
        return [i.get("label") for i in completion_items(raw)]
    if method == "hover":
        contents = raw.get("contents")
        if isinstance(contents, dict):
            return [contents.get("value", "")]
        if isinstance(contents, list):
            return [c if isinstance(c, str) else c.get("value", "") for c in contents]
        return [contents or ""]
    if method == "signatureHelp":
        return [s.get("label") for s in raw.get("signatures", [])]
    if method == "definition":
        return [d["target"] for d in normalize_definition(raw) or []]
    return []


def normalize_location(loc: dict) -> dict:
    if "targetUri" in loc:
        return {"target": corpus_name(loc["targetUri"]), "range": loc.get("targetSelectionRange") or loc.get("targetRange")}
    return {"target": corpus_name(loc["uri"]), "range": loc["range"]}


def normalize_definition(raw: Any) -> Any:
    if raw is None:
        return None
    if isinstance(raw, dict):
        raw = [raw]
    return [normalize_location(x) for x in raw]


def normalize(method: str, raw: Any) -> Any:
    if method == "completion":
        return normalize_completion(raw)
    if method == "definition":
        return normalize_definition(raw)
    if method == "hover" and isinstance(raw, dict):
        # Only the LSP fields; a non-standard "dpcc" field carries local paths.
        return {k: raw[k] for k in ("contents", "range") if k in raw}
    return raw  # signatureHelp: the full answer
