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
// samt Hint.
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
    SettingsArgumentPlaceholders, SettingsArgumentPlaceholdersHint);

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
     'dpcc: Der Ablauf wird protokolliert in %s. Ausschalten: Tools › Optionen › Drittanbieter › dpcc, „Ablauf ' +
     'protokollieren (Log)“.',
     'dpcc: Ablaufprotokoll aus.',
     'Aus – Delphi arbeitet ohne dpcc',
     'Plugin – Code Insight von dpcc im Editor',
     'Server – dpcc.LspServer.exe an Stelle von DelphiLSP (Vorgabe)',
     'Delphi nutzt seinen eigenen Code-Insight-Anbieter (DelphiLSP); dpcc zeigt keine Fenster und leitet nichts um.',
     'dpcc zeigt im Editor eigene Liste, Tooltip und Parameter-Hint. In Delphi 13 wird dpcc dafür ' +
     'Code-Insight-Anbieter; der Wechsel wirkt mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE (Editor › ' +
     'Sprache, Sprache Delphi) im selben Dialog mitgegangen ist, sonst nach dem Neustart. In Delphi 12 bleibt ' +
     'DelphiLSP Anbieter (Error Insight, Strg+Klick) und dpcc arbeitet daneben.',
     'Delphi bleibt im LSP-Betrieb und zeigt seine eigenen Fenster; die Antworten liefert dpcc.LspServer.exe statt ' +
     'DelphiLSP.exe. Die Fehlermarkierung der IDE (Error Insight) bleibt leer. dpcc schaltet in den ' +
     'Code-Insight-Optionen der IDE Programmierhilfe, Automatisch aufrufen, Code-Parameter und Symbol-Insight ein ' +
     'und stellt sie beim Verlassen von Server zurück; dort muss man für den Server nichts abschalten. Der Wechsel ' +
     'von oder zu Plugin wirkt in Delphi 13 mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE im selben ' +
     'Dialog mitgegangen ist, sonst nach dem Neustart von Delphi; zwischen Aus und Server beim nächsten Öffnen ' +
     'einer Projektgruppe. Die vier Optionen liest die IDE erst beim nächsten Start von Delphi.',
     'Nicht wählbar: dpcc.LspServer.exe ist nicht installiert (im Setup die Komponente „LSP-Server“ wählen).',
     'Programm: %s',
     'Nach dem Punkt automatisch öffnen',
     'Aus: Nach „.“ öffnet die Liste nicht von selbst; Strg+Leertaste öffnet sie weiter. Wirkt nach OK ohne ' +
     'Neustart.',
     'Reservierte Wörter in der Liste zeigen',
     'Schlüsselwörter wie begin, if oder procedure, passend zur Stelle und erst ab einem getippten Zeichen, nie ' +
     'nach „.“. Im Server-Betrieb zeigt die Liste der IDE sie nur, wenn zusätzlich die IDE-Option „Reservierte ' +
     'Wörter anzeigen“ an ist (dort auch ohne getipptes Zeichen); ist einer der beiden aus, fehlen sie. Liegt als ' +
     'completion.keywords in settings.json; wirkt nach OK ohne Neustart ab der nächsten Liste.',
     'Übernimmt man einen Namen aus einer Unit, die noch nicht im uses steht, trägt dpcc die Unit dort ein. Im ' +
     'Server-Betrieb ist der uses-Eintrag ein eigener Rückgängig-Schritt: Bis zum Stand vor dem Übernehmen sind es ' +
     'drei Schritte, wenn ein Wortanfang getippt war, sonst zwei. Aus: im ' +
     'Plugin-Betrieb nur der Name ohne uses-Eintrag, im Server-Betrieb keine Vorschläge aus nicht eingebundenen ' +
     'Units. Liegt als completion.autoUses in settings.json; wirkt nach OK ohne Neustart ab der nächsten Liste.',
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
     'Parameter mit Vorgabewert bleiben weg. Wirkt nach OK ohne Neustart.'),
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
     'dpcc: The flow is logged to %s. To turn it off: Tools › Options › Third Party › dpcc, “Log the flow (log ' +
     'file)”.',
     'dpcc: Flow log off.',
     'Off – Delphi works without dpcc',
     'Plugin – Code Insight by dpcc in the editor',
     'Server – dpcc.LspServer.exe instead of DelphiLSP (default)',
     'Delphi uses its own Code Insight provider (DelphiLSP); dpcc shows no windows and redirects nothing.',
     'dpcc shows its own list, tooltip and parameter hint in the editor. In Delphi 13, dpcc becomes the Code ' +
     'Insight provider for this; switching takes effect on OK if the IDE''s “Code Insight Manager” field (Editor › ' +
     'Language, language Delphi) followed in the same dialog, otherwise after a restart. In Delphi 12, DelphiLSP ' +
     'stays the provider (Error Insight, Ctrl+click) and dpcc works beside it.',
     'Delphi stays in LSP mode and shows its own windows; the answers come from dpcc.LspServer.exe instead of ' +
     'DelphiLSP.exe. The IDE''s error marks (Error Insight) stay empty. dpcc turns on code completion, auto ' +
     'invoke, code parameters and symbol insight in the IDE''s Code Insight options and restores them when leaving ' +
     'Server; nothing needs to be turned off there for the server. Switching to or from Plugin takes effect on OK in ' +
     'Delphi 13 if the IDE''s “Code Insight Manager” field followed in the same dialog, otherwise after restarting ' +
     'Delphi; between Off and Server the next time a project group is opened. The IDE reads the four options only ' +
     'at the next start of Delphi.',
     'Not available: dpcc.LspServer.exe is not installed (select the component “LSP server” in the setup).',
     'Program: %s',
     'Open automatically after the dot',
     'Off: the list does not open by itself after “.”; Ctrl+Space still opens it. Takes effect after OK without a ' +
     'restart.',
     'Show reserved words in the list',
     'Keywords such as begin, if or procedure, depending on the position and only after a typed character, never ' +
     'after “.”. In Server mode the IDE''s list shows them only if the IDE option “Show reserved words” is on as ' +
     'well (there also without a typed character); if either is off, they are missing. Stored as ' +
     'completion.keywords in settings.json; takes effect after OK without a restart, from the next list on.',
     'When you accept a name from a unit that is not in uses yet, dpcc adds the unit there. In Server mode the uses ' +
     'entry is an undo step of its own: getting back to the state before accepting takes three steps if the start ' +
     'of the word was typed, otherwise two. Off: in Plugin mode only the name without a uses ' +
     'entry, in Server mode no suggestions from units that are not in uses. Stored as completion.autoUses in ' +
     'settings.json; takes effect after OK without a restart, from the next list on.',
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
     'parameters with a default value are left out. Takes effect after OK without a restart.'));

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
