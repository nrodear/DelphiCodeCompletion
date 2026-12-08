unit dpcc.Common.Lsp.Completion.RecordConsts.Fixture;

// Quelltexte und Server für die Tests der Felder in Record-Konstanten
// (dpcc.Common.Lsp.Completion.RecordConsts.Tests: Antwort des Servers; dpcc.Core.Completion.RecordConsts.Tests: Liste
// des Plugins). Eine kleine Unit uShapes mit Record-, Aufzählungs- und Array-Typen bindet uGeometry ein; getippt wird
// im implementation-Teil vor der ersten Routine. In den getippten Texten steht "|" für den Cursor; fehlt es, steht
// der Cursor am Ende. Der Text ist an der Stelle so unfertig, wie er beim Tippen ist (keine schließende Klammer, kein
// ";"), solange der getippte Text sie nicht selbst enthält.
// TRecordConstServer fragt textDocument/completion über den Dispatcher wie der Editor, mit den Vorgaben nach der
// Installation und ohne RTL-Index.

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
  cShapesFile = 'C:\P\uShapes.pas';
  cGeometryFile = 'C:\P\uGeometry.pas';

  cBreak = #13#10;

  // Getippte Texte der Beispiele: eine Konstante im implementation-Teil.
  cTypedOrigin = 'const' + cBreak + '  Origin: TPoint = (';
  cTypedShape = 'const' + cBreak + '  Frame: TShape = (';
  cTypedCorners = 'const' + cBreak + '  Corners: array[0..1] of TPoint = (';

type
  /// <summary>Server der Vervollständigung: Index mit uGeometry und uShapes, uShapes als offenes Dokument, Anfragen
  /// über den Dispatcher.</summary>
  TRecordConstServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FId: Integer;
    /// <summary>Unit für den Index und für das Lesen von Dateien.</summary>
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
    /// <summary>Ganze Unit uShapes mit ATyped (ohne "|") im implementation-Teil.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors ("|" in ATyped, sonst dessen Ende), 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
    /// <summary>Zeile des Cursors bis zum Cursor.</summary>
    class function LineOf(const ATyped: string): string; static;
    /// <summary>Quelltext der eingebundenen Unit uGeometry.</summary>
    class function GeometryText: string; static;
  end;

/// <summary>Einträge der Antwort.</summary>
function RecordConstItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>labels der Einträge in der Reihenfolge der Antwort, durch Leerzeichen getrennt.</summary>
function RecordConstLabels(AAnswer: TJSONObject): string;
/// <summary>Die ersten ACount Einträge für eine Meldung: label, bei abweichendem Einfügetext dahinter
/// " => [Einfügetext]", davor die Zahl aller Einträge.</summary>
function RecordConstHead(AAnswer: TJSONObject; ACount: Integer): string;
/// <summary>Eintrag mit genau dem label ALabel; nil ohne.</summary>
function RecordConstItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  // Typen aus einer anderen Unit: ein Record, eine Aufzählung, ein Record mit zwei Feldern in einer Zeile und ein
  // Alias; dazu eine Konstante und eine Variable als Kandidaten für Werte.
  cUnitGeometry =
    'unit uGeometry;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TColor = (clRed, clGreen, clBlue);' + cBreak +
    cBreak +
    '  TPoint = record' + cBreak +
    '    X: Integer;' + cBreak +
    '    Y: Integer;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TSize = record' + cBreak +
    '    Width, Height: Integer;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TPlace = TPoint;' + cBreak +
    cBreak +
    'const' + cBreak +
    '  DefaultWidth = 80;' + cBreak +
    '  DefaultColor = clGreen;' + cBreak +
    cBreak +
    'var' + cBreak +
    '  Scale: Integer;' + cBreak +
    cBreak +
    'function Distance(const A, B: TPoint): Integer;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'function Distance(const A, B: TPoint): Integer;' + cBreak +
    'begin' + cBreak +
    '  Result := Abs(A.X - B.X) + Abs(A.Y - B.Y);' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Die Unit, in der getippt wird, bis vor die getippte Stelle.
  cShapesBefore =
    'unit uShapes;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'uses' + cBreak +
    '  uGeometry;' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TBorder = (bdNone, bdSingle, bdDouble);' + cBreak +
    '  TBorders = set of TBorder;' + cBreak +
    cBreak +
    '  TShape = record' + cBreak +
    '    Pos: TPoint;' + cBreak +
    '    Size: TSize;' + cBreak +
    '    Color: TColor;' + cBreak +
    '    Border: TBorder;' + cBreak +
    '    Sides: TBorders;' + cBreak +
    '    Visible: Boolean;' + cBreak +
    '    Name: string;' + cBreak +
    '    Weight: Integer;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TValue = record' + cBreak +
    '    Kind: Integer;' + cBreak +
    '    case Boolean of' + cBreak +
    '      False: (AsInt: Integer);' + cBreak +
    '      True: (AsFloat: Double; Digits: Integer);' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TCorners = array[0..1] of TPoint;' + cBreak +
    '  TGrid = array[0..1, 0..1] of TPoint;' + cBreak +
    cBreak +
    '  TPath = record' + cBreak +
    '    Ends: array[0..1] of TPoint;' + cBreak +
    '    Corners: TCorners;' + cBreak +
    '    Closed: Boolean;' + cBreak +
    '    class var Count: Integer;' + cBreak +
    '    procedure Clear;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'const' + cBreak +
    '  MaxWeight = 100;' + cBreak +
    '  UnitPoint: TPoint = (X: 1; Y: 1);' + cBreak +
    cBreak +
    'var' + cBreak +
    '  ShapeCount: Integer;' + cBreak +
    cBreak +
    'function Area(const AShape: TShape): Integer;' + cBreak +
    'procedure Move(var AShape: TShape; ADeltaX: Integer; ADeltaY: Integer = 0);' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak;

  // Was unter der getippten Stelle steht: eine Leerzeile und die Routinen.
  cShapesAfter =
    cBreak +
    cBreak +
    'procedure TPath.Clear;' + cBreak +
    'begin' + cBreak +
    '  Closed := False;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'function Area(const AShape: TShape): Integer;' + cBreak +
    'begin' + cBreak +
    '  Result := AShape.Size.Width * AShape.Size.Height;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'procedure Move(var AShape: TShape; ADeltaX: Integer; ADeltaY: Integer = 0);' + cBreak +
    'begin' + cBreak +
    '  AShape.Pos.X := AShape.Pos.X + ADeltaX;' + cBreak +
    '  AShape.Pos.Y := AShape.Pos.Y + ADeltaY;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

function RecordConstItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

function RecordConstLabels(AAnswer: TJSONObject): string;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := '';
  mItems := RecordConstItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if mIndex > 0 then
    begin
      Result := Result + ' ';
    end;
    Result := Result + (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '');
  end;
end;

function RecordConstHead(AAnswer: TJSONObject; ACount: Integer): string;
var
  mItems: TJSONArray;
  mItem: TJSONObject;
  mIndex: Integer;
  mLabel, mInsert: string;
begin
  mItems := RecordConstItems(AAnswer);
  Result := Format('Anzahl %d:', [mItems.Count]);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if mIndex >= ACount then
    begin
      Result := Result + ' ...';
      Break;
    end;
    mItem := mItems.Items[mIndex] as TJSONObject;
    mLabel := mItem.GetValue<string>('label', '');
    mInsert := mItem.GetValue<string>('insertText', '');
    Result := Result + ' ' + mLabel;
    if (mInsert <> '') and (mInsert <> mLabel) then
    begin
      Result := Result + ' => [' + mInsert + ']';
    end;
  end;
end;

function RecordConstItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := nil;
  mItems := RecordConstItems(AAnswer);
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

{ TRecordConstServer }

constructor TRecordConstServer.Create;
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
  AddUnit(cGeometryFile, cUnitGeometry);
  // uShapes steht wie in einem Projekt im Stand der Datei im Index (ohne den getippten Text).
  AddUnit(cShapesFile, TextOf(''));
end;

destructor TRecordConstServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TRecordConstServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TRecordConstServer.GeometryText: string;
begin
  Result := cUnitGeometry;
end;

class function TRecordConstServer.TextOf(const ATyped: string): string;
var
  mBefore, mAfter: string;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  Result := cShapesBefore + mBefore + mAfter + cShapesAfter;
end;

class procedure TRecordConstServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore, mAfter: string;
  mIndex, mLineStart: Integer;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  mBefore := cShapesBefore + mBefore;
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

class function TRecordConstServer.LineOf(const ATyped: string): string;
var
  mBefore, mAfter: string;
  mLine, mCharacter: Integer;
begin
  SplitTyped(ATyped, mBefore, mAfter);
  mBefore := cShapesBefore + mBefore;
  CursorOf(ATyped, mLine, mCharacter);
  Result := Copy(mBefore, Length(mBefore) - mCharacter + 1, mCharacter);
end;

function TRecordConstServer.Answer(const ATyped: string): TJSONObject;
begin
  Result := Answer(ATyped, '');
end;

function TRecordConstServer.Answer(const ATyped, ATrigger: string): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cShapesFile);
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
