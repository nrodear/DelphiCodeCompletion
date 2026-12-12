[Deutsch](../de/lsp-server.md) | [English](../en/lsp-server.md) | Français

# Serveur LSP (dpcc.LspServer.exe)

[Vue d’ensemble](index.md) › Serveur LSP

`dpcc.LspServer.exe` est dpcc sous forme de serveur de langage autonome. Il parle le Language Server Protocol sur
stdin/stdout. À l’intérieur tourne le même serveur que dans le plugin (index, complétion, survol, aide aux
paramètres, cibles de saut) ; s’y ajoute la vue structure (`textDocument/documentSymbol`).

Il y a deux façons de l’utiliser :

- **Dans l’IDE Delphi :** dans le [mode Server](#mode-server), le plugin lance lui-même l’EXE comme processus séparé
  et affiche la liste, l’infobulle et l’aide aux paramètres de dpcc comme dans le mode Plugin.
- **Dans d’autres éditeurs :** comme serveur LSP sur stdio (voir [Appel](#appel) et [Clients](#clients)).

Le serveur de langage intégré du plugin (mode Plugin) et l’EXE ne travaillent jamais en même temps dans une même IDE.

## Ce qui a changé

« Mode Server » signifiait auparavant : dpcc redirigeait le lancement de `DelphiLSP.exe` vers `dpcc.LspServer.exe`, et
l’IDE affichait ses propres fenêtres. Cela n’existe plus. Désormais, Server est le mode Plugin, sauf que le serveur
de langage tourne comme processus séparé.

| | Avant (redirection) | Maintenant |
|---|---|---|
| Qui lance `dpcc.LspServer.exe` | l’IDE, parce que dpcc redirigeait son lancement de `DelphiLSP.exe` | le plugin lui-même, comme processus enfant de `bds.exe` |
| Fenêtres | la liste, l’aide et l’infobulle de l’IDE | la liste, l’infobulle et l’aide aux paramètres de dpcc, avec le même aspect que dans Plugin |
| `DelphiLSP.exe` | remplacé par `dpcc.LspServer.exe` | Delphi 12 : continue de tourner à côté (marques d’erreur, vue structure, Ctrl+clic). Delphi 13 : dpcc est le fournisseur Code Insight. |
| Champ « Code Insight Manager » de l’IDE | DelphiLSP | Delphi 13 : dpcc. Delphi 12 : toujours DelphiLSP (« Delphi (Language Server Protocol) ») |
| Options de la page dpcc | grisées en Server, sauf trois | toutes utilisables en Plugin et en Server |
| Options de l’IDE | six options Code Insight propres au mode Server | les mêmes réglages que dans Plugin ; un passage entre Plugin et Server n’écrit rien dans l’IDE |
| Changement de mode | Delphi 13 : à la prochaine ouverture d’un groupe de projets | Delphi 13 : entre Plugin et Server avec OK, immédiatement. Delphi 12 : tout changement après le redémarrage de Delphi 12 |
| `dpcc.LspServer.exe` manque | le DelphiLSP d’origine démarrait | le serveur de langage intégré de dpcc travaille |
| Journal | lignes « LSP-Umleitung: … » | lignes « Sprachserver: … » (voir [Journal](#journal)) |

Pour qui passe à cette version :

- Si Server était choisi, il n’y a rien à faire : le mode reste Server, et dpcc reprend une fois l’état de l’ancien
  mode Server au premier démarrage.
  - **Delphi 12 :** dpcc modifie à cette occasion six options Code Insight de l’IDE. Une ligne de l’onglet **dpcc** de
    la fenêtre Messages les nomme (« Delphi 12: dpcc changed Code Insight options of the IDE (…). The IDE reads them
    only at the next start of Delphi 12; until then the previous ones apply. » (Delphi 12 : dpcc a modifié des options
    Code Insight de l’IDE ; l’IDE ne les lit qu’au prochain démarrage de Delphi 12, d’ici là les précédentes
    s’appliquent)). Elles prennent effet après un redémarrage de plus.
  - **Delphi 13 :** dpcc devient le fournisseur Code Insight (« dpcc switched the IDE's Code Insight provider to dpcc;
    takes effect after restarting Delphi. » (dpcc a basculé le fournisseur Code Insight de l’IDE sur dpcc ; effet
    après le redémarrage de Delphi)).
  - Détails : [Réglages](settings.md#basculer).
- « Off » rétablit les valeurs d’avant dpcc.
- **Delphi 12 :** le champ « Code Insight Manager » (Editor › Language) affiche toujours « Delphi (Language Server
  Protocol) » en Plugin et en Server. Ce n’est pas une erreur : qui répond, c’est la phrase sur la page dpcc et dans
  l’onglet **dpcc** qui le dit (voir [Qui répond](#qui-répond)).
- Le stockage de l’EXE reste `%LOCALAPPDATA%\dpcc.LspServer` ; l’index qui y a été construit reste valable.
- `dpcc.LspServer.exe` comme serveur LSP pour d’autres éditeurs est inchangé.

## Ce qu’il fait

| Requête | Résultat |
|---|---|
| `textDocument/completion`, `completionItem/resolve` | liste avec genre, nom et signature comme DelphiLSP |
| `textDocument/hover` | déclaration et documentation ; pour RAD Studio en HTML comme DelphiLSP (voir plus bas) |
| `textDocument/signatureHelp` | signatures avec le paramètre courant |
| `textDocument/definition`, `declaration`, `typeDefinition` | saut vers implémentation, déclaration, type |
| `textDocument/implementation` | seulement pour RAD Studio : même cible que `definition` |
| `textDocument/documentSymbol` | vue structure : sections, types avec champs, propriétés et méthodes, routines |
| `didOpen`, `didChange` (texte entier ou plages), `didClose` | documents en mémoire |
| `workspace/didChangeConfiguration` | données de projet de l’IDE, voir plus bas |

Ce qu’il ne sait pas faire reçoit l’erreur -32601 (méthode introuvable), par exemple `textDocument/references`
(pour les clients autres que RAD Studio aussi `textDocument/implementation`). Il n’y a pas de diagnostics de code ni
de transmission à DelphiLSP.

## Appel

```
dpcc.LspServer.exe [--cache-root <dossier>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Les valeurs s'écrivent aussi avec un signe égal (`--cache-root=<dossier>`, `--log-level=debug`) ; `-h` et `/?`
agissent comme `--help`. Sans `--log-level`, c'est `info` qui s'applique. Les autres paramètres sont ignorés. Le serveur répond tout de suite à `initialize` et charge projet et index en
arrière-plan ; tant que l’index n’est pas prêt, les réponses sont vides ou incomplètes au lieu de l’attendre. Il se
termine après `exit` (notification ou requête avec id), à la fin de l’entrée ou quand le processus indiqué par
`processId` dans `initialize` se termine. Le dossier de travail ne joue aucun rôle.

L’EXE existe en Win32 et Win64 ; les deux servent Delphi 12 et Delphi 13. Elle ne dépend d’aucune BPL. Le plugin
(32 bits) lance aussi l’EXE 64 bits.

## Mode Server

Dans le mode Server, dpcc travaille comme dans le mode Plugin : dpcc affiche lui-même la liste, l’infobulle et l’aide
aux paramètres, avec le même aspect, et toutes les options de la page dpcc s’appliquent. La différence : le serveur
de langage ne tourne pas dans l’IDE, mais comme processus séparé, `dpcc.LspServer.exe`. Le plugin le lance lui-même,
comme processus enfant de `bds.exe` et sans fenêtre, et parle avec lui le Language Server Protocol sur stdin/stdout.

- Avantage : l’index se trouve hors de l’IDE, et un plantage du serveur n’entraîne pas l’IDE.
- Démarrage : dès que l’éditeur affiche un fichier source pris en charge par dpcc (`.pas`, `.dpr`, `.dpk`, `.inc`), au
  plus tard à la première requête ; en arrière-plan, sans que l’IDE attende.
- Fin : lors du passage à Off, au déchargement du plugin, et avec l’IDE. Si l’IDE se termine sans décharger le
  plugin, Windows termine le serveur avec elle.
- Si le serveur se termine de lui-même, dpcc le relance à la requête suivante ; la phrase sous
  [Qui répond](#qui-répond) le dit.
- dpcc ne modifie rien dans le dossier d’installation de Delphi et n’a pas besoin de droits d’administrateur.

Pour l’IDE, Server est identique à Plugin :

| | Delphi 12 | Delphi 13 |
|---|---|---|
| Champ « Code Insight Manager » (Editor › Language) | reste DelphiLSP (« Delphi (Language Server Protocol) ») | dpcc |
| `DelphiLSP.exe` | continue de tourner à côté : marques d’erreur, vue structure, Ctrl+clic | dpcc ne l’utilise pas ; pour les fichiers Delphi, l’IDE interroge dpcc |
| Liste, infobulle, aide aux paramètres | dpcc, à côté de DelphiLSP | dpcc |
| Passage entre Plugin et Server | après le redémarrage de Delphi 12 | avec OK, immédiatement |
| Passage depuis ou vers Off | après le redémarrage de Delphi 12 | avec OK immédiatement si le champ « Code Insight Manager » a suivi dans la même boîte de dialogue, sinon après le redémarrage |

Les options de l’IDE que dpcc règle sont les mêmes en Plugin et en Server ; un passage de l’un à l’autre n’écrit rien
dans l’IDE. « Off » rétablit les valeurs d’avant dpcc. Détails :
[Réglages](settings.md#ce-que-dpcc-modifie-dans-lide).

### Activer

Si dpcc trouve l’EXE, Server est la valeur par défaut : au premier démarrage sans mode
enregistré, dpcc le règle lui-même (voir [Réglages](settings.md#stockage)). À la main, par exemple depuis un autre
mode :

1. Mettre l’EXE à disposition : la placer depuis le ZIP à l’un des [emplacements](#où-dpcc-cherche-lexe) ou la
   compiler soi-même (voir [Installation](installation.md#serveur-lsp)).
2. **Tools › Options › Third Party › Code Completion - dpcc**, choisir le mode « Server – dpcc.LspServer.exe as a separate process
   (default) » (Server – dpcc.LspServer.exe comme processus séparé, par défaut) et fermer avec **OK**.
3. Delphi 13 : si le changement vient de Plugin, il prend effet immédiatement avec OK ; dpcc arrête le serveur de
   langage intégré et lance `dpcc.LspServer.exe`. S’il vient de Off, dpcc devient le fournisseur Code Insight : avec
   OK immédiatement si le champ « Code Insight Manager » de l’IDE a suivi dans la même boîte de dialogue (voir
   [Réglages](settings.md#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)), sinon après le redémarrage
   de Delphi.
   Delphi 12 : le changement ne prend effet qu’après le redémarrage de Delphi 12, quel que soit le mode de départ. OK
   enregistre seulement le choix, d’ici là la session continue de travailler dans le mode avec lequel elle a
   commencé, et l’onglet **dpcc** le signale (« Mode Server takes effect after restarting Delphi 12; until then dpcc
   keeps working in mode Plugin. » (le mode Server s’applique après le redémarrage de Delphi 12 ; d’ici là, dpcc
   continue de travailler dans le mode Plugin) ; voir [Réglages](settings.md#basculer)).

Le mode s’applique par version de Delphi (voir [Réglages](settings.md#mode-de-fonctionnement)). On revient en arrière
avec « Plugin » (le serveur de langage intégré travaille) ou « Off » (dpcc arrête `dpcc.LspServer.exe` et rétablit
dans l’IDE les valeurs d’avant dpcc).

### Si l’EXE manque ou ne correspond pas

- **L’EXE manque :** « Server » est grisé sur la page avec la remarque « Not available: dpcc.LspServer.exe was not
  found (put the EXE from the ZIP next to the plugin or build it yourself). » (non disponible : dpcc.LspServer.exe est
  introuvable ; placer l’EXE du ZIP à côté du plugin ou la compiler soi-même). Si Server est déjà choisi, il le reste, et
  c’est le serveur de langage intégré de dpcc qui travaille ; dpcc reste donc utilisable. La phrase le dit (« Server
  selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers. » (Server choisi ;
  dpcc.LspServer.exe est introuvable, c’est donc le serveur de langage intégré de dpcc qui répond)), le journal aussi
  (« Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen); es
  arbeitet der eingebaute Sprachserver von dpcc »). Remède : placer l’EXE du ZIP à côté du
  plugin ou la compiler soi-même (voir [Installation](installation.md#serveur-lsp)).
- **La version ne correspond pas à celle du plugin :** une ligne figure dans `dpcc.log` et dans l’onglet **dpcc**
  (« Sprachserver: dpcc.LspServer.exe hat Version …, das Plugin …; er arbeitet trotzdem. Plugin und Server aus
  demselben Stand installieren. »). Le serveur travaille quand même.
- L’infobulle du bouton radio « Server » indique l’emplacement trouvé (« Program: … », programme).

### Où dpcc cherche l’EXE

Par rapport au plugin chargé ; sous Windows 64 bits, chaque fois d’abord l’EXE 64 bits (`win64`, `Win64`), puis
l’EXE 32 bits. Si l’EXE se trouve à plusieurs emplacements, dpcc prend le fichier le plus récent ; à date de
modification égale, c’est l’ordre du tableau qui s’applique.

| Organisation | Plugin | EXE |
|---|---|---|
| compilation propre | `Output\Win32\<configuration>\Bpl` | `Output\Win64\<configuration>\Bin`, à défaut `Output\Win64\Debug\Bin` et `Output\Win64\Release\Bin`, puis les mêmes sous `Output\Win32` |
| en dernier | quelconque | à côté du plugin, par exemple déposée là depuis le ZIP |

Pour une compilation propre sous Delphi 12 (configuration D12), cela donne : d’abord `Output\Win64\D12\Bin`, puis
`Output\Win64\Debug\Bin` et `…\Release\Bin`, puis les mêmes sous `Output\Win32`.

### Journal

Chaque étape figure sur une ligne de `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`) ; les lignes du journal sont toujours en
allemand :

| Ligne | Signification |
|---|---|
| `Sprachserver von dpcc: startet bei Bedarf (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt es nicht mehr` | À l’enregistrement du plugin : quel serveur de langage dpcc lance dans cette session. Variantes : `… (Betriebsart Plugin, eingebaut); …`, `… (Betriebsart Server, eingebaut, weil dpcc.LspServer.exe nicht gefunden wurde); …` ; dans le mode Off `Sprachserver von dpcc: startet nicht (Betriebsart Aus); die Umleitung von DelphiLSP gibt es nicht mehr`. |
| `Sprachserver: dpcc.LspServer.exe gestartet (PID n), Ablage %LOCALAPPDATA%\dpcc.LspServer; Warnungen und Fehler des Servers stehen in seinem eigenen Protokoll unter %LOCALAPPDATA%\dpcc.LspServer\Logs\LspServer` | Le serveur tourne comme processus séparé avec le numéro de processus n. Dans le mode Plugin : `Sprachserver: eingebaut gestartet`. |
| `Sprachserver: eingebaut gestartet, weil dpcc.LspServer.exe nicht gefunden wurde` | Server est choisi, l’EXE manque ; c’est le serveur de langage intégré qui travaille. En plus `Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen); es arbeitet der eingebaute Sprachserver von dpcc`. |
| `Sprachserver: dpcc.LspServer.exe hat Version x, das Plugin y; er arbeitet trotzdem. Plugin und Server aus demselben Stand installieren.` | La version de l’EXE ne correspond pas à celle du plugin ; la même ligne figure dans l’onglet **dpcc**. Variante : `Sprachserver: dpcc.LspServer.exe nennt keine Version; das Plugin hat y; …`. |
| `Sprachserver: dpcc.LspServer.exe wird beendet (Betriebsart Aus)` | Lors du passage à Off, dpcc arrête le serveur en cours. |
| `Frühstart: Start des Sprachservers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Server)` | Modes Plugin et Server : dès que l’éditeur affiche un fichier source pris en charge par dpcc (`.pas`, `.dpr`, `.dpk`, `.inc`), dpcc lance le démarrage de son serveur de langage, en arrière-plan et sans que l’IDE attende. Pas au chargement du plugin tant qu’aucun fichier n’est affiché, ni dans le mode Off. |
| `Frühstart: angestoßen um 21:15:07, Sprachserver bereit nach 1840 ms` | Issue de ce démarrage : quand il a été lancé et après combien de millisecondes le serveur était prêt. Variantes : `… Start fehlgeschlagen oder verworfen nach n ms` (échoué ou rejeté), `… Start abgebrochen, bevor der Sprachserver bereit war` (annulé avant que le serveur soit prêt). |
| `Frühstart: nicht angestoßen (Betriebsart Aus)` | Pourquoi le démarrage n’a pas été lancé à l’affichage d’un fichier. Autres raisons : `Manager abgeschaltet` (le gestionnaire est désactivé), `keine Datei von dpcc angezeigt` (aucun fichier pris en charge par dpcc n’est affiché), `zurückgehalten` (retenu : blocage après un échec, ou arrêt après deux plantages identiques). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | Une requête est arrivée pendant que le serveur de langage démarrait encore. dpcc l’a rejouée après le démarrage, car le curseur était encore à l’endroit (liste : dans le même mot, aide aux paramètres : dans la ligne à l’endroit ou après, infobulle : la souris sur le même mot) et que 10 s au plus s’étaient écoulées. De même `Parameterhilfe: …` (aide aux paramètres) et `Tooltip: …`. Sinon `… nicht nachgeholt (<raison>, n ms nach der Anfrage)` (non rejouée) avec les raisons `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Sprachserver von dpcc startet nicht: Betriebsart Aus, dort antwortet DelphiLSP` | Dans le mode Off effectif, dpcc ne lance aucun serveur de langage. Si un changement est en attente dans Delphi 12, avec l’ajout `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n, gestartet von dpcc).` | La phrase mesurée « qui répond », la même que dans l’onglet **dpcc** de la fenêtre Messages et sur la page (là dans la langue de l’interface) ; une fois après le démarrage, puis à chaque changement (voir [Qui répond](#qui-répond)). |
| `IDE-Kontext: Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin` | Une fois par version de Delphi : l’état de l’ancien mode Server a été repris (voir [Ce qui a changé](#ce-qui-a-changé)). |

dpcc n’écrit plus de lignes « LSP-Umleitung: … ». Le journal propre de l’EXE se trouve sous son
[stockage](#stockage).

### Qui répond

Une phrase mesurée dit si c’est vraiment `dpcc.LspServer.exe` qui répond : dans l’onglet **dpcc** de la fenêtre
Messages (View › Tool Windows › Messages), sur la page dpcc sous le mode de fonctionnement et dans `dpcc.log`. Elle
est formée à partir de ce qui tourne (état du serveur de langage de dpcc, numéro de processus et signe de vie de
`dpcc.LspServer.exe`, signe de vie du `DelphiLSP.exe` de l’IDE), et non à partir du registre.

| Situation | Phrase |
|---|---|
| Le serveur tourne (Delphi 13) | « Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc) answers. » (Server choisi ; c’est dpcc.LspServer.exe (PID 1234, démarré par dpcc) qui répond.) |
| Le serveur tourne (Delphi 12) | « Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers. » (Server choisi ; c’est dpcc.LspServer.exe (PID 1234, démarré par dpcc ; à côté de DelphiLSP d’Embarcadero) qui répond.) |
| Aucun fichier source encore affiché dans l’éditeur | « Server selected; for now nobody answers, dpcc.LspServer.exe starts as soon as a source file is shown in the editor. » (Server choisi ; personne ne répond encore, dpcc.LspServer.exe démarre dès qu’un fichier source est affiché dans l’éditeur.) |
| `dpcc.LspServer.exe` s’est terminé | « Server selected; dpcc.LspServer.exe (PID 1234) has ended, dpcc restarts it with the next request. » (Server choisi ; dpcc.LspServer.exe (PID 1234) s’est terminé, dpcc le redémarre à la prochaine requête.) |
| `dpcc.LspServer.exe` manque | « Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers. » (Server choisi ; dpcc.LspServer.exe est introuvable, c’est donc le serveur de langage intégré de dpcc qui répond.) |
| Delphi 13, juste après le passage de Plugin à Server | « Server selected; for now the built-in language server of dpcc answers, until dpcc stops this language server. » (Server choisi ; pour l’instant c’est le serveur de langage intégré de dpcc qui répond, jusqu’à ce que dpcc arrête ce serveur de langage.) |
| Delphi 12, Server seulement choisi | « Server selected; for now the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12. » (Server choisi ; pour l’instant c’est le serveur de langage intégré de dpcc qui répond, à côté de DelphiLSP d’Embarcadero ; le choix s’applique après le redémarrage de Delphi 12.) |

L’onglet affiche la phrase une fois après le démarrage, puis seulement lorsqu’elle change. L’IDE n’attend rien pour
cela. Dans le Gestionnaire des tâches de Windows, `dpcc.LspServer.exe` apparaît comme processus enfant sous
`bds.exe` ; la phrase nomme son numéro de processus (PID). Dans Delphi 12, `DelphiLSP.exe` tourne à côté, lui aussi
sous `bds.exe`.

### Exclusion mutuelle

- Dans une même IDE, un seul serveur de langage de dpcc travaille à la fois : dans le mode Plugin le serveur intégré,
  en Server `dpcc.LspServer.exe` (sans l’EXE, le serveur intégré), en Off aucun.
- Lors d’un passage entre Plugin et Server (Delphi 13, avec OK), dpcc arrête le serveur de langage en cours et lance
  l’autre. D’ici là, la phrase indique « … for now … answers, until dpcc stops this language server. » (pour
  l’instant c’est … qui répond, jusqu’à ce que dpcc arrête ce serveur de langage).
- Lors du passage à Off, dpcc arrête un `dpcc.LspServer.exe` en cours.
- Le `DelphiLSP.exe` de l’IDE n’en fait pas partie : dpcc ne le lance pas, ne le remplace pas et ne l’arrête pas.
  Dans Delphi 12, il tourne à côté de dpcc dans chaque mode.

### Limites

- `dpcc.LspServer.exe` ne fournit pas de diagnostics de code. Les marques d’erreur (Error Insight) viennent de
  DelphiLSP dans Delphi 12 ; dans Delphi 13, elles manquent dans les modes Plugin et Server, car dpcc y est le
  fournisseur. dpcc ne règle pas `ErrorInsightLevel`.
- Non pris en charge : l’IDE 64 bits de Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). Le plugin est en 32 bits
  et ne s’y charge pas.
- Le plantage de Delphi 12 à l’affichage d’une unité contenant un nombre à virgule flottante ne se produit pas avec
  DelphiLSP comme gestionnaire, donc dans aucun mode de dpcc (dans Delphi 12, DelphiLSP reste gestionnaire même en
  Plugin et en Server) ; avec un autre gestionnaire, la protection anti-plantage l’intercepte (voir
  [Dépannage](troubleshooting.md#plantage-de-delphi-12-à-laffichage-dune-unité-avec-un-nombre-à-virgule-flottante)).

## Stockage

| Ordre | Emplacement |
|---|---|
| 1 | `--cache-root <dossier>` |
| 2 | variable d’environnement `DPCC_LSPSERVER_CACHE_ROOT` |
| 3 | `%LOCALAPPDATA%\dpcc.LspServer` |

On y trouve, comme pour le plugin, `Index\<version de Delphi>\…` (caches), `projektauswahl.json` et
`Logs\Diagnose` (journal de diagnostic anonyme), ainsi que le journal de l’EXE dans
`Logs\LspServer\lsp-<date>-<processus>.log` (un fichier par processus, supprimé après 14 jours). Le dossier du
plugin (`%LOCALAPPDATA%\dpcc`) n’est pas touché ; une variable `DPCC_CACHE_ROOT` ne vaut pas pour l’EXE. Les réglages
sont lus comme dans le plugin depuis `%APPDATA%\dpcc\settings.json` et `dpcc.json`, mais jamais écrits.

Quand le plugin lance l’EXE (mode Server), il lui passe le dossier explicitement avec `--cache-root` : la valeur de
`DPCC_LSPSERVER_CACHE_ROOT`, sinon `%LOCALAPPDATA%\dpcc.LspServer`. Dans le mode Server, « Rebuild index »
(reconstruire l’index) sur la page dpcc vide exactement ce dossier et reconstruit l’index de l’EXE.

Le serveur écrit les caches dans un fichier intermédiaire puis le renomme ; un arrêt brutal du processus ne laisse
donc jamais de cache à moitié écrit.

## Données de projet de l’IDE

Le client LSP de l’IDE (RAD Studio) annonce le projet actif par `workspace/didChangeConfiguration`. Si un client
envoie ces données, le serveur en lit :

| Champ | Usage |
|---|---|
| `project` | fichier principal (.dpr/.dpk) ; le .dproj voisin devient espace de travail si les fichiers ouverts ne le donnent pas déjà |
| `dllname` | version de Delphi (`dcc32290.dll` → 23.0, `dcc32370.dll` → 37.0) et plateforme (`dcc32` Win32, `dcc64` Win64) |
| `dccOptions` | `-D` symboles, `-NS` espaces de noms, `-U` chemins : dans les dossiers d’installation ou Studio comme bibliothèque, sinon comme chemin de recherche du projet |
| `browsingPaths` | chemin de navigation de l’IDE (sources de la bibliothèque) |
| `CommonAppData` | profil de l’IDE (`bds -r`) dont le serveur lit variables et chemins |

Sans ces données (autres clients), le serveur déduit les projets des fichiers ouverts : le .dproj dans le dossier du
fichier ou au-dessus.

## Clients

Si le client se présente comme `RAD Studio` dans `initialize`, le serveur répond sous la forme du DelphiLSP
d’origine et n’envoie aucune notification propre. Tout autre client reçoit du LSP standard. Le plugin se présente
comme `dpcc` et reçoit du LSP standard : depuis que dpcc ne redirige plus le lancement de `DelphiLSP.exe`, l’IDE
Delphi n’interroge plus elle-même l’EXE. La forme pour RAD Studio reste pour les clients qui se présentent ainsi ;
les deux sections suivantes la décrivent.

### Forme des réponses pour RAD Studio

Mesurée le 27.11.2026 dans Delphi 12 et 13 sur le DelphiLSP d’origine (dans l’IDE en cours d’exécution) ; les
fenêtres d’un tel client ont donc le même aspect qu’avec l’original, seul le contenu peut différer.

| Requête | Forme |
|---|---|
| hover | `contents` est **une** chaîne HTML dans le cadre de Help Insight (`HelpInsight.css`) : un titre comme `function TProbe.Twice(const A: Integer): Integer`, un lien `fichier (ligne)`, puis résumé, paramètres, valeur de retour et remarques tirés du XMLDoc. Les versions précédentes envoyaient du texte brut, que l’IDE affichait comme du HTML (les lignes se collaient). |
| signatureHelp | titre avec la classe ou l’unité devant le nom (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)` ; pas l’unité propre) ; une entrée par paramètre avec son type (`A: Integer`, les groupes comme `A, B: Integer` résolus), `documentation` en HTML (`kind` html), par paramètre `kind` xml ; une valeur par défaut figure en plus dans la documentation du paramètre, comme dans l’indication de paramètres du plugin (« optional, default 0 » en anglais, « optional, Standard 0 » en allemand) |
| definition, declaration, typeDefinition, implementation | **un** objet Location (pas de tableau) ; fichiers ouverts avec la même écriture d’URI que dans `didOpen` ; definition et implementation sur une routine de la bibliothèque sautent à son corps comme DelphiLSP |
| completion | `kibitzkind` 2 après `.`, 7 sans point, 15 dans la clause uses ; `sortText` hexadécimal ; surcharges en entrées séparées ; `kind`, `detail` et `DCC_Flags` par genre de symbole comme DelphiLSP ; les branches `{$IFDEF}` inactives sont omises ; la liste entière (jusqu’à 5000 entrées) au lieu des 1000 premières ; dans la liste des identificateurs aussi l’unité propre et celles de `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, numéro courant comme DelphiLSP) ; les mots-clés adaptés à la position (instruction, déclaration, corps de classe, type ; détails dans [Utilisation](usage.md)), même sans saisie, jamais après `.`, triés par ordre alphabétique à la fin de la liste des identificateurs (kind 14, `sortText` `k000` …), seulement si les deux conditions sont remplies : l’IDE transmet `enableKeyWordCompletion` = true (son option « Show reserved words », `Show Reserved Words`, est activée) et `completion.keywords` est activé dans `settings.json` (« Show reserved words in the list » sur la page dpcc) ; si l’une des deux manque, aucun |
| completionItem/resolve | la même entrée que dans la liste, avec `DCC_Flags`, sans `documentation` |
| documentSymbol | avec une section uses et ses unités ; énumérations et alias de type comme les records (kind 23), constructeurs comme les méthodes (kind 6), propriété avec sa partie d’accès comme `detail` |

Différences de contenu connues : la liste de la clause uses contient les unités avec source et les unités qui n’existent qu’en .dcu dans les chemins de recherche et de bibliothèque (le serveur lit leurs noms dans les dossiers une fois par projet, en arrière-plan ; d’ici là, seules les unités avec source viennent), mais pas de simples espaces de noms comme `System`, `Vcl` ou `System.Generics` ni de formes courtes sans un espace de noms du projet comme `DBConsts` pour `Data.DBConsts` (DelphiLSP propose les deux ; dpcc trouve une unité aussi à partir d’une partie ultérieure du nom, et après `System.` viennent les unités qui commencent ainsi, voir [Positions particulières](#positions-particulières)), la liste des identificateurs pas de membres de classe qualifiés comme `TThread.Queue`. Mots-clés : à la position mesurée (instruction, sans saisie), DelphiLSP envoyait les mêmes 120 mots, y compris des mots comme `unit`, `program` ou `private` ; dpcc n’envoie que ceux adaptés à la position : dans une instruction aussi `procedure` et `function` (méthodes anonymes), au début d’une instruction `goto` et `asm`, après un en-tête de routine les directives valables à cet endroit (`overload`, `inline`, `external`, `stdcall`, `cdecl`, `deprecated` …), dans une déclaration de propriété ses mots (`read`, `write`, `default`, `stored` …) et dans l’en-tête de classe `sealed` et `abstract` ; à ces trois positions seulement ces mots, ni noms ni symboles d’unités pas encore incluses. Unités dans la liste des identificateurs : DelphiLSP ne nomme que la première partie du nom (`System` pour `System.SysUtils` et `System.Classes`, plus `SysInit`), chacune à la fin du bloc de cette unité, et pas l’unité propre ; dpcc nomme chaque unité de `uses` avec son nom complet tel qu’il y figure, regroupées après leurs identificateurs, et l’unité propre après les siens. Après `System.`, dpcc propose les membres de l’unité `System`, suivis des unités de `uses` qui commencent par `System.` (`SysUtils`, `Classes` …), afin que `System.SysUtils.` soit accessible ; une unité de `uses` correspond aussi à partir d’une partie ultérieure du nom (`SysU` → `System.SysUtils`).

Ce que l’IDE reprend de la liste (mesuré le 30.11.2026 avec un serveur de mesure dans Delphi 12 et 13) : elle affiche
les entrées par ordre alphabétique et ignore `sortText`, filtre pendant la frappe sur une partie du `label` (pas de
débuts de mots comme « TSL », pas de `filterText`) et ne redemande pas, même avec `isIncomplete`. Entrée ou Tab
valide ; espace, `.`, `;` et `(` ferment la liste sans valider, `commitCharacters` et `preselect` sont ignorés. Elle
insère `insertText`, sinon `label` ; `textEdit`, `command` et les snippets (`insertTextFormat` 2 arrive en texte brut)
sont ignorés. Pour les routines avec paramètres, elle ajoute elle-même les parenthèses et ouvre l’aide aux paramètres.
Elle applique `additionalTextEdits`, mais une colonne trop à droite, sans remplacer la plage et comme étape
d’annulation séparée. Mesuré en outre dans Delphi 12 :

- La colonne compte en octets UTF-8, pas en caractères : des caractères accentués (comme ö) avant la position sur la
  même ligne décalent l’insertion vers la gauche.
- Avec une tabulation avant la position, le décalage d’une colonne disparaît (l’IDE compte alors sans doute en
  colonnes de tabulation).
- En fin de ligne, l’IDE complète par une espace.
- Une insertion en colonne 0 coupe un mot placé sans indentation en début de ligne.
- Un `newText` sur plusieurs lignes ne fonctionne qu’avec CRLF ; un LF seul se perd. L’IDE indente elle-même la ligne
  suivante.
- Deux modifications sur une même ligne sont exécutées l’une après l’autre, sans décaler la seconde de la première.

Le serveur n’envoie donc `additionalTextEdits` que pour les symboles d’unités pas encore utilisées (à partir de deux
caractères saisis, comme dans le plugin ; le nom est suivi de « + unité », par exemple « + System.Classes ») :
l’unité devient la première entrée de la clause `uses` concernée (interface ou implementation selon le curseur),
avant le premier nom sans `{$IFDEF}` ouvert, insérée avant l’espace qui le précède, de sorte que le source reste
valide à cette position comme une colonne plus à droite. L’entrée `uses` est une étape d’annulation à part : pour
revenir à l’état d’avant l’acceptation, il faut trois étapes si un début de mot avait été saisi, sinon deux (d’abord
l’entrée `uses`, puis le nom inséré, puis le début de mot saisi revient ; sans caractère saisi, par exemple juste
après « . », la troisième n’existe pas). Aucune entrée de ce type n’est proposée si la section n’a pas encore de
clause `uses`, si le premier nom commence en colonne 0, s’il n’y a pas d’espace juste avant (par exemple
`uses{commentaire}A`) ou si sa ligne contient avant lui une tabulation ou un caractère hors ASCII (par exemple un
« ö » dans `{Größe}`) : l’insertion y tomberait au milieu du texte.

Vérifié dans Delphi 12 : l’acceptation ajoute l’unité dans toutes les formes citées (une unité par ligne, tout sur
une ligne, `uses` et la première unité sur une ligne), dans l’interface comme dans l’implémentation ; seule la
clause de la section concernée change. `uses System.SysUtils, System.Math;` devient
`uses  System.Classes,System.SysUtils, System.Math;` : l’IDE insère une colonne plus à droite, le résultat est
valide. Dans Delphi 13, le même comportement mesuré de l’IDE vaut pour les modifications supplémentaires ;
l’acceptation elle-même n’y a pas été revérifiée.

Le serveur lit le réglage « Add the unit to uses automatically » sous la clé `completion.autoUses` de
`settings.json`, sans redémarrage à partir de la liste suivante. S’il est désactivé, le serveur n’envoie aucune
entrée de ce type à un client RAD Studio.
Les entrées obsolètes n’apparaissent en gris qu’avec
`deprecated: true` (le bit 0x10000000 et `tags` ne changent rien) ; le serveur envoie le bit et `deprecated`. Seul
Delphi 13 envoie `completionItem/resolve` (à chaque sélection) ; aucune des deux versions n’affiche ni n’applique une
`documentation`, un `detail` ou une modification fournis à cet endroit, ni `labelDetails`. L’IDE n’envoie pas de
`locale` ; pour des textes comme « optional, Standard … » le serveur prend la langue de l’interface Windows, sauf si
`language` dans `settings.json` dit autre chose.

Version de Delphi : le serveur prend la version de l’IDE qui le lance (d’après `processId` dans `initialize`) dès avant ses données de projet, même si le .dproj a été enregistré en dernier par une autre version. Il ne garde dans l’index ni ne reprend d’un cache des unités d’une autre installation, sauf les dossiers que le projet nomme lui-même (comme le plugin, voir [Index et cache](index-cache.md#autres-installations-de-delphi)) ; dans les versions précédentes, Delphi 12 pouvait ainsi sauter dans les sources de Delphi 13, par exemple pour `TStringList`. Le corps d’une routine de bibliothèque pour definition et implementation vient du noyau commun, dans le plugin comme dans le serveur.

### Positions particulières

Ce qu’un client RAD Studio reçoit aux positions particulières de
[Utilisation › Ce que la liste propose](usage.md#ce-que-la-liste-propose) (mesuré le 1.12.2026 directement sur
`dpcc.LspServer.exe` avec l’échange d’initialisation de l’IDE, Win32 et Win64). Les entrées dont la modification remplace
seulement le mot au curseur par une ligne de texte arrivent en `insertText` ; l’IDE l’insère elle-même. Tout ce qui
demande une deuxième modification, des espaces réservés, une commande ou le remplacement de texte à gauche du mot
n’existe que dans les fenêtres de dpcc (modes Plugin et Server).

| Position | Réponse à RAD Studio |
|---|---|
| `case X of` avec un type énuméré | valeurs de l’énumération comme dans les fenêtres de dpcc |
| insérer toutes les valeurs ou les valeurs manquantes comme branches de `case` | seulement dans les fenêtres de dpcc (modèle sur plusieurs lignes) |
| énumération attendue (affectation, argument, comparaison) | valeurs de l’énumération comme dans les fenêtres de dpcc |
| constructeur d’ensemble `[…]` | valeurs de l’énumération ; le mode ensemble avec cases à cocher seulement dans les fenêtres de dpcc |
| attributs `[…]` avant une déclaration | noms sans le suffixe `Attribute` comme dans les fenêtres de dpcc |
| après `{$` | directives avec leur description, même quand « Afficher les mots réservés » (`Show Reserved Words`) est désactivé (nouveau ; avant seulement comme mots-clés sans description) |
| `{$IFDEF …}` etc. | symboles conditionnels comme dans les fenêtres de dpcc |
| `{$I …}`, `{$INCLUDE …}` | noms de fichiers (nouveau), kind 17 avec le dossier comme `detail` |
| `property … read` / `write` | champs et méthodes adaptés ; créer une nouvelle méthode d’accès seulement dans les fenêtres de dpcc |
| `inherited` | la méthode du même nom avec ses propres arguments en un seul texte, par exemple `DoIt(A, B)` (nouveau ; avant, elle manquait entièrement), suivie des autres méthodes des ancêtres |
| `raise`, `on E:` | classes d’exception, après `raise` avec appel du constructeur ; d’unités pas encore utilisées avec « + unité » quand la section a déjà une clause `uses` |
| `procedure` / `function` dans le corps d’une classe (redéfinir) | seulement dans les fenêtres de dpcc (corps dans la partie implementation) |
| ligne vide d’une classe avec interface | seulement dans les fenêtres de dpcc (déclaration et corps) |
| type de référence de méthode attendu | méthodes adaptées ; « Nouvelle méthode … » et le squelette d’une méthode anonyme seulement dans les fenêtres de dpcc (modifications supplémentaires ou espaces réservés) |
| modèles postfixes | seulement dans les fenêtres de dpcc (ils remplacent l’expression avant le point) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | noms de champs et de paramètres (nouveau) |
| `uses` après un espace de noms (`uses System.`, `System.Sy`) | les unités qui commencent ainsi, chacune avec seulement le reste du nom (`SysUtils`, `Generics.Collections`), car l’IDE ne remplace que le mot au curseur après le point (nouveau ; avant, le nom complet) |
| après `<` d’un type générique | arguments de type comme dans les fenêtres de dpcc |
| position du nom d’une déclaration | suggestions de noms (nouveau), avec le type comme `detail` |
| bloc `///` | « Synchronize parameters » seulement dans les fenêtres de dpcc (plusieurs modifications) |
| nom déclaré dans plusieurs unités | la variante que choisit le compilateur ; les autres (insérées avec leur unité, par exemple `System.Classes.TList`) seulement dans les fenêtres de dpcc |

Pas revérifié dans l’IDE : si son client LSP demande la liste dans une directive et dans une chaîne, et si elle
ajoute ses propres parenthèses après `DoIt(A, B)`.

## Profils de client

À `initialize`, le serveur classe chaque client dans l’un de trois profils, d’après `clientInfo.name` (sans les
espaces en bordure, majuscules et minuscules indifférentes). Ce qu’un client tiers ne déclare pas explicitement est
considéré comme non pris en charge.

| Profil | Client | Ce qu’il reçoit |
|---|---|---|
| RadStudio | `RAD Studio` | la forme de DelphiLSP (figée, voir plus haut), aucune notification propre ; `-32800` à la limite de temps, `-32801` quand le document a changé |
| DpccPlugin | `dpcc` (le plugin) | tout comme avant : progression (`window/workDoneProgress/create`, `$/progress`), `dpcc/noTarget`, `dpcc/ideMembersWanted`, `experimental.dpcc` dans les capabilities ; `-32800` à la limite de temps, `-32801` quand le document a changé |
| Generic | tout autre (VS Code, Neovim, Helix …) | du LSP standard selon les capacités déclarées : `positionEncoding: "utf-16"` dans les capabilities (dpcc ne propose pas UTF-8) ; progression seulement avec `window.workDoneProgress: true`, sinon elle va au journal ; à la limite de temps une réponse vide au lieu d’une erreur (completion `{"isIncomplete": true, "items": []}`, `completionItem/resolve` l’élément inchangé, sinon `null`) ; `-32801` seulement pour les méthodes de `general.staleRequestSupport.retryOnContentModified`, sinon la même réponse vide |

Un client tiers active les messages propres par un opt-in dans `initializationOptions` :

```json
"initializationOptions": { "dpccExtensions": true }
```

Un client du profil Generic reçoit alors aussi `dpcc/noTarget` (la raison avant une réponse vide à `definition` ou
`declaration`), `dpcc/ideMembersWanted` et les méthodes propres sous `experimental.dpcc`. Seul le booléen `true`
compte. Le profil figure au journal (`Client-Profil: …`) ; dpcc n’en envoie rien à des tiers.

## Voir aussi

- [Réglages › Mode de fonctionnement](settings.md#mode-de-fonctionnement)
- [Architecture](architecture.md) : serveur, index et parcours d’une requête
- [Index et cache](index-cache.md)
