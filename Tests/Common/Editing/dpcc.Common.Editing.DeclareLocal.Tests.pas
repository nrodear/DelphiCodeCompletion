unit dpcc.Common.Editing.DeclareLocal.Tests;

// Lokale Variable aus Zuweisung deklarieren, Teil ohne Namensauflösung (dpcc.Common.Editing.DeclareLocal): Stelle
// "Name := Ausdruck;" in einer Routine samt aller Fälle ohne Stelle, Einfügestelle im var-Abschnitt bzw. neuer
// var-Abschnitt vor begin, Einrückung (Leerzeichen, Tabs, verschachtelte Routine), Zeilenende und Typtexte.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Editing.DeclareLocal;

type
  [TestFixture]
  TDeclareLocalEditingTests = class
  private
    /// <summary>Stelle in AText (Schreibmarke "|") nach AMode.</summary>
    function SiteIn(const AText: string; AMode: TDeclareLocalMode; out ASite: TDeclareLocalSite): Boolean;
    /// <summary>AText (Schreibmarke "|") nach Einfügen von "Name: ATypeText;"; '' ohne Stelle oder Einfügestelle.
    /// </summary>
    function Declared(const AText, ATypeText: string): string;
  public
    [Test]
    procedure FindsAssignmentInRoutine;
    [Test]
    procedure AssignmentWithoutSemicolon;
    /// <summary>Liste: nur direkt hinter dem Namen oder hinter dem Ende der Anweisung; Befehl: überall in der Zeile.
    /// </summary>
    [Test]
    procedure ListModeNeedsNameEndOrStatementEnd;
    [Test]
    procedure NoSiteOutsideRoutine;
    [Test]
    procedure NoSiteInsideWith;
    [Test]
    procedure NoSiteInsideAnonymousMethod;
    [Test]
    procedure NoSiteForResultSelfOrEscapedName;
    [Test]
    procedure NoSiteForQualifiedOrIndexedTarget;
    [Test]
    procedure NoSiteWithCodeAfterStatement;
    [Test]
    procedure NoSiteForValueOnNextLineOrEmptyValue;
    [Test]
    procedure NoSiteOnOtherLine;
    [Test]
    procedure AppendsToVarSectionWithItsIndent;
    [Test]
    procedure AppendsToLastVarSection;
    [Test]
    procedure NoInsertWhenCodeFollowsVarSection;
    [Test]
    procedure CreatesVarSectionBeforeBegin;
    [Test]
    procedure CreatesVarSectionInNestedRoutine;
    [Test]
    procedure CreatesVarSectionWithTabs;
    [Test]
    procedure KeepsLineBreakOfFile;
    [Test]
    procedure RejectsUndeclarableType;
    [Test]
    procedure DeclarableTypeTexts;
    [Test]
    procedure DeclarationText;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Text.Lines,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser;

const
  CRLF = #13#10;

/// <summary>Routine P mit ALocals (samt var, '' ohne) und Rumpf ABody in einer Unit.</summary>
function InUnit(const ALocals, ABody: string): string;
begin
  Result := 'unit Haupt;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure P;' + CRLF + ALocals +
    'begin' + CRLF + ABody + CRLF + 'end;' + CRLF + 'end.';
end;

/// <summary>Position der Schreibmarke "|" in AText; AClean ist AText ohne sie.</summary>
function MarkerOf(const AText: string; out AClean: string): TTextPosition;
var
  mMarker: Integer;
begin
  mMarker := Pos('|', AText);
  Assert.IsTrue(mMarker > 0, 'Schreibmarke fehlt');
  AClean := Copy(AText, 1, mMarker - 1) + Copy(AText, mMarker + 1, MaxInt);
  Result := TLineTable.Build(AClean).PositionAt(mMarker - 1);
end;

function TDeclareLocalEditingTests.SiteIn(const AText: string; AMode: TDeclareLocalMode;
  out ASite: TDeclareLocalSite): Boolean;
var
  mText: string;
  mPosition: TTextPosition;
  mTree: TSyntaxTree;
begin
  mPosition := MarkerOf(AText, mText);
  mTree := TPascalParser.Parse(mText);
  try
    Result := TDeclareLocal.SiteAt(mTree, mText, mPosition, AMode, ASite);
    // Knoten gehören dem Baum.
    ASite.Statement := nil;
    ASite.Value := nil;
    ASite.Routine := nil;
  finally
    mTree.Free;
  end;
end;

function TDeclareLocalEditingTests.Declared(const AText, ATypeText: string): string;
var
  mText: string;
  mPosition: TTextPosition;
  mTree: TSyntaxTree;
  mSite: TDeclareLocalSite;
  mEdit: TTextEdit;
  mLines: TLineTable;
  mStart, mEnd: Integer;
begin
  Result := '';
  mPosition := MarkerOf(AText, mText);
  mTree := TPascalParser.Parse(mText);
  try
    if TDeclareLocal.SiteAt(mTree, mText, mPosition, TDeclareLocalMode.Line, mSite) and
      TDeclareLocal.DeclarationEdit(mTree, mText, mSite, ATypeText, mEdit) then
    begin
      mLines := TLineTable.Build(mText);
      mStart := mLines.OffsetAt(mEdit.Range.StartPos);
      mEnd := mLines.OffsetAt(mEdit.Range.EndPos);
      Result := Copy(mText, 1, mStart) + mEdit.NewText + Copy(mText, mEnd + 1, MaxInt);
    end;
  finally
    mTree.Free;
  end;
end;

procedure TDeclareLocalEditingTests.FindsAssignmentInRoutine;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsTrue(SiteIn(InUnit('', '  Wert := 5;|'), TDeclareLocalMode.List, mSite));
  Assert.AreEqual('Wert', mSite.Name);
  Assert.AreEqual(5, mSite.NameRange.StartPos.Line);
  Assert.AreEqual(2, mSite.NameRange.StartPos.Character);
  Assert.AreEqual(6, mSite.NameRange.EndPos.Character);
  Assert.AreEqual(12, mSite.StatementEnd.Character, 'samt Semikolon');
end;

procedure TDeclareLocalEditingTests.AssignmentWithoutSemicolon;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsTrue(SiteIn(InUnit('', '  Wert := 5|'), TDeclareLocalMode.List, mSite));
  Assert.AreEqual(11, mSite.StatementEnd.Character);
  Assert.IsTrue(SiteIn(InUnit('', '  Wert := 5;  |'), TDeclareLocalMode.List, mSite), 'Leerraum dahinter');
end;

procedure TDeclareLocalEditingTests.ListModeNeedsNameEndOrStatementEnd;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsTrue(SiteIn(InUnit('', '  Wert| := 5;'), TDeclareLocalMode.List, mSite), 'hinter dem Namen');
  Assert.IsFalse(SiteIn(InUnit('', '  We|rt := 5;'), TDeclareLocalMode.List, mSite), 'im Namen');
  Assert.IsFalse(SiteIn(InUnit('', '  Wert := |5;'), TDeclareLocalMode.List, mSite), 'im Ausdruck');
  Assert.IsFalse(SiteIn(InUnit('', '|  Wert := 5;'), TDeclareLocalMode.List, mSite), 'Zeilenanfang');
  Assert.IsTrue(SiteIn(InUnit('', '  We|rt := 5;'), TDeclareLocalMode.Line, mSite), 'Befehl: im Namen');
  Assert.IsTrue(SiteIn(InUnit('', '|  Wert := 5;'), TDeclareLocalMode.Line, mSite), 'Befehl: Zeilenanfang');
end;

procedure TDeclareLocalEditingTests.NoSiteOutsideRoutine;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn('program Haupt;' + CRLF + 'begin' + CRLF + '  Wert := 5;|' + CRLF + 'end.',
    TDeclareLocalMode.Line, mSite), 'Hauptprogramm');
  Assert.IsFalse(SiteIn('unit Haupt;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'initialization' +
    CRLF + '  Wert := 5;|' + CRLF + 'end.', TDeclareLocalMode.Line, mSite), 'initialization');
end;

procedure TDeclareLocalEditingTests.NoSiteInsideWith;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  with Liste do' + CRLF + '    Wert := 5;|'), TDeclareLocalMode.Line, mSite));
  Assert.IsFalse(SiteIn(InUnit('', '  with Liste do' + CRLF + '  begin' + CRLF + '    Wert := 5;|' + CRLF +
    '  end;'), TDeclareLocalMode.Line, mSite), 'mit begin');
end;

procedure TDeclareLocalEditingTests.NoSiteInsideAnonymousMethod;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Run(procedure' + CRLF + '    begin' + CRLF + '      Wert := 5;|' + CRLF +
    '    end);'), TDeclareLocalMode.Line, mSite));
end;

procedure TDeclareLocalEditingTests.NoSiteForResultSelfOrEscapedName;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Result := 5;|'), TDeclareLocalMode.Line, mSite), 'Result');
  Assert.IsFalse(SiteIn(InUnit('', '  Self := nil;|'), TDeclareLocalMode.Line, mSite), 'Self');
  Assert.IsFalse(SiteIn(InUnit('', '  &Type := 5;|'), TDeclareLocalMode.Line, mSite), '&-Name');
end;

procedure TDeclareLocalEditingTests.NoSiteForQualifiedOrIndexedTarget;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Liste.Wert := 5;|'), TDeclareLocalMode.Line, mSite), 'qualifiziert');
  Assert.IsFalse(SiteIn(InUnit('', '  Werte[0] := 5;|'), TDeclareLocalMode.Line, mSite), 'Index');
  Assert.IsFalse(SiteIn(InUnit('', '  Wert^ := 5;|'), TDeclareLocalMode.Line, mSite), 'Dereferenz');
  Assert.IsFalse(SiteIn(InUnit('', '  if A then Wert := 5;|'), TDeclareLocalMode.Line, mSite), 'nicht am Anfang');
end;

procedure TDeclareLocalEditingTests.NoSiteWithCodeAfterStatement;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Wert := 5; Inc(Wert);|'), TDeclareLocalMode.Line, mSite));
  Assert.IsTrue(SiteIn(InUnit('', '  Wert := 5; // Anfang|'), TDeclareLocalMode.Line, mSite), 'Kommentar dahinter');
end;

procedure TDeclareLocalEditingTests.NoSiteForValueOnNextLineOrEmptyValue;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Wert :=|' + CRLF + '    5;'), TDeclareLocalMode.Line, mSite), 'nächste Zeile');
  Assert.IsFalse(SiteIn(InUnit('', '  Wert := ;|'), TDeclareLocalMode.Line, mSite), 'leer');
end;

procedure TDeclareLocalEditingTests.NoSiteOnOtherLine;
var
  mSite: TDeclareLocalSite;
begin
  Assert.IsFalse(SiteIn(InUnit('', '  Wert := 5;' + CRLF + '  |'), TDeclareLocalMode.Line, mSite), 'Leerzeile');
  Assert.IsFalse(SiteIn(InUnit('', '  Wert := 5;' + CRLF + '  Inc(Wert);|'), TDeclareLocalMode.Line, mSite),
    'Aufruf');
end;

procedure TDeclareLocalEditingTests.AppendsToVarSectionWithItsIndent;
begin
  Assert.AreEqual(InUnit('var' + CRLF + '    A: Integer;' + CRLF + '    Wert: Integer;' + CRLF, '  Wert := A;'),
    Declared(InUnit('var' + CRLF + '    A: Integer;' + CRLF, '  Wert := A;|'), 'Integer'));
  Assert.AreEqual(InUnit('var' + CRLF + '  A, B: string; // Namen' + CRLF + '  Wert: Double;' + CRLF,
    '  Wert := 1.5;'), Declared(InUnit('var' + CRLF + '  A, B: string; // Namen' + CRLF, '  Wert := 1.5;|'),
    'Double'), 'Kommentar dahinter bleibt');
end;

procedure TDeclareLocalEditingTests.AppendsToLastVarSection;
begin
  Assert.AreEqual(InUnit('var' + CRLF + '  A: Integer;' + CRLF + 'const' + CRLF + '  C = 1;' + CRLF + 'var' + CRLF +
    '  B: Integer;' + CRLF + '  Wert: Integer;' + CRLF, '  Wert := 5;'),
    Declared(InUnit('var' + CRLF + '  A: Integer;' + CRLF + 'const' + CRLF + '  C = 1;' + CRLF + 'var' + CRLF +
    '  B: Integer;' + CRLF, '  Wert := 5;|'), 'Integer'));
end;

procedure TDeclareLocalEditingTests.NoInsertWhenCodeFollowsVarSection;
begin
  Assert.AreEqual('', Declared(InUnit('var' + CRLF + '  A: Integer; const C = 1;' + CRLF, '  Wert := 5;|'),
    'Integer'), 'Code dahinter');
  Assert.AreEqual('', Declared(InUnit('var' + CRLF + '  A: Integer; { Anfang' + CRLF + '  Ende }' + CRLF,
    '  Wert := 5;|'), 'Integer'), 'mehrzeiliger Kommentar');
end;

procedure TDeclareLocalEditingTests.CreatesVarSectionBeforeBegin;
begin
  Assert.AreEqual(InUnit('var' + CRLF + '  Wert: Integer;' + CRLF, '  Wert := 5;'),
    Declared(InUnit('', '  Wert := 5;|'), 'Integer'));
  Assert.AreEqual(InUnit('var' + CRLF + '    Wert: string;' + CRLF, '    Wert := ''a'';'),
    Declared(InUnit('', '    Wert := ''a'';|'), 'string'), 'Stufe aus dem Rumpf');
end;

procedure TDeclareLocalEditingTests.CreatesVarSectionInNestedRoutine;
const
  cBefore = 'unit Haupt;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure P;' + CRLF + 'var' +
    CRLF + '  A: Integer;' + CRLF + CRLF + '  procedure Inner;' + CRLF;
  cAfter = '  begin' + CRLF + '    Wert := 5;' + CRLF + '  end;' + CRLF + CRLF + 'begin' + CRLF + '  Inner;' + CRLF +
    'end;' + CRLF + 'end.';
begin
  Assert.AreEqual(cBefore + '  var' + CRLF + '    Wert: Integer;' + CRLF + cAfter,
    Declared(cBefore + StringReplace(cAfter, 'Wert := 5;', 'Wert := 5;|', []), 'Integer'));
end;

procedure TDeclareLocalEditingTests.CreatesVarSectionWithTabs;
const
  cBefore = 'unit Haupt;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure P;' + CRLF + #9 +
    'procedure Inner;' + CRLF;
  cAfter = #9'begin' + CRLF + #9#9'Wert := True;' + CRLF + #9'end;' + CRLF + 'begin' + CRLF + 'end;' + CRLF + 'end.';
begin
  Assert.AreEqual(cBefore + #9'var' + CRLF + #9#9'Wert: Boolean;' + CRLF + cAfter,
    Declared(cBefore + StringReplace(cAfter, 'True;', 'True;|', []), 'Boolean'));
end;

procedure TDeclareLocalEditingTests.KeepsLineBreakOfFile;
begin
  Assert.AreEqual(StringReplace(InUnit('var' + CRLF + '  Wert: Integer;' + CRLF, '  Wert := 5;'), CRLF, #10,
    [rfReplaceAll]), Declared(StringReplace(InUnit('', '  Wert := 5;|'), CRLF, #10, [rfReplaceAll]), 'Integer'));
end;

procedure TDeclareLocalEditingTests.RejectsUndeclarableType;
begin
  Assert.AreEqual('', Declared(InUnit('', '  Wert := 5;|'), 'array of Integer'));
  Assert.AreEqual('', Declared(InUnit('', '  Wert := 5;|'), ''));
end;

procedure TDeclareLocalEditingTests.DeclarableTypeTexts;
begin
  Assert.IsTrue(TDeclareLocal.IsDeclarableType('Integer'));
  Assert.IsTrue(TDeclareLocal.IsDeclarableType('System.Classes.TStringList'));
  Assert.IsTrue(TDeclareLocal.IsDeclarableType('TList<TKunde>'));
  Assert.IsTrue(TDeclareLocal.IsDeclarableType('TDictionary<string, TList<Integer>>'));
  Assert.IsTrue(TDeclareLocal.IsDeclarableType('TFoo.TInner'));
  Assert.IsFalse(TDeclareLocal.IsDeclarableType(''), 'leer');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('array of Integer'), 'array');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('set of Byte'), 'set');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('^Integer'), 'Zeiger');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('string[10]'), 'kurzer String');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('procedure'), 'Prozedurtyp');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('TList<>'), 'leeres Argument');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('TList<A'), 'offen');
  Assert.IsFalse(TDeclareLocal.IsDeclarableType('TFoo.'), 'Punkt am Ende');
end;

procedure TDeclareLocalEditingTests.DeclarationText;
begin
  Assert.AreEqual('Wert: Integer;', TDeclareLocal.Declaration('Wert', 'Integer'));
end;

initialization
  TDUnitX.RegisterTestFixture(TDeclareLocalEditingTests);

end.
