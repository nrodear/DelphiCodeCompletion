unit dpcc.Common.Lsp.Completion.Strings.Fixture;

// Quelltexte und Server für die Tests der Vervollständigung in Zeichenketten (K6,
// dpcc.Common.Lsp.Completion.Strings.Tests): Platzhalter im Formatstring und Dateinamen in {$R}, {$I} und {$L}. Eine
// kleine Unit System.SysUtils mit Format, FmtStr, Exception.CreateFmt und TStringBuilder.AppendFormat steht im Index
// (ohne RTL-Index); getippt wird in der Unit uMain im implementation-Teil. In den getippten Texten steht "|" für den
// Cursor; fehlt es, steht der Cursor am Ende. InBody stellt den Text in den Rumpf einer Prozedur mit lokalen Variablen
// verschiedener Typen.
// Die Ordner liest der Server nur über Hooks.ListFiles: TStringsServer legt dafür Dateien im Speicher an (Ordner der
// Unit und dessen Unterordner res), die Platte bleibt unberührt.

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion;

const
  cMainFile = 'C:\P\uMain.pas';
  cSysUtilsFile = 'C:\P\System.SysUtils.pas';
  cMainFolder = 'C:\P\';

  cBreak = #13#10;

type
  /// <summary>Server der Vervollständigung: Index mit System.SysUtils und uMain, uMain als offenes Dokument, Ordner
  /// im Speicher, Anfragen über den Dispatcher.</summary>
  TStringsServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FFolders: TDictionary<string, TArray<string>>;
    FListed: TList<string>;
    FId: Integer;
    procedure AddUnit(const AFileName, AText: string);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion an der Stelle von "|" in ATyped. Der Aufrufer gibt frei.
    /// </summary>
    function Answer(const ATyped: string): TJSONObject; overload;
    /// <summary>Wie oben mit dem Auslösezeichen ATrigger ('' = ohne, wie Strg+Leertaste).</summary>
    function Answer(const ATyped, ATrigger: string): TJSONObject; overload;
    property Index: ISymbolIndex read FIndex;
    /// <summary>Ordner (klein geschrieben, mit "\" am Ende), die der Server über Hooks.ListFiles gelesen hat, mit
    /// Maske: "c:\p\|*.res".</summary>
    property Listed: TList<string> read FListed;
    /// <summary>Ganze Unit uMain mit ATyped (ohne "|") im implementation-Teil.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>ATyped im Rumpf von "procedure Run;" mit den lokalen Variablen N: Integer, X: Double, P: Currency,
    /// S: string, C: Char, B: Boolean und Q: Pointer; dahinter "end;".</summary>
    class function InBody(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors ("|" in ATyped, sonst dessen Ende), 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
    /// <summary>Dateien im Speicher: Ordner (mit "\" am Ende, Kleinschreibung) und ihre Namen.</summary>
    class function FolderFiles: TArray<TPair<string, TArray<string>>>; static;
  end;

/// <summary>Einträge der Antwort.</summary>
function StringsItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>labels der Einträge in der Reihenfolge der Antwort, durch Leerzeichen getrennt.</summary>
function StringsLabels(AAnswer: TJSONObject): string;
/// <summary>labels der ersten ACount Einträge, durch Leerzeichen getrennt.</summary>
function StringsFirstLabels(AAnswer: TJSONObject; ACount: Integer): string;
/// <summary>Eintrag mit genau dem label ALabel; nil ohne.</summary>
function StringsItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;

implementation

uses
  System.SysUtils,
  System.Masks,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  // Ein kleiner Ausschnitt der RTL: die Formatroutinen und was zu ihnen gehört.
  cUnitSysUtils =
    'unit System.SysUtils;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'type' + cBreak +
    '  Exception = class(TObject)' + cBreak +
    '  public' + cBreak +
    '    constructor Create(const Msg: string);' + cBreak +
    '    constructor CreateFmt(const Msg: string; const Args: array of const);' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TStringBuilder = class' + cBreak +
    '  public' + cBreak +
    '    function AppendFormat(const Format: string; const Args: array of const): TStringBuilder;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'function Format(const Format: string; const Args: array of const): string;' + cBreak +
    'procedure FmtStr(var Result: string; const Format: string; const Args: array of const);' + cBreak +
    'function FormatFloat(const Format: string; Value: Extended): string;' + cBreak +
    'function Trim(const S: string): string;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'end.';

  // Die Unit, in der getippt wird, bis vor die getippte Stelle.
  cMainBefore =
    'unit uMain;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'uses' + cBreak +
    '  System.SysUtils;' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TOrder = class' + cBreak +
    '  public' + cBreak +
    '    Count: Integer;' + cBreak +
    '    Total: Double;' + cBreak +
    '    Name: string;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'var' + cBreak +
    '  Order: TOrder;' + cBreak +
    '  Builder: TStringBuilder;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak;

  // Was unter der getippten Stelle steht.
  cMainAfter =
    cBreak +
    cBreak +
    'end.';

  // Kopf der Prozedur für InBody.
  cBodyHead =
    'procedure Run;' + cBreak +
    'var' + cBreak +
    '  N: Integer;' + cBreak +
    '  X: Double;' + cBreak +
    '  P: Currency;' + cBreak +
    '  S: string;' + cBreak +
    '  C: Char;' + cBreak +
    '  B: Boolean;' + cBreak +
    '  Q: Pointer;' + cBreak +
    'begin' + cBreak +
    '  ';

function StringsItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

function StringsFirstLabels(AAnswer: TJSONObject; ACount: Integer): string;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := '';
  mItems := StringsItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if mIndex >= ACount then
    begin
      Break;
    end;
    Result := Trim(Result + ' ' + (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', ''));
  end;
end;

function StringsLabels(AAnswer: TJSONObject): string;
begin
  Result := StringsFirstLabels(AAnswer, MaxInt);
end;

function StringsItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := nil;
  mItems := StringsItems(AAnswer);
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

{ TStringsServer }

constructor TStringsServer.Create;
var
  mFolder: TPair<string, TArray<string>>;
begin
  inherited Create;
  FIndex := TSymbolIndex.Create;
  FStore := TDocumentStore.Create;
  FFiles := TDictionary<string, string>.Create;
  FFolders := TDictionary<string, TArray<string>>.Create;
  FListed := TList<string>.Create;
  for mFolder in FolderFiles do
  begin
    FFolders.Add(mFolder.Key, mFolder.Value);
  end;
  FCompletion := TLspCompletion.Create(FStore, FIndex);
  FCompletion.Hooks.ReadText :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := FFiles.TryGetValue(LowerCase(AFileName), AText);
    end;
  FCompletion.Hooks.ListFiles :=
    function(const AFolder, AMask: string): TArray<string>
    var
      mNames: TArray<string>;
      mName: string;
    begin
      Result := nil;
      FListed.Add(LowerCase(IncludeTrailingPathDelimiter(AFolder)) + '|' + AMask);
      if FFolders.TryGetValue(LowerCase(IncludeTrailingPathDelimiter(AFolder)), mNames) then
      begin
        for mName in mNames do
        begin
          if MatchesMask(mName, AMask) then
          begin
            Result := Result + [mName];
          end;
        end;
      end;
    end;
  FDispatcher := TJsonRpcDispatcher.Create;
  FCompletion.Attach(FDispatcher);
  AddUnit(cSysUtilsFile, cUnitSysUtils);
  // uMain steht wie in einem Projekt im Stand der Datei im Index (ohne den getippten Text).
  AddUnit(cMainFile, TextOf(''));
end;

destructor TStringsServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FListed.Free;
  FFolders.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TStringsServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TStringsServer.FolderFiles: TArray<TPair<string, TArray<string>>>;
begin
  Result := [TPair<string, TArray<string>>.Create('c:\p\', ['uMain.pas', 'uMain.dfm', 'App.res', 'Icons.res',
    'Shared.inc', 'Vendor.obj', 'readme.txt']), TPair<string, TArray<string>>.Create('c:\p\res\', ['Extra.res'])];
end;

class function TStringsServer.TextOf(const ATyped: string): string;
var
  mBefore, mAfter: string;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  Result := cMainBefore + mBefore + mAfter + cMainAfter;
end;

class function TStringsServer.InBody(const ATyped: string): string;
begin
  Result := cBodyHead + ATyped + cBreak + 'end;';
end;

class procedure TStringsServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore, mAfter: string;
  mIndex, mLineStart: Integer;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  mBefore := cMainBefore + mBefore;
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

function TStringsServer.Answer(const ATyped: string): TJSONObject;
begin
  Result := Answer(ATyped, '');
end;

function TStringsServer.Answer(const ATyped, ATrigger: string): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cMainFile);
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
