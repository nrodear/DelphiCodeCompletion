[Deutsch](../de/troubleshooting.md) | English | [Français](../fr/troubleshooting.md)

# Troubleshooting

[Overview](index.md) › Troubleshooting

## The plugin does not load

Typical: at startup or during installation, the IDE reports that a package cannot be loaded.

The cause is almost always the PATH. `dpcc.Plugin370.bpl` needs seven more BPLs, and Windows looks for them only
via the PATH.

1. Close the IDE.
2. Run `powershell -NoProfile -File Tools\IdePath.ps1` and read the output. The output is always in German; the
   last line is the result. “…” stands for the BPL folder, 37.0 is the BDS version of Delphi 13 (parameter
   `-BdsVersion`; for Delphi 12 `-BdsVersion 23.0`, then the message names the group dpcc_d12 and the folder
   `Output\Win32\D12\…`):
   - “FEHLT: BPL-Ordner oder BPLs fehlen (…) - erst die Gruppe dpcc_d13 bauen.” (MISSING: BPL folder or BPLs
     missing (…) - build the group dpcc_d13 first; exit code 2): The group has not been built completely. The list
     above shows the missing BPL with “[fehlt]” (missing). Build all projects.
   - “FEHLT: … steht nicht in der PATH-Ueberschreibung der IDE 37.0. Abhilfe: -Action Add” (MISSING: … is not in
     the PATH override of IDE 37.0. Fix: -Action Add; exit code 1): run `-Action Add`.
   - “OK: … steht in der PATH-Ueberschreibung der IDE 37.0, alle BPLs vorhanden.” (OK: … is in the PATH override
     of IDE 37.0, all BPLs present; exit code 0): PATH and BPLs are fine.
   - If the output above contains “Hinweis  : n Delphi-Instanz(en) laufen - Aenderungen wirken erst nach einem
     Neustart.” (Note: n Delphi instance(s) running - changes take effect only after a restart), an IDE is still
     running. Close it.
3. Restart the IDE.

Other causes:

- The PATH entry is in the Windows PATH instead of the IDE's PATH override. See
  [Installation](installation.md#setting-the-ide-path).
- One BPL is older than the others, for example after an aborted build. `Tools\IdePath.ps1` shows the date of each
  BPL. Rebuild the whole group.
- The build was not for Win32. The IDE loads only Win32 packages.

## Is dpcc loaded?

- The splash screen and the About box show “dpcc 0.1.0”.
- **Tools › Options › Third Party** shows the **dpcc** node.
- The log contains “dpcc angemeldet (Code Completion)” (dpcc registered).

## Ctrl+Space shows the IDE's list instead of the dpcc list

dpcc passes the key on to the IDE if it does not serve the file:

| Cause | Fix |
|---|---|
| The file does not end in `.pas`, `.dpr`, `.dpk` or `.inc`. | Expected. |
| The mode is Off or Server. | Expected: in the Server mode the IDE shows its own list with answers from `dpcc.LspServer.exe`. For the dpcc list, select the mode “Plugin” under **Tools › Options › Third Party › dpcc** (on OK in Delphi 13 if the IDE's “Code Insight Manager” field followed in the same dialog, otherwise after restarting Delphi, see [Settings](settings.md#both-places-in-the-options-dialog); in Delphi 12 after restarting Delphi 12, see [Settings](settings.md#switching)). |
| The safety fuse has switched off completion. | The Messages window reports this (see below). Restart the IDE. |
| The dpcc list stayed empty, and Ctrl+Space was pressed a second time at the same position. | Expected, see [Usage](usage.md#ide-list-when-dpcc-finds-nothing). After typing or at another position, Ctrl+Space asks dpcc again. |

## No list opens after the dot

Usually “Code completion” is off in the IDE's Code Insight options (registry value `Auto Code Completions` =
`False`). Then neither the IDE's list nor the dpcc list opens after “.”. A second possible reason: “Auto invoke” is off
(`Auto Invoke` = `False`); then the IDE does not invoke code completion after “.” by itself.

- Plugin mode in Delphi 13: dpcc sets both values to `True` itself when Delphi starts; takes effect after the next
  start.
- Plugin mode in Delphi 12: dpcc opens the list after “.” itself. It depends only on “Open automatically after the
  dot” on the dpcc page and comes only in code (not in a comment or string, not after a number, not with “..”).
  `Auto Invoke` is deliberately `False` there so that DelphiLSP does not open its list as well; dpcc does not touch
  `Auto Code Completions`. The own trigger does not fire while the IDE's list is open.
- Server mode: dpcc sets both values (plus `Auto Code Parameters` and `Declaration Information`) to `True` itself,
  with OK and when Delphi starts; takes effect after the next start. Nothing to do in the IDE's Code Insight options.
  See [Settings](settings.md#options-in-the-server-mode).
- Off mode (DelphiLSP selected): dpcc only reports the difference, in the log (“IDE-Einstellungen: 1 Abweichung: Auto
  Code Completions”) and on the dpcc page in the **IDE** section. Switch on “Code completion” and “Auto invoke” in the
  IDE's Code Insight options.

Locations and expected values for Delphi 12 and 13: [Settings](settings.md#what-dpcc-changes-in-the-ide).

## The list after “.” looks different from the one with Ctrl+Space

Expected while a change to the Plugin mode waits for Delphi to be restarted (in Delphi 13 if the IDE's “Code Insight
Manager” field did not follow in the same dialog): the list that opens by itself after “.” still comes from the
previous provider (DelphiLSP). After the restart dpcc is the provider. If the field followed in Delphi 13, dpcc is the
provider immediately on OK. See [Usage](usage.md#interaction-with-delphilsp).

In Delphi 12 DelphiLSP stays the provider. A change to Plugin takes effect there only after restarting Delphi 12;
until then the list after “.” comes from the mode the session started with. Only if Delphi 12 already starts in the
Plugin mode and dpcc first had to write `Auto Invoke` = `False` at that start (first start without
`dpcc.LspServer.exe`, existing setups) does DelphiLSP still open its own list beside it until the next restart,
because the IDE reads the value only at startup. If the IDE's list is already open, dpcc does not open a second one.

## Server selected, but the original DelphiLSP starts

`dpcc.log` then has “LSP-Umleitung: #n Start von DelphiLSP nicht umgeleitet (<Grund>)” (start of DelphiLSP not
redirected) or no line “LSP-Umleitung: #n …” at all. The lines are described under [LSP server](lsp-server.md#log).

| Cause | Fix |
|---|---|
| The EXE is missing (“dpcc.LspServer.exe nicht gefunden” or “… fehlt: <Pfad>”) or could not be started (“Start von dpcc.LspServer.exe fehlgeschlagen (Fehler n), Originalaufruf”). | Put the EXE into one of the [locations](lsp-server.md#where-dpcc-looks-for-the-exe), for example with the setup component “LSP server” or from the ZIP. The line “Hook beim Anmelden …; EXE: …” names the location dpcc found. |
| Server is selected for the other Delphi version (“Betriebsart Aus” or “Betriebsart Plugin”). | The mode applies per version (`OperatingMode 23.0` or `OperatingMode 37.0`). Select “Server” in the IDE that should redirect. |
| The IDE's Code Insight provider is not DelphiLSP. Then the IDE does not start `DelphiLSP.exe` at all, and there is no line “#n …” in the log. | “Server” with OK sets the provider to DelphiLSP: in Delphi 13 immediately if the IDE's “Code Insight Manager” field followed in the same dialog (an original DelphiLSP that is already running then stays until a project group is opened next), otherwise (and always in Delphi 12) after restarting Delphi. If another provider was selected at startup, Server has become Off (note in the Messages window). |
| Delphi 13: the project group was already open when switching. The IDE starts its server when the first unit of a group is shown and keeps it until the group is closed. | Close the project group and open it again. |
| Delphi 12: Server was only selected in this session. A change of mode takes effect there only after the restart; until then the redirection decides by the mode from startup (“Betriebsart Aus” or “Betriebsart Plugin”). The **dpcc** tab says so (“Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Off.”). | Restart Delphi 12. |
| An original DelphiLSP was already running when switching to Server immediately on OK in Delphi 13 (for example after a change to Plugin or Off in the same session). The notice in the **dpcc** tab says so (“… a DelphiLSP that is already running stays until then.”). | Close the project group and open it again. |
| No hook (“CreateProcessW nicht gefunden, kein Hook” or “Einbau fehlgeschlagen: …”). | Send the log with that line. Without the hook the original always starts. |
| The 64-bit IDE of Delphi 13 is running. | Not supported; the plugin does not load there. Use the 32-bit IDE. |

## Plugin selected, but the built-in server does not start

First read the sentence on the **dpcc** tab of the Messages window (the same one is on the dpcc page below the
operating mode): it says what is selected, who answers right now and from when the choice applies.

- “Plugin selected; for now … answers, the built-in language server of dpcc starts as soon as a source file is shown
  in the editor.”: the built-in server has not been requested yet. It starts by itself as soon as the editor shows a
  source file (`.pas`, `.dpr`, `.dpk`, `.inc`), in the background and without the IDE waiting; `dpcc.log` then has
  “Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Plugin)” and
  afterwards “Frühstart: angestoßen um hh:mm:ss, eingebauter Server bereit nach n ms”. If the sentence stays although
  a source file is shown, the line “Frühstart: nicht angestoßen (<reason>)” names the reason. A request that falls
  into the start (list, parameter help, tooltip) is repeated by dpcc if the cursor or mouse is still at the place and
  no more than 10 s have passed; otherwise `dpcc.log` has “…: Anfrage fiel in den Start des eingebauten Servers;
  nicht nachgeholt (<reason>, n ms nach der Anfrage)”.
- **Delphi 12**, “Plugin selected; for now dpcc.LspServer.exe (PID n) answers, the choice takes effect after
  restarting Delphi 12.”: expected. A change of mode takes effect there only after a restart; `dpcc.log` has
  “Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von
  DelphiLSP; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12”. Remedy: restart Delphi 12.
- **Delphi 13**, “Plugin selected; for now dpcc.LspServer.exe (PID n) answers, until the project group is reopened.”:
  expected. The built-in server and `dpcc.LspServer.exe` never run at the same time; `dpcc.log` has “Eingebauter
  Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP, bis die
  IDE es beendet (Projektgruppe schließen)”. The block only lasts while the process is running (earlier versions:
  until Delphi was restarted). Remedy: close the project group and open it again.

Earlier versions wrote “Eingebauter Server nicht gestartet: dpcc.LspServer.exe läuft noch an Stelle von DelphiLSP …”
instead, even when Server was the intended mode. See [LSP server](lsp-server.md#mutual-exclusion).

## Delphi 12: access violation in IDELSP290.bpl when switching to DelphiLSP

Symptom: under Tools › Options › Editor › Language › Code Insight the code insight manager is set to "Delphi (Language
Server Protocol)" and confirmed with OK while no project is open. Delphi 12 then reports "Access violation at address
… in module 'IDELSP290.bpl'. Read of address 00000000", and the dialog stays open. This is a bug of the IDE, not of
dpcc: it happens just the same when dpcc is not loaded at all and the classic provider was selected before (measured on
28.11.2026 under a debugger; the exception arises in `TLSPKibitzManager.ManagerEnabled` on OK, with no dpcc on the
stack). With a project open and in Delphi 13 it does not occur.

Remedy: close the message and leave the dialog with Cancel; the choice is saved anyway and takes effect after
restarting Delphi. Better open a project first or switch the operating mode on the dpcc page (Tools › Options ›
Third Party › dpcc); there dpcc changes the provider itself (in Delphi 12 always via the registry, effective after
the restart; it does not set the IDE's field there).

## “Server” is greyed out

On the dpcc page, below the radio button, it says “Not available: dpcc.LspServer.exe is not installed (select the
component “LSP server” in the setup).” The plugin did not find the EXE in any of its
[locations](lsp-server.md#where-dpcc-looks-for-the-exe). Fix: run the setup again and select the component “LSP
server”, put the EXE from the ZIP next to the plugin or build it yourself (see
[Installation](installation.md#lsp-server)). Then open the page again.

## The list is empty or incomplete

- “limited (index is being built)”: The index is not finished yet. Wait.
- Warning bar “syntax error in line n”: There is a syntax error before the cursor. A click on the underlined line
  reference closes the list and puts the cursor at the error.
- A unit is missing: If it is in no project, no search path and no library path, dpcc does not know it. See
  [Index and cache](index-cache.md#what-the-index-contains).
- A unit is missing although its file is in the search path: search `dpcc.log` for “Datei nicht lesbar” (file not
  readable). The index skips a file that cannot be read or parsed.
- The index seems outdated: **Rebuild index** on the **dpcc** page (section **Index**).
- If dpcc finds nothing at a position, a second Ctrl+Space there opens the IDE list (see
  [Usage](usage.md#ide-list-when-dpcc-finds-nothing)).

## In server mode the suggestion from a unit not yet in uses is missing

In the Server mode, `dpcc.LspServer.exe` offers symbols from units that are not yet in `uses` (“+ Unit”) only if it
can send the `uses` entry along at a safe spot (see [Usage](usage.md#unit-in-uses-in-server-mode)). Only from two
typed characters on. No such suggestion comes if, in the section of the cursor (interface or implementation):

- there is no `uses` clause yet. Remedy: create the clause with its first unit by hand.
- the first unit name starts at the very left of its line. Remedy: indent it.
- there is no space directly in front of the first unit name (for example `uses{comment}A`). Remedy: put a space in
  front of it.
- the line of the first unit name holds a tab or a non-ASCII character before it, for example an umlaut in a comment
  (`uses {Größe} A`). The IDE counts the column of an additional edit in UTF-8 bytes or tab columns; the insertion
  would otherwise land in the middle of the text. Remedy: take the umlaut or tab out of this line (for example move
  the comment to a line of its own, indent with spaces) or add the unit by hand. Umlauts in other lines do no harm.
- every unit name of the clause is inside a branch of `{$IF …}` or `{$IFDEF …}`. Remedy: name one unit outside the
  branches, for example at the start of the clause.

If such suggestions are always missing, “Add the unit to uses automatically” is off (see
[Settings](settings.md#when-accepting)). The option can also be turned on in the Server mode on the **dpcc** page;
after OK it applies without a restart from the next list on. It is stored as `completion.autoUses` in
`%APPDATA%\dpcc\settings.json`.

The `uses` entry is an undo step of its own: getting back to the state before accepting takes three steps if the start
of a word was typed, otherwise two. The first removes the `uses` entry, the second the inserted name, the third brings
back the typed word start.

## There are no suggestions for DUnitX

DUnitX, DUnit and FireDAC come with the installation only as `.dcu`. Without source code dpcc knows their types from
the packages the IDE has loaded, and their members only once a project names the unit in its `uses`. Constants and
routines outside of types are then missing.

- If the source code is available (for example a clone of DUnitX), enter its folder on the **dpcc** page under
  “Additional source folders”. After that “+ Unit” suggests for example `TestFixtureAttribute` and `Assert`. See
  [Index and cache](index-cache.md#additional-source-folders).
- A reference such as `$(DUnitX)` in a search path only works if the variable is among the environment variables of
  the IDE or the system. Otherwise `dpcc.log` names the path (“… mit unaufgelöstem Verweis übergangen”, skipped with
  unresolved reference).

## Ctrl+click does not jump

Ctrl+click and “Find Declaration” (Alt+↑) go to the Code Insight provider selected in the IDE options. Only if dpcc
is selected there (Plugin mode under Delphi 13) does dpcc jump (see
[Usage](usage.md#when-dpcc-is-selected-as-the-provider)). In Delphi 12 DelphiLSP stays selected in the Plugin mode
too; then DelphiLSP jumps, and the table below does not apply. In the Server mode the IDE jumps itself; the target then comes from `dpcc.LspServer.exe`, and the table below applies only in part.

| Cause | Remedy |
|---|---|
| The target is in a unit without source (known only from a package). Message “unit X is only available as a package”. | Expected: no jump. If the source is available, add its folder under “Additional source folders”. |
| dpcc does not find the unit or cannot resolve the name uniquely (ambiguous overload, `with` with an unknown type). Message “unit X not found” or “"Name" could not be resolved”. | Expected. Check the search paths; see [The list is empty or incomplete](#the-list-is-empty-or-incomplete). |
| The index is still being built (“No jump: the index is still being built. Please click again in a moment.”, for other reasons the addition “The index is still being built.”; dpcc then does not jump later), dpcc is still starting or the answer took longer than 10 seconds (“no answer from dpcc within 10 s”). After 250 ms dpcc jumps by itself, but only until then and only while the cursor stays in the same identifier. | Wait and try again. |
| No message in the Messages window. | `dpcc.log` records every jump without a target in one line `Gehe zu Definition: <outcome> nach <n> ms, <file> <line>:<column> (Maus\|Cursor)` (log lines are not translated), including discarded late answers (“Cursor bewegt”, “andere Datei aktiv”, “neuerer Sprungwunsch”, “zu spät”). |
| Ctrl+click on a use jumps to the declaration, but Ctrl+click on the declaration does not jump to the implementation. | Switch on “Log the flow (log file)”, repeat the jump and send the chain (see [Flow log](#flow-log)): it shows the verdict of `OnTarget` and whether `definition` was asked. |
| A dpcc parameter hint with several overloads is open. | Since this version, Ctrl+Alt+↑/↓ switches the overload there; Alt+↑ goes to the IDE. |
| The dpcc tooltip covers the word. | Hold down Ctrl: mouse and click then go through the tooltip to the editor. |

### Jumping into another package

If a package requires another one (`requires`), dpcc looks for its source `<Name>.dpk` and adds the units of its
`contains` to the project's index. It searches the folders of all reported projects of the group (including those still
loading), the project folder, the search paths, the
[additional source folders](index-cache.md#additional-source-folders) and the folders next to the project folder
(`Packages\<Name>\<Name>.dpk`, one level). The other package does not have to be a project of the group. If a package
project joins the group later, the existing packages reload. If only the compiled package (`.dcp`, BPL) exists, there
is no target; if the source is elsewhere, add its folder under “Additional source folders”.

If dpcc finds no target, the server reports the reason (`dpcc/noTarget`) before the empty answer: `noDocument` (file
unknown to the server), `noIdentifier` (no identifier at the position), `unresolved` (name not resolved),
`unitNotFound` (unit from `uses` not found), `noSource` (unit only available as a package without source),
`inactiveBranch` (inactive `$IFDEF` branch), `other`; plus whether the index is still being built. The server
diagnostic log shows the same reason in the request line (`empty:unitNotFound` …, the name only as a code `name=h…`),
preceded by a line `declaration start` or `definition start`.

## Two tooltips appear

- The IDE reads its switches only at its next start. dpcc switches off Help Insight, tooltip symbol insight and,
  while debugging, tooltip expression evaluation in the Plugin mode (in Delphi 12 in the set of DelphiLSP, which stays
  the provider there). Restart Delphi.
- In addition, dpcc hides the IDE's Help Insight window (for example “TQRCustomBand Type”) at runtime as soon as it
  appears: always with the own tooltip on, otherwise while dpcc's list is open. No restart is needed for this, also
  under Delphi 12, where the registry value alone does not reliably take effect. With dpcc off, the IDE's window
  stays. The log has “Help Insight der IDE: Fenster THelpInsightWindow verborgen …” at the first hide and
  “Help Insight in der Registry (…)” with the values read at startup.
- The dpcc page shows the state in the **IDE** section (“Check now”).
- If you want to keep the IDE's tooltip, switch off “Own tooltip when hovering identifiers” or “Show values while
  debugging”.

## Help Insight is missing after uninstalling

dpcc hands back the provider and the IDE switches only while it is loaded. If it was removed without first selecting
the Off mode and restarting Delphi, select DelphiLSP in the IDE's Code Insight options and switch Help
Insight, tooltip symbol insight and tooltip expression evaluation back on, in Delphi 12 also “Auto invoke” and “Code
parameters”. The registry values are listed under
[Settings](settings.md#what-dpcc-changes-in-the-ide).

## Messages in the Messages window

dpcc writes warnings to the IDE's Messages window and to the log. It shows a dialog on its own in one case only: the
server has crashed twice with the same cause within 10 minutes, and dpcc no longer restarts it on its own (see
[The server has crashed](#the-server-has-crashed)).

| Message | Meaning |
|---|---|
| “dpcc: Server crashed repeatedly – The server ended twice with … within 10 minutes. dpcc no longer restarts it on its own …” | The server stays stopped until it is restarted manually. The prompt “Restart server?” appears for this. |
| “dpcc: … switched off after 3 errors in 5 minutes (last: …) until the IDE is restarted.” | The safety fuse has switched off a feature. It stays off until the IDE is restarted. Errors in dpcc never reach the IDE. |
| “dpcc: source "…" switched off after 3 errors in 5 minutes …” | Only this data source is off; the others keep running. |
| “dpcc: dpcc switched the IDE's Code Insight provider to dpcc; takes effect after restarting Delphi.” | Delphi 13 only: after Plugin mode and OK, if the IDE's “Code Insight Manager” field could not follow (the Code Insight page was not shown with the language Delphi in the same dialog), or at the first start after installation, if `dpcc.LspServer.exe` is missing and Plugin therefore applies; once per session. Until the restart the IDE calls the previous provider. If the field followed in Delphi 13, the message does not appear: the IDE switches immediately on OK. See [Settings](settings.md#both-places-in-the-options-dialog). |
| “dpcc: dpcc switched the IDE's Code Insight provider back to …; takes effect after restarting Delphi …” | After Off mode and OK while Plugin applied, if the field could not follow (Code Insight page not shown with the language Delphi); once per session. If the field followed in Delphi 13, the change applies immediately, without this message. In Delphi 12 the provider already is DelphiLSP in the Plugin mode; after a change of mode with OK the line about the restart appears there instead of this message (see below). |
| “dpcc: Mode Plugin on Delphi 12: dpcc switched the IDE's Code Insight provider back to DelphiLSP; takes effect after restarting Delphi 12. dpcc keeps showing the list, tooltip and parameter hint itself.” | Delphi 12, Plugin mode: at startup dpcc was still the provider (earlier version or selected in the IDE's Code Insight dialog), or Plugin with OK found another provider. dpcc sets DelphiLSP; after the next restart DelphiLSP runs (see [Settings](settings.md#plugin-mode-in-delphi-12)). |
| “dpcc: Delphi 12: dpcc changed Code Insight options of the IDE (…). The IDE reads them only at the next start of Delphi 12; until then the previous ones apply.” | Delphi 12, if dpcc set or restored options in the set of DelphiLSP (such as `Auto Invoke`, `Auto Code Parameters`): at startup (first start after the setup, existing setups) or after OK without a change of mode. If Delphi 12 started in the Plugin mode, DelphiLSP still opens its own list and parameter hint beside dpcc until the restart. After a change of mode with OK the line about the restart appears instead (next row). |
| “dpcc: Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin.” | Delphi 12, after OK with a changed mode (also after a choice in the IDE's Code Insight dialog): OK only saves the choice and sets the IDE options for the next start; until the restart the session keeps working entirely in the mode it started with. The line appears on every changed choice, also when changing to or from Off, and replaces the notices there that describe a change in the running session. If the mode from startup is selected again, it says that no switch is pending any more. See [Settings](settings.md#switching). |
| “dpcc: The Code Insight provider is no longer dpcc …; dpcc is off (mode Off). To turn it on, choose mode Plugin on the dpcc page.” | At startup: dpcc had set itself as the provider, but the IDE started with another one (changed in the IDE options or written back by the IDE). To turn dpcc on, select “Plugin” again. |
| “dpcc: Mode Server: dpcc switched the IDE's Code Insight provider to DelphiLSP; takes effect after restarting Delphi …” | After Server mode and OK coming from Plugin or another provider, if the field could not follow (as above). Only after the restart does the IDE start `dpcc.LspServer.exe`. If the field followed in Delphi 13, the change applies immediately, without this message. In Delphi 12, after a change of mode with OK the line about the restart appears instead (see above). |
| “dpcc: Mode Server: the next time the IDE starts its Code Insight server (next time a project group is opened), dpcc.LspServer.exe starts instead of DelphiLSP.exe; a DelphiLSP that is already running stays until then.” or “dpcc: Mode Off: the next time a project group is opened, the IDE starts the original DelphiLSP again …” | Delphi 13: after a change between Off and Server. The Server message also appears after an immediate change to Server (Delphi 13) when an original DelphiLSP was already running (for example after a change to Plugin or Off in the same session). Close the project group and open it again. In Delphi 12 neither appears; there the change takes effect after the restart (line about the restart, see above). |
| “… For the server, dpcc turned on in the IDE's Code Insight options: …. The IDE reads these options only at the next start of Delphi; until then the previous ones apply.” | Follows one of the two lines above, or appears alone at startup (for example at the first start after installation with the default Server), when dpcc turned on `Auto Code Completions`, `Auto Invoke`, `Auto Code Parameters` or `Declaration Information` for the Server mode. Restart Delphi; then the IDE also asks the server with them. |
| “dpcc: Mode Server is off: another Code Insight provider is selected in the IDE options (…).” | At startup: Server was selected, but the provider is neither DelphiLSP nor empty. dpcc counts as Off. Select DelphiLSP there and “Server” on the dpcc page. |
| “dpcc is selected as the Code Insight provider for Delphi in the IDE options …” | Once per session if dpcc is the selected provider: Ctrl+click goes through dpcc, Error Insight and the other DelphiLSP services are missing. See [Usage](usage.md#when-dpcc-is-selected-as-the-provider). In Delphi 12 only in the session before the provider is DelphiLSP again after the restart. |

## The server has crashed

- If the server ends unexpectedly, dpcc restarts it and sends the open files again.
- If it ends twice with the same cause within 10 minutes, dpcc no longer restarts it on its own, so the error does
  not recur in a loop. The Messages window reports this (“Server crashed repeatedly”), and dpcc asks “Restart
  server?”. With **Yes** it restarts, and the count starts over. With **No** it stays stopped until the IDE is
  restarted.
- The cause is in the log.

## The IDE crashes with a stack overflow in clr.dll

Symptom: the IDE terminates with a stack overflow; the crash dump shows `clr.dll` and a background thread of the IDE
(such as Error Insight) calling .NET code. In one case that was examined, the floating-point setting was the reason:
the “Invalid” exception was unmasked in the x87 control word, and `System.Default8087CW` of the shared RTL was `$137A`
instead of `$033F` (the Delphi RTL default, all exceptions masked). The dump does not show who changed it (the IDE, an
expert, a package).

### Delphi 12: crash when showing a unit with a floating-point number

Symptom: without a countermeasure, Delphi 12 (`bds.exe` 29.0) crashes (stack overflow in `clr.dll`, exception code
`0xc00000fd`) as soon as a unit with the first floating-point number of the session (for example `4.90` or `1e5`)
becomes visible in the editor. A Ctrl+click that opens such a unit is enough.

The cause is a bug in the IDE, not dpcc: the IDE's managed parser for code folding and Error Insight fails on this
floating-point number because “Invalid” is unmasked in the x87 control word (see above). It runs only when the Code
Insight manager of Delphi 12 is not DelphiLSP, for example with the classic provider or with dpcc as the manager.
With DelphiLSP as the provider the crash does not occur. Delphi 13 is not affected. Delphi CE 12.1 Patch 1 does not
fix it.

Since this version, DelphiLSP stays the manager in Delphi 12 in every dpcc mode, Plugin included (see
[Settings](settings.md#plugin-mode-in-delphi-12)); the parser then does not run. What remains:

- the session in which dpcc sets a formerly entered manager dpcc back to DelphiLSP (until the restart);
- another manager selected by hand;
- the session after a change of manager in the IDE's Code Insight dialog (until the restart).

For these cases the [floating-point guard](#floating-point-guard-delphi-12) stays on: while dpcc is loaded, it
catches this fault in every mode, the IDE does not crash, and `dpcc.log` records the intervention. This does not
change the default after installation; it stays the Server mode.

Remedy, needed only if the guard is switched off or a crash still occurs:

1. Under **Tools › Options › Editor › Language › Code Insight** select “Delphi (Language Server Protocol)” (DelphiLSP)
   again, or after dpcc has set it back, restart Delphi 12; until then, do not show a unit with a floating-point
   number. Every dpcc mode (Off, Plugin, Server) works with DelphiLSP in Delphi 12.
2. Only if a manager other than DelphiLSP is to stay selected, one of these two by hand:
   - Set the text value `ErrorInsightLevel` = `0` under
     `HKCU\Software\Embarcadero\BDS\23.0\Editor\Source Options\Borland.EditOptions.Pascal` **before** Delphi starts.
     Set at runtime it has no effect. The error marks (Error Insight) are then gone.
   - Start Delphi with the environment variable `COMPlus_JITMinOpts=1`, for example from a batch file:

     ```bat
     set COMPlus_JITMinOpts=1
     start "" "<Delphi folder>\bin\bds.exe"
     ```

dpcc itself does not set `ErrorInsightLevel`. Turning code folding off or `Error Insight` = `False` does not prevent
the crash.

### Floating-point guard (Delphi 12)

Delphi 12 only: dpcc catches exactly this floating-point fault in the IDE's parser (an unmasked x87 exception in
`clr.dll` or `clrjit.dll`) instead of letting the IDE crash. It masks the exception only in the affected thread and
lets it continue; floating-point faults in other code are left alone, and no IDE setting is changed. At most 32
interventions per session; after that, further faults pass through unchanged.

| Switch | Values | Effect |
|---|---|---|
| DWORD `FpuGuard` under `HKCU\Software\dpcc\IdePlugin` | 1 = on, 0 = off; if missing, on (default) | read when Delphi starts |
| Environment variable `DPCC_FPUGUARD` | `1` = on, `0` = off; other values are ignored | takes precedence over the DWORD |

Lines in `dpcc.log` (always in German):

| Line | Meaning |
|---|---|
| `Gleitkomma-Schutz an (Delphi 12; Vorgabe dieses Stands), Handler eingebaut: …` | At startup: on (“an”) or off (“aus”) and where the switch comes from (`Vorgabe dieses Stands` = default, `DWORD FpuGuard = 0`, `Umgebungsvariable DPCC_FPUGUARD=1`). In Delphi 13: “nicht aktiv in dieser Delphi-Version” (not active in this Delphi version). |
| `Gleitkomma-Schutz hat eingegriffen (1 von höchstens 32): STATUS_FLOAT_INVALID_OPERATION in clrjit.dll+$… …` | One intercepted crash. |
| `Gleitkomma-Schutz abgebaut: 1 Eingriff(e); …` | At shutdown: interventions in this session. |

### Floating-point setting in the log

dpcc never changes the process default or the main thread's control word (the floating-point guard masks only the
affected thread during an intervention, see above). It only reads them and writes these lines to `dpcc.log` (log
lines are always in German):

| Line | Meaning |
|---|---|
| `Gleitkomma beim Start: Vorgabe $033F (alle maskiert); Hauptthread $033F (alle maskiert); MXCSR Vorgabe $1F80, Hauptthread $1F80` | State when dpcc registers: the process default (“Vorgabe”) and the main thread's control word (“Hauptthread”) with the unmasked exceptions (“nicht maskiert: …”, or “alle maskiert” = all masked), plus the SSE setting (MXCSR) as hex only. |
| `Gleitkomma geändert nach 95 s (Meldung 1 von höchstens 20): Vorgabe $033F (alle maskiert) → $137A (nicht maskiert: Invalid, ZeroDivide); Hauptthread unverändert $033F (alle maskiert)` | Something changed the setting after dpcc registered (seconds since then); old → new value, separately for the default and the main thread. “Masken gleich” means only precision or rounding differ. |

The check runs on the main-thread watchdog's cycle (about every 50 ms, two reads). A line is written only when
something changed, at most 20 per session; the last one ends with “weitere Änderungen werden nicht mehr gemeldet” (no
further changes will be reported). With the [flow log](#flow-log) switched on, the change line also goes there.

If one of these lines says “nicht maskiert: Invalid”:

1. Compare the time of the change line with what happened at that moment (package loaded, project opened, tests
   started).
2. Switch off other experts and design packages (such as TestInsight) for a test, restart the IDE and look at the
   start line again. If everything stays at `$033F (alle maskiert)`, the change comes from one of those switched off.
3. Pass the lines together with the crash dump to the maker of that expert or to Embarcadero.

## Logs

### dpcc.log

| | |
|---|---|
| Location | `%LOCALAPPDATA%\dpcc\Logs\dpcc.log` |
| Older files | `dpcc.1.log` to `dpcc.4.log`; at most 5 files of 1 MB each |
| Contents | startup and unloading, selected Code Insight provider, language, errors with version, feature, error class, message and call stack |
| Never contained | source code from the editor |

Names and paths are made unrecognizable in the log. dpcc writes real names only if the DWORD value `LogNames` = 1 is
set under `HKCU\Software\dpcc\IdePlugin`. The log is then no longer anonymous; check it before passing it on.

Several IDE instances share the folder; a lock prevents them from interfering with each other.

### Flow log

For detailed troubleshooting, dpcc writes the flow of every action to a log of its own (formerly “diagnostic log”):
for Ctrl+click or “Find Declaration”, completion, hover and parameter hints one line per step, from the IDE's call to
the result. All lines of one action carry the same ID (`#12 Sprung: …`, `#13 Vervollständigung: …`; the log lines
are in German); the last line of a chain says where and why it ends. As before, the log also contains the IDE's other
calls to the Code Insight manager.

To switch it on:

1. **Tools › Options › Third Party › dpcc**, section **IDE**: check “Log the flow (log file)” and confirm with OK.
   This takes effect immediately, without a restart. The Messages window (group dpcc) names the file (“dpcc: The flow
   is logged to …”), so does the hint on the check box.
2. Or by hand as before: create the DWORD value `Diagnose` = 1 under `HKCU\Software\dpcc\IdePlugin` and restart the
   IDE. It is the same value; the page shows it as checked.

| | |
|---|---|
| Location | next to the plugin BPL: `dpcc.IDE.Expert290.log` (Delphi 12) or `dpcc.IDE.Expert370.log` (Delphi 13), for example `Output\Win32\Debug\Bpl\dpcc.IDE.Expert370.log` |
| Older files | `dpcc.IDE.Expert370.1.log` to `….4.log`; at most 5 files of 1 MB each |
| Contents | one line per step with the time: the IDE's entry point, every early exit with its reason, the server's answers, the result returned to the IDE. Files only by name, positions as line:column |
| Never contained | folders and the user name (replaced), source code except the one word at the position |

Example: Ctrl+click on the name of a method in the class (line 12), jump to the implementation (line 40):

```
10:15:02.114 #7 Sprung: Eintritt IOTACodeInsightManager.GotoDefinition(Index -1), Datei Haupt.pas
10:15:02.115 #7 Sprung: Stelle der IDE keine (nur Index), Strg True, Cursor 12:15 (Editorspalte 15), Maus über Bezeichner 12:16, gefragt 12:16 (Maus)
10:15:02.115 #7 Sprung: Stelle Haupt.pas 12:16 (Maus), Wort „Rechne“
10:15:02.118 #7 Sprung: declaration: Haupt.pas 12:15 nach 3 ms
10:15:02.118 #7 Sprung: OnTarget ja (Datei gleich; Zeile ja, 12 | 12; Stelle im Wort ja, Spalte 16, Ziel ab 15)
10:15:02.121 #7 Sprung: definition: Haupt.pas 40:20
10:15:02.121 #7 Sprung: Antwort der Sitzung nach 6 ms: Haupt.pas 40:20
10:15:02.121 #7 Sprung: Ergebnis an die IDE: True, Haupt.pas Zeile 40; gleich der Ausgangsstelle: nein
```

If the declaration does not jump, the chain shows the step where it stops: `OnTarget nein (Datei verschieden …)` with
“definition nicht gefragt” (the IDE and the server spell the file differently), `definition: leer`, or a `definition`
that points back to the declaration, and finally `gleich der Ausgangsstelle: ja (die IDE bleibt in derselben Zeile)`
(the IDE stays on the same line). Whether the server found a pair of declaration and implementation is in the
[server diagnostic log](#server-diagnostic-log), in the `declaration` or `definition` line at the same time:
`pair=found pairChosen=implementation` or `pair=none:<reason>` with `pairSame` (places of the routine) and
`pairVariant` (of those, with matching parameter types). Reasons: `noUnit` (unit of the target not in the index),
`noSymbol` (routine not found there), `single` (only one place, no second half), `params` (several places, but the
parameter types do not match).

What to send:

1. Switch on “Log the flow (log file)” (OK).
2. Perform the action once, for example Ctrl+click on the declaration.
3. Send the lines with this ID from the flow log, plus `dpcc.log` and the server diagnostic log of the same day.
   Look at them before passing them on: file names and the word at the position are in plain text.
4. Switch it off again.

To switch it off: uncheck and OK (immediately) or delete the registry value or set it to 0. Measuring the slowest
calls on unload and the hangs without a dpcc action (see below) follow the switch only after the next IDE start.

### Hangs and slow actions

A watchdog checks every 50 ms whether the IDE's main thread responds. Together with the times of dpcc actions it
writes these lines to `dpcc.log` (the log itself is in German):

| Line | Meaning |
|---|---|
| `Hauptthread hängt seit 260 ms in Vervollständigung öffnen` | The IDE has not responded for 250 ms or more while dpcc runs this action. Written immediately, even if the IDE never recovers. |
| `Hauptthread hing 1300 ms in Vervollständigung öffnen` | The IDE responds again; total duration of the hang. |
| `Hauptthread: Symbolhinweis: 87 ms` | A dpcc action held up the IDE for 50 ms or more without a hang. |
| `Hauptthread wartete 340 ms auf Server textDocument/completion: Zeitlimit` | The IDE waited 100 ms or more for the server; outcome: `Antwort` (answer), `Zeitlimit` (timeout), `abgebrochen` (cancelled) or `Fehler` (error). |
| `Hänger mit dpcc-Aktivität in dieser Sitzung: 3, längster 1300 ms, …` | Summary on unload if there were hangs. |

The lines are throttled: at most one line per action and minute (`dazu n weitere …` counts the skipped ones), at most
5 hangs per minute individually (`… nicht einzeln protokolliert, zusammen n ms`). If the IDE hangs without a dpcc
action (for example while compiling), dpcc writes nothing. Modal dialogs do not count as hangs, nor does time in which
the IDE was stopped in a debugger.

With `Diagnose` = 1 or “Log the flow (log file)” at IDE start (see above), hangs without a dpcc action also appear in
the flow log as `… ohne dpcc-Aktivität`, and on unload it lists the 10 slowest calls, server requests and completion
queries.

### Server diagnostic log

The server writes an anonymous log of its requests and index builds to
`%LOCALAPPDATA%\dpcc\Logs\Diagnose\diag-<date>-<process>.log`, one file per day and process, kept for 7 days
(`diagnostics.log`, `diagnostics.logDays` in `settings.json`).

It reports the memory of the IDE process in “mem” lines: at the start and at the end of every index build and at least
every 10 minutes, as soon as a request ends. Example:

```
14:02:10.521 mem indexDone private 104 MB peak 127 MB ws 118 MB free 2003 MB index 56 MB units 2027 lib 1481 docs 0 trees 0 0 MB dcp 4 27 kb loaded 703 pinned 701 evictable 2 1 MB cold 1324 catalog 13 MB loads 15 evicted 0 loadms 0.2 max 3.6
```

| Field | Meaning |
|---|---|
| `indexStart`, `indexDone`, `periodic` | occasion: start or end of a build, regular line |
| `private` | private bytes of the whole IDE process (committed private memory) |
| `peak` | highest value of `private` since the IDE started |
| `ws` | working set (memory in RAM; drops when paged out, `private` does not) |
| `free` | largest contiguous free region of the address space; if it gets small, “Out of memory” looms despite free RAM |
| `index` | estimated memory of the symbol index: loaded units and catalog |
| `units`, `lib` | units in the index, of which from the library |
| `docs` | documents open at the server |
| `trees` | syntax trees and their estimated memory |
| `dcp` | remembered compiled packages (`.dcp`) and their names in KB |
| `loaded`, `pinned`, `evictable` | units with all symbols in memory; of which pinned (never released) and releasable, with their memory (limit 32 MB). See [Library on demand](index-cache.md#library-on-demand) |
| `cold` | units only in the catalog |
| `catalog` | estimated memory of the catalog of all units |
| `loads`, `evicted` | units loaded on demand and released again since the server started |
| `loadms`, `max` | duration of loading on demand in ms: median of the recent loads and maximum |

“run start … mem n MB” and the “index … mem n MB” lines also give the private bytes of the process.

## The IDE uses a lot of memory

- The “mem” lines of the server diagnostic log show how much of it is due to the index (see above).
- Of the library, the index keeps only the units the projects reach or often need permanently in memory; it loads the
  others on demand and releases them again. See [Index and cache](index-cache.md#library-on-demand).
- The Office type libraries and WinRT stay in memory only with their catalog; dpcc loads their symbols on demand. See
  [Index and cache](index-cache.md#office-type-libraries-and-winrt).
- Only the 16 most recently used files keep their syntax tree in the server; for older ones it builds the tree again on
  the next access. When the IDE closes a file, dpcc releases it in the server.
- A file outside the project group gets a workspace of its own. It goes away again when the last of its files is
  closed.
- When the server ends (restart, Delphi exiting), dpcc releases the whole index. If requests are still running and
  do not end in time, the release follows as soon as they are done.

## Settings back to default

- One option: set it back to the default by hand on the **dpcc** page; the defaults are listed under
  [Settings](settings.md).
- Everything: see [Settings](settings.md#storage).
