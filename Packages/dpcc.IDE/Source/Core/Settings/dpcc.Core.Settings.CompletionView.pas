unit dpcc.Core.Settings.CompletionView;

// Was Tools › Optionen › Fremdhersteller › dpcc zeigt und was fest verdrahtet ist (seit OPT1), ohne VCL und ohne
// Open Tools API:
// - Es gibt genau eine Seite „dpcc“ ohne Unterseiten, Baum, Suche, Filter und Geändert-Markierung. cPageItems ist ihr
//   Aufbau: Hauptschalter, dann die Abschnitte Vervollständigung, Beim Übernehmen, Parameter-Hint und Tooltip, Index
//   mit zwölf Optionen und zwei Knöpfen; seit IDECHECK zuletzt der Abschnitt IDE mit dem Knopf „Jetzt prüfen“
//   (Statuszeilen zur Betriebsart, keine Einstellung); seit LOOK1 als dreizehnte Option „Darstellung der Popups“
//   (PopupLook) zuletzt im Abschnitt Parameter-Hint und Tooltip; seit LOG1 als vierzehnte Option „Ablauf
//   protokollieren (Log)“ (Diagnose, derselbe Registry-Wert wie das frühere Diagnose = 1) zuletzt im Abschnitt IDE;
//   seit CI-OPT sechzehn Optionen: im Abschnitt Vervollständigung zuerst „Nach dem Punkt automatisch öffnen“
//   (OpenAfterDot) und vor dem Lernen „Reservierte Wörter in der Liste zeigen“ (CompletionKeywords,
//   completion.keywords in settings.json); seit P1 siebzehn Optionen, hinter der Breite „Doku zum gewählten Eintrag
//   neben der Liste zeigen“ (CompletionDocs); seit den IDE-Vorlagen achtzehn Optionen, hinter den reservierten
//   Wörtern „Code-Vorlagen der IDE in der Liste zeigen“ (IdeTemplates, nur Plugin); seit K1 neunzehn Optionen, zuletzt
//   im Abschnitt Vervollständigung (hinter „Verlauf zurücksetzen“) der Schalter für den Befehl „Anweisung
//   vervollständigen“ (StatementCommand, Plugin und Server); seit K2 zwanzig Optionen, im Abschnitt Beim Übernehmen
//   hinter „Klammern bei Methoden ergänzen“ der Schalter „Argumente beim Übernehmen vorbelegen“ (ArgumentPlaceholders,
//   nur Plugin); seit dem Nachhelfen einundzwanzig Optionen, im Abschnitt IDE zwischen „Jetzt prüfen“ und „Ablauf
//   protokollieren“ der Schalter „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (CtrlClickAssist; die Seite
//   zeigt ihn nur, wo dpcc nicht der Code-Insight-Manager ist, also unter Delphi 12);
//   seit T6 zweiundzwanzig Optionen, zuletzt im Abschnitt Beim Übernehmen das Feld „Nie vorschlagen und nie in uses
//   eintragen“ (CompletionExclude, completion.exclude in settings.json);
//   seit K5 dreiundzwanzig Optionen, im Abschnitt Vervollständigung hinter dem Befehl „Anweisung vervollständigen“
//   der Schalter „Weiteres Strg+Leertaste zeigt mehr“ (ListLevels, nur Plugin);
//   seit K7 vierundzwanzig Optionen, darunter eingerückt der Schalter „Ketten zum erwarteten Typ vorschlagen“
//   (ChainProposals, completion.chainProposals in settings.json);
//   seit AF fünfundzwanzig Optionen, dahinter wieder auf der Ebene der übrigen Schalter „Liste nach Art filtern“
//   (KindFilter, nur Plugin);
//   seit dem Wissensdienst sechsundzwanzig Optionen, im Abschnitt IDE zwischen „Strg+Klick: nachhelfen“ und „Ablauf
//   protokollieren“ der Schalter „Wissen für andere Plugins anbieten“ (KnowledgeService).
//   Die Seite (dpcc.UI.Settings.Page) baut genau diese Liste, und TDpccPluginSettings speichert genau diese Optionen;
//   die Tests prüfen beides gegeneinander.
// - TDpccFixedSettings: Optionen, die es seit OPT1 nicht mehr auf der Seite gibt, gelten mit ihrer bisherigen Vorgabe.
//   Seit OPT2 lesen die Stellen, die sie brauchen, die Werte direkt von hier; TDpccPluginSettings hat keine Felder
//   mehr dafür. Abweichende alte Werte in der Registry bleiben liegen und werden nicht gelesen. hints.xmlDocMaxLines
//   bleibt über settings.json einstellbar (TDpccPluginSettings.XmlDocMaxLines, nur gelesen). Die Vorschau im Editor
//   (completion.preview, fest aus) ist samt Code entfallen.
// - Einstellungen des Servers (settings.json, dpcc.json) zeigt dpcc seit S2 nicht.

interface

type
  /// <summary>Abschnitt der Seite „dpcc“: oben der Hauptschalter, darunter die Abschnitte mit Überschrift.</summary>
  TDpccPageSection = (psMaster, psCompletion, psCommit, psHints, psIndex, psIde);

  /// <summary>Art eines Elements der Seite.</summary>
  TDpccPageItemKind = (pkSetting, pkButton);

  /// <summary>Element der Seite „dpcc“ in der Reihenfolge der Anzeige.</summary>
  TDpccPageItem = record
    Section: TDpccPageSection;
    Kind: TDpccPageItemKind;
    /// <summary>pkSetting: Name in TDpccPluginSettings.Load/Save (Registry-Name); pkButton: Kennung des Knopfs
    /// (cPageResetHistory, cPageRebuildIndex).</summary>
    Name: string;
  end;

const
  /// <summary>Kennung des Knopfs „Verlauf zurücksetzen“ (lernende Gewichtung, #418).</summary>
  cPageResetHistory = 'ResetHistory';
  /// <summary>Kennung des Knopfs „Index neu aufbauen“ (S4).</summary>
  cPageRebuildIndex = 'RebuildIndex';
  /// <summary>Kennung des Knopfs „Jetzt prüfen“ im Abschnitt IDE (IDECHECK): Betriebsart und Schalter der IDE.
  /// </summary>
  cPageCheckIde = 'CheckIde';
  /// <summary>Aufbau der Seite „dpcc“ (OPT1): Hauptschalter, dreizehn Optionen in vier Abschnitten (seit LOOK1 mit
  /// „Darstellung der Popups“) und zwei Knöpfe; dazu der Abschnitt IDE mit „Jetzt prüfen“ (IDECHECK) und seit LOG1
  /// „Ablauf protokollieren (Log)“ (Diagnose). ListWidth ist „Breite automatisch“ (0 = automatisch) in der Zeile der
  /// sichtbaren Zeilen. Seit CI-OPT sechzehn Optionen (OpenAfterDot, CompletionKeywords), seit P1 siebzehn
  /// (CompletionDocs), seit den IDE-Vorlagen achtzehn (IdeTemplates), seit K1 neunzehn (StatementCommand), seit K2
  /// zwanzig (ArgumentPlaceholders), seit dem Nachhelfen einundzwanzig (CtrlClickAssist), seit T6 zweiundzwanzig
  /// (CompletionExclude), seit K5 dreiundzwanzig (ListLevels), seit K7 vierundzwanzig (ChainProposals),
  /// seit AF fünfundzwanzig (KindFilter), seit dem Wissensdienst sechsundzwanzig (KnowledgeService).</summary>
  cPageItems: array[0..29] of TDpccPageItem = (
    // Seit Stufe 2 von dpcc.LspServer.exe die Betriebsart (Aus, Plugin, Server) statt des Hauptschalters; der Name
    // ohne Version (TDpccOperatingModes.ValueName('')), gespeichert wird je Version „OperatingMode <Version>“.
    (Section: psMaster; Kind: pkSetting; Name: 'OperatingMode'),
    (Section: psCompletion; Kind: pkSetting; Name: 'OpenAfterDot'),
    (Section: psCompletion; Kind: pkSetting; Name: 'AutoMinChars'),
    (Section: psCompletion; Kind: pkSetting; Name: 'CompletionListMode'),
    (Section: psCompletion; Kind: pkSetting; Name: 'VisibleRows'),
    (Section: psCompletion; Kind: pkSetting; Name: 'ListWidth'),
    // Seit P1: Doku zum gewählten Eintrag neben der Liste.
    (Section: psCompletion; Kind: pkSetting; Name: 'CompletionDocs'),
    (Section: psCompletion; Kind: pkSetting; Name: 'CompletionKeywords'),
    // Seit den IDE-Vorlagen: Code-Vorlagen der IDE als Einträge der Liste (nur Plugin).
    (Section: psCompletion; Kind: pkSetting; Name: 'IdeTemplates'),
    (Section: psCompletion; Kind: pkSetting; Name: 'Learning'),
    (Section: psCompletion; Kind: pkButton; Name: cPageResetHistory),
    // Seit K1: Befehl „Anweisung vervollständigen“ (Plugin und Server).
    (Section: psCompletion; Kind: pkSetting; Name: 'StatementCommand'),
    // Seit K5: Weiteres Strg+Leertaste zeigt mehr (gestufte Liste, nur Plugin).
    (Section: psCompletion; Kind: pkSetting; Name: 'ListLevels'),
    // Seit K7: Kettenvorschläge zum erwarteten Typ auf Stufe 2 (settings.json, der Server sucht sie).
    (Section: psCompletion; Kind: pkSetting; Name: 'ChainProposals'),
    // Seit AF: Art-Filter in der offenen Liste (Strg+→ / Strg+←, nur Plugin).
    (Section: psCompletion; Kind: pkSetting; Name: 'KindFilter'),
    (Section: psCommit; Kind: pkSetting; Name: 'AutoParentheses'),
    // Seit K2: Argumente beim Übernehmen vorbelegen (nur Plugin, braucht die Klammern).
    (Section: psCommit; Kind: pkSetting; Name: 'ArgumentPlaceholders'),
    (Section: psCommit; Kind: pkSetting; Name: 'CommitCharacters'),
    (Section: psCommit; Kind: pkSetting; Name: 'AutoUses'),
    // Seit T6: Ausschlussliste (Plugin und Server, der Server filtert).
    (Section: psCommit; Kind: pkSetting; Name: 'CompletionExclude'),
    (Section: psHints; Kind: pkSetting; Name: 'ParameterHints'),
    (Section: psHints; Kind: pkSetting; Name: 'HoverTooltip'),
    (Section: psHints; Kind: pkSetting; Name: 'DebugHoverValues'),
    (Section: psHints; Kind: pkSetting; Name: 'PopupLook'),
    (Section: psIndex; Kind: pkSetting; Name: 'IndexExtraSourceFolders'),
    (Section: psIndex; Kind: pkButton; Name: cPageRebuildIndex),
    (Section: psIde; Kind: pkButton; Name: cPageCheckIde),
    // Seit dem Nachhelfen: Strg+Klick, wo dpcc nicht der Code-Insight-Manager ist (nur dort sichtbar).
    (Section: psIde; Kind: pkSetting; Name: 'CtrlClickAssist'),
    // Seit dem Wissensdienst: anderen IDE-Plugins Wissen anbieten (Komponente unter Application).
    (Section: psIde; Kind: pkSetting; Name: 'KnowledgeService'),
    (Section: psIde; Kind: pkSetting; Name: 'Diagnose'));

type
  /// <summary>Optionen, die seit OPT1 nicht mehr auf der Seite stehen: Sie gelten fest mit ihrer bisherigen
  /// Vorgabe. Ein abweichender alter Wert in der Registry bleibt liegen und wirkt nicht mehr.</summary>
  TDpccFixedSettings = class
  public const
    /// <summary>Verzögerung bis zum Öffnen der Liste nach „.“ (ARG-046, früher completion.openDelayMs).</summary>
    cOpenDelayMs = 150;
    /// <summary>Favoriten anheften (Strg+D, #458, früher completion.favorites); favorites.json bleibt.</summary>
    cFavorites = True;
    /// <summary>Geerbte Member nachrangig, nach Klasse gruppiert und gedämpft (#419, früher
    /// completion.groupInherited).</summary>
    cGroupInherited = True;
    /// <summary>Zweig varianter Record-Felder zeigen (#846, früher completion.variantBranch).</summary>
    cCompletionVariantBranch = True;
    /// <summary>Listenmodus gilt nur für Mitgliederlisten nach „.“ (#497, früher completion.listMode.scope).
    /// </summary>
    cCompletionListScope = 'members';
    /// <summary>Schreibweise beim Übernehmen korrigieren (#433, früher completion.fixCase).</summary>
    cFixCase = True;
    /// <summary>Platzhalter von Format im Parameter-Hint zuordnen und einfärben (#451, früher
    /// completion.formatPlaceholders).</summary>
    cFormatPlaceholders = True;
  end;

implementation

end.
