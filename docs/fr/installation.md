[Deutsch](../de/installation.md) | [English](../en/installation.md) | Français

# Installation

[Vue d'ensemble](index.md) › Installation

## Prérequis

- Delphi 13 / RAD Studio 37.0 ou Delphi 12 / RAD Studio 23.0. Pour une compilation personnelle sous Delphi 12, voir
  [Compiler pour Delphi 12](#compiler-pour-delphi-12).
- Plateforme Win32. L'IDE est un processus 32 bits, le plugin est donc un paquet Win32. L'IDE 64 bits de Delphi 13
  (`bin64\bds.exe`) n'est pas prise en charge.
- Le plus simple est le programme d'installation prêt à l'emploi de la release GitHub, voir
  [Installer avec le programme d'installation](#installer-avec-le-programme-dinstallation). Aucune compilation n'est
  alors nécessaire, et les sections jusque-là ne s'appliquent pas.
- Pour une compilation personnelle : le code source de dpcc. Les BPL se compilent à partir du groupe de projets ; on
  peut aussi en tirer un programme d'installation, voir
  [Créer soi-même le programme d'installation](#créer-soi-même-le-programme-dinstallation).

## Compilation

1. Ouvrir `dpcc_d13.groupproj` dans l'IDE.
2. Plateforme Win32, configuration Debug.
3. Compiler tous les projets du groupe. L'ordre découle des dépendances du groupe.

La sortie se trouve sous `Output\Win32\Debug` :

| Dossier | Contenu |
|---|---|
| `Bpl` | les huit BPL avec le suffixe `370` (version de paquet de Delphi 13), dont le plugin `dpcc.Plugin370.bpl` |
| `Dcp` | les fichiers DCP des paquets |
| `Dcu` | les DCU, un sous-dossier par projet |
| `Bin` | le programme de test `dpcc.Completion.Tests.exe` et le serveur LSP `dpcc.LspServer.exe` (32 bits) |

L'EXE 64 bits du serveur LSP n'est pas produite par la compilation du groupe, voir [Serveur LSP](#serveur-lsp).

Le compilateur en ligne de commande (`dcc32`, MSBuild) est bloqué dans les éditions Community et Starter ; avec ces
éditions, compiler dans l'IDE. Pour en savoir plus, voir [Développement](development.md).

### Compiler pour Delphi 12

Pour Delphi 12 (RAD Studio 23.0), il existe le groupe `dpcc_d12.groupproj` avec les mêmes huit paquets, sans le
programme de test : les tests ne s'exécutent que sous Delphi 13.

1. Ouvrir `dpcc_d12.groupproj` dans l'IDE de Delphi 12.
2. Plateforme Win32, configuration **D12** pour les huit projets (**Project › Configuration Manager**).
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
| Autres BPL | `dpcc.Text370.bpl` … `dpcc.UI370.bpl` | `dpcc.Text290.bpl` … `dpcc.UI290.bpl` |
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
3. L'IDE affiche le paquet avec la description « dpcc - Delphi Pascal Code Completion ».

Seul `dpcc.Plugin370.bpl` est installé. Il a besoin à l'exécution de sept autres BPL (sous Delphi 12 avec le
suffixe `290` au lieu de `370`) :

| BPL | Rôle |
|---|---|
| `dpcc.Text370.bpl` | utilitaires de texte, RTL uniquement |
| `dpcc.WinBase370.bpl` | RTL et API Windows |
| `dpcc.Common370.bpl` | analyseur, index, parties LSP, sans Windows ni VCL |
| `dpcc.Windows370.bpl` | parties spécifiques à Windows, sans VCL |
| `dpcc.Server370.bpl` | le serveur de complétion, s'exécute dans le processus de l'IDE |
| `dpcc.Core370.bpl` | logique du plugin, sans VCL ni ToolsAPI |
| `dpcc.UI370.bpl` | interface VCL du plugin |

L'IDE charge ces BPL en même temps. Mais Windows ne les cherche pas dans le dossier de la BPL du plugin ; il les
cherche via le PATH. Le dossier `Output\Win32\Debug\Bpl` doit donc figurer dans le PATH de l'IDE.

Les versions antérieures s'appelaient `dpcc.IDE.Base370.bpl` ou `dpcc.IDE.Base290.bpl`. Si une telle entrée est
encore installée, la retirer sous **Component › Install Packages…** avant d'ajouter `dpcc.Plugin370.bpl` : les deux
ensemble feraient échouer le démarrage de l'IDE. Le setup retire lui-même l'ancienne entrée.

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

## Installer avec le programme d'installation

Au lieu de compiler dpcc et d'ajouter le paquet et l'entrée PATH à la main, on prend le programme d'installation
(Inno Setup). Il installe dpcc pour l'utilisateur courant, sans droits d'administrateur, au choix dans Delphi 12 et
Delphi 13 (chaque fois l'IDE 32 bits).

1. Télécharger `dpccSetup-<version>.exe` depuis la dernière release GitHub :
   <https://github.com/nrodear/DelphiCodeCompletion/releases/latest> (pour 0.1.0, `dpccSetup-0.1.0.0.exe`). Pour
   créer soi-même le programme d'installation, voir
   [Créer soi-même le programme d'installation](#créer-soi-même-le-programme-dinstallation).
2. Fermer toutes les instances de Delphi et lancer `dpccSetup-<version>.exe`. Seules les versions de Delphi trouvées
   sont proposées, ainsi que le composant « LSP server dpcc.LspServer.exe (for the mode “Server”, 32 and 64 bit) »
   (serveur LSP pour le mode Server, 32 et 64 bits). Il est présélectionné et peut être désélectionné.

Pour chaque version, le programme copie les huit BPL dans `%LOCALAPPDATA%\Programs\dpcc\bpl\d12` ou `…\bpl\d13`,
inscrit `dpcc.Plugin290.bpl` ou `dpcc.Plugin370.bpl` sous `Known Packages` de l'IDE et place son dossier des BPL
en tête du PATH de l'IDE. Avec le composant serveur LSP, il dépose `dpcc.LspServer.exe` dans
`%LOCALAPPDATA%\Programs\dpcc\server\win32` et, seulement sous Windows 64 bits, dans `…\server\win64`. Qui
désélectionne le composant lors d'une nouvelle installation se débarrasse des EXE. Une inscription d'une compilation personnelle (par exemple depuis `Output\Win32\Debug\Bpl`)
est remplacée après un avertissement : les deux ensemble feraient échouer le démarrage de l'IDE. Si Delphi est en
cours d'exécution, le programme s'arrête.

Après l'installation, le mode Server s'applique (Plugin sans le composant LSP server), séparément pour chaque
version de Delphi ; le programme d'installation ne choisit aucun mode, dpcc le règle au premier démarrage. Voir
[Au premier démarrage](#au-premier-démarrage).

Pour désinstaller, passer par **Applications** de Windows ou l'entrée du menu Démarrer
**Delphi Pascal Code Completion › Uninstall dpcc**. Auparavant, choisir le mode « Off » comme sous
[Désinstallation](#désinstallation), étape 1 ; si dpcc est encore le fournisseur Code Insight, le programme de
désinstallation demande confirmation. Il retire l'inscription, son segment de PATH et les fichiers, y compris
`dpcc.LspServer.exe` ; réglages, données et cache restent. Détails (en allemand) :
[installer/README_Installer.md](../../installer/README_Installer.md).

### Créer soi-même le programme d'installation

Le programme d'installation peut être créé à partir des BPL compilées (Inno Setup 6) :

1. Compiler les deux groupes : `dpcc_d13.groupproj` (configuration Debug) et `dpcc_d12.groupproj` (configuration
   D12), voir plus haut, ainsi que l'EXE 64 bits du serveur LSP (voir [Serveur LSP](#serveur-lsp)).
2. Créer le programme d'installation, depuis le dossier du dépôt :

   ```powershell
   powershell -NoProfile -File Tools\Build-Setup.ps1 -DryRun   # vérifier seulement, ne crée rien
   powershell -NoProfile -File Tools\Build-Setup.ps1           # installer\Output\dpccSetup-<version>.exe
   ```

   À côté du programme d'installation est créé `installer\Output\dpcc.LspServer-<version>.zip` (voir
   [Serveur LSP](#serveur-lsp)).
3. Lancer le programme d'installation comme ci-dessus.

## Serveur LSP

`dpcc.LspServer.exe` n'est nécessaire que pour le mode Server : le plugin y lance lui-même l'EXE comme processus
séparé (voir [Serveur LSP](lsp-server.md)). Si elle manque, c'est le serveur de langage intégré qui travaille. Il y a
trois façons d'obtenir l'EXE :

- **Programme d'installation** : composant « LSP server » (par défaut), voir plus haut.
- **ZIP** : `dpcc.LspServer-<version>.zip` (dans la release GitHub, à côté du programme d'installation) contient `win32\dpcc.LspServer.exe`, `win64\dpcc.LspServer.exe` et
  `LIESMICH.txt`. Placer l'une des deux EXE à côté du plugin (dans le dossier de `dpcc.Plugin290.bpl` ou
  `dpcc.Plugin370.bpl`) ou extraire les dossiers `win64` et `win32` dans `%LOCALAPPDATA%\Programs\dpcc\server`
  (organisation du programme d'installation). Sous Windows 64 bits, prendre l'EXE 64 bits ; le plugin la lance dans
  l'IDE 32 bits.
- **Compilation propre** : l'EXE 32 bits est produite par la compilation du groupe `dpcc_d13.groupproj` (projet
  `Application\dpcc.LspServer.dproj`, Win32, Debug, sortie `Output\Win32\Debug\Bin`). L'EXE 64 bits se compile dans
  une étape à part dans Delphi 13 : ouvrir `Application\dpcc.LspServer.dproj`, plateforme cible **Windows 64-bit**,
  configuration Debug, **Make**. La sortie se trouve sous `Output\Win64\Debug\Bin`. Le plugin l'y trouve de
  lui-même.

Où le plugin cherche l'EXE est décrit sous [Serveur LSP](lsp-server.md#où-dpcc-cherche-lexe). La page dpcc montre
si elle est trouvée : sans EXE, « Server » est grisé. Installer le plugin et l'EXE depuis la même compilation ; si
la version de l'EXE diffère, une ligne de l'onglet **dpcc** et de `dpcc.log` nomme les deux versions, et le serveur
travaille quand même.

## Vérifier que dpcc est chargé

- L'écran de démarrage et la boîte À propos de l'IDE mentionnent « dpcc 0.1.0 » (texte seul, sans image).
- Sous **Tools › Options › Third Party** figure le nœud **dpcc**.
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
- Après l'installation, le mode Server s'applique, et Plugin sans `dpcc.LspServer.exe` (composant « LSP server »
  désélectionné). Pour l'IDE, les deux sont identiques : s'il n'existe encore aucune valeur enregistrée pour la
  version de Delphi (pas même l'ancien interrupteur principal), dpcc bascule dans Delphi 13 le fournisseur sur dpcc
  et règle les options de l'IDE dont il a besoin (Help Insight, infobulles, délai). Cela prend effet après le
  redémarrage de Delphi ; la fenêtre Messages le signale. D'ici là, la liste après « . » vient encore de DelphiLSP.
  Dans Delphi 12, le fournisseur reste DelphiLSP : les fenêtres de dpcc apparaissent aussitôt à côté, les options
  (là aussi « Auto invoke » et « Code parameters » désactivés) s'appliquent après le redémarrage.
- Si l'ancien mode Server était enregistré (redirection du lancement de `DelphiLSP.exe`), dpcc met une fois, au
  premier démarrage, les options de l'IDE dans l'état du mode Plugin (voir
  [Serveur LSP](lsp-server.md#ce-qui-a-changé)).
- Un mode enregistré (y compris l'ancien interrupteur principal) continue de s'appliquer ; une mise à jour ne le
  change pas.
- Un autre mode se choisit sous **Tools › Options › Third Party › dpcc** : « Off » (Delphi sans dpcc), « Plugin »
  (propre liste, infobulle et aide aux paramètres de dpcc ; dans Delphi 13, dpcc est pour cela le fournisseur Code
  Insight, dans Delphi 12 il travaille à côté de DelphiLSP) ou « Server » (les mêmes fenêtres que Plugin, le serveur
  de langage tourne comme processus séparé, `dpcc.LspServer.exe`). Voir
  [Réglages](settings.md#mode-de-fonctionnement) et
  [Ce que dpcc modifie dans l'IDE](settings.md#ce-que-dpcc-modifie-dans-lide).

## Mise à jour

Installé avec le programme d'installation : fermer toutes les instances de Delphi et lancer le programme
d'installation de la nouvelle version ; il s'installe par-dessus l'installation existante.

Compilé soi-même :

1. Récupérer la nouvelle version.
2. Recompiler le groupe (voir plus haut).
3. Redémarrer l'IDE.

Si l'on compile le groupe dans l'IDE où dpcc est installé, l'IDE décharge le plugin pendant la compilation. dpcc se
désenregistre pour cela étape par étape. Redémarrer l'IDE ensuite est la méthode sûre.

Les versions plus anciennes compilaient les sept paquets d'exécution sans suffixe (`dpcc.Text.bpl` … `dpcc.UI.bpl`).
Après la première recompilation, ces fichiers restent dans le dossier des BPL ; le plugin ne les charge plus, on peut
les supprimer.

## Désinstallation

1. Pour que dpcc rende le fournisseur et les réglages de l'IDE : sous **Tools › Options › Third Party › dpcc**,
   choisir le mode « Off », fermer avec **OK** et redémarrer Delphi une fois. dpcc rétablit alors le fournisseur
   (par défaut DelphiLSP ; dans Delphi 12, c'est déjà le cas) et annule ses réglages. Cela vaut pour chaque version de
   Delphi.
2. Ouvrir **Component › Install Packages…**, choisir « dpcc - Delphi Pascal Code Completion » puis **Remove**.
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
