unit dpcc.Common.Lsp.Completion.Visibility.Tests;

// Sichtbarkeit am Eintrag gegen die Antwort des Servers (textDocument/completion über den Dispatcher wie in
// dpcc.Common.Lsp.Completion.Levels.Tests): Mitglieder einer Klasse bzw. eines Records tragen ihre Sichtbarkeit als
// data.visibility ("private", "strict private", "protected", "strict protected"), auch wenn sie an der Stelle
// sichtbar sind; public und published ohne das Feld. Nicht sichtbare Mitglieder der Stufe 2 (K5) tragen sie dazu wie
// bisher in data.hidden.
// Der Server hier hat drei kleine Units: uShapes (TShape mit Mitgliedern aller Sichtbarkeiten), uCircle (TCircle erbt
// von TShape, getippt wird in der eigenen Methode Grow) und uMain (getippt wird in einer Routine mit einem Parameter
// vom Typ TShape). TVisibilityServer steht im interface: dpcc.Core.Completion.Visibility.Tests liest dieselben
// Antworten als Liste des Plugins.

interface

uses
  System.Generics.Collections,
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion;

const
  cVisibilityShapesFile = 'C:\P\uShapes.pas';
  cVisibilityCircleFile = 'C:\P\uCircle.pas';
  cVisibilityMainFile = 'C:\P\uMain.pas';
  /// <summary>Getippt in TCircle.Grow (uCircle): Mitglieder der eigenen Klasse samt geerbter.</summary>
  cVisibilitySelfAccess = '  Self.';
  /// <summary>Getippt in Run(AShape: TShape) von uMain: Mitglieder einer fremden Klasse.</summary>
  cVisibilityForeignAccess = '  AShape.';

type
  /// <summary>Server der Vervollständigung mit drei Units im Index; das getippte Dokument ist offen, Anfragen gehen
  /// über den Dispatcher.</summary>
  TVisibilityServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FId: Integer;
    procedure AddUnit(const AFileName, AText: string);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion hinter ATyped an der Schreibstelle von AFileName (uCircle bzw.
    /// uMain). ALevel 0: ohne das Feld dpccLevel, sonst mit diesem Wert. Der Aufrufer gibt frei.</summary>
    function Answer(const AFileName, ATyped: string; ALevel: Integer): TJSONObject;
    /// <summary>Text der Unit AFileName (uCircle bzw. uMain) mit ATyped an der Schreibstelle.</summary>
    class function TextOf(const AFileName, ATyped: string): string; static;
  end;

  [TestFixture]
  TVisibilityServerTests = class
  private
    FServer: TVisibilityServer;
    /// <summary>Prüft data.visibility und data.hidden des Eintrags ALabel; er muss in der Antwort stehen.</summary>
    procedure CheckEntry(AAnswer: TJSONObject; const ALabel, AVisibility, AHidden: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>In TCircle.Grow nach "Self.": die eigenen Mitglieder FRadius (strict private) und FCache (private),
    /// die geerbten FCore (strict protected), FArea und Paint (protected), jedes mit seiner Sichtbarkeit in
    /// data.visibility und ohne data.hidden. FLocked und FSecret (private von TShape) fehlen wie bisher.</summary>
    [Test]
    procedure OwnAndInheritedMembersCarryVisibility;
    /// <summary>public und published ohne data.visibility: Name, Draw, Tag und Grow nach "Self.", Name und Draw nach
    /// "AShape.".</summary>
    [Test]
    procedure PublicMembersWithoutVisibility;
    /// <summary>Stufe 2 (K5) nach "AShape.": Die nicht sichtbaren Mitglieder tragen ihre Sichtbarkeit in data.hidden
    /// und in data.visibility.</summary>
    [Test]
    procedure HiddenMembersCarryVisibilityToo;
  end;

/// <summary>data.AKey des Eintrags mit dem label ALabel; '' ohne Feld. AFound: Der Eintrag steht in der Antwort.
/// </summary>
function VisibilityDataOf(AAnswer: TJSONObject; const ALabel, AKey: string; out AFound: Boolean): string;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  cBreak = #13#10;
  /// <summary>Schreibstelle in den Vorlagen von uCircle und uMain.</summary>
  cTypedMark = '{typed}';

  // Klasse mit Mitgliedern aller Sichtbarkeiten; die Rümpfe stehen im implementation-Teil.
  cUnitShapes =
    'unit uShapes;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TShape = class' + cBreak +
    '  strict private' + cBreak +
    '    FLocked: Integer;' + cBreak +
    '  private' + cBreak +
    '    FSecret: Integer;' + cBreak +
    '  strict protected' + cBreak +
    '    FCore: Integer;' + cBreak +
    '  protected' + cBreak +
    '    FArea: Double;' + cBreak +
    '    procedure Paint; virtual;' + cBreak +
    '  public' + cBreak +
    '    Name: string;' + cBreak +
    '    procedure Draw;' + cBreak +
    '  published' + cBreak +
    '    property Tag: Integer read FSecret;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'procedure TShape.Paint;' + cBreak +
    'begin' + cBreak +
    'end;' + cBreak +
    cBreak +
    'procedure TShape.Draw;' + cBreak +
    'begin' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Nachfahr in einer anderen Unit; getippt wird in der eigenen Methode.
  cUnitCircle =
    'unit uCircle;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'uses' + cBreak +
    '  uShapes;' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TCircle = class(TShape)' + cBreak +
    '  strict private' + cBreak +
    '    FRadius: Double;' + cBreak +
    '  private' + cBreak +
    '    FCache: Integer;' + cBreak +
    '  public' + cBreak +
    '    procedure Grow;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'procedure TCircle.Grow;' + cBreak +
    'begin' + cBreak +
    cTypedMark + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Fremde Klasse als Parameter einer Routine.
  cUnitMain =
    'unit uMain;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'uses' + cBreak +
    '  uShapes;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'procedure Run(AShape: TShape);' + cBreak +
    'begin' + cBreak +
    cTypedMark + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

/// <summary>Vorlage der Unit AFileName mit der Schreibstelle cTypedMark.</summary>
function TemplateOf(const AFileName: string): string;
begin
  if SameText(AFileName, cVisibilityCircleFile) then
  begin
    Result := cUnitCircle;
  end
  else
  begin
    Result := cUnitMain;
  end;
end;

/// <summary>Stelle des Cursors hinter ATyped an der Schreibstelle von ATemplate, 0-basiert wie im LSP.</summary>
procedure CursorOf(const ATemplate, ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore: string;
  mIndex, mLineStart: Integer;
begin
  mBefore := Copy(ATemplate, 1, Pos(cTypedMark, ATemplate) - 1) + ATyped;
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

function VisibilityDataOf(AAnswer: TJSONObject; const ALabel, AKey: string; out AFound: Boolean): string;
var
  mItems: TJSONArray;
  mIndex: Integer;
  mItem: TJSONObject;
  mData: TJSONValue;
begin
  Result := '';
  AFound := False;
  mItems := AAnswer.GetValue('items') as TJSONArray;
  for mIndex := 0 to mItems.Count - 1 do
  begin
    mItem := mItems.Items[mIndex] as TJSONObject;
    if mItem.GetValue<string>('label', '') <> ALabel then
    begin
      Continue;
    end;
    AFound := True;
    mData := mItem.GetValue('data');
    if mData is TJSONObject then
    begin
      Result := TJSONObject(mData).GetValue<string>(AKey, '');
    end;
    Exit;
  end;
end;

{ TVisibilityServer }

constructor TVisibilityServer.Create;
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
  AddUnit(cVisibilityShapesFile, cUnitShapes);
  AddUnit(cVisibilityCircleFile, TextOf(cVisibilityCircleFile, ''));
  AddUnit(cVisibilityMainFile, TextOf(cVisibilityMainFile, ''));
end;

destructor TVisibilityServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TVisibilityServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TVisibilityServer.TextOf(const AFileName, ATyped: string): string;
begin
  Result := StringReplace(TemplateOf(AFileName), cTypedMark, ATyped, []);
end;

function TVisibilityServer.Answer(const AFileName, ATyped: string; ALevel: Integer): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(TemplateOf(AFileName), ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(AFileName);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, TextOf(AFileName, ATyped));
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  mParams.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
  // Wie das Plugin (TLspSessionRequests.Completion): ein eigenes Feld neben den Feldern des LSP.
  if ALevel > 0 then
  begin
    mParams.AddPair(TLspCompletion.cLevelParam, TJSONNumber.Create(ALevel));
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

{ TVisibilityServerTests }

procedure TVisibilityServerTests.Setup;
begin
  FServer := TVisibilityServer.Create;
end;

procedure TVisibilityServerTests.TearDown;
begin
  FreeAndNil(FServer);
end;

procedure TVisibilityServerTests.CheckEntry(AAnswer: TJSONObject; const ALabel, AVisibility, AHidden: string);
var
  mFound: Boolean;
  mVisibility: string;
begin
  mVisibility := VisibilityDataOf(AAnswer, ALabel, 'visibility', mFound);
  Assert.IsTrue(mFound, ALabel + ' in der Liste');
  Assert.AreEqual(AVisibility, mVisibility, ALabel + ': data.visibility');
  Assert.AreEqual(AHidden, VisibilityDataOf(AAnswer, ALabel, 'hidden', mFound), ALabel + ': data.hidden');
end;

procedure TVisibilityServerTests.OwnAndInheritedMembersCarryVisibility;
var
  mAnswer: TJSONObject;
  mFound: Boolean;
begin
  mAnswer := FServer.Answer(cVisibilityCircleFile, cVisibilitySelfAccess, 0);
  try
    CheckEntry(mAnswer, 'FRadius', 'strict private', '');
    CheckEntry(mAnswer, 'FCache', 'private', '');
    CheckEntry(mAnswer, 'FCore', 'strict protected', '');
    CheckEntry(mAnswer, 'FArea', 'protected', '');
    CheckEntry(mAnswer, 'Paint', 'protected', '');
    VisibilityDataOf(mAnswer, 'FLocked', 'visibility', mFound);
    Assert.IsFalse(mFound, 'FLocked (strict private von TShape) fehlt');
    VisibilityDataOf(mAnswer, 'FSecret', 'visibility', mFound);
    Assert.IsFalse(mFound, 'FSecret (private von TShape in anderer Unit) fehlt');
  finally
    mAnswer.Free;
  end;
end;

procedure TVisibilityServerTests.PublicMembersWithoutVisibility;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cVisibilityCircleFile, cVisibilitySelfAccess, 0);
  try
    CheckEntry(mAnswer, 'Name', '', '');
    CheckEntry(mAnswer, 'Draw', '', '');
    CheckEntry(mAnswer, 'Tag', '', '');
    CheckEntry(mAnswer, 'Grow', '', '');
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer(cVisibilityMainFile, cVisibilityForeignAccess, 0);
  try
    CheckEntry(mAnswer, 'Name', '', '');
    CheckEntry(mAnswer, 'Draw', '', '');
  finally
    mAnswer.Free;
  end;
end;

procedure TVisibilityServerTests.HiddenMembersCarryVisibilityToo;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cVisibilityMainFile, cVisibilityForeignAccess, 2);
  try
    CheckEntry(mAnswer, 'FLocked', 'strict private', 'strict private');
    CheckEntry(mAnswer, 'FSecret', 'private', 'private');
    CheckEntry(mAnswer, 'FCore', 'strict protected', 'strict protected');
    CheckEntry(mAnswer, 'FArea', 'protected', 'protected');
    CheckEntry(mAnswer, 'Paint', 'protected', 'protected');
    CheckEntry(mAnswer, 'Name', '', '');
  finally
    mAnswer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TVisibilityServerTests);

end.
