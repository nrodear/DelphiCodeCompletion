unit dpcc.Common.Editing.SqlInCode.Tests;

// Tests für SQL im Quelltext (TSqlInCode): letzte Zuweisung an die Datenmenge vor der Schreibmarke in der eigenen
// Routine, verkettete Literale und Konstanten, unbekannte Stücke, Grenzen; dazu TDataFieldNames.Lookup mit und ohne
// Formulardatei.

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TSqlInCode.Find und ColumnListClosed.</summary>
  [TestFixture]
  TSqlInCodeTests = class
  public
    [Test]
    procedure SqlTextGivesColumnsAndParams;
    [Test]
    procedure AddAppendsInOrderAndClearRestarts;
    [Test]
    procedure LastAssignmentWins;
    /// <summary>Open ohne Text, Open() und Open('') ändern die Anweisung nicht.</summary>
    [Test]
    procedure OpenWithoutTextKeepsStatement;
    [Test]
    procedure OnlyBeforeCursor;
    /// <summary>Andere Routinen und lokale Routinen zählen nicht; Blöcke im Rumpf beenden ihn nicht.</summary>
    [Test]
    procedure OnlyOwnRoutine;
    /// <summary>Lokale Routine ohne Einrückung vor dem Rumpf der äußeren.</summary>
    [Test]
    procedure NestedRoutineAtLineStart;
    [Test]
    procedure CursorInsideNestedRoutine;
    [Test]
    procedure JoinsLiteralsAndLineBreaks;
    [Test]
    procedure InsertsUnitConstants;
    /// <summary>Variable, Parameter mit Vorgabewert und mehrdeutige Konstanten sind unbekannte Stücke.</summary>
    [Test]
    procedure VariablesAreUnknownPieces;
    [Test]
    procedure UnknownPieceInColumnListGivesNoColumns;
    [Test]
    procedure UnknownPieceAfterFromKeepsColumns;
    [Test]
    procedure ParamCutByUnknownPieceIsDropped;
    [Test]
    procedure MatchesDataSetNameExactly;
    [Test]
    procedure IgnoresComments;
    [Test]
    procedure OutsideRoutineFindsNothing;
    [Test]
    procedure RoutineHeaderOutOfReachFindsNothing;
    [Test]
    procedure ColumnListClosed;
  end;

  /// <summary>TDataFieldNames.Lookup mit SQL im Quelltext.</summary>
  [TestFixture]
  TSqlInCodeLookupTests = class
  public
    /// <summary>Persistente Felder zuerst, dann die Spalten aus dem Quelltext statt aus SQL.Strings.</summary>
    [Test]
    procedure CodeSqlReplacesFormSql;
    /// <summary>ParamByName: Platzhalter aus dem Quelltext, Typ aus der Params-Sammlung, alte Parameter entfallen.
    /// </summary>
    [Test]
    procedure CodeParamsKeepFormTypes;
    [Test]
    procedure RuntimeDataSetWithoutForm;
    [Test]
    procedure WithoutCursorOnlyForm;
    [Test]
    procedure NeitherFormNorCodeGivesNothing;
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

/// <summary>Unit mit ADeclarations im implementation-Teil und AStatements im Rumpf von TForm1.Lade, danach
/// Q.FieldByName('|').</summary>
function InUnit(const ADeclarations, AStatements: string): string;
begin
  Result :=
    'unit Unit1;'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.dfm}'#13#10 +
    #13#10 +
    ADeclarations +
    'procedure TForm1.Lade;'#13#10 +
    'begin'#13#10 +
    AStatements +
    '  Q.FieldByName(''|'').AsString;'#13#10 +
    'end;'#13#10 +
    #13#10 +
    'end.'#13#10;
end;

function InRoutine(const AStatements: string): string;
begin
  Result := InUnit('', AStatements);
end;

function FindAt(const ASource, ADataSet: string): TCodeSql;
var
  mText: string;
  mLine, mCharacter: Integer;
begin
  Locate(ASource, mText, mLine, mCharacter);
  Result := TSqlInCode.Find(mText, mLine, mCharacter, ADataSet);
end;

/// <summary>Spalten aus ColumnSql, mit Leerzeichen getrennt.</summary>
function Columns(const ACode: TCodeSql): string;
var
  mStar: Boolean;
begin
  Result := string.Join(' ', TDataFieldNames.SelectColumns(ACode.ColumnSql, mStar));
end;

/// <summary>Platzhalter aus ParamSql, mit Leerzeichen getrennt.</summary>
function Params(const ACode: TCodeSql): string;
begin
  Result := string.Join(' ', TSqlText.Params(ACode.ParamSql));
end;

{ TSqlInCodeTests }

procedure TSqlInCodeTests.SqlTextGivesColumnsAndParams;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine('  Q.SQL.Text := ''select A, B as Bee from T where Id = :Id'';'#13#10), 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.AreEqual('select A, B as Bee from T where Id = :Id', mCode.Text);
  Assert.AreEqual('A Bee', Columns(mCode));
  Assert.AreEqual('Id', Params(mCode));
end;

procedure TSqlInCodeTests.AddAppendsInOrderAndClearRestarts;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Add(''select Alt from T'');'#13#10 +
    '  Q.SQL.Clear;'#13#10 +
    '  Q.SQL.Add(''select A, B'');'#13#10 +
    '  Q.SQL.Add(''from T where B = :B'');'#13#10), 'Q');
  Assert.AreEqual('select A, B'#13#10'from T where B = :B', mCode.Text);
  Assert.AreEqual('A B', Columns(mCode));
  Assert.AreEqual('B', Params(mCode));
  // Clear allein: Die Anweisung ist leer, es gibt keine Namen (auch nicht aus der Formulardatei).
  mCode := FindAt(InRoutine('  Q.SQL.Text := ''select A from T'';'#13#10'  Q.SQL.Clear;'#13#10), 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.AreEqual('', mCode.Text);
  Assert.AreEqual('', Columns(mCode));
end;

procedure TSqlInCodeTests.LastAssignmentWins;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.CommandText := ''select B from T'';'#13#10), 'Q');
  Assert.AreEqual('B', Columns(mCode));
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.Open(''select C from T where D = :D'');'#13#10), 'Q');
  Assert.AreEqual('C', Columns(mCode));
  Assert.AreEqual('D', Params(mCode));
  mCode := FindAt(InRoutine('  Q.ExecSQL(''update T set A = :A where B = :B'', [1, 2]);'#13#10), 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.AreEqual('', Columns(mCode));
  Assert.AreEqual('A B', Params(mCode));
  // Auch in einem Zweig: Die letzte Zuweisung im Text gilt.
  mCode := FindAt(InRoutine(
    '  if Alle then'#13#10 +
    '    Q.SQL.Text := ''select A from T'''#13#10 +
    '  else'#13#10 +
    '    Q.SQL.Text := ''select E from T'';'#13#10), 'Q');
  Assert.AreEqual('E', Columns(mCode));
end;

procedure TSqlInCodeTests.OpenWithoutTextKeepsStatement;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.Open;'#13#10 +
    '  Q.Open();'#13#10 +
    '  Q.Open('''');'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode));
  Assert.IsFalse(FindAt(InRoutine('  Q.Open;'#13#10'  Q.ExecSQL;'#13#10), 'Q').Found);
end;

procedure TSqlInCodeTests.OnlyBeforeCursor;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    'begin'#13#10 +
    '  Q.FieldByName(''|'');'#13#10 +
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    'end;'#13#10, 'Q');
  Assert.IsFalse(mCode.Found);
end;

procedure TSqlInCodeTests.OnlyOwnRoutine;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Vorher;'#13#10 +
    'begin'#13#10 +
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    'end;'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    #13#10 +
    '  procedure Lokal;'#13#10 +
    '  begin'#13#10 +
    '    Q.SQL.Text := ''select B from T'';'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'var'#13#10 +
    '  I: Integer;'#13#10 +
    'begin'#13#10 +
    '  try'#13#10 +
    '    case I of'#13#10 +
    '      1: Lokal;'#13#10 +
    '    end;'#13#10 +
    '    TThread.Queue(nil, procedure begin Lokal; end);'#13#10 +
    '  finally'#13#10 +
    '    I := 0;'#13#10 +
    '  end;'#13#10 +
    '  Q.FieldByName(''|'');'#13#10 +
    'end;'#13#10, 'Q');
  Assert.IsFalse(mCode.Found);
end;

procedure TSqlInCodeTests.NestedRoutineAtLineStart;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    'procedure Lokal;'#13#10 +
    'begin'#13#10 +
    '  Q.SQL.Text := ''select B from T'';'#13#10 +
    'end;'#13#10 +
    'begin'#13#10 +
    '  Q.SQL.Text := ''select C from T'';'#13#10 +
    '  Q.FieldByName(''|'');'#13#10 +
    'end;'#13#10, 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.AreEqual('C', Columns(mCode));
end;

procedure TSqlInCodeTests.CursorInsideNestedRoutine;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    #13#10 +
    '  procedure Lokal;'#13#10 +
    '  begin'#13#10 +
    '    Q.SQL.Text := ''select B from T'';'#13#10 +
    '    Q.FieldByName(''|'');'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'begin'#13#10 +
    'end;'#13#10, 'Q');
  Assert.AreEqual('B', Columns(mCode));
end;

procedure TSqlInCodeTests.JoinsLiteralsAndLineBreaks;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A,'' + #13#10 +'#13#10 +
    '    ''  B from T'' + sLineBreak +'#13#10 +
    '    ''where A = :A'';'#13#10), 'Q');
  Assert.AreEqual('select A,'#13#10'  B from T'#13#10'where A = :A', mCode.Text);
  Assert.AreEqual('A B', Columns(mCode));
  Assert.AreEqual('A', Params(mCode));
end;

procedure TSqlInCodeTests.InsertsUnitConstants;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InUnit(
    'const'#13#10 +
    '  cFelder = ''select A, B'';'#13#10 +
    '  cTabelle: string = '' from T'';'#13#10 +
    '  cBeide = cFelder + cTabelle;'#13#10 +
    #13#10,
    '  Q.SQL.Text := cBeide + '' where B = :B'';'#13#10), 'Q');
  Assert.AreEqual('select A, B from T where B = :B', mCode.Text);
  Assert.AreEqual('A B', Columns(mCode));
  Assert.AreEqual('B', Params(mCode));
end;

procedure TSqlInCodeTests.VariablesAreUnknownPieces;
var
  mCode: TCodeSql;
begin
  // Globale Variable mit Startwert: keine Konstante.
  mCode := FindAt(InUnit(
    'var'#13#10 +
    '  gSql: string = ''select Z from T'';'#13#10 +
    #13#10,
    '  Q.SQL.Text := gSql;'#13#10), 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.IsTrue(mCode.Text = TSqlInCode.cUnknownPiece);
  Assert.AreEqual('', Columns(mCode));
  // Parameter mit Vorgabewert: keine Konstante.
  mCode := FindAt(InUnit(
    'procedure Lies(const ASql: string = ''select Y from T'');'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    #13#10,
    '  Q.SQL.Text := ASql;'#13#10), 'Q');
  Assert.AreEqual('', Columns(mCode));
  // Zwei Konstanten gleichen Namens mit verschiedenem Text: unbekannt.
  mCode := FindAt(InUnit(
    'procedure Eins;'#13#10 +
    'const'#13#10 +
    '  cSql = ''select X from T'';'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    #13#10 +
    'procedure Zwei;'#13#10 +
    'const'#13#10 +
    '  cSql = ''select W from T'';'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    #13#10,
    '  Q.SQL.Text := cSql;'#13#10), 'Q');
  Assert.AreEqual('', Columns(mCode));
end;

procedure TSqlInCodeTests.UnknownPieceInColumnListGivesNoColumns;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine('  Q.SQL.Text := ''select A, '' + Feld + '' from T where B = :B'';'#13#10), 'Q');
  Assert.AreEqual('select A, … from T where B = :B', mCode.Text);
  Assert.AreEqual('', Columns(mCode));
  Assert.AreEqual('B', Params(mCode));
  // Format(…) als Ganzes: Die Anweisung gilt, aber ohne Namen.
  mCode := FindAt(InRoutine('  Q.SQL.Text := Format(''select %s from T where B = :B'', [Feld]);'#13#10), 'Q');
  Assert.IsTrue(mCode.Found);
  Assert.AreEqual('', Columns(mCode));
  Assert.AreEqual('', Params(mCode));
  // Unbekanntes Stück vor select.
  mCode := FindAt(InRoutine('  Q.SQL.Text := Vorspann + ''select A from T'';'#13#10), 'Q');
  Assert.AreEqual('', Columns(mCode));
end;

procedure TSqlInCodeTests.UnknownPieceAfterFromKeepsColumns;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A, B from T where '' + Bedingung + '' and C = :C'';'#13#10), 'Q');
  Assert.AreEqual('A B', Columns(mCode));
  Assert.AreEqual('C', Params(mCode));
  // Unterabfrage in der Spaltenliste: Erst das from auf Ebene 0 schließt sie.
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A, (select max(X) from U) as M from T'' + Rest;'#13#10), 'Q');
  Assert.AreEqual('A M', Columns(mCode));
end;

procedure TSqlInCodeTests.ParamCutByUnknownPieceIsDropped;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T where B = :B'' + Suffix + '' and C = :C and D = :'' + Name;'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode));
  Assert.AreEqual('C', Params(mCode));
end;

procedure TSqlInCodeTests.MatchesDataSetNameExactly;
var
  mSource: string;
begin
  mSource := InRoutine(
    '  DM.Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Self.Q.SQL.Text := ''select B from T'';'#13#10 +
    '  Q2.SQL.Text := ''select C from T'';'#13#10 +
    '  X.Q.SQL.Text := ''select D from T'';'#13#10 +
    '  DM.Q.Close;'#13#10);
  Assert.AreEqual('B', Columns(FindAt(mSource, 'Q')));
  Assert.AreEqual('A', Columns(FindAt(mSource, 'DM.Q')));
  Assert.AreEqual('C', Columns(FindAt(mSource, 'Q2')));
  Assert.IsFalse(FindAt(mSource, 'Q3').Found);
end;

procedure TSqlInCodeTests.IgnoresComments;
var
  mCode: TCodeSql;
begin
  mCode := FindAt(InRoutine(
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  // Q.SQL.Text := ''select B from T'';'#13#10 +
    '  { Q.SQL.Text := ''select C from T''; }'#13#10), 'Q');
  Assert.AreEqual('A', Columns(mCode));
end;

procedure TSqlInCodeTests.OutsideRoutineFindsNothing;
begin
  Assert.IsFalse(FindAt(
    'implementation'#13#10 +
    #13#10 +
    'procedure TForm1.Lade;'#13#10 +
    'begin'#13#10 +
    'end;'#13#10 +
    #13#10 +
    'initialization'#13#10 +
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.FieldByName(''|'');'#13#10 +
    'end.'#13#10, 'Q').Found);
  // Ohne Routinenkopf.
  Assert.IsFalse(FindAt(
    'begin'#13#10 +
    '  Q.SQL.Text := ''select A from T'';'#13#10 +
    '  Q.FieldByName(''|'');'#13#10 +
    'end.'#13#10, 'Q').Found);
  // Ohne Schreibmarke.
  Assert.IsFalse(TSqlInCode.Find(InRoutine('  Q.SQL.Text := ''select A from T'';'#13#10), -1, -1, 'Q').Found);
end;

procedure TSqlInCodeTests.RoutineHeaderOutOfReachFindsNothing;
var
  mFiller: string;
  mIndex: Integer;
begin
  mFiller := '';
  for mIndex := 1 to TSqlInCode.cMaxRoutineLength div 100 + 1 do
  begin
    mFiller := mFiller + '  // ' + StringOfChar('x', 100) + #13#10;
  end;
  // Kopf weiter als cMaxRoutineLength vor der Schreibmarke: nichts.
  Assert.IsFalse(FindAt(InRoutine('  Q.SQL.Text := ''select A from T'';'#13#10 + mFiller), 'Q').Found);
  // Innerhalb der Grenze: gefunden.
  Assert.IsTrue(FindAt(InRoutine('  Q.SQL.Text := ''select A from T'';'#13#10 + Copy(mFiller, 1, 1070)),
    'Q').Found);
end;

procedure TSqlInCodeTests.ColumnListClosed;
begin
  Assert.IsTrue(TSqlInCode.ColumnListClosed('select A, B from'));
  Assert.IsTrue(TSqlInCode.ColumnListClosed('select A, (select max(X) from U) as M from T'));
  Assert.IsTrue(TSqlInCode.ColumnListClosed('select A into :A'));
  Assert.IsFalse(TSqlInCode.ColumnListClosed('select A, (select max(X) from U'));
  Assert.IsFalse(TSqlInCode.ColumnListClosed('select A, ''from'' as F, '));
  Assert.IsFalse(TSqlInCode.ColumnListClosed('select A -- from'#13#10', '));
  Assert.IsFalse(TSqlInCode.ColumnListClosed('select A, "from" '));
  Assert.IsFalse(TSqlInCode.ColumnListClosed(''));
end;

{ TSqlInCodeLookupTests }

const
  cUnitFile = 'C:\P\Unit1.pas';
  cForm =
    'object Form1: TForm1'#13#10 +
    '  object Q: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select ALT, ID from T where ID = :ID'')'#13#10 +
    '    ParamData = <'#13#10 +
    '      item'#13#10 +
    '        Name = ''ID'''#13#10 +
    '        DataType = ftInteger'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end'#13#10 +
    '      item'#13#10 +
    '        Name = ''NR'''#13#10 +
    '        DataType = ftString'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end>'#13#10 +
    '    object QFEST: TIntegerField'#13#10 +
    '      FieldName = ''FEST'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

/// <summary>Lesefunktion, die für die Formulardatei AForm liefert ('' = keine Formulardatei).</summary>
function FormReader(const AForm: string): TDataTextReader;
var
  mForm: string;
begin
  mForm := AForm;
  Result :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := mForm;
      Result := (mForm <> '') and SameText(ExtractFileExt(AFileName), '.dfm');
    end;
end;

/// <summary>Namen für ADataSet in ASource ("|" = Schreibmarke), mit Leerzeichen getrennt; ACursor = False lässt die
/// Schreibmarke weg.</summary>
function LookupNames(const ASource, AForm, ADataSet: string; AKind: TDataNameKind; ACursor: Boolean;
  out ASql: string; out AFound: Boolean; out ATypes: string): string;
var
  mText: string;
  mLine, mCharacter: Integer;
  mCall: TDataNameCall;
  mLookup: TDataLookupSource;
  mName: TDataName;
begin
  Locate(ASource, mText, mLine, mCharacter);
  mCall := Default(TDataNameCall);
  mCall.DataSet := ADataSet;
  mCall.Kind := AKind;
  mLookup := TDataLookupSource.Create(mText, cUnitFile, nil, FormReader(AForm));
  if ACursor then
  begin
    mLookup := mLookup.WithCursor(mLine, mCharacter);
  end;
  Result := '';
  ATypes := '';
  for mName in TDataFieldNames.Lookup(mLookup, mCall, ASql, AFound) do
  begin
    Result := Trim(Result + ' ' + mName.Name);
    ATypes := Trim(ATypes + ' ' + mName.TypeName);
  end;
end;

procedure TSqlInCodeLookupTests.CodeSqlReplacesFormSql;
var
  mSql, mTypes: string;
  mFound: Boolean;
begin
  Assert.AreEqual('FEST NEU ID', LookupNames(InRoutine(
    '  Q.SQL.Text := ''select NEU, ID from T where NR = :NR'';'#13#10), cForm, 'Q', TDataNameKind.Field, True,
    mSql, mFound, mTypes));
  Assert.IsTrue(mFound);
  // Herkunft wie beim SQL der Formulardatei: der Text aus dem Quelltext.
  Assert.AreEqual('select NEU, ID from T where NR = :NR', mSql);
  Assert.AreEqual('select NEU, ID from T where NR = :NR', TDataFieldNames.ShortSql(mSql));
end;

procedure TSqlInCodeLookupTests.CodeParamsKeepFormTypes;
var
  mSql, mTypes: string;
  mFound: Boolean;
begin
  Assert.AreEqual('NR', LookupNames(InRoutine(
    '  Q.SQL.Text := ''select NEU from T where NR = :NR'';'#13#10), cForm, 'Q', TDataNameKind.Param, True,
    mSql, mFound, mTypes));
  Assert.AreEqual('String', mTypes);
end;

procedure TSqlInCodeLookupTests.RuntimeDataSetWithoutForm;
var
  mSql, mTypes: string;
  mFound: Boolean;
  mSource: string;
begin
  mSource := StringReplace(InRoutine(
    '  L := TFDQuery.Create(nil);'#13#10 +
    '  L.SQL.Text := ''select A, B from T where C = :C'';'#13#10), 'Q.FieldByName', 'L.FieldByName', []);
  Assert.AreEqual('A B', LookupNames(mSource, '', 'L', TDataNameKind.Field, True, mSql, mFound, mTypes));
  Assert.IsTrue(mFound);
  Assert.AreEqual('select A, B from T where C = :C', mSql);
  Assert.AreEqual('C', LookupNames(mSource, '', 'L', TDataNameKind.Param, True, mSql, mFound, mTypes));
  // Auch neben einer Formulardatei, die L nicht kennt.
  Assert.AreEqual('A B', LookupNames(mSource, cForm, 'L', TDataNameKind.Field, True, mSql, mFound, mTypes));
end;

procedure TSqlInCodeLookupTests.WithoutCursorOnlyForm;
var
  mSql, mTypes: string;
  mFound: Boolean;
begin
  Assert.AreEqual('FEST ALT ID', LookupNames(InRoutine(
    '  Q.SQL.Text := ''select NEU from T'';'#13#10), cForm, 'Q', TDataNameKind.Field, False, mSql, mFound, mTypes));
  Assert.AreEqual('select ALT, ID from T where ID = :ID', mSql);
end;

procedure TSqlInCodeLookupTests.NeitherFormNorCodeGivesNothing;
var
  mSql, mTypes: string;
  mFound: Boolean;
begin
  Assert.AreEqual('', LookupNames(InRoutine('  L.SQL.Text := ''select A from T'';'#13#10), '', 'Q',
    TDataNameKind.Field, True, mSql, mFound, mTypes));
  Assert.IsFalse(mFound);
  Assert.AreEqual('', mSql);
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlInCodeTests);
  TDUnitX.RegisterTestFixture(TSqlInCodeLookupTests);

end.
