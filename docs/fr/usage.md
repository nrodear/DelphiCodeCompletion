[Deutsch](../de/usage.md) | [English](../en/usage.md) | Français

# Utilisation

[Vue d'ensemble](index.md) › Utilisation

## Touches dans l'éditeur

| Touche | Effet |
|---|---|
| Ctrl+Espace | ouvrir la complétion de dpcc |
| Ctrl+Maj+Espace | ouvrir l'aide aux paramètres de dpcc |
| Alt+Entrée | compléter l'instruction (voir [plus bas](#compléter-linstruction)) |

dpcc attribue ces touches au moyen de sa propre liaison de touches (« dpcc Code Completion »). Il ne prend les deux
premières que s'il traite le fichier : extension `.pas`, `.dpr`, `.dpk` ou `.inc`, mode Plugin ou Server et fonction
non désactivée par le fusible de sécurité (voir [Dépannage](troubleshooting.md)). Sinon, les touches vont à l'IDE.
De même, un second Ctrl+Espace va à l'IDE si la liste de dpcc est restée vide au même endroit, ainsi que tout
Ctrl+Espace tant que la liste de l'IDE est déjà ouverte (voir [plus bas](#liste-de-lide-quand-dpcc-ne-trouve-rien)).
Alt+Entrée vaut dans les modes Plugin et Server, pour les mêmes fichiers ; en Off ou commande désactivée, la touche
reste à l'IDE. Dans l'affectation de touches par défaut de Delphi, Alt+Entrée est libre.

dpcc n'occupe pas d'autres touches de façon permanente. Il ne prend les flèches, Entrée, Tab et Échap que tant
qu'une de ses fenêtres est ouverte et a besoin de la touche.

## Interaction avec DelphiLSP

Delphi 12 et 13 ne transmettent les déclencheurs automatiques (saisie de « . », « ( », « , ») qu'au fournisseur Code
Insight choisi pour Delphi dans les options de l'IDE. La valeur par défaut de l'IDE est DelphiLSP. dpcc fonctionne
dans l'un de trois modes de fonctionnement, choisi pour chaque version de
Delphi sous **Tools › Options › Third Party › Code Completion - dpcc** (détails sous [Réglages](settings.md#mode-de-fonctionnement) et
[Ce que dpcc modifie dans l'IDE](settings.md#ce-que-dpcc-modifie-dans-lide)) :

- **Plugin** (par défaut seulement si `dpcc.LspServer.exe` manque) : la liste après « . », l'aide aux paramètres
  sur « ( » et « , », Ctrl+Espace, Ctrl+Maj+Espace et l'infobulle viennent de dpcc. dpcc règle lui-même les options
  de l'IDE dont il a besoin ; « Open automatically after the dot » désactive la liste après « . ». Le serveur de
  langage de dpcc tourne dans l'IDE.
  - Delphi 13 : dpcc est le fournisseur. Ce que dpcc règle figure sur la page dpcc et est masqué dans la boîte de
    dialogue Code Insight de l'IDE (voir [Code Insight de l'IDE](settings.md#code-insight-de-lide)).
  - Delphi 12 : DelphiLSP reste le fournisseur et fournit Error Insight et Ctrl+clic. dpcc travaille à côté et
    reconnaît lui-même « . », « ( » et « , » dans le code (pas dans un commentaire ni dans une chaîne), ainsi que
    « < » et « " » en XMLDoc (voir [Commentaires XMLDoc](#commentaires-xmldoc)). Les autres déclencheurs de l'IDE
    (« [ », « ; » après un constructeur accepté, « ' » dans `FieldByName(`) n'y existent pas ;
    Ctrl+Espace fonctionne toujours. Voir
    [Plugin et Server dans Delphi 12](settings.md#plugin-et-server-dans-delphi-12).
- **Server** (par défaut après l'installation) : les mêmes fenêtres et les mêmes règles que Plugin, dans Delphi 12
  et 13. Mais le serveur de langage tourne comme processus séparé, `dpcc.LspServer.exe`, que dpcc lance lui-même :
  l'index se trouve hors de l'IDE, et un plantage du serveur n'entraîne pas l'IDE (voir
  [Serveur LSP](lsp-server.md#mode-server)). Si l'EXE manque, c'est le serveur de langage intégré qui travaille. Ce
  que cette documentation décrit pour le mode Plugin vaut de la même façon en Server, sauf indication contraire.
- **Off** : DelphiLSP est le fournisseur, dpcc n'affiche aucune fenêtre et ne lance aucun serveur de langage.
- Dans Delphi 13, un passage entre Off et Plugin ou Server bascule le fournisseur. La page dpcc et le champ « Code
  Insight Manager » (gestionnaire Code Insight) de l'IDE (Editor › Language › Code Insight) se synchronisent dans la
  boîte de dialogue ouverte. Si le champ a suivi, l'IDE bascule le fournisseur avec OK immédiatement, sans
  redémarrage. Sinon (la page Code Insight n'a pas été affichée avec le langage Delphi dans la même boîte de
  dialogue), le changement prend effet après le redémarrage de Delphi ; d'ici là, ce qui suit vaut pour l'ancien
  fournisseur. Delphi 13 passe de Plugin à Server et inversement avec OK, immédiatement ; ce passage ne change rien
  aux options de l'IDE. Voir [Les deux emplacements dans la boîte de dialogue des
  options](settings.md#les-deux-emplacements-dans-la-boîte-de-dialogue-des-options).
- Dans Delphi 12, le fournisseur reste DelphiLSP dans chaque mode ; le champ « Code Insight Manager » y affiche
  toujours « Delphi (Language Server Protocol) », même en Plugin et en Server. Tout changement de mode n'y prend
  effet qu'après le redémarrage de Delphi 12 : OK enregistre seulement le choix, et d'ici là la session continue de
  travailler entièrement dans le mode avec lequel elle a commencé. L'onglet **dpcc** de la fenêtre Messages le
  signale (« Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in mode Plugin. » (le
  mode Server s'applique après le redémarrage de Delphi 12 ; d'ici là, dpcc continue de travailler dans le mode
  Plugin)). Voir [Basculer](settings.md#basculer).
- Qui répond en ce moment (le serveur de langage intégré, `dpcc.LspServer.exe` ou DelphiLSP), une phrase mesurée le
  dit sur la page dpcc et dans l'onglet **dpcc** (voir [Réglages](settings.md#mode-de-fonctionnement)).
- La liste qui s'ouvre d'elle-même pendant la saisie d'un nom (seulement si activée, voir
  [Ouverture pendant la saisie](#ouverture-pendant-la-saisie)) vient de dpcc : pour cela, dpcc observe lui-même
  l'éditeur.

Au démarrage, dpcc écrit dans le journal quel fournisseur est choisi (ligne « Code Insight für Delphi-Dateien:
gewählt … », c'est-à-dire Code Insight pour les fichiers Delphi : choisi … ; dans Delphi 12, modes Plugin et
Server, avec l'ajout « so vorgesehen, dpcc arbeitet daneben », c'est-à-dire prévu ainsi, dpcc travaille à côté).

### Liste de l'IDE quand dpcc ne trouve rien

Si la liste reste vide après Ctrl+Espace, son pied affiche « Press Ctrl+Space again for the IDE list » (Ctrl+Espace
à nouveau pour la liste de l'IDE). Un second Ctrl+Espace au même endroit ouvre alors la liste de l'IDE (DelphiLSP)
au lieu de celle de dpcc. Vide signifie ici : rien trouvé, pas de contexte adapté, une erreur ou le délai d'attente
du serveur.

- Cela ne vaut que si le curseur est toujours au même endroit (fichier, ligne, colonne) et que rien n'a été saisi
  entre-temps. Échap entre-temps n'y change rien ; changer d'onglet, si.
- Tant que la réponse de dpcc se fait attendre, un autre Ctrl+Espace interroge de nouveau dpcc.
- Ensuite, tout recommence : le Ctrl+Espace suivant interroge de nouveau dpcc.
- dpcc ne passe jamais de lui-même à la liste de l'IDE.
- Si la liste de l'IDE est déjà ouverte (par exemple après « . » de DelphiLSP), Ctrl+Espace lui appartient. dpcc
  n'ouvre alors pas de seconde liste à côté.

La liste de l'IDE vient du fournisseur Code Insight choisi pour Delphi dans les options de l'IDE (par défaut
DelphiLSP). Si dpcc lui-même y est choisi (Delphi 13, modes Plugin et Server), il n'y a pas de liste de l'IDE : l'IDE
rappelle dpcc même pour un Ctrl+Espace que dpcc lui transmet, jamais DelphiLSP. Le message du pied n'apparaît alors
pas, et un second Ctrl+Espace interroge de nouveau dpcc. Dans Delphi 12, DelphiLSP reste choisi même dans les modes
Plugin et Server ; le second Ctrl+Espace y ouvre la liste de DelphiLSP.

### Quand dpcc est choisi comme fournisseur

Si dpcc est choisi comme fournisseur Code Insight pour Delphi dans les options de l'IDE, l'IDE n'interroge que dpcc
pour Ctrl+clic et « Find Declaration » (rechercher la déclaration, Alt+↑). C'est le cas dans les modes Plugin et
Server sous Delphi 13. Avec DelphiLSP (par défaut ; dans Delphi 12 aussi dans les modes Plugin et Server), l'IDE
saute comme d'habitude via DelphiLSP. dpcc n'y participe pas ; dans Delphi 12, il donne seulement un coup de pouce
quand l'IDE ne saute pas (voir [Coup de pouce dans Delphi 12](#coup-de-pouce-dans-delphi-12)).

- Depuis une utilisation, dpcc saute à la déclaration (pour les méthodes, celle de la classe ou de la section
  interface). Si la position est déjà sur la déclaration elle-même, il va à l'implémentation, et de là en retour.
  Pour les surcharges, c'est la variante avec les mêmes types de paramètres qui compte.
- Déclarations sans corps (méthodes abstraites, méthodes d'une interface, `external`) : Ctrl+clic reste sur place,
  aussi pour les surcharges ; il ne saute pas vers une autre variante.
- Les routines de la bibliothèque (RTL, VCL, dossiers source supplémentaires) forment des paires comme les vôtres : de
  l'appel à la déclaration dans la section interface, de là au corps dans la section implementation et retour, pour
  les surcharges et les méthodes comme `TStringList.Add` la variante qui correspond. Sans corps (`abstract`,
  interface), il reste sur place ; les unités sans source n'ont pas de cible. « Aller à l'implémentation »
  (textDocument/definition) mène d'un appel directement au corps, au début de sa ligne comme DelphiLSP.
- `inherited;` sans nom saute, comme `inherited Nom`, vers la méthode de même nom de l'ancêtre.
- Cibles : à travers les unités, noms d'unités dans `uses` (début du fichier), noms de fichiers dans `{$I …}` ou
  `{$INCLUDE …}` (début du fichier inclus ; `{$R …}` ne saute pas), variables locales et paramètres,
  types, champs après des expressions comme `Liste[i].X`, déclarations dans des fichiers inclus et dans des branches
  inactives (`{$IFDEF …}`), unités de la bibliothèque que dpcc charge exprès (y compris les bibliothèques de types
  Office et WinRT). Pour des unités de même nom, c'est celle du projet qui compte.
- Pas de cible, pas de saut : unités sans source (connues seulement par les packages), unités que dpcc ne trouve pas,
  surcharges ambiguës et `with` avec un type inconnu. L'IDE ne saute alors pas ; dpcc indique la raison dans la
  fenêtre des messages (groupe dpcc, texte en anglais si l'IDE n'est pas en allemand), par exemple « unit X is only
  available as a package (no source) », « unit X not found » ou « "Name" could not be resolved ». Si un nom ou une
  unité ne manque que parce que l'index est encore en construction, le message est à la place « No jump: the index is
  still being built. Please click again in a moment. » (l'index est encore en construction, cliquer à nouveau dans
  un instant) ; dpcc n'attend alors pas et ne saute pas plus tard. Pour les autres raisons, l'ajout « The index is
  still being built. » apparaît pendant la construction de l'index. Le même message ne s'affiche pas plusieurs
  fois de suite. Chaque saut sans cible figure aussi sur une ligne de `dpcc.log`.
- Pour Ctrl+clic, c'est la position sous la souris qui compte, pour « Find Declaration » le curseur.
- L'IDE attend dpcc au plus 250 ms. Si la réponse arrive plus tard, dpcc saute lui-même, à condition que le même
  fichier soit actif, que le curseur soit toujours dans le même identificateur (celui cliqué ou celui où il se
  trouvait au moment du clic) et que la réponse soit arrivée au plus 10 secondes après le clic.
- Si dpcc démarre encore, il mémorise le saut (« dpcc is still starting » dans la fenêtre des messages) et l'effectue
  dès qu'il est prêt, selon les mêmes règles.

La première fois de chaque session, la fenêtre Messages indique que dpcc est choisi et ce qui manque alors : Error
Insight (marques d'erreur dans l'éditeur) et les autres services de DelphiLSP. Si vous en avez besoin, choisissez le
mode Off (ou de nouveau DelphiLSP dans les options de l'IDE) ; dpcc est alors désactivé dans Delphi 13 avec OK
immédiatement si l'IDE reprend le fournisseur depuis son champ « Code Insight Manager », sinon à partir du prochain
démarrage. Dans Delphi 12, le message n'apparaît plus que dans la session où dpcc remet sur DelphiLSP un fournisseur
dpcc inscrit auparavant ; ensuite, Error Insight et Ctrl+clic y viennent de DelphiLSP, même dans les modes Plugin et
Server.

### Coup de pouce dans Delphi 12

Dans Delphi 12, l'IDE n'interroge que DelphiLSP pour Ctrl+clic, même dans les modes Plugin et Server ; si DelphiLSP
ne connaît pas la cible, elle ne saute pas. Avec « Ctrl+click: help out when the IDE does not jump » (Ctrl+clic :
aider quand l'IDE ne saute pas ; page dpcc, section IDE, activé par défaut), dpcc interroge en arrière-plan son
propre serveur de langage lors d'un Ctrl+clic gauche sur un mot et saute lui-même si, 0,3 seconde après le relâchement
du bouton de la souris, l'IDE se trouve toujours dans le même fichier à la position du clic. Si l'IDE a sauté, si la
cible est la position du clic elle-même, ou si vous avez cliqué de nouveau ou saisi du texte entre-temps, dpcc ne fait
rien ; si l'IDE ne saute exceptionnellement qu'après dpcc, c'est son saut qui compte. « Find Declaration » (Alt+↑)
reste chez DelphiLSP. Chaque clic de ce genre figure avec son résultat sur une ligne de `dpcc.log` (« Gehe zu
Definition: Nachhelfen: Sprung von dpcc: … », « … IDE ist selbst gesprungen – nichts getan », « … kein Ziel (…) » ou
« … verworfen: … » ; les lignes du journal ne sont pas traduites).

## La liste

Ctrl+Espace ouvre la liste au niveau du curseur. Le mot situé avant le curseur sert de début du terme recherché.

Structure d'une ligne :

- à gauche, la nature en toutes lettres, atténuée (`procedure`, `function`, `type`, `property` …) ;
- le nom en gras, les caractères saisis soulignés ;
- ensuite la signature ou, atténué, un détail ;
- à droite, atténués, « + » et le nom de l'unité (par exemple « + System.SysUtils ») si l'unité ne figure pas encore
  dans `uses`, et les avertissements sous forme de texte, par exemple « deprecated » pour les déclarations obsolètes
  (`DisposeOf`, `StrLen` de `System.SysUtils`). Pour les surcharges, c'est celle dont la ligne affiche la signature
  qui compte.

Le pied de la liste indique les touches ou une remarque.

### Ouverture pendant la saisie

Le réglage « Open on typing from characters » (ouvrir lors de la saisie à partir de … caractères,
`completion.autoMinChars`, voir [Réglages](settings.md)) vaut par défaut 0 = désactivé : la saisie n'ouvre
alors jamais la liste, comme avant cette fonction. Si vous la voulez, réglez par exemple 5. Lorsqu'on saisit alors un
nom sans point devant, dpcc ouvre la liste de lui-même dès que le mot situé avant le curseur compte ce nombre de
caractères. Avec moins de caractères, dpcc n'interroge pas du tout le
serveur : la liste de tous les noms de la portée compterait souvent plus de mille entrées pour un début court et
demanderait un temps de calcul sensible.

- Ctrl+Espace ouvre la liste immédiatement comme avant, quel que soit le nombre de caractères.
- Tant que la liste est ouverte (y compris ouverte par Ctrl+Espace avec moins de caractères), chaque caractère
  supplémentaire ne fait que filtrer ; la saisie ne relance pas de requête.
- Après « . » le seuil ne s'applique pas : la liste des membres vient avec le point comme avant, tant que « Open
  automatically after the dot » est activé (par défaut). Interrupteur désactivé, seul Ctrl+Espace ouvre la liste
  après « . » ; cela prend effet après OK sans redémarrage. Les autres
  déclencheurs restent eux aussi inchangés (« [ », « ( » après un nom, « ; » et Entrée après un constructeur
  accepté ; dans Delphi 12 sans « [ » ni « ; », voir [Interaction avec DelphiLSP](#interaction-avec-delphilsp)).
- La saisie n'ouvre rien dans les commentaires (y compris `{$…}`), les chaînes, les nombres et au milieu d'un mot.
  Si le serveur ne trouve rien (par exemple dans un commentaire sur plusieurs lignes), la liste reste fermée sans
  message.
- Dans `uses`, après `raise` et entre les crochets d'attribut, le même seuil s'applique ; comme avec Ctrl+Espace,
  le serveur décide quelle liste vient. Il ne propose toujours les unités qui ne figurent pas encore dans `uses`
  (« + Unit ») qu'à partir de 2 caractères.
- Le délai fixe avant ouverture (150 ms) s'applique ici aussi : qui continue de saisir rapidement n'obtient la
  liste que pendant la pause, avec le mot saisi jusque-là.
- Si le mot saisi est déjà le nom de l'entrée choisie (par exemple `begin`), rien n'est sélectionné : Entrée coupe
  la ligne au lieu d'accepter l'entrée. Une touche fléchée sélectionne l'entrée.
- Après Échap, la liste ne se rouvre plus d'elle-même dans le même mot.
- Dans les espaces réservés d'un modèle (voir [Espaces réservés](#espaces-réservés)) et tant que la liste de l'IDE
  est ouverte, la saisie n'ouvre rien. Dans les arguments préremplis, elle ouvre la liste comme ailleurs dans le code
  (voir [Préremplir les arguments](#préremplir-les-arguments)).
- 0 désactive l'ouverture pendant la saisie.

### Touches dans la liste ouverte

| Touche | Effet |
|---|---|
| ↑ / ↓ | déplacer la sélection |
| Page préc. / Page suiv. | se déplacer page par page |
| Début / Fin | première / dernière entrée |
| Entrée ou Tab | accepter l'entrée sélectionnée |
| Échap | fermer la liste |
| continuer à taper | filtrer la liste |
| Retour arrière | assouplir le filtre ; si le mot est plus court qu'au moment de la requête, dpcc interroge à nouveau |
| « ( », « ; », « . » | accepter si l'entrée sélectionnée correspond de façon univoque ; le caractère reste en place (caractères de validation, désactivables) |
| Ctrl+D | épingler l'entrée sélectionnée comme favori ou la détacher |
| Ctrl+→ | filtrer la liste par sorte : méthodes, propriétés, champs/variables/constantes, types, de nouveau tout |
| Ctrl+← ou Ctrl+Maj+→ | filtre par sorte à rebours |
| Espace | uniquement en mode ensemble : cocher ou décocher la valeur |

La liste se ferme aussi lorsque le curseur quitte le mot ou la ligne, que l'éditeur perd le focus, que l'IDE devient
inactive, que l'éditeur défile ou que la vue change.

Après une fermeture avec Échap, un démarrage automatique dans le même mot ne rouvre pas la liste. Ctrl+Espace l'ouvre
et lève ce blocage.

### Afficher plus avec Ctrl+Espace

Un deuxième Ctrl+Espace au même endroit, tant que la liste est ouverte, affiche davantage (liste par niveaux) :

- les membres qui ne sont pas visibles à cet endroit (`private`, `protected` d'une classe étrangère), atténués et
  marqués de leur visibilité, tout à la fin ;
- les identificateurs de toutes les unités de l'index dès le premier caractère saisi, ou sans aucun (sinon à partir de
  deux) ;
- plus d'entrées avant que la liste ne soit raccourcie ;
- là où un type est attendu (après `:=`, comme argument), des chaînes vers le type attendu.

Ce que nomme la liste d'exclusion (`completion.exclude`) reste écarté ici aussi.

**Chaînes vers le type attendu.** Après `edtCity.Text := `, avec une variable locale `Customer: TCustomer` dont
`Address` a un champ `City: string`, la liste propose aussi `Customer.Address.City`, marqué « chain » (en allemand
« Kette ») et avec le type du résultat à côté. Les chaînes forment leur propre groupe après les entrées qui conviennent
directement ; les plus courtes avant les plus longues, les variables locales avant les paramètres avant les champs.

- Une chaîne part d'une variable locale, d'un paramètre ou d'un champ ou d'une propriété de la classe courante, pas de
  `Self`.
- Elle continue par des champs et propriétés lisibles et des fonctions sans paramètres, au plus deux points.
- Pas d'accès indexé, pas d'appels avec paramètres, pas de fonctions à effet de bord (`Free`, `Clear`, `Execute` …) et
  pas deux fois le même type dans une chaîne (`Parent.Parent`).
- Les types de la bibliothèque (RTL, VCL) ne vont qu'à un pas, et seulement depuis les variables locales et les
  paramètres, uniquement par des champs et propriétés, et pas par ceux de `TObject`, `TPersistent` et `TComponent`.
  Les champs d'une fiche (surtout des composants) ne mènent que vers vos propres types.

Le texte saisi filtre sur chaque maillon : `ci` trouve `Customer.Address.City` ; un maillon qui commence par lui passe
avant une correspondance au milieu d'un nom. Entrée insère toute la chaîne et remplace le texte saisi ; une fonction en
fin de chaîne ne reçoit pas de parenthèses. Désactivable avec « Suggest chains for the expected type »
(`completion.chainProposals`, voir [Paramètres](settings.md)).

Le pied de la liste indique le niveau : « Ctrl+Space: show more » ou « All entries · Ctrl+Space: fewer » (l'interface
existe en allemand et en anglais). Un troisième Ctrl+Espace revient à la liste habituelle. La liste ouverte reste
affichée jusqu'à l'arrivée de la réponse. En continuant à taper, le niveau reste ; un autre endroit ou une liste fermée
recommence avec la liste habituelle. Si la liste est restée vide et que la liste de l'IDE est accessible, le deuxième
Ctrl+Espace va à l'IDE comme avant (voir [plus haut](#liste-de-lide-quand-dpcc-ne-trouve-rien)). Désactivable avec
« Pressing Ctrl+Space again shows more » (voir [Réglages](settings.md)).

### Marques de visibilité

Les membres d'une classe ou d'un record affichent leur visibilité par une petite marque juste avant le nom, sur le
modèle de Visual Studio : un cadenas pour `private`, une clé pour `protected` ; pour `strict private` et
`strict protected`, la marque est pleine. `public` et `published` n'ont pas de marque, pour que la liste habituelle
reste calme. La marque prend la couleur de la colonne de sorte et suit donc l'apparence (« Intense » en couleur,
« Subtle » et « Plain » atténués). Dans la liste de toutes les entrées (deuxième Ctrl+Espace), les membres qui ne sont
pas accessibles à cet endroit l'affichent dans la couleur d'avertissement (atténuée en « Plain »), avec à droite le mot
de la visibilité : on voit ainsi pourquoi l'entrée n'est en fait pas accessible. Les lecteurs d'écran annoncent aussi la
visibilité (« visibility protected » ou « private, not accessible here » ; l'interface existe en allemand et en
anglais).

### Filtrage et ordre

Pendant la saisie, dpcc filtre lui-même la liste existante, sans nouvelle requête. Ordre des résultats :

1. nom exact,
2. début ; à début égal d’abord ce qui est valable tel quel (locaux, unités incluses, mots-clés de la position),
   puis les entrées avec « + Unit », et seulement parmi elles la même casse (`pr` place `Pred` avant `printf` d’une
   unité pas encore incluse),
3. débuts de mots (`TSL` trouve `TStringList`),
4. sous-chaîne,
5. sous-séquence.

Là où une déclaration commence (sous un en-tête de routine, après le `;` d'une déclaration, après `implementation`),
aucun identificateur existant n'est valable. Un mot-clé de la position dont le nom commence par la saisie y passe donc
avant tous les autres résultats et est présélectionné : `v` sélectionne `var`, `b` et `be` sélectionnent `begin`. Cela
ne vaut pas directement après `var`, `const` et `type`, où suit un nom.

Dans une instruction, il en va de même pour le mot qui suit à la position : après une expression complète, le mot de
l'en-tête de l'instruction (`for item i` sélectionne `in`, `case Kind o` sélectionne `of`, `if x = 1 t` sélectionne
`then`) et les opérateurs (`an` sélectionne `and`), directement après `then`, `do` et `else` le mot-clé `begin` (`b`).
Il passe alors aussi avant les entrées du type attendu. Au début d'une instruction ordinaire, un champ ou un composant
dont le nom commence par la saisie reste avant `begin`. Un mot-clé qui ne correspond qu'au milieu du mot n'a pas de
priorité. Un mot-clé qui introduit une valeur du type attendu compte parmi les entrées correspondantes : `if n`
sélectionne `not`, pas `Enabled`.

La réponse du serveur, dont les autres éditeurs reprennent l'ordre, suit la même règle dans les instructions. En plus,
les noms de votre propre code (local, paramètre, champ, propre unité) y passent avant les noms d'autres unités au même
début (`Co` place la variable locale `Count` avant `Cos`), et à partir de deux caractères un mot-clé de même casse
passe avant les noms qui ne commencent ainsi qu'en ignorant la casse (`tr` place `try` avant `Trim`).

S'y ajoutent, selon les réglages :

- Les **favoris** passent avant tous les autres s'ils correspondent à la saisie.
- Les **entrées choisies fréquemment et récemment** reçoivent un bonus. Un meilleur résultat reste malgré tout devant.
- **Type attendu** : les entrées qui conviennent sont en haut sous l'en-tête « Matches … » (convient à …), les autres
  en dessous. Il est reconnu
  - dans l'argument d'un appel (type du paramètre), dans une affectation (y compris `Result :=`), après `=` et
    `<>`, au début d'une branche `case` et dans les constantes typées,
  - dans les conditions : après `if`, `while`, `until`, après `not`, `and`, `or` à l'intérieur et dans la condition
    d'une expression `if`, Boolean s'applique ; conviennent les variables, champs, propriétés et fonctions booléens
    ainsi que `True` et `False`. Dans `I := I and |`, `and` calcule sur des entiers, le type de `I` s'applique,
  - dans `Exit(|)` : le type de retour de la fonction,
  - dans les ensembles et tableaux : dans `[|]` le type d'élément de l'ensemble ou du tableau attendu (affectation,
    argument, aussi tableaux ouverts comme `array of Integer`), dans `X in [|` le type de `X`, dans `X in |` un
    ensemble de ce type, dans `A[|` le type d'indice (énumération, intervalle, Integer, Integer pour les chaînes),
    pour les propriétés indexées le type du paramètre,
  - dans `for I := 0 to |` le type de la variable de boucle, à droite de `+ - * div mod` et `< > <= >=` le type de
    l'opérande gauche (Double après `/`).

  Là où le type n'est pas clair, aucun ne s'applique et la liste reste sans groupes : après une comparaison avant
  `and` (`if X = 1 and |`), pour des surcharges aux types différents pour un ensemble ou un tableau en argument,
  pour Variant, les propriétés par défaut et après des expressions comme `F(X)[`. Dans les conditions, dpcc ne
  propose pas de conversions.

  Directement après `:=`, les valeurs du type attendu sont tout en haut, même sans lettre saisie : pour une
  énumération ses valeurs, pour Boolean `False` et `True` (avec une lettre, la valeur qui commence ainsi : `t`
  sélectionne `True`). La variable cible de l'affectation reste dans la liste, mais vient après les autres entrées
  qui conviennent.
- **Membres hérités** : sans début saisi, les membres propres viennent d'abord, puis un groupe
  « Inherited from … » (hérité de …) par ancêtre.
- **Mode de liste** : au choix, dans les listes des membres après « . », les entrées sans correspondance restent
  aussi visibles pendant la saisie. Si aucun résultat n'est alors en haut, rien n'est sélectionné ; Entrée revient à
  l'éditeur, une touche fléchée sélectionne la première entrée.

Si l'on accepte au milieu d'un mot, dpcc remplace le mot entier.

### Largeur et hauteur

- Le nombre de lignes visibles est réglable (5 à 20).
- Le bord droit peut être tiré à la souris. Un double-clic en bas à droite rétablit la largeur automatique.
- Sans largeur tirée, la liste s'élargit avec l'entrée la plus large. Pendant une session, elle ne rétrécit pas, afin
  de ne pas sauter pendant le filtrage.
- Les lignes tronquées affichent le texte complet lorsque la souris s'y attarde 600 ms.

### Documentation de l'entrée choisie

À côté de la liste, une zone étroite affiche ce que la ligne de l'entrée choisie ne montre pas déjà :

- la déclaration complète, si la ligne est tronquée ou si la déclaration contient davantage (directives comme
  `overload` ou `virtual`, `read`/`write` d'une propriété, valeurs par défaut),
- la remarque sur `deprecated`, `platform` ou `experimental` avec son texte,
- le résumé de la XMLDoc (`<summary>`) ou le commentaire au-dessus de la déclaration, de la même source que
  l'[infobulle](#survol),
- pour les surcharges, leur nombre et jusqu'à trois autres déclarations.

Si une entrée n'a rien de tout cela (par exemple un champ sans commentaire, un mot-clé), la zone n'apparaît pas. Elle
apparaît environ 250 ms après la sélection ; parcourir rapidement la liste avec les flèches ne déclenche rien. Les
données viennent du serveur de langage de dpcc en arrière-plan ; l'IDE ne les attend jamais. Pendant le défilement, la
zone reste en place et ne change que de contenu. Elle se place à droite de la liste, à gauche faute de place, jamais
au-delà du bord de l'écran ; largeur et lignes sont limitées, une longue documentation se termine par « … »
(l'infobulle la montre entière). Elle ne prend jamais le focus, les touches de la liste restent les mêmes, et elle se
ferme avec la liste. Couleurs et niveau comme les autres fenêtres ([Apparence des fenêtres
contextuelles](settings.md#apparence-des-fenêtres-contextuelles)). Se désactive avec « Show documentation of the
selected entry next to the list » ([Paramètres](settings.md#completion)). Vaut dans les modes Plugin et Server.

### Remarques dans la liste

| Affichage | Signification |
|---|---|
| « No matches for “…” » (aucun résultat pour « … ») | Rien ne correspond. Seule Échap appartient à la liste ; les flèches et Entrée vont à l'éditeur. |
| « No suggestions here » (aucune suggestion ici) | Il n'y a rien à proposer à cet endroit. |
| Pied « Press Ctrl+Space again for the IDE list » (Ctrl+Espace à nouveau pour la liste de l'IDE) | La liste après Ctrl+Espace est vide ; un second Ctrl+Espace au même endroit ouvre la liste de l'IDE (voir [plus haut](#liste-de-lide-quand-dpcc-ne-trouve-rien)). |
| « limited (index is being built) » (limitée, index en cours de construction) | L'index n'est pas encore prêt ; la liste peut être incomplète. |
| Barre « Results may be incomplete · syntax error in line n » (résultats peut-être incomplets · erreur de syntaxe à la ligne n) | Avant le curseur, la routine ou la classe courante contient une erreur de syntaxe. |
| Barre « Context unclear · syntax error in line n » (contexte incertain · erreur de syntaxe à la ligne n) | comme ci-dessus, et il n'y a pas d'entrées. |

### Aperçu

L'aperçu de l'entrée sélectionnée dans l'éditeur (la partie encore manquante du nom en italique et atténuée
derrière le curseur) n'existe plus ; il était en dernier lieu désactivé de façon fixe (voir
[Réglages](settings.md#valeurs-fixes)).

## Ce que la liste propose

Ce qui apparaît dépend de l'endroit. Le serveur examine les cas dans un ordre fixe ; le premier qui convient répond.

| Endroit | Proposition |
|---|---|
| après `Expression.` | membres du type, y compris hérités ; pour les unités, leurs symboles de la partie interface, suivis des unités de `uses` qui commencent par ce nom (`System.` → `SysUtils`, `Classes` … ; pas si un identificateur du même nom masque l’unité) |
| après `Expression.` avec un type connu | en plus, modèles postfixes (voir plus bas), dès que le début de leur abréviation est tapé |
| ailleurs | tous les noms visibles : locaux, classe propre, unité propre, unités de `uses` ; en plus les unités elles-mêmes (l’unité propre et celles de `uses`, `System.SysUtils` comme une seule entrée) comme point d’entrée pour `Unit.`, aussi à partir d’une partie ultérieure du nom (`SysU` → `System.SysUtils`), pas aux positions de type |
| à partir d'un caractère saisi (jamais après « . ») | en plus les mots-clés selon la position (`begin`, `if`, `procedure` …) : dans les instructions aussi `procedure` et `function` pour les méthodes anonymes, `goto` et `asm` seulement au début d’une instruction ; juste après un en-tête de routine les directives valables à cet endroit (dans un corps de classe `virtual`, `override`, `overload`, `stdcall` …, hors des types `external`, `inline` …, dans la partie implementation aussi `forward`) ; dans une déclaration de propriété seulement `read`, `write`, `default`, `stored`, `index`, `implements`, `nodefault` ; dans l’en-tête de classe (`TFoo = class |`) `sealed` et `abstract` ; à ces trois positions seulement ces mots, ni noms ni entrées avec « + Unit » (après `read` ou `write`, les champs et méthodes viennent comme avant) ; désactivables avec « Show reserved words in the list » (`completion.keywords`, prend effet après OK sans redémarrage à partir de la liste suivante) |
| à partir de deux caractères saisis | aussi les symboles d'unités qui ne figurent pas encore dans `uses`, avec « + » et le nom de l'unité ; unités du projet avant les bibliothèques |
| dans la section `uses` | unités connues par groupes : « Project » (projet), « RTL/VCL », « Third party » (tiers) ; dans la section implementation sans les unités de la section interface, dans la section interface avec une remarque si une unité figure dans la section implementation ; jamais `System` ni `SysInit` ; marque « Circular reference » (référence circulaire) ; aussi les unités qui n'existent qu'en `.dcu` dans les chemins de recherche et de bibliothèque (« .dcu » à droite ; groupe selon le dossier ; sans contrôle de référence circulaire) |
| après `inherited ` | méthodes des ancêtres ; la méthode de même nom d'abord, avec des arguments tirés des paramètres propres |
| après `class(`, `is`, `as`, après `:` dans les déclarations | uniquement des types |
| après `<` d'un type générique | arguments de type, filtrés selon les contraintes |
| dans `[…]` avant une déclaration | classes d'attributs, sans le suffixe `Attribute` |
| après `raise ` et `on E: ` | classes d'exception ; après `on E:`, d'abord celles que le bloc try peut lever d'après le XMLDoc |
| comparaison, branche `case`, affectation avec un type énumération | les valeurs de l'énumération d'abord ; au début d'une autre branche `case`, seulement celles qui manquent encore, dans l'ordre de la déclaration |
| dans un constructeur d'ensemble `[…]` | mode ensemble (voir plus bas) |
| sur une ligne vide d'une classe avec interface | méthodes manquantes de l'interface, à cocher |
| dans une déclaration de classe après `procedure `, `function `, `constructor ` ou `destructor ` | méthodes redéfinissables de ce genre ; après `destructor ` le `Destroy` virtuel (corps avec `inherited;`), après `constructor ` les constructeurs virtuels (corps avec `inherited Create(AOwner);`) ; avec un début saisi seulement les noms qui correspondent, ceux qui commencent ainsi en tête |
| dans la partie implementation après `procedure TClasse.` (aussi `function`, `constructor`, `destructor`, `class procedure` …, `class operator`) | les méthodes de la classe de ce fichier qui correspondent au mot-clé : d’abord celles qui ne sont pas encore implémentées, dans l’ordre de la déclaration, puis celles déjà implémentées ; la validation insère l’en-tête entier comme dans la déclaration (`Button1Click(Sender: TObject);`, sans valeurs par défaut ni directives, sur une ligne) si rien ne suit le mot sur la ligne, sinon seulement le nom ; aussi pour les records, pas pour les classes génériques |
| dans la parenthèse d’une constante record ou d’une variable initialisée de type record (`Origin: TPoint = (`), après `(` ou `;` | seulement les champs du type record qui manquent encore dans cette parenthèse, dans l’ordre de la déclaration ; pas de variables, de types, de routines ni de mots-clés ; la validation insère `Champ: `, devant un `:` déjà présent seulement le nom ; si tous les champs sont renseignés, la liste reste vide ; en cas d’imbrication (record dans un record, `array[…] of` record), ce sont les champs du type de la parenthèse la plus intérieure ; avec une partie variante, les champs des autres branches disparaissent dès qu’un champ d’une branche est renseigné ; la liste vient avec Ctrl+Espace ou en tapant le nom, `(`, `;` et Entrée ne l’ouvrent pas d’eux-mêmes ici ; pas pour les types record génériques, les types `object`, les champs de type record anonyme et les tableaux dynamiques |
| dans une telle parenthèse après `Champ: ` | tous les noms visibles, d’abord ceux qui correspondent au type du champ : les valeurs de l’énumération, pour `Boolean` `False` et `True`, dans `[…]` d’un champ ensemble les éléments ; pas seulement des types comme ailleurs après `:` dans les déclarations |
| après `property … read` / `write` | champs et méthodes qui conviennent, celui qui appartient à la propriété (`FName`, `GetName` ou `SetName`) d'abord et présélectionné ; derrière, les offres de créer un champ ou une méthode d'accès ; si rien ne convient, une telle offre vient en tête et est présélectionnée |
| après `Objet.Evenement := ` | méthodes qui conviennent, d’abord celle nommée d’après l’objet et l’événement (`btnOkClick`, pour la fiche elle-même `FormClick`), les autres dans l’ordre de déclaration ; puis `nil` (présélectionné pour `ni`) et enfin « New method … » (nouvelle méthode …), nommée comme dans Delphi : `btnOkClick` pour un composant, `FormClick`, `DataModuleCreate` ou `FrameResize` pour la fiche, le module de données ou le cadre lui-même (aussi après `Self.`) ; si le nom existe déjà, avec un compteur (`btnOkClick2`) |
| là où un type référence de méthode est attendu | squelette d'une méthode anonyme avec la signature qui convient |
| à la position du nom dans une déclaration | suggestions de noms |
| après `{$`, `{$IFDEF ` etc. | directives de compilation et symboles conditionnels |
| après `{$I ` ou `{$INCLUDE ` | noms des fichiers `.inc` du dossier du fichier (ou du sous-dossier saisi) et des dossiers des fichiers d'inclusion que l'unité inclut déjà |
| après `{$R ` ou `{$RESOURCE ` | `*.dfm` et `*.res` (dans les programmes et paquets, `*.res` d'abord), puis les fichiers `.res` du dossier du fichier ou du sous-dossier saisi |
| après `{$L ` ou `{$LINK ` | les fichiers `.obj` du dossier du fichier ou du sous-dossier saisi |
| juste après `%` dans le texte de format de `Format`, `Exception.CreateFmt`, `ShowMessageFmt`, `AppendFormat`, etc. | spécificateurs avec une courte description, ceux qui conviennent au type de l'argument suivant d'abord |
| dans une autre chaîne | rien |
| dans un commentaire `///` dont les paramètres ne correspondent plus | « Synchronize parameters » (synchroniser les paramètres) |
| dans un commentaire `///` après `<` et `</`, dans `name="…"` et `cref="…"` | balises XMLDoc, noms de paramètres et renvois (voir ci-dessous) |
| dans l'unité d'une fiche | composants de la fiche comme des champs ordinaires de la classe, avec la marque « form … » (fiche …) : en tête seulement si leur nom commence par la saisie, jamais devant les mots-clés, les valeurs du type attendu ou les classes d'exception ; dès deux lettres aussi par leur type (« button » trouve `btnSave: TButton`), alors derrière les correspondances de nom |
| `Sender.` dans un gestionnaire d'événement | membres du type commun des composants auxquels la méthode est affectée dans la fiche |
| dans `FieldByName('…')`, `FindField('…')`, `ParamByName('…')`, `FindParam('…')` (aussi après `.Fields` ou `.Params`) | noms de champs ou de paramètres de l'ensemble de données, aussi depuis le SQL du code source de la routine ; avec `select *` et `completion.schemaFiles`, aussi les colonnes des tables de `FROM`/`JOIN`, détail par exemple « Column of CLIENT: VARCHAR(40) » (voir [FieldByName et fiches](#fieldbyname-et-fiches)) |
| après `FieldByName('…').`, `FindField('…').`, `ParamByName('…').`, `FindParam('…').` | membres du champ ou du paramètre ; la propriété `As…` adaptée au type de champ est présélectionnée (voir [FieldByName et fiches](#fieldbyname-et-fiches)) |
| dans `DS.FieldValues['…']`, la forme courte `DS['…']` et `DS.ParamValues['…']`, si `DS` est un ensemble de données de la fiche | noms de champs ou de paramètres de l'ensemble de données ; pour la forme courte, seulement avec Ctrl+Espace |
| dans le premier argument de `DS.Locate('…', …)`, dans le premier et le troisième de `DS.Lookup('…', …, '…')` | noms de champs ; dans les listes avec « ; » seulement pour le morceau au curseur, sans ceux déjà nommés |
| à droite de `X.DataField :=`, `X.IndexFieldNames :=`, `X.MasterFields :=`, `X.KeyFields :=`, `X.LookupKeyFields :=`, `X.LookupResultField :=`, `X.KeyField :=`, `X.ListField :=` | noms de champs de l'ensemble de données auquel mène la chaîne dans le fichier de fiche (voir [FieldByName et fiches](#fieldbyname-et-fiches)) |
| dans `FindComponent('…')` ou `FindChildControl('…')` | composants de la fiche ou ses contrôles directs |
| dans l'argument de nom de vos propres routines d'aide de `completion.fieldNameRoutines` | noms de champs ou de paramètres de l'ensemble de données |
| nom déclaré dans plusieurs unités | la variante que choisit le compilateur d'abord, avec « active », les autres avec leur unité |

### Expressions avant le point

Après le point, la liste connaît le type non seulement pour les chaînes de noms (`Liste.Items.`), mais aussi après des
expressions :

- index et propriété par défaut : `Liste[i].`, `Items[0].`, `FArray[0].`, aussi avec `array of T`, les tableaux
  statiques et les champs ou variables locales d'un type tableau anonyme
- parenthèses, transtypage et `as` : `(Sender as TButton).`, `TButton(Sender).`
- pointeurs : `P^.`, et `P.` pour un pointeur vers un record
- littéraux : `'abc'.`, `42.` (membres des helpers de `string` et de `Integer`)
- appels : `Foo(1).` avec la surcharge qui convient, appels par des types procéduraux et `reference to`
  (`FOnGet(1).`), routines génériques sans arguments de type (`Max(A, B).`, `T` déduit des arguments)
- types imbriqués comme type d'un membre : `Dict.Values.`, `Liste.GetEnumerator.Current.`

Les variables inline sans type reçoivent le type de leur expression, aussi avec des opérateurs
(`var S := A + IntToStr(1);` est un `string`, `I / 2` un `Extended`, les comparaisons et `not` un `Boolean`), avec les
`class operator` des records, avec `@X` (pointeur vers le type de `X`), `P^`, les constructeurs d'ensemble et les
méthodes anonymes. La variable d'une boucle `for … in` sans type a le type des éléments : l'élément d'un tableau,
`Char` pour un `string`, sinon `GetEnumerator.Current`.

Après un nom de type (`TFoo.`), la liste ne montre que ce qui s'appelle par le type : méthodes de classe,
constructeurs, `class var`, `class property`, constantes, types imbriqués et valeurs d'une énumération. Après
`TFoo.Create.`, `TFoo(X).` et `Self.`, tous les membres apparaissent.

### « + Unit »

Si un identificateur se trouve dans une unité qui ne figure pas encore dans `uses`, la ligne affiche à droite « + »
et le nom de cette unité, par exemple « + System.SysUtils » pour `FreeAndNil`. « + Unit » n'est donc pas un texte
fixe ; dans cette documentation, « Unit » représente le nom. Lors de l'acceptation, dpcc ajoute l'unité dans `uses`
(réglage « Add the unit to uses automatically », ajouter automatiquement l'unité à uses). Le nom et l'entrée `uses`
forment une seule étape d'annulation. Si le réglage est désactivé, les entrées restent et dpcc n'insère que le nom.

Si l'unité ne figure que dans le `uses` de la section implementation et que l'identificateur sert dans la section
interface (par exemple comme type d'un champ), elle n'y vaut pas ; l'entrée vient elle aussi avec « + Unit ».
L'acceptation remonte l'unité : elle entre dans le `uses` de la section interface et sort de celui de la section
implementation, avec sa virgule ; si elle y était la seule, avec toute la clause (une unité dans les deux ne compile
pas). En bas, par exemple, `uses System.SysUtils, System.Classes;` devient `uses System.SysUtils;`. Si cette clause
contient des directives (`{$IFDEF}`) ou des commentaires `//`, elle reste intacte ; le détail du serveur indique
alors « in implementation uses » (figure dans le uses de l'implémentation), et l'unité est à retirer à la main.
RAD Studio ne reçoit pas de telles entrées de `dpcc.LspServer.exe` (seulement des entrées avec exactement une entrée
`uses`).

« + Unit » propose aussi les valeurs des énumérations (par exemple `fsBold` de `Vcl.Graphics`). Les types génériques
affichent leurs paramètres de type (`TList<T>`) ; seul le nom est inséré. Si un `<` suit déjà le mot, ils viennent
avant les types du même nom sans paramètres de type, sinon après. Voir
[Index et cache](index-cache.md#contenu-par-déclaration).

En mode Server, il en va de même : la liste et l'acceptation sont celles de dpcc. La façon dont `dpcc.LspServer.exe`
envoie l'entrée `uses` à d'autres clients est décrite sous
[Serveur LSP](lsp-server.md#forme-des-réponses-pour-rad-studio).

### Liste d'exclusion

Les unités et symboles que dpcc ne doit jamais proposer ni ajouter à `uses` se saisissent sur la page « dpcc » dans
le champ « Never suggest and never add to uses » (ne jamais proposer ni ajouter à uses ; clé `completion.exclude`,
voir [Réglages](settings.md#when-accepting)), motifs séparés par « ; » :

```
Winapi.*; Vcl.Imaging.pngimage; System.SysUtils.StrToIntDef; *.TFoo
```

- Chaque motif s'applique au nom complet de l'unité, espace de noms compris. `*` représente un nombre quelconque de
  caractères, points compris ; `Winapi.*` vise toutes les unités sous `Winapi`, mais pas une unité nommée `Winapi`.
  Un nom sans point est une unité sans espace de noms (`Windows`).
- Si un nom sans `*` suit le dernier point, le motif vaut aussi pour un symbole : l'unité avant, le nom après.
  `System.SysUtils.StrToIntDef` masque seulement cette fonction, `*.TFoo` le type `TFoo` de toute unité.
- La casse ne compte pas, les espaces autour des motifs non plus.

La liste n'agit que sur les propositions qui demanderaient une nouvelle entrée `uses` : entrées « + Unit », variantes
de même nom d'unités non utilisées, membres de helpers de telles unités et conversions de type qui ajoutent une
unité. Ces entrées disparaissent, et dpcc n'ajoute jamais l'unité de lui-même. Dans la clause `uses`, les unités
exclues disparaissent aussi. Si l'unité figure déjà dans `uses`, tout reste comme avant, y compris dans la clause
`uses` de la section interface si elle figure dans la section implementation (avec l'indication correspondante). Les
membres après « . » ne sont jamais concernés. Vide (par défaut) : comme sans liste. Le serveur de langage filtre
lui-même ; Plugin, Server et `dpcc.LspServer.exe` se comportent de la même façon.

### FieldByName et fiches

Pour cela, dpcc lit le fichier de fiche (DFM) de l'unité. Pour les fiches ouvertes, il prend l'état courant dans le
concepteur, même non enregistré ; les modifications dans le concepteur partent vers le serveur après 500 ms. La
conversion en texte et l'envoi se font en arrière-plan ; une fiche inchangée n'est pas convertie du tout.

Sources des noms de champs, dans cet ordre :

1. champs persistants de l'ensemble de données,
2. colonnes de l'instruction SQL : du code source de la routine (voir plus bas), sinon de `SQL.Strings` ou de
   `CommandText` (les alias comptent ; avec `*`, des colonnes seulement par les fichiers de
   schéma, voir plus bas),
3. pour `ParamByName` : les espaces réservés `:nom` de l'instruction et les entrées de la collection Params.

Le SQL écrit dans le code source compte aussi : si la même routine affecte un texte à l'ensemble de données avant le
curseur (`Q.SQL.Text := '…'`, `Q.SQL.Add('…')` dans l'ordre, `Q.SQL.Clear` recommence, `Q.CommandText := '…'`, avec
FireDAC `Q.Open('select …')` et `Q.ExecSQL('…')`), dpcc prend les colonnes et les espaces réservés `:nom` de la
dernière de ces affectations. Ce texte l'emporte sur le SQL du fichier de fiche, car il le remplace à l'exécution ;
les champs persistants restent la première source. Ainsi, les ensembles de données créés à l'exécution
(`Q := TFDQuery.Create(nil)`) ont eux aussi des noms. L'entrée indique la provenance comme pour le SQL du fichier de
fiche.

- Les littéraux répartis sur plusieurs lignes avec `+`, `#13#10` ou `sLineBreak` sont assemblés ; les constantes
  chaînes simples de l'unité sont insérées.
- Tout autre morceau (variable, `Format(…)`, appel de fonction) est inconnu et apparaît comme « … » dans la
  provenance. Il n'y a alors de colonnes que si la liste des colonnes jusqu'à `from` ne se compose que de littéraux ;
  les espaces réservés valent pour les morceaux connus. Dans le doute, dpcc n'affiche aucun nom plutôt que des noms
  faux.
- dpcc ne lit que la routine elle-même, pas à travers les appels, et seulement jusqu'à 100 000 caractères avant le
  curseur. En cas de branches, c'est l'affectation placée en dernier dans le texte qui vaut.
- `with Q do` : dans le corps d'un `with` dont `Q` est la seule cible, `FieldByName('…')` sans ensemble de données
  devant (aussi `Fields.FieldByName`, `Params.ParamByName`, `FindField`, `FindParam`) vaut pour `Q`, et
  `SQL.Text := …`, `SQL.Add`, `SQL.Clear`, `CommandText`, `Open('…')` sans `Q.` comptent comme affectations à `Q`.
  C'est le `with` le plus intérieur qui compte. S'il nomme plusieurs cibles (`with Q, Q2 do`) ou si sa cible n'est
  pas un nom (`with TFDQuery(X) do`), dpcc n'affiche rien ; une affectation dans un tel `with` ou dans un `with`
  intérieur avec une autre cible rend le texte SQL inconnu. Si un point précède l'appel, même à la fin de la ligne
  précédente et par-delà des commentaires (`X := qryB. // champ` puis `FieldByName('` en dessous, de même `{ … }` et
  `(* … *)`), l'appel appartient à cette chaîne et non à la cible du `with` ; dpcc n'affiche alors aucun nom de `Q`.

Sans fichier de fiche contenant l'ensemble de données et sans SQL dans le code source, il n'y a pas de noms. Pour les
ensembles de données d'autres modules de données (`DM.qryOrders`), dpcc cherche la variable globale dans l'index et
lit le fichier de fiche de son unité.

**Schéma à partir de fichiers.** Lorsque l'instruction SQL de l'ensemble de données contient une étoile
(`select * from CLIENT`, `select c.*, cmd.NO from CLIENT c join COMMANDE cmd …`), dpcc ne connaît pas d'abord les
colonnes. Avec le paramètre `completion.schemaFiles` dans `%APPDATA%\dpcc\settings.json` (voir
[Paramètres](settings.md#valeurs-fixes)), vous indiquez des scripts SQL contenant `CREATE TABLE` ; dpcc les lit sans
connexion à la base de données et propose alors les colonnes des tables de `FROM` ou `JOIN` – à la place de l'étoile,
et pour plusieurs tables dans leur ordre. L'entrée indique son origine, par exemple « Column of CLIENT: VARCHAR(40) »
(texte du serveur en anglais ou en allemand). dpcc lit `CREATE TABLE [IF NOT EXISTS] [schéma.]nom (…)`,
`ALTER TABLE nom ADD [COLUMN] …` et `CREATE VIEW nom (colonnes) AS …` (uniquement avec une liste de colonnes) dans
les dialectes Firebird/InterBase, SQL Server, MySQL/MariaDB, PostgreSQL, SQLite et Oracle ; les contraintes, les index
et ce qu'il ne comprend pas sont ignorés. Si une table de l'étoile n'est pas dans le schéma (y compris une
sous-requête), rien ne change : aucune colonne issue de l'étoile, mais les colonnes nommées explicitement restent.
Les champs persistants du fichier de fiche restent la première source. dpcc charge les fichiers en arrière-plan au
premier besoin, puis seulement ceux qui ont changé (date de modification, taille) ; jusque-là, il se comporte comme
sans ce paramètre. Limites : 4 Mo par fichier, 200 fichiers, 3 secondes par chargement. Un dossier `**` (une fois
par motif) représente le dossier qui le précède et tous ses sous-dossiers (`"db/**/*.sql"`) ; au plus 2000 dossiers
jusqu'à la profondeur 16, sans les dossiers cachés (nom commençant par « . »), `__history` et `__recovery`.
La recherche des fichiers, `**` compris, prend au plus la moitié des 3 secondes ; dpcc lit ce qu'il a
trouvé jusque-là. Avec `**`, dpcc cherche niveau par niveau et commence toujours par le dossier qui précède `**` ;
au-delà de 200 fichiers trouvés, il garde les premiers.

```json
{
  "completion": {
    "schemaFiles": ["db/schema/*.sql", "C:/Donnees/Societe/clients.sql"]
  }
}
```

Les mêmes noms viennent à d'autres endroits, avec Ctrl+Espace et (Delphi 13) après la frappe de « ' » :

- `DS.FieldValues['…']` et la forme courte `DS['…']` (noms de champs), `DS.ParamValues['…']` (noms de paramètres)
  ainsi que `FindParam('…')` ou `Params.FindParam('…')`. La forme courte ne vaut que si `DS` est un ensemble de
  données de la fiche ; dans les autres chaînes avec `[`, dpcc ne propose rien. Pour la forme courte, « ' » n'ouvre
  pas la liste de lui-même, car à cet endroit le plugin ne sait pas si `DS` est un ensemble de données (et non, par
  exemple, `Dict['…']`) ; Ctrl+Espace suffit.
- `DS.Locate('…', …)` dans le premier argument, `DS.Lookup('…', …, '…')` dans le premier et le troisième. Les deux
  acceptent des listes avec « ; » (`'Pays;Ville'`) : après chaque « ; » la liste revient, une entrée ne remplace que
  le morceau entre les « ; », et les champs déjà nommés n'apparaissent plus.
- Affectations aux propriétés d'un objet nommé. dpcc suit la chaîne dans le fichier de fiche :

  | Affectation | Champs de |
  |---|---|
  | `X.DataField := '…'` | `X.DataSource` → `DataSet` |
  | `X.KeyField := '…'`, `X.ListField := '…'` (liste) | `X.ListSource` → `DataSet` (contrôles de référence) |
  | `X.IndexFieldNames := '…'` (liste) | `X` lui-même |
  | `X.MasterFields := '…'` (liste) | `X.MasterSource` → `DataSet` (ensemble de données maître) |
  | `X.KeyFields := '…'` (liste) | l'ensemble de données auquel appartient le champ persistant `X` |
  | `X.LookupKeyFields := '…'` (liste), `X.LookupResultField := '…'` | `X.LookupDataSet` |

  Si un maillon de la chaîne ne figure pas dans le fichier de fiche (par exemple `DataSource` affecté seulement à
  l'exécution), aucun nom ne vient. Les références à un autre module de données (`DataSet = DM.qryOrders`) sont
  résolues par l'index, comme pour `DM.qryOrders`.
- `FindComponent('…')` : les composants de la fiche propriétaire à cet endroit (sans objet ou avec `Self` la fiche
  elle-même, `frmMain.FindComponent` la fiche `frmMain`), sans le contenu des cadres incorporés.
  `FindChildControl('…')` : les contrôles directs de `X` ou de la fiche ; les composants non visuels n'y figurent pas.
- Procédures stockées (`TFDStoredProc`, `TADOStoredProc`, `TSQLStoredProc`) : `ParamByName` apporte les entrées de la
  collection Params du fichier de fiche.
- Vos propres routines d'aide comme `GetStr(DS, 'Name')` ou `DS.Str('Name')` se règlent dans
  `%APPDATA%\dpcc\settings.json` (pas sur la page dpcc) :

      "completion": {
        "fieldNameRoutines": [
          { "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },
          { "name": "TDataSetHelper.Str", "nameIndex": 0 },
          { "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" }
        ]
      }

  `name` est le nom de la routine (avec un point, une méthode ; l'appel est reconnu à la dernière partie),
  `nameIndex` l'argument qui contient le nom (à partir de 0), `dataSetIndex` l'argument qui contient l'ensemble de
  données (à partir de 0 ; sans lui : l'objet avant le point), `kind` `"field"` (par défaut) ou `"param"`. dpcc ignore
  les entrées non valides sans message. Par défaut : vide.

Après l'appel, donc à `qryOrders.FieldByName('Preis').`, dpcc présélectionne la propriété `As…` qui correspond au
type de champ. Le type de champ vient du champ persistant dans le fichier de fiche (`TCurrencyField` →
`AsCurrency`), pour `ParamByName` et `FindParam` de `DataType` dans la collection Params (`ftInteger` →
`AsInteger`). Cela vaut aussi pour `FindField`, `Fields.FieldByName` et les ensembles de données d'autres modules de
données ; le nom dans le
littéral est comparé sans tenir compte de la casse. Le détail de l'entrée en donne la raison, par exemple « Feld
Preis: TCurrencyField » (ce texte est en allemand dans toutes les langues).

| Type de champ | présélectionné |
| --- | --- |
| `TStringField`, `TWideStringField`, `TMemoField`, `TWideMemoField` | `AsString` |
| `TIntegerField`, `TSmallintField`, `TWordField`, `TShortintField`, `TByteField`, `TAutoIncField` | `AsInteger` |
| `TLargeintField` / `TLongWordField` | `AsLargeInt` / `AsLongWord` |
| `TFloatField` / `TSingleField` / `TExtendedField` | `AsFloat` / `AsSingle` / `AsExtended` |
| `TCurrencyField`, `TBCDField` / `TFMTBCDField` | `AsCurrency` / `AsBCD` |
| `TDateField`, `TTimeField`, `TDateTimeField` / `TSQLTimeStampField` | `AsDateTime` / `AsSQLTimeStamp` |
| `TBooleanField` | `AsBoolean` |
| `TBlobField`, `TGraphicField`, `TBytesField`, `TVarBytesField` | `AsBytes` |
| `TGuidField` / `TVariantField` | `AsGuid` / `AsVariant` |

Pour les paramètres, ce sont les propriétés de `TParam` qui comptent : `ftBCD` → `AsBCD`, `ftFMTBcd` → `AsFMTBCD`,
`ftDate` → `AsDate`, `ftTime` → `AsTime`, `ftSmallint` → `AsSmallInt`, `ftMemo` → `AsMemo`, `ftBlob` → `AsBlob` ;
les autres comme ci-dessus. Si la propriété ne figure pas dans la liste, dpcc prend le remplacement (`AsSingle`
absent → `AsFloat`, `AsDate` absent → `AsDateTime`) ou laisse la liste telle quelle.

Les colonnes des fichiers de schéma reçoivent leur type de champ d'après le texte de leur type : types caractères →
`AsString`, types entiers → `AsInteger` ou `AsLargeInt`, `DATE`/`TIME`/`TIMESTAMP` → `AsDateTime`,
`BOOLEAN`/`BIT` → `AsBoolean`, `FLOAT`/`DOUBLE`/`REAL` → `AsFloat`, `NUMERIC`/`DECIMAL` → `AsCurrency` avec 4
décimales au plus, sinon `AsFloat` ; pour les types inconnus, dpcc ne présélectionne rien. Cela vaut aussi pour le
SQL du code source de la routine.

Si l'emplacement attend un type (`I := qryOrders.FieldByName('Preis').`), les entrées qui lui correspondent restent
en tête ; la propriété adaptée au type de champ suit directement et n'est pas présélectionnée. Si elle correspond
elle-même, elle vient en premier parmi celles qui correspondent.

dpcc ne connaît le type de champ que par les champs persistants, la collection Params et le type d'une colonne dans
les fichiers de schéma. Si le nom n'est par ailleurs qu'une colonne de l'instruction SQL, ou si une variable, une
constante ou une expression composée remplace le littéral, la liste reste inchangée.

Le survol du nom dans la chaîne indique d'où vient un nom du fichier de fiche (voir
[Valeurs de la fiche](#valeurs-de-la-fiche)).

### Spécificateurs de format et noms de fichiers

Juste après `%` dans le premier argument chaîne d'une routine de format, la liste propose des spécificateurs (`%s`,
`%d`, `%.2f`, `%f`, `%n`, `%m`, `%x`, `%u`, `%g`, `%e`, `%p`, `%-10s`, `%0:s`, `%%`). L'endroit est reconnu par la
routine et le paramètre, pas par la chaîne : `Format`, `FmtStr`, `FormatBuf`, `StrFmt`, `StrLFmt`, `WideFormat`,
`WideFmtStr`, `Exception.CreateFmt`, `CreateFmtHelp`, `TStringBuilder.AppendFormat`, `ShowMessageFmt`,
`String.Format` ainsi que les routines de format des paramètres du projet. `FormatFloat` n'en fait pas partie. Si la
liste d'arguments `[…]` est déjà là et que le type de l'argument correspondant est connu, les spécificateurs qui
conviennent viennent d'abord, pour `Currency` `%m`.

La liste s'ouvre avec Ctrl+Espace ; dans Delphi 13, taper `%` à un tel endroit l'ouvre aussi. Dans les autres
chaînes, dpcc ne propose rien.

Après `{$R `, `{$I ` et `{$L ` (aussi sous la forme longue), la liste montre les fichiers correspondants, relatifs à
l'unité. Le serveur lit les dossiers, pas l'IDE ; au plus 1000 fichiers comptent par dossier.

### Commentaires XMLDoc

Dans une ligne `///`, la liste ne propose que ce qui convient au XMLDoc ; dans les commentaires ordinaires (`//`,
`{ }`, `(* *)`), elle reste vide comme avant.

- **Après `<` :** les balises `summary`, `param`, `returns`, `remarks`, `exception`, `typeparam`, `value`, `see`,
  `seealso`, `paramref`, `c`, `code`, `para`, `example`, `typeparamref` et `inheritdoc`. L'acceptation insère la
  paire, le curseur entre les deux (`<summary>|</summary>`, `<param name="|"></param>`, `<see cref="|"/>`). Les
  paramètres de la déclaration suivante qui ne sont pas encore documentés viennent en tête sous forme d'entrées
  prêtes comme `param name="ACustomer"` ; les balises uniques déjà présentes dans le bloc (`summary`, `returns`,
  `remarks`, `value`, `inheritdoc`) passent à la fin, de même que `returns` au-dessus d'une procédure. Là où il
  s'applique, « Synchronize parameters » reste la première entrée.
- **Après `</` :** la balise ouverte, la plus intérieure d'abord.
- **Dans `name="…"`** de `param` et `paramref` : les paramètres de la déclaration, pour `param` d'abord ceux qui ne
  sont pas documentés ; pour `typeparam` et `typeparamref`, les paramètres de type.
- **Dans `cref="…"` :** la liste ordinaire des noms, sans l'ajout « + Unit » et sans parenthèses ; après un point,
  les membres. Pour `exception`, les classes d'exception viennent en tête.

La liste s'ouvre d'elle-même après `<` et après le `"` qui suit `name=` ou `cref=`, sinon avec Ctrl+Espace ou en
tapant le nom.

### Modèles postfixes

Après `Expression.`, la liste propose, après les membres, des abréviations qui transforment l'expression. Juste après
le point, seuls les membres apparaissent ; un modèle apparaît dès que le début de son abréviation est tapé (`sl.tr` →
`tryf`) et se place derrière les membres qui conviennent aussi bien (`sl.fr` : d'abord `Free`, puis `free`). Seul ce
qui convient au type est proposé. Les instructions ne sont proposées que si l'expression commence la ligne.
Désactivable avec `completion.postfixTemplates`.

| Abréviation | Résultat | Type |
|---|---|---|
| `for`, `forin` | `for var Item in Liste do` | énumérable |
| `tryf` | `try … finally Obj.Free; end;` | classe |
| `ifa`, `notnil` | `if Assigned(X) then` | classe, interface, pointeur |
| `nil` | `if not Assigned(X) then` | classe, interface, pointeur |
| `not` | `not B` | Boolean |
| `if` | `if B then` | Boolean |
| `fmt` | `Format(S, [])` | String |
| `free` | `FreeAndNil(Obj);` | classe |
| `try` | `var Foo := TFoo.Create; try … finally Foo.Free; end;` | appel de constructeur |
| `var` | `var Name := X;` | type connu |
| `exit` | `Exit(X);` | dans une fonction |

### Modèles de code de l'IDE

La liste affiche aussi les modèles de code de l'IDE (live templates comme `for`, `try..finally`,
`case`, y compris vos propres modèles). Ils ne sont proposés qu'à partir d'un caractère saisi et seulement là où leur
indication de contexte convient :

| Contexte du modèle | Position |
|---|---|
| instruction (`methodbody`) | au début d'une instruction dans un corps |
| déclaration de type (`typedecl`, par exemple `class`) | dans la section type, au début d'une déclaration |
| membre (`memberdecl`) | dans le corps de la classe, au début d'un membre |
| déclaration (`decl`, `methoddecl`) | dans la partie déclarations, au début d'une déclaration |

dpcc ne propose pas les modèles sans indication de contexte (commentaires, XMLDoc, `region`, `todo`, `prop` …).
Jamais après « . », au milieu d'une expression, dans `uses`, dans les commentaires ou les chaînes.

- La liste affiche le type « template » (modèle), le nom en gras et, après lui, la description du modèle atténuée. La
  documentation à côté de la liste montre son code en abrégé.
- Ordre pour un même début de nom : après les mots-clés et les symboles valables sans autre action, avant les entrées
  avec « + Unit ». Une correspondance exacte du nom (par exemple `forb`) est en tête. Si un modèle porte le nom d'un
  mot-clé (`for`, `try`, `if`, `case`), les deux apparaissent, le mot-clé d'abord.
- Entrée, Tab ou un double-clic insère le modèle par l'IDE : ses points et ses scripts (par exemple déclarer une
  variable, remplir les branches de `case`) agissent comme dans l'IDE, Tab saute d'un point à l'autre. La complétion
  de modèles propre à l'IDE ne se déclenche pas en plus. Si l'IDE ne peut pas insérer un modèle, dpcc insère son code
  avec ses propres [espaces réservés](#espaces-réservés) (points comme espaces réservés, `|end|` comme position
  finale, sans scripts).
- Désactivable avec « Show the IDE's code templates in the list » (afficher les modèles de code de l'IDE dans la
  liste ; prend effet après OK sans redémarrage, voir [Réglages](settings.md#completion)). dpcc ne modifie pas les
  options de modèles de la boîte de dialogue Code Insight de l'IDE.

## Espaces réservés

Certaines entrées insèrent du texte avec des espaces réservés, par exemple les modèles postfixes ou le squelette
d'une méthode anonyme. dpcc gère lui-même les espaces réservés :

| Touche | Effet |
|---|---|
| taper | remplace la valeur par défaut de l'espace réservé courant |
| Tab | espace réservé suivant ; après le dernier, vers la position finale |
| Maj+Tab | espace réservé précédent |
| Entrée | terminer et sauter à la position finale |
| Échap | terminer sur place |

L'espace réservé courant est encadré d'un trait plein, les espaces réservés liés en tirets, les autres en pointillés.
Derrière la ligne figure « Placeholder 1 / 3 · Tab next · Esc done » (espace réservé 1 / 3 · Tab suivant · Échap
terminé). dpcc aligne les espaces réservés liés portant le même numéro. Une modification en dehors ou un changement
de vue met fin au mode.

La fin du mode ne modifie pas le texte : Tab après le dernier espace réservé et Entrée placent seulement le curseur
à la position finale, Échap le laisse où il est. Ctrl+Z annule l'insertion et la saisie selon les étapes d'annulation
de l'IDE.

### Préremplir les arguments

Si « Prefill arguments on accept » (préremplir les arguments à l'acceptation) est activé (désactivé par défaut, voir
[Réglages](settings.md#when-accepting)), l'acceptation d'une routine avec paramètres place entre les parenthèses
ajoutées un espace réservé par paramètre, par exemple `Enregistrer(Client, Index)` :

- La valeur proposée est une variable locale adaptée, sinon le nom du paramètre. Pour les paramètres `var` et `out`,
  dpcc ne prend qu'une variable du même type.
- Si l'espace réservé contient le nom du paramètre et que ce nom ne désigne encore rien à cet endroit, dpcc ouvre la
  liste sur l'espace réservé sélectionné ; la première entrée est « Create var Year: Word ». Ce n'est qu'en
  l'acceptant que la variable est créée dans la section var de la routine ; le mode des espaces réservés reste actif,
  Tab passe au suivant. Le nom suivant du même type va sur la même ligne : `Year: Word;` devient
  `Year, Month: Word;`. Échap ferme la liste sans déclaration. Point d'insertion et limites comme pour
  [Déclarer une variable locale à partir d'une affectation](#déclarer-une-variable-locale-à-partir-dune-affectation) ;
  pas pour les tableaux ouverts, les paramètres non typés et les surcharges, ni si le type exigeait d'abord une
  entrée uses à cet endroit. Ctrl+Espace montre aussi l'entrée sur un argument qui porte exactement le nom du
  paramètre. Désactivable avec la valeur de registre `DeclareLocal`.
- Juste en dessous vient « Create const Year = 0 » : cette entrée crée le nom comme constante dans la section const
  de la routine, chaque suivante sur sa propre ligne. La valeur est une valeur de départ neutre que vous renseignez
  ensuite : `0` pour les entiers, `0.0` pour les types à virgule flottante et de date, `''` pour les chaînes, `#0`
  pour les caractères, `False` pour Boolean. Pour les autres types et pour les paramètres `var` et `out`, il n'y a
  que l'entrée var.
- Les paramètres avec valeur par défaut sont omis.
- Seulement pour les routines sans surcharges ; sinon on en reste à `Nom()` avec le curseur entre les parenthèses. De
  même si l'on a continué à taper avant l'arrivée des espaces réservés.
- Le premier espace réservé est sélectionné, l'aide aux paramètres est ouverte et montre son paramètre. Tab et
  Maj+Tab passent d'un argument à l'autre, l'aide aux paramètres suit. Entrée saute derrière la parenthèse fermante.
- Contrairement aux modèles, la saisie et « . » dans un espace réservé ouvrent la liste comme ailleurs dans le code
  (voir [Ouverture pendant la saisie](#ouverture-pendant-la-saisie)), Ctrl+Espace de toute façon. Tant que la liste
  est ouverte, Entrée, Tab, Échap et les touches fléchées lui appartiennent ; ce n'est que sans liste que Tab passe à
  l'espace réservé suivant.
- Une entrée acceptée depuis la liste se place dans l'espace réservé et le mode continue. Une routine n'y reçoit que
  ses parenthèses, sans autres espaces réservés. Si l'acceptation modifie aussi quelque chose en dehors de l'espace
  réservé (par exemple une unité dans `uses`), le mode se termine ; le texte reste.
- Un seul Échap termine ensemble l'aide aux paramètres et le mode espaces réservés ; le texte reste tel quel. Si la
  liste est ouverte, le premier Échap ne ferme qu'elle.
- La fin du mode (Échap, Entrée ou Tab après le dernier espace réservé) ne modifie pas le texte. Ctrl+Z annule le
  nom, les parenthèses et les arguments selon les étapes d'annulation de l'IDE.
- Vaut dans les modes Plugin et Server.

## Mode ensemble

Dans un constructeur d'ensemble (`Anchors := [akLeft, |`), la liste affiche toutes les valeurs du type d'élément avec
des cases à cocher. Les valeurs qui figurent déjà entre les crochets sont cochées. L'en-tête est par exemple
« TAnchors · set of TAnchorKind » (TAnchors · ensemble de TAnchorKind).

| Touche | Effet |
|---|---|
| Espace | cocher ou décocher la valeur sélectionnée |
| Entrée ou Tab après un appui sur Espace dans cette liste | réécrire tous les crochets : exactement les valeurs cochées dans l'ordre de déclaration, `[]` si aucune n'est cochée ; avec `{$SCOPEDENUMS ON}`, avec le préfixe du type |
| Entrée ou Tab sans appui sur Espace dans cette liste | cocher en plus la valeur sélectionnée et réécrire les crochets comme ci-dessus : les valeurs existantes plus la valeur sélectionnée |
| Échap | abandonner |

Le pied de la liste affiche « Space selects · Enter inserts · Esc discards » (Espace sélectionne · Entrée insère ·
Échap abandonne) et le nombre de valeurs choisies.

La même liste sert pour « Implement interface » (implémenter l'interface) : méthodes manquantes, toutes cochées ;
Entrée insère celles qui sont cochées.

## Filtrer par sorte

Ctrl+→ dans la liste ouverte n'affiche plus qu'une sorte d'entrées ; chaque nouveau Ctrl+→ passe à la suivante :
Tout → Méthodes → Propriétés → Champs, variables, constantes → Types → Tout. Ctrl+← ou Ctrl+Maj+→ revient en
arrière.

- Les méthodes sont les fonctions, procédures, constructeurs et destructeurs ; les propriétés comprennent les
  événements ; les champs, variables et constantes comprennent les paramètres et les valeurs d'une énumération ; les
  types sont les types, classes, interfaces, records, énumérations et attributs.
- Les mots réservés, les modèles, les modèles postfixés et les entrées qui créent du code (« Nouvelle méthode … »,
  déclarations d'un nom inconnu) n'apparaissent que sous « Tout ».
- Un groupe sans correspondance est sauté. Si aucun groupe n'a de correspondance, la liste reste telle quelle.
- Le pied de liste nomme le filtre actif, par exemple « Methods (12) · Ctrl+→ next » (texte de l'interface en
  anglais). Sans filtre, il reste comme avant.
- La sélection passe à la première entrée du groupe.
- La frappe filtre comme d'habitude à l'intérieur du groupe. Si aucune entrée du groupe ne correspond à la saisie, la
  liste affiche toutes les correspondances ; dès qu'une correspond de nouveau (par exemple après Retour arrière), le
  filtre s'applique de nouveau.
- Un nouveau Ctrl+Espace (afficher plus) garde le filtre.
- La fermeture de la liste revient à « Tout ». Liste fermée, les touches appartiennent à l'éditeur.
- En mode ensemble et pour « Implémenter l'interface », les touches sont sans effet.
- Désactivable avec « Filter the list by kind » (« filtrer la liste par sorte ») sur la page des options (voir
  [Paramètres](settings.md)) ; Ctrl+→ et Ctrl+← appartiennent alors à l'éditeur même liste ouverte.

## Favoris

Ctrl+D dans la liste ouverte épingle l'entrée sélectionnée ou la détache. C'est toujours activé (voir
[Réglages](settings.md#valeurs-fixes)).

- Un favori vaut pour une paire type et membre. Le type est la classe déclarante, au niveau de l'unité c'est l'unité.
  Un favori `TDataSet.Open` vaut donc pour tout ensemble de données.
- Au plus 5 favoris par type. Un favori de plus n'en remplace aucun ; le pied de la liste signale « Already 5
  favorites for … » (déjà 5 favoris pour …).
- Les entrées épinglées sont en haut si elles correspondent à la saisie.
- dpcc enregistre immédiatement dans `%APPDATA%\dpcc\favorites.json`.
- Il n'y a plus de liste des favoris sur la page des options ; on détache un favori avec Ctrl+D sur l'entrée.

## Acceptation

Ce qui se passe lors de l'acceptation est en grande partie réglable (section « When accepting », lors de
l'acceptation, voir [Réglages](settings.md#when-accepting)) :

- **Parenthèses** : pour les routines avec paramètres, dpcc ajoute les parenthèses, place le curseur entre elles et
  ouvre l'aide aux paramètres. Sans paramètres (`Clear`) ou si une « ( » suit déjà, dpcc n'ajoute pas de parenthèses
  et n'ouvre pas l'aide aux paramètres. Si l'on tape un « ) » juste devant la parenthèse
  fermante insérée automatiquement, dpcc saute celle-ci au lieu de produire « )) ».
- **Casse** : `showmessage` devient `ShowMessage` (toujours activé).
- **Unité dans uses** : voir « + Unit ».
- **Caractères de validation** : « ( », « ; » et « . » acceptent.
- **Au milieu d'un mot** : s'il reste une partie de l'identificateur à droite du curseur, dpcc ne la remplace que si
  l'entrée choisie se termine par elle (sans tenir compte de la casse) : `Fo|Bar` et `FooBar` donnent `FooBar`,
  `TStringL|ist` et `TStringList` donnent `TStringList`. Sinon dpcc insère seulement et le reste demeure : `Fo|Bar`
  et `Format` donnent `Format|Bar`, alors sans parenthèses. Si une « ( » suit déjà le mot remplacé, aucune
  seconde n'est ajoutée. Valable dans les modes Plugin et Server, aussi pour les noms dans `uses`, les suggestions de
  noms et les noms de champs dans les chaînes ; sans réglage.

## Compléter l'instruction

Alt+Entrée termine l'instruction où se trouve le curseur (n'importe où dans la ligne) et place le curseur là où le
travail continue. Toutes les modifications forment une seule étape d'annulation.

| Ce qui est écrit | Ce que cela devient |
|---|---|
| `Foo(1, Bar(2` | `Foo(1, Bar(2));`, curseur sur une nouvelle ligne en dessous |
| `ShowMessage('Bonjour` | `ShowMessage('Bonjour');` |
| `X := 1` | `X := 1;` et une nouvelle ligne ; un commentaire en fin de ligne reste derrière le `;` |
| `if X > 0` | `if X > 0 then`, en dessous `begin`, une ligne vide indentée avec le curseur, `end;` |
| `while X`, `for I := 0 to 9`, `for S in L`, `with X` | de même avec `do` |
| `case X` | `case X of`, ligne indentée, `end;` |
| `if X then`, `… do`, `else` sans corps | `begin`, ligne indentée, `end;` |
| `begin`, `case X of` sans `end` | ligne indentée, `end;` |
| `try` sans fin | ligne indentée, `finally`, `end;` |
| `repeat` sans fin | ligne indentée, `until ;` |
| `Valeur := 5` (nom pas encore déclaré) | `Valeur := 5;` et en plus `Valeur: Integer;` dans la section var de la routine |

- Pas de `;` avant `else` (le bloc se termine alors par `end`), ni après `begin`, `then`, `do`, `of`, `try`,
  `repeat`, ni dans un en-tête de classe ou après `private`/`public`. Si un corps indenté suit déjà un en-tête, la
  commande n'ajoute que le mot (`then`, `do`).
- L'indentation et les fins de ligne viennent du fichier : la nouvelle ligne s'aligne sur le début de l'instruction,
  un niveau plus profond selon l'indentation de bloc des options de l'éditeur, ou d'une tabulation si la ligne est
  indentée avec des tabulations.
- Si l'endroit n'est pas clair, la commande ne change rien : curseur dans un commentaire ou une chaîne, l'instruction
  continue à la ligne suivante (opérateur, `then` …), instruction déjà complète, méthodes anonymes, expressions avec
  `if`, `asm`.
- Vaut dans les modes Plugin et Server. Se désactive sur la page des options (option « “Complete statement”
  command », voir [Réglages](settings.md#completion)).

### Déclarer une variable locale à partir d'une affectation

Si le curseur est sur une ligne `Nom := Expression;` d'une routine et que `Nom` n'y est pas encore connu, Alt+Entrée
ajoute aussi `Nom: Type;` dans la section var de la routine, dans la même étape d'annulation. Le type est celui de la
partie droite : `5` → `Integer`, `1.5` → `Double`, `'Texte'` → `string`, `'a'` → `Char`, `True` → `Boolean`,
`TClient.Create` → `TClient`, un appel de fonction → son type de résultat, `DS.FieldByName('X').AsString` → `string`.

Avec Ctrl+Espace à la fin d'une telle ligne, ou juste après le nom inconnu avant `:=`, l'entrée
« Create var Valeur: Integer » (en allemand « var Valeur: Integer anlegen ») est en tête de liste ; elle insère
seulement la déclaration et laisse la ligne telle quelle. Identique dans les modes Plugin et Server.

- La déclaration va à la fin de la section var de la routine, indentée comme sa première ligne. Sans section var, une
  section est créée avant `begin` (`var` à l'indentation de `begin`, la déclaration un niveau plus loin). Jamais en
  variable inline.
- Types génériques seulement tels qu'ils figurent dans le source (`TList<TClient>.Create` → `TList<TClient>`) ou si
  toutes les parties sont connues à cet endroit ; pas de tableaux ni d'autres descriptions de type.
- Si le type se trouve dans une unité qui n'est pas encore dans `uses`, la déclaration ne vient qu'avec l'entrée uses,
  comme pour « + Unit » : avec « Add unit to uses automatically » activé et l'unité non exclue.
- Rien ne se passe si le type n'est pas connu avec certitude (aussi pour `nil` et `[]`), si le nom désigne déjà
  quelque chose (variable, paramètre, champ, propriété, routine, type, unité ; aussi dans les classes à ancêtre
  inconnu), pour `Result` et `Self`, hors d'une routine (programme principal, initialization), dans `with` et dans
  les méthodes anonymes, si la partie droite continue sur la ligne suivante ou si du code suit l'instruction, et
  tant que l'index se charge.
- Désactivable seulement dans le registre : DWORD `DeclareLocal` sous `HKCU\Software\dpcc\IdePlugin`, 0 = désactivé
  (voir [Réglages](settings.md#stockage)). Prend effet à la prochaine touche ou liste.

## Aide aux paramètres

Ctrl+Maj+Espace dans un appel affiche les signatures de la routine appelée au niveau de la parenthèse ouvrante.
Elle apparaît aussi d'elle-même lorsque dpcc ajoute les parenthèses lors de l'acceptation (voir
[Acceptation](#acceptation)) ; si elle est déjà ouverte pour cet appel, elle reste affichée.

- Toutes les surcharges sont affichées les unes sous les autres. Dans celle qui est sélectionnée, le paramètre actif
  est en gras et souligné. Les surcharges qui ont trop peu de paramètres sont atténuées.
- La surcharge présélectionnée est la première à laquelle correspondent les arguments saisis jusque-là. Comptent
  les littéraux, les noms et le type d'expressions comme `Liefere(1)`, `Liste[i]` ou `A + 1`.
- Un clic sélectionne une surcharge ; Ctrl+Alt+↑ / Ctrl+Alt+↓ en change. Alt+↑ reste à l'IDE (« Find
  Declaration »), les flèches seules déplacent le curseur.
- Pour les appels imbriqués, une ligne de chemin en haut montre les appels extérieurs, par exemple
  « ShowMessage › Format ».
- En dessous figurent le nom et la description du paramètre actif tirés du XMLDoc (sans `<param>` : « not
  documented », non documenté), les valeurs par défaut (« optional, default … », facultatif, par défaut …) et la
  description de la méthode.
- Si aucune surcharge n'accepte autant d'arguments, on lit « No overload with n parameters. » (aucune surcharge avec
  n paramètres).
- Si la liste de complétion est ouverte ou s'il n'y a pas de place en dessous, l'aide aux paramètres apparaît
  au-dessus de la ligne.
- Échap la ferme. Elle se ferme aussi lorsque le curseur quitte l'appel (y compris par « ) »), en cas de perte du
  focus, de défilement ou de changement d'onglet.
- Si la parenthèse fermante est supprimée et que le curseur se trouve ensuite dans un appel, l'aide réapparaît ; pas
  pour un appel dont l'aide a été fermée avec Échap.

### Appels reconnus

- **Surcharges héritées** : si une méthode de la classe dérivée porte `overload`, les méthodes de même nom des
  ancêtres figurent aussi dans la liste (`TAbgeleitet.Add(const S: string)` et la méthode héritée `Add(A: Integer)`).
  Sans `overload`, la classe dérivée les masque, comme pour le compilateur.
- **Types procéduraux** : les appels via des variables, champs, propriétés et paramètres d'un type procédural
  affichent sa signature, par exemple `FOnChange(Self` (`TNotifyEvent`), `Callback(1` ou `AProc(` avec
  `AProc: TProc<Integer>`. Pour les types génériques, les arguments de type sont substitués
  (`TProc<Integer> = reference to procedure (Arg1: Integer)`).
- **Arguments de type avant la parenthèse** : `Foo<Integer>(` n'affiche que la surcharge générique, avec
  l'argument de type substitué.
- **Propriétés indexées** : `Liste.Items[` et `Liste[` (propriété par défaut) affichent les paramètres d'index,
  avec Ctrl+Maj+Espace ou à la virgule. Si le crochet se trouve dans un appel (`Foo(Liste[`), l'aide reste celle
  de cet appel ; pour un tableau au lieu d'une propriété, rien n'apparaît.

### Espaces réservés de Format

Pour `Format` et les autres routines de formatage, une ligne indique l'espace réservé correspondant à l'argument sous
le curseur, par exemple « Placeholder 2 of 2 expects integer » (l'espace réservé 2 sur 2 attend un entier). Elle
avertit en cas d'arguments en trop, d'espaces réservés invalides et de conflits de type avec des littéraux. L'espace
réservé et l'argument reçoivent dans l'éditeur la même couleur de fond, tant que l'aide aux paramètres est ouverte.
C'est toujours activé et ne disparaît qu'avec l'aide aux paramètres entière (« Parameter hint on “(” and “,” »).

## Survol

Lorsque la souris s'attarde 500 ms sur un identificateur, dpcc affiche une infobulle en dessous. L'IDE n'attend
jamais le serveur pour cela.

Contenu, de haut en bas (les sections vides sont omises) :

| Section | Contenu |
|---|---|
| Valeur dans le débogueur | expression et valeur lorsque le programme est arrêté ; jusqu'à la réponse, « evaluating … » (évaluation en cours …) |
| Ligne d'en-tête | nature et signature, complète même sur plusieurs lignes |
| Origine, emplacement | nature en toutes lettres, bibliothèque, origine ; fichier et ligne |
| Valeur, obsolescence | valeur d'une constante, aussi d'expressions simples ; `deprecated`, `platform`, `experimental` ; branche inactive |
| Fiche | pour les composants de la fiche ou d'un module de données, les valeurs du fichier de fiche (voir [Valeurs de la fiche](#valeurs-de-la-fiche)) |
| XMLDoc | résumé, paramètres, valeur de retour, exceptions, remarques, exemple, voir aussi ; `<inheritdoc/>` est résolu ; sans `///`, le commentaire normal (voir ci-dessous) |
| Membres published | pour les classes de composants, propriétés et événements, y compris hérités |
| Héritage | chaîne d'héritage ou type cible d'une référence de classe |

Si l'infobulle est plus haute que la place disponible ou que le nombre de lignes réglé, le XMLDoc défile avec la
molette de la souris.

L'infobulle se ferme 300 ms après que la souris a quitté l'identificateur et l'infobulle, immédiatement avec Échap et
toute autre touche (sauf Maj, Ctrl, Alt seules), en cas de clic de souris, de défilement, de redimensionnement et
lorsque l'IDE devient inactive. Si une liste de complétion, une aide aux paramètres ou un menu est ouvert, aucune
infobulle n'apparaît.

Ctrl+clic à travers l'infobulle : tant que Ctrl est enfoncée, la souris et le clic traversent l'infobulle jusqu'à
l'éditeur en dessous. Si la souris est au-dessus de l'infobulle, Ctrl la ferme. Ainsi, un mot que l'infobulle
recouvre reste accessible par Ctrl+clic.

### Signature, commentaires et valeurs

- **Signature :** si une déclaration s'étend sur plusieurs lignes, la ligne d'en-tête l'affiche en entier
  (paramètres, résultat et directives comme `virtual` ou `stdcall`) sur une seule ligne, sans commentaires. Pour les
  classes, records et interfaces, seule la première ligne est affichée. Les en-têtes très longs sont abrégés après
  1000 caractères par « … ».
- **Type déduit :** pour les variables inline sans type (`var X := TFoo.Create;`, `for var I := 0 to …`),
  dpcc insère le type qui découle de l'expression : `var X: TFoo := TFoo.Create;`. Si le type ne peut pas
  être déterminé avec certitude, la ligne reste telle qu'elle est dans le source.
- **Commentaires comme documentation :** le XMLDoc avec `///` est prioritaire. Sans lui, dpcc affiche le
  bloc de commentaire normal situé juste au-dessus de la déclaration (`//`, `{ }` ou `(* *)`, sans ligne vide entre
  les deux) et le commentaire en fin de la ligne qui porte le nom. Ne comptent pas comme documentation : les
  en-têtes de fichier et de licence (bloc en début de fichier ou contenant des mots comme Copyright, License,
  Lizenz), les blocs placés après une ligne vide, les lignes de séparation comme `//-----`, un nom seul comme
  `{ TFoo }` et le code mis en commentaire (lignes avec `:=`, instructions terminées par `;`, `begin`/`end` …) ;
  un bloc composé majoritairement de code est ignoré entièrement. La ligne d'en-tête n'affiche plus le commentaire
  de fin de ligne.
- **Valeurs :** les constantes affichent aussi la valeur d'expressions simples : entiers avec
  `+ - * div mod and or xor not shl shr`, signes et parenthèses, textes avec `+` et références à d'autres constantes
  de l'unité ou de l'index (`cMax = cBase * 2`). Ce que dpcc ne peut pas calculer avec certitude (virgule flottante,
  fonctions comme `High` ou `Ord`, comparaisons, références circulaires) n'affiche aucune valeur.
- **Branches inactives :** sur une déclaration située dans une branche qui ne s'applique pas à la
  configuration actuelle (`{$IFDEF …}`), le survol affiche son en-tête et son commentaire, lus dans le fichier, avec
  la mention « Inactive » (inactif) et la condition.

dpcc n'enregistre pas les commentaires dans l'index ; le survol les lit au besoin dans le seul fichier de la
déclaration.

### Valeurs de la fiche

Sur un composant de la fiche (`qryOrders`, `dsOrders`, `edName`), le survol affiche sous la déclaration un bloc
**Fiche** avec ce que le fichier de fiche dit de ses données ; le titre renvoie à la ligne dans le fichier de fiche :

| Composant | Valeurs |
|---|---|
| Ensemble de données | classe (si elle diffère de celle déclarée), texte SQL coupé avant `from`, `where`, `and` … (8 lignes au plus), nombre de champs persistants et de paramètres, `Connection`/`Database`, `MasterSource` |
| `TDataSource` | `DataSet` |
| Contrôles orientés données | `DataSource` avec l'ensemble de données derrière (`dsOrders → qryOrders`), `DataField` ; pour les contrôles de référence `ListSource`, `KeyField`, `ListField` |
| Autres composants | `Caption`, `Text`, `Hint` |

Pour les composants d'autres modules de données (`DM.qryOrders`), dpcc lit le fichier de fiche de l'unité du module
de données. Sans fichier de fiche, ou sans le composant dans celui-ci, le survol reste comme avant ; si le composant
n'a aucune de ces valeurs, il affiche comme avant toutes les propriétés du fichier de fiche.

Sur le nom aux endroits qui nomment l'ensemble de données lui-même (`FieldByName('Prix')`, `FindField('…')`,
`ParamByName('…')`, `FindParam('…')`, `FieldValues['…']`, `Locate`, `Lookup` …), le survol indique son origine :
champ persistant (`qryOrdersPrix: TCurrencyField` de `qryOrders`), colonne de l'instruction SQL de `qryOrders`
(avec l'instruction), espace réservé `:ID` de l'instruction de `qryOrders` ou entrée de la collection Params de
`qryOrders` (ftInteger). Si le fichier de fiche ne connaît pas le nom, aucun survol n'apparaît à cet endroit. Sur
`DataField := '…'`, `FindComponent('…')` et les endroits apparentés, le survol reste comme avant. Si la routine
affecte du SQL à l'ensemble de données avant cet endroit (voir [FieldByName et fiches](#fieldbyname-et-fiches), aussi
dans le corps de `with Q do`), c'est cette instruction qui vaut, comme pour les propositions ; le bloc s'appelle
alors « Quelltext » / « Source code » et renvoie à la ligne de l'affectation. Les textes du survol eux-mêmes sont en
allemand ou en anglais, selon la langue du serveur.

### Valeurs pendant le débogage

Si le programme est arrêté et que le réglage « Show values while debugging » (afficher les valeurs pendant le
débogage) est activé, dpcc évalue l'expression sous la souris au moyen du débogueur de l'IDE. L'évaluation
n'appelle rien dans le programme. La valeur figure tout en haut.

### Help Insight

Tant que l'infobulle de dpcc est activée, dpcc désactive Help Insight de l'IDE, afin que deux infobulles
n'apparaissent pas. Détails dans [Réglages](settings.md#ce-que-dpcc-modifie-dans-lide).

## Langue

Les textes de dpcc sont en allemand si l'IDE est en allemand, sinon en anglais. Il n'y a pas de textes en français :
une IDE française affiche les textes anglais. Les identificateurs, les signatures et le XMLDoc ne sont jamais
traduits.
