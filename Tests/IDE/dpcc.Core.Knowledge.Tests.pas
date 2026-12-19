unit dpcc.Core.Knowledge.Tests;

// Wissensdienst, Stufe 1 (Plugin-Seite): Zeilenform des Vertrags, Antworten PENDING/NONE/READY, Zwischenspeicher,
// Wartegrenze 250 ms, Generation, Fehler ohne Ausnahme; Komponente anmelden, abmelden, über Supports finden,
// Namenskonflikt, Freigabe durch den Besitzer zuerst (wie Application beim Beenden der IDE), Schalter (Apply).

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Classes,
  System.SyncObjs,
  System.JSON,
  dpcc.Knowledge.Contract,
  dpcc.Core.Knowledge;

type
  [TestFixture]
  TDpccKnowledgeTests = class
  private
    FState: Integer;
    FAnswer: string;
    FQueries: Integer;
    FFail: Boolean;
    FGate: TEvent;
    FOwner: TComponent;
    /// <summary>Hooks mit Antwort FAnswer und Zustand FState; AThreaded: Arbeiter in eigenem Thread, der vor der
    /// Antwort auf FGate wartet; sonst sofort im Aufrufer.</summary>
    function Hooks(AThreaded: Boolean = False): TDpccKnowledgeHooks;
    /// <summary>Antwort im Format des Servers mit einer Unit je Eintrag "Unit:origin".</summary>
    class function ServerAnswer(AAvailable, AIndexing: Boolean; AGeneration: Int64;
      const AUnits: array of string): string; static;
  public
    /// <summary>Einmalige Zuteilungen beim ersten Gebrauch (JSON, Ereignis, Komponente, Anmeldung) vor der
    /// Leckprüfung der einzelnen Tests.</summary>
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LinesFormat;
    [Test]
    procedure OffGivesNone;
    [Test]
    procedure ReadyAnswerIsCached;
    /// <summary>Ohne Index: während des Aufbaus PENDING, sonst NONE.</summary>
    [Test]
    procedure NotReadyAnswers;
    [Test]
    procedure IndexingMarkerFirst;
    [Test]
    procedure FailureGivesNone;
    /// <summary>Auch mit großem AWaitMs höchstens DPCC_MAX_WAIT_MS; die späte Antwort kommt beim nächsten Aufruf.
    /// </summary>
    [Test]
    procedure WaitIsCapped;
    [Test]
    procedure NewServerGenerationDropsCache;
    [Test]
    procedure StateOffClearsCache;
    [Test]
    procedure EmptyNameGivesNone;
    [Test]
    procedure RegisterFindSupportsUnregister;
    /// <summary>Besitzer gibt die Komponente zuerst frei (Application vor der finalization): keine Doppelfreigabe.
    /// </summary>
    [Test]
    procedure OwnerFreesFirst;
    [Test]
    procedure NameTakenStartsNothing;
    [Test]
    procedure ApplySwitch;
  end;

implementation

uses
  System.Diagnostics;

{ TDpccKnowledgeTests }

procedure TDpccKnowledgeTests.Setup;
begin
  FState := DPCC_STATE_READY;
  FAnswer := ServerAnswer(True, False, 1, ['System.Classes:library']);
  FQueries := 0;
  FFail := False;
  FGate := TEvent.Create(nil, True, True, '');
  FOwner := TComponent.Create(nil);
end;

procedure TDpccKnowledgeTests.WarmUp;
var
  mKnowledge: IDpccKnowledge1;
  mResult: string;
begin
  Setup;
  try
    LinesFormat;
    IndexingMarkerFirst;
    Assert.IsTrue(TDpccKnowledgeRegistration.Start(FOwner, Hooks));
    Assert.IsTrue(Supports(FOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT), IDpccKnowledge1, mKnowledge));
    mKnowledge.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult);
    mKnowledge := nil;
  finally
    TearDown;
  end;
end;

procedure TDpccKnowledgeTests.TearDown;
begin
  FAnswer := '';
  TDpccKnowledgeRegistration.Stop;
  FOwner.Free;
  FGate.SetEvent;
  // Ein Arbeiter aus WaitIsCapped kann noch FGate halten: kurz Zeit lassen.
  Sleep(20);
  FreeAndNil(FGate);
end;

class function TDpccKnowledgeTests.ServerAnswer(AAvailable, AIndexing: Boolean; AGeneration: Int64;
  const AUnits: array of string): string;
const
  cBool: array[Boolean] of string = ('false', 'true');
var
  mUnit, mItems: string;
  mParts: TArray<string>;
begin
  mItems := '';
  for mUnit in AUnits do
  begin
    mParts := mUnit.Split([':']);
    if mItems <> '' then
    begin
      mItems := mItems + ',';
    end;
    mItems := mItems + '{"unit":"' + mParts[0] + '","origin":"' + mParts[1] +
      '","kind":"class","usage":3,"shortForm":false,"shortName":""}';
  end;
  Result := '{"available":' + cBool[AAvailable] + ',"indexing":' + cBool[AIndexing] + ',"generation":' +
    IntToStr(AGeneration) + ',"total":' + IntToStr(Length(AUnits)) + ',"units":[' + mItems + ']}';
end;

function TDpccKnowledgeTests.Hooks(AThreaded: Boolean): TDpccKnowledgeHooks;
var
  mSelf: TDpccKnowledgeTests;
  mGate: TEvent;
begin
  mSelf := Self;
  mGate := FGate;
  Result := Default(TDpccKnowledgeHooks);
  Result.State :=
    function: Integer
    begin
      Result := mSelf.FState;
    end;
  Result.Query :=
    function(const AFileName, AName: string; ATimeoutMs: Cardinal): TJSONValue
    var
      mAnswer: string;
    begin
      mAnswer := mSelf.FAnswer;
      if AThreaded then
      begin
        mGate.WaitFor(5000);
      end;
      TInterlocked.Increment(mSelf.FQueries);
      if mSelf.FFail then
      begin
        raise Exception.Create('Server weg');
      end;
      Result := TJSONObject.ParseJSONValue(mAnswer);
    end;
  if AThreaded then
  begin
    Result.Post :=
      function(const AProc: TProc): Boolean
      begin
        TThread.CreateAnonymousThread(AProc).Start;
        Result := True;
      end;
  end
  else
  begin
    Result.Post :=
      function(const AProc: TProc): Boolean
      begin
        AProc();
        Result := True;
      end;
  end;
end;

procedure TDpccKnowledgeTests.LinesFormat;
var
  mValue: TJSONValue;
  mAnswer: TDpccDeclaringAnswer;
begin
  mValue := TJSONObject.ParseJSONValue('{"available":true,"indexing":true,"generation":7,"units":[' +
    '{"unit":"Vcl.Graphics","origin":"library","kind":"class","usage":12,"shortForm":true,"shortName":"Graphics"},' +
    '{"unit":"Teile","origin":"searchPath","kind":"routine","usage":0,"shortForm":false,"shortName":""},' +
    '{"unit":"Fremd","origin":"ide","kind":"type","usage":1,"shortForm":false},' +
    '{"unit":"Eigen","origin":"project","kind":"const","usage":2,"shortForm":false}]}');
  try
    mAnswer := TDpccDeclaringAnswer.FromJson(mValue);
  finally
    mValue.Free;
  end;
  Assert.IsTrue(mAnswer.Available);
  Assert.IsTrue(mAnswer.Indexing);
  Assert.AreEqual<Int64>(7, mAnswer.Generation);
  Assert.AreEqual(
    '#indexing' + #13#10 +
    'Vcl.Graphics'#9'L'#9'class'#9'12'#9'1'#9'Graphics' + #13#10 +
    'Teile'#9'S'#9'routine'#9'0'#9'0'#9 + #13#10 +
    'Fremd'#9'I'#9'type'#9'1'#9'0'#9 + #13#10 +
    'Eigen'#9'P'#9'const'#9'2'#9'0'#9, mAnswer.Lines);
  Assert.AreEqual('', TDpccDeclaringAnswer.FromJson(nil).Lines, 'nil');
  Assert.IsFalse(TDpccDeclaringAnswer.FromJson(nil).Available);
end;

procedure TDpccKnowledgeTests.OffGivesNone;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
begin
  FState := DPCC_STATE_OFF;
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TStringList', 0, mResult));
    Assert.AreEqual('', mResult);
    Assert.AreEqual(0, FQueries, 'ohne Server keine Anfrage');
    Assert.AreEqual(DPCC_STATE_OFF, mCore.State);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.ReadyAnswerIsCached;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
begin
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TStringList', 0, mResult));
    Assert.AreEqual('System.Classes'#9'L'#9'class'#9'3'#9'0'#9, mResult);
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('c:\p\haupt.pas', 'tstringlist', 0, mResult));
    Assert.AreEqual(1, FQueries, 'zweiter Aufruf aus dem Zwischenspeicher');
    Assert.AreEqual(1, mCore.Count);
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TList', 0, mResult));
    Assert.AreEqual(2, FQueries, 'anderer Name, neue Anfrage');
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.NotReadyAnswers;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
begin
  FAnswer := ServerAnswer(False, True, 0, []);
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_PENDING, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual('', mResult);
    FAnswer := ServerAnswer(False, False, 0, []);
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TB', 0, mResult));
    Assert.AreEqual('', mResult);
    // Verfügbar, aber kein Treffer: READY mit leerer Liste.
    FAnswer := ServerAnswer(True, False, 1, []);
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TC', 0, mResult));
    Assert.AreEqual('', mResult);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.IndexingMarkerFirst;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
begin
  FAnswer := ServerAnswer(True, True, 1, ['Eigen:project', 'Vcl.Forms:library']);
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TForm', 0, mResult));
    Assert.AreEqual(DPCC_LINE_INDEXING + #13#10 + 'Eigen'#9'P'#9'class'#9'3'#9'0'#9 + #13#10 +
      'Vcl.Forms'#9'L'#9'class'#9'3'#9'0'#9, mResult);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.FailureGivesNone;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
  mLog: string;
  mHooks: TDpccKnowledgeHooks;
begin
  FFail := True;
  mLog := '';
  mHooks := Hooks;
  mHooks.Log :=
    procedure(AText: string)
    begin
      mLog := mLog + AText;
    end;
  mCore := TDpccKnowledgeCore.Create(mHooks);
  try
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual('', mResult);
    Assert.Contains(mLog, 'Server weg');
    // Innerhalb der Sperrfrist nicht neu fragen.
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual(1, FQueries);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.WaitIsCapped;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
  mWatch: TStopwatch;
  mOutcome: Integer;
begin
  FGate.ResetEvent;
  mCore := TDpccKnowledgeCore.Create(Hooks(True));
  try
    mWatch := TStopwatch.StartNew;
    Assert.AreEqual(DPCC_ANSWER_PENDING, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 10000, mResult));
    Assert.IsTrue(mWatch.ElapsedMilliseconds < 1500, 'Wartegrenze: ' + IntToStr(mWatch.ElapsedMilliseconds) + ' ms');
    Assert.IsTrue(mWatch.ElapsedMilliseconds >= DPCC_MAX_WAIT_MS - 50, 'gewartet: ' +
      IntToStr(mWatch.ElapsedMilliseconds) + ' ms');
    Assert.AreEqual(DPCC_ANSWER_PENDING, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult), 'ohne Warten');
    FGate.SetEvent;
    mWatch := TStopwatch.StartNew;
    repeat
      mOutcome := mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 250, mResult);
    until (mOutcome <> DPCC_ANSWER_PENDING) or (mWatch.ElapsedMilliseconds > 5000);
    Assert.AreEqual(DPCC_ANSWER_READY, mOutcome);
    Assert.AreEqual(1, FQueries, 'dieselbe Anfrage, keine zweite');
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.NewServerGenerationDropsCache;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
  mGeneration: Int64;
begin
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    mGeneration := mCore.Generation;
    FAnswer := ServerAnswer(True, False, 2, ['Neu:project']);
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TB', 0, mResult));
    Assert.IsTrue(mCore.Generation > mGeneration, 'neuer Stand des Index');
    Assert.AreEqual(1, mCore.Count, 'alte Antwort verworfen');
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual('Neu'#9'P'#9'class'#9'3'#9'0'#9, mResult);
    Assert.AreEqual(3, FQueries);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.StateOffClearsCache;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
  mGeneration: Int64;
begin
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    mGeneration := mCore.Generation;
    FState := DPCC_STATE_OFF;
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual(0, mCore.Count);
    FState := DPCC_STATE_INDEXING;
    Assert.AreEqual(DPCC_ANSWER_READY, mCore.DeclaringUnits('C:\P\Haupt.pas', 'TA', 0, mResult));
    Assert.AreEqual(2, FQueries, 'nach dem Neustart neu gefragt');
    Assert.IsTrue(mCore.Generation >= mGeneration + 2, 'zwei Wechsel des Zustands');
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.EmptyNameGivesNone;
var
  mCore: TDpccKnowledgeCore;
  mResult: string;
begin
  mCore := TDpccKnowledgeCore.Create(Hooks);
  try
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('C:\P\Haupt.pas', '  ', 0, mResult));
    Assert.AreEqual(DPCC_ANSWER_NONE, mCore.DeclaringUnits('', 'TA', 0, mResult));
    Assert.AreEqual(0, FQueries);
  finally
    mCore.Free;
  end;
end;

procedure TDpccKnowledgeTests.RegisterFindSupportsUnregister;
var
  mFound: TComponent;
  mKnowledge: IDpccKnowledge1;
  mResult: string;
begin
  Assert.IsTrue(TDpccKnowledgeRegistration.Start(FOwner, Hooks));
  Assert.IsFalse(TDpccKnowledgeRegistration.Start(FOwner, Hooks), 'nur eine');
  mFound := FOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT);
  Assert.IsNotNull(mFound);
  Assert.IsTrue(TDpccKnowledgeRegistration.Service = mFound);
  Assert.IsTrue(Supports(mFound, IDpccKnowledge1, mKnowledge));
  Assert.AreEqual(DPCC_KNOWLEDGE_CONTRACT, mKnowledge.ContractVersion);
  Assert.IsTrue(mKnowledge.Capabilities = (DPCC_CAP_DECLARING_UNITS or DPCC_CAP_SHORT_FORM));
  Assert.AreEqual(DPCC_STATE_READY, mKnowledge.State);
  Assert.AreEqual(DPCC_ANSWER_READY, mKnowledge.DeclaringUnits('C:\P\Haupt.pas', 'TStringList', 250, mResult));
  Assert.AreEqual('System.Classes'#9'L'#9'class'#9'3'#9'0'#9, mResult);
  mKnowledge := nil;
  TDpccKnowledgeRegistration.Stop;
  Assert.IsNull(FOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT));
  Assert.IsNull(TDpccKnowledgeRegistration.Service);
  TDpccKnowledgeRegistration.Stop;
  Assert.AreEqual(0, FOwner.ComponentCount);
end;

procedure TDpccKnowledgeTests.OwnerFreesFirst;
begin
  Assert.IsTrue(TDpccKnowledgeRegistration.Start(FOwner, Hooks));
  FreeAndNil(FOwner);
  Assert.IsNull(TDpccKnowledgeRegistration.Service, 'Destruktor setzt die Referenz zurück');
  TDpccKnowledgeRegistration.Stop;
  FOwner := TComponent.Create(nil);
  Assert.IsTrue(TDpccKnowledgeRegistration.Start(FOwner, Hooks), 'wieder anmeldbar');
end;

procedure TDpccKnowledgeTests.NameTakenStartsNothing;
var
  mOther: TComponent;
begin
  mOther := TComponent.Create(FOwner);
  mOther.Name := DPCC_KNOWLEDGE_COMPONENT;
  Assert.IsFalse(TDpccKnowledgeRegistration.Start(FOwner, Hooks));
  Assert.IsNull(TDpccKnowledgeRegistration.Service);
  Assert.AreEqual(1, FOwner.ComponentCount);
  Assert.IsTrue(mOther = FOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT));
  Assert.IsFalse(TDpccKnowledgeRegistration.Start(nil, Hooks), 'ohne Besitzer');
end;

procedure TDpccKnowledgeTests.ApplySwitch;
var
  mFirst: TDpccKnowledgeService;
begin
  Assert.IsFalse(TDpccKnowledgeRegistration.Apply(False, FOwner, Hooks));
  Assert.AreEqual(0, FOwner.ComponentCount);
  Assert.IsTrue(TDpccKnowledgeRegistration.Apply(True, FOwner, Hooks));
  mFirst := TDpccKnowledgeRegistration.Service;
  Assert.IsTrue(TDpccKnowledgeRegistration.Apply(True, FOwner, Hooks));
  Assert.IsTrue(mFirst = TDpccKnowledgeRegistration.Service, 'bleibt dieselbe');
  Assert.IsFalse(TDpccKnowledgeRegistration.Apply(False, FOwner, Hooks));
  Assert.IsNull(FOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccKnowledgeTests);

end.
