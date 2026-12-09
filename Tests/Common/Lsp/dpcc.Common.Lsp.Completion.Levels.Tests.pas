unit dpcc.Common.Lsp.Completion.Levels.Tests;

// Gestufte Liste (K5) gegen die Antwort des Servers (textDocument/completion über den Dispatcher, wie in
// dpcc.Common.Lsp.Completion.TypingSequence.Tests). Das Plugin schickt beim zweiten Strg+Leertaste an derselben Stelle
// "dpccLevel": 2 mit. Dann kommen dazu:
//   - Mitglieder, die an der Stelle nicht sichtbar sind (private, protected einer fremden Klasse), mit data.hidden und
//     hinter allen übrigen Einträgen;
//   - Symbole aus nicht eingebundenen Units schon ohne die Mindestlänge des Anfangs;
//   - eine großzügigere Höchstzahl.
// Ohne das Feld (fremde Editoren) und mit "dpccLevel": 1 antwortet der Server genau wie bisher.
// Der Server hier hat drei kleine Units: uShapes (die Klasse TShape mit Mitgliedern aller Sichtbarkeiten), uLibrary
// (nicht eingebunden) und das offene Dokument uMain, das uShapes einbindet und in einer Routine tippt.
// TListLevelsServer steht im interface: dpcc.Core.Completion.Levels.Tests liest dieselben Antworten als Liste des
// Plugins.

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
  cLevelsBreak = #13#10;
  cLevelsShapesFile = 'C:\P\uShapes.pas';
  cLevelsLibraryFile = 'C:\P\uLibrary.pas';
  cLevelsMainFile = 'C:\P\uMain.pas';
  /// <summary>Getippt hinter dem Parameter: die Mitgliederliste von TShape.</summary>
  cLevelsMemberAccess = '  AShape.';
  /// <summary>Getippt ein Zeichen: zu kurz für nicht eingebundene Units auf Stufe 1.</summary>
  cLevelsOneLetter = '  Z';

type
  /// <summary>Server der Vervollständigung für die gestufte Liste: Index mit drei Units, uMain als offenes Dokument,
  /// Anfragen über den Dispatcher.</summary>
  TListLevelsServer = class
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
    /// <summary>Antwort auf textDocument/completion hinter ATyped in der Routine von uMain. ALevel 0: ohne das Feld
    /// dpccLevel (wie ein fremder Editor), sonst mit diesem Wert. Der Aufrufer gibt frei.</summary>
    function Answer(const ATyped: string; ALevel: Integer): TJSONObject;
    /// <summary>Ausschlussliste (T6, completion.exclude) für alle folgenden Antworten; nil: keine.</summary>
    procedure Exclude(const APatterns: TArray<string>);
    /// <summary>Ganze Unit uMain mit ATyped in der Routine.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors hinter ATyped, 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
  end;

  [TestFixture]
  TListLevelsServerTests = class
  private
    FServer: TListLevelsServer;
    /// <summary>Labels der Antwort in ihrer Reihenfolge, durch Leerzeichen getrennt.</summary>
    function Labels(AAnswer: TJSONObject): string;
    /// <summary>data.hidden des Eintrags ALabel; '' ohne Eintrag oder ohne Feld.</summary>
    function HiddenOf(AAnswer: TJSONObject; const ALabel: string): string;
    /// <summary>Zahl der Einträge mit data.hidden.</summary>
    function HiddenCount(AAnswer: TJSONObject): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Ohne dpccLevel: die sichtbaren Mitglieder (Name, Draw), keine privaten oder geschützten, kein Eintrag
    /// mit data.hidden – wie bisher.</summary>
    [Test]
    procedure MembersWithoutLevelAsToday;
    /// <summary>"dpccLevel": 1 antwortet genau wie ohne das Feld (dieselben Einträge in derselben Reihenfolge, auch
    /// isIncomplete).</summary>
    [Test]
    procedure LevelOneSameAsWithoutField;
    /// <summary>Stufe 2: dazu FSecret und Recalc (private) sowie FArea und Paint (protected), jeder mit seiner
    /// Sichtbarkeit in data.hidden und hinter allen sichtbaren Mitgliedern.</summary>
    [Test]
    procedure LevelTwoAddsHiddenMembersMarkedAtTheEnd;
    /// <summary>Stufe 2 bringt die sichtbaren Mitglieder unverändert und in derselben Reihenfolge vorn.</summary>
    [Test]
    procedure LevelTwoKeepsTheUsualEntriesInFront;
    /// <summary>Ein Zeichen getippt: Stufe 1 sucht nicht eingebundene Units nicht (Zoom, Zebra aus uLibrary fehlen,
    /// isIncomplete); Stufe 2 bringt sie mit uses-Eintrag, und die Liste ist vollständig.</summary>
    [Test]
    procedure LevelTwoSearchesOtherUnitsWithoutMinimumPrefix;
    /// <summary>Die Höchstzahlen der Stufe 2 liegen über denen der Stufe 1.</summary>
    [Test]
    procedure LevelTwoHasMoreGenerousCaps;
    /// <summary>Die Ausschlussliste (T6) gilt auch auf Stufe 2: Mit „uLibrary.Zebra“ fehlt Zebra, Zoom bleibt; mit
    /// „uLibrary“ fehlen beide.</summary>
    [Test]
    procedure LevelTwoKeepsExcludedUnitsAndSymbolsAway;
  end;

/// <summary>Einträge der Antwort.</summary>
function LevelsItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>Stelle des ersten Eintrags mit genau dem label ALabel; -1 ohne.</summary>
function LevelsIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;

implementation

uses
  System.SysUtils,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Lsp.CompletionCollector;

const
  // Fremde Klasse mit Mitgliedern aller Sichtbarkeiten; die Rümpfe stehen im implementation-Teil.
  cUnitShapes =
    'unit uShapes;' + cLevelsBreak +
    cLevelsBreak +
    'interface' + cLevelsBreak +
    cLevelsBreak +
    'type' + cLevelsBreak +
    '  TShape = class' + cLevelsBreak +
    '  private' + cLevelsBreak +
    '    FSecret: Integer;' + cLevelsBreak +
    '    procedure Recalc;' + cLevelsBreak +
    '  protected' + cLevelsBreak +
    '    FArea: Double;' + cLevelsBreak +
    '    procedure Paint; virtual;' + cLevelsBreak +
    '  public' + cLevelsBreak +
    '    Name: string;' + cLevelsBreak +
    '    procedure Draw;' + cLevelsBreak +
    '  end;' + cLevelsBreak +
    cLevelsBreak +
    'implementation' + cLevelsBreak +
    cLevelsBreak +
    'procedure TShape.Recalc;' + cLevelsBreak +
    'begin' + cLevelsBreak +
    'end;' + cLevelsBreak +
    cLevelsBreak +
    'procedure TShape.Paint;' + cLevelsBreak +
    'begin' + cLevelsBreak +
    'end;' + cLevelsBreak +
    cLevelsBreak +
    'procedure TShape.Draw;' + cLevelsBreak +
    'begin' + cLevelsBreak +
    'end;' + cLevelsBreak +
    cLevelsBreak +
    'end.';

  // Nicht eingebunden: zwei Namen mit "Z".
  cUnitLibrary =
    'unit uLibrary;' + cLevelsBreak +
    cLevelsBreak +
    'interface' + cLevelsBreak +
    cLevelsBreak +
    'var' + cLevelsBreak +
    '  Zebra: Integer;' + cLevelsBreak +
    cLevelsBreak +
    'function Zoom(AFactor: Integer): Integer;' + cLevelsBreak +
    cLevelsBreak +
    'implementation' + cLevelsBreak +
    cLevelsBreak +
    'function Zoom(AFactor: Integer): Integer;' + cLevelsBreak +
    'begin' + cLevelsBreak +
    '  Result := AFactor;' + cLevelsBreak +
    'end;' + cLevelsBreak +
    cLevelsBreak +
    'end.';

  // Das offene Dokument bis zur Zeile, in der getippt wird.
  cMainBefore =
    'unit uMain;' + cLevelsBreak +
    cLevelsBreak +
    'interface' + cLevelsBreak +
    cLevelsBreak +
    'uses' + cLevelsBreak +
    '  uShapes;' + cLevelsBreak +
    cLevelsBreak +
    'implementation' + cLevelsBreak +
    cLevelsBreak +
    'procedure Run(AShape: TShape);' + cLevelsBreak +
    'begin' + cLevelsBreak;

  cMainAfter =
    cLevelsBreak +
    'end;' + cLevelsBreak +
    cLevelsBreak +
    'end.';

function LevelsItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

function LevelsIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  mItems := LevelsItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '') = ALabel then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

{ TListLevelsServer }

constructor TListLevelsServer.Create;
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
  AddUnit(cLevelsShapesFile, cUnitShapes);
  AddUnit(cLevelsLibraryFile, cUnitLibrary);
  AddUnit(cLevelsMainFile, TextOf(''));
end;

destructor TListLevelsServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TListLevelsServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

procedure TListLevelsServer.Exclude(const APatterns: TArray<string>);
var
  mPatterns: TArray<string>;
begin
  mPatterns := APatterns;
  FCompletion.Hooks.SettingsFor :=
    function(const AUri: string): TCompletionSettings
    begin
      Result := TCompletionSettings.Default;
      Result.Exclude := TCompletionExclusion.Compile(mPatterns);
    end;
end;

class function TListLevelsServer.TextOf(const ATyped: string): string;
begin
  Result := cMainBefore + ATyped + cMainAfter;
end;

class procedure TListLevelsServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore: string;
  mIndex, mLineStart: Integer;
begin
  mBefore := cMainBefore + ATyped;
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

function TListLevelsServer.Answer(const ATyped: string; ALevel: Integer): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cLevelsMainFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, TextOf(ATyped));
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

{ TListLevelsServerTests }

procedure TListLevelsServerTests.Setup;
begin
  FServer := TListLevelsServer.Create;
end;

procedure TListLevelsServerTests.TearDown;
begin
  FreeAndNil(FServer);
end;

function TListLevelsServerTests.Labels(AAnswer: TJSONObject): string;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := '';
  mItems := LevelsItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    Result := Result + ' ' + (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '');
  end;
  Result := Result.Trim;
end;

function TListLevelsServerTests.HiddenOf(AAnswer: TJSONObject; const ALabel: string): string;
var
  mIndex: Integer;
  mData: TJSONValue;
begin
  Result := '';
  mIndex := LevelsIndexOf(AAnswer, ALabel);
  if mIndex < 0 then
  begin
    Exit;
  end;
  mData := (LevelsItems(AAnswer).Items[mIndex] as TJSONObject).GetValue('data');
  if mData is TJSONObject then
  begin
    Result := TJSONObject(mData).GetValue<string>('hidden', '');
  end;
end;

function TListLevelsServerTests.HiddenCount(AAnswer: TJSONObject): Integer;
var
  mItems: TJSONArray;
  mIndex: Integer;
  mData: TJSONValue;
begin
  Result := 0;
  mItems := LevelsItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    mData := (mItems.Items[mIndex] as TJSONObject).GetValue('data');
    if (mData is TJSONObject) and (TJSONObject(mData).GetValue<string>('hidden', '') <> '') then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TListLevelsServerTests.MembersWithoutLevelAsToday;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cLevelsMemberAccess, 0);
  try
    Assert.IsTrue(LevelsIndexOf(mAnswer, 'Name') >= 0, 'Name: ' + Labels(mAnswer));
    Assert.IsTrue(LevelsIndexOf(mAnswer, 'Draw') >= 0, 'Draw: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'FSecret'), 'FSecret: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'Recalc'), 'Recalc: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'FArea'), 'FArea: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'Paint'), 'Paint: ' + Labels(mAnswer));
    Assert.AreEqual(0, HiddenCount(mAnswer), 'data.hidden');
  finally
    mAnswer.Free;
  end;
end;

procedure TListLevelsServerTests.LevelOneSameAsWithoutField;
const
  cTyped: array[0..1] of string = (cLevelsMemberAccess, cLevelsOneLetter);
var
  mWithout, mOne: TJSONObject;
  mTyped: string;
begin
  for mTyped in cTyped do
  begin
    mWithout := FServer.Answer(mTyped, 0);
    mOne := FServer.Answer(mTyped, 1);
    try
      Assert.AreEqual(Labels(mWithout), Labels(mOne), 'Einträge bei "' + mTyped + '"');
      Assert.AreEqual(mWithout.GetValue('isIncomplete').ToJSON, mOne.GetValue('isIncomplete').ToJSON,
        'isIncomplete bei "' + mTyped + '"');
    finally
      mOne.Free;
      mWithout.Free;
    end;
  end;
end;

procedure TListLevelsServerTests.LevelTwoAddsHiddenMembersMarkedAtTheEnd;
var
  mAnswer: TJSONObject;
  mLastVisible, mFirstHidden, mIndex: Integer;
  mData: TJSONValue;
begin
  mAnswer := FServer.Answer(cLevelsMemberAccess, 2);
  try
    Assert.AreEqual('private', HiddenOf(mAnswer, 'FSecret'), 'FSecret: ' + Labels(mAnswer));
    Assert.AreEqual('private', HiddenOf(mAnswer, 'Recalc'), 'Recalc: ' + Labels(mAnswer));
    Assert.AreEqual('protected', HiddenOf(mAnswer, 'FArea'), 'FArea: ' + Labels(mAnswer));
    Assert.AreEqual('protected', HiddenOf(mAnswer, 'Paint'), 'Paint: ' + Labels(mAnswer));
    Assert.AreEqual('', HiddenOf(mAnswer, 'Name'), 'Name sichtbar');
    Assert.AreEqual('', HiddenOf(mAnswer, 'Draw'), 'Draw sichtbar');
    // Jedes nicht sichtbare Mitglied einmal, alle hinter dem letzten sichtbaren Eintrag.
    Assert.AreEqual(4, HiddenCount(mAnswer), 'vier nicht sichtbare: ' + Labels(mAnswer));
    mLastVisible := -1;
    mFirstHidden := MaxInt;
    for mIndex := 0 to LevelsItems(mAnswer).Count - 1 do
    begin
      mData := (LevelsItems(mAnswer).Items[mIndex] as TJSONObject).GetValue('data');
      if (mData is TJSONObject) and (TJSONObject(mData).GetValue<string>('hidden', '') <> '') then
      begin
        if mIndex < mFirstHidden then
        begin
          mFirstHidden := mIndex;
        end;
      end
      else
      begin
        mLastVisible := mIndex;
      end;
    end;
    Assert.IsTrue(mLastVisible < mFirstHidden, Format('sichtbar bis %d, nicht sichtbar ab %d: %s', [mLastVisible,
      mFirstHidden, Labels(mAnswer)]));
  finally
    mAnswer.Free;
  end;
end;

procedure TListLevelsServerTests.LevelTwoKeepsTheUsualEntriesInFront;
var
  mUsual, mMore: TJSONObject;
  mIndex: Integer;
begin
  mUsual := FServer.Answer(cLevelsMemberAccess, 0);
  mMore := FServer.Answer(cLevelsMemberAccess, 2);
  try
    Assert.IsTrue(LevelsItems(mMore).Count > LevelsItems(mUsual).Count, 'mehr Einträge');
    for mIndex := 0 to LevelsItems(mUsual).Count - 1 do
    begin
      Assert.AreEqual((LevelsItems(mUsual).Items[mIndex] as TJSONObject).GetValue<string>('label', ''),
        (LevelsItems(mMore).Items[mIndex] as TJSONObject).GetValue<string>('label', ''),
        'Eintrag ' + IntToStr(mIndex) + ': ' + Labels(mMore));
    end;
  finally
    mMore.Free;
    mUsual.Free;
  end;
end;

procedure TListLevelsServerTests.LevelTwoSearchesOtherUnitsWithoutMinimumPrefix;
var
  mUsual, mMore: TJSONObject;
begin
  mUsual := FServer.Answer(cLevelsOneLetter, 0);
  mMore := FServer.Answer(cLevelsOneLetter, 2);
  try
    Assert.AreEqual(-1, LevelsIndexOf(mUsual, 'Zoom'), 'Stufe 1, Zoom: ' + Labels(mUsual));
    Assert.AreEqual(-1, LevelsIndexOf(mUsual, 'Zebra'), 'Stufe 1, Zebra: ' + Labels(mUsual));
    Assert.IsTrue(mUsual.GetValue('isIncomplete') is TJSONTrue, 'Stufe 1 unvollständig');
    Assert.IsTrue(LevelsIndexOf(mMore, 'Zoom') >= 0, 'Stufe 2, Zoom: ' + Labels(mMore));
    Assert.IsTrue(LevelsIndexOf(mMore, 'Zebra') >= 0, 'Stufe 2, Zebra: ' + Labels(mMore));
    // Mit uses-Eintrag wie jeder Vorschlag aus einer nicht eingebundenen Unit.
    Assert.IsNotNull((LevelsItems(mMore).Items[LevelsIndexOf(mMore, 'Zoom')] as TJSONObject)
      .GetValue('additionalTextEdits'), 'uses-Eintrag');
    Assert.IsFalse(mMore.GetValue('isIncomplete') is TJSONTrue, 'Stufe 2 vollständig');
  finally
    mMore.Free;
    mUsual.Free;
  end;
end;

procedure TListLevelsServerTests.LevelTwoHasMoreGenerousCaps;
var
  mUsual, mMore: Integer;
begin
  Assert.IsTrue(TLspCompletion.cMaxItemsMore > TLspCompletion.cMaxItems, 'Höchstzahl der Einträge');
  // Über Variablen: Der Vergleich zweier Konstanten stünde schon beim Übersetzen fest (W1022).
  mUsual := cCompletionMaxImportItems;
  mMore := cCompletionMaxImportItemsMore;
  Assert.IsTrue(mMore > mUsual, 'Höchstzahl der Importe');
end;

procedure TListLevelsServerTests.LevelTwoKeepsExcludedUnitsAndSymbolsAway;
var
  mAnswer: TJSONObject;
begin
  FServer.Exclude(['uLibrary.Zebra']);
  mAnswer := FServer.Answer(cLevelsOneLetter, 2);
  try
    Assert.IsTrue(LevelsIndexOf(mAnswer, 'Zoom') >= 0, 'Symbol ausgeschlossen, Zoom: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'Zebra'), 'Symbol ausgeschlossen, Zebra: ' + Labels(mAnswer));
  finally
    mAnswer.Free;
  end;
  FServer.Exclude(['uLibrary']);
  mAnswer := FServer.Answer(cLevelsOneLetter, 2);
  try
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'Zoom'), 'Unit ausgeschlossen, Zoom: ' + Labels(mAnswer));
    Assert.AreEqual(-1, LevelsIndexOf(mAnswer, 'Zebra'), 'Unit ausgeschlossen, Zebra: ' + Labels(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TListLevelsServerTests);

end.
