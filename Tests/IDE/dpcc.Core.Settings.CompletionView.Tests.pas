unit dpcc.Core.Settings.CompletionView.Tests;

// Tests für die Seite „dpcc“ und die Plugin-Einstellungen dahinter (dpcc.Core.Settings.CompletionView,
// dpcc.Core.Settings.Plugin, dpcc.Core.Settings.Scopes).
// Seit OPT1 gibt es eine einzige Seite mit genau zwölf Optionen unter dem Hauptschalter und zwei Knöpfen (cPageItems);
// die übrigen Optionen der früheren Unterseiten sind fest verdrahtet (TDpccFixedSettings).
// Seit OPT2 kennt das Plugin nur noch diese Einstellungen: OK schreibt genau die Werte der Seite (zwölf in die
// Registry, index.extraSourceFolders nach settings.json), hints.xmlDocMaxLines und LogNames werden nur gelesen. Alte
// Registry-Werte (feste Optionen, Modul-Schalter, Tasten, entfernte Reiter) und alte Schlüssel in settings.json
// bleiben liegen, wirken nicht und lösen keine Meldung aus; „Werte beim Debuggen“ hängt an keinem Modul-Schalter.
// Katalog, Suche, Gruppen und Schnellschalter, die die früheren Tests hier prüften, gibt es seit OPT2 nicht mehr.
// Seit LOOK1 dreizehn Optionen: zuletzt im Abschnitt Parameter-Hint und Tooltip „Darstellung der Popups“ (PopupLook,
// in der Registry als Text 'intense' | 'subtle' | 'plain', Vorgabe Dezent); OK schreibt damit dreizehn Werte in die
// Registry.
// Seit LOG1 vierzehn Optionen: zuletzt im Abschnitt IDE (nach „Jetzt prüfen“) „Ablauf protokollieren (Log)“ (DWORD
// Diagnose, derselbe Wert wie das frühere Diagnose = 1); OK schreibt damit vierzehn Werte in die Registry.
// Seit CI-OPT sechzehn Optionen: im Abschnitt Vervollständigung zuerst „Nach dem Punkt automatisch öffnen“ (DWORD
// OpenAfterDot) und vor dem Lernen „Reservierte Wörter in der Liste zeigen“ (CompletionKeywords, umgeleitet nach
// completion.keywords in settings.json); OK schreibt fünfzehn Werte in die Registry und zwei in settings.json. Die
// Merker der Übernahme aus der IDE („IdeAdopted …“) schreibt nur SaveAdoption.
// Seit S1 liegt auch „Unit automatisch in uses eintragen“ als completion.autoUses in settings.json (der Server liest
// sie); OK schreibt vierzehn Werte in die Registry und drei in settings.json.
// Seit den IDE-Vorlagen achtzehn Optionen: hinter den reservierten Wörtern „Code-Vorlagen der IDE in der Liste zeigen“
// (DWORD IdeTemplates, nur Plugin, Vorgabe an); OK schreibt sechzehn Werte in die Registry.
// Seit K1 neunzehn Optionen: zuletzt im Abschnitt Vervollständigung der Schalter für den Befehl „Anweisung
// vervollständigen“ (DWORD StatementCommand, Plugin und Server, Vorgabe an); OK schreibt siebzehn Werte in die
// Registry. Ein alter Wert CompleteStatement (früherer Befehl gleichen Namens) wird nicht gelesen.
// Seit K2 zwanzig Optionen: im Abschnitt Beim Übernehmen hinter „Klammern bei Methoden ergänzen“ der Schalter
// „Argumente beim Übernehmen vorbelegen“ (DWORD ArgumentPlaceholders, nur Plugin, Vorgabe aus); OK schreibt achtzehn
// Werte in die Registry.
// Seit dem Nachhelfen einundzwanzig Optionen: im Abschnitt IDE zwischen „Jetzt prüfen“ und „Ablauf protokollieren“ der
// Schalter „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (DWORD CtrlClickAssist, Vorgabe an); OK schreibt
// neunzehn Werte in die Registry.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccCompletionViewTests = class
  public
    /// <summary>OPT1: Die Seite zeigt genau den Hauptschalter und (seit CI-OPT) sechzehn Optionen in fünf Abschnitten,
    /// dazu drei Knöpfe; gespeichert werden genau diese Optionen (OPT2).</summary>
    [Test]
    procedure PageShowsExactlySixteenOptions;
    /// <summary>OPT2: OK schreibt nur die Werte der Seite: fünfzehn in die Registry, index.extraSourceFolders und
    /// (seit CI-OPT) completion.keywords nach settings.json; keine weiteren Namen und keine weiteren Schlüssel der
    /// Datei.</summary>
    [Test]
    procedure SaveWritesOnlyPageValues;
    /// <summary>CI-OPT: „Nach dem Punkt automatisch öffnen“ (DWORD OpenAfterDot) und „Reservierte Wörter in der Liste
    /// zeigen“ (completion.keywords in settings.json): Vorgaben an, gespeichert und geladen, Weiterleitung nach
    /// settings.json (der Server liest denselben Wert, ein alter Registry-Wert gilt ohne Eintrag in der Datei), ob ein
    /// eigener Wert stand, Reihenfolge beim Speichern; Merker „IdeAdopted …“ nur gelesen.</summary>
    [Test]
    procedure CompletionSwitchesStoredAndRouted;
    /// <summary>IDE-Vorlagen: „Code-Vorlagen der IDE in der Liste zeigen“ (DWORD IdeTemplates, nur Plugin): Vorgabe
    /// an, gespeichert und geladen, ein von Hand gesetzter Registry-Wert gilt, fehlt er, gilt die Vorgabe; nicht nach
    /// settings.json umgeleitet.</summary>
    [Test]
    procedure IdeTemplatesStoredInRegistry;
    /// <summary>K2: „Argumente beim Übernehmen vorbelegen“ (DWORD ArgumentPlaceholders, nur Plugin): Vorgabe aus,
    /// gespeichert und geladen direkt nach AutoParentheses, ein von Hand gesetzter Registry-Wert gilt, fehlt er, gilt
    /// die Vorgabe; nicht nach settings.json umgeleitet.</summary>
    [Test]
    procedure ArgumentPlaceholdersStoredInRegistry;
    /// <summary>K1: Schalter für „Anweisung vervollständigen“ (DWORD StatementCommand): Vorgabe an, gespeichert und
    /// geladen nach dem Lernen, fehlt der Wert, gilt die Vorgabe; nicht nach settings.json umgeleitet.</summary>
    [Test]
    procedure CompleteStatementStoredInRegistry;
    /// <summary>Nachhelfen: „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (DWORD CtrlClickAssist): Vorgabe an,
    /// gespeichert und geladen vor „Ablauf protokollieren“, ein von Hand gesetzter Registry-Wert gilt, fehlt er, gilt
    /// die Vorgabe; nicht nach settings.json umgeleitet.</summary>
    [Test]
    procedure CtrlClickAssistStoredInRegistry;
    /// <summary>Wissensdienst (E6): „Wissen für andere Plugins anbieten“ (DWORD KnowledgeService), Vorgabe an, in
    /// der Registry, vor Diagnose.</summary>
    [Test]
    procedure KnowledgeServiceStoredInRegistry;
    /// <summary>K1: Der alte Wert CompleteStatement (früherer Befehl gleichen Namens in alten Profilen) wird nicht
    /// gelesen: CompleteStatement = 0 lässt den Befehl an, erst StatementCommand = 0 schaltet ihn aus; Save lässt den
    /// alten Wert stehen.</summary>
    [Test]
    procedure OldCompleteStatementValueIgnored;
    /// <summary>S1: „Unit automatisch in uses eintragen“ liegt als completion.autoUses in settings.json (der Server
    /// liest denselben Wert); ohne Eintrag in der Datei gilt der DWORD AutoUses von vorher, und TakeOverLegacy überträgt
    /// ihn einmal in die Datei (nicht bei vorhandenem Eintrag, ohne Registry-Wert oder bei kaputter Datei).</summary>
    [Test]
    procedure AutoUsesRoutedAndTakenOver;
    /// <summary>LOOK1: Darstellung der Popups: Vorgabe Dezent; alle drei Stufen als Text gespeichert und wieder
    /// gelesen; ungültiger, leerer oder fehlender Text ergibt die Vorgabe; gespeichert nach „Werte beim Debuggen“.
    /// </summary>
    [Test]
    procedure PopupLookStoredAsText;
    /// <summary>OPT2: Alte Registry-Werte (feste Optionen, Modul-Schalter, Tasten, entfernte Reiter, Einstellungsverlauf)
    /// werden weder gelesen noch überschrieben noch entfernt.</summary>
    [Test]
    procedure OldRegistryValuesAreIgnored;
    /// <summary>OPT2: „Werte beim Debuggen“ hängt nur an debug.hoverValues, nicht am früheren Modul-Schalter
    /// debug.enabled.</summary>
    [Test]
    procedure DebugValuesIgnoreModuleSwitch;
    /// <summary>OPT2: hints.xmlDocMaxLines (settings.json, sonst ein alter Registry-Wert) und LogNames (Registry) werden
    /// gelesen, aber nie geschrieben.</summary>
    [Test]
    procedure ReadOnlyValuesAreReadNotWritten;
    /// <summary>OPT1: Die festen Werte sind die bisherigen Vorgaben (z. B. 150 ms, Schreibweise an), stehen nicht auf
    /// der Seite und werden nicht gespeichert.</summary>
    [Test]
    procedure FixedSettingsKeepFormerDefaults;
    /// <summary>OPT1: hints.xmlDocExpand (und davor hints.xmlDocFull) wird weder gespeichert noch umgeleitet; alte
    /// Werte in Registry und settings.json lösen keine Meldung aus und ändern nichts.</summary>
    [Test]
    procedure XmlDocExpandIsIgnoredSilently;
    /// <summary>OPT2: Die früher nach settings.json umgeleiteten Schlüssel (Schnellbefehle, Metriken, Architektur,
    /// Tracker, Versionsverwaltung …) schreibt das Plugin nicht mehr; vorhandene Werte bleiben unverändert stehen, und
    /// der Server meldet sie nicht.</summary>
    [Test]
    procedure FormerRoutedKeysStayWithoutWarnings;
    /// <summary>S4: Umfang, Verwendungen und Speichergrenze des Index sind weder gespeichert noch umgeleitet; der
    /// Server nimmt feste Werte, auch wenn settings.json andere enthält.</summary>
    [Test]
    procedure IndexPageAndServerSwitchesAreGone;
    /// <summary>S1 bis S9 und OPT2: Einstellungen entfernter Seiten und Funktionen sind weder gespeichert noch
    /// umgeleitet.</summary>
    [Test]
    procedure FormerSettingsAreNeitherStoredNorRouted;
    /// <summary>Ablageort: usage.json (lernende Gewichtung) liegt nach derselben Regel wie settings.json unter
    /// %APPDATA%\dpcc (TDpccSettingsFiles.DataFile); ohne APPDATA kein Ort.</summary>
    [Test]
    procedure DataFilesShareTheAppDataFolder;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  dpcc.Core.Settings.Plugin,
  dpcc.Tests.Settings,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.Scopes,
  dpcc.Core.Settings.JsonText,
  dpcc.Core.Settings.CompletionView,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Style.Look,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.Parser;

/// <summary>Die Registry-Namen der Seite ohne die nach settings.json umgeleiteten (index.extraSourceFolders, seit
/// CI-OPT completion.keywords).</summary>
function RegistryPageNames: TArray<string>;
var
  mName: string;
  mRouted: TDpccRoutedSetting;
begin
  Result := nil;
  for mName in TDpccCompletionView.SettingNames do
  begin
    if not TDpccSettingsScopes.TryRouted(mName, mRouted) then
    begin
      Result := Result + [mName];
    end;
  end;
end;

/// <summary>Wert unter APath in AText als JSON-Text; '' ohne.</summary>
function JsonAt(const AText, APath: string): string;
var
  mRoot: TJSONObject;
begin
  Result := '';
  mRoot := TDpccJsonText.Parse(AText);
  try
    if mRoot <> nil then
    begin
      Result := TDpccJsonText.ValueAt(mRoot, APath);
    end;
  finally
    mRoot.Free;
  end;
end;

function IssuesText(const AIssues: TArray<TConfigurationIssue>): string;
var
  mIssue: TConfigurationIssue;
begin
  Result := '';
  for mIssue in AIssues do
  begin
    Result := Result + mIssue.Message + '; ';
  end;
end;

{ TDpccCompletionViewTests }

procedure TDpccCompletionViewTests.PageShowsExactlySixteenOptions;
const
  // Erwarteter Aufbau der Seite (Auftrag OPT1): Abschnitt und Element; Knöpfe mit ihrer Kennung.
  // Seit IDECHECK zuletzt der Abschnitt IDE mit „Jetzt prüfen“ (keine Einstellung); seit LOOK1 „Darstellung der
  // Popups“ zuletzt im Abschnitt Parameter-Hint und Tooltip; seit LOG1 „Ablauf protokollieren (Log)“ zuletzt im
  // Abschnitt IDE; seit CI-OPT „Nach dem Punkt automatisch öffnen“ zuerst und „Reservierte Wörter in der Liste
  // zeigen“ vor dem Lernen im Abschnitt Vervollständigung; seit K2 „Argumente beim Übernehmen vorbelegen“ hinter den
  // Klammern; seit T6 die Ausschlussliste zuletzt im Abschnitt Beim Übernehmen; seit K5 „Weiteres Strg+Leertaste
  // zeigt mehr“ zuletzt im Abschnitt Vervollständigung; seit K7 dahinter „Ketten zum erwarteten Typ vorschlagen“;
  // seit AF dahinter „Liste nach Art filtern“ (KindFilter), zuletzt im Abschnitt.
  cSections: array[0..29] of TDpccPageSection = (psMaster, psCompletion, psCompletion, psCompletion, psCompletion,
    psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion,
    psCompletion, psCompletion, psCommit, psCommit, psCommit, psCommit, psCommit, psHints, psHints, psHints, psHints,
    psIndex, psIndex, psIde, psIde, psIde, psIde);
  cNames: array[0..29] of string = ('OperatingMode', 'OpenAfterDot', 'AutoMinChars', 'CompletionListMode',
    'VisibleRows', 'ListWidth', 'CompletionDocs', 'CompletionKeywords', 'IdeTemplates', 'Learning', 'ResetHistory',
    'StatementCommand', 'ListLevels', 'ChainProposals', 'KindFilter', 'AutoParentheses', 'ArgumentPlaceholders',
    'CommitCharacters', 'AutoUses', 'CompletionExclude', 'ParameterHints', 'HoverTooltip', 'DebugHoverValues',
    'PopupLook', 'IndexExtraSourceFolders', 'RebuildIndex', 'CheckIde', 'CtrlClickAssist', 'KnowledgeService',
    'Diagnose');
var
  mIndex, mOptions, mButtons: Integer;
  mName: string;
  mStored: TArray<string>;
begin
  Assert.AreEqual(Integer(Length(cNames)), Integer(Length(cPageItems)), 'Elemente');
  mOptions := 0;
  mButtons := 0;
  for mIndex := 0 to High(cPageItems) do
  begin
    Assert.AreEqual(cNames[mIndex], cPageItems[mIndex].Name, 'Element ' + IntToStr(mIndex));
    Assert.AreEqual(Ord(cSections[mIndex]), Ord(cPageItems[mIndex].Section), cNames[mIndex] + ': Abschnitt');
    if cPageItems[mIndex].Kind = pkButton then
    begin
      Inc(mButtons);
    end
    else if cPageItems[mIndex].Section <> psMaster then
    begin
      Inc(mOptions);
    end;
  end;
  Assert.AreEqual(26, mOptions, 'Optionen unter dem Hauptschalter');
  Assert.AreEqual(3, mButtons, 'Knöpfe');
  Assert.AreEqual(cPageResetHistory, cPageItems[10].Name);
  Assert.AreEqual(cPageRebuildIndex, cPageItems[25].Name);
  Assert.AreEqual(cPageCheckIde, cPageItems[26].Name);
  // LOG1: „Ablauf protokollieren (Log)“ als Einstellung zuletzt im Abschnitt IDE, unter dem Registry-Namen Diagnose.
  Assert.AreEqual('Diagnose', cPageItems[29].Name, 'Ablauf protokollieren');
  Assert.AreEqual(Ord(psIde), Ord(cPageItems[29].Section), 'Diagnose: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[29].Kind), 'Diagnose: Einstellung');
  // Wissensdienst (E6): zwischen Nachhelfen und „Ablauf protokollieren“, unter seinem Registry-Namen.
  Assert.AreEqual(TDpccPluginSettings.cKnowledgeServiceName, cPageItems[28].Name, 'Wissen anbieten');
  Assert.AreEqual(Ord(psIde), Ord(cPageItems[28].Section), 'KnowledgeService: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[28].Kind), 'KnowledgeService: Einstellung');
  // Nachhelfen: zwischen „Jetzt prüfen“ und „Ablauf protokollieren“, unter seinem Registry-Namen.
  Assert.AreEqual(TDpccPluginSettings.cCtrlClickAssistName, cPageItems[27].Name, 'Strg+Klick: nachhelfen');
  Assert.AreEqual(Ord(psIde), Ord(cPageItems[27].Section), 'CtrlClickAssist: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[27].Kind), 'CtrlClickAssist: Einstellung');
  // LOOK1: letzte Option im Abschnitt Parameter-Hint und Tooltip, direkt vor dem Abschnitt Index.
  Assert.AreEqual('PopupLook', cPageItems[23].Name, 'Darstellung der Popups');
  Assert.AreEqual(Ord(psHints), Ord(cPageItems[23].Section), 'PopupLook: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[23].Kind), 'PopupLook: Einstellung');
  Assert.AreEqual(Ord(psIndex), Ord(cPageItems[24].Section), 'danach der Abschnitt Index');
  // T6: Ausschlussliste zuletzt im Abschnitt Beim Übernehmen, hinter „Unit automatisch in uses eintragen“.
  Assert.AreEqual(TDpccPluginSettings.cCompletionExcludeName, cPageItems[19].Name, 'Ausschlussliste');
  Assert.AreEqual(Ord(psCommit), Ord(cPageItems[19].Section), 'CompletionExclude: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[19].Kind), 'CompletionExclude: Einstellung');
  // K2: „Argumente beim Übernehmen vorbelegen“ direkt hinter den Klammern, unter seinem Registry-Namen.
  Assert.AreEqual('AutoParentheses', cPageItems[15].Name, 'Klammern');
  Assert.AreEqual(TDpccPluginSettings.cArgumentPlaceholdersName, cPageItems[16].Name, 'Argumente vorbelegen');
  Assert.AreEqual(Ord(psCommit), Ord(cPageItems[16].Section), 'ArgumentPlaceholders: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[16].Kind), 'ArgumentPlaceholders: Einstellung');
  // K1: der Schalter für „Anweisung vervollständigen“ im Abschnitt Vervollständigung, seit K5 vor der gestuften Liste.
  Assert.AreEqual(TDpccPluginSettings.cCompleteStatementName, cPageItems[11].Name, 'Anweisung vervollständigen');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[11].Kind), 'StatementCommand: Einstellung');
  // K5: „Weiteres Strg+Leertaste zeigt mehr“ zuletzt im Abschnitt Vervollständigung, unter seinem Registry-Namen.
  Assert.AreEqual(TDpccPluginSettings.cListLevelsName, cPageItems[12].Name, 'gestufte Liste');
  Assert.AreEqual(Ord(psCompletion), Ord(cPageItems[12].Section), 'ListLevels: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[12].Kind), 'ListLevels: Einstellung');
  // K7: „Ketten zum erwarteten Typ vorschlagen“ direkt hinter der gestuften Liste, zuletzt im Abschnitt.
  Assert.AreEqual(TDpccPluginSettings.cChainProposalsName, cPageItems[13].Name, 'Kettenvorschläge');
  Assert.AreEqual(Ord(psCompletion), Ord(cPageItems[13].Section), 'ChainProposals: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[13].Kind), 'ChainProposals: Einstellung');
  // AF: „Liste nach Art filtern“ hinter den Kettenvorschlägen, zuletzt im Abschnitt Vervollständigung.
  Assert.AreEqual(TDpccPluginSettings.cKindFilterName, cPageItems[14].Name, 'Art-Filter');
  Assert.AreEqual(Ord(psCompletion), Ord(cPageItems[14].Section), 'KindFilter: Abschnitt');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[14].Kind), 'KindFilter: Einstellung');
  Assert.AreEqual(Ord(psCommit), Ord(cPageItems[15].Section), 'danach der Abschnitt Beim Übernehmen');
  // CI-OPT: die beiden Schalter im Abschnitt Vervollständigung, unter ihren Registry-Namen.
  Assert.AreEqual(TDpccPluginSettings.cOpenAfterDotName, cPageItems[1].Name, 'Nach dem Punkt');
  Assert.AreEqual(TDpccPluginSettings.cKeywordsName, cPageItems[7].Name, 'Reservierte Wörter');
  // IDE-Vorlagen: direkt hinter den reservierten Wörtern, unter ihrem Registry-Namen.
  Assert.AreEqual(TDpccPluginSettings.cIdeTemplatesName, cPageItems[8].Name, 'Code-Vorlagen der IDE');
  Assert.AreEqual(Ord(pkSetting), Ord(cPageItems[8].Kind), 'IdeTemplates: Einstellung');
  Assert.AreEqual(27, Integer(Length(TDpccCompletionView.SettingNames)), 'Einstellungen samt Hauptschalter');
  // Gespeichert werden genau die Einstellungen der Seite, jede einmal.
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual(27, Integer(Length(mStored)), 'gespeicherte Namen: ' + string.Join(', ', mStored));
  for mName in TDpccCompletionView.SettingNames do
  begin
    Assert.IsTrue(MatchText(mName, mStored), mName + ' gespeichert');
  end;
  for mName in mStored do
  begin
    Assert.IsTrue(MatchText(mName, TDpccCompletionView.SettingNames), mName + ' auf der Seite');
  end;
  // Die nur gelesenen stehen nicht auf der Seite.
  for mName in TDpccPluginSettings.ReadOnlyNames do
  begin
    Assert.IsFalse(MatchText(mName, TDpccCompletionView.SettingNames), mName + ' auf der Seite');
    Assert.IsFalse(MatchText(mName, mStored), mName + ' gespeichert');
  end;
end;

procedure TDpccCompletionViewTests.SaveWritesOnlyPageValues;
const
  // Eine settings.json mit Server-Schlüsseln, die das Plugin nicht kennt (Kommentar und Reihenfolge bleiben).
  cBefore = '{' + #13#10 + '  // eigene Notiz' + #13#10 + '  "language": "de",' + #13#10 +
    '  "completion": {"keywords": true}' + #13#10 + '}';
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings: TDpccPluginSettings;
  mName: string;
  mRoot: TJSONObject;
begin
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.VisibleRows := 12;
  mSettings.IndexExtraSourceFolders := 'C:\A;C:\B';
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, cBefore);
  mStore := mRouted;
  mSettings.Save(mStore);
  // Registry: genau die zwanzig Werte der Seite (Hauptschalter und neunzehn Optionen samt PopupLook seit LOOK1,
  // Diagnose seit LOG1, OpenAfterDot seit CI-OPT, CompletionDocs seit P1, IdeTemplates seit den IDE-Vorlagen,
  // StatementCommand seit K1, ArgumentPlaceholders seit K2, CtrlClickAssist seit dem Nachhelfen und ListLevels seit
  // K5, seit AF KindFilter, seit dem Wissensdienst KnowledgeService; Quellordner, reservierte Wörter, seit S1 AutoUses, seit T6 die Ausschlussliste und seit K7
  // die Kettenvorschläge liegen in der Datei).
  Assert.AreEqual(22, Integer(Length(mRegistry.Names)), 'Registry: ' + string.Join(', ', mRegistry.Names));
  for mName in RegistryPageNames do
  begin
    Assert.IsTrue(MatchText(mName, mRegistry.Names), mName + ' in der Registry');
  end;
  Assert.IsFalse(MatchText('IndexExtraSourceFolders', mRegistry.Names), 'Quellordner in der Registry');
  Assert.IsFalse(MatchText(TDpccPluginSettings.cKeywordsName, mRegistry.Names), 'reservierte Wörter in der Registry');
  Assert.IsFalse(MatchText('AutoUses', mRegistry.Names), 'AutoUses in der Registry');
  Assert.IsFalse(MatchText(TDpccPluginSettings.cCompletionExcludeName, mRegistry.Names),
    'Ausschlussliste in der Registry');
  Assert.AreEqual('12', mRegistry.Text('VisibleRows'), 'VisibleRows');
  // settings.json: nur index.extraSourceFolders und completion.keywords (Vorgabe an, wie es schon stand); das Übrige
  // bleibt, wie es war.
  Assert.AreEqual('"C:\\A;C:\\B"', JsonAt(mRouted.Text, 'index.extraSourceFolders'), 'Quellordner');
  Assert.IsTrue(ContainsText(mRouted.Text, '// eigene Notiz'), 'Kommentar bleibt');
  Assert.AreEqual('"de"', JsonAt(mRouted.Text, 'language'), 'language bleibt');
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.keywords'), 'completion.keywords von der Seite');
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.autoUses'), 'completion.autoUses von der Seite (S1)');
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.chainProposals'), 'completion.chainProposals (K7)');
  Assert.IsFalse(MatchText(TDpccPluginSettings.cChainProposalsName, mRegistry.Names), 'Ketten in der Registry');
  mRoot := TDpccJsonText.Parse(mRouted.Text);
  try
    Assert.IsTrue(mRoot <> nil, 'gültiges JSON');
    Assert.AreEqual(3, mRoot.Count, 'Schlüssel der Wurzel: ' + mRouted.Text);
    for mName in ['hints', 'experimental', 'metrics', 'slashCommands', 'codeLens', 'compiler', 'architecture',
      'query', 'ruleChecks', 'hotspots', 'references', 'navigation', 'tests', 'issues', 'vcs'] do
    begin
      Assert.IsTrue(mRoot.GetValue(mName) = nil, mName + ' geschrieben');
    end;
  finally
    mRoot.Free;
  end;
end;

procedure TDpccCompletionViewTests.PopupLookStoredAsText;
const
  // Kennungen in der Registry (Auftrag LOOK1), in der Reihenfolge von TDpccLookLevel.
  cIds: array[TDpccLookLevel] of string = ('intense', 'subtle', 'plain');
var
  mLevel: TDpccLookLevel;
  mSettings, mLoaded: TDpccPluginSettings;
  mStore: IDpccMemorySettingsStore;
  mStored: TArray<string>;
  mIndex: Integer;
  mText: string;
begin
  // Vorgabe: Dezent, auch beim Laden aus einem leeren Speicher.
  Assert.AreEqual(Ord(TDpccLookLevel.Subtle), Ord(cDpccLookLevelDefault), 'Vorgabe der Stufen');
  Assert.AreEqual(Ord(TDpccLookLevel.Subtle), Ord(TDpccPluginSettings.Defaults.PopupLook), 'Vorgabe');
  mStore := TDpccMemorySettingsStore.Create;
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.PopupLook := TDpccLookLevel.Plain;
  mLoaded.Load(mStore);
  Assert.AreEqual(Ord(TDpccLookLevel.Subtle), Ord(mLoaded.PopupLook), 'fehlender Wert');
  // Jede Stufe als Text unter PopupLook (kein DWORD) gespeichert und als dieselbe Stufe zurückgelesen.
  for mLevel := Low(TDpccLookLevel) to High(TDpccLookLevel) do
  begin
    Assert.AreEqual(cIds[mLevel], DpccLookLevelToId(mLevel), 'Kennung ' + cIds[mLevel]);
    mSettings := TDpccPluginSettings.Defaults;
    mSettings.PopupLook := mLevel;
    mStore := TDpccMemorySettingsStore.FromSettings(mSettings);
    Assert.AreEqual(cIds[mLevel], mStore.Text('PopupLook'), 'gespeichert ' + cIds[mLevel]);
    Assert.IsFalse(mStore.HasInteger('PopupLook'), cIds[mLevel] + ': kein DWORD');
    mLoaded := TDpccPluginSettings.Defaults;
    mLoaded.Load(mStore);
    Assert.AreEqual(Ord(mLevel), Ord(mLoaded.PopupLook), 'gelesen ' + cIds[mLevel]);
    // Von Hand in die Registry geschrieben: gilt ebenso.
    mStore := TDpccMemorySettingsStore.Create;
    mStore.WriteString('PopupLook', cIds[mLevel]);
    mLoaded.Load(mStore);
    Assert.AreEqual(Ord(mLevel), Ord(mLoaded.PopupLook), 'von Hand ' + cIds[mLevel]);
  end;
  // Ungültiger oder leerer Text: die Vorgabe; die übrigen Werte gelten, und Speichern schreibt die Vorgabe zurück.
  for mText in ['bunt', '', 'dezent', '2'] do
  begin
    mStore := TDpccMemorySettingsStore.Create;
    mStore.WriteString('PopupLook', mText);
    mStore.WriteInteger('VisibleRows', 12);
    mLoaded := TDpccPluginSettings.Defaults;
    mLoaded.PopupLook := TDpccLookLevel.Intense;
    mLoaded.Load(mStore);
    Assert.AreEqual(Ord(cDpccLookLevelDefault), Ord(mLoaded.PopupLook), 'ungültig: "' + mText + '"');
    Assert.AreEqual(12, mLoaded.VisibleRows, 'übrige Werte gelten bei "' + mText + '"');
    mLoaded.Save(mStore);
    Assert.AreEqual('subtle', mStore.Text('PopupLook'), 'zurückgeschrieben bei "' + mText + '"');
  end;
  // Ein DWORD unter dem Namen ist kein Text: wie fehlend.
  mStore := TDpccMemorySettingsStore.Create;
  mStore.WriteInteger('PopupLook', 0);
  mLoaded.Load(mStore);
  Assert.AreEqual(Ord(cDpccLookLevelDefault), Ord(mLoaded.PopupLook), 'DWORD');
  // Gespeichert in der Reihenfolge der Seite: direkt nach „Werte beim Debuggen“, vor den Quellordnern.
  mStored := TDpccPluginSettings.StoredNames;
  mIndex := IndexText('PopupLook', mStored);
  Assert.IsTrue((mIndex > 0) and (mIndex < High(mStored)), 'PopupLook gespeichert: ' + string.Join(', ', mStored));
  Assert.AreEqual('DebugHoverValues', mStored[mIndex - 1], 'davor');
  Assert.AreEqual('IndexExtraSourceFolders', mStored[mIndex + 1], 'danach');
end;

procedure TDpccCompletionViewTests.OldRegistryValuesAreIgnored;
const
  // Frühere Registry-Namen mit Werten abweichend von der Vorgabe: feste Optionen (OPT1), Modul-Schalter, Tasten,
  // experimentelle Schalter, Einstellungsverlauf, umbenannte Tracker-Namen, entfernte Reiter.
  cOldIntegers: array[0..15] of string = ('OpenDelayMs', 'Favorites', 'GroupInherited', 'CompletionVariantBranch',
    'Preview', 'FixCase', 'FormatPlaceholders', 'DebugEnabled', 'ExperimentalEnabled', 'CompletionKey',
    'SignatureKeyPriority', 'QuickToggleKey', 'SafeKeepSettingsHistory', 'RecursionMarkers', 'Problems',
    'BookmarksNamed');
  cOldStrings: array[0..3] of string = ('CompletionListScope', 'WelcomePageIssuesTracker', 'IssuesQuery',
    'InlineDiagnostics');
var
  mStore, mSaved: IDpccMemorySettingsStore;
  mSettings: TDpccPluginSettings;
  mName: string;
begin
  mStore := TDpccMemorySettingsStore.Create;
  for mName in cOldIntegers do
  begin
    mStore.WriteInteger(mName, 7);
  end;
  for mName in cOldStrings do
  begin
    mStore.WriteString(mName, 'alt');
  end;
  // Dazu Werte der Seite: Die gelten.
  mStore.WriteInteger('VisibleRows', 14);
  mStore.WriteInteger('AutoMinChars', 3);
  mStore.WriteInteger('Learning', 0);
  mSettings.Load(mStore);
  Assert.AreEqual(14, mSettings.VisibleRows, 'VisibleRows');
  Assert.AreEqual(3, mSettings.AutoMinChars, 'AutoMinChars');
  Assert.IsFalse(mSettings.Learning, 'Learning');
  // Betriebsart ohne Wert: die Vorgabe nach der Installation (Server).
  Assert.IsTrue((mSettings.Mode = TDpccOperatingModes.cDefault) and mSettings.HoverTooltip and
    mSettings.DebugHoverValues, 'übrige Vorgaben');
  // Gespeichert in denselben Speicher: Die alten Werte bleiben, wie sie waren; geschrieben wird nur die Seite.
  mSettings.Save(mStore);
  for mName in cOldIntegers do
  begin
    Assert.AreEqual('7', mStore.Text(mName), mName + ' bleibt liegen');
  end;
  for mName in cOldStrings do
  begin
    Assert.AreEqual('alt', mStore.Text(mName), mName + ' bleibt liegen');
  end;
  Assert.AreEqual(Integer(Length(cOldIntegers) + Length(cOldStrings) + 27), Integer(Length(mStore.Names)),
    'nur die Seite dazu');
  // In einen leeren Speicher: keiner der alten Namen.
  mSaved := TDpccMemorySettingsStore.FromSettings(mSettings);
  for mName in cOldIntegers do
  begin
    Assert.IsFalse(MatchText(mName, mSaved.Names), mName + ' gespeichert');
  end;
  for mName in cOldStrings do
  begin
    Assert.IsFalse(MatchText(mName, mSaved.Names), mName + ' gespeichert');
  end;
end;

procedure TDpccCompletionViewTests.DebugValuesIgnoreModuleSwitch;
var
  mStore: IDpccMemorySettingsStore;
  mSettings: TDpccPluginSettings;
begin
  // Früher schaltete der versteckte Modul-Schalter debug.enabled (DebugEnabled = 0) die Werte beim Debuggen mit ab.
  mStore := TDpccMemorySettingsStore.Create;
  mStore.WriteInteger('DebugEnabled', 0);
  mStore.WriteInteger('DebugHoverValues', 1);
  mSettings.Load(mStore);
  Assert.IsTrue(mSettings.DebugHoverValues, 'an trotz DebugEnabled = 0');
  // Und umgekehrt: Die eigene Option schaltet ab, gleich was der frühere Schalter sagt.
  mStore.WriteInteger('DebugEnabled', 1);
  mStore.WriteInteger('DebugHoverValues', 0);
  mSettings.Load(mStore);
  Assert.IsFalse(mSettings.DebugHoverValues, 'aus mit eigener Option');
  Assert.IsTrue(mSettings.HoverTooltip, 'Tooltip unberührt');
  Assert.IsFalse(MatchText('DebugEnabled', TDpccPluginSettings.StoredNames), 'Modul-Schalter gespeichert');
end;

procedure TDpccCompletionViewTests.ReadOnlyValuesAreReadNotWritten;
var
  mRegistry, mSaved: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mText: string;
begin
  Assert.IsTrue(TDpccSettingsScopes.TryRouted('XmlDocMaxLines', mSetting), 'XmlDocMaxLines umgeleitet');
  Assert.IsTrue(mSetting.ReadOnly, 'nur gelesen');
  Assert.IsFalse(TDpccSettingsScopes.TryRouted('LogNames', mSetting), 'LogNames umgeleitet');
  // Aus settings.json gelesen.
  mText := '{"hints": {"xmlDocMaxLines": 7}}';
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('LogNames', 1);
  mRegistry.WriteInteger('XmlDocMaxLines', 3);
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, mText);
  mStore := mRouted;
  mSettings.Load(mStore);
  Assert.AreEqual(7, mSettings.XmlDocMaxLines, 'aus settings.json');
  Assert.IsTrue(mSettings.LogNames, 'LogNames aus der Registry');
  // Gespeichert: weder in die Datei noch in die Registry, auch nicht geändert.
  mSettings.XmlDocMaxLines := 9;
  mSettings.LogNames := False;
  mSettings.Save(mStore);
  Assert.AreEqual('7', JsonAt(mRouted.Text, 'hints.xmlDocMaxLines'), 'Datei unverändert');
  Assert.AreEqual('1', mRegistry.Text('LogNames'), 'LogNames unverändert');
  Assert.AreEqual('3', mRegistry.Text('XmlDocMaxLines'), 'alter Registry-Wert unverändert');
  mStore.WriteInteger('XmlDocMaxLines', 5);
  Assert.AreEqual('7', JsonAt(mRouted.Text, 'hints.xmlDocMaxLines'), 'auch direkt nicht geschrieben');
  Assert.AreEqual('3', mRegistry.Text('XmlDocMaxLines'), 'auch nicht in die Registry');
  // Ohne Wert in settings.json gilt ein alter Registry-Wert, ohne beides die Vorgabe 0.
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '');
  mStore := mRouted;
  mSettings.Load(mStore);
  Assert.AreEqual(3, mSettings.XmlDocMaxLines, 'alter Registry-Wert');
  mSaved := TDpccMemorySettingsStore.Create;
  mSettings.Load(mSaved);
  Assert.AreEqual(0, mSettings.XmlDocMaxLines, 'Vorgabe');
  Assert.IsFalse(mSettings.LogNames, 'Vorgabe LogNames');
  // In einen leeren Speicher: keiner der beiden Namen.
  mSaved := TDpccMemorySettingsStore.FromSettings(mSettings);
  Assert.IsFalse(MatchText('XmlDocMaxLines', mSaved.Names), 'XmlDocMaxLines gespeichert');
  Assert.IsFalse(MatchText('LogNames', mSaved.Names), 'LogNames gespeichert');
end;

procedure TDpccCompletionViewTests.FixedSettingsKeepFormerDefaults;
const
  cFixedNames: array[0..7] of string = ('OpenDelayMs', 'Favorites', 'GroupInherited', 'CompletionVariantBranch',
    'CompletionListScope', 'Preview', 'FixCase', 'FormatPlaceholders');
var
  mName: string;
  mMode: TDpccListMode;
begin
  // Die festen Werte sind die bisherigen Vorgaben.
  Assert.AreEqual(150, Integer(TDpccFixedSettings.cOpenDelayMs), 'OpenDelayMs');
  Assert.IsTrue(TDpccFixedSettings.cFavorites, 'Favorites an');
  Assert.IsTrue(TDpccFixedSettings.cGroupInherited, 'GroupInherited an');
  Assert.IsTrue(TDpccFixedSettings.cCompletionVariantBranch, 'CompletionVariantBranch an');
  Assert.AreEqual('members', TDpccFixedSettings.cCompletionListScope, 'CompletionListScope');
  Assert.AreEqual(TDpccListModes.cScopeNames[Low(TDpccListScope)], TDpccFixedSettings.cCompletionListScope,
    'Scope = erster Wert der Liste');
  Assert.IsTrue(TDpccFixedSettings.cFixCase, 'FixCase an');
  Assert.IsTrue(TDpccFixedSettings.cFormatPlaceholders, 'FormatPlaceholders an');
  // Die Namen des Listenmodus gleichen denen der Vervollständigung.
  for mMode := Low(TDpccListMode) to High(TDpccListMode) do
  begin
    Assert.AreEqual(TDpccListModes.cModeNames[mMode], cCompletionListModeNames[Ord(mMode)], 'Listenmodus');
  end;
  // Keine feste Einstellung steht auf der Seite oder wird gespeichert.
  for mName in cFixedNames do
  begin
    Assert.IsFalse(MatchText(mName, TDpccCompletionView.SettingNames), mName + ' auf der Seite');
    Assert.IsFalse(MatchText(mName, TDpccPluginSettings.StoredNames), mName + ' gespeichert');
  end;
end;

procedure TDpccCompletionViewTests.XmlDocExpandIsIgnoredSilently;
var
  mStore, mSaved: IDpccMemorySettingsStore;
  mSettings: TDpccPluginSettings;
  mRouted: TDpccRoutedSetting;
  mServer: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  // Plugin: ein alter Registry-Wert wird weder gelesen noch zurückgeschrieben; die übrigen Werte gelten.
  mStore := TDpccMemorySettingsStore.FromSettings(TDpccPluginSettings.Defaults);
  mStore.WriteString('XmlDocExpand', 'expanded');
  mStore.WriteInteger('XmlDocFull', 1);
  mStore.WriteInteger('XmlDocMaxLines', 7);
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.Load(mStore);
  Assert.AreEqual(7, mSettings.XmlDocMaxLines, 'XmlDocMaxLines gelesen');
  mSaved := TDpccMemorySettingsStore.FromSettings(mSettings);
  Assert.IsFalse(MatchText('XmlDocExpand', mSaved.Names), 'XmlDocExpand gespeichert');
  Assert.IsFalse(MatchText('XmlDocFull', mSaved.Names), 'XmlDocFull gespeichert');
  Assert.IsFalse(TDpccSettingsScopes.TryRouted('XmlDocExpand', mRouted), 'XmlDocExpand umgeleitet');
  Assert.IsFalse(TDpccSettingsScopes.TryRouted('XmlDocFull', mRouted), 'XmlDocFull umgeleitet');
  Assert.IsTrue(TDpccSettingsScopes.TryRouted('XmlDocMaxLines', mRouted), 'XmlDocMaxLines umgeleitet');
  Assert.AreEqual('hints.xmlDocMaxLines', mRouted.Path);
  // Server: alte Werte in settings.json ohne Meldung, auch ungültige; xmlDocMaxLines wirkt weiter.
  mServer := TConfigurationParser.Parse('{"hints": {"xmlDocExpand": "expanded", "xmlDocFull": true, ' +
    '"xmlDocMaxLines": 7}}', mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen: ' + IssuesText(mIssues));
  Assert.AreEqual(7, mServer.Hints.XmlDocMaxLines, 'xmlDocMaxLines');
  TConfigurationParser.Parse('{"hints": {"xmlDocExpand": 3, "xmlDocFull": "ja"}}', mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen bei ungültigen alten Werten: ' + IssuesText(mIssues));
  // Unbekanntes in hints meldet der Server weiter.
  TConfigurationParser.Parse('{"hints": {"xmlDocExpandX": "expanded"}}', mIssues);
  Assert.AreEqual(1, Integer(Length(mIssues)), 'unbekannter Schlüssel');
end;

procedure TDpccCompletionViewTests.FormerRoutedKeysStayWithoutWarnings;
const
  // Was das Plugin bis OPT2 bei jedem OK nach settings.json schrieb (mit seinen Vorgaben), dazu xmlDocMaxLines.
  cFormer = '{"hints": {"xmlDocMaxLines": 0}, "slashCommands": {"enabled": true}, "codeLens": {"metrics": true}, ' +
    '"metrics": true, "experimental": {"enabled": false}, "compiler": {"onSave": false}, ' +
    '"architecture": {"enabled": true, "scope": "projectGroup", "includeLibraryUnits": false, "centralUnits": 15}, ' +
    '"query": {"enabled": true}, "ruleChecks": {"enabled": true}, ' +
    '"hotspots": {"enabled": true, "months": 12, "coupling": {"minCommits": 5}}, ' +
    '"references": {"inferred": true, "textMatches": false}, ' +
    '"navigation": {"symbolPath": true, "impact": true, "impactDepth": 2}, ' +
    '"tests": {"affected": true, "affectedDepth": 3}, ' +
    '"issues": {"connections": [], "projects": [], "queries": []}, ' +
    '"vcs": {"provider": "auto", "git": {"path": ""}, "svn": {"path": ""}, "timeoutSeconds": 15, "projects": []}, ' +
    '"index": {"extraSourceFolders": "C:\\A"}}';
  cPaths: array[0..14] of string = ('slashCommands.enabled', 'codeLens.metrics', 'metrics', 'experimental.enabled',
    'compiler.onSave', 'architecture.enabled', 'architecture.scope', 'query.enabled', 'ruleChecks.enabled',
    'hotspots.months', 'references.inferred', 'navigation.impactDepth', 'tests.affected', 'issues.connections',
    'vcs.provider');
var
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mPath: string;
  mIssues: TArray<TConfigurationIssue>;
begin
  // Umgeleitet sind nur noch die Werte der Seite (seit CI-OPT auch completion.keywords, seit S1 completion.autoUses,
  // seit T6 completion.exclude, seit K7 completion.chainProposals) bzw. des Tooltips.
  Assert.AreEqual(6, Integer(Length(TDpccSettingsScopes.Routed)), 'umgeleitete Werte');
  for mSetting in TDpccSettingsScopes.Routed do
  begin
    Assert.IsTrue(MatchText(mSetting.Path, ['hints.xmlDocMaxLines', 'index.extraSourceFolders',
      'completion.keywords', 'completion.autoUses', 'completion.exclude', 'completion.chainProposals']),
      mSetting.Path);
  end;
  for mPath in ['SlashCommands', 'CodeLensMetrics', 'Metrics', 'ExperimentalEnabled', 'CompileOnSave',
    'ArchitectureEnabled', 'QueryEnabled', 'RuleChecksEnabled', 'HotspotsEnabled', 'ReferencesInferred', 'SymbolPath',
    'Impact', 'TestsAffected', 'IssuesConnections', 'VcsProvider', 'VcsProjects'] do
  begin
    Assert.IsFalse(TDpccSettingsScopes.TryRouted(mPath, mSetting), mPath + ' umgeleitet');
  end;
  // Plugin: Lesen und Speichern lässt die früheren Schlüssel stehen, wie sie sind (Werte abweichend gesetzt).
  mRouted := TDpccRoutedSettingsStore.Create(TDpccMemorySettingsStore.Create,
    StringReplace(StringReplace(cFormer, '"onSave": false', '"onSave": true', []), '"months": 12', '"months": 30',
    []));
  mStore := mRouted;
  mSettings.Load(mStore);
  Assert.AreEqual('C:\A', mSettings.IndexExtraSourceFolders, 'Quellordner gelesen');
  mSettings.Save(mStore);
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'compiler.onSave'), 'compiler.onSave bleibt');
  Assert.AreEqual('30', JsonAt(mRouted.Text, 'hotspots.months'), 'hotspots.months bleibt');
  for mPath in cPaths do
  begin
    Assert.IsTrue(JsonAt(mRouted.Text, mPath) <> '', mPath + ' bleibt stehen');
  end;
  // Server: die ganze frühere Datei ohne Meldung.
  TConfigurationParser.Parse(cFormer, mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen: ' + IssuesText(mIssues));
end;

procedure TDpccCompletionViewTests.IndexPageAndServerSwitchesAreGone;
const
  cGone: array[0..6] of string = ('IndexProjectGroup', 'IndexSearchPaths', 'IndexLibraryPaths', 'IndexUsages',
    'MemoryBudgetMb', 'DiagnosticsProcesses', 'ServerStatusWindow');
  cGoneKeys: array[0..6] of string = ('index.projectGroup', 'index.searchPaths', 'index.libraryPaths',
    'index.usages', 'memoryBudgetMb', 'diagnostics.processes', 'server.statusWindow');
var
  mStore: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSetting;
  mName: string;
  mSettings: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  mStore := TDpccMemorySettingsStore.FromSettings(TDpccPluginSettings.Defaults);
  for mName in cGone do
  begin
    Assert.IsFalse(MatchText(mName, mStore.Names), mName + ' gespeichert');
    Assert.IsFalse(TDpccSettingsScopes.TryRouted(mName, mRouted), mName + ' umgeleitet');
  end;
  // Das Plugin schreibt die Schlüssel nicht mehr nach settings.json.
  for mRouted in TDpccSettingsScopes.Routed do
  begin
    Assert.IsFalse(MatchText(mRouted.Path, cGoneKeys), mRouted.Path);
  end;
  // Vorgaben des Servers: ganzer Umfang, ohne Verwendungen, 768 MB.
  mSettings := TConfigurationParser.Parse('{}', mIssues);
  Assert.IsTrue(mSettings.IndexProjectGroup and mSettings.IndexSearchPaths and mSettings.IndexLibraryPaths,
    'Umfang (Vorgabe)');
  Assert.IsFalse(mSettings.IndexUsages, 'Verwendungen (Vorgabe)');
  Assert.AreEqual(cIndexMemoryBudgetMb, mSettings.MemoryBudgetMb, 'Speichergrenze (Vorgabe)');
  Assert.AreEqual(768, cIndexMemoryBudgetMb, 'bisherige Vorgabe');
  // Alte Werte in settings.json wirken nicht mehr und lösen keine Meldung aus.
  mSettings := TConfigurationParser.Parse('{"index": {"projectGroup": false, "searchPaths": false, ' +
    '"libraryPaths": false, "usages": true, "removeOrphans": false}, "memoryBudgetMb": 16}', mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen: ' + IssuesText(mIssues));
  Assert.IsTrue(mSettings.IndexProjectGroup, 'index.projectGroup');
  Assert.IsTrue(mSettings.IndexSearchPaths, 'index.searchPaths');
  Assert.IsTrue(mSettings.IndexLibraryPaths, 'index.libraryPaths');
  Assert.IsFalse(mSettings.IndexUsages, 'index.usages');
  Assert.AreEqual(cIndexMemoryBudgetMb, mSettings.MemoryBudgetMb, 'memoryBudgetMb');
  // Übrige Schlüssel des Index wirken weiter.
  Assert.IsFalse(mSettings.IndexRemoveOrphans, 'index.removeOrphans');
end;

procedure TDpccCompletionViewTests.FormerSettingsAreNeitherStoredNorRouted;
const
  // Je Rückbau ein paar Registry-Namen: Server-Prozess (S1), Code-Vorlagen (S2), Robustheit und Hover-Extras (S3),
  // Liste (S7a), versteckte Schalter (S8), Paarfärbung (S9), Tasten (R5), Experimentell, Modul-Schalter,
  // Einstellungsverlauf, Suche und Geändert-Markierung (OPT1/OPT2), dazu Namen der entfernten Reiter.
  cGone: array[0..39] of string = ('ServerPath', 'ServerMode', 'Snippets', 'ImportIdeTemplates', 'HangThresholdMs',
    'HoverProblemActions', 'ExpressionType', 'FilterChips', 'PanelWidth', 'SelectionMarker', 'SuggestionsLearned',
    'StatusField', 'Breadcrumbs', 'Minimap', 'StickyScroll', 'GitGutter', 'InlayHints', 'PairColors', 'PairGuides',
    'PairColorsLight', 'CompletionKey', 'SignatureKey', 'CompletionKeyPriority', 'PaletteKey', 'QuickToggleKey',
    'ExperimentalEnabled', 'DebugEnabled', 'SafeKeepSettingsHistory', 'SettingsSearch', 'SettingsMarkModified',
    'RecursionMarkers', 'ExitPoints', 'Reassigned', 'Problems', 'TrackLines', 'InlineDiagnostics', 'IssuesTracker',
    'WelcomePage', 'UnitSearchEnabled', 'VcsProvider');
var
  mStored: TArray<string>;
  mRouted: TDpccRoutedSetting;
  mName: string;
begin
  mStored := TDpccPluginSettings.StoredNames;
  for mName in cGone do
  begin
    Assert.IsFalse(MatchText(mName, mStored), mName + ' gespeichert');
    Assert.IsFalse(MatchText(mName, TDpccPluginSettings.ReadOnlyNames), mName + ' gelesen');
    Assert.IsFalse(TDpccSettingsScopes.TryRouted(mName, mRouted), mName + ' umgeleitet');
  end;
end;

procedure TDpccCompletionViewTests.CompletionSwitchesStoredAndRouted;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mStored: TArray<string>;
  mServer: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  // Vorgaben: beide an; nichts gespeichert, nichts übernommen.
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsTrue(mSettings.OpenAfterDot, 'Vorgabe Nach dem Punkt');
  Assert.IsTrue(mSettings.ShowKeywords, 'Vorgabe Reservierte Wörter');
  Assert.IsTrue(TServerSettings.Default.Completion.Keywords, 'wie die Vorgabe des Servers');
  Assert.IsFalse(mSettings.OpenAfterDotAdopted or mSettings.KeywordsAdopted or mSettings.IdeFeaturesAdopted,
    'nichts übernommen');
  // Weiterleitung: nur die reservierten Wörter liegen in settings.json, als Wahrheitswert.
  Assert.IsTrue(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cKeywordsName, mSetting), 'umgeleitet');
  Assert.AreEqual('completion.keywords', mSetting.Path, 'Schlüssel');
  Assert.IsTrue(mSetting.Flag and not mSetting.Text and not mSetting.ReadOnly, 'Wahrheitswert, geschrieben');
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cOpenAfterDotName, mSetting),
    'Nach dem Punkt in der Registry');
  // Speichern: OpenAfterDot als DWORD in der Registry, completion.keywords in die Datei.
  mSettings.OpenAfterDot := False;
  mSettings.ShowKeywords := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cOpenAfterDotName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cOpenAfterDotName), 'Nach dem Punkt aus');
  Assert.IsFalse(MatchText(TDpccPluginSettings.cKeywordsName, mRegistry.Names), 'nicht in der Registry');
  Assert.AreEqual('false', JsonAt(mRouted.Text, 'completion.keywords'), 'in settings.json');
  Assert.AreEqual('"de"', JsonAt(mRouted.Text, 'language'), 'übrige Schlüssel bleiben');
  // Der Server liest denselben Wert aus der Datei.
  mServer := TConfigurationParser.Parse(mRouted.Text, mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen: ' + IssuesText(mIssues));
  Assert.IsFalse(mServer.Completion.Keywords, 'Server: keine Schlüsselwörter');
  // Laden: beide zurück, als eigene Werte erkannt.
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.OpenAfterDot, 'geladen: Nach dem Punkt');
  Assert.IsFalse(mLoaded.ShowKeywords, 'geladen: Reservierte Wörter');
  Assert.IsTrue(mLoaded.OpenAfterDotStored and mLoaded.KeywordsStored, 'eigene Werte');
  // Wieder an: Die Datei folgt.
  mLoaded.ShowKeywords := True;
  mLoaded.Save(mStore);
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.keywords'), 'wieder an');
  // Ein von Hand gesetzter Wert in settings.json gilt auf der Seite.
  mRouted := TDpccRoutedSettingsStore.Create(TDpccMemorySettingsStore.Create, '{"completion": {"keywords": false}}');
  mStore := mRouted;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.ShowKeywords, 'aus settings.json');
  Assert.IsTrue(mLoaded.KeywordsStored, 'als eigener Wert');
  Assert.IsFalse(mLoaded.OpenAfterDotStored, 'Nach dem Punkt ohne Wert');
  Assert.IsTrue(mLoaded.OpenAfterDot, 'Vorgabe');
  // Ohne Eintrag in der Datei gilt ein Registry-Wert, ohne beides die Vorgabe (und kein eigener Wert).
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger(TDpccPluginSettings.cKeywordsName, 0);
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '');
  mStore := mRouted;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.ShowKeywords, 'Registry-Wert');
  mRouted := TDpccRoutedSettingsStore.Create(TDpccMemorySettingsStore.Create, '{}');
  mStore := mRouted;
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.ShowKeywords, 'Vorgabe');
  Assert.IsFalse(mLoaded.KeywordsStored, 'kein eigener Wert');
  // Reihenfolge beim Speichern wie auf der Seite: Nach dem Punkt direkt nach der Betriebsart, Reservierte Wörter
  // zwischen Breite (seit P1 samt Doku zum Eintrag) und Lernen.
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual(TDpccPluginSettings.cOpenAfterDotName, mStored[1], 'nach der Betriebsart');
  Assert.AreEqual('AutoMinChars', mStored[2], 'davor AutoMinChars');
  Assert.AreEqual('CompletionDocs', mStored[IndexText(TDpccPluginSettings.cKeywordsName, mStored) - 1],
    'nach CompletionDocs');
  Assert.AreEqual('ListWidth', mStored[IndexText('CompletionDocs', mStored) - 1], 'nach ListWidth');
  // Seit den IDE-Vorlagen steht IdeTemplates zwischen den reservierten Wörtern und dem Lernen.
  Assert.AreEqual(TDpccPluginSettings.cIdeTemplatesName,
    mStored[IndexText(TDpccPluginSettings.cKeywordsName, mStored) + 1], 'vor IdeTemplates');
  Assert.AreEqual('Learning', mStored[IndexText(TDpccPluginSettings.cIdeTemplatesName, mStored) + 1], 'vor Learning');
  // Die Merker der Übernahme aus der IDE schreibt Save nicht; Load liest sie.
  Assert.IsFalse(MatchText(TDpccPluginSettings.AdoptedName(TDpccPluginSettings.cOpenAfterDotName), mStored),
    'Merker gespeichert');
  Assert.IsTrue(MatchText(TDpccPluginSettings.AdoptedName(TDpccPluginSettings.cKeywordsName),
    TDpccPluginSettings.ReadOnlyNames), 'Merker nur gelesen');
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('IdeAdopted CompletionKeywords', 1);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.KeywordsAdopted and not mLoaded.OpenAfterDotAdopted, 'Merker je Schalter');
  mLoaded.Save(mRegistry);
  Assert.AreEqual('1', mRegistry.Text('IdeAdopted CompletionKeywords'), 'Save lässt den Merker stehen');
  Assert.IsFalse(MatchText('IdeAdopted OpenAfterDot', mRegistry.Names), 'Save legt keinen Merker an');
end;

procedure TDpccCompletionViewTests.IdeTemplatesStoredInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
begin
  // Vorgabe an, auch beim Laden aus einem leeren Speicher.
  Assert.AreEqual('IdeTemplates', TDpccPluginSettings.cIdeTemplatesName, 'Registry-Name');
  Assert.IsTrue(TDpccPluginSettings.Defaults.IdeTemplates, 'Vorgabe');
  mRegistry := TDpccMemorySettingsStore.Create;
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeTemplates := False;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.IdeTemplates, 'fehlender Wert: Vorgabe');
  // Nur Plugin: in der Registry, nicht in settings.json.
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cIdeTemplatesName, mSetting), 'umgeleitet');
  // Speichern: als DWORD in der Registry; settings.json bekommt keinen Schlüssel dafür.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.IdeTemplates := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cIdeTemplatesName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cIdeTemplatesName), 'aus gespeichert');
  Assert.IsFalse(ContainsText(mRouted.Text, 'emplates'), 'nicht in settings.json: ' + mRouted.Text);
  // Laden: zurück; wieder an gespeichert und geladen.
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.IdeTemplates, 'geladen aus');
  mLoaded.IdeTemplates := True;
  mLoaded.Save(mStore);
  Assert.AreEqual('1', mRegistry.Text(TDpccPluginSettings.cIdeTemplatesName), 'an gespeichert');
  mLoaded.IdeTemplates := False;
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.IdeTemplates, 'geladen an');
  // Von Hand gesetzter Registry-Wert gilt (jeder Wert ungleich 0 als an).
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger(TDpccPluginSettings.cIdeTemplatesName, 0);
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.IdeTemplates, 'von Hand aus');
  // Die übrigen Werte bleiben unberührt.
  Assert.IsTrue(mLoaded.ShowKeywords and mLoaded.CompletionDocs and mLoaded.Learning, 'übrige Vorgaben');
end;

procedure TDpccCompletionViewTests.ArgumentPlaceholdersStoredInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mStored: TArray<string>;
begin
  // Vorgabe aus, auch beim Laden aus einem leeren Speicher.
  Assert.AreEqual('ArgumentPlaceholders', TDpccPluginSettings.cArgumentPlaceholdersName, 'Registry-Name');
  Assert.IsFalse(TDpccPluginSettings.Defaults.ArgumentPlaceholders, 'Vorgabe');
  mRegistry := TDpccMemorySettingsStore.Create;
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.ArgumentPlaceholders := True;
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.ArgumentPlaceholders, 'fehlender Wert: Vorgabe');
  // Nur Plugin: in der Registry, nicht in settings.json.
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cArgumentPlaceholdersName, mSetting),
    'umgeleitet');
  // Speichern: als DWORD in der Registry; settings.json bekommt keinen Schlüssel dafür.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.ArgumentPlaceholders := True;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cArgumentPlaceholdersName), 'DWORD');
  Assert.AreEqual('1', mRegistry.Text(TDpccPluginSettings.cArgumentPlaceholdersName), 'an gespeichert');
  Assert.IsFalse(ContainsText(mRouted.Text, 'laceholder'), 'nicht in settings.json: ' + mRouted.Text);
  // Laden: zurück; wieder aus gespeichert und geladen.
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.ArgumentPlaceholders, 'geladen an');
  mLoaded.ArgumentPlaceholders := False;
  mLoaded.Save(mStore);
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cArgumentPlaceholdersName), 'aus gespeichert');
  mLoaded.ArgumentPlaceholders := True;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.ArgumentPlaceholders, 'geladen aus');
  // Von Hand gesetzter Registry-Wert gilt (jeder Wert ungleich 0 als an).
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger(TDpccPluginSettings.cArgumentPlaceholdersName, 2);
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.ArgumentPlaceholders, 'von Hand an');
  // Die übrigen Werte bleiben unberührt, auch die Klammern.
  Assert.IsTrue(mLoaded.AutoParentheses and mLoaded.CommitCharacters, 'übrige Vorgaben');
  // Reihenfolge wie auf der Seite: nach „Klammern bei Methoden ergänzen“, vor „Übernehmen mit …“.
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual(TDpccPluginSettings.cArgumentPlaceholdersName, mStored[IndexText('AutoParentheses', mStored) + 1],
    'nach AutoParentheses');
  Assert.AreEqual('CommitCharacters', mStored[IndexText(TDpccPluginSettings.cArgumentPlaceholdersName, mStored) + 1],
    'vor CommitCharacters');
end;

procedure TDpccCompletionViewTests.CompleteStatementStoredInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mStored: TArray<string>;
begin
  Assert.AreEqual('StatementCommand', TDpccPluginSettings.cCompleteStatementName, 'Registry-Name');
  Assert.IsTrue(TDpccPluginSettings.Defaults.CompleteStatement, 'Vorgabe');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.CompleteStatement := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.CompleteStatement, 'fehlender Wert: Vorgabe');
  // In der Registry, nicht in settings.json.
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cCompleteStatementName, mSetting), 'umgeleitet');
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.CompleteStatement := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cCompleteStatementName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cCompleteStatementName), 'aus gespeichert');
  Assert.IsFalse(ContainsText(mRouted.Text, 'tatement'), 'nicht in settings.json: ' + mRouted.Text);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.CompleteStatement, 'geladen aus');
  mLoaded.CompleteStatement := True;
  mLoaded.Save(mStore);
  Assert.AreEqual('1', mRegistry.Text(TDpccPluginSettings.cCompleteStatementName), 'an gespeichert');
  // Reihenfolge wie auf der Seite: nach dem Lernen, seit K5 vor der gestuften Liste und dann „Klammern bei Methoden
  // ergänzen“.
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual(TDpccPluginSettings.cCompleteStatementName, mStored[IndexText('Learning', mStored) + 1],
    'nach Learning');
  Assert.AreEqual(TDpccPluginSettings.cListLevelsName,
    mStored[IndexText(TDpccPluginSettings.cCompleteStatementName, mStored) + 1], 'vor ListLevels');
  // Seit K7 hinter der gestuften Liste die Kettenvorschläge, seit AF dahinter der Art-Filter, dann die Klammern.
  Assert.AreEqual(TDpccPluginSettings.cChainProposalsName,
    mStored[IndexText(TDpccPluginSettings.cListLevelsName, mStored) + 1], 'vor ChainProposals');
  Assert.AreEqual(TDpccPluginSettings.cKindFilterName,
    mStored[IndexText(TDpccPluginSettings.cChainProposalsName, mStored) + 1], 'vor KindFilter');
  Assert.AreEqual('AutoParentheses', mStored[IndexText(TDpccPluginSettings.cKindFilterName, mStored) + 1],
    'vor AutoParentheses');
end;

procedure TDpccCompletionViewTests.CtrlClickAssistStoredInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mStored: TArray<string>;
begin
  Assert.AreEqual('CtrlClickAssist', TDpccPluginSettings.cCtrlClickAssistName, 'Registry-Name');
  Assert.IsTrue(TDpccPluginSettings.Defaults.CtrlClickAssist, 'Vorgabe an');
  // Fehlt der Wert, gilt die Vorgabe.
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.CtrlClickAssist := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.CtrlClickAssist, 'fehlender Wert: Vorgabe');
  // In der Registry, nicht in settings.json.
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cCtrlClickAssistName, mSetting), 'umgeleitet');
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.CtrlClickAssist := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cCtrlClickAssistName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cCtrlClickAssistName), 'aus gespeichert');
  Assert.IsFalse(ContainsText(mRouted.Text, 'ssist'), 'nicht in settings.json: ' + mRouted.Text);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.CtrlClickAssist, 'geladen aus');
  mLoaded.CtrlClickAssist := True;
  mLoaded.Save(mStore);
  Assert.AreEqual('1', mRegistry.Text(TDpccPluginSettings.cCtrlClickAssistName), 'an gespeichert');
  // Von Hand gesetzter Registry-Wert gilt (0 = aus, jeder andere Wert = an).
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger(TDpccPluginSettings.cCtrlClickAssistName, 0);
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.CtrlClickAssist, 'von Hand aus');
  // Die übrigen Werte bleiben unberührt.
  Assert.IsTrue(mLoaded.HoverTooltip and not mLoaded.Diagnose, 'übrige Vorgaben');
  // Reihenfolge wie auf der Seite: nach den Quellordnern, direkt vor „Ablauf protokollieren“ (bleibt zuletzt).
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual(TDpccPluginSettings.cCtrlClickAssistName, mStored[IndexText('IndexExtraSourceFolders', mStored) + 1],
    'nach IndexExtraSourceFolders');
  Assert.AreEqual(TDpccPluginSettings.cKnowledgeServiceName,
    mStored[IndexText(TDpccPluginSettings.cCtrlClickAssistName, mStored) + 1], 'vor KnowledgeService');
end;

procedure TDpccCompletionViewTests.KnowledgeServiceStoredInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mStored: TArray<string>;
begin
  Assert.AreEqual('KnowledgeService', TDpccPluginSettings.cKnowledgeServiceName, 'Registry-Name');
  Assert.IsTrue(TDpccPluginSettings.Defaults.KnowledgeService, 'Vorgabe an');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.KnowledgeService := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.KnowledgeService, 'fehlender Wert: Vorgabe');
  Assert.IsFalse(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cKnowledgeServiceName, mSetting), 'umgeleitet');
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.KnowledgeService := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cKnowledgeServiceName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cKnowledgeServiceName), 'aus gespeichert');
  Assert.IsFalse(ContainsText(mRouted.Text, 'nowledge'), 'nicht in settings.json: ' + mRouted.Text);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.KnowledgeService, 'geladen aus');
  // Reihenfolge wie auf der Seite: nach dem Nachhelfen, direkt vor „Ablauf protokollieren“ (bleibt zuletzt).
  mStored := TDpccPluginSettings.StoredNames;
  Assert.AreEqual('Diagnose', mStored[IndexText(TDpccPluginSettings.cKnowledgeServiceName, mStored) + 1],
    'vor Diagnose');
end;

procedure TDpccCompletionViewTests.OldCompleteStatementValueIgnored;
var
  mRegistry: IDpccMemorySettingsStore;
  mLoaded: TDpccPluginSettings;
begin
  // Alter Wert aus einem früheren Profil: bleibt wirkungslos, die Vorgabe an gilt.
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('CompleteStatement', 0);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.CompleteStatement := False;
  mLoaded.Load(mRegistry);
  Assert.IsTrue(mLoaded.CompleteStatement, 'alter Wert CompleteStatement = 0: Vorgabe an');
  // Erst der neue Name schaltet den Befehl aus.
  mRegistry.WriteInteger('StatementCommand', 0);
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.CompleteStatement, 'StatementCommand = 0: aus');
  // Speichern schreibt nur den neuen Namen; der alte Wert bleibt, wie er war.
  mLoaded.CompleteStatement := True;
  mLoaded.Save(mRegistry);
  Assert.AreEqual('1', mRegistry.Text('StatementCommand'), 'neuer Name gespeichert');
  Assert.AreEqual('0', mRegistry.Text('CompleteStatement'), 'alter Wert bleibt liegen');
  Assert.IsFalse(MatchText('CompleteStatement', TDpccPluginSettings.StoredNames), 'alter Name nicht gespeichert');
end;

procedure TDpccCompletionViewTests.AutoUsesRoutedAndTakenOver;
var
  mRegistry: IDpccMemorySettingsStore;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
  mSetting: TDpccRoutedSetting;
  mServer: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
  mText: string;
begin
  // Vorgaben: an, im Plugin wie im Server.
  Assert.IsTrue(TDpccPluginSettings.Defaults.AutoUses, 'Vorgabe Plugin');
  Assert.IsTrue(TServerSettings.Default.Completion.AutoUses, 'Vorgabe Server');
  Assert.IsTrue(TDpccSettingsScopes.TryRouted('AutoUses', mSetting), 'umgeleitet');
  Assert.AreEqual('completion.autoUses', mSetting.Path, 'Schlüssel');
  Assert.IsTrue(mSetting.Flag and mSetting.Legacy and not mSetting.Text and not mSetting.ReadOnly,
    'Wahrheitswert, geschrieben, früher in der Registry');
  // Speichern: in die Datei, nicht in die Registry; der Server liest denselben Wert ohne Meldung.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.AutoUses := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mSettings.Save(mStore);
  Assert.IsFalse(MatchText('AutoUses', mRegistry.Names), 'nicht in der Registry');
  Assert.AreEqual('false', JsonAt(mRouted.Text, 'completion.autoUses'), 'in settings.json');
  mServer := TConfigurationParser.Parse(mRouted.Text, mIssues);
  Assert.AreEqual(0, Integer(Length(mIssues)), 'Meldungen: ' + IssuesText(mIssues));
  Assert.IsFalse(mServer.Completion.AutoUses, 'Server: aus');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.AutoUses, 'geladen aus der Datei');
  // Ohne Eintrag in der Datei gilt der alte DWORD (Plugin unverändert).
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('AutoUses', 0);
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": "de"}');
  mStore := mRouted;
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.AutoUses, 'alter Registry-Wert');
  // Übernahme: einmal in die Datei, die übrigen Schlüssel bleiben; ein zweiter Lauf ändert nichts.
  Assert.IsTrue(mRouted.TakeOverLegacy, 'übernommen');
  Assert.AreEqual('false', JsonAt(mRouted.Text, 'completion.autoUses'), 'aus in der Datei');
  Assert.AreEqual('"de"', JsonAt(mRouted.Text, 'language'), 'language bleibt');
  mText := mRouted.Text;
  Assert.IsFalse(mRouted.TakeOverLegacy, 'zweiter Lauf');
  Assert.AreEqual(mText, mRouted.Text, 'unverändert');
  mServer := TConfigurationParser.Parse(mRouted.Text, mIssues);
  Assert.IsFalse(mServer.Completion.AutoUses, 'Server sieht den alten Wert');
  // Auch ohne Datei (leerer Text) und mit an.
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('AutoUses', 1);
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '');
  mStore := mRouted;
  Assert.IsTrue(mRouted.TakeOverLegacy, 'ohne Datei');
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.autoUses'), 'an in der Datei');
  // Ein Eintrag in der Datei geht vor: nichts übernommen.
  mRegistry := TDpccMemorySettingsStore.Create;
  mRegistry.WriteInteger('AutoUses', 0);
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"completion": {"autoUses": true}}');
  mStore := mRouted;
  Assert.IsFalse(mRouted.TakeOverLegacy, 'Eintrag vorhanden');
  Assert.AreEqual('true', JsonAt(mRouted.Text, 'completion.autoUses'), 'Eintrag bleibt');
  // Ohne Registry-Wert nichts; eine kaputte Datei bleibt unangetastet.
  mRouted := TDpccRoutedSettingsStore.Create(TDpccMemorySettingsStore.Create, '{"language": "de"}');
  mStore := mRouted;
  Assert.IsFalse(mRouted.TakeOverLegacy, 'ohne Registry-Wert');
  Assert.AreEqual('{"language": "de"}', mRouted.Text, 'Text unverändert');
  mRouted := TDpccRoutedSettingsStore.Create(mRegistry, '{"language": ');
  mStore := mRouted;
  Assert.IsFalse(mRouted.TakeOverLegacy, 'kaputte Datei');
  Assert.AreEqual('{"language": ', mRouted.Text, 'kaputte Datei unverändert');
end;

procedure TDpccCompletionViewTests.DataFilesShareTheAppDataFolder;
const
  cAppData = 'C:\Users\Nutzer\AppData\Roaming';
begin
  Assert.AreEqual('usage.json', TDpccSettingsFiles.cUsageName);
  Assert.AreEqual(cAppData + '\dpcc\usage.json', TDpccSettingsFiles.DataFile(cAppData,
    TDpccSettingsFiles.cUsageName), 'usage.json');
  Assert.AreEqual(cAppData + '\dpcc\settings.json', TDpccSettingsFiles.GlobalFile(cAppData), 'settings.json');
  // Beide im selben Ordner.
  Assert.AreEqual(ExtractFileDir(TDpccSettingsFiles.GlobalFile(cAppData)), ExtractFileDir(
    TDpccSettingsFiles.DataFile(cAppData, TDpccSettingsFiles.cUsageName)), 'derselbe Ordner');
  // Ohne APPDATA (bzw. ohne Namen) kein Ort, wie bei settings.json.
  Assert.AreEqual('', TDpccSettingsFiles.DataFile('', TDpccSettingsFiles.cUsageName), 'ohne APPDATA');
  Assert.AreEqual('', TDpccSettingsFiles.GlobalFile(''), 'settings.json ohne APPDATA');
  Assert.AreEqual('', TDpccSettingsFiles.DataFile(cAppData, ''), 'ohne Namen');
  // favorites.json (Favoriten, #458) nach derselben Regel, nicht mehr über TPath.GetHomePath.
  Assert.AreEqual('favorites.json', TDpccSettingsFiles.cFavoritesName);
  Assert.AreEqual(cAppData + '\dpcc\favorites.json', TDpccSettingsFiles.DataFile(cAppData,
    TDpccSettingsFiles.cFavoritesName), 'favorites.json');
  Assert.AreEqual(ExtractFileDir(TDpccSettingsFiles.GlobalFile(cAppData)), ExtractFileDir(
    TDpccSettingsFiles.DataFile(cAppData, TDpccSettingsFiles.cFavoritesName)), 'derselbe Ordner wie settings.json');
  Assert.AreEqual('', TDpccSettingsFiles.DataFile('', TDpccSettingsFiles.cFavoritesName),
    'favorites.json ohne APPDATA');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccCompletionViewTests);

end.
