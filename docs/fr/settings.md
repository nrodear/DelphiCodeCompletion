[Deutsch](../de/settings.md) | [English](../en/settings.md) | Français

# Réglages

[Vue d'ensemble](index.md) › Réglages

Les options se trouvent sous **Tools › Options › Third Party › Code Completion - dpcc**. C'est une seule page, sans sous-pages.

L'interface de dpcc n'existe qu'en allemand et en anglais ; une IDE française affiche cette page en anglais. Les
noms d'options sont donc cités ici en anglais, avec une traduction française entre parenthèses.

## La page

- En haut figure le mode de fonctionnement avec trois boutons radio, suivi des sections **Completion** (complétion),
  **When accepting** (lors de l'acceptation), **Parameter hint and tooltip** (aide aux paramètres et infobulle),
  **Index** (index) et **IDE**.
- Les options situées en dessous valent de la même façon dans les modes Plugin et Server : dpcc y affiche les mêmes
  fenêtres. Dans le mode Off, elles sont grisées, y compris « Additional source folders » (dossiers source
  supplémentaires) et le bouton « Reset history » (réinitialiser l'historique). Seuls « Rebuild index » (reconstruire
  l'index), « Check now » (vérifier maintenant) et « Log the flow (log file) » (journaliser le déroulement) y restent
  utilisables.
- « Add the unit to uses automatically » (ajouter automatiquement l'unité à uses), « Show reserved words in the
  list » (afficher les mots réservés dans la liste), « Never suggest and never add to uses » (ne jamais proposer ni
  ajouter à uses) et « Additional source folders » sont enregistrés dans `%APPDATA%\dpcc\settings.json`. Le serveur
  de langage de dpcc lit lui-même ce fichier, le serveur intégré comme `dpcc.LspServer.exe` ; les trois premières
  valent sans redémarrage, à partir de la liste suivante.
- « Show values while debugging » (afficher les valeurs pendant le débogage) est grisé tant que « Own tooltip when
  hovering identifiers » (infobulle propre au survol des identificateurs) est désactivé.

L'enregistrement se fait avec **OK**. Exceptions : « Reset history » et « Rebuild index » agissent immédiatement,
« Check now » ne fait que lire. « Log the flow (log file) » et « Ctrl+click: help out when the IDE does not jump »
(Delphi 12 seulement) agissent après OK sans redémarrage, de même que « Offer knowledge to other plugins ».

Certaines anciennes options ne figurent plus sur la page et ont une valeur fixe (voir
[Valeurs fixes](#valeurs-fixes)).

La colonne « Valeur de registre » donne le nom sous `HKCU\Software\dpcc\IdePlugin`, la colonne « Clé » le nom que dpcc
utilise dans les remarques et dans `settings.json`. « – » sous « Valeur de registre » : l'option n'est pas enregistrée
dans le registre, mais dans `settings.json` (voir [Stockage](#stockage)).

## Mode de fonctionnement

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Mode (mode de fonctionnement, trois boutons radio) | `OperatingMode 23.0` (Delphi 12) ou `OperatingMode 37.0` (Delphi 13) ; avec un profil de registre propre (`bds -r <profil>`) `OperatingMode <profil> 23.0` ou `… 37.0` | `operatingMode` | Server (Plugin sans `dpcc.LspServer.exe`) | Séparément pour chaque version de Delphi (et pour chaque profil de registre) : `off`, `plugin` ou `server`. Remplace l'ancien interrupteur principal « Code Insight by dpcc » (Code Insight de dpcc, `Enabled`, commun à toutes les versions). Dans les modes **Plugin** et **Server**, dpcc travaille avec les mêmes fenêtres propres (liste, infobulle, aide aux paramètres) ; la seule différence est l'endroit où tourne le serveur de langage : dans Plugin il est intégré à l'IDE, dans Server c'est un processus séparé, `dpcc.LspServer.exe`, que le plugin démarre et arrête lui-même. Si l'EXE manque, le serveur de langage intégré travaille aussi dans le mode Server, et la phrase sous le mode le dit. L'ancienne redirection de `DelphiLSP.exe` n'existe plus (voir [Serveur LSP](lsp-server.md#ce-qui-a-changé)). Le serveur de langage intégré et `dpcc.LspServer.exe` ne fonctionnent jamais en même temps. Pour l'IDE, Plugin et Server sont identiques : dans Delphi 13, dpcc est le fournisseur Code Insight dans les deux ; un passage depuis ou vers Off le bascule, avec OK immédiatement si le champ « Code Insight Manager » de l'IDE a suivi dans la même boîte de dialogue, sinon après le redémarrage de Delphi. Dans Delphi 12, le fournisseur reste DelphiLSP dans les trois modes (voir [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)) ; DelphiLSP y tourne à côté de dpcc. Un passage entre Plugin et Server ne change rien dans l'IDE : dans Delphi 13, il prend effet immédiatement avec OK (dpcc arrête le serveur de langage en cours et démarre l'autre). Dans Delphi 12, tout changement de mode ne prend effet qu'après le redémarrage de Delphi 12 : OK enregistre seulement le choix, et d'ici là la session continue de travailler dans le mode avec lequel elle a commencé. Avec Off, dpcc arrête un `dpcc.LspServer.exe` en cours. Voir [Basculer](#basculer) et [Les deux emplacements dans la boîte de dialogue des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options). |

Les trois boutons radio et leur texte sur la page :

| Bouton radio | Texte en dessous |
|---|---|
| « Off – Delphi works without dpcc » (Off – Delphi fonctionne sans dpcc) | « Delphi uses its own Code Insight provider (DelphiLSP); dpcc shows no windows and starts no language server. » (Delphi utilise son propre fournisseur Code Insight (DelphiLSP) ; dpcc n'affiche aucune fenêtre et ne démarre aucun serveur de langage.) |
| « Plugin – Code Insight by dpcc in the editor » (Plugin – Code Insight de dpcc dans l'éditeur) | « dpcc shows its own list, tooltip and parameter hint in the editor; its language server runs inside the IDE. In Delphi 13, dpcc becomes the Code Insight provider for this; switching takes effect on OK if the IDE's “Code Insight Manager” field (Editor › Language, language Delphi) followed in the same dialog, otherwise after a restart. In Delphi 12, DelphiLSP stays the provider (Error Insight, Ctrl+click) and dpcc works beside it. » (dpcc affiche dans l'éditeur sa propre liste, son infobulle et son aide aux paramètres ; son serveur de langage tourne dans l'IDE. Dans Delphi 13, dpcc devient pour cela le fournisseur Code Insight ; le changement prend effet avec OK si le champ « Code Insight Manager » de l'IDE (Editor › Language, langage Delphi) a suivi dans la même boîte de dialogue, sinon après le redémarrage. Dans Delphi 12, DelphiLSP reste le fournisseur (Error Insight, Ctrl+clic) et dpcc travaille à côté.) |
| « Server – dpcc.LspServer.exe as a separate process (default) » (Server – dpcc.LspServer.exe comme processus séparé, par défaut) | « The same windows as Plugin, but the language server runs as a separate process, dpcc.LspServer.exe, which dpcc starts itself. The index is kept outside the IDE, and a crash of the server does not take the IDE down. For the IDE the same applies as for Plugin. Delphi 13 switches between Plugin and Server on OK at once; in Delphi 12 every change of mode takes effect after a restart. » (Les mêmes fenêtres que Plugin, mais le serveur de langage tourne comme processus séparé, dpcc.LspServer.exe, que dpcc démarre lui-même. L'index se trouve ainsi hors de l'IDE, et un plantage du serveur n'entraîne pas l'IDE. Pour l'IDE, il en va comme pour Plugin. Delphi 13 passe de Plugin à Server et inversement avec OK, immédiatement ; dans Delphi 12, tout changement de mode prend effet après le redémarrage.) |

Sous les trois boutons radio, une phrase dit **qui répond en ce moment**. Elle est mesurée, et non lue dans le
registre : à partir de l'état du serveur de langage de dpcc (le serveur intégré ou `dpcc.LspServer.exe`, avec son
numéro de processus et un signe de vie) et du signe de vie du `DelphiLSP.exe` de l'IDE. La phrase nomme toujours le
mode choisi, qui répond et, si cela diffère, à partir de quand le choix s'applique ou ce qui démarre ensuite. Elle
est mesurée à l'ouverture de la page ; « Check now » mesure de nouveau. La mesure n'attend rien et ne cherche aucun
fichier.

| Situation | Phrase |
|---|---|
| Server, `dpcc.LspServer.exe` tourne (Delphi 13) | « Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc) answers. » (Server choisi ; c'est dpcc.LspServer.exe (PID 1234, démarré par dpcc) qui répond.) |
| Server, `dpcc.LspServer.exe` tourne (Delphi 12) | « Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers. » (Server choisi ; c'est dpcc.LspServer.exe (PID 1234, démarré par dpcc ; à côté de DelphiLSP d'Embarcadero) qui répond.) |
| Server, aucun fichier source encore affiché dans l'éditeur | « Server selected; for now nobody answers, dpcc.LspServer.exe starts as soon as a source file is shown in the editor. » (Server choisi ; personne ne répond encore, dpcc.LspServer.exe démarre dès qu'un fichier source est affiché dans l'éditeur.) |
| Server, `dpcc.LspServer.exe` s'est terminé | « Server selected; dpcc.LspServer.exe (PID 1234) has ended, dpcc restarts it with the next request. » (Server choisi ; dpcc.LspServer.exe (PID 1234) s'est terminé, dpcc le redémarre à la prochaine requête.) |
| Server, `dpcc.LspServer.exe` manque | « Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers. » (Server choisi ; dpcc.LspServer.exe est introuvable, c'est donc le serveur de langage intégré de dpcc qui répond.) Avant le premier fichier source : « Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc starts as soon as a source file is shown in the editor. » (… le serveur de langage intégré de dpcc démarre donc dès qu'un fichier source est affiché dans l'éditeur.) |
| Plugin dans Delphi 12 | « Plugin selected; the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers. » (Plugin choisi ; c'est le serveur de langage intégré de dpcc qui répond, à côté de DelphiLSP d'Embarcadero.) |
| Plugin, aucun fichier source encore affiché dans l'éditeur | « Plugin selected; for now nobody answers, the built-in language server of dpcc starts as soon as a source file is shown in the editor. » (Plugin choisi ; personne ne répond encore, le serveur de langage intégré de dpcc démarre dès qu'un fichier source est affiché dans l'éditeur.) |
| Delphi 12, un changement est en attente | « Plugin selected; for now dpcc.LspServer.exe (PID 1234, started by dpcc; alongside DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12. » (Plugin choisi ; pour l'instant c'est dpcc.LspServer.exe (PID 1234, démarré par dpcc ; à côté de DelphiLSP d'Embarcadero) qui répond, le choix s'applique après le redémarrage de Delphi 12.) |
| Delphi 13, juste après le passage entre Plugin et Server | « Server selected; for now the built-in language server of dpcc answers, until dpcc stops this language server. » (Server choisi ; pour l'instant c'est le serveur de langage intégré de dpcc qui répond, jusqu'à ce que dpcc arrête ce serveur de langage.) |
| Le démarrage du serveur de langage est retenu (délai de blocage après un échec, deux plantages identiques) | « Server selected; nobody answers because dpcc.LspServer.exe is blocked. » (Server choisi ; personne ne répond, car dpcc.LspServer.exe est bloqué.) |
| Off | « Off selected; DelphiLSP from Embarcadero answers. » (Off choisi ; c'est DelphiLSP d'Embarcadero qui répond.) Si aucun DelphiLSP ne tourne : « Off selected; dpcc does not answer, DelphiLSP from Embarcadero is not running at the moment. » (Off choisi ; dpcc ne répond pas, DelphiLSP d'Embarcadero ne tourne pas en ce moment.) |

La même phrase figure dans l'onglet **dpcc** de la fenêtre Messages : une fois après le démarrage de Delphi, puis
seulement lorsqu'elle change (par exemple quand le serveur de langage de dpcc démarre, quand `dpcc.LspServer.exe` se
termine, ou après OK). Voir [Basculer](#basculer).

- **Off** (auparavant « interrupteur principal désactivé ») : Delphi travaille avec son propre fournisseur Code
  Insight (DelphiLSP, `Insight Manager` = `Borland.CodeInsight.LSP.Pascal`). dpcc n'affiche aucune fenêtre et ne
  démarre aucun serveur de langage.
- **Plugin** (auparavant « interrupteur principal activé » ; par défaut seulement si `dpcc.LspServer.exe` manque) :
  avec son serveur de langage intégré, dpcc affiche sa propre liste, sa propre infobulle et son aide aux paramètres.
  Dans Delphi 13, dpcc est pour cela le fournisseur Code Insight (`dpcc.CodeInsight`). Dans Delphi 12, DelphiLSP
  reste le fournisseur et dpcc travaille à côté (voir
  [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)).
- **Server** (par défaut après l'installation) : comme Plugin, sauf que le serveur de langage tourne comme processus
  séparé, `dpcc.LspServer.exe`, que le plugin démarre lui-même. Voir [Mode Server](#mode-server).

### Plugin et Server dans Delphi 12

Dans Delphi 12, le gestionnaire Code Insight de l'IDE reste DelphiLSP dans les modes Plugin et Server
(`Insight Manager` = `Borland.CodeInsight.LSP.Pascal`), et `DelphiLSP.exe` continue de tourner à côté. Avec tout
autre gestionnaire, Delphi 12 exécute un analyseur de l'IDE qui peut planter (voir
[Dépannage](troubleshooting.md#plantage-de-delphi-12-à-laffichage-dune-unité-avec-un-nombre-à-virgule-flottante)), et
un changement de gestionnaire avec OK n'y bascule qu'à moitié (voir [Les deux emplacements dans la boîte de dialogue
des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)). dpcc affiche ses fenêtres à côté ; les
réponses viennent du serveur de langage intégré dans le mode Plugin, de `dpcc.LspServer.exe` dans le mode Server. Que
le champ « Code Insight Manager » (Editor › Language) y affiche toujours « Delphi (Language Server Protocol) » n'est
donc pas une erreur : qui répond, c'est la phrase sous le [mode](#mode-de-fonctionnement) et dans l'onglet **dpcc** de
la fenêtre Messages qui le dit.

| Modes Plugin et Server | Delphi 12 | Delphi 13 |
|---|---|---|
| Gestionnaire Code Insight de l'IDE | DelphiLSP ; `DelphiLSP.exe` tourne | dpcc (`dpcc.CodeInsight`) |
| Liste, documentation à côté de la liste, infobulle, aide aux paramètres | dpcc | dpcc |
| Marques d'erreur (Error Insight) | DelphiLSP | absentes |
| Ctrl+clic, « Find Declaration » (Alt+↑) | DelphiLSP ; si l'IDE ne saute pas sur Ctrl+clic, dpcc donne un coup de pouce (option « Ctrl+click: help out when the IDE does not jump », voir [IDE](#ide)) | dpcc |
| Ouverture après « . » | déclencheur propre de dpcc, seulement dans le code (pas dans un commentaire ni dans une chaîne) ; « Open automatically after the dot » s'applique | l'IDE appelle dpcc |
| Aide aux paramètres sur « ( » et « , » | déclencheur propre de dpcc, seulement dans le code | l'IDE appelle dpcc |
| Autres déclencheurs de l'IDE (« [ », « < » en XMLDoc, « ; » après un constructeur accepté, « ' » dans `FieldByName(`), ouverture après le délai de saisie de l'IDE | n'existent pas ; Ctrl+Espace ouvre la liste | comme avant |
| Ctrl+Espace, Ctrl+Maj+Espace, Alt+Entrée | liaison de touches propre de dpcc | liaison de touches propre de dpcc |
| Second Ctrl+Espace après une liste vide de dpcc | liste de l'IDE (DelphiLSP) | pas de liste de l'IDE, c'est de nouveau dpcc qui répond |
| Options de l'IDE que dpcc règle | dans le jeu de DelphiLSP, sans le fournisseur (voir [Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)) | aux emplacements des modes Plugin et Server, plus le fournisseur |
| Passage depuis ou vers Off | après le redémarrage de Delphi 12, comme tout changement de mode dans cette version : OK enregistre seulement le choix et règle les options de l'IDE pour le prochain démarrage ; d'ici là, la session continue de travailler dans le mode avec lequel elle a commencé (voir [Basculer](#basculer)) | avec OK immédiatement si le champ « Code Insight Manager » a suivi, sinon après le redémarrage |
| Passage entre Plugin et Server | après le redémarrage de Delphi 12 | avec OK immédiatement ; dpcc échange seulement le serveur de langage, rien ne change dans l'IDE |

- **Ancien état** : si Delphi 12 était jusqu'ici en mode Plugin ou Server avec `dpcc.CodeInsight` comme gestionnaire,
  dpcc remet le gestionnaire sur DelphiLSP au démarrage suivant. Cela prend effet après un nouveau redémarrage de
  Delphi 12 ; d'ici là, dpcc reste le gestionnaire. La fenêtre Messages le signale une fois : « Mode Plugin on
  Delphi 12: dpcc switched the IDE's Code Insight provider back to DelphiLSP; takes effect after restarting
  Delphi 12. dpcc keeps showing the list, tooltip and parameter hint itself. » (mode Plugin sous Delphi 12 : dpcc a
  rétabli le fournisseur Code Insight de l'IDE sur DelphiLSP ; prend effet après le redémarrage de Delphi 12. dpcc
  continue d'afficher lui-même la liste, l'infobulle et l'aide aux paramètres.)
- **dpcc choisi dans la boîte de dialogue de l'IDE** (Editor › Language › Code Insight, champ « Code Insight
  Manager ») : compte comme souhait du mode Plugin (un mode Server choisi reste Server), qui, comme tout changement
  de mode, ne prend effet qu'après le redémarrage de Delphi 12. dpcc remet le gestionnaire sur DelphiLSP dans le
  registre, avec effet après le redémarrage. Y choisir DelphiLSP alors que Plugin ou Server s'applique ne change
  rien. Un autre gestionnaire compte comme Off au démarrage suivant.
- La section [IDE](#ide) de la page affiche « Mode Plugin (Delphi 12): the IDE's Code Insight provider stays
  DelphiLSP (…); dpcc shows the list, tooltip and parameter hint next to it itself. » (mode Plugin, Delphi 12 : le
  fournisseur Code Insight de l'IDE reste DelphiLSP ; dpcc affiche lui-même à côté la liste, l'infobulle et l'aide
  aux paramètres) ; dans le mode Server, « Mode Server (Delphi 12): … ». Si dpcc y figure encore comme fournisseur,
  la vérification donne la raison « Delphi 12: in modes Plugin and Server DelphiLSP stays the Code Insight provider;
  dpcc switches it back to DelphiLSP (takes effect after restarting Delphi 12). » (Delphi 12 : dans les modes Plugin
  et Server, DelphiLSP reste le fournisseur Code Insight ; dpcc le rétablit sur DelphiLSP, avec effet après le
  redémarrage de Delphi 12).
- Delphi 13 n'est pas concerné.

### Mode Server

- Server est le mode Plugin, à une différence près : le serveur de langage ne tourne pas dans l'IDE, mais comme
  processus séparé, `dpcc.LspServer.exe`. Le plugin le démarre lui-même (comme processus enfant de `bds.exe`), parle
  avec lui le Language Server Protocol et l'arrête au déchargement ; il se termine aussi avec l'IDE.
- dpcc affiche lui-même la liste, l'infobulle et l'aide aux paramètres, avec la même apparence que dans le mode
  Plugin. Toutes les options de la page valent dans les deux modes.
- Avantage : l'index se trouve hors de l'IDE, et un plantage du serveur n'entraîne pas l'IDE.
- Pour l'IDE, il en va comme dans le mode Plugin : dans Delphi 13, dpcc est le fournisseur Code Insight ; dans
  Delphi 12, c'est toujours DelphiLSP (voir [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)).
  dpcc règle les mêmes options de l'IDE (voir
  [Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)) ; un passage entre Plugin et
  Server n'écrit rien dans l'IDE. dpcc ne règle pas `ErrorInsightLevel`.
- L'EXE a son propre dossier, `%LOCALAPPDATA%\dpcc.LspServer` (cache d'index, journaux), séparé de
  `%LOCALAPPDATA%\dpcc`. Dans le mode Server, « Rebuild index » agit sur l'index de l'EXE.
- « Server » ne peut être choisi que si dpcc trouve l'EXE. Sinon, le bouton est grisé et le texte en dessous indique
  « Not available: dpcc.LspServer.exe was not found (put the EXE from the ZIP next to the plugin or build it yourself). » (non
  disponible : dpcc.LspServer.exe est introuvable ; placer l'EXE du ZIP à côté du plugin ou la compiler soi-même). Si
  Server est déjà choisi, il le reste ; c'est alors le serveur de langage intégré qui travaille, et la phrase sous le
  mode le dit. L'infobulle du bouton indique l'emplacement trouvé de l'EXE (« Program: … », programme).
- Si la version de l'EXE ne correspond pas à celle du plugin, une ligne figure dans `dpcc.log` et dans l'onglet
  **dpcc** ; le serveur travaille quand même.
- Détails, emplacements de l'EXE et lignes du journal : [Serveur LSP](lsp-server.md#mode-server). Ce qui a changé par
  rapport à l'ancien mode Server (redirection de `DelphiLSP.exe`) : [Serveur LSP](lsp-server.md#ce-qui-a-changé).
- Non pris en charge : l'IDE 64 bits de Delphi 13 (`bin64\bds.exe`). Le plugin est en 32 bits.

## Completion

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Open automatically after the dot (ouvrir automatiquement après le point) | `OpenAfterDot` | – | activé ; valeur de départ reprise une fois de l'IDE (voir [Après la mise à jour](#après-la-mise-à-jour)) | Après « . », la liste s'ouvre d'elle-même. Désactivé : dpcc ne signale à l'IDE aucun Code Insight après « . » (`GetCodeInsightType('.')` renvoie « aucun »), aucune liste ne s'ouvre ; Ctrl+Espace l'ouvre toujours, les autres déclencheurs (« ( », « [ », « < » en XMLDoc, « ; » après un constructeur) restent. Prend effet après OK immédiatement, sans redémarrage. Sous Delphi 13, l'IDE n'ouvre en outre après « . » que si Code completion et Auto invoke sont activés dans le jeu de dpcc ; dpcc règle les deux lui-même dans les modes Plugin et Server (voir [Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)). Dans Delphi 12, dpcc ouvre lui-même la liste après « . » (seulement dans le code, voir [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)) ; l'option s'y applique de la même façon. Remplace « Auto invoke » dans la boîte de dialogue de l'IDE (voir [Code Insight de l'IDE](#code-insight-de-lide)). Verrouillé dans le mode Off. |
| Open on typing from characters (0 = never): (ouvrir lors de la saisie à partir de … caractères ; 0 = jamais) | `AutoMinChars` | `completion.autoMinChars` | 0 | 0 à 10 ; par défaut 0 = désactivé (comme avant l'ouverture pendant la saisie), pour l'activer régler par exemple 5. Lorsqu'on saisit un nom sans point devant, la liste ne s'ouvre que lorsque le mot situé avant le curseur compte ce nombre de caractères ; en dessous, dpcc n'interroge pas le serveur. 0 = la saisie ne l'ouvre jamais. Ctrl+Espace l'ouvre quelle que soit la longueur ; rien ne change après « . » ni pour les autres déclencheurs. Pour que l'IDE n'ouvre pas en plus sa propre liste pendant la saisie, dpcc règle `Auto Invoke Delay` = -1 dans les modes Plugin et Server (voir [plus bas](#ce-que-dpcc-modifie-dans-lide)). Voir [Utilisation](usage.md#ouverture-pendant-la-saisie). |
| While typing, show: (pendant la saisie, afficher) | `CompletionListMode` | `completion.listMode` | Only matches | « Only matches » (`filter`, uniquement les résultats), « All entries, matches on top » (`all`, toutes les entrées, résultats en haut), « Matches, then the rest dimmed » (`rest`, résultats, puis le reste atténué, sous l'en-tête « More entries », autres entrées). S'applique aux listes des membres après « . » (valeur fixe). |
| Visible rows of the list: (lignes visibles de la liste) | `VisibleRows` | `completion.visibleRows` | 9 | 5 à 20 lignes. |
| Automatic width (largeur automatique) | `ListWidth` | `completion.listWidth` | activé (`ListWidth` = 0) | Sur la même ligne que « Visible rows of the list ». Activé : la liste s'élargit avec l'entrée la plus large. Désactivé : la dernière largeur tirée (240 à 720). Tirer le bord droit de la liste définit aussi la largeur. |
| Show documentation of the selected entry next to the list (afficher la documentation de l'entrée choisie à côté de la liste) | `CompletionDocs` | `completion.docs` | activé | À côté de la liste, l'entrée choisie montre ce que sa ligne n'affiche pas déjà : déclaration complète, remarque sur deprecated, résumé de la XMLDoc ou du commentaire, surcharges. Sans un tel contenu, la zone n'apparaît pas. Apparaît environ 250 ms après la sélection, se charge en arrière-plan, ne prend jamais le focus. Voir [Utilisation](usage.md#documentation-de-lentrée-choisie). Prend effet immédiatement après OK, sans redémarrage. Verrouillé dans le mode Off. dpcc ne lit pas les valeurs `PanelWidth` et `PanelCollapsed` de l'ancien panneau de détails. |
| Show reserved words in the list (afficher les mots réservés dans la liste) | – | `completion.keywords` | activé ; valeur de départ reprise une fois de l'IDE (voir [Après la mise à jour](#après-la-mise-à-jour)) | Mots-clés comme `begin`, `if` ou `procedure` dans la liste, selon la position, jamais après « . », seulement à partir d'un caractère saisi. Désactivé : le serveur les omet. Enregistré dans `%APPDATA%\dpcc\settings.json` sous la clé que lit le serveur ; une valeur déjà réglée là s'applique et apparaît sur la page. Prend effet après OK sans redémarrage, à partir de la liste suivante : le serveur relit le fichier dès qu'il change. L'option remplace « Show reserved words » dans la boîte de dialogue de l'IDE. Le serveur de langage intégré et `dpcc.LspServer.exe` lisent le même fichier ; la valeur s'applique de la même façon en Plugin et en Server. Verrouillé dans le mode Off. |
| Show the IDE's code templates in the list (afficher les modèles de code de l'IDE dans la liste) | `IdeTemplates` | – | activé | Les modèles de code de l'IDE (live templates comme `for`, `try..finally`, `case`, y compris les vôtres) apparaissent comme entrées de la liste (type « template », modèle), seulement à partir d'un caractère saisi et seulement là où ils conviennent, jamais après « . ». dpcc ne propose pas les modèles sans indication de contexte. L'acceptation insère le modèle par l'IDE, avec ses points et ses scripts. dpcc ne modifie pas les options de modèles de la boîte de dialogue Code Insight de l'IDE (voir [Code Insight de l'IDE](#code-insight-de-lide)). Voir [Utilisation](usage.md#modèles-de-code-de-lide). Prend effet immédiatement après OK, sans redémarrage. Verrouillé dans le mode Off. |
| Frequently and recently chosen entries first (entrées choisies fréquemment et récemment en tête) | `Learning` | `completion.learning` | activé | Pondération apprise : les entrées acceptées reçoivent un bonus dans le classement. À partir de 5 acceptations, une entrée est considérée comme « frequent » (fréquente). Enregistré dans `%APPDATA%\dpcc\usage.json`, au plus 5 000 entrées. |
| Bouton « Reset history » (réinitialiser l'historique) | – | – | – | À droite de « Frequently and recently chosen entries first ». Vide immédiatement la pondération apprise ; le bouton reste ensuite grisé jusqu'à la fermeture de la boîte de dialogue. |
| “Complete statement” command (Alt+Enter) (commande « compléter l'instruction ») | `StatementCommand` | – | activé | Alt+Entrée dans l'éditeur complète l'instruction au curseur et place le curseur sur la ligne suivante, en une seule étape d'annulation (voir [Utilisation](usage.md#compléter-linstruction)). Désactivé : Alt+Entrée reste à l'IDE. Ne modifie aucun réglage de l'IDE. Prend effet après OK, sans redémarrage. Utilisable dans les modes Plugin et Server, grisé en Off. La commande déclare aussi les variables locales à partir d'affectations (valeur de registre DeclareLocal). |
| Pressing Ctrl+Space again shows more (« un nouveau Ctrl+Espace affiche plus ») | `ListLevels` | – | activé | Un deuxième Ctrl+Espace au même endroit, tant que la liste est ouverte, ajoute les membres non visibles (marqués, à la fin) et les identificateurs de toutes les unités de l'index sans longueur minimale ; un troisième revient à la liste habituelle (voir [Utilisation](usage.md#afficher-plus-avec-ctrlespace)). Désactivé : chaque Ctrl+Espace redemande la liste habituelle. Côté plugin uniquement, aucune clé dans `settings.json`. Prend effet après OK, sans redémarrage. |
| Suggest chains for the expected type (« proposer des chaînes vers le type attendu ») | `ChainProposals` | `completion.chainProposals` | activé | Au niveau « plus », aussi des chaînes comme `Customer.Address.City` dont le résultat convient au type attendu : au plus deux points, groupe propre après les entrées qui conviennent directement, marque « chain » (voir [Utilisation](usage.md#afficher-plus-avec-ctrlespace)). En retrait sous « Pressing Ctrl+Space again shows more » et seulement disponible avec elle. Enregistré dans `settings.json` ; le serveur lit la même valeur. Désactivé : niveau 2 sans chaînes. |
| Filter the list by kind (Ctrl+→ / Ctrl+←) (« filtrer la liste par sorte ») | `KindFilter` | – | activé | Dans la liste ouverte, Ctrl+→ passe tour à tour aux méthodes, propriétés, champs/variables/constantes, types et de nouveau à toutes les entrées, Ctrl+← ou Ctrl+Maj+→ revient en arrière (voir [Utilisation](usage.md#filtrer-par-sorte)). Côté plugin seulement, DWORD du registre ; prend effet après OK sans redémarrage. Désactivé : les touches appartiennent à l'éditeur. |

## When accepting

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Add parentheses to methods (ajouter les parenthèses aux méthodes) | `AutoParentheses` | `completion.autoParentheses` | activé | Ajoute les parenthèses lors de l'acceptation d'une routine avec paramètres et ouvre l'aide aux paramètres ; un « ) » tapé juste devant fait sauter la parenthèse automatique. |
| Prefill arguments on accept (préremplir les arguments à l'acceptation) | `ArgumentPlaceholders` | – | désactivé | En retrait sous « Add parentheses to methods ». Lors de l'acceptation d'une routine avec paramètres, dpcc place entre les parenthèses un espace réservé par paramètre, prérempli avec une variable locale adaptée, sinon avec le nom du paramètre ; Tab passe au suivant. Seulement pour les routines sans surcharges ; les paramètres avec valeur par défaut sont omis. Prend effet après OK, sans redémarrage. Verrouillé dans le mode Off et tant que « Add parentheses to methods » est désactivé. |
| Accept with “(”, “;” and “.” (accepter avec « ( », « ; » et « . ») | `CommitCharacters` | `completion.commitCharacters` | activé | Caractères de validation : si l'entrée sélectionnée correspond de façon univoque, l'un de ces caractères l'accepte ; le caractère reste en place. Sinon, seul le caractère reste et la liste se ferme. |
| Add the unit to uses automatically (ajouter automatiquement l'unité à uses) | – (auparavant `AutoUses`) | `completion.autoUses` | activé | Pour les entrées qui affichent à droite « + » et le nom d'une unité (par exemple « + System.SysUtils »), dpcc ajoute cette unité dans `uses` lors de l'acceptation, dans la même étape d'annulation. Désactivé : ces entrées restent, seul le nom est inséré. S'applique de la même façon dans les modes Plugin et Server. Stocké dans `%APPDATA%\dpcc\settings.json` sous la clé que lit le serveur de langage (le serveur intégré comme `dpcc.LspServer.exe`) ; une valeur déjà définie là s'applique et apparaît sur la page. Prend effet après OK sans redémarrage, dès la liste suivante. Verrouillé dans le mode Off. |
| Never suggest and never add to uses (patterns separated by “;”): (ne jamais proposer ni ajouter à uses, motifs séparés par « ; ») | – | `completion.exclude` | vide | Liste d'exclusion : motifs pour des unités (`Winapi.*`, `Vcl.Imaging.pngimage`) et des symboles (`System.SysUtils.StrToIntDef`, `*.TFoo`), `*` = un nombre quelconque de caractères, casse indifférente. Les entrées qui ne seraient accessibles que par une nouvelle entrée `uses` disparaissent de la liste, les unités exclues aussi de la clause `uses`, et dpcc ne les ajoute jamais de lui-même. Si l'unité figure déjà dans `uses`, tout reste comme avant ; de même pour les membres après « . ». Champ sur toute la largeur sous le libellé, infobulle avec exemples. Stocké dans `%APPDATA%\dpcc\settings.json` (dans le fichier aussi sous forme de liste) ; le serveur de langage traduit les motifs à la lecture. Prend effet après OK sans redémarrage, dès la liste suivante. Verrouillé dans le mode Off. Voir [Utilisation](usage.md#liste-dexclusion). |

## Parameter hint and tooltip

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Parameter hint on “(” and “,” (aide aux paramètres sur « ( » et « , ») | `ParameterHints` | `completion.parameterHints` | activé | Désactivé : pas d'aide aux paramètres de dpcc, pas même via Ctrl+Maj+Espace ni après l'acceptation avec parenthèses. Dans Delphi 13, l'ouverture automatique sur « ( » et « , » n'atteint dpcc que si l'IDE appelle dpcc comme fournisseur (voir [Utilisation](usage.md#interaction-avec-delphilsp)) ; dans Delphi 12, dpcc reconnaît lui-même « ( » et « , » dans le code. |
| Own tooltip when hovering identifiers (infobulle propre au survol des identificateurs) | `HoverTooltip` | `editor.hoverTooltip` | activé | Infobulle de dpcc. Tant qu'elle est activée, dpcc désactive, dans les modes Plugin et Server, Help Insight et l'infobulle Symbol Insight de l'IDE (`Help Insight`, `Declaration Information`) et masque immédiatement, sans redémarrage, une fenêtre Help Insight qui apparaît quand même. Verrouillé dans le mode Off. |
| Show values while debugging (turns off the IDE's value tooltip) (afficher les valeurs pendant le débogage ; désactive l'infobulle de valeur de l'IDE) | `DebugHoverValues` | `debug.hoverValues` | activé | En retrait sous l'infobulle. Lorsque le programme est arrêté, la valeur de l'expression figure en haut de l'infobulle ; dpcc désactive alors l'évaluation d'expressions dans l'infobulle de l'IDE (`ToolTip Watches`). Qui veut l'infobulle de valeur de l'IDE désactive cette option. Verrouillé tant que « Own tooltip … » est désactivé. |
| Popup appearance: (apparence des fenêtres contextuelles) | `PopupLook` | `editor.popupLook` | Subtle | « Intense » (`intense`, intense), « Subtle » (`subtle`, discret), « Plain » (`plain`, sobre). Détermine l'intensité des couleurs des fenêtres de dpcc : liste de complétion, infobulle et aide aux paramètres, ainsi que les marques d'espaces réservés dans l'éditeur. Ce que change chaque niveau est décrit sous [Apparence des fenêtres contextuelles](#apparence-des-fenêtres-contextuelles). Après OK, s'applique dès la prochaine ouverture d'une fenêtre. Une valeur inconnue dans le registre compte comme Subtle. Verrouillé dans le mode Off. |

### Apparence des fenêtres contextuelles

| Niveau | Effet |
|---|---|
| Intense (intense) | Les zones mises en évidence – la ligne sélectionnée de la liste, l'en-tête de l'infobulle et la surcharge sélectionnée de l'aide aux paramètres – ont l'aspect du niveau Subtle et reçoivent en plus une barre épaisse dans la couleur d'accentuation, placée tout en haut de la fenêtre de l'infobulle, à gauche de la ligne dans la liste et au bord gauche dans l'aide aux paramètres. En dehors de ces zones, la colonne du type d'entrée affiche une couleur par groupe, les marques à droite sont en couleur (y compris « + Unit » pour une unité manquante), les noms de types et de paramètres ont leur propre couleur et le paramètre actif repose sur un fond d'accentuation. |
| Subtle (discret, par défaut) | Les mêmes éléments, atténués : fond d'accentuation léger pour la ligne sélectionnée et l'en-tête, noms de types et de paramètres dans une couleur atténuée. La colonne du type d'entrée est estompée ; seuls les avertissements et les erreurs sont en couleur. |
| Plain (sobre) | Presque sans couleur : ligne sélectionnée et en-tête sur fond gris clair, noms de types et de paramètres dans la couleur du texte, mots-clés des signatures seulement en gras. Les erreurs restent en rouge. |

Les lignes d'erreur gardent la couleur d'erreur aux trois niveaux. Les fenêtres propres à l'IDE ne sont pas
concernées : l'infobulle Symbol Insight de l'IDE (lorsque l'infobulle propre est désactivée), la liste Code Insight de
l'IDE et la fenêtre des messages. Là, c'est l'IDE qui décide des couleurs.

## Index

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Additional source folders (separated by “;”, including subfolders): (dossiers source supplémentaires, séparés par « ; », sous-dossiers compris) | – | `index.extraSourceFolders` | vide | Dossiers contenant le code source de bibliothèques qui n'existent sinon qu'en `.dcu` (DUnitX, DUnit, FireDAC, composants). Les sous-dossiers comptent aussi (sans `.git`, `__history`, `__recovery`) ; `$(Nom)` et `%Nom%` sont résolus. « + Unit » propose leurs unités ; elles sont chargées à la demande et ont leur propre cache. Enregistré dans `%APPDATA%\dpcc\settings.json` (dans le fichier aussi sous forme de liste), pas dans le registre ; le serveur reconstruit l'index sans redémarrage. Remplace l'ancien interrupteur `index.officeAndWinRt` : les bibliothèques de types Office et WinRT figurent toujours dans le catalogue. Verrouillé dans le mode Off. Voir [Index et cache](index-cache.md#dossiers-source-supplémentaires). |
| Bouton « Rebuild index » (reconstruire l'index) | – | – | – | Demande confirmation, supprime tous les caches d'index et reconstruit l'index. Dans le mode Server, il vise le stockage de `dpcc.LspServer.exe` (`%LOCALAPPDATA%\dpcc.LspServer`), sinon celui du plugin. Le bouton lui-même ne dépend pas du mode de fonctionnement. Voir [Index et cache](index-cache.md#reconstruire-lindex). |

## IDE

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Bouton « Check now » (vérifier maintenant) | – | – | – | À sa droite, les lignes d'état : mode et fournisseur, si un changement attend encore le redémarrage de Delphi (comparé au fournisseur avec lequel travaille l'IDE en cours), ce que dpcc a réglé dans l'IDE et le résultat de la vérification (par exemple « 1 difference: Auto Code Completions »). La ligne s'agrandit avec le texte ; dans la police de la boîte de dialogue, en gris. Si, dans Delphi 12, un changement de mode est en attente, la première ligne d'état le dit (« Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin. », le mode Server s'applique après le redémarrage de Delphi 12 ; d'ici là, dpcc continue de travailler dans le mode Plugin) au lieu de décrire le mode choisi comme déjà effectif. Lu à l'ouverture de la page ; le bouton relit et mesure aussi de nouveau la phrase sous le [mode de fonctionnement](#mode-de-fonctionnement). Lit seulement, ne modifie rien ; ne dépend pas du mode de fonctionnement. Voir [Ce que dpcc modifie dans l'IDE](#ce-que-dpcc-modifie-dans-lide). |
| Ctrl+click: help out when the IDE does not jump (Ctrl+clic : aider quand l'IDE ne saute pas) | `CtrlClickAssist` | – | activé | Delphi 12 seulement ; dans Delphi 13, la ligne manque et une valeur enregistrée est conservée. Dans Delphi 12, l'IDE interroge DelphiLSP pour Ctrl+clic, même dans les modes Plugin et Server, jamais dpcc. Activé : lors d'un Ctrl+clic gauche sur un mot, dpcc interroge son serveur de langage en arrière-plan et saute lui-même si, 0,3 seconde après le relâchement du bouton de la souris, l'IDE se trouve toujours dans le même fichier à la position du clic. Si l'IDE a sauté, si la cible est la position du clic elle-même, ou si un clic plus récent ou une saisie est intervenu entre-temps, dpcc ne fait rien. dpcc ne modifie pas le clic de l'IDE. Agit après OK sans redémarrage ; grisé dans le mode Off. Voir [Coup de pouce dans Delphi 12](usage.md#coup-de-pouce-dans-delphi-12). |
| Offer knowledge to other plugins (offrir des connaissances aux autres plugins) | `KnowledgeService` | – | activé | Activé : dpcc enregistre le composant `DpccKnowledgeService` sous `Application`. D'autres plugins de l'IDE 32 bits (par exemple StaticCodeAnalyser) l'interrogent pour savoir quelles unités déclarent un identificateur ; dpcc répond depuis son index et attend au plus 0,25 seconde. Seulement des connaissances : aucun message, aucune modification du code source. Désactivé : aucun composant. Agit après OK sans redémarrage. Voir [Service de connaissances pour d'autres plugins](lsp-server.md#service-de-connaissances-pour-dautres-plugins). |
| Log the flow (log file) (journaliser le déroulement) | `Diagnose` | – | désactivé | Pour chaque action (Ctrl+clic ou « Find Declaration », complétion, survol, aide aux paramètres), écrit chaque étape, de l'appel de l'IDE jusqu'au résultat, dans le journal de diagnostic à côté du BPL du plugin. Aucun code source, sauf le mot à la position. Le même DWORD que l'ancien `Diagnose` = 1 réglé à la main : une valeur réglée ainsi apparaît cochée. Agit immédiatement après OK, sans redémarrage ; la fenêtre Messages nomme alors le fichier, l'infobulle de la case aussi. Ne dépend pas du mode de fonctionnement. Voir [Dépannage](troubleshooting.md#journal-du-déroulement). |

## Valeurs fixes

Ces options ne figurent plus sur la page. Elles ont une valeur fixe, leur ancienne valeur par défaut :

- **Delay before automatic opening (délai avant l'ouverture automatique, par exemple après « . ») : 150 ms**
  (`OpenDelayMs`, `completion.openDelayMs`). Ne vaut que pour l'ouverture automatique (après « . » et pendant la
  saisie), pas pour Ctrl+Espace. dpcc n'ouvre automatiquement que dans les modes Plugin et Server ; dans le mode
  Off, dpcc n'ouvre aucune liste (voir [Utilisation](usage.md#interaction-avec-delphilsp)).
- **Pin favorites with Ctrl+D (épingler les favoris avec Ctrl+D) : activé** (`Favorites`, `completion.favorites`).
  Ctrl+D dans la liste ouverte épingle ou détache ; les favoris restent enregistrés dans
  `%APPDATA%\dpcc\favorites.json`. Voir [Utilisation](usage.md#favoris).
- **Inherited members ranked lower and grouped by class (membres hérités relégués et groupés par classe) : activé**
  (`GroupInherited`, `completion.groupInherited`). Sans début saisi : membres propres d'abord, puis un groupe
  « Inherited from … » (hérité de …) par ancêtre. Avec un début, à qualité égale, le membre propre passe avant le
  membre hérité.
- **Show the branch of variant record fields (afficher la branche des champs de record variants) : activé**
  (`CompletionVariantBranch`, `completion.variantBranch`). Pour les champs de la partie variante d'un record
  (`case … of`), la marque « branch 0 », « branch 1 », etc. (branche 0, branche 1) est affichée.
- **List mode applies to (le mode de liste s'applique à) : member lists after “.” (listes des membres après « . »)**
  (`CompletionListScope`, `completion.listMode.scope` = `members`). « While typing, show » n'agit que là.
- **Preview of the selected entry in the editor (aperçu de l'entrée sélectionnée dans l'éditeur) : supprimé**
  (auparavant `Preview`, `completion.preview`, en dernier lieu désactivé de façon fixe). Depuis le nettoyage des
  réglages, le code correspondant a lui aussi disparu.
- **Fix the case when accepting (corriger la casse lors de l'acceptation ; showmessage → ShowMessage) : activé**
  (`FixCase`, `completion.fixCase`). Remplace le mot saisi par la graphie de la déclaration.
- **Match and colour Format placeholders in the parameter hint (associer et colorer les espaces réservés de Format
  dans l'aide aux paramètres) : activé** (`FormatPlaceholders`, `completion.formatPlaceholders`). Ligne indiquant
  l'espace réservé sous le curseur, avertissements, même couleur pour l'espace réservé et l'argument ; seulement tant
  que « Parameter hint on “(” and “,” » est activé.
- **XMLDoc: max. lines before scrolling (XMLDoc : nombre maximal de lignes sans défilement) : 0 = écran**
  (`XmlDocMaxLines`, `hints.xmlDocMaxLines`). 0 à 50. Au-delà, l'infobulle défile avec la molette de la souris.
  0 : seule la place à l'écran limite. Ne figure plus sur la page, mais reste réglable via `hints.xmlDocMaxLines`
  dans `%APPDATA%\dpcc\settings.json` ; le serveur lit lui-même le fichier.

Réglables uniquement dans `%APPDATA%\dpcc\settings.json`, jamais sur la page ni dans le registre ; dpcc n'écrit jamais
ces clés :

- **Vos propres routines d'aide pour les noms de champs et de paramètres : vide** (`completion.fieldNameRoutines`).
  Liste d'entrées `{ "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 }` : `name` est la routine (avec un point,
  une méthode), `nameIndex` l'argument qui contient le nom, `dataSetIndex` celui qui contient l'ensemble de données
  (tous deux à partir de 0 ; sans `dataSetIndex`, l'objet avant le point), `kind` `"field"` (par défaut) ou
  `"param"`. Dans l'argument de nom, la liste propose alors des noms de champs ou de paramètres. dpcc ignore les
  entrées non valides sans message. Voir [Utilisation](usage.md#fieldbyname-et-fiches).
- **Fichiers de schéma pour `select *` : vide** (`completion.schemaFiles`). Scripts SQL avec `CREATE TABLE …` comme
  schéma pour `FieldByName` et les endroits apparentés avec `select *`. Chemins ou motifs avec `*` et `?` dans le nom
  de fichier, plus un dossier `**` pour des sous-dossiers de profondeur quelconque (`db/**/*.sql`),
  relatifs au dossier du projet (sans projet, à la racine de l'espace de travail) ou absolus ; `/` ou `\`
  (en JSON `\\`). Un texte séparé par `;` est aussi accepté. Pour un même nom de table, le fichier listé en dernier
  l'emporte. Prend effet après l'enregistrement de `settings.json`, sans redémarrage. Voir
  [Utilisation](usage.md#fieldbyname-et-fiches).

## Après la mise à jour

- L'ancienne répartition en **General**, **Completion**, **Insertion** et **Hints** n'existe plus, pas plus que
  l'arborescence, le champ de recherche, la ligne « Filter: » (filtre), le marquage des valeurs modifiées avec
  « Reset to default » (rétablir la valeur par défaut) par clic droit, la liste « Pinned favorites » (favoris
  épinglés), le bouton « Reset widths » (réinitialiser les largeurs) et l'interrupteur « Allow experimental
  features » (autoriser les fonctions expérimentales ; la clé `experimental.enabled` dans `settings.json` reste
  valable).
- « XMLDoc when opened » (XMLDoc à l'ouverture, `hints.xmlDocExpand`, auparavant `hints.xmlDocFull`) a été
  supprimé : l'infobulle affiche toujours le XMLDoc déplié. Une ancienne valeur dans `settings.json` reste en place
  et est ignorée sans message ; dpcc n'écrit plus la clé.
- Qui avait modifié l'une des options désormais [fixes](#valeurs-fixes) perd cette modification sans message. Les
  anciennes valeurs sous `HKCU\Software\dpcc\IdePlugin` restent en place et sont ignorées.
- L'interrupteur principal « Code Insight by dpcc » a cédé la place au [mode de fonctionnement](#mode-de-fonctionnement) :
  activé correspond à Plugin, désactivé à Off ; Server est nouveau. Le mode s'applique par version de Delphi ; dpcc
  reprend l'ancienne valeur `Enabled` au premier démarrage (voir [Stockage](#stockage)).
- OK n'enregistre plus que les valeurs de la page : le mode de fonctionnement de la version de Delphi en cours,
  19 options dans le registre et cinq dans `settings.json` (`index.extraSourceFolders`, `completion.keywords`,
  `completion.autoUses`, `completion.exclude`, `completion.chainProposals`). Auparavant, chaque OK écrivait environ 600 valeurs de registre
  (y compris des réglages masqués d'anciens onglets, des raccourcis, des interrupteurs de modules et des
  interrupteurs expérimentaux) ainsi que des clés du serveur dans `settings.json` : `slashCommands.enabled`,
  `codeLens.metrics`, `metrics`, `experimental.enabled`, `compiler.onSave`, `architecture.*`, `query.enabled`,
  `ruleChecks.enabled`, `hotspots.*`, `references.*`, `navigation.*`, `tests.*`, `issues.*` et `vcs.*`. Toutes ces
  valeurs restent en place : dpcc ne lit plus les anciennes valeurs de registre, et le serveur continue de lire les
  clés de `settings.json` sans message. En leur absence, ses valeurs par défaut s'appliquent ; elles correspondent à
  celles que le plugin écrivait auparavant.
- « Show values while debugging » (afficher les valeurs pendant le débogage) ne dépend plus que de sa propre option
  (et, sur la page, de l'infobulle propre). L'ancien interrupteur de module masqué `debug.enabled` (valeur de
  registre `DebugEnabled`) ne la désactive plus.
- dpcc n'écrit plus l'historique des réglages `%APPDATA%\dpcc\settings-history.json`. Un fichier existant reste en
  place et peut être supprimé.
- Nouveau dans la section **IDE** : « Offer knowledge to other plugins » (offrir des connaissances aux autres plugins ;
  valeur de registre `KnowledgeService`, activé par défaut ; voir [IDE](#ide)).
- Nouveau dans la section **IDE**, Delphi 12 seulement : « Ctrl+click: help out when the IDE does not jump »
  (Ctrl+clic : aider quand l'IDE ne saute pas ; valeur de registre `CtrlClickAssist`, activé par défaut ; voir
  [IDE](#ide)).
- Nouveau dans la section **IDE** : « Log the flow (log file) » (journaliser le déroulement). Il active le même
  journal de diagnostic que la valeur de registre `Diagnose` = 1, réglée jusqu'ici uniquement à la main, désormais
  sans redémarrage. Depuis, OK écrit aussi `Diagnose` ; si vous aviez réglé la valeur à la main, la case apparaît
  cochée.
- Nouveau dans la section **Completion** : « Open automatically after the dot » et « Show reserved words in the
  list ». dpcc masque les champs correspondants dans la boîte de dialogue Code Insight de l'IDE (voir
  [Code Insight de l'IDE](#code-insight-de-lide)).
- Valeurs de départ des deux interrupteurs : une seule fois au premier démarrage après la mise à jour où le mode
  Plugin ou Server s'applique (dans le mode Off, dpcc ne lit ni n'écrit rien pour cela), depuis le jeu
  de DelphiLSP de la version en cours (`HKCU\<base>\Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` ;
  avec un profil propre, `bds -r`, sa clé de base).
  - « Open automatically after the dot » = `Auto Code Completions` et `Auto Invoke` (les deux activés).
  - « Show reserved words in the list » = `Show Reserved Words`.
  - Une valeur absente compte comme activée.
  - S'il existe un marqueur `IdeSet <version> <clé>\<valeur>` pour l'une des valeurs, c'est la valeur mémorisée
    d'avant (celle de l'utilisateur) qui s'applique, pas celle écrite par dpcc ; sans valeur d'avant, activé.
  - Si `completion.keywords` figurait déjà dans `settings.json`, cette valeur s'applique ; dpcc ne lit rien de l'IDE
    pour elle.
  - Ensuite, dpcc ne relit plus jamais ces valeurs dans l'IDE. Les marqueurs `IdeAdopted OpenAfterDot` et
    `IdeAdopted CompletionKeywords` (DWORD 1, par interrupteur, pour toutes les versions de Delphi) le consignent. La
    version de Delphi qui démarre en premier dans le mode Plugin ou Server fournit donc les valeurs de départ. La
    ligne du journal est « Startwerte aus den Code-Insight-Optionen der IDE übernommen (einmalig, …):
    OpenAfterDot = …; CompletionKeywords = … » (les lignes du journal sont toujours en allemand).
- Fonctions de l'IDE dans le jeu de dpcc, seulement sous **Delphi 13** et seulement dans les modes Plugin et Server :
  si `Auto-block Completion`, `Block Wrap Style`, `Code Templates`, `Auto Complete Templates` ou `Sync Edit Hints`
  manquent dans `Code Insight\Borland.EditOptions.Pascal`, dpcc reprend une fois la valeur du jeu de DelphiLSP au
  premier démarrage.
  - Seulement dans les lacunes : les valeurs existantes restent, une clé absente n'est pas créée.
  - Sans marqueur `IdeSet` : la valeur appartient ensuite à l'utilisateur, Off ne la remet pas en arrière.
  - Le marqueur `IdeAdopted 37.0 IdeFeatures` consigne que c'est fait, même si rien ne manquait. En général le jeu
    est complet ; le journal indique alors « IDE-Funktionen: im Satz von dpcc nichts zu übernehmen ».
- **Delphi 12** : dpcc n'écrit rien pour cela. Sous Delphi 12, DelphiLSP reste le gestionnaire même dans les modes
  Plugin et Server (et dpcc indique comme jeu d'options celui de DelphiLSP) ; la complétion de blocs et les modèles y
  suivent donc, sans reprise, les valeurs réglées pour DelphiLSP (voir
  [Code Insight de l'IDE](#code-insight-de-lide)). Les marqueurs que des versions antérieures ont créés sous
  Delphi 12 pour `Code Insight\Borland.EditOptions.Pascal` sont nettoyés par dpcc au prochain démarrage (valeur
  rétablie, ou supprimée si elle n'existait pas auparavant ; dans le journal « aufgeräumt (alter Ort) »).
- **Delphi 12, modes Plugin et Server** : depuis cette version, le gestionnaire Code Insight reste DelphiLSP (voir
  [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)). Si `dpcc.CodeInsight` était inscrit jusqu'ici,
  dpcc le remet sur DelphiLSP au démarrage suivant (effet après un nouveau redémarrage) et désactive dans le jeu de
  DelphiLSP « Auto invoke » (appel automatique) et « Code parameters » (paramètres de code). Son marqueur pour le
  fournisseur disparaît.
- **Mode Server** : depuis cette version, le plugin lance lui-même `dpcc.LspServer.exe` et affiche les fenêtres de
  dpcc. La redirection de `DelphiLSP.exe` et les options Code Insight propres à l'ancien mode Server n'existent plus.
  dpcc reprend une fois l'état de l'ancien mode Server au premier démarrage (voir [Basculer](#basculer) et
  [Serveur LSP](lsp-server.md#ce-qui-a-changé)).
- Depuis cette version, `usage.json` suit la même règle que `settings.json` (voir [Stockage](#stockage)) ; pour les
  utilisateurs ordinaires, c'est le même emplacement qu'avant, `%APPDATA%\dpcc`.
- « Add the unit to uses automatically » est désormais stocké sous `completion.autoUses` dans `settings.json` au lieu
  de la valeur de registre `AutoUses`, car `dpcc.LspServer.exe` le lit aussi. dpcc copie une fois dans le fichier une
  valeur de registre existante au premier démarrage, dans chaque mode de fonctionnement et sans qu'il faille ouvrir la
  page (dans le journal « Einstellungen: AutoUses aus der Registry nach settings.json übernommen
  (completion.autoUses) »). Si la clé figure déjà dans le fichier, elle s'applique et dpcc ne copie rien. La valeur de
  registre reste en place et n'est plus écrite.
- Toutes les options de la page sont désormais utilisables dans les modes Plugin et Server (auparavant, la plupart
  étaient grisées en Server) ; en Off, elles restent grisées (voir [La page](#la-page)).
- « Finish incomplete properties » (`Finish properties`) est commun à tous les fournisseurs sous
  `<base>\Class Completion` ; dpcc n'y touche pas.

## Stockage

| Emplacement | Contenu |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | toutes les options de la page sauf `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` et `completion.chainProposals`, dont `OpenAfterDot` (« Open automatically after the dot »). En plus, les marqueurs de la reprise unique depuis l'IDE (`IdeAdopted OpenAfterDot`, `IdeAdopted CompletionKeywords`, `IdeAdopted 37.0 IdeFeatures`, DWORD 1 ; voir [Après la mise à jour](#après-la-mise-à-jour)) et les marqueurs `IdeAdopted <version> TooltipMarkers` et `IdeAdopted <version> ServerProcess` (DWORD 1 ; voir [Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)) ; OK ne les écrit pas. Interrupteurs et nombres en DWORD (interrupteurs 0/1), choix en texte (`CompletionListMode` : `filter`, `all`, `rest` ; `PopupLook` : `intense`, `subtle`, `plain` ; le mode de fonctionnement par version sous `OperatingMode 23.0` ou `OperatingMode 37.0` : `off`, `plugin`, `server`). L'ancien interrupteur principal `Enabled` (DWORD, commun à toutes les versions) n'est plus que lu, voir plus bas. En plus, les marqueurs pour les réglages de l'IDE (plus bas) et `PathOverrideBackup` de `Tools\IdePath.ps1`. Lu seulement, jamais écrit : l'interrupteur de support `LogNames` (voir [Dépannage](troubleshooting.md)), `FpuGuard` (DWORD, protection anti-plantage virgule flottante dans Delphi 12 : 1 = activée, 0 = désactivée, absent = activée ; la variable d'environnement `DPCC_FPUGUARD` prime ; voir [Dépannage](troubleshooting.md#protection-anti-plantage-virgule-flottante-delphi-12)) et `DeclareLocal` (DWORD, « déclarer une variable locale à partir d'une affectation » pour Alt+Entrée et l'entrée de liste « Create var Nom: Type », ainsi que la déclaration des noms de paramètres inconnus avec « Préremplir les arguments » : 1 = activé, 0 = désactivé, absent = activé ; prend effet sans redémarrage ; voir [Utilisation](usage.md#déclarer-une-variable-locale-à-partir-dune-affectation)). `Diagnose` (« Log the flow (log file) ») fait désormais partie des valeurs de la page ; OK l'écrit sous forme 0 ou 1, une valeur réglée à la main reste valable. Les anciennes valeurs des options fixes et des options supprimées restent en place, mais sans effet ; dpcc ne les écrit plus. |
| `%APPDATA%\dpcc\settings.json` | `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` et `completion.chainProposals` (tous depuis la page) et `hints.xmlDocMaxLines`, `completion.fieldNameRoutines`, `completion.schemaFiles` (réglables uniquement dans le fichier, voir [Valeurs fixes](#valeurs-fixes)). Si `completion.keywords` manque dans le fichier, une valeur de registre `CompletionKeywords` s'applique, sinon activé. Si `completion.autoUses` manque, dpcc copie une fois au démarrage une valeur de registre `AutoUses` dans le fichier (voir [Après la mise à jour](#après-la-mise-à-jour)) ; sans elle, activé s'applique. Le serveur de langage de dpcc (le serveur intégré comme `dpcc.LspServer.exe`) lit lui-même le fichier. dpcc lit seulement `hints.xmlDocMaxLines`, `completion.fieldNameRoutines` et `completion.schemaFiles` et n'écrit jamais ces clés ; si `hints.xmlDocMaxLines` manque dans le fichier, une valeur de registre `XmlDocMaxLines` d'une version antérieure s'applique, sinon 0. dpcc ne touche pas aux autres clés du fichier. Une ancienne valeur `hints.xmlDocExpand` ou `hints.xmlDocFull` reste sans effet. |
| `%APPDATA%\dpcc\settings-history.json` | uniquement issu de versions antérieures : états antérieurs des réglages. dpcc n'écrit ni ne lit plus ce fichier ; il peut être supprimé. |
| `%APPDATA%\dpcc\usage.json` | historique de la pondération apprise. L'emplacement suit la même règle que `settings.json` (variable d'environnement `APPDATA`) ; si elle manque, dpcc ne garde l'historique qu'en mémoire. |
| `%APPDATA%\dpcc\favorites.json` | favoris épinglés |

Un fichier `usage.json` ou `favorites.json` inutilisable est déplacé par dpcc à côté, sous le nom `….defekt`, et dpcc
repart de zéro. Un fichier verrouillé n'est pas écrasé.

Le serveur de langage de dpcc lit en outre `delphiVersion` et `rtlSourcePath` dans `settings.json` ; ils comptent
surtout dans les éditeurs autres que Delphi (voir
[Serveur LSP › Version de Delphi et installation](lsp-server.md#version-de-delphi-et-installation)). La page ne les
affiche pas, et dpcc ne les écrit jamais. Rien ne change pour le plugin dans Delphi 12 et 13 : la version de Delphi y
est fixée par l'IDE, et `rtlSourcePath` ne s'applique que si le serveur ne trouve aucune installation de Delphi.

Mode de fonctionnement au premier démarrage d'une version :

- Si la version de Delphi n'a pas encore sa propre valeur `OperatingMode <version>`, l'ancien `Enabled` s'applique :
  0 → Off, toute autre valeur → Plugin. Si `Enabled` manque aussi, Server s'applique (voir plus bas). Une valeur
  illisible compte comme une valeur manquante. Une valeur `OperatingMode <version>` enregistrée s'applique sans
  changement ; les installations existantes gardent leur état.
- dpcc écrit aussitôt le résultat sous le nom de la version au premier démarrage. `Enabled` reste ensuite en place
  sans changement et n'est plus écrit.
- S'il n'existe ni valeur propre ni `Enabled` (premier démarrage après l'installation), Server s'applique, et dpcc
  règle l'IDE comme après « Server » avec OK. Dans Delphi 13, il règle le fournisseur Code Insight de l'IDE sur dpcc
  (`dpcc.CodeInsight`) et pose les [réglages](#réglages-dans-les-modes-plugin-et-server) ; cela prend effet après le
  redémarrage de Delphi, et l'onglet **dpcc** de la fenêtre Messages le dit (« dpcc switched the IDE's Code Insight
  provider to dpcc; takes effect after restarting Delphi. », dpcc a basculé le fournisseur Code Insight de l'IDE sur
  dpcc ; effet après le redémarrage de Delphi). Dans Delphi 12, le fournisseur reste DelphiLSP ; dpcc ne pose que les
  réglages, que l'IDE ne lit qu'au démarrage suivant (« Delphi 12: dpcc changed Code Insight options of the IDE (…).
  The IDE reads them only at the next start of Delphi 12; until then the previous ones apply. », Delphi 12 : dpcc a
  modifié des options Code Insight de l'IDE (…) ; l'IDE ne les lit qu'au prochain démarrage de Delphi 12, d'ici là
  les précédentes s'appliquent). Dans le journal : « Betriebsart für Delphi <Scope>: kein gespeicherter Wert und kein
  früherer Hauptschalter, Vorgabe Server » et « IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe
  Server ».
- Si dpcc ne trouve pas `dpcc.LspServer.exe`, Server ne peut pas être choisi et Plugin s'applique comme avant : dpcc
  bascule le fournisseur sur dpcc, ce qui prend effet après le redémarrage de Delphi (dans Delphi 12, le fournisseur
  reste DelphiLSP ; dpcc ne règle que les options, qui s'appliquent elles aussi après le redémarrage). Dans le
  journal : « Betriebsart für Delphi <Scope>: kein gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server
  nicht wählbar (dpcc.LspServer.exe nicht gefunden), deshalb Plugin » et « IDE-Kontext: erster Start ohne gespeicherte
  Betriebsart, Vorgabe Plugin ».

Tout remettre aux valeurs par défaut : fermer l'IDE et supprimer la clé `HKCU\Software\dpcc\IdePlugin` ainsi que
`settings.json`. Auparavant, choisir le mode Off, confirmer avec OK et redémarrer Delphi une fois, afin que dpcc rende
le fournisseur (Delphi 13) et les réglages de l'IDE (voir plus bas). Au démarrage suivant, la valeur par défaut Server
s'applique de nouveau (Plugin sans `dpcc.LspServer.exe`), comme décrit plus haut.

## Ce que dpcc modifie dans l'IDE

dpcc fonctionne, pour chaque version de Delphi, dans l'un de trois [modes de fonctionnement](#mode-de-fonctionnement)
qui s'excluent. Le mode se choisit sur la page ; au démarrage de Delphi, dpcc l'accorde avec le fournisseur Code
Insight choisi pour Delphi dans les options de l'IDE (valeur `Insight Manager` sous
`HKCU\<base>\Editor\Source Options\Borland.EditOptions.Pascal`). C'est identique pour Delphi 12
(`<base>` = `Software\Embarcadero\BDS\23.0`) et Delphi 13 (`…\BDS\37.0`).

| Mode | Fournisseur de l'IDE | dpcc | Ce que dpcc modifie dans l'IDE |
|---|---|---|---|
| Off | DelphiLSP (par défaut de l'IDE) ou un autre fournisseur | aucune fenêtre, aucun serveur de langage | Il annule ce qu'il a lui-même modifié. Il ne fait que vérifier les valeurs dont DelphiLSP a besoin et écrit le résultat dans le journal. |
| Plugin | Delphi 13 : dpcc (`dpcc.CodeInsight`) ; Delphi 12 : DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | serveur de langage intégré, liste, infobulle et aide aux paramètres propres ; dans Delphi 12 à côté de DelphiLSP | Il règle les options du tableau [Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server). Dans Delphi 12, il remet un autre fournisseur sur DelphiLSP, jamais sur dpcc. |
| Server | comme Plugin | `dpcc.LspServer.exe` comme processus séparé, démarré par le plugin (sans l'EXE, le serveur de langage intégré) ; les mêmes fenêtres que Plugin | Comme dans Plugin. Un passage entre Plugin et Server n'écrit rien dans l'IDE. |

Il n'existe pas d'Open Tools API pour ces réglages : ils se trouvent dans le registre de l'IDE et sont lus au
démarrage de l'IDE. dpcc les y lit et les y écrit, indépendamment de la version, via la clé de base de l'IDE en cours.

### Basculer

- **Plugin** ou **Server** et OK, alors que Off s'appliquait : dpcc bascule le fournisseur de l'IDE sur dpcc
  (`Insight Manager` = `dpcc.CodeInsight`) et règle les options. Le fournisseur précédent est mémorisé. Dans
  Delphi 12, il ne règle que les options ; le fournisseur reste DelphiLSP (un autre fournisseur passe sur DelphiLSP,
  sans marqueur).
- **Off** et OK, alors que Plugin ou Server s'appliquait : dpcc rétablit le fournisseur (celui mémorisé, sinon
  DelphiLSP) et annule ses autres modifications ; ensuite, les valeurs d'avant dpcc sont de nouveau en place. Dans
  Delphi 12, le fournisseur est déjà DelphiLSP ; seules les options reviennent en arrière. dpcc arrête un
  `dpcc.LspServer.exe` en cours.
- **Entre Plugin et Server** : rien ne change pour l'IDE ; dpcc n'écrit ni fournisseur, ni options, ni marqueurs.
  Dans Delphi 13, le passage prend effet immédiatement avec OK : dpcc arrête le serveur de langage en cours et
  démarre l'autre, sans que l'IDE attende. D'ici là, la phrase indique « … for now … answers, until dpcc stops this
  language server. » (pour l'instant c'est … qui répond, jusqu'à ce que dpcc arrête ce serveur de langage). Dans
  Delphi 12, le passage prend effet après le redémarrage (voir plus bas).
- Depuis ou vers **Off**, le fournisseur change dans Delphi 13. Cela prend effet avec OK si le champ
  « Code Insight Manager » de l'IDE a suivi dans la même boîte de dialogue (voir [Les deux emplacements dans la boîte de
  dialogue des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)), sinon après le redémarrage de
  Delphi : si la page Code Insight de l'IDE n'a pas été affichée avec le langage Delphi dans la même boîte de dialogue.
- Dans **Delphi 12**, tout changement de mode ne prend effet qu'après le redémarrage de Delphi 12 : l'IDE ne lit ses
  options Code Insight qu'au démarrage. OK enregistre le choix et écrit le registre pour le prochain démarrage ;
  d'ici là, la session continue de travailler dans le mode avec lequel elle a commencé (les fenêtres de dpcc et le
  serveur de langage de dpcc restent tels quels). L'onglet **dpcc** le dit en une ligne (« Mode Server takes effect
  after restarting Delphi 12; until then dpcc keeps working in mode Plugin. » (le mode Server s'applique après le
  redémarrage de Delphi 12 ; d'ici là, dpcc continue de travailler dans le mode Plugin)) ; si l'on choisit de nouveau
  le mode du démarrage, il indique qu'aucun changement n'est plus en attente (« Mode Plugin selected: this is the mode
  dpcc has been working in since Delphi 12 started; no switch is pending any more. » (mode Plugin choisi : c'est le
  mode dans lequel dpcc travaille depuis le démarrage de Delphi 12 ; plus aucun changement n'est en attente)). Le
  fournisseur ne change jamais dans Delphi 12 (toujours DelphiLSP).
- **Qui répond en ce moment** figure sous forme de phrase mesurée dans l'onglet **dpcc** et sur la page sous le [mode
  de fonctionnement](#mode-de-fonctionnement) : une fois après le démarrage de Delphi, puis seulement lorsque la
  phrase change : quand le serveur de langage de dpcc tourne, quand `dpcc.LspServer.exe` se termine de lui-même
  (« … dpcc.LspServer.exe (PID n) has ended, dpcc restarts it with the next request. »), ou après OK. Tant que le
  serveur de langage est en train de démarrer, dpcc n'écrit pas la phrase dans l'onglet. Il n'y a pour cela ni
  fenêtre, ni marque dans la liste. `dpcc.log` contient la même phrase en allemand (« Betriebsart: Server gewählt; es
  antwortet … ») ; avec « Log the flow (log file) », le journal de diagnostic contient en plus une ligne avec toutes
  les valeurs (« Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam Server; Sprachserver von dpcc läuft
  (dpcc.LspServer.exe); dpcc.LspServer.exe läuft (PID n) (gefunden); DelphiLSP läuft (PID n); Fall passt »).
- Si dpcc a dû écrire des options de l'IDE dès le démarrage dans **Delphi 12** (premier démarrage après
  l'installation, anciennes valeurs), l'IDE les a déjà lues pour cette session. La fenêtre Messages les nomme alors
  comme après OK (« Delphi 12: dpcc changed Code Insight options of the IDE (…). The IDE reads them only at the next
  start of Delphi 12; until then the previous ones apply. » (Delphi 12 : dpcc a modifié des options Code Insight de
  l'IDE ; l'IDE ne les lit qu'au prochain démarrage de Delphi 12, d'ici là les anciennes s'appliquent)).
- **État de l'ancien mode Server** (du temps de la redirection de `DelphiLSP.exe`) : au premier démarrage avec cette
  version, dpcc le reprend une fois par version de Delphi et par profil de registre ; le mode reste Server.
  - **Delphi 12** : dpcc modifie les six options Code Insight que l'ancien mode Server avait activées : « Auto
    invoke », « Code parameters » et les trois infobulles passent à `False` (les valeurs attendues de
    [Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)), « Code completion »
    revient à la valeur d'avant dpcc. Une ligne de l'onglet **dpcc** les nomme (« Delphi 12: dpcc changed Code
    Insight options of the IDE (Auto Invoke, Auto Code Parameters, Help Insight, Declaration Information, ToolTip
    Watches, Auto Code Completions). The IDE reads them only at the next start of Delphi 12; until then the previous
    ones apply. »). Elles prennent donc effet après un redémarrage de plus ; au deuxième démarrage, la ligne
    n'apparaît plus. Si une valeur convient déjà, dpcc ne l'écrit pas et la ligne ne la nomme pas.
  - **Delphi 13** : dpcc bascule le fournisseur sur dpcc (« dpcc switched the IDE's Code Insight provider to dpcc;
    takes effect after restarting Delphi. ») et règle les options comme dans Plugin.
  - Les marqueurs gardent la valeur d'avant dpcc : « Off » la rétablit.
  - Le marqueur `IdeAdopted <version> ServerProcess` consigne que c'est fait. Le journal indique « IDE-Kontext:
    Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc
    startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin ».
- **Au démarrage de Delphi**, le mode suit le fournisseur choisi. Delphi 13 : si dpcc est choisi, Plugin s'applique ;
  un mode Server enregistré reste Server. Si un autre fournisseur est choisi (DelphiLSP aussi), Off s'applique ; si
  dpcc avait réglé le fournisseur, la fenêtre Messages le signale (« The Code Insight provider is no longer dpcc
  (changed in the IDE options or written back by the IDE); dpcc is off (mode Off). To turn it on, choose mode Plugin
  or Server on the dpcc page. » (le fournisseur Code Insight n'est plus dpcc, modifié dans les options de l'IDE ou
  réécrit par l'IDE ; dpcc est désactivé (mode Off). Pour l'activer, choisir le mode Plugin ou Server sur la page
  dpcc.)). Exceptions : le premier démarrage sans valeur enregistrée (la valeur par défaut Server s'applique alors,
  quel que soit le fournisseur choisi, Plugin sans `dpcc.LspServer.exe` ; voir [Stockage](#stockage)) et la reprise
  unique de l'ancien mode Server (plus haut). Delphi 12 : un mode Plugin ou Server enregistré reste en place avec
  DelphiLSP (ou sans fournisseur inscrit) ; si dpcc y est inscrit, Plugin s'applique (un mode Server enregistré reste
  Server) et dpcc remet le fournisseur sur DelphiLSP (effet après le prochain redémarrage) ; un autre fournisseur
  signifie Off.
- **Dans les options de l'IDE** (Code Insight), choisir un fournisseur : dpcc → Plugin (un mode Server choisi reste
  Server) ; un autre fournisseur alors que Plugin ou Server s'applique → Off. Dans Delphi 12, dpcc compte comme
  souhait du mode Plugin ou Server (le fournisseur revient sur DelphiLSP après la boîte de dialogue, avec effet après
  le redémarrage), et DelphiLSP alors que Plugin ou Server s'applique → le mode reste. Si l'IDE signale ce choix à
  dpcc, le mode suit immédiatement ; sinon le choix s'applique au prochain démarrage. Dans Delphi 12, cela aussi
  n'est que le choix pour le prochain démarrage : il prend effet après le redémarrage, avec la même ligne dans
  l'onglet **dpcc**. Le choix survit à la
  fermeture : après OK, dpcc procède à la synchronisation avec le mode alors enregistré (donc déjà celui choisi), et à
  la fermeture il écrit cet état, et non celui d'avant le choix. Dans la boîte de dialogue ouverte, les deux
  emplacements se synchronisent (voir [Les deux emplacements dans la boîte de dialogue des
  options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)) ; c'est la dernière modification faite qui
  s'applique.
- L'IDE ne lit le fournisseur et les réglages dans le registre qu'au démarrage. Si dpcc ne change le fournisseur que
  dans le registre (le champ « Code Insight Manager » n'a pas suivi, ou Delphi 12 avec un fournisseur
  autre que DelphiLSP), il signale une fois dans la fenêtre
  Messages « … takes effect after restarting Delphi » (prend effet après le redémarrage de Delphi) ; d'ici là, l'IDE
  appelle le fournisseur précédent, et la section [IDE](#ide) de la page affiche « The provider becomes … at the next
  start of Delphi » (le fournisseur devient … au prochain démarrage de Delphi). Si, en revanche, l'IDE reprend dans
  Delphi 13 le fournisseur avec OK depuis son propre champ « Code Insight Manager » (gestionnaire Code Insight), même si
  c'est la synchronisation qui l'y a placé, elle le bascule immédiatement ; le message disparaît alors, la ligne de la
  section IDE n'affiche aucun changement en attente, et le journal indique « IDE-Kontext: Die IDE hat den Anbieter mit
  OK selbst umgestellt: … (gilt sofort, ohne Neustart) ». Elle ne lit toujours les autres réglages qu'au prochain
  démarrage.
- Ces messages figurent dans l'onglet propre **dpcc** de la fenêtre Messages (View › Tool Windows › Messages), et non
  dans l'onglet « Build », que la génération suivante vide.
- Comme l'IDE réécrit ses options d'éditeur depuis la mémoire avec OK, dpcc n'écrit qu'après la boîte de dialogue,
  vérifie ensuite et écrit encore une fois l'état voulu à la fermeture de Delphi. Cela vaut aussi pour les retours en
  arrière sans marqueur (Off, infobulle désactivée) : si, à la fermeture, la valeur est de nouveau
  exactement celle d'avant le retour en arrière (l'IDE a réécrit sa mémoire ; vu dans Delphi 12 après un OK dans la
  boîte de dialogue des options), dpcc réécrit le retour en arrière ; dans le journal « IDE-Kontext beim Beenden:
  Rückweg erneut geschrieben … ». Si une autre valeur s'y trouve, elle reste.
- Il en va de même lorsqu'on choisit dpcc ou un autre fournisseur dans la boîte de dialogue Code Insight de l'IDE et
  qu'on valide avec OK : l'IDE réécrit ensuite ses options d'éditeur depuis la mémoire et peut écraser des valeurs de
  dpcc. dpcc vérifie donc encore une fois après la fermeture de la boîte de dialogue des options (dès qu'aucune fenêtre
  modale n'est plus ouverte, pendant 10 minutes au plus) et réécrit les valeurs écrasées, comme après OK sur la page
  dpcc. La réparation à la fermeture de Delphi demeure.
- Si le passage à dpcc n'aboutit malgré tout pas (l'IDE a réécrit son choix), dpcc est désactivé au prochain démarrage
  et la fenêtre Messages le signale. Choisir alors de nouveau le mode Plugin ou Server, ou choisir dpcc dans les options
  de l'IDE.
- Chaque décision figure sur une ligne du journal, par exemple « IDE-Kontext (Start): dpcc.CodeInsight → dpcc an;
  Betriebsart Server; … » (dans le mode Off « … → dpcc aus; Betriebsart Aus; … ») ou « IDE-Kontext (Hauptschalter
  an): … → dpcc an; Betriebsart Plugin (geändert); Anbieter → dpcc.CodeInsight (wirkt nach dem Neustart); gesetzt:
  … » (les lignes du journal sont toujours en allemand). Le motif entre parenthèses s'appelle toujours
  « Hauptschalter an » (Plugin), « Hauptschalter aus » (Off) ou « Betriebsart Server ». Un changement sur la page
  figure en plus sous la forme « IDE-Kontext: Betriebsart mit OK umgestellt: Aus → Server » (dans Delphi 12
  « IDE-Kontext: Betriebsart mit OK gewählt: Aus → Server (Delphi 12: gilt nach dem Neustart; die Sitzung arbeitet
  weiter in der Betriebsart Aus) »), un choix dans la boîte de dialogue Code Insight sous la forme « IDE-Kontext:
  dpcc im Code-Insight-Dialog der IDE gewählt » ou « … anderer Anbieter … ».
- Quel serveur de langage dpcc démarre, la ligne suivante le dit à l'enregistrement : « Sprachserver von dpcc:
  startet bei Bedarf (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt
  es nicht mehr » (voir [Serveur LSP](lsp-server.md#journal)).
- Dans Delphi 12, modes Plugin et Server, les lignes sont « IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal →
  dpcc an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin; … » et « Code Insight für Delphi-Dateien:
  gewählt „Borland.CodeInsight.LSP.Pascal“, dpcc an Index n von m (Delphi 12, Betriebsart Plugin: so vorgesehen, dpcc
  arbeitet daneben) », dans Server avec « Betriebsart Server ». Un choix dans la boîte de dialogue Code Insight y
  figure sous la forme « IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt (Delphi 12: dpcc arbeitet, der
  Anbieter bleibt DelphiLSP; wirkt nach dem Neustart von Delphi 12) » ou « IDE-Kontext: Delphi 12, Betriebsart Plugin
  bleibt (DelphiLSP ist dort der Anbieter) ».

### Les deux emplacements dans la boîte de dialogue des options

Sous Tools › Options, dpcc se bascule à deux emplacements : dans le champ « Code Insight Manager » (gestionnaire Code
Insight) de l'IDE (Editor › Language, langage Delphi, onglet Code Insight) et avec le mode de fonctionnement sur la page
dpcc (Third Party › Code Completion - dpcc). Tant que la boîte de dialogue est ouverte, les deux se synchronisent ; c'est la dernière
modification faite qui s'applique :

| Modification | L'autre emplacement affiche (Delphi 13) | Delphi 12 |
|---|---|---|
| Page dpcc : Plugin ou Server | Champ : dpcc | Le champ reste tel quel : dpcc ne règle pas le champ de l'IDE dans Delphi 12 (le choix s'applique avec OK via le registre, après le redémarrage) |
| Page dpcc : Off | Champ : si dpcc était choisi, le fournisseur d'avant dpcc (mémorisé, sinon Delphi (Language Server Protocol)) ; sinon il reste | Le champ reste tel quel |
| Champ : dpcc | Page dpcc : Plugin ; si Server était choisi, Server reste | Page dpcc : Plugin (Server reste Server) ; après la boîte de dialogue, dpcc remet le fournisseur sur DelphiLSP (effet après le redémarrage) |
| Champ : Delphi (Language Server Protocol), alors que Plugin ou Server est choisi sur la page | Page dpcc : Off | Page dpcc : le mode reste |
| Champ : un autre fournisseur (y compris DelphiLSP depuis Off) | Page dpcc : Off | de même |

- Dans Delphi 13, le champ suit dès que le langage Delphi est choisi (l'IDE ouvre la page avec la valeur « Default »,
  c'est-à-dire par défaut). Si l'IDE recharge son champ à l'affichage, dpcc le remet aussitôt sur l'état de la
  dernière modification.
- Avec **OK**, l'IDE reprend son champ ; la page dpcc enregistre le même mode. Si l'on rouvre ensuite la boîte de
  dialogue, les deux emplacements affichent l'état choisi. Dans **Delphi 13**, l'IDE bascule ainsi le fournisseur
  immédiatement, sans redémarrage de Delphi ; aucun message « … takes effect after restarting » (prend effet après le
  redémarrage) n'apparaît alors. Selon le sens (mesuré pour Plugin le 30.11.2026 dans Delphi 13 ; pour l'IDE, Server
  se comporte de la même façon) :
  - **De Off vers Plugin ou Server** : la liste, l'aide aux paramètres et l'infobulle de dpcc fonctionnent
    immédiatement, et le serveur de langage de dpcc démarre (journal « Sprachserver: eingebaut gestartet » ou
    « Sprachserver: dpcc.LspServer.exe gestartet (PID n), … »). L'IDE laisse tourner un `DelphiLSP.exe` déjà lancé ou
    le relance pour le projet ouvert ; dpcc ne l'utilise pas, et il se termine à la fermeture du groupe de projets ou
    de Delphi.
  - **Entre Plugin et Server** : le champ ne change pas. dpcc arrête le serveur de langage en cours et démarre
    l'autre.
  - **Vers Off** : la liste, l'aide aux paramètres et l'infobulle de dpcc sont désactivées immédiatement ; l'IDE
    travaille avec `DelphiLSP.exe`. dpcc arrête un `dpcc.LspServer.exe` en cours (journal « Sprachserver:
    dpcc.LspServer.exe wird beendet (Betriebsart Aus) »).
  - Le serveur de langage intégré et `dpcc.LspServer.exe` ne travaillent jamais en même temps (voir
    [Serveur LSP](lsp-server.md#exclusion-mutuelle)).
- **Delphi 12** reprend certes le champ avec OK (il affiche ensuite le nouveau fournisseur), mais ne bascule pas
  complètement : après Off → Plugin avec OK, il
  affichait encore sa propre liste via DelphiLSP (fenêtre `KibitzWindow`), et la liste de dpcc seulement après le
  redémarrage (mesuré le 30.11.2026, lorsque dpcc devenait encore gestionnaire dans Delphi 12). Depuis cette version,
  le fournisseur reste donc DelphiLSP dans tous les modes sous Delphi 12 (voir
  [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12)) ; un changement de mode n'y nécessite aucun
  changement du champ. Si l'on choisit soi-même un autre gestionnaire dans le champ et OK, Delphi 12 ne bascule qu'à
  moitié pour cette session (dans le journal, le cas échéant, « Abgleich Code-Insight-Manager: Delphi 12 übernimmt das
  Feld „…“ mit OK, stellt aber erst nach dem Neustart vollständig um ») ; dpcc remet dpcc sur DelphiLSP (après le
  redémarrage). Comme un changement de mode ne prend effet dans Delphi 12 qu'après le redémarrage, dpcc n'y règle plus
  du tout le champ dans la boîte de dialogue ouverte (voir plus bas) ; il reste le sens champ → page. Le serveur de
  langage de dpcc ne s'arrête ni ne démarre non plus lors d'un changement : la session reste jusqu'au redémarrage dans
  le mode du démarrage (voir [Basculer](#basculer)).
- Si le champ n'a pas pu suivre, un passage depuis ou vers Off ne prend effet dans Delphi 13 qu'après le
  redémarrage de Delphi. Raison : la page Code Insight de l'IDE n'a pas été affichée avec le langage Delphi dans
  cette boîte de dialogue. dpcc écrit alors le fournisseur dans le
  registre, le message de l'onglet **dpcc** indique « … takes effect after restarting Delphi » (prend effet après le
  redémarrage de Delphi), et la ligne de la section [IDE](#ide) affiche « The provider becomes … at the next start of
  Delphi » (le fournisseur devient … au prochain démarrage de Delphi). Si l'on rouvre le champ avant, il affiche
  aussitôt l'état de la page dpcc.
- **Annuler** rejette les deux emplacements : seul le contenu de la boîte de dialogue est réglé.
- **Delphi 12 sans projet ouvert** : y basculer le champ sur DelphiLSP avec OK provoque une violation d'accès de l'IDE
  (voir [Dépannage](troubleshooting.md)). Désormais, dpcc ne règle plus du tout le champ dans Delphi 12, avec ou sans
  projet ouvert : si l'on choisit un autre mode sur la page, le champ reste tel quel, et le choix s'applique via le
  registre après le redémarrage (journal, si le champ affiche autre chose : « Abgleich Code-Insight-Manager: Feld
  bleibt auf … statt …: Delphi 12: Ein Wechsel der Betriebsart gilt nach dem Neustart, dpcc setzt das Feld der IDE in
  der laufenden Sitzung nicht … »). Dans Delphi 13, la synchronisation s'applique sans exception.
- Le champ est trouvé grâce aux contrôles de la boîte de dialogue (nom et classe) ; il n'existe pas d'Open Tools API
  pour cela. Si dpcc ne le trouve pas, il ne synchronise rien ; si l'on choisit alors, dans le même OK, des valeurs
  différentes aux deux emplacements, c'est comme avant le choix fait dans la boîte de dialogue Code Insight qui
  s'applique. Chaque étape figure dans le journal sous la forme d'une ligne « Abgleich Code-Insight-Manager: … ».

### Réglages dans les modes Plugin et Server

Emplacement, sauf indication contraire : les emplacements des modes Plugin et Server sous `HKCU\<base>\Code Insight`
(voir [Emplacements des clés selon la version](#emplacements-des-clés-selon-la-version)). Sous Delphi 12, c'est le jeu
de DelphiLSP (`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`), que l'IDE y lit avec DelphiLSP comme
gestionnaire ; sous Delphi 13, c'est chacun de `Borland.EditOptions.Pascal` et
`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` qui existe.

| Option de l'IDE | Valeur de registre | Attendu Delphi 13 | Attendu Delphi 12 | Quand | Raison |
|---|---|---|---|---|---|
| Fournisseur Code Insight pour Delphi | `Insight Manager` (sous `Editor\Source Options\Borland.EditOptions.Pascal`) | `dpcc.CodeInsight` | – (reste `Borland.CodeInsight.LSP.Pascal` ; si `dpcc.CodeInsight` y figure, ou avec Plugin ou Server et OK aussi un autre, dpcc le remet sur DelphiLSP sans marqueur) | toujours | Delphi 13 : dpcc sert lui-même les fichiers Delphi. Delphi 12 : voir [Plugin et Server dans Delphi 12](#plugin-et-server-dans-delphi-12). |
| Code completion (complétion de code) | `Auto Code Completions` | `True` | – (dpcc n'y touche pas) | toujours | Delphi 13 : désactivé, aucune liste ne s'ouvre après « . ». Delphi 12 : dpcc ouvre lui-même la liste après « . » ; la valeur reste pour Ctrl+Espace de l'IDE (second Ctrl+Espace). |
| Auto invoke (appel automatique) | `Auto Invoke` | `True` | `False` | toujours | Delphi 13 : désactivé, l'IDE n'appelle pas d'elle-même la complétion après « . ». Delphi 12 : activé, DelphiLSP ouvre après « . » sa propre liste en plus de celle de dpcc. |
| Code completion: Delay (complétion de code : délai) | `Auto Invoke Delay` | `-1` | `-1` | toujours | À partir de 0, l'IDE ouvre en plus sa propre liste pendant la saisie. |
| Code parameters: Auto invoke (paramètres : appel automatique) | `Auto Code Parameters` | `True` | `False` | toujours | Delphi 13 : désactivé, l'aide aux paramètres ne s'ouvre pas d'elle-même sur « ( » et « , ». Delphi 12 : activé, DelphiLSP ouvre sur « ( » et « , » sa propre aide aux paramètres en plus de celle de dpcc. |
| Tooltip help insight (infobulle Help Insight) | `Help Insight` | `False` | `False` | « Own tooltip … » activé | Sinon l'IDE affiche Help Insight à côté de l'infobulle de dpcc. En plus, dpcc masque la fenêtre à l'exécution (voir ci-dessous). |
| Tooltip symbol insight (infobulle Symbol Insight) | `Declaration Information` | `False` | `False` | « Own tooltip … » activé | Sinon l'IDE affiche son infobulle à côté de celle de dpcc. |
| Tooltip expression evaluation (évaluation d'expressions dans l'infobulle) | `ToolTip Watches` | `False` | `False` | infobulle et « Show values while debugging » activés | Sinon deux infobulles de valeur pendant le débogage. |
| Ouvrir la complétion avec Parameter Insight | `AutoInvokeCompletionOnParameterInsight` (sous `InsightGlobalOptions`) | `False` | `False` | toujours | Sinon l'IDE ouvre en plus sa liste avec l'aide aux paramètres. |

Une valeur manquante s'applique avec la valeur par défaut de l'IDE (options activées, délai -1). Si elle convient
déjà, dpcc n'écrit rien. Les noms d'options sont ceux de l'IDE anglaise, abrégés ; seule la valeur de registre fait
foi. Chaque valeur que dpcc écrit reçoit un marqueur avec la valeur antérieure ; Off la remet en arrière (voir
[Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)). Plugin et Server règlent les mêmes valeurs ; un
passage de l'un à l'autre n'écrit rien. L'IDE ne lit les valeurs qu'au prochain démarrage de Delphi. dpcc ne touche à
`Error Insight` et `ErrorInsightLevel` dans aucune version.

Help Insight à l'exécution : indépendamment de la valeur de registre, dpcc masque la fenêtre Help Insight de l'IDE dès
qu'elle devient visible, tant que le mode Plugin ou Server s'applique et que soit « Own tooltip … » est activé (alors
toujours), soit la liste de complétion de dpcc est ouverte (alors aussi avec l'infobulle propre désactivée, pour que
la fenêtre ne recouvre pas la liste). Cela prend effet immédiatement, sans redémarrer Delphi ; dans le mode Off, dpcc
ne masque pas la fenêtre. Le premier masquage de chaque session figure dans le journal (« Help Insight der IDE: Fenster
THelpInsightWindow verborgen … »), avec « Log the flow (log file) » chaque masquage avec sa raison. Au démarrage, le
journal contient aussi une ligne « Help Insight in der Registry (…) » avec la valeur lue à l'emplacement de
DelphiLSP, dans `Borland.EditOptions.Pascal` et dans `Borland.EditOptions.HTML` (les lignes du journal sont toujours
en allemand).

### Code Insight de l'IDE

S'applique dans les modes Plugin et Server, lorsque dpcc est choisi comme fournisseur sous **Tools › Options ›
Editor › Language › Code Insight** (Delphi 13). Ce que dpcc fait lui-même se règle sur la page dpcc ; dpcc masque ces
champs dans la boîte de dialogue de l'IDE. Ce que l'IDE fait seule y reste. Le mode Off ne change pas : DelphiLSP y
est choisi, et la boîte de dialogue affiche ses champs.

Dans Delphi 12, le tableau ne s'applique que tant que dpcc est encore inscrit comme fournisseur (ancien état jusqu'au
redémarrage). Dans les modes Plugin et Server, c'est DelphiLSP qui y est choisi, la boîte de dialogue affiche ses
champs et dpcc ne masque rien. « Auto invoke » et « Code parameters » sont alors désactivés (voir
[Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)) ; si on les y active, dpcc les
désactive de nouveau à la synchronisation suivante. Ce que règlent l'option « Open automatically after the dot » et
l'aide aux paramètres de dpcc se règle sur la page dpcc.

| Champ de la boîte de dialogue de l'IDE | Valeur de registre | Réglé par | Dans la boîte de dialogue |
|---|---|---|---|
| Code completion | `Auto Code Completions` | reste à l'IDE ; dpcc l'active dans les modes Plugin et Server. « Open automatically after the dot » désactive la liste après « . ». | visible (aucune requête dans l'Open Tools API) |
| Auto invoke, avec le délai | `Auto Invoke`, `Auto Invoke Delay` | « Open automatically after the dot » ; dpcc règle le délai sur -1 | masqué |
| Auto parenthesis | `CodeCompleteAutoParens` | « Add parentheses to methods » | masqué |
| History | `History` | « Frequently and recently chosen entries first » | masqué |
| Show reserved words | `Show Reserved Words` | « Show reserved words in the list » | masqué |
| Finish incomplete properties | `Finish properties` (sous `Class Completion`, pour tous les fournisseurs) | reste à l'IDE | visible (aucune requête) |
| Code parameters | `Auto Code Parameters` | « Parameter hint on “(” and “,” » | masqué |
| Tooltip expression evaluation | `ToolTip Watches` | « Show values while debugging » | masqué |
| Tooltip symbol insight | `Declaration Information` | « Own tooltip when hovering identifiers » | masqué |
| Tooltip help insight | `Help Insight` | « Own tooltip when hovering identifiers » | masqué |
| Block completion | `Auto-block Completion` | reste à l'IDE | visible |
| Block wrap style | `Block Wrap Style` | reste à l'IDE | visible |
| Code template completion | `Code Templates` | reste à l'IDE ; dpcc ne le modifie pas. dpcc affiche en plus les modèles dans sa propre liste (« Show the IDE's code templates in the list »). | visible (aucune requête) |
| Auto complete (modèles) | `Auto Complete Templates` | reste à l'IDE ; dpcc ne le modifie pas. dpcc affiche en plus les modèles dans sa propre liste (« Show the IDE's code templates in the list »). | visible (aucune requête) |
| Hints | `Sync Edit Hints` | reste à l'IDE | visible (aucune requête) |
| Generate LSP Config | `CodeInsightLSPGenerate` | ne concerne que DelphiLSP, sans effet avec dpcc | masqué |
| Use the 64-bit version of the server (Delphi 13 seulement) | `CodeInsightUse64BitBinary` | ne concerne que DelphiLSP, sans effet avec dpcc | masqué (vu le 28/11/2026 dans Delphi 13 avec dpcc comme fournisseur) |
| Use Visual Assist | `CodeCompleteUseVA` | reste à l'IDE | comme avant |
| Error Insight (onglet propre) | `Error Insight` | reste à l'IDE | visible comme avant |

- dpcc masque via `IOTACodeInsightManagerEnvOptions` (identique dans Delphi 12 et 13), « Generate LSP Config » via
  `IOTACodeInsightManagerEnvOptions270` (déclarée de la même façon dans les deux versions). Il n'existe pas de requête
  pour Code completion, les modèles, les hints et les propriétés incomplètes ; ils restent visibles. « Block
  completion » et son style de retour à la ligne ont une requête ; dpcc les laisse visibles.
- Les noms des champs sont ceux de l'IDE anglaise, abrégés ; seule la valeur de registre fait foi. Un champ masqué
  garde sa valeur ; l'IDE l'écrit avec OK comme avant.

Quel jeu du registre l'IDE lit avec dpcc comme fournisseur (mesuré le 28/11/2026 dans le mode Plugin avec des valeurs
interverties dans `Code Insight\Borland.EditOptions.Pascal`, dans le jeu de DelphiLSP,
`Borland.EditOptions.dpcc.CodeInsight`, HTML et StyleSheet ; vérifié avec begin+Entrée, todo+Espace et l'ouverture
après « . ») :

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Nom issu de `GetOptionSetName` | `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (depuis cette version ; auparavant `Borland.EditOptions.Pascal`) | `Borland.EditOptions.Pascal` |
| Jeu que l'IDE lit pour dpcc | avec l'ancien nom, aucun (complétion de blocs, modèles et ouverture après « . » étaient toujours activés en quatre essais) ; avec le nom actuel, le jeu de DelphiLSP : complétion de blocs et modèles ont suivi exactement ce jeu en deux essais intervertis, la boîte de dialogue Code Insight affiche ses valeurs avec le gestionnaire dpcc | `Code Insight\Borland.EditOptions.Pascal` ; complétion de blocs, modèles et ouverture après « . » ont suivi exactement ce jeu en deux essais intervertis |
| À la fermeture | ne réécrit pas le jeu (une valeur supprimée restait absente après la fermeture) ; avec OK dans la boîte de dialogue des options, l'IDE l'écrit depuis sa mémoire | réécrit `Borland.EditOptions.Pascal` |
| Conséquence | Plugin et Server partagent un même jeu. La complétion de blocs et les modèles s'appliquent tels que réglés pour DelphiLSP ; « Open automatically after the dot » désactive la liste après « . ». Depuis que dpcc ne devient plus gestionnaire dans Delphi 12, l'IDE lit de toute façon ce jeu comme celui de DelphiLSP. | dpcc reprend une fois les fonctions de l'IDE dans les lacunes de ce jeu (voir [Après la mise à jour](#après-la-mise-à-jour)). |

Mesuré le 28/11/2026 dans le profil de test : Delphi 12 avec dpcc comme fournisseur et le nom actuel, complétion de
blocs et modèles désactivés dans le jeu de DelphiLSP (activés dans `Borland.EditOptions.Pascal`) : begin+Entrée n'a
ajouté aucun `end`, todo+Espace est resté `todo` ; avec des valeurs interverties, l'IDE a ajouté `end` et le modèle
`{TODO …}`. Les valeurs que dpcc règle dans les modes Plugin et Server (dans Delphi 12 appel automatique, paramètres
de code, infobulles), l'IDE les lit au démarrage, comme sous Delphi 13 ; ce que dpcc écrit lors d'un changement
s'applique après le prochain démarrage de Delphi.

### Vérification dans le mode Off

dpcc vérifie au démarrage. Dans le mode Off, il ne modifie rien ; dans les modes Plugin et Server, il vérifie les
[réglages](#réglages-dans-les-modes-plugin-et-server) qu'il pose lui-même. Le résultat figure dans le journal et dans
la section [IDE](#ide) de la page. Le mode Server n'a plus d'options Code Insight propres.

Mode Off (avec DelphiLSP, vérification seule) :

| Option de l'IDE | Valeur de registre | Attendu | Raison |
|---|---|---|---|
| Code completion | `Auto Code Completions` | `True` | Désactivé : aucune liste ne s'ouvre après « . » (voir [Dépannage](troubleshooting.md#aucune-liste-ne-souvre-après-le-point)). |
| Auto invoke | `Auto Invoke` | `True` | Désactivé : l'IDE n'appelle pas d'elle-même la complétion après « . » (voir [Dépannage](troubleshooting.md#aucune-liste-ne-souvre-après-le-point)). |
| Code parameters: Auto invoke | `Auto Code Parameters` | `True` | Désactivé : pas d'aide aux paramètres d'elle-même. |
| Error Insight | `Error Insight` | `True` (manquant = activé) | Désactivé : les marques d'erreur de DelphiLSP manquent dans l'éditeur. |

#### Emplacements des clés selon la version

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Mode Off (DelphiLSP) | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |
| Modes Plugin et Server | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (le même jeu que Off) | chacun de `Code Insight\Borland.EditOptions.Pascal` et `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` qui existe |

Delphi 12 : DelphiLSP y reste le gestionnaire même dans les modes Plugin et Server et lit son propre jeu (auparavant,
dpcc indiquait comme gestionnaire ce même jeu, voir [Code Insight de l'IDE](#code-insight-de-lide)). Dans les deux
modes, dpcc règle et vérifie exactement ce jeu ; sous Delphi 12, il ne touche plus à `Borland.EditOptions.Pascal`. Les
marqueurs des versions antérieures pour `Borland.EditOptions.Pascal` sont nettoyés lors de la synchronisation
suivante (« aufgeräumt (alter Ort) ») : si la valeur est encore telle que dpcc l'a écrite, la valeur antérieure
revient, ou elle est supprimée s'il n'y en avait pas ; sinon elle reste, et seul le marqueur disparaît. Delphi 13 :
dpcc règle et vérifie chacun des deux emplacements qui existe et n'en crée aucun qui manque ; s'ils manquent tous les
deux, il prend l'emplacement de DelphiLSP. En plus, dpcc masque la fenêtre Help Insight à l'exécution (voir
[Réglages dans les modes Plugin et Server](#réglages-dans-les-modes-plugin-et-server)).

Plugin et Server règlent les mêmes valeurs au même emplacement ; un passage de l'un à l'autre n'écrit rien. Exemple
pour Delphi 12 (utilisateur avec complétion de code et paramètres de code désactivés, appel automatique et infobulles
activés, « Own tooltip » et « Show values while debugging » activés) :

| Changement | Complétion de code | Appel automatique | Paramètres de code | Symbol Insight | Help Insight, évaluation d'expressions | Marqueurs ensuite (valeur de l'utilisateur) |
|---|---|---|---|---|---|---|
| Off → Plugin ou Server | reste `False` (dpcc n'y touche pas) | `False` | reste `False` | `False` | `False` | appel automatique, Symbol Insight, Help Insight, évaluation d'expressions |
| Plugin ↔ Server | inchangé | inchangé | inchangé | inchangé | inchangé | inchangés |
| Plugin ou Server → Off | `False` | revient à `True` | `False` | revient à `True` | reviennent à `True` | aucun |

Un marqueur garde alors la valeur de l'utilisateur, même si la valeur est entre-temps de nouveau la même. Plugin et
Server règlent en plus `Auto Invoke Delay` (-1) et `AutoInvokeCompletionOnParameterInsight` (`False`) ; ils ne règlent
pas le fournisseur dans Delphi 12. Un démarrage de Delphi dans le même mode ne change rien.
Si la clé vérifiée manque entièrement, le
résultat indique « key missing (IDE default) » (clé manquante, valeur par défaut de l'IDE) ; ce n'est pas une erreur.
La ligne du journal ressemble à « IDE-Einstellungen: 1 Abweichung: Auto Code Completions; Anbieter
„Borland.CodeInsight.LSP.Pascal“, geprüft … ».

### Marqueurs et retour en arrière

- dpcc note chaque modification sous `HKCU\Software\dpcc\IdePlugin`, séparément par version :
  `IdeSet <version> <clé>\<valeur>` avec la valeur écrite et la valeur antérieure (ou le fait qu'il n'y en avait pas).
- Avec un profil de registre propre (`bds -r <profil>`), les marqueurs s'appellent `IdeSet <profil> <version> …`, le
  mode de fonctionnement `OperatingMode <profil> <version>` et les marqueurs de la reprise unique
  `IdeAdopted <profil> <version> IdeFeatures`, `IdeAdopted <profil> <version> TooltipMarkers` et
  `IdeAdopted <profil> <version> ServerProcess`. Une IDE avec un profil propre ne lit donc ni ne modifie les valeurs
  du profil standard (`BDS`). Dans le profil standard, les noms restent les mêmes qu'avant ; les marqueurs existants
  restent valables. Les anciens marqueurs (voir plus bas) ne valent que dans le profil standard.
- Seul ce qui est encore tel que dpcc l'a écrit est annulé. Si l'utilisateur ou l'IDE a modifié la valeur entre-temps,
  elle reste ; seul le marqueur disparaît. Si la valeur n'existait pas auparavant, dpcc la supprime de nouveau.
- Un marqueur garde toujours la valeur d'avant la première modification par dpcc. Un passage entre Plugin et Server
  ne change ni valeurs ni marqueurs. Les marqueurs des versions précédentes restent valables sans changement ; si
  dpcc règle de nouveau une telle valeur (par exemple lors de la reprise de l'ancien mode Server), il inscrit la
  nouvelle valeur dans le marqueur et garde la valeur antérieure.
- Les anciens marqueurs (`IdeHelpInsightDisabled …`, `IdeTooltipWatchesDisabled …`) restent valables : lors de la
  synchronisation suivante, dpcc les annule ou les remplace par les nouveaux.
- Valeurs héritées pour Help Insight et l'évaluation d'expressions (une fois par version et par profil) : les
  versions antérieures pouvaient laisser `Help Insight` ou `ToolTip Watches` à `False` sans marqueur. dpcc avait réglé
  la valeur dans le mode Plugin ; après un passage à Server, le marqueur était supprimé, et l'IDE réécrivait `False`
  depuis sa mémoire.
  - Si, lors de la première synchronisation avec cette version, dpcc trouve dans le mode Plugin ou Server l'une des
    deux valeurs à `False` sans marqueur, la valeur par défaut de l'IDE (`True`) compte comme valeur antérieure. Il
    écrit le marqueur « `False`, avant `True` » et travaille avec comme d'habitude : Plugin et Server laissent la
    valeur (avec l'infobulle propre), Off rétablit `True`.
  - Dans le mode Off, rien ne se passe ; la reprise attend que Plugin ou Server soit choisi.
  - Le marqueur `IdeAdopted <version> TooltipMarkers` (DWORD 1) consigne que c'est fait. Ensuite, une valeur sans
    marqueur compte de nouveau comme celle de l'utilisateur.
  - Au premier démarrage sans mode enregistré, dpcc pose ce marqueur tout de suite : aucune version antérieure n'y a
    rien réglé, et un `False` est la valeur de l'utilisateur.
  - Dans le journal : « … Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches »
    et « IDE-Kontext: Altbestand überführt (einmalig) … ».
  - Qui avait désactivé lui-même l'une des deux options avant dpcc la désactive de nouveau dans la boîte de dialogue
    Code Insight de l'IDE après le passage à Off.
- État de l'ancien mode Server (une fois par version et par profil) : voir [Basculer](#basculer). Le marqueur
  `IdeAdopted <version> ServerProcess` (DWORD 1) consigne que c'est fait ; au premier démarrage sans mode enregistré,
  dpcc le pose tout de suite.
- dpcc ne modifie jamais Error Insight ni la mise en évidence de structure.
- dpcc ne règle pas non plus `ErrorInsightLevel`.
- Avant la désinstallation : mode Off, OK, redémarrer Delphi. Sinon `dpcc.CodeInsight` reste le fournisseur choisi
  dans Delphi 13, et les réglages de dpcc restent en place dans les deux versions (dans Delphi 12 par exemple
  « Auto invoke » et « Code parameters » désactivés).
- En outre, dpcc enregistre son propre gestionnaire Code Insight et la liaison de touches « dpcc Code Completion »
  pour Ctrl+Espace et Ctrl+Maj+Espace (le gestionnaire aussi dans Delphi 12, où il n'est toutefois pas choisi). Il
  supprime les deux au déchargement.
