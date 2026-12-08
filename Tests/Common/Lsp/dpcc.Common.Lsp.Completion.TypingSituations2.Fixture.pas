unit dpcc.Common.Lsp.Completion.TypingSituations2.Fixture;

// Ausgangstexte und Zwischenstände von vier weiteren Tippsituationen für die Tests der Vervollständigung und der
// Parameterhilfe (dpcc.Common.Lsp.Completion.TypingSituations2.Tests: Antwort des Servers;
// dpcc.Core.Completion.TypingSituations2.Tests: Liste und Parameter-Hint des Plugins):
//   S6  Schleife:            for i := 0 to List.Count - 1 do / for item in List do / while not qry.Eof do … qry.Next;
//   S7  Bedingung:           if Assigned(x) and (x.Count > 0) then … else … / if not FLoaded then
//   S8  Aufzählung:          Align := alClient; / case Kind of … end; / Anchors := [akLeft, akTop]; / if Align = al…
//   S9  Ereignis zuweisen:   btnOk.OnClick := btnOkClick; / OnClick := nil; / btnNew := TButton.Create(Self); …
// Der Entwickler tippt im vorhandenen Rumpf von
//   procedure TfrmOrderList.FormCreate(Sender: TObject);
// (lokale Variablen i, item, List, x, Kind und btnNew; darunter steht schon das "end;" der Methode, dahinter die
// übrigen Methoden des Formulars). Jeder Zwischenstand ist der bis dahin getippte Text; der Cursor steht an seinem
// Ende, die Zeile ist unfertig.
// Der Index enthält keine RTL. Die Units System, System.Classes, System.SysUtils, Vcl.Controls, Vcl.Forms,
// Vcl.StdCtrls, Data.DB und Data.SqlExpr sind hier wenige Zeilen lange Nachbauten mit den Namen der echten Units und
// als Bibliotheks-Units eingetragen (wie in einem Projekt nachgeladen). Anders als in den Situationen S2 bis S5 haben
// die Komponenten ihre Vorfahren (TComponent, TControl), weil Align, Anchors und OnClick von dort kommen. Das
// Formular hat eine Formulardatei, in der die Ereignisse der Komponenten zugewiesen sind.
// TSituation2Server fragt textDocument/completion und textDocument/signatureHelp über den Dispatcher wie der Editor,
// mit den Vorgaben nach der Installation (TCompletionSettings.Default: Schlüsselwörter an, unscharfer Abgleich).
// Cursor-Marke, Zeilenende, die Dateinamen der Nachbauten und die Lesehilfen für Antworten stehen in
// dpcc.Common.Lsp.Completion.TypingSituations.Fixture.

interface

uses
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture;

const
  cListFormFile = 'C:\P\uOrderList.pas';
  cListFormDfm = 'C:\P\uOrderList.dfm';
  cControlsFile = 'C:\Lib\Vcl.Controls.pas';

  /// <summary>Kopf der Methode, in deren Rumpf S6 bis S9 getippt werden.</summary>
  cListBodyHead = 'procedure TfrmOrderList.FormCreate(Sender: TObject);';

  // S6, Zählschleife: for i := 0 to List.Count - 1 do
  cS6Fo = '  fo';
  cS6For = '  for ';
  cS6ForI = cS6For + 'i';
  cS6Assign = cS6ForI + ' := ';
  cS6Start = cS6Assign + '0 ';
  cS6T = cS6Start + 't';
  cS6To = cS6Start + 'to ';
  cS6ToLi = cS6To + 'Li';
  cS6ListDot = cS6To + 'List.';
  cS6Co = cS6ListDot + 'Co';
  cS6Count = cS6ListDot + 'Count - 1 ';
  cS6D = cS6Count + 'd';
  cS6ForDone = cS6Count + 'do';

  // S6, Schleife über eine Sammlung: for item in List do
  cS6InIt = cS6For + 'it';
  cS6InItem = cS6For + 'item ';
  cS6InI = cS6InItem + 'i';
  cS6In = cS6InItem + 'in ';
  cS6InLi = cS6In + 'Li';
  cS6InList = cS6In + 'List ';
  cS6InD = cS6InList + 'd';
  cS6InDone = cS6InList + 'do';

  // S6, Schleife mit Bedingung: while not qry.Eof do / begin / qry.Next; / end;
  cS6Wh = '  wh';
  cS6While = '  while ';
  cS6WhileN = cS6While + 'n';
  cS6WhileNot = cS6While + 'not ';
  cS6WhileQ = cS6WhileNot + 'q';
  cS6WhileDot = cS6WhileNot + 'qry.';
  cS6WhileEo = cS6WhileDot + 'Eo';
  cS6WhileEof = cS6WhileDot + 'Eof ';
  cS6WhileD = cS6WhileEof + 'd';
  cS6WhileLine1 = cS6WhileEof + 'do' + cEol;
  cS6WhileLine2 = cS6WhileLine1 + '  begin' + cEol;
  cS6BodyDot = cS6WhileLine2 + '    qry.';
  cS6BodyNe = cS6BodyDot + 'Ne';
  cS6BodyNext = cS6BodyDot + 'Next;';
  cS6WhileLine3 = cS6BodyNext + cEol;
  cS6WhileEn = cS6WhileLine3 + '  en';
  cS6WhileDone = cS6WhileLine3 + '  end;';

  // S7: if Assigned(x) and (x.Count > 0) then / x.Clear / else / Close;
  cS7I = '  i';
  cS7IfWord = '  if';
  cS7If = '  if ';
  cS7As = cS7If + 'As';
  cS7Open = cS7If + 'Assigned(';
  cS7Arg = cS7Open + 'x';
  cS7First = cS7Open + 'x) ';
  cS7An = cS7First + 'an';
  cS7And = cS7First + 'and ';
  cS7Paren = cS7And + '(';
  cS7XDot = cS7Paren + 'x.';
  cS7XCo = cS7XDot + 'Co';
  cS7Greater = cS7XDot + 'Count > ';
  cS7Condition = cS7Greater + '0) ';
  cS7Th = cS7Condition + 'th';
  cS7Line1 = cS7Condition + 'then' + cEol;
  cS7ThenDot = cS7Line1 + '    x.';
  cS7Line2 = cS7ThenDot + 'Clear' + cEol;
  cS7El = cS7Line2 + '  el';
  cS7Line3 = cS7Line2 + '  else' + cEol;
  cS7Cl = cS7Line3 + '    Cl';
  cS7Done = cS7Line3 + '    Close;';

  // S7, verneint und mit Block: if not FLoaded then / begin / … / end;
  cS7IfN = cS7If + 'n';
  cS7IfNot = cS7If + 'not ';
  cS7IfNotF = cS7IfNot + 'F';
  cS7NotLine1 = cS7IfNot + 'FLoaded then' + cEol;
  cS7Be = cS7NotLine1 + '  be';
  cS7NotLine2 = cS7NotLine1 + '  begin' + cEol;
  cS7NotLine3 = cS7NotLine2 + '    Close;' + cEol;
  cS7En = cS7NotLine3 + '  en';
  cS7NotDone = cS7NotLine3 + '  end;';
  // S7, zweite Bedingung mit or: if FLoaded or …
  cS7O = cS7If + 'FLoaded o';
  cS7Or = cS7If + 'FLoaded or ';

  // S8, Zuweisung: Align := alClient;
  cS8Al = '  Al';
  cS8Assign = '  Align := ';
  cS8AlC = cS8Assign + 'alC';
  cS8AssignDone = cS8Assign + 'alClient;';

  // S8, Fallunterscheidung: case Kind of / okOffer: Close; / … / end;
  cS8Ca = '  ca';
  cS8Case = '  case ';
  cS8CaseK = cS8Case + 'K';
  cS8CaseKind = cS8Case + 'Kind ';
  cS8CaseO = cS8CaseKind + 'o';
  cS8CaseLine1 = cS8CaseKind + 'of' + cEol;
  cS8Branch = cS8CaseLine1 + '    ';
  cS8BranchOk = cS8Branch + 'ok';
  cS8CaseLine2 = cS8Branch + 'okOffer: Close;' + cEol;
  cS8Branch2 = cS8CaseLine2 + '    ';
  cS8Branch2Ok = cS8Branch2 + 'ok';
  cS8CaseEn = cS8CaseLine2 + '  en';
  cS8CaseDone = cS8CaseLine2 + '  end;';

  // S8, Menge: Anchors := [akLeft, akTop];
  cS8An = '  An';
  cS8SetAssign = '  Anchors := ';
  cS8SetOpen = cS8SetAssign + '[';
  cS8SetAk = cS8SetOpen + 'ak';
  cS8SetFirst = cS8SetOpen + 'akLeft, ';
  cS8SetSecond = cS8SetFirst + 'ak';
  cS8SetDone = cS8SetFirst + 'akTop];';

  // S8, Vergleich: if Align = alClient then
  cS8Compare = '  if Align = ';
  cS8CompareAl = cS8Compare + 'al';
  cS8CompareDone = cS8Compare + 'alClient then';

  // S9, Ereignis einer Komponente des Formulars: btnOk.OnClick := btnOkClick;
  cS9Dot = '  btnOk.';
  cS9On = cS9Dot + 'On';
  cS9Assign = cS9Dot + 'OnClick := ';
  cS9Btn = cS9Assign + 'btn';
  cS9BtnOkC = cS9Assign + 'btnOkC';
  cS9Done = cS9Assign + 'btnOkClick;';

  // S9, eigenes Ereignis des Formulars: OnClick := nil;
  cS9Own = '  OnClick := ';
  cS9Ni = cS9Own + 'ni';
  cS9NilDone = cS9Own + 'nil;';

  // S9, zur Laufzeit erzeugte Komponente: btnNew := TButton.Create(Self); / btnNew.OnClick := btnOkClick;
  cS9NewCreate = '  btnNew := TButton.Create(';
  cS9NewLine1 = cS9NewCreate + 'Self);' + cEol;
  cS9NewDot = cS9NewLine1 + '  btnNew.';
  cS9NewOn = cS9NewDot + 'On';
  cS9NewAssign = cS9NewDot + 'OnClick := ';
  cS9NewBtn = cS9NewAssign + 'btn';
  cS9NewDone = cS9NewAssign + 'btnOkClick;';

type
  /// <summary>Server für die Tippsituationen S6 bis S9: Index mit den Nachbauten und dem Formular, Vervollständigung
  /// und Parameterhilfe an einem Dispatcher.</summary>
  TSituation2Server = class
  private
    FIndex: ISymbolIndex;
    FStore: IDocumentStore;
    FCompletion: TLspCompletion;
    FSignature: TLspSignatureHelp;
    FDispatcher: TJsonRpcDispatcher;
    FFiles: TDictionary<string, string>;
    FSettings: TCompletionSettings;
    FId: Integer;
    function GetSnippets: Boolean;
    procedure SetSnippets(AValue: Boolean);
    /// <summary>Unit für den Index und für das Lesen von Dateien; ALibrary: als Bibliotheks-Unit.</summary>
    procedure AddUnit(const AFileName, AText: string; ALibrary: Boolean);
    /// <summary>Öffnet AMarked ohne die Marke als Dokument des Formulars und liefert die Parameter mit der Stelle der
    /// Marke.</summary>
    function OpenAt(const AMarked: string): TJSONObject;
    /// <summary>Schickt die Anfrage und liefert eine Kopie von result (JSON-null möglich).</summary>
    function Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion an der Marke in AMarked (Text des Formulars); ATrigger = '' wie
    /// Strg+Leertaste, sonst das Auslösezeichen. Der Aufrufer gibt frei.</summary>
    function Complete(const AMarked, ATrigger: string): TJSONObject;
    /// <summary>Antwort auf textDocument/signatureHelp an der Marke; nil, wenn der Server null antwortet. Der
    /// Aufrufer gibt frei.</summary>
    function Signature(const AMarked: string): TJSONObject;
    /// <summary>Einstellungen der Vervollständigung für die nächsten Anfragen (Vorgabe: nach der Installation).
    /// </summary>
    property Settings: TCompletionSettings read FSettings write FSettings;
    /// <summary>Vorlagen mit Platzhaltern, wie der Server sie nur einem Editor schickt, der sie versteht (das Plugin
    /// meldet das); Vorgabe aus.</summary>
    property Snippets: Boolean read GetSnippets write SetSnippets;
    /// <summary>Das Formular mit ATyped im Rumpf von FormCreate, die Marke dahinter.</summary>
    class function InBody(const ATyped: string): string; static;
  end;

implementation

uses
  System.SysUtils,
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
    '    destructor Destroy; virtual;' + cEol +
    '    class function ClassName: string;' + cEol +
    '    function ToString: string; virtual;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: der Methodenzeiger der einfachen Ereignisse, die Wurzel der Komponenten und die Liste, über die die
  // Schleifen laufen (Count, Aufzählung mit GetEnumerator).
  cUnitClasses =
    'unit System.Classes;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TNotifyEvent = procedure(Sender: TObject) of object;' + cEol +
    cEol +
    '  TComponent = class' + cEol +
    '  private' + cEol +
    '    FName: string;' + cEol +
    '    FTag: Integer;' + cEol +
    '  public' + cEol +
    '    constructor Create(AOwner: TComponent); virtual;' + cEol +
    '    property Name: string read FName write FName;' + cEol +
    '    property Tag: Integer read FTag write FTag;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TStringsEnumerator = class' + cEol +
    '  public' + cEol +
    '    function GetCurrent: string;' + cEol +
    '    function MoveNext: Boolean;' + cEol +
    '    property Current: string read GetCurrent;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TStrings = class' + cEol +
    '  private' + cEol +
    '    FCount: Integer;' + cEol +
    '  public' + cEol +
    '    function Add(const S: string): Integer;' + cEol +
    '    procedure Clear;' + cEol +
    '    function GetEnumerator: TStringsEnumerator;' + cEol +
    '    function IndexOf(const S: string): Integer;' + cEol +
    '    property Count: Integer read FCount;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TStringList = class(TStrings)' + cEol +
    '  private' + cEol +
    '    FSorted: Boolean;' + cEol +
    '  public' + cEol +
    '    procedure Sort;' + cEol +
    '    property Sorted: Boolean read FSorted write FSorted;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Routinen, die mit den getippten Anfängen konkurrieren (Fo…, I…, T…, F…).
  cUnitSysUtils =
    'unit System.SysUtils;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'function Format(const Format: string; const Args: array of const): string;' + cEol +
    'function IntToStr(Value: Integer): string;' + cEol +
    'function Trim(const S: string): string;' + cEol +
    'function FileExists(const FileName: string): Boolean;' + cEol +
    'procedure FreeAndNil(var Obj);' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: die Aufzählung TAlign, die Menge TAnchors, ein zweiter Ereignistyp und das Steuerelement, von dem
  // Align, Anchors und OnClick kommen.
  cUnitControls =
    'unit Vcl.Controls;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes;' + cEol +
    cEol +
    'type' + cEol +
    '  TAlign = (alNone, alTop, alBottom, alLeft, alRight, alClient, alCustom);' + cEol +
    '  TAnchorKind = (akLeft, akTop, akRight, akBottom);' + cEol +
    '  TAnchors = set of TAnchorKind;' + cEol +
    '  TKeyPressEvent = procedure(Sender: TObject; var Key: Char) of object;' + cEol +
    cEol +
    '  TControl = class(TComponent)' + cEol +
    '  private' + cEol +
    '    FAlign: TAlign;' + cEol +
    '    FAnchors: TAnchors;' + cEol +
    '    FEnabled: Boolean;' + cEol +
    '    FVisible: Boolean;' + cEol +
    '    FOnClick: TNotifyEvent;' + cEol +
    '  public' + cEol +
    '    procedure Hide;' + cEol +
    '    procedure Show;' + cEol +
    '    property Align: TAlign read FAlign write FAlign;' + cEol +
    '    property Anchors: TAnchors read FAnchors write FAnchors;' + cEol +
    '    property Enabled: Boolean read FEnabled write FEnabled;' + cEol +
    '    property Visible: Boolean read FVisible write FVisible;' + cEol +
    '    property OnClick: TNotifyEvent read FOnClick write FOnClick;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  cUnitForms =
    'unit Vcl.Forms;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, Vcl.Controls;' + cEol +
    cEol +
    'type' + cEol +
    '  TForm = class(TControl)' + cEol +
    '  private' + cEol +
    '    FCaption: string;' + cEol +
    '    FOnCreate: TNotifyEvent;' + cEol +
    '  public' + cEol +
    '    procedure Close;' + cEol +
    '    property Caption: string read FCaption write FCaption;' + cEol +
    '    property OnCreate: TNotifyEvent read FOnCreate write FOnCreate;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Eingabefeld mit einem Ereignis, dessen Typ zwei Parameter hat, und die Schaltfläche.
  cUnitStdCtrls =
    'unit Vcl.StdCtrls;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, Vcl.Controls;' + cEol +
    cEol +
    'type' + cEol +
    '  TEdit = class(TControl)' + cEol +
    '  private' + cEol +
    '    FText: string;' + cEol +
    '    FOnChange: TNotifyEvent;' + cEol +
    '    FOnKeyPress: TKeyPressEvent;' + cEol +
    '  public' + cEol +
    '    procedure Clear;' + cEol +
    '    property Text: string read FText write FText;' + cEol +
    '    property OnChange: TNotifyEvent read FOnChange write FOnChange;' + cEol +
    '    property OnKeyPress: TKeyPressEvent read FOnKeyPress write FOnKeyPress;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TButton = class(TControl)' + cEol +
    '  private' + cEol +
    '    FCaption: string;' + cEol +
    '    FCancel: Boolean;' + cEol +
    '  public' + cEol +
    '    procedure Click;' + cEol +
    '    property Caption: string read FCaption write FCaption;' + cEol +
    '    property Cancel: Boolean read FCancel write FCancel;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: die Datenmenge mit Eof und Next für die while-Schleife.
  cUnitDb =
    'unit Data.DB;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes;' + cEol +
    cEol +
    'type' + cEol +
    '  TField = class' + cEol +
    '  private' + cEol +
    '    FInteger: Integer;' + cEol +
    '    FString: string;' + cEol +
    '  public' + cEol +
    '    property AsInteger: Integer read FInteger write FInteger;' + cEol +
    '    property AsString: string read FString write FString;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TDataSet = class(TComponent)' + cEol +
    '  private' + cEol +
    '    FActive: Boolean;' + cEol +
    '    FBof: Boolean;' + cEol +
    '    FEof: Boolean;' + cEol +
    '    FRecordCount: Integer;' + cEol +
    '  public' + cEol +
    '    procedure Open;' + cEol +
    '    procedure Close;' + cEol +
    '    procedure First;' + cEol +
    '    procedure Next;' + cEol +
    '    function FieldByName(const FieldName: string): TField;' + cEol +
    '    function IsEmpty: Boolean;' + cEol +
    '    property Active: Boolean read FActive write FActive;' + cEol +
    '    property Bof: Boolean read FBof;' + cEol +
    '    property Eof: Boolean read FEof;' + cEol +
    '    property RecordCount: Integer read FRecordCount;' + cEol +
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

  // Formulardatei: die Komponenten mit ihren zugewiesenen Ereignissen.
  cFormDfm =
    'object frmOrderList: TfrmOrderList' + cEol +
    '  Caption = ''Orders''' + cEol +
    '  OnCreate = FormCreate' + cEol +
    '  object edtFilter: TEdit' + cEol +
    '    OnKeyPress = edtFilterKeyPress' + cEol +
    '  end' + cEol +
    '  object btnOk: TButton' + cEol +
    '    Caption = ''OK''' + cEol +
    '    OnClick = btnOkClick' + cEol +
    '  end' + cEol +
    '  object btnCancel: TButton' + cEol +
    '    Caption = ''Cancel''' + cEol +
    '    OnClick = btnCancelClick' + cEol +
    '  end' + cEol +
    '  object qry: TSQLQuery' + cEol +
    '    SQL.Strings = (' + cEol +
    '      ''select ID, NAME from ORDERS'')' + cEol +
    '  end' + cEol +
    'end' + cEol;

  // Das Formular bis einschließlich "begin" der Methode, in der getippt wird. Zu TNotifyEvent passen FormCreate,
  // btnOkClick und btnCancelClick; edtFilterKeyPress (zwei Parameter), IsReady (Funktion) und Refresh (ohne
  // Parameter) passen nicht.
  cFormBefore =
    'unit uOrderList;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, System.SysUtils, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Data.DB, Data.SqlExpr;' + cEol +
    cEol +
    'type' + cEol +
    '  TOrderKind = (okOffer, okOrder, okInvoice);' + cEol +
    cEol +
    '  TfrmOrderList = class(TForm)' + cEol +
    '    edtFilter: TEdit;' + cEol +
    '    btnOk: TButton;' + cEol +
    '    btnCancel: TButton;' + cEol +
    '    qry: TSQLQuery;' + cEol +
    '    procedure FormCreate(Sender: TObject);' + cEol +
    '    procedure btnOkClick(Sender: TObject);' + cEol +
    '    procedure btnCancelClick(Sender: TObject);' + cEol +
    '    procedure edtFilterKeyPress(Sender: TObject; var Key: Char);' + cEol +
    '  private' + cEol +
    '    FKind: TOrderKind;' + cEol +
    '    FLoaded: Boolean;' + cEol +
    '    function IsReady: Boolean;' + cEol +
    '    procedure Refresh;' + cEol +
    '  end;' + cEol +
    cEol +
    'var' + cEol +
    '  frmOrderList: TfrmOrderList;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    '{$R *.dfm}' + cEol +
    cEol +
    cListBodyHead + cEol +
    'var' + cEol +
    '  i: Integer;' + cEol +
    '  item: string;' + cEol +
    '  List: TStringList;' + cEol +
    '  x: TStringList;' + cEol +
    '  Kind: TOrderKind;' + cEol +
    '  btnNew: TButton;' + cEol +
    'begin' + cEol;

  // Was unter der getippten Stelle steht: das "end;" der Methode und die übrigen Methoden des Formulars.
  cFormAfter =
    cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmOrderList.btnOkClick(Sender: TObject);' + cEol +
    'begin' + cEol +
    '  Close;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmOrderList.btnCancelClick(Sender: TObject);' + cEol +
    'begin' + cEol +
    '  Close;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmOrderList.edtFilterKeyPress(Sender: TObject; var Key: Char);' + cEol +
    'begin' + cEol +
    '  Refresh;' + cEol +
    'end;' + cEol +
    cEol +
    'function TfrmOrderList.IsReady: Boolean;' + cEol +
    'begin' + cEol +
    '  Result := FLoaded;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmOrderList.Refresh;' + cEol +
    'begin' + cEol +
    '  FLoaded := True;' + cEol +
    'end;' + cEol +
    cEol +
    'end.';

{ TSituation2Server }

constructor TSituation2Server.Create;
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
  AddUnit(cControlsFile, cUnitControls, True);
  AddUnit(cFormsFile, cUnitForms, True);
  AddUnit(cStdCtrlsFile, cUnitStdCtrls, True);
  AddUnit(cDbFile, cUnitDb, True);
  AddUnit(cSqlExprFile, cUnitSqlExpr, True);
  // Das Formular steht im Stand seiner Datei im Index: der Rumpf von FormCreate leer.
  AddUnit(cListFormFile, StringReplace(InBody(''), cCursor, '', []), False);
  FFiles.AddOrSetValue(LowerCase(cListFormDfm), cFormDfm);
end;

destructor TSituation2Server.Destroy;
begin
  FDispatcher.Free;
  FSignature.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

function TSituation2Server.GetSnippets: Boolean;
begin
  Result := FCompletion.Hooks.SnippetSupport;
end;

procedure TSituation2Server.SetSnippets(AValue: Boolean);
begin
  FCompletion.Hooks.SnippetSupport := AValue;
end;

procedure TSituation2Server.AddUnit(const AFileName, AText: string; ALibrary: Boolean);
var
  mUnit: TUnitIndex;
begin
  mUnit := TIndexExtractor.ExtractText(AText, AFileName, nil);
  mUnit.Library_ := ALibrary;
  FIndex.AddUnit(mUnit);
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TSituation2Server.InBody(const ATyped: string): string;
begin
  Result := cFormBefore + ATyped + cCursor + cFormAfter;
end;

function TSituation2Server.OpenAt(const AMarked: string): TJSONObject;
var
  mText, mUri: string;
  mLine, mCharacter: Integer;
begin
  TSituationServer.Split(AMarked, mText, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cListFormFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, mText);
  Result := TJSONObject.Create;
  Result.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  Result.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
end;

function TSituation2Server.Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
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

function TSituation2Server.Complete(const AMarked, ATrigger: string): TJSONObject;
var
  mParams: TJSONObject;
  mResult: TJSONValue;
begin
  mParams := OpenAt(AMarked);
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

function TSituation2Server.Signature(const AMarked: string): TJSONObject;
var
  mResult: TJSONValue;
begin
  mResult := Request(TLspSignatureHelp.cMethod, OpenAt(AMarked));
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
