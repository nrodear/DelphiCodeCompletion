[Deutsch](../de/settings.md) | [English](../en/settings.md) | Français

# Réglages

[Vue d'ensemble](index.md) › Réglages

Les options se trouvent sous **Tools › Options › Third Party › dpcc**. C'est une seule page, sans sous-pages.

L'interface de dpcc n'existe qu'en allemand et en anglais ; une IDE française affiche cette page en anglais. Les
noms d'options sont donc cités ici en anglais, avec une traduction française entre parenthèses.

## La page

- En haut figure le mode de fonctionnement avec trois boutons radio, suivi des sections **Completion** (complétion),
  **When accepting** (lors de l'acceptation), **Parameter hint and tooltip** (aide aux paramètres et infobulle),
  **Index** (index) et **IDE**.
- Les options situées en dessous ne valent que pour le mode Plugin. Dans les modes Off et Server, elles sont grisées,
  y compris « Additional source folders » (dossiers source supplémentaires) et le bouton « Reset history »
  (réinitialiser l'historique). Seuls « Rebuild index » (reconstruire l'index), « Check now » (vérifier maintenant)
  et « Log the flow (log file) » (journaliser le déroulement) restent utilisables.
- Exception : « Add the unit to uses automatically » (ajouter automatiquement l'unité à uses) et « Show reserved
  words in the list » (afficher les mots réservés dans la liste) sont utilisables dans les modes Plugin et Server,
  grisés seulement en Off. `dpcc.LspServer.exe` lit les deux dans `%APPDATA%\dpcc\settings.json` (sans
  redémarrage, à partir de la liste suivante) ; OK en mode Server les y écrit aussi. L'interrupteur de la commande
  « Complete statement » (compléter l'instruction) reste lui aussi utilisable : le plugin exécute la commande dans les
  deux modes.
- « Show values while debugging » (afficher les valeurs pendant le débogage) est grisé tant que « Own tooltip when
  hovering identifiers » (infobulle propre au survol des identificateurs) est désactivé.

L'enregistrement se fait avec **OK**. Exceptions : « Reset history » et « Rebuild index » agissent immédiatement,
« Check now » ne fait que lire. « Log the flow (log file) » agit après OK sans redémarrage.

Certaines anciennes options ne figurent plus sur la page et ont une valeur fixe (voir
[Valeurs fixes](#valeurs-fixes)).

La colonne « Valeur de registre » donne le nom sous `HKCU\Software\dpcc\IdePlugin`, la colonne « Clé » le nom que dpcc
utilise dans les remarques et dans `settings.json`. « – » sous « Valeur de registre » : l'option n'est pas enregistrée
dans le registre, mais dans `settings.json` (voir [Stockage](#stockage)).

## Mode de fonctionnement

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Mode (mode de fonctionnement, trois boutons radio) | `OperatingMode 23.0` (Delphi 12) ou `OperatingMode 37.0` (Delphi 13) ; avec un profil de registre propre (`bds -r <profil>`) `OperatingMode <profil> 23.0` ou `… 37.0` | `operatingMode` | Server (Plugin sans `dpcc.LspServer.exe`) | Séparément pour chaque version de Delphi (et pour chaque profil de registre) : `off`, `plugin` ou `server`. Remplace l'ancien interrupteur principal « Code Insight by dpcc » (Code Insight de dpcc, `Enabled`, commun à toutes les versions). Dans les modes **Plugin** et **Server**, dpcc travaille avec les mêmes fenêtres propres (liste, infobulle, aide aux paramètres) ; la seule différence est l'endroit où tourne le serveur de langage : dans Plugin il est intégré à l'IDE, dans Server c'est un processus séparé, `dpcc.LspServer.exe`, que le plugin démarre et arrête lui-même. Si l'EXE manque, le serveur de langage intégré travaille aussi dans le mode Server, et la phrase sous le mode le dit. L'ancienne redirection de `DelphiLSP.exe` n'existe plus. Le serveur de langage intégré et `dpcc.LspServer.exe` ne fonctionnent jamais en même temps. Pour l'IDE, Plugin et Server sont identiques : dans Delphi 13, dpcc est le fournisseur Code Insight dans les deux ; un passage depuis ou vers Off le bascule, avec OK immédiatement si le champ « Code Insight Manager » de l'IDE a suivi dans la même boîte de dialogue, sinon après le redémarrage de Delphi. Dans Delphi 12, le fournisseur reste DelphiLSP dans les trois modes (voir [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12)) ; DelphiLSP y tourne à côté de dpcc. Un passage entre Plugin et Server ne change rien dans l'IDE : dans Delphi 13, il prend effet immédiatement avec OK (dpcc arrête le serveur de langage en cours et démarre l'autre). Dans Delphi 12, tout changement de mode ne prend effet qu'après le redémarrage de Delphi 12 : OK enregistre seulement le choix, et d'ici là la session continue de travailler dans le mode avec lequel elle a commencé. Avec Off, dpcc arrête un `dpcc.LspServer.exe` en cours. Voir [Basculer](#basculer) et [Les deux emplacements dans la boîte de dialogue des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options). |

Les trois boutons radio et leur texte sur la page :

| Bouton radio | Texte en dessous |
|---|---|
| « Off – Delphi works without dpcc » (Off – Delphi fonctionne sans dpcc) | « Delphi uses its own Code Insight provider (DelphiLSP); dpcc shows no windows and redirects nothing. » (Delphi utilise son propre fournisseur Code Insight (DelphiLSP) ; dpcc n'affiche aucune fenêtre et ne redirige rien.) |
| « Plugin – Code Insight by dpcc in the editor » (Plugin – Code Insight de dpcc dans l'éditeur) | « dpcc shows its own list, tooltip and parameter hint in the editor. In Delphi 13, dpcc becomes the Code Insight provider for this; switching takes effect on OK if the IDE's “Code Insight Manager” field (Editor › Language, language Delphi) followed in the same dialog, otherwise after a restart. In Delphi 12, DelphiLSP stays the provider (Error Insight, Ctrl+click) and dpcc works beside it. » (dpcc affiche dans l'éditeur sa propre liste, son infobulle et son aide aux paramètres. Dans Delphi 13, dpcc devient pour cela le fournisseur Code Insight ; le changement prend effet avec OK si le champ « Code Insight Manager » de l'IDE (Editor › Language, langage Delphi) a suivi dans la même boîte de dialogue, sinon après le redémarrage. Dans Delphi 12, DelphiLSP reste le fournisseur (Error Insight, Ctrl+clic) et dpcc travaille à côté.) |
| « Server – dpcc.LspServer.exe instead of DelphiLSP (default) » (Server – dpcc.LspServer.exe à la place de DelphiLSP, par défaut) | « Delphi stays in LSP mode and shows its own windows; the answers come from dpcc.LspServer.exe instead of DelphiLSP.exe. The IDE's error marks (Error Insight) stay empty. dpcc turns on code completion, auto invoke, code parameters and the three tooltips in the IDE's Code Insight options and restores them when leaving Server; the IDE reads them only at the next start. In Delphi 12 every change of mode takes effect after a restart, in Delphi 13 the one between Off and Server when a project group is next opened. » (Delphi reste en fonctionnement LSP et affiche ses propres fenêtres ; les réponses viennent de dpcc.LspServer.exe au lieu de DelphiLSP.exe. Les marques d'erreur de l'IDE (Error Insight) restent vides. dpcc active dans les options Code Insight de l'IDE la complétion de code, l'appel automatique, les paramètres de code et les trois infobulles, et les rétablit en quittant Server ; l'IDE ne les lit qu'au prochain démarrage. Dans Delphi 12, tout changement de mode prend effet après le redémarrage ; dans Delphi 13, celui entre Off et Server à la prochaine ouverture d'un groupe de projets.) |

Sous les trois boutons radio, une phrase dit **qui répond en ce moment**. Elle est mesurée, et non lue dans le
registre : à partir de la redirection (installée, nombre de redirections), des processus (`dpcc.LspServer.exe` ou le
`DelphiLSP.exe` d'origine, chacun avec un signe de vie) et de l'état du serveur intégré. La phrase nomme toujours le
mode choisi, qui répond et, si cela diffère, à partir de quand le choix s'applique. Elle est mesurée à l'ouverture de
la page ; « Check now » mesure de nouveau. La mesure n'attend rien et ne cherche aucun fichier.

| Situation | Phrase |
|---|---|
| Server, `dpcc.LspServer.exe` tourne | « Server selected; dpcc.LspServer.exe (PID 1234) answers. » (Server choisi ; c'est dpcc.LspServer.exe (PID 1234) qui répond.) |
| Server, aucun projet encore ouvert | « Server selected; for now nobody answers, dpcc.LspServer.exe starts with the first project. » (Server choisi ; personne ne répond encore, dpcc.LspServer.exe démarre avec le premier projet.) |
| Server, `dpcc.LspServer.exe` s'est terminé | « Server selected; nobody answers any more because dpcc.LspServer.exe (PID 1234) has ended; it starts again when the project group is reopened. » (Server choisi ; plus personne ne répond, car dpcc.LspServer.exe (PID 1234) s'est terminé ; il redémarre à la réouverture du groupe de projets.) |
| Server, `dpcc.LspServer.exe` manque | « Server selected; dpcc.LspServer.exe was not found, so DelphiLSP from Embarcadero answers. » (Server choisi ; dpcc.LspServer.exe est introuvable, c'est donc DelphiLSP d'Embarcadero qui répond.) |
| Plugin dans Delphi 12 | « Plugin selected; the built-in language server of dpcc (alongside DelphiLSP from Embarcadero) answers. » (Plugin choisi ; c'est le serveur de langage intégré de dpcc qui répond, à côté de DelphiLSP d'Embarcadero.) |
| Plugin, aucun fichier source encore affiché dans l'éditeur | « Plugin selected; for now nobody answers, the built-in language server of dpcc starts as soon as a source file is shown in the editor. » (Plugin choisi ; personne ne répond encore, le serveur de langage intégré de dpcc démarre dès qu'un fichier source est affiché dans l'éditeur.) |
| Delphi 12, un changement est en attente | « Plugin selected; for now dpcc.LspServer.exe (PID 1234) answers, the choice takes effect after restarting Delphi 12. » (Plugin choisi ; pour l'instant c'est dpcc.LspServer.exe (PID 1234) qui répond, le choix s'applique après le redémarrage de Delphi 12.) |
| Delphi 13, l'ancien serveur de l'IDE tourne encore | « Server selected; for now DelphiLSP from Embarcadero answers, until the project group is reopened. » (Server choisi ; pour l'instant c'est DelphiLSP d'Embarcadero qui répond, jusqu'à la réouverture du groupe de projets.) |
| Off | « Off selected; DelphiLSP from Embarcadero answers. » (Off choisi ; c'est DelphiLSP d'Embarcadero qui répond.) |

La même phrase figure dans l'onglet **dpcc** de la fenêtre Messages : une fois après le démarrage de Delphi, puis
seulement lorsqu'elle change (par exemple au premier projet, quand `dpcc.LspServer.exe` se termine, ou après OK). Voir
[Basculer](#basculer). La mesure ne voit que ce qui a été lancé depuis le chargement du plugin.

- **Off** (auparavant « interrupteur principal désactivé ») : Delphi travaille avec son propre fournisseur Code
  Insight (DelphiLSP, `Insight Manager` = `Borland.CodeInsight.LSP.Pascal`). dpcc n'affiche aucune fenêtre et ne
  redirige rien.
- **Plugin** (auparavant « interrupteur principal activé » ; par défaut seulement si `dpcc.LspServer.exe` manque) :
  avec son serveur intégré, dpcc affiche sa propre liste, sa propre infobulle et son aide aux paramètres. Dans
  Delphi 13, dpcc est pour cela le fournisseur Code Insight (`dpcc.CodeInsight`). Dans Delphi 12, DelphiLSP reste le
  fournisseur et dpcc travaille à côté (voir [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12)).
- **Server** (par défaut après l'installation) : l'IDE reste en fonctionnement LSP (fournisseur DelphiLSP).
  Lorsqu'elle lance `DelphiLSP.exe`, le plugin lance `dpcc.LspServer.exe` à sa place. Le serveur intégré et les
  fenêtres de dpcc sont désactivés. Voir [Mode Server](#mode-server).

### Mode Plugin dans Delphi 12

Dans Delphi 12, le gestionnaire Code Insight de l'IDE reste DelphiLSP même dans le mode Plugin (`Insight Manager` =
`Borland.CodeInsight.LSP.Pascal`), et le `DelphiLSP.exe` d'origine tourne. Avec tout autre gestionnaire, Delphi 12
exécute un analyseur de l'IDE qui peut planter (voir
[Dépannage](troubleshooting.md#plantage-de-delphi-12-à-laffichage-dune-unité-avec-un-nombre-à-virgule-flottante)), et
un changement de gestionnaire avec OK n'y bascule qu'à moitié (voir [Les deux emplacements dans la boîte de dialogue
des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)). dpcc affiche ses fenêtres à côté, depuis
le serveur intégré.

| Mode Plugin | Delphi 12 | Delphi 13 |
|---|---|---|
| Gestionnaire Code Insight de l'IDE | DelphiLSP ; `DelphiLSP.exe` tourne | dpcc (`dpcc.CodeInsight`) |
| Liste, documentation à côté de la liste, infobulle, aide aux paramètres | dpcc | dpcc |
| Marques d'erreur (Error Insight) | DelphiLSP | absentes |
| Ctrl+clic, « Find Declaration » (Alt+↑) | DelphiLSP | dpcc |
| Ouverture après « . » | déclencheur propre de dpcc, seulement dans le code (pas dans un commentaire ni dans une chaîne) ; « Open automatically after the dot » s'applique | l'IDE appelle dpcc |
| Aide aux paramètres sur « ( » et « , » | déclencheur propre de dpcc, seulement dans le code | l'IDE appelle dpcc |
| Autres déclencheurs de l'IDE (« [ », « < » en XMLDoc, « ; » après un constructeur accepté, « ' » dans `FieldByName(`), ouverture après le délai de saisie de l'IDE | n'existent pas ; Ctrl+Espace ouvre la liste | comme avant |
| Ctrl+Espace, Ctrl+Maj+Espace, Alt+Entrée | liaison de touches propre de dpcc | liaison de touches propre de dpcc |
| Second Ctrl+Espace après une liste vide de dpcc | liste de l'IDE (DelphiLSP) | pas de liste de l'IDE, c'est de nouveau dpcc qui répond |
| Options de l'IDE que dpcc règle | dans le jeu de DelphiLSP, sans le fournisseur (voir [Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin)) | aux emplacements du mode Plugin, plus le fournisseur |
| Passage à Plugin | après le redémarrage de Delphi 12, comme tout changement de mode dans cette version : OK enregistre seulement le choix et règle les options de l'IDE pour le prochain démarrage ; d'ici là, la session continue de travailler dans le mode avec lequel elle a commencé (voir [Basculer](#basculer)) | avec OK immédiatement si le champ « Code Insight Manager » a suivi, sinon après le redémarrage |

- **Ancien état** : si Delphi 12 était jusqu'ici en mode Plugin avec `dpcc.CodeInsight` comme gestionnaire, dpcc
  remet le gestionnaire sur DelphiLSP au démarrage suivant. Cela prend effet après un nouveau redémarrage de
  Delphi 12 ; d'ici là, dpcc reste le gestionnaire. La fenêtre Messages le signale une fois : « Mode Plugin on
  Delphi 12: dpcc switched the IDE's Code Insight provider back to DelphiLSP; takes effect after restarting
  Delphi 12. dpcc keeps showing the list, tooltip and parameter hint itself. » (mode Plugin sous Delphi 12 : dpcc a
  rétabli le fournisseur Code Insight de l'IDE sur DelphiLSP ; prend effet après le redémarrage de Delphi 12. dpcc
  continue d'afficher lui-même la liste, l'infobulle et l'aide aux paramètres.)
- **dpcc choisi dans la boîte de dialogue de l'IDE** (Editor › Language › Code Insight, champ « Code Insight
  Manager ») : compte comme souhait du mode Plugin, qui, comme tout changement de mode, ne prend effet
  qu'après le redémarrage de Delphi 12. dpcc remet le gestionnaire sur DelphiLSP dans le registre, avec effet après
  le redémarrage. Y choisir DelphiLSP alors que Plugin s'applique ne change rien. Un autre gestionnaire compte comme
  Off au démarrage suivant.
- La section [IDE](#ide) de la page affiche « Mode Plugin (Delphi 12): the IDE's Code Insight provider stays
  DelphiLSP (…); dpcc shows the list, tooltip and parameter hint next to it itself. » (mode Plugin, Delphi 12 : le
  fournisseur Code Insight de l'IDE reste DelphiLSP ; dpcc affiche lui-même à côté la liste, l'infobulle et l'aide
  aux paramètres). Si dpcc y figure encore comme fournisseur, la vérification donne la raison « Delphi 12: in mode
  Plugin DelphiLSP stays the Code Insight provider; dpcc switches it back to DelphiLSP (takes effect after restarting
  Delphi 12). » (Delphi 12 : dans le mode Plugin, DelphiLSP reste le fournisseur Code Insight ; dpcc le rétablit sur
  DelphiLSP, avec effet après le redémarrage de Delphi 12).
- Delphi 13 n'est pas concerné.

### Mode Server

- La liste, l'aide, l'infobulle au survol, la vue Structure et Ctrl+clic sont ceux de l'IDE ; les réponses viennent
  de `dpcc.LspServer.exe`. La liste, l'infobulle et l'aide aux paramètres de dpcc n'apparaissent pas, Ctrl+Espace et
  Ctrl+Maj+Espace vont à l'IDE.
- Les marques d'erreur de l'IDE (Error Insight) restent vides : `dpcc.LspServer.exe` ne fournit pas de diagnostics
  de code. dpcc ne règle pas `ErrorInsightLevel`.
- Sans quatre options Code Insight de l'IDE, l'IDE n'interroge pas le serveur : complétion de code, appel
  automatique, paramètres de code et infobulle Symbol Insight. Sans les infobulles Help Insight et évaluation
  d'expressions, elle n'affiche pas Help Insight au survol ni de valeur pendant le débogage. dpcc active lui-même les
  six dans le mode Server et les remet aux valeurs antérieures lors du passage à Off (voir
  [Options dans le mode Server](#options-dans-le-mode-server)). Dans la boîte de dialogue Code Insight de l'IDE, il n'y
  a rien à désactiver pour le serveur. L'IDE ne lit ces options qu'au prochain démarrage de Delphi.
- La redirection se fait depuis le plugin (hook sur `CreateProcessW` dans le module `IDELSP290.bpl` ou
  `IDELSP370.bpl`). dpcc ne modifie rien dans le dossier d'installation de Delphi et n'a pas besoin de droits
  d'administrateur. Détails, emplacements de l'EXE et lignes du journal : [Serveur LSP](lsp-server.md#mode-server).
- « Server » ne peut être choisi que si dpcc trouve l'EXE. Sinon, le bouton est grisé et le texte en dessous indique
  « Not available: dpcc.LspServer.exe is not installed (select the component “LSP server” in the setup). » (non
  disponible : dpcc.LspServer.exe n'est pas installé ; choisir le composant « LSP server » dans l'installateur). Si
  Server est déjà choisi, il le reste ; le lancement revient alors au DelphiLSP d'origine. L'infobulle du bouton
  indique l'emplacement trouvé de l'EXE (« Program: … », programme).
- Non pris en charge : l'IDE 64 bits de Delphi 13 (`bin64\bds.exe`). Le plugin est en 32 bits.

## Completion

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Open automatically after the dot (ouvrir automatiquement après le point) | `OpenAfterDot` | – | activé ; valeur de départ reprise une fois de l'IDE (voir [Après la mise à jour](#après-la-mise-à-jour)) | Après « . », la liste s'ouvre d'elle-même. Désactivé : dpcc ne signale à l'IDE aucun Code Insight après « . » (`GetCodeInsightType('.')` renvoie « aucun »), aucune liste ne s'ouvre ; Ctrl+Espace l'ouvre toujours, les autres déclencheurs (« ( », « [ », « < » en XMLDoc, « ; » après un constructeur) restent. Prend effet après OK immédiatement, sans redémarrage. Sous Delphi 13, l'IDE n'ouvre en outre après « . » que si Code completion et Auto invoke sont activés dans le jeu de dpcc ; dpcc règle les deux lui-même dans le mode Plugin (voir [Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin)). Dans Delphi 12, dpcc ouvre lui-même la liste après « . » (seulement dans le code, voir [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12)) ; l'option s'y applique de la même façon. Remplace « Auto invoke » dans la boîte de dialogue de l'IDE (voir [Code Insight de l'IDE](#code-insight-de-lide)). Verrouillé hors du mode Plugin. |
| Open on typing from characters (0 = never): (ouvrir lors de la saisie à partir de … caractères ; 0 = jamais) | `AutoMinChars` | `completion.autoMinChars` | 0 | 0 à 10 ; par défaut 0 = désactivé (comme avant l'ouverture pendant la saisie), pour l'activer régler par exemple 5. Lorsqu'on saisit un nom sans point devant, la liste ne s'ouvre que lorsque le mot situé avant le curseur compte ce nombre de caractères ; en dessous, dpcc n'interroge pas le serveur. 0 = la saisie ne l'ouvre jamais. Ctrl+Espace l'ouvre quelle que soit la longueur ; rien ne change après « . » ni pour les autres déclencheurs. Pour que l'IDE n'ouvre pas en plus sa propre liste pendant la saisie, dpcc règle `Auto Invoke Delay` = -1 dans le mode Plugin (voir [plus bas](#ce-que-dpcc-modifie-dans-lide)). Voir [Utilisation](usage.md#ouverture-pendant-la-saisie). |
| While typing, show: (pendant la saisie, afficher) | `CompletionListMode` | `completion.listMode` | Only matches | « Only matches » (`filter`, uniquement les résultats), « All entries, matches on top » (`all`, toutes les entrées, résultats en haut), « Matches, then the rest dimmed » (`rest`, résultats, puis le reste atténué, sous l'en-tête « More entries », autres entrées). S'applique aux listes des membres après « . » (valeur fixe). |
| Visible rows of the list: (lignes visibles de la liste) | `VisibleRows` | `completion.visibleRows` | 9 | 5 à 20 lignes. |
| Automatic width (largeur automatique) | `ListWidth` | `completion.listWidth` | activé (`ListWidth` = 0) | Sur la même ligne que « Visible rows of the list ». Activé : la liste s'élargit avec l'entrée la plus large. Désactivé : la dernière largeur tirée (240 à 720). Tirer le bord droit de la liste définit aussi la largeur. |
| Show documentation of the selected entry next to the list (afficher la documentation de l'entrée choisie à côté de la liste) | `CompletionDocs` | `completion.docs` | activé | À côté de la liste, l'entrée choisie montre ce que sa ligne n'affiche pas déjà : déclaration complète, remarque sur deprecated, résumé de la XMLDoc ou du commentaire, surcharges. Sans un tel contenu, la zone n'apparaît pas. Apparaît environ 250 ms après la sélection, se charge en arrière-plan, ne prend jamais le focus. Voir [Utilisation](usage.md#documentation-de-lentrée-choisie). Prend effet immédiatement après OK, sans redémarrage. Désactivé en dehors du mode Plugin. dpcc ne lit pas les valeurs `PanelWidth` et `PanelCollapsed` de l'ancien panneau de détails. |
| Show reserved words in the list (afficher les mots réservés dans la liste) | – | `completion.keywords` | activé ; valeur de départ reprise une fois de l'IDE (voir [Après la mise à jour](#après-la-mise-à-jour)) | Mots-clés comme `begin`, `if` ou `procedure` dans la liste, selon la position, jamais après « . » ; dans le plugin seulement à partir d'un caractère saisi. Désactivé : le serveur les omet. Enregistré dans `%APPDATA%\dpcc\settings.json` sous la clé que lit le serveur ; une valeur déjà réglée là s'applique et apparaît sur la page. Prend effet après OK sans redémarrage, à partir de la liste suivante : le serveur relit le fichier dès qu'il change. Dans le plugin, l'option remplace « Show reserved words » dans la boîte de dialogue de l'IDE. Comme `dpcc.LspServer.exe` lit le même fichier, la valeur s'applique aussi dans le mode Server. Là, le serveur n'envoie des mots-clés que si les deux sont activés : cette option et « Show reserved words » (afficher les mots réservés, `Show Reserved Words`) dans la boîte de dialogue Code Insight de l'IDE (l'IDE la transmet comme `enableKeyWordCompletion`) ; si l'un des deux est désactivé, aucun ne vient. Là, ils viennent aussi sans caractère saisi. Utilisable dans les modes Plugin et Server, verrouillé en Off ; OK en mode Server écrit la valeur dans `settings.json`. |
| Show the IDE's code templates in the list (afficher les modèles de code de l'IDE dans la liste) | `IdeTemplates` | – | activé | Les modèles de code de l'IDE (live templates comme `for`, `try..finally`, `case`, y compris les vôtres) apparaissent comme entrées de la liste (type « template », modèle), seulement à partir d'un caractère saisi et seulement là où ils conviennent, jamais après « . ». dpcc ne propose pas les modèles sans indication de contexte. L'acceptation insère le modèle par l'IDE, avec ses points et ses scripts. dpcc ne modifie pas les options de modèles de la boîte de dialogue Code Insight de l'IDE (voir [Code Insight de l'IDE](#code-insight-de-lide)). Voir [Utilisation](usage.md#modèles-de-code-de-lide). Prend effet immédiatement après OK, sans redémarrage. Mode Plugin seulement, sinon désactivé ; en mode Server, les modèles restent l'affaire de l'IDE. |
| Frequently and recently chosen entries first (entrées choisies fréquemment et récemment en tête) | `Learning` | `completion.learning` | activé | Pondération apprise : les entrées acceptées reçoivent un bonus dans le classement. À partir de 5 acceptations, une entrée est considérée comme « frequent » (fréquente). Enregistré dans `%APPDATA%\dpcc\usage.json`, au plus 5 000 entrées. |
| Bouton « Reset history » (réinitialiser l'historique) | – | – | – | À droite de « Frequently and recently chosen entries first ». Vide immédiatement la pondération apprise ; le bouton reste ensuite grisé jusqu'à la fermeture de la boîte de dialogue. |
| “Complete statement” command (Alt+Enter) (commande « compléter l'instruction ») | `StatementCommand` | – | activé | Alt+Entrée dans l'éditeur complète l'instruction au curseur et place le curseur sur la ligne suivante, en une seule étape d'annulation (voir [Utilisation](usage.md#compléter-linstruction)). Désactivé : Alt+Entrée reste à l'IDE. Ne modifie aucun réglage de l'IDE. Prend effet après OK, sans redémarrage. Utilisable dans les modes Plugin et Server, grisé en Off. |

## When accepting

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Add parentheses to methods (ajouter les parenthèses aux méthodes) | `AutoParentheses` | `completion.autoParentheses` | activé | Ajoute les parenthèses lors de l'acceptation d'une routine avec paramètres et ouvre l'aide aux paramètres ; un « ) » tapé juste devant fait sauter la parenthèse automatique. |
| Prefill arguments on accept (préremplir les arguments à l'acceptation) | `ArgumentPlaceholders` | – | désactivé | En retrait sous « Add parentheses to methods ». Lors de l'acceptation d'une routine avec paramètres, dpcc place entre les parenthèses un espace réservé par paramètre, prérempli avec une variable locale adaptée, sinon avec le nom du paramètre ; Tab passe au suivant. Seulement pour les routines sans surcharges ; les paramètres avec valeur par défaut sont omis. Prend effet après OK, sans redémarrage. Mode Plugin seulement, sinon désactivé ; désactivé aussi tant que « Add parentheses to methods » est désactivé. |
| Accept with “(”, “;” and “.” (accepter avec « ( », « ; » et « . ») | `CommitCharacters` | `completion.commitCharacters` | activé | Caractères de validation : si l'entrée sélectionnée correspond de façon univoque, l'un de ces caractères l'accepte ; le caractère reste en place. Sinon, seul le caractère reste et la liste se ferme. |
| Add the unit to uses automatically (ajouter automatiquement l'unité à uses) | – (auparavant `AutoUses`) | `completion.autoUses` | activé | Pour les entrées qui affichent à droite « + » et le nom d'une unité (par exemple « + System.SysUtils »), dpcc ajoute cette unité dans `uses` lors de l'acceptation, dans le plugin dans la même étape d'annulation. Désactivé : dans le plugin, ces entrées restent, seul le nom est inséré. S'applique aussi dans le mode Server : là, `dpcc.LspServer.exe` propose des symboles d'unités pas encore incluses (le détail après le nom se termine par « + Unit ») et envoie l'entrée `uses` comme seconde modification (une étape d'annulation à part : pour revenir à l'état d'avant l'acceptation, trois étapes si un début de mot avait été saisi, sinon deux ; voir [Utilisation](usage.md#unité-dans-uses-en-mode-serveur)) ; désactivé, ces entrées y manquent entièrement, car sinon l'IDE n'insérerait que le nom. Stocké dans `%APPDATA%\dpcc\settings.json` sous la clé que lit le serveur ; une valeur déjà définie là s'applique et apparaît sur la page. Prend effet après OK sans redémarrage, dès la liste suivante. Utilisable dans les modes Plugin et Server, verrouillé en Off ; OK en mode Server écrit la valeur dans `settings.json`. |

## Parameter hint and tooltip

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Parameter hint on “(” and “,” (aide aux paramètres sur « ( » et « , ») | `ParameterHints` | `completion.parameterHints` | activé | Désactivé : pas d'aide aux paramètres de dpcc, pas même via Ctrl+Maj+Espace ni après l'acceptation avec parenthèses. Dans Delphi 13, l'ouverture automatique sur « ( » et « , » n'atteint dpcc que si l'IDE appelle dpcc comme fournisseur (voir [Utilisation](usage.md#interaction-avec-delphilsp)) ; dans Delphi 12, dpcc reconnaît lui-même « ( » et « , » dans le code. |
| Own tooltip when hovering identifiers (infobulle propre au survol des identificateurs) | `HoverTooltip` | `editor.hoverTooltip` | activé | Infobulle de dpcc. Tant qu'elle est activée, dpcc désactive, dans le mode Plugin, Help Insight et l'infobulle Symbol Insight de l'IDE (`Help Insight`, `Declaration Information`) et masque immédiatement, sans redémarrage, une fenêtre Help Insight qui apparaît quand même. Verrouillé hors du mode Plugin. |
| Show values while debugging (turns off the IDE's value tooltip) (afficher les valeurs pendant le débogage ; désactive l'infobulle de valeur de l'IDE) | `DebugHoverValues` | `debug.hoverValues` | activé | En retrait sous l'infobulle. Lorsque le programme est arrêté, la valeur de l'expression figure en haut de l'infobulle ; dpcc désactive alors l'évaluation d'expressions dans l'infobulle de l'IDE (`ToolTip Watches`). Qui veut l'infobulle de valeur de l'IDE désactive cette option. Verrouillé tant que « Own tooltip … » est désactivé. |
| Popup appearance: (apparence des fenêtres contextuelles) | `PopupLook` | `editor.popupLook` | Subtle | « Intense » (`intense`, intense), « Subtle » (`subtle`, discret), « Plain » (`plain`, sobre). Détermine l'intensité des couleurs des fenêtres de dpcc : liste de complétion, infobulle et aide aux paramètres, ainsi que les marques d'espaces réservés dans l'éditeur. Ce que change chaque niveau est décrit sous [Apparence des fenêtres contextuelles](#apparence-des-fenêtres-contextuelles). Après OK, s'applique dès la prochaine ouverture d'une fenêtre. Une valeur inconnue dans le registre compte comme Subtle. Verrouillé hors du mode Plugin. |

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
| Additional source folders (separated by “;”, including subfolders): (dossiers source supplémentaires, séparés par « ; », sous-dossiers compris) | – | `index.extraSourceFolders` | vide | Dossiers contenant le code source de bibliothèques qui n'existent sinon qu'en `.dcu` (DUnitX, DUnit, FireDAC, composants). Les sous-dossiers comptent aussi (sans `.git`, `__history`, `__recovery`) ; `$(Nom)` et `%Nom%` sont résolus. « + Unit » propose leurs unités ; elles sont chargées à la demande et ont leur propre cache. Enregistré dans `%APPDATA%\dpcc\settings.json` (dans le fichier aussi sous forme de liste), pas dans le registre ; le serveur reconstruit l'index sans redémarrage. Remplace l'ancien interrupteur `index.officeAndWinRt` : les bibliothèques de types Office et WinRT figurent toujours dans le catalogue. Verrouillé hors du mode Plugin. Voir [Index et cache](index-cache.md#dossiers-source-supplémentaires). |
| Bouton « Rebuild index » (reconstruire l'index) | – | – | – | Demande confirmation, supprime tous les caches d'index et reconstruit l'index. Ne dépend pas du mode de fonctionnement. Voir [Index et cache](index-cache.md#reconstruire-lindex). |

## IDE

| Option | Valeur de registre | Clé | Par défaut | Effet |
|---|---|---|---|---|
| Bouton « Check now » (vérifier maintenant) | – | – | – | À sa droite, les lignes d'état : mode et fournisseur, si un changement attend encore le redémarrage de Delphi (comparé au fournisseur avec lequel travaille l'IDE en cours), ce que dpcc a réglé dans l'IDE et le résultat de la vérification (par exemple « 1 difference: Auto Code Completions »). La ligne s'agrandit avec le texte ; dans la police de la boîte de dialogue, en gris. Si, dans Delphi 12, un changement de mode est en attente, la première ligne d'état le dit (« Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin. », le mode Server s'applique après le redémarrage de Delphi 12 ; d'ici là, dpcc continue de travailler dans le mode Plugin) au lieu de décrire le mode choisi comme déjà effectif. Lu à l'ouverture de la page ; le bouton relit et mesure aussi de nouveau la phrase sous le [mode de fonctionnement](#mode-de-fonctionnement). Lit seulement, ne modifie rien ; ne dépend pas du mode de fonctionnement. Voir [Ce que dpcc modifie dans l'IDE](#ce-que-dpcc-modifie-dans-lide). |
| Log the flow (log file) (journaliser le déroulement) | `Diagnose` | – | désactivé | Pour chaque action (Ctrl+clic ou « Find Declaration », complétion, survol, aide aux paramètres), écrit chaque étape, de l'appel de l'IDE jusqu'au résultat, dans le journal de diagnostic à côté du BPL du plugin. Aucun code source, sauf le mot à la position. Le même DWORD que l'ancien `Diagnose` = 1 réglé à la main : une valeur réglée ainsi apparaît cochée. Agit immédiatement après OK, sans redémarrage ; la fenêtre Messages nomme alors le fichier, l'infobulle de la case aussi. Ne dépend pas du mode de fonctionnement. Voir [Dépannage](troubleshooting.md#journal-du-déroulement). |

## Valeurs fixes

Ces options ne figurent plus sur la page. Elles ont une valeur fixe, leur ancienne valeur par défaut :

- **Delay before automatic opening (délai avant l'ouverture automatique, par exemple après « . ») : 150 ms**
  (`OpenDelayMs`, `completion.openDelayMs`). Ne vaut que pour l'ouverture automatique (après « . » et pendant la
  saisie), pas pour Ctrl+Espace. dpcc n'ouvre automatiquement que dans le mode Plugin ; dans les modes Off et
  Server, dpcc n'ouvre aucune liste (voir [Utilisation](usage.md#interaction-avec-delphilsp)).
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
- OK n'enregistre plus que les valeurs de la page : le mode de fonctionnement de la version de Delphi en cours et
  douze options dans le registre,
  `index.extraSourceFolders` dans `settings.json`. Auparavant, chaque OK écrivait environ 600 valeurs de registre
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
- Nouveau dans la section **IDE** : « Log the flow (log file) » (journaliser le déroulement). Il active le même
  journal de diagnostic que la valeur de registre `Diagnose` = 1, réglée jusqu'ici uniquement à la main, désormais
  sans redémarrage. Depuis, OK écrit aussi `Diagnose` ; si vous aviez réglé la valeur à la main, la case apparaît
  cochée.
- Nouveau dans la section **Completion** : « Open automatically after the dot » et « Show reserved words in the
  list ». dpcc masque les champs correspondants dans la boîte de dialogue Code Insight de l'IDE (voir
  [Code Insight de l'IDE](#code-insight-de-lide)).
- Valeurs de départ des deux interrupteurs : une seule fois au premier démarrage après la mise à jour où le mode Plugin s'applique
  (dans les modes Off et Server, dpcc ne lit ni n'écrit rien pour cela), depuis le jeu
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
    version de Delphi qui démarre en premier dans le mode Plugin fournit donc les valeurs de départ. La ligne du journal est
    « Startwerte aus den Code-Insight-Optionen der IDE übernommen (einmalig, …): OpenAfterDot = …;
    CompletionKeywords = … » (les lignes du journal sont toujours en allemand).
- Fonctions de l'IDE dans le jeu de dpcc, seulement sous **Delphi 13** et seulement dans le mode Plugin : si
  `Auto-block Completion`, `Block Wrap Style`, `Code Templates`, `Auto Complete Templates` ou `Sync Edit Hints`
  manquent dans `Code Insight\Borland.EditOptions.Pascal`, dpcc reprend une fois la valeur du jeu de DelphiLSP au
  premier démarrage.
  - Seulement dans les lacunes : les valeurs existantes restent, une clé absente n'est pas créée.
  - Sans marqueur `IdeSet` : la valeur appartient ensuite à l'utilisateur, Off ne la remet pas en arrière.
  - Le marqueur `IdeAdopted 37.0 IdeFeatures` consigne que c'est fait, même si rien ne manquait. En général le jeu
    est complet ; le journal indique alors « IDE-Funktionen: im Satz von dpcc nichts zu übernehmen ».
- **Delphi 12** : dpcc n'écrit rien pour cela. Sous Delphi 12, DelphiLSP reste le gestionnaire même dans le mode
  Plugin (et dpcc indique comme jeu d'options celui de DelphiLSP) ; la complétion de blocs et les modèles y suivent
  donc, sans reprise, les valeurs réglées pour DelphiLSP (voir [Code Insight de l'IDE](#code-insight-de-lide)). Les
  marqueurs que des versions antérieures ont créés sous Delphi 12 pour `Code Insight\Borland.EditOptions.Pascal` sont
  nettoyés par dpcc au prochain démarrage (valeur rétablie, ou supprimée si elle n'existait pas auparavant ; dans le
  journal « aufgeräumt (alter Ort) »).
- **Delphi 12, mode Plugin** : depuis cette version, le gestionnaire Code Insight reste DelphiLSP (voir
  [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12)). Si `dpcc.CodeInsight` était inscrit jusqu'ici, dpcc le
  remet sur DelphiLSP au démarrage suivant (effet après un nouveau redémarrage) et désactive dans le jeu de DelphiLSP
  « Auto invoke » (appel automatique) et « Code parameters » (paramètres de code). Son marqueur pour le fournisseur
  disparaît.
- **Mode Server, infobulles de l'IDE** : depuis cette version, le mode Server active aussi l'infobulle Help Insight
  (`Help Insight`) et l'évaluation d'expressions dans l'infobulle (`ToolTip Watches`), avec marqueur et retour en
  arrière (voir [Options dans le mode Server](#options-dans-le-mode-server)). Si des versions antérieures les ont
  laissées à `False` sans marqueur, dpcc reprend cela une fois au premier démarrage (voir
  [Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)).
- Depuis cette version, `usage.json` suit la même règle que `settings.json` (voir [Stockage](#stockage)) ; pour les
  utilisateurs ordinaires, c'est le même emplacement qu'avant, `%APPDATA%\dpcc`.
- « Add the unit to uses automatically » est désormais stocké sous `completion.autoUses` dans `settings.json` au lieu
  de la valeur de registre `AutoUses`, car `dpcc.LspServer.exe` le lit aussi. dpcc copie une fois dans le fichier une
  valeur de registre existante au premier démarrage, dans chaque mode de fonctionnement et sans qu'il faille ouvrir la
  page (dans le journal « Einstellungen: AutoUses aus der Registry nach settings.json übernommen
  (completion.autoUses) »). Si la clé figure déjà dans le fichier, elle s'applique et dpcc ne copie rien. La valeur de
  registre reste en place et n'est plus écrite.
- « Add the unit to uses automatically » (ajouter automatiquement l'unité à uses) et « Show reserved words in the
  list » (afficher les mots réservés dans la liste) sont désormais utilisables aussi dans le mode Server (auparavant
  grisés là), car `dpcc.LspServer.exe` lit les deux dans `settings.json` (sans redémarrage, à partir de la liste
  suivante) ; OK les y écrit alors. En Off, ils restent grisés ; toutes les autres options de la page restent
  utilisables seulement en Plugin (voir [La page](#la-page)).
- « Finish incomplete properties » (`Finish properties`) est commun à tous les fournisseurs sous
  `<base>\Class Completion` ; dpcc n'y touche pas.

## Stockage

| Emplacement | Contenu |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | toutes les options de la page sauf `index.extraSourceFolders`, `completion.keywords` et `completion.autoUses`, dont `OpenAfterDot` (« Open automatically after the dot »). En plus, les marqueurs de la reprise unique depuis l'IDE (`IdeAdopted OpenAfterDot`, `IdeAdopted CompletionKeywords`, `IdeAdopted 37.0 IdeFeatures`, DWORD 1 ; voir [Après la mise à jour](#après-la-mise-à-jour)) et le marqueur `IdeAdopted <version> TooltipMarkers` (DWORD 1 ; voir [Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)) ; OK ne les écrit pas. Interrupteurs et nombres en DWORD (interrupteurs 0/1), choix en texte (`CompletionListMode` : `filter`, `all`, `rest` ; `PopupLook` : `intense`, `subtle`, `plain` ; le mode de fonctionnement par version sous `OperatingMode 23.0` ou `OperatingMode 37.0` : `off`, `plugin`, `server`). L'ancien interrupteur principal `Enabled` (DWORD, commun à toutes les versions) n'est plus que lu, voir plus bas. En plus, les marqueurs pour les réglages de l'IDE (plus bas) et `PathOverrideBackup` de `Tools\IdePath.ps1`. Lu seulement, jamais écrit : l'interrupteur de support `LogNames` (voir [Dépannage](troubleshooting.md)) et `FpuGuard` (DWORD, protection anti-plantage virgule flottante dans Delphi 12 : 1 = activée, 0 = désactivée, absent = activée ; la variable d'environnement `DPCC_FPUGUARD` prime ; voir [Dépannage](troubleshooting.md#protection-anti-plantage-virgule-flottante-delphi-12)). `Diagnose` (« Log the flow (log file) ») fait désormais partie des valeurs de la page ; OK l'écrit sous forme 0 ou 1, une valeur réglée à la main reste valable. Les anciennes valeurs des options fixes et des options supprimées restent en place, mais sans effet ; dpcc ne les écrit plus. |
| `%APPDATA%\dpcc\settings.json` | `index.extraSourceFolders`, `completion.keywords` et `completion.autoUses` (tous depuis la page) et `hints.xmlDocMaxLines` (réglable uniquement dans le fichier). Si `completion.keywords` manque dans le fichier, une valeur de registre `CompletionKeywords` s'applique, sinon activé. Si `completion.autoUses` manque, dpcc copie une fois au démarrage une valeur de registre `AutoUses` dans le fichier (voir [Après la mise à jour](#après-la-mise-à-jour)) ; sans elle, activé s'applique. Le serveur dans le processus de l'IDE lit lui-même le fichier et le surveille. dpcc lit seulement `hints.xmlDocMaxLines` et n'écrit jamais la clé ; si elle manque dans le fichier, une valeur de registre `XmlDocMaxLines` d'une version antérieure s'applique, sinon 0. dpcc ne touche pas aux autres clés du fichier. Une ancienne valeur `hints.xmlDocExpand` ou `hints.xmlDocFull` reste sans effet. |
| `%APPDATA%\dpcc\settings-history.json` | uniquement issu de versions antérieures : états antérieurs des réglages. dpcc n'écrit ni ne lit plus ce fichier ; il peut être supprimé. |
| `%APPDATA%\dpcc\usage.json` | historique de la pondération apprise. L'emplacement suit la même règle que `settings.json` (variable d'environnement `APPDATA`) ; si elle manque, dpcc ne garde l'historique qu'en mémoire. |
| `%APPDATA%\dpcc\favorites.json` | favoris épinglés |

Un fichier `usage.json` ou `favorites.json` inutilisable est déplacé par dpcc à côté, sous le nom `….defekt`, et dpcc
repart de zéro. Un fichier verrouillé n'est pas écrasé.

Mode de fonctionnement au premier démarrage d'une version :

- Si la version de Delphi n'a pas encore sa propre valeur `OperatingMode <version>`, l'ancien `Enabled` s'applique :
  0 → Off, toute autre valeur → Plugin. Si `Enabled` manque aussi, Server s'applique (voir plus bas). Une valeur
  illisible compte comme une valeur manquante. Une valeur `OperatingMode <version>` enregistrée s'applique sans
  changement ; les installations existantes gardent leur état.
- dpcc écrit aussitôt le résultat sous le nom de la version au premier démarrage. `Enabled` reste ensuite en place
  sans changement et n'est plus écrit.
- S'il n'existe ni valeur propre ni `Enabled` (premier démarrage après l'installation), Server s'applique : dpcc règle
  le fournisseur Code Insight de l'IDE sur DelphiLSP (`Borland.CodeInsight.LSP.Pascal`), même si un autre fournisseur
  est inscrit (comme lors du passage à Server avec OK), active les six
  [options pour le serveur](#options-dans-le-mode-server) (avec des marqueurs comme là-bas) et redirige le lancement
  de `DelphiLSP.exe` vers `dpcc.LspServer.exe`. Comme l'IDE est de toute façon en fonctionnement LSP au premier
  démarrage, un redémarrage n'est généralement pas nécessaire. Seulement si dpcc a dû activer l'une des six
  options, celle-ci ne vaut qu'à partir du prochain démarrage de Delphi ; seulement dans ce cas, un message apparaît
  dans l'onglet **dpcc** de la fenêtre Messages. Dans le journal : « Betriebsart für Delphi <Scope>: kein
  gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server » et « IDE-Kontext: erster Start ohne
  gespeicherte Betriebsart, Vorgabe Server ».
- Si dpcc ne trouve pas `dpcc.LspServer.exe` (par exemple parce que le composant « LSP server » a été désélectionné
  dans l'installateur), Server ne peut pas être choisi et Plugin s'applique comme avant : dpcc bascule le fournisseur
  sur dpcc, ce qui prend effet après le redémarrage de Delphi (dans Delphi 12, le fournisseur reste DelphiLSP ; dpcc
  ne règle que les options, qui s'appliquent elles aussi après le redémarrage). Dans le journal : « Betriebsart für
  Delphi <Scope>:
  kein gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server nicht wählbar (dpcc.LspServer.exe nicht
  gefunden), deshalb Plugin » et « IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe Plugin ».

Tout remettre aux valeurs par défaut : fermer l'IDE et supprimer la clé `HKCU\Software\dpcc\IdePlugin` ainsi que
`settings.json`. Auparavant, choisir le mode Off, confirmer avec OK et redémarrer Delphi une fois, afin que dpcc rende
le fournisseur (Delphi 13) et les réglages de l'IDE (voir plus bas). Au démarrage suivant, la valeur par défaut Server
s'applique
de nouveau (Plugin sans `dpcc.LspServer.exe`), comme décrit plus haut.

## Ce que dpcc modifie dans l'IDE

dpcc fonctionne, pour chaque version de Delphi, dans l'un de trois [modes de fonctionnement](#mode-de-fonctionnement)
qui s'excluent. Le mode se choisit sur la page ; au démarrage de Delphi, dpcc l'accorde avec le fournisseur Code
Insight choisi pour Delphi dans les options de l'IDE (valeur `Insight Manager` sous
`HKCU\<base>\Editor\Source Options\Borland.EditOptions.Pascal`). C'est identique pour Delphi 12
(`<base>` = `Software\Embarcadero\BDS\23.0`) et Delphi 13 (`…\BDS\37.0`).

| Mode | Fournisseur de l'IDE | dpcc | Ce que dpcc modifie dans l'IDE |
|---|---|---|---|
| Off | DelphiLSP (par défaut de l'IDE) ou un autre fournisseur | aucune fenêtre, aucune redirection | Il annule ce qu'il a lui-même modifié. Il ne fait que vérifier les valeurs dont DelphiLSP a besoin et écrit le résultat dans le journal. |
| Plugin | Delphi 13 : dpcc (`dpcc.CodeInsight`) ; Delphi 12 : DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | serveur intégré, liste, infobulle et aide aux paramètres propres ; dans Delphi 12 à côté de DelphiLSP | Il règle les options du tableau [Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin). Dans Delphi 12, il remet un autre fournisseur sur DelphiLSP, jamais sur dpcc. |
| Server | DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | pas de serveur intégré, aucune fenêtre ; le lancement de `DelphiLSP.exe` est redirigé vers `dpcc.LspServer.exe` | Il règle les six options de [Options dans le mode Server](#options-dans-le-mode-server) et annule tout le reste comme pour Off. Avec OK (et au premier démarrage sans mode enregistré), il règle le fournisseur sur DelphiLSP. La redirection se trouve dans le processus de l'IDE, pas dans le registre. |

Il n'existe pas d'Open Tools API pour ces réglages : ils se trouvent dans le registre de l'IDE et sont lus au
démarrage de l'IDE. dpcc les y lit et les y écrit, indépendamment de la version, via la clé de base de l'IDE en cours.

### Basculer

> **État au 4 décembre 2026 :** le mode Server signifie désormais : le plugin démarre lui-même `dpcc.LspServer.exe`
> comme processus séparé et affiche les mêmes fenêtres que dans le mode Plugin. Pour l'IDE, le mode Server se
> comporte comme le mode Plugin (Delphi 13 : fournisseur dpcc et les options du mode Plugin ; Delphi 12 : le
> fournisseur reste DelphiLSP, dpcc règle les mêmes options dans le jeu de DelphiLSP). Un passage entre Plugin et
> Server n'écrit donc rien dans l'IDE ; dans Delphi 13, il prend effet immédiatement avec OK, dans Delphi 12 après
> le redémarrage. Off rétablit comme avant les valeurs d'avant dpcc. La redirection de `DelphiLSP.exe` et les six
> « options pour le serveur » n'existent plus. Ce que les points suivants et les sections
> [Mode Server](#mode-server) et [Options dans le mode Server](#options-dans-le-mode-server) en disent est dépassé
> et sera révisé.

- **Plugin** et OK : dpcc bascule le fournisseur de l'IDE sur dpcc (`Insight Manager` = `dpcc.CodeInsight`) et règle
  les options. Le fournisseur précédent est mémorisé. Dans Delphi 12, il ne règle que les options ; le fournisseur
  reste DelphiLSP (un autre fournisseur passe sur DelphiLSP, sans marqueur).
- **Off** et OK, alors que Plugin s'appliquait : dpcc rétablit le fournisseur (celui mémorisé, sinon DelphiLSP) et
  annule ses autres modifications. Dans Delphi 12, le fournisseur est déjà DelphiLSP ; seules les options reviennent
  en arrière.
- **Server** et OK : dpcc règle dans tous les cas le fournisseur sur DelphiLSP (même depuis un autre fournisseur, et
  non sur la valeur mémorisée), active les six [options pour le serveur](#options-dans-le-mode-server) et annule
  ses autres réglages Code Insight comme pour Off.
- **Entre Plugin et Server** : une option que les deux modes veulent de la même façon (dans Delphi 13 complétion de
  code, appel automatique, paramètres de code) reste telle quelle ; dpcc ne la remet pas brièvement en arrière pour la
  régler de nouveau, et son marqueur garde la valeur d'avant la première modification. Symbol Insight, Help Insight et
  l'évaluation d'expressions sont désactivés par Plugin (avec l'infobulle propre) et activés par Server ; leur
  marqueur reste en place. Ce que seul Plugin règle (délai pendant la saisie,
  `AutoInvokeCompletionOnParameterInsight`, fournisseur) revient à la valeur antérieure lors du passage à
  Server. Dans Delphi 12, Plugin désactive en plus « Auto invoke » et « Code parameters », que Server active, et seul
  Server règle la complétion de code (voir
  [Emplacements des clés selon la version](#emplacements-des-clés-selon-la-version)).
- Depuis ou vers **Plugin**, le fournisseur change dans Delphi 13. Cela prend effet avec OK si le champ
  « Code Insight Manager » de l'IDE a suivi dans la même boîte de dialogue (voir [Les deux emplacements dans la boîte de
  dialogue des options](#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options)), sinon après le redémarrage de
  Delphi : si la page Code Insight de l'IDE n'a pas été affichée avec le langage Delphi dans la même boîte de dialogue.
- Dans **Delphi 12**, tout changement de mode ne prend effet qu'après le redémarrage de Delphi 12 : l'IDE ne lit ses
  options Code Insight qu'au démarrage et ne lance son serveur de langage qu'une fois par groupe de projets. OK
  enregistre le choix et écrit le registre pour le prochain démarrage ; d'ici là, la session continue de travailler
  dans le mode avec lequel elle a commencé (les fenêtres de dpcc, le serveur intégré et la redirection restent tels
  quels). L'onglet **dpcc** le dit en une ligne (« Mode Server takes effect after restarting Delphi 12; until then
  dpcc keeps working in mode Plugin. » (le mode Server s'applique après le redémarrage de Delphi 12 ; d'ici là, dpcc
  continue de travailler dans le mode Plugin)) ; si l'on choisit de nouveau le mode du démarrage, il indique qu'aucun
  changement n'est plus en attente. Le fournisseur ne change jamais dans Delphi 12 (toujours DelphiLSP).
- **Qui répond en ce moment** figure sous forme de phrase mesurée dans l'onglet **dpcc** et sur la page sous le [mode
  de fonctionnement](#mode-de-fonctionnement) : une fois après le démarrage de Delphi (dans le mode Server, d'abord
  l'état intermédiaire « … for now nobody answers, dpcc.LspServer.exe starts with the first project. »), puis
  seulement lorsque la phrase change : quand l'IDE lance son serveur de langage, quand `dpcc.LspServer.exe` se termine
  après son lancement (« … nobody answers any more because dpcc.LspServer.exe (PID n) has ended; … »), quand le
  serveur intégré tourne, ou après OK. Il n'y a pour cela ni minuterie qui remplit l'onglet, ni fenêtre, ni marque
  dans la liste. dpcc remarque le début et la fin des deux processus en arrière-plan en une seconde environ.
  `dpcc.log` contient la même phrase en allemand (« Betriebsart: Server gewählt; es antwortet … ») ; avec « Log the
  flow (log file) », le journal de diagnostic contient en plus une ligne avec toutes les valeurs mesurées
  (« Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam Server; Umleitung eingebaut, 1 Umleitung(en),
  dpcc.LspServer.exe läuft (PID n) (gefunden); DelphiLSP nicht gestartet; eingebauter Server gesperrt; Fall passt »).
- Si dpcc a dû écrire des options de l'IDE dès le démarrage dans **Delphi 12** (premier démarrage après
  l'installation, anciennes valeurs), l'IDE les a déjà lues pour cette session. La fenêtre Messages les nomme alors
  comme après OK (« Delphi 12: dpcc changed Code Insight options of the IDE (…). The IDE reads them only at the next
  start of Delphi 12; until then the previous ones apply. » (Delphi 12 : dpcc a modifié des options Code Insight de
  l'IDE ; l'IDE ne les lit qu'au prochain démarrage de Delphi 12, d'ici là les anciennes s'appliquent)).
- **Entre Off et Server** (l'IDE est déjà en fonctionnement LSP), aucun redémarrage n'est nécessaire dans Delphi 13.
  L'IDE lance son serveur lorsque la première unité d'un groupe de projets est affichée, un par groupe de projets ; un
  serveur lancé reste jusqu'à la fermeture du groupe. Dans Delphi 13, la redirection relit le mode à chaque lancement
  de DelphiLSP. Donc : fermer puis rouvrir le groupe de projets.
  Si dpcc doit d'abord activer les six options Code Insight du serveur (voir
  [Options dans le mode Server](#options-dans-le-mode-server)), cela ne vaut qu'après le redémarrage de Delphi
  (mesuré le 28.11.2026 dans Delphi 12 et 13). La fenêtre Messages le signale une fois (« Mode Server: the next time
  the IDE starts its Code Insight server … » (mode Server : au prochain lancement du serveur Code Insight de l'IDE …)
  ou « Mode Off: the next time a project group is opened … » (mode Off : à la prochaine ouverture d'un groupe de
  projets …)). Dans Delphi 12, ce changement aussi ne prend effet qu'après le redémarrage (voir plus haut) : la
  redirection y décide pendant toute la session d'après le mode du démarrage, et l'onglet **dpcc** affiche la ligne
  sur le redémarrage à la place de ces messages.
- **Au démarrage de Delphi**, le mode suit le fournisseur choisi : si dpcc est choisi, Plugin s'applique. Si DelphiLSP
  est choisi (ou aucun fournisseur n'est inscrit), un mode Server enregistré reste en place, sinon Off s'applique. Si
  un autre fournisseur est choisi, Off s'applique ; si Server était choisi, la fenêtre Messages le signale. Exception :
  le premier démarrage sans valeur enregistrée : la valeur par défaut Server s'applique alors, quel que soit le
  fournisseur choisi (Plugin sans `dpcc.LspServer.exe` ; voir [Stockage](#stockage)). Dans Delphi 12, un mode Plugin
  enregistré reste en place même avec DelphiLSP (ou sans fournisseur inscrit) ; si dpcc y est inscrit, Plugin
  s'applique et dpcc remet le fournisseur sur DelphiLSP (effet après le prochain redémarrage).
- **Dans les options de l'IDE** (Code Insight), choisir un fournisseur : dpcc → Plugin ; un autre fournisseur alors que
  Plugin s'applique → Off (comme avant) ; DelphiLSP alors que Server s'applique → Server reste. Dans Delphi 12, dpcc
  compte comme souhait du mode
  Plugin (le fournisseur revient sur DelphiLSP après la boîte de dialogue, avec effet après le redémarrage), et
  DelphiLSP alors que Plugin s'applique → Plugin reste. Si l'IDE signale ce choix à dpcc, le mode suit
  immédiatement ; sinon le choix s'applique au prochain démarrage. Dans Delphi 12, cela aussi n'est que le choix
  pour le prochain démarrage : il prend effet après le redémarrage, avec la même ligne dans l'onglet **dpcc**. Le
  choix survit à la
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
  OK selbst umgestellt: … (gilt sofort, ohne Neustart) ». Elle ne lit toujours les six options Code Insight pour le
  serveur qu'au prochain démarrage.
- Ces messages figurent dans l'onglet propre **dpcc** de la fenêtre Messages (View › Tool Windows › Messages), et non
  dans l'onglet « Build », que la génération suivante vide.
- Comme l'IDE réécrit ses options d'éditeur depuis la mémoire avec OK, dpcc n'écrit qu'après la boîte de dialogue,
  vérifie ensuite et écrit encore une fois l'état voulu à la fermeture de Delphi. Cela vaut aussi pour les retours en
  arrière sans marqueur (Off, Server → Off, infobulle désactivée) : si, à la fermeture, la valeur est de nouveau
  exactement celle d'avant le retour en arrière (l'IDE a réécrit sa mémoire ; vu dans Delphi 12 après un OK dans la
  boîte de dialogue des options), dpcc réécrit le retour en arrière ; dans le journal « IDE-Kontext beim Beenden:
  Rückweg erneut geschrieben … ». Si une autre valeur s'y trouve, elle reste.
- Il en va de même lorsqu'on choisit dpcc ou un autre fournisseur dans la boîte de dialogue Code Insight de l'IDE et
  qu'on valide avec OK : l'IDE réécrit ensuite ses options d'éditeur depuis la mémoire et peut écraser des valeurs de
  dpcc. dpcc vérifie donc encore une fois après la fermeture de la boîte de dialogue des options (dès qu'aucune fenêtre
  modale n'est plus ouverte, pendant 10 minutes au plus) et réécrit les valeurs écrasées, comme après OK sur la page
  dpcc. La réparation à la fermeture de Delphi demeure.
- Si le passage à dpcc n'aboutit malgré tout pas (l'IDE a réécrit son choix), dpcc est désactivé au prochain démarrage
  et la fenêtre Messages le signale. Choisir alors de nouveau le mode Plugin ou choisir dpcc dans les options de
  l'IDE.
- Chaque décision figure sur une ligne du journal, par exemple « IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal →
  Umleitung von DelphiLSP auf dpcc.LspServer.exe (eigene Fenster und eingebauter Server von dpcc aus); Betriebsart
  Server; … » (dans le mode Off « … → dpcc aus; Betriebsart Aus; … » ; auparavant, « dpcc aus » figurait aussi pour
  Server) ou « IDE-Kontext (Hauptschalter an): … → dpcc an; Betriebsart Plugin (geändert); Anbieter → dpcc.CodeInsight
  (wirkt nach dem Neustart); gesetzt: … » (les lignes du journal sont toujours en allemand). Le motif
  entre parenthèses s'appelle toujours « Hauptschalter an » (Plugin), « Hauptschalter aus » (Off)
  ou « Betriebsart Server ». Un changement sur la page figure en plus sous la forme « IDE-Kontext: Betriebsart mit OK
  umgestellt: Aus → Server » (dans Delphi 12 « IDE-Kontext: Betriebsart mit OK gewählt: Aus → Server (Delphi 12: gilt
  nach dem Neustart; die Sitzung arbeitet weiter in der Betriebsart Aus) »), un choix dans la boîte de dialogue Code
  Insight sous la forme « IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt » ou « … anderer Anbieter … ».
- Dans Delphi 12, mode Plugin, les lignes sont « IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc an
  (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin; … » et « Code Insight für Delphi-Dateien: gewählt
  „Borland.CodeInsight.LSP.Pascal“, dpcc an Index n von m (Delphi 12, Betriebsart Plugin: so vorgesehen, dpcc
  arbeitet daneben) ». Un choix dans la boîte de dialogue Code Insight y figure sous la forme « IDE-Kontext: dpcc im
  Code-Insight-Dialog der IDE gewählt (Delphi 12: Betriebsart Plugin, der Anbieter bleibt DelphiLSP; wirkt nach dem
  Neustart von Delphi 12) » ou « IDE-Kontext: Delphi 12, Betriebsart Plugin bleibt (DelphiLSP ist dort der
  Anbieter) ».

### Les deux emplacements dans la boîte de dialogue des options

Sous Tools › Options, dpcc se bascule à deux emplacements : dans le champ « Code Insight Manager » (gestionnaire Code
Insight) de l'IDE (Editor › Language, langage Delphi, onglet Code Insight) et avec le mode de fonctionnement sur la page
dpcc (Third Party › dpcc). Tant que la boîte de dialogue est ouverte, les deux se synchronisent ; c'est la dernière
modification faite qui s'applique :

| Modification | L'autre emplacement affiche (Delphi 13) | Delphi 12 |
|---|---|---|
| Page dpcc : Plugin | Champ : dpcc | Le champ reste tel quel : dpcc ne règle pas le champ de l'IDE dans Delphi 12 (le choix s'applique avec OK via le registre, après le redémarrage) |
| Page dpcc : Server | Champ : Delphi (Language Server Protocol) | Le champ reste tel quel |
| Page dpcc : Off | Champ : si dpcc était choisi, le fournisseur d'avant dpcc (mémorisé, sinon Delphi (Language Server Protocol)) ; sinon il reste | Le champ reste tel quel |
| Champ : dpcc | Page dpcc : Plugin | Page dpcc : Plugin ; après la boîte de dialogue, dpcc remet le fournisseur sur DelphiLSP (effet après le redémarrage) |
| Champ : Delphi (Language Server Protocol), alors que Server est choisi sur la page | Page dpcc : Server reste | de même |
| Champ : Delphi (Language Server Protocol), alors que Plugin est choisi sur la page | Page dpcc : Off | Page dpcc : Plugin reste |
| Champ : un autre fournisseur (y compris DelphiLSP depuis Off) | Page dpcc : Off | de même |

- Dans Delphi 13, le champ suit dès que le langage Delphi est choisi (l'IDE ouvre la page avec la valeur « Default »,
  c'est-à-dire par défaut). Si l'IDE recharge son champ à l'affichage, dpcc le remet aussitôt sur l'état de la
  dernière modification.
- Avec **OK**, l'IDE reprend son champ ; la page dpcc enregistre le même mode. Si l'on rouvre ensuite la boîte de
  dialogue, les deux emplacements affichent l'état choisi. Dans **Delphi 13**, l'IDE bascule ainsi le fournisseur
  immédiatement, sans redémarrage de Delphi ; aucun message « … takes effect after restarting » (prend effet après le
  redémarrage) n'apparaît alors. Selon le sens (mesuré le 30.11.2026 dans Delphi 13) :
  - **Vers Plugin** : la liste, l'aide aux paramètres et l'infobulle de dpcc fonctionnent immédiatement, et le serveur
    intégré démarre (journal « Eingebauter Server: gestartet »). L'IDE laisse tourner un `DelphiLSP.exe` déjà lancé
    ou le relance pour le projet ouvert ; dpcc ne l'utilise pas, et il se termine à la fermeture du groupe de projets
    ou de Delphi.
  - **Vers Server** : dpcc arrête le serveur intégré (journal « Eingebauter Server: gestoppt (Betriebsart Server, nie
    gleichzeitig mit dpcc.LspServer.exe) »). Si l'IDE relance alors son serveur, c'est directement
    `dpcc.LspServer.exe` (la redirection connaît le mode de la page ouverte avant qu'il ne soit enregistré). Si un
    `DelphiLSP.exe` d'origine tournait déjà (par exemple après un passage à Plugin ou Off dans la même session), l'IDE
    le garde jusqu'à la prochaine ouverture d'un groupe de projets ; le message de l'onglet **dpcc** le signale :
    « Mode Server: the next time the IDE starts its Code Insight server (next time a project group is opened),
    dpcc.LspServer.exe starts instead of DelphiLSP.exe; a DelphiLSP that is already running stays until then. »
    (mode Server : au prochain lancement du serveur Code Insight de l'IDE, c'est-à-dire à la prochaine ouverture d'un
    groupe de projets, dpcc.LspServer.exe démarre à la place de DelphiLSP.exe ; un DelphiLSP déjà lancé reste
    jusque-là). L'IDE ne lit toujours les six [options pour le serveur](#options-dans-le-mode-server) qu'au
    prochain démarrage de Delphi ; si dpcc a dû les activer, le message les nomme.
  - **Vers Off** : la liste, l'aide aux paramètres et l'infobulle de dpcc sont désactivées immédiatement ; l'IDE
    travaille avec le `DelphiLSP.exe` d'origine, tandis qu'un `dpcc.LspServer.exe` déjà lancé reste jusqu'à la
    prochaine ouverture d'un groupe de projets.
  - Les deux serveurs de dpcc ne tournent jamais en même temps (voir [Serveur LSP](lsp-server.md#exclusion-mutuelle)).
- **Delphi 12** reprend certes le champ avec OK (il affiche ensuite le nouveau fournisseur ; lors du passage à Server,
  il lançait parfois déjà `dpcc.LspServer.exe`), mais ne bascule pas complètement : après Off → Plugin avec OK, il
  affichait encore sa propre liste via DelphiLSP (fenêtre `KibitzWindow`), et la liste de dpcc seulement après le
  redémarrage (mesuré le 30.11.2026, lorsque dpcc devenait encore gestionnaire dans Delphi 12). Depuis cette version,
  le fournisseur reste donc DelphiLSP dans tous les modes sous Delphi 12 (voir
  [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12)) ; un changement de mode n'y nécessite aucun changement du
  champ. Si l'on choisit soi-même un autre gestionnaire dans le champ et OK, Delphi 12 ne bascule qu'à moitié pour
  cette session (dans le journal, le cas échéant, « Abgleich Code-Insight-Manager: Delphi 12 übernimmt das Feld
  „…“ mit OK, stellt aber erst nach dem Neustart vollständig um ») ; dpcc remet dpcc sur DelphiLSP (après le
  redémarrage). Comme un changement de mode ne prend effet dans Delphi 12 qu'après le redémarrage, dpcc n'y règle plus
  du tout le champ dans la boîte de dialogue ouverte (voir plus bas) ; il reste le sens champ → page. Le serveur
  intégré ne s'arrête ni ne démarre non plus lors d'un changement : la session reste jusqu'au redémarrage dans le mode
  du démarrage (voir [Basculer](#basculer)).
- Si le champ n'a pas pu suivre, un passage depuis ou vers Plugin ne prend effet dans Delphi 13 qu'après le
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

### Réglages dans le mode Plugin

Emplacement, sauf indication contraire : les emplacements du mode Plugin sous `HKCU\<base>\Code Insight` (voir
[Emplacements des clés selon la version](#emplacements-des-clés-selon-la-version)). Sous Delphi 12, c'est le jeu de
DelphiLSP (`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`), que l'IDE y lit avec DelphiLSP comme gestionnaire ;
sous Delphi 13,
c'est chacun de `Borland.EditOptions.Pascal` et `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` qui existe.

| Option de l'IDE | Valeur de registre | Attendu Delphi 13 | Attendu Delphi 12 | Quand | Raison |
|---|---|---|---|---|---|
| Fournisseur Code Insight pour Delphi | `Insight Manager` (sous `Editor\Source Options\Borland.EditOptions.Pascal`) | `dpcc.CodeInsight` | – (reste `Borland.CodeInsight.LSP.Pascal` ; si `dpcc.CodeInsight` y figure, ou avec Plugin et OK aussi un autre, dpcc le remet sur DelphiLSP sans marqueur) | toujours | Delphi 13 : dpcc sert lui-même les fichiers Delphi. Delphi 12 : voir [Mode Plugin dans Delphi 12](#mode-plugin-dans-delphi-12). |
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
foi. Chaque valeur que dpcc écrit reçoit un marqueur avec la valeur antérieure ; Off la remet en arrière, Server aussi,
sauf s'il règle lui-même l'option (Server active Symbol Insight, Help Insight et l'évaluation d'expressions ; voir
[Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)). L'IDE ne lit les valeurs qu'au prochain
démarrage de Delphi. dpcc ne touche à `Error Insight` et `ErrorInsightLevel` dans aucune version.

Help Insight à l'exécution : indépendamment de la valeur de registre, dpcc masque la fenêtre Help Insight de l'IDE dès
qu'elle devient visible, tant que le mode Plugin s'applique et que soit « Own tooltip … » est activé (alors toujours), soit la
liste de complétion de dpcc est ouverte (alors aussi avec l'infobulle propre désactivée, pour que la fenêtre ne
recouvre pas la liste). Cela prend effet immédiatement, sans redémarrer Delphi ; dans les modes Off et Server,
dpcc ne masque pas la fenêtre (dans le mode Server, il active Help Insight, voir
[Options dans le mode Server](#options-dans-le-mode-server)). Le premier masquage de chaque session figure dans le journal (« Help Insight der IDE: Fenster
THelpInsightWindow verborgen … »), avec « Log the flow (log file) » chaque masquage avec sa raison. Au démarrage, le
journal contient aussi une ligne « Help Insight in der Registry (…) » avec la valeur lue à l'emplacement de
DelphiLSP, dans `Borland.EditOptions.Pascal` et dans `Borland.EditOptions.HTML` (les lignes du journal sont toujours
en allemand).

### Code Insight de l'IDE

S'applique dans le mode Plugin, lorsque dpcc est choisi comme fournisseur sous **Tools › Options › Editor ›
Language › Code Insight**. Ce que dpcc fait lui-même se règle sur la page dpcc ; dpcc masque ces champs dans la boîte
de dialogue de l'IDE. Ce que l'IDE fait seule y reste. Les modes Off et Server ne changent pas : DelphiLSP y est
choisi, et la boîte de dialogue affiche ses champs. En mode Server, son « Show reserved words » s'applique en plus de
« Show reserved words in the list » (voir [Completion](#completion)).

Dans Delphi 12, le tableau ne s'applique que tant que dpcc est encore inscrit comme fournisseur (ancien état jusqu'au
redémarrage). Dans le mode Plugin, c'est DelphiLSP qui y est choisi, la boîte de dialogue affiche ses champs et dpcc
ne masque rien. « Auto invoke » et « Code parameters » sont alors désactivés (voir
[Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin)) ; si on les y active, dpcc les désactive de nouveau à
la synchronisation suivante. Ce que règlent l'option « Open automatically after the dot » et l'aide aux paramètres
de dpcc se règle sur la page dpcc.

| Champ de la boîte de dialogue de l'IDE | Valeur de registre | Réglé par | Dans la boîte de dialogue |
|---|---|---|---|
| Code completion | `Auto Code Completions` | reste à l'IDE ; dpcc l'active dans le mode Plugin. « Open automatically after the dot » désactive la liste après « . ». | visible (aucune requête dans l'Open Tools API) |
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
| Code template completion | `Code Templates` | reste à l'IDE ; dpcc ne le modifie pas. Dans le mode Plugin, dpcc affiche en plus les modèles dans sa propre liste (« Show the IDE's code templates in the list »). | visible (aucune requête) |
| Auto complete (modèles) | `Auto Complete Templates` | reste à l'IDE ; dpcc ne le modifie pas. Dans le mode Plugin, dpcc affiche en plus les modèles dans sa propre liste (« Show the IDE's code templates in the list »). | visible (aucune requête) |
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
`{TODO …}`. Les valeurs que dpcc règle en fonctionnement Plugin (dans Delphi 12 appel automatique, paramètres de
code, infobulles), l'IDE les lit au démarrage, comme sous Delphi 13 ; ce que dpcc écrit lors d'un changement
s'applique après le
prochain démarrage de Delphi.

### Options dans le mode Server

Emplacement : `HKCU\<base>\Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (l'emplacement de
DelphiLSP, identique sous Delphi 12 et 13). Valeurs sous forme de chaînes `True`/`False`, comme l'IDE les écrit.

| Option de l'IDE | Valeur de registre | Attendu | Raison |
|---|---|---|---|
| Code completion (complétion de code) | `Auto Code Completions` | `True` | Désactivé : aucune liste ne s'ouvre après « . ». |
| Auto invoke (appel automatique) | `Auto Invoke` | `True` | Désactivé : l'IDE n'appelle pas d'elle-même la complétion après « . ». |
| Code parameters: Auto invoke (paramètres : appel automatique) | `Auto Code Parameters` | `True` | Désactivé : l'aide aux paramètres ne s'ouvre pas d'elle-même sur « ( » et « , ». |
| Tooltip symbol insight (infobulle Symbol Insight) | `Declaration Information` | `True` | Désactivé : au survol d'un identificateur, l'IDE n'interroge pas `dpcc.LspServer.exe`. |
| Tooltip help insight (infobulle Help Insight) | `Help Insight` | `True` | Désactivé : au survol, l'IDE n'affiche pas Help Insight à partir des réponses de `dpcc.LspServer.exe` ; sa commande Help Insight (Ctrl+Maj+H) est désactivée. |
| Tooltip expression evaluation (évaluation d'expressions dans l'infobulle) | `ToolTip Watches` | `True` | Désactivé : pendant le débogage, l'IDE n'affiche aucune valeur dans l'infobulle. |

- Le mode Server ne règle aucune autre option. `Error Insight` et `ErrorInsightLevel` restent intacts.
- Help Insight et l'évaluation d'expressions en font partie depuis cette version : dans le mode Plugin, dpcc les
  désactive (avec l'infobulle propre, voir [Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin)), dans le
  mode Server il les active, et Off rétablit la valeur d'avant dpcc. Auparavant, les deux pouvaient rester désactivées
  après un passage de Plugin à Server ; l'IDE n'affichait alors aucune infobulle dans le mode Server (voir « Valeurs
  héritées » sous [Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)).
- Marqueurs et retour en arrière comme dans le mode Plugin (voir
  [Marqueurs et retour en arrière](#marqueurs-et-retour-en-arrière)). Le marqueur garde la valeur d'avant la première
  modification par dpcc, même si dpcc avait réglé l'option auparavant dans le mode Plugin. Off rétablit cette valeur.
- Si une valeur ou la clé manque, la valeur par défaut de l'IDE (activé) s'applique ; dpcc n'écrit alors rien et ne
  crée rien.
- Si l'on désactive l'une des six options dans la boîte de dialogue Code Insight de l'IDE alors que le mode Server
  s'applique, la même règle vaut que pour les réglages du mode Plugin : dpcc la réactive lors de la synchronisation
  suivante (contre-vérification après OK sur la page dpcc, fermeture ou prochain démarrage de Delphi). S'il n'y avait
  pas encore de marqueur, dpcc note la valeur désactivée comme valeur antérieure ; Off la rétablit ensuite.
- Quand cela prend effet : dpcc écrit les valeurs dans le registre, vérifie de nouveau après la boîte de dialogue et
  les écrit encore une fois à la fermeture de Delphi, au cas où l'IDE les aurait écrasées depuis sa mémoire (comme
  dans le mode Plugin). L'IDE ne les lit qu'au prochain démarrage de Delphi ; dpcc n'utilise aucun moyen de les
  changer dans l'IDE en cours d'exécution. Si dpcc a activé des options, la fenêtre Messages le signale une fois
  (« Für den Server hat dpcc in den Code-Insight-Optionen der IDE eingeschaltet: … » dans une IDE allemande,
  « For the server, dpcc turned on in the IDE's Code Insight options: … » sinon).

### Vérification dans les modes Off et Server

dpcc vérifie au démarrage. Dans le mode Off, il ne modifie rien ; dans le mode Server, il vérifie les six
[options pour le serveur](#options-dans-le-mode-server) qu'il règle lui-même, ainsi que `Error Insight`. Le résultat
figure dans le journal et dans la section [IDE](#ide) de la page.

Mode Off (avec DelphiLSP, vérification seule) :

| Option de l'IDE | Valeur de registre | Attendu | Raison |
|---|---|---|---|
| Code completion | `Auto Code Completions` | `True` | Désactivé : aucune liste ne s'ouvre après « . » (voir [Dépannage](troubleshooting.md#aucune-liste-ne-souvre-après-le-point)). |
| Auto invoke | `Auto Invoke` | `True` | Désactivé : l'IDE n'appelle pas d'elle-même la complétion après « . » (voir [Dépannage](troubleshooting.md#aucune-liste-ne-souvre-après-le-point)). |
| Code parameters: Auto invoke | `Auto Code Parameters` | `True` | Désactivé : pas d'aide aux paramètres d'elle-même. |
| Error Insight | `Error Insight` | `True` (manquant = activé) | Désactivé : les marques d'erreur de DelphiLSP manquent dans l'éditeur. Dans le mode Server, elles restent vides de toute façon. |

#### Emplacements des clés selon la version

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Modes Off et Server (DelphiLSP) | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |
| Mode Plugin | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (le même jeu que Off et Server) | chacun de `Code Insight\Borland.EditOptions.Pascal` et `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` qui existe |

Delphi 12 : DelphiLSP y reste le gestionnaire même dans le mode Plugin et lit son propre jeu (auparavant, dpcc
indiquait comme gestionnaire ce même jeu, voir [Code Insight de l'IDE](#code-insight-de-lide)). Dans le mode Plugin,
dpcc règle et vérifie exactement
ce jeu ; sous Delphi 12, il ne touche plus à `Borland.EditOptions.Pascal`. Les marqueurs des versions antérieures pour
`Borland.EditOptions.Pascal` sont nettoyés lors de la synchronisation suivante (« aufgeräumt (alter Ort) ») : si la
valeur est encore telle que dpcc l'a écrite, la valeur antérieure revient, ou elle est supprimée s'il n'y en avait
pas ; sinon elle reste, et seul le marqueur disparaît. Delphi 13 : dpcc règle et vérifie chacun des deux emplacements
qui existe et n'en crée aucun qui manque ; s'ils manquent tous les deux, il prend l'emplacement de DelphiLSP. En plus,
dpcc masque la fenêtre Help Insight à l'exécution (voir [Réglages dans le mode Plugin](#réglages-dans-le-mode-plugin)).

Comme Plugin et Server règlent le même jeu sous Delphi 12, voici ce qui s'applique lors d'un changement (exemple :
utilisateur avec complétion de code et paramètres de code désactivés, appel automatique et infobulles activés,
« Own tooltip » et « Show values while debugging » activés) :

| Changement | Complétion de code | Appel automatique | Paramètres de code | Symbol Insight | Help Insight, évaluation d'expressions | Marqueurs ensuite (valeur de l'utilisateur) |
|---|---|---|---|---|---|---|
| Off → Plugin | reste `False` (Plugin n'y touche pas) | `False` | reste `False` | `False` | `False` | appel automatique, Symbol Insight, Help Insight, évaluation d'expressions |
| Plugin → Server | `True` | `True` | `True` | `True` | `True` | complétion de code, appel automatique, paramètres de code, Symbol Insight, Help Insight, évaluation d'expressions |
| Server → Plugin | revient à `False` | `False` | `False` | `False` | `False` | appel automatique, paramètres de code, Symbol Insight, Help Insight, évaluation d'expressions |
| Plugin → Off, Server → Off | `False` | revient à `True` | `False` | revient à `True` | reviennent à `True` | aucun |
| Off → Server | `True` | reste `True` | `True` | reste `True` | restent `True` | complétion de code, paramètres de code |

Un marqueur garde alors la valeur de l'utilisateur, même si la valeur est entre-temps de nouveau la même. Seul Plugin
règle en plus `Auto Invoke Delay` (-1) et `AutoInvokeCompletionOnParameterInsight` (`False`) ; il ne règle pas le
fournisseur dans Delphi 12. Un démarrage de Delphi dans le même mode ne change rien.
Si la clé vérifiée manque entièrement, le
résultat indique « key missing (IDE default) » (clé manquante, valeur par défaut de l'IDE) ; ce n'est pas une erreur.
La ligne du journal ressemble à « IDE-Einstellungen: 1 Abweichung: Auto Code Completions; Anbieter
„Borland.CodeInsight.LSP.Pascal“, geprüft … ».

### Marqueurs et retour en arrière

- dpcc note chaque modification sous `HKCU\Software\dpcc\IdePlugin`, séparément par version :
  `IdeSet <version> <clé>\<valeur>` avec la valeur écrite et la valeur antérieure (ou le fait qu'il n'y en avait pas).
- Avec un profil de registre propre (`bds -r <profil>`), les marqueurs s'appellent `IdeSet <profil> <version> …`, le
  mode de fonctionnement `OperatingMode <profil> <version>` et les marqueurs de la reprise unique `IdeAdopted <profil>
  <version> IdeFeatures` et `IdeAdopted <profil> <version> TooltipMarkers`. Une IDE avec un profil propre ne lit donc ni ne modifie les valeurs du profil standard
  (`BDS`). Dans le profil standard, les noms restent les mêmes qu'avant ; les marqueurs existants restent valables.
  Les anciens marqueurs (voir plus bas) ne valent que dans le profil standard.
- Seul ce qui est encore tel que dpcc l'a écrit est annulé. Si l'utilisateur ou l'IDE a modifié la valeur entre-temps,
  elle reste ; seul le marqueur disparaît. Si la valeur n'existait pas auparavant, dpcc la supprime de nouveau.
- Un marqueur garde toujours la valeur d'avant la première modification par dpcc, y compris lors d'un passage entre
  Plugin et Server. Si le nouveau mode a lui aussi besoin de la valeur, le marqueur reste ; s'il la règle autrement,
  dpcc inscrit la nouvelle valeur dans le marqueur et garde la valeur antérieure. Les marqueurs des versions
  précédentes restent valables sans changement.
- Les anciens marqueurs (`IdeHelpInsightDisabled …`, `IdeTooltipWatchesDisabled …`) restent valables : lors de la
  synchronisation suivante, dpcc les annule ou les remplace par les nouveaux.
- Valeurs héritées pour Help Insight et l'évaluation d'expressions (une fois par version et par profil) : les
  versions antérieures pouvaient laisser `Help Insight` ou `ToolTip Watches` à `False` sans marqueur. dpcc avait réglé
  la valeur dans le mode Plugin ; après un passage à Server, le marqueur était supprimé, et l'IDE réécrivait `False`
  depuis sa mémoire.
  - Si, lors de la première synchronisation avec cette version, dpcc trouve dans le mode Plugin ou Server l'une des
    deux valeurs à `False` sans marqueur, la valeur par défaut de l'IDE (`True`) compte comme valeur antérieure. Il
    écrit le marqueur « `False`, avant `True` » et travaille avec comme d'habitude : Plugin laisse la valeur, Server la
    règle sur `True`, Off rétablit `True`.
  - Dans le mode Off, rien ne se passe ; la reprise attend que Plugin ou Server soit choisi.
  - Le marqueur `IdeAdopted <version> TooltipMarkers` (DWORD 1) consigne que c'est fait. Ensuite, une valeur sans
    marqueur compte de nouveau comme celle de l'utilisateur.
  - Au premier démarrage sans mode enregistré, dpcc pose ce marqueur tout de suite : aucune version antérieure n'y a
    rien réglé, et un `False` est la valeur de l'utilisateur.
  - Dans le journal : « … Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches »
    et « IDE-Kontext: Altbestand überführt (einmalig) … ».
  - Qui avait désactivé lui-même l'une des deux options avant dpcc la désactive de nouveau dans la boîte de dialogue
    Code Insight de l'IDE après le passage à Off.
- dpcc ne modifie jamais Error Insight ni la mise en évidence de structure.
- dpcc ne règle pas non plus `ErrorInsightLevel`, pas même dans le mode Server.
- Avant la désinstallation : mode Off, OK, redémarrer Delphi. Sinon `dpcc.CodeInsight` reste le fournisseur choisi
  dans Delphi 13, et les réglages de dpcc restent en place dans les deux versions (dans Delphi 12 par exemple
  « Auto invoke » et « Code parameters » désactivés).
- En outre, dpcc enregistre son propre gestionnaire Code Insight et la liaison de touches « dpcc Code Completion »
  pour Ctrl+Espace et Ctrl+Maj+Espace (le gestionnaire aussi dans Delphi 12, où il n'est toutefois pas choisi). Il
  supprime les deux au déchargement.
