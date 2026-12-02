unit dpcc.Core.Editor.CompleteStatement.Tests;

// Befehl „Anweisung vervollständigen“ (K1, dpcc.Core.Editor.CompleteStatement), Kern ohne Open Tools API: je Regel
// mindestens ein Fall, dazu die Gegenfälle, in denen sich nichts ändern darf. Die Fälle stehen als Quelltext mit "|"
// an der Schreibmarke; erwartet wird der geänderte Text mit "|" an der neuen Schreibmarke.
// - Abschluss: ";" am Ende, Schreibmarke auf eine neue, eingerückte Zeile; offene "(" und "[" (auch verschachtelt und
//   über mehrere Zeilen) und ein offenes Zeichenketten-Literal werden geschlossen; Kommentar am Zeilenende bleibt
//   hinter dem ";"; Leerraum am Ende fällt weg.
// - Kopf: if → then, while/for/with → do, case → of, samt Block; folgt ein eingerückter Rumpf, nur das Wort.
// - Block: hinter then, do und else begin / Zeile / end (vor else ohne ";"); offenes begin, try, repeat, case … of.
// - Deklarationen: Feld, Variable, Parameterliste, uses, Methodenkopf; nicht im Klassenkopf, nicht nach public.
// - Gegenfälle: vor else, im Kommentar, in der Zeichenkette, schon vollständig, Rumpf darunter, Fortsetzung in der
//   nächsten Zeile, anonyme Methode, Ausdruck mit if, unvollständiges for, Ende der Unit, Klammerfehler, leere Zeile.
// - Datei mit LF, Einrückung mit Tabs, Blockeinrückung 4.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccCompleteStatementTests = class
  public
    /// <summary>"X := 1" → ";" und neue Zeile mit derselben Einrückung; auch von der Mitte der Zeile aus und mit
    /// Leerraum am Ende.</summary>
    [Test]
    procedure TerminateAddsSemicolonAndLine;
    /// <summary>Kommentar am Zeilenende: ";" davor, neue Zeile dahinter (zwei Änderungen, aufsteigend).</summary>
    [Test]
    procedure TerminateKeepsTrailingComment;
    /// <summary>Offene "(" und "[" werden geschlossen, innen zuerst, auch über mehrere Zeilen.</summary>
    [Test]
    procedure TerminateClosesBrackets;
    /// <summary>Offenes Zeichenketten-Literal: "'" vor der Klammer und dem ";".</summary>
    [Test]
    procedure TerminateClosesStringLiteral;
    /// <summary>end, until, Inline-Variable mit Typargument: ";" wie bei einer Anweisung.</summary>
    [Test]
    procedure TerminateAfterEndUntilAndInlineVar;
    /// <summary>if X → then, while → do, for … to / in → do, with → do, je mit begin … end.</summary>
    [Test]
    procedure HeadAddsKeywordAndBlock;
    /// <summary>case X → of mit eingerückter Zeile und end.</summary>
    [Test]
    procedure HeadCaseAddsOfAndEnd;
    /// <summary>Folgt ein eingerückter Rumpf, kommt nur das Schlüsselwort dazu.</summary>
    [Test]
    procedure HeadWithBodyAddsOnlyKeyword;
    /// <summary>Hinter then, do und else: begin / eingerückte Zeile / end;.</summary>
    [Test]
    procedure BlockAfterThenDoElse;
    /// <summary>Vor else endet der Block ohne ";".</summary>
    [Test]
    procedure BlockBeforeElseWithoutSemicolon;
    /// <summary>Offenes begin (auch nach then), try, repeat und case … of bekommen ihren Abschluss.</summary>
    [Test]
    procedure CloserForOpenBlocks;
    /// <summary>Deklarationen: Variable, Parameterliste, uses, Feld und Methodenkopf im Klassenrumpf.</summary>
    [Test]
    procedure DeclarationsGetSemicolon;
    /// <summary>Kein ";" im Klassenkopf, nach public, am Ende der Unit.</summary>
    [Test]
    procedure DeclarationsLeftAlone;
    /// <summary>Vor else kein ";": ohne offene Klammer keine Änderung, mit Klammer nur die Klammer.</summary>
    [Test]
    procedure NoSemicolonBeforeElse;
    /// <summary>Schreibmarke im Kommentar oder in einer Zeichenkette: keine Änderung; ";" in einer Zeichenkette zählt
    /// nicht als Ende.</summary>
    [Test]
    procedure CommentsAndStrings;
    /// <summary>Schon vollständig (";" am Ende, Rumpf darunter, begin mit end): keine Änderung.</summary>
    [Test]
    procedure CompleteStatementsUnchanged;
    /// <summary>Unsicher: Fortsetzung in der nächsten Zeile, anonyme Methode, Ausdruck mit if, for ohne Grenze,
    /// Klammerfehler, leere Zeile, Zeile außerhalb.</summary>
    [Test]
    procedure UncertainPlacesUnchanged;
    /// <summary>Datei mit LF: neue Zeilen mit LF.</summary>
    [Test]
    procedure LineFeedFile;
    /// <summary>Einrückung mit Tabs: eine Stufe ist ein Tab; mit Leerzeichen ABlockIndent.</summary>
    [Test]
    procedure TabsAndBlockIndent;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Text.Lines,
  dpcc.Core.Editor.CompleteStatement;

const
  cCrLf = #13#10;

var
  /// <summary>Regel des letzten Laufs von Run.</summary>
  LastRule: TDpccStatementRule;
  /// <summary>Anzahl der Änderungen des letzten Laufs von Run.</summary>
  LastEdits: Integer;

function Join(const ALines: array of string; const ABreak: string = cCrLf): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to High(ALines) do
  begin
    if mIndex > 0 then
    begin
      Result := Result + ABreak;
    end;
    Result := Result + ALines[mIndex];
  end;
end;

/// <summary>Unit mit einer Routine P, deren Rumpf die Zeilen ABody sind.</summary>
function InBody(const ABody: array of string; const ABreak: string = cCrLf): string;
begin
  Result := Join(['unit U;', 'interface', 'implementation', 'procedure P;', 'begin'], ABreak) + ABreak +
    Join(ABody, ABreak) + ABreak + Join(['end;', '', 'end.'], ABreak);
end;

/// <summary>Unit mit dem Typabschnitt ATypes im interface-Teil.</summary>
function InTypes(const ATypes: array of string): string;
begin
  Result := Join(['unit U;', 'interface', 'type']) + cCrLf + Join(ATypes) + cCrLf + Join(['implementation', 'end.']);
end;

/// <summary>Vervollständigt AText an "|"; Ergebnis mit "|" an der neuen Schreibmarke.</summary>
function Run(const AText: string; ABlockIndent: Integer = 2): string;
var
  mOffset: Integer;
  mText, mAfter: string;
  mPosition: TTextPosition;
  mCompletion: TDpccStatementCompletion;
begin
  mOffset := Pos('|', AText) - 1;
  Assert.IsTrue(mOffset >= 0, 'Schreibmarke fehlt');
  mText := Copy(AText, 1, mOffset) + Copy(AText, mOffset + 2, MaxInt);
  mPosition := TLineTable.Build(mText).PositionAt(mOffset);
  mCompletion := TDpccCompleteStatement.Complete(mText, mPosition.Line, mPosition.Character, ABlockIndent);
  LastRule := mCompletion.Rule;
  LastEdits := Length(mCompletion.Edits);
  Assert.IsTrue(mCompletion.Changed = (LastEdits > 0), 'Changed');
  mAfter := TDpccCompleteStatement.Apply(mText, mCompletion);
  mOffset := TLineTable.Build(mAfter).OffsetAt(TTextPosition.Create(mCompletion.CursorLine,
    mCompletion.CursorCharacter));
  Result := Copy(mAfter, 1, mOffset) + '|' + Copy(mAfter, mOffset + 1, MaxInt);
end;

/// <summary>AText bleibt unverändert, die Schreibmarke auch.</summary>
procedure Unchanged(const AText, AMessage: string);
begin
  Assert.AreEqual(AText, Run(AText), AMessage);
  Assert.AreEqual(0, LastEdits, AMessage + ': Änderungen');
  Assert.AreEqual(Ord(TDpccStatementRule.None), Ord(LastRule), AMessage + ': Regel');
end;

procedure Expect(const AText, AExpected, AMessage: string; ARule: TDpccStatementRule);
begin
  Assert.AreEqual(AExpected, Run(AText), AMessage);
  Assert.AreEqual(Ord(ARule), Ord(LastRule), AMessage + ': Regel ' + TDpccCompleteStatement.RuleName(LastRule));
end;

{ TDpccCompleteStatementTests }

procedure TDpccCompleteStatementTests.TerminateAddsSemicolonAndLine;
begin
  Expect(InBody(['  X := 1|']), InBody(['  X := 1;', '  |']), 'am Ende', TDpccStatementRule.Terminate);
  Expect(InBody(['  Fo|o(1, 2)']), InBody(['  Foo(1, 2);', '  |']), 'Mitte der Zeile', TDpccStatementRule.Terminate);
  Expect(InBody(['  |X := 1']), InBody(['  X := 1;', '  |']), 'Anfang der Zeile', TDpccStatementRule.Terminate);
  Expect(InBody(['  X := 1|   ']), InBody(['  X := 1;', '  |']), 'Leerraum am Ende', TDpccStatementRule.Terminate);
  Expect(InBody(['    Inc(I)|', '  Foo;']), InBody(['    Inc(I);', '    |', '  Foo;']), 'vor einer Anweisung',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  inherited|']), InBody(['  inherited;', '  |']), 'inherited allein',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.TerminateKeepsTrailingComment;
begin
  Expect(InBody(['  X := 1| // Wert']), InBody(['  X := 1; // Wert', '  |']), 'Zeilenkommentar',
    TDpccStatementRule.Terminate);
  Assert.AreEqual(2, LastEdits, 'zwei Änderungen');
  Expect(InBody(['  Foo(1| { Wert }']), InBody(['  Foo(1); { Wert }', '  |']), 'Klammerkommentar',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.TerminateClosesBrackets;
begin
  Expect(InBody(['  Foo(1, Bar(2|']), InBody(['  Foo(1, Bar(2));', '  |']), 'runde Klammern',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  X := [1, 2|']), InBody(['  X := [1, 2];', '  |']), 'eckige Klammer',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  X := Foo([1, Bar(2|']), InBody(['  X := Foo([1, Bar(2)]);', '  |']), 'verschachtelt',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  Foo(A,', '    B|']), InBody(['  Foo(A,', '    B);', '  |']), 'über zwei Zeilen',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  Foo(|']), InBody(['  Foo();', '  |']), 'leere Klammer', TDpccStatementRule.Terminate);
  Expect(InBody(['  if A then Foo(1|']), InBody(['  if A then Foo(1);', '  |']), 'Rumpf in der Zeile',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.TerminateClosesStringLiteral;
begin
  Expect(InBody(['  ShowMessage(''Hallo|']), InBody(['  ShowMessage(''Hallo'');', '  |']), 'in der Klammer',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  S := ''ab|c']), InBody(['  S := ''abc'';', '  |']), 'Schreibmarke im offenen Literal',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.TerminateAfterEndUntilAndInlineVar;
begin
  Expect(InBody(['  if A then', '  begin', '    Foo;', '  end|', '  Bar;']),
    InBody(['  if A then', '  begin', '    Foo;', '  end;', '  |', '  Bar;']), 'end', TDpccStatementRule.Terminate);
  Expect(InBody(['  repeat', '    Foo;', '  until X > 0|']), InBody(['  repeat', '    Foo;', '  until X > 0;', '  |']),
    'until', TDpccStatementRule.Terminate);
  Expect(InBody(['  var L: TList<Integer>|']), InBody(['  var L: TList<Integer>;', '  |']), 'Inline-Variable',
    TDpccStatementRule.Terminate);
  Expect(InBody(['  var S := ''a''|']), InBody(['  var S := ''a'';', '  |']), 'Inline-Variable mit Wert',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.HeadAddsKeywordAndBlock;
begin
  Expect(InBody(['  if X > 0|']), InBody(['  if X > 0 then', '  begin', '    |', '  end;']), 'if',
    TDpccStatementRule.Head);
  Expect(InBody(['  if (A and (B|']), InBody(['  if (A and (B)) then', '  begin', '    |', '  end;']),
    'if mit offenen Klammern', TDpccStatementRule.Head);
  Expect(InBody(['  while I < 10|']), InBody(['  while I < 10 do', '  begin', '    |', '  end;']), 'while',
    TDpccStatementRule.Head);
  Expect(InBody(['  for I := 0 to 9|']), InBody(['  for I := 0 to 9 do', '  begin', '    |', '  end;']), 'for to',
    TDpccStatementRule.Head);
  Expect(InBody(['  for I := 9 downto 0|']), InBody(['  for I := 9 downto 0 do', '  begin', '    |', '  end;']),
    'for downto', TDpccStatementRule.Head);
  Expect(InBody(['  for S in L|']), InBody(['  for S in L do', '  begin', '    |', '  end;']), 'for in',
    TDpccStatementRule.Head);
  Expect(InBody(['  with Foo|']), InBody(['  with Foo do', '  begin', '    |', '  end;']), 'with',
    TDpccStatementRule.Head);
  Expect(InBody(['  if B then', '    Foo', '  else if A|']), InBody(['  if B then', '    Foo', '  else if A then',
    '  begin', '    |', '  end;']), 'else if', TDpccStatementRule.Head);
end;

procedure TDpccCompleteStatementTests.HeadCaseAddsOfAndEnd;
begin
  Expect(InBody(['  case X|']), InBody(['  case X of', '    |', '  end;']), 'case', TDpccStatementRule.Head);
  Expect(InBody(['  case Ord(C|']), InBody(['  case Ord(C) of', '    |', '  end;']), 'case mit Klammer',
    TDpccStatementRule.Head);
end;

procedure TDpccCompleteStatementTests.HeadWithBodyAddsOnlyKeyword;
begin
  Expect(InBody(['  if A|', '    Foo;']), InBody(['  if A then|', '    Foo;']), 'if mit Rumpf', TDpccStatementRule.Head);
  Expect(InBody(['  while A|', '  begin', '  end;']), InBody(['  while A do|', '  begin', '  end;']),
    'while vor begin', TDpccStatementRule.Head);
end;

procedure TDpccCompleteStatementTests.BlockAfterThenDoElse;
begin
  Expect(InBody(['  if A then|']), InBody(['  if A then', '  begin', '    |', '  end;']), 'then',
    TDpccStatementRule.Block);
  Expect(InBody(['  for I := 0 to 9 do|']), InBody(['  for I := 0 to 9 do', '  begin', '    |', '  end;']), 'do',
    TDpccStatementRule.Block);
  Expect(InBody(['  if A then', '    Foo', '  else|']), InBody(['  if A then', '    Foo', '  else', '  begin', '    |',
    '  end;']), 'else', TDpccStatementRule.Block);
  Expect(InBody(['  if A and', '    B then|']), InBody(['  if A and', '    B then', '  begin', '    |', '  end;']),
    'Kopf über zwei Zeilen', TDpccStatementRule.Block);
  Expect(InBody(['  if A then| // Kommentar']), InBody(['  if A then // Kommentar', '  begin', '    |', '  end;']),
    'then mit Kommentar', TDpccStatementRule.Block);
end;

procedure TDpccCompleteStatementTests.BlockBeforeElseWithoutSemicolon;
begin
  Expect(InBody(['  if A then|', '  else', '    Bar;']), InBody(['  if A then', '  begin', '    |', '  end', '  else',
    '    Bar;']), 'then vor else', TDpccStatementRule.Block);
  Expect(InBody(['  if A|', '  else', '    Bar;']), InBody(['  if A|', '  else', '    Bar;']), 'if vor else',
    TDpccStatementRule.None);
end;

procedure TDpccCompleteStatementTests.CloserForOpenBlocks;
begin
  Expect(InBody(['  begin|']), InBody(['  begin', '    |', '  end;']), 'begin', TDpccStatementRule.Closer);
  Expect(InBody(['  if A then', '  begin|']), InBody(['  if A then', '  begin', '    |', '  end;']), 'begin nach then',
    TDpccStatementRule.Closer);
  Expect(InBody(['  if A then begin|']), InBody(['  if A then begin', '    |', '  end;']), 'then begin',
    TDpccStatementRule.Closer);
  Expect(InBody(['  try|']), InBody(['  try', '    |', '  finally', '  end;']), 'try', TDpccStatementRule.Closer);
  Expect(InBody(['  repeat|']), InBody(['  repeat', '    |', '  until ;']), 'repeat', TDpccStatementRule.Closer);
  Expect(InBody(['  case X of|']), InBody(['  case X of', '    |', '  end;']), 'case of', TDpccStatementRule.Closer);
end;

procedure TDpccCompleteStatementTests.DeclarationsGetSemicolon;
begin
  Expect(Join(['unit U;', 'interface', 'implementation', 'procedure P;', 'var', '  X: Integer|', 'begin', 'end;',
    'end.']), Join(['unit U;', 'interface', 'implementation', 'procedure P;', 'var', '  X: Integer;', '  |', 'begin',
    'end;', 'end.']), 'lokale Variable', TDpccStatementRule.Terminate);
  Expect(Join(['unit U;', 'interface', 'implementation', '', 'procedure P(A: Integer; B: string|', '', 'end.']),
    Join(['unit U;', 'interface', 'implementation', '', 'procedure P(A: Integer; B: string);', '|', '', 'end.']),
    'Parameterliste mit ";"', TDpccStatementRule.Terminate);
  Expect(Join(['unit U;', 'interface', '', 'uses', '  System.SysUtils|', '', 'implementation', 'end.']),
    Join(['unit U;', 'interface', '', 'uses', '  System.SysUtils;', '  |', '', 'implementation', 'end.']), 'uses',
    TDpccStatementRule.Terminate);
  Expect(InTypes(['  TFoo = class', '  private', '    FX: Integer|', '  end;']),
    InTypes(['  TFoo = class', '  private', '    FX: Integer;', '    |', '  end;']), 'Feld',
    TDpccStatementRule.Terminate);
  Expect(InTypes(['  TFoo = class(TObject)', '    procedure Foo(A: Integer|', '  end;']),
    InTypes(['  TFoo = class(TObject)', '    procedure Foo(A: Integer);', '    |', '  end;']), 'Methodenkopf',
    TDpccStatementRule.Terminate);
  Expect(InTypes(['  TFoo = class', '  end|', '  TBar = Integer;']),
    InTypes(['  TFoo = class', '  end;', '  |', '  TBar = Integer;']), 'end des Klassenrumpfs',
    TDpccStatementRule.Terminate);
  Expect(InTypes(['  TFarbe = (Rot, Gruen|']), InTypes(['  TFarbe = (Rot, Gruen);', '  |']), 'Aufzählung',
    TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.DeclarationsLeftAlone;
begin
  Unchanged(InTypes(['  TFoo = class|', '  end;']), 'Klassenkopf');
  Unchanged(InTypes(['  TFoo = class(TObject)|', '  end;']), 'Klassenkopf mit Vorfahr');
  Unchanged(InTypes(['  TFoo = record|', '  end;']), 'record');
  Unchanged(InTypes(['  TFoo = class', '  public|', '  end;']), 'public');
  Unchanged(Join(['unit U;', 'interface', 'implementation', 'end|']), 'end der Unit');
end;

procedure TDpccCompleteStatementTests.NoSemicolonBeforeElse;
begin
  Unchanged(InBody(['  if A then', '    Foo|', '  else', '    Bar;']), 'vor else');
  Expect(InBody(['  if A then', '    Foo(1|', '  else', '    Bar;']), InBody(['  if A then', '    Foo(1)|', '  else',
    '    Bar;']), 'Klammer vor else', TDpccStatementRule.Terminate);
end;

procedure TDpccCompleteStatementTests.CommentsAndStrings;
begin
  Unchanged(InBody(['  X := 1 // Wer|t']), 'im Zeilenkommentar');
  Unchanged(InBody(['  X := 1 // Wert|']), 'am Ende des Zeilenkommentars');
  Unchanged(InBody(['  X := 1 { Wer|t }']), 'im Klammerkommentar');
  Unchanged(InBody(['  { X := 1| }']), 'Anweisung im Kommentar');
  Unchanged(InBody(['  S := ''ab|c''']), 'in der Zeichenkette');
  Expect(InBody(['  S := ''a;b''|']), InBody(['  S := ''a;b'';', '  |']), '";" in der Zeichenkette',
    TDpccStatementRule.Terminate);
  Unchanged(InBody(['  X := 1 { offen|']), 'offener Kommentar');
end;

procedure TDpccCompleteStatementTests.CompleteStatementsUnchanged;
begin
  Unchanged(InBody(['  X := 1;|']), 'mit ";"');
  Unchanged(InBody(['  Fo|o;']), 'mit ";", Schreibmarke davor');
  Unchanged(InBody(['  if A then|', '    Foo;']), 'then mit Rumpf');
  Unchanged(InBody(['  if A then|', '  begin', '  end;']), 'then vor begin');
  Unchanged(InBody(['  begin|', '  end;']), 'begin mit end');
  Unchanged(InBody(['  begin|', '    Foo;', '  end;']), 'begin mit Rumpf');
  Unchanged(InBody(['  try|', '  finally', '  end;']), 'try mit finally');
  Unchanged(InBody(['  repeat|', '  until X;']), 'repeat mit until');
end;

procedure TDpccCompleteStatementTests.UncertainPlacesUnchanged;
var
  mText: string;
  mCompletion: TDpccStatementCompletion;
begin
  Unchanged(InBody(['  X := A|', '    + B;']), 'Operator in der nächsten Zeile');
  Unchanged(InBody(['  if A|', '    and B then', '    Foo;']), 'Kopf geht weiter');
  Unchanged(InBody(['  X := A +|']), 'Operator am Ende');
  Unchanged(InBody(['  Foo(A,|']), 'Komma am Ende');
  Unchanged(InBody(['  TThread.Queue(nil, procedure begin Foo; end)|']), 'anonyme Methode');
  Unchanged(InBody(['  X := if A|']), 'Ausdruck mit if');
  Unchanged(InBody(['  for I := 0|']), 'for ohne Grenze');
  Unchanged(InBody(['  Foo(1))|']), 'Klammerfehler');
  Unchanged(InBody(['  |']), 'leere Zeile');
  Unchanged(InBody(['  on E: Exception|']), 'on ohne do');
  // Zeile außerhalb des Texts.
  mText := InBody(['  X := 1']);
  mCompletion := TDpccCompleteStatement.Complete(mText, 99, 0);
  Assert.IsFalse(mCompletion.Changed, 'Zeile außerhalb');
  Assert.AreEqual(99, mCompletion.CursorLine, 'Schreibmarke bleibt');
end;

procedure TDpccCompleteStatementTests.LineFeedFile;
var
  mResult: string;
begin
  mResult := Run(InBody(['  X := 1|'], #10));
  Assert.AreEqual(InBody(['  X := 1;', '  |'], #10), mResult, 'Abschluss');
  Assert.IsFalse(Pos(#13, mResult) > 0, 'kein CR');
  mResult := Run(InBody(['  if A then|'], #10));
  Assert.AreEqual(InBody(['  if A then', '  begin', '    |', '  end;'], #10), mResult, 'Block');
  Assert.IsFalse(Pos(#13, mResult) > 0, 'kein CR im Block');
end;

procedure TDpccCompleteStatementTests.TabsAndBlockIndent;
begin
  Expect(InBody([#9'if A then|']), InBody([#9'if A then', #9'begin', #9#9'|', #9'end;']), 'Tab: Block',
    TDpccStatementRule.Block);
  Expect(InBody([#9'X := 1|']), InBody([#9'X := 1;', #9'|']), 'Tab: Abschluss', TDpccStatementRule.Terminate);
  Assert.AreEqual(InBody(['    if A then', '    begin', '        |', '    end;']), Run(InBody(['    if A then|']), 4),
    'Blockeinrückung 4');
  Assert.AreEqual(InBody(['  case X of', '    |', '  end;']), Run(InBody(['  case X|']), 2), 'Blockeinrückung 2');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccCompleteStatementTests);

end.
