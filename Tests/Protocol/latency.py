"""E6.5: latency harness for dpcc.LspServer.exe.

Measures per method (completion, hover, signatureHelp, definition, documentSymbol):

  cold        a server on an empty cache folder: time from `initialized` to the first
              useful answer, and the latency of that answer
  warm start  a new server on the cache the cold run filled: the same
  warm        the warm server after it is ready: p50/p95/p99 over --repeat requests

Usage (from Tests/Protocol):

  .venv\\Scripts\\python latency.py --label idle

Writes a table to stdout and a JSON file to results/. No pass/fail by default; set
DPCC_COMPLETION_P95_MS (e.g. 50) to fail (exit code 1) when the warm p95 of
completion is not below it.

The client is a minimal JSON-RPC client over stdio (no pygls), so the numbers hold
little client overhead: from writing the request to parsing the response.
"""

from __future__ import annotations

import argparse
import asyncio
import datetime
import json
import math
import os
import pathlib
import platform
import shutil
import sys
import time
from typing import Any

from corpus_support import all_cases
from lsp_support import HERE, PROJECT_DIR, load_profile, server_path

METHODS = ["completion", "hover", "signatureHelp", "definition", "documentSymbol"]
LSP_METHOD = {
    "completion": "textDocument/completion",
    "hover": "textDocument/hover",
    "signatureHelp": "textDocument/signatureHelp",
    "definition": "textDocument/definition",
    "documentSymbol": "textDocument/documentSymbol",
}
# Cursors of the corpus used per method (cycled in the warm run).
CURSORS = {
    "completion": [("uCaseMembers", "record-dot"), ("uCaseMembers", "class-dot"),
                   ("uCaseMembers", "global-prefix"), ("uCaseLibrary", "stringlist-dot"),
                   ("uCaseSignatures", "overload-open")],
    "hover": [("uCaseHoverDefinition", "type-name"), ("uCaseHoverDefinition", "method-call"),
              ("uCaseUnicode", "clef-member"), ("uCaseLibrary", "inttostr-name")],
    "signatureHelp": [("uCaseSignatures", "method-second"), ("uCaseSignatures", "overload-open"),
                      ("uCaseLibrary", "inttostr-open")],
    "definition": [("uCaseHoverDefinition", "type-name"), ("uCaseHoverDefinition", "method-call"),
                   ("uCaseLocals", "local-clef"), ("uCaseLibrary", "inttostr-name")],
    "documentSymbol": [("uCaseMembers", None), ("uCaseUnicode", None), ("uCaseLibrary", None)],
}
# Useful answers: "project" needs only the corpus project, "library" needs the
# Delphi library (RTL) in the index. (cursor, check) per method.
FIRST_CHECKS = {
    "project": {
        "completion": (("uCaseMembers", "record-dot"), lambda r: {"X", "Y"} <= labels(r)),
        "hover": (("uCaseHoverDefinition", "type-name"), lambda r: bool(r and r.get("contents"))),
        "signatureHelp": (("uCaseSignatures", "method-second"), lambda r: bool(r and r.get("signatures"))),
        "definition": (("uCaseHoverDefinition", "type-name"), lambda r: bool(r)),
        "documentSymbol": (("uCaseMembers", None), lambda r: bool(r)),
    },
    "library": {
        "completion": (("uCaseLibrary", "stringlist-dot"), lambda r: {"Add", "Count"} <= labels(r)),
        "hover": (("uCaseLibrary", "inttostr-name"), lambda r: bool(r and r.get("contents"))),
        "signatureHelp": (("uCaseLibrary", "inttostr-open"), lambda r: bool(r and r.get("signatures"))),
        "definition": (("uCaseLibrary", "inttostr-name"), lambda r: bool(r)),
    },
}


def labels(result) -> set[str]:
    if not result:
        return set()
    items = result if isinstance(result, list) else result.get("items", [])
    return {i.get("label") for i in items}


class RawClient:
    """Minimal LSP client over stdio."""

    def __init__(self, proc: asyncio.subprocess.Process):
        self.proc = proc
        self.next_id = 0
        self.pending: dict[int, asyncio.Future] = {}
        self.notifications: list[dict] = []
        self.reader = asyncio.create_task(self._read())

    @classmethod
    async def start(cls, cache: pathlib.Path) -> "RawClient":
        cache.mkdir(parents=True, exist_ok=True)
        proc = await asyncio.create_subprocess_exec(
            str(server_path()), "--cache-root", str(cache), "--log-level", "info",
            stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.DEVNULL,
        )
        return cls(proc)

    def _send(self, message: dict) -> None:
        body = json.dumps(message, ensure_ascii=False).encode("utf-8")
        self.proc.stdin.write(b"Content-Length: %d\r\n\r\n" % len(body) + body)

    async def _read(self) -> None:
        out = self.proc.stdout
        while True:
            length = None
            while True:
                line = await out.readline()
                if not line:
                    return
                line = line.strip()
                if not line:
                    break
                if line.lower().startswith(b"content-length:"):
                    length = int(line.split(b":")[1])
            body = await out.readexactly(length)
            msg = json.loads(body)
            if "method" in msg and "id" in msg:
                self._answer_server_request(msg)
            elif "method" in msg:
                self.notifications.append(msg)
            else:
                fut = self.pending.pop(msg.get("id"), None)
                if fut is not None and not fut.done():
                    fut.set_result((time.perf_counter_ns(), msg))

    def _answer_server_request(self, msg: dict) -> None:
        result: Any = None
        if msg["method"] == "workspace/configuration":
            result = [None for _ in msg.get("params", {}).get("items", [])]
        elif msg["method"] == "workspace/workspaceFolders":
            result = [{"uri": PROJECT_DIR.as_uri(), "name": PROJECT_DIR.name}]
        self._send({"jsonrpc": "2.0", "id": msg["id"], "result": result})

    async def request(self, method: str, params: Any, timeout: float = 120) -> tuple[float, Any]:
        """Return (milliseconds, result)."""
        self.next_id += 1
        fut = asyncio.get_running_loop().create_future()
        self.pending[self.next_id] = fut
        started = time.perf_counter_ns()
        self._send({"jsonrpc": "2.0", "id": self.next_id, "method": method, "params": params})
        await self.proc.stdin.drain()
        ended, msg = await asyncio.wait_for(fut, timeout)
        if "error" in msg:
            raise RuntimeError(f"{method}: {msg['error']}")
        return (ended - started) / 1e6, msg.get("result")

    def notify(self, method: str, params: Any) -> None:
        self._send({"jsonrpc": "2.0", "method": method, "params": params})

    def progress_ended(self) -> bool:
        return any(n["method"] == "$/progress" and (n["params"].get("value") or {}).get("kind") == "end"
                   for n in self.notifications)

    async def stop(self) -> int:
        try:
            await self.request("shutdown", None, timeout=20)
            self.notify("exit", None)
            await self.proc.stdin.drain()
            await asyncio.wait_for(self.proc.wait(), 20)
        except Exception:
            if self.proc.returncode is None:
                self.proc.terminate()  # only the process this harness started
                await self.proc.wait()
        self.reader.cancel()
        return self.proc.returncode


def percentile(values: list[float], p: float) -> float:
    """Nearest-rank percentile."""
    ordered = sorted(values)
    rank = max(1, math.ceil(p / 100 * len(ordered)))
    return ordered[rank - 1]


def stats(values: list[float]) -> dict[str, Any]:
    return {
        "n": len(values),
        "p50": round(percentile(values, 50), 2),
        "p95": round(percentile(values, 95), 2),
        "p99": round(percentile(values, 99), 2),
        "max": round(max(values), 2),
    }


class Session:
    def __init__(self, client: RawClient, cases: dict):
        self.client = client
        self.cases = cases

    async def initialize(self) -> None:
        profile = load_profile("visual-studio-code")
        await self.client.request("initialize", {
            "processId": os.getpid(),
            "clientInfo": profile["clientInfo"],
            "rootUri": PROJECT_DIR.as_uri(),
            "workspaceFolders": [{"uri": PROJECT_DIR.as_uri(), "name": PROJECT_DIR.name}],
            "capabilities": profile["capabilities"],
            "locale": "en",
        })
        self.client.notify("initialized", {})
        for case in self.cases.values():
            self.client.notify("textDocument/didOpen", {"textDocument": {
                "uri": case.uri, "languageId": "pascal", "version": 1, "text": case.text}})

    def params(self, method: str, stem: str, name: str | None) -> dict:
        case = self.cases[stem]
        params: dict[str, Any] = {"textDocument": {"uri": case.uri}}
        if name is not None:
            cur = case.cursors[name]
            params["position"] = {"line": cur.line, "character": cur.character}
        return params

    async def ask(self, method: str, index: int = 0) -> tuple[float, Any]:
        stem, name = CURSORS[method][index % len(CURSORS[method])]
        return await self.client.request(LSP_METHOD[method], self.params(method, stem, name))

    async def first_useful(self, timeout: float) -> dict[str, Any]:
        """Poll every method until its first useful answer; times from `initialized`."""
        started = time.perf_counter()
        result: dict[str, Any] = {stage: {} for stage in FIRST_CHECKS}
        open_checks = [(stage, method) for stage, checks in FIRST_CHECKS.items() for method in checks]
        while open_checks:
            for stage, method in list(open_checks):
                (stem, name), check = FIRST_CHECKS[stage][method]
                ms, answer = await self.client.request(LSP_METHOD[method], self.params(method, stem, name))
                entry = result[stage].setdefault(method, {"first_request_latency_ms": round(ms, 2)})
                if check(answer):
                    entry["first_useful_after_s"] = round(time.perf_counter() - started, 3)
                    entry["first_useful_latency_ms"] = round(ms, 2)
                    open_checks.remove((stage, method))
            if time.perf_counter() - started > timeout:
                raise TimeoutError(f"no useful answer within {timeout} s for {open_checks}")
            await asyncio.sleep(0.25)
        while not self.client.progress_ended() and time.perf_counter() - started < timeout:
            await asyncio.sleep(0.25)
        result["index_ready_after_s"] = round(time.perf_counter() - started, 3)
        return result

    async def warm(self, repeat: int, warmup: int) -> dict[str, Any]:
        out: dict[str, Any] = {}
        for method in METHODS:
            for i in range(warmup):
                await self.ask(method, i)
            samples = []
            per_cursor: dict[str, list[float]] = {}
            for i in range(repeat):
                ms, _ = await self.ask(method, i)
                samples.append(ms)
                stem, name = CURSORS[method][i % len(CURSORS[method])]
                per_cursor.setdefault(f"{stem}:{name or '-'}", []).append(ms)
            out[method] = stats(samples)
            out[method]["per_cursor"] = {key: stats(values) for key, values in per_cursor.items()}
        return out


async def run(args) -> dict[str, Any]:
    cases = {case.path.stem: case for case in all_cases()}
    report: dict[str, Any] = {
        "label": args.label,
        "started": datetime.datetime.now().isoformat(timespec="seconds"),
        "server": {
            "file": server_path().name,
            "modified": datetime.datetime.fromtimestamp(server_path().stat().st_mtime).isoformat(timespec="seconds"),
            "size": server_path().stat().st_size,
        },
        "machine": {"cpus": os.cpu_count(), "python": platform.python_version(), "os": platform.platform()},
        "client_profile": "visual-studio-code " + load_profile("visual-studio-code")["version"],
        "repeat": args.repeat,
        "cold": [],
    }
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    cache = HERE / ".cache" / f"latency-{stamp}"
    try:
        for n in range(args.cold_runs):
            if cache.exists():
                shutil.rmtree(cache)
            print(f"cold run {n + 1}/{args.cold_runs} (empty cache) ...", flush=True)
            client = await RawClient.start(cache)
            session = Session(client, cases)
            await session.initialize()
            report["cold"].append(await session.first_useful(args.timeout))
            await client.stop()
        if args.cold_runs == 0:
            cache = HERE / ".cache" / "latency"
        print("warm start ...", flush=True)
        client = await RawClient.start(cache)
        session = Session(client, cases)
        await session.initialize()
        report["warm_start"] = await session.first_useful(args.timeout)
        print(f"warm: {args.repeat} requests per method ...", flush=True)
        report["warm"] = await session.warm(args.repeat, args.warmup)
        report["exit_code"] = await client.stop()
    finally:
        if args.cold_runs and not args.keep_cache and cache.exists():
            shutil.rmtree(cache, ignore_errors=True)
    return report


def print_table(report: dict[str, Any]) -> None:
    print()
    print(f"dpcc latency, {report['label']} ({report['started']}, server {report['server']['modified']})")
    print()
    print("Warm server (milliseconds per request):")
    print(f"{'method':<16}{'p50':>9}{'p95':>9}{'p99':>9}{'max':>9}{'n':>6}")
    for method in METHODS:
        w = report["warm"][method]
        print(f"{method:<16}{w['p50']:>9.1f}{w['p95']:>9.1f}{w['p99']:>9.1f}{w['max']:>9.1f}{w['n']:>6}")
    print()
    print("First useful answer (seconds after `initialized`; project = corpus units, library = RTL):")
    runs = [(f"cold {n + 1}", c) for n, c in enumerate(report["cold"])] + [("warm start", report["warm_start"])]
    print(f"{'method':<16}" + "".join(f"{name + ' proj':>16}{name + ' lib':>16}" for name, _ in runs))
    for method in METHODS:
        row = f"{method:<16}"
        for _, run_ in runs:
            for stage in ("project", "library"):
                entry = run_[stage].get(method, {})
                value = entry.get("first_useful_after_s")
                row += f"{'-' if value is None else f'{value:.2f}':>16}"
        print(row)
    print()
    for name, run_ in runs:
        print(f"{name}: index progress ended after {run_['index_ready_after_s']:.1f} s")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--label", default="unlabelled", help='e.g. "idle" or "under load"')
    parser.add_argument("--repeat", type=int, default=500, help="warm requests per method (default 500)")
    parser.add_argument("--warmup", type=int, default=20, help="discarded requests per method first")
    parser.add_argument("--cold-runs", type=int, default=1, help="servers started on an empty cache (default 1; 0 = none)")
    parser.add_argument("--timeout", type=float, default=900, help="seconds to wait for useful answers")
    parser.add_argument("--keep-cache", action="store_true", help="keep the cache folder of the cold run")
    parser.add_argument("--out", type=pathlib.Path, help="JSON file (default results/latency-<time>.json)")
    args = parser.parse_args()
    if not server_path().exists():
        print(f"server not found: {server_path()} (set DPCC_TEST_SERVER)", file=sys.stderr)
        return 2

    report = asyncio.run(run(args))
    threshold = os.environ.get("DPCC_COMPLETION_P95_MS")
    if threshold:
        p95 = report["warm"]["completion"]["p95"]
        report["threshold"] = {"completion_warm_p95_ms": float(threshold), "passed": p95 < float(threshold)}
    out = args.out or HERE / "results" / f"latency-{datetime.datetime.now():%Y%m%d-%H%M%S}.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes((json.dumps(report, ensure_ascii=False, indent=2) + "\n").encode("utf-8"))
    print_table(report)
    print(f"\nJSON: {out}")
    if threshold:
        verdict = "passed" if report["threshold"]["passed"] else "FAILED"
        print(f"threshold completion warm p95 < {threshold} ms: {verdict}")
        return 0 if report["threshold"]["passed"] else 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
