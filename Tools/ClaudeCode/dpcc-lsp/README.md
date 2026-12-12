# dpcc-lsp – Claude-Code-Plugin für Delphi

Bindet den dpcc-Sprachserver (`dpcc.LspServer.exe`) als Code-Intelligenz in Claude Code ein. Claude kann damit in
Delphi-Projekten zur Definition springen (auch in die RTL/VCL der eigenen RAD-Studio-Installation), Typen per Hover
nachsehen und die Symbole einer Unit abfragen. Diagnosen liefert dpcc bewusst nicht.

## Einrichten

1. `dpcc.LspServer.exe` bauen (Gruppe `dpcc_d13`, Ausgabe `Output\Win32\Debug\Bin` bzw. `Output\Win64\…`) und nach
   `bin\` dieses Ordners kopieren. Die EXE ist nicht im Repo.
2. Claude Code mit dem Plugin starten:
   `claude --plugin-dir <Repo>/Tools/ClaudeCode/dpcc-lsp`
3. Prüfen: `claude plugin validate <Repo>/Tools/ClaudeCode/dpcc-lsp`; bei Problemen `claude --debug` (Zeilen
   `[LSP …]`).

Der Server bekommt einen eigenen Cache unter `${CLAUDE_PLUGIN_DATA}/cache` und kommt so dem IDE-Plugin nicht in die
Quere. Die EXE nicht ersetzen, solange eine Claude-Sitzung sie benutzt.

---

# dpcc-lsp – Claude Code plugin for Delphi

Adds the dpcc language server as code intelligence to Claude Code: go to definition (including the RTL/VCL of your
RAD Studio installation), hover and document symbols. dpcc deliberately provides no diagnostics. Build
`dpcc.LspServer.exe`, copy it to `bin\`, then start `claude --plugin-dir <repo>/Tools/ClaudeCode/dpcc-lsp`.
