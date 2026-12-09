unit dpcc.Common.Lsp.Completion.TypingSituations3.Fixture;

// Ausgangstexte und Zwischenstände von fünf weiteren Tippsituationen für die Tests der Vervollständigung und der
// Parameterhilfe (dpcc.Common.Lsp.Completion.TypingSituations3.Tests: Antwort des Servers;
// dpcc.Core.Completion.TypingSituations3.Tests: Liste und Parameter-Hint des Plugins):
//   S10 Methodenkopf:        procedure Rename(const ANewName: string); / procedure TfrmCustomer.DoSomething(…);
//   S11 Überschreiben:       procedure Loaded; override; / override Destroy / inherited Create(AOwner);
//   S12 Property:            property Name: string read FName write SetName; / FCustomer.Name := s;
//   S13 Exception:           raise EArgumentException.Create('…'); / try … except on E: EConvertError do … end;
//   S14 Generische Sammlung: Numbers: TList<Integer>; / L := TList<Integer>.Create; / L.Add(42); / for x in L do
// Anders als in S2 bis S9 wird nicht nur in einem Methodenrumpf getippt. Die Unit uCustomer hat sechs Stellen, an
// denen ein Zwischenstand stehen kann; jede Stelle ist eine eigene Zeile:
//   InCustomer  im public-Abschnitt von TCustomer, hinter den vorhandenen Properties (S12),
//   InForm      im public-Abschnitt von TfrmCustomer, hinter dem Konstruktor (S10, S11),
//   InCreate    im Rumpf von TfrmCustomer.Create vor seiner einzigen Anweisung (S11),
//   InVar       im var-Abschnitt von TfrmCustomer.btnSaveClick hinter den lokalen Variablen (S14),
//   InBody      im Rumpf von TfrmCustomer.btnSaveClick, darunter dessen "end;" (S12, S13, S14),
//   InImpl      im implementation-Teil hinter der letzten Methode, darunter "end." (S10).
// Jeder Zwischenstand ist der bis dahin getippte Text; der Cursor steht an seinem Ende, die Zeile ist unfertig.
// Enthält ein Zwischenstand die Marke selbst, steht der Cursor dort (Text rechts davon steht schon da).
// Die Datei im Index ist der gespeicherte Stand: alle Stellen leer, nur in TCustomer steht schon die fertige
// Property aus S12 (property Name: string read FName write SetName;). Außer bei InCustomer steht diese Zeile auch im
// Editor, damit FCustomer.Name in S12 etwas findet. In der Klasse des Formulars sind DoSomething und GetTotal
// deklariert, aber nicht implementiert; der Konstruktor überschreibt Create schon.
// Der Index enthält keine RTL. Die Units System, System.Classes (TComponent mit den virtuellen Methoden Create,
// Loaded, Notification und Destroy), System.SysUtils (Exception-Klassen), System.Generics.Collections (TList<T>,
// TObjectList<T: class>, TDictionary<TKey, TValue>), Vcl.Controls, Vcl.Forms und Vcl.StdCtrls sind hier wenige
// Zeilen lange Nachbauten mit den Namen der echten Units und als Bibliotheks-Units eingetragen. Sie unterscheiden
// sich von denen in S2 bis S9, darum stehen sie hier; die Dateinamen kommen von dort.
// TSituation3Server fragt textDocument/completion und textDocument/signatureHelp über den Dispatcher wie der Editor,
// mit den Vorgaben nach der Installation (TCompletionSettings.Default). Cursor-Marke, Zeilenende, Dateinamen und die
// Lesehilfen für Antworten stehen in dpcc.Common.Lsp.Completion.TypingSituations.Fixture.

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
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture,
  dpcc.Common.Lsp.Completion.TypingSituations2.Fixture;

const
  cCustomerFile = 'C:\P\uCustomer.pas';
  cCustomerDfm = 'C:\P\uCustomer.dfm';
  cGenericsFile = 'C:\Lib\System.Generics.Collections.pas';

  // S10, Deklaration in der Klasse des Formulars (InForm): procedure Rename(const ANewName: string);
  cS10Decl = '    procedure Rename(const ANewName: ';
  cS10DeclSt = cS10Decl + 'st';
  cS10DeclDone = cS10Decl + 'string);';
  // S10, Funktion mit Ergebnistyp (InForm): function CountOrders: Integer;
  cS10Func = '    function CountOrders: ';
  cS10FuncInt = cS10Func + 'Int';
  cS10FuncInteg = cS10Func + 'Integ';
  cS10FuncDone = cS10Func + 'Integer;';
  // S10, neuer Name in der Klasse, den kein Vorfahr hat (InForm)
  cS10NewName = '    procedure DoS';
  // S10, Kopf im implementation-Teil (InImpl): procedure TfrmCustomer.DoSomething(const AName: string);
  cS10HeadClass = 'procedure TfrmC';
  cS10Head = 'procedure TfrmCustomer.';
  cS10HeadDo = cS10Head + 'Do';
  cS10HeadDone = cS10Head + 'DoSomething(const AName: string);';
  /// <summary>Cursor hinter dem Punkt, die Parameter stehen schon rechts davon.</summary>
  cS10HeadBeforeParams = cS10Head + cCursor + '(const AName: string);';
  cS10FuncHead = 'function TfrmCustomer.';
  cS10FuncHeadDone = cS10FuncHead + 'GetTotal: Integer;';

  // S11, in der Klasse des Formulars (InForm): procedure Loaded; override; / override … / destructor …
  cS11Proc = '    procedure ';
  cS11ProcLo = cS11Proc + 'Lo';
  cS11ProcNo = cS11Proc + 'No';
  cS11Function = '    function ';
  cS11Ov = '    ov';
  cS11Override = '    override ';
  cS11OverrideLo = cS11Override + 'Lo';
  cS11OverrideDe = cS11Override + 'De';
  cS11Destructor = '    destructor ';
  cS11Directive = '    procedure Loaded; ';
  cS11DirectiveOv = cS11Directive + 'ov';
  cS11DirectiveOverr = cS11Directive + 'overr';
  cS11DirectiveDone = cS11Directive + 'override;';
  // S11, im Rumpf des Konstruktors (InCreate): inherited Create(AOwner);
  cS11Inh = '  inh';
  cS11Inherited = '  inherited ';
  cS11InheritedCr = cS11Inherited + 'Cr';
  cS11InheritedOpen = cS11Inherited + 'Create(';
  cS11InheritedDone = cS11InheritedOpen + 'AOwner);';

  // S12, in TCustomer (InCustomer): property Name: string read FName write SetName;
  cS12Head = '    property Name: string ';
  cS12R = cS12Head + 'r';
  cS12Read = cS12Head + 'read ';
  cS12ReadF = cS12Read + 'F';
  cS12ReadDone = cS12Read + 'FName ';
  cS12W = cS12ReadDone + 'w';
  cS12Write = cS12ReadDone + 'write ';
  cS12WriteS = cS12Write + 'S';
  /// <summary>Die fertige Zeile; sie steht auch in der Datei im Index.</summary>
  cS12Line = cS12Write + 'SetName;';
  // S12, Direktiven hinter den Zugriffen (InCustomer): property Active: Boolean read FActive write FActive default
  cS12Flag = '    property Active: Boolean read FActive write FActive ';
  cS12FlagSt = cS12Flag + 'st';
  cS12FlagDe = cS12Flag + 'de';
  cS12FlagDone = cS12Flag + 'default False;';
  // S12, Zugriff im Rumpf (InBody): FCustomer.Name := s;
  cS12ObjDot = '  FCustomer.';
  cS12ObjNa = cS12ObjDot + 'Na';
  cS12ObjAssign = cS12ObjDot + 'Name := ';
  cS12ObjDone = cS12ObjAssign + 's;';

  // S13, auslösen (InBody): raise EArgumentException.Create('Name fehlt');
  cS13Ra = '  ra';
  cS13Raise = '  raise ';
  cS13RaiseE = cS13Raise + 'E';
  cS13RaiseEArg = cS13Raise + 'EArg';
  cS13RaiseDot = cS13Raise + 'EArgumentException.';
  cS13RaiseCr = cS13RaiseDot + 'Cr';
  cS13RaiseOpen = cS13RaiseDot + 'Create(';
  cS13RaiseDone = cS13RaiseOpen + '''Name fehlt'');';
  // S13, abfangen (InBody): try / n := StrToInt(s); / except / on E: EConvertError do / s := E.Message; / end;
  cS13TryLines = '  try' + cEol + '    n := StrToInt(s);' + cEol;
  cS13Ex = cS13TryLines + '  ex';
  cS13Except = cS13TryLines + '  except' + cEol;
  cS13On = cS13Except + '    on';
  cS13Handler = cS13Except + '    on E: ';
  cS13HandlerE = cS13Handler + 'E';
  cS13HandlerLine = cS13Handler + 'EConvertError do' + cEol;
  cS13MessageDot = cS13HandlerLine + '      s := E.';
  cS13MessageMe = cS13MessageDot + 'Me';
  cS13HandlerDone = cS13MessageDot + 'Message;' + cEol;
  /// <summary>Zweiter Zweig desselben except.</summary>
  cS13Second = cS13HandlerDone + '    on E: ';
  cS13Done = cS13HandlerDone + '  end;';

  // S14, Variablen (InVar): Numbers: TList<Integer>; / Customers: TObjectList<…> / Ages: TDictionary<string, Integer>;
  cS14Var = '  Numbers: TList<';
  cS14VarInt = cS14Var + 'Int';
  cS14VarDone = cS14Var + 'Integer>;';
  cS14ObjList = '  Customers: TObjectList<';
  cS14Dict = '  Ages: TDictionary<';
  cS14DictSt = cS14Dict + 'st';
  cS14DictSecond = cS14Dict + 'string, ';
  cS14DictDone = cS14DictSecond + 'Integer>;';
  // S14, Liste im Rumpf (InBody): L := TList<Integer>.Create; / L.Add(42); / for x in L do
  cS14Assign = '  L := ';
  cS14AssignT = cS14Assign + 'T';
  cS14TypeDot = cS14Assign + 'TList<Integer>.';
  cS14TypeCr = cS14TypeDot + 'Cr';
  cS14Create = cS14TypeDot + 'Create;';
  cS14Line1 = cS14Create + cEol;
  cS14AddDot = cS14Line1 + '  L.';
  cS14AddAd = cS14AddDot + 'Ad';
  cS14AddOpen = cS14AddDot + 'Add(';
  cS14AddDone = cS14AddOpen + '42);';
  cS14Line2 = cS14AddDone + cEol;
  cS14For = cS14Line2 + '  for x in ';
  cS14ForL = cS14For + 'L';
  cS14ForD = cS14For + 'L d';
  cS14ForDone = cS14For + 'L do';
  // S14, Wörterbuch im Rumpf (InBody): D.TryGetValue(s, n) / n := D.Items[s];
  cS14DictDot = '  D.';
  cS14DictTr = cS14DictDot + 'Tr';
  cS14TryOpen = '  if D.TryGetValue(';
  cS14TrySecond = cS14TryOpen + 's, ';
  cS14TryDone = cS14TrySecond + 'n) then';
  cS14Items = '  n := D.Items[';
  cS14ItemsDone = cS14Items + 's];';

type
  /// <summary>Server für die Tippsituationen S10 bis S14: Index mit den Nachbauten und der Unit uCustomer,
  /// Vervollständigung und Parameterhilfe an einem Dispatcher.</summary>
  TSituation3Server = class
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
    /// <summary>Öffnet AMarked ohne die Marke als Dokument uCustomer und liefert die Parameter mit der Stelle der
    /// Marke.</summary>
    function OpenAt(const AMarked: string): TJSONObject;
    /// <summary>Schickt die Anfrage und liefert eine Kopie von result (JSON-null möglich).</summary>
    function Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
    /// <summary>ATyped mit der Marke dahinter; steht die Marke schon darin, unverändert.</summary>
    class function Marked(const ATyped: string): string; static;
    /// <summary>Die Unit mit den Texten der sechs Stellen.</summary>
    class function Compose(const ACustomer, AForm, ACreate, AVar, ABody, AImpl: string): string; static;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Antwort auf textDocument/completion an der Marke in AMarked (Text von uCustomer); ATrigger = '' wie
    /// Strg+Leertaste, sonst das Auslösezeichen. Der Aufrufer gibt frei.</summary>
    function Complete(const AMarked, ATrigger: string): TJSONObject;
    /// <summary>Antwort auf textDocument/signatureHelp an der Marke; nil, wenn der Server null antwortet. Der
    /// Aufrufer gibt frei.</summary>
    function Signature(const AMarked: string): TJSONObject;
    /// <summary>Einstellungen der Vervollständigung für die nächsten Anfragen (Vorgabe: nach der Installation).
    /// </summary>
    property Settings: TCompletionSettings read FSettings write FSettings;
    /// <summary>Vorlagen mit Platzhaltern, wie der Server sie nur einem Editor schickt, der sie versteht; Vorgabe
    /// aus.</summary>
    property Snippets: Boolean read GetSnippets write SetSnippets;
    /// <summary>Der gespeicherte Stand von uCustomer, wie er im Index steht (ohne Marke).</summary>
    class function FileText: string; static;
    /// <summary>uCustomer mit ATyped in TCustomer hinter den Properties, die Marke dahinter.</summary>
    class function InCustomer(const ATyped: string): string; static;
    /// <summary>uCustomer mit ATyped in TfrmCustomer hinter dem Konstruktor.</summary>
    class function InForm(const ATyped: string): string; static;
    /// <summary>uCustomer mit ATyped im Rumpf von TfrmCustomer.Create.</summary>
    class function InCreate(const ATyped: string): string; static;
    /// <summary>uCustomer mit ATyped im var-Abschnitt von TfrmCustomer.btnSaveClick.</summary>
    class function InVar(const ATyped: string): string; static;
    /// <summary>uCustomer mit ATyped im Rumpf von TfrmCustomer.btnSaveClick.</summary>
    class function InBody(const ATyped: string): string; static;
    /// <summary>uCustomer mit ATyped im implementation-Teil hinter der letzten Methode.</summary>
    class function InImpl(const ATyped: string): string; static;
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
  // Platzhalter der sechs Stellen in cCustomerText; jeder steht allein in seiner Zeile.
  cMarkCustomer = '@@CUSTOMER@@';
  cMarkForm = '@@FORM@@';
  cMarkCreate = '@@CREATE@@';
  cMarkVar = '@@VAR@@';
  cMarkBody = '@@BODY@@';
  cMarkImpl = '@@IMPL@@';

  // Nachbau: Wurzelklasse mit dem virtuellen Destruktor und der virtuellen Funktion ToString.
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

  // Nachbau: die Wurzel der Komponenten mit den virtuellen Methoden, die ein Formular überschreibt.
  cUnitClasses =
    'unit System.Classes;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TOperation = (opInsert, opRemove);' + cEol +
    '  TNotifyEvent = procedure(Sender: TObject) of object;' + cEol +
    cEol +
    '  TComponent = class' + cEol +
    '  private' + cEol +
    '    FName: string;' + cEol +
    '    FTag: Integer;' + cEol +
    '  protected' + cEol +
    '    procedure Loaded; virtual;' + cEol +
    '    procedure Notification(AComponent: TComponent; Operation: TOperation); virtual;' + cEol +
    '  public' + cEol +
    '    constructor Create(AOwner: TComponent); virtual;' + cEol +
    '    destructor Destroy; override;' + cEol +
    '    property Name: string read FName write FName;' + cEol +
    '    property Tag: Integer read FTag write FTag;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Exception-Klassen mit Create und CreateFmt, dazu Routinen, die im try-Block stehen.
  cUnitSysUtils =
    'unit System.SysUtils;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  Exception = class(TObject)' + cEol +
    '  private' + cEol +
    '    FMessage: string;' + cEol +
    '  public' + cEol +
    '    constructor Create(const Msg: string);' + cEol +
    '    constructor CreateFmt(const Msg: string; const Args: array of const);' + cEol +
    '    property Message: string read FMessage write FMessage;' + cEol +
    '  end;' + cEol +
    cEol +
    '  EAbort = class(Exception)' + cEol +
    '  end;' + cEol +
    cEol +
    '  EConvertError = class(Exception)' + cEol +
    '  end;' + cEol +
    cEol +
    '  EArgumentException = class(Exception)' + cEol +
    '  end;' + cEol +
    cEol +
    '  EArgumentOutOfRangeException = class(EArgumentException)' + cEol +
    '  end;' + cEol +
    cEol +
    'function StrToInt(const S: string): Integer;' + cEol +
    'function IntToStr(Value: Integer): string;' + cEol +
    'function Format(const Format: string; const Args: array of const): string;' + cEol +
    'function Trim(const S: string): string;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: generische Liste, Objektliste mit Constraint und Wörterbuch mit Index-Property als default.
  cUnitGenerics =
    'unit System.Generics.Collections;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'type' + cEol +
    '  TEnumerator<T> = class' + cEol +
    '  public' + cEol +
    '    function GetCurrent: T;' + cEol +
    '    function MoveNext: Boolean;' + cEol +
    '    property Current: T read GetCurrent;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TList<T> = class' + cEol +
    '  private' + cEol +
    '    FCount: Integer;' + cEol +
    '    function GetItem(Index: Integer): T;' + cEol +
    '    procedure SetItem(Index: Integer; const Value: T);' + cEol +
    '  public' + cEol +
    '    constructor Create;' + cEol +
    '    function Add(const Value: T): Integer;' + cEol +
    '    procedure Clear;' + cEol +
    '    procedure Delete(Index: Integer);' + cEol +
    '    function IndexOf(const Value: T): Integer;' + cEol +
    '    function Remove(const Value: T): Integer;' + cEol +
    '    function GetEnumerator: TEnumerator<T>;' + cEol +
    '    property Count: Integer read FCount;' + cEol +
    '    property Items[Index: Integer]: T read GetItem write SetItem; default;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TObjectList<T: class> = class(TList<T>)' + cEol +
    '  private' + cEol +
    '    FOwnsObjects: Boolean;' + cEol +
    '  public' + cEol +
    '    constructor Create(AOwnsObjects: Boolean = True);' + cEol +
    '    property OwnsObjects: Boolean read FOwnsObjects write FOwnsObjects;' + cEol +
    '  end;' + cEol +
    cEol +
    '  TDictionary<TKey, TValue> = class' + cEol +
    '  private' + cEol +
    '    FCount: Integer;' + cEol +
    '    function GetItem(const Key: TKey): TValue;' + cEol +
    '    procedure SetItem(const Key: TKey; const Value: TValue);' + cEol +
    '  public' + cEol +
    '    constructor Create;' + cEol +
    '    procedure Add(const Key: TKey; const Value: TValue);' + cEol +
    '    procedure Clear;' + cEol +
    '    function ContainsKey(const Key: TKey): Boolean;' + cEol +
    '    function TryGetValue(const Key: TKey; out Value: TValue): Boolean;' + cEol +
    '    property Count: Integer read FCount;' + cEol +
    '    property Items[const Key: TKey]: TValue read GetItem write SetItem; default;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  // Nachbau: Steuerelement und Formular ohne eigene virtuelle Methoden, damit die Liste zum Überschreiben nur die
  // von TComponent und TObject enthält.
  cUnitControls =
    'unit Vcl.Controls;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes;' + cEol +
    cEol +
    'type' + cEol +
    '  TControl = class(TComponent)' + cEol +
    '  private' + cEol +
    '    FVisible: Boolean;' + cEol +
    '  public' + cEol +
    '    procedure Hide;' + cEol +
    '    procedure Show;' + cEol +
    '    property Visible: Boolean read FVisible write FVisible;' + cEol +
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
    '  public' + cEol +
    '    procedure Close;' + cEol +
    '    property Caption: string read FCaption write FCaption;' + cEol +
    '  end;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    'end.';

  cUnitStdCtrls =
    'unit Vcl.StdCtrls;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, Vcl.Controls;' + cEol +
    cEol +
    'type' + cEol +
    '  TButton = class(TControl)' + cEol +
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

  cCustomerDfmText =
    'object frmCustomer: TfrmCustomer' + cEol +
    '  Caption = ''Customer''' + cEol +
    '  OnCreate = FormCreate' + cEol +
    '  object btnSave: TButton' + cEol +
    '    Caption = ''Save''' + cEol +
    '    OnClick = btnSaveClick' + cEol +
    '  end' + cEol +
    'end' + cEol;

  // Die Unit mit den sechs Stellen. In TCustomer passen zu string die Felder FName und FCity und der Getter
  // GetDisplayName, der Setter SetName; FAge, FActive, GetAge und SetAge haben andere Typen. In TfrmCustomer sind
  // DoSomething und GetTotal nicht implementiert, die übrigen Methoden schon; Create ist schon überschrieben.
  cCustomerText =
    'unit uCustomer;' + cEol +
    cEol +
    'interface' + cEol +
    cEol +
    'uses' + cEol +
    '  System.Classes, System.SysUtils, System.Generics.Collections, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls;' + cEol +
    cEol +
    'type' + cEol +
    '  EOrderError = class(Exception)' + cEol +
    '  end;' + cEol +
    cEol +
    '  TCustomer = class' + cEol +
    '  private' + cEol +
    '    FName: string;' + cEol +
    '    FCity: string;' + cEol +
    '    FAge: Integer;' + cEol +
    '    FActive: Boolean;' + cEol +
    '    function GetDisplayName: string;' + cEol +
    '    function GetAge: Integer;' + cEol +
    '    procedure SetName(const AValue: string);' + cEol +
    '    procedure SetAge(AValue: Integer);' + cEol +
    '  public' + cEol +
    '    procedure Clear;' + cEol +
    '    property DisplayName: string read GetDisplayName;' + cEol +
    '    property Age: Integer read GetAge write SetAge;' + cEol +
    cMarkCustomer + cEol +
    '  end;' + cEol +
    cEol +
    '  TfrmCustomer = class(TForm)' + cEol +
    '    btnSave: TButton;' + cEol +
    '    procedure FormCreate(Sender: TObject);' + cEol +
    '    procedure btnSaveClick(Sender: TObject);' + cEol +
    '  private' + cEol +
    '    FCustomer: TCustomer;' + cEol +
    '    FOrders: TList<Integer>;' + cEol +
    '    procedure DoSomething(const AName: string);' + cEol +
    '    function GetTotal: Integer;' + cEol +
    '    function IsValid: Boolean;' + cEol +
    '    procedure Refresh;' + cEol +
    '  public' + cEol +
    '    constructor Create(AOwner: TComponent); override;' + cEol +
    cMarkForm + cEol +
    '  end;' + cEol +
    cEol +
    'var' + cEol +
    '  frmCustomer: TfrmCustomer;' + cEol +
    cEol +
    'implementation' + cEol +
    cEol +
    '{$R *.dfm}' + cEol +
    cEol +
    '{ TCustomer }' + cEol +
    cEol +
    'function TCustomer.GetDisplayName: string;' + cEol +
    'begin' + cEol +
    '  Result := FName + '', '' + FCity;' + cEol +
    'end;' + cEol +
    cEol +
    'function TCustomer.GetAge: Integer;' + cEol +
    'begin' + cEol +
    '  Result := FAge;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TCustomer.SetName(const AValue: string);' + cEol +
    'begin' + cEol +
    '  FName := AValue;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TCustomer.SetAge(AValue: Integer);' + cEol +
    'begin' + cEol +
    '  FAge := AValue;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TCustomer.Clear;' + cEol +
    'begin' + cEol +
    '  FName := '''';' + cEol +
    'end;' + cEol +
    cEol +
    '{ TfrmCustomer }' + cEol +
    cEol +
    'constructor TfrmCustomer.Create(AOwner: TComponent);' + cEol +
    'begin' + cEol +
    cMarkCreate + cEol +
    '  FCustomer := TCustomer.Create;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmCustomer.FormCreate(Sender: TObject);' + cEol +
    'begin' + cEol +
    '  Refresh;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmCustomer.btnSaveClick(Sender: TObject);' + cEol +
    'var' + cEol +
    '  s: string;' + cEol +
    '  n: Integer;' + cEol +
    '  x: Integer;' + cEol +
    '  L: TList<Integer>;' + cEol +
    '  D: TDictionary<string, Integer>;' + cEol +
    cMarkVar + cEol +
    'begin' + cEol +
    cMarkBody + cEol +
    'end;' + cEol +
    cEol +
    'function TfrmCustomer.IsValid: Boolean;' + cEol +
    'begin' + cEol +
    '  Result := FCustomer <> nil;' + cEol +
    'end;' + cEol +
    cEol +
    'procedure TfrmCustomer.Refresh;' + cEol +
    'begin' + cEol +
    '  FOrders.Clear;' + cEol +
    'end;' + cEol +
    cEol +
    cMarkImpl + cEol +
    cEol +
    'end.';

{ TSituation3Server }

constructor TSituation3Server.Create;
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
  AddUnit(cGenericsFile, cUnitGenerics, True);
  AddUnit(cControlsFile, cUnitControls, True);
  AddUnit(cFormsFile, cUnitForms, True);
  AddUnit(cStdCtrlsFile, cUnitStdCtrls, True);
  AddUnit(cCustomerFile, FileText, False);
  FFiles.AddOrSetValue(LowerCase(cCustomerDfm), cCustomerDfmText);
end;

destructor TSituation3Server.Destroy;
begin
  FDispatcher.Free;
  FSignature.Free;
  FCompletion.Free;
  FFiles.Free;
  FStore := nil;
  FIndex := nil;
  inherited;
end;

function TSituation3Server.GetSnippets: Boolean;
begin
  Result := FCompletion.Hooks.SnippetSupport;
end;

procedure TSituation3Server.SetSnippets(AValue: Boolean);
begin
  FCompletion.Hooks.SnippetSupport := AValue;
end;

procedure TSituation3Server.AddUnit(const AFileName, AText: string; ALibrary: Boolean);
var
  mUnit: TUnitIndex;
begin
  mUnit := TIndexExtractor.ExtractText(AText, AFileName, nil);
  mUnit.Library_ := ALibrary;
  FIndex.AddUnit(mUnit);
  FFiles.AddOrSetValue(LowerCase(AFileName), AText);
end;

class function TSituation3Server.Marked(const ATyped: string): string;
begin
  Result := ATyped;
  if Pos(cCursor, Result) = 0 then
  begin
    Result := Result + cCursor;
  end;
end;

class function TSituation3Server.Compose(const ACustomer, AForm, ACreate, AVar, ABody, AImpl: string): string;
begin
  Result := cCustomerText;
  Result := StringReplace(Result, cMarkCustomer, ACustomer, []);
  Result := StringReplace(Result, cMarkForm, AForm, []);
  Result := StringReplace(Result, cMarkCreate, ACreate, []);
  Result := StringReplace(Result, cMarkVar, AVar, []);
  Result := StringReplace(Result, cMarkBody, ABody, []);
  Result := StringReplace(Result, cMarkImpl, AImpl, []);
end;

class function TSituation3Server.FileText: string;
begin
  Result := Compose(cS12Line, '', '', '', '', '');
end;

class function TSituation3Server.InCustomer(const ATyped: string): string;
begin
  Result := Compose(Marked(ATyped), '', '', '', '', '');
end;

class function TSituation3Server.InForm(const ATyped: string): string;
begin
  Result := Compose(cS12Line, Marked(ATyped), '', '', '', '');
end;

class function TSituation3Server.InCreate(const ATyped: string): string;
begin
  Result := Compose(cS12Line, '', Marked(ATyped), '', '', '');
end;

class function TSituation3Server.InVar(const ATyped: string): string;
begin
  Result := Compose(cS12Line, '', '', Marked(ATyped), '', '');
end;

class function TSituation3Server.InBody(const ATyped: string): string;
begin
  Result := Compose(cS12Line, '', '', '', Marked(ATyped), '');
end;

class function TSituation3Server.InImpl(const ATyped: string): string;
begin
  Result := Compose(cS12Line, '', '', '', '', Marked(ATyped));
end;

function TSituation3Server.OpenAt(const AMarked: string): TJSONObject;
var
  mText, mUri: string;
  mLine, mCharacter: Integer;
begin
  TSituationServer.Split(AMarked, mText, mLine, mCharacter);
  mUri := TDocumentUris.FromPath(cCustomerFile);
  FStore.Close(mUri);
  FStore.Open(mUri, 'delphi', 1, mText);
  Result := TJSONObject.Create;
  Result.AddPair('textDocument', TJSONObject.Create.AddPair('uri', mUri));
  Result.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(mLine))
    .AddPair('character', TJSONNumber.Create(mCharacter)));
end;

function TSituation3Server.Request(const AMethod: string; AParams: TJSONObject): TJSONValue;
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

function TSituation3Server.Complete(const AMarked, ATrigger: string): TJSONObject;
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

function TSituation3Server.Signature(const AMarked: string): TJSONObject;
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
