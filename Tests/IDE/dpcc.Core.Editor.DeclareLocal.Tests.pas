unit dpcc.Core.Editor.DeclareLocal.Tests;

// Lokale Variable aus Zuweisung deklarieren, Teil des Befehls „Anweisung vervollständigen“ ohne Open Tools API
// (dpcc.Core.Editor.DeclareLocal): Antwort von dpcc/declareLocal lesen, mit dem Ergebnis von TDpccCompleteStatement
// zu einem Rückgängig-Schritt zusammenführen (Reihenfolge, Schreibmarke, Ablehnung unsicherer Fälle) und der
// Schalter DeclareLocal, den OK nicht schreibt.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccDeclareLocalTests = class
  public
    /// <summary>Mit „Anweisung vervollständigen“: Deklaration zuerst, Schreibmarke zwei Zeilen tiefer.</summary>
    [Test]
    procedure MergesWithStatementCompletion;
    /// <summary>Ohne Änderung von „Anweisung vervollständigen“: nur die Deklaration, Schreibmarke bleibt in ihrer
    /// Zeile.</summary>
    [Test]
    procedure MergesDeclarationAlone;
    [Test]
    procedure RejectsEditsAtOrBelowCursorLine;
    [Test]
    procedure RejectsOverlapWithStatementEdits;
    [Test]
    procedure RejectsUnsortedEdits;
    [Test]
    procedure ReadsEditsFromJson;
    [Test]
    procedure RejectsUnreadableJson;
    [Test]
    procedure CountsLineShift;
    /// <summary>OrderedBefore: aufsteigend, ohne Überschneidung, alles vor der Zeile.</summary>
    [Test]
    procedure ChecksOrderBeforeLine;
    /// <summary>DeclareLocal ist nur ein Registry-Wert: weder gespeichert (OK) noch nur gelesen (Load).</summary>
    [Test]
    procedure SwitchIsNotStoredByOptionsPage;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Editor.CompleteStatement,
  dpcc.Core.Editor.DeclareLocal,
  dpcc.Core.Settings.Plugin,
  dpcc.Tests.Settings;

const
  CRLF = #13#10;

function Edit(AStartLine, AStartCharacter, AEndLine, AEndCharacter: Integer; const ANewText: string): TDpccTextEdit;
begin
  Result.StartLine := AStartLine;
  Result.StartCharacter := AStartCharacter;
  Result.EndLine := AEndLine;
  Result.EndCharacter := AEndCharacter;
  Result.NewText := ANewText;
end;

/// <summary>Einfügung des var-Abschnitts mit "Wert: Integer;" vor Zeile ALine.</summary>
function VarBefore(ALine: Integer): TDpccTextEdit;
begin
  Result := Edit(ALine, 0, ALine, 0, 'var' + CRLF + '  Wert: Integer;' + CRLF);
end;

procedure TDpccDeclareLocalTests.MergesWithStatementCompletion;
const
  cText = 'unit Haupt;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure P;' + CRLF + 'begin' + CRLF +
    '  Wert := 5' + CRLF + 'end;' + CRLF + 'end.';
var
  mStatement, mMerged: TDpccStatementCompletion;
  mExpected: string;
begin
  mStatement := TDpccCompleteStatement.Complete(cText, 5, 11);
  Assert.IsTrue(mStatement.Changed, 'Anweisung vervollständigen ändert');
  mMerged := TDpccDeclareLocal.Merge(mStatement, [VarBefore(4)], 5, 11);
  Assert.AreEqual(Length(mStatement.Edits) + 1, Length(mMerged.Edits));
  Assert.AreEqual(mStatement.CursorLine + 2, mMerged.CursorLine);
  Assert.AreEqual(mStatement.CursorCharacter, mMerged.CursorCharacter);
  mExpected := StringReplace(TDpccCompleteStatement.Apply(cText, mStatement), 'procedure P;' + CRLF,
    'procedure P;' + CRLF + 'var' + CRLF + '  Wert: Integer;' + CRLF, []);
  Assert.AreEqual(mExpected, TDpccCompleteStatement.Apply(cText, mMerged));
end;

procedure TDpccDeclareLocalTests.MergesDeclarationAlone;
var
  mMerged: TDpccStatementCompletion;
begin
  mMerged := TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), [VarBefore(4)], 5, 12);
  Assert.IsTrue(mMerged.Changed);
  Assert.AreEqual(1, Length(mMerged.Edits));
  Assert.AreEqual(7, mMerged.CursorLine);
  Assert.AreEqual(12, mMerged.CursorCharacter);
end;

procedure TDpccDeclareLocalTests.RejectsEditsAtOrBelowCursorLine;
begin
  Assert.IsFalse(TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), [VarBefore(5)], 5, 12).Changed,
    'Zeile der Schreibmarke');
  Assert.IsFalse(TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), [VarBefore(7)], 5, 12).Changed,
    'darunter');
  Assert.IsFalse(TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), nil, 5, 12).Changed, 'ohne');
end;

procedure TDpccDeclareLocalTests.RejectsOverlapWithStatementEdits;
var
  mStatement, mMerged: TDpccStatementCompletion;
begin
  mStatement := Default(TDpccStatementCompletion);
  mStatement.Edits := [Edit(3, 0, 3, 0, ';')];
  mStatement.CursorLine := 5;
  mMerged := TDpccDeclareLocal.Merge(mStatement, [VarBefore(4)], 5, 12);
  Assert.AreEqual(1, Length(mMerged.Edits));
  Assert.AreEqual(';', mMerged.Edits[0].NewText);
  Assert.AreEqual(5, mMerged.CursorLine);
end;

procedure TDpccDeclareLocalTests.RejectsUnsortedEdits;
begin
  Assert.IsFalse(TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), [VarBefore(4), Edit(1, 0, 1, 0, 'x')],
    5, 12).Changed, 'absteigend');
  Assert.IsFalse(TDpccDeclareLocal.Merge(Default(TDpccStatementCompletion), [Edit(2, 5, 2, 1, 'x')], 5, 12).Changed,
    'Ende vor Anfang');
end;

procedure TDpccDeclareLocalTests.ReadsEditsFromJson;
var
  mValue: TJSONValue;
  mEdits: TArray<TDpccTextEdit>;
begin
  mValue := TJSONObject.ParseJSONValue('{"name":"Wert","type":"Integer","edits":[' +
    '{"range":{"start":{"line":1,"character":4},"end":{"line":1,"character":4}},"newText":", Basis"},' +
    '{"range":{"start":{"line":4,"character":0},"end":{"line":4,"character":0}},"newText":"var\r\n  W: T;\r\n"}]}');
  try
    mEdits := TDpccDeclareLocal.EditsFromJson(mValue);
  finally
    mValue.Free;
  end;
  Assert.AreEqual(2, Length(mEdits));
  Assert.AreEqual(1, mEdits[0].StartLine);
  Assert.AreEqual(4, mEdits[0].EndCharacter);
  Assert.AreEqual(', Basis', mEdits[0].NewText);
  Assert.AreEqual('var' + CRLF + '  W: T;' + CRLF, mEdits[1].NewText);
end;

procedure TDpccDeclareLocalTests.RejectsUnreadableJson;
var
  mValue: TJSONValue;
begin
  Assert.AreEqual(0, Length(TDpccDeclareLocal.EditsFromJson(nil)), 'nil');
  mValue := TJSONNull.Create;
  try
    Assert.AreEqual(0, Length(TDpccDeclareLocal.EditsFromJson(mValue)), 'null');
  finally
    mValue.Free;
  end;
  mValue := TJSONObject.ParseJSONValue('{"edits":[{"range":{"start":{"line":1,"character":4},' +
    '"end":{"line":1,"character":4}}}]}');
  try
    Assert.AreEqual(0, Length(TDpccDeclareLocal.EditsFromJson(mValue)), 'ohne newText');
  finally
    mValue.Free;
  end;
end;

procedure TDpccDeclareLocalTests.CountsLineShift;
begin
  Assert.AreEqual(2, TDpccDeclareLocal.LineShift([VarBefore(4)]));
  Assert.AreEqual(1, TDpccDeclareLocal.LineShift([Edit(2, 9, 2, 9, #10'  W: T;')]), 'LF');
  Assert.AreEqual(0, TDpccDeclareLocal.LineShift([Edit(1, 4, 1, 4, ', Basis')]), 'in der Zeile');
  Assert.AreEqual(-2, TDpccDeclareLocal.LineShift([Edit(1, 0, 3, 0, '')]), 'entfernt');
end;

procedure TDpccDeclareLocalTests.ChecksOrderBeforeLine;
begin
  Assert.IsTrue(TDpccDeclareLocal.OrderedBefore([VarBefore(4)], 5), 'davor');
  Assert.IsTrue(TDpccDeclareLocal.OrderedBefore([Edit(1, 4, 1, 4, ', Basis'), VarBefore(4)], 5), 'zwei aufsteigend');
  Assert.IsFalse(TDpccDeclareLocal.OrderedBefore([VarBefore(5)], 5), 'in der Zeile');
  Assert.IsFalse(TDpccDeclareLocal.OrderedBefore([VarBefore(4), Edit(1, 4, 1, 4, ', Basis')], 5), 'absteigend');
  Assert.IsFalse(TDpccDeclareLocal.OrderedBefore([Edit(3, 2, 2, 0, '')], 5), 'Ende vor Anfang');
end;

procedure TDpccDeclareLocalTests.SwitchIsNotStoredByOptionsPage;
begin
  Assert.AreEqual('DeclareLocal', TDpccPluginSettings.cDeclareLocalName);
  Assert.IsFalse(MatchText(TDpccPluginSettings.cDeclareLocalName, TDpccPluginSettings.StoredNames), 'gespeichert');
  Assert.IsFalse(MatchText(TDpccPluginSettings.cDeclareLocalName, TDpccPluginSettings.ReadOnlyNames),
    'nur gelesen');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccDeclareLocalTests);

end.
