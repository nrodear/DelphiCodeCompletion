unit dpcc.Common.Lsp.CallArguments.Tests;

// Argumente vorbelegen (K2, Schritt 2), Server: Anfrage dpcc/callArguments über den Dispatcher mit data des
// Listeneintrags aus textDocument/completion, wie sie der Client nach completionItem/resolve schickt. Lokale
// Variable passenden Typs, Rückfall auf den Parameternamen, Überladungen, Vorgabewerte, var-Parameter ohne
// Konstanten, Felder der eigenen Klasse und Routinen ohne Parameter. Geerbte Mitglieder aus einer anderen Unit und
// nur verträgliche Typen (Integer für Word) nur bei passendem Namen (EncodeDate im Formular). Mit "declare": true
// nennt die Antwort die Platzhalter, deren Parametername sich als lokale Variable anlegen ließe (declarable); den
// Eintrag „var Name: Typ anlegen“ dazu liefert textDocument/completion mit "dpccDeclareArguments": true am Argument.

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
    /// <summary>Arguments fragt mit "declare": true.</summary>
    FDeclare: Boolean;
    /// <summary>declarable der letzten Antwort von Arguments als "1,2,3"; '' ohne.</summary>
    FDeclarable: string;
    /// <summary>Öffnet AText ohne "|" und liefert textDocument und position der Schreibmarke als JSON-Paare.
    /// </summary>
    function Place(const AText: string): string;
    /// <summary>Eintrag mit data.action declareLocal aus textDocument/completion an der Schreibmarke "|" von AText,
    /// mit "dpccDeclareArguments": true wenn ADeclare: "label; Zeile:Zeichen-Zeile:Zeichen Text|" (textEdit, dann
    /// die Zusatzänderungen); '' ohne Eintrag. AIndex wählt unter mehreren Einträgen (0 = var, 1 = const).</summary>
    function ArgumentEntry(const AText: string; ADeclare: Boolean = True; AIndex: Integer = 0): string;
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
    /// <summary>EncodeDate im Formular: Year, Month und Day sind nicht bekannt, die Antwort nennt ihre Platzhalter;
    /// ein Platzhalter mit bekanntem Namen fehlt. Ohne "declare": true kein declarable.</summary>
    [Test]
    procedure NamesDeclarablePlaceholders;
    /// <summary>Kein declarable bei Typen, die keine Deklaration tragen (offenes Array, untypisiert), bei einem
    /// Namen, der schon etwas bezeichnet, außerhalb einer Routine und bei unbekanntem Vorfahren der Klasse.</summary>
    [Test]
    procedure NothingDeclarableWhenUnsafe;
    /// <summary>Liste am Argument, das genau der noch nicht bekannte Parametername ist: Eintrag „var Year: Word
    /// anlegen“, der Name bleibt, die Deklaration kommt als neuer var-Abschnitt.</summary>
    [Test]
    procedure ArgumentEntryDeclaresParameterName;
    /// <summary>Der nächste Name gleichen Typs kommt hinter den letzten der Deklaration ("Year, Month: Word;"), bei
    /// anderem Typ eine neue Zeile.</summary>
    [Test]
    procedure ArgumentEntryExtendsDeclarationOfSameType;
    /// <summary>Der Eintrag trägt preselect und den Parameternamen als filterText: Damit stellt ihn das Plugin
    /// ganz nach oben.</summary>
    [Test]
    procedure ArgumentEntryIsPreselected;
    /// <summary>Unter dem var-Eintrag steht „const Name = Wert anlegen“ mit dem neutralen Wert des Typs; die
    /// Konstante kommt in den const-Abschnitt der Routine. Nicht bei var-Parametern und Typen ohne solchen Wert.
    /// </summary>
    [Test]
    procedure ArgumentEntryOffersConstant;
    /// <summary>Kein Eintrag ohne "dpccDeclareArguments", bei bekanntem Namen, bei einem anderen Bezeichner als dem
    /// Parameternamen und bei Überladungen.</summary>
    [Test]
    procedure NoArgumentEntryElsewhere;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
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

/// <summary>Unit Haupt mit EncodeDate und der Routine Start: ALocals samt var vor ihrem begin ('' ohne), ACall
/// ihre einzige Anweisung. Zeile 6 ist "procedure Start;".</summary>
function CallSource(const ALocals, ACall: string): string;
begin
  Result :=
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    'function EncodeDate(Year, Month, Day: Word): Double;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Start;'#13#10 +
    ALocals +
    'begin'#13#10 +
    ACall + #13#10 +
    'end;'#13#10 +
    'end.';
end;

/// <summary>Änderung AEdit als "Zeile:Zeichen-Zeile:Zeichen Text|".</summary>
function EditText(AEdit: TJSONValue): string;
begin
  Result := Format('%d:%d-%d:%d %s|', [AEdit.GetValue<Integer>('range.start.line'),
    AEdit.GetValue<Integer>('range.start.character'), AEdit.GetValue<Integer>('range.end.line'),
    AEdit.GetValue<Integer>('range.end.character'), AEdit.GetValue<string>('newText')]);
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
  FDeclare := False;
  FDeclarable := '';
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
  FDeclarable := '';
end;

function TLspCallArgumentsTests.Place(const AText: string): string;
var
  mMarker, mIndex, mLine, mLineStart: Integer;
  mUri: string;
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
  Result := '"textDocument":{"uri":"' + mUri.Replace('\', '\\') + '"},"position":{"line":' + IntToStr(mLine) +
    ',"character":' + IntToStr(mMarker - mLineStart) + '}';
end;

function TLspCallArgumentsTests.ArgumentEntry(const AText: string; ADeclare: Boolean; AIndex: Integer): string;
var
  mParams, mAction: string;
  mList, mItem, mEdit: TJSONValue;
  mSkip: Integer;
begin
  Result := '';
  mSkip := AIndex;
  mParams := '{' + Place(AText);
  if ADeclare then
  begin
    mParams := mParams + ',"dpccDeclareArguments":true';
  end;
  mList := Ask('textDocument/completion', mParams + '}');
  try
    for mItem in (mList as TJSONObject).GetValue('items') as TJSONArray do
    begin
      if mItem.TryGetValue<string>('data.action', mAction) and (mAction = 'declareLocal') then
      begin
        if mSkip > 0 then
        begin
          Dec(mSkip);
          Continue;
        end;
        Result := mItem.GetValue<string>('label') + '; ' + EditText(mItem.GetValue<TJSONValue>('textEdit'));
        for mEdit in mItem.GetValue<TJSONValue>('additionalTextEdits') as TJSONArray do
        begin
          Result := Result + EditText(mEdit);
        end;
        Exit;
      end;
    end;
  finally
    mList.Free;
  end;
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
  mUri, mPlace, mData, mExtra: string;
  mList, mAnswer, mNumber: TJSONValue;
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
  mExtra := '';
  if FDeclare then
  begin
    mExtra := ',"declare":true';
  end;
  mAnswer := Ask(TLspCallArguments.cMethod, '{' + mPlace + ',"data":' + mData + mExtra + '}');
  try
    Result := (mAnswer as TJSONObject).GetValue<string>('snippet');
    AReason := (mAnswer as TJSONObject).GetValue<string>('reason', '');
    FDeclarable := '';
    if (mAnswer as TJSONObject).GetValue('declarable') is TJSONArray then
    begin
      for mNumber in TJSONArray((mAnswer as TJSONObject).GetValue('declarable')) do
      begin
        FDeclarable := FDeclarable + IfThen(FDeclarable <> '', ',') + mNumber.Value;
      end;
    end;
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

procedure TLspCallArgumentsTests.NamesDeclarablePlaceholders;
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(cUnitFormen, cFormenFile, nil));
  // Ohne "declare": true bleibt die Antwort, wie sie war.
  Assert.AreEqual('${1:Year}, ${2:Month}, ${3:Day}', Arguments(FormSource('TCustomForm', ''), 'EncodeDate'));
  Assert.AreEqual('', FDeclarable, 'ohne declare');
  FDeclare := True;
  Assert.AreEqual('${1:Year}, ${2:Month}, ${3:Day}', Arguments(FormSource('TCustomForm', ''), 'EncodeDate'));
  Assert.AreEqual('1,2,3', FDeclarable);
  // FMonth (geerbt, passender Name) steht im Platzhalter: nur die beiden anderen.
  Assert.AreEqual('${1:Year}, ${2:FMonth}, ${3:Day}', Arguments(FormSource('TDatumsForm', ''), 'EncodeDate'));
  Assert.AreEqual('1,3', FDeclarable);
end;

procedure TLspCallArgumentsTests.NothingDeclarableWhenUnsafe;
const
  cZeige =
    'procedure Zeige(const AWerte: array of Integer; var APuffer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
  cLaden =
    'type'#13#10 +
    '  TKunde = class'#13#10 +
    '  end;'#13#10 +
    'procedure Laden(AKunde: TKunde; AIndex: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10;
  cOutside =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    'procedure Laden(AIndex: Integer);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'initialization'#13#10 +
    '  Lad|'#13#10 +
    'end.';
begin
  FDeclare := True;
  Assert.AreNotEqual('', Arguments(Source(cZeige, '', '', '  Zei|'), 'Zeige'));
  Assert.AreEqual('', FDeclarable, 'offenes Array und untypisierter Parameter');
  // AIndex ist ein Parameter von Start (Double passt nicht zu Integer, der Name steht als Rückfall).
  Assert.AreEqual('${1:AKunde}, ${2:AIndex}', Arguments(Source(cLaden, 'AIndex: Double', '', '  Lad|'), 'Laden'));
  Assert.AreEqual('1', FDeclarable, 'bekannter Name');
  Assert.AreEqual('${1:AIndex}', Arguments(cOutside, 'Laden'));
  Assert.AreEqual('', FDeclarable, 'außerhalb einer Routine');
  // Formen ist nicht im Index: TCustomForm ist ein unbekannter Vorfahr, Year könnte geerbt sein.
  Assert.AreEqual('${1:Year}, ${2:Month}, ${3:Day}', Arguments(FormSource('TCustomForm', ''), 'EncodeDate'));
  Assert.AreEqual('', FDeclarable, 'unbekannter Vorfahr');
end;

procedure TLspCallArgumentsTests.ArgumentEntryDeclaresParameterName;
var
  mEntry: string;
begin
  // Zeile 7 ist das begin von Start, Zeile 8 der Aufruf.
  mEntry := ArgumentEntry(CallSource('', '  EncodeDate(Year|, Month, Day);'));
  Assert.IsTrue(Pos('var Year: Word', mEntry) = 1, mEntry);
  Assert.AreEqual('8:13-8:17 Year|7:0-7:0 var'#13#10'  Year: Word;'#13#10'|', Copy(mEntry, Pos('; ', mEntry) + 2,
    MaxInt));
  // Auch mitten im Namen und am letzten Argument.
  mEntry := ArgumentEntry(CallSource('', '  EncodeDate(Year, Month, D|ay);'));
  Assert.IsTrue(Pos('var Day: Word', mEntry) = 1, mEntry);
end;

procedure TLspCallArgumentsTests.ArgumentEntryIsPreselected;
var
  mList, mItem: TJSONValue;
  mAction: string;
  mFound: Boolean;
begin
  mFound := False;
  mList := Ask('textDocument/completion', '{' + Place(CallSource('', '  EncodeDate(Year|, Month, Day);')) +
    ',"dpccDeclareArguments":true}');
  try
    for mItem in (mList as TJSONObject).GetValue('items') as TJSONArray do
    begin
      if mItem.TryGetValue<string>('data.action', mAction) and (mAction = 'declareLocal') then
      begin
        mFound := True;
        Assert.IsTrue(((mItem as TJSONObject).GetValue('preselect') is TJSONBool) and
          TJSONBool((mItem as TJSONObject).GetValue('preselect')).AsBoolean, 'preselect');
        Assert.AreEqual('Year', mItem.GetValue<string>('filterText', ''));
      end;
    end;
  finally
    mList.Free;
  end;
  Assert.IsTrue(mFound, 'Eintrag fehlt');
end;

procedure TLspCallArgumentsTests.ArgumentEntryOffersConstant;
const
  cOther =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    'type'#13#10 +
    '  TArt = (aEins, aZwei);'#13#10 +
    'procedure Lies(var Wert: Integer; Anzahl: Integer; const Titel: string; Art: TArt; Faktor: Double);'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Start;'#13#10 +
    'begin'#13#10 +
    '  Lies(%s);'#13#10 +
    'end;'#13#10 +
    'end.';
var
  mEntry: string;
begin
  // Zeile 7 ist das begin von Start, Zeile 8 der Aufruf: der var-Eintrag zuerst, darunter die Konstante.
  mEntry := ArgumentEntry(CallSource('', '  EncodeDate(Year|, Month, Day);'), True, 1);
  Assert.AreEqual('const Year = 0 anlegen; 8:13-8:17 Year|7:0-7:0 const'#13#10'  Year = 0;'#13#10'|', mEntry);
  Assert.AreEqual('', ArgumentEntry(CallSource('', '  EncodeDate(Year|, Month, Day);'), True, 2), 'nur zwei');
  // Die nächste Konstante kommt als eigene Zeile hinter die letzte des const-Abschnitts (Zeile 8).
  mEntry := ArgumentEntry(CallSource('const'#13#10'  Year = 0;'#13#10, '  EncodeDate(Year, Month|, Day);'), True, 1);
  Assert.IsTrue(Pos('const Month = 0 anlegen; ', mEntry) = 1, mEntry);
  Assert.IsTrue(mEntry.EndsWith('|8:11-8:11 '#13#10'  Month = 0;|'), mEntry);
  // Ohne das Feld der Anfrage kein Eintrag.
  Assert.AreEqual('', ArgumentEntry(CallSource('', '  EncodeDate(Year|, Month, Day);'), False, 1), 'ohne Feld');
  // var-Parameter: nur die Variable. Zeile 9 ist das begin von Start, Zeile 10 der Aufruf.
  mEntry := ArgumentEntry(Format(cOther, ['Wert|, Anzahl, Titel, Art, Faktor']));
  Assert.IsTrue(Pos('var Wert: Integer', mEntry) = 1, mEntry);
  Assert.AreEqual('', ArgumentEntry(Format(cOther, ['Wert|, Anzahl, Titel, Art, Faktor']), True, 1), 'var');
  // Neutrale Werte je Typ; ein Aufzählungstyp hat keinen.
  mEntry := ArgumentEntry(Format(cOther, ['Wert, Anzahl|, Titel, Art, Faktor']), True, 1);
  Assert.IsTrue(Pos('const Anzahl = 0 anlegen; ', mEntry) = 1, mEntry);
  mEntry := ArgumentEntry(Format(cOther, ['Wert, Anzahl, Titel|, Art, Faktor']), True, 1);
  Assert.IsTrue(mEntry.EndsWith('|9:0-9:0 const'#13#10'  Titel = '''';'#13#10'|'), mEntry);
  Assert.IsTrue(Pos('var Art: TArt', ArgumentEntry(Format(cOther, ['Wert, Anzahl, Titel, Art|, Faktor']))) = 1,
    'Art');
  Assert.AreEqual('', ArgumentEntry(Format(cOther, ['Wert, Anzahl, Titel, Art|, Faktor']), True, 1), 'Aufzählung');
  mEntry := ArgumentEntry(Format(cOther, ['Wert, Anzahl, Titel, Art, Faktor|']), True, 1);
  Assert.IsTrue(Pos('const Faktor = 0.0 anlegen; ', mEntry) = 1, mEntry);
end;

procedure TLspCallArgumentsTests.ArgumentEntryExtendsDeclarationOfSameType;
var
  mEntry: string;
begin
  // Zeile 8 ist "  Year: Word;".
  mEntry := ArgumentEntry(CallSource(cVar + '  Year: Word;'#13#10, '  EncodeDate(Year, Month|, Day);'));
  Assert.IsTrue(Pos('var Month: Word', mEntry) = 1, mEntry);
  Assert.AreEqual('10:19-10:24 Month|8:6-8:6 , Month|', Copy(mEntry, Pos('; ', mEntry) + 2, MaxInt));
  mEntry := ArgumentEntry(CallSource(cVar + '  Year, Month: Word;'#13#10, '  EncodeDate(Year, Month, Day|);'));
  Assert.AreEqual('10:26-10:29 Day|8:13-8:13 , Day|', Copy(mEntry, Pos('; ', mEntry) + 2, MaxInt));
  // Anderer Typ, Vorgabewert: eine neue Zeile.
  mEntry := ArgumentEntry(CallSource(cVar + '  Wert: Double;'#13#10, '  EncodeDate(Year|, Month, Day);'));
  Assert.AreEqual('10:13-10:17 Year|8:15-8:15 '#13#10'  Year: Word;|', Copy(mEntry, Pos('; ', mEntry) + 2, MaxInt));
end;

procedure TLspCallArgumentsTests.NoArgumentEntryElsewhere;
const
  cOverloaded =
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    'procedure Setze(Wert: Integer); overload;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Setze(Wert: Double); overload;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    'procedure Start;'#13#10 +
    'begin'#13#10 +
    '  Setze(Wert|);'#13#10 +
    'end;'#13#10 +
    'end.';
begin
  Assert.AreEqual('', ArgumentEntry(CallSource('', '  EncodeDate(Year|, Month, Day);'), False), 'ohne Feld');
  Assert.AreEqual('', ArgumentEntry(CallSource(cVar + '  Year: Word;'#13#10, '  EncodeDate(Year|, Month, Day);')),
    'bekannter Name');
  Assert.AreEqual('', ArgumentEntry(CallSource('', '  EncodeDate(Jahr|, Month, Day);')), 'anderer Bezeichner');
  Assert.AreEqual('', ArgumentEntry(CallSource('', '  EncodeDate(Year + 1|, Month, Day);')), 'Ausdruck');
  Assert.AreEqual('', ArgumentEntry(cOverloaded), 'Überladungen');
end;

initialization
  TDUnitX.RegisterTestFixture(TLspCallArgumentsTests);

end.
