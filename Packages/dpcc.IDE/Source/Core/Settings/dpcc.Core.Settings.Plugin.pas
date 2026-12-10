unit dpcc.Core.Settings.Plugin;

// Einstellungen des IDE-Plugins (#227), ohne VCL und ohne Registry: Vorgaben, Grenzen, Lesen und Schreiben über
// einen Speicher. Die IDE-Schicht speichert in HKCU\Software\dpcc\IdePlugin, Tests im Arbeitsspeicher
// (TDpccMemorySettingsStore). Breiten in logischen Pixeln (96 dpi, #412).
// Seit OPT2 steht hier nur noch, was wirkt:
// - Seit Stufe 2 von dpcc.LspServer.exe ist der Hauptschalter die Betriebsart (Mode: Aus, Plugin, Server) je
//   Delphi-Version, gespeichert als Text "OperatingMode <Version>"; Enabled ist nur noch abgeleitet (Mode = Plugin)
//   und der frühere DWORD Enabled nur noch gelesen (Überführung, dpcc.Core.Settings.OperatingMode).
// - Gespeichert (OK auf der Seite „dpcc“, gezogene Breite der Liste): der Hauptschalter und die (seit LOG1) vierzehn
//   Optionen der Seite (cPageItems in dpcc.Core.Settings.CompletionView). index.extraSourceFolders liegt in
//   %APPDATA%\dpcc\settings.json (TDpccRoutedSettingsStore, dpcc.Core.Settings.Scopes), alle übrigen in der Registry.
//   Seit LOOK1 auch die Darstellung der Popups (PopupLook, Text 'intense' | 'subtle' | 'plain', dpcc.Core.Style.Look).
//   Seit LOG1 der Schalter „Ablauf protokollieren (Log)“ als DWORD Diagnose: derselbe Registry-Wert, den der Support
//   bisher von Hand setzte (Diagnose = 1); ein so gesetzter Wert gilt weiter und erscheint auf der Seite angehakt.
// - Nur gelesen, nie geschrieben: hints.xmlDocMaxLines (settings.json; der Server liest dieselbe Datei) und der
//   Support-Schalter LogNames (diagnostics.log.names, Registry-DWORD).
// - Fest verdrahtet und deshalb kein Feld mehr: Verzögerung bis zum Öffnen, Favoriten, geerbte Member gruppieren,
//   Zweig varianter Record-Felder, Geltungsbereich des Listenmodus, Schreibweise korrigieren und Platzhalter im
//   Parameter-Hint (TDpccFixedSettings, dpcc.Core.Settings.CompletionView). Die Vorschau im Editor gibt es nicht mehr.
// Alle übrigen früheren Namen (Reiter Editor, Befehle, Debuggen, Willkommensseite …, Tasten, Modul-Schalter,
// experimentelle Schalter, Einstellungsverlauf) liest und schreibt dpcc nicht mehr; vorhandene Werte bleiben in der
// Registry liegen und wirken nicht.
// Seit CI-OPT zwei Schalter mehr im Abschnitt Vervollständigung (sechzehn Optionen): „Nach dem Punkt automatisch
// öffnen“ (DWORD OpenAfterDot, nur Plugin) und „Reservierte Wörter in der Liste zeigen“ (CompletionKeywords, liegt als
// completion.keywords in settings.json, der Server liest denselben Wert). Ihre Startwerte übernimmt dpcc einmal aus
// den Code-Insight-Optionen der IDE (TDpccIdeStartValues in dpcc.Core.Settings.IdeCheck); was schon übernommen ist,
// halten die Merker „IdeAdopted …“ fest. Sie schreibt nur SaveAdoption, nie Save (sie stehen nicht auf der Seite).
// Seit P1 siebzehn Optionen: „Doku zum gewählten Eintrag neben der Liste zeigen“ (DWORD CompletionDocs, Vorgabe an,
// nur Plugin). Die alten Werte des früheren Detailpanels (PanelWidth, PanelCollapsed) liest dpcc nicht.
// Seit den IDE-Vorlagen achtzehn Optionen: „Code-Vorlagen der IDE in der Liste zeigen“ (DWORD IdeTemplates, Vorgabe
// an, nur Plugin), gespeichert nach den reservierten Wörtern und vor dem Lernen.
// Seit K1 neunzehn Optionen: Befehl „Anweisung vervollständigen“ (DWORD StatementCommand, Vorgabe an, in Plugin und
// Server), gespeichert nach dem Lernen. Einen alten Wert CompleteStatement (früherer Befehl gleichen Namens) liest dpcc
// nicht.
// Seit K2 zwanzig Optionen: „Argumente beim Übernehmen vorbelegen“ (DWORD ArgumentPlaceholders, Vorgabe aus, nur
// Plugin), gespeichert nach „Klammern bei Methoden ergänzen“.
// Seit Auftrag MS, Schritt 3b ein weiterer Merker je Version, den nur SaveAdoption schreibt: „IdeAdopted <Version>
// TooltipMarkers“ (TooltipMarkersAdopted). Er hält fest, dass der Altbestand für Help Insight und ToolTip Watches
// überführt ist (TDpccIdeDpccState.LegacyTooltipPending in dpcc.Core.Settings.IdeCheck); keine Option der Seite.
// Seit dem 04.12.2026 (Betriebsart Server = eigener Prozess statt Umleitung) ebenso „IdeAdopted <Version>
// ServerProcess“ (ServerProcessAdopted): Eine vor diesem Stand gespeicherte Betriebsart Server ist überführt
// (TDpccIdeDpccState.LegacyServerPending).
// Seit dem Nachhelfen einundzwanzig Optionen: „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (DWORD
// CtrlClickAssist, Vorgabe an), gespeichert vor „Ablauf protokollieren“. Sie wirkt nur, wo dpcc nicht der
// Code-Insight-Manager ist (Delphi 12, Betriebsarten Plugin und Server; Regel TDpccAssistJump in
// dpcc.Core.Editor.Navigation); nur dort zeigt die Seite sie.
// Seit T6 zweiundzwanzig Optionen: „Nie vorschlagen und nie in uses eintragen“ (Text CompletionExclude, Muster mit
// „;“ getrennt, Vorgabe leer), gespeichert nach „Unit automatisch in uses eintragen“. Liegt als completion.exclude in
// settings.json; der Server liest denselben Wert und filtert damit seine Liste (Plugin und Server gleich).
// Seit K5 dreiundzwanzig Optionen: „Weiteres Strg+Leertaste zeigt mehr“ (DWORD ListLevels, Vorgabe an, nur Plugin),
// gespeichert nach dem Befehl „Anweisung vervollständigen“.
// Seit K7 vierundzwanzig Optionen: „Ketten zum erwarteten Typ vorschlagen“ (ChainProposals, Vorgabe an), gespeichert
// nach ListLevels. Liegt als completion.chainProposals in settings.json; der Server liest denselben Wert.

interface

uses
  System.Generics.Collections,
  dpcc.Core.Settings.Plugin.Store,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Style.Look;

const
  /// <summary>Wie TDpccListModes.cModeNames (#497); Settings darf Completion nicht einbinden, der Test prüft
  /// Gleichheit.</summary>
  cCompletionListModeNames: array[0..2] of string = ('filter', 'all', 'rest');

type
  /// <summary>Ablage für Einstellungen (dpcc.Core.Settings.Plugin.Store).</summary>
  IDpccSettingsStore = dpcc.Core.Settings.Plugin.Store.IDpccSettingsStore;

  TDpccPluginSettings = record
  private
    /// <summary>Die gespeicherten Werte über AIo, jeder unter seinem Registry-Namen (Schlüssel der Doku dahinter).
    /// </summary>
    procedure Exchange(const AIo: TDpccSettingsExchange);
    function GetEnabled: Boolean;
    procedure SetEnabled(AValue: Boolean);
  public const
    cMinVisibleRows = 5;
    cMaxVisibleRows = 20;
    cMinListWidth = 240;
    cMaxListWidth = 720;
    /// <summary>Zeichen des Bezeichners, ab denen Tippen die Liste öffnet (L5, completion.autoMinChars); 0 = nie.
    /// Wie TDpccAutoOpen.cDefaultMinChars bzw. cMaxMinChars (der Test prüft Gleichheit).</summary>
    cDefaultAutoMinChars = 0;
    cMaxAutoMinChars = 10;
    /// <summary>Wie THintSettings.cMaxXmlDocLines des Servers.</summary>
    cMaxXmlDocLines = 50;
    /// <summary>Registry-Namen der beiden Schalter aus CI-OPT (CompletionKeywords liegt in settings.json).</summary>
    cOpenAfterDotName = 'OpenAfterDot';
    cKeywordsName = 'CompletionKeywords';
    /// <summary>Registry-Name von „Code-Vorlagen der IDE in der Liste zeigen“ (DWORD, nur Plugin).</summary>
    cIdeTemplatesName = 'IdeTemplates';
    /// <summary>Registry-Name des Schalters für den Befehl „Anweisung vervollständigen“ (K1, DWORD). Ein alter Wert
    /// CompleteStatement wird nicht gelesen.</summary>
    cCompleteStatementName = 'StatementCommand';
    /// <summary>Registry-Name von „Argumente beim Übernehmen vorbelegen“ (K2, DWORD, nur Plugin).</summary>
    cArgumentPlaceholdersName = 'ArgumentPlaceholders';
    /// <summary>Registry-Name von „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (DWORD; wirkt nur, wo dpcc
    /// nicht der Code-Insight-Manager ist).</summary>
    cCtrlClickAssistName = 'CtrlClickAssist';
    /// <summary>Name der Ausschlussliste (T6, Text); liegt als completion.exclude in settings.json.</summary>
    cCompletionExcludeName = 'CompletionExclude';
    /// <summary>Registry-Name von „Weiteres Strg+Leertaste zeigt mehr“ (K5, DWORD, nur Plugin).</summary>
    cListLevelsName = 'ListLevels';
    /// <summary>Name von „Ketten zum erwarteten Typ vorschlagen“ (K7); liegt als completion.chainProposals in
    /// settings.json.</summary>
    cChainProposalsName = 'ChainProposals';
    /// <summary>Anfang der Merker „aus der IDE übernommen“ (DWORD 1): "IdeAdopted OpenAfterDot",
    /// "IdeAdopted CompletionKeywords" (je Schalter, für alle Delphi-Versionen) und "IdeAdopted &lt;Version&gt;
    /// IdeFeatures" (je Version: Funktionen der IDE in den Satz von dpcc übernommen).</summary>
    cAdoptedPrefix = 'IdeAdopted ';
    cAdoptedFeatures = 'IdeFeatures';
    /// <summary>"IdeAdopted &lt;Version&gt; TooltipMarkers" (je Version, Schritt 3b): Der Altbestand für Help Insight
    /// und ToolTip Watches (Wert False ohne Merker) ist überführt bzw. es gab keinen (frische Installation).</summary>
    cAdoptedTooltipMarkers = 'TooltipMarkers';
    /// <summary>"IdeAdopted &lt;Version&gt; ServerProcess" (je Version): Eine Betriebsart Server aus der Zeit der
    /// Umleitung von DelphiLSP ist auf die neue Bedeutung überführt bzw. es gab keine (frische Installation).
    /// </summary>
    cAdoptedServerProcess = 'ServerProcess';
  public
    /// <summary>Betriebsart dieser Delphi-Version (Aus, Plugin, Server; dpcc.Core.Settings.OperatingMode), in der
    /// Registry als Text unter "OperatingMode &lt;IdeVersion&gt;". Fehlt er, gilt beim Laden der frühere gemeinsame
    /// DWORD Enabled (0 → Aus, sonst Plugin; ohne Wert Plugin), und ModeFromLegacy ist gesetzt.</summary>
    Mode: TDpccOperatingMode;
    /// <summary>Version der IDE, deren Betriebsart Load und Save lesen bzw. schreiben ("23.0", "37.0"); mit eigenem
    /// Registry-Profil (bds -r) davor das Profil ("dpccSwitchTest 23.0", TDpccCodeInsightKeys.ScopeText), damit es
    /// die Betriebsart des Standardprofils nicht ändert; '' = ohne Version (Tests). Nicht gespeichert; Load lässt sie
    /// stehen.</summary>
    IdeVersion: string;
    /// <summary>Nach Load: Die Betriebsart kam aus dem früheren Enabled (oder der Vorgabe), nicht aus einem eigenen
    /// Wert dieser Version. Nicht gespeichert.</summary>
    ModeFromLegacy: Boolean;
    /// <summary>Nach Load: weder ein eigener Wert dieser Version noch das frühere Enabled, also die Vorgabe nach der
    /// Installation (Plugin). Nicht gespeichert.</summary>
    ModeFromDefault: Boolean;
    /// <summary>Nach „.“ öffnet die Liste von selbst (CI-OPT, DWORD OpenAfterDot); aus: GetCodeInsightType('.')
    /// meldet der IDE keine Code Insight, Strg+Leertaste öffnet weiter. Vorgabe an.</summary>
    OpenAfterDot: Boolean;
    /// <summary>Reservierte Wörter (Schlüsselwörter) in der Liste (CI-OPT, completion.keywords in settings.json);
    /// Vorgabe an.</summary>
    ShowKeywords: Boolean;
    /// <summary>Code-Vorlagen der IDE (Live Templates mit Kontextangabe, samt eigenen des Nutzers) als Einträge der
    /// Liste (DWORD IdeTemplates, nur Plugin); eingesetzt über die IDE. Die Vorlagen-Optionen der IDE (Code Insight)
    /// ändert dpcc nicht. Vorgabe an.</summary>
    IdeTemplates: Boolean;
    /// <summary>Befehl „Anweisung vervollständigen“ (K1, Alt+Eingabe im Editor; DWORD StatementCommand) in den
    /// Betriebsarten Plugin und Server; ändert keine Einstellung der IDE. Vorgabe an.</summary>
    CompleteStatement: Boolean;
    /// <summary>Gestufte Liste (K5, DWORD ListLevels, nur Plugin): Ein weiteres Strg+Leertaste an der Stelle der
    /// offenen Liste zeigt mehr (nicht sichtbare Mitglieder, alle Units des Index), ein drittes wieder die übliche
    /// Liste. Aus: Jedes Strg+Leertaste fragt die übliche Liste neu. Vorgabe an.</summary>
    ListLevels: Boolean;
    /// <summary>Kettenvorschläge auf Stufe 2 der Liste (K7, completion.chainProposals in settings.json): Wo ein Typ
    /// erwartet wird, auch Ketten wie Customer.Address.City, deren Ergebnis passt. Der Server sucht sie (Plugin und
    /// Server gleich); wirkt nur mit ListLevels. Vorgabe an.</summary>
    ChainProposals: Boolean;
    /// <summary>Nach Load: Für OpenAfterDot bzw. completion.keywords stand schon ein Wert im Speicher (dann gilt er,
    /// und die Übernahme aus der IDE liest nichts). Nicht gespeichert.</summary>
    OpenAfterDotStored: Boolean;
    KeywordsStored: Boolean;
    /// <summary>Merker „aus der IDE übernommen“ (nur gelesen; geschrieben von SaveAdoption): die Startwerte von
    /// OpenAfterDot bzw. ShowKeywords (für alle Versionen) und die Funktionen der IDE im Satz von dpcc (je Version
    /// IdeVersion).</summary>
    OpenAfterDotAdopted: Boolean;
    KeywordsAdopted: Boolean;
    IdeFeaturesAdopted: Boolean;
    /// <summary>Merker „Altbestand überführt“ je Version IdeVersion (nur gelesen; geschrieben von SaveAdoption): Für
    /// Help Insight und ToolTip Watches gilt ein Wert False ohne Merker ab jetzt als der des Nutzers
    /// (cAdoptedTooltipMarkers).</summary>
    TooltipMarkersAdopted: Boolean;
    /// <summary>Merker „Betriebsart Server überführt“ je Version IdeVersion (nur gelesen; geschrieben von
    /// SaveAdoption; cAdoptedServerProcess).</summary>
    ServerProcessAdopted: Boolean;
    /// <summary>Beim Tippen eines Bezeichners ohne Punkt davor öffnet die Liste erst ab so vielen Zeichen
    /// (L5, completion.autoMinChars); 0 = Tippen öffnet nie. Strg+Leertaste gilt immer.</summary>
    AutoMinChars: Integer;
    /// <summary>Beim Tippen nur Treffer (filter), alle Einträge mit Treffern oben (all) oder Treffer und darunter
    /// gedämpft der Rest (rest) (completion.listMode, #497).</summary>
    CompletionListMode: string;
    /// <summary>Sichtbare Zeilen der Liste (#413, completion.visibleRows).</summary>
    VisibleRows: Integer;
    /// <summary>Von Hand gezogene Breite der Liste, 0 = automatisch (#416, completion.listWidth).</summary>
    ListWidth: Integer;
    /// <summary>Doku zum gewählten Eintrag neben der Liste (P1, completion.docs).</summary>
    CompletionDocs: Boolean;
    /// <summary>Lernende Gewichtung (#418, completion.learning).</summary>
    Learning: Boolean;
    /// <summary>Klammern beim Übernehmen von Methoden (#430, completion.autoParentheses).</summary>
    AutoParentheses: Boolean;
    /// <summary>Beim Übernehmen einer Routine je Parameter einen Platzhalter einsetzen, vorbelegt mit einer passenden
    /// lokalen Variablen, sonst mit dem Parameternamen (K2, DWORD ArgumentPlaceholders, nur Plugin); braucht
    /// AutoParentheses. Vorgabe aus.</summary>
    ArgumentPlaceholders: Boolean;
    /// <summary>Übernehmen über "(", ";" und "." (#429, completion.commitCharacters).</summary>
    CommitCharacters: Boolean;
    /// <summary>Unit beim Übernehmen automatisch in uses eintragen (#180, completion.autoUses).</summary>
    AutoUses: Boolean;
    /// <summary>completion.exclude (T6): Muster für Units und Symbole, die nie vorgeschlagen und nie in uses
    /// eingetragen werden, durch ";" getrennt (z. B. "Winapi.*; *.TFoo"); Vorgabe leer. Liegt in settings.json, der
    /// Server liest und filtert.</summary>
    CompletionExclude: string;
    /// <summary>Parameter-Hint bei "(" und "," (#436, completion.parameterHints).</summary>
    ParameterHints: Boolean;
    /// <summary>Eigener Tooltip beim Verweilen über Bezeichnern (#442, editor.hoverTooltip).</summary>
    HoverTooltip: Boolean;
    /// <summary>Werte im Tooltip beim Debuggen (#891, debug.hoverValues); hängt nur an dieser Option (und auf der
    /// Seite am eigenen Tooltip), an keinem Modul-Schalter.</summary>
    DebugHoverValues: Boolean;
    /// <summary>Darstellung der Popups (LOOK1, editor.popupLook): intensiv, dezent (Vorgabe) oder unscheinbar. In der
    /// Registry als Text 'intense' | 'subtle' | 'plain' (DpccLookLevelToId); Unbekanntes oder Fehlendes ergibt die
    /// Vorgabe. Gilt für die Fenster von dpcc, nicht für die der IDE.</summary>
    PopupLook: TDpccLookLevel;
    /// <summary>index.extraSourceFolders (L2): zusätzliche Quellordner, durch ";" getrennt; Vorgabe leer. Liegt in
    /// settings.json.</summary>
    IndexExtraSourceFolders: string;
    /// <summary>Nachhelfen beim Strg+Klick (DWORD CtrlClickAssist, nur Registry): Wo dpcc nicht der
    /// Code-Insight-Manager ist (Delphi 12, Betriebsarten Plugin und Server), fragt dpcc beim Strg+Linksklick auf ein
    /// Wort selbst und springt, wenn die IDE es nicht getan hat (TDpccAssistJump). Ändert keine Einstellung der IDE.
    /// Vorgabe an.</summary>
    CtrlClickAssist: Boolean;
    /// <summary>Ablauf protokollieren (LOG1, nur Registry): DWORD Diagnose, Vorgabe aus. Derselbe Wert wie das
    /// früher nur von Hand gesetzte Diagnose = 1 (jeder Wert ungleich 0 gilt als an); schreibt die Kette jeder Aktion
    /// ins Diagnoseprotokoll (dpcc.Core.Diagnostics.Flow).</summary>
    Diagnose: Boolean;
    /// <summary>hints.xmlDocMaxLines: Zeilen des XMLDoc-Texts im Tooltip, 0 = alle. Nur gelesen (settings.json).
    /// </summary>
    XmlDocMaxLines: Integer;
    /// <summary>Namen im Diagnoseprotokoll (#1478, diagnostics.log.names): Registry-Schalter für den Support, nur
    /// gelesen.</summary>
    LogNames: Boolean;
    /// <summary>Früherer Hauptschalter, jetzt abgeleitet: an genau in der Betriebsart Plugin (nur dann arbeiten der
    /// eingebaute Server und die Fenster von dpcc). Setzen auf True wählt Plugin, auf False aus Plugin heraus Aus
    /// (Server bleibt Server).</summary>
    property Enabled: Boolean read GetEnabled write SetEnabled;
    class function Defaults: TDpccPluginSettings; static;
    /// <summary>Werte in ihre Grenzen bringen.</summary>
    procedure Normalize;
    /// <summary>Vorgaben, darüber die gespeicherten und die nur gelesenen Werte aus AStore.</summary>
    procedure Load(const AStore: IDpccSettingsStore);
    /// <summary>Schreibt genau die gespeicherten Werte (StoredNames) nach AStore, sonst nichts.</summary>
    procedure Save(const AStore: IDpccSettingsStore);
    /// <summary>Namen, die Save schreibt, in der Reihenfolge des Schreibens.</summary>
    class function StoredNames: TArray<string>; static;
    /// <summary>Namen, die Load nur liest.</summary>
    class function ReadOnlyNames: TArray<string>; static;
    /// <summary>Name eines Merkers „aus der IDE übernommen“: AName = cOpenAfterDotName, cKeywordsName (für alle
    /// Versionen) bzw. cAdoptedFeatures und cAdoptedTooltipMarkers (je Version AVersion).</summary>
    class function AdoptedName(const AName: string; const AVersion: string = ''): string; static;
    /// <summary>Die übernommenen Startwerte (OpenAfterDot, ShowKeywords) und die gesetzten Merker „IdeAdopted …“
    /// nach AStore; sonst nichts (die übrigen Werte schreibt nur Save mit OK).</summary>
    procedure SaveAdoption(const AStore: IDpccSettingsStore);
  end;

  /// <summary>Einstellungen im Arbeitsspeicher (Tests); Namen ohne Groß-/Kleinschreibung wie in der Registry.
  /// </summary>
  IDpccMemorySettingsStore = interface(IDpccSettingsStore)
    ['{8E1F4C62-3A7D-4B95-9C20-5D6E7F8A1B34}']
    function HasInteger(const AName: string): Boolean;
    /// <summary>Alle Namen in der Reihenfolge des ersten Schreibens.</summary>
    function Names: TArray<string>;
    /// <summary>Wert als Text (Zahl bzw. String) für Vergleiche; '' ohne.</summary>
    function Text(const AName: string): string;
  end;

  TDpccMemorySettingsStore = class(TInterfacedObject, IDpccSettingsStore, IDpccMemorySettingsStore)
  private
    FIntegers: TDictionary<string, Integer>;
    FStrings: TDictionary<string, string>;
    FNames: TList<string>;
    procedure Remember(const AName: string);
  public
    constructor Create;
    destructor Destroy; override;
    function ReadInteger(const AName: string; ADefault: Integer): Integer;
    procedure WriteInteger(const AName: string; AValue: Integer);
    function ReadString(const AName, ADefault: string): string;
    procedure WriteString(const AName, AValue: string);
    function HasInteger(const AName: string): Boolean;
    function Names: TArray<string>;
    function Text(const AName: string): string;
    /// <summary>Speicher mit den Werten, die ASettings.Save schreibt.</summary>
    class function FromSettings(const ASettings: TDpccPluginSettings): IDpccMemorySettingsStore; static;
  end;

implementation

uses
  System.SysUtils,
  System.Math;

{ TDpccPluginSettings }

class function TDpccPluginSettings.Defaults: TDpccPluginSettings;
begin
  Result.Mode := TDpccOperatingModes.cDefault;
  Result.IdeVersion := '';
  Result.ModeFromLegacy := False;
  Result.ModeFromDefault := False;
  Result.OpenAfterDot := True;
  Result.ShowKeywords := True;
  Result.IdeTemplates := True;
  Result.CompleteStatement := True;
  Result.ListLevels := True;
  Result.ChainProposals := True;
  Result.OpenAfterDotStored := False;
  Result.KeywordsStored := False;
  Result.OpenAfterDotAdopted := False;
  Result.KeywordsAdopted := False;
  Result.IdeFeaturesAdopted := False;
  Result.TooltipMarkersAdopted := False;
  Result.ServerProcessAdopted := False;
  Result.AutoMinChars := cDefaultAutoMinChars;
  Result.CompletionListMode := cCompletionListModeNames[0];
  Result.VisibleRows := 9;
  Result.ListWidth := 0;
  Result.CompletionDocs := True;
  Result.Learning := True;
  Result.AutoParentheses := True;
  Result.ArgumentPlaceholders := False;
  Result.CommitCharacters := True;
  Result.AutoUses := True;
  Result.CompletionExclude := '';
  Result.ParameterHints := True;
  Result.HoverTooltip := True;
  Result.DebugHoverValues := True;
  Result.PopupLook := cDpccLookLevelDefault;
  Result.IndexExtraSourceFolders := '';
  Result.CtrlClickAssist := True;
  Result.Diagnose := False;
  Result.XmlDocMaxLines := 0;
  Result.LogNames := False;
end;

procedure TDpccPluginSettings.Normalize;
begin
  AutoMinChars := EnsureRange(AutoMinChars, 0, cMaxAutoMinChars);
  CompletionListMode := Choice(CompletionListMode, cCompletionListModeNames);
  VisibleRows := EnsureRange(VisibleRows, cMinVisibleRows, cMaxVisibleRows);
  if ListWidth <> 0 then
  begin
    ListWidth := EnsureRange(ListWidth, cMinListWidth, cMaxListWidth);
  end;
  XmlDocMaxLines := EnsureRange(XmlDocMaxLines, 0, cMaxXmlDocLines);
  // Nur über eine Typumwandlung außerhalb der Aufzählung möglich: dann die Vorgabe.
  if not InRange(Integer(Ord(PopupLook)), Ord(Low(TDpccLookLevel)), Ord(High(TDpccLookLevel))) then
  begin
    PopupLook := cDpccLookLevelDefault;
  end;
  if not InRange(Integer(Ord(Mode)), Ord(Low(TDpccOperatingMode)), Ord(High(TDpccOperatingMode))) then
  begin
    Mode := TDpccOperatingModes.cDefault;
  end;
end;

function TDpccPluginSettings.GetEnabled: Boolean;
begin
  Result := Mode = TDpccOperatingMode.Plugin;
end;

procedure TDpccPluginSettings.SetEnabled(AValue: Boolean);
begin
  if AValue then
  begin
    Mode := TDpccOperatingMode.Plugin;
  end
  else if Mode = TDpccOperatingMode.Plugin then
  begin
    Mode := TDpccOperatingMode.Off;
  end;
end;

procedure TDpccPluginSettings.Exchange(const AIo: TDpccSettingsExchange);
const
  // Marke „kein Wert“ beim Lesen (kein gültiger Text und keine sinnvolle Zahl).
  cMissingText = #0;
  cMissingNumber = Low(Integer);
var
  mPopupLook, mMode: string;
  mLegacy, mStored: Integer;
begin
  // Betriebsart je Delphi-Version; beim Lesen ohne eigenen Wert die Überführung aus dem früheren Enabled. Enabled
  // selbst schreibt dpcc nicht mehr (andere Versionen ohne eigenen Wert überführen ihn weiter so, wie er war).
  if AIo.Writing then
  begin
    mMode := TDpccOperatingModes.IdOf(Mode);
    AIo.Text(TDpccOperatingModes.ValueName(IdeVersion), mMode); // operatingMode je Version
  end
  else
  begin
    mMode := cMissingText;
    AIo.Text(TDpccOperatingModes.ValueName(IdeVersion), mMode);
    mLegacy := cMissingNumber;
    AIo.Number(TDpccOperatingModes.cLegacyName, mLegacy);
    Mode := TDpccOperatingModes.Resolve(mMode <> cMissingText, mMode, mLegacy <> cMissingNumber, mLegacy,
      ModeFromLegacy);
    ModeFromDefault := ModeFromLegacy and (mLegacy = cMissingNumber);
  end;
  // CI-OPT: Beim Lesen auch, ob ein Wert da war (dann übernimmt dpcc keinen Startwert aus der IDE).
  if AIo.Writing then
  begin
    AIo.Flag(cOpenAfterDotName, OpenAfterDot); // nur Plugin, kein Schlüssel in settings.json
  end
  else
  begin
    mStored := cMissingNumber;
    AIo.Number(cOpenAfterDotName, mStored);
    OpenAfterDotStored := mStored <> cMissingNumber;
    if OpenAfterDotStored then
    begin
      OpenAfterDot := mStored <> 0;
    end;
  end;
  AIo.Number('AutoMinChars', AutoMinChars); // completion.autoMinChars
  AIo.Text('CompletionListMode', CompletionListMode); // completion.listMode
  AIo.Number('VisibleRows', VisibleRows); // completion.visibleRows
  AIo.Number('ListWidth', ListWidth); // completion.listWidth
  AIo.Flag('CompletionDocs', CompletionDocs); // completion.docs
  if AIo.Writing then
  begin
    AIo.Flag(cKeywordsName, ShowKeywords); // completion.keywords (settings.json)
  end
  else
  begin
    mStored := cMissingNumber;
    AIo.Number(cKeywordsName, mStored);
    KeywordsStored := mStored <> cMissingNumber;
    if KeywordsStored then
    begin
      ShowKeywords := mStored <> 0;
    end;
  end;
  AIo.Flag(cIdeTemplatesName, IdeTemplates); // nur Plugin, kein Schlüssel in settings.json
  AIo.Flag('Learning', Learning); // completion.learning
  AIo.Flag(cCompleteStatementName, CompleteStatement); // nur Registry, kein Schlüssel in settings.json
  AIo.Flag(cListLevelsName, ListLevels); // nur Plugin, kein Schlüssel in settings.json
  AIo.Flag(cChainProposalsName, ChainProposals); // completion.chainProposals (K7, settings.json, der Server liest ihn)
  AIo.Flag('AutoParentheses', AutoParentheses); // completion.autoParentheses
  AIo.Flag(cArgumentPlaceholdersName, ArgumentPlaceholders); // nur Plugin, kein Schlüssel in settings.json
  AIo.Flag('CommitCharacters', CommitCharacters); // completion.commitCharacters
  AIo.Flag('AutoUses', AutoUses); // completion.autoUses (seit S1 settings.json, der Server liest denselben Wert)
  AIo.Text(cCompletionExcludeName, CompletionExclude); // completion.exclude (T6, settings.json, der Server filtert)
  AIo.Flag('ParameterHints', ParameterHints); // completion.parameterHints
  AIo.Flag('HoverTooltip', HoverTooltip); // editor.hoverTooltip
  AIo.Flag('DebugHoverValues', DebugHoverValues); // debug.hoverValues
  // Als Text: Schreiben legt die Kennung ab, Lesen wandelt zurück (Unbekanntes = Vorgabe; fehlt der Wert, bleibt die
  // bisherige Kennung, beim Laden also die Vorgabe).
  mPopupLook := DpccLookLevelToId(PopupLook);
  AIo.Text('PopupLook', mPopupLook); // editor.popupLook
  PopupLook := DpccLookLevelFromId(mPopupLook, cDpccLookLevelDefault);
  AIo.Text('IndexExtraSourceFolders', IndexExtraSourceFolders); // index.extraSourceFolders (settings.json)
  AIo.Flag(cCtrlClickAssistName, CtrlClickAssist); // nur Registry, kein Schlüssel in settings.json
  // Zuletzt wie auf der Seite (Abschnitt IDE); derselbe DWORD wie das frühere Diagnose = 1 von Hand.
  AIo.Flag('Diagnose', Diagnose); // nur Registry, kein Schlüssel in settings.json
end;

procedure TDpccPluginSettings.Load(const AStore: IDpccSettingsStore);
var
  mReader: TDpccSettingsExchange;
  mVersion: string;
begin
  // Die Version bestimmt, welche Betriebsart gilt; sie gehört dem Aufrufer und bleibt.
  mVersion := IdeVersion;
  Self := Defaults;
  IdeVersion := mVersion;
  mReader := TDpccSettingsExchange.Reader(AStore);
  Exchange(mReader);
  // Nur gelesen: Save schreibt sie nicht zurück.
  mReader.Number('XmlDocMaxLines', XmlDocMaxLines); // hints.xmlDocMaxLines (settings.json)
  mReader.Flag('LogNames', LogNames); // diagnostics.log.names
  // CI-OPT: Merker der einmaligen Übernahme aus der IDE (schreibt nur SaveAdoption).
  mReader.Flag(AdoptedName(cOpenAfterDotName), OpenAfterDotAdopted);
  mReader.Flag(AdoptedName(cKeywordsName), KeywordsAdopted);
  if IdeVersion <> '' then
  begin
    mReader.Flag(AdoptedName(cAdoptedFeatures, IdeVersion), IdeFeaturesAdopted);
    mReader.Flag(AdoptedName(cAdoptedTooltipMarkers, IdeVersion), TooltipMarkersAdopted);
    mReader.Flag(AdoptedName(cAdoptedServerProcess, IdeVersion), ServerProcessAdopted);
  end;
  Normalize;
end;

procedure TDpccPluginSettings.Save(const AStore: IDpccSettingsStore);
begin
  Normalize;
  Exchange(TDpccSettingsExchange.Writer(AStore));
end;

class function TDpccPluginSettings.AdoptedName(const AName, AVersion: string): string;
begin
  Result := cAdoptedPrefix + AName;
  if AVersion <> '' then
  begin
    Result := cAdoptedPrefix + AVersion + ' ' + AName;
  end;
end;

procedure TDpccPluginSettings.SaveAdoption(const AStore: IDpccSettingsStore);
var
  mWriter: TDpccSettingsExchange;
begin
  Normalize;
  mWriter := TDpccSettingsExchange.Writer(AStore);
  // Wert und Merker zusammen: Ohne Merker liest der nächste Start den Wert erneut aus der IDE.
  if OpenAfterDotAdopted then
  begin
    mWriter.Flag(cOpenAfterDotName, OpenAfterDot);
    mWriter.Flag(AdoptedName(cOpenAfterDotName), OpenAfterDotAdopted);
  end;
  if KeywordsAdopted then
  begin
    mWriter.Flag(cKeywordsName, ShowKeywords);
    mWriter.Flag(AdoptedName(cKeywordsName), KeywordsAdopted);
  end;
  if IdeFeaturesAdopted and (IdeVersion <> '') then
  begin
    mWriter.Flag(AdoptedName(cAdoptedFeatures, IdeVersion), IdeFeaturesAdopted);
  end;
  if TooltipMarkersAdopted and (IdeVersion <> '') then
  begin
    mWriter.Flag(AdoptedName(cAdoptedTooltipMarkers, IdeVersion), TooltipMarkersAdopted);
  end;
  if ServerProcessAdopted and (IdeVersion <> '') then
  begin
    mWriter.Flag(AdoptedName(cAdoptedServerProcess, IdeVersion), ServerProcessAdopted);
  end;
end;

class function TDpccPluginSettings.StoredNames: TArray<string>;
var
  mSettings: TDpccPluginSettings;
begin
  mSettings := Defaults;
  Result := TDpccMemorySettingsStore.FromSettings(mSettings).Names;
end;

class function TDpccPluginSettings.ReadOnlyNames: TArray<string>;
begin
  // Enabled: der frühere Hauptschalter, nur noch Quelle der Überführung der Betriebsart. Die Merker der Übernahme aus
  // der IDE (CI-OPT) schreibt nur SaveAdoption; die Merker je Version ("IdeAdopted <Version> IdeFeatures",
  // "IdeAdopted <Version> TooltipMarkers") hängen an IdeVersion und stehen deshalb nicht in dieser Liste.
  Result := ['XmlDocMaxLines', 'LogNames', TDpccOperatingModes.cLegacyName, AdoptedName(cOpenAfterDotName),
    AdoptedName(cKeywordsName)];
end;

{ TDpccMemorySettingsStore }

constructor TDpccMemorySettingsStore.Create;
begin
  inherited Create;
  FIntegers := TDictionary<string, Integer>.Create;
  FStrings := TDictionary<string, string>.Create;
  FNames := TList<string>.Create;
end;

destructor TDpccMemorySettingsStore.Destroy;
begin
  FNames.Free;
  FStrings.Free;
  FIntegers.Free;
  inherited Destroy;
end;

procedure TDpccMemorySettingsStore.Remember(const AName: string);
begin
  if FNames.IndexOf(AName) < 0 then
  begin
    FNames.Add(AName);
  end;
end;

function TDpccMemorySettingsStore.ReadInteger(const AName: string; ADefault: Integer): Integer;
begin
  if not FIntegers.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := ADefault;
  end;
end;

procedure TDpccMemorySettingsStore.WriteInteger(const AName: string; AValue: Integer);
begin
  FIntegers.AddOrSetValue(LowerCase(AName), AValue);
  Remember(AName);
end;

function TDpccMemorySettingsStore.ReadString(const AName, ADefault: string): string;
begin
  if not FStrings.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := ADefault;
  end;
end;

procedure TDpccMemorySettingsStore.WriteString(const AName, AValue: string);
begin
  FStrings.AddOrSetValue(LowerCase(AName), AValue);
  Remember(AName);
end;

function TDpccMemorySettingsStore.HasInteger(const AName: string): Boolean;
begin
  Result := FIntegers.ContainsKey(LowerCase(AName));
end;

function TDpccMemorySettingsStore.Names: TArray<string>;
begin
  Result := FNames.ToArray;
end;

function TDpccMemorySettingsStore.Text(const AName: string): string;
var
  mValue: Integer;
begin
  if FIntegers.TryGetValue(LowerCase(AName), mValue) then
  begin
    Result := IntToStr(mValue);
  end
  else if not FStrings.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := '';
  end;
end;

class function TDpccMemorySettingsStore.FromSettings(const ASettings: TDpccPluginSettings): IDpccMemorySettingsStore;
var
  mSettings: TDpccPluginSettings;
begin
  Result := TDpccMemorySettingsStore.Create;
  mSettings := ASettings;
  mSettings.Save(Result);
end;

end.
