"""pytest configuration for the protocol tests of dpcc.LspServer.exe."""

from __future__ import annotations

import datetime
import os

import pytest

import pytest_lsp
from findings import KNOWN_FINDINGS
from lsp_support import PROFILE_NAMES, load_profile, server_path, cache_root


def pytest_addoption(parser):
    group = parser.getgroup("dpcc")
    group.addoption(
        "--update-golden",
        action="store_true",
        default=False,
        help="write the current answers of the server as the expected answers of the golden corpus",
    )


def pytest_report_header(config):
    exe = server_path()
    stamp = (
        datetime.datetime.fromtimestamp(exe.stat().st_mtime).strftime("%Y-%m-%d %H:%M")
        if exe.exists() else "missing"
    )
    profiles = ", ".join(
        f"{name} {load_profile(name)['version']}" for name in PROFILE_NAMES
    )
    return [
        f"dpcc server: {exe} ({stamp})",
        f"cache root: {cache_root()}",
        f"pytest-lsp {pytest_lsp.__version__}; client profiles: {profiles}",
    ]


def pytest_sessionstart(session):
    if not server_path().exists():
        raise pytest.UsageError(
            f"server not found: {server_path()} (set DPCC_TEST_SERVER to the path of dpcc.LspServer.exe)"
        )


def pytest_collection_modifyitems(config, items):
    """Mark known server findings as expected failures (strict)."""
    for item in items:
        name = item.originalname or item.name
        param = getattr(getattr(item, "callspec", None), "id", "")
        reason = KNOWN_FINDINGS.get((name, param))
        if reason:
            item.add_marker(pytest.mark.xfail(reason=reason, strict=True))


@pytest.fixture(scope="session")
def update_golden(request) -> bool:
    return bool(request.config.getoption("--update-golden")) or os.environ.get("DPCC_UPDATE_GOLDEN") == "1"
