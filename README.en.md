[Deutsch](README.md) | English | [Français](README.fr.md)

# dpcc – Delphi Pascal Code Completion

Version 0.3.1 · [Release notes](docs/releases/v0.3.1.md) · [Release on GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest)

dpcc is a plugin (design-time package) for the Delphi IDE. It provides its own code completion, which builds its
own index of the project, search paths and library: inside the IDE process or, in the Server mode, in a separate
process (`dpcc.LspServer.exe`).

dpcc is an add-on for licensed Delphi users. It does not replace Delphi: compiler, RTL and VCL come from your own
licensed Delphi installation (Delphi 12 or 13, including the Community Edition); dpcc ships none of them. dpcc is not an
Embarcadero product; Delphi and RAD Studio are trademarks of Embarcadero Technologies.

Full documentation: [docs/en/index.md](docs/en/index.md).

## dpcc in VS Code

New in 0.3.0: the dpcc language server also runs in VS Code. The extension “Code Completion - dpcc” is a VSIX file in
the [GitHub release](https://github.com/nrodear/DelphiCodeCompletion/releases/latest) and is installed with
“Extensions: Install from VSIX…”; `dpcc.VSCode-<version>-win32-x64.vsix` brings the 64-bit server along (Windows
only, not in the Marketplace). Details: [LSP server, VS Code](docs/en/lsp-server.md#vs-code) and
[Clients/vscode/README.md](Clients/vscode/README.md). Templates for other editors, not yet tried in any of them:
[Setting up other editors](docs/en/editors.md).

## Features

- **Completion with Ctrl+Space**: a plain list of the matching identifiers (kind, name, signature).
  If an identifier is in a unit that is not yet in the `uses` section, the list shows “+” and the name of the unit
  (for example “+ System.SysUtils”) and adds the unit when accepting. Entries that fit the expected type come first,
  the next keyword is preselected; a second Ctrl+Space shows more, including chains such as
  `Customer.Address.City`.
- **Offers that depend on the position**: units in the `uses` section, methods to override, missing methods of an
  interface, the header after `procedure TMyClass.`, event handlers with “New method …”, values in set mode, fields
  in record constants, compiler directives, file names after `{$I`/`{$R`, `Format` placeholders, XMLDoc tags, plus
  the IDE's code templates and postfix templates.
- **Complete statement with Alt+Enter**: closes brackets, adds `then`/`do`/`of`, `begin … end` and the missing “;”,
  as one undo step.
- **Parameter hint with Ctrl+Shift+Space**: signatures of the called routine, with the current parameter
  highlighted.
- **Hover**: tooltip over an identifier with declaration, location and XMLDoc comment; while debugging, also the
  value of the variable.
- **Ctrl+click**: in Delphi 13 from dpcc (declaration, implementation, library); in Delphi 12 dpcc helps out when
  the IDE does not jump.
- **Form knowledge in strings**: field names in `FieldByName('…')` and components from the project's forms (DFM);
  also in `FieldValues`, `Locate`, `Lookup`, `DataField := '…'`, `FindComponent` and your own helper routines, with
  SQL from the source code, columns from schema files for `select *` and the `As…` property preselected by field
  type; no database connection needed.

All the details: [Usage](docs/en/usage.md). What is new lately:
[Release notes 0.3.1](docs/releases/v0.3.1.md) and [0.3.0](docs/releases/v0.3.0.md), before that
[Release notes 0.2.0](docs/releases/v0.2.0.md). What dpcc contains as a whole and where its limits are:
[Release notes 0.1.0](docs/releases/v0.1.0.md).

dpcc runs per Delphi version in one of three modes (**Tools › Options › Third Party › Code Completion - dpcc**). In the Plugin mode
the list after “.” and the parameter hint at “(” and “,” also come from dpcc; its language server runs inside the
IDE. The Server mode (default after installation; without `dpcc.LspServer.exe` Plugin applies) shows the same
windows, but the language server runs as a separate process, `dpcc.LspServer.exe`, which dpcc starts itself: the
index is kept outside the IDE, and a crash of the server does not take the IDE down. In the Off mode Delphi works
with DelphiLSP without dpcc. In Delphi 13 dpcc is the Code Insight provider in Plugin and Server; a change to or
from Off switches it (on OK immediately or after restarting Delphi), and Delphi 13 switches between Plugin and
Server on OK at once. In Delphi 12 the provider stays DelphiLSP, and every change of mode takes effect only after
restarting Delphi 12. Details: [Usage](docs/en/usage.md#interaction-with-delphilsp),
[Settings](docs/en/settings.md#operating-mode) and [LSP server](docs/en/lsp-server.md#server-mode).

## Requirements

- Delphi 13 / RAD Studio 37.0 or Delphi 12 / RAD Studio 23.0, the 32-bit IDE each. The 64-bit IDE of Delphi 13 and
  Delphi 11 and older are not supported.
- For your own build there is a separate project group without tests for Delphi 12
  (see [Building for Delphi 12](docs/en/installation.md#building-for-delphi-12)).

## Installing

There are three ways; the files are in the [GitHub release](https://github.com/nrodear/DelphiCodeCompletion/releases/latest):

- **Setup** `dpccSetup-<version>.exe`: installs dpcc per user for Delphi 12 and Delphi 13 and registers it in the
  IDE.
- **Prebuilt packages** `dpcc.Packages-<version>.zip`: the built BPLs for registering by hand, without building
  yourself.
- **Your own build** from the source code, see below.

`dpcc.LspServer-<version>.zip` contains only `dpcc.LspServer.exe` in 32 and 64 bit (for the Server mode, also as a
standalone LSP server for other editors). Details: [Installation](docs/en/installation.md#three-ways).

For VS Code there are two VSIX files: `dpcc.VSCode-<version>-win32-x64.vsix` with the 64-bit server, nothing to
set, and `dpcc.VSCode-<version>.vsix` without a server (path to `dpcc.LspServer.exe` in `dpcc.server.path`), see
[dpcc in VS Code](#dpcc-in-vs-code).

### Building and registering

Open the project group `dpcc_d13.groupproj` in the IDE and build all projects (Win32, Debug). The output goes to
`Output\Win32\Debug` (BPLs in `Bpl`, the test program and the standalone LSP server `dpcc.LspServer.exe` in `Bin`, see [LSP server](docs/en/lsp-server.md); the 64-bit EXE is built in a separate step into `Output\Win64\Debug\Bin`). For Delphi 12 it is `dpcc_d12.groupproj` with
the configuration D12 (never Debug) and the output in `Output\Win32\D12`. More on this: [Development](docs/en/development.md).

Then register the plugin:

1. In the IDE, add the file `Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl` via
   **Component › Install Packages…**.
2. At run time, `dpcc.Plugin370.bpl` needs the three BPLs `dpcc.Cache370`, `dpcc.Server370`
   and `dpcc.IDE370`. Windows looks for
   them via the PATH. The folder `Output\Win32\Debug\Bpl` must therefore be in the IDE's PATH.
3. Under Delphi 12 the files are named `…290.bpl` (plugin `dpcc.Plugin290.bpl`), the folder is
   `Output\Win32\D12\Bpl`.

#### Setting the IDE PATH

The entry belongs in the IDE's PATH override (**Tools › Options › IDE › Environment Variables ›
User overrides**), not in the Windows PATH. Example, if the repo is in `D:\src\DelphiCodeCompletion`:

```
D:\src\DelphiCodeCompletion\Output\Win32\Debug\Bpl;$(PATH)
```

Or with the script, from the repo folder and with the IDE closed:

```powershell
powershell -NoProfile -File Tools\IdePath.ps1                 # show status
powershell -NoProfile -File Tools\IdePath.ps1 -Action Add     # add the BPL folder
powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove  # remove the entry again
```

The entry takes effect at the next start of the IDE. All steps, checking and uninstalling:
[Installation](docs/en/installation.md).

The options are under **Tools › Options › Third Party › Code Completion - dpcc**: [Settings](docs/en/settings.md).
If something does not work: [Troubleshooting](docs/en/troubleshooting.md).

## Tests

```
Output\Win32\Debug\Bin\dpcc.Completion.Tests.exe --exclude:Benchmark --exitbehavior:Continue
```

See [Development](docs/en/development.md#testing). The tests exist only for Delphi 13.

## License

MIT, see [LICENSE](LICENSE).
