unit dpcc.Common.Editing.SqlInCode.WithBlock.Tests;

// Tests für "with Q do" beim SQL im Quelltext (TSqlInCode.Find, TSqlInCode.WithTarget) und beim Erkennen von
// FieldByName('…') ohne Datenmenge davor (TDataFieldNames.WithCallAt, WithMemberCallAt), dazu die Zeile der
// Zuweisung (TCodeSql.Line). Im Zweifel (mehrere Ziele, inneres with mit anderem Ziel, Ziel ist kein Name) gibt es
// keine Namen. In den Quelltexten steht "|" für die Schreibmarke.

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TSqlInCode.Find im Rumpf von "with Q do" und TCodeSql.Line.</summary>
  [TestFixture]
  TSqlInCodeWithTests = class
  public
    /// <summary>SQL.Text, SQL.Clear/SQL.Add und Open('…') ohne Q davor im Block von "with Q do".</summary>
    [Test]
    procedure WithBlockCountsBareAssignments;
    /// <summary>Ohne begin endet das with mit der Anweisung; danach zählt ein SQL ohne Q nicht mehr.</summary>
    [Test]
    procedure WithStatementEndsAtSemicolon;
    /// <summary>"with Self.Q do" gilt für Q, "with DM.Q do" nur für DM.Q.</summary>
    [Test]
    procedure WithSelfAndOwnerChain;
    /// <summary>Ein with mit anderem Ziel ändert die Anweisung von Q nicht.</summary>
    [Test]
    procedure OtherTargetDoesNotCount;
    /// <summary>"with Q, Q2 do" und ein inneres with mit anderem Ziel: Text danach unbekannt, keine Spalten.
    /// </summary>
    [Test]
    procedure UnclearTargetMakesTextUnknown;
    /// <summary>Ende des with: else ohne eigenes if, end und until eines äußeren Blocks, except/finally.</summary>
    [Test]
    procedure WithEndsWithEnclosingStatement;
    /// <summary>Zeile der Anweisung, mit der der gültige Text beginnt; -1 ohne Fund.</summary>
    [Test]
    procedure LineOfStartingStatement;
  end;

  /// <summary>TSqlInCode.WithTarget.</summary>
  [TestFixture]
  TSqlInCodeWithTargetTests = class
  public
    [Test]
    procedure SingleNameIsTheTarget;
    /// <summary>Mehrere Ziele, Aufruf, Typumwandlung, Index, Self allein: kein Ziel.</summary>
    [Test]
    procedure UnclearTargetsGiveNone;
    /// <summary>Nach dem Ende des with und außerhalb einer Routine: kein Ziel; das innerste with gilt.</summary>
    [Test]
    procedure OnlyOpenInnermostWith;
  end;

  /// <summary>TDataFieldNames.WithCallAt und WithMemberCallAt.</summary>
  [TestFixture]
  TWithCallTests = class
  public
    [Test]
    procedure BareCallTakesWithTarget;
    /// <summary>Fields. und Params. vor dem Aufruf; ParamByName und FindParam sind Parameternamen.</summary>
    [Test]
    procedure FieldsAndParamsPrefix;
    /// <summary>Aufruf mit Objekt davor, ohne with, mit mehreren Zielen: False.</summary>
    [Test]
    procedure OtherCallsAreNotWithCalls;
    /// <summary>"FieldByName('Preis').As" ohne Datenmenge davor.</summary>
    [Test]
    procedure MemberCallInWith;
    /// <summary>"Q2. FieldByName(" (Leerraum nach dem Punkt) gehört zu Q2, nicht zum Ziel des with; Leerraum nach
    /// anderem als einem Punkt ändert nichts.</summary>
    [Test]
    procedure SpaceAfterDotIsNoBareCall;
    /// <summary>Endet die Codezeile davor mit einem Punkt ("X := qryB." und darunter "FieldByName('"), gehört der
    /// Aufruf zu dieser Kette, nicht zum Ziel des with; Leerzeilen und Kommentarzeilen dazwischen zählen nicht.
    /// </summary>
    [Test]
    procedure ChainOverTwoLinesIsNoBareCall;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Editing.SqlInCode,
  dpcc.Common.Editing.SqlText,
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

/// <summary>Wie InBody, danach Q.FieldByName('|').</summary>
function InRoutine(const AStatements: string): string;
begin
  Result := InBody(AStatements + '  Q.FieldByName(''|'').AsString;'#13#10);
end;

function FindAt(const ASource, ADataSet: string): TCodeSql;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(ASource, mText, mLine, mCharacter);
  Result := TSqlInCode.Find(mText, mLine, mCharacter, ADataSet);
end;

function TargetAt(const ASource: string; out ATarget: string): Boolean;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(ASource, mText, mLine, mCharacter);
  Result := TSqlInCode.WithTarget(mText, mLine, mCharacter, ATarget);
end;

/// <summary>TDataFieldNames.WithCallAt an "|" in AStatements (Rumpf von TForm1.Lade).</summary>
function WithCallOf(const AStatements: string; out ACall: TDataNameCall): Boolean;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(InBody(AStatements), mText, mLine, mCharacter);
  Result := TDataFieldNames.WithCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mText, mLine, ACall);
end;

function Columns(const ACode: TCodeSql): string;
var
  mStar: Boolean;
begin
  Result := string.Join(' ', TDataFieldNames.SelectColumns(ACode.ColumnSql, mStar));
end;

function Params(const ACode: TCodeSql): string;
begin
  Result := string.Join(' ', TSqlText.Params(ACode.ParamSql));
end;

{ TSqlInCodeWithTests }

procedure TSqlInCodeWithTests.WithBlockCountsBareAssignments;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A, B from T where Id = :Id'';'#13#10 +
    '    Open;'#13#10 +
    '  end;'#13#10), 'Q');
  Assert.IsTrue(mCode.Found, 'SQL.Text');
  Assert.AreEqual('A B', Columns(mCode));
  Assert.AreEqual('Id', Params(mCode));
  mCode := FindAt(InRoutine(
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Clear;'#13#10 +
    '    SQL.Add(''select C, D'');'#13#10 +
    '    SQL.Add(''from T where D = :D'');'#13#10 +
    '  end;'#13#10), 'Q');
  Assert.AreEqual('C D', Columns(mCode), 'Clear und Add');
  Assert.AreEqual('D', Params(mCode));
  mCode := FindAt(InRoutine('  with Q do Open(''select E from T'');'#13#10), 'Q');
  Assert.AreEqual('E', Columns(mCode), 'Open mit Text');
  mCode := FindAt(InRoutine('  with Q do CommandText := ''select F from T'';'#13#10), 'Q');
  Assert.AreEqual('F', Columns(mCode), 'CommandText');
  // Mit Q davor gilt im with weiterhin.
  mCode := FindAt(InRoutine('  with Q do Q.SQL.Text := ''select G from T'';'#13#10), 'Q');
  Assert.AreEqual('G', Columns(mCode), 'Q. im with');
end;

procedure TSqlInCodeWithTests.WithStatementEndsAtSemicolon;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  with Q do SQL.Text := ''select A from T'';'#13#10 +
    '  SQL.Text := ''select X from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode));
  mCode := FindAt(InRoutine(
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A from T'';'#13#10 +
    '  end;'#13#10 +
    '  SQL.Add(''select X from T'');'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'nach dem end');
  // while … do begin … end gehört samt Block zur Anweisung des with.
  mCode := FindAt(InRoutine(
    '  with Q do while not Eof do'#13#10 +
    '  begin'#13#10 +
    '    Next;'#13#10 +
    '    SQL.Text := ''select B from T'';'#13#10 +
    '  end;'#13#10), 'Q');
  Assert.AreEqual('B', Columns(mCode), 'Block einer inneren Anweisung');
end;

procedure TSqlInCodeWithTests.WithSelfAndOwnerChain;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine('  with Self.Q do SQL.Text := ''select A from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'Self.');
  mCode := FindAt(InRoutine('  with DM.Q do SQL.Text := ''select B from T'';'#13#10), 'DM.Q');
  Assert.AreEqual('B', Columns(mCode), 'DM.Q');
  mCode := FindAt(InRoutine('  with DM.Q do SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.IsFalse(mCode.Found, 'DM.Q ist nicht Q');
end;

procedure TSqlInCodeWithTests.OtherTargetDoesNotCount;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  with Q2 do SQL.Text := ''select Z from T'';'#13#10 +
    '  with Q2, Q3 do SQL.Text := ''select Y from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode));
  mCode := FindAt(InRoutine('  with Q2 do SQL.Text := ''select Z from T'';'#13#10), 'Q');
  Assert.IsFalse(mCode.Found);
end;

procedure TSqlInCodeWithTests.UnclearTargetMakesTextUnknown;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  with Q, Q2 do SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.IsTrue(mCode.Found, 'mehrere Ziele');
  Assert.AreEqual('', Columns(mCode));
  Assert.AreEqual(TSqlInCode.cUnknownPiece, mCode.Text);
  mCode := FindAt(InRoutine(
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A from T'';'#13#10 +
    '    with edName do SQL.Text := ''select B from T'';'#13#10 +
    '  end;'#13#10), 'Q');
  Assert.IsTrue(mCode.Found, 'inneres with');
  Assert.AreEqual('', Columns(mCode));
  // Mit Q davor ist es wieder eindeutig.
  mCode := FindAt(InRoutine(
    '  with Q, Q2 do SQL.Text := ''select B from T'';'#13#10 +
    '  Q.SQL.Text := ''select C from T'';'#13#10), 'Q');
  Assert.AreEqual('C', Columns(mCode), 'danach mit Q.');
end;

procedure TSqlInCodeWithTests.WithEndsWithEnclosingStatement;
var
  mCode: TCodeSql;
begin
  // else gehört zum if im with.
  mCode := FindAt(InRoutine(
    '  with Q do if X then SQL.Text := ''select A from T'' else SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('B', Columns(mCode), 'if im with');
  // else gehört zum if außen: Es beendet das with.
  mCode := FindAt(InRoutine(
    '  if X then with Q do SQL.Text := ''select A from T'' else SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'if außen');
  // end eines äußeren Blocks.
  mCode := FindAt(InRoutine(
    '  if X then begin with Q do SQL.Text := ''select A from T'' end;'#13#10 +
    '  SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'end außen');
  // until eines äußeren repeat.
  mCode := FindAt(InRoutine(
    '  repeat with Q do SQL.Text := ''select A from T'' until X;'#13#10 +
    '  SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'until außen');
  // try … finally … end als Anweisung des with.
  mCode := FindAt(InRoutine(
    '  with Q do try SQL.Text := ''select A from T''; finally Close; end;'#13#10 +
    '  SQL.Text := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'try im with');
  // finally eines äußeren try.
  mCode := FindAt(InRoutine(
    '  try with Q do SQL.Text := ''select A from T'' finally SQL.Text := ''select B from T''; end;'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode), 'finally außen');
end;

procedure TSqlInCodeWithTests.LineOfStartingStatement;
var
  mCode: TCodeSql;
begin
  // Zeile 8 ist die erste Zeile im Rumpf von TForm1.Lade (0-basiert).
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.Open;'#13#10), 'Q');
  Assert.AreEqual(8, mCode.Line, 'SQL.Text');
  mCode := FindAt(InRoutine(
    '  Q.SQL.Clear;'#13#10 +
    '  Q.SQL.Add(''select A'');'#13#10 +
    '  Q.SQL.Add(''from T'');'#13#10), 'Q');
  Assert.AreEqual(9, mCode.Line, 'erstes Add nach Clear');
  mCode := FindAt(InRoutine(
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A from T'';'#13#10 +
    '  end;'#13#10), 'Q');
  Assert.AreEqual(10, mCode.Line, 'im with');
  mCode := FindAt(InRoutine(''), 'Q');
  Assert.AreEqual(-1, mCode.Line, 'ohne Fund');
end;

{ TSqlInCodeWithTargetTests }

procedure TSqlInCodeWithTargetTests.SingleNameIsTheTarget;
var
  mTarget: string;
begin
  Assert.IsTrue(TargetAt(InBody('  with Q do X := FieldByName(''|'').AsString;'#13#10), mTarget));
  Assert.AreEqual('Q', mTarget);
  Assert.IsTrue(TargetAt(InBody('  with Self.Q do'#13#10'  begin'#13#10'    Open;'#13#10'    X := |'#13#10 +
    '  end;'#13#10), mTarget), 'Self.');
  Assert.AreEqual('Q', mTarget);
  Assert.IsTrue(TargetAt(InBody('  with DM.Q do X := |'#13#10), mTarget), 'DM.Q');
  Assert.AreEqual('DM.Q', mTarget);
  // Eine lange Kette ist ein Name; als Datenmenge lehnt WithCallAt sie ab (TWithCallTests).
  Assert.IsTrue(TargetAt(InBody('  with A.B.C do X := |'#13#10), mTarget), 'lange Kette');
  Assert.AreEqual('A.B.C', mTarget);
end;

procedure TSqlInCodeWithTargetTests.UnclearTargetsGiveNone;
var
  mTarget: string;
begin
  Assert.IsFalse(TargetAt(InBody('  with Q, Q2 do X := |'#13#10), mTarget), 'mehrere');
  Assert.AreEqual('', mTarget);
  Assert.IsFalse(TargetAt(InBody('  with TFDQuery(Y) do X := |'#13#10), mTarget), 'Typumwandlung');
  Assert.IsFalse(TargetAt(InBody('  with TFDQuery.Create(nil) do X := |'#13#10), mTarget), 'Aufruf');
  Assert.IsFalse(TargetAt(InBody('  with Queries[0] do X := |'#13#10), mTarget), 'Index');
  Assert.IsFalse(TargetAt(InBody('  with Self do X := |'#13#10), mTarget), 'Self');
end;

procedure TSqlInCodeWithTargetTests.OnlyOpenInnermostWith;
var
  mTarget: string;
begin
  Assert.IsFalse(TargetAt(InBody('  with Q do Open;'#13#10'  X := |'#13#10), mTarget), 'nach ";"');
  Assert.IsFalse(TargetAt(InBody('  with Q do begin Open; end;'#13#10'  X := |'#13#10), mTarget), 'nach end');
  Assert.IsFalse(TargetAt(InBody('  X := |'#13#10), mTarget), 'ohne with');
  Assert.IsTrue(TargetAt(InBody('  with Q do with Q2 do X := |'#13#10), mTarget), 'innerstes');
  Assert.AreEqual('Q2', mTarget);
  Assert.IsTrue(TargetAt(InBody('  with Q do begin with Q2 do Open; X := |'#13#10'  end;'#13#10), mTarget),
    'inneres beendet');
  Assert.AreEqual('Q', mTarget);
  Assert.IsFalse(TargetAt('with Q do X := |', mTarget), 'außerhalb einer Routine');
end;

{ TWithCallTests }

procedure TWithCallTests.BareCallTakesWithTarget;
var
  mCall: TDataNameCall;
begin
  Assert.IsTrue(WithCallOf('  with Q do X := FieldByName(''Na|'').AsString;'#13#10, mCall));
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.AreEqual('', mCall.Owner);
  Assert.AreEqual('FieldByName', mCall.Method);
  Assert.AreEqual(Ord(TDataNameKind.Field), Ord(mCall.Kind));
  Assert.AreEqual('Na', mCall.Item);
  Assert.IsTrue(WithCallOf('  with DM.Q do'#13#10'  begin'#13#10'    FindField(''|'');'#13#10'  end;'#13#10, mCall),
    'DM.Q');
  Assert.AreEqual('DM', mCall.Owner);
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.AreEqual('DM.Q', mCall.DisplayName);
end;

procedure TWithCallTests.FieldsAndParamsPrefix;
var
  mCall: TDataNameCall;
begin
  Assert.IsTrue(WithCallOf('  with Q do Fields.FieldByName(''|'');'#13#10, mCall), 'Fields.');
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.AreEqual(Ord(TDataNameKind.Field), Ord(mCall.Kind));
  Assert.IsTrue(WithCallOf('  with Q do Params.ParamByName(''|'').AsInteger := 1;'#13#10, mCall), 'Params.');
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.AreEqual(Ord(TDataNameKind.Param), Ord(mCall.Kind));
  Assert.IsTrue(WithCallOf('  with Q do FindParam(''|'');'#13#10, mCall), 'FindParam');
  Assert.AreEqual(Ord(TDataNameKind.Param), Ord(mCall.Kind));
end;

procedure TWithCallTests.OtherCallsAreNotWithCalls;
var
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf('  with Q do Q2.FieldByName(''|'');'#13#10, mCall), 'mit Objekt');
  Assert.AreEqual('', mCall.DataSet);
  Assert.IsFalse(WithCallOf('  X := FieldByName(''|'');'#13#10, mCall), 'ohne with');
  Assert.IsFalse(WithCallOf('  with Q, Q2 do FieldByName(''|'');'#13#10, mCall), 'mehrere Ziele');
  Assert.IsFalse(WithCallOf('  with A.B.C do FieldByName(''|'');'#13#10, mCall), 'lange Kette');
  Assert.IsFalse(WithCallOf('  with Q do ShowMessage(''|'');'#13#10, mCall), 'anderer Aufruf');
  Assert.IsFalse(WithCallOf('  with Q do X := FieldByName(Name) + ''|'';'#13#10, mCall), 'anderes Literal');
end;

procedure TWithCallTests.MemberCallInWith;
var
  mText: string;
  mLine, mCharacter: Integer;
  mCall: TDataNameCall;
begin
  Locate(InBody('  with Q do X := FieldByName(''Preis'').As|'#13#10), mText, mLine, mCharacter);
  Assert.IsTrue(TDataFieldNames.WithMemberCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mText,
    mLine, mCall));
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.AreEqual('Preis', mCall.Content);
  Assert.AreEqual(Ord(TDataNameKind.Field), Ord(mCall.Kind));
  // Mit Objekt davor ist es kein Aufruf im with (MemberCallAt nimmt ihn).
  Locate(InBody('  with Q do X := Q2.FieldByName(''Preis'').As|'#13#10), mText, mLine, mCharacter);
  Assert.IsFalse(TDataFieldNames.WithMemberCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mText,
    mLine, mCall));
  Assert.IsTrue(TDataFieldNames.MemberCallAt(mText.Split([#10])[mLine].TrimRight([#13]), mCharacter, mCall));
  Assert.AreEqual('Q2', mCall.DataSet);
end;

procedure TWithCallTests.SpaceAfterDotIsNoBareCall;
var
  mText, mLineText: string;
  mLine, mCharacter: Integer;
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf('  with Q do Q2. FieldByName(''|'');'#13#10, mCall), 'Leerraum nach dem Punkt');
  Assert.IsFalse(WithCallOf('  with Q do Q2 .  FieldByName(''|'');'#13#10, mCall), 'Leerraum um den Punkt');
  Assert.IsFalse(WithCallOf('  with Q do Q2. Fields.FieldByName(''|'');'#13#10, mCall), 'vor Fields.');
  Assert.IsFalse(WithCallOf('  with Q do Q2.'#9'ParamByName(''|'');'#13#10, mCall), 'Tabulator nach dem Punkt');
  // Leerraum nach "do", "(" oder ":=" bleibt ein Aufruf ohne Datenmenge.
  Assert.IsTrue(WithCallOf('  with Q do  FieldByName(''|'');'#13#10, mCall), 'nach do');
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.IsTrue(WithCallOf('  with Q do X := Trim( FieldByName(''|'').AsString);'#13#10, mCall), 'nach (');
  Assert.AreEqual('Q', mCall.DataSet);
  Assert.IsTrue(WithCallOf('  with Q do X :=   Fields.FieldByName(''|'');'#13#10, mCall), 'Fields. nach :=');
  Assert.AreEqual('Q', mCall.DataSet);
  // Der Aufruf mit Objekt nimmt ihn.
  Locate(InBody('  with Q do Q2. FieldByName(''|'');'#13#10), mText, mLine, mCharacter);
  mLineText := mText.Split([#10])[mLine].TrimRight([#13]);
  Assert.IsTrue(TDataFieldNames.CallAt(mLineText, mCharacter, mCall));
  Assert.AreEqual('Q2', mCall.DataSet);
  // Dasselbe hinter dem Literal (".As").
  Locate(InBody('  with Q do X := Q2. FieldByName(''Preis'').As|'#13#10), mText, mLine, mCharacter);
  mLineText := mText.Split([#10])[mLine].TrimRight([#13]);
  Assert.IsFalse(TDataFieldNames.WithMemberCallAt(mLineText, mCharacter, mText, mLine, mCall));
  Assert.IsTrue(TDataFieldNames.MemberCallAt(mLineText, mCharacter, mCall));
  Assert.AreEqual('Q2', mCall.DataSet);
  Locate(InBody('  with Q do X := ( FieldByName(''Preis'').As|'#13#10), mText, mLine, mCharacter);
  mLineText := mText.Split([#10])[mLine].TrimRight([#13]);
  Assert.IsTrue(TDataFieldNames.WithMemberCallAt(mLineText, mCharacter, mText, mLine, mCall), 'nach (');
  Assert.AreEqual('Q', mCall.DataSet);
end;

procedure TWithCallTests.ChainOverTwoLinesIsNoBareCall;
var
  mText, mLineText: string;
  mLine, mCharacter: Integer;
  mCall: TDataNameCall;
begin
  Assert.IsFalse(WithCallOf('  with qryA do'#13#10'    X := qryB.'#13#10'      FieldByName(''|'').AsString;'#13#10,
    mCall), 'Punkt am Ende der Zeile davor');
  Assert.IsFalse(WithCallOf('  with qryA do'#13#10'    X := qryB .'#13#10#13#10'      Fields.FieldByName(''|'');'#13#10,
    mCall), 'mit Leerzeile und Fields.');
  Assert.IsFalse(WithCallOf('  with qryA do'#13#10'    X := qryB.'#13#10'      // Feld'#13#10 +
    '      ParamByName(''|'');'#13#10, mCall), 'mit Kommentarzeile');
  Locate(InBody('  with qryA do'#13#10'    X := qryB.'#13#10'      FieldByName(''Preis'').As|'#13#10), mText, mLine,
    mCharacter);
  mLineText := mText.Split([#10])[mLine].TrimRight([#13]);
  Assert.IsFalse(TDataFieldNames.WithMemberCallAt(mLineText, mCharacter, mText, mLine, mCall), 'hinter dem Literal');
  // Endet die Zeile davor anders, bleibt es ein Aufruf ohne Datenmenge.
  Assert.IsTrue(WithCallOf('  with qryA do'#13#10'    X :='#13#10'      FieldByName(''|'').AsString;'#13#10, mCall),
    'nach :=');
  Assert.AreEqual('qryA', mCall.DataSet);
  Assert.IsTrue(WithCallOf('  with qryA do'#13#10'    X := Trim('#13#10'      FieldByName(''|'').AsString);'#13#10,
    mCall), 'nach (');
  Assert.AreEqual('qryA', mCall.DataSet);
  Assert.IsTrue(WithCallOf('  with qryA do'#13#10'  begin'#13#10'    X := qryB.Name;'#13#10 +
    '    FieldByName(''|'');'#13#10'  end;'#13#10, mCall), 'nach ;');
  Assert.AreEqual('qryA', mCall.DataSet);
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlInCodeWithTests);
  TDUnitX.RegisterTestFixture(TSqlInCodeWithTargetTests);
  TDUnitX.RegisterTestFixture(TWithCallTests);

end.
