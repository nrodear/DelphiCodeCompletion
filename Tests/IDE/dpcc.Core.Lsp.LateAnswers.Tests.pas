unit dpcc.Core.Lsp.LateAnswers.Tests;

// Tests für kurz erwartete Antworten (dpcc.Core.Lsp.LateAnswers): Übergabe zwischen Hintergrund-Thread und
// Hauptthread (rechtzeitig, nachgereicht, mit echtem Thread), die Regeln für ein nachgereichtes Sprungziel (gleiches
// Wort statt gleicher Spalte, Alter bis zur Ankunft der Antwort, 10 s), die Ablage der Gründe aus dpcc/noTarget
// (Zuordnung zur Stelle, Verfall, Kette declaration → definition) und der Zwischenspeicher der Symbolhinweise (Wort,
// Textstand, Verfall, Größe). Frühstart: Anfragen von Liste, Parameterhilfe und Tooltip, die in den Start des
// eingebauten Servers fielen (TDpccStartRequest, TDpccLateStart): Stelle der Anfrage, „nachholen ja/nein“ mit allen
// Gründen und ihrer Rangfolge, Protokollzeilen.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccLateAnswersTests = class
  public
    /// <summary>Antwort vor dem Warten: Await sofort True, Complete meldet „nicht nachreichen“.</summary>
    [Test]
    procedure SlotAnswerInTime;
    /// <summary>Aufgegeben vor der Antwort: Await False, Complete meldet „nachreichen“; danach ist sie da.</summary>
    [Test]
    procedure SlotAnswerLate;
    /// <summary>Ein Thread antwortet innerhalb der Wartezeit.</summary>
    [Test]
    procedure SlotWaitsForThread;
    /// <summary>Gleiche Datei, Cursor unverändert, gleiche Generation, rechtzeitig: springen.</summary>
    [Test]
    procedure LateGotoJumps;
    /// <summary>Cursor an der Stelle der Anfrage (Strg+Klick) zählt wie unverändert; Groß-/Kleinschreibung der Datei
    /// zählt nicht.</summary>
    [Test]
    procedure LateGotoAcceptsCaretAtRequest;
    /// <summary>Kein Ziel, neuerer Sprungwunsch, zu alt, andere Datei, Cursor bewegt: verwerfen.</summary>
    [Test]
    procedure LateGotoRejects;
    /// <summary>Wartezeit 250 ms, Obergrenze und Zeitlimit 10 s.</summary>
    [Test]
    procedure LateGotoLimits;
    /// <summary>Cursor irgendwo im Bezeichner der Klickstelle oder der Ausgangsstelle (auch direkt dahinter):
    /// springen; im Nachbarwort oder in anderer Zeile: verwerfen.</summary>
    [Test]
    procedure LateGotoAcceptsSameWord;
    /// <summary>Das Alter zählt bis zur Ankunft im Hintergrund-Thread, nicht bis zur Zustellung im Hauptthread.
    /// </summary>
    [Test]
    procedure LateGotoAgeUntilArrival;
    /// <summary>Bezeichner an einer Stelle: darin, direkt dahinter, außerhalb.</summary>
    [Test]
    procedure WordRangeFindsIdentifier;
    /// <summary>Parameter von dpcc/noTarget: alle Felder, unbekannter oder fehlender Grund, fehlende Stelle.</summary>
    [Test]
    procedure NoTargetParsesParams;
    /// <summary>Abholen nur zur selben Stelle (Datei ohne Groß-/Kleinschreibung), einmalig; verfällt; höchstens
    /// AMaxEntries.</summary>
    [Test]
    procedure NoTargetStoreMatchesAndExpires;
    /// <summary>Kette declaration → definition: der aussagekräftigere Grund, Methode als Filter, Index-Hinweis aus
    /// beiden.</summary>
    [Test]
    procedure NoTargetChainTakesBetterReason;
    /// <summary>Jede Stelle im selben Wort ergibt denselben Schlüssel; außerhalb eines Worts die Stelle selbst.
    /// </summary>
    [Test]
    procedure HintKeyUsesWordStart;
    /// <summary>Gemerkt und wiedergefunden, auch ein leerer Hinweis; verfällt nach der Lebensdauer.</summary>
    [Test]
    procedure HintCacheStoresAndExpires;
    /// <summary>Anderer Textstand derselben Datei macht deren Einträge ungültig, andere Dateien bleiben.</summary>
    [Test]
    procedure HintCacheDropsChangedDocument;
    /// <summary>Höchstens AMaxEntries Einträge; der älteste fällt weg.</summary>
    [Test]
    procedure HintCacheEvictsOldest;
    /// <summary>Frühstart: Stelle einer gemerkten Anfrage je Art (Liste: Anfang des Worts vor dem Cursor,
    /// Parameterhilfe: Cursor, Tooltip: Anfang des Worts unter der Maus) samt Text davor; gemerkt ab der ersten.
    /// </summary>
    [Test]
    procedure StartRequestRemembersPlace;
    /// <summary>Frühstart, Liste: nachholen an derselben Stelle und nach Weitertippen im selben Wort; nach einem
    /// Auslösezeichen nur genau dort; nicht hinter dem Wort, davor oder in einem anderen Wort.</summary>
    [Test]
    procedure LateStartReplaysListInSameWord;
    /// <summary>Frühstart: jeder Grund gegen das Nachholen (Start fehlgeschlagen, nicht mehr zuständig, zu spät,
    /// andere Datei, andere Zeile, Text davor geändert, mit Esc geschlossen, anderes Popup, nichts gemerkt) und die
    /// Grenze des Alters (genau cMaxAgeMs zählt noch).</summary>
    [Test]
    procedure LateStartRejects;
    /// <summary>Frühstart: Rangfolge der Gründe (Start vor zuständig vor Alter vor Datei vor Zeile vor Text vor
    /// Cursor vor Esc bzw. Popup).</summary>
    [Test]
    procedure LateStartOrderOfReasons;
    /// <summary>Frühstart, Parameterhilfe: an oder hinter der Stelle nachholen, davor nicht.</summary>
    [Test]
    procedure LateStartParameterHelp;
    /// <summary>Frühstart, Tooltip: Die Maus steht noch auf demselben Wort (egal an welchem Zeichen), sonst nicht.
    /// </summary>
    [Test]
    procedure LateStartTooltip;
    /// <summary>Frühstart: Protokollzeile je Art und Ausgang, ohne Datei und Quelltext; jedes Urteil hat einen Text.
    /// </summary>
    [Test]
    procedure LateStartLogLines;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Core.Lsp.LateAnswers;

const
  cT0 = 1000000;
  cFile = 'C:\P\Werkzeug.pas';

function Origin: TDpccGotoOrigin;
begin
  Result := Default(TDpccGotoOrigin);
  Result.Generation := 7;
  Result.FileName := cFile;
  Result.CaretLine := 12;
  Result.CaretCharacter := 4;
  Result.AtLine := 14;
  Result.AtCharacter := 9;
  Result.StartedMs := cT0;
end;

function NowAt(ALine, ACharacter: Integer; AMs: UInt64): TDpccGotoNow;
begin
  Result := Default(TDpccGotoNow);
  Result.Generation := 7;
  Result.FileName := cFile;
  Result.CaretLine := ALine;
  Result.CaretCharacter := ACharacter;
  Result.NowMs := AMs;
end;

function TextAnswer(const AText: string): TDpccAnswer;
begin
  Result := Default(TDpccAnswer);
  Result.Found := True;
  Result.Text := AText;
end;

{ TDpccLateAnswersTests }

procedure TDpccLateAnswersTests.SlotAnswerInTime;
var
  mSlot: IDpccAnswerSlot;
begin
  mSlot := TDpccAnswerSlot.Create(cT0);
  Assert.IsFalse(mSlot.Done, 'noch offen');
  Assert.IsTrue(mSlot.Complete(TextAnswer('Hinweis')), 'Hauptthread holt selbst ab');
  Assert.IsTrue(mSlot.Await(0), 'schon da');
  Assert.AreEqual('Hinweis', mSlot.Answer.Text);
  Assert.IsTrue(mSlot.StartedMs = cT0, 'Beginn');
end;

procedure TDpccLateAnswersTests.SlotAnswerLate;
var
  mSlot: IDpccAnswerSlot;
begin
  mSlot := TDpccAnswerSlot.Create(cT0);
  Assert.IsFalse(mSlot.Await(1), 'kommt später');
  Assert.IsFalse(mSlot.Complete(TextAnswer('spät')), 'nachreichen');
  Assert.IsTrue(mSlot.Done, 'abgegeben');
  Assert.IsTrue(mSlot.Await(0), 'jetzt da');
  Assert.AreEqual('spät', mSlot.Answer.Text);
end;

procedure TDpccLateAnswersTests.SlotWaitsForThread;
var
  mSlot: IDpccAnswerSlot;
  mThread: TThread;
  mInTime: Boolean;
begin
  mSlot := TDpccAnswerSlot.Create(cT0);
  mInTime := False;
  mThread := TThread.CreateAnonymousThread(
    procedure
    begin
      TThread.Sleep(20);
      mInTime := mSlot.Complete(TextAnswer('aus dem Thread'));
    end);
  mThread.FreeOnTerminate := False;
  try
    mThread.Start;
    Assert.IsTrue(mSlot.Await(5000), 'innerhalb der Wartezeit');
    mThread.WaitFor;
    Assert.IsTrue(mInTime, 'nicht nachgereicht');
    Assert.AreEqual('aus dem Thread', mSlot.Answer.Text);
  finally
    mThread.Free;
  end;
end;

/// <summary>Urteil für Origin und ANow wie erwartet.</summary>
procedure CheckVerdict(AExpected: TDpccGotoVerdict; const ANow: TDpccGotoNow; AFound: Boolean; AMaxAgeMs: Cardinal;
  const AMessage: string);
begin
  Assert.AreEqual(Ord(AExpected), Ord(TDpccLateGoto.Verdict(Origin, ANow, AFound, AMaxAgeMs)),
    AMessage + ' (' + TDpccLateGoto.VerdictText(TDpccLateGoto.Verdict(Origin, ANow, AFound, AMaxAgeMs)) + ')');
end;

procedure TDpccLateAnswersTests.LateGotoJumps;
begin
  CheckVerdict(TDpccGotoVerdict.Jump, NowAt(12, 4, cT0 + 900), True, TDpccLateAnswers.cMaxAgeMs, 'rechtzeitig');
  // Genau an der Obergrenze gilt es noch.
  CheckVerdict(TDpccGotoVerdict.Jump, NowAt(12, 4, cT0 + 3000), True, 3000, 'an der Grenze');
end;

procedure TDpccLateAnswersTests.LateGotoAcceptsCaretAtRequest;
var
  mNow: TDpccGotoNow;
begin
  CheckVerdict(TDpccGotoVerdict.Jump, NowAt(14, 9, cT0 + 500), True, 3000, 'Cursor an der Klickstelle');
  mNow := NowAt(12, 4, cT0 + 500);
  mNow.FileName := 'c:\p\WERKZEUG.pas';
  CheckVerdict(TDpccGotoVerdict.Jump, mNow, True, 3000, 'Dateiname');
  // Dieselbe Datei mit Schrägstrichen: wie OnTarget (TTextUris.SamePath).
  mNow.FileName := 'C:/P/Werkzeug.pas';
  CheckVerdict(TDpccGotoVerdict.Jump, mNow, True, 3000, 'Schrägstriche');
end;

procedure TDpccLateAnswersTests.LateGotoRejects;
var
  mNow: TDpccGotoNow;
begin
  CheckVerdict(TDpccGotoVerdict.NoTarget, NowAt(12, 4, cT0 + 100), False, 3000, 'kein Ziel');
  mNow := NowAt(12, 4, cT0 + 100);
  mNow.Generation := 8;
  CheckVerdict(TDpccGotoVerdict.Superseded, mNow, True, 3000, 'neuerer Sprungwunsch');
  CheckVerdict(TDpccGotoVerdict.TooOld, NowAt(12, 4, cT0 + 3001), True, 3000, 'zu alt');
  mNow := NowAt(12, 4, cT0 + 100);
  mNow.FileName := 'C:\P\Andere.pas';
  CheckVerdict(TDpccGotoVerdict.OtherFile, mNow, True, 3000, 'andere Datei');
  mNow.FileName := '';
  CheckVerdict(TDpccGotoVerdict.OtherFile, mNow, True, 3000, 'keine Ansicht');
  CheckVerdict(TDpccGotoVerdict.CursorMoved, NowAt(12, 5, cT0 + 100), True, 3000, 'Zeichen');
  CheckVerdict(TDpccGotoVerdict.CursorMoved, NowAt(13, 4, cT0 + 100), True, 3000, 'Zeile');
  Assert.IsTrue(TDpccLateGoto.VerdictText(TDpccGotoVerdict.CursorMoved) <> '', 'Text fürs Protokoll');
end;

procedure TDpccLateAnswersTests.LateGotoLimits;
begin
  Assert.AreEqual(250, TDpccLateAnswers.cWaitMs, 'Hauptthread wartet höchstens 250 ms');
  Assert.AreEqual(10000, TDpccLateAnswers.cMaxAgeMs, 'Zeitlimit und Obergrenze 10 s');
end;

const
  /// <summary>Zeile der Klickstelle: "Werkzeug" von Zeichen 12 bis vor 20, "Name" von 21 bis vor 25.</summary>
  cClickLine = '  Result := Werkzeug.Name;';
  /// <summary>Zeile des Cursors beim Fragen: "Foo" von Zeichen 2 bis vor 5.</summary>
  cCaretLine = '  Foo := 1;';

/// <summary>Sprungwunsch mit Klick in "Werkzeug" (Zeile 14, Zeichen 15) und Cursor in "Foo" (Zeile 12, Zeichen 3),
/// samt Bezeichnern.</summary>
function WordOrigin: TDpccGotoOrigin;
begin
  Result := Origin;
  Result.AtLine := 14;
  Result.AtCharacter := 15;
  Result.CaretLine := 12;
  Result.CaretCharacter := 3;
  TDpccLateGoto.WordRange(cClickLine, Result.AtCharacter, Result.AtWordStart, Result.AtWordEnd);
  TDpccLateGoto.WordRange(cCaretLine, Result.CaretCharacter, Result.CaretWordStart, Result.CaretWordEnd);
end;

/// <summary>Urteil für WordOrigin bei Cursor ALine/ACharacter, rechtzeitig.</summary>
function WordVerdict(ALine, ACharacter: Integer): TDpccGotoVerdict;
begin
  Result := TDpccLateGoto.Verdict(WordOrigin, NowAt(ALine, ACharacter, cT0 + 100), True, TDpccLateAnswers.cMaxAgeMs);
end;

procedure TDpccLateAnswersTests.LateGotoAcceptsSameWord;
begin
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(WordVerdict(14, 12)), 'Anfang von Werkzeug');
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(WordVerdict(14, 17)), 'andere Spalte in Werkzeug');
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(WordVerdict(14, 20)), 'direkt hinter Werkzeug');
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(WordVerdict(12, 2)), 'im Wort des Cursors beim Fragen');
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(WordVerdict(12, 5)), 'direkt hinter Foo');
  Assert.AreEqual(Ord(TDpccGotoVerdict.CursorMoved), Ord(WordVerdict(14, 22)), 'im Nachbarwort Name');
  Assert.AreEqual(Ord(TDpccGotoVerdict.CursorMoved), Ord(WordVerdict(14, 11)), 'vor Werkzeug');
  Assert.AreEqual(Ord(TDpccGotoVerdict.CursorMoved), Ord(WordVerdict(12, 6)), 'hinter Foo');
  Assert.AreEqual(Ord(TDpccGotoVerdict.CursorMoved), Ord(WordVerdict(13, 15)), 'andere Zeile');
end;

procedure TDpccLateAnswersTests.LateGotoAgeUntilArrival;
var
  mNow: TDpccGotoNow;
begin
  // Der Eintrag im Hauptthread kam erst nach 60 s dran, die Antwort war aber nach 900 ms da.
  mNow := NowAt(12, 4, cT0 + 60000);
  mNow.ArrivedMs := cT0 + 900;
  Assert.IsTrue(TDpccLateGoto.AgeMs(Origin, mNow) = 900, 'Alter bis zur Ankunft');
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(TDpccLateGoto.Verdict(Origin, mNow, True,
    TDpccLateAnswers.cMaxAgeMs)), 'rechtzeitig angekommen');
  mNow.ArrivedMs := cT0 + 10000;
  Assert.AreEqual(Ord(TDpccGotoVerdict.Jump), Ord(TDpccLateGoto.Verdict(Origin, mNow, True,
    TDpccLateAnswers.cMaxAgeMs)), 'an der Grenze');
  mNow.ArrivedMs := cT0 + 10001;
  Assert.AreEqual(Ord(TDpccGotoVerdict.TooOld), Ord(TDpccLateGoto.Verdict(Origin, mNow, True,
    TDpccLateAnswers.cMaxAgeMs)), 'zu spät angekommen');
  // Ohne Ankunftszeit zählt die Zustellung; vor dem Klick (Uhr) nie negativ.
  mNow.ArrivedMs := 0;
  Assert.IsTrue(TDpccLateGoto.AgeMs(Origin, mNow) = 60000, 'ohne Ankunft');
  mNow.ArrivedMs := cT0 - 5;
  Assert.IsTrue(TDpccLateGoto.AgeMs(Origin, mNow) = 0, 'nie negativ');
end;

procedure TDpccLateAnswersTests.WordRangeFindsIdentifier;
var
  mStart, mEnd: Integer;
begin
  Assert.IsTrue(TDpccLateGoto.WordRange(cClickLine, 15, mStart, mEnd), 'in Werkzeug');
  Assert.AreEqual(12, mStart);
  Assert.AreEqual(20, mEnd);
  Assert.IsTrue(TDpccLateGoto.WordRange(cClickLine, 20, mStart, mEnd), 'direkt dahinter');
  Assert.AreEqual(12, mStart);
  Assert.AreEqual(20, mEnd);
  Assert.IsTrue(TDpccLateGoto.WordRange(cClickLine, 25, mStart, mEnd), 'hinter Name, vor dem Semikolon');
  Assert.AreEqual(21, mStart);
  Assert.AreEqual(25, mEnd);
  Assert.IsFalse(TDpccLateGoto.WordRange(cClickLine, 1, mStart, mEnd), 'Leerzeichen');
  Assert.AreEqual(1, mStart);
  Assert.AreEqual(1, mEnd);
  Assert.IsFalse(TDpccLateGoto.WordRange(cClickLine, 26, mStart, mEnd), 'hinter dem Semikolon');
  Assert.IsFalse(TDpccLateGoto.WordRange(cClickLine, -1, mStart, mEnd), 'vor der Zeile');
  Assert.IsFalse(TDpccLateGoto.WordRange('', 0, mStart, mEnd), 'leere Zeile');
end;

procedure TDpccLateAnswersTests.NoTargetParsesParams;
var
  mParams: TJSONValue;
  mNote: TDpccNoTargetNote;
begin
  mParams := TJSONObject.ParseJSONValue('{"method":"textDocument/declaration","uri":"file:///C:/P/Werkzeug.pas",' +
    '"line":3,"character":7,"reason":"noSource","name":"Vcl.Forms","indexing":true}');
  try
    Assert.IsTrue(TDpccNoTargetNote.Parse(mParams, mNote));
    Assert.AreEqual('file:///C:/P/Werkzeug.pas', mNote.FileName, 'URI; die Sitzung macht den Pfad daraus');
    Assert.AreEqual(3, mNote.Line);
    Assert.AreEqual(7, mNote.Character);
    Assert.AreEqual(Ord(TDpccNoTargetReason.NoSource), Ord(mNote.Target.Reason));
    Assert.AreEqual('Vcl.Forms', mNote.Target.Name);
    Assert.IsTrue(mNote.Target.Indexing);
    Assert.AreEqual('textDocument/declaration', mNote.Target.Method);
  finally
    mParams.Free;
  end;
  mParams := TJSONObject.ParseJSONValue('{"uri":"file:///C:/P/A.pas","line":0,"character":0,"reason":"neu"}');
  try
    Assert.IsTrue(TDpccNoTargetNote.Parse(mParams, mNote));
    Assert.AreEqual(Ord(TDpccNoTargetReason.Other), Ord(mNote.Target.Reason), 'unbekannter Grund');
    Assert.IsFalse(mNote.Target.Indexing, 'ohne indexing');
  finally
    mParams.Free;
  end;
  mParams := TJSONObject.ParseJSONValue('{"uri":"file:///C:/P/A.pas","line":0,"character":0}');
  try
    Assert.IsTrue(TDpccNoTargetNote.Parse(mParams, mNote));
    Assert.AreEqual(Ord(TDpccNoTargetReason.Other), Ord(mNote.Target.Reason), 'Benachrichtigung ohne Grund');
  finally
    mParams.Free;
  end;
  mParams := TJSONObject.ParseJSONValue('{"uri":"file:///C:/P/A.pas","character":0,"reason":"noDocument"}');
  try
    Assert.IsFalse(TDpccNoTargetNote.Parse(mParams, mNote), 'ohne Zeile');
  finally
    mParams.Free;
  end;
  Assert.IsFalse(TDpccNoTargetNote.Parse(nil, mNote), 'ohne Parameter');
  Assert.AreEqual(Ord(TDpccNoTargetReason.Unknown), Ord(TDpccNoTarget.ReasonOf('')));
  Assert.AreEqual(Ord(TDpccNoTargetReason.Unresolved), Ord(TDpccNoTarget.ReasonOf('UNRESOLVED')));
  Assert.AreEqual(Ord(TDpccNoTargetReason.InactiveBranch), Ord(TDpccNoTarget.ReasonOf('inactiveBranch')));
  Assert.AreEqual('unitNotFound', TDpccNoTarget.CodeOf(TDpccNoTargetReason.UnitNotFound));
end;

/// <summary>Abgelegter Grund an der Stelle.</summary>
function Note(const AFileName: string; ALine, ACharacter: Integer; const AMethod: string;
  AReason: TDpccNoTargetReason; const AName: string; AIndexing: Boolean): TDpccNoTargetNote;
begin
  Result := Default(TDpccNoTargetNote);
  Result.FileName := AFileName;
  Result.Line := ALine;
  Result.Character := ACharacter;
  Result.Target.Method := AMethod;
  Result.Target.Reason := AReason;
  Result.Target.Name := AName;
  Result.Target.Indexing := AIndexing;
end;

procedure TDpccLateAnswersTests.NoTargetStoreMatchesAndExpires;
var
  mStore: IDpccNoTargets;
  mTarget: TDpccNoTarget;
  mLine: Integer;
begin
  mStore := TDpccNoTargets.Create(3, 5000);
  mStore.Add(Note(cFile, 3, 7, '', TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  Assert.IsFalse(mStore.Take('', cFile, 3, 8, cT0 + 10, mTarget), 'anderes Zeichen');
  Assert.IsFalse(mStore.Take('', cFile, 4, 7, cT0 + 10, mTarget), 'andere Zeile');
  Assert.IsFalse(mStore.Take('', 'C:\P\Andere.pas', 3, 7, cT0 + 10, mTarget), 'andere Datei');
  Assert.AreEqual(Ord(TDpccNoTargetReason.Unknown), Ord(mTarget.Reason), 'ohne Treffer: unbekannt');
  Assert.IsTrue(mStore.Take('textDocument/declaration', 'c:\p\WERKZEUG.pas', 3, 7, cT0 + 10, mTarget),
    'Datei ohne Groß-/Kleinschreibung, Eintrag ohne Methode passt zu jeder');
  Assert.AreEqual('TFoo', mTarget.Name);
  Assert.IsFalse(mStore.Take('', cFile, 3, 7, cT0 + 20, mTarget), 'nur einmal');
  // Pfad in anderer Schreibweise (Schrägstriche, ".."): dieselbe Datei wie bei OnTarget (TTextUris.SamePath).
  mStore.Add(Note(cFile, 3, 7, '', TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  Assert.IsTrue(mStore.Take('', 'C:/P/Q/../Werkzeug.pas', 3, 7, cT0 + 10, mTarget), 'Pfad vereinheitlicht');
  mStore.Add(Note(cFile, 3, 7, '', TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  Assert.IsTrue(mStore.Take('', cFile, 3, 7, cT0 + 5000, mTarget), 'an der Grenze');
  mStore.Add(Note(cFile, 3, 7, '', TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  Assert.IsFalse(mStore.Take('', cFile, 3, 7, cT0 + 5001, mTarget), 'verfallen');
  Assert.AreEqual(0, mStore.Count, 'verfallene entfernt');
  for mLine := 0 to 3 do
  begin
    mStore.Add(Note(cFile, mLine, 0, '', TDpccNoTargetReason.NoIdentifier, '', False), cT0 + UInt64(mLine));
  end;
  Assert.AreEqual(3, mStore.Count, 'höchstens drei');
  Assert.IsFalse(mStore.Take('', cFile, 0, 0, cT0 + 10, mTarget), 'ältester weg');
  Assert.IsTrue(mStore.Take('', cFile, 3, 0, cT0 + 10, mTarget), 'neuester da');
end;

procedure TDpccLateAnswersTests.NoTargetChainTakesBetterReason;
const
  cDeclaration = 'textDocument/declaration';
  cDefinition = 'textDocument/definition';
var
  mStore: IDpccNoTargets;
  mTarget, mA, mB: TDpccNoTarget;
begin
  mStore := TDpccNoTargets.Create;
  mStore.Add(Note(cFile, 3, 7, cDeclaration, TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  mStore.Add(Note(cFile, 3, 7, cDefinition, TDpccNoTargetReason.NoSource, 'Vcl.Forms', True), cT0 + 1);
  Assert.IsTrue(mStore.Take('', cFile, 3, 7, cT0 + 10, mTarget), 'beide');
  Assert.AreEqual(Ord(TDpccNoTargetReason.NoSource), Ord(mTarget.Reason), 'aussagekräftiger');
  Assert.AreEqual('Vcl.Forms', mTarget.Name);
  Assert.IsTrue(mTarget.Indexing);
  Assert.AreEqual(0, mStore.Count, 'beide abgeholt');
  // Mit Methode nur der Grund dieser Anfrage; der andere bleibt liegen.
  mStore.Add(Note(cFile, 3, 7, cDeclaration, TDpccNoTargetReason.Unresolved, 'TFoo', False), cT0);
  mStore.Add(Note(cFile, 3, 7, cDefinition, TDpccNoTargetReason.NoSource, 'Vcl.Forms', True), cT0 + 1);
  Assert.IsTrue(mStore.Take(cDeclaration, cFile, 3, 7, cT0 + 10, mTarget));
  Assert.AreEqual(Ord(TDpccNoTargetReason.Unresolved), Ord(mTarget.Reason));
  Assert.AreEqual(cDeclaration, mTarget.Method);
  Assert.AreEqual(1, mStore.Count);
  // Rangfolge direkt.
  mA := Default(TDpccNoTarget);
  mB := Default(TDpccNoTarget);
  mB.Reason := TDpccNoTargetReason.NoIdentifier;
  Assert.AreEqual(Ord(TDpccNoTargetReason.NoIdentifier), Ord(TDpccNoTarget.Better(mA, mB).Reason),
    'vor unbekannt');
  mA.Reason := TDpccNoTargetReason.UnitNotFound;
  mB.Reason := TDpccNoTargetReason.Unresolved;
  Assert.AreEqual(Ord(TDpccNoTargetReason.UnitNotFound), Ord(TDpccNoTarget.Better(mA, mB).Reason),
    'Unit nicht gefunden vor nicht aufgelöst');
  mA.Reason := TDpccNoTargetReason.Other;
  mA.Name := 'erster';
  mB.Reason := TDpccNoTargetReason.Other;
  mB.Name := 'zweiter';
  Assert.AreEqual('erster', TDpccNoTarget.Better(mA, mB).Name, 'Gleichstand: der erste');
end;

procedure TDpccLateAnswersTests.HintKeyUsesWordStart;
const
  cLine = '  Result := Werkzeug.Name;';
var
  mHash: Integer;
  mFirst, mSecond, mOther: TDpccHintKey;
begin
  mHash := TDpccHintKey.HashOf('Text');
  // "Werkzeug" beginnt bei Zeichen 12 (0-basiert).
  mFirst := TDpccHintKey.Make(cFile, cLine, 3, 12, mHash);
  mSecond := TDpccHintKey.Make(cFile, cLine, 3, 17, mHash);
  Assert.AreEqual(12, mFirst.WordStart);
  Assert.IsTrue(mFirst.SameAs(mSecond), 'dasselbe Wort');
  mOther := TDpccHintKey.Make(cFile, cLine, 3, 21, mHash);
  Assert.AreEqual(21, mOther.WordStart, 'Name');
  Assert.IsFalse(mFirst.SameAs(mOther), 'anderes Wort');
  // Außerhalb eines Worts (Leerzeichen): die Stelle selbst.
  Assert.AreEqual(1, TDpccHintKey.Make(cFile, cLine, 3, 1, mHash).WordStart);
  Assert.IsFalse(mFirst.SameAs(TDpccHintKey.Make(cFile, cLine, 3, 12, TDpccHintKey.HashOf('Text2'))),
    'anderer Textstand');
  Assert.IsFalse(mFirst.SameAs(TDpccHintKey.Make(cFile, cLine, 4, 12, mHash)), 'andere Zeile');
  Assert.AreEqual(TDpccHintKey.HashOf('gleich'), TDpccHintKey.HashOf('gleich'));
end;

procedure TDpccLateAnswersTests.HintCacheStoresAndExpires;
var
  mCache: IDpccHintCache;
  mKey, mEmpty: TDpccHintKey;
  mText: string;
begin
  mCache := TDpccHintCache.Create(4, 5000);
  mKey := TDpccHintKey.Make(cFile, 'Werkzeug', 0, 3, 1);
  Assert.IsFalse(mCache.Lookup(mKey, cT0, mText), 'leer');
  mCache.Store(mKey, 'function Werkzeug: Integer', cT0);
  Assert.IsTrue(mCache.Lookup(TDpccHintKey.Make(cFile, 'Werkzeug', 0, 0, 1), cT0 + 100, mText), 'selbes Wort');
  Assert.AreEqual('function Werkzeug: Integer', mText);
  mEmpty := TDpccHintKey.Make(cFile, 'Werkzeug', 1, 0, 1);
  mCache.Store(mEmpty, '', cT0);
  Assert.IsTrue(mCache.Lookup(mEmpty, cT0 + 100, mText), 'leerer Hinweis zählt');
  Assert.AreEqual('', mText);
  Assert.IsTrue(mCache.Lookup(mKey, cT0 + 5000, mText), 'an der Grenze noch gültig');
  Assert.IsFalse(mCache.Lookup(mKey, cT0 + 5001, mText), 'verfallen');
  Assert.AreEqual(0, mCache.Count, 'verfallene Einträge entfernt');
end;

procedure TDpccLateAnswersTests.HintCacheDropsChangedDocument;
var
  mCache: IDpccHintCache;
  mText: string;
begin
  mCache := TDpccHintCache.Create(4, 5000);
  mCache.Store(TDpccHintKey.Make(cFile, 'Werkzeug', 0, 0, 1), 'alt', cT0);
  mCache.Store(TDpccHintKey.Make('C:\P\Andere.pas', 'Werkzeug', 0, 0, 5), 'andere', cT0);
  // Derselbe Schlüssel mit neuem Textstand: Der alte Eintrag der Datei fällt weg.
  Assert.IsFalse(mCache.Lookup(TDpccHintKey.Make(cFile, 'Werkzeug', 0, 0, 2), cT0 + 10, mText), 'geändert');
  Assert.AreEqual(1, mCache.Count, 'nur die andere Datei bleibt');
  Assert.IsTrue(mCache.Lookup(TDpccHintKey.Make('C:\P\Andere.pas', 'Werkzeug', 0, 0, 5), cT0 + 10, mText));
  Assert.AreEqual('andere', mText);
  mCache.Clear;
  Assert.AreEqual(0, mCache.Count);
end;

procedure TDpccLateAnswersTests.HintCacheEvictsOldest;
var
  mCache: IDpccHintCache;
  mLine: Integer;
  mText: string;
begin
  mCache := TDpccHintCache.Create(3, 5000);
  for mLine := 0 to 3 do
  begin
    mCache.Store(TDpccHintKey.Make(cFile, 'Werkzeug', mLine, 0, 1), IntToStr(mLine), cT0 + UInt64(mLine));
  end;
  Assert.AreEqual(3, mCache.Count);
  Assert.IsFalse(mCache.Lookup(TDpccHintKey.Make(cFile, 'Werkzeug', 0, 0, 1), cT0 + 10, mText), 'ältester weg');
  Assert.IsTrue(mCache.Lookup(TDpccHintKey.Make(cFile, 'Werkzeug', 3, 0, 1), cT0 + 10, mText));
  Assert.AreEqual('3', mText);
  // Erneut gemerkt ersetzt den Eintrag statt ihn zu verdoppeln.
  mCache.Store(TDpccHintKey.Make(cFile, 'Werkzeug', 3, 0, 1), 'neu', cT0 + 20);
  Assert.AreEqual(3, mCache.Count);
  Assert.IsTrue(mCache.Lookup(TDpccHintKey.Make(cFile, 'Werkzeug', 3, 0, 1), cT0 + 30, mText));
  Assert.AreEqual('neu', mText);
end;

const
  /// <summary>Zeile der Frühstart-Tests: „Liste“ ab 2, „.“ an 7, „Add“ ab 8, „(“ an 11, „Wert“ ab 12 (0-basiert).
  /// </summary>
  cStartLine = '  Liste.Add(Wert);';
  /// <summary>Zeile (1-basiert) der Anfrage in den Frühstart-Tests.</summary>
  cStartLineNo = 40;

/// <summary>Stand nach dem Start: cFile, Zeile cStartLineNo mit ALineText, Cursor bzw. Maus an ACharacter, AAgeMs
/// nach cT0.</summary>
function StartNow(const ALineText: string; ACharacter: Integer; AAgeMs: UInt64): TDpccStartNow;
begin
  Result := Default(TDpccStartNow);
  Result.FileName := cFile;
  Result.Line := cStartLineNo;
  Result.Character := ACharacter;
  Result.LineText := ALineText;
  Result.NowMs := cT0 + AAgeMs;
end;

/// <summary>Anfrage der Art AKind in cFile, Zeile cStartLineNo von cStartLine, an ACharacter, zur Zeit cT0.</summary>
function StartRequest(AKind: TDpccStartRequestKind; ACharacter: Integer): TDpccStartRequest;
begin
  Result := TDpccStartRequest.At(AKind, cFile, cStartLine, cStartLineNo, ACharacter, cT0);
end;

/// <summary>Urteil nach einem gelungenen Start mit der Frist cMaxAgeMs.</summary>
function StartVerdict(const ARequest: TDpccStartRequest; const ANow: TDpccStartNow): TDpccStartVerdict;
begin
  Result := TDpccLateStart.Verdict(ARequest, ANow, True, TDpccLateAnswers.cMaxAgeMs);
end;

procedure TDpccLateAnswersTests.StartRequestRemembersPlace;
var
  mRequest: TDpccStartRequest;
begin
  mRequest := Default(TDpccStartRequest);
  Assert.IsFalse(mRequest.Pending, 'nichts gemerkt');
  // Liste gleich hinter dem Punkt: Das Wort beginnt am Cursor.
  mRequest := StartRequest(TDpccStartRequestKind.List, 8);
  Assert.IsTrue(mRequest.Pending);
  Assert.AreEqual(Ord(TDpccStartRequestKind.List), Ord(mRequest.Kind));
  Assert.AreEqual(cFile, mRequest.FileName);
  Assert.AreEqual(cStartLineNo, mRequest.Line);
  Assert.AreEqual(8, mRequest.Character);
  Assert.AreEqual(8, mRequest.Anchor);
  Assert.AreEqual('  Liste.', mRequest.Head);
  Assert.IsFalse(mRequest.Exact);
  Assert.IsTrue(mRequest.StartedMs = cT0, 'Beginn der Anfrage');
  // Liste mitten im Wort (Strg+Leertaste nach „Ad“): Die Stelle ist der Anfang des Worts.
  mRequest := StartRequest(TDpccStartRequestKind.List, 10);
  Assert.AreEqual(10, mRequest.Character);
  Assert.AreEqual(8, mRequest.Anchor);
  Assert.AreEqual('  Liste.', mRequest.Head);
  // Liste am Zeilenanfang und hinter dem Zeilenende.
  Assert.AreEqual(0, StartRequest(TDpccStartRequestKind.List, 0).Anchor);
  Assert.AreEqual(Length(cStartLine), StartRequest(TDpccStartRequestKind.List, 99).Anchor, 'begrenzt');
  // Parameterhilfe hinter der Klammer: Die Stelle ist der Cursor.
  mRequest := StartRequest(TDpccStartRequestKind.ParameterHelp, 12);
  Assert.AreEqual(12, mRequest.Anchor);
  Assert.AreEqual('  Liste.Add(', mRequest.Head);
  // Tooltip: Jede Stelle im Wort unter der Maus ergibt denselben Anfang.
  mRequest := StartRequest(TDpccStartRequestKind.Tooltip, 10);
  Assert.AreEqual(8, mRequest.Anchor);
  Assert.AreEqual(8, mRequest.Character);
  Assert.AreEqual(8, StartRequest(TDpccStartRequestKind.Tooltip, 8).Anchor);
  Assert.AreEqual(2, StartRequest(TDpccStartRequestKind.Tooltip, 4).Anchor, 'Liste');
  // Zeit 0 zählt als 1: Die Anfrage gilt als gemerkt.
  mRequest := TDpccStartRequest.At(TDpccStartRequestKind.List, cFile, cStartLine, cStartLineNo, 8, 0);
  Assert.IsTrue(mRequest.Pending, 'Zeit 0');
end;

procedure TDpccLateAnswersTests.LateStartReplaysListInSameWord;
var
  mRequest: TDpccStartRequest;
begin
  // „.“ getippt, der Server startete noch: Die Zeile endet am Punkt.
  mRequest := TDpccStartRequest.At(TDpccStartRequestKind.List, cFile, '  Liste.', cStartLineNo, 8, cT0);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow('  Liste.', 8, 1500))),
    'Cursor unverändert');
  // Weitergetippt im selben Wort: nachholen (die Liste filtert dann nach dem neuen Präfix).
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow('  Liste.Ad', 10, 1500))),
    'weitergetippt');
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 11, 1500))),
    'am Ende des Worts');
  // Zurück im Wort bis zu seinem Anfang zählt auch.
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 8, 1500))),
    'am Anfang des Worts');
  // Hinter dem Wort („(“ getippt), vor der Stelle oder in einem anderen Wort der Zeile: nicht mehr.
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 12, 1500))),
    'hinter der Klammer');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 14, 1500))),
    'im nächsten Wort');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 5, 1500))),
    'vor der Stelle');
  // Groß-/Kleinschreibung des Pfads ist egal.
  mRequest.FileName := 'c:\p\WERKZEUG.PAS';
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow('  Liste.', 8, 1500))),
    'gleiche Datei, anders geschrieben');
  // Nach einem Auslösezeichen („(“, „[“): nur genau an der Stelle, nicht für ein danach getipptes Wort.
  mRequest := StartRequest(TDpccStartRequestKind.List, 12);
  mRequest.Exact := True;
  Assert.AreEqual(12, mRequest.Anchor);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 12, 1500))),
    'genau dort');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 14, 1500))),
    'danach getippt');
  mRequest.Exact := False;
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 14, 1500))),
    'ohne Auslösezeichen zählt das Wort');
end;

procedure TDpccLateAnswersTests.LateStartRejects;
var
  mRequest: TDpccStartRequest;
  mNow: TDpccStartNow;
begin
  mRequest := StartRequest(TDpccStartRequestKind.List, 8);
  mNow := StartNow(cStartLine, 8, 1500);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, mNow)), 'Ausgangslage');
  // Start fehlgeschlagen oder verworfen.
  Assert.AreEqual(Ord(TDpccStartVerdict.StartFailed), Ord(TDpccLateStart.Verdict(mRequest, mNow, False,
    TDpccLateAnswers.cMaxAgeMs)), 'Start fehlgeschlagen');
  // dpcc bedient die Datei nicht mehr (Hauptschalter aus, Sicherung).
  mNow.Obstacle := TDpccStartObstacle.NotHandled;
  Assert.AreEqual(Ord(TDpccStartVerdict.NotHandled), Ord(StartVerdict(mRequest, mNow)), 'nicht zuständig');
  // Alter: genau die Frist zählt noch, 1 ms mehr nicht.
  mNow := StartNow(cStartLine, 8, TDpccLateAnswers.cMaxAgeMs);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, mNow)), 'genau die Frist');
  mNow := StartNow(cStartLine, 8, TDpccLateAnswers.cMaxAgeMs + 1);
  Assert.AreEqual(Ord(TDpccStartVerdict.TooOld), Ord(StartVerdict(mRequest, mNow)), 'zu spät');
  Assert.AreEqual(Ord(TDpccStartVerdict.TooOld), Ord(TDpccLateStart.Verdict(mRequest, StartNow(cStartLine, 8, 600),
    True, 500)), 'kürzere Frist');
  Assert.IsTrue(TDpccLateStart.AgeMs(mRequest, cT0 + 600) = 600, 'Alter');
  Assert.IsTrue(TDpccLateStart.AgeMs(mRequest, cT0 - 5) = 0, 'nie negativ');
  // Andere Datei aktiv, keine Editoransicht.
  mNow := StartNow(cStartLine, 8, 1500);
  mNow.FileName := 'C:\P\Anderes.pas';
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherFile), Ord(StartVerdict(mRequest, mNow)), 'andere Datei');
  mNow.FileName := '';
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherFile), Ord(StartVerdict(mRequest, mNow)), 'keine Ansicht');
  // Andere Zeile.
  mNow := StartNow(cStartLine, 8, 1500);
  mNow.Line := cStartLineNo + 1;
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherLine), Ord(StartVerdict(mRequest, mNow)), 'andere Zeile');
  // Text vor der Stelle geändert (ein Zeichen entfernt bzw. eingefügt).
  Assert.AreEqual(Ord(TDpccStartVerdict.TextChanged), Ord(StartVerdict(mRequest, StartNow(' Liste.Add(Wert);', 7,
    1500))), 'Zeichen davor entfernt');
  Assert.AreEqual(Ord(TDpccStartVerdict.TextChanged), Ord(StartVerdict(mRequest, StartNow('  Listen.Add(Wert);', 9,
    1500))), 'Zeichen davor eingefügt');
  // Mit Esc geschlossen, andere Liste offen.
  mNow := StartNow(cStartLine, 8, 1500);
  mNow.Obstacle := TDpccStartObstacle.Dismissed;
  Assert.AreEqual(Ord(TDpccStartVerdict.Dismissed), Ord(StartVerdict(mRequest, mNow)), 'Esc');
  mNow.Obstacle := TDpccStartObstacle.OtherPopup;
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherPopup), Ord(StartVerdict(mRequest, mNow)), 'anderes Popup');
  // Nichts gemerkt: nie nachholen.
  Assert.AreNotEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(Default(TDpccStartRequest), StartNow(cStartLine,
    8, 0))), 'nichts gemerkt');
end;

procedure TDpccLateAnswersTests.LateStartOrderOfReasons;
var
  mRequest: TDpccStartRequest;
  mNow: TDpccStartNow;
begin
  mRequest := StartRequest(TDpccStartRequestKind.List, 8);
  // Alles spricht dagegen: zu spät, andere Datei, andere Zeile, anderer Text, Cursor woanders, nicht zuständig.
  mNow := StartNow('ganz anders', 3, TDpccLateAnswers.cMaxAgeMs + 1);
  mNow.FileName := 'C:\P\Anderes.pas';
  mNow.Line := cStartLineNo + 1;
  mNow.Obstacle := TDpccStartObstacle.NotHandled;
  Assert.AreEqual(Ord(TDpccStartVerdict.StartFailed), Ord(TDpccLateStart.Verdict(mRequest, mNow, False,
    TDpccLateAnswers.cMaxAgeMs)), 'Start zuerst');
  Assert.AreEqual(Ord(TDpccStartVerdict.NotHandled), Ord(StartVerdict(mRequest, mNow)), 'dann zuständig');
  mNow.Obstacle := TDpccStartObstacle.Dismissed;
  Assert.AreEqual(Ord(TDpccStartVerdict.TooOld), Ord(StartVerdict(mRequest, mNow)), 'dann Alter');
  mNow.NowMs := cT0 + 1500;
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherFile), Ord(StartVerdict(mRequest, mNow)), 'dann Datei');
  mNow.FileName := cFile;
  Assert.AreEqual(Ord(TDpccStartVerdict.OtherLine), Ord(StartVerdict(mRequest, mNow)), 'dann Zeile');
  mNow.Line := cStartLineNo;
  Assert.AreEqual(Ord(TDpccStartVerdict.TextChanged), Ord(StartVerdict(mRequest, mNow)), 'dann Text');
  mNow.LineText := cStartLine;
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, mNow)), 'dann Cursor');
  mNow.Character := 9;
  Assert.AreEqual(Ord(TDpccStartVerdict.Dismissed), Ord(StartVerdict(mRequest, mNow)), 'zuletzt Esc');
  mNow.Obstacle := TDpccStartObstacle.None;
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, mNow)), 'nichts hindert mehr');
end;

procedure TDpccLateAnswersTests.LateStartParameterHelp;
var
  mRequest: TDpccStartRequest;
begin
  // „(“ getippt, der Server startete noch.
  mRequest := TDpccStartRequest.At(TDpccStartRequestKind.ParameterHelp, cFile, '  Liste.Add(', cStartLineNo, 12, cT0);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow('  Liste.Add(', 12, 1500))),
    'Cursor unverändert');
  // Im Aufruf weitergetippt: nachholen; ob der Cursor noch im Aufruf steht, prüft das Öffnen des Hints selbst.
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow('  Liste.Add(Wert', 16, 1500))),
    'Argument getippt');
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 18, 1500))),
    'hinter der Zeile');
  // Vor der Klammer: nicht mehr.
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 11, 1500))),
    'vor der Klammer');
  // Die Klammer wieder entfernt: Der Text bis zur Stelle ist ein anderer.
  Assert.AreEqual(Ord(TDpccStartVerdict.TextChanged), Ord(StartVerdict(mRequest, StartNow('  Liste.Add', 11, 1500))),
    'Klammer entfernt');
  // Zu spät gilt für jede Art.
  Assert.AreEqual(Ord(TDpccStartVerdict.TooOld), Ord(StartVerdict(mRequest, StartNow('  Liste.Add(', 12,
    TDpccLateAnswers.cMaxAgeMs + 1))), 'zu spät');
end;

procedure TDpccLateAnswersTests.LateStartTooltip;
var
  mRequest: TDpccStartRequest;
begin
  // Die Maus verweilte auf „Add“ (irgendwo im Wort), der Server startete noch.
  mRequest := StartRequest(TDpccStartRequestKind.Tooltip, 9);
  Assert.AreEqual(8, mRequest.Anchor);
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 9, 1500))),
    'Maus unverändert');
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 8, 1500))),
    'am Anfang des Worts');
  Assert.AreEqual(Ord(TDpccStartVerdict.Replay), Ord(StartVerdict(mRequest, StartNow(cStartLine, 10, 1500))),
    'weiter hinten im Wort');
  // Auf einem anderen Wort, auf keinem Wort, nicht mehr über dem Editor (-1).
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 4, 1500))),
    'auf Liste');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 13, 1500))),
    'auf Wert');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, 0, 1500))),
    'auf keinem Wort');
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(cStartLine, -1, 1500))),
    'nicht über dem Editor');
  // Nicht über dem Editor, wie die IDE-Schicht es meldet: dieselbe Zeile, nur der Text bis zur Stelle, kein Zeichen.
  Assert.AreEqual(Ord(TDpccStartVerdict.CursorMoved), Ord(StartVerdict(mRequest, StartNow(mRequest.Head, -1, 1500))),
    'Maus fort');
  // Ein anderer Text in der Zeile unter der Maus.
  Assert.AreEqual(Ord(TDpccStartVerdict.TextChanged), Ord(StartVerdict(mRequest, StartNow('  Wert := 1;', 3, 1500))),
    'anderer Text');
end;

procedure TDpccLateAnswersTests.LateStartLogLines;
var
  mVerdict: TDpccStartVerdict;
  mKind: TDpccStartRequestKind;
  mLine: string;
begin
  Assert.AreEqual('Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage',
    TDpccLateStart.LogLine(TDpccStartRequestKind.List, TDpccStartVerdict.Replay, 1840));
  Assert.AreEqual('Parameterhilfe: Anfrage fiel in den Start des eingebauten Servers; nicht nachgeholt (Cursor ' +
    'bewegt, 2300 ms nach der Anfrage)', TDpccLateStart.LogLine(TDpccStartRequestKind.ParameterHelp,
    TDpccStartVerdict.CursorMoved, 2300));
  Assert.AreEqual('Tooltip: Anfrage fiel in den Start des eingebauten Servers; nicht nachgeholt (zu spät, 12000 ms ' +
    'nach der Anfrage)', TDpccLateStart.LogLine(TDpccStartRequestKind.Tooltip, TDpccStartVerdict.TooOld, 12000));
  Assert.AreEqual('Liste: Anfrage fiel in den Start des eingebauten Servers; nicht nachgeholt (Start ' +
    'fehlgeschlagen oder verworfen, 15000 ms nach der Anfrage)', TDpccLateStart.LogLine(TDpccStartRequestKind.List,
    TDpccStartVerdict.StartFailed, 15000));
  // Jede Art und jedes Urteil: eine Zeile mit eigenem Text, immer mit dem Hinweis auf den Start.
  for mKind := Low(TDpccStartRequestKind) to High(TDpccStartRequestKind) do
  begin
    Assert.AreNotEqual('', TDpccLateStart.KindText(mKind));
    for mVerdict := Low(TDpccStartVerdict) to High(TDpccStartVerdict) do
    begin
      Assert.AreNotEqual('', TDpccLateStart.VerdictText(mVerdict), IntToStr(Ord(mVerdict)));
      mLine := TDpccLateStart.LogLine(mKind, mVerdict, 100);
      Assert.IsTrue(mLine.StartsWith(TDpccLateStart.KindText(mKind) + ': Anfrage fiel in den Start des ' +
        'eingebauten Servers; '), mLine);
      Assert.IsTrue((mVerdict <> TDpccStartVerdict.Replay) = mLine.Contains('nicht nachgeholt'), mLine);
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccLateAnswersTests);

end.
