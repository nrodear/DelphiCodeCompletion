unit dpcc.Common.Lsp.Hover.FormValues;

// Werte aus der Formulardatei im Hover, gleich für Markdown, Klartext und den dpcc-Tooltip.
//
// Über einer Komponente des Formulars (qryOrders, dsOrders, edName) steht unter der Deklaration ein Block
// „Formular“ mit dem, was die Formulardatei über die Daten der Komponente sagt:
// - Datenmenge: Klasse (nur, wenn sie von der deklarierten abweicht), SQL-Text (umbrochen mit TSqlText.Layout
//   und gekürzt), Zahl der persistenten Felder und der Parameter, Connection/Database und MasterSource.
// - TDataSource: DataSet.
// - Datensensitive Controls: DataSource → DataSet als Kette, DataField, bei Lookup-Controls ListSource, KeyField
//   und ListField.
// - Andere Komponenten: Caption, Text und Hint.
// Der Block ersetzt die Liste aller Properties (TFormInfo.FieldMarkdown, #126), damit nichts doppelt steht; hat
// die Komponente keinen dieser Werte, bleibt die Liste wie bisher.
//
// Über dem Namen in FieldByName('…'), FindField('…') und ParamByName('…') steht seine Herkunft: persistentes
// Feld, Spalte der SQL-Anweisung, Platzhalter der Anweisung oder Eintrag der Params-Sammlung. Einen unbekannten
// Namen zeigt der Hover nicht an, ohne Warnung. Die Anweisung kommt wie bei den Vorschlägen zuerst aus dem Quelltext
// der Routine vor der Stelle (TSqlInCode: SQL.Text :=, SQL.Add, CommandText, Open('…') …, auch im Rumpf von
// "with Q do"), sonst aus der Formulardatei; der Block heißt dann „Quelltext“ und nennt die Zeile der Zuweisung.
// Steht dort eine Anweisung, gelten Einträge der Params-Sammlung nur noch für ihre Platzhalter (wie bei den
// Vorschlägen). FieldByName('…') ohne Datenmenge davor gilt im Rumpf von "with Q do" für Q.
//
// Im dpcc-Tooltip erscheint der Block als Zeilen unter einer Überschrift: Abschnitte der Art "unitContents", die
// der Tooltip seit #1921 als Tabelle zeigt. So braucht das Plugin keine eigene Darstellung.
//
// Gelesen wird nur über die Lesefunktion des Hovers (offene Dokumente, sonst die Datei), wie für die übrigen
// Teile des Hovers; Formulardateien über cMaxFormLength Zeichen bleiben unberücksichtigt.

interface

uses
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.Documentation;

type
  {$SCOPEDENUMS ON}
  /// <summary>Darstellung eines Werts: Text (Caption, Anzahl), Code (Namen, Klassen) oder SQL (mehrzeilig).
  /// </summary>
  THoverFormValueKind = (Text, Code, Sql);
  {$SCOPEDENUMS OFF}

  /// <summary>Zeile des Blocks „Formular“: Beschriftung und Wert; Lines hat mindestens einen Eintrag, bei Sql je
  /// Zeile der Anweisung einen.</summary>
  THoverFormRow = record
    Name: string;
    Kind: THoverFormValueKind;
    Lines: TArray<string>;
    class function Create(const AName: string; AKind: THoverFormValueKind;
      const ALines: TArray<string>): THoverFormRow; static;
  end;

  /// <summary>Block „Formular“ im Hover; ohne Zeilen leer (dann zeigt der Hover nichts davon).</summary>
  THoverFormBlock = record
    /// <summary>Formulardatei und Zeile (0-basiert) des Objekts darin; bei FromCode die Unit und die Zeile der
    /// Zuweisung des SQL-Textes.</summary>
    FormFile: string;
    Line: Integer;
    Rows: TArray<THoverFormRow>;
    /// <summary>Die Anweisung stammt aus dem Quelltext der Routine (Überschrift „Quelltext“ statt „Formular“).
    /// </summary>
    FromCode: Boolean;
    function IsEmpty: Boolean;
    function ToMarkdown: string;
    function ToPlainText: string;
    /// <summary>Hängt je Zeile einen Abschnitt "unitContents" mit der Überschrift FORMULAR (Datei) an ASections;
    /// der dpcc-Tooltip zeigt sie als Tabelle.</summary>
    procedure AddSections(ASections: TJSONArray);
  end;

  /// <summary>Herkunft des Namens in FieldByName('…'), FindField('…') bzw. ParamByName('…'); Found = False, wenn
  /// die Formulardatei den Namen nicht kennt.</summary>
  THoverDataName = record
    Found: Boolean;
    /// <summary>Kopfzeile: "qryOrdersPreis: TCurrencyField", Spaltenname bzw. ":ID".</summary>
    Declaration: string;
    /// <summary>Art für Badge und Kopfzeile ("field") bzw. ''.</summary>
    Kind: string;
    /// <summary>Herkunft als Markdown-Satz.</summary>
    Documentation: string;
    /// <summary>SQL-Anweisung der Datenmenge bei Spalten und Platzhaltern; sonst leer.</summary>
    Form: THoverFormBlock;
  end;

  TLspHoverFormValues = class
  public const
    /// <summary>Größere Formulardateien liest der Hover nicht aus.</summary>
    cMaxFormLength = 8 * 1024 * 1024;
    /// <summary>Breite, bis zu der TSqlText.Layout eine Anweisung in einer Zeile lässt.</summary>
    cSqlLineLength = 60;
    /// <summary>Längere Zeilen der Anweisung kürzt der Hover mit "…".</summary>
    cMaxSqlLineLength = 90;
    /// <summary>Höchstens so viele Zeilen der Anweisung; danach " …".</summary>
    cMaxSqlLines = 8;
    /// <summary>Vom SQL-Text liest der Hover höchstens so viele Zeichen.</summary>
    cMaxSqlLength = 2000;
    /// <summary>Caption, Text und Hint kürzt der Hover nach so vielen Zeichen mit "…".</summary>
    cMaxTextLength = 60;
  public
    /// <summary>Block „Formular“ der Komponente AName im Formular AFormText (Datei AFormFile) mit der
    /// Formularklasse AFormClass. ADeclaration ist die Deklaration des Felds ("qryOrders: TFDQuery;"): Steht die
    /// Klasse aus der Formulardatei schon darin, entfällt die Zeile Klasse. Leer ohne Formulartext, ohne die
    /// Komponente oder ohne passende Werte.</summary>
    class function Component(const AFormText, AFormFile, AFormClass, AName,
      ADeclaration: string): THoverFormBlock; static;
    /// <summary>Steht APosition im ersten Argument von FieldByName, FindField oder ParamByName an einer
    /// Datenmenge (TDataFieldNames.CallAt)? Dann True und in AName die Herkunft des Namens aus der Formulardatei
    /// der Unit AFileName (Text AText) bzw. bei "DM.qryOrders" aus der des Datenmoduls, das AIndex als globale
    /// Variable kennt. AName.Found = False, wenn der Name dort nicht vorkommt.</summary>
    class function DataNameAt(const AText, AFileName: string; const APosition: TTextPosition;
      const AIndex: ISymbolIndex; const AReadText: TDocReadText; out AName: THoverDataName): Boolean; static;
    /// <summary>ASql in Zeilen vor from, where, and, join usw. (TSqlText.Layout), jede höchstens
    /// cMaxSqlLineLength Zeichen, höchstens cMaxSqlLines Zeilen; leer ohne Text.</summary>
    class function SqlLines(const ASql: string): TArray<string>; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  System.RegularExpressions,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Dfm.Contract,
  dpcc.Common.Dfm.Parser,
  dpcc.Common.Dfm.FormFiles,
  dpcc.Common.Dfm.FormInfo,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Common.Editing.SqlText,
  dpcc.Common.Editing.SqlInCode,
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Localization.Texts;

{$SCOPEDENUMS ON}

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TFormValuesText = (Heading, PlainHeading, SectionHeading, ClassLabel, FieldsLabel, ParamsLabel, PersistentField,
    SqlColumn, Placeholder, PlaceholderTyped, ParamEntry, ParamEntryTyped, CodeHeading, CodePlainHeading,
    CodeSectionHeading);

const
  cTexts: array[TFormValuesText] of TDpccText = (
    (De: '**Formular** (%s, [Zeile %d](%s#L%d))'; En: '**Form** (%s, [line %d](%s#L%d))'),
    (De: 'Formular (%s, Zeile %d)'; En: 'Form (%s, line %d)'),
    (De: 'FORMULAR (%s)'; En: 'FORM (%s)'),
    (De: 'Klasse'; En: 'Class'),
    (De: 'Persistente Felder'; En: 'Persistent fields'),
    (De: 'Parameter'; En: 'Parameters'),
    (De: 'Persistentes Feld `%s: %s` von `%s`'; En: 'Persistent field `%s: %s` of `%s`'),
    (De: 'Spalte der SQL-Anweisung von `%s`'; En: 'Column of the SQL statement of `%s`'),
    (De: 'Platzhalter `:%s` der Anweisung von `%s`'; En: 'Placeholder `:%s` in the statement of `%s`'),
    (De: 'Platzhalter `:%s` der Anweisung von `%s`, Eintrag der Params-Sammlung (%s)';
     En: 'Placeholder `:%s` in the statement of `%s`, entry of the Params collection (%s)'),
    (De: 'Eintrag der Params-Sammlung von `%s`'; En: 'Entry of the Params collection of `%s`'),
    (De: 'Eintrag der Params-Sammlung von `%s` (%s)'; En: 'Entry of the Params collection of `%s` (%s)'),
    (De: '**Quelltext** (%s, [Zeile %d](%s#L%d))'; En: '**Source code** (%s, [line %d](%s#L%d))'),
    (De: 'Quelltext (%s, Zeile %d)'; En: 'Source code (%s, line %d)'),
    (De: 'QUELLTEXT (%s)'; En: 'SOURCE CODE (%s)'));

{$SCOPEDENUMS OFF}

const
  cSectionKind = 'unitContents';
  cSqlLabel = 'SQL';
  cFieldKind = 'field';
  cArrow = ' → ';
  /// <summary>Verbindung einer Datenmenge (FireDAC, ADO, dbExpress, BDE, IBX …).</summary>
  cConnectionProperties: array[0..3] of string = ('Connection', 'ConnectionName', 'Database', 'DatabaseName');
  /// <summary>Master einer Datenmenge: MasterSource bzw. DataSource bei ADO und BDE.</summary>
  cMasterProperties: array[0..1] of string = ('MasterSource', 'DataSource');
  cOtherDataSetProperties: array[0..2] of string = ('MasterSource', 'TableName', 'CommandText');
  cControlProperties: array[0..2] of string = ('DataSource', 'DataField', 'ListSource');
  cTextProperties: array[0..2] of string = ('Caption', 'Text', 'Hint');
  /// <summary>Klassen von Datenmengen am Namensende (TFDQuery, TADOTable, TClientDataSet, TFDMemTable …).
  /// </summary>
  cDataSetClassPattern = '(Query|Table|DataSet|StoredProc)$';

{ THoverFormRow }

class function THoverFormRow.Create(const AName: string; AKind: THoverFormValueKind;
  const ALines: TArray<string>): THoverFormRow;
begin
  Result.Name := AName;
  Result.Kind := AKind;
  Result.Lines := ALines;
end;

{ Formulardatei }

/// <summary>Wert der Property AName von AObject: Literale als Text, sonst wie in der Datei (Namen, Aufzählungen);
/// False ohne die Property.</summary>
function PropertyText(AObject: TDfmObject; const AName: string; out AText: string): Boolean;
var
  mProp: TDfmProperty;
begin
  AText := '';
  for mProp in AObject.Properties do
  begin
    if SameText(mProp.Name, AName) then
    begin
      if not TStringLiterals.PlainText(mProp.Value, AText) then
      begin
        AText := Trim(mProp.Value);
      end;
      Exit(True);
    end;
  end;
  Result := False;
end;

function HasAnyProperty(AObject: TDfmObject; const ANames: array of string): Boolean;
var
  mName, mDummy: string;
begin
  for mName in ANames do
  begin
    if PropertyText(AObject, mName, mDummy) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Objekt AName unter AObject (auch AObject selbst); Einträge von Sammlungen zählen nicht.</summary>
function FindNamed(AObject: TDfmObject; const AName: string): TDfmObject;
var
  mChild: TDfmObject;
begin
  if (AObject.Kind <> TDfmObjectKind.Item) and SameText(AObject.Name, AName) then
  begin
    Exit(AObject);
  end;
  for mChild in AObject.Children do
  begin
    Result := FindNamed(mChild, AName);
    if Result <> nil then
    begin
      Exit;
    end;
  end;
  Result := nil;
end;

/// <summary>SQL.Strings bzw. CommandText von AObject als Text; '' ohne.</summary>
function ObjectSql(AObject: TDfmObject): string;
var
  mProp: TDfmProperty;
begin
  Result := '';
  for mProp in AObject.Properties do
  begin
    if SameText(mProp.Name, 'SQL.Strings') or SameText(mProp.Name, 'CommandText') then
    begin
      if not TSqlText.FormValue(mProp.Value, Result) then
      begin
        Result := '';
      end;
      Exit;
    end;
  end;
end;

/// <summary>Persistentes Feld: Kindobjekt mit FieldName (wie in TDataFieldNames).</summary>
function IsPersistentField(AChild: TDfmObject; out AFieldName: string): Boolean;
begin
  AFieldName := '';
  Result := (AChild.Kind <> TDfmObjectKind.Item) and PropertyText(AChild, 'FieldName', AFieldName) and
    (AFieldName <> '');
end;

/// <summary>Eintrag der Params-, Parameters- bzw. ParamData-Sammlung: Name und DataType wie in der Datei
/// ("ftInteger"; '' bei ftUnknown oder ohne).</summary>
function IsParamItem(AChild: TDfmObject; out AName, ADataType: string): Boolean;
var
  mDummy: string;
begin
  ADataType := '';
  Result := (AChild.Kind = TDfmObjectKind.Item) and PropertyText(AChild, 'Name', AName) and (AName <> '') and
    (PropertyText(AChild, 'ParamType', mDummy) or PropertyText(AChild, 'Direction', mDummy));
  if Result and PropertyText(AChild, 'DataType', ADataType) and SameText(ADataType, 'ftUnknown') then
  begin
    ADataType := '';
  end;
end;

function CountFields(ADataSet: TDfmObject): Integer;
var
  mChild: TDfmObject;
  mName: string;
begin
  Result := 0;
  for mChild in ADataSet.Children do
  begin
    if IsPersistentField(mChild, mName) then
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Platzhalter der Anweisung und Einträge der Parametersammlungen, ohne Doppelte.</summary>
function CountParams(ADataSet: TDfmObject; const ASql: string): Integer;
var
  mNames: TList<string>;
  mName, mDataType: string;
  mChild: TDfmObject;

  procedure Add(const AName: string);
  var
    mKnown: string;
  begin
    for mKnown in mNames do
    begin
      if SameText(mKnown, AName) then
      begin
        Exit;
      end;
    end;
    mNames.Add(AName);
  end;

begin
  mNames := TList<string>.Create;
  try
    for mName in TSqlText.Params(ASql) do
    begin
      Add(mName);
    end;
    for mChild in ADataSet.Children do
    begin
      if IsParamItem(mChild, mName, mDataType) then
      begin
        Add(mName);
      end;
    end;
    Result := mNames.Count;
  finally
    mNames.Free;
  end;
end;

function IsDataSet(AObject: TDfmObject; const ASql: string): Boolean;
begin
  Result := (ASql <> '') or HasAnyProperty(AObject, cConnectionProperties) or
    HasAnyProperty(AObject, cOtherDataSetProperties) or
    TRegEx.IsMatch(AObject.TypeName, cDataSetClassPattern, [roIgnoreCase]) or (CountFields(AObject) > 0);
end;

/// <summary>Steht die Klasse ATypeName schon als Typ in ADeclaration ("qryOrders: TFDQuery;")?</summary>
function DeclaresClass(const ADeclaration, ATypeName: string): Boolean;
begin
  Result := TRegEx.IsMatch(ADeclaration, ':\s*(\w+\.)*' + TRegEx.Escape(ATypeName) + '\b', [roIgnoreCase]);
end;

/// <summary>"dsOrders → qryOrders": ASource und die Datenmenge, die die Formulardatei ihm zuweist. Ohne Zuweisung
/// und bei Verweisen in andere Formulare (DM.dsOrders) nur ASource.</summary>
function SourceChain(ARoot: TDfmObject; const ASource: string): string;
var
  mSource: TDfmObject;
  mDataSet: string;
begin
  Result := ASource;
  if Pos('.', ASource) > 0 then
  begin
    Exit;
  end;
  mSource := FindNamed(ARoot, ASource);
  if (mSource <> nil) and PropertyText(mSource, 'DataSet', mDataSet) and (mDataSet <> '') then
  begin
    Result := ASource + cArrow + mDataSet;
  end;
end;

{ Zeilen }

procedure AddRow(var ARows: TArray<THoverFormRow>; const AName: string; AKind: THoverFormValueKind;
  const AValue: string);
begin
  if AValue <> '' then
  begin
    ARows := ARows + [THoverFormRow.Create(AName, AKind, [AValue])];
  end;
end;

procedure AddSqlRow(var ARows: TArray<THoverFormRow>; const ASql: string);
var
  mLines: TArray<string>;
begin
  mLines := TLspHoverFormValues.SqlLines(ASql);
  if Length(mLines) > 0 then
  begin
    ARows := ARows + [THoverFormRow.Create(cSqlLabel, THoverFormValueKind.Sql, mLines)];
  end;
end;

/// <summary>Property AName als Name (Connection, DataField …).</summary>
procedure AddProperty(var ARows: TArray<THoverFormRow>; AObject: TDfmObject; const AName: string);
var
  mValue: string;
begin
  if PropertyText(AObject, AName, mValue) then
  begin
    AddRow(ARows, AName, THoverFormValueKind.Code, mValue);
  end;
end;

/// <summary>Verweis auf eine TDataSource als Kette bis zur Datenmenge.</summary>
procedure AddSource(var ARows: TArray<THoverFormRow>; ARoot, AObject: TDfmObject; const AName: string);
var
  mValue: string;
begin
  if PropertyText(AObject, AName, mValue) and (mValue <> '') then
  begin
    AddRow(ARows, AName, THoverFormValueKind.Code, SourceChain(ARoot, mValue));
  end;
end;

procedure AddDataSetRows(var ARows: TArray<THoverFormRow>; ARoot, AObject: TDfmObject;
  const ASql, ADeclaration: string);
var
  mName: string;
  mCount: Integer;
begin
  if not DeclaresClass(ADeclaration, AObject.TypeName) then
  begin
    AddRow(ARows, cTexts[TFormValuesText.ClassLabel].Text, THoverFormValueKind.Code, AObject.TypeName);
  end;
  AddSqlRow(ARows, ASql);
  mCount := CountFields(AObject);
  if mCount > 0 then
  begin
    AddRow(ARows, cTexts[TFormValuesText.FieldsLabel].Text, THoverFormValueKind.Text, IntToStr(mCount));
  end;
  mCount := CountParams(AObject, ASql);
  if mCount > 0 then
  begin
    AddRow(ARows, cTexts[TFormValuesText.ParamsLabel].Text, THoverFormValueKind.Text, IntToStr(mCount));
  end;
  for mName in cConnectionProperties do
  begin
    AddProperty(ARows, AObject, mName);
  end;
  for mName in cMasterProperties do
  begin
    AddSource(ARows, ARoot, AObject, mName);
  end;
end;

procedure AddControlRows(var ARows: TArray<THoverFormRow>; ARoot, AObject: TDfmObject);
begin
  AddSource(ARows, ARoot, AObject, 'DataSource');
  AddProperty(ARows, AObject, 'DataField');
  AddSource(ARows, ARoot, AObject, 'ListSource');
  AddProperty(ARows, AObject, 'KeyField');
  AddProperty(ARows, AObject, 'ListField');
end;

procedure AddTextRows(var ARows: TArray<THoverFormRow>; AObject: TDfmObject);
var
  mName, mValue: string;
begin
  for mName in cTextProperties do
  begin
    if PropertyText(AObject, mName, mValue) then
    begin
      AddRow(ARows, mName, THoverFormValueKind.Text, TDataFieldNames.ShortSql(mValue,
        TLspHoverFormValues.cMaxTextLength));
    end;
  end;
end;

function ComponentRows(ARoot, AObject: TDfmObject; const ADeclaration: string): TArray<THoverFormRow>;
var
  mSql: string;
begin
  Result := nil;
  if EndsText('DataSource', AObject.TypeName) then
  begin
    AddProperty(Result, AObject, 'DataSet');
    Exit;
  end;
  mSql := ObjectSql(AObject);
  if IsDataSet(AObject, mSql) then
  begin
    AddDataSetRows(Result, ARoot, AObject, mSql, ADeclaration);
  end
  else if HasAnyProperty(AObject, cControlProperties) then
  begin
    AddControlRows(Result, ARoot, AObject);
  end
  else
  begin
    AddTextRows(Result, AObject);
  end;
end;

{ Namen in FieldByName und Verwandten }

/// <summary>Zeile ALine (0-basiert) von AText ohne Zeilenende; False, wenn es sie nicht gibt.</summary>
function LineAt(const AText: string; ALine: Integer; out ALineText: string): Boolean;
var
  mIndex, mStart, mLine: Integer;
begin
  ALineText := '';
  mLine := 0;
  mStart := 1;
  mIndex := 1;
  while (mLine < ALine) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #13 then
    begin
      if (mIndex < Length(AText)) and (AText[mIndex + 1] = #10) then
      begin
        Inc(mIndex);
      end;
      Inc(mLine);
      mStart := mIndex + 1;
    end
    else if AText[mIndex] = #10 then
    begin
      Inc(mLine);
      mStart := mIndex + 1;
    end;
    Inc(mIndex);
  end;
  Result := (ALine >= 0) and (mLine = ALine);
  if not Result then
  begin
    Exit;
  end;
  mIndex := mStart;
  while (mIndex <= Length(AText)) and not CharInSet(AText[mIndex], [#13, #10]) do
  begin
    Inc(mIndex);
  end;
  ALineText := Copy(AText, mStart, mIndex - mStart);
end;

/// <summary>Anweisung der Datenmenge für die Herkunft: aus dem Quelltext der Routine (ACode), sonst aus der
/// Formulardatei (AFormSql).</summary>
type
  THoverSql = record
    /// <summary>Text für die Spalten bzw. die Platzhalter und zur Anzeige.</summary>
    ColumnSql: string;
    ParamSql: string;
    DisplaySql: string;
    /// <summary>Aus dem Quelltext: Einträge der Params-Sammlung gelten nur für Platzhalter der Anweisung.</summary>
    FromCode: Boolean;
    class function Create(const ACode: TCodeSql; const AFormSql: string): THoverSql; static;
  end;

class function THoverSql.Create(const ACode: TCodeSql; const AFormSql: string): THoverSql;
begin
  Result.FromCode := ACode.Found;
  if ACode.Found then
  begin
    Result.ColumnSql := ACode.ColumnSql;
    Result.ParamSql := ACode.ParamSql;
    Result.DisplaySql := ACode.Text;
  end
  else
  begin
    Result.ColumnSql := AFormSql;
    Result.ParamSql := AFormSql;
    Result.DisplaySql := AFormSql;
  end;
end;

/// <summary>Kinder von ADataSet; leer ohne Datenmenge in der Formulardatei.</summary>
function ChildrenOf(ADataSet: TDfmObject): TArray<TDfmObject>;
var
  mChild: TDfmObject;
begin
  Result := nil;
  if ADataSet <> nil then
  begin
    for mChild in ADataSet.Children do
    begin
      Result := Result + [mChild];
    end;
  end;
end;

procedure DescribeField(ADataSet: TDfmObject; const ASql: THoverSql; const ACall: TDataNameCall;
  var AName: THoverDataName);
var
  mChild: TDfmObject;
  mFieldName, mColumn, mComponent: string;
  mStar: Boolean;
begin
  // Persistente Felder vor den Spalten der Anweisung, wie bei den Vorschlägen.
  for mChild in ChildrenOf(ADataSet) do
  begin
    if IsPersistentField(mChild, mFieldName) and SameText(mFieldName, ACall.Content) then
    begin
      mComponent := IfThen(mChild.Name <> '', mChild.Name, mFieldName);
      AName.Found := True;
      AName.Kind := cFieldKind;
      AName.Declaration := mComponent + ': ' + mChild.TypeName;
      AName.Documentation := cTexts[TFormValuesText.PersistentField].Fmt([mComponent, mChild.TypeName,
        ACall.DisplayName]);
      Exit;
    end;
  end;
  for mColumn in TDataFieldNames.SelectColumns(ASql.ColumnSql, mStar) do
  begin
    if SameText(mColumn, ACall.Content) then
    begin
      AName.Found := True;
      AName.Kind := cFieldKind;
      AName.Declaration := mColumn;
      AName.Documentation := cTexts[TFormValuesText.SqlColumn].Fmt([ACall.DisplayName]);
      AddSqlRow(AName.Form.Rows, ASql.DisplaySql);
      Exit;
    end;
  end;
end;

procedure DescribeParam(ADataSet: TDfmObject; const ASql: THoverSql; const ACall: TDataNameCall;
  var AName: THoverDataName);
var
  mChild: TDfmObject;
  mName, mItemName, mDataType, mPlaceholder, mEntry: string;
begin
  mPlaceholder := '';
  for mName in TSqlText.Params(ASql.ParamSql) do
  begin
    if SameText(mName, ACall.Content) then
    begin
      mPlaceholder := mName;
      Break;
    end;
  end;
  mEntry := '';
  mDataType := '';
  for mChild in ChildrenOf(ADataSet) do
  begin
    if IsParamItem(mChild, mItemName, mDataType) and SameText(mItemName, ACall.Content) then
    begin
      mEntry := mItemName;
      Break;
    end;
  end;
  if mEntry = '' then
  begin
    mDataType := '';
  end;
  // Anweisung aus dem Quelltext: Die Params-Sammlung entsteht zur Laufzeit neu, ihre Einträge gelten nur noch als
  // Typ der Platzhalter.
  if ASql.FromCode and (mPlaceholder = '') then
  begin
    mEntry := '';
  end;
  if mPlaceholder <> '' then
  begin
    AName.Found := True;
    AName.Declaration := ':' + mPlaceholder;
    if mDataType <> '' then
    begin
      AName.Documentation := cTexts[TFormValuesText.PlaceholderTyped].Fmt([mPlaceholder, ACall.DisplayName,
        mDataType]);
    end
    else
    begin
      AName.Documentation := cTexts[TFormValuesText.Placeholder].Fmt([mPlaceholder, ACall.DisplayName]);
    end;
    AddSqlRow(AName.Form.Rows, ASql.DisplaySql);
  end
  else if mEntry <> '' then
  begin
    AName.Found := True;
    AName.Declaration := mEntry;
    if mDataType <> '' then
    begin
      AName.Documentation := cTexts[TFormValuesText.ParamEntryTyped].Fmt([ACall.DisplayName, mDataType]);
    end
    else
    begin
      AName.Documentation := cTexts[TFormValuesText.ParamEntry].Fmt([ACall.DisplayName]);
    end;
  end;
end;

type
  /// <summary>SQL aus dem Quelltext der Routine an der Stelle des Hovers und die Unit, in der es steht.</summary>
  THoverCode = record
    Sql: TCodeSql;
    FileName: string;
  end;

/// <summary>Herkunft nur aus dem SQL im Quelltext (Datenmenge in keiner Formulardatei, etwa zur Laufzeit erzeugt).
/// </summary>
procedure DescribeFromCode(const ACall: TDataNameCall; const ACode: THoverCode; var AName: THoverDataName);
var
  mSql: THoverSql;
begin
  AName.Form.FormFile := ACode.FileName;
  AName.Form.Line := ACode.Sql.Line;
  AName.Form.FromCode := True;
  mSql := THoverSql.Create(ACode.Sql, '');
  if ACall.Kind = TDataNameKind.Param then
  begin
    DescribeParam(nil, mSql, ACall, AName);
  end
  else
  begin
    DescribeField(nil, mSql, ACall, AName);
  end;
end;

/// <summary>Sucht die Datenmenge von ACall in der Formulardatei AFormText; mit AOwnerIsRoot nur, wenn ihr
/// Wurzelobjekt ACall.Owner heißt. True, sobald die Datenmenge gefunden ist (auch bei unbekanntem Namen).
/// </summary>
function TryForm(const AFormFile, AFormText: string; const ACall: TDataNameCall; AOwnerIsRoot: Boolean;
  const ACode: THoverCode; var AName: THoverDataName): Boolean;
var
  mDocument: TDfmDocument;
  mDataSet: TDfmObject;
  mSql: THoverSql;
begin
  Result := False;
  if (AFormText = '') or (Length(AFormText) > TLspHoverFormValues.cMaxFormLength) then
  begin
    Exit;
  end;
  mDocument := TDfmParser.Parse(AFormText);
  try
    if (mDocument.Root = nil) or (AOwnerIsRoot and not SameText(mDocument.Root.Name, ACall.Owner)) then
    begin
      Exit;
    end;
    mDataSet := FindNamed(mDocument.Root, ACall.DataSet);
    Result := mDataSet <> nil;
    if not Result then
    begin
      Exit;
    end;
    AName.Form.FormFile := AFormFile;
    AName.Form.Line := mDataSet.Range.StartPos.Line;
    mSql := THoverSql.Create(ACode.Sql, ObjectSql(mDataSet));
    if ACall.Kind = TDataNameKind.Param then
    begin
      DescribeParam(mDataSet, mSql, ACall, AName);
    end
    else
    begin
      DescribeField(mDataSet, mSql, ACall, AName);
    end;
    // „Quelltext“ mit Unit und Zeile der Zuweisung nur, wenn die Zeile des Blocks (Spalte bzw. Platzhalter) aus dem
    // SQL im Quelltext stammt; ein persistentes Feld oder ein Eintrag der Params-Sammlung behält die Formulardatei.
    if mSql.FromCode and not AName.Form.IsEmpty then
    begin
      AName.Form.FormFile := ACode.FileName;
      AName.Form.Line := ACode.Sql.Line;
      AName.Form.FromCode := True;
    end;
  finally
    mDocument.Free;
  end;
end;

/// <summary>Formulardateien der Unit AUnitFile der Reihe nach (TFormFiles.FormFiles), bis eine die Datenmenge
/// enthält.</summary>
function TryUnit(const AUnitFile, AUnitText: string; const ACall: TDataNameCall; AOwnerIsRoot: Boolean;
  const ACode: THoverCode; const AReadText: TDocReadText; var AName: THoverDataName): Boolean;
var
  mFormFile, mFormText: string;
begin
  for mFormFile in TFormFiles.FormFiles(AUnitFile, AUnitText) do
  begin
    if AReadText(mFormFile, mFormText) and TryForm(mFormFile, mFormText, ACall, AOwnerIsRoot, ACode, AName) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

{ THoverFormBlock }

/// <summary>Überschrift für Formular bzw. Quelltext.</summary>
function HeadingText(AFromCode: Boolean; AForm, ACode: TFormValuesText): TFormValuesText;
begin
  Result := AForm;
  if AFromCode then
  begin
    Result := ACode;
  end;
end;

function THoverFormBlock.IsEmpty: Boolean;
begin
  Result := Length(Rows) = 0;
end;

function THoverFormBlock.ToMarkdown: string;
var
  mRow: THoverFormRow;
  mLine: string;
begin
  Result := '';
  if IsEmpty then
  begin
    Exit;
  end;
  Result := cTexts[HeadingText(FromCode, TFormValuesText.Heading, TFormValuesText.CodeHeading)].Fmt([
    ExtractFileName(FormFile), Line + 1, TDocumentUris.FromPath(FormFile), Line + 1]);
  for mRow in Rows do
  begin
    case mRow.Kind of
      THoverFormValueKind.Sql:
        begin
          Result := Result + #10 + '- ' + mRow.Name + ':' + #10 + '  ```sql';
          for mLine in mRow.Lines do
          begin
            Result := Result + #10 + '  ' + mLine;
          end;
          Result := Result + #10 + '  ```';
        end;
      THoverFormValueKind.Code:
        Result := Result + #10 + '- ' + mRow.Name + ': `' + mRow.Lines[0] + '`';
    else
      Result := Result + #10 + '- ' + mRow.Name + ': ' + mRow.Lines[0];
    end;
  end;
end;

function THoverFormBlock.ToPlainText: string;
var
  mRow: THoverFormRow;
  mIndex: Integer;
  mIndent: string;
begin
  Result := '';
  if IsEmpty then
  begin
    Exit;
  end;
  Result := cTexts[HeadingText(FromCode, TFormValuesText.PlainHeading, TFormValuesText.CodePlainHeading)].Fmt([
    ExtractFileName(FormFile), Line + 1]);
  for mRow in Rows do
  begin
    Result := Result + #10 + mRow.Name + ': ' + mRow.Lines[0];
    mIndent := StringOfChar(' ', Length(mRow.Name) + 2);
    for mIndex := 1 to High(mRow.Lines) do
    begin
      Result := Result + #10 + mIndent + mRow.Lines[mIndex];
    end;
  end;
end;

function RunJson(const AKind, AText: string): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('kind', AKind);
  if AText <> '' then
  begin
    Result.AddPair('text', AText);
  end;
end;

procedure THoverFormBlock.AddSections(ASections: TJSONArray);
var
  mRow: THoverFormRow;
  mSection: TJSONObject;
  mRuns: TJSONArray;
  mHeading: string;
  mIndex: Integer;
begin
  if IsEmpty then
  begin
    Exit;
  end;
  mHeading := cTexts[HeadingText(FromCode, TFormValuesText.SectionHeading, TFormValuesText.CodeSectionHeading)].Fmt(
    [ExtractFileName(FormFile)]);
  for mRow in Rows do
  begin
    mRuns := TJSONArray.Create;
    for mIndex := 0 to High(mRow.Lines) do
    begin
      if mIndex > 0 then
      begin
        mRuns.AddElement(RunJson('br', ''));
      end;
      if mRow.Kind = THoverFormValueKind.Text then
      begin
        mRuns.AddElement(RunJson('text', mRow.Lines[mIndex]));
      end
      else
      begin
        mRuns.AddElement(RunJson('code', mRow.Lines[mIndex]));
      end;
    end;
    mSection := TJSONObject.Create;
    mSection.AddPair('kind', cSectionKind);
    mSection.AddPair('heading', mHeading);
    mSection.AddPair('name', mRow.Name);
    mSection.AddPair('runs', mRuns);
    ASections.AddElement(mSection);
  end;
end;

{ TLspHoverFormValues }

class function TLspHoverFormValues.SqlLines(const ASql: string): TArray<string>;
var
  mLines: TArray<string>;
  mFlat: string;
  mIndex: Integer;
begin
  Result := nil;
  mFlat := TDataFieldNames.ShortSql(ASql, cMaxSqlLength);
  if mFlat = '' then
  begin
    Exit;
  end;
  mLines := TSqlText.Layout(mFlat, cSqlLineLength);
  for mIndex := 0 to High(mLines) do
  begin
    if mIndex = cMaxSqlLines then
    begin
      Result[High(Result)] := Result[High(Result)] + ' …';
      Break;
    end;
    Result := Result + [TDataFieldNames.ShortSql(mLines[mIndex], cMaxSqlLineLength)];
  end;
end;

class function TLspHoverFormValues.Component(const AFormText, AFormFile, AFormClass, AName,
  ADeclaration: string): THoverFormBlock;
var
  mDocument: TDfmDocument;
  mObject: TDfmObject;
begin
  Result := Default(THoverFormBlock);
  if (AFormText = '') or (Length(AFormText) > cMaxFormLength) then
  begin
    Exit;
  end;
  mDocument := TDfmParser.Parse(AFormText);
  try
    mObject := TFormInfo.FindComponent(mDocument, AFormClass, AName);
    if (mObject = nil) or (mObject = mDocument.Root) or (mObject.Kind = TDfmObjectKind.Item) then
    begin
      Exit;
    end;
    Result.Rows := ComponentRows(mDocument.Root, mObject, ADeclaration);
    Result.FormFile := AFormFile;
    Result.Line := mObject.Range.StartPos.Line;
  finally
    mDocument.Free;
  end;
end;

class function TLspHoverFormValues.DataNameAt(const AText, AFileName: string; const APosition: TTextPosition;
  const AIndex: ISymbolIndex; const AReadText: TDocReadText; out AName: THoverDataName): Boolean;
var
  mLine, mUnitText: string;
  mCall: TDataNameCall;
  mLocation: TSymbolLocation;
  mCode: THoverCode;
begin
  AName := Default(THoverDataName);
  // Nur Stellen, an denen die Datenmenge selbst genannt ist (FieldByName, FieldValues, Locate …); DataField,
  // FindComponent und andere Wege über die Formulardatei behalten den bisherigen Hover. In einer Liste mit ";"
  // gilt das Stück unter der Maus. FieldByName('…') ohne Datenmenge davor gilt im Rumpf von "with Q do" für Q.
  Result := LineAt(AText, APosition.Line, mLine) and
    (TDataFieldNames.WithCallAt(mLine, APosition.Character, AText, APosition.Line, mCall) or
    TDataFieldNames.CallAt(mLine, APosition.Character, mCall)) and (mCall.Kind <> TDataNameKind.Component) and
    (mCall.Via = TDataNameVia.DataSet);
  mCall.Content := mCall.Item;
  if not Result or (mCall.Content = '') then
  begin
    Exit;
  end;
  // SQL im Quelltext der Routine vor der Stelle geht dem SQL der Formulardatei vor (wie bei den Vorschlägen).
  mCode.Sql := TSqlInCode.Find(AText, APosition.Line, APosition.Character, mCall.DisplayName);
  mCode.FileName := AFileName;
  // Wie TDataFieldNames.Lookup: zuerst die eigene Formulardatei (mit Owner nur, wenn ihr Wurzelobjekt so heißt),
  // dann die Formulardatei der Unit, die die globale Variable Owner deklariert; ohne beides nur der Quelltext.
  if Assigned(AReadText) and TryUnit(AFileName, AText, mCall, mCall.Owner <> '', mCode, AReadText, AName) then
  begin
    Exit;
  end;
  if Assigned(AReadText) and (mCall.Owner <> '') and (AIndex <> nil) then
  begin
    for mLocation in AIndex.FindSymbols(mCall.Owner) do
    begin
      if (mLocation.Symbol.Kind = TIndexSymbolKind.Variable) and (mLocation.Symbol.Container = '') and
        not SameText(mLocation.FileName, AFileName) and AReadText(mLocation.FileName, mUnitText) and
        TryUnit(mLocation.FileName, mUnitText, mCall, False, mCode, AReadText, AName) then
      begin
        Exit;
      end;
    end;
  end;
  if mCode.Sql.Found then
  begin
    DescribeFromCode(mCall, mCode, AName);
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.Hover.FormValues', cTexts);

end.
