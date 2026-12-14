unit Shell.LspServer.GenericClients.Tests;

// Fremde Clients über Streams (E6.1 und E6.2, Konzept „dpcc Sprachserver in fremden Editoren“, Schicht 1).
//
// E6.1, Wiedergabe mit realistischen initialize-Parametern: eine Sitzung wie VS Code und eine wie Neovim. Geprüft
// wird, dass die Antwort zu dem passt, was der Client ankündigt (positionEncoding aus general.positionEncodings,
// Fortschritt mit window.workDoneProgress, Einstellungen per workspace/configuration, Anmeldung von
// didChangeConfiguration nur mit dynamicRegistration, labelDetails nur mit labelDetailsSupport, Snippets nur mit
// snippetSupport, resolve, Hover als Markdown, Parameter als Bereich mit labelOffsetSupport, DocumentSymbol mit
// children), und dass danach didOpen, didChange mit Bereich, Completion, Hover, Signaturhilfe, Definition,
// Deklaration und Dokumentsymbole in einer kleinen Unit arbeiten. Die Unit liegt in einem Ordner mit Leerzeichen,
// Umlaut und Euro-Zeichen; eine Zeile enthält ä, € und das Surrogatpaar U+1D11E, ein Feld heißt FWärme. Spalten
// zählen in UTF-16-Codeeinheiten, denn der Server handelt immer utf-16 aus (auch wenn Neovim utf-8 zuerst nennt).
// Dazu URI-Schreibweisen (Laufwerk groß und klein, "%3A" und ":", Prozentzeichen klein), ein UNC-Pfad über die
// Verwaltungsfreigabe des Rechners (auch mit localhost als Server, siehe UncOnLocalhostKeepsServer) und ein
// Ziel-URI in einer zweiten, nicht geöffneten Unit. HoverFollowsClient prüft Format und Zusatz "dpcc" des Hovers und
// die Arten der Dokumentsymbole je nach Client (F1, F4, F5).
//
// Herkunft der Vorlagen (Shell.LspServer.GenericClients.Templates.inc):
// - VS Code: clientInfo und capabilities sind ein echter Mitschnitt aus VS Code 1.150.0 mit vscode-languageclient
//   12.0.0 (14.12.2026). Die Hülle ist dieselbe wie im Mitschnitt, aber processId, rootPath, rootUri und
//   workspaceFolders zeigen auf den Testordner; aus initializationOptions.settings.dpcc sind die lokalen Werte
//   server.path und trace.server entfernt.
// - Neovim: clientInfo und capabilities aus dem Profil neovim_v0.11.0.json von pytest-lsp 1.0.1 (lsp-devtools, MIT),
//   dort mitgeschnitten von Neovim 0.11.0. NACHGEBAUT ist die Hülle (processId, rootPath, rootUri, trace "off",
//   workspaceFolders mit dem Pfad als Namen, workDoneToken "1", keine initializationOptions) nach dem Quelltext von
//   Neovim (runtime/lua/vim/lsp/client.lua), ebenso die URI-Schreibweise file:///C:/… mit großem Laufwerk und
//   unkodiertem Doppelpunkt (vim.uri_from_fname); beides ist nicht mitgeschnitten.
//
// E6.2, Capability-Snapshots: Je Profil (RadStudio, DpccPlugin, Generic wie VS Code, wie Neovim, leer und mit dem
// Opt-in dpccExtensions) vergleicht ein Test die capabilities der Antwort auf initialize mit einem gespeicherten Soll
// (Shell.LspServer.GenericClients.Snapshots.inc). Jede Änderung an den angekündigten Fähigkeiten macht ihn rot; die
// Meldung nennt die Zeilen, die fehlen (-) oder dazukommen (+). Neu erzeugen nach einem gewollten Umbau: die
// Umgebungsvariable DPCC_CAPS_SNAPSHOT_OUT auf einen vorhandenen Ordner setzen und nur diese Fixture laufen lassen
// (--run:Shell.LspServer.GenericClients.Tests.TLspCapabilitySnapshotTests). Danach liegt dort eine vollständige
// Shell.LspServer.GenericClients.Snapshots.inc (UTF-8 mit BOM, CRLF); sie ersetzt die alte, der Unterschied wird
// durchgesehen. Der Stand von RAD Studio ist eingefroren und hält genau das heutige Verhalten fest.
//
// Abgrenzung: Shell.LspServer.Host.Tests gibt RAD Studio, das Plugin und Generic mit leeren oder einzelnen
// Fähigkeiten wieder, Shell.LspServer.Parts.Tests prüft das Profil und die Schlüssel der Capabilities ohne Server.

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.Generics.Collections,
  DUnitX.TestFramework,
  dpcc.Common.Logging.Contract,
  Shell.Composition.InProcess,
  Shell.LspServer.Host;

type
  /// <summary>Nachrichten des Servers in der Reihenfolge des Eintreffens; threadsicher.</summary>
  TLspReplayLog = class
  private
    FLock: TObject;
    FItems: TList<string>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AText: string);
    function Snapshot: TArray<string>;
  end;

  /// <summary>Eine Sitzung mit dem Sprachserver über Speicher-Pipes wie in Shell.LspServer.Host.Tests. Der Client
  /// schickt UTF-8 ohne \u-Folgen (wie VS Code und Neovim).</summary>
  TLspReplaySession = class
  private
    FToServer: IShellMemoryPipe;
    FFromServer: IShellMemoryPipe;
    FHost: TLspServerHost;
    FServerThread: TThread;
    FReader: TThread;
    FLog: TLspReplayLog;
    FClientOutput: TStream;
    FLogger: ILogger;
    FExitCode: Integer;
    /// <summary>ids (JSON-Text) der schon beantworteten Anfragen des Servers.</summary>
    FAnswered: TStringList;
    function IndexIdle: Boolean;
    /// <summary>Erste noch nicht beantwortete Anfrage AMethod des Servers; nil nach AWaitMs.</summary>
    function WaitServerRequest(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
    procedure Answer(ARequest: TJSONObject; const AResult: string);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Wartet auf das Ende von Run (höchstens ATimeoutMs) und baut ab; False, wenn Run nicht endete.
    /// </summary>
    function Stop(ATimeoutMs: Cardinal): Boolean;
    procedure SendText(const AJson: string);
    /// <summary>Anfrage mit AParams (wird freigegeben; nil: null).</summary>
    procedure Request(const AId, AMethod: string; AParams: TJSONValue);
    procedure Notify(const AMethod: string; AParams: TJSONValue);
    /// <summary>Antwort mit der id AId (JSON-Text); nil nach ATimeoutMs. Der Aufrufer gibt sie frei.</summary>
    function WaitResponse(const AId: string; ATimeoutMs: Cardinal = 20000): TJSONObject;
    function Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
    /// <summary>Erste Nachricht des Servers mit AMethod; nil nach AWaitMs. Der Aufrufer gibt sie frei.</summary>
    function WaitServerMessage(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
    function MessageCount(const AMethod: string): Integer;
    /// <summary>Beantwortet die erste noch offene Anfrage AMethod des Servers mit AResult (JSON-Text); False ohne
    /// Anfrage.</summary>
    function AnswerServerRequest(const AMethod, AResult: string; AWaitMs: Cardinal): Boolean;
    /// <summary>Methoden aller Anmeldungen per client/registerCapability, sortiert, mit Komma getrennt.</summary>
    function RegisteredMethods: string;
    /// <summary>Beantwortet workspace/configuration mit einem leeren Objekt je Eintrag; False ohne Anfrage.</summary>
    function AnswerConfiguration(AWaitMs: Cardinal): Boolean;
    /// <summary>Wenigstens ein Arbeitsbereich und kein Aufbau mehr.</summary>
    function WaitIndexed: Boolean;
    function WorkspaceCount: Integer;
    /// <summary>Wurzeln der Arbeitsbereiche, mit Komma getrennt.</summary>
    function WorkspaceRoots: string;
    /// <summary>shutdown, exit und Abbau; prüft Exit-Code 0.</summary>
    procedure Finish;
    property ExitCode: Integer read FExitCode;
  end;

  [TestFixture]
  TLspGenericClientTests = class
  private
    FFolder: string;
    FOldCacheRoot: string;
    FOldAppData: string;
    FSession: TLspReplaySession;
    /// <summary>Projektordner mit Leerzeichen, Umlaut und Euro-Zeichen im Namen.</summary>
    function ProjectFolder: string;
    /// <summary>Schreibt uDemo (Sonderzeichen), uNutzer, DemoProj.dpr/.dproj und dpcc.json nach AFolder.</summary>
    procedure WriteProject(const AFolder: string);
    /// <summary>Öffnet uDemo unter AUri und prüft Completion, resolve (AResolve), Hover, Signaturhilfe, Definition,
    /// Deklaration, Dokumentsymbole und ein didChange mit Bereich; ALabelDetails: Der Client meldet
    /// labelDetailsSupport.</summary>
    procedure ExerciseDemoUnit(const AUri: string; ALabelDetails, AResolve: Boolean);
    /// <summary>initialize mit AParams; prüft positionEncoding utf-16 und kein experimental.</summary>
    procedure InitializeGeneric(AParams: TJSONObject);
  public
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>VS Code 1.150.0 (Mitschnitt): Fortschritt, Pull mit Anmeldung, labelDetails, Snippets, resolve.
    /// </summary>
    [Test]
    procedure VsCodeSession;
    /// <summary>Neovim 0.11.0 (Profil von pytest-lsp, Hülle nachgebaut): utf-16 trotz utf-8 an erster Stelle,
    /// Pull ohne Anmeldung, keine labelDetails, URI file:///C:/….</summary>
    [Test]
    procedure NeovimSession;
    /// <summary>Vier Schreibweisen desselben Ordners: ein Arbeitsbereich, die Antwort nennt die Datei wie geöffnet.
    /// </summary>
    [Test]
    procedure UriSpellingsShareOneWorkspace;
    /// <summary>Ordner und Datei als UNC-Pfad (\\Rechnername\X$\…).</summary>
    [Test]
    procedure UncPathDocument;
    /// <summary>\\localhost\X$\… behält über file://localhost/ den Server; file://localhost/c:/… bleibt lokal.
    /// </summary>
    [Test]
    procedure UncOnLocalhostKeepsServer;
    /// <summary>F1, F4, F5: Generic ohne Fähigkeiten bekommt den Hover als Klartext (MarkupContent) ohne "dpcc" und
    /// nur SymbolKind 1 bis 18; mit Opt-in den Zusatz "dpcc"; das Plugin alles wie bisher (String und "dpcc").
    /// </summary>
    [Test]
    procedure HoverFollowsClient;
    /// <summary>Definition in eine nicht geöffnete Unit: URI mit %20, UTF-8 für ü und €.</summary>
    [Test]
    procedure TargetUriOfClosedUnit;
  end;

  [TestFixture]
  TLspCapabilitySnapshotTests = class
  private
    FFolder: string;
    FOldCacheRoot: string;
    FOldAppData: string;
    /// <summary>Startet den Server, schickt initialize mit AParams (wird freigegeben) und vergleicht die
    /// capabilities der Antwort mit AExpected; schreibt im Erneuerungsmodus den Block für AName.</summary>
    procedure Check(const AName, AExpected: string; AParams: TJSONObject);
  public
    [SetupFixture]
    procedure WarmUp;
    [TearDownFixture]
    procedure WriteRenewal;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>RAD Studio (Dialekt, eingefroren): initialize wie die IDE.</summary>
    [Test]
    procedure RadStudioCapabilities;
    /// <summary>Plugin: initialize aus TLspSessionJson, wie es das Plugin baut.</summary>
    [Test]
    procedure DpccPluginCapabilities;
    [Test]
    procedure GenericVsCodeCapabilities;
    [Test]
    procedure GenericNeovimCapabilities;
    [Test]
    procedure GenericEmptyCapabilities;
    [Test]
    procedure GenericOptInCapabilities;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  System.Generics.Defaults,
  System.Math,
  Winapi.Windows,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Logging.Providers.Logger,
  dpcc.Common.Index.Adapters.CacheDirectory,
  dpcc.Core.Lsp.Session.Json,
  Shell.Workspace,
  Shell.Composition.Workspaces;

{$I Shell.LspServer.GenericClients.Templates.inc}

{$I Shell.LspServer.GenericClients.Snapshots.inc}

const
  cIndexWaitMs = 60000;
  cNoLibrary = '{"index": {"exclude": ["**"]}}';
  cFolderName = 'Prüf Ordner mit Leerzeichen €';
  /// <summary>Surrogatpaar U+1D11E (Notenschlüssel): zwei UTF-16-Codeeinheiten, vier Bytes in UTF-8.</summary>
  cClef = #$D834#$DD1E;
  /// <summary>Zeile 33 von cDemoUnit: ä, € und das Surrogatpaar vor dem Aufruf.</summary>
  cCallLine = 33;
  /// <summary>Spalte von "Doppelt" in cCallLine in UTF-16 (2 Leerzeichen, {, ä, €, zwei für U+1D11E, }, Leerzeichen,
  /// "D."); in Codepunkten wären es 10, in UTF-8-Bytes 16.</summary>
  cMemberColumn = 11;
  /// <summary>Zeile von "/// &lt;" (XML-Doku vor Starte).</summary>
  cXmlDocLine = 12;
  cDemoUnit =
    'unit uDemo;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'type'#10 +
    '  TDemo = class'#10 +
    '  public'#10 +
    '    {ä€' + cClef + '} FWärme: Integer;'#10 +
    '    function Doppelt(const A: Integer): Integer;'#10 +
    '    procedure Leeren;'#10 +
    '  end;'#10 +
    ''#10 +
    '/// <'#10 +
    'procedure Starte;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'function TDemo.Doppelt(const A: Integer): Integer;'#10 +
    'begin'#10 +
    '  Result := A * 2;'#10 +
    'end;'#10 +
    ''#10 +
    'procedure TDemo.Leeren;'#10 +
    'begin'#10 +
    '  FWärme := 0;'#10 +
    'end;'#10 +
    ''#10 +
    'procedure Starte;'#10 +
    'var'#10 +
    '  D: TDemo;'#10 +
    'begin'#10 +
    '  D := TDemo.Create;'#10 +
    '  D.Leeren;'#10 +
    '  {ä€' + cClef + '} D.Doppelt(1);'#10 +
    '  D.Free;'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  cUserUnit =
    'unit uNutzer;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'uses'#10 +
    '  uDemo;'#10 +
    ''#10 +
    'procedure Nutze;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'procedure Nutze;'#10 +
    'var'#10 +
    '  X: TDemo;'#10 +
    'begin'#10 +
    '  X := TDemo.Create;'#10 +
    '  X.Free;'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  cDpr = 'program DemoProj;'#13#10#13#10'uses'#13#10'  uDemo in ''uDemo.pas'','#13#10 +
    '  uNutzer in ''uNutzer.pas'';'#13#10#13#10'begin'#13#10'end.'#13#10;
  cDproj =
    '<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">'#13#10 +
    '    <PropertyGroup>'#13#10 +
    '        <ProjectGuid>{5B0C3E72-9A41-4D6E-8F25-6C1D0A7B3E94}</ProjectGuid>'#13#10 +
    '        <MainSource>DemoProj.dpr</MainSource>'#13#10 +
    '        <Base>True</Base>'#13#10 +
    '        <Config Condition="''$(Config)''==''''">Debug</Config>'#13#10 +
    '        <Platform Condition="''$(Platform)''==''''">Win32</Platform>'#13#10 +
    '        <TargetedPlatforms>1</TargetedPlatforms>'#13#10 +
    '        <AppType>Console</AppType>'#13#10 +
    '    </PropertyGroup>'#13#10 +
    '    <ItemGroup>'#13#10 +
    '        <DelphiCompile Include="$(MainSource)">'#13#10 +
    '            <MainSource>MainSource</MainSource>'#13#10 +
    '        </DelphiCompile>'#13#10 +
    '        <DCCReference Include="uDemo.pas"/>'#13#10 +
    '        <DCCReference Include="uNutzer.pas"/>'#13#10 +
    '    </ItemGroup>'#13#10 +
    '</Project>'#13#10;
  /// <summary>Wie die RAD-Studio-IDE (Shell.LspServer.Host.Tests, gemessenes Format vom 27.11.2026).</summary>
  cRadStudioParams =
    '{"processId":0,"rootUri":"file:///","clientInfo":{"name":"RAD Studio"},"initializationOptions":' +
    '{"serverType":"controller","agentCount":2,"returnDccFlags":true,"returnHoverModel":true,' +
    '"storeProjectSettings":false},"capabilities":{"textDocument":{"hover":{"contentFormat":["plaintext"]},' +
    '"completion":{"completionItem":{"snippetSupport":false,"documentationFormat":["plaintext"]}},' +
    '"signatureHelp":{"signatureInformation":{"documentationFormat":["plaintext"]}},"documentSymbol":' +
    '{"hierarchicalDocumentSymbolSupport":true}}}}';
  cSnapshotVariable = 'DPCC_CAPS_SNAPSHOT_OUT';
  cSnapshotFile = 'Shell.LspServer.GenericClients.Snapshots.inc';
  cSnapshotNames: array[0..5] of string = ('cSnapshotRadStudio', 'cSnapshotDpccPlugin', 'cSnapshotGenericVsCode',
    'cSnapshotGenericNeovim', 'cSnapshotGenericEmpty', 'cSnapshotGenericOptIn');
  /// <summary>Kopf der erneuerten Snapshot-Datei, gleich dem Kopf der eingebundenen.</summary>
  cSnapshotHeader =
    '// Soll-Stände der capabilities aus der Antwort auf initialize je Profil (E6.2), eingebunden in'#13#10 +
    '// Shell.LspServer.GenericClients.Tests. Eine Zeile je Blatt im Format Pfad=JSON-Wert, Schlüssel sortiert.'#13#10 +
    '// Nicht von Hand pflegen, sondern neu erzeugen (siehe TLspCapabilitySnapshotTests): DPCC_CAPS_SNAPSHOT_OUT ' +
    'auf einen'#13#10 +
    '// Ordner setzen, die Fixture laufen lassen, die dort geschriebene Datei über diese kopieren und den ' +
    'Unterschied'#13#10 +
    '// durchsehen. RAD Studio ist eingefroren: Sein Stand ändert sich nur mit ausdrücklicher Entscheidung.'#13#10 +
    #13#10 +
    'const'#13#10;

type
  TReplayServerThread = class(TThread)
  private
    FHost: TLspServerHost;
    FResult: PInteger;
  protected
    procedure Execute; override;
  public
    constructor Create(AHost: TLspServerHost; AResult: PInteger);
  end;

  TReplayReaderThread = class(TThread)
  private
    FInput: TStream;
    FLog: TLspReplayLog;
  protected
    procedure Execute; override;
  public
    constructor Create(AInput: TStream; ALog: TLspReplayLog);
    destructor Destroy; override;
  end;

procedure SetProcessVariable(const AName, AValue: string);
begin
  if AValue = '' then
  begin
    Winapi.Windows.SetEnvironmentVariable(PChar(AName), nil);
  end
  else
  begin
    Winapi.Windows.SetEnvironmentVariable(PChar(AName), PChar(AValue));
  end;
end;

/// <summary>Eigener Temp-Ordner mit Cache und AppData nur für diesen Prozess (wie Shell.LspServer.Host.Tests).
/// </summary>
procedure EnterTestFolder(out AFolder, AOldCacheRoot, AOldAppData: string);
begin
  AFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-generic-%d-%d', [GetCurrentProcessId,
    TThread.GetTickCount64]));
  ForceDirectories(TPath.Combine(AFolder, 'Cache'));
  ForceDirectories(TPath.Combine(AFolder, 'AppData'));
  AOldCacheRoot := System.SysUtils.GetEnvironmentVariable(TIndexCacheDirectory.cRootVariable);
  AOldAppData := System.SysUtils.GetEnvironmentVariable('APPDATA');
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, TPath.Combine(AFolder, 'Cache'));
  SetProcessVariable('APPDATA', TPath.Combine(AFolder, 'AppData'));
end;

procedure LeaveTestFolder(const AFolder, AOldCacheRoot, AOldAppData: string);
begin
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, AOldCacheRoot);
  SetProcessVariable('APPDATA', AOldAppData);
  try
    TDirectory.Delete(AFolder, True);
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
end;

function Parse(const AText: string): TJSONObject;
var
  mValue: TJSONValue;
begin
  mValue := TJSONObject.ParseJSONValue(AText);
  if not (mValue is TJSONObject) then
  begin
    mValue.Free;
    raise Exception.Create('Kein JSON-Objekt: ' + AText);
  end;
  Result := TJSONObject(mValue);
end;

/// <summary>AText als JSON-Zeichenkette mit Anführungszeichen.</summary>
function JsonText(const AText: string): string;
var
  mValue: TJSONString;
begin
  mValue := TJSONString.Create(AText);
  try
    Result := mValue.ToJSON([TJSONAncestor.TJSONOutputOption.EncodeBelow32]);
  finally
    mValue.Free;
  end;
end;

/// <summary>file-URI, wie Neovim sie bildet (vim.uri_from_fname): Laufwerk wie im Pfad, ":" unkodiert, sonst
/// Prozentkodierung der UTF-8-Bytes außer Buchstaben, Ziffern und -._~/ (NACHGEBAUT, nicht mitgeschnitten).</summary>
function NeovimUri(const APath: string): string;
var
  mByte: Byte;
begin
  Result := 'file:///';
  for mByte in TEncoding.UTF8.GetBytes(StringReplace(APath, '\', '/', [rfReplaceAll])) do
  begin
    if CharInSet(Char(mByte), ['A'..'Z', 'a'..'z', '0'..'9', '-', '.', '_', '~', '/', ':']) then
    begin
      Result := Result + Char(mByte);
    end
    else
    begin
      Result := Result + '%' + IntToHex(mByte, 2);
    end;
  end;
end;

/// <summary>initialize wie VS Code 1.150.0: Hülle wie im Mitschnitt, Ordner AFolder in der Schreibweise von VS Code.
/// </summary>
function VsCodeParams(const AFolder: string): TJSONObject;
var
  mUri: string;
begin
  mUri := TDocumentUris.FromPath(AFolder);
  Result := Parse(Format('{"processId":%d,"clientInfo":%s,"locale":"en","rootPath":%s,"rootUri":"%s",' +
    '"capabilities":%s,"initializationOptions":{"settings":{"dpcc":{"projectFile":null,"delphiVersion":null,' +
    '"rtlSourcePath":null}}},"trace":"verbose","workspaceFolders":[{"uri":"%s","name":%s}]}',
    [GetCurrentProcessId, cVsCodeClientInfo, JsonText(AFolder), mUri, cVsCodeCapabilities, mUri,
    JsonText(ExtractFileName(AFolder))]));
end;

/// <summary>initialize wie Neovim 0.11.0: capabilities aus dem Profil, Hülle NACHGEBAUT.</summary>
function NeovimParams(const AFolder: string): TJSONObject;
var
  mUri: string;
begin
  mUri := NeovimUri(AFolder);
  Result := Parse(Format('{"processId":%d,"rootPath":%s,"rootUri":"%s","clientInfo":%s,"capabilities":%s,' +
    '"trace":"off","workspaceFolders":[{"uri":"%s","name":%s}],"workDoneToken":"1"}',
    [GetCurrentProcessId, JsonText(AFolder), mUri, cNeovimClientInfo, cNeovimCapabilities, mUri,
    JsonText(AFolder)]));
end;

/// <summary>Fremder Client ohne Namen aus der Liste, mit leeren capabilities und AOptions.</summary>
function PlainParams(const AFolder, AOptions: string): TJSONObject;
var
  mUri: string;
begin
  mUri := TDocumentUris.FromPath(AFolder);
  Result := Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":[{"uri":"%s","name":"Projekt"}],' +
    '"clientInfo":{"name":"Testclient"},"initializationOptions":%s,"capabilities":{}}', [mUri, mUri, AOptions]));
end;

function PositionParams(const AUri: string; ALine, ACharacter: Integer): TJSONObject;
begin
  Result := Parse(Format('{"textDocument":{"uri":%s},"position":{"line":%d,"character":%d}}',
    [JsonText(AUri), ALine, ACharacter]));
end;

function OpenParams(const AUri, AText: string): TJSONObject;
var
  mDocument: TJSONObject;
begin
  mDocument := TJSONObject.Create;
  mDocument.AddPair('uri', AUri);
  mDocument.AddPair('languageId', 'pascal');
  mDocument.AddPair('version', TJSONNumber.Create(1));
  mDocument.AddPair('text', AText);
  Result := TJSONObject.Create(TJSONPair.Create('textDocument', mDocument));
end;

/// <summary>Eintrag mit label ALabel aus den items von AResponse; nil ohne.</summary>
function ItemNamed(AResponse: TJSONObject; const ALabel: string): TJSONObject;
var
  mItems: TJSONArray;
  mItem: TJSONValue;
begin
  Result := nil;
  if not AResponse.TryGetValue<TJSONArray>('result.items', mItems) then
  begin
    Exit;
  end;
  for mItem in mItems do
  begin
    if (mItem is TJSONObject) and (TJSONObject(mItem).GetValue<string>('label', '') = ALabel) then
    begin
      Exit(TJSONObject(mItem));
    end;
  end;
end;

/// <summary>"\" und Anführungszeichen maskiert wie in JSON (die Werte der Capabilities sind ASCII).</summary>
function Escaped(const AText: string): string;
begin
  Result := StringReplace(StringReplace(AText, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]);
end;

/// <summary>Ein Blatt je Zeile (Pfad=JSON-Wert), Schlüssel ordinal sortiert; leere Objekte und Listen als {} und [].
/// </summary>
procedure Flatten(AValue: TJSONValue; const APath: string; ALines: TStrings);
var
  mNames: TArray<string>;
  mPair: TJSONPair;
  mName, mPath: string;
  mIndex: Integer;
begin
  if AValue is TJSONObject then
  begin
    if TJSONObject(AValue).Count = 0 then
    begin
      ALines.Add(APath + '={}');
    end;
    mNames := nil;
    for mPair in TJSONObject(AValue) do
    begin
      mNames := mNames + [mPair.JsonString.Value];
    end;
    TArray.Sort<string>(mNames, TComparer<string>.Construct(
      function(const ALeft, ARight: string): Integer
      begin
        Result := CompareStr(ALeft, ARight);
      end));
    for mName in mNames do
    begin
      mPath := mName;
      if APath <> '' then
      begin
        mPath := APath + '.' + mName;
      end;
      Flatten(TJSONObject(AValue).GetValue(mName), mPath, ALines);
    end;
  end
  else if AValue is TJSONArray then
  begin
    if TJSONArray(AValue).Count = 0 then
    begin
      ALines.Add(APath + '=[]');
    end;
    for mIndex := 0 to TJSONArray(AValue).Count - 1 do
    begin
      Flatten(TJSONArray(AValue).Items[mIndex], Format('%s[%d]', [APath, mIndex]), ALines);
    end;
  end
  else if (AValue is TJSONString) and not (AValue is TJSONNumber) then
  begin
    ALines.Add(APath + '="' + Escaped(AValue.Value) + '"');
  end
  else
  begin
    // Zahl, true, false, null.
    ALines.Add(APath + '=' + AValue.ToJSON);
  end;
end;

/// <summary>Flatten als Text, jede Zeile mit #10 abgeschlossen (Format der Snapshot-Konstanten).</summary>
function FlatText(AValue: TJSONValue): string;
var
  mLines: TStringList;
  mLine: string;
begin
  Result := '';
  mLines := TStringList.Create;
  try
    Flatten(AValue, '', mLines);
    for mLine in mLines do
    begin
      Result := Result + mLine + #10;
    end;
  finally
    mLines.Free;
  end;
end;

/// <summary>Zeilen nur im Soll (-) und nur im Ist (+); '' bei Gleichheit.</summary>
function LineDiff(const AExpected, AActual: string): string;
var
  mExpected, mActual: TArray<string>;
  mLine: string;
begin
  Result := '';
  mExpected := AExpected.Split([#10], TStringSplitOptions.ExcludeEmpty);
  mActual := AActual.Split([#10], TStringSplitOptions.ExcludeEmpty);
  for mLine in mExpected do
  begin
    if not MatchStr(mLine, mActual) then
    begin
      Result := Result + '- ' + mLine + #13#10;
    end;
  end;
  for mLine in mActual do
  begin
    if not MatchStr(mLine, mExpected) then
    begin
      Result := Result + '+ ' + mLine + #13#10;
    end;
  end;
  if (Result = '') and (AExpected <> AActual) then
  begin
    Result := 'Reihenfolge oder doppelte Zeilen anders' + #13#10;
  end;
end;

/// <summary>Block einer Snapshot-Konstanten im Format der eingebundenen Datei (CRLF).</summary>
function SnapshotBlock(const AName, AFlat: string): string;
var
  mLines: TArray<string>;
  mIndex: Integer;
begin
  Result := '  ' + AName + ' ='#13#10;
  mLines := AFlat.Split([#10], TStringSplitOptions.ExcludeEmpty);
  for mIndex := 0 to High(mLines) do
  begin
    Result := Result + '    ''' + StringReplace(mLines[mIndex], '''', '''''', [rfReplaceAll]) + '''#10' +
      IfThen(mIndex < High(mLines), ' +', ';') + #13#10;
  end;
end;

{ TLspReplayLog }

constructor TLspReplayLog.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FItems := TList<string>.Create;
end;

destructor TLspReplayLog.Destroy;
begin
  FItems.Free;
  FLock.Free;
  inherited;
end;

procedure TLspReplayLog.Add(const AText: string);
begin
  TMonitor.Enter(FLock);
  try
    FItems.Add(AText);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TLspReplayLog.Snapshot: TArray<string>;
begin
  TMonitor.Enter(FLock);
  try
    Result := FItems.ToArray;
  finally
    TMonitor.Exit(FLock);
  end;
end;

{ TReplayServerThread }

constructor TReplayServerThread.Create(AHost: TLspServerHost; AResult: PInteger);
begin
  FHost := AHost;
  FResult := AResult;
  inherited Create(False);
end;

procedure TReplayServerThread.Execute;
begin
  try
    FResult^ := FHost.Run;
  except
    on Exception do
      FResult^ := -1;
  end;
end;

{ TReplayReaderThread }

constructor TReplayReaderThread.Create(AInput: TStream; ALog: TLspReplayLog);
begin
  FInput := AInput;
  FLog := ALog;
  inherited Create(False);
end;

destructor TReplayReaderThread.Destroy;
begin
  inherited;
  FInput.Free;
end;

/// <summary>Nimmt einen vollständigen Rahmen vom Anfang von ABuffer; False, solange er nicht ganz da ist.</summary>
function TakeFrame(var ABuffer: TBytes; out AText: string): Boolean;
var
  mHeaderEnd, mIndex, mLength, mTotal: Integer;
  mLine: string;
begin
  AText := '';
  mHeaderEnd := -1;
  for mIndex := 0 to Length(ABuffer) - 4 do
  begin
    if (ABuffer[mIndex] = 13) and (ABuffer[mIndex + 1] = 10) and (ABuffer[mIndex + 2] = 13) and
      (ABuffer[mIndex + 3] = 10) then
    begin
      mHeaderEnd := mIndex;
      Break;
    end;
  end;
  if mHeaderEnd < 0 then
  begin
    Exit(False);
  end;
  mLength := -1;
  for mLine in TEncoding.ASCII.GetString(ABuffer, 0, mHeaderEnd).Split([#13#10]) do
  begin
    if StartsText('Content-Length:', mLine) then
    begin
      mLength := StrToInt(Trim(Copy(mLine, Length('Content-Length:') + 1, MaxInt)));
    end;
  end;
  mTotal := mHeaderEnd + 4 + mLength;
  if (mLength < 0) or (Length(ABuffer) < mTotal) then
  begin
    Exit(False);
  end;
  AText := TEncoding.UTF8.GetString(ABuffer, mHeaderEnd + 4, mLength);
  ABuffer := Copy(ABuffer, mTotal, MaxInt);
  Result := True;
end;

procedure TReplayReaderThread.Execute;
var
  mChunk: array[0..8191] of Byte;
  mBuffer: TBytes;
  mRead, mStart: Integer;
  mText: string;
begin
  mBuffer := nil;
  while True do
  begin
    mRead := FInput.Read(mChunk, SizeOf(mChunk));
    if mRead <= 0 then
    begin
      Break;
    end;
    mStart := Length(mBuffer);
    SetLength(mBuffer, mStart + mRead);
    Move(mChunk[0], mBuffer[mStart], mRead);
    while TakeFrame(mBuffer, mText) do
    begin
      FLog.Add(mText);
    end;
  end;
end;

{ TLspReplaySession }

constructor TLspReplaySession.Create;
var
  mLogger: TLogger;
begin
  inherited Create;
  FExitCode := -2;
  FAnswered := TStringList.Create;
  FLog := TLspReplayLog.Create;
  FToServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 0);
  FFromServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 10000);
  FClientOutput := TShellMemoryPipe.WriteStream(FToServer);
  mLogger := TLogger.Create;
  FLogger := mLogger;
  FHost := TLspServerHost.Create(TShellMemoryPipe.ReadStream(FToServer), TShellMemoryPipe.WriteStream(FFromServer),
    True, FLogger);
  // Wie TLspServerMain.Run (E4.2): Warnungen und Fehler als window/logMessage an den fremden Client.
  mLogger.AddSink(FHost.ClientLog, TLspServerHost.cClientLogLevel);
  FReader := TReplayReaderThread.Create(TShellMemoryPipe.ReadStream(FFromServer), FLog);
  FServerThread := TReplayServerThread.Create(FHost, @FExitCode);
end;

destructor TLspReplaySession.Destroy;
begin
  Stop(20000);
  inherited;
end;

function TLspReplaySession.IndexIdle: Boolean;
begin
  Result := (FHost = nil) or (FHost.Root = nil) or ((FHost.Root.Parts.Core.Workspaces.IndexLoading < 0) and
    not FHost.Root.Parts.Core.Workspaces.ProjectIndexPending);
end;

function TLspReplaySession.Stop(ATimeoutMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  Result := True;
  if FServerThread = nil then
  begin
    Exit;
  end;
  // Erst abbauen, wenn kein Aufbau mehr läuft (wie Shell.LspServer.Host.Tests).
  mStarted := TThread.GetTickCount64;
  while not IndexIdle and (TThread.GetTickCount64 - mStarted < cIndexWaitMs) do
  begin
    TThread.Sleep(50);
  end;
  mStarted := TThread.GetTickCount64;
  while not FServerThread.Finished and (TThread.GetTickCount64 - mStarted < ATimeoutMs) do
  begin
    TThread.Sleep(20);
  end;
  Result := FServerThread.Finished;
  FToServer.Close;
  FServerThread.WaitFor;
  FreeAndNil(FServerThread);
  FreeAndNil(FHost);
  FLogger := nil;
  TLspServerHost.ReleaseProcessState;
  FFromServer.Close;
  FReader.WaitFor;
  FreeAndNil(FReader);
  FreeAndNil(FClientOutput);
  FToServer := nil;
  FFromServer := nil;
  FreeAndNil(FLog);
  FreeAndNil(FAnswered);
end;

procedure TLspReplaySession.SendText(const AJson: string);
var
  mBody, mBytes: TBytes;
begin
  mBody := TEncoding.UTF8.GetBytes(AJson);
  mBytes := TEncoding.ASCII.GetBytes(Format('Content-Length: %d'#13#10#13#10, [Length(mBody)])) + mBody;
  FClientOutput.WriteBuffer(mBytes[0], Length(mBytes));
end;

procedure TLspReplaySession.Request(const AId, AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  mText := 'null';
  if AParams <> nil then
  begin
    try
      mText := AParams.ToJSON([TJSONAncestor.TJSONOutputOption.EncodeBelow32]);
    finally
      AParams.Free;
    end;
  end;
  SendText(Format('{"jsonrpc":"2.0","id":%s,"method":"%s","params":%s}', [AId, AMethod, mText]));
end;

procedure TLspReplaySession.Notify(const AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  try
    mText := AParams.ToJSON([TJSONAncestor.TJSONOutputOption.EncodeBelow32]);
  finally
    AParams.Free;
  end;
  SendText(Format('{"jsonrpc":"2.0","method":"%s","params":%s}', [AMethod, mText]));
end;

function TLspReplaySession.WaitResponse(const AId: string; ATimeoutMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if (mMessage.GetValue('method') = nil) and (mMessage.GetValue('id') <> nil) and
        (mMessage.GetValue('id').ToJSON = AId) then
      begin
        Exit(mMessage);
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > ATimeoutMs;
  Result := nil;
end;

function TLspReplaySession.Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
begin
  Request(AId, AMethod, AParams);
  Result := WaitResponse(AId);
  Assert.IsNotNull(Result, 'Antwort auf ' + AMethod + ' (id ' + AId + ')');
end;

function TLspReplaySession.WaitServerMessage(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Exit(mMessage);
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := nil;
end;

function TLspReplaySession.MessageCount(const AMethod: string): Integer;
var
  mItem: string;
  mMessage: TJSONObject;
begin
  Result := 0;
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Inc(Result);
      end;
    finally
      mMessage.Free;
    end;
  end;
end;

function TLspReplaySession.WaitServerRequest(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if (mMessage.GetValue<string>('method', '') = AMethod) and (mMessage.GetValue('id') <> nil) and
        (FAnswered.IndexOf(mMessage.GetValue('id').ToJSON) < 0) then
      begin
        Exit(mMessage);
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := nil;
end;

procedure TLspReplaySession.Answer(ARequest: TJSONObject; const AResult: string);
begin
  FAnswered.Add(ARequest.GetValue('id').ToJSON);
  SendText(Format('{"jsonrpc":"2.0","id":%s,"result":%s}', [ARequest.GetValue('id').ToJSON, AResult]));
end;

function TLspReplaySession.AnswerServerRequest(const AMethod, AResult: string; AWaitMs: Cardinal): Boolean;
var
  mRequest: TJSONObject;
begin
  mRequest := WaitServerRequest(AMethod, AWaitMs);
  Result := mRequest <> nil;
  if Result then
  begin
    try
      Answer(mRequest, AResult);
    finally
      mRequest.Free;
    end;
  end;
end;

function TLspReplaySession.AnswerConfiguration(AWaitMs: Cardinal): Boolean;
var
  mRequest: TJSONObject;
  mAnswer: string;
  mIndex: Integer;
begin
  mRequest := WaitServerRequest('workspace/configuration', AWaitMs);
  Result := mRequest <> nil;
  if Result then
  begin
    try
      // Wie ein Editor ohne eigene Einstellungen: ein leeres Objekt je Eintrag.
      mAnswer := '';
      for mIndex := 1 to mRequest.GetValue<TJSONArray>('params.items').Count do
      begin
        mAnswer := mAnswer + IfThen(mAnswer <> '', ',') + '{}';
      end;
      Answer(mRequest, '[' + mAnswer + ']');
    finally
      mRequest.Free;
    end;
  end;
end;

function TLspReplaySession.RegisteredMethods: string;
var
  mItem: string;
  mMessage: TJSONObject;
  mRegistration: TJSONValue;
  mMethods: TArray<string>;
begin
  mMethods := nil;
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = 'client/registerCapability' then
      begin
        for mRegistration in mMessage.GetValue<TJSONArray>('params.registrations') do
        begin
          mMethods := mMethods + [mRegistration.GetValue<string>('method')];
        end;
      end;
    finally
      mMessage.Free;
    end;
  end;
  TArray.Sort<string>(mMethods);
  Result := string.Join(',', mMethods);
end;

function TLspReplaySession.WorkspaceCount: Integer;
var
  mRegistry: TShellWorkspaceRegistry;
begin
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    Result := mRegistry.Items.Count;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
end;

function TLspReplaySession.WorkspaceRoots: string;
var
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
begin
  Result := '';
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    for mWorkspace in mRegistry.Items do
    begin
      Result := Result + IfThen(Result <> '', ',') + mWorkspace.Root;
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
end;

function TLspReplaySession.WaitIndexed: Boolean;
var
  mStarted: UInt64;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    if (WorkspaceCount > 0) and IndexIdle then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > cIndexWaitMs;
  Result := False;
end;

procedure TLspReplaySession.Finish;
var
  mResponse: TJSONObject;
begin
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(Stop(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode, 'Exit-Code nach shutdown');
end;

{ TLspGenericClientTests }

procedure TLspGenericClientTests.WarmUp;
begin
  // Einmal ungemessen: Server-Thread, Texttabellen, Parser und Index belegen ihre Einmal-Speicher; der Arbeitsbereich
  // über \\localhost (UncOnLocalhostKeepsServer) ebenso.
  Setup;
  try
    try
      NeovimSession;
    except
      // Scheitert der Lauf, meldet das der Test selbst.
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
  Setup;
  try
    try
      UncOnLocalhostKeepsServer;
    except
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
end;

procedure TLspGenericClientTests.Setup;
begin
  EnterTestFolder(FFolder, FOldCacheRoot, FOldAppData);
  ForceDirectories(ProjectFolder);
  FSession := nil;
end;

procedure TLspGenericClientTests.TearDown;
begin
  FreeAndNil(FSession);
  LeaveTestFolder(FFolder, FOldCacheRoot, FOldAppData);
end;

function TLspGenericClientTests.ProjectFolder: string;
begin
  Result := TPath.Combine(FFolder, cFolderName);
end;

procedure TLspGenericClientTests.WriteProject(const AFolder: string);
begin
  ForceDirectories(AFolder);
  TFile.WriteAllText(TPath.Combine(AFolder, 'uDemo.pas'), cDemoUnit, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(AFolder, 'uNutzer.pas'), cUserUnit, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(AFolder, 'DemoProj.dpr'), cDpr, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(AFolder, 'DemoProj.dproj'), cDproj, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(AFolder, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

procedure TLspGenericClientTests.InitializeGeneric(AParams: TJSONObject);
var
  mResponse: TJSONObject;
begin
  mResponse := FSession.Call('0', 'initialize', AParams);
  try
    Assert.AreEqual('dpcc', mResponse.GetValue<string>('result.serverInfo.name'), 'serverInfo');
    // Der Server zählt immer in UTF-16 und nennt es ausdrücklich (E1.2).
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'kein experimental.dpcc ohne Opt-in');
    // Der Client darf Änderungen mit Bereich schicken; ExerciseDemoUnit tut das.
    Assert.AreEqual(2, mResponse.GetValue<Integer>('result.capabilities.textDocumentSync.change'), 'inkrementell');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.completionProvider.resolveProvider'), 'resolve');
  finally
    mResponse.Free;
  end;
end;

procedure TLspGenericClientTests.ExerciseDemoUnit(const AUri: string; ALabelDetails, AResolve: Boolean);
var
  mResponse, mItem, mResolve: TJSONObject;
  mSymbols, mRange: TJSONArray;
  mLine, mItemText: string;
begin
  // Die Testzeile selbst: "Doppelt" steht in UTF-16 an Spalte 11.
  mLine := cDemoUnit.Split([#10])[cCallLine];
  Assert.AreEqual(cMemberColumn, Pos('Doppelt', mLine) - 1, 'Spalte in UTF-16');
  Assert.AreEqual(cMemberColumn + 5, TEncoding.UTF8.GetByteCount(Copy(mLine, 1, cMemberColumn)), 'Bytes in UTF-8');
  FSession.Notify('textDocument/didOpen', OpenParams(AUri, cDemoUnit));
  // Dokumentsymbole mit children (hierarchicalDocumentSymbolSupport); FWärme steht hinter dem Surrogatpaar.
  FSession.Request('1', 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":%s}}',
    [JsonText(AUri)])));
  mResponse := FSession.WaitResponse('1');
  Assert.IsNotNull(mResponse, 'Antwort auf documentSymbol');
  try
    mSymbols := mResponse.GetValue<TJSONArray>('result');
    Assert.AreEqual('interface', mSymbols.Items[0].GetValue<string>('name'), mResponse.ToJSON);
    mItem := mSymbols.Items[0].GetValue<TJSONObject>('children[0].children[0]');
    Assert.AreEqual('FWärme', mItem.GetValue<string>('name'), 'Umlaut im Namen');
    Assert.AreEqual(7, mItem.GetValue<Integer>('selectionRange.start.line'));
    Assert.AreEqual(11, mItem.GetValue<Integer>('selectionRange.start.character'), 'UTF-16 hinter U+1D11E');
    Assert.AreEqual(17, mItem.GetValue<Integer>('selectionRange.end.character'));
  finally
    mResponse.Free;
  end;
  // Completion nach "D." in der Zeile mit ä, € und Surrogatpaar.
  mResponse := FSession.Call('2', 'textDocument/completion', PositionParams(AUri, cCallLine, cMemberColumn));
  try
    Assert.IsNotNull(ItemNamed(mResponse, 'FWärme'), 'FWärme: ' + mResponse.ToJSON);
    Assert.IsNotNull(ItemNamed(mResponse, 'Leeren'), 'Leeren');
    mItem := ItemNamed(mResponse, 'Doppelt');
    Assert.IsNotNull(mItem, 'Doppelt');
    if ALabelDetails then
    begin
      Assert.AreEqual('(…)', mItem.GetValue<string>('labelDetails.detail'), 'labelDetails mit Support');
      Assert.AreEqual('Integer', mItem.GetValue<string>('labelDetails.description'));
    end
    else
    begin
      Assert.IsNull(mItem.FindValue('labelDetails'), 'keine labelDetails ohne Support');
    end;
    mItemText := mItem.ToJSON([TJSONAncestor.TJSONOutputOption.EncodeBelow32]);
  finally
    mResponse.Free;
  end;
  if AResolve then
  begin
    // Der Client schickt den Eintrag zurück, wie er ihn bekam (mit data).
    mResolve := FSession.Call('3', 'completionItem/resolve', Parse(mItemText));
    try
      Assert.IsNull(mResolve.FindValue('error'), 'resolve ohne Fehler: ' + mResolve.ToJSON);
      Assert.AreEqual('Doppelt', mResolve.GetValue<string>('result.label'), 'resolve beantwortet');
    finally
      mResolve.Free;
    end;
  end;
  // XML-Doku nach "/// <": Snippets nur mit snippetSupport (beide Clients melden ihn).
  mResponse := FSession.Call('4', 'textDocument/completion', PositionParams(AUri, cXmlDocLine, 5));
  try
    mItem := ItemNamed(mResponse, 'summary');
    Assert.IsNotNull(mItem, 'summary: ' + mResponse.ToJSON);
    Assert.AreEqual(2, mItem.GetValue<Integer>('insertTextFormat'), 'Snippet');
    Assert.AreEqual('summary>$0</summary>', mItem.GetValue<string>('insertText'), 'Platzhalter');
  finally
    mResponse.Free;
  end;
  // Hover als Markdown (contentFormat nennt markdown zuerst).
  mResponse := FSession.Call('5', 'textDocument/hover', PositionParams(AUri, cCallLine, cMemberColumn + 2));
  try
    Assert.AreEqual('markdown', mResponse.GetValue<string>('result.contents.kind'), mResponse.ToJSON);
    Assert.IsTrue(ContainsStr(mResponse.GetValue<string>('result.contents.value'),
      'function Doppelt(const A: Integer): Integer;'), 'Deklaration im Hover');
    // F1: Ohne Opt-in dpccExtensions kein Zusatz "dpcc" (Art, Fundort, absoluter Dateipfad) im Hover.
    Assert.IsNull(mResponse.FindValue('result.dpcc'), 'ohne Opt-in kein Zusatz dpcc: ' + mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  // Signaturhilfe nach "D.Doppelt(": Parameter als Bereich im Label (labelOffsetSupport).
  mResponse := FSession.Call('6', 'textDocument/signatureHelp', PositionParams(AUri, cCallLine, cMemberColumn + 8));
  try
    Assert.AreEqual('function Doppelt(const A: Integer): Integer',
      mResponse.GetValue<string>('result.signatures[0].label'), mResponse.ToJSON);
    mRange := mResponse.GetValue<TJSONArray>('result.signatures[0].parameters[0].label');
    Assert.AreEqual('const A: Integer', Copy(mResponse.GetValue<string>('result.signatures[0].label'),
      mRange.Items[0].AsType<Integer> + 1, mRange.Items[1].AsType<Integer> - mRange.Items[0].AsType<Integer>),
      'Bereich [Anfang, Ende) im Label');
    Assert.AreEqual(0, mResponse.GetValue<Integer>('result.activeParameter'));
  finally
    mResponse.Free;
  end;
  // Definition: Location[] (linkSupport erlaubt LocationLink, verlangt es nicht), URI wie geöffnet.
  mResponse := FSession.Call('7', 'textDocument/definition', PositionParams(AUri, cCallLine, cMemberColumn + 2));
  try
    Assert.AreEqual(AUri, mResponse.GetValue<string>('result[0].uri'), 'URI wie vom Client');
    Assert.AreEqual(17, mResponse.GetValue<Integer>('result[0].range.start.line'), 'Rumpf von TDemo.Doppelt');
    Assert.AreEqual(15, mResponse.GetValue<Integer>('result[0].range.start.character'));
  finally
    mResponse.Free;
  end;
  mResponse := FSession.Call('8', 'textDocument/declaration', PositionParams(AUri, cCallLine, cMemberColumn + 2));
  try
    Assert.AreEqual(8, mResponse.GetValue<Integer>('result[0].range.start.line'), 'Deklaration in der Klasse');
    Assert.AreEqual(13, mResponse.GetValue<Integer>('result[0].range.start.character'));
  finally
    mResponse.Free;
  end;
  // didChange mit Bereich hinter dem Surrogatpaar: "Doppelt(1)" wird zu "Leeren".
  FSession.Notify('textDocument/didChange', Parse(Format('{"textDocument":{"uri":%s,"version":2},' +
    '"contentChanges":[{"range":{"start":{"line":%d,"character":%d},"end":{"line":%d,"character":%d}},' +
    '"text":"Leeren"}]}', [JsonText(AUri), cCallLine, cMemberColumn, cCallLine, cMemberColumn + 10])));
  mResponse := FSession.Call('9', 'textDocument/hover', PositionParams(AUri, cCallLine, cMemberColumn + 2));
  try
    Assert.IsTrue(ContainsStr(mResponse.GetValue<string>('result.contents.value', ''), 'procedure Leeren;'),
      'Hover nach der Änderung: ' + mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
end;

procedure TLspGenericClientTests.VsCodeSession;
var
  mUri: string;
  mCreate: TJSONObject;
begin
  WriteProject(ProjectFolder);
  FSession := TLspReplaySession.Create;
  InitializeGeneric(VsCodeParams(ProjectFolder));
  FSession.Notify('initialized', TJSONObject.Create);
  // workspace.configuration: Der Server fragt je Ordner. dynamicRegistration bei didChangeWatchedFiles und
  // didChangeConfiguration: Er meldet beide an.
  Assert.IsTrue(FSession.AnswerConfiguration(30000), 'workspace/configuration');
  Assert.IsTrue(FSession.AnswerServerRequest('client/registerCapability', 'null', 10000), 'erste Anmeldung');
  Assert.IsTrue(FSession.AnswerServerRequest('client/registerCapability', 'null', 10000), 'zweite Anmeldung');
  Assert.AreEqual('workspace/didChangeConfiguration,workspace/didChangeWatchedFiles', FSession.RegisteredMethods);
  // window.workDoneProgress: Fortschritt des Projektindex.
  mCreate := FSession.WaitServerMessage('window/workDoneProgress/create', 20000);
  Assert.IsNotNull(mCreate, 'Fortschritt mit window.workDoneProgress');
  mCreate.Free;
  Assert.IsTrue(FSession.AnswerServerRequest('window/workDoneProgress/create', 'null', 1000), 'create beantwortet');
  // URI so, wie VS Code sie schickt: Laufwerk klein, ":" als %3A, Leerzeichen %20, ü und € als UTF-8.
  mUri := TDocumentUris.FromPath(TPath.Combine(ProjectFolder, 'uDemo.pas'));
  Assert.IsTrue(StartsStr('file:///', mUri) and ContainsStr(mUri, '%3A/') and ContainsStr(mUri, '%20') and
    ContainsStr(mUri, 'Pr%C3%BCf') and ContainsStr(mUri, '%E2%82%AC'), mUri);
  ExerciseDemoUnit(mUri, True, True);
  Assert.IsTrue(FSession.WaitIndexed, 'Index fertig');
  FSession.Finish;
end;

procedure TLspGenericClientTests.NeovimSession;
var
  mUri: string;
  mCreate: TJSONObject;
begin
  WriteProject(ProjectFolder);
  FSession := TLspReplaySession.Create;
  // Neovim nennt utf-8 zuerst; der Server bleibt bei utf-16, das in der Liste steht.
  InitializeGeneric(NeovimParams(ProjectFolder));
  FSession.Notify('initialized', TJSONObject.Create);
  Assert.IsTrue(FSession.AnswerConfiguration(30000), 'workspace/configuration');
  mCreate := FSession.WaitServerMessage('window/workDoneProgress/create', 20000);
  Assert.IsNotNull(mCreate, 'Fortschritt mit window.workDoneProgress');
  mCreate.Free;
  mUri := NeovimUri(TPath.Combine(ProjectFolder, 'uDemo.pas'));
  ExerciseDemoUnit(mUri, False, False);
  Assert.IsTrue(FSession.WaitIndexed, 'Index fertig');
  Assert.AreEqual(1, FSession.WorkspaceCount, 'Ordner und Datei in Neovim-Schreibweise: ein Arbeitsbereich');
  // Nach der Antwort auf shutdown steht alles, was der Server davor schrieb, im Protokoll.
  FSession.Request('98', 'shutdown', nil);
  FSession.WaitResponse('98').Free;
  Assert.AreEqual('', FSession.RegisteredMethods, 'ohne dynamicRegistration keine Anmeldung');
  FSession.Notify('exit', TJSONObject.Create);
  Assert.IsTrue(FSession.Stop(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FSession.ExitCode, 'Exit-Code nach shutdown');
end;

procedure TLspGenericClientTests.UriSpellingsShareOneWorkspace;
const
  cNames: array[0..3] of string = ('uDemo', 'uEins', 'uZwei', 'uDrei');
var
  mUris: array[0..3] of string;
  mVsCode, mRest: string;
  mIndex: Integer;
  mResponse: TJSONObject;
begin
  WriteProject(ProjectFolder);
  for mIndex := 1 to High(cNames) do
  begin
    TFile.WriteAllText(TPath.Combine(ProjectFolder, cNames[mIndex] + '.pas'),
      StringReplace(cDemoUnit, 'unit uDemo;', 'unit ' + cNames[mIndex] + ';', []), TEncoding.UTF8);
  end;
  // Schreibweisen derselben Platte: Neovim (C:/), Laufwerk klein mit ":", VS Code mit großem Laufwerk, alles klein
  // kodiert (%3a, %c3%bc).
  mVsCode := TDocumentUris.FromPath(TPath.Combine(ProjectFolder, 'x'));
  Assert.IsTrue(StartsText('file:///', mVsCode) and (Copy(mVsCode, 10, 3) = '%3A'), mVsCode);
  mRest := Copy(mVsCode, 13, Length(mVsCode) - 13);
  mUris[0] := 'file:///' + UpperCase(mVsCode[9]) + ':' + mRest + 'uDemo.pas';
  mUris[1] := 'file:///' + LowerCase(mVsCode[9]) + ':' + mRest + 'uEins.pas';
  mUris[2] := 'file:///' + UpperCase(mVsCode[9]) + '%3A' + mRest + 'uZwei.pas';
  mUris[3] := 'file:///' + LowerCase(mVsCode[9]) + '%3a' + LowerCase(mRest) + 'uDrei.pas';
  // LowerCase änderte auch Buchstaben des Pfads; unter Windows ist das dieselbe Datei.
  FSession := TLspReplaySession.Create;
  InitializeGeneric(NeovimParams(ProjectFolder));
  FSession.Notify('initialized', TJSONObject.Create);
  Assert.IsTrue(FSession.AnswerConfiguration(30000), 'workspace/configuration');
  for mIndex := 0 to High(mUris) do
  begin
    FSession.Notify('textDocument/didOpen', OpenParams(mUris[mIndex], StringReplace(cDemoUnit, 'unit uDemo;',
      'unit ' + cNames[mIndex] + ';', [])));
  end;
  for mIndex := 0 to High(mUris) do
  begin
    mResponse := FSession.Call(IntToStr(10 + mIndex), 'textDocument/completion', PositionParams(mUris[mIndex],
      cCallLine, cMemberColumn));
    try
      Assert.IsNotNull(ItemNamed(mResponse, 'Doppelt'), mUris[mIndex] + ': ' + mResponse.ToJSON);
    finally
      mResponse.Free;
    end;
    mResponse := FSession.Call(IntToStr(20 + mIndex), 'textDocument/definition', PositionParams(mUris[mIndex],
      cCallLine, cMemberColumn + 2));
    try
      Assert.AreEqual(mUris[mIndex], mResponse.GetValue<string>('result[0].uri', ''), 'Antwort nennt die Datei ' +
        'wie geöffnet: ' + mResponse.ToJSON);
      Assert.AreEqual(17, mResponse.GetValue<Integer>('result[0].range.start.line'), mUris[mIndex]);
    finally
      mResponse.Free;
    end;
  end;
  Assert.IsTrue(FSession.WaitIndexed, 'Index fertig');
  Assert.AreEqual(1, FSession.WorkspaceCount, 'alle Schreibweisen im Arbeitsbereich des Ordners');
  FSession.Finish;
end;

procedure TLspGenericClientTests.UncPathDocument;
var
  mShare, mUri, mFolderUri: string;
  mResponse: TJSONObject;
begin
  // \\<Rechnername>\X$\… zeigt auf den Testordner; ohne Verwaltungsfreigabe ist der Fall hier nicht prüfbar.
  // localhost als Server prüft UncOnLocalhostKeepsServer.
  Assert.IsTrue((Length(FFolder) > 2) and (FFolder[2] = ':'), FFolder);
  mShare := System.SysUtils.GetEnvironmentVariable('COMPUTERNAME');
  if mShare = '' then
  begin
    Assert.Pass('Kein Rechnername, UNC nicht geprüft');
  end;
  mShare := '\\' + mShare + '\' + FFolder[1] + '$' + Copy(FFolder, 3, MaxInt);
  WriteProject(TPath.Combine(FFolder, 'UNC Prüf'));
  mShare := TPath.Combine(mShare, 'UNC Prüf');
  if not TFile.Exists(TPath.Combine(mShare, 'uDemo.pas')) then
  begin
    Assert.Pass('Verwaltungsfreigabe nicht erreichbar, UNC nicht geprüft: ' + mShare);
  end;
  mFolderUri := TDocumentUris.FromPath(mShare);
  mUri := TDocumentUris.FromPath(TPath.Combine(mShare, 'uDemo.pas'));
  Assert.IsTrue(StartsText('file://', mUri) and not StartsText('file:///', mUri), 'UNC als Authority: ' + mUri);
  FSession := TLspReplaySession.Create;
  mResponse := FSession.Call('0', 'initialize', Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":' +
    '[{"uri":"%s","name":"UNC"}],"clientInfo":{"name":"Testclient"},"capabilities":{}}', [mFolderUri,
    mFolderUri])));
  mResponse.Free;
  FSession.Notify('initialized', TJSONObject.Create);
  FSession.Notify('textDocument/didOpen', OpenParams(mUri, cDemoUnit));
  mResponse := FSession.Call('1', 'textDocument/completion', PositionParams(mUri, cCallLine, cMemberColumn));
  try
    Assert.IsNotNull(ItemNamed(mResponse, 'Doppelt'), mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  mResponse := FSession.Call('2', 'textDocument/definition', PositionParams(mUri, cCallLine, cMemberColumn + 2));
  try
    Assert.AreEqual(mUri, mResponse.GetValue<string>('result[0].uri', ''), mResponse.ToJSON);
    Assert.IsTrue(SameText(TPath.Combine(mShare, 'uDemo.pas'), TDocumentUris.ToPath(mResponse.GetValue<string>(
      'result[0].uri'))), 'zurück zum UNC-Pfad');
  finally
    mResponse.Free;
  end;
  Assert.IsTrue(FSession.WaitIndexed, 'Index fertig');
  Assert.AreEqual(1, FSession.WorkspaceCount, 'ein Arbeitsbereich');
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(mShare), ExcludeTrailingPathDelimiter(FSession.WorkspaceRoots)),
    'Wurzel des Arbeitsbereichs: ' + FSession.WorkspaceRoots);
  FSession.Finish;
end;

procedure TLspGenericClientTests.UncOnLocalhostKeepsServer;
var
  mShare, mUri: string;
  mResponse: TJSONObject;
begin
  // TDocumentUris.FromPath macht aus \\localhost\C$\… "file://localhost/C%24/…" (so schickt es auch VS Code, dessen
  // fsPath daraus wieder \\localhost\c$\… macht). ToPath liest localhost nur vor einem Laufwerk als lokale Platte
  // (RFC 8089), sonst als Server: Der Hin- und Rückweg behält ihn.
  Assert.AreEqual('\\localhost\C$\Temp\uDemo.pas',
    TDocumentUris.ToPath(TDocumentUris.FromPath('\\localhost\C$\Temp\uDemo.pas')), 'Server bleibt');
  Assert.AreEqual('c:\Temp\uDemo.pas', TDocumentUris.ToPath('file://localhost/c:/Temp/uDemo.pas'), 'lokale Platte');
  Assert.AreEqual('C:\Temp\uDemo.pas', TDocumentUris.ToPath('file://localhost/C%3A/Temp/uDemo.pas'),
    'lokale Platte, ":" kodiert');
  Assert.IsTrue((Length(FFolder) > 2) and (FFolder[2] = ':'), FFolder);
  mShare := '\\localhost\' + FFolder[1] + '$' + Copy(FFolder, 3, MaxInt);
  WriteProject(TPath.Combine(FFolder, 'UNC Prüf'));
  mShare := TPath.Combine(mShare, 'UNC Prüf');
  if not TFile.Exists(TPath.Combine(mShare, 'uDemo.pas')) then
  begin
    Assert.Pass('Verwaltungsfreigabe nicht erreichbar, nur der Hin- und Rückweg geprüft: ' + mShare);
  end;
  mUri := TDocumentUris.FromPath(mShare);
  Assert.IsTrue(StartsText('file://localhost/', mUri), mUri);
  FSession := TLspReplaySession.Create;
  mResponse := FSession.Call('0', 'initialize', Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":' +
    '[{"uri":"%s","name":"UNC"}],"clientInfo":{"name":"Testclient"},"capabilities":{}}', [mUri, mUri])));
  mResponse.Free;
  FSession.Notify('initialized', TJSONObject.Create);
  Assert.IsTrue(FSession.WaitIndexed, 'Arbeitsbereich angelegt');
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(mShare), ExcludeTrailingPathDelimiter(FSession.WorkspaceRoots)),
    'Wurzel mit Server: ' + FSession.WorkspaceRoots);
  FSession.Finish;
end;

procedure TLspGenericClientTests.HoverFollowsClient;

  /// <summary>Hover auf Doppelt und Dokumentsymbole in einer Sitzung mit AParams; der Aufrufer gibt beide frei.
  /// </summary>
  procedure Ask(AParams: TJSONObject; out AHover, ASymbols: TJSONObject);
  var
    mUri: string;
  begin
    mUri := TDocumentUris.FromPath(TPath.Combine(ProjectFolder, 'uDemo.pas'));
    FreeAndNil(FSession);
    FSession := TLspReplaySession.Create;
    FSession.Call('0', 'initialize', AParams).Free;
    FSession.Notify('initialized', TJSONObject.Create);
    FSession.Notify('textDocument/didOpen', OpenParams(mUri, cDemoUnit));
    AHover := FSession.Call('1', 'textDocument/hover', PositionParams(mUri, cCallLine, cMemberColumn + 2));
    ASymbols := FSession.Call('2', 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":%s}}',
      [JsonText(mUri)])));
    FSession.Finish;
  end;

  /// <summary>Höchste Art in ASymbols (auch in children).</summary>
  function MaxKind(AValue: TJSONValue): Integer;
  var
    mItem: TJSONValue;
  begin
    Result := 0;
    if not (AValue is TJSONArray) then
    begin
      Exit;
    end;
    for mItem in TJSONArray(AValue) do
    begin
      if mItem is TJSONObject then
      begin
        Result := Max(Result, TJSONObject(mItem).GetValue<Integer>('kind', 0));
        Result := Max(Result, MaxKind(TJSONObject(mItem).GetValue('children')));
      end;
    end;
  end;

const
  cDeclaration = 'function Doppelt(const A: Integer): Integer;';
var
  mHover, mSymbols: TJSONObject;
begin
  WriteProject(ProjectFolder);
  // Generic ohne Fähigkeiten: Klartext als MarkupContent, ohne Codeblock und ohne "dpcc"; SymbolKind höchstens 18.
  Ask(PlainParams(ProjectFolder, '{}'), mHover, mSymbols);
  try
    Assert.AreEqual('plaintext', mHover.GetValue<string>('result.contents.kind', ''), mHover.ToJSON);
    Assert.IsTrue(ContainsStr(mHover.GetValue<string>('result.contents.value'), cDeclaration), mHover.ToJSON);
    Assert.IsFalse(ContainsStr(mHover.GetValue<string>('result.contents.value'), '```'), 'kein Codeblock');
    Assert.IsNull(mHover.FindValue('result.dpcc'), 'ohne Opt-in kein Zusatz dpcc');
    Assert.IsTrue(mSymbols.GetValue<TJSONArray>('result').Count > 0, mSymbols.ToJSON);
    Assert.IsTrue(MaxKind(mSymbols.GetValue('result')) <= 18, 'SymbolKind ohne valueSet: ' + mSymbols.ToJSON);
  finally
    mHover.Free;
    mSymbols.Free;
  end;
  // Mit Opt-in: der Zusatz dpcc wie bisher, das Format bleibt beim gemeldeten (hier keins: Klartext).
  Ask(PlainParams(ProjectFolder, '{"dpccExtensions":true}'), mHover, mSymbols);
  try
    Assert.AreEqual('plaintext', mHover.GetValue<string>('result.contents.kind', ''), mHover.ToJSON);
    Assert.IsNotNull(mHover.FindValue('result.dpcc'), 'mit Opt-in der Zusatz dpcc: ' + mHover.ToJSON);
  finally
    mHover.Free;
    mSymbols.Free;
  end;
  // Plugin (meldet hover.contentFormat ["plaintext"]): Klartext als String und der Zusatz dpcc wie bisher.
  Ask(TLspSessionJson.InitializeParams([TPath.Combine(ProjectFolder, 'DemoProj.dproj')], '', nil, True, 'de', 0),
    mHover, mSymbols);
  try
    Assert.IsTrue(mHover.FindValue('result.contents') is TJSONString, 'Plugin: contents als String: ' +
      mHover.ToJSON);
    Assert.IsTrue(ContainsStr(mHover.GetValue<string>('result.contents'), cDeclaration), mHover.ToJSON);
    Assert.IsNotNull(mHover.FindValue('result.dpcc'), 'Plugin: Zusatz dpcc');
  finally
    mHover.Free;
    mSymbols.Free;
  end;
end;

procedure TLspGenericClientTests.TargetUriOfClosedUnit;
var
  mUri, mTarget, mExpected: string;
  mResponse: TJSONObject;
  mStarted: UInt64;
  mId: Integer;
begin
  WriteProject(ProjectFolder);
  FSession := TLspReplaySession.Create;
  InitializeGeneric(VsCodeParams(ProjectFolder));
  FSession.Notify('initialized', TJSONObject.Create);
  Assert.IsTrue(FSession.AnswerConfiguration(30000), 'workspace/configuration');
  mUri := TDocumentUris.FromPath(TPath.Combine(ProjectFolder, 'uNutzer.pas'));
  FSession.Notify('textDocument/didOpen', OpenParams(mUri, cUserUnit));
  Assert.IsTrue(FSession.WaitIndexed, 'Index fertig');
  // "TDemo" in "  X := TDemo.Create;" (Zeile 15): Ziel in uDemo, die nicht geöffnet ist; der Index kann noch
  // nachziehen.
  mId := 1;
  mStarted := TThread.GetTickCount64;
  repeat
    mResponse := FSession.Call(IntToStr(mId), 'textDocument/definition', PositionParams(mUri, 15, 9));
    mTarget := mResponse.GetValue<string>('result[0].uri', '');
    try
      if mTarget <> '' then
      begin
        Assert.AreEqual(5, mResponse.GetValue<Integer>('result[0].range.start.line'), 'class TDemo');
        Assert.AreEqual(2, mResponse.GetValue<Integer>('result[0].range.start.character'));
      end;
    finally
      mResponse.Free;
    end;
    Inc(mId);
    if mTarget = '' then
    begin
      TThread.Sleep(200);
    end;
  until (mTarget <> '') or (TThread.GetTickCount64 - mStarted > cIndexWaitMs);
  mExpected := TPath.Combine(ProjectFolder, 'uDemo.pas');
  Assert.AreEqual(TDocumentUris.FromPath(mExpected), mTarget, 'Schreibweise wie VS Code');
  Assert.IsTrue(ContainsStr(mTarget, '%20') and ContainsStr(mTarget, 'Pr%C3%BCf') and
    ContainsStr(mTarget, '%E2%82%AC') and not ContainsStr(mTarget, ' '), 'kodiert: ' + mTarget);
  Assert.IsTrue(SameText(mExpected, TDocumentUris.ToPath(mTarget)), 'zurück zum Pfad');
  FSession.Finish;
end;

{ TLspCapabilitySnapshotTests }

procedure TLspCapabilitySnapshotTests.WarmUp;
begin
  Setup;
  try
    try
      RadStudioCapabilities;
      GenericVsCodeCapabilities;
    except
      // Scheitert der Lauf, meldet das der Test selbst.
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
end;

procedure TLspCapabilitySnapshotTests.Setup;
begin
  EnterTestFolder(FFolder, FOldCacheRoot, FOldAppData);
  ForceDirectories(TPath.Combine(FFolder, 'Projekt'));
  TFile.WriteAllText(TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

procedure TLspCapabilitySnapshotTests.TearDown;
begin
  LeaveTestFolder(FFolder, FOldCacheRoot, FOldAppData);
end;

procedure TLspCapabilitySnapshotTests.Check(const AName, AExpected: string; AParams: TJSONObject);
var
  mSession: TLspReplaySession;
  mResponse: TJSONObject;
  mActual, mOut: string;
begin
  mSession := TLspReplaySession.Create;
  try
    mResponse := mSession.Call('1', 'initialize', AParams);
    try
      Assert.IsNotNull(mResponse.FindValue('result.capabilities'), 'capabilities: ' + mResponse.ToJSON);
      mActual := FlatText(mResponse.FindValue('result.capabilities'));
    finally
      mResponse.Free;
    end;
    mSession.Finish;
  finally
    mSession.Free;
  end;
  mOut := System.SysUtils.GetEnvironmentVariable(cSnapshotVariable);
  if mOut <> '' then
  begin
    TFile.WriteAllText(TPath.Combine(mOut, AName + '.part'), SnapshotBlock(AName, mActual), TEncoding.UTF8);
  end;
  Assert.AreEqual('', LineDiff(AExpected, mActual), AName + ' weicht ab (- fehlt, + neu). Gewollt? Dann neu ' +
    'erzeugen mit ' + cSnapshotVariable + ', siehe Kopf der Unit.');
end;

procedure TLspCapabilitySnapshotTests.WriteRenewal;
var
  mOut, mText, mPart, mName: string;
begin
  mOut := System.SysUtils.GetEnvironmentVariable(cSnapshotVariable);
  if mOut = '' then
  begin
    Exit;
  end;
  mText := cSnapshotHeader;
  for mName in cSnapshotNames do
  begin
    mPart := TPath.Combine(mOut, mName + '.part');
    if not TFile.Exists(mPart) then
    begin
      // Nicht gelaufen: Die Datei bleibt unvollständig und übersetzt nicht; so fällt es auf.
      mText := mText + '  // FEHLT: ' + mName + #13#10;
      Continue;
    end;
    mText := mText + TFile.ReadAllText(mPart, TEncoding.UTF8);
    TFile.Delete(mPart);
  end;
  TFile.WriteAllText(TPath.Combine(mOut, cSnapshotFile), mText, TEncoding.UTF8);
end;

procedure TLspCapabilitySnapshotTests.RadStudioCapabilities;
begin
  Check('cSnapshotRadStudio', cSnapshotRadStudio, Parse(cRadStudioParams));
end;

procedure TLspCapabilitySnapshotTests.DpccPluginCapabilities;
begin
  // Wie das Plugin: ohne Projekte (rootUri null), mit Sprache.
  Check('cSnapshotDpccPlugin', cSnapshotDpccPlugin, TLspSessionJson.InitializeParams([], '', nil, True, 'de', 0));
end;

procedure TLspCapabilitySnapshotTests.GenericVsCodeCapabilities;
begin
  Check('cSnapshotGenericVsCode', cSnapshotGenericVsCode, VsCodeParams(TPath.Combine(FFolder, 'Projekt')));
end;

procedure TLspCapabilitySnapshotTests.GenericNeovimCapabilities;
begin
  Check('cSnapshotGenericNeovim', cSnapshotGenericNeovim, NeovimParams(TPath.Combine(FFolder, 'Projekt')));
end;

procedure TLspCapabilitySnapshotTests.GenericEmptyCapabilities;
begin
  Check('cSnapshotGenericEmpty', cSnapshotGenericEmpty, PlainParams(TPath.Combine(FFolder, 'Projekt'), '{}'));
end;

procedure TLspCapabilitySnapshotTests.GenericOptInCapabilities;
begin
  Check('cSnapshotGenericOptIn', cSnapshotGenericOptIn, PlainParams(TPath.Combine(FFolder, 'Projekt'),
    '{"dpccExtensions":true}'));
end;

initialization
  TDUnitX.RegisterTestFixture(TLspGenericClientTests);
  TDUnitX.RegisterTestFixture(TLspCapabilitySnapshotTests);

end.
