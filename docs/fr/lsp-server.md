[Deutsch](../de/lsp-server.md) | [English](../en/lsp-server.md) | Français

# Serveur LSP (dpcc.LspServer.exe)

[Vue d’ensemble](index.md) › Serveur LSP

`dpcc.LspServer.exe` est dpcc sous forme de serveur de langage autonome. Il parle le Language Server Protocol sur
stdin/stdout. À l’intérieur tourne le même serveur que dans le plugin (index, complétion, survol, aide aux
paramètres, cibles de saut) ; s’y ajoute la vue structure (`textDocument/documentSymbol`).

Il y a deux façons de l’utiliser :

- **Dans l’IDE Delphi :** dans le [mode Server](#mode-server), le plugin lance lui-même l’EXE comme processus séparé
  et affiche la liste, l’infobulle et l’aide aux paramètres de dpcc comme dans le mode Plugin.
- **Dans d’autres éditeurs :** comme serveur LSP sur stdio (voir [Autres éditeurs](#autres-éditeurs)).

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
fichier ou au-dessus (lequel s’il y en a plusieurs : voir
[Trouver le fichier de projet](#trouver-le-fichier-de-projet)).

## Service de connaissances pour d’autres plugins

Étape 1, non publiée. dpcc transmet les connaissances de son index aux autres plugins de l’IDE 32 bits, sans messages
ni actions de code propres (option « Offer knowledge to other plugins », valeur de registre `KnowledgeService`,
activée par défaut ; voir [Réglages](settings.md#ide)).

- Plugin : le composant `DpccKnowledgeService` sous `Application` offre l’interface `IDpccKnowledge1`
  (`{DA1D5481-C0F5-4ACB-AF0C-8D80D154BBA2}`, unité `dpcc.Knowledge.Contract`, RTL seulement). Un autre plugin le trouve
  avec `Application.FindComponent('DpccKnowledgeService')` et `Supports`, ne l’appelle que dans le thread principal et
  ne garde l’interface que pendant un appel. `DeclaringUnits(Fichier, Nom, AttenteMs, out Texte)` attend au plus
  250 ms et renvoie `1` (prêt), `0` (redemander plus tard) ou `-1` (rien).
- Texte : une ligne par unité, colonnes séparées par des tabulations : unité, origine (`P` projet, `S` chemin de
  recherche, `L` bibliothèque, `I` package de l’IDE), genre, utilisation, forme courte (`1`/`0`), nom court. Une
  première ligne `#indexing` indique que l’index est encore en construction.
- Serveur : la requête `dpcc/declaringUnits` avec `{"textDocument":{"uri":…},"name":"TStringList"}` répond avec
  `available`, `indexing`, `generation`, `total` et `units` (`unit`, `origin`, `kind`, `usage`, `shortForm`,
  `shortName`). Elle n’attend jamais l’index. Elle n’apparaît sous `experimental.dpcc` que pour le plugin ; les
  clients étrangers ne l’y voient pas, même avec `dpccExtensions`.
- Ordre : projet avant chemin de recherche avant bibliothèque avant package de l’IDE, puis portée dans les espaces de
  noms d’unité du projet, puis type avant routine avant variable avant constante, puis utilisation, puis nom. L’unité
  qui demande est exclue.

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
| Generic | tout autre (VS Code, Neovim, Helix …) | du LSP standard selon les capacités déclarées : `positionEncoding: "utf-16"` dans les capabilities (dpcc ne propose pas UTF-8) ; progression seulement avec `window.workDoneProgress: true`, sinon elle va au journal ; à la limite de temps une réponse vide au lieu d’une erreur (completion `{"isIncomplete": true, "items": []}`, `completionItem/resolve` l’élément inchangé, sinon `null`) ; `-32801` seulement pour les méthodes de `general.staleRequestSupport.retryOnContentModified`, sinon la même réponse vide ; avertissements et erreurs du serveur sous forme de `window/logMessage` (voir [Autres éditeurs](#messages-du-serveur)) |

Un client tiers active les messages propres par un opt-in dans `initializationOptions` :

```json
"initializationOptions": { "dpccExtensions": true }
```

Un client du profil Generic reçoit alors aussi `dpcc/noTarget` (la raison avant une réponse vide à `definition` ou
`declaration`), `dpcc/ideMembersWanted`, les méthodes propres sous `experimental.dpcc` et, dans le survol, le complément
`dpcc` (genre, unité, déclaration, emplacement avec chemin de fichier). Sans l’opt-in, la réponse au survol ne contient
que `contents`. Seul le booléen `true` compte. Le profil figure au journal (`Client-Profil: …`) ; dpcc n’en envoie rien
à des tiers.

## Autres éditeurs

Tout éditeur doté d’un client LSP peut démarrer `dpcc.LspServer.exe` sur stdio. C’est vérifié avec VS Code 1.150 au
moyen de l’extension du dossier `Clients/vscode`. Les autres éditeurs (Neovim, Helix, Sublime Text …) n’ont pas été
mesurés ; des modèles pour huit éditeurs se trouvent dans [Configurer d’autres éditeurs](editors.md). Le serveur
fonctionne sous Windows.

dpcc est un complément destiné aux utilisateurs de Delphi disposant d’une licence. Il ne remplace pas Delphi : le
compilateur, la RTL et la VCL proviennent de votre propre installation de Delphi sous licence (Delphi 12 ou 13, y
compris l’édition Community) ; dpcc n’en fournit aucun. dpcc n’est pas un produit d’Embarcadero ; Delphi et RAD Studio
sont des marques d’Embarcadero Technologies.

Les sections suivantes ne valent que pour ces éditeurs. Rien ne change pour le plugin de l’IDE dans Delphi 12 et 13 :
le projet, la version de Delphi et les chemins y viennent de l’IDE (voir
[Données de projet de l’IDE](#données-de-projet-de-lide)).

### Ce que le client règle

| Indication | Valeur |
|---|---|
| Commande | le chemin complet de `dpcc.LspServer.exe`. Aucun paramètre n’est obligatoire ; le serveur ignore un `--stdio` ajouté. |
| Paramètres | recommandé : `--cache-root <dossier>`, pour que l’éditeur ait son propre [stockage](#stockage) |
| Fichiers | `.pas`, `.dpr`, `.dpk`, `.inc` |
| `clientInfo.name` | au choix, sauf `RAD Studio` et `dpcc` (voir [Profils de client](#profils-de-client)) |
| `initializationOptions` | pas nécessaire ; `{"dpccExtensions": true}` active les messages propres à dpcc, `settings.dpcc` transmet des réglages (voir [Réglages de l’éditeur](#réglages-de-léditeur)) |
| Positions | UTF-16 |

Le client n’a pas à nommer de projet : le serveur prend le `.dproj` du dossier de l’espace de travail ; si ce
dossier n’a pas de projet ou si le client n’en déclare aucun, celui du dossier du fichier ouvert ou d’un dossier
au-dessus (voir [Trouver le fichier de projet](#trouver-le-fichier-de-projet)) ;
un dossier sans `.dproj` peut être décrit dans `dpcc.json` (voir [Dossiers sans .dproj](#dossiers-sans-dproj)). Il
lit la bibliothèque (RTL, VCL, FireDAC …) dans la version de Delphi installée qui correspond au `.dproj` ; voir
[Version de Delphi et installation](#version-de-delphi-et-installation) et
[Index et cache](index-cache.md#contenu-de-lindex). Il la charge en arrière-plan après le démarrage. D’ici là, les
réponses sont vides ou incomplètes, et la première liste peut prendre plus de dix secondes lors de la première
exécution.

### Réglages de l’éditeur

Un client étranger peut envoyer au serveur des réglages dans la section `dpcc`. Les mêmes clés que dans
`%APPDATA%\dpcc\settings.json` s’appliquent (voir [Index et cache](index-cache.md#fichiers-de-réglages-du-serveur)),
plus `projectFile`, qui n’agit que depuis là. Les clés de `dpcc.json` sont sans effet depuis là.

| Voie | Quand |
|---|---|
| `initializationOptions.settings.dpcc` dans `initialize` | au démarrage, avant le premier chargement des projets |
| `settings.dpcc` dans `workspace/didChangeConfiguration` | quand l’éditeur envoie ainsi des réglages modifiés |
| réponse à `workspace/configuration` | seulement si le client déclare `workspace.configuration` : le serveur demande lui-même, par dossier de l’espace de travail (`scopeUri`, section `dpcc`) |

Le serveur demande après `initialized`, après chaque `workspace/didChangeConfiguration` (même sans contenu) et pour
les nouveaux dossiers de `workspace/didChangeWorkspaceFolders`. Si le client déclare en plus
`workspace.didChangeConfiguration.dynamicRegistration`, le serveur inscrit une fois cette notification par
`client/registerCapability` (section `dpcc`) ; il apprend ainsi les modifications sans que l’éditeur doive être
configuré pour cela.

Le serveur n’attend jamais la réponse : les dossiers se chargent aussitôt avec ce qui est déjà là, et la réponse
s’applique dès qu’elle arrive. Si elle ne change rien, rien n’est rechargé. `null` et les objets vides dans la
réponse comptent comme non définis. En cas de réponse d’erreur, de `null` au lieu de la liste ou d’un nombre
d’éléments erroné, les autres niveaux restent en vigueur ; le journal le signale par une ligne d’information.

Ordre par dossier de l’espace de travail, le dernier l’emporte :

1. `settings.json`
2. `initializationOptions` ou le contenu de `workspace/didChangeConfiguration` (vaut pour tous les dossiers)
3. la réponse à `workspace/configuration` pour le dossier (pour des dossiers imbriqués, le plus intérieur), sinon la
   réponse sans `scopeUri` (si l’éditeur ne déclare aucun dossier)

`dpcc.json` se tient à côté de ces niveaux : ses clés n’y existent pas. Tant que le serveur va chercher lui-même les
réglages, un `workspace/didChangeConfiguration` sans contenu n’efface pas les valeurs de `initializationOptions`.
Pour que le premier chargement soit déjà juste, par exemple `projectFile` avec plusieurs `.dproj`, un client envoie
de préférence aussi les valeurs dans `initializationOptions.settings.dpcc` ; sinon le serveur charge d’abord le
premier `.dproj` et change dès que la réponse arrive :

```json
"initializationOptions": {
  "settings": {
    "dpcc": { "projectFile": "Source\\Clients.dproj", "delphiVersion": "13" }
  }
}
```

Le serveur n’interroge jamais le plugin ni RAD Studio.

### Trouver le fichier de projet

Pour chaque dossier de l’espace de travail, le serveur cherche le fichier de projet dans cet ordre ; la première
étape qui fournit un fichier s’applique :

| Étape | Source | Détails |
|---|---|---|
| 1 | `projectFile` des [réglages de l’éditeur](#réglages-de-léditeur) | relatif au dossier de l’espace de travail ou absolu ; seulement un `.dproj`, pas de `.groupproj`. Si le fichier manque ou n’est pas un `.dproj`, le journal porte un avertissement (« projectFile nicht gefunden: … », introuvable, ou « projectFile ist keine .dproj und wird übergangen: … », pas un .dproj, ignoré) et la recherche continue. Dans `settings.json` et `dpcc.json`, `projectFile` est sans effet. |
| 2 | `project` de `dpcc.json` | relatif au dossier de l’espace de travail. Si le fichier manque, le journal avertit (« Projektdatei nicht gefunden: … », fichier de projet introuvable) ; la recherche s’arrête alors sans `.dproj`. |
| 3 | le seul `.dproj` du dossier | Les sous-dossiers ne comptent pas. |
| 4 | avec plusieurs `.dproj`, le choix mémorisé, sinon le premier par ordre alphabétique | avec une question ou un avertissement, voir plus bas |
| 5 | aucun `.dproj` | S’il existe une [description de projet dans `dpcc.json`](#dossiers-sans-dproj), elle s’applique ; sinon le dossier n’a pas de projet. |

Si un dossier déclaré de l’espace de travail n’a pas de projet après ces étapes, et que ni `projectFile` ni
`project` ne nomme de fichier, un fichier ouvert dans ce dossier reçoit son projet comme avec un client sans espace
de travail : le dossier le plus proche contenant un `.dproj` ou un `.groupproj`, à partir du dossier du fichier en
remontant, sans limite. Ce dossier peut se trouver sous le dossier déclaré (le client déclare la racine du dépôt,
comme Helix ou VS Code, et le projet est dans un sous-dossier) ou au-dessus (le client déclare le dossier du
fichier, comme NppLspClient sans « Folder as Workspace »). Les mêmes étapes s’appliquent à ce dossier dérivé, donc
avec plusieurs `.dproj` la question ou l’avertissement ; deux projets dans deux sous-dossiers reçoivent chacun
leurs fichiers. Le journal indique le chemin (« Arbeitsbereichsordner … ohne Projekt; Ordner mit Projekt aus der
geöffneten Datei abgeleitet: … », dossier de l’espace de travail sans projet, dossier avec projet dérivé du
fichier ouvert). S’il n’existe pas de tel dossier, le fichier reste au dossier déclaré sans projet. Quand le
dernier fichier ouvert d’un dossier dérivé est fermé, ce dossier disparaît ; si le dossier déclaré reçoit plus tard
un projet (par exemple par `projectFile`), le dossier dérivé disparaît à la prochaine ouverture ou fermeture d’un
fichier. Un fichier hors de tous les dossiers déclarés reçoit son projet de la même façon. Un dossier déclaré avec
projet garde en revanche tous les fichiers sous lui, même si un autre `.dproj` est plus proche du fichier. Rien ne
change pour le plugin et RAD Studio.

Avec plusieurs `.dproj`, le serveur charge aussitôt le premier par ordre alphabétique et n’attend pas l’utilisateur.
Si le client déclare `window.showMessage` dans ses capacités, le serveur pose une fois par dossier et par session une
question par `window/showMessageRequest`, avec une réponse par `.dproj` :

> dpcc: The folder … contains 3 project files, A.dproj is loaded. Which project should dpcc use for this folder? The
> choice is remembered; the "projectFile" setting fixes it.

Si le serveur récupère les réglages par `workspace/configuration`, la question et l’avertissement attendent la
première réponse pour le dossier. Si elle indique `projectFile`, les deux sont abandonnés. Si aucune réponse ne
vient, ils apparaissent dès qu’un fichier est ouvert ou modifié après dix secondes.

Si l’utilisateur choisit un autre fichier, le dossier se recharge. Si `projectFile` ou `project` fixe entre-temps le
projet, le choix est seulement mémorisé et ce fichier reste. Le choix est enregistré dans `projektauswahl.json`
dans le [stockage](#stockage) et vaut aussi après un redémarrage ; tant que le fichier existe encore, le serveur ne
redemande pas. Sans `window.showMessage`, le serveur ne pose pas de question mais écrit un avertissement dans le
journal, qui parvient aussi au client sous forme de `window/logMessage` : « 3 Projektdateien in …; gewählt A.dproj
(die erste nach dem Alphabet). Eine andere wählt "projectFile" in den Einstellungen des Editors oder "project" in
dpcc.json » (3 fichiers de projet dans … ; choisi A.dproj, le premier par ordre alphabétique ; `projectFile` dans
les réglages de l’éditeur ou `project` dans `dpcc.json` en choisit un autre).

### Dossiers sans .dproj

Si un dossier de l’espace de travail n’a pas de `.dproj` valide (aucun trouvé, ou illisible), `dpcc.json` peut
décrire le projet :

| Clé | Contenu | En son absence |
|---|---|---|
| `searchPaths` | liste de dossiers contenant des unités du projet | seulement le dossier lui-même |
| `defines` | liste de symboles conditionnels, tels qu’ils figurent sinon dans les options du projet | aucun |
| `namespaces` | liste des espaces de noms qui servent à résoudre les noms d’unités sans préfixe | les valeurs d’une nouvelle application VCL : `Winapi`, `System.Win`, `Data.Win`, `System`, `Xml`, `Data`, `Vcl`, `Vcl.Imaging`, `Vcl.Shell` |
| `libraryPaths` | liste de chemins de bibliothèque supplémentaires, après ceux de l’installation | seulement ceux de l’installation |
| `platform` | plateforme | `Win32` |
| `config` | configuration | `Debug` |
| `minDelphiVersion` | version de Delphi souhaitée (voir [Version de Delphi et installation](#version-de-delphi-et-installation)) | l’installation la plus récente |

La description s’applique dès que l’une des clés `searchPaths`, `defines`, `namespaces` ou `libraryPaths` est
présente, même sous forme de liste vide (`"defines": []`). Le dossier lui-même est toujours le premier chemin de
recherche.

Les chemins sont relatifs au dossier qui contient le `dpcc.json`. Les chemins absolus n’ont pas leur place dans
`dpcc.json`, car le fichier vaut pour toute l’équipe : le serveur les retire avec un avertissement. Sont permis
`$(BDS)` (dossier de l’installation choisie), `$(Platform)`, `$(Config)` et les variables d’environnement sous la
forme `%NAME%`. Si une référence reste ouverte, par exemple `$(BDS)` sans installation, le serveur ignore le chemin
avec un avertissement ; un dossier manquant figure aussi comme avertissement dans le journal.

```json
{
  "searchPaths": ["Source", "Source\\Common", "..\\Shared"],
  "defines": ["USE_LOGGING"],
  "namespaces": ["System", "Vcl", "Winapi", "Data"],
  "libraryPaths": ["ThirdParty\\$(Platform)"],
  "platform": "Win64",
  "config": "Release",
  "minDelphiVersion": "12"
}
```

Limites :

- La description ne vaut que pour les éditeurs étrangers. Le plugin et RAD Studio l’ignorent (une ligne
  d’information dans le journal le dit) ; les données de projet y viennent de l’IDE.
- Avec un `.dproj` valide, elle est sans effet ; le journal nomme le `.dproj` qui s’applique.
- À ne pas confondre avec `index.searchPaths` et `index.libraryPaths` dans `settings.json` : ces clés plus anciennes
  n’ont plus d’effet.

### Version de Delphi et installation

La bibliothèque (RTL, VCL …) vient d’une version de Delphi installée. Le serveur choisit :

| Cas | Installation choisie |
|---|---|
| avec un `.dproj` | `delphiVersion` si elle est installée ; sinon celle qui correspond à la `ProjectVersion` du `.dproj`, sinon la suivante plus récente, sinon la plus récente |
| sans `.dproj`, avec une [description de projet](#dossiers-sans-dproj) | `delphiVersion` si elle est installée ; sinon la première à partir de `minDelphiVersion` de `dpcc.json`, sinon la plus récente |

`delphiVersion` se règle dans `settings.json` ou dans les [réglages de l’éditeur](#réglages-de-léditeur) ; l’éditeur
l’emporte. Dans `dpcc.json`, la clé est sans effet. Valeurs : `"13"` ou `"37.0"` pour Delphi 13, `"12"` ou `"23.0"`
pour Delphi 12, de même pour les versions plus anciennes. Si la version réglée n’est pas installée, le journal
avertit (« delphiVersion … ist nicht installiert; automatisch gewählt: … », non installée, choisie automatiquement) et
le choix se fait comme sans réglage. Le serveur compare les versions selon leur numéro.

Aucune installation trouvée : si le serveur ne trouve aucune installation de Delphi, RTL et VCL manquent ; seul ce qui
figure dans le projet est complété. La version ne fixe alors que `CompilerVersion` et les symboles `VERxxx` pour `{$IF}`
et `{$IFDEF}` (`delphiVersion`, sinon celle qui correspond au projet, sinon la plus récente connue). Le réglage
`rtlSourcePath` y remédie :

- Il nomme le dossier `source` de votre propre installation de Delphi sous licence, si le serveur ne la trouve pas de
  lui-même (par exemple sur un autre lecteur ou un partage réseau). Ce dossier et ses sous-dossiers (au plus 4000)
  comptent comme bibliothèque. dpcc ne fournit aucune source d’Embarcadero ; selon la licence d’Embarcadero, elles ne
  doivent pas être transmises à des tiers.
- Le chemin est absolu ; les variables d’environnement sous la forme `%NAME%` sont permises. Si le dossier manque, le
  journal avertit.
- Il se règle dans `settings.json` ou dans les réglages de l’éditeur (l’éditeur l’emporte), pas dans `dpcc.json`.
- Il ne s’applique que si aucune installation n’est trouvée ; sinon il reste inutilisé (ligne d’information dans le
  journal).

```json
{ "rtlSourcePath": "E:\\Embarcadero\\Studio\\37.0\\source" }
```

Sans installation et sans `rtlSourcePath` utilisable, le serveur envoie à un éditeur étranger un avertissement par
`window/showMessage` exactement une fois par session, même avec plusieurs dossiers :

> dpcc: no Delphi installation found. Without it RTL and VCL (e.g. TStringList) are missing and only what the project
> contains is completed; the "rtlSourcePath" setting with the source folder of your own Delphi installation adds
> them.

Le plugin et RAD Studio ne reçoivent jamais ce message.

### Ce que reçoit un client étranger

Le serveur suit les capacités que le client déclare dans `initialize`. Les chemins du tableau se trouvent sous
`capabilities`.

| Le client déclare | Le serveur envoie |
|---|---|
| `textDocument.documentSymbol.hierarchicalDocumentSymbolSupport` | la structure en arbre (`DocumentSymbol[]`), sinon à plat en `SymbolInformation[]` avec `containerName`. Le nom vient sans signature ni type ; ils sont dans `detail`. |
| `textDocument.signatureHelp.signatureInformation.parameterInformation.labelOffsetSupport` | les paramètres comme plage dans le libellé de la signature, sinon comme texte |
| `markdown` dans `textDocument.signatureHelp.signatureInformation.documentationFormat` | la documentation de l’aide aux paramètres en Markdown, sinon en texte brut |
| `textDocument.completion.completionItem.labelDetailsSupport` | `labelDetails` : `(…)` après les routines à paramètres, à droite le type, ou `+ Unit` pour les éléments qui ajoutent leur unité à la clause uses |
| `textDocument.completion.completionItem.insertReplaceSupport` | un `InsertReplaceEdit` quand la plage de texte d’un élément se termine au curseur au milieu d’un mot : `insert` jusqu’au curseur, `replace` jusqu’à la fin du mot |
| `textDocument.completion.completionItemKind.valueSet` | seulement les genres qu’il contient. Sans `valueSet`, seulement les genres 1 à 18 ; une valeur d’énumération devient alors `Enum`, une constante `Value`, un record `Class`, un événement `Property`, un opérateur `Function`. |
| `textDocument.completion.completionItem.tagSupport` | `tags` (`1` pour les éléments obsolètes), sinon aucun ; avec `deprecatedSupport`, alors `deprecated: true` |
| `markdown` dans `textDocument.hover.contentFormat` | le survol en Markdown, sinon en texte brut (`MarkupContent` avec `kind` `plaintext`) |
| `textDocument.documentSymbol.symbolKind.valueSet` | seulement les genres qu’il contient. Sans `valueSet`, seulement les genres 1 à 18 ; un record devient alors `Class`, un opérateur `Function`. |
| `textDocument.completion.completionItem.snippetSupport` | les éléments à emplacements comme snippet (`insertTextFormat` 2), par exemple les modèles postfix. `$`, `}` et `\` du texte source y sont échappés. |
| `window.workDoneProgress` | la progression de l’index (`$/progress`) |
| `window.showMessage` | avec plusieurs `.dproj`, une question par `window/showMessageRequest`, sinon un avertissement dans le journal (voir [Trouver le fichier de projet](#trouver-le-fichier-de-projet)) |
| `workspace.configuration` | Le serveur va chercher lui-même les réglages par `workspace/configuration` (voir [Réglages de l’éditeur](#réglages-de-léditeur)). |
| `workspace.didChangeConfiguration.dynamicRegistration` | avec `workspace.configuration` : le serveur inscrit `workspace/didChangeConfiguration` pour la section `dpcc` auprès du client. |

Pour tout client étranger :

- La liste s’ouvre après `.`, `$`, `%`, `<`, `"` et `'`. Après une apostrophe ouvrante viennent les propositions
  pour la chaîne, par exemple les noms de champs dans `FieldByName('`. Après une apostrophe fermante, la réponse est
  vide.
- L’aide aux paramètres s’ouvre après `(` et `,`.
- Une liste compte au plus 1000 éléments. S’il y en a davantage, la réponse porte `isIncomplete: true`, et le client
  redemande pendant que l’utilisateur continue à taper. VS Code le fait de lui-même.
- Les cibles de saut dans un document ouvert portent l’URI dans la graphie avec laquelle le client l’a ouvert.
- `filterText` suit le mot tapé : un élément qui ne fait que contenir le texte tapé reçoit ce texte dans la casse
  tapée, suivi du reste de son nom. Pour `Lower`, il vaut `LowerCaseFileName` pour `AnsiLowerCaseFileName`. Si le
  nom se termine par le texte tapé, le nom lui-même suit (`Lower bsrLower`) : seul un nom identique au texte tapé
  compte comme correspondance complète. Un nom qui ne commence autrement que par la casse reçoit la casse tapée. Ainsi l’éditeur évalue tous les éléments de la
  même façon, et l’ordre du serveur (`sortText`) s’applique.

### Messages du serveur

Les avertissements et les erreurs figurent dans le journal de l’EXE (voir [Stockage](#stockage)). À partir de
`initialize`, le serveur les envoie en plus à un client étranger sous forme de `window/logMessage` (`type` 2 pour les
avertissements, 1 pour les erreurs). Les textes sont en allemand. Avec `--log-level error`, seules les erreurs sont
envoyées ; `--no-log` ne coupe que le fichier. Le plugin et RAD Studio ne reçoivent pas cette notification.

Deux messages s’adressent directement à l’utilisateur : la question en cas de plusieurs `.dproj`
(`window/showMessageRequest`, voir [Trouver le fichier de projet](#trouver-le-fichier-de-projet)) et, une fois par
session, l’avertissement sans installation de Delphi (`window/showMessage`, voir
[Version de Delphi et installation](#version-de-delphi-et-installation)). Leurs textes suivent `language` des
réglages, sinon la langue de l’éditeur (`locale` dans `initialize`), sinon l’anglais ; ils n’existent qu’en
allemand et en anglais.

### VS Code

Le dossier `Clients/vscode` contient une extension qui démarre le serveur et le lie à `.pas`, `.dpr`, `.dpk` et
`.inc`. C’est une première version pour les essais : sans coloration syntaxique propre et absente du Marketplace.
`npm run package` y construit deux paquets dans `installer\Output` : `dpcc.VSCode-<version>-win32-x64.vsix` avec le
serveur 64 bits et `dpcc.VSCode-<version>.vsix` sans serveur, pour lequel le chemin se saisit dans
`dpcc.server.path`. Un paquet s’installe avec « Extensions : Installer à partir d’un VSIX… ».

| Réglage | Signification |
|---|---|
| `dpcc.server.path` | chemin complet de `dpcc.LspServer.exe` ; vide : `server\dpcc.LspServer.exe` dans le dossier de l’extension |
| `dpcc.trace.server` | `messages` ou `verbose` : le niveau de détail de la trace du protocole. Elle apparaît dans le canal de sortie « dpcc » dès que le niveau de journal de ce canal est réglé sur Trace. |
| `dpcc.projectFile` | fichier de projet du dossier, relatif à celui-ci ou absolu (voir [Trouver le fichier de projet](#trouver-le-fichier-de-projet)) ; sans valeur par défaut |
| `dpcc.delphiVersion` | version de Delphi, par exemple `13` (voir [Version de Delphi et installation](#version-de-delphi-et-installation)) ; sans valeur par défaut |
| `dpcc.rtlSourcePath` | dossier `source` de votre propre installation de Delphi, au cas où elle ne serait pas trouvée ; sans valeur par défaut |

Le serveur va chercher les trois derniers par dossier via `workspace/configuration` (voir
[Réglages de l’éditeur](#réglages-de-léditeur)).

La commande « dpcc: Choisir le projet » liste les `.dproj` des dossiers de l’espace de travail, y compris ceux des
sous-dossiers, et inscrit celui qui est choisi dans `dpcc.projectFile` de son dossier (`.vscode/settings.json`). Le
serveur charge ensuite le projet sans redémarrage. L’entrée « Laisser le serveur choisir » supprime le réglage.

La commande « dpcc: Redémarrer le serveur de langage » redémarre le serveur. L’extension place le stockage du
serveur dans son propre dossier de stockage, séparé de celui du plugin. VS Code écrit les avertissements et les
erreurs du serveur dans le canal de sortie « dpcc ». `Clients/vscode/README.md` décrit la construction et l’essai.

Si le serveur s’arrête sans avoir été stoppé, l’extension le redémarre et le signale. Après le cinquième arrêt en
trois minutes, il reste arrêté ; le message propose alors « Redémarrer le serveur de langage ». Chacun de ces
messages a le bouton « Ouvrir le journal », qui ouvre le journal du serveur arrêté. Le serveur l’écrit sous le
dossier de stockage de l’extension, dans `cache\Logs\LspServer\lsp-<date>-<numéro de processus>.log`. Le canal de
sortie « dpcc » nomme le fichier après chaque démarrage, et la commande « dpcc: Ouvrir le journal du serveur de
langage » ouvre le journal du serveur de cette fenêtre.

Si l’extension DelphiLSP (`EmbarcaderoTechnologies.delphilsp`) ou OmniPascal (`Wosi.omnipascal`) est activée à côté
de dpcc, deux serveurs de langage répondent, et les propositions, les info-bulles et les cibles de saut peuvent
apparaître en double. L’extension affiche alors un message, une fois par fenêtre, et écrit une ligne dans le canal
de sortie « dpcc ». Elle ne désactive rien : désactiver l’une des deux dans la vue Extensions, par exemple pour
l’espace de travail seulement. « Afficher l'extension » dans le message ouvre cette vue avec l’autre extension,
« Ne plus afficher » met fin au message pour cette extension ; la ligne dans le canal de sortie reste.

### Encore ouvert

- Les modèles de [Configurer d’autres éditeurs](editors.md) n’ont été essayés dans aucun de ces éditeurs.
- La recherche du fichier de projet, la question en cas de plusieurs `.dproj`, la description de projet dans
  `dpcc.json`, `rtlSourcePath` et le message sans installation ne sont vérifiés jusqu’ici que par des tests
  automatiques qui parlent au serveur par des flux, pas dans un vrai éditeur. La récupération des réglages par
  `workspace/configuration` et `projectFile` avec deux `.dproj` ont en plus été essayés dans VS Code, de même que
  le changement de projet dans une fenêtre ouverte par la commande « dpcc: Choisir le projet ».
- Non vérifié : la question et l’avertissement pour les dossiers ajoutés plus tard par
  `workspace/didChangeWorkspaceFolders` ; les dossiers d’espace de travail imbriqués seulement dans des tests
  unitaires.
- Le message sur une deuxième extension Delphi est vérifié avec un substitut vide qui ne porte que l’identifiant
  d’OmniPascal, pas avec les vraies extensions DelphiLSP et OmniPascal.
- Les deux paquets sont installés et essayés dans une copie de test de VS Code, pas dans un VS Code avec un profil
  d’utilisateur ni sur un second ordinateur. Le redémarrage est vérifié avec un serveur arrêté de l’extérieur, pas
  avec un plantage du serveur lui-même.

## Voir aussi

- [Réglages › Mode de fonctionnement](settings.md#mode-de-fonctionnement)
- [Architecture](architecture.md) : serveur, index et parcours d’une requête
- [Index et cache](index-cache.md)
