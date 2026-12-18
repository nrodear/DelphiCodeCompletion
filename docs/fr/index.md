[Deutsch](../de/index.md) | [English](../en/index.md) | Français

# dpcc – Documentation

dpcc (Delphi Pascal Code Completion) est un plugin pour l'IDE Delphi. Il apporte sa propre complétion de code, une
aide aux paramètres et une infobulle sur les identificateurs. Pour cela, il construit son propre index du projet, des
chemins de recherche et de la bibliothèque : dans le processus de l'IDE ou, dans le mode Server, dans un processus
séparé (`dpcc.LspServer.exe`).

Version 0.3.1, pour Delphi 13 (RAD Studio 37.0) et Delphi 12 (RAD Studio 23.0), chaque fois l'IDE 32 bits. On
met dpcc en place avec le setup, avec les packages compilés ou en le compilant soi-même, voir
[Installation](installation.md) ; les fichiers se trouvent dans la
[release GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest).
Pour une compilation personnelle sous Delphi 12, il existe un groupe de projets distinct sans tests, voir
[Compiler pour Delphi 12](installation.md#compiler-pour-delphi-12).

dpcc est un complément destiné aux utilisateurs de Delphi disposant d'une licence. Il ne remplace pas Delphi : le
compilateur, la RTL et la VCL proviennent de votre propre installation de Delphi sous licence (Delphi 12 ou 13, y
compris l'édition Community) ; dpcc n'en fournit aucun. dpcc n'est pas un produit d'Embarcadero ; Delphi et RAD Studio
sont des marques d'Embarcadero Technologies.

L'interface de dpcc n'existe qu'en allemand et en anglais : dpcc affiche ses textes en allemand dans une IDE
allemande, sinon en anglais. Il n'y a pas de version française ; une IDE française affiche dpcc en anglais. Cette
documentation cite donc les textes de l'interface de dpcc en anglais, avec une traduction française entre
parenthèses.

## Pour les utilisateurs

| Page | Contenu |
|---|---|
| [Notes de version 0.3.1](../releases/v0.3.1_fr.md) | Ce qui a changé depuis la 0.3.0 : dpcc comme complément pour les utilisateurs de Delphi sous licence, textes modifiés, pas de nouvelles fonctions |
| [Notes de version 0.3.0](../releases/v0.3.0_fr.md) | Ce qui est nouveau depuis la 0.2.0 : VS Code, le serveur de langage dans d'autres éditeurs, mise à jour depuis la 0.2.0, limites connues |
| [Notes de version 0.2.0](../releases/v0.2.0_fr.md) | Ce qui est nouveau depuis la 0.1.0, mise à jour depuis la 0.1.0, limites connues |
| [Notes de version 0.1.0](../releases/v0.1.0_fr.md) | Ce que contient la première version, installation, versions prises en charge, limites connues |
| [Installation](installation.md) | Prérequis, compilation, installation, PATH de l'IDE, mise à jour, désinstallation |
| [Utilisation](usage.md) | Touches, la liste, ce qu'elle propose, survol, aide aux paramètres, espaces réservés, mode ensemble, favoris |
| [Réglages](settings.md) | Chaque option de la page Tools › Options › Third Party › Code Completion - dpcc, stockage, ce que dpcc modifie dans l'IDE |
| [Index et cache](index-cache.md) | Ce que contient l'index, où se trouve le cache, reconstruction, nettoyage |
| [Dépannage](troubleshooting.md) | Le plugin ne se charge pas, la liste manque, infobulles en double, journaux |
| [Serveur LSP](lsp-server.md) | dpcc.LspServer.exe : serveur de langage autonome sur stdio, mode Server, appel, stockage, ce qu’il fait |
| [Autres éditeurs](editors.md) | Modèles pour Neovim, Helix, Sublime Text, Emacs, Kate, Qt Creator, Notepad++ et les IDE JetBrains |

## Pour les développeurs

| Page | Contenu |
|---|---|
| [Architecture](architecture.md) | Paquets, couches, serveur dans le processus de l'IDE, déroulement d'une requête |
| [Développement](development.md) | Compilation dans l'IDE, tests, conventions, contribution |

## En bref : ce que dpcc prend en charge

| Fonction | Déclencheur | Fournie par |
|---|---|---|
| Complétion | Ctrl+Espace | dpcc |
| Aide aux paramètres | Ctrl+Maj+Espace | dpcc |
| Infobulle sur les identificateurs | La souris s'attarde sur un identificateur | dpcc |
| Liste qui s'ouvre d'elle-même après « . » | Saisie de « . » | dpcc dans les modes Plugin et Server (Delphi 13 comme fournisseur Code Insight, Delphi 12 avec un déclencheur propre à côté de DelphiLSP) ; sinon DelphiLSP (IDE), et dpcc est désactivé |
| Aller à la définition, marques d'erreur (Error Insight) | Ctrl+clic, Alt+↑ ; pendant la saisie | Delphi 13 : saut par dpcc, Error Insight absent ; Delphi 12 : les deux par DelphiLSP |

Le tableau vaut pour les modes Plugin et Server. dpcc traite les fichiers portant les extensions `.pas`, `.dpr`,
`.dpk` et `.inc`. Dans tous les autres fichiers, et dans le mode Off, c'est l'IDE qui reste responsable. Dans le mode
Server (par défaut après l'installation ; sans `dpcc.LspServer.exe`, Plugin s'applique), dpcc affiche les mêmes
fenêtres que dans Plugin ; le serveur de langage tourne alors comme processus séparé, `dpcc.LspServer.exe`, que dpcc
lance lui-même (voir [Serveur LSP](lsp-server.md#mode-server)).

## Licence

MIT, voir [LICENSE](../../LICENSE).
