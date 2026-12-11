unit dpcc.Core.Editor.Navigation.Tests;

// Regeln für Strg+Klick und „Deklaration suchen“ (Auftrag NAV, dpcc.Core.Editor.Navigation):
// - Antwort an die IDE: immer True; Datei und Zeile nur mit Ziel. Vor NAV lieferte GotoDefinition False, wenn der
//   Server keine Sprungziele bot (schlanker Server) oder -32601 meldete; die IDE zeigte dann „Datei "" nicht
//   gefunden“ (gegen den alten Stand: NotOfferedIsSilent).
// - Auf der Deklaration selbst geht der Sprung zur Implementierung (OnTarget), die Stelle ist bei Strg+Klick die
//   unter der Maus (ChoosePosition).
// - Hinweis einmal je Sitzung, wenn dpcc der gewählte Anbieter ist.
// - Parameter-Hint: Überladung mit Strg+Alt+↑/↓; Alt+↑/↓ gehört der IDE (vor NAV schluckte der Hint Alt+↑/↓,
//   gegen den alten Stand: AltArrowsBelongToIde).
// - Tooltip: Strg lässt die Maus durch und schließt ihn, wenn sie über ihm steht.
// - Rückmeldung zu einem Sprung ohne Ziel: Meldungstexte je Grund aus dpcc/noTarget (mit Name, Zusatz zum Index),
//   gegen Fluten dieselbe Meldung nicht hintereinander, Zeile fürs dpcc.log ohne Pfad und mit gekennzeichneten
//   Namen.
// - Nachhelfen (TDpccAssistJump; Delphi 12, dpcc neben DelphiLSP): Strg+Linksklick auf ein Wort fragt dpcc im
//   Hintergrund; gesprungen wird nur, wenn die Antwort da ist, die Frist seit dem Loslassen der Maustaste um ist und
//   die IDE noch an der Klickstelle steht. IDE schon gesprungen, Ziel an der Klickstelle, neuerer Klick, Eingabe,
//   Einstellung aus oder dpcc als Manager: nichts.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccNavigationTests = class
  public
    [Test]
    procedure FoundAnswersFileAndLine;
    [Test]
    procedure NotFoundIsSilent;
    [Test]
    procedure NotOfferedIsSilent;
    [Test]
    procedure OnlyFailureIsReported;
    [Test]
    procedure OnTargetWithinSameName;
    [Test]
    procedure OnTargetOtherLineFileOrWord;
    /// <summary>Dieselbe Datei in anderer Schreibweise (Schrägstriche, "..", Laufwerk, Umlaute in anderer
    /// Groß-/Kleinschreibung) gilt als Klickstelle; ein anderer Ordner nicht. Vorher verglich OnTarget mit SameText,
    /// und der Sprung blieb auf der Deklaration stehen.</summary>
    [Test]
    procedure OnTargetComparesNormalizedPaths;
    /// <summary>FlowResult nennt „gleich der Ausgangsstelle“ auch, wenn der Server den Pfad anders schreibt.</summary>
    [Test]
    procedure FlowResultComparesNormalizedPaths;
    [Test]
    procedure CtrlClickTakesMousePosition;
    [Test]
    procedure NoticeOnlyOnce;
    [Test]
    procedure NoticeTextsNameMissingAndCtrlClick;
    [Test]
    procedure CtrlAltArrowsSwitchOverload;
    [Test]
    procedure AltArrowsBelongToIde;
    [Test]
    procedure SingleSignatureTakesNoKey;
    [Test]
    procedure TooltipPassesMouseWithCtrl;
    [Test]
    procedure CtrlClosesTooltipOnlyUnderMouse;
    /// <summary>Je Grund aus dpcc/noTarget der passende Text, mit Name; ohne Name die allgemeine Fassung.</summary>
    [Test]
    procedure NoTargetTextsNameTheReason;
    /// <summary>indexing = true: bei nicht aufgelöstem Namen bzw. fehlender Unit die Bitte um erneuten Klick, sonst
    /// der Zusatz „Der Index wird noch aufgebaut.“; ohne Benachrichtigung „Grund unbekannt“.</summary>
    [Test]
    procedure NoTargetTextsIndexingAndUnknown;
    /// <summary>Startet noch, Zeitlimit, Fehler beim Öffnen: Sekunden bzw. Dateiname im Text, beide Sprachen.
    /// </summary>
    [Test]
    procedure KindTextsCarryArguments;
    /// <summary>Dieselbe Meldung erscheint nicht zweimal hintereinander, eine andere schon; nach der Frist oder nach
    /// Reset wieder.</summary>
    [Test]
    procedure NoticeRepeatSuppressesSameText;
    /// <summary>Zeile fürs dpcc.log: Ausgang, Dauer, Datei ohne Pfad (gekennzeichnet), Zeile:Spalte, Maus/Cursor.
    /// </summary>
    [Test]
    procedure LogLineHasNoPathAndMarksNames;
    /// <summary>Nachhelfen: nur Strg+Linksklick (ohne Umschalt, Alt, Doppelklick) auf ein Wort.</summary>
    [Test]
    procedure AssistGateNeedsCtrlLeftClickOnWord;
    /// <summary>Nachhelfen: Einstellung aus, dpcc als Code-Insight-Manager (Delphi 13) oder Betriebsart Aus: nichts.
    /// </summary>
    [Test]
    procedure AssistGateOffForSettingManagerAndMode;
    /// <summary>Nachhelfen: Antwort da, Frist um, die IDE steht noch an der Klickstelle (oder der Cursor noch an
    /// seiner Ausgangsstelle): dpcc springt.</summary>
    [Test]
    procedure AssistJumpsWhenIdeStayed;
    /// <summary>Nachhelfen: Die IDE ist schon gesprungen (andere Datei aktiv, Cursor woanders, keine Ansicht): nichts,
    /// sofort und auch ohne Antwort.</summary>
    [Test]
    procedure AssistDoesNothingWhenIdeJumped;
    /// <summary>Nachhelfen: Eine Antwort vor Ablauf der Frist wartet; ebenso, solange die Maustaste gedrückt ist. Die
    /// Frist zählt ab dem Loslassen und liegt zwischen 250 und 400 ms.</summary>
    [Test]
    procedure AssistWaitsForGraceAfterRelease;
    /// <summary>Nachhelfen: Ohne Antwort warten, nach der Obergrenze verwerfen (zu spät).</summary>
    [Test]
    procedure AssistWaitsForAnswerUntilTooOld;
    /// <summary>Nachhelfen: Ein neuerer Klick (oder Sprungwunsch) lässt den älteren verfallen.</summary>
    [Test]
    procedure AssistNewerClickSupersedesOlder;
    /// <summary>Nachhelfen: Liegt das Ziel im Wort der Klickstelle (Deklaration), geschieht nichts; ein Ziel in
    /// derselben Zeile außerhalb des Worts ist ein Sprung.</summary>
    [Test]
    procedure AssistTargetAtClickDoesNothing;
    /// <summary>Nachhelfen: kein Ziel, gezogene Maus und geänderter Text führen nie zu einem Sprung.</summary>
    [Test]
    procedure AssistNoTargetDragAndEditNeverJump;
    /// <summary>Nachhelfen: Zeilen fürs Protokoll, Dateien ohne Pfad und gekennzeichnet.</summary>
    [Test]
    procedure AssistResultTextsForTheLog;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  dpcc.Text.LogMarks,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.Core.Localization.Language,
  dpcc.Core.Editor.Navigation;

/// <summary>Grund AReason mit Name AName.</summary>
function NoTarget(AReason: TDpccNoTargetReason; const AName: string; AIndexing: Boolean): TDpccNoTarget;
begin
  Result := Default(TDpccNoTarget);
  Result.Reason := AReason;
  Result.Name := AName;
  Result.Indexing := AIndexing;
end;

const
  cUp = $26;
  cDown = $28;
  cEscape = $1B;
  cKeyA = $41;

{ TDpccNavigationTests }

procedure TDpccNavigationTests.FoundAnswersFileAndLine;
var
  mAnswer: TDpccGotoAnswer;
begin
  mAnswer := TDpccGotoDefinition.Answer(TDpccGotoOutcome.Found, 'C:\P\Werkzeug.pas', 4);
  Assert.IsTrue(mAnswer.Result);
  Assert.AreEqual('C:\P\Werkzeug.pas', mAnswer.FileName);
  Assert.AreEqual(5, mAnswer.Line, 'Zeile 1-basiert für die IDE');
  Assert.IsFalse(mAnswer.Report);
  // Gefunden ohne Datei: still abbrechen.
  mAnswer := TDpccGotoDefinition.Answer(TDpccGotoOutcome.Found, '', 4);
  Assert.IsTrue(mAnswer.Result);
  Assert.AreEqual('', mAnswer.FileName);
  Assert.AreEqual(0, mAnswer.Line);
end;

procedure TDpccNavigationTests.NotFoundIsSilent;
var
  mOutcome: TDpccGotoOutcome;
  mAnswer: TDpccGotoAnswer;
begin
  // True mit leerem Dateinamen: Die IDE bricht still ab (ToolsAPI), keine Meldung „Datei "" nicht gefunden“.
  for mOutcome := Low(TDpccGotoOutcome) to High(TDpccGotoOutcome) do
  begin
    if mOutcome = TDpccGotoOutcome.Found then
    begin
      Continue;
    end;
    mAnswer := TDpccGotoDefinition.Answer(mOutcome, 'C:\P\Egal.pas', 3);
    Assert.IsTrue(mAnswer.Result, 'immer True');
    Assert.AreEqual('', mAnswer.FileName, 'ohne Datei');
    Assert.AreEqual(0, mAnswer.Line, 'ohne Zeile');
  end;
end;

procedure TDpccNavigationTests.NotOfferedIsSilent;
var
  mAnswer: TDpccGotoAnswer;
begin
  // Vor NAV: False („die IDE übernimmt“) – die IDE meldete dann einen Fehlschlag mit leerem Dateinamen.
  mAnswer := TDpccGotoDefinition.Answer(TDpccGotoOutcome.NotOffered, '', 0);
  Assert.IsTrue(mAnswer.Result);
  Assert.IsFalse(mAnswer.Report);
  mAnswer := TDpccGotoDefinition.Answer(TDpccGotoOutcome.TimedOut, '', 0);
  Assert.IsTrue(mAnswer.Result);
  Assert.IsFalse(mAnswer.Report, 'Zeitlimit ist erwartbar');
end;

procedure TDpccNavigationTests.OnlyFailureIsReported;
var
  mOutcome: TDpccGotoOutcome;
begin
  for mOutcome := Low(TDpccGotoOutcome) to High(TDpccGotoOutcome) do
  begin
    Assert.IsTrue((mOutcome = TDpccGotoOutcome.Failed) = TDpccGotoDefinition.Answer(mOutcome, '', 0).Report,
      'Meldung nur bei unerwartetem Fehler');
  end;
end;

procedure TDpccNavigationTests.OnTargetWithinSameName;
const
  cLine = '    procedure Bar;';
begin
  // Ziel beginnt bei Zeichen 14 ("Bar"); Stellen 14 bis 17 (hinter dem Namen) gehören dazu.
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\P\Haupt.pas', 5, 14, cLine, 'c:\p\haupt.pas', 5, 14), 'Anfang');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\P\Haupt.pas', 5, 16, cLine, 'C:\P\Haupt.pas', 5, 14), 'Mitte');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\P\Haupt.pas', 5, 17, cLine, 'C:\P\Haupt.pas', 5, 14), 'Ende');
end;

procedure TDpccNavigationTests.OnTargetOtherLineFileOrWord;
const
  cLine = '  Foo := Bar(Foo);';
begin
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('C:\P\A.pas', 3, 2, cLine, 'C:\P\B.pas', 3, 2), 'andere Datei');
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('C:\P\A.pas', 3, 2, cLine, 'C:\P\A.pas', 4, 2), 'andere Zeile');
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('C:\P\A.pas', 3, 9, cLine, 'C:\P\A.pas', 3, 2), 'anderes Wort');
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('C:\P\A.pas', 3, 1, cLine, 'C:\P\A.pas', 3, 2), 'vor dem Ziel');
end;

procedure TDpccNavigationTests.OnTargetComparesNormalizedPaths;
const
  cLine = '    procedure Bar;';
  // Wie der Server den Pfad liefert: Backslashes, ".." aufgelöst, Laufwerk klein.
  cServer = 'c:\Temp\Projekt\UGoto.pas';
begin
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\Temp\Projekt/Unter/../UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'gemischte Schrägstriche und ..');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:/Temp/Projekt/UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'nur Schrägstriche');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\Temp\Projekt\Unter\..\UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'Punkte im Pfad');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\Temp\.\Projekt\\UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    '"." und doppelter Trenner');
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('\\?\C:\Temp\Projekt\UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'Präfix für lange Pfade');
  // "Müller" gegen "MÜLLER": SameText kennt nur A bis Z.
  Assert.IsTrue(TDpccGotoDefinition.OnTarget('C:\M'#$00FC'ller\UGoto.pas', 5, 14, cLine, 'c:\M'#$00DC'LLER\ugoto.pas',
    5, 14), 'Groß/Klein außerhalb von ASCII');
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('C:\Temp\Projekt\Unter\UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'anderer Ordner');
  Assert.IsFalse(TDpccGotoDefinition.OnTarget('D:\Temp\Projekt\UGoto.pas', 5, 14, cLine, cServer, 5, 14),
    'anderes Laufwerk');
  // OnTargetWhy fällt dasselbe Urteil.
  Assert.IsTrue(TDpccGotoDefinition.OnTargetWhy('C:/Temp/Projekt/UGoto.pas', 5, 14, cLine, cServer, 5,
    14).StartsWith('ja ('), 'OnTargetWhy wie OnTarget');
  Assert.IsTrue(TDpccGotoDefinition.OnTargetWhy('C:\Temp\Projekt\Unter\UGoto.pas', 5, 14, cLine, cServer, 5,
    14).StartsWith('nein ('), 'OnTargetWhy anderer Ordner');
end;

procedure TDpccNavigationTests.FlowResultComparesNormalizedPaths;
var
  mAnswer: TDpccGotoAnswer;
begin
  mAnswer := TDpccGotoDefinition.Answer(TDpccGotoOutcome.Found, 'c:\temp\projekt\ugoto.pas', 5);
  Assert.IsTrue(TDpccGotoLog.FlowResult(TDpccGotoOutcome.Found, mAnswer, True, 'C:/Temp/Projekt/Unter/../UGoto.pas',
    6).EndsWith('gleich der Ausgangsstelle: ja (die IDE bleibt in derselben Zeile)'), 'gleiche Datei');
  Assert.IsTrue(TDpccGotoLog.FlowResult(TDpccGotoOutcome.Found, mAnswer, True, 'C:\Temp\Projekt\Unter\UGoto.pas',
    6).EndsWith('gleich der Ausgangsstelle: nein'), 'anderer Ordner');
end;

procedure TDpccNavigationTests.CtrlClickTakesMousePosition;
var
  mMouse, mCaret: TPoint;
begin
  mMouse := TPoint.Create(7, 12);
  mCaret := TPoint.Create(3, 40);
  Assert.AreEqual(7, TDpccGotoDefinition.ChoosePosition(True, True, mMouse, mCaret).X, 'Strg+Klick: Maus');
  Assert.AreEqual(12, TDpccGotoDefinition.ChoosePosition(True, True, mMouse, mCaret).Y);
  Assert.AreEqual(40, TDpccGotoDefinition.ChoosePosition(False, True, mMouse, mCaret).Y, 'ohne Strg: Cursor');
  Assert.AreEqual(40, TDpccGotoDefinition.ChoosePosition(True, False, mMouse, mCaret).Y, 'Maus neben dem Wort');
end;

procedure TDpccNavigationTests.NoticeOnlyOnce;
begin
  TDpccProviderNotice.Reset;
  try
    Assert.IsTrue(TDpccProviderNotice.Pending);
    Assert.IsTrue(TDpccProviderNotice.TakeFirst, 'erstes Mal');
    Assert.IsFalse(TDpccProviderNotice.Pending);
    Assert.IsFalse(TDpccProviderNotice.TakeFirst, 'zweites Mal');
    Assert.IsFalse(TDpccProviderNotice.TakeFirst, 'drittes Mal');
  finally
    TDpccProviderNotice.Reset;
  end;
end;

procedure TDpccNavigationTests.NoticeTextsNameMissingAndCtrlClick;
var
  mGerman, mEnglish: string;
begin
  mGerman := TDpccProviderNotice.Text(TDpccLanguage.German);
  mEnglish := TDpccProviderNotice.Text(TDpccLanguage.English);
  Assert.Contains(mGerman, 'Error Insight');
  Assert.Contains(mGerman, 'Strg+Klick');
  Assert.Contains(mGerman, 'DelphiLSP');
  Assert.Contains(mEnglish, 'Error Insight');
  Assert.Contains(mEnglish, 'Ctrl+click');
  Assert.Contains(mEnglish, 'DelphiLSP');
end;

procedure TDpccNavigationTests.CtrlAltArrowsSwitchOverload;
begin
  Assert.AreEqual(-1, TDpccOverloadKeys.Step(cUp, [ssCtrl, ssAlt], 3), 'Strg+Alt+↑: vorige');
  Assert.AreEqual(1, TDpccOverloadKeys.Step(cDown, [ssCtrl, ssAlt], 3), 'Strg+Alt+↓: nächste');
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cKeyA, [ssCtrl, ssAlt], 3), 'andere Taste');
  Assert.AreEqual('Strg+Alt+↑/↓', TDpccOverloadKeys.Caption(TDpccLanguage.German));
  Assert.AreEqual('Ctrl+Alt+↑/↓', TDpccOverloadKeys.Caption(TDpccLanguage.English));
end;

procedure TDpccNavigationTests.AltArrowsBelongToIde;
begin
  // Alt+↑ ist „Deklaration suchen“ der IDE; ohne Modifizierer bewegen die Pfeile den Caret.
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cUp, [ssAlt], 3), 'Alt+↑');
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cDown, [ssAlt], 3), 'Alt+↓');
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cUp, [], 3), '↑');
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cDown, [ssCtrl], 3), 'Strg+↓');
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cUp, [ssCtrl, ssAlt, ssShift], 3), 'Strg+Alt+Umschalt+↑');
end;

procedure TDpccNavigationTests.SingleSignatureTakesNoKey;
begin
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cUp, [ssCtrl, ssAlt], 1));
  Assert.AreEqual(0, TDpccOverloadKeys.Step(cDown, [ssCtrl, ssAlt], 0));
end;

procedure TDpccNavigationTests.TooltipPassesMouseWithCtrl;
begin
  Assert.IsTrue(TDpccTooltipMouse.PassThrough(True));
  Assert.IsFalse(TDpccTooltipMouse.PassThrough(False));
end;

procedure TDpccNavigationTests.CtrlClosesTooltipOnlyUnderMouse;
begin
  Assert.IsTrue(TDpccTooltipMouse.KeyCloses(TDpccTooltipMouse.cKeyControl, True), 'Strg über dem Tooltip');
  Assert.IsFalse(TDpccTooltipMouse.KeyCloses(TDpccTooltipMouse.cKeyControl, False), 'Strg über dem Wort');
  Assert.IsFalse(TDpccTooltipMouse.KeyCloses(TDpccTooltipMouse.cKeyShift, True), 'Umschalt');
  Assert.IsFalse(TDpccTooltipMouse.KeyCloses(TDpccTooltipMouse.cKeyMenu, True), 'Alt');
  Assert.IsTrue(TDpccTooltipMouse.KeyCloses(cEscape, False), 'Esc');
  Assert.IsTrue(TDpccTooltipMouse.KeyCloses(cKeyA, False), 'Buchstabe');
end;

procedure TDpccNavigationTests.NoTargetTextsNameTheReason;
var
  mText: string;
begin
  mText := TDpccGotoNotice.ForNoTarget(TDpccLanguage.German, NoTarget(TDpccNoTargetReason.NoSource, 'Vcl.Forms',
    False));
  Assert.AreEqual('Kein Sprungziel: Unit Vcl.Forms liegt nur als Package vor (kein Quelltext). Quellordner unter ' +
    'Tools › Optionen › Drittanbieter › Code Completion - dpcc › Zusätzliche Quellordner eintragen.', mText);
  mText := TDpccGotoNotice.ForNoTarget(TDpccLanguage.English, NoTarget(TDpccNoTargetReason.NoSource, 'Vcl.Forms',
    False));
  Assert.Contains(mText, 'Vcl.Forms');
  Assert.Contains(mText, 'Additional source folders');
  Assert.AreEqual('Kein Sprungziel: Unit Werkzeuge nicht gefunden.', TDpccGotoNotice.ForNoTarget(
    TDpccLanguage.German, NoTarget(TDpccNoTargetReason.UnitNotFound, 'Werkzeuge', False)));
  Assert.AreEqual('Kein Sprungziel: „TFoo“ nicht aufgelöst.', TDpccGotoNotice.ForNoTarget(TDpccLanguage.German,
    NoTarget(TDpccNoTargetReason.Unresolved, 'TFoo', False)));
  // Ohne Name: die allgemeine Fassung, kein leeres „Unit  nicht gefunden“.
  Assert.AreEqual('Kein Sprungziel: Unit nicht gefunden.', TDpccGotoNotice.ForNoTarget(TDpccLanguage.German,
    NoTarget(TDpccNoTargetReason.UnitNotFound, '', False)));
  Assert.Contains(TDpccGotoNotice.ForNoTarget(TDpccLanguage.German, NoTarget(TDpccNoTargetReason.InactiveBranch, '',
    False)), '{$IFDEF');
  Assert.Contains(TDpccGotoNotice.ForNoTarget(TDpccLanguage.German, NoTarget(TDpccNoTargetReason.NoIdentifier, '',
    False)), 'kein Bezeichner');
end;

procedure TDpccNavigationTests.NoTargetTextsIndexingAndUnknown;
begin
  // Nicht aufgelöst bzw. Unit nicht gefunden während des Indexaufbaus: Bitte um erneuten Klick (Nutzer, 26.11.2026).
  Assert.AreEqual('Kein Sprung: Der Index wird noch aufgebaut. Bitte gleich erneut klicken.',
    TDpccGotoNotice.ForNoTarget(TDpccLanguage.German, NoTarget(TDpccNoTargetReason.Unresolved, 'TFoo', True)));
  Assert.AreEqual('No jump: the index is still being built. Please click again in a moment.',
    TDpccGotoNotice.ForNoTarget(TDpccLanguage.English, NoTarget(TDpccNoTargetReason.UnitNotFound, 'X', True)));
  // Andere Gründe behalten ihren Text, mit dem Zusatz zum Index.
  Assert.AreEqual('Kein Sprungziel: An dieser Stelle steht kein Bezeichner. Der Index wird noch aufgebaut.',
    TDpccGotoNotice.ForNoTarget(TDpccLanguage.German, NoTarget(TDpccNoTargetReason.NoIdentifier, '', True)));
  Assert.AreEqual('No jump target: “TFoo” could not be resolved.',
    TDpccGotoNotice.ForNoTarget(TDpccLanguage.English, NoTarget(TDpccNoTargetReason.Unresolved, 'TFoo', False)));
  Assert.AreEqual('Kein Sprungziel gefunden (Grund unbekannt).', TDpccGotoNotice.ForNoTarget(TDpccLanguage.German,
    NoTarget(TDpccNoTargetReason.Unknown, '', False)));
  Assert.AreEqual('Kein Sprungziel gefunden.', TDpccGotoNotice.ForNoTarget(TDpccLanguage.German,
    NoTarget(TDpccNoTargetReason.Other, '', False)));
end;

procedure TDpccNavigationTests.KindTextsCarryArguments;
begin
  Assert.AreEqual('dpcc startet noch; der Sprung folgt, sobald dpcc bereit ist (höchstens 10 s nach dem Klick).',
    TDpccGotoNotice.ForKind(TDpccLanguage.German, TDpccGotoNoticeKind.Starting, '', 10, False));
  Assert.AreEqual('Kein Sprung: keine Antwort von dpcc binnen 10 s.', TDpccGotoNotice.ForKind(TDpccLanguage.German,
    TDpccGotoNoticeKind.TimedOut, '', 10, False));
  Assert.AreEqual('No jump: no answer from dpcc within 10 s. The index is still being built.',
    TDpccGotoNotice.ForKind(TDpccLanguage.English, TDpccGotoNoticeKind.TimedOut, '', 10, True));
  Assert.AreEqual('Kein Sprung: Werkzeug.pas ließ sich nicht öffnen.', TDpccGotoNotice.ForKind(TDpccLanguage.German,
    TDpccGotoNoticeKind.OpenFailed, 'Werkzeug.pas', 0, False));
  Assert.Contains(TDpccGotoNotice.ForKind(TDpccLanguage.English, TDpccGotoNoticeKind.NotRunning, '', 0, False),
    'not running');
end;

procedure TDpccNavigationTests.NoticeRepeatSuppressesSameText;
const
  cT0 = 1000000;
var
  mRepeat: TDpccNoticeRepeat;
begin
  mRepeat := Default(TDpccNoticeRepeat);
  Assert.IsTrue(mRepeat.Take('A', cT0), 'erstes Mal');
  Assert.IsFalse(mRepeat.Take('A', cT0 + 1000), 'gleich, gleich danach');
  Assert.IsTrue(mRepeat.Take('B', cT0 + 2000), 'andere Meldung');
  Assert.IsTrue(mRepeat.Take('A', cT0 + 3000), 'wieder A nach B');
  Assert.IsTrue(mRepeat.Take('A', cT0 + 3000 + TDpccNoticeRepeat.cRepeatMs + 1), 'nach der Frist');
  mRepeat.Reset;
  Assert.IsTrue(mRepeat.Take('A', cT0 + 3000 + TDpccNoticeRepeat.cRepeatMs + 2), 'nach einem gelungenen Sprung');
  Assert.IsFalse(mRepeat.Take('', cT0 + 90000), 'leer nie');
end;

procedure TDpccNavigationTests.LogLineHasNoPathAndMarksNames;
var
  mLine: string;
begin
  mLine := TDpccGotoLog.Line(TDpccGotoLog.NoTargetOutcome(NoTarget(TDpccNoTargetReason.NoSource, 'Vcl.Forms', True)),
    87, 'C:\Projekte\Geheim\Werkzeug.pas', 12, 4, True);
  Assert.IsTrue(TLogMarks.HasMarks(mLine), 'Datei und Name gekennzeichnet');
  Assert.AreEqual('Gehe zu Definition: kein Ziel (noSource: Vcl.Forms, Index im Aufbau) nach 87 ms, Werkzeug.pas ' +
    '12:5 (Maus)', TLogMarks.Plain(mLine));
  Assert.IsFalse(mLine.Contains('Geheim'), 'ohne Pfad');
  Assert.AreEqual('Gehe zu Definition: kein Ziel (Grund unbekannt) nach 0 ms, - 0:1 (Cursor)',
    TLogMarks.Plain(TDpccGotoLog.Line(TDpccGotoLog.NoTargetOutcome(NoTarget(TDpccNoTargetReason.Unknown, '', False)),
    0, '', 0, 0, False)));
end;

const
  /// <summary>Drücken der Maustaste im Beispiel (Uhr der Tests) und ihr Loslassen 90 ms später.</summary>
  cAssistClickMs = 500000;
  cAssistReleaseMs = cAssistClickMs + 90;
  cAssistMaxAgeMs = 10000;
  cAssistFile = 'C:\P\Vcl.ComCtrls.pas';
  cAssistTarget = 'C:\Delphi\source\rtl\common\System.UITypes.pas';

/// <summary>Strg+Klick auf „UITypes“ in „  dowFriday = System.UITypes.TCalDayOfWeek.dowFriday;“ (Zeile 35, Zeichen
/// 21 bis 28), der Cursor stand in Zeile 10 im Wort 2 bis 6. Die Antwort (System.UITypes.pas 1:1) kam nach 40 ms, die
/// Maustaste ist seit cAssistReleaseMs los.</summary>
function AssistClick: TDpccAssistState;
begin
  Result := Default(TDpccAssistState);
  Result.Origin.Generation := 7;
  Result.Origin.FileName := cAssistFile;
  Result.Origin.CaretLine := 10;
  Result.Origin.CaretCharacter := 4;
  Result.Origin.CaretWordStart := 2;
  Result.Origin.CaretWordEnd := 6;
  Result.Origin.AtLine := 35;
  Result.Origin.AtCharacter := 24;
  Result.Origin.AtWordStart := 21;
  Result.Origin.AtWordEnd := 28;
  Result.Origin.AtMouse := True;
  Result.Origin.StartedMs := cAssistClickMs;
  Result.ReleasedMs := cAssistReleaseMs;
  Result.Answered := True;
  Result.Found := True;
  Result.TargetFile := cAssistTarget;
  Result.TargetLine := 0;
  Result.TargetCharacter := 0;
end;

/// <summary>Zustand zur Zeit ANowMs: dieselbe Datei aktiv, der Cursor an der Klickstelle, kein neuerer Wunsch.
/// </summary>
function AssistNow(ANowMs: UInt64): TDpccGotoNow;
begin
  Result := Default(TDpccGotoNow);
  Result.Generation := 7;
  Result.FileName := cAssistFile;
  Result.CaretLine := 35;
  Result.CaretCharacter := 24;
  Result.NowMs := ANowMs;
  Result.ArrivedMs := cAssistClickMs + 40;
end;

/// <summary>Urteil mit der Frist und der Obergrenze der Tests.</summary>
function AssistVerdict(const AState: TDpccAssistState; const ANow: TDpccGotoNow): TDpccAssistVerdict;
begin
  Result := TDpccAssistJump.Verdict(AState, ANow, TDpccAssistJump.cGraceMs, cAssistMaxAgeMs);
end;

procedure TDpccNavigationTests.AssistGateNeedsCtrlLeftClickOnWord;
begin
  Assert.AreEqual(Ord(TDpccAssistGate.Go), Ord(TDpccAssistJump.Gate(True, False, True, True, [ssCtrl, ssLeft],
    True)), 'Strg+Linksklick auf ein Wort');
  Assert.AreEqual(Ord(TDpccAssistGate.Go), Ord(TDpccAssistJump.Gate(True, False, True, True, [ssCtrl], True)),
    'ohne ssLeft im Zustand');
  Assert.AreEqual(Ord(TDpccAssistGate.NotCtrlLeft), Ord(TDpccAssistJump.Gate(True, False, True, True, [ssLeft],
    True)), 'ohne Strg');
  Assert.AreEqual(Ord(TDpccAssistGate.NotCtrlLeft), Ord(TDpccAssistJump.Gate(True, False, True, False,
    [ssCtrl, ssRight], True)), 'rechte Maustaste');
  Assert.AreEqual(Ord(TDpccAssistGate.NotCtrlLeft), Ord(TDpccAssistJump.Gate(True, False, True, True,
    [ssCtrl, ssShift, ssLeft], True)), 'Strg+Umschalt');
  Assert.AreEqual(Ord(TDpccAssistGate.NotCtrlLeft), Ord(TDpccAssistJump.Gate(True, False, True, True,
    [ssCtrl, ssAlt, ssLeft], True)), 'AltGr');
  Assert.AreEqual(Ord(TDpccAssistGate.NotCtrlLeft), Ord(TDpccAssistJump.Gate(True, False, True, True,
    [ssCtrl, ssLeft, ssDouble], True)), 'Doppelklick');
  Assert.AreEqual(Ord(TDpccAssistGate.NoWord), Ord(TDpccAssistJump.Gate(True, False, True, True, [ssCtrl, ssLeft],
    False)), 'kein Wort unter der Maus');
  Assert.AreEqual('', TDpccAssistJump.GateText(TDpccAssistGate.Go), 'Go ohne Text');
  Assert.AreEqual('kein Wort unter der Maus', TDpccAssistJump.GateText(TDpccAssistGate.NoWord));
end;

procedure TDpccNavigationTests.AssistGateOffForSettingManagerAndMode;
begin
  // Einstellung aus: nichts, auch wenn sonst alles passt.
  Assert.AreEqual(Ord(TDpccAssistGate.SettingOff), Ord(TDpccAssistJump.Gate(True, False, False, True,
    [ssCtrl, ssLeft], True)), 'Einstellung aus');
  // dpcc ist der Manager (Delphi 13): Die IDE fragt GotoDefinition, kein Nachhelfen, auch mit Einstellung an.
  Assert.AreEqual(Ord(TDpccAssistGate.IsManager), Ord(TDpccAssistJump.Gate(True, True, True, True, [ssCtrl, ssLeft],
    True)), 'dpcc ist Manager');
  Assert.AreEqual(Ord(TDpccAssistGate.IsManager), Ord(TDpccAssistJump.Gate(True, True, False, True,
    [ssCtrl, ssLeft], True)), 'Manager vor der Einstellung');
  // Betriebsart Aus: dpcc arbeitet nicht.
  Assert.AreEqual(Ord(TDpccAssistGate.NotWorking), Ord(TDpccAssistJump.Gate(False, False, True, True,
    [ssCtrl, ssLeft], True)), 'Betriebsart Aus');
  Assert.Contains(TDpccAssistJump.GateText(TDpccAssistGate.SettingOff), 'aus');
  Assert.Contains(TDpccAssistJump.GateText(TDpccAssistGate.IsManager), 'Manager');
end;

procedure TDpccNavigationTests.AssistJumpsWhenIdeStayed;
var
  mNow: TDpccGotoNow;
begin
  // Frist um, Cursor an der Klickstelle (die IDE hat ihn beim Klick dorthin gesetzt).
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(AssistClick, mNow)), 'Cursor an der Klickstelle');
  // Irgendwo im Wort der Klickstelle, auch direkt dahinter.
  mNow.CaretCharacter := 28;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(AssistClick, mNow)), 'hinter dem Wort');
  // Die IDE hat den Cursor beim Strg+Klick nicht versetzt: Er steht noch im Wort der Ausgangsstelle.
  mNow.CaretLine := 10;
  mNow.CaretCharacter := 3;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(AssistClick, mNow)), 'Cursor an der Ausgangsstelle');
  // Lange nach der Frist, solange die Antwort rechtzeitig kam.
  mNow := AssistNow(cAssistReleaseMs + 5000);
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(AssistClick, mNow)), 'später');
end;

procedure TDpccNavigationTests.AssistDoesNothingWhenIdeJumped;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
begin
  // Die IDE hat die Zieldatei schon geöffnet.
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.FileName := cAssistTarget;
  mNow.CaretLine := 1;
  mNow.CaretCharacter := 0;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(AssistClick, mNow)), 'andere Datei aktiv');
  // Sprung innerhalb derselben Datei: Der Cursor steht woanders.
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.CaretLine := 60;
  mNow.CaretCharacter := 4;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(AssistClick, mNow)), 'Cursor woanders');
  // Dieselbe Zeile, anderes Wort („System“ vor „UITypes“).
  mNow.CaretLine := 35;
  mNow.CaretCharacter := 16;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(AssistClick, mNow)), 'anderes Wort');
  // Keine Editoransicht mehr.
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.FileName := '';
  mNow.CaretLine := 0;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(AssistClick, mNow)), 'keine Ansicht');
  // Sofort: schon vor der Antwort und vor Ablauf der Frist, auch mit gedrückter Taste.
  mState := AssistClick;
  mState.Answered := False;
  mState.Found := False;
  mState.ReleasedMs := 0;
  mNow := AssistNow(cAssistClickMs + 20);
  mNow.ArrivedMs := 0;
  mNow.FileName := cAssistTarget;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(mState, mNow)), 'vor der Antwort');
end;

procedure TDpccNavigationTests.AssistWaitsForGraceAfterRelease;
var
  mState: TDpccAssistState;
  mGrace: Integer;
begin
  // Über eine Variable: Der Vergleich einer Konstanten wäre für den Compiler immer wahr (W1022).
  mGrace := TDpccAssistJump.cGraceMs;
  Assert.IsTrue((mGrace >= 250) and (mGrace <= 400), 'Frist 250 bis 400 ms');
  // Die Antwort kam nach 40 ms, also lange vor der Frist: warten bis zu ihrem Ablauf.
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(AssistClick, AssistNow(cAssistReleaseMs))),
    'beim Loslassen');
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(AssistClick,
    AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs - 1))), 'ein Tick vor der Frist');
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(AssistClick,
    AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs))), 'mit Ablauf der Frist');
  // Die Frist zählt ab dem Loslassen, nicht ab dem Drücken: 300 ms nach dem Drücken ist sie noch nicht um.
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(AssistClick,
    AssistNow(cAssistClickMs + TDpccAssistJump.cGraceMs))), 'ab dem Drücken gezählt zu früh');
  // Maustaste noch gedrückt: warten, auch lange nach der Antwort.
  mState := AssistClick;
  mState.ReleasedMs := 0;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(mState, AssistNow(cAssistClickMs + 5000))),
    'Taste gedrückt');
  // Eine kürzere Frist des Aufrufers gilt.
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(TDpccAssistJump.Verdict(AssistClick,
    AssistNow(cAssistReleaseMs + 10), 10, cAssistMaxAgeMs)), 'Frist 10 ms');
end;

procedure TDpccNavigationTests.AssistWaitsForAnswerUntilTooOld;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
begin
  mState := AssistClick;
  mState.Answered := False;
  mState.Found := False;
  // Frist längst um, aber keine Antwort: warten.
  mNow := AssistNow(cAssistReleaseMs + 2000);
  mNow.ArrivedMs := 0;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(mState, mNow)), 'ohne Antwort');
  mNow.NowMs := cAssistClickMs + cAssistMaxAgeMs;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Wait), Ord(AssistVerdict(mState, mNow)), 'genau an der Obergrenze');
  mNow.NowMs := cAssistClickMs + cAssistMaxAgeMs + 1;
  Assert.AreEqual(Ord(TDpccAssistVerdict.TooOld), Ord(AssistVerdict(mState, mNow)), 'über der Obergrenze');
  // Eine Antwort, die erst nach der Obergrenze ankam, gilt nicht mehr.
  mState := AssistClick;
  mNow := AssistNow(cAssistClickMs + cAssistMaxAgeMs + 500);
  mNow.ArrivedMs := cAssistClickMs + cAssistMaxAgeMs + 400;
  Assert.AreEqual(Ord(TDpccAssistVerdict.TooOld), Ord(AssistVerdict(mState, mNow)), 'Antwort zu spät');
  // Kam sie rechtzeitig, zählt nur ihre Ankunft, nicht die Zeit bis zur Prüfung.
  mNow.ArrivedMs := cAssistClickMs + 40;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(mState, mNow)), 'rechtzeitige Antwort');
end;

procedure TDpccNavigationTests.AssistNewerClickSupersedesOlder;
var
  mNow: TDpccGotoNow;
  mState: TDpccAssistState;
begin
  // Der zweite Klick hat die Generation erhöht: Der erste verfällt, obwohl sonst alles für einen Sprung spricht.
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.Generation := 8;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Superseded), Ord(AssistVerdict(AssistClick, mNow)), 'älterer Klick');
  // Der neuere selbst gilt.
  mState := AssistClick;
  mState.Origin.Generation := 8;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(mState, mNow)), 'neuerer Klick');
  // Auch ohne Antwort und mit gedrückter Taste sofort verworfen.
  mState := AssistClick;
  mState.Answered := False;
  mState.ReleasedMs := 0;
  mNow := AssistNow(cAssistClickMs + 5);
  mNow.Generation := 9;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Superseded), Ord(AssistVerdict(mState, mNow)), 'sofort');
end;

procedure TDpccNavigationTests.AssistTargetAtClickDoesNothing;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
begin
  // Klick auf das linke „dowFriday“ (Zeichen 2 bis 11): Das Ziel ist diese Deklaration selbst.
  mState := AssistClick;
  mState.Origin.AtCharacter := 5;
  mState.Origin.AtWordStart := 2;
  mState.Origin.AtWordEnd := 11;
  mState.TargetFile := 'c:\p\VCL.COMCTRLS.pas';
  mState.TargetLine := 34;
  mState.TargetCharacter := 2;
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.CaretCharacter := 5;
  Assert.AreEqual(Ord(TDpccAssistVerdict.AtClick), Ord(AssistVerdict(mState, mNow)), 'Ziel = Klickstelle');
  // Schon vor der Frist entschieden: Es gibt nichts abzuwarten.
  mNow := AssistNow(cAssistReleaseMs);
  mNow.CaretCharacter := 5;
  Assert.AreEqual(Ord(TDpccAssistVerdict.AtClick), Ord(AssistVerdict(mState, mNow)), 'vor der Frist');
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mNow.CaretCharacter := 5;
  // Ziel in derselben Zeile, aber in einem anderen Wort: ein Sprung.
  mState.TargetCharacter := 43;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(mState, mNow)), 'anderes Wort der Zeile');
  // Dieselbe Stelle in einer anderen Datei: ein Sprung.
  mState.TargetCharacter := 2;
  mState.TargetFile := 'C:\Q\Vcl.ComCtrls.pas';
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(mState, mNow)), 'andere Datei');
  // Andere Zeile derselben Datei: ein Sprung.
  mState.TargetFile := cAssistFile;
  mState.TargetLine := 33;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Jump), Ord(AssistVerdict(mState, mNow)), 'andere Zeile');
end;

procedure TDpccNavigationTests.AssistNoTargetDragAndEditNeverJump;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
begin
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  // dpcc kennt kein Ziel.
  mState := AssistClick;
  mState.Found := False;
  Assert.AreEqual(Ord(TDpccAssistVerdict.NoTarget), Ord(AssistVerdict(mState, mNow)), 'kein Ziel');
  // Mit gedrückter Taste gezogen: kein Klick.
  mState := AssistClick;
  mState.Dragged := True;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Dragged), Ord(AssistVerdict(mState, mNow)), 'gezogen');
  // Eingabe an der Klickstelle seit dem Klick.
  mState := AssistClick;
  mState.Edited := True;
  Assert.AreEqual(Ord(TDpccAssistVerdict.Edited), Ord(AssistVerdict(mState, mNow)), 'Text geändert');
  // Die IDE ist gesprungen und der Text der alten Zeile wurde nicht geprüft: „IDE gesprungen“ geht vor.
  mNow.FileName := cAssistTarget;
  Assert.AreEqual(Ord(TDpccAssistVerdict.IdeJumped), Ord(AssistVerdict(mState, mNow)), 'IDE gesprungen vor Text');
end;

procedure TDpccNavigationTests.AssistResultTextsForTheLog;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
  mText: string;
begin
  mState := AssistClick;
  mState.TargetLine := 59;
  mState.TargetCharacter := 4;
  mNow := AssistNow(cAssistReleaseMs + TDpccAssistJump.cGraceMs);
  mText := TDpccAssistJump.ResultText(TDpccAssistVerdict.Jump, mState, mNow);
  Assert.IsTrue(TLogMarks.HasMarks(mText), 'Datei gekennzeichnet');
  Assert.AreEqual('Sprung von dpcc: System.UITypes.pas 60:5', TLogMarks.Plain(mText));
  Assert.IsFalse(mText.Contains('rtl'), 'ohne Pfad');
  // IDE gesprungen: wohin sie steht.
  mNow.FileName := cAssistTarget;
  mText := TDpccAssistJump.ResultText(TDpccAssistVerdict.IdeJumped, mState, mNow);
  Assert.AreEqual('IDE ist selbst gesprungen – nichts getan (jetzt aktiv: System.UITypes.pas)',
    TLogMarks.Plain(mText));
  mNow := AssistNow(cAssistReleaseMs);
  mNow.CaretLine := 60;
  mNow.CaretCharacter := 4;
  Assert.AreEqual('IDE ist selbst gesprungen – nichts getan (Cursor jetzt 60:5)',
    TDpccAssistJump.ResultText(TDpccAssistVerdict.IdeJumped, mState, mNow));
  mNow.FileName := '';
  Assert.StartsWith('IDE ist selbst gesprungen – nichts getan',
    TDpccAssistJump.ResultText(TDpccAssistVerdict.IdeJumped, mState, mNow));
  Assert.AreEqual('kein Ziel', TDpccAssistJump.ResultText(TDpccAssistVerdict.NoTarget, mState, mNow));
  Assert.AreEqual('Ziel ist die Klickstelle selbst – nichts getan',
    TDpccAssistJump.ResultText(TDpccAssistVerdict.AtClick, mState, mNow));
  Assert.StartsWith('verworfen: ', TDpccAssistJump.ResultText(TDpccAssistVerdict.Superseded, mState, mNow));
  Assert.StartsWith('verworfen: ', TDpccAssistJump.ResultText(TDpccAssistVerdict.Edited, mState, mNow));
  Assert.StartsWith('verworfen: ', TDpccAssistJump.ResultText(TDpccAssistVerdict.Dragged, mState, mNow));
  Assert.StartsWith('verworfen: ', TDpccAssistJump.ResultText(TDpccAssistVerdict.TooOld, mState, mNow));
  Assert.AreEqual('wartet', TDpccAssistJump.ResultText(TDpccAssistVerdict.Wait, mState, mNow));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccNavigationTests);

end.
