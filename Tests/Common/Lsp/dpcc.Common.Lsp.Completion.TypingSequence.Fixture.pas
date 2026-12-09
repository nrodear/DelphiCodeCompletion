unit dpcc.Common.Lsp.Completion.TypingSequence.Fixture;

// Ausgangstext und Zwischenstände einer Tippabfolge für die Tests der Vervollständigung
// (dpcc.Common.Lsp.Completion.TypingSequence.Tests: Antwort des Servers; dpcc.Core.Completion.TypingSequence.Tests:
// Liste des Plugins). Ein Entwickler steht in der leeren Zeile unter dem Kopf
//   procedure TfrmOrders.FormDestroy(Sender: TObject);
// und tippt, Zeichen für Zeichen, bis dort steht:
//   var
//     test : Boolean;
//   begin
//    test:= true;
// Jeder Zwischenstand (TTypingStage) ist der bis dahin getippte Text; der Cursor steht an seinem Ende. Der Text ist an
// jeder Stelle unfertig (kein "end;", halbe Zeilen). Die Tabelle cTypingStages liest sich als Abfolge.
// TTypingSequenceServer fragt textDocument/completion über den Dispatcher wie der Editor: mit den Vorgaben nach der
// Installation (Schlüsselwörter an, unscharfer Abgleich) und ohne RTL-Index, dafür mit zwei kleinen Units aus uses.
// Zwei Dinge gibt es nur auf Wunsch, weil sie die Liste ändern: die Formulardatei neben der Unit
// (TTypingSequenceServer.AddFormFile; ohne sie trägt keine Komponente die Marke data.form) und den Rest einer fertigen
// Methode unter der getippten Zeile (TTypingSequenceServer.Rest). Der gemeldete Text (cReportedAssignment) ist die
// Abfolge mit zwei Leerzeichen Einzug im Rumpf und einem Leerzeichen vor ":=".
// Der gemeldete Punkt (cReportedDot): unter dem var-Abschnitt steht eine unfertige zweite Deklaration ("myint" ohne
// Typ und Strichpunkt, ein Syntaxfehler), im Rumpf die fertige Zuweisung und darunter "  test." bis hinter den Punkt.
// Vorlagen mit Platzhaltern schickt der Server nur einem Editor, der sie versteht (TTypingSequenceServer.Snippets,
// wie das Plugin; Vorgabe aus).

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion;

type
  /// <summary>Zwischenstände der Abfolge in der Reihenfolge des Tippens.</summary>
  TTypingStage = (
    Start,
    KeywordV, KeywordVa, KeywordVar,
    NameT, NameTe, NameTes, NameTest,
    NameSpace, Colon, AfterColon,
    TypeB, TypeBo, TypeBoo,
    TypeAccepted, Semicolon, SectionEnd,
    BeginB, BeginBe, BeginWord,
    BodyIndent,
    LocalT, LocalTe,
    LocalAccepted, AssignSign, AfterAssign,
    ValueT, ValueTr, ValueTrue,
    Done);

const
  cFormFile = 'C:\P\uOrderForm.pas';
  cControlsFile = 'C:\P\uControls.pas';
  cToolsFile = 'C:\P\uOrderTools.pas';
  /// <summary>Formulardatei neben cFormFile; es gibt sie nur nach TTypingSequenceServer.AddFormFile.</summary>
  cFormDfmFile = 'C:\P\uOrderForm.dfm';

  cBreak = #13#10;
  /// <summary>Kopf, unter dem getippt wird.</summary>
  cHeadLine = 'procedure TfrmOrders.FormDestroy(Sender: TObject);';

  // Bausteine der Abfolge: var-Zeile mit Einzug, Deklaration bis hinter den Doppelpunkt, fertiger var-Abschnitt,
  // begin mit einem Leerzeichen Einzug, Zuweisung bis hinter ":= ".
  cTypedVar = 'var' + cBreak + '  ';
  cTypedDeclaration = cTypedVar + 'test : ';
  cTypedSection = cTypedDeclaration + 'Boolean;' + cBreak;
  cTypedBody = cTypedSection + 'begin' + cBreak + ' ';
  cTypedAssignment = cTypedBody + 'test:= ';

  // Der gemeldete Text: derselbe var-Abschnitt, im Rumpf aber zwei Leerzeichen Einzug und ein Leerzeichen vor
  // ":=", also "  test := " bis hinter das Leerzeichen.
  cReportedBody = cTypedSection + 'begin' + cBreak + '  ';
  cReportedAssignment = cReportedBody + 'test := ';
  /// <summary>Rest einer fertigen Methode unter der getippten Zeile: eine weitere Anweisung und "end;". Für
  /// TTypingSequenceServer.Rest.</summary>
  cMethodRest = cBreak + '  FOrders.Free;' + cBreak + 'end;';

  // Der gemeldete Punkt: var-Abschnitt mit der unfertigen Deklaration "  myint" darunter, im Rumpf
  // "  test := true;" und in der nächsten Zeile zwei Leerzeichen Einzug. Dahinter "test." (Boolean) bzw.
  // "edtSearch." (eine Komponente mit Membern), je bis hinter den Punkt.
  cReportedDotBody = cTypedSection + '  myint' + cBreak + 'begin' + cBreak + '  test := true;' + cBreak + '  ';
  cReportedDot = cReportedDotBody + 'test.';
  cReportedMemberDot = cReportedDotBody + 'edtSearch.';

  /// <summary>Getippter Text je Zwischenstand; der Cursor steht am Ende.</summary>
  cTypingStages: array[TTypingStage] of string = (
    // Ausgangslage: leere Zeile unter dem Kopf, Cursor in Spalte 1.
    '',
    // Schritt 1: v, va, var zwischen Kopf und Rumpf.
    'v',
    'va',
    'var',
    // Schritt 2: Enter, zwei Leerzeichen, der neue Name t, te, tes, test.
    cTypedVar + 't',
    cTypedVar + 'te',
    cTypedVar + 'tes',
    cTypedVar + 'test',
    // Schritt 3: Leerzeichen, Doppelpunkt, Leerzeichen.
    cTypedVar + 'test ',
    cTypedVar + 'test :',
    cTypedDeclaration,
    // Schritt 4: B, Bo, Boo nach dem Doppelpunkt; Übernehmen ergibt Boolean.
    cTypedDeclaration + 'B',
    cTypedDeclaration + 'Bo',
    cTypedDeclaration + 'Boo',
    cTypedDeclaration + 'Boolean',
    // Schritt 5: Semikolon, Enter.
    cTypedDeclaration + 'Boolean;',
    cTypedSection,
    // Schritt 6: b, be, begin in Spalte 1 nach dem var-Abschnitt.
    cTypedSection + 'b',
    cTypedSection + 'be',
    cTypedSection + 'begin',
    // Schritt 7: Enter, ein Leerzeichen, t, te im Rumpf; Übernehmen ergibt test.
    cTypedBody,
    cTypedBody + 't',
    cTypedBody + 'te',
    cTypedBody + 'test',
    // Schritt 8: ":=", Leerzeichen.
    cTypedBody + 'test:=',
    cTypedAssignment,
    // Schritt 9: t, tr, true nach ":=" an eine Boolean-Variable.
    cTypedAssignment + 't',
    cTypedAssignment + 'tr',
    cTypedAssignment + 'true',
    // Schritt 10: Semikolon.
    cTypedAssignment + 'true;');

type
  /// <summary>Server der Vervollständigung für die Abfolge: Index mit den Units aus uses, das Formular als offenes
  /// Dokument, Anfragen über den Dispatcher.</summary>
  TTypingSequenceServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FId: Integer;
    FRest: string;
    /// <summary>Unit für den Index und für das Lesen von Dateien.</summary>
    procedure AddUnit(const AFileName, AText: string);
    function GetSnippets: Boolean;
    procedure SetSnippets(AValue: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Legt die Formulardatei neben die Unit (cFormDfmFile): das Formular frmOrders mit den Komponenten
    /// edtSearch und btnRefresh der Klasse. Ohne den Aufruf hat die Unit keine Formulardatei.</summary>
    procedure AddFormFile;
    /// <summary>Text direkt hinter dem Cursor, vor den nächsten Methoden, für die folgenden Anfragen; '' (Vorgabe):
    /// Die Methode ist unfertig, wie TextOf sie liefert.</summary>
    property Rest: string read FRest write FRest;
    /// <summary>Der Editor versteht Vorlagen mit Platzhaltern (snippetSupport aus initialize, wie das Plugin); Vorgabe
    /// aus: Vorlagen kommen als Klartext.</summary>
    property Snippets: Boolean read GetSnippets write SetSnippets;
    /// <summary>Antwort auf textDocument/completion am Zwischenstand AStage. Der Aufrufer gibt frei.</summary>
    function Answer(AStage: TTypingStage): TJSONObject; overload;
    /// <summary>Wie oben für den getippten Text ATyped.</summary>
    function Answer(const ATyped: string): TJSONObject; overload;
    /// <summary>Wie oben mit dem Auslösezeichen ATrigger ('' = ohne, wie Strg+Leertaste).</summary>
    function Answer(const ATyped, ATrigger: string): TJSONObject; overload;
    /// <summary>Ganze Unit mit ATyped in der Zeile unter dem Kopf.</summary>
    class function TextOf(const ATyped: string): string; static;
    /// <summary>Stelle des Cursors hinter ATyped, 0-basiert wie im LSP.</summary>
    class procedure CursorOf(const ATyped: string; out ALine, ACharacter: Integer); static;
    /// <summary>Zeile des Cursors bis zum Cursor (rechts davon steht nichts).</summary>
    class function LineOf(const ATyped: string): string; static;
  end;

/// <summary>Einträge der Antwort.</summary>
function AnswerItems(AAnswer: TJSONObject): TJSONArray;
/// <summary>Zahl der Einträge.</summary>
function AnswerCount(AAnswer: TJSONObject): Integer;
/// <summary>label des Eintrags AIndex; '' ohne.</summary>
function AnswerLabel(AAnswer: TJSONObject; AIndex: Integer): string;
/// <summary>kind (CompletionItemKind) des Eintrags AIndex; 0 ohne.</summary>
function AnswerKind(AAnswer: TJSONObject; AIndex: Integer): Integer;
/// <summary>Stelle des ersten Eintrags mit genau dem label ALabel; -1 ohne.</summary>
function AnswerIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;
/// <summary>Eintrag mit genau dem label ALabel; nil ohne.</summary>
function AnswerItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
/// <summary>Die ersten ACount Einträge als "label/kind", durch Leerzeichen getrennt; für Meldungen.</summary>
function AnswerHead(AAnswer: TJSONObject; ACount: Integer): string;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor;

const
  // Steuerelemente wie in einer Formular-Bibliothek: Typen, ein geerbtes Feld mit "T" (Tag), der Typ BOOL neben
  // Boolean und eine Konstante mit kleinem "v".
  cUnitControls =
    'unit uControls;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TForm = class' + cBreak +
    '  public' + cBreak +
    '    Caption: string;' + cBreak +
    '    Tag: Integer;' + cBreak +
    '    procedure Close;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TEdit = class' + cBreak +
    '  public' + cBreak +
    '    Text: string;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TButton = class' + cBreak +
    '  public' + cBreak +
    '    Enabled: Boolean;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  BOOL = LongBool;' + cBreak +
    cBreak +
    'const' + cBreak +
    '  vkReturn = 13;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'procedure TForm.Close;' + cBreak +
    'begin' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Fachliche Unit: Typen, Konstante, Variablen und Routinen, deren Namen mit den getippten Anfängen
  // konkurrieren (Te…, Tr…, B…).
  cUnitTools =
    'unit uOrderTools;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TOrder = class' + cBreak +
    '  public' + cBreak +
    '    Total: Currency;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    '  TextStyle = (tsPlain, tsBold);' + cBreak +
    cBreak +
    '  TBookingMode = (bmCash, bmCard);' + cBreak +
    cBreak +
    'const' + cBreak +
    '  BaseTitle = ''Orders'';' + cBreak +
    cBreak +
    'var' + cBreak +
    '  TraceEnabled: Boolean;' + cBreak +
    '  BusyCount: Integer;' + cBreak +
    cBreak +
    'function TestOrder(AOrder: TOrder): Boolean;' + cBreak +
    'function TrimName(const AName: string): string;' + cBreak +
    'procedure BeginBatch;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'function TestOrder(AOrder: TOrder): Boolean;' + cBreak +
    'begin' + cBreak +
    '  Result := AOrder <> nil;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'function TrimName(const AName: string): string;' + cBreak +
    'begin' + cBreak +
    '  Result := AName;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'procedure BeginBatch;' + cBreak +
    'begin' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Das Formular bis einschließlich des Kopfs, unter dem getippt wird.
  cFormBefore =
    'unit uOrderForm;' + cBreak +
    cBreak +
    'interface' + cBreak +
    cBreak +
    'uses' + cBreak +
    '  uControls, uOrderTools;' + cBreak +
    cBreak +
    'type' + cBreak +
    '  TfrmOrders = class(TForm)' + cBreak +
    '    edtSearch: TEdit;' + cBreak +
    '    btnRefresh: TButton;' + cBreak +
    '    procedure FormCreate(Sender: TObject);' + cBreak +
    '    procedure FormDestroy(Sender: TObject);' + cBreak +
    '    procedure btnRefreshClick(Sender: TObject);' + cBreak +
    '  private' + cBreak +
    '    FOrders: TOrder;' + cBreak +
    '    TestMode: Boolean;' + cBreak +
    '    procedure TestConnection;' + cBreak +
    '  end;' + cBreak +
    cBreak +
    'var' + cBreak +
    '  frmOrders: TfrmOrders;' + cBreak +
    cBreak +
    'implementation' + cBreak +
    cBreak +
    'procedure TfrmOrders.FormCreate(Sender: TObject);' + cBreak +
    'begin' + cBreak +
    '  FOrders := TOrder.Create;' + cBreak +
    'end;' + cBreak +
    cBreak +
    cHeadLine + cBreak;

  // Was unter der getippten Stelle steht: eine Leerzeile und die nächsten Methoden.
  cFormAfter =
    cBreak +
    cBreak +
    'procedure TfrmOrders.btnRefreshClick(Sender: TObject);' + cBreak +
    'begin' + cBreak +
    '  TestConnection;' + cBreak +
    'end;' + cBreak +
    cBreak +
    'procedure TfrmOrders.TestConnection;' + cBreak +
    'begin' + cBreak +
    'end;' + cBreak +
    cBreak +
    'end.';

  // Formulardatei zur Unit (nur mit AddFormFile): die Wurzel und die beiden Komponenten der Klasse.
  cFormDfm =
    'object frmOrders: TfrmOrders' + cBreak +
    '  Caption = ''Orders''' + cBreak +
    '  object edtSearch: TEdit' + cBreak +
    '  end' + cBreak +
    '  object btnRefresh: TButton' + cBreak +
    '    OnClick = btnRefreshClick' + cBreak +
    '  end' + cBreak +
    'end' + cBreak;

function AnswerItems(AAnswer: TJSONObject): TJSONArray;
begin
  Result := AAnswer.GetValue('items') as TJSONArray;
end;

function AnswerCount(AAnswer: TJSONObject): Integer;
begin
  Result := AnswerItems(AAnswer).Count;
end;

function AnswerLabel(AAnswer: TJSONObject; AIndex: Integer): string;
var
  mItems: TJSONArray;
begin
  Result := '';
  mItems := AnswerItems(AAnswer);
  if (AIndex >= 0) and (AIndex < mItems.Count) then
  begin
    Result := (mItems.Items[AIndex] as TJSONObject).GetValue<string>('label', '');
  end;
end;

function AnswerKind(AAnswer: TJSONObject; AIndex: Integer): Integer;
var
  mItems: TJSONArray;
begin
  Result := 0;
  mItems := AnswerItems(AAnswer);
  if (AIndex >= 0) and (AIndex < mItems.Count) then
  begin
    Result := (mItems.Items[AIndex] as TJSONObject).GetValue<Integer>('kind', 0);
  end;
end;

function AnswerIndexOf(AAnswer: TJSONObject; const ALabel: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if AnswerLabel(AAnswer, mIndex) = ALabel then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

function AnswerItem(AAnswer: TJSONObject; const ALabel: string): TJSONObject;
var
  mIndex: Integer;
begin
  Result := nil;
  mIndex := AnswerIndexOf(AAnswer, ALabel);
  if mIndex >= 0 then
  begin
    Result := AnswerItems(AAnswer).Items[mIndex] as TJSONObject;
  end;
end;

function AnswerHead(AAnswer: TJSONObject; ACount: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if mIndex >= ACount then
    begin
      Break;
    end;
    Result := Result + ' ' + AnswerLabel(AAnswer, mIndex) + '/' + IntToStr(AnswerKind(AAnswer, mIndex));
  end;
  Result := Format('%d Einträge:%s', [AnswerCount(AAnswer), Result]);
end;

{ TTypingSequenceServer }

constructor TTypingSequenceServer.Create;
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
  AddUnit(cControlsFile, cUnitControls);
  AddUnit(cToolsFile, cUnitTools);
  // Das Formular steht wie in einem Projekt im Stand der Datei im Index (leere Zeile unter dem Kopf).
  AddUnit(cFormFile, TextOf(''));
end;

destructor TTypingSequenceServer.Destroy;
begin
  FDispatcher.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TTypingSequenceServer.AddUnit(const AFileName, AText: string);
begin
  FIndex.AddUnit(TIndexExtractor.ExtractText(AText, AFileName, nil));
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

function TTypingSequenceServer.GetSnippets: Boolean;
begin
  Result := FCompletion.Hooks.SnippetSupport;
end;

procedure TTypingSequenceServer.SetSnippets(AValue: Boolean);
begin
  FCompletion.Hooks.SnippetSupport := AValue;
end;

procedure TTypingSequenceServer.AddFormFile;
begin
  FFiles.AddOrSetValue(LowerCase(cFormDfmFile), cFormDfm);
end;

class function TTypingSequenceServer.TextOf(const ATyped: string): string;
begin
  Result := cFormBefore + ATyped + cFormAfter;
end;

class procedure TTypingSequenceServer.CursorOf(const ATyped: string; out ALine, ACharacter: Integer);
var
  mBefore: string;
  mIndex, mLineStart: Integer;
begin
  mBefore := cFormBefore + ATyped;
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

class function TTypingSequenceServer.LineOf(const ATyped: string): string;
var
  mBefore: string;
  mLine, mCharacter: Integer;
begin
  mBefore := cFormBefore + ATyped;
  CursorOf(ATyped, mLine, mCharacter);
  Result := Copy(mBefore, Length(mBefore) - mCharacter + 1, mCharacter);
end;

function TTypingSequenceServer.Answer(AStage: TTypingStage): TJSONObject;
begin
  Result := Answer(cTypingStages[AStage], '');
end;

function TTypingSequenceServer.Answer(const ATyped: string): TJSONObject;
begin
  Result := Answer(ATyped, '');
end;

function TTypingSequenceServer.Answer(const ATyped, ATrigger: string): TJSONObject;
var
  mLine, mCharacter: Integer;
  mUri: string;
  mParams, mRequest, mResponse: TJSONObject;
begin
  CursorOf(ATyped, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cFormFile);
  FStore.Close(mUri);
  // Wie TextOf, dazu der Rest der Methode direkt hinter dem Cursor.
  FStore.Open(mUri, 'delphi', 1, cFormBefore + ATyped + FRest + cFormAfter);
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
