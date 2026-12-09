unit dpcc.Common.Lsp.Completion.Chains.Tests;

// Kettenvorschläge zum erwarteten Typ (K7) gegen die Antwort des Servers (textDocument/completion über den
// Dispatcher, wie dpcc.Common.Lsp.Completion.Levels.Tests). Auf Stufe 2 ("dpccLevel": 2) und nur, wo ein Typ erwartet
// wird, kommen Ketten wie Customer.Address.City dazu, deren Ergebnis passt.
// Der Server hier hat drei kleine Units: uModel (eigene Klassen TCustomer, TAddress, TCountry und die Aufzählung
// TColorKind), uLib (als Bibliothek: TComponent und TStrings) und das offene Dokument uMain mit der Methode
// TMainForm.Run; darin lokale Variablen, zwei Parameter und zwei Felder der Klasse als Wurzeln.
// TChainServer steht im interface: dpcc.Core.Completion.Chains.Tests liest dieselben Antworten als Liste des Plugins.

interface

uses
  System.Generics.Collections,
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.Chains;

const
  cChainsBreak = #13#10;
  cChainsModelFile = 'C:\P\uModel.pas';
  cChainsLibFile = 'C:\P\uLib.pas';
  cChainsMainFile = 'C:\P\uMain.pas';
  /// <summary>Getippt in der Methode: erwartet string.</summary>
  cChainsString = '  S := ';

type
  /// <summary>Server der Vervollständigung für die Kettenvorschläge: Index mit drei Units, uMain als offenes Dokument,
  /// Anfragen über den Dispatcher.</summary>
  TChainServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FId: Integer;
    procedure AddUnit(const AFileName, AText: string; ALibrary: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion hinter ATyped in TMainForm.Run. ALevel 0: ohne das Feld
    /// dpccLevel, sonst mit diesem Wert. Der Aufrufer gibt frei.</summary>
    function Answer(const ATyped: string; ALevel: Integer): TJSONObject;
    /// <summary>completion.chainProposals für alle folgenden Antworten.</summary>
    procedure ChainProposals(AOn: Boolean);
    /// <summary>Ganze Unit uMain mit ATyped in der Methode.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors hinter ATyped, 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
  end;

  [TestFixture]
  TChainServerTests = class
  private
    FServer: TChainServer;
    /// <summary>Grenzen der Kettensuche vor dem Test; TearDown stellt sie wieder her.</summary>
    FSaved: TCompletionChainLimits;
    function Labels(AAnswer: TJSONObject): string;
    /// <summary>Labels der Einträge mit data.chain, in ihrer Reihenfolge.</summary>
    function Chains(AAnswer: TJSONObject): TArray<string>;
    function ChainText(AAnswer: TJSONObject): string;
    /// <summary>Eintrag ALabel; nil ohne.</summary>
    function ItemOf(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Stufe 1 (und ohne dpccLevel) bringt keine Ketten.</summary>
    [Test]
    procedure LevelOneHasNoChains;
    /// <summary>Stufe 2 bei "S := ": Customer.Address.City mit data.chain, Detail string, Art Feld, textEdit mit der
    /// ganzen Kette; dazu Customer.Name mit einem Punkt.</summary>
    [Test]
    procedure LevelTwoOffersChainsForString;
    /// <summary>Die Ketten stehen zusammen hinter den direkt passenden Einträgen, kürzere vor längeren, Wurzeln nach
    /// Nähe (lokal Customer, Parameter ACustomer, Feld FCustomer).</summary>
    [Test]
    procedure ChainsFollowFittingEntriesShortAndNearFirst;
    /// <summary>Höchstens zwei Punkte: Customer.Address.Country.Code fehlt.</summary>
    [Test]
    procedure AtMostTwoDots;
    /// <summary>Kein Typ zweimal: Customer.Parent und Customer.Address.Owner fehlen bei "Other := ", Addr.Owner passt.
    /// </summary>
    [Test]
    procedure NoCycles;
    /// <summary>Klasse (Customer.Address), Aufzählung (Customer.Address.Color) und Integer (Customer.Age,
    /// Customer.Address.Zip) als Ziel.</summary>
    [Test]
    procedure ClassEnumAndIntegerTargets;
    /// <summary>Bibliothekstyp als Wurzel: List.Text ja; List.Name (TComponent), List.ToText (Funktion) und List.Items
    /// (Index) nein; das Feld FList führt nicht in die Bibliothek.</summary>
    [Test]
    procedure LibraryRootOnlyFieldsAndProperties;
    /// <summary>Funktion ohne Parameter ja und ohne Klammern im textEdit; mit Parametern, mit Nebenwirkung
    /// (CloseOut) und indizierte Eigenschaft nein; Self ist keine Wurzel.</summary>
    [Test]
    procedure StepsWithoutSideEffectsParametersOrIndex;
    /// <summary>Das Getippte filtert über jedes Glied: "ci" findet Customer.Address.City (Gliedanfang) vor
    /// Customer.Specialty (mitten im Namen); Customer.Name fehlt.</summary>
    [Test]
    procedure TypedTextFiltersOverLinks;
    /// <summary>Höchstzahlen: MaxChains 2 ergibt zwei Ketten, MaxRoots 1 nur Ketten ab Customer.</summary>
    [Test]
    procedure CapsLimitTheSearch;
    /// <summary>completion.chainProposals aus: Stufe 2 ohne Ketten.</summary>
    [Test]
    procedure SettingOffHasNoChains;
    /// <summary>Ohne erwarteten Typ (Anfang einer Anweisung) keine Ketten.</summary>
    [Test]
    procedure NoExpectedTypeNoChains;
  end;

/// <summary>Einträge der Antwort.</summary>
function ChainItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>Stelle des ersten Eintrags mit genau dem label ALabel; -1 ohne.</summary>
function ChainIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  // Eigene Klassen: TCustomer → TAddress → TCountry; Parent und Owner bilden Zyklen.
  cUnitModel =
    'unit uModel;' + cChainsBreak +
    cChainsBreak +
    'interface' + cChainsBreak +
    cChainsBreak +
    'type' + cChainsBreak +
    '  TColorKind = (ckRed, ckGreen);' + cChainsBreak +
    cChainsBreak +
    '  TCountry = class' + cChainsBreak +
    '  public' + cChainsBreak +
    '    Code: string;' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    '  TCustomer = class;' + cChainsBreak +
    cChainsBreak +
    '  TAddress = class' + cChainsBreak +
    '  private' + cChainsBreak +
    '    function GetLine(AIndex: Integer): string;' + cChainsBreak +
    '  public' + cChainsBreak +
    '    City: string;' + cChainsBreak +
    '    Zip: Integer;' + cChainsBreak +
    '    Color: TColorKind;' + cChainsBreak +
    '    Country: TCountry;' + cChainsBreak +
    '    Owner: TCustomer;' + cChainsBreak +
    '    function Format: string;' + cChainsBreak +
    '    function Line(AIndex: Integer): string;' + cChainsBreak +
    '    function CloseOut: string;' + cChainsBreak +
    '    property Lines[AIndex: Integer]: string read GetLine;' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    '  TCustomer = class' + cChainsBreak +
    '  public' + cChainsBreak +
    '    Name: string;' + cChainsBreak +
    '    Specialty: string;' + cChainsBreak +
    '    Age: Integer;' + cChainsBreak +
    '    Address: TAddress;' + cChainsBreak +
    '    Parent: TCustomer;' + cChainsBreak +
    '    function Title: string;' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    'implementation' + cChainsBreak +
    cChainsBreak +
    'function TAddress.GetLine(AIndex: Integer): string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := City;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'function TAddress.Format: string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := City;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'function TAddress.Line(AIndex: Integer): string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := City;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'function TAddress.CloseOut: string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := City;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'function TCustomer.Title: string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := Name;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'end.';

  // Als Bibliothek indexiert: TComponent ist Rauschen, TStrings hat Feld, Funktion und indizierte Eigenschaft.
  cUnitLib =
    'unit uLib;' + cChainsBreak +
    cChainsBreak +
    'interface' + cChainsBreak +
    cChainsBreak +
    'type' + cChainsBreak +
    '  TComponent = class' + cChainsBreak +
    '  public' + cChainsBreak +
    '    Name: string;' + cChainsBreak +
    '    Tag: Integer;' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    '  TStrings = class(TComponent)' + cChainsBreak +
    '  private' + cChainsBreak +
    '    function GetItem(AIndex: Integer): string;' + cChainsBreak +
    '  public' + cChainsBreak +
    '    Text: string;' + cChainsBreak +
    '    function ToText: string;' + cChainsBreak +
    '    property Items[AIndex: Integer]: string read GetItem;' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    'implementation' + cChainsBreak +
    cChainsBreak +
    'function TStrings.GetItem(AIndex: Integer): string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := Text;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'function TStrings.ToText: string;' + cChainsBreak +
    'begin' + cChainsBreak +
    '  Result := Text;' + cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'end.';

  // Das offene Dokument bis zur Zeile, in der getippt wird.
  cMainBefore =
    'unit uMain;' + cChainsBreak +
    cChainsBreak +
    'interface' + cChainsBreak +
    cChainsBreak +
    'uses' + cChainsBreak +
    '  uLib, uModel;' + cChainsBreak +
    cChainsBreak +
    'type' + cChainsBreak +
    '  TMainForm = class' + cChainsBreak +
    '  private' + cChainsBreak +
    '    FCustomer: TCustomer;' + cChainsBreak +
    '    FList: TStrings;' + cChainsBreak +
    '  public' + cChainsBreak +
    '    procedure Run(ACustomer: TCustomer; List: TStrings);' + cChainsBreak +
    '  end;' + cChainsBreak +
    cChainsBreak +
    'implementation' + cChainsBreak +
    cChainsBreak +
    'procedure TMainForm.Run(ACustomer: TCustomer; List: TStrings);' + cChainsBreak +
    'var' + cChainsBreak +
    '  Customer, Other: TCustomer;' + cChainsBreak +
    '  Addr: TAddress;' + cChainsBreak +
    '  S: string;' + cChainsBreak +
    '  N: Integer;' + cChainsBreak +
    '  Kind: TColorKind;' + cChainsBreak +
    'begin' + cChainsBreak;

  cMainAfter =
    cChainsBreak +
    'end;' + cChainsBreak +
    cChainsBreak +
    'end.';

function ChainItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

function ChainIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  mItems := ChainItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '') = ALabel then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

/// <summary>Trägt der Eintrag data.chain bzw. data.fits?</summary>
function DataFlag(AItem: TJSONObject; const AName: string): Boolean;
var
  mData: TJSONValue;
begin
  mData := AItem.GetValue('data');
  Result := (mData is TJSONObject) and (TJSONObject(mData).GetValue(AName) is TJSONTrue);
end;

{ TChainServer }

constructor TChainServer.Create;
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
  AddUnit(cChainsModelFile, cUnitModel, False);
  AddUnit(cChainsLibFile, cUnitLib, True);
  AddUnit(cChainsMainFile, TextOf(''), False);
end;

destructor TChainServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TChainServer.AddUnit(const AFileName, AText: string; ALibrary: Boolean);
var
  mUnit: TUnitIndex;
begin
  mUnit := TIndexExtractor.ExtractText(AText, AFileName, nil);
  mUnit.Library_ := ALibrary;
  FIndex.AddUnit(mUnit);
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

procedure TChainServer.ChainProposals(AOn: Boolean);
begin
  FCompletion.Hooks.SettingsFor :=
    function(const AUri: string): TCompletionSettings
    begin
      Result := TCompletionSettings.Default;
      Result.ChainProposals := AOn;
    end;
end;

class function TChainServer.TextOf(const ATyped: string): string;
begin
  Result := cMainBefore + ATyped + cMainAfter;
end;

class procedure TChainServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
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

function TChainServer.Answer(const ATyped: string; ALevel: Integer): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cChainsMainFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, TextOf(ATyped));
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  mParams.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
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

{ TChainServerTests }

procedure TChainServerTests.Setup;
begin
  FSaved := CompletionChainLimits;
  CompletionChainLimits := TCompletionChainLimits.Default;
  // Kein Zeitbudget im Test: Ein langsamer Lauf soll keine Ketten verlieren.
  CompletionChainLimits.BudgetMs := 60000;
  FServer := TChainServer.Create;
end;

procedure TChainServerTests.TearDown;
begin
  FreeAndNil(FServer);
  CompletionChainLimits := FSaved;
end;

function TChainServerTests.Labels(AAnswer: TJSONObject): string;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := '';
  mItems := ChainItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    Result := Result + ' ' + (mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '');
  end;
  Result := Result.Trim;
end;

function TChainServerTests.Chains(AAnswer: TJSONObject): TArray<string>;
var
  mItems: TJSONArray;
  mIndex: Integer;
begin
  Result := nil;
  mItems := ChainItems(AAnswer);
  for mIndex := 0 to mItems.Count - 1 do
  begin
    if DataFlag(mItems.Items[mIndex] as TJSONObject, 'chain') then
    begin
      Result := Result + [(mItems.Items[mIndex] as TJSONObject).GetValue<string>('label', '')];
    end;
  end;
end;

function TChainServerTests.ChainText(AAnswer: TJSONObject): string;
begin
  Result := string.Join(' ', Chains(AAnswer));
end;

function TChainServerTests.ItemOf(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
var
  mIndex: Integer;
begin
  Result := nil;
  mIndex := ChainIndexOf(AAnswer, ALabel);
  if mIndex >= 0 then
  begin
    Result := ChainItems(AAnswer).Items[mIndex] as TJSONObject;
  end;
end;

procedure TChainServerTests.LevelOneHasNoChains;
var
  mLevel: Integer;
  mAnswer: TJSONObject;
begin
  for mLevel := 0 to 1 do
  begin
    mAnswer := FServer.Answer(cChainsString, mLevel);
    try
      Assert.AreEqual(0, Length(Chains(mAnswer)), 'Stufe ' + IntToStr(mLevel) + ': ' + ChainText(mAnswer));
      Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.City'), Labels(mAnswer));
    finally
      mAnswer.Free;
    end;
  end;
end;

procedure TChainServerTests.LevelTwoOffersChainsForString;
var
  mAnswer, mItem, mEdit: TJSONObject;
begin
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    mItem := ItemOf(mAnswer, 'Customer.Address.City');
    Assert.IsNotNull(mItem, 'Customer.Address.City: ' + ChainText(mAnswer));
    Assert.IsTrue(DataFlag(mItem, 'chain'), 'data.chain');
    Assert.IsTrue(DataFlag(mItem, 'fits'), 'data.fits');
    Assert.AreEqual('string', mItem.GetValue<string>('detail', ''), 'detail = Ergebnistyp');
    // Art des letzten Glieds: City ist ein Feld (CompletionItemKind.Field = 5).
    Assert.AreEqual(5, mItem.GetValue<Integer>('kind', 0), 'kind');
    mEdit := mItem.GetValue('textEdit') as TJSONObject;
    Assert.IsNotNull(mEdit, 'textEdit');
    Assert.AreEqual('Customer.Address.City', mEdit.GetValue<string>('newText', ''), 'newText');
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Name') >= 0, 'Customer.Name: ' + ChainText(mAnswer));
    // Self ist keine Wurzel.
    Assert.IsFalse(ContainsText(' ' + ChainText(mAnswer), ' Self.'), 'Self: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.ChainsFollowFittingEntriesShortAndNearFirst;
var
  mAnswer, mItem: TJSONObject;
  mItems: TJSONArray;
  mIndex, mFirst, mLast, mDots, mPrevDots: Integer;
begin
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    mItems := ChainItems(mAnswer);
    mFirst := -1;
    mLast := -1;
    mPrevDots := 0;
    for mIndex := 0 to mItems.Count - 1 do
    begin
      mItem := mItems.Items[mIndex] as TJSONObject;
      if DataFlag(mItem, 'chain') then
      begin
        if mFirst < 0 then
        begin
          mFirst := mIndex;
        end;
        mLast := mIndex;
        mDots := mItem.GetValue<string>('label', '').CountChar('.');
        Assert.IsTrue(mDots >= mPrevDots, 'kürzere zuerst: ' + ChainText(mAnswer));
        mPrevDots := mDots;
      end;
    end;
    Assert.IsTrue(mFirst > 0, 'Ketten hinter den passenden Einträgen: ' + Labels(mAnswer));
    // Zusammen: zwischen der ersten und der letzten Kette nur Ketten.
    Assert.AreEqual(mLast - mFirst + 1, Length(Chains(mAnswer)), 'zusammen: ' + Labels(mAnswer));
    // Davor nur direkt passende Einträge.
    for mIndex := 0 to mFirst - 1 do
    begin
      Assert.IsTrue(DataFlag(mItems.Items[mIndex] as TJSONObject, 'fits'), 'passend vor den Ketten: ' +
        Labels(mAnswer));
    end;
    // Wurzeln nach Nähe: lokal vor Parameter vor Feld.
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Name') < ChainIndexOf(mAnswer, 'ACustomer.Name'),
      'lokal vor Parameter: ' + ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'ACustomer.Name') < ChainIndexOf(mAnswer, 'FCustomer.Name'),
      'Parameter vor Feld: ' + ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'FCustomer.Name') < ChainIndexOf(mAnswer, 'Customer.Address.City'),
      'ein Punkt vor zwei: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.AtMostTwoDots;
var
  mAnswer: TJSONObject;
  mChain: string;
begin
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    for mChain in Chains(mAnswer) do
    begin
      Assert.IsTrue(mChain.CountChar('.') <= TCompletionChains.cMaxDots, 'zu lang: ' + mChain);
    end;
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.Country.Code'), ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.City') >= 0, ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.NoCycles;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer('  Other := ', 2);
  try
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Parent'), 'Parent: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.Owner'), 'Owner: ' + ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Addr.Owner') >= 0, 'Addr.Owner: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Parent.Name'), 'Parent.Name: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.ClassEnumAndIntegerTargets;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer('  Addr := ', 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address') >= 0, 'Klasse: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.City'), 'string passt nicht: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer('  Kind := ', 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.Color') >= 0, 'Aufzählung: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
  mAnswer := FServer.Answer('  N := ', 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Age') >= 0, 'Integer: ' + ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.Zip') >= 0, 'Integer: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.LibraryRootOnlyFieldsAndProperties;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'List.Text') >= 0, 'List.Text: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'List.Name'), 'TComponent: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'List.ToText'), 'Funktion der Bibliothek: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'List.Items'), 'Index: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'FList.Text'), 'Feld in die Bibliothek: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.StepsWithoutSideEffectsParametersOrIndex;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    mItem := ItemOf(mAnswer, 'Customer.Address.Format');
    Assert.IsNotNull(mItem, 'Funktion ohne Parameter: ' + ChainText(mAnswer));
    Assert.AreEqual('Customer.Address.Format', (mItem.GetValue('textEdit') as TJSONObject).GetValue<string>(
      'newText', ''), 'ohne Klammern');
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Title') >= 0, 'Customer.Title: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.Line'), 'mit Parametern: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.CloseOut'), 'Nebenwirkung: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Address.Lines'), 'Index: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.TypedTextFiltersOverLinks;
var
  mAnswer, mItem: TJSONObject;
  mRange: TJSONObject;
begin
  mAnswer := FServer.Answer('  S := ci', 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.City') >= 0, 'City: ' + ChainText(mAnswer));
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Specialty') >= 0, 'Specialty: ' + ChainText(mAnswer));
    Assert.AreEqual(-1, ChainIndexOf(mAnswer, 'Customer.Name'), 'Name: ' + ChainText(mAnswer));
    // Gliedanfang vor Treffer mitten im Namen, auch wenn die Kette länger ist.
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.City') < ChainIndexOf(mAnswer, 'Customer.Specialty'),
      'Gliedanfang zuerst: ' + ChainText(mAnswer));
    // Der textEdit ersetzt das Getippte (zwei Zeichen vor dem Cursor).
    mItem := ItemOf(mAnswer, 'Customer.Address.City');
    mRange := (mItem.GetValue('textEdit') as TJSONObject).GetValue('range') as TJSONObject;
    Assert.AreEqual(Length('  S := '), mRange.GetValue<Integer>('start.character', -1), 'Anfang des Ersatzes');
    Assert.AreEqual(Length('  S := ci'), mRange.GetValue<Integer>('end.character', -1), 'Ende des Ersatzes');
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.CapsLimitTheSearch;
var
  mAnswer: TJSONObject;
  mChain, mRoot: string;
begin
  CompletionChainLimits.MaxChains := 2;
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.AreEqual(2, Length(Chains(mAnswer)), 'MaxChains: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
  CompletionChainLimits := TCompletionChainLimits.Default;
  CompletionChainLimits.BudgetMs := 60000;
  CompletionChainLimits.MaxRoots := 1;
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.IsTrue(Length(Chains(mAnswer)) > 0, 'MaxRoots 1: ' + Labels(mAnswer));
    // Alle Ketten haben dieselbe Wurzel, die nächste lokale Variable.
    mRoot := Chains(mAnswer)[0].Split(['.'])[0];
    for mChain in Chains(mAnswer) do
    begin
      Assert.AreEqual(mRoot, mChain.Split(['.'])[0], 'nur eine Wurzel: ' + ChainText(mAnswer));
    end;
  finally
    mAnswer.Free;
  end;
  CompletionChainLimits := TCompletionChainLimits.Default;
  CompletionChainLimits.BudgetMs := 60000;
  CompletionChainLimits.MaxMembers := 0;
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.AreEqual(0, Length(Chains(mAnswer)), 'MaxMembers 0: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.SettingOffHasNoChains;
var
  mAnswer: TJSONObject;
begin
  FServer.ChainProposals(False);
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.AreEqual(0, Length(Chains(mAnswer)), ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
  FServer.ChainProposals(True);
  mAnswer := FServer.Answer(cChainsString, 2);
  try
    Assert.IsTrue(ChainIndexOf(mAnswer, 'Customer.Address.City') >= 0, 'wieder an: ' + ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TChainServerTests.NoExpectedTypeNoChains;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer('  ', 2);
  try
    Assert.AreEqual(0, Length(Chains(mAnswer)), ChainText(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TChainServerTests);

end.
