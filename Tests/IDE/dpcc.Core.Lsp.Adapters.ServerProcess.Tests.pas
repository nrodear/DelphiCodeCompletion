unit dpcc.Core.Lsp.Adapters.ServerProcess.Tests;

// dpcc.LspServer.exe als Kindprozess (Betriebsart Server, Schritt A1), ohne IDE:
// - TDpccLspServerExeTests: die reinen Funktionen aus dpcc.Core.Lsp.ServerExe (Orte der EXE, die neueste gewinnt,
//   Versionsabgleich) und die Angaben zu stderr in dpcc.Core.Lsp.Crashes. Ohne EXE. Seit Schritt A2 dazu: Wahl des
//   Sprachservers je wirksamer Betriebsart (auch ohne EXE), Ablage der EXE und --cache-root, Ziel von „Index neu
//   aufbauen“, die Zeilen fürs dpcc.log und processId in initialize.
// - TLspServerProcessTests: der Adapter dpcc.Core.Lsp.Adapters.ServerProcess gegen die ECHTE gebaute EXE, die neben
//   dem Testprogramm liegt (Output\Win32\Debug\Bin). Der Test spricht mit ihr wie das Plugin über TLspSession
//   (clientInfo "dpcc"): Start, initialize, didOpen, completion, sauberes Ende; Typen und Mitglieder der IDE
//   (dpcc/ideTypes, Nachfrage dpcc/ideMembersWanted, dpcc/ideMembers); hartes Ende von außen; Bindung an den
//   Elternprozess (Job-Objekt); Freigabe ohne shutdown; ein Kindprozess, der nicht liest oder nicht endet; fehlende
//   und unbrauchbare EXE. Fehlt die EXE, scheitern die Tests, die sie brauchen, mit einem Hinweis.
// Ablage, Protokoll und globale Einstellungen der EXE liegen für die Dauer eines Tests in einem eigenen Temp-Ordner
// (DPCC_LSPSERVER_CACHE_ROOT und APPDATA nur im Testprozess, der Kindprozess erbt sie), nie im Profil des Benutzers.
// dpcc.json schließt Such- und Bibliothekspfade aus: Der Test braucht nur die eigene Unit, und der Server liest die
// RTL nicht ein. Der erste Lauf ist ungemessen ([SetupFixture]).

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.Adapters.ServerProcess;

type
  [TestFixture]
  TDpccLspServerExeTests = class
  public
    /// <summary>Die neueste vorhandene Datei gewinnt, auch gegen den früheren Ort (ältere 64-Bit-EXE gegen neuere
    /// 32-Bit-EXE); bei gleicher Zeit der frühere Ort; ohne Datei ''.</summary>
    [Test]
    procedure NewestCandidateWins;
    /// <summary>Die Orte der EXE je Lage des Plugins, ausgeschrieben und in der Reihenfolge der Suche (Setup,
    /// Entwicklungsbaum, neben dem Plugin; 32-Bit-Windows nur 32 Bit; ohne Plugin keine).</summary>
    [Test]
    procedure CandidatesAsRedirect;
    /// <summary>Mit echten Dateien: Locate liest die Änderungszeit und nimmt die neuere EXE.</summary>
    [Test]
    procedure LocateByFileTimeOnDisk;
    /// <summary>Gleiche Version: kein Befund; andere oder keine: Befund mit beiden Versionen.</summary>
    [Test]
    procedure VersionCheck;
    /// <summary>Dateinamen für stderr und die Protokollzeile mit Zeilen auf stderr; die Zeile für den eingebauten
    /// Server bleibt, wie sie war.</summary>
    [Test]
    procedure StderrNamesAndExitLine;
    /// <summary>Wahl des Sprachservers je wirksamer Betriebsart (Schritt A2): Aus und Plugin nehmen den eingebauten,
    /// Server die EXE; ohne EXE arbeitet auch in Server der eingebaute, und die Wahl sagt es (ExeMissing).</summary>
    [Test]
    procedure ServerChoicePerMode;
    /// <summary>Ablage der EXE nach derselben Regel wie in der EXE (Shell.LspServer.Options): Umgebungsvariable,
    /// sonst LOCALAPPDATA\dpcc.LspServer. Die Befehlszeile --cache-root "…" liest die EXE wieder zum selben Ordner,
    /// auch mit Leerzeichen und mit Pfadtrenner am Ende; ohne Ordner keine Parameter.</summary>
    [Test]
    procedure CacheRootAndArguments;
    /// <summary>„Index neu aufbauen“ leert in der Betriebsart Server mit gefundener EXE die Ablage der EXE, sonst
    /// (Plugin, Aus, Server ohne EXE, ohne bekannten Ordner) die des Plugins.</summary>
    [Test]
    procedure RebuildTargetPerChoice;
    /// <summary>Zeilen fürs dpcc.log: Start mit PID und dem Ort der Warnungen des Servers, „nicht gefunden“ ohne
    /// Pfad, Versionsabweichung mit beiden Versionen und „arbeitet trotzdem“; keine nennt einen Pfad des Rechners.
    /// </summary>
    [Test]
    procedure LogLinesWithoutMachinePaths;
    /// <summary>initialize nennt die Prozessnummer des Clients als processId; ohne Angabe null wie bisher.</summary>
    [Test]
    procedure InitializeCarriesProcessId;
  end;

  [TestFixture]
  TLspServerProcessTests = class
  private
    FFolder: string;
    FUnitFile: string;
    FProjectFile: string;
    FExe: string;
    FOldCacheRoot: string;
    FOldAppData: string;
    function LogFolder: string;
    /// <summary>Scheitert mit Hinweis, wenn die EXE nicht neben dem Testprogramm liegt.</summary>
    procedure RequireExe;
    function StartOf(const AExeName, AArguments: string): TLspServerProcessStart;
    /// <summary>Startet die echte EXE; der Test scheitert, wenn das nicht gelingt.</summary>
    procedure StartServer(out AServer: TLspServerProcess; out ARef: IDpccLspServer);
    /// <summary>Ein Lauf: Start, initialize, didOpen, completion, Ende; die Namen aus der Antwort.</summary>
    function RunCycle: string;
  public
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Start (ohne spürbares Warten), initialize als Client "dpcc" mit passender Version, didOpen,
    /// completion; nach der Freigabe gibt es den Prozess nicht mehr, Exit-Code 0. stderr und Ablage liegen im
    /// Temp-Ordner des Tests.</summary>
    [Test]
    procedure CompletesAndEndsCleanly;
    /// <summary>dpcc/ideTypes wird angenommen, die Nachfrage dpcc/ideMembersWanted kommt beim Client an, und die
    /// Mitglieder aus dpcc/ideMembers stehen danach in der Vervollständigung.</summary>
    [Test]
    procedure IdeTypesAndMembers;
    /// <summary>Der Prozess wird von außen hart beendet: Der Adapter schließt den Client mit dem Exit-Code, neue
    /// Anfragen scheitern sofort, die Freigabe hängt nicht.</summary>
    [Test]
    procedure KilledFromOutsideReportsExit;
    /// <summary>Elternbindung: Der Prozess hängt am Job-Objekt; geht dessen Handle zu (wie beim Ende des
    /// Elternprozesses), endet er, obwohl seine Eingabe offen ist und niemand shutdown schickt.</summary>
    [Test]
    procedure ParentBindingEndsChild;
    /// <summary>Freigabe des Adapters, ohne dass der Aufrufer shutdown schickt oder den Client schließt, auch gleich
    /// nach dem Start ohne initialize: Der Prozess endet.</summary>
    [Test]
    procedure ReleaseWithoutShutdownEndsChild;
    /// <summary>Mehrmals Start und Ende: kein Thread und kein Handle bleibt übrig.</summary>
    [Test]
    procedure StartsAndStopsRepeatedly;
    /// <summary>Eine zu große server-stderr.log wird beim Start beiseitegelegt; die neue beginnt mit der Kopfzeile.
    /// </summary>
    [Test]
    procedure StderrFileIsRotated;
    /// <summary>Ein Kindprozess, der auf shutdown und exit nicht reagiert, wird nach der Wartezeit beendet.
    /// </summary>
    [Test]
    procedure UncooperativeChildIsTerminated;
    /// <summary>Ein Kindprozess, der seine Eingabe nicht liest: Über der Grenze der Warteschlange wird er beendet
    /// und das Ende mit Exit-Code gemeldet; nichts hängt.</summary>
    [Test]
    procedure NonReadingChildIsEnded;
    /// <summary>EXE fehlt: TryStart liefert False mit klarem Text, keine Ausnahme, nichts bleibt zurück; Create
    /// löst ELspServerProcessError aus.</summary>
    [Test]
    procedure MissingExeFailsWithoutException;
    /// <summary>Eine Datei, die kein Programm ist: TryStart liefert False mit dem Grund von Windows.</summary>
    [Test]
    procedure UnusableExeFailsWithoutException;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.JSON,
  System.Diagnostics,
  System.Generics.Collections,
  dpcc.Text.Product.Version,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Lsp.ServerExe,
  dpcc.Core.Lsp.Crashes,
  dpcc.Core.Lsp.IdeTypes,
  dpcc.Core.Lsp.IdeMembers,
  dpcc.Core.Lsp.Session.Json,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Tests.LeakMonitor,
  Shell.LspServer.Options;

const
  // Zeilen und Spalten 0-basiert wie in LSP.
  cUnitText =
    'unit UProbe;'#13#10 +                 // 0
    'interface'#13#10 +                    // 1
    'uses'#13#10 +                         // 2
    '  FireDAC.Comp.Client;'#13#10 +       // 3
    'type'#13#10 +                         // 4
    '  TFoo = class'#13#10 +               // 5
    '    FWert: Integer;'#13#10 +          // 6
    '    FWeite: Integer;'#13#10 +         // 7
    '    procedure Setze;'#13#10 +         // 8
    '  end;'#13#10 +                       // 9
    'implementation'#13#10 +               // 10
    'procedure TFoo.Setze;'#13#10 +        // 11
    'var'#13#10 +                          // 12
    '  Q: TFDQuery;'#13#10 +               // 13
    'begin'#13#10 +                        // 14
    '  Self.FWe'#13#10 +                   // 15
    '  Q.Exe'#13#10 +                      // 16
    'end;'#13#10 +                         // 17
    'end.';                                // 18

  cDprText =
    'program Probe;'#13#10 +
    'uses'#13#10 +
    '  UProbe in ''UProbe.pas'';'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;

  cDprojText =
    '<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">'#13#10 +
    '    <PropertyGroup>'#13#10 +
    '        <ProjectGuid>{2B7C4E19-5D3A-4F60-8A1E-9C0D7B6A5F43}</ProjectGuid>'#13#10 +
    '        <ProjectVersion>20.3</ProjectVersion>'#13#10 +
    '        <MainSource>Probe.dpr</MainSource>'#13#10 +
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
    '        <DCCReference Include="UProbe.pas"/>'#13#10 +
    '    </ItemGroup>'#13#10 +
    '</Project>'#13#10;

  // Nur die Units des Projekts: kein Einlesen der Installation.
  cNoLibrary = '{"index": {"exclude": ["**"]}}';

  cTimeoutMs = 20000;
  /// <summary>So lange dürfen Threads nach dem Ende noch auslaufen.</summary>
  cSettleMs = 5000;
  /// <summary>Exit-Code, mit dem der Test den Server von außen beendet.</summary>
  cOutsideExitCode = 77;
  /// <summary>PROCESS_QUERY_LIMITED_INFORMATION (fehlt in Winapi.Windows): reicht für den Exit-Code.</summary>
  cProcessQueryLimitedInformation = $1000;

function ProcessHandleCountOf(AProcess: THandle; var ACount: DWORD): BOOL; stdcall;
  external kernel32 name 'GetProcessHandleCount';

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

/// <summary>Eigenes Handle des Tests auf den Prozess AProcessId: warten, Exit-Code lesen, beenden.</summary>
function OpenWatch(AProcessId: Cardinal): THandle;
begin
  Result := OpenProcess(SYNCHRONIZE or cProcessQueryLimitedInformation or PROCESS_TERMINATE, False, AProcessId);
  Assert.IsTrue(Result <> 0, Format('Prozess %d nicht zu öffnen (Fehler %d)', [AProcessId, GetLastError]));
end;

function EndedWithin(AProcess: THandle; AMs: Cardinal): Boolean;
begin
  Result := WaitForSingleObject(AProcess, AMs) = WAIT_OBJECT_0;
end;

function ExitCodeOf(AProcess: THandle): Cardinal;
var
  mCode: DWORD;
begin
  Result := High(Cardinal);
  if GetExitCodeProcess(AProcess, mCode) then
  begin
    Result := mCode;
  end;
end;

function OwnHandleCount: Integer;
var
  mCount: DWORD;
begin
  Result := -1;
  if ProcessHandleCountOf(GetCurrentProcess, mCount) then
  begin
    Result := Integer(mCount);
  end;
end;

/// <summary>Text einer Datei, die ein anderer gerade zum Schreiben offen hält (stderr des laufenden Servers).
/// </summary>
function ReadShared(const AFileName: string): string;
var
  mStream: TFileStream;
  mBytes: TBytes;
begin
  mStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(mBytes, mStream.Size);
    if Length(mBytes) > 0 then
    begin
      mStream.ReadBuffer(mBytes[0], Length(mBytes));
    end;
  finally
    mStream.Free;
  end;
  Result := TEncoding.UTF8.GetString(mBytes);
end;

/// <summary>Wartet, bis der Client geschlossen ist (Lese-Thread des Adapters); False nach AMs.</summary>
function ClosedWithin(const AServer: IDpccLspServer; AMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  mStarted := TThread.GetTickCount64;
  while not AServer.Client.Closed and (TThread.GetTickCount64 - mStarted < AMs) do
  begin
    TThread.Sleep(10);
  end;
  Result := AServer.Client.Closed;
end;

/// <summary>Namen der Vervollständigung an ALine/ACharacter, sortiert und mit Komma getrennt.</summary>
function CompletionNames(ASession: TLspSession; const AFileName: string; ALine, ACharacter: Integer): string;
var
  mResponse: TJSONValue;
  mItem: TDpccCompletionItem;
  mNames: TStringList;
begin
  mResponse := ASession.Completion(AFileName, ALine, ACharacter, cTimeoutMs);
  mNames := TStringList.Create;
  try
    for mItem in TDpccServerCompletionProvider.ItemsFromLsp(mResponse) do
    begin
      mNames.Add(mItem.Name);
    end;
    mNames.Sort;
    Result := mNames.CommaText;
  finally
    mNames.Free;
    mResponse.Free;
  end;
end;

type
  /// <summary>Eigene Benachrichtigungen des Servers (dpcc/…) in der Reihenfolge des Eintreffens; threadsicher.
  /// </summary>
  TDpccNoteLog = class
  private
    FLock: TObject;
    FMethods: TList<string>;
    FParams: TList<string>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AMethod: string; const AParams: TJSONValue);
    /// <summary>Parameter (JSON) der ersten Benachrichtigung AMethod; False ohne.</summary>
    function Find(const AMethod: string; out AParams: string): Boolean;
  end;

constructor TDpccNoteLog.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FMethods := TList<string>.Create;
  FParams := TList<string>.Create;
end;

destructor TDpccNoteLog.Destroy;
begin
  FParams.Free;
  FMethods.Free;
  FLock.Free;
  inherited;
end;

procedure TDpccNoteLog.Add(const AMethod: string; const AParams: TJSONValue);
var
  mJson: string;
begin
  mJson := '';
  if AParams <> nil then
  begin
    mJson := AParams.ToJSON;
  end;
  TMonitor.Enter(FLock);
  try
    FMethods.Add(AMethod);
    FParams.Add(mJson);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TDpccNoteLog.Find(const AMethod: string; out AParams: string): Boolean;
var
  mIndex: Integer;
begin
  AParams := '';
  TMonitor.Enter(FLock);
  try
    mIndex := FMethods.IndexOf(AMethod);
    Result := mIndex >= 0;
    if Result then
    begin
      AParams := FParams[mIndex];
    end;
  finally
    TMonitor.Exit(FLock);
  end;
end;

/// <summary>Empfänger für TLspSession.OnDpccNotification, der nur ALog einfängt.</summary>
function NoteInto(ALog: TDpccNoteLog): TLspDpccNotificationProc;
begin
  Result :=
    procedure(const AMethod: string; const AParams: TJSONValue)
    begin
      ALog.Add(AMethod, AParams);
    end;
end;

{ TDpccLspServerExeTests }

procedure TDpccLspServerExeTests.NewestCandidateWins;
const
  cPlugin = 'D:\Baum\Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl';
  cWin64 = 'D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe';
  cWin32 = 'D:\Baum\Output\Win32\Debug\Bin\dpcc.LspServer.exe';
  cBeside = 'D:\Baum\Output\Win32\Debug\Bpl\dpcc.LspServer.exe';
var
  mTimes: TDictionary<string, TDateTime>;
  mFileTime: TDpccFileTimeFunc;
  mBase: TDateTime;
begin
  mBase := EncodeDate(2026, 12, 4);
  mTimes := TDictionary<string, TDateTime>.Create;
  try
    mFileTime :=
      function(const AFileName: string; out ATime: TDateTime): Boolean
      begin
        Result := mTimes.TryGetValue(UpperCase(AFileName), ATime);
      end;
    Assert.AreEqual('', TDpccLspServerExe.Locate(cPlugin, True, mFileTime), 'keine Datei');
    // Wie im Entwicklungsbaum gefunden: 64 Bit älter, 32 Bit neuer.
    mTimes.Add(UpperCase(cWin64), mBase + EncodeTime(0, 45, 46, 0));
    mTimes.Add(UpperCase(cWin32), mBase + EncodeTime(1, 30, 41, 0));
    Assert.AreEqual(cWin32, TDpccLspServerExe.Locate(cPlugin, True, mFileTime), 'die neuere 32-Bit-EXE');
    // Der erste Ort der Suche ist die ältere 64-Bit-EXE: Es entscheidet die Änderungszeit, nicht die Reihenfolge.
    Assert.AreEqual(cWin64, TDpccLspServerExe.Candidates(cPlugin, True)[0], 'erster Ort ist die ältere 64-Bit-EXE');
    // Neben dem Plugin am neuesten.
    mTimes.Add(UpperCase(cBeside), mBase + EncodeTime(2, 0, 0, 0));
    Assert.AreEqual(cBeside, TDpccLspServerExe.Locate(cPlugin, True, mFileTime), 'neben dem Plugin am neuesten');
    // Gleiche Zeit: der frühere Ort (64 Bit zuerst).
    mTimes.AddOrSetValue(UpperCase(cWin64), mBase + EncodeTime(2, 0, 0, 0));
    Assert.AreEqual(cWin64, TDpccLspServerExe.Locate(cPlugin, True, mFileTime), 'gleiche Zeit: früherer Ort');
    // 32-Bit-Windows kennt die 64-Bit-Orte nicht.
    Assert.AreEqual(cBeside, TDpccLspServerExe.Locate(cPlugin, False, mFileTime), '32-Bit-Windows');
    mTimes.Remove(UpperCase(cBeside));
    Assert.AreEqual(cWin32, TDpccLspServerExe.Locate(cPlugin, False, mFileTime), '32-Bit-Windows ohne Nachbarn');
    Assert.AreEqual('', TDpccLspServerExe.Locate(cPlugin, True, nil), 'ohne Funktion');
    Assert.AreEqual('', TDpccLspServerExe.Newest(nil, mFileTime), 'ohne Orte');
  finally
    mFileTime := nil;
    mTimes.Free;
  end;
end;

procedure TDpccLspServerExeTests.CandidatesAsRedirect;
const
  cExe = 'dpcc.LspServer.exe';
  // Lage des Plugins; die erwarteten Orte dazu mit „|“ getrennt, erst für 32-Bit-Windows, dann für 64-Bit-Windows.
  cPlugins: array[0..5] of string = (
    'D:\Baum\Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl',
    'D:\Baum\Output\Win32\D12\Bpl\dpcc.Plugin290.bpl',
    'C:\Programme\dpcc\bpl\d13\dpcc.Plugin370.bpl',
    'C:\Programme\dpcc\bpl\d12\dpcc.Plugin290.bpl',
    'E:\Irgendwo\dpcc.Plugin370.bpl',
    '');
  cExpected: array[0..5, Boolean] of string = (
    // Entwicklungsbaum, Konfiguration Debug: Debug und Release je Bitbreite, zuletzt neben dem Plugin.
    ('D:\Baum\Output\Win32\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Debug\Bpl\' + cExe,
     'D:\Baum\Output\Win64\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win64\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Debug\Bpl\' + cExe),
    // Entwicklungsbaum, Konfiguration D12: zuerst die eigene Konfiguration, dann Debug und Release.
    ('D:\Baum\Output\Win32\D12\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\D12\Bpl\' + cExe,
     'D:\Baum\Output\Win64\D12\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win64\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win64\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\D12\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Debug\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\Release\Bin\' + cExe + '|' +
     'D:\Baum\Output\Win32\D12\Bpl\' + cExe),
    // Setup, Delphi 13: server\win64 bzw. server\win32 unter dem Programmordner, zuletzt neben dem Plugin.
    ('C:\Programme\dpcc\server\win32\' + cExe + '|' +
     'C:\Programme\dpcc\bpl\d13\' + cExe,
     'C:\Programme\dpcc\server\win64\' + cExe + '|' +
     'C:\Programme\dpcc\server\win32\' + cExe + '|' +
     'C:\Programme\dpcc\bpl\d13\' + cExe),
    // Setup, Delphi 12.
    ('C:\Programme\dpcc\server\win32\' + cExe + '|' +
     'C:\Programme\dpcc\bpl\d12\' + cExe,
     'C:\Programme\dpcc\server\win64\' + cExe + '|' +
     'C:\Programme\dpcc\server\win32\' + cExe + '|' +
     'C:\Programme\dpcc\bpl\d12\' + cExe),
    // Irgendein Ordner (aus dem ZIP entpackt): nur neben dem Plugin.
    ('E:\Irgendwo\' + cExe,
     'E:\Irgendwo\' + cExe),
    // Ohne Plugin keine Orte.
    ('', ''));
var
  mIndex: Integer;
  mIs64: Boolean;
  mOwn: TArray<string>;
begin
  for mIndex := Low(cPlugins) to High(cPlugins) do
  begin
    for mIs64 := False to True do
    begin
      mOwn := TDpccLspServerExe.Candidates(cPlugins[mIndex], mIs64);
      Assert.AreEqual(cExpected[mIndex, mIs64], string.Join('|', mOwn), Format('%s, 64 Bit: %s', [cPlugins[mIndex],
        BoolToStr(mIs64, True)]));
    end;
  end;
  mOwn := TDpccLspServerExe.Candidates(cPlugins[0], True);
  Assert.AreEqual(5, Integer(Length(mOwn)), 'Entwicklungsbaum: Win64 Debug und Release, Win32 ebenso, Nachbar');
  Assert.AreEqual('D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe', mOwn[0], '64 Bit zuerst');
  Assert.AreEqual('D:\Baum\Output\Win32\Debug\Bpl\dpcc.LspServer.exe', mOwn[4], 'zuletzt neben dem Plugin');
  Assert.AreEqual(cExe, TDpccLspServerExe.cServerExe, 'Name der EXE');
end;

procedure TDpccLspServerExeTests.LocateByFileTimeOnDisk;
var
  mRoot, mPlugin, mWin64, mWin32: string;
  mTime: TDateTime;
begin
  mRoot := TPath.Combine(TPath.GetTempPath, Format('dpcc-serverexe-%d-%d', [GetCurrentProcessId,
    TThread.GetTickCount64]));
  mPlugin := mRoot + '\Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl';
  mWin64 := mRoot + '\Output\Win64\Debug\Bin\' + TDpccLspServerExe.cServerExe;
  mWin32 := mRoot + '\Output\Win32\Debug\Bin\' + TDpccLspServerExe.cServerExe;
  ForceDirectories(ExtractFileDir(mWin64));
  ForceDirectories(ExtractFileDir(mWin32));
  try
    Assert.IsFalse(TDpccLspServerExe.FileTime(mWin64, mTime), 'fehlende Datei');
    Assert.AreEqual('', TDpccLspServerExe.Locate(mPlugin, True, TDpccLspServerExe.FileTime), 'keine EXE');
    TFile.WriteAllText(mWin64, 'a');
    TFile.WriteAllText(mWin32, 'b');
    TFile.SetLastWriteTime(mWin64, EncodeDate(2026, 12, 4) + EncodeTime(0, 45, 46, 0));
    TFile.SetLastWriteTime(mWin32, EncodeDate(2026, 12, 4) + EncodeTime(1, 30, 41, 0));
    Assert.IsTrue(TDpccLspServerExe.FileTime(mWin32, mTime), 'vorhandene Datei');
    Assert.IsTrue(SameText(mWin32, TDpccLspServerExe.Locate(mPlugin, True, TDpccLspServerExe.FileTime)),
      'die neuere 32-Bit-EXE');
    TFile.SetLastWriteTime(mWin64, EncodeDate(2026, 12, 4) + EncodeTime(3, 0, 0, 0));
    Assert.IsTrue(SameText(mWin64, TDpccLspServerExe.Locate(mPlugin, True, TDpccLspServerExe.FileTime)),
      'nach dem Neubau die 64-Bit-EXE');
  finally
    try
      TDirectory.Delete(mRoot, True);
    except
      // Ein Rest im Temp-Ordner stört keinen Test.
      on Exception do
        ;
    end;
  end;
end;

procedure TDpccLspServerExeTests.VersionCheck;
var
  mCheck: TDpccServerVersionCheck;
begin
  mCheck := TDpccLspServerExe.CheckVersion('0.1.0', '0.1.0');
  Assert.IsTrue(mCheck.Matches, 'gleich');
  Assert.AreEqual('', mCheck.Finding, 'gleich: kein Befund');
  mCheck := TDpccLspServerExe.CheckVersion(' 0.1.0-RC1 ', '0.1.0-rc1');
  Assert.IsTrue(mCheck.Matches, 'Rand und Groß-/Kleinschreibung zählen nicht');
  mCheck := TDpccLspServerExe.CheckVersion('0.0.9', '0.1.0');
  Assert.IsFalse(mCheck.Matches, 'ungleich');
  Assert.AreEqual('0.0.9', mCheck.ServerVersion);
  Assert.AreEqual('0.1.0', mCheck.PluginVersion);
  Assert.Contains(mCheck.Finding, '0.0.9', 'Befund nennt die Version der EXE');
  Assert.Contains(mCheck.Finding, '0.1.0', 'Befund nennt die Version des Plugins');
  Assert.Contains(mCheck.Finding, TDpccLspServerExe.cServerExe);
  mCheck := TDpccLspServerExe.CheckVersion('', '0.1.0');
  Assert.IsFalse(mCheck.Matches, 'keine Version');
  Assert.Contains(mCheck.Finding, 'keine Version');
  // Ohne Angabe: gegen die Version dieses Plugins.
  Assert.IsTrue(TDpccLspServerExe.CheckVersion(TDpccVersion.cVersion).Matches, 'eigene Version');
  mCheck := TDpccLspServerExe.CheckVersion(TDpccVersion.cVersion + '.1');
  Assert.IsFalse(mCheck.Matches, 'andere als die eigene');
  Assert.AreEqual(TDpccVersion.cVersion, mCheck.PluginVersion);
end;

procedure TDpccLspServerExeTests.StderrNamesAndExitLine;
var
  mPlain, mWithLines, mWithout: string;
begin
  Assert.AreEqual('C:\Logs\server-stderr.log', TDpccServerExits.StderrFileName('C:\Logs'));
  Assert.AreEqual('C:\Logs\server-stderr.1.log', TDpccServerExits.StderrOldFileName('C:\Logs'));
  mPlain := TDpccServerExits.Line($C0000005, 5000, 'textDocument/hover', nil);
  Assert.IsFalse(mPlain.Contains('stderr'), 'eingebauter Server: ohne stderr, wie bisher');
  mWithLines := TDpccServerExits.Line($C0000005, 5000, 'textDocument/hover', nil, 3);
  Assert.StartsWith(mPlain, mWithLines);
  Assert.Contains(mWithLines, '3 Zeilen auf stderr (server-stderr.log)');
  mWithout := TDpccServerExits.Line($C0000005, 5000, 'textDocument/hover', nil, 0);
  Assert.Contains(mWithout, 'nichts auf stderr');
end;

procedure TDpccLspServerExeTests.ServerChoicePerMode;
const
  cExe = 'D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe';
var
  mChoice: TDpccLspServerChoice;
  mMode: TDpccOperatingMode;
begin
  // Aus und Plugin: immer der eingebaute, mit und ohne EXE; nichts fehlt.
  for mMode in [TDpccOperatingMode.Off, TDpccOperatingMode.Plugin] do
  begin
    mChoice := TDpccLspServerChoice.ForMode(mMode, cExe);
    Assert.AreEqual(Ord(TDpccLspServerKind.BuiltIn), Ord(mChoice.Kind), 'eingebaut trotz EXE');
    Assert.AreEqual('', mChoice.ExeName, 'kein Pfad');
    Assert.IsFalse(mChoice.ExeMissing, 'nichts fehlt');
    mChoice := TDpccLspServerChoice.ForMode(mMode, '');
    Assert.AreEqual(Ord(TDpccLspServerKind.BuiltIn), Ord(mChoice.Kind), 'eingebaut ohne EXE');
    Assert.IsFalse(mChoice.ExeMissing, 'ohne EXE fehlt in Aus und Plugin nichts');
  end;
  // Server mit EXE: der eigene Prozess.
  mChoice := TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, '  ' + cExe + ' ');
  Assert.AreEqual(Ord(TDpccLspServerKind.Process), Ord(mChoice.Kind), 'Server: Prozess');
  Assert.AreEqual(cExe, mChoice.ExeName, 'Pfad ohne Rand');
  Assert.IsFalse(mChoice.ExeMissing, 'EXE gefunden');
  // Server ohne EXE: dpcc bleibt benutzbar, es arbeitet der eingebaute.
  mChoice := TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, '');
  Assert.AreEqual(Ord(TDpccLspServerKind.BuiltIn), Ord(mChoice.Kind), 'Server ohne EXE: eingebaut');
  Assert.IsTrue(mChoice.ExeMissing, 'die Wahl sagt, dass die EXE fehlt');
  mChoice := TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, '   ');
  Assert.IsTrue(mChoice.ExeMissing and (mChoice.Kind = TDpccLspServerKind.BuiltIn), 'nur Leerraum zählt nicht');
end;

procedure TDpccLspServerExeTests.CacheRootAndArguments;
const
  cLocal = 'C:\Profil\AppData\Local';
  cOwn = 'E:\Eigene Ablage\Server';
var
  mRoot, mArguments: string;
  mOptions: TLspServerOptions;
begin
  // Dieselbe Regel wie in der EXE: Umgebungsvariable vor LOCALAPPDATA\dpcc.LspServer.
  mRoot := TDpccLspServerExe.CacheRoot('', cLocal);
  Assert.AreEqual(cLocal + '\dpcc.LspServer', mRoot, 'Vorgabe');
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(TLspServerOptions.Parse(nil, '', cLocal).CacheRoot), mRoot),
    'wie die EXE ohne Parameter');
  Assert.AreEqual(cOwn, TDpccLspServerExe.CacheRoot(' ' + cOwn + '\ ', cLocal), 'Umgebungsvariable gilt');
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(TLspServerOptions.Parse(nil, cOwn, cLocal).CacheRoot), cOwn),
    'wie die EXE mit Umgebungsvariable');
  Assert.AreEqual(cLocal + '\dpcc.LspServer', TDpccLspServerExe.CacheRoot('', cLocal + '\'), 'ein Trenner genügt');
  Assert.AreEqual('', TDpccLspServerExe.CacheRoot('', ''), 'ohne beides kein Ordner');
  Assert.AreEqual(TLspServerOptions.cCacheRootVariable, TDpccLspServerExe.cCacheRootVariable, 'Name der Variablen');
  Assert.AreEqual(TLspServerOptions.cFolderName, TDpccLspServerExe.cCacheFolder, 'Name des Ordners');
  // Nie die Ablage des Plugins.
  Assert.IsFalse(SameText(mRoot, cLocal + '\dpcc'), 'nicht der Ordner des Plugins');
  // Befehlszeile: ausdrücklich --cache-root, in Anführungszeichen, ohne Trenner am Ende.
  Assert.AreEqual('', TDpccLspServerExe.Arguments(''), 'ohne Ordner keine Parameter');
  Assert.AreEqual('', TDpccLspServerExe.Arguments('  '), 'Leerraum ist kein Ordner');
  mArguments := TDpccLspServerExe.Arguments(cOwn + '\');
  Assert.AreEqual('--cache-root "' + cOwn + '"', mArguments, 'Befehlszeile');
  // Die EXE liest den Ordner so, auch gegen eine andere Umgebungsvariable.
  mOptions := TLspServerOptions.Parse(['--cache-root', cOwn], 'F:\Anders', cLocal);
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(mOptions.CacheRoot), cOwn), 'Parameter vor Umgebung');
  // Protokoll der EXE unter ihrer Ablage, wie es die Zeile im dpcc.log nennt.
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(mOptions.LogFolder), cOwn + '\Logs\LspServer'),
    'Protokollordner der EXE');
  Assert.AreEqual(TDpccLspServerExe.cCacheRootText + '\Logs\LspServer', TDpccLspServerExe.cLogFolderText,
    'Text des Protokollordners');
  Assert.AreEqual('%LOCALAPPDATA%\' + TDpccLspServerExe.cCacheFolder, TDpccLspServerExe.cCacheRootText,
    'Text der Ablage');
end;

procedure TDpccLspServerExeTests.RebuildTargetPerChoice;
const
  cPluginRoot = 'C:\Profil\AppData\Local\dpcc';
  cServerRoot = 'C:\Profil\AppData\Local\dpcc.LspServer';
  cExe = 'D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe';
var
  mTarget: TDpccRebuildTarget;
  mMode: TDpccOperatingMode;
begin
  // Server mit EXE: die Ablage der EXE.
  mTarget := TDpccLspServerExe.RebuildTarget(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, cExe),
    cPluginRoot, cServerRoot);
  Assert.IsTrue(mTarget.OfServerExe, 'Server: Ablage der EXE');
  Assert.AreEqual(cServerRoot, mTarget.Root, 'Ordner der EXE');
  // Server ohne EXE: Es arbeitet der eingebaute, also dessen Index.
  mTarget := TDpccLspServerExe.RebuildTarget(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, ''),
    cPluginRoot, cServerRoot);
  Assert.IsFalse(mTarget.OfServerExe, 'ohne EXE: Ablage des Plugins');
  Assert.AreEqual(cPluginRoot, mTarget.Root, 'Ordner des Plugins');
  // Aus und Plugin: immer die Ablage des Plugins, auch wenn es die EXE gibt.
  for mMode in [TDpccOperatingMode.Off, TDpccOperatingMode.Plugin] do
  begin
    mTarget := TDpccLspServerExe.RebuildTarget(TDpccLspServerChoice.ForMode(mMode, cExe), cPluginRoot, cServerRoot);
    Assert.IsFalse(mTarget.OfServerExe, 'Aus und Plugin: Ablage des Plugins');
    Assert.AreEqual(cPluginRoot, mTarget.Root, 'Ordner des Plugins');
  end;
  // Ohne bekannten Ordner der EXE wird nichts Fremdes geleert.
  mTarget := TDpccLspServerExe.RebuildTarget(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, cExe),
    cPluginRoot, '  ');
  Assert.IsFalse(mTarget.OfServerExe, 'ohne Ordner der EXE: Ablage des Plugins');
  Assert.AreEqual(cPluginRoot, mTarget.Root, 'Ordner des Plugins');
end;

procedure TDpccLspServerExeTests.LogLinesWithoutMachinePaths;
const
  cExe = 'D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe';
var
  mLine: string;
  mCheck: TDpccServerVersionCheck;
begin
  mLine := TDpccLspServerExe.StartLine(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, cExe), 4711);
  Assert.AreEqual('Sprachserver: dpcc.LspServer.exe gestartet (PID 4711), Ablage %LOCALAPPDATA%\dpcc.LspServer; ' +
    'Warnungen und Fehler des Servers stehen in seinem eigenen Protokoll unter ' +
    '%LOCALAPPDATA%\dpcc.LspServer\Logs\LspServer', mLine, 'Start des Prozesses');
  Assert.IsFalse(mLine.Contains('D:\'), 'kein Pfad des Rechners: ' + mLine);
  Assert.AreEqual('Sprachserver: eingebaut gestartet',
    TDpccLspServerExe.StartLine(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Plugin, cExe), 0), 'Plugin');
  Assert.AreEqual('Sprachserver: eingebaut gestartet, weil dpcc.LspServer.exe nicht gefunden wurde',
    TDpccLspServerExe.StartLine(TDpccLspServerChoice.ForMode(TDpccOperatingMode.Server, ''), 0), 'Server ohne EXE');
  // „Nicht gefunden“: eigener Text ohne Pfad, sagt, wer stattdessen arbeitet.
  mLine := TDpccLspServerExe.MissingLine;
  Assert.Contains(mLine, 'dpcc.LspServer.exe wurde nicht gefunden');
  Assert.Contains(mLine, 'es arbeitet der eingebaute Sprachserver von dpcc');
  Assert.IsFalse(mLine.Contains(':\') or mLine.Contains('\\'), 'kein Pfad: ' + mLine);
  // Version: nur bei Abweichung eine Zeile, mit beiden Versionen; der Server arbeitet trotzdem.
  Assert.AreEqual('', TDpccLspServerExe.VersionLine(TDpccLspServerExe.CheckVersion('0.1.0', '0.1.0')),
    'gleiche Version: keine Zeile');
  mCheck := TDpccLspServerExe.CheckVersion('0.0.9', '0.1.0');
  mLine := TDpccLspServerExe.VersionLine(mCheck);
  Assert.StartsWith('Sprachserver: ', mLine);
  Assert.Contains(mLine, mCheck.Finding);
  Assert.Contains(mLine, '0.0.9');
  Assert.Contains(mLine, '0.1.0');
  Assert.Contains(mLine, 'er arbeitet trotzdem');
end;

procedure TDpccLspServerExeTests.InitializeCarriesProcessId;
var
  mParams: TJSONObject;
  mValue: TJSONValue;
begin
  mParams := TLspSessionJson.InitializeParams(nil, '', nil, False, 'de', 4711);
  try
    mValue := mParams.GetValue('processId');
    Assert.IsTrue(mValue is TJSONNumber, 'processId als Zahl');
    Assert.AreEqual(Int64(4711), (mValue as TJSONNumber).AsInt64, 'Prozessnummer des Clients');
    Assert.AreEqual('processId', mParams.Pairs[0].JsonString.Value, 'steht vorn wie bisher');
  finally
    mParams.Free;
  end;
  // Über 2^31 (Windows vergibt DWORD): nicht negativ.
  mParams := TLspSessionJson.InitializeParams(nil, '', nil, False, '', Cardinal($F0000000));
  try
    Assert.AreEqual(Int64($F0000000), (mParams.GetValue('processId') as TJSONNumber).AsInt64, 'große Nummer');
  finally
    mParams.Free;
  end;
  // Ohne Angabe null, wie vor A2.
  mParams := TLspSessionJson.InitializeParams(nil, '', nil, False, 'de');
  try
    Assert.IsTrue(mParams.GetValue('processId') is TJSONNull, 'ohne Angabe null');
  finally
    mParams.Free;
  end;
  mParams := TLspSessionJson.InitializeParams(nil, '', nil, False, 'de', 0);
  try
    Assert.IsTrue(mParams.GetValue('processId') is TJSONNull, '0 = null');
  finally
    mParams.Free;
  end;
end;

{ TLspServerProcessTests }

procedure TLspServerProcessTests.WarmUp;
begin
  // Einmal ungemessen: Pipes, Threads, Sitzung, Texttabellen und Protokoll belegen ihre Einmal-Speicher.
  Setup;
  try
    try
      if FileExists(FExe) then
      begin
        RunCycle;
      end;
    except
      // Scheitert der Lauf, meldet das der Test selbst.
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
end;

procedure TLspServerProcessTests.Setup;
var
  mProject: string;
begin
  FExe := TPath.Combine(ExtractFileDir(ParamStr(0)), TDpccLspServerExe.cServerExe);
  FFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-serverprocess-%d-%d', [GetCurrentProcessId,
    TThread.GetTickCount64]));
  mProject := TPath.Combine(FFolder, 'Projekt');
  ForceDirectories(TPath.Combine(FFolder, 'Cache'));
  ForceDirectories(TPath.Combine(FFolder, 'AppData'));
  ForceDirectories(mProject);
  // Der Kindprozess erbt die Umgebung: eigene Ablage und eigene globale Einstellungen.
  FOldCacheRoot := System.SysUtils.GetEnvironmentVariable(TLspServerOptions.cCacheRootVariable);
  FOldAppData := System.SysUtils.GetEnvironmentVariable('APPDATA');
  SetProcessVariable(TLspServerOptions.cCacheRootVariable, TPath.Combine(FFolder, 'Cache'));
  SetProcessVariable('APPDATA', TPath.Combine(FFolder, 'AppData'));
  FUnitFile := TPath.Combine(mProject, 'UProbe.pas');
  FProjectFile := TPath.Combine(mProject, 'Probe.dproj');
  TFile.WriteAllText(FUnitFile, cUnitText, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mProject, 'Probe.dpr'), cDprText, TEncoding.UTF8);
  TFile.WriteAllText(FProjectFile, cDprojText, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mProject, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

procedure TLspServerProcessTests.TearDown;
begin
  SetProcessVariable(TLspServerOptions.cCacheRootVariable, FOldCacheRoot);
  SetProcessVariable('APPDATA', FOldAppData);
  try
    if (FFolder <> '') and TDirectory.Exists(FFolder) then
    begin
      TDirectory.Delete(FFolder, True);
    end;
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
  FFolder := '';
  FUnitFile := '';
  FProjectFile := '';
  FExe := '';
  FOldCacheRoot := '';
  FOldAppData := '';
end;

function TLspServerProcessTests.LogFolder: string;
begin
  Result := TPath.Combine(FFolder, 'Logs');
end;

procedure TLspServerProcessTests.RequireExe;
begin
  if not FileExists(FExe) then
  begin
    Assert.Fail('dpcc.LspServer.exe fehlt neben dem Testprogramm; zuerst die Projektgruppe bauen: ' + FExe);
  end;
end;

function TLspServerProcessTests.StartOf(const AExeName, AArguments: string): TLspServerProcessStart;
begin
  Result := TLspServerProcessStart.Create(AExeName, AArguments);
  Result.LogFolder := LogFolder;
end;

procedure TLspServerProcessTests.StartServer(out AServer: TLspServerProcess; out ARef: IDpccLspServer);
var
  mError: string;
begin
  AServer := nil;
  ARef := nil;
  RequireExe;
  Assert.IsTrue(TLspServerProcess.TryStart(StartOf(FExe, ''), ARef, mError), 'Start: ' + mError);
  AServer := ARef as TLspServerProcess;
end;

function TLspServerProcessTests.RunCycle: string;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
begin
  StartServer(mServer, mRef);
  try
    mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
    try
      mSession.SetProjects([FProjectFile]);
      mSession.Initialize;
      mSession.Sync(FUnitFile, cUnitText);
      // Hinter "  Self.FWe".
      Result := CompletionNames(mSession, FUnitFile, 15, 10);
      // Wie StopSessionNow im Plugin: Client schließen, Sitzung freigeben, dann den Server.
      mRef.Client.Close;
    finally
      mSession.Free;
    end;
  finally
    mRef := nil;
  end;
end;

procedure TLspServerProcessTests.CompletesAndEndsCleanly;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
  mWatch: THandle;
  mTimer: TStopwatch;
  mStartMs, mInitMs, mCompletionMs, mStopMs: Int64;
  mNames, mError, mStderr: string;
  mCheck: TDpccServerVersionCheck;
  mExitCode: Cardinal;
begin
  RequireExe;
  mStderr := '';
  mTimer := TStopwatch.StartNew;
  Assert.IsTrue(TLspServerProcess.TryStart(StartOf(FExe, ''), mRef, mError), 'Start: ' + mError);
  mStartMs := mTimer.ElapsedMilliseconds;
  mServer := mRef as TLspServerProcess;
  mWatch := OpenWatch(mServer.ProcessId);
  try
    try
      Assert.IsTrue(mRef.Running, 'Server läuft nach dem Start');
      Assert.IsTrue(mServer.BoundToParent, 'an den eigenen Prozess gebunden');
      mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
      try
        mSession.SetProjects([FProjectFile]);
        mSession.Initialize;
        mInitMs := mTimer.ElapsedMilliseconds;
        Assert.IsTrue(mSession.Initialized, 'initialize beantwortet');
        Assert.IsTrue(mSession.Supports('completionProvider'), 'completionProvider');
        Assert.IsTrue(mSession.Supports('hoverProvider'), 'hoverProvider');
        Assert.IsTrue(mSession.Supports('signatureHelpProvider'), 'signatureHelpProvider');
        Assert.IsTrue(mSession.Supports('definitionProvider'), 'definitionProvider');
        mCheck := TDpccLspServerExe.CheckVersion(mSession.ServerVersion);
        Assert.IsTrue(mCheck.Matches, 'Version der EXE passt zum Plugin: ' + mCheck.Finding);
        mSession.Sync(FUnitFile, cUnitText);
        mNames := CompletionNames(mSession, FUnitFile, 15, 10);
        mCompletionMs := mTimer.ElapsedMilliseconds;
        Assert.Contains(mNames, 'FWert');
        Assert.Contains(mNames, 'FWeite');
        Assert.IsTrue(mRef.Running, 'Server läuft nach der Vervollständigung');
        mRef.Client.Close;
      finally
        mSession.Free;
      end;
      mStderr := mServer.StderrFile;
      mTimer := TStopwatch.StartNew;
    finally
      mRef := nil;
    end;
    mStopMs := mTimer.ElapsedMilliseconds;
    Assert.IsTrue(EndedWithin(mWatch, 0), 'nach der Freigabe gibt es den Prozess nicht mehr');
    mExitCode := ExitCodeOf(mWatch);
    Assert.AreEqual(Cardinal(0), mExitCode, 'Exit-Code nach shutdown und exit');
  finally
    CloseHandle(mWatch);
  end;
  System.Writeln(Format('[serverProcess] Start (TryStart) %d ms, initialize-Antwort nach %d ms, erste ' +
    'Vervollständigung nach %d ms, Ende (Freigabe) %d ms, Exit-Code %d', [mStartMs, mInitMs, mCompletionMs, mStopMs,
    mExitCode]));
  // Der Start wartet nicht auf den Server.
  Assert.IsTrue(mStartMs < 3000, Format('Start blockiert nicht: %d ms', [mStartMs]));
  Assert.IsTrue(mStopMs < TLspServerProcess.cStopMs, Format('Ende ohne Zwang: %d ms', [mStopMs]));
  // stderr in der Datei des Tests, mit Kopfzeile; Ablage und Protokoll der EXE im Temp-Ordner.
  Assert.IsTrue(SameText(TDpccServerExits.StderrFileName(LogFolder), mStderr), 'stderr-Datei: ' + mStderr);
  Assert.Contains(TFile.ReadAllText(mStderr, TEncoding.UTF8), 'Serverstart');
  Assert.IsTrue(Length(TDirectory.GetFiles(TPath.Combine(FFolder, 'Cache\Logs\LspServer'), 'lsp-*.log')) > 0,
    'Protokoll der EXE in der Ablage des Tests');
end;

procedure TLspServerProcessTests.IdeTypesAndMembers;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
  mNotes: TDpccNoteLog;
  mType: TDpccIdeType;
  mDetail: TDpccIdeTypeDetail;
  mMember: TDpccIdeMember;
  mParams, mNames: string;
  mValue: TJSONValue;
  mUnits: TArray<string>;
  mStarted: UInt64;
begin
  mNotes := TDpccNoteLog.Create;
  try
    StartServer(mServer, mRef);
    try
      mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
      try
        mSession.OnDpccNotification := NoteInto(mNotes);
        mSession.SetProjects([FProjectFile]);
        mSession.Initialize;
        mSession.Sync(FUnitFile, cUnitText);
        // Vorher kennt der Server den Typ nicht: keine Mitglieder hinter "  Q.Exe".
        mNames := CompletionNames(mSession, FUnitFile, 16, 7);
        Assert.IsFalse(mNames.Contains('ExecSQL'), 'vor den Typen der IDE: ' + mNames);
        // Wie das Plugin nach initialize: Katalog der Typen ohne Quelltext.
        Assert.IsTrue(TDpccIdeType.FromQualified('FireDAC.Comp.Client.TFDQuery', '', mType), 'Typ');
        mSession.Notify(TDpccIdeTypes.cMethod, TDpccIdeTypes.ToJson([mType]));
        // Die Nachfrage des Servers kommt als Benachrichtigung mit "method" beim Client an.
        mStarted := TThread.GetTickCount64;
        while not mNotes.Find(TDpccIdeMembers.cWantedMethod, mParams) and
          (TThread.GetTickCount64 - mStarted < cTimeoutMs) do
        begin
          TThread.Sleep(20);
        end;
        Assert.IsTrue(mNotes.Find(TDpccIdeMembers.cWantedMethod, mParams), 'dpcc/ideMembersWanted kommt an');
        mValue := TJSONObject.ParseJSONValue(mParams);
        try
          mUnits := TDpccIdeMembers.WantedUnits(mValue);
        finally
          mValue.Free;
        end;
        Assert.AreEqual(1, Integer(Length(mUnits)), 'eine Unit erfragt: ' + mParams);
        Assert.AreEqual('FireDAC.Comp.Client', mUnits[0]);
        // Antwort wie das Plugin: die Mitglieder des Typs.
        mMember := Default(TDpccIdeMember);
        mMember.Kind := 'procedure';
        mMember.Name := 'ExecSQL';
        mMember.Visibility := 'public';
        mDetail := Default(TDpccIdeTypeDetail);
        mDetail.UnitName := 'FireDAC.Comp.Client';
        mDetail.Name := 'TFDQuery';
        mDetail.Kind := 'class';
        mDetail.Members := [mMember];
        mSession.Notify(TDpccIdeMembers.cMethod, TDpccIdeMembers.ToJson([mDetail]));
        // Benachrichtigung ohne Antwort: Die Mitglieder wirken, sobald der Server sie verarbeitet hat.
        mStarted := TThread.GetTickCount64;
        repeat
          mNames := CompletionNames(mSession, FUnitFile, 16, 7);
          if not mNames.Contains('ExecSQL') then
          begin
            TThread.Sleep(100);
          end;
        until mNames.Contains('ExecSQL') or (TThread.GetTickCount64 - mStarted > cTimeoutMs);
        Assert.Contains(mNames, 'ExecSQL', 'Mitglied aus dpcc/ideMembers in der Vervollständigung');
        mRef.Client.Close;
      finally
        mSession.Free;
      end;
    finally
      mServer := nil;
      mRef := nil;
    end;
  finally
    mNotes.Free;
  end;
end;

procedure TLspServerProcessTests.KilledFromOutsideReportsExit;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
  mWatch: THandle;
  mInfo: TLspCloseInfo;
  mRaised: Boolean;
  mTimer: TStopwatch;
begin
  StartServer(mServer, mRef);
  mWatch := OpenWatch(mServer.ProcessId);
  try
    try
      mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
      try
        mSession.SetProjects([FProjectFile]);
        mSession.Initialize;
        mSession.Sync(FUnitFile, cUnitText);
        Assert.IsFalse(mRef.Client.Closed, 'Verbindung offen');
        // Von außen, über das eigene Handle des Tests.
        Assert.IsTrue(TerminateProcess(mWatch, cOutsideExitCode), 'TerminateProcess');
        Assert.IsTrue(ClosedWithin(mRef, cTimeoutMs), 'der Adapter schließt den Client');
        mInfo := mRef.Client.CloseInfo;
        Assert.IsTrue(mInfo.ExitKnown, 'Exit-Code bekannt');
        Assert.AreEqual(Cardinal(cOutsideExitCode), mInfo.ExitCode, 'Exit-Code des Prozesses');
        Assert.IsTrue(mInfo.RuntimeMs >= 0, 'Laufzeit');
        Assert.AreEqual(0, mInfo.ErrorLines, 'nichts auf stderr');
        Assert.IsFalse(mRef.Running, 'Server läuft nicht mehr');
        // Die Zeile fürs Protokoll, wie sie die Absturzlogik bildet.
        Assert.Contains(TDpccServerExits.Line(mInfo.ExitCode, mInfo.RuntimeMs, mInfo.LastMethod, mInfo.OpenMethods,
          mInfo.ErrorLines), 'Code 77');
        // Neue Anfragen scheitern sofort, statt bis zum Zeitlimit zu warten.
        mTimer := TStopwatch.StartNew;
        mRaised := False;
        try
          mRef.Client.Request('textDocument/hover', nil, cTimeoutMs).Free;
        except
          on ELspClientError do
            mRaised := True;
        end;
        Assert.IsTrue(mRaised, 'Anfrage nach dem Ende scheitert');
        Assert.IsTrue(mTimer.ElapsedMilliseconds < 1000, 'ohne Warten');
      finally
        mSession.Free;
      end;
      mTimer := TStopwatch.StartNew;
    finally
      mServer := nil;
      mRef := nil;
    end;
    Assert.IsTrue(mTimer.ElapsedMilliseconds < 3000, Format('Freigabe hängt nicht: %d ms',
      [mTimer.ElapsedMilliseconds]));
    Assert.IsTrue(EndedWithin(mWatch, 0), 'Prozess beendet');
  finally
    CloseHandle(mWatch);
  end;
end;

procedure TLspServerProcessTests.ParentBindingEndsChild;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
  mWatch: THandle;
  mInfo: TLspCloseInfo;
begin
  StartServer(mServer, mRef);
  mWatch := OpenWatch(mServer.ProcessId);
  try
    try
      mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
      try
        mSession.SetProjects([FProjectFile]);
        mSession.Initialize;
        Assert.IsTrue(mServer.BoundToParent, 'der Prozess gehört zum Job-Objekt');
        Assert.IsFalse(EndedWithin(mWatch, 300), 'läuft, solange das Job-Objekt offen ist');
        // Wie beim Ende des Elternprozesses: Windows schließt das Handle des Jobs. Kein shutdown, kein exit, die
        // Eingabe des Servers bleibt offen.
        mServer.CloseParentBinding;
        Assert.IsTrue(EndedWithin(mWatch, cTimeoutMs), 'der Prozess endet mit dem Job-Objekt');
        Assert.IsTrue(ClosedWithin(mRef, cTimeoutMs), 'der Adapter meldet das Ende');
        mInfo := mRef.Client.CloseInfo;
        Assert.IsTrue(mInfo.ExitKnown, 'Exit-Code bekannt');
        System.Writeln(Format('[serverProcess] Ende über das Job-Objekt: Exit-Code %d', [mInfo.ExitCode]));
        Assert.IsFalse(mRef.Running, 'Server läuft nicht mehr');
      finally
        mSession.Free;
      end;
    finally
      mServer := nil;
      mRef := nil;
    end;
  finally
    CloseHandle(mWatch);
  end;
end;

procedure TLspServerProcessTests.ReleaseWithoutShutdownEndsChild;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mSession: TLspSession;
  mWatch: THandle;
  mTimer: TStopwatch;
  mStopMs: Int64;
  mExitCode: Cardinal;
begin
  // 1. Nach initialize und didOpen: Der Aufrufer schließt nichts und schickt nichts.
  StartServer(mServer, mRef);
  mWatch := OpenWatch(mServer.ProcessId);
  try
    try
      mSession := TLspSession.Create(mRef.Client, cTimeoutMs);
      try
        mSession.SetProjects([FProjectFile]);
        mSession.Initialize;
        mSession.Sync(FUnitFile, cUnitText);
      finally
        mSession.Free;
      end;
      mTimer := TStopwatch.StartNew;
    finally
      mServer := nil;
      mRef := nil;
    end;
    mStopMs := mTimer.ElapsedMilliseconds;
    Assert.IsTrue(EndedWithin(mWatch, 0), 'nach der Freigabe gibt es den Prozess nicht mehr');
    mExitCode := ExitCodeOf(mWatch);
    System.Writeln(Format('[serverProcess] Freigabe ohne shutdown des Aufrufers: Ende nach %d ms, Exit-Code %d',
      [mStopMs, mExitCode]));
    // Der Adapter schickt shutdown und exit selbst: sauberes Ende.
    Assert.AreEqual(Cardinal(0), mExitCode, 'Exit-Code');
    Assert.IsTrue(mStopMs < TLspServerProcess.cStopMs, Format('Ende ohne Zwang: %d ms', [mStopMs]));
  finally
    CloseHandle(mWatch);
  end;
  // 2. Gleich nach dem Start, ohne initialize.
  StartServer(mServer, mRef);
  mWatch := OpenWatch(mServer.ProcessId);
  try
    mTimer := TStopwatch.StartNew;
    mServer := nil;
    mRef := nil;
    mStopMs := mTimer.ElapsedMilliseconds;
    Assert.IsTrue(EndedWithin(mWatch, 0), 'ohne initialize: nach der Freigabe gibt es den Prozess nicht mehr');
    System.Writeln(Format('[serverProcess] Freigabe ohne initialize: Ende nach %d ms, Exit-Code %d', [mStopMs,
      ExitCodeOf(mWatch)]));
  finally
    CloseHandle(mWatch);
  end;
end;

procedure TLspServerProcessTests.StartsAndStopsRepeatedly;
const
  cCycles = 5;
var
  mThreads, mHandles, mCycle: Integer;
  mStarted: UInt64;
begin
  RequireExe;
  mThreads := ProcessThreadCount;
  mHandles := OwnHandleCount;
  for mCycle := 1 to cCycles do
  begin
    Assert.Contains(RunCycle, 'FWeite', Format('Lauf %d', [mCycle]));
  end;
  // Lese- und Schreib-Thread sind fort.
  mStarted := TThread.GetTickCount64;
  while (ProcessThreadCount > mThreads) and (TThread.GetTickCount64 - mStarted < cSettleMs) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(ProcessThreadCount <= mThreads, Format('Threads vorher %d, nachher %d', [mThreads,
    ProcessThreadCount]));
  // Je Lauf sechs eigene Handles (Prozess, zwei Pipes, Job, zwei Threads): Bliebe eines je Lauf, fiele es auf.
  Assert.IsTrue(OwnHandleCount - mHandles < cCycles, Format('Handles vorher %d, nachher %d', [mHandles,
    OwnHandleCount]));
end;

procedure TLspServerProcessTests.StderrFileIsRotated;
var
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mFile, mOld, mText: string;
  mStream: TFileStream;
begin
  RequireExe;
  ForceDirectories(LogFolder);
  mFile := TDpccServerExits.StderrFileName(LogFolder);
  mOld := TDpccServerExits.StderrOldFileName(LogFolder);
  // Über der Grenze: beim nächsten Start beiseite.
  mStream := TFileStream.Create(mFile, fmCreate);
  try
    mStream.Size := TDpccServerExits.cStderrMaxBytes + 1;
  finally
    mStream.Free;
  end;
  StartServer(mServer, mRef);
  try
    Assert.IsTrue(FileExists(mOld), 'die große Datei liegt als Vorgänger da');
    Assert.AreEqual(Int64(TDpccServerExits.cStderrMaxBytes + 1), TFile.GetSize(mOld), 'Vorgänger unverändert');
    Assert.IsTrue(TFile.GetSize(mFile) < 200, 'die neue Datei beginnt klein');
    // Lesbar, während der Server läuft und sie offen hält.
    mText := ReadShared(mFile);
    Assert.StartsWith('---- ', mText, 'Kopfzeile');
    Assert.Contains(mText, 'Serverstart');
  finally
    mServer := nil;
    mRef := nil;
  end;
end;

/// <summary>Ein Programm von Windows, das nichts liest und von selbst erst nach rund einer Minute endet.</summary>
function IdleProgram(out AArguments: string): string;
begin
  AArguments := '-n 60 127.0.0.1';
  Result := TPath.Combine(System.SysUtils.GetEnvironmentVariable('SystemRoot'), 'System32\ping.exe');
  if not FileExists(Result) then
  begin
    Assert.Fail('ping.exe von Windows fehlt: ' + Result);
  end;
end;

procedure TLspServerProcessTests.UncooperativeChildIsTerminated;
const
  cStopMs = 300;
var
  mProgram, mArguments, mError: string;
  mStart: TLspServerProcessStart;
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mWatch: THandle;
  mTimer: TStopwatch;
  mStopMs: Int64;
begin
  mProgram := IdleProgram(mArguments);
  mStart := StartOf(mProgram, mArguments);
  mStart.StopMs := cStopMs;
  Assert.IsTrue(TLspServerProcess.TryStart(mStart, mRef, mError), 'Start: ' + mError);
  mServer := mRef as TLspServerProcess;
  mWatch := OpenWatch(mServer.ProcessId);
  try
    Assert.IsFalse(EndedWithin(mWatch, 500), 'läuft und reagiert nicht');
    Assert.IsTrue(mRef.Running);
    mTimer := TStopwatch.StartNew;
    mRef := nil;
    mStopMs := mTimer.ElapsedMilliseconds;
    Assert.IsTrue(EndedWithin(mWatch, 0), 'nach der Freigabe beendet');
    Assert.AreEqual(Cardinal(TLspServerProcess.cKillExitCode), ExitCodeOf(mWatch), 'vom Adapter beendet');
    Assert.IsTrue(mStopMs >= cStopMs, Format('erst nach der Wartezeit: %d ms', [mStopMs]));
    Assert.IsTrue(mStopMs < cStopMs + 3000, Format('begrenzt: %d ms', [mStopMs]));
  finally
    CloseHandle(mWatch);
  end;
end;

procedure TLspServerProcessTests.NonReadingChildIsEnded;
const
  cChunk = 256 * 1024;
  cMaxQueued = 2 * 1024 * 1024;
var
  mProgram, mArguments, mError, mText: string;
  mStart: TLspServerProcessStart;
  mServer: TLspServerProcess;
  mRef: IDpccLspServer;
  mWatch: THandle;
  mInfo: TLspCloseInfo;
  mIndex: Integer;
  mTimer: TStopwatch;
begin
  mProgram := IdleProgram(mArguments);
  mStart := StartOf(mProgram, mArguments);
  mStart.MaxQueuedBytes := cMaxQueued;
  Assert.IsTrue(TLspServerProcess.TryStart(mStart, mRef, mError), 'Start: ' + mError);
  mServer := mRef as TLspServerProcess;
  mWatch := OpenWatch(mServer.ProcessId);
  try
    try
      mText := StringOfChar('x', cChunk);
      mTimer := TStopwatch.StartNew;
      // Puffer der Pipe (1 MiB) und Warteschlange (hier 2 MiB) füllen sich; Senden kehrt jedes Mal sofort zurück.
      mIndex := 0;
      while not mRef.Client.Closed and (mIndex < 64) do
      begin
        mRef.Client.Notify('test/text', TJSONObject.Create(TJSONPair.Create('text', mText)));
        Inc(mIndex);
      end;
      Assert.IsTrue(mTimer.ElapsedMilliseconds < 5000, Format('Senden wartet nicht auf den Server: %d ms',
        [mTimer.ElapsedMilliseconds]));
      Assert.IsTrue(ClosedWithin(mRef, cTimeoutMs), 'der Adapter gibt den Server auf');
      Assert.IsTrue(EndedWithin(mWatch, cTimeoutMs), 'der Prozess ist beendet');
      mInfo := mRef.Client.CloseInfo;
      Assert.IsTrue(mInfo.ExitKnown, 'Exit-Code bekannt');
      Assert.AreEqual(Cardinal(TLspServerProcess.cKillExitCode), mInfo.ExitCode, 'vom Adapter beendet');
      mTimer := TStopwatch.StartNew;
    finally
      mRef := nil;
    end;
    Assert.IsTrue(mTimer.ElapsedMilliseconds < 3000, Format('Freigabe hängt nicht: %d ms',
      [mTimer.ElapsedMilliseconds]));
  finally
    CloseHandle(mWatch);
  end;
end;

procedure TLspServerProcessTests.MissingExeFailsWithoutException;
var
  mMissing, mError: string;
  mRef: IDpccLspServer;
  mRaised: Boolean;
begin
  mMissing := TPath.Combine(TPath.Combine(FFolder, 'fehlt'), TDpccLspServerExe.cServerExe);
  Assert.IsFalse(TLspServerProcess.TryStart(StartOf(mMissing, ''), mRef, mError), 'kein Start');
  Assert.IsNull(mRef, 'kein Server');
  Assert.Contains(mError, mMissing, 'der Text nennt die Datei');
  Assert.Contains(mError, 'nicht gefunden');
  Assert.IsFalse(FileExists(TDpccServerExits.StderrFileName(LogFolder)), 'keine Protokolldatei angelegt');
  // Der Konstruktor selbst meldet es als eigene Ausnahme mit demselben Text.
  mRaised := False;
  try
    TLspServerProcess.Create(mMissing, '').Free;
  except
    on E: ELspServerProcessError do
      mRaised := E.Message = mError;
  end;
  Assert.IsTrue(mRaised, 'ELspServerProcessError mit dem Text');
end;

procedure TLspServerProcessTests.UnusableExeFailsWithoutException;
const
  cRepeats = 5;
var
  mFile, mError: string;
  mRef: IDpccLspServer;
  mHandles, mIndex: Integer;
begin
  mFile := TPath.Combine(FFolder, 'kein-programm.exe');
  TFile.WriteAllText(mFile, 'kein Programm');
  Assert.IsFalse(TLspServerProcess.TryStart(StartOf(mFile, ''), mRef, mError), 'kein Start');
  Assert.IsNull(mRef, 'kein Server');
  Assert.Contains(mError, mFile, 'der Text nennt die Datei');
  Assert.Contains(mError, 'nicht starten');
  // Pipes und Protokolldatei sind wieder zu. Der erste Fehlstart zählt nicht mit: Windows lädt dabei einmalig
  // (Meldungstexte, Prüfung der Datei). Je Fehlstart drei eigene Handles: Bliebe eines je Lauf, fiele es auf.
  mHandles := OwnHandleCount;
  for mIndex := 1 to cRepeats do
  begin
    Assert.IsFalse(TLspServerProcess.TryStart(StartOf(mFile, ''), mRef, mError), 'kein Start');
  end;
  Assert.IsTrue(OwnHandleCount - mHandles < cRepeats, Format('Handles vorher %d, nachher %d', [mHandles,
    OwnHandleCount]));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccLspServerExeTests);
  TDUnitX.RegisterTestFixture(TLspServerProcessTests);

end.
