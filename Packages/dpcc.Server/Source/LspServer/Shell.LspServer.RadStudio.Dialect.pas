unit Shell.LspServer.RadStudio.Dialect;

// Host-Rolle Shell, nur in dpcc.LspServer.exe: Übersetzer zwischen dem Server und dem LSP-Dialekt der RAD-Studio-IDE
// als Transport um den eigentlichen Transport (stdin/stdout). Er liest initialize mit und bestimmt das Client-Profil
// (TClientCaps, E1.1); hat der Client das Profil RadStudio (clientInfo.name "RAD Studio"), gilt bis zum Ende der
// Verbindung der Dialekt, für alle anderen Clients bleibt alles Standard-LSP (nur documentSymbolProvider kommt in
// den Capabilities dazu). Der Dialekt ist eingefroren: Sein Verhalten hängt nur am Profil, nicht mehr am Namen.
// Dialekt (Capabilities gemessen am 26.11.2026 an DelphiLSP in Delphi 12 und 13; die Form der Antworten gemessen am
// 27.11.2026 über Stellvertreter in der IDE, Delphi 12 und 13 antworten gleich):
// - initialize: Capabilities wie DelphiLSP (textDocumentSync 1 = ganzer Text, completion mit resolve und den
//   Auslösezeichen . ( < [, signatureHelp mit ( , <), aber nur, was der Server kann: definition, declaration,
//   typeDefinition, implementation (dasselbe Ziel wie definition), documentSymbol, hover. Keine Diagnosen.
// - textDocument/completion: {"isIncomplete", "kibitzkind", "items": [{label, kind, detail, DCC_Flags, sortText}]}.
//   kibitzkind 2 nach "X.", 15 in der uses-Klausel, sonst 7; bestimmt aus dem Text von didOpen/didChange an der
//   Position der Anfrage. sortText ist die laufende Nummer hexadezimal in Großbuchstaben, so breit wie die Nummer des
//   letzten Eintrags (48 Einträge "00".."2F"); Schlüsselwörter stehen hinten mit "k000". Überladungen stehen einzeln,
//   Deklarationen aus nicht geltenden Zweigen fehlen. kind, detail und DCC_Flags je Art wie DelphiLSP (KindOf,
//   DetailWith, DccFlagsOf): detail hinter dem Namen ": Integer;", "(A: Integer; B: Integer): Integer;" (Gruppen
//   aufgelöst), " = 42;", " = TColorKind(1);", ": class(TObject);", lokale Variablen ": TProbe;". DCC_Flags-Bits:
//   0x1 Wert, 0x2 Typ, 0x4 Routine, 0x10 Mitglied, 0x20 Verfahren bzw. Prozedurtyp, 0x40 strukturierter Typ, 0x80
//   Klassen-Typ, 0x100 private, 0x200 virtual, 0x400 protected, 0x4000 Property mit write, 0x8000 Property nur
//   lesbar, 0x10000 Ereignis, 0x20000 Konstruktor, 0x40000 Destruktor, 0x200000 Array-Property, 0x800000
//   Klassenmethode bzw. globale Routine, 0x4000000 overload, 0x8000000 Interface, 0x10000000 deprecated; veraltete
//   Einträge bekommen dazu deprecated: true (nur das zeigt die IDE: graue Zeile). Einträge, die zusätzliche
//   Änderungen brauchen (Vorlagen, Befehle), fehlen. Ersetzt das textEdit eines Eintrags nur das Wort am Cursor durch
//   eine Zeile Text (Dateiname in {$I …}, inherited mit Argumenten, Namensvorschlag, Feldname in FieldByName), kommt
//   der Text als insertText (IsWordEdit, WordEditItem; nicht die qualifizierte Variante gleichnamiger Symbole wie
//   "System.Classes.TList"); Namen von Direktiven nach "{$" (kind 14 des Servers) sind
//   keine Schlüsselwörter: mit Beschreibung als detail und auch ohne enableKeyWordCompletion (S9). Einträge aus nicht eingebundenen Units (uses ergänzen, S1)
//   bleiben, wenn TUsesClauses.AddUnitInGap eine Einfügestelle im Leerraum findet, die auch eine Spalte weiter
//   rechts gültig bleibt (Edit neu gesetzt, detail mit „+ Unit“); sonst fehlen sie, ebenso mit completion.autoUses
//   = false (AutoUsesFor; „Unit automatisch in uses eintragen“ der Optionsseite). Gemessen am 30.11.2026 in
//   Delphi 12 und 13: Die
//   IDE setzt insertText bzw. label ein, übergeht textEdit, Snippets (Rohtext), command, commitCharacters, filterText
//   und preselect; additionalTextEdits führt sie aus, aber eine Spalte zu weit rechts und ohne den Bereich zu
//   ersetzen, als eigenen Rückgängig-Schritt.
//   In der uses-Klausel bleiben Units, deren textEdit nur ihren Namen einsetzt (der Server ersetzt damit den ganzen
//   getippten Namen; vorher fiel so die ganze Liste weg): kind 17, detail ";", DCC_Flags 0x4026. Dieselbe Form haben
//   die Units in der Bezeichnerliste (eigene und eingebundene, vom Server als kind 9 ohne Quelle), mit laufender
//   Nummer wie DelphiLSP. Hinter einem Namensraum mit Punkt (uses System.|) heißen die Units nur wie der Rest hinter
//   dem Getippten (SysUtils), weil die IDE nur das Wort hinter dem Punkt ersetzt (S3). Units nur als .dcu kommen vom
//   Kern wie die übrigen.
//   Schlüsselwörter (kind 14 des Servers) stehen hinten, alphabetisch, als kind 14, detail "", DCC_Flags 0, sortText
//   "k000", "k001" … hexadezimal. Es sind die des Servers passend zur Stelle (Anweisung, Deklaration, Klassenrumpf,
//   Typ), mit CompletionKeywordsWithoutPrefix auch ohne Eingabe; nur wenn die IDE in workspace/didChangeConfiguration
//   enableKeyWordCompletion = true schickt, sonst keine. DelphiLSP schickte an der gemessenen Stelle (Anweisung, ohne
//   Eingabe) stets dieselben 120 Wörter, auch unit, program oder private.
// - completionItem/resolve: kind und insertTextFormat kommen als Zeichenketten; data fehlt. Der Übersetzer setzt den
//   Eintrag des Servers wieder ein (über sortText und label der Liste) und antwortet mit dem Eintrag, wie er in der
//   Liste stand, samt DCC_Flags und ohne documentation.
// - textDocument/signatureHelp: label wie die Kopfzeile des Hovers ohne ";" und Direktiven, mit Klasse bzw. Unit vor
//   dem Namen ("function TProbe.Add(…)", "function System.SysUtils.IntToStr(…)" aus data.container und data.unit des
//   Servers), Parameter einzeln mit Typ ("A: Integer"). documentation der Signatur {"kind": "html"} im Gerüst des
//   Hovers mit leerem Titel und leerer Kopfzeile, der Wert DOPPELT maskiert (wörtlich \r\n und \"); Parameter
//   {"kind": "xml", "value": Doku oder ""}, bei einem Standardwert dahinter "optional, Standard …" wie im Plugin.
//   Ohne documentation in Signatur und Parametern zeigt die IDE die Hilfe nicht.
// - textDocument/hover: {"contents": HTML als ein String}, ohne range. Gerüst mit Kopfzeile ("function
//   TProbe.Twice(const A: Integer): Integer", "type TProbe = class(TObject)", "var P: TProbe" …), Verweis
//   helpinsight:/filelink:<Pfad>?<Zeile>,1 und den Blöcken Summary, Parameters, Returns, Remarks; gebaut aus dem
//   dpcc-Teil der Antwort des Servers (HoverHtml, HoverCaption).
// - textDocument/definition, declaration, typeDefinition, implementation: ein Location-Objekt (kein Array), die URI
//   in der Schreibweise, in der die IDE die Datei geöffnet hat. definition und implementation führen wie DelphiLSP
//   zum Rumpf einer Bibliotheks-Routine (Anfang seiner Zeile); das regelt der Kern (TLspDefinition,
//   LibraryBodyTarget) für Plugin und Server gleich, der Übersetzer reicht das Ziel unverändert durch.
// - Benachrichtigungen und Anfragen des Servers an den Client (window/logMessage, $/progress, dpcc/…) gehen nicht an
//   die IDE; sie kennt sie nicht.
// Threadsicher: WriteMessage kommt aus Worker-Threads, ReadMessage nur aus dem Lese-Thread der Verbindung.

interface

uses
  System.SysUtils,
  System.SyncObjs,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.ClientProfile,
  Shell.LspServer.RadStudio.Dialect.Syntax,
  Shell.LspServer.RadStudio.Dialect.Completion;

type
  /// <summary>Symbole der Unit, die in AFileName steht (wie TUnitIndex.Symbols); False, wenn der Index die Datei
  /// nicht kennt. Das Feld wird nur gelesen.</summary>
  TRadUnitSymbols = Shell.LspServer.RadStudio.Dialect.Completion.TRadUnitSymbols;
  /// <summary>Deklaration des Typs ATypeName auf Unit-Ebene (irgendeine Unit des Index); False ohne Treffer.
  /// </summary>
  TRadTypeLookup = Shell.LspServer.RadStudio.Dialect.Completion.TRadTypeLookup;
  /// <summary>Nach initialize: Name des Clients und processId (0 ohne).</summary>
  TRadInitializeEvent = reference to procedure(const AClientName: string; AProcessId: Cardinal);
  /// <summary>Einstellung für das Dokument AUri (etwa completion.autoUses).</summary>
  TRadUriFlag = reference to function(const AUri: string): Boolean;

  /// <summary>Routinenkopf, zerlegt aus "function Twice(const A, B: Integer): Integer; overload;".</summary>
  TRadRoutineHead = Shell.LspServer.RadStudio.Dialect.Syntax.TRadRoutineHead;

  /// <summary>Offene Anfrage der IDE.</summary>
  TRadPendingRequest = record
    Method: string;
    /// <summary>textDocument/completion: kibitzkind aus dem Text an der Position der Anfrage.</summary>
    Kibitz: Integer;
    /// <summary>completionItem/resolve: Schlüssel des Eintrags der letzten Liste; '' ohne.</summary>
    ResolveKey: string;
    /// <summary>completionItem/resolve: der Eintrag, wie die IDE ihn schickte (JSON), für den Rückfall, wenn er nicht
    /// mehr aus der letzten Liste stammt; '' ohne.</summary>
    ResolveEcho: string;
    /// <summary>textDocument/completion, definition und implementation: URI des Dokuments der Anfrage; '' ohne.
    /// </summary>
    Uri: string;
    /// <summary>textDocument/completion: Position der Anfrage (ab 0); -1 ohne.</summary>
    Line: Integer;
    Character: Integer;
  end;

  TRadStudioDialect = class(TInterfacedObject, IJsonRpcTransport)
  public const
    cClientName = TClientCaps.cRadStudioName;
    /// <summary>kibitzkind: Mitglieder nach "X.", Bezeichner ohne Punkt, Units in der uses-Klausel.</summary>
    cKibitzMember = 2;
    cKibitzScope = 7;
    cKibitzUses = 15;
  private
    FInner: IJsonRpcTransport;
    FLock: TCriticalSection;
    FActive: Boolean;
    FProfile: TClientProfile;
    FDecided: Boolean;
    /// <summary>Offene Anfragen des Clients (id als JSON-Text).</summary>
    FPending: TDictionary<string, TRadPendingRequest>;
    /// <summary>Einträge der letzten Vervollständigung je sortText + #1 + label der IDE: der Eintrag des Servers
    /// (für resolve) und der Eintrag, wie ihn die IDE bekam.</summary>
    FLastItems: TObjectDictionary<string, TJSONObject>;
    FLastRadItems: TObjectDictionary<string, TJSONObject>;
    /// <summary>Dokumente der IDE je TDocumentUris.Key: URI in der Schreibweise von didOpen und der ganze Text nach
    /// didOpen bzw. didChange.</summary>
    FUris: TDictionary<string, string>;
    FTexts: TDictionary<string, string>;
    FUnitSymbols: TRadUnitSymbols;
    FTypeLookup: TRadTypeLookup;
    FOnInitialize: TRadInitializeEvent;
    FAutoUsesFor: TRadUriFlag;
    FDropped: Integer;
    /// <summary>enableKeyWordCompletion aus workspace/didChangeConfiguration.</summary>
    FKeywords: Boolean;
    function GetActive: Boolean;
    function GetProfile: TClientProfile;
    function GetKeywords: Boolean;
    procedure NoteInitialize(AMessage: TJSONObject);
    procedure NoteDocument(const AMethod: string; AMessage: TJSONObject);
    procedure NoteConfiguration(AMessage: TJSONObject);
    function KibitzOf(AMessage: TJSONObject): Integer;
    /// <summary>Setzt den Eintrag des Servers als params ein; liefert seinen Schlüssel ('' ohne).</summary>
    function FixResolveParams(AMessage: TJSONObject): string;
    function TakePending(const AId: TJSONValue; out APending: TRadPendingRequest): Boolean;
    function Transform(const APending: TRadPendingRequest; AResult: TJSONValue): TJSONValue;
    /// <summary>Liste für die IDE; AUri: Dokument der Anfrage (für die uses-Einträge, S1).</summary>
    function CompletionAnswer(AResult: TJSONValue; AKibitz: Integer; const AUri: string = ''; ALine: Integer = -1;
      ACharacter: Integer = -1): TJSONValue;
    function ResolveAnswer(AResult: TJSONValue; const AKey, AEcho: string): TJSONValue;
    function LocationAnswer(AResult: TJSONValue): TJSONValue;
    /// <summary>Zeigt ALocation (Location der IDE) auf die Deklaration einer Bibliotheks-Routine, deren Rumpf der
    /// Index nur als Zeile kennt, dann auf den Anfang dieser Zeile; sonst und im Dokument ARequestUri unverändert.
    /// </summary>
    /// <summary>AUri in der Schreibweise, in der die IDE die Datei geöffnet hat; sonst unverändert.</summary>
    function IdeUri(const AUri: string): string;
    procedure RememberItems(AServerItems, ARadItems: TList<TJSONObject>);
  public
    constructor Create(const AInner: IJsonRpcTransport);
    destructor Destroy; override;
    function ReadMessage: TJSONObject;
    procedure WriteMessage(const AMessage: TJSONObject);
    /// <summary>Capabilities für die IDE aus denen des Servers (nur, was er kann); der Aufrufer übernimmt sie.
    /// </summary>
    class function RadCapabilities(const AServer: TJSONObject): TJSONObject; static;
    /// <summary>Hover im Format der IDE (HTML aus dem dpcc-Teil) aus der Antwort des Servers; der Aufrufer übernimmt
    /// es.</summary>
    class function HoverAnswer(AResult: TJSONValue): TJSONValue; static;
    /// <summary>Parameterhilfe im Format der IDE; der Aufrufer übernimmt sie.</summary>
    class function SignatureAnswer(AResult: TJSONValue): TJSONValue; static;
    /// <summary>Gerüst des Hovers wie DelphiLSP (CRLF, Tabs vor dem Verweis); ohne AFileName bzw. mit ALine &lt; 0
    /// ohne Verweis. ALine 0-basiert, ABody fertiges HTML.</summary>
    class function HoverHtml(const ACaption, AFileName: string; ALine: Integer; const ABody: string): string; static;
    /// <summary>Kopfzeile des Hovers aus den Teilen des dpcc-Objekts (declaration, kind, container, unit, file,
    /// value).</summary>
    class function HoverCaption(const ADeclaration, AKind, AContainer, AUnitName, AFileName,
      AValue: string): string; static;
    /// <summary>Zerlegt einen Routinenkopf; False, wenn AText keiner ist.</summary>
    class function ParseRoutine(const AText: string; out AHead: TRadRoutineHead): Boolean; static;
    /// <summary>Parameterliste (Text zwischen den Klammern) einzeln mit Typ: "A, B: Integer" →
    /// ["A: Integer", "B: Integer"], Modifizierer je Name.</summary>
    class function ResolveParameters(const AText: string): TArray<string>; static;
    /// <summary>"function Q.Name(A: Integer; B: Integer): Integer" mit AQualifier ("TProbe." oder '').</summary>
    class function RoutineCaption(const AHead: TRadRoutineHead; const AQualifier: string): string; static;
    class function HtmlEscape(const AText: string): string; static;
    /// <summary>AText als Inhalt eines JSON-Strings maskiert (\\, \", \r, \n, \t): für die doppelt maskierte
    /// documentation der Parameterhilfe.</summary>
    class function JsonEscaped(const AText: string): string; static;
    /// <summary>kibitzkind an ALine/ACharacter (0-basiert) in AText: 15 in der uses-Klausel, 2 nach "X.", sonst 7.
    /// </summary>
    class function KibitzKindAt(const AText: string; ALine, ACharacter: Integer): Integer; static;
    /// <summary>kind der IDE zu ASymbol.</summary>
    class function KindOf(const ASymbol: TIndexSymbol): Integer; static;
    /// <summary>detail wie DelphiLSP aus der Deklaration ASymbol (ohne die übrigen Symbole der Unit).</summary>
    class function DetailOf(const ASymbol: TIndexSymbol): string; static;
    /// <summary>detail wie DelphiLSP; ASymbols sind die Symbole der Unit (Ordnung und Grenzen von Aufzählungen),
    /// nil ohne.</summary>
    class function DetailWith(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>): string; static;
    /// <summary>DCC_Flags zu ASymbol ohne die Bits des Typs (Klasse, Record, Prozedurtyp); False, wenn für die Art
    /// kein Wert gemessen ist.</summary>
    class function DccFlagsOf(const ASymbol: TIndexSymbol; out AFlags: Int64): Boolean; static;
    /// <summary>Markdown grob als Klartext (Backticks, Sternchen, Rauten am Zeilenanfang, Trennlinien).</summary>
    class function PlainOf(const AMarkdown: string): string; static;
    /// <summary>Der Client ist RAD Studio (Profil RadStudio, nach initialize).</summary>
    property Active: Boolean read GetActive;
    /// <summary>Profil des Clients aus initialize (E1.1); vorher Generic.</summary>
    property Profile: TClientProfile read GetProfile;
    /// <summary>Die IDE will Schlüsselwörter in der Bezeichnerliste (enableKeyWordCompletion).</summary>
    property Keywords: Boolean read GetKeywords;
    /// <summary>Verworfene Nachrichten des Servers an die IDE.</summary>
    property Dropped: Integer read FDropped;
    property UnitSymbols: TRadUnitSymbols read FUnitSymbols write FUnitSymbols;
    property TypeLookup: TRadTypeLookup read FTypeLookup write FTypeLookup;
    property OnInitialize: TRadInitializeEvent read FOnInitialize write FOnInitialize;
    /// <summary>completion.autoUses für ein Dokument (S1): False, dann fehlen Einträge aus nicht eingebundenen Units
    /// (ohne den uses-Eintrag wären sie nutzlos). Nicht gesetzt: an. Vor dem ersten Lesen setzen.</summary>
    property AutoUsesFor: TRadUriFlag read FAutoUsesFor write FAutoUsesFor;
  end;

implementation

uses
  Winapi.Windows,
  System.StrUtils,
  dpcc.Common.Documents.Uris,
  Shell.LspServer.RadStudio.Dialect.Symbols,
  Shell.LspServer.RadStudio.Dialect.Hover;

const
  cInitializeMethod = 'initialize';
  cCompletionMethod = 'textDocument/completion';
  cResolveMethod = 'completionItem/resolve';
  cSignatureMethod = 'textDocument/signatureHelp';
  cHoverMethod = 'textDocument/hover';
  cDefinitionMethod = 'textDocument/definition';
  cDeclarationMethod = 'textDocument/declaration';
  cTypeDefinitionMethod = 'textDocument/typeDefinition';
  cImplementationMethod = 'textDocument/implementation';
  cDidOpenMethod = 'textDocument/didOpen';
  cDidChangeMethod = 'textDocument/didChange';
  cDidCloseMethod = 'textDocument/didClose';
  cDidChangeConfigurationMethod = 'workspace/didChangeConfiguration';
  /// <summary>Wörter, nach denen keine uses-Klausel mehr offen ist (unvollständiger Text).</summary>
  cSectionWords: array[0..10] of string = ('interface', 'implementation', 'begin', 'type', 'var', 'const',
    'procedure', 'function', 'initialization', 'finalization', 'end');

function IdKey(const AId: TJSONValue): string;
begin
  Result := '';
  if AId <> nil then
  begin
    Result := AId.ToJSON;
  end;
end;

/// <summary>Zeichenkette wie "2" als Zahl ersetzen (completionItem/resolve der IDE).</summary>
procedure NumberFromString(AObject: TJSONObject; const AName: string);
var
  mValue: TJSONValue;
  mNumber: Integer;
begin
  mValue := AObject.GetValue(AName);
  if (mValue is TJSONString) and not (mValue is TJSONNumber) and TryStrToInt(Trim(mValue.Value), mNumber) then
  begin
    AObject.RemovePair(AName).Free;
    AObject.AddPair(AName, TJSONNumber.Create(mNumber));
  end;
end;

{ TRadStudioDialect }

constructor TRadStudioDialect.Create(const AInner: IJsonRpcTransport);
begin
  inherited Create;
  FInner := AInner;
  FLock := TCriticalSection.Create;
  FPending := TDictionary<string, TRadPendingRequest>.Create;
  FLastItems := TObjectDictionary<string, TJSONObject>.Create([doOwnsValues]);
  FLastRadItems := TObjectDictionary<string, TJSONObject>.Create([doOwnsValues]);
  FUris := TDictionary<string, string>.Create;
  FTexts := TDictionary<string, string>.Create;
end;

destructor TRadStudioDialect.Destroy;
begin
  FTexts.Free;
  FUris.Free;
  FLastRadItems.Free;
  FLastItems.Free;
  FPending.Free;
  FLock.Free;
  FInner := nil;
  inherited;
end;

function TRadStudioDialect.GetActive: Boolean;
begin
  FLock.Enter;
  try
    Result := FActive;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.GetProfile: TClientProfile;
begin
  FLock.Enter;
  try
    Result := FProfile;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.GetKeywords: Boolean;
begin
  FLock.Enter;
  try
    Result := FKeywords;
  finally
    FLock.Leave;
  end;
end;

procedure TRadStudioDialect.NoteInitialize(AMessage: TJSONObject);
var
  mParams: TJSONObject;
  mName: string;
  mProcessId: Int64;
  mValue: TJSONValue;
  mProfile: TClientProfile;
begin
  mName := '';
  mProcessId := 0;
  mParams := nil;
  mProfile := TClientProfile.Generic;
  if AMessage.GetValue('params') is TJSONObject then
  begin
    mParams := TJSONObject(AMessage.GetValue('params'));
    mName := mParams.GetValue<string>('clientInfo.name', '');
    // Dieselbe Bestimmung wie im Lebenszyklus des Servers (TLspLifecycle.ClientCaps).
    mProfile := TClientCaps.FromInitialize(mParams).Profile;
    mValue := mParams.GetValue('processId');
    if mValue is TJSONNumber then
    begin
      mProcessId := TJSONNumber(mValue).AsInt64;
    end;
  end;
  FLock.Enter;
  try
    if not FDecided then
    begin
      FDecided := True;
      FProfile := mProfile;
      FActive := FProfile = TClientProfile.RadStudio;
    end;
  finally
    FLock.Leave;
  end;
  // Die IDE schickt kein locale (gemessen); ohne käme „optional, default …“ englisch in eine deutsche IDE. Wie
  // das Plugin ohne eigene Wahl: nach der Sprache der Windows-Oberfläche. language in settings.json geht vor.
  if Active and (mParams <> nil) and (mParams.GetValue('locale') = nil) then
  begin
    if (GetUserDefaultUILanguage and $3FF) = LANG_GERMAN then
    begin
      mParams.AddPair('locale', 'de');
    end
    else
    begin
      mParams.AddPair('locale', 'en');
    end;
  end;
  if Assigned(FOnInitialize) then
  begin
    if (mProcessId < 0) or (mProcessId > High(Cardinal)) then
    begin
      mProcessId := 0;
    end;
    FOnInitialize(mName, Cardinal(mProcessId));
  end;
end;

procedure TRadStudioDialect.NoteDocument(const AMethod: string; AMessage: TJSONObject);
var
  mParams: TJSONObject;
  mUri, mKey, mText: string;
  mChanges: TJSONArray;
  mChange: TJSONValue;
  mHasText: Boolean;
begin
  if not (AMessage.GetValue('params') is TJSONObject) then
  begin
    Exit;
  end;
  mParams := TJSONObject(AMessage.GetValue('params'));
  mUri := mParams.GetValue<string>('textDocument.uri', '');
  if mUri = '' then
  begin
    Exit;
  end;
  mKey := TDocumentUris.Key(mUri);
  mText := '';
  mHasText := False;
  if AMethod = cDidOpenMethod then
  begin
    mHasText := mParams.TryGetValue<string>('textDocument.text', mText);
  end
  else if (AMethod = cDidChangeMethod) and mParams.TryGetValue<TJSONArray>('contentChanges', mChanges) and
    (mChanges.Count > 0) then
  begin
    // Nur der ganze Text (textDocumentSync 1); nach einer Teiländerung gilt der alte Stand nicht mehr.
    mChange := mChanges.Items[mChanges.Count - 1];
    mHasText := (mChange is TJSONObject) and (TJSONObject(mChange).GetValue('range') = nil) and
      TJSONObject(mChange).TryGetValue<string>('text', mText);
  end;
  FLock.Enter;
  try
    if AMethod = cDidOpenMethod then
    begin
      FUris.AddOrSetValue(mKey, mUri);
    end;
    if mHasText then
    begin
      FTexts.AddOrSetValue(mKey, mText);
    end
    else
    begin
      FTexts.Remove(mKey);
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TRadStudioDialect.NoteConfiguration(AMessage: TJSONObject);
var
  mValue: TJSONValue;
begin
  // Die IDE schickt die Projektdaten unter "settings"; fehlt der Schalter, bleibt der letzte Stand.
  mValue := AMessage.FindValue('params.settings.enableKeyWordCompletion');
  if not (mValue is TJSONBool) then
  begin
    Exit;
  end;
  FLock.Enter;
  try
    FKeywords := TJSONBool(mValue).AsBoolean;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.KibitzOf(AMessage: TJSONObject): Integer;
var
  mParams: TJSONObject;
  mUri, mText: string;
  mLine, mCharacter: Integer;
  mFound: Boolean;
begin
  Result := cKibitzMember;
  if not (AMessage.GetValue('params') is TJSONObject) then
  begin
    Exit;
  end;
  mParams := TJSONObject(AMessage.GetValue('params'));
  mUri := mParams.GetValue<string>('textDocument.uri', '');
  mLine := mParams.GetValue<Integer>('position.line', -1);
  mCharacter := mParams.GetValue<Integer>('position.character', -1);
  if (mUri = '') or (mLine < 0) or (mCharacter < 0) then
  begin
    Exit;
  end;
  FLock.Enter;
  try
    mFound := FTexts.TryGetValue(TDocumentUris.Key(mUri), mText);
  finally
    FLock.Leave;
  end;
  if mFound then
  begin
    Result := KibitzKindAt(mText, mLine, mCharacter);
  end;
end;

function TRadStudioDialect.FixResolveParams(AMessage: TJSONObject): string;
var
  mParams, mOriginal: TJSONObject;
  mKey: string;
begin
  Result := '';
  if not (AMessage.GetValue('params') is TJSONObject) then
  begin
    Exit;
  end;
  mParams := TJSONObject(AMessage.GetValue('params'));
  NumberFromString(mParams, 'kind');
  NumberFromString(mParams, 'insertTextFormat');
  // Die IDE schickt den Eintrag ohne data zurück: den Eintrag des Servers einsetzen.
  mKey := mParams.GetValue<string>('sortText', '') + #1 + mParams.GetValue<string>('label', '');
  FLock.Enter;
  try
    if FLastItems.TryGetValue(mKey, mOriginal) then
    begin
      AMessage.RemovePair('params').Free;
      AMessage.AddPair('params', TJSONObject(mOriginal.Clone));
      Result := mKey;
    end;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.ReadMessage: TJSONObject;
var
  mMethod: string;
  mId: TJSONValue;
  mPending: TRadPendingRequest;
begin
  Result := FInner.ReadMessage;
  try
    mMethod := Result.GetValue<string>('method', '');
    mId := Result.GetValue('id');
    if mMethod = cInitializeMethod then
    begin
      NoteInitialize(Result);
    end;
    mPending.Method := mMethod;
    mPending.Kibitz := cKibitzMember;
    mPending.ResolveKey := '';
    mPending.ResolveEcho := '';
    mPending.Uri := '';
    mPending.Line := -1;
    mPending.Character := -1;
    if Active then
    begin
      if (mMethod = cDidOpenMethod) or (mMethod = cDidChangeMethod) or (mMethod = cDidCloseMethod) then
      begin
        NoteDocument(mMethod, Result);
      end
      else if mMethod = cDidChangeConfigurationMethod then
      begin
        NoteConfiguration(Result);
      end
      else if mMethod = cCompletionMethod then
      begin
        mPending.Kibitz := KibitzOf(Result);
        mPending.Uri := Result.GetValue<string>('params.textDocument.uri', '');
        mPending.Line := Result.GetValue<Integer>('params.position.line', -1);
        mPending.Character := Result.GetValue<Integer>('params.position.character', -1);
      end
      else if mMethod = cResolveMethod then
      begin
        if Result.GetValue('params') is TJSONObject then
        begin
          mPending.ResolveEcho := Result.GetValue('params').ToJSON;
        end;
        mPending.ResolveKey := FixResolveParams(Result);
      end
      else if mMethod = cImplementationMethod then
      begin
        // Wie DelphiLSP: dasselbe Ziel wie definition; die Antwort geht als implementation zurück.
        mPending.Uri := Result.GetValue<string>('params.textDocument.uri', '');
        Result.RemovePair('method').Free;
        Result.AddPair('method', cDefinitionMethod);
      end
      else if mMethod = cDefinitionMethod then
      begin
        mPending.Uri := Result.GetValue<string>('params.textDocument.uri', '');
      end;
    end;
    if (mMethod <> '') and (mId <> nil) then
    begin
      FLock.Enter;
      try
        FPending.AddOrSetValue(IdKey(mId), mPending);
      finally
        FLock.Leave;
      end;
    end;
  except
    // Eine unerwartete Form darf die Nachricht nicht verlieren: unverändert weiter.
    on Exception do
      ;
  end;
end;

function TRadStudioDialect.TakePending(const AId: TJSONValue; out APending: TRadPendingRequest): Boolean;
var
  mKey: string;
begin
  mKey := IdKey(AId);
  FLock.Enter;
  try
    Result := FPending.TryGetValue(mKey, APending);
    if Result then
    begin
      FPending.Remove(mKey);
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TRadStudioDialect.WriteMessage(const AMessage: TJSONObject);
var
  mPending: TRadPendingRequest;
  mResult, mNew: TJSONValue;
  mCopy: TJSONObject;
begin
  if AMessage.GetValue('method') <> nil then
  begin
    // Benachrichtigung oder Anfrage des Servers: Die IDE kennt sie nicht.
    if Active then
    begin
      TInterlocked.Increment(FDropped);
      Exit;
    end;
    FInner.WriteMessage(AMessage);
    Exit;
  end;
  if not TakePending(AMessage.GetValue('id'), mPending) then
  begin
    mPending.Method := '';
    mPending.Kibitz := cKibitzMember;
    mPending.ResolveKey := '';
    mPending.ResolveEcho := '';
    mPending.Uri := '';
    mPending.Line := -1;
    mPending.Character := -1;
  end;
  mResult := AMessage.GetValue('result');
  if (mResult = nil) or ((mPending.Method <> cInitializeMethod) and not Active) then
  begin
    FInner.WriteMessage(AMessage);
    Exit;
  end;
  mNew := nil;
  try
    mNew := Transform(mPending, mResult);
  except
    // Lieber die Antwort des Servers als keine.
    on Exception do
      FreeAndNil(mNew);
  end;
  if mNew = nil then
  begin
    FInner.WriteMessage(AMessage);
    Exit;
  end;
  mCopy := TJSONObject.Create;
  try
    mCopy.AddPair('jsonrpc', '2.0');
    mCopy.AddPair('id', TJSONValue(AMessage.GetValue('id').Clone));
    mCopy.AddPair('result', mNew);
    FInner.WriteMessage(mCopy);
  finally
    mCopy.Free;
  end;
end;

function TRadStudioDialect.Transform(const APending: TRadPendingRequest; AResult: TJSONValue): TJSONValue;
var
  mCaps: TJSONObject;
  mResult: TJSONObject;
  mMethod: string;
begin
  Result := nil;
  mMethod := APending.Method;
  if mMethod = cInitializeMethod then
  begin
    if not (AResult is TJSONObject) or not (TJSONObject(AResult).GetValue('capabilities') is TJSONObject) then
    begin
      Exit;
    end;
    mResult := TJSONObject(AResult.Clone);
    try
      if Active then
      begin
        mCaps := RadCapabilities(TJSONObject(TJSONObject(AResult).GetValue('capabilities')));
      end
      else
      begin
        mCaps := TJSONObject(TJSONObject(AResult).GetValue('capabilities').Clone);
        if mCaps.GetValue('documentSymbolProvider') = nil then
        begin
          mCaps.AddPair('documentSymbolProvider', TJSONBool.Create(True));
        end;
      end;
      mResult.RemovePair('capabilities').Free;
      mResult.AddPair('capabilities', mCaps);
    except
      mResult.Free;
      raise;
    end;
    Exit(mResult);
  end;
  if mMethod = cCompletionMethod then
  begin
    Result := CompletionAnswer(AResult, APending.Kibitz, APending.Uri, APending.Line, APending.Character);
  end
  else if mMethod = cResolveMethod then
  begin
    Result := ResolveAnswer(AResult, APending.ResolveKey, APending.ResolveEcho);
  end
  else if mMethod = cSignatureMethod then
  begin
    Result := SignatureAnswer(AResult);
  end
  else if mMethod = cHoverMethod then
  begin
    Result := HoverAnswer(AResult);
  end
  else if (mMethod = cDefinitionMethod) or (mMethod = cImplementationMethod) or (mMethod = cDeclarationMethod) or
    (mMethod = cTypeDefinitionMethod) then
  begin
    // Den Rumpf einer Bibliotheks-Routine liefert der Kern schon bei definition und implementation.
    Result := LocationAnswer(AResult);
  end;
end;

class function TRadStudioDialect.RadCapabilities(const AServer: TJSONObject): TJSONObject;
var
  mTriggers: TJSONArray;
  mCompletion, mSignature: TJSONObject;
  mName: string;
begin
  Result := TJSONObject.Create;
  // Ganzer Text bei jeder Änderung, wie die IDE ohnehin schickt.
  Result.AddPair('textDocumentSync', TJSONNumber.Create(1));
  for mName in TArray<string>.Create('definitionProvider', 'declarationProvider', 'typeDefinitionProvider') do
  begin
    if AServer.GetValue(mName) <> nil then
    begin
      Result.AddPair(mName, TJSONBool.Create(True));
    end;
  end;
  // implementation beantwortet der Übersetzer über definition (DelphiLSP liefert dasselbe Ziel).
  if AServer.GetValue('definitionProvider') <> nil then
  begin
    Result.AddPair('implementationProvider', TJSONBool.Create(True));
  end;
  Result.AddPair('documentSymbolProvider', TJSONBool.Create(True));
  if AServer.GetValue('hoverProvider') <> nil then
  begin
    Result.AddPair('hoverProvider', TJSONBool.Create(True));
  end;
  if AServer.GetValue('completionProvider') <> nil then
  begin
    mCompletion := TJSONObject.Create;
    mCompletion.AddPair('resolveProvider', TJSONBool.Create(True));
    mTriggers := TJSONArray.Create;
    mTriggers.Add('.').Add('(').Add('<').Add('[');
    mCompletion.AddPair('triggerCharacters', mTriggers);
    Result.AddPair('completionProvider', mCompletion);
  end;
  if AServer.GetValue('signatureHelpProvider') <> nil then
  begin
    mSignature := TJSONObject.Create;
    mTriggers := TJSONArray.Create;
    mTriggers.Add('(').Add(',').Add('<');
    mSignature.AddPair('triggerCharacters', mTriggers);
    Result.AddPair('signatureHelpProvider', mSignature);
  end;
end;

// Hover und Parameterhilfe: ausgelagert nach Shell.LspServer.RadStudio.Dialect.Hover, Zerlegung von Routinenköpfen
// nach Shell.LspServer.RadStudio.Dialect.Syntax.

class function TRadStudioDialect.PlainOf(const AMarkdown: string): string;
begin
  Result := TRadHover.PlainOf(AMarkdown);
end;

class function TRadStudioDialect.HtmlEscape(const AText: string): string;
begin
  Result := TRadHover.HtmlEscape(AText);
end;

class function TRadStudioDialect.JsonEscaped(const AText: string): string;
begin
  Result := TRadHover.JsonEscaped(AText);
end;

class function TRadStudioDialect.HoverHtml(const ACaption, AFileName: string; ALine: Integer;
  const ABody: string): string;
begin
  Result := TRadHover.HoverHtml(ACaption, AFileName, ALine, ABody);
end;

class function TRadStudioDialect.HoverCaption(const ADeclaration, AKind, AContainer, AUnitName, AFileName,
  AValue: string): string;
begin
  Result := TRadHover.HoverCaption(ADeclaration, AKind, AContainer, AUnitName, AFileName, AValue);
end;

class function TRadStudioDialect.ParseRoutine(const AText: string; out AHead: TRadRoutineHead): Boolean;
begin
  Result := TRadSyntax.ParseRoutine(AText, AHead);
end;

class function TRadStudioDialect.ResolveParameters(const AText: string): TArray<string>;
begin
  Result := TRadSyntax.ResolveParameters(AText);
end;

class function TRadStudioDialect.RoutineCaption(const AHead: TRadRoutineHead; const AQualifier: string): string;
begin
  Result := TRadSyntax.RoutineCaption(AHead, AQualifier);
end;

class function TRadStudioDialect.HoverAnswer(AResult: TJSONValue): TJSONValue;
begin
  Result := TRadHover.HoverAnswer(AResult);
end;

class function TRadStudioDialect.SignatureAnswer(AResult: TJSONValue): TJSONValue;
begin
  Result := TRadHover.SignatureAnswer(AResult);
end;

class function TRadStudioDialect.KibitzKindAt(const AText: string; ALine, ACharacter: Integer): Integer;
var
  mOffset, mIndex, mLine, mStart, mColumn: Integer;
  mInUses: Boolean;
  mWord: string;
begin
  // Stelle der Anfrage als Zahl der Zeichen davor; die Spalte höchstens bis zum Zeilenende.
  mIndex := 1;
  mLine := 0;
  while (mLine < ALine) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mIndex);
  end;
  mColumn := 0;
  while (mColumn < ACharacter) and (mIndex + mColumn <= Length(AText)) and
    not CharInSet(AText[mIndex + mColumn], [#13, #10]) do
  begin
    Inc(mColumn);
  end;
  mOffset := mIndex - 1 + mColumn;
  // uses-Klausel: seit dem letzten "uses" kein ";" (Kommentare und Zeichenketten übergangen).
  mInUses := False;
  mIndex := 1;
  while mIndex <= mOffset do
  begin
    case AText[mIndex] of
      '{':
        begin
          while (mIndex <= mOffset) and (AText[mIndex] <> '}') do
          begin
            Inc(mIndex);
          end;
        end;
      '(':
        begin
          if (mIndex < Length(AText)) and (AText[mIndex + 1] = '*') then
          begin
            Inc(mIndex, 2);
            while (mIndex < mOffset) and not ((AText[mIndex] = '*') and (AText[mIndex + 1] = ')')) do
            begin
              Inc(mIndex);
            end;
            Inc(mIndex);
          end;
        end;
      '/':
        begin
          if (mIndex < Length(AText)) and (AText[mIndex + 1] = '/') then
          begin
            while (mIndex <= mOffset) and (AText[mIndex] <> #10) do
            begin
              Inc(mIndex);
            end;
          end;
        end;
      '''':
        begin
          Inc(mIndex);
          while (mIndex <= mOffset) and (AText[mIndex] <> '''') do
          begin
            Inc(mIndex);
          end;
        end;
      ';':
        mInUses := False;
    else
      if TRadSyntax.IsIdentChar(AText[mIndex]) then
      begin
        mStart := mIndex;
        while (mIndex <= mOffset) and TRadSyntax.IsIdentChar(AText[mIndex]) do
        begin
          Inc(mIndex);
        end;
        mWord := Copy(AText, mStart, mIndex - mStart);
        if SameText(mWord, 'uses') then
        begin
          mInUses := True;
        end
        else if IndexText(mWord, cSectionWords) >= 0 then
        begin
          mInUses := False;
        end;
        Continue;
      end;
    end;
    Inc(mIndex);
  end;
  if mInUses then
  begin
    Exit(cKibitzUses);
  end;
  // Nach "X.": vor dem angefangenen Namen ein Punkt (nicht "..").
  mIndex := mOffset;
  while (mIndex >= 1) and TRadSyntax.IsIdentChar(AText[mIndex]) do
  begin
    Dec(mIndex);
  end;
  while (mIndex >= 1) and CharInSet(AText[mIndex], [' ', #9, #13, #10]) do
  begin
    Dec(mIndex);
  end;
  if (mIndex >= 1) and (AText[mIndex] = '.') and not ((mIndex >= 2) and (AText[mIndex - 1] = '.')) then
  begin
    Exit(cKibitzMember);
  end;
  Result := cKibitzScope;
end;

// kind, detail und DCC_Flags eines Symbols: ausgelagert nach Shell.LspServer.RadStudio.Dialect.Symbols.

class function TRadStudioDialect.KindOf(const ASymbol: TIndexSymbol): Integer;
begin
  Result := TRadSymbolDetails.KindOf(ASymbol);
end;

class function TRadStudioDialect.DetailOf(const ASymbol: TIndexSymbol): string;
begin
  Result := DetailWith(ASymbol, nil);
end;

class function TRadStudioDialect.DetailWith(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>): string;
begin
  Result := TRadSymbolDetails.DetailWith(ASymbol, ASymbols);
end;

class function TRadStudioDialect.DccFlagsOf(const ASymbol: TIndexSymbol; out AFlags: Int64): Boolean;
begin
  Result := TRadSymbolDetails.DccFlagsOf(ASymbol, AFlags);
end;

procedure TRadStudioDialect.RememberItems(AServerItems, ARadItems: TList<TJSONObject>);
var
  mIndex: Integer;
  mKey: string;
begin
  FLock.Enter;
  try
    FLastItems.Clear;
    FLastRadItems.Clear;
    for mIndex := 0 to ARadItems.Count - 1 do
    begin
      mKey := ARadItems[mIndex].GetValue<string>('sortText', '') + #1 + ARadItems[mIndex].GetValue<string>('label', '');
      FLastItems.AddOrSetValue(mKey, TJSONObject(AServerItems[mIndex].Clone));
      FLastRadItems.AddOrSetValue(mKey, TJSONObject(ARadItems[mIndex].Clone));
    end;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.CompletionAnswer(AResult: TJSONValue; AKibitz: Integer; const AUri: string = '';
  ALine: Integer = -1; ACharacter: Integer = -1): TJSONValue;
var
  mItems, mNewItems: TJSONArray;
  mItem: TJSONValue;
  mIncomplete: Boolean;
  mBuilder: TRadCompletionBuilder;
  mRadItems, mKeywords, mAdjusted: TObjectList<TJSONObject>;
  mSources, mKeywordSources: TList<TJSONObject>;
  mIndex, mLast, mWidth, mFirst: Integer;
  mGaps: TRadUsesGaps;
  mServer: TJSONObject;
  mUnit, mText, mNewText: string;
  mAutoUses, mInDirective: Boolean;
begin
  mIncomplete := False;
  if AResult is TJSONArray then
  begin
    mItems := TJSONArray(AResult);
  end
  else if (AResult is TJSONObject) and TJSONObject(AResult).TryGetValue<TJSONArray>('items', mItems) then
  begin
    mIncomplete := TJSONObject(AResult).GetValue<Boolean>('isIncomplete', False);
  end
  else
  begin
    mItems := nil;
  end;
  Result := TJSONObject.Create;
  try
    TJSONObject(Result).AddPair('isIncomplete', TJSONBool.Create(mIncomplete));
    TJSONObject(Result).AddPair('kibitzkind', TJSONNumber.Create(AKibitz));
    mNewItems := TJSONArray.Create;
    TJSONObject(Result).AddPair('items', mNewItems);
    if mItems = nil then
    begin
      Exit;
    end;
    mText := '';
    if AUri <> '' then
    begin
      FLock.Enter;
      try
        FTexts.TryGetValue(TDocumentUris.Key(AUri), mText);
      finally
        FLock.Leave;
      end;
    end;
    // „Unit automatisch in uses eintragen“ aus (completion.autoUses): keine Einträge aus nicht eingebundenen Units.
    mAutoUses := not Assigned(FAutoUsesFor) or FAutoUsesFor(AUri);
    mInDirective := TRadCompletionItems.InDirectiveAt(mText, ALine, ACharacter);
    mBuilder :=TRadCompletionBuilder.Create(FUnitSymbols, FTypeLookup);
    mRadItems := TObjectList<TJSONObject>.Create(True);
    mKeywords := TObjectList<TJSONObject>.Create(True);
    mAdjusted := TObjectList<TJSONObject>.Create(True);
    mSources := TList<TJSONObject>.Create;
    mKeywordSources := TList<TJSONObject>.Create;
    mGaps := TRadUsesGaps.Create(mText);
    try
      for mItem in mItems do
      begin
        if not (mItem is TJSONObject) or TRadCompletionItems.IsUnavailable(TJSONObject(mItem)) then
        begin
          Continue;
        end;
        mServer := TJSONObject(mItem);
        if (AKibitz <> cKibitzUses) and TRadCompletionItems.IsWordEdit(mServer, mText, ALine, ACharacter,
          mNewText) then
        begin
          // Ersetzt nur das Wort am Cursor: als reiner Text (S9).
          mRadItems.Add(TRadCompletionItems.WordEditItem(mServer, mNewText));
          mSources.Add(mServer);
          Continue;
        end;
        if mInDirective and (mServer.GetValue<Integer>('kind', 0) = cServerKindKeyword) and
          not TRadCompletionItems.NeedsEdits(mServer, False) then
        begin
          // Name einer Direktive nach "{$": kein Schlüsselwort der Sprache (S9).
          mRadItems.Add(TRadCompletionItems.DirectiveItem(mServer));
          mSources.Add(mServer);
          Continue;
        end;
        mUnit := '';
        if TRadCompletionItems.NeedsEdits(mServer, AKibitz = cKibitzUses) then
        begin
          // Nur Einträge aus nicht eingebundenen Units, und nur mit einer Einfügestelle, die auch eine Spalte weiter
          // rechts gültig bleibt (S1); alle übrigen mit Änderungen fehlen weiter, ohne completion.autoUses alle.
          if not mAutoUses then
          begin
            Continue;
          end;
          mServer := mGaps.Adjust(mServer, mUnit);
          if mServer = nil then
          begin
            Continue;
          end;
          mAdjusted.Add(mServer);
        end;
        mFirst := mRadItems.Count;
        mBuilder.Add(mServer, mRadItems, mSources, mKeywords, mKeywordSources);
        if mUnit <> '' then
        begin
          for mIndex := mFirst to mRadItems.Count - 1 do
          begin
            TRadCompletionItems.AddUsesEdit(mRadItems[mIndex], mServer, mUnit);
          end;
        end;
      end;
      if AKibitz = cKibitzUses then
      begin
        // Hinter "System." in der uses-Klausel nur der Rest der Namen (S3).
        TRadCompletionItems.KeepRestAfterQualifier(TRadCompletionItems.QualifierAt(mText, ALine, ACharacter),
          mRadItems, mSources);
      end;
      if Keywords then
      begin
        // Die des Servers passend zur Stelle, alphabetisch wie DelphiLSP.
        TRadCompletionItems.SortKeywords(mKeywords, mKeywordSources);
      end
      else
      begin
        // Ohne enableKeyWordCompletion der IDE keine Schlüsselwörter.
        mKeywords.Clear;
        mKeywordSources.Clear;
      end;
      // Laufende Nummer hexadezimal, so breit wie die des letzten Eintrags; Schlüsselwörter dahinter mit "k".
      mLast := mRadItems.Count - 1;
      if mLast < 0 then
      begin
        mLast := 0;
      end;
      mWidth := Length(IntToHex(mLast, 1));
      for mIndex := 0 to mRadItems.Count - 1 do
      begin
        mRadItems[mIndex].AddPair('sortText', IntToHex(mIndex, mWidth));
      end;
      for mIndex := 0 to mKeywords.Count - 1 do
      begin
        mKeywords[mIndex].AddPair('sortText', 'k' + IntToHex(mIndex, 3));
      end;
      for mIndex := 0 to mKeywords.Count - 1 do
      begin
        mRadItems.Add(mKeywords[mIndex]);
        mSources.Add(mKeywordSources[mIndex]);
      end;
      mKeywords.OwnsObjects := False;
      RememberItems(mSources, mRadItems);
      // Ab hier gehören die Einträge der Antwort.
      mRadItems.OwnsObjects := False;
      for mIndex := 0 to mRadItems.Count - 1 do
      begin
        mNewItems.AddElement(mRadItems[mIndex]);
      end;
    finally
      mGaps.Free;
      mKeywordSources.Free;
      mSources.Free;
      mAdjusted.Free;
      mKeywords.Free;
      mRadItems.Free;
      mBuilder.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TRadStudioDialect.ResolveAnswer(AResult: TJSONValue; const AKey, AEcho: string): TJSONValue;
var
  mItem: TJSONObject;
  mEcho: TJSONValue;
  mName: string;
begin
  if AKey <> '' then
  begin
    FLock.Enter;
    try
      // Wie DelphiLSP: derselbe Eintrag wie in der Liste, ohne documentation.
      if FLastRadItems.TryGetValue(AKey, mItem) then
      begin
        Exit(TJSONObject(mItem.Clone));
      end;
    finally
      FLock.Leave;
    end;
  end;
  // Nicht (mehr) aus der letzten Liste (etwa nach einer weiteren Vervollständigung): der Eintrag, wie die IDE ihn
  // schickte – er hat schon die Form der Liste samt DCC_Flags; kind wieder als Zahl, ohne documentation.
  if AEcho <> '' then
  begin
    mEcho := TJSONObject.ParseJSONValue(AEcho);
    if mEcho is TJSONObject then
    begin
      mItem := TJSONObject.Create;
      for mName in TArray<string>.Create('label', 'kind', 'detail', 'DCC_Flags', 'sortText') do
      begin
        if TJSONObject(mEcho).GetValue(mName) <> nil then
        begin
          mItem.AddPair(mName, TJSONValue(TJSONObject(mEcho).GetValue(mName).Clone));
        end;
      end;
      mEcho.Free;
      NumberFromString(mItem, 'kind');
      Exit(mItem);
    end;
    mEcho.Free;
  end;
  if not (AResult is TJSONObject) then
  begin
    Exit(nil);
  end;
  // Ohne Eintrag der Liste: in ihrer Form, so weit der Eintrag des Servers reicht.
  mItem := TJSONObject.Create;
  mItem.AddPair('label', TJSONObject(AResult).GetValue<string>('label', ''));
  mItem.AddPair('kind', TJSONNumber.Create(TJSONObject(AResult).GetValue<Integer>('kind', 1)));
  mItem.AddPair('detail', TJSONObject(AResult).GetValue<string>('detail', ''));
  mItem.AddPair('sortText', TJSONObject(AResult).GetValue<string>('sortText', ''));
  Result := mItem;
end;

function TRadStudioDialect.IdeUri(const AUri: string): string;
var
  mKey: string;
begin
  mKey := TDocumentUris.Key(AUri);
  FLock.Enter;
  try
    if not FUris.TryGetValue(mKey, Result) then
    begin
      Result := AUri;
    end;
  finally
    FLock.Leave;
  end;
end;

function TRadStudioDialect.LocationAnswer(AResult: TJSONValue): TJSONValue;
var
  mFirst, mRange: TJSONValue;
  mLocation: TJSONObject;
  mUri: string;
begin
  mFirst := nil;
  if AResult is TJSONArray then
  begin
    if TJSONArray(AResult).Count = 0 then
    begin
      Exit(TJSONNull.Create);
    end;
    mFirst := TJSONArray(AResult).Items[0];
  end
  else if AResult is TJSONObject then
  begin
    mFirst := AResult;
  end;
  if not (mFirst is TJSONObject) then
  begin
    // null bleibt null.
    Exit(nil);
  end;
  mLocation := TJSONObject(mFirst);
  if mLocation.GetValue('targetUri') <> nil then
  begin
    // LocationLink: Ziel des Namens.
    mUri := mLocation.GetValue<string>('targetUri', '');
    mRange := mLocation.GetValue('targetSelectionRange');
    if mRange = nil then
    begin
      mRange := mLocation.GetValue('targetRange');
    end;
  end
  else
  begin
    mUri := mLocation.GetValue<string>('uri', '');
    mRange := mLocation.GetValue('range');
  end;
  if (mUri = '') or not (mRange is TJSONObject) then
  begin
    Exit(nil);
  end;
  Result := TJSONObject.Create;
  TJSONObject(Result).AddPair('uri', IdeUri(mUri));
  TJSONObject(Result).AddPair('range', TJSONObject(mRange.Clone));
end;

end.
