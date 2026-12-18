[Deutsch](../de/editors.md) | English | [Français](../fr/editors.md)

# Setting up other editors

`dpcc.LspServer.exe` is a language server over stdio. Any editor with an LSP client can start it. This page holds a
configuration template for each editor. VS Code has its own extension, see
[LSP server, VS Code](lsp-server.md#vs-code).

**State of the templates:** So far the server is tested with VS Code only. The templates on this page are put
together from the documentation and the source code of the editors (as of 14 December 2026) and **have not yet been
tried in any of these editors**. What the sources do not settle is listed per editor under “Not confirmed”.

| Editor | Set up in | Not recognised as Pascal |
|---|---|---|
| [Neovim](#neovim) 0.11 and later | file `lsp/dpcc.lua` | `.dpk` |
| [Helix](#helix) | `languages.toml` | – (the template names all extensions) |
| [Sublime Text 4](#sublime-text) with the LSP package | `LanguageServers.sublime-settings` | `.dpk`, `.inc` |
| [Emacs](#emacs) 29 and later with eglot | `init.el` | `.dpk`, `.inc` |
| [Kate](#kate) | user JSON of the LSP client | `.dpr`, `.dpk`, `.inc` |
| [Qt Creator](#qt-creator) | dialog “Generic StdIO Language Server” | – (by the file pattern) |
| [Notepad++](#notepad) with NppLspClient | `NppLspClientConfig.toml` | `.dpk` |
| [JetBrains IDEs](#jetbrains-ides) with LSP4IJ | dialog “New Language Server” | – (by the file pattern) |

Not possible without an extension of their own: Zed and Visual Studio. Lazarus has no LSP client.

## What applies to all

dpcc is an add-on for licensed Delphi users. It does not replace Delphi: compiler, RTL and VCL come from your own
licensed Delphi installation (Delphi 12 or 13, including the Community Edition); dpcc ships none of them.

| Item | Value |
|---|---|
| Command | the full path to `dpcc.LspServer.exe`, in the templates `C:/Path/dpcc.LspServer.exe`. There are no required parameters. |
| Parameters | recommended `--cache-root <folder>`, so that the editor gets a storage of its own; `--log-level info` for a more detailed log |
| Files | `.pas`, `.dpr`, `.dpk`, `.inc` |
| Language id | any. The server goes by the file, not by the `languageId`; tested with `pascal`, `objectpascal`, `opascal`, `delphi` and an empty value. |
| Project | the `.dproj` in the workspace folder the client names. If that folder has none, or the editor names no workspace: the `.dproj` in the folder of the opened file or in the nearest folder above it. Details: [Finding the project file](lsp-server.md#finding-the-project-file). |
| System | Windows, with Delphi 12 or 13 installed for the library (RTL, VCL, FireDAC …) |

More on this, also on the settings and on `dpcc.json`, is under
[LSP server, Other editors](lsp-server.md#other-editors). The log of the server lies in the storage under
`Logs\LspServer`; it helps when the editor itself shows little.

If an editor does not assign one of the extensions to Pascal (third column above), it does not start the server for
such files. Then assign the extension to the Pascal highlighting in the editor; the notes are given per editor.

## Neovim

Neovim 0.11 and later, without a plugin. File `%LOCALAPPDATA%\nvim\lsp\dpcc.lua`:

```lua
return {
  cmd = { 'C:/Path/dpcc.LspServer.exe' },
  filetypes = { 'pascal' },
  root_dir = function(bufnr, on_dir)
    local function by_ext(ext)
      return vim.fs.root(bufnr, function(name) return name:lower():match('%.' .. ext .. '$') ~= nil end)
    end
    on_dir(by_ext('dproj') or by_ext('dpr')
      or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
  end,
}
```

In addition, in `%LOCALAPPDATA%\nvim\init.lua`:

```lua
vim.filetype.add({ extension = { dpk = 'pascal' } })
vim.lsp.enable('dpcc')
```

- The function `root_dir` is needed because `root_markers` knows fixed file names only, no patterns such as
  `*.dproj`.
- Neovim recognises `.pas` and `.dpr` as `pascal`, `.inc` by the content of the first lines (force it with
  `vim.g.filetype_inc = 'pascal'`), and `.dpk` not at all; hence the line with `vim.filetype.add`.
- Restarting the server: `:lsp restart` (0.12 and later). 0.11 does not have the command; restart Neovim there or
  use `:LspRestart` from the plugin nvim-lspconfig. Check with `:checkhealth vim.lsp`.
- The entry `delphi_ls` in nvim-lspconfig belongs to DelphiLSP, not to dpcc; both at once give duplicate
  suggestions.

Not confirmed: whether the server starts without a root when `on_dir` gets nothing; that is why the template falls
back to the folder of the file.

## Helix

File `%AppData%\helix\languages.toml`:

```toml
[language-server.dpcc]
command = "C:/Path/dpcc.LspServer.exe"
args = []

[[language]]
name = "pascal"
file-types = ["pas", "pp", "inc", "lpr", "dpr", "dpk"]
roots = ["*.dproj", "*.dpr"]
language-servers = ["dpcc"]
```

- Helix merges the file with its built-in entry `pascal`. Lists are replaced in the process: `file-types` therefore
  has to name all extensions, and `language-servers` replaces the preset server `pasls`.
- Helix knows patterns in `roots` only after version 25.07.1. In 25.07.1 the line has no effect, and Helix names the
  root of the version control or the folder it was started in as the workspace. If there is no `.dproj` there, the
  server looks for it from the folder of the opened file upwards.
- Restarting the server: `:lsp-restart`. Check with `hx --health pascal`.

## Sublime Text

Sublime Text 4 with the LSP package. File `Packages/User/LanguageServers.sublime-settings` (menu *Preferences ›
Package Settings › LSP › Server Configurations*):

```json
{
  "dpcc": {
    "enabled": true,
    "command": ["C:/Path/dpcc.LspServer.exe"],
    "selector": "source.pascal"
  }
}
```

- Older versions of the package expect the same entry under `"clients"` in `LSP.sublime-settings`; the current one
  reads that only for the sake of old settings.
- Sublime's Pascal syntax covers `.pas`, `.p` and `.dpr`. Assign the syntax for `.dpk` and `.inc`, for example with
  *View › Syntax › Open all with current extension as… › Pascal*.
- Restarting the server: the command “LSP: Restart Server” in the command palette.

Not confirmed: from which version of the package the file `LanguageServers.sublime-settings` applies (its history
begins in April 2026).

## Emacs

Emacs 29 and later with the built-in eglot. In `init.el`:

```elisp
;; Object Pascal for .pas and .dpk as well (Emacs assigns only .dpr to opascal-mode)
(add-to-list 'auto-mode-alist '("\\.\\(pas\\|dpk\\)\\'" . opascal-mode))

;; Find the project root at the folder with a .dproj, also without version control
(setq project-vc-extra-root-markers '("*.dproj"))

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '(((opascal-mode :language-id "pascal")
                  (pascal-mode :language-id "pascal"))
                 . ("C:/Path/dpcc.LspServer.exe"))))
```

- Start with `M-x eglot`, reconnect with `M-x eglot-reconnect`; `M-x eglot-events-buffer` shows the protocol.
- By itself Emacs opens `.pas` in `pascal-mode` and `.dpr` in `opascal-mode`; `.dpk` and `.inc` are assigned to no
  mode. The first line of the template puts `.pas` and `.dpk` on `opascal-mode`. `.inc` is left out on purpose,
  because other languages use the extension too; add it if needed.
- Without `:language-id` eglot sends the language id `opascal` for `opascal-mode`. The server accepts that as well;
  the template sets `pascal` all the same.

## Kate

In the dialog *Settings › Configure Kate › LSP Client*, tab “User Server Settings”. Kate 26.12 changed the format,
so there are two templates.

Kate 26.12 and later:

```json
{
  "servers": {
    "pascal": {
      "highlightingModeRegex": "^Pascal$",
      "servers": {
        "pasls": { "disabled": true },
        "dpcc": {
          "command": ["C:/Path/dpcc.LspServer.exe"],
          "rootIndicationFilePatterns": ["*.dproj", "*.dpr"],
          "priority": 10
        }
      }
    }
  }
}
```

Kate 26.08 and earlier:

```json
{
  "servers": {
    "pascal": {
      "command": ["C:/Path/dpcc.LspServer.exe"],
      "highlightingModeRegex": "^Pascal$",
      "rootIndicationFilePatterns": ["*.dproj", "*.dpr"]
    }
  }
}
```

- Kate 26.12 rejects the old format with a warning and then starts no server.
- Since November 2026 Kate ships an entry of its own for Pascal with the server `pasls`. The template switches it
  off; only one server runs per document.
- `rootIndicationFilePatterns` searches upwards from the folder of the file and takes the nearest folder with a
  match.
- Kate's mode “Pascal” covers `.p`, `.pas` and `.pp`. Assign the mode for `.dpr`, `.dpk` and `.inc` in Kate's
  settings for file types.

Not confirmed: the place of the file under Windows (presumably `%LOCALAPPDATA%\kate\lspclient\settings.json`).

## Qt Creator

Dialog *Preferences › Language Client › Add › Generic StdIO Language Server* (Qt Creator 21):

| Field | Value |
|---|---|
| Name | `dpcc` |
| Language | “Set MIME Types…”: `text/x-pascal`; File pattern: `*.pas;*.dpr;*.dpk;*.inc` |
| Startup behavior | “Start Server per Project or Open File” |
| Initialization options | empty |
| Executable | `C:/Path/dpcc.LspServer.exe` |
| Arguments | empty |

- Without a MIME type and without a file pattern the server gets no files. The patterns are separated by `;`.
- Qt Creator sends an empty language id for Pascal. The server copes with that.

Not confirmed: where “Preferences” is in the menu under Windows, and which of the four startup behaviors fits best.

## Notepad++

With the plugin NppLspClient. By its own account the plugin is an early alpha version (0.0.40-alpha of May 2026).
Configuration through the plugin menu *NppLspClient › Open configuration* (file `NppLspClientConfig.toml` in the
folder `NppLspClient` of the plugin configuration):

```toml
[general]
enable_logging = true

[lspservers.pascal]
mode = "io"
executable = 'C:\Path\dpcc.LspServer.exe'
args = ''
auto_start_server = false
```

- The section `[general]` has to be there. The name after `lspservers.` is the language name of Notepad++ in lower
  case.
- The author recommends `auto_start_server = false`; the server then starts with “Start server for current
  language” in the plugin menu.
- As the workspace the plugin names the folder from “Folder as Workspace”, otherwise the folder of the file. If
  there is no `.dproj` there, the server looks for it from the folder of the opened file upwards.
- Notepad++ treats `.pas`, `.pp`, `.p`, `.inc`, `.lpr` and `.dpr` as Pascal. Add `.dpk` in the Style Configurator
  as a user extension of Pascal.

Not confirmed: whether the current binary version uses the same keys. According to the author the published sources
of the plugin are older than it.

## JetBrains IDEs

With the plugin LSP4IJ (0.30). Dialog *Settings › Languages & Frameworks › Language Servers*, there `+`:

| Tab | Field | Value |
|---|---|---|
| Server | Name | `dpcc` |
| Server | Command | `C:/Path/dpcc.LspServer.exe` |
| Mappings | File name patterns | `*.pas;*.dpr;*.dpk;*.inc`, Language ID `pascal` |

The same as a template to import (folder `dpcc` with the file `template.json`, then “Import template…”):

```json
{
  "name": "dpcc",
  "programArgs": {
    "default": "C:/Path/dpcc.LspServer.exe"
  },
  "fileTypeMappings": [
    {
      "fileType": {
        "patterns": ["*.pas", "*.dpr", "*.dpk", "*.inc"]
      },
      "languageId": "pascal"
    }
  ]
}
```

- The documentation of LSP4IJ recommends file name patterns instead of a file type of its own, because otherwise the
  highlighting through TextMate is lost.
- Highlighting for Pascal comes through *Settings › Editor › TextMate Bundles*; the folder of a VS Code extension
  with a Pascal grammar can be added there as well.
- As the workspace LSP4IJ names the project folder of the IDE. Its root markers know fixed file names only, no
  patterns such as `*.dproj`. If the project folder has no `.dproj`, the server looks for it from the folder of the
  opened file upwards.

Not confirmed: whether the IDE ships a Pascal grammar, and whether the import accepts a file type made of patterns
only without asking.
