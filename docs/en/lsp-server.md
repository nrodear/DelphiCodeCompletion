[Deutsch](../de/lsp-server.md) | English | [Français](../fr/lsp-server.md)

# LSP server (dpcc.LspServer.exe)

[Overview](index.md) › LSP server

`dpcc.LspServer.exe` is dpcc as a standalone language server. It speaks the Language Server Protocol over
stdin/stdout. Inside runs the same server as in the plugin (index, completion, hover, parameter help, jump targets);
on top comes the structure view (`textDocument/documentSymbol`).

There are two ways to use it:

- **In the Delphi IDE:** in the [Server mode](#server-mode) the plugin starts the EXE itself as a separate process
  and shows the dpcc list, tooltip and parameter hint as in the Plugin mode.
- **In other editors:** as an LSP server over stdio (see [Command line](#command-line) and [Clients](#clients)).

The plugin's built-in language server (Plugin mode) and the EXE never work at the same time in one IDE.

## What has changed

“Server mode” used to mean: dpcc redirected the start of `DelphiLSP.exe` to `dpcc.LspServer.exe`, and the IDE showed
its own windows. This no longer exists. Now Server is the Plugin mode, except that the language server runs as a
separate process.

| | Before (redirection) | Now |
|---|---|---|
| Who starts `dpcc.LspServer.exe` | the IDE, because dpcc redirected its start of `DelphiLSP.exe` | the plugin itself, as a child process of `bds.exe` |
| Windows | the IDE's list, hint and tooltip | the dpcc list, tooltip and parameter hint, looking the same as in Plugin |
| `DelphiLSP.exe` | replaced by `dpcc.LspServer.exe` | Delphi 12: keeps running beside it (error marks, Structure view, Ctrl+click). Delphi 13: dpcc is the Code Insight provider. |
| The IDE's “Code Insight Manager” field | DelphiLSP | Delphi 13: dpcc. Delphi 12: still DelphiLSP (“Delphi (Language Server Protocol)”) |
| Options of the dpcc page | grayed out in Server except three | all usable in Plugin and Server |
| IDE options | six Code Insight options of its own for the Server mode | the same switches as in Plugin; a change between Plugin and Server writes nothing in the IDE |
| Change of mode | Delphi 13: when a project group is next opened | Delphi 13: between Plugin and Server on OK at once. Delphi 12: every change after restarting Delphi 12 |
| `dpcc.LspServer.exe` is missing | the original DelphiLSP started | the built-in language server of dpcc works |
| Log | lines “LSP-Umleitung: …” | lines “Sprachserver: …” (see [Log](#log)) |

For those switching over:

- If you had selected Server, there is nothing to do: the mode stays Server, and dpcc carries the state of the former
  Server mode over once at the first start.
  - **Delphi 12:** in doing so dpcc changes six Code Insight options of the IDE. A line on the **dpcc** tab of the
    Messages window names them (“Delphi 12: dpcc changed Code Insight options of the IDE (…). The IDE reads them only
    at the next start of Delphi 12; until then the previous ones apply.”). They take effect after one more restart.
  - **Delphi 13:** dpcc becomes the Code Insight provider (“dpcc switched the IDE's Code Insight provider to dpcc;
    takes effect after restarting Delphi.”).
  - Details: [Settings](settings.md#switching).
- “Off” restores the values from before dpcc.
- **Delphi 12:** the “Code Insight Manager” field (Editor › Language) keeps showing “Delphi (Language Server
  Protocol)” in Plugin and Server. This is not an error: who answers is said by the sentence on the dpcc page and on
  the **dpcc** tab (see [Who answers](#who-answers)).
- The storage of the EXE stays `%LOCALAPPDATA%\dpcc.LspServer`; the index built there still applies.
- `dpcc.LspServer.exe` as an LSP server for other editors is unchanged.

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
(for clients other than RAD Studio also `textDocument/implementation`). There are no code diagnostics and no
forwarding to DelphiLSP.

## Command line

```
dpcc.LspServer.exe [--cache-root <folder>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Values can also be given with an equals sign (`--cache-root=<folder>`, `--log-level=debug`); `-h` and `/?` work
like `--help`. Without `--log-level`, `info` applies. Other parameters are ignored. The server answers `initialize` at once and loads project and index in the
background; until the index is ready, answers are empty or incomplete instead of waiting for it. It ends after
`exit` (as a notification or as a request with an id), at the end of the input, or when the process from
`processId` in `initialize` ends. The working directory does not matter.

The EXE exists for Win32 and Win64; both serve Delphi 12 and Delphi 13. It depends on no BPL. The plugin (32-bit)
also starts the 64-bit EXE.

## Server mode

In the Server mode dpcc works as in the Plugin mode: dpcc shows the list, tooltip and parameter hint itself, looking
the same, and all options of the dpcc page apply. The difference: the language server does not run inside the IDE but
as a separate process, `dpcc.LspServer.exe`. The plugin starts it itself, as a child process of `bds.exe` and without
a window, and speaks the Language Server Protocol with it over stdin/stdout.

- Advantage: the index is kept outside the IDE, and a crash of the server does not take the IDE down.
- Start: as soon as the editor shows a source file that dpcc handles (`.pas`, `.dpr`, `.dpk`, `.inc`), at the latest
  with the first request; in the background, without the IDE waiting.
- End: when switching to Off, when the plugin is unloaded, and with the IDE. If the IDE ends without unloading the
  plugin, Windows ends the server with it.
- If the server ends by itself, dpcc restarts it with the next request; the sentence under
  [Who answers](#who-answers) says so.
- dpcc changes nothing in the Delphi program folder and needs no administrator rights.

For the IDE, Server is the same as Plugin:

| | Delphi 12 | Delphi 13 |
|---|---|---|
| “Code Insight Manager” field (Editor › Language) | stays DelphiLSP (“Delphi (Language Server Protocol)”) | dpcc |
| `DelphiLSP.exe` | keeps running beside it: error marks, Structure view, Ctrl+click | dpcc does not use it; for Delphi files the IDE asks dpcc |
| List, tooltip, parameter hint | dpcc, beside DelphiLSP | dpcc |
| Change between Plugin and Server | after restarting Delphi 12 | on OK at once |
| Change to or from Off | after restarting Delphi 12 | on OK at once if the “Code Insight Manager” field followed in the same dialog, otherwise after the restart |

The IDE options dpcc sets are the same in Plugin and Server; a change between the two writes nothing in the IDE.
“Off” restores the values from before dpcc. Details: [Settings](settings.md#what-dpcc-changes-in-the-ide).

### Turning it on

If dpcc finds the EXE, Server is the default: at the first start without a stored mode dpcc sets it
itself (see [Settings](settings.md#storage)). By hand, for example from another mode:

1. Provide the EXE: put it from the ZIP into one of the [locations](#where-dpcc-looks-for-the-exe) or build it
   yourself (see [Installation](installation.md#lsp-server)).
2. **Tools › Options › Third Party › Code Completion - dpcc**, select the mode “Server – dpcc.LspServer.exe as a separate process
   (default)” and close with **OK**.
3. Delphi 13: if the change came from Plugin, it takes effect on OK at once; dpcc stops the built-in language server
   and starts `dpcc.LspServer.exe`. If it came from Off, dpcc becomes the Code Insight provider: on OK at once if the
   IDE's “Code Insight Manager” field followed in the same dialog (see
   [Settings](settings.md#both-places-in-the-options-dialog)), otherwise after restarting Delphi.
   Delphi 12: the change takes effect only after restarting Delphi 12, whatever mode it came from. OK only saves the
   choice, until then the session keeps working in the mode it started with, and the **dpcc** tab says so (“Mode
   Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin.”; see
   [Settings](settings.md#switching)).

The mode applies per Delphi version (see [Settings](settings.md#operating-mode)). The way back is “Plugin” (the
built-in language server works) or “Off” (dpcc stops `dpcc.LspServer.exe` and restores the values from before dpcc
in the IDE).

### If the EXE is missing or does not match

- **The EXE is missing:** “Server” is grayed out on the page with the note “Not available: dpcc.LspServer.exe was not
  found (put the EXE from the ZIP next to the plugin or build it yourself).” If Server is already selected, it stays selected, and
  the built-in language server of dpcc works; so dpcc stays usable. The sentence says so (“Server selected;
  dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers.”), and so does the log
  (“Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen); es
  arbeitet der eingebaute Sprachserver von dpcc”). Remedy: put the EXE from the ZIP next to the
  plugin or build it yourself (see [Installation](installation.md#lsp-server)).
- **The version does not match the plugin:** a line appears in `dpcc.log` and on the **dpcc** tab (“Sprachserver:
  dpcc.LspServer.exe hat Version …, das Plugin …; er arbeitet trotzdem. Plugin und Server aus demselben Stand
  installieren.”). The server works nevertheless.
- The hint on the “Server” radio button names the location found (“Program: …”).

### Where dpcc looks for the EXE

Relative to the loaded plugin; on 64-bit Windows the 64-bit EXE (`win64`, `Win64`) comes first each time, then the
32-bit EXE. If the EXE is in several locations, dpcc takes the newest file; with the same modification time the order
of the table applies.

| Layout | Plugin | EXE |
|---|---|---|
| own build | `Output\Win32\<configuration>\Bpl` | `Output\Win64\<configuration>\Bin`, as a fallback `Output\Win64\Debug\Bin` and `Output\Win64\Release\Bin`, then the same under `Output\Win32` |
| last | any | next to the plugin, for example put there from the ZIP |

For your own build under Delphi 12 (configuration D12) this means: first `Output\Win64\D12\Bin`, then
`Output\Win64\Debug\Bin` and `…\Release\Bin`, then the same under `Output\Win32`.

### Log

Each step is a line in `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`; log lines are always German):

| Line | Meaning |
|---|---|
| `Sprachserver von dpcc: startet bei Bedarf (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt es nicht mehr` | When the plugin registers: which language server dpcc starts in this session. Variants: `… (Betriebsart Plugin, eingebaut); …`, `… (Betriebsart Server, eingebaut, weil dpcc.LspServer.exe nicht gefunden wurde); …`; in the Off mode `Sprachserver von dpcc: startet nicht (Betriebsart Aus); die Umleitung von DelphiLSP gibt es nicht mehr`. |
| `Sprachserver: dpcc.LspServer.exe gestartet (PID n), Ablage %LOCALAPPDATA%\dpcc.LspServer; Warnungen und Fehler des Servers stehen in seinem eigenen Protokoll unter %LOCALAPPDATA%\dpcc.LspServer\Logs\LspServer` | The server runs as a separate process with the process ID n. In the Plugin mode: `Sprachserver: eingebaut gestartet`. |
| `Sprachserver: eingebaut gestartet, weil dpcc.LspServer.exe nicht gefunden wurde` | Server is selected, the EXE is missing; the built-in language server works. In addition `Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen); es arbeitet der eingebaute Sprachserver von dpcc`. |
| `Sprachserver: dpcc.LspServer.exe hat Version x, das Plugin y; er arbeitet trotzdem. Plugin und Server aus demselben Stand installieren.` | The version of the EXE does not match the plugin; the same line appears on the **dpcc** tab. Variant: `Sprachserver: dpcc.LspServer.exe nennt keine Version; das Plugin hat y; …`. |
| `Sprachserver: dpcc.LspServer.exe wird beendet (Betriebsart Aus)` | When switching to Off, dpcc stops the running server. |
| `Frühstart: Start des Sprachservers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Server)` | Plugin and Server modes: as soon as the editor shows a source file that dpcc handles (`.pas`, `.dpr`, `.dpk`, `.inc`), dpcc kicks off the start of its language server, in the background and without the IDE waiting. Not when the plugin loads while no file is shown, and not in the Off mode. |
| `Frühstart: angestoßen um 21:15:07, Sprachserver bereit nach 1840 ms` | Outcome of that start: when it was kicked off and after how many milliseconds the server was ready. Variants: `… Start fehlgeschlagen oder verworfen nach n ms` (failed or discarded), `… Start abgebrochen, bevor der Sprachserver bereit war` (cancelled before the server was ready). |
| `Frühstart: nicht angestoßen (Betriebsart Aus)` | Why the start was not kicked off when a file was shown. Other reasons: `Manager abgeschaltet` (the manager is disabled), `keine Datei von dpcc angezeigt` (no file handled by dpcc is shown), `zurückgehalten` (held back: lock time after a failed start, or stopped after two identical crashes). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | A request arrived while the language server was still starting. dpcc repeated it after the start because the cursor was still at the place (list: in the same word, parameter help: in the line at or behind the place, tooltip: the mouse on the same word) and no more than 10 s had passed. Likewise `Parameterhilfe: …` (parameter help) and `Tooltip: …`. Otherwise `… nicht nachgeholt (<reason>, n ms nach der Anfrage)` (not repeated) with the reasons `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Sprachserver von dpcc startet nicht: Betriebsart Aus, dort antwortet DelphiLSP` | In the effective Off mode dpcc starts no language server. If a change is pending in Delphi 12, with the addition `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n, gestartet von dpcc).` | The measured sentence “who answers”, the same as on the **dpcc** tab of the Messages window and on the page (there in the UI language); once after startup and after that on every change (see [Who answers](#who-answers)). |
| `IDE-Kontext: Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin` | Once per Delphi version: the state of the former Server mode has been carried over (see [What has changed](#what-has-changed)). |

dpcc no longer writes lines “LSP-Umleitung: …”. The EXE's own log is in its [storage](#storage).

### Who answers

Whether `dpcc.LspServer.exe` really answers is stated by a measured sentence: on the **dpcc** tab of the Messages
window (View › Tool Windows › Messages), on the dpcc page below the operating mode and in `dpcc.log`. It is formed
from what is running (state of the dpcc language server, process ID and liveness of `dpcc.LspServer.exe`, liveness of
the IDE's `DelphiLSP.exe`), not from the registry.

| Situation | Sentence |
|---|---|
| The server is running (Delphi 13) | “Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc) answers.” |
| The server is running (Delphi 12) | “Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers.” |
| No source file shown in the editor yet | “Server selected; for now nobody answers, dpcc.LspServer.exe starts as soon as a source file is shown in the editor.” |
| `dpcc.LspServer.exe` has ended | “Server selected; dpcc.LspServer.exe (PID 1234) has ended, dpcc restarts it with the next request.” |
| `dpcc.LspServer.exe` is missing | “Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers.” |
| Delphi 13, right after the change from Plugin to Server | “Server selected; for now the built-in language server of dpcc answers, until dpcc stops this language server.” |
| Delphi 12, Server only selected | “Server selected; for now the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12.” |

The tab shows the sentence once after startup and after that only when it changes. The IDE waits for nothing.
In the Windows Task Manager, `dpcc.LspServer.exe` appears as a child process below `bds.exe`; the sentence names its
process ID (PID). In Delphi 12 `DelphiLSP.exe` runs beside it, also below `bds.exe`.

### Mutual exclusion

- In one IDE only one dpcc language server works at a time: in the Plugin mode the built-in one, in Server
  `dpcc.LspServer.exe` (without the EXE the built-in one), in Off none.
- On a change between Plugin and Server (Delphi 13, with OK) dpcc stops the running language server and starts the
  other one. Until then the sentence reads “… for now … answers, until dpcc stops this language server.”
- When switching to Off, dpcc stops a running `dpcc.LspServer.exe`.
- The IDE's `DelphiLSP.exe` is not part of this: dpcc does not start, replace or stop it. In Delphi 12 it runs beside
  dpcc in every mode.

### Limits

- `dpcc.LspServer.exe` delivers no code diagnostics. The error marks (Error Insight) come from DelphiLSP in
  Delphi 12; in Delphi 13 they are missing in the Plugin and Server modes because dpcc is the provider there. dpcc
  does not set `ErrorInsightLevel`.
- Not supported: the 64-bit IDE of Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). The plugin is 32-bit and does
  not load there.
- The Delphi 12 crash when showing a unit with a floating-point number does not occur with DelphiLSP as the manager,
  so in no dpcc mode (in Delphi 12 DelphiLSP stays the manager in Plugin and Server too); with another manager the
  floating-point guard catches it (see
  [Troubleshooting](troubleshooting.md#delphi-12-crash-when-showing-a-unit-with-a-floating-point-number)).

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

When the plugin starts the EXE (Server mode), it passes the folder explicitly with `--cache-root`: the value of
`DPCC_LSPSERVER_CACHE_ROOT`, otherwise `%LOCALAPPDATA%\dpcc.LspServer`. In the Server mode, “Rebuild index” on the
dpcc page empties exactly this folder and rebuilds the index of the EXE.

The server writes caches to a temporary file and renames it; a hard end of the process therefore never leaves half a
cache behind.

## Project data from the IDE

The IDE's LSP client (RAD Studio) reports the active project via `workspace/didChangeConfiguration`. If a client
sends these data, the server reads:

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
and sends no notifications of its own. Every other client gets standard LSP. The plugin calls itself `dpcc` and gets
standard LSP: since dpcc no longer redirects the start of `DelphiLSP.exe`, the Delphi IDE no longer asks the EXE
itself. The form for RAD Studio stays for clients that call themselves that; the following two sections describe it.

### Form of the answers for RAD Studio

Measured on 27.11.2026 in Delphi 12 and 13 against the original DelphiLSP (inside the running IDE); the windows of
such a client thus look as they do with the original, only the content may differ.

| Request | Form |
|---|---|
| hover | `contents` is **one** HTML string in the Help Insight frame (`HelpInsight.css`): a heading such as `function TProbe.Twice(const A: Integer): Integer`, a link `file (line)`, then summary, parameters, returns and remarks from the XMLDoc. Earlier versions sent plain text here, which the IDE rendered as HTML (lines ran together). |
| signatureHelp | heading with the class or unit before the name (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)`; not the own unit); one entry per parameter with its type (`A: Integer`, groups such as `A, B: Integer` resolved), `documentation` as HTML (`kind` html), per parameter `kind` xml; a default value is also added to the parameter's documentation as in the plugin's parameter hint ("optional, default 0") |
| definition, declaration, typeDefinition, implementation | **one** Location object (no array); open files with the same URI spelling as in `didOpen`; definition and implementation on a library routine jump to its body like DelphiLSP |
| completion | `kibitzkind` 2 after `.`, 7 without a dot, 15 in the uses clause; `sortText` hexadecimal; overloads as separate entries; `kind`, `detail` and `DCC_Flags` per symbol kind like DelphiLSP; inactive `{$IFDEF}` branches are left out; the whole list (up to 5000 entries) instead of the first 1000; the identifier list also holds the own unit and those from `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, running number like DelphiLSP); the keywords that fit the position (statement, declaration, class body, type; details in [Usage](usage.md)), also without typed input, never after `.`, sorted alphabetically at the end of the identifier list (kind 14, `sortText` `k000` …), only if both hold: the IDE reports `enableKeyWordCompletion` = true (its option “Show reserved words”, `Show Reserved Words`, is on), and `completion.keywords` in `settings.json` is on (“Show reserved words in the list” on the dpcc page); if either is off, none |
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
without a restart from the next list on. When it is off, the server does not send such entries to a RAD Studio
client at all.
Deprecated entries are only shown greyed out with `deprecated: true` (bit 0x10000000 and
`tags` change nothing); the server sends the bit and `deprecated`. Only Delphi 13 sends `completionItem/resolve` (on
every highlight); neither version shows or applies a `documentation`, `detail` or edit delivered there, nor
`labelDetails`. The IDE sends no `locale`; for texts such as “optional, default …” the server uses the Windows display
language unless `language` in `settings.json` says otherwise.

Delphi version: the server takes the version of the IDE that starts it (from `processId` in `initialize`) even before its project data, also when the .dproj was last saved by another version. It neither keeps units of another installation in the index nor takes them from a cache, except folders the project itself names (as in the plugin, see [Index and cache](index-cache.md#other-delphi-installations)); in earlier versions Delphi 12 could jump into the Delphi 13 sources this way, for example for `TStringList`. The body of a library routine for definition and implementation comes from the shared core, in the plugin as in the server.

### Special positions

What a RAD Studio client receives at the special positions from
[Usage › What the list offers](usage.md#what-the-list-offers) (measured on 1.12.2026 directly against
`dpcc.LspServer.exe` with the IDE's handshake, Win32 and Win64). Entries whose edit only replaces the word at the
cursor with one line of text are sent as `insertText`; the IDE inserts that itself. Anything that needs a second
edit, placeholders, a command or replacing text left of the word is only available in the dpcc windows (Plugin and
Server modes).

| Position | Answer to RAD Studio |
|---|---|
| `case X of` with an enumerated type | values of the enumeration as in the dpcc windows |
| inserting all or the missing values as `case` branches | only in the dpcc windows (multi-line template) |
| expected enumeration (assignment, argument, comparison) | values of the enumeration as in the dpcc windows |
| set constructor `[…]` | values of the enumeration; the set mode with check boxes only in the dpcc windows |
| attributes `[…]` before a declaration | names without the `Attribute` suffix as in the dpcc windows |
| after `{$` | directives with their description, also when “Show reserved words” is off (new; before only as keywords without description) |
| `{$IFDEF …}` etc. | conditional symbols as in the dpcc windows |
| `{$I …}`, `{$INCLUDE …}` | file names (new), kind 17 with the folder as `detail` |
| `property … read` / `write` | matching fields and methods; creating a new access method only in the dpcc windows |
| `inherited` | the method of the same name with the own arguments as one text, e.g. `DoIt(A, B)` (new; before it was missing entirely), followed by the other methods of the ancestors |
| `raise`, `on E:` | exception classes, after `raise` with a constructor call; from units not yet used with “+ unit” when the section already has a `uses` clause |
| `procedure` / `function` in a class body (override) | only in the dpcc windows (body in the implementation section) |
| empty line of a class with an interface | only in the dpcc windows (declaration and body) |
| expected method reference type | matching methods; “New method …” and the skeleton of an anonymous method only in the dpcc windows (additional edits or placeholders) |
| postfix templates | only in the dpcc windows (they replace the expression before the dot) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | field and parameter names (new) |
| `uses` after a namespace (`uses System.`, `System.Sy`) | the units with that start, each with only the rest of the name (`SysUtils`, `Generics.Collections`), because the IDE replaces only the word at the cursor after the dot (new; before, the full name) |
| after `<` of a generic type | type arguments as in the dpcc windows |
| name position of a declaration | name suggestions (new), with the type as `detail` |
| `///` block | “Synchronize parameters” only in the dpcc windows (several edits) |
| name declared in several units | the variant the compiler picks; the others (inserted with their unit, e.g. `System.Classes.TList`) only in the dpcc windows |

Not re-checked in the IDE: whether its LSP client requests the list inside a directive and inside a string at all,
and whether it adds parentheses of its own after `DoIt(A, B)`.

## Client profiles

At `initialize` the server assigns every client to one of three profiles, by `clientInfo.name` (surrounding blanks
and case do not matter). Whatever a foreign client does not report explicitly counts as not supported.

| Profile | Client | What it gets |
|---|---|---|
| RadStudio | `RAD Studio` | the form of DelphiLSP (frozen, see above), no notifications of its own; `-32800` on the time limit, `-32801` when the document changed |
| DpccPlugin | `dpcc` (the plugin) | everything as before: progress (`window/workDoneProgress/create`, `$/progress`), `dpcc/noTarget`, `dpcc/ideMembersWanted`, `experimental.dpcc` in the capabilities; `-32800` on the time limit, `-32801` when the document changed |
| Generic | any other (VS Code, Neovim, Helix …) | standard LSP according to the reported capabilities: `positionEncoding: "utf-16"` in the capabilities (dpcc does not offer UTF-8); progress only with `window.workDoneProgress: true`, otherwise it goes to the log; on the time limit an empty answer instead of an error (completion `{"isIncomplete": true, "items": []}`, `completionItem/resolve` the item unchanged, otherwise `null`); `-32801` only for methods listed in `general.staleRequestSupport.retryOnContentModified`, otherwise the same empty answer |

A foreign client turns on the messages of its own with an opt-in in `initializationOptions`:

```json
"initializationOptions": { "dpccExtensions": true }
```

Then a client of the profile Generic also gets `dpcc/noTarget` (the reason before an empty answer to `definition` or
`declaration`), `dpcc/ideMembersWanted` and the own methods under `experimental.dpcc`. Only the boolean `true`
counts. The profile is written to the log (`Client-Profil: …`); dpcc sends none of it to third parties.

## See also

- [Settings › Operating mode](settings.md#operating-mode)
- [Architecture](architecture.md): server, index and the path of a request
- [Index and cache](index-cache.md)
