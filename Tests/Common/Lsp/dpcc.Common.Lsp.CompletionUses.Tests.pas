unit dpcc.Common.Lsp.CompletionUses.Tests;

// Vervollständigung im uses-Abschnitt (#469): Gruppen, ausgeblendete eingebundene Units, Kurzformen,
// Hinweis auf den anderen Abschnitt, Zirkelbezüge, Details und der Schalter completion.usesDetails.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest;

type
  [TestFixture]
  TCompletionUsesTests = class
  private
    FIndex: ISymbolIndex;
    FResolver: TNameResolver;
    function ItemsAt(const AText, AMarker: string): TCompletionItems; overload;
    function ItemsAt(const AText, AMarker: string; AUsesDetails: Boolean): TCompletionItems; overload;
    function Names(const AItems: TCompletionItems): string;
    function Find(const AItems: TCompletionItems; const AName: string; out AItem: TCompletionItem): Boolean;
    procedure AddUnit(const AText, AFileName: string; ALibrary: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure GenerShowsGenericsUnitsGroupedAndSkipsUsedUnit;
    [Test]
    procedure FooterNamesUsedUnits;
    [Test]
    procedure ShortFormBecomesFullName;
    [Test]
    procedure UnitOfOtherSectionCarriesHint;
    [Test]
    procedure CircularReferenceInInterfaceOnly;
    [Test]
    procedure DetailsCarryPathAndTypes;
    [Test]
    procedure SwitchOffListsAllUnits;
    [Test]
    procedure WritesUsesDataToJson;
    [Test]
    procedure MatchesFromLaterNamePart;
    [Test]
    procedure GroupsAndShortPaths;
    [Test]
    procedure SiteReadsIncompleteListAndOtherSection;
  end;

  /// <summary>S1: uses-Eintrag für RAD Studio (TUsesClauses.AddUnitInGap). Je Form der Klausel das Ergebnis genau an
  /// der Stelle und eine Spalte weiter rechts (so fügt die IDE additionalTextEdits ein): beide fehlerfrei, die Unit in
  /// der richtigen Klausel.</summary>
  [TestFixture]
  TUsesGapTests = class
  private
    procedure CheckBoth(const AText, AMarker, AUnit: string; AInInterface: Boolean; const AExpected: string);
    procedure CheckNone(const AText, AMarker: string);
  public
    [Test]
    procedure OneUnitPerLine;
    [Test]
    procedure SeveralUnitsInOneLine;
    [Test]
    procedure UsesAndFirstUnitInOneLine;
    [Test]
    procedure WithComments;
    [Test]
    procedure WithConditionalBlock;
    [Test]
    procedure ProgramWithInClause;
    [Test]
    procedure ImplementationClause;
    [Test]
    procedure NoSafePlace;
    /// <summary>Kein Eintrag bei Umlaut oder Tabulator vor der Einfügestelle in derselben Zeile; ASCII wie bisher.
    /// </summary>
    [Test]
    procedure NonAsciiOrTabBeforeThePlace;
  end;

implementation

uses
  dpcc.Common.Lsp.Completion.Lists,
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.CompletionJson,
  dpcc.Common.Lsp.CompletionUses;

const
  HauptFile = 'C:\P\Haupt.pas';
  Bds = 'C:\Program Files (x86)\Embarcadero\Studio\37.0\source\rtl\';

  UnitHaupt =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses System.SysUtils, Gener'#10 +
    'implementation'#10 +
    'uses System.Generics.Defaults;'#10 +
    'end.';

function PositionOf(const AText, AMarker: string): TTextPosition;
var
  Index, Line, LineStart, Scan: Integer;
begin
  // Cursor hinter AMarker.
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

{ TCompletionUsesTests }

procedure TCompletionUsesTests.AddUnit(const AText, AFileName: string; ALibrary: Boolean);
var
  UnitInfo: TUnitIndex;
begin
  UnitInfo := TIndexExtractor.ExtractText(AText, AFileName, nil);
  UnitInfo.Library_ := ALibrary;
  FIndex.AddUnit(UnitInfo);
end;

procedure TCompletionUsesTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  AddUnit('unit uGeneratorBeleg;'#10'interface'#10'uses Haupt;'#10'implementation'#10'end.',
    'C:\P\uGeneratorBeleg.pas', False);
  AddUnit('unit uMitte;'#10'interface'#10'uses uZwei;'#10'implementation'#10'end.', 'C:\P\uMitte.pas', False);
  AddUnit('unit uZwei;'#10'interface'#10'uses Haupt;'#10'implementation'#10'end.', 'C:\P\uZwei.pas', False);
  AddUnit('unit System.SysUtils;'#10'interface'#10'type'#10'  Exception = class end;'#10'implementation'#10'end.',
    Bds + 'sys\System.SysUtils.pas', True);
  AddUnit('unit System.Classes;'#10'interface'#10'type'#10'  TStrings = class end;'#10'implementation'#10'end.',
    Bds + 'common\System.Classes.pas', True);
  AddUnit('unit System.Generics.Collections;'#10'interface'#10'type'#10 +
    '  TList<T> = class end;'#10'  TObjectList<T: class> = class end;'#10'  TDictionary<K, V> = class end;'#10 +
    '  TQueue<T> = class end;'#10'  TStack<T> = class end;'#10'  TPair<K, V> = record end;'#10 +
    '  TObjectStack<T> = class end;'#10'const'#10'  Groesse = 4;'#10'implementation'#10'end.',
    Bds + 'common\System.Generics.Collections.pas', True);
  AddUnit('unit System.Generics.Defaults;'#10'interface'#10'type'#10'  IComparer<T> = interface end;'#10 +
    'implementation'#10'end.', Bds + 'common\System.Generics.Defaults.pas', True);
  AddUnit('unit Spring.Collections.Generic;'#10'interface'#10'implementation'#10'end.',
    'C:\Libs\Spring\Source\Spring.Collections.Generic.pas', True);
  FResolver := TNameResolver.Create(FIndex);
  FResolver.Namespaces := ['System', 'Vcl'];
end;

procedure TCompletionUsesTests.TearDown;
begin
  FResolver.Free;
  FIndex := nil;
end;

function TCompletionUsesTests.ItemsAt(const AText, AMarker: string): TCompletionItems;
begin
  Result := ItemsAt(AText, AMarker, True);
end;

function TCompletionUsesTests.ItemsAt(const AText, AMarker: string; AUsesDetails: Boolean): TCompletionItems;
var
  Tree: TSyntaxTree;
  Request: TCompletionRequest;
  Settings: TCompletionSettings;
begin
  Tree := TPascalParser.Parse(AText);
  Request := TCompletionRequest.Create(AText, HauptFile, PositionOf(AText, AMarker));
  try
    Request.Tree := Tree;
    Request.Resolver := FResolver;
    Request.Index := FIndex;
    Settings := TCompletionSettings.Default;
    Settings.UsesDetails := AUsesDetails;
    Request.Settings := Settings;
    Result := TCompletionLists.Collect(Request, TPostfixOptions.Default, nil);
  finally
    Request.Free;
    Tree.Free;
  end;
end;

function TCompletionUsesTests.Names(const AItems: TCompletionItems): string;
var
  Item: TCompletionItem;
begin
  Result := '';
  for Item in AItems.Items do
  begin
    Result := Result + Item.Name + ' ';
  end;
  Result := Result.Trim;
end;

function TCompletionUsesTests.Find(const AItems: TCompletionItems; const AName: string;
  out AItem: TCompletionItem): Boolean;
var
  Item: TCompletionItem;
begin
  for Item in AItems.Items do
  begin
    if Item.Name = AName then
    begin
      AItem := Item;
      Exit(True);
    end;
  end;
  AItem := Default(TCompletionItem);
  Result := False;
end;

procedure TCompletionUsesTests.GenerShowsGenericsUnitsGroupedAndSkipsUsedUnit;
var
  Items: TCompletionItems;
begin
  // Abnahme: Projekt vor RTL vor Drittanbietern; System.SysUtils steht schon in der Liste.
  Items := ItemsAt(UnitHaupt, 'Gener');
  Assert.AreEqual('uGeneratorBeleg System.Generics.Defaults System.Generics.Collections Spring.Collections.Generic',
    Names(Items));
  Assert.AreEqual('project', Items.Items[0].UsesGroup);
  Assert.AreEqual('rtl', Items.Items[1].UsesGroup);
  Assert.AreEqual('library', Items.Items[3].UsesGroup);
  Assert.AreEqual(9, Items.Items[1].Kind);
end;

procedure TCompletionUsesTests.FooterNamesUsedUnits;
var
  Items: TCompletionItems;
begin
  // Nichts Eingebundenes passt zu "Gener": dann alle der Liste.
  Items := ItemsAt(UnitHaupt, 'Gener');
  Assert.AreEqual(1, Integer(Length(Items.Items[0].UsesHidden)));
  Assert.AreEqual('System.SysUtils', Items.Items[0].UsesHidden[0]);
  // Passt eines, nur dieses.
  Items := ItemsAt(StringReplace(UnitHaupt, 'Gener', 'Sys', []), ', Sys');
  Assert.AreEqual(1, Integer(Length(Items.Items[0].UsesHidden)));
  Assert.AreEqual('System.SysUtils', Items.Items[0].UsesHidden[0]);
  Assert.IsFalse((' ' + Names(Items) + ' ').Contains(' System.SysUtils '));
end;

procedure TCompletionUsesTests.ShortFormBecomesFullName;
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Text := StringReplace(UnitHaupt, 'Gener', 'Classes', []);
  Items := ItemsAt(Text, 'Classes');
  Assert.IsTrue(Find(Items, 'System.Classes', Item));
  Assert.IsTrue(Item.HasTextEdit);
  Assert.AreEqual('System.Classes', Item.TextEdit.NewText);
  Assert.AreEqual(2, Item.TextEdit.Range.StartPos.Line);
  Assert.AreEqual(Length('uses System.SysUtils, '), Item.TextEdit.Range.StartPos.Character);
  Assert.AreEqual(Length('uses System.SysUtils, Classes'), Item.TextEdit.Range.EndPos.Character);
  Assert.AreEqual('Classes', Item.UsesFilter);
  // Mit Namespace getippt: ersetzt wird ab "System.".
  Text := StringReplace(UnitHaupt, 'Gener', 'System.Cla', []);
  Items := ItemsAt(Text, 'System.Cla');
  Assert.IsTrue(Find(Items, 'System.Classes', Item));
  Assert.AreEqual(Length('uses System.SysUtils, '), Item.TextEdit.Range.StartPos.Character);
  Assert.AreEqual('Classes', Item.UsesFilter);
end;

procedure TCompletionUsesTests.UnitOfOtherSectionCarriesHint;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Items := ItemsAt(UnitHaupt, 'Gener');
  Assert.IsTrue(Find(Items, 'System.Generics.Defaults', Item));
  Assert.AreEqual('implementation', Item.UsesElsewhere);
  Assert.IsTrue(Find(Items, 'System.Generics.Collections', Item));
  Assert.AreEqual('', Item.UsesElsewhere);
end;

procedure TCompletionUsesTests.CircularReferenceInInterfaceOnly;
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Text := StringReplace(UnitHaupt, 'Gener', 'u', []);
  Items := ItemsAt(Text, ', u');
  Assert.IsTrue(Find(Items, 'uGeneratorBeleg', Item));
  Assert.AreEqual('uGeneratorBeleg → Haupt', Item.UsesCycle);
  Assert.IsTrue(Find(Items, 'uMitte', Item));
  Assert.AreEqual('uMitte → uZwei → Haupt', Item.UsesCycle);
  // Im implementation-Teil ist ein Zirkelbezug erlaubt.
  Text := StringReplace(UnitHaupt, 'uses System.Generics.Defaults;', 'uses System.Generics.Defaults, uG', []);
  Items := ItemsAt(Text, ', uG');
  Assert.IsTrue(Find(Items, 'uGeneratorBeleg', Item));
  Assert.AreEqual('', Item.UsesCycle);
  Assert.AreEqual('', Item.UsesElsewhere);
end;

procedure TCompletionUsesTests.DetailsCarryPathAndTypes;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Items := ItemsAt(UnitHaupt, 'Gener');
  Assert.IsTrue(Find(Items, 'System.Generics.Collections', Item));
  Assert.AreEqual('$(BDS)\source\rtl\common\System.Generics.Collections.pas', Item.Detail);
  Assert.AreEqual('TList<T> TObjectList<T> TDictionary<K,V> TQueue<T> TStack<T> TPair<K,V>',
    string.Join(' ', Item.UsesTypes));
  Assert.AreEqual(7, Item.UsesTypeCount);
  Assert.IsTrue(Find(Items, 'Spring.Collections.Generic', Item));
  Assert.AreEqual('C:\Libs\Spring\Source\Spring.Collections.Generic.pas', Item.Detail);
end;

procedure TCompletionUsesTests.SwitchOffListsAllUnits;
var
  Items: TCompletionItems;
begin
  // Aus: schlichte Liste wie vor #469, auch mit der schon eingebundenen Unit und ohne Gruppen.
  Items := ItemsAt(StringReplace(UnitHaupt, 'Gener', 'System.Sys', []), 'System.Sys', False);
  Assert.AreEqual('System.SysUtils', Names(Items));
  Assert.AreEqual('', Items.Items[0].UsesGroup);
end;

procedure TCompletionUsesTests.WritesUsesDataToJson;
var
  Items: TCompletionItems;
  Json: TJSONArray;
  Data: TJSONObject;
begin
  Items := ItemsAt(UnitHaupt, 'Gener');
  Json := CompletionItemsToJson(Copy(Items.Items, 1, 1), 0);
  try
    Data := (Json.Items[0] as TJSONObject).GetValue('data') as TJSONObject;
    Assert.AreEqual('rtl', Data.GetValue<string>('usesGroup'));
    Assert.AreEqual('Generics.Defaults', Data.GetValue<string>('usesFilter'));
    Assert.AreEqual('implementation', Data.GetValue<string>('usesElsewhere'));
    Assert.AreEqual('["IComparer<T>"]', Data.GetValue('usesTypes').ToJSON);
    Assert.AreEqual('["System.SysUtils"]', Data.GetValue('usesHidden').ToJSON);
    Assert.IsNotNull((Json.Items[0] as TJSONObject).GetValue('textEdit'));
  finally
    Json.Free;
  end;
end;

procedure TCompletionUsesTests.MatchesFromLaterNamePart;
var
  Found, Full: TUsesMatch;
begin
  Assert.IsTrue(TCompletionUses.Match('System.Generics.Collections', 'Gener', ['System'],
    TCompletionMatching.Prefix, Found));
  Assert.AreEqual('Generics.Collections', Found.Filter);
  Assert.IsTrue(TCompletionUses.Match('System.Generics.Collections', 'System.Gen', ['System'],
    TCompletionMatching.Prefix, Full));
  Assert.AreEqual('Generics.Collections', Full.Filter);
  // Voller Name vor Namespace-Kurzform vor sonstigem Namensteil.
  Assert.IsTrue(Full.Score > Found.Score);
  Assert.IsTrue(TCompletionUses.Match('Spring.Collections.Generic', 'Gener', ['System'],
    TCompletionMatching.Prefix, Full));
  Assert.IsTrue(Found.Score > Full.Score);
  Assert.IsFalse(TCompletionUses.Match('System.Classes', 'Gener', ['System'], TCompletionMatching.Prefix, Found));
end;

procedure TCompletionUsesTests.GroupsAndShortPaths;
var
  UnitInfo: TUnitIndex;
begin
  UnitInfo := Default(TUnitIndex);
  UnitInfo.UnitName := 'Vcl.Forms';
  UnitInfo.FileName := 'D:\Quellen\Vcl.Forms.pas';
  Assert.IsTrue(TCompletionUses.GroupOf(UnitInfo) = TUsesGroup.Project);
  UnitInfo.Library_ := True;
  Assert.IsTrue(TCompletionUses.GroupOf(UnitInfo) = TUsesGroup.Rtl);
  UnitInfo.UnitName := 'IdHTTP';
  UnitInfo.FileName := 'C:\Program Files\Embarcadero\Studio\23.0\source\Indy10\Protocols\IdHTTP.pas';
  Assert.IsTrue(TCompletionUses.GroupOf(UnitInfo) = TUsesGroup.Rtl);
  UnitInfo.FileName := 'C:\Komponenten\Indy\IdHTTP.pas';
  Assert.IsTrue(TCompletionUses.GroupOf(UnitInfo) = TUsesGroup.Library_);
  Assert.AreEqual('$(BDS)\source\Indy10\Protocols\IdHTTP.pas',
    TCompletionUses.ShortPath('C:\Program Files\Embarcadero\Studio\23.0\source\Indy10\Protocols\IdHTTP.pas'));
  Assert.AreEqual('C:\Komponenten\Indy\IdHTTP.pas', TCompletionUses.ShortPath('C:\Komponenten\Indy\IdHTTP.pas'));
end;

procedure TCompletionUsesTests.SiteReadsIncompleteListAndOtherSection;
var
  Tree: TSyntaxTree;
  Site: TUsesSite;
begin
  Tree := TPascalParser.Parse(UnitHaupt);
  try
    Site := TCompletionUses.SiteAt(Tree.Tokens, PositionOf(UnitHaupt, 'Gener'));
    Assert.IsTrue(Site.Section = TUsesSection.Interface_);
    Assert.AreEqual('System.SysUtils', string.Join(',', Site.Here));
    Assert.AreEqual('System.Generics.Defaults', string.Join(',', Site.Other));
    Site := TCompletionUses.SiteAt(Tree.Tokens, PositionOf(UnitHaupt, 'uses System.Gen'));
    Assert.IsTrue(Site.Section = TUsesSection.Implementation_);
    Assert.AreEqual('', string.Join(',', Site.Here));
    Assert.AreEqual('System.SysUtils,Gener', string.Join(',', Site.Other));
  finally
    Tree.Free;
  end;
end;

{ TUsesGapTests }

/// <summary>Fügt AEdit ein, AShift Spalten weiter rechts (nur einfügen, wie die IDE).</summary>
function ApplyShifted(const AText: string; const AEdit: TTextEdit; AShift: Integer): string;
var
  mIndex, mLine, mOffset: Integer;
begin
  mLine := 0;
  mIndex := 1;
  while (mLine < AEdit.Range.StartPos.Line) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mIndex);
  end;
  mOffset := mIndex - 1 + AEdit.Range.StartPos.Character + AShift;
  Result := Copy(AText, 1, mOffset) + AEdit.NewText + Copy(AText, mOffset + 1, MaxInt);
end;

procedure TUsesGapTests.CheckBoth(const AText, AMarker, AUnit: string; AInInterface: Boolean;
  const AExpected: string);
var
  mEdit: TTextEdit;
  mShift: Integer;
  mResult: string;
  mTree: TSyntaxTree;
  mReference: TUsesReference;
  mFound: Boolean;
begin
  Assert.IsTrue(TUsesClauses.AddUnitInGap(TPascalLexer.Tokenize(AText), AText, Pos(AMarker, AText) - 1, AUnit,
    #13#10, mEdit), 'sichere Stelle gefunden');
  for mShift := 0 to 1 do
  begin
    mResult := ApplyShifted(AText, mEdit, mShift);
    if mShift = 0 then
    begin
      Assert.AreEqual(AExpected, mResult, 'genau an der Stelle');
    end;
    mTree := TPascalParser.Parse(mResult);
    try
      Assert.AreEqual(0, Length(mTree.Diagnostics), Format('fehlerfrei (Versatz %d): %s', [mShift, mResult]));
    finally
      mTree.Free;
    end;
    mFound := False;
    for mReference in TUsesClauses.References(TPascalLexer.Tokenize(mResult)) do
    begin
      if SameText(mReference.Name, AUnit) then
      begin
        Assert.AreEqual(AInInterface, mReference.InInterface, Format('richtige Klausel (Versatz %d)', [mShift]));
        mFound := True;
      end;
    end;
    Assert.IsTrue(mFound, Format('Unit eingetragen (Versatz %d): %s', [mShift, mResult]));
  end;
end;

procedure TUsesGapTests.CheckNone(const AText, AMarker: string);
var
  mEdit: TTextEdit;
begin
  Assert.IsFalse(TUsesClauses.AddUnitInGap(TPascalLexer.Tokenize(AText), AText, Pos(AMarker, AText) - 1,
    'System.Types', #13#10, mEdit), 'kein Vorschlag: ' + AText);
end;

procedure TUsesGapTests.OneUnitPerLine;
begin
  CheckBoth('unit U;'#13#10'interface'#13#10'uses'#13#10'  System.SysUtils,'#13#10'  System.Classes;'#13#10 +
    'type TA = Integer;'#13#10'implementation'#13#10'end.', 'type', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses'#13#10'  System.Types, System.SysUtils,'#13#10 +
    '  System.Classes;'#13#10'type TA = Integer;'#13#10'implementation'#13#10'end.');
end;

procedure TUsesGapTests.SeveralUnitsInOneLine;
begin
  CheckBoth('unit U;'#13#10'interface'#13#10'uses'#13#10'  System.SysUtils, System.Classes;'#13#10 +
    'implementation'#13#10'end.', 'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses'#13#10'  System.Types, System.SysUtils, System.Classes;'#13#10 +
    'implementation'#13#10'end.');
end;

procedure TUsesGapTests.UsesAndFirstUnitInOneLine;
begin
  CheckBoth('unit U;'#13#10'interface'#13#10'uses System.SysUtils,'#13#10'  System.Classes;'#13#10 +
    'implementation'#13#10'end.', 'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses System.Types, System.SysUtils,'#13#10'  System.Classes;'#13#10 +
    'implementation'#13#10'end.');
end;

procedure TUsesGapTests.WithComments;
begin
  CheckBoth('unit U;'#13#10'interface'#13#10'uses // Basis'#13#10'  { Laufzeit } System.SysUtils, // Text'#13#10 +
    '  System.Classes;'#13#10'implementation'#13#10'end.', 'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses // Basis'#13#10'  { Laufzeit } System.Types, System.SysUtils, // Text' +
    #13#10'  System.Classes;'#13#10'implementation'#13#10'end.');
end;

procedure TUsesGapTests.WithConditionalBlock;
begin
  // Der erste Name steht in {$IFDEF}: Die neue Unit kommt vor den ersten Namen dahinter, nicht in den Block.
  CheckBoth('unit U;'#13#10'interface'#13#10'uses'#13#10'  {$IFDEF MSWINDOWS}'#13#10'  Winapi.Windows,'#13#10 +
    '  {$ENDIF}'#13#10'  System.SysUtils;'#13#10'implementation'#13#10'end.', 'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses'#13#10'  {$IFDEF MSWINDOWS}'#13#10'  Winapi.Windows,'#13#10 +
    '  {$ENDIF}'#13#10'  System.Types, System.SysUtils;'#13#10'implementation'#13#10'end.');
end;

procedure TUsesGapTests.ProgramWithInClause;
begin
  CheckBoth('program P;'#13#10'uses'#13#10'  Vcl.Forms,'#13#10'  uMain in ''uMain.pas'' {Form1};'#13#10 +
    'begin'#13#10'end.', 'begin', 'System.Types', False,
    'program P;'#13#10'uses'#13#10'  System.Types, Vcl.Forms,'#13#10'  uMain in ''uMain.pas'' {Form1};' +
    #13#10'begin'#13#10'end.');
end;

procedure TUsesGapTests.ImplementationClause;
begin
  CheckBoth('unit U;'#13#10'interface'#13#10'uses System.SysUtils;'#13#10'implementation'#13#10'uses'#13#10 +
    '  System.Classes;'#13#10'procedure X;'#13#10'begin'#13#10'end;'#13#10'end.', 'begin', 'System.Types', False,
    'unit U;'#13#10'interface'#13#10'uses System.SysUtils;'#13#10'implementation'#13#10'uses'#13#10 +
    '  System.Types, System.Classes;'#13#10'procedure X;'#13#10'begin'#13#10'end;'#13#10'end.');
end;

procedure TUsesGapTests.NoSafePlace;
begin
  // Ohne uses im Abschnitt (hinter "implementation" folgt das Zeilenende).
  CheckNone('unit U;'#13#10'interface'#13#10'uses System.SysUtils;'#13#10'implementation'#13#10 +
    'procedure X;'#13#10'begin'#13#10'end;'#13#10'end.', 'begin');
  // Erster Name ganz links.
  CheckNone('unit U;'#13#10'interface'#13#10'uses'#13#10'System.SysUtils;'#13#10'implementation'#13#10'end.',
    'interface');
  // Kein Leerzeichen vor dem ersten Namen.
  CheckNone('unit U;'#13#10'interface'#13#10'uses {Basis}System.SysUtils;'#13#10'implementation'#13#10'end.',
    'interface');
  // Einrückung mit Tabulator: ungemessen, also nicht.
  CheckNone('unit U;'#13#10'interface'#13#10'uses'#13#10#9'System.SysUtils;'#13#10'implementation'#13#10'end.',
    'interface');
end;

procedure TUsesGapTests.NonAsciiOrTabBeforeThePlace;
begin
  // Die IDE zählt die Spalte in UTF-8-Bytes bzw. Tab-Spalten: Umlaut oder Tabulator vor der Stelle in derselben Zeile
  // → kein Eintrag.
  CheckNone('unit U;'#13#10'interface'#13#10'uses {Gr'#$00F6#$00DF'e} System.SysUtils;'#13#10'implementation' +
    #13#10'end.', 'interface');
  CheckNone('unit U;'#13#10'interface'#13#10'uses'#9'{Basis} System.SysUtils;'#13#10'implementation'#13#10'end.',
    'interface');
  // Dieselbe Zeile nur mit ASCII: Eintrag wie bisher.
  CheckBoth('unit U;'#13#10'interface'#13#10'uses {Basis} System.SysUtils;'#13#10'implementation'#13#10'end.',
    'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses {Basis} System.Types, System.SysUtils;'#13#10'implementation'#13#10'end.');
  // Umlaut nur in einer Zeile davor: zählt nicht.
  CheckBoth('unit U;'#13#10'interface'#13#10'uses // Gr'#$00F6#$00DF'e'#13#10'  System.SysUtils;'#13#10 +
    'implementation'#13#10'end.', 'interface', 'System.Types', True,
    'unit U;'#13#10'interface'#13#10'uses // Gr'#$00F6#$00DF'e'#13#10'  System.Types, System.SysUtils;'#13#10 +
    'implementation'#13#10'end.');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionUsesTests);
  TDUnitX.RegisterTestFixture(TUsesGapTests);

end.
