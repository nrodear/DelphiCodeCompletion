[Deutsch](../de/editors.md) | [English](../en/editors.md) | Français

# Configurer d’autres éditeurs

`dpcc.LspServer.exe` est un serveur de langage sur stdio. Tout éditeur doté d’un client LSP peut le lancer. Cette
page donne un modèle de configuration par éditeur. VS Code a sa propre extension, voir
[Serveur LSP, VS Code](lsp-server.md#vs-code).

**État des modèles :** jusqu’ici, le serveur n’est testé qu’avec VS Code. Les modèles de cette page sont établis à
partir de la documentation et du code source des éditeurs (état au 14 décembre 2026) et **n’ont encore été essayés
dans aucun de ces éditeurs**. Ce que les sources ne tranchent pas figure, par éditeur, sous « Non confirmé ».

| Éditeur | Configuration | Non reconnu comme Pascal |
|---|---|---|
| [Neovim](#neovim) à partir de 0.11 | fichier `lsp/dpcc.lua` | `.dpk` |
| [Helix](#helix) | `languages.toml` | – (le modèle nomme toutes les extensions) |
| [Sublime Text 4](#sublime-text) avec le paquet LSP | `LanguageServers.sublime-settings` | `.dpk`, `.inc` |
| [Emacs](#emacs) à partir de 29 avec eglot | `init.el` | `.dpk`, `.inc` |
| [Kate](#kate) | JSON utilisateur du client LSP | `.dpr`, `.dpk`, `.inc` |
| [Qt Creator](#qt-creator) | dialogue « Generic StdIO Language Server » | – (par le motif de fichiers) |
| [Notepad++](#notepad) avec NppLspClient | `NppLspClientConfig.toml` | `.dpk` |
| [IDE JetBrains](#ide-jetbrains) avec LSP4IJ | dialogue « New Language Server » | – (par le motif de fichiers) |

Impossible sans extension propre : Zed et Visual Studio. Lazarus n’a pas de client LSP.

## Ce qui vaut pour tous

dpcc est un complément destiné aux utilisateurs de Delphi disposant d’une licence. Il ne remplace pas Delphi : le
compilateur, la RTL et la VCL proviennent de votre propre installation de Delphi sous licence (Delphi 12 ou 13, y
compris l’édition Community) ; dpcc n’en fournit aucun.

| Élément | Valeur |
|---|---|
| Commande | le chemin complet de `dpcc.LspServer.exe`, dans les modèles `C:/Chemin/dpcc.LspServer.exe`. Il n’y a pas de paramètre obligatoire. |
| Paramètres | recommandé : `--cache-root <dossier>`, pour que l’éditeur ait son propre stockage ; `--log-level info` pour un journal plus détaillé |
| Fichiers | `.pas`, `.dpr`, `.dpk`, `.inc` |
| Identifiant de langage | quelconque. Le serveur se règle sur le fichier, pas sur `languageId` ; testé avec `pascal`, `objectpascal`, `opascal`, `delphi` et une valeur vide. |
| Projet | le `.dproj` du dossier d’espace de travail annoncé par le client. Si ce dossier n’en a pas, ou si l’éditeur n’annonce aucun espace de travail : le `.dproj` du dossier du fichier ouvert ou du dossier le plus proche au-dessus. Détails : [Trouver le fichier de projet](lsp-server.md#trouver-le-fichier-de-projet). |
| Système | Windows, avec Delphi 12 ou 13 installé pour la bibliothèque (RTL, VCL, FireDAC …) |

Pour en savoir plus, y compris sur les paramètres et sur `dpcc.json`, voir
[Serveur LSP, Autres éditeurs](lsp-server.md#autres-éditeurs). Le journal du serveur se trouve dans le stockage, sous
`Logs\LspServer` ; il aide quand l’éditeur lui-même montre peu de chose.

Si un éditeur n’associe pas l’une des extensions à Pascal (troisième colonne ci-dessus), il ne lance pas le serveur
pour ces fichiers. Il faut alors associer l’extension à la coloration Pascal dans l’éditeur ; les indications
figurent par éditeur.

## Neovim

À partir de Neovim 0.11, sans plugin. Fichier `%LOCALAPPDATA%\nvim\lsp\dpcc.lua` :

```lua
return {
  cmd = { 'C:/Chemin/dpcc.LspServer.exe' },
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

En plus, dans `%LOCALAPPDATA%\nvim\init.lua` :

```lua
vim.filetype.add({ extension = { dpk = 'pascal' } })
vim.lsp.enable('dpcc')
```

- La fonction `root_dir` est nécessaire, car `root_markers` ne connaît que des noms de fichiers fixes, pas de motifs
  comme `*.dproj`.
- Neovim reconnaît `.pas` et `.dpr` comme `pascal`, `.inc` d’après le contenu des premières lignes (à forcer avec
  `vim.g.filetype_inc = 'pascal'`), et pas du tout `.dpk` ; d’où la ligne avec `vim.filetype.add`.
- Redémarrer le serveur : `:lsp restart` (à partir de 0.12). La version 0.11 n’a pas cette commande ; il faut y
  redémarrer Neovim ou utiliser `:LspRestart` du plugin nvim-lspconfig. Vérifier avec `:checkhealth vim.lsp`.
- L’entrée `delphi_ls` de nvim-lspconfig appartient à DelphiLSP, pas à dpcc ; les deux à la fois donnent des
  propositions en double.

Non confirmé : si le serveur démarre sans racine quand `on_dir` ne reçoit rien ; c’est pourquoi le modèle se rabat
sur le dossier du fichier.

## Helix

Fichier `%AppData%\helix\languages.toml` :

```toml
[language-server.dpcc]
command = "C:/Chemin/dpcc.LspServer.exe"
args = []

[[language]]
name = "pascal"
file-types = ["pas", "pp", "inc", "lpr", "dpr", "dpk"]
roots = ["*.dproj", "*.dpr"]
language-servers = ["dpcc"]
```

- Helix fusionne le fichier avec son entrée intégrée `pascal`. Les listes sont alors remplacées : `file-types` doit
  donc nommer toutes les extensions, et `language-servers` remplace le serveur prédéfini `pasls`.
- Helix ne connaît les motifs dans `roots` qu’après la version 25.07.1. Dans la 25.07.1, la ligne reste sans effet,
  et Helix annonce comme espace de travail la racine de la gestion de versions ou le dossier où il a été lancé. S’il
  n’y a pas de `.dproj` à cet endroit, le serveur le cherche à partir du dossier du fichier ouvert en remontant.
- Redémarrer le serveur : `:lsp-restart`. Vérifier avec `hx --health pascal`.

## Sublime Text

Sublime Text 4 avec le paquet LSP. Fichier `Packages/User/LanguageServers.sublime-settings` (menu *Preferences ›
Package Settings › LSP › Server Configurations*) :

```json
{
  "dpcc": {
    "enabled": true,
    "command": ["C:/Chemin/dpcc.LspServer.exe"],
    "selector": "source.pascal"
  }
}
```

- Les versions plus anciennes du paquet attendent la même entrée sous `"clients"` dans `LSP.sublime-settings` ; la
  version actuelle ne la lit plus que par égard pour les anciens réglages.
- La syntaxe Pascal de Sublime couvre `.pas`, `.p` et `.dpr`. Pour `.dpk` et `.inc`, associer la syntaxe, par
  exemple avec *View › Syntax › Open all with current extension as… › Pascal*.
- Redémarrer le serveur : commande « LSP: Restart Server » de la palette de commandes.

Non confirmé : à partir de quelle version du paquet le fichier `LanguageServers.sublime-settings` s’applique (son
historique commence en avril 2026).

## Emacs

Emacs à partir de 29 avec eglot intégré. Dans `init.el` :

```elisp
;; Object Pascal aussi pour .pas et .dpk (Emacs n'associe que .dpr à opascal-mode)
(add-to-list 'auto-mode-alist '("\\.\\(pas\\|dpk\\)\\'" . opascal-mode))

;; Reconnaître la racine du projet au dossier contenant un .dproj, même sans gestion de versions
(setq project-vc-extra-root-markers '("*.dproj"))

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '(((opascal-mode :language-id "pascal")
                  (pascal-mode :language-id "pascal"))
                 . ("C:/Chemin/dpcc.LspServer.exe"))))
```

- Démarrer avec `M-x eglot`, reconnecter avec `M-x eglot-reconnect` ; `M-x eglot-events-buffer` montre le
  protocole.
- De lui-même, Emacs ouvre `.pas` en `pascal-mode` et `.dpr` en `opascal-mode` ; `.dpk` et `.inc` ne sont associés
  à aucun mode. La première ligne du modèle met `.pas` et `.dpk` en `opascal-mode`. `.inc` en est absent à dessein,
  car d’autres langages utilisent aussi cette extension ; à ajouter au besoin.
- Sans `:language-id`, eglot envoie pour `opascal-mode` l’identifiant de langage `opascal`. Le serveur l’accepte
  aussi ; le modèle fixe tout de même `pascal`.

## Kate

Dans le dialogue *Configuration › Configurer Kate › Client LSP*, onglet « User Server Settings ». Kate 26.12 a changé
le format ; il y a donc deux modèles.

Kate 26.12 et versions suivantes :

```json
{
  "servers": {
    "pascal": {
      "highlightingModeRegex": "^Pascal$",
      "servers": {
        "pasls": { "disabled": true },
        "dpcc": {
          "command": ["C:/Chemin/dpcc.LspServer.exe"],
          "rootIndicationFilePatterns": ["*.dproj", "*.dpr"],
          "priority": 10
        }
      }
    }
  }
}
```

Kate 26.08 et versions antérieures :

```json
{
  "servers": {
    "pascal": {
      "command": ["C:/Chemin/dpcc.LspServer.exe"],
      "highlightingModeRegex": "^Pascal$",
      "rootIndicationFilePatterns": ["*.dproj", "*.dpr"]
    }
  }
}
```

- Kate 26.12 refuse l’ancien format avec un avertissement et ne lance alors aucun serveur.
- Depuis novembre 2026, Kate livre sa propre entrée pour Pascal avec le serveur `pasls`. Le modèle la désactive ; un
  seul serveur tourne par document.
- `rootIndicationFilePatterns` cherche vers le haut à partir du dossier du fichier et prend le dossier le plus proche
  qui correspond.
- Le mode « Pascal » de Kate couvre `.p`, `.pas` et `.pp`. Pour `.dpr`, `.dpk` et `.inc`, associer le mode dans les
  réglages de Kate pour les types de fichiers.

Non confirmé : l’emplacement du fichier sous Windows (sans doute `%LOCALAPPDATA%\kate\lspclient\settings.json`) et le
libellé exact des menus dans l’interface française.

## Qt Creator

Dialogue *Preferences › Language Client › Add › Generic StdIO Language Server* (Qt Creator 21) :

| Champ | Valeur |
|---|---|
| Name | `dpcc` |
| Language | « Set MIME Types… » : `text/x-pascal` ; File pattern : `*.pas;*.dpr;*.dpk;*.inc` |
| Startup behavior | « Start Server per Project or Open File » |
| Initialization options | vide |
| Executable | `C:/Chemin/dpcc.LspServer.exe` |
| Arguments | vide |

- Sans type MIME et sans motif de fichiers, le serveur ne reçoit aucun fichier. Les motifs sont séparés par `;`.
- Qt Creator envoie pour Pascal un identifiant de langage vide. Le serveur s’en accommode.

Non confirmé : où se trouve « Preferences » dans le menu sous Windows, et lequel des quatre modes de démarrage
convient le mieux.

## Notepad++

Avec le plugin NppLspClient. D’après son auteur, le plugin est une version alpha précoce (0.0.40-alpha de mai 2026).
Configuration par le menu du plugin *NppLspClient › Open configuration* (fichier `NppLspClientConfig.toml` dans le
dossier `NppLspClient` de la configuration des plugins) :

```toml
[general]
enable_logging = true

[lspservers.pascal]
mode = "io"
executable = 'C:\Chemin\dpcc.LspServer.exe'
args = ''
auto_start_server = false
```

- La section `[general]` doit être présente. Le nom après `lspservers.` est le nom du langage dans Notepad++, en
  minuscules.
- L’auteur recommande `auto_start_server = false` ; le serveur démarre alors par « Start server for current
  language » dans le menu du plugin.
- Comme espace de travail, le plugin annonce le dossier de « Dossier en tant qu’espace de travail », sinon le dossier
  du fichier. S’il n’y a pas de `.dproj` à cet endroit, le serveur le cherche à partir du dossier du fichier ouvert
  en remontant.
- Notepad++ traite `.pas`, `.pp`, `.p`, `.inc`, `.lpr` et `.dpr` comme du Pascal. Ajouter `.dpk` dans le
  configurateur de styles, comme extension utilisateur de Pascal.

Non confirmé : si la version binaire actuelle utilise les mêmes clés. D’après l’auteur, les sources publiées du
plugin sont plus anciennes qu’elle.

## IDE JetBrains

Avec le plugin LSP4IJ (0.30). Dialogue *Settings › Languages & Frameworks › Language Servers*, puis `+` :

| Onglet | Champ | Valeur |
|---|---|---|
| Server | Name | `dpcc` |
| Server | Command | `C:/Chemin/dpcc.LspServer.exe` |
| Mappings | File name patterns | `*.pas;*.dpr;*.dpk;*.inc`, Language ID `pascal` |

La même chose sous forme de modèle à importer (dossier `dpcc` avec le fichier `template.json`, puis « Import
template… ») :

```json
{
  "name": "dpcc",
  "programArgs": {
    "default": "C:/Chemin/dpcc.LspServer.exe"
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

- La documentation de LSP4IJ conseille des motifs de noms de fichiers plutôt qu’un type de fichier propre, sans quoi
  la coloration par TextMate disparaît.
- La coloration pour Pascal passe par *Settings › Editor › TextMate Bundles* ; on peut aussi y ajouter le dossier
  d’une extension VS Code contenant une grammaire Pascal.
- Comme espace de travail, LSP4IJ annonce le dossier de projet de l’IDE. Ses marqueurs de racine ne connaissent que
  des noms de fichiers fixes, pas de motifs comme `*.dproj`. Si le dossier de projet n’a pas de `.dproj`, le serveur
  le cherche à partir du dossier du fichier ouvert en remontant.

Non confirmé : si l’IDE livre une grammaire Pascal, et si l’import accepte sans question un type de fichier fait
uniquement de motifs.
