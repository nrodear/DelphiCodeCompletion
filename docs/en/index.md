[Deutsch](../de/index.md) | English | [Français](../fr/index.md)

# dpcc – Documentation

dpcc (Delphi Pascal Code Completion) is a plugin for the Delphi IDE. It provides its own code completion, a
parameter hint and a tooltip over identifiers. For this, it builds its own index of the project, search paths and
library: inside the IDE process or, in the Server mode, in a separate process (`dpcc.LspServer.exe`).

Version 0.3.1, for Delphi 13 (RAD Studio 37.0) and Delphi 12 (RAD Studio 23.0), the 32-bit IDE each. You set dpcc up
with the setup, with the prebuilt packages or by building it yourself, see [Installation](installation.md); the
files are in the [GitHub release](https://github.com/nrodear/DelphiCodeCompletion/releases/latest). For
your own build under Delphi 12 there is a separate project group without tests, see
[Building for Delphi 12](installation.md#building-for-delphi-12).

dpcc is an add-on for licensed Delphi users. It does not replace Delphi: compiler, RTL and VCL come from your own
licensed Delphi installation (Delphi 12 or 13, including the Community Edition); dpcc ships none of them. dpcc is not an
Embarcadero product; Delphi and RAD Studio are trademarks of Embarcadero Technologies.

## For users

| Page | Contents |
|---|---|
| [Release notes 0.3.1](../releases/v0.3.1.md) | What has changed since 0.3.0: dpcc as an add-on for licensed Delphi users, changed texts, no new features |
| [Release notes 0.3.0](../releases/v0.3.0.md) | What is new since 0.2.0: VS Code, the language server in other editors, updating from 0.2.0, known limits |
| [Release notes 0.2.0](../releases/v0.2.0.md) | What is new since 0.1.0, updating from 0.1.0, known limits |
| [Release notes 0.1.0](../releases/v0.1.0.md) | What the first release contains, installation, supported versions, known limits |
| [Installation](installation.md) | Requirements, building, installing, the IDE PATH, updating, uninstalling |
| [Usage](usage.md) | Keys, the list, what it offers, hover, parameter hint, placeholders, set mode, favorites |
| [Settings](settings.md) | Every option on the Tools › Options › Third Party › Code Completion - dpcc page, storage, what dpcc changes in the IDE |
| [Index and cache](index-cache.md) | What the index contains, where the cache is, rebuilding, cleanup |
| [Troubleshooting](troubleshooting.md) | Plugin does not load, list missing, duplicate tooltips, logs |
| [LSP server](lsp-server.md) | dpcc.LspServer.exe: standalone language server over stdio, Server mode, command line, storage, what it does |
| [Other editors](editors.md) | Templates for Neovim, Helix, Sublime Text, Emacs, Kate, Qt Creator, Notepad++ and JetBrains IDEs |

## For developers

| Page | Contents |
|---|---|
| [Architecture](architecture.md) | Packages, layers, in-process server, flow of a request |
| [Development](development.md) | Building in the IDE, tests, conventions, contributing |

## In short: what dpcc takes over

| Feature | Trigger | Provided by |
|---|---|---|
| Completion | Ctrl+Space | dpcc |
| Parameter hint | Ctrl+Shift+Space | dpcc |
| Tooltip over identifiers | Mouse rests over an identifier | dpcc |
| List that opens by itself after “.” | Typing “.” | dpcc in the Plugin and Server modes (Delphi 13 as the Code Insight provider, Delphi 12 with its own trigger beside DelphiLSP); otherwise DelphiLSP (IDE), and dpcc is off |
| Go to definition, error marks (Error Insight) | Ctrl+click, Alt+↑; while typing | Delphi 13: jump by dpcc, Error Insight missing; Delphi 12: both DelphiLSP |

The table applies to the Plugin and Server modes. dpcc serves files with the extensions `.pas`, `.dpr`, `.dpk` and
`.inc`. In all other files and in the Off mode, the IDE stays in charge. In the Server mode (default after
installation; without `dpcc.LspServer.exe` Plugin applies) dpcc shows the same windows as in Plugin; the language
server then runs as a separate process, `dpcc.LspServer.exe`, which dpcc starts itself (see
[LSP server](lsp-server.md#server-mode)).

## License

MIT, see [LICENSE](../../LICENSE).
