unit dpcc.Common.Lsp.Completion.Proposals.Tests;

// Tests der Vervollständigung für Vorschläge, die Code erzeugen.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TestSupport,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.Completion;

type
  /// <summary>Vorschläge, die Code erzeugen: Überschreiben, Ereignisse, case-Zweige, Felder, Deklarationen, Formularkomponenten.</summary>
  [TestFixture]
  TLspCompletionProposalTests = class(TLspCompletionTestCase)
  private
    /// <summary>T2: Erwarteter Typ an ALine im Rumpf einer Funktion mit Ergebnis Boolean; jeder Name aus AFit ist
    /// passend, keiner aus ANotFit; passende stehen vorn, in Bedingungen ohne Umwandlungseinträge.</summary>
    procedure CheckExpected(const ALine, AExpected, AFit, ANotFit: string);
    /// <summary>OverrideItems in TLogList = class(TBasisListe) aus cKindsBasis; ALine ist die Zeile bis zum Cursor.
    /// Der Aufrufer trägt cKindsBasis vorher in den Index ein.</summary>
    function OverridesAt(const ALine: string): TCompletionItems;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Test]
    procedure OffersOverridesWithDeclarationAndBody;
    /// <summary>Nach "destructor " der virtuelle Destruktor: "Destroy; override;", Rumpf mit inherited; am Ende.
    /// Nach "override De" wird die Zeile zu "destructor Destroy; override;".</summary>
    [Test]
    procedure OffersTheVirtualDestructorToOverride;
    /// <summary>Nach "constructor " nur der virtuelle Konstruktor samt Parametern; der Rumpf ruft
    /// "inherited Create(AOwner, AName);", der Standardwert bleibt in der Deklaration.</summary>
    [Test]
    procedure OffersTheVirtualConstructorWithParameters;
    /// <summary>"procedure " und "function " bringen weder Konstruktor noch Destruktor; ohne Getipptes in der
    /// Reihenfolge der Deklaration, nach "override " alle Arten.</summary>
    [Test]
    procedure OverrideListsKeepTheirKindAndOrder;
    /// <summary>Mit getipptem Anfang nur passende Namen, Präfix-Treffer vor Teilwort ("Ch": Changed vor Recheck).
    /// </summary>
    [Test]
    procedure OverrideListFollowsTheTypedName;
    /// <summary>Abstrakte Funktion: Rumpf ohne inherited und ohne Result.</summary>
    [Test]
    procedure AbstractFunctionGetsABodyWithoutInherited;
    [Test]
    procedure OffersMatchingHandlersAndNewMethodForEvents;
    /// <summary>L4: Nach "FLog := " mit einer Methodenreferenz ohne Ergebnis und ohne "of object" (und nach
    /// "FDone := " mit "reference to procedure;") scheiterte die Anfrage an ERegularExpressionError (Index out of
    /// bounds): optionale Gruppen am Ende des Musters fehlen in TMatch.Groups. Generische Typen (TProc&lt;T&gt;)
    /// bekommen ihre Typargumente.</summary>
    [Test]
    procedure EventsWithMethodReferences;
    /// <summary>S9: Für Ereignisse des Formulars, Datenmoduls oder Frames selbst heißt die neue Methode wie in
    /// Delphi FormClick, DataModuleCreate bzw. FrameResize (auch nach "Self."), mit Zähler, wenn es den Namen schon
    /// gibt; eine passende Methode mit diesem Namen steht vor den übrigen, nil vor der neuen Methode.</summary>
    [Test]
    procedure EventsOfTheDesignerRootAreNamedLikeDelphi;
    [Test]
    procedure OffersEnumValuesAndSetValues;
    [Test]
    procedure OffersMissingCaseBranches;
    [Test]
    procedure OffersMissingInterfaceMethods;
    [Test]
    procedure OffersFormComponentsByNameAndType;
    /// <summary>#882: Formular-Komponenten auch über Kürzel und Teilwort, mit dem getippten Wort als filterText.</summary>
    [Test]
    procedure OffersFormComponentsFuzzyWithFilterText;
    /// <summary>#882: Anfang vor Kürzel vor Teilwort auch in der Punktzahl des Servers (Kürzen auf MaxItems).</summary>
    [Test]
    procedure MatchScoreRanksAbbreviationBeforeSubstring;
    [Test]
    procedure CastsSenderToAssignedComponents;
    [Test]
    procedure OffersDataFieldNames;
    [Test]
    procedure OffersGenericInterfaceMethods;
    [Test]
    procedure GroupsByExpectedType;
    /// <summary>T2: Nach if, while, until, not, and, or (auch im if-Ausdruck) ist Boolean erwartet; True, False und
    /// boolesche Mitglieder passen. and bei Ganzzahlen und nach einem Vergleich nicht.</summary>
    [Test]
    procedure ExpectsBooleanInConditions;
    /// <summary>T2: Exit(…) erwartet den Rückgabetyp der umgebenden Funktion.</summary>
    [Test]
    procedure ExpectsResultTypeInExit;
    /// <summary>T2: Elementtyp in Mengen- und Array-Konstruktoren, Menge nach "in", Indextyp in "A[".
    /// Überladungen mit verschiedenen Parametertypen: kein erwarteter Typ.</summary>
    [Test]
    procedure ExpectsElementAndIndexTypes;
    /// <summary>T2: for … to, Rechenzeichen und Größenvergleich erwarten den Typ der Laufvariablen bzw. des linken
    /// Operanden.</summary>
    [Test]
    procedure ExpectsTypeAfterLoopsAndOperators;
    /// <summary>Collect mit vom Aufrufer gepinntem Baum liefert dasselbe.</summary>
    [Test]
    procedure CollectWithOuterPinSameItems;
    /// <summary>Jede Vorfahren-Unit wird einmal gelesen, nicht je Kandidat.</summary>
    [Test]
    procedure OverrideItemsReadsEachFileOnce;
    /// <summary>Außerhalb von Routinen wird das Formular gar nicht gelesen.</summary>
    [Test]
    procedure ComponentItemsOutsideRoutineDoesNotReadForm;
    /// <summary>Die zweite Anfrage nutzt den Auszug der Formulardatei; nach einer Änderung
    /// der Datei wird neu gelesen.</summary>
    [Test]
    procedure ComponentItemsSecondRequestUsesCache;
    /// <summary>Kopf der Methode aus dem Baum, auch weiter oben als die Zeilensuche reichte,
    /// und nicht der einer lokalen Prozedur.</summary>
    [Test]
    procedure SenderItemsFindsHeaderFarAboveAndSkipsLocalRoutines;
    /// <summary>Eingebaute Typen werden nicht im Index gesucht (kein gleichnamiger Fremdtyp).</summary>
    [Test]
    procedure BuiltinTypeNotShadowedByIndexEnum;
    /// <summary>#456: Helper aus nicht eingebundenen Units nach den eigenen Mitgliedern, mit Kennzeichen und
    /// uses-Eintrag; eingebunden ohne uses-Eintrag.</summary>
    [Test]
    procedure HelpersFromOtherUnitsBringTheirUses;
  end;

implementation

uses
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.Completion.Lists,
  System.SysUtils,
  System.IOUtils,
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Details,
  dpcc.Common.Lsp.Completion.Values;

procedure TLspCompletionProposalTests.WarmUpFirstUse;
begin
  Setup;
  try
    ComponentItemsSecondRequestUsesCache;
  finally
    TearDown;
  end;
end;
procedure TLspCompletionProposalTests.Setup;
begin
  Prepare;
end;
procedure TLspCompletionProposalTests.TearDown;
begin
  Release;
end;
procedure TLspCompletionProposalTests.HelpersFromOtherUnitsBringTheirUses;
const
  UnitHilfen = 'unit Hilfen;'#10'interface'#10'uses Werkzeug;'#10'type'#10 +
    '  TBasisHelper = class helper for TBasis'#10'  public'#10'    procedure Hilfe;'#10'  end;'#10 +
    '  TTextHelper = record helper for string'#10'  public'#10'    function Laenge: Integer;'#10 +
    '  private'#10'    procedure Intern;'#10'  end;'#10'implementation'#10'end.';
var
  Text: string;
  Items: TCompletionItems;
  Item: TCompletionItem;
  Found: Boolean;
  Details: TJSONObject;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitHilfen, 'C:\P\Hilfen.pas', nil));
  // Detailpanel: „TTextHelper · Hilfen“ (Zeile 10: function Laenge).
  Details := TCompletionDetails.Details(FIndex, 'C:\P\Hilfen.pas', UnitHilfen, TTextPosition.Create(10, 13));
  try
    Assert.AreEqual('TTextHelper', Details.GetValue<string>('container'));
    // TJSONBool.Create(True) ist kein TJSONTrue; erst der Parser erzeugt diese Klasse.
    Assert.IsTrue((Details.GetValue('helper') is TJSONBool) and TJSONBool(Details.GetValue('helper')).AsBoolean,
      Details.ToJSON);
  finally
    Details.Free;
  end;
  Text := WithCode('  Wert.');
  Items := ItemsAt(Text, 'Wert.');
  // Eigene und geerbte Mitglieder zuerst, der Helper des Vorfahren dahinter.
  Assert.AreEqual('Name Bar Zaehler Melde Hilfe', Names(Items));
  Found := False;
  for Item in Items.Items do
  begin
    if Item.Name = 'Hilfe' then
    begin
      Found := True;
      Assert.IsTrue(Item.IsHelper);
      Assert.AreEqual(1, Item.Depth);
      Assert.AreEqual('Hilfen (uses ergänzen)', Item.Detail);
      Assert.AreEqual(1, Integer(Length(Item.AdditionalEdits)));
      // Verwendung im implementation-Teil: dort ein neuer uses-Abschnitt.
      Assert.IsTrue(Item.AdditionalEdits[0].NewText.Contains('Hilfen'), Item.AdditionalEdits[0].NewText);
    end;
  end;
  Assert.IsTrue(Found);
  // Eingebauter Typ: nur die öffentlichen Helper-Mitglieder.
  Assert.AreEqual('Laenge', Names(ItemsAt(WithCode('  Wert.Name.'), 'Wert.Name.')));
  // Eingebunden: aktiver Helper ohne uses-Eintrag.
  Text := StringReplace(WithCode('  Wert.'), 'uses Werkzeug;', 'uses Werkzeug, Hilfen;', []);
  for Item in ItemsAt(Text, 'Wert.').Items do
  begin
    if Item.Name = 'Hilfe' then
    begin
      Assert.IsTrue(Item.IsHelper);
      Assert.AreEqual(0, Integer(Length(Item.AdditionalEdits)));
    end;
  end;
end;
procedure TLspCompletionProposalTests.OffersOverridesWithDeclarationAndBody;
const
  UnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TBasisListe = class'#13#10 +
    '  protected'#13#10 +
    '    procedure Changed; virtual;'#13#10 +
    '    function Count: Integer; virtual;'#13#10 +
    '    procedure Fest;'#13#10 +
    '    procedure Pruefe(A: Integer; const B: string = ''''); virtual; abstract;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  Text =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TLogList = class(TBasisListe)'#13#10 +
    '  protected'#13#10 +
    '    procedure '#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  Body: string;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitBasis, 'C:\P\Basis.pas', nil));
  Tree := TPascalParser.Parse(Text);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(OverrideAt(LookupOf(Resolver, nil, Tree, Text,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := UnitBasis;
        Result := SameText(AFileName, 'C:\P\Basis.pas');
      end),
      PositionOf(Text, '    procedure '), Items));
    // Nur virtuelle Prozeduren; Count ist eine Funktion, Fest nicht virtuell.
    Assert.AreEqual('Changed Pruefe', Names(Items));
    Assert.AreEqual('Changed; override;', Items.Items[0].InsertText);
    Assert.AreEqual('TBasisListe', Items.Items[0].Container);
    Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
    Body := Items.Items[0].AdditionalEdits[0].NewText;
    Assert.IsTrue(Body.Contains('procedure TLogList.Changed;'#13#10'begin'#13#10'  inherited;'#13#10'end;'), Body);
    // Abstrakt: ohne inherited; Standardwert nur in der Deklaration.
    Assert.AreEqual('Pruefe(A: Integer; const B: string = ''''); override;', Items.Items[1].InsertText);
    Body := Items.Items[1].AdditionalEdits[0].NewText;
    Assert.IsTrue(Body.Contains('procedure TLogList.Pruefe(A: Integer; const B: string);'), Body);
    Assert.IsFalse(Body.Contains('inherited'), Body);
    // Außerhalb einer Klassendeklaration kein Override-Kontext.
    Assert.IsFalse(OverrideAt(LookupOf(Resolver, nil, Tree, Text, nil),
      PositionOf(Text, 'uses Ba'), Items));
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cKindsBasisFile = 'C:\P\Basis.pas';
  // Alle Arten zum Überschreiben: Prozeduren, Funktionen (eine abstrakt), ein virtueller Konstruktor mit
  // Standardwert, ein nicht virtueller Konstruktor und der virtuelle Destruktor.
  cKindsBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TBasisListe = class'#13#10 +
    '  protected'#13#10 +
    '    procedure Recheck; virtual;'#13#10 +
    '    procedure Changed; virtual;'#13#10 +
    '    procedure Pruefe(A: Integer); virtual; abstract;'#13#10 +
    '    procedure Pause; virtual;'#13#10 +
    '    function Count: Integer; virtual;'#13#10 +
    '    function Wert(const AName: string): Integer; virtual; abstract;'#13#10 +
    '  public'#13#10 +
    '    constructor Create(AOwner: TObject; const AName: string = ''''); virtual;'#13#10 +
    '    constructor CreateLeer;'#13#10 +
    '    destructor Destroy; virtual;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  // Die Zeile des Cursors steht an Stelle von @@.
  cKindsText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TLogList = class(TBasisListe)'#13#10 +
    '  protected'#13#10 +
    '@@'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';

function TLspCompletionProposalTests.OverridesAt(const ALine: string): TCompletionItems;
var
  Text: string;
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
begin
  Text := StringReplace(cKindsText, '@@', ALine, []);
  Tree := TPascalParser.Parse(Text);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(OverrideAt(LookupOf(Resolver, nil, Tree, Text,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cKindsBasis;
        Result := SameText(AFileName, cKindsBasisFile);
      end),
      PositionOf(Text, ALine), Result), 'Kontext zum Überschreiben bei "' + ALine + '"');
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

procedure TLspCompletionProposalTests.OffersTheVirtualDestructorToOverride;
var
  Items: TCompletionItems;
  Body: string;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cKindsBasis, cKindsBasisFile, nil));
  Items := OverridesAt('    destructor ');
  // Nur der Destruktor: keine Konstruktoren, Prozeduren oder Funktionen.
  Assert.AreEqual('Destroy', Names(Items));
  Assert.AreEqual('Destroy; override;', Items.Items[0].InsertText);
  Assert.AreEqual(cKindMethod, Items.Items[0].Kind);
  Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
  Body := Items.Items[0].AdditionalEdits[0].NewText;
  Assert.IsTrue(Body.Contains('destructor TLogList.Destroy;'#13#10'begin'#13#10'  inherited;'#13#10'end;'), Body);
  Assert.IsFalse(Body.Contains('Result'), Body);
  // Nach "override De" steht Destroy vorn; die Zeile wird zur Deklaration des Destruktors.
  Items := OverridesAt('    override De');
  Assert.IsTrue(Length(Items.Items) > 0, 'Destroy angeboten');
  Assert.AreEqual('Destroy', Items.Items[0].Name);
  Assert.IsTrue(Items.Items[0].HasTextEdit);
  Assert.AreEqual('destructor Destroy; override;', Items.Items[0].TextEdit.NewText);
end;

procedure TLspCompletionProposalTests.OffersTheVirtualConstructorWithParameters;
var
  Items: TCompletionItems;
  Body: string;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cKindsBasis, cKindsBasisFile, nil));
  Items := OverridesAt('    constructor ');
  // CreateLeer ist nicht virtuell.
  Assert.AreEqual('Create', Names(Items));
  Assert.AreEqual(cKindConstructor, Items.Items[0].Kind);
  Assert.AreEqual('Create(AOwner: TObject; const AName: string = ''''); override;', Items.Items[0].InsertText);
  Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
  Body := Items.Items[0].AdditionalEdits[0].NewText;
  Assert.IsTrue(Body.Contains('constructor TLogList.Create(AOwner: TObject; const AName: string);'#13#10 +
    'begin'#13#10'  inherited Create(AOwner, AName);'#13#10'end;'), Body);
  // Nach "override Cr" wird die Zeile zur Deklaration des Konstruktors.
  Items := OverridesAt('    override Cr');
  Assert.IsTrue(Length(Items.Items) > 0, 'Create angeboten');
  Assert.AreEqual('Create', Items.Items[0].Name);
  Assert.AreEqual('constructor Create(AOwner: TObject; const AName: string = ''''); override;',
    Items.Items[0].TextEdit.NewText);
end;

procedure TLspCompletionProposalTests.OverrideListsKeepTheirKindAndOrder;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cKindsBasis, cKindsBasisFile, nil));
  Assert.AreEqual('Recheck Changed Pruefe Pause', Names(OverridesAt('    procedure ')));
  Assert.AreEqual('Count Wert', Names(OverridesAt('    function ')));
  Assert.AreEqual('Recheck Changed Pruefe Pause Count Wert Create Destroy', Names(OverridesAt('    override ')));
end;

procedure TLspCompletionProposalTests.OverrideListFollowsTheTypedName;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cKindsBasis, cKindsBasisFile, nil));
  // Changed beginnt mit Ch, Recheck enthält es nur: Changed vorn, obwohl Recheck zuerst deklariert ist.
  Assert.AreEqual('Changed Recheck', Names(OverridesAt('    procedure Ch')));
  Assert.AreEqual('Pause', Names(OverridesAt('    procedure Pa')));
  // Passt kein Name, bleibt die Liste leer.
  Assert.AreEqual('', Names(OverridesAt('    procedure Xy')));
end;

procedure TLspCompletionProposalTests.AbstractFunctionGetsABodyWithoutInherited;
var
  Items: TCompletionItems;
  Body: string;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cKindsBasis, cKindsBasisFile, nil));
  Items := OverridesAt('    function We');
  Assert.AreEqual('Wert', Names(Items));
  Assert.AreEqual('Wert(const AName: string): Integer; override;', Items.Items[0].InsertText);
  Assert.AreEqual(1, Integer(Length(Items.Items[0].AdditionalEdits)));
  Body := Items.Items[0].AdditionalEdits[0].NewText;
  Assert.IsTrue(Body.Contains('function TLogList.Wert(const AName: string): Integer;'#13#10'begin'#13#10#13#10 +
    'end;'), Body);
  Assert.IsFalse(Body.Contains('inherited'), Body);
  Assert.IsFalse(Body.Contains('Result'), Body);
end;

const
  cEventsUnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TNotifyEvent = procedure(Sender: TObject) of object;'#13#10 +
    '  TButton = class'#13#10 +
    '  published'#13#10 +
    '    property OnClick: TNotifyEvent read FOnClick write FOnClick;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cEventsText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TForm1 = class'#13#10 +
    '    btnSave: TButton;'#13#10 +
    '    procedure FormCreate(Sender: TObject);'#13#10 +
    '    procedure Fertig(Sender: TObject; var Done: Boolean);'#13#10 +
    '    procedure btnSaveClick(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure TForm1.FormCreate(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  btnSave.OnClick := '#13#10 +
    'end;'#13#10 +
    'procedure TForm1.Fertig(Sender: TObject; var Done: Boolean);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TForm1.btnSaveClick(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'end.';

procedure TLspCompletionProposalTests.OffersMatchingHandlersAndNewMethodForEvents;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  Item: TCompletionItem;
  Handlers, Edits: string;
  Edit: TRuleEdit;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cEventsUnitBasis, 'C:\P\Basis.pas', nil));
  Tree := TPascalParser.Parse(cEventsText);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(EventsAt(LookupOf(Resolver, nil, Tree, cEventsText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cEventsUnitBasis;
        Result := SameText(AFileName, 'C:\P\Basis.pas');
      end),
      PositionOf(cEventsText, 'btnSave.OnClick := '), Items));
    // Nur Methoden mit (Sender: TObject); Fertig hat zwei Parameter. btnSaveClick heißt nach Komponente und
    // Ereignis und steht vorn (S9), nil vor der neuen Methode.
    Handlers := '';
    for Item in Items.Items do
    begin
      if Item.Action = '' then
      begin
        Handlers := Handlers + ' ' + Item.Name;
        Assert.AreEqual('TNotifyEvent', Item.Expected);
        Assert.IsTrue(Item.Fits);
      end;
    end;
    Assert.AreEqual(' btnSaveClick FormCreate nil', Handlers);
    // Zuletzt die neue Methode; btnSaveClick ist vergeben.
    Item := Items.Items[High(Items.Items)];
    Assert.AreEqual('create', Item.Action);
    Assert.AreEqual('Neue Methode btnSaveClick2 …', Item.Name);
    Assert.AreEqual('btnSaveClick2', Item.InsertText);
    Edits := '';
    for Edit in Item.AdditionalEdits do
    begin
      Edits := Edits + Edit.NewText + '|';
    end;
    Assert.AreEqual(2, Integer(Length(Item.AdditionalEdits)), Edits);
    Assert.IsTrue(Edits.Contains('private'#13#10'    procedure btnSaveClick2(Sender: TObject);'), Edits);
    Assert.IsTrue(Edits.Contains('procedure TForm1.btnSaveClick2(Sender: TObject);'#13#10'begin'#13#10#13#10'end;'),
      Edits);
    // Keine Ereignis-Zuweisung: normale Vervollständigung.
    Assert.IsFalse(EventsAt(LookupOf(Resolver, nil, Tree, cEventsText, nil),
      PositionOf(cEventsText, 'uses Ba'), Items));
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cRefUnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TProc = reference to procedure;'#13#10 +
    '  TProc<T> = reference to procedure (Arg1: T);'#13#10 +
    '  TLogProc = reference to procedure(const AMessage: string);'#13#10 +
    'implementation'#13#10 +
    'end.';
  cRefText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TWorker = class'#13#10 +
    '    FLog: TLogProc;'#13#10 +
    '    FDone: TProc;'#13#10 +
    '    FPin: TProc<Integer>;'#13#10 +
    '    procedure Run;'#13#10 +
    '    procedure Schreibe(const AMessage: string);'#13#10 +
    '    procedure Merke(AValue: Integer);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure TWorker.Run;'#13#10 +
    'begin'#13#10 +
    '  FLog := '#13#10 +
    '  FDone := '#13#10 +
    '  FPin := '#13#10 +
    'end;'#13#10 +
    'procedure TWorker.Schreibe(const AMessage: string);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TWorker.Merke(AValue: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'end.';

/// <summary>Namen der passenden Methoden und nil (ohne "Neue Methode …"), mit Leerzeichen davor.</summary>
function HandlerNames(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    if mItem.Action = '' then
    begin
      Result := Result + ' ' + mItem.Name;
    end;
  end;
end;

procedure TLspCompletionProposalTests.EventsWithMethodReferences;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Lookup: TEnumLookup;
  Items: TCompletionItems;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cRefUnitBasis, 'C:\P\Basis.pas', nil));
  Tree := TPascalParser.Parse(cRefText);
  Resolver := TNameResolver.Create(FIndex);
  try
    Lookup := LookupOf(Resolver, nil, Tree, cRefText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cRefUnitBasis;
        Result := SameText(AFileName, 'C:\P\Basis.pas');
      end);
    // reference to procedure(const AMessage: string): Gruppen 4 und 5 fehlen.
    Assert.IsTrue(EventsAt(Lookup, PositionOf(cRefText, 'FLog := '), Items), 'FLog');
    Assert.AreEqual(' Schreibe nil', HandlerNames(Items), 'FLog');
    // reference to procedure; ohne Klammern: Gruppen 3 bis 5 fehlen.
    Assert.IsTrue(EventsAt(Lookup, PositionOf(cRefText, 'FDone := '), Items), 'FDone');
    Assert.AreEqual(' Run nil', HandlerNames(Items), 'FDone');
    // TProc<Integer>: nicht das nicht generische TProc; Merke(AValue: Integer) passt.
    if EventsAt(Lookup, PositionOf(cRefText, 'FPin := '), Items) then
    begin
      Assert.AreEqual(' Merke nil', HandlerNames(Items), 'FPin');
    end;
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cRootUnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TNotifyEvent = procedure(Sender: TObject) of object;'#13#10 +
    '  TComponent = class'#13#10 +
    '  end;'#13#10 +
    '  TDataModule = class(TComponent)'#13#10 +
    '  published'#13#10 +
    '    property OnCreate: TNotifyEvent read FOnCreate write FOnCreate;'#13#10 +
    '  end;'#13#10 +
    '  TCustomFrame = class(TComponent)'#13#10 +
    '  published'#13#10 +
    '    property OnResize: TNotifyEvent read FOnResize write FOnResize;'#13#10 +
    '  end;'#13#10 +
    '  TFrame = class(TCustomFrame)'#13#10 +
    '  end;'#13#10 +
    '  TForm = class(TComponent)'#13#10 +
    '  published'#13#10 +
    '    property OnClick: TNotifyEvent read FOnClick write FOnClick;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cRootText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TdmOrders = class(TDataModule)'#13#10 +
    '    procedure DataModuleDestroy(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    '  TfraFilter = class(TFrame)'#13#10 +
    '    procedure Init;'#13#10 +
    '  end;'#13#10 +
    '  TfrmMain = class(TForm)'#13#10 +
    '    procedure FormCreate(Sender: TObject);'#13#10 +
    '    procedure Schliessen(Sender: TObject);'#13#10 +
    '    procedure FormClick(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure TdmOrders.DataModuleDestroy(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  OnCreate := '#13#10 +
    'end;'#13#10 +
    'procedure TfraFilter.Init;'#13#10 +
    'begin'#13#10 +
    '  Self.OnResize := '#13#10 +
    'end;'#13#10 +
    'procedure TfrmMain.FormCreate(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  OnClick := '#13#10 +
    'end;'#13#10 +
    'procedure TfrmMain.Schliessen(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TfrmMain.FormClick(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'end.';

/// <summary>Was "Neue Methode …" einsetzt; '' ohne.</summary>
function NewMethodName(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    if mItem.Action = 'create' then
    begin
      Result := mItem.InsertText;
    end;
  end;
end;

procedure TLspCompletionProposalTests.EventsOfTheDesignerRootAreNamedLikeDelphi;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Lookup: TEnumLookup;
  Items: TCompletionItems;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cRootUnitBasis, 'C:\P\Basis.pas', nil));
  Tree := TPascalParser.Parse(cRootText);
  Resolver := TNameResolver.Create(FIndex);
  try
    Lookup := LookupOf(Resolver, nil, Tree, cRootText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cRootUnitBasis;
        Result := SameText(AFileName, 'C:\P\Basis.pas');
      end);
    // Datenmodul: DataModuleCreate, wie Delphi das OnCreate des Datenmoduls nennt.
    Assert.IsTrue(EventsAt(Lookup, PositionOf(cRootText, '  OnCreate := '), Items), 'OnCreate');
    Assert.AreEqual(' DataModuleDestroy nil', HandlerNames(Items), 'OnCreate');
    Assert.AreEqual('DataModuleCreate', NewMethodName(Items), 'OnCreate');
    // Frame, auch nach "Self.": FrameResize; Init passt nicht.
    Assert.IsTrue(EventsAt(Lookup, PositionOf(cRootText, '  Self.OnResize := '), Items), 'OnResize');
    Assert.AreEqual(' nil', HandlerNames(Items), 'OnResize');
    Assert.AreEqual('FrameResize', NewMethodName(Items), 'OnResize');
    // Formular: FormClick gibt es schon und steht vorn, die übrigen in der Reihenfolge der Deklaration; die neue
    // Methode bekommt den Zähler.
    Assert.IsTrue(EventsAt(Lookup, PositionOf(cRootText, '  OnClick := '), Items), 'OnClick');
    Assert.AreEqual(' FormClick FormCreate Schliessen nil', HandlerNames(Items), 'OnClick');
    Assert.AreEqual('FormClick2', NewMethodName(Items), 'OnClick');
    Assert.AreEqual('nil', Items.Items[High(Items.Items) - 1].Name, 'nil vor der neuen Methode');
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cGenericUnitListen =
    'unit Listen;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  IVergleich<T> = interface'#13#10 +
    '    function Compare(const Left, Right: T): Integer;'#13#10 +
    '  end;'#13#10 +
    '  IListe<T> = interface(IVergleich<T>)'#13#10 +
    '    procedure Add(const AItem: T);'#13#10 +
    '    function Items: TArray<T>;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  // Zeile 8: leere Zeile in der Klasse, Zeile 9: ihr end. Compare ist schon da (mit eingesetztem Typ).
  cGenericText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Listen;'#13#10 +
    'type'#13#10 +
    '  TKunde = class'#13#10 +
    '  end;'#13#10 +
    '  TKundenListe = class(TInterfacedObject, IListe<TKunde>)'#13#10 +
    '    function Compare(const Left, Right: TKunde): Integer;'#13#10 +
    '    '#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';

procedure TLspCompletionProposalTests.OffersGenericInterfaceMethods;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  List: TCompletionItems;
  Edits, Merged: TArray<TRuleEdit>;
  Item: TCompletionItem;
  Batch: Boolean;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cGenericUnitListen, 'C:\P\Listen.pas', nil));
  Tree := TPascalParser.Parse(cGenericText);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(InterfaceAt(LookupOf(Resolver, nil, Tree, cGenericText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cGenericUnitListen;
        Result := SameText(AFileName, 'C:\P\Listen.pas');
      end),
      TTextPosition.Create(8, 4), TCompletionInterfaceSection.Public, Items, Batch));
    List.Items := Items;
    Assert.AreEqual('Add Items', Names(List));
    Assert.AreEqual('IListe<TKunde>', Items[0].Container);
    Assert.Contains(Items[0].Detail, 'procedure Add(const AItem: TKunde)');
    Assert.Contains(Items[1].Detail, 'function Items: TArray<TKunde>');
    Edits := nil;
    for Item in Items do
    begin
      Edits := Edits + Item.AdditionalEdits;
    end;
    Merged := TInterfaceStubs.Merge(Edits);
    Assert.IsTrue(Merged[0].NewText.Contains('{ IListe<TKunde> }'), Merged[0].NewText);
    Assert.IsTrue(Merged[1].NewText.Contains('procedure TKundenListe.Add(const AItem: TKunde);'), Merged[1].NewText);
    Assert.IsTrue(Merged[1].NewText.Contains('Result := Default(TArray<TKunde>);'), Merged[1].NewText);
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cMissingUnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  IFlush = interface'#13#10 +
    '    procedure Flush;'#13#10 +
    '  end;'#13#10 +
    '  IExporter = interface(IFlush)'#13#10 +
    '    procedure Export(const AFileName: string);'#13#10 +
    '    function GetName: string;'#13#10 +
    '    procedure SetName(const AValue: string);'#13#10 +
    '    property Name: string read GetName write SetName;'#13#10 +
    '  end;'#13#10 +
    '  TBasis = class(TInterfacedObject)'#13#10 +
    '  public'#13#10 +
    '    procedure SetName(const AValue: string);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  // Zeile 7: leere Zeile in der Klasse, Zeile 8: ihr end.
  cMissingText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TJsonExporter = class(TBasis, IExporter)'#13#10 +
    '  private'#13#10 +
    '    FText: string;'#13#10 +
    '    '#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cMissingTyped =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TJsonExporter = class(TBasis, IExporter)'#13#10 +
    '  private'#13#10 +
    '    FText: string;'#13#10 +
    '    Ex'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';

/// <summary>Alle angehakt: ein neuer public-Abschnitt vor dem end, je Interface mit Kommentar; Rümpfe in die
/// implementation.</summary>
procedure AssertMergedInterfaceStubs(const AItems: TArray<TCompletionItem>);
var
  mEdits, mMerged: TArray<TRuleEdit>;
  mItem: TCompletionItem;
begin
  // Alle angehakt: ein neuer public-Abschnitt vor dem end, je Interface mit Kommentar; Rümpfe in die implementation.
  mEdits := nil;
  for mItem in AItems do
  begin
    mEdits := mEdits + mItem.AdditionalEdits;
  end;
  mMerged := TInterfaceStubs.Merge(mEdits);
  Assert.AreEqual(2, Integer(Length(mMerged)));
  Assert.AreEqual(8, mMerged[0].Range.StartPos.Line);
  Assert.AreEqual(
    '  public'#13#10 +
    '    { IExporter }'#13#10 +
    '    procedure Export(const AFileName: string);'#13#10 +
    '    function GetName: string;'#13#10 +
    '    { IFlush }'#13#10 +
    '    procedure Flush;'#13#10, mMerged[0].NewText);
  Assert.IsTrue(mMerged[1].NewText.Contains(
    'function TJsonExporter.GetName: string;'#13#10'begin'#13#10'  Result := Default(string);'#13#10'end;'),
    mMerged[1].NewText);
  Assert.IsTrue(mMerged[1].NewText.Contains('procedure TJsonExporter.Flush;'#13#10'begin'#13#10#13#10'end;'),
    mMerged[1].NewText);
  Assert.IsFalse(mMerged[1].NewText.Contains('inherited'), mMerged[1].NewText);
end;
/// <summary>Angefangenes Wort: je Interface ein Hinweis, der seine Methoden anlegt und das Wort entfernt.</summary>
procedure AssertTypedInterfaceHints(AResolver: TNameResolver; ATree: TSyntaxTree);
var
  mItems: TArray<TCompletionItem>;
  mBatch: Boolean;
begin
  Assert.IsTrue(InterfaceAt(LookupOf(AResolver, nil, ATree, cMissingTyped,
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := cMissingUnitBasis;
      Result := True;
    end),
    TTextPosition.Create(7, 6), TCompletionInterfaceSection.Public, mItems, mBatch));
  Assert.IsFalse(mBatch);
  Assert.AreEqual(2, Integer(Length(mItems)));
  Assert.AreEqual('2 Methoden von IExporter fehlen', mItems[0].Name);
  Assert.AreEqual('1 Methode von IFlush fehlt', mItems[1].Name);
  Assert.IsTrue(mItems[0].Hint and mItems[0].HasTextEdit);
  Assert.AreEqual('', mItems[0].TextEdit.NewText);
  Assert.AreEqual(4, mItems[0].TextEdit.Range.StartPos.Character);
  Assert.IsTrue(mItems[0].AdditionalEdits[0].NewText.Contains('function GetName: string;'));
  Assert.IsFalse(mItems[0].AdditionalEdits[0].NewText.Contains('Flush'));
end;
procedure TLspCompletionProposalTests.OffersMissingInterfaceMethods;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  List: TCompletionItems;
  Batch: Boolean;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cMissingUnitBasis, 'C:\P\Basis.pas', nil));
  Tree := TPascalParser.Parse(cMissingText);
  Resolver := TNameResolver.Create(FIndex);
  try
    // Strg+Leer auf der leeren Zeile: Liste mit Kontrollkästchen. SetName erbt die Klasse von TBasis.
    Assert.IsTrue(InterfaceAt(LookupOf(Resolver, nil, Tree, cMissingText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cMissingUnitBasis;
        Result := SameText(AFileName, 'C:\P\Basis.pas');
      end),
      TTextPosition.Create(7, 4), TCompletionInterfaceSection.Public, Items, Batch));
    Assert.IsTrue(Batch);
    List.Items := Items;
    Assert.AreEqual('Export GetName Flush', Names(List));
    Assert.AreEqual('IExporter', Items[0].Container);
    Assert.AreEqual('IFlush', Items[2].Container);
    Assert.AreEqual('IExporter, IFlush', Items[0].SetOf);
    Assert.IsTrue(Items[0].Batch and Items[0].SetChecked);
    Assert.AreEqual(3, Items[2].Ordinal);
    Assert.AreEqual(7, Items[0].SetRange.StartPos.Line);
    AssertMergedInterfaceStubs(Items);
    // Abschnitt nach Einstellung: private steht schon als letzter da, also kein neuer.
    Assert.IsTrue(InterfaceAt(LookupOf(Resolver, nil, Tree, cMissingText,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cMissingUnitBasis;
        Result := True;
      end),
      TTextPosition.Create(7, 4), TCompletionInterfaceSection.Private, Items, Batch));
    Assert.AreEqual('    { IExporter }'#13#10, Items[0].AdditionalEdits[0].NewText);
    // Außerhalb der Klasse nichts.
    Assert.IsFalse(InterfaceAt(LookupOf(Resolver, nil, Tree, cMissingText, nil),
      TTextPosition.Create(2, 0), TCompletionInterfaceSection.Public, Items, Batch));
  finally
    Tree.Free;
  end;
  // Angefangenes Wort: je Interface ein Hinweis, der seine Methoden anlegt und das Wort entfernt.
  Tree := TPascalParser.Parse(cMissingTyped);
  try
    AssertTypedInterfaceHints(Resolver, Tree);
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;
procedure TLspCompletionProposalTests.OffersFormComponentsByNameAndType;
const
  UnitSteuer =
    'unit Steuer;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TForm = class'#13#10 +
    '  end;'#13#10 +
    '  TPanel = class'#13#10 +
    '  end;'#13#10 +
    '  TButtonControl = class'#13#10 +
    '  end;'#13#10 +
    '  TButton = class(TButtonControl)'#13#10 +
    '  end;'#13#10 +
    '  TBitBtn = class(TButton)'#13#10 +
    '  end;'#13#10 +
    '  TCheckBox = class(TButtonControl)'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  // Formular wie aus dem Designer; der Panel-Inhalt zählt mit.
  FormText =
    'object frmMain: TfrmMain'#13#10 +
    '  Caption = ''Haupt'''#13#10 +
    '  object pnlOben: TPanel'#13#10 +
    '    object btnSave: TButton'#13#10 +
    '      Caption = ''Speichern'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object btnLoad: TBitBtn'#13#10 +
    '  end'#13#10 +
    '  object chkAktiv: TCheckBox'#13#10 +
    '  end'#13#10 +
    'end';

  /// <summary>Zeile 15 im Rumpf von Frei, Zeile 19 in TfrmMain.FormCreate.</summary>
  function Source(const AFrei, AForm: string): string;
  begin
    Result :=
      'unit Haupt;'#13#10 +
      'interface'#13#10 +
      'uses Steuer;'#13#10 +
      'type'#13#10 +
      '  TfrmMain = class(TForm)'#13#10 +
      '    pnlOben: TPanel;'#13#10 +
      '    btnSave: TButton;'#13#10 +
      '    btnLoad: TBitBtn;'#13#10 +
      '    chkAktiv: TCheckBox;'#13#10 +
      '    procedure FormCreate(Sender: TObject);'#13#10 +
      '  end;'#13#10 +
      'implementation'#13#10 +
      '{$R *.dfm}'#13#10 +
      'procedure Frei;'#13#10 +
      'begin'#13#10 +
      '  ' + AFrei + #13#10 +
      'end;'#13#10 +
      'procedure TfrmMain.FormCreate(Sender: TObject);'#13#10 +
      'begin'#13#10 +
      '  ' + AForm + #13#10 +
      'end;'#13#10 +
      'end.';
  end;

  /// <summary>Komponenten mit ATyped vor dem Cursor, in der Methode des Formulars oder in Frei.</summary>
  function Components(const ATyped: string; AInForm: Boolean; out AItems: TArray<TCompletionItem>): Boolean;
  var
    Text: string;
    Tree: TSyntaxTree;
    Resolver: TNameResolver;
    Position: TTextPosition;
  begin
    if AInForm then
    begin
      Text := Source('', ATyped);
      Position := TTextPosition.Create(19, 2 + Length(ATyped));
    end
    else
    begin
      Text := Source(ATyped, '');
      Position := TTextPosition.Create(15, 2 + Length(ATyped));
    end;
    Tree := TPascalParser.Parse(Text);
    Resolver := TNameResolver.Create(FIndex);
    try
      Result := ComponentsAt(LookupOf(Resolver, nil, Tree, Text,
        function(const AFileName: string; out AText: string): Boolean
        begin
          AText := FormText;
          Result := SameText(ExtractFileExt(AFileName), '.dfm');
        end),
        Position, AItems);
    finally
      Resolver.Free;
      Tree.Free;
    end;
  end;

  function Joined(const AItems: TArray<TCompletionItem>): string;
  var
    Item: TCompletionItem;
  begin
    Result := '';
    for Item in AItems do
    begin
      Result := Result + Item.Name;
      if Item.ByType then
      begin
        Result := Result + '*';
      end;
      Result := Result + ' ';
    end;
    Result := Result.Trim;
  end;

var
  Items: TArray<TCompletionItem>;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitSteuer, 'C:\P\Steuer.pas', nil));
  // Ohne Getipptes alle Komponenten in der Reihenfolge der Formulardatei, mit Typ und Formularname.
  Assert.IsTrue(Components('', True, Items));
  Assert.AreEqual('pnlOben btnSave btnLoad chkAktiv', Joined(Items));
  Assert.AreEqual('TButton', Items[1].Detail);
  Assert.AreEqual('frmMain', Items[1].Form);
  Assert.AreEqual(3, Items[1].Scope);
  // Über den Namen.
  Assert.IsTrue(Components('btn', True, Items));
  Assert.AreEqual('btnSave btnLoad', Joined(Items));
  // Über den Typ: TButton selbst und TBitBtn als Nachfahr, nicht TCheckBox über TButtonControl.
  Assert.IsTrue(Components('button', True, Items));
  Assert.AreEqual('btnSave* btnLoad*', Joined(Items));
  // Außerhalb der Methoden des Formulars nichts.
  Assert.IsFalse(Components('', False, Items));
end;
procedure TLspCompletionProposalTests.OffersFormComponentsFuzzyWithFilterText;
const
  UnitSteuer =
    'unit Steuer;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TForm = class'#13#10 +
    '  end;'#13#10 +
    '  TButton = class'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  FormText =
    'object frmMain: TfrmMain'#13#10 +
    '  object btnSave: TButton'#13#10 +
    '  end'#13#10 +
    '  object SaveButton: TButton'#13#10 +
    '  end'#13#10 +
    'end';
  Source =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Steuer;'#13#10 +
    'type'#13#10 +
    '  TfrmMain = class(TForm)'#13#10 +
    '    btnSave: TButton;'#13#10 +
    '    SaveButton: TButton;'#13#10 +
    '    procedure FormCreate(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TfrmMain.FormCreate(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  %s'#13#10 +
    'end;'#13#10 +
    'end.';

  function Components(const ATyped: string): TArray<TCompletionItem>;
  var
    Text: string;
    Tree: TSyntaxTree;
    Resolver: TNameResolver;
  begin
    Text := Format(Source, [ATyped]);
    Tree := TPascalParser.Parse(Text);
    Resolver := TNameResolver.Create(FIndex);
    try
      ComponentsAt(LookupOf(Resolver, nil, Tree, Text,
        function(const AFileName: string; out AText: string): Boolean
        begin
          AText := FormText;
          Result := SameText(ExtractFileExt(AFileName), '.dfm');
        end),
        TTextPosition.Create(13, 2 + Length(ATyped)), Result);
    finally
      Resolver.Free;
      Tree.Free;
    end;
  end;

  function Find(const AItems: TArray<TCompletionItem>; const AName: string; out AItem: TCompletionItem): Boolean;
  var
    Item: TCompletionItem;
  begin
    for Item in AItems do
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

var
  Items: TArray<TCompletionItem>;
  Item: TCompletionItem;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitSteuer, 'C:\P\Steuer.pas', nil));
  // Kürzel über Wortanfänge: "SB" → SaveButton, "bs" → btnSave.
  Items := Components('SB');
  Assert.IsTrue(Find(Items, 'SaveButton', Item), 'SB → SaveButton');
  Assert.IsFalse(Item.ByType);
  Assert.AreEqual('SB', Item.FilterText);
  Items := Components('bs');
  Assert.IsTrue(Find(Items, 'btnSave', Item), 'bs → btnSave');
  Assert.AreEqual('bs', Item.FilterText);
  // Teilwort: "Button" mitten im Namen.
  Items := Components('Button');
  Assert.IsTrue(Find(Items, 'SaveButton', Item), 'Button → SaveButton');
  Assert.AreEqual('Button', Item.FilterText);
  // Passender Anfang braucht keinen filterText.
  Items := Components('btn');
  Assert.IsTrue(Find(Items, 'btnSave', Item));
  Assert.AreEqual('', Item.FilterText);
  Items := nil;
  Item := Default(TCompletionItem);
end;
procedure TLspCompletionProposalTests.MatchScoreRanksAbbreviationBeforeSubstring;
var
  Prefix, Abbreviation, Substring, WordSubstring: Integer;
begin
  Prefix := MatchScore('SbList', 'sb', TCompletionMatching.Fuzzy);
  Abbreviation := MatchScore('SaveButton', 'sb', TCompletionMatching.Fuzzy);
  Substring := MatchScore('Ausbau', 'sb', TCompletionMatching.Fuzzy);
  WordSubstring := MatchScore('lstSbox', 'sb', TCompletionMatching.Fuzzy);
  Assert.AreNotEqual(Integer(TFuzzyMatch.cNoMatch), Abbreviation);
  Assert.IsTrue(Prefix > Abbreviation, Format('Anfang %d vor Kürzel %d', [Prefix, Abbreviation]));
  Assert.IsTrue(Abbreviation > Substring, Format('Kürzel %d vor Teilwort %d', [Abbreviation, Substring]));
  Assert.IsTrue(Abbreviation > WordSubstring,
    Format('Kürzel %d vor Teilwort am Wortanfang %d', [Abbreviation, WordSubstring]));
  // Mit completion.matching = prefix bleibt es beim Anfang.
  Assert.AreEqual(Integer(TFuzzyMatch.cNoMatch), MatchScore('SaveButton', 'sb', TCompletionMatching.Prefix));
end;

const
  cSenderUnitSteuer =
    'unit Steuer;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TControl = class'#13#10 +
    '  public'#13#10 +
    '    Caption: string;'#13#10 +
    '  end;'#13#10 +
    '  TButton = class(TControl)'#13#10 +
    '  public'#13#10 +
    '    procedure Click;'#13#10 +
    '  end;'#13#10 +
    '  TBitBtn = class(TButton)'#13#10 +
    '  end;'#13#10 +
    '  TForm = class(TControl)'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure TButton.Click;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'end.';
  cSenderFormText =
    'object frmMain: TfrmMain'#13#10 +
    '  object btnSave: TButton'#13#10 +
    '    OnClick = btnAnyClick'#13#10 +
    '  end'#13#10 +
    '  object btnLoad: TBitBtn'#13#10 +
    '    OnClick = btnAnyClick'#13#10 +
    '  end'#13#10 +
    'end';
  // Zeile 14: "  Sender.Cap" in btnAnyClick, Zeile 18: "  Sender." in Frei (keinem Ereignis zugewiesen).
  cSenderText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Steuer;'#13#10 +
    'type'#13#10 +
    '  TfrmMain = class(TForm)'#13#10 +
    '    btnSave: TButton;'#13#10 +
    '    btnLoad: TBitBtn;'#13#10 +
    '    procedure btnAnyClick(Sender: TObject);'#13#10 +
    '    procedure Frei(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TfrmMain.btnAnyClick(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  Sender.Cap'#13#10 +
    'end;'#13#10 +
    'procedure TfrmMain.Frei(Sender: TObject);'#13#10 +
    'begin'#13#10 +
    '  Sender.'#13#10 +
    'end;'#13#10 +
    'end.';

procedure TLspCompletionProposalTests.CastsSenderToAssignedComponents;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  ReadForm: TCompletionReadText;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cSenderUnitSteuer, 'C:\P\Steuer.pas', nil));
  ReadForm :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := cSenderFormText;
      Result := SameText(ExtractFileExt(AFileName), '.dfm');
    end;
  Tree := TPascalParser.Parse(cSenderText);
  Resolver := TNameResolver.Create(FIndex);
  try
    // btnSave (TButton) und btnLoad (TBitBtn): gemeinsamer Vorfahr TButton.
    Assert.IsTrue(SendersAt(LookupOf(Resolver, FIndex, Tree, cSenderText, ReadForm),
      TTextPosition.Create(14, 12), TCompletionSenderCast.AsOperator, Items));
    Assert.AreEqual('Caption', Names(Items));
    Assert.AreEqual('TButton', Items.Items[0].Sender);
    Assert.AreEqual('btnSave, btnLoad', Items.Items[0].SenderOf);
    Assert.IsTrue(Items.Items[0].HasTextEdit);
    Assert.AreEqual('(Sender as TButton).Caption', Items.Items[0].TextEdit.NewText);
    Assert.AreEqual(2, Items.Items[0].TextEdit.Range.StartPos.Character);
    Assert.AreEqual(12, Items.Items[0].TextEdit.Range.EndPos.Character);
    Assert.IsTrue(SendersAt(LookupOf(Resolver, FIndex, Tree, cSenderText, ReadForm),
      TTextPosition.Create(14, 12), TCompletionSenderCast.HardCast, Items));
    Assert.AreEqual('TButton(Sender).Caption', Items.Items[0].TextEdit.NewText);
    // Ohne Zuweisung im Formular bleibt es bei den Mitgliedern von TObject.
    Assert.IsFalse(SendersAt(LookupOf(Resolver, FIndex, Tree, cSenderText, ReadForm),
      TTextPosition.Create(18, 9), TCompletionSenderCast.AsOperator, Items));
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  cUnknownText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TLines = class'#13#10 +
    '    Count: Integer;'#13#10 +
    '  end;'#13#10 +
    '  TRechner = class'#13#10 +
    '  private'#13#10 +
    '    FLines: TLines;'#13#10 +
    '  public'#13#10 +
    '    procedure Summe(Extra: TLines);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure Zeige(N: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TRechner.Summe(Extra: TLines);'#13#10 +
    'begin'#13#10 +
    '  TotalCount := FLines.Count + Extra.Count;'#13#10 +
    '  Zeige(Anzahl);'#13#10 +
    '  FLines := nil;'#13#10 +
    'end;'#13#10 +
    'end.';

const
  cCaseText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TShapeKind = (skCircle, skLine, skRect, skTriangle);'#13#10 +
    '  TShape = class'#13#10 +
    '    Kind: TShapeKind;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure Ergaenzen(Shape: TShape);'#13#10 +
    'begin'#13#10 +
    '  case Shape.Kind of'#13#10 +
    '    skCircle: Zeichne;'#13#10 +
    '    sk'#13#10 +
    '  end;'#13#10 +
    'end;'#13#10 +
    'procedure Vollstaendig(Shape: TShape);'#13#10 +
    'begin'#13#10 +
    '  case Shape.Kind of'#13#10 +
    '    skCircle..skRect, skTriangle: ;'#13#10 +
    '    '#13#10 +
    '  end;'#13#10 +
    'end;'#13#10 +
    // Zuletzt: Ohne end der case-Anweisung liest der Parser den Rest als ihren Teil.
    'procedure Neu(S: TShape);'#13#10 +
    'begin'#13#10 +
    '  case S.Kind of'#13#10 +
    '    '#13#10 +
    'end;'#13#10 +
    'end.';

procedure TLspCompletionProposalTests.OffersMissingCaseBranches;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  SetMode: Boolean;
  Position: TTextPosition;
begin
  Tree := TPascalParser.Parse(cCaseText);
  Resolver := TNameResolver.Create(FIndex);
  try
    // Ohne Zweige: „Alle Werte einfügen“ zuerst, mit Anzahl; alle vier Zweige und das fehlende end.
    Position := PositionOf(cCaseText, 'case S.Kind of'#13#10'    ');
    Assert.IsTrue(EnumAt(LookupOf(Resolver, FIndex, Tree, cCaseText, nil),
      Position, Items, SetMode));
    Assert.AreEqual('Alle Werte einfügen', Items[0].Name);
    Assert.IsTrue(Items[0].Pinned);
    Assert.AreEqual(4, Integer(Items[0].Count));
    Assert.IsTrue(Items[0].HasTextEdit);
    Assert.AreEqual(#13#10'    skCircle: $0;'#13#10'    skLine: ;'#13#10'    skRect: ;'#13#10'    skTriangle: ;' +
      #13#10'  end;', Items[0].TextEdit.NewText);
    // Ersetzt wird ab dem "of" bis zum Cursor (der Leerraum der Zeile).
    Assert.AreEqual(24, Items[0].TextEdit.Range.StartPos.Line);
    Assert.AreEqual(16, Items[0].TextEdit.Range.StartPos.Character);
    Assert.AreEqual(Position.Line, Items[0].TextEdit.Range.EndPos.Line);
    Assert.AreEqual(Position.Character, Items[0].TextEdit.Range.EndPos.Character);
    Assert.AreEqual('skCircle', Items[1].Name, 'darunter die einzelnen Werte');
    // Mit Zweig skCircle: nur die drei übrigen, end ist vorhanden.
    Assert.IsTrue(EnumAt(LookupOf(Resolver, FIndex, Tree, cCaseText, nil),
      PositionOf(cCaseText, 'skCircle: Zeichne;'#13#10'    sk'), Items, SetMode));
    Assert.AreEqual('Fehlende Werte ergänzen (3)', Items[0].Name);
    Assert.AreEqual(0, Integer(Items[0].Count));
    Assert.AreEqual(#13#10'    skLine: $0;'#13#10'    skRect: ;'#13#10'    skTriangle: ;', Items[0].TextEdit.NewText);
    // Bereiche und Listen zählen als vorhanden: nichts mehr zu ergänzen und kein Wert, dessen Marke doppelt wäre.
    Assert.IsTrue(EnumAt(LookupOf(Resolver, FIndex, Tree, cCaseText, nil),
      PositionOf(cCaseText, 'skTriangle: ;'#13#10'    '), Items, SetMode));
    Assert.AreEqual(0, Integer(Length(Items)));
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

const
  AssignText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TKind = (kA, kB);'#13#10 +
    '  TKinds = set of TKind;'#13#10 +
    '  TOpts = record'#13#10 +
    '    Header: string;'#13#10 +
    '    Count: Integer;'#13#10 +
    '    Kind: TKind;'#13#10 +
    '  end;'#13#10 +
    '  TBase = class'#13#10 +
    '  private'#13#10 +
    '    FName: string;'#13#10 +
    '    function GetSize: Integer;'#13#10 +
    '  protected'#13#10 +
    '    property Hidden: string read FName write FName;'#13#10 +
    '  public'#13#10 +
    '    Tag: Integer;'#13#10 +
    '    property Name: string read FName write FName;'#13#10 +
    '    property Size: Integer read GetSize;'#13#10 +
    '  end;'#13#10 +
    '  TChild = class(TBase)'#13#10 +
    '  public'#13#10 +
    '    Owner: TBase;'#13#10 +
    '    Flags: TKinds;'#13#10 +
    '    property Hidden;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'function TBase.GetSize: Integer;'#13#10 +
    'begin'#13#10 +
    '  Result := 0;'#13#10 +
    'end;'#13#10 +
    'procedure P(Opts: TOpts; C: TChild);'#13#10 +
    'var'#13#10 +
    '  X: TOpts;'#13#10 +
    'begin'#13#10 +
    '  Opts.'#13#10 +
    '  Opts.Header := ''x'';'#13#10 +
    '  if True then'#13#10 +
    '    C.'#13#10 +
    '  X := Opts.'#13#10 +
    '  TOpts.'#13#10 +
    'end;'#13#10 +
    'end.';

const
  cEnumTypenFile = 'C:\P\Typen.pas';
  cEnumUnitTypen =
    'unit Typen;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TAlign = (alNone, alTop,'#13#10 +
    '    alClient);'#13#10 +
    '{$SCOPEDENUMS ON}'#13#10 +
    '  TShapeKind = (skCircle, skRect, skLine, skTriangle);'#13#10 +
    '{$SCOPEDENUMS OFF}'#13#10 +
    '  TAnchorKind = (akLeft, akTop, akRight, akBottom);'#13#10 +
    '  TAnchors = set of TAnchorKind;'#13#10 +
    '  TControl = class'#13#10 +
    '    Align: TAlign;'#13#10 +
    '    Anchors: TAnchors;'#13#10 +
    '    Kind: TShapeKind;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cEnumText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Typen;'#13#10 +
    'implementation'#13#10 +
    'procedure Setze(C: TControl; List: TArray<Integer>);'#13#10 +
    'begin'#13#10 +
    '  C.Align := ;'#13#10 +
    '  if C.Kind = sk then;'#13#10 +
    '  case C.Kind of'#13#10 +
    '    TShapeKind.skCircle: ;'#13#10 +
    '    '#13#10 +
    '  end;'#13#10 +
    '  C.Anchors := [akLeft, ];'#13#10 +
    '  if C.Kind in [] then;'#13#10 +
    '  List[0] := List[];'#13#10 +
    'end;'#13#10 +
    'end.';

/// <summary>Namen der Einträge, durch Leerzeichen getrennt.</summary>
function JoinedItemNames(const AItems: TArray<TCompletionItem>): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems do
  begin
    Result := Result + ' ' + mItem.Name;
  end;
  Result := Result.Trim;
end;
/// <summary>Liest nur die Unit Typen.</summary>
function TypenReader: TCompletionReadText;
begin
  Result :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := cEnumUnitTypen;
      Result := SameText(AFileName, cEnumTypenFile);
    end;
end;
/// <summary>Scoped Enum: Typpräfix beim Einfügen; case-Zweig mit den fehlenden Werten.</summary>
procedure AssertScopedEnumAndCase(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree; const AReader: TCompletionReadText);
var
  mItems: TArray<TCompletionItem>;
  mSetMode: Boolean;
begin
  // Vergleich mit Scoped Enum: Typpräfix beim Einfügen, gefiltert nach dem Getippten.
  Assert.IsTrue(EnumAt(LookupOf(AResolver, AIndex, ATree, cEnumText, AReader),
    PositionOf(cEnumText, 'C.Kind = sk'), mItems, mSetMode));
  Assert.AreEqual(4, Integer(Length(mItems)));
  Assert.AreEqual('TShapeKind.skCircle', mItems[0].InsertText);
  // case-Zweig: der schon vergebene Wert skCircle kommt nicht noch einmal.
  Assert.IsTrue(EnumAt(LookupOf(AResolver, AIndex, ATree, cEnumText, AReader),
    PositionOf(cEnumText, 'skCircle: ;'#13#10'    '), mItems, mSetMode));
  Assert.AreEqual('Fehlende Werte ergänzen (3) skRect skLine skTriangle', JoinedItemNames(mItems));
  Assert.AreEqual(#13#10'    TShapeKind.skRect: $0;'#13#10'    TShapeKind.skLine: ;'#13#10'    TShapeKind.skTriangle: ;',
    mItems[0].TextEdit.NewText, 'Scoped Enum mit Typpräfix (#449)');
end;
/// <summary>Menge: alle Werte des Elementtyps, akLeft angehakt; bei in der Elementtyp aus der linken Seite.</summary>
procedure AssertEnumSetItems(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree; const AReader: TCompletionReadText);
var
  mItems: TArray<TCompletionItem>;
  mSetMode: Boolean;
begin
  // Menge: alle Werte des Elementtyps, akLeft angehakt, Enter ersetzt die ganze Klammer.
  Assert.IsTrue(EnumAt(LookupOf(AResolver, AIndex, ATree, cEnumText, AReader),
    PositionOf(cEnumText, 'C.Anchors := [akLeft, '), mItems, mSetMode));
  Assert.IsTrue(mSetMode);
  Assert.AreEqual('akLeft akTop akRight akBottom', JoinedItemNames(mItems));
  Assert.IsTrue(mItems[0].SetChecked);
  Assert.IsFalse(mItems[1].SetChecked);
  Assert.AreEqual('TAnchorKind', mItems[0].SetOf);
  Assert.AreEqual('TAnchors', mItems[0].Expected);
  Assert.AreEqual(12, mItems[0].SetRange.StartPos.Line);
  Assert.AreEqual(15, mItems[0].SetRange.StartPos.Character);
  Assert.AreEqual(25, mItems[0].SetRange.EndPos.Character);
  // "in": Elementtyp aus der linken Seite.
  Assert.IsTrue(EnumAt(LookupOf(AResolver, AIndex, ATree, cEnumText, AReader),
    PositionOf(cEnumText, 'C.Kind in ['), mItems, mSetMode));
  Assert.IsTrue(mSetMode);
  Assert.AreEqual('set of TShapeKind', mItems[0].Expected);
  Assert.AreEqual('TShapeKind.skCircle', mItems[0].InsertText);
end;
procedure TLspCompletionProposalTests.OffersEnumValuesAndSetValues;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  SetMode: Boolean;
  Reader: TCompletionReadText;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cEnumUnitTypen, cEnumTypenFile, nil));
  Reader := TypenReader();
  Tree := TPascalParser.Parse(cEnumText);
  Resolver := TNameResolver.Create(FIndex);
  try
    // Zuweisung: Werte in Deklarationsreihenfolge, auch über mehrere Zeilen.
    Assert.IsTrue(EnumAt(LookupOf(Resolver, FIndex, Tree, cEnumText, Reader),
      PositionOf(cEnumText, 'C.Align := '), Items, SetMode));
    Assert.IsFalse(SetMode);
    Assert.AreEqual('alNone alTop alClient', JoinedItemNames(Items));
    Assert.AreEqual(3, Items[2].Ordinal);
    Assert.AreEqual('TAlign', Items[0].Expected);
    Assert.IsTrue(Items[0].Fits);
    Assert.AreEqual('', Items[0].InsertText);
    Assert.AreEqual(cEnumTypenFile, Items[0].SourceFile, 'Position für completionItem/resolve');
    AssertScopedEnumAndCase(Resolver, FIndex, Tree, Reader);
    AssertEnumSetItems(Resolver, FIndex, Tree, Reader);
    // Index statt Menge.
    Assert.IsFalse(EnumAt(LookupOf(Resolver, FIndex, Tree, cEnumText, Reader),
      PositionOf(cEnumText, ':= List['), Items, SetMode));
    Assert.IsFalse(SetMode);
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;
procedure TLspCompletionProposalTests.GroupsByExpectedType;

  function MakeText(const ALine: string): string;
  begin
    Result :=
      'unit Haupt;'#13#10 +
      'interface'#13#10 +
      'type'#13#10 +
      '  TBasis = class'#13#10 +
      '  end;'#13#10 +
      '  TKind = class(TBasis)'#13#10 +
      '  end;'#13#10 +
      '  TListe = class'#13#10 +
      '  public'#13#10 +
      '    function Count: Integer;'#13#10 +
      '    function Name: string;'#13#10 +
      '    function IndexOf(const S: string): Integer;'#13#10 +
      '    procedure Clear;'#13#10 +
      '    property Erstes: TKind read FErstes;'#13#10 +
      '  end;'#13#10 +
      'function Rechne(A: Integer; B: TBasis): Integer;'#13#10 +
      'implementation'#13#10 +
      'function Rechne(A: Integer; B: TBasis): Integer;'#13#10 +
      'var'#13#10 +
      '  L: TListe;'#13#10 +
      '  I: Integer;'#13#10 +
      '  Obj: TBasis;'#13#10 +
      'begin'#13#10 +
      '  ' + ALine + #13#10 +
      'end;'#13#10 +
      'end.';
  end;

  function Check(const ALine, AExpected, AFits: string): string;
  var
    Text, Fits: string;
    Tree: TSyntaxTree;
    Resolver: TNameResolver;
    Items: TCompletionItems;
    Item: TCompletionItem;
    Position: TTextPosition;
    Fitting: Boolean;
  begin
    Text := MakeText(ALine);
    Position := PositionOf(Text, ALine);
    Tree := TPascalParser.Parse(Text);
    Resolver := TNameResolver.Create(FIndex);
    try
      Result := TCompletionContexts.ExpectedType(Resolver, Tree, HauptFile, Position);
      Items := TCompletionLists.Collect(Resolver, FIndex, Tree, HauptFile, Position);
      // Passende zuerst, danach keine passenden mehr.
      Fits := '';
      Fitting := True;
      for Item in Items.Items do
      begin
        Assert.AreEqual(AExpected, Item.Expected, ALine + ': ' + Item.Name);
        if Item.Fits then
        begin
          Assert.IsTrue(Fitting, ALine + ': ' + Item.Name + ' steht hinter nicht passenden');
          Fits := Fits + ' ' + Item.Name;
        end
        else
        begin
          Fitting := False;
        end;
      end;
      Assert.AreEqual(AFits, Trim(Fits), ALine);
    finally
      Resolver.Free;
      Tree.Free;
    end;
  end;

begin
  // Beispiel aus #417: Integer-Zuweisung, Count und IndexOf oben.
  Assert.AreEqual('Integer', Check('I := L.', 'Integer', 'Count IndexOf'));
  // Klasse: Nachfahr passt.
  Assert.AreEqual('TBasis', Check('Obj := L.', 'TBasis', 'Erstes'));
  // Parameter im Aufruf.
  Assert.AreEqual('TBasis', Check('Rechne(1, L.', 'TBasis', 'Erstes'));
  // Rückgabetyp bei Result.
  Assert.AreEqual('Integer', Check('Result := L.', 'Integer', 'Count IndexOf'));
  // Ohne erwarteten Typ keine Gruppierung.
  Assert.AreEqual('', Check('L.', '', ''));
end;
procedure TLspCompletionProposalTests.CheckExpected(const ALine, AExpected, AFit, ANotFit: string);
const
  cHead =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TFarbe = (fRot, fGruen, fBlau);'#13#10 +
    '  TFarben = set of TFarbe;'#13#10 +
    '  TTabelle = array[TFarbe] of Integer;'#13#10 +
    '  TListe = class'#13#10 +
    '  public'#13#10 +
    '    function Leer: Boolean;'#13#10 +
    '    function Count: Integer;'#13#10 +
    '    function Name: string;'#13#10 +
    '    function Farbe: TFarbe;'#13#10 +
    '    function Farben: TFarben;'#13#10 +
    '    property Aktiv: Boolean read FAktiv;'#13#10 +
    '    property Zeilen[Index: Integer]: string read GetZeile;'#13#10 +
    '  end;'#13#10 +
    'function Pruefe(L: TListe): Boolean;'#13#10 +
    'procedure Male(const AFarben: TFarben);'#13#10 +
    'procedure Zeige(const AWerte: array of Integer);'#13#10 +
    'procedure Setze(const AWerte: array of Integer); overload;'#13#10 +
    'procedure Setze(const AWerte: array of string); overload;'#13#10 +
    'implementation'#13#10 +
    'function Pruefe(L: TListe): Boolean;'#13#10 +
    'var'#13#10 +
    '  I: Integer;'#13#10 +
    '  B: Boolean;'#13#10 +
    '  F: TFarbe;'#13#10 +
    '  S: string;'#13#10 +
    '  Tab: TTabelle;'#13#10 +
    'begin'#13#10;
  cTail =
    'end;'#13#10 +
    'end.';
var
  Text, Fits, Entry: string;
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  Item: TCompletionItem;
  Position: TTextPosition;
  Fitting: Boolean;
begin
  Text := cHead + '  ' + ALine + #13#10 + cTail;
  Position := PositionOf(Text, ALine);
  Tree := TPascalParser.Parse(Text);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.AreEqual(AExpected, TCompletionContexts.ExpectedType(Resolver, Tree, HauptFile, Position), ALine);
    Items := TCompletionLists.Collect(Resolver, FIndex, Tree, HauptFile, Position);
    Fits := ' ';
    Fitting := True;
    for Item in Items.Items do
    begin
      if Item.Fits then
      begin
        Assert.IsTrue(Fitting, ALine + ': ' + Item.Name + ' steht hinter nicht passenden');
        Fits := Fits + Item.Name + ' ';
      end
      else
      begin
        Fitting := False;
      end;
      // In Bedingungen keine erfundenen Umwandlungen nach Boolean.
      if AExpected = 'Boolean' then
      begin
        Assert.AreEqual('', Item.Conversion, ALine + ': ' + Item.Name);
      end;
    end;
    for Entry in AFit.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    begin
      Assert.IsTrue(Pos(' ' + Entry + ' ', Fits) > 0, ALine + ': ' + Entry + ' passt nicht, passend:' + Fits);
    end;
    for Entry in ANotFit.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    begin
      Assert.IsFalse(Pos(' ' + Entry + ' ', Fits) > 0, ALine + ': ' + Entry + ' passt, passend:' + Fits);
    end;
    // Ohne erwarteten Typ bleibt die Liste ungruppiert.
    if AExpected = '' then
    begin
      Assert.AreEqual(' ', Fits, ALine);
    end;
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;
procedure TLspCompletionProposalTests.ExpectsBooleanInConditions;
begin
  CheckExpected('if L.', 'Boolean', 'Leer Aktiv', 'Count Name Farbe');
  CheckExpected('while not L.', 'Boolean', 'Leer Aktiv', 'Count');
  CheckExpected('repeat until L.', 'Boolean', 'Leer', 'Name');
  CheckExpected('if B and L.', 'Boolean', 'Aktiv', 'Count');
  CheckExpected('if (I > 0) or L.', 'Boolean', 'Leer', 'Count');
  CheckExpected('if not (B or L.', 'Boolean', 'Leer', 'Count');
  // Bedingungsteil eines if-Ausdrucks, auch wenn das Ziel eine Zahl ist.
  CheckExpected('I := if L.', 'Boolean', 'Leer', 'Count');
  // Ohne Punkt: boolesche Variablen, True und False.
  CheckExpected('if ', 'Boolean', 'B', 'I S F');
  CheckExpected('while Tr', 'Boolean', 'True', '');
  // Gegenproben: and mit Ganzzahlen rechnet bitweise; nach einem Vergleich ist der Typ unklar.
  CheckExpected('I := I and L.', 'Integer', 'Count', 'Leer');
  CheckExpected('if I = 1 and L.', '', '', '');
  CheckExpected('L.', '', '', '');
end;
procedure TLspCompletionProposalTests.ExpectsResultTypeInExit;
begin
  CheckExpected('Exit(L.', 'Boolean', 'Leer Aktiv', 'Count');
  CheckExpected('Exit(not L.', 'Boolean', 'Leer', 'Count');
  // Ausdruck im Argument: wie sonst nach dem Operator.
  CheckExpected('Exit(I + L.', 'Integer', 'Count', 'Leer');
end;
procedure TLspCompletionProposalTests.ExpectsElementAndIndexTypes;
begin
  // Menge als Argument: der Elementtyp, auch nach einem Element.
  CheckExpected('Male([L.', 'TFarbe', 'Farbe', 'Farben Count');
  CheckExpected('Male([fRot, ', 'TFarbe', 'fGruen F', 'I');
  // "X in [": Typ von X; "X in": die Menge.
  CheckExpected('F in [L.', 'TFarbe', 'Farbe', 'Count');
  CheckExpected('if F in L.', 'set of TFarbe', 'Farben', 'Farbe Leer');
  // Offenes Array.
  CheckExpected('Zeige([L.', 'Integer', 'Count', 'Name');
  CheckExpected('Zeige([1, L.', 'Integer', 'Count', 'Name');
  // Index: Aufzählung, Index-Property, String.
  CheckExpected('Tab[L.', 'TFarbe', 'Farbe', 'Count');
  CheckExpected('I := Tab[', 'TFarbe', 'fRot F', 'I');
  CheckExpected('L.Zeilen[L.', 'Integer', 'Count', 'Name');
  CheckExpected('S[L.', 'Integer', 'Count', 'Name');
  // Gegenproben: das Argument selbst bleibt die Menge; Überladungen mit verschiedenen Typen: keiner.
  CheckExpected('Male(L.', 'TFarben', 'Farben', 'Farbe');
  CheckExpected('Setze([L.', '', '', '');
end;
procedure TLspCompletionProposalTests.ExpectsTypeAfterLoopsAndOperators;
begin
  CheckExpected('for I := L.', 'Integer', 'Count', 'Name');
  CheckExpected('for I := 0 to L.', 'Integer', 'Count', 'Name');
  CheckExpected('for I := L.Count downto L.', 'Integer', 'Count', 'Leer');
  CheckExpected('I := I + L.', 'Integer', 'Count', 'Name');
  CheckExpected('I := I div L.', 'Integer', 'Count', 'Name');
  CheckExpected('S := S + L.', 'string', 'Name', 'Leer');
  CheckExpected('if I < L.', 'Integer', 'Count', 'Leer');
  // Gegenprobe: Vorzeichen ohne linken Operanden.
  CheckExpected('B := -L.', '', '', '');
end;
procedure TLspCompletionProposalTests.OffersDataFieldNames;
const
  FormText =
    'object frmOrders: TfrmOrders'#13#10 +
    '  object qryOrders: TSQLQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select O.CUSTOMER_ID, O.CURRENCY, O.TOTAL from ORDERS O where O.ID = :OrderId'')'#13#10 +
    '    object qryOrdersCUSTOMER_ID: TIntegerField'#13#10 +
    '      FieldName = ''CUSTOMER_ID'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  function Items(const ALine: string; ACharacter: Integer; out AItems: TCompletionItems): Boolean;
  begin
    Result := DataNamesAt(LookupOf(nil, nil, nil, 'unit Haupt;'#13#10'{$R *.dfm}'#13#10 + ALine + #13#10,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := FormText;
        Result := SameText(ExtractFileExt(AFileName), '.dfm');
      end),
      TTextPosition.Create(2, ACharacter), AItems);
  end;

var
  Found: TCompletionItems;
  Json: TJSONObject;
begin
  // qryOrders.FieldByName('cu|'): persistente Felder, dann Spalten; der ganze String-Inhalt wird ersetzt.
  Assert.IsTrue(Items('  qryOrders.FieldByName(''cu'').AsInteger;', 27, Found));
  Assert.AreEqual(3, Integer(Length(Found.Items)));
  Assert.AreEqual('CUSTOMER_ID', Found.Items[0].Name);
  Assert.AreEqual('Integer', Found.Items[0].Detail);
  Assert.AreEqual('CURRENCY', Found.Items[1].Name);
  Assert.AreEqual('TOTAL', Found.Items[2].Name);
  Assert.IsTrue(Found.Items[1].HasTextEdit);
  Assert.AreEqual(25, Found.Items[1].TextEdit.Range.StartPos.Character);
  Assert.AreEqual(27, Found.Items[1].TextEdit.Range.EndPos.Character);
  Assert.AreEqual('CURRENCY', Found.Items[1].TextEdit.NewText);
  Json := TLspCompletion.ToJson(Found);
  try
    Assert.IsTrue(Json.ToJSON.Contains('"dataSet":"qryOrders"'));
    Assert.IsTrue(Json.ToJSON.Contains('"dataSource":"select O.CUSTOMER_ID'));
  finally
    Json.Free;
  end;
  // ParamByName: die Platzhalter.
  Assert.IsTrue(Items('  qryOrders.ParamByName('''')', 25, Found));
  Assert.AreEqual(1, Integer(Length(Found.Items)));
  Assert.AreEqual('OrderId', Found.Items[0].Name);
  // Zur Laufzeit erzeugt: im String, aber ohne Vorschlag.
  Assert.IsTrue(Items('  qryNeu.FieldByName(''cu'')', 24, Found));
  Assert.AreEqual(0, Integer(Length(Found.Items)));
  // Andere Strings gehören nicht dazu.
  Assert.IsFalse(Items('  ShowMessage(''cu'');', 17, Found));
end;
procedure TLspCompletionProposalTests.CollectWithOuterPinSameItems;
var
  Text, Plain: string;
  Tree: TSyntaxTree;
begin
  Text := WithCode('  ');
  Plain := Names(ItemsAt(Text, #10'begin'#10'  '));
  Tree := TPascalParser.Parse(Text);
  try
    FResolver.PinTree(Tree, HauptFile);
    try
      Assert.AreEqual(Plain, Names(TCompletionLists.Collect(FResolver, FIndex, Tree, HauptFile,
        PositionOf(Text, #10'begin'#10'  '), TCompletionMatching.Prefix)));
      // Ein zweiter Aufruf im selben Pin (wie Handle mit mehreren Stufen).
      Assert.AreEqual(Plain, Names(TCompletionLists.Collect(FResolver, FIndex, Tree, HauptFile,
        PositionOf(Text, #10'begin'#10'  '), TCompletionMatching.Prefix)));
    finally
      FResolver.UnpinTree;
    end;
  finally
    Tree.Free;
  end;
  Assert.AreEqual('Wert Anzahl Self Name Bar Zaehler Melde TFoo Haupt TBasis Rechne Werkzeug', Plain);
end;

const
  cOverrideBasisFile = 'C:\P\Basis.pas';
  cOverrideMitteFile = 'C:\P\Mitte.pas';
  cOverrideUnitBasis =
    'unit Basis;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TBasisListe = class'#13#10 +
    '  protected'#13#10 +
    '    procedure Changed; virtual;'#13#10 +
    '    procedure Cleared; virtual;'#13#10 +
    '    procedure Sorted; virtual;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cOverrideUnitMitte =
    'unit Mitte;'#13#10 +
    'interface'#13#10 +
    'uses Basis;'#13#10 +
    'type'#13#10 +
    '  TMitte = class(TBasisListe)'#13#10 +
    '  protected'#13#10 +
    '    procedure Moved; virtual;'#13#10 +
    '    procedure Renamed; virtual;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  cOverrideText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Basis, Mitte;'#13#10 +
    'type'#13#10 +
    '  TLogList = class(TMitte)'#13#10 +
    '  protected'#13#10 +
    '    procedure '#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';

procedure TLspCompletionProposalTests.OverrideItemsReadsEachFileOnce;
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  Reads: TDictionary<string, Integer>;
  Count: Integer;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cOverrideUnitBasis, cOverrideBasisFile, nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(cOverrideUnitMitte, cOverrideMitteFile, nil));
  Reads := TDictionary<string, Integer>.Create;
  Tree := TPascalParser.Parse(cOverrideText);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(OverrideAt(LookupOf(Resolver, nil, Tree, cOverrideText,
      function(const AFileName: string; out AText: string): Boolean
      var
        Seen: Integer;
      begin
        if not Reads.TryGetValue(UpperCase(AFileName), Seen) then
        begin
          Seen := 0;
        end;
        Reads.AddOrSetValue(UpperCase(AFileName), Seen + 1);
        Result := True;
        if SameText(AFileName, cOverrideBasisFile) then
        begin
          AText := cOverrideUnitBasis;
        end
        else if SameText(AFileName, cOverrideMitteFile) then
        begin
          AText := cOverrideUnitMitte;
        end
        else
        begin
          Result := False;
        end;
      end),
      PositionOf(cOverrideText,
      '    procedure '), Items));
    Assert.AreEqual('Moved Renamed Changed Cleared Sorted', Names(Items));
    // Vorher je Kandidat einmal (3 bzw. 2), jetzt je Datei einmal.
    Assert.AreEqual(2, Integer(Reads.Count));
    Assert.IsTrue(Reads.TryGetValue(UpperCase(cOverrideBasisFile), Count));
    Assert.AreEqual(1, Count);
    Assert.IsTrue(Reads.TryGetValue(UpperCase(cOverrideMitteFile), Count));
    Assert.AreEqual(1, Count);
  finally
    Resolver.Free;
    Tree.Free;
    Reads.Free;
  end;
end;

const
  FormUnitSteuer =
    'unit Steuer;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TControl = class'#13#10 +
    '  public'#13#10 +
    '    Caption: string;'#13#10 +
    '  end;'#13#10 +
    '  TForm = class(TControl)'#13#10 +
    '  end;'#13#10 +
    '  TButton = class(TControl)'#13#10 +
    '  end;'#13#10 +
    '  TBitBtn = class(TButton)'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';
  FormDfm =
    'object frmMain: TfrmMain'#13#10 +
    '  object btnSave: TButton'#13#10 +
    '    OnClick = btnAnyClick'#13#10 +
    '  end'#13#10 +
    '  object btnLoad: TBitBtn'#13#10 +
    '    OnClick = btnAnyClick'#13#10 +
    '    OnEnter = btnAnyClick'#13#10 +
    '  end'#13#10 +
    'end';

/// <summary>Formular-Unit; ABody steht in Zeile 13 im Rumpf von TfrmMain.FormCreate, AClass in Zeile 7 im
/// Klassenrumpf.</summary>
function FormSource(const AClass, ABody: string): string;
begin
  Result :=
    'unit Haupt;'#13#10 +                                  // 0
    'interface'#13#10 +                                    // 1
    'uses Steuer;'#13#10 +                                 // 2
    'type'#13#10 +                                         // 3
    '  TfrmMain = class(TForm)'#13#10 +                    // 4
    '    btnSave: TButton;'#13#10 +                        // 5
    '    btnLoad: TBitBtn;'#13#10 +                        // 6
    '    ' + AClass + #13#10 +                             // 7
    '    procedure FormCreate(Sender: TObject);'#13#10 +   // 8
    '  end;'#13#10 +                                       // 9
    'implementation'#13#10 +                               // 10
    '{$R *.dfm}'#13#10 +                                   // 11
    'procedure TfrmMain.FormCreate(Sender: TObject);'#13#10 + // 12
    'begin'#13#10 +                                        // 13
    '  ' + ABody + #13#10 +                                // 14
    'end;'#13#10 +
    'end.';
end;
procedure TLspCompletionProposalTests.ComponentItemsOutsideRoutineDoesNotReadForm;
var
  Text: string;
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  Reads: Integer;
  ReadForm: TCompletionReadText;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(FormUnitSteuer, 'C:\P\Steuer.pas', nil));
  Reads := 0;
  ReadForm :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      Inc(Reads);
      AText := FormDfm;
      Result := SameText(ExtractFileExt(AFileName), '.dfm');
    end;
  Resolver := TNameResolver.Create(FIndex);
  try
    // Im Klassenrumpf: keine Routine, also kein Lesezugriff.
    Text := FormSource('btn', '');
    Tree := TPascalParser.Parse(Text);
    try
      Assert.IsFalse(ComponentsAt(LookupOf(Resolver, nil, Tree, Text, ReadForm),
        TTextPosition.Create(7, 7), Items));
      Assert.AreEqual(0, Reads);
    finally
      Tree.Free;
    end;
    // In der Methode: einmal gelesen, beide Komponenten.
    Text := FormSource('', 'btn');
    Tree := TPascalParser.Parse(Text);
    try
      Assert.IsTrue(ComponentsAt(LookupOf(Resolver, nil, Tree, Text, ReadForm),
        TTextPosition.Create(14, 5), Items));
      Assert.AreEqual(1, Reads);
      Assert.AreEqual(2, Integer(Length(Items)));
      Assert.AreEqual('btnSave', Items[0].Name);
      Assert.AreEqual('frmMain', Items[0].Form);
      Assert.AreEqual('TfrmMain', Items[0].Container);
    finally
      Tree.Free;
    end;
  finally
    Resolver.Free;
  end;
end;
procedure TLspCompletionProposalTests.ComponentItemsSecondRequestUsesCache;
var
  Folder, UnitFile, DfmFile, Text, Answer: string;
  Store: IDocumentStore;
  Completion: TLspCompletion;
  Dispatcher: TJsonRpcDispatcher;
  Reads, Id: Integer;

  function Ask: string;
  var
    Request, Response: TJSONObject;
  begin
    Inc(Id);
    Request := TJSONObject.ParseJSONValue('{"jsonrpc":"2.0","id":' + IntToStr(Id) +
      ',"method":"textDocument/completion","params":{"textDocument":{"uri":"' +
      TDocumentUris.FromPath(UnitFile).Replace('\', '\\') + '"},"position":{"line":14,"character":5}}}') as TJSONObject;
    try
      Response := Dispatcher.DispatchMessage(Request);
      try
        Result := Response.ToJSON;
      finally
        Response.Free;
      end;
    finally
      Request.Free;
    end;
  end;

begin
  Folder := TPath.Combine(TPath.GetTempPath, 'DpccFormCache' + IntToStr(Random(1000000)));
  ForceDirectories(Folder);
  UnitFile := TPath.Combine(Folder, 'Haupt.pas');
  DfmFile := TPath.Combine(Folder, 'Haupt.dfm');
  TFile.WriteAllText(DfmFile, FormDfm);
  Text := FormSource('', 'btn');
  FIndex.AddUnit(TIndexExtractor.ExtractText(FormUnitSteuer, TPath.Combine(Folder, 'Steuer.pas'), nil));
  Store := TDocumentStore.Create;
  Store.Open(TDocumentUris.FromPath(UnitFile), 'delphi', 1, Text);
  Reads := 0;
  Id := 0;
  Completion := TLspCompletion.Create(Store, FIndex);
  Dispatcher := TJsonRpcDispatcher.Create;
  try
    Completion.Hooks.ReadText :=
      function(const AFileName: string; out AText: string): Boolean
      begin
        Result := SameText(AFileName, DfmFile) and FileExists(AFileName);
        if Result then
        begin
          Inc(Reads);
          AText := TFile.ReadAllText(AFileName, TEncoding.UTF8);
        end;
      end;
    Completion.Attach(Dispatcher);
    Answer := Ask;
    Assert.IsTrue(Answer.Contains('"btnSave"'), Answer);
    Assert.AreEqual(1, Reads);
    // Unveränderte Datei: kein weiterer Lesezugriff.
    Answer := Ask;
    Assert.IsTrue(Answer.Contains('"btnLoad"'), Answer);
    Assert.AreEqual(1, Reads);
    // Komponente umbenannt, Datei mit neuer Zeit: neu gelesen.
    TFile.WriteAllText(DfmFile, FormDfm.Replace('btnLoad', 'btnOpen'));
    FileSetDate(DfmFile, DateTimeToFileDate(Now + 1));
    Answer := Ask;
    Assert.AreEqual(2, Reads);
    // btnLoad bleibt als Feld der Klasse in der Liste, nur nicht mehr als Komponente des Formulars.
    Assert.IsTrue(Answer.Contains('"btnOpen"'), Answer);
  finally
    Dispatcher.Free;
    Completion.Free;
    TDirectory.Delete(Folder, True);
  end;
end;
procedure TLspCompletionProposalTests.SenderItemsFindsHeaderFarAboveAndSkipsLocalRoutines;
const
  Filler = 2100;
var
  Text, Body: string;
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TCompletionItems;
  ReadForm: TCompletionReadText;
  Index, Line: Integer;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(FormUnitSteuer, 'C:\P\Steuer.pas', nil));
  ReadForm :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := FormDfm;
      Result := SameText(ExtractFileExt(AFileName), '.dfm');
    end;
  // Lokale Prozedur zwischen Kopf und Cursor, dann mehr Zeilen, als die frühere Zeilensuche (2000) prüfte.
  Body := '';
  for Index := 1 to Filler do
  begin
    Body := Body + '  // Zeile'#13#10;
  end;
  Text :=
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Steuer;'#13#10 +
    'type'#13#10 +
    '  TfrmMain = class(TForm)'#13#10 +
    '    btnSave: TButton;'#13#10 +
    '    btnLoad: TBitBtn;'#13#10 +
    '    procedure btnAnyClick(Sender: TObject);'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TfrmMain.btnAnyClick(Sender: TObject);'#13#10 +
    '  procedure Innen(A: Integer);'#13#10 +
    '  begin'#13#10 +
    '  end;'#13#10 +
    'begin'#13#10 +
    Body +
    '  Sender.Cap'#13#10 +
    'end;'#13#10 +
    'end.';
  Line := 16 + Filler;
  Tree := TPascalParser.Parse(Text);
  Resolver := TNameResolver.Create(FIndex);
  try
    Assert.IsTrue(SendersAt(LookupOf(Resolver, FIndex, Tree, Text, ReadForm),
      TTextPosition.Create(Line, 12), TCompletionSenderCast.AsOperator, Items));
    Assert.AreEqual('Caption', Names(Items));
    Assert.AreEqual('TButton', Items.Items[0].Sender);
    // btnLoad hat zwei Ereignisse auf die Methode, zählt aber einmal.
    Assert.AreEqual('btnSave, btnLoad', Items.Items[0].SenderOf);
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;
procedure TLspCompletionProposalTests.BuiltinTypeNotShadowedByIndexEnum;
const
  UnitFremd =
    'unit Fremd;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  Integer = (Eins, Zwei);'#13#10 +
    'implementation'#13#10 +
    'end.';
  Text =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    'procedure Lauf;'#13#10 +
    'var'#13#10 +
    '  I: Integer;'#13#10 +
    'begin'#13#10 +
    '  I := '#13#10 +
    'end;'#13#10 +
    'end.';
var
  Tree: TSyntaxTree;
  Resolver: TNameResolver;
  Items: TArray<TCompletionItem>;
  SetMode: Boolean;
  Item: TCompletionItem;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(UnitFremd, 'C:\P\Fremd.pas', nil));
  Tree := TPascalParser.Parse(Text);
  Resolver := TNameResolver.Create(FIndex);
  try
    if EnumAt(LookupOf(Resolver, FIndex, Tree, Text,
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := UnitFremd;
        Result := SameText(AFileName, 'C:\P\Fremd.pas');
      end), PositionOf(Text, '  I := '), Items, SetMode) then
    begin
      for Item in Items do
      begin
        Assert.AreNotEqual('Eins', Item.Name);
      end;
    end;
    Assert.IsFalse(SetMode);
  finally
    Resolver.Free;
    Tree.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TLspCompletionProposalTests);

end.
