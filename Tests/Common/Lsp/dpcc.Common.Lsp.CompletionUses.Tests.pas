unit dpcc.Common.Lsp.CompletionUses.Tests;

// Vervollständigung im uses-Abschnitt (#469): Gruppen, ausgeblendete eingebundene Units, Kurzformen,
// Hinweis auf den anderen Abschnitt, Zirkelbezüge, Details und der Schalter completion.usesDetails.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompiledUnits;

type
  [TestFixture]
  TCompletionUsesTests = class
  private
    FIndex: ISymbolIndex;
    FResolver: TNameResolver;
    function ItemsAt(const AText, AMarker: string): TCompletionItems; overload;
    function ItemsAt(const AText, AMarker: string; AUsesDetails: Boolean): TCompletionItems; overload;
    function ItemsWith(const AText, AMarker: string; AUsesDetails: Boolean;
      const ACompiled: TCompletionCompiledUnitsFunc): TCompletionItems;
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
    /// <summary>S3: Units nur als .dcu als eigene Einträge (Gruppe nach Ordner, Pfad der .dcu, kein Zirkelbezug);
    /// eine Unit mit Quelltext und .dcu einmal, mit ihrem Eintrag aus dem Index.</summary>
    [Test]
    procedure CompiledUnitsJoinTheList;
    /// <summary>S3: Sammelt das Verzeichnis noch (Rückruf liefert nil), kommt die Liste wie bisher.</summary>
    [Test]
    procedure WhileCollectingListStaysAsBefore;
    /// <summary>S3: Auch die schlichte Liste (completion.usesDetails aus) nennt die .dcu-Units, ohne Doppelte.</summary>
    [Test]
    procedure PlainListIncludesCompiledUnits;
    /// <summary>S3: Hinweis auf den anderen Abschnitt und schon eingebundene Units wie bei Units mit Quelltext.
    /// </summary>
    [Test]
    procedure CompiledUnitsKnowTheSections;
  end;

  /// <summary>S3: Verzeichnis der Units aus .dcu-Dateien (Temp-Ordner).</summary>
  [TestFixture]
  TCompiledUnitDirectoryTests = class
  private
    FRoot: string;
    FCase: Integer;
    /// <summary>Ordner AName mit leeren Dateien AFiles, je Test eigener Ordner.</summary>
    function Folder(const AName: string; const AFiles: array of string): string;
  public
    /// <summary>Ein Temp-Ordner für alle Tests: Das erste TPath/TDirectory legt Zwischenspeicher der RTL an, die
    /// sonst als Leck im Setup des ersten Tests zählen.</summary>
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    /// <summary>Namen aus *.dcu in Suchreihenfolge, Doppelte einmal (erste Fundstelle), keine anderen Dateien.
    /// </summary>
    [Test]
    procedure ListsDcuNamesInSearchOrder;
    /// <summary>Fehlende Ordner und leere Pfade: kein Fehler, keine Meldung.</summary>
    [Test]
    procedure MissingFolderIsNoError;
    /// <summary>Im Hintergrund: Lookup antwortet sofort mit False und plant das Sammeln nur einmal.</summary>
    [Test]
    procedure LookupNeverWaits;
    /// <summary>Neue .dcu erscheinen nach der Prüfung des Ordners (Zeitstempel).</summary>
    [Test]
    procedure ChangedFolderIsReadAgain;
    [Test]
    procedure UnitNames;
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

  /// <summary>S5: Unit aus dem uses des implementation-Teils in das des interface-Teils holen (TUsesClauses.AddUnit
  /// und RemoveFromImplementation). Je Lage der Unit in der Klausel der Text danach: die Unit genau einmal, im
  /// interface-Teil, fehlerfrei; ohne Komma- oder Klauselreste.</summary>
  [TestFixture]
  TUsesMoveTests = class
  private
    /// <summary>Holt System.Classes aus AImplementationUses nach oben; AExpected ist die Klausel danach.</summary>
    procedure CheckMove(const AImplementationUses, AExpected: string);
    procedure CheckRemoval(const AText, AMarker: string; AExpected: TUsesRemoval; const AHow: string);
  public
    /// <summary>Einzige Unit: die ganze Klausel fällt weg, ohne zusätzliche Leerzeile.</summary>
    [Test]
    procedure OnlyUnitTakesTheClause;
    [Test]
    procedure FirstUnit;
    [Test]
    procedure MiddleUnit;
    [Test]
    procedure LastUnit;
    [Test]
    procedure SeveralUnitsInOneLine;
    [Test]
    procedure SeveralLinesWithSeveralUnits;
    [Test]
    procedure UsesAndFirstUnitInOneLine;
    /// <summary>Der Teil "in '…'" gehört zum Eintrag und fällt mit ihm weg.</summary>
    [Test]
    procedure WithInClause;
    /// <summary>Unten ohne Namespace geschrieben (Classes für System.Classes).</summary>
    [Test]
    procedure ShortNameThroughNamespace;
    /// <summary>Listen mit Direktiven oder //-Kommentaren bleiben stehen (Kept).</summary>
    [Test]
    procedure ClauseWithDirectiveOrLineCommentStays;
    /// <summary>Nur beim Tippen im interface-Teil und nur, wenn die Unit unten steht (sonst NotThere).</summary>
    [Test]
    procedure OnlyFromTheInterface;
    /// <summary>UsedUnitsAt: im interface-Teil nur dessen uses, im implementation-Teil beide.</summary>
    [Test]
    procedure UsedUnitsFollowTheSection;
  end;

implementation

uses
  dpcc.Common.Lsp.Completion.Lists,
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.Diagnostics,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.Lexer,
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
begin
  Result := ItemsWith(AText, AMarker, AUsesDetails, nil);
end;

function TCompletionUsesTests.ItemsWith(const AText, AMarker: string; AUsesDetails: Boolean;
  const ACompiled: TCompletionCompiledUnitsFunc): TCompletionItems;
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
    Request.CompiledUnitsFor := ACompiled;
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

const
  BdsLib = 'C:\Program Files (x86)\Embarcadero\Studio\37.0\lib\Win32\release\';

function CompiledUnit(const AUnitName, AFileName: string): TCompiledUnit;
begin
  Result.UnitName := AUnitName;
  Result.FileName := AFileName;
end;

/// <summary>Verzeichnis wie aus Bibliothekspfad und Drittanbieter-Ordner; System.Classes gibt es auch als Quelltext.
/// </summary>
function CompiledSample: TCompletionCompiledUnitsFunc;
begin
  Result :=
    function(const AFileName: string): TArray<TCompiledUnit>
    begin
      Result := [CompiledUnit('FireDAC.Comp.Client', BdsLib + 'FireDAC.Comp.Client.dcu'),
        CompiledUnit('Vendor.Grid', 'C:\Libs\Vendor\Vendor.Grid.dcu'),
        CompiledUnit('System.Classes', BdsLib + 'System.Classes.dcu')];
    end;
end;

procedure TCompletionUsesTests.CompiledUnitsJoinTheList;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
  Count: Integer;
begin
  Items := ItemsWith(StringReplace(UnitHaupt, 'Gener', 'Fire', []), 'Fire', True, CompiledSample());
  Assert.IsTrue(Find(Items, 'FireDAC.Comp.Client', Item), Names(Items));
  Assert.AreEqual('rtl', Item.UsesGroup, 'aus dem Installationsordner');
  Assert.AreEqual('$(BDS)\lib\Win32\release\FireDAC.Comp.Client.dcu', Item.Detail);
  Assert.AreEqual('FireDAC.Comp.Client', Item.TextEdit.NewText);
  Assert.AreEqual(9, Item.Kind);
  Assert.AreEqual('', Item.UsesCycle, 'ohne Quelltext nicht prüfbar');
  Assert.AreEqual(0, Integer(Length(Item.UsesTypes)));
  Assert.AreEqual('System.SysUtils', string.Join(' ', Item.UsesHidden));
  Items := ItemsWith(StringReplace(UnitHaupt, 'Gener', 'Vend', []), 'Vend', True, CompiledSample());
  Assert.IsTrue(Find(Items, 'Vendor.Grid', Item));
  Assert.AreEqual('library', Item.UsesGroup, 'Drittanbieter');
  Assert.AreEqual('C:\Libs\Vendor\Vendor.Grid.dcu', Item.Detail);
  // Quelltext und .dcu: einmal, mit dem Eintrag des Index.
  Items := ItemsWith(StringReplace(UnitHaupt, 'Gener', 'Classes', []), 'Classes', True, CompiledSample());
  Count := 0;
  for Item in Items.Items do
  begin
    if Item.Name = 'System.Classes' then
    begin
      Inc(Count);
      Assert.AreEqual('$(BDS)\source\rtl\common\System.Classes.pas', Item.Detail);
    end;
  end;
  Assert.AreEqual(1, Count);
end;

procedure TCompletionUsesTests.WhileCollectingListStaysAsBefore;
var
  Text: string;
  Collecting: TCompletionCompiledUnitsFunc;
begin
  Text := StringReplace(UnitHaupt, 'Gener', 'S', []);
  Collecting :=
    function(const AFileName: string): TArray<TCompiledUnit>
    begin
      Result := nil;
    end;
  Assert.AreEqual(Names(ItemsAt(Text, ', S')), Names(ItemsWith(Text, ', S', True, Collecting)));
end;

procedure TCompletionUsesTests.PlainListIncludesCompiledUnits;
var
  Items: TCompletionItems;
begin
  Items := ItemsWith(StringReplace(UnitHaupt, 'Gener', 'Fire', []), 'Fire', False, CompiledSample());
  Assert.AreEqual('FireDAC.Comp.Client', Names(Items));
  Items := ItemsWith(StringReplace(UnitHaupt, 'Gener', 'System.Cla', []), 'System.Cla', False, CompiledSample());
  Assert.AreEqual('System.Classes', Names(Items), 'einmal');
end;

procedure TCompletionUsesTests.CompiledUnitsKnowTheSections;
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Text := StringReplace(StringReplace(UnitHaupt, 'Gener', 'Vend', []), 'uses System.Generics.Defaults;',
    'uses System.Generics.Defaults, Vendor.Grid;', []);
  Items := ItemsWith(Text, 'Vend', True, CompiledSample());
  Assert.IsTrue(Find(Items, 'Vendor.Grid', Item));
  Assert.AreEqual('implementation', Item.UsesElsewhere);
  Text := StringReplace(UnitHaupt, 'Gener', 'Vendor.Grid, Vend', []);
  Items := ItemsWith(Text, 'Grid, Vend', True, CompiledSample());
  Assert.IsFalse(Find(Items, 'Vendor.Grid', Item), 'schon eingebunden');
end;

{ TCompiledUnitDirectoryTests }

procedure TCompiledUnitDirectoryTests.SetupFixture;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'dpcc-dcu-' + TGUID.NewGuid.ToString.Replace('{', '').Replace('}', ''));
  TDirectory.CreateDirectory(FRoot);
end;

procedure TCompiledUnitDirectoryTests.TearDownFixture;
begin
  if TDirectory.Exists(FRoot) then
  begin
    TDirectory.Delete(FRoot, True);
  end;
end;

function TCompiledUnitDirectoryTests.Folder(const AName: string; const AFiles: array of string): string;
var
  FileName: string;
begin
  Inc(FCase);
  Result := TPath.Combine(FRoot, IntToStr(FCase) + AName);
  TDirectory.CreateDirectory(Result);
  for FileName in AFiles do
  begin
    TFile.WriteAllText(TPath.Combine(Result, FileName), '');
  end;
end;

/// <summary>Namen der Units, sortiert, mit Leerzeichen getrennt.</summary>
function SortedNames(const AUnits: TArray<TCompiledUnit>): string;
var
  List: TStringList;
  Entry: TCompiledUnit;
begin
  List := TStringList.Create;
  try
    for Entry in AUnits do
    begin
      List.Add(Entry.UnitName);
    end;
    List.Sort;
    Result := string.Join(' ', List.ToStringArray);
  finally
    List.Free;
  end;
end;

procedure TCompiledUnitDirectoryTests.ListsDcuNamesInSearchOrder;
var
  First, Second: string;
  Directory: TCompiledUnitDirectory;
  Units: TArray<TCompiledUnit>;
  Entry: TCompiledUnit;
begin
  First := Folder('a', ['FireDAC.Comp.Client.dcu', 'Vendor.Grid.dcu', 'Liesmich.txt', 'kein name.dcu',
    'Vendor.Grid.pas']);
  Second := Folder('b', ['vendor.grid.dcu', 'Other.dcu']);
  Directory := TCompiledUnitDirectory.Create(0);
  try
    Assert.IsTrue(Directory.Lookup([First, Second], Units));
    Assert.AreEqual('FireDAC.Comp.Client Other Vendor.Grid', SortedNames(Units));
    for Entry in Units do
    begin
      if SameText(Entry.UnitName, 'Vendor.Grid') then
      begin
        Assert.AreEqual(TPath.Combine(First, 'Vendor.Grid.dcu'), Entry.FileName, 'erste Fundstelle');
      end;
    end;
  finally
    Directory.Free;
  end;
end;

procedure TCompiledUnitDirectoryTests.MissingFolderIsNoError;
var
  Existing: string;
  Directory: TCompiledUnitDirectory;
  Units: TArray<TCompiledUnit>;
  Messages: TStringList;
begin
  Existing := Folder('a', ['Vendor.Grid.dcu']);
  Messages := TStringList.Create;
  Directory := TCompiledUnitDirectory.Create(0);
  try
    Directory.OnLog :=
      procedure(const AText: string)
      begin
        if not AText.Contains('im Hintergrund') then
        begin
          Messages.Add(AText);
        end;
      end;
    Assert.IsTrue(Directory.Lookup([TPath.Combine(FRoot, 'fehlt'), '', Existing], Units));
    Assert.AreEqual('Vendor.Grid', SortedNames(Units));
    Assert.AreEqual('', Messages.Text.Trim);
    Assert.IsFalse(Directory.Lookup([], Units), 'ohne Ordner');
  finally
    Directory.Free;
    Messages.Free;
  end;
end;

procedure TCompiledUnitDirectoryTests.LookupNeverWaits;
var
  Existing: string;
  Directory: TCompiledUnitDirectory;
  Units: TArray<TCompiledUnit>;
  Watch: TStopwatch;
begin
  Existing := Folder('a', ['Vendor.Grid.dcu']);
  // Das Sammeln wäre erst nach einer Minute dran: Lookup darf darauf nicht warten.
  Directory := TCompiledUnitDirectory.Create(60000);
  try
    Watch := TStopwatch.StartNew;
    Assert.IsFalse(Directory.Lookup([Existing], Units), 'läuft noch');
    Assert.AreEqual(0, Integer(Length(Units)));
    Assert.IsFalse(Directory.Lookup([Existing], Units), 'weiter nicht fertig');
    Assert.IsTrue(Watch.ElapsedMilliseconds < 500, 'sofort zurück');
  finally
    Watch := TStopwatch.StartNew;
    Directory.Free;
  end;
  Assert.IsTrue(Watch.ElapsedMilliseconds < 2000, 'Beenden wartet nicht auf geplantes Sammeln');
end;

procedure TCompiledUnitDirectoryTests.ChangedFolderIsReadAgain;
var
  Existing: string;
  Directory: TCompiledUnitDirectory;
  Units: TArray<TCompiledUnit>;
begin
  Existing := Folder('a', ['Vendor.Grid.dcu']);
  Directory := TCompiledUnitDirectory.Create(0);
  try
    Directory.RecheckMs := 0;
    Assert.IsTrue(Directory.Lookup([Existing], Units));
    Assert.AreEqual('Vendor.Grid', SortedNames(Units));
    Sleep(30);
    TFile.WriteAllText(TPath.Combine(Existing, 'Neu.dcu'), '');
    Assert.IsTrue(Directory.Lookup([Existing], Units));
    Assert.AreEqual('Neu Vendor.Grid', SortedNames(Units));
  finally
    Directory.Free;
  end;
end;

procedure TCompiledUnitDirectoryTests.UnitNames;
begin
  Assert.IsTrue(TCompiledUnitDirectory.IsUnitName('System.SysUtils'));
  Assert.IsTrue(TCompiledUnitDirectory.IsUnitName('_X.Y2'));
  Assert.IsFalse(TCompiledUnitDirectory.IsUnitName('kein name'));
  Assert.IsFalse(TCompiledUnitDirectory.IsUnitName('A..B'));
  Assert.IsFalse(TCompiledUnitDirectory.IsUnitName('1A'));
  Assert.IsFalse(TCompiledUnitDirectory.IsUnitName(''));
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

{ TUsesMoveTests }

const
  cMoveBefore = '  System.SysUtils';
  cMoveAfter = '  System.SysUtils,'#13#10'  System.Classes';

/// <summary>Unit U: AInterfaceUses im uses des interface-Teils, ein Feld vom Typ TStrings (dort wird getippt),
/// AImplementationUses (samt Leerzeile oder '') hinter "implementation" und einer Leerzeile.</summary>
function MoveText(const AInterfaceUses, AImplementationUses: string): string;
begin
  Result := 'unit U;'#13#10'interface'#13#10'uses'#13#10 + AInterfaceUses + ';'#13#10'type'#13#10 +
    '  TA = class'#13#10'    FList: TStrings;'#13#10'  end;'#13#10'implementation'#13#10#13#10 +
    AImplementationUses + 'procedure X;'#13#10'begin'#13#10'end;'#13#10#13#10'end.';
end;

/// <summary>Offset ab 0 der Position APosition in AText.</summary>
function MoveOffset(const AText: string; const APosition: TTextPosition): Integer;
var
  mIndex, mLine: Integer;
begin
  mLine := 0;
  mIndex := 1;
  while (mLine < APosition.Line) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mIndex);
  end;
  Result := mIndex - 1 + APosition.Character;
end;

function ApplyMoveEdit(const AText: string; const AEdit: TTextEdit): string;
begin
  Result := Copy(AText, 1, MoveOffset(AText, AEdit.Range.StartPos)) + AEdit.NewText +
    Copy(AText, MoveOffset(AText, AEdit.Range.EndPos) + 1, MaxInt);
end;

procedure TUsesMoveTests.CheckMove(const AImplementationUses, AExpected: string);
var
  mText, mResult: string;
  mTokens: TArray<TPascalToken>;
  mAdd, mRemove: TTextEdit;
  mTree: TSyntaxTree;
  mReference: TUsesReference;
  mCount: Integer;
begin
  mText := MoveText(cMoveBefore, AImplementationUses);
  mTokens := TPascalLexer.Tokenize(mText);
  Assert.IsTrue(TUsesClauses.AddUnit(mTokens, Pos('TStrings', mText) - 1, 'System.Classes', #13#10, mAdd),
    'Eintrag oben');
  Assert.IsTrue(TUsesClauses.RemoveFromImplementation(mTokens, Pos('TStrings', mText) - 1, 'System.Classes',
    ['System'], mRemove) = TUsesRemoval.Removed, 'Streichen unten: ' + AImplementationUses);
  Assert.AreEqual('', mRemove.NewText, 'streicht nur');
  // Die hintere Änderung zuerst, damit die Stelle der vorderen gültig bleibt.
  mResult := ApplyMoveEdit(ApplyMoveEdit(mText, mRemove), mAdd);
  Assert.AreEqual(MoveText(cMoveAfter, AExpected), mResult, 'Text danach');
  mTree := TPascalParser.Parse(mResult);
  try
    Assert.AreEqual(0, Length(mTree.Diagnostics), 'fehlerfrei: ' + mResult);
  finally
    mTree.Free;
  end;
  mCount := 0;
  for mReference in TUsesClauses.References(TPascalLexer.Tokenize(mResult)) do
  begin
    if SameText(mReference.Name, 'System.Classes') or SameText(mReference.Name, 'Classes') then
    begin
      Inc(mCount);
      Assert.IsTrue(mReference.InInterface, 'im interface-Teil: ' + mResult);
    end;
  end;
  Assert.AreEqual(1, mCount, 'genau einmal: ' + mResult);
end;

procedure TUsesMoveTests.CheckRemoval(const AText, AMarker: string; AExpected: TUsesRemoval; const AHow: string);
var
  mEdit: TTextEdit;
begin
  Assert.IsTrue(TUsesClauses.RemoveFromImplementation(TPascalLexer.Tokenize(AText), Pos(AMarker, AText) - 1,
    'System.Classes', ['System'], mEdit) = AExpected, AHow);
end;

procedure TUsesMoveTests.OnlyUnitTakesTheClause;
begin
  CheckMove('uses'#13#10'  System.Classes;'#13#10#13#10, '');
end;

procedure TUsesMoveTests.FirstUnit;
begin
  CheckMove('uses'#13#10'  System.Classes,'#13#10'  System.Types;'#13#10#13#10,
    'uses'#13#10'  System.Types;'#13#10#13#10);
end;

procedure TUsesMoveTests.MiddleUnit;
begin
  CheckMove('uses'#13#10'  System.Types,'#13#10'  System.Classes,'#13#10'  System.Math;'#13#10#13#10,
    'uses'#13#10'  System.Types,'#13#10'  System.Math;'#13#10#13#10);
end;

procedure TUsesMoveTests.LastUnit;
begin
  CheckMove('uses'#13#10'  System.Types,'#13#10'  System.Classes;'#13#10#13#10,
    'uses'#13#10'  System.Types;'#13#10#13#10);
end;

procedure TUsesMoveTests.SeveralUnitsInOneLine;
begin
  CheckMove('uses System.Classes, System.Types, System.Math;'#13#10#13#10,
    'uses System.Types, System.Math;'#13#10#13#10);
  CheckMove('uses System.Types, System.Classes, System.Math;'#13#10#13#10,
    'uses System.Types, System.Math;'#13#10#13#10);
  CheckMove('uses System.Types, System.Math, System.Classes;'#13#10#13#10,
    'uses System.Types, System.Math;'#13#10#13#10);
end;

procedure TUsesMoveTests.SeveralLinesWithSeveralUnits;
begin
  CheckMove('uses'#13#10'  System.Types, System.Classes,'#13#10'  System.Math;'#13#10#13#10,
    'uses'#13#10'  System.Types,'#13#10'  System.Math;'#13#10#13#10);
  CheckMove('uses'#13#10'  System.Types,'#13#10'  System.Classes, System.Math;'#13#10#13#10,
    'uses'#13#10'  System.Types,'#13#10'  System.Math;'#13#10#13#10);
end;

procedure TUsesMoveTests.UsesAndFirstUnitInOneLine;
begin
  CheckMove('uses System.Classes,'#13#10'  System.Types;'#13#10#13#10, 'uses System.Types;'#13#10#13#10);
end;

procedure TUsesMoveTests.WithInClause;
begin
  CheckMove('uses'#13#10'  System.Classes in ''Lib\System.Classes.pas'','#13#10'  System.Types;'#13#10#13#10,
    'uses'#13#10'  System.Types;'#13#10#13#10);
  CheckMove('uses'#13#10'  System.Types,'#13#10'  System.Classes in ''Lib\System.Classes.pas'';'#13#10#13#10,
    'uses'#13#10'  System.Types;'#13#10#13#10);
end;

procedure TUsesMoveTests.ShortNameThroughNamespace;
begin
  CheckMove('uses Classes, System.Types;'#13#10#13#10, 'uses System.Types;'#13#10#13#10);
end;

procedure TUsesMoveTests.ClauseWithDirectiveOrLineCommentStays;
begin
  CheckRemoval(MoveText(cMoveBefore, 'uses'#13#10'  {$IFDEF MSWINDOWS}'#13#10'  System.Classes,'#13#10 +
    '  {$ENDIF}'#13#10'  System.Types;'#13#10#13#10), 'TStrings', TUsesRemoval.Kept, 'mit Direktive');
  CheckRemoval(MoveText(cMoveBefore, 'uses'#13#10'  System.Classes, // Listen'#13#10'  System.Types;'#13#10#13#10),
    'TStrings', TUsesRemoval.Kept, 'mit //-Kommentar');
end;

procedure TUsesMoveTests.OnlyFromTheInterface;
begin
  // Getippt im implementation-Teil: Dort gilt die Unit schon.
  CheckRemoval(MoveText(cMoveBefore, 'uses'#13#10'  System.Classes;'#13#10#13#10), 'begin', TUsesRemoval.NotThere,
    'implementation-Teil');
  // Die Unit steht unten nicht.
  CheckRemoval(MoveText(cMoveBefore, 'uses'#13#10'  System.Types;'#13#10#13#10), 'TStrings',
    TUsesRemoval.NotThere, 'nicht unten');
  CheckRemoval(MoveText(cMoveBefore, ''), 'TStrings', TUsesRemoval.NotThere, 'ohne uses unten');
  // Programm: kein interface-Teil.
  CheckRemoval('program P;'#13#10'uses'#13#10'  System.Classes;'#13#10'var'#13#10'  L: TStrings;'#13#10 +
    'begin'#13#10'end.', 'TStrings', TUsesRemoval.NotThere, 'Programm');
end;

procedure TUsesMoveTests.UsedUnitsFollowTheSection;
var
  mText: string;
  mTokens: TArray<TPascalToken>;
begin
  mText := MoveText(cMoveBefore, 'uses'#13#10'  System.Classes;'#13#10#13#10);
  mTokens := TPascalLexer.Tokenize(mText);
  Assert.AreEqual('System.SysUtils', string.Join(',', TUsesClauses.UsedUnitsAt(mTokens, Pos('TStrings', mText) - 1)),
    'interface-Teil');
  Assert.AreEqual('System.SysUtils,System.Classes', string.Join(',', TUsesClauses.UsedUnitsAt(mTokens,
    Pos('begin', mText) - 1)), 'implementation-Teil');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionUsesTests);
  TDUnitX.RegisterTestFixture(TUsesGapTests);
  TDUnitX.RegisterTestFixture(TUsesMoveTests);
  TDUnitX.RegisterTestFixture(TCompiledUnitDirectoryTests);

end.
