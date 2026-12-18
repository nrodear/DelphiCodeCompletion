[Deutsch](README.md) | [English](README.en.md) | Français

# dpcc – Delphi Pascal Code Completion

Version 0.3.1 · [Notes de version](docs/releases/v0.3.1_fr.md) · [Release sur GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest)

dpcc est un plugin (paquet de conception) pour l'IDE Delphi. Il apporte sa propre complétion de code, qui construit
son propre index du projet, des chemins de recherche et de la bibliothèque : dans le processus de l'IDE ou, dans le
mode Server, dans un processus séparé (`dpcc.LspServer.exe`).

dpcc est un complément destiné aux utilisateurs de Delphi disposant d'une licence. Il ne remplace pas Delphi : le
compilateur, la RTL et la VCL proviennent de votre propre installation de Delphi sous licence (Delphi 12 ou 13, y
compris l'édition Community) ; dpcc n'en fournit aucun. dpcc n'est pas un produit d'Embarcadero ; Delphi et RAD Studio
sont des marques d'Embarcadero Technologies.

Documentation détaillée : [docs/fr/index.md](docs/fr/index.md).

## dpcc dans VS Code

Nouveau dans la 0.3.0 : le serveur de langage de dpcc fonctionne aussi dans VS Code. L'extension
« Code Completion - dpcc » est un fichier VSIX de la
[release GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest) et s'installe avec
« Extensions : Installer à partir d'un VSIX… » ; `dpcc.VSCode-<version>-win32-x64.vsix` apporte le serveur 64 bits.
Elle ne fonctionne que sous Windows et ne figure pas dans le Marketplace. Détails :
[Serveur LSP, VS Code](docs/fr/lsp-server.md#vs-code) et [Clients/vscode/README.md](Clients/vscode/README.md).
Pour d'autres éditeurs, il existe des modèles qui n'ont encore été essayés dans aucun d'eux :
[Configurer d'autres éditeurs](docs/fr/editors.md).

## Fonctions

- **Complétion avec Ctrl+Espace** : liste sobre des identificateurs correspondants (nature, nom, signature).
  Si un identificateur se trouve dans une unité qui ne figure pas encore dans la section `uses`, la liste affiche
  « + » et le nom de l'unité (par exemple « + System.SysUtils ») et ajoute l'unité lors de l'acceptation. Les
  entrées qui conviennent au type attendu viennent en tête, le mot-clé qui suit est présélectionné ; un second
  Ctrl+Espace en montre plus, y compris des chaînes comme `Customer.Address.City`.
- **Propositions selon l'endroit** : unités dans la section `uses`, méthodes à redéfinir, méthodes manquantes d'une
  interface, l'en-tête après `procedure TMaClasse.`, gestionnaires d'événements avec « New method … » (nouvelle
  méthode), valeurs en mode ensemble, champs dans les constantes record, directives de compilation, noms de fichiers
  après `{$I`/`{$R`, spécificateurs de `Format`, balises XMLDoc, ainsi que les modèles de code de l'IDE et les
  modèles postfixés.
- **Compléter l'instruction avec Alt+Entrée** : ferme les parenthèses, ajoute `then`/`do`/`of`, `begin … end` et le
  « ; » manquant, en une étape d'annulation.
- **Aide aux paramètres avec Ctrl+Maj+Espace** : signatures de la routine appelée, le paramètre courant est mis en
  évidence.
- **Survol** : infobulle sur un identificateur avec la déclaration, l'emplacement et le commentaire XMLDoc ; pendant
  le débogage, en plus la valeur de la variable.
- **Ctrl+clic** : dans Delphi 13 par dpcc (déclaration, implémentation, bibliothèque) ; dans Delphi 12, dpcc donne
  un coup de pouce quand l'IDE ne saute pas.
- **Connaissance des fiches dans les chaînes** : noms de champs dans `FieldByName('…')` et composants des fiches
  (DFM) du projet ; de même dans `FieldValues`, `Locate`, `Lookup`, `DataField := '…'`, `FindComponent` et vos
  propres routines utilitaires, avec le SQL du code source, les colonnes de fichiers de schéma pour `select *` et la
  propriété `As…` présélectionnée selon le type de champ ; sans connexion à une base de données.

Tous les détails : [Utilisation](docs/fr/usage.md). Ce qui est nouveau dernièrement :
[Notes de version 0.3.1](docs/releases/v0.3.1_fr.md) et [0.3.0](docs/releases/v0.3.0_fr.md), avant cela
[Notes de version 0.2.0](docs/releases/v0.2.0_fr.md). Ce que dpcc contient dans l'ensemble et où sont ses
limites : [Notes de version 0.1.0](docs/releases/v0.1.0_fr.md).

dpcc fonctionne, pour chaque version de Delphi, dans l'un de trois modes (**Tools › Options › Third Party › Code Completion - dpcc**).
Dans le mode Plugin, la liste après « . » et l'aide aux paramètres à « ( » et « , » viennent aussi de dpcc ; son
serveur de langage tourne dans l'IDE. Le mode Server (par défaut après l'installation ; sans `dpcc.LspServer.exe`,
Plugin s'applique) affiche les mêmes fenêtres, mais le serveur de langage tourne comme processus séparé,
`dpcc.LspServer.exe`, que dpcc lance lui-même : l'index se trouve hors de l'IDE, et un plantage du serveur
n'entraîne pas l'IDE. Dans le mode Off, Delphi travaille avec DelphiLSP sans dpcc. Dans Delphi 13, dpcc est le
fournisseur Code Insight en Plugin et en Server ; un passage depuis ou vers Off le bascule (avec OK immédiatement ou
après le redémarrage de Delphi), et Delphi 13 passe de Plugin à Server et inversement avec OK, immédiatement. Dans
Delphi 12, le fournisseur reste DelphiLSP, et tout changement de mode ne prend effet qu'après le redémarrage de
Delphi 12.
Détails : [Utilisation](docs/fr/usage.md#interaction-avec-delphilsp),
[Réglages](docs/fr/settings.md#mode-de-fonctionnement) et [Serveur LSP](docs/fr/lsp-server.md#mode-server).

## Prérequis

- Delphi 13 / RAD Studio 37.0 ou Delphi 12 / RAD Studio 23.0, chaque fois l'IDE 32 bits. L'IDE 64 bits de
  Delphi 13 et Delphi 11 et antérieurs ne sont pas pris en charge.
- Pour une compilation personnelle, il existe pour Delphi 12 un groupe de projets distinct sans tests
  (voir [Compiler pour Delphi 12](docs/fr/installation.md#compiler-pour-delphi-12)).

## Installation

Il y a trois façons ; les fichiers se trouvent dans la [release GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest) :

- **Setup** `dpccSetup-<version>.exe` : installe dpcc par utilisateur pour Delphi 12 et Delphi 13 et l'inscrit dans
  l'IDE.
- **Packages compilés** `dpcc.Packages-<version>.zip` : les BPL compilées à inscrire à la main, sans compiler
  soi-même.
- **Compilation personnelle** à partir du code source, voir ci-dessous.

`dpcc.LspServer-<version>.zip` ne contient que `dpcc.LspServer.exe` en 32 et 64 bits (pour le mode Server, aussi
comme serveur LSP autonome pour d'autres éditeurs). Détails : [Installation](docs/fr/installation.md#trois-façons).

Pour VS Code, il y a deux fichiers VSIX : `dpcc.VSCode-<version>-win32-x64.vsix` avec le serveur 64 bits, rien
à régler, et `dpcc.VSCode-<version>.vsix` sans serveur (chemin de `dpcc.LspServer.exe` dans
`dpcc.server.path`), voir [dpcc dans VS Code](#dpcc-dans-vs-code).

### Compiler et inscrire

Ouvrir le groupe de projets `dpcc_d13.groupproj` dans l'IDE et compiler tous les projets (Win32, Debug). La sortie
se trouve sous `Output\Win32\Debug` (les BPL dans `Bpl`, le programme de test et le serveur LSP autonome `dpcc.LspServer.exe` dans `Bin`, voir [Serveur LSP](docs/fr/lsp-server.md) ; l'EXE 64 bits est produite dans une étape à part sous `Output\Win64\Debug\Bin`). Pour Delphi 12, c'est
`dpcc_d12.groupproj`, avec la configuration D12 (jamais Debug) et la sortie sous `Output\Win32\D12`. Pour en savoir plus :
[Développement](docs/fr/development.md).

Ensuite, inscrire le plugin :

1. Dans l'IDE, ajouter via **Component › Install Packages…** le fichier
   `Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl`.
2. `dpcc.Plugin370.bpl` a besoin à l'exécution des trois BPL `dpcc.Cache370`, `dpcc.Server370`
   et `dpcc.IDE370`. Windows les recherche
   via le PATH. Le dossier `Output\Win32\Debug\Bpl` doit donc figurer dans le PATH de l'IDE.
3. Sous Delphi 12, les fichiers s'appellent `…290.bpl` (plugin `dpcc.Plugin290.bpl`), le dossier est
   `Output\Win32\D12\Bpl`.

#### Définir le PATH de l'IDE

L'entrée doit aller dans le remplacement de PATH de l'IDE (**Tools › Options › IDE › Environment Variables ›
User overrides**), pas dans le PATH de Windows. Exemple, si le dépôt se trouve sous `D:\src\DelphiCodeCompletion` :

```
D:\src\DelphiCodeCompletion\Output\Win32\Debug\Bpl;$(PATH)
```

Ou par script, depuis le dossier du dépôt et avec l'IDE fermée :

```powershell
powershell -NoProfile -File Tools\IdePath.ps1                 # afficher l'état
powershell -NoProfile -File Tools\IdePath.ps1 -Action Add     # ajouter le dossier des BPL
powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove  # retirer l'entrée
```

L'entrée prend effet au prochain démarrage de l'IDE. Toutes les étapes, la vérification et la désinstallation :
[Installation](docs/fr/installation.md).

Les options se trouvent sous **Tools › Options › Third Party › Code Completion - dpcc** : [Réglages](docs/fr/settings.md).
En cas de problème : [Dépannage](docs/fr/troubleshooting.md).

## Tests

```
Output\Win32\Debug\Bin\dpcc.Completion.Tests.exe --exclude:Benchmark --exitbehavior:Continue
```

Voir [Développement](docs/fr/development.md#tests). Les tests n'existent que pour Delphi 13.

## Licence

MIT, voir [LICENSE](LICENSE).
