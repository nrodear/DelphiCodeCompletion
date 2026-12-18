[Deutsch](../de/installation.md) | [English](../en/installation.md) | Français

# Installation

[Vue d'ensemble](index.md) › Installation

## Trois façons

On peut mettre dpcc en place de trois façons. Les fichiers se trouvent dans la
[release GitHub](https://github.com/nrodear/DelphiCodeCompletion/releases/latest).

| Façon | Fichier | Pour qui |
|---|---|---|
| Setup | `dpccSetup-<version>.exe` | pour qui veut seulement utiliser dpcc |
| Packages compilés | `dpcc.Packages-<version>.zip` | pour qui inscrit à la main sans compiler |
| Compilation personnelle | le code source (Source code de la release ou le dépôt) | pour qui travaille sur le code ou veut compiler soi-même |

`dpcc.LspServer-<version>.zip` ne contient que `dpcc.LspServer.exe` en 32 et 64 bits, pour le mode Server dans une
compilation personnelle ou comme serveur de langage autonome pour d'autres éditeurs, voir
[Serveur LSP](#serveur-lsp).

Pour VS Code, la release contient en outre l'extension « Code Completion - dpcc » sous forme de fichier VSIX :
`dpcc.VSCode-<version>-win32-x64.vsix` avec le serveur 64 bits, ou `dpcc.VSCode-<version>.vsix` sans serveur
(chemin dans `dpcc.server.path`). Elle s'installe dans VS Code avec
« Extensions : Installer à partir d'un VSIX… », voir [Serveur LSP, VS Code](lsp-server.md#vs-code).

### Setup

1. Fermer toutes les instances de Delphi. Le setup s'arrête si Delphi est en cours d'exécution.
2. Exécuter `dpccSetup-<version>.exe`. Il installe par utilisateur dans `%LOCALAPPDATA%\Programs\dpcc`, sans
   droits d'administrateur, et propose les versions de Delphi qu'il trouve.
3. Démarrer Delphi.

Le setup inscrit `dpcc.Plugin370.bpl` ou `dpcc.Plugin290.bpl` dans l'IDE, place son dossier de packages dans la
surcharge PATH de l'IDE et, si le composant est choisi, dépose `dpcc.LspServer.exe` à côté du plugin. Il n'est pas
signé ; Windows peut afficher un avertissement au lancement. On supprime dpcc par la liste des applications de
Windows ; choisir d'abord le mode « Off », comme décrit sous [Désinstallation](#désinstallation).

### Packages compilés

Le ZIP contient `d12\` et `d13\` avec quatre BPL chacun, `server\win32` et `server\win64` avec
`dpcc.LspServer.exe`, et `LIESMICH.txt` avec les étapes (en allemand et en anglais). En bref : copier le dossier de
votre version de Delphi à un emplacement fixe, inscrire ce dossier comme décrit sous
[Définir le PATH de l'IDE](#définir-le-path-de-lide), puis ajouter `dpcc.Plugin370.bpl` ou `dpcc.Plugin290.bpl`
comme décrit sous [Installer](#installer). Pour le mode Server, déposer une `dpcc.LspServer.exe` à côté du plugin.

### Compilation personnelle

Les sections à partir de [Prérequis](#prérequis) décrivent la compilation personnelle.

## Prérequis

- Delphi 13 / RAD Studio 37.0 ou Delphi 12 / RAD Studio 23.0. Pour une compilation personnelle sous Delphi 12, voir
  [Compiler pour Delphi 12](#compiler-pour-delphi-12).
- Plateforme Win32. L'IDE est un processus 32 bits, le plugin est donc un paquet Win32. L'IDE 64 bits de Delphi 13
  (`bin64\bds.exe`) n'est pas prise en charge.
- Le code source de dpcc. On compile dpcc soi-même et on l'inscrit à la main ; les BPL se compilent à partir du
  groupe de projets. Si vous ne voulez pas compiler vous-même, prenez le setup ou les packages compilés,
  voir [Trois façons](#trois-façons).

## Compilation

1. Ouvrir `dpcc_d13.groupproj` dans l'IDE.
2. Plateforme Win32, configuration Debug.
3. Compiler tous les projets du groupe. L'ordre découle des dépendances du groupe.

La sortie se trouve sous `Output\Win32\Debug` :

| Dossier | Contenu |
|---|---|
| `Bpl` | les quatre BPL avec le suffixe `370` (version de paquet de Delphi 13), dont le plugin `dpcc.Plugin370.bpl` |
| `Dcp` | les fichiers DCP des paquets |
| `Dcu` | les DCU, un sous-dossier par projet |
| `Bin` | le programme de test `dpcc.Completion.Tests.exe` et le serveur LSP `dpcc.LspServer.exe` (32 bits) |

L'EXE 64 bits du serveur LSP n'est pas produite par la compilation du groupe, voir [Serveur LSP](#serveur-lsp).

Le compilateur en ligne de commande (`dcc32`, MSBuild) est bloqué dans les éditions Community et Starter ; avec ces
éditions, compiler dans l'IDE. Pour en savoir plus, voir [Développement](development.md).

### Compiler pour Delphi 12

Pour Delphi 12 (RAD Studio 23.0), il existe le groupe `dpcc_d12.groupproj` avec les mêmes quatre paquets, sans le
programme de test : les tests ne s'exécutent que sous Delphi 13.

1. Ouvrir `dpcc_d12.groupproj` dans l'IDE de Delphi 12.
2. Plateforme Win32, configuration **D12** pour les quatre projets (**Project › Configuration Manager**).
3. Compiler tous les projets du groupe.

La configuration D12 hérite de tous les réglages de Debug et compile dans un dossier à part (`Output\Win32\D12`).
Ainsi, les fichiers des deux versions ne s'écrasent pas. Ne jamais compiler Delphi 12 avec la configuration
Debug : il écrirait sinon dans les dossiers de Delphi 13 (recompiler alors `dpcc_d13.groupproj` sous
Delphi 13). Pour en savoir plus, voir [Développement](development.md).

| | Delphi 13 | Delphi 12 |
|---|---|---|
| Groupe | `dpcc_d13.groupproj` | `dpcc_d12.groupproj` |
| Configuration | Debug | D12 |
| Sortie | `Output\Win32\Debug` | `Output\Win32\D12` |
| Plugin | `dpcc.Plugin370.bpl` | `dpcc.Plugin290.bpl` |
| Autres BPL | `dpcc.Cache370.bpl`, `dpcc.Server370.bpl`, `dpcc.IDE370.bpl` | `dpcc.Cache290.bpl`, `dpcc.Server290.bpl`, `dpcc.IDE290.bpl` |
| PATH de l'IDE | `…\Output\Win32\Debug\Bpl` | `…\Output\Win32\D12\Bpl` |
| Registre de l'IDE | `HKCU\Software\Embarcadero\BDS\37.0` | `HKCU\Software\Embarcadero\BDS\23.0` |
| `Tools\IdePath.ps1` | sans `-BdsVersion` | `-BdsVersion 23.0` |
| Tests | oui | non |

Installer et définir le PATH comme ci-dessous, seulement avec les noms et dossiers de la colonne Delphi 12 : dans
l'IDE de Delphi 12, ajouter `Output\Win32\D12\Bpl\dpcc.Plugin290.bpl` (l'IDE l'inscrit sous
`HKCU\Software\Embarcadero\BDS\23.0\Known Packages`) et placer `…\Output\Win32\D12\Bpl` dans le PATH de
l'IDE de Delphi 12.

## Installer

1. Dans l'IDE, ouvrir **Component › Install Packages…**.
2. Choisir **Add…** et ouvrir `Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl`.
3. L'IDE affiche le paquet avec la description « Code Completion - dpcc ».

Seul `dpcc.Plugin370.bpl` est installé. Il a besoin à l'exécution de trois autres BPL (sous Delphi 12 avec le
suffixe `290` au lieu de `370`) :

| BPL | Rôle |
|---|---|
| `dpcc.Cache370.bpl` | utilitaires de texte, analyseur, index, cache, parties LSP et parties spécifiques à Windows, sans VCL |
| `dpcc.Server370.bpl` | le serveur de complétion, s'exécute dans le processus de l'IDE |
| `dpcc.IDE370.bpl` | logique et interface VCL du plugin, sans ToolsAPI |

L'IDE charge ces BPL en même temps. Mais Windows ne les cherche pas dans le dossier de la BPL du plugin ; il les
cherche via le PATH. Le dossier `Output\Win32\Debug\Bpl` doit donc figurer dans le PATH de l'IDE.

Les versions antérieures s'appelaient `dpcc.IDE.Base370.bpl` ou `dpcc.IDE.Base290.bpl`. Si une telle entrée est
encore installée, la retirer sous **Component › Install Packages…** avant d'ajouter `dpcc.Plugin370.bpl` : les deux
ensemble feraient échouer le démarrage de l'IDE.

## Définir le PATH de l'IDE

L'entrée doit aller dans le remplacement de PATH de l'IDE, pas dans le PATH de Windows. L'IDE enregistre ce
remplacement dans le registre sous `HKCU\Software\Embarcadero\BDS\37.0\Environment Variables`, valeur `PATH`.

Exemple, si le dépôt se trouve sous `D:\src\DelphiCodeCompletion` :

```
D:\src\DelphiCodeCompletion\Output\Win32\Debug\Bpl;$(PATH)
```

### À la main dans l'IDE

1. Ouvrir **Tools › Options › IDE › Environment Variables**.
2. Sous **User overrides**, cliquer sur **New…** ou modifier une entrée `PATH` existante.
3. Variable `PATH`. Valeur : le dossier des BPL en tête, puis `;$(PATH)`. Une valeur existante est conservée ; le
   dossier des BPL est seulement placé devant.
4. Fermer avec OK et redémarrer l'IDE.

### Par script

`Tools\IdePath.ps1` vérifie et définit la même entrée. L'appeler depuis le dossier du dépôt. Fermer l'IDE
auparavant ; les modifications ne prennent effet qu'au prochain démarrage de l'IDE.

```powershell
powershell -NoProfile -File Tools\IdePath.ps1                 # afficher l'état
powershell -NoProfile -File Tools\IdePath.ps1 -Action Add     # ajouter le dossier des BPL
powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove  # retirer l'entrée
```

| Action | Effet |
|---|---|
| `Status` (par défaut) | Affiche la valeur de PATH, le dossier des BPL, chaque BPL attendue avec sa date, les paquets dpcc installés (Known Packages) et les instances de l'IDE en cours d'exécution. Ne modifie rien. |
| `Check` | Comme `Status`, mais seulement la ligne de résultat. Pour les scripts. |
| `Add` | Ajoute le dossier des BPL : avant `$(PATH)` si la valeur contient `$(PATH)`, sinon à la fin ; sans valeur, sous la forme `<dossier>;$(PATH)`. Sauvegarde la valeur précédente sous `HKCU\Software\dpcc\IdePlugin`, valeur `PathOverrideBackup`. |
| `Remove` | Retire le dossier des BPL de la valeur de PATH. Les autres parties de la valeur restent. La sauvegarde n'est pas restaurée. |

| Paramètre | Valeur par défaut | Signification |
|---|---|---|
| `-Action` | `Status` | `Status`, `Check`, `Add` ou `Remove` |
| `-BdsVersion` | `37.0` | version de l'IDE dans le registre ; `23.0` pour Delphi 12 |
| `-BplDir` | `Output\Win32\Debug\Bpl` dans le dépôt, avec `-BdsVersion 23.0` `Output\Win32\D12\Bpl` | autre dossier des BPL |

Code de sortie de `Status` et `Check` :

| Code | Signification |
|---|---|
| 0 | entrée présente, toutes les BPL sont là |
| 1 | entrée manquante ; solution : `-Action Add` |
| 2 | dossier des BPL ou BPL manquants ; compiler d'abord le groupe |

## Serveur LSP

`dpcc.LspServer.exe` n'est nécessaire que pour le mode Server : le plugin y lance lui-même l'EXE comme processus
séparé (voir [Serveur LSP](lsp-server.md)). Si elle manque, c'est le serveur de langage intégré qui travaille. Le setup
et le ZIP des packages compilés apportent l'EXE ; `dpcc.LspServer-<version>.zip` de la release GitHub la contient
seule. Dans une compilation personnelle, elle se compile ainsi :

- **32 bits** : l'EXE 32 bits est produite par la compilation du groupe `dpcc_d13.groupproj` (projet
  `Application\dpcc.LspServer.dproj`, Win32, Debug, sortie `Output\Win32\Debug\Bin`).
- **64 bits** : l'EXE 64 bits se compile dans une étape à part dans Delphi 13 : ouvrir `Application\dpcc.LspServer.dproj`, plateforme cible **Windows 64-bit**,
  configuration Debug, **Make**. La sortie se trouve sous `Output\Win64\Debug\Bin`. Sous Windows 64 bits, le plugin dans
  l'IDE 32 bits peut aussi lancer l'EXE 64 bits.

Le plugin trouve l'EXE de lui-même dans les deux dossiers de sortie. Si elle se trouve ailleurs, la placer à côté du
plugin (dans le dossier de `dpcc.Plugin290.bpl` ou `dpcc.Plugin370.bpl`).

Où le plugin cherche l'EXE est décrit sous [Serveur LSP](lsp-server.md#où-dpcc-cherche-lexe). La page dpcc montre
si elle est trouvée : sans EXE, « Server » est grisé. Installer le plugin et l'EXE depuis la même compilation ; si
la version de l'EXE diffère, une ligne de l'onglet **dpcc** et de `dpcc.log` nomme les deux versions, et le serveur
travaille quand même.

## Vérifier que dpcc est chargé

- L'écran de démarrage et la boîte À propos de l'IDE mentionnent « dpcc 0.3.1 » (texte seul, sans image).
- Sous **Tools › Options › Third Party** figure le nœud **Code Completion - dpcc**.
- Le journal `%LOCALAPPDATA%\dpcc\Logs\dpcc.log` contient la ligne « dpcc angemeldet (Code Completion) » (dpcc
  enregistré).
- Dans les modes Plugin et Server, Ctrl+Espace ouvre la liste de dpcc dans un fichier `.pas`. Elle affiche sur chaque
  ligne la nature en toutes lettres, le nom en gras et la signature.
- L'onglet **dpcc** de la fenêtre Messages et la page dpcc nomment qui répond, par exemple « Server selected;
  dpcc.LspServer.exe (PID 1234, started by dpcc) answers. » (Server choisi ; c'est dpcc.LspServer.exe (PID 1234,
  démarré par dpcc) qui répond). Dans le mode Server, `dpcc.LspServer.exe` apparaît en outre dans le Gestionnaire des
  tâches comme processus enfant sous `bds.exe`.

## Au premier démarrage

- Dans les modes Plugin et Server, dpcc démarre le serveur de langage dès qu'un fichier source est affiché dans
  l'éditeur, en arrière-plan et sans que l'IDE attende : en Server le processus séparé `dpcc.LspServer.exe`, en
  Plugin le serveur intégré. Le serveur construit ensuite l'index. La première construction peut prendre quelques
  minutes sur les grosses installations, car elle lit aussi la bibliothèque. Ensuite, l'essentiel vient du cache.
  Voir [Index et cache](index-cache.md).
- Après l'installation, le mode Server s'applique ; si dpcc ne trouve pas `dpcc.LspServer.exe` (voir [Serveur
  LSP](#serveur-lsp)), Plugin s'applique. Pour l'IDE, les deux sont identiques : s'il n'existe encore aucune valeur
  enregistrée pour la version de Delphi (pas même l'ancien interrupteur principal), dpcc bascule dans Delphi 13 le
  fournisseur sur dpcc et règle les options de l'IDE dont il a besoin (Help Insight, infobulles, délai). Cela prend
  effet après le redémarrage de Delphi ; la fenêtre Messages le signale. D'ici là, la liste après « . » vient encore
  de DelphiLSP. Dans Delphi 12, le fournisseur reste DelphiLSP : les fenêtres de dpcc apparaissent aussitôt à côté,
  les options (là aussi « Auto invoke » et « Code parameters » désactivés) s'appliquent après le redémarrage.
- Si l'ancien mode Server était enregistré (redirection du lancement de `DelphiLSP.exe`), dpcc met une fois, au
  premier démarrage, les options de l'IDE dans l'état du mode Plugin (voir
  [Serveur LSP](lsp-server.md#ce-qui-a-changé)).
- Un mode enregistré (y compris l'ancien interrupteur principal) continue de s'appliquer ; une mise à jour ne le
  change pas.
- Un autre mode se choisit sous **Tools › Options › Third Party › Code Completion - dpcc** : « Off » (Delphi sans dpcc), « Plugin »
  (propre liste, infobulle et aide aux paramètres de dpcc ; dans Delphi 13, dpcc est pour cela le fournisseur Code
  Insight, dans Delphi 12 il travaille à côté de DelphiLSP) ou « Server » (les mêmes fenêtres que Plugin, le serveur
  de langage tourne comme processus séparé, `dpcc.LspServer.exe`). Voir
  [Réglages](settings.md#mode-de-fonctionnement) et
  [Ce que dpcc modifie dans l'IDE](settings.md#ce-que-dpcc-modifie-dans-lide).

## Mise à jour

1. Récupérer la nouvelle version.
2. Recompiler le groupe (voir plus haut).
3. Redémarrer l'IDE.

Si l'on compile le groupe dans l'IDE où dpcc est installé, l'IDE décharge le plugin pendant la compilation. dpcc se
désenregistre pour cela étape par étape. Redémarrer l'IDE ensuite est la méthode sûre.

Aujourd'hui, chaque version produit exactement quatre BPL : `dpcc.Cache`, `dpcc.Server`, `dpcc.IDE` et
`dpcc.Plugin`, chacune avec le suffixe `370` ou `290`. Une recompilation ne supprime pas les anciennes BPL ; ce que
des versions antérieures ont laissé dans le dossier des BPL, le plugin ne le charge plus, on peut le supprimer :

- les sept paquets d'exécution sans suffixe d'avant `{$LIBSUFFIX AUTO}` (`dpcc.Text.bpl` … `dpcc.UI.bpl`) ;
- les six paquets d'exécution d'avant la fusion en quatre paquets (`dpcc.Text370.bpl`, `dpcc.WinBase370.bpl`,
  `dpcc.Common370.bpl`, `dpcc.Windows370.bpl`, `dpcc.Core370.bpl`, `dpcc.UI370.bpl` ou `…290.bpl`).

## Désinstallation

1. Pour que dpcc rende le fournisseur et les réglages de l'IDE : sous **Tools › Options › Third Party › Code Completion - dpcc**,
   choisir le mode « Off », fermer avec **OK** et redémarrer Delphi une fois. dpcc rétablit alors le fournisseur
   (par défaut DelphiLSP ; dans Delphi 12, c'est déjà le cas) et annule ses réglages. Cela vaut pour chaque version de
   Delphi.
2. Ouvrir **Component › Install Packages…**, choisir « Code Completion - dpcc » puis **Remove**.
3. Fermer l'IDE.
4. Retirer l'entrée du PATH : `powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove` ou à la main sous
   **Tools › Options › IDE › Environment Variables**.

Ce qui reste ensuite et peut être supprimé à la main :

| Emplacement | Contenu |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | réglages (y compris `OperatingMode <version>` et un ancien `Enabled`), marqueurs pour les réglages de l'IDE, `PathOverrideBackup` |
| `%APPDATA%\dpcc` | `settings.json`, `usage.json` (historique), `favorites.json` (favoris), issu de versions antérieures `settings-history.json` |
| `%LOCALAPPDATA%\dpcc` | `Logs` (journal), `Index` (caches d'index) |
| `%LOCALAPPDATA%\dpcc.LspServer` | caches et journal de `dpcc.LspServer.exe`, si le mode Server a été utilisé (voir [Serveur LSP](lsp-server.md#stockage)) |
| dossier des BPL | `dpcc.IDE.Expert370.log`, si le journal de diagnostic était activé |

Si l'on a sauté l'étape 1, dpcc peut rester inscrit comme fournisseur (Delphi 13), et Help Insight, les infobulles
et l'infobulle de valeur de l'IDE peuvent rester désactivés, dans Delphi 12 aussi « Auto invoke » et « Code
parameters ». Il faut alors choisir DelphiLSP dans les options Code Insight de l'IDE et réactiver ces réglages. Les
emplacements dans le registre figurent sous
[Réglages](settings.md#ce-que-dpcc-modifie-dans-lide).
