unit dpcc.Common.Lsp.Completion.Contexts.Tests;

// Vervollständigung ohne Typauflösung (#31): Sichtbarkeit, inherited, Typpositionen,
// property read/write, override, Schlüsselwörter (je Stelle: Anweisung, Ausdruck, Klassenkopf, hinter einem
// Routinenkopf, in einer property-Deklaration), Strings und Delphi-13-Operatoren,
// Doku als Klartext. Je Kontext ein positiver und ein negativer Fall.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.Completion;

type
  [TestFixture]
  TLspCompletionContextTests = class
  private
    FIndex: ISymbolIndex;
    FResolver: TNameResolver;
    function ItemsAt(const AText, AMarker: string): TCompletionItems;
    function Names(const AItems: TCompletionItems): string;
    function Has(const AItems: TCompletionItems; const AName: string): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure PrivateFieldOfOtherUnitIsHidden;
    [Test]
    procedure ProtectedOnlyInDescendants;
    [Test]
    procedure InheritedOffersAncestorMethodsOnly;
    [Test]
    procedure ClassAncestorListOffersTypesOnly;
    [Test]
    procedure ColonInDeclarationOffersTypes;
    /// <summary>Cursor mitten in einem Schlüsselwort ("str|ing"): Der Teil links ist das Präfix, die Stelle
    /// bleibt eine Typposition.</summary>
    [Test]
    procedure MidKeywordUsesLeftPartAsPrefix;
    [Test]
    procedure IsNotAndNotInBehave;
    [Test]
    procedure NothingInMultiLineString;
    [Test]
    procedure PropertyReadOffersMatchingGetters;
    [Test]
    procedure PropertyWriteOffersMatchingSetters;
    [Test]
    procedure PropertyOffersAccessorCreation;
    [Test]
    procedure AccessorCreationFollowsSettings;
    [Test]
    procedure OverrideKeywordOffersVirtualMethods;
    [Test]
    procedure KeywordsFitThePlace;
    /// <summary>In Anweisungen procedure und function (anonyme Methoden) auch mitten in einem Ausdruck, goto und
    /// asm nur am Anfang einer Anweisung; Direktiven nie.</summary>
    [Test]
    procedure StatementKeywordsFollowThePosition;
    /// <summary>Direktiven nur direkt hinter einem Routinenkopf: im Klassenrumpf die der Methoden, im interface-Teil
    /// ohne forward, im implementation-Teil mit forward; hinter einem Methodenrumpf TFoo.Bar keine.</summary>
    [Test]
    procedure DirectivesOnlyAfterRoutineHeader;
    /// <summary>Direktiven nach der Art des Typs: record ohne virtual, interface ohne inline, dispinterface nur
    /// dispid; ebenso die Wörter einer property-Deklaration.</summary>
    [Test]
    procedure DirectivesFollowTheType;
    /// <summary>In einer property-Deklaration nur ihre Wörter (read, write, stored, nodefault, implements …), nicht
    /// direkt hinter read und nicht als Typ.</summary>
    [Test]
    procedure PropertyWordsInsideDeclaration;
    /// <summary>"TFoo = class |": sealed und abstract, im Rumpf nicht.</summary>
    [Test]
    procedure ClassHeadOffersSealedAndAbstract;
    /// <summary>Zahl der Schlüsselwörter je Stelle.</summary>
    [Test]
    procedure KeywordCountsPerSpot;
    /// <summary>Hinter einem Routinenkopf, in einer property-Deklaration und im Klassenkopf nur die Wörter der
    /// Stelle: keine Bezeichner, keine Einträge aus nicht eingebundenen Units; hinter read weiter die Felder.
    /// </summary>
    [Test]
    procedure OnlyKeywordsWhereOnlyKeywordsFit;
    [Test]
    procedure DocumentationFollowsClientFormat;
  end;

implementation

uses
  dpcc.Common.Lsp.Completion.Lists,
  System.Generics.Collections,
  System.SysUtils,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.TestSupport,
  dpcc.Common.Lsp.Completion.Declarations,
  dpcc.Common.Lsp.Completion.Details;

const
  HauptFile = 'C:\P\Haupt.pas';
  BasisFile = 'C:\P\Basis.pas';

  UnitBasis =
    'unit Basis;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TBasis = class'#10 +
    '  private'#10 +
    '    FGeheim: Integer;'#10 +
    '  protected'#10 +
    '    procedure Geschuetzt; virtual;'#10 +
    '  public'#10 +
    '    Zaehler: Integer;'#10 +
    '    procedure Oeffentlich; virtual;'#10 +
    '    function Anzahl: Integer;'#10 +
    '  end;'#10 +
    'procedure Rechne;'#10 +
    'implementation'#10 +
    'procedure Rechne;'#10 +
    'begin'#10 +
    'end;'#10 +
    'procedure TBasis.Geschuetzt;'#10 +
    'begin'#10 +
    'end;'#10 +
    'procedure TBasis.Oeffentlich;'#10 +
    'begin'#10 +
    'end;'#10 +
    'function TBasis.Anzahl: Integer;'#10 +
    'begin'#10 +
    '  Result := 0;'#10 +
    'end;'#10 +
    'end.';

  UnitHaupt =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses Basis;'#10 +
    'type'#10 +
    '  TFoo = class(TBasis)'#10 +
    '    Name: string;'#10 +
    '    procedure Bar;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure Frei;'#10 +
    'var'#10 +
    '  Fremd: TBasis;'#10 +
    'begin'#10 +
    '  { Frei }'#10 +
    'end;'#10 +
    'procedure TFoo.Bar;'#10 +
    'var'#10 +
    '  Wert: TBasis;'#10 +
    'begin'#10 +
    '  { Methode }'#10 +
    'end;'#10 +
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

function InMethod(const ACode: string): string;
begin
  Result := StringReplace(UnitHaupt, '  { Methode }', ACode, []);
end;

function InRoutine(const ACode: string): string;
begin
  Result := StringReplace(UnitHaupt, '  { Frei }', ACode, []);
end;

{ TLspCompletionContextTests }

procedure TLspCompletionContextTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitBasis, BasisFile, nil));
  FResolver := TNameResolver.Create(FIndex);
end;

procedure TLspCompletionContextTests.TearDown;
begin
  FResolver.Free;
  FIndex := nil;
end;

function TLspCompletionContextTests.ItemsAt(const AText, AMarker: string): TCompletionItems;
var
  Tree: TSyntaxTree;
begin
  Tree := TPascalParser.Parse(AText);
  try
    Result := TCompletionLists.Collect(FResolver, FIndex, Tree, HauptFile, PositionOf(AText, AMarker),
      TCompletionMatching.Prefix);
  finally
    Tree.Free;
  end;
end;

function TLspCompletionContextTests.Names(const AItems: TCompletionItems): string;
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

function TLspCompletionContextTests.Has(const AItems: TCompletionItems; const AName: string): Boolean;
var
  Item: TCompletionItem;
begin
  Result := False;
  for Item in AItems.Items do
  begin
    if SameText(Item.Name, AName) then
    begin
      Exit(True);
    end;
  end;
end;

procedure TLspCompletionContextTests.PrivateFieldOfOtherUnitIsHidden;
var
  Items: TCompletionItems;
begin
  Items := ItemsAt(InRoutine('  Fremd.'), 'Fremd.');
  Assert.IsTrue(Has(Items, 'Oeffentlich'), Names(Items));
  Assert.IsTrue(Has(Items, 'Zaehler'), Names(Items));
  // private aus einer anderen Unit nie, protected außerhalb von Nachfahren nicht.
  Assert.IsFalse(Has(Items, 'FGeheim'), Names(Items));
  Assert.IsFalse(Has(Items, 'Geschuetzt'), Names(Items));
end;

procedure TLspCompletionContextTests.ProtectedOnlyInDescendants;
var
  Items: TCompletionItems;
begin
  // In einer Methode des Nachfahren ist protected sichtbar, private weiterhin nicht.
  Items := ItemsAt(InMethod('  Self.'), 'Self.');
  Assert.IsTrue(Has(Items, 'Geschuetzt'), Names(Items));
  Assert.IsFalse(Has(Items, 'FGeheim'), Names(Items));
end;

procedure TLspCompletionContextTests.InheritedOffersAncestorMethodsOnly;
var
  Items: TCompletionItems;
begin
  Items := ItemsAt(InMethod('  inherited '), 'inherited ');
  Assert.AreEqual('Geschuetzt Oeffentlich Anzahl', Names(Items));
  Assert.AreEqual(1, Items.Items[0].Depth);
  // Weder lokale Variablen, Felder noch Routinen der Unit; außerhalb einer Methode nichts.
  Assert.IsFalse(Has(Items, 'Wert'), Names(Items));
  Assert.IsFalse(Has(Items, 'Zaehler'), Names(Items));
  Assert.IsFalse(Has(Items, 'Rechne'), Names(Items));
  Assert.AreEqual('', Names(ItemsAt(InRoutine('  inherited '), 'inherited ')));
end;

procedure TLspCompletionContextTests.ClassAncestorListOffersTypesOnly;
var
  Text: string;
  Items: TCompletionItems;
begin
  Text := StringReplace(UnitHaupt, '  TFoo = class(TBasis)', '  TNeu = class('#10'  end;'#10 +
    '  TFoo = class(TBasis)', []);
  Items := ItemsAt(Text, 'TNeu = class(');
  Assert.IsTrue(Has(Items, 'TBasis'), Names(Items));
  Assert.IsTrue(Has(Items, 'TFoo'), Names(Items));
  Assert.IsFalse(Has(Items, 'Rechne'), Names(Items));
  Assert.IsFalse(Has(Items, 'Frei'), Names(Items));
  // Ohne "class(" im Gültigkeitsbereich auch Routinen.
  Items := ItemsAt(InMethod('  Re'), '  Re');
  Assert.IsTrue(Has(Items, 'Rechne'), Names(Items));
end;

procedure TLspCompletionContextTests.ColonInDeclarationOffersTypes;
var
  Text: string;
  Items: TCompletionItems;
begin
  Text := StringReplace(UnitHaupt, '  Wert: TBasis;', '  Wert: ', []);
  Items := ItemsAt(Text, '  Wert: ');
  Assert.IsTrue(Has(Items, 'TBasis'), Names(Items));
  Assert.IsFalse(Has(Items, 'Rechne'), Names(Items));
  Assert.IsFalse(Has(Items, 'Name'), Names(Items));
  // Typ-Schlüsselwörter nur nach ":".
  Text := StringReplace(UnitHaupt, '  Wert: TBasis;', '  Wert: str', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'Wert: str'), 'string'));
  // Inline-Variable in einer Anweisung ebenfalls; case-Marke dagegen nicht.
  Items := ItemsAt(InMethod('  var X: '), 'var X: ');
  Assert.IsTrue(Has(Items, 'TBasis'), Names(Items));
  Assert.IsFalse(Has(Items, 'Wert'), Names(Items));
  Items := ItemsAt(InMethod('  case 1 of 1: '), 'of 1: ');
  Assert.IsTrue(Has(Items, 'Wert'), Names(Items));
end;

procedure TLspCompletionContextTests.MidKeywordUsesLeftPartAsPrefix;
var
  Text: string;
  Items: TCompletionItems;
begin
  // Rückmeldung 21.11.2026 (System.pas, "class function ClassName: str|ing;"): Mitten in "string" lieferte der
  // Server nichts (Kontext none), weil nur Bezeichner mitten im Wort galten.
  // Feld in der Klassendeklaration.
  Items := ItemsAt(UnitHaupt, '    Name: str');
  Assert.IsTrue(Has(Items, 'string'), Names(Items));
  // Rückgabetyp einer Klassenmethode, auch mit nur einem Zeichen links.
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar;'#10'    class function Kennung: string;',
    []);
  Assert.IsTrue(Has(ItemsAt(Text, 'Kennung: str'), 'string'));
  Assert.IsTrue(Has(ItemsAt(Text, 'Kennung: s'), 'string'));
  // Inline-Variable in einer Anweisung.
  Assert.IsTrue(Has(ItemsAt(InMethod('  var X: string;'), 'var X: str'), 'string'));
  // Halbes Schlüsselwort einer Anweisung wie am Wortende.
  Assert.IsTrue(Has(ItemsAt(InMethod('  begin end;'), #10'  beg'), 'begin'));
  // Kommentare bleiben ohne Vorschläge.
  Assert.AreEqual('', Names(ItemsAt(InMethod('  { string }'), '{ str')));
end;

procedure TLspCompletionContextTests.IsNotAndNotInBehave;
var
  Items: TCompletionItems;
begin
  // Delphi 13: "is not" erwartet einen Typ.
  Items := ItemsAt(InMethod('  if Wert is not '), 'is not ');
  Assert.IsTrue(Has(Items, 'TFoo'), Names(Items));
  Assert.IsFalse(Has(Items, 'Wert'), Names(Items));
  Items := ItemsAt(InMethod('  if Wert is '), 'is ');
  Assert.IsTrue(Has(Items, 'TBasis'), Names(Items));
  Assert.IsFalse(Has(Items, 'Rechne'), Names(Items));
  // "not in" erwartet eine Menge: keine Einschränkung auf Typen.
  Items := ItemsAt(InMethod('  if 1 not in '), 'not in ');
  Assert.IsTrue(Has(Items, 'Wert'), Names(Items));
end;

procedure TLspCompletionContextTests.NothingInMultiLineString;
var
  Text: string;
begin
  // Mehrzeiliger String (ab Delphi 12): mitten darin nichts anbieten, dahinter wieder.
  Text := InMethod('  Name := '''''''#10'    We'#10'    ''''''; We');
  Assert.AreEqual('', Names(ItemsAt(Text, '    We')));
  Assert.AreEqual('Wert', Names(ItemsAt(Text, '; We')));
end;

procedure TLspCompletionContextTests.PropertyReadOffersMatchingGetters;
const
  Text =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses Basis;'#10 +
    'type'#10 +
    '  TFoo = class(TBasis)'#10 +
    '  strict private'#10 +
    '    FWert: Integer;'#10 +
    '    FName: string;'#10 +
    '    function GetWert: Integer;'#10 +
    '    function GetItem(I: Integer): string;'#10 +
    '    procedure SetWert(A: Integer);'#10 +
    '  public'#10 +
    '    property Wert: Integer read '#10 +
    '    property Items[I: Integer]: string read '#10 +
    '  end;'#10 +
    'implementation'#10 +
    'end.';
var
  Tree: TSyntaxTree;
  Items: TCompletionItems;
begin
  Tree := TPascalParser.Parse(Text);
  try
    Assert.IsTrue(PropertyAt(LookupOf(FResolver, nil, Tree, Text, nil),
      PositionOf(Text, 'Wert: Integer read '), TCompletionMatching.Prefix, Items));
    // Felder und Funktionen vom Typ Integer, auch geerbte (Zaehler, Anzahl); kein string, kein Setter.
    Assert.AreEqual('FWert GetWert Zaehler Anzahl', Names(Items));
    Assert.IsTrue(PropertyAt(LookupOf(FResolver, nil, Tree, Text, nil),
      PositionOf(Text, 'string read '), TCompletionMatching.Prefix, Items));
    // Dazu „GetItems anlegen“ (#467) oben; ein Feld gibt es zu Indexeigenschaften nicht.
    Assert.AreEqual('GetItems anlegen GetItem', Names(Items));
    // Außerhalb einer property-Zeile kein Kontext.
    Assert.IsFalse(PropertyAt(LookupOf(FResolver, nil, Tree, Text, nil),
      PositionOf(Text, 'FWert: '), TCompletionMatching.Prefix, Items));
  finally
    Tree.Free;
  end;
end;

procedure TLspCompletionContextTests.PropertyWriteOffersMatchingSetters;
const
  Text =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TFoo = class'#10 +
    '  private'#10 +
    '    FWert: Integer;'#10 +
    '    function GetWert: Integer;'#10 +
    '    procedure SetWert(A: Integer);'#10 +
    '    procedure SetName(const A: string);'#10 +
    '  public'#10 +
    '    property Wert: Integer read GetWert write Se'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'end.';
var
  Tree: TSyntaxTree;
  Items: TCompletionItems;
begin
  Tree := TPascalParser.Parse(Text);
  try
    Assert.IsTrue(PropertyAt(LookupOf(FResolver, nil, Tree, Text, nil),
      PositionOf(Text, 'write Se'), TCompletionMatching.Prefix, Items));
    Assert.AreEqual('SetWert', Names(Items));
  finally
    Tree.Free;
  end;
end;

const
  UnitEigenschaft =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TFoo = class'#10 +
    '  private'#10 +
    '    FName: string;'#10 +
    '  public'#10 +
    '    property Caption: string read Ca'#10 +
    '    property Titel: string read FName write '#10 +
    '  end;'#10 +
    'implementation'#10 +
    'end.';

/// <summary>Einträge nach "read Ca" bzw. "write " in UnitEigenschaft mit ASettings.</summary>
function AccessorItemsAt(AResolver: TNameResolver; const AMarker: string;
  const ASettings: TCompletionSettings): TCompletionItems;
var
  Request: TCompletionRequest;
  Tree: TSyntaxTree;
  Lines: TArray<string>;
  Line: Integer;
  Position: TTextPosition;
begin
  Lines := string(UnitEigenschaft).Split([#10]);
  Position := TTextPosition.Create(0, 0);
  for Line := 0 to High(Lines) do
  begin
    if Pos(AMarker, Lines[Line]) > 0 then
    begin
      Position := TTextPosition.Create(Line, Pos(AMarker, Lines[Line]) - 1 + Length(AMarker));
    end;
  end;
  Tree := TPascalParser.Parse(UnitEigenschaft);
  Request := TCompletionRequest.Create(UnitEigenschaft, HauptFile, Position);
  try
    Request.Tree := Tree;
    Request.Resolver := AResolver;
    Request.Matching := TCompletionMatching.Prefix;
    Request.Settings := ASettings;
    Assert.IsTrue(TCompletionDeclarations.PropertyItems(Request, Result));
  finally
    Request.Free;
    Tree.Free;
  end;
end;

procedure TLspCompletionContextTests.PropertyOffersAccessorCreation;
var
  Items: TCompletionItems;
  Item: TCompletionItem;
  Edit: TTextEdit;
  Inserted: string;
begin
  // #467: Nach "read Ca" stehen „Feld FCaption anlegen“ und „GetCaption anlegen“ oben.
  Items := AccessorItemsAt(FResolver, 'read Ca', TCompletionSettings.Default);
  Assert.AreEqual('Feld FCaption anlegen GetCaption anlegen', Names(Items));
  Item := Items.Items[0];
  Assert.AreEqual('create', Item.Action);
  Assert.IsTrue(Item.Pinned);
  Assert.AreEqual('FCaption: string;', Item.Detail);
  // "Ca" wird zu "FCaption"; das Feld kommt hinter FName.
  Assert.IsTrue(Item.HasTextEdit);
  Assert.AreEqual('FCaption', Item.TextEdit.NewText);
  Assert.AreEqual(Integer(7), Item.TextEdit.Range.StartPos.Line);
  Assert.AreEqual(Integer(34), Item.TextEdit.Range.StartPos.Character);
  Assert.AreEqual(Integer(36), Item.TextEdit.Range.EndPos.Character);
  Assert.AreEqual(Integer(1), Integer(Length(Item.AdditionalEdits)));
  Assert.AreEqual(#10'    FCaption: string;', Item.AdditionalEdits[0].NewText);
  // Der Getter hat Deklaration und Rumpf.
  Inserted := '';
  for Edit in Items.Items[1].AdditionalEdits do
  begin
    Inserted := Inserted + Edit.NewText;
  end;
  Assert.Contains(Inserted, 'function GetCaption: string;');
  Assert.Contains(Inserted, 'function TFoo.GetCaption: string;');
  // Nach "write " ohne Feld FTitel: „Feld FTitel anlegen“, „SetTitel anlegen“ legt das Feld mit an; danach das
  // vorhandene Feld FName.
  Items := AccessorItemsAt(FResolver, 'FName write ', TCompletionSettings.Default);
  Assert.AreEqual('Feld FTitel anlegen SetTitel anlegen FName', Names(Items));
  Assert.AreEqual('procedure SetTitel(const Value: string); + FTitel: string;', Items.Items[1].Detail);
end;

procedure TLspCompletionContextTests.AccessorCreationFollowsSettings;
var
  Settings: TCompletionSettings;
  Items: TCompletionItems;
  Edit: TTextEdit;
  Inserted: string;
begin
  Settings := TCompletionSettings.Default;
  Settings.AccessorSection := TCompletionAccessorSection.Protected;
  Items := AccessorItemsAt(FResolver, 'read Ca', Settings);
  Inserted := '';
  for Edit in Items.Items[1].AdditionalEdits do
  begin
    Inserted := Inserted + Edit.NewText;
  end;
  // Kein protected vor der Eigenschaft: eigener Abschnitt, danach weiter public.
  Assert.Contains(Inserted, '  protected'#10'    function GetCaption: string;'#10'  public'#10);
  // Abgeschaltet: nur vorhandene Mitglieder.
  Settings.CreateAccessors := False;
  Items := AccessorItemsAt(FResolver, 'read Ca', Settings);
  Assert.AreEqual('', Names(Items));
end;

procedure TLspCompletionContextTests.OverrideKeywordOffersVirtualMethods;
const
  Text =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses Basis;'#10 +
    'type'#10 +
    '  TFoo = class(TBasis)'#10 +
    '  public'#10 +
    '    override '#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure Frei;'#10 +
    'begin'#10 +
    '  override '#10 +
    'end;'#10 +
    'end.';
var
  Tree: TSyntaxTree;
  Items: TCompletionItems;
begin
  Tree := TPascalParser.Parse(Text);
  try
    Assert.IsTrue(OverrideAt(LookupOf(FResolver, nil, Tree, Text,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := UnitBasis;
        Result := SameText(AFileName, BasisFile);
      end),
      PositionOf(Text, '    override '), Items));
    Assert.AreEqual('Geschuetzt Oeffentlich', Names(Items));
    Assert.IsTrue(Items.Items[1].HasTextEdit);
    Assert.AreEqual('procedure Oeffentlich; override;', Items.Items[1].TextEdit.NewText);
    Assert.AreEqual(4, Items.Items[1].TextEdit.Range.StartPos.Character);
    Assert.AreEqual('override Oeffentlich', Items.Items[1].FilterText);
    // In einem Routinenrumpf kein Override-Kontext.
    Assert.IsFalse(OverrideAt(LookupOf(FResolver, nil, Tree, Text, nil),
      PositionOf(Text,
      'begin'#10'  override '), Items));
  finally
    Tree.Free;
  end;
end;

procedure TLspCompletionContextTests.KeywordsFitThePlace;
var
  Text: string;
begin
  // Anweisung.
  Assert.IsTrue(Has(ItemsAt(InMethod('  beg'), '  beg'), 'begin'));
  Assert.IsTrue(Has(ItemsAt(InMethod('  tr'), '  tr'), 'try'));
  Assert.IsFalse(Has(ItemsAt(InMethod('  prop'), '  prop'), 'property'));
  // Klassenrumpf.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    prop', []);
  Assert.IsTrue(Has(ItemsAt(Text, '    prop'), 'property'));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    tr', []);
  Assert.IsFalse(Has(ItemsAt(Text, '    tr'), 'try'));
  // Deklarationsteil.
  Text := StringReplace(UnitHaupt, 'procedure Frei;', 'proc'#10'procedure Frei;', []);
  Assert.IsTrue(Has(ItemsAt(Text, #10'proc'), 'procedure'));
  Text := StringReplace(UnitHaupt, 'procedure Frei;', 'tr'#10'procedure Frei;', []);
  Assert.IsFalse(Has(ItemsAt(Text, #10'tr'), 'try'));
  // Ohne Eingabe keine Schlüsselwörter.
  Assert.IsFalse(Has(ItemsAt(InMethod('  '), #10'begin'#10'  '), 'begin'));
end;

procedure TLspCompletionContextTests.StatementKeywordsFollowThePosition;
var
  Items: TCompletionItems;
begin
  // Am Anfang einer Anweisung: goto und asm, auch nach then.
  Assert.IsTrue(Has(ItemsAt(InMethod('  go'), '  go'), 'goto'));
  Items := ItemsAt(InMethod('  if Wert = nil then a'), 'then a');
  Assert.IsTrue(Has(Items, 'asm'), Names(Items));
  Assert.IsTrue(Has(Items, 'and'), Names(Items));
  // Mitten in einem Ausdruck weder goto noch asm, aber procedure und function für anonyme Methoden.
  Assert.IsFalse(Has(ItemsAt(InMethod('  Wert := go'), ':= go'), 'goto'));
  Items := ItemsAt(InMethod('  Wert := a'), ':= a');
  Assert.IsFalse(Has(Items, 'asm'), Names(Items));
  Assert.IsTrue(Has(Items, 'and'), Names(Items));
  Assert.IsTrue(Has(ItemsAt(InMethod('  Wert := fu'), ':= fu'), 'function'));
  Assert.IsTrue(Has(ItemsAt(InMethod('  Frei(pro'), 'Frei(pro'), 'procedure'));
  // Direktiven nie in einer Anweisung, auch nicht hinter einem Aufruf mit ";".
  Assert.IsFalse(Has(ItemsAt(InMethod('  Frei; ov'), 'Frei; ov'), 'overload'));
  Assert.IsFalse(Has(ItemsAt(InMethod('  Frei; vi'), 'Frei; vi'), 'virtual'));
end;

procedure TLspCompletionContextTests.DirectivesOnlyAfterRoutineHeader;
var
  Text: string;
  Items: TCompletionItems;
begin
  // Klassenrumpf hinter einem Methodenkopf, auch hinter weiteren Direktiven.
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar; vi', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'Bar; vi'), 'virtual'));
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar; virtual; ab', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'virtual; ab'), 'abstract'));
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    function Zahl(A: Integer): string; ov', []);
  Items := ItemsAt(Text, 'string; ov');
  Assert.IsTrue(Has(Items, 'overload'), Names(Items));
  Assert.IsTrue(Has(Items, 'override'), Names(Items));
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar; st', []);
  Items := ItemsAt(Text, 'Bar; st');
  Assert.IsTrue(Has(Items, 'stdcall'), Names(Items));
  Assert.IsTrue(Has(Items, 'static'), Names(Items));
  // Dort kann auch das nächste Mitglied beginnen.
  Assert.IsTrue(Has(Items, 'strict'), Names(Items));
  // Keine Direktiven von Routinen außerhalb von Typen im Klassenrumpf.
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar; fo', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'Bar; fo'), 'forward'));
  // Nicht am Anfang eines Mitglieds (override bleibt dort für #443) und nicht hinter einem Feld.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    vi', []);
  Assert.IsFalse(Has(ItemsAt(Text, '    vi'), 'virtual'));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    ov', []);
  Items := ItemsAt(Text, '    ov');
  Assert.IsTrue(Has(Items, 'override'), Names(Items));
  Assert.IsFalse(Has(Items, 'overload'), Names(Items));
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar;'#10'    Feld: Integer; vi', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'Integer; vi'), 'virtual'));
  // interface-Teil: external, aber kein forward.
  Text := StringReplace(UnitHaupt, 'implementation', 'procedure Global; ex'#10'implementation', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'Global; ex'), 'external'));
  Text := StringReplace(UnitHaupt, 'implementation', 'procedure Global; fo'#10'implementation', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'Global; fo'), 'forward'));
  // implementation-Teil: auch forward; keine Direktiven der Methoden.
  Text := StringReplace(UnitHaupt, 'procedure Frei;', 'procedure Hilfe; fo'#10'procedure Frei;', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'Hilfe; fo'), 'forward'));
  Text := StringReplace(UnitHaupt, 'procedure Frei;', 'procedure Hilfe; vi'#10'procedure Frei;', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'Hilfe; vi'), 'virtual'));
  // Methodenrumpf TFoo.Bar: Die Direktiven stehen in der Klassendeklaration.
  Text := StringReplace(UnitHaupt, 'procedure TFoo.Bar;', 'procedure TFoo.Bar; ov', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'TFoo.Bar; ov'), 'overload'));
  // Prozedurtyp ohne Namen: keine Direktiven der Routinen.
  Text := StringReplace(UnitHaupt, '  TFoo = class(TBasis)', '  TProc = procedure(A: Integer); ov'#10 +
    '  TFoo = class(TBasis)', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'Integer); ov'), 'overload'));
end;

const
  UnitTypen =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TRec = record'#10 +
    '    FWert: Integer;'#10 +
    '    procedure Tu;'#10 +
    '    property Wert: Integer read FWert '#10 +
    '  end;'#10 +
    '  IFoo = interface'#10 +
    '    procedure Mach;'#10 +
    '  end;'#10 +
    '  IDisp = dispinterface'#10 +
    '    procedure Ruf;'#10 +
    '    property Zahl: Integer '#10 +
    '  end;'#10 +
    'implementation'#10 +
    'end.';

procedure TLspCompletionContextTests.DirectivesFollowTheType;
var
  Items: TCompletionItems;
begin
  // Ohne Eingabe, damit der Rest der Zeile die Deklaration nicht stört.
  CompletionKeywordsWithoutPrefix := True;
  try
    // record: static und inline, aber nicht virtual; danach auch das nächste Mitglied.
    Items := ItemsAt(UnitTypen, 'procedure Tu;');
    Assert.IsTrue(Has(Items, 'static'), Names(Items));
    Assert.IsTrue(Has(Items, 'inline'), Names(Items));
    Assert.IsTrue(Has(Items, 'property'), Names(Items));
    Assert.IsFalse(Has(Items, 'virtual'), Names(Items));
    // interface: Aufrufkonventionen und overload, nicht inline.
    Items := ItemsAt(UnitTypen, 'procedure Mach;');
    Assert.IsTrue(Has(Items, 'stdcall'), Names(Items));
    Assert.IsTrue(Has(Items, 'overload'), Names(Items));
    Assert.IsFalse(Has(Items, 'inline'), Names(Items));
    Assert.IsFalse(Has(Items, 'abstract'), Names(Items));
    // dispinterface: nur dispid.
    Items := ItemsAt(UnitTypen, 'procedure Ruf;');
    Assert.IsTrue(Has(Items, 'dispid'), Names(Items));
    Assert.IsFalse(Has(Items, 'stdcall'), Names(Items));
    // property im record: read, write, index, default; stored und implements nur in Klassen.
    Items := ItemsAt(UnitTypen, 'read FWert ');
    Assert.IsTrue(Has(Items, 'write'), Names(Items));
    Assert.IsFalse(Has(Items, 'stored'), Names(Items));
    Assert.IsFalse(Has(Items, 'procedure'), Names(Items));
    // property im dispinterface: readonly, writeonly, dispid.
    Items := ItemsAt(UnitTypen, 'Zahl: Integer ');
    Assert.IsTrue(Has(Items, 'readonly'), Names(Items));
    Assert.IsFalse(Has(Items, 'read'), Names(Items));
  finally
    CompletionKeywordsWithoutPrefix := False;
  end;
end;

procedure TLspCompletionContextTests.PropertyWordsInsideDeclaration;
var
  Text: string;
  Items: TCompletionItems;
begin
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: string re', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'string re'), 'read'));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: string read FTitel st', []);
  Items := ItemsAt(Text, 'FTitel st');
  Assert.IsTrue(Has(Items, 'stored'), Names(Items));
  // Kein Wort des Klassenrumpfs mitten in der Deklaration.
  Assert.IsFalse(Has(Items, 'strict'), Names(Items));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: string read FTitel no', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'FTitel no'), 'nodefault'));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: string read FTitel im', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'FTitel im'), 'implements'));
  // Direkt hinter read folgt ein Name.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: string read im', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'read im'), 'implements'));
  // Nach ":" ein Typ.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    property Titel: st', []);
  Items := ItemsAt(Text, 'Titel: st');
  Assert.IsTrue(Has(Items, 'string'), Names(Items));
  Assert.IsFalse(Has(Items, 'stored'), Names(Items));
  // Außerhalb einer property-Deklaration nicht.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    st', []);
  Items := ItemsAt(Text, '    st');
  Assert.IsTrue(Has(Items, 'strict'), Names(Items));
  Assert.IsFalse(Has(Items, 'stored'), Names(Items));
  Assert.IsFalse(Has(ItemsAt(InMethod('  st'), '  st'), 'stored'));
end;

procedure TLspCompletionContextTests.ClassHeadOffersSealedAndAbstract;
var
  Text: string;
begin
  Text := StringReplace(UnitHaupt, '  TFoo = class(TBasis)', '  TNeu = class se'#10'  end;'#10 +
    '  TFoo = class(TBasis)', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'class se'), 'sealed'));
  Text := StringReplace(UnitHaupt, '  TFoo = class(TBasis)', '  TNeu = class ab'#10'  end;'#10 +
    '  TFoo = class(TBasis)', []);
  Assert.IsTrue(Has(ItemsAt(Text, 'class ab'), 'abstract'));
  // Im Rumpf und vor "class procedure" nicht.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    se', []);
  Assert.IsFalse(Has(ItemsAt(Text, '    se'), 'sealed'));
  Text := StringReplace(UnitHaupt, '    Name: string;', '    class ab', []);
  Assert.IsFalse(Has(ItemsAt(Text, 'class ab'), 'abstract'));
end;

procedure TLspCompletionContextTests.KeywordCountsPerSpot;

  function CountOf(APlace: TCompletionPlace; ASpot: TCompletionSpot): Integer;
  begin
    Result := Integer(Length(TCompletionContexts.Keywords(APlace, ASpot)));
  end;

begin
  // Anweisung: mitten in einem Ausdruck 37 (mit procedure und function), am Anfang 39 (dazu goto und asm).
  Assert.AreEqual(37, CountOf(TCompletionPlace.Statement, TCompletionSpot.Plain), 'Ausdruck');
  Assert.AreEqual(37, Integer(Length(TCompletionContexts.Keywords(TCompletionPlace.Statement))), 'ohne Spot');
  Assert.AreEqual(39, CountOf(TCompletionPlace.Statement, TCompletionSpot.StatementStart), 'Anweisung');
  // Deklaration: 19; hinter einem Routinenkopf im interface-Teil 32, im implementation-Teil 34.
  Assert.AreEqual(19, CountOf(TCompletionPlace.Declaration, TCompletionSpot.Plain), 'Deklaration');
  Assert.AreEqual(32, CountOf(TCompletionPlace.Declaration, TCompletionSpot.InterfaceRoutine), 'interface-Teil');
  Assert.AreEqual(34, CountOf(TCompletionPlace.Declaration, TCompletionSpot.Routine), 'implementation-Teil');
  // Klassenrumpf: 17, Klassenkopf 19, hinter einem Methodenkopf 35 (record 29, interface 27, dispinterface 18).
  Assert.AreEqual(17, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.Plain), 'Klassenrumpf');
  Assert.AreEqual(19, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.ClassHead), 'Klassenkopf');
  Assert.AreEqual(35, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.ClassMethod), 'Methode');
  Assert.AreEqual(29, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.RecordMethod), 'record');
  Assert.AreEqual(27, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.InterfaceMethod), 'interface');
  Assert.AreEqual(18, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.DispMethod), 'dispinterface');
  // property-Deklaration: nur ihre Wörter.
  Assert.AreEqual(7, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.ClassProperty), 'property');
  Assert.AreEqual(4, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.OtherProperty), 'property im record');
  Assert.AreEqual(3, CountOf(TCompletionPlace.ClassBody, TCompletionSpot.DispProperty), 'property im dispinterface');
end;

procedure TLspCompletionContextTests.OnlyKeywordsWhereOnlyKeywordsFit;

  /// <summary>Nur Schlüsselwörter (kind 14) ohne uses-Eintrag?</summary>
  function OnlyWords(const AItems: TCompletionItems): Boolean;
  var
    mItem: TCompletionItem;
  begin
    Result := Length(AItems.Items) > 0;
    for mItem in AItems.Items do
    begin
      if (mItem.Kind <> 14) or (Length(mItem.AdditionalEdits) > 0) then
      begin
        Exit(False);
      end;
    end;
  end;

var
  Text: string;
  Items: TCompletionItems;
begin
  // Nicht eingebunden: Namen, die mit den getippten Anfängen beginnen.
  FIndex.AddUnit(TIndexExtractor.ExtractText('unit Fremdteil;'#10'interface'#10'const'#10'  overFremd = 1;'#10 +
    '  readFremd = 2;'#10'  sealFremd = 3;'#10'  forFremd = 4;'#10'implementation'#10'end.', 'C:\P\Fremdteil.pas',
    nil));
  // Gegenprobe: In einer Anweisung kommen die Importe.
  Items := ItemsAt(InMethod('  ov'), '  ov');
  Assert.IsTrue(Has(Items, 'overFremd'), Names(Items));
  // Hinter einem Methodenkopf: overload und override, sonst nichts.
  Text := StringReplace(UnitHaupt, '    procedure Bar;', '    procedure Bar; ov', []);
  Items := ItemsAt(Text, 'Bar; ov');
  Assert.IsTrue(Has(Items, 'overload'), Names(Items));
  Assert.IsTrue(Has(Items, 'override'), Names(Items));
  Assert.IsFalse(Has(Items, 'overFremd'), Names(Items));
  Assert.IsTrue(OnlyWords(Items), Names(Items));
  // Im implementation-Teil hinter einem Routinenkopf: forward, kein Import.
  Text := StringReplace(UnitHaupt, 'procedure Frei;', 'procedure Hilfe; fo'#10'procedure Frei;', []);
  Items := ItemsAt(Text, 'Hilfe; fo');
  Assert.IsTrue(Has(Items, 'forward'), Names(Items));
  Assert.IsFalse(Has(Items, 'forFremd'), Names(Items));
  Assert.IsTrue(OnlyWords(Items), Names(Items));
  // In der property-Deklaration an der Stelle eines ihrer Wörter: read, aber kein Import und kein Bezeichner.
  Text := StringReplace(UnitHaupt, '    Name: string;', '    Name: string;'#10'    property Titel: string re', []);
  Items := ItemsAt(Text, 'Titel: string re');
  Assert.IsTrue(Has(Items, 'read'), Names(Items));
  Assert.IsFalse(Has(Items, 'readFremd'), Names(Items));
  Assert.IsTrue(OnlyWords(Items), Names(Items));
  // Hinter read sind Bezeichner gültig und kommen weiter (hier ein Name aus der eingebundenen Unit).
  Text := StringReplace(UnitHaupt, '    Name: string;', '    Name: string;'#10'    property Titel: string read TB',
    []);
  Items := ItemsAt(Text, 'string read TB');
  Assert.IsTrue(Has(Items, 'TBasis'), Names(Items));
  // Klassenkopf: sealed, kein Import.
  Text := StringReplace(UnitHaupt, '  TFoo = class(TBasis)', '  TNeu = class se'#10'  end;'#10 +
    '  TFoo = class(TBasis)', []);
  Items := ItemsAt(Text, 'class se');
  Assert.IsTrue(Has(Items, 'sealed'), Names(Items));
  Assert.IsFalse(Has(Items, 'sealFremd'), Names(Items));
  Assert.IsTrue(OnlyWords(Items), Names(Items));
end;

procedure TLspCompletionContextTests.DocumentationFollowsClientFormat;
var
  Params, Details: TJSONObject;
  Documentation: TJSONValue;
begin
  Params := TJSONObject.ParseJSONValue('{"capabilities":{"textDocument":{"completion":{"completionItem":' +
    '{"documentationFormat":["plaintext"]}}}}}') as TJSONObject;
  try
    Assert.IsFalse(TCompletionDetails.ClientPrefersMarkdown(Params), 'plaintext');
  finally
    Params.Free;
  end;
  Params := TJSONObject.ParseJSONValue('{"capabilities":{"textDocument":{"completion":{"completionItem":' +
    '{"documentationFormat":["markdown","plaintext"]}}}}}') as TJSONObject;
  try
    Assert.IsTrue(TCompletionDetails.ClientPrefersMarkdown(Params), 'markdown');
  finally
    Params.Free;
  end;
  Assert.IsFalse(TCompletionDetails.ClientPrefersMarkdown(nil));
  Details := TJSONObject.Create;
  try
    Details.AddPair('summary', 'Kurz');
    Details.AddPair('documentationText', 'Kurz'#10'Mehr Text');
    Details.AddPair('documentationMarkdown', '**Kurz**');
    // Klartext: ganzer Text als String.
    Documentation := TCompletionDetails.ResolveDocumentation(Details, False);
    try
      Assert.IsTrue(Documentation is TJSONString, 'Klartext als String');
      Assert.AreEqual('Kurz'#10'Mehr Text', Documentation.Value);
    finally
      Documentation.Free;
    end;
    // Markdown: MarkupContent.
    Documentation := TCompletionDetails.ResolveDocumentation(Details, True);
    try
      Assert.AreEqual('markdown', (Documentation as TJSONObject).GetValue<string>('kind'));
      Assert.AreEqual('**Kurz**', (Documentation as TJSONObject).GetValue<string>('value'));
    finally
      Documentation.Free;
    end;
  finally
    Details.Free;
  end;
  Assert.IsNull(TCompletionDetails.ResolveDocumentation(nil, False));
end;

initialization
  TDUnitX.RegisterTestFixture(TLspCompletionContextTests);

end.
