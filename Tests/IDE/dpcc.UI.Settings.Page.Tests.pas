unit dpcc.UI.Settings.Page.Tests;

// Tests für die eine Seite „dpcc“ unter Tools › Optionen › Fremdhersteller (OPT1, dpcc.UI.Settings.Page). Die Seite
// wird ohne IDE und ohne Fenster erzeugt (wie die IDE sie vor dem Einhängen erzeugt) und an ihren Elementen geprüft:
// genau Hauptschalter, zwölf Optionen und zwei Knöpfe in Reihenfolge und Abschnitten, Sperre durch den Hauptschalter,
// Kopplung „Eigener Tooltip“ → „Werte beim Debuggen“, Laden und Speichern über TDpccPluginSettings, die Knöpfe und
// das Layout (keine Beschriftung ragt in ein Feld, deutsch und englisch; passt ohne Rollen). Seit IDECHECK zuletzt der
// Abschnitt IDE mit „Jetzt prüfen“ und den Statuszeilen (OnIdeStatus). Seit LOOK1 dreizehn Optionen: zuletzt im
// Abschnitt Parameter-Hint und Tooltip die Auswahl „Darstellung der Popups“ (Intensiv, Dezent, Unscheinbar). Seit LOG1
// vierzehn Optionen: zuletzt im Abschnitt IDE das Häkchen „Ablauf protokollieren (Log)“ (Diagnose), nicht am
// Hauptschalter, mit der Protokolldatei im Hint. Seit CI-OPT sechzehn Optionen: im Abschnitt Vervollständigung zuerst
// „Nach dem Punkt automatisch öffnen“ und vor dem Lernen „Reservierte Wörter in der Liste zeigen“, je mit Hint. Seit
// P1 siebzehn, seit den IDE-Vorlagen achtzehn Optionen: hinter „Reservierte Wörter“ das Häkchen „Code-Vorlagen der IDE
// in der Liste zeigen“ (nur Plugin) mit Hint. Seit K2 zwanzig Optionen: unter „Klammern bei Methoden ergänzen“
// eingerückt „Argumente beim Übernehmen vorbelegen“ (nur Plugin, Vorgabe aus) mit Hint, grau, solange die Klammern aus
// sind. Seit dem Nachhelfen einundzwanzig Optionen: im Abschnitt IDE zwischen „Jetzt prüfen“ und „Ablauf
// protokollieren“ das Häkchen „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (Vorgabe an) mit Hint; seine Zeile
// ist nur sichtbar, wo es gilt (CtrlClickAssistShown, unter Delphi 12), sonst ohne Höhe.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccSettingsPageTests = class
  public
    /// <summary>Einmalige Belegungen der VCL (Stil, Schriften) vor der Leckmessung der Tests.</summary>
    [SetupFixture]
    procedure Prewarm;
    /// <summary>Genau Hauptschalter, (seit CI-OPT) sechzehn Optionen und drei Knöpfe, in der Reihenfolge der Seite und
    /// unter der richtigen Überschrift; fünf Überschriften in Großbuchstaben.</summary>
    [Test]
    procedure PageHasSixteenOptionsAndThreeButtonsInSections;
    /// <summary>CI-OPT: „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste zeigen“ (englisch
    /// „Open automatically after the dot“, „Show reserved words in the list“) als Häkchen im Abschnitt
    /// Vervollständigung; Vorgabe an; Hint sagt, ab wann sie wirken; geladen und gespeichert über OpenAfterDot und
    /// ShowKeywords; frei in Plugin und Server, grau in Aus.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure CompletionSwitchesCheckBoxes(AEnglish: Boolean);
    /// <summary>IDE-Vorlagen: „Code-Vorlagen der IDE in der Liste zeigen“ (englisch „Show the IDE's code templates in
    /// the list“) als Häkchen im Abschnitt Vervollständigung direkt hinter „Reservierte Wörter“ und vor dem Lernen,
    /// eingerückt wie die übrigen; Vorgabe an; Hint sagt, ab wann er wirkt; geladen und gespeichert über
    /// IdeTemplates; frei in Plugin und Server, grau in Aus.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure IdeTemplatesCheckBox(AEnglish: Boolean);
    /// <summary>K2: „Argumente beim Übernehmen vorbelegen“ (englisch „Prefill arguments on accept“) als Häkchen im
    /// Abschnitt Beim Übernehmen direkt unter „Klammern bei Methoden ergänzen“, tiefer eingerückt; Vorgabe aus; Hint
    /// sagt, was er tut und ab wann er wirkt; geladen und gespeichert über ArgumentPlaceholders; grau, solange die
    /// Klammern aus sind, und in der Betriebsart Aus; frei in Plugin und Server.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure ArgumentPlaceholdersCheckBox(AEnglish: Boolean);
    /// <summary>K7: Kettenvorschläge zum erwarteten Typ (englisch "Suggest chains for the expected type") als Häkchen
    /// direkt unter der gestuften Liste, tiefer eingerückt; Vorgabe an; Hint nennt completion.chainProposals; geladen
    /// und gespeichert über ChainProposals; grau, solange die gestufte Liste aus ist, und in der Betriebsart Aus.
    /// </summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure ChainProposalsCheckBox(AEnglish: Boolean);
    /// <summary>K1: Schalter für den Befehl „Anweisung vervollständigen“ (englisch „“Complete statement” command“)
    /// zuletzt im Abschnitt Vervollständigung, eingerückt wie die übrigen; Vorgabe an; Hint sagt, wo und ab wann er
    /// wirkt; geladen und gespeichert über StatementCommand; frei in Plugin und Server, grau in Aus.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure CompleteStatementCheckBox(AEnglish: Boolean);
    /// <summary>Seit dem 04.12.2026 arbeitet dpcc in Plugin und Server mit denselben Fenstern: Alle Optionen sind in
    /// beiden Betriebsarten bedienbar, in Aus grau. Der Hint von AutoUses nennt keinen eigenen Server-Betrieb mehr.
    /// Mit OK in der Betriebsart Server landen „Unit automatisch in uses eintragen“ und „Reservierte Wörter“ in
    /// settings.json, wo auch dpcc.LspServer.exe sie liest.</summary>
    [Test]
    procedure ServerModeKeepsAllOptionsEditable;
    /// <summary>LOG1: „Ablauf protokollieren (Log)“ (englisch „Log the flow (log file)“) als Häkchen zuletzt im
    /// Abschnitt IDE; Vorgabe aus, geladen und gespeichert über TDpccPluginSettings.Diagnose; hängt nicht am
    /// Hauptschalter; der Hint nennt die Datei, sobald die IDE-Schicht sie setzt.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure DiagnoseCheckBox(AEnglish: Boolean);
    /// <summary>Nachhelfen: „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (englisch „Ctrl+click: help out when
    /// the IDE does not jump“) als Häkchen im Abschnitt IDE zwischen „Jetzt prüfen“ und „Ablauf protokollieren“;
    /// Vorgabe an, geladen und gespeichert über TDpccPluginSettings.CtrlClickAssist; grau in Aus, frei in Plugin und
    /// Server. Die Zeile ist nur mit CtrlClickAssistShown sichtbar (dpcc nicht der Code-Insight-Manager), sonst
    /// verborgen und ohne Höhe; verborgen bleibt der geladene Wert beim Speichern erhalten.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure CtrlClickAssistCheckBox(AEnglish: Boolean);
    /// <summary>LOOK1: „Darstellung der Popups“ ist eine Auswahl mit Intensiv, Dezent, Unscheinbar (englisch Intense,
    /// Subtle, Plain), zuletzt im Abschnitt Parameter-Hint und Tooltip; Vorgabe Dezent; jede Stufe geladen und
    /// gespeichert; ohne Auswahl bleibt der bisherige Wert.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure PopupLookChoice(AEnglish: Boolean);
    /// <summary>Hauptschalter aus: alle Optionen und „Verlauf zurücksetzen“ grau, „Index neu aufbauen“ nicht.
    /// </summary>
    [Test]
    procedure MasterSwitchLocksAllOptions;
    /// <summary>Abgleich mit dem Code-Insight-Manager der IDE: OnModeChanged nur bei einer Wahl am Optionsfeld (mit
    /// der neuen Betriebsart), nicht bei LoadFrom und ShowMode; ShowMode setzt die Betriebsart samt Sperren.</summary>
    [Test]
    procedure ModeChangedOnlyForUserChoice;
    /// <summary>Betriebsart (Stufe 2 von dpcc.LspServer.exe): drei Optionsfelder Aus, Plugin, Server in einer Gruppe,
    /// je mit Satz darunter (deutsch und englisch); Vorgabe Server (Zusatz nur dort); Plugin und Server geben die
    /// Optionen frei, Aus sperrt sie; ohne dpcc.LspServer.exe ist Server grau mit Hinweis, mit ihr wählbar samt Ort im
    /// Hint; geladen und gespeichert über TDpccPluginSettings.Mode. Die Sätze nennen keine Umleitung mehr.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure OperatingModeChoice(AEnglish: Boolean);
    /// <summary>„Werte beim Debuggen“ grau, wenn „Eigener Tooltip“ aus ist.</summary>
    [Test]
    procedure TooltipCouplesDebugValues;
    /// <summary>Laden und Speichern aller Werte der Seite; was die Seite nicht zeigt, bleibt.</summary>
    [Test]
    procedure LoadAndSaveRoundTrip;
    /// <summary>„Breite automatisch“: an = 0, aus = gezogene bzw. mittlere Breite.</summary>
    [Test]
    procedure AutoWidthKeepsDraggedWidth;
    /// <summary>„Verlauf zurücksetzen“ ruft den Haken einmal und wird grau.</summary>
    [Test]
    procedure ResetHistoryButton;
    /// <summary>„Index neu aufbauen“: ohne Haken grau, mit Rückfrage Nein nichts, mit Ja die Meldung.</summary>
    [Test]
    procedure RebuildIndexButton;
    /// <summary>„Index neu aufbauen“ im Hintergrund (OnRebuildStatus): läuft → Knopf grau mit Meldung, zweiter Klick
    /// tut nichts, danach wieder frei; eine neu geöffnete Seite zeigt einen laufenden Neuaufbau sofort.</summary>
    [Test]
    procedure RebuildIndexRunningState;
    /// <summary>„Index neu aufbauen“ von der Sitzung abgelehnt (wie TDpccPageOptions dann meldet: läuft nicht, eigener
    /// Text): Knopf sofort wieder frei, neben ihm nicht mehr „läuft …“, ein weiterer Klick ist möglich.</summary>
    [Test]
    procedure RebuildIndexRejected;
    /// <summary>Abschnitt IDE: „Jetzt prüfen“ ohne Haken grau; mit Haken zeigt die Seite die Statuszeilen sofort und
    /// nach jedem Klick neu; hängt nicht am Hauptschalter.</summary>
    [Test]
    procedure CheckIdeButton;
    /// <summary>Keine Beschriftung ragt in ihr Feld, auch nicht auf Englisch; die Seite passt ohne Rollen.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure LabelsDoNotOverlapFields(AEnglish: Boolean);
    /// <summary>Fehler 4c: Die gedämpften Sätze (Betriebsart, „Index neu aufbauen“, Abschnitt IDE) behalten die Schrift
    /// des Dialogs (ParentFont): Früher setzte Font.Color eine eigene Schrift, die bei 120 dpi zu groß war.</summary>
    [Test]
    procedure InfoLabelsUseDialogFont;
    /// <summary>Fehler 4b: Die Zeile des Abschnitts IDE wächst mit den Statuszeilen; nichts wird abgeschnitten
    /// (früher fest 64 Punkte).</summary>
    [Test]
    procedure IdeStatusRowGrowsWithLines;
    /// <summary>Auftrag MS, Schritt 3a: Der gemessene Satz „wer antwortet“ steht unter den drei Optionsfeldern der
    /// Betriebsart, sobald OnModeSentence gesetzt ist (einmal gelesen), „Jetzt prüfen“ liest ihn neu; ohne Rückruf
    /// oder ohne Text gibt es die Zeile nicht und die Betriebsart ist so hoch wie zuvor.</summary>
    [Test]
    procedure ModeSentenceBelowModes;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.UITypes,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.StdCtrls,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.Plugin,
  dpcc.Tests.Settings,
  dpcc.Core.Settings.CompletionView,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ModeState,
  dpcc.UI.Strings,
  dpcc.UI.Settings.Strings,
  dpcc.UI.Settings.Page,
  dpcc.Core.Style.Look,
  dpcc.Core.Settings.Scopes,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.Parser;

function RowIndex(APage: TDpccSettingsPage; ARow: TWinControl): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(APage.Rows) do
  begin
    if APage.Rows[mIndex] = ARow then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

/// <summary>Vorgabe der Werte mit Betriebsart Plugin: Nur Plugin gibt die Optionen der Seite frei; die Vorgabe nach der
/// Installation ist seit dem 30.11.2026 Server (siehe OperatingModeChoice).</summary>
function PluginDefaults: TDpccPluginSettings;
begin
  Result := TDpccPluginSettings.Defaults;
  Result.Mode := TDpccOperatingMode.Plugin;
end;

{ TDpccSettingsPageTests }

procedure TDpccSettingsPageTests.Prewarm;
var
  mPage: TDpccSettingsPage;
  mLanguage: TDpccLanguage;
begin
  for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
  begin
    TDpccStrings.Language := mLanguage;
    mPage := TDpccSettingsPage.Create(nil);
    try
      mPage.LoadFrom(PluginDefaults);
    finally
      mPage.Free;
    end;
  end;
  TDpccStrings.Language := Low(TDpccLanguage);
end;

procedure TDpccSettingsPageTests.PageHasSixteenOptionsAndThreeButtonsInSections;
const
  // Seit AF hinter den Kettenvorschlägen „Liste nach Art filtern“ (KindFilter).
  cNames: array[0..29] of string = ('OperatingMode', 'OpenAfterDot', 'AutoMinChars', 'CompletionListMode',
    'VisibleRows', 'ListWidth', 'CompletionDocs', 'CompletionKeywords', 'IdeTemplates', 'Learning', 'ResetHistory',
    'StatementCommand', 'ListLevels', 'ChainProposals', 'KindFilter', 'AutoParentheses', 'ArgumentPlaceholders',
    'CommitCharacters', 'AutoUses', 'CompletionExclude', 'ParameterHints', 'HoverTooltip', 'DebugHoverValues',
    'PopupLook', 'IndexExtraSourceFolders', 'RebuildIndex', 'CheckIde', 'CtrlClickAssist', 'KnowledgeService',
    'Diagnose');
  cSections: array[0..29] of TDpccPageSection = (psMaster, psCompletion, psCompletion, psCompletion, psCompletion,
    psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion, psCompletion,
    psCompletion, psCompletion, psCommit, psCommit, psCommit, psCommit, psCommit, psHints, psHints, psHints, psHints,
    psIndex, psIndex, psIde, psIde, psIde, psIde);
  cTitles: array[TDpccPageSection] of string = ('', 'VERVOLLSTÄNDIGUNG', 'BEIM ÜBERNEHMEN',
    'PARAMETER-HINT UND TOOLTIP', 'INDEX', 'IDE');
var
  mPage: TDpccSettingsPage;
  mEntry: TDpccSettingsPageEntry;
  mIndex, mRow, mLastRow, mTitleRow, mOptions, mButtons: Integer;
  mSection, mFound: TDpccPageSection;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    Assert.AreEqual(Integer(Length(cNames)), Integer(Length(mPage.Entries)), 'Elemente');
    // Fünf Überschriften, Großbuchstaben, keine für den Hauptschalter.
    Assert.IsNull(mPage.TitleOf(psMaster), 'Überschrift Hauptschalter');
    for mSection := psCompletion to psIde do
    begin
      Assert.IsNotNull(mPage.TitleOf(mSection), 'Überschrift ' + cTitles[mSection]);
      Assert.AreEqual(cTitles[mSection], mPage.TitleOf(mSection).Caption);
      Assert.IsTrue(fsBold in mPage.TitleOf(mSection).Font.Style, 'fett');
    end;
    mOptions := 0;
    mButtons := 0;
    mLastRow := -1;
    for mIndex := 0 to High(mPage.Entries) do
    begin
      mEntry := mPage.Entries[mIndex];
      Assert.AreEqual(cNames[mIndex], mEntry.Item.Name, 'Element ' + IntToStr(mIndex));
      Assert.AreEqual(Ord(cSections[mIndex]), Ord(mEntry.Item.Section), cNames[mIndex] + ': Abschnitt');
      Assert.IsTrue(mPage.ControlOf(cNames[mIndex]) = mEntry.Control, cNames[mIndex] + ': ControlOf');
      if mEntry.Item.Kind = pkButton then
      begin
        Inc(mButtons);
        Assert.IsTrue(mEntry.Control is TButton, cNames[mIndex] + ': Knopf');
      end
      else if mEntry.Item.Section <> psMaster then
      begin
        Inc(mOptions);
      end;
      // Reihenfolge: jede Zeile unter der vorigen (Breite automatisch und Verlauf zurücksetzen teilen die Zeile).
      mRow := RowIndex(mPage, mEntry.Row);
      Assert.IsTrue(mRow >= mLastRow, cNames[mIndex] + ': Reihenfolge');
      if mIndex > 0 then
      begin
        Assert.IsTrue(mPage.Rows[mRow].Top >= mPage.Entries[mIndex - 1].Row.Top, cNames[mIndex] + ': Lage');
      end;
      mLastRow := mRow;
      // Gruppierung: die nächste Überschrift darüber gehört zum Abschnitt des Elements.
      mFound := psMaster;
      mTitleRow := -1;
      for mSection := psCompletion to psIde do
      begin
        if (RowIndex(mPage, mPage.TitleOf(mSection).Parent) < mRow) and
          (RowIndex(mPage, mPage.TitleOf(mSection).Parent) > mTitleRow) then
        begin
          mTitleRow := RowIndex(mPage, mPage.TitleOf(mSection).Parent);
          mFound := mSection;
        end;
      end;
      Assert.AreEqual(Ord(mEntry.Item.Section), Ord(mFound), cNames[mIndex] + ': unter der Überschrift');
    end;
    Assert.AreEqual(26, mOptions, 'Optionen');
    Assert.AreEqual(3, mButtons, 'Knöpfe');
    // Art der Elemente.
    Assert.IsTrue(mPage.ControlOf('CtrlClickAssist') = mPage.CtrlClickAssist, 'Strg+Klick: nachhelfen');
    Assert.IsTrue(mPage.ControlOf('OperatingMode') = mPage.ModeButton[TDpccOperatingMode.Plugin], 'Betriebsart');
    Assert.IsTrue(mPage.ControlOf('ArgumentPlaceholders') = mPage.ArgumentPlaceholders, 'Argumente vorbelegen');
    Assert.IsTrue(mPage.ControlOf('StatementCommand') = mPage.CompleteStatement, 'Anweisung vervollständigen');
    Assert.IsTrue(mPage.ControlOf('ListLevels') = mPage.ListLevels, 'gestufte Liste');
    Assert.IsTrue(mPage.ControlOf('ChainProposals') = mPage.ChainProposals, 'Kettenvorschläge');
    Assert.IsTrue(mPage.ControlOf('KindFilter') = mPage.KindFilter, 'Art-Filter');
    Assert.IsTrue(mPage.ControlOf('OpenAfterDot') = mPage.OpenAfterDot, 'Nach dem Punkt');
    Assert.IsTrue(mPage.ControlOf('CompletionKeywords') = mPage.Keywords, 'Reservierte Wörter');
    Assert.IsTrue(mPage.ControlOf('IdeTemplates') = mPage.IdeTemplates, 'Code-Vorlagen der IDE');
    Assert.IsTrue(mPage.ControlOf('Diagnose') = mPage.DiagnoseLog, 'Ablauf protokollieren');
    Assert.IsTrue(mPage.ControlOf('KnowledgeService') = mPage.KnowledgeService, 'Wissen anbieten');
    Assert.IsTrue(mPage.ControlOf('PopupLook') = mPage.PopupLookChoice, 'Darstellung der Popups');
    Assert.IsTrue(mPage.ControlOf('ListWidth') = mPage.AutoWidth, 'Breite automatisch');
    Assert.IsTrue(mPage.ControlOf('CompletionDocs') = mPage.CompletionDocs, 'Doku zum Eintrag');
    Assert.IsTrue(mPage.ControlOf('IndexExtraSourceFolders') is TEdit, 'Quellordner');
    Assert.IsTrue(mPage.ControlOf('CompletionExclude') is TEdit, 'Ausschlussliste');
    Assert.IsTrue(mPage.ControlOf('CompletionListMode') = mPage.ListModeChoice, 'Listenmodus');
    Assert.IsTrue(mPage.ControlOf(cPageCheckIde) = mPage.CheckIde, 'Jetzt prüfen');
    Assert.IsTrue(mPage.IdeStatus.Parent = mPage.CheckIde.Parent, 'Statuszeilen neben dem Knopf');
    Assert.IsNull(mPage.ControlOf('OpenDelayMs'), 'fest verdrahtet');
    Assert.IsNull(mPage.ControlOf('XmlDocExpand'), 'entfallen');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.MasterSwitchLocksAllOptions;
var
  mPage: TDpccSettingsPage;
  mEntry: TDpccSettingsPageEntry;
  mSettings: TDpccPluginSettings;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.OnRebuildIndex :=
      function: string
      begin
        Result := '';
      end;
    mPage.OnIdeStatus :=
      function: string
      begin
        Result := '';
      end;
    mPage.LoadFrom(PluginDefaults);
    for mEntry in mPage.Entries do
    begin
      Assert.IsTrue(mEntry.Control.Enabled, mEntry.Item.Name + ' an');
    end;
    // Ausgeschaltet geladen: alles darunter grau, auch die Beschriftungen.
    mSettings := PluginDefaults;
    mSettings.Mode := TDpccOperatingMode.Off;
    mPage.LoadFrom(mSettings);
    for mEntry in mPage.Entries do
    begin
      // Seit LOG1 bleibt auch „Ablauf protokollieren (Log)“ bedienbar.
      if (mEntry.Item.Name = 'OperatingMode') or (mEntry.Item.Name = cPageRebuildIndex) or
        (mEntry.Item.Name = cPageCheckIde) or (mEntry.Item.Name = 'Diagnose') then
      begin
        Assert.IsTrue(mEntry.Control.Enabled, mEntry.Item.Name + ' bleibt bedienbar');
        Continue;
      end;
      Assert.IsFalse(mEntry.Control.Enabled, mEntry.Item.Name + ' grau');
      if mEntry.Caption <> nil then
      begin
        Assert.IsFalse(mEntry.Caption.Enabled, mEntry.Item.Name + ': Beschriftung grau');
      end;
    end;
    // Klick auf den Hauptschalter gibt alles wieder frei.
    mPage.Mode := TDpccOperatingMode.Plugin;
    for mEntry in mPage.Entries do
    begin
      Assert.IsTrue(mEntry.Control.Enabled, mEntry.Item.Name + ' wieder an');
    end;
    // Server gibt dasselbe frei wie Plugin (dieselben Fenster von dpcc), auch aus Aus heraus.
    mPage.Mode := TDpccOperatingMode.Off;
    mPage.ServerExe := 'X:\dpcc\server\win64\dpcc.LspServer.exe';
    mPage.Mode := TDpccOperatingMode.Server;
    for mEntry in mPage.Entries do
    begin
      Assert.IsTrue(mEntry.Control.Enabled, mEntry.Item.Name + ' in Server an');
      if mEntry.Caption <> nil then
      begin
        Assert.IsTrue(mEntry.Caption.Enabled, mEntry.Item.Name + ': Beschriftung in Server an');
      end;
    end;
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.ControlOf('IndexExtraSourceFolders').Enabled, 'Quellordner nach Klick grau');
    Assert.IsFalse(mPage.ResetHistory.Enabled, 'Verlauf zurücksetzen nach Klick grau');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.ModeChangedOnlyForUserChoice;
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mCalls: Integer;
  mSeen: TDpccOperatingMode;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    mCalls := 0;
    mSeen := TDpccOperatingMode.Off;
    mPage.ServerExe := 'X:\dpcc\server\win64\dpcc.LspServer.exe';
    mPage.OnModeChanged :=
      procedure
      begin
        Inc(mCalls);
        mSeen := mPage.Mode;
      end;
    mSettings := PluginDefaults;
    mSettings.Mode := TDpccOperatingMode.Plugin;
    mPage.LoadFrom(mSettings);
    Assert.AreEqual(0, mCalls, 'LoadFrom');
    mPage.ShowMode(TDpccOperatingMode.Off);
    Assert.AreEqual(0, mCalls, 'ShowMode');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPage.Mode), 'ShowMode gesetzt');
    Assert.IsFalse(mPage.ControlOf('IndexExtraSourceFolders').Enabled, 'Sperren nach ShowMode');
    // Wahl am Optionsfeld (wie ein Klick): einmal, mit der neuen Betriebsart.
    mPage.ModeButton[TDpccOperatingMode.Server].Checked := True;
    Assert.AreEqual(1, mCalls, 'Wahl Server');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSeen), 'neue Betriebsart');
    mPage.ModeButton[TDpccOperatingMode.Plugin].Checked := True;
    Assert.AreEqual(2, mCalls, 'Wahl Plugin');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSeen));
    Assert.IsTrue(mPage.ControlOf('IndexExtraSourceFolders').Enabled, 'Plugin gibt frei');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.OperatingModeChoice(AEnglish: Boolean);
const
  cCaptions: array[Boolean, TDpccOperatingMode] of string = (('Aus', 'Plugin', 'Server'), ('Off', 'Plugin', 'Server'));
  cDefaultMark: array[Boolean] of string = ('(Vorgabe)', '(default)');
var
  mPage: TDpccSettingsPage;
  mMode, mOther: TDpccOperatingMode;
  mSettings: TDpccPluginSettings;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(TDpccPluginSettings.Defaults);
    // Vorgabe nach der Installation: Server, und nur dort steht „(Vorgabe)“ bzw. „(default)“.
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPage.Mode), 'Vorgabe');
    Assert.IsTrue(EndsText(cDefaultMark[AEnglish], mPage.ModeButton[TDpccOperatingMode.Server].Caption),
      'Vorgabe an Server: ' + mPage.ModeButton[TDpccOperatingMode.Server].Caption);
    Assert.IsFalse(ContainsText(mPage.ModeButton[TDpccOperatingMode.Plugin].Caption, cDefaultMark[AEnglish]),
      'nicht an Plugin: ' + mPage.ModeButton[TDpccOperatingMode.Plugin].Caption);
    // Für die Prüfung ohne EXE: Server nicht gewählt (ein gewähltes Server bleibt wählbar).
    mSettings := PluginDefaults;
    mSettings.Mode := TDpccOperatingMode.Plugin;
    mPage.LoadFrom(mSettings);
    for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      Assert.IsTrue(StartsText(cCaptions[AEnglish, mMode] + ' – ', mPage.ModeButton[mMode].Caption),
        'Beschriftung: ' + mPage.ModeButton[mMode].Caption);
      // Eine Gruppe: alle in derselben Zeile.
      Assert.IsTrue(mPage.ModeButton[mMode].Parent = mPage.ModeButton[TDpccOperatingMode.Plugin].Parent, 'Gruppe');
      if mMode > Low(TDpccOperatingMode) then
      begin
        Assert.IsTrue(mPage.ModeButton[mMode].Top > mPage.ModeButton[Pred(mMode)].Top, 'untereinander');
      end;
    end;
    // Ohne dpcc.LspServer.exe: Server grau, Hinweis sichtbar und unter Server.
    Assert.IsFalse(mPage.ModeButton[TDpccOperatingMode.Server].Enabled, 'Server ohne EXE grau');
    Assert.IsTrue(mPage.ServerMissing.Visible, 'Hinweis ohne EXE');
    Assert.IsTrue(ContainsText(mPage.ServerMissing.Caption, 'dpcc.LspServer.exe'), mPage.ServerMissing.Caption);
    Assert.IsTrue(mPage.ServerMissing.Top > mPage.ModeButton[TDpccOperatingMode.Server].Top, 'Hinweis unter Server');
    // Mit EXE: wählbar, Hint mit dem Ort, kein Hinweis.
    mPage.ServerExe := 'X:\dpcc\server\win64\dpcc.LspServer.exe';
    Assert.IsTrue(mPage.ModeButton[TDpccOperatingMode.Server].Enabled, 'Server mit EXE');
    Assert.IsFalse(mPage.ServerMissing.Visible, 'kein Hinweis');
    Assert.IsTrue(ContainsText(mPage.ModeButton[TDpccOperatingMode.Server].Hint,
      'X:\dpcc\server\win64\dpcc.LspServer.exe'), 'Ort im Hint');
    // Die Sätze unter den Optionsfeldern: Server als eigener Prozess, keine Umleitung von DelphiLSP mehr.
    Assert.IsTrue(ContainsText(mPage.ModeButton[TDpccOperatingMode.Server].Caption, 'dpcc.LspServer.exe'),
      mPage.ModeButton[TDpccOperatingMode.Server].Caption);
    Assert.IsFalse(ContainsText(mPage.ModeButton[TDpccOperatingMode.Server].Caption, 'DelphiLSP'),
      mPage.ModeButton[TDpccOperatingMode.Server].Caption);
    // Plugin und Server geben die Optionen frei, Aus sperrt sie; jede Art geladen und gespeichert.
    for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      mSettings := PluginDefaults;
      mSettings.Mode := mMode;
      mPage.LoadFrom(mSettings);
      Assert.AreEqual(Ord(mMode), Ord(mPage.Mode), 'geladen');
      for mOther := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      begin
        Assert.IsTrue((mOther = mMode) = mPage.ModeButton[mOther].Checked, 'genau eine gewählt');
      end;
      Assert.IsTrue(TDpccOperatingModes.Works(mMode) = mPage.ControlOf('AutoParentheses').Enabled,
        'Optionen mit Plugin und Server');
      Assert.IsTrue(mPage.CheckIde.Enabled or not Assigned(mPage.OnIdeStatus), 'Jetzt prüfen unabhängig');
      Assert.IsTrue(mPage.DiagnoseLog.Enabled, 'Ablauf protokollieren unabhängig');
      mSettings := PluginDefaults;
      mPage.SaveTo(mSettings);
      Assert.AreEqual(Ord(mMode), Ord(mSettings.Mode), 'gespeichert');
      Assert.IsTrue((mMode = TDpccOperatingMode.Plugin) = mSettings.Enabled, 'Enabled abgeleitet');
    end;
    // Gespeichertes Server ohne EXE bleibt sichtbar gewählt (nicht still verloren).
    mPage.ServerExe := '';
    mSettings := PluginDefaults;
    mSettings.Mode := TDpccOperatingMode.Server;
    mPage.LoadFrom(mSettings);
    Assert.IsTrue(mPage.ModeButton[TDpccOperatingMode.Server].Checked, 'Server bleibt gewählt');
    Assert.IsTrue(mPage.ModeButton[TDpccOperatingMode.Server].Enabled, 'gewählt bleibt bedienbar');
    Assert.IsTrue(mPage.ServerMissing.Visible, 'mit Hinweis');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.TooltipCouplesDebugValues;
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    mSettings := PluginDefaults;
    mSettings.HoverTooltip := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.DebugHoverValues.Enabled, 'Tooltip aus geladen');
    Assert.IsTrue(mPage.DebugHoverValues.Checked, 'Wert bleibt');
    mPage.HoverTooltip.Checked := True;
    Assert.IsTrue(mPage.DebugHoverValues.Enabled, 'Tooltip an');
    mPage.HoverTooltip.Checked := False;
    Assert.IsFalse(mPage.DebugHoverValues.Enabled, 'Tooltip aus');
    // Hauptschalter aus sperrt auch mit eigenem Tooltip.
    mPage.HoverTooltip.Checked := True;
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.DebugHoverValues.Enabled, 'Hauptschalter aus');
    // Gespeichert wird der Wert trotzdem.
    mSettings := PluginDefaults;
    mSettings.DebugHoverValues := False;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.DebugHoverValues, 'Werte beim Debuggen gespeichert');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.LoadAndSaveRoundTrip;
var
  mPage: TDpccSettingsPage;
  mLoaded, mTarget: TDpccPluginSettings;
begin
  // Alle Werte der Seite abweichend von der Vorgabe.
  mLoaded := PluginDefaults;
  mLoaded.Mode := TDpccOperatingMode.Server;
  mLoaded.OpenAfterDot := False;
  mLoaded.ShowKeywords := False;
  mLoaded.AutoMinChars := 4;
  mLoaded.CompletionListMode := 'rest';
  mLoaded.VisibleRows := 13;
  mLoaded.ListWidth := 500;
  mLoaded.CompletionDocs := False;
  mLoaded.IdeTemplates := False;
  mLoaded.Learning := False;
  mLoaded.CompleteStatement := False;
  mLoaded.ListLevels := False;
  mLoaded.ChainProposals := False;
  mLoaded.KindFilter := False;
  mLoaded.AutoParentheses := False;
  // Vorgabe aus: abweichend an.
  mLoaded.ArgumentPlaceholders := True;
  mLoaded.CommitCharacters := False;
  mLoaded.AutoUses := False;
  mLoaded.ParameterHints := False;
  mLoaded.HoverTooltip := False;
  mLoaded.DebugHoverValues := False;
  mLoaded.PopupLook := TDpccLookLevel.Plain;
  mLoaded.IndexExtraSourceFolders := 'C:\A;C:\B';
  mLoaded.CtrlClickAssist := False;
  mLoaded.KnowledgeService := False;
  mLoaded.CompletionExclude := 'Winapi.*;*.TFoo';
  mLoaded.Diagnose := True;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(mLoaded);
    Assert.IsTrue(mPage.DiagnoseLog.Checked, 'Ablauf protokollieren');
    Assert.IsFalse(mPage.CtrlClickAssist.Checked, 'Strg+Klick: nachhelfen');
    Assert.IsFalse(mPage.KnowledgeService.Checked, 'Wissen anbieten');
    Assert.IsFalse(mPage.OpenAfterDot.Checked, 'Nach dem Punkt');
    Assert.IsFalse(mPage.Keywords.Checked, 'Reservierte Wörter');
    Assert.AreEqual(4, mPage.AutoMinCharsChoice.Choice, 'Auswahl ab Zeichen');
    Assert.AreEqual(Ord(TDpccLookLevel.Plain), mPage.PopupLookChoice.Choice, 'Darstellung der Popups');
    Assert.AreEqual(13 - TDpccPluginSettings.cMinVisibleRows, mPage.VisibleRowsChoice.Choice, 'Auswahl Zeilen');
    Assert.AreEqual(2, mPage.ListModeChoice.Choice, 'Listenmodus');
    Assert.IsFalse(mPage.AutoWidth.Checked, 'Breite automatisch');
    Assert.IsFalse(mPage.CompletionDocs.Checked, 'Doku zum Eintrag');
    Assert.IsFalse(mPage.IdeTemplates.Checked, 'Code-Vorlagen der IDE');
    Assert.IsFalse(mPage.CompleteStatement.Checked, 'Anweisung vervollständigen');
    Assert.IsFalse(mPage.ListLevels.Checked, 'gestufte Liste');
    Assert.IsFalse(mPage.ChainProposals.Checked, 'Kettenvorschläge');
    Assert.IsFalse(mPage.KindFilter.Checked, 'Art-Filter');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Checked, 'Argumente vorbelegen');
    // Gespeichert in die Vorgabe mit abweichenden Werten, die die Seite nicht zeigt (seit OPT2 nur noch die nur
    // gelesenen): Die bleiben.
    mTarget := PluginDefaults;
    mTarget.XmlDocMaxLines := 9;
    mTarget.LogNames := True;
    mPage.SaveTo(mTarget);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mTarget.Mode), 'Betriebsart');
    Assert.IsFalse(mTarget.Enabled, 'Enabled');
    Assert.IsFalse(mTarget.OpenAfterDot, 'OpenAfterDot');
    Assert.IsFalse(mTarget.ShowKeywords, 'ShowKeywords');
    Assert.AreEqual(4, mTarget.AutoMinChars, 'AutoMinChars');
    Assert.AreEqual('rest', mTarget.CompletionListMode, 'CompletionListMode');
    Assert.AreEqual(13, mTarget.VisibleRows, 'VisibleRows');
    Assert.AreEqual(500, mTarget.ListWidth, 'ListWidth');
    Assert.IsFalse(mTarget.CompletionDocs, 'CompletionDocs');
    Assert.IsFalse(mTarget.IdeTemplates, 'IdeTemplates');
    Assert.IsFalse(mTarget.Learning, 'Learning');
    Assert.IsFalse(mTarget.CompleteStatement, 'CompleteStatement');
    Assert.IsFalse(mTarget.ListLevels, 'ListLevels');
    Assert.IsFalse(mTarget.ChainProposals, 'ChainProposals');
    Assert.IsFalse(mTarget.KindFilter, 'KindFilter');
    Assert.IsFalse(mTarget.AutoParentheses, 'AutoParentheses');
    Assert.IsTrue(mTarget.ArgumentPlaceholders, 'ArgumentPlaceholders');
    Assert.IsFalse(mTarget.CommitCharacters, 'CommitCharacters');
    Assert.IsFalse(mTarget.AutoUses, 'AutoUses');
    Assert.IsFalse(mTarget.ParameterHints, 'ParameterHints');
    Assert.IsFalse(mTarget.HoverTooltip, 'HoverTooltip');
    Assert.IsFalse(mTarget.DebugHoverValues, 'DebugHoverValues');
    Assert.AreEqual(Ord(TDpccLookLevel.Plain), Ord(mTarget.PopupLook), 'PopupLook');
    Assert.AreEqual('C:\A;C:\B', mTarget.IndexExtraSourceFolders, 'IndexExtraSourceFolders');
    Assert.AreEqual('Winapi.*;*.TFoo', mTarget.CompletionExclude, 'CompletionExclude');
    Assert.IsTrue(mTarget.Diagnose, 'Diagnose');
    Assert.IsFalse(mTarget.CtrlClickAssist, 'CtrlClickAssist');
    Assert.IsFalse(mTarget.KnowledgeService, 'KnowledgeService');
    Assert.AreEqual(9, mTarget.XmlDocMaxLines, 'XmlDocMaxLines bleibt');
    Assert.IsTrue(mTarget.LogNames, 'LogNames bleibt');
    // Und zurück zur Vorgabe.
    mPage.LoadFrom(PluginDefaults);
    mTarget := mLoaded;
    mPage.SaveTo(mTarget);
    Assert.IsTrue(mTarget.Enabled, 'Enabled Vorgabe');
    Assert.IsTrue(mTarget.OpenAfterDot and mTarget.ShowKeywords, 'Vorgabe der beiden Schalter an');
    Assert.IsTrue(mTarget.IdeTemplates, 'IdeTemplates Vorgabe an');
    Assert.IsTrue(mTarget.CompleteStatement, 'CompleteStatement Vorgabe an');
    Assert.IsTrue(mTarget.ListLevels, 'ListLevels Vorgabe an');
    Assert.IsTrue(mTarget.ChainProposals, 'ChainProposals Vorgabe an');
    Assert.IsFalse(mTarget.ArgumentPlaceholders, 'ArgumentPlaceholders Vorgabe aus');
    Assert.AreEqual(PluginDefaults.AutoMinChars, mTarget.AutoMinChars, 'AutoMinChars Vorgabe');
    Assert.AreEqual(PluginDefaults.VisibleRows, mTarget.VisibleRows, 'VisibleRows Vorgabe');
    Assert.AreEqual(PluginDefaults.CompletionListMode, mTarget.CompletionListMode, 'Listenmodus');
    Assert.AreEqual(Ord(cDpccLookLevelDefault), Ord(mTarget.PopupLook), 'PopupLook Vorgabe');
    Assert.AreEqual(0, mTarget.ListWidth, 'ListWidth automatisch');
    Assert.AreEqual('', mTarget.IndexExtraSourceFolders, 'Quellordner leer');
    Assert.AreEqual('', mTarget.CompletionExclude, 'Ausschlussliste leer');
    Assert.IsFalse(mTarget.Diagnose, 'Diagnose Vorgabe aus');
    Assert.IsTrue(mTarget.CtrlClickAssist, 'CtrlClickAssist Vorgabe an');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.AutoWidthKeepsDraggedWidth;
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    mSettings := PluginDefaults;
    mSettings.ListWidth := 420;
    mPage.LoadFrom(mSettings);
    mPage.AutoWidth.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(0, mSettings.ListWidth, 'automatisch');
    mPage.AutoWidth.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(420, mSettings.ListWidth, 'gezogene Breite');
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.AutoWidth.Checked, 'Vorgabe automatisch');
    mPage.AutoWidth.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(TDpccPluginSettings.cMinListWidth + 160, mSettings.ListWidth, 'mittlere Breite');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.ResetHistoryButton;
var
  mPage: TDpccSettingsPage;
  mCalls: Integer;
begin
  mCalls := 0;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.OnResetHistory :=
      procedure
      begin
        Inc(mCalls);
      end;
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.ResetHistory.Enabled, 'bereit');
    mPage.ResetHistory.Click;
    Assert.AreEqual(1, mCalls, 'Aufrufe');
    Assert.IsFalse(mPage.ResetHistory.Enabled, 'nach dem Klick grau');
    // Auch Hauptschalter aus und wieder an gibt ihn nicht frei.
    mPage.Mode := TDpccOperatingMode.Off;
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsFalse(mPage.ResetHistory.Enabled, 'bleibt grau');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.RebuildIndexButton;
var
  mPage: TDpccSettingsPage;
  mCalls: Integer;
  mConfirm: Boolean;
begin
  mCalls := 0;
  mConfirm := False;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    Assert.IsFalse(mPage.Rebuild.Enabled, 'ohne Haken grau');
    mPage.ConfirmRebuild :=
      function: Boolean
      begin
        Result := mConfirm;
      end;
    mPage.OnRebuildIndex :=
      function: string
      begin
        Inc(mCalls);
        Result := 'neu aufgebaut';
      end;
    Assert.IsTrue(mPage.Rebuild.Enabled, 'mit Haken bereit');
    mPage.Rebuild.Click;
    Assert.AreEqual(0, mCalls, 'Rückfrage Nein');
    Assert.AreEqual('', mPage.RebuildInfo.Caption, 'keine Meldung');
    mConfirm := True;
    mPage.Rebuild.Click;
    Assert.AreEqual(1, mCalls, 'Rückfrage Ja');
    Assert.AreEqual('neu aufgebaut', mPage.RebuildInfo.Caption, 'Meldung');
    // Hängt nicht am Hauptschalter (wie bisher).
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsTrue(mPage.Rebuild.Enabled, 'Hauptschalter aus');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.RebuildIndexRunningState;
var
  mPage: TDpccSettingsPage;
  mCalls: Integer;
  mStatus: TDpccRebuildStatus;
begin
  mCalls := 0;
  mStatus := Default(TDpccRebuildStatus);
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    mPage.ConfirmRebuild :=
      function: Boolean
      begin
        Result := True;
      end;
    mPage.OnRebuildIndex :=
      function: string
      begin
        Inc(mCalls);
        mStatus.Running := True;
        mStatus.Text := 'running';
        Result := 'started';
      end;
    mPage.OnRebuildStatus :=
      function: TDpccRebuildStatus
      begin
        Result := mStatus;
      end;
    Assert.IsTrue(mPage.Rebuild.Enabled, 'bereit');
    mPage.Rebuild.Click;
    Assert.AreEqual(1, mCalls, 'angestoßen');
    Assert.IsFalse(mPage.Rebuild.Enabled, 'läuft: grau');
    Assert.AreEqual('running', mPage.RebuildInfo.Caption, 'Meldung während des Laufs');
    mPage.Rebuild.Click;
    Assert.AreEqual(1, mCalls, 'zweiter Klick tut nichts');
    // Abschluss im Hintergrund; die Seite sieht ihn bei der nächsten Abfrage (Timer).
    mStatus.Running := False;
    mStatus.Text := 'done';
    mPage.RefreshRebuild;
    Assert.IsTrue(mPage.Rebuild.Enabled, 'wieder frei');
    Assert.AreEqual('done', mPage.RebuildInfo.Caption, 'Meldung nach dem Abschluss');
  finally
    mPage.Free;
  end;
  // Seite neu geöffnet, während ein Neuaufbau läuft: sofort grau.
  mStatus.Running := True;
  mStatus.Text := 'running';
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    mPage.OnRebuildIndex :=
      function: string
      begin
        Result := '';
      end;
    mPage.OnRebuildStatus :=
      function: TDpccRebuildStatus
      begin
        Result := mStatus;
      end;
    Assert.IsFalse(mPage.Rebuild.Enabled, 'neu geöffnet: grau');
    Assert.AreEqual('running', mPage.RebuildInfo.Caption, 'neu geöffnet: Meldung');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.RebuildIndexRejected;
var
  mPage: TDpccSettingsPage;
  mCalls: Integer;
  mStatus: TDpccRebuildStatus;
begin
  mCalls := 0;
  mStatus := Default(TDpccRebuildStatus);
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    mPage.ConfirmRebuild :=
      function: Boolean
      begin
        Result := True;
      end;
    // Wie TDpccPageOptions nach der Ablehnung: läuft nicht, Zustand und Antwort mit eigenem Text statt „läuft …“.
    mPage.OnRebuildIndex :=
      function: string
      begin
        Inc(mCalls);
        mStatus.Running := False;
        mStatus.Text := 'rejected';
        Result := mStatus.Text;
      end;
    mPage.OnRebuildStatus :=
      function: TDpccRebuildStatus
      begin
        Result := mStatus;
      end;
    mPage.Rebuild.Click;
    Assert.AreEqual(1, mCalls, 'angestoßen');
    Assert.IsTrue(mPage.Rebuild.Enabled, 'abgelehnt: Knopf frei');
    Assert.AreEqual('rejected', mPage.RebuildInfo.Caption, 'abgelehnt: Meldung');
    // Nächste Abfrage (Timer) ändert nichts mehr.
    mPage.RefreshRebuild;
    Assert.IsTrue(mPage.Rebuild.Enabled, 'bleibt frei');
    Assert.AreEqual('rejected', mPage.RebuildInfo.Caption, 'bleibt ohne „läuft …“');
    mPage.Rebuild.Click;
    Assert.AreEqual(2, mCalls, 'erneut möglich');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.CheckIdeButton;
var
  mPage: TDpccSettingsPage;
  mCalls: Integer;
begin
  mCalls := 0;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    Assert.IsFalse(mPage.CheckIde.Enabled, 'ohne Haken grau');
    Assert.AreEqual('', mPage.IdeStatus.Caption, 'ohne Haken keine Zeilen');
    mPage.OnIdeStatus :=
      function: string
      begin
        Inc(mCalls);
        Result := 'Betriebsart dpcc' + sLineBreak + 'Lauf ' + IntToStr(mCalls);
      end;
    Assert.IsTrue(mPage.CheckIde.Enabled, 'mit Haken bereit');
    Assert.AreEqual(1, mCalls, 'beim Setzen gelesen');
    Assert.AreEqual('Betriebsart dpcc' + sLineBreak + 'Lauf 1', mPage.IdeStatus.Caption, 'Statuszeilen');
    mPage.CheckIde.Click;
    Assert.AreEqual(2, mCalls, 'Jetzt prüfen liest neu');
    Assert.IsTrue(EndsText('Lauf 2', mPage.IdeStatus.Caption), 'neue Zeilen');
    // Hängt nicht am Hauptschalter (wie „Index neu aufbauen“).
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsTrue(mPage.CheckIde.Enabled, 'Hauptschalter aus');
    mPage.OnIdeStatus := nil;
    Assert.IsFalse(mPage.CheckIde.Enabled, 'Haken entfernt');
    Assert.AreEqual('', mPage.IdeStatus.Caption, 'Zeilen geleert');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.PopupLookChoice(AEnglish: Boolean);
const
  cGerman: array[TDpccLookLevel] of string = ('Intensiv', 'Dezent', 'Unscheinbar');
  cEnglish: array[TDpccLookLevel] of string = ('Intense', 'Subtle', 'Plain');
var
  mPage: TDpccSettingsPage;
  mEntry: TDpccSettingsPageEntry;
  mIndex, mLookIndex: Integer;
  mLevel: TDpccLookLevel;
  mSettings: TDpccPluginSettings;
  mChoices: TArray<string>;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: letzte Option im Abschnitt Parameter-Hint und Tooltip, direkt danach beginnt der Abschnitt Index.
    mLookIndex := -1;
    for mIndex := 0 to High(mPage.Entries) do
    begin
      if mPage.Entries[mIndex].Item.Name = 'PopupLook' then
      begin
        mLookIndex := mIndex;
      end;
    end;
    Assert.IsTrue((mLookIndex > 0) and (mLookIndex < High(mPage.Entries)), 'Zeile vorhanden');
    mEntry := mPage.Entries[mLookIndex];
    Assert.AreEqual(Ord(psHints), Ord(mEntry.Item.Section), 'Abschnitt');
    Assert.AreEqual('DebugHoverValues', mPage.Entries[mLookIndex - 1].Item.Name, 'davor');
    Assert.AreEqual(Ord(psIndex), Ord(mPage.Entries[mLookIndex + 1].Item.Section), 'danach der Abschnitt Index');
    // Gebaut wie „Beim Tippen zeigen“: Beschriftung links in derselben Zeile, Auswahl in der Spalte der Felder.
    Assert.IsTrue(mEntry.Control = mPage.PopupLookChoice, 'Auswahl');
    Assert.IsNotNull(mEntry.Caption, 'Beschriftung');
    Assert.IsTrue(mEntry.Caption.Parent = mEntry.Control.Parent, 'Beschriftung in derselben Zeile');
    Assert.IsTrue(mEntry.Caption.FocusControl = mEntry.Control, 'Beschriftung führt zur Auswahl');
    Assert.AreEqual(mPage.ListModeChoice.Left, mEntry.Control.Left, 'Spalte der Felder');
    // Texte in der Reihenfolge von TDpccLookLevel.
    mChoices := mPage.PopupLookChoice.Choices;
    Assert.AreEqual(3, Integer(Length(mChoices)), 'Einträge');
    if AEnglish then
    begin
      Assert.AreEqual('Popup appearance:', mEntry.Caption.Caption, 'Beschriftung');
    end
    else
    begin
      Assert.AreEqual('Darstellung der Popups:', mEntry.Caption.Caption, 'Beschriftung');
    end;
    for mLevel := Low(TDpccLookLevel) to High(TDpccLookLevel) do
    begin
      if AEnglish then
      begin
        Assert.AreEqual(cEnglish[mLevel], mChoices[Ord(mLevel)], 'Eintrag ' + cEnglish[mLevel]);
      end
      else
      begin
        Assert.AreEqual(cGerman[mLevel], mChoices[Ord(mLevel)], 'Eintrag ' + cGerman[mLevel]);
      end;
    end;
    // Vorgabe: Dezent.
    mPage.LoadFrom(PluginDefaults);
    Assert.AreEqual(Ord(TDpccLookLevel.Subtle), mPage.PopupLookChoice.Choice, 'Vorgabe');
    // Jede Stufe auf die Seite und zurück in die Einstellungen.
    for mLevel := Low(TDpccLookLevel) to High(TDpccLookLevel) do
    begin
      mSettings := PluginDefaults;
      mSettings.PopupLook := mLevel;
      mPage.LoadFrom(mSettings);
      Assert.AreEqual(Integer(Ord(mLevel)), mPage.PopupLookChoice.Choice, 'geladen ' + cEnglish[mLevel]);
      mSettings := PluginDefaults;
      mPage.SaveTo(mSettings);
      Assert.AreEqual(Ord(mLevel), Ord(mSettings.PopupLook), 'gespeichert ' + cEnglish[mLevel]);
    end;
    // Auf der Seite gewählt.
    mPage.LoadFrom(PluginDefaults);
    mPage.PopupLookChoice.Choice := Ord(TDpccLookLevel.Intense);
    mSettings := PluginDefaults;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(Ord(TDpccLookLevel.Intense), Ord(mSettings.PopupLook), 'auf der Seite gewählt');
    // Ohne Auswahl bleibt der bisherige Wert.
    mPage.PopupLookChoice.Choice := -1;
    mSettings := PluginDefaults;
    mSettings.PopupLook := TDpccLookLevel.Plain;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(Ord(TDpccLookLevel.Plain), Ord(mSettings.PopupLook), 'ohne Auswahl');
    // Hängt am Hauptschalter wie alle Optionen.
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.PopupLookChoice.Enabled, 'Hauptschalter aus');
    Assert.IsFalse(mEntry.Caption.Enabled, 'Beschriftung grau');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.DiagnoseCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mLast: TDpccSettingsPageEntry;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: letztes Element der Seite, eine Einstellung im Abschnitt IDE, unter der Zeile von „Jetzt prüfen“.
    mLast := mPage.Entries[High(mPage.Entries)];
    Assert.AreEqual('Diagnose', mLast.Item.Name, 'letztes Element');
    Assert.AreEqual(Ord(psIde), Ord(mLast.Item.Section), 'Abschnitt IDE');
    Assert.IsTrue(mLast.Control = mPage.DiagnoseLog, 'Häkchen');
    Assert.IsTrue(mPage.DiagnoseLog.Parent.Top > mPage.CheckIde.Parent.Top, 'unter „Jetzt prüfen“');
    if AEnglish then
    begin
      Assert.AreEqual('Log the flow (log file)', mPage.DiagnoseLog.Caption, 'Beschriftung');
    end
    else
    begin
      Assert.AreEqual('Ablauf protokollieren (Log)', mPage.DiagnoseLog.Caption, 'Beschriftung');
    end;
    // Hint: ohne Datei der allgemeine Text, mit Datei zusätzlich die Zeile mit der Datei.
    Assert.IsTrue(mPage.DiagnoseLog.ShowHint, 'Hint an');
    Assert.IsTrue(mPage.DiagnoseLog.Hint <> '', 'Hint ohne Datei');
    Assert.IsFalse(ContainsText(mPage.DiagnoseLog.Hint, 'dpcc.IDE.Expert370.log'), 'noch keine Datei');
    mPage.DiagnoseFile := 'X:\Bpl\dpcc.IDE.Expert370.log';
    Assert.IsTrue(ContainsText(mPage.DiagnoseLog.Hint, 'X:\Bpl\dpcc.IDE.Expert370.log'), 'Datei im Hint');
    Assert.AreEqual('X:\Bpl\dpcc.IDE.Expert370.log', mPage.DiagnoseFile, 'Datei gemerkt');
    // Vorgabe aus; geladen und gespeichert über Diagnose.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsFalse(mPage.DiagnoseLog.Checked, 'Vorgabe aus');
    mSettings := PluginDefaults;
    mSettings.Diagnose := True;
    mPage.LoadFrom(mSettings);
    Assert.IsTrue(mPage.DiagnoseLog.Checked, 'geladen an');
    mPage.DiagnoseLog.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.Diagnose, 'auf der Seite ausgeschaltet');
    mPage.DiagnoseLog.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.Diagnose, 'auf der Seite eingeschaltet');
    // Hängt nicht am Hauptschalter: Das Protokoll zeigt gerade dann, warum dpcc nicht zuständig ist.
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsTrue(mPage.DiagnoseLog.Enabled, 'Hauptschalter aus');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

/// <summary>Der längste Satz, den die Messung bilden kann, in ALanguage: aus allen Kombinationen der Angaben (beide
/// Versionen, jede gewählte und jede Betriebsart vom Start, mit und ohne dpcc.LspServer.exe, sechsstellige
/// Prozessnummer, DelphiLSP daneben, jeder Stand des Sprachservers).</summary>
function LongestModeSentence(ALanguage: TDpccLanguage): string;
var
  mFacts: TDpccModeFacts;
  mVersion, mText: string;
  mChosen, mStart: TDpccOperatingMode;
  mExe, mUses, mAlive, mLsp: Boolean;
  mOwn: TDpccOwnServerState;
begin
  Result := '';
  for mVersion in ['23.0', '37.0'] do
    for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mExe := False to True do
          for mUses := False to True do
            for mAlive := False to True do
              for mLsp := False to True do
                for mOwn := Low(TDpccOwnServerState) to High(TDpccOwnServerState) do
                begin
                  mFacts := TDpccModeFacts.ForSession(mChosen, mStart, mVersion);
                  mFacts.ServerExeFound := mExe;
                  mFacts.UsesProcess := mUses;
                  mFacts.ProcessPid := 123456;
                  mFacts.ProcessAlive := mAlive;
                  mFacts.LspAlive := mLsp;
                  mFacts.Own := mOwn;
                  mText := TDpccModeState.Sentence(mFacts, ALanguage);
                  if Length(mText) > Length(Result) then
                  begin
                    Result := mText;
                  end;
                end;
end;

procedure TDpccSettingsPageTests.LabelsDoNotOverlapFields(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mEntry: TDpccSettingsPageEntry;
  mLeft: TControl;
  mRight: Integer;
  mSentence: string;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    // Schritt 3a: mit dem gemessenen Satz „wer antwortet“ in seiner längsten Fassung, damit die Höhen unten auch für
    // die Seite in der IDE gelten (dort setzt die IDE-Schicht den Rückruf).
    mSentence := LongestModeSentence(Low(TDpccLanguage));
    if AEnglish then
    begin
      mSentence := LongestModeSentence(High(TDpccLanguage));
    end;
    mPage.OnModeSentence :=
      function: string
      begin
        Result := mSentence;
      end;
    Assert.IsTrue(mPage.ModeSentence.Visible, 'Satz der Betriebsart sichtbar');
    Assert.IsTrue(AEnglish = StartsText('Off', mPage.ModeButton[TDpccOperatingMode.Off].Caption), 'Sprache');
    for mEntry in mPage.Entries do
    begin
      // Beschriftung links neben dem Feld: endet vor dem Feld.
      if (mEntry.Caption <> nil) and (mEntry.Caption.Parent = mEntry.Control.Parent) then
      begin
        mRight := mEntry.Caption.Left + mPage.TextWidthFor(mEntry.Caption, mEntry.Caption.Caption);
        Assert.IsTrue(mRight < mEntry.Control.Left, Format('%s: Beschriftung bis %d, Feld ab %d',
          [mEntry.Item.Name, mRight, mEntry.Control.Left]));
      end;
      // Kontrollkästchen fassen ihren Text.
      if mEntry.Control is TCheckBox then
      begin
        Assert.IsTrue(mEntry.Control.Width > mPage.TextWidthFor(mEntry.Control, TCheckBox(mEntry.Control).Caption),
          mEntry.Item.Name + ': Breite');
      end;
    end;
    // Elemente in derselben Zeile überlappen nicht.
    mLeft := mPage.ControlOf('VisibleRows');
    Assert.IsTrue(mPage.AutoWidth.Left >= mLeft.Left + mLeft.Width, 'Breite automatisch neben den Zeilen');
    mLeft := mPage.ControlOf('Learning');
    Assert.IsTrue(mPage.ResetHistory.Left >= mLeft.Left + mLeft.Width, 'Verlauf zurücksetzen neben dem Lernen');
    Assert.IsTrue(mPage.ResetHistory.Width > mPage.TextWidthFor(mPage.ResetHistory, mPage.ResetHistory.Caption),
      'Knopf fasst Text');
    Assert.IsTrue(mPage.Rebuild.Width > mPage.TextWidthFor(mPage.Rebuild, mPage.Rebuild.Caption), 'Knopf fasst Text');
    Assert.IsTrue(mPage.CheckIde.Width > mPage.TextWidthFor(mPage.CheckIde, mPage.CheckIde.Caption),
      'Jetzt prüfen fasst Text');
    Assert.IsTrue(mPage.IdeStatus.Left >= mPage.CheckIde.Left + mPage.CheckIde.Width, 'Statuszeilen neben dem Knopf');
    // Gleiche Einrückung der Optionen; „Werte beim Debuggen“ tiefer als „Eigener Tooltip“.
    Assert.AreEqual(mPage.ControlOf('AutoParentheses').Left, mPage.ControlOf('ParameterHints').Left, 'Einrückung');
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.ControlOf('HoverTooltip').Left, 'Einrückung');
    Assert.IsTrue(mPage.DebugHoverValues.Left > mPage.HoverTooltip.Left, 'Unterpunkt eingerückt');
    Assert.AreEqual(mPage.DebugHoverValues.Left, mPage.ArgumentPlaceholders.Left, 'Unterpunkt der Klammern');
    Assert.IsTrue(mPage.ControlOf('AutoParentheses').Left > mPage.ModeButton[TDpccOperatingMode.Off].Left,
      'unter der Überschrift');
    // Passt ohne Rollen in einen Bereich üblicher Größe (bei 96 dpi etwa 640 Punkte hoch und 520 breit; seit IDECHECK
    // mit dem Abschnitt IDE, vorher 500; seit LOOK1 mit der Zeile „Darstellung der Popups“, vorher 580; seit LOG1 mit
    // der Zeile „Ablauf protokollieren (Log)“, vorher 610; seit der Betriebsart mit drei Optionsfeldern samt
    // erklärenden Sätzen und dem Hinweis zur fehlenden dpcc.LspServer.exe 900, vorher 640; seit CI-OPT mit zwei
    // Zeilen mehr im Abschnitt Vervollständigung 950; seit den Sätzen zu sofort bzw. nach dem Neustart je Delphi-Version
    // 990; seit den IDE-Vorlagen mit einer Zeile mehr im Abschnitt Vervollständigung 1015; seit K1 mit dem Schalter
    // für „Anweisung vervollständigen“ 1040; seit K2 mit „Argumente beim Übernehmen vorbelegen“ 1065; der gemessene
    // Satz aus Schritt 3a braucht zwei Zeilen, dafür ist der Satz zu Server um zwei Zeilen gekürzt, die Grenze
    // bleibt; seit T6 mit Beschriftung und Feld der Ausschlussliste 1095, seit K5 mit „Weiteres Strg+Leertaste zeigt
    // mehr“ 1120, seit K7 mit „Ketten zum erwarteten Typ vorschlagen“ 1145, seit AF mit „Liste nach Art filtern“
    // 1170, seit dem Wissensdienst mit „Wissen für andere Plugins anbieten“ 1195, gemessen 1184 bei 96 dpi).
    // Der Bereich der IDE rollt, wenn er kleiner ist.
    Assert.IsTrue(mPage.Height <= mPage.ScaleValue(1195), 'Höhe ' + IntToStr(mPage.Height));
    // CI-OPT: die beiden Häkchen eingerückt wie die übrigen Optionen.
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.OpenAfterDot.Left, 'Einrückung Nach dem Punkt');
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.Keywords.Left, 'Einrückung Reservierte Wörter');
    // Die Sätze der Betriebsart brechen in der Breite der Seite um, nicht in einer schmalen Ersatzbreite (seit dem
    // Abgleich der beiden Optionsstellen mit „sofort, wenn das Feld mitgegangen ist, sonst nach dem Neustart“ 380,
    // vorher 300).
    Assert.IsTrue(mPage.ModeButton[TDpccOperatingMode.Server].Parent.Height <= mPage.ScaleValue(380),
      'Zeile der Betriebsart ' + IntToStr(mPage.ModeButton[TDpccOperatingMode.Server].Parent.Height));
    // LOG1: Das Häkchen im Abschnitt IDE eingerückt wie die übrigen Optionen.
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.DiagnoseLog.Left, 'Einrückung Ablauf protokollieren');
    Assert.IsTrue(mPage.ResetHistory.Left + mPage.ResetHistory.Width <= mPage.ScaleValue(520),
      'Breite der Lernen-Zeile ' + IntToStr(mPage.ResetHistory.Left + mPage.ResetHistory.Width));
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.ServerModeKeepsAllOptionsEditable;
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mEntry: TDpccSettingsPageEntry;
  mMode: TDpccOperatingMode;
  mAutoUses: TCheckBox;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mServer: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  TDpccStrings.Language := Low(TDpccLanguage);
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.ServerExe := 'X:\dpcc\server\win64\dpcc.LspServer.exe';
    mAutoUses := mPage.ControlOf('AutoUses') as TCheckBox;
    Assert.IsTrue(mAutoUses.ShowHint, 'Hint an');
    Assert.IsTrue(ContainsText(mAutoUses.Hint, 'nur der Name ohne uses-Eintrag'), mAutoUses.Hint);
    Assert.IsTrue(ContainsText(mAutoUses.Hint, 'completion.autoUses'), mAutoUses.Hint);
    // Der Server-Betrieb über die Fenster der IDE ist entfallen: kein eigener Satz dazu mehr.
    Assert.IsFalse(ContainsText(mAutoUses.Hint, 'Server-Betrieb'), mAutoUses.Hint);
    Assert.IsFalse(ContainsText(mPage.Keywords.Hint, 'Server-Betrieb'), mPage.Keywords.Hint);
    // Sperrregeln je Betriebsart: Plugin und Server gleich, Aus grau.
    for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      mSettings := PluginDefaults;
      mSettings.Mode := mMode;
      mPage.LoadFrom(mSettings);
      for mEntry in mPage.Entries do
      begin
        if (mEntry.Item.Name = 'OperatingMode') or (mEntry.Item.Name = cPageRebuildIndex) or
          (mEntry.Item.Name = cPageCheckIde) or (mEntry.Item.Name = 'Diagnose') or
          (mEntry.Item.Name = cPageResetHistory) or (mEntry.Item.Name = 'DebugHoverValues') then
        begin
          Continue;
        end;
        Assert.IsTrue(TDpccOperatingModes.Works(mMode) = mEntry.Control.Enabled,
          Format('%s in Betriebsart %d', [mEntry.Item.Name, Ord(mMode)]));
        if mEntry.Caption <> nil then
        begin
          Assert.IsTrue(mEntry.Control.Enabled = mEntry.Caption.Enabled, mEntry.Item.Name + ': Beschriftung');
        end;
      end;
    end;
    // Speichern mit OK im Server-Betrieb: beide aus, in settings.json für den Server.
    mSettings := PluginDefaults;
    mSettings.Mode := TDpccOperatingMode.Server;
    mPage.LoadFrom(mSettings);
    Assert.IsTrue(mAutoUses.Checked and mPage.Keywords.Checked, 'Vorgabe an');
    mAutoUses.Checked := False;
    mPage.Keywords.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSettings.Mode), 'Betriebsart');
    Assert.IsFalse(mSettings.AutoUses or mSettings.ShowKeywords, 'gespeichert aus');
    mRouted := TDpccRoutedSettingsStore.Create(TDpccMemorySettingsStore.Create, '{"language": "de"}');
    mStore := mRouted;
    mSettings.Save(mStore);
    mServer := TConfigurationParser.Parse(mRouted.Text, mIssues);
    Assert.AreEqual(0, Integer(Length(mIssues)), mRouted.Text);
    Assert.IsFalse(mServer.Completion.AutoUses, 'Server: completion.autoUses aus');
    Assert.IsFalse(mServer.Completion.Keywords, 'Server: completion.keywords aus');
    // Wieder an: die Datei folgt.
    mAutoUses.Checked := True;
    mPage.Keywords.Checked := True;
    mPage.SaveTo(mSettings);
    mSettings.Save(mStore);
    mServer := TConfigurationParser.Parse(mRouted.Text, mIssues);
    Assert.IsTrue(mServer.Completion.AutoUses and mServer.Completion.Keywords, 'wieder an: ' + mRouted.Text);
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.CompletionSwitchesCheckBoxes(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mFirst: TDpccSettingsPageEntry;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: „Nach dem Punkt“ erste Option des Abschnitts Vervollständigung, „Reservierte Wörter“ direkt vor dem
    // Lernen.
    mFirst := mPage.Entries[1];
    Assert.AreEqual('OpenAfterDot', mFirst.Item.Name, 'erste Option');
    Assert.AreEqual(Ord(psCompletion), Ord(mFirst.Item.Section), 'Abschnitt');
    Assert.IsTrue(mFirst.Control = mPage.OpenAfterDot, 'Häkchen');
    Assert.IsTrue(mPage.Keywords.Parent.Top < mPage.ControlOf('Learning').Parent.Top, 'vor dem Lernen');
    Assert.IsTrue(mPage.Keywords.Parent.Top > mPage.AutoWidth.Parent.Top, 'nach den sichtbaren Zeilen');
    if AEnglish then
    begin
      Assert.AreEqual('Open automatically after the dot', mPage.OpenAfterDot.Caption, 'Beschriftung');
      Assert.AreEqual('Show reserved words in the list', mPage.Keywords.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.OpenAfterDot.Hint, 'without a restart'), mPage.OpenAfterDot.Hint);
      Assert.IsTrue(ContainsText(mPage.Keywords.Hint, 'completion.keywords'), mPage.Keywords.Hint);
    end
    else
    begin
      Assert.AreEqual('Nach dem Punkt automatisch öffnen', mPage.OpenAfterDot.Caption, 'Beschriftung');
      Assert.AreEqual('Reservierte Wörter in der Liste zeigen', mPage.Keywords.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.OpenAfterDot.Hint, 'ohne Neustart'), mPage.OpenAfterDot.Hint);
      Assert.IsTrue(ContainsText(mPage.OpenAfterDot.Hint, 'Strg+Leertaste'), mPage.OpenAfterDot.Hint);
      Assert.IsTrue(ContainsText(mPage.Keywords.Hint, 'completion.keywords'), mPage.Keywords.Hint);
      Assert.IsTrue(ContainsText(mPage.Keywords.Hint, 'ohne Neustart'), mPage.Keywords.Hint);
    end;
    Assert.IsTrue(mPage.OpenAfterDot.ShowHint and mPage.Keywords.ShowHint, 'Hint an');
    // Vorgabe an; geladen und gespeichert.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.OpenAfterDot.Checked and mPage.Keywords.Checked, 'Vorgabe an');
    mSettings := PluginDefaults;
    mSettings.OpenAfterDot := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.OpenAfterDot.Checked, 'geladen aus');
    Assert.IsTrue(mPage.Keywords.Checked, 'unabhängig');
    mPage.OpenAfterDot.Checked := True;
    mPage.Keywords.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.OpenAfterDot, 'gespeichert an');
    Assert.IsFalse(mSettings.ShowKeywords, 'gespeichert aus');
    // Merker der Übernahme zeigt die Seite nicht; SaveTo lässt sie stehen.
    mSettings.OpenAfterDotAdopted := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.OpenAfterDotAdopted, 'Merker bleibt');
    // Gesperrt in Aus; in Server wie in Plugin bedienbar (dieselben Fenster von dpcc).
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.OpenAfterDot.Enabled or mPage.Keywords.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.OpenAfterDot.Enabled, 'Server: Nach dem Punkt bedienbar');
    Assert.IsTrue(mPage.Keywords.Enabled, 'Server: Reservierte Wörter bedienbar');
    // Die IDE-Option „Reservierte Wörter anzeigen“ spielte nur für die Liste der IDE eine Rolle.
    Assert.IsFalse(ContainsText(mPage.Keywords.Hint, 'Show reserved words” is on') or
      ContainsText(mPage.Keywords.Hint, 'Reservierte Wörter anzeigen'), mPage.Keywords.Hint);
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsTrue(mPage.OpenAfterDot.Enabled and mPage.Keywords.Enabled, 'Plugin: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.IdeTemplatesCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: direkt hinter „Reservierte Wörter“, vor dem Lernen, eingerückt wie die übrigen Optionen.
    Assert.IsTrue(mPage.ControlOf(TDpccPluginSettings.cIdeTemplatesName) = mPage.IdeTemplates, 'ControlOf');
    Assert.IsTrue(mPage.IdeTemplates.Parent.Top > mPage.Keywords.Parent.Top, 'nach den reservierten Wörtern');
    Assert.IsTrue(mPage.IdeTemplates.Parent.Top < mPage.ControlOf('Learning').Parent.Top, 'vor dem Lernen');
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.IdeTemplates.Left, 'Einrückung');
    if AEnglish then
    begin
      Assert.AreEqual('Show the IDE''s code templates in the list', mPage.IdeTemplates.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.IdeTemplates.Hint, 'without a restart'), mPage.IdeTemplates.Hint);
    end
    else
    begin
      Assert.AreEqual('Code-Vorlagen der IDE in der Liste zeigen', mPage.IdeTemplates.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.IdeTemplates.Hint, 'ohne Neustart'), mPage.IdeTemplates.Hint);
    end;
    Assert.IsTrue(mPage.IdeTemplates.ShowHint, 'Hint an');
    // Vorgabe an; geladen und gespeichert.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.IdeTemplates.Checked, 'Vorgabe an');
    mSettings := PluginDefaults;
    mSettings.IdeTemplates := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.IdeTemplates.Checked, 'geladen aus');
    Assert.IsTrue(mPage.Keywords.Checked, 'unabhängig');
    mPage.IdeTemplates.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.IdeTemplates, 'gespeichert an');
    mPage.IdeTemplates.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.IdeTemplates, 'gespeichert aus');
    // In Aus grau; in Server wie in Plugin frei.
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.IdeTemplates.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.IdeTemplates.Enabled, 'Server: frei');
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsTrue(mPage.IdeTemplates.Enabled, 'Plugin: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.CtrlClickAssistCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mRow: TWinControl;
  mHidden, mSpace: Integer;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: Abschnitt IDE, unter „Jetzt prüfen“ und über „Ablauf protokollieren“, eingerückt wie die übrigen.
    Assert.IsTrue(mPage.ControlOf(TDpccPluginSettings.cCtrlClickAssistName) = mPage.CtrlClickAssist, 'ControlOf');
    mRow := mPage.CtrlClickAssist.Parent;
    Assert.IsTrue(mRow.Top > mPage.CheckIde.Parent.Top, 'unter „Jetzt prüfen“');
    Assert.IsTrue(mRow.Top < mPage.DiagnoseLog.Parent.Top, 'über „Ablauf protokollieren“');
    Assert.AreEqual(mPage.DiagnoseLog.Left, mPage.CtrlClickAssist.Left, 'Einrückung');
    if AEnglish then
    begin
      Assert.AreEqual('Ctrl+click: help out when the IDE does not jump', mPage.CtrlClickAssist.Caption,
        'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.CtrlClickAssist.Hint, 'Delphi 12'), mPage.CtrlClickAssist.Hint);
      Assert.IsTrue(ContainsText(mPage.CtrlClickAssist.Hint, 'without a restart'), mPage.CtrlClickAssist.Hint);
    end
    else
    begin
      Assert.AreEqual('Strg+Klick: nachhelfen, wenn die IDE nicht springt', mPage.CtrlClickAssist.Caption,
        'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.CtrlClickAssist.Hint, 'Delphi 12'), mPage.CtrlClickAssist.Hint);
      Assert.IsTrue(ContainsText(mPage.CtrlClickAssist.Hint, 'ohne Neustart'), mPage.CtrlClickAssist.Hint);
    end;
    Assert.IsTrue(mPage.CtrlClickAssist.ShowHint, 'Hint an');
    // Ohne Zutun der IDE-Schicht (dpcc ist der Code-Insight-Manager, Delphi 13): Zeile verborgen, ohne Höhe.
    Assert.IsFalse(mPage.CtrlClickAssistShown, 'Vorgabe: gilt hier nicht');
    Assert.IsFalse(mRow.Visible, 'Zeile verborgen');
    mHidden := mPage.Height;
    mSpace := mRow.Height + mRow.Margins.Top + mRow.Margins.Bottom;
    // Wo es gilt (Delphi 12): Zeile sichtbar, die Seite wächst um genau diese Zeile; zurück ebenso.
    mPage.CtrlClickAssistShown := True;
    Assert.IsTrue(mRow.Visible, 'Zeile sichtbar');
    Assert.AreEqual(mHidden + mSpace, mPage.Height, 'Seite wächst um die Zeile');
    Assert.IsTrue(mRow.Top > mPage.CheckIde.Parent.Top, 'sichtbar unter „Jetzt prüfen“');
    Assert.IsTrue(mRow.Top < mPage.DiagnoseLog.Parent.Top, 'sichtbar über „Ablauf protokollieren“');
    mPage.CtrlClickAssistShown := True;
    Assert.AreEqual(mHidden + mSpace, mPage.Height, 'zweimal gesetzt: keine weitere Höhe');
    mPage.CtrlClickAssistShown := False;
    Assert.IsFalse(mRow.Visible, 'wieder verborgen');
    Assert.AreEqual(mHidden, mPage.Height, 'Seite wieder so hoch wie zuvor');
    mPage.CtrlClickAssistShown := True;
    // Vorgabe an; geladen und gespeichert.
    Assert.IsTrue(TDpccPluginSettings.Defaults.CtrlClickAssist, 'Vorgabe der Einstellung');
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.CtrlClickAssist.Checked, 'Vorgabe an');
    mSettings := PluginDefaults;
    mSettings.CtrlClickAssist := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.CtrlClickAssist.Checked, 'geladen aus');
    Assert.IsFalse(mPage.DiagnoseLog.Checked, 'unabhängig vom Protokoll');
    mPage.CtrlClickAssist.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.CtrlClickAssist, 'gespeichert an');
    mPage.CtrlClickAssist.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.CtrlClickAssist, 'gespeichert aus');
    // Verborgen bleibt der geladene Wert erhalten (OK in Delphi 13 ändert ihn nicht).
    mPage.CtrlClickAssistShown := False;
    mPage.LoadFrom(mSettings);
    mSettings.CtrlClickAssist := True;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.CtrlClickAssist, 'verborgen: geladener Wert aus bleibt');
    mSettings.CtrlClickAssist := True;
    mPage.LoadFrom(mSettings);
    mSettings.CtrlClickAssist := False;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.CtrlClickAssist, 'verborgen: geladener Wert an bleibt');
    // In Aus grau; in Server wie in Plugin frei.
    mPage.CtrlClickAssistShown := True;
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.CtrlClickAssist.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.CtrlClickAssist.Enabled, 'Server: frei');
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsTrue(mPage.CtrlClickAssist.Enabled, 'Plugin: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.ArgumentPlaceholdersCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
  mParentheses: TCheckBox;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: direkt unter „Klammern bei Methoden ergänzen“, vor „Übernehmen mit …“, tiefer eingerückt als die Klammern.
    mParentheses := mPage.ControlOf('AutoParentheses') as TCheckBox;
    Assert.IsTrue(mPage.ControlOf(TDpccPluginSettings.cArgumentPlaceholdersName) = mPage.ArgumentPlaceholders,
      'ControlOf');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Parent.Top > mParentheses.Parent.Top, 'nach den Klammern');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Parent.Top < mPage.ControlOf('CommitCharacters').Parent.Top,
      'vor Übernehmen mit');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Left > mParentheses.Left, 'Unterpunkt eingerückt');
    if AEnglish then
    begin
      Assert.AreEqual('Prefill arguments on accept', mPage.ArgumentPlaceholders.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.ArgumentPlaceholders.Hint, 'placeholder for each parameter'),
        mPage.ArgumentPlaceholders.Hint);
      Assert.IsTrue(ContainsText(mPage.ArgumentPlaceholders.Hint, 'without a restart'),
        mPage.ArgumentPlaceholders.Hint);
    end
    else
    begin
      Assert.AreEqual('Argumente beim Übernehmen vorbelegen', mPage.ArgumentPlaceholders.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.ArgumentPlaceholders.Hint, 'Platzhalter je Parameter'),
        mPage.ArgumentPlaceholders.Hint);
      Assert.IsTrue(ContainsText(mPage.ArgumentPlaceholders.Hint, 'ohne Neustart'), mPage.ArgumentPlaceholders.Hint);
    end;
    Assert.IsTrue(mPage.ArgumentPlaceholders.ShowHint, 'Hint an');
    // Vorgabe aus; geladen und gespeichert.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsFalse(mPage.ArgumentPlaceholders.Checked, 'Vorgabe aus');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Enabled, 'mit Klammern frei');
    mSettings := PluginDefaults;
    mSettings.ArgumentPlaceholders := True;
    mPage.LoadFrom(mSettings);
    Assert.IsTrue(mPage.ArgumentPlaceholders.Checked, 'geladen an');
    Assert.IsTrue(mParentheses.Checked, 'Klammern unabhängig');
    mPage.ArgumentPlaceholders.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.ArgumentPlaceholders, 'gespeichert aus');
    mPage.ArgumentPlaceholders.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.ArgumentPlaceholders, 'gespeichert an');
    // Ohne Klammern grau; der Wert bleibt und wird gespeichert.
    mParentheses.Checked := False;
    Assert.IsFalse(mPage.ArgumentPlaceholders.Enabled, 'Klammern aus: grau');
    Assert.IsTrue(mPage.ArgumentPlaceholders.Checked, 'Wert bleibt');
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.ArgumentPlaceholders, 'gespeichert trotz grau');
    Assert.IsFalse(mSettings.AutoParentheses, 'Klammern aus gespeichert');
    mParentheses.Checked := True;
    Assert.IsTrue(mPage.ArgumentPlaceholders.Enabled, 'Klammern an: frei');
    mSettings := PluginDefaults;
    mSettings.AutoParentheses := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.ArgumentPlaceholders.Enabled, 'Klammern aus geladen: grau');
    // In Aus grau, auch mit Klammern; in Server wie in Plugin frei.
    mParentheses.Checked := True;
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.ArgumentPlaceholders.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.ArgumentPlaceholders.Enabled, 'Server: frei');
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsTrue(mPage.ArgumentPlaceholders.Enabled, 'Plugin: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.ChainProposalsCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: direkt unter der gestuften Liste, vor dem Abschnitt Beim Übernehmen, tiefer eingerückt.
    Assert.IsTrue(mPage.ControlOf(TDpccPluginSettings.cChainProposalsName) = mPage.ChainProposals, 'ControlOf');
    Assert.IsTrue(mPage.ChainProposals.Parent.Top > mPage.ListLevels.Parent.Top, 'nach der gestuften Liste');
    Assert.IsTrue(mPage.ChainProposals.Parent.Top < mPage.ControlOf('AutoParentheses').Parent.Top,
      'vor den Klammern');
    Assert.IsTrue(mPage.ChainProposals.Left > mPage.ListLevels.Left, 'Unterpunkt eingerückt');
    if AEnglish then
    begin
      Assert.AreEqual('Suggest chains for the expected type', mPage.ChainProposals.Caption, 'Beschriftung');
    end
    else
    begin
      Assert.AreEqual('Ketten zum erwarteten Typ vorschlagen', mPage.ChainProposals.Caption, 'Beschriftung');
    end;
    Assert.IsTrue(ContainsText(mPage.ChainProposals.Hint, 'completion.chainProposals'), mPage.ChainProposals.Hint);
    Assert.IsTrue(ContainsText(mPage.ChainProposals.Hint, 'Customer.Address.City'), mPage.ChainProposals.Hint);
    Assert.IsTrue(mPage.ChainProposals.ShowHint, 'Hint an');
    // Vorgabe an; geladen und gespeichert.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.ChainProposals.Checked, 'Vorgabe an');
    Assert.IsTrue(mPage.ChainProposals.Enabled, 'mit gestufter Liste frei');
    mSettings := PluginDefaults;
    mSettings.ChainProposals := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.ChainProposals.Checked, 'geladen aus');
    mPage.ChainProposals.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.ChainProposals, 'gespeichert an');
    // Ohne gestufte Liste grau; der Wert bleibt und wird gespeichert.
    mPage.ListLevels.Checked := False;
    Assert.IsFalse(mPage.ChainProposals.Enabled, 'gestufte Liste aus: grau');
    Assert.IsTrue(mPage.ChainProposals.Checked, 'Wert bleibt');
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.ChainProposals, 'gespeichert trotz grau');
    mPage.ListLevels.Checked := True;
    Assert.IsTrue(mPage.ChainProposals.Enabled, 'gestufte Liste an: frei');
    // In Aus grau; in Server wie in Plugin frei.
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.ChainProposals.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.ChainProposals.Enabled, 'Server: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;
procedure TDpccSettingsPageTests.CompleteStatementCheckBox(AEnglish: Boolean);
var
  mPage: TDpccSettingsPage;
  mSettings: TDpccPluginSettings;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  mPage := TDpccSettingsPage.Create(nil);
  try
    // Lage: zuletzt im Abschnitt Vervollständigung, unter dem Lernen, vor „Klammern bei Methoden ergänzen“.
    Assert.IsTrue(mPage.ControlOf(TDpccPluginSettings.cCompleteStatementName) = mPage.CompleteStatement, 'ControlOf');
    Assert.IsTrue(mPage.CompleteStatement.Parent.Top > mPage.ControlOf('Learning').Parent.Top, 'nach dem Lernen');
    Assert.IsTrue(mPage.CompleteStatement.Parent.Top < mPage.ControlOf('AutoParentheses').Parent.Top,
      'vor Beim Übernehmen');
    Assert.AreEqual(mPage.ControlOf('Learning').Left, mPage.CompleteStatement.Left, 'Einrückung');
    if AEnglish then
    begin
      Assert.AreEqual('“Complete statement” command (Alt+Enter)', mPage.CompleteStatement.Caption, 'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.CompleteStatement.Hint, 'without a restart'), mPage.CompleteStatement.Hint);
      Assert.IsTrue(ContainsText(mPage.CompleteStatement.Hint, 'Plugin and Server'), mPage.CompleteStatement.Hint);
    end
    else
    begin
      Assert.AreEqual('Befehl „Anweisung vervollständigen“ (Alt+Eingabe)', mPage.CompleteStatement.Caption,
        'Beschriftung');
      Assert.IsTrue(ContainsText(mPage.CompleteStatement.Hint, 'ohne Neustart'), mPage.CompleteStatement.Hint);
      Assert.IsTrue(ContainsText(mPage.CompleteStatement.Hint, 'Plugin und Server'), mPage.CompleteStatement.Hint);
    end;
    Assert.IsTrue(mPage.CompleteStatement.ShowHint, 'Hint an');
    // Vorgabe an; geladen und gespeichert.
    mPage.LoadFrom(PluginDefaults);
    Assert.IsTrue(mPage.CompleteStatement.Checked, 'Vorgabe an');
    mSettings := PluginDefaults;
    mSettings.CompleteStatement := False;
    mPage.LoadFrom(mSettings);
    Assert.IsFalse(mPage.CompleteStatement.Checked, 'geladen aus');
    mPage.CompleteStatement.Checked := True;
    mPage.SaveTo(mSettings);
    Assert.IsTrue(mSettings.CompleteStatement, 'gespeichert an');
    mPage.CompleteStatement.Checked := False;
    mPage.SaveTo(mSettings);
    Assert.IsFalse(mSettings.CompleteStatement, 'gespeichert aus');
    // Plugin und Server: frei; Aus: grau.
    mPage.Mode := TDpccOperatingMode.Off;
    Assert.IsFalse(mPage.CompleteStatement.Enabled, 'Aus: grau');
    mPage.Mode := TDpccOperatingMode.Server;
    Assert.IsTrue(mPage.CompleteStatement.Enabled, 'Server: frei');
    mPage.Mode := TDpccOperatingMode.Plugin;
    Assert.IsTrue(mPage.CompleteStatement.Enabled, 'Plugin: frei');
  finally
    mPage.Free;
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccSettingsPageTests.InfoLabelsUseDialogFont;
var
  mPage: TDpccSettingsPage;
  mIndex, mCount: Integer;
  mLabel: TLabel;
begin
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.Font.Size := 11;
    mCount := 0;
    for mIndex := 0 to mPage.ComponentCount - 1 do
    begin
      if mPage.Components[mIndex].ClassName = 'TDpccInfoLabel' then
      begin
        mLabel := mPage.Components[mIndex] as TLabel;
        Inc(mCount);
        Assert.IsTrue(mLabel.ParentFont, 'ParentFont: ' + mLabel.Caption);
        Assert.AreEqual(mPage.Font.Height, mLabel.Font.Height, 'Schrift des Dialogs: ' + mLabel.Caption);
      end;
    end;
    // Drei Sätze der Betriebsart, „dpcc.LspServer.exe fehlt“, Ergebnis von „Index neu aufbauen“, Abschnitt IDE.
    Assert.AreEqual(6, mCount, 'gedämpfte Sätze');
    Assert.AreEqual('TDpccInfoLabel', mPage.IdeStatus.ClassName, 'Statuszeilen');
    Assert.IsTrue(mPage.IdeStatus.ParentFont, 'Statuszeilen in der Schrift des Dialogs');
  finally
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.IdeStatusRowGrowsWithLines;
var
  mPage: TDpccSettingsPage;
  mBitmap: Vcl.Graphics.TBitmap;
  mLines: string;
  mNeeded, mPageHeight: Integer;
begin
  mLines := 'Betriebsart dpcc: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).' + sLineBreak +
    'Der Anbieter wird beim nächsten Start von Delphi dpcc.' + sLineBreak +
    'Von dpcc gesetzt: Insight Manager, Auto Code Completions, Auto Code Parameters, Declaration Information, ' +
    'Help Insight, ToolTip Watches' + sLineBreak + '1 Abweichung: Auto Code Completions' + sLineBreak +
    'Zeile 5' + sLineBreak + 'Zeile 6';
  mPage := TDpccSettingsPage.Create(nil);
  mBitmap := Vcl.Graphics.TBitmap.Create;
  try
    mPage.LoadFrom(PluginDefaults);
    mPageHeight := mPage.Height;
    mPage.OnIdeStatus :=
      function: string
      begin
        Result := mLines;
      end;
    mBitmap.Canvas.Font.Assign(mPage.IdeStatus.Font);
    // Mindestens sechs Zeilen Text: früher hatte die Zeile fest 64 Punkte (vier Zeilen).
    mNeeded := 6 * mBitmap.Canvas.TextHeight('Ag');
    Assert.IsTrue(mPage.IdeStatus.Height >= mNeeded, Format('Statuszeilen %d < %d', [mPage.IdeStatus.Height,
      mNeeded]));
    Assert.IsTrue(mPage.IdeStatus.Parent.Height >= mPage.IdeStatus.Height, 'Zeile so hoch wie die Statuszeilen');
    Assert.IsTrue(mPage.Height > mPageHeight, 'Seite wächst mit');
    // Wieder kurz: die Zeile schrumpft auf die Mindesthöhe.
    mLines := 'Betriebsart IDE';
    mPage.CheckIde.Click;
    Assert.IsTrue(mPage.IdeStatus.Height < mNeeded, 'schrumpft wieder');
  finally
    mBitmap.Free;
    mPage.Free;
  end;
end;

procedure TDpccSettingsPageTests.ModeSentenceBelowModes;
var
  mPage: TDpccSettingsPage;
  mRow: TWinControl;
  mText: string;
  mCalls, mRowHeight, mPageHeight: Integer;
begin
  mText := LongestModeSentence(TDpccLanguage.German);
  Assert.IsTrue((Length(mText) > 140) and EndsText('.', mText) and ContainsText(mText, ' gewählt; '), mText);
  Assert.IsFalse(ContainsText(mText, 'Umleitung') or ContainsText(mText, 'Projektgruppe'), mText);
  mCalls := 0;
  mPage := TDpccSettingsPage.Create(nil);
  try
    mPage.LoadFrom(PluginDefaults);
    mRow := mPage.ModeButton[TDpccOperatingMode.Server].Parent;
    Assert.AreSame(mRow, mPage.ModeSentence.Parent, 'in der Zeile der Betriebsart');
    // Ohne IDE-Schicht: keine Zeile, keine Höhe.
    Assert.IsFalse(mPage.ModeSentence.Visible, 'ohne Rückruf unsichtbar');
    mRowHeight := mRow.Height;
    mPageHeight := mPage.Height;
    mPage.OnIdeStatus :=
      function: string
      begin
        Result := 'Betriebsart IDE';
      end;
    mPage.OnModeSentence :=
      function: string
      begin
        Inc(mCalls);
        Result := mText;
      end;
    Assert.AreEqual(1, mCalls, 'beim Setzen (Öffnen der Seite) gemessen');
    Assert.IsTrue(mPage.ModeSentence.Visible, 'mit Text sichtbar');
    Assert.AreEqual(mText, mPage.ModeSentence.Caption, 'der Satz');
    Assert.IsTrue(mPage.ModeSentence.WordWrap and not mPage.ModeSentence.AutoSize, 'bricht um');
    // Unter den drei Optionsfeldern und ihren Sätzen, ganz in der Zeile, die mit ihm wächst.
    Assert.IsTrue(mPage.ModeSentence.Top >= mPage.ServerMissing.Top + mPage.ServerMissing.Height,
      'unter dem letzten Satz der Betriebsart');
    Assert.IsTrue(mPage.ModeSentence.Top + mPage.ModeSentence.Height <= mRow.Height, 'ganz in der Zeile');
    Assert.IsTrue(mPage.ModeSentence.Height > 0, 'hat Höhe');
    Assert.IsTrue(mRow.Height > mRowHeight, 'Zeile wächst');
    Assert.AreEqual(mRow.Height - mRowHeight, mPage.Height - mPageHeight, 'Seite wächst um dasselbe');
    // „Jetzt prüfen“ misst neu.
    mText := 'Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711, gestartet von dpcc).';
    mPage.CheckIde.Click;
    Assert.AreEqual(2, mCalls, 'Jetzt prüfen liest neu');
    Assert.AreEqual(mText, mPage.ModeSentence.Caption, 'neuer Satz');
    // Kein Text: keine Zeile, Höhe wie zuvor.
    mText := '';
    mPage.CheckIde.Click;
    Assert.IsFalse(mPage.ModeSentence.Visible, 'ohne Text unsichtbar');
    Assert.AreEqual(mRowHeight, mRow.Height, 'Zeile wieder wie ohne Satz');
    // Rückruf gelöst.
    mText := 'x';
    mPage.CheckIde.Click;
    Assert.IsTrue(mPage.ModeSentence.Visible, 'wieder da');
    mPage.OnModeSentence := nil;
    Assert.IsFalse(mPage.ModeSentence.Visible, 'ohne Rückruf unsichtbar');
    Assert.AreEqual('', mPage.ModeSentence.Caption, 'leer');
  finally
    mPage.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccSettingsPageTests);

end.
