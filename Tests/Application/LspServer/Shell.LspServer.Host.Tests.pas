unit Shell.LspServer.Host.Tests;

// dpcc.LspServer über Streams (Wiedergabe wie die RAD-Studio-IDE, synthetische Daten nach dem am 27.11.2026
// gemessenen Format): initialize mit clientInfo "RAD Studio", initialized, didOpen, zweimal didChangeConfiguration mit
// Projekt, Compiler-Befehlszeile und DLL-Namen, documentSymbol, completion (DCC_Flags, kibitzkind, sortText
// hexadezimal; ohne Eingabe mit der eigenen Unit und Schlüsselwörtern zur Stelle), resolve mit kind als Zeichenkette
// (Eintrag der Liste zurück), signatureHelp mit Klasse in der Kopfzeile und doppelt maskierter documentation, hover als
// HTML-Gerüst, definition, declaration und implementation als ein Location-Objekt,
// unbekannte Methoden (-32601), Anfrage-IDs negativ und groß, shutdown und exit als Anfrage mit id. Dazu ein Client
// ohne Dialekt (Standard-LSP), der Client "dpcc" (das Plugin als Elternprozess der EXE: Installationen getrennt,
// Nachrichten des Servers kommen an), das harte Ende (Eingabe zu ohne shutdown) und exit als Benachrichtigung.
// Client-Profil (E1): Ein fremder Client (Generic) bekommt positionEncoding und nur, was er meldet (kein Fortschritt
// ohne window.workDoneProgress, kein dpcc/noTarget und kein experimental.dpcc ohne Opt-in dpccExtensions).
// Projekt, Caches, Diagnoselog und globale Einstellungen liegen für die Dauer eines Tests in einem eigenen
// Temp-Ordner (DPCC_CACHE_ROOT und APPDATA nur im Testprozess), nie im Profil des Benutzers. dpcc.json schließt
// Such- und Bibliothekspfade aus: Der Test braucht nur die eigene Unit und liest so die RTL nicht ein.

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.Generics.Collections,
  DUnitX.TestFramework,
  Shell.Composition.InProcess,
  Shell.LspServer.Host;

type
  /// <summary>Nachrichten des Servers in der Reihenfolge des Eintreffens; threadsicher.</summary>
  TLspTestLog = class
  private
    FLock: TObject;
    FItems: TList<string>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AText: string);
    function Snapshot: TArray<string>;
  end;

  [TestFixture]
  TLspServerHostTests = class
  private
    FFolder: string;
    FOldCacheRoot: string;
    FOldAppData: string;
    FToServer: IShellMemoryPipe;
    FFromServer: IShellMemoryPipe;
    FHost: TLspServerHost;
    FServerThread: TThread;
    FReader: TThread;
    FLog: TLspTestLog;
    FClientOutput: TStream;
    FExitCode: Integer;
    FUnitFile: string;
    FMainFile: string;
    procedure WriteProject;
    procedure StartServer;
    /// <summary>Wartet auf das Ende von Run (höchstens ATimeoutMs) und baut ab; True, wenn Run endete.</summary>
    function StopServer(ATimeoutMs: Cardinal): Boolean;
    procedure SendText(const AJson: string);
    procedure Request(const AId, AMethod: string; AParams: TJSONValue);
    procedure Notify(const AMethod: string; AParams: TJSONValue);
    /// <summary>Antwort zu AId (als JSON-Text der id); nil nach ATimeoutMs. Der Aufrufer gibt sie frei.</summary>
    function WaitResponse(const AId: string; ATimeoutMs: Cardinal = 20000): TJSONObject;
    function Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
    function InitializeParams(const AClientName: string): TJSONObject;
    /// <summary>initialize eines fremden Clients "Testclient" mit ACapabilities und AOptions (JSON).</summary>
    function GenericParams(const ACapabilities, AOptions: string): TJSONObject;
    /// <summary>Ein Arbeitsbereich ist da und sein Index fertig (höchstens cIndexWaitMs).</summary>
    function WaitIndexed: Boolean;
    /// <summary>Der Server schrieb eine Nachricht mit der Methode AMethod.</summary>
    function LogHas(const AMethod: string): Boolean;
    function Settings: TJSONObject;
    function DocumentParams(const APosition: string): TJSONObject;
    procedure OpenUnit(const AText: string);
    procedure ChangeUnit(const AText: string; AVersion: Integer);
    function UnitUri: string;
    function IndexIdle: Boolean;
  public
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Ganzer Ablauf wie die IDE: Projektdaten kommen an, Strukturansicht, Vervollständigung,
    /// Parameterhilfe, Hover und Sprung im Format der IDE; shutdown und exit mit id beenden mit 0.</summary>
    [Test]
    procedure ReplayRadStudioSession;
    /// <summary>Negative und große IDs kommen unverändert zurück, unbekannte Methoden mit -32601.</summary>
    [Test]
    procedure IdsAndUnknownMethods;
    /// <summary>Anderer Client: Standard-LSP (Capabilities des Servers plus documentSymbolProvider, Markdown); als
    /// Profil Generic mit positionEncoding und ohne experimental.dpcc (E1).</summary>
    [Test]
    procedure StandardClientKeepsLsp;
    /// <summary>Fremder Client ohne Fähigkeiten (Profil Generic): kein window/workDoneProgress/create, kein
    /// $/progress und kein dpcc/noTarget vor der leeren Antwort auf definition.</summary>
    [Test]
    procedure GenericClientGetsOnlyWhatItReports;
    /// <summary>Fremder Client mit window.workDoneProgress und dem Opt-in dpccExtensions: Fortschritt,
    /// experimental.dpcc und dpcc/noTarget kommen an.</summary>
    [Test]
    procedure GenericClientWithOptIn;
    /// <summary>Client "dpcc" (das Plugin startet die EXE als Kindprozess): kein Dialekt, Installationen anderer
    /// Delphi-Versionen getrennt wie beim eingebauten Server, und Nachrichten des Servers mit "method" kommen an
    /// (im Dialekt der IDE würden sie verworfen).</summary>
    [Test]
    procedure PluginClientGetsServerMessages;
    /// <summary>S9: Nach "inherited Ma" kommt die gleichnamige Methode des Vorfahren mit den eigenen Argumenten (und
    /// dem fehlenden ";") als reiner Text (insertText, ohne textEdit), wie ihn die Liste der IDE einsetzen kann.
    /// </summary>
    [Test]
    procedure InheritedCallAsPlainText;
    /// <summary>Eingabe zu ohne shutdown (hartes Ende der IDE): Run endet zügig mit 1.</summary>
    [Test]
    procedure ClosedInputEndsServer;
    /// <summary>exit als Benachrichtigung (ohne id) nach shutdown: Run endet mit 0.</summary>
    [Test]
    procedure ExitNotificationEndsServer;
  end;

  /// <summary>Stufe 4: Im Server-Betrieb kommen Units nie aus der Installation einer anderen Delphi-Version
  /// (gemessen 27.11.2026: Delphi 12 sprang bei TStringList in die Quellen von Delphi 13, weil der Index vor den
  /// Projektdaten der IDE nach der ProjectVersion der .dproj mit 37.0 begann und die gelesenen Units behielt).
  /// </summary>
  [TestFixture]
  TLspServerVersionTests = class
  private
    /// <summary>Aufbau wie ein Arbeitsbereich mit der Installation ARoot (System.Classes darunter); AForeign wie
    /// TIndexRequest.ForeignRoots.</summary>
    procedure Build(AService: TObject; const ARoot, ACacheFile: string; const AForeign: TArray<string>);
  public
    /// <summary>Version der IDE aus dem Pfad von bds.exe: der Installationsordner über bin.</summary>
    [Test]
    procedure IdeVersionFromExe;
    /// <summary>Reihenfolge wie im Server: Start ohne Version der IDE, falsche Vermutung 37.0, dann die richtige
    /// 23.0 aus den Projektdaten: Mit ForeignRoots bleibt keine Unit von 37.0 im Index; ohne (wie früher) bleibt sie.
    /// </summary>
    [Test]
    procedure WrongGuessLeavesNoForeignUnits;
    /// <summary>Ein früher gemischter Projekt-Cache (Units von 37.0 im Cache eines Laufs mit 23.0) gibt sie nicht
    /// mehr weiter; System.Classes kommt aus 23.0.</summary>
    [Test]
    procedure ForeignCacheEntriesAreIgnored;
    /// <summary>Der eingebaute Server des Plugins trennt die Installationen wie dpcc.LspServer.exe (Plugin-Cache
    /// von Delphi 12 vom 17.11.2026 hielt 3746 Units aus Studio\37.0).</summary>
    [Test]
    procedure PluginSeparatesInstallations;
    /// <summary>Ordner der anderen Installation, die das Projekt selbst nennt, bleiben zugelassen; alles andere
    /// darunter ist fremd.</summary>
    [Test]
    procedure KeptFoldersAreNotForeign;
    /// <summary>Wie am 17.11.2026: Ein Projekt aus Studio\37.0 in Delphi 12. Seine Units sind Projektdateien
    /// (ForeignKept) und bleiben samt Cache; nichts wird entfernt oder neu gelesen.</summary>
    [Test]
    procedure ProjectInForeignInstallationKeepsItsUnits;
    /// <summary>Ein gemischter Projekt-Cache wird beim nächsten Aufbau mit ForeignRoots ohne die fremden Units neu
    /// geschrieben, auch wenn keine Unit neu zu lesen war; das Ereignis nennt die Zahl.</summary>
    [Test]
    procedure PollutedCacheIsRewrittenClean;
  end;

  /// <summary>Dateiänderungen des Servers unter Nebenläufigkeit (Review der Packages vom 13.12.2026): Lebensdauer
  /// der Arbeitsbereiche während der Übernahme nach der Tipp-Pause, Ende des Prüflaufs der Ordner vor dem Abbau,
  /// verworfene Editor-Stände nach dem Schließen. Die Tests halten die Threads an festen Stellen an.</summary>
  [TestFixture]
  TShellFileChangesTests = class
  public
    /// <summary>Ein als Nutzer angemeldeter Arbeitsbereich (HoldAll) wird beim Entfernen erst nach Release
    /// freigegeben.</summary>
    [Test]
    procedure HeldWorkspaceIsFreedOnlyAfterRelease;
    /// <summary>Die Übernahme hält an, nachdem sie die Liste kopiert hat; parallel werden beide Ordner entfernt.
    /// Freigegeben wird erst nach der Übernahme, auch wenn sie im zweiten Projekt mit einer Ausnahme endet.
    /// </summary>
    [Test]
    procedure TypedTextHoldsWorkspacesEvenOnException;
    /// <summary>Der Prüflauf hält vor dem Zugriff auf das Register; Stop wartet auf ihn, danach reiht er nichts
    /// ein, ein zweites Stop schadet nicht und kein neuer Lauf beginnt.</summary>
    [Test]
    procedure StopWaitsForRunningScan;
    /// <summary>Der Prüflauf hält beim Einreihen seines Ergebnisses; Stop wartet. Das eingereihte Ergebnis läuft
    /// nach Stop und fasst nichts mehr an.</summary>
    [Test]
    procedure QueuedScanResultDoesNothingAfterStop;
    /// <summary>Schließen während einer laufenden Übernahme: Der Stand der Platte kommt danach, nicht davor.
    /// </summary>
    [Test]
    procedure ClosedWaitsForRunningApply;
    /// <summary>Eine vom Timer schon entnommene Übernahme, deren Datei inzwischen geschlossen ist, wird verworfen;
    /// nach erneutem Ändern gilt die Datei wieder.</summary>
    [Test]
    procedure TakenApplyOfClosedFileIsDiscarded;
    /// <summary>Messung zu den Array-Kopien bei 1.000, 5.000 und 10.000 Änderungen: Anhängen an Arrays gegen Liste
    /// und SetLength. Schreibt dpcc-filechanges-bench.txt in den Temp-Ordner.</summary>
    [Test]
    [Category('Benchmark')]
    procedure CollectingChangesScales;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  System.SyncObjs,
  Winapi.Windows,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Logging.Contract,
  dpcc.Common.Logging.Providers.Logger,
  dpcc.Common.Index.Adapters.CacheDirectory,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Service,
  dpcc.Common.Memory.Phase1.Tests,
  dpcc.Common.Lsp.ClientProfile,
  System.Diagnostics,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Lsp.IndexRefresh,
  Shell.Workspace,
  Shell.Workspace.Setup,
  Shell.Composition.FileChanges,
  Shell.Composition.Workspaces,
  Shell.Composition.CompletionServer;

const
  cIndexWaitMs = 60000;
  cNoLibrary = '{"index": {"exclude": ["**"]}}';
  cUnit =
    'unit uDemo;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'type'#10 +
    '  TDemo = class'#10 +
    '  public'#10 +
    '    FWert: Integer;'#10 +
    '    function Doppelt(const A: Integer): Integer;'#10 +
    '    procedure Leeren;'#10 +
    '  end;'#10 +
    ''#10 +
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
    '  FWert := 0;'#10 +
    'end;'#10 +
    ''#10 +
    'procedure Starte;'#10 +
    'var'#10 +
    '  D: TDemo;'#10 +
    'begin'#10 +
    '  D := TDemo.Create;'#10 +
    '  D.Leeren;'#10 +
    '%s' +
    '  D.Free;'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  /// <summary>Zeile der Einfügestelle %s in cUnit (0-basiert).</summary>
  cInsertLine = 32;
  cDpr = 'program DemoProj;'#13#10#13#10'uses'#13#10'  uDemo in ''uDemo.pas'';'#13#10#13#10'begin'#13#10'end.'#13#10;
  cDproj =
    '<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">'#13#10 +
    '    <PropertyGroup>'#13#10 +
    '        <ProjectGuid>{7D2E8A41-3B6C-4F19-9E07-1C5A2B8D4F60}</ProjectGuid>'#13#10 +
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
    '    </ItemGroup>'#13#10 +
    '</Project>'#13#10;

type
  TServerThread = class(TThread)
  private
    FHost: TLspServerHost;
    FResult: PInteger;
  protected
    procedure Execute; override;
  public
    constructor Create(AHost: TLspServerHost; AResult: PInteger);
  end;

  TReaderThread = class(TThread)
  private
    FInput: TStream;
    FLog: TLspTestLog;
  protected
    procedure Execute; override;
  public
    constructor Create(AInput: TStream; ALog: TLspTestLog);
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

{ TLspTestLog }

constructor TLspTestLog.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FItems := TList<string>.Create;
end;

destructor TLspTestLog.Destroy;
begin
  FItems.Free;
  FLock.Free;
  inherited;
end;

procedure TLspTestLog.Add(const AText: string);
begin
  TMonitor.Enter(FLock);
  try
    FItems.Add(AText);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TLspTestLog.Snapshot: TArray<string>;
begin
  TMonitor.Enter(FLock);
  try
    Result := FItems.ToArray;
  finally
    TMonitor.Exit(FLock);
  end;
end;

{ TServerThread }

constructor TServerThread.Create(AHost: TLspServerHost; AResult: PInteger);
begin
  FHost := AHost;
  FResult := AResult;
  inherited Create(False);
end;

procedure TServerThread.Execute;
begin
  try
    FResult^ := FHost.Run;
  except
    on Exception do
      FResult^ := -1;
  end;
end;

{ TReaderThread }

constructor TReaderThread.Create(AInput: TStream; ALog: TLspTestLog);
begin
  FInput := AInput;
  FLog := ALog;
  inherited Create(False);
end;

destructor TReaderThread.Destroy;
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

procedure TReaderThread.Execute;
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

{ TLspServerHostTests }

procedure TLspServerHostTests.WarmUp;
begin
  // Einmal ungemessen: Server-Thread, Texttabellen, Parser und Index belegen ihre Einmal-Speicher.
  Setup;
  try
    try
      ReplayRadStudioSession;
    except
      // Scheitert der Lauf, meldet das der Test selbst.
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
end;

procedure TLspServerHostTests.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-lspserver-%d-%d', [GetCurrentProcessId,
    TThread.GetTickCount64]));
  ForceDirectories(TPath.Combine(FFolder, 'Cache'));
  ForceDirectories(TPath.Combine(FFolder, 'AppData'));
  ForceDirectories(TPath.Combine(FFolder, 'Projekt'));
  FOldCacheRoot := System.SysUtils.GetEnvironmentVariable(TIndexCacheDirectory.cRootVariable);
  FOldAppData := System.SysUtils.GetEnvironmentVariable('APPDATA');
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, TPath.Combine(FFolder, 'Cache'));
  SetProcessVariable('APPDATA', TPath.Combine(FFolder, 'AppData'));
  FUnitFile := TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'uDemo.pas');
  FMainFile := TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'DemoProj.dpr');
  FExitCode := -2;
end;

procedure TLspServerHostTests.TearDown;
begin
  StopServer(20000);
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, FOldCacheRoot);
  SetProcessVariable('APPDATA', FOldAppData);
  try
    TDirectory.Delete(FFolder, True);
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
end;

procedure TLspServerHostTests.WriteProject;
var
  mDir: string;
begin
  mDir := TPath.Combine(FFolder, 'Projekt');
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(FMainFile, cDpr, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mDir, 'DemoProj.dproj'), cDproj, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mDir, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

procedure TLspServerHostTests.StartServer;
var
  mLogger: ILogger;
begin
  FLog := TLspTestLog.Create;
  FToServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 0);
  FFromServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 10000);
  FClientOutput := TShellMemoryPipe.WriteStream(FToServer);
  mLogger := TLogger.Create;
  FHost := TLspServerHost.Create(TShellMemoryPipe.ReadStream(FToServer), TShellMemoryPipe.WriteStream(FFromServer),
    True, mLogger);
  FReader := TReaderThread.Create(TShellMemoryPipe.ReadStream(FFromServer), FLog);
  FServerThread := TServerThread.Create(FHost, @FExitCode);
end;

function TLspServerHostTests.StopServer(ATimeoutMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  Result := True;
  if FServerThread = nil then
  begin
    Exit;
  end;
  // Erst abbauen, wenn kein Aufbau mehr läuft (wie Shell.Composition.PackageJump.Tests).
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
  // Ende der Eingabe, falls Run noch läuft; dann auf den Thread warten.
  FToServer.Close;
  FServerThread.WaitFor;
  FreeAndNil(FServerThread);
  FreeAndNil(FHost);
  TLspServerHost.ReleaseProcessState;
  FFromServer.Close;
  FReader.WaitFor;
  FreeAndNil(FReader);
  FreeAndNil(FClientOutput);
  FToServer := nil;
  FFromServer := nil;
  FreeAndNil(FLog);
end;

function TLspServerHostTests.IndexIdle: Boolean;
begin
  Result := (FHost = nil) or (FHost.Root = nil) or ((FHost.Root.Parts.Core.Workspaces.IndexLoading < 0) and
    not FHost.Root.Parts.Core.Workspaces.ProjectIndexPending);
end;

procedure TLspServerHostTests.SendText(const AJson: string);
var
  mBody, mBytes: TBytes;
begin
  mBody := TEncoding.UTF8.GetBytes(AJson);
  mBytes := TEncoding.ASCII.GetBytes(Format('Content-Length: %d'#13#10#13#10, [Length(mBody)])) + mBody;
  FClientOutput.WriteBuffer(mBytes[0], Length(mBytes));
end;

procedure TLspServerHostTests.Request(const AId, AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  if AParams = nil then
  begin
    mText := 'null';
  end
  else
  begin
    try
      mText := AParams.ToJSON;
    finally
      AParams.Free;
    end;
  end;
  SendText(Format('{"jsonrpc":"2.0","id":%s,"method":"%s","params":%s}', [AId, AMethod, mText]));
end;

procedure TLspServerHostTests.Notify(const AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  try
    mText := AParams.ToJSON;
  finally
    AParams.Free;
  end;
  SendText(Format('{"jsonrpc":"2.0","method":"%s","params":%s}', [AMethod, mText]));
end;

function TLspServerHostTests.WaitResponse(const AId: string; ATimeoutMs: Cardinal): TJSONObject;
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

function TLspServerHostTests.Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
begin
  Request(AId, AMethod, AParams);
  Result := WaitResponse(AId);
  Assert.IsNotNull(Result, 'Antwort auf ' + AMethod + ' (id ' + AId + ')');
end;

function TLspServerHostTests.InitializeParams(const AClientName: string): TJSONObject;
var
  mCapabilities: string;
begin
  // Wie die IDE: rootUri "file:///", Hover und Doku nur als Klartext.
  mCapabilities := '{"textDocument":{"hover":{"contentFormat":["plaintext"]},"completion":{"completionItem":' +
    '{"snippetSupport":false,"documentationFormat":["plaintext"]}},"signatureHelp":{"signatureInformation":' +
    '{"documentationFormat":["plaintext"]}},"documentSymbol":{"hierarchicalDocumentSymbolSupport":true}}}';
  if AClientName <> 'RAD Studio' then
  begin
    mCapabilities := '{}';
  end;
  Result := Parse(Format('{"processId":0,"rootUri":"file:///","clientInfo":{"name":"%s"},' +
    '"initializationOptions":{"serverType":"controller","agentCount":2,"returnDccFlags":true,' +
    '"returnHoverModel":true,"storeProjectSettings":false},"capabilities":%s}', [AClientName, mCapabilities]));
end;

function TLspServerHostTests.GenericParams(const ACapabilities, AOptions: string): TJSONObject;
begin
  Result := Parse(Format('{"processId":0,"rootUri":"file:///","clientInfo":{"name":"Testclient"},' +
    '"initializationOptions":%s,"capabilities":%s}', [AOptions, ACapabilities]));
end;

function TLspServerHostTests.WaitIndexed: Boolean;
var
  mStarted: UInt64;
  mRegistry: TShellWorkspaceRegistry;
  mCount: Integer;
begin
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  mStarted := TThread.GetTickCount64;
  repeat
    System.TMonitor.Enter(mRegistry.Lock);
    try
      mCount := mRegistry.Items.Count;
    finally
      System.TMonitor.Exit(mRegistry.Lock);
    end;
    if (mCount > 0) and IndexIdle then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > cIndexWaitMs;
  Result := False;
end;

function TLspServerHostTests.LogHas(const AMethod: string): Boolean;
var
  mItem: string;
  mMessage: TJSONObject;
begin
  Result := False;
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Exit(True);
      end;
    finally
      mMessage.Free;
    end;
  end;
end;

function TLspServerHostTests.Settings: TJSONObject;
var
  mFiles, mBrowsing: TJSONArray;
  mInner: TJSONObject;
begin
  // Synthetisch nach dem gemessenen Format (Delphi 13): Pfade der Bibliothek im Studio-Ordner, ein Suchpfad des
  // Projekts, Defines, Namespaces, Aliase.
  mInner := TJSONObject.Create;
  mInner.AddPair('project', TDocumentUris.FromPath(FMainFile));
  mInner.AddPair('dllname', 'dcc32370.dll');
  mInner.AddPair('dccOptions', '-$O- --no-config -Q -TX.exe -AWinTypes=Winapi.Windows;WinProcs=Winapi.Windows ' +
    '-DDEBUG;DEMO -E.\out -I"c:\programme\embarcadero\studio\37.0\lib\Win32\release" -NU.\out\dcu ' +
    '-NSWinapi;System.Win;System; -U"c:\programme\embarcadero\studio\37.0\lib\Win32\release";.\extra -LU');
  mFiles := TJSONArray.Create;
  mFiles.AddElement(TJSONObject.Create.AddPair('name', 'uDemo').AddPair('file', TDocumentUris.FromPath(FUnitFile)));
  mInner.AddPair('projectFiles', mFiles);
  mInner.AddPair('includeDCUsInUsesCompletion', TJSONBool.Create(True));
  mInner.AddPair('enableKeyWordCompletion', TJSONBool.Create(True));
  mBrowsing := TJSONArray.Create;
  mBrowsing.Add('file:///c%3A/programme/embarcadero/studio/37.0/source/rtl/sys');
  mInner.AddPair('browsingPaths', mBrowsing);
  mInner.AddPair('CommonAppData', 'file:///C%3A/Benutzer/Test/AppData/Roaming/Embarcadero/BDS/37.0/');
  Result := TJSONObject.Create(TJSONPair.Create('settings', mInner));
end;

function TLspServerHostTests.UnitUri: string;
begin
  Result := TDocumentUris.FromPath(FUnitFile);
end;

function TLspServerHostTests.DocumentParams(const APosition: string): TJSONObject;
begin
  Result := Parse(Format('{"textDocument":{"uri":"%s"},"position":%s}', [UnitUri, APosition]));
end;

procedure TLspServerHostTests.OpenUnit(const AText: string);
var
  mDocument: TJSONObject;
begin
  mDocument := TJSONObject.Create;
  mDocument.AddPair('uri', UnitUri);
  mDocument.AddPair('languageId', 'pascal');
  mDocument.AddPair('version', TJSONNumber.Create(1));
  mDocument.AddPair('text', AText);
  Notify('textDocument/didOpen', TJSONObject.Create(TJSONPair.Create('textDocument', mDocument)));
end;

procedure TLspServerHostTests.ChangeUnit(const AText: string; AVersion: Integer);
var
  mParams: TJSONObject;
  mChanges: TJSONArray;
begin
  // Wie die IDE: der ganze Text ohne range.
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create.AddPair('uri', UnitUri).AddPair('version',
    TJSONNumber.Create(AVersion)));
  mChanges := TJSONArray.Create;
  mChanges.AddElement(TJSONObject.Create.AddPair('text', AText));
  mParams.AddPair('contentChanges', mChanges);
  Notify('textDocument/didChange', mParams);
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

procedure TLspServerHostTests.ReplayRadStudioSession;
var
  mResponse, mItem, mResolve: TJSONObject;
  mStarted: UInt64;
  mSymbols, mChildren, mItems: TJSONArray;
  mValue: TJSONValue;
  mId, mCount, mWidth: Integer;
  mText, mContents: string;
begin
  WriteProject;
  StartServer;
  mResponse := Call('33554434', 'initialize', InitializeParams('RAD Studio'));
  try
    // Capabilities wie DelphiLSP, aber nur, was der Server kann.
    Assert.AreEqual(1, mResponse.GetValue<Integer>('result.capabilities.textDocumentSync'), 'ganzer Text');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.documentSymbolProvider'), 'documentSymbol');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.completionProvider.resolveProvider'), 'resolve');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.implementationProvider'),
      'implementation über definition');
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'keine dpcc-Eigenmethoden');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Notify('workspace/didChangeConfiguration', Settings);
  Notify('workspace/didChangeConfiguration', Settings);
  // Strukturansicht: Abschnitte, Klasse mit Feld und Methoden, Rümpfe im implementation-Teil.
  mResponse := Call('67108867', 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":"%s"}}',
    [UnitUri])));
  try
    mSymbols := mResponse.GetValue('result') as TJSONArray;
    Assert.AreEqual(2, mSymbols.Count, 'interface und implementation');
    Assert.AreEqual('interface', mSymbols.Items[0].GetValue<string>('name'));
    Assert.AreEqual('section', mSymbols.Items[0].GetValue<string>('detail'));
    mChildren := mSymbols.Items[0].GetValue<TJSONArray>('children');
    Assert.AreEqual('TDemo', mChildren.Items[0].GetValue<string>('name'));
    Assert.AreEqual(5, mChildren.Items[0].GetValue<Integer>('kind'));
    Assert.AreEqual('FWert: Integer', mChildren.Items[0].GetValue<string>('children[0].name'));
    Assert.AreEqual('Doppelt(const A: Integer): Integer', mChildren.Items[0].GetValue<string>('children[1].name'));
    Assert.AreEqual('declaration', mChildren.Items[0].GetValue<string>('children[1].detail'));
    Assert.AreEqual('TDemo.Doppelt(const A: Integer): Integer',
      mSymbols.Items[1].GetValue<string>('children[0].name'));
    Assert.AreEqual('implementation', mSymbols.Items[1].GetValue<string>('children[0].detail'));
  finally
    mResponse.Free;
  end;
  // Projektdaten der IDE sind angekommen: Projekt mit Delphi-Version und Symbolen der Befehlszeile.
  mStarted := TThread.GetTickCount64;
  while not FHost.Root.Parts.Core.Workspaces.HasProject(ChangeFileExt(FMainFile, '.dproj')) and
    not FHost.Root.Parts.Ide.Project.ActiveProject.EndsWith('DemoProj.dproj', True) and
    (TThread.GetTickCount64 - mStarted < 5000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(SameText(FHost.Root.Parts.Ide.Project.ActiveProject, ChangeFileExt(FMainFile, '.dproj')),
    'Projektkontext aus didChangeConfiguration');
  // Vervollständigung nach "D." im Format der IDE; der Index braucht einen Moment.
  ChangeUnit(Format(cUnit, ['  D.'#10]), 2);
  mResponse := nil;
  mId := -2147483640;
  mStarted := TThread.GetTickCount64;
  repeat
    FreeAndNil(mResponse);
    mResponse := Call(IntToStr(mId), 'textDocument/completion',
      DocumentParams(Format('{"line":%d,"character":4}', [cInsertLine])));
    mItem := ItemNamed(mResponse, 'Doppelt');
    Inc(mId);
    if mItem = nil then
    begin
      TThread.Sleep(200);
    end;
  until (mItem <> nil) or (TThread.GetTickCount64 - mStarted > cIndexWaitMs);
  try
    Assert.IsNotNull(mItem, 'Doppelt in der Liste');
    Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kibitzkind'), 'kibitzkind nach D.');
    Assert.AreEqual('(const A: Integer): Integer;', mItem.GetValue<string>('detail'), 'detail wie DelphiLSP');
    Assert.AreEqual(Int64($35), mItem.GetValue<Int64>('DCC_Flags'), 'Funktion');
    Assert.IsNull(mItem.GetValue('data'), 'kein data');
    mItems := mResponse.GetValue<TJSONArray>('result.items');
    mCount := 0;
    for mValue in mItems do
    begin
      if not StartsStr('k', mValue.GetValue<string>('sortText', '')) then
      begin
        Inc(mCount);
      end;
    end;
    mWidth := Length(IntToHex(mCount - 1, 1));
    Assert.AreEqual(StringOfChar('0', mWidth), mItems.Items[0].GetValue<string>('sortText'),
      'sortText hexadezimal, Breite nach der Anzahl');
    Assert.AreEqual(IntToHex(mCount - 1, mWidth), mItems.Items[mCount - 1].GetValue<string>('sortText'),
      'letzte Nummer');
    mItem := ItemNamed(mResponse, 'FWert');
    Assert.IsNotNull(mItem, 'FWert in der Liste');
    Assert.AreEqual(': Integer;', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($13), mItem.GetValue<Int64>('DCC_Flags'), 'Feld');
    mItem := ItemNamed(mResponse, 'Leeren');
    Assert.AreEqual(';', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($34), mItem.GetValue<Int64>('DCC_Flags'), 'Prozedur');
    // resolve wie die IDE: kind als Zeichenkette, ohne data.
    mText := Format('{"label":"Doppelt","kind":"2","detail":"%s","DCC_Flags":53,"sortText":"%s",' +
      '"insertTextFormat":"1"}', [ItemNamed(mResponse, 'Doppelt').GetValue<string>('detail'),
      ItemNamed(mResponse, 'Doppelt').GetValue<string>('sortText')]);
  finally
    mResponse.Free;
  end;
  mResolve := Call('2147483000', 'completionItem/resolve', Parse(mText));
  try
    Assert.AreEqual('Doppelt', mResolve.GetValue<string>('result.label'), 'resolve beantwortet');
    Assert.AreEqual(2, mResolve.GetValue<Integer>('result.kind'), 'kind als Zahl');
    Assert.AreEqual('(const A: Integer): Integer;', mResolve.GetValue<string>('result.detail'));
    Assert.AreEqual(Int64($35), mResolve.GetValue<Int64>('result.DCC_Flags'), 'DCC_Flags wie in der Liste');
    Assert.IsNull(mResolve.FindValue('result.documentation'), 'ohne documentation wie DelphiLSP');
  finally
    mResolve.Free;
  end;
  // Bezeichnerliste ohne Eingabe wie DelphiLSP: die eigene Unit als kind 17 mit laufender Nummer, hinten die
  // Schlüsselwörter passend zur Stelle (hier einer Anweisung) mit k000 …
  ChangeUnit(Format(cUnit, ['  '#10]), 3);
  mResponse := Call('9', 'textDocument/completion', DocumentParams(Format('{"line":%d,"character":2}',
    [cInsertLine])));
  try
    Assert.AreEqual(7, mResponse.GetValue<Integer>('result.kibitzkind'), 'Bezeichner ohne Punkt');
    Assert.IsNotNull(ItemNamed(mResponse, 'D'), 'lokale Variable: ' + mResponse.ToJSON);
    mItem := ItemNamed(mResponse, 'uDemo');
    Assert.IsNotNull(mItem, 'eigene Unit in der Liste');
    Assert.AreEqual(17, mItem.GetValue<Integer>('kind'), 'Unit');
    Assert.AreEqual(';', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($4026), mItem.GetValue<Int64>('DCC_Flags'));
    Assert.IsFalse(StartsStr('k', mItem.GetValue<string>('sortText')), 'laufende Nummer');
    mItem := ItemNamed(mResponse, 'begin');
    Assert.IsNotNull(mItem, 'Schlüsselwort auch ohne Eingabe');
    Assert.AreEqual(14, mItem.GetValue<Integer>('kind'));
    Assert.IsTrue(StartsStr('k', mItem.GetValue<string>('sortText')), 'Schlüsselwörter hinten');
    Assert.IsNull(ItemNamed(mResponse, 'program'), 'nur zur Stelle passende');
    // Wie DelphiLSP auch procedure und function (anonyme Methoden), am Anfang einer Anweisung goto und asm; die
    // Direktiven der Routinen nicht.
    Assert.IsNotNull(ItemNamed(mResponse, 'function'), 'anonyme Methode');
    Assert.IsNotNull(ItemNamed(mResponse, 'goto'), 'Anfang einer Anweisung');
    Assert.IsNotNull(ItemNamed(mResponse, 'asm'), 'Anfang einer Anweisung');
    Assert.IsNull(ItemNamed(mResponse, 'overload'), 'keine Direktive in einer Anweisung');
  finally
    mResponse.Free;
  end;
  // Parameterhilfe: documentation in Signatur und Parameter, Parameter einzeln mit Typ.
  ChangeUnit(Format(cUnit, ['  D.Doppelt('#10]), 4);
  mResponse := Call('536870922', 'textDocument/signatureHelp',
    DocumentParams(Format('{"line":%d,"character":12}', [cInsertLine])));
  try
    Assert.AreEqual('function TDemo.Doppelt(const A: Integer): Integer',
      mResponse.GetValue<string>('result.signatures[0].label'), 'label mit Klasse, ohne ";" und Direktiven');
    Assert.AreEqual('html', mResponse.GetValue<string>('result.signatures[0].documentation.kind'));
    // Wörtlich \r\n und \" wie DelphiLSP (doppelt maskiert).
    Assert.IsTrue(StartsStr('<html>\r\n<head>\r\n<META http-equiv=\"Content-Type\"',
      mResponse.GetValue<string>('result.signatures[0].documentation.value')), 'Gerüst doppelt maskiert');
    Assert.AreEqual('const A: Integer', mResponse.GetValue<string>('result.signatures[0].parameters[0].label'));
    Assert.AreEqual('xml', mResponse.GetValue<string>('result.signatures[0].parameters[0].documentation.kind'));
  finally
    mResponse.Free;
  end;
  // Hover als HTML-Gerüst in einem String, Sprung zur Implementierung bzw. Deklaration.
  mResponse := Call('5', 'textDocument/hover', DocumentParams(Format('{"line":%d,"character":5}', [cInsertLine])));
  try
    Assert.IsTrue(mResponse.FindValue('result.contents') is TJSONString, 'contents als String: ' + mResponse.ToJSON);
    mContents := mResponse.GetValue<string>('result.contents');
    Assert.IsTrue(StartsStr('<html>'#13#10'<head>'#13#10'<META http-equiv="Content-Type" content="text/html">',
      mContents), 'HTML mit CRLF: ' + mContents);
    Assert.IsTrue(ContainsStr(mContents, '<div class="maincaption">function TDemo.Doppelt(const A: Integer): ' +
      'Integer'#13#10#9#9#9#9#9'-'#13#10#9#9'<a class="codelink" href="helpinsight:/filelink:'),
      'Kopfzeile mit Klasse und Verweis: ' + mContents);
    Assert.IsTrue(ContainsText(mContents, '">uDemo.pas ('), 'Verweis mit Dateiname');
    Assert.IsTrue(ContainsStr(mContents, '<DT><I>A</I></DT>'#13#10'<DD>Integer</DD>'#13#10'<DD></DD>'#13#10),
      'Parameter auch ohne Doku');
    Assert.IsTrue(EndsStr('</div>'#13#10'</body>'#13#10'</html>'#13#10, mContents), 'Ende des Gerüsts');
    Assert.IsNull(mResponse.FindValue('result.range'), 'ohne range');
    Assert.IsNull(mResponse.FindValue('result.dpcc'), 'ohne dpcc-Teile');
  finally
    mResponse.Free;
  end;
  mResponse := Call('6', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.IsTrue(mResponse.GetValue('result') is TJSONObject, 'ein Location-Objekt: ' + mResponse.ToJSON);
    Assert.AreEqual(16, mResponse.GetValue<Integer>('result.range.start.line'), 'Rumpf von TDemo.Doppelt');
    Assert.AreEqual(UnitUri, mResponse.GetValue<string>('result.uri'), 'URI wie von der IDE geöffnet');
  finally
    mResponse.Free;
  end;
  mResponse := Call('7', 'textDocument/declaration', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.AreEqual(8, mResponse.GetValue<Integer>('result.range.start.line'), 'Deklaration in der Klasse');
  finally
    mResponse.Free;
  end;
  mResponse := Call('8', 'textDocument/implementation', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'implementation beantwortet: ' + mResponse.ToJSON);
    Assert.AreEqual(16, mResponse.GetValue<Integer>('result.range.start.line'), 'dasselbe Ziel wie definition');
  finally
    mResponse.Free;
  end;
  mResponse := Call('11', 'shutdown', nil);
  mResponse.Free;
  mResponse := Call('12', 'exit', nil);
  try
    Assert.IsTrue(mResponse.GetValue('result') is TJSONNull, 'exit mit id beantwortet');
  finally
    mResponse.Free;
  end;
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode, 'Exit-Code nach shutdown');
end;

procedure TLspServerHostTests.IdsAndUnknownMethods;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('-2147483648', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mResponse := Call('2147483647', 'dpccprobe/unknownRequest', DocumentParams('{"line":0,"character":0}'));
  try
    Assert.AreEqual(-32601, mResponse.GetValue<Integer>('error.code'), 'nicht unterstützt');
    Assert.AreEqual('2147483647', mResponse.GetValue('id').ToJSON, 'große id unverändert');
  finally
    mResponse.Free;
  end;
  mResponse := Call('-7', 'textDocument/references', DocumentParams('{"line":0,"character":0}'));
  try
    Assert.AreEqual(-32601, mResponse.GetValue<Integer>('error.code'));
    Assert.AreEqual('-7', mResponse.GetValue('id').ToJSON, 'negative id unverändert');
  finally
    mResponse.Free;
  end;
  // Unbekannte Benachrichtigung: still verworfen, der Server antwortet weiter.
  Notify('dpccprobe/unknown', TJSONObject.Create);
  mResponse := Call('8', 'shutdown', nil);
  mResponse.Free;
  mResponse := Call('9', 'exit', nil);
  mResponse.Free;
  Assert.IsTrue(StopServer(10000), 'Run endet');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.StandardClientKeepsLsp;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('Testclient'));
  try
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.documentSymbolProvider'), 'documentSymbol dazu');
    // E1: Profil Generic; experimental.dpcc nur mit Opt-in, positionEncoding ausdrücklich.
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'kein experimental.dpcc ohne Opt-in');
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsTrue(FHost.Dialect.Profile = TClientProfile.Generic, 'Profil Generic');
    Assert.IsFalse(FHost.Dialect.Active, 'kein Dialekt');
    Assert.IsFalse(FHost.Root.Parts.Ide.Project.SeparateInstallations, 'fremder Client: Vorgabe der Wurzel');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  mResponse := Call('2', 'textDocument/hover', DocumentParams('{"line":8,"character":15}'));
  try
    // Ohne Angabe zum Format bleibt es bei Markdown (Standard des Servers).
    Assert.IsTrue((mResponse.GetValue('result') is TJSONNull) or (mResponse.FindValue('result.contents.kind') <> nil),
      'MarkupContent');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.GenericClientGetsOnlyWhatItReports;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', GenericParams('{}', '{}'));
  try
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'kein experimental.dpcc');
    Assert.IsTrue(FHost.Dialect.Profile = TClientProfile.Generic, 'Profil im Dialekt');
    Assert.IsTrue(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.Profile = TClientProfile.Generic,
      'Profil im Lebenszyklus');
    Assert.IsFalse(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.ProgressAllowed, 'kein Fortschritt');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['  Unbekannt;'#10]));
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  mResponse := Call('2', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":4}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'leere Antwort, kein Fehler');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  // Alles, was der Server vor der Antwort auf shutdown schrieb, steht im Protokoll.
  Assert.IsFalse(LogHas('window/workDoneProgress/create'), 'kein create');
  Assert.IsFalse(LogHas('$/progress'), 'kein $/progress');
  Assert.IsFalse(LogHas('dpcc/noTarget'), 'kein dpcc/noTarget');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.GenericClientWithOptIn;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', GenericParams('{"window":{"workDoneProgress":true}}',
    '{"dpccExtensions":true}'));
  try
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsNotNull(mResponse.FindValue('result.capabilities.experimental.dpcc'), 'experimental.dpcc mit Opt-in');
    Assert.IsTrue(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.Profile = TClientProfile.Generic, 'Profil');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['  Unbekannt;'#10]));
  // Der Arbeitsbereich entsteht aus der geöffneten Datei; sein Index meldet den Fortschritt.
  mStarted := TThread.GetTickCount64;
  while not LogHas('window/workDoneProgress/create') and (TThread.GetTickCount64 - mStarted < 20000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(LogHas('window/workDoneProgress/create'), 'create mit window.workDoneProgress');
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  mResponse := Call('2', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":4}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'leere Antwort, kein Fehler');
  finally
    mResponse.Free;
  end;
  // Der Grund kommt im Thread der Anfrage vor ihrer Antwort.
  Assert.IsTrue(LogHas('dpcc/noTarget'), 'dpcc/noTarget mit Opt-in');
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PluginClientGetsServerMessages;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
  mItem: string;
  mSeen: Boolean;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams(TLspServerHost.cPluginClientName));
  try
    Assert.IsFalse(FHost.Dialect.Active, 'kein Dialekt');
    Assert.IsTrue(FHost.Root.Parts.Ide.Project.SeparateInstallations, 'Installationen getrennt wie im Plugin');
    Assert.IsNotNull(mResponse.FindValue('result.capabilities.experimental.dpcc'), 'Capabilities des Servers');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  // Der Arbeitsbereich entsteht aus der geöffneten Datei; der Index meldet seinen Fortschritt an den Client.
  mSeen := False;
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mSeen := mSeen or ContainsText(mItem, '"method"');
    end;
    if not mSeen then
    begin
      TThread.Sleep(20);
    end;
  until mSeen or (TThread.GetTickCount64 - mStarted > 20000);
  Assert.IsTrue(mSeen, 'Nachricht des Servers beim Client');
  Assert.AreEqual(0, FHost.Dialect.Dropped, 'nichts verworfen');
  mResponse := Call('2', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.InheritedCallAsPlainText;
const
  cInherited =
    'unit uDemo;'#10 +                                                  // 0
    ''#10 +                                                             // 1
    'interface'#10 +                                                    // 2
    ''#10 +                                                             // 3
    'type'#10 +                                                         // 4
    '  TBasis = class'#10 +                                             // 5
    '  public'#10 +                                                     // 6
    '    procedure Mache(A: Integer; const B: string); virtual;'#10 +   // 7
    '  end;'#10 +                                                       // 8
    '  TKind = class(TBasis)'#10 +                                      // 9
    '  public'#10 +                                                     // 10
    '    procedure Mache(A: Integer; const B: string); override;'#10 +  // 11
    '  end;'#10 +                                                       // 12
    ''#10 +                                                             // 13
    'implementation'#10 +                                               // 14
    ''#10 +                                                             // 15
    'procedure TBasis.Mache(A: Integer; const B: string);'#10 +         // 16
    'begin'#10 +                                                        // 17
    'end;'#10 +                                                         // 18
    ''#10 +                                                             // 19
    'procedure TKind.Mache(A: Integer; const B: string);'#10 +          // 20
    'begin'#10 +                                                        // 21
    '  inherited Ma'#10 +                                               // 22
    'end;'#10 +                                                         // 23
    ''#10 +                                                             // 24
    'end.'#10;
var
  mResponse, mItem: TJSONObject;
  mStarted: UInt64;
  mId: Integer;
begin
  WriteProject;
  TFile.WriteAllText(FUnitFile, cInherited, TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(cInherited);
  Notify('workspace/didChangeConfiguration', Settings);
  mResponse := nil;
  mId := 10;
  mStarted := TThread.GetTickCount64;
  repeat
    FreeAndNil(mResponse);
    mResponse := Call(IntToStr(mId), 'textDocument/completion', DocumentParams('{"line":22,"character":14}'));
    mItem := ItemNamed(mResponse, 'Mache(A, B)');
    Inc(mId);
    if mItem = nil then
    begin
      TThread.Sleep(200);
    end;
  until (mItem <> nil) or (TThread.GetTickCount64 - mStarted > cIndexWaitMs);
  try
    Assert.IsNotNull(mItem, 'Mache(A, B) in der Liste: ' + mResponse.ToJSON);
    // Ohne ";" dahinter setzt der Kern ihn mit ein.
    Assert.AreEqual('Mache(A, B);', mItem.GetValue<string>('insertText'), 'Aufruf mit den eigenen Argumenten');
    Assert.IsNull(mItem.GetValue('textEdit'), 'ohne textEdit');
    Assert.IsNull(mItem.GetValue('additionalTextEdits'), 'ohne Zusatzänderung');
    Assert.AreEqual(2, mItem.GetValue<Integer>('kind'), 'Methode');
    Assert.AreEqual('TBasis', mItem.GetValue<string>('detail'), 'Klasse des Vorfahren');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
end;

procedure TLspServerHostTests.ClosedInputEndsServer;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  // Die IDE beendet hart: Die Eingabe endet ohne shutdown und exit.
  mStarted := TThread.GetTickCount64;
  FToServer.Close;
  while not FServerThread.Finished and (TThread.GetTickCount64 - mStarted < 15000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(FServerThread.Finished, 'Run endet beim Ende der Eingabe');
  Assert.AreEqual(1, FExitCode, 'ohne shutdown Exit-Code 1');
end;

procedure TLspServerHostTests.ExitNotificationEndsServer;
var
  mResponse: TJSONObject;
begin
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  mResponse := Call('2', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

{ TLspServerVersionTests }

const
  cRoot12 = 'C:\Studio\23.0';
  cRoot13 = 'C:\Studio\37.0';

function VersionFiles: TCountingIndexFileSystem;
const
  cClasses = 'unit System.Classes;'#10'interface'#10'type TStringList = class end;'#10'implementation'#10'end.';
begin
  Result := TCountingIndexFileSystem.Create;
  Result.Put('C:\P\P.dpr', 'program P;'#10'uses System.Classes;'#10'begin end.', 1);
  Result.Put(cRoot12 + '\source\rtl\common\System.Classes.pas', cClasses, 1);
  Result.Put(cRoot13 + '\source\rtl\common\System.Classes.pas', cClasses, 1);
end;

function UnitsUnder(const AIndex: ISymbolIndex; const ARoot: string): Integer;
var
  mUnit: TUnitIndex;
begin
  Result := 0;
  for mUnit in AIndex.Units do
  begin
    if StartsText(ARoot + '\', mUnit.FileName) then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TLspServerVersionTests.Build(AService: TObject; const ARoot, ACacheFile: string;
  const AForeign: TArray<string>);
var
  mRequest: TIndexRequest;
  mFile: string;
begin
  mFile := ARoot + '\source\rtl\common\System.Classes.pas';
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  mRequest.Files := ['C:\P\P.dpr'];
  mRequest.LibraryFiles := [mFile];
  mRequest.LibraryRoots := [ARoot];
  mRequest.ResolveUnit :=
    function(const AUnitName: string): string
    begin
      Result := '';
      if SameText(AUnitName, 'System.Classes') then
      begin
        Result := mFile;
      end;
    end;
  mRequest.CacheFile := ACacheFile;
  mRequest.ForeignRoots := AForeign;
  TIndexService(AService).Start(mRequest);
  TIndexService(AService).WaitFor;
end;

procedure TLspServerVersionTests.IdeVersionFromExe;
var
  mInstalled: TArray<TPair<string, string>>;
begin
  mInstalled := [TPair<string, string>.Create('37.0', cRoot13), TPair<string, string>.Create('23.0', cRoot12 + '\')];
  Assert.AreEqual('23.0', TLspServerHost.BdsVersionOfIde(cRoot12 + '\bin\bds.exe', mInstalled));
  Assert.AreEqual('37.0', TLspServerHost.BdsVersionOfIde('c:\studio\37.0\BIN\BDS.EXE', mInstalled));
  Assert.AreEqual('', TLspServerHost.BdsVersionOfIde('C:\Andere\bin\bds.exe', mInstalled), 'fremder Ordner');
  Assert.AreEqual('', TLspServerHost.BdsVersionOfIde('', mInstalled), 'ohne Pfad');
end;

procedure TLspServerVersionTests.WrongGuessLeavesNoForeignUnits;
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mUnit: TUnitIndex;
begin
  mFiles := VersionFiles;
  // Wie früher ohne ForeignRoots: Die Unit der falschen Vermutung bleibt neben der richtigen im Index.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, '', nil);
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), 'Vermutung 37.0 eingelesen');
    Build(mService, cRoot12, '', nil);
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), 'ohne ForeignRoots bleibt 37.0 (der alte Fehler)');
  finally
    mService.Free;
  end;
  // Mit ForeignRoots wie im Server: nach dem Wechsel auf 23.0 nichts mehr von 37.0.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, '', [cRoot12]);
    Build(mService, cRoot12, '', [cRoot13]);
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'keine Unit von 37.0');
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot12), 'System.Classes von 23.0');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit), 'System.Classes bekannt');
    Assert.IsTrue(StartsText(cRoot12 + '\', mUnit.FileName), mUnit.FileName);
  finally
    mService.Free;
  end;
end;

procedure TLspServerVersionTests.ForeignCacheEntriesAreIgnored;
const
  cCache = 'C:\Cache\23.0\Gemischt\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mUnit: TUnitIndex;
begin
  mFiles := VersionFiles;
  // Gemischter Stand wie aus einem früheren Lauf: System.Classes von 37.0 im Projekt-Cache.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, cCache, nil);
  finally
    mService.Free;
  end;
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot12, cCache, [cRoot13]);
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'nichts von 37.0 aus dem Cache');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit), 'System.Classes bekannt');
    Assert.IsTrue(StartsText(cRoot12 + '\', mUnit.FileName), mUnit.FileName);
  finally
    mService.Free;
  end;
end;

/// <summary>Unit-Suche ohne Treffer (Aufträge der Tests zu ForeignKept).</summary>
function NoUnit: TUnitFileResolver;
begin
  Result :=
    function(const AUnitName: string): string
    begin
      Result := '';
    end;
end;

procedure TLspServerVersionTests.PluginSeparatesInstallations;
var
  mServer: TShellCompletionServer;
  mLogger: ILogger;
begin
  mLogger := TLogger.Create;
  mServer := TShellCompletionServer.CreateForStreams(TMemoryStream.Create, TMemoryStream.Create, True, mLogger);
  try
    Assert.IsFalse(mServer.Parts.Ide.Project.SeparateInstallations, 'Vorgabe der Wurzel (CLI): aus');
    TShellInProcessServer.PrepareForIde(mServer);
    Assert.IsTrue(mServer.Parts.Ide.Project.SeparateInstallations, 'eingebauter Server des Plugins: an');
  finally
    mServer.Free;
  end;
end;

procedure TLspServerVersionTests.KeptFoldersAreNotForeign;
var
  mKept: TArray<string>;
begin
  mKept := TIndexForeignRoots.InUse([cRoot13], ['C:\P', cRoot13 + '\source\rtl\', cRoot12 + '\lib',
    'c:\studio\37.0\SOURCE\RTL', '']);
  Assert.AreEqual(1, Length(mKept), 'nur der Ordner unter 37.0, ohne Doppel');
  Assert.AreEqual(cRoot13 + '\source\rtl', mKept[0]);
  Assert.IsTrue(TIndexForeignRoots.IsForeign(cRoot13 + '\source\vcl\Vcl.Forms.pas', [cRoot13], mKept), 'VCL von 37.0');
  Assert.IsFalse(TIndexForeignRoots.IsForeign(cRoot13 + '\source\rtl\common\System.Classes.pas', [cRoot13], mKept),
    'vom Projekt genannt, mit Unterordnern');
  Assert.IsFalse(TIndexForeignRoots.IsForeign(cRoot12 + '\source\rtl\common\System.Classes.pas', [cRoot13], mKept),
    'eigene Installation');
  Assert.IsFalse(TIndexForeignRoots.IsForeign('C:\Studio\37.0x\a.pas', [cRoot13], nil), 'nur ganze Ordnernamen');
  Assert.AreEqual(0, Length(TIndexForeignRoots.InUse(nil, [cRoot13])), 'ohne ForeignRoots nichts');
end;

procedure TLspServerVersionTests.ProjectInForeignInstallationKeepsItsUnits;
const
  cCache = 'C:\Cache\23.0\Rtl37\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mRequest: TIndexRequest;
  mRemoved, mSkipped, mPass: Integer;
  mOwn: string;
begin
  mFiles := VersionFiles;
  mOwn := cRoot13 + '\source\rtl\common\System.Classes.pas';
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  // BuildAndroidRTL.dproj aus Studio\37.0 in Delphi 12: die RTL-Units sind Projektdateien, die Bibliothek ist 23.0.
  mRequest.Files := [mOwn];
  mRequest.ResolveUnit := NoUnit();
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12];
  mRequest.CacheFile := cCache;
  mRequest.ForeignRoots := [cRoot13];
  mRequest.ForeignKept := TIndexForeignRoots.InUse(mRequest.ForeignRoots, [ExtractFileDir(mOwn)]);
  for mPass := 1 to 2 do
  begin
    mRemoved := -1;
    mSkipped := -1;
    mIndex := TSymbolIndex.Create;
    mService := TIndexService.Create(mIndex, mFiles);
    try
      mService.OnForeignUnits :=
        procedure(ARemoved, ACacheSkipped: Integer)
        begin
          mRemoved := ARemoved;
          mSkipped := ACacheSkipped;
        end;
      mService.Start(mRequest);
      mService.WaitFor;
      Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), Format('Lauf %d: die Projektdatei aus 37.0 bleibt', [mPass]));
      Assert.AreEqual(0, mRemoved, Format('Lauf %d: nichts entfernt', [mPass]));
      Assert.AreEqual(0, mSkipped, Format('Lauf %d: alles aus dem Cache übernommen', [mPass]));
    finally
      mService.Free;
    end;
  end;
end;

procedure TLspServerVersionTests.PollutedCacheIsRewrittenClean;
const
  cCache = 'C:\Cache\23.0\Gemischt2\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mRequest: TIndexRequest;
  mSkipped: Integer;
  mBytes: TBytes;
  mStampBefore, mStampAfter: Int64;
  mUnit: TUnitIndex;

  // Byteweise suchen: Der Cache ist binär, als UTF-8-Text gelesen bricht er ab.
  function CacheHolds37: Boolean;
  var
    mNeedle: TBytes;
    mAt, mPos: Integer;
  begin
    Assert.IsTrue(mFiles.ReadBytes(cCache, mBytes), 'Cache geschrieben');
    mNeedle := TEncoding.UTF8.GetBytes(cRoot13 + '\');
    for mAt := 0 to Length(mBytes) - Length(mNeedle) do
    begin
      mPos := 0;
      while (mPos < Length(mNeedle)) and (mBytes[mAt + mPos] = mNeedle[mPos]) do
      begin
        Inc(mPos);
      end;
      if mPos = Length(mNeedle) then
      begin
        Exit(True);
      end;
    end;
    Result := False;
  end;

begin
  mFiles := VersionFiles;
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  mRequest.Files := ['C:\P\P.dpr'];
  mRequest.ResolveUnit := NoUnit();
  mRequest.CacheFile := cCache;
  // Gemischter Stand wie aus einem früheren Lauf: System.Classes von 23.0 UND 37.0 im Projekt-Cache.
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas',
    cRoot13 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12, cRoot13];
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    mService.Start(mRequest);
    mService.WaitFor;
  finally
    mService.Free;
  end;
  Assert.IsTrue(CacheHolds37, 'Gegenprobe: der Cache hält 37.0');
  Assert.IsTrue(mFiles.FileStamp(cCache, mStampBefore), 'Stand des Caches');
  // Jetzt nur 23.0 mit ForeignRoots: nichts neu zu lesen (alles im Cache), der Cache wird trotzdem bereinigt.
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12];
  mRequest.ForeignRoots := [cRoot13];
  mSkipped := -1;
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    mService.OnForeignUnits :=
      procedure(ARemoved, ACacheSkipped: Integer)
      begin
        mSkipped := ACacheSkipped;
      end;
    mService.Start(mRequest);
    mService.WaitFor;
    Assert.AreEqual(1, mSkipped, 'eine Unit von 37.0 nicht übernommen');
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'nichts von 37.0 im Index');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit) and StartsText(cRoot12 + '\', mUnit.FileName),
      'System.Classes von 23.0');
  finally
    mService.Free;
  end;
  Assert.IsTrue(mFiles.FileStamp(cCache, mStampAfter), 'Stand des Caches danach');
  Assert.IsTrue(mStampBefore <> mStampAfter, 'Cache neu geschrieben');
  Assert.IsFalse(CacheHolds37, 'bereinigter Cache ohne 37.0');
end;

{ TShellFileChangesTests }

const
  cPauseMs = 300;
  cLongMs = 10000;

type
  /// <summary>TShellFileChanges mit Haltepunkten: in der Übernahme je Arbeitsbereich und im Prüflauf vor dem
  /// Zugriff auf das Register.</summary>
  TPausedFileChanges = class(TShellFileChanges)
  protected
    function ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean; override;
    function ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean; override;
  public
    ApplyEntered, ApplyContinue, ScanEntered, ScanContinue: TEvent;
    /// <summary>Aufrufe von ApplyTextTo; der erste hält an, jeder weitere löst eine Ausnahme aus.</summary>
    ApplyCalls: Integer;
    BlockScan: Boolean;
    ScanFolder: string;
    ScanIndex: ISymbolIndex;
    constructor Create(const AServices: TShellFileChangesServices);
    destructor Destroy; override;
  end;

constructor TPausedFileChanges.Create(const AServices: TShellFileChangesServices);
begin
  ApplyEntered := TEvent.Create(nil, True, False, '');
  ApplyContinue := TEvent.Create(nil, True, False, '');
  ScanEntered := TEvent.Create(nil, True, False, '');
  ScanContinue := TEvent.Create(nil, True, False, '');
  inherited Create(AServices);
end;

destructor TPausedFileChanges.Destroy;
begin
  // Erst die Threads beenden (inherited), dann ihre Ereignisse freigeben.
  ApplyContinue.SetEvent;
  ScanContinue.SetEvent;
  inherited Destroy;
  ApplyEntered.Free;
  ApplyContinue.Free;
  ScanEntered.Free;
  ScanContinue.Free;
end;

function TPausedFileChanges.ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean;
begin
  ScanEntered.SetEvent;
  if BlockScan then
  begin
    ScanContinue.WaitFor(cLongMs);
  end;
  AFolders := [ScanFolder];
  AIndex := ScanIndex;
  Result := True;
end;

function TPausedFileChanges.ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean;
begin
  Inc(ApplyCalls);
  if ApplyCalls > 1 then
  begin
    raise Exception.Create('Testfehler in der Übernahme');
  end;
  ApplyEntered.SetEvent;
  ApplyContinue.WaitFor(cLongMs);
  Result := False;
end;

function NewTestRegistry: TShellWorkspaceRegistry;
var
  mServices: TShellWorkspaceRegistryServices;
begin
  mServices.Logger := TLogger.Create;
  mServices.SelectedProject :=
    function(const AOrigin: string): string
    begin
      Result := '';
    end;
  mServices.ActiveProject :=
    function: string
    begin
      Result := '';
    end;
  Result := TShellWorkspaceRegistry.Create(mServices);
end;

/// <summary>Arbeitsbereich ohne Projekt und ohne Aufbau, nur für Liste und Lebensdauer.</summary>
function NewTestWorkspace(const AOrigin: string): TShellWorkspace;
var
  mStore: IDocumentStore;
  mIndex: ISymbolIndex;
  mLogger: ILogger;
begin
  mStore := TDocumentStore.Create;
  mIndex := TSymbolIndex.Create;
  mLogger := TLogger.Create;
  Result := TShellWorkspace.Create('', AOrigin, TShellWorkspaceServices.Create(mStore, nil, mLogger, mIndex, 'test'));
  Result.Setup.Origin := AOrigin;
end;

function TestFileChangesServices(ARegistry: TShellWorkspaceRegistry;
  const AQueue: TFunc<TProc, Boolean>): TShellFileChangesServices;
begin
  Result := Default(TShellFileChangesServices);
  Result.Logger := TLogger.Create;
  Result.Workspaces := ARegistry;
  Result.RefreshLater :=
    procedure
    begin
    end;
  Result.Typed :=
    procedure
    begin
    end;
  Result.Affected :=
    procedure(const AFiles: TArray<string>)
    begin
    end;
  Result.Queue := AQueue;
end;

/// <summary>Entfernt wie TShellFolders.Remove die Arbeitsbereiche der Ursprünge in einem eigenen Thread; ADone
/// meldet das Ende.</summary>
function RemoveInThread(ARegistry: TShellWorkspaceRegistry; const AOrigins: TArray<string>; ADone: TEvent): TThread;
var
  mOrigins: TArray<string>;
begin
  mOrigins := AOrigins;
  Result := TThread.CreateAnonymousThread(
    procedure
    var
      mOrigin: string;
      mRemoved, mRemaining: TArray<TShellWorkspace>;
      mWorkspace: TShellWorkspace;
    begin
      for mOrigin in mOrigins do
      begin
        mRemoved := ARegistry.Extract(mOrigin, mRemaining);
        for mWorkspace in mRemoved do
        begin
          ARegistry.FreeWhenUnused(mWorkspace);
        end;
      end;
      ADone.SetEvent;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

/// <summary>Ruft AWork in einem eigenen Thread; ADone meldet das Ende.</summary>
function RunInThread(const AWork: TProc; ADone: TEvent): TThread;
var
  mWork: TProc;
begin
  mWork := AWork;
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      mWork();
      ADone.SetEvent;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

/// <summary>Wartet auf das Ende des Threads, wenn ADone es gemeldet hat, und gibt ihn frei; ein hängender bleibt
/// stehen, der Test ist dann ohnehin rot.</summary>
function Finished(var AThread: TThread; ADone: TEvent): Boolean;
begin
  Result := ADone.WaitFor(cLongMs) = wrSignaled;
  if Result then
  begin
    AThread.WaitFor;
    FreeAndNil(AThread);
  end;
end;

procedure TShellFileChangesTests.HeldWorkspaceIsFreedOnlyAfterRelease;
var
  mRegistry: TShellWorkspaceRegistry;
  mHeld: TArray<TShellWorkspace>;
  mDone: TEvent;
  mThread: TThread;
  mBlocked, mFreed: Boolean;
begin
  mRegistry := NewTestRegistry;
  mDone := TEvent.Create(nil, True, False, '');
  try
    mRegistry.Add(NewTestWorkspace('A'));
    mRegistry.Add(NewTestWorkspace('B'));
    mHeld := mRegistry.HoldAll;
    Assert.AreEqual(2, Integer(Length(mHeld)), 'beide angemeldet');
    mThread := RemoveInThread(mRegistry, ['A'], mDone);
    mBlocked := mDone.WaitFor(cPauseMs) = wrTimeout;
    mRegistry.Release(mHeld);
    mFreed := Finished(mThread, mDone);
    Assert.IsTrue(mBlocked, 'angemeldet: Entfernen wartet');
    Assert.IsTrue(mFreed, 'nach Release freigegeben');
    mHeld := mRegistry.HoldAll;
    mRegistry.Release(mHeld);
    Assert.AreEqual(1, Integer(Length(mHeld)), 'B bleibt');
  finally
    mDone.Free;
    mRegistry.Free;
  end;
end;

procedure TShellFileChangesTests.TypedTextHoldsWorkspacesEvenOnException;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mDone: TEvent;
  mThread: TThread;
  mBlocked, mFreed: Boolean;
begin
  mRegistry := NewTestRegistry;
  mDone := TEvent.Create(nil, True, False, '');
  mChanges := TPausedFileChanges.Create(TestFileChangesServices(mRegistry, nil));
  try
    mRegistry.Add(NewTestWorkspace('A'));
    mRegistry.Add(NewTestWorkspace('B'));
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\uTipp.pas', 'unit uTipp;');
    Assert.IsTrue(mChanges.ApplyEntered.WaitFor(cLongMs) = wrSignaled, 'Übernahme läuft, die Liste ist kopiert');
    mThread := RemoveInThread(mRegistry, ['A', 'B'], mDone);
    mBlocked := mDone.WaitFor(cPauseMs) = wrTimeout;
    mChanges.ApplyContinue.SetEvent;
    mFreed := Finished(mThread, mDone);
    Assert.IsTrue(mBlocked, 'während der Übernahme wird nichts freigegeben');
    Assert.IsTrue(mFreed, 'nach der Übernahme freigegeben, trotz Ausnahme im zweiten Projekt');
    Assert.AreEqual(2, mChanges.ApplyCalls, 'beide Projekte erreicht');
  finally
    mChanges.Free;
    mDone.Free;
    mRegistry.Free;
  end;
end;

procedure TShellFileChangesTests.StopWaitsForRunningScan;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mStopped: TEvent;
  mThread: TThread;
  mFolder: string;
  mQueued: Integer;
  mBlocked, mDone: Boolean;
begin
  mFolder := TPath.Combine(TPath.GetTempPath, 'dpcc-scan-stop-' + IntToStr(GetCurrentThreadId));
  ForceDirectories(mFolder);
  mRegistry := NewTestRegistry;
  mStopped := TEvent.Create(nil, True, False, '');
  mQueued := 0;
  mChanges := TPausedFileChanges.Create(TestFileChangesServices(mRegistry,
    function(AWork: TProc): Boolean
    begin
      Inc(mQueued);
      Result := True;
    end));
  try
    mChanges.BlockScan := True;
    mChanges.ScanFolder := mFolder;
    mChanges.ScanIndex := TSymbolIndex.Create;
    // Nach Beginn der Beobachtung angelegt: Ohne Stop meldete der Prüflauf die Datei als neu.
    Sleep(60);
    TFile.WriteAllText(TPath.Combine(mFolder, 'Frisch.pas'), 'unit Frisch;');
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mChanges.ScanEntered.WaitFor(cLongMs) = wrSignaled, 'Prüflauf steht vor dem Register');
    mThread := RunInThread(
      procedure
      begin
        mChanges.Stop;
      end, mStopped);
    mBlocked := mStopped.WaitFor(cPauseMs) = wrTimeout;
    mChanges.ScanContinue.SetEvent;
    mDone := Finished(mThread, mStopped);
    Assert.IsTrue(mBlocked, 'Stop wartet auf den laufenden Prüflauf');
    Assert.IsTrue(mDone, 'Stop endet, sobald der Prüflauf weiterläuft');
    Assert.AreEqual(0, mQueued, 'nach Stop reiht der Prüflauf nichts ein');
    mChanges.Stop;
    mChanges.ScanEntered.ResetEvent;
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mChanges.ScanEntered.WaitFor(cPauseMs) = wrTimeout, 'nach Stop beginnt kein Prüflauf');
  finally
    mChanges.Free;
    mStopped.Free;
    mRegistry.Free;
    TDirectory.Delete(mFolder, True);
  end;
end;

procedure TShellFileChangesTests.QueuedScanResultDoesNothingAfterStop;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mServices: TShellFileChangesServices;
  mStopped, mQueueEntered, mQueueContinue: TEvent;
  mThread: TThread;
  mFolder: string;
  mWork: TProc;
  mAffected: Integer;
  mBlocked, mDone: Boolean;
begin
  mFolder := TPath.Combine(TPath.GetTempPath, 'dpcc-scan-queue-' + IntToStr(GetCurrentThreadId));
  ForceDirectories(mFolder);
  mRegistry := NewTestRegistry;
  mStopped := TEvent.Create(nil, True, False, '');
  mQueueEntered := TEvent.Create(nil, True, False, '');
  mQueueContinue := TEvent.Create(nil, True, False, '');
  mAffected := 0;
  mWork := nil;
  mServices := TestFileChangesServices(mRegistry,
    function(AWork: TProc): Boolean
    begin
      mWork := AWork;
      mQueueEntered.SetEvent;
      mQueueContinue.WaitFor(cLongMs);
      Result := True;
    end);
  mServices.Affected :=
    procedure(const AFiles: TArray<string>)
    begin
      Inc(mAffected);
    end;
  mChanges := TPausedFileChanges.Create(mServices);
  try
    mChanges.ScanFolder := mFolder;
    mChanges.ScanIndex := TSymbolIndex.Create;
    Sleep(60);
    TFile.WriteAllText(TPath.Combine(mFolder, 'Frisch.pas'), 'unit Frisch;');
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mQueueEntered.WaitFor(cLongMs) = wrSignaled, 'Prüflauf reiht sein Ergebnis ein');
    mThread := RunInThread(
      procedure
      begin
        mChanges.Stop;
      end, mStopped);
    mBlocked := mStopped.WaitFor(cPauseMs) = wrTimeout;
    mQueueContinue.SetEvent;
    mDone := Finished(mThread, mStopped);
    Assert.IsTrue(mBlocked, 'Stop wartet auf den Prüflauf beim Einreihen');
    Assert.IsTrue(mDone, 'Stop endet');
    Assert.IsTrue(Assigned(mWork), 'Ergebnis eingereiht');
    // Die Nachrichtenschleife arbeitet es nach Stop ab: ohne Einstellungen, Ordner oder Index anzufassen.
    mWork();
    Assert.AreEqual(0, mAffected, 'nach Stop wird nichts übernommen');
  finally
    mQueueContinue.SetEvent;
    mChanges.Free;
    mWork := nil;
    mStopped.Free;
    mQueueEntered.Free;
    mQueueContinue.Free;
    mRegistry.Free;
    TDirectory.Delete(mFolder, True);
  end;
end;

procedure TShellFileChangesTests.ClosedWaitsForRunningApply;
var
  mRefresh: TLspIndexRefresh;
  mLog: TLspTestLog;
  mEntered, mContinue, mClosed: TEvent;
  mThread: TThread;
  mBlocked, mDone: Boolean;
begin
  mLog := TLspTestLog.Create;
  mEntered := TEvent.Create(nil, True, False, '');
  mContinue := TEvent.Create(nil, True, False, '');
  mClosed := TEvent.Create(nil, True, False, '');
  mRefresh := TLspIndexRefresh.Create(20,
    procedure(const AFileName, AText: string)
    begin
      mLog.Add('apply:' + AText);
      mEntered.SetEvent;
      mContinue.WaitFor(cLongMs);
    end);
  try
    mRefresh.Changed('C:\T\a.pas', 'alt');
    Assert.IsTrue(mEntered.WaitFor(cLongMs) = wrSignaled, 'Übernahme läuft');
    mThread := RunInThread(
      procedure
      begin
        mRefresh.Closed('C:\T\a.pas',
          procedure
          begin
            mLog.Add('restore');
          end);
      end, mClosed);
    mBlocked := mClosed.WaitFor(cPauseMs) = wrTimeout;
    mContinue.SetEvent;
    mDone := Finished(mThread, mClosed);
    Assert.IsTrue(mBlocked, 'Schließen wartet auf die laufende Übernahme');
    Assert.IsTrue(mDone, 'Schließen endet');
    Assert.AreEqual('apply:alt|restore', string.Join('|', mLog.Snapshot), 'der Stand der Platte kommt zuletzt');
  finally
    mContinue.SetEvent;
    mRefresh.Free;
    mClosed.Free;
    mContinue.Free;
    mEntered.Free;
    mLog.Free;
  end;
end;

procedure TShellFileChangesTests.TakenApplyOfClosedFileIsDiscarded;
var
  mRefresh: TLspIndexRefresh;
  mLog: TLspTestLog;
  mEntered, mContinue, mClosed, mApplied: TEvent;
  mThread: TThread;
  mDone: Boolean;
begin
  mLog := TLspTestLog.Create;
  mEntered := TEvent.Create(nil, True, False, '');
  mContinue := TEvent.Create(nil, True, False, '');
  mClosed := TEvent.Create(nil, True, False, '');
  mApplied := TEvent.Create(nil, True, False, '');
  mRefresh := TLspIndexRefresh.Create(20,
    procedure(const AFileName, AText: string)
    begin
      mLog.Add('apply:' + AText);
      mApplied.SetEvent;
    end);
  try
    // Ein Wiederherstellen hält die Sperre: Der Timer entnimmt die fällige Übernahme von b und wartet davor.
    mThread := RunInThread(
      procedure
      begin
        mRefresh.Closed('C:\T\x.pas',
          procedure
          begin
            mEntered.SetEvent;
            mContinue.WaitFor(cLongMs);
          end);
      end, mClosed);
    Assert.IsTrue(mEntered.WaitFor(cLongMs) = wrSignaled, 'Wiederherstellen läuft');
    mRefresh.Changed('C:\T\b.pas', 'b1');
    Sleep(cPauseMs);
    // Geschlossen, ohne Wiederherstellen: Cancel erreicht die entnommene Aktion nicht mehr, ihre Nummer gilt nicht.
    mRefresh.Closed('C:\T\b.pas');
    mContinue.SetEvent;
    mDone := Finished(mThread, mClosed);
    Assert.IsTrue(mDone, 'Wiederherstellen endet');
    Assert.IsTrue(mApplied.WaitFor(cPauseMs) = wrTimeout, 'Stand der geschlossenen Datei verworfen');
    mRefresh.Changed('C:\T\b.pas', 'b2');
    Assert.IsTrue(mApplied.WaitFor(cLongMs) = wrSignaled, 'neu geändert: gilt wieder');
    Assert.AreEqual('apply:b2', string.Join('|', mLog.Snapshot), 'nur der neue Stand');
  finally
    mContinue.SetEvent;
    mRefresh.Free;
    mApplied.Free;
    mClosed.Free;
    mContinue.Free;
    mEntered.Free;
    mLog.Free;
  end;
end;

procedure TShellFileChangesTests.CollectingChangesScales;
const
  cSizes: array[0..2] of Integer = (1000, 5000, 10000);
  cRepeats = 20;
var
  mSize, mIndex, mRepeat: Integer;
  mChanges, mAppended: TArray<TFileChange>;
  mChange: TFileChange;
  mNames: TArray<string>;
  mList: TList<TFileChange>;
  mWatch: TStopwatch;
  mAppendMs, mListMs: Double;
  mReport: string;
begin
  mReport := '';
  for mSize in cSizes do
  begin
    SetLength(mChanges, mSize);
    for mIndex := 0 to mSize - 1 do
    begin
      mChanges[mIndex] := TFileChange.Create(Format('C:\Repo\Quellen\Unit%d.pas', [mIndex]), TFileChangeKind.Changed);
    end;
    // Bisher: Quelltexte und Namen je Änderung an ein Array angehängt.
    mWatch := TStopwatch.StartNew;
    for mRepeat := 1 to cRepeats do
    begin
      mAppended := nil;
      mNames := nil;
      for mChange in mChanges do
      begin
        mAppended := mAppended + [mChange];
      end;
      for mChange in mAppended do
      begin
        mNames := mNames + [mChange.FileName];
      end;
    end;
    mAppendMs := mWatch.Elapsed.TotalMilliseconds / cRepeats;
    // Jetzt: Liste mit Kapazität, Namen mit SetLength.
    mWatch := TStopwatch.StartNew;
    for mRepeat := 1 to cRepeats do
    begin
      mList := TList<TFileChange>.Create;
      try
        mList.Capacity := Length(mChanges);
        for mChange in mChanges do
        begin
          mList.Add(mChange);
        end;
        mAppended := mList.ToArray;
      finally
        mList.Free;
      end;
      SetLength(mNames, Length(mAppended));
      for mIndex := 0 to High(mAppended) do
      begin
        mNames[mIndex] := mAppended[mIndex].FileName;
      end;
    end;
    mListMs := mWatch.Elapsed.TotalMilliseconds / cRepeats;
    Assert.AreEqual(mSize, Integer(Length(mNames)), 'gleiche Menge');
    mReport := mReport + Format('%d Aenderungen: Anhaengen %.3f ms, Liste %.3f ms'#13#10, [mSize, mAppendMs, mListMs]);
  end;
  TFile.WriteAllText(TPath.Combine(TPath.GetTempPath, 'dpcc-filechanges-bench.txt'), mReport);
end;

initialization
  TDUnitX.RegisterTestFixture(TLspServerHostTests);
  TDUnitX.RegisterTestFixture(TLspServerVersionTests);
  TDUnitX.RegisterTestFixture(TShellFileChangesTests);

end.
