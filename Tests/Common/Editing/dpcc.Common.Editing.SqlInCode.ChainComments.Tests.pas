unit dpcc.Common.Editing.SqlInCode.ChainComments.Tests;

// Kette über Zeilen mit Kommentaren (r6): Steht vor FieldByName('…') ohne Datenmenge über Leerraum, Zeilenwechsel und
// Kommentare hinweg ein Punkt ("X := qryB. // Feld" und darunter "FieldByName('"), gehört der Aufruf zu dieser Kette
// und nicht zum Ziel von "with qryA do" (TDataFieldNames.WithCallAt, WithMemberCallAt). Alle drei Formen ("//",
// "{ }", "(* *)") hinter dem Punkt, in eigener Zeile, zwischen Punkt und Name in derselben Zeile und über Zeilen.
// Grenzen: Ohne Punkt davor bleibt es ein Aufruf ohne Datenmenge; ein Punkt im Kommentar zählt nicht; "//" und "{" in
// einem String beginnen keinen Kommentar. In den Quelltexten steht "|" für die Schreibmarke.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TChainCommentTests = class
  public
    /// <summary>"qryB. // Feld" am Zeilenende, darunter FieldByName('|'): kein Aufruf ohne Datenmenge.</summary>
    [Test]
    procedure LineCommentAfterDot;
    /// <summary>"qryB. { Feld }" bzw. "qryB. (* Feld *)" am Zeilenende oder als eigene Zeile vor dem Aufruf.</summary>
    [Test]
    procedure BlockCommentsAfterDot;
    /// <summary>Kommentar zwischen Punkt und Name in derselben Zeile ("qryB.{ Feld }FieldByName('|')",
    /// "qryB. (* Feld *) FieldByName('|')") und am Anfang der nächsten Zeile.</summary>
    [Test]
    procedure CommentBetweenDotAndName;
    /// <summary>Kommentar in Klammern über zwei Zeilen zwischen Punkt und Name.</summary>
    [Test]
    procedure BlockCommentOverLines;
    /// <summary>Hinter dem Literal (".As"): WithMemberCallAt ebenso; ohne Punkt vor dem Kommentar das Ziel des with.
    /// </summary>
    [Test]
    procedure MemberCallAfterComment;
    /// <summary>Grenzen: Ein Kommentar ohne Punkt davor ändert nichts (Ziel des with); ein Punkt im Kommentar zählt
    /// nicht; "//" bzw. "{" in einem String beginnen keinen Kommentar.</summary>
    [Test]
    procedure CommentWithoutDotKeepsWithTarget;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Editing.DataFieldNames;

/// <summary>AText ohne das Zeichen "|"; ALine, ACharacter: seine Stelle (0-basiert).</summary>
procedure Locate(const ASource: string; out AText: string; out ALine, ACharacter: Integer);
var
  mMarker, mIndex: Integer;
begin
  mMarker := Pos('|', ASource);
  AText := Copy(ASource, 1, mMarker - 1) + Copy(ASource, mMarker + 1, MaxInt);
  ALine := 0;
  ACharacter := 0;
  for mIndex := 1 to mMarker - 1 do
  begin
    if ASource[mIndex] = #10 then
    begin
      Inc(ALine);
      ACharacter := 0;
    end
    else
    begin
      Inc(ACharacter);
    end;
  end;
end;

/// <summary>Unit mit AStatements im Rumpf von TForm1.Lade; AStatements enthält "|".</summary>
function InBody(const AStatements: string): string;
begin
  Result :=
    'unit Unit1;'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    'begin'#13#10 +
    AStatements +
    'end;'#13#10 +
    #13#10 +
    'end.'#13#10;
end;

/// <summary>WithCallAt an der Schreibmarke im Rumpf mit AStatements.</summary>
function WithCallOf(const AStatements: string; out ACall: TDataNameCall): Boolean;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(InBody(AStatements), mText, mLine, mCharacter);
  Result := TDataFieldNames.WithCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mText, mLine, ACall);
end;

/// <summary>WithMemberCallAt an der Schreibmarke im Rumpf mit AStatements.</summary>
function WithMemberCallOf(const AStatements: string; out ACall: TDataNameCall): Boolean;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(InBody(AStatements), mText, mLine, mCharacter);
  Result := TDataFieldNames.WithMemberCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mText, mLine,
    ACall);
end;

const
  cWith = '  with qryA do'#13#10;
  cCall = '      FieldByName(''|'').AsString;'#13#10;

{ TChainCommentTests }

procedure TChainCommentTests.LineCommentAfterDot;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. // Feld'#13#10 + cCall, mCall), '// hinter dem Punkt');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.// Feld'#13#10 + cCall, mCall), '// direkt am Punkt');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. // Feld'#13#10'      // noch einer'#13#10#13#10 +
    '      ParamByName(''|'');'#13#10, mCall), '// und weitere Kommentarzeile, Leerzeile');
end;

procedure TChainCommentTests.BlockCommentsAfterDot;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. { Feld }'#13#10 + cCall, mCall), '{ } am Zeilenende');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. (* Feld *)'#13#10 + cCall, mCall), '(* *) am Zeilenende');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.'#13#10'      { Feld }'#13#10 + cCall, mCall),
    '{ } als eigene Zeile');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.'#13#10'      (* Feld *)'#13#10 +
    '      Fields.FieldByName(''|'');'#13#10, mCall), '(* *) als eigene Zeile, Fields.');
end;

procedure TChainCommentTests.CommentBetweenDotAndName;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.{ Feld }FieldByName(''|'').AsString;'#13#10, mCall),
    '{ } ohne Leerraum');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. (* Feld *) FieldByName(''|'').AsString;'#13#10, mCall),
    '(* *) mit Leerraum');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.'#13#10'      { Feld } FieldByName(''|'').AsString;'#13#10,
    mCall), '{ } am Anfang der nächsten Zeile');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB.'#13#10'      (* Feld *) FieldByName(''|'').AsString;'#13#10,
    mCall), '(* *) am Anfang der nächsten Zeile');
end;

procedure TChainCommentTests.BlockCommentOverLines;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. { Feld'#13#10'      über zwei Zeilen }'#13#10 + cCall, mCall),
    '{ } über zwei Zeilen');
  Assert.IsFalse(WithCallOf(cWith + '    X := qryB. (* Feld'#13#10'      über zwei Zeilen *) ' +
    'FieldByName(''|'').AsString;'#13#10, mCall), '(* *) über zwei Zeilen, Name dahinter');
end;

procedure TChainCommentTests.MemberCallAfterComment;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithMemberCallOf(cWith + '    X := qryB. // Feld'#13#10'      FieldByName(''Preis'').As|'#13#10,
    mCall), '//');
  Assert.IsFalse(WithMemberCallOf(cWith + '    X := qryB.{ Feld }FieldByName(''Preis'').As|'#13#10, mCall),
    '{ } in derselben Zeile');
  Assert.IsFalse(WithMemberCallOf(cWith + '    X := qryB. (* Feld *)'#13#10'      FieldByName(''Preis'').As|'#13#10,
    mCall), '(* *)');
  // Ohne Punkt vor dem Kommentar: das Ziel des with.
  Assert.IsTrue(WithMemberCallOf(cWith + '    X := // Feld'#13#10'      FieldByName(''Preis'').As|'#13#10, mCall),
    'ohne Punkt');
  Assert.AreEqual('qryA', mCall.DataSet);
end;

procedure TChainCommentTests.CommentWithoutDotKeepsWithTarget;
const
  cBegin = '  with qryA do'#13#10'  begin'#13#10;
  cEnd = '    FieldByName(''|'');'#13#10'  end;'#13#10;
var
  mCall: TDataNameCall;
begin
  // Kommentar ohne Punkt davor.
  Assert.IsTrue(WithCallOf(cWith + '    X := // Feld'#13#10 + cCall, mCall), ':= und //');
  Assert.AreEqual('qryA', mCall.DataSet);
  Assert.IsTrue(WithCallOf(cWith + '    X := Trim( { Feld }'#13#10'      FieldByName(''|'').AsString);'#13#10, mCall),
    '( und { }');
  Assert.AreEqual('qryA', mCall.DataSet);
  // Ein Punkt im Kommentar zählt nicht.
  Assert.IsTrue(WithCallOf(cBegin + '    X := 1; // Ende.'#13#10 + cEnd, mCall), 'Punkt in //');
  Assert.AreEqual('qryA', mCall.DataSet);
  Assert.IsTrue(WithCallOf(cBegin + '    X := 1; { qryB. }'#13#10 + cEnd, mCall), 'Punkt in { }');
  Assert.AreEqual('qryA', mCall.DataSet);
  Assert.IsTrue(WithCallOf(cBegin + '    X := 1; (* qryB. *)'#13#10 + cEnd, mCall), 'Punkt in (* *)');
  Assert.AreEqual('qryA', mCall.DataSet);
  // "//" und "{" in einem String beginnen keinen Kommentar: Der Punkt hinter qryB zählt.
  Assert.IsFalse(WithCallOf(cWith + '    X := ''http://a'' + qryB.'#13#10 + cCall, mCall), '// im String');
  Assert.IsFalse(WithCallOf(cWith + '    X := ''{'' + qryB.'#13#10 + cCall, mCall), '{ im String');
end;

initialization
  TDUnitX.RegisterTestFixture(TChainCommentTests);

end.
