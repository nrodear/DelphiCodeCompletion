[Deutsch](../de/settings.md) | English | [Français](../fr/settings.md)

# Settings

[Overview](index.md) › Settings

The options are under **Tools › Options › Third Party › Code Completion - dpcc**. This is a single page without subpages.

## The page

- The operating mode with three radio buttons is at the top, followed by the sections **Completion**, **When
  accepting**, **Parameter hint and tooltip**, **Index** and **IDE**.
- The options below apply in the Plugin and Server modes alike: dpcc shows the same windows in both. In the Off mode
  they are grayed out, including “Additional source folders” and the “Reset history” button. Only “Rebuild index”,
  “Check now” and “Log the flow (log file)” remain available there.
- “Add the unit to uses automatically”, “Show reserved words in the list”, “Never suggest and never add to uses” and
  “Additional source folders” are stored in `%APPDATA%\dpcc\settings.json`. The dpcc language server reads the file
  itself, the built-in one as well as `dpcc.LspServer.exe`; the first three apply without a restart, from the next
  list on.
- “Show values while debugging” is grayed out as long as “Own tooltip when hovering identifiers” is off.

Settings are saved with **OK**. Exceptions: “Reset history” and “Rebuild index” take effect immediately, “Check
now” only reads. “Log the flow (log file)” and “Ctrl+click: help out when the IDE does not jump” (Delphi 12 only)
take effect after OK without a restart, and so does “Offer knowledge to other plugins”.

Some former options are no longer on the page and have fixed values (see [Fixed values](#fixed-values)).

The “Registry value” column gives the name under `HKCU\Software\dpcc\IdePlugin`, the “Key” column the name that dpcc
uses in hints and in `settings.json`. “–” under “Registry value”: the option is not stored in the registry but in
`settings.json` (see [Storage](#storage)).

## Operating mode

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Mode (three radio buttons) | `OperatingMode 23.0` (Delphi 12) or `OperatingMode 37.0` (Delphi 13); with an own registry profile (`bds -r <profile>`) `OperatingMode <profile> 23.0` or `… 37.0` | `operatingMode` | Server (Plugin without `dpcc.LspServer.exe`) | Separately per Delphi version (and per registry profile): `off`, `plugin` or `server`. Replaces the former master switch “Code Insight by dpcc” (`Enabled`, shared by all versions). In **Plugin** and **Server**, dpcc works with the same windows of its own (list, tooltip, parameter hint); the only difference is where the language server runs: in Plugin built into the IDE, in Server as a separate process, `dpcc.LspServer.exe`, which the plugin starts and stops itself. If the EXE is missing, the built-in language server works in Server as well, and the sentence below the mode says so. The former redirection of `DelphiLSP.exe` no longer exists (see [LSP server](lsp-server.md#what-has-changed)). The built-in language server and `dpcc.LspServer.exe` never work at the same time. For the IDE, Plugin and Server are the same: in Delphi 13 dpcc is the Code Insight provider in both; a change to or from Off switches it, on OK if the IDE's “Code Insight Manager” field followed in the same dialog, otherwise after restarting Delphi. In Delphi 12 the provider stays DelphiLSP in all three modes (see [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)); DelphiLSP runs beside dpcc there. A change between Plugin and Server changes nothing in the IDE: in Delphi 13 it takes effect on OK at once (dpcc stops the running language server and starts the other one). In Delphi 12 every change of mode takes effect only after restarting Delphi 12: OK only saves the choice, and until then the session keeps working in the mode it started with. With Off, dpcc stops a running `dpcc.LspServer.exe`. See [Switching](#switching) and [Both places in the options dialog](#both-places-in-the-options-dialog). |

The three radio buttons and their text on the page:

| Radio button | Text below it |
|---|---|
| “Off – Delphi works without dpcc” | “Delphi uses its own Code Insight provider (DelphiLSP); dpcc shows no windows and starts no language server.” |
| “Plugin – Code Insight by dpcc in the editor” | “dpcc shows its own list, tooltip and parameter hint in the editor; its language server runs inside the IDE. In Delphi 13, dpcc becomes the Code Insight provider for this; switching takes effect on OK if the IDE's “Code Insight Manager” field (Editor › Language, language Delphi) followed in the same dialog, otherwise after a restart. In Delphi 12, DelphiLSP stays the provider (Error Insight, Ctrl+click) and dpcc works beside it.” |
| “Server – dpcc.LspServer.exe as a separate process (default)” | “The same windows as Plugin, but the language server runs as a separate process, dpcc.LspServer.exe, which dpcc starts itself. The index is kept outside the IDE, and a crash of the server does not take the IDE down. For the IDE the same applies as for Plugin. Delphi 13 switches between Plugin and Server on OK at once; in Delphi 12 every change of mode takes effect after a restart.” |

Below the three options there is one sentence saying **who answers right now**. It is measured, not read from the
registry: from the state of the dpcc language server (the built-in one or `dpcc.LspServer.exe` with its process ID and
a liveness check) and the liveness of the IDE's `DelphiLSP.exe`. The sentence always names the selected mode, who
answers and, if that differs, from when the choice applies or what starts next. It is measured when the page opens;
“Check now” measures again. The measurement waits for nothing and searches no files.

| Situation | Sentence |
|---|---|
| Server, `dpcc.LspServer.exe` is running (Delphi 13) | “Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc) answers.” |
| Server, `dpcc.LspServer.exe` is running (Delphi 12) | “Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers.” |
| Server, no source file shown in the editor yet | “Server selected; for now nobody answers, dpcc.LspServer.exe starts as soon as a source file is shown in the editor.” |
| Server, `dpcc.LspServer.exe` has ended | “Server selected; dpcc.LspServer.exe (PID 1234) has ended, dpcc restarts it with the next request.” |
| Server, `dpcc.LspServer.exe` is missing | “Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers.” Before the first source file: “Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc starts as soon as a source file is shown in the editor.” |
| Plugin in Delphi 12 | “Plugin selected; the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers.” |
| Plugin, no source file shown in the editor yet | “Plugin selected; for now nobody answers, the built-in language server of dpcc starts as soon as a source file is shown in the editor.” |
| Delphi 12, a change is pending | “Plugin selected; for now dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12.” |
| Delphi 13, right after a change between Plugin and Server | “Server selected; for now the built-in language server of dpcc answers, until dpcc stops this language server.” |
| The start of the language server is held back (lock time after a failure, crashed twice the same way) | “Server selected; nobody answers because dpcc.LspServer.exe is blocked.” |
| Off | “Off selected; DelphiLSP from Embarcadero answers.” If no DelphiLSP is running: “Off selected; dpcc does not answer, DelphiLSP from Embarcadero is not running at the moment.” |

The same sentence appears on the **dpcc** tab of the Messages window: once after Delphi has started and after that
only when it changes (for example when the dpcc language server starts, when `dpcc.LspServer.exe` ends, or after OK).
See [Switching](#switching).

- **Off** (formerly “master switch off”): Delphi works with its own Code Insight provider (DelphiLSP,
  `Insight Manager` = `Borland.CodeInsight.LSP.Pascal`). dpcc shows no windows and starts no language server.
- **Plugin** (formerly “master switch on”; default only if `dpcc.LspServer.exe` is missing): dpcc shows its own list,
  tooltip and parameter hint with the built-in language server. In Delphi 13 dpcc is the Code Insight provider for
  this (`dpcc.CodeInsight`). In Delphi 12 DelphiLSP stays the provider, and dpcc works beside it (see
  [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)).
- **Server** (default after installation): like Plugin, except that the language server runs as a separate process,
  `dpcc.LspServer.exe`, which the plugin starts itself. See [Server mode](#server-mode).

### Plugin and Server in Delphi 12

In Delphi 12 the IDE's Code Insight manager stays DelphiLSP in the Plugin and Server modes (`Insight Manager` =
`Borland.CodeInsight.LSP.Pascal`), and `DelphiLSP.exe` keeps running beside dpcc. With any other manager Delphi 12
runs an IDE parser that can crash (see
[Troubleshooting](troubleshooting.md#delphi-12-crash-when-showing-a-unit-with-a-floating-point-number)), and a change
of manager on OK switches only halfway there (see [Both places in the options dialog](#both-places-in-the-options-dialog)).
dpcc shows its windows beside it; the answers come from the built-in language server in Plugin and from
`dpcc.LspServer.exe` in Server. So it is not an error that the “Code Insight Manager” field (Editor › Language) keeps
showing “Delphi (Language Server Protocol)” there: who answers is said by the sentence below the
[mode](#operating-mode) and on the **dpcc** tab of the Messages window.

| Plugin and Server modes | Delphi 12 | Delphi 13 |
|---|---|---|
| IDE's Code Insight manager | DelphiLSP; `DelphiLSP.exe` runs | dpcc (`dpcc.CodeInsight`) |
| List, documentation next to the list, tooltip, parameter hint | dpcc | dpcc |
| Error marks (Error Insight) | DelphiLSP | missing |
| Ctrl+click, “Find declaration” (Alt+↑) | DelphiLSP; if the IDE does not jump on Ctrl+click, dpcc helps out (option “Ctrl+click: help out when the IDE does not jump”, see [IDE](#ide)) | dpcc |
| Opening after “.” | dpcc's own trigger, only in code (not in a comment or string); “Open automatically after the dot” applies | the IDE calls dpcc |
| Parameter hint on “(” and “,” | dpcc's own trigger, only in code | the IDE calls dpcc |
| Other IDE triggers (“[”, “<” in XMLDoc, “;” after an accepted constructor, “'” in `FieldByName(`), opening after the IDE's typing delay | not available; Ctrl+Space opens the list | as before |
| Ctrl+Space, Ctrl+Shift+Space, Alt+Enter | dpcc's own key binding | dpcc's own key binding |
| Second Ctrl+Space after an empty dpcc list | the IDE's list (DelphiLSP) | no IDE list, it asks dpcc again |
| IDE options dpcc sets | in DelphiLSP's set, without the provider (see [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)) | at the locations of the Plugin and Server modes, plus the provider |
| Change to or from Off | after restarting Delphi 12, like every change of mode there: OK only saves the choice and sets the IDE options for the next start; until then the session keeps working in the mode it started with (see [Switching](#switching)) | on OK immediately if the “Code Insight Manager” field followed, otherwise after a restart |
| Change between Plugin and Server | after restarting Delphi 12 | on OK at once; dpcc only swaps the language server, nothing changes in the IDE |

- **Existing setups**: if Delphi 12 was in the Plugin or Server mode with `dpcc.CodeInsight` as the manager so far,
  dpcc sets the manager back to DelphiLSP at the next start. This takes effect after one more restart of Delphi 12;
  until then dpcc is still the manager. The Messages window says so once: “Mode Plugin on Delphi 12: dpcc switched
  the IDE's Code Insight provider back to DelphiLSP; takes effect after restarting Delphi 12. dpcc keeps showing the
  list, tooltip and parameter hint itself.”
- **dpcc chosen in the IDE dialog** (Editor › Language › Code Insight, field “Code Insight Manager”): counts as a
  request for the Plugin mode (a selected Server mode stays Server), which like every change of mode takes effect only
  after restarting Delphi 12. dpcc sets the manager in the registry back to DelphiLSP, effective after a restart.
  Choosing DelphiLSP there while Plugin or Server applies changes nothing. Another manager counts as Off at the next
  start.
- The [IDE](#ide) section of the page shows “Mode Plugin (Delphi 12): the IDE's Code Insight provider stays DelphiLSP
  (…); dpcc shows the list, tooltip and parameter hint next to it itself.” (in Server “Mode Server (Delphi 12): …”).
  If dpcc is still entered as the provider there, the check names the reason “Delphi 12: in modes Plugin and Server
  DelphiLSP stays the Code Insight provider; dpcc switches it back to DelphiLSP (takes effect after restarting
  Delphi 12).”
- Delphi 13 is not affected.

### Server mode

- Server is the Plugin mode with one difference: the language server does not run inside the IDE but as a separate
  process, `dpcc.LspServer.exe`. The plugin starts it itself (as a child process of `bds.exe`), speaks the Language
  Server Protocol with it and stops it when unloading; it also ends with the IDE.
- dpcc shows the list, tooltip and parameter hint itself, looking the same as in Plugin. All options of the page apply
  in both modes.
- Advantage: the index is kept outside the IDE, and a crash of the server does not take the IDE down.
- For the IDE the same applies as in Plugin: in Delphi 13 dpcc is the Code Insight provider, in Delphi 12 it stays
  DelphiLSP (see [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)). dpcc sets the same IDE switches
  (see [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)); a change between Plugin
  and Server writes nothing in the IDE. dpcc does not set `ErrorInsightLevel`.
- The EXE has its own storage, `%LOCALAPPDATA%\dpcc.LspServer` (index cache, logs), separate from
  `%LOCALAPPDATA%\dpcc`. In the Server mode, “Rebuild index” hits the index of the EXE.
- “Server” can only be selected if dpcc finds the EXE. Otherwise the radio button is grayed out with “Not available:
  dpcc.LspServer.exe was not found (put the EXE from the ZIP next to the plugin or build it yourself).” below it. If Server is
  already selected, it stays selected; the built-in language server then works, and the sentence below the mode says
  so. The hint on the radio button names the location found (“Program: …”).
- If the version of the EXE does not match the plugin, a line appears in `dpcc.log` and on the **dpcc** tab; the
  server works nevertheless.
- Details, locations of the EXE and log lines: [LSP server](lsp-server.md#server-mode). What has changed compared with
  the former Server mode (redirection of `DelphiLSP.exe`): [LSP server](lsp-server.md#what-has-changed).
- Not supported: the 64-bit IDE of Delphi 13 (`bin64\bds.exe`). The plugin is 32-bit.

## Completion

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Open automatically after the dot | `OpenAfterDot` | – | on; start value taken once from the IDE (see [After updating](#after-updating)) | After “.” the list opens by itself. Off: dpcc reports no Code Insight to the IDE after “.” (`GetCodeInsightType('.')` returns “none”), no list opens; Ctrl+Space still opens it, the other triggers (“(”, “[”, “<” in XMLDoc, “;” after a constructor) stay. Takes effect after OK immediately, without a restart. Under Delphi 13 the IDE in addition opens after “.” only if Code completion and Auto invoke are on in dpcc's set; dpcc sets both itself in the Plugin and Server modes (see [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)). In Delphi 12 dpcc opens the list after “.” itself (only in code, see [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)); the switch applies there just the same. Replaces “Auto invoke” in the IDE dialog (see [IDE Code Insight](#ide-code-insight)). Locked in the Off mode. |
| Open on typing from characters (0 = never): | `AutoMinChars` | `completion.autoMinChars` | 0 | 0 to 10; default 0 = off (as before opening while typing existed), to switch it on set e.g. 5. When you type a name without a dot before it, the list opens only once the word before the cursor has this many characters; below that dpcc does not ask the server. 0 = typing never opens it. Ctrl+Space opens it at any length; nothing changes after “.” and for the other triggers. So that the IDE does not additionally open its own list while typing, dpcc sets `Auto Invoke Delay` = -1 in the Plugin and Server modes (see [below](#what-dpcc-changes-in-the-ide)). See [Usage](usage.md#opening-while-typing). |
| While typing, show: | `CompletionListMode` | `completion.listMode` | Only matches | “Only matches” (`filter`), “All entries, matches on top” (`all`), “Matches, then the rest dimmed” (`rest`, under the heading “More entries”). Applies to member lists after “.” (fixed). |
| Visible rows of the list: | `VisibleRows` | `completion.visibleRows` | 9 | 5 to 20 rows. |
| Automatic width | `ListWidth` | `completion.listWidth` | on (`ListWidth` = 0) | In the same row as “Visible rows of the list”. On: the list grows with the widest entry. Off: the width last dragged (240 to 720). Dragging the right edge of the list also sets the width. |
| Show documentation of the selected entry next to the list | `CompletionDocs` | `completion.docs` | on | Next to the list, the selected entry shows what its row does not already show: full declaration, note on deprecated, summary from the XMLDoc or comment, overloads. Without such content the area stays away. Appears about 250 ms after selecting, loads in the background, never takes the focus. See [Usage](usage.md#documentation-of-the-selected-entry). Takes effect immediately after OK, without a restart. Locked in the Off mode. dpcc does not read the values `PanelWidth` and `PanelCollapsed` of the former detail panel. |
| Show reserved words in the list | – | `completion.keywords` | on; start value taken once from the IDE (see [After updating](#after-updating)) | Keywords such as `begin`, `if` or `procedure` in the list, depending on the position, never after “.”, only after a typed character. Off: the server leaves them out. Stored in `%APPDATA%\dpcc\settings.json` under the key the server reads; a value already set there applies and shows on the page. Takes effect after OK without a restart, from the next list on: the server reads the file again as soon as it changes. The option replaces “Show reserved words” in the IDE dialog. The built-in language server and `dpcc.LspServer.exe` read the same file; the value applies in Plugin and Server alike. Locked in the Off mode. |
| Show the IDE's code templates in the list | `IdeTemplates` | – | on | The IDE's code templates (live templates such as `for`, `try..finally`, `case`, including your own) appear as entries of the list (kind “template”), only after a typed character and only where they fit, never after “.”. dpcc does not offer templates without a context. Accepting inserts the template through the IDE, with its points and scripts. dpcc does not change the template options in the IDE's Code Insight dialog (see [IDE Code Insight](#ide-code-insight)). See [Usage](usage.md#ide-code-templates). Takes effect immediately after OK, without a restart. Locked in the Off mode. |
| Frequently and recently chosen entries first | `Learning` | `completion.learning` | on | Learned ranking: accepted entries get a bonus in the ranking. From 5 acceptances on, an entry counts as “frequent”. Stored in `%APPDATA%\dpcc\usage.json`, at most 5,000 entries. |
| Button “Reset history” | – | – | – | To the right of “Frequently and recently chosen entries first”. Clears the learned ranking immediately; after that the button stays grayed out until the dialog closes. |
| “Complete statement” command (Alt+Enter) | `StatementCommand` | – | on | Alt+Enter in the editor completes the statement at the cursor and moves the cursor to the next line, as one undo step (see [Usage](usage.md#complete-statement)). Off: Alt+Enter stays with the IDE. Changes no IDE setting. Takes effect after OK without a restart. Can be used in the Plugin and Server modes, grayed out in Off. The command also declares local variables from assignments (registry value DeclareLocal). |
| Pressing Ctrl+Space again shows more | `ListLevels` | – | on | A second Ctrl+Space at the same position while the list is open adds members that are not visible (marked, at the end) and identifiers from all units of the index without a minimum length; a third one shows the usual list again (see [Usage](usage.md#show-more-with-ctrlspace)). Off: every Ctrl+Space asks for the usual list again. Plugin side only, no key in `settings.json`. Takes effect after OK without a restart. |
| Suggest chains for the expected type | `ChainProposals` | `completion.chainProposals` | on | At the “more” level, also chains like `Customer.Address.City` whose result fits the expected type: at most two dots, a group of their own after the entries that fit directly, tagged “chain” (see [Usage](usage.md#show-more-with-ctrlspace)). Indented below “Pressing Ctrl+Space again shows more” and only available with it. Stored in `settings.json`; the server reads the same value. Off: level 2 without chains. |
| Filter the list by kind (Ctrl+→ / Ctrl+←) | `KindFilter` | – | on | In the open list, Ctrl+→ cycles through methods, properties, fields/variables/constants, types and back to all entries, Ctrl+← or Ctrl+Shift+→ goes backwards (see [Usage](usage.md#filter-by-kind)). Plugin side only, registry DWORD; takes effect after OK without a restart. Off: the keys belong to the editor. |

## When accepting

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Add parentheses to methods | `AutoParentheses` | `completion.autoParentheses` | on | Adds the parentheses when a routine with parameters is accepted and opens the parameter hint; a “)” typed directly before it skips the automatic one. |
| Prefill arguments on accept | `ArgumentPlaceholders` | – | off | Indented below “Add parentheses to methods”. When a routine with parameters is accepted, dpcc puts a placeholder for each parameter between the parentheses, prefilled with a matching local variable, otherwise with the parameter name; Tab jumps to the next one. Only for routines without overloads; parameters with a default value are left out. Takes effect after OK without a restart. Locked in the Off mode and while “Add parentheses to methods” is off. |
| Accept with “(”, “;” and “.” | `CommitCharacters` | `completion.commitCharacters` | on | Commit characters: if the selected entry is an unambiguous match, one of these characters accepts it; the character stays. Otherwise only the character remains, and the list closes. |
| Add the unit to uses automatically | – (formerly `AutoUses`) | `completion.autoUses` | on | For entries that show “+” and the name of a unit on the right (for example “+ System.SysUtils”), dpcc adds that unit to `uses` when accepting, in the same undo step. Off: the entries remain, only the name is inserted. Applies in the Plugin and Server modes alike. Stored in `%APPDATA%\dpcc\settings.json` under the key the language server reads (the built-in one as well as `dpcc.LspServer.exe`); a value already set there applies and shows on the page. Takes effect after OK without a restart from the next list on. Locked in the Off mode. |
| Never suggest and never add to uses (patterns separated by “;”): | – | `completion.exclude` | empty | Exclusion list: patterns for units (`Winapi.*`, `Vcl.Imaging.pngimage`) and symbols (`System.SysUtils.StrToIntDef`, `*.TFoo`), `*` = any number of characters, case does not matter. Entries that would only be reachable through a new `uses` entry are left out of the list, excluded units also out of the `uses` clause, and dpcc never adds them by itself. If the unit is already in `uses`, everything stays as before; members after “.” as well. Field across the full width below the caption, hint with examples. Stored in `%APPDATA%\dpcc\settings.json` (in the file also as a list); the language server compiles the patterns when reading. Takes effect after OK without a restart from the next list on. Locked in the Off mode. See [Usage](usage.md#exclusion-list). |

## Parameter hint and tooltip

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Parameter hint on “(” and “,” | `ParameterHints` | `completion.parameterHints` | on | Off: no dpcc parameter hint, not even via Ctrl+Shift+Space or after accepting with parentheses. In Delphi 13 automatic opening on “(” and “,” reaches dpcc only if the IDE calls dpcc as the provider (see [Usage](usage.md#interaction-with-delphilsp)); in Delphi 12 dpcc detects “(” and “,” in code itself. |
| Own tooltip when hovering identifiers | `HoverTooltip` | `editor.hoverTooltip` | on | dpcc tooltip. As long as it is on, dpcc switches off the IDE's Help Insight and tooltip symbol insight in the Plugin and Server modes (`Help Insight`, `Declaration Information`) and hides a Help Insight window that still appears immediately, without a restart. Locked in the Off mode. |
| Show values while debugging (turns off the IDE's value tooltip) | `DebugHoverValues` | `debug.hoverValues` | on | Indented below the tooltip. While the program is paused, the value of the expression is shown at the top of the tooltip; dpcc then switches off the IDE's tooltip expression evaluation (`ToolTip Watches`). If you want the IDE's value tooltip, switch this option off. Locked as long as “Own tooltip …” is off. |
| Popup appearance: | `PopupLook` | `editor.popupLook` | Subtle | “Intense” (`intense`), “Subtle” (`subtle`), “Plain” (`plain`). Sets how much color the dpcc windows use: completion list, tooltip and parameter hint, plus the placeholder markers in the editor. What each level changes is described under [Popup appearance](#popup-appearance). After OK it applies from the next time a window opens. An unknown value in the registry counts as Subtle. Locked in the Off mode. |

### Popup appearance

| Level | Effect |
|---|---|
| Intense | Highlighted areas – the selected row of the list, the header of the tooltip and the selected overload in the parameter hint – look as in Subtle and also get a thick bar in the accent color: at the very top of the tooltip window, to the left of the row in the list, at the left edge in the parameter hint. Outside the highlighted areas the kind column shows one color per kind group, the labels on the right are colored (including “+ Unit” for a missing unit), type and parameter names have their own color, and the active parameter sits on an accent background. |
| Subtle (default) | The same elements, toned down: a light accent background for the selected row and the header, type and parameter names in a toned-down color. The kind column is dimmed; only warnings and errors are colored. |
| Plain | Almost no color: selected row and header on a light gray background, type and parameter names in the text color, keywords in signatures only bold. Errors stay red. |

Error lines use the error color at all three levels. The IDE's own windows are not affected: the IDE's tooltip
symbol insight (when the own tooltip is off), the IDE's Code Insight list and the Messages window. There the IDE
decides the colors.

## Index

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Additional source folders (separated by “;”, including subfolders): | – | `index.extraSourceFolders` | empty | Folders with the source code of libraries that otherwise only exist as `.dcu` (DUnitX, DUnit, FireDAC, components). Subfolders count too (without `.git`, `__history`, `__recovery`); `$(Name)` and `%Name%` are resolved. “+ Unit” suggests their units; they are loaded on demand and have a cache of their own. Stored in `%APPDATA%\dpcc\settings.json` (in the file also as a list), not in the registry; the server rebuilds the index without a restart. Replaces the former switch `index.officeAndWinRt`: the Office type libraries and WinRT are always in the catalog. Locked in the Off mode. See [Index and cache](index-cache.md#additional-source-folders). |
| Button “Rebuild index” | – | – | – | Asks for confirmation, deletes all index caches and rebuilds the index. In the Server mode it hits the storage of `dpcc.LspServer.exe` (`%LOCALAPPDATA%\dpcc.LspServer`), otherwise that of the plugin. The button itself does not depend on the operating mode. See [Index and cache](index-cache.md#rebuilding-the-index). |

## IDE

| Option | Registry value | Key | Default | Effect |
|---|---|---|---|---|
| Button “Check now” | – | – | – | The status lines to its right: mode and provider, whether a change is still waiting for Delphi to restart (compared with the provider the running IDE works with), what dpcc has set in the IDE, and the result of the check (for example “1 difference: Auto Code Completions”). The line grows with the text; in the dialog's font, gray. If a change of mode is pending in Delphi 12, the first status line says so (“Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin.”) instead of describing the selected mode as already in effect. Read when the page opens; the button reads again and also measures the sentence below the [operating mode](#operating-mode) again. Only reads, changes nothing; does not depend on the operating mode. See [What dpcc changes in the IDE](#what-dpcc-changes-in-the-ide). |
| Ctrl+click: help out when the IDE does not jump | `CtrlClickAssist` | – | on | Delphi 12 only; in Delphi 13 the row is missing and a stored value is kept. In Delphi 12 the IDE asks DelphiLSP for Ctrl+click in the Plugin and Server modes too, never dpcc. On: on a Ctrl+left click on a word dpcc asks its language server in the background and jumps by itself if, 0.3 seconds after the mouse button is released, the IDE is still in the same file at the clicked position. If the IDE has jumped, if the target is the clicked position itself, or if a newer click or typing came in between, dpcc does nothing. dpcc does not change the IDE's click. Takes effect after OK without a restart; grey in the Off mode. See [Helping out in Delphi 12](usage.md#helping-out-in-delphi-12). |
| Offer knowledge to other plugins | `KnowledgeService` | – | on | On: dpcc registers the component `DpccKnowledgeService` under `Application`. Other plugins of the 32-bit IDE (such as StaticCodeAnalyser) use it to ask which units declare an identifier; dpcc answers from its index and waits at most 0.25 seconds. Knowledge only: no messages, no change to source code. Off: no component. Takes effect after OK without a restart. See [Knowledge service for other plugins](lsp-server.md#knowledge-service-for-other-plugins). |
| Log the flow (log file) | `Diagnose` | – | off | For every action (Ctrl+click or “Find Declaration”, completion, hover, parameter hints) writes each step from the IDE's call to the result into the diagnostic log next to the plugin BPL. No source code except the word at the position. The same DWORD as the former manually set `Diagnose` = 1: a value set that way shows as checked. Takes effect immediately after OK, without a restart; the Messages window then names the file, so does the hint on the check box. Does not depend on the operating mode. See [Troubleshooting](troubleshooting.md#flow-log). |

## Fixed values

These options are no longer on the page. They have fixed values, the former defaults:

- **Delay before automatic opening (for example after “.”): 150 ms** (`OpenDelayMs`, `completion.openDelayMs`).
  Applies only to automatic opening (after “.” and while typing), not to Ctrl+Space. dpcc opens automatically only
  in the Plugin and Server modes; in the Off mode dpcc opens no list (see
  [Usage](usage.md#interaction-with-delphilsp)).
- **Pin favorites with Ctrl+D: on** (`Favorites`, `completion.favorites`). Ctrl+D in the open list pins or unpins;
  the favorites are still stored in `%APPDATA%\dpcc\favorites.json`. See [Usage](usage.md#favorites).
- **Inherited members ranked lower and grouped by class: on** (`GroupInherited`, `completion.groupInherited`).
  Without a typed prefix: own members first, then one group “Inherited from …” per ancestor. With a prefix, at equal
  match quality the own member comes before the inherited one.
- **Show the branch of variant record fields: on** (`CompletionVariantBranch`, `completion.variantBranch`). Fields
  in the variant part of a record (`case … of`) get the label “branch 0”, “branch 1” and so on.
- **List mode applies to: member lists after “.”** (`CompletionListScope`, `completion.listMode.scope` =
  `members`). “While typing, show” only takes effect there.
- **Preview of the selected entry in the editor: removed** (formerly `Preview`, `completion.preview`, most
  recently fixed to off). Since the settings clean-up, the code for it is gone as well.
- **Fix the case when accepting (showmessage → ShowMessage): on** (`FixCase`, `completion.fixCase`). Replaces the
  typed word with the spelling of the declaration.
- **Match and colour Format placeholders in the parameter hint: on** (`FormatPlaceholders`,
  `completion.formatPlaceholders`). Line for the placeholder at the cursor, warnings, same color for placeholder and
  argument; only as long as “Parameter hint on “(” and “,”” is on.
- **XMLDoc: max. lines before scrolling: 0 = screen** (`XmlDocMaxLines`, `hints.xmlDocMaxLines`). 0 to 50. More
  lines scroll in the tooltip with the mouse wheel. 0: only the space on the screen limits it. No longer on the page,
  but still adjustable via `hints.xmlDocMaxLines` in `%APPDATA%\dpcc\settings.json`; the server reads the file
  itself.

Adjustable only in `%APPDATA%\dpcc\settings.json`, never on the page and not in the registry; dpcc never writes these
keys:

- **Your own helper routines for field and parameter names: empty** (`completion.fieldNameRoutines`). List of
  entries `{ "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 }`: `name` is the routine (with a dot a method),
  `nameIndex` the argument holding the name, `dataSetIndex` the one holding the dataset (both from 0; without
  `dataSetIndex` the object before the dot), `kind` `"field"` (default) or `"param"`. In the name argument the list
  then offers field or parameter names. dpcc skips invalid entries without a message. See
  [Usage](usage.md#fieldbyname-and-forms).
- **Schema files for `select *`: empty** (`completion.schemaFiles`). SQL scripts with `CREATE TABLE …` as schema for
  `FieldByName` and related places with `select *`. Paths or patterns with `*` and `?` in the file name, plus a folder
  `**` for subfolders of any depth (`db/**/*.sql`), relative to the project folder (without a project to the
  workspace root) or absolute; `/` or `\` (in JSON as `\\`). A text
  separated by `;` also works. For the same table name the file listed last wins. Takes effect after saving
  `settings.json`, without a restart. See [Usage](usage.md#fieldbyname-and-forms).

## After updating

- The former division into **General**, **Completion**, **Insertion** and **Hints** no longer exists, nor do the
  tree, the search box, the row “Filter:”, the marking of changed values with “Reset to default” on right-click, the
  list “Pinned favorites”, the “Reset widths” button and the switch “Allow experimental features” (the key
  `experimental.enabled` in `settings.json` still applies).
- “XMLDoc when opened” (`hints.xmlDocExpand`, before that `hints.xmlDocFull`) has been dropped: the tooltip always
  shows the XMLDoc expanded. An old value in `settings.json` stays in the file and is ignored without a message; dpcc
  no longer writes the key.
- If you had changed one of the options that are now [fixed](#fixed-values), the change is lost without a message.
  The old values under `HKCU\Software\dpcc\IdePlugin` stay in place and are ignored.
- The master switch “Code Insight by dpcc” has given way to the [operating mode](#operating-mode): on corresponds to
  Plugin, off to Off; Server is new. The mode applies per Delphi version; dpcc migrates the former value `Enabled` at
  the first start (see [Storage](#storage)).
- OK only saves the values of the page: the operating mode of the running Delphi version, 19 options in the
  registry and five in `settings.json` (`index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`,
  `completion.exclude`, `completion.chainProposals`). Formerly every OK wrote about 600 registry values (including hidden
  settings of former tabs, keys, module switches and experimental switches) plus server keys in `settings.json`:
  `slashCommands.enabled`, `codeLens.metrics`, `metrics`, `experimental.enabled`, `compiler.onSave`,
  `architecture.*`, `query.enabled`, `ruleChecks.enabled`, `hotspots.*`, `references.*`, `navigation.*`, `tests.*`,
  `issues.*` and `vcs.*`. All of these values stay in place: dpcc no longer reads the old registry values, and the
  server keeps reading the keys in `settings.json` without a message. Without them, its defaults apply; they match
  the values the plugin used to write.
- “Show values while debugging” now depends only on its own option (and, on the page, on the own tooltip). The
  former hidden module switch `debug.enabled` (registry value `DebugEnabled`) no longer turns it off.
- dpcc no longer writes the settings history `%APPDATA%\dpcc\settings-history.json`. An existing file stays in
  place and can be deleted.
- New in the **IDE** section: “Offer knowledge to other plugins” (registry value `KnowledgeService`, on by default;
  see [IDE](#ide)).
- New in the **IDE** section, Delphi 12 only: “Ctrl+click: help out when the IDE does not jump” (registry value
  `CtrlClickAssist`, on by default; see [IDE](#ide)).
- New in the **IDE** section: “Log the flow (log file)”. It switches the same diagnostic log as the registry value
  `Diagnose` = 1 that used to be set by hand only, now without a restart. Since then OK also writes `Diagnose`; if you
  set the value by hand, the check box shows as checked.
- New in the **Completion** section: “Open automatically after the dot” and “Show reserved words in the list”. dpcc
  hides the matching fields in the IDE's Code Insight dialog (see [IDE Code Insight](#ide-code-insight)).
- Start values of the two switches: once at the first start after the update in which the Plugin or Server mode
  applies (in the Off mode dpcc reads and writes nothing for this), from the DelphiLSP set of the running
  version (`HKCU\<base>\Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`; with an own profile,
  `bds -r`, its base key).
  - “Open automatically after the dot” = `Auto Code Completions` and `Auto Invoke` (both on).
  - “Show reserved words in the list” = `Show Reserved Words`.
  - A missing value counts as on.
  - If there is a marker `IdeSet <version> <key>\<value>` for one of the values, the remembered value from before
    applies (the user's), not the one dpcc wrote; without a value before, on applies.
  - If `completion.keywords` was already in `settings.json`, that value applies; dpcc reads nothing from the IDE for
    it.
  - After that dpcc never reads the values from the IDE again. The markers `IdeAdopted OpenAfterDot` and
    `IdeAdopted CompletionKeywords` (DWORD 1, per switch, for all Delphi versions) record this. So the Delphi version
    that first starts in the Plugin or Server mode provides the start values. The log line reads “Startwerte aus den
    Code-Insight-Optionen der IDE übernommen (einmalig, …): OpenAfterDot = …; CompletionKeywords = …” (log lines are
    always German).
- IDE features in dpcc's set, only under **Delphi 13** and only in the Plugin and Server modes: if
  `Auto-block Completion`, `Block Wrap Style`, `Code Templates`, `Auto Complete Templates` or `Sync Edit Hints` are
  missing in `Code Insight\Borland.EditOptions.Pascal`, dpcc takes the value from the DelphiLSP set once at the first
  start.
  - Only into gaps: existing values stay, a missing key is not created.
  - Without an `IdeSet` marker: the value belongs to the user afterwards, Off does not turn it back.
  - The marker `IdeAdopted 37.0 IdeFeatures` records that this is done, even if nothing was missing. Usually the set is
    complete; then the log says “IDE-Funktionen: im Satz von dpcc nichts zu übernehmen”.
- **Delphi 12**: dpcc writes nothing for this. In Delphi 12 DelphiLSP stays the manager in the Plugin and Server modes
  too (and dpcc names the DelphiLSP set as its option set); block completion and templates there therefore follow,
  without adoption, the values set for DelphiLSP (see [IDE Code Insight](#ide-code-insight)). Markers that earlier
  versions created under Delphi 12 for `Code Insight\Borland.EditOptions.Pascal` are cleaned up by dpcc at the next
  start (value restored, or deleted if it did not exist before; in the log “aufgeräumt (alter Ort)”).
- **Delphi 12, Plugin and Server modes**: since this version the Code Insight manager stays DelphiLSP (see
  [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)). If `dpcc.CodeInsight` was set so far, dpcc sets
  it back at the next start (effective after one more restart) and turns off “Auto invoke” and “Code parameters” in
  the DelphiLSP set. Its marker for the provider is dropped.
- **Server mode**: since this version the plugin starts `dpcc.LspServer.exe` itself and shows the dpcc windows. The
  redirection of `DelphiLSP.exe` and the Code Insight options of its own that the former Server mode had no longer
  exist. dpcc carries the state of the former Server mode over once at the first start (see
  [Switching](#switching) and [LSP server](lsp-server.md#what-has-changed)).
- `usage.json` is now located by the same rule as `settings.json` (see [Storage](#storage)); for normal users this is
  the same place as before, `%APPDATA%\dpcc`.
- “Add the unit to uses automatically” is now stored as `completion.autoUses` in `settings.json` instead of the
  registry value `AutoUses`, because `dpcc.LspServer.exe` reads it as well. dpcc copies an existing registry value
  into the file once at the first start, in every operating mode and without the page being opened (in the log
  “Einstellungen: AutoUses aus der Registry nach settings.json übernommen (completion.autoUses)”). If the key is
  already in the file, it applies and dpcc copies nothing. The registry value stays in place and is no longer
  written.
- All options of the page can now be used in the Plugin and Server modes (previously most of them were grayed out
  in Server); in Off they stay grayed out (see [The page](#the-page)).
- “Finish incomplete properties” (`Finish properties`) is shared by all providers under `<base>\Class Completion`;
  dpcc does not touch it.

## Storage

| Location | Contents |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | all options on the page except `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` and `completion.chainProposals`, among them `OpenAfterDot` (“Open automatically after the dot”). Also the markers of the one-time adoption from the IDE (`IdeAdopted OpenAfterDot`, `IdeAdopted CompletionKeywords`, `IdeAdopted 37.0 IdeFeatures`, DWORD 1; see [After updating](#after-updating)) and the markers `IdeAdopted <version> TooltipMarkers` and `IdeAdopted <version> ServerProcess` (DWORD 1; see [Markers and the way back](#markers-and-the-way-back)); OK does not write them. Switches and numbers as DWORD (switches 0/1), choices as text (`CompletionListMode`: `filter`, `all`, `rest`; `PopupLook`: `intense`, `subtle`, `plain`; the operating mode per version as `OperatingMode 23.0` or `OperatingMode 37.0`: `off`, `plugin`, `server`). The former master switch `Enabled` (DWORD, shared by all versions) is only read, see below. Also the markers for the IDE switches (below) and `PathOverrideBackup` from `Tools\IdePath.ps1`. Read only, never written: the support switch `LogNames` (see [Troubleshooting](troubleshooting.md)), `FpuGuard` (DWORD, floating-point guard in Delphi 12: 1 = on, 0 = off, missing = on; the environment variable `DPCC_FPUGUARD` takes precedence; see [Troubleshooting](troubleshooting.md#floating-point-guard-delphi-12)) and `DeclareLocal` (DWORD, “declare a local variable from an assignment” for Alt+Enter and the list entry “Create var Name: Type”, also the declaration of unknown parameter names with “Prefill arguments”: 1 = on, 0 = off, missing = on; takes effect without a restart; see [Usage](usage.md#declare-a-local-variable-from-an-assignment)). `Diagnose` (“Log the flow (log file)”) is now one of the page's values; OK writes it as 0 or 1, a value set by hand still applies. Old values of the fixed and the removed options stay in place but have no effect; dpcc no longer writes them. |
| `%APPDATA%\dpcc\settings.json` | `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` and `completion.chainProposals` (all from the page) and `hints.xmlDocMaxLines`, `completion.fieldNameRoutines`, `completion.schemaFiles` (adjustable only in the file, see [Fixed values](#fixed-values)). If `completion.keywords` is missing from the file, a registry value `CompletionKeywords` applies, otherwise on. If `completion.autoUses` is missing, dpcc copies a registry value `AutoUses` into the file once at startup (see [After updating](#after-updating)); without one, on applies. The dpcc language server (the built-in one as well as `dpcc.LspServer.exe`) reads the file itself. dpcc only reads `hints.xmlDocMaxLines`, `completion.fieldNameRoutines` and `completion.schemaFiles` and never writes these keys; if `hints.xmlDocMaxLines` is missing from the file, a registry value `XmlDocMaxLines` from an older version applies, otherwise 0. dpcc does not touch other keys in the file. An old value `hints.xmlDocExpand` or `hints.xmlDocFull` has no effect. |
| `%APPDATA%\dpcc\settings-history.json` | only from older versions: earlier states of the settings. dpcc no longer writes or reads the file; it can be deleted. |
| `%APPDATA%\dpcc\usage.json` | history of the learned ranking. The location follows the same rule as `settings.json` (environment variable `APPDATA`); if it is missing, dpcc keeps the history in memory only. |
| `%APPDATA%\dpcc\favorites.json` | pinned favorites |

dpcc moves an unusable `usage.json` or `favorites.json` aside as `….defekt` and starts empty. It does not overwrite a
locked file.

The dpcc language server also reads `delphiVersion` and `rtlSourcePath` from `settings.json`; they matter mainly in
editors other than Delphi (see
[LSP server › Delphi version and installation](lsp-server.md#delphi-version-and-installation)). The page does not show
them, and dpcc never writes them. Nothing changes for the plugin in Delphi 12 and 13: there the IDE determines the
Delphi version, and `rtlSourcePath` only applies if the server finds no Delphi installation.

Operating mode at the first start of a version:

- If the Delphi version has no value `OperatingMode <version>` of its own yet, the former `Enabled` applies: 0 → Off,
  any other value → Plugin. If `Enabled` is missing too, Server applies (see below). An unreadable value counts as a
  missing one. A stored `OperatingMode <version>` applies unchanged; existing installations keep their state.
- dpcc writes the result under the version's name immediately at the first start. `Enabled` then stays in place
  unchanged and is no longer written.
- If there is neither a value of its own nor `Enabled` (first start after installation), Server applies, and dpcc
  sets up the IDE as after “Server” with OK. In Delphi 13 it sets the IDE's Code Insight provider to dpcc
  (`dpcc.CodeInsight`) and sets the [switches](#switches-in-the-plugin-and-server-modes); this takes effect after
  restarting Delphi, and the **dpcc** tab of the Messages window says so (“dpcc switched the IDE's Code Insight
  provider to dpcc; takes effect after restarting Delphi.”). In Delphi 12 the provider stays DelphiLSP; dpcc only
  sets the switches, which the IDE reads only at the next start (“Delphi 12: dpcc changed Code Insight options of the
  IDE (…). The IDE reads them only at the next start of Delphi 12; until then the previous ones apply.”). The log
  reads “Betriebsart für Delphi <Scope>: kein gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server” and
  “IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe Server”.
- If dpcc does not find `dpcc.LspServer.exe`, Server cannot be selected, and Plugin applies as before: dpcc switches
  the provider to dpcc, which takes effect after restarting Delphi (in Delphi 12 the provider stays DelphiLSP; dpcc
  only sets the switches, which also apply after the restart). The log reads “Betriebsart für Delphi <Scope>: kein
  gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server nicht wählbar (dpcc.LspServer.exe nicht
  gefunden), deshalb Plugin” and “IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe Plugin”.

Everything back to default: close the IDE and delete the key `HKCU\Software\dpcc\IdePlugin` and `settings.json`.
Before that, select the Off mode, confirm with OK and restart Delphi once, so that dpcc hands back the provider
(Delphi 13) and the IDE switches (see below). At the next start the default Server applies again (Plugin without
`dpcc.LspServer.exe`), as described above.

## What dpcc changes in the IDE

dpcc runs per Delphi version in one of three mutually exclusive [operating modes](#operating-mode). It is selected on
the page; when Delphi starts, dpcc reconciles it with the Code Insight provider selected for Delphi in the IDE options
(value `Insight Manager` under `HKCU\<base>\Editor\Source Options\Borland.EditOptions.Pascal`). This is the same for
Delphi 12 (`<base>` = `Software\Embarcadero\BDS\23.0`) and Delphi 13 (`…\BDS\37.0`).

| Mode | IDE provider | dpcc | What dpcc changes in the IDE |
|---|---|---|---|
| Off | DelphiLSP (IDE default) or another provider | no windows, no language server | It reverts what it changed itself. It only checks the values DelphiLSP needs and writes the result to the log. |
| Plugin | Delphi 13: dpcc (`dpcc.CodeInsight`); Delphi 12: DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | built-in language server, own list, tooltip and parameter hint; in Delphi 12 beside DelphiLSP | It sets the switches from the table [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes). In Delphi 12 it sets another provider back to DelphiLSP, never to dpcc. |
| Server | as Plugin | `dpcc.LspServer.exe` as a separate process, started by the plugin (without the EXE the built-in language server); the same windows as Plugin | The same as in Plugin. A change between Plugin and Server writes nothing in the IDE. |

There is no Open Tools API for these switches: they are in the IDE's registry and are read when the IDE starts. dpcc
reads and writes them there, version-neutrally via the base key of the running IDE.

### Switching

- **Plugin** or **Server** with OK while Off applied: dpcc switches the IDE's provider to dpcc (`Insight Manager` =
  `dpcc.CodeInsight`) and sets the switches. The previous provider is remembered. In Delphi 12 it only sets the
  switches; the provider stays DelphiLSP (another one goes to DelphiLSP without a marker).
- **Off** with OK while Plugin or Server applied: dpcc switches the provider back (to the remembered one, otherwise
  to DelphiLSP) and reverts its other changes; after that the values from before dpcc are back. In Delphi 12 the
  provider already is DelphiLSP; only the switches go back. dpcc stops a running `dpcc.LspServer.exe`.
- **Between Plugin and Server**: nothing changes for the IDE; dpcc writes neither provider nor switches nor markers.
  In Delphi 13 the change takes effect on OK at once: dpcc stops the running language server and starts the other
  one, without the IDE waiting. Until then the sentence reads “… for now … answers, until dpcc stops this language
  server.” In Delphi 12 the change takes effect after the restart (see below).
- To or from **Off** the provider changes in Delphi 13. This takes effect on OK if the IDE's “Code Insight Manager”
  field followed in the same dialog (see [Both places in the options dialog](#both-places-in-the-options-dialog)),
  otherwise after restarting Delphi: if the IDE's Code Insight page was not shown with the language Delphi in the same
  dialog.
- In **Delphi 12** every change of mode takes effect only after restarting Delphi 12: the IDE reads its Code Insight
  options only at startup. OK saves the choice and writes the registry for the next start; until then the session
  keeps working in the mode it started with (the dpcc windows and the dpcc language server stay as they are). The
  **dpcc** tab says so in one line (“Mode Server takes effect after restarting Delphi 12; until then dpcc keeps
  working in mode Plugin.”); if the mode from startup is selected again, it says that no switch is pending any more
  (“Mode Plugin selected: this is the mode dpcc has been working in since Delphi 12 started; no switch is pending any
  more.”). The provider never changes in Delphi 12 (always DelphiLSP).
- **Who answers right now** is a measured sentence on the **dpcc** tab and on the page below the
  [operating mode](#operating-mode): once after Delphi has started, after that only when the sentence changes: when
  the dpcc language server is running, when `dpcc.LspServer.exe` ends by itself (“… dpcc.LspServer.exe (PID n) has
  ended, dpcc restarts it with the next request.”), or after OK. While the language server is just starting, dpcc
  does not write the sentence to the tab. There is no window and no marker in the list for it. `dpcc.log` has the
  same sentence in German (“Betriebsart: Server gewählt; es antwortet …”); with “Log the flow (log file)” the
  diagnostics log additionally has a line with all values (“Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam
  Server; Sprachserver von dpcc läuft (dpcc.LspServer.exe); dpcc.LspServer.exe läuft (PID n) (gefunden); DelphiLSP
  läuft (PID n); Fall passt”).
- If dpcc had to write IDE options already at startup in **Delphi 12** (first start after installation, legacy values),
  the IDE has already read them for this session. The Messages window then names them as after OK (“Delphi 12: dpcc
  changed Code Insight options of the IDE (…). The IDE reads them only at the next start of Delphi 12; until then
  the previous ones apply.”).
- **State of the former Server mode** (from the time of the redirection of `DelphiLSP.exe`): at the first start with
  this version dpcc carries it over once per Delphi version and registry profile; the mode stays Server.
  - **Delphi 12**: dpcc changes the six Code Insight options the former Server mode had turned on: “Auto invoke”,
    “Code parameters” and the three tooltips go to `False` (the targets from
    [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)), “Code completion” goes back
    to the value from before dpcc. A line on the **dpcc** tab names them (“Delphi 12: dpcc changed Code Insight
    options of the IDE (Auto Invoke, Auto Code Parameters, Help Insight, Declaration Information, ToolTip Watches,
    Auto Code Completions). The IDE reads them only at the next start of Delphi 12; until then the previous ones
    apply.”). So they take effect after one more restart; at the second start the line no longer appears. If a value
    already fits, dpcc does not write it, and the line does not name it.
  - **Delphi 13**: dpcc switches the provider to dpcc (“dpcc switched the IDE's Code Insight provider to dpcc; takes
    effect after restarting Delphi.”) and sets the switches as in Plugin.
  - The markers keep the value from before dpcc: “Off” restores it.
  - The marker `IdeAdopted <version> ServerProcess` records that this is done. The log reads “IDE-Kontext:
    Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc
    startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin”.
- **When Delphi starts** the mode follows the selected provider. Delphi 13: if dpcc is selected, Plugin applies; a
  stored Server mode stays Server. If another provider is selected (DelphiLSP too), Off applies; if dpcc had set the
  provider, the Messages window says so (“The Code Insight provider is no longer dpcc (changed in the IDE options or
  written back by the IDE); dpcc is off (mode Off). To turn it on, choose mode Plugin or Server on the dpcc page.”).
  Exceptions: the first start without a stored value (then the default Server applies, whatever provider is
  selected, Plugin without `dpcc.LspServer.exe`; see [Storage](#storage)) and the one-time carry-over of the former
  Server mode (above). Delphi 12: a stored Plugin or Server mode stays with DelphiLSP (or without an entry); if dpcc
  is set there, Plugin applies (a stored Server mode stays Server), and dpcc sets the provider back to DelphiLSP
  (effective after the next restart); another provider means Off.
- **In the IDE options** (Code Insight), select a provider: dpcc → Plugin (a selected Server mode stays Server);
  another provider while Plugin or Server applies → Off. In Delphi 12 dpcc counts as a request for Plugin or Server
  (the provider goes back to DelphiLSP after the dialog, effective after the restart), and DelphiLSP while Plugin or
  Server applies → the mode stays. If the IDE reports the choice to dpcc, the mode follows
  immediately; otherwise the choice applies at the next start. In Delphi 12 this, too, is only the choice for the
  next start: it takes effect after the restart, with the same line on the **dpcc** tab. The choice survives exiting:
  after OK, dpcc reconciles
  with the mode that is then stored (that is, already the selected one), and on exit it writes this state, not the one
  from before the choice. In the open dialog, the two places reconcile with each other (see [Both places in the options
  dialog](#both-places-in-the-options-dialog)); the most recent change applies.
- The IDE reads the provider and the switches from the registry only at startup. If dpcc changes the provider only in
  the registry (the “Code Insight Manager” field did not follow, or Delphi 12 with a provider other than DelphiLSP), it
  reports once in the Messages window
  “… takes effect after restarting Delphi”; until then, the IDE calls the previous provider, and the [IDE](#ide) section
  of the page shows “The provider becomes … at the next start of Delphi”. If, on the other hand, the IDE in Delphi 13
  takes the provider from its own “Code Insight Manager” field with OK (even if the reconciliation set it there), it
  switches it immediately; then the notice is dropped, the line in the IDE section shows no pending change, and the log
  reads “IDE-Kontext: Die IDE hat den Anbieter mit OK selbst umgestellt: … (gilt sofort, ohne Neustart)”. It still
  reads the other switches only at the next start.
- The notices appear in the Messages window's own **dpcc** tab (View › Tool Windows › Messages), not in the “Build”
  tab, which the next build clears.
- Because the IDE writes its editor options back from memory on OK, dpcc writes only after the dialog, checks again
  afterwards and writes the intended state once more when Delphi exits. This also applies to ways back without a
  marker (Off, tooltip off): if on exit the value is again exactly the one from before the way back (the
  IDE wrote its memory back; seen in Delphi 12 after an OK in the options dialog), dpcc writes the way back again; in
  the log “IDE-Kontext beim Beenden: Rückweg erneut geschrieben …”. If a different value is there, it stays.
- The same applies when you select dpcc or another provider in the IDE's Code Insight dialog and confirm with OK: the
  IDE then writes its editor options back from memory and may overwrite values set by dpcc. So dpcc checks once more
  after the options dialog has closed (as soon as no modal window is open any more, for at most 10 minutes) and writes
  overwritten values again, as after OK on the dpcc page. The repair when Delphi exits remains.
- If the switch to dpcc still does not stick (the IDE wrote its choice back), dpcc is off at the next start and the
  Messages window says so. Then select the Plugin or Server mode again or select dpcc in the IDE options.
- Each decision is one line in the log, for example “IDE-Kontext (Start): dpcc.CodeInsight → dpcc an; Betriebsart
  Server; …” (in mode Off “… → dpcc aus; Betriebsart Aus; …”) or “IDE-Kontext (Hauptschalter an): … → dpcc an;
  Betriebsart Plugin (geändert); Anbieter → dpcc.CodeInsight (wirkt nach dem Neustart); gesetzt: …” (log lines are
  always German). The trigger in parentheses is still called “Hauptschalter an” (Plugin), “Hauptschalter aus” (Off)
  or “Betriebsart Server” in the log. A change on the page is also logged as “IDE-Kontext: Betriebsart mit OK
  umgestellt: Aus → Server” (in Delphi 12 “IDE-Kontext: Betriebsart mit OK gewählt: Aus → Server (Delphi 12: gilt
  nach dem Neustart; die Sitzung arbeitet weiter in der Betriebsart Aus)”), a choice in the Code Insight dialog as
  “IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt” or “… anderer Anbieter …”.
- Which language server dpcc starts is said at registration by the line “Sprachserver von dpcc: startet bei Bedarf
  (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt es nicht mehr” (see
  [LSP server](lsp-server.md#log)).
- In Delphi 12, Plugin and Server modes, the lines read “IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc
  an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin; …” and “Code Insight für Delphi-Dateien: gewählt
  „Borland.CodeInsight.LSP.Pascal“, dpcc an Index n von m (Delphi 12, Betriebsart Plugin: so vorgesehen, dpcc arbeitet
  daneben)”, in Server with “Betriebsart Server”. A choice in the Code Insight dialog is logged there as “IDE-Kontext:
  dpcc im Code-Insight-Dialog der IDE gewählt (Delphi 12: dpcc arbeitet, der Anbieter bleibt DelphiLSP; wirkt nach dem
  Neustart von Delphi 12)” or “IDE-Kontext: Delphi 12, Betriebsart Plugin bleibt (DelphiLSP ist dort der Anbieter)”.

### Both places in the options dialog

dpcc can be switched in two places under Tools › Options: in the IDE's “Code Insight Manager” field (Editor › Language,
language Delphi, Code Insight tab) and with the operating mode on the dpcc page (Third Party › Code Completion - dpcc). While the dialog
is open, the two reconcile with each other; the most recent change applies:

| Change | The other place shows (Delphi 13) | Delphi 12 |
|---|---|---|
| dpcc page: Plugin or Server | Field: dpcc | Field stays as it is: dpcc does not set the IDE's field in Delphi 12 (the choice applies with OK via the registry, after the restart) |
| dpcc page: Off | Field: if dpcc was selected, the provider from before dpcc (remembered, otherwise Delphi (Language Server Protocol)); otherwise it stays | Field stays as it is |
| Field: dpcc | dpcc page: Plugin; if Server was selected, Server stays | dpcc page: Plugin (Server stays Server); after the dialog dpcc sets the provider back to DelphiLSP (effective after the restart) |
| Field: Delphi (Language Server Protocol) while Plugin or Server is selected on the page | dpcc page: Off | dpcc page: the mode stays |
| Field: another provider (also DelphiLSP from Off) | dpcc page: Off | the same |

- In Delphi 13 the field follows as soon as the language Delphi is selected (the IDE opens the page with “Default”).
  If the IDE reloads its field when it is shown, dpcc immediately sets it back to the state of the most recent change.
- With **OK** the IDE takes over its field; the dpcc page stores the same mode. If you open the dialog again
  afterwards, both places show the selected state. In **Delphi 13** the IDE thereby switches the provider immediately,
  without restarting Delphi; no notice “… takes effect after restarting” appears then. Per direction (measured for
  Plugin on 30.11.2026 in Delphi 13; for the IDE, Server works the same way):
  - **From Off to Plugin or Server**: the dpcc list, parameter hint and tooltip work immediately, and the dpcc
    language server starts (log “Sprachserver: eingebaut gestartet” or “Sprachserver: dpcc.LspServer.exe gestartet
    (PID n), …”). The IDE keeps a `DelphiLSP.exe` that is already running, or starts it once more for the open
    project; dpcc does not use it, and it ends when the project group is closed or Delphi exits.
  - **Between Plugin and Server**: the field does not change. dpcc stops the running language server and starts the
    other one.
  - **To Off**: the dpcc list, parameter hint and tooltip are off immediately; the IDE works with `DelphiLSP.exe`.
    dpcc stops a running `dpcc.LspServer.exe` (log “Sprachserver: dpcc.LspServer.exe wird beendet (Betriebsart
    Aus)”).
  - The built-in language server and `dpcc.LspServer.exe` never work at the same time (see
    [LSP server](lsp-server.md#mutual-exclusion)).
- **Delphi 12** does take over the field on OK (it then shows the new provider), but does not switch over
  completely: after Off → Plugin with OK it still
  showed its own list via DelphiLSP (window `KibitzWindow`), and the dpcc list only after the restart (measured on
  30.11.2026, when dpcc still became the manager in Delphi 12). Since this version the provider in Delphi 12
  therefore stays DelphiLSP in all modes (see [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12)); a
  change of mode needs no change of the field there. If you choose another manager in the field yourself and press
  OK, Delphi 12 switches halfway for this session (in the log possibly “Abgleich Code-Insight-Manager: Delphi 12
  übernimmt das Feld „…“ mit OK, stellt aber erst nach dem Neustart vollständig um”); dpcc sets dpcc back to
  DelphiLSP (after the restart). Because a change of mode in Delphi 12 takes effect only after the restart, dpcc no
  longer sets the field there in the open dialog at all (see below); the direction field → page remains. The dpcc
  language server does not stop or start on a change either: the session stays in the mode from startup until the
  restart (see [Switching](#switching)).
- If the field could not follow, a change to or from Off in Delphi 13 only takes effect after restarting
  Delphi. Reason: the IDE's Code Insight page was not shown with the language Delphi in this dialog.
  dpcc then writes the provider to the registry, the notice in the **dpcc** tab
  says “… takes effect after restarting Delphi”, and the line in the [IDE](#ide) section reads “The provider becomes …
  at the next start of Delphi”. If you open the field again before that, it immediately shows the state of the dpcc
  page.
- **Cancel** discards both places: only the content of the dialog is set.
- **Delphi 12 without an open project**: switching the field to DelphiLSP with OK causes an access violation in the IDE
  there (see [Troubleshooting](troubleshooting.md)). By now dpcc does not set the field in Delphi 12 at all, with or
  without an open project: if you select another mode on the page, the field stays, and the choice applies via the
  registry after the restart (log, if the field shows something else: “Abgleich Code-Insight-Manager: Feld bleibt auf
  … statt …: Delphi 12: Ein Wechsel der Betriebsart gilt nach dem Neustart, dpcc setzt das Feld der IDE in der
  laufenden Sitzung nicht …”). In Delphi 13 the reconciliation applies without exception.
- The field is found via the dialog's controls (name and class); there is no Open Tools API for it. If dpcc does not
  find it, it reconciles nothing; if you then select different things in the two places in the same OK, the choice in
  the Code Insight dialog applies as before. Each step is logged as a line “Abgleich Code-Insight-Manager: …”.

### Switches in the Plugin and Server modes

Location unless stated otherwise: the locations of the Plugin and Server modes under `HKCU\<base>\Code Insight` (see
[Key locations per version](#key-locations-per-version)). Under Delphi 12 this is the DelphiLSP set
(`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`), which the IDE there reads with DelphiLSP as the manager;
under Delphi 13 each existing one of `Borland.EditOptions.Pascal` and
`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`.

| IDE option | Registry value | Expected Delphi 13 | Expected Delphi 12 | When | Reason |
|---|---|---|---|---|---|
| Code Insight provider for Delphi | `Insight Manager` (under `Editor\Source Options\Borland.EditOptions.Pascal`) | `dpcc.CodeInsight` | – (stays `Borland.CodeInsight.LSP.Pascal`; if `dpcc.CodeInsight` is set there, or another provider on Plugin or Server with OK, dpcc sets it to DelphiLSP without a marker) | always | Delphi 13: dpcc serves Delphi files itself. Delphi 12: see [Plugin and Server in Delphi 12](#plugin-and-server-in-delphi-12). |
| Code completion | `Auto Code Completions` | `True` | – (dpcc does not touch it) | always | Delphi 13: off, no list opens after “.”. Delphi 12: dpcc opens the list after “.” itself; the value stays for the IDE's Ctrl+Space (second Ctrl+Space). |
| Auto invoke | `Auto Invoke` | `True` | `False` | always | Delphi 13: off, the IDE does not invoke code completion after “.” by itself. Delphi 12: on, DelphiLSP opens its own list after “.” in addition to the dpcc list. |
| Code completion: Delay while typing | `Auto Invoke Delay` | `-1` | `-1` | always | From 0 on, the IDE additionally opens its own list while typing. |
| Code parameters: Auto invoke | `Auto Code Parameters` | `True` | `False` | always | Delphi 13: off, the parameter hint does not open on “(” and “,” by itself. Delphi 12: on, DelphiLSP opens its own parameter hint on “(” and “,” in addition to the dpcc hint. |
| Tooltip help insight | `Help Insight` | `False` | `False` | “Own tooltip …” on | Otherwise the IDE shows Help Insight next to the dpcc tooltip. In addition, dpcc hides the window at runtime (see below). |
| Tooltip symbol insight | `Declaration Information` | `False` | `False` | “Own tooltip …” on | Otherwise the IDE shows its tooltip next to the dpcc tooltip. |
| Tooltip expression evaluation | `ToolTip Watches` | `False` | `False` | tooltip and “Show values while debugging” on | Otherwise two value tooltips while debugging. |
| Open code completion with parameter insight | `AutoInvokeCompletionOnParameterInsight` (under `InsightGlobalOptions`) | `False` | `False` | always | Otherwise the IDE additionally opens its list with the parameter hint. |

A missing value applies with the IDE default (switches on, delay -1). If it already fits, dpcc writes nothing. The
option names are those of the English IDE, shortened; the registry value is what counts. Every value dpcc writes gets
a marker with the value before; Off reverts it (see [Markers and the way back](#markers-and-the-way-back)). Plugin
and Server set the same values; a change between them writes nothing.
The IDE reads the values only at the next start of Delphi. dpcc touches `Error Insight` and `ErrorInsightLevel` in no
version.

Help Insight at runtime: regardless of the registry value, dpcc hides the IDE's Help Insight window as soon as it
becomes visible, as long as the Plugin or Server mode applies and either “Own tooltip …” is on (then always) or dpcc's
completion popup is open (then also with the own tooltip off, so that the window does not cover the list). This takes
effect immediately, without restarting Delphi; in the Off mode dpcc does not hide the window. The first hide per
session is logged (“Help Insight der IDE: Fenster THelpInsightWindow verborgen …”), with “Log the flow (log file)”
every hide with its reason. At startup the log also has a line “Help Insight in der Registry (…)” with the value read
at the DelphiLSP location, `Borland.EditOptions.Pascal` and `Borland.EditOptions.HTML` (log lines are always German).

### IDE Code Insight

Applies in the Plugin and Server modes, when dpcc is selected as the provider under **Tools › Options › Editor ›
Language › Code Insight** (Delphi 13). What dpcc does itself is set on the dpcc page; dpcc hides these fields in the
IDE dialog. What the IDE does on its own stays there. The Off mode does not change: there DelphiLSP is selected, and
the dialog shows its fields.

In Delphi 12 the table applies only as long as dpcc is still set as the provider (existing setups until the restart).
In the Plugin and Server modes DelphiLSP is selected there, the dialog shows its fields, and dpcc hides nothing.
“Auto invoke” and “Code parameters” are then off (see
[Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)); if you turn them on there, dpcc
turns them off again at the next reconciliation. What the switch “Open automatically after the dot” and the dpcc
parameter hint handle is set on the dpcc page.

| Field in the IDE dialog | Registry value | Handled by | In the dialog |
|---|---|---|---|
| Code completion | `Auto Code Completions` | stays with the IDE; dpcc sets it on in the Plugin and Server modes. “Open automatically after the dot” turns the list after “.” off. | visible (no query in the Open Tools API) |
| Auto invoke, with the delay | `Auto Invoke`, `Auto Invoke Delay` | “Open automatically after the dot”; dpcc sets the delay to -1 | hidden |
| Auto parenthesis | `CodeCompleteAutoParens` | “Add parentheses to methods” | hidden |
| History | `History` | “Frequently and recently chosen entries first” | hidden |
| Show reserved words | `Show Reserved Words` | “Show reserved words in the list” | hidden |
| Finish incomplete properties | `Finish properties` (under `Class Completion`, for all providers) | stays with the IDE | visible (no query) |
| Code parameters | `Auto Code Parameters` | “Parameter hint on “(” and “,”” | hidden |
| Tooltip expression evaluation | `ToolTip Watches` | “Show values while debugging” | hidden |
| Tooltip symbol insight | `Declaration Information` | “Own tooltip when hovering identifiers” | hidden |
| Tooltip help insight | `Help Insight` | “Own tooltip when hovering identifiers” | hidden |
| Block completion | `Auto-block Completion` | stays with the IDE | visible |
| Block wrap style | `Block Wrap Style` | stays with the IDE | visible |
| Code template completion | `Code Templates` | stays with the IDE; dpcc does not change it. dpcc also shows the templates in its own list (“Show the IDE's code templates in the list”). | visible (no query) |
| Auto complete (templates) | `Auto Complete Templates` | stays with the IDE; dpcc does not change it. dpcc also shows the templates in its own list (“Show the IDE's code templates in the list”). | visible (no query) |
| Hints | `Sync Edit Hints` | stays with the IDE | visible (no query) |
| Generate LSP Config | `CodeInsightLSPGenerate` | concerns DelphiLSP only, no effect with dpcc | hidden |
| Use the 64-bit version of the server (Delphi 13 only) | `CodeInsightUse64BitBinary` | concerns DelphiLSP only, no effect with dpcc | hidden (seen in Delphi 13 with dpcc as the provider on 28 Nov 2026) |
| Use Visual Assist | `CodeCompleteUseVA` | stays with the IDE | as before |
| Error Insight (own tab) | `Error Insight` | stays with the IDE | visible as before |

- dpcc hides via `IOTACodeInsightManagerEnvOptions` (same in Delphi 12 and 13), “Generate LSP Config” via
  `IOTACodeInsightManagerEnvOptions270` (declared the same in both versions). There is no query for Code completion,
  the templates, the hints and the incomplete properties; they stay visible. “Block completion” and its wrap style
  have a query; dpcc keeps them visible.
- The field names are those of the English IDE, shortened; the registry value is what counts. A hidden field keeps its
  value; the IDE writes it with OK as before.

Which registry set the IDE reads with dpcc as the provider (measured on 28 Nov 2026 in the Plugin mode with swapped
values in `Code Insight\Borland.EditOptions.Pascal`, in the DelphiLSP set, `Borland.EditOptions.dpcc.CodeInsight`,
HTML and StyleSheet; checked with begin+Enter, todo+Space and opening after “.”):

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Name from `GetOptionSetName` | `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (since this version; before that `Borland.EditOptions.Pascal`) | `Borland.EditOptions.Pascal` |
| Set the IDE reads for dpcc | with the former name none (block completion, templates and opening after “.” were always on in four runs); with the current one the DelphiLSP set: block completion and templates followed exactly this set in two swapped runs, the Code Insight dialog shows its values with the manager dpcc | `Code Insight\Borland.EditOptions.Pascal`; block completion, templates and opening after “.” followed exactly this set in two swapped runs |
| On exit | does not write the set back (a removed value stayed absent after exit); with OK in the options dialog the IDE writes it from memory | writes `Borland.EditOptions.Pascal` back |
| Consequence | Plugin and Server share one set. Block completion and templates apply as set for DelphiLSP; “Open automatically after the dot” turns the list after “.” off. Since dpcc no longer becomes the manager in Delphi 12, the IDE reads this set as DelphiLSP's anyway. | dpcc takes the IDE features once into gaps of this set (see [After updating](#after-updating)). |

Measured on 28 Nov 2026 in the test profile: Delphi 12 with dpcc as the provider and the current name, block
completion and templates off in the DelphiLSP set (on in `Borland.EditOptions.Pascal`): begin+Enter added no `end`,
todo+Space stayed `todo`; with swapped values the IDE added `end` and the template `{TODO …}`. The values dpcc sets in
the Plugin and Server modes (in Delphi 12 auto invoke, code parameters, tooltips) are read by the IDE at startup, as
with Delphi 13; what
dpcc writes when switching applies after the next start of Delphi.

### Check in the Off mode

dpcc checks at startup. In the Off mode it changes nothing; in the Plugin and Server modes it checks the
[switches](#switches-in-the-plugin-and-server-modes) it sets itself. The result is in the log and in the [IDE](#ide)
section of the page. The Server mode no longer has Code Insight options of its own.

Off mode (with DelphiLSP, check only):

| IDE option | Registry value | Expected | Reason |
|---|---|---|---|
| Code completion | `Auto Code Completions` | `True` | Off: no list opens after “.” (see [Troubleshooting](troubleshooting.md#no-list-opens-after-the-dot)). |
| Auto invoke | `Auto Invoke` | `True` | Off: the IDE does not invoke code completion after “.” by itself (see [Troubleshooting](troubleshooting.md#no-list-opens-after-the-dot)). |
| Code parameters: Auto invoke | `Auto Code Parameters` | `True` | Off: no parameter hint by itself. |
| Error Insight | `Error Insight` | `True` (missing = on) | Off: the DelphiLSP error marks are missing in the editor. |

#### Key locations per version

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Off mode (DelphiLSP) | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |
| Plugin and Server modes | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (the same set as Off) | each existing one of `Code Insight\Borland.EditOptions.Pascal` and `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |

Delphi 12: DelphiLSP stays the manager there in the Plugin and Server modes too and reads its own set (before, dpcc
as the manager named the same set, see [IDE Code Insight](#ide-code-insight)). In both modes dpcc sets and checks
exactly this set; under Delphi 12 it no longer touches `Borland.EditOptions.Pascal`. Markers of earlier versions for
`Borland.EditOptions.Pascal` are cleaned up by the next reconciliation (“aufgeräumt (alter Ort)”): if the value is
still as dpcc wrote it, the value from before comes back, or it is deleted if there was none; otherwise it stays, and
only the marker is removed. Delphi 13: dpcc sets and checks each of the two locations that exists and creates none
that is missing; if both are missing, it uses the DelphiLSP location. In addition, dpcc hides the Help Insight window
at runtime (see [Switches in the Plugin and Server modes](#switches-in-the-plugin-and-server-modes)).

Plugin and Server set the same values at the same location; a change between them writes nothing. Example for
Delphi 12 (a user with code completion and code parameters off, auto invoke and tooltips on, “Own tooltip” and “Show
values while debugging” on):

| Switch | Code completion | Auto invoke | Code parameters | Symbol insight | Help Insight, expression evaluation | Markers afterwards (the user's value) |
|---|---|---|---|---|---|---|
| Off → Plugin or Server | stays `False` (dpcc does not touch it) | `False` | stays `False` | `False` | `False` | auto invoke, symbol insight, Help Insight, expression evaluation |
| Plugin ↔ Server | unchanged | unchanged | unchanged | unchanged | unchanged | unchanged |
| Plugin or Server → Off | `False` | back to `True` | `False` | back to `True` | back to `True` | none |

A marker keeps the user's value even if the value is back to it in between. Plugin and Server also set
`Auto Invoke Delay` (-1) and `AutoInvokeCompletionOnParameterInsight` (`False`); they do not set the provider in
Delphi 12. A start of Delphi in the same mode changes nothing.
If the checked key is missing entirely,
the result says “key missing (IDE default)”; this is not an error. The log line reads for example
“IDE-Einstellungen: 1 Abweichung: Auto Code Completions; Anbieter „Borland.CodeInsight.LSP.Pascal“, geprüft …”.

### Markers and the way back

- dpcc records every change under `HKCU\Software\dpcc\IdePlugin`, separately per version:
  `IdeSet <version> <key>\<value>` with the written value and the value before (or that there was none).
- With an own registry profile (`bds -r <profile>`) the markers are named `IdeSet <profile> <version> …`, the
  operating mode `OperatingMode <profile> <version>` and the markers of the one-time adoption
  `IdeAdopted <profile> <version> IdeFeatures`, `IdeAdopted <profile> <version> TooltipMarkers` and
  `IdeAdopted <profile> <version> ServerProcess`. So an IDE with an own profile neither reads nor changes the values
  of the default profile (`BDS`). In the default profile the names stay as before; existing markers still apply. Older
  markers (see below) apply only in the default profile.
- Only what is still as dpcc wrote it is reverted. If the user or the IDE has changed the value since, it stays; only
  the marker is removed. If the value did not exist before, dpcc deletes it again.
- A marker always keeps the value from before dpcc's first change. A change between Plugin and Server changes neither
  values nor markers. Markers from earlier versions still apply unchanged; if dpcc sets such a value anew (for example
  when carrying over the former Server mode), it writes the new value to the marker and keeps the value before.
- Older markers (`IdeHelpInsightDisabled …`, `IdeTooltipWatchesDisabled …`) still apply: at the next reconciliation
  dpcc reverts them or replaces them with the new ones.
- Legacy values for Help Insight and expression evaluation (once per version and profile): versions before this one
  could leave `Help Insight` or `ToolTip Watches` at `False` without a marker. dpcc had set the value in the Plugin
  mode; after a switch to Server the marker was deleted, and the IDE wrote `False` back from its memory.
  - If, at the first reconciliation with this version, dpcc finds one of the two values at `False` without a marker
    in the Plugin or Server mode, the IDE default (`True`) counts as the value before. It writes the marker “`False`,
    before `True`” and works with it as usual: Plugin and Server leave the value (with the own tooltip), Off restores
    `True`.
  - In the Off mode nothing happens; the carry-over waits until Plugin or Server is chosen.
  - The marker `IdeAdopted <version> TooltipMarkers` (DWORD 1) records that this is done. After that a value without
    a marker counts as the user's again.
  - At the first start without a stored mode dpcc sets this marker right away: no earlier version has set anything
    there, and a `False` is the user's value.
  - In the log: “… Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches” and
    “IDE-Kontext: Altbestand überführt (einmalig) …”.
  - If you had turned off one of the two options yourself before dpcc, turn it off again in the IDE's Code Insight
    dialog after switching to Off.
- State of the former Server mode (once per version and profile): see [Switching](#switching). The marker
  `IdeAdopted <version> ServerProcess` (DWORD 1) records that this is done; at the first start without a stored mode
  dpcc sets it right away.
- dpcc never switches Error Insight or structural highlighting.
- dpcc does not set `ErrorInsightLevel` either.
- Before uninstalling: Off mode, OK, restart Delphi. Otherwise `dpcc.CodeInsight` stays selected as the provider in
  Delphi 13, and in both versions dpcc's switches stay in place (in Delphi 12 for example “Auto invoke” and “Code
  parameters” off).
- In addition, dpcc registers its own Code Insight manager and the key binding “Code Completion - dpcc” for
  Ctrl+Space and Ctrl+Shift+Space (the manager in Delphi 12 too, but it is not selected there). It removes both again
  when it is unloaded.
