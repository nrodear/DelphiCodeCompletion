Deutsch | [English](../en/editors.md) | [Français](../fr/editors.md)

# Andere Editoren einrichten

`dpcc.LspServer.exe` ist ein Language Server über stdio. Jeder Editor mit einem LSP-Client kann ihn starten. Diese
Seite enthält je Editor eine Vorlage für die Konfiguration. Für VS Code gibt es eine eigene Erweiterung, siehe
[LSP-Server, VS Code](lsp-server.md#vs-code).

**Stand der Vorlagen:** Geprüft ist der Server bisher nur mit VS Code. Die Vorlagen dieser Seite sind aus der
Dokumentation und den Quelltexten der Editoren zusammengestellt (Stand 14.12.2026) und **noch an keinem dieser
Editoren ausprobiert**. Was aus den Quellen nicht sicher hervorgeht, steht je Editor unter „Nicht belegt“.

| Editor | Einrichtung | Nicht als Pascal erkannt |
|---|---|---|
| [Neovim](#neovim) ab 0.11 | Datei `lsp/dpcc.lua` | `.dpk` |
| [Helix](#helix) | `languages.toml` | – (die Vorlage nennt alle Endungen) |
| [Sublime Text 4](#sublime-text) mit Paket LSP | `LanguageServers.sublime-settings` | `.dpk`, `.inc` |
| [Emacs](#emacs) ab 29 mit eglot | `init.el` | `.dpk`, `.inc` |
| [Kate](#kate) | Benutzer-JSON des LSP-Clients | `.dpr`, `.dpk`, `.inc` |
| [Qt Creator](#qt-creator) | Dialog „Generic StdIO Language Server“ | – (über das Dateimuster) |
| [Notepad++](#notepad) mit NppLspClient | `NppLspClientConfig.toml` | `.dpk` |
| [JetBrains-IDEs](#jetbrains-ides) mit LSP4IJ | Dialog „New Language Server“ | – (über das Dateimuster) |

Nicht möglich ohne eigene Erweiterung: Zed und Visual Studio. Lazarus hat keinen LSP-Client.

## Was für alle gilt

dpcc ist eine Ergänzung für lizenzierte Delphi-Nutzer. Es ersetzt Delphi nicht: Compiler, RTL und VCL kommen aus der
eigenen, lizenzierten Delphi-Installation (Delphi 12 oder 13, auch Community Edition); dpcc liefert nichts davon mit.

| Angabe | Wert |
|---|---|
| Befehl | der volle Pfad zu `dpcc.LspServer.exe`, in den Vorlagen `C:/Pfad/dpcc.LspServer.exe`. Pflichtparameter gibt es nicht. |
| Parameter | empfohlen `--cache-root <Ordner>`, damit der Editor eine eigene Ablage bekommt; `--log-level info` für ein ausführlicheres Protokoll |
| Dateien | `.pas`, `.dpr`, `.dpk`, `.inc` |
| Sprach-ID | beliebig. Der Server richtet sich nach der Datei, nicht nach der `languageId`; geprüft mit `pascal`, `objectpascal`, `opascal`, `delphi` und einer leeren Angabe. |
| Projekt | die `.dproj` im gemeldeten Arbeitsbereichsordner. Hat dieser keine oder meldet der Editor keinen Arbeitsbereich: die `.dproj` im Ordner der geöffneten Datei oder im nächsten Ordner darüber. Einzelheiten: [Projektdatei finden](lsp-server.md#projektdatei-finden). |
| System | Windows, mit installiertem Delphi 12 oder 13 für die Bibliothek (RTL, VCL, FireDAC …) |

Mehr dazu, auch zu den Einstellungen und zu `dpcc.json`, steht unter
[LSP-Server, Andere Editoren](lsp-server.md#andere-editoren). Das Protokoll des Servers liegt in der Ablage unter
`Logs\LspServer`; es hilft, wenn der Editor selbst wenig anzeigt.

Ordnet ein Editor eine der Endungen nicht Pascal zu (dritte Spalte oben), startet er den Server für solche Dateien
nicht. Dann die Endung im Editor der Pascal-Hervorhebung zuordnen; die Hinweise stehen je Editor.

## Neovim

Ab Neovim 0.11, ohne Plugin. Datei `%LOCALAPPDATA%\nvim\lsp\dpcc.lua`:

```lua
return {
  cmd = { 'C:/Pfad/dpcc.LspServer.exe' },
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

Dazu in `%LOCALAPPDATA%\nvim\init.lua`:

```lua
vim.filetype.add({ extension = { dpk = 'pascal' } })
vim.lsp.enable('dpcc')
```

- Die Funktion `root_dir` ist nötig, weil `root_markers` nur feste Dateinamen kennt, keine Muster wie `*.dproj`.
- Neovim erkennt `.pas` und `.dpr` als `pascal`, `.inc` nach dem Inhalt der ersten Zeilen (erzwingen mit
  `vim.g.filetype_inc = 'pascal'`), `.dpk` gar nicht; daher die Zeile mit `vim.filetype.add`.
- Neustart des Servers: `:lsp restart` (ab 0.12). In 0.11 gibt es den Befehl nicht; dort Neovim neu starten oder
  `:LspRestart` aus dem Plugin nvim-lspconfig nehmen. Prüfen mit `:checkhealth vim.lsp`.
- Der Eintrag `delphi_ls` in nvim-lspconfig gehört zu DelphiLSP, nicht zu dpcc; beide zugleich liefern doppelte
  Vorschläge.

Nicht belegt: ob der Server ohne gefundene Wurzel startet, wenn `on_dir` nichts bekommt; darum fällt die Vorlage auf
den Ordner der Datei zurück.

## Helix

Datei `%AppData%\helix\languages.toml`:

```toml
[language-server.dpcc]
command = "C:/Pfad/dpcc.LspServer.exe"
args = []

[[language]]
name = "pascal"
file-types = ["pas", "pp", "inc", "lpr", "dpr", "dpk"]
roots = ["*.dproj", "*.dpr"]
language-servers = ["dpcc"]
```

- Helix führt die Datei mit seinem eingebauten Eintrag `pascal` zusammen. Listen werden dabei ersetzt: `file-types`
  muss also alle Endungen nennen, und `language-servers` ersetzt den voreingestellten Server `pasls`.
- Muster in `roots` kennt Helix erst nach der Version 25.07.1. In 25.07.1 bleibt die Zeile wirkungslos, und Helix
  meldet als Arbeitsbereich die Wurzel der Versionsverwaltung oder den Ordner, in dem es gestartet wurde. Liegt dort
  keine `.dproj`, sucht der Server sie vom Ordner der geöffneten Datei an aufwärts.
- Neustart des Servers: `:lsp-restart`. Prüfen mit `hx --health pascal`.

## Sublime Text

Sublime Text 4 mit dem Paket LSP. Datei `Packages/User/LanguageServers.sublime-settings` (Menü *Preferences › Package
Settings › LSP › Server Configurations*):

```json
{
  "dpcc": {
    "enabled": true,
    "command": ["C:/Pfad/dpcc.LspServer.exe"],
    "selector": "source.pascal"
  }
}
```

- Ältere Fassungen des Pakets erwarten denselben Eintrag unter `"clients"` in `LSP.sublime-settings`; die aktuelle
  liest das nur noch aus Rücksicht auf alte Einstellungen.
- Sublimes Pascal-Syntax gilt für `.pas`, `.p` und `.dpr`. Für `.dpk` und `.inc` die Syntax zuordnen, zum Beispiel
  über *View › Syntax › Open all with current extension as… › Pascal*.
- Neustart des Servers: Befehl „LSP: Restart Server“ in der Befehlspalette.

Nicht belegt: ab welcher Version des Pakets die Datei `LanguageServers.sublime-settings` gilt (ihre Geschichte
beginnt im April 2026).

## Emacs

Emacs ab 29 mit dem eingebauten eglot. In `init.el`:

```elisp
;; Object Pascal auch für .pas und .dpk (Emacs ordnet nur .dpr opascal-mode zu)
(add-to-list 'auto-mode-alist '("\\.\\(pas\\|dpk\\)\\'" . opascal-mode))

;; Projektwurzel am Ordner mit einer .dproj erkennen, auch ohne Versionsverwaltung
(setq project-vc-extra-root-markers '("*.dproj"))

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '(((opascal-mode :language-id "pascal")
                  (pascal-mode :language-id "pascal"))
                 . ("C:/Pfad/dpcc.LspServer.exe"))))
```

- Start mit `M-x eglot`, neu verbinden mit `M-x eglot-reconnect`, das Protokoll zeigt `M-x eglot-events-buffer`.
- Von sich aus öffnet Emacs `.pas` in `pascal-mode` und `.dpr` in `opascal-mode`; `.dpk` und `.inc` sind keinem
  Modus zugeordnet. Die erste Zeile der Vorlage legt `.pas` und `.dpk` auf `opascal-mode`. `.inc` fehlt darin mit
  Absicht, weil andere Sprachen die Endung auch nutzen; bei Bedarf ergänzen.
- Ohne `:language-id` schickt eglot für `opascal-mode` die Sprach-ID `opascal`. Der Server nimmt auch die an; die
  Vorlage setzt trotzdem `pascal`.

## Kate

Im Dialog *Einstellungen › Kate einrichten › LSP-Client*, Reiter „User Server Settings“. Kate 26.12 hat das Format
geändert, deshalb gibt es zwei Vorlagen.

Kate 26.12 und neuer:

```json
{
  "servers": {
    "pascal": {
      "highlightingModeRegex": "^Pascal$",
      "servers": {
        "pasls": { "disabled": true },
        "dpcc": {
          "command": ["C:/Pfad/dpcc.LspServer.exe"],
          "rootIndicationFilePatterns": ["*.dproj", "*.dpr"],
          "priority": 10
        }
      }
    }
  }
}
```

Kate 26.08 und älter:

```json
{
  "servers": {
    "pascal": {
      "command": ["C:/Pfad/dpcc.LspServer.exe"],
      "highlightingModeRegex": "^Pascal$",
      "rootIndicationFilePatterns": ["*.dproj", "*.dpr"]
    }
  }
}
```

- Kate 26.12 lehnt das alte Format mit einer Warnung ab und startet dann keinen Server.
- Seit November 2026 bringt Kate einen eigenen Eintrag für Pascal mit dem Server `pasls` mit. Die Vorlage schaltet
  ihn ab; je Dokument läuft nur ein Server.
- `rootIndicationFilePatterns` sucht vom Ordner der Datei aufwärts und nimmt den nächsten Ordner mit einem Treffer.
- Kates Modus „Pascal“ gilt für `.p`, `.pas` und `.pp`. Für `.dpr`, `.dpk` und `.inc` den Modus in Kates
  Einstellungen zu den Dateitypen zuordnen.

Nicht belegt: der Ort der Datei unter Windows (vermutlich `%LOCALAPPDATA%\kate\lspclient\settings.json`) und die
genaue Beschriftung der Menüs in der deutschen Oberfläche.

## Qt Creator

Dialog *Preferences › Language Client › Add › Generic StdIO Language Server* (Qt Creator 21):

| Feld | Wert |
|---|---|
| Name | `dpcc` |
| Language | „Set MIME Types…“: `text/x-pascal`; File pattern: `*.pas;*.dpr;*.dpk;*.inc` |
| Startup behavior | „Start Server per Project or Open File“ |
| Initialization options | leer |
| Executable | `C:/Pfad/dpcc.LspServer.exe` |
| Arguments | leer |

- Ohne MIME-Typ und ohne Dateimuster bekommt der Server keine Dateien. Die Muster werden mit `;` getrennt.
- Qt Creator schickt für Pascal eine leere Sprach-ID. Der Server kommt damit zurecht.

Nicht belegt: wo „Preferences“ unter Windows im Menü liegt, und welche der vier Startarten am besten passt.

## Notepad++

Mit dem Plugin NppLspClient. Das Plugin ist nach eigener Angabe eine frühe Alpha-Fassung (0.0.40-alpha vom Mai 2026).
Konfiguration über das Plugin-Menü *NppLspClient › Open configuration* (Datei `NppLspClientConfig.toml` im Ordner
`NppLspClient` der Plugin-Konfiguration):

```toml
[general]
enable_logging = true

[lspservers.pascal]
mode = "io"
executable = 'C:\Pfad\dpcc.LspServer.exe'
args = ''
auto_start_server = false
```

- Der Abschnitt `[general]` muss vorhanden sein. Der Name hinter `lspservers.` ist der Sprachname von Notepad++ in
  Kleinbuchstaben.
- `auto_start_server = false` empfiehlt der Autor; der Server startet dann über „Start server for current language“
  im Plugin-Menü.
- Als Arbeitsbereich meldet das Plugin den Ordner aus „Ordner als Arbeitsbereich“, sonst den Ordner der Datei. Liegt
  dort keine `.dproj`, sucht der Server sie vom Ordner der geöffneten Datei an aufwärts.
- Notepad++ führt `.pas`, `.pp`, `.p`, `.inc`, `.lpr` und `.dpr` als Pascal. `.dpk` im Stil-Konfigurator als
  Benutzer-Erweiterung von Pascal ergänzen.

Nicht belegt: ob die aktuelle Binärfassung dieselben Schlüssel nutzt. Die veröffentlichten Quellen des Plugins sind
laut Autor älter als sie.

## JetBrains-IDEs

Mit dem Plugin LSP4IJ (0.30). Dialog *Settings › Languages & Frameworks › Language Servers*, dort `+`:

| Reiter | Feld | Wert |
|---|---|---|
| Server | Name | `dpcc` |
| Server | Command | `C:/Pfad/dpcc.LspServer.exe` |
| Mappings | File name patterns | `*.pas;*.dpr;*.dpk;*.inc`, Language ID `pascal` |

Dasselbe als Vorlage zum Importieren (Ordner `dpcc` mit der Datei `template.json`, dann „Import template…“):

```json
{
  "name": "dpcc",
  "programArgs": {
    "default": "C:/Pfad/dpcc.LspServer.exe"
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

- Die Dokumentation von LSP4IJ rät zu Dateimustern statt eines eigenen Dateityps, weil sonst die Hervorhebung über
  TextMate entfällt.
- Eine Hervorhebung für Pascal kommt über *Settings › Editor › TextMate Bundles*; dort lässt sich auch der Ordner
  einer VS-Code-Erweiterung mit Pascal-Grammatik einbinden.
- Als Arbeitsbereich meldet LSP4IJ den Projektordner der IDE. Seine Wurzel-Marker kennen nur feste Dateinamen, keine
  Muster wie `*.dproj`. Liegt im Projektordner keine `.dproj`, sucht der Server sie vom Ordner der geöffneten Datei
  an aufwärts.

Nicht belegt: ob die IDE eine Pascal-Grammatik mitbringt, und ob der Import einen Dateityp nur aus Mustern ohne
Rückfrage annimmt.
