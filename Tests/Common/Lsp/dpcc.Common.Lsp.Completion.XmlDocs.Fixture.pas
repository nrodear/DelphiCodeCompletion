unit dpcc.Common.Lsp.Completion.XmlDocs.Fixture;

// Quelltexte und Server für die Tests der Vervollständigung in XMLDoc-Kommentaren (K4,
// dpcc.Common.Lsp.Completion.XmlDocs.Tests). Eine kleine Unit uOrders bindet uErrors mit Exception-Klassen ein;
// getippt wird im implementation-Teil vor der ersten Routine. In den getippten Texten steht "|" für den Cursor; fehlt
// es, steht der Cursor am Ende. Quelltexte in ASCII.
// TXmlDocServer fragt textDocument/completion über den Dispatcher wie der Editor, ohne RTL-Index; SnippetSupport
// antwortet wie für einen Client mit snippetSupport (das Plugin).

interface

uses
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion;

const
  cOrdersFile = 'C:\P\uOrders.pas';
  cErrorsFile = 'C:\P\uErrors.pas';

  cDocBreak = #13#10;

  /// <summary>Funktion mit drei Parametern und Ergebnis.</summary>
  cSum =
    'function Sum(const ACustomer: string; ARate, AExtra: Integer): Integer;' + cDocBreak +
    'begin' + cDocBreak +
    '  Result := ARate + AExtra;' + cDocBreak +
    'end;';

  /// <summary>Prozedur mit einem Parameter.</summary>
  cReset =
    'procedure Reset(AOrder: TOrder);' + cDocBreak +
    'begin' + cDocBreak +
    '  AOrder.Clear;' + cDocBreak +
    'end;';

type
  /// <summary>Server der Vervollständigung: Index mit uErrors und uOrders, uOrders als offenes Dokument, Anfragen
  /// über den Dispatcher.</summary>
  TXmlDocServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FId: Integer;
    procedure AddUnit(const AFileName, AText: string);
    procedure SetSnippetSupport(AValue: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion an der Stelle von "|" in ATyped. Der Aufrufer gibt frei.
    /// </summary>
    function Answer(const ATyped: string): TJSONObject; overload;
    /// <summary>Wie oben mit dem Auslösezeichen ATrigger ('' = ohne, wie Strg+Leertaste).</summary>
    function Answer(const ATyped, ATrigger: string): TJSONObject; overload;
    /// <summary>Ganze Unit uOrders mit ATyped (ohne "|") im implementation-Teil.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors ("|" in ATyped, sonst dessen Ende), 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
    /// <summary>Client versteht Snippets (initialize, snippetSupport); Vorgabe nein.</summary>
    property SnippetSupport: Boolean write SetSnippetSupport;
  end;

/// <summary>Einträge der Antwort.</summary>
function XmlDocItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>labels aller Einträge in der Reihenfolge der Antwort, durch Leerzeichen getrennt.</summary>
function XmlDocLabels(AAnswer: TJSONObject): string;
/// <summary>Wie XmlDocLabels, nur die Einträge mit detail "XMLDoc" (Tags und Namen, ohne „Parameter abgleichen“).
/// </summary>
function XmlDocOwnLabels(AAnswer: TJSONObject): string;
/// <summary>Eintrag mit genau dem label ALabel; nil ohne.</summary>
function XmlDocItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  // Exception-Klassen wie in System.SysUtils, ohne RTL.
  cUnitErrors =
    'unit uErrors;' + cDocBreak +
    cDocBreak +
    'interface' + cDocBreak +
    cDocBreak +
    'type' + cDocBreak +
    '  Exception = class(TObject)' + cDocBreak +
    '  public' + cDocBreak +
    '    constructor Create(const Msg: string);' + cDocBreak +
    '  end;' + cDocBreak +
    '  EConvertError = class(Exception);' + cDocBreak +
    cDocBreak +
    'implementation' + cDocBreak +
    cDocBreak +
    'constructor Exception.Create(const Msg: string);' + cDocBreak +
    'begin' + cDocBreak +
    'end;' + cDocBreak +
    cDocBreak +
    'end.';

  // Die Unit, in der getippt wird, bis vor die getippte Stelle.
  cOrdersBefore =
    'unit uOrders;' + cDocBreak +
    cDocBreak +
    'interface' + cDocBreak +
    cDocBreak +
    'uses' + cDocBreak +
    '  uErrors;' + cDocBreak +
    cDocBreak +
    'type' + cDocBreak +
    '  EOrderError = class(Exception);' + cDocBreak +
    cDocBreak +
    '  TOrder = class' + cDocBreak +
    '  public' + cDocBreak +
    '    Total: Integer;' + cDocBreak +
    '    procedure Clear;' + cDocBreak +
    '  end;' + cDocBreak +
    cDocBreak +
    'implementation' + cDocBreak +
    cDocBreak;

  // Was unter der getippten Stelle steht.
  cOrdersAfter =
    cDocBreak +
    cDocBreak +
    'procedure TOrder.Clear;' + cDocBreak +
    'begin' + cDocBreak +
    '  Total := 0;' + cDocBreak +
    'end;' + cDocBreak +
    cDocBreak +
    'end.';

function XmlDocItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

/// <summary>labels der Einträge, mit AOwnOnly nur die mit detail "XMLDoc".</summary>
function LabelsOf(AAnswer: TJSONObject; AOwnOnly: Boolean): string;
var
  mItems: TJSONArray;
  mItem: TJSONObject;
  mIndex: Integer;
begin
  Result := '';
  mItems := XmlDocItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    mItem := mItems.Items[mIndex] as TJSONObject;
    if AOwnOnly and (mItem.GetValue<string>('detail', '') <> 'XMLDoc') then
    begin
      Continue;
    end;
    Result := Trim(Result + ' ' + mItem.GetValue<string>('label', ''));
  end;
end;

function XmlDocLabels(AAnswer: TJSONObject): string;
begin
  Result := LabelsOf(AAnswer, False);
end;

function XmlDocOwnLabels(AAnswer: TJSONObject): string;
begin
  Result := LabelsOf(AAnswer, True);
end;

function XmlDocItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := nil;
  mItems := XmlDocItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '') = ALabel then
    begin
      Exit(mItems.Items[mIndex] as TJSONObject);
    end;
  end;
end;

/// <summary>ATyped bis zum Cursor ("|", sonst alles) und was dahinter steht.</summary>
procedure SplitTyped(const ATyped: string; out ABefore, AAfter: string);
var
  mMarker: Integer;
begin
  mMarker := Pos('|', ATyped);
  if mMarker = 0 then
  begin
    ABefore := ATyped;
    AAfter := '';
  end
  else
  begin
    ABefore := Copy(ATyped, 1, mMarker - 1);
    AAfter := Copy(ATyped, mMarker + 1, MaxInt);
  end;
end;

{ TXmlDocServer }

constructor TXmlDocServer.Create;
begin
  inherited Create;
  FIndex := TSymbolIndex.Create;
  FStore := TDocumentStore.Create;
  FFiles := TDictionary<string, string>.Create;
  FCompletion := TLspCompletion.Create(FStore, FIndex);
  FCompletion.Hooks.ReadText :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := FFiles.TryGetValue(LowerCase(AFileName), AText);
    end;
  FDispatcher := TJsonRpcDispatcher.Create;
  FCompletion.Attach(FDispatcher);
  AddUnit(cErrorsFile, cUnitErrors);
  // uOrders steht wie in einem Projekt im Stand der Datei im Index (ohne den getippten Text).
  AddUnit(cOrdersFile, TextOf(''));
end;

destructor TXmlDocServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TXmlDocServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

procedure TXmlDocServer.SetSnippetSupport(AValue: Boolean);
begin
  FCompletion.Hooks.SnippetSupport := AValue;
end;

class function TXmlDocServer.TextOf(const ATyped: string): string;
var
  mBefore, mAfter: string;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  Result := cOrdersBefore + mBefore + mAfter + cOrdersAfter;
end;

class procedure TXmlDocServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore, mAfter: string;
  mIndex, mLineStart: Integer;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  mBefore := cOrdersBefore + mBefore;
  ALine := 0;
  mLineStart := 1;
  for mIndex := 1 to Length(mBefore) do
  begin
    if mBefore[mIndex] = #10 then
    begin
      Inc(ALine);
      mLineStart := mIndex + 1;
    end;
  end;
  ACharacter := Length(mBefore) - mLineStart + 1;
end;

function TXmlDocServer.Answer(const ATyped: string): TJSONObject;
begin
  Result := Answer(ATyped, '');
end;

function TXmlDocServer.Answer(const ATyped, ATrigger: string): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cOrdersFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, TextOf(ATyped));
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  mParams.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
  if ATrigger <> '' then
  begin
    mParams.AddPair('context', TJSONObject.Create.AddPair('triggerKind', TJSONNumber.Create(2))
      .AddPair('triggerCharacter', ATrigger));
  end;
  Inc(FId);
  mRequest := TJSONObject.Create;
  try
    mRequest.AddPair('jsonrpc', '2.0');
    mRequest.AddPair('id', TJSONNumber.Create(FId));
    mRequest.AddPair('method', TLspCompletion.cMethod);
    mRequest.AddPair('params', mParams);
    mResponse := FDispatcher.DispatchMessage(mRequest);
  finally
    mRequest.Free;
  end;
  if mResponse = nil then
  begin
    raise Exception.Create('Keine Antwort auf textDocument/completion');
  end;
  try
    if not (mResponse.GetValue('result') is TJSONObject) then
    begin
      raise Exception.Create('Antwort ohne CompletionList: ' + mResponse.ToJSON);
    end;
    Result := mResponse.GetValue('result').Clone as TJSONObject;
  finally
    mResponse.Free;
  end;
end;

end.
