unit dpcc.IDE.Foundation.LspRedirect;

// Betriebsart Server (Stufe 2 von dpcc.LspServer.exe): IAT-Hook auf kernel32!CreateProcessW im Modul IDELSP290.bpl
// (Delphi 12) bzw. IDELSP370.bpl (Delphi 13). Startet die IDE DelphiLSP.exe und gilt für diese Delphi-Version die
// Betriebsart Server, startet stattdessen dpcc.LspServer.exe. Klein und ohne VCL; nichts im Delphi-Programmordner,
// keine Administratorrechte.
//   - Einbau (Install) beim Anmelden des Plugins. IDELSP ist dann gemessen schon geladen; sonst holt ein kleiner
//     Hintergrund-Thread den Einbau nach (alle 500 ms, höchstens 5 Minuten, beim Abbau sofort beendet).
//   - Abbau (Uninstall) beim Abmelden und im finalization: die Einträge zurück, sofern sie noch auf den Hook zeigen,
//     dann höchstens cDrainMs warten, bis kein Aufruf mehr im Hook steckt. Danach ruft niemand mehr Code dieser BPL;
//     beim Entladen/Neuladen des Packages in der laufenden IDE startet danach wieder das Original.
//   - Bei jedem Aufruf die Betriebsart dieser Version frisch aus der Registry lesen (RegQueryValueEx, ohne
//     Hauptthread; unter Delphi 12 statt dessen die Betriebsart vom Start, siehe unten) und die reine Entscheidung
//     TDpccLspRedirect.Decide fragen. Fehlt die EXE oder schlägt ihr Start fehl: Originalaufruf, eine Zeile ins
//     dpcc-Protokoll. Alles in try/except; im Zweifel geht der Originalaufruf unverändert durch. Flags, Handles,
//     Umgebung, Arbeitsordner und StartupInfo bleiben, wie die IDE sie setzt.
//   - Gegenseitiger Ausschluss: Nach einer Umleitung in dieser Sitzung (Redirected) startet der eingebaute Server
//     nicht mehr, bis Delphi neu startet (dpcc.IDE.CodeInsight.Manager.Session.RequestStart). Im Plugin-Betrieb
//     leitet der Hook nie um (Betriebsart <> Server). Delphi 13 ruft DelphiLSP dann ohnehin nicht; unter Delphi 12
//     bleibt DelphiLSP dort der Code-Insight-Anbieter und läuft wie gewohnt (das Original geht unverändert durch).
//   - Solange der Optionsdialog mit der Seite „dpcc“ offen ist, gilt deren Betriebsart (SetPendingMode): Mit OK stellt
//     die IDE einen über den Abgleich gesetzten Anbieter sofort um und startet DelphiLSP schon, bevor die Seite
//     speichert (gemessen in Delphi 13 am 30.11.2026). Nach dem Speichern bzw. Abbrechen ClearPendingMode.
//   - Delphi 12 (Auftrag MS, Schritt 2, Entscheidung vom 03.12.2026): Ein Wechsel der Betriebsart gilt dort erst nach
//     dem Neustart. Der Hook entscheidet deshalb die ganze Sitzung nach der Betriebsart vom Start (Install, AStartMode)
//     und liest weder die Registry noch die Betriebsart der offenen Seite (Regel in TDpccModeState.RedirectMode).
//     Delphi 13 bleibt bei frisch gelesen bzw. offener Seite.
//   - Messgrößen für den Satz „wer antwortet“ (Schritt 3): RedirectCount, ServerPid, OriginalPid neben Redirected,
//     ServerRunning und OriginalRunning.

interface

uses
  dpcc.Core.Settings.OperatingMode;

type
  TDpccLspRedirectHook = class
  public const
    /// <summary>Beim Abbau höchstens so lange warten, bis kein Aufruf mehr im Hook steckt.</summary>
    cDrainMs = 5000;
  public
    /// <summary>Hook einbauen (Hauptthread, beim Anmelden). AVersion: Version der IDE ("23.0", "37.0"), mit eigenem
    /// Registry-Profil davor das Profil (TDpccIdeSettings.IdeScope), für den Registry-Namen der Betriebsart.
    /// AStartMode: Betriebsart, mit der die Sitzung begann (TDpccIdeSettings.StartMode); unter Delphi 12 entscheidet
    /// der Hook bis zum Neustart danach, unter Delphi 13 bleibt sie ohne Wirkung.</summary>
    class procedure Install(const AVersion: string; AStartMode: TDpccOperatingMode); static;
    /// <summary>Hook abbauen (Abmelden, finalization); mehrfach aufrufbar.</summary>
    class procedure Uninstall; static;
    /// <summary>Hat der Hook in dieser Sitzung schon einmal auf dpcc.LspServer.exe umgeleitet?</summary>
    class function Redirected: Boolean; static;
    /// <summary>Zahl der Umleitungen auf dpcc.LspServer.exe, seit der Hook eingebaut ist.</summary>
    class function RedirectCount: Integer; static;
    /// <summary>Prozessnummer des zuletzt umgeleitet gestarteten dpcc.LspServer.exe; 0 ohne.</summary>
    class function ServerPid: Integer; static;
    /// <summary>Prozessnummer des zuletzt nicht umgeleitet gestarteten DelphiLSP.exe; 0 ohne (dann wurde seit dem
    /// Einbau keins gestartet).</summary>
    class function OriginalPid: Integer; static;
    /// <summary>Betriebsart, nach der der Hook den nächsten Start von DelphiLSP entscheidet
    /// (TDpccModeState.RedirectMode).</summary>
    class function DecisionMode: TDpccOperatingMode; static;
    /// <summary>Läuft das zuletzt umgeleitet gestartete dpcc.LspServer.exe noch? (Gegenseitiger Ausschluss ohne
    /// Neustart: Stellt die IDE mit OK sofort auf dpcc um, beendet sie ihren Server; danach darf der eingebaute starten.)
    /// </summary>
    class function ServerRunning: Boolean; static;
    /// <summary>Läuft das zuletzt nicht umgeleitet gestartete DelphiLSP.exe noch? (Wechsel auf Server mit OK: Die IDE
    /// behält es bis zum nächsten Serverstart.)</summary>
    class function OriginalRunning: Boolean; static;
    /// <summary>Ist der Hook gerade eingebaut (mindestens ein Eintrag umgebogen)?</summary>
    class function Installed: Boolean; static;
    /// <summary>Ort von dpcc.LspServer.exe zum geladenen Plugin; '' ohne. Sucht bei jedem Aufruf neu (Dateizugriff).
    /// </summary>
    class function ServerExe: string; static;
    /// <summary>Wurde dpcc.LspServer.exe bei der letzten Suche gefunden? Der gemerkte Stand, ohne Dateizugriff (für
    /// die Messung „wer antwortet“); gesucht wird beim Einbau des Hooks, bei jedem Start von DelphiLSP in der
    /// Betriebsart Server und beim Öffnen der Seite „dpcc“ (ServerExe). Nur vor der ersten Suche sucht der Aufruf
    /// einmal selbst.</summary>
    class function ServerExeFound: Boolean; static;
    /// <summary>Name des Moduls, in dem der Hook sitzt (IDELSP290.bpl bzw. IDELSP370.bpl).</summary>
    class function TargetModule: string; static;
    /// <summary>Betriebsart der offenen Seite „dpcc“, solange der Optionsdialog offen ist: Mit OK stellt die IDE einen
    /// über den Abgleich gesetzten Anbieter sofort um und startet DelphiLSP, bevor die Seite ihre Betriebsart
    /// gespeichert hat; dann gilt diese statt der gespeicherten (dpcc.IDE.Settings.ProviderSync).</summary>
    class procedure SetPendingMode(AMode: TDpccOperatingMode); static;
    /// <summary>Nach dem Speichern bzw. Abbrechen: wieder die gespeicherte Betriebsart.</summary>
    class procedure ClearPendingMode; static;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.ImportPatch,
  dpcc.Core.Settings.ModeState,
  dpcc.Core.Lsp.ServerRedirect;

const
  cTargetFunction = 'CreateProcessW';
  cKernel32 = 'kernel32.dll';
  cSettingsKey = 'Software\dpcc\IdePlugin';
{$IF CompilerVersion >= 37.0}
  cTargetModule = 'IDELSP370.bpl';
{$ELSE}
  cTargetModule = 'IDELSP290.bpl';
{$IFEND}

type
  TCreateProcessW = function(lpApplicationName: PWideChar; lpCommandLine: PWideChar;
    lpProcessAttributes, lpThreadAttributes: PSecurityAttributes; bInheritHandles: BOOL;
    dwCreationFlags: DWORD; lpEnvironment: Pointer; lpCurrentDirectory: PWideChar;
    lpStartupInfo: PStartupInfoW; lpProcessInformation: PProcessInformation): BOOL; stdcall;

  /// <summary>Holt den Einbau nach, falls IDELSP beim Anmelden noch nicht geladen war.</summary>
  TInstallWaiter = class(TThread)
  protected
    procedure Execute; override;
  end;

var
  GLock: TRTLCriticalSection;
  GLockReady: Boolean;
  GVersion: string;
  GSlots: TArray<PPointer>;
  GOriginals: TArray<Pointer>;
  /// <summary>Weiterleitungsziel: der Wert des ersten umgebogenen Eintrags, sonst der Export von kernel32.</summary>
  GOriginal: TCreateProcessW;
  GWaiter: TInstallWaiter;
  GStop: THandle;
  /// <summary>Aufrufe, die gerade im Hook stecken (Abbau wartet darauf).</summary>
  GInFlight: Integer;
  GRedirects: Integer;
  GCalls: Integer;
  /// <summary>Betriebsart der offenen Seite dpcc (Ord + 1; 0 = keine, dann die gespeicherte). Ein Integer, damit der
  /// Hook sie ohne Sperre aus jedem Thread lesen kann.</summary>
  GPendingMode: Integer;
  /// <summary>Betriebsart, mit der die Sitzung begann (Ord, gesetzt von Install vor dem Einbau); unter Delphi 12 gilt
  /// sie für jede Entscheidung.</summary>
  GStartMode: Integer;
  /// <summary>PID des zuletzt umgeleitet gestarteten dpcc.LspServer.exe; 0 ohne.</summary>
  GServerPid: Integer;
  /// <summary>PID des zuletzt nicht umgeleitet gestarteten DelphiLSP.exe; 0 ohne.</summary>
  GOriginalPid: Integer;
  /// <summary>Ergebnis der letzten Suche nach dpcc.LspServer.exe (0 = noch nie gesucht, 1 = nicht gefunden,
  /// 2 = gefunden); ein Integer, damit die Messung es ohne Dateizugriff aus jedem Thread lesen kann.</summary>
  GServerExeFound: Integer;

procedure Log(const AText: string);
begin
  try
    TDpccGuard.Log('LSP-Umleitung: ' + AText);
  except
    // Das Protokoll darf den Start der IDE nie stören.
  end;
end;

function Is64BitWindows: Boolean;
{$IFDEF WIN64}
begin
  Result := True;
end;
{$ELSE}
var
  mWow: BOOL;
begin
  mWow := False;
  Result := IsWow64Process(GetCurrentProcess, mWow) and mWow;
end;
{$ENDIF}

function PluginFile: string;
var
  mBuffer: array[0..MAX_PATH] of Char;
  mLength: DWORD;
begin
  mLength := GetModuleFileName(HInstance, mBuffer, MAX_PATH);
  SetString(Result, mBuffer, mLength);
end;

function LocateServer: string;
begin
  Result := TDpccLspRedirect.Locate(PluginFile, Is64BitWindows,
    function(APath: string): Boolean
    begin
      Result := FileExists(APath);
    end);
  // Für die Messung „wer antwortet“ (ServerExeFound): Sie fragt den Stand, sucht aber nicht selbst.
  AtomicExchange(GServerExeFound, Ord(Result <> '') + 1);
end;

/// <summary>Betriebsart dieser Version frisch aus HKCU\Software\dpcc\IdePlugin; ohne eigenen Wert wie
/// TDpccPluginSettings: früheres Enabled (0 → Aus, sonst Plugin). Nur Server führt zur Umleitung.</summary>
function ReadMode: TDpccOperatingMode;
var
  mKey: HKEY;
  mType, mSize: DWORD;
  mBuffer: array[0..63] of Char;
  mDword: DWORD;
  mStored, mLegacyExists, mFromLegacy: Boolean;
  mText: string;
begin
  Result := TDpccOperatingModes.cDefault;
  if RegOpenKeyEx(HKEY_CURRENT_USER, cSettingsKey, 0, KEY_READ, mKey) <> ERROR_SUCCESS then
  begin
    Exit;
  end;
  try
    mStored := False;
    mText := '';
    mSize := SizeOf(mBuffer) - SizeOf(Char);
    FillChar(mBuffer, SizeOf(mBuffer), 0);
    if (RegQueryValueEx(mKey, PChar(TDpccOperatingModes.ValueName(GVersion)), nil, @mType, @mBuffer[0],
      @mSize) = ERROR_SUCCESS) and ((mType = REG_SZ) or (mType = REG_EXPAND_SZ)) then
    begin
      mStored := True;
      mText := PChar(@mBuffer[0]);
    end;
    mDword := 0;
    mSize := SizeOf(mDword);
    mLegacyExists := (RegQueryValueEx(mKey, TDpccOperatingModes.cLegacyName, nil, @mType, @mDword,
      @mSize) = ERROR_SUCCESS) and (mType = REG_DWORD);
    Result := TDpccOperatingModes.Resolve(mStored, mText, mLegacyExists, Integer(mDword), mFromLegacy);
  finally
    RegCloseKey(mKey);
  end;
end;

/// <summary>Betriebsart für die nächste Entscheidung (aus jedem Thread): unter Delphi 12 die vom Start der Sitzung,
/// ohne die Registry zu lesen; sonst die der offenen Seite „dpcc“, ohne sie die frisch gelesene.</summary>
function DecideMode: TDpccOperatingMode;
var
  mPending: Integer;
  mStart, mStored, mPage: TDpccOperatingMode;
begin
  mStart := TDpccOperatingMode(GStartMode);
  mPending := GPendingMode;
  mPage := mStart;
  if mPending > 0 then
  begin
    mPage := TDpccOperatingMode(mPending - 1);
  end;
  mStored := mStart;
  if not TDpccModeState.SwitchNeedsRestart(GVersion) and (mPending <= 0) then
  begin
    mStored := ReadMode;
  end;
  Result := TDpccModeState.RedirectMode(mStored, mStart, mPending > 0, mPage, GVersion);
end;

function HookedCreateProcessW(lpApplicationName: PWideChar; lpCommandLine: PWideChar;
  lpProcessAttributes, lpThreadAttributes: PSecurityAttributes; bInheritHandles: BOOL;
  dwCreationFlags: DWORD; lpEnvironment: Pointer; lpCurrentDirectory: PWideChar;
  lpStartupInfo: PStartupInfoW; lpProcessInformation: PProcessInformation): BOOL; stdcall;
var
  mInput: TDpccLspRedirectInput;
  mDecision: TDpccLspRedirectDecision;
  mApp, mCmd: string;
  mAppPtr: PWideChar;
  mError: DWORD;
  mCall: Integer;
begin
  InterlockedIncrement(GInFlight);
  try
    mDecision := Default(TDpccLspRedirectDecision);
    mCall := 0;
    try
      mCall := InterlockedIncrement(GCalls);
      mInput := Default(TDpccLspRedirectInput);
      if lpApplicationName <> nil then
      begin
        mInput.ApplicationName := lpApplicationName;
      end;
      if lpCommandLine <> nil then
      begin
        mInput.CommandLine := lpCommandLine;
      end;
      // Nur für DelphiLSP Registry und Dateien fragen; jeder andere Start der IDE geht ohne Umweg durch.
      if TDpccLspRedirect.IsDelphiLsp(mInput.ApplicationName) or
        (Pos(LowerCase(TDpccLspRedirect.cDelphiLspExe), LowerCase(mInput.CommandLine)) > 0) then
      begin
        // Delphi 12: die Betriebsart vom Start der Sitzung; Delphi 13: offene Seite, sonst frisch gelesen.
        mInput.Mode := DecideMode;
        if mInput.Mode = TDpccOperatingMode.Server then
        begin
          mInput.ServerExe := LocateServer;
        end;
        mDecision := TDpccLspRedirect.Decide(mInput,
          function(APath: string): Boolean
          begin
            Result := FileExists(APath);
          end);
        if mDecision.IsDelphiLsp and not mDecision.Redirect then
        begin
          Log(Format('#%d Start von DelphiLSP nicht umgeleitet (%s)', [mCall, mDecision.Reason]));
        end;
      end;
    except
      on E: Exception do
      begin
        mDecision.Redirect := False;
        Log(Format('#%d Ausnahme in der Entscheidung, Originalaufruf: %s', [mCall, E.ClassName]));
      end;
    end;

    if mDecision.Redirect then
    begin
      mApp := mDecision.ApplicationName;
      mCmd := mDecision.CommandLine;
      // CreateProcessW darf die Kommandozeile verändern: eigener, beschreibbarer Puffer.
      UniqueString(mCmd);
      mAppPtr := nil;
      if mApp <> '' then
      begin
        mAppPtr := PWideChar(mApp);
      end;
      Result := GOriginal(mAppPtr, PWideChar(mCmd), lpProcessAttributes, lpThreadAttributes, bInheritHandles,
        dwCreationFlags, lpEnvironment, lpCurrentDirectory, lpStartupInfo, lpProcessInformation);
      mError := GetLastError;
      if Result then
      begin
        InterlockedIncrement(GRedirects);
        try
          if lpProcessInformation <> nil then
          begin
            AtomicExchange(GServerPid, Integer(lpProcessInformation.dwProcessId));
            Log(Format('#%d DelphiLSP umgeleitet auf %s (PID %d)', [mCall, mApp,
              lpProcessInformation.dwProcessId]));
          end;
        except
          on Exception do
            ;
        end;
      end
      else
      begin
        Log(Format('#%d Start von %s fehlgeschlagen (Fehler %d), Originalaufruf', [mCall,
          TDpccLspRedirect.cServerExe, mError]));
        Result := GOriginal(lpApplicationName, lpCommandLine, lpProcessAttributes, lpThreadAttributes,
          bInheritHandles, dwCreationFlags, lpEnvironment, lpCurrentDirectory, lpStartupInfo, lpProcessInformation);
        mError := GetLastError;
      end;
      SetLastError(mError);
    end
    else
    begin
      Result := GOriginal(lpApplicationName, lpCommandLine, lpProcessAttributes, lpThreadAttributes,
        bInheritHandles, dwCreationFlags, lpEnvironment, lpCurrentDirectory, lpStartupInfo, lpProcessInformation);
      if Result and mDecision.IsDelphiLsp and (lpProcessInformation <> nil) then
      begin
        // Das originale DelphiLSP: Wechselt die IDE mit OK sofort auf Server, läuft es bis zum nächsten Serverstart.
        AtomicExchange(GOriginalPid, Integer(lpProcessInformation.dwProcessId));
      end;
    end;
  finally
    InterlockedDecrement(GInFlight);
  end;
end;

/// <summary>Einträge im geladenen IDELSP umbiegen; False, solange das Modul nicht geladen ist.</summary>
function TryInstall(const AWhen: string): Boolean;
var
  mModule: HMODULE;
  mSlot: PPointer;
  mOld: Pointer;
  mCount: Integer;
begin
  Result := False;
  try
    mModule := GetModuleHandle(cTargetModule);
    if mModule = 0 then
    begin
      Exit;
    end;
    Result := True;
    mCount := 0;
    EnterCriticalSection(GLock);
    try
      if not Assigned(GOriginal) then
      begin
        @GOriginal := GetProcAddress(GetModuleHandle(cKernel32), cTargetFunction);
      end;
      if not Assigned(GOriginal) then
      begin
        Log('CreateProcessW nicht gefunden, kein Hook');
        Exit;
      end;
      for mSlot in TDpccImportPatch.FindSlots(mModule, cKernel32, cTargetFunction) do
      begin
        if mSlot^ = @HookedCreateProcessW then
        begin
          Continue;
        end;
        // Ziel ist immer der Wert im Eintrag (falls schon jemand davor hängt, bleibt er in der Kette).
        if TDpccImportPatch.Patch(mSlot, @HookedCreateProcessW, mOld) then
        begin
          if mCount = 0 then
          begin
            @GOriginal := mOld;
          end;
          GSlots := GSlots + [mSlot];
          GOriginals := GOriginals + [mOld];
          Inc(mCount);
        end;
      end;
    finally
      LeaveCriticalSection(GLock);
    end;
    Log(Format('Hook %s (%s): %d Eintrag/Einträge in %s umgebogen; Betriebsart jetzt %s; EXE: %s', [AWhen,
      GVersion, mCount, cTargetModule, TDpccOperatingModes.LogName(DecideMode), LocateServer]));
  except
    on E: Exception do
    begin
      Log('Einbau fehlgeschlagen: ' + TDpccGuard.ErrorText(E));
      Result := True;
    end;
  end;
end;

{ TInstallWaiter }

procedure TInstallWaiter.Execute;
var
  mIndex: Integer;
begin
  try
    for mIndex := 1 to 600 do
    begin
      if WaitForSingleObject(GStop, 500) = WAIT_OBJECT_0 then
      begin
        Exit;
      end;
      if TryInstall(Format('nachgeholt nach %d ms', [mIndex * 500])) then
      begin
        Exit;
      end;
    end;
    Log(cTargetModule + ' nach 5 Minuten nicht geladen; keine Umleitung');
  except
    // Nie in die IDE durchschlagen.
    on Exception do
      ;
  end;
end;

{ TDpccLspRedirectHook }

class procedure TDpccLspRedirectHook.Install(const AVersion: string; AStartMode: TDpccOperatingMode);
begin
  try
    if not GLockReady then
    begin
      InitializeCriticalSection(GLock);
      GLockReady := True;
    end;
    GVersion := AVersion;
    AtomicExchange(GStartMode, Ord(AStartMode));
    if Installed or (GWaiter <> nil) then
    begin
      Exit;
    end;
    if not TryInstall('beim Anmelden') then
    begin
      Log(cTargetModule + ' noch nicht geladen; Einbau wird nachgeholt');
      if GStop = 0 then
      begin
        GStop := CreateEvent(nil, True, False, nil);
      end;
      ResetEvent(GStop);
      GWaiter := TInstallWaiter.Create(False);
    end;
  except
    on E: Exception do
      Log('Einbau fehlgeschlagen: ' + TDpccGuard.ErrorText(E));
  end;
end;

class procedure TDpccLspRedirectHook.Uninstall;
var
  mIndex, mRestored: Integer;
  mStart: UInt64;
begin
  try
    if GWaiter <> nil then
    begin
      SetEvent(GStop);
      GWaiter.WaitFor;
      FreeAndNil(GWaiter);
    end;
    if not GLockReady then
    begin
      Exit;
    end;
    mRestored := 0;
    EnterCriticalSection(GLock);
    try
      for mIndex := 0 to High(GSlots) do
      begin
        if TDpccImportPatch.Restore(GSlots[mIndex], @HookedCreateProcessW, GOriginals[mIndex]) then
        begin
          Inc(mRestored);
        end;
      end;
      if Length(GSlots) > 0 then
      begin
        Log(Format('Hook abgebaut: %d von %d Einträgen zurückgesetzt; Umleitungen in dieser Sitzung: %d',
          [mRestored, Length(GSlots), GRedirects]));
      end;
      GSlots := nil;
      GOriginals := nil;
    finally
      LeaveCriticalSection(GLock);
    end;
    // Wer schon im Hook ist, läuft noch in dieser BPL: begrenzt warten.
    mStart := GetTickCount64;
    while (GInFlight > 0) and (GetTickCount64 - mStart < cDrainMs) do
    begin
      Sleep(10);
    end;
  except
    on Exception do
      ;
  end;
end;

class function TDpccLspRedirectHook.Redirected: Boolean;
begin
  Result := GRedirects > 0;
end;

class function TDpccLspRedirectHook.RedirectCount: Integer;
begin
  Result := GRedirects;
end;

class function TDpccLspRedirectHook.ServerPid: Integer;
begin
  Result := GServerPid;
end;

class function TDpccLspRedirectHook.OriginalPid: Integer;
begin
  Result := GOriginalPid;
end;

class function TDpccLspRedirectHook.DecisionMode: TDpccOperatingMode;
begin
  try
    Result := DecideMode;
  except
    on Exception do
      Result := TDpccOperatingMode(GStartMode);
  end;
end;

function PidRunning(APid: Integer): Boolean;
var
  mPid: DWORD;
  mProcess: THandle;
begin
  Result := False;
  mPid := DWORD(APid);
  if mPid = 0 then
  begin
    Exit;
  end;
  mProcess := OpenProcess(SYNCHRONIZE, False, mPid);
  if mProcess = 0 then
  begin
    Exit;
  end;
  try
    Result := WaitForSingleObject(mProcess, 0) = WAIT_TIMEOUT;
  finally
    CloseHandle(mProcess);
  end;
end;

class function TDpccLspRedirectHook.ServerRunning: Boolean;
begin
  Result := PidRunning(GServerPid);
end;

class function TDpccLspRedirectHook.OriginalRunning: Boolean;
begin
  Result := PidRunning(GOriginalPid);
end;

class function TDpccLspRedirectHook.Installed: Boolean;
begin
  Result := Length(GSlots) > 0;
end;

class procedure TDpccLspRedirectHook.SetPendingMode(AMode: TDpccOperatingMode);
begin
  AtomicExchange(GPendingMode, Ord(AMode) + 1);
end;

class procedure TDpccLspRedirectHook.ClearPendingMode;
begin
  AtomicExchange(GPendingMode, 0);
end;

class function TDpccLspRedirectHook.ServerExe: string;
begin
  try
    Result := LocateServer;
  except
    on Exception do
      Result := '';
  end;
end;

class function TDpccLspRedirectHook.ServerExeFound: Boolean;
begin
  // Noch nie gesucht (Hook nicht eingebaut, Seite nie offen): einmal suchen, danach nur noch der gemerkte Stand.
  if AtomicCmpExchange(GServerExeFound, 0, 0) = 0 then
  begin
    ServerExe;
  end;
  Result := AtomicCmpExchange(GServerExeFound, 0, 0) = 2;
end;

class function TDpccLspRedirectHook.TargetModule: string;
begin
  Result := cTargetModule;
end;

initialization

finalization
  // Sicherheitsnetz, falls das Abmelden nicht lief: Kein Eintrag zeigt nach dem Entladen in diese BPL.
  TDpccLspRedirectHook.Uninstall;
  if GStop <> 0 then
  begin
    CloseHandle(GStop);
    GStop := 0;
  end;
  if GLockReady then
  begin
    DeleteCriticalSection(GLock);
    GLockReady := False;
  end;

end.
