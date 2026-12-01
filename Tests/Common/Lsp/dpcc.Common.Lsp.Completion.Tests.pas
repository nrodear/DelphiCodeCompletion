unit dpcc.Common.Lsp.Completion.Tests;

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TestSupport,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.Completion;

type
  [TestFixture]
  TLspCompletionTests = class(TLspCompletionTestCase)
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ScopeListsLocalsMembersAndUsedUnits;
    [Test]
    procedure OwnMethodsSurviveTruncation;
    /// <summary>Look-ahead: Steht der Cursor mitten im Wort, bleibt der Eintrag dieses Namens beim Kürzen auf
    /// MaxItems in der Antwort.</summary>
    [Test]
    procedure WholeWordSurvivesTruncation;
    [Test]
    procedure PlainItemsHaveNoTextEdit;
    [Test]
    procedure ItemsCarryTheirScope;
    [Test]
    procedure NearestScopeComesFirstWithoutPrefix;
    [Test]
    procedure InlineVarBelowCaretIsNotOffered;
    [Test]
    procedure HiddenNamesAppearOnceWithHint;
    [Test]
    procedure ImportsKnowParameters;
    /// <summary>Überladungen und dieselbe Unit in zwei Dateien (zwei Projekte der Gruppe): ein Import-Vorschlag je
    /// Unit und Name; gleichnamige aus anderen Units bleiben.</summary>
    [Test]
    procedure ImportsAppearOncePerUnit;
    [Test]
    procedure ProjectImportsComeBeforeLibraryLimit;
    [Test]
    procedure ScopeFiltersByPrefix;
    [Test]
    procedure MembersAfterDotIncludeInherited;
    [Test]
    procedure MembersOfUnitAreInterfaceSymbols;
    [Test]
    procedure UsesClauseListsUnits;
    /// <summary>Die Vervollständigung in uses sortiert eine Kopie der Units, nicht den geteilten Schnappschuss des
    /// Index (ERangeError im Namensindex der Import-Vorschläge, Speicher-Optimierung Phase 2).</summary>
    [Test]
    procedure UsesClauseLeavesIndexOrderAlone;
    [Test]
    procedure NothingInCommentsAndStrings;
    [Test]
    procedure WritesCompletionList;
    /// <summary>Golden-Test: alle Felder von data in der heutigen Reihenfolge.</summary>
    [Test]
    procedure ToJsonWritesAllDataFields;
    /// <summary>Felder außerhalb des Gates (container, depth …) allein ergeben kein data.</summary>
    [Test]
    procedure ToJsonOmitsDataBelowGate;
    [Test]
    procedure FuzzyFindsSubsequencesAndAbbreviations;
    [Test]
    procedure FuzzySortsByScoreThenScope;
    [Test]
    procedure FuzzySetsFilterTextAndIsIncomplete;
    [Test]
    procedure IncompleteOnlyWhenMoreCanCome;
    [Test]
    procedure ImportLimitMarksIncomplete;
    /// <summary>S1: Viele Namen, die "TSt" nur als Teilfolge treffen, stehen im Namensindex vor wenigen mit diesem
    /// Anfang; die mit Namensanfang sind trotzdem alle in der Antwort, die schwächeren füllen bis zur Höchstzahl auf.
    /// </summary>
    [Test]
    procedure ImportLimitKeepsNameStarts;
    /// <summary>S1: Solange der Index lädt, aus nicht eingebundenen Units nur Treffer am Namens- oder Wortanfang.
    /// </summary>
    [Test]
    procedure ImportsWhileIndexLoadsOnlyStrongMatches;
    [Test]
    procedure NameFilterSkipsIndexSymbols;
    [Test]
    procedure StagedDeliversOwnScopeThenUsedUnits;
    [Test]
    procedure StagedKeepsImportsAfterUsedNames;
    [Test]
    procedure PartialJsonContinuesSortText;
    [Test]
    procedure PrefixModeKeepsStrictSelection;
    [Test]
    procedure OffersSymbolsOfUnusedUnitsWithUsesEdit;
    [Test]
    procedure ImportsNeedTwoCharactersAndSkipUsedUnits;
    /// <summary>Typen der IDE (dpcc/ideTypes): aus nicht eingebundener Unit mit uses-Eintrag, aus eingebundener
    /// ohne; nicht bei einem Zeichen.</summary>
    [Test]
    procedure OffersIdeTypesWithUsesEdit;
    [Test]
    procedure MembersCarryContainerDepthAndOverloads;
    /// <summary>Units als Einträge der Bezeichnerliste (kind 9): die eigene und die aus uses, ein Punktname als ein
    /// Eintrag, jede einmal; nicht an Typpositionen. Nach "Bib.Mathe." die Mitglieder der Unit.</summary>
    [Test]
    procedure ScopeOffersUnitNames;
    /// <summary>Eine eingebundene Unit passt auch ab einem späteren Namensteil ("Mat" → Bib.Mathe, usesFilter
    /// Mathe); nach "Bib." (selbst eine Unit) stehen hinter ihren Symbolen die eingebundenen Units mit diesem
    /// Anfang als Fortsetzung, "Bib.Mathe." bringt deren Mitglieder; ein gleichnamiger Bezeichner verdeckt sie.
    /// </summary>
    [Test]
    procedure UnitNamesMatchLaterPartAndContinue;
    /// <summary>Schlüsselwörter passend zur Stelle erst ab einem Zeichen, mit CompletionKeywordsWithoutPrefix (nur
    /// dpcc.LspServer für RAD Studio) auch ohne Eingabe.</summary>
    [Test]
    procedure KeywordsWithoutPrefixOnRequest;
  end;

implementation

uses
  dpcc.Common.Semantics.NameResolver,
  System.SysUtils,
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.Lists,
  dpcc.Common.Lsp.Completion.Values,
  dpcc.Common.Lsp.Completion.Postfix,
  dpcc.Common.Lsp.IdeTypes;

procedure TLspCompletionTests.Setup;
begin
  Prepare;
end;
procedure TLspCompletionTests.TearDown;
begin
  Release;
end;
procedure TLspCompletionTests.WarmUpFirstUse;
begin
  Setup;
  try
    ScopeListsLocalsMembersAndUsedUnits;
  finally
    TearDown;
  end;
end;
procedure TLspCompletionTests.ScopeListsLocalsMembersAndUsedUnits;
begin
  // Nächster Gültigkeitsbereich zuerst; Versteckt steht nur in implementation von Werkzeug. Die Units selbst am Ende
  // ihres Bereichs (System kennt der Index hier nicht).
  Assert.AreEqual('Wert Anzahl Self Name Bar Zaehler Melde TFoo Haupt TBasis Rechne Werkzeug',
    Names(ItemsAt(WithCode('  '), #10'begin'#10'  ')));
end;
procedure TLspCompletionTests.OwnMethodsSurviveTruncation;
var
  Source, Text: string;
  Index: Integer;
  Items: TCompletionItems;
begin
  // Rückmeldung 15.10.2026: Bei einem Vorfahren mit mehr als MaxItems kurzen Mitgliedern fielen eigene
  // Methoden mit längerem Namen beim Kürzen heraus.
  Source := 'unit Gross;'#10'interface'#10'type'#10'  TGross = class'#10'  public'#10;
  for Index := 0 to TLspCompletion.cMaxItems + 199 do
  begin
    Source := Source + '    procedure R' + IntToStr(Index) + ';'#10;
  end;
  Source := Source + '  end;'#10'implementation'#10'end.';
  FIndex.AddUnit(TIndexExtractor.ExtractText(Source, 'C:\P\Gross.pas', nil));
  Text := StringReplace(StringReplace(WithCode('  R'), 'uses Werkzeug;', 'uses Werkzeug, Gross;', []),
    'class(TBasis)', 'class(TGross)', []);
  Text := StringReplace(Text, '    procedure Bar(Anzahl: Integer);',
    '    procedure Bar(Anzahl: Integer);'#10'    procedure RechneSehrLangerName;', []);
  Items := ItemsAt(Text, #10'  R', TCompletionMatching.Fuzzy);
  Assert.IsTrue(Items.Incomplete);
  Assert.AreEqual<NativeInt>(TLspCompletion.cMaxItems, Length(Items.Items));
  Assert.IsTrue(Pos(' RechneSehrLangerName ', ' ' + Names(Items) + ' ') > 0, 'eigene Methode fehlt');
end;
procedure TLspCompletionTests.WholeWordSurvivesTruncation;
var
  Source, Text: string;
  Index: Integer;
  Items: TCompletionItems;
begin
  // Mehr als MaxItems Routinen mit "R" in einer eingebundenen Unit, der lange Name zuletzt.
  Source := 'unit Gross;'#10'interface'#10;
  for Index := 0 to TLspCompletion.cMaxItems + 199 do
  begin
    Source := Source + 'procedure R' + IntToStr(Index) + ';'#10;
  end;
  Source := Source + 'procedure RZielMitLangemNamen;'#10'implementation'#10'end.';
  FIndex.AddUnit(TIndexExtractor.ExtractText(Source, 'C:\P\Gross.pas', nil));
  // Vorbedingung: Am Wortende "R|" fällt er beim Kürzen heraus.
  Text := StringReplace(WithCode('  R'), 'uses Werkzeug;', 'uses Werkzeug, Gross;', []);
  Items := ItemsAt(Text, #10'  R');
  Assert.IsTrue(Items.Incomplete);
  Assert.IsFalse(Pos(' RZielMitLangemNamen ', ' ' + Names(Items) + ' ') > 0, 'Vorbedingung: gekürzt');
  // Mitten im Wort "R|ZielMitLangemNamen": Der Eintrag des ganzen Worts bleibt, das Präfix ist weiter "R".
  Text := StringReplace(WithCode('  RZielMitLangemNamen'), 'uses Werkzeug;', 'uses Werkzeug, Gross;', []);
  Items := ItemsAt(Text, #10'  R');
  Assert.IsTrue(Items.Incomplete);
  Assert.IsTrue(Pos(' RZielMitLangemNamen ', ' ' + Names(Items) + ' ') > 0, 'Ganzwort-Treffer fehlt');
  Assert.IsTrue(Pos(' R0 ', ' ' + Names(Items) + ' ') > 0, 'übrige Treffer wie am Wortende');
end;
procedure TLspCompletionTests.ScopeFiltersByPrefix;
begin
  Assert.AreEqual('Wert Werkzeug', Names(ItemsAt(WithCode('  We'), '  We')));
  Assert.AreEqual('TFoo', Names(ItemsAt(WithCode('  tf'), '  tf')));
end;
procedure TLspCompletionTests.MembersAfterDotIncludeInherited;
var
  Text: string;
begin
  Text := WithCode('  Wert.');
  Assert.AreEqual('Name Bar Zaehler Melde', Names(ItemsAt(Text, 'Wert.')));
  Text := WithCode('  Self.Za');
  Assert.AreEqual('Zaehler', Names(ItemsAt(Text, 'Self.Za')));
end;
procedure TLspCompletionTests.MembersOfUnitAreInterfaceSymbols;
var
  Text: string;
begin
  Text := WithCode('  Werkzeug.');
  Assert.AreEqual('TBasis Rechne', Names(ItemsAt(Text, 'Werkzeug.')));
end;
procedure TLspCompletionTests.UsesClauseListsUnits;
var
  Text: string;
  Items: TCompletionItems;
begin
  Text := StringReplace(UnitHaupt, 'uses Werkzeug;', 'uses Werk', []);
  Items := ItemsAt(Text, 'uses Werk');
  Assert.AreEqual('Werkzeug', Names(Items));
  Assert.AreEqual(9, Items.Items[0].Kind);
end;
/// <summary>Namen der Units in der Reihenfolge des Schnappschusses.</summary>
function UnitOrder(const AIndex: ISymbolIndex): string;
var
  mUnit: TUnitIndex;
begin
  Result := '';
  for mUnit in AIndex.Units do
  begin
    Result := Result + mUnit.UnitName + ' ';
  end;
  Result := Result.Trim;
end;

/// <summary>AOrder (Namen durch Leerzeichen getrennt) nach Namen sortiert.</summary>
function SortedOrder(const AOrder: string): string;
var
  mNames: TArray<string>;
begin
  mNames := AOrder.Split([' ']);
  TArray.Sort<string>(mNames);
  Result := string.Join(' ', mNames);
end;

procedure TLspCompletionTests.UsesClauseLeavesIndexOrderAlone;
const
  cNames: array[0..7] of string = ('Zeder', 'Ahorn', 'Ulme', 'Birke', 'Tanne', 'Eibe', 'Pappel', 'Linde');
var
  mName, mBefore: string;
  Text: string;
begin
  for mName in cNames do
  begin
    FIndex.AddUnit(TIndexExtractor.ExtractText('unit ' + mName + ';'#10'interface'#10'implementation'#10'end.',
      'C:\P\' + mName + '.pas', nil));
  end;
  mBefore := UnitOrder(FIndex);
  Assert.AreNotEqual(SortedOrder(mBefore), mBefore, 'Vorbedingung: Schnappschuss nicht nach Namen geordnet');
  Text := StringReplace(UnitHaupt, 'uses Werkzeug;', 'uses Werk', []);
  Assert.AreEqual('Werkzeug', Names(ItemsAt(Text, 'uses Werk')));
  Assert.AreEqual(mBefore, UnitOrder(FIndex), 'Reihenfolge im Schnappschuss des Index unverändert');
end;

procedure TLspCompletionTests.NothingInCommentsAndStrings;
begin
  Assert.AreEqual('', Names(ItemsAt(UnitHaupt, '{ Kommentar W')));
  Assert.AreEqual('', Names(ItemsAt(WithCode('  Name := ''We'';'), '''We')));
  Assert.AreEqual('', Names(ItemsAt(WithCode('  // We'), '// We')));
end;
procedure TLspCompletionTests.WritesCompletionList;
var
  Items: TCompletionItems;
  Json: TJSONObject;
begin
  SetLength(Items.Items, 1);
  Items.Items[0].Name := 'Wert';
  Items.Items[0].Detail := 'TFoo';
  Items.Items[0].Kind := 6;
  Items.Incomplete := False;
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual('{"isIncomplete":false,"items":[{"label":"Wert","kind":6,"detail":"TFoo","sortText":"00000"}]}',
      Json.ToJSON);
  finally
    Json.Free;
  end;
end;
/// <summary>Eintrag, der jedes Datenfeld belegt.</summary>
function FullDataItem: TCompletionItem;
begin
  Result := Default(TCompletionItem);
  Result.Name := 'Wert';
  Result.Kind := 6;
  Result.Detail := 'TFoo';
  Result.FilterText := 'We';
  Result.InsertText := 'Wert()';
  Result.Snippet := True;
  Result.AdditionalEdits := [TRuleEdit.Create(TTextRange.Create(TTextPosition.Create(2, 0),
    TTextPosition.Create(2, 1)), 'uses X;')];
  Result.SourceFile := 'C:\P\U.pas';
  Result.SourcePosition := TTextPosition.Create(3, 4);
  Result.Expected := 'Integer';
  Result.Fits := True;
  Result.Action := 'declare';
  Result.Container := 'TFoo';
  Result.Depth := 2;
  Result.IsHelper := True;
  Result.HasParameters := True;
  Result.Condition := 'WIN64';
  Result.Unavailable := True;
  Result.Scope := 5;
  Result.Ordinal := 1;
  Result.SetOf := 'TKind';
  Result.SetChecked := True;
  Result.SetRange := TTextRange.Create(TTextPosition.Create(5, 1), TTextPosition.Create(5, 9));
  Result.Pinned := True;
  Result.Count := 3;
  Result.Unknown := 'Wert';
  Result.Batch := True;
  Result.Hint := True;
  Result.Form := 'frmMain';
  Result.ByType := True;
  Result.Sender := 'TButton';
  Result.SenderOf := 'btnSave';
  Result.DataSet := 'qry';
  Result.DataSource := 'select';
  Result.Guard := 'newLine';
  Result.UnitName := 'U';
  Result.Hides := ['Feld TKunde.Wert'];
  Result.Overloads := [TTextPosition.Create(7, 2)];
end;
procedure TLspCompletionTests.ToJsonWritesAllDataFields;
var
  Items: TCompletionItems;
  Json: TJSONObject;
begin
  Items := Default(TCompletionItems);
  SetLength(Items.Items, 1);
  Items.Items[0] := FullDataItem;
  Items.Incomplete := True;
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual(
      '{"isIncomplete":true,"items":[{"label":"Wert","kind":6,"detail":"TFoo","filterText":"We",' +
      '"insertText":"Wert()","insertTextFormat":2,"additionalTextEdits":[{"range":{"start":{"line":2,' +
      '"character":0},"end":{"line":2,"character":1}},"newText":"uses X;"}],"sortText":"00000",' +
      '"data":{"file":"C:\\P\\U.pas","line":3,"character":4,"expected":"Integer","fits":true,' +
      '"action":"declare","container":"TFoo","depth":2,"helper":true,"parameters":true,"condition":"WIN64",' +
      '"unavailable":true,"scope":5,"ordinal":1,"setOf":"TKind","checked":true,"setRange":{"start":' +
      '{"line":5,"character":1},"end":{"line":5,"character":9}},"pinned":true,"count":3,"unknown":"Wert",' +
      '"batch":true,"hint":true,"form":"frmMain","byType":true,"sender":"TButton","senderOf":"btnSave",' +
      '"dataSet":"qry","dataSource":"select","guard":"newLine","unit":"U","hides":["Feld TKunde.Wert"],' +
      '"overloads":[{"line":7,"character":2}]}}]}',
      Json.ToJSON);
  finally
    Json.Free;
  end;
  // textEdit hat Vorrang vor insertText.
  Items.Items[0] := Default(TCompletionItem);
  Items.Items[0].Name := 'for';
  Items.Items[0].Kind := 15;
  Items.Items[0].InsertText := 'nie';
  Items.Items[0].HasTextEdit := True;
  Items.Items[0].TextEdit := TRuleEdit.Create(TTextRange.Create(TTextPosition.Create(1, 2),
    TTextPosition.Create(1, 6)), 'for X');
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual('{"isIncomplete":true,"items":[{"label":"for","kind":15,"textEdit":{"range":{"start":' +
      '{"line":1,"character":2},"end":{"line":1,"character":6}},"newText":"for X"},"sortText":"00000"}]}',
      Json.ToJSON);
  finally
    Json.Free;
  end;
end;
procedure TLspCompletionTests.ToJsonOmitsDataBelowGate;
var
  Items: TCompletionItems;
  Json: TJSONObject;
begin
  Items := Default(TCompletionItems);
  SetLength(Items.Items, 1);
  Items.Items[0] := Default(TCompletionItem);
  Items.Items[0].Name := 'Wert';
  Items.Items[0].Kind := 5;
  Items.Items[0].Container := 'TFoo';
  Items.Items[0].Depth := 1;
  Items.Items[0].IsHelper := True;
  Items.Items[0].HasParameters := True;
  Items.Items[0].UnitName := 'U';
  Items.Items[0].Count := 2;
  Items.Items[0].Unknown := 'X';
  Items.Items[0].Batch := True;
  Items.Items[0].ByType := True;
  Items.Items[0].Unavailable := True;
  Items.Items[0].SetOf := 'TKind';
  Items.Items[0].Hides := ['Feld TKunde.Wert'];
  Items.Items[0].Overloads := [TTextPosition.Create(7, 2)];
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual('{"isIncomplete":false,"items":[{"label":"Wert","kind":5,"sortText":"00000"}]}', Json.ToJSON);
  finally
    Json.Free;
  end;
end;
procedure TLspCompletionTests.FuzzyFindsSubsequencesAndAbbreviations;
begin
  // "ehl" ist Teilwort von Zaehler, "TB" Kürzel von TBasis. Verstreute Teilfolgen wie "zlr" filtert
  // das Plugin beim Weitertippen weg; der Server liefert sie deshalb auch nicht.
  Assert.AreEqual('Zaehler', Names(ItemsAt(WithCode('  ehl'), '  ehl', TCompletionMatching.Fuzzy)));
  Assert.AreEqual('', Names(ItemsAt(WithCode('  zlr'), '  zlr', TCompletionMatching.Fuzzy)));
  Assert.AreEqual('TBasis', Names(ItemsAt(WithCode('  TBa'), '  TBa', TCompletionMatching.Fuzzy)));
  Assert.AreEqual('', Names(ItemsAt(WithCode('  xyz'), '  xyz', TCompletionMatching.Fuzzy)));
end;
procedure TLspCompletionTests.FuzzySortsByScoreThenScope;
var
  Items: TCompletionItems;
begin
  // Präfix-Treffer vor Teilfolgen; "me" passt als Präfix auf Melde, als Teilwort nicht weiter.
  Items := ItemsAt(WithCode('  me'), '  me', TCompletionMatching.Fuzzy);
  Assert.AreEqual('Melde', Items.Items[0].Name, Names(Items));
  // Ohne Eingabe bleibt die Reihenfolge der Gültigkeitsbereiche.
  Assert.AreEqual('Wert Anzahl Self Name Bar Zaehler Melde TFoo Haupt TBasis Rechne Werkzeug',
    Names(ItemsAt(WithCode('  '), #10'begin'#10'  ', TCompletionMatching.Fuzzy)));
end;
procedure TLspCompletionTests.FuzzySetsFilterTextAndIsIncomplete;
var
  Items: TCompletionItems;
  Json: TJSONObject;
begin
  // Vollständig (#616): Der Editor filtert beim Weitertippen selbst, statt bei jedem Zeichen neu zu fragen.
  Items := ItemsAt(WithCode('  ehl'), '  ehl', TCompletionMatching.Fuzzy);
  Assert.IsFalse(Items.Incomplete);
  Assert.AreEqual('ehl', Items.Items[0].FilterText);
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual('ehl', Json.GetValue<string>('items[0].filterText'));
    Assert.IsTrue(Json.GetValue('isIncomplete') is TJSONFalse);
  finally
    Json.Free;
  end;
  // Präfix-Treffer brauchen keinen filterText.
  Items := ItemsAt(WithCode('  We'), '  We', TCompletionMatching.Fuzzy);
  Assert.AreEqual('Wert', Items.Items[0].Name);
  Assert.AreEqual('', Items.Items[0].FilterText);
end;
procedure TLspCompletionTests.IncompleteOnlyWhenMoreCanCome;
begin
  // Unter MinImportPrefix fehlen die Importe noch: neu fragen, sobald genug getippt ist (#616).
  Assert.IsTrue(ItemsAt(WithCode('  W'), '  W', TCompletionMatching.Fuzzy).Incomplete, 'ein Zeichen');
  Assert.IsTrue(ItemsAt(WithCode('  '), #10'begin'#10'  ', TCompletionMatching.Fuzzy).Incomplete, 'ohne Eingabe');
  Assert.IsFalse(ItemsAt(WithCode('  We'), '  We', TCompletionMatching.Fuzzy).Incomplete, 'zwei Zeichen');
  // Nach dem Punkt gibt es keine Importe: vollständig, auch ohne Eingabe.
  Assert.IsFalse(ItemsAt(WithCode('  Wert.'), 'Wert.', TCompletionMatching.Fuzzy).Incomplete, 'Mitglieder');
end;
procedure TLspCompletionTests.ImportLimitMarksIncomplete;
var
  Lib: TUnitIndex;
  Index: Integer;
  Items: TCompletionItems;
begin
  // Mehr passende Importe als MaxImportItems: Beim Weitertippen können andere drankommen (#616).
  for Index := 1 to TLspCompletion.cMaxImportItems + 5 do
  begin
    Lib := TIndexExtractor.ExtractText(Format('unit Lib%d;'#10'interface'#10'type TTestLib%d = class end;'#10 +
      'implementation'#10'end.', [Index, Index]), Format('C:\Lib\Lib%d.pas', [Index]), nil);
    Lib.Library_ := True;
    FIndex.AddUnit(Lib);
  end;
  Items := ItemsAt(WithCode('  TTest'), '  TTest', TCompletionMatching.Fuzzy);
  Assert.AreEqual(Integer(TLspCompletion.cMaxImportItems), Integer(Length(Items.Items)));
  Assert.IsTrue(Items.Incomplete);
end;

/// <summary>Bibliotheks-Units für S1: ACount mit je einem Typ "LastStand&lt;n&gt;" (trifft "TSt" nur als Teilwort, weder am Namens- noch an Wortanfängen)
/// unter den Namen A…, danach 5 mit "TStrX&lt;n&gt;" unter Z… (im Namensindex dahinter).</summary>
procedure AddS1Units(const AIndex: ISymbolIndex; ACount: Integer);
var
  mUnit: TUnitIndex;
  mIndex: Integer;
begin
  for mIndex := 1 to ACount do
  begin
    mUnit := TIndexExtractor.ExtractText(Format('unit AWeak%d;'#10'interface'#10'type LastStand%d = class end;'#10 +
      'implementation'#10'end.', [mIndex, mIndex]), Format('C:\Lib\AWeak%d.pas', [mIndex]), nil);
    mUnit.Library_ := True;
    AIndex.AddUnit(mUnit);
  end;
  for mIndex := 1 to 5 do
  begin
    mUnit := TIndexExtractor.ExtractText(Format('unit ZStrong%d;'#10'interface'#10'type TStrX%d = class end;'#10 +
      'implementation'#10'end.', [mIndex, mIndex]), Format('C:\Lib\ZStrong%d.pas', [mIndex]), nil);
    mUnit.Library_ := True;
    AIndex.AddUnit(mUnit);
  end;
end;

/// <summary>Anzahl der Einträge, deren Name mit APrefix beginnt.</summary>
function CountStarting(const AItems: TCompletionItems; const APrefix: string): Integer;
var
  mItem: TCompletionItem;
begin
  Result := 0;
  for mItem in AItems.Items do
  begin
    if mItem.Name.StartsWith(APrefix, True) then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TLspCompletionTests.ImportLimitKeepsNameStarts;
var
  Items: TCompletionItems;
begin
  AddS1Units(FIndex, TLspCompletion.cMaxImportItems + 50);
  Items := ItemsAt(WithCode('  TSt'), '  TSt', TCompletionMatching.Fuzzy);
  Assert.AreEqual(5, CountStarting(Items, 'TStrX'), Names(Items).Substring(0, 200));
  Assert.AreEqual(Integer(TLspCompletion.cMaxImportItems) - 5, CountStarting(Items, 'LastStand'),
    'schwächere Treffer füllen auf');
  Assert.IsTrue(Items.Incomplete, 'gekappt');
  // Ohne Kappung bleiben die schwächeren alle da, hinter denen mit Namensanfang.
  Release;
  Prepare;
  AddS1Units(FIndex, 10);
  Items := ItemsAt(WithCode('  TSt'), '  TSt', TCompletionMatching.Fuzzy);
  Assert.AreEqual(5, CountStarting(Items, 'TStrX'), 'ohne Kappung: Namensanfang');
  Assert.AreEqual(10, CountStarting(Items, 'LastStand'), 'ohne Kappung: Teilfolge');
  Assert.IsTrue(Names(Items).IndexOf('TStrX') < Names(Items).IndexOf('LastStand'), Names(Items));
end;

procedure TLspCompletionTests.ImportsWhileIndexLoadsOnlyStrongMatches;
var
  Text: string;
  Tree: TSyntaxTree;
  Request: TCompletionRequest;
  Postfix: TPostfixOptions;
  Items: TCompletionItems;
begin
  AddS1Units(FIndex, TLspCompletion.cMaxImportItems + 50);
  Text := WithCode('  TSt');
  Tree := TPascalParser.Parse(Text);
  try
    Request := TCompletionRequest.Create('', HauptFile, PositionOf(Text, '  TSt'));
    try
      Request.Tree := Tree;
      Request.Resolver := FResolver;
      Request.Index := FIndex;
      Request.Matching := TCompletionMatching.Fuzzy;
      Request.IndexLoading := True;
      Postfix := TPostfixOptions.Default;
      Postfix.Enabled := False;
      Items := TCompletionLists.Collect(Request, Postfix, nil);
    finally
      Request.Free;
    end;
  finally
    Tree.Free;
  end;
  Assert.AreEqual(5, CountStarting(Items, 'TStrX'), Names(Items));
  Assert.AreEqual(0, CountStarting(Items, 'LastStand'), 'keine schwächeren Treffer, solange der Index lädt');
  Assert.IsFalse(Items.Incomplete, 'nicht gekappt');
end;
procedure TLspCompletionTests.NameFilterSkipsIndexSymbols;
var
  Tree: TSyntaxTree;
  Text, Found: string;
  Symbol: TResolvedSymbol;
begin
  // Der Filter gilt für Symbole aus dem Index (eigene Unit, uses, Mitglieder), nicht für lokale Namen (#616).
  Text := WithCode('  ');
  Tree := TPascalParser.Parse(Text);
  try
    FResolver.Candidates.NameFilter :=
      function(const AName: string): Boolean
      begin
        Result := AName.StartsWith('R', True) or AName.StartsWith('M', True);
      end;
    try
      Found := '';
      for Symbol in FResolver.Candidates.ScopeCandidates(Tree, HauptFile,
        TCompletionContexts.Analyze(Tree, PositionOf(Text, #10'begin'#10'  ')).Offset) do
      begin
        Found := Found + Symbol.Name + ' ';
      end;
    finally
      FResolver.Candidates.NameFilter := nil;
    end;
    Assert.AreEqual('Wert Anzahl Self Melde Rechne', Found.Trim);
  finally
    Tree.Free;
  end;
end;
procedure TLspCompletionTests.StagedDeliversOwnScopeThenUsedUnits;
var
  Text: string;
  Tree: TSyntaxTree;
  Stages: TList<string>;
  Items: TCompletionItems;
  Postfix: TPostfixOptions;
  Partial: TCompletionPartialProc;
begin
  Text := WithCode('  ');
  Tree := TPascalParser.Parse(Text);
  Stages := TList<string>.Create;
  try
    Postfix := TPostfixOptions.Default;
    Postfix.Enabled := False;
    Partial :=
      procedure(const AItems: TArray<TCompletionItem>)
      var
        Part: TCompletionItems;
      begin
        Part.Items := AItems;
        Stages.Add(Names(Part));
      end;
    Items := CollectAt(LookupOf(FResolver, FIndex, Tree, Text, nil), PositionOf(Text, #10'begin'#10'  '), Postfix,
      Partial);
    // Erst lokal, Self und eigene Unit, dann die Units aus uses; die Antwort bringt den (leeren) Rest.
    Assert.AreEqual(2, Integer(Stages.Count));
    Assert.AreEqual('Wert Anzahl Self Name Bar Zaehler Melde TFoo Haupt', Stages[0]);
    Assert.AreEqual('TBasis Rechne Werkzeug', Stages[1]);
    Assert.AreEqual('', Names(Items));
    Assert.IsTrue(Items.Incomplete, 'ohne Eingabe fehlen noch die Importe');
  finally
    Stages.Free;
    Tree.Free;
  end;
end;
procedure TLspCompletionTests.StagedKeepsImportsAfterUsedNames;
var
  Text: string;
  Tree: TSyntaxTree;
  Sent: string;
  Items: TCompletionItems;
  Postfix: TPostfixOptions;
  Partial: TCompletionPartialProc;
begin
  // Gleichnamiges aus nicht eingebundenen Units kommt nicht doppelt als Import, auch wenn der eingebundene Name
  // schon in einem Teilergebnis stand; es steht einmal als Variante direkt hinter dem eingebundenen (#475).
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Rechne;'#10 +
    'procedure Rechenweg;'#10'implementation'#10'procedure Rechne; begin end;'#10 +
    'procedure Rechenweg; begin end;'#10'end.', 'C:\P\Extra.pas', nil));
  Text := WithCode('  Rech');
  Tree := TPascalParser.Parse(Text);
  try
    Postfix := TPostfixOptions.Default;
    Postfix.Enabled := False;
    Sent := '';
    Partial :=
      procedure(const AItems: TArray<TCompletionItem>)
      var
        Part: TCompletionItems;
      begin
        Part.Items := AItems;
        Sent := Sent + Names(Part) + '|';
      end;
    Items := CollectAt(LookupOf(FResolver, FIndex, Tree, Text, nil), PositionOf(Text, '  Rech'), Postfix, Partial);
    Assert.AreEqual('Rechne Rechne|', Sent);
    Assert.AreEqual('Rechenweg', Names(Items));
    Assert.AreEqual('Extra (uses ergänzen)', Items.Items[0].Detail);
  finally
    Tree.Free;
  end;
end;
procedure TLspCompletionTests.PartialJsonContinuesSortText;
var
  Items: TArray<TCompletionItem>;
  Json: TJSONArray;
begin
  SetLength(Items, 1);
  Items[0].Name := 'Wert';
  Items[0].Kind := 6;
  Json := TLspCompletion.ToJson(Items, 12);
  try
    Assert.AreEqual('[{"label":"Wert","kind":6,"sortText":"00012"}]', Json.ToJSON);
  finally
    Json.Free;
  end;
end;
procedure TLspCompletionTests.PrefixModeKeepsStrictSelection;
var
  Items: TCompletionItems;
begin
  Items := ItemsAt(WithCode('  zlr'), '  zlr', TCompletionMatching.Prefix);
  Assert.AreEqual('', Names(Items));
  Assert.IsFalse(Items.Incomplete);
end;
procedure TLspCompletionTests.OffersSymbolsOfUnusedUnitsWithUsesEdit;
var
  Bibliothek: TUnitIndex;
  Items: TCompletionItems;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'procedure Berechne; begin end;'#10'end.', 'C:\P\Extra.pas', nil));
  Bibliothek := TIndexExtractor.ExtractText('unit Bib.Mathe;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'procedure Berechne; begin end;'#10'end.', 'C:\Bib\Bib.Mathe.pas', nil);
  Bibliothek.Library_ := True;
  FIndex.AddUnit(Bibliothek);
  Items := ItemsAt(WithCode('  Ber'), '  Ber', TCompletionMatching.Fuzzy);
  // Projekt-Unit vor Bibliothek; eingetragen wird im implementation-Teil, der noch kein uses hat.
  Assert.AreEqual('Berechne Berechne', Names(Items));
  Assert.AreEqual('Extra (uses ergänzen)', Items.Items[0].Detail);
  Assert.AreEqual('Bib.Mathe (uses ergänzen)', Items.Items[1].Detail);
  Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
  Assert.AreEqual(#13#10#13#10'uses'#13#10'  Extra;', Items.Items[0].AdditionalEdits[0].NewText);
  Assert.AreEqual(8, Items.Items[0].AdditionalEdits[0].Range.StartPos.Line);
end;
/// <summary>Vervollständigung an AMarker mit den Typen ATypes aus der IDE.</summary>
function IdeItemsAt(const ALookup: TEnumLookup; const AText, AMarker: string;
  const ATypes: TArray<TIdeTypeEntry>): TCompletionItems;
var
  mRequest: TCompletionRequest;
  mPostfix: TPostfixOptions;
begin
  mPostfix := TPostfixOptions.Default;
  mPostfix.Enabled := False;
  mRequest := RequestOf(ALookup, PositionOf(AText, AMarker));
  try
    mRequest.IdeTypes := ATypes;
    Result := TCompletionLists.Collect(mRequest, mPostfix, nil);
  finally
    mRequest.Free;
  end;
end;

/// <summary>Eintrag namens AName in AItems oder ein leerer.</summary>
function ItemNamed(const AItems: TCompletionItems; const AName: string): TCompletionItem;
var
  mItem: TCompletionItem;
begin
  Result := Default(TCompletionItem);
  for mItem in AItems.Items do
  begin
    if mItem.Name = AName then
    begin
      Exit(mItem);
    end;
  end;
end;

procedure TLspCompletionTests.OffersIdeTypesWithUsesEdit;
var
  mTypes: TArray<TIdeTypeEntry>;
  mText: string;
  mTree: TSyntaxTree;
  mItems: TCompletionItems;
  mGrid: TCompletionItem;
  mColumn: TCompletionItem;
begin
  SetLength(mTypes, 2);
  mTypes[0].Name := 'TVendorGrid';
  mTypes[0].UnitName := 'Vendor.Grid';
  mTypes[1].Name := 'TVendorColumn';
  mTypes[1].UnitName := 'Werkzeug';
  mText := WithCode('  TVen');
  mTree := TPascalParser.Parse(mText);
  try
    mItems := IdeItemsAt(LookupOf(FResolver, FIndex, mTree, mText, nil), mText, '  TVen', mTypes);
    mGrid := ItemNamed(mItems, 'TVendorGrid');
    mColumn := ItemNamed(mItems, 'TVendorColumn');
    Assert.AreEqual('Vendor.Grid (uses ergänzen)', mGrid.Detail);
    Assert.AreEqual(1, Integer(Length(mGrid.AdditionalEdits)));
    Assert.AreEqual('Werkzeug', mColumn.Detail);
    Assert.AreEqual(0, Integer(Length(mColumn.AdditionalEdits)));
  finally
    mTree.Free;
  end;
  mText := WithCode('  T');
  mTree := TPascalParser.Parse(mText);
  try
    mItems := IdeItemsAt(LookupOf(FResolver, FIndex, mTree, mText, nil), mText, '  T', mTypes);
    Assert.AreEqual('', ItemNamed(mItems, 'TVendorGrid').Name);
  finally
    mTree.Free;
  end;
  mTypes := nil;
end;

procedure TLspCompletionTests.ImportsNeedTwoCharactersAndSkipUsedUnits;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'end.', 'C:\P\Extra.pas', nil));
  Assert.AreEqual('Bar', Names(ItemsAt(WithCode('  B'), '  B', TCompletionMatching.Prefix)).Split([' '])[0]);
  Assert.IsFalse(Names(ItemsAt(WithCode('  B'), '  B', TCompletionMatching.Prefix)).Contains('Berechne'));
  // Rechne kommt aus dem eingebundenen Werkzeug und erscheint nur einmal, ohne uses-Eintrag.
  Assert.AreEqual('Rechne', Names(ItemsAt(WithCode('  Rech'), '  Rech', TCompletionMatching.Prefix)));
  Assert.AreEqual(0, Integer(Length(ItemsAt(WithCode('  Rech'), '  Rech', TCompletionMatching.Prefix).Items[0].AdditionalEdits)));
end;
procedure TLspCompletionTests.ProjectImportsComeBeforeLibraryLimit;
var
  Lib: TUnitIndex;
  Index: Integer;
  Items: TCompletionItems;
  Found: Boolean;
  Item: TCompletionItem;
begin
  // Mehr passende Bibliotheks-Symbole als die Höchstzahl: die eigene Unit fehlte sonst (#492).
  for Index := 1 to 250 do
  begin
    Lib := TIndexExtractor.ExtractText(Format('unit Lib%d;'#10'interface'#10'type TTestLib%d = class end;'#10 +
      'implementation'#10'end.', [Index, Index]), Format('C:\Lib\Lib%d.pas', [Index]), nil);
    Lib.Library_ := True;
    FIndex.AddUnit(Lib);
  end;
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Eigene;'#10'interface'#10'type TTestHier = class end;'#10 +
    'implementation'#10'end.', 'C:\P\Eigene.pas', nil));
  Items := ItemsAt(WithCode('  TTest'), '  TTest', TCompletionMatching.Prefix);
  Found := False;
  for Item in Items.Items do
  begin
    if Item.Name = 'TTestHier' then
    begin
      Found := True;
    end;
  end;
  Assert.IsTrue(Found, 'Klasse aus dem Projekt trotz vieler Bibliotheks-Treffer');
end;
procedure TLspCompletionTests.ImportsKnowParameters;
var
  Items: TCompletionItems;
begin
  // Import mit uses-Ergänzung: Parameter aus dem Index, damit das Plugin Klammern setzt.
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Zeige(const S: string);'#10 +
    'implementation'#10'end.', 'C:\P\Extra.pas', nil));
  Items := ItemsAt(WithCode('  Zeig'), '  Zeig', TCompletionMatching.Prefix);
  Assert.AreEqual('Zeige', Items.Items[0].Name);
  Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
  Assert.IsTrue(Items.Items[0].HasParameters);
  Assert.AreEqual('C:\P\Extra.pas', Items.Items[0].SourceFile);
end;
procedure TLspCompletionTests.ImportsAppearOncePerUnit;
var
  Bibliothek: TUnitIndex;
  Items: TCompletionItems;
begin
  // Der Katalog führt jede Überladung einzeln, und dieselbe Unit steht in zwei Dateien: vorher dreimal Extra.Zeige.
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Zeige; overload;'#10 +
    'procedure Zeige(const S: string); overload;'#10'implementation'#10'end.', 'C:\P1\Extra.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Zeige;'#10 +
    'implementation'#10'end.', 'C:\P2\Extra.pas', nil));
  Bibliothek := TIndexExtractor.ExtractText('unit Bib.Mathe;'#10'interface'#10'procedure Zeige;'#10 +
    'implementation'#10'end.', 'C:\Bib\Bib.Mathe.pas', nil);
  Bibliothek.Library_ := True;
  FIndex.AddUnit(Bibliothek);
  Items := ItemsAt(WithCode('  Zeig'), '  Zeig', TCompletionMatching.Prefix);
  Assert.AreEqual('Zeige Zeige', Names(Items));
  Assert.AreEqual('Extra (uses ergänzen)', Items.Items[0].Detail);
  Assert.AreEqual('Bib.Mathe (uses ergänzen)', Items.Items[1].Detail);
  // Eine der Überladungen hat Parameter: Klammern beim Übernehmen (#430).
  Assert.IsTrue(Items.Items[0].HasParameters, 'Parameter der Überladung');
  Assert.IsFalse(Items.Items[1].HasParameters, 'Bib.Mathe ohne Parameter');
end;
procedure TLspCompletionTests.ItemsCarryTheirScope;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
  Scopes: string;
begin
  // #488: lokal 1, Parameter 2, Mitglied von Self 3, eigene Unit 4, andere Unit 5.
  Items := ItemsAt(WithCode('  Ziel := '), 'Ziel := ', TCompletionMatching.Prefix);
  Scopes := '';
  for Item in Items.Items do
  begin
    if (Item.Name = 'Wert') or (Item.Name = 'Anzahl') or (Item.Name = 'Name') or (Item.Name = 'TFoo') or
      (Item.Name = 'Rechne') then
    begin
      Scopes := Scopes + Item.Name + '=' + IntToStr(Item.Scope) + ';';
    end;
  end;
  Assert.Contains(Scopes, 'Wert=1;');
  Assert.Contains(Scopes, 'Anzahl=2;');
  Assert.Contains(Scopes, 'Name=3;');
  Assert.Contains(Scopes, 'TFoo=4;');
  Assert.Contains(Scopes, 'Rechne=5;');
end;
function FindItem(const AItems: TCompletionItems; const AName: string; out AItem: TCompletionItem): Integer;
var
  Index: Integer;
begin
  Result := 0;
  for Index := 0 to High(AItems.Items) do
  begin
    if SameText(AItems.Items[Index].Name, AName) then
    begin
      if Result = 0 then
      begin
        AItem := AItems.Items[Index];
      end;
      Inc(Result);
    end;
  end;
end;
function IndexOfItem(const AItems: TCompletionItems; const AName: string): Integer;
begin
  for Result := 0 to High(AItems.Items) do
  begin
    if SameText(AItems.Items[Result].Name, AName) then
    begin
      Exit;
    end;
  end;
  Result := -1;
end;
procedure TLspCompletionTests.NearestScopeComesFirstWithoutPrefix;
const
  Text =
    'unit Kasse;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TKasse = class'#10 +
    '    FDiscount: Integer;'#10 +
    '    function Calc(ACustomer: Integer): Integer;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'function TKasse.Calc(ACustomer: Integer): Integer;'#10 +
    'var'#10 +
    '  Total: Integer;'#10 +
    'begin'#10 +
    '  Total := '#10 +
    'end;'#10 +
    'end.';
var
  Items: TCompletionItems;
  TotalAt, CustomerAt, DiscountAt: Integer;
begin
  // #488, Abnahme: ohne Präfix lokal vor Parameter vor Feld.
  Items := ItemsAt(Text, 'Total := ');
  TotalAt := IndexOfItem(Items, 'Total');
  CustomerAt := IndexOfItem(Items, 'ACustomer');
  DiscountAt := IndexOfItem(Items, 'FDiscount');
  Assert.IsTrue(TotalAt >= 0, Names(Items));
  Assert.IsTrue(TotalAt < CustomerAt, Names(Items));
  Assert.IsTrue(CustomerAt < DiscountAt, Names(Items));
end;
procedure TLspCompletionTests.InlineVarBelowCaretIsNotOffered;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
  Text: string;
begin
  // #488: Inline-Variablen oberhalb des Carets ja, unterhalb nicht.
  Text := WithCode('  var Oben := 1;'#10'  Ziel := '#10'  var Unten := 2;');
  Items := ItemsAt(Text, 'Ziel := ');
  Assert.AreEqual(1, FindItem(Items, 'Oben', Item), Names(Items));
  Assert.AreEqual(1, Item.Scope);
  Assert.AreEqual(0, FindItem(Items, 'Unten', Item), Names(Items));
end;
procedure TLspCompletionTests.HiddenNamesAppearOnceWithHint;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
  Text: string;
  Json: TJSONObject;
begin
  // #488, Abnahme: Ein lokaler Name verdeckt das Feld Name und die Routine Rechne aus Werkzeug; beide
  // erscheinen einmal als „lokal“, das Detailpanel nennt die verdeckte Deklaration.
  Text := StringReplace(WithCode('  Ziel := '), '  Wert: TFoo;', '  Wert: TFoo;'#10'  Name: string;'#10 +
    '  Rechne: Integer;', []);
  Items := ItemsAt(Text, 'Ziel := ');
  Assert.AreEqual(1, FindItem(Items, 'Name', Item), Names(Items));
  Assert.AreEqual(1, Item.Scope);
  Assert.AreEqual<NativeInt>(1, Length(Item.Hides));
  Assert.AreEqual('Feld TFoo.Name', Item.Hides[0]);
  Assert.AreEqual(1, FindItem(Items, 'Rechne', Item), Names(Items));
  Assert.AreEqual(1, Item.Scope);
  Assert.AreEqual<NativeInt>(1, Length(Item.Hides));
  Assert.AreEqual('Werkzeug.Rechne', Item.Hides[0]);
  // Nicht verdeckt: keine Angabe; aus einer anderen Unit: deren Name für das Tag.
  Assert.AreEqual(1, FindItem(Items, 'TBasis', Item), Names(Items));
  Assert.AreEqual<NativeInt>(0, Length(Item.Hides));
  Assert.AreEqual(5, Item.Scope);
  Assert.AreEqual('Werkzeug', Item.UnitName);
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.Contains(Json.ToJSON, '"hides":["Feld TFoo.Name"]');
    Assert.Contains(Json.ToJSON, '"unit":"Werkzeug"');
  finally
    Json.Free;
  end;
end;
procedure TLspCompletionTests.PlainItemsHaveNoTextEdit;
var
  Items: TCompletionItems;
  Index: Integer;
begin
  // Regression: Add verwendete Scored wieder, ohne es zu leeren; HasTextEdit blieb mit
  // leerem Bereich stehen und das Plugin löschte alles vom Dateianfang bis zum Wort.
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Extra;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'end.', 'C:\P\Extra.pas', nil));
  Items := ItemsAt(WithCode('  B'), '  B', TCompletionMatching.Fuzzy);
  Assert.IsTrue(Length(Items.Items) > 1);
  for Index := 0 to High(Items.Items) do
  begin
    Assert.IsFalse(Items.Items[Index].HasTextEdit, Items.Items[Index].Name);
  end;
end;
procedure TLspCompletionTests.MembersCarryContainerDepthAndOverloads;
const
  UnitUeber =
    'unit Ueber;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TGrund = class'#10 +
    '    procedure Schreibe; overload;'#10 +
    '    procedure Schreibe(const Text: string); overload;'#10 +
    '    procedure Schreibe(Wert: Integer); overload;'#10 +
    '  end;'#10 +
    '  TAbleitung = class(TGrund)'#10 +
    '    procedure Eigen;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure TGrund.Schreibe; begin end;'#10 +
    'procedure TGrund.Schreibe(const Text: string); begin end;'#10 +
    'procedure TGrund.Schreibe(Wert: Integer); begin end;'#10 +
    'procedure TAbleitung.Eigen; begin end;'#10 +
    'end.';
  Text =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses Ueber;'#10 +
    'implementation'#10 +
    'procedure Test;'#10 +
    'var'#10 +
    '  A: TAbleitung;'#10 +
    'begin'#10 +
    '  A.'#10 +
    'end;'#10 +
    'end.';
var
  Items: TCompletionItems;
  Json: TJSONObject;
  Data: TJSONObject;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitUeber, 'C:\P\Ueber.pas', nil));
  Items := ItemsAt(Text, '  A.');
  Assert.AreEqual('Eigen Schreibe', Names(Items));
  // Eigene Klasse: Tiefe 0; geerbt: Tiefe 1 mit deklarierender Klasse (#419).
  Assert.AreEqual('TAbleitung', Items.Items[0].Container);
  Assert.AreEqual(0, Items.Items[0].Depth);
  Assert.AreEqual('TGrund', Items.Items[1].Container);
  Assert.AreEqual(1, Items.Items[1].Depth);
  // Drei Überladungen: ein Eintrag mit zwei weiteren Positionen; Rümpfe zählen nicht (#425).
  Assert.AreEqual(2, Integer(Length(Items.Items[1].Overloads)));
  Assert.AreEqual(0, Integer(Length(Items.Items[0].Overloads)));
  // Klammern beim Übernehmen (#430): Eigen hat keine Parameter, Schreibe in zwei Überladungen.
  Assert.IsFalse(Items.Items[0].HasParameters);
  Assert.IsTrue(Items.Items[1].HasParameters);
  Json := TLspCompletion.ToJson(Items);
  try
    Data := ((Json.GetValue('items') as TJSONArray).Items[1] as TJSONObject).GetValue('data') as TJSONObject;
    Assert.AreEqual('TGrund', Data.GetValue<string>('container'));
    Assert.AreEqual(1, Data.GetValue<Integer>('depth'));
    Assert.IsTrue(Data.GetValue('parameters') is TJSONTrue);
    Assert.AreEqual(2, (Data.GetValue('overloads') as TJSONArray).Count);
    Assert.AreEqual(5, (Data.GetValue('overloads') as TJSONArray).Items[0].GetValue<Integer>('line'));
  finally
    Json.Free;
  end;
end;
procedure TLspCompletionTests.ScopeOffersUnitNames;
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Bib.Mathe;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'procedure Berechne; begin end;'#10'end.', 'C:\Bib\Bib.Mathe.pas', nil));
  Text := StringReplace(WithCode('  '), 'uses Werkzeug;', 'uses Werkzeug, Bib.Mathe;', []);
  Items := ItemsAt(Text, #10'begin'#10'  ');
  Assert.AreEqual(1, FindItem(Items, 'Haupt', Item), Names(Items));
  Assert.AreEqual(9, Item.Kind, 'eigene Unit');
  Assert.AreEqual(1, FindItem(Items, 'Werkzeug', Item), Names(Items));
  Assert.AreEqual(9, Item.Kind);
  Assert.AreEqual('', Item.Detail);
  Assert.AreEqual(1, FindItem(Items, 'Bib.Mathe', Item), Names(Items));
  Assert.AreEqual(9, Item.Kind, 'Punktname als ein Eintrag');
  Assert.AreEqual(0, FindItem(Items, 'Bib', Item), 'kein Teil des Punktnamens');
  // Die eigene Unit hinter ihren Bezeichnern, die aus uses hinter deren Bezeichnern, letzter uses-Eintrag zuerst.
  Assert.IsTrue(IndexOfItem(Items, 'TFoo') < IndexOfItem(Items, 'Haupt'), Names(Items));
  Assert.IsTrue(IndexOfItem(Items, 'Haupt') < IndexOfItem(Items, 'TBasis'), Names(Items));
  Assert.IsTrue(IndexOfItem(Items, 'Rechne') < IndexOfItem(Items, 'Bib.Mathe'), Names(Items));
  Assert.IsTrue(IndexOfItem(Items, 'Bib.Mathe') < IndexOfItem(Items, 'Werkzeug'), Names(Items));
  // Mit Eingabe wie jeder Name.
  Text := StringReplace(WithCode('  Bib'), 'uses Werkzeug;', 'uses Werkzeug, Bib.Mathe;', []);
  Assert.AreEqual('Bib.Mathe', Names(ItemsAt(Text, '  Bib')));
  // Nach dem Punkt die Mitglieder der Unit.
  Text := StringReplace(WithCode('  Bib.Mathe.'), 'uses Werkzeug;', 'uses Werkzeug, Bib.Mathe;', []);
  Assert.AreEqual('Berechne', Names(ItemsAt(Text, 'Bib.Mathe.')));
  // An einer Typposition bleibt es bei den Typen.
  Items := ItemsAt(WithCode('  if Wert is '), 'is ');
  Assert.AreEqual(0, FindItem(Items, 'Werkzeug', Item), Names(Items));
  Assert.AreEqual(0, FindItem(Items, 'Haupt', Item), Names(Items));
end;
procedure TLspCompletionTests.UnitNamesMatchLaterPartAndContinue;
const
  cUses = 'uses Werkzeug, Bib, Bib.Mathe, Bib.Text.Format;';
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Bib;'#10'interface'#10'procedure Starte;'#10 +
    'implementation'#10'procedure Starte; begin end;'#10'end.', 'C:\Bib\Bib.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Bib.Mathe;'#10'interface'#10'procedure Berechne;'#10 +
    'implementation'#10'procedure Berechne; begin end;'#10'end.', 'C:\Bib\Bib.Mathe.pas', nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Bib.Text.Format;'#10'interface'#10'procedure Forme;'#10 +
    'implementation'#10'procedure Forme; begin end;'#10'end.', 'C:\Bib\Bib.Text.Format.pas', nil));
  // Ab einem späteren Namensteil, auch beim Abgleich nach dem Anfang.
  Text := StringReplace(WithCode('  Mat'), 'uses Werkzeug;', cUses, []);
  Items := ItemsAt(Text, '  Mat');
  Assert.AreEqual(1, FindItem(Items, 'Bib.Mathe', Item), Names(Items));
  Assert.AreEqual(9, Item.Kind);
  Assert.AreEqual('Mathe', Item.UsesFilter);
  Text := StringReplace(WithCode('  Form'), 'uses Werkzeug;', cUses, []);
  Items := ItemsAt(Text, '  Form');
  Assert.AreEqual(1, FindItem(Items, 'Bib.Text.Format', Item), Names(Items));
  Assert.AreEqual('Format', Item.UsesFilter);
  // Vom Anfang an: kein eigener Filter.
  Text := StringReplace(WithCode('  Bib'), 'uses Werkzeug;', cUses, []);
  Items := ItemsAt(Text, '  Bib');
  Assert.AreEqual(1, FindItem(Items, 'Bib.Mathe', Item), Names(Items));
  Assert.AreEqual('', Item.UsesFilter);
  // Nach "Bib.": die Symbole der Unit, dahinter die Fortsetzungen (Marken mit zwei Leerzeichen: nicht in uses).
  Text := StringReplace(WithCode('  Bib.'), 'uses Werkzeug;', cUses, []);
  Items := ItemsAt(Text, '  Bib.');
  Assert.AreEqual(1, FindItem(Items, 'Starte', Item), Names(Items));
  Assert.AreEqual(1, FindItem(Items, 'Mathe', Item), Names(Items));
  Assert.AreEqual(9, Item.Kind);
  Assert.AreEqual(1, FindItem(Items, 'Text.Format', Item), Names(Items));
  Assert.IsTrue(IndexOfItem(Items, 'Starte') < IndexOfItem(Items, 'Mathe'), Names(Items));
  Text := StringReplace(WithCode('  Bib.Ma'), 'uses Werkzeug;', cUses, []);
  Assert.AreEqual('Mathe', Names(ItemsAt(Text, '  Bib.Ma')));
  // Die Fortsetzung führt weiter.
  Text := StringReplace(WithCode('  Bib.Mathe.'), 'uses Werkzeug;', cUses, []);
  Assert.AreEqual('Berechne', Names(ItemsAt(Text, '  Bib.Mathe.')));
  // Ein lokaler Bezeichner Bib verdeckt die Unit: keine Fortsetzung.
  Text := StringReplace(StringReplace(WithCode('  Bib.'), 'uses Werkzeug;', cUses, []), #10'begin'#10,
    #10'var'#10'  Bib: Integer;'#10'begin'#10, []);
  Assert.AreEqual(0, FindItem(ItemsAt(Text, '  Bib.'), 'Mathe', Item));
end;
procedure TLspCompletionTests.KeywordsWithoutPrefixOnRequest;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
begin
  Assert.IsFalse(CompletionKeywordsWithoutPrefix, 'Vorgabe aus');
  Items := ItemsAt(WithCode('  '), #10'begin'#10'  ');
  Assert.AreEqual(0, FindItem(Items, 'begin', Item), 'ohne Eingabe keine Schlüsselwörter');
  Assert.AreEqual(1, FindItem(ItemsAt(WithCode('  b'), '  b'), 'begin', Item), 'ab einem Zeichen');
  CompletionKeywordsWithoutPrefix := True;
  try
    Items := ItemsAt(WithCode('  '), #10'begin'#10'  ');
    Assert.AreEqual(1, FindItem(Items, 'begin', Item), Names(Items));
    Assert.AreEqual(14, Item.Kind);
    Assert.AreEqual(1, FindItem(Items, 'while', Item), 'Anweisung');
    Assert.AreEqual(0, FindItem(Items, 'private', Item), 'nur zur Stelle passende');
    Assert.AreEqual(0, FindItem(Items, 'unit', Item), 'nur zur Stelle passende');
    // Hinter den Namen.
    Assert.IsTrue(IndexOfItem(Items, 'Werkzeug') < IndexOfItem(Items, 'begin'), Names(Items));
    // Mitgliederliste ohne.
    Assert.AreEqual(0, FindItem(ItemsAt(WithCode('  Wert.'), 'Wert.'), 'begin', Item));
  finally
    CompletionKeywordsWithoutPrefix := False;
  end;
end;
initialization
  TDUnitX.RegisterTestFixture(TLspCompletionTests);

end.
