unit dpcc.UI.Settings.Strings;

// Oberflächentexte des Features Einstellungen auf Deutsch und Englisch. Die Sprache bestimmt
// `TDpccStrings.Language`; jeder Aufruf liest sie neu. Eigene Unit, damit ein neuer Text des Features nicht
// `dpcc.UI.Strings` ändert, die fast der ganze Kern verwendet; dort bleiben gemeinsame Texte.
// Seit OPT1 nur noch die Texte der einen Seite „dpcc“: Hauptschalter, vier Abschnitte, dreizehn Optionen (seit LOOK1
// mit „Darstellung der Popups“), zwei Knöpfe
// und die Meldungen von „Index neu aufbauen“; seit IDECHECK der Abschnitt „IDE“ mit „Jetzt prüfen“, seit LOG1 dort
// „Ablauf protokollieren (Log)“ samt Hint und den Zeilen im Meldungsfenster; seit CI-OPT im Abschnitt
// Vervollständigung „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste zeigen“ samt Hint; seit
// den IDE-Vorlagen dort „Code-Vorlagen der IDE in der Liste zeigen“ samt Hint, seit K1 der Schalter für den Befehl
// „Anweisung vervollständigen“ samt Hint; seit K2 im Abschnitt Beim Übernehmen „Argumente beim Übernehmen vorbelegen“
// samt Hint; seit dem Nachhelfen im Abschnitt IDE „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ samt Hint;
// seit T6 im Abschnitt Beim Übernehmen die Ausschlussliste samt Hint;
// seit K5 im Abschnitt Vervollständigung „Weiteres Strg+Leertaste zeigt mehr“ samt Hint;
// seit K7 darunter „Ketten zum erwarteten Typ vorschlagen“ samt Hint;
// seit AF dahinter „Liste nach Art filtern (Strg+→ / Strg+←)“ samt Hint.
// Texte der Reiter, des Baums, der Suche, des Filters, der
// Geändert-Markierung, der experimentellen Funktionen, der Favoritenliste und der fest verdrahteten Optionen sind
// entfallen.

interface

{$SCOPEDENUMS ON}

type
  TDpccSettingsTextId = (
    // Hauptschalter und Überschriften der Abschnitte.
    SettingsEnabled, SettingsSectionCompletion, SettingsSectionCommit, SettingsSectionHints, SettingsSectionIndex,
    // Vervollständigung.
    SettingsAutoMinChars, SettingsListMode, SettingsListModeFilter, SettingsListModeAll, SettingsListModeRest,
    SettingsRows, SettingsAutoWidth, SettingsCompletionDocs, SettingsLearning, SettingsResetHistory,
    // Beim Übernehmen.
    SettingsParentheses, SettingsCommitChars, SettingsAutoUses,
    // Parameter-Hint und Tooltip; seit LOOK1 die Darstellung der Popups (in der Reihenfolge von TDpccLookLevel).
    SettingsParameterHints, SettingsHover, SettingsDebugHoverValues, SettingsPopupLook, SettingsPopupLookIntense,
    SettingsPopupLookSubtle, SettingsPopupLookPlain,
    // Index: zusätzliche Quellordner (L2) und „Index neu aufbauen“ (S4).
    SettingsIndexExtraSourceFolders, SettingsIndexRebuild, SettingsIndexRebuildConfirm, SettingsIndexRebuildLater,
    SettingsIndexCacheFailed, SettingsIndexCacheCleared,
    // IDE: Betriebsart und Schalter der IDE (IDECHECK).
    SettingsSectionIde, SettingsCheckIde,
    // „Index neu aufbauen“ läuft im Hintergrund (Knopf grau); von der Sitzung abgelehnt (Knopf frei).
    SettingsIndexRebuildRunning, SettingsIndexRebuildRejected,
    // Abschnitt IDE: „Ablauf protokollieren (Log)“ (LOG1), Hint am Schalter mit der Datei, Zeilen im Meldungsfenster
    // beim Ein- und Ausschalten.
    SettingsDiagnose, SettingsDiagnoseHint, SettingsDiagnoseFile, SettingsDiagnoseOn, SettingsDiagnoseOff,
    // Betriebsart statt Hauptschalter (Stufe 2 von dpcc.LspServer.exe): je Art Beschriftung und erklärender Satz, in
    // der Reihenfolge von TDpccOperatingMode; Hinweis, wenn dpcc.LspServer.exe fehlt, und Hint mit ihrem Ort.
    SettingsModeOff, SettingsModePlugin, SettingsModeServer, SettingsModeOffInfo, SettingsModePluginInfo,
    SettingsModeServerInfo, SettingsModeServerMissing, SettingsModeServerFile,
    // Vervollständigung (CI-OPT): nach „.“ von selbst öffnen und reservierte Wörter in der Liste, je mit Hint (ab
    // wann der Schalter wirkt).
    SettingsOpenAfterDot, SettingsOpenAfterDotHint, SettingsKeywords, SettingsKeywordsHint,
    // S1: Hint an „Unit automatisch in uses eintragen“ (was in Plugin und Server gilt).
    SettingsAutoUsesHint,
    // Vervollständigung: Code-Vorlagen der IDE in der Liste (nur Plugin), mit Hint.
    SettingsIdeTemplates, SettingsIdeTemplatesHint,
    // Vervollständigung (K1): Befehl „Anweisung vervollständigen“ (Plugin und Server), mit Hint.
    SettingsCompleteStatement, SettingsCompleteStatementHint,
    // Beim Übernehmen (K2): Argumente vorbelegen (nur Plugin), mit Hint.
    SettingsArgumentPlaceholders, SettingsArgumentPlaceholdersHint,
    // IDE (Nachhelfen): Strg+Klick, wo dpcc nicht der Code-Insight-Manager ist (Delphi 12), mit Hint.
    SettingsCtrlClickAssist, SettingsCtrlClickAssistHint,
    // Beim Übernehmen (T6): Ausschlussliste (completion.exclude), mit Hint zur Syntax.
    SettingsCompletionExclude, SettingsCompletionExcludeHint,
    // Vervollständigung (K5): gestufte Liste (nur Plugin), mit Hint.
    SettingsListLevels, SettingsListLevelsHint,
    // K7: Kettenvorschläge zum erwarteten Typ.
    SettingsChainProposals, SettingsChainProposalsHint,
    // AF: Art-Filter in der offenen Liste (nur Plugin), mit Hint.
    SettingsKindFilter, SettingsKindFilterHint,
    // Abschnitt IDE (Wissensdienst): anderen IDE-Plugins Wissen anbieten, mit Hint.
    SettingsKnowledgeService, SettingsKnowledgeServiceHint);

  TDpccSettingsStrings = class
  public
    class function Text(AId: TDpccSettingsTextId): string; static;
    /// <summary>Text mit Platzhaltern wie Format.</summary>
    class function Fmt(AId: TDpccSettingsTextId; const AArgs: array of const): string; static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.UI.Strings;

const
  cTexts: array[TDpccLanguage, TDpccSettingsTextId] of string = (
    ('Betriebsart',
     'Vervollständigung',
     'Beim Übernehmen',
     'Parameter-Hint und Tooltip',
     'Index',
     'Beim Tippen öffnen ab Zeichen (0 = nie):',
     'Beim Tippen zeigen:',
     'Nur Treffer',
     'Alle Einträge, Treffer oben',
     'Treffer, darunter gedämpft der Rest',
     'Sichtbare Zeilen der Liste:',
     'Breite automatisch',
     'Doku zum gewählten Eintrag neben der Liste zeigen',
     'Häufig und zuletzt gewählte Einträge nach oben',
     'Verlauf zurücksetzen',
     'Klammern bei Methoden ergänzen',
     'Übernehmen mit „(“, „;“ und „.“',
     'Unit automatisch in uses eintragen',
     'Parameter-Hint bei „(“ und „,“',
     'Eigener Tooltip beim Verweilen über Bezeichnern',
     'Werte beim Debuggen zeigen (schaltet den Wert-Tooltip der IDE ab)',
     'Darstellung der Popups:',
     'Intensiv',
     'Dezent',
     'Unscheinbar',
     'Zusätzliche Quellordner (mit „;“ getrennt, samt Unterordnern):',
     'Index neu aufbauen',
     'Alle Index-Caches löschen und den Index neu aufbauen? Der erste Aufbau kann einige Minuten dauern.',
     '%d Index-Caches gelöscht; der Index wird beim nächsten Start der Code Completion neu aufgebaut.',
     'Index-Cache konnte nicht gelöscht werden: %s',
     '%d Index-Caches gelöscht; der Index wird neu aufgebaut.',
     'IDE',
     'Jetzt prüfen',
     'Index wird neu aufgebaut: Sitzung wird angehalten, Caches werden gelöscht …',
     'Index neu aufbauen ist gerade nicht möglich (läuft noch oder dpcc wird beendet).',
     'Ablauf protokollieren (Log)',
     'Schreibt jeden Schritt von Strg+Klick, Vervollständigung, Hover und Parameterhilfe ins Diagnoseprotokoll ' +
     'neben dem Plugin, ohne Quelltext außer dem Wort an der Stelle. Wirkt nach OK ohne Neustart.',
     'Protokolldatei: %s',
     'dpcc: Der Ablauf wird protokolliert in %s. Ausschalten: Tools › Optionen › ' +
     'Drittanbieter › Code Completion - dpcc, „Ablauf protokollieren (Log)“.',
     'dpcc: Ablaufprotokoll aus.',
     'Aus – Delphi arbeitet ohne dpcc',
     'Plugin – Code Insight von dpcc im Editor',
     'Server – dpcc.LspServer.exe als eigener Prozess (Vorgabe)',
     'Delphi nutzt seinen eigenen Code-Insight-Anbieter (DelphiLSP); dpcc zeigt keine Fenster und startet keinen ' +
     'Sprachserver.',
     'dpcc zeigt im Editor eigene Liste, Tooltip und Parameter-Hint; sein Sprachserver läuft in der IDE. In ' +
     'Delphi 13 wird dpcc dafür Code-Insight-Anbieter; der Wechsel wirkt mit OK sofort, wenn das Feld „Code ' +
     'Insight-Manager“ der IDE (Editor › Sprache, Sprache Delphi) im selben Dialog mitgegangen ist, sonst nach dem ' +
     'Neustart. In Delphi 12 bleibt DelphiLSP Anbieter (Error Insight, Strg+Klick) und dpcc arbeitet daneben.',
     'Dieselben Fenster wie Plugin; der Sprachserver läuft aber als eigener Prozess dpcc.LspServer.exe, den dpcc ' +
     'selbst startet. Der Index liegt damit außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht ' +
     'mit. Für die IDE gilt dasselbe wie bei Plugin. Zwischen Plugin und Server wechselt Delphi 13 mit OK sofort; ' +
     'in Delphi 12 gilt jeder Wechsel nach dem Neustart.',
     'Nicht wählbar: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder ' +
     'selbst bauen).',
     'Programm: %s',
     'Nach dem Punkt automatisch öffnen',
     'Aus: Nach „.“ öffnet die Liste nicht von selbst; Strg+Leertaste öffnet sie weiter. Wirkt nach OK ohne ' +
     'Neustart.',
     'Reservierte Wörter in der Liste zeigen',
     'Schlüsselwörter wie begin, if oder procedure, passend zur Stelle und erst ab einem getippten Zeichen, nie ' +
     'nach „.“. Liegt als completion.keywords in settings.json; wirkt nach OK ohne Neustart ab der nächsten Liste.',
     'Übernimmt man einen Namen aus einer Unit, die noch nicht im uses steht, trägt dpcc die Unit dort ein. Aus: ' +
     'nur der Name ohne uses-Eintrag. Liegt als completion.autoUses in settings.json; wirkt nach OK ohne Neustart ' +
     'ab der nächsten Liste.',
     'Code-Vorlagen der IDE in der Liste zeigen',
     'Vorlagen wie for, try..finally oder case (samt eigenen) erscheinen ab einem getippten Zeichen an passender ' +
     'Stelle, nie nach „.“; Übernehmen setzt sie über die IDE ein, Tab springt zwischen ihren Punkten. Vorlagen ' +
     'ohne Kontextangabe fehlen. Die Vorlagen-Optionen der IDE (Code Insight) ändert dpcc nicht. Wirkt nach OK ' +
     'ohne Neustart ab der nächsten Liste.',
     'Befehl „Anweisung vervollständigen“ (Alt+Eingabe)',
     'Alt+Eingabe im Editor ergänzt die Anweisung an der Schreibmarke: schließende Klammern, then, do oder of, ' +
     'begin … end hinter einem Kopf, das end eines offenen Blocks oder das fehlende „;“, und setzt die Schreibmarke ' +
     'in die nächste Zeile. Alles ist ein Rückgängig-Schritt; ist die Stelle nicht eindeutig, bleibt der Text, wie ' +
     'er ist. Gilt in den Betriebsarten Plugin und Server; wirkt nach OK ohne Neustart.',
     'Argumente beim Übernehmen vorbelegen',
     'Setzt beim Übernehmen einer Routine einen Platzhalter je Parameter ein, vorbelegt mit einer passenden lokalen ' +
     'Variablen, sonst mit dem Parameternamen; Tab springt zum nächsten. Nur bei Routinen ohne Überladungen; ' +
     'Parameter mit Vorgabewert bleiben weg. Wirkt nach OK ohne Neustart.',
     'Strg+Klick: nachhelfen, wenn die IDE nicht springt',
     'In Delphi 12 bleibt DelphiLSP der Anbieter für Strg+Klick. Mit diesem Schalter fragt dpcc beim Strg+Linksklick ' +
     'auf ein Wort zusätzlich selbst und springt zur Deklaration, wenn die IDE kurz nach dem Klick nicht selbst ' +
     'gesprungen ist. Ist die IDE gesprungen, tut dpcc nichts. Ändert keine Einstellung der IDE; wirkt nach OK ohne ' +
     'Neustart.',
     'Nie vorschlagen und nie in uses eintragen (Muster mit „;“ getrennt):',
     'Units und Symbole, die dpcc nie aus einer nicht eingebundenen Unit vorschlägt und nie in uses einträgt, z. B. ' +
     '„Winapi.*; Vcl.Imaging.pngimage; System.SysUtils.StrToIntDef; *.TFoo“. „*“ steht für beliebig viele ' +
     'Zeichen; Groß-/Kleinschreibung egal. Steht die Unit schon in uses, bleibt alles wie bisher; Mitglieder nach ' +
     '„.“ ebenso. Liegt als completion.exclude in settings.json; wirkt nach OK ohne Neustart ab der nächsten ' +
     'Liste.',
     'Weiteres Strg+Leertaste zeigt mehr',
     'Ein zweites Strg+Leertaste an derselben Stelle, solange die Liste offen ist, zeigt mehr: Mitglieder, die dort ' +
     'nicht sichtbar sind (private, protected), markiert am Ende, und Bezeichner aller Units des Index schon ohne ' +
     'getippten Anfang. Ein drittes zeigt wieder die übliche Liste. Wirkt nach OK ohne Neustart.',
     'Ketten zum erwarteten Typ vorschlagen',
     'Auf der Stufe „mehr“ auch Ketten wie Customer.Address.City, deren Ergebnis zum erwarteten Typ passt (nach ' +
     '„:=“, als Argument): höchstens zwei Punkte, eigene Gruppe hinter den passenden Einträgen, Marke „Kette“. ' +
     'Liegt als completion.chainProposals in settings.json; der Server liest denselben Wert.',
     'Liste nach Art filtern (Strg+→ / Strg+←)',
     'In der offenen Liste schaltet Strg+→ reihum auf Methoden, Eigenschaften, Felder/Variablen/Konstanten, Typen ' +
     'und wieder auf alle Einträge; Strg+← oder Strg+Umschalt+→ geht rückwärts. Gruppen ohne Treffer werden ' +
     'übersprungen; Schlüsselwörter, Vorlagen und Anlege-Einträge stehen nur unter „Alle“. Die Fußzeile nennt den ' +
     'aktiven Filter; beim Schließen gilt wieder „Alle“. Aus: Die Tasten gehören dem Editor. Wirkt nach OK ohne ' +
     'Neustart.',
     'Wissen für andere Plugins anbieten',
     'Andere IDE-Plugins dürfen dpcc fragen, welche Units einen Bezeichner deklarieren (etwa für eine Hilfe zu ' +
     '„Undeklarierter Bezeichner“). dpcc liefert nur dieses Wissen aus seinem Index, keine Prüfungen und keine ' +
     'Änderungen am Quelltext. Aus: Die Frage bleibt ohne Antwort. Wirkt nach OK ohne Neustart.'),
    ('Mode',
     'Completion',
     'When accepting',
     'Parameter hint and tooltip',
     'Index',
     'Open on typing from characters (0 = never):',
     'While typing, show:',
     'Only matches',
     'All entries, matches on top',
     'Matches, then the rest dimmed',
     'Visible rows of the list:',
     'Automatic width',
     'Show documentation of the selected entry next to the list',
     'Frequently and recently chosen entries first',
     'Reset history',
     'Add parentheses to methods',
     'Accept with “(”, “;” and “.”',
     'Add the unit to uses automatically',
     'Parameter hint on “(” and “,”',
     'Own tooltip when hovering identifiers',
     'Show values while debugging (turns off the IDE''s value tooltip)',
     'Popup appearance:',
     'Intense',
     'Subtle',
     'Plain',
     'Additional source folders (separated by “;”, including subfolders):',
     'Rebuild index',
     'Delete all index caches and rebuild the index? The first build can take a few minutes.',
     '%d index caches deleted; the index is rebuilt the next time code completion starts.',
     'Index cache could not be deleted: %s',
     '%d index caches deleted; the index is being rebuilt.',
     'IDE',
     'Check now',
     'Rebuilding index: stopping the session, deleting caches …',
     'Cannot rebuild the index right now (still running or dpcc is shutting down).',
     'Log the flow (log file)',
     'Writes every step of Ctrl+click, completion, hover and parameter hints to the diagnostic log next to the ' +
     'plugin, without source code except the word at the position. Takes effect after OK without a restart.',
     'Log file: %s',
     'dpcc: The flow is logged to %s. To turn it off: Tools › Options › ' +
     'Third Party › Code Completion - dpcc, “Log the flow (log file)”.',
     'dpcc: Flow log off.',
     'Off – Delphi works without dpcc',
     'Plugin – Code Insight by dpcc in the editor',
     'Server – dpcc.LspServer.exe as a separate process (default)',
     'Delphi uses its own Code Insight provider (DelphiLSP); dpcc shows no windows and starts no language server.',
     'dpcc shows its own list, tooltip and parameter hint in the editor; its language server runs inside the IDE. ' +
     'In Delphi 13, dpcc becomes the Code Insight provider for this; switching takes effect on OK if the IDE''s ' +
     '“Code Insight Manager” field (Editor › Language, language Delphi) followed in the same dialog, otherwise ' +
     'after a restart. In Delphi 12, DelphiLSP stays the provider (Error Insight, Ctrl+click) and dpcc works ' +
     'beside it.',
     'The same windows as Plugin, but the language server runs as a separate process, dpcc.LspServer.exe, which ' +
     'dpcc starts itself. The index is kept outside the IDE, and a crash of the server does not take the IDE down. ' +
     'For the IDE the same applies as for Plugin. Delphi 13 switches between Plugin and Server on OK at once; in ' +
     'Delphi 12 every change of mode takes effect after a restart.',
     'Not available: dpcc.LspServer.exe was not found (put the EXE from the ZIP next to the plugin or build it ' +
     'yourself).',
     'Program: %s',
     'Open automatically after the dot',
     'Off: the list does not open by itself after “.”; Ctrl+Space still opens it. Takes effect after OK without a ' +
     'restart.',
     'Show reserved words in the list',
     'Keywords such as begin, if or procedure, depending on the position and only after a typed character, never ' +
     'after “.”. Stored as completion.keywords in settings.json; takes effect after OK without a restart, from the ' +
     'next list on.',
     'When you accept a name from a unit that is not in uses yet, dpcc adds the unit there. Off: only the name ' +
     'without a uses entry. Stored as completion.autoUses in settings.json; takes effect after OK without a ' +
     'restart, from the next list on.',
     'Show the IDE''s code templates in the list',
     'Templates such as for, try..finally or case (including your own) appear after a typed character where they ' +
     'fit, never after “.”; accepting inserts them through the IDE, Tab jumps between their points. Templates ' +
     'without a context are left out. dpcc does not change the IDE''s template options (Code Insight). Takes effect ' +
     'after OK without a restart, from the next list on.',
     '“Complete statement” command (Alt+Enter)',
     'Alt+Enter in the editor completes the statement at the cursor: closing brackets, then, do or of, begin … end ' +
     'after a header, the end of an open block or the missing “;”, and moves the cursor to the next line. Everything ' +
     'is one undo step; if the position is not clear, the text stays as it is. Applies in Plugin and Server mode; ' +
     'takes effect after OK without a restart.',
     'Prefill arguments on accept',
     'When a routine is accepted, inserts a placeholder for each parameter, prefilled with a matching local ' +
     'variable, otherwise with the parameter name; Tab jumps to the next one. Only for routines without overloads; ' +
     'parameters with a default value are left out. Takes effect after OK without a restart.',
     'Ctrl+click: help out when the IDE does not jump',
     'In Delphi 12, DelphiLSP stays the provider for Ctrl+click. With this switch dpcc also asks itself on a ' +
     'Ctrl+left click on a word and jumps to the declaration if the IDE has not jumped itself shortly after the ' +
     'click. If the IDE has jumped, dpcc does nothing. Changes no IDE setting; takes effect after OK without a ' +
     'restart.',
     'Never suggest and never add to uses (patterns separated by “;”):',
     'Units and symbols that dpcc never suggests from a unit that is not used and never adds to uses, e.g. ' +
     '“Winapi.*; Vcl.Imaging.pngimage; System.SysUtils.StrToIntDef; *.TFoo”. “*” stands for any number of ' +
     'characters; case does not matter. If the unit is already in uses, nothing changes; members after “.” ' +
     'neither. Stored as completion.exclude in settings.json; takes effect after OK without a restart, from the ' +
     'next list on.',
     'Pressing Ctrl+Space again shows more',
     'A second Ctrl+Space at the same position while the list is open shows more: members that are not visible ' +
     'there (private, protected), marked at the end, and identifiers from all units of the index even without a ' +
     'typed prefix. A third one shows the usual list again. Takes effect after OK without a restart.',
     'Suggest chains for the expected type',
     'At the "more" level, also chains like Customer.Address.City whose result fits the expected type (after ":=", ' +
     'as an argument): at most two dots, a group of their own after the fitting entries, tagged "chain". Stored ' +
     'as completion.chainProposals in settings.json; the server reads the same value.',
     'Filter the list by kind (Ctrl+→ / Ctrl+←)',
     'In the open list, Ctrl+→ cycles through methods, properties, fields/variables/constants, types and back to all ' +
     'entries; Ctrl+← or Ctrl+Shift+→ goes backwards. Groups without matches are skipped; keywords, templates and ' +
     'entries that create code appear under "All" only. The footer names the active filter; closing the list ' +
     'returns to "All". Off: the keys belong to the editor. Takes effect after OK without a restart.',
     'Offer knowledge to other plugins',
     'Other IDE plugins may ask dpcc which units declare an identifier (for example for a fix of "Undeclared ' +
     'identifier"). dpcc only provides this knowledge from its index, no checks and no changes to the source. Off: ' +
     'the question stays unanswered. Takes effect after OK without a restart.'));

{ TDpccSettingsStrings }

class function TDpccSettingsStrings.Text(AId: TDpccSettingsTextId): string;
begin
  Result := cTexts[TDpccStrings.Language, AId];
end;

class function TDpccSettingsStrings.Fmt(AId: TDpccSettingsTextId; const AArgs: array of const): string;
begin
  Result := Format(Text(AId), AArgs);
end;

end.
