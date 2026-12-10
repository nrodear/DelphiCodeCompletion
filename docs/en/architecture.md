[Deutsch](../de/architecture.md) | English | [Français](../fr/architecture.md)

# Architecture

[Overview](index.md) › Architecture

## Overview

dpcc consists of a plugin (design-time package) and a completion server. They speak the Language Server Protocol
(LSP) over JSON-RPC. In the Plugin mode both run in the IDE process; the connection consists of two memory pipes, and
there is no separate server process then. In the Server mode (default) the same server runs as a separate process,
`dpcc.LspServer.exe`, which the plugin starts; the connection then is stdin and stdout of that process (see
[LSP server](lsp-server.md#server-mode)). What this page says about the server in the IDE process applies to the
Plugin mode.

```
IDE (bds.exe)
 ├─ dpcc.Plugin370.bpl        plugin: Open Tools API, keys, editor, options page
 │    └─ dpcc.IDE370.bpl      logic (LSP client, flow, ranking, settings) and windows
 │          │  LSP over JSON-RPC, two memory pipes
 │          ▼
 └─ dpcc.Server370.bpl        completion server on its own thread
      └─ dpcc.Cache370.bpl    parser, name resolution, index, cache, LSP features
```

The IDE's main thread never waits for the server. Writing only puts a message into the pipe; a reader thread passes
the responses on to the client, and results reach the main thread through a separate queue.

## Packages

| Package | `requires` (apart from RTL/VCL) | Purpose |
|---|---|---|
| `dpcc.Cache` | – | everything the server and the plugin share, without VCL: text helpers (`Source\Text`), process helpers via the Windows API (`Source\WinBase`), language core with parser, name resolution, index, cache and LSP features (`Source\Common`), Windows adapters such as file watcher, paths, Delphi installation, debug output (`Source\Windows`) |
| `dpcc.Server` | Cache | shell of the completion server (`Source\Shell`); `Source\LspServer` holds the program start of `dpcc.LspServer.exe`, not part of the package |
| `dpcc.IDE` | Cache, Server; `vcl` | plugin logic without VCL and ToolsAPI (`Source\Core`) and VCL user interface without ToolsAPI (`Source\UI`) |
| `dpcc.Plugin` | all of the above; `vcl`, `vclwinx`, `designide` | the plugin; the only design-time package |
| `dpcc.Completion.Tests` | links the DCUs | DUnitX test program |

All packages except `dpcc.Plugin` are runtime packages (`{$RUNONLY}`). All four carry the package version as a
suffix (`{$LIBSUFFIX AUTO}`: `370` under Delphi 13, `290` under Delphi 12), the names in `requires` do not. The
order in `dpcc_d13.groupproj` (Delphi 12: `dpcc_d12.groupproj`, without tests) follows the dependencies.

### Layer rules

- Dependencies point only downwards in the table.
- `dpcc.Cache` needs no VCL; its units `dpcc.Common.*` and `dpcc.Text.*` need no Windows units either.
- The units `dpcc.Core.*` in `dpcc.IDE` know neither VCL nor ToolsAPI. What they need from the IDE they get through
  interfaces and hooks that `dpcc.Plugin` sets.
- The units `dpcc.UI.*` in `dpcc.IDE` know the VCL, but not the ToolsAPI.
- Only `dpcc.Plugin` talks to the IDE.

## dpcc.Cache

The sources are grouped by origin in `Source\Text`, `Source\WinBase`, `Source\Common` and `Source\Windows`. The
table shows the folders below `Source\Common`.

| Folder | Contents |
|---|---|
| `Pascal` | lexer, parser, syntax tree, preprocessor, include files, XMLDoc, format routines |
| `Semantics` | name resolution: types, overloads, generics, class helpers, `with`, visibility |
| `Index` | symbol index with a catalog of all units, loading on demand and eviction of the library, usage statistics; unit lookup; cache on disk (format 35: one block per unit, directory at the end); extractor with target types, attributes, DLL details and constraints in the directives; full signature from the source (`TIndexFiles.SourceSignature`) |
| `Projects` | reading `.dproj`, project groups and packages; unit lookup |
| `Dfm` | form files |
| `Lsp` | completion, hover, parameter hint, document synchronization, lifecycle |
| `JsonRpc` | messages, transport, dispatcher, worker pool, watchdog |
| `Configuration` | `settings.json` and `dpcc.json`: reading, key locations, defaults |
| `Documents`, `Editing` | documents, encoding, text snippets such as postfix templates and field names |

## Server (dpcc.Server)

The sources are in `Packages\dpcc.Server\Source\Shell`.

| Unit | Purpose |
|---|---|
| `Shell.Composition.InProcess` | starts the server on its own thread in the IDE process, connects the memory pipes, shuts it down in a fixed order |
| `Shell.Composition.CompletionServer` | composition root of the server: wires up protocol, session, documents, index, completion, hover and parameter hint |
| `Shell.Composition.Configuration` | watches `settings.json` and `dpcc.json` |
| `Shell.Workspace.*` | workspaces: loading projects, building the index, locking and cleaning up the cache |

The server has no diagnostics, no compiler, no refactorings and no commands; it serves only completion, hover and
the parameter hint.

If the server hangs during unloading, `Shell.Composition.InProcess` keeps the code of `dpcc.Server` and its
dependencies loaded until the IDE exits. This way no thread jumps into unloaded code.

## dpcc.IDE: logic (`Source\Core`)

| Folder | Contents |
|---|---|
| `Lsp` | LSP client, session (initialize, document synchronization, requests), adapter to the in-process server, crash handling |
| `Completion` | flow of the list (`TDpccCompletionController`), filtering, ranking, favorites, history, set mode, placeholders |
| `Hover`, `Signature`, `Documentation` | contents of tooltip and parameter hint, XMLDoc rendering |
| `Settings` | plugin settings (`TDpccPluginSettings`: exactly the values of the page, plus two read-only ones), storage in the registry and `settings.json` (`dpcc.Core.Settings.Scopes`), layout of the options page and fixed values (`dpcc.Core.Settings.CompletionView`), operating mode Off/Plugin/Server per version (`dpcc.Core.Settings.OperatingMode`), effective mode of the session (`dpcc.Core.Settings.ModeState`: in Delphi 12 the mode from startup until the restart), switching the own windows without restart (Delphi 13) |
| `Diagnostics` | safety fuse (`TDpccGuard`), log, queue to the main thread, shutdown |
| `Localization` | language of the texts |

## dpcc.IDE: user interface (`Source\UI`)

| Folder | Contents |
|---|---|
| `Completion` | list (popup), drawing, texts |
| `Hover` | tooltip |
| `Signature` | parameter hint |
| `Settings` | options page “dpcc” |
| `Popup`, `Documentation` | shared window base, accessibility, XMLDoc view |

## dpcc.Plugin

| Folder | Contents |
|---|---|
| `Completion` | composition root `dpcc.IDE.Completion.Register`, completion in the editor (chain State → Open → Commit → Editor), placeholders, favorites, history, save notifier |
| `CodeInsight` | Code Insight manager (chain State → Session → Commands → Crashes → Manager) |
| `Hover` | tooltip in the editor, values via the debugger |
| `Signature` | parameter hint in the editor, colors of the Format placeholders |
| `Forms` | forms from the designer to the server |
| `Projects` | project context from the IDE |
| `Settings` | registration of the options page |
| `Foundation` | settings in the registry and `settings.json`, IDE switches, keyboard hook, editor access, splash screen, measured display of who answers (`dpcc.IDE.Foundation.ModeReport`) |

## Registration and shutdown

`dpcc.IDE.Completion.Register` is the composition root. `Register` registers, one after the other: safety fuse and
log, language, splash screen, mode (IDE context), Code Insight manager, key binding,
forms, save notifier, switching the mode without restart (Delphi 13; in Delphi 12 a change takes effect only
after the restart), options page. Each step runs on its own; an error costs only that step and is written to the log.

Which language server the session starts is decided by `TDpccLspServerChoice.ForMode` (`dpcc.Core.Lsp.ServerExe`):
in the Server mode the separate process `dpcc.LspServer.exe` (`dpcc.Core.Lsp.Adapters.ServerProcess`, a child process
of `bds.exe`), in Plugin and without the EXE the server in the IDE process (`dpcc.Core.Lsp.Adapters.InProcess`). Both
have the same interface; manager, completion and hover only talk to `TLspClient`. See
[LSP server](lsp-server.md#server-mode).

The reconciliation of the mode with the Code Insight provider (Plugin and Server: in Delphi 13 dpcc is the provider,
in Delphi 12 it stays DelphiLSP, `TDpccIdeCheck.PluginKeepsLsp`; Off: DelphiLSP) is decided by
`dpcc.Core.Settings.IdeCheck` without the registry
(`TDpccIdeContext.Plan`: write actions and markers, `TDpccIdeCheck.Evaluate`: check); reading happens in
`dpcc.IDE.Foundation.IdeSettingsCheck`, writing in `dpcc.IDE.Foundation.InsightSwitch` (at startup before the
manager, after OK in the options dialog, on the choice in the IDE's Code Insight dialog via
`IOTACodeInsightManagerEnvOptions` and on exit). See [Settings](settings.md#what-dpcc-changes-in-the-ide).
Because the IDE in Delphi 12 then does not call dpcc's manager, `TDpccEditorCompletion` (`dpcc.IDE.Completion.Editor`,
`CheckDot` and `CheckSignature`) detects “.” as well as “(” and “,” after typing there itself
(`TDpccIdeSettings.PluginBesideLsp`).

`Unregister` shuts down in reverse order, also step by step. It runs when the IDE's main window is destroyed or in
finalization, whichever comes first. At the end, the line “dpcc entladen in n ms …” (dpcc unloaded in n ms …) is in
the log.

## Flow: Ctrl+Space

1. The key binding `TDpccCompletionKeys` intercepts Ctrl+Space. If dpcc does not serve the file, the key stays with
   the IDE.
2. `TDpccCodeInsightManager.OpenCompletion` starts the session and the server if needed.
3. `TDpccEditorCompletion` takes the word before the cursor as the prefix and the caret rectangle as the anchor.
4. The session sends the current editor text (the first time `didOpen`, after that `didChange` with the changed
   range) and then `textDocument/completion`. This happens for all sources (server, XMLDoc) at the same time on worker
   threads; the main thread does not wait for it when the list opens.
5. The server determines the context, checks the completion cases in a fixed order and returns entries, in parts for
   large lists.
6. `TDpccCompletionController` filters and sorts locally; the popup from `dpcc.IDE` draws only the visible rows.
7. Typing on filters locally. dpcc requests truncated lists again in the background.
8. Accepting writes the name, the `uses` entry and further changes in one undo step. If the entry has a command, it
   goes to the server in the background.

Hover and parameter hint run the same way through the session (`textDocument/hover`, `textDocument/signatureHelp`).
The tooltip is not triggered by the IDE but by the mouse movement, via the Code Editor API.

Ctrl+click and “Find Declaration” only reach dpcc if it is the selected Code Insight provider (Plugin and Server
modes under Delphi 13; in Delphi 12 DelphiLSP jumps): the IDE calls the
manager's `GotoDefinition`. It syncs the buffer and asks `textDocument/declaration` through
`TLspSession.GotoTargetAt` in a background thread (on the declaration itself then `textDocument/definition`). The
main thread waits at most 250 ms. Without a target it answers True with an empty file name, and the IDE then cancels
silently; the server sends the reason before the empty answer as the notification `dpcc/noTarget` (reason, name,
indexing), the session stores it in the reader thread, `GotoTargetAt` picks it up, and dpcc shows it in the Messages
window and writes one line to `dpcc.log`. If the answer comes later, it answers just as silently; dpcc then jumps by
itself, provided the same file is active, the caret is still in the identifier of the click position or of the
starting point, no newer jump request came and the answer reached the background thread at most 10 seconds after the
click (this is also the request time limit). While the server is still starting, the manager remembers the request
and asks after the start by the same rules. The
IDE's symbol hint (`GetHintText`, only without dpcc's own tooltip) also waits at most 250 ms; a later answer is kept
for a few seconds so that the next hint on the same word appears at once. The rules for this are in
`dpcc.Core.Editor.Navigation` and `dpcc.Core.Lsp.LateAnswers`.

Prewarming on open and activation: the editor watcher of the bindings (`dpcc.IDE.CodeInsight.Manager.Editors`) reports
every active view; after 0.4 s of quiet (`dpcc.Core.Editor.Prewarm`) the main thread reads the buffer, a worker from
`TDpccTimeLimit` syncs it and sends `dpcc/prewarm` (`TLspSession.Prewarm`). The server (`Shell.Composition.Prewarm`)
puts the tree and the units of the `uses` into the requests' caches on its own thread, see
[Index and cache](index-cache.md#prewarming-on-open).

## Robustness

- **Safety fuse** (`dpcc.Core.Diagnostics.Guard`): Every entry point from the IDE runs through `TDpccGuard.Run`.
  Exceptions never leave dpcc towards the IDE. Three errors of a feature within five minutes switch off only that
  feature until the IDE is restarted.
- **Queue to the main thread** (`dpcc.Core.Diagnostics.MainThread`): Every entry belongs to its own owner; on
  unloading, waiting entries are discarded so that nothing runs in unloaded code.
- **Server crashes** (`dpcc.IDE.CodeInsight.Manager.Crashes`): restart; after two identical crashes within ten
  minutes, no more automatic restart.
- **Log**: rotating, anonymized, with a lock across several IDE instances. A dedicated thread writes the lines
  (`dpcc.Core.Diagnostics.LogWriter`); whoever logs never waits for the file. On unload it still writes what is
  pending (at most 1 s), last the line “dpcc entladen”.

## Texts and language

Texts are in tables `cTexts: array[TDpccLanguage, …]` with German and English side by side, in `dpcc.UI.*` in separate
units per feature (`dpcc.UI.Strings`, `dpcc.UI.Completion.Strings`, `dpcc.UI.Settings.Strings` …). The IDE layer sets
the language at load time according to the language of the IDE; it is also passed to the server. Identifiers,
signatures, XMLDoc and log lines are never translated.
