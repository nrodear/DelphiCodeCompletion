unit dpcc.Core.Diagnostics.FpuGuard;

// Gleitkomma-Schutz (FPU2), reine Entscheidung ohne VCL, ohne Open Tools API und ohne Windows-Aufrufe: Anlass ist der
// Absturz der Delphi-12-IDE mit Stapelüberlauf in clr.dll (Ereignis c00000fd). Belegt aus zwei Absturzabbildern:
// - Der Thread TParseThread (Error Insight) ruft über COM den verwalteten Parser; beim ersten Übersetzen einer Methode
//   (Prestub → clrjit) hasht clrjit!Compiler::gtHashValue eine Gleitkommakonstante über clrjit!_ftoi2 (FISTTP). Das
//   x87-Steuerwort des Threads ist $137A (Invalid und ZeroDivide nicht maskiert); FISTTP mit einem Wert außerhalb des
//   Ganzzahlbereichs meldet deshalb „Invalid Operation“ (C0000090), und zwar erst beim nächsten x87-Befehl.
// - Der SEH-Filter der CLR für den Übersetzer (clr!SOTolerantBoundaryFilter) führt selbst einen x87-Befehl aus (FLD);
//   die Ausnahme steht noch an, also meldet derselbe Filter sie verschachtelt erneut – rund 3 900-mal, bis der Stapel
//   voll ist.
// Der Schutz sitzt als Vectored Exception Handler vor dieser Kette (Windows-Anbindung in
// dpcc.IDE.Foundation.FpuGuard). Diese Unit entscheidet nur aus Zahlen: eingreifen ja/nein, und wie die beiden
// Abbilder des Gleitkommazustands im CONTEXT (FNSAVE-Form FloatSave, FXSAVE-Form ExtendedRegisters) zu ändern sind:
// - Eingegriffen wird nur bei C0000090 bzw. C000008E, wenn die Ausnahme wirklich als anstehende, nicht maskierte
//   x87-Ausnahme im Statuswort steht (ES gesetzt, passendes Bit nicht maskiert, kein Stapelfehler), nicht
//   verschachtelt, und wenn sowohl die meldende Adresse als auch der auslösende Befehl (FIP) in clr.dll oder
//   clrjit.dll liegen; höchstens cMaxRepairs-mal je Sitzung. Delphi-Code, fremder Code, verwalteter Code (JIT-Code,
//   *.ni.dll) und alles Unklare bleiben unberührt: Dort erwartet der Aufrufer die Ausnahme (EInvalidOp) bzw. wandelt
//   die CLR sie selbst um.
// - Reparatur: alle sechs Ausnahmen im Steuerwort maskieren (wie es die CLR voraussetzt), im Statuswort die
//   Ausnahmebits, SF, ES und B löschen (C0–C3 und TOP bleiben). War der auslösende Befehl ein Speichern mit Pop
//   (FISTP, FISTTP, FSTP, FBSTP in den Speicher), holt der Schutz das ausgefallene Pop nach: Bei nicht maskierter
//   Ausnahme bleiben TOP und Operanden unverändert (Intel SDM Vol. 1, 8.5.1), sonst bliebe ein Wert auf dem
//   Registerstapel liegen. Den Speicherwert selbst (bei maskierter Ausnahme „integer indefinite“) schreibt der Schutz
//   nicht nach: Er ist zum Zeitpunkt der Meldung schon gelesen; im belegten Fall ist er nur ein Hashwert.
// - MXCSR (SSE) bleibt unangetastet; im Abbild war er $1FA0 (alles maskiert), SSE-Codes C00002B4/B5 entscheidet der
//   Schutz nicht.
// - Einschalten (ResolveSwitch, gelesen beim Anmelden): Umgebungsvariable DPCC_FPUGUARD (1 = an, 0 = aus) vor dem
//   DWORD FpuGuard unter HKCU\Software\dpcc\IdePlugin (0 = aus, sonst an) vor der Vorgabe cEnabledByDefault. Die
//   Vorgabe ist an (Erprobung in der IDE bestanden: mit Schutz ein Eingriff und kein Absturz, ohne Schutz Absturz).
// Alles, was im Handler läuft (IsX87Code, Decide, IsPopStore, ApplyFnsave, ApplyFxsave), nutzt nur Ganzzahlbefehle:
// keine Zeichenketten, kein Heap, keine Ausnahmen, kein Default()/Move/FillChar, keine Gleitkommazahl. Grund: Im
// Handler steht die x87-Ausnahme noch an; jeder x87-Befehl dort würde sie erneut melden. Die Texte (…Text, …Line,
// SwitchReason) und ResolveSwitch sind nur für den Hauptthread.

{$RANGECHECKS OFF}
{$OVERFLOWCHECKS OFF}
{$SCOPEDENUMS ON}

interface

type
  /// <summary>Wo eine Adresse liegt, soweit der Schutz das wissen muss.</summary>
  TDpccFpuSite = (
    /// <summary>Weder clr.dll noch clrjit.dll (Delphi, Windows, verwalteter Code, unbekannt).</summary>
    Other,
    /// <summary>clr.dll (Laufzeit der CLR).</summary>
    ClrRuntime,
    /// <summary>clrjit.dll (Übersetzer der CLR).</summary>
    ClrJit);

  /// <summary>Ergebnis der Entscheidung; nur Repair greift ein.</summary>
  TDpccFpuVerdict = (
    /// <summary>Kein vom Schutz behandelter Code (alles außer C000008E und C0000090).</summary>
    NotHandledCode,
    /// <summary>Schutz ausgeschaltet.</summary>
    Disabled,
    /// <summary>Ausnahme während der Ausnahmebehandlung (EXCEPTION_NESTED_CALL).</summary>
    Nested,
    /// <summary>Statuswort passt nicht zum Code (keine anstehende, nicht maskierte x87-Ausnahme, Stapelfehler).
    /// </summary>
    Mismatch,
    /// <summary>Meldende Adresse oder auslösender Befehl nicht in clr.dll/clrjit.dll.</summary>
    ForeignSite,
    /// <summary>Obergrenze der Eingriffe je Sitzung erreicht.</summary>
    LimitReached,
    /// <summary>Eingreifen: maskieren, Bits löschen, ggf. Pop nachholen, Ausführung fortsetzen.</summary>
    Repair);

  /// <summary>Was der Handler über eine Ausnahme weiß, nur Zahlen.</summary>
  TDpccFpuFault = record
    /// <summary>ExceptionCode.</summary>
    Code: Cardinal;
    /// <summary>ExceptionFlags.</summary>
    Flags: Cardinal;
    /// <summary>Ort der meldenden Adresse (ExceptionAddress).</summary>
    ExceptionSite: TDpccFpuSite;
    /// <summary>Ort des auslösenden x87-Befehls (FIP).</summary>
    ErrorSite: TDpccFpuSite;
    /// <summary>x87-Steuerwort im Kontext.</summary>
    ControlWord: Word;
    /// <summary>x87-Statuswort im Kontext.</summary>
    StatusWord: Word;
    /// <summary>FOP: die unteren 11 Bits des auslösenden Befehls (Bits 10–8 = erstes Byte D8–DF minus D8, Bits 7–0 =
    /// ModR/M).</summary>
    Opcode: Word;
    /// <summary>Schalter an.</summary>
    Enabled: Boolean;
    /// <summary>Eingriffe bisher in dieser Sitzung.</summary>
    Repairs: Integer;
    /// <summary>Höchstzahl der Eingriffe je Sitzung.</summary>
    MaxRepairs: Integer;
  end;

  /// <summary>Entscheidung samt erwarteter neuer Wörter (für das Protokoll).</summary>
  TDpccFpuDecision = record
    Verdict: TDpccFpuVerdict;
    /// <summary>Steuerwort nach dem Eingriff (bei Repair maskiert, sonst unverändert).</summary>
    ControlWord: Word;
    /// <summary>Statuswort nach dem Eingriff ohne Pop (bei Repair ohne Ausnahmebits, sonst unverändert).</summary>
    StatusWord: Word;
    /// <summary>Das ausgefallene Pop des auslösenden Befehls nachholen.</summary>
    PopStack: Boolean;
  end;

  /// <summary>FNSAVE-Form wie CONTEXT.FloatSave (FLOATING_SAVE_AREA, 112 Byte); Register in Stapelreihenfolge
  /// ST(0)…ST(7), Tag-Wort mit zwei Bits je physischem Register (3 = leer).</summary>
  TDpccFnsaveImage = packed record
    ControlWord: Cardinal;
    StatusWord: Cardinal;
    TagWord: Cardinal;
    ErrorOffset: Cardinal;
    /// <summary>Bits 15–0 FCS, Bits 26–16 FOP.</summary>
    ErrorSelector: Cardinal;
    DataOffset: Cardinal;
    DataSelector: Cardinal;
    Registers: array[0..7, 0..9] of Byte;
    Cr0NpxState: Cardinal;
  end;
  PDpccFnsaveImage = ^TDpccFnsaveImage;

  /// <summary>FXSAVE-Form wie CONTEXT.ExtendedRegisters (512 Byte); Register in Stapelreihenfolge ST(0)…ST(7) je 16
  /// Byte, verkürztes Tag-Wort mit einem Bit je physischem Register (1 = belegt).</summary>
  TDpccFxsaveImage = packed record
    ControlWord: Word;
    StatusWord: Word;
    TagWord: Byte;
    Reserved1: Byte;
    Opcode: Word;
    ErrorOffset: Cardinal;
    ErrorSelector: Word;
    Reserved2: Word;
    DataOffset: Cardinal;
    DataSelector: Word;
    Reserved3: Word;
    Mxcsr: Cardinal;
    MxcsrMask: Cardinal;
    Registers: array[0..7, 0..15] of Byte;
    Xmm: array[0..7, 0..15] of Byte;
    Reserved4: array[0..223] of Byte;
  end;
  PDpccFxsaveImage = ^TDpccFxsaveImage;

  /// <summary>Zähler einer Sitzung für die Abschlusszeile.</summary>
  TDpccFpuGuardStats = record
    Repairs: Integer;
    Foreign: Integer;
    Nested: Integer;
    Mismatch: Integer;
    Limit: Integer;
  end;

  /// <summary>Woher der Schalter kommt.</summary>
  TDpccFpuSwitchSource = (
    /// <summary>Vorgabe dieses Stands (TDpccFpuGuard.cEnabledByDefault).</summary>
    Preset,
    /// <summary>Umgebungsvariable DPCC_FPUGUARD des Prozesses.</summary>
    Environment,
    /// <summary>DWORD FpuGuard unter HKCU\Software\dpcc\IdePlugin.</summary>
    Registry);

  /// <summary>Ergebnis von ResolveSwitch.</summary>
  TDpccFpuSwitch = record
    Enabled: Boolean;
    Source: TDpccFpuSwitchSource;
    /// <summary>Die Umgebungsvariable war gesetzt, aber weder 0 noch 1; sie wurde übergangen.</summary>
    EnvironmentIgnored: Boolean;
  end;

  /// <summary>Entscheidung und Texte des Gleitkomma-Schutzes.</summary>
  TDpccFpuGuard = record
  public const
    /// <summary>Vorgabe, wenn weder Umgebungsvariable noch Registry etwas sagen: an (Erprobung in der IDE bestanden).
    /// Ausschalten mit DWORD FpuGuard = 0 oder DPCC_FPUGUARD=0.</summary>
    cEnabledByDefault = True;
    /// <summary>Umgebungsvariable des Prozesses: 1 = an, 0 = aus; geht der Registry vor.</summary>
    cEnvironmentName = 'DPCC_FPUGUARD';
    /// <summary>Registry-Wert (DWORD) unter HKCU\Software\dpcc\IdePlugin: 0 = aus, sonst an.</summary>
    cValueName = 'FpuGuard';
    cSettingsKey = 'Software\dpcc\IdePlugin';
    cStatusFloatDenormalOperand = Cardinal($C000008D);
    cStatusFloatDivideByZero = Cardinal($C000008E);
    cStatusFloatInvalidOperation = Cardinal($C0000090);
    cStatusFloatUnderflow = Cardinal($C0000093);
    /// <summary>EXCEPTION_NESTED_CALL in ExceptionFlags.</summary>
    cExceptionNested = Cardinal($00000010);
    /// <summary>Masken der sechs Ausnahmen (Steuerwort) bzw. ihre Bits (Statuswort).</summary>
    cMaskBits = $003F;
    cInvalid = $0001;
    cZeroDivide = $0004;
    /// <summary>Statuswort: Stapelfehler (SF), Fehlersumme (ES), Busy (B).</summary>
    cStackFault = $0040;
    cErrorSummary = $0080;
    cBusy = $8000;
    /// <summary>Statuswort: was bleibt (C0, C1, C2, TOP, C3).</summary>
    cKeepStatusBits = $7F00;
    cTopMask = $3800;
    cTopShift = 11;
    /// <summary>Höchstens so viele Eingriffe je Sitzung; danach geht jede Ausnahme ungehindert weiter. Jeder Eingriff
    /// bekommt eine eigene Protokollzeile.</summary>
    cMaxRepairs = 32;
    /// <summary>Nur in dieser IDE-Version greift der Schutz (Delphi 12); Delphi 13 erst, wenn dort ein Absturz belegt
    /// ist.</summary>
    cActiveIdeVersion = '23.0';
  public
    /// <summary>Einer der x87-Codes C000008D…C0000093 (schneller Vorfilter im Handler).</summary>
    class function IsX87Code(ACode: Cardinal): Boolean; static; inline;
    /// <summary>Eingreifen ja/nein; bei Repair die neuen Wörter und ob das Pop nachzuholen ist. Nur Ganzzahlbefehle.
    /// </summary>
    class function Decide(const AFault: TDpccFpuFault): TDpccFpuDecision; static;
    /// <summary>FOP ist ein Speichern mit Pop in den Speicher: FSTP m32/m64/m80, FISTP m16/m32/m64, FISTTP
    /// m16/m32/m64, FBSTP.</summary>
    class function IsPopStore(AOpcode: Word): Boolean; static;
    /// <summary>Repair auf FloatSave anwenden: Steuerwort maskieren, Statuswort bereinigen, ggf. Pop nachholen (nur
    /// wenn ST(0) belegt ist). True, wenn ein Pop nachgeholt wurde. Andere Urteile ändern nichts.</summary>
    class function ApplyFnsave(var AImage: TDpccFnsaveImage; const ADecision: TDpccFpuDecision): Boolean; static;
    /// <summary>Wie ApplyFnsave für ExtendedRegisters (FXSAVE); MXCSR bleibt.</summary>
    class function ApplyFxsave(var AImage: TDpccFxsaveImage; const ADecision: TDpccFpuDecision): Boolean; static;
    /// <summary>Greift der Schutz in dieser IDE-Version ("23.0", "37.0")?</summary>
    class function ActiveFor(const AIdeVersion: string): Boolean; static;
    /// <summary>Schalter: AEnvironment ist der Wert von DPCC_FPUGUARD ('' = nicht gesetzt; "1" an, "0" aus, sonst
    /// übergangen), danach das DWORD FpuGuard (falls AHasRegistry; 0 = aus, sonst an), zuletzt ADefault.</summary>
    class function ResolveSwitch(const AEnvironment: string; AHasRegistry: Boolean; ARegistryValue: Cardinal;
      ADefault: Boolean): TDpccFpuSwitch; static;
    /// <summary>Grund des Schalters für die Zeile beim Anmelden.</summary>
    class function SwitchReason(const ASwitch: TDpccFpuSwitch; const AEnvironment: string;
      ARegistryValue: Cardinal): string; static;
    /// <summary>„FISTTP m32“ für bekannte Befehle, sonst „FOP $30C“.</summary>
    class function OpcodeText(AOpcode: Word): string; static;
    /// <summary>„clr.dll“, „clrjit.dll“, „anderswo“.</summary>
    class function SiteText(ASite: TDpccFpuSite): string; static;
    /// <summary>„STATUS_FLOAT_INVALID_OPERATION“ usw., sonst Hex.</summary>
    class function CodeText(ACode: Cardinal): string; static;
    /// <summary>Zeile beim Anmelden in Delphi 12: an/aus samt Grund, Bereiche der beiden Module (Basis 0 = noch nicht
    /// geladen) und Obergrenze.</summary>
    class function InstallLine(AEnabled: Boolean; const AReason: string; AClrBase, AClrSize, AJitBase,
      AJitSize: NativeUInt): string; static;
    /// <summary>Zeile zu Eingriff ANumber: Code, Orte relativ zum Modul, Befehl, Wörter vorher → nachher, Pop, Thread.
    /// </summary>
    class function RepairLine(ANumber: Integer; const AFault: TDpccFpuFault; AExceptionOffset, AErrorOffset: Cardinal;
      ANewControlWord, ANewStatusWord: Word; APopped: Boolean; AThreadId: Cardinal): string; static;
    /// <summary>Zeile beim Abbau mit den Zählern der Sitzung.</summary>
    class function SummaryLine(const AStats: TDpccFpuGuardStats): string; static;
  end;

implementation

uses
  System.SysUtils;

{ TDpccFpuGuard }

class function TDpccFpuGuard.IsX87Code(ACode: Cardinal): Boolean;
begin
  Result := (ACode >= cStatusFloatDenormalOperand) and (ACode <= cStatusFloatUnderflow);
end;

class function TDpccFpuGuard.Decide(const AFault: TDpccFpuFault): TDpccFpuDecision;
var
  mWanted: Integer;
  mPending: Integer;
begin
  // Felder einzeln setzen (kein Default(): im Handler kein verdeckter RTL-Aufruf).
  Result.Verdict := TDpccFpuVerdict.NotHandledCode;
  Result.ControlWord := AFault.ControlWord;
  Result.StatusWord := AFault.StatusWord;
  Result.PopStack := False;
  if AFault.Code = cStatusFloatInvalidOperation then
  begin
    mWanted := cInvalid;
  end
  else if AFault.Code = cStatusFloatDivideByZero then
  begin
    mWanted := cZeroDivide;
  end
  else
  begin
    // Denormal, Inexact, Overflow, Underflow (Ergebnis schon geschrieben, bei Overflow/Underflow mit verschobenem
    // Exponenten) und Stapelfehler: anderer Ablauf, nicht belegt – nicht anfassen.
    Exit;
  end;
  if not AFault.Enabled then
  begin
    Result.Verdict := TDpccFpuVerdict.Disabled;
    Exit;
  end;
  if (AFault.Flags and cExceptionNested) <> 0 then
  begin
    // Die erste Ausnahme hätte der Schutz schon gesehen; kommt eine verschachtelte, ist etwas anders als belegt.
    Result.Verdict := TDpccFpuVerdict.Nested;
    Exit;
  end;
  mPending := Integer(AFault.StatusWord) and not Integer(AFault.ControlWord) and cMaskBits;
  if ((AFault.StatusWord and cErrorSummary) = 0) or ((mPending and mWanted) = 0) or
    ((AFault.StatusWord and cStackFault) <> 0) then
  begin
    // Kein echter x87-Fehler dieses Codes (etwa RaiseException mit demselben Code, oder schon maskiert: dann hat ein
    // früherer Eingriff nicht gewirkt, und eine Wiederholung hülfe nicht).
    Result.Verdict := TDpccFpuVerdict.Mismatch;
    Exit;
  end;
  if (AFault.ExceptionSite = TDpccFpuSite.Other) or (AFault.ErrorSite = TDpccFpuSite.Other) then
  begin
    Result.Verdict := TDpccFpuVerdict.ForeignSite;
    Exit;
  end;
  if AFault.Repairs >= AFault.MaxRepairs then
  begin
    Result.Verdict := TDpccFpuVerdict.LimitReached;
    Exit;
  end;
  Result.Verdict := TDpccFpuVerdict.Repair;
  Result.ControlWord := AFault.ControlWord or cMaskBits;
  Result.StatusWord := AFault.StatusWord and cKeepStatusBits;
  Result.PopStack := (mWanted = cInvalid) and IsPopStore(AFault.Opcode);
end;

class function TDpccFpuGuard.IsPopStore(AOpcode: Word): Boolean;
var
  mGroup, mMod, mReg: Integer;
begin
  mGroup := (AOpcode shr 8) and 7;
  mMod := (AOpcode shr 6) and 3;
  mReg := (AOpcode shr 3) and 7;
  Result := False;
  if mMod = 3 then
  begin
    // Registerform (etwa FSTP ST(i)): nicht nachgebaut.
    Exit;
  end;
  case mGroup of
    1: // D9 /3 FSTP m32fp
      Result := mReg = 3;
    3: // DB /1 FISTTP m32int, /3 FISTP m32int, /7 FSTP m80fp
      Result := (mReg = 1) or (mReg = 3) or (mReg = 7);
    5: // DD /1 FISTTP m64int, /3 FSTP m64fp
      Result := (mReg = 1) or (mReg = 3);
    7: // DF /1 FISTTP m16int, /3 FISTP m16int, /6 FBSTP m80bcd, /7 FISTP m64int
      Result := (mReg = 1) or (mReg = 3) or (mReg = 6) or (mReg = 7);
  end;
end;

class function TDpccFpuGuard.ApplyFnsave(var AImage: TDpccFnsaveImage; const ADecision: TDpccFpuDecision): Boolean;
var
  mStatus: Cardinal;
  mTop, mSlot, mByte: Integer;
  mSaved: array[0..9] of Byte;
begin
  Result := False;
  if ADecision.Verdict <> TDpccFpuVerdict.Repair then
  begin
    Exit;
  end;
  AImage.ControlWord := AImage.ControlWord or cMaskBits;
  // Die oberen 16 Bit sind reserviert und bleiben.
  mStatus := AImage.StatusWord and ($FFFF0000 or cKeepStatusBits);
  if ADecision.PopStack then
  begin
    mTop := Integer((mStatus and cTopMask) shr cTopShift) and 7;
    if ((AImage.TagWord shr (2 * mTop)) and 3) <> 3 then
    begin
      // Physisches Register ST(0) leer markieren, TOP + 1, Abbild um einen Platz drehen (ST(i) := ST(i+1)).
      AImage.TagWord := AImage.TagWord or (Cardinal(3) shl (2 * mTop));
      mStatus := (mStatus and not Cardinal(cTopMask)) or (Cardinal((mTop + 1) and 7) shl cTopShift);
      for mByte := 0 to 9 do
      begin
        mSaved[mByte] := AImage.Registers[0, mByte];
      end;
      for mSlot := 0 to 6 do
      begin
        for mByte := 0 to 9 do
        begin
          AImage.Registers[mSlot, mByte] := AImage.Registers[mSlot + 1, mByte];
        end;
      end;
      for mByte := 0 to 9 do
      begin
        AImage.Registers[7, mByte] := mSaved[mByte];
      end;
      Result := True;
    end;
  end;
  AImage.StatusWord := mStatus;
end;

class function TDpccFpuGuard.ApplyFxsave(var AImage: TDpccFxsaveImage; const ADecision: TDpccFpuDecision): Boolean;
var
  mStatus: Word;
  mTop, mSlot, mByte: Integer;
  mSaved: array[0..15] of Byte;
begin
  Result := False;
  if ADecision.Verdict <> TDpccFpuVerdict.Repair then
  begin
    Exit;
  end;
  AImage.ControlWord := AImage.ControlWord or cMaskBits;
  mStatus := AImage.StatusWord and cKeepStatusBits;
  if ADecision.PopStack then
  begin
    mTop := ((mStatus and cTopMask) shr cTopShift) and 7;
    if (AImage.TagWord and (1 shl mTop)) <> 0 then
    begin
      AImage.TagWord := Byte(Integer(AImage.TagWord) and not (1 shl mTop));
      mStatus := Word((mStatus and not cTopMask) or (((mTop + 1) and 7) shl cTopShift));
      for mByte := 0 to 15 do
      begin
        mSaved[mByte] := AImage.Registers[0, mByte];
      end;
      for mSlot := 0 to 6 do
      begin
        for mByte := 0 to 15 do
        begin
          AImage.Registers[mSlot, mByte] := AImage.Registers[mSlot + 1, mByte];
        end;
      end;
      for mByte := 0 to 15 do
      begin
        AImage.Registers[7, mByte] := mSaved[mByte];
      end;
      Result := True;
    end;
  end;
  AImage.StatusWord := mStatus;
end;

class function TDpccFpuGuard.ActiveFor(const AIdeVersion: string): Boolean;
begin
  Result := AIdeVersion = cActiveIdeVersion;
end;

class function TDpccFpuGuard.ResolveSwitch(const AEnvironment: string; AHasRegistry: Boolean;
  ARegistryValue: Cardinal; ADefault: Boolean): TDpccFpuSwitch;
var
  mText: string;
begin
  Result := Default(TDpccFpuSwitch);
  mText := Trim(AEnvironment);
  if mText = '1' then
  begin
    Result.Enabled := True;
    Result.Source := TDpccFpuSwitchSource.Environment;
    Exit;
  end;
  if mText = '0' then
  begin
    Result.Enabled := False;
    Result.Source := TDpccFpuSwitchSource.Environment;
    Exit;
  end;
  Result.EnvironmentIgnored := mText <> '';
  if AHasRegistry then
  begin
    Result.Enabled := ARegistryValue <> 0;
    Result.Source := TDpccFpuSwitchSource.Registry;
    Exit;
  end;
  Result.Enabled := ADefault;
  Result.Source := TDpccFpuSwitchSource.Preset;
end;

class function TDpccFpuGuard.SwitchReason(const ASwitch: TDpccFpuSwitch; const AEnvironment: string;
  ARegistryValue: Cardinal): string;
begin
  case ASwitch.Source of
    TDpccFpuSwitchSource.Environment:
      Result := Format('Umgebungsvariable %s=%s', [cEnvironmentName, Trim(AEnvironment)]);
    TDpccFpuSwitchSource.Registry:
      Result := Format('DWORD %s = %d', [cValueName, ARegistryValue]);
  else
    Result := 'Vorgabe dieses Stands';
  end;
  if ASwitch.EnvironmentIgnored then
  begin
    Result := Result + Format('; %s="%s" übergangen (nur 0 oder 1)', [cEnvironmentName, AEnvironment]);
  end;
end;

class function TDpccFpuGuard.OpcodeText(AOpcode: Word): string;
var
  mGroup, mMod, mReg: Integer;
begin
  mGroup := (AOpcode shr 8) and 7;
  mMod := (AOpcode shr 6) and 3;
  mReg := (AOpcode shr 3) and 7;
  Result := '';
  if mMod <> 3 then
  begin
    case mGroup of
      1:
        if mReg = 3 then
          Result := 'FSTP m32';
      3:
        case mReg of
          1: Result := 'FISTTP m32';
          2: Result := 'FIST m32';
          3: Result := 'FISTP m32';
          7: Result := 'FSTP m80';
        end;
      5:
        case mReg of
          1: Result := 'FISTTP m64';
          3: Result := 'FSTP m64';
        end;
      7:
        case mReg of
          1: Result := 'FISTTP m16';
          2: Result := 'FIST m16';
          3: Result := 'FISTP m16';
          6: Result := 'FBSTP m80';
          7: Result := 'FISTP m64';
        end;
    end;
  end;
  if Result = '' then
  begin
    Result := Format('FOP $%.3X', [AOpcode and $07FF]);
  end;
end;

class function TDpccFpuGuard.SiteText(ASite: TDpccFpuSite): string;
const
  cNames: array[TDpccFpuSite] of string = ('anderswo', 'clr.dll', 'clrjit.dll');
begin
  Result := cNames[ASite];
end;

class function TDpccFpuGuard.CodeText(ACode: Cardinal): string;
begin
  case ACode of
    cStatusFloatDivideByZero:
      Result := 'STATUS_FLOAT_DIVIDE_BY_ZERO';
    cStatusFloatInvalidOperation:
      Result := 'STATUS_FLOAT_INVALID_OPERATION';
  else
    Result := Format('$%.8X', [ACode]);
  end;
end;

function RangeText(const AName: string; ABase, ASize: NativeUInt): string;
begin
  if ABase = 0 then
  begin
    Result := AName + ' noch nicht geladen';
  end
  else
  begin
    Result := Format('%s $%.8X (+$%X)', [AName, UInt64(ABase), UInt64(ASize)]);
  end;
end;

class function TDpccFpuGuard.InstallLine(AEnabled: Boolean; const AReason: string; AClrBase, AClrSize, AJitBase,
  AJitSize: NativeUInt): string;
const
  cStates: array[Boolean] of string = ('aus', 'an');
  cHandler: array[Boolean] of string = ('kein Handler', 'Handler eingebaut');
begin
  Result := Format('Gleitkomma-Schutz %s (Delphi 12; %s), %s: %s, %s; höchstens %d Eingriffe je Sitzung',
    [cStates[AEnabled], AReason, cHandler[AEnabled], RangeText('clr.dll', AClrBase, AClrSize),
    RangeText('clrjit.dll', AJitBase, AJitSize), cMaxRepairs]);
end;

class function TDpccFpuGuard.RepairLine(ANumber: Integer; const AFault: TDpccFpuFault; AExceptionOffset,
  AErrorOffset: Cardinal; ANewControlWord, ANewStatusWord: Word; APopped: Boolean; AThreadId: Cardinal): string;
const
  cPop: array[Boolean] of string = ('Stapel unverändert', 'Stapel bereinigt (Pop nachgeholt)');
begin
  Result := Format('Gleitkomma-Schutz hat eingegriffen (%d von höchstens %d): %s in %s+$%X, ausgelöst von %s+$%X ' +
    '(%s); Steuerwort $%.4X → $%.4X, Status $%.4X → $%.4X, %s; Thread %d',
    [ANumber, cMaxRepairs, CodeText(AFault.Code), SiteText(AFault.ExceptionSite), AExceptionOffset,
    SiteText(AFault.ErrorSite), AErrorOffset, OpcodeText(AFault.Opcode), AFault.ControlWord, ANewControlWord,
    AFault.StatusWord, ANewStatusWord, cPop[APopped], AThreadId]);
end;

class function TDpccFpuGuard.SummaryLine(const AStats: TDpccFpuGuardStats): string;
begin
  Result := Format('Gleitkomma-Schutz abgebaut: %d Eingriff(e); ohne Eingriff: %d fremder Ort, %d verschachtelt, ' +
    '%d unpassend, %d über der Grenze', [AStats.Repairs, AStats.Foreign, AStats.Nested, AStats.Mismatch,
    AStats.Limit]);
end;

end.
