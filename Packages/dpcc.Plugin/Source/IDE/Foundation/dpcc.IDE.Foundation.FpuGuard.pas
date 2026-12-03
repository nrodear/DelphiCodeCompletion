unit dpcc.IDE.Foundation.FpuGuard;

// Gleitkomma-Schutz (FPU2), Windows-Anbindung: ein Vectored Exception Handler, der in Delphi 12 den Stapelüberlauf
// der IDE in clr.dll verhindert (Hintergrund und reine Entscheidung in dpcc.Core.Diagnostics.FpuGuard). Kein VCL, keine
// Open Tools API; nichts im Delphi-Programmordner, keine Administratorrechte. Aufgebaut wie die LSP-Umleitung
// (dpcc.IDE.Foundation.LspRedirect): Install beim Anmelden, Uninstall beim Abmelden und im finalization.
// - Einbau (Install) beim Anmelden, im Hauptthread, gleich nach dem Aufbau der Grundlagen (Schreib-Thread des
//   Protokolls, dpcc.IDE.Completion.Register): In Delphi 13 und unter Win64 nur eine Zeile „nicht aktiv“, kein
//   Handler. In Delphi 12 den Schalter lesen (TDpccFpuGuard.ResolveSwitch: Umgebungsvariable DPCC_FPUGUARD vor dem
//   DWORD FpuGuard unter HKCU\Software\dpcc\IdePlugin vor der Vorgabe TDpccFpuGuard.cEnabledByDefault, also
//   an). Ist er aus: eine Zeile mit dem Grund, kein Handler. Sonst Adressbereiche von clr.dll und clrjit.dll
//   merken (GetModuleHandle, SizeOfImage), dann AddVectoredExceptionHandler(1, …), also vor allen bis dahin
//   eingebauten Handlern, und eine Zeile mit Grund, Bereichen und Obergrenze.
// - Handler (jeder Thread, jederzeit): Alle Ausnahmen außer den x87-Codes C000008D…C0000093 verlassen ihn nach einem
//   Vergleich. Sonst: Fehlerbild aus EXCEPTION_RECORD und CONTEXT lesen (FloatSave, ExtendedRegisters), die beiden
//   Adressen einordnen (gemerkte Bereiche; fehlt ein Modul noch, VirtualQuery und der Exportname im geladenen
//   Abbild, jeder Lesezugriff vorher mit VirtualQuery auf Lesbarkeit geprüft – kein Ladesperren-Aufruf, kein
//   GetModuleHandleEx), TDpccFpuGuard.Decide fragen. Bei Repair beide Abbilder ändern und
//   EXCEPTION_CONTINUE_EXECUTION; sonst EXCEPTION_CONTINUE_SEARCH, also alles wie ohne dpcc.
//   Unter WOW64 (32-Bit-IDE auf 64-Bit-Windows) gilt beim Fortsetzen nur ExtendedRegisters (FXSAVE-Form): gemessen
//   mit einem 32-Bit-Prüfprogramm, in dem eine Änderung nur an FloatSave dieselbe Ausnahme sofort wieder auslöste.
//   Geändert werden trotzdem beide, damit das Ergebnis nicht davon abhängt, welches Abbild Windows nimmt.
// - Im Handler: keine Zeichenketten, kein Heap, keine Sperre, keine Delphi-Ausnahme, kein x87-Befehl (die Ausnahme
//   steht im Handler noch an), {$R-}{$Q-}. Zähler mit Atomic…; Einzelheiten jedes Eingriffs (höchstens
//   TDpccFpuGuard.cMaxRepairs) in festen Plätzen (GSlots), fertig markiert mit Ready als letztem Schreibzugriff.
// - Protokoll (Poll, im Hauptthread aus TDpccIdeFpuWatch.Check, also etwa alle 50 ms): je neuem Platz eine Zeile ins
//   dpcc.log, einmal der Hinweis bei erreichter Obergrenze. Fehlt clrjit.dll noch im Bereich, holt Poll das nach. Der
//   Handler selbst schreibt nie ins Protokoll.
// - Abbau (Uninstall) beim Abmelden (letzter Schritt vor dem Ende des Schreib-Threads) und im finalization: Schalter
//   aus, RemoveVectoredExceptionHandler, dann begrenzt warten, bis kein Aufruf mehr im Handler steckt (GInFlight,
//   höchstens cDrainMs), und eine kurze Nachfrist für einen Aufruf, der zwischen Eintritt und Zählen stand; zuletzt
//   die restlichen Zeilen und die Abschlusszeile mit den Zählern. Danach ruft Windows keinen Code dieser BPL mehr.
// - Mehrfach geladen (zweite dpcc-BPL im selben Prozess): jede hat ihren Handler; der zuerst gerufene greift ein, die
//   Ausnahme ist danach behoben, der zweite sieht sie nicht. Neu geladen in derselben Sitzung: Uninstall hat den
//   alten Handler entfernt, Install baut neu ein.
// - Hängt ein Debugger am Prozess, bekommt er die Ausnahme zuerst (erste Chance); gibt er sie weiter, läuft der
//   Handler wie sonst.

{$RANGECHECKS OFF}
{$OVERFLOWCHECKS OFF}

interface

type
  TDpccIdeFpuGuard = class
  public const
    /// <summary>Beim Abbau höchstens so lange warten, bis kein Aufruf mehr im Handler steckt.</summary>
    cDrainMs = 1000;
    /// <summary>Nachfrist nach dem Entfernen für einen Aufruf vor dem ersten Zählen.</summary>
    cGraceMs = 20;
  public
    /// <summary>Beim Anmelden, im Hauptthread: Handler einbauen (nur Delphi 12, 32 Bit, Schalter an); immer eine
    /// Zeile ins dpcc.log.</summary>
    class procedure Install; static;
    /// <summary>Im Hauptthread, regelmäßig: neue Eingriffe ins Protokoll; Bereich von clrjit.dll nachtragen.</summary>
    class procedure Poll; static;
    /// <summary>Beim Abmelden und im finalization: Handler entfernen, Abschlusszeile; mehrfach aufrufbar.</summary>
    class procedure Uninstall; static;
    /// <summary>Ist der Handler eingebaut?</summary>
    class function Installed: Boolean; static;
    /// <summary>Eingriffe in dieser Sitzung.</summary>
    class function Repairs: Integer; static;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.FpuGuard;

const
{$IF CompilerVersion >= 37.0}
  cIdeVersion = '37.0';
{$ELSE}
  cIdeVersion = '23.0';
{$IFEND}

procedure Log(const AText: string);
begin
  try
    TDpccGuard.Log(AText);
  except
    // Das Protokoll darf weder Anmelden noch Abbau stören.
  end;
end;

{$IF Defined(CPUX86) and Defined(MSWINDOWS)}

const
  cContextFloatingPoint = $00010008;
  cContextExtendedRegisters = $00010020;
  cContinueExecution = -1;
  cContinueSearch = 0;
  /// <summary>Lesbare Seitenschutzarten: READONLY, READWRITE, WRITECOPY und die EXECUTE_-Formen davon.</summary>
  cReadableProtect = $EE;
  /// <summary>Exportname im Abbild (gleich dem Dateinamen; geprüft an clr.dll 4.8.9345.0).</summary>
  cClrName: array[0..6] of AnsiChar = 'clr.dll';
  cJitName: array[0..9] of AnsiChar = 'clrjit.dll';

type
  TGuardPointers = record
    ExceptionRecord: PExceptionRecord;
    ContextRecord: PContext;
  end;
  PGuardPointers = ^TGuardPointers;

  /// <summary>Ein Eingriff für das Protokoll; geschrieben im Handler, gelesen in Poll, wenn Ready = 1.</summary>
  TRepairSlot = record
    Ready: Integer;
    Fault: TDpccFpuFault;
    ExceptionOffset: Cardinal;
    ErrorOffset: Cardinal;
    NewControlWord: Word;
    NewStatusWord: Word;
    Popped: Boolean;
    ThreadId: Cardinal;
  end;

  /// <summary>MEMORY_BASIC_INFORMATION (32 Bit), eigene Fassung: Der Feldname für Type heißt in Winapi.Windows je
  /// nach Version anders.</summary>
  TRegionInfo = record
    BaseAddress: Pointer;
    AllocationBase: Pointer;
    AllocationProtect: DWORD;
    RegionSize: NativeUInt;
    State: DWORD;
    Protect: DWORD;
    RegionType: DWORD;
  end;

// Eigene Namen: Winapi.Windows deklariert die beiden VEH-Funktionen in Delphi 12 nicht.
function VehAdd(AFirst: ULONG; AHandler: Pointer): Pointer; stdcall;
  external kernel32 name 'AddVectoredExceptionHandler';
function VehRemove(AHandle: Pointer): ULONG; stdcall;
  external kernel32 name 'RemoveVectoredExceptionHandler';
function QueryRegion(AAddress: Pointer; var AInfo: TRegionInfo; ALength: NativeUInt): NativeUInt; stdcall;
  external kernel32 name 'VirtualQuery';

var
  GHandle: Pointer;
  GEnabled: Integer;
  GInFlight: Integer;
  // Bereiche [Base, Limit); Limit wird vor Base geschrieben (ausgerichtete 32-Bit-Zugriffe sind atomar).
  GClrBase, GClrLimit, GJitBase, GJitLimit: NativeUInt;
  GRepairs, GForeign, GNested, GMismatch, GLimit: Integer;
  GSlots: array[1..TDpccFpuGuard.cMaxRepairs] of TRepairSlot;
  // Nur im Hauptthread.
  GReported: Integer;
  GLimitReported: Boolean;

{ Im Handler: nur Ganzzahlbefehle }

/// <summary>[AAddress, AAddress + ALength) liegt in einem festgelegten, lesbaren Bereich (VirtualQuery: ein
/// Systemaufruf ohne Sperre und ohne Speicheranforderung).</summary>
function Readable(AAddress, ALength: NativeUInt): Boolean;
var
  mInfo: TRegionInfo;
begin
  Result := False;
  if (AAddress = 0) or (QueryRegion(Pointer(AAddress), mInfo, SizeOf(mInfo)) = 0) then
  begin
    Exit;
  end;
  if (mInfo.State <> MEM_COMMIT) or ((mInfo.Protect and cReadableProtect) = 0) or
    ((mInfo.Protect and (PAGE_GUARD or PAGE_NOACCESS)) <> 0) then
  begin
    Exit;
  end;
  Result := AAddress + ALength <= NativeUInt(mInfo.BaseAddress) + mInfo.RegionSize;
end;

/// <summary>Gleicher ASCII-Name ohne Beachtung der Großschreibung; AText endet mit #0.</summary>
function SameAsciiName(AText: PAnsiChar; const AName: array of AnsiChar): Boolean;
var
  mIndex: Integer;
  mChar, mWanted: Byte;
begin
  Result := False;
  for mIndex := 0 to High(AName) do
  begin
    mChar := Byte(AText[mIndex]);
    mWanted := Byte(AName[mIndex]);
    if (mChar >= Ord('A')) and (mChar <= Ord('Z')) then
    begin
      Inc(mChar, 32);
    end;
    if mChar <> mWanted then
    begin
      Exit;
    end;
  end;
  Result := AText[Length(AName)] = #0;
end;

/// <summary>Größe des Abbilds bei ABase, wenn es ein PE-Abbild ist und sein Exportname AName lautet; sonst 0. Liest
/// nur Kopf und Exportverzeichnis eines geladenen Abbilds, jeden Teil erst nach Readable.</summary>
function ImageSizeIfNamed(ABase: NativeUInt; const AName: array of AnsiChar): NativeUInt;
var
  mDos: PImageDosHeader;
  mNt: PImageNtHeaders;
  mSize, mExport, mNameRva: Cardinal;
begin
  Result := 0;
  if not Readable(ABase, SizeOf(TImageDosHeader)) then
  begin
    Exit;
  end;
  mDos := PImageDosHeader(ABase);
  if (mDos.e_magic <> IMAGE_DOS_SIGNATURE) or (mDos._lfanew <= 0) or (mDos._lfanew > $1000) then
  begin
    Exit;
  end;
  if not Readable(ABase + NativeUInt(mDos._lfanew), SizeOf(TImageNtHeaders)) then
  begin
    Exit;
  end;
  mNt := PImageNtHeaders(ABase + NativeUInt(mDos._lfanew));
  if mNt.Signature <> IMAGE_NT_SIGNATURE then
  begin
    Exit;
  end;
  mSize := mNt.OptionalHeader.SizeOfImage;
  mExport := mNt.OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_EXPORT].VirtualAddress;
  if (mExport = 0) or (mExport + 16 > mSize) or not Readable(ABase + mExport, 16) then
  begin
    Exit;
  end;
  // IMAGE_EXPORT_DIRECTORY.Name an Versatz 12.
  mNameRva := PCardinal(ABase + mExport + 12)^;
  if (mNameRva = 0) or (mNameRva + Cardinal(Length(AName)) + 1 > mSize) or
    not Readable(ABase + mNameRva, NativeUInt(Length(AName)) + 1) then
  begin
    Exit;
  end;
  if SameAsciiName(PAnsiChar(ABase + mNameRva), AName) then
  begin
    Result := mSize;
  end;
end;

/// <summary>Ort einer Adresse, die in keinem gemerkten Bereich liegt: VirtualQuery, bei einem Abbild dessen
/// Exportname; einen Treffer merken.</summary>
function LateSite(AAddress: NativeUInt): TDpccFpuSite;
var
  mInfo: TRegionInfo;
  mBase, mSize: NativeUInt;
begin
  Result := TDpccFpuSite.Other;
  if QueryRegion(Pointer(AAddress), mInfo, SizeOf(mInfo)) = 0 then
  begin
    Exit;
  end;
  if (mInfo.State <> MEM_COMMIT) or (mInfo.RegionType <> MEM_IMAGE) or (mInfo.AllocationBase = nil) then
  begin
    Exit;
  end;
  mBase := NativeUInt(mInfo.AllocationBase);
  if GJitBase = 0 then
  begin
    mSize := ImageSizeIfNamed(mBase, cJitName);
    if mSize <> 0 then
    begin
      GJitLimit := mBase + mSize;
      GJitBase := mBase;
      Exit(TDpccFpuSite.ClrJit);
    end;
  end;
  if GClrBase = 0 then
  begin
    mSize := ImageSizeIfNamed(mBase, cClrName);
    if mSize <> 0 then
    begin
      GClrLimit := mBase + mSize;
      GClrBase := mBase;
      Exit(TDpccFpuSite.ClrRuntime);
    end;
  end;
end;

function SiteOf(AAddress: NativeUInt): TDpccFpuSite;
begin
  if (GClrBase <> 0) and (AAddress >= GClrBase) and (AAddress < GClrLimit) then
  begin
    Exit(TDpccFpuSite.ClrRuntime);
  end;
  if (GJitBase <> 0) and (AAddress >= GJitBase) and (AAddress < GJitLimit) then
  begin
    Exit(TDpccFpuSite.ClrJit);
  end;
  if (GClrBase <> 0) and (GJitBase <> 0) then
  begin
    // Beide bekannt: alles andere ist fremd (der häufige Fall, ohne Systemaufruf).
    Exit(TDpccFpuSite.Other);
  end;
  Result := LateSite(AAddress);
end;

function OffsetIn(ASite: TDpccFpuSite; AAddress: NativeUInt): Cardinal;
begin
  case ASite of
    TDpccFpuSite.ClrRuntime:
      Result := Cardinal(AAddress - GClrBase);
    TDpccFpuSite.ClrJit:
      Result := Cardinal(AAddress - GJitBase);
  else
    Result := Cardinal(AAddress);
  end;
end;

/// <summary>Der eigentliche Handler ohne Zählen des Eintritts.</summary>
function Guard(AInfo: PGuardPointers): Integer;
var
  mRecord: PExceptionRecord;
  mContext: PContext;
  mFlags: DWORD;
  mHasFn, mHasFx, mPopped: Boolean;
  mFn: PDpccFnsaveImage;
  mFx: PDpccFxsaveImage;
  mFault: TDpccFpuFault;
  mDecision: TDpccFpuDecision;
  mErrorAddress: NativeUInt;
  mNumber: Integer;
begin
  Result := cContinueSearch;
  mRecord := AInfo.ExceptionRecord;
  mContext := AInfo.ContextRecord;
  if mContext = nil then
  begin
    Exit;
  end;
  mFlags := mContext.ContextFlags;
  mHasFn := (mFlags and cContextFloatingPoint) = cContextFloatingPoint;
  mHasFx := (mFlags and cContextExtendedRegisters) = cContextExtendedRegisters;
  if not (mHasFn or mHasFx) then
  begin
    Exit;
  end;
  mFn := PDpccFnsaveImage(@mContext.FloatSave);
  mFx := PDpccFxsaveImage(@mContext.ExtendedRegisters[0]);
  mFault.Code := mRecord.ExceptionCode;
  mFault.Flags := mRecord.ExceptionFlags;
  if mHasFx then
  begin
    mFault.ControlWord := mFx.ControlWord;
    mFault.StatusWord := mFx.StatusWord;
    mFault.Opcode := mFx.Opcode and $07FF;
    mErrorAddress := mFx.ErrorOffset;
  end
  else
  begin
    mFault.ControlWord := Word(mFn.ControlWord);
    mFault.StatusWord := Word(mFn.StatusWord);
    mFault.Opcode := Word(mFn.ErrorSelector shr 16) and $07FF;
    mErrorAddress := mFn.ErrorOffset;
  end;
  mFault.ExceptionSite := SiteOf(NativeUInt(mRecord.ExceptionAddress));
  mFault.ErrorSite := SiteOf(mErrorAddress);
  mFault.Enabled := GEnabled <> 0;
  mFault.Repairs := GRepairs;
  mFault.MaxRepairs := TDpccFpuGuard.cMaxRepairs;
  mDecision := TDpccFpuGuard.Decide(mFault);
  case mDecision.Verdict of
    TDpccFpuVerdict.Repair:
      ;
    TDpccFpuVerdict.ForeignSite:
      begin
        AtomicIncrement(GForeign);
        Exit;
      end;
    TDpccFpuVerdict.Nested:
      begin
        AtomicIncrement(GNested);
        Exit;
      end;
    TDpccFpuVerdict.Mismatch:
      begin
        AtomicIncrement(GMismatch);
        Exit;
      end;
    TDpccFpuVerdict.LimitReached:
      begin
        AtomicIncrement(GLimit);
        Exit;
      end;
  else
    Exit;
  end;
  // Platz reservieren; zwei Threads zugleich können die Grenze nicht gemeinsam überschreiten.
  mNumber := AtomicIncrement(GRepairs);
  if mNumber > TDpccFpuGuard.cMaxRepairs then
  begin
    AtomicDecrement(GRepairs);
    AtomicIncrement(GLimit);
    Exit;
  end;
  mPopped := False;
  if mHasFn then
  begin
    mPopped := TDpccFpuGuard.ApplyFnsave(mFn^, mDecision);
  end;
  if mHasFx then
  begin
    // Unter WOW64 das maßgebliche Abbild.
    mPopped := TDpccFpuGuard.ApplyFxsave(mFx^, mDecision);
  end;
  // Feld für Feld statt Satzzuweisung: kein verdeckter Kopieraufruf im Handler.
  GSlots[mNumber].Fault.Code := mFault.Code;
  GSlots[mNumber].Fault.Flags := mFault.Flags;
  GSlots[mNumber].Fault.ExceptionSite := mFault.ExceptionSite;
  GSlots[mNumber].Fault.ErrorSite := mFault.ErrorSite;
  GSlots[mNumber].Fault.ControlWord := mFault.ControlWord;
  GSlots[mNumber].Fault.StatusWord := mFault.StatusWord;
  GSlots[mNumber].Fault.Opcode := mFault.Opcode;
  GSlots[mNumber].Fault.Enabled := mFault.Enabled;
  GSlots[mNumber].Fault.Repairs := mFault.Repairs;
  GSlots[mNumber].Fault.MaxRepairs := mFault.MaxRepairs;
  GSlots[mNumber].ExceptionOffset := OffsetIn(mFault.ExceptionSite, NativeUInt(mRecord.ExceptionAddress));
  GSlots[mNumber].ErrorOffset := OffsetIn(mFault.ErrorSite, mErrorAddress);
  if mHasFx then
  begin
    GSlots[mNumber].NewControlWord := mFx.ControlWord;
    GSlots[mNumber].NewStatusWord := mFx.StatusWord;
  end
  else
  begin
    GSlots[mNumber].NewControlWord := Word(mFn.ControlWord);
    GSlots[mNumber].NewStatusWord := Word(mFn.StatusWord);
  end;
  GSlots[mNumber].Popped := mPopped;
  GSlots[mNumber].ThreadId := GetCurrentThreadId;
  AtomicExchange(GSlots[mNumber].Ready, 1);
  Result := cContinueExecution;
end;

function GuardHandler(AInfo: PGuardPointers): Longint; stdcall;
begin
  // Vorfilter ohne Zähler: jede andere Ausnahme des Prozesses (Delphi, Zugriffsverletzung, C++) kostet nur das.
  if (AInfo = nil) or (AInfo.ExceptionRecord = nil) or
    not TDpccFpuGuard.IsX87Code(AInfo.ExceptionRecord.ExceptionCode) then
  begin
    Exit(cContinueSearch);
  end;
  AtomicIncrement(GInFlight);
  Result := Guard(AInfo);
  AtomicDecrement(GInFlight);
end;

{ Im Hauptthread }

/// <summary>Schalter: Umgebungsvariable vor DWORD FpuGuard vor der Vorgabe dieses Stands.</summary>
function ReadSwitch(out AEnvironment: string; out ARegistryValue: Cardinal): TDpccFpuSwitch;
var
  mKey: HKEY;
  mType, mSize, mValue: DWORD;
  mHasRegistry: Boolean;
begin
  AEnvironment := System.SysUtils.GetEnvironmentVariable(TDpccFpuGuard.cEnvironmentName);
  ARegistryValue := 0;
  mHasRegistry := False;
  if RegOpenKeyEx(HKEY_CURRENT_USER, TDpccFpuGuard.cSettingsKey, 0, KEY_READ, mKey) = ERROR_SUCCESS then
  begin
    try
      mValue := 0;
      mSize := SizeOf(mValue);
      if (RegQueryValueEx(mKey, TDpccFpuGuard.cValueName, nil, @mType, @mValue, @mSize) = ERROR_SUCCESS) and
        (mType = REG_DWORD) then
      begin
        mHasRegistry := True;
        ARegistryValue := mValue;
      end;
    finally
      RegCloseKey(mKey);
    end;
  end;
  Result := TDpccFpuGuard.ResolveSwitch(AEnvironment, mHasRegistry, ARegistryValue, TDpccFpuGuard.cEnabledByDefault);
end;

/// <summary>Bereich eines geladenen Moduls; False, wenn es (noch) nicht geladen ist.</summary>
function ModuleRange(const AName: string; out ABase, ALimit: NativeUInt): Boolean;
var
  mModule: HMODULE;
  mDos: PImageDosHeader;
  mNt: PImageNtHeaders;
begin
  ABase := 0;
  ALimit := 0;
  mModule := GetModuleHandle(PChar(AName));
  Result := mModule <> 0;
  if not Result then
  begin
    Exit;
  end;
  mDos := PImageDosHeader(mModule);
  mNt := PImageNtHeaders(NativeUInt(mModule) + NativeUInt(mDos._lfanew));
  ABase := NativeUInt(mModule);
  ALimit := ABase + mNt.OptionalHeader.SizeOfImage;
end;

procedure RefreshRanges;
var
  mBase, mLimit: NativeUInt;
begin
  if (GClrBase = 0) and ModuleRange('clr.dll', mBase, mLimit) then
  begin
    GClrLimit := mLimit;
    GClrBase := mBase;
  end;
  if (GJitBase = 0) and ModuleRange('clrjit.dll', mBase, mLimit) then
  begin
    GJitLimit := mLimit;
    GJitBase := mBase;
  end;
end;

procedure ResetState;
var
  mIndex: Integer;
begin
  GRepairs := 0;
  GForeign := 0;
  GNested := 0;
  GMismatch := 0;
  GLimit := 0;
  GReported := 0;
  GLimitReported := False;
  GInFlight := 0;
  GClrBase := 0;
  GClrLimit := 0;
  GJitBase := 0;
  GJitLimit := 0;
  for mIndex := Low(GSlots) to High(GSlots) do
  begin
    GSlots[mIndex] := Default(TRepairSlot);
  end;
end;

/// <summary>Je neuem Platz eine Zeile; einmal der Hinweis zur Obergrenze.</summary>
procedure WriteNewLines;
var
  mCount: Integer;
  mSlot: TRepairSlot;
begin
  mCount := GRepairs;
  if mCount > TDpccFpuGuard.cMaxRepairs then
  begin
    mCount := TDpccFpuGuard.cMaxRepairs;
  end;
  while (GReported < mCount) and (AtomicCmpExchange(GSlots[GReported + 1].Ready, 0, 0) <> 0) do
  begin
    Inc(GReported);
    mSlot := GSlots[GReported];
    Log(TDpccFpuGuard.RepairLine(GReported, mSlot.Fault, mSlot.ExceptionOffset, mSlot.ErrorOffset,
      mSlot.NewControlWord, mSlot.NewStatusWord, mSlot.Popped, mSlot.ThreadId));
  end;
  if (GLimit > 0) and not GLimitReported then
  begin
    GLimitReported := True;
    Log(Format('Gleitkomma-Schutz: Obergrenze von %d Eingriffen erreicht; weitere Gleitkommafehler in clr.dll/' +
      'clrjit.dll gehen ungehindert weiter', [TDpccFpuGuard.cMaxRepairs]));
  end;
end;

{$IFEND}

{ TDpccIdeFpuGuard }

class procedure TDpccIdeFpuGuard.Install;
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
var
  mSwitch: TDpccFpuSwitch;
  mEnvironment, mReason: string;
  mRegistryValue: Cardinal;
{$IFEND}
begin
  try
    if not TDpccFpuGuard.ActiveFor(cIdeVersion) then
    begin
      Log('Gleitkomma-Schutz: nicht aktiv in dieser Delphi-Version (' + cIdeVersion + '), kein Handler');
      Exit;
    end;
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
    if GHandle <> nil then
    begin
      Exit;
    end;
    ResetState;
    RefreshRanges;
    mSwitch := ReadSwitch(mEnvironment, mRegistryValue);
    mReason := TDpccFpuGuard.SwitchReason(mSwitch, mEnvironment, mRegistryValue);
    if not mSwitch.Enabled then
    begin
      Log(TDpccFpuGuard.InstallLine(False, mReason, GClrBase, GClrLimit - GClrBase, GJitBase, GJitLimit - GJitBase));
      Exit;
    end;
    AtomicExchange(GEnabled, 1);
    GHandle := VehAdd(1, @GuardHandler);
    if GHandle = nil then
    begin
      AtomicExchange(GEnabled, 0);
      Log(Format('Gleitkomma-Schutz: Einbau fehlgeschlagen (Fehler %d)', [GetLastError]));
      Exit;
    end;
    Log(TDpccFpuGuard.InstallLine(True, mReason, GClrBase, GClrLimit - GClrBase, GJitBase, GJitLimit - GJitBase));
{$ELSE}
    Log('Gleitkomma-Schutz: nicht aktiv (nur 32-Bit-IDE), kein Handler');
{$IFEND}
  except
    on E: Exception do
      Log('Gleitkomma-Schutz: Einbau fehlgeschlagen: ' + TDpccGuard.ErrorText(E));
  end;
end;

class procedure TDpccIdeFpuGuard.Poll;
begin
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
  if GHandle = nil then
  begin
    Exit;
  end;
  try
    if (GJitBase = 0) or (GClrBase = 0) then
    begin
      RefreshRanges;
    end;
    if (GReported < GRepairs) or ((GLimit > 0) and not GLimitReported) then
    begin
      WriteNewLines;
    end;
  except
    on E: Exception do
      Log('Gleitkomma-Schutz, Protokoll: ' + TDpccGuard.ErrorText(E));
  end;
{$IFEND}
end;

class procedure TDpccIdeFpuGuard.Uninstall;
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
var
  mStart: UInt64;
  mStats: TDpccFpuGuardStats;
  mHandle: Pointer;
{$IFEND}
begin
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
  mHandle := GHandle;
  if mHandle = nil then
  begin
    Exit;
  end;
  try
    AtomicExchange(GEnabled, 0);
    if VehRemove(mHandle) = 0 then
    begin
      Log('Gleitkomma-Schutz: Entfernen des Handlers fehlgeschlagen');
    end;
    GHandle := nil;
    // Wer schon im Handler ist, läuft noch in dieser BPL: begrenzt warten, dann kurze Nachfrist.
    mStart := GetTickCount64;
    while (AtomicCmpExchange(GInFlight, 0, 0) > 0) and (GetTickCount64 - mStart < cDrainMs) do
    begin
      Sleep(1);
    end;
    Sleep(cGraceMs);
    if AtomicCmpExchange(GInFlight, 0, 0) > 0 then
    begin
      Log('Gleitkomma-Schutz: Handler noch belegt beim Abbau');
    end;
    WriteNewLines;
    mStats.Repairs := GRepairs;
    mStats.Foreign := GForeign;
    mStats.Nested := GNested;
    mStats.Mismatch := GMismatch;
    mStats.Limit := GLimit;
    Log(TDpccFpuGuard.SummaryLine(mStats));
  except
    on Exception do
      ;
  end;
{$IFEND}
end;

class function TDpccIdeFpuGuard.Installed: Boolean;
begin
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
  Result := GHandle <> nil;
{$ELSE}
  Result := False;
{$IFEND}
end;

class function TDpccIdeFpuGuard.Repairs: Integer;
begin
{$IF Defined(CPUX86) and Defined(MSWINDOWS)}
  Result := GRepairs;
{$ELSE}
  Result := 0;
{$IFEND}
end;

initialization

finalization
  // Sicherheitsnetz, falls das Abmelden nicht lief: Nach dem Entladen zeigt kein Handler mehr in diese BPL.
  TDpccIdeFpuGuard.Uninstall;

end.
