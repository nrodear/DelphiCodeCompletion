unit dpcc.Common.Lsp.Hover.FormValues.Tests;

// Tests der Formularwerte im Hover (dpcc.Common.Lsp.Hover.FormValues): der Block „Formular“ über Komponenten
// des Formulars und fremder Datenmodule, die Herkunft der Namen in FieldByName/FindField/ParamByName und die
// Grenzen (ohne Formulardatei, ohne Komponente, unbekannte Namen: nichts bzw. Hover wie bisher). Die Prüfungen
// meiden übersetzte Texte, damit sie in beiden Sprachen gelten.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.Documentation,
  dpcc.Common.Lsp.Hover.Info,
  dpcc.Common.Lsp.Hover.FormValues;

type
  [TestFixture]
  THoverFormValuesTests = class
  private
    FIndex: ISymbolIndex;
    FResolver: TNameResolver;
    /// <summary>Hover in der Haupt-Unit an AMarker (AOccurrence-tes Vorkommen) plus AOffset Zeichen.</summary>
    function HoverAt(const AMarker: string; AOccurrence, AOffset: Integer;
      const AReadText: TDocReadText): THoverInfo;
    /// <summary>TLspHoverFormValues.DataNameAt im String-Literal, das mit AMarker beginnt (erstes Zeichen nach
    /// dem Anführungszeichen).</summary>
    function NameAt(const AMarker: string; AOccurrence: Integer; out AName: THoverDataName): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    // Regel 1: Block „Formular“ über Komponenten.
    [Test]
    procedure DataSetShowsSqlFieldsParamsAndConnection;
    [Test]
    procedure DataSetShowsClassOnlyWhenDeclarationDiffers;
    [Test]
    procedure DataSetShowsMasterSourceAsChain;
    [Test]
    procedure DataSourceShowsDataSet;
    [Test]
    procedure DataControlShowsSourceChainAndField;
    [Test]
    procedure LookupControlShowsListSourceKeyAndListField;
    [Test]
    procedure OtherComponentShowsCaptionAndHintOnly;
    [Test]
    procedure ComponentWithoutValuesHasNoBlock;
    [Test]
    procedure NoFormTextOrNoComponentHasNoBlock;
    [Test]
    procedure LongSqlIsWrappedAndCut;
    [Test]
    procedure BlockRendersMarkdownPlainTextAndSections;
    // Regel 2: Herkunft der Namen in FieldByName, FindField, ParamByName.
    [Test]
    procedure FieldNameFromPersistentField;
    [Test]
    procedure FieldNameFromSqlColumn;
    [Test]
    procedure FindFieldNameFromSqlAlias;
    [Test]
    procedure ParamNameFromPlaceholderWithType;
    [Test]
    procedure ParamNameFromParamsCollection;
    [Test]
    procedure FieldNameOfForeignDataModule;
    [Test]
    procedure UnknownNameIsHandledWithoutOrigin;
    [Test]
    procedure RuntimeDataSetHasNoOrigin;
    [Test]
    procedure OtherStringsAreNotHandled;
    // Hover als Ganzes (Regeln 1 bis 3).
    [Test]
    procedure HoverOnDataSetShowsFormBlockEverywhere;
    [Test]
    procedure HoverOnButtonShowsCaptionOnce;
    [Test]
    procedure HoverOnDataControlShowsChain;
    [Test]
    procedure HoverOnForeignDataModuleComponent;
    [Test]
    procedure HoverOnPlainComponentKeepsPropertyList;
    [Test]
    procedure HoverWithoutFormFileAsBefore;
    [Test]
    procedure HoverOnFieldNameShowsOrigin;
    [Test]
    procedure HoverOnUnknownFieldNameShowsNothing;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Lsp.Hover.Lookup;

const
  cMainFile = 'C:\P\uOrders.pas';
  cMainDfm = 'C:\P\uOrders.dfm';
  cDmFile = 'C:\P\uDM.pas';
  cDmDfm = 'C:\P\uDM.dfm';

  cMainUnit =
    'unit uOrders;'#13#10 +
    'interface'#13#10 +
    'uses'#13#10 +
    '  uDM;'#13#10 +
    'type'#13#10 +
    '  TfrmOrders = class(TForm)'#13#10 +
    '    qryOrders: TFDQuery;'#13#10 +
    '    qryDetails: TFDQuery;'#13#10 +
    '    dsOrders: TDataSource;'#13#10 +
    '    edName: TDBEdit;'#13#10 +
    '    cbKunde: TDBLookupComboBox;'#13#10 +
    '    btnSave: TButton;'#13#10 +
    '    pnlTop: TPanel;'#13#10 +
    '    procedure Probe;'#13#10 +
    '  end;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TfrmOrders.Probe;'#13#10 +
    'begin'#13#10 +
    '  qryOrders.FieldByName(''Preis'').AsCurrency := 1;'#13#10 +
    '  qryOrders.FieldByName(''Menge'').AsInteger := 1;'#13#10 +
    '  qryOrders.FindField(''Summe'').AsCurrency := 1;'#13#10 +
    '  qryOrders.ParamByName(''ID'').AsInteger := 1;'#13#10 +
    '  qryOrders.ParamByName(''Stand'').AsDateTime := 0;'#13#10 +
    '  qryOrders.FieldByName(''Unbekannt'').AsString := '''';'#13#10 +
    '  qryOrders.ParamByName(''Menge'').AsInteger := 1;'#13#10 +
    '  qryNeu.FieldByName(''Preis'').AsString := '''';'#13#10 +
    '  ShowMessage(''Preis'');'#13#10 +
    '  DM.qryKunden.FieldByName(''Ort'').AsString := '''';'#13#10 +
    '  edName.Text := '''';'#13#10 +
    '  btnSave.Click;'#13#10 +
    '  pnlTop.Hide;'#13#10 +
    'end;'#13#10 +
    'end.'#13#10;

  cMainForm =
    'object frmOrders: TfrmOrders'#13#10 +
    '  Left = 0'#13#10 +
    '  Caption = ''Bestellungen'''#13#10 +
    '  object qryOrders: TFDQuery'#13#10 +
    '    Connection = FDConnection1'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select ID, Menge, Preis * Menge as Summe'''#13#10 +
    '      ''from Orders'''#13#10 +
    '      ''where Kunde = :ID'')'#13#10 +
    '    Left = 8'#13#10 +
    '    Top = 8'#13#10 +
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
    '    object qryOrdersPreis: TCurrencyField'#13#10 +
    '      FieldName = ''Preis'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object qryDetails: TFDQuery'#13#10 +
    '    MasterSource = dsOrders'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select * from Details'')'#13#10 +
    '  end'#13#10 +
    '  object dsOrders: TDataSource'#13#10 +
    '    DataSet = qryOrders'#13#10 +
    '  end'#13#10 +
    '  object pnlTop: TPanel'#13#10 +
    '    Left = 0'#13#10 +
    '    Top = 0'#13#10 +
    '    object edName: TDBEdit'#13#10 +
    '      DataSource = dsOrders'#13#10 +
    '      DataField = ''Name'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object cbKunde: TDBLookupComboBox'#13#10 +
    '    DataSource = dsOrders'#13#10 +
    '    DataField = ''Kunde'''#13#10 +
    '    KeyField = ''ID'''#13#10 +
    '    ListField = ''Name'''#13#10 +
    '    ListSource = DM.dsKunden'#13#10 +
    '  end'#13#10 +
    '  object btnSave: TButton'#13#10 +
    '    Left = 4'#13#10 +
    '    Caption = ''Speichern'''#13#10 +
    '    Hint = ''Bestellung speichern'''#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  cDmUnit =
    'unit uDM;'#13#10 +
    'interface'#13#10 +
    'type'#13#10 +
    '  TDM = class(TDataModule)'#13#10 +
    '    qryKunden: TFDQuery;'#13#10 +
    '    dsKunden: TDataSource;'#13#10 +
    '  end;'#13#10 +
    'var'#13#10 +
    '  DM: TDM;'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'end.'#13#10;

  cDmForm =
    'object DM: TDM'#13#10 +
    '  object qryKunden: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select ID, Name, Ort from Kunden'')'#13#10 +
    '  end'#13#10 +
    '  object dsKunden: TDataSource'#13#10 +
    '    DataSet = qryKunden'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

/// <summary>Units und Formulardateien des Beispiels.</summary>
function ReadAll(const AFileName: string; out AText: string): Boolean;
begin
  AText := '';
  if SameText(AFileName, cMainFile) then
  begin
    AText := cMainUnit;
  end
  else if SameText(AFileName, cMainDfm) then
  begin
    AText := cMainForm;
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

/// <summary>Nur die Units, keine Formulardateien.</summary>
function ReadUnitsOnly(const AFileName: string; out AText: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFileName), '.pas') and ReadAll(AFileName, AText);
end;

function PositionOf(const AText, AMarker: string; AOccurrence, AOffset: Integer): TTextPosition;
var
  mIndex, mFound, mLine, mLineStart: Integer;
begin
  mFound := 0;
  mIndex := 0;
  repeat
    mIndex := Pos(AMarker, AText, mIndex + 1);
    if mIndex = 0 then
    begin
      raise Exception.CreateFmt('"%s" nicht gefunden', [AMarker]);
    end;
    Inc(mFound);
  until mFound = AOccurrence;
  mLine := 0;
  mLineStart := 1;
  for mFound := 1 to mIndex - 1 do
  begin
    if AText[mFound] = #10 then
    begin
      Inc(mLine);
      mLineStart := mFound + 1;
    end;
  end;
  Result := TTextPosition.Create(mLine, mIndex - mLineStart + AOffset);
end;

/// <summary>Wert der Zeile mit einer der Beschriftungen ANames (Zeilen mit #10 verbunden); '' ohne.</summary>
function RowValue(const ABlock: THoverFormBlock; const ANames: array of string): string;
var
  mRow: THoverFormRow;
  mName: string;
begin
  for mRow in ABlock.Rows do
  begin
    for mName in ANames do
    begin
      if SameText(mRow.Name, mName) then
      begin
        Exit(string.Join(#10, mRow.Lines));
      end;
    end;
  end;
  Result := '';
end;

function HasRow(const ABlock: THoverFormBlock; const ANames: array of string): Boolean;
var
  mRow: THoverFormRow;
  mName: string;
begin
  for mRow in ABlock.Rows do
  begin
    for mName in ANames do
    begin
      if SameText(mRow.Name, mName) then
      begin
        Exit(True);
      end;
    end;
  end;
  Result := False;
end;

function CountOf(const AText, APart: string): Integer;
var
  mIndex: Integer;
begin
  Result := 0;
  mIndex := Pos(APart, AText);
  while mIndex > 0 do
  begin
    Inc(Result);
    mIndex := Pos(APart, AText, mIndex + Length(APart));
  end;
end;

function Component(const AName, ADeclaration: string): THoverFormBlock;
begin
  Result := TLspHoverFormValues.Component(cMainForm, cMainDfm, 'TfrmOrders', AName, ADeclaration);
end;

{ THoverFormValuesTests }

procedure THoverFormValuesTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FIndex.AddUnit(TIndexExtractor.ExtractText(cDmUnit, cDmFile, nil));
  FIndex.AddUnit(TIndexExtractor.ExtractText(cMainUnit, cMainFile, nil));
  FResolver := TNameResolver.Create(FIndex);
end;

procedure THoverFormValuesTests.TearDown;
begin
  FResolver.Free;
  FIndex := nil;
end;

function THoverFormValuesTests.HoverAt(const AMarker: string; AOccurrence, AOffset: Integer;
  const AReadText: TDocReadText): THoverInfo;
var
  mTree: TSyntaxTree;
begin
  mTree := TSyntaxTreeCache.Parse(cMainUnit);
  try
    Result := TLspHoverLookup.InfoAt(THoverSource.Create(FResolver, FIndex, AReadText), mTree, cMainUnit,
      cMainFile, PositionOf(cMainUnit, AMarker, AOccurrence, AOffset), '');
  finally
    mTree.Free;
  end;
end;

function THoverFormValuesTests.NameAt(const AMarker: string; AOccurrence: Integer;
  out AName: THoverDataName): Boolean;
begin
  Result := TLspHoverFormValues.DataNameAt(cMainUnit, cMainFile, PositionOf(cMainUnit, AMarker, AOccurrence, 1),
    FIndex, ReadAll, AName);
end;

procedure THoverFormValuesTests.DataSetShowsSqlFieldsParamsAndConnection;
var
  mBlock: THoverFormBlock;
  mSql: string;
begin
  mBlock := Component('qryOrders', 'qryOrders: TFDQuery;');
  Assert.IsFalse(mBlock.IsEmpty);
  Assert.AreEqual(cMainDfm, mBlock.FormFile);
  Assert.AreEqual(3, mBlock.Line, 'Zeile des Objekts in der Formulardatei');
  mSql := RowValue(mBlock, ['SQL']);
  Assert.IsTrue(StartsStr('select ID, Menge, Preis * Menge as Summe', mSql), mSql);
  Assert.IsTrue(ContainsStr(mSql, 'from Orders'), mSql);
  Assert.IsTrue(ContainsStr(mSql, 'where Kunde = :ID'), mSql);
  // Ein persistentes Feld; Parameter: Platzhalter ID und die Einträge ID und Stand, ohne Doppelte.
  Assert.AreEqual('1', RowValue(mBlock, ['Persistente Felder', 'Persistent fields']));
  Assert.AreEqual('2', RowValue(mBlock, ['Parameter', 'Parameters']));
  Assert.AreEqual('FDConnection1', RowValue(mBlock, ['Connection']));
  // Die Klasse steht schon in der Deklaration; Left und Top gehören nicht zum Block.
  Assert.IsFalse(HasRow(mBlock, ['Klasse', 'Class']));
  Assert.IsFalse(HasRow(mBlock, ['Left', 'Top']));
end;

procedure THoverFormValuesTests.DataSetShowsClassOnlyWhenDeclarationDiffers;
begin
  Assert.AreEqual('TFDQuery', RowValue(Component('qryOrders', 'qryOrders: TDataSet;'), ['Klasse', 'Class']));
  Assert.IsFalse(HasRow(Component('qryOrders', 'qryOrders: FireDAC.Comp.Client.TFDQuery;'), ['Klasse', 'Class']));
end;

procedure THoverFormValuesTests.DataSetShowsMasterSourceAsChain;
var
  mBlock: THoverFormBlock;
begin
  mBlock := Component('qryDetails', 'qryDetails: TFDQuery;');
  Assert.AreEqual('dsOrders → qryOrders', RowValue(mBlock, ['MasterSource']));
  Assert.AreEqual('select * from Details', RowValue(mBlock, ['SQL']));
  // Ohne persistente Felder und Parameter keine Zählzeilen.
  Assert.IsFalse(HasRow(mBlock, ['Persistente Felder', 'Persistent fields', 'Parameter', 'Parameters']));
end;

procedure THoverFormValuesTests.DataSourceShowsDataSet;
var
  mBlock: THoverFormBlock;
begin
  mBlock := Component('dsOrders', 'dsOrders: TDataSource;');
  Assert.AreEqual(1, Integer(Length(mBlock.Rows)));
  Assert.AreEqual('qryOrders', RowValue(mBlock, ['DataSet']));
end;

procedure THoverFormValuesTests.DataControlShowsSourceChainAndField;
var
  mBlock: THoverFormBlock;
begin
  // edName steht im Panel: Die Suche geht durch die Kindobjekte.
  mBlock := Component('edName', 'edName: TDBEdit;');
  Assert.AreEqual('dsOrders → qryOrders', RowValue(mBlock, ['DataSource']));
  Assert.AreEqual('Name', RowValue(mBlock, ['DataField']));
  Assert.AreEqual(2, Integer(Length(mBlock.Rows)));
end;

procedure THoverFormValuesTests.LookupControlShowsListSourceKeyAndListField;
var
  mBlock: THoverFormBlock;
begin
  mBlock := Component('cbKunde', 'cbKunde: TDBLookupComboBox;');
  Assert.AreEqual('dsOrders → qryOrders', RowValue(mBlock, ['DataSource']));
  Assert.AreEqual('Kunde', RowValue(mBlock, ['DataField']));
  // Verweis in ein anderes Datenmodul: ohne Kette.
  Assert.AreEqual('DM.dsKunden', RowValue(mBlock, ['ListSource']));
  Assert.AreEqual('ID', RowValue(mBlock, ['KeyField']));
  Assert.AreEqual('Name', RowValue(mBlock, ['ListField']));
end;

procedure THoverFormValuesTests.OtherComponentShowsCaptionAndHintOnly;
var
  mBlock: THoverFormBlock;
begin
  mBlock := Component('btnSave', 'btnSave: TButton;');
  Assert.AreEqual(2, Integer(Length(mBlock.Rows)));
  Assert.AreEqual('Speichern', RowValue(mBlock, ['Caption']));
  Assert.AreEqual('Bestellung speichern', RowValue(mBlock, ['Hint']));
  Assert.IsFalse(HasRow(mBlock, ['Left']));
end;

procedure THoverFormValuesTests.ComponentWithoutValuesHasNoBlock;
begin
  // Panel nur mit Left und Top: kein Block, der Hover zeigt dann die Properties wie bisher.
  Assert.IsTrue(Component('pnlTop', 'pnlTop: TPanel;').IsEmpty);
end;

procedure THoverFormValuesTests.NoFormTextOrNoComponentHasNoBlock;
begin
  Assert.IsTrue(TLspHoverFormValues.Component('', cMainDfm, 'TfrmOrders', 'qryOrders', '').IsEmpty);
  Assert.IsTrue(Component('qryFehlt', 'qryFehlt: TFDQuery;').IsEmpty);
  // Andere Formularklasse: nicht dieses Formular.
  Assert.IsTrue(TLspHoverFormValues.Component(cMainForm, cMainDfm, 'TfrmAnders', 'qryOrders', '').IsEmpty);
  // Das Formular selbst ist keine Komponente darin.
  Assert.IsTrue(Component('frmOrders', '').IsEmpty);
end;

procedure THoverFormValuesTests.LongSqlIsWrappedAndCut;
var
  mSql, mLine: string;
  mLines: TArray<string>;
  mIndex: Integer;
begin
  mSql := 'select A, B, C from T';
  for mIndex := 1 to 20 do
  begin
    mSql := mSql + ' where X' + IntToStr(mIndex) + ' = :P' + IntToStr(mIndex) + ' and Y = 1';
  end;
  mLines := TLspHoverFormValues.SqlLines(mSql);
  Assert.AreEqual(TLspHoverFormValues.cMaxSqlLines, Integer(Length(mLines)));
  Assert.IsTrue(EndsStr('…', mLines[High(mLines)]), mLines[High(mLines)]);
  for mLine in mLines do
  begin
    Assert.IsTrue(Length(mLine) <= TLspHoverFormValues.cMaxSqlLineLength + 2, mLine);
  end;
  // Kurze Anweisung: eine Zeile, Leerraum zusammengefasst; ohne Text keine Zeile.
  mLines := TLspHoverFormValues.SqlLines('select *'#13#10'  from T');
  Assert.AreEqual(1, Integer(Length(mLines)));
  Assert.AreEqual('select * from T', mLines[0]);
  Assert.AreEqual(0, Integer(Length(TLspHoverFormValues.SqlLines('   '))));
end;

procedure THoverFormValuesTests.BlockRendersMarkdownPlainTextAndSections;
var
  mBlock: THoverFormBlock;
  mMarkdown, mPlain, mJson: string;
  mSections: TJSONArray;
begin
  mBlock := Component('qryOrders', 'qryOrders: TFDQuery;');
  mMarkdown := mBlock.ToMarkdown;
  Assert.IsTrue(ContainsStr(mMarkdown, 'uOrders.dfm'), mMarkdown);
  Assert.IsTrue(ContainsStr(mMarkdown, '#L4)'), mMarkdown);
  Assert.IsTrue(ContainsStr(mMarkdown, '- SQL:'#10'  ```sql'#10'  select ID'), mMarkdown);
  Assert.IsTrue(ContainsStr(mMarkdown, '- Connection: `FDConnection1`'), mMarkdown);
  mPlain := mBlock.ToPlainText;
  Assert.IsTrue(ContainsStr(mPlain, 'SQL: select ID'), mPlain);
  Assert.IsTrue(ContainsStr(mPlain, #10'     from Orders'), mPlain);
  Assert.IsFalse(ContainsStr(mPlain, '`'), mPlain);
  mSections := TJSONArray.Create;
  try
    mBlock.AddSections(mSections);
    Assert.AreEqual(Integer(Length(mBlock.Rows)), mSections.Count);
    mJson := mSections.ToJSON;
    Assert.IsTrue(ContainsStr(mJson, '"kind":"unitContents"'), mJson);
    Assert.IsTrue(ContainsStr(mJson, '"name":"SQL"'), mJson);
    Assert.IsTrue(ContainsStr(mJson, '"kind":"br"'), mJson);
    Assert.IsTrue(ContainsStr(mJson, '"kind":"code","text":"FDConnection1"'), mJson);
    Assert.IsTrue(ContainsStr(mJson, '(uOrders.dfm)'), mJson);
  finally
    mSections.Free;
  end;
  // Leerer Block: nichts.
  mBlock := Default(THoverFormBlock);
  Assert.AreEqual('', mBlock.ToMarkdown);
  Assert.AreEqual('', mBlock.ToPlainText);
end;

procedure THoverFormValuesTests.FieldNameFromPersistentField;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(NameAt('''Preis''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('qryOrdersPreis: TCurrencyField', mName.Declaration);
  Assert.AreEqual('field', mName.Kind);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`qryOrdersPreis: TCurrencyField`'), mName.Documentation);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`qryOrders`'), mName.Documentation);
  // Persistente Felder brauchen keine SQL-Anweisung im Block.
  Assert.IsTrue(mName.Form.IsEmpty);
end;

procedure THoverFormValuesTests.FieldNameFromSqlColumn;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(NameAt('''Menge''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Menge', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`qryOrders`'), mName.Documentation);
  Assert.IsTrue(StartsStr('select ID', RowValue(mName.Form, ['SQL'])));
end;

procedure THoverFormValuesTests.FindFieldNameFromSqlAlias;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(NameAt('''Summe''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Summe', mName.Declaration);
end;

procedure THoverFormValuesTests.ParamNameFromPlaceholderWithType;
var
  mName: THoverDataName;
begin
  Assert.IsTrue(NameAt('''ID''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual(':ID', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`:ID`'), mName.Documentation);
  Assert.IsTrue(ContainsStr(mName.Documentation, '(ftInteger)'), mName.Documentation);
  Assert.IsFalse(RowValue(mName.Form, ['SQL']) = '');
end;

procedure THoverFormValuesTests.ParamNameFromParamsCollection;
var
  mName: THoverDataName;
begin
  // Stand steht nur in der Sammlung, nicht in der Anweisung.
  Assert.IsTrue(NameAt('''Stand''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Stand', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '(ftDate)'), mName.Documentation);
  Assert.IsTrue(mName.Form.IsEmpty);
end;

procedure THoverFormValuesTests.FieldNameOfForeignDataModule;
var
  mName: THoverDataName;
begin
  // DM.qryKunden: Formulardatei der Unit, die die globale Variable DM deklariert.
  Assert.IsTrue(NameAt('''Ort''', 1, mName));
  Assert.IsTrue(mName.Found);
  Assert.AreEqual('Ort', mName.Declaration);
  Assert.IsTrue(ContainsStr(mName.Documentation, '`DM.qryKunden`'), mName.Documentation);
  Assert.AreEqual(cDmDfm, mName.Form.FormFile);
end;

procedure THoverFormValuesTests.UnknownNameIsHandledWithoutOrigin;
var
  mName: THoverDataName;
begin
  // Im Aufruf, aber unbekannt: behandelt (sonst sucht der Hover ein Symbol), ohne Inhalt.
  Assert.IsTrue(NameAt('''Unbekannt''', 1, mName));
  Assert.IsFalse(mName.Found);
  Assert.AreEqual('', mName.Declaration);
  Assert.AreEqual('', mName.Documentation);
  // Menge ist eine Spalte, aber kein Parameter.
  Assert.IsTrue(NameAt('''Menge''', 2, mName));
  Assert.IsFalse(mName.Found);
end;

procedure THoverFormValuesTests.RuntimeDataSetHasNoOrigin;
var
  mName: THoverDataName;
begin
  // qryNeu steht nicht in der Formulardatei.
  Assert.IsTrue(NameAt('''Preis''', 2, mName));
  Assert.IsFalse(mName.Found);
end;

procedure THoverFormValuesTests.OtherStringsAreNotHandled;
var
  mName: THoverDataName;
begin
  Assert.IsFalse(NameAt('''Preis''', 3, mName));
  Assert.IsFalse(mName.Found);
  // Außerhalb des Literals (auf dem Methodennamen).
  Assert.IsFalse(TLspHoverFormValues.DataNameAt(cMainUnit, cMainFile, PositionOf(cMainUnit, 'FieldByName', 1, 2),
    FIndex, ReadAll, mName));
end;

procedure THoverFormValuesTests.HoverOnDataSetShowsFormBlockEverywhere;
var
  mInfo: THoverInfo;
  mJson: TJSONObject;
  mText: string;
begin
  mInfo := HoverAt('qryOrders.FieldByName', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual('qryOrders: TFDQuery;', mInfo.Declaration);
  Assert.IsFalse(mInfo.Form.IsEmpty);
  // Der Block ersetzt die Liste aller Properties.
  Assert.AreEqual('', mInfo.FormValues);
  Assert.IsTrue(ContainsStr(mInfo.ToMarkdown, '```sql'), mInfo.ToMarkdown);
  Assert.IsFalse(ContainsStr(mInfo.ToMarkdown, 'Left'), mInfo.ToMarkdown);
  Assert.IsTrue(ContainsStr(mInfo.ToPlainText, 'SQL: select ID'), mInfo.ToPlainText);
  mJson := mInfo.ToDpccJson;
  try
    mText := mJson.ToJSON;
    Assert.IsTrue(ContainsStr(mText, '"kind":"unitContents"'), mText);
    Assert.IsTrue(ContainsStr(mText, '"name":"Connection"'), mText);
  finally
    mJson.Free;
  end;
end;

procedure THoverFormValuesTests.HoverOnButtonShowsCaptionOnce;
var
  mInfo: THoverInfo;
begin
  mInfo := HoverAt('btnSave.Click', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual('Speichern', RowValue(mInfo.Form, ['Caption']));
  Assert.AreEqual(1, CountOf(mInfo.ToMarkdown, 'Speichern'), mInfo.ToMarkdown);
  Assert.AreEqual(1, CountOf(mInfo.ToPlainText, 'Speichern'), mInfo.ToPlainText);
end;

procedure THoverFormValuesTests.HoverOnDataControlShowsChain;
var
  mInfo: THoverInfo;
begin
  mInfo := HoverAt('edName.Text', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual('dsOrders → qryOrders', RowValue(mInfo.Form, ['DataSource']));
  Assert.AreEqual('Name', RowValue(mInfo.Form, ['DataField']));
end;

procedure THoverFormValuesTests.HoverOnForeignDataModuleComponent;
var
  mInfo: THoverInfo;
begin
  mInfo := HoverAt('qryKunden.FieldByName', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual(cDmDfm, mInfo.Form.FormFile);
  Assert.AreEqual('select ID, Name, Ort from Kunden', RowValue(mInfo.Form, ['SQL']));
end;

procedure THoverFormValuesTests.HoverOnPlainComponentKeepsPropertyList;
var
  mInfo: THoverInfo;
begin
  mInfo := HoverAt('pnlTop.Hide', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.IsTrue(mInfo.Form.IsEmpty);
  Assert.IsTrue(ContainsStr(mInfo.FormValues, 'Left'), mInfo.FormValues);
end;

procedure THoverFormValuesTests.HoverWithoutFormFileAsBefore;
var
  mInfo: THoverInfo;
begin
  mInfo := HoverAt('qryOrders.FieldByName', 1, 1, ReadUnitsOnly);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual('qryOrders: TFDQuery;', mInfo.Declaration);
  Assert.IsTrue(mInfo.Form.IsEmpty);
  Assert.AreEqual('', mInfo.FormValues);
  // Name im String ohne Formulardatei: kein Hover.
  Assert.IsFalse(HoverAt('''Preis''', 1, 1, ReadUnitsOnly).Found);
end;

procedure THoverFormValuesTests.HoverOnFieldNameShowsOrigin;
var
  mInfo: THoverInfo;
  mJson: TJSONObject;
  mText: string;
begin
  mInfo := HoverAt('''Preis''', 1, 2, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.AreEqual('qryOrdersPreis: TCurrencyField', mInfo.Declaration);
  Assert.AreEqual('field', mInfo.Kind);
  mInfo := HoverAt('''Menge''', 1, 1, ReadAll);
  Assert.IsTrue(mInfo.Found);
  Assert.IsTrue(ContainsStr(mInfo.ToMarkdown, '```sql'), mInfo.ToMarkdown);
  mJson := mInfo.ToDpccJson;
  try
    mText := mJson.ToJSON;
    // Herkunft als Klartext, die Anweisung als Abschnitt.
    Assert.IsTrue(ContainsStr(mText, '"documentationText"'), mText);
    Assert.IsTrue(ContainsStr(mText, '"name":"SQL"'), mText);
  finally
    mJson.Free;
  end;
end;

procedure THoverFormValuesTests.HoverOnUnknownFieldNameShowsNothing;
begin
  Assert.IsFalse(HoverAt('''Unbekannt''', 1, 2, ReadAll).Found);
  Assert.IsFalse(HoverAt('''Menge''', 2, 2, ReadAll).Found);
  Assert.IsFalse(HoverAt('''Preis''', 2, 2, ReadAll).Found);
end;

initialization
  TDUnitX.RegisterTestFixture(THoverFormValuesTests);

end.
