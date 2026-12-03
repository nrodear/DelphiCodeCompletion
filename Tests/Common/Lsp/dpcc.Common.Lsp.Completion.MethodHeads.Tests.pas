unit dpcc.Common.Lsp.Completion.MethodHeads.Tests;

// Tests für die Methodenliste im Kopf einer Methodenimplementierung ("procedure TFoo.|" im implementation-Teil):
// Erkennung der Stelle, Filter nach Schlüsselwort, Reihenfolge (nicht implementierte zuerst), Form der Einträge
// und der eingesetzte Text (ganzer Kopf bzw. nur der Name). In den Quelltexten steht "|" für den Cursor.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.CompletionRequest;

type
  [TestFixture]
  TCompletionMethodHeadsTests = class
  private
    FIndex: ISymbolIndex;
    /// <summary>TCompletionMethodHeads.Items an der Stelle von "|" in ASource.</summary>
    function HeadsAt(const ASource: string; out AItems: TCompletionItems): Boolean;
    /// <summary>Die allgemeine Liste (TCompletionLists.Collect) an der Stelle von "|" in ASource.</summary>
    function ListAt(const ASource: string): TCompletionItems;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Die allgemeine Liste liefert im Kopf nichts (Instanzmethoden gelten hinter einem Typnamen
    /// nicht): Darum der eigene Fall.</summary>
    [Test]
    procedure GeneralListIsEmptyInHead;
    /// <summary>Nach "procedure TFoo." nur die Prozeduren von TFoo, ohne Funktionen, Konstruktor,
    /// Klassenmethoden und die abstrakte.</summary>
    [Test]
    procedure OnlyProceduresOfTheType;
    /// <summary>Nicht implementierte zuerst in Deklarationsfolge (Ordinal ab 1), dann die implementierten
    /// (Ordinal 0, Implemented).</summary>
    [Test]
    procedure MissingBodiesComeFirst;
    /// <summary>Cursor mitten im Namen eines vorhandenen Rumpfs: Die Methode zählt als nicht implementiert; der
    /// Eintrag ersetzt ab dem Wortanfang.</summary>
    [Test]
    procedure BodyUnderCursorCountsAsMissing;
    [Test]
    procedure FunctionConstructorDestructorAreFiltered;
    [Test]
    procedure ClassMethodsNeedClass;
    [Test]
    procedure ClassOperatorsOfRecord;
    [Test]
    procedure NestedType;
    [Test]
    procedure TypeFromImplementationPart;
    [Test]
    procedure OverloadsGetOneItemEach;
    /// <summary>Generische und unbekannte Typen, Interfaces, Köpfe im interface-Teil und in einer Klasse: nicht
    /// dieser Fall.</summary>
    [Test]
    procedure OtherPlacesAreLeftAlone;
    /// <summary>Ein Kopf ohne Namen bzw. ohne ";" verzerrt die Zuordnung nicht: Rümpfe darunter bleiben
    /// implementiert.</summary>
    [Test]
    procedure UnfinishedHeadKeepsBodiesBelow;
    /// <summary>Beleg für das Risiko: Ohne das Ausblenden des angefangenen Kopfs gälte der Rumpf darunter als
    /// nicht implementiert.</summary>
    [Test]
    procedure UnfinishedHeadDistortsPlainMatching;
    /// <summary>Kopf ohne Namen, der hinter dem Cursor weitergeht ("procedure TFoo.|;" mit Rumpf).</summary>
    [Test]
    procedure HeadWithoutNameButWithRest;
    [Test]
    procedure ItemShape;
    /// <summary>Ganzer Kopf wie in der Deklaration, ohne Standardwerte und Direktiven, in einer Zeile.</summary>
    [Test]
    procedure WholeHeadWhenNothingFollows;
    /// <summary>Steht rechts vom Wort noch etwas, nur der Name; ebenso bei Typparametern der Methode.</summary>
    [Test]
    procedure NameOnlyWhenSomethingFollows;
    /// <summary>"Self." und "TFoo." in einer Anweisung: nicht dieser Fall, die allgemeine Liste wie bisher.
    /// </summary>
    [Test]
    procedure StatementsAreUnchanged;
    /// <summary>Große Unit (400 Methoden mit Rumpf und 20 kleine Klassen): Die Liste kommt ohne spürbare
    /// Verzögerung; die Zeiten stehen in der Ausgabe.</summary>
    [Test]
    procedure LargeUnitStaysFast;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.Diagnostics,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Editing.ClassCompletion,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Values,
  dpcc.Common.Lsp.Completion.Postfix,
  dpcc.Common.Lsp.Completion.MethodHeads,
  dpcc.Common.Lsp.Completion.TestSupport;

/// <summary>Unit Haupt mit TFoo; AImplementation steht im implementation-Teil.</summary>
function FooUnit(const AImplementation: string): string;
begin
  Result :=
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TFoo = class'#10 +
    '  public'#10 +
    '    constructor Create(AOwner: TObject);'#10 +
    '    destructor Destroy; override;'#10 +
    '    procedure Alpha;'#10 +
    '    procedure Beta(Sender: TObject);'#10 +
    '    procedure Gamma(const AText: string = ''x''; ACount: Integer = 0); virtual;'#10 +
    '    function Delta(A: Integer): string;'#10 +
    '    class procedure Melde;'#10 +
    '    class function Instanz: TFoo; static;'#10 +
    '    procedure Zeichnen; virtual; abstract;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    AImplementation +
    'end.';
end;

/// <summary>ASource ohne "|" und die Stelle, an der es stand.</summary>
procedure SplitCursor(const ASource: string; out AText: string; out APosition: TTextPosition);
var
  mMarker, mIndex, mLine, mLineStart: Integer;
begin
  mMarker := Pos('|', ASource);
  if mMarker = 0 then
  begin
    raise Exception.Create('Marker "|" fehlt');
  end;
  mLine := 0;
  mLineStart := 1;
  for mIndex := 1 to mMarker - 1 do
  begin
    if ASource[mIndex] = #10 then
    begin
      Inc(mLine);
      mLineStart := mIndex + 1;
    end;
  end;
  AText := Copy(ASource, 1, mMarker - 1) + Copy(ASource, mMarker + 1, MaxInt);
  APosition := TTextPosition.Create(mLine, mMarker - mLineStart);
end;

/// <summary>Namen der Einträge, durch Leerzeichen getrennt.</summary>
function NamesOf(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    Result := Trim(Result + ' ' + mItem.Name);
  end;
end;

/// <summary>Eingesetzte Texte der Einträge, durch " | " getrennt.</summary>
function TextsOf(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    if Result <> '' then
    begin
      Result := Result + ' | ';
    end;
    Result := Result + mItem.TextEdit.NewText;
  end;
end;

/// <summary>Je Eintrag Ordinal und "+" (implementiert) bzw. "-", z. B. "1- 2- 0+".</summary>
function StatesOf(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    Result := Result + IntToStr(mItem.Ordinal);
    if mItem.Implemented then
    begin
      Result := Result + '+ ';
    end
    else
    begin
      Result := Result + '- ';
    end;
  end;
  Result := Trim(Result);
end;

{ TCompletionMethodHeadsTests }

procedure TCompletionMethodHeadsTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
end;

procedure TCompletionMethodHeadsTests.TearDown;
begin
  FIndex := nil;
end;

function TCompletionMethodHeadsTests.HeadsAt(const ASource: string; out AItems: TCompletionItems): Boolean;
var
  mText: string;
  mPosition: TTextPosition;
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
begin
  SplitCursor(ASource, mText, mPosition);
  mTree := TPascalParser.Parse(mText);
  mResolver := TNameResolver.Create(FIndex);
  try
    mRequest := RequestOf(LookupOf(mResolver, FIndex, mTree, mText, nil), mPosition);
    try
      Result := TCompletionMethodHeads.Items(mRequest, AItems);
    finally
      mRequest.Free;
    end;
  finally
    mResolver.Free;
    mTree.Free;
  end;
end;

function TCompletionMethodHeadsTests.ListAt(const ASource: string): TCompletionItems;
var
  mText: string;
  mPosition: TTextPosition;
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mPostfix: TPostfixOptions;
begin
  SplitCursor(ASource, mText, mPosition);
  mTree := TPascalParser.Parse(mText);
  mResolver := TNameResolver.Create(FIndex);
  try
    mPostfix := TPostfixOptions.Default;
    mPostfix.Enabled := False;
    Result := CollectAt(LookupOf(mResolver, FIndex, mTree, mText, nil), mPosition, mPostfix, nil);
  finally
    mResolver.Free;
    mTree.Free;
  end;
end;

procedure TCompletionMethodHeadsTests.GeneralListIsEmptyInHead;
const
  cSource =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TNur = class'#10 +
    '    procedure Eins;'#10 +
    '    procedure Zwei(Sender: TObject);'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure TNur.|'#10 +
    'end.';
var
  mItems: TCompletionItems;
begin
  Assert.AreEqual('', NamesOf(ListAt(cSource)), 'allgemeine Liste');
  Assert.IsTrue(HeadsAt(cSource, mItems));
  Assert.AreEqual('Eins Zwei', NamesOf(mItems), 'der eigene Fall');
end;

procedure TCompletionMethodHeadsTests.OnlyProceduresOfTheType;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.|'#10), mItems));
  Assert.AreEqual('Alpha Beta Gamma', NamesOf(mItems));
  Assert.AreEqual('1- 2- 3-', StatesOf(mItems));
  Assert.IsFalse(mItems.Incomplete);
  // Mit getipptem Anfang dieselbe Liste: Gefiltert wird beim Anzeigen.
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.Be|'#10), mItems));
  Assert.AreEqual('Alpha Beta Gamma', NamesOf(mItems));
  // Die abstrakte Methode hat keinen Rumpf.
  Assert.IsFalse(Pos('Zeichnen', NamesOf(mItems)) > 0);
end;

procedure TCompletionMethodHeadsTests.MissingBodiesComeFirst;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit(
    'procedure TFoo.Alpha;'#10 +
    'begin'#10 +
    'end;'#10 +
    #10 +
    'procedure TFoo.|'#10), mItems));
  Assert.AreEqual('Beta Gamma Alpha', NamesOf(mItems));
  Assert.AreEqual('1- 2- 0+', StatesOf(mItems));
end;

procedure TCompletionMethodHeadsTests.BodyUnderCursorCountsAsMissing;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit(
    'procedure TFoo.Al|pha;'#10 +
    'begin'#10 +
    'end;'#10 +
    #10 +
    'procedure TFoo.Beta(Sender: TObject);'#10 +
    'begin'#10 +
    'end;'#10), mItems));
  Assert.AreEqual('Alpha Gamma Beta', NamesOf(mItems));
  Assert.AreEqual('1- 2- 0+', StatesOf(mItems));
  // Ab dem Wortanfang bis zum Cursor; dahinter steht noch etwas, also nur der Name.
  Assert.AreEqual(16, mItems.Items[0].TextEdit.Range.StartPos.Line);
  Assert.AreEqual(15, mItems.Items[0].TextEdit.Range.StartPos.Character);
  Assert.AreEqual(17, mItems.Items[0].TextEdit.Range.EndPos.Character);
  Assert.AreEqual('Alpha', mItems.Items[0].TextEdit.NewText);
end;

procedure TCompletionMethodHeadsTests.FunctionConstructorDestructorAreFiltered;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit('function TFoo.|'#10), mItems));
  Assert.AreEqual('Delta', NamesOf(mItems));
  Assert.AreEqual('Delta(A: Integer): string;', TextsOf(mItems));
  Assert.IsTrue(HeadsAt(FooUnit('constructor TFoo.|'#10), mItems));
  Assert.AreEqual('Create', NamesOf(mItems));
  Assert.AreEqual(cKindConstructor, mItems.Items[0].Kind);
  Assert.IsTrue(HeadsAt(FooUnit('destructor TFoo.|'#10), mItems));
  Assert.AreEqual('Destroy', NamesOf(mItems));
  Assert.AreEqual('Destroy;', TextsOf(mItems), 'ohne override');
end;

procedure TCompletionMethodHeadsTests.ClassMethodsNeedClass;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit('class procedure TFoo.|'#10), mItems));
  Assert.AreEqual('Melde', NamesOf(mItems));
  Assert.IsTrue(HeadsAt(FooUnit('class function TFoo.|'#10), mItems));
  Assert.AreEqual('Instanz', NamesOf(mItems));
  Assert.AreEqual('Instanz: TFoo;', TextsOf(mItems), 'ohne static');
end;

procedure TCompletionMethodHeadsTests.ClassOperatorsOfRecord;
const
  cHead =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TPunkt = record'#10 +
    '    X: Integer;'#10 +
    '    class operator Add(const A, B: TPunkt): TPunkt;'#10 +
    '    class operator Implicit(A: Integer): TPunkt;'#10 +
    '    procedure Leere;'#10 +
    '  end;'#10 +
    'implementation'#10;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(cHead + 'class operator TPunkt.|'#10'end.', mItems));
  Assert.AreEqual('Add Implicit', NamesOf(mItems));
  Assert.AreEqual('Add(const A, B: TPunkt): TPunkt; | Implicit(A: Integer): TPunkt;', TextsOf(mItems));
  Assert.IsTrue(HeadsAt(cHead + 'procedure TPunkt.|'#10'end.', mItems));
  Assert.AreEqual('Leere', NamesOf(mItems));
end;

procedure TCompletionMethodHeadsTests.NestedType;
const
  cHead =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TAussen = class'#10 +
    '  public'#10 +
    '    type'#10 +
    '      TInnen = class'#10 +
    '        procedure Lauf;'#10 +
    '        procedure Halt;'#10 +
    '      end;'#10 +
    '    procedure Aussen;'#10 +
    '  end;'#10 +
    'implementation'#10;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(cHead + 'procedure TAussen.TInnen.|'#10'end.', mItems));
  Assert.AreEqual('Lauf Halt', NamesOf(mItems));
  Assert.AreEqual('TAussen.TInnen', mItems.Items[0].Container);
  Assert.IsTrue(HeadsAt(cHead + 'procedure TAussen.|'#10'end.', mItems));
  Assert.AreEqual('Aussen', NamesOf(mItems));
end;

procedure TCompletionMethodHeadsTests.TypeFromImplementationPart;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(
    'unit Haupt;'#10 +
    'interface'#10 +
    'implementation'#10 +
    'type'#10 +
    '  TIntern = class'#10 +
    '    procedure Arbeite;'#10 +
    '  end;'#10 +
    #10 +
    'procedure TIntern.|'#10 +
    'end.', mItems));
  Assert.AreEqual('Arbeite', NamesOf(mItems));
  Assert.AreEqual('Arbeite;', TextsOf(mItems));
end;

procedure TCompletionMethodHeadsTests.OverloadsGetOneItemEach;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TMehr = class'#10 +
    '    procedure Setze(A: Integer); overload;'#10 +
    '    procedure Setze(const A: string); overload;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure TMehr.Setze(A: Integer);'#10 +
    'begin'#10 +
    'end;'#10 +
    #10 +
    'procedure TMehr.|'#10 +
    'end.', mItems));
  Assert.AreEqual('Setze Setze', NamesOf(mItems));
  Assert.AreEqual('1- 0+', StatesOf(mItems));
  Assert.AreEqual('(const A: string)', mItems.Items[0].Detail);
  Assert.AreEqual('(A: Integer)', mItems.Items[1].Detail);
  Assert.AreEqual('Setze(const A: string); | Setze(A: Integer);', TextsOf(mItems));
end;

procedure TCompletionMethodHeadsTests.OtherPlacesAreLeftAlone;
const
  cHead =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  IDing = interface'#10 +
    '    procedure Tu;'#10 +
    '  end;'#10 +
    '  TListe<T> = class'#10 +
    '    procedure Fuege(const AWert: T);'#10 +
    '  end;'#10 +
    '  TDing = class(TInterfacedObject, IDing)'#10 +
    '    procedure Tu;'#10 +
    '    procedure Mach;'#10 +
    '    { Zuordnung }'#10 +
    '  end;'#10 +
    '{ Schnittstelle }'#10 +
    'implementation'#10;
var
  mItems: TCompletionItems;
begin
  Assert.IsFalse(HeadsAt(cHead + 'procedure TListe<T>.|'#10'end.', mItems), 'generischer Typ');
  Assert.IsFalse(HeadsAt(cHead + 'procedure TListe.|'#10'end.', mItems), 'generischer Typ ohne Typparameter');
  Assert.IsFalse(HeadsAt(cHead + 'procedure TUnbekannt.|'#10'end.', mItems), 'Typ nicht in der Datei');
  Assert.IsFalse(HeadsAt(cHead + 'procedure IDing.|'#10'end.', mItems), 'Interface');
  Assert.AreEqual(0, Integer(Length(mItems.Items)));
  Assert.IsFalse(HeadsAt(StringReplace(cHead, '{ Schnittstelle }', 'procedure TDing.|', []) + 'end.', mItems),
    'interface-Teil');
  Assert.IsFalse(HeadsAt(StringReplace(cHead, '{ Zuordnung }', 'procedure IDing.|', []) + 'end.', mItems),
    'Methodenzuordnung in der Klasse');
  Assert.IsFalse(HeadsAt(cHead + 'procedure TDing.Mach |'#10'end.', mItems), 'hinter dem Namen');
  Assert.IsFalse(HeadsAt(cHead + 'procedure TDing.Mach; // TDing.|'#10'end.', mItems), 'im Kommentar');
  Assert.IsFalse(HeadsAt(cHead + 'var Zeiger: procedure TDing.|'#10'end.', mItems), 'Prozedurtyp');
  // Die Probe: Derselbe Typ an der richtigen Stelle ist der Fall.
  Assert.IsTrue(HeadsAt(cHead + 'procedure TDing.|'#10'end.', mItems));
  Assert.AreEqual('Tu Mach', NamesOf(mItems));
end;

procedure TCompletionMethodHeadsTests.UnfinishedHeadKeepsBodiesBelow;
const
  cBefore =
    'procedure TFoo.Alpha;'#10 +
    'begin'#10 +
    'end;'#10 +
    #10;
  cAfter =
    #10 +
    'procedure TFoo.Beta(Sender: TObject);'#10 +
    'begin'#10 +
    'end;'#10 +
    #10;
var
  mItems: TCompletionItems;
begin
  // Ohne Namen.
  Assert.IsTrue(HeadsAt(FooUnit(cBefore + 'procedure TFoo.|'#10 + cAfter), mItems));
  Assert.AreEqual('Gamma Alpha Beta', NamesOf(mItems));
  Assert.AreEqual('1- 0+ 0+', StatesOf(mItems));
  // Mit angefangenem Namen, ohne ";".
  Assert.IsTrue(HeadsAt(FooUnit(cBefore + 'procedure TFoo.Ga|'#10 + cAfter), mItems));
  Assert.AreEqual('Gamma Alpha Beta', NamesOf(mItems));
  Assert.AreEqual('1- 0+ 0+', StatesOf(mItems));
  // Auch der Rumpf einer anderen Art darunter bleibt zugeordnet.
  Assert.IsTrue(HeadsAt(FooUnit('function TFoo.|'#10 +
    'function TFoo.Delta(A: Integer): string;'#10 +
    'begin'#10 +
    'end;'#10), mItems));
  Assert.AreEqual('Delta', NamesOf(mItems));
  Assert.AreEqual('0+', StatesOf(mItems));
end;

procedure TCompletionMethodHeadsTests.UnfinishedHeadDistortsPlainMatching;
var
  mText: string;
  mPosition: TTextPosition;
  mTree: TSyntaxTree;
  mMethod: TDeclaredMethod;
  mBeta: Boolean;
begin
  SplitCursor(FooUnit(
    'procedure TFoo.|'#10 +
    #10 +
    'procedure TFoo.Beta(Sender: TObject);'#10 +
    'begin'#10 +
    'end;'#10), mText, mPosition);
  mBeta := True;
  mTree := TPascalParser.Parse(mText);
  try
    for mMethod in TClassCompletion.DeclaredMethods(mTree, mText) do
    begin
      if mMethod.Declaration.Name = 'Beta' then
      begin
        mBeta := mMethod.HasBody;
      end;
    end;
  finally
    mTree.Free;
  end;
  Assert.IsFalse(mBeta, 'Der Baum mit dem angefangenen Kopf ordnet den Rumpf darunter nicht zu');
end;

procedure TCompletionMethodHeadsTests.HeadWithoutNameButWithRest;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit(
    'procedure TFoo.|;'#10 +
    'begin'#10 +
    'end;'#10 +
    #10 +
    'procedure TFoo.Beta(Sender: TObject);'#10 +
    'begin'#10 +
    'end;'#10), mItems));
  Assert.AreEqual('Alpha Gamma Beta', NamesOf(mItems));
  Assert.AreEqual('1- 2- 0+', StatesOf(mItems));
  Assert.AreEqual('Alpha | Gamma | Beta', TextsOf(mItems), 'nur die Namen');
end;

procedure TCompletionMethodHeadsTests.ItemShape;
var
  mItems: TCompletionItems;
  mItem: TCompletionItem;
begin
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.Be|'#10), mItems));
  mItem := mItems.Items[1];
  Assert.AreEqual('Beta', mItem.Name);
  Assert.AreEqual(cKindMethod, mItem.Kind);
  Assert.AreEqual('(Sender: TObject)', mItem.Detail);
  Assert.AreEqual('TFoo', mItem.Container);
  Assert.AreEqual(HauptFile, mItem.SourceFile);
  Assert.AreEqual(8, mItem.SourcePosition.Line, 'Deklaration');
  Assert.AreEqual(14, mItem.SourcePosition.Character);
  Assert.IsTrue(mItem.HasParameters);
  Assert.IsTrue(mItem.HasTextEdit);
  Assert.AreEqual(16, mItem.TextEdit.Range.StartPos.Line);
  Assert.AreEqual(15, mItem.TextEdit.Range.StartPos.Character, 'Wortanfang');
  Assert.AreEqual(16, mItem.TextEdit.Range.EndPos.Line);
  Assert.AreEqual(17, mItem.TextEdit.Range.EndPos.Character, 'Cursor');
  Assert.IsFalse(Pos(#10, mItem.TextEdit.NewText) > 0, 'eine Zeile');
  Assert.AreEqual(0, Integer(Length(mItem.AdditionalEdits)));
  Assert.IsFalse(mItem.Snippet);
  Assert.AreEqual('', mItem.Command);
  Assert.AreEqual('', mItem.InsertText);
  Assert.AreEqual('', mItem.FilterText);
  Assert.AreEqual('', mItem.Action);
  Assert.AreEqual(2, mItem.Ordinal);
  Assert.IsFalse(mItem.Implemented);
  Assert.IsFalse(mItems.Items[0].HasParameters, 'Alpha');
end;

procedure TCompletionMethodHeadsTests.WholeHeadWhenNothingFollows;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.|'#10), mItems));
  Assert.AreEqual('Alpha; | Beta(Sender: TObject); | Gamma(const AText: string; ACount: Integer);',
    TextsOf(mItems));
  // Nur Leerraum hinter dem Wort zählt nicht.
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.Be|  '#10), mItems));
  Assert.AreEqual('Beta(Sender: TObject);', mItems.Items[1].TextEdit.NewText);
  // Mitten im Wort, dahinter nichts: der ganze Kopf.
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.Be|ta'#10), mItems));
  Assert.AreEqual('Beta(Sender: TObject);', mItems.Items[1].TextEdit.NewText);
  // Deklaration über mehrere Zeilen mit Kommentar: eine Zeile, ohne den Kommentar.
  Assert.IsTrue(HeadsAt(
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TLang = class'#10 +
    '    function Lang(A: Integer; { Anzahl }'#10 +
    '      const B: array of string;'#10 +
    '      C: Boolean = True): TArray<Integer>; stdcall;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'function TLang.|'#10 +
    'end.', mItems));
  Assert.AreEqual('Lang(A: Integer; const B: array of string; C: Boolean): TArray<Integer>;', TextsOf(mItems));
  Assert.AreEqual('(A: Integer; const B: array of string; C: Boolean): TArray<Integer>', mItems.Items[0].Detail);
end;

procedure TCompletionMethodHeadsTests.NameOnlyWhenSomethingFollows;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.|(Sender: TObject);'#10), mItems));
  Assert.AreEqual('Alpha | Beta | Gamma', TextsOf(mItems));
  Assert.AreEqual(15, mItems.Items[0].TextEdit.Range.StartPos.Character);
  Assert.AreEqual(15, mItems.Items[0].TextEdit.Range.EndPos.Character);
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.Be|ta; // alt'#10), mItems));
  Assert.AreEqual('Alpha | Beta | Gamma', TextsOf(mItems));
  // Cursor direkt vor dem Namen.
  Assert.IsTrue(HeadsAt(FooUnit('procedure TFoo.|Beta(Sender: TObject);'#10), mItems));
  Assert.AreEqual('Alpha | Beta | Gamma', TextsOf(mItems));
  // Typparameter der Methode: Ihre Einschränkungen stehen nur in der Deklaration, darum nur der Name.
  Assert.IsTrue(HeadsAt(
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TWandler = class'#10 +
    '    procedure Wandle<T: class>(const AWert: T);'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure TWandler.|'#10 +
    'end.', mItems));
  Assert.AreEqual('Wandle', TextsOf(mItems));
  Assert.AreEqual('<T: class>(const AWert: T)', mItems.Items[0].Detail);
end;

procedure TCompletionMethodHeadsTests.StatementsAreUnchanged;
const
  cSelf =
    'procedure TFoo.Alpha;'#10 +
    'begin'#10 +
    '  Self.|'#10 +
    'end;'#10;
  cType =
    'procedure TFoo.Alpha;'#10 +
    'begin'#10 +
    '  TFoo.|'#10 +
    'end;'#10;
var
  mItems: TCompletionItems;
  mNames: string;
begin
  Assert.IsFalse(HeadsAt(FooUnit(cSelf), mItems), 'Self.');
  mNames := ' ' + NamesOf(ListAt(FooUnit(cSelf))) + ' ';
  Assert.IsTrue(Pos(' Beta ', mNames) > 0, mNames);
  Assert.IsTrue(Pos(' Delta ', mNames) > 0, mNames);
  Assert.IsFalse(HeadsAt(FooUnit(cType), mItems), 'TFoo. in einer Anweisung');
  mNames := ' ' + NamesOf(ListAt(FooUnit(cType))) + ' ';
  Assert.IsTrue(Pos(' Create ', mNames) > 0, mNames);
  Assert.IsTrue(Pos(' Melde ', mNames) > 0, mNames);
  Assert.IsFalse(Pos(' Beta ', mNames) > 0, mNames);
end;

/// <summary>Unit mit der Klasse TGross (ACount Ereignismethoden mit Rumpf, dazu "Neu" ohne Rumpf) und 20 kleinen
/// Klassen; der Cursor steht in einem neuen Kopf mitten zwischen den Rümpfen.</summary>
function LargeUnit(ACount: Integer): string;
var
  mText: TStringBuilder;
  mIndex, mClass: Integer;
begin
  mText := TStringBuilder.Create;
  try
    mText.Append('unit Haupt;'#10'interface'#10'type'#10);
    for mClass := 1 to 20 do
    begin
      mText.AppendFormat('  TKlein%d = class'#10'  public'#10, [mClass]);
      for mIndex := 1 to 5 do
      begin
        mText.AppendFormat('    function Wert%d(A: Integer): Integer;'#10, [mIndex]);
      end;
      mText.Append('  end;'#10);
    end;
    mText.Append('  TGross = class'#10'  published'#10);
    for mIndex := 1 to ACount do
    begin
      mText.AppendFormat('    procedure Knopf%dClick(Sender: TObject);'#10, [mIndex]);
    end;
    mText.Append('    procedure Neu(Sender: TObject);'#10'  end;'#10'implementation'#10);
    for mClass := 1 to 20 do
    begin
      for mIndex := 1 to 5 do
      begin
        mText.AppendFormat('function TKlein%d.Wert%d(A: Integer): Integer;'#10'begin'#10'  Result := A + %d;'#10 +
          'end;'#10#10, [mClass, mIndex, mIndex]);
      end;
    end;
    for mIndex := 1 to ACount do
    begin
      if mIndex = ACount div 2 then
      begin
        mText.Append('procedure TGross.|'#10#10);
      end;
      mText.AppendFormat('procedure TGross.Knopf%dClick(Sender: TObject);'#10'var'#10'  Zahl: Integer;'#10 +
        'begin'#10'  Zahl := %d;'#10'  if Zahl > 3 then'#10'  begin'#10'    Zahl := Zahl * 2;'#10'  end;'#10 +
        '  Tag := Zahl;'#10'end;'#10#10, [mIndex, mIndex]);
    end;
    mText.Append('end.');
    Result := mText.ToString;
  finally
    mText.Free;
  end;
end;

procedure TCompletionMethodHeadsTests.LargeUnitStaysFast;
const
  cMethods = 400;
  cRounds = 3;
var
  mText: string;
  mPosition: TTextPosition;
  mTree, mOther: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
  mWatch: TStopwatch;
  mRound: Integer;
  mParse, mDeclared, mAll: Double;
  mFound: Boolean;
  mLines: Integer;
begin
  SplitCursor(LargeUnit(cMethods), mText, mPosition);
  mLines := Length(mText.Split([#10]));
  mParse := MaxInt;
  mDeclared := MaxInt;
  mAll := MaxInt;
  mTree := TPascalParser.Parse(mText);
  mResolver := TNameResolver.Create(FIndex);
  try
    mRequest := RequestOf(LookupOf(mResolver, FIndex, mTree, mText, nil), mPosition);
    try
      for mRound := 1 to cRounds do
      begin
        // Zum Vergleich: einmal zerlegen und einmal zuordnen.
        mWatch := TStopwatch.StartNew;
        mOther := TPascalParser.Parse(mText);
        if mWatch.Elapsed.TotalMilliseconds < mParse then
        begin
          mParse := mWatch.Elapsed.TotalMilliseconds;
        end;
        mOther.Free;
        mWatch := TStopwatch.StartNew;
        TClassCompletion.DeclaredMethods(mTree, mText);
        if mWatch.Elapsed.TotalMilliseconds < mDeclared then
        begin
          mDeclared := mWatch.Elapsed.TotalMilliseconds;
        end;
        // Der ganze Fall: Stelle erkennen, Kopf ausblenden, neu zerlegen, zuordnen, Einträge bauen.
        mWatch := TStopwatch.StartNew;
        mFound := TCompletionMethodHeads.Items(mRequest, mItems);
        if mWatch.Elapsed.TotalMilliseconds < mAll then
        begin
          mAll := mWatch.Elapsed.TotalMilliseconds;
        end;
      end;
    finally
      mRequest.Free;
    end;
  finally
    mResolver.Free;
    mTree.Free;
  end;
  if IsConsole then
  begin
    System.Writeln(Format('[methodHeads] %d Zeilen, %d Methoden: zerlegen %.1f ms, DeclaredMethods %.1f ms, ' +
      'ganzer Fall %.1f ms (je bester von %d Läufen)', [mLines, cMethods + 1, mParse, mDeclared, mAll, cRounds]));
  end;
  Assert.IsTrue(mFound);
  Assert.AreEqual(cMethods + 1, Integer(Length(mItems.Items)));
  Assert.AreEqual('Neu', mItems.Items[0].Name, 'die einzige ohne Rumpf zuerst');
  Assert.AreEqual(1, mItems.Items[0].Ordinal);
  Assert.IsTrue(mItems.Items[1].Implemented, 'Rümpfe hinter dem angefangenen Kopf bleiben zugeordnet');
  Assert.IsTrue(mItems.Items[cMethods].Implemented);
  Assert.IsTrue(mAll < 1500, Format('ganzer Fall %.1f ms', [mAll]));
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionMethodHeadsTests);

end.
