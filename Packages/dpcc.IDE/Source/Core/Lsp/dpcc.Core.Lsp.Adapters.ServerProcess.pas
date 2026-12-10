unit dpcc.Core.Lsp.Adapters.ServerProcess;

// dpcc.LspServer.exe als Kindprozess des Plugins (Betriebsart Server, Schritt A1): startet die EXE mit umgeleitetem
// stdin/stdout und verbindet sie mit einem TLspClient. Schnittstelle IDpccLspServer wie der Server im IDE-Prozess
// (dpcc.Core.Lsp.Adapters.InProcess): Manager-Kette, Completion und Hover sprechen nur mit TLspClient. Wo die EXE
// liegt und ob ihre Version passt, sagt dpcc.Core.Lsp.ServerExe.
// - Start: "<EXE>" <Parameter>, Arbeitsordner = Ordner der EXE, ohne Fenster; der Prozess erbt genau seine drei
//   Standard-Handles (TDpccProcessLauncher). Create wartet nicht auf den Server: Pipes anlegen, Prozess starten,
//   Threads starten. TryStart ist dasselbe ohne Ausnahme (Fehlertext statt Exception).
// - Schreiben: Write legt die Bytes nur in eine Warteschlange, ein eigener Thread schreibt sie in die Pipe. Liest der
//   Server gerade nicht (etwa beim Einlesen eines großen Projekts), wartet so nie der Hauptthread der IDE an der Pipe;
//   Anfragen kehren nach ihrem Zeitlimit zurück, Benachrichtigungen sofort. Warten mehr als cMaxQueuedBytes, liest
//   der Server nicht mehr: Der Prozess wird beendet und das Ende wie ein Absturz gemeldet (Exit-Code
//   cKillExitCode).
// - Lesen: Ein Lese-Thread reicht die Ausgabe an TLspClient.Receive weiter. Endet der Prozess von selbst (Absturz,
//   von außen beendet), schließt der Thread den Client mit Exit-Code, Laufzeit und Zeilen auf stderr
//   (TLspClient.CloseWith); Neustart und Absturzzählung (dpcc.Core.Lsp.Crashes) greifen dann wie beim Server im
//   IDE-Prozess.
// - stderr geht in die Datei server-stderr.log im Protokollordner (anhängen, eine Kopfzeile je Start), nicht in eine
//   Pipe, die volllaufen und den Server blockieren könnte. Begrenzt: Ist die Datei beim Start größer als
//   TDpccServerExits.cStderrMaxBytes, wird sie nach server-stderr.1.log verschoben (eine Vorgängerdatei). Lässt sich
//   die Datei nicht öffnen, geht stderr nach NUL und das Protokoll sagt es einmal.
// - Ende (Destroy): Client schließen, shutdown und exit über das Protokoll, Eingabe schließen, bis StopMs auf das
//   Ende des Prozesses warten, sonst beenden (TerminateProcess) und warten, bis er fort ist. Beim Entladen bzw.
//   Schließen der IDE (TDpccShutdown, #493) mit kurzen Wartezeiten.
// - Bindung an den Elternprozess: Der Kindprozess hängt an einem Job-Objekt mit „beim Schließen beenden“
//   (TDpccChildJob). Endet die IDE, ohne Destroy zu erreichen (Absturz, Task-Manager), schließt Windows das Handle
//   und beendet den Server samt seinen Kindprozessen. Lässt sich der Job nicht anlegen oder zuordnen, bleibt es beim
//   Ende der Eingabe (der Server endet, wenn seine stdin-Pipe zugeht) und einer Protokollzeile.

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.SyncObjs,
  dpcc.Core.Lsp.Client;

type
  /// <summary>Der Start ist gescheitert (EXE fehlt, Windows lehnt den Start ab); die Meldung ist ein Benutzertext.
  /// </summary>
  ELspServerProcessError = class(Exception);

  /// <summary>Was ein Start braucht.</summary>
  TLspServerProcessStart = record
    /// <summary>Voller Pfad der EXE.</summary>
    ExeName: string;
    /// <summary>Parameter hinter dem Programm; '' ohne.</summary>
    Arguments: string;
    /// <summary>Ordner für server-stderr.log; '' = Protokollordner des Plugins (TDpccGuard.RotatingLog).</summary>
    LogFolder: string;
    /// <summary>So lange wartet die Freigabe nach shutdown und exit auf das Ende des Prozesses; 0 =
    /// TLspServerProcess.cStopMs.</summary>
    StopMs: Cardinal;
    /// <summary>Höchstens so viele Bytes warten auf den Server; 0 = TLspServerProcess.cMaxQueuedBytes.</summary>
    MaxQueuedBytes: Int64;
    class function Create(const AExeName, AArguments: string): TLspServerProcessStart; static;
  end;

  /// <summary>Job-Objekt mit „beim Schließen beenden“: Jeder zugeordnete Prozess (und was er selbst startet) endet,
  /// sobald das letzte Handle des Jobs zugeht, also auch mit dem Ende des eigenen Prozesses.</summary>
  TDpccChildJob = class
  private
    FHandle: THandle;
  public
    /// <summary>Legt den Job an; scheitert das, ist er nicht Valid und Assign liefert False.</summary>
    constructor Create;
    destructor Destroy; override;
    function Valid: Boolean;
    /// <summary>Ordnet AProcess dem Job zu.</summary>
    function Assign(AProcess: THandle): Boolean;
    /// <summary>Gehört AProcess zu diesem Job?</summary>
    function Contains(AProcess: THandle): Boolean;
    /// <summary>Schließt das Handle: Die Prozesse des Jobs enden.</summary>
    procedure Close;
  end;

  TLspServerProcess = class(TInterfacedObject, IDpccLspServer)
  public const
    /// <summary>So lange wartet der Lese-Thread nach dem Ende der Ausgabe auf den Exit-Code.</summary>
    cExitWaitMs = 1000;
    /// <summary>So lange wartet Destroy nach shutdown und exit auf das Ende des Prozesses (der Server begrenzt
    /// seinen Abbau selbst auf 5 s).</summary>
    cStopMs = 6000;
    /// <summary>Dasselbe beim Entladen bzw. Schließen der IDE (TDpccShutdown).</summary>
    cShutdownStopMs = 400;
    /// <summary>So lange wartet Destroy, bis ein beendeter Prozess wirklich fort ist (TerminateProcess kehrt vorher
    /// zurück); beim Entladen bzw. Schließen der IDE cShutdownGoneMs.</summary>
    cGoneMs = 2000;
    cShutdownGoneMs = 150;
    /// <summary>Höchstens so viele Bytes warten auf den Server; darüber gilt er als hängend.</summary>
    cMaxQueuedBytes = 64 * 1024 * 1024;
    /// <summary>Exit-Code, mit dem der Adapter einen Server beendet, der nicht von selbst endet.</summary>
    cKillExitCode = 1;
  private
    FProcess: THandle;
    FProcessId: Cardinal;
    FInputWrite: THandle;
    FOutputRead: THandle;
    FJob: TDpccChildJob;
    FBound: Boolean;
    FReader: TThread;
    FWriter: TThread;
    // Schützt FWriter: Der Lese-Thread antwortet über Write noch, während Destroy den Schreib-Thread abbaut.
    FWriterLock: TObject;
    FClient: TLspClient;
    FStarted: UInt64;
    FStopMs: Cardinal;
    FMaxQueuedBytes: Int64;
    // 1, sobald der Server als hängend beendet wurde (nur einmal melden).
    FUnresponsive: Integer;
    FLogFolder: string;
    // stderr-Datei und ihre Größe nach der Kopfzeile dieses Starts; '' = NUL.
    FStderrFile: string;
    FStderrStart: Int64;
    procedure Write(const ABytes: TBytes);
    /// <summary>Öffnet server-stderr.log zum Anhängen und schreibt die Kopfzeile; sonst NUL. Nicht vererbbar: Das
    /// macht erst TDpccProcessLauncher für den Start.</summary>
    function OpenStderr: THandle;
    procedure CreatePipes(var AInputRead, AOutputWrite: THandle);
    /// <summary>Startet die EXE angehalten, bindet sie an den Job und lässt sie laufen.</summary>
    procedure Launch(const AStart: TLspServerProcessStart; AInput, AOutput, AError: THandle);
    /// <summary>shutdown und exit an den Server, an TLspClient vorbei (der ist schon geschlossen).</summary>
    procedure SendShutdown;
    /// <summary>Lässt den Schreib-Thread den Rest schreiben und beendet ihn; False, wenn der Server nicht las und
    /// das Schreiben abgebrochen werden musste.</summary>
    function StopWriter(AWriterMs, ACancelMs: Cardinal): Boolean;
    procedure StopProcess(AProcessMs: Cardinal);
    /// <summary>Beendet den Prozess, wenn er noch läuft.</summary>
    procedure Kill;
    /// <summary>Der Server liest nicht mehr (Warteschlange voll): Prozess beenden; der Lese-Thread meldet das Ende.
    /// </summary>
    procedure Unresponsive;
    /// <summary>Zeilen, die seit dem Start dieses Servers in server-stderr.log kamen (bei mehreren IDEs auch die
    /// der anderen Server).</summary>
    function StderrLines: Integer;
    /// <summary>Exit-Code (bis cExitWaitMs gewartet), Laufzeit und stderr; leer, wenn dpcc schon geschlossen hat.
    /// Aus dem Lese- oder Schreib-Thread, bevor sie den Client schließen.</summary>
    function EndInfo: TLspCloseInfo;
  public
    /// <summary>Startet die EXE aus AStart; löst bei Fehlern ELspServerProcessError bzw. EOSError aus.</summary>
    constructor Create(const AStart: TLspServerProcessStart); overload;
    /// <summary>Wie oben mit Programm und Parametern, alles andere nach Vorgabe.</summary>
    constructor Create(const AExeName, AArguments: string); overload;
    destructor Destroy; override;
    /// <summary>Wie Create, ohne Ausnahme: False mit dem Grund in AError (Benutzertext), AServer ist dann nil.
    /// </summary>
    class function TryStart(const AStart: TLspServerProcessStart; out AServer: IDpccLspServer;
      out AError: string): Boolean; static;
    function Running: Boolean;
    function GetClient: TLspClient;
    /// <summary>Hängt der Prozess am Job-Objekt (endet er also mit dem eigenen Prozess)?</summary>
    function BoundToParent: Boolean;
    /// <summary>Schließt das Job-Objekt, wie es Windows beim Ende des eigenen Prozesses tut: Der Server endet
    /// sofort, der Lese-Thread meldet das Ende. Letzter Schritt von Destroy; öffentlich für Tests.</summary>
    procedure CloseParentBinding;
    property Client: TLspClient read FClient;
    /// <summary>Prozess-ID des Servers.</summary>
    property ProcessId: Cardinal read FProcessId;
    /// <summary>Datei, in die stderr des Servers geht; '' = NUL.</summary>
    property StderrFile: string read FStderrFile;
  end;

implementation

uses
  System.IOUtils,
  dpcc.WinBase.Process,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Shutdown,
  dpcc.Core.Localization.Language,
  dpcc.Core.Lsp.Crashes;

{$SCOPEDENUMS ON}

type
  /// <summary>Benutzertexte dieser Unit (#1458).</summary>
  TProcessText = (ServerExeNotFound, ServerDidNotStart);
{$SCOPEDENUMS OFF}

const
  cTexts: array[TDpccLanguage, TProcessText] of string = (
    ('Server nicht gefunden: %s',
     'Server ließ sich nicht starten (%s): %s'),
    ('Server not found: %s',
     'Server could not be started (%s): %s'));

/// <summary>Text AId in der Sprache der Oberfläche.</summary>
function UiText(AId: TProcessText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

const
  // FILE_APPEND_DATA: Jedes WriteFile landet am Ende, auch wenn mehrere Server dieselbe Datei offen haben.
  cAppendData = $0004;
  // Puffergröße der Pipe zum Server: 1 MiB.
  cPipeBufferBits = 20;
  // So lange darf der Lese-Thread nach dem Ende des Prozesses noch an der Pipe hängen (ein fremder Prozess hält ihr
  // Schreib-Ende), bevor sein Lesen abgebrochen wird.
  cReaderWaitMs = 2000;

// Eigene Deklaration (Vista und neuer), unabhängig von der Delphi-Version.
function CancelSynchronousIoOf(AThread: THandle): BOOL; stdcall; external kernel32 name 'CancelSynchronousIo';

type
  TReaderThread = class(TThread)
  private
    FHandle: THandle;
    FClient: TLspClient;
    FOwner: TLspServerProcess;
  protected
    procedure Execute; override;
  public
    constructor Create(AHandle: THandle; AClient: TLspClient; AOwner: TLspServerProcess);
  end;

  TWriterThread = class(TThread)
  private
    FHandle: THandle;
    FLock: TObject;
    FQueue: TArray<TBytes>;
    FQueued: Int64;
    FWake: TEvent;
    FFinishing: Boolean;
    FBroken: Boolean;
    FOnBroken: TProc;
    /// <summary>Holt alle wartenden Nachrichten und leert die Warteschlange; AFinishing: Finish wurde gerufen.
    /// </summary>
    function TakeQueue(out AFinishing: Boolean): TArray<TBytes>;
    function WriteAll(const ABytes: TBytes): Boolean;
    procedure Broken;
  protected
    procedure Execute; override;
  public
    /// <summary>AOnBroken läuft im Schreib-Thread, wenn der Server nichts mehr annimmt.</summary>
    constructor Create(AHandle: THandle; const AOnBroken: TProc);
    destructor Destroy; override;
    /// <summary>Reiht ABytes ein; False, wenn damit mehr als AMaxBytes warten (dann nicht eingereiht).</summary>
    function Add(const ABytes: TBytes; AMaxBytes: Int64): Boolean;
    /// <summary>Den Rest noch schreiben, dann enden.</summary>
    procedure Finish;
  end;

/// <summary>Schließt AHandle, wenn es gesetzt ist, und setzt es auf 0 (0 bzw. INVALID_HANDLE_VALUE bleiben
/// unberührt).</summary>
procedure CloseIfOpen(var AHandle: THandle);
begin
  if (AHandle <> 0) and (AHandle <> INVALID_HANDLE_VALUE) then
  begin
    CloseHandle(AHandle);
  end;
  AHandle := 0;
end;

{ TLspServerProcessStart }

class function TLspServerProcessStart.Create(const AExeName, AArguments: string): TLspServerProcessStart;
begin
  Result := Default(TLspServerProcessStart);
  Result.ExeName := AExeName;
  Result.Arguments := AArguments;
end;

{ TDpccChildJob }

constructor TDpccChildJob.Create;
var
  mLimits: TJobObjectExtendedLimitInformation;
begin
  inherited Create;
  // Ohne Namen und nicht vererbbar: Nur dieser Prozess hält den Job.
  FHandle := CreateJobObject(nil, nil);
  if FHandle = 0 then
  begin
    Exit;
  end;
  mLimits := Default(TJobObjectExtendedLimitInformation);
  mLimits.BasicLimitInformation.LimitFlags := JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
  if not SetInformationJobObject(FHandle, JobObjectExtendedLimitInformation, @mLimits, SizeOf(mLimits)) then
  begin
    // Ohne die Grenze bände der Job nichts.
    CloseIfOpen(FHandle);
  end;
end;

destructor TDpccChildJob.Destroy;
begin
  Close;
  inherited;
end;

function TDpccChildJob.Valid: Boolean;
begin
  Result := FHandle <> 0;
end;

function TDpccChildJob.Assign(AProcess: THandle): Boolean;
begin
  Result := Valid and AssignProcessToJobObject(FHandle, AProcess);
end;

function TDpccChildJob.Contains(AProcess: THandle): Boolean;
var
  mInJob: ByteBool;
begin
  mInJob := False;
  Result := Valid and IsProcessInJob(AProcess, FHandle, mInJob) and mInJob;
end;

procedure TDpccChildJob.Close;
begin
  CloseIfOpen(FHandle);
end;

{ TWriterThread }

constructor TWriterThread.Create(AHandle: THandle; const AOnBroken: TProc);
begin
  FHandle := AHandle;
  FOnBroken := AOnBroken;
  FLock := TObject.Create;
  FWake := TEvent.Create(nil, False, False, '');
  inherited Create(False);
end;

destructor TWriterThread.Destroy;
begin
  inherited Destroy;
  FWake.Free;
  FLock.Free;
end;

function TWriterThread.Add(const ABytes: TBytes; AMaxBytes: Int64): Boolean;
begin
  Result := True;
  TMonitor.Enter(FLock);
  try
    // Nimmt der Server nichts mehr an oder endet der Thread, fällt die Nachricht weg.
    if FBroken or FFinishing then
    begin
      Exit;
    end;
    if FQueued + Length(ABytes) > AMaxBytes then
    begin
      Exit(False);
    end;
    FQueue := FQueue + [ABytes];
    Inc(FQueued, Length(ABytes));
  finally
    TMonitor.Exit(FLock);
  end;
  FWake.SetEvent;
end;

procedure TWriterThread.Finish;
begin
  TMonitor.Enter(FLock);
  try
    FFinishing := True;
  finally
    TMonitor.Exit(FLock);
  end;
  FWake.SetEvent;
end;

function TWriterThread.TakeQueue(out AFinishing: Boolean): TArray<TBytes>;
begin
  TMonitor.Enter(FLock);
  try
    Result := FQueue;
    FQueue := nil;
    FQueued := 0;
    AFinishing := FFinishing;
  finally
    TMonitor.Exit(FLock);
  end;
end;

/// <summary>Schreibt ABytes ganz in die Pipe; False, wenn der Server nichts mehr annimmt oder das Schreiben
/// abgebrochen wurde.</summary>
function TWriterThread.WriteAll(const ABytes: TBytes): Boolean;
var
  mWritten: DWORD;
  mOffset: Integer;
begin
  Result := True;
  mOffset := 0;
  while Result and (mOffset < Length(ABytes)) do
  begin
    Result := WriteFile(FHandle, ABytes[mOffset], Length(ABytes) - mOffset, mWritten, nil);
    if Result then
    begin
      Inc(mOffset, Integer(mWritten));
    end;
  end;
end;

procedure TWriterThread.Broken;
begin
  TMonitor.Enter(FLock);
  try
    FBroken := True;
    FQueue := nil;
    FQueued := 0;
  finally
    TMonitor.Exit(FLock);
  end;
  // Wartende Anfragen sollen nicht bis zum Zeitlimit hängen.
  if Assigned(FOnBroken) then
  begin
    FOnBroken();
  end;
end;

procedure TWriterThread.Execute;
var
  mItems: TArray<TBytes>;
  mBytes: TBytes;
  mFinishing: Boolean;
begin
  NameThreadForDebugging('dpcc.LspWriter (Prozess)');
  try
    while True do
    begin
      mItems := TakeQueue(mFinishing);
      if Length(mItems) = 0 then
      begin
        if mFinishing then
        begin
          Break;
        end;
        FWake.WaitFor(INFINITE);
        Continue;
      end;
      for mBytes in mItems do
      begin
        if not WriteAll(mBytes) then
        begin
          Broken;
          Exit;
        end;
      end;
    end;
  except
    // Kein stilles Ende (#493): protokollieren; die Sitzung gilt dann als beendet.
    on E: Exception do
    begin
      TDpccGuard.Report(TDpccFeature.Server, E);
      Broken;
    end;
  end;
end;

{ TReaderThread }

constructor TReaderThread.Create(AHandle: THandle; AClient: TLspClient; AOwner: TLspServerProcess);
begin
  FHandle := AHandle;
  FClient := AClient;
  FOwner := AOwner;
  inherited Create(False);
end;

procedure TReaderThread.Execute;
var
  mBuffer: TBytes;
  mRead: DWORD;
begin
  NameThreadForDebugging('dpcc.LspReader (Prozess)');
  SetLength(mBuffer, 65536);
  try
    try
      while not Terminated do
      begin
        // False bzw. 0, sobald der Server seine Ausgabe geschlossen hat (meist weil er endete).
        if not ReadFile(FHandle, mBuffer[0], Length(mBuffer), mRead, nil) or (mRead = 0) then
        begin
          Break;
        end;
        FClient.Receive(mBuffer, Integer(mRead));
      end;
    except
      // Kein stilles Ende (#493): protokollieren; die Sitzung gilt dann als beendet.
      on E: Exception do
        TDpccGuard.Report(TDpccFeature.Server, E);
    end;
  finally
    FClient.CloseWith(FOwner.EndInfo);
  end;
end;

{ TLspServerProcess }

constructor TLspServerProcess.Create(const AStart: TLspServerProcessStart);
var
  mInputRead, mOutputWrite, mErrorHandle: THandle;
begin
  inherited Create;
  FWriterLock := TObject.Create;
  FStopMs := AStart.StopMs;
  if FStopMs = 0 then
  begin
    FStopMs := cStopMs;
  end;
  FMaxQueuedBytes := AStart.MaxQueuedBytes;
  if FMaxQueuedBytes <= 0 then
  begin
    FMaxQueuedBytes := cMaxQueuedBytes;
  end;
  FLogFolder := AStart.LogFolder;
  // Vor Pipes und Protokolldatei: Fehlt die EXE, bleibt nichts zurück, und die Meldung nennt den Pfad statt eines
  // Fehlercodes von Windows.
  if not FileExists(AStart.ExeName) then
  begin
    raise ELspServerProcessError.CreateFmt(UiText(TProcessText.ServerExeNotFound), [AStart.ExeName]);
  end;
  mInputRead := 0;
  mOutputWrite := 0;
  mErrorHandle := INVALID_HANDLE_VALUE;
  // Die Enden des Kindprozesses schließt das finally auf jedem Weg, auch wenn die zweite Pipe oder der Start
  // scheitert; die eigenen Enden (FInputWrite, FOutputRead) schließt Destroy.
  try
    CreatePipes(mInputRead, mOutputWrite);
    mErrorHandle := OpenStderr;
    Launch(AStart, mInputRead, mOutputWrite, mErrorHandle);
  finally
    CloseIfOpen(mInputRead);
    CloseIfOpen(mOutputWrite);
    CloseIfOpen(mErrorHandle);
  end;
  FStarted := TThread.GetTickCount64;
  FClient := TLspClient.Create(Write);
  FWriter := TWriterThread.Create(FInputWrite,
    procedure
    begin
      FClient.CloseWith(EndInfo);
    end);
  FReader := TReaderThread.Create(FOutputRead, FClient, Self);
end;

constructor TLspServerProcess.Create(const AExeName, AArguments: string);
begin
  Create(TLspServerProcessStart.Create(AExeName, AArguments));
end;

class function TLspServerProcess.TryStart(const AStart: TLspServerProcessStart; out AServer: IDpccLspServer;
  out AError: string): Boolean;
begin
  AServer := nil;
  AError := '';
  try
    AServer := TLspServerProcess.Create(AStart);
    Result := True;
  except
    on E: Exception do
    begin
      AServer := nil;
      AError := E.Message;
      if AError = '' then
      begin
        AError := E.ClassName;
      end;
      Result := False;
    end;
  end;
end;

procedure TLspServerProcess.CreatePipes(var AInputRead, AOutputWrite: THandle);
begin
  // Alle Enden nicht vererbbar; die Kindenden vererbt TDpccProcessLauncher gezielt (R-101).
  // Großer Puffer: Ein ganzer Unit-Text passt meist hinein, ohne auf den Server zu warten.
  if not CreatePipe(AInputRead, FInputWrite, nil, 1 shl cPipeBufferBits) then
  begin
    RaiseLastOSError;
  end;
  if not CreatePipe(FOutputRead, AOutputWrite, nil, 0) then
  begin
    RaiseLastOSError;
  end;
end;

procedure TLspServerProcess.Launch(const AStart: TLspServerProcessStart; AInput, AOutput, AError: THandle);
var
  mLaunch: TDpccProcessLaunch;
  mInfo: TProcessInformation;
  mCommandLine: string;
  mError: DWORD;
begin
  mCommandLine := '"' + AStart.ExeName + '"';
  if Trim(AStart.Arguments) <> '' then
  begin
    mCommandLine := mCommandLine + ' ' + Trim(AStart.Arguments);
  end;
  mLaunch := TDpccProcessLaunch.Create('', mCommandLine, ExtractFileDir(AStart.ExeName), AInput, AOutput, AError);
  // Angehalten starten: Erst am Job, dann läuft der Prozess (und was er startet, gehört von Anfang an dazu).
  mLaunch.Flags := mLaunch.Flags or CREATE_SUSPENDED;
  if not TDpccProcessLauncher.Launch(mLaunch, mInfo) then
  begin
    mError := GetLastError;
    raise ELspServerProcessError.CreateFmt(UiText(TProcessText.ServerDidNotStart), [SysErrorMessage(mError),
      AStart.ExeName]);
  end;
  FProcess := mInfo.hProcess;
  FProcessId := mInfo.dwProcessId;
  FJob := TDpccChildJob.Create;
  FBound := FJob.Assign(FProcess);
  if not FBound then
  begin
    mError := GetLastError;
    TDpccGuard.Log(Format('Server: nicht an den eigenen Prozess gebunden (Job-Objekt, Fehler %d); er endet mit ' +
      'dem Ende seiner Eingabe', [mError]));
  end;
  ResumeThread(mInfo.hThread);
  CloseHandle(mInfo.hThread);
end;

function TLspServerProcess.OpenStderr: THandle;
var
  mFolder, mOld: string;
  mHeader: TBytes;
  mWritten: DWORD;
begin
  FStderrFile := '';
  FStderrStart := 0;
  Result := INVALID_HANDLE_VALUE;
  try
    mFolder := FLogFolder;
    if (mFolder = '') and (TDpccGuard.RotatingLog <> nil) then
    begin
      mFolder := TDpccGuard.RotatingLog.Folder;
    end;
    if mFolder = '' then
    begin
      raise EInOutError.Create('kein Protokollordner');
    end;
    ForceDirectories(mFolder);
    FStderrFile := TDpccServerExits.StderrFileName(mFolder);
    // Zu groß: beiseitelegen. Hält ein anderer Server sie offen, gelingt das wegen FILE_SHARE_DELETE trotzdem.
    if TFile.Exists(FStderrFile) and (TFile.GetSize(FStderrFile) > TDpccServerExits.cStderrMaxBytes) then
    begin
      mOld := TDpccServerExits.StderrOldFileName(mFolder);
      MoveFileEx(PChar(FStderrFile), PChar(mOld), MOVEFILE_REPLACE_EXISTING);
    end;
    Result := CreateFile(PChar(FStderrFile), cAppendData, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
      nil, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if Result = INVALID_HANDLE_VALUE then
    begin
      RaiseLastOSError;
    end;
    mHeader := TEncoding.UTF8.GetBytes(Format('---- %s Serverstart ----'#13#10,
      [FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Now)]));
    WriteFile(Result, mHeader[0], Length(mHeader), mWritten, nil);
    FStderrStart := TFile.GetSize(FStderrFile);
  except
    on E: Exception do
    begin
      if Result <> INVALID_HANDLE_VALUE then
      begin
        CloseHandle(Result);
      end;
      TDpccGuard.Log('stderr des Servers bleibt bei NUL: ' + TDpccGuard.MessageText(E.Message));
      FStderrFile := '';
      Result := CreateFile('NUL', GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
    end;
  end;
end;

function TLspServerProcess.StderrLines: Integer;
const
  cMaxBytes = 4 * 1024 * 1024;
var
  mStream: TFileStream;
  mBytes: TBytes;
  mCount, mIndex: Integer;
begin
  Result := 0;
  if FStderrFile = '' then
  begin
    Exit;
  end;
  try
    mStream := TFileStream.Create(FStderrFile, fmOpenRead or fmShareDenyNone);
    try
      if mStream.Size <= FStderrStart then
      begin
        Exit;
      end;
      mStream.Position := FStderrStart;
      mCount := cMaxBytes;
      if mStream.Size - FStderrStart < mCount then
      begin
        mCount := Integer(mStream.Size - FStderrStart);
      end;
      SetLength(mBytes, mCount);
      mStream.ReadBuffer(mBytes[0], mCount);
    finally
      mStream.Free;
    end;
    for mIndex := 0 to mCount - 1 do
    begin
      if mBytes[mIndex] = 10 then
      begin
        Inc(Result);
      end;
    end;
    // Letzte Zeile ohne Zeilenende zählt mit.
    if (mCount > 0) and (mBytes[mCount - 1] <> 10) then
    begin
      Inc(Result);
    end;
  except
    // Nur eine Zahl fürs Protokoll; ohne Datei bleibt sie 0.
    on Exception do
      Result := 0;
  end;
end;

function TLspServerProcess.EndInfo: TLspCloseInfo;
var
  mCode: DWORD;
  mWaitMs: Cardinal;
begin
  Result := Default(TLspCloseInfo);
  // dpcc beendet den Server selbst (Destroy schließt den Client vorher): kein Absturz, nichts zu warten.
  if (FClient = nil) or FClient.Closed then
  begin
    Exit;
  end;
  Result.RuntimeMs := Int64(TThread.GetTickCount64 - FStarted);
  mWaitMs := cExitWaitMs;
  if TDpccShutdown.Signalled then
  begin
    mWaitMs := 0;
  end;
  if (WaitForSingleObject(FProcess, mWaitMs) = WAIT_OBJECT_0) and GetExitCodeProcess(FProcess, mCode) then
  begin
    Result.ExitKnown := True;
    Result.ExitCode := mCode;
  end;
  Result.ErrorLines := StderrLines;
end;

procedure TLspServerProcess.SendShutdown;
const
  // Eigene Kennung außerhalb der Nummern des Clients; die Antwort geht an den geschlossenen Client.
  cShutdown = '{"jsonrpc":"2.0","id":2147483647,"method":"shutdown"}';
  cExit = '{"jsonrpc":"2.0","method":"exit"}';
begin
  // shutdown, exit, dann Ende der Eingabe (StopProcess): Der Server beendet seine Schleife nach exit mit
  // Exit-Code 0 und wartet nicht mehr auf seinen Lese-Thread.
  if (FProcess <> 0) and (WaitForSingleObject(FProcess, 0) = WAIT_TIMEOUT) then
  begin
    Write(TLspClient.Frame(cShutdown) + TLspClient.Frame(cExit));
  end;
end;

function TLspServerProcess.StopWriter(AWriterMs, ACancelMs: Cardinal): Boolean;
var
  mWriter: TThread;
begin
  Result := True;
  if FWriter = nil then
  begin
    Exit;
  end;
  TWriterThread(FWriter).Finish;
  if WaitForSingleObject(FWriter.Handle, AWriterMs) <> WAIT_OBJECT_0 then
  begin
    // Der Server liest nicht: Schreiben abbrechen; hilft das nicht, den Server beenden (dann scheitert WriteFile).
    Result := False;
    CancelSynchronousIoOf(FWriter.Handle);
    if WaitForSingleObject(FWriter.Handle, ACancelMs) <> WAIT_OBJECT_0 then
    begin
      Kill;
    end;
  end;
  FWriter.WaitFor;
  // Erst aus dem Zugriff nehmen, dann freigeben: Antworten des Lese-Threads fallen danach weg.
  System.TMonitor.Enter(FWriterLock);
  try
    mWriter := FWriter;
    FWriter := nil;
  finally
    System.TMonitor.Exit(FWriterLock);
  end;
  mWriter.Free;
end;

procedure TLspServerProcess.Kill;
begin
  if (FProcess <> 0) and (WaitForSingleObject(FProcess, 0) = WAIT_TIMEOUT) then
  begin
    TerminateProcess(FProcess, cKillExitCode);
  end;
end;

procedure TLspServerProcess.Unresponsive;
begin
  if AtomicExchange(FUnresponsive, 1) <> 0 then
  begin
    Exit;
  end;
  TDpccGuard.Log(Format('Server liest nicht mehr (über %d MB warten): Prozess %d wird beendet',
    [FMaxQueuedBytes div (1024 * 1024), FProcessId]));
  Kill;
end;

procedure TLspServerProcess.StopProcess(AProcessMs: Cardinal);
var
  mGoneMs: Cardinal;
begin
  // stdin schließen: Nach exit liest der Server nichts mehr; ohne exit sieht er das Ende der Eingabe und endet.
  CloseIfOpen(FInputWrite);
  if (FProcess <> 0) and (WaitForSingleObject(FProcess, AProcessMs) <> WAIT_OBJECT_0) then
  begin
    TDpccGuard.Log(Format('Server endete nicht binnen %d ms; Prozess %d wird beendet', [AProcessMs, FProcessId]));
    Kill;
  end;
  // Was der Server selbst gestartet hat, endet mit dem Job.
  CloseParentBinding;
  // TerminateProcess und das Schließen des Jobs kehren zurück, bevor der Prozess fort ist. Nach Destroy soll es ihn
  // nicht mehr geben (Sperren der Index-Caches, ein neuer Start gleich danach); nach einem Ende von selbst kehrt das
  // sofort zurück.
  if FProcess <> 0 then
  begin
    mGoneMs := cGoneMs;
    if TDpccShutdown.Signalled then
    begin
      mGoneMs := cShutdownGoneMs;
    end;
    if WaitForSingleObject(FProcess, mGoneMs) <> WAIT_OBJECT_0 then
    begin
      TDpccGuard.Log(Format('Server: Prozess %d ist %d ms nach dem Beenden noch da', [FProcessId, mGoneMs]));
    end;
  end;
  if FReader <> nil then
  begin
    // Hält ein fremder Prozess das Schreib-Ende der Pipe (geerbt), sähe der Lese-Thread ihr Ende nie.
    // Wiederholt: Ein Abbruch zwischen zwei Lesevorgängen träfe nichts.
    while WaitForSingleObject(FReader.Handle, cReaderWaitMs) <> WAIT_OBJECT_0 do
    begin
      FReader.Terminate;
      CancelSynchronousIoOf(FReader.Handle);
    end;
    FReader.WaitFor;
    FreeAndNil(FReader);
  end;
  // Erst nach dem Lese-Thread: Der fragt beim Ende den Exit-Code über dieses Handle ab (EndInfo).
  CloseIfOpen(FProcess);
  CloseIfOpen(FOutputRead);
end;

destructor TLspServerProcess.Destroy;
var
  mProcessMs: Cardinal;
  mDrained: Boolean;
begin
  if FClient <> nil then
  begin
    FClient.Close;
  end;
  SendShutdown;
  // Schreib-Thread beenden; hängt er an einem Server, der nicht liest, den Server beenden.
  // Beim Entladen bzw. Schließen der IDE (#493): alles zusammen unter TDpccShutdown.cStopMs.
  if TDpccShutdown.Signalled then
  begin
    mDrained := StopWriter(300, 150);
    mProcessMs := cShutdownStopMs;
  end
  else
  begin
    mDrained := StopWriter(1000, 500);
    mProcessMs := FStopMs;
  end;
  if not mDrained then
  begin
    // Wer nicht liest, hat auch shutdown und exit nicht gesehen: nicht weiter warten.
    Kill;
  end;
  StopProcess(mProcessMs);
  FJob.Free;
  FClient.Free;
  FWriterLock.Free;
  inherited;
end;

procedure TLspServerProcess.Write(const ABytes: TBytes);
var
  mFits: Boolean;
begin
  if Length(ABytes) = 0 then
  begin
    Exit;
  end;
  mFits := True;
  System.TMonitor.Enter(FWriterLock);
  try
    // nil: Destroy hat den Schreib-Thread schon abgebaut (Antwort des Lese-Threads beim Beenden).
    if FWriter <> nil then
    begin
      mFits := TWriterThread(FWriter).Add(ABytes, FMaxQueuedBytes);
    end;
  finally
    System.TMonitor.Exit(FWriterLock);
  end;
  if not mFits then
  begin
    Unresponsive;
  end;
end;

function TLspServerProcess.GetClient: TLspClient;
begin
  Result := FClient;
end;

function TLspServerProcess.Running: Boolean;
begin
  Result := (FProcess <> 0) and (WaitForSingleObject(FProcess, 0) = WAIT_TIMEOUT) and (FClient <> nil) and
    not FClient.Closed;
end;

function TLspServerProcess.BoundToParent: Boolean;
begin
  Result := FBound and (FJob <> nil) and (FProcess <> 0) and FJob.Contains(FProcess);
end;

procedure TLspServerProcess.CloseParentBinding;
begin
  if FJob <> nil then
  begin
    FJob.Close;
  end;
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Lsp.Adapters.ServerProcess', cTexts[TDpccLanguage.German],
    cTexts[TDpccLanguage.English]);

end.
