unit dpcc.IDE.Foundation.ModeReport;

// Der gemessene Satz „wer antwortet“ in der IDE (Auftrag MS, Schritt 3a): Regeln und Texte stehen in
// dpcc.Core.Settings.ModeState; hier nur die Messung und die Ausgabe. Seit dem 04.12.2026 kommen die Angaben nicht
// mehr von der Umleitung von DelphiLSP (die gibt es nicht mehr), sondern vom Sprachserver, den dpcc selbst startet.
//   - Sprachserver von dpcc (TDpccOwnServer): wo dpcc.LspServer.exe liegt (gemerkter Stand der Suche,
//     dpcc.Core.Lsp.ServerExe), welche Betriebsart der nächste Start nimmt (BeginStart, vom Hauptthread gesetzt und
//     von der Fabrik im Start-Thread gelesen), welcher Server zuletzt gestartet wurde und mit welcher Prozessnummer
//     (NoteStarted), und dass dpcc ihn selbst beendet hat (NoteStopped vergisst die Prozessnummer; ein von selbst
//     beendetes dpcc.LspServer.exe behält sie, daran erkennt der Satz „beendet“).
//   - Messen (TakeReading, Measure): gewählte Betriebsart und Betriebsart vom Start aus dem Speicher
//     (TDpccIdeSettings), der Stand von TDpccOwnServer mit einem Lebenszeichen des Prozesses (Handle öffnen,
//     Wartezeit 0), das zuletzt gesehene DelphiLSP.exe der IDE und der Stand der Sitzung über OwnServerProbe (setzt
//     die Anmeldung auf den Manager; liest nur den Zustand der Sitzung). Nichts davon wartet, sucht Dateien oder liest
//     die Registry: Die IDE hängt daran nie.
//   - Ansagen (Check): reiht genau eine Prüfung in den Hauptthread ein (mehrere Anstöße fallen zusammen). Sie misst
//     und gibt den Satz nur aus, wenn er feststeht und sich gegenüber dem zuletzt gezeigten geändert hat
//     (TDpccModeAnnouncer): eine Zeile im Reiter „dpcc“ des Meldungsfensters, derselbe Satz auf Deutsch in dpcc.log,
//     die Zeile mit allen Angaben (TDpccModeState.LogLine) im Diagnoseprotokoll, wenn „Ablauf protokollieren“ an ist.
//     Kein Fenster, kein Kennzeichen in der Liste, kein Zeitgeber, der den Reiter füllt.
//   - Anstöße: das Ende der Anmeldung (Start), jeder Phasenwechsel der Sitzung (Manager, SetPhase), OK im
//     Optionsdialog und die Wahl im Code-Insight-Dialog der IDE (dpcc.IDE.Completion.Register, SettingsChanged), ein
//     geänderter Grund, warum der Sprachserver nicht startet (Manager, StartAllowed), und Poll.
//   - Poll: Start und Ende von DelphiLSP.exe bzw. dpcc.LspServer.exe sind keine Ereignisse der IDE. Der ohnehin
//     laufende Wächter-Thread (dpcc.IDE.Foundation.Watchdog) vergleicht deshalb etwa einmal je Sekunde im Hintergrund
//     Prozessnummern und Lebenszeichen mit dem Stand davor und stößt nur bei einer Änderung Check an. DelphiLSP.exe
//     sucht er dabei unter den Kindprozessen der IDE (Prozessliste von Windows), solange keines bekannt ist nur bei
//     jedem dritten Vergleich.
// Grenzen der Messung: Von mehreren DelphiLSP.exe der IDE zählt eines (das erste der Prozessliste).

interface

uses
  System.SysUtils,
  dpcc.Core.Lsp.ServerExe,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ModeState;

type
  /// <summary>Was über den Sprachserver von dpcc in dieser IDE bekannt ist (siehe Kopf der Unit). Alle Methoden sind
  /// aus jedem Thread rufbar; nur LocateExe greift auf Dateien zu.</summary>
  TDpccOwnServer = class
  public
    /// <summary>dpcc.LspServer.exe neu suchen (Dateizugriff: Änderungszeit an höchstens sieben Orten) und das
    /// Ergebnis merken; '' ohne Fund.</summary>
    class function LocateExe: string; static;
    /// <summary>Gemerkter Ort von dpcc.LspServer.exe; sucht nur, wenn noch nie gesucht wurde.</summary>
    class function ExeName: string; static;
    /// <summary>Gemerkter Stand der Suche, ohne Dateizugriff; False, solange nicht gesucht wurde.</summary>
    class function ExeFound: Boolean; static;
    /// <summary>Ablage von dpcc.LspServer.exe (TDpccLspServerExe.CacheRoot aus der Umgebung dieses Prozesses).
    /// </summary>
    class function CacheRoot: string; static;
    /// <summary>Wahl des Sprachservers für die wirksame Betriebsart AEffective mit dem gemerkten Ort der EXE.
    /// </summary>
    class function Choice(AEffective: TDpccOperatingMode): TDpccLspServerChoice; static;
    /// <summary>Hauptthread, vor einem Start: Die Fabrik im Start-Thread nimmt den Server für AEffective
    /// (WantedMode); bis der Start übernommen ist, gilt diese Wahl auch als „zuletzt gestartet“.</summary>
    class procedure BeginStart(AEffective: TDpccOperatingMode); static;
    /// <summary>Betriebsart des laufenden bzw. nächsten Starts (BeginStart).</summary>
    class function WantedMode: TDpccOperatingMode; static;
    /// <summary>Ein Start ist übernommen: AProcess = dpcc.LspServer.exe mit der Prozessnummer APid, sonst der
    /// eingebaute Sprachserver.</summary>
    class procedure NoteStarted(AProcess: Boolean; APid: Cardinal); static;
    /// <summary>dpcc hat die Sitzung selbst beendet: Die Prozessnummer gilt nicht mehr.</summary>
    class procedure NoteStopped; static;
    /// <summary>Der zuletzt gestartete (bzw. gerade startende) Sprachserver ist dpcc.LspServer.exe.</summary>
    class function StartedProcess: Boolean; static;
    /// <summary>Prozessnummer des zuletzt gestarteten dpcc.LspServer.exe; 0 ohne.</summary>
    class function ProcessPid: Integer; static;
    /// <summary>Der Prozess ProcessPid lebt (Handle öffnen, Wartezeit 0).</summary>
    class function ProcessRunning: Boolean; static;
    /// <summary>True genau beim ersten Aufruf je geladenem Plugin für AWhat (0 = „EXE fehlt“, 1 = „Version passt
    /// nicht“): für Zeilen, die nur einmal je Sitzung erscheinen.</summary>
    class function FirstTime(AWhat: Integer): Boolean; static;
  end;

  TDpccModeReport = class
  private class var
    FOwnServerProbe: TFunc<TDpccOwnServerReading>;
  public const
    /// <summary>Poll vergleicht in jedem so vielten Takt des Wächter-Threads (50 ms), also etwa einmal je Sekunde.
    /// </summary>
    cPollEveryTicks = 20;
    /// <summary>Solange kein DelphiLSP.exe der IDE bekannt ist, sucht nur jeder so vielte Vergleich danach.</summary>
    cScanEveryPolls = 3;
  public
    /// <summary>Rohwerte jetzt messen, ohne Wartezeit und ohne Dateizugriff (Hauptthread).</summary>
    class function TakeReading: TDpccModeReading; static;
    /// <summary>Angaben für den Satz aus einer frischen Messung (Hauptthread).</summary>
    class function Measure: TDpccModeFacts; static;
    /// <summary>Der Satz „wer antwortet“ aus einer frischen Messung, in der Sprache der Oberfläche (Optionsseite;
    /// Hauptthread). '' bei einem Fehler.</summary>
    class function Sentence: string; static;
    /// <summary>Am Ende der Anmeldung: dpcc.LspServer.exe einmal suchen, Ansagen freigeben und den ersten Satz
    /// einreihen.</summary>
    class procedure Start; static;
    /// <summary>Beim Abmelden: nichts mehr ansagen; OwnServerProbe leeren.</summary>
    class procedure Stop; static;
    /// <summary>Etwas kann sich geändert haben: eine Prüfung in den Hauptthread einreihen (aus jedem Thread; mehrere
    /// Aufrufe vor der Prüfung fallen zusammen). Vor Start und nach Stop nichts.</summary>
    class procedure Check; static;
    /// <summary>Im Wächter-Thread: Prozessnummern und Lebenszeichen mit dem Stand davor vergleichen, bei einer
    /// Änderung Check. Fasst weder VCL noch Open Tools API an.</summary>
    class procedure Poll; static;
    /// <summary>Zeile in den Reiter „dpcc“ des Meldungsfensters (nur im Hauptthread).</summary>
    class procedure ShowInTab(const AText: string); static;
    /// <summary>Stand der Sitzung des Sprachservers (setzt die Anmeldung auf den Manager; nur im Hauptthread
    /// gerufen). Ohne gilt er als nicht angefragt.</summary>
    class property OwnServerProbe: TFunc<TDpccOwnServerReading> read FOwnServerProbe write FOwnServerProbe;
  end;

implementation

uses
  Winapi.Windows,
  Winapi.TlHelp32,
  System.SyncObjs,
  ToolsAPI,
  dpcc.Core.Localization.Language,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Flow,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.CodeInsight.Manager.Paths;

const
  cMessageGroup = 'Code Completion - dpcc';
  cIdeLspExe = 'DelphiLSP.exe';

type
  /// <summary>Was Poll vergleicht: alles, was sich ohne Ereignis der IDE ändert.</summary>
  TProcessStamp = record
    ProcessPid: Integer;
    ProcessRunning: Boolean;
    LspPid: Integer;
    LspRunning: Boolean;
    function Same(const AOther: TProcessStamp): Boolean;
  end;

var
  /// <summary>1 zwischen Start und Stop.</summary>
  Active: Integer;
  /// <summary>1, solange eine Prüfung eingereiht ist.</summary>
  Pending: Integer;
  /// <summary>Zuletzt gezeigter Satz und zuletzt geschriebene Zeile (nur Hauptthread).</summary>
  Announcer: TDpccModeAnnouncer;
  /// <summary>Stand beim letzten Poll und Zähler bis zur nächsten Suche nach DelphiLSP.exe (nur Wächter-Thread).
  /// </summary>
  LastStamp: TProcessStamp;
  ScanCountdown: Integer;
  /// <summary>Zuletzt gesehenes DelphiLSP.exe der IDE; 0 ohne (aus jedem Thread gelesen).</summary>
  IdeLspPid: Integer;
  /// <summary>Stand von TDpccOwnServer: Ord der Betriebsart des Starts, 1 = zuletzt gestartet ist der Prozess,
  /// dessen Prozessnummer, 1 = EXE gefunden, 1 = schon gesucht, Bits der einmaligen Zeilen.</summary>
  WantedModeOrd: Integer;
  StartedIsProcess: Integer;
  StartedPid: Integer;
  ExeFoundFlag: Integer;
  ExeSearched: Integer;
  OnceFlags: array[0..1] of Integer;
  /// <summary>Gemerkter Ort der EXE (unter ExeLock).</summary>
  ExeLock: TCriticalSection;
  ExePath: string;

/// <summary>Lebt der Prozess APid? Ohne Wartezeit.</summary>
function PidRunning(APid: Integer): Boolean;
var
  mHandle: THandle;
begin
  Result := False;
  if APid = 0 then
  begin
    Exit;
  end;
  mHandle := OpenProcess(SYNCHRONIZE, False, Cardinal(APid));
  if mHandle = 0 then
  begin
    Exit;
  end;
  try
    Result := WaitForSingleObject(mHandle, 0) = WAIT_TIMEOUT;
  finally
    CloseHandle(mHandle);
  end;
end;

/// <summary>Prozessnummer eines DelphiLSP.exe, das diese IDE gestartet hat; 0 ohne. Liest die Prozessliste von
/// Windows (nur im Wächter-Thread).</summary>
function FindIdeLsp: Integer;
var
  mSnapshot: THandle;
  mEntry: TProcessEntry32;
  mSelf: Cardinal;
begin
  Result := 0;
  mSnapshot := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if mSnapshot = INVALID_HANDLE_VALUE then
  begin
    Exit;
  end;
  try
    mSelf := GetCurrentProcessId;
    mEntry := Default(TProcessEntry32);
    mEntry.dwSize := SizeOf(mEntry);
    if Process32First(mSnapshot, mEntry) then
    begin
      repeat
        if (mEntry.th32ParentProcessID = mSelf) and SameText(mEntry.szExeFile, cIdeLspExe) then
        begin
          Result := Integer(mEntry.th32ProcessID);
          Break;
        end;
      until not Process32Next(mSnapshot, mEntry);
    end;
  finally
    CloseHandle(mSnapshot);
  end;
end;

/// <summary>Voller Pfad des geladenen Plugins (dieses Packages).</summary>
function PluginFile: string;
var
  mBuffer: array[0..MAX_PATH] of Char;
begin
  SetString(Result, mBuffer, GetModuleFileName(HInstance, mBuffer, Length(mBuffer)));
end;

/// <summary>Ist Windows 64 Bit (die IDE selbst ist 32 Bit)?</summary>
function Is64BitWindows: Boolean;
var
  mWow: BOOL;
begin
  {$IFDEF WIN64}
  Result := True;
  {$ELSE}
  mWow := False;
  Result := IsWow64Process(GetCurrentProcess, mWow) and mWow;
  {$ENDIF}
end;

{ TProcessStamp }

function TProcessStamp.Same(const AOther: TProcessStamp): Boolean;
begin
  Result := (ProcessPid = AOther.ProcessPid) and (ProcessRunning = AOther.ProcessRunning) and
    (LspPid = AOther.LspPid) and (LspRunning = AOther.LspRunning);
end;

{ TDpccOwnServer }

class function TDpccOwnServer.LocateExe: string;
begin
  Result := TDpccLspServerExe.Locate(PluginFile, Is64BitWindows,
    function(const AFileName: string; out ATime: TDateTime): Boolean
    begin
      Result := TDpccLspServerExe.FileTime(AFileName, ATime);
    end);
  ExeLock.Enter;
  try
    ExePath := Result;
  finally
    ExeLock.Leave;
  end;
  AtomicExchange(ExeFoundFlag, Ord(Result <> ''));
  AtomicExchange(ExeSearched, 1);
end;

class function TDpccOwnServer.ExeName: string;
begin
  if AtomicCmpExchange(ExeSearched, 0, 0) = 0 then
  begin
    Exit(LocateExe);
  end;
  ExeLock.Enter;
  try
    Result := ExePath;
  finally
    ExeLock.Leave;
  end;
end;

class function TDpccOwnServer.ExeFound: Boolean;
begin
  Result := AtomicCmpExchange(ExeFoundFlag, 0, 0) <> 0;
end;

class function TDpccOwnServer.CacheRoot: string;
begin
  Result := TDpccLspServerExe.CacheRoot(GetEnvironmentVariable(TDpccLspServerExe.cCacheRootVariable),
    GetEnvironmentVariable('LOCALAPPDATA'));
end;

class function TDpccOwnServer.Choice(AEffective: TDpccOperatingMode): TDpccLspServerChoice;
begin
  Result := TDpccLspServerChoice.ForMode(AEffective, ExeName);
end;

class procedure TDpccOwnServer.BeginStart(AEffective: TDpccOperatingMode);
begin
  AtomicExchange(WantedModeOrd, Ord(AEffective));
  // Bis der Start übernommen ist, beschreibt der Satz den Server, der gerade startet.
  AtomicExchange(StartedIsProcess, Ord(TDpccModeState.ProcessWanted(AEffective, ExeFound)));
end;

class function TDpccOwnServer.WantedMode: TDpccOperatingMode;
var
  mOrd: Integer;
begin
  mOrd := AtomicCmpExchange(WantedModeOrd, 0, 0);
  if (mOrd < Ord(Low(TDpccOperatingMode))) or (mOrd > Ord(High(TDpccOperatingMode))) then
  begin
    Exit(TDpccOperatingMode.Plugin);
  end;
  Result := TDpccOperatingMode(mOrd);
end;

class procedure TDpccOwnServer.NoteStarted(AProcess: Boolean; APid: Cardinal);
begin
  AtomicExchange(StartedIsProcess, Ord(AProcess));
  if AProcess then
  begin
    AtomicExchange(StartedPid, Integer(APid));
  end
  else
  begin
    AtomicExchange(StartedPid, 0);
  end;
end;

class procedure TDpccOwnServer.NoteStopped;
begin
  AtomicExchange(StartedPid, 0);
end;

class function TDpccOwnServer.StartedProcess: Boolean;
begin
  Result := AtomicCmpExchange(StartedIsProcess, 0, 0) <> 0;
end;

class function TDpccOwnServer.ProcessPid: Integer;
begin
  Result := AtomicCmpExchange(StartedPid, 0, 0);
end;

class function TDpccOwnServer.ProcessRunning: Boolean;
begin
  Result := PidRunning(ProcessPid);
end;

class function TDpccOwnServer.FirstTime(AWhat: Integer): Boolean;
begin
  Result := (AWhat >= Low(OnceFlags)) and (AWhat <= High(OnceFlags)) and
    (AtomicExchange(OnceFlags[AWhat], 1) = 0);
end;

/// <summary>Die eingereihte Prüfung: messen und ausgeben, was sich geändert hat (Hauptthread).</summary>
procedure Announce;
var
  mFacts: TDpccModeFacts;
  mResult: TDpccModeAnnouncement;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  mFacts := TDpccModeReport.Measure;
  mResult := Announcer.Update(mFacts);
  if (mResult.LogLine <> '') and TDpccFlow.Enabled then
  begin
    // Diagnoseprotokoll: jede Änderung der Angaben, auch die Übergänge.
    TDpccCodeInsightPaths.Append(mResult.LogLine);
  end;
  if mResult.Sentence <> '' then
  begin
    // dpcc.log nie übersetzt; der Reiter in der Sprache der Oberfläche.
    TDpccGuard.Log('Betriebsart: ' + TDpccModeState.Sentence(mFacts, TDpccLanguage.German));
    TDpccModeReport.ShowInTab(mResult.Sentence);
  end;
end;

{ TDpccModeReport }

class procedure TDpccModeReport.ShowInTab(const AText: string);
var
  mMessages: IOTAMessageServices;
  mGroup: IOTAMessageGroup;
begin
  if Supports(BorlandIDEServices, IOTAMessageServices, mMessages) then
  begin
    mGroup := mMessages.GetGroup(cMessageGroup);
    if mGroup = nil then
    begin
      mGroup := mMessages.AddMessageGroup(cMessageGroup);
    end;
    mMessages.AddTitleMessage('dpcc: ' + AText, mGroup);
  end;
end;

class function TDpccModeReport.TakeReading: TDpccModeReading;
var
  mProbe: TFunc<TDpccOwnServerReading>;
begin
  Result := Default(TDpccModeReading);
  Result.Chosen := TDpccIdeSettings.Current.Mode;
  Result.StartMode := TDpccIdeSettings.StartMode;
  Result.Version := TDpccIdeSettings.IdeVersion;
  Result.ServerExeFound := TDpccOwnServer.ExeFound;
  Result.StartedProcess := TDpccOwnServer.StartedProcess;
  Result.ProcessPid := TDpccOwnServer.ProcessPid;
  Result.ProcessRunning := (Result.ProcessPid <> 0) and PidRunning(Result.ProcessPid);
  Result.LspPid := AtomicCmpExchange(IdeLspPid, 0, 0);
  Result.LspRunning := (Result.LspPid <> 0) and PidRunning(Result.LspPid);
  mProbe := FOwnServerProbe;
  if Assigned(mProbe) then
  begin
    Result.Own := mProbe();
  end;
end;

class function TDpccModeReport.Measure: TDpccModeFacts;
begin
  Result := TakeReading.Facts;
end;

class function TDpccModeReport.Sentence: string;
begin
  try
    Result := TDpccModeState.Sentence(Measure);
  except
    on E: Exception do
    begin
      TDpccGuard.Log('Betriebsart: Satz nicht gemessen: ' + TDpccGuard.ErrorText(E));
      Result := '';
    end;
  end;
end;

class procedure TDpccModeReport.Start;
begin
  try
    // Einmal suchen, damit schon der erste Satz weiß, ob es dpcc.LspServer.exe gibt; jeder Start sucht neu.
    TDpccOwnServer.LocateExe;
  except
    on E: Exception do
      TDpccGuard.Log('Betriebsart: Suche nach dpcc.LspServer.exe: ' + TDpccGuard.ErrorText(E));
  end;
  Announcer.Reset;
  AtomicExchange(Pending, 0);
  AtomicExchange(Active, 1);
  Check;
end;

class procedure TDpccModeReport.Stop;
begin
  AtomicExchange(Active, 0);
  FOwnServerProbe := nil;
end;

class procedure TDpccModeReport.Check;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  // Schon eingereiht: Die wartende Prüfung misst ohnehin erst, wenn sie läuft.
  if AtomicExchange(Pending, 1) <> 0 then
  begin
    Exit;
  end;
  try
    TDpccMainThread.ForceQueue(TDpccFeature.Settings,
      procedure
      begin
        AtomicExchange(Pending, 0);
        TDpccGuard.Run(TDpccFeature.Settings,
          procedure
          begin
            Announce;
          end);
      end);
  except
    // Nicht eingereiht (Abbau): Der nächste Anstoß versucht es wieder.
    AtomicExchange(Pending, 0);
  end;
end;

class procedure TDpccModeReport.Poll;
var
  mStamp: TProcessStamp;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  mStamp.ProcessPid := TDpccOwnServer.ProcessPid;
  mStamp.ProcessRunning := PidRunning(mStamp.ProcessPid);
  mStamp.LspPid := AtomicCmpExchange(IdeLspPid, 0, 0);
  mStamp.LspRunning := PidRunning(mStamp.LspPid);
  if not mStamp.LspRunning then
  begin
    // Ein bekanntes DelphiLSP.exe ist beendet: gleich nach einem neuen sehen; sonst nur bei jedem dritten Vergleich.
    Dec(ScanCountdown);
    if (mStamp.LspPid <> 0) or (ScanCountdown <= 0) then
    begin
      ScanCountdown := cScanEveryPolls;
      mStamp.LspPid := FindIdeLsp;
      mStamp.LspRunning := mStamp.LspPid <> 0;
      AtomicExchange(IdeLspPid, mStamp.LspPid);
    end;
  end;
  if not mStamp.Same(LastStamp) then
  begin
    LastStamp := mStamp;
    Check;
  end;
end;

initialization
  ExeLock := TCriticalSection.Create;

finalization
  FreeAndNil(ExeLock);

end.
