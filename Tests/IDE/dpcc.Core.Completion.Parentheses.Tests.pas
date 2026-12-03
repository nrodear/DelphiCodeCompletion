unit dpcc.Core.Completion.Parentheses.Tests;

// Tests für Klammern beim Übernehmen (#430). Die Vorschau im Editor (#434) ist seit OPT2 samt Tests entfallen.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccParenthesesTests = class
  public
    [Test]
    procedure WantsParenthesesOnlyForRoutinesWithParameters;
    /// <summary>#430: Beim Übernehmen setzt dpcc "(|)" und öffnet den Parameter-Hint nur bei einer Routine mit
    /// Parametern, mit eingeschalteter Option, ohne Commit-Zeichen, ohne eigene Cursorstelle und ohne textEdit.
    /// </summary>
    [Test]
    procedure OpensHintOnlyWhenParenthesesAreSet;
    [Test]
    procedure TypedCloseParenSkipsAutomaticOne;
    [Test]
    procedure TypedCloseParenAfterArguments;
    [Test]
    procedure FollowsEditsBeforeTheParen;
    [Test]
    procedure StopsWhenParenIsDeletedOrLineReplaced;
    /// <summary>#472: "(" hinter einem Bezeichner löst „Methode anlegen“ aus, hinter Schlüsselwörtern nicht.</summary>
    [Test]
    procedure CallOpenedAfterIdentifier;
    /// <summary>K2: Die Stelle für die Argumente gibt es nur, wenn der Cursor direkt zwischen "(" und ")" steht.
    /// </summary>
    [Test]
    procedure ArgumentSpotOnlyBetweenEmptyParens;
    /// <summary>K2: Der Platzhaltertext kommt nur hinein, solange seit dem Übernehmen nichts geändert ist.</summary>
    [Test]
    procedure ArgumentsInsertOnlyWhenNothingChanged;
    /// <summary>K2: Die Platzhalter ersetzen die automatische ")", die Endposition steht hinter der Klammer.</summary>
    [Test]
    procedure ArgumentsBodyEndsBehindParen;
  end;

implementation

uses
  dpcc.Core.Completion.Placeholders,
  dpcc.Core.Completion.Parentheses;

procedure TDpccParenthesesTests.WantsParenthesesOnlyForRoutinesWithParameters;
begin
  Assert.IsTrue(TDpccParentheses.Wanted(True, True, ';'));
  Assert.IsTrue(TDpccParentheses.Wanted(True, True, #0));
  Assert.IsFalse(TDpccParentheses.Wanted(True, False, ';'), 'Clear ohne Parameter: Delphi-Stil ohne Klammern');
  Assert.IsFalse(TDpccParentheses.Wanted(False, True, ';'), 'keine Routine');
  Assert.IsFalse(TDpccParentheses.Wanted(True, True, '('), 'schon eine Klammer');
end;

procedure TDpccParenthesesTests.OpensHintOnlyWhenParenthesesAreSet;
begin
  // Reihenfolge: Option, Commit-Zeichen, eigene Cursorstelle, textEdit, Routine, Parameter, Zeichen dahinter.
  Assert.IsTrue(TDpccParentheses.OnCommit(True, False, False, False, True, True, ';'), 'Add(|)');
  Assert.IsTrue(TDpccParentheses.OnCommit(True, False, False, False, True, True, #0), 'am Zeilenende');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, False, True, False, ';'), 'Clear ohne Parameter');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, False, False, True, ';'), 'keine Routine');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, False, True, True, '('), 'schon eine Klammer');
  Assert.IsFalse(TDpccParentheses.OnCommit(False, False, False, False, True, True, ';'), 'Option aus');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, True, False, False, True, True, ';'), 'über ein Commit-Zeichen');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, True, False, True, True, ';'), 'Einfügetext mit $0');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, True, True, True, ';'), 'textEdit (Postfix)');
end;

procedure TDpccParenthesesTests.TypedCloseParenSkipsAutomaticOne;
var
  Paren: TDpccAutoParen;
  RemoveAt: Integer;
begin
  // "  List.Add(|)": automatische ")" an Index 11.
  Paren := TDpccAutoParen.Start(5, 11, '  List.Add()');
  Paren.Update('  List.Add())', RemoveAt);
  Assert.AreEqual(12, RemoveAt);
  Assert.IsFalse(Paren.Active);
end;

procedure TDpccParenthesesTests.TypedCloseParenAfterArguments;
var
  Paren: TDpccAutoParen;
  RemoveAt: Integer;
  Line: string;
begin
  Paren := TDpccAutoParen.Start(5, 11, '  List.Add()');
  Line := '  List.Add()';
  // "X" tippen: Klammer wandert mit.
  Insert('X', Line, 12);
  Paren.Update(Line, RemoveAt);
  Assert.AreEqual(-1, RemoveAt);
  Assert.AreEqual(12, Paren.Close);
  // ")" hinter X: die automatische fällt weg.
  Insert(')', Line, 13);
  Paren.Update(Line, RemoveAt);
  Assert.AreEqual(13, RemoveAt);
end;

procedure TDpccParenthesesTests.FollowsEditsBeforeTheParen;
var
  Paren: TDpccAutoParen;
  RemoveAt: Integer;
begin
  Paren := TDpccAutoParen.Start(5, 11, '  List.Add()');
  // Einrückung vorn erweitert.
  Paren.Update('   List.Add()', RemoveAt);
  Assert.AreEqual(12, Paren.Close);
  Assert.IsTrue(Paren.Active);
  // Und wieder entfernt.
  Paren.Update('  List.Add()', RemoveAt);
  Assert.AreEqual(11, Paren.Close);
  Assert.AreEqual(-1, RemoveAt);
end;

procedure TDpccParenthesesTests.StopsWhenParenIsDeletedOrLineReplaced;
var
  Paren: TDpccAutoParen;
  RemoveAt: Integer;
begin
  Paren := TDpccAutoParen.Start(5, 11, '  List.Add()');
  Paren.Update('  List.Add(', RemoveAt);
  Assert.IsFalse(Paren.Active, 'automatische Klammer gelöscht');
  Paren := TDpccAutoParen.Start(5, 11, '  List.Add()');
  Paren.Update('  Other.Call(1, 2)', RemoveAt);
  Assert.IsFalse(Paren.Active, 'Zeile ersetzt');
  Assert.AreEqual(-1, RemoveAt);
end;

procedure TDpccParenthesesTests.CallOpenedAfterIdentifier;
begin
  Assert.IsTrue(TDpccParentheses.CallOpened('  Total := CalcDiscount(', 24));
  Assert.IsTrue(TDpccParentheses.CallOpened('  Kunde.Speichern(', 18));
  // Cursor nicht direkt hinter "(", Leerzeichen davor, Schlüsselwort, Zahl, Kommentar und String.
  Assert.IsFalse(TDpccParentheses.CallOpened('  Total := CalcDiscount(', 23));
  Assert.IsFalse(TDpccParentheses.CallOpened('  Total := (', 12));
  Assert.IsFalse(TDpccParentheses.CallOpened('  if (', 6));
  Assert.IsFalse(TDpccParentheses.CallOpened('  X := 3(', 9));
  Assert.IsFalse(TDpccParentheses.CallOpened('  // Rechne(', 12));
  Assert.IsFalse(TDpccParentheses.CallOpened('  S := ''Rechne(', 15));
  Assert.IsFalse(TDpccParentheses.CallOpened('(', 1));
end;

procedure TDpccParenthesesTests.ArgumentSpotOnlyBetweenEmptyParens;
var
  Spot: TDpccArgumentSpot;
begin
  // "  List.Add(|)": "(" an Index 10, Cursor an 11.
  Assert.IsTrue(TDpccArgumentSpot.At(5, '  List.Add()', 11, Spot));
  Assert.AreEqual(5, Spot.Line);
  Assert.AreEqual(10, Spot.Open);
  Assert.AreEqual(11, Spot.Inside);
  Assert.AreEqual('  List.Add()', Spot.Text);
  Assert.IsTrue(TDpccArgumentSpot.At(1, '()', 1, Spot), 'ganze Zeile');
  Assert.IsFalse(TDpccArgumentSpot.At(5, '  List.Add()', 10, Spot), 'Cursor vor der "("');
  Assert.IsFalse(TDpccArgumentSpot.At(5, '  List.Add()', 12, Spot), 'Cursor hinter der ")"');
  Assert.IsFalse(TDpccArgumentSpot.At(5, '  List.Add(X)', 11, Spot), 'schon etwas in der Klammer');
  Assert.IsFalse(TDpccArgumentSpot.At(5, '  List.Add(', 11, Spot), 'keine ")"');
  Assert.IsFalse(TDpccArgumentSpot.At(5, '', 0, Spot), 'leere Zeile');
  Assert.AreEqual(0, Spot.Line, 'ohne Stelle leer');
end;

/// <summary>Grund als Text, damit eine Abweichung im Testprotokoll lesbar ist.</summary>
function VerdictName(AVerdict: TDpccArgumentsVerdict): string;
begin
  Result := TDpccArgumentSpot.Name(AVerdict);
end;

procedure TDpccParenthesesTests.ArgumentsInsertOnlyWhenNothingChanged;
var
  Spot: TDpccArgumentSpot;
  Snippet: string;
begin
  Assert.IsTrue(TDpccArgumentSpot.At(5, '  List.Add()', 11, Spot));
  Snippet := '${1:Kunde}';
  // Reihenfolge: Text, Ansicht, Zeile, Zeilentext, Cursor, Platzhalter-Modus, Liste.
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.Insert),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add()', 11, False, False)));
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.NoSnippet),
    VerdictName(Spot.Check('', True, 5, '  List.Add()', 11, False, False)));
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.NoSnippet),
    VerdictName(Spot.Check('  ', True, 5, '  List.Add()', 11, False, False)), 'nur Leerzeichen');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.OtherView),
    VerdictName(Spot.Check(Snippet, False, 5, '  List.Add()', 11, False, False)));
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.OtherLine),
    VerdictName(Spot.Check(Snippet, True, 6, '  List.Add()', 11, False, False)));
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.LineChanged),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add(X)', 12, False, False)), 'in der Klammer getippt');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.LineChanged),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add();', 11, False, False)), 'hinter der Klammer geändert');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.LineChanged),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add(', 11, False, False)), '")" gelöscht');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.CaretMoved),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add()', 12, False, False)), 'hinter der ")"');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.CaretMoved),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add()', 10, False, False)), 'vor der "("');
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.PlaceholdersRunning),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add()', 11, True, False)));
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.ListOpen),
    VerdictName(Spot.Check(Snippet, True, 5, '  List.Add()', 11, False, True)));
  // Der leere Text geht allem vor: Ohne Platzhalter gibt es nichts zu verwerfen.
  Assert.AreEqual(VerdictName(TDpccArgumentsVerdict.NoSnippet),
    VerdictName(Spot.Check('', False, 6, '', 0, True, True)));
end;

procedure TDpccParenthesesTests.ArgumentsBodyEndsBehindParen;
var
  Expansion: TDpccPlaceholderExpansion;
begin
  Assert.AreEqual('${1:Kunde}, ${2:Index})$0', TDpccArgumentSpot.Body('${1:Kunde}, ${2:Index}'));
  Expansion := TDpccPlaceholderText.Expand(TDpccArgumentSpot.Body('${1:Kunde}, ${2:Index}'), '', #13#10);
  Assert.AreEqual('Kunde, Index)', Expansion.Text);
  Assert.AreEqual(3, Integer(Length(Expansion.Stops)));
  Assert.AreEqual(1, Expansion.Stops[0].Number);
  Assert.AreEqual(0, Expansion.Stops[0].Start);
  Assert.AreEqual(5, Expansion.Stops[0].Length);
  Assert.AreEqual(2, Expansion.Stops[1].Number);
  Assert.AreEqual(7, Expansion.Stops[1].Start);
  Assert.AreEqual(5, Expansion.Stops[1].Length);
  // Endposition hinter der ")": Enter und Tab nach dem letzten Platzhalter springen dorthin.
  Assert.AreEqual(0, Expansion.Stops[2].Number);
  Assert.AreEqual(13, Expansion.Stops[2].Start);
  Assert.IsTrue(Expansion.HasPlaceholders);
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccParenthesesTests);

end.
