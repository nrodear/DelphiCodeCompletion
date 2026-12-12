unit dpcc.Common.Lsp.CallArguments.Tests;

// Argumente vorbelegen (K2, Schritt 2), Server: Anfrage dpcc/callArguments über den Dispatcher mit data des
// Listeneintrags aus textDocument/completion, wie sie der Client nach completionItem/resolve schickt. Lokale
// Variable passenden Typs, Rückfall auf den Parameternamen, Überladungen, Vorgabewerte, var-Parameter ohne
// Konstanten, Felder der eigenen Klasse und Routinen ohne Parameter. Geerbte Mitglieder aus einer anderen Unit und
// nur verträgliche Typen (Integer für Word) nur bei passendem Namen (EncodeDate im Formular).

interface

uses
  DUnitX.TestFramework,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.CallArguments;

type
  [TestFixture]
  TLspCallArgumentsTests = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FCallArguments: TLspCallArguments;
    FDispatcher: TJsonRpcDispatcher;
    FId: Integer;
    /// <summary>Ergebnis von AMethod mit AParams über den Dispatcher; gehört dem Aufrufer.</summary>
    function Ask(const AMethod, AParams: string): TJSONValue;
    /// <summary>Öffnet AText ohne "|", holt an dieser Stelle die Liste, nimmt data des Eintrags ALabel und fragt
    /// damit dpcc/callArguments; Ergebnis ist snippet, AReason der Grund bei leerem snippet.</summary>
    function Arguments(const AText, ALabel: string; out AReason: string): string; overload;
    function Arguments(const AText, ALabel: string): string; overload;
  public
    /// <summary>Einmal-Belegungen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Lokale Variable passenden Typs, gleicher Name zuerst; Integer passt zu Double und ein Nachfahr zur
    /// Basisklasse nur bei passendem Namen, sonst steht der Parametername.</summary>
    [Test]
    procedure ChoosesLocalOfMatchingType;
    /// <summary>Ohne passenden Bezeichner steht der Parametername; Double passt nicht zu Integer.</summary>
    [Test]
    procedure FallsBackToParameterName;
    [Test]
    procedure OverloadedRoutineGivesNothing;
    [Test]
    procedure OmitsParametersWithDefault;
    /// <summary>Weder eine typisierte Konstante noch ein const-Parameter steht als var-Argument; als
    /// Wertargument schon.</summary>
    [Test]
    procedure VarParameterTakesNoConstant;
    [Test]
    procedure MethodTakesFieldOfOwnClass;
    [Test]
    procedure RoutineWithoutParametersGivesNothing;
    /// <summary>Wie TfrmOrders.OpenSearchFile: Geerbte Mitglieder aus einer anderen Unit nur bei passendem Namen,
    /// auch bei exakt gleichem Typ, Integer für Word nur mit Namensbezug; sonst EncodeDate(Year, Month, Day).
    /// Eigene Felder exakt gleichen Typs gelten ohne Namensbezug.</summary>
    [Test]
    procedure InheritedMembersOfOtherUnitNeedSameName;
    /// <summary>Ohne data: Fehler; ohne geöffnetes Dokument: null.</summary>
    [Test]
    procedure MissingDataAndClosedDocument;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  cHauptFile = 'C:\P\Haupt.pas';
  cFormenFile = 'C:\P\Formen.pas';
  cVar = 'var'#13#10;
  /// <summary>Wie die VCL: geschützte Felder und eine Property, die nicht zu EncodeDate passen.</summary>
  cUnitFormen =
    'unit Formen;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TControl = class'#13#10 +
    '  private'#13#10 +
    '    FLeft: Integer;'#13#10 +
    '  public'#13#10 +
    '    property Left: Integer read FLeft;'#13#10 +
    '  end;'#13#10 +
    '  TCustomForm = class(TControl)'#13#10 +
    '  protected'#13#10 +
    '    FClientWidth: Integer;'#13#10 +
    '    FClientHeight: Integer;'#13#10 +
    '    FTag: Word;'#13#10 +
    '  end;'#13#10 +
    '  TDatumsForm = class(TCustomForm)'#13#10 +
    '  protected'#13#10 +
    '    FMonth: Word;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'end.';

/// <summary>Unit Haupt mit ADeclarations im implementation-Teil vor der Routine Start(AParameters), deren Rumpf
/// ABody ist; ALocals steht samt var bzw. const vor ihrem begin ('' ohne).</summary>
function Source(const ADeclarations, AParameters, ALocals, ABody: string): string;
begin
  Result :=
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    ADeclarations +
    'procedure Start(' + AParameters + ');'#13#10 +
    ALocals +
    'begin'#13#10 +
    ABody + #13#10 +
    'end;'#13#10 +
    'end.';
end;

/// <summary>Unit Haupt mit dem Formular TfrmOrders (Vorfahr AAncestor aus Formen, eigene Felder AFields) und
/// EncodeDate; die Stelle steht in OpenSearchFile nach "EncodeD".</summary>
function FormSource(const AAncestor, AFields: string): string;
begin
  Result :=
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'uses Formen;'#13#10 +
    'type'#13#10 +
    '  TfrmOrders = class(' + AAncestor + ')'#13#10 +
    '  private'#13#10 +
    AFields +
    '    procedure OpenSearchFile;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'function EncodeDate(Year, Month, Day: Word): Double;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TfrmOrders.OpenSearchFile;'#13#10 +
    'begin'#13#10 +
    '  EncodeD|'#13#10 +
    'end;'#13#10 +
    'end.';
end;

{ TLspCallArgumentsTests }

procedure TLspCallArgumentsTests.WarmUpFirstUse;
begin
  Setup;
  try
    ChoosesLocalOfMatchingType;
  finally
    TearDown;
  end;
end;

procedure TLspCallArgumentsTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FStore := TDocumentStore.Create;
  FCompletion := TLspCompletion.Create(FStore, FIndex);
  FCallArguments := TLspCallArguments.Create(FStore, FIndex, nil, FCompletion);
  FId := 0;
  FDispatcher := TJsonRpcDispatcher.Create;
  FCompletion.Attach(FDispatcher);
  FCallArguments.Attach(FDispatcher);
end;

procedure TLspCallArgumentsTests.TearDown;
begin
  FDispatcher.Free;
  FCallArguments.Free;
  FCompletion.Free;
  FStore := nil;
  FIndex := nil;
end;

function TLspCallArgumentsTests.Ask(const AMethod, AParams: string): TJSONValue;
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

function TLspCallArgumentsTests.Arguments(const AText, ALabel: string; out AReason: string): string;
var
  mMarker, mIndex, mLine, mLineStart: Integer;
  mUri, mPlace, mData: string;
  mList, mAnswer: TJSONValue;
  mItems: TJSONArray;
  mItem: TJSONObject;
begin
  mMarker := Pos('|', AText);
  Assert.IsTrue(mMarker > 0, 'Marker "|" fehlt');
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
  mPlace := '"textDocument":{"uri":"' + mUri.Replace('\', '\\') + '"},"position":{"line":' + IntToStr(mLine) +
    ',"character":' + IntToStr(mMarker - mLineStart) + '}';
  mData := '';
  mList := Ask('textDocument/completion', '{' + mPlace + '}');
  try
    mItems := (mList as TJSONObject).GetValue('items') as TJSONArray;
    for mIndex := 0 to mItems.Count - 1 do
    begin
      mItem := mItems.Items[mIndex] as TJSONObject;
      if (mItem.GetValue<string>('label') = ALabel) and (mItem.GetValue('data') is TJSONObject) then
      begin
        mData := mItem.GetValue('data').ToJSON;
        Break;
      end;
    end;
    Assert.AreNotEqual('', mData, ALabel + ' fehlt in ' + mList.ToJSON);
  finally
    mList.Free;
  end;
  mAnswer := Ask(TLspCallArguments.cMethod, '{' + mPlace + ',"data":' + mData + '}');
  try
    Result := (mAnswer as TJSONObject).GetValue<string>('snippet');
    AReason := (mAnswer as TJSONObject).GetValue<string>('reason', '');
  finally
    mAnswer.Free;
  end;
end;

function TLspCallArgumentsTests.Arguments(const AText, ALabel: string): string;
var
  mReason: string;
begin
  Result := Arguments(AText, ALabel, mReason);
end;

procedure TLspCallArgumentsTests.ChoosesLocalOfMatchingType;
const
  cDeclarations =
    'type'#13#10 +
    '  TBasis = class'#13#10 +
    '  end;'#13#10 +
    '  TKunde = class(TBasis)'#13#10 +
    '  end;'#13#10 +
    'procedure Laden(AKunde: TKunde; AIndex: Integer; const AName: string);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Rechne(AFaktor: Double);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Merke(ABasis: TBasis);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
  cVars =
    cVar +
    '  Text: string;'#13#10 +
    '  Kunde: TKunde;'#13#10 +
    '  Index: Integer;'#13#10;
  cNamed =
    cVars +
    '  Faktor: Integer;'#13#10 +
    '  Basis: TKunde;'#13#10;
var
  mReason: string;
begin
  // AIndex: Der lokale Index (gleicher Name ohne A) vor dem Parameter AAnzahl.
  Assert.AreEqual('${1:Kunde}, ${2:Index}, ${3:Text}',
    Arguments(Source(cDeclarations, 'AAnzahl: Integer', cVars, '  Lad|'), 'Laden', mReason));
  Assert.AreEqual('', mReason);
  // Integer passt zu Double (TypeFits), aber nur mit Namensbezug: weder Index noch AAnzahl, wohl aber Faktor.
  Assert.AreEqual('${1:AFaktor}', Arguments(Source(cDeclarations, 'AAnzahl: Integer', cVars, '  Rech|'), 'Rechne'));
  Assert.AreEqual('${1:Faktor}', Arguments(Source(cDeclarations, 'AAnzahl: Integer', cNamed, '  Rech|'),
    'Rechne'));
  // Nachfahr der Basisklasse (TypeDescendsFrom), ebenso nur mit Namensbezug.
  Assert.AreEqual('${1:ABasis}', Arguments(Source(cDeclarations, 'AAnzahl: Integer', cVars, '  Merk|'), 'Merke'));
  Assert.AreEqual('${1:Basis}', Arguments(Source(cDeclarations, 'AAnzahl: Integer', cNamed, '  Merk|'), 'Merke'));
end;

procedure TLspCallArgumentsTests.FallsBackToParameterName;
const
  cDeclarations =
    'type'#13#10 +
    '  TKunde = class'#13#10 +
    '  end;'#13#10 +
    'procedure Laden(AKunde: TKunde; AIndex: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
begin
  Assert.AreEqual('${1:AKunde}, ${2:AIndex}', Arguments(Source(cDeclarations, '',
    cVar + '  Wert: Double;'#13#10'  Name: string;'#13#10, '  Lad|'), 'Laden'));
end;

procedure TLspCallArgumentsTests.OverloadedRoutineGivesNothing;
const
  cDeclarations =
    'procedure Zeige(AWert: Integer); overload;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Zeige(const AText: string); overload;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
var
  mReason: string;
begin
  Assert.AreEqual('', Arguments(Source(cDeclarations, '', cVar + '  Zahl: Integer;'#13#10, '  Zei|'), 'Zeige',
    mReason));
  Assert.AreEqual(TLspCallArguments.cReasonOverloads, mReason);
end;

procedure TLspCallArgumentsTests.OmitsParametersWithDefault;
const
  cDeclarations =
    'procedure Laden(AIndex: Integer; const AName: string = ''''; AAnzahl: Integer = 0);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
begin
  Assert.AreEqual('${1:Index}', Arguments(Source(cDeclarations, '',
    cVar + '  Name: string;'#13#10'  Index: Integer;'#13#10, '  Lad|'), 'Laden'));
end;

procedure TLspCallArgumentsTests.VarParameterTakesNoConstant;
const
  cDeclarations =
    'procedure Erhoehe(var AWert: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Zeige(AWert: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
  cConstants =
    'const'#13#10 +
    '  cStart: Integer = 1;'#13#10;
begin
  // Typisierte Konstante und const-Parameter: nicht als var-Argument.
  Assert.AreEqual('${1:AWert}', Arguments(Source(cDeclarations, 'const AStart: Integer', cConstants, '  Erh|'),
    'Erhoehe'));
  // Als Wertargument schon; die lokale Konstante vor dem Parameter.
  Assert.AreEqual('${1:cStart}', Arguments(Source(cDeclarations, 'const AStart: Integer', cConstants, '  Zei|'),
    'Zeige'));
  // Ein Parameter ohne const und eine Variable sind zuweisbar.
  Assert.AreEqual('${1:AStart}', Arguments(Source(cDeclarations, 'AStart: Integer', cConstants, '  Erh|'),
    'Erhoehe'));
  Assert.AreEqual('${1:Zahl}', Arguments(Source(cDeclarations, 'const AStart: Integer',
    cConstants + cVar + '  Zahl: Integer;'#13#10, '  Erh|'), 'Erhoehe'));
end;

procedure TLspCallArgumentsTests.MethodTakesFieldOfOwnClass;
const
  cText =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TListe = class'#13#10 +
    '  private'#13#10 +
    '    FAnzahl: Integer;'#13#10 +
    '    FName: string;'#13#10 +
    '    procedure Setze(ACount: Integer; const AText: string);'#13#10 +
    '    procedure Laden;'#13#10 +
    '  public'#13#10 +
    '    property Anzahl: Integer read FAnzahl;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    'procedure TListe.Setze(ACount: Integer; const AText: string);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure TListe.Laden;'#13#10 +
    'begin'#13#10 +
    '  Setz|'#13#10 +
    'end;'#13#10 +
    'end.';
begin
  Assert.AreEqual('${1:FAnzahl}, ${2:FName}', Arguments(cText, 'Setze'));
end;

procedure TLspCallArgumentsTests.RoutineWithoutParametersGivesNothing;
const
  cDeclarations =
    'procedure Leer;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Optional(AWert: Integer = 0);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
var
  mReason: string;
begin
  Assert.AreEqual('', Arguments(Source(cDeclarations, '', cVar + '  Zahl: Integer;'#13#10, '  Lee|'), 'Leer',
    mReason));
  Assert.AreEqual(TLspCallArguments.cReasonParameters, mReason);
  // Nur Parameter mit Vorgabewert: ebenfalls nichts.
  Assert.AreEqual('', Arguments(Source(cDeclarations, '', cVar + '  Zahl: Integer;'#13#10, '  Opti|'), 'Optional',
    mReason));
  Assert.AreEqual(TLspCallArguments.cReasonParameters, mReason);
end;

procedure TLspCallArgumentsTests.InheritedMembersOfOtherUnitNeedSameName;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cUnitFormen, cFormenFile, nil));
  // FClientWidth, FClientHeight und Left sind Integer ohne Namensbezug, FTag ist ein Word aus einer anderen Unit.
  Assert.AreEqual('${1:Year}, ${2:Month}, ${3:Day}', Arguments(FormSource('TCustomForm', ''), 'EncodeDate'));
  // Ein geerbtes Feld aus einer anderen Unit mit passendem Namen gilt.
  Assert.AreEqual('${1:Year}, ${2:FMonth}, ${3:Day}', Arguments(FormSource('TDatumsForm', ''), 'EncodeDate'));
  // Eigene Felder: exakt gleicher Typ ohne Namensbezug, Integer für Word mit Namensbezug.
  Assert.AreEqual('${1:FWert}, ${2:Month}, ${3:FDay}', Arguments(FormSource('TCustomForm',
    '    FWert: Word;'#13#10'    FDay: Integer;'#13#10), 'EncodeDate'));
end;

procedure TLspCallArgumentsTests.MissingDataAndClosedDocument;
var
  mUri, mPlace: string;
  mRequest, mResponse: TJSONObject;
  mAnswer: TJSONValue;
begin
  mUri := TDocumentUris.FromPath('C:\P\Zu.pas');
  mPlace := '"textDocument":{"uri":"' + mUri.Replace('\', '\\') + '"},"position":{"line":0,"character":0}';
  mRequest := TJSONObject.ParseJSONValue('{"jsonrpc":"2.0","id":1,"method":"' + TLspCallArguments.cMethod +
    '","params":{' + mPlace + '}}') as TJSONObject;
  try
    mResponse := FDispatcher.DispatchMessage(mRequest);
  finally
    mRequest.Free;
  end;
  try
    Assert.IsNotNull(mResponse.GetValue('error'), mResponse.ToJSON);
    Assert.AreEqual(Integer(TJsonRpcErrorCode.cInvalidParams), mResponse.GetValue<Integer>('error.code'));
  finally
    mResponse.Free;
  end;
  mAnswer := Ask(TLspCallArguments.cMethod, '{' + mPlace + ',"data":{"file":"C:\\P\\Zu.pas","line":0,' +
    '"character":0}}');
  try
    Assert.IsTrue(mAnswer is TJSONNull, mAnswer.ToJSON);
  finally
    mAnswer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TLspCallArgumentsTests);

end.
