[Deutsch](../de/lsp-server.md) | English | [Français](../fr/lsp-server.md)

# LSP server (dpcc.LspServer.exe)

[Overview](index.md) › LSP server

> **As of 4 December 2026 – new meaning of the Server mode:** the plugin starts `dpcc.LspServer.exe` itself as a
> child process, speaks the Language Server Protocol with it and shows the dpcc windows (list, tooltip, parameter
> hint) as in the Plugin mode. The server no longer takes the place of `DelphiLSP.exe`: the redirection no longer
> exists; in Delphi 12 DelphiLSP keeps running beside it, in Delphi 13 dpcc is the Code Insight provider. The
> server keeps its own folder `%LOCALAPPDATA%\dpcc.LspServer` (index cache, logs); “Rebuild index” rebuilds this
> index in the Server mode. If the EXE is missing, the plugin's built-in language server works. The server ends
> when the plugin is unloaded and when the IDE exits. The following sections still describe the redirection of
> `DelphiLSP.exe`; in that respect they are outdated and will be revised.

`dpcc.LspServer.exe` is dpcc as a standalone language server. It speaks the Language Server Protocol over
stdin/stdout and takes the place of `DelphiLSP.exe` in the Delphi IDE. Inside runs the same server as in the plugin
(index, completion, hover, parameter help, jump targets); on top come the structure view and the format the IDE
expects.

The plugin integrates it into the IDE: in the [Server mode](#server-mode). The plugin's built-in server (Plugin mode)
and the EXE never work at the same time.

## What it does

| Request | Result |
|---|---|
| `textDocument/completion`, `completionItem/resolve` | list with kind, name and signature like DelphiLSP |
| `textDocument/hover` | declaration and documentation; for RAD Studio as HTML like DelphiLSP (see below) |
| `textDocument/signatureHelp` | signatures with the current parameter |
| `textDocument/definition`, `declaration`, `typeDefinition` | jump to implementation, declaration, type |
| `textDocument/implementation` | RAD Studio only: same target as `definition` |
| `textDocument/documentSymbol` | structure view: sections, types with fields, properties and methods, routines |
| `didOpen`, `didChange` (full text or ranges), `didClose` | documents in memory |
| `workspace/didChangeConfiguration` | project data of the IDE, see below |

Whatever it cannot do it answers with error -32601 (method not found), for example `textDocument/references`
(for clients other than RAD Studio also `textDocument/implementation`). There are no code diagnostics (Error Insight stays empty) and no forwarding to
DelphiLSP.

## Command line

```
dpcc.LspServer.exe [--cache-root <folder>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Other parameters are ignored. The server answers `initialize` at once and loads project and index in the
background; until the index is ready, answers are empty or incomplete instead of waiting for it. It ends after
`exit` (as a notification or as a request with an id), at the end of the input, or when the process from
`processId` in `initialize` ends. The working directory does not matter.

The EXE exists for Win32 and Win64; both serve Delphi 12 and Delphi 13. It depends on no BPL. The 32-bit IDE also
starts the 64-bit EXE.

## Server mode

In the Server mode the IDE stays in LSP mode (provider DelphiLSP) and shows its own windows: list, hint, tooltip on
hover, Structure view and Ctrl+click. When it starts `DelphiLSP.exe`, the plugin starts `dpcc.LspServer.exe` instead,
with the same parameters; flags, handles, environment and working directory stay as the IDE sets them. For this the
plugin redirects the call to `kernel32!CreateProcessW` in the module `IDELSP290.bpl` (Delphi 12) or `IDELSP370.bpl`
(Delphi 13) inside the running IDE (hook in the import table). It changes nothing in the Delphi program folder and
needs no administrator rights.

### Turning it on

With the setup component “LSP server”, Server is the default: at the first start without a stored mode dpcc sets it
itself, usually without a restart (see [Settings](settings.md#storage)). By hand, for example from another mode:

1. Provide the EXE: select the component “LSP server” in the setup (default), put it from the ZIP into one of the
   [locations](#where-dpcc-looks-for-the-exe) or build it yourself (see [Installation](installation.md#lsp-server)).
2. **Tools › Options › Third Party › dpcc**, select the mode “Server – dpcc.LspServer.exe instead of DelphiLSP
   (default)” and close with **OK**. dpcc sets the IDE's Code Insight provider to DelphiLSP and turns on the four Code
   Insight options without which the IDE does not ask the server: code completion (`Auto Code Completions`), auto
   invoke (`Auto Invoke`), code parameters (`Auto Code Parameters`) and tooltip symbol insight (`Declaration
   Information`). It also turns on tooltip help insight (`Help Insight`) and tooltip expression evaluation
   (`ToolTip Watches`), so that the IDE shows its tooltips when hovering and while debugging. When switching to Off
   it sets all six back to the previous values. Nothing needs to be turned off in the IDE's Code Insight dialog for
   the server. Details: [Settings](settings.md#options-in-the-server-mode).
3. If in Delphi 13 the change came from Plugin (or another provider was selected), the provider changes. If the IDE's
   “Code Insight Manager” field followed in the same dialog, this applies on OK: if the IDE restarts its server in the
   process, it is `dpcc.LspServer.exe` right away; an original `DelphiLSP.exe` that is already running stays until a
   project group is opened next (see [Settings](settings.md#both-places-in-the-options-dialog)). Otherwise restart
   Delphi. If in Delphi 13 it came from Off, close the project group and open it again:
   the IDE starts its
   server when the first unit of a project group is shown, one per group, and a running server stays until the group is
   closed. If dpcc turned on one of the six options in the process (the Messages window names them), it only applies
   after the next start of Delphi: the IDE reads these options only at startup.
   In Delphi 12 the change takes effect only after restarting Delphi 12, whatever mode it came from: OK only saves the
   choice, until then the session keeps working in the mode it started with, and the **dpcc** tab says so (“Mode
   Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin.”; see
   [Settings](settings.md#switching)). The provider already is DelphiLSP there in Plugin too.

The mode applies per Delphi version (see [Settings](settings.md#operating-mode)). In Delphi 13 the hook reads it
fresh from the registry each time DelphiLSP starts; so going back to the original DelphiLSP means “Off” and opening
the project group again there. In Delphi 12 the hook decides by the mode from startup for the whole session; going
back means “Off” and restarting Delphi 12 there.
If the EXE is missing, “Server” is grayed out on the page with the note “Not available:
dpcc.LspServer.exe is not installed …”. If Server is already selected, it stays selected, and the start falls back
to the original DelphiLSP. The hint on the radio button names the location found.

### Where dpcc looks for the EXE

Relative to the loaded plugin, in this order; on 64-bit Windows the 64-bit EXE (`win64`, `Win64`) comes first each
time, then the 32-bit EXE:

| Layout | Plugin | EXE |
|---|---|---|
| Setup | `{app}\bpl\d12` or `{app}\bpl\d13` (`{app}` = `%LOCALAPPDATA%\Programs\dpcc`) | `{app}\server\win64\dpcc.LspServer.exe`, then `{app}\server\win32\dpcc.LspServer.exe` |
| own build | `Output\Win32\<configuration>\Bpl` | `Output\Win64\<configuration>\Bin`, as a fallback `Output\Win64\Debug\Bin` and `Output\Win64\Release\Bin`, then the same under `Output\Win32` |
| last | any | next to the plugin, for example put there from the ZIP |

For your own build under Delphi 12 (configuration D12) this means: first `Output\Win64\D12\Bin`, then
`Output\Win64\Debug\Bin` and `…\Release\Bin`, then the same under `Output\Win32`.

### Log

Each step is a line in `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`; log lines are always German):

| Line | Meaning |
|---|---|
| `LSP-Umleitung: Hook beim Anmelden (37.0): 1 Eintrag/Einträge in IDELSP370.bpl umgebogen; Betriebsart jetzt Server; EXE: …` | The hook is in place. If `IDELSP` was not loaded yet at registration, dpcc installs it later (“Hook nachgeholt nach n ms …”, for at most 5 minutes). |
| `LSP-Umleitung: #1 DelphiLSP umgeleitet auf <EXE> (PID n)` | The IDE started its server; `dpcc.LspServer.exe` was started. |
| `LSP-Umleitung: #2 Start von DelphiLSP nicht umgeleitet (<Grund>)` | The original DelphiLSP starts. Reasons: `Betriebsart Aus`, `Betriebsart Plugin`, `dpcc.LspServer.exe nicht gefunden`, `dpcc.LspServer.exe fehlt: <Pfad>`. |
| `LSP-Umleitung: #3 Start von dpcc.LspServer.exe fehlgeschlagen (Fehler n), Originalaufruf` | The EXE could not be started (Windows error code n); the original DelphiLSP starts instead. |
| `LSP-Umleitung: Hook abgebaut: …` | When the plugin is unloaded, also in the running IDE. After that the original starts again. |
| `Eingebauter Server: startet nicht (Betriebsart Server)` | When the plugin registers: in the modes Off and Server the built-in server does not start while they apply (with Plugin: `… startet bei Bedarf (Betriebsart Plugin); keine Umleitung von DelphiLSP`). |
| `Eingebauter Server: gestartet` | The built-in server is running, for example right after switching to Plugin when the IDE switched the provider immediately on OK (Delphi 13). |
| `Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Plugin)` | Plugin mode: as soon as the editor shows a source file that dpcc handles (`.pas`, `.dpr`, `.dpk`, `.inc`), dpcc kicks off the start of the built-in server, in the background and without the IDE waiting. Not when the plugin loads while no file is shown, and not in the modes Off and Server. |
| `Frühstart: angestoßen um 21:15:07, eingebauter Server bereit nach 1840 ms` | Outcome of that start: when it was kicked off and after how many milliseconds the server was ready. Variants: `… Start fehlgeschlagen oder verworfen nach n ms` (failed or discarded), `… Start abgebrochen, bevor der eingebaute Server bereit war` (cancelled before the server was ready). |
| `Frühstart: nicht angestoßen (Betriebsart nicht Plugin)` | Why the start was not kicked off when a file was shown; once per reason until it changes. Other reasons: `Manager abgeschaltet` (the IDE disabled the manager), `dpcc.LspServer.exe läuft` (it is running), `zurückgehalten` (held back: block after a failed start, or stopped after two identical crashes). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | A request arrived while the built-in server was still starting. dpcc repeated it after the start because the cursor was still at the place (list: in the same word, parameter help: in the line at or behind the place, tooltip: the mouse on the same word) and no more than 10 s had passed. Likewise `Parameterhilfe: …` (parameter help) and `Tooltip: …`. Otherwise `… nicht nachgeholt (<reason>, n ms nach der Anfrage)` (not repeated) with the reasons `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Eingebauter Server: gestoppt (Betriebsart Server, nie gleichzeitig mit dpcc.LspServer.exe)` | Delphi 13: on switching to Server with OK, dpcc stopped the built-in server. In Delphi 12 the line does not appear after a change; there the session stays in the mode from startup until the restart. |
| `Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP` | The plugin's built-in server stays off; the line names the mode in effect and who answers in its place (measured). Variants: `… dort antwortet dpcc.LspServer.exe an Stelle von DelphiLSP (Stand: erstes Projekt)`, `… Betriebsart Aus, dort antwortet DelphiLSP`; if a change is pending in Delphi 12, with the addition `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. Once per reason. Replaces the earlier line `Eingebauter Server nicht gestartet: dpcc.LspServer.exe läuft noch …`. |
| `Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)` | Delphi 13 after switching from Server to Plugin: Plugin already applies, the IDE's server is still running (see below). |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n).` | The measured sentence “who answers”, the same as on the **dpcc** tab of the Messages window and on the page (there in the UI language); once after startup and after that on every change (see [Who answers](#who-answers)). |

The EXE's own log is in its [storage](#storage).

### Who answers

Whether `dpcc.LspServer.exe` really answers is stated by a measured sentence: on the **dpcc** tab of the Messages
window (View › Tool Windows › Messages), on the dpcc page below the operating mode and in `dpcc.log`. It is formed
from what is running (redirection installed, number of redirections, process id and liveness of `dpcc.LspServer.exe`
and of the original `DelphiLSP.exe`, state of the built-in server), not from the registry.

| Situation | Sentence |
|---|---|
| After Delphi has started, no project yet | “Server selected; for now nobody answers, dpcc.LspServer.exe starts with the first project.” |
| The IDE has started its server | “Server selected; dpcc.LspServer.exe (PID 1234) answers.” |
| `dpcc.LspServer.exe` has ended | “Server selected; nobody answers any more because dpcc.LspServer.exe (PID 1234) has ended; it starts again when the project group is reopened.” |
| `dpcc.LspServer.exe` is missing | “Server selected; dpcc.LspServer.exe was not found, so DelphiLSP from Embarcadero answers.” |
| The hook is not installed | “Server selected; the dpcc redirection is not installed, so DelphiLSP from Embarcadero answers.” |
| An original DelphiLSP is still running (Delphi 13 after OK) | “Server selected; for now DelphiLSP from Embarcadero answers, until the project group is reopened.” |
| Delphi 12, Server only selected | “Server selected; for now the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12.” |

The tab shows the sentence once after startup and after that only when it changes. dpcc notices the start and end of
the processes in the background within about a second; the IDE waits for nothing. Limits: only what was started since
the plugin was loaded is measured, and per kind the process started last.

### Mutual exclusion

- The plugin's built-in server starts only in the Plugin mode.
- As long as a `dpcc.LspServer.exe` started by the hook is still running, the built-in server does not start, even if
  Plugin applies by now (log “Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe
  (PID n) an Stelle von DelphiLSP …”). The IDE ends the process when switching to dpcc or when the project group is
  closed; after that the built-in server can start. In Delphi 12 a change of mode takes effect only after a restart;
  until then the mode from startup stays, and the line names it (“Eingebauter Server startet nicht: Betriebsart
  Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP; gewählt ist Plugin, das gilt nach dem
  Neustart von Delphi 12”). Earlier versions blocked it after a redirection until Delphi was restarted.
- When switching to Server, dpcc stops the built-in server in Delphi 13 (log “Eingebauter Server: gestoppt …”).
- In the Plugin mode the hook never redirects. In Delphi 13 the IDE does not call DelphiLSP then anyway. In Delphi 12
  DelphiLSP stays the provider: the IDE starts the original `DelphiLSP.exe` (log “… nicht umgeleitet (Betriebsart
  Plugin)”, not redirected), which runs beside dpcc's built-in server and provides Error Insight and Ctrl+click.

### Limits

- Error Insight stays empty: the server delivers no code diagnostics. dpcc does not set `ErrorInsightLevel`.
- Apart from the six Code Insight options from [Turning it on](#turning-it-on), the Server mode changes nothing in
  the IDE.
- Not supported: the 64-bit IDE of Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). The plugin is 32-bit and does
  not load there.
- If the EXE is missing or fails to start, the original DelphiLSP starts; one line goes to the log.
- The Delphi 12 crash when showing a unit with a floating-point number does not occur with DelphiLSP as the manager,
  so in no dpcc mode (in Delphi 12 DelphiLSP stays the manager in Plugin too); with another manager the
  floating-point guard catches it (see [Troubleshooting](troubleshooting.md#delphi-12-crash-when-showing-a-unit-with-a-floating-point-number)).

## Storage

| Order | Location |
|---|---|
| 1 | `--cache-root <folder>` |
| 2 | environment variable `DPCC_LSPSERVER_CACHE_ROOT` |
| 3 | `%LOCALAPPDATA%\dpcc.LspServer` |

Below it, as with the plugin, are `Index\<Delphi version>\…` (caches), `projektauswahl.json` and `Logs\Diagnose`
(anonymous diagnostic log), plus the log of the EXE in `Logs\LspServer\lsp-<date>-<process>.log` (one file per
process, deleted after 14 days). The plugin's folder (`%LOCALAPPDATA%\dpcc`) stays untouched; a `DPCC_CACHE_ROOT`
variable does not apply to the EXE. Settings are read like in the plugin from `%APPDATA%\dpcc\settings.json` and
`dpcc.json`, but never written.

The server writes caches to a temporary file and renames it; a hard end (the IDE kills the process after `shutdown`
without `exit`) therefore never leaves half a cache behind.

## Project data from the IDE

The IDE reports the active project via `workspace/didChangeConfiguration`. The server reads:

| Field | Use |
|---|---|
| `project` | main file (.dpr/.dpk); the .dproj next to it becomes a workspace unless the opened files already yield one |
| `dllname` | Delphi version (`dcc32290.dll` → 23.0, `dcc32370.dll` → 37.0) and platform (`dcc32` Win32, `dcc64` Win64) |
| `dccOptions` | `-D` symbols, `-NS` namespaces, `-U` paths: inside the installation or Studio folders as library, otherwise as project search path |
| `browsingPaths` | browsing path of the IDE (library sources) |
| `CommonAppData` | IDE profile (`bds -r`) whose variables and paths the server reads |

Without these data (other clients) the server derives projects from the opened files: the .dproj in the file's
folder or above.

## Clients

If the client calls itself `RAD Studio` in `initialize`, the server answers in the form of the original DelphiLSP
and sends no notifications of its own. Every other client gets standard LSP.

### Form of the answers for RAD Studio

Measured on 27.11.2026 in Delphi 12 and 13 against the original DelphiLSP (inside the running IDE); the IDE's
windows thus look as they do with the original, only the content may differ.

| Request | Form |
|---|---|
| hover | `contents` is **one** HTML string in the Help Insight frame (`HelpInsight.css`): a heading such as `function TProbe.Twice(const A: Integer): Integer`, a link `file (line)`, then summary, parameters, returns and remarks from the XMLDoc. Earlier versions sent plain text here, which the IDE rendered as HTML (lines ran together). |
| signatureHelp | heading with the class or unit before the name (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)`; not the own unit); one entry per parameter with its type (`A: Integer`, groups such as `A, B: Integer` resolved), `documentation` as HTML (`kind` html), per parameter `kind` xml; a default value is also added to the parameter's documentation as in the plugin's parameter hint ("optional, default 0") |
| definition, declaration, typeDefinition, implementation | **one** Location object (no array); open files with the same URI spelling as in `didOpen`; definition and implementation on a library routine jump to its body like DelphiLSP |
| completion | `kibitzkind` 2 after `.`, 7 without a dot, 15 in the uses clause; `sortText` hexadecimal; overloads as separate entries; `kind`, `detail` and `DCC_Flags` per symbol kind like DelphiLSP; inactive `{$IFDEF}` branches are left out; the whole list (up to 5000 entries) instead of the first 1000; the identifier list also holds the own unit and those from `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, running number like DelphiLSP); the keywords that fit the position (statement, declaration, class body, type; details in [Usage](usage.md)), also without typed input, never after `.`, sorted alphabetically at the end of the identifier list (kind 14, `sortText` `k000` …), only if both hold: the IDE reports `enableKeyWordCompletion` = true (its option “Show reserved words”, `Show Reserved Words`, is on), and `completion.keywords` in `settings.json` is on (“Show reserved words in the list” on the dpcc page, which can also be used in the Server mode); if either is off, none |
| completionItem/resolve | the same entry as in the list, including `DCC_Flags`, without `documentation` |
| documentSymbol | with a uses section and its units; enums and type aliases like records (kind 23), constructors like methods (kind 6), property with its access part as `detail` |

Known differences in content: the uses clause list holds units with source and units that exist only as .dcu in the search and library paths (the server reads their names from the folders once per project in the background; until then only units with source come), but no plain namespaces such as `System`, `Vcl` or `System.Generics` and no short forms without a project namespace such as `DBConsts` for `Data.DBConsts` (DelphiLSP lists both; dpcc also finds a unit from a later name part, and after `System.` the units with that start come, see [Special positions](#special-positions)), the identifier list no qualified class members such as `TThread.Queue`. Keywords: at the measured position (statement, no typed input) DelphiLSP sent the same 120 words, including words such as `unit`, `program` or `private`; dpcc sends only those that fit the position: in a statement also `procedure` and `function` (anonymous methods), at the start of a statement `goto` and `asm`, after a routine header the directives valid there (`overload`, `inline`, `external`, `stdcall`, `cdecl`, `deprecated` …), in a property declaration its words (`read`, `write`, `default`, `stored` …) and in a class header `sealed` and `abstract`; at these three positions only these words, no names and no symbols from units not yet used. Units in the identifier list: DelphiLSP names only the first part of the name (`System` for `System.SysUtils` and `System.Classes`, plus `SysInit`), each at the end of that unit's block, and not the own unit; dpcc names every unit from `uses` with its full name as written there, collected after their identifiers, and the own unit after its identifiers. After `System.` dpcc offers the members of the unit `System`, followed by the units from `uses` that start with `System.` (`SysUtils`, `Classes` …), so that `System.SysUtils.` can be reached; a unit from `uses` also matches from a later name part (`SysU` → `System.SysUtils`).

What the IDE takes from the list (measured on 30.11.2026 with a measuring server in Delphi 12 and 13): it shows the
entries alphabetically and ignores `sortText`, filters by substring of the `label` while you type (no word starts such
as “TSL”, no `filterText`) and does not ask again, not even with `isIncomplete`. Enter or Tab accepts; space, `.`, `;`
and `(` close the list without accepting, `commitCharacters` and `preselect` are ignored. It inserts `insertText`,
otherwise `label`; `textEdit`, `command` and snippets (`insertTextFormat` 2 ends up as raw text) are ignored. For
routines with parameters it adds the parentheses itself and opens the parameter hint. It does apply
`additionalTextEdits`, but one column too far to the right, without replacing the range and as a separate undo step.
Further measured in Delphi 12:

- The column counts UTF-8 bytes, not characters: umlauts before the position on the same line shift the insertion
  to the left.
- With a tab before the position, the one-column offset is missing (presumably the IDE then counts tab columns).
- At the end of the line the IDE pads with a space.
- An insertion at column 0 tears apart a word that starts the line without indentation.
- A multi-line `newText` only works with CRLF; a bare LF is lost. The IDE indents the following line itself.
- Two edits on one line are applied one after the other, without shifting the second by the first.

So the server only sends `additionalTextEdits` for symbols from units not yet used (from two typed characters on, as
in the plugin; the name is followed by “+ unit”, e.g. “+ System.Classes”): the unit becomes the first entry of the
matching `uses` clause (interface or implementation, depending on the cursor), before the first name with no open
`{$IFDEF}`, inserted before the space in front of it, so the source stays valid both at that position and one column
further right. The `uses` entry is an undo step of its own: getting back to the state before accepting takes three
steps if the start of a word was typed, otherwise two (first the `uses` entry, then the inserted name, then the typed
word start comes back; without a typed character, e.g. right after “.”, the third one does not occur). No such entry
is offered when the section has no `uses` clause yet, the first name starts at column 0, there is no space directly
in front of it (e.g. `uses{comment}A`) or its line holds a tab or a non-ASCII character before it (e.g. an umlaut in
`{Größe}`): the insertion would land in the middle of the text there.

Checked in Delphi 12: accepting adds the unit in all the forms named (one unit per line, everything on one line,
`uses` and the first unit on one line), in the interface as well as in the implementation; only the clause of the
own section changes. `uses System.SysUtils, System.Math;` becomes
`uses  System.Classes,System.SysUtils, System.Math;`: the IDE inserts one column further right, and the result is
valid. In Delphi 13 the same measured IDE behavior for additional edits applies; accepting itself has not been
re-checked there.

The server reads the setting “Add the unit to uses automatically” as `completion.autoUses` from `settings.json`,
without a restart from the next list on; on the dpcc page it can also be used in the Server mode. When it is off, the
server does not send such entries at all.
Deprecated entries are only shown greyed out with `deprecated: true` (bit 0x10000000 and
`tags` change nothing); the server sends the bit and `deprecated`. Only Delphi 13 sends `completionItem/resolve` (on
every highlight); neither version shows or applies a `documentation`, `detail` or edit delivered there, nor
`labelDetails`. The IDE sends no `locale`; for texts such as “optional, default …” the server uses the Windows display
language unless `language` in `settings.json` says otherwise.

Delphi version: the server takes the version of the IDE that starts it (from `processId` in `initialize`) even before its project data, also when the .dproj was last saved by another version. It neither keeps units of another installation in the index nor takes them from a cache, except folders the project itself names (as in the plugin, see [Index and cache](index-cache.md#other-delphi-installations)); in earlier versions Delphi 12 could jump into the Delphi 13 sources this way, for example for `TStringList`. The body of a library routine for definition and implementation comes from the shared core, in the plugin as in the server.

### Special positions

What the IDE list receives at the special positions from [Usage › What the list offers](usage.md#what-the-list-offers)
(measured on 1.12.2026 directly against `dpcc.LspServer.exe` with the IDE's handshake, Win32 and Win64). Entries whose
edit only replaces the word at the cursor with one line of text are sent as `insertText`; the IDE inserts that itself.
Anything that needs a second edit, placeholders, a command or replacing text left of the word is only available in
the Plugin mode.

| Position | Server mode |
|---|---|
| `case X of` with an enumerated type | values of the enumeration as in the plugin |
| inserting all or the missing values as `case` branches | plugin only (multi-line template) |
| expected enumeration (assignment, argument, comparison) | values of the enumeration as in the plugin |
| set constructor `[…]` | values of the enumeration; the set mode with check boxes is plugin only |
| attributes `[…]` before a declaration | names without the `Attribute` suffix as in the plugin |
| after `{$` | directives with their description, also when “Show reserved words” is off (new; before only as keywords without description) |
| `{$IFDEF …}` etc. | conditional symbols as in the plugin |
| `{$I …}`, `{$INCLUDE …}` | file names (new), kind 17 with the folder as `detail` |
| `property … read` / `write` | matching fields and methods; creating a new access method plugin only |
| `inherited` | the method of the same name with the own arguments as one text, e.g. `DoIt(A, B)` (new; before it was missing entirely), followed by the other methods of the ancestors |
| `raise`, `on E:` | exception classes, after `raise` with a constructor call; from units not yet used with “+ unit” when the section already has a `uses` clause |
| `procedure` / `function` in a class body (override) | plugin only (body in the implementation section) |
| empty line of a class with an interface | plugin only (declaration and body) |
| expected method reference type | matching methods; “New method …” and the skeleton of an anonymous method plugin only (additional edits or placeholders) |
| postfix templates | plugin only (they replace the expression before the dot) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | field and parameter names (new) |
| `uses` after a namespace (`uses System.`, `System.Sy`) | the units with that start, each with only the rest of the name (`SysUtils`, `Generics.Collections`), because the IDE replaces only the word at the cursor after the dot (new; before, the full name) |
| after `<` of a generic type | type arguments as in the plugin |
| name position of a declaration | name suggestions (new), with the type as `detail` |
| `///` block | “Synchronize parameters” plugin only (several edits) |
| name declared in several units | the variant the compiler picks; the others (inserted with their unit, e.g. `System.Classes.TList`) plugin only |

Not re-checked in the IDE: whether it requests the list inside a directive and inside a string at all, and whether it
adds parentheses of its own after `DoIt(A, B)`.

## See also

- [Settings › Operating mode](settings.md#operating-mode)
- [Architecture](architecture.md): server, index and the path of a request
- [Index and cache](index-cache.md)
