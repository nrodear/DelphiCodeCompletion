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
//   nur Plugin).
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
  /// zwanzig (ArgumentPlaceholders).</summary>
  cPageItems: array[0..23] of TDpccPageItem = (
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
    (Section: psCommit; Kind: pkSetting; Name: 'AutoParentheses'),
    // Seit K2: Argumente beim Übernehmen vorbelegen (nur Plugin, braucht die Klammern).
    (Section: psCommit; Kind: pkSetting; Name: 'ArgumentPlaceholders'),
    (Section: psCommit; Kind: pkSetting; Name: 'CommitCharacters'),
    (Section: psCommit; Kind: pkSetting; Name: 'AutoUses'),
    (Section: psHints; Kind: pkSetting; Name: 'ParameterHints'),
    (Section: psHints; Kind: pkSetting; Name: 'HoverTooltip'),
    (Section: psHints; Kind: pkSetting; Name: 'DebugHoverValues'),
    (Section: psHints; Kind: pkSetting; Name: 'PopupLook'),
    (Section: psIndex; Kind: pkSetting; Name: 'IndexExtraSourceFolders'),
    (Section: psIndex; Kind: pkButton; Name: cPageRebuildIndex),
    (Section: psIde; Kind: pkButton; Name: cPageCheckIde),
    (Section: psIde; Kind: pkSetting; Name: 'Diagnose'));

type
  TDpccCompletionView = class
  public
    /// <summary>Namen der Einstellungen auf der Seite in der Reihenfolge von cPageItems (mit Hauptschalter).
    /// </summary>
    class function SettingNames: TArray<string>; static;
    /// <summary>Wirkt die Einstellung AName der Seite auch in der Betriebsart Server, weil dpcc.LspServer.exe sie
    /// aus settings.json liest? Seit S1 „Unit automatisch in uses eintragen“ (AutoUses, completion.autoUses) und
    /// „Reservierte Wörter in der Liste zeigen“ (CompletionKeywords, completion.keywords); seit K1 auch der Schalter
    /// für den Befehl „Anweisung vervollständigen“ (StatementCommand), den das Plugin in beiden Betriebsarten
    /// ausführt. Seit dem 04.12.2026 sperrt die Seite danach nichts mehr: dpcc zeigt in Plugin und Server dieselben
    /// Fenster, alle Optionen sind in beiden bedienbar. Die Frage bleibt nur als Auskunft, was der Server aus
    /// settings.json liest.</summary>
    class function ServerOption(const AName: string): Boolean; static;
  end;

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

{ TDpccCompletionView }

class function TDpccCompletionView.SettingNames: TArray<string>;
var
  mItem: TDpccPageItem;
begin
  Result := nil;
  for mItem in cPageItems do
  begin
    if mItem.Kind = pkSetting then
    begin
      Result := Result + [mItem.Name];
    end;
  end;
end;

class function TDpccCompletionView.ServerOption(const AName: string): Boolean;
begin
  Result := (AName = 'AutoUses') or (AName = 'CompletionKeywords') or (AName = 'StatementCommand');
end;

end.
