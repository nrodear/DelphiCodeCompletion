unit Shell.LspServer.Parts.Tests;

// Teile von dpcc.LspServer ohne laufenden Server: Abbildung der IDE-Einstellungen (dccOptions, dllname,
// browsingPaths, CommonAppData) auf den Projektkontext, Befehlszeile und Ablageort, Formate des RAD-Studio-Dialekts
// (kind, detail, DCC_Flags, Kopfzeilen, Parameterhilfe, Hover-HTML, kibitzkind, Capabilities) und der Baum für
// documentSymbol. Dazu der Übersetzer über einem Transport ohne Server (Wiedergabe der IDE): Vervollständigung mit
// hexadezimalem sortText, einzelnen Überladungen und ohne nicht geltende Zweige, Units der uses-Klausel,
// Schlüsselwörter mit enableKeyWordCompletion, resolve mit dem Eintrag der Liste, Sprungziele als ein Location-Objekt
// in der Schreibweise der IDE (Bibliotheks-Routinen zum Rumpf). Alle Daten synthetisch nach dem am 27.11.2026
// gemessenen Format (Stellvertreter in der IDE, DelphiLSP in Delphi 12 und 13).
// Client-Profil (E1, TLspClientProfileTests): Erkennung aus initialize, Capabilities je Profil, Fortschritt nur mit
// window.workDoneProgress, leere Antwort beim Zeitlimit (im Handler und über den Watchdog) und ContentModified nur
// für Methoden aus retryOnContentModified; Plugin und RAD Studio behalten die Fehler.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TLspServerPartsTests = class
  public
    [Test]
    procedure VersionAndPlatformFromDllName;
    /// <summary>dccOptions: Defines, Namespaces, Aliase, Include-Pfade; -U geteilt in Bibliothek (Studio-Ordner) und
    /// Suchpfad des Projekts; Anführungszeichen mit Leerzeichen; Ausgabeschalter übergangen.</summary>
    [Test]
    procedure DccOptionsToContext;
    [Test]
    procedure ContextJsonForProjectContext;
    [Test]
    procedure SettingsWithoutProject;
    [Test]
    procedure RegistryKeyOfProfileFolder;
    /// <summary>Ablage: --cache-root vor Umgebungsvariable vor LOCALAPPDATA\dpcc.LspServer; fremde Parameter
    /// (Pfad von DelphiLSP, -LogModes) werden übergangen.</summary>
    [Test]
    procedure CacheRootPrecedence;
    /// <summary>Tabelle der DCC_Flags je Art (Mitglieder, Routinen, Typen, Konstanten, Aufzählungen).</summary>
    [Test]
    procedure DccFlagsAsMeasured;
    /// <summary>kind der IDE je Art: Destruktor 2, Alias 12, Zeiger 18, reference to 8 …</summary>
    [Test]
    procedure KindsAsMeasured;
    [Test]
    procedure DetailAsDelphiLsp;
    /// <summary>Parameterlisten einzeln mit Typ (Gruppen aufgelöst) und Routinenköpfe zerlegt.</summary>
    [Test]
    procedure ParametersResolved;
    /// <summary>Kopfzeile des Hovers je Art wie DelphiLSP.</summary>
    [Test]
    procedure HoverCaptionAsMeasured;
    /// <summary>Parameterhilfe: label ohne Gruppen, Parameter einzeln mit Typ, documentation im Gerüst doppelt
    /// maskiert (wörtlich \r\n und \"), Parameter-Doku kind xml.</summary>
    [Test]
    procedure SignatureHelpForIde;
    /// <summary>Parameterhilfe: Klasse bzw. Unit vor dem Namen wie DelphiLSP (aus data.container und data.unit),
    /// Standardwerte als „optional, Standard …“ in der Doku des Parameters wie im Plugin.</summary>
    [Test]
    procedure SignatureHelpQualifiedWithDefaults;
    /// <summary>Hover-HTML byte-genau (CRLF, Tabs vor dem Verweis) für Methode mit Doku, lokale Variable und Klasse
    /// mit Remarks; contents ist ein String ohne range.</summary>
    [Test]
    procedure HoverHtmlAsMeasured;
    [Test]
    procedure KibitzKindByContext;
    [Test]
    procedure CapabilitiesOnlyWhatServerCan;
    /// <summary>Vervollständigung über den Übersetzer: Form der Einträge, Überladungen einzeln, nicht geltende Zweige
    /// und Einträge mit Änderungen weg, lokale Variable, Schlüsselwort hinten; danach resolve.</summary>
    [Test]
    procedure CompletionReplayAsMeasured;
    /// <summary>sortText-Breite nach der Anzahl, kibitzkind 7 und 15, Units als kind 17.</summary>
    [Test]
    procedure CompletionSortTextAndKibitz;
    /// <summary>uses-Klausel: Units, deren textEdit nur den Namen einsetzt (so liefert sie der Server), bleiben als
    /// kind 17; anderer Text und Befehle fallen weg, in der Bezeichnerliste jedes textEdit, das nicht nur das Wort
    /// am Cursor ersetzt.</summary>
    [Test]
    procedure CompletionUsesKeepsNameEdits;
    /// <summary>S3: Hinter "System." in der uses-Klausel ersetzt die IDE nur das Wort hinter dem Punkt; die Units
    /// heißen dort nur wie der Rest (SysUtils, Generics.Collections), andere fallen weg, Doppelte einmal. Ohne Punkt
    /// bleibt der volle Name.</summary>
    [Test]
    procedure CompletionUsesAfterNamespaceNamesTheRest;
    /// <summary>S9: Ersetzt ein textEdit nur das Wort am Cursor durch eine Zeile Text (inherited mit Argumenten,
    /// Dateiname in {$I …}, Namensvorschlag, Feldname in FieldByName), kommt der Text als insertText; mit Text links
    /// vom Wort, mehrzeilig, mit Zusatzänderung oder als qualifizierte Variante eines gleichnamigen Symbols fällt der
    /// Eintrag weiter weg. Direktiven nach "{$" kommen mit Beschreibung auch ohne Schlüsselwörter.</summary>
    [Test]
    procedure CompletionWordEditsAsPlainText;
    /// <summary>Kopf einer Methodenimplementierung ("procedure TProbe.|"): label der Name, detail die Parameter, der
    /// Kopf als insertText ohne textEdit; Überladungen bleiben je ein Eintrag in der Reihenfolge des Servers.
    /// </summary>
    [Test]
    procedure CompletionMethodHeadAsPlainText;
    /// <summary>Feld in der Klammer einer Record-Konstanten ("Origin: TPoint = (|"): label der Name, eingesetzt wird
    /// der insertText des Servers ("X: "); ohne insertText (vor einem ":") das label.</summary>
    [Test]
    procedure CompletionRecordFieldKeepsInsertText;
    /// <summary>S1: Mit completion.autoUses = false (AutoUsesFor) fehlen Einträge aus nicht eingebundenen Units ganz;
    /// mit true (und ohne Haken) bleiben sie mit dem uses-Eintrag. Die übrigen Einträge ändern sich nicht.</summary>
    [Test]
    procedure CompletionUsesFollowsAutoUses;
    /// <summary>Bezeichnerliste: Units des Servers (kind 9, eigene und eingebundene, auch mit Punkt) wie DelphiLSP
    /// als kind 17, detail ";", DCC_Flags 0x4026 mit laufender Nummer.</summary>
    [Test]
    procedure CompletionUnitsInIdentifierList;
    /// <summary>Veraltete Einträge tragen für die IDE das Bit 0x10000000 und deprecated: true (nur damit zeigt
    /// die IDE sie grau); andere Einträge kein deprecated.</summary>
    [Test]
    procedure CompletionDeprecatedAsIdeShows;
    /// <summary>RAD Studio schickt kein locale: der Übersetzer ergänzt es nach der Windows-Oberfläche (de oder en),
    /// ein mitgeschicktes bleibt, andere Clients bekommen keins.</summary>
    [Test]
    procedure InitializeLocaleForRadStudio;
    /// <summary>enableKeyWordCompletion aus workspace/didChangeConfiguration: In der Bezeichnerliste die
    /// Schlüsselwörter des Servers (passend zur Stelle) alphabetisch hinten, resolve über den Eintrag des Servers mit
    /// dem Eintrag der Liste zurück; Mitgliederliste ohne, ausgeschaltet keine.</summary>
    [Test]
    procedure KeywordsWithEnableKeyWordCompletion;
    /// <summary>definition, implementation und declaration: Der Übersetzer reicht das Ziel des Servers durch; den
    /// Rumpf einer Bibliotheks-Routine (Anfang seiner Zeile) liefert seit dem 28.11.2026 der Kern selbst
    /// (Sprungmatrix, LibraryDefinitionRequestToBody), ein Ziel auf der Deklaration bleibt dort.</summary>
    [Test]
    procedure DefinitionToLibraryBody;
    /// <summary>definition, implementation, declaration: ein Location-Objekt, URI wie von der IDE geöffnet, leere
    /// Liste und null als null.</summary>
    [Test]
    procedure LocationsAsSingleObject;
    /// <summary>Anderer Client: Antworten und Anfragen unverändert.</summary>
    [Test]
    procedure StandardClientUnchanged;
    /// <summary>documentSymbol: Abschnitte, Klasse mit Feld, Property und Methoden, Record, Aufzählung, Routinen
    /// im interface und im implementation-Teil, Bereiche wie DelphiLSP.</summary>
    [Test]
    procedure DocumentSymbolTree;
    /// <summary>uses-Abschnitt mit den Units in interface und implementation.</summary>
    [Test]
    procedure DocumentSymbolUses;
    [Test]
    procedure DocumentSymbolOfProgram;
    /// <summary>E2.2, Standardform für fremde Clients: Name ohne Signatur und Typ (beides in detail), freie Routine
    /// kind 12, Konstruktor 9, Aufzählung 10, selectionRange der Name und überall in range.</summary>
    [Test]
    procedure DocumentSymbolStandardTree;
    /// <summary>E2.2, ohne hierarchicalDocumentSymbolSupport: dieselben Einträge flach als SymbolInformation mit
    /// location und containerName, ohne children.</summary>
    [Test]
    procedure DocumentSymbolStandardFlat;
    /// <summary>E2.2: hierarchicalDocumentSymbolSupport aus initialize; ohne Angabe False.</summary>
    [Test]
    procedure DocumentSymbolSupportFromInitialize;
    /// <summary>E2.3: labelOffsetSupport und documentationFormat der Parameterhilfe aus initialize; ohne Angabe
    /// und mit nur "plaintext" kein Markdown.</summary>
    [Test]
    procedure SignatureSupportFromInitialize;
    /// <summary>E2.4: labelDetailsSupport und insertReplaceSupport aus initialize.</summary>
    [Test]
    procedure CompletionSupportFromInitialize;
  end;

  /// <summary>Client-Profil (E1): RadStudio, DpccPlugin, Generic aus initialize und was jedes bekommt.</summary>
  [TestFixture]
  TLspClientProfileTests = class
  public
    /// <summary>clientInfo.name und Fähigkeiten führen zum Profil; was der Client nicht ausdrücklich meldet (auch
    /// "true" als Zeichenkette), gilt als nicht unterstützt.</summary>
    [Test]
    procedure ProfileFromInitialize;
    /// <summary>Der Dialekt bestimmt dasselbe Profil und ist nur bei RadStudio aktiv.</summary>
    [Test]
    procedure DialectFollowsProfile;
    /// <summary>Schnappschuss je Profil: Generic mit positionEncoding utf-16 und ohne experimental.dpcc (mit Opt-in
    /// mit), DpccPlugin wie bisher (gleich der Fassung ohne Profil), RadStudio im Kern wie das Plugin und beim
    /// Client wie DelphiLSP.</summary>
    [Test]
    procedure CapabilitiesPerProfile;
    /// <summary>Ohne window.workDoneProgress weder create noch $/progress, Anfang und Ende im Protokoll;
    /// Teilergebnisse (Token des Clients) gehen durch; mit Erlaubnis create, begin und end.</summary>
    [Test]
    procedure ProgressOnlyWhenReported;
    /// <summary>Zeitlimit im Handler: Generic bekommt eine leere Antwort (completion mit isIncomplete, resolve den
    /// Eintrag, sonst null), Plugin und RAD Studio -32800; ein Abbruch des Clients bleibt -32800.</summary>
    [Test]
    procedure TimeoutAnswerPerProfile;
    /// <summary>Zeitlimit einer nebenläufigen Anfrage, beantwortet vom Watchdog: Generic leere Antwort, Plugin
    /// -32800.</summary>
    [Test]
    procedure WatchdogAnswerPerProfile;
    /// <summary>ContentModified (-32801) nur für Methoden aus retryOnContentModified, sonst leere Antwort; das
    /// Plugin immer -32801.</summary>
    [Test]
    procedure ContentModifiedPerRetry;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Localization.Texts,
  Shell.LspServer.Options,
  Shell.LspServer.RadStudio.Settings,
  Shell.LspServer.RadStudio.Dialect,
  Shell.LspServer.DocumentSymbols,
  System.Classes,
  System.SyncObjs,
  dpcc.Common.Logging.Providers.Logger,
  dpcc.Common.JsonRpc.PendingRequests,
  dpcc.Common.Lsp.ClientProfile,
  dpcc.Common.Lsp.WorkDoneProgress,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Hover,
  dpcc.Common.Lsp.Definition,
  Shell.Composition.Protocol,
  Shell.Composition.CompletionCapabilities;

const
  cProbeFile = 'C:\Projekt\uMain.pas';
  cProbeFileJson = 'C:\\Projekt\\uMain.pas';
  cProbeUri = 'file:///C%3A/Projekt/uMain.pas';

type
  /// <summary>Transport ohne Server: Nachrichten der IDE aus einer Warteschlange, Geschriebenes in einer Liste.
  /// </summary>
  TFakeTransport = class(TInterfacedObject, IJsonRpcTransport)
  private
    FInput: TQueue<string>;
    FOutput: TList<string>;
  public
    constructor Create;
    destructor Destroy; override;
    function ReadMessage: TJSONObject;
    procedure WriteMessage(const AMessage: TJSONObject);
    property Input: TQueue<string> read FInput;
    property Output: TList<string> read FOutput;
  end;

  /// <summary>Übersetzer über TFakeTransport, nach initialize mit AClientName.</summary>
  TDialectSession = class
  private
    FFake: TFakeTransport;
    FTransport: IJsonRpcTransport;
    FDialect: TRadStudioDialect;
    FDialectRef: IJsonRpcTransport;
  public
    constructor Create(const AClientName: string);
    destructor Destroy; override;
    /// <summary>Nachricht der IDE durch den Übersetzer; der Aufrufer gibt das Ergebnis frei.</summary>
    function FromIde(const AJson: string): TJSONObject;
    /// <summary>Antwort des Servers durch den Übersetzer; liefert, was bei der IDE ankommt (der Aufrufer gibt es
    /// frei).</summary>
    function FromServer(const AJson: string): TJSONObject;
    procedure Open(const AUri, AText: string);
    property Dialect: TRadStudioDialect read FDialect;
  end;

function Parse(const AText: string): TJSONValue;
begin
  Result := TJSONObject.ParseJSONValue(AText);
  Assert.IsNotNull(Result, 'JSON: ' + AText);
end;

function ParseObject(const AText: string): TJSONObject;
var
  mValue: TJSONValue;
begin
  Result := nil;
  mValue := Parse(AText);
  if mValue is TJSONObject then
  begin
    Exit(TJSONObject(mValue));
  end;
  mValue.Free;
  Assert.Fail('Kein JSON-Objekt: ' + AText);
end;

{ TFakeTransport }

constructor TFakeTransport.Create;
begin
  inherited Create;
  FInput := TQueue<string>.Create;
  FOutput := TList<string>.Create;
end;

destructor TFakeTransport.Destroy;
begin
  FOutput.Free;
  FInput.Free;
  inherited;
end;

function TFakeTransport.ReadMessage: TJSONObject;
begin
  Result := ParseObject(FInput.Dequeue);
end;

procedure TFakeTransport.WriteMessage(const AMessage: TJSONObject);
begin
  FOutput.Add(AMessage.ToJSON);
end;

{ TDialectSession }

constructor TDialectSession.Create(const AClientName: string);
begin
  inherited Create;
  FFake := TFakeTransport.Create;
  // Die Schnittstellen halten Transport und Übersetzer; freigegeben wird über sie.
  FTransport := FFake;
  FDialect := TRadStudioDialect.Create(FTransport);
  FDialectRef := FDialect;
  FromIde('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":0,"clientInfo":{"name":"' +
    AClientName + '"},"capabilities":{}}}').Free;
end;

destructor TDialectSession.Destroy;
begin
  FDialectRef := nil;
  FTransport := nil;
  inherited;
end;

function TDialectSession.FromIde(const AJson: string): TJSONObject;
begin
  FFake.Input.Enqueue(AJson);
  Result := FDialect.ReadMessage;
end;

function TDialectSession.FromServer(const AJson: string): TJSONObject;
var
  mMessage: TJSONObject;
  mCount: Integer;
begin
  mCount := FFake.Output.Count;
  mMessage := ParseObject(AJson);
  try
    FDialect.WriteMessage(mMessage);
  finally
    mMessage.Free;
  end;
  Assert.AreEqual(mCount + 1, FFake.Output.Count, 'eine Nachricht an die IDE');
  Result := ParseObject(FFake.Output.Last);
end;

procedure TDialectSession.Open(const AUri, AText: string);
var
  mMessage, mParams, mDocument: TJSONObject;
begin
  mDocument := TJSONObject.Create;
  mDocument.AddPair('uri', AUri);
  mDocument.AddPair('languageId', 'pascal');
  mDocument.AddPair('version', TJSONNumber.Create(1));
  mDocument.AddPair('text', AText);
  mParams := TJSONObject.Create(TJSONPair.Create('textDocument', mDocument));
  mMessage := TJSONObject.Create;
  try
    mMessage.AddPair('jsonrpc', '2.0');
    mMessage.AddPair('method', 'textDocument/didOpen');
    mMessage.AddPair('params', mParams);
    FromIde(mMessage.ToJSON).Free;
  finally
    mMessage.Free;
  end;
end;

function SettingsJson(const AOptions: string): string;
begin
  Result := '{"settings":{"project":"file:///C%3A/Arbeit/Demo/DemoProj.dpr","dllname":"dcc32370.dll",' +
    '"dccOptions":"' + StringReplace(StringReplace(AOptions, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]) +
    '","projectFiles":[{"name":"uDemo","file":"file:///C%3A/Arbeit/Demo/uDemo.pas"}],' +
    '"browsingPaths":["file:///c%3A/programme/embarcadero/studio/37.0/source/rtl/sys",' +
    '"file:///c%3A/programme/embarcadero/studio/37.0/SOURCE/VCL"],' +
    '"CommonAppData":"file:///C%3A/Benutzer/Test/AppData/Roaming/Embarcadero/BDS/37.0/"}}';
end;

procedure TLspServerPartsTests.VersionAndPlatformFromDllName;
begin
  Assert.AreEqual('23.0', TRadStudioProject.VersionOfDll('dcc32290.dll'), 'Delphi 12');
  Assert.AreEqual('37.0', TRadStudioProject.VersionOfDll('dcc32370.dll'), 'Delphi 13');
  Assert.AreEqual('22.0', TRadStudioProject.VersionOfDll('dcc32280.dll'), 'Delphi 11');
  Assert.AreEqual('37.0', TRadStudioProject.VersionOfDll('C:\x\dcc64370.dll'), 'mit Pfad');
  Assert.AreEqual('', TRadStudioProject.VersionOfDll('dcc.dll'), 'ohne Nummer');
  Assert.AreEqual('Win32', TRadStudioProject.PlatformOfDll('dcc32370.dll'));
  Assert.AreEqual('Win64', TRadStudioProject.PlatformOfDll('dcc64370.dll'));
  Assert.AreEqual('Android64', TRadStudioProject.PlatformOfDll('dccaarm64370.dll'));
  Assert.AreEqual('', TRadStudioProject.PlatformOfDll('anders.dll'));
end;

procedure TLspServerPartsTests.DccOptionsToContext;
var
  mJson: TJSONValue;
  mProject: TRadStudioProject;
begin
  mJson := Parse(SettingsJson('-$O- --no-config -Q -TX.exe ' +
    '-AGenerics.Collections=System.Generics.Collections;WinTypes=Winapi.Windows -DDEBUG;Demo -E.\out ' +
    '-I"c:\programme\embarcadero\studio\37.0\lib\Win32\release";c:\inc ' +
    '-LEC:\Users\Public\Documents\Embarcadero\Studio\37.0\Bpl -NU.\out\dcu ' +
    '-NSWinapi;System.Win;System; -O"c:\x y\obj" ' +
    '-U"c:\programme\embarcadero\studio\37.0\lib\Win32\release";C:\Users\Public\Documents\Embarcadero\Studio\37.0\Dcp;' +
    '.\extra;"C:\Komponenten mit Leerzeichen\Quelle" -NBC:\dcp -LU'));
  try
    mProject := TRadStudioProject.FromSettings(mJson);
  finally
    mJson.Free;
  end;
  Assert.IsTrue(mProject.HasProject);
  Assert.AreEqual('C:\Arbeit\Demo\DemoProj.dpr', mProject.MainFile);
  Assert.AreEqual('C:\Arbeit\Demo\DemoProj.dproj', mProject.ProjectFile);
  Assert.AreEqual('37.0', mProject.BdsVersion);
  Assert.AreEqual('Win32', mProject.Platform);
  Assert.AreEqual('DEBUG;DEMO', string.Join(';', mProject.Defines), 'Defines groß');
  Assert.AreEqual('Winapi;System.Win;System', string.Join(';', mProject.Namespaces));
  Assert.AreEqual(2, Length(mProject.Aliases), 'Aliase');
  Assert.AreEqual(2, Length(mProject.IncludePaths), 'Include-Pfade');
  Assert.AreEqual('.\extra;C:\Komponenten mit Leerzeichen\Quelle', string.Join(';', mProject.SearchPaths),
    'Suchpfad des Projekts');
  Assert.AreEqual(2, Length(mProject.LibraryPaths), 'Bibliothek aus den Studio-Ordnern');
  Assert.AreEqual('c:\programme\embarcadero\studio\37.0\source\rtl\sys', mProject.BrowsingPaths[0],
    'Browsing Path als Pfad');
  Assert.AreEqual('Software\Embarcadero\BDS\37.0', mProject.RegistryKey, 'Profil');
  Assert.AreEqual(1, mProject.UnitCount);
end;

procedure TLspServerPartsTests.ContextJsonForProjectContext;
var
  mJson: TJSONValue;
  mContext: TJSONObject;
  mProject: TRadStudioProject;
begin
  mJson := Parse(SettingsJson('-DDEBUG -NSSystem -U.\extra'));
  try
    mProject := TRadStudioProject.FromSettings(mJson);
  finally
    mJson.Free;
  end;
  mContext := mProject.ToContextJson;
  try
    // Format von dpcc/projectContext (dpcc.Common.Lsp.IdeProject).
    Assert.AreEqual('C:\Arbeit\Demo\DemoProj.dproj', mContext.GetValue<string>('project'));
    Assert.AreEqual('37.0', mContext.GetValue<string>('bdsVersion'));
    Assert.AreEqual('Win32', mContext.GetValue<string>('platform'));
    Assert.AreEqual('DEBUG', mContext.GetValue<string>('defines[0]'));
    Assert.AreEqual('.\extra', mContext.GetValue<string>('searchPaths[0]'));
    Assert.AreEqual('System', mContext.GetValue<string>('namespaces[0]'));
    Assert.AreEqual(2, mContext.GetValue<TJSONArray>('browsingPaths').Count);
    Assert.AreEqual('Software\Embarcadero\BDS\37.0', mContext.GetValue<string>('registryKey'));
    Assert.IsTrue(mContext.GetValue<Boolean>('active'));
  finally
    mContext.Free;
  end;
end;

procedure TLspServerPartsTests.SettingsWithoutProject;
var
  mJson: TJSONValue;
begin
  // VS Code und andere Clients: nur der Abschnitt dpcc.
  mJson := Parse('{"settings":{"dpcc":{"completion":{}}}}');
  try
    Assert.IsFalse(TRadStudioProject.FromSettings(mJson).HasProject);
  finally
    mJson.Free;
  end;
  Assert.IsFalse(TRadStudioProject.FromSettings(nil).HasProject);
end;

procedure TLspServerPartsTests.RegistryKeyOfProfileFolder;
begin
  Assert.AreEqual('Software\Embarcadero\Testprofil\23.0',
    TRadStudioProject.RegistryKeyOfAppData('C:\Benutzer\X\AppData\Roaming\Embarcadero\Testprofil\23.0\'));
  Assert.AreEqual('', TRadStudioProject.RegistryKeyOfAppData('C:\Benutzer\X\AppData\Roaming\Anders\23.0'));
end;

procedure TLspServerPartsTests.CacheRootPrecedence;
var
  mOptions: TLspServerOptions;
begin
  mOptions := TLspServerOptions.Parse(['C:\x\DelphiLSP.exe', '-LogModes', '0', '--cache-root', 'C:\Ablage\A'],
    'C:\Ablage\B', 'C:\Lokal');
  Assert.AreEqual('C:\Ablage\A', mOptions.CacheRoot, 'Parameter zuerst');
  mOptions := TLspServerOptions.Parse(['--cache-root=C:\Ablage\C\'], '', 'C:\Lokal');
  Assert.AreEqual('C:\Ablage\C', mOptions.CacheRoot, 'mit =');
  mOptions := TLspServerOptions.Parse(['-Name', 'Agent0'], 'C:\Ablage\B', 'C:\Lokal');
  Assert.AreEqual('C:\Ablage\B', mOptions.CacheRoot, 'Umgebungsvariable');
  mOptions := TLspServerOptions.Parse([], '', 'C:\Lokal');
  Assert.AreEqual('C:\Lokal\dpcc.LspServer', mOptions.CacheRoot, 'eigener Ordner, nicht der des Plugins');
  Assert.AreEqual('C:\Lokal\dpcc.LspServer\Logs\LspServer', mOptions.LogFolder);
  mOptions := TLspServerOptions.Parse(['--log-level', 'debug', '--no-log'], '', 'C:\Lokal');
  Assert.IsTrue(mOptions.NoLog);
  Assert.IsTrue(mOptions.LogLevel = TLogLevel.Debug, 'debug');
end;

function Symbol(AKind: TIndexSymbolKind; const AName, ASignature, ATypeName: string;
  const ADirectives: TArray<string>): TIndexSymbol;
begin
  Result := Default(TIndexSymbol);
  Result.Kind := AKind;
  Result.Name := AName;
  Result.Signature := ASignature;
  Result.TypeName := ATypeName;
  Result.Directives := ADirectives;
end;

/// <summary>ASymbol im Typ AContainer mit dem Namen bei ALine/ACharacter.</summary>
function Placed(const ASymbol: TIndexSymbol; const AContainer: string; ALine, ACharacter: Integer): TIndexSymbol;
begin
  Result := ASymbol;
  Result.Container := AContainer;
  Result.SelectionRange := TTextRange.Create(ALine, ACharacter, ALine, ACharacter + Length(ASymbol.Name));
  Result.Range := Result.SelectionRange;
end;

function FlagsOf(const ASymbol: TIndexSymbol): Int64;
begin
  Assert.IsTrue(TRadStudioDialect.DccFlagsOf(ASymbol, Result), 'DCC_Flags für ' + ASymbol.Name);
end;

procedure TLspServerPartsTests.DccFlagsAsMeasured;
var
  mFlags: Int64;
  mSymbol: TIndexSymbol;
begin
  // Werte aus den Mitschnitten von DelphiLSP (TObject, TStringList und die Testunit in Delphi 12/13).
  Assert.IsTrue(TRadStudioDialect.DccFlagsOf(Symbol(TIndexSymbolKind.Field, 'FWert', 'FWert: Integer;', 'Integer',
    nil), mFlags));
  Assert.AreEqual(Int64(19), mFlags, 'Feld');
  mSymbol := Symbol(TIndexSymbolKind.Field, 'FName', 'FName: string;', 'string', nil);
  mSymbol.Visibility := TIndexVisibility.Private;
  Assert.AreEqual(Int64($113), FlagsOf(mSymbol), 'Feld, private');
  Assert.AreEqual(Int64(52), FlagsOf(Symbol(TIndexSymbolKind.Method, 'Free', 'procedure Free;', '', nil)),
    'Prozedur');
  Assert.AreEqual(Int64(53), FlagsOf(Symbol(TIndexSymbolKind.Method, 'ClassType',
    'function ClassType: TClass; inline;', 'TClass', ['inline'])), 'Funktion, inline ohne eigenes Bit');
  Assert.AreEqual(Int64(131124), FlagsOf(Symbol(TIndexSymbolKind.Constructor_, 'Create', 'constructor Create;', '',
    nil)), 'Konstruktor');
  mSymbol := Symbol(TIndexSymbolKind.Method, 'Destroy', 'destructor Destroy; virtual;', '', ['virtual',
    'destructor']);
  mSymbol.IsVirtual := True;
  Assert.AreEqual(Int64(262708), FlagsOf(mSymbol), 'Destruktor, virtual');
  // Der Index führt Destruktoren auch als Constructor_: ohne Konstruktor-Bit.
  mSymbol := Symbol(TIndexSymbolKind.Constructor_, 'Destroy', 'destructor Destroy; override;', '', ['override',
    'destructor']);
  mSymbol.IsVirtual := True;
  Assert.AreEqual(Int64($40234), FlagsOf(mSymbol), 'Destruktor als Constructor_');
  Assert.AreEqual(Int64(8388661), FlagsOf(Symbol(TIndexSymbolKind.Method, 'ClassName',
    'class function ClassName: string;', 'string', nil)), 'Klassenmethode');
  Assert.AreEqual(Int64(75497525), FlagsOf(Symbol(TIndexSymbolKind.Method, 'MethodAddress',
    'class function MethodAddress(const Name: string): Pointer; overload;', 'Pointer', ['overload'])),
    'Klassenmethode, overload');
  Assert.AreEqual(Int64(268435508), FlagsOf(Symbol(TIndexSymbolKind.Method, 'DisposeOf', 'procedure DisposeOf; ' +
    'inline; deprecated ''Use Free instead'';', '', ['inline', 'deprecated'])), 'deprecated');
  // Property: 0x4000 mit write, 0x8000 nur lesbar (Disposed, Count), 0x200000 Array-Property.
  Assert.AreEqual(Int64($4018), FlagsOf(Symbol(TIndexSymbolKind.Property_, 'Name',
    'property Name: string read FName write FName;', 'string', nil)), 'Property mit write');
  mSymbol := Symbol(TIndexSymbolKind.Property_, 'Disposed', 'property Disposed: Boolean read GetDisposed;',
    'Boolean', nil);
  mSymbol.Visibility := TIndexVisibility.Protected;
  Assert.AreEqual(Int64(33816), FlagsOf(mSymbol), 'Property nur lesbar, protected (0x8418)');
  Assert.AreEqual(Int64($208018), FlagsOf(Symbol(TIndexSymbolKind.Property_, 'Names',
    'property Names[Index: Integer]: string read GetName;', 'string', nil)), 'Array-Property nur lesbar');
  // Globale Routinen, Variablen, Konstanten, Aufzählungen und Typen.
  Assert.AreEqual(Int64($800024), FlagsOf(Symbol(TIndexSymbolKind.Routine, 'Run', 'procedure Run;', '', nil)),
    'globale Prozedur');
  Assert.AreEqual(Int64($800025), FlagsOf(Symbol(TIndexSymbolKind.Routine, 'Helper',
    'function Helper(const S: string): Integer;', 'Integer', nil)), 'globale Funktion');
  Assert.AreEqual(Int64($4800025), FlagsOf(Symbol(TIndexSymbolKind.Routine, 'IntToStr',
    'function IntToStr(Value: Integer): string; overload;', 'string', ['overload'])), 'globale Funktion, overload');
  Assert.AreEqual(Int64($3), FlagsOf(Symbol(TIndexSymbolKind.Variable, 'GCounter', 'GCounter: TCount;', 'TCount',
    nil)), 'globale Variable');
  Assert.AreEqual(Int64($1), FlagsOf(Symbol(TIndexSymbolKind.Constant, 'cMaxCount', 'cMaxCount = 42;', '', nil)),
    'Konstante');
  Assert.AreEqual(Int64($10000001), FlagsOf(Symbol(TIndexSymbolKind.Constant, 'MaxListSize',
    'MaxListSize = Maxint div 16;', '', ['deprecated'])), 'Konstante, deprecated');
  Assert.AreEqual(Int64($11), FlagsOf(Symbol(TIndexSymbolKind.EnumMember, 'ckGreen', 'ckGreen', '', nil)),
    'Aufzählungswert');
  Assert.AreEqual(Int64($2), FlagsOf(Symbol(TIndexSymbolKind.EnumType, 'TColorKind',
    'TColorKind = (ckRed, ckGreen, ckBlue);', '', nil)), 'Aufzählungstyp');
  Assert.AreEqual(Int64($E2), FlagsOf(Symbol(TIndexSymbolKind.ClassType, 'TProbe', 'TProbe = class', '', nil)),
    'Klasse');
  Assert.AreEqual(Int64($62), FlagsOf(Symbol(TIndexSymbolKind.RecordType, 'TPoint2', 'TPoint2 = record', '', nil)),
    'Record');
  Assert.AreEqual(Int64($80000E2), FlagsOf(Symbol(TIndexSymbolKind.InterfaceType, 'IShape', 'IShape = interface',
    '', nil)), 'Interface');
  Assert.AreEqual(Int64($2), FlagsOf(Symbol(TIndexSymbolKind.TypeAlias, 'TCount', 'TCount = Integer;', '', nil)),
    'Typalias');
  Assert.AreEqual(Int64($E2), FlagsOf(Symbol(TIndexSymbolKind.TypeAlias, 'TPersistentClass',
    'TPersistentClass = class of TPersistent;', '', nil)), 'class of');
  Assert.AreEqual(Int64($C0000E2), FlagsOf(Symbol(TIndexSymbolKind.TypeAlias, 'TProc',
    'TProc = reference to procedure;', '', nil)), 'reference to');
end;

procedure TLspServerPartsTests.KindsAsMeasured;
var
  mSymbol: TIndexSymbol;
begin
  Assert.AreEqual(5, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Field, 'FWert', '', 'Integer', nil)), 'Feld');
  Assert.AreEqual(6, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Variable, 'G', '', 'Integer', nil)),
    'Variable');
  Assert.AreEqual(10, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Property_, 'Name', '', 'string', nil)),
    'Property');
  Assert.AreEqual(2, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Method, 'Twice', '', 'Integer', nil)),
    'Methode');
  Assert.AreEqual(4, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Constructor_, 'Create',
    'constructor Create;', '', nil)), 'Konstruktor');
  mSymbol := Symbol(TIndexSymbolKind.Constructor_, 'Destroy', 'destructor Destroy; override;', '', ['override',
    'destructor']);
  Assert.AreEqual(2, TRadStudioDialect.KindOf(mSymbol), 'Destruktor wie Methode');
  Assert.AreEqual(3, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Routine, 'Run', 'procedure Run;', '', nil)),
    'globale Routine');
  Assert.AreEqual(21, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.Constant, 'c', 'c = 1;', '', nil)),
    'Konstante');
  Assert.AreEqual(20, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.EnumMember, 'ckRed', '', '', nil)),
    'Aufzählungswert');
  Assert.AreEqual(13, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.EnumType, 'TColorKind', '', '', nil)),
    'Aufzählungstyp');
  Assert.AreEqual(7, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.ClassType, 'TProbe', 'TProbe = class', '',
    nil)), 'Klasse');
  Assert.AreEqual(22, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.RecordType, 'TPoint2', 'TPoint2 = record',
    '', nil)), 'Record');
  Assert.AreEqual(8, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.InterfaceType, 'IShape',
    'IShape = interface', '', nil)), 'Interface');
  Assert.AreEqual(12, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.TypeAlias, 'TCount', 'TCount = Integer;',
    '', nil)), 'Typalias');
  Assert.AreEqual(18, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.TypeAlias, 'PPointerList',
    'PPointerList = ^TPointerList;', '', nil)), 'Zeigertyp');
  Assert.AreEqual(7, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.TypeAlias, 'TClass',
    'TClass = class of TObject;', '', nil)), 'class of');
  Assert.AreEqual(8, TRadStudioDialect.KindOf(Symbol(TIndexSymbolKind.TypeAlias, 'TProc',
    'TProc = reference to procedure;', '', nil)), 'reference to');
end;

procedure TLspServerPartsTests.DetailAsDelphiLsp;
var
  mSymbols: TArray<TIndexSymbol>;
begin
  Assert.AreEqual(': Integer;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Field, 'FWert', '', 'Integer',
    nil)));
  Assert.AreEqual('(const A: Integer): Integer;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method,
    'Twice', 'function Twice(const A: Integer): Integer; overload;', 'Integer', nil)));
  Assert.AreEqual(';', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method, 'Reset', 'procedure Reset;', '',
    nil)));
  Assert.AreEqual(': TClass;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method, 'ClassType',
    'function ClassType: TClass; inline;', 'TClass', nil)));
  Assert.AreEqual('(Instance: Pointer): TObject;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method,
    'InitInstance', 'class function InitInstance(Instance: Pointer): TObject;', 'TObject', nil)));
  // Konstante mit Hinweis-Direktive: die Direktive gehört nicht zum Wert (gemessen: MaxListSize).
  Assert.AreEqual(' = MaxInt div 16;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Constant, 'MaxListSize',
    'MaxListSize = MaxInt div 16 deprecated;', '', ['deprecated'])));
  // Gruppen aufgelöst, der Modifizierer je Parameter.
  Assert.AreEqual('(A: Integer; B: Integer): Integer;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method,
    'Add', 'function Add(A, B: Integer): Integer; overload;', 'Integer', ['overload'])));
  Assert.AreEqual('(const A: string; const B: string): string;', TRadStudioDialect.DetailOf(
    Symbol(TIndexSymbolKind.Method, 'Add', 'function Add(const A, B: string): string; overload;', 'string',
    ['overload'])));
  Assert.AreEqual('(var Message);', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Method, 'Dispatch',
    'procedure Dispatch(var Message); virtual;', '', ['virtual'])));
  Assert.AreEqual(': string;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Property_, 'Name',
    'property Name: string read FName write FName;', 'string', nil)));
  Assert.AreEqual(': [Index: Integer]: string;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Property_,
    'Names', 'property Names[Index: Integer]: string read GetName;', 'string', nil)));
  Assert.AreEqual(': TCount;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Variable, 'GCounter',
    'GCounter: TCount;', 'TCount', nil)));
  Assert.AreEqual(' = 42;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.Constant, 'cMaxCount',
    'cMaxCount = 42;', '', nil)));
  Assert.AreEqual(': Integer;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.TypeAlias, 'TCount',
    'TCount = Integer;', '', nil)));
  Assert.AreEqual(': ^TPointerList;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.TypeAlias, 'PPointerList',
    'PPointerList = ^TPointerList;', '', nil)));
  Assert.AreEqual(': class of TPersistent;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.TypeAlias,
    'TPersistentClass', 'TPersistentClass = class of TPersistent;', '', nil)));
  Assert.AreEqual(': record;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.RecordType, 'TPoint2',
    'TPoint2 = record', '', nil)));
  Assert.AreEqual(': class(TObject);', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.ClassType, 'TProbe',
    'TProbe = class', '', nil)), 'ohne Vorfahr mit TObject');
  Assert.AreEqual(': class(TStrings);', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.ClassType, 'TStringList',
    'TStringList = class(TStrings)', '', nil)));
  Assert.AreEqual(': class;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.ClassType, 'TObject',
    'TObject = class', '', nil)), 'TObject selbst');
  Assert.AreEqual(': interface(IInterface);', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.InterfaceType,
    'IShape', 'IShape = interface', '', nil)));
  Assert.AreEqual(': ckRed..ckBlue;', TRadStudioDialect.DetailOf(Symbol(TIndexSymbolKind.EnumType, 'TColorKind',
    'TColorKind = (ckRed, ckGreen, ckBlue);', '', nil)), 'Grenzen aus der Signatur');
  // Ordnung und Grenzen aus den Symbolen der Unit.
  mSymbols := [Placed(Symbol(TIndexSymbolKind.EnumType, 'TColorKind', 'TColorKind = (', '', nil), '', 13, 2),
    Placed(Symbol(TIndexSymbolKind.EnumMember, 'ckRed', 'ckRed', '', nil), 'TColorKind', 13, 16),
    Placed(Symbol(TIndexSymbolKind.EnumMember, 'ckGreen', 'ckGreen', '', nil), 'TColorKind', 13, 23),
    Placed(Symbol(TIndexSymbolKind.EnumMember, 'ckBlue', 'ckBlue', '', nil), 'TColorKind', 13, 32)];
  Assert.AreEqual(' = TColorKind(1);', TRadStudioDialect.DetailWith(mSymbols[2], mSymbols), 'Aufzählungswert');
  Assert.AreEqual(' = TColorKind(0);', TRadStudioDialect.DetailWith(mSymbols[1], mSymbols));
  Assert.AreEqual(': ckRed..ckBlue;', TRadStudioDialect.DetailWith(mSymbols[0], mSymbols), 'Grenzen aus der Unit');
end;

procedure TLspServerPartsTests.ParametersResolved;
var
  mHead: TRadRoutineHead;
begin
  Assert.AreEqual('A: Integer|B: Integer', string.Join('|', TRadStudioDialect.ResolveParameters('A, B: Integer')));
  Assert.AreEqual('const A: string|const B: string|var Message|out X: TObject|Index: Integer = 0',
    string.Join('|', TRadStudioDialect.ResolveParameters('const A, B: string; var Message; out X: TObject; ' +
    'Index: Integer = 0')));
  Assert.AreEqual('const Args: array of const', string.Join('|',
    TRadStudioDialect.ResolveParameters('const Args: array of const')));
  Assert.AreEqual(0, Length(TRadStudioDialect.ResolveParameters('')), 'ohne Parameter');
  Assert.IsTrue(TRadStudioDialect.ParseRoutine('class function MethodAddress(const Name: string): Pointer; overload;',
    mHead));
  Assert.AreEqual('class function', mHead.Head);
  Assert.AreEqual('MethodAddress', mHead.Name);
  Assert.AreEqual('const Name: string', string.Join('|', mHead.Parameters));
  Assert.AreEqual('Pointer', mHead.ResultType);
  Assert.AreEqual('class function TObject.MethodAddress(const Name: string): Pointer',
    TRadStudioDialect.RoutineCaption(mHead, 'TObject.'));
  Assert.IsTrue(TRadStudioDialect.ParseRoutine('procedure Reset', mHead));
  Assert.AreEqual('procedure Reset', TRadStudioDialect.RoutineCaption(mHead, ''), 'ohne Klammern');
  Assert.IsFalse(TRadStudioDialect.ParseRoutine('TProbe = class', mHead), 'kein Routinenkopf');
end;

procedure TLspServerPartsTests.HoverCaptionAsMeasured;
begin
  // Kopfzeilen aus dem Mitschnitt (DelphiLSP, Testunit uMain).
  Assert.AreEqual('function TProbe.Twice(const A: Integer): Integer', TRadStudioDialect.HoverCaption(
    'function Twice(const A: Integer): Integer;', 'method', 'TProbe', '', cProbeFile, ''));
  Assert.AreEqual('function TProbe.Add(A: Integer; B: Integer): Integer', TRadStudioDialect.HoverCaption(
    'function Add(A, B: Integer): Integer; overload;', 'method', 'TProbe', '', cProbeFile, ''), 'Gruppen aufgelöst');
  Assert.AreEqual('constructor TProbe.Create(const AName: string)', TRadStudioDialect.HoverCaption(
    'constructor Create(const AName: string);', 'constructor', 'TProbe', '', cProbeFile, ''));
  Assert.AreEqual('function TPoint2.Sum: Integer', TRadStudioDialect.HoverCaption('function Sum: Integer;',
    'method', 'TPoint2', '', cProbeFile, ''));
  Assert.AreEqual('function TProbe.OldStyle: Integer', TRadStudioDialect.HoverCaption(
    'function OldStyle: Integer; deprecated ''Nicht mehr benutzen'';', 'method', 'TProbe', '', cProbeFile, ''),
    'ohne deprecated');
  Assert.AreEqual('function Helper(const S: string): Integer', TRadStudioDialect.HoverCaption(
    'function Helper(const S: string): Integer;', 'routine', '', '', cProbeFile, ''));
  Assert.AreEqual('function System.SysUtils.IntToStr(Value: Integer): string', TRadStudioDialect.HoverCaption(
    'function IntToStr(Value: Integer): string; overload;', 'routine', '', 'System.SysUtils', 'C:\Rtl\x.pas', ''));
  Assert.AreEqual('function System.SysUtils.Format(const Format: string; const Args: array of const): string',
    TRadStudioDialect.HoverCaption('function Format(const Format: string; const Args: array of const): string; ' +
    'overload;', 'routine', '', 'System.SysUtils', 'C:\Rtl\x.pas', ''));
  Assert.AreEqual('type TProbe = class(TObject)', TRadStudioDialect.HoverCaption('TProbe = class', 'class', '', '',
    cProbeFile, ''), 'Klasse ohne Vorfahr');
  Assert.AreEqual('type System.Classes.TStringList = class(TStrings)', TRadStudioDialect.HoverCaption(
    'TStringList = class(TStrings)', 'class', '', 'System.Classes', 'C:\Rtl\x.pas', ''));
  Assert.AreEqual('var TProbe.FValue: Integer', TRadStudioDialect.HoverCaption('FValue: Integer;', 'field',
    'TProbe', '', cProbeFile, ''));
  Assert.AreEqual('property TProbe.Name: string', TRadStudioDialect.HoverCaption(
    'property Name: string read FName write FName;', 'property', 'TProbe', '', cProbeFile, ''));
  Assert.AreEqual('property TList.Items[Index: Integer]: TObject', TRadStudioDialect.HoverCaption(
    'property Items[Index: Integer]: TObject read GetItem; default;', 'property', 'TList', '', cProbeFile, ''));
  Assert.AreEqual('var P: TProbe', TRadStudioDialect.HoverCaption('P: TProbe;', '', '', '', cProbeFile, ''),
    'lokale Variable');
  Assert.AreEqual('var GCounter: TCount', TRadStudioDialect.HoverCaption('GCounter: TCount;', 'variable', '', '',
    cProbeFile, ''));
  Assert.AreEqual('const cMaxCount = 42', TRadStudioDialect.HoverCaption('cMaxCount = 42;', 'constant', '', '',
    cProbeFile, '42 · $2A'));
  Assert.AreEqual('const uMain.ckGreen = TColorKind(1)', TRadStudioDialect.HoverCaption('ckGreen, ckBlue);',
    'enumMember', 'TColorKind', '', cProbeFile, 'Ord = 1'), 'Aufzählungswert mit Unit');
end;

procedure TLspServerPartsTests.SignatureHelpForIde;
const
  // Wörtlich \r\n und \" (doppelt maskiert wie DelphiLSP).
  cDocumentation =
    '<html>\r\n<head>\r\n<META http-equiv=\"Content-Type\" content=\"text/html\">\r\n' +
    '<link type=\"text/css\" rel=\"Stylesheet\" href=\"HelpInsight.css\">\r\n<title></title>\r\n</head>\r\n' +
    '<body>\r\n<div name=\"main\">\r\n<table width=\"100%\" cellpadding=\"0\" cellspacing=\"0\">\r\n<tr>\r\n' +
    '<td nowrap=\"true\">\r\n<div class=\"maincaption\"></div>\r\n</td>\r\n</tr>\r\n</table>\r\n' +
    '<p>Addiert zwei Ganzzahlen.</p>\r\n<h4>Returns</h4>\r\n<P>\r\n<DL>Summe</DL>\r\n</P>\r\n' +
    '</div>\r\n</body>\r\n</html>\r\n';
var
  mServer: TJSONValue;
  mAnswer: TJSONValue;
begin
  mServer := Parse('{"signatures":[{"label":"function Add(A, B: Integer): Integer",' +
    '"documentation":{"kind":"markdown","value":"**Addiert** zwei Ganzzahlen.\n\n\u2192 Summe"},' +
    '"parameters":[{"label":[13,14]},{"label":[16,17],"documentation":"Zweiter"}]}],' +
    '"activeSignature":0,"activeParameter":1}');
  try
    mAnswer := TRadStudioDialect.SignatureAnswer(mServer);
    try
      Assert.AreEqual('function Add(A: Integer; B: Integer): Integer',
        mAnswer.GetValue<string>('signatures[0].label'), 'Gruppen aufgelöst');
      Assert.AreEqual('html', mAnswer.GetValue<string>('signatures[0].documentation.kind'));
      Assert.AreEqual(cDocumentation, mAnswer.GetValue<string>('signatures[0].documentation.value'));
      Assert.IsTrue(ContainsStr(mAnswer.ToJSON, '<html>\\r\\n<head>\\r\\n<META http-equiv=\\\"Content-Type'),
        'auf der Leitung doppelt maskiert: ' + mAnswer.ToJSON);
      Assert.AreEqual('A: Integer', mAnswer.GetValue<string>('signatures[0].parameters[0].label'));
      Assert.AreEqual('B: Integer', mAnswer.GetValue<string>('signatures[0].parameters[1].label'));
      Assert.AreEqual('xml', mAnswer.GetValue<string>('signatures[0].parameters[0].documentation.kind'));
      Assert.AreEqual('', mAnswer.GetValue<string>('signatures[0].parameters[0].documentation.value'));
      Assert.AreEqual('Zweiter', mAnswer.GetValue<string>('signatures[0].parameters[1].documentation.value'));
      Assert.AreEqual(1, mAnswer.GetValue<Integer>('activeParameter'));
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
  end;
end;

procedure TLspServerPartsTests.SignatureHelpQualifiedWithDefaults;
var
  mServer, mAnswer: TJSONValue;
  mLanguage: TTextLanguage;
begin
  mLanguage := TDpccLocale.Language;
  TDpccLocale.Use(TTextLanguage.German);
  // Wie der Kern sie liefert: label ohne Klasse und Unit, die Herkunft in data.
  mServer := Parse('{"signatures":[' +
    '{"label":"function Add(A, B: Integer): Integer","parameters":[{"label":[13,14]},{"label":[16,17]}],' +
    '"data":{"fits":true,"mismatch":-1,"container":"TProbe"}},' +
    '{"label":"function IntToStr(Value: Integer): string","parameters":[{"label":[18,32]}],' +
    '"data":{"fits":true,"mismatch":-1,"unit":"System.SysUtils"}},' +
    '{"label":"function Teile(const S: string; Index: Integer = 0; const Trenner: string = '','')' +
    ': TArray<string>","parameters":[{"label":[15,30]},{"label":[32,50],"documentation":"Ab hier"},' +
    '{"label":[52,79]}],"data":{"fits":true,"mismatch":-1,"unit":"Werkzeug","container":"TText"}},' +
    '{"label":"procedure Lokal","parameters":[],"data":{"fits":true,"mismatch":-1}}],' +
    '"activeSignature":0,"activeParameter":0}');
  try
    mAnswer := TRadStudioDialect.SignatureAnswer(mServer);
    try
      // Mitschnitt DelphiLSP: "function TProbe.Add(A: Integer; B: Integer): Integer",
      // "function System.SysUtils.IntToStr(Value: Integer): string".
      Assert.AreEqual('function TProbe.Add(A: Integer; B: Integer): Integer',
        mAnswer.GetValue<string>('signatures[0].label'), 'Methode mit Klasse');
      Assert.AreEqual('function System.SysUtils.IntToStr(Value: Integer): string',
        mAnswer.GetValue<string>('signatures[1].label'), 'Routine mit Unit');
      Assert.AreEqual('function Werkzeug.TText.Teile(const S: string; Index: Integer = 0; ' +
        'const Trenner: string = '',''): TArray<string>', mAnswer.GetValue<string>('signatures[2].label'),
        'Methode einer anderen Unit wie im Hover');
      Assert.AreEqual('procedure Lokal', mAnswer.GetValue<string>('signatures[3].label'), 'eigene Unit ohne');
      // Standardwerte wie im Parameter-Hint des Plugins: hinter der Doku, ohne Doku allein.
      Assert.AreEqual('', mAnswer.GetValue<string>('signatures[2].parameters[0].documentation.value'));
      Assert.AreEqual('Ab hier ' + #$00B7 + ' optional, Standard 0',
        mAnswer.GetValue<string>('signatures[2].parameters[1].documentation.value'));
      Assert.AreEqual('optional, Standard '',''',
        mAnswer.GetValue<string>('signatures[2].parameters[2].documentation.value'));
      Assert.AreEqual('xml', mAnswer.GetValue<string>('signatures[2].parameters[2].documentation.kind'));
      Assert.AreEqual('', mAnswer.GetValue<string>('signatures[0].parameters[0].documentation.value'),
        'ohne Standardwert unverändert');
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
    TDpccLocale.Use(mLanguage);
  end;
end;

/// <summary>contents der Antwort im Format der IDE auf den Hover AServerJson.</summary>
function HoverContents(const AServerJson: string): string;
var
  mServer, mAnswer: TJSONValue;
begin
  mServer := Parse(AServerJson);
  try
    mAnswer := TRadStudioDialect.HoverAnswer(mServer);
    try
      Assert.IsTrue(TJSONObject(mAnswer).GetValue('contents') is TJSONString, 'contents als String');
      Assert.IsNull(TJSONObject(mAnswer).GetValue('range'), 'ohne range');
      Assert.IsNull(TJSONObject(mAnswer).GetValue('dpcc'), 'ohne dpcc-Teile');
      Result := mAnswer.GetValue<string>('contents');
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
  end;
end;

procedure TLspServerPartsTests.HoverHtmlAsMeasured;
const
  cHead = '<html>'#13#10'<head>'#13#10'<META http-equiv="Content-Type" content="text/html">'#13#10 +
    '<link type="text/css" rel="Stylesheet" href="HelpInsight.css">'#13#10'<title>';
  cBodyStart = '</title>'#13#10'</head>'#13#10'<body>'#13#10'<div name="main">'#13#10 +
    '<table width="100%" cellpadding="0" cellspacing="0">'#13#10'<tr>'#13#10'<td nowrap="true">'#13#10 +
    '<div class="maincaption">';
  cLink = #13#10#9#9#9#9#9'-'#13#10#9#9'<a class="codelink" href="helpinsight:/filelink:C:\Projekt\uMain.pas?';
  cTableEnd = '</a></div>'#13#10'</td>'#13#10'</tr>'#13#10'</table>'#13#10;
  cTail = '</div>'#13#10'</body>'#13#10'</html>'#13#10;
  cTwice = 'function TProbe.Twice(const A: Integer): Integer';
begin
  // Methode mit Summary, Parameter-Doku und Returns.
  Assert.AreEqual(cHead + cTwice + cBodyStart + cTwice + cLink + '47,1">uMain.pas (47)' + cTableEnd +
    '<p>Verdoppelt A.</p>'#13#10'<h4>Parameters</h4>'#13#10'<P>'#13#10'<DL>'#13#10'<DT><I>A</I></DT>'#13#10 +
    '<DD>Integer</DD>'#13#10'<DD>Eingabewert</DD>'#13#10'</DL>'#13#10'</P>'#13#10'<h4>Returns</h4>'#13#10 +
    '<P>'#13#10'<DL>Das Doppelte</DL>'#13#10'</P>'#13#10 + cTail,
    HoverContents('{"contents":{"kind":"markdown","value":"x"},"dpcc":{"declaration":' +
    '"function Twice(const A: Integer): Integer;","container":"TProbe","documentation":{"sections":[' +
    '{"kind":"summary","runs":[{"kind":"text","text":"Verdoppelt A."}]},' +
    '{"kind":"param","name":"A","runs":[{"kind":"text","text":"Eingabewert"}]},' +
    '{"kind":"returns","runs":[{"kind":"text","text":"Das Doppelte"}]}]},"documentationText":"Verdoppelt A.",' +
    '"kind":"method","file":"' + cProbeFileJson + '","line":46,"character":13}}'), 'Methode');
  // Lokale Variable ohne Doku: kein Block.
  Assert.AreEqual(cHead + 'var P: TProbe' + cBodyStart + 'var P: TProbe' + cLink + '124,1">uMain.pas (124)' +
    cTableEnd + cTail, HoverContents('{"contents":"P: TProbe;","dpcc":{"declaration":"P: TProbe;","file":"' +
    cProbeFileJson + '","line":123,"character":2}}'), 'lokale Variable');
  // Klasse mit Remarks; Parameter ohne Doku bekommen ein leeres DD.
  Assert.AreEqual(cHead + 'type TProbe = class(TObject)' + cBodyStart + 'type TProbe = class(TObject)' + cLink +
    '35,1">uMain.pas (35)' + cTableEnd + '<p>Eine Testklasse.</p>'#13#10'<h4>Remarks</h4>'#13#10'<P>'#13#10 +
    '<DL>Mit Bemerkung.</DL>'#13#10'</P>'#13#10 + cTail, HoverContents('{"contents":"x","dpcc":{' +
    '"declaration":"TProbe = class","documentation":{"sections":[{"kind":"summary","runs":[{"kind":"text",' +
    '"text":"Eine Testklasse."}]},{"kind":"remarks","runs":[{"kind":"text","text":"Mit Bemerkung."}]}]},' +
    '"kind":"class","file":"' + cProbeFileJson + '","line":34,"character":2}}'), 'Klasse');
  Assert.IsTrue(ContainsStr(HoverContents('{"contents":"x","dpcc":{"declaration":' +
    '"function Helper(const S: string): Integer;","kind":"routine","file":"' + cProbeFileJson +
    '","line":116,"character":9}}'), '<h4>Parameters</h4>'#13#10'<P>'#13#10'<DL>'#13#10'<DT><I>S</I></DT>'#13#10 +
    '<DD>string</DD>'#13#10'<DD></DD>'#13#10'</DL>'#13#10'</P>'#13#10'</div>'), 'Parameter auch ohne Doku');
  // Ohne dpcc-Teil: Kopfzeile aus dem Klartext, ohne Verweis.
  Assert.AreEqual(cHead + 'function Twice: Integer' + cBodyStart + 'function Twice: Integer' + '</div>'#13#10 +
    '</td>'#13#10'</tr>'#13#10'</table>'#13#10'<p>Doku mit Code</p>'#13#10 + cTail,
    HoverContents('{"contents":{"kind":"markdown","value":"```pascal\nfunction Twice: Integer;\n```\n---\n' +
    '**Doku** mit `Code`"}}'), 'Rückfall ohne dpcc');
end;

procedure TLspServerPartsTests.KibitzKindByContext;
const
  cText =
    'unit uMain;'#13#10 +                           // 0
    'interface'#13#10 +                             // 1
    'uses'#13#10 +                                  // 2
    '  System.SysUtils, System.Classes;'#13#10 +    // 3
    'implementation'#13#10 +                        // 4
    'procedure Run;'#13#10 +                        // 5
    'begin'#13#10 +                                 // 6
    '  P.Reset;'#13#10 +                            // 7
    '  { uses } P.Paint;'#13#10 +                   // 8
    'end;'#13#10 +                                  // 9
    'end.'#13#10;
begin
  Assert.AreEqual(15, TRadStudioDialect.KibitzKindAt(cText, 3, 2), 'erste Unit der uses-Klausel');
  Assert.AreEqual(15, TRadStudioDialect.KibitzKindAt(cText, 3, 19), 'zweite Unit');
  Assert.AreEqual(15, TRadStudioDialect.KibitzKindAt(cText, 2, 4), 'direkt nach uses');
  Assert.AreEqual(2, TRadStudioDialect.KibitzKindAt(cText, 7, 4), 'nach P.');
  Assert.AreEqual(2, TRadStudioDialect.KibitzKindAt(cText, 7, 6), 'nach P.Re');
  Assert.AreEqual(7, TRadStudioDialect.KibitzKindAt(cText, 7, 2), 'vor P');
  Assert.AreEqual(7, TRadStudioDialect.KibitzKindAt(cText, 8, 11), 'uses im Kommentar zählt nicht');
  Assert.AreEqual(2, TRadStudioDialect.KibitzKindAt(cText, 8, 13), 'nach P. hinter dem Kommentar');
  Assert.AreEqual(7, TRadStudioDialect.KibitzKindAt(cText, 6, 5), 'nach begin');
  Assert.AreEqual(7, TRadStudioDialect.KibitzKindAt(cText, 6, 99), 'Spalte hinter dem Zeilenende');
end;

procedure TLspServerPartsTests.CapabilitiesOnlyWhatServerCan;
var
  mServer: TJSONValue;
  mCaps: TJSONObject;
begin
  mServer := Parse('{"textDocumentSync":{"change":2},"completionProvider":{"triggerCharacters":["."]},' +
    '"hoverProvider":true,"definitionProvider":true,"experimental":{"dpcc":{}}}');
  try
    mCaps := TRadStudioDialect.RadCapabilities(TJSONObject(mServer));
    try
      Assert.AreEqual(1, mCaps.GetValue<Integer>('textDocumentSync'));
      Assert.AreEqual(4, mCaps.GetValue<TJSONArray>('completionProvider.triggerCharacters').Count);
      Assert.IsTrue(mCaps.GetValue<Boolean>('documentSymbolProvider'));
      Assert.IsTrue(mCaps.GetValue<Boolean>('definitionProvider'));
      Assert.IsTrue(mCaps.GetValue<Boolean>('implementationProvider'), 'implementation über definition');
      Assert.IsNull(mCaps.GetValue('declarationProvider'), 'nur was der Server meldet');
      Assert.IsNull(mCaps.GetValue('signatureHelpProvider'));
      Assert.IsNull(mCaps.GetValue('experimental'));
    finally
      mCaps.Free;
    end;
  finally
    mServer.Free;
  end;
end;

const
  cProbeText =
    'unit uMain;'#13#10 +               // 0
    'interface'#13#10 +                 // 1
    'uses'#13#10 +                      // 2
    '  System.Classes;'#13#10 +         // 3
    'implementation'#13#10 +            // 4
    'procedure Run;'#13#10 +            // 5
    'var'#13#10 +                       // 6
    '  P: TProbe;'#13#10 +              // 7
    'begin'#13#10 +                     // 8
    '  P.'#13#10 +                      // 9
    'end;'#13#10 +                      // 10
    'end.'#13#10;

function CompletionRequest(AId, ALine, ACharacter: Integer): string;
begin
  Result := '{"jsonrpc":"2.0","id":' + IntToStr(AId) + ',"method":"textDocument/completion","params":' +
    '{"textDocument":{"uri":"' + cProbeUri + '"},"position":{"line":' + IntToStr(ALine) + ',"character":' +
    IntToStr(ACharacter) + '}}}';
end;

function DataOf(ALine, ACharacter: Integer): string;
begin
  Result := '"data":{"file":"' + cProbeFileJson + '","line":' + IntToStr(ALine) + ',"character":' +
    IntToStr(ACharacter) + '}';
end;

/// <summary>Index der Testunit: Mitglieder von TProbe mit dem Namen in Zeile 20 bis 25.</summary>
function ProbeSymbols: TArray<TIndexSymbol>;
var
  mPrivate, mDestroy: TIndexSymbol;
begin
  mPrivate := Placed(Symbol(TIndexSymbolKind.Field, 'FName', 'FName: string;', 'string', nil), 'TProbe', 20, 4);
  mPrivate.Visibility := TIndexVisibility.Private;
  mDestroy := Placed(Symbol(TIndexSymbolKind.Constructor_, 'Destroy', 'destructor Destroy; override;', '',
    ['override', 'destructor']), 'TProbe', 25, 15);
  mDestroy.IsVirtual := True;
  Result := [mPrivate,
    Placed(Symbol(TIndexSymbolKind.Method, 'Add', 'function Add(A, B: Integer): Integer; overload;', 'Integer',
    ['overload']), 'TProbe', 21, 13),
    Placed(Symbol(TIndexSymbolKind.Method, 'Add', 'function Add(const A, B: string): string; overload;', 'string',
    ['overload']), 'TProbe', 22, 13),
    Placed(Symbol(TIndexSymbolKind.Property_, 'Name', 'property Name: string read FName write FName;', 'string',
    nil), 'TProbe', 23, 13),
    Placed(Symbol(TIndexSymbolKind.Property_, 'OnChange', 'property OnChange: TNotifyEvent read FOnChange write ' +
    'FOnChange;', 'TNotifyEvent', nil), 'TProbe', 24, 13),
    mDestroy];
end;

/// <summary>Hängt die Haken für die Testunit an den Übersetzer.</summary>
procedure AttachProbeIndex(ADialect: TRadStudioDialect);
var
  mSymbols: TArray<TIndexSymbol>;
begin
  mSymbols := ProbeSymbols;
  ADialect.UnitSymbols :=
    function(const AFileName: string; out ASymbols: TArray<TIndexSymbol>): Boolean
    begin
      Result := SameText(AFileName, cProbeFile);
      ASymbols := nil;
      if Result then
      begin
        ASymbols := mSymbols;
      end;
    end;
  ADialect.TypeLookup :=
    function(const ATypeName: string; out ASymbol: TIndexSymbol): Boolean
    begin
      Result := True;
      if SameText(ATypeName, 'TProbe') then
      begin
        ASymbol := Symbol(TIndexSymbolKind.ClassType, 'TProbe', 'TProbe = class', '', nil);
      end
      else if SameText(ATypeName, 'TNotifyEvent') then
      begin
        ASymbol := Symbol(TIndexSymbolKind.TypeAlias, 'TNotifyEvent',
          'TNotifyEvent = procedure(Sender: TObject) of object;', '', nil);
      end
      else
      begin
        Result := False;
      end;
    end;
end;

/// <summary>Eintrag AIndex der Liste in AResponse als "label|kind|detail|DCC_Flags|sortText".</summary>
function ItemText(AResponse: TJSONObject; AIndex: Integer): string;
var
  mItem: TJSONObject;
  mFlags: string;
begin
  mItem := AResponse.GetValue<TJSONArray>('result.items').Items[AIndex] as TJSONObject;
  mFlags := '-';
  if mItem.GetValue('DCC_Flags') <> nil then
  begin
    mFlags := '$' + IntToHex(mItem.GetValue<Int64>('DCC_Flags'), 1);
  end;
  Result := mItem.GetValue<string>('label', '') + '|' + IntToStr(mItem.GetValue<Integer>('kind', 0)) + '|' +
    mItem.GetValue<string>('detail', '') + '|' + mFlags + '|' + mItem.GetValue<string>('sortText', '');
end;

procedure TLspServerPartsTests.CompletionReplayAsMeasured;
var
  mSession: TDialectSession;
  mResponse, mRequest: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    AttachProbeIndex(mSession.Dialect);
    mSession.Open(cProbeUri, cProbeText);
    // Wie gemessen mit Schlüsselwörtern (enableKeyWordCompletion).
    mSession.FromIde('{"jsonrpc":"2.0","method":"workspace/didChangeConfiguration","params":{"settings":' +
      '{"project":"' + cProbeUri + '","enableKeyWordCompletion":true}}}').Free;
    mSession.FromIde(CompletionRequest(10, 9, 4)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":10,"result":{"isIncomplete":true,"items":[' +
      '{"label":"FName","kind":5,"detail":"string","sortText":"00000",' + DataOf(20, 4) + '},' +
      '{"label":"Add","kind":2,"detail":"(A, B: Integer): Integer;","sortText":"00001",' + DataOf(21, 13) + '},' +
      '{"label":"Name","kind":10,"detail":"string","sortText":"00002",' + DataOf(23, 13) + '},' +
      '{"label":"OnChange","kind":10,"detail":"TNotifyEvent","sortText":"00003",' + DataOf(24, 13) + '},' +
      '{"label":"Destroy","kind":4,"detail":";","sortText":"00004",' + DataOf(25, 15) + '},' +
      '{"label":"CPP_ABI_1","kind":2,"detail":"TObject","sortText":"00005","data":{"file":"' + cProbeFileJson +
      '","line":26,"character":4,"unavailable":true}},' +
      '{"label":"Mit uses","kind":7,"sortText":"00006","additionalTextEdits":[{"range":{"start":{"line":3,' +
      '"character":16},"end":{"line":3,"character":16}},"newText":", System.Types"}]},' +
      '{"label":"P","kind":6,"detail":"TProbe","sortText":"00007"},' +
      '{"label":"begin","kind":14,"sortText":"00008"}]}}');
    try
      Assert.IsTrue(mResponse.GetValue<Boolean>('result.isIncomplete'), 'isIncomplete wie vom Server');
      Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kibitzkind'), 'nach P.');
      Assert.AreEqual(9, mResponse.GetValue<TJSONArray>('result.items').Count,
        'ohne nicht geltenden Zweig, mit dem uses-Eintrag (S1), Add zweimal');
      // S1: Der uses-Edit steht im Leerraum vor dem ersten Namen der Liste (" X," vor dem Leerzeichen davor), damit
      // er auch eine Spalte weiter rechts (so fügt die IDE ein) gültig bleibt; hinter dem Namen „+ Unit“.
      Assert.AreEqual('Mit uses', mResponse.GetValue<string>('result.items[6].label'), 'uses-Eintrag');
      Assert.AreEqual('+ System.Types', mResponse.GetValue<string>('result.items[6].detail'), 'Unit sichtbar');
      Assert.AreEqual(3, mResponse.GetValue<Integer>('result.items[6].additionalTextEdits[0].range.start.line'));
      Assert.AreEqual(1, mResponse.GetValue<Integer>(
        'result.items[6].additionalTextEdits[0].range.start.character'), 'vor dem Leerzeichen vor System.Classes');
      Assert.AreEqual(' System.Types,', mResponse.GetValue<string>(
        'result.items[6].additionalTextEdits[0].newText'), 'vor System.Classes');
      Assert.AreEqual('FName|5|: string;|$113|0', ItemText(mResponse, 0), 'Feld, private');
      Assert.AreEqual('Add|2|(A: Integer; B: Integer): Integer;|$4000035|1', ItemText(mResponse, 1),
        'erste Überladung');
      Assert.AreEqual('Add|2|(const A: string; const B: string): string;|$4000035|2', ItemText(mResponse, 2),
        'zweite Überladung');
      Assert.AreEqual('Name|10|: string;|$4018|3', ItemText(mResponse, 3), 'Property');
      Assert.AreEqual('OnChange|23|: TNotifyEvent;|$14038|4', ItemText(mResponse, 4), 'Ereignis');
      Assert.AreEqual('Destroy|2|;|$40234|5', ItemText(mResponse, 5), 'Destruktor');
      Assert.AreEqual('P|6|: TProbe;|$E3|7', ItemText(mResponse, 7), 'lokale Variable eines Klassentyps');
      Assert.AreEqual('begin|14||$0|k000', ItemText(mResponse, 8), 'Schlüsselwort hinten');
      Assert.IsNull(mResponse.FindValue('result.items[1].data'), 'kein data');
    finally
      mResponse.Free;
    end;
    // resolve wie die IDE: kind als Zeichenkette, ohne data; zurück kommt der Eintrag der Liste.
    mRequest := mSession.FromIde('{"jsonrpc":"2.0","id":11,"method":"completionItem/resolve","params":' +
      '{"label":"Add","kind":"2","detail":"(const A: string; const B: string): string;","DCC_Flags":67108917,' +
      '"sortText":"2","insertTextFormat":"1"}}');
    try
      Assert.AreEqual(21, mRequest.GetValue<Integer>('params.data.line'), 'Eintrag des Servers eingesetzt');
    finally
      mRequest.Free;
    end;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":11,"result":{"label":"Add","kind":2,' +
      '"detail":"(A, B: Integer): Integer;","documentation":{"kind":"markdown","value":"Doku"}}}');
    try
      Assert.AreEqual('Add', mResponse.GetValue<string>('result.label'));
      Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kind'));
      Assert.AreEqual('(const A: string; const B: string): string;', mResponse.GetValue<string>('result.detail'),
        'derselbe Eintrag wie in der Liste');
      Assert.AreEqual(Int64($4000035), mResponse.GetValue<Int64>('result.DCC_Flags'), 'DCC_Flags der Liste');
      Assert.AreEqual('2', mResponse.GetValue<string>('result.sortText'));
      Assert.IsNull(mResponse.FindValue('result.documentation'), 'ohne documentation');
    finally
      mResponse.Free;
    end;
    // Ein Eintrag, der nicht (mehr) aus der letzten Liste stammt (gemessen: der IDE-Mitschnitt fragt auch nach
    // weiteren Listen): der Eintrag, wie die IDE ihn schickte, samt DCC_Flags, kind als Zahl.
    mSession.FromIde('{"jsonrpc":"2.0","id":12,"method":"completionItem/resolve","params":' +
      '{"label":"Twice","kind":"2","detail":"(const A: Integer): Integer;","DCC_Flags":53,"sortText":"04"}}').Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":12,"result":{"label":"Twice","kind":2,' +
      '"detail":"(const A: Integer): Integer;"}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kind'), 'kind als Zahl');
      Assert.AreEqual(Int64(53), mResponse.GetValue<Int64>('result.DCC_Flags'), 'DCC_Flags aus dem Eintrag der IDE');
      Assert.AreEqual('04', mResponse.GetValue<string>('result.sortText'));
      Assert.IsNull(mResponse.FindValue('result.documentation'), 'ohne documentation');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionSortTextAndKibitz;
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
  mItems: string;
  mIndex: Integer;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    mItems := '';
    for mIndex := 0 to 16 do
    begin
      if mItems <> '' then
      begin
        mItems := mItems + ',';
      end;
      mItems := mItems + '{"label":"c' + IntToStr(mIndex) + '","kind":21,"detail":";"}';
    end;
    mSession.FromIde(CompletionRequest(20, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":20,"result":{"isIncomplete":false,"items":[' + mItems +
      ']}}');
    try
      Assert.AreEqual(7, mResponse.GetValue<Integer>('result.kibitzkind'), 'Bezeichner ohne Punkt');
      Assert.IsFalse(mResponse.GetValue<Boolean>('result.isIncomplete'));
      Assert.AreEqual('00', mResponse.GetValue<string>('result.items[0].sortText'), '17 Einträge: zwei Stellen');
      Assert.AreEqual('0A', mResponse.GetValue<string>('result.items[10].sortText'), 'hexadezimal, groß');
      Assert.AreEqual('10', mResponse.GetValue<string>('result.items[16].sortText'));
    finally
      mResponse.Free;
    end;
    mSession.FromIde(CompletionRequest(21, 3, 2)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":21,"result":{"isIncomplete":false,"items":[' +
      '{"label":"System.SysUtils","kind":9}]}}');
    try
      Assert.AreEqual(15, mResponse.GetValue<Integer>('result.kibitzkind'), 'uses-Klausel');
      Assert.AreEqual('System.SysUtils|17|;|$4026|0', ItemText(mResponse, 0), 'Unit');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.LocationsAsSingleObject;
const
  cRange = '"range":{"start":{"line":7,"character":2},"end":{"line":7,"character":3}}';
var
  mSession: TDialectSession;
  mResponse, mRequest: TJSONObject;
  mPosition: string;
begin
  mPosition := '"params":{"textDocument":{"uri":"' + cProbeUri + '"},"position":{"line":9,"character":2}}}';
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    mSession.FromIde('{"jsonrpc":"2.0","id":12,"method":"textDocument/definition",' + mPosition).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":12,"result":[{"uri":"file:///c%3A/projekt/umain.pas",' +
      cRange + '},{"uri":"file:///c%3A/andere/uandere.pas",' + cRange + '}]}');
    try
      Assert.IsTrue(mResponse.GetValue('result') is TJSONObject, 'ein Location-Objekt: ' + mResponse.ToJSON);
      Assert.AreEqual(cProbeUri, mResponse.GetValue<string>('result.uri'), 'Schreibweise der IDE');
      Assert.AreEqual(7, mResponse.GetValue<Integer>('result.range.start.line'));
    finally
      mResponse.Free;
    end;
    // implementation geht als definition an den Server und kommt als implementation zurück.
    mRequest := mSession.FromIde('{"jsonrpc":"2.0","id":13,"method":"textDocument/implementation",' + mPosition);
    try
      Assert.AreEqual('textDocument/definition', mRequest.GetValue<string>('method'), 'wie definition');
    finally
      mRequest.Free;
    end;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":13,"result":[]}');
    try
      Assert.IsTrue(mResponse.GetValue('result') is TJSONNull, 'leere Liste als null');
    finally
      mResponse.Free;
    end;
    mSession.FromIde('{"jsonrpc":"2.0","id":14,"method":"textDocument/declaration",' + mPosition).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":14,"result":[{"targetUri":' +
      '"file:///c%3A/andere/uandere.pas","targetRange":{"start":{"line":3,"character":0},"end":{"line":5,' +
      '"character":0}},"targetSelectionRange":{"start":{"line":4,"character":2},"end":{"line":4,"character":8}}}]}');
    try
      Assert.AreEqual('file:///c%3A/andere/uandere.pas', mResponse.GetValue<string>('result.uri'),
        'nicht geöffnet: unverändert');
      Assert.AreEqual(4, mResponse.GetValue<Integer>('result.range.start.line'), 'LocationLink: Ziel des Namens');
    finally
      mResponse.Free;
    end;
    mSession.FromIde('{"jsonrpc":"2.0","id":15,"method":"textDocument/typeDefinition",' + mPosition).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":15,"result":null}');
    try
      Assert.IsTrue(mResponse.GetValue('result') is TJSONNull, 'null bleibt null');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.StandardClientUnchanged;
const
  cAnswer = '{"jsonrpc":"2.0","id":10,"result":{"isIncomplete":false,"items":[{"label":"Add","kind":2,' +
    '"detail":"(A, B: Integer): Integer;","sortText":"00000"}]}}';
var
  mSession: TDialectSession;
  mResponse, mRequest, mExpected: TJSONObject;
begin
  mSession := TDialectSession.Create('Testclient');
  try
    Assert.IsFalse(mSession.Dialect.Active, 'kein Dialekt');
    mSession.Open(cProbeUri, cProbeText);
    mSession.FromIde(CompletionRequest(10, 9, 4)).Free;
    mResponse := mSession.FromServer(cAnswer);
    mExpected := ParseObject(cAnswer);
    try
      Assert.AreEqual(mExpected.ToJSON, mResponse.ToJSON, 'unverändert');
    finally
      mExpected.Free;
      mResponse.Free;
    end;
    mRequest := mSession.FromIde('{"jsonrpc":"2.0","id":11,"method":"textDocument/implementation","params":{}}');
    try
      Assert.AreEqual('textDocument/implementation', mRequest.GetValue<string>('method'), 'unverändert');
    finally
      mRequest.Free;
    end;
  finally
    mSession.Free;
  end;
end;

const
  cUnit =
    'unit uProbe;'#13#10 +                                   // 0
    ''#13#10 +                                               // 1
    'interface'#13#10 +                                      // 2
    ''#13#10 +                                               // 3
    'type'#13#10 +                                           // 4
    '  TProbe = class'#13#10 +                               // 5
    '  public'#13#10 +                                       // 6
    '    FValue, FOther: Integer;'#13#10 +                   // 7
    '    function Twice(const A: Integer): Integer;'#13#10 + // 8
    '    procedure Reset;'#13#10 +                           // 9
    '    constructor Create;'#13#10 +                        // 10
    '    property Value: Integer read FValue;'#13#10 +       // 11
    '  end;'#13#10 +                                         // 12
    '  TPunkt = record'#13#10 +                              // 13
    '    X: Integer;'#13#10 +                                // 14
    '  end;'#13#10 +                                         // 15
    '  TFarbe = (Rot, Gruen);'#13#10 +                       // 16
    ''#13#10 +                                               // 17
    'procedure Run;'#13#10 +                                 // 18
    ''#13#10 +                                               // 19
    'implementation'#13#10 +                                 // 20
    ''#13#10 +                                               // 21
    'function TProbe.Twice(const A: Integer): Integer;'#13#10 + // 22
    'begin'#13#10 +                                          // 23
    '  Result := A * 2;'#13#10 +                             // 24
    'end;'#13#10 +                                           // 25
    ''#13#10 +                                               // 26
    'procedure TProbe.Reset;'#13#10 +                        // 27
    'begin'#13#10 +                                          // 28
    'end;'#13#10 +                                           // 29
    ''#13#10 +                                               // 30
    'constructor TProbe.Create;'#13#10 +                     // 31
    'begin'#13#10 +                                          // 32
    'end;'#13#10 +                                           // 33
    ''#13#10 +                                               // 34
    'procedure Run;'#13#10 +                                 // 35
    'begin'#13#10 +                                          // 36
    'end;'#13#10 +                                           // 37
    ''#13#10 +                                               // 38
    'end.'#13#10;

function RangeText(AValue: TJSONValue; const APath: string): string;
begin
  Result := Format('%d:%d-%d:%d', [AValue.GetValue<Integer>(APath + '.start.line'),
    AValue.GetValue<Integer>(APath + '.start.character'), AValue.GetValue<Integer>(APath + '.end.line'),
    AValue.GetValue<Integer>(APath + '.end.character')]);
end;

procedure TLspServerPartsTests.DocumentSymbolTree;
var
  mTree: TSyntaxTree;
  mSymbols: TJSONArray;
  mInterface, mImplementation, mClass: TJSONValue;
begin
  mTree := TPascalParser.Parse(cUnit);
  try
    mSymbols := TLspDocumentSymbols.Build(mTree, cUnit);
  finally
    mTree.Free;
  end;
  try
    Assert.AreEqual(2, mSymbols.Count, 'zwei Abschnitte');
    mInterface := mSymbols.Items[0];
    Assert.AreEqual('interface', mInterface.GetValue<string>('name'));
    Assert.AreEqual(2, mInterface.GetValue<Integer>('kind'));
    Assert.AreEqual('section', mInterface.GetValue<string>('detail'));
    Assert.AreEqual('2:0-18:13', RangeText(mInterface, 'range'), 'bis zur letzten Deklaration');
    mClass := mInterface.GetValue<TJSONArray>('children').Items[0];
    Assert.AreEqual('TProbe', mClass.GetValue<string>('name'));
    Assert.AreEqual(5, mClass.GetValue<Integer>('kind'));
    Assert.AreEqual('5:11-12:5', RangeText(mClass, 'range'), 'vom Wort class bis end');
    Assert.AreEqual('FValue: Integer', mClass.GetValue<string>('children[0].name'));
    Assert.AreEqual(8, mClass.GetValue<Integer>('children[0].kind'));
    Assert.AreEqual('7:4-7:10', RangeText(mClass, 'children[0].range'), 'nur der Name');
    Assert.AreEqual('FOther: Integer', mClass.GetValue<string>('children[1].name'), 'zweiter Name einzeln');
    Assert.AreEqual('Twice(const A: Integer): Integer', mClass.GetValue<string>('children[2].name'));
    Assert.AreEqual('declaration', mClass.GetValue<string>('children[2].detail'));
    Assert.AreEqual(6, mClass.GetValue<Integer>('children[2].kind'));
    Assert.AreEqual('8:13-8:45', RangeText(mClass, 'children[2].range'), 'Name bis Ergebnistyp');
    Assert.AreEqual('Reset', mClass.GetValue<string>('children[3].name'));
    Assert.AreEqual('9:14-9:19', RangeText(mClass, 'children[3].range'));
    Assert.AreEqual(6, mClass.GetValue<Integer>('children[4].kind'), 'Konstruktor wie Methode');
    Assert.AreEqual('Value: Integer', mClass.GetValue<string>('children[5].name'));
    Assert.AreEqual(7, mClass.GetValue<Integer>('children[5].kind'), 'Property');
    Assert.AreEqual('read FValue', mClass.GetValue<string>('children[5].detail'), 'Zugriff der Property');
    Assert.AreEqual('TPunkt', mInterface.GetValue<string>('children[1].name'));
    Assert.AreEqual(23, mInterface.GetValue<Integer>('children[1].kind'), 'Record');
    Assert.AreEqual('X: Integer', mInterface.GetValue<string>('children[1].children[0].name'));
    Assert.AreEqual(23, mInterface.GetValue<Integer>('children[2].kind'), 'Aufzählung');
    Assert.AreEqual('Run', mInterface.GetValue<string>('children[3].name'));
    Assert.AreEqual('18:10-18:13', RangeText(mInterface, 'children[3].range'));
    mImplementation := mSymbols.Items[1];
    Assert.AreEqual('implementation', mImplementation.GetValue<string>('name'));
    Assert.AreEqual('20:0-39:3', RangeText(mImplementation, 'range'), 'bis end. am Ende der Unit');
    Assert.AreEqual('TProbe.Twice(const A: Integer): Integer',
      mImplementation.GetValue<string>('children[0].name'));
    Assert.AreEqual('implementation', mImplementation.GetValue<string>('children[0].detail'));
    Assert.AreEqual('22:0-25:3', RangeText(mImplementation, 'children[0].range'), 'Schlüsselwort bis end');
    Assert.AreEqual('TProbe.Reset', mImplementation.GetValue<string>('children[1].name'));
    Assert.AreEqual('Run', mImplementation.GetValue<string>('children[3].name'));
    Assert.AreEqual(0, mImplementation.GetValue<TJSONArray>('children[3].children').Count, 'Blatt mit children');
  finally
    mSymbols.Free;
  end;
end;

procedure TLspServerPartsTests.DocumentSymbolUses;
const
  cUsesUnit =
    'unit uUses;'#13#10 +                           // 0
    'interface'#13#10 +                             // 1
    'uses'#13#10 +                                  // 2
    '  System.SysUtils, System.Classes;'#13#10 +    // 3
    'type'#13#10 +                                  // 4
    '  TZahl = Integer;'#13#10 +                    // 5
    'implementation'#13#10 +                        // 6
    'uses'#13#10 +                                  // 7
    '  uHilfe in ''uHilfe.pas'';'#13#10 +           // 8
    'initialization'#13#10 +                        // 9
    'end.'#13#10;
var
  mTree: TSyntaxTree;
  mSymbols: TJSONArray;
  mUses: TJSONValue;
begin
  mTree := TPascalParser.Parse(cUsesUnit);
  try
    mSymbols := TLspDocumentSymbols.Build(mTree, cUsesUnit);
  finally
    mTree.Free;
  end;
  try
    Assert.AreEqual(2, mSymbols.Count, 'zwei Abschnitte');
    mUses := mSymbols.Items[0].GetValue<TJSONArray>('children').Items[0];
    Assert.AreEqual('uses', mUses.GetValue<string>('name'), 'uses vorn im interface');
    Assert.AreEqual('section', mUses.GetValue<string>('detail'));
    Assert.AreEqual(2, mUses.GetValue<Integer>('kind'));
    Assert.AreEqual('2:0-3:33', RangeText(mUses, 'range'), 'vom Wort uses bis zum Ende der letzten Unit');
    Assert.AreEqual(2, mUses.GetValue<TJSONArray>('children').Count);
    Assert.AreEqual('System.SysUtils', mUses.GetValue<string>('children[0].name'));
    Assert.AreEqual(1, mUses.GetValue<Integer>('children[0].kind'), 'Unit als File');
    Assert.AreEqual('', mUses.GetValue<string>('children[0].detail'));
    Assert.AreEqual('3:2-3:17', RangeText(mUses, 'children[0].range'), 'nur der Name');
    Assert.AreEqual('System.Classes', mUses.GetValue<string>('children[1].name'));
    Assert.AreEqual('3:19-3:33', RangeText(mUses, 'children[1].range'));
    Assert.AreEqual('TZahl', mSymbols.Items[0].GetValue<string>('children[1].name'));
    Assert.AreEqual(23, mSymbols.Items[0].GetValue<Integer>('children[1].kind'), 'Alias wie DelphiLSP');
    mUses := mSymbols.Items[1].GetValue<TJSONArray>('children').Items[0];
    Assert.AreEqual('uses', mUses.GetValue<string>('name'), 'uses im implementation-Teil');
    Assert.AreEqual('7:0-8:8', RangeText(mUses, 'range'));
    Assert.AreEqual('uHilfe', mUses.GetValue<string>('children[0].name'));
    Assert.AreEqual('8:2-8:8', RangeText(mUses, 'children[0].range'), 'ohne in ''Datei''');
  finally
    mSymbols.Free;
  end;
end;

procedure TLspServerPartsTests.DocumentSymbolStandardTree;
var
  mTree: TSyntaxTree;
  mSymbols: TJSONArray;
  mInterface, mImplementation, mClass: TJSONValue;

  function Place(AValue: TJSONValue; const APath: string): Int64;
  begin
    Result := Int64(AValue.GetValue<Integer>(APath + '.line')) * 100000 +
      AValue.GetValue<Integer>(APath + '.character');
  end;

  procedure CheckSelections(AList: TJSONArray);
  var
    mItem: TJSONValue;
    mName: string;
  begin
    for mItem in AList do
    begin
      mName := mItem.GetValue<string>('name');
      Assert.AreNotEqual('', mName, 'Name nie leer');
      Assert.IsTrue((Place(mItem, 'selectionRange.start') >= Place(mItem, 'range.start')) and
        (Place(mItem, 'selectionRange.end') <= Place(mItem, 'range.end')) and
        (Place(mItem, 'selectionRange.start') <= Place(mItem, 'selectionRange.end')),
        'selectionRange in range: ' + mName);
      CheckSelections(mItem.GetValue<TJSONArray>('children'));
    end;
  end;

begin
  mTree := TPascalParser.Parse(cUnit);
  try
    mSymbols := TLspDocumentSymbols.BuildStandard(mTree, cUnit);
  finally
    mTree.Free;
  end;
  try
    Assert.AreEqual(2, mSymbols.Count, 'zwei Abschnitte');
    CheckSelections(mSymbols);
    mInterface := mSymbols.Items[0];
    Assert.AreEqual('interface', mInterface.GetValue<string>('name'));
    Assert.AreEqual('', mInterface.GetValue<string>('detail'), 'kein detail "section"');
    Assert.AreEqual('2:0-18:13', RangeText(mInterface, 'range'));
    Assert.AreEqual('2:0-2:9', RangeText(mInterface, 'selectionRange'), 'das Wort interface');
    mClass := mInterface.GetValue<TJSONArray>('children').Items[0];
    Assert.AreEqual('TProbe', mClass.GetValue<string>('name'));
    Assert.AreEqual(5, mClass.GetValue<Integer>('kind'));
    Assert.AreEqual('5:2-12:5', RangeText(mClass, 'range'), 'vom Namen bis end');
    Assert.AreEqual('5:2-5:8', RangeText(mClass, 'selectionRange'), 'der Name');
    Assert.AreEqual('FValue', mClass.GetValue<string>('children[0].name'), 'Feld nur mit Namen');
    Assert.AreEqual('Integer', mClass.GetValue<string>('children[0].detail'), 'Typ in detail');
    Assert.AreEqual(8, mClass.GetValue<Integer>('children[0].kind'));
    Assert.AreEqual('FOther', mClass.GetValue<string>('children[1].name'));
    Assert.AreEqual('Twice', mClass.GetValue<string>('children[2].name'), 'Methode ohne Signatur');
    Assert.AreEqual('(const A: Integer): Integer', mClass.GetValue<string>('children[2].detail'));
    Assert.AreEqual(6, mClass.GetValue<Integer>('children[2].kind'));
    Assert.AreEqual('8:13-8:18', RangeText(mClass, 'children[2].selectionRange'), 'der Name');
    Assert.AreEqual('Reset', mClass.GetValue<string>('children[3].name'));
    Assert.AreEqual('', mClass.GetValue<string>('children[3].detail'), 'ohne Parameter kein detail');
    Assert.AreEqual('Create', mClass.GetValue<string>('children[4].name'));
    Assert.AreEqual(9, mClass.GetValue<Integer>('children[4].kind'), 'Konstruktor');
    Assert.AreEqual('Value', mClass.GetValue<string>('children[5].name'));
    Assert.AreEqual('Integer', mClass.GetValue<string>('children[5].detail'), 'Typ der Property');
    Assert.AreEqual(23, mInterface.GetValue<Integer>('children[1].kind'), 'Record');
    Assert.AreEqual('13:2-13:8', RangeText(mInterface, 'children[1].selectionRange'));
    Assert.AreEqual('X', mInterface.GetValue<string>('children[1].children[0].name'));
    Assert.AreEqual('TFarbe', mInterface.GetValue<string>('children[2].name'));
    Assert.AreEqual(10, mInterface.GetValue<Integer>('children[2].kind'), 'Aufzählung');
    Assert.AreEqual('16:2-16:8', RangeText(mInterface, 'children[2].selectionRange'));
    Assert.AreEqual('Run', mInterface.GetValue<string>('children[3].name'));
    Assert.AreEqual(12, mInterface.GetValue<Integer>('children[3].kind'), 'freie Routine');
    Assert.AreEqual('18:10-18:13', RangeText(mInterface, 'children[3].selectionRange'));
    mImplementation := mSymbols.Items[1];
    Assert.AreEqual('20:0-20:14', RangeText(mImplementation, 'selectionRange'), 'das Wort implementation');
    Assert.AreEqual('TProbe.Twice', mImplementation.GetValue<string>('children[0].name'));
    Assert.AreEqual('(const A: Integer): Integer', mImplementation.GetValue<string>('children[0].detail'));
    Assert.AreEqual(6, mImplementation.GetValue<Integer>('children[0].kind'), 'Rumpf einer Methode');
    Assert.AreEqual('22:0-25:3', RangeText(mImplementation, 'children[0].range'), 'Schlüsselwort bis end');
    Assert.AreEqual('22:9-22:21', RangeText(mImplementation, 'children[0].selectionRange'), 'TProbe.Twice');
    Assert.AreEqual(9, mImplementation.GetValue<Integer>('children[2].kind'), 'Rumpf des Konstruktors');
    Assert.AreEqual('Run', mImplementation.GetValue<string>('children[3].name'));
    Assert.AreEqual(12, mImplementation.GetValue<Integer>('children[3].kind'));
    Assert.AreEqual('35:10-35:13', RangeText(mImplementation, 'children[3].selectionRange'));
  finally
    mSymbols.Free;
  end;
end;

procedure TLspServerPartsTests.DocumentSymbolStandardFlat;
const
  cUri = 'file:///D:/Probe/uProbe.pas';
var
  mTree: TSyntaxTree;
  mSymbols, mFlat: TJSONArray;
  mItem: TJSONValue;
  mFields: Integer;
begin
  mTree := TPascalParser.Parse(cUnit);
  try
    mSymbols := TLspDocumentSymbols.BuildStandard(mTree, cUnit);
  finally
    mTree.Free;
  end;
  try
    mFlat := TLspDocumentSymbols.Flatten(mSymbols, cUri);
  finally
    mSymbols.Free;
  end;
  try
    Assert.AreEqual(17, mFlat.Count, 'alle Knoten des Baums');
    Assert.AreEqual('interface', mFlat.Items[0].GetValue<string>('name'));
    Assert.IsNull(TJSONObject(mFlat.Items[0]).GetValue('containerName'), 'oberste Ebene ohne containerName');
    Assert.AreEqual('TProbe', mFlat.Items[1].GetValue<string>('name'));
    Assert.AreEqual('interface', mFlat.Items[1].GetValue<string>('containerName'));
    Assert.AreEqual(cUri, mFlat.Items[1].GetValue<string>('location.uri'), 'URI der Anfrage');
    Assert.AreEqual('5:2-12:5', RangeText(mFlat.Items[1], 'location.range'));
    Assert.AreEqual('FValue', mFlat.Items[2].GetValue<string>('name'));
    Assert.AreEqual('TProbe', mFlat.Items[2].GetValue<string>('containerName'));
    mFields := 0;
    for mItem in mFlat do
    begin
      Assert.IsNull(TJSONObject(mItem).GetValue('children'), 'flach: ohne children');
      if mItem.GetValue<Integer>('kind') = 8 then
      begin
        Inc(mFields);
      end;
    end;
    Assert.AreEqual(3, mFields, 'FValue, FOther und X');
  finally
    mFlat.Free;
  end;
end;

procedure TLspServerPartsTests.DocumentSymbolSupportFromInitialize;
var
  mParams: TJSONObject;
  mCaps: TClientCaps;
begin
  mParams := TJSONObject.ParseJSONValue('{"clientInfo":{"name":"Visual Studio Code"},"capabilities":' +
    '{"textDocument":{"documentSymbol":{"hierarchicalDocumentSymbolSupport":true}}}}') as TJSONObject;
  try
    mCaps := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
  Assert.IsTrue(mCaps.Profile = TClientProfile.Generic, 'VS Code: Generic');
  Assert.IsTrue(mCaps.HierarchicalSymbols, 'gemeldet');
  Assert.IsFalse(mCaps.Legacy, 'Generic bekommt die Standardform');
  Assert.IsFalse(Default(TClientCaps).HierarchicalSymbols, 'ohne Angabe nicht');
  Assert.IsTrue(TClientCaps.ForProfile(TClientProfile.DpccPlugin).Legacy, 'Plugin behält die DelphiLSP-Form');
end;

procedure TLspServerPartsTests.SignatureSupportFromInitialize;

  function CapsOf(const ASignatureInformation: string): TClientCaps;
  var
    mParams: TJSONObject;
  begin
    mParams := TJSONObject.ParseJSONValue('{"clientInfo":{"name":"Visual Studio Code"},"capabilities":' +
      '{"textDocument":{"signatureHelp":{"signatureInformation":' + ASignatureInformation + '}}}}') as TJSONObject;
    try
      Result := TClientCaps.FromInitialize(mParams);
    finally
      mParams.Free;
    end;
  end;

var
  mCaps: TClientCaps;
begin
  mCaps := CapsOf('{"documentationFormat":["markdown","plaintext"],"parameterInformation":' +
    '{"labelOffsetSupport":true}}');
  Assert.IsTrue(mCaps.SignatureLabelOffsets, 'labelOffsetSupport gemeldet');
  Assert.IsTrue(mCaps.SignatureMarkdown, 'markdown genannt');
  mCaps := CapsOf('{"documentationFormat":["plaintext"],"parameterInformation":{"labelOffsetSupport":"true"}}');
  Assert.IsFalse(mCaps.SignatureLabelOffsets, 'nur ein Wahrheitswert zählt');
  Assert.IsFalse(mCaps.SignatureMarkdown, 'nur plaintext');
  mCaps := CapsOf('{}');
  Assert.IsFalse(mCaps.SignatureLabelOffsets, 'ohne Angabe nicht');
  Assert.IsFalse(mCaps.SignatureMarkdown, 'ohne Angabe nicht');
end;

procedure TLspServerPartsTests.CompletionSupportFromInitialize;

  function CapsOf(const ACompletionItem: string): TClientCaps;
  var
    mParams: TJSONObject;
  begin
    mParams := TJSONObject.ParseJSONValue('{"clientInfo":{"name":"Visual Studio Code"},"capabilities":' +
      '{"textDocument":{"completion":{"completionItem":' + ACompletionItem + '}}}}') as TJSONObject;
    try
      Result := TClientCaps.FromInitialize(mParams);
    finally
      mParams.Free;
    end;
  end;

var
  mCaps: TClientCaps;
begin
  mCaps := CapsOf('{"labelDetailsSupport":true,"insertReplaceSupport":true}');
  Assert.IsTrue(mCaps.CompletionLabelDetails, 'labelDetailsSupport gemeldet');
  Assert.IsTrue(mCaps.CompletionInsertReplace, 'insertReplaceSupport gemeldet');
  mCaps := CapsOf('{"labelDetailsSupport":"true","insertReplaceSupport":1}');
  Assert.IsFalse(mCaps.CompletionLabelDetails, 'nur ein Wahrheitswert zählt');
  Assert.IsFalse(mCaps.CompletionInsertReplace, 'nur ein Wahrheitswert zählt');
  mCaps := CapsOf('{}');
  Assert.IsFalse(mCaps.CompletionLabelDetails, 'ohne Angabe nicht');
  Assert.IsFalse(mCaps.CompletionInsertReplace, 'ohne Angabe nicht');
end;

procedure TLspServerPartsTests.DocumentSymbolOfProgram;
const
  cProgram = 'program Demo;'#13#10'uses SysUtils;'#13#10'var Zahl: Integer;'#13#10 +
    'procedure Tu;'#13#10'begin'#13#10'end;'#13#10'begin'#13#10'  Tu;'#13#10'end.'#13#10;
var
  mTree: TSyntaxTree;
  mSymbols: TJSONArray;
begin
  mTree := TPascalParser.Parse(cProgram);
  try
    mSymbols := TLspDocumentSymbols.Build(mTree, cProgram);
  finally
    mTree.Free;
  end;
  try
    Assert.AreEqual(2, mSymbols.Count, 'Variable und Routine ohne Abschnitt');
    Assert.AreEqual('Zahl: Integer', mSymbols.Items[0].GetValue<string>('name'));
    Assert.AreEqual(13, mSymbols.Items[0].GetValue<Integer>('kind'));
    Assert.AreEqual('Tu', mSymbols.Items[1].GetValue<string>('name'));
    Assert.AreEqual('implementation', mSymbols.Items[1].GetValue<string>('detail'));
  finally
    mSymbols.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionUsesKeepsNameEdits;
const
  // Wie TCompletionUses: ersetzt wird der ganze getippte Name in Zeile 3 der Testunit.
  cEdit = '"textEdit":{"range":{"start":{"line":3,"character":2},"end":{"line":3,"character":16}},"newText":"';
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    mSession.FromIde(CompletionRequest(30, 3, 2)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":30,"result":{"isIncomplete":true,"items":[' +
      '{"label":"Data.DB","kind":9,"detail":"$(BDS)\\source\\data\\Data.DB.pas",' + cEdit + 'Data.DB"},' +
      '"sortText":"00000","data":{"usesGroup":"rtl","usesFilter":"Data.DB","usesTypes":[],"usesTypeCount":0}},' +
      '{"label":"System.Types","kind":9,' + cEdit + 'System.Types"},"sortText":"00001"},' +
      '{"label":"Vorlage","kind":9,' + cEdit + 'Vorlage;"},"sortText":"00002"},' +
      '{"label":"Mit Befehl","kind":9,' + cEdit + 'Mit Befehl"},"command":{"title":"x","command":"dpcc.x",' +
      '"arguments":[]},"sortText":"00003"}]}}');
    try
      Assert.AreEqual(15, mResponse.GetValue<Integer>('result.kibitzkind'), 'uses-Klausel');
      Assert.IsTrue(mResponse.GetValue<Boolean>('result.isIncomplete'), 'gekürzte Liste bleibt unvollständig');
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count,
        'Units mit dem Namen als textEdit; anderer Text und Befehl weg');
      Assert.AreEqual('Data.DB|17|;|$4026|0', ItemText(mResponse, 0), 'Unit wie DelphiLSP');
      Assert.AreEqual('System.Types|17|;|$4026|1', ItemText(mResponse, 1));
      Assert.IsNull(mResponse.FindValue('result.items[0].textEdit'), 'ohne textEdit');
    finally
      mResponse.Free;
    end;
    // Bezeichnerliste: Ein textEdit fällt weiter weg, auch mit dem Namen.
    mSession.FromIde(CompletionRequest(31, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":31,"result":{"isIncomplete":false,"items":[' +
      '{"label":"Wert","kind":6,"detail":"Integer",' + cEdit + 'Wert"}},{"label":"P","kind":6,"detail":"TProbe"}]}}');
    try
      Assert.AreEqual(7, mResponse.GetValue<Integer>('result.kibitzkind'));
      Assert.AreEqual(1, mResponse.GetValue<TJSONArray>('result.items').Count, 'nur P');
      Assert.AreEqual('P', mResponse.GetValue<string>('result.items[0].label'));
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionUsesAfterNamespaceNamesTheRest;
const
  cText =
    'unit uMain;'#13#10 +
    'interface'#13#10 +
    'uses'#13#10 +
    '  System.Classes, System.Sy'#13#10 +
    'implementation'#13#10 +
    'end.'#13#10;
  cItems = '[{"label":"System.SysUtils","kind":9,"sortText":"0"},' +
    '{"label":"System.Generics.Collections","kind":9,"sortText":"1"},' +
    '{"label":"Winapi.Windows","kind":9,"sortText":"2"},' +
    '{"label":"system.sysutils","kind":9,"sortText":"3"},' +
    '{"label":"System","kind":9,"sortText":"4"}]';
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cText);
    // Cursor hinter "System.Sy" (Zeile 3, Spalte 27).
    mSession.FromIde(CompletionRequest(40, 3, 27)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":40,"result":{"isIncomplete":false,"items":' + cItems +
      '}}');
    try
      Assert.AreEqual(15, mResponse.GetValue<Integer>('result.kibitzkind'));
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count, 'Winapi, Doppelte und System weg');
      Assert.AreEqual('SysUtils|17|;|$4026|0', ItemText(mResponse, 0), 'nur der Rest, Form wie DelphiLSP');
      Assert.AreEqual('Generics.Collections|17|;|$4026|1', ItemText(mResponse, 1));
      Assert.IsNull(mResponse.FindValue('result.items[0].insertText'), 'eingesetzt wird label');
    finally
      mResponse.Free;
    end;
    // Direkt hinter dem Punkt ebenso.
    mSession.FromIde(CompletionRequest(41, 3, 25)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":41,"result":{"isIncomplete":false,"items":' + cItems +
      '}}');
    try
      Assert.AreEqual('SysUtils|17|;|$4026|0', ItemText(mResponse, 0), 'hinter "System."');
    finally
      mResponse.Free;
    end;
    // Ohne Punkt vor dem Wort (hinter "Sy" von "System"): volle Namen.
    mSession.FromIde(CompletionRequest(42, 3, 20)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":42,"result":{"isIncomplete":false,"items":' + cItems +
      '}}');
    try
      Assert.AreEqual(5, mResponse.GetValue<TJSONArray>('result.items').Count, 'alle');
      Assert.AreEqual('System.SysUtils|17|;|$4026|0', ItemText(mResponse, 0));
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

/// <summary>textEdit in Zeile ALine von AStart bis AEnd mit ANewText (schon für JSON maskiert).</summary>
function WordEditJson(ALine, AStart, AEnd: Integer; const ANewText: string): string;
begin
  Result := Format('"textEdit":{"range":{"start":{"line":%d,"character":%d},"end":{"line":%d,"character":%d}},' +
    '"newText":"%s"}', [ALine, AStart, ALine, AEnd, ANewText]);
end;

procedure TLspServerPartsTests.CompletionWordEditsAsPlainText;
const
  cText =
    'unit uMain;'#13#10 +                        // 0
    'interface'#13#10 +                          // 1
    'implementation'#13#10 +                     // 2
    'procedure TProbe.DoIt(A, B: Integer);'#13#10 + // 3
    'begin'#13#10 +                              // 4
    '  inherited Do'#13#10 +                     // 5: Wort ab Spalte 12, Cursor 14
    '  {$I pro'#13#10 +                          // 6: Wort ab 6, Cursor 9
    '  {$'#13#10 +                               // 7: Cursor 4
    '  var : TStringList;'#13#10 +               // 8: Cursor 6
    '  Q.FieldByName(''NA'#13#10 +               // 9: Wort ab 17, Cursor 19
    'end;'#13#10 +                               // 10
    'end.'#13#10;
  cDirectives = '{"label":"ALIGN","kind":14,"detail":"Ausrichtung der Felder"},' +
    '{"label":"DEFINE","kind":14,"detail":"Symbol definieren"}';
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cText);
    Assert.IsFalse(mSession.Dialect.Keywords, 'ohne Schlüsselwörter');
    // inherited: die gleichnamige Methode mit den eigenen Argumenten als Text.
    mSession.FromIde(CompletionRequest(70, 5, 14)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":70,"result":{"isIncomplete":false,"items":[' +
      '{"label":"DoIt(A, B)","kind":2,"detail":"TBase","filterText":"DoIt",' + WordEditJson(5, 12, 14, 'DoIt(A, B)') +
      ',"sortText":"00000","data":{"container":"TBase","depth":1,"inheritedMatch":"same"}},' +
      '{"label":"Davor","kind":15,' + WordEditJson(5, 2, 14, 'x') + '},' +
      '{"label":"Zweizeilig","kind":15,' + WordEditJson(5, 12, 14, 'a\r\nb') + '},' +
      '{"label":"Vorlage","kind":15,"insertTextFormat":2,' + WordEditJson(5, 12, 14, 'DoIt($0)') + '},' +
      '{"label":"Mit Zusatz","kind":2,' + WordEditJson(5, 12, 14, 'Mit') + ',"additionalTextEdits":[{"range":' +
      '{"start":{"line":3,"character":0},"end":{"line":3,"character":0}},"newText":"x"}]},' +
      '{"label":"Bis hinter den Cursor","kind":2,' + WordEditJson(5, 12, 15, 'DoIt') + '},' +
      '{"label":"TList","kind":7,"detail":"System.Classes",' + WordEditJson(5, 12, 14, 'System.Classes.TList') +
      '},' +
      '{"label":"DisposeOf","kind":2,"detail":"TObject"},' + cDirectives + ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count,
        'DoIt(A, B) und DisposeOf; Text links vom Wort, mehrzeilig, Vorlage, Zusatzänderung, qualifizierte Variante ' +
        'und Schlüsselwörter weg');
      Assert.AreEqual('DoIt(A, B)|2|TBase|-|0', ItemText(mResponse, 0), 'Methode des Vorfahren');
      Assert.AreEqual('DoIt(A, B)', mResponse.GetValue<string>('result.items[0].insertText'), 'als reiner Text');
      Assert.IsNull(mResponse.FindValue('result.items[0].textEdit'), 'ohne textEdit');
      Assert.AreEqual('DisposeOf', mResponse.GetValue<string>('result.items[1].label'));
    finally
      mResponse.Free;
    end;
    // {$I …}: Dateiname als Text, der Ordner als detail.
    mSession.FromIde(CompletionRequest(71, 6, 9)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":71,"result":{"isIncomplete":false,"items":[' +
      '{"label":"probe.inc","kind":9,"detail":"C:\\Projekt","filterText":"probe.inc",' +
      WordEditJson(6, 6, 9, 'probe.inc') + '}]}}');
    try
      Assert.AreEqual('probe.inc|17|C:\Projekt|-|0', ItemText(mResponse, 0), 'Include-Datei');
      Assert.AreEqual('probe.inc', mResponse.GetValue<string>('result.items[0].insertText'));
    finally
      mResponse.Free;
    end;
    // Nach "{$": die Direktiven mit Beschreibung, obwohl Schlüsselwörter aus sind.
    mSession.FromIde(CompletionRequest(72, 7, 4)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":72,"result":{"isIncomplete":false,"items":[' +
      cDirectives + ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count, 'beide Direktiven');
      Assert.AreEqual('ALIGN|14|Ausrichtung der Felder|$0|0', ItemText(mResponse, 0));
      Assert.AreEqual('DEFINE|14|Symbol definieren|$0|1', ItemText(mResponse, 1));
    finally
      mResponse.Free;
    end;
    // Namensposition: Vorschläge mit dem Typ wie eine Variable bzw. ein Feld.
    mSession.FromIde(CompletionRequest(73, 8, 6)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":73,"result":{"isIncomplete":false,"items":[' +
      '{"label":"StringList","kind":6,"detail":"TStringList",' + WordEditJson(8, 6, 6, 'StringList') + '},' +
      '{"label":"FStrings","kind":5,"detail":"TStringList",' + WordEditJson(8, 6, 6, 'FStrings') + '}]}}');
    try
      Assert.AreEqual('StringList|6|: TStringList;|$3|0', ItemText(mResponse, 0), 'Variable');
      Assert.AreEqual('FStrings|5|: TStringList;|$13|1', ItemText(mResponse, 1), 'Feld');
      Assert.AreEqual('StringList', mResponse.GetValue<string>('result.items[0].insertText'));
    finally
      mResponse.Free;
    end;
    // FieldByName('NA…'): Feld- und Parameternamen ohne Typ.
    mSession.FromIde(CompletionRequest(74, 9, 19)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":74,"result":{"isIncomplete":false,"items":[' +
      '{"label":"NAME","kind":5,' + WordEditJson(9, 17, 19, 'NAME') + ',"data":{"dataSet":"Q"}},' +
      '{"label":"ORT","kind":6,' + WordEditJson(9, 17, 19, 'ORT') + '}]}}');
    try
      Assert.AreEqual('NAME|5||-|0', ItemText(mResponse, 0), 'Feld der Datenmenge');
      Assert.AreEqual('ORT|6||-|1', ItemText(mResponse, 1), 'Parameter');
      Assert.AreEqual('NAME', mResponse.GetValue<string>('result.items[0].insertText'));
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionMethodHeadAsPlainText;
const
  cText =
    'unit uMain;'#13#10 +                                    // 0
    'interface'#13#10 +                                      // 1
    'type'#13#10 +                                           // 2
    '  TProbe = class'#13#10 +                               // 3
    '    procedure DoIt(A, B: Integer);'#13#10 +             // 4
    '    procedure Put(A: Integer); overload;'#13#10 +       // 5
    '    procedure Put(const A: string); overload;'#13#10 +  // 6
    '  end;'#13#10 +                                         // 7
    'implementation'#13#10 +                                 // 8
    'procedure TProbe.'#13#10 +                              // 9: Cursor 17
    'procedure TProbe.Pu(A: Integer);'#13#10 +               // 10: Wort ab 17, Cursor 19
    'end.'#13#10;

  /// <summary>Eintrag, wie ihn der Server im Kopf schickt: Deklaration in data, Reihenfolge als ordinal.</summary>
  function HeadJson(const ALabel, ADetail, AEdit: string; ALine, AOrdinal: Integer): string;
  begin
    Result := Format('{"label":"%s","kind":2,"detail":"%s",%s,"sortText":"%.5d","data":{"file":' +
      '"C:\\Projekt\\uMain.pas","line":%d,"character":14,"container":"TProbe","ordinal":%d}}',
      [ALabel, ADetail, AEdit, AOrdinal - 1, ALine, AOrdinal]);
  end;

var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cText);
    // Rechts vom Cursor nichts: der ganze Kopf.
    mSession.FromIde(CompletionRequest(80, 9, 17)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":80,"result":{"isIncomplete":false,"items":[' +
      HeadJson('DoIt', '(A, B: Integer)', WordEditJson(9, 17, 17, 'DoIt(A, B: Integer);'), 4, 1) + ',' +
      HeadJson('Put', '(A: Integer)', WordEditJson(9, 17, 17, 'Put(A: Integer);'), 5, 2) + ',' +
      HeadJson('Put', '(const A: string)', WordEditJson(9, 17, 17, 'Put(const A: string);'), 6, 3) + ']}}');
    try
      Assert.AreEqual(3, mResponse.GetValue<TJSONArray>('result.items').Count, 'beide Überladungen bleiben');
      Assert.AreEqual('DoIt|2|(A, B: Integer)|-|0', ItemText(mResponse, 0));
      Assert.AreEqual('Put|2|(A: Integer)|-|1', ItemText(mResponse, 1));
      Assert.AreEqual('Put|2|(const A: string)|-|2', ItemText(mResponse, 2));
      Assert.AreEqual('DoIt(A, B: Integer);', mResponse.GetValue<string>('result.items[0].insertText'));
      Assert.AreEqual('Put(A: Integer);', mResponse.GetValue<string>('result.items[1].insertText'));
      Assert.AreEqual('Put(const A: string);', mResponse.GetValue<string>('result.items[2].insertText'));
      Assert.IsNull(mResponse.FindValue('result.items[0].textEdit'), 'ohne textEdit');
      Assert.IsFalse(mResponse.GetValue<Boolean>('result.isIncomplete'));
    finally
      mResponse.Free;
    end;
    // Mit getipptem Anfang und Text dahinter: nur der Name.
    mSession.FromIde(CompletionRequest(81, 10, 19)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":81,"result":{"isIncomplete":false,"items":[' +
      HeadJson('DoIt', '(A, B: Integer)', WordEditJson(10, 17, 19, 'DoIt'), 4, 1) + ',' +
      HeadJson('Put', '(A: Integer)', WordEditJson(10, 17, 19, 'Put'), 5, 2) + ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count);
      Assert.AreEqual('Put|2|(A: Integer)|-|1', ItemText(mResponse, 1));
      Assert.AreEqual('Put', mResponse.GetValue<string>('result.items[1].insertText'));
      Assert.IsNull(mResponse.FindValue('result.items[1].textEdit'), 'ohne textEdit');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionRecordFieldKeepsInsertText;
const
  cText =
    'unit uMain;'#13#10 +                                    // 0
    'interface'#13#10 +                                      // 1
    'type'#13#10 +                                           // 2
    '  TPoint = record'#13#10 +                              // 3
    '    X: Integer;'#13#10 +                                // 4
    '    Y: Integer;'#13#10 +                                // 5
    '  end;'#13#10 +                                         // 6
    'implementation'#13#10 +                                 // 7
    'const'#13#10 +                                          // 8
    '  Origin: TPoint = ('#13#10 +                           // 9: Cursor 20
    '  Other: TPoint = (X: 1; Y: 2);'#13#10 +                // 10: Wort ab 19, Cursor 20
    'end.'#13#10;

  /// <summary>Eintrag, wie ihn der Server an der Feldstelle schickt: Deklaration in data, Reihenfolge als ordinal.
  /// </summary>
  function FieldJson(const ALabel, AInsert: string; ALine, AOrdinal: Integer): string;
  begin
    Result := Format('{"label":"%s","kind":5,"detail":"Integer",%s"sortText":"%.5d","data":{"file":' +
      '"C:\\Projekt\\uMain.pas","line":%d,"character":4,"container":"TPoint","ordinal":%d}}',
      [ALabel, AInsert, AOrdinal - 1, ALine, AOrdinal]);
  end;

var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cText);
    mSession.FromIde(CompletionRequest(90, 9, 20)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":90,"result":{"isIncomplete":false,"items":[' +
      FieldJson('X', '"insertText":"X: ",', 4, 1) + ',' + FieldJson('Y', '"insertText":"Y: ",', 5, 2) + ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count);
      Assert.AreEqual('X', mResponse.GetValue<string>('result.items[0].label'));
      Assert.AreEqual('Y', mResponse.GetValue<string>('result.items[1].label'));
      Assert.AreEqual('X: ', mResponse.GetValue<string>('result.items[0].insertText'));
      Assert.AreEqual('Y: ', mResponse.GetValue<string>('result.items[1].insertText'));
      Assert.IsNull(mResponse.FindValue('result.items[0].textEdit'), 'ohne textEdit');
      Assert.IsFalse(mResponse.GetValue<Boolean>('result.isIncomplete'));
    finally
      mResponse.Free;
    end;
    // Vor einem ":" schickt der Server keinen insertText: eingesetzt wird das label.
    mSession.FromIde(CompletionRequest(91, 10, 20)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":91,"result":{"isIncomplete":false,"items":[' +
      FieldJson('X', '', 4, 1) + ']}}');
    try
      Assert.AreEqual(1, mResponse.GetValue<TJSONArray>('result.items').Count);
      Assert.AreEqual('X', mResponse.GetValue<string>('result.items[0].label'));
      Assert.IsNull(mResponse.FindValue('result.items[0].insertText'), 'eingesetzt wird label');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionUsesFollowsAutoUses;
const
  cItems = '{"label":"P","kind":6,"detail":"TProbe","sortText":"00000"},' +
    '{"label":"Mit uses","kind":7,"sortText":"00001","additionalTextEdits":[{"range":{"start":{"line":3,' +
    '"character":16},"end":{"line":3,"character":16}},"newText":", System.Types"}]}';
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
  mAutoUses: Boolean;
  mAsked: string;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mAutoUses := False;
    mAsked := '';
    mSession.Dialect.AutoUsesFor :=
      function(const AUri: string): Boolean
      begin
        mAsked := AUri;
        Result := mAutoUses;
      end;
    mSession.Open(cProbeUri, cProbeText);
    // Aus: nur P, ohne Eintrag aus der nicht eingebundenen Unit.
    mSession.FromIde(CompletionRequest(40, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":40,"result":{"isIncomplete":false,"items":[' + cItems +
      ']}}');
    try
      Assert.AreEqual(1, mResponse.GetValue<TJSONArray>('result.items').Count, 'nur P');
      Assert.AreEqual('P', mResponse.GetValue<string>('result.items[0].label'));
      Assert.IsNull(mResponse.FindValue('result.items[0].additionalTextEdits'), 'ohne uses-Eintrag');
      Assert.AreEqual(cProbeUri, mAsked, 'für das Dokument der Anfrage gefragt');
    finally
      mResponse.Free;
    end;
    // An: der Eintrag mit „+ Unit“ und dem uses-Eintrag.
    mAutoUses := True;
    mSession.FromIde(CompletionRequest(41, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":41,"result":{"isIncomplete":false,"items":[' + cItems +
      ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count, 'P und der uses-Eintrag');
      Assert.AreEqual('Mit uses', mResponse.GetValue<string>('result.items[1].label'));
      Assert.AreEqual('+ System.Types', mResponse.GetValue<string>('result.items[1].detail'), 'Unit sichtbar');
      Assert.AreEqual(' System.Types,', mResponse.GetValue<string>('result.items[1].additionalTextEdits[0].newText'));
    finally
      mResponse.Free;
    end;
    // Ohne Haken gilt an (Vorgabe).
    mSession.Dialect.AutoUsesFor := nil;
    mSession.FromIde(CompletionRequest(42, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":42,"result":{"isIncomplete":false,"items":[' + cItems +
      ']}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<TJSONArray>('result.items').Count, 'Vorgabe an');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionUnitsInIdentifierList;
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    mSession.FromIde(CompletionRequest(32, 8, 5)).Free;
    // So liefert der Kern die Units: ohne Quelle, ohne detail, ohne textEdit.
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":32,"result":{"isIncomplete":false,"items":[' +
      '{"label":"P","kind":6,"detail":"TProbe"},{"label":"uMain","kind":9,"sortText":"00001"},' +
      '{"label":"System.Classes","kind":9,"sortText":"00002"}]}}');
    try
      Assert.AreEqual(7, mResponse.GetValue<Integer>('result.kibitzkind'));
      Assert.AreEqual(3, mResponse.GetValue<TJSONArray>('result.items').Count);
      // Mitschnitt DelphiLSP: {"label":"System","kind":17,"detail":";","DCC_Flags":16422,"sortText":"20F"}.
      Assert.AreEqual('uMain|17|;|$4026|1', ItemText(mResponse, 1), 'eigene Unit');
      Assert.AreEqual('System.Classes|17|;|$4026|2', ItemText(mResponse, 2), 'Punktname als ein Eintrag');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.CompletionDeprecatedAsIdeShows;
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
  mSymbols: TArray<TIndexSymbol>;
begin
  mSymbols := [Placed(Symbol(TIndexSymbolKind.Method, 'OldStyle',
    'function OldStyle: Integer; deprecated ''Nicht mehr benutzen'';', 'Integer', ['deprecated']), 'TProbe', 21, 13),
    Placed(Symbol(TIndexSymbolKind.Method, 'Twice', 'function Twice(const A: Integer): Integer;', 'Integer', nil),
    'TProbe', 22, 13)];
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Dialect.UnitSymbols :=
      function(const AFileName: string; out ASymbols: TArray<TIndexSymbol>): Boolean
      begin
        Result := SameText(AFileName, cProbeFile);
        ASymbols := nil;
        if Result then
        begin
          ASymbols := mSymbols;
        end;
      end;
    mSession.Open(cProbeUri, cProbeText);
    mSession.FromIde(CompletionRequest(33, 9, 4)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":33,"result":{"isIncomplete":false,"items":[' +
      '{"label":"OldStyle","kind":2,"detail":": Integer;","sortText":"00000",' + DataOf(21, 13) + '},' +
      '{"label":"Twice","kind":2,"detail":"(const A: Integer): Integer;","sortText":"00001",' + DataOf(22, 13) +
      '}]}}');
    try
      Assert.AreEqual('OldStyle|2|: Integer;|$10000035|0', ItemText(mResponse, 0), 'Bit 0x10000000 wie DelphiLSP');
      Assert.IsTrue(mResponse.GetValue<Boolean>('result.items[0].deprecated'), 'deprecated für die graue Zeile');
      Assert.AreEqual('Twice|2|(const A: Integer): Integer;|$35|1', ItemText(mResponse, 1));
      Assert.IsNull(mResponse.FindValue('result.items[1].deprecated'), 'nicht veraltet: kein deprecated');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

procedure TLspServerPartsTests.InitializeLocaleForRadStudio;
const
  cInit = '{"jsonrpc":"2.0","id":2,"method":"initialize","params":{"processId":0,"clientInfo":{"name":"%s"},' +
    '%s"capabilities":{}}}';
var
  mSession: TDialectSession;
  mMessage: TJSONObject;
  mLocale: string;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mMessage := mSession.FromIde(Format(cInit, ['RAD Studio', '']));
    try
      mLocale := mMessage.GetValue<string>('params.locale', '');
      Assert.IsTrue((mLocale = 'de') or (mLocale = 'en'), 'ergänzt: ' + mLocale);
    finally
      mMessage.Free;
    end;
    mMessage := mSession.FromIde(Format(cInit, ['RAD Studio', '"locale":"fr",']));
    try
      Assert.AreEqual('fr', mMessage.GetValue<string>('params.locale', ''), 'mitgeschickt bleibt');
    finally
      mMessage.Free;
    end;
  finally
    mSession.Free;
  end;
  mSession := TDialectSession.Create('Visual Studio Code');
  try
    mMessage := mSession.FromIde(Format(cInit, ['Visual Studio Code', '']));
    try
      Assert.IsNull(mMessage.FindValue('params.locale'), 'anderer Client: kein locale');
    finally
      mMessage.Free;
    end;
  finally
    mSession.Free;
  end;
end;

/// <summary>Wie oft label ALabel in der Liste von AResponse steht.</summary>
function LabelCount(AResponse: TJSONObject; const ALabel: string): Integer;
var
  mItem: TJSONValue;
begin
  Result := 0;
  for mItem in AResponse.GetValue<TJSONArray>('result.items') do
  begin
    if mItem.GetValue<string>('label', '') = ALabel then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TLspServerPartsTests.KeywordsWithEnableKeyWordCompletion;
var
  mSession: TDialectSession;
  mResponse, mRequest: TJSONObject;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    Assert.IsFalse(mSession.Dialect.Keywords, 'ohne Einstellung aus');
    // So schickt die IDE die Projektdaten (gemessen; hier gekürzt).
    mSession.FromIde('{"jsonrpc":"2.0","method":"workspace/didChangeConfiguration","params":{"settings":' +
      '{"project":"' + cProbeUri + '","includeDCUsInUsesCompletion":true,"enableKeyWordCompletion":true}}}').Free;
    Assert.IsTrue(mSession.Dialect.Keywords, 'eingeschaltet');
    mSession.FromIde(CompletionRequest(40, 8, 5)).Free;
    // Die Schlüsselwörter des Servers passend zur Stelle (hier einer Anweisung), in seiner Reihenfolge.
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":40,"result":{"isIncomplete":false,"items":[' +
      '{"label":"P","kind":6,"detail":"TProbe"},{"label":"while","kind":14,"sortText":"00001"},' +
      '{"label":"begin","kind":14,"sortText":"00002"},{"label":"end","kind":14,"sortText":"00003"}]}}');
    try
      Assert.AreEqual(4, mResponse.GetValue<TJSONArray>('result.items').Count, 'P und die drei des Servers');
      Assert.AreEqual('P|6|: TProbe;|$3|0', ItemText(mResponse, 0), 'Bezeichner vorn');
      Assert.AreEqual('begin|14||$0|k000', ItemText(mResponse, 1), 'alphabetisch wie DelphiLSP');
      Assert.AreEqual('end|14||$0|k001', ItemText(mResponse, 2));
      Assert.AreEqual('while|14||$0|k002', ItemText(mResponse, 3));
      Assert.AreEqual(1, LabelCount(mResponse, 'begin'), 'jedes Schlüsselwort einmal');
      Assert.AreEqual(0, LabelCount(mResponse, 'absolute'), 'keine feste Liste mehr');
    finally
      mResponse.Free;
    end;
    // resolve: Der Eintrag des Servers geht an den Server, zurück kommt der Eintrag der Liste.
    mRequest := mSession.FromIde('{"jsonrpc":"2.0","id":41,"method":"completionItem/resolve","params":' +
      '{"label":"begin","kind":"14","detail":"","DCC_Flags":0,"sortText":"k000"}}');
    try
      Assert.AreEqual(14, mRequest.GetValue<Integer>('params.kind'), 'Eintrag eingesetzt');
      Assert.AreEqual('00002', mRequest.GetValue<string>('params.sortText'), 'der des Servers');
    finally
      mRequest.Free;
    end;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":41,"result":{"label":"begin","kind":14,' +
      '"documentation":{"kind":"markdown","value":"Beginn eines Blocks"}}}');
    try
      Assert.AreEqual('begin', mResponse.GetValue<string>('result.label'));
      Assert.AreEqual(14, mResponse.GetValue<Integer>('result.kind'));
      Assert.AreEqual(Int64(0), mResponse.GetValue<Int64>('result.DCC_Flags'));
      Assert.AreEqual('k000', mResponse.GetValue<string>('result.sortText'));
      Assert.IsNull(mResponse.FindValue('result.documentation'), 'ohne documentation');
    finally
      mResponse.Free;
    end;
    // Mitgliederliste nach "P.": ohne Schlüsselwörter.
    mSession.FromIde(CompletionRequest(42, 9, 4)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":42,"result":{"isIncomplete":false,"items":[' +
      '{"label":"Reset","kind":2,"detail":";"}]}}');
    try
      Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kibitzkind'));
      Assert.AreEqual(1, mResponse.GetValue<TJSONArray>('result.items').Count, 'nur Reset');
    finally
      mResponse.Free;
    end;
    // Ausgeschaltet: keine Schlüsselwörter, auch nicht die des Servers.
    mSession.FromIde('{"jsonrpc":"2.0","method":"workspace/didChangeConfiguration","params":{"settings":' +
      '{"project":"' + cProbeUri + '","enableKeyWordCompletion":false}}}').Free;
    Assert.IsFalse(mSession.Dialect.Keywords, 'ausgeschaltet');
    mSession.FromIde(CompletionRequest(43, 8, 5)).Free;
    mResponse := mSession.FromServer('{"jsonrpc":"2.0","id":43,"result":{"isIncomplete":false,"items":[' +
      '{"label":"P","kind":6,"detail":"TProbe"},{"label":"begin","kind":14,"sortText":"00001"}]}}');
    try
      Assert.AreEqual(1, mResponse.GetValue<TJSONArray>('result.items').Count, 'nur P');
      Assert.AreEqual('P|6|: TProbe;|$3|0', ItemText(mResponse, 0));
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

/// <summary>Location-Antwort des Servers (als Liste) auf AUri mit dem Namen bei ALine/ACharacter.</summary>
function LocationResponse(AId: Integer; const AUri: string; ALine, ACharacter, ALength: Integer): string;
begin
  Result := Format('{"jsonrpc":"2.0","id":%d,"result":[{"uri":"%s","range":{"start":{"line":%d,"character":%d},' +
    '"end":{"line":%d,"character":%d}}}]}', [AId, AUri, ALine, ACharacter, ALine, ACharacter + ALength]);
end;

procedure TLspServerPartsTests.DefinitionToLibraryBody;
const
  cLibraryUri = 'file:///C%3A/Studio/source/rtl/sys/System.SysUtils.pas';
var
  mSession: TDialectSession;
  mResponse: TJSONObject;
  mHere: string;
begin
  mHere := '"params":{"textDocument":{"uri":"' + cProbeUri + '"},"position":{"line":9,"character":4}}}';
  mSession := TDialectSession.Create('RAD Studio');
  try
    mSession.Open(cProbeUri, cProbeText);
    // Gemessen: DelphiLSP springt von IntToStr( zum Rumpf (Anfang der Zeile); das Ziel kommt so vom Kern.
    mSession.FromIde('{"jsonrpc":"2.0","id":50,"method":"textDocument/definition",' + mHere).Free;
    mResponse := mSession.FromServer(LocationResponse(50, cLibraryUri, 8596, 0, 0));
    try
      Assert.AreEqual(cLibraryUri, mResponse.GetValue<string>('result.uri'));
      Assert.AreEqual('8596:0-8596:0', RangeText(mResponse, 'result.range'), 'Rumpf vom Kern, unverändert');
    finally
      mResponse.Free;
    end;
    mSession.FromIde('{"jsonrpc":"2.0","id":51,"method":"textDocument/implementation",' + mHere).Free;
    mResponse := mSession.FromServer(LocationResponse(51, cLibraryUri, 8591, 0, 0));
    try
      Assert.AreEqual('8591:0-8591:0', RangeText(mResponse, 'result.range'), 'implementation wie definition');
    finally
      mResponse.Free;
    end;
    // Liefert der Kern die Deklaration (Routine ohne Rumpf), macht der Übersetzer keinen Rumpf daraus.
    mSession.FromIde('{"jsonrpc":"2.0","id":52,"method":"textDocument/definition",' + mHere).Free;
    mResponse := mSession.FromServer(LocationResponse(52, cLibraryUri, 1329, 9, 8));
    try
      Assert.AreEqual('1329:9-1329:17', RangeText(mResponse, 'result.range'), 'Deklaration bleibt');
    finally
      mResponse.Free;
    end;
    mSession.FromIde('{"jsonrpc":"2.0","id":53,"method":"textDocument/declaration",' + mHere).Free;
    mResponse := mSession.FromServer(LocationResponse(53, cLibraryUri, 1329, 9, 8));
    try
      Assert.AreEqual('1329:9-1329:17', RangeText(mResponse, 'result.range'), 'declaration bleibt');
    finally
      mResponse.Free;
    end;
  finally
    mSession.Free;
  end;
end;

{ TLspClientProfileTests }

const
  cInitializeOf = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,' +
    '"clientInfo":{"name":"%s"},"capabilities":%s}}';

/// <summary>Protokoll wie in der Wurzel des Servers, nach initialize mit AClientName und ACapabilities (JSON);
/// ATimeoutMs 0 ohne Watchdog-Thread.</summary>
function StartedProtocol(const AClientName, ACapabilities: string; ATimeoutMs: Cardinal): TShellProtocol;
var
  mServices: TShellProtocolServices;
  mMessage: TJSONObject;
begin
  mServices := Default(TShellProtocolServices);
  mServices.Logger := TLogger.Create;
  mServices.TimeoutMs := ATimeoutMs;
  Result := TShellProtocol.Create(mServices);
  mMessage := ParseObject(Format(cInitializeOf, [AClientName, ACapabilities]));
  try
    Result.Dispatcher.DispatchMessage(mMessage).Free;
  finally
    mMessage.Free;
  end;
end;

/// <summary>Anfrage AMethod über einen nebenläufigen Handler im Thread des Aufrufers, der sein Signal auslöst (AAction
/// 0: Zeitlimit, 1: Dokument geändert, 2: Abbruch des Clients) und dann prüft; die Antwort.</summary>
function SignalledAnswer(AProtocol: TShellProtocol; const AMethod: string; AAction: Integer): TJSONObject;
var
  mAction: Integer;
  mMessage: TJSONObject;
begin
  mAction := AAction;
  AProtocol.Dispatcher.RegisterConcurrentRequest(AMethod,
    function(const AParams: TJSONValue; const AToken: IJsonRpcCancellationToken): TJSONValue
    var
      mSource: IJsonRpcCancellationSource;
    begin
      if Supports(AToken, IJsonRpcCancellationSource, mSource) then
      begin
        case mAction of
          0:
            mSource.Expire;
          1:
            mSource.CancelModified;
        else
          mSource.Cancel;
        end;
      end;
      AToken.ThrowIfCancellationRequested;
      Result := TJSONString.Create('nicht abgebrochen');
    end);
  mMessage := ParseObject(Format('{"jsonrpc":"2.0","id":7,"method":"%s","params":{"textDocument":' +
    '{"uri":"file:///C:/Projekt/uMain.pas"},"label":"Eintrag"}}', [AMethod]));
  try
    Result := AProtocol.Dispatcher.DispatchMessage(mMessage);
  finally
    mMessage.Free;
  end;
  Assert.IsNotNull(Result, 'Antwort auf ' + AMethod);
end;

/// <summary>Fehlercode der Antwort AResponse (0 ohne Fehler); gibt sie frei.</summary>
function ErrorCodeOf(AResponse: TJSONObject): Integer;
begin
  try
    Result := AResponse.GetValue<Integer>('error.code', 0);
  finally
    AResponse.Free;
  end;
end;

/// <summary>Ergebnis der Antwort AResponse als JSON ('' mit Fehler); gibt sie frei.</summary>
function ResultOf(AResponse: TJSONObject): string;
begin
  try
    Result := '';
    if (AResponse.GetValue('error') = nil) and (AResponse.GetValue('result') <> nil) then
    begin
      Result := AResponse.GetValue('result').ToJSON;
    end;
  finally
    AResponse.Free;
  end;
end;

/// <summary>Namen der Paare von AObject, durch Komma getrennt.</summary>
function KeysOf(AObject: TJSONObject): string;
var
  mPair: TJSONPair;
begin
  Result := '';
  for mPair in AObject do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    Result := Result + mPair.JsonString.Value;
  end;
end;

procedure TLspClientProfileTests.ProfileFromInitialize;
var
  mParams: TJSONObject;
  mCaps: TClientCaps;
begin
  Assert.IsTrue(TClientCaps.ProfileOf('RAD Studio') = TClientProfile.RadStudio, 'RAD Studio');
  Assert.IsTrue(TClientCaps.ProfileOf(' rad studio ') = TClientProfile.RadStudio, 'Rand und Schreibweise egal');
  Assert.IsTrue(TClientCaps.ProfileOf('dpcc') = TClientProfile.DpccPlugin, 'Plugin');
  Assert.IsTrue(TClientCaps.ProfileOf('Visual Studio Code') = TClientProfile.Generic, 'VS Code');
  Assert.IsTrue(TClientCaps.ProfileOf('') = TClientProfile.Generic, 'ohne Namen');
  // Vor initialize: Generic ohne jede Fähigkeit.
  mCaps := TClientCaps.FromInitialize(nil);
  Assert.IsTrue(mCaps.Profile = TClientProfile.Generic, 'Vorgabe');
  Assert.IsFalse(mCaps.ProgressAllowed, 'Vorgabe ohne Fortschritt');
  Assert.IsFalse(mCaps.OwnMessagesAllowed, 'Vorgabe ohne eigene Meldungen');
  // Wie Neovim: mehrere Kodierungen, Fortschritt, Wiederholung bei semanticTokens; dazu das Opt-in.
  mParams := ParseObject('{"clientInfo":{"name":"Neovim"},"capabilities":{"window":{"workDoneProgress":true},' +
    '"general":{"positionEncodings":["utf-8","utf-16","utf-32"],"staleRequestSupport":{"cancel":true,' +
    '"retryOnContentModified":["textDocument/semanticTokens/full"]}}},' +
    '"initializationOptions":{"dpccExtensions":true}}');
  try
    mCaps := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
  Assert.IsTrue(mCaps.Profile = TClientProfile.Generic, 'Neovim: Generic');
  Assert.AreEqual('Neovim', mCaps.ClientName);
  Assert.IsTrue(mCaps.WorkDoneProgress, 'window.workDoneProgress');
  Assert.IsTrue(mCaps.ProgressAllowed, 'Fortschritt erlaubt');
  Assert.IsTrue(mCaps.ExtensionsOptIn, 'Opt-in');
  Assert.IsTrue(mCaps.OwnMessagesAllowed, 'eigene Meldungen mit Opt-in');
  Assert.AreEqual(3, Length(mCaps.PositionEncodings), 'positionEncodings gelesen');
  Assert.IsTrue(mCaps.OffersUtf16, 'utf-16 angeboten');
  Assert.IsTrue(mCaps.ReportsPositionEncoding, 'Generic meldet positionEncoding');
  Assert.AreEqual('utf-16', mCaps.PositionEncoding, 'nie utf-8');
  Assert.IsTrue(mCaps.RetriesOnContentModified('textDocument/semanticTokens/full'), 'Wiederholung');
  Assert.IsFalse(mCaps.RetriesOnContentModified('textDocument/hover'), 'keine Wiederholung');
  // Nicht ausdrücklich gemeldet: Zeichenketten statt Wahrheitswerten zählen nicht.
  mParams := ParseObject('{"clientInfo":{"name":"Helix"},"capabilities":{"window":{"workDoneProgress":"true"},' +
    '"general":{"positionEncodings":["utf-8"]}},"initializationOptions":{"dpccExtensions":"true"}}');
  try
    mCaps := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
  Assert.IsFalse(mCaps.ProgressAllowed, 'workDoneProgress als Zeichenkette');
  Assert.IsFalse(mCaps.OwnMessagesAllowed, 'Opt-in als Zeichenkette');
  Assert.IsFalse(mCaps.OffersUtf16, 'nur utf-8 angeboten');
  Assert.AreEqual('utf-16', mCaps.PositionEncoding, 'trotzdem utf-16');
  // Das Plugin meldet window.workDoneProgress nicht und bekommt trotzdem alles wie bisher.
  mParams := ParseObject('{"clientInfo":{"name":"dpcc"},"capabilities":{"textDocument":{}}}');
  try
    mCaps := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
  Assert.IsTrue(mCaps.Profile = TClientProfile.DpccPlugin, 'Plugin');
  Assert.IsTrue(mCaps.ProgressAllowed, 'Plugin: Fortschritt');
  Assert.IsTrue(mCaps.OwnMessagesAllowed, 'Plugin: eigene Meldungen');
  Assert.IsFalse(mCaps.ReportsPositionEncoding, 'Plugin: Capabilities wie bisher');
  mParams := ParseObject('{"clientInfo":{"name":"RAD Studio"},"capabilities":{}}');
  try
    mCaps := TClientCaps.FromInitialize(mParams);
  finally
    mParams.Free;
  end;
  Assert.IsTrue(mCaps.Profile = TClientProfile.RadStudio, 'RAD Studio');
  Assert.IsTrue(mCaps.Legacy, 'RAD Studio eingefroren');
  Assert.IsFalse(mCaps.ReportsPositionEncoding, 'RAD Studio: Capabilities wie bisher');
end;

procedure TLspClientProfileTests.DialectFollowsProfile;
var
  mSession: TDialectSession;
begin
  mSession := TDialectSession.Create('RAD Studio');
  try
    Assert.IsTrue(mSession.Dialect.Profile = TClientProfile.RadStudio, 'RadStudio');
    Assert.IsTrue(mSession.Dialect.Active, 'Dialekt aktiv');
  finally
    mSession.Free;
  end;
  mSession := TDialectSession.Create('dpcc');
  try
    Assert.IsTrue(mSession.Dialect.Profile = TClientProfile.DpccPlugin, 'DpccPlugin');
    Assert.IsFalse(mSession.Dialect.Active, 'kein Dialekt');
  finally
    mSession.Free;
  end;
  mSession := TDialectSession.Create('Neovim');
  try
    Assert.IsTrue(mSession.Dialect.Profile = TClientProfile.Generic, 'Generic');
    Assert.IsFalse(mSession.Dialect.Active, 'kein Dialekt');
  finally
    mSession.Free;
  end;
end;

procedure TLspClientProfileTests.CapabilitiesPerProfile;
const
  cPluginKeys = 'textDocumentSync,completionProvider,hoverProvider,definitionProvider,workspace,experimental';
  cGenericKeys = 'positionEncoding,textDocumentSync,completionProvider,hoverProvider,definitionProvider,workspace';
var
  mRequests, mNotifications: TArray<string>;
  mLegacy, mPlugin, mRad, mRadClient, mGeneric, mOptIn: TJSONObject;
  mCaps: TClientCaps;
begin
  mRequests := [TLspCompletion.cMethod, TLspHover.cMethod, TLspDefinition.cDefinitionMethod, 'dpcc/prewarm'];
  mNotifications := [TLspDefinition.cNoTargetMethod];
  mCaps := Default(TClientCaps);
  mCaps.ExtensionsOptIn := True;
  mLegacy := TShellCompletionCapabilities.Build(mRequests, mNotifications);
  mPlugin := TShellCompletionCapabilities.Build(mRequests, mNotifications,
    TClientCaps.ForProfile(TClientProfile.DpccPlugin));
  mRad := TShellCompletionCapabilities.Build(mRequests, mNotifications,
    TClientCaps.ForProfile(TClientProfile.RadStudio));
  mGeneric := TShellCompletionCapabilities.Build(mRequests, mNotifications, Default(TClientCaps));
  mOptIn := TShellCompletionCapabilities.Build(mRequests, mNotifications, mCaps);
  mRadClient := TRadStudioDialect.RadCapabilities(mRad);
  try
    // Plugin: wie bisher, gleich der Fassung ohne Profil.
    Assert.AreEqual(cPluginKeys, KeysOf(mPlugin), 'Plugin: Schlüssel wie bisher');
    Assert.AreEqual(mLegacy.ToJSON, mPlugin.ToJSON, 'Plugin: unverändert');
    Assert.AreEqual('dpcc/prewarm', mPlugin.GetValue<TJSONArray>('experimental.dpcc.requests').Items[0].Value);
    Assert.AreEqual(TLspDefinition.cNoTargetMethod,
      mPlugin.GetValue<TJSONArray>('experimental.dpcc.notifications').Items[0].Value);
    // RAD Studio: Der Kern liefert dasselbe wie dem Plugin; der Dialekt macht daraus die Form von DelphiLSP.
    Assert.AreEqual(mPlugin.ToJSON, mRad.ToJSON, 'RAD Studio: Kern unverändert');
    Assert.IsNull(mRadClient.GetValue('positionEncoding'), 'RAD Studio: kein positionEncoding');
    Assert.IsNull(mRadClient.GetValue('experimental'), 'RAD Studio: kein experimental');
    Assert.IsTrue(mRadClient.GetValue<Boolean>('documentSymbolProvider'), 'RAD Studio: documentSymbol');
    // Generic: positionEncoding ausdrücklich, experimental.dpcc nur mit Opt-in.
    Assert.AreEqual(cGenericKeys, KeysOf(mGeneric), 'Generic: Schlüssel');
    Assert.AreEqual('utf-16', mGeneric.GetValue<string>('positionEncoding'));
    Assert.AreEqual(cGenericKeys + ',experimental', KeysOf(mOptIn), 'Generic mit Opt-in');
    Assert.AreEqual(mPlugin.GetValue('experimental').ToJSON, mOptIn.GetValue('experimental').ToJSON,
      'Opt-in: dieselben Eigenmethoden');
  finally
    mRadClient.Free;
    mOptIn.Free;
    mGeneric.Free;
    mRad.Free;
    mPlugin.Free;
    mLegacy.Free;
  end;
end;

procedure TLspClientProfileTests.ProgressOnlyWhenReported;
var
  mFake: TFakeTransport;
  mInner, mGate: IJsonRpcTransport;
  mProgress: TLspWorkDoneProgress;
  mLog: TList<string>;
  mAllowed: Boolean;
  mMessage: TJSONObject;
begin
  mLog := TList<string>.Create;
  try
    mAllowed := False;
    mFake := TFakeTransport.Create;
    mInner := mFake;
    mGate := TLspProgressGate.Create(mInner,
      function: Boolean
      begin
        Result := mAllowed;
      end,
      procedure(AText: string)
      begin
        mLog.Add(AText);
      end);
    mProgress := TLspWorkDoneProgress.Create(mGate, 'dpcc-index-1');
    try
      mProgress.Start('Index');
      mProgress.Report('uMain.pas', 50);
      mProgress.Finish('fertig');
    finally
      mProgress.Free;
    end;
    Assert.AreEqual(0, mFake.Output.Count, 'weder create noch $/progress');
    Assert.AreEqual(2, mLog.Count, 'Anfang und Ende im Protokoll');
    Assert.IsTrue(ContainsText(mLog[0], 'Index'), 'Titel im Protokoll');
    // Teilergebnis zu einem Token des Clients (ohne create): geht durch.
    mMessage := ParseObject('{"jsonrpc":"2.0","method":"$/progress","params":{"token":"p1","value":[]}}');
    try
      mGate.WriteMessage(mMessage);
    finally
      mMessage.Free;
    end;
    Assert.AreEqual(1, mFake.Output.Count, 'Teilergebnis durch');
    // Mit window.workDoneProgress (bzw. Plugin): create, begin, end wie bisher.
    mAllowed := True;
    mProgress := TLspWorkDoneProgress.Create(mGate, 'dpcc-index-2');
    try
      mProgress.Start('Index');
      mProgress.Finish('fertig');
    finally
      mProgress.Free;
    end;
    Assert.AreEqual(4, mFake.Output.Count, 'create, begin, end');
    Assert.IsTrue(ContainsText(mFake.Output[1], TLspWorkDoneProgress.cCreateMethod), 'create');
    Assert.AreEqual(2, mLog.Count, 'nichts weiter im Protokoll');
  finally
    mGate := nil;
    mInner := nil;
    mLog.Free;
  end;
end;

procedure TLspClientProfileTests.TimeoutAnswerPerProfile;
var
  mProtocol: TShellProtocol;
  mResult: string;
begin
  mProtocol := StartedProtocol('Visual Studio Code', '{}', 0);
  try
    mResult := ResultOf(SignalledAnswer(mProtocol, TLspCompletion.cMethod, 0));
    Assert.AreEqual('{"isIncomplete":true,"items":[]}', mResult, 'completion: leere, unvollständige Liste');
    Assert.AreEqual('null', ResultOf(SignalledAnswer(mProtocol, TLspHover.cMethod, 0)), 'hover: null');
    mResult := ResultOf(SignalledAnswer(mProtocol, TClientCaps.cResolveMethod, 0));
    Assert.IsTrue(ContainsText(mResult, '"label":"Eintrag"'), 'resolve: der Eintrag zurück: ' + mResult);
    Assert.AreEqual(TJsonRpcErrorCode.cRequestCancelled, ErrorCodeOf(SignalledAnswer(mProtocol, TLspHover.cMethod,
      2)), 'Abbruch des Clients bleibt -32800');
  finally
    mProtocol.Free;
  end;
  mProtocol := StartedProtocol(TClientCaps.cPluginName, '{}', 0);
  try
    Assert.AreEqual(TJsonRpcErrorCode.cRequestCancelled, ErrorCodeOf(SignalledAnswer(mProtocol,
      TLspCompletion.cMethod, 0)), 'Plugin: -32800 wie bisher');
  finally
    mProtocol.Free;
  end;
  mProtocol := StartedProtocol(TClientCaps.cRadStudioName, '{}', 0);
  try
    Assert.AreEqual(TJsonRpcErrorCode.cRequestCancelled, ErrorCodeOf(SignalledAnswer(mProtocol, TLspHover.cMethod,
      0)), 'RAD Studio: -32800 wie bisher');
  finally
    mProtocol.Free;
  end;
end;

/// <summary>Nebenläufige Anfrage AMethod an AProtocol (Zeitlimit kurz), deren Handler erst nach dem Abbruch endet;
/// die Antwort, die der Watchdog schickt.</summary>
function WatchdogAnswer(AProtocol: TShellProtocol; const AMethod: string): TJSONObject;
var
  mDone: TEvent;
  mAnswer: string;
  mWorker: TThread;
  mMessage: TJSONObject;
begin
  mAnswer := '';
  mWorker := nil;
  mDone := TEvent.Create(nil, True, False, '');
  try
    AProtocol.Dispatcher.Scheduler :=
      procedure(const AWork: TProc)
      begin
        mWorker := TThread.CreateAnonymousThread(
          procedure
          begin
            AWork();
          end);
        mWorker.FreeOnTerminate := False;
        mWorker.Start;
      end;
    AProtocol.Dispatcher.Responder :=
      procedure(const AResponse: TJSONObject)
      begin
        try
          mAnswer := AResponse.ToJSON;
        finally
          AResponse.Free;
        end;
        mDone.SetEvent;
      end;
    AProtocol.Dispatcher.RegisterConcurrentRequest(AMethod,
      function(const AParams: TJSONValue; const AToken: IJsonRpcCancellationToken): TJSONValue
      var
        mStarted: UInt64;
      begin
        mStarted := TThread.GetTickCount64;
        while not AToken.IsCancellationRequested and (TThread.GetTickCount64 - mStarted < 5000) do
        begin
          TThread.Sleep(5);
        end;
        Result := TJSONString.Create('zu spät');
      end);
    mMessage := ParseObject(Format('{"jsonrpc":"2.0","id":9,"method":"%s","params":{"textDocument":' +
      '{"uri":"file:///C:/Projekt/uMain.pas"}}}', [AMethod]));
    try
      Assert.IsNull(AProtocol.Dispatcher.DispatchMessage(mMessage), 'Antwort kommt über den Responder');
    finally
      mMessage.Free;
    end;
    Assert.IsTrue(mDone.WaitFor(5000) = wrSignaled, 'Antwort des Watchdogs');
    // Der Worker endet; seine späte Antwort verwirft er.
    Assert.IsTrue(AProtocol.Dispatcher.PendingRequests.WaitForWork(5000), 'Worker fertig');
  finally
    if mWorker <> nil then
    begin
      mWorker.WaitFor;
      mWorker.Free;
    end;
    AProtocol.Dispatcher.Scheduler := nil;
    AProtocol.Dispatcher.Responder := nil;
    mDone.Free;
  end;
  Result := ParseObject(mAnswer);
end;

procedure TLspClientProfileTests.WatchdogAnswerPerProfile;
var
  mProtocol: TShellProtocol;
begin
  mProtocol := StartedProtocol('Visual Studio Code', '{}', 100);
  try
    Assert.AreEqual('{"isIncomplete":true,"items":[]}', ResultOf(WatchdogAnswer(mProtocol, TLspCompletion.cMethod)),
      'Generic: leere Liste vom Watchdog');
  finally
    mProtocol.Free;
  end;
  mProtocol := StartedProtocol(TClientCaps.cPluginName, '{}', 100);
  try
    Assert.AreEqual(TJsonRpcErrorCode.cRequestCancelled, ErrorCodeOf(WatchdogAnswer(mProtocol,
      TLspCompletion.cMethod)), 'Plugin: -32800 vom Watchdog wie bisher');
  finally
    mProtocol.Free;
  end;
end;

procedure TLspClientProfileTests.ContentModifiedPerRetry;
var
  mProtocol: TShellProtocol;
begin
  mProtocol := StartedProtocol('Neovim', '{"general":{"staleRequestSupport":{"cancel":true,' +
    '"retryOnContentModified":["textDocument/hover"]}}}', 0);
  try
    Assert.AreEqual(TJsonRpcErrorCode.cContentModified, ErrorCodeOf(SignalledAnswer(mProtocol, TLspHover.cMethod,
      1)), 'hover steht in retryOnContentModified');
    Assert.AreEqual('null', ResultOf(SignalledAnswer(mProtocol, TLspDefinition.cDefinitionMethod, 1)),
      'definition: leere Antwort');
    Assert.AreEqual('{"isIncomplete":true,"items":[]}', ResultOf(SignalledAnswer(mProtocol,
      TLspCompletion.cMethod, 1)), 'completion: leere, unvollständige Liste');
  finally
    mProtocol.Free;
  end;
  mProtocol := StartedProtocol('Helix', '{}', 0);
  try
    Assert.AreEqual('null', ResultOf(SignalledAnswer(mProtocol, TLspHover.cMethod, 1)),
      'ohne staleRequestSupport: leere Antwort');
  finally
    mProtocol.Free;
  end;
  mProtocol := StartedProtocol(TClientCaps.cPluginName, '{}', 0);
  try
    Assert.AreEqual(TJsonRpcErrorCode.cContentModified, ErrorCodeOf(SignalledAnswer(mProtocol,
      TLspDefinition.cDefinitionMethod, 1)), 'Plugin: -32801 wie bisher');
  finally
    mProtocol.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TLspServerPartsTests);
  TDUnitX.RegisterTestFixture(TLspClientProfileTests);

end.
