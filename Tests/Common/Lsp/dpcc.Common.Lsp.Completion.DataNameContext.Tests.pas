unit dpcc.Common.Lsp.Completion.DataNameContext.Tests;

// Tests für Feld- und Parameternamen im Zusammenhang der Routine: FieldByName('…') ohne Datenmenge im Rumpf von
// "with Q do" (Vorschläge, As…-Vorwahl), Datenmengen fremder Datenmodule über den Index (DM.qryX, auch über
// DataSource und ListSource in DM), und der Hover über dem Namen mit SQL aus dem Quelltext der Routine. In den
// Zeilen steht "|" für den Cursor. Die Prüfungen meiden übersetzte Texte.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Vorschläge und As…-Vorwahl im Rumpf von "with Q do".</summary>
  [TestFixture]
  TDataNameWithTests = class
  public
    /// <summary>Namen aus der Formulardatei für das einzige Ziel des with.</summary>
    [Test]
    procedure WithTargetOffersFormNames;
    /// <summary>SQL.Text im with geht dem SQL der Formulardatei vor; persistente Felder bleiben vorn.</summary>
    [Test]
    procedure WithSqlTextOffersCodeColumns;
    /// <summary>Zur Laufzeit erzeugte Datenmenge: nur das SQL im with.</summary>
    [Test]
    procedure RuntimeDataSetInWith;
    /// <summary>Mehrere Ziele, Ziel ohne Namen, kein with: keine Liste für den Aufruf ohne Datenmenge.</summary>
    [Test]
    procedure UnclearWithOffersNothing;
    /// <summary>Hinter FieldByName('…'). wählt die Liste die As…-Eigenschaft auch im with.</summary>
    [Test]
    procedure AccessorKindInWith;
  end;

  /// <summary>Datenmenge eines fremden Datenmoduls über die globale Variable im Index.</summary>
  [TestFixture]
  TForeignDataModuleTests = class
  private
    FIndex: ISymbolIndex;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>DM.qryArticles.FieldByName('…') und ParamByName('…'): Formulardatei der Unit von DM.</summary>
    [Test]
    procedure FieldAndParamNamesOverIndex;
    /// <summary>Ohne Index bzw. mit unbekanntem Datenmodul: keine Namen.</summary>
    [Test]
    procedure WithoutIndexNoNames;
    /// <summary>DataField über dsExtern (DataSet = DM.qryArticles), über DataSource = DM.dsArticles und KeyField über
    /// ListSource = DM.dsArticles.</summary>
    [Test]
    procedure ChainsIntoForeignDataModule;
    /// <summary>SQL im Quelltext an DM.qryArticles geht dem SQL der fremden Formulardatei vor; Locate über den Index.
    /// </summary>
    [Test]
    procedure CodeSqlAndLocateOverIndex;
    /// <summary>As…-Vorwahl mit der Feldart des persistenten Felds im fremden Datenmodul.</summary>
    [Test]
    procedure AccessorKindOverIndex;
  end;

  /// <summary>Hover über dem Namen in FieldByName('…') mit SQL aus dem Quelltext der Routine.</summary>
  [TestFixture]
  THoverCodeSqlTests = class
  public
    /// <summary>Spalte aus SQL.Text im Quelltext: Block „Quelltext“ mit Unit und Zeile der Zuweisung.</summary>
    [Test]
    procedure ColumnFromCodeSql;
    /// <summary>Spalten des SQL der Formulardatei gelten dann nicht mehr; persistente Felder schon.</summary>
    [Test]
    procedure CodeSqlReplacesFormSql;
    /// <summary>Platzhalter aus dem Quelltext mit Typ aus der Params-Sammlung; Einträge ohne Platzhalter entfallen.
    /// </summary>
    [Test]
    procedure ParamsFromCodeSql;
    /// <summary>Datenmenge ohne Formulardatei: nur der Quelltext.</summary>
    [Test]
    procedure RuntimeDataSetFromCode;
    /// <summary>FieldByName('…') ohne Datenmenge im Rumpf von "with Q do"; mehrere Ziele: kein Fall für den Hover.
    /// </summary>
    [Test]
    procedure WithTargetInHover;
    /// <summary>Überschrift in Markdown, Klartext und Abschnitten nennt die Unit und verweist auf die Zeile.</summary>
    [Test]
    procedure CodeBlockRendersUnitAndLine;
    /// <summary>Persistentes Feld, auch wenn das SQL im Quelltext dieselbe Spalte nennt: Herkunft bleibt die
    /// Formulardatei (Datei und Zeile der Datenmenge), nicht „Quelltext“.</summary>
    [Test]
    procedure PersistentFieldKeepsFormOrigin;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Lsp.Completion.Forms,
  dpcc.Common.Lsp.Completion.FieldAccessors,
  dpcc.Common.Lsp.Completion.TestSupport,
  dpcc.Common.Lsp.Hover.FormValues;

const
  cHauptDfm = 'C:\P\Haupt.dfm';
  cDmFile = 'C:\P\uDM.pas';
  cDmDfm = 'C:\P\uDM.dfm';

  cForm =
    'object frmOrders: TfrmOrders'#13#10 +
    '  object qryOrders: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select O.ID, O.CITY from ORDERS O where O.ID = :ID'')'#13#10 +
    '    ParamData = <'#13#10 +
    '      item'#13#10 +
    '        Name = ''ID'''#13#10 +
    '        DataType = ftInteger'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end'#13#10 +
    '      item'#13#10 +
    '        Name = ''Stand'''#13#10 +
    '        DataType = ftDate'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end>'#13#10 +
    '    object qryOrdersCUSTOMER_NAME: TStringField'#13#10 +
    '      FieldName = ''CUSTOMER_NAME'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object qryCustomers: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select C.ID, C.NAME from CUSTOMERS C'')'#13#10 +
    '  end'#13#10 +
    '  object dsExtern: TDataSource'#13#10 +
    '    DataSet = DM.qryArticles'#13#10 +
    '  end'#13#10 +
    '  object edtArticle: TDBEdit'#13#10 +
    '    DataSource = dsExtern'#13#10 +
    '  end'#13#10 +
    '  object edtPrice: TDBEdit'#13#10 +
    '    DataSource = DM.dsArticles'#13#10 +
    '  end'#13#10 +
    '  object cbxArticle: TDBLookupComboBox'#13#10 +
    '    ListSource = DM.dsArticles'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  cDmUnit =
    'unit uDM;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TDM = class(TDataModule)'#13#10 +
    '    qryArticles: TFDQuery;'#13#10 +
    '    dsArticles: TDataSource;'#13#10 +
    '  end;'#13#10 +
    'var'#13#10 +
    '  DM: TDM;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'end.'#13#10;

  cDmForm =
    'object DM: TDM'#13#10 +
    '  object qryArticles: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select A.ID, A.TITLE, A.PRICE from ARTICLES A where A.GROUP_ID = :GROUP_ID'')'#13#10 +
    '    ParamData = <'#13#10 +
    '      item'#13#10 +
    '        Name = ''GROUP_ID'''#13#10 +
    '        DataType = ftInteger'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end>'#13#10 +
    '    object qryArticlesPRICE: TCurrencyField'#13#10 +
    '      FieldName = ''PRICE'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object dsArticles: TDataSource'#13#10 +
    '    DataSet = qryArticles'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  /// <summary>Namen von DM.qryArticles: persistentes Feld, dann die übrigen Spalten der Anweisung.</summary>
  cArticleFields = 'PRICE,ID,TITLE';
  cOrderFields = 'CUSTOMER_NAME,ID,CITY';

/// <summary>Haupt-Unit mit AStatements im Rumpf von TfrmOrders.Lade (Zeile 6 ist die erste Zeile im Rumpf).
/// </summary>
function MainUnit(const AStatements: string): string;
begin
  Result :=
    'unit Haupt;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TfrmOrders.Lade;'#13#10 +
    'begin'#13#10 +
    AStatements +
    'end;'#13#10 +
    'end.'#13#10;
end;

/// <summary>AText ohne "|" und die Stelle von "|" (0-basiert).</summary>
procedure Locate(const ASource: string; out AText: string; out APosition: TTextPosition);
var
  mMarker, mIndex, mLine, mCharacter: Integer;
begin
  mMarker := Pos('|', ASource);
  AText := Copy(ASource, 1, mMarker - 1) + Copy(ASource, mMarker + 1, MaxInt);
  mLine := 0;
  mCharacter := 0;
  for mIndex := 1 to mMarker - 1 do
  begin
    if ASource[mIndex] = #10 then
    begin
      Inc(mLine);
      mCharacter := 0;
    end
    else
    begin
      Inc(mCharacter);
    end;
  end;
  APosition := TTextPosition.Create(mLine, mCharacter);
end;

/// <summary>Formulardateien und die Unit des Datenmoduls.</summary>
function ReadFiles(const AFileName: string; out AText: string): Boolean;
begin
  AText := '';
  if SameText(AFileName, cHauptDfm) then
  begin
    AText := cForm;
  end
  else if SameText(AFileName, cDmFile) then
  begin
    AText := cDmUnit;
  end
  else if SameText(AFileName, cDmDfm) then
  begin
    AText := cDmForm;
  end;
  Result := AText <> '';
end;

/// <summary>Anfrage an "|" in den Anweisungen AStatements der Haupt-Unit; der Aufrufer gibt sie frei.</summary>
function RequestAt(const AStatements: string; const AIndex: ISymbolIndex): TCompletionRequest;
var
  mText: string;
  mPosition: TTextPosition;
begin
  Locate(MainUnit(AStatements), mText, mPosition);
  Result := RequestOf(LookupOf(nil, AIndex, nil, mText, ReadFiles), mPosition);
end;

/// <summary>TCompletionForms.DataNameItems an "|"; ANames: Namen mit Komma getrennt.</summary>
function NamesAt(const AStatements: string; const AIndex: ISymbolIndex; out ANames: string): Boolean;
var
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
  mItem: TCompletionItem;
begin
  ANames := '';
  mRequest := RequestAt(AStatements, AIndex);
  try
    Result := TCompletionForms.DataNameItems(mRequest, mItems);
  finally
    mRequest.Free;
  end;
  for mItem in mItems.Items do
  begin
    if ANames <> '' then
    begin
      ANames := ANames + ',';
    end;
    ANames := ANames + mItem.Name;
  end;
end;

/// <summary>TCompletionFieldAccessors.KindAt an "|".</summary>
function KindAt(const AStatements: string; const AIndex: ISymbolIndex; out ACall: TDataNameCall;
  out AKind: TDataFieldKind): Boolean;
var
  mRequest: TCompletionRequest;
begin
  mRequest := RequestAt(AStatements, AIndex);
  try
    Result := TCompletionFieldAccessors.KindAt(mRequest, ACall, AKind);
  finally
    mRequest.Free;
  end;
end;

function NewIndex: ISymbolIndex;
begin
  Result := TSymbolIndex.Create;
  Result.AddUnit(TIndexExtractor.ExtractText(cDmUnit, cDmFile, nil));
end;

/// <summary>TLspHoverFormValues.DataNameAt an "|" (ohne Index).</summary>
function HoverNameAt(const AStatements: string; out AName: THoverDataName): Boolean;
var
  mText: string;
  mPosition: TTextPosition;
begin
  Locate(MainUnit(AStatements), mText, mPosition);
  Result := TLspHoverFormValues.DataNameAt(mText, HauptFile, mPosition, nil, ReadFiles, AName);
end;

/// <summary>Zeilen der SQL-Zeile im Block, mit #10 verbunden; '' ohne.</summary>
function SqlRow(const ABlock: THoverFormBlock): string;
var
  mRow: THoverFormRow;
begin
  for mRow in ABlock.Rows do
  begin
    if mRow.Kind = THoverFormValueKind.Sql then
    begin
      Exit(string.Join(#10, mRow.Lines));
    end;
  end;
  Result := '';
end;

{ TDataNameWithTests }

procedure TDataNameWithTests.WithTargetOffersFormNames;
var
  mNames: string;
begin
  Assert.IsTrue(NamesAt('  with qryOrders do X := FieldByName(''|'').AsString;'#13#10, nil, mNames));
  Assert.AreEqual(cOrderFields, mNames);
  Assert.IsTrue(NamesAt('  with Self.qryOrders do'#13#10'  begin'#13#10'    Open;'#13#10 +
    '    X := Fields.FieldByName(''|'').AsString;'#13#10'  end;'#13#10, nil, mNames), 'Self. und Fields.');
  Assert.AreEqual(cOrderFields, mNames);
  Assert.IsTrue(NamesAt('  with qryOrders do ParamByName(''|'').AsInteger := 1;'#13#10, nil, mNames), 'Parameter');
  Assert.AreEqual('ID,Stand', mNames);
end;

procedure TDataNameWithTests.WithSqlTextOffersCodeColumns;
var
  mNames: string;
begin
  Assert.IsTrue(NamesAt(
    '  with qryOrders do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A, B from T'';'#13#10 +
    '    Open;'#13#10 +
    '    X := FieldByName(''|'').AsString;'#13#10 +
    '  end;'#13#10, nil, mNames));
  Assert.AreEqual('CUSTOMER_NAME,A,B', mNames);
end;

procedure TDataNameWithTests.RuntimeDataSetInWith;
var
  mNames: string;
begin
  Assert.IsTrue(NamesAt(
    '  Q := TFDQuery.Create(nil);'#13#10 +
    '  with Q do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A, B from T where Id = :Id'';'#13#10 +
    '    ParamByName(''|'').AsInteger := 1;'#13#10 +
    '  end;'#13#10, nil, mNames));
  Assert.AreEqual('Id', mNames);
end;

procedure TDataNameWithTests.UnclearWithOffersNothing;
var
  mNames: string;
begin
  Assert.IsFalse(NamesAt('  with qryOrders, qryCustomers do X := FieldByName(''|'').AsString;'#13#10, nil, mNames),
    'mehrere Ziele');
  Assert.AreEqual('', mNames);
  Assert.IsFalse(NamesAt('  with TFDQuery(Sender) do X := FieldByName(''|'').AsString;'#13#10, nil, mNames),
    'Typumwandlung');
  Assert.IsFalse(NamesAt('  X := FieldByName(''|'').AsString;'#13#10, nil, mNames), 'ohne with');
  Assert.IsFalse(NamesAt('  with qryOrders do Open;'#13#10'  X := FieldByName(''|'').AsString;'#13#10, nil, mNames),
    'nach dem with');
end;

procedure TDataNameWithTests.AccessorKindInWith;
var
  mCall: TDataNameCall;
  mKind: TDataFieldKind;
begin
  Assert.IsTrue(KindAt('  with qryOrders do X := FieldByName(''CUSTOMER_NAME'').As|'#13#10, nil, mCall, mKind));
  Assert.AreEqual('qryOrders', mCall.DataSet);
  Assert.AreEqual('ftString', mKind.FieldType);
  Assert.AreEqual('TStringField', mKind.Origin);
  Assert.IsFalse(KindAt('  with qryOrders, qryCustomers do X := FieldByName(''CUSTOMER_NAME'').As|'#13#10, nil,
    mCall, mKind), 'mehrere Ziele');
end;

{ TForeignDataModuleTests }

procedure TForeignDataModuleTests.Setup;
begin
  FIndex := NewIndex;
end;

procedure TForeignDataModuleTests.TearDown;
begin
  FIndex := nil;
end;

procedure TForeignDataModuleTests.FieldAndParamNamesOverIndex;
var
  mNames: string;
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
begin
  Assert.IsTrue(NamesAt('  X := DM.qryArticles.FieldByName(''|'').AsString;'#13#10, FIndex, mNames));
  Assert.AreEqual(cArticleFields, mNames);
  Assert.IsTrue(NamesAt('  DM.qryArticles.ParamByName(''|'').AsInteger := 1;'#13#10, FIndex, mNames), 'Parameter');
  Assert.AreEqual('GROUP_ID', mNames);
  Assert.IsTrue(NamesAt('  X := DM.qryArticles.FindField(''TI|'');'#13#10, FIndex, mNames), 'FindField');
  Assert.AreEqual(cArticleFields, mNames);
  // Die Datenmenge der Einträge nennt das Datenmodul.
  mRequest := RequestAt('  X := DM.qryArticles.FieldByName(''|'').AsString;'#13#10, FIndex);
  try
    Assert.IsTrue(TCompletionForms.DataNameItems(mRequest, mItems));
  finally
    mRequest.Free;
  end;
  Assert.AreEqual('DM.qryArticles', mItems.Items[0].DataSet);
end;

procedure TForeignDataModuleTests.WithoutIndexNoNames;
var
  mNames: string;
begin
  // FieldByName bleibt eine Stelle für Namen, aber ohne Index gibt es keine.
  Assert.IsTrue(NamesAt('  X := DM.qryArticles.FieldByName(''|'').AsString;'#13#10, nil, mNames));
  Assert.AreEqual('', mNames);
  Assert.IsTrue(NamesAt('  X := DX.qryArticles.FieldByName(''|'').AsString;'#13#10, FIndex, mNames),
    'unbekanntes Datenmodul');
  Assert.AreEqual('', mNames);
  Assert.IsTrue(NamesAt('  X := DM.qryUnknown.FieldByName(''|'').AsString;'#13#10, FIndex, mNames),
    'unbekannte Datenmenge');
  Assert.AreEqual('', mNames);
  Assert.IsFalse(NamesAt('  edtArticle.DataField := ''|'';'#13#10, nil, mNames), 'Kette ohne Index');
end;

procedure TForeignDataModuleTests.ChainsIntoForeignDataModule;
var
  mNames: string;
begin
  Assert.IsTrue(NamesAt('  edtArticle.DataField := ''|'';'#13#10, FIndex, mNames), 'DataSet = DM.qryArticles');
  Assert.AreEqual(cArticleFields, mNames);
  Assert.IsTrue(NamesAt('  edtPrice.DataField := ''|'';'#13#10, FIndex, mNames), 'DataSource = DM.dsArticles');
  Assert.AreEqual(cArticleFields, mNames);
  Assert.IsTrue(NamesAt('  cbxArticle.KeyField := ''|'';'#13#10, FIndex, mNames), 'ListSource = DM.dsArticles');
  Assert.AreEqual(cArticleFields, mNames);
end;

procedure TForeignDataModuleTests.CodeSqlAndLocateOverIndex;
var
  mNames: string;
begin
  Assert.IsTrue(NamesAt(
    '  DM.qryArticles.SQL.Text := ''select X, Y from T'';'#13#10 +
    '  V := DM.qryArticles.FieldByName(''|'').AsString;'#13#10, FIndex, mNames));
  Assert.AreEqual('PRICE,X,Y', mNames);
  Assert.IsTrue(NamesAt('  DM.qryArticles.Locate(''TITLE;|'', V, []);'#13#10, FIndex, mNames), 'Locate');
  Assert.AreEqual('PRICE,ID', mNames);
  // with DM.qryArticles do: dieselbe Datenmenge.
  Assert.IsTrue(NamesAt('  with DM.qryArticles do X := FieldByName(''|'').AsString;'#13#10, FIndex, mNames),
    'with DM.qryArticles');
  Assert.AreEqual(cArticleFields, mNames);
end;

procedure TForeignDataModuleTests.AccessorKindOverIndex;
var
  mCall: TDataNameCall;
  mKind: TDataFieldKind;
begin
  Assert.IsTrue(KindAt('  X := DM.qryArticles.FieldByName(''PRICE'').As|'#13#10, FIndex, mCall, mKind));
  Assert.AreEqual('ftCurrency', mKind.FieldType);
  Assert.AreEqual('TCurrencyField', mKind.Origin);
  Assert.IsFalse(KindAt('  X := DM.qryArticles.FieldByName(''PRICE'').As|'#13#10, nil, mCall, mKind), 'ohne Index');
end;

{ THoverCodeSqlTests }

procedure THoverCodeSqlTests.ColumnFromCodeSql;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A, B as Bee from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''B|ee'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Bee', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`qryOrders`'), mName.Documentation);
  Assert.IsTrue(mName.Form.FromCode);
  Assert.AreEqual(HauptFile, mName.Form.FormFile);
  Assert.AreEqual(6, mName.Form.Line, 'Zeile der Zuweisung');
  Assert.AreEqual('select A, B as Bee from T', SqlRow(mName.Form));
end;

procedure THoverCodeSqlTests.CodeSqlReplacesFormSql;
var
  mName: THoverDataName;
begin
  // CITY steht nur im SQL der Formulardatei.
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''CI|TY'').AsString;'#13#10, mName));
  Assert.IsFalse(mName.Found, 'Spalte der Formulardatei');
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''CUSTOMER|_NAME'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found, 'persistentes Feld');
  Assert.AreEqual('qryOrdersCUSTOMER_NAME: TStringField', mName.Declaration);
  Assert.IsTrue(mName.Form.IsEmpty);
  // Ohne SQL im Quelltext wie bisher aus der Formulardatei.
  Assert.IsTrue(HoverNameAt('  X := qryOrders.FieldByName(''CI|TY'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.IsFalse(mName.Form.FromCode);
  Assert.AreEqual(cHauptDfm, mName.Form.FormFile);
end;

procedure THoverCodeSqlTests.ParamsFromCodeSql;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A from T where ID = :ID'';'#13#10 +
    '  qryOrders.ParamByName(''I|D'').AsInteger := 1;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual(':ID', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '(ftInteger)'), mName.Documentation);
  Assert.IsTrue(mName.Form.FromCode);
  // Stand steht nur in der Params-Sammlung, nicht in der neuen Anweisung.
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A from T where ID = :ID'';'#13#10 +
    '  qryOrders.ParamByName(''St|and'').AsDate := 0;'#13#10, mName));
  Assert.IsFalse(mName.Found);
end;

procedure THoverCodeSqlTests.RuntimeDataSetFromCode;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(HoverNameAt(
    '  qryNeu := TFDQuery.Create(nil);'#13#10 +
    '  qryNeu.SQL.Text := ''select X, Y from T'';'#13#10 +
    '  V := qryNeu.FieldByName(''|Y'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Y', mName.Declaration);
  Assert.IsTrue(mName.Form.FromCode);
  Assert.AreEqual(7, mName.Form.Line);
  // Ohne SQL im Quelltext: behandelt, aber ohne Herkunft (wie bisher).
  Assert.IsTrue(HoverNameAt('  V := qryNeu.FieldByName(''|Y'').AsString;'#13#10, mName));
  Assert.IsFalse(mName.Found);
end;

procedure THoverCodeSqlTests.WithTargetInHover;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(HoverNameAt(
    '  with qryOrders do'#13#10 +
    '  begin'#13#10 +
    '    SQL.Text := ''select A, B from T'';'#13#10 +
    '    X := FieldByName(''|B'').AsString;'#13#10 +
    '  end;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('B', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`qryOrders`'), mName.Documentation);
  Assert.AreEqual(8, mName.Form.Line);
  // Ohne SQL im with: aus der Formulardatei.
  Assert.IsTrue(HoverNameAt('  with qryOrders do X := FieldByName(''CI|TY'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.IsFalse(mName.Form.FromCode);
  // Mehrere Ziele: kein Aufruf an einer Datenmenge, der Hover bleibt beim Bisherigen.
  Assert.IsFalse(HoverNameAt('  with qryOrders, qryCustomers do X := FieldByName(''CI|TY'').AsString;'#13#10,
    mName));
end;

procedure THoverCodeSqlTests.CodeBlockRendersUnitAndLine;
var
  mName: THoverDataName;
  mSections: TJSONArray;
begin
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select A from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''|A'').AsString;'#13#10, mName));
  Assert.IsTrue(ContainsStr(mName.Form.ToMarkdown, 'Haupt.pas, ['), mName.Form.ToMarkdown);
  Assert.IsTrue(ContainsStr(mName.Form.ToMarkdown, '#L7)'), mName.Form.ToMarkdown);
  Assert.IsFalse(ContainsStr(mName.Form.ToMarkdown, 'Haupt.dfm'), mName.Form.ToMarkdown);
  Assert.IsTrue(ContainsStr(mName.Form.ToPlainText, '(Haupt.pas, '), mName.Form.ToPlainText);
  mSections := TJSONArray.Create;
  try
    mName.Form.AddSections(mSections);
    Assert.IsTrue(ContainsStr(mSections.ToJSON, '(Haupt.pas)'), mSections.ToJSON);
  finally
    mSections.Free;
  end;
end;

procedure THoverCodeSqlTests.PersistentFieldKeepsFormOrigin;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select CUSTOMER_NAME from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''CUSTOMER|_NAME'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('qryOrdersCUSTOMER_NAME: TStringField', mName.Declaration);
  Assert.IsFalse(mName.Form.FromCode, 'nicht aus dem Quelltext');
  Assert.AreEqual(cHauptDfm, mName.Form.FormFile);
  Assert.AreEqual(1, mName.Form.Line, 'Zeile der Datenmenge in der Formulardatei');
  Assert.IsFalse(ContainsStr(mName.Form.ToMarkdown, 'Haupt.pas'), mName.Form.ToMarkdown);
  // Gegenprobe: Eine Spalte, die nur das SQL im Quelltext nennt, kommt weiter aus dem Quelltext.
  Assert.IsTrue(HoverNameAt(
    '  qryOrders.SQL.Text := ''select CUSTOMER_NAME, ORT from T'';'#13#10 +
    '  X := qryOrders.FieldByName(''O|RT'').AsString;'#13#10, mName));
  Assert.IsTrue(mName.Found);
  Assert.IsTrue(mName.Form.FromCode);
  Assert.AreEqual(HauptFile, mName.Form.FormFile);
  Assert.AreEqual(6, mName.Form.Line);
end;

initialization
  TDUnitX.RegisterTestFixture(TDataNameWithTests);
  TDUnitX.RegisterTestFixture(TForeignDataModuleTests);
  TDUnitX.RegisterTestFixture(THoverCodeSqlTests);

end.
