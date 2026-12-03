unit dpcc.Core.Diagnostics.FpuGuard.Tests;

// Tests für den Gleitkomma-Schutz (FPU2, dpcc.Core.Diagnostics.FpuGuard), nur mit Zahlen. Grundlage sind die Werte
// aus den Absturzabbildern der Delphi-12-IDE: Code C0000090, meldender Befehl in clrjit.dll, auslösender Befehl
// FISTTP m32 (FOP $30C) in clrjit.dll, Steuerwort $137A, Statuswort $B9A1 (IE, PE, ES, B, TOP 7), Tag-Wort $3FFF bzw.
// verkürzt $80 (nur ST(0) belegt), MXCSR $1FA0.
// - Entscheidung: eingreifen nur im belegten Fall; nicht bei fremdem Ort (Delphi-Modul), verschachtelt, unpassendem
//   Statuswort (schon maskiert, ES fehlt, Stapelfehler), anderem Code, Schalter aus oder erreichter Obergrenze.
// - Anwenden auf FNSAVE- und FXSAVE-Abbild: Masken gesetzt, Ausnahmebits gelöscht, Pop nachgeholt (TOP + 1, Tag leer,
//   Register gedreht), MXCSR unverändert; ohne belegtes ST(0) oder ohne Pop-Befehl kein Pop.
// - Befehlserkennung (FOP), Versionen, Schalter (Umgebungsvariable vor Registry vor Vorgabe), Größe der Abbilder
//   (unter Win32 gegen Winapi.Windows) und Texte.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccFpuGuardTests = class
  public
    /// <summary>Der belegte Fall: Repair, Steuerwort $137F, Statuswort $3900, Pop nachholen.</summary>
    [Test]
    procedure DumpCaseRepairs;
    /// <summary>Delphi-Code oder unbekannter Ort (meldende Adresse oder auslösender Befehl): nicht eingreifen.
    /// </summary>
    [Test]
    procedure ForeignSiteIsLeftAlone;
    /// <summary>Verschachtelte Ausnahme, Schalter aus, Obergrenze: nicht eingreifen.</summary>
    [Test]
    procedure NestedDisabledAndLimit;
    /// <summary>Statuswort ohne anstehende, nicht maskierte Ausnahme (schon maskiert, ES fehlt, Stapelfehler): nicht
    /// eingreifen.</summary>
    [Test]
    procedure MismatchIsLeftAlone;
    /// <summary>Nur C0000090 und C000008E; andere x87-Codes, SSE-Codes und fremde Codes nicht.</summary>
    [Test]
    procedure OnlyInvalidAndZeroDivide;
    /// <summary>ZeroDivide: Repair ohne Pop.</summary>
    [Test]
    procedure ZeroDivideRepairsWithoutPop;
    /// <summary>Invalid, aber der auslösende Befehl poppt nicht (FLD, FIST): Repair ohne Pop, Stapel bleibt.</summary>
    [Test]
    procedure NonPopOpcodeRepairsWithoutPop;
    /// <summary>Speichern mit Pop erkannt (FSTP, FISTP, FISTTP, FBSTP in den Speicher), alles andere nicht.</summary>
    [Test]
    procedure PopStoreOpcodes;
    /// <summary>FNSAVE-Abbild aus dem Absturz: CW $137F, SW $0100, Tag $FFFF, ST(0) nach ST(7) gedreht.</summary>
    [Test]
    procedure ApplyFnsaveDumpState;
    /// <summary>FXSAVE-Abbild aus dem Absturz: CW $137F, SW $0100, FTW $00, MXCSR und FOP unverändert, gedreht.
    /// </summary>
    [Test]
    procedure ApplyFxsaveDumpState;
    /// <summary>Pop verlangt, ST(0) aber leer: nur maskieren und bereinigen, TOP bleibt.</summary>
    [Test]
    procedure NoPopWhenTopIsEmpty;
    /// <summary>Andere Urteile als Repair ändern kein Abbild.</summary>
    [Test]
    procedure OtherVerdictsChangeNothing;
    /// <summary>Aktiv nur in Delphi 12 ("23.0").</summary>
    [Test]
    procedure ActiveOnlyInDelphi12;
    /// <summary>Schalter: Umgebungsvariable (1/0) vor DWORD FpuGuard vor der Vorgabe; ungültige Umgebungsvariable
    /// wird übergangen; Gründe für die Zeile beim Anmelden. Beide Vorgaben (an/aus), dazu die dieses Stands (an).
    /// </summary>
    [Test]
    procedure SwitchOrder;
    /// <summary>Abbilder haben die Größe der Windows-Strukturen (112 bzw. 512 Byte); unter Win32 auch gegen
    /// TFloatingSaveArea und den Versatz von ExtendedRegisters ($CC) in TContext.</summary>
    [Test]
    procedure ImageLayout;
    /// <summary>Befehls-, Orts- und Codetexte; Zeilen beim Anmelden, je Eingriff und beim Abbau.</summary>
    [Test]
    procedure Texts;
  end;

implementation

uses
{$IF Defined(MSWINDOWS) and Defined(CPUX86)}
  Winapi.Windows,
{$IFEND}
  System.SysUtils,
  dpcc.Core.Diagnostics.FpuGuard;

/// <summary>Fehlerbild aus dem Absturzabbild.</summary>
function DumpFault: TDpccFpuFault;
begin
  Result := Default(TDpccFpuFault);
  Result.Code := TDpccFpuGuard.cStatusFloatInvalidOperation;
  Result.Flags := 0;
  Result.ExceptionSite := TDpccFpuSite.ClrJit;
  Result.ErrorSite := TDpccFpuSite.ClrJit;
  Result.ControlWord := $137A;
  Result.StatusWord := $B9A1;
  Result.Opcode := $030C;
  Result.Enabled := True;
  Result.Repairs := 0;
  Result.MaxRepairs := TDpccFpuGuard.cMaxRepairs;
end;

procedure MarkRegisters(var AImage: TDpccFnsaveImage); overload;
var
  mSlot, mByte: Integer;
begin
  for mSlot := 0 to 7 do
  begin
    for mByte := 0 to 9 do
    begin
      AImage.Registers[mSlot, mByte] := Byte(mSlot * 16 + mByte);
    end;
  end;
end;

procedure MarkRegisters(var AImage: TDpccFxsaveImage); overload;
var
  mSlot, mByte: Integer;
begin
  for mSlot := 0 to 7 do
  begin
    for mByte := 0 to 15 do
    begin
      AImage.Registers[mSlot, mByte] := Byte(mSlot * 16 + mByte);
    end;
  end;
end;

/// <summary>FNSAVE-Abbild aus dem Absturz: Tag-Wort $3FFF = nur das physische Register 7 (ST(0) bei TOP 7) belegt.
/// </summary>
function DumpFnsave: TDpccFnsaveImage;
begin
  Result := Default(TDpccFnsaveImage);
  Result.ControlWord := $137A;
  Result.StatusWord := $B9A1;
  Result.TagWord := $3FFF;
  Result.ErrorOffset := $701C4F77;
  Result.ErrorSelector := $030C0000;
  Result.DataOffset := $0F56EF94;
  MarkRegisters(Result);
end;

/// <summary>FXSAVE-Abbild aus dem Absturz: verkürztes Tag-Wort $80 = nur das physische Register 7 belegt.</summary>
function DumpFxsave: TDpccFxsaveImage;
begin
  Result := Default(TDpccFxsaveImage);
  Result.ControlWord := $137A;
  Result.StatusWord := $B9A1;
  Result.TagWord := $80;
  Result.Opcode := $030C;
  Result.ErrorOffset := $701C4F77;
  Result.DataOffset := $0F56EF94;
  Result.Mxcsr := $1FA0;
  Result.MxcsrMask := $FFFF;
  MarkRegisters(Result);
end;

{ TDpccFpuGuardTests }

procedure TDpccFpuGuardTests.DumpCaseRepairs;
var
  mDecision: TDpccFpuDecision;
begin
  mDecision := TDpccFpuGuard.Decide(DumpFault);
  Assert.AreEqual(Ord(TDpccFpuVerdict.Repair), Ord(mDecision.Verdict), 'Urteil');
  Assert.AreEqual(Integer($137F), Integer(mDecision.ControlWord), 'Steuerwort: alle sechs maskiert, Rest bleibt');
  Assert.AreEqual(Integer($3900), Integer(mDecision.StatusWord), 'Statuswort: C0 und TOP 7 bleiben');
  Assert.IsTrue(mDecision.PopStack, 'FISTTP m32 hat nicht gepoppt');
end;

procedure TDpccFpuGuardTests.ForeignSiteIsLeftAlone;
var
  mFault: TDpccFpuFault;
begin
  mFault := DumpFault;
  mFault.ExceptionSite := TDpccFpuSite.Other;
  Assert.AreEqual(Ord(TDpccFpuVerdict.ForeignSite), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'Meldung in Delphi-Code');
  mFault := DumpFault;
  mFault.ErrorSite := TDpccFpuSite.Other;
  Assert.AreEqual(Ord(TDpccFpuVerdict.ForeignSite), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'Auslöser außerhalb der CLR, Meldung in clrjit');
  mFault := DumpFault;
  mFault.ExceptionSite := TDpccFpuSite.Other;
  mFault.ErrorSite := TDpccFpuSite.Other;
  Assert.AreEqual(Ord(TDpccFpuVerdict.ForeignSite), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'beides in einem Delphi-Modul');
  mFault := DumpFault;
  mFault.ExceptionSite := TDpccFpuSite.ClrRuntime;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Repair), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'Meldung in clr.dll, Auslöser in clrjit.dll');
end;

procedure TDpccFpuGuardTests.NestedDisabledAndLimit;
var
  mFault: TDpccFpuFault;
begin
  mFault := DumpFault;
  mFault.Flags := TDpccFpuGuard.cExceptionNested;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Nested), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'verschachtelt');
  mFault := DumpFault;
  mFault.Enabled := False;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Disabled), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'aus');
  mFault := DumpFault;
  mFault.Repairs := TDpccFpuGuard.cMaxRepairs;
  Assert.AreEqual(Ord(TDpccFpuVerdict.LimitReached), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'Grenze');
  mFault.Repairs := TDpccFpuGuard.cMaxRepairs - 1;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Repair), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'letzter erlaubter');
  Assert.AreEqual(32, TDpccFpuGuard.cMaxRepairs, 'Obergrenze je Sitzung');
end;

procedure TDpccFpuGuardTests.MismatchIsLeftAlone;
var
  mFault: TDpccFpuFault;
begin
  mFault := DumpFault;
  mFault.ControlWord := $137F;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Mismatch), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'schon maskiert: ein früherer Eingriff hat nicht gewirkt');
  mFault := DumpFault;
  mFault.StatusWord := $B9A1 and not TDpccFpuGuard.cErrorSummary;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Mismatch), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'ES fehlt');
  mFault := DumpFault;
  mFault.StatusWord := $0000;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Mismatch), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'RaiseException mit demselben Code');
  mFault := DumpFault;
  mFault.StatusWord := $B9A1 or TDpccFpuGuard.cStackFault;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Mismatch), Ord(TDpccFpuGuard.Decide(mFault).Verdict), 'Stapelfehler');
  mFault := DumpFault;
  mFault.StatusWord := $B9A4;
  Assert.AreEqual(Ord(TDpccFpuVerdict.Mismatch), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
    'Code Invalid, anstehend aber nur ZeroDivide');
end;

procedure TDpccFpuGuardTests.OnlyInvalidAndZeroDivide;
const
  cOthers: array[0..8] of Cardinal = ($C000008D, $C000008F, $C0000091, $C0000092, $C0000093, $C00002B4, $C00002B5,
    $C0000005, $0EEDFADE);
var
  mFault: TDpccFpuFault;
  mCode: Cardinal;
begin
  for mCode in cOthers do
  begin
    mFault := DumpFault;
    mFault.Code := mCode;
    Assert.AreEqual(Ord(TDpccFpuVerdict.NotHandledCode), Ord(TDpccFpuGuard.Decide(mFault).Verdict),
      Format('$%.8X', [mCode]));
  end;
  Assert.IsTrue(TDpccFpuGuard.IsX87Code($C000008D), 'erster x87-Code');
  Assert.IsTrue(TDpccFpuGuard.IsX87Code($C0000090), 'Invalid');
  Assert.IsTrue(TDpccFpuGuard.IsX87Code($C0000093), 'letzter x87-Code');
  Assert.IsFalse(TDpccFpuGuard.IsX87Code($C00002B4), 'SSE');
  Assert.IsFalse(TDpccFpuGuard.IsX87Code($0EEDFADE), 'Delphi-Ausnahme');
  Assert.IsFalse(TDpccFpuGuard.IsX87Code($C0000005), 'Zugriffsverletzung');
  Assert.IsFalse(TDpccFpuGuard.IsX87Code($C00000FD), 'Stapelüberlauf');
end;

procedure TDpccFpuGuardTests.ZeroDivideRepairsWithoutPop;
var
  mFault: TDpccFpuFault;
  mDecision: TDpccFpuDecision;
begin
  mFault := DumpFault;
  mFault.Code := TDpccFpuGuard.cStatusFloatDivideByZero;
  // ZE + ES + B, TOP 7; FOP DE F9 (FDIVP ST(1), ST(0)).
  mFault.StatusWord := $B884;
  mFault.Opcode := $06F9;
  mDecision := TDpccFpuGuard.Decide(mFault);
  Assert.AreEqual(Ord(TDpccFpuVerdict.Repair), Ord(mDecision.Verdict), 'Urteil');
  Assert.AreEqual(Integer($137F), Integer(mDecision.ControlWord), 'Steuerwort');
  Assert.AreEqual(Integer($3800), Integer(mDecision.StatusWord), 'Statuswort');
  Assert.IsFalse(mDecision.PopStack, 'kein Pop bei ZeroDivide');
  // ZeroDivide mit einem Pop-Befehl als FOP: trotzdem kein Pop (nur Invalid hat das Pop ausfallen lassen).
  mFault.Opcode := $030C;
  Assert.IsFalse(TDpccFpuGuard.Decide(mFault).PopStack, 'kein Pop bei ZeroDivide, auch mit FISTTP als FOP');
end;

procedure TDpccFpuGuardTests.NonPopOpcodeRepairsWithoutPop;
var
  mFault: TDpccFpuFault;
  mDecision: TDpccFpuDecision;
  mFn: TDpccFnsaveImage;
  mFx: TDpccFxsaveImage;
begin
  mFault := DumpFault;
  // D9 /0 FLD m32: kein Pop-Befehl.
  mFault.Opcode := $0104;
  mDecision := TDpccFpuGuard.Decide(mFault);
  Assert.AreEqual(Ord(TDpccFpuVerdict.Repair), Ord(mDecision.Verdict), 'Urteil');
  Assert.IsFalse(mDecision.PopStack, 'FLD poppt nicht');
  mFn := DumpFnsave;
  mFx := DumpFxsave;
  Assert.IsFalse(TDpccFpuGuard.ApplyFnsave(mFn, mDecision), 'FNSAVE: kein Pop');
  Assert.IsFalse(TDpccFpuGuard.ApplyFxsave(mFx, mDecision), 'FXSAVE: kein Pop');
  Assert.AreEqual(Cardinal($137F), mFn.ControlWord, 'FNSAVE: maskiert');
  Assert.AreEqual(Cardinal($3900), mFn.StatusWord, 'FNSAVE: TOP bleibt 7');
  Assert.AreEqual(Cardinal($3FFF), mFn.TagWord, 'FNSAVE: ST(0) bleibt belegt');
  Assert.AreEqual(Integer($137F), Integer(mFx.ControlWord), 'FXSAVE: maskiert');
  Assert.AreEqual(Integer($3900), Integer(mFx.StatusWord), 'FXSAVE: TOP bleibt 7');
  Assert.AreEqual(Integer($80), Integer(mFx.TagWord), 'FXSAVE: ST(0) bleibt belegt');
  Assert.AreEqual(Integer(0), Integer(mFx.Registers[0, 0]), 'FXSAVE: nicht gedreht');
  // DB /2 FIST m32: speichert ohne Pop.
  mFault.Opcode := $0314;
  Assert.IsFalse(TDpccFpuGuard.Decide(mFault).PopStack, 'FIST poppt nicht');
end;

procedure TDpccFpuGuardTests.PopStoreOpcodes;
begin
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($030C), 'DB 0C: FISTTP m32 [esp] (Absturz)');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($030D), 'DB 0D: FISTTP m32 [disp32]');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($031C), 'DB /3: FISTP m32');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($033C), 'DB /7: FSTP m80');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($011C), 'D9 /3: FSTP m32');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($050C), 'DD /1: FISTTP m64');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($051C), 'DD /3: FSTP m64');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($070C), 'DF /1: FISTTP m16');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($071C), 'DF /3: FISTP m16');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($0734), 'DF /6: FBSTP');
  Assert.IsTrue(TDpccFpuGuard.IsPopStore($073C), 'DF /7: FISTP m64');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($0104), 'D9 /0: FLD m32');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($010C), 'D9 /1: (reserviert)');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($0114), 'D9 /2: FST m32');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($0314), 'DB /2: FIST m32');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($0714), 'DF /2: FIST m16');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($05D8), 'DD D8: FSTP ST(0), Registerform');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($0434), 'DC /6: FDIV m64');
  Assert.IsFalse(TDpccFpuGuard.IsPopStore($06F9), 'DE F9: FDIVP');
end;

procedure TDpccFpuGuardTests.ApplyFnsaveDumpState;
var
  mImage: TDpccFnsaveImage;
  mPopped: Boolean;
begin
  mImage := DumpFnsave;
  mPopped := TDpccFpuGuard.ApplyFnsave(mImage, TDpccFpuGuard.Decide(DumpFault));
  Assert.IsTrue(mPopped, 'Pop nachgeholt');
  Assert.AreEqual(Cardinal($137F), mImage.ControlWord, 'Steuerwort');
  Assert.AreEqual(Cardinal($0100), mImage.StatusWord, 'Statuswort: C0 bleibt, TOP 7 → 0');
  Assert.AreEqual(Cardinal($FFFF), mImage.TagWord, 'alle Register leer');
  Assert.AreEqual(Integer(16), Integer(mImage.Registers[0, 0]), 'altes ST(1) ist ST(0)');
  Assert.AreEqual(Integer(0), Integer(mImage.Registers[7, 0]), 'altes ST(0) ist ST(7)');
  Assert.AreEqual(Integer(9), Integer(mImage.Registers[7, 9]), 'ganzes Register gedreht');
  Assert.AreEqual(Cardinal($701C4F77), mImage.ErrorOffset, 'FIP bleibt');
  Assert.AreEqual(Cardinal($030C0000), mImage.ErrorSelector, 'FOP bleibt');
end;

procedure TDpccFpuGuardTests.ApplyFxsaveDumpState;
var
  mImage: TDpccFxsaveImage;
  mPopped: Boolean;
begin
  mImage := DumpFxsave;
  mPopped := TDpccFpuGuard.ApplyFxsave(mImage, TDpccFpuGuard.Decide(DumpFault));
  Assert.IsTrue(mPopped, 'Pop nachgeholt');
  Assert.AreEqual(Integer($137F), Integer(mImage.ControlWord), 'Steuerwort');
  Assert.AreEqual(Integer($0100), Integer(mImage.StatusWord), 'Statuswort');
  Assert.AreEqual(Integer($00), Integer(mImage.TagWord), 'verkürztes Tag-Wort: alle leer');
  Assert.AreEqual(Integer($030C), Integer(mImage.Opcode), 'FOP bleibt');
  Assert.AreEqual(Cardinal($1FA0), mImage.Mxcsr, 'MXCSR bleibt');
  Assert.AreEqual(Integer(16), Integer(mImage.Registers[0, 0]), 'altes ST(1) ist ST(0)');
  Assert.AreEqual(Integer(0), Integer(mImage.Registers[7, 0]), 'altes ST(0) ist ST(7)');
  Assert.AreEqual(Integer(15), Integer(mImage.Registers[7, 15]), 'ganzer Platz gedreht');
end;

procedure TDpccFpuGuardTests.NoPopWhenTopIsEmpty;
var
  mFn: TDpccFnsaveImage;
  mFx: TDpccFxsaveImage;
  mDecision: TDpccFpuDecision;
begin
  mDecision := TDpccFpuGuard.Decide(DumpFault);
  mFn := DumpFnsave;
  mFn.TagWord := $FFFF;
  Assert.IsFalse(TDpccFpuGuard.ApplyFnsave(mFn, mDecision), 'FNSAVE: kein Pop');
  Assert.AreEqual(Cardinal($3900), mFn.StatusWord, 'FNSAVE: TOP bleibt 7');
  Assert.AreEqual(Cardinal($137F), mFn.ControlWord, 'FNSAVE: trotzdem maskiert');
  Assert.AreEqual(Integer(0), Integer(mFn.Registers[0, 0]), 'FNSAVE: nicht gedreht');
  mFx := DumpFxsave;
  mFx.TagWord := 0;
  Assert.IsFalse(TDpccFpuGuard.ApplyFxsave(mFx, mDecision), 'FXSAVE: kein Pop');
  Assert.AreEqual(Integer($3900), Integer(mFx.StatusWord), 'FXSAVE: TOP bleibt 7');
  Assert.AreEqual(Integer($137F), Integer(mFx.ControlWord), 'FXSAVE: trotzdem maskiert');
end;

procedure TDpccFpuGuardTests.OtherVerdictsChangeNothing;
var
  mFault: TDpccFpuFault;
  mFn: TDpccFnsaveImage;
  mFx: TDpccFxsaveImage;
begin
  mFault := DumpFault;
  mFault.ExceptionSite := TDpccFpuSite.Other;
  mFn := DumpFnsave;
  mFx := DumpFxsave;
  Assert.IsFalse(TDpccFpuGuard.ApplyFnsave(mFn, TDpccFpuGuard.Decide(mFault)), 'FNSAVE');
  Assert.IsFalse(TDpccFpuGuard.ApplyFxsave(mFx, TDpccFpuGuard.Decide(mFault)), 'FXSAVE');
  Assert.AreEqual(Cardinal($137A), mFn.ControlWord, 'FNSAVE Steuerwort');
  Assert.AreEqual(Cardinal($B9A1), mFn.StatusWord, 'FNSAVE Statuswort');
  Assert.AreEqual(Integer($137A), Integer(mFx.ControlWord), 'FXSAVE Steuerwort');
  Assert.AreEqual(Integer($B9A1), Integer(mFx.StatusWord), 'FXSAVE Statuswort');
  Assert.AreEqual(Integer($80), Integer(mFx.TagWord), 'FXSAVE Tag');
  mFault := DumpFault;
  mFault.Repairs := TDpccFpuGuard.cMaxRepairs;
  Assert.IsFalse(TDpccFpuGuard.ApplyFxsave(mFx, TDpccFpuGuard.Decide(mFault)), 'Obergrenze');
  Assert.AreEqual(Integer($137A), Integer(mFx.ControlWord), 'Obergrenze: Steuerwort bleibt');
end;

procedure TDpccFpuGuardTests.ActiveOnlyInDelphi12;
begin
  Assert.IsTrue(TDpccFpuGuard.ActiveFor('23.0'), 'Delphi 12');
  Assert.IsFalse(TDpccFpuGuard.ActiveFor('37.0'), 'Delphi 13');
  Assert.IsFalse(TDpccFpuGuard.ActiveFor(''), 'unbekannt');
end;

procedure TDpccFpuGuardTests.SwitchOrder;
var
  mSwitch: TDpccFpuSwitch;
  mDefault: Boolean;
begin
  for mDefault := False to True do
  begin
    // Umgebungsvariable vor Registry und Vorgabe.
    mSwitch := TDpccFpuGuard.ResolveSwitch('1', True, 0, mDefault);
    Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Environment), 'Umgebung 1');
    mSwitch := TDpccFpuGuard.ResolveSwitch('0', True, 1, mDefault);
    Assert.IsTrue(not mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Environment), 'Umgebung 0');
    mSwitch := TDpccFpuGuard.ResolveSwitch(' 1 ', False, 0, mDefault);
    Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Environment),
      'Umgebung mit Leerzeichen');
    // Registry vor der Vorgabe.
    mSwitch := TDpccFpuGuard.ResolveSwitch('', True, 0, mDefault);
    Assert.IsTrue(not mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Registry), 'DWORD 0');
    mSwitch := TDpccFpuGuard.ResolveSwitch('', True, 1, mDefault);
    Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Registry), 'DWORD 1');
    mSwitch := TDpccFpuGuard.ResolveSwitch('', True, 7, mDefault);
    Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Registry), 'DWORD 7');
    Assert.IsFalse(mSwitch.EnvironmentIgnored, 'keine Umgebungsvariable');
    // Ungültige Umgebungsvariable: übergangen, Registry gilt.
    mSwitch := TDpccFpuGuard.ResolveSwitch('ja', True, 0, mDefault);
    Assert.IsTrue(not mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Registry), 'ungültig → Registry');
    Assert.IsTrue(mSwitch.EnvironmentIgnored, 'ungültig gemerkt');
    // Weder noch: die Vorgabe.
    mSwitch := TDpccFpuGuard.ResolveSwitch('', False, 0, mDefault);
    Assert.IsTrue(mSwitch.Enabled = mDefault, 'Vorgabe');
    Assert.IsTrue(mSwitch.Source = TDpccFpuSwitchSource.Preset, 'Quelle Vorgabe');
  end;
  // Vorgabe dieses Stands: an. DWORD 0 und DPCC_FPUGUARD=0 schalten trotzdem aus.
  Assert.IsTrue(TDpccFpuGuard.cEnabledByDefault, 'Vorgabe dieses Stands ist an');
  mSwitch := TDpccFpuGuard.ResolveSwitch('', False, 0, TDpccFpuGuard.cEnabledByDefault);
  Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Preset), 'ohne Schalter an');
  mSwitch := TDpccFpuGuard.ResolveSwitch('', True, 0, TDpccFpuGuard.cEnabledByDefault);
  Assert.IsTrue(not mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Registry), 'DWORD 0 schaltet aus');
  mSwitch := TDpccFpuGuard.ResolveSwitch('0', False, 0, TDpccFpuGuard.cEnabledByDefault);
  Assert.IsTrue(not mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Environment),
    'DPCC_FPUGUARD=0 schaltet aus');
  mSwitch := TDpccFpuGuard.ResolveSwitch('x', False, 0, TDpccFpuGuard.cEnabledByDefault);
  Assert.IsTrue(mSwitch.Enabled and (mSwitch.Source = TDpccFpuSwitchSource.Preset) and mSwitch.EnvironmentIgnored,
    'ungültige Umgebungsvariable ohne Registry: Vorgabe an');
  Assert.AreEqual('Umgebungsvariable DPCC_FPUGUARD=1',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('1', True, 0, False), '1', 0));
  Assert.AreEqual('DWORD FpuGuard = 0',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('', True, 0, True), '', 0));
  Assert.AreEqual('Vorgabe dieses Stands',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('', False, 0, False), '', 0));
  Assert.AreEqual('Vorgabe dieses Stands',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('', False, 0, True), '', 0), 'Vorgabe an');
  Assert.AreEqual('DWORD FpuGuard = 1',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('', True, 1, False), '', 1), 'DWORD 1, Vorgabe aus');
  Assert.AreEqual('Umgebungsvariable DPCC_FPUGUARD=0',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('0', True, 1, True), '0', 1), 'Umgebung 0, Vorgabe an');
  Assert.AreEqual('Vorgabe dieses Stands; DPCC_FPUGUARD="an" übergangen (nur 0 oder 1)',
    TDpccFpuGuard.SwitchReason(TDpccFpuGuard.ResolveSwitch('an', False, 0, False), 'an', 0));
end;

procedure TDpccFpuGuardTests.ImageLayout;
{$IF Defined(MSWINDOWS) and Defined(CPUX86)}
var
  mContext: TContext;
{$IFEND}
begin
  Assert.AreEqual(112, Integer(SizeOf(TDpccFnsaveImage)), 'FNSAVE');
  Assert.AreEqual(512, Integer(SizeOf(TDpccFxsaveImage)), 'FXSAVE');
  Assert.AreEqual(24, Integer(NativeUInt(@PDpccFxsaveImage(nil).Mxcsr)), 'MXCSR an Versatz 24');
  Assert.AreEqual(32, Integer(NativeUInt(@PDpccFxsaveImage(nil).Registers)), 'ST(0) an Versatz 32');
  Assert.AreEqual(8, Integer(NativeUInt(@PDpccFxsaveImage(nil).ErrorOffset)), 'FIP an Versatz 8');
  Assert.AreEqual(6, Integer(NativeUInt(@PDpccFxsaveImage(nil).Opcode)), 'FOP an Versatz 6');
  Assert.AreEqual(28, Integer(NativeUInt(@PDpccFnsaveImage(nil).Registers)), 'RegisterArea an Versatz 28');
{$IF Defined(MSWINDOWS) and Defined(CPUX86)}
  Assert.AreEqual(Integer(SizeOf(TFloatingSaveArea)), Integer(SizeOf(TDpccFnsaveImage)), 'TFloatingSaveArea');
  Assert.AreEqual($1C, Integer(NativeUInt(@mContext.FloatSave) - NativeUInt(@mContext)), 'FloatSave an $1C');
  Assert.AreEqual($CC, Integer(NativeUInt(@mContext.ExtendedRegisters) - NativeUInt(@mContext)),
    'ExtendedRegisters an $CC');
{$IFEND}
end;

procedure TDpccFpuGuardTests.Texts;
var
  mFault: TDpccFpuFault;
  mStats: TDpccFpuGuardStats;
begin
  Assert.AreEqual('FISTTP m32', TDpccFpuGuard.OpcodeText($030C));
  Assert.AreEqual('FISTP m64', TDpccFpuGuard.OpcodeText($073C));
  Assert.AreEqual('FOP $6F9', TDpccFpuGuard.OpcodeText($06F9));
  Assert.AreEqual('clrjit.dll', TDpccFpuGuard.SiteText(TDpccFpuSite.ClrJit));
  Assert.AreEqual('anderswo', TDpccFpuGuard.SiteText(TDpccFpuSite.Other));
  Assert.AreEqual('STATUS_FLOAT_INVALID_OPERATION', TDpccFpuGuard.CodeText($C0000090));
  Assert.AreEqual('$C0000093', TDpccFpuGuard.CodeText($C0000093));
  mFault := DumpFault;
  Assert.AreEqual('Gleitkomma-Schutz hat eingegriffen (1 von höchstens 32): STATUS_FLOAT_INVALID_OPERATION in ' +
    'clrjit.dll+$54755, ausgelöst von clrjit.dll+$24F77 (FISTTP m32); Steuerwort $137A → $137F, Status $B9A1 → ' +
    '$0100, Stapel bereinigt (Pop nachgeholt); Thread 4812',
    TDpccFpuGuard.RepairLine(1, mFault, $54755, $24F77, $137F, $0100, True, 4812));
  Assert.AreEqual('Gleitkomma-Schutz an (Delphi 12; Umgebungsvariable DPCC_FPUGUARD=1), Handler eingebaut: ' +
    'clr.dll $732E0000 (+$7A2000), clrjit.dll noch nicht geladen; höchstens 32 Eingriffe je Sitzung',
    TDpccFpuGuard.InstallLine(True, 'Umgebungsvariable DPCC_FPUGUARD=1', $732E0000, $7A2000, 0, 0));
  Assert.AreEqual('Gleitkomma-Schutz aus (Delphi 12; Vorgabe dieses Stands), kein Handler: clr.dll noch nicht ' +
    'geladen, clrjit.dll $70000000 (+$1000); höchstens 32 Eingriffe je Sitzung',
    TDpccFpuGuard.InstallLine(False, 'Vorgabe dieses Stands', 0, 0, $70000000, $1000));
  // Mit der Vorgabe an (ohne Schalter) bzw. per DWORD FpuGuard = 0 aus.
  Assert.AreEqual('Gleitkomma-Schutz an (Delphi 12; Vorgabe dieses Stands), Handler eingebaut: clr.dll $732E0000 ' +
    '(+$7A2000), clrjit.dll $70000000 (+$1000); höchstens 32 Eingriffe je Sitzung',
    TDpccFpuGuard.InstallLine(True, 'Vorgabe dieses Stands', $732E0000, $7A2000, $70000000, $1000));
  Assert.AreEqual('Gleitkomma-Schutz aus (Delphi 12; DWORD FpuGuard = 0), kein Handler: clr.dll noch nicht ' +
    'geladen, clrjit.dll noch nicht geladen; höchstens 32 Eingriffe je Sitzung',
    TDpccFpuGuard.InstallLine(False, 'DWORD FpuGuard = 0', 0, 0, 0, 0));
  mStats := Default(TDpccFpuGuardStats);
  mStats.Repairs := 1;
  mStats.Foreign := 3;
  Assert.AreEqual('Gleitkomma-Schutz abgebaut: 1 Eingriff(e); ohne Eingriff: 3 fremder Ort, 0 verschachtelt, ' +
    '0 unpassend, 0 über der Grenze', TDpccFpuGuard.SummaryLine(mStats));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccFpuGuardTests);

end.
