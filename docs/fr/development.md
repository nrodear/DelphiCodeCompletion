[Deutsch](../de/development.md) | [English](../en/development.md) | Français

# Développement

[Vue d'ensemble](index.md) › Développement

## Prérequis

- Delphi 13 / RAD Studio 37.0, plateforme Win32.
- Pour Delphi 12 / RAD Studio 23.0, seulement les paquets (`dpcc_d12.groupproj`), sans tests : Delphi 12 ne fournit
  pas DUnitX pour Win32.
- DUnitX pour les tests ; il fait partie de RAD Studio.

## Compilation

`dpcc_d13.groupproj` contient six projets :

1. `Packages\dpcc.Cache\dpcc.Cache.dproj`
2. `Packages\dpcc.Server\dpcc.Server.dproj`
3. `Packages\dpcc.IDE\dpcc.IDE.dproj`
4. `Packages\dpcc.Plugin\dpcc.Plugin.dproj`
5. `Tests\dpcc.Completion.Tests.dproj`
6. `Application\dpcc.LspServer.dproj` (le serveur LSP `dpcc.LspServer.exe`, voir [Serveur LSP](lsp-server.md))

Ouvrir le groupe dans l'IDE, choisir Win32 et Debug, et compiler tous les projets. Les dépendances du groupe fixent
l'ordre.

| Sortie | Dossier |
|---|---|
| BPL | `Output\Win32\Debug\Bpl` |
| DCP | `Output\Win32\Debug\Dcp` |
| DCU | `Output\Win32\Debug\Dcu\<projet>` |
| Programme de test, `dpcc.LspServer.exe` (32 bits) | `Output\Win32\Debug\Bin` |
| `dpcc.LspServer.exe` (64 bits, étape à part, voir plus bas) | `Output\Win64\Debug\Bin` |

`dpcc.LspServer.exe` et les quatre BPL portent des informations de version sous Win32 et Win64 (Propriétés › Détails) :
version du fichier et du produit 0.3.1.0, nom du produit « dpcc - Delphi Pascal Code Completion ». Le numéro se trouve
dans les `.dproj` (VerInfo) et doit correspondre à `cVersion` dans `dpcc.Text.Product.Version.pas`.

**Serveur LSP en 64 bits :** l'EXE Win64 n'est pas produite par la compilation du groupe. Étape à part dans
Delphi 13 : ouvrir `Application\dpcc.LspServer.dproj`, plateforme cible **Windows 64-bit**, configuration Debug,
**Make**. La sortie se trouve sous `Output\Win64\Debug\Bin`. Le plugin de `Output\Win32\<configuration>\Bpl` y
trouve l'EXE de lui-même (ordre des emplacements : [Serveur LSP](lsp-server.md#où-dpcc-cherche-lexe)). Avant
`Tools\Build-Setup.ps1`, il faut donc trois compilations : `dpcc_d13.groupproj` (Debug), `dpcc_d12.groupproj`
(D12) et l'EXE Win64.

Les quatre paquets portent la version de paquet comme suffixe (`{$LIBSUFFIX AUTO}`, dans le `.dproj` `DllSuffix` =
`$(Auto)`) : `dpcc.Cache370.bpl` … sous Delphi 13, `dpcc.Cache290.bpl` … sous Delphi 12. Les noms dans `requires`
et les `.dcp` restent sans suffixe.

**Delphi 12 :** `dpcc_d12.groupproj` contient les projets 1 à 4 avec les mêmes dépendances, sans le programme de
test ni le serveur LSP (l'EXE du groupe pour Delphi 13 sert les deux versions). Outre Debug (`Cfg_1`) et Release (`Cfg_2`), chaque `.dproj` des paquets a la configuration de compilation
`D12` (`Cfg_3`). Elle hérite de tous les réglages de Debug et ne définit aucune valeur propre. Comme tous les
chemins de sortie et de recherche contiennent `$(Platform)\$(Config)`, elle compile vers `Output\Win32\D12\…`
sans chemins propres. Delphi 12 compile avec la configuration D12, Delphi 13 avec Debug.

Une configuration propre est nécessaire, car l'IDE construit la ligne de commande du compilateur à partir de son
propre modèle d'options. Elle ne connaît que les groupes des configurations de compilation (`Base`, `Cfg_n` et les
variantes de plateforme comme `Base_Win32`) ; un groupe supplémentaire avec sa propre condition (par exemple
`Exists(…)`) est ignoré.

| Sortie sous Delphi 12 | Dossier |
|---|---|
| BPL | `Output\Win32\D12\Bpl` |
| DCP | `Output\Win32\D12\Dcp` |
| DCU | `Output\Win32\D12\Dcu\<projet>` |

**Ne jamais compiler Delphi 12 avec la configuration Debug.** Sinon, il écrit les BPL, DCP et DCU dans les
dossiers de Delphi 13 (`Output\Win32\Debug\…`) ; il faut alors recompiler le groupe `dpcc_d13.groupproj` sous
Delphi 13. Dans l'IDE de Delphi 12, activer la configuration D12 pour les quatre projets (**Project › Configuration
Manager**, ou par projet dans le gestionnaire de projets sous **Build Configurations**). Les outils qui pilotent
l'IDE transmettent la configuration lors de la compilation (par exemple `-Config D12 -Platform Win32`). L'IDE
enregistre la configuration active dans le `.dproj` (`<Config Condition="'$(Config)'==''">`). Réactiver Debug
avant d'enregistrer, sinon Delphi 13 compile lui aussi la configuration D12.

Dans l'IDE de Delphi 12, `…\Output\Win32\D12\Bpl` doit figurer dans le PATH
(`Tools\IdePath.ps1 -BdsVersion 23.0`), et c'est `dpcc.Plugin290.bpl` qui est installé ; voir
[Installation](installation.md#compiler-pour-delphi-12).

**Ligne de commande :** le compilateur en ligne de commande (`dcc32`, MSBuild) est bloqué dans les éditions Community
et Starter de Delphi. Avec ces éditions, compiler le groupe dans l'IDE.

Si dpcc est installé dans la même IDE, l'IDE décharge le plugin pendant la compilation. Après la compilation,
redémarrer l'IDE.

Les sorties de compilation n'ont pas leur place dans le dépôt (`.gitignore` : `Output/`, `*.dcu`, `*.bpl`, `*.exe`
…).

### Setup et ZIP pour la release

`Tools\Build-Setup.ps1` construit à partir des fichiers compilés les trois fichiers de la release GitHub : le setup
`installer\Output\dpccSetup-<x.y.z>.0.exe`, le ZIP des packages compilés `dpcc.Packages-<x.y.z>.zip` (`d12\`, `d13\`,
`server\win32`, `server\win64`, `LIESMICH.txt` issu de `installer\Packages-LIESMICH.txt`) et
`installer\Output\dpcc.LspServer-<x.y.z>.zip` avec `win32\dpcc.LspServer.exe`, `win64\dpcc.LspServer.exe` et
`LIESMICH.txt` (source `installer\LspServer-LIESMICH.txt`). Il vérifie au préalable les BPL des deux versions et les
deux EXE : `Output\Win32\Debug\Bin` avec PE-Machine `014C`, `Output\Win64\Debug\Bin` avec `8664`, chacune pas plus
ancienne que ses sources. D'autres dossiers via `-LspServerDirWin32` et `-LspServerDirWin64`. Le script a besoin
d'Inno Setup 6 (`ISCC.exe`) pour le setup ; les instructions de construction se trouvent dans
`installer\README_Installer.md` (en allemand).
Détails dans l'en-tête du script (en allemand).

## Tests

`Tests\dpcc.Completion.Tests.dproj` est un programme console DUnitX, seulement dans le groupe pour Delphi 13. Après
la compilation :

```
Output\Win32\Debug\Bin\dpcc.Completion.Tests.exe --exclude:Benchmark --exitbehavior:Continue
```

| Option | Signification |
|---|---|
| `--exclude:Benchmark` | omet les mesures de la catégorie `Benchmark` |
| `--exitbehavior:Continue` | n'attend pas Entrée à la fin |

- Code de sortie 0 si tous les tests réussissent. Une fuite de mémoire compte comme un échec.
- Sortie sur la console et en XML NUnit.
- Les tests écrivent le journal du fusible de sécurité dans `%TEMP%\dpccCompletionTests\Logs`, pas dans le
  `dpcc.log` de la version installée. Les tests provoquent volontairement des erreurs.
- Avec le symbole `TESTINSIGHT`, le programme s'exécute sous TestInsight au lieu de la console.

| Dossier | Contenu |
|---|---|
| `Tests\Common\Lsp` | côté serveur : complétion, survol, aide aux paramètres |
| `Tests\Common\Index` | index : extracteur, textes des tokens et des types, compilation conditionnelle, contenu par déclaration (format 35) |
| `Tests\Common\Semantics` | résolution des noms (reprise de l'état antérieur) : noms locaux, membres et ancêtres, chaînes, surcharges, génériques, helpers, `with`, variables inline, visibilité, expressions comme récepteurs, les parties du résolveur une à une |
| `Tests\Common\Pascal` | analyseur et préprocesseur |
| `Tests\IDE` | côté plugin sans ToolsAPI : déroulement de la liste, classement, favoris, mode ensemble, espaces réservés, réglages, textes, mode de fonctionnement et reprise depuis `Enabled` (`dpcc.Core.Settings.OperatingMode.Tests`), choix, emplacements et lancement de `dpcc.LspServer.exe` (`dpcc.Core.Lsp.Adapters.ServerProcess.Tests`), la phrase « qui répond » (`dpcc.Core.Settings.ModeState.Tests`) |
| `Tests\Application\Shell` | enveloppe du serveur |
| `Tests\Application\LspServer` | parties de `dpcc.LspServer.exe` sans serveur en marche : ligne de commande, stockage, données de projet de l'IDE, forme des réponses pour RAD Studio, vue structure |
| `Tests\Common` | mémoire : auto-mesure, noms des `.dcp`, cache partagé, bibliothèques de types Office et WinRT, libération après l'arrêt du serveur, documents, tables de noms et de références, signatures dans le cache, format de cache 34, catalogue, chargement à la demande et éviction, statistiques d'utilisation, recherche dans les unités non chargées, unités protégées, réutilisation des tables de références, chargement simultané, ajout au cache, compactage du cache, libération des états partagés après l'arrêt, écriture des statistiques d'utilisation |
| `Tests\Common` (`dpcc.Common.Sources.Tests`) | sources et actualité : dossiers source supplémentaires, Office et WinRT à la demande, unités de même nom, fichiers nouveaux et modifiés, erreurs par fichier, `uses … in`, macros et chemin de navigation, types de l'installation sans code source |
| `Tests\Memory` | programme de mesure de la mémoire (catégorie `Benchmark`) |
| `Tests\Support` | utilitaires : source de données fixe, surveillance des fuites |

Les tests lient statiquement les DCU des paquets. Les parties utilisant la ToolsAPI (`dpcc.Plugin`) ne peuvent être
vérifiées que dans l'IDE.

### Mesurer la mémoire

`dpcc.Memory.Bench.Tests` démarre le serveur dans son propre processus comme le plugin, ouvre un groupe de projets
avec la bibliothèque de l'installation et écrit chaque seconde les octets privés, le pic, le working set et la plus
grande zone libre de l'espace d'adressage dans un fichier CSV. Points de mesure : démarrage, index prêt, après les
requêtes, après chaque reconstruction (`.dproj` enregistré) et après un redémarrage du serveur. Sans la variable
`DPCC_MEMBENCH_OUT`, le test se termine aussitôt. Sur demande, des complétions sur des unités de la bibliothèque prises
au hasard suivent les requêtes et mesurent le chargement à la demande et l'éviction (`DPCC_MEMBENCH_COLD`), une
frappe dans une unité du projet avec des requêtes simultanées mesure les temps de réponse (`DPCC_MEMBENCH_TYPING`), et
de grandes unités dans les `uses` d'une unité du projet, suivies de complétions sur des unités prises au hasard,
comptent le chargement et l'éviction (`DPCC_MEMBENCH_PINNED`).

| Variable | Signification |
|---|---|
| `DPCC_MEMBENCH_OUT` | fichier CSV ; les points de mesure figurent dans `<fichier>-points.csv` |
| `DPCC_MEMBENCH_GROUP` | `.groupproj` dont les projets forment l'espace de travail |
| `DPCC_MEMBENCH_REQUESTS`, `DPCC_MEMBENCH_REBUILDS`, `DPCC_MEMBENCH_RESTARTS`, `DPCC_MEMBENCH_BETWEEN` | requêtes (2000), reconstructions (5), redémarrages (1), requêtes entre deux reconstructions (100) |
| `DPCC_MEMBENCH_COLD`, `DPCC_MEMBENCH_LIBDIR` | nombre de complétions « Unit. » sur des unités de la bibliothèque prises au hasard (0) et dossier de leurs sources (`source` de Delphi 13) |
| `DPCC_MEMBENCH_TYPING` | tours de frappe (0) : quatre frappes chacun, puis la pause de frappe ; pendant ce temps, un second thread envoie des requêtes. Ligne « [typing] » avec médiane, 95e et 99e centile et maximum des temps de réponse, chacun dans `<fichier>-latency.csv` |
| `DPCC_MEMBENCH_AUTOMIN` | seuil de la complétion après « := » dans le scénario de frappe (5 ; fixe dans le programme de mesure, le réglage `completion.autoMinChars` vaut par défaut 0 = désactivé) : le nom qui suit est saisi et, comme dans l'IDE, une requête n'est envoyée qu'à partir de ce nombre de caractères et une seule fois ; la seconde ligne « [typing] » compte les endroits sans requête. 0 = jamais ; -1 = comme avant cette règle, directement après « = » sans lettre |
| `DPCC_MEMBENCH_PINNED`, `DPCC_MEMBENCH_PINNEDUNITS`, `DPCC_MEMBENCH_PINNEDCOUNT` | complétions sur des unités prises au hasard (0) après qu'une unité du projet a nommé et chargé de grandes unités dans ses `uses` : noms séparés par des virgules ou les plus gros fichiers de la bibliothèque (80). Ligne « [pinned] » avec chargement et éviction |
| `DPCC_MEMBENCH_FREQUENT`, `DPCC_MEMBENCH_FREQNAMES` | tours (0) avec un nom de premier niveau fréquent (séparés par des virgules, par défaut `Register`) : une complétion après « := » sur une variable de ce type (le cherche dans toutes les unités), puis cinq complétions sur des unités prises au hasard. Ligne « [frequent] » avec chargement, éviction et temps de réponse de la recherche |
| `DPCC_MEMBENCH_DEFINITIONS` | Ctrl+clic (tâche NAV) : cas `Units#Ligne#Mot` séparés par « \| » ; pour chaque cas, une unité du projet avec ces `uses` et la ligne dans le corps d'une routine, puis la cible de saut du mot avec une limite propre (l'ancien délai de l'IDE, 1 s). Lignes « [definition] » avec cible, temps de réponse et unités chargées, « [definition] Summe » avec occurrences trouvées, médiane, maximum et en dernier le nombre de réponses au-delà de 250 ms (l'attente actuelle de l'IDE ; au-delà, dpcc effectue le saut plus tard lui-même) |
| `DPCC_CACHE_ROOT` ou `LOCALAPPDATA`, `APPDATA` | dossiers propres pour que le cache de l'utilisateur reste intact ; pour un démarrage à chaud, y placer une copie du cache de la bibliothèque |

```
Output\Win32\Debug\Bin\dpcc.Completion.Tests.exe --run:dpcc.Memory.Bench.Tests --exitbehavior:Continue
```

Chaque point de mesure indique aussi la mémoire allouée par le gestionnaire de mémoire (`alloc_mb`) ; l'écart
avec les octets privés correspond à la perte. Les lignes « [lazy] » et les colonnes `loaded` à `largest_load_ms`
indiquent les unités chargées, épinglées, libérables et présentes seulement dans le catalogue, le catalogue, le
chargement à la demande et l'éviction avec leur durée. Les erreurs du serveur (`ERangeError`, `EIntOverflow`,
`EAccessViolation`) sont écrites par le programme de mesure, avec l'adresse de l'erreur et les adresses de retour,
dans `<fichier>-exceptions.txt` ; on les résout avec le fichier `.map` du programme de test.

Comme `bds.exe`, le programme de test est LARGEADDRESSAWARE (4 Go d'espace d'adressage). Les données de mesure
n'ont pas leur place dans le dépôt.

## Conventions

D'après le code existant :

- **Noms d'unités** : `dpcc.<Partie>.<Domaine>.<Nom>`, par exemple `dpcc.Core.Completion.Controller`. La partie
  nomme le dossier sous `Source` (`Text`, `WinBase`, `Common`, `Windows` dans `dpcc.Cache`, `Core` et `UI` dans
  `dpcc.IDE`, `IDE` dans `dpcc.Plugin`), pas le paquet. Les unités du serveur s'appellent `Shell.*`.
- **Noms** : champs `F…`, paramètres `A…`, variables locales `m…`. Types du plugin `TDpcc…`, interfaces `IDpcc…` ;
  dans `dpcc.Common`, aussi selon le domaine (`TLsp…`, `TIndex…`).
- **Blocs** : `begin`/`end` même pour les instructions isolées.
- **Commentaires** en allemand. Chaque unité commence par un commentaire sur son objet ; les éléments publics portent
  un XMLDoc (`/// <summary>`).
- **Couches** : voir [Architecture](architecture.md#règles-des-couches). Pas de VCL ni de ToolsAPI dans
  `dpcc.Core.*`, pas de ToolsAPI dans `dpcc.UI.*` (tous deux dans `dpcc.IDE`).
- **Points d'entrée depuis l'IDE** : chaque appel venant de l'IDE (timer, notificateur, dessin, touches) passe par
  `TDpccGuard.Run`. Le thread principal n'attend jamais le serveur ; les résultats reviennent via `TDpccMainThread`.
- **Textes** : chaque texte destiné à l'utilisateur figure en allemand et en anglais dans une table
  `cTexts: array[TDpccLanguage, …]`. Dans `dpcc.UI.*`, chaque fonctionnalité a sa propre unité Strings. Un test vérifie
  toutes les tables : aucun texte vide, mêmes espaces réservés dans les deux langues.
- **Fins de ligne** : CRLF pour `.pas`, `.dpr`, `.dpk`, `.inc`, `.dfm`, `.dproj`, `.groupproj`, `.ps1`
  (`.gitattributes`).

### Ajouter une option

Sur le modèle des options existantes :

1. Champ, valeur par défaut et limites dans `TDpccPluginSettings` (`dpcc.Core.Settings.Plugin` : champ,
   `Defaults`, `Normalize`), lecture et écriture dans `Exchange` sous le nom de registre (la clé utilisée dans la
   documentation suit en commentaire). Une valeur en lecture seule (comme `XmlDocMaxLines`) ne figure pas dans
   `Exchange`, mais dans `Load` et dans `ReadOnlyNames`. Depuis le nettoyage, il n'existe plus de catalogue des
   réglages.
2. Emplacement : si le serveur lit aussi la valeur, elle se trouve dans `settings.json` et reçoit une entrée dans
   `TDpccSettingsScopes.Routed` (`dpcc.Core.Settings.Scopes`) ; sinon elle se trouve dans le registre.
3. Page : la page des options construit `cPageItems` à partir de `dpcc.Core.Settings.CompletionView` (section et
   ordre). Une nouvelle option va dans `cPageItems`, dans `TDpccSettingsPage.BuildItem`, `LoadFrom` et `SaveTo`
   (`dpcc.UI.Settings.Page`) et, avec son libellé en allemand et en anglais, dans `dpcc.UI.Settings.Strings`.
4. Valeurs fixes : une option sans place sur la page ne devient pas un champ, mais une constante dans
   `TDpccFixedSettings` (`dpcc.Core.Settings.CompletionView`), que le code qui en a besoin lit directement.
   `TDpccIdeSettings.Current` (`dpcc.IDE.Foundation.Settings`) est exactement l'état enregistré.
5. Test : `dpcc.Core.Settings.CompletionView.Tests` vérifie que `TDpccPluginSettings.StoredNames` correspond
   exactement aux réglages de la page et que rien d'autre n'est enregistré ni redirigé ;
   `dpcc.UI.Settings.Page.Tests` vérifie la page sans affichage dans l'exécutable de test.

### Mode de fonctionnement et serveur de langage dans le code

| Unité | Rôle |
|---|---|
| `dpcc.Core.Settings.OperatingMode` | modes Off, Plugin, Server : identifiants, nom de registre par version, reprise depuis `Enabled` |
| `dpcc.Core.Lsp.ServerExe` | choix du serveur de langage selon le mode (`TDpccLspServerChoice`), emplacements et version de l'EXE, stockage et lignes pour le journal ; sans registre ni accès aux fichiers, donc testable |
| `dpcc.Core.Lsp.Adapters.ServerProcess` | lance `dpcc.LspServer.exe` comme processus enfant du plugin (stdin/stdout par des tubes) et l'arrête ; la même interface que le serveur dans le processus de l'IDE |
| `dpcc.Core.Settings.ModeState` | la phrase mesurée « qui répond » et les lignes du journal correspondantes, en allemand et en anglais |
| `dpcc.Core.Settings.IdeCheck` | ce que dpcc modifie dans l'IDE selon le mode, y compris la reprise unique de l'ancien mode Server |
| `dpcc.IDE.Foundation.ModeReport` | mesure dans le plugin qui répond et affiche la phrase dans l'onglet « dpcc » |

Tests : `Tests\IDE\dpcc.Core.Settings.OperatingMode.Tests.pas`,
`Tests\IDE\dpcc.Core.Lsp.Adapters.ServerProcess.Tests.pas`, `Tests\IDE\dpcc.Core.Settings.ModeState.Tests.pas` et
`Tests\IDE\dpcc.Core.Settings.IdeCheck.Tests.pas`. Ils ne vérifient pas l'interaction avec l'IDE en cours
d'exécution.

## Contribuer

Le dépôt se trouve à l'adresse <https://github.com/nrodear/DelphiCodeCompletion>. Signaler les erreurs et les
suggestions par une issue, proposer les modifications par une pull request.

Avant une pull request :

- tout le groupe se compile sans erreur ;
- les tests passent au vert (`--exclude:Benchmark`) ;
- les nouveaux textes destinés à l'utilisateur existent en allemand et en anglais ;
- la documentation sous `docs` est adaptée si l'utilisation ou les options changent.

Licence : MIT, voir [LICENSE](../../LICENSE).
