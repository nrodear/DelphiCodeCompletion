unit dpcc.Common.Lsp.DeclareLocal.Tests;

// Lokale Variable aus Zuweisung deklarieren, Server: Anfrage dpcc/declareLocal (Befehl „Anweisung
// vervollständigen“) und Eintrag „var Name: Typ anlegen“ in textDocument/completion, beide über den Dispatcher.
// Typen der rechten Seite (Literale, Konstruktor, Funktionsergebnis, Property einer Kette, Parameter, generischer
// Konstruktor), kein Angebot bei bekanntem Namen, Prozedur, Typname und ladendem Index, uses-Eintrag nur mit
// completion.autoUses, Eintrag der Liste nur hinter dem Namen oder am Ende der Anweisung.

interface

uses
  DUnitX.TestFramework,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.DeclareLocal;

type
  [TestFixture]
  TLspDeclareLocalTests = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDeclareLocal: TLspDeclareLocal;
    FDispatcher: TJsonRpcDispatcher;
    FId: Integer;
    /// <summary>Ergebnis von AMethod mit AParams über den Dispatcher; gehört dem Aufrufer.</summary>
    function Ask(const AMethod, AParams: string): TJSONValue;
    /// <summary>Öffnet AText ohne "|" und liefert textDocument und position der Schreibmarke als JSON-Paare.
    /// </summary>
    function Place(const AText: string): string;
    /// <summary>Antwort von dpcc/declareLocal an der Schreibmarke; gehört dem Aufrufer.</summary>
    function Declare(const AText: string): TJSONValue;
    /// <summary>Typ der Antwort von dpcc/declareLocal; '' bei null.</summary>
    function DeclaredType(const AText: string): string;
    /// <summary>Eintrag mit data.action declareLocal aus textDocument/completion (Kopie, gehört dem Aufrufer);
    /// nil ohne.</summary>
    function ListItem(const AText: string): TJSONObject;
  public
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LiteralTypes;
    [Test]
    procedure ConstructorGivesItsType;
    [Test]
    procedure GenericConstructorKeepsSourceText;
    [Test]
    procedure FunctionResultType;
    [Test]
    procedure PropertyOfChainType;
    [Test]
    procedure ParameterType;
    [Test]
    procedure NothingForProcedureOrTypeName;
    [Test]
    procedure NothingForNilOrSet;
    [Test]
    procedure NothingForKnownNames;
    [Test]
    procedure NothingForField;
    [Test]
    procedure NothingWhileIndexLoads;
    [Test]
    procedure NothingInsideWithOrAnonymousMethod;
    /// <summary>Antwort mit name, type und edits; ohne var-Abschnitt ein neuer vor begin.</summary>
    [Test]
    procedure RequestAnswersEdits;
    [Test]
    procedure CommandWorksAnywhereInLine;
    [Test]
    procedure UsesEntryForTypeOfOtherUnit;
    [Test]
    procedure NothingWithoutAutoUsesWhenUnitMissing;
    /// <summary>Ohne textDocument: Fehler; ohne geöffnetes Dokument: null.</summary>
    [Test]
    procedure MissingFieldsAndClosedDocument;
    [Test]
    procedure ListItemAtStatementEnd;
    [Test]
    procedure ListItemAfterName;
    [Test]
    procedure NoListItemElsewhere;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Configuration.Contract;

const
  CRLF = #13#10;
  cHauptFile = 'C:\P\Haupt.pas';
  cBasisFile = 'C:\P\Basis.pas';
  cWerkzeugFile = 'C:\P\Werkzeug.pas';
  cUnitBasis =
    'unit Basis;' + CRLF +
    'interface' + CRLF +
    'type' + CRLF +
    '  TProtokoll = class' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF +
    'end.';
  cUnitWerkzeug =
    'unit Werkzeug;' + CRLF +
    'interface' + CRLF +
    'uses' + CRLF +
    '  Basis;' + CRLF +
    'function NeuesProtokoll: TProtokoll;' + CRLF +
    'implementation' + CRLF +
    'function NeuesProtokoll: TProtokoll;' + CRLF +
    'begin' + CRLF +
    '  Result := nil;' + CRLF +
    'end;' + CRLF +
    'end.';

/// <summary>Unit Haupt mit eigenen Typen; Routine Start(ADaten, AZahl) mit ALocals (samt var, '' ohne) und Rumpf
/// ABody, Methode TZaehler.Erhoehen mit Rumpf AMethodBody.</summary>
function Source(const ALocals, ABody: string; const AMethodBody: string = '  FWert := 1;'): string;
begin
  Result :=
    'unit Haupt;' + CRLF +
    'interface' + CRLF +
    'type' + CRLF +
    '  TField = class' + CRLF +
    '  private' + CRLF +
    '    function GetAsString: string;' + CRLF +
    '  public' + CRLF +
    '    property AsString: string read GetAsString;' + CRLF +
    '  end;' + CRLF +
    '  TDataSet = class' + CRLF +
    '  public' + CRLF +
    '    function FieldByName(const AName: string): TField;' + CRLF +
    '  end;' + CRLF +
    '  TKunde = class' + CRLF +
    '  public' + CRLF +
    '    constructor Create;' + CRLF +
    '  end;' + CRLF +
    '  TListe<T> = class' + CRLF +
    '  public' + CRLF +
    '    constructor Create;' + CRLF +
    '  end;' + CRLF +
    '  TZaehler = class' + CRLF +
    '  private' + CRLF +
    '    FWert: Integer;' + CRLF +
    '    procedure Erhoehen;' + CRLF +
    '  end;' + CRLF +
    'function Anzahl: Integer;' + CRLF +
    'procedure Melden;' + CRLF +
    'implementation' + CRLF +
    'uses' + CRLF +
    '  Werkzeug;' + CRLF +
    'var' + CRLF +
    '  Gesamt: Integer;' + CRLF +
    'procedure TZaehler.Erhoehen;' + CRLF +
    'begin' + CRLF +
    AMethodBody + CRLF +
    'end;' + CRLF +
    'procedure Start(ADaten: TDataSet; AZahl: Integer);' + CRLF +
    ALocals +
    'begin' + CRLF +
    ABody + CRLF +
    'end;' + CRLF +
    'end.';
end;

{ TLspDeclareLocalTests }

procedure TLspDeclareLocalTests.WarmUpFirstUse;
begin
  Setup;
  try
    LiteralTypes;
  finally
    TearDown;
  end;
end;

procedure TLspDeclareLocalTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FIndex.AddUnit(TIndexExtractor.ExtractText(cUnitBasis, cBasisFile, nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(cUnitWerkzeug, cWerkzeugFile, nil));
  FStore := TDocumentStore.Create;
  FCompletion := TLspCompletion.Create(FStore, FIndex);
  FDeclareLocal := TLspDeclareLocal.Create(FStore, FIndex, nil, FCompletion);
  FId := 0;
  FDispatcher := TJsonRpcDispatcher.Create;
  FCompletion.Attach(FDispatcher);
  FDeclareLocal.Attach(FDispatcher);
end;

procedure TLspDeclareLocalTests.TearDown;
begin
  FDispatcher.Free;
  FDeclareLocal.Free;
  FCompletion.Free;
  FStore := nil;
  FIndex := nil;
end;

function TLspDeclareLocalTests.Ask(const AMethod, AParams: string): TJSONValue;
var
  mRequest, mResponse: TJSONObject;
begin
  Inc(FId);
  mRequest := TJSONObject.ParseJSONValue('{"jsonrpc":"2.0","id":' + IntToStr(FId) + ',"method":"' + AMethod +
    '","params":' + AParams + '}') as TJSONObject;
  try
    mResponse := FDispatcher.DispatchMessage(mRequest);
  finally
    mRequest.Free;
  end;
  Assert.IsNotNull(mResponse);
  try
    Assert.IsNotNull(mResponse.GetValue('result'), mResponse.ToJSON);
    Result := mResponse.GetValue('result').Clone as TJSONValue;
  finally
    mResponse.Free;
  end;
end;

function TLspDeclareLocalTests.Place(const AText: string): string;
var
  mMarker, mIndex, mLine, mLineStart: Integer;
  mUri: string;
begin
  mMarker := Pos('|', AText);
  Assert.IsTrue(mMarker > 0, 'Schreibmarke "|" fehlt');
  mLine := 0;
  mLineStart := 1;
  for mIndex := 1 to mMarker - 1 do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
      mLineStart := mIndex + 1;
    end;
  end;
  mUri := TDocumentUris.FromPath(cHauptFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, Copy(AText, 1, mMarker - 1) + Copy(AText, mMarker + 1, MaxInt));
  Result := '"textDocument":{"uri":"' + mUri.Replace('\', '\\') + '"},"position":{"line":' + IntToStr(mLine) +
    ',"character":' + IntToStr(mMarker - mLineStart) + '}';
end;

function TLspDeclareLocalTests.Declare(const AText: string): TJSONValue;
begin
  Result := Ask(TLspDeclareLocal.cMethod, '{' + Place(AText) + '}');
end;

function TLspDeclareLocalTests.DeclaredType(const AText: string): string;
var
  mAnswer: TJSONValue;
begin
  Result := '';
  mAnswer := Declare(AText);
  try
    if mAnswer is TJSONObject then
    begin
      Result := TJSONObject(mAnswer).GetValue<string>('type');
    end;
  finally
    mAnswer.Free;
  end;
end;

function TLspDeclareLocalTests.ListItem(const AText: string): TJSONObject;
var
  mList: TJSONValue;
  mItems: TJSONArray;
  mIndex: Integer;
  mAction: string;
begin
  Result := nil;
  mList := Ask('textDocument/completion', '{' + Place(AText) + '}');
  try
    if not ((mList is TJSONObject) and (TJSONObject(mList).GetValue('items') is TJSONArray)) then
    begin
      Exit;
    end;
    mItems := TJSONArray(TJSONObject(mList).GetValue('items'));
    for mIndex := 0 to mItems.Count - 1 do
    begin
      if mItems.Items[mIndex].TryGetValue<string>('data.action', mAction) and (mAction = 'declareLocal') then
      begin
        Exit(mItems.Items[mIndex].Clone as TJSONObject);
      end;
    end;
  finally
    mList.Free;
  end;
end;

procedure TLspDeclareLocalTests.LiteralTypes;
begin
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Wert := 5;|')));
  Assert.AreEqual('Double', DeclaredType(Source('', '  Wert := 1.5;|')));
  Assert.AreEqual('string', DeclaredType(Source('', '  Wert := ''Text'';|')));
  Assert.AreEqual('Char', DeclaredType(Source('', '  Wert := ''a'';|')));
  Assert.AreEqual('Boolean', DeclaredType(Source('', '  Wert := True;|')));
end;

procedure TLspDeclareLocalTests.ConstructorGivesItsType;
begin
  Assert.AreEqual('TKunde', DeclaredType(Source('', '  Kunde := TKunde.Create;|')));
  Assert.AreEqual('TKunde', DeclaredType(Source('', '  Kunde := TKunde.Create();|')), 'mit Klammern');
end;

procedure TLspDeclareLocalTests.GenericConstructorKeepsSourceText;
begin
  Assert.AreEqual('TListe<TKunde>', DeclaredType(Source('', '  Liste := TListe<TKunde>.Create;|')));
end;

procedure TLspDeclareLocalTests.FunctionResultType;
begin
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Wert := Anzahl();|')));
end;

procedure TLspDeclareLocalTests.PropertyOfChainType;
begin
  Assert.AreEqual('string', DeclaredType(Source('', '  Name := ADaten.FieldByName(''X'').AsString;|')));
  Assert.AreEqual('TField', DeclaredType(Source('', '  Feld := ADaten.FieldByName(''X'');|')), 'Funktion');
end;

procedure TLspDeclareLocalTests.ParameterType;
begin
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Kopie := AZahl;|')));
  Assert.AreEqual('TDataSet', DeclaredType(Source('', '  Daten := ADaten;|')));
end;

procedure TLspDeclareLocalTests.NothingForProcedureOrTypeName;
begin
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := Melden();|')), 'Prozedur');
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := TKunde;|')), 'Typname');
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := Unbekannt;|')), 'unbekannter Ausdruck');
end;

procedure TLspDeclareLocalTests.NothingForNilOrSet;
begin
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := nil;|')), 'nil');
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := [];|')), 'leere Menge');
end;

procedure TLspDeclareLocalTests.NothingForKnownNames;
begin
  Assert.AreEqual('', DeclaredType(Source('', '  AZahl := 5;|')), 'Parameter');
  Assert.AreEqual('', DeclaredType(Source('', '  Gesamt := 5;|')), 'Variable der Unit');
  Assert.AreEqual('', DeclaredType(Source('var' + CRLF + '  Wert: Integer;' + CRLF, '  Wert := 5;|')), 'lokal');
  Assert.AreEqual('', DeclaredType(Source('', '  Anzahl := 5;|')), 'Routine');
  Assert.AreEqual('', DeclaredType(Source('', '  TKunde := 5;|')), 'Typ');
  Assert.AreEqual('', DeclaredType(Source('', '  Werkzeug := 5;|')), 'Unit');
end;

procedure TLspDeclareLocalTests.NothingForField;
begin
  Assert.AreEqual('', DeclaredType(Source('', '  Start(nil, 1);', '  FWert := 5;|')), 'Feld');
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Start(nil, 1);', '  Neu := 5;|')), 'neuer Name');
end;

procedure TLspDeclareLocalTests.NothingWhileIndexLoads;
begin
  FCompletion.Hooks.IndexingFor :=
    function: Boolean
    begin
      Result := True;
    end;
  Assert.AreEqual('', DeclaredType(Source('', '  Wert := 5;|')));
end;

procedure TLspDeclareLocalTests.NothingInsideWithOrAnonymousMethod;
begin
  Assert.AreEqual('', DeclaredType(Source('', '  with ADaten do' + CRLF + '    Wert := 5;|')), 'with');
  Assert.AreEqual('', DeclaredType(Source('', '  TThread.Queue(nil, procedure' + CRLF + '    begin' + CRLF +
    '      Wert := 5;|' + CRLF + '    end);')), 'anonyme Methode');
end;

procedure TLspDeclareLocalTests.RequestAnswersEdits;
var
  mAnswer: TJSONValue;
  mEdits: TJSONArray;
begin
  mAnswer := Declare(Source('', '  Kunde := TKunde.Create;|'));
  try
    Assert.IsTrue(mAnswer is TJSONObject, mAnswer.ToJSON);
    Assert.AreEqual('Kunde', TJSONObject(mAnswer).GetValue<string>('name'));
    Assert.AreEqual('TKunde', TJSONObject(mAnswer).GetValue<string>('type'));
    mEdits := TJSONObject(mAnswer).GetValue('edits') as TJSONArray;
    Assert.AreEqual(1, mEdits.Count);
    Assert.AreEqual('var' + CRLF + '  Kunde: TKunde;' + CRLF, mEdits.Items[0].GetValue<string>('newText'));
    Assert.AreEqual(0, mEdits.Items[0].GetValue<Integer>('range.start.character'));
    Assert.AreEqual(mEdits.Items[0].GetValue<Integer>('range.start.line'),
      mEdits.Items[0].GetValue<Integer>('range.end.line'), 'reine Einfügung');
  finally
    mAnswer.Free;
  end;
  mAnswer := Declare(Source('var' + CRLF + '  A: Integer;' + CRLF, '  Kunde := TKunde.Create;|'));
  try
    Assert.AreEqual(CRLF + '  Kunde: TKunde;', ((mAnswer as TJSONObject).GetValue('edits') as TJSONArray).Items[0]
      .GetValue<string>('newText'), 'an den var-Abschnitt');
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclareLocalTests.CommandWorksAnywhereInLine;
begin
  Assert.AreEqual('Integer', DeclaredType(Source('', '  We|rt := 5;')), 'im Namen');
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Wert := |5')), 'im Ausdruck, ohne Semikolon');
end;

procedure TLspDeclareLocalTests.UsesEntryForTypeOfOtherUnit;
var
  mAnswer: TJSONValue;
  mEdits: TJSONArray;
begin
  mAnswer := Declare(Source('', '  Protokoll := NeuesProtokoll();|'));
  try
    Assert.IsTrue(mAnswer is TJSONObject, mAnswer.ToJSON);
    Assert.AreEqual('TProtokoll', TJSONObject(mAnswer).GetValue<string>('type'));
    mEdits := TJSONObject(mAnswer).GetValue('edits') as TJSONArray;
    Assert.AreEqual(2, mEdits.Count, mAnswer.ToJSON);
    Assert.IsTrue(Pos('Basis', mEdits.Items[0].GetValue<string>('newText')) > 0, 'uses zuerst');
    Assert.IsTrue(Pos('Protokoll: TProtokoll;', mEdits.Items[1].GetValue<string>('newText')) > 0,
      'Deklaration danach');
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclareLocalTests.NothingWithoutAutoUsesWhenUnitMissing;
begin
  FCompletion.Hooks.SettingsFor :=
    function(const AUri: string): TCompletionSettings
    begin
      Result := TCompletionSettings.Default;
      Result.AutoUses := False;
    end;
  Assert.AreEqual('', DeclaredType(Source('', '  Protokoll := NeuesProtokoll();|')), 'Unit fehlt');
  Assert.AreEqual('Integer', DeclaredType(Source('', '  Wert := 5;|')), 'ohne uses unberührt');
end;

procedure TLspDeclareLocalTests.MissingFieldsAndClosedDocument;
var
  mRequest, mResponse: TJSONObject;
  mAnswer: TJSONValue;
begin
  mRequest := TJSONObject.ParseJSONValue('{"jsonrpc":"2.0","id":99,"method":"' + TLspDeclareLocal.cMethod +
    '","params":{}}') as TJSONObject;
  try
    mResponse := FDispatcher.DispatchMessage(mRequest);
    try
      Assert.IsNotNull(mResponse.GetValue('error'), 'Fehler ohne Felder');
    finally
      mResponse.Free;
    end;
  finally
    mRequest.Free;
  end;
  mAnswer := Ask(TLspDeclareLocal.cMethod, '{"textDocument":{"uri":"file:///C:/P/Zu.pas"},' +
    '"position":{"line":0,"character":0}}');
  try
    Assert.IsTrue(mAnswer is TJSONNull);
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclareLocalTests.ListItemAtStatementEnd;
var
  mItem: TJSONObject;
begin
  mItem := ListItem(Source('', '  Wert := 5;|'));
  try
    Assert.IsNotNull(mItem, 'Eintrag fehlt');
    Assert.IsTrue(Pos('var Wert: Integer', mItem.GetValue<string>('label')) > 0,
      mItem.GetValue<string>('label'));
    Assert.AreEqual('Wert := 5;', mItem.GetValue<string>('textEdit.newText'), 'Zeile bleibt');
    Assert.AreEqual(1, (mItem.GetValue('additionalTextEdits') as TJSONArray).Count);
    Assert.AreEqual('var' + CRLF + '  Wert: Integer;' + CRLF,
      (mItem.GetValue('additionalTextEdits') as TJSONArray).Items[0].GetValue<string>('newText'));
  finally
    mItem.Free;
  end;
end;

procedure TLspDeclareLocalTests.ListItemAfterName;
var
  mItem: TJSONObject;
begin
  mItem := ListItem(Source('', '  Wert| := ''Text'';'));
  try
    Assert.IsNotNull(mItem, 'Eintrag fehlt');
    Assert.IsTrue(Pos('var Wert: string', mItem.GetValue<string>('label')) > 0,
      mItem.GetValue<string>('label'));
    Assert.AreEqual('Wert', mItem.GetValue<string>('textEdit.newText'), 'Zeile bleibt');
  finally
    mItem.Free;
  end;
end;

procedure TLspDeclareLocalTests.NoListItemElsewhere;
var
  mItem: TJSONObject;
begin
  mItem := ListItem(Source('', '  Wert := |5;'));
  Assert.IsNull(mItem, 'im Ausdruck');
  mItem := ListItem(Source('', '  AZahl := 5;|'));
  Assert.IsNull(mItem, 'bekannter Name');
  mItem := ListItem(Source('', '  Wert := 5;' + CRLF + '  |'));
  Assert.IsNull(mItem, 'nächste Zeile');
end;

initialization
  TDUnitX.RegisterTestFixture(TLspDeclareLocalTests);

end.
