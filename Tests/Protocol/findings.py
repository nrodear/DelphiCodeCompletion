"""Known findings at the server: (test function, parameter id) -> reason.

Each entry turns the test into an expected failure (strict): once the server is
repaired the test passes, pytest reports XPASS as a failure, and the entry must go.

F1 to F6 are repaired (hover field 'dpcc' only with the opt-in, completion and symbol kinds from the client's
valueSet, tags only with tagSupport, hover as plaintext without contentFormat, an incomplete 'P.' no longer
disturbs the routines after it).

G1 to G3 from test_client_quirks.py (E7) are repaired: a workspace folder without a project (the folder of the
file below the project, or a folder above it) gives way to the folder with the .dproj beside or above the opened
file, and a second server on the same project and cache waits only while the first is building, not for an idle
one.

Open: none."""

KNOWN_FINDINGS: dict[tuple[str, str], str] = {}
