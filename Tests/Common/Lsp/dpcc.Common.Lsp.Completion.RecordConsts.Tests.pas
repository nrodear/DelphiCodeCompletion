unit dpcc.Common.Lsp.Completion.RecordConsts.Tests;

// Tests für die Felder in Record-Konstanten ("const Origin: TPoint = (X: 1; |"): Erkennung der Stelle, die noch nicht
// belegten Felder in Deklarationsfolge, der eingesetzte Text, Verschachtelung (Record im Record, Array von Records),
// der erwartete Typ hinter "Feld:", die Abgrenzung zu allen anderen Klammern und unfertiger Text. Quelltexte und
// Server: dpcc.Common.Lsp.Completion.RecordConsts.Fixture; in den getippten Texten steht "|" für den Cursor.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.RecordConsts,
  dpcc.Common.Lsp.Completion.RecordConsts.Fixture;

type
  [TestFixture]
  TCompletionRecordConstsTests = class
  private
    FServer: TRecordConstServer;
    /// <summary>TCompletionRecordConsts.Items an der Stelle von "|" in ATyped.</summary>
    function FieldsAt(const ATyped: string; out AItems: TCompletionItems): Boolean;
    /// <summary>Namen der Felder an der Stelle; "-", wenn die Stelle nicht dieser Fall ist.</summary>
    function FieldNames(const ATyped: string): string;
    /// <summary>TCompletionRecordConsts.ValueType an der Stelle; "-" ohne.</summary>
    function ValueTypeAt(const ATyped: string): string;
    /// <summary>labels der ersten ACount Einträge der Antwort des Servers, durch Leerzeichen getrennt.</summary>
    function FirstLabels(const ATyped: string; ACount: Integer): string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    { Feldstelle }

    /// <summary>Direkt hinter "(" alle Felder des Typs in Deklarationsfolge, hinter ";" nur die noch nicht belegten.
    /// </summary>
    [Test]
    procedure FieldPlaceListsTheMissingFields;
    /// <summary>Das getippte Wort filtert wie üblich; passt kein Feld, ist die Liste leer.</summary>
    [Test]
    procedure TypedWordFilters;
    /// <summary>Sind alle Felder belegt, ist die Liste leer und bleibt dieser Fall (nichts anderes kommt).</summary>
    [Test]
    procedure AllFieldsAssignedGivesAnEmptyList;
    /// <summary>Eingesetzt wird "Feld: "; vor einem ":" nur der Name; ein Feld, das wie ein Schlüsselwort heißt, mit
    /// "&amp;".</summary>
    [Test]
    procedure InsertTextIsNameColonSpace;
    [Test]
    procedure ItemShape;
    /// <summary>Felder hinter dem Cursor zählen als belegt, wenn die Klammer dahinter schließt; der Text der
    /// nächsten Deklaration zählt nicht.</summary>
    [Test]
    procedure FieldsBehindTheCursorCount;
    /// <summary>Klassenfelder (class var) und Methoden des Records stehen nicht in der Liste.</summary>
    [Test]
    procedure OnlyInstanceFields;

    { Verschachtelung }

    /// <summary>Record im Record: die Felder des Typs der innersten Klammer; nach deren Ende wieder die des äußeren.
    /// </summary>
    [Test]
    procedure RecordInRecord;
    /// <summary>Array von Records: in der Klammer eines Elements die Felder des Elementtyps, in der Klammer des
    /// Arrays selbst nicht dieser Fall. Auch mehrdimensional, über einen Alias und als Feld eines Records.</summary>
    [Test]
    procedure ArrayOfRecords;
    /// <summary>Alias auf einen Record und Typname mit Unit davor.</summary>
    [Test]
    procedure AliasAndQualifiedTypeName;
    /// <summary>Felder des varianten Teils sind dabei; ist eines belegt, fehlen die der anderen Zweige.</summary>
    [Test]
    procedure VariantPart;

    { Wo die Deklaration steht }

    /// <summary>Initialisierte Variable, lokale Konstante einer Routine, Konstante in einer Klasse.</summary>
    [Test]
    procedure VariablesLocalAndClassConstants;
    /// <summary>Eine unfertige Deklaration darüber (ohne ")" und ohne ";") und ein Prozedurtyp im selben Abschnitt
    /// stören nicht.</summary>
    [Test]
    procedure UnfinishedTextAbove;

    { Abgrenzung }

    /// <summary>Jede andere Klammer ist nicht dieser Fall: Ausdruck, Aufruf, Menge, Array einfacher Typen,
    /// Parameterliste, Aufzählung, varianter Teil einer Deklaration, unbekannter Typ, Kommentar und String.
    /// </summary>
    [Test]
    procedure OtherParensAreLeftAlone;
    /// <summary>An diesen Stellen antwortet der Server weiter mit der allgemeinen Liste.</summary>
    [Test]
    procedure OtherParensKeepTheGeneralList;

    { Wertstelle }

    /// <summary>Hinter "Feld:" ist der Typ des Felds der erwartete Typ, auch verschachtelt.</summary>
    [Test]
    procedure ValuePlaceExpectsTheFieldType;
    /// <summary>Antwort des Servers hinter "Feld:": die Werte der Aufzählung bzw. False und True zuerst, bei einem
    /// Integer-Feld die passenden Einträge; nicht mehr nur Typen.</summary>
    [Test]
    procedure ValuePlaceLeadsWithFittingEntries;
    /// <summary>Hinter "Feld: [" bei einem Mengenfeld die Werte des Elementtyps.</summary>
    [Test]
    procedure SetValueListsTheElements;
    /// <summary>Hinter ":" in einer Deklaration bleibt es bei den Typen ("var A: |", Parameter, Feld eines Records).
    /// </summary>
    [Test]
    procedure TypePlacesStayTypePlaces;

    { Antwort des Servers }

    /// <summary>Form der Antwort an der Feldstelle: nur die Felder, vollständig, mit insertText und Reihenfolge.
    /// </summary>
    [Test]
    procedure ServerAnswerAtTheFieldPlace;
    /// <summary>"(" , ";" und Enter als Auslöser bleiben ohne Liste wie bisher; sie kommt mit Strg+Leertaste oder
    /// dem ersten Buchstaben.</summary>
    [Test]
    procedure TriggerCharactersStayWithoutAList;

    /// <summary>Große Tabelle (Array von 3000 Records): Die Liste kommt ohne spürbare Verzögerung; die Zeiten stehen
    /// in der Ausgabe.</summary>
    [Test]
    procedure LargeTableStaysFast;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.Diagnostics,
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionCollector;

const
  // Bausteine der getippten Texte.
  cConst = 'const' + cBreak + '  ';
  cAllOfShape = 'Pos: (X: 1; Y: 2); Size: (Width: 3; Height: 4); Color: clRed; Border: bdNone; Sides: []; ' +
    'Visible: True; Name: ''a''; Weight: 5';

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

/// <summary>Einfügetexte der Einträge in eckigen Klammern (das Leerzeichen am Ende bleibt sichtbar).</summary>
function InsertsOf(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    Result := Result + '[' + mItem.InsertText + ']';
  end;
end;

/// <summary>Anfrage an der Stelle von "|" in ATyped mit dem Index AServer.Index; der Aufrufer gibt Anfrage, Auflöser
/// und Baum frei.</summary>
procedure RequestAt(AServer: TRecordConstServer; const ATyped: string; out ATree: TSyntaxTree;
  out AResolver: TNameResolver; out ARequest: TCompletionRequest);
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  mText := TRecordConstServer.TextOf(ATyped);
  TRecordConstServer.CursorOf(ATyped, mLine, mCharacter);
  ATree := TPascalParser.Parse(mText);
  AResolver := TNameResolver.Create(AServer.Index);
  ARequest := TCompletionRequest.Create(mText, cShapesFile, TTextPosition.Create(mLine, mCharacter));
  ARequest.Tree := ATree;
  ARequest.Resolver := AResolver;
  ARequest.Index := AServer.Index;
  ARequest.Matching := TCompletionMatching.Fuzzy;
end;

{ TCompletionRecordConstsTests }

procedure TCompletionRecordConstsTests.WarmUpFirstUse;
begin
  Setup;
  try
    FieldNames(cTypedOrigin);
    FieldNames(cTypedShape + 'Pos: (X: 1; ');
    ValueTypeAt(cTypedShape + 'Color: ');
    FirstLabels(cTypedOrigin, 2);
    FirstLabels(cTypedShape + 'Color: ', 3);
    FirstLabels(cTypedShape + 'Visible: ', 2);
    FirstLabels(cTypedShape + 'Weight: ', 2);
    FirstLabels(cTypedShape + 'Sides: [', 3);
    FirstLabels(cConst + 'N: Integer = (', 2);
    FirstLabels('var' + cBreak + '  A: ', 2);
  finally
    TearDown;
  end;
end;

procedure TCompletionRecordConstsTests.Setup;
begin
  FServer := TRecordConstServer.Create;
end;

procedure TCompletionRecordConstsTests.TearDown;
begin
  FreeAndNil(FServer);
end;

function TCompletionRecordConstsTests.FieldsAt(const ATyped: string; out AItems: TCompletionItems): Boolean;
var
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
begin
  RequestAt(FServer, ATyped, mTree, mResolver, mRequest);
  try
    Result := TCompletionRecordConsts.Items(mRequest, AItems);
  finally
    mRequest.Free;
    mResolver.Free;
    mTree.Free;
  end;
end;

function TCompletionRecordConstsTests.FieldNames(const ATyped: string): string;
var
  mItems: TCompletionItems;
begin
  if FieldsAt(ATyped, mItems) then
  begin
    Result := NamesOf(mItems);
  end
  else
  begin
    Result := '-';
  end;
end;

function TCompletionRecordConstsTests.ValueTypeAt(const ATyped: string): string;
var
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
begin
  RequestAt(FServer, ATyped, mTree, mResolver, mRequest);
  try
    if not TCompletionRecordConsts.ValueType(mResolver, mTree, cShapesFile, mRequest.Position, Result) then
    begin
      Result := '-';
    end;
  finally
    mRequest.Free;
    mResolver.Free;
    mTree.Free;
  end;
end;

function TCompletionRecordConstsTests.FirstLabels(const ATyped: string; ACount: Integer): string;
var
  mAnswer: TJSONObject;
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := '';
  mAnswer := FServer.Answer(ATyped);
  try
    mItems := RecordConstItems(mAnswer);
    for mIndex := 0 to mItems.Count - 1 do
    begin
      if mIndex >= ACount then
      begin
        Break;
      end;
      Result := Trim(Result + ' ' + (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', ''));
    end;
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionRecordConstsTests.FieldPlaceListsTheMissingFields;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(FieldsAt(cTypedOrigin, mItems));
  Assert.AreEqual('X Y', NamesOf(mItems));
  Assert.AreEqual(1, mItems.Items[0].Ordinal);
  Assert.AreEqual(2, mItems.Items[1].Ordinal);
  Assert.IsFalse(mItems.Incomplete);
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'X: 1; '));
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'X: 1;'), 'direkt hinter dem ";"');
  Assert.AreEqual('X', FieldNames(cTypedOrigin + 'Y: 2; '), 'die Reihenfolge im Text ist frei');
  Assert.AreEqual('Pos Size Color Border Sides Visible Name Weight', FieldNames(cTypedShape));
  Assert.AreEqual('Size Border Sides Name Weight', FieldNames(cTypedShape + 'Color: clRed; Pos: (X: 1; Y: 2); ' +
    'Visible: False; '), 'Deklarationsfolge, nicht die des Texts');
  // Über mehrere Zeilen und mit Kommentar dazwischen.
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + cBreak + '    X: 1; // links' + cBreak + '    '));
  // Die Schreibweise im Text ist gleich.
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'x: 1; '));
end;

procedure TCompletionRecordConstsTests.TypedWordFilters;
var
  mItems: TCompletionItems;
begin
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'X: 1; Y'));
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'X: 1; y'));
  Assert.AreEqual('Pos', FieldNames(cTypedShape + 'Po'));
  Assert.AreEqual('Weight', FieldNames(cTypedShape + 'We'));
  // Mitten im Wort zählt der Teil bis zum Cursor.
  Assert.AreEqual('Pos', FieldNames(cTypedShape + 'Po|xy'));
  // Passt kein Feld, bleibt es dieser Fall mit leerer Liste: An der Stelle steht nur ein Feldname.
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'Qq', mItems));
  Assert.AreEqual(0, Integer(Length(mItems.Items)));
  // Das Wort selbst zählt nicht als belegt, solange an ihm getippt wird.
  Assert.AreEqual('X', FieldNames(cTypedOrigin + 'X|: 1'));
end;

procedure TCompletionRecordConstsTests.AllFieldsAssignedGivesAnEmptyList;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'X: 1; Y: 2; ', mItems));
  Assert.AreEqual(0, Integer(Length(mItems.Items)));
  Assert.IsTrue(FieldsAt(cTypedShape + cAllOfShape + '; ', mItems));
  Assert.AreEqual(0, Integer(Length(mItems.Items)));
end;

procedure TCompletionRecordConstsTests.InsertTextIsNameColonSpace;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(FieldsAt(cTypedOrigin, mItems));
  Assert.AreEqual('[X: ][Y: ]', InsertsOf(mItems));
  Assert.IsFalse(mItems.Items[0].HasTextEdit);
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'X: 1; y', mItems));
  Assert.AreEqual('[Y: ]', InsertsOf(mItems), 'in der Schreibweise der Deklaration');
  // Vor einem ":" nur der Name: kein Einfügetext, eingesetzt wird der Name des Eintrags.
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'X|: 1; Y: 2);', mItems));
  Assert.AreEqual('X', NamesOf(mItems));
  Assert.AreEqual('[]', InsertsOf(mItems));
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'X: 1; Y| : 2);', mItems));
  Assert.AreEqual('[]', InsertsOf(mItems), 'auch mit Leerzeichen vor dem ":"');
  // Ein Feld, das wie ein Schlüsselwort heißt.
  Assert.IsTrue(FieldsAt('type' + cBreak + '  TKey = record' + cBreak + '    &Type: Integer;' + cBreak +
    '    Id: Integer;' + cBreak + '  end;' + cBreak + cConst + 'Key: TKey = (', mItems));
  Assert.AreEqual('Type Id', NamesOf(mItems));
  Assert.AreEqual('[&Type: ][Id: ]', InsertsOf(mItems));
end;

procedure TCompletionRecordConstsTests.ItemShape;
var
  mItems: TCompletionItems;
  mItem: TCompletionItem;
begin
  Assert.IsTrue(FieldsAt(cTypedOrigin + 'X: 1; ', mItems));
  Assert.AreEqual(1, Integer(Length(mItems.Items)));
  mItem := mItems.Items[0];
  Assert.AreEqual('Y', mItem.Name);
  Assert.AreEqual(cKindField, mItem.Kind);
  Assert.AreEqual('Integer', mItem.Detail);
  Assert.AreEqual('TPoint', mItem.Container);
  Assert.AreEqual(cGeometryFile, mItem.SourceFile);
  Assert.AreEqual(9, mItem.SourcePosition.Line, 'Deklaration in uGeometry');
  Assert.AreEqual(4, mItem.SourcePosition.Character);
  Assert.AreEqual(1, mItem.Ordinal, 'zählt unter den angebotenen Feldern');
  Assert.AreEqual('Y: ', mItem.InsertText);
  Assert.IsFalse(mItem.HasTextEdit);
  Assert.AreEqual(0, Integer(Length(mItem.AdditionalEdits)));
  Assert.IsFalse(mItem.Snippet);
  Assert.AreEqual('', mItem.Command);
  Assert.AreEqual('', mItem.FilterText);
  Assert.AreEqual('', mItem.Action);
  Assert.AreEqual('', mItem.VariantBranch);
  // Ein Typ aus der Datei selbst und ein Feld mit Array-Typ.
  Assert.IsTrue(FieldsAt(cConst + 'Path: TPath = (', mItems));
  Assert.AreEqual(cShapesFile, mItems.Items[0].SourceFile);
  Assert.AreEqual('TPath', mItems.Items[0].Container);
  Assert.AreEqual('array[0..1] of TPoint', mItems.Items[0].Detail);
  Assert.AreEqual('TCorners', mItems.Items[1].Detail);
end;

procedure TCompletionRecordConstsTests.FieldsBehindTheCursorCount;
begin
  Assert.AreEqual('X', FieldNames(cTypedOrigin + '|Y: 2);'));
  Assert.AreEqual('Color Border Sides Name Weight', FieldNames(cTypedShape + 'Pos: (X: 1; Y: 2); |' + cBreak +
    '    Size: (Width: 1; Height: 2);' + cBreak + '    Visible: True);'));
  Assert.AreEqual('', FieldNames(cTypedOrigin + 'X: 1; | Y: 2);'), 'alle belegt');
  // Ohne schließende Klammer gehört der Text dahinter zur nächsten Deklaration.
  Assert.AreEqual('X Y', FieldNames(cTypedOrigin + '|' + cBreak + '  Y: Integer = 2;'));
  Assert.AreEqual('Y', FieldNames(cTypedOrigin + 'X: 1; |' + cBreak + '  Other: TPoint = (X: 1; Y: 2);'));
end;

procedure TCompletionRecordConstsTests.OnlyInstanceFields;
begin
  Assert.AreEqual('Ends Corners Closed', FieldNames(cConst + 'Path: TPath = ('));
end;

procedure TCompletionRecordConstsTests.RecordInRecord;
begin
  Assert.AreEqual('X Y', FieldNames(cTypedShape + 'Pos: ('));
  Assert.AreEqual('Y', FieldNames(cTypedShape + 'Pos: (X: 1; '));
  Assert.AreEqual('Y', FieldNames(cTypedShape + 'Color: clRed; Pos: (X: 1; Y'));
  Assert.AreEqual('Width Height', FieldNames(cTypedShape + 'Pos: (X: 1; Y: 2); Size: ('),
    'zwei Felder einer Zeile in ihrer Reihenfolge');
  Assert.AreEqual('Height', FieldNames(cTypedShape + 'Pos: (X: 1; Y: 2); Size: (Width: 3; '));
  // Hinter der inneren Klammer wieder die Felder des äußeren Typs.
  Assert.AreEqual('Size Color Border Sides Visible Name Weight', FieldNames(cTypedShape + 'Pos: (X: 1; Y: 2); '));
  // Ein Feld ohne Record-Typ hat keine Felder.
  Assert.AreEqual('-', FieldNames(cTypedShape + 'Weight: ('));
  Assert.AreEqual('-', FieldNames(cTypedShape + 'Nope: ('), 'unbekanntes Feld');
end;

procedure TCompletionRecordConstsTests.ArrayOfRecords;
begin
  Assert.AreEqual('X Y', FieldNames(cTypedCorners + '('));
  Assert.AreEqual('Y', FieldNames(cTypedCorners + '(X: 1; '));
  Assert.AreEqual('X Y', FieldNames(cTypedCorners + '(X: 1; Y: 2), ('));
  Assert.AreEqual('X', FieldNames(cTypedCorners + '(X: 1; Y: 2),' + cBreak + '    (Y: 4; '));
  // Die Klammer des Arrays selbst nimmt Elemente auf, keine Felder.
  Assert.AreEqual('-', FieldNames(cTypedCorners));
  // Über einen Alias, mehrdimensional (Alias und ausgeschrieben), mit packed.
  Assert.AreEqual('X Y', FieldNames(cConst + 'Corners: TCorners = (('));
  Assert.AreEqual('-', FieldNames(cConst + 'Corners: TCorners = ('));
  Assert.AreEqual('Y', FieldNames(cConst + 'Grid: TGrid = (((X: 1; Y: 1), (X: 2; '));
  Assert.AreEqual('-', FieldNames(cConst + 'Grid: TGrid = (('));
  Assert.AreEqual('X Y', FieldNames(cConst + 'Grid: array[0..1, 0..1] of TPoint = ((('));
  Assert.AreEqual('X Y', FieldNames(cConst + 'Grid: array[0..1] of array[0..1] of TPoint = ((('));
  Assert.AreEqual('X Y', FieldNames(cConst + 'Corners: packed array[0..1] of TPoint = (('));
  Assert.AreEqual('Pos Size Color Border Sides Visible Name Weight', FieldNames(cConst +
    'Shapes: array[Boolean] of TShape = ((Pos: (X: 1; Y: 2)), ('));
  // Als Feld eines Records: namenloser Array-Typ und Alias.
  Assert.AreEqual('Y', FieldNames(cConst + 'Path: TPath = (Ends: ((X: 1; '));
  Assert.AreEqual('X Y', FieldNames(cConst + 'Path: TPath = (Ends: ((X: 1; Y: 2), (X: 3; Y: 4)); Corners: (('));
  Assert.AreEqual('-', FieldNames(cConst + 'Path: TPath = (Ends: ('));
  // Ein Array einfacher Typen bleibt, wie es ist.
  Assert.AreEqual('-', FieldNames(cConst + 'Numbers: array[0..1] of Integer = ('));
  // Dynamische Arrays ("array of … = [(…)]") sind nicht dabei.
  Assert.AreEqual('-', FieldNames(cConst + 'Points: array of TPoint = [('));
end;

procedure TCompletionRecordConstsTests.AliasAndQualifiedTypeName;
begin
  Assert.AreEqual('X Y', FieldNames(cConst + 'Place: TPlace = ('));
  Assert.AreEqual('Y', FieldNames(cConst + 'Place: uGeometry.TPoint = (X: 1; '));
  Assert.AreEqual('Width Height', FieldNames(cConst + 'Size: uGeometry . TSize = ('));
end;

procedure TCompletionRecordConstsTests.VariantPart;
var
  mItems: TCompletionItems;
begin
  Assert.IsTrue(FieldsAt(cConst + 'Value: TValue = (', mItems));
  Assert.AreEqual('Kind AsInt AsFloat Digits', NamesOf(mItems));
  Assert.AreEqual('', mItems.Items[0].VariantBranch);
  Assert.AreEqual('False', mItems.Items[1].VariantBranch);
  Assert.AreEqual('True', mItems.Items[2].VariantBranch);
  // Ein belegtes Feld eines Zweigs: die Felder des anderen Zweigs fehlen.
  Assert.AreEqual('Digits', FieldNames(cConst + 'Value: TValue = (Kind: 1; AsFloat: 1.5; '));
  Assert.AreEqual('Kind', FieldNames(cConst + 'Value: TValue = (AsInt: 1; '));
  Assert.AreEqual('AsInt AsFloat Digits', FieldNames(cConst + 'Value: TValue = (Kind: 1; '));
end;

procedure TCompletionRecordConstsTests.VariablesLocalAndClassConstants;
begin
  Assert.AreEqual('X Y', FieldNames('var' + cBreak + '  Start: TPoint = ('));
  Assert.AreEqual('Y', FieldNames('var' + cBreak + '  Count: Integer;' + cBreak + '  Start: TPoint = (X: 1; '));
  Assert.AreEqual('Y', FieldNames(cConst + 'Zero = 0;' + cBreak + '  Names: array[0..1] of string = (''a'', ''b'');' +
    cBreak + '  Start: TPoint = (X: Zero; '), 'weiter unten im Abschnitt');
  Assert.AreEqual('Y', FieldNames('procedure Local;' + cBreak + cConst + 'Start: TPoint = (X: 1; '));
  Assert.AreEqual('X Y', FieldNames('procedure Local(A: Integer);' + cBreak + 'var' + cBreak + '  B: Integer;' +
    cBreak + cConst + 'Start: TPoint = ('));
  Assert.AreEqual('X Y', FieldNames('type' + cBreak + '  TBox = class' + cBreak + '  public' + cBreak +
    '    const Origin: TPoint = ('));
end;

procedure TCompletionRecordConstsTests.UnfinishedTextAbove;
begin
  // Die Deklaration darüber hat weder ")" noch ";".
  Assert.AreEqual('X Y', FieldNames(cConst + 'First: TPoint = (X: 1; Y: 2' + cBreak + '  Second: TPoint = ('));
  Assert.AreEqual('Y', FieldNames(cConst + 'First: TPoint = (X: 1;' + cBreak + '  Second: TPoint = (X: 3; '));
  Assert.AreEqual('Y', FieldNames(cConst + 'First: TShape = (Pos: (X: 1;' + cBreak + cConst +
    'Second: TPoint = (X: 3; '), 'auch in einem eigenen const-Abschnitt');
  // Ein Prozedurtyp im selben Abschnitt.
  Assert.AreEqual('X Y', FieldNames('var' + cBreak + '  OnDone: procedure(Sender: TObject);' + cBreak +
    '  Start: TPoint = ('));
end;

procedure TCompletionRecordConstsTests.OtherParensAreLeftAlone;
const
  cBody = 'procedure Local;' + cBreak + 'var' + cBreak + '  P: TPoint;' + cBreak + 'begin' + cBreak + '  ';
begin
  // Ausdruck in einer Konstanten und in einer Anweisung.
  Assert.AreEqual('-', FieldNames(cConst + 'N: Integer = ('), 'Ausdruck');
  Assert.AreEqual('-', FieldNames(cConst + 'N = ('), 'Konstante ohne Typ');
  Assert.AreEqual('-', FieldNames(cBody + 'P.X := ('), 'Zuweisung');
  Assert.AreEqual('-', FieldNames(cBody + 'if ShapeCount = ('), 'Vergleich');
  Assert.AreEqual('-', FieldNames(cBody + 'P.X := 1; '), 'Anfang einer Anweisung');
  // Aufruf.
  Assert.AreEqual('-', FieldNames(cBody + 'ShapeCount := Distance('), 'Aufruf');
  Assert.AreEqual('-', FieldNames(cBody + 'ShapeCount := Distance(P, ('), 'Klammer im Aufruf');
  // Menge und Array einfacher Typen.
  Assert.AreEqual('-', FieldNames(cConst + 'Sides: TBorders = ['), 'Menge');
  Assert.AreEqual('-', FieldNames(cConst + 'Numbers: array[0..1] of Integer = (1, '), 'Array einfacher Typen');
  // Parameterliste, auch mit Standardwert und mit const davor.
  Assert.AreEqual('-', FieldNames('procedure Local('), 'Parameterliste');
  Assert.AreEqual('-', FieldNames('procedure Local(A: Integer; '), 'zweiter Parameter');
  Assert.AreEqual('-', FieldNames('procedure Local(A: Integer; P: TPoint = ('), 'Standardwert');
  Assert.AreEqual('-', FieldNames('procedure Local(const P: TPoint = ('), 'Standardwert hinter const');
  Assert.AreEqual('-', FieldNames('procedure Local(A: Integer; const P: TPoint = ('), 'zweiter hinter const');
  Assert.AreEqual('-', FieldNames('var' + cBreak + '  OnDone: procedure(A: Integer; const P: TPoint = ('),
    'Parameter eines Prozedurtyps');
  // Typdeklarationen: Aufzählung, varianter Teil, Vorfahrenliste.
  Assert.AreEqual('-', FieldNames('type' + cBreak + '  TKind = ('), 'Aufzählung');
  Assert.AreEqual('-', FieldNames('type' + cBreak + '  TVar = record' + cBreak + '    case Integer of' + cBreak +
    '      0: (A: Integer; '), 'varianter Teil');
  Assert.AreEqual('-', FieldNames('type' + cBreak + '  TVar = record' + cBreak + '    case TBorder of' + cBreak +
    '      bdNone: (A: Integer);' + cBreak + '      bdSingle: (B: Integer; '), 'varianter Teil mit Namen als Marke');
  Assert.AreEqual('-', FieldNames('type' + cBreak + '  TBox = class('), 'Vorfahrenliste');
  // Typ unbekannt oder kein Record.
  Assert.AreEqual('-', FieldNames(cConst + 'Unknown: TMissing = ('), 'unbekannter Typ');
  Assert.AreEqual('-', FieldNames(cConst + 'Color: TColor = ('), 'Aufzählung als Typ');
  // Hinter einem Wert ohne ";" und an der Wertstelle.
  Assert.AreEqual('-', FieldNames(cTypedOrigin + 'X: 1 '), 'hinter einem Wert');
  Assert.AreEqual('-', FieldNames(cTypedOrigin + 'X: '), 'Wertstelle');
  Assert.AreEqual('-', FieldNames(cTypedOrigin + 'X: 1 + ('), 'Klammer im Wert');
  // Kommentar und String.
  Assert.AreEqual('-', FieldNames(cTypedOrigin + 'X: 1; // '), 'Zeilenkommentar');
  Assert.AreEqual('-', FieldNames(cTypedOrigin + 'X: 1; { |}'), 'Kommentar');
  Assert.AreEqual('-', FieldNames(cTypedShape + 'Name: ''('), 'offener String');
  Assert.AreEqual('-', FieldNames(cTypedShape + 'Name: ''(;|'''), 'String');
  // Die Probe: Dieselbe Form mit einem Record-Typ ist der Fall.
  Assert.AreEqual('X Y', FieldNames(cConst + 'P: TPoint = ('));
end;

procedure TCompletionRecordConstsTests.OtherParensKeepTheGeneralList;
const
  cBody = 'procedure Local;' + cBreak + 'var' + cBreak + '  P: TPoint;' + cBreak + 'begin' + cBreak + '  ';
var
  mAnswer: TJSONObject;
  mTyped: string;
begin
  for mTyped in TArray<string>.Create(cConst + 'N: Integer = (', cBody + 'ShapeCount := Distance(',
    cBody + 'P.X := (', cConst + 'Numbers: array[0..1] of Integer = (') do
  begin
    mAnswer := FServer.Answer(mTyped);
    try
      // Variablen, Typen und Routinen der Units, nichts mit "Feld: ".
      Assert.IsNotNull(RecordConstItem(mAnswer, 'ShapeCount'), mTyped);
      Assert.IsNotNull(RecordConstItem(mAnswer, 'TShape'), mTyped);
      Assert.IsNotNull(RecordConstItem(mAnswer, 'Distance'), mTyped);
      Assert.IsNull(RecordConstItem(mAnswer, 'X'), mTyped);
    finally
      mAnswer.Free;
    end;
  end;
  // Der Parameter-Typ bleibt eine Typstelle.
  mAnswer := FServer.Answer('procedure Local(A: Integer; B: ');
  try
    Assert.IsNotNull(RecordConstItem(mAnswer, 'TShape'));
    Assert.IsNull(RecordConstItem(mAnswer, 'ShapeCount'));
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionRecordConstsTests.ValuePlaceExpectsTheFieldType;
begin
  Assert.AreEqual('TColor', ValueTypeAt(cTypedShape + 'Color: '));
  Assert.AreEqual('TColor', ValueTypeAt(cTypedShape + 'Color:'), 'direkt hinter dem ":"');
  Assert.AreEqual('TColor', ValueTypeAt(cTypedShape + 'Color: cl'));
  Assert.AreEqual('TBorder', ValueTypeAt(cTypedShape + 'Pos: (X: 1; Y: 2); Border: '));
  Assert.AreEqual('Boolean', ValueTypeAt(cTypedShape + 'Visible: '));
  Assert.AreEqual('string', ValueTypeAt(cTypedShape + 'Weight: 1; Name: '));
  Assert.AreEqual('TBorders', ValueTypeAt(cTypedShape + 'Sides: '));
  // Verschachtelt und im Element eines Arrays.
  Assert.AreEqual('Integer', ValueTypeAt(cTypedShape + 'Pos: (X: '));
  Assert.AreEqual('Integer', ValueTypeAt(cTypedCorners + '(X: 1; Y: 2), (X: 3; Y: '));
  Assert.AreEqual('TPoint', ValueTypeAt(cTypedShape + 'Pos: '));
  Assert.AreEqual('Double', ValueTypeAt(cConst + 'Value: TValue = (Kind: 1; AsFloat: '));
  // Keine Wertstelle oder kein Feld dieses Namens.
  Assert.AreEqual('-', ValueTypeAt(cTypedShape + 'Nope: '));
  Assert.AreEqual('-', ValueTypeAt(cTypedShape + 'Weight: 1 + '));
  Assert.AreEqual('-', ValueTypeAt(cTypedShape));
  Assert.AreEqual('-', ValueTypeAt('procedure Local(A: '));
  Assert.AreEqual('-', ValueTypeAt('var' + cBreak + '  A: '));
  Assert.AreEqual('-', ValueTypeAt(cConst + 'N: Integer = (A: '), 'kein Record');
end;

procedure TCompletionRecordConstsTests.ValuePlaceLeadsWithFittingEntries;
var
  mAnswer: TJSONObject;
begin
  Assert.AreEqual('clRed clGreen clBlue', FirstLabels(cTypedShape + 'Color: ', 3));
  Assert.AreEqual('bdNone bdSingle bdDouble', FirstLabels(cTypedShape + 'Color: clRed; Border: ', 3));
  Assert.AreEqual('clGreen', FirstLabels(cTypedShape + 'Color: clG', 1));
  Assert.AreEqual('False True', FirstLabels(cTypedShape + 'Visible: ', 2));
  Assert.AreEqual('True', FirstLabels(cTypedShape + 'Visible: t', 1));
  Assert.AreEqual('False', FirstLabels(cTypedShape + 'Pos: (X: 1; Y: 2); Visible: fa', 1));
  // Integer-Feld: die Einträge mit passendem Typ vorn, dahinter die übrige Liste samt Konstanten.
  mAnswer := FServer.Answer(cTypedShape + 'Weight: ');
  try
    Assert.AreEqual('ShapeCount', (RecordConstItems(mAnswer).Items[0] as TJSONObject).GetValue<string>('label'));
    Assert.IsNotNull(RecordConstItem(mAnswer, 'MaxWeight'));
    Assert.IsNotNull(RecordConstItem(mAnswer, 'DefaultWidth'));
    // Nicht mehr nur Typen wie hinter dem ":" einer Deklaration.
    Assert.IsNotNull(RecordConstItem(mAnswer, 'Area'));
  finally
    mAnswer.Free;
  end;
  // Im Element eines Arrays und im inneren Record ebenso.
  Assert.AreEqual('clRed clGreen clBlue', FirstLabels(cConst + 'Shapes: array[0..1] of TShape = ((Weight: 1), ' +
    '(Color: ', 3));
end;

procedure TCompletionRecordConstsTests.SetValueListsTheElements;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cTypedShape + 'Sides: [');
  try
    Assert.AreEqual('bdNone bdSingle bdDouble', RecordConstLabels(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionRecordConstsTests.TypePlacesStayTypePlaces;
var
  mAnswer: TJSONObject;
  mTyped: string;
begin
  for mTyped in TArray<string>.Create('var' + cBreak + '  A: ', 'procedure Local(A: ',
    'procedure Local(A: Integer; B: ', 'type' + cBreak + '  TBox = record' + cBreak + '    A: Integer;' + cBreak +
    '    B: ', cConst + 'N: ') do
  begin
    mAnswer := FServer.Answer(mTyped);
    try
      Assert.IsNotNull(RecordConstItem(mAnswer, 'TShape'), mTyped);
      Assert.IsNotNull(RecordConstItem(mAnswer, 'TPoint'), mTyped);
      Assert.IsNull(RecordConstItem(mAnswer, 'ShapeCount'), mTyped);
      Assert.IsNull(RecordConstItem(mAnswer, 'Distance'), mTyped);
    finally
      mAnswer.Free;
    end;
  end;
end;

procedure TCompletionRecordConstsTests.ServerAnswerAtTheFieldPlace;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := FServer.Answer(cTypedOrigin);
  try
    Assert.AreEqual('X Y', RecordConstLabels(mAnswer));
    Assert.IsFalse(mAnswer.GetValue<Boolean>('isIncomplete'));
    mItem := RecordConstItems(mAnswer).Items[0] as TJSONObject;
    Assert.AreEqual(cKindField, mItem.GetValue<Integer>('kind'));
    Assert.AreEqual('Integer', mItem.GetValue<string>('detail'));
    Assert.AreEqual('X: ', mItem.GetValue<string>('insertText'));
    Assert.IsNull(mItem.FindValue('textEdit'));
    Assert.IsNull(mItem.FindValue('additionalTextEdits'));
    Assert.IsNull(mItem.FindValue('insertTextFormat'));
    Assert.IsNull(mItem.FindValue('command'));
    Assert.AreEqual('TPoint', mItem.GetValue<string>('data.container'));
    Assert.AreEqual(8, mItem.GetValue<Integer>('data.line'), 'Deklaration in uGeometry');
    Assert.AreEqual(1, mItem.GetValue<Integer>('data.ordinal'));
    Assert.AreEqual(2, (RecordConstItems(mAnswer).Items[1] as TJSONObject).GetValue<Integer>('data.ordinal'));
  finally
    mAnswer.Free;
  end;
  // Nur die Felder: keine Variablen, Typen, Routinen und Schlüsselwörter, auch mit getipptem Buchstaben.
  mAnswer := FServer.Answer(cTypedShape + 'Pos: (X: 1; Y: 2); S');
  try
    Assert.AreEqual('Size Sides Visible', RecordConstLabels(mAnswer));
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer(cTypedShape + cAllOfShape + '; ');
  try
    Assert.AreEqual('', RecordConstLabels(mAnswer), 'alle belegt');
    Assert.IsFalse(mAnswer.GetValue<Boolean>('isIncomplete'));
  finally
    mAnswer.Free;
  end;
  // Vor einem ":" kommt der Eintrag ohne insertText.
  mAnswer := FServer.Answer(cTypedOrigin + 'X|: 1; Y: 2);');
  try
    Assert.AreEqual('X', RecordConstLabels(mAnswer));
    Assert.IsNull((RecordConstItems(mAnswer).Items[0] as TJSONObject).FindValue('insertText'));
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionRecordConstsTests.TriggerCharactersStayWithoutAList;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cTypedOrigin, '(');
  try
    Assert.AreEqual('', RecordConstLabels(mAnswer), 'Auslöser "("');
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer(cTypedOrigin + 'X: 1;', ';');
  try
    Assert.AreEqual('', RecordConstLabels(mAnswer), 'Auslöser ";"');
  finally
    mAnswer.Free;
  end;
  // Dieselben Stellen ohne Auslöser (Strg+Leertaste) bringen die Felder.
  mAnswer := FServer.Answer(cTypedOrigin + 'X: 1;');
  try
    Assert.AreEqual('Y', RecordConstLabels(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

/// <summary>Tabelle mit ACount Records und einem angefangenen am Ende; AEnd ist dessen getippter Teil.</summary>
function LargeTable(ACount: Integer; const AEnd: string): string;
var
  mText: TStringBuilder;
  mIndex: Integer;
begin
  mText := TStringBuilder.Create;
  try
    mText.Append(cConst).AppendFormat('Table: array[0..%d] of TShape = (', [ACount]).Append(cBreak);
    for mIndex := 1 to ACount do
    begin
      mText.AppendFormat('    (Pos: (X: %d; Y: %d); Size: (Width: 10; Height: 20); Color: clRed; Border: bdNone; ' +
        'Sides: [bdSingle]; Visible: True; Name: ''Shape %d''; Weight: %d),', [mIndex, mIndex * 2, mIndex,
        mIndex mod 100]).Append(cBreak);
    end;
    mText.Append('    (').Append(AEnd);
    Result := mText.ToString;
  finally
    mText.Free;
  end;
end;

procedure TCompletionRecordConstsTests.LargeTableStaysFast;
const
  cRecords = 3000;
  cRounds = 3;
var
  mTyped, mType: string;
  mTree, mOther: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
  mWatch: TStopwatch;
  mRound, mTokens: Integer;
  mParse, mFields, mValue: Double;
  mFound, mTypeFound: Boolean;
begin
  mParse := MaxInt;
  mFields := MaxInt;
  mValue := MaxInt;
  // Feldstelle im letzten, angefangenen Record.
  mTyped := LargeTable(cRecords, 'Pos: (X: 1; Y: 2); Color: clRed; ');
  RequestAt(FServer, mTyped, mTree, mResolver, mRequest);
  try
    mTokens := Length(mTree.Tokens);
    for mRound := 1 to cRounds do
    begin
      // Zum Vergleich: einmal zerlegen.
      mWatch := TStopwatch.StartNew;
      mOther := TPascalParser.Parse(mRequest.Text);
      if mWatch.Elapsed.TotalMilliseconds < mParse then
      begin
        mParse := mWatch.Elapsed.TotalMilliseconds;
      end;
      mOther.Free;
      // Der ganze Fall: Stelle erkennen, Typ auflösen, Einträge bauen.
      mWatch := TStopwatch.StartNew;
      mFound := TCompletionRecordConsts.Items(mRequest, mItems);
      if mWatch.Elapsed.TotalMilliseconds < mFields then
      begin
        mFields := mWatch.Elapsed.TotalMilliseconds;
      end;
    end;
  finally
    mRequest.Free;
    mResolver.Free;
    mTree.Free;
  end;
  // Wertstelle an derselben Stelle der Tabelle.
  mTyped := LargeTable(cRecords, 'Pos: (X: 1; Y: 2); Color: ');
  RequestAt(FServer, mTyped, mTree, mResolver, mRequest);
  try
    for mRound := 1 to cRounds do
    begin
      mWatch := TStopwatch.StartNew;
      mTypeFound := TCompletionRecordConsts.ValueType(mResolver, mTree, cShapesFile, mRequest.Position, mType);
      if mWatch.Elapsed.TotalMilliseconds < mValue then
      begin
        mValue := mWatch.Elapsed.TotalMilliseconds;
      end;
    end;
  finally
    mRequest.Free;
    mResolver.Free;
    mTree.Free;
  end;
  if IsConsole then
  begin
    System.Writeln(Format('[recordConst] Tabelle mit %d Records, %d Token: zerlegen %.1f ms, Feldliste %.1f ms, ' +
      'Typ an der Wertstelle %.1f ms (je bester von %d)', [cRecords, mTokens, mParse, mFields, mValue, cRounds]));
  end;
  Assert.IsTrue(mFound);
  Assert.AreEqual('Size Border Sides Visible Name Weight', NamesOf(mItems));
  Assert.IsTrue(mTypeFound);
  Assert.AreEqual('TColor', mType);
  Assert.IsTrue(mFields < 500, Format('Feldliste %.1f ms', [mFields]));
  Assert.IsTrue(mValue < 500, Format('Wertstelle %.1f ms', [mValue]));
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionRecordConstsTests);

end.
