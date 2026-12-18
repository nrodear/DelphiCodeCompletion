# Code Completion - dpcc for VS Code

Starts the dpcc language server (`dpcc.LspServer.exe`) and binds it to Delphi files (`.pas`, `.dpr`, `.dpk`, `.inc`).
It serves code completion, hover, signature help, go to definition and document symbols.

dpcc is an add-on for licensed Delphi users. It does not replace Delphi: compiler, RTL and VCL come from your own
licensed Delphi installation (Delphi 12 or 13, including the Community Edition); dpcc ships none of them. dpcc is not an
Embarcadero product; Delphi and RAD Studio are trademarks of Embarcadero Technologies.

This is an early version for testing. It runs on Windows only and brings no syntax colouring of its own.

## Install

There are two packages; neither is in the Marketplace yet. Build them with `npm run package` (see below) and
install one with “Extensions: Install from VSIX…”:

- `dpcc.VSCode-<version>-win32-x64.vsix` for Windows on x64. It holds the 64-bit server; nothing to set.
- `dpcc.VSCode-<version>.vsix` without a server, for everything else, such as Windows on ARM or a server you built
  yourself. Enter the full path to `dpcc.LspServer.exe` in the setting `dpcc.server.path`; until then the
  extension shows a message with a button that opens this setting.

## Settings

- `dpcc.server.path`: full path to `dpcc.LspServer.exe`. Empty: the server from the package (`win32-x64` only).
  The server is not part of this folder; build it from `Application/dpcc.LspServer.dproj` or take it from a
  release.
- `dpcc.trace.server`: `messages` or `verbose`, the detail of the protocol trace. The trace is written to the
  output channel `dpcc` once its log level is set to Trace (gear icon of the Output panel).

Three settings tell the server about the project. They apply per workspace folder and take effect without a restart
of the server:

- `dpcc.projectFile`: the project file (`.dproj`) of the folder, relative to the workspace folder or absolute.
  Without it the server takes the only `.dproj` of the folder. If there are several, it asks once which one to take
  and remembers the choice.
- `dpcc.delphiVersion`: the Delphi version to use, as product number (`10`, `10.1` to `10.4`, `11`, `12`, `13`) or
  as BDS version (`14.0` to `23.0`, `37.0`); `12` and `23.0` both mean Delphi 12. Without it, or if that version is
  not installed, the server takes the installed version that fits the `.dproj` or the next higher one, otherwise the
  newest.
- `dpcc.rtlSourcePath`: absolute path of the `source` folder (sources of the RTL and VCL) of your own licensed Delphi
  installation, in case the server does not find that installation by itself (for example on another drive or a network
  share). It is used only when no Delphi installation is found; its units and subfolders then count as library. Without
  an installation and without this setting the server shows a message. dpcc ships no sources from Embarcadero; under
  Embarcadero's license they must not be passed on to third parties.

For example in `.vscode/settings.json` of a folder with several projects:

```json
{
  "dpcc.projectFile": "Server/Server.dproj",
  "dpcc.delphiVersion": "12"
}
```

and in the user settings, if the server does not find your Delphi installation by itself:

```json
{
  "dpcc.rtlSourcePath": "D:\\Delphi\\source"
}
```

The command `dpcc: Select Project` lists the `.dproj` files of the workspace folders, those in subfolders too, and
writes the chosen one into `dpcc.projectFile` of its folder (`.vscode/settings.json`). The server then loads that
project without a restart. The entry “Let the server choose” removes the setting again.

A setting that is not set, or holds an empty text, does not reach the server; the values of its own settings file
then apply. In a workspace with several folders each folder gets its own values; the values the server gets at its
start are those of the workspace, without `dpcc.projectFile`, so it may ask for the project of a folder with several
`.dproj` before the value of that folder arrives.

The command `dpcc: Restart Language Server` starts the server again. Warnings and errors of the server appear in
the output channel `dpcc` (the server sends them as `window/logMessage`; the texts are German).

## When the server ends

A server that ends without being stopped is started again, and a message says so. After the fifth end within
three minutes it stays down; the message then offers “Restart Language Server”. Each of these messages has the
button “Open Log”, which opens the log of the server that ended.

The server writes its log below the storage of the extension, into `cache\Logs\LspServer\lsp-<date>-<process
id>.log`. The output channel `dpcc` names the file after each start, and the command `dpcc: Open Log of the
Language Server` opens the log of the server of this window.

## Other Delphi extensions

DelphiLSP (`EmbarcaderoTechnologies.delphilsp`) and OmniPascal (`Wosi.omnipascal`) bring a language server of their
own. With one of them enabled next to dpcc both answer, and completion entries, hovers and jump targets can appear
twice. dpcc then shows a message, once per window, and writes a line to the output channel `dpcc`. It switches
nothing off: disable one of the two in the Extensions view, for example with “Disable (Workspace)”. “Show
Extension” in the message opens that view with the other extension; “Don't Show Again” ends the message for that
extension, the line in the output channel stays.

## Build and test

```
npm install
npm run check
npm run build
npm test
```

`npm test` downloads its own copy of VS Code into `.vscode-test`, opens `examples/DpccDemo` and asks the server for
completion, hover, definition, signature help and document symbols. It then opens the workspaces in
`test/workspaces` and checks in the protocol of the server (below the storage of the extension in the test profile)
that `dpcc.projectFile` chooses the project and that an empty setting does not hide a value. One run loads
`test/fixtures/omnipascal`, an empty stand-in with the identifier of OmniPascal, and checks the message about a
second Delphi extension. Another run ends the server process five times and checks the new starts, the message
after the fifth end and the command that opens the log. A last run works on a copy of a workspace with three
projects and checks that `dpcc: Select Project` writes the setting and the server loads the chosen project. The
run `with-pascal` installs the extension Pascal (`alefragnani.pascal`) from the Marketplace into the test copy and
checks that next to it nothing appears twice. The server is taken from the variable
`DPCC_TEST_SERVER` or from `Output/Win64/Debug/Bin` and `Output/Win32/Debug/Bin` of this repository.

To try it by hand, run `npm run copy-server` (copies the 64-bit server from `Output/Win64/Debug/Bin` into the
folder `server`), open this folder in VS Code and press F5: a second window opens `examples/DpccDemo` with the
extension loaded.

## Packages

```
npm run package
npm run test:vsix
```

`npm run package` builds both packages into `installer/Output` of the repository. It takes the 64-bit server from
`Output/Win64/Debug/Bin` or from the variable `DPCC_PACKAGE_SERVER`, refuses a 32-bit program, puts the licence of
the repository into both packages and checks their content: the server only in the package for `win32-x64`, no
sources or tests in either. `.vscodeignore` lists what stays out.

`npm run test:vsix` installs each package into an own, empty folder of extensions of the test copy of VS Code and
runs the demo with it: dpcc is then loaded from the installed package, with the server out of the package or, for
the package without one, the server named in `dpcc.server.path`.
