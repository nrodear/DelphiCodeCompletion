unit dpcc.Common.Lsp.CompletionExclusion.Tests;

// Ausschlussliste der Vervollständigung (T6, completion.exclude): Musterabgleich als reine Funktion, Übersetzen der
// Liste, Lesen aus settings.json, Liste ohne und mit Ausschluss, uses-Klausel, kein automatischer uses-Eintrag, Unit
// schon in uses, Mitglieder nach "." und leere Liste wie bisher.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.CompletionRequest;

type
  [TestFixture]
  TCompletionExclusionTests = class
  private
    FIndex: ISymbolIndex;
    function ItemsAt(const AText, AMarker: string; const APatterns: TArray<string>): TCompletionItems;
    function SettingsWith(const APatterns: TArray<string>): TCompletionSettings;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>"*" passt auf beliebig viele Zeichen (auch Punkte), ohne Groß-/Kleinschreibung, Leerraum am Rand des
    /// Musters zählt nicht; ohne "*" nur der ganze Name.</summary>
    [Test]
    procedure PatternMatchingIsPureAndIgnoresCase;
    /// <summary>Unit-Muster, Symbolmuster (Name nach dem letzten Punkt ohne "*"), Name ohne Punkt = Unit, leere
    /// Einträge fallen weg; Text mit ";" wie von der Optionsseite.</summary>
    [Test]
    procedure CompileSeparatesUnitsAndSymbols;
    /// <summary>completion.exclude als Text mit ";" und als Liste; falscher Typ meldet einen Fehler.</summary>
    [Test]
    procedure ReadFromSettings;
    /// <summary>Alte Dateien mit Abschnitten entfernter Funktionen (Profile, MCP, Aufgaben, Issues, vcs, server,
    /// Schnellbefehle) laden ohne Meldung; die übrigen Werte bleiben.</summary>
    [Test]
    procedure RetiredSectionsKeepOtherValues;
    /// <summary>Importe aus nicht eingebundenen Units: Unit- und Symbolmuster blenden sie aus, der Rest bleibt.
    /// </summary>
    [Test]
    procedure ImportsWithoutAndWithExclusion;
    /// <summary>uses-Klausel: ausgeschlossene Units fehlen, außer der andere Abschnitt bindet sie schon ein.</summary>
    [Test]
    procedure UsesClauseSkipsExcludedUnits;
    /// <summary>Kein Eintrag der Liste trägt einen uses-Eintrag für eine ausgeschlossene Unit.</summary>
    [Test]
    procedure NoAutomaticUsesEntryForExcludedUnit;
    /// <summary>Steht die Unit schon in uses, gilt die Liste nicht: Typ und Mitglieder nach "." bleiben.</summary>
    [Test]
    procedure UnitAlreadyUsedStaysVisible;
    /// <summary>Leere Liste (auch nur leere Einträge): dieselben Einträge in derselben Reihenfolge wie die Vorgabe.
    /// </summary>
    [Test]
    procedure EmptyListBehavesAsBefore;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Configuration.Parser,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.Completion.Postfix,
  dpcc.Common.Lsp.Completion.Lists;

const
  HauptFile = 'C:\P\Haupt.pas';

  UnitTools =
    'unit App.Tools;'#10'interface'#10'type'#10'  TFoo = class'#10'    procedure Run;'#10'  end;'#10 +
    '  TFooBar = class'#10'  end;'#10'function ToolCount: Integer;'#10'implementation'#10 +
    'procedure TFoo.Run;'#10'begin'#10'end;'#10'function ToolCount: Integer;'#10'begin'#10'  Result := 0;'#10 +
    'end;'#10'end.';
  UnitPng =
    'unit Vcl.Imaging.pngimage;'#10'interface'#10'type'#10'  TPngImage = class'#10'  end;'#10'implementation'#10 +
    'end.';
  UnitSysUtils =
    'unit System.SysUtils;'#10'interface'#10'function StrToIntDef(const S: string; D: Integer): Integer;'#10 +
    'function StrToInt(const S: string): Integer;'#10'implementation'#10 +
    'function StrToIntDef(const S: string; D: Integer): Integer;'#10'begin'#10'  Result := D;'#10'end;'#10 +
    'function StrToInt(const S: string): Integer;'#10'begin'#10'  Result := 0;'#10'end;'#10'end.';
  UnitWindows =
    'unit Winapi.Windows;'#10'interface'#10'type'#10'  HWND = NativeUInt;'#10'implementation'#10'end.';
  UnitMessages =
    'unit Winapi.Messages;'#10'interface'#10'const'#10'  WM_PAINT = 15;'#10'implementation'#10'end.';
  UnitWinHelp =
    'unit WinHelp;'#10'interface'#10'implementation'#10'end.';

  /// <summary>Bindet keine der Units ein; Cursor hinter dem getippten Wort in Zeige.</summary>
  UnitHaupt =
    'unit Haupt;'#10 +
    'interface'#10 +
    'implementation'#10 +
    'procedure Zeige;'#10 +
    'var'#10 +
    '  Wert: TObject;'#10 +
    'begin'#10 +
    '  Wert := #'#10 +
    'end;'#10 +
    'end.';

  /// <summary>Bindet App.Tools schon ein.</summary>
  UnitHauptMitTools =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses App.Tools;'#10 +
    'implementation'#10 +
    'procedure Zeige;'#10 +
    'var'#10 +
    '  F: TFoo;'#10 +
    'begin'#10 +
    '  #'#10 +
    'end;'#10 +
    'end.';

  /// <summary>uses im interface-Teil wird getippt; der implementation-Teil bindet Winapi.Messages ein.</summary>
  UnitHauptUses =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses Win'#10 +
    'implementation'#10 +
    'uses Winapi.Messages;'#10 +
    'end.';

/// <summary>Cursor hinter dem ersten AMarker.</summary>
function PositionOf(const AText, AMarker: string): TTextPosition;
var
  Index, Line, LineStart, Scan: Integer;
begin
  Index := Pos(AMarker, AText);
  if Index = 0 then
  begin
    raise Exception.CreateFmt('"%s" nicht gefunden', [AMarker]);
  end;
  Inc(Index, Length(AMarker));
  Line := 0;
  LineStart := 1;
  for Scan := 1 to Index - 1 do
  begin
    if AText[Scan] = #10 then
    begin
      Inc(Line);
      LineStart := Scan + 1;
    end;
  end;
  Result := TTextPosition.Create(Line, Index - LineStart);
end;

/// <summary>AText mit ATyped an der Stelle "#".</summary>
function Typed(const AText, ATyped: string): string;
begin
  Result := StringReplace(AText, '#', ATyped, []);
end;

function Find(const AItems: TCompletionItems; const AName: string; out AItem: TCompletionItem): Boolean;
var
  Item: TCompletionItem;
begin
  for Item in AItems.Items do
  begin
    if SameText(Item.Name, AName) then
    begin
      AItem := Item;
      Exit(True);
    end;
  end;
  AItem := Default(TCompletionItem);
  Result := False;
end;

function Has(const AItems: TCompletionItems; const AName: string): Boolean;
var
  Item: TCompletionItem;
begin
  Result := Find(AItems, AName, Item);
end;

/// <summary>Namen und Details aller Einträge in Reihenfolge.</summary>
function Order(const AItems: TCompletionItems): string;
var
  Item: TCompletionItem;
begin
  Result := '';
  for Item in AItems.Items do
  begin
    Result := Result + Item.Name + '@' + Item.Detail + ' ';
  end;
  Result := Result.Trim;
end;

/// <summary>Trägt irgendein Eintrag einen weiteren Edit, der AUnitName einträgt?</summary>
function EditsMention(const AItems: TCompletionItems; const AUnitName: string): Boolean;
var
  Item: TCompletionItem;
  Edit: TTextEdit;
begin
  for Item in AItems.Items do
  begin
    for Edit in Item.AdditionalEdits do
    begin
      if Pos(UpperCase(AUnitName), UpperCase(Edit.NewText)) > 0 then
      begin
        Exit(True);
      end;
    end;
  end;
  Result := False;
end;

{ TCompletionExclusionTests }

procedure TCompletionExclusionTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitTools, 'C:\P\App.Tools.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitPng, 'C:\RTL\Vcl.Imaging.pngimage.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitSysUtils, 'C:\RTL\System.SysUtils.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitWindows, 'C:\RTL\Winapi.Windows.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitMessages, 'C:\RTL\Winapi.Messages.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitWinHelp, 'C:\RTL\WinHelp.pas', nil));
end;

procedure TCompletionExclusionTests.TearDown;
begin
  FIndex := nil;
end;

function TCompletionExclusionTests.SettingsWith(const APatterns: TArray<string>): TCompletionSettings;
begin
  Result := TCompletionSettings.Default;
  Result.Exclude := TCompletionExclusion.Compile(APatterns);
end;

function TCompletionExclusionTests.ItemsAt(const AText, AMarker: string;
  const APatterns: TArray<string>): TCompletionItems;
var
  Resolver: TNameResolver;
  Request: TCompletionRequest;
  Tree: TSyntaxTree;
  Postfix: TPostfixOptions;
begin
  Tree := TPascalParser.Parse(AText);
  Resolver := TNameResolver.Create(FIndex);
  Request := TCompletionRequest.Create(AText, HauptFile, PositionOf(AText, AMarker));
  try
    Request.Tree := Tree;
    Request.Resolver := Resolver;
    Request.Index := FIndex;
    Request.Matching := TCompletionMatching.Prefix;
    Request.Settings := SettingsWith(APatterns);
    Postfix := Default(TPostfixOptions);
    Result := TCompletionLists.Collect(Request, Postfix, nil);
  finally
    Request.Free;
    Resolver.Free;
    Tree.Free;
  end;
end;

procedure TCompletionExclusionTests.PatternMatchingIsPureAndIgnoresCase;
begin
  Assert.IsTrue(TCompletionExclusion.Matches('Winapi.*', 'WINAPI.Windows'), 'Namespace mit Platzhalter');
  Assert.IsTrue(TCompletionExclusion.Matches('Winapi.*', 'Winapi.Foo.Bar'), '"*" auch über Punkte');
  Assert.IsFalse(TCompletionExclusion.Matches('Winapi.*', 'Winapi'), 'ohne Punkt kein Treffer');
  Assert.IsFalse(TCompletionExclusion.Matches('Winapi.*', 'MyWinapi.Windows'), 'Anfang zählt');
  Assert.IsTrue(TCompletionExclusion.Matches('Vcl.Imaging.pngimage', 'vcl.imaging.PNGIMAGE'), 'ohne Platzhalter');
  Assert.IsFalse(TCompletionExclusion.Matches('Vcl.Imaging.pngimage', 'Vcl.Imaging.pngimageX'), 'ganzer Name');
  Assert.IsTrue(TCompletionExclusion.Matches('*.TFoo', 'App.Tools.tfoo'), 'Platzhalter vorn');
  Assert.IsFalse(TCompletionExclusion.Matches('*.TFoo', 'TFoo'), 'Punkt gehört zum Muster');
  Assert.IsTrue(TCompletionExclusion.Matches('Sys*Utils', 'System.SysUtils'), 'Platzhalter in der Mitte');
  Assert.IsTrue(TCompletionExclusion.Matches('a*b*c', 'axxbyyc'), 'zwei Platzhalter');
  Assert.IsFalse(TCompletionExclusion.Matches('a*b*c', 'axxbyy'), 'Ende fehlt');
  Assert.IsTrue(TCompletionExclusion.Matches('*', ''), '"*" passt auch auf nichts');
  Assert.IsTrue(TCompletionExclusion.Matches('  Winapi.*  ', 'Winapi.Windows'), 'Leerraum am Rand des Musters');
end;

procedure TCompletionExclusionTests.CompileSeparatesUnitsAndSymbols;
var
  Exclusion: TCompletionExclusion;
begin
  Exclusion := TCompletionExclusion.Compile(['  Winapi.* ', '', 'System.SysUtils.StrToIntDef', '*.TFoo', 'Windows',
    '   ']);
  Assert.AreEqual('Winapi.*|System.SysUtils.StrToIntDef|*.TFoo|Windows', string.Join('|', Exclusion.Patterns));
  Assert.IsFalse(Exclusion.IsEmpty);
  // Units.
  Assert.IsTrue(Exclusion.ExcludesUnit('Winapi.Windows'), 'Winapi.Windows');
  Assert.IsTrue(Exclusion.ExcludesUnit('windows'), 'Name ohne Punkt ist eine Unit');
  Assert.IsFalse(Exclusion.ExcludesUnit('System.SysUtils'), 'System.SysUtils selbst nicht');
  Assert.IsFalse(Exclusion.ExcludesUnit(''), 'ohne Unit');
  // Symbole: Name nach dem letzten Punkt, davor das Muster der Unit.
  Assert.IsTrue(Exclusion.ExcludesSymbol('System.SysUtils', 'strtointdef'), 'StrToIntDef');
  Assert.IsFalse(Exclusion.ExcludesSymbol('System.SysUtils', 'StrToInt'), 'StrToInt bleibt');
  Assert.IsFalse(Exclusion.ExcludesSymbol('App.Tools', 'StrToIntDef'), 'StrToIntDef aus anderer Unit bleibt');
  Assert.IsTrue(Exclusion.ExcludesSymbol('App.Tools', 'TFoo'), 'TFoo aus jeder Unit');
  Assert.IsFalse(Exclusion.ExcludesSymbol('App.Tools', 'TFooBar'), 'TFooBar bleibt');
  Assert.IsFalse(Exclusion.ExcludesSymbol('Winapi', 'Windows'), 'Name ohne Punkt ist kein Symbol');
  Assert.IsTrue(Exclusion.Excludes('Winapi.Messages', ''), 'Excludes: Unit');
  Assert.IsTrue(Exclusion.Excludes('App.Tools', 'TFoo'), 'Excludes: Symbol');
  Assert.IsFalse(Exclusion.Excludes('App.Tools', 'ToolCount'), 'Excludes: weder noch');
  // Platzhalter im Namen nach dem letzten Punkt: nur Unit-Muster.
  Exclusion := TCompletionExclusion.Compile(['System.SysUtils.StrTo*']);
  Assert.IsFalse(Exclusion.ExcludesSymbol('System.SysUtils', 'StrToInt'), 'kein Platzhalter im Symbolnamen');
  // Leer.
  Assert.IsTrue(TCompletionExclusion.Compile(nil).IsEmpty, 'nil');
  Assert.IsTrue(TCompletionExclusion.Compile(['', '  ']).IsEmpty, 'nur leere Einträge');
  Assert.IsTrue(TCompletionSettings.Default.Exclude.IsEmpty, 'Vorgabe leer');
  Assert.IsFalse(TCompletionSettings.Default.Exclude.Excludes('Winapi.Windows', 'HWND'), 'Vorgabe schließt nichts aus');
  // Text der Optionsseite.
  Assert.AreEqual('Winapi.*|*.TFoo', string.Join('|', TCompletionExclusion.Split(' Winapi.* ; ;*.TFoo;')));
  Assert.AreEqual(0, Integer(Length(TCompletionExclusion.Split(''))), 'leerer Text');
end;

procedure TCompletionExclusionTests.ReadFromSettings;
var
  Settings: TServerSettings;
  Issues: TArray<TConfigurationIssue>;
begin
  Settings := TConfigurationParser.Parse('{ "completion": { "exclude": "Winapi.*; *.TFoo" } }', Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'Text: keine Meldung');
  Assert.AreEqual('Winapi.*|*.TFoo', string.Join('|', Settings.Completion.Exclude.Patterns), 'Text mit ";"');
  Assert.IsTrue(Settings.Completion.Exclude.ExcludesUnit('Winapi.Windows'), 'übersetzt');
  Settings := TConfigurationParser.Parse('{ "completion": { "exclude": ["Vcl.Imaging.pngimage", " ", "*.TFoo"] } }',
    Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'Liste: keine Meldung');
  Assert.AreEqual('Vcl.Imaging.pngimage|*.TFoo', string.Join('|', Settings.Completion.Exclude.Patterns), 'Liste');
  Settings := TConfigurationParser.Parse('{ "completion": { "exclude": "" } }', Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'leer: keine Meldung');
  Assert.IsTrue(Settings.Completion.Exclude.IsEmpty, 'leer');
  Settings := TConfigurationParser.Parse('{ "completion": { "exclude": 5 } }', Issues);
  Assert.AreEqual(1, Integer(Length(Issues)), 'falscher Typ');
  Assert.IsTrue(Settings.Completion.Exclude.IsEmpty, 'falscher Typ: Vorgabe');
end;

procedure TCompletionExclusionTests.RetiredSectionsKeepOtherValues;
var
  Settings: TServerSettings;
  Issues: TArray<TConfigurationIssue>;
begin
  Settings := TConfigurationParser.Parse('{ "profiles": [{ "name": "eigen", "extends": "strict", "categories": ["bug"] }], ' +
    '"overrides": [{ "files": "*.pas" }], "testProfile": "fast", "minConfidence": "high", ' +
    '"fix": { "minConfidence": "high" }, "mcp": { "disabledTools": ["a"], "globalSettings": false, "prompts": false, ' +
    '"promptLanguage": "en", "customPrompts": [{ "name": "p", "arguments": [{ "name": "x", "required": true }] }] }, ' +
    '"tasks": [], "issues": { "connections": [], "projects": [], "queries": [] }, ' +
    '"vcs": { "provider": "git", "git": { "path": "" }, "svn": { "path": "" }, "timeoutSeconds": 5, "projects": [] }, ' +
    '"server": { "crashCases": false, "crashSkip": false, "statusFile": false }, ' +
    '"slashCommands": { "enabled": false, "disabled": ["uses"], "logCall": "Log" }, ' +
    '"completion": { "exclude": "Winapi.*; *.TFoo" } }', Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'keine Meldung');
  Assert.AreEqual('Winapi.*|*.TFoo', string.Join('|', Settings.Completion.Exclude.Patterns), 'übrige Werte bleiben');
end;

procedure TCompletionExclusionTests.ImportsWithoutAndWithExclusion;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  // Ohne Liste: aus nicht eingebundenen Units mit uses-Eintrag.
  Items := ItemsAt(Typed(UnitHaupt, 'TFo'), 'Wert := TFo', nil);
  Assert.IsTrue(Find(Items, 'TFoo', Item), 'TFoo: ' + Order(Items));
  Assert.AreEqual(1, Integer(Length(Item.AdditionalEdits)), 'uses-Eintrag');
  Assert.IsTrue(Item.AdditionalEdits[0].NewText.Contains('App.Tools'), Item.AdditionalEdits[0].NewText);
  Assert.IsTrue(Has(Items, 'TFooBar'), 'TFooBar');
  // Symbolmuster: nur TFoo fehlt.
  Items := ItemsAt(Typed(UnitHaupt, 'TFo'), 'Wert := TFo', ['*.TFoo']);
  Assert.IsFalse(Has(Items, 'TFoo'), '*.TFoo: ' + Order(Items));
  Assert.IsTrue(Has(Items, 'TFooBar'), '*.TFoo: TFooBar bleibt');
  // Unit-Muster: beide fehlen.
  Items := ItemsAt(Typed(UnitHaupt, 'TFo'), 'Wert := TFo', ['App.*']);
  Assert.IsFalse(Has(Items, 'TFoo') or Has(Items, 'TFooBar'), 'App.*: ' + Order(Items));
  // Volles Symbol: StrToIntDef fehlt, StrToInt aus derselben Unit bleibt.
  Items := ItemsAt(Typed(UnitHaupt, 'StrTo'), 'Wert := StrTo', nil);
  Assert.IsTrue(Has(Items, 'StrToIntDef') and Has(Items, 'StrToInt'), 'ohne Liste: ' + Order(Items));
  Items := ItemsAt(Typed(UnitHaupt, 'StrTo'), 'Wert := StrTo', ['System.SysUtils.StrToIntDef']);
  Assert.IsFalse(Has(Items, 'StrToIntDef'), 'StrToIntDef: ' + Order(Items));
  Assert.IsTrue(Has(Items, 'StrToInt'), 'StrToInt bleibt');
  // Unit ohne Platzhalter, andere Schreibweise.
  Items := ItemsAt(Typed(UnitHaupt, 'TPng'), 'Wert := TPng', nil);
  Assert.IsTrue(Has(Items, 'TPngImage'), 'ohne Liste: ' + Order(Items));
  Items := ItemsAt(Typed(UnitHaupt, 'TPng'), 'Wert := TPng', ['vcl.imaging.PNGIMAGE']);
  Assert.IsFalse(Has(Items, 'TPngImage'), 'Vcl.Imaging.pngimage: ' + Order(Items));
end;

procedure TCompletionExclusionTests.UsesClauseSkipsExcludedUnits;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Items := ItemsAt(UnitHauptUses, 'uses Win', nil);
  Assert.IsTrue(Has(Items, 'Winapi.Windows') and Has(Items, 'Winapi.Messages') and Has(Items, 'WinHelp'),
    'ohne Liste: ' + Order(Items));
  Items := ItemsAt(UnitHauptUses, 'uses Win', ['Winapi.*']);
  Assert.IsFalse(Has(Items, 'Winapi.Windows'), 'Winapi.Windows: ' + Order(Items));
  Assert.IsTrue(Has(Items, 'WinHelp'), 'WinHelp bleibt');
  // Bindet der andere Abschnitt sie schon ein, bleibt sie samt Hinweis.
  Assert.IsTrue(Find(Items, 'Winapi.Messages', Item), 'Winapi.Messages im implementation-Teil');
  Assert.AreNotEqual('', Item.UsesElsewhere, 'Hinweis auf den anderen Abschnitt');
  // Ein Symbolmuster blendet keine Unit aus.
  Items := ItemsAt(UnitHauptUses, 'uses Win', ['*.HWND']);
  Assert.IsTrue(Has(Items, 'Winapi.Windows'), 'Symbolmuster: ' + Order(Items));
end;

procedure TCompletionExclusionTests.NoAutomaticUsesEntryForExcludedUnit;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Items := ItemsAt(Typed(UnitHaupt, 'Too'), 'Wert := Too', nil);
  Assert.IsTrue(EditsMention(Items, 'App.Tools'), 'ohne Liste mit uses-Eintrag: ' + Order(Items));
  Items := ItemsAt(Typed(UnitHaupt, 'Too'), 'Wert := Too', ['App.Tools']);
  Assert.IsFalse(Has(Items, 'ToolCount'), 'ToolCount: ' + Order(Items));
  Assert.IsFalse(EditsMention(Items, 'App.Tools'), 'kein uses-Eintrag für App.Tools');
  // Andere Units bekommen ihren uses-Eintrag weiter.
  Items := ItemsAt(Typed(UnitHaupt, 'StrTo'), 'Wert := StrTo', ['App.Tools']);
  Assert.IsTrue(Find(Items, 'StrToInt', Item), 'StrToInt: ' + Order(Items));
  Assert.AreEqual(1, Integer(Length(Item.AdditionalEdits)), 'uses-Eintrag für System.SysUtils');
  Assert.IsFalse(EditsMention(Items, 'App.Tools'), 'auch hier keiner für App.Tools');
end;

procedure TCompletionExclusionTests.UnitAlreadyUsedStaysVisible;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  // App.Tools steht in uses: TFoo kommt aus dem Gültigkeitsbereich, ohne uses-Eintrag.
  Items := ItemsAt(Typed(UnitHauptMitTools, 'TFo'), '  TFo', ['App.*', '*.TFoo']);
  Assert.IsTrue(Find(Items, 'TFoo', Item), 'TFoo: ' + Order(Items));
  Assert.AreEqual(0, Integer(Length(Item.AdditionalEdits)), 'kein uses-Eintrag');
  Assert.IsTrue(Has(Items, 'TFooBar'), 'TFooBar');
  // Mitglieder nach "." gelten unabhängig von der Liste, auch bei einem gleichnamigen Symbolmuster.
  Items := ItemsAt(Typed(UnitHauptMitTools, 'F.R'), '  F.R', ['App.*', '*.Run']);
  Assert.IsTrue(Has(Items, 'Run'), 'Run nach dem Punkt: ' + Order(Items));
end;

procedure TCompletionExclusionTests.EmptyListBehavesAsBefore;
var
  Before, Empty: TCompletionItems;
begin
  Before := ItemsAt(Typed(UnitHaupt, 'TFo'), 'Wert := TFo', nil);
  Empty := ItemsAt(Typed(UnitHaupt, 'TFo'), 'Wert := TFo', ['', '   ']);
  Assert.AreNotEqual('', Order(Before), 'Liste nicht leer');
  Assert.AreEqual(Order(Before), Order(Empty), 'Vervollständigung');
  Before := ItemsAt(UnitHauptUses, 'uses Win', nil);
  Empty := ItemsAt(UnitHauptUses, 'uses Win', ['']);
  Assert.AreEqual(Order(Before), Order(Empty), 'uses-Klausel');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionExclusionTests);

end.
