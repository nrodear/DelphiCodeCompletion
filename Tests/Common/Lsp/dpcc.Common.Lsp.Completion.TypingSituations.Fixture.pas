unit dpcc.Common.Lsp.Completion.TypingSituations.Fixture;

// Ausgangstexte und Zwischenstände von vier Tippsituationen für die Tests der Vervollständigung und der
// Parameterhilfe (dpcc.Common.Lsp.Completion.TypingSituations.Tests: Antwort des Servers;
// dpcc.Core.Completion.TypingSituations.Tests: Liste und Parameter-Hint des Plugins):
//   S2  Member nach dem Punkt, verkettet:   edtName.Text := qryOrders.FieldByName('NAME').AsString;
//   S3  Aufruf mit Parametern:              ShowMessage(Format('%d Aufträge', [Count]));
//   S4  Objekt erzeugen und freigeben:      sl := TStringList.Create; try sl.Add('x'); finally sl.Free; end;
//   S5  Typ aus nicht eingebundener Unit:   TStringL… ohne System.Classes in uses; uses Sys…
// S2 bis S4 tippt der Entwickler im vorhandenen Rumpf von
//   procedure TfrmOrders.btnLoadClick(Sender: TObject);
// (lokale Variablen Count und sl, darunter steht schon das "end;" der Methode). Jeder Zwischenstand ist der bis dahin
// getippte Text; der Cursor steht an seinem Ende, die Zeile ist unfertig. S5 steht in einer zweiten Unit (uReport),
// deren Text der Test mit einer Cursor-Marke (cCursor) selbst zusammensetzt, weil es auf die uses-Klauseln ankommt.
// Der Index enthält keine RTL. Die Units System, System.Classes, System.SysUtils, Vcl.Forms, Vcl.StdCtrls,
// Vcl.Dialogs, Data.DB und Data.SqlExpr sind hier wenige Zeilen lange Nachbauten mit den Namen der echten Units und
// als Bibliotheks-Units eingetragen (wie in einem Projekt nachgeladen), damit Reihenfolge und Gruppen so gelten wie
// beim Entwickler. Das Formular hat eine Formulardatei (Abfrage mit SQL-Anweisung und einem persistenten Feld).
// TSituationServer fragt textDocument/completion und textDocument/signatureHelp über den Dispatcher wie der Editor,
// mit den Vorgaben nach der Installation (TCompletionSettings.Default: Schlüsselwörter an, unscharfer Abgleich).

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.SignatureHelp;

const
  cEol = #13#10;
  /// <summary>Marke für den Cursor in einem Text; sie gehört nicht zum Dokument.</summary>
  cCursor = '|';

  cOrderFormFile = 'C:\P\uOrderForm.pas';
  cOrderFormDfm = 'C:\P\uOrderForm.dfm';
  cReportFile = 'C:\P\uReport.pas';
  cSystemFile = 'C:\Lib\System.pas';
  cClassesFile = 'C:\Lib\System.Classes.pas';
  cSysUtilsFile = 'C:\Lib\System.SysUtils.pas';
  cFormsFile = 'C:\Lib\Vcl.Forms.pas';
  cStdCtrlsFile = 'C:\Lib\Vcl.StdCtrls.pas';
  cDialogsFile = 'C:\Lib\Vcl.Dialogs.pas';
  cDbFile = 'C:\Lib\Data.DB.pas';
  cSqlExprFile = 'C:\Lib\Data.SqlExpr.pas';

  /// <summary>Kopf der Methode, in deren Rumpf S2 bis S4 getippt werden.</summary>
  cBodyHead = 'procedure TfrmOrders.btnLoadClick(Sender: TObject);';

  // S2: edtName.Text := qryOrders.FieldByName('NAME').AsString;
  cS2Dot = '  edtName.';
  cS2Te = cS2Dot + 'Te';
  cS2Assign = cS2Dot + 'Text := ';
  cS2Query = cS2Assign + 'qryOrders.';
  cS2Open = cS2Query + 'FieldByName(';
  cS2Quote = cS2Open + '''';
  cS2Name = cS2Quote + 'NAME';
  cS2Literal = cS2Name + '''';
  cS2Call = cS2Literal + ')';
  cS2Field = cS2Call + '.';
  cS2AsS = cS2Field + 'AsS';
  cS2Done = cS2Field + 'AsString;';

  // S3: ShowMessage(Format('%d Aufträge', [Count]));
  cS3Open = '  ShowMessage(';
  cS3Inner = cS3Open + 'Format(';
  cS3InLiteral = cS3Inner + '''%d Auf';
  cS3Literal = cS3Inner + '''%d Aufträge''';
  cS3CommaOnly = cS3Literal + ',';
  cS3Comma = cS3CommaOnly + ' ';
  cS3Bracket = cS3Comma + '[';
  cS3Co = cS3Bracket + 'Co';
  cS3Count = cS3Bracket + 'Count';
  cS3ListClosed = cS3Count + ']';
  cS3InnerClosed = cS3ListClosed + ')';
  cS3OuterClosed = cS3InnerClosed + ')';
  cS3Done = cS3OuterClosed + ';';

  // S4: sl := TStringList.Create; / try / sl.Add('x'); / finally / sl.Free; / end;
  cS4Type = '  sl := TStringList.';
  cS4Cr = cS4Type + 'Cr';
  cS4Line1 = cS4Type + 'Create;' + cEol;
  cS4Tr = cS4Line1 + '  tr';
  cS4Try = cS4Line1 + '  try';
  cS4Line2 = cS4Try + cEol;
  cS4Dot = cS4Line2 + '    sl.';
  cS4Line3 = cS4Dot + 'Add(''x'');' + cEol;
  cS4Fin = cS4Line3 + '  fin';
  cS4Finally = cS4Line3 + '  finally';
  cS4Line4 = cS4Finally + cEol;
  cS4FreeDot = cS4Line4 + '    sl.';
  cS4Fr = cS4FreeDot + 'Fr';
  cS4Line5 = cS4FreeDot + 'Free;' + cEol;
  cS4En = cS4Line5 + '  en';
  cS4End = cS4Line5 + '  end';
  cS4Done = cS4End + ';';

  // S5: Bausteine der Unit uReport.
  /// <summary>uses-Klausel mit einer Unit, fertig geschrieben.</summary>
  cS5UsesDialogs = 'uses' + cEol + '  Vcl.Dialogs;' + cEol + cEol;
  cS5UsesClasses = 'uses' + cEol + '  System.Classes;' + cEol + cEol;
  cS5UsesSysUtils = 'uses' + cEol + '  System.SysUtils;' + cEol + cEol;

type
  /// <summary>Server für die Tippsituationen: Index mit den Nachbauten und den beiden Projekt-Units, Vervollständigung
  /// und Parameterhilfe an einem Dispatcher.</summary>
  TSituationServer = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FSignature: TLspSignatureHelp;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FSettings: TCompletionSettings;
    FId: Integer;
    /// <summary>Unit für den Index und für das Lesen von Dateien; ALibrary: als Bibliotheks-Unit.</summary>
    procedure AddUnit(const AFileName, AText: string; ALibrary: Boolean);
    /// <summary>Öffnet AMarked ohne die Marke als Dokument AFileName und liefert die Parameter mit der Stelle der
    /// Marke.</summary>
    function OpenAt(const AFileName, AMarked: string): TJSONObject;
    /// <summary>Schickt die Anfrage und liefert eine Kopie von result (JSON-null möglich).</summary>
    function Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion an der Marke in AMarked (Dokument AFileName); ATrigger = '' wie
    /// Strg+Leertaste, sonst das Auslösezeichen. Der Aufrufer gibt frei.</summary>
    function Complete(const AFileName, AMarked, ATrigger: string): TJSONObject;
    /// <summary>Antwort auf textDocument/signatureHelp an der Marke; nil, wenn der Server null antwortet. Der
    /// Aufrufer gibt frei.</summary>
    function Signature(const AFileName, AMarked: string): TJSONObject;
    /// <summary>Einstellungen der Vervollständigung für die nächsten Anfragen (Vorgabe: nach der Installation).
    /// </summary>
    property Settings: TCompletionSettings read FSettings write FSettings;
    /// <summary>Das Formular mit ATyped im Rumpf von btnLoadClick, die Marke dahinter.</summary>
    class function InBody(const ATyped: string): string; static;
    /// <summary>Die Unit uReport. AInterfaceUses und AImplementationUses: ganze uses-Klauseln samt Leerzeile oder
    /// ''; AField: Zeile im private-Teil der Klasse (interface-Teil); AVar: Zeile im var-Abschnitt von Print;
    /// ABody: Zeile im Rumpf von Print. Genau einer der Texte enthält die Marke.</summary>
    class function Report(const AInterfaceUses, AField, AImplementationUses, AVar, ABody: string): string; static;
    /// <summary>AMarked ohne die Marke und ihre Stelle, 0-basiert wie im LSP.</summary>
    class procedure Split(const AMarked: string; out AText: string; out ALine, ACharacter: Integer); static;
    /// <summary>Zeile der Marke bis zur Marke.</summary>
    class function LineOf(const AMarked: string): string; static;
  end;

/// <summary>Einträge der Antwort.</summary>
function ReplyItems(AReply: TJSONObject): TJSONArray;
function ReplyCount(AReply: TJSONObject): Integer;
/// <summary>label des Eintrags AIndex; '' ohne.</summary>
function ReplyLabel(AReply: TJSONObject; AIndex: Integer): string;
/// <summary>kind (CompletionItemKind) des Eintrags AIndex; 0 ohne.</summary>
function ReplyKind(AReply: TJSONObject; AIndex: Integer): Integer;
/// <summary>Stelle des ersten Eintrags mit genau dem label ALabel; -1 ohne.</summary>
function ReplyIndexOf(AReply: TJSONObject; const ALabel: string): Integer;
/// <summary>Eintrag mit genau dem label ALabel; nil ohne.</summary>
function ReplyItem(AReply: TJSONObject; const ALabel: string): TJSONObject;
/// <summary>Die ersten ACount labels, durch Leerzeichen getrennt.</summary>
function ReplyNames(AReply: TJSONObject; ACount: Integer): string;
/// <summary>Zahl der Einträge und die ersten ACount als "label/kind"; für Meldungen.</summary>
function ReplyHead(AReply: TJSONObject; ACount: Integer): string;
/// <summary>Text, den der Eintrag einsetzt: textEdit.newText, sonst insertText, sonst das label.</summary>
function InsertedText(AItem: TJSONObject): string;
/// <summary>AText nach den Änderungen AEdits (TextEdit[] des LSP); nil ändert nichts.</summary>
function ApplyEdits(const AText: string; AEdits: TJSONValue): string;
/// <summary>Units der uses-Klausel im interface-Teil bzw. (AImplementation) im implementation-Teil von AText als
/// "A, B"; '' ohne Klausel.</summary>
function UsesOf(const AText: string; AImplementation: Boolean): string;
/// <summary>So oft steht AWord als ganzes Wort in AText (ohne Groß-/Kleinschreibung).</summary>
function WordCount(const AText, AWord: string): Integer;

/// <summary>Zahl der Signaturen; 0 bei nil.</summary>
function SignatureCount(AHelp: TJSONObject): Integer;
/// <summary>label der Signatur AIndex; '' ohne.</summary>
function SignatureLabel(AHelp: TJSONObject; AIndex: Integer): string;
/// <summary>label der gewählten Signatur (activeSignature); '' ohne.</summary>
function ActiveSignatureLabel(AHelp: TJSONObject): string;
/// <summary>Text des aktiven Parameters in der gewählten Signatur; '' ohne oder wenn die Signatur so viele nicht
/// hat.</summary>
function ActiveParameterText(AHelp: TJSONObject): string;
/// <summary>Alle Signaturen und die Auswahl in einer Zeile; für Meldungen.</summary>
function SignatureState(AHelp: TJSONObject): string;

implementation

uses
  System.SysUtils,
  System.Generics.Defaults,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Lsp.Completion.Postfix;

const
  // Nachbau: Wurzelklasse. Die Namensauflösung sucht TObject im Index; System gilt ohne uses als eingebunden.
  cUnitSystem =
    'unit System;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TObject = class' + cEol +
    '  public' + cEol +
    '    constructor Create;' + cEol +
    '    procedure Free;' + cEol +
    '    procedure FreeInstance; virtual;' + cEol +
    '    destructor Destroy; virtual;' + cEol +
    '    class function ClassName: string;' + cEol +
    '    function ToString: string; virtual;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Listenklasse mit zwei Konstruktoren und Instanz-Membern, dazu zwei Typen mit gleichem Namensanfang.
  cUnitClasses =
    'unit System.Classes;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TStrings = class' + cEol +
    '  end;' + cEol +
    cEol +
    '  TStringList = class(TStrings)' + cEol +
    '  private' + cEol +
    '    FCount: Integer;' + cEol +
    '    FSorted: Boolean;' + cEol +
    '    FCaseSensitive: Boolean;' + cEol +
    '  public' + cEol +
    '    constructor Create; overload;' + cEol +
    '    constructor Create(OwnsObjects: Boolean); overload;' + cEol +
    '    destructor Destroy; override;' + cEol +
    '    function Add(const S: string): Integer;' + cEol +
    '    procedure Clear;' + cEol +
    '    procedure Sort;' + cEol +
    '    property CaseSensitive: Boolean read FCaseSensitive write FCaseSensitive;' + cEol +
    '    property Count: Integer read FCount;' + cEol +
    '    property Sorted: Boolean read FSorted write FSorted;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TStringStream = class' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Format in zwei Überladungen (offenes Array) und Routinen, die mit den getippten Anfängen
  // konkurrieren (Fi…, Tr…).
  cUnitSysUtils =
    'unit System.SysUtils;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TFormatSettings = record' + cEol +
    '    DecimalSeparator: Char;' + cEol +
    '    ThousandSeparator: Char;' + cEol +
    '  end;' + cEol +
    cEol +
    'function Format(const Format: string; const Args: array of const): string; overload;' + cEol +
    'function Format(const Format: string; const Args: array of const;' + cEol +
    '  const AFormatSettings: TFormatSettings): string; overload;' + cEol +
    'function IntToStr(Value: Integer): string;' + cEol +
    'function Trim(const S: string): string;' + cEol +
    'function FileExists(const FileName: string): Boolean;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  cUnitForms =
    'unit Vcl.Forms;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TForm = class' + cEol +
    '  private' + cEol +
    '    FCaption: string;' + cEol +
    '    FEnabled: Boolean;' + cEol +
    '    FTag: Integer;' + cEol +
    '  public' + cEol +
    '    procedure Close;' + cEol +
    '    property Caption: string read FCaption write FCaption;' + cEol +
    '    property Enabled: Boolean read FEnabled write FEnabled;' + cEol +
    '    property Tag: Integer read FTag write FTag;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Eingabefeld mit Text und einem zweiten Member, der mit "Te" beginnt.
  cUnitStdCtrls =
    'unit Vcl.StdCtrls;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TEdit = class' + cEol +
    '  private' + cEol +
    '    FEnabled: Boolean;' + cEol +
    '    FTag: Integer;' + cEol +
    '    FText: string;' + cEol +
    '    FTextHint: string;' + cEol +
    '  public' + cEol +
    '    procedure Clear;' + cEol +
    '    procedure SetFocus;' + cEol +
    '    property Enabled: Boolean read FEnabled write FEnabled;' + cEol +
    '    property Tag: Integer read FTag write FTag;' + cEol +
    '    property Text: string read FText write FText;' + cEol +
    '    property TextHint: string read FTextHint write FTextHint;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TButton = class' + cEol +
    '  private' + cEol +
    '    FCaption: string;' + cEol +
    '  public' + cEol +
    '    procedure Click;' + cEol +
    '    property Caption: string read FCaption write FCaption;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  cUnitDialogs =
    'unit Vcl.Dialogs;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'procedure ShowMessage(const Msg: string);' + cEol +
    'procedure ShowMessageFmt(const Msg: string; const Params: array of const);' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Feld mit AsBoolean, AsFloat, AsInteger, AsString in der Reihenfolge der echten Unit und die Datenmenge
  // mit FieldByName.
  cUnitDb =
    'unit Data.DB;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TField = class' + cEol +
    '  private' + cEol +
    '    FBoolean: Boolean;' + cEol +
    '    FFloat: Double;' + cEol +
    '    FInteger: Integer;' + cEol +
    '    FString: string;' + cEol +
    '    FFieldName: string;' + cEol +
    '  public' + cEol +
    '    procedure Clear;' + cEol +
    '    function IsNull: Boolean;' + cEol +
    '    property AsBoolean: Boolean read FBoolean write FBoolean;' + cEol +
    '    property AsFloat: Double read FFloat write FFloat;' + cEol +
    '    property AsInteger: Integer read FInteger write FInteger;' + cEol +
    '    property AsString: string read FString write FString;' + cEol +
    '    property FieldName: string read FFieldName write FFieldName;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TDataSet = class' + cEol +
    '  private' + cEol +
    '    FActive: Boolean;' + cEol +
    '    FFieldCount: Integer;' + cEol +
    '    FName: string;' + cEol +
    '  public' + cEol +
    '    procedure Open;' + cEol +
    '    procedure Close;' + cEol +
    '    function FieldByName(const FieldName: string): TField;' + cEol +
    '    function FindField(const FieldName: string): TField;' + cEol +
    '    property Active: Boolean read FActive write FActive;' + cEol +
    '    property FieldCount: Integer read FFieldCount;' + cEol +
    '    property Name: string read FName write FName;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  cUnitSqlExpr =
    'unit Data.SqlExpr;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  Data.DB;' + cEol +
    cEol +
    'type' + cEol +
    '  TSQLQuery = class(TDataSet)' + cEol +
    '  private' + cEol +
    '    FCommandText: string;' + cEol +
    '  public' + cEol +
    '    function ExecSQL: Integer;' + cEol +
    '    property CommandText: string read FCommandText write FCommandText;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Formulardatei: die Abfrage mit ihrer Anweisung und einem persistenten Feld.
  cFormDfm =
    'object frmOrders: TfrmOrders' + cEol +
    '  Caption = ''Orders''' + cEol +
    '  object edtName: TEdit' + cEol +
    '  end' + cEol +
    '  object btnLoad: TButton' + cEol +
    '    Caption = ''Load''' + cEol +
    '    OnClick = btnLoadClick' + cEol +
    '  end' + cEol +
    '  object qryOrders: TSQLQuery' + cEol +
    '    SQL.Strings = (' + cEol +
    '      ''select ID, NAME, TOTAL from ORDERS'')' + cEol +
    '    object qryOrdersID: TIntegerField' + cEol +
    '      FieldName = ''ID''' + cEol +
    '    end' + cEol +
    '  end' + cEol +
    'end' + cEol;

  // Das Formular bis einschließlich "begin" der Methode, in der getippt wird.
  cFormBefore =
    'unit uOrderForm;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, System.SysUtils, Vcl.Forms, Vcl.StdCtrls, Vcl.Dialogs, Data.DB, Data.SqlExpr;' + cEol +
    cEol +
    'type' + cEol +
    '  TfrmOrders = class(TForm)' + cEol +
    '    edtName: TEdit;' + cEol +
    '    btnLoad: TButton;' + cEol +
    '    qryOrders: TSQLQuery;' + cEol +
    '    procedure FormCreate(Sender: TObject);' + cEol +
    '    procedure btnLoadClick(Sender: TObject);' + cEol +
    '  private' + cEol +
    '    FLoaded: Boolean;' + cEol +
    '    procedure UpdateTitle;' + cEol +
    '  end;' + cEol +
    cEol +
    'var' + cEol +
    '  frmOrders: TfrmOrders;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    '{$R *.dfm}' + cEol +
    cEol +
    'procedure TfrmOrders.FormCreate(Sender: TObject);' + cEol +
    'begin' + cEol +
    '  FLoaded := False;' + cEol +
    'end;' + cEol +
    cEol +
    cBodyHead + cEol +
    'var' + cEol +
    '  Count: Integer;' + cEol +
    '  sl: TStringList;' + cEol +
    'begin' + cEol;

  // Was unter der getippten Stelle steht: das "end;" der Methode und die nächste Methode.
  cFormAfter =
    cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmOrders.UpdateTitle;' + cEol +
    'begin' + cEol +
    '  Caption := ''Orders'';' + cEol +
    'end;' + cEol +
    cEol +
    'end.';

function ReplyItems(AReply: TJSONObject): TJSONArray;
begin
  Result := AReply.GetValue('items') as TJSONArray;
end;

function ReplyCount(AReply: TJSONObject): Integer;
begin
  Result := ReplyItems(AReply).Count;
end;

function ReplyLabel(AReply: TJSONObject; AIndex: Integer): string;
var
  mItems: TJSONArray;
begin
  Result := '';
  mItems := ReplyItems(AReply);
  if (AIndex >= 0) and (AIndex < mItems.Count) then
  begin
    Result := (mItems.Items[AIndex] as TJSONObject).GetValue<string>('label', '');
  end;
end;

function ReplyKind(AReply: TJSONObject; AIndex: Integer): Integer;
var
  mItems: TJSONArray;
begin
  Result := 0;
  mItems := ReplyItems(AReply);
  if (AIndex >= 0) and (AIndex < mItems.Count) then
  begin
    Result := (mItems.Items[AIndex] as TJSONObject).GetValue<Integer>('kind', 0);
  end;
end;

function ReplyIndexOf(AReply: TJSONObject; const ALabel: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if ReplyLabel(AReply, mIndex) = ALabel then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

function ReplyItem(AReply: TJSONObject; const ALabel: string): TJSONObject;
var
  mIndex: Integer;
begin
  Result := nil;
  mIndex := ReplyIndexOf(AReply, ALabel);
  if mIndex >= 0 then
  begin
    Result := ReplyItems(AReply).Items[mIndex] as TJSONObject;
  end;
end;

function ReplyNames(AReply: TJSONObject; ACount: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if mIndex >= ACount then
    begin
      Break;
    end;
    if mIndex > 0 then
    begin
      Result := Result + ' ';
    end;
    Result := Result + ReplyLabel(AReply, mIndex);
  end;
end;

function ReplyHead(AReply: TJSONObject; ACount: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if mIndex >= ACount then
    begin
      Break;
    end;
    Result := Result + ' ' + ReplyLabel(AReply, mIndex) + '/' + IntToStr(ReplyKind(AReply, mIndex));
  end;
  Result := Format('%d Einträge:%s', [ReplyCount(AReply), Result]);
end;

function InsertedText(AItem: TJSONObject): string;
begin
  Result := '';
  if AItem = nil then
  begin
    Exit;
  end;
  if AItem.GetValue('textEdit') is TJSONObject then
  begin
    Result := TJSONObject(AItem.GetValue('textEdit')).GetValue<string>('newText', '');
  end
  else
  begin
    Result := AItem.GetValue<string>('insertText', AItem.GetValue<string>('label', ''));
  end;
end;

type
  TOffsetEdit = record
    Start: Integer;
    Stop: Integer;
    Text: string;
    Order: Integer;
  end;

/// <summary>Stelle (1-basiert) im Text zu Zeile und Zeichen des LSP; hinter dem Text bei einer Zeile dahinter.
/// </summary>
function OffsetOf(const AText: string; ALine, ACharacter: Integer): Integer;
var
  mIndex, mLine: Integer;
begin
  mLine := 0;
  Result := 1;
  for mIndex := 1 to Length(AText) do
  begin
    if mLine = ALine then
    begin
      Break;
    end;
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
      Result := mIndex + 1;
    end;
  end;
  if mLine < ALine then
  begin
    Result := Length(AText) + 1;
  end;
  Inc(Result, ACharacter);
end;

function ApplyEdits(const AText: string; AEdits: TJSONValue): string;
var
  mEdits: TList<TOffsetEdit>;
  mValue: TJSONValue;
  mEdit: TOffsetEdit;
  mRange: TJSONObject;
begin
  Result := AText;
  if not (AEdits is TJSONArray) then
  begin
    Exit;
  end;
  mEdits := TList<TOffsetEdit>.Create;
  try
    for mValue in TJSONArray(AEdits) do
    begin
      mRange := (mValue as TJSONObject).GetValue('range') as TJSONObject;
      mEdit.Start := OffsetOf(AText, mRange.GetValue<Integer>('start.line'),
        mRange.GetValue<Integer>('start.character'));
      mEdit.Stop := OffsetOf(AText, mRange.GetValue<Integer>('end.line'),
        mRange.GetValue<Integer>('end.character'));
      mEdit.Text := (mValue as TJSONObject).GetValue<string>('newText', '');
      mEdit.Order := mEdits.Count;
      mEdits.Add(mEdit);
    end;
    // Von hinten nach vorn, damit die Stellen davor gültig bleiben.
    mEdits.Sort(TComparer<TOffsetEdit>.Construct(
      function(const ALeft, ARight: TOffsetEdit): Integer
      begin
        Result := ARight.Start - ALeft.Start;
        if Result = 0 then
        begin
          Result := ARight.Order - ALeft.Order;
        end;
      end));
    for mEdit in mEdits do
    begin
      Result := Copy(Result, 1, mEdit.Start - 1) + mEdit.Text + Copy(Result, mEdit.Stop, MaxInt);
    end;
  finally
    mEdits.Free;
  end;
end;

function IsWordChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']);
end;

/// <summary>Stelle (1-basiert) des ganzen Worts AWord in AText ab AFrom; 0 ohne.</summary>
function WordPos(const AText, AWord: string; AFrom: Integer): Integer;
var
  mLower, mWord: string;
  mAt, mEnd: Integer;
begin
  mLower := LowerCase(AText);
  mWord := LowerCase(AWord);
  mAt := Pos(mWord, mLower, AFrom);
  while mAt > 0 do
  begin
    mEnd := mAt + Length(mWord);
    // Ein Punkt davor oder dahinter gehört zu einem längeren Namen (System.Classes).
    if ((mAt = 1) or not (IsWordChar(mLower[mAt - 1]) or (mLower[mAt - 1] = '.'))) and
      ((mEnd > Length(mLower)) or not (IsWordChar(mLower[mEnd]) or
      ((mLower[mEnd] = '.') and (mEnd < Length(mLower)) and IsWordChar(mLower[mEnd + 1])))) then
    begin
      Exit(mAt);
    end;
    mAt := Pos(mWord, mLower, mAt + 1);
  end;
  Result := 0;
end;

function WordCount(const AText, AWord: string): Integer;
var
  mAt: Integer;
begin
  Result := 0;
  mAt := WordPos(AText, AWord, 1);
  while mAt > 0 do
  begin
    Inc(Result);
    mAt := WordPos(AText, AWord, mAt + Length(AWord));
  end;
end;

function UsesOf(const AText: string; AImplementation: Boolean): string;
var
  mSplit, mUses, mStop: Integer;
  mPart, mName: string;
begin
  Result := '';
  mSplit := WordPos(AText, 'implementation', 1);
  if mSplit = 0 then
  begin
    mSplit := Length(AText) + 1;
  end;
  if AImplementation then
  begin
    mPart := Copy(AText, mSplit, MaxInt);
  end
  else
  begin
    mPart := Copy(AText, 1, mSplit - 1);
  end;
  mUses := WordPos(mPart, 'uses', 1);
  if mUses = 0 then
  begin
    Exit;
  end;
  mStop := Pos(';', mPart, mUses);
  if mStop = 0 then
  begin
    mStop := Length(mPart) + 1;
  end;
  for mName in Copy(mPart, mUses + 4, mStop - mUses - 4).Split([',']) do
  begin
    if Result <> '' then
    begin
      Result := Result + ', ';
    end;
    Result := Result + Trim(mName);
  end;
end;

function SignatureList(AHelp: TJSONObject): TJSONArray;
begin
  Result := nil;
  if (AHelp <> nil) and (AHelp.GetValue('signatures') is TJSONArray) then
  begin
    Result := TJSONArray(AHelp.GetValue('signatures'));
  end;
end;

function SignatureCount(AHelp: TJSONObject): Integer;
var
  mList: TJSONArray;
begin
  Result := 0;
  mList := SignatureList(AHelp);
  if mList <> nil then
  begin
    Result := mList.Count;
  end;
end;

function SignatureLabel(AHelp: TJSONObject; AIndex: Integer): string;
var
  mList: TJSONArray;
begin
  Result := '';
  mList := SignatureList(AHelp);
  if (mList <> nil) and (AIndex >= 0) and (AIndex < mList.Count) then
  begin
    Result := (mList.Items[AIndex] as TJSONObject).GetValue<string>('label', '');
  end;
end;

function ActiveSignatureLabel(AHelp: TJSONObject): string;
begin
  Result := '';
  if AHelp <> nil then
  begin
    Result := SignatureLabel(AHelp, AHelp.GetValue<Integer>('activeSignature', -1));
  end;
end;

function ActiveParameterText(AHelp: TJSONObject): string;
var
  mList, mParameters, mRange: TJSONArray;
  mSignature, mParameter: Integer;
  mLabel: string;
begin
  Result := '';
  mList := SignatureList(AHelp);
  if mList = nil then
  begin
    Exit;
  end;
  mSignature := AHelp.GetValue<Integer>('activeSignature', -1);
  mParameter := AHelp.GetValue<Integer>('activeParameter', -1);
  if (mSignature < 0) or (mSignature >= mList.Count) then
  begin
    Exit;
  end;
  mLabel := (mList.Items[mSignature] as TJSONObject).GetValue<string>('label', '');
  mParameters := (mList.Items[mSignature] as TJSONObject).GetValue('parameters') as TJSONArray;
  if (mParameters = nil) or (mParameter < 0) or (mParameter >= mParameters.Count) then
  begin
    Exit;
  end;
  mRange := (mParameters.Items[mParameter] as TJSONObject).GetValue('label') as TJSONArray;
  Result := Copy(mLabel, mRange.Items[0].GetValue<Integer> + 1,
    mRange.Items[1].GetValue<Integer> - mRange.Items[0].GetValue<Integer>);
end;

function SignatureState(AHelp: TJSONObject): string;
var
  mIndex: Integer;
begin
  if AHelp = nil then
  begin
    Exit('keine Signatur');
  end;
  Result := Format('gewählt %d, Parameter %d "%s":', [AHelp.GetValue<Integer>('activeSignature', -1),
    AHelp.GetValue<Integer>('activeParameter', -1), ActiveParameterText(AHelp)]);
  for mIndex := 0 to SignatureCount(AHelp) - 1 do
  begin
    Result := Result + ' [' + SignatureLabel(AHelp, mIndex) + ']';
  end;
end;

{ TSituationServer }

constructor TSituationServer.Create;
begin
  inherited Create;
  FSettings := TCompletionSettings.Default;
  FIndex := TSymbolIndex.Create;
  FStore := TDocumentStore.Create;
  FFiles := TDictionary<string, string>.Create;
  FCompletion := TLspCompletion.Create(FStore, FIndex);
  FCompletion.Hooks.ReadText :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := FFiles.TryGetValue(LowerCase(AFileName), AText);
    end;
  FCompletion.Hooks.SettingsFor :=
    function(const AUri: string): TCompletionSettings
    begin
      Result := FSettings;
    end;
  // Wie die Anwendung die Postfix-Vorlagen einstellt: completion.postfixTemplates schaltet sie, sonst die Vorgabe.
  FCompletion.Hooks.PostfixFor :=
    function(const AUri: string): TPostfixOptions
    begin
      Result := TPostfixOptions.Default;
      Result.Enabled := FSettings.PostfixTemplates;
    end;
  FSignature := TLspSignatureHelp.Create(FStore, FIndex,
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := FFiles.TryGetValue(LowerCase(AFileName), AText);
    end);
  FDispatcher := TJsonRpcDispatcher.Create;
  FCompletion.Attach(FDispatcher);
  FSignature.Attach(FDispatcher);
  AddUnit(cSystemFile, cUnitSystem, True);
  AddUnit(cClassesFile, cUnitClasses, True);
  AddUnit(cSysUtilsFile, cUnitSysUtils, True);
  AddUnit(cFormsFile, cUnitForms, True);
  AddUnit(cStdCtrlsFile, cUnitStdCtrls, True);
  AddUnit(cDialogsFile, cUnitDialogs, True);
  AddUnit(cDbFile, cUnitDb, True);
  AddUnit(cSqlExprFile, cUnitSqlExpr, True);
  // Die beiden Projekt-Units stehen im Stand ihrer Datei im Index: der Rumpf leer, uReport mit einer uses-Klausel
  // je Abschnitt.
  AddUnit(cOrderFormFile, StringReplace(InBody(''), cCursor, '', []), False);
  AddUnit(cReportFile, Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', ''), False);
  FFiles.AddOrSetValue(LowerCase(cOrderFormDfm), cFormDfm);
end;

destructor TSituationServer.Destroy;
begin
  FDispatcher.Free;
  FSignature.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

procedure TSituationServer.AddUnit(const AFileName, AText: string; ALibrary: Boolean);
var
  mUnit: TUnitIndex;
begin
  mUnit := TIndexExtractor.ExtractText(AText, AFileName, nil);
  mUnit.Library_ := ALibrary;
  FIndex.AddUnit(mUnit);
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TSituationServer.InBody(const ATyped: string): string;
begin
  Result := cFormBefore + ATyped + cCursor + cFormAfter;
end;

class function TSituationServer.Report(const AInterfaceUses, AField, AImplementationUses, AVar,
  ABody: string): string;
begin
  Result :=
    'unit uReport;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    AInterfaceUses +
    'type' + cEol +
    '  TStringLayout = (slLeft, slRight);' + cEol +
    cEol +
    '  TReport = class' + cEol +
    '  private' + cEol +
    '    FTitle: string;' + cEol +
    AField +
    '  public' + cEol +
    '    procedure Print;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    AImplementationUses +
    'procedure TReport.Print;' + cEol +
    'var' + cEol +
    '  Total: Integer;' + cEol +
    AVar +
    'begin' + cEol +
    ABody +
    'end;' + cEol +
    cEol +
    'end.';
end;

class procedure TSituationServer.Split(const AMarked: string; out AText: string; out ALine, ACharacter: Integer);
var
  mAt, mIndex, mLineStart: Integer;
begin
  mAt := Pos(cCursor, AMarked);
  if mAt = 0 then
  begin
    raise Exception.Create('Cursor-Marke fehlt');
  end;
  AText := Copy(AMarked, 1, mAt - 1) + Copy(AMarked, mAt + Length(cCursor), MaxInt);
  ALine := 0;
  mLineStart := 1;
  for mIndex := 1 to mAt - 1 do
  begin
    if AMarked[mIndex] = #10 then
    begin
      Inc(ALine);
      mLineStart := mIndex + 1;
    end;
  end;
  ACharacter := mAt - mLineStart;
end;

class function TSituationServer.LineOf(const AMarked: string): string;
var
  mText: string;
  mLine, mCharacter, mAt: Integer;
begin
  Split(AMarked, mText, mLine, mCharacter);
  mAt := Pos(cCursor, AMarked);
  Result := Copy(AMarked, mAt - mCharacter, mCharacter);
end;

function TSituationServer.OpenAt(const AFileName, AMarked: string): TJSONObject;
var
  mText, mUri: string;
  mLine, mCharacter: Integer;
begin
  Split(AMarked, mText, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(AFileName);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, mText);
  Result := TJSONObject.Create;
  Result.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  Result.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
end;

function TSituationServer.Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
var
  mRequest, mResponse: TJSONObject;
begin
  Inc(FId);
  mRequest := TJSONObject.Create;
  try
    mRequest.AddPair('jsonrpc', '2.0');
    mRequest.AddPair('id', TJSONNumber.Create(FId));
    mRequest.AddPair('method', AMethod);
    mRequest.AddPair('params', AParams);
    mResponse := FDispatcher.DispatchMessage(mRequest);
  finally
    mRequest.Free;
  end;
  if mResponse = nil then
  begin
    raise Exception.Create('Keine Antwort auf ' + AMethod);
  end;
  try
    if mResponse.GetValue('result') = nil then
    begin
      raise Exception.Create('Antwort ohne result: ' + mResponse.ToJSON);
    end;
    Result := mResponse.GetValue('result').Clone as TJSONValue;
  finally
    mResponse.Free;
  end;
end;

function TSituationServer.Complete(const AFileName, AMarked, ATrigger: string): TJSONObject;
var
  mParams: TJSONObject;
  mResult: TJSONValue;
begin
  mParams := OpenAt(AFileName, AMarked);
  if ATrigger <> '' then
  begin
    mParams.AddPair('context', TJSONObject.Create.AddPair('triggerKind', TJSONNumber.Create(2))
      .AddPair('triggerCharacter', ATrigger));
  end;
  mResult := Request(TLspCompletion.cMethod, mParams);
  if not (mResult is TJSONObject) then
  begin
    mResult.Free;
    raise Exception.Create('Antwort ohne CompletionList');
  end;
  Result := TJSONObject(mResult);
end;

function TSituationServer.Signature(const AFileName, AMarked: string): TJSONObject;
var
  mResult: TJSONValue;
begin
  mResult := Request(TLspSignatureHelp.cMethod, OpenAt(AFileName, AMarked));
  if mResult is TJSONObject then
  begin
    Result := TJSONObject(mResult);
  end
  else
  begin
    mResult.Free;
    Result := nil;
  end;
end;

end.
