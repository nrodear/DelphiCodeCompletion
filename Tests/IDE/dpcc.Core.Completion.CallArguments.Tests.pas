unit dpcc.Core.Completion.CallArguments.Tests;

// Argumente vorbelegen (K2, Schritt 3), Aufrufweg im Plugin: TDpccServerCompletionProvider.CallArguments fragt
// dpcc/callArguments im Hintergrund und gibt den Platzhaltertext im Hauptthread an den Rückruf. Mit dem Testserver
// aus dpcc.Core.Lsp.Client.MethodNotFound.Tests (antwortet im Sendeaufruf): Text kommt an, leer bei reason, null und
// Fehler, keine Anfrage ohne data oder ohne angebotene Methode, nur die jüngste Anfrage zählt. Dazu einmal der echte
// Server im eigenen Prozess (Weg Liste → data → dpcc/callArguments).

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.Client.MethodNotFound.Tests;

type
  [TestFixture]
  TDpccCompletionArgumentsTests = class
  private
    FServer: TFakeLspServer;
    FSession: TLspSession;
    FProvider: TDpccServerCompletionProvider;
    FArguments: IDpccCompletionArguments;
    FCalls: Integer;
    FSnippet: string;
    FDeclarable: TArray<Integer>;
    /// <summary>Sitzung am Testserver mit ACapabilities ('' = initialize ohne capabilities) und Serverquelle.
    /// </summary>
    procedure Start(const ACapabilities: string);
    /// <summary>Rückruf, der FCalls zählt und FSnippet und FDeclarable setzt.</summary>
    function Callback: TDpccCallArgumentsCallback;
    /// <summary>Hauptthread-Einträge ausführen, bis FCalls ACalls erreicht; False nach 5 s.</summary>
    function WaitCalls(ACalls: Integer): Boolean;
  public
    /// <summary>Einmal-Belegungen (Threads, Hauptthread-Warteschlange, Server im Prozess) vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ReadsSnippetOfAnswer;
    /// <summary>Der Platzhaltertext kommt im Rückruf an, erst im Hauptthread; genau eine Anfrage.</summary>
    [Test]
    procedure SnippetArrivesInCallback;
    /// <summary>reason, null und ein Fehler des Servers ergeben ''; der Rückruf kommt trotzdem.</summary>
    [Test]
    procedure ReasonNullAndErrorGiveEmpty;
    /// <summary>Fehlt dpcc/callArguments in experimental.dpcc.requests: sofort '', keine Anfrage.</summary>
    [Test]
    procedure MethodNotOfferedAsksNothing;
    /// <summary>Ohne Capabilities lehnt der Server mit -32601 ab: '', danach keine Anfrage mehr.</summary>
    [Test]
    procedure RejectedMethodIsNotAskedAgain;
    /// <summary>Eintrag ohne ResolveData (oder mit kaputtem), ohne Datei, ohne Sitzung: sofort '', keine Anfrage.
    /// </summary>
    [Test]
    procedure ItemWithoutDataAsksNothing;
    /// <summary>Zwei Anfragen hintereinander: Nur die jüngere erreicht ihren Rückruf.</summary>
    [Test]
    procedure NewerRequestDropsOlder;
    /// <summary>declarable der Antwort (Platzhalter mit anlegbarem Parameternamen) kommt im Rückruf an; mit
    /// abgeschaltetem Schalter DeclareLocal nicht.</summary>
    [Test]
    procedure DeclarableArrivesUnlessSwitchedOff;
    /// <summary>Echter Server im eigenen Prozess: data aus textDocument/completion, Platzhalter für Laden.</summary>
    [Test]
    procedure RealServerFillsArguments;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.JSON,
  dpcc.Core.Completion.Internals.Async,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Adapters.InProcess;

const
  cTimeoutMs = 2000;
  cWaitMs = 5000;
  cFile = 'C:\P\Haupt.pas';
  cData = '{"file":"C:\\P\\Haupt.pas","line":3,"character":10}';
  cOffers = '{"completionProvider":{"resolveProvider":true},"experimental":{"dpcc":{"requests":' +
    '["dpcc/expressionCompletion","dpcc/callArguments"]}}}';
  cLacks = '{"completionProvider":{"resolveProvider":true},"experimental":{"dpcc":{"requests":' +
    '["dpcc/expressionCompletion"]}}}';

function Item(const AResolveData: string): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := 'Laden';
  Result.Kind := TDpccItemKind.Procedure_;
  Result.ResolveData := AResolveData;
end;

/// <summary>Bis kein Arbeiter einer Quelle mehr läuft (höchstens cWaitMs), dann die eingereihten Rückrufe ausführen.
/// </summary>
procedure Settle;
var
  mStart: UInt64;
begin
  mStart := TThread.GetTickCount64;
  while (TDpccAsyncCompletionProvider.RunningWorkers > 0) and (TThread.GetTickCount64 - mStart < cWaitMs) do
  begin
    CheckSynchronize(5);
  end;
  CheckSynchronize(0);
  CheckSynchronize(0);
end;

{ TDpccCompletionArgumentsTests }

procedure TDpccCompletionArgumentsTests.WarmUpFirstUse;
begin
  Setup;
  try
    SnippetArrivesInCallback;
  finally
    TearDown;
  end;
  try
    RealServerFillsArguments;
  except
    // Scheitert der Lauf, meldet das der Test selbst.
    on Exception do
      ;
  end;
end;

procedure TDpccCompletionArgumentsTests.Setup;
begin
  FServer := TFakeLspServer.Create;
  FSession := nil;
  FProvider := nil;
  FArguments := nil;
  FCalls := 0;
  FSnippet := 'ungesetzt';
  FDeclarable := nil;
end;

procedure TDpccCompletionArgumentsTests.TearDown;
begin
  if FProvider <> nil then
  begin
    FProvider.Shutdown;
    FProvider := nil;
    // Gibt die Quelle frei; Destroy wartet auf ihre Arbeiter.
    FArguments := nil;
  end;
  Settle;
  FreeAndNil(FSession);
  FreeAndNil(FServer);
  // Der Text aus dem Rückruf ist eine eigene Zeichenkette; sie lebte sonst über den Test hinaus (Leck-Monitor).
  FSnippet := '';
  FDeclarable := nil;
end;

procedure TDpccCompletionArgumentsTests.Start(const ACapabilities: string);
begin
  FServer.Capabilities := ACapabilities;
  FSession := TLspSession.Create(FServer.Client, cTimeoutMs);
  FSession.Initialize;
  FProvider := TDpccServerCompletionProvider.Create(
    function: TLspSession
    begin
      Result := FSession;
    end, cTimeoutMs);
  FArguments := FProvider;
end;

function TDpccCompletionArgumentsTests.Callback: TDpccCallArgumentsCallback;
begin
  Result :=
    procedure(const ASnippet: string; const ADeclarable: TArray<Integer>)
    begin
      Inc(FCalls);
      FSnippet := ASnippet;
      FDeclarable := ADeclarable;
    end;
end;

function TDpccCompletionArgumentsTests.WaitCalls(ACalls: Integer): Boolean;
var
  mStart: UInt64;
begin
  mStart := TThread.GetTickCount64;
  repeat
    CheckSynchronize(5);
    if FCalls >= ACalls then
    begin
      Exit(True);
    end;
  until TThread.GetTickCount64 - mStart > cWaitMs;
  Result := False;
end;

procedure TDpccCompletionArgumentsTests.ReadsSnippetOfAnswer;
const
  cAnswers: array[0..6] of string = ('{"snippet":"${1:Kunde}, ${2:Index}"}', '{"snippet":""}',
    '{"snippet":"","reason":"overloads"}', '{"snippet":"${1:x}","reason":"header"}', '{"snippet":3}', 'null', '[]');
  cSnippets: array[0..6] of string = ('${1:Kunde}, ${2:Index}', '', '', '', '', '', '');
var
  mIndex: Integer;
  mAnswer: TJSONValue;
begin
  for mIndex := Low(cAnswers) to High(cAnswers) do
  begin
    mAnswer := TJSONObject.ParseJSONValue(cAnswers[mIndex]);
    try
      Assert.AreEqual(cSnippets[mIndex], TDpccServerCompletionProvider.SnippetFromLsp(mAnswer), cAnswers[mIndex]);
    finally
      mAnswer.Free;
    end;
  end;
  Assert.AreEqual('', TDpccServerCompletionProvider.SnippetFromLsp(nil), 'ohne Antwort');
end;

procedure TDpccCompletionArgumentsTests.SnippetArrivesInCallback;
begin
  Start(cOffers);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, '{"snippet":"${1:Kunde}, ${2:Index}"}');
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'Anfrage gestellt');
  // Der Rückruf läuft erst über die Warteschlange des Hauptthreads.
  Assert.AreEqual(0, FCalls, 'Rückruf vor dem Hauptthread');
  Assert.IsTrue(WaitCalls(1), 'Rückruf kam nicht');
  Assert.AreEqual('${1:Kunde}, ${2:Index}', FSnippet);
  Assert.AreEqual(1, FServer.Sent(TLspSession.cCallArgumentsMethod));
  Settle;
  Assert.AreEqual(1, FCalls, 'genau ein Rückruf');
end;

procedure TDpccCompletionArgumentsTests.ReasonNullAndErrorGiveEmpty;
begin
  Start(cOffers);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, '{"snippet":"","reason":"overloads"}');
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'reason');
  Assert.IsTrue(WaitCalls(1), 'Rückruf bei reason');
  Assert.AreEqual('', FSnippet, 'reason');
  // Dokument beim Server nicht offen.
  FSnippet := 'ungesetzt';
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, 'null');
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'null');
  Assert.IsTrue(WaitCalls(2), 'Rückruf bei null');
  Assert.AreEqual('', FSnippet, 'null');
  // Fehler des Servers (nicht -32601): leer, die Methode bleibt angeboten.
  FSnippet := 'ungesetzt';
  FServer.Errors.Add(TLspSession.cCallArgumentsMethod, -32603);
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'Fehler');
  Assert.IsTrue(WaitCalls(3), 'Rückruf bei Fehler');
  Assert.AreEqual('', FSnippet, 'Fehler');
  Assert.AreEqual(3, FServer.Sent(TLspSession.cCallArgumentsMethod));
  Assert.IsTrue(FSession.Offers(TLspSession.cCallArgumentsMethod));
end;

procedure TDpccCompletionArgumentsTests.MethodNotOfferedAsksNothing;
begin
  Start(cLacks);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, '{"snippet":"${1:Kunde}"}');
  Assert.IsFalse(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'keine Anfrage');
  // Sofort, ohne Hauptthread-Warteschlange.
  Assert.AreEqual(1, FCalls);
  Assert.AreEqual('', FSnippet);
  Settle;
  Assert.AreEqual(1, FCalls, 'genau ein Rückruf');
  Assert.AreEqual(0, FServer.Sent(TLspSession.cCallArgumentsMethod));
end;

procedure TDpccCompletionArgumentsTests.RejectedMethodIsNotAskedAgain;
begin
  Start('');
  FServer.Errors.Add(TLspSession.cCallArgumentsMethod, TLspClient.cMethodNotFound);
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'erste Anfrage geht hinaus');
  Assert.IsTrue(WaitCalls(1), 'Rückruf kam nicht');
  Assert.AreEqual('', FSnippet);
  Assert.AreEqual(1, FServer.Sent(TLspSession.cCallArgumentsMethod));
  // Abgelehnt: ab jetzt sofort leer, ohne Anfrage.
  FSnippet := 'ungesetzt';
  Assert.IsFalse(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'zweite Anfrage');
  Assert.AreEqual(2, FCalls);
  Assert.AreEqual('', FSnippet);
  Assert.AreEqual(1, FServer.Sent(TLspSession.cCallArgumentsMethod));
end;

procedure TDpccCompletionArgumentsTests.ItemWithoutDataAsksNothing;
var
  mProvider: TDpccServerCompletionProvider;
  mArguments: IDpccCompletionArguments;
begin
  Start(cOffers);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, '{"snippet":"${1:Kunde}"}');
  Assert.IsFalse(FArguments.CallArguments(Item(''), cFile, 12, 5, Callback()), 'ohne ResolveData');
  Assert.AreEqual(1, FCalls);
  Assert.AreEqual('', FSnippet);
  FSnippet := 'ungesetzt';
  Assert.IsFalse(FArguments.CallArguments(Item('kein JSON'), cFile, 12, 5, Callback()), 'kaputtes ResolveData');
  Assert.AreEqual(2, FCalls);
  Assert.AreEqual('', FSnippet);
  FSnippet := 'ungesetzt';
  Assert.IsFalse(FArguments.CallArguments(Item(cData), '', 12, 5, Callback()), 'ohne Datei');
  Assert.AreEqual(3, FCalls);
  Assert.AreEqual('', FSnippet);
  // Ohne laufende Sitzung.
  mProvider := TDpccServerCompletionProvider.Create(
    function: TLspSession
    begin
      Result := nil;
    end);
  mArguments := mProvider;
  FSnippet := 'ungesetzt';
  Assert.IsFalse(mArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'ohne Sitzung');
  Assert.AreEqual(4, FCalls);
  Assert.AreEqual('', FSnippet);
  mArguments := nil;
  Settle;
  Assert.AreEqual(4, FCalls, 'kein weiterer Rückruf');
  Assert.AreEqual(0, FServer.Sent(TLspSession.cCallArgumentsMethod));
end;

procedure TDpccCompletionArgumentsTests.NewerRequestDropsOlder;
var
  mFirst, mSecond: Integer;
begin
  Start(cOffers);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, '{"snippet":"${1:Kunde}"}');
  mFirst := 0;
  mSecond := 0;
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5,
    procedure(const ASnippet: string; const ADeclarable: TArray<Integer>)
    begin
      Inc(mFirst);
    end), 'erste Anfrage');
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5,
    procedure(const ASnippet: string; const ADeclarable: TArray<Integer>)
    begin
      Inc(mSecond);
      FSnippet := ASnippet;
    end), 'zweite Anfrage');
  // Beide Arbeiter fertig und beide Einträge der Warteschlange ausgeführt.
  Settle;
  Assert.AreEqual(2, FServer.Sent(TLspSession.cCallArgumentsMethod));
  Assert.AreEqual(0, mFirst, 'überholte Antwort erreichte ihren Rückruf');
  Assert.AreEqual(1, mSecond);
  Assert.AreEqual('${1:Kunde}', FSnippet);
end;

procedure TDpccCompletionArgumentsTests.DeclarableArrivesUnlessSwitchedOff;
const
  cAnswer = '{"snippet":"${1:Year}, ${2:Monat}, ${3:Day}","declarable":[1,3]}';
var
  mAnswer: TJSONValue;
begin
  mAnswer := TJSONObject.ParseJSONValue('{"snippet":"x","declarable":[1,"zwei"]}');
  try
    Assert.AreEqual(0, Integer(Length(TDpccServerCompletionProvider.DeclarableFromLsp(mAnswer))), 'unlesbar');
  finally
    mAnswer.Free;
  end;
  Start(cOffers);
  FServer.Replies.AddOrSetValue(TLspSession.cCallArgumentsMethod, cAnswer);
  Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'Anfrage gestellt');
  Assert.IsTrue(WaitCalls(1), 'Rückruf kam nicht');
  Assert.AreEqual(2, Integer(Length(FDeclarable)), 'zwei Platzhalter');
  Assert.AreEqual(1, FDeclarable[0]);
  Assert.AreEqual(3, FDeclarable[1]);
  // Schalter aus: Die Anfrage bittet nicht darum, und declarable einer Antwort zählt nicht.
  TDpccServerCompletionProvider.DeclareLocalAllowed :=
    function: Boolean
    begin
      Result := False;
    end;
  try
    Assert.IsTrue(FArguments.CallArguments(Item(cData), cFile, 12, 5, Callback()), 'zweite Anfrage');
    Assert.IsTrue(WaitCalls(2), 'zweiter Rückruf kam nicht');
    Assert.AreEqual('${1:Year}, ${2:Monat}, ${3:Day}', FSnippet);
    Assert.AreEqual(0, Integer(Length(FDeclarable)), 'Schalter aus');
  finally
    TDpccServerCompletionProvider.DeclareLocalAllowed := nil;
  end;
end;

procedure TDpccCompletionArgumentsTests.RealServerFillsArguments;
const
  cText =
    'unit DpccCallArgumentsProbe;'#13#10 +            // 0
    'interface'#13#10 +                               // 1
    'implementation'#13#10 +                          // 2
    'type'#13#10 +                                    // 3
    '  TKunde = class'#13#10 +                        // 4
    '  end;'#13#10 +                                  // 5
    'procedure Laden(AKunde: TKunde; AIndex: Integer);'#13#10 + // 6
    'begin'#13#10 +                                   // 7
    'end;'#13#10 +                                    // 8
    'procedure Start;'#13#10 +                        // 9
    'var'#13#10 +                                     // 10
    '  Kunde: TKunde;'#13#10 +                        // 11
    '  Index: Integer;'#13#10 +                       // 12
    'begin'#13#10 +                                   // 13
    '  Lad'#13#10 +                                   // 14
    'end;'#13#10 +                                    // 15
    'end.';
  cLine = 14;
  cCharacter = 5;
  cServerTimeoutMs = 10000;
var
  mServer: TLspInProcessServer;
  mServerRef: IDpccLspServer;
  mSession: TLspSession;
  mProvider: TDpccServerCompletionProvider;
  mArguments: IDpccCompletionArguments;
  mFileName: string;
  mResponse: TJSONValue;
  mCandidate, mLaden: TDpccCompletionItem;
  mFound: Boolean;
begin
  mFileName := TPath.Combine(TPath.GetTempPath, 'DpccCallArgumentsProbe.pas');
  mServer := TLspInProcessServer.Create;
  mServerRef := mServer;
  try
    mSession := TLspSession.Create(mServerRef.Client, cServerTimeoutMs);
    try
      mSession.Initialize;
      mSession.Sync(mFileName, cText);
      mFound := False;
      mLaden := Default(TDpccCompletionItem);
      mResponse := mSession.Completion(mFileName, cLine, cCharacter, cServerTimeoutMs);
      try
        for mCandidate in TDpccServerCompletionProvider.ItemsFromLsp(mResponse) do
        begin
          if SameText(mCandidate.Name, 'Laden') and (mCandidate.ResolveData <> '') then
          begin
            mLaden := mCandidate;
            mFound := True;
            Break;
          end;
        end;
      finally
        mResponse.Free;
      end;
      Assert.IsTrue(mFound, 'Laden mit data fehlt in der Liste');
      mProvider := TDpccServerCompletionProvider.Create(
        function: TLspSession
        begin
          Result := mSession;
        end, cServerTimeoutMs);
      mArguments := mProvider;
      try
        FCalls := 0;
        FSnippet := 'ungesetzt';
        Assert.IsTrue(mArguments.CallArguments(mLaden, mFileName, cLine, cCharacter, Callback()), 'Anfrage gestellt');
        Assert.IsTrue(WaitCalls(1), 'Rückruf kam nicht');
        Assert.AreEqual('${1:Kunde}, ${2:Index}', FSnippet);
      finally
        // Vor dem Freigeben der Sitzung auf laufende Anfragen warten (Destroy der Quelle).
        mProvider.Shutdown;
        mArguments := nil;
        Settle;
      end;
      // Wie StopSessionNow im Plugin: Client schließen, Sitzung freigeben, dann den Server.
      mServerRef.Client.Close;
    finally
      mSession.Free;
    end;
  finally
    mServerRef := nil;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccCompletionArgumentsTests);

end.
