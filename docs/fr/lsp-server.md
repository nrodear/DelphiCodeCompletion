[Deutsch](../de/lsp-server.md) | [English](../en/lsp-server.md) | Français

# Serveur LSP (dpcc.LspServer.exe)

[Vue d’ensemble](index.md) › Serveur LSP

> **État au 4 décembre 2026 – nouvelle signification du mode Server :** le plugin démarre lui-même
> `dpcc.LspServer.exe` comme processus enfant, parle avec lui le Language Server Protocol et affiche les fenêtres
> de dpcc (liste, infobulle, aide aux paramètres) comme dans le mode Plugin. Le serveur ne remplace plus
> `DelphiLSP.exe` : la redirection n'existe plus ; dans Delphi 12, DelphiLSP continue de tourner à côté, dans
> Delphi 13, dpcc est le fournisseur Code Insight. Le serveur garde son propre dossier
> `%LOCALAPPDATA%\dpcc.LspServer` (cache d'index, journaux) ; « Reconstruire l'index » reconstruit cet index dans
> le mode Server. Si l'EXE manque, c'est le serveur de langage intégré du plugin qui travaille. Le serveur se
> termine avec le déchargement du plugin et à la fermeture de l'IDE. Les sections suivantes décrivent encore la
> redirection de `DelphiLSP.exe` ; sur ce point, elles sont dépassées et seront révisées.

`dpcc.LspServer.exe` est dpcc sous forme de serveur de langage autonome. Il parle le Language Server Protocol sur
stdin/stdout et remplace `DelphiLSP.exe` dans l’IDE Delphi. À l’intérieur tourne le même serveur que dans le plugin
(index, complétion, survol, aide aux paramètres, cibles de saut) ; s’y ajoutent la vue structure et le format attendu
par l’IDE.

C’est le plugin qui l’intègre à l’IDE : dans le [mode Server](#mode-server). Le serveur intégré du plugin (mode
Plugin) et l’EXE ne fonctionnent jamais en même temps.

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
(pour les clients autres que RAD Studio aussi `textDocument/implementation`). Il n’y a pas de diagnostics de code (Error Insight reste vide) ni de transmission à
DelphiLSP.

## Appel

```
dpcc.LspServer.exe [--cache-root <dossier>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Les autres paramètres sont ignorés. Le serveur répond tout de suite à `initialize` et charge projet et index en
arrière-plan ; tant que l’index n’est pas prêt, les réponses sont vides ou incomplètes au lieu de l’attendre. Il se
termine après `exit` (notification ou requête avec id), à la fin de l’entrée ou quand le processus indiqué par
`processId` dans `initialize` se termine. Le dossier de travail ne joue aucun rôle.

L’EXE existe en Win32 et Win64 ; les deux servent Delphi 12 et Delphi 13. Elle ne dépend d’aucune BPL. L’IDE 32 bits
lance aussi l’EXE 64 bits.

## Mode Server

Dans le mode Server, l’IDE reste en fonctionnement LSP (fournisseur DelphiLSP) et affiche ses propres fenêtres :
liste, aide, infobulle au survol, vue structure et Ctrl+clic. Lorsqu’elle lance `DelphiLSP.exe`, le plugin lance à sa
place `dpcc.LspServer.exe` avec les mêmes paramètres ; indicateurs, handles, environnement et dossier de travail
restent tels que l’IDE les règle. Pour cela, le plugin détourne dans l’IDE en cours l’appel de `kernel32!CreateProcessW`
dans le module `IDELSP290.bpl` (Delphi 12) ou `IDELSP370.bpl` (Delphi 13) (hook dans la table d’importation). Il ne
modifie rien dans le dossier d’installation de Delphi et n’a pas besoin de droits d’administrateur.

### Activer

Avec le composant « LSP server » de l’installateur, Server est la valeur par défaut : au premier démarrage sans mode
enregistré, dpcc le règle lui-même, en général sans redémarrage (voir [Réglages](settings.md#stockage)). À la main,
par exemple depuis un autre mode :

1. Mettre l’EXE à disposition : choisir le composant « LSP server » dans l’installateur (par défaut), la placer depuis
   le ZIP à l’un des [emplacements](#où-dpcc-cherche-lexe) ou la compiler soi-même (voir
   [Installation](installation.md#serveur-lsp)).
2. **Tools › Options › Third Party › dpcc**, choisir le mode « Server – dpcc.LspServer.exe instead of DelphiLSP
   (default) » (Server – dpcc.LspServer.exe à la place de DelphiLSP, par défaut) et fermer avec **OK**. dpcc règle
   alors le fournisseur Code Insight de l’IDE sur DelphiLSP et active les quatre options Code Insight sans lesquelles
   l’IDE n’interroge pas le serveur : complétion de code (`Auto Code Completions`), appel automatique (`Auto Invoke`),
   paramètres de code (`Auto Code Parameters`) et infobulle Symbol Insight (`Declaration Information`). Il active
   en plus l’infobulle Help Insight (`Help Insight`) et l’évaluation d’expressions dans l’infobulle
   (`ToolTip Watches`), pour que l’IDE affiche ses infobulles au survol et pendant le débogage. Lors du passage à
   Off, il remet les six aux valeurs antérieures. Dans la boîte de dialogue Code Insight de l’IDE, il n’y a rien à
   désactiver pour le serveur. Détails : [Réglages](settings.md#options-dans-le-mode-server).
3. Si, dans Delphi 13, le changement vient du mode Plugin (ou si un autre fournisseur était choisi), le fournisseur
   change. Si le champ « Code Insight Manager » de l’IDE a suivi dans la même boîte de dialogue, cela s’applique avec
   OK : si l’IDE relance alors son serveur, c’est directement `dpcc.LspServer.exe` ; un `DelphiLSP.exe` d’origine déjà
   lancé reste jusqu’à la prochaine ouverture d’un groupe de projets (voir
   [Réglages](settings.md#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)). Sinon, redémarrer Delphi.
   Si, dans Delphi 13, il vient du mode Off, fermer puis rouvrir le
   groupe de projets : l’IDE lance son
   serveur lorsque la première unité d’un groupe de projets est affichée, un par groupe, et un serveur lancé reste
   jusqu’à la fermeture du groupe. Si dpcc a activé à cette occasion l’une des six options (la fenêtre Messages les
   nomme), elle ne s’applique qu’après le prochain démarrage de Delphi : l’IDE ne lit ces options qu’au démarrage.
   Dans Delphi 12, le changement ne prend effet qu’après le redémarrage de Delphi 12, quel que soit le mode de
   départ : OK enregistre seulement le choix, d’ici là la session continue de travailler dans le mode avec lequel
   elle a commencé, et l’onglet **dpcc** le signale (« Mode Server takes effect after restarting Delphi 12; until
   then dpcc keeps working in mode Plugin. » (le mode Server s’applique après le redémarrage de Delphi 12 ; d’ici
   là, dpcc continue de travailler dans le mode Plugin) ; voir [Réglages](settings.md#basculer)). Le fournisseur y
   est déjà DelphiLSP, même en mode Plugin.

Le mode s’applique par version de Delphi (voir [Réglages](settings.md#mode-de-fonctionnement)). Dans Delphi 13, le
hook le relit dans le registre à chaque lancement de DelphiLSP ; on y revient donc au DelphiLSP d’origine avec
« Off » et une nouvelle ouverture du groupe de projets. Dans Delphi 12, le hook décide pendant toute la session
d’après le mode du démarrage ; on y revient à l’original avec « Off » et le redémarrage de Delphi 12.
Si l’EXE manque, « Server » est grisé sur la page avec la remarque « Not available:
dpcc.LspServer.exe is not installed … » (non disponible : dpcc.LspServer.exe n’est pas installé). Si Server est déjà
choisi, il le reste, et le lancement revient au DelphiLSP d’origine. L’infobulle du bouton indique l’emplacement
trouvé.

### Où dpcc cherche l’EXE

Par rapport au plugin chargé, dans cet ordre ; sous Windows 64 bits, chaque fois d’abord l’EXE 64 bits (`win64`,
`Win64`), puis l’EXE 32 bits :

| Organisation | Plugin | EXE |
|---|---|---|
| installateur | `{app}\bpl\d12` ou `{app}\bpl\d13` (`{app}` = `%LOCALAPPDATA%\Programs\dpcc`) | `{app}\server\win64\dpcc.LspServer.exe`, puis `{app}\server\win32\dpcc.LspServer.exe` |
| compilation propre | `Output\Win32\<configuration>\Bpl` | `Output\Win64\<configuration>\Bin`, à défaut `Output\Win64\Debug\Bin` et `Output\Win64\Release\Bin`, puis les mêmes sous `Output\Win32` |
| en dernier | quelconque | à côté du plugin, par exemple déposée là depuis le ZIP |

Pour une compilation propre sous Delphi 12 (configuration D12), cela donne : d’abord `Output\Win64\D12\Bin`, puis
`Output\Win64\Debug\Bin` et `…\Release\Bin`, puis les mêmes sous `Output\Win32`.

### Journal

Chaque étape figure sur une ligne de `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`) ; les lignes du journal sont toujours en
allemand :

| Ligne | Signification |
|---|---|
| `LSP-Umleitung: Hook beim Anmelden (37.0): 1 Eintrag/Einträge in IDELSP370.bpl umgebogen; Betriebsart jetzt Server; EXE: …` | Le hook est en place. Si `IDELSP` n’était pas encore chargé à l’enregistrement, dpcc rattrape l’installation (« Hook nachgeholt nach n ms … », pendant 5 minutes au plus). |
| `LSP-Umleitung: #1 DelphiLSP umgeleitet auf <EXE> (PID n)` | L’IDE a lancé son serveur ; c’est `dpcc.LspServer.exe` qui a été lancé. |
| `LSP-Umleitung: #2 Start von DelphiLSP nicht umgeleitet (<Grund>)` | Le DelphiLSP d’origine démarre. Raisons : `Betriebsart Aus`, `Betriebsart Plugin`, `dpcc.LspServer.exe nicht gefunden`, `dpcc.LspServer.exe fehlt: <Pfad>`. |
| `LSP-Umleitung: #3 Start von dpcc.LspServer.exe fehlgeschlagen (Fehler n), Originalaufruf` | L’EXE n’a pas pu être lancée (code d’erreur Windows n) ; c’est le DelphiLSP d’origine qui démarre. |
| `LSP-Umleitung: Hook abgebaut: …` | Au déchargement du plugin, y compris dans l’IDE en cours. Ensuite, c’est de nouveau l’original qui démarre. |
| `Eingebauter Server: startet nicht (Betriebsart Server)` | À l’enregistrement du plugin : dans les modes Off et Server, le serveur intégré ne démarre pas tant qu’ils s’appliquent (en mode Plugin : `… startet bei Bedarf (Betriebsart Plugin); keine Umleitung von DelphiLSP`). |
| `Eingebauter Server: gestartet` | Le serveur intégré tourne, par exemple juste après le passage à Plugin lorsque l’IDE a basculé le fournisseur immédiatement avec OK (Delphi 13). |
| `Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Plugin)` | Mode Plugin : dès que l’éditeur affiche un fichier source pris en charge par dpcc (`.pas`, `.dpr`, `.dpk`, `.inc`), dpcc lance le démarrage du serveur intégré, en arrière-plan et sans que l’IDE attende. Pas au chargement du plugin tant qu’aucun fichier n’est affiché, ni dans les modes Off et Server. |
| `Frühstart: angestoßen um 21:15:07, eingebauter Server bereit nach 1840 ms` | Issue de ce démarrage : quand il a été lancé et après combien de millisecondes le serveur était prêt. Variantes : `… Start fehlgeschlagen oder verworfen nach n ms` (échoué ou rejeté), `… Start abgebrochen, bevor der eingebaute Server bereit war` (annulé avant que le serveur soit prêt). |
| `Frühstart: nicht angestoßen (Betriebsart nicht Plugin)` | Pourquoi le démarrage n’a pas été lancé à l’affichage d’un fichier ; une fois par raison, jusqu’à ce qu’elle change. Autres raisons : `Manager abgeschaltet` (l’IDE a désactivé le gestionnaire), `dpcc.LspServer.exe läuft` (il tourne), `zurückgehalten` (retenu : blocage après un échec, ou arrêt après deux plantages identiques). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | Une requête est arrivée pendant que le serveur intégré démarrait encore. dpcc l’a rejouée après le démarrage, car le curseur était encore à l’endroit (liste : dans le même mot, aide aux paramètres : dans la ligne à l’endroit ou après, infobulle : la souris sur le même mot) et que 10 s au plus s’étaient écoulées. De même `Parameterhilfe: …` (aide aux paramètres) et `Tooltip: …`. Sinon `… nicht nachgeholt (<raison>, n ms nach der Anfrage)` (non rejouée) avec les raisons `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Eingebauter Server: gestoppt (Betriebsart Server, nie gleichzeitig mit dpcc.LspServer.exe)` | Delphi 13 : lors du passage à Server avec OK, dpcc a arrêté le serveur intégré. Dans Delphi 12, la ligne n’apparaît pas après un changement ; la session y reste jusqu’au redémarrage dans le mode du démarrage. |
| `Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP` | Le serveur intégré du plugin reste arrêté ; la ligne nomme le mode effectif et qui répond à sa place (mesuré). Variantes : `… dort antwortet dpcc.LspServer.exe an Stelle von DelphiLSP (Stand: erstes Projekt)`, `… Betriebsart Aus, dort antwortet DelphiLSP` ; si un changement est en attente dans Delphi 12, avec l’ajout `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. Une fois par raison. Remplace l’ancienne ligne `Eingebauter Server nicht gestartet: dpcc.LspServer.exe läuft noch …`. |
| `Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)` | Delphi 13 après le passage de Server à Plugin : Plugin s’applique déjà, le serveur de l’IDE tourne encore (voir plus bas). |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n).` | La phrase mesurée « qui répond », la même que dans l’onglet **dpcc** de la fenêtre Messages et sur la page ; une fois après le démarrage, puis à chaque changement (voir [Qui répond](#qui-répond)). |

Le journal propre de l’EXE se trouve sous son [stockage](#stockage).

### Qui répond

Une phrase mesurée dit si c’est vraiment `dpcc.LspServer.exe` qui répond : dans l’onglet **dpcc** de la fenêtre
Messages (View › Tool Windows › Messages), sur la page dpcc sous le mode de fonctionnement et dans `dpcc.log`. Elle
est formée à partir de ce qui tourne (redirection installée, nombre de redirections, numéro de processus et signe de
vie de `dpcc.LspServer.exe` et du `DelphiLSP.exe` d’origine, état du serveur intégré), et non à partir du registre.

| Situation | Phrase |
|---|---|
| Après le démarrage de Delphi, pas encore de projet | « Server selected; for now nobody answers, dpcc.LspServer.exe starts with the first project. » (Server choisi ; personne ne répond encore, dpcc.LspServer.exe démarre avec le premier projet.) |
| L’IDE a lancé son serveur | « Server selected; dpcc.LspServer.exe (PID 1234) answers. » (Server choisi ; c’est dpcc.LspServer.exe (PID 1234) qui répond.) |
| `dpcc.LspServer.exe` s’est terminé | « Server selected; nobody answers any more because dpcc.LspServer.exe (PID 1234) has ended; it starts again when the project group is reopened. » (Server choisi ; plus personne ne répond, car dpcc.LspServer.exe (PID 1234) s’est terminé ; il redémarre à la réouverture du groupe de projets.) |
| `dpcc.LspServer.exe` manque | « Server selected; dpcc.LspServer.exe was not found, so DelphiLSP from Embarcadero answers. » (Server choisi ; dpcc.LspServer.exe est introuvable, c’est donc DelphiLSP d’Embarcadero qui répond.) |
| Le hook n’est pas en place | « Server selected; the dpcc redirection is not installed, so DelphiLSP from Embarcadero answers. » (Server choisi ; la redirection de dpcc n’est pas installée, c’est donc DelphiLSP d’Embarcadero qui répond.) |
| Un DelphiLSP d’origine tourne encore (Delphi 13 après OK) | « Server selected; for now DelphiLSP from Embarcadero answers, until the project group is reopened. » (Server choisi ; pour l’instant c’est DelphiLSP d’Embarcadero qui répond, jusqu’à la réouverture du groupe de projets.) |
| Delphi 12, Server seulement choisi | « Server selected; for now the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12. » (Server choisi ; pour l’instant c’est le serveur de langage intégré de dpcc qui répond, à côté de DelphiLSP d’Embarcadero ; le choix s’applique après le redémarrage de Delphi 12.) |

L’onglet affiche la phrase une fois après le démarrage, puis seulement lorsqu’elle change. dpcc remarque le début et
la fin des processus en arrière-plan en une seconde environ ; l’IDE n’attend rien pendant ce temps. Limites : seul ce
qui a été lancé depuis le chargement du plugin est mesuré, et pour chaque sorte le processus lancé en dernier.

### Exclusion mutuelle

- Le serveur intégré du plugin ne démarre que dans le mode Plugin.
- Tant qu’un `dpcc.LspServer.exe` lancé par le hook tourne encore, le serveur intégré ne démarre pas, même si Plugin
  s’applique entre-temps (journal « Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch
  dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP … »). L’IDE termine le processus lors du passage à dpcc ou à la
  fermeture du groupe de projets ; ensuite, le serveur intégré peut démarrer. Dans Delphi 12, un changement de mode ne
  prend effet qu’après le redémarrage ; d’ici là, le mode du démarrage reste en vigueur, et la ligne le nomme
  (« Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von
  DelphiLSP; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12 »). Les versions antérieures le bloquaient
  après une redirection jusqu’au redémarrage de Delphi.
- Lors du passage à Server, dpcc arrête dans Delphi 13 le serveur intégré (journal « Eingebauter Server: gestoppt
  … »).
- Dans le mode Plugin, le hook ne redirige jamais. Dans Delphi 13, l’IDE n’appelle de toute façon pas DelphiLSP. Dans
  Delphi 12, DelphiLSP reste le fournisseur : l’IDE lance le `DelphiLSP.exe` d’origine (journal « … nicht umgeleitet
  (Betriebsart Plugin) »), qui tourne à côté du serveur intégré de dpcc et fournit Error Insight et Ctrl+clic.

### Limites

- Error Insight reste vide : le serveur ne fournit pas de diagnostics de code. dpcc ne règle pas `ErrorInsightLevel`.
- Hormis les six options Code Insight d’[Activer](#activer), le mode Server ne modifie rien dans l’IDE.
- Non pris en charge : l’IDE 64 bits de Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). Le plugin est en 32 bits
  et ne s’y charge pas.
- Si l’EXE manque ou si son lancement échoue, c’est le DelphiLSP d’origine qui démarre ; une ligne figure dans le
  journal.
- Le plantage de Delphi 12 à l’affichage d’une unité contenant un nombre à virgule flottante ne se produit pas avec
  DelphiLSP comme gestionnaire, donc dans aucun mode de dpcc (dans Delphi 12, DelphiLSP reste gestionnaire même en
  mode Plugin) ; avec un autre gestionnaire, la protection anti-plantage l’intercepte (voir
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

Le serveur écrit les caches dans un fichier intermédiaire puis le renomme ; un arrêt brutal (l’IDE termine le
processus après `shutdown` sans `exit`) ne laisse donc jamais de cache à moitié écrit.

## Données de projet de l’IDE

L’IDE annonce le projet actif par `workspace/didChangeConfiguration`. Le serveur en lit :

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
d’origine et n’envoie aucune notification propre. Tout autre client reçoit du LSP standard.

### Forme des réponses pour RAD Studio

Mesurée le 27.11.2026 dans Delphi 12 et 13 sur le DelphiLSP d’origine (dans l’IDE en cours d’exécution) ; les
fenêtres de l’IDE ont donc le même aspect qu’avec l’original, seul le contenu peut différer.

| Requête | Forme |
|---|---|
| hover | `contents` est **une** chaîne HTML dans le cadre de Help Insight (`HelpInsight.css`) : un titre comme `function TProbe.Twice(const A: Integer): Integer`, un lien `fichier (ligne)`, puis résumé, paramètres, valeur de retour et remarques tirés du XMLDoc. Les versions précédentes envoyaient du texte brut, que l’IDE affichait comme du HTML (les lignes se collaient). |
| signatureHelp | titre avec la classe ou l’unité devant le nom (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)` ; pas l’unité propre) ; une entrée par paramètre avec son type (`A: Integer`, les groupes comme `A, B: Integer` résolus), `documentation` en HTML (`kind` html), par paramètre `kind` xml ; une valeur par défaut figure en plus dans la documentation du paramètre, comme dans l’indication de paramètres du plugin (« optional, default 0 » en anglais, « optional, Standard 0 » en allemand) |
| definition, declaration, typeDefinition, implementation | **un** objet Location (pas de tableau) ; fichiers ouverts avec la même écriture d’URI que dans `didOpen` ; definition et implementation sur une routine de la bibliothèque sautent à son corps comme DelphiLSP |
| completion | `kibitzkind` 2 après `.`, 7 sans point, 15 dans la clause uses ; `sortText` hexadécimal ; surcharges en entrées séparées ; `kind`, `detail` et `DCC_Flags` par genre de symbole comme DelphiLSP ; les branches `{$IFDEF}` inactives sont omises ; la liste entière (jusqu’à 5000 entrées) au lieu des 1000 premières ; dans la liste des identificateurs aussi l’unité propre et celles de `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, numéro courant comme DelphiLSP) ; les mots-clés adaptés à la position (instruction, déclaration, corps de classe, type ; détails dans [Utilisation](usage.md)), même sans saisie, jamais après `.`, triés par ordre alphabétique à la fin de la liste des identificateurs (kind 14, `sortText` `k000` …), seulement si les deux conditions sont remplies : l’IDE transmet `enableKeyWordCompletion` = true (son option « Show reserved words », `Show Reserved Words`, est activée) et `completion.keywords` est activé dans `settings.json` (« Show reserved words in the list » sur la page dpcc, utilisable aussi en mode Server) ; si l’une des deux manque, aucun |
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
`settings.json`, sans redémarrage à partir de la liste suivante ; sur la page dpcc, il est utilisable aussi en mode
Server. S’il est désactivé, le serveur n’envoie aucune entrée de ce type.
Les entrées obsolètes n’apparaissent en gris qu’avec
`deprecated: true` (le bit 0x10000000 et `tags` ne changent rien) ; le serveur envoie le bit et `deprecated`. Seul
Delphi 13 envoie `completionItem/resolve` (à chaque sélection) ; aucune des deux versions n’affiche ni n’applique une
`documentation`, un `detail` ou une modification fournis à cet endroit, ni `labelDetails`. L’IDE n’envoie pas de
`locale` ; pour des textes comme « optional, Standard … » le serveur prend la langue de l’interface Windows, sauf si
`language` dans `settings.json` dit autre chose.

Version de Delphi : le serveur prend la version de l’IDE qui le lance (d’après `processId` dans `initialize`) dès avant ses données de projet, même si le .dproj a été enregistré en dernier par une autre version. Il ne garde dans l’index ni ne reprend d’un cache des unités d’une autre installation, sauf les dossiers que le projet nomme lui-même (comme le plugin, voir [Index et cache](index-cache.md#autres-installations-de-delphi)) ; dans les versions précédentes, Delphi 12 pouvait ainsi sauter dans les sources de Delphi 13, par exemple pour `TStringList`. Le corps d’une routine de bibliothèque pour definition et implementation vient du noyau commun, dans le plugin comme dans le serveur.

### Positions particulières

Ce que la liste de l’IDE reçoit aux positions particulières de
[Utilisation › Ce que la liste propose](usage.md#ce-que-la-liste-propose) (mesuré le 1.12.2026 directement sur
`dpcc.LspServer.exe` avec l’échange d’initialisation de l’IDE, Win32 et Win64). Les entrées dont la modification remplace
seulement le mot au curseur par une ligne de texte arrivent en `insertText` ; l’IDE l’insère elle-même. Tout ce qui
demande une deuxième modification, des espaces réservés, une commande ou le remplacement de texte à gauche du mot
n’existe qu’en mode Plugin.

| Position | Mode Server |
|---|---|
| `case X of` avec un type énuméré | valeurs de l’énumération comme dans le plugin |
| insérer toutes les valeurs ou les valeurs manquantes comme branches de `case` | plugin seulement (modèle sur plusieurs lignes) |
| énumération attendue (affectation, argument, comparaison) | valeurs de l’énumération comme dans le plugin |
| constructeur d’ensemble `[…]` | valeurs de l’énumération ; le mode ensemble avec cases à cocher en plugin seulement |
| attributs `[…]` avant une déclaration | noms sans le suffixe `Attribute` comme dans le plugin |
| après `{$` | directives avec leur description, même quand « Afficher les mots réservés » (`Show Reserved Words`) est désactivé (nouveau ; avant seulement comme mots-clés sans description) |
| `{$IFDEF …}` etc. | symboles conditionnels comme dans le plugin |
| `{$I …}`, `{$INCLUDE …}` | noms de fichiers (nouveau), kind 17 avec le dossier comme `detail` |
| `property … read` / `write` | champs et méthodes adaptés ; créer une nouvelle méthode d’accès en plugin seulement |
| `inherited` | la méthode du même nom avec ses propres arguments en un seul texte, par exemple `DoIt(A, B)` (nouveau ; avant, elle manquait entièrement), suivie des autres méthodes des ancêtres |
| `raise`, `on E:` | classes d’exception, après `raise` avec appel du constructeur ; d’unités pas encore utilisées avec « + unité » quand la section a déjà une clause `uses` |
| `procedure` / `function` dans le corps d’une classe (redéfinir) | plugin seulement (corps dans la partie implementation) |
| ligne vide d’une classe avec interface | plugin seulement (déclaration et corps) |
| type de référence de méthode attendu | méthodes adaptées ; « Nouvelle méthode … » et le squelette d’une méthode anonyme en plugin seulement (modifications supplémentaires ou espaces réservés) |
| modèles postfixes | plugin seulement (ils remplacent l’expression avant le point) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | noms de champs et de paramètres (nouveau) |
| `uses` après un espace de noms (`uses System.`, `System.Sy`) | les unités qui commencent ainsi, chacune avec seulement le reste du nom (`SysUtils`, `Generics.Collections`), car l’IDE ne remplace que le mot au curseur après le point (nouveau ; avant, le nom complet) |
| après `<` d’un type générique | arguments de type comme dans le plugin |
| position du nom d’une déclaration | suggestions de noms (nouveau), avec le type comme `detail` |
| bloc `///` | « Synchronize parameters » en plugin seulement (plusieurs modifications) |
| nom déclaré dans plusieurs unités | la variante que choisit le compilateur ; les autres (insérées avec leur unité, par exemple `System.Classes.TList`) en plugin seulement |

Pas revérifié dans l’IDE : si elle demande la liste dans une directive et dans une chaîne, et si elle ajoute ses
propres parenthèses après `DoIt(A, B)`.

## Voir aussi

- [Réglages › Mode de fonctionnement](settings.md#mode-de-fonctionnement)
- [Architecture](architecture.md) : serveur, index et parcours d’une requête
- [Index et cache](index-cache.md)
