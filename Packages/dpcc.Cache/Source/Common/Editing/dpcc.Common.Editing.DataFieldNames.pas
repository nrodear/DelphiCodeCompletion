unit dpcc.Common.Editing.DataFieldNames;

// Feld- und Parameternamen in FieldByName('…'), FindField('…') und
// ParamByName('…') (#461): den Aufruf am Cursor in einer Zeile erkennen, die
// Namen der Datenmenge aus der Formulardatei sammeln und die SELECT-Liste einer
// Anweisung in Spaltennamen zerlegen.
//
// Quellen in dieser Reihenfolge: persistente Felder (Kindobjekte mit
// FieldName), Spalten der SQL-Anweisung aus SQL.Strings bzw. CommandText
// (Aliasnamen gelten, bei * keine Spalten, solange es keinen Schema-Cache gibt,
// #462); für ParamByName die :Platzhalter der Anweisung und die Einträge der
// Params-, Parameters- bzw. ParamData-Sammlung. SQL im Quelltext der Routine
// vor der Schreibmarke (TSqlInCode) geht dem SQL der Formulardatei vor und ist
// für zur Laufzeit erzeugte Datenmengen die einzige Quelle; ohne beides gibt es
// keine Namen, keinen geratenen Vorschlag.
//
// Datenmengen anderer Datenmodule ("DM.qryOrders"): Die globale Variable DM
// wird im Index gesucht; die Formulardatei ihrer Unit liefert die Namen. In der
// eigenen Unit gilt "frmOrders.qryOrders", wenn frmOrders das Wurzelobjekt der
// eigenen Formulardatei ist.
//
// Weitere Stellen (FieldValues, DS['…'], Locate, Lookup, DataField und andere
// Eigenschaften, FindComponent, FindChildControl, eigene Hilfsroutinen aus
// completion.fieldNameRoutines) erkennt CallAt über
// dpcc.Common.Editing.DataNameSites; dort steht auch der Weg über die
// Eigenschaften der Formulardatei zur Datenmenge.
// "with Q do": FieldByName('…') ohne Datenmenge davor gilt für das einzige Ziel des innersten with
// (WithCallAt, WithMemberCallAt über TSqlInCode.WithTarget); sonst keine Namen.
// Feldart (TDataFieldKind): Klasse des persistenten Feldes bzw. DataType des
// Parameters; Spalten der Anweisung und Platzhalter bleiben ohne. Hinter
// FieldByName('Preis'). (MemberCallAt) wählt die Liste danach die passende
// As…-Eigenschaft vor (dpcc.Common.Lsp.Completion.FieldAccessors).
// Schema aus Dateien (completion.schemaFiles): Enthält die SELECT-Liste einen Stern, liefert
// dpcc.Common.Editing.SqlSchema seine Spalten samt Tabelle und Typ (TDataName.Table, SqlType), sobald das Schema
// geladen ist; die übrigen Einträge der Liste bleiben, wie sie sind.

interface

uses
  System.SysUtils,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Common.Editing.SqlSchema;

type
  {$SCOPEDENUMS ON}
  /// <summary>Feld-, Parameter- bzw. Komponentenname (FindComponent, FindChildControl).</summary>
  TDataNameKind = (Field, Param, Component);
  /// <summary>Woher die Datenmenge kommt: DataSet ist die Datenmenge selbst; sonst über Eigenschaften der
  /// Formulardatei: X.DataSource → DataSet (DataField), X.ListSource → DataSet (KeyField, ListField),
  /// X.MasterSource → DataSet (MasterFields), X.LookupDataSet (LookupKeyFields, LookupResultField), die Datenmenge, zu
  /// der das Feld X gehört (KeyFields); bei Komponenten alle des Formulars (Components) bzw. die direkten
  /// Steuerelemente von X (Children).</summary>
  TDataNameVia = (DataSet, DataSource, ListSource, MasterSource, LookupDataSet, FieldOwner, Components, Children);
  {$SCOPEDENUMS OFF}

  /// <summary>Aufruf wie qryOrders.FieldByName('cu|') mit dem Cursor im String-Literal.</summary>
  TDataNameCall = record
    /// <summary>Name der Datenmenge ohne "Self." und ohne ".Params", ".Parameters", ".ParamData", ".Fields".</summary>
    DataSet: string;
    /// <summary>Datenmodul bzw. Formular vor der Datenmenge ("DM" bei DM.qryOrders); '' ohne.</summary>
    Owner: string;
    Kind: TDataNameKind;
    /// <summary>FieldByName, FindField oder ParamByName wie im Quelltext.</summary>
    Method: string;
    /// <summary>Spalte hinter dem öffnenden Anführungszeichen (0-basiert).</summary>
    ContentStart: Integer;
    /// <summary>Ende des Inhalts (exklusiv): vor dem schließenden Anführungszeichen, ohne eines das
    /// Zeilenende.</summary>
    ContentEnd: Integer;
    /// <summary>Inhalt des Literals, '' als ' gelesen.</summary>
    Content: string;
    /// <summary>Weg zur Datenmenge (DataSet: DataSet ist die Datenmenge). Bei Via &lt;&gt; DataSet ist DataSet das
    /// Objekt X, an dem der Weg beginnt (Steuerelement, Feld, Detail-Datenmenge), bei Komponenten das Objekt, dessen
    /// Steuerelemente gelten ('' = das Formular).</summary>
    Via: TDataNameVia;
    /// <summary>Der Inhalt ist eine Liste mit ";" (Locate, Lookup, IndexFieldNames, MasterFields, KeyFields,
    /// LookupKeyFields, ListField).</summary>
    List: Boolean;
    /// <summary>Stück am Cursor, das ein Eintrag ersetzt (Spalten wie ContentStart/ContentEnd); ohne Liste der ganze
    /// Inhalt, in einer Liste das Stück zwischen den ";" ohne Leerraum am Rand.</summary>
    ItemStart: Integer;
    ItemEnd: Integer;
    /// <summary>Text des Stücks am Cursor.</summary>
    Item: string;
    /// <summary>In der Liste schon genannte Namen (ohne das Stück am Cursor, ohne Zusatz wie ":D"); werden nicht
    /// noch einmal angeboten.</summary>
    Taken: TArray<string>;
    /// <summary>"DM.qryOrders" bzw. "qryOrders" für Anzeige und Hinweis.</summary>
    function DisplayName: string;
  end;

  TDataTextReader = reference to function(const AFileName: string; out AText: string): Boolean;

  /// <summary>Feldart eines Feld- oder Parameternamens, unabhängig von der Quelle: persistentes Feld der
  /// Formulardatei (Klasse "TCurrencyField"), Params-Sammlung (DataType "ftCurrency"), später auch Spaltentypen aus
  /// Schema-Dateien. Hinter FieldByName('Preis'). wählt dpcc danach die passende As…-Eigenschaft vor.</summary>
  TDataFieldKind = record
    /// <summary>Name des TFieldType ("ftCurrency"); '' unbekannt.</summary>
    FieldType: string;
    /// <summary>Herkunft für den Hinweis in der Liste: Klasse des Feldes ("TCurrencyField"), DataType des Parameters
    /// ("ftCurrency") oder der Spaltentyp einer anderen Quelle; '' unbekannt.</summary>
    Origin: string;
    /// <summary>Feldart mit TFieldType AFieldType ("ftInteger", ohne Groß-/Kleinschreibung) und Herkunft AOrigin;
    /// unbekannt, wenn dpcc AFieldType nicht kennt. Für weitere Quellen (Schema-Dateien).</summary>
    class function Create(const AFieldType, AOrigin: string): TDataFieldKind; static;
    /// <summary>Feldart zur Klasse eines persistenten Feldes ("TCurrencyField"); unbekannt bei anderen Klassen.
    /// </summary>
    class function FromFieldClass(const AClassName: string): TDataFieldKind; static;
    /// <summary>Feldart zum DataType eines Parameters ("ftCurrency"); unbekannt bei ftUnknown und anderen.</summary>
    class function FromParamType(const ADataType: string): TDataFieldKind; static;
    function Known: Boolean;
    /// <summary>Passende As…-Eigenschaften, die beste zuerst, danach Ersatz, falls es die erste an der Stelle nicht
    /// gibt (AsSingle, dann AsFloat). Felder (TField) und Parameter (TParam) unterscheiden sich: ftBCD ist bei
    /// TBCDField AsCurrency, bei TParam AsBCD. Leer bei unbekannter Feldart.</summary>
    function Accessors(AKind: TDataNameKind): TArray<string>;
  end;

  TDataName = record
    /// <summary>Schreibweise wie in der Quelle.</summary>
    Name: string;
    /// <summary>Feld- oder Parametertyp ("Integer", "String"); '' wenn unbekannt.</summary>
    TypeName: string;
    /// <summary>Feldart (persistentes Feld, DataType eines Parameters); unbekannt bei Spalten der SQL-Anweisung und
    /// Platzhaltern.</summary>
    FieldKind: TDataFieldKind;
    /// <summary>Tabelle aus completion.schemaFiles bei Spalten aus einem Stern ("select *"); '' sonst.</summary>
    Table: string;
    /// <summary>Typ der Spalte wie im Schema ("VARCHAR(40)"); '' ohne Schema.</summary>
    SqlType: string;
  end;

  /// <summary>Unit, in der der Aufruf steht, mit Index und Lesefunktion für die Suche nach Formulardateien.</summary>
  TDataLookupSource = record
    /// <summary>Text der Unit.</summary>
    Text: string;
    FileName: string;
    /// <summary>nil ohne Index.</summary>
    Index: ISymbolIndex;
    ReadText: TDataTextReader;
    /// <summary>Schreibmarke (0-basiert) für SQL im Quelltext der Routine; -1 ohne (nur die Formulardatei).</summary>
    Line: Integer;
    Character: Integer;
    /// <summary>Schema für Sterne in der SELECT-Liste (completion.schemaFiles); nil: bei * keine Spalten.</summary>
    SchemaFor: TSqlSchemaFunc;
    class function Create(const AText, AFileName: string; const AIndex: ISymbolIndex;
      const AReadText: TDataTextReader): TDataLookupSource; static;
    /// <summary>Kopie mit der Schreibmarke ALine, ACharacter.</summary>
    function WithCursor(ALine, ACharacter: Integer): TDataLookupSource;
  end;

  TDataFieldNames = class
  public const
    /// <summary>Regex für das, was unmittelbar vor FieldByName und Co. ohne Datenmenge (im Rumpf von "with Q do")
    /// steht: Zeilenanfang oder ein Zeichen, das weder Wortzeichen noch Punkt ist; Leerraum nur, wenn davor kein
    /// Punkt steht ("Q2. FieldByName(" gehört zu Q2, wie bei CallAt).</summary>
    cBareCallStart = '(?:^|[^\w.\s]|(?:^|[^.\s])\s+)';
  public
    /// <summary>Steht der Cursor (ACharacter Zeichen vor ihm, 0-basiert) im ersten Argument von FieldByName,
    /// FindField, ParamByName oder FindParam an einer Datenmenge? "DM.qryOrders" setzt Owner; längere Ketten und ein
    /// fehlender Name vor dem Punkt liefern False.</summary>
    class function CallAt(const ALine: string; ACharacter: Integer; out ACall: TDataNameCall): Boolean; overload;
      static;
    /// <summary>Wie oben, dazu FindParam und die weiteren Stellen aus dpcc.Common.Editing.DataNameSites, auch die
    /// eigenen Hilfsroutinen ARoutines (completion.fieldNameRoutines). Setzt ItemStart, ItemEnd, Item und Taken.
    /// </summary>
    class function CallAt(const ALine: string; ACharacter: Integer; const ARoutines: TArray<TFieldNameRoutine>;
      out ACall: TDataNameCall): Boolean; overload; static;
    /// <summary>Spaltennamen der ersten SELECT-Liste in ASql: Aliasname, sonst der letzte Teil von
    /// "T.Spalte"; Ausdrücke ohne Alias entfallen. AStar: Die Liste enthält * oder T.*.</summary>
    class function SelectColumns(const ASql: string; out AStar: Boolean): TArray<string>; static;
    /// <summary>Namen für ADataSet aus der Formulardatei, ohne Doppelte. ASql ist die SQL-Anweisung der
    /// Datenmenge ('' ohne). AFound: Die Datenmenge steht in der Formulardatei.</summary>
    class function FromForm(const AFormText, ADataSet: string; AKind: TDataNameKind; out ASql: string;
      out AFound: Boolean): TArray<TDataName>; overload; static;
    /// <summary>Wie oben; ASchemaFor liefert bei * in der SELECT-Liste das Schema (completion.schemaFiles), dessen
    /// Spalten an der Stelle des Sterns stehen. nil bzw. ein nil-Schema: bei * keine Spalten.</summary>
    class function FromForm(const AFormText, ADataSet: string; AKind: TDataNameKind; const ASchemaFor: TSqlSchemaFunc;
      out ASql: string; out AFound: Boolean): TArray<TDataName>; overload; static;
    /// <summary>ASql in einer Zeile mit einfachen Leerzeichen, nach AMaxLength Zeichen mit "…" gekürzt.</summary>
    class function ShortSql(const ASql: string; AMaxLength: Integer): string; overload; static;
    /// <summary>Wie oben mit AMaxLength = 60.</summary>
    class function ShortSql(const ASql: string): string; overload; static;
    /// <summary>Steht AName (ohne Groß-/Kleinschreibung) in ANames?</summary>
    class function Contains(const ANames: TArray<TDataName>; const AName: string): Boolean; static;
    /// <summary>Namen für ACall in der Unit ASource: ohne Owner aus der eigenen Formulardatei; mit Owner aus
    /// der eigenen, wenn ihr Wurzelobjekt so heißt, sonst aus der Formulardatei der Unit, die die globale
    /// Variable Owner deklariert (über den Index der Quelle). Mit Schreibmarke gilt SQL aus dem Quelltext der
    /// Routine statt SQL.Strings bzw. CommandText, auch ohne Formulardatei (AFound, ASql dann von dort).</summary>
    class function Lookup(const ASource: TDataLookupSource; const ACall: TDataNameCall; out ASql: string;
      out AFound: Boolean): TArray<TDataName>; static;
    /// <summary>Steht der Cursor (ACharacter Zeichen vor ihm, 0-basiert) hinter dem Ergebnis eines solchen Aufrufs,
    /// "qryOrders.FieldByName('Preis').", auch mit getipptem Anfang ("….AsC")? ACall wie bei CallAt, Content ist
    /// der Name im Literal; ContentStart und ContentEnd bezeichnen das Literal. Nur ein einzelnes String-Literal
    /// gilt: Variable, Konstante oder zusammengesetzter Ausdruck liefern False, ebenso ein Kommentar.</summary>
    class function MemberCallAt(const ALine: string; ACharacter: Integer; out ACall: TDataNameCall): Boolean;
      static;
    /// <summary>Feldart zum Namen AName (ohne Groß-/Kleinschreibung) in ANames, gleich aus welcher Quelle; False,
    /// wenn der Name fehlt oder seine Feldart unbekannt ist.</summary>
    class function FieldKindOf(const ANames: TArray<TDataName>; const AName: string;
      out AKind: TDataFieldKind): Boolean; static;
    /// <summary>Aufruf ohne Datenmenge davor im Rumpf von "with Q do": FieldByName('…'), FindField, ParamByName
    /// oder FindParam, auch hinter Fields., Params., Parameters. bzw. ParamData. (ALine und ACharacter wie bei
    /// CallAt). Die Datenmenge ist das einzige Ziel des innersten with um den Aufruf (TSqlInCode.WithTarget) im
    /// Text AText, in dem ALine die Zeile ALineIndex ist (bis zum Aufruf gleich). Mehrere Ziele, ein Ziel, das kein
    /// Name ist, eine Kette mit mehr als zwei Teilen oder kein with: False; ebenso, wenn vor dem Aufruf über
    /// Leerraum, Zeilenwechsel und Kommentare hinweg ein Punkt steht (Kette, auch über Zeilen: "qryB. // Feld" und
    /// darunter "FieldByName('").</summary>
    class function WithCallAt(const ALine: string; ACharacter: Integer; const AText: string; ALineIndex: Integer;
      out ACall: TDataNameCall): Boolean; static;
    /// <summary>Wie MemberCallAt für "FieldByName('Preis')." ohne Datenmenge davor im Rumpf von "with Q do"; die
    /// Datenmenge wie bei WithCallAt.</summary>
    class function WithMemberCallAt(const ALine: string; ACharacter: Integer; const AText: string;
      ALineIndex: Integer; out ACall: TDataNameCall): Boolean; static;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.RegularExpressions,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Common.Editing.SqlText,
  dpcc.Common.Editing.DataNameSites,
  dpcc.Common.Editing.SqlInCode,
  dpcc.Common.Dfm.Contract,
  dpcc.Common.Dfm.Parser,
  dpcc.Common.Dfm.FormFiles;

function TDataNameCall.DisplayName: string;
begin
  Result := DataSet;
  if Owner <> '' then
  begin
    Result := Owner + '.' + DataSet;
  end;
end;

type
  /// <summary>Feldart: TFieldType, Klasse des Feldes in Data.DB ('' ohne eigene Klasse) und die As…-Eigenschaften
  /// für TField bzw. TParam, durch Kommas getrennt, die beste zuerst.</summary>
  TFieldKindRow = record
    FieldType: string;
    FieldClass: string;
    FieldAccessors: string;
    ParamAccessors: string;
  end;

const
  /// <summary>Feldarten aus Data.DB. Ohne As…-Eigenschaft und daher nicht aufgeführt: TADTField, TArrayField,
  /// TDataSetField, TReferenceField, TInterfaceField, TIDispatchField, TAggregateField.</summary>
  cFieldKindRows: array[0..36] of TFieldKindRow = (
    (FieldType: 'ftString'; FieldClass: 'TStringField'; FieldAccessors: 'AsString'; ParamAccessors: 'AsString'),
    (FieldType: 'ftFixedChar'; FieldClass: ''; FieldAccessors: 'AsString'; ParamAccessors: 'AsString'),
    (FieldType: 'ftWideString'; FieldClass: 'TWideStringField'; FieldAccessors: 'AsString';
      ParamAccessors: 'AsWideString,AsString'),
    (FieldType: 'ftFixedWideChar'; FieldClass: ''; FieldAccessors: 'AsString';
      ParamAccessors: 'AsWideString,AsString'),
    (FieldType: 'ftMemo'; FieldClass: 'TMemoField'; FieldAccessors: 'AsString'; ParamAccessors: 'AsMemo,AsString'),
    (FieldType: 'ftWideMemo'; FieldClass: 'TWideMemoField'; FieldAccessors: 'AsString';
      ParamAccessors: 'AsWideMemo,AsMemo,AsString'),
    (FieldType: 'ftFmtMemo'; FieldClass: ''; FieldAccessors: 'AsString'; ParamAccessors: 'AsMemo,AsString'),
    (FieldType: 'ftOraClob'; FieldClass: ''; FieldAccessors: 'AsString'; ParamAccessors: 'AsMemo,AsString'),
    (FieldType: 'ftInteger'; FieldClass: 'TIntegerField'; FieldAccessors: 'AsInteger'; ParamAccessors: 'AsInteger'),
    (FieldType: 'ftSmallint'; FieldClass: 'TSmallintField'; FieldAccessors: 'AsInteger';
      ParamAccessors: 'AsSmallInt,AsInteger'),
    (FieldType: 'ftWord'; FieldClass: 'TWordField'; FieldAccessors: 'AsInteger'; ParamAccessors: 'AsWord,AsInteger'),
    (FieldType: 'ftShortint'; FieldClass: 'TShortintField'; FieldAccessors: 'AsInteger';
      ParamAccessors: 'AsShortInt,AsInteger'),
    (FieldType: 'ftByte'; FieldClass: 'TByteField'; FieldAccessors: 'AsInteger'; ParamAccessors: 'AsByte,AsInteger'),
    (FieldType: 'ftAutoInc'; FieldClass: 'TAutoIncField'; FieldAccessors: 'AsInteger'; ParamAccessors: 'AsInteger'),
    (FieldType: 'ftLargeint'; FieldClass: 'TLargeintField'; FieldAccessors: 'AsLargeInt';
      ParamAccessors: 'AsLargeInt'),
    (FieldType: 'ftLongWord'; FieldClass: 'TLongWordField'; FieldAccessors: 'AsLongWord';
      ParamAccessors: 'AsLongWord'),
    (FieldType: 'ftFloat'; FieldClass: 'TFloatField'; FieldAccessors: 'AsFloat'; ParamAccessors: 'AsFloat'),
    (FieldType: 'ftSingle'; FieldClass: 'TSingleField'; FieldAccessors: 'AsSingle,AsFloat';
      ParamAccessors: 'AsSingle,AsFloat'),
    (FieldType: 'ftExtended'; FieldClass: 'TExtendedField'; FieldAccessors: 'AsExtended,AsFloat';
      ParamAccessors: 'AsExtended,AsFloat'),
    (FieldType: 'ftCurrency'; FieldClass: 'TCurrencyField'; FieldAccessors: 'AsCurrency';
      ParamAccessors: 'AsCurrency'),
    (FieldType: 'ftBCD'; FieldClass: 'TBCDField'; FieldAccessors: 'AsCurrency'; ParamAccessors: 'AsBCD,AsCurrency'),
    (FieldType: 'ftFMTBcd'; FieldClass: 'TFMTBCDField'; FieldAccessors: 'AsBCD'; ParamAccessors: 'AsFMTBCD,AsBCD'),
    (FieldType: 'ftDate'; FieldClass: 'TDateField'; FieldAccessors: 'AsDateTime';
      ParamAccessors: 'AsDate,AsDateTime'),
    (FieldType: 'ftTime'; FieldClass: 'TTimeField'; FieldAccessors: 'AsDateTime';
      ParamAccessors: 'AsTime,AsDateTime'),
    (FieldType: 'ftDateTime'; FieldClass: 'TDateTimeField'; FieldAccessors: 'AsDateTime';
      ParamAccessors: 'AsDateTime'),
    (FieldType: 'ftTimeStamp'; FieldClass: 'TSQLTimeStampField'; FieldAccessors: 'AsSQLTimeStamp,AsDateTime';
      ParamAccessors: 'AsSQLTimeStamp,AsDateTime'),
    (FieldType: 'ftTimeStampOffset'; FieldClass: 'TSQLTimeStampOffsetField';
      FieldAccessors: 'AsSQLTimeStampOffset,AsSQLTimeStamp'; ParamAccessors: 'AsSQLTimeStampOffset,AsSQLTimeStamp'),
    (FieldType: 'ftBoolean'; FieldClass: 'TBooleanField'; FieldAccessors: 'AsBoolean'; ParamAccessors: 'AsBoolean'),
    (FieldType: 'ftBlob'; FieldClass: 'TBlobField'; FieldAccessors: 'AsBytes'; ParamAccessors: 'AsBlob,AsBytes'),
    (FieldType: 'ftGraphic'; FieldClass: 'TGraphicField'; FieldAccessors: 'AsBytes';
      ParamAccessors: 'AsBlob,AsBytes'),
    (FieldType: 'ftTypedBinary'; FieldClass: ''; FieldAccessors: 'AsBytes'; ParamAccessors: 'AsBlob,AsBytes'),
    (FieldType: 'ftOraBlob'; FieldClass: ''; FieldAccessors: 'AsBytes'; ParamAccessors: 'AsBlob,AsBytes'),
    (FieldType: 'ftBytes'; FieldClass: 'TBytesField'; FieldAccessors: 'AsBytes'; ParamAccessors: 'AsBytes'),
    (FieldType: 'ftVarBytes'; FieldClass: 'TVarBytesField'; FieldAccessors: 'AsBytes'; ParamAccessors: 'AsBytes'),
    (FieldType: 'ftGuid'; FieldClass: 'TGuidField'; FieldAccessors: 'AsGuid,AsString';
      ParamAccessors: 'AsGuid,AsString'),
    (FieldType: 'ftVariant'; FieldClass: 'TVariantField'; FieldAccessors: 'AsVariant'; ParamAccessors: 'AsVariant'),
    // FireDAC: eigene Klasse für ftAutoInc.
    (FieldType: 'ftAutoInc'; FieldClass: 'TFDAutoIncField'; FieldAccessors: 'AsInteger'; ParamAccessors: 'AsInteger')
  );

/// <summary>Zeile zum TFieldType AFieldType (ohne Groß-/Kleinschreibung); -1 ohne.</summary>
function FieldKindRowOf(const AFieldType: string): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  if AFieldType = '' then
  begin
    Exit;
  end;
  for mIndex := Low(cFieldKindRows) to High(cFieldKindRows) do
  begin
    if SameText(cFieldKindRows[mIndex].FieldType, AFieldType) then
    begin
      Exit(mIndex);
    end;
  end;
end;

{ TDataFieldKind }

class function TDataFieldKind.Create(const AFieldType, AOrigin: string): TDataFieldKind;
var
  mRow: Integer;
begin
  Result := Default(TDataFieldKind);
  mRow := FieldKindRowOf(AFieldType);
  if mRow >= 0 then
  begin
    Result.FieldType := cFieldKindRows[mRow].FieldType;
    Result.Origin := AOrigin;
  end;
end;

class function TDataFieldKind.FromFieldClass(const AClassName: string): TDataFieldKind;
var
  mRow: TFieldKindRow;
begin
  Result := Default(TDataFieldKind);
  for mRow in cFieldKindRows do
  begin
    if (mRow.FieldClass <> '') and SameText(mRow.FieldClass, AClassName) then
    begin
      Result.FieldType := mRow.FieldType;
      Result.Origin := AClassName;
      Exit;
    end;
  end;
end;

class function TDataFieldKind.FromParamType(const ADataType: string): TDataFieldKind;
begin
  Result := Create(ADataType, ADataType);
end;

function TDataFieldKind.Known: Boolean;
begin
  Result := FieldType <> '';
end;

function TDataFieldKind.Accessors(AKind: TDataNameKind): TArray<string>;
var
  mRow: Integer;
begin
  Result := nil;
  mRow := FieldKindRowOf(FieldType);
  if mRow < 0 then
  begin
    Exit;
  end;
  if AKind = TDataNameKind.Param then
  begin
    Result := cFieldKindRows[mRow].ParamAccessors.Split([',']);
  end
  else
  begin
    Result := cFieldKindRows[mRow].FieldAccessors.Split([',']);
  end;
end;

type
  {$SCOPEDENUMS ON}
  TSqlTokenKind = (Word, Quoted, Text, Number, Symbol);
  {$SCOPEDENUMS OFF}

  TSqlToken = record
    Kind: TSqlTokenKind;
    Text: string;
    function IsWord(const AText: string): Boolean;
    function IsSymbol(const AText: string): Boolean;
  end;

  TSqlTokens = TArray<TSqlToken>;

  TCharTest = function(AC: Char): Boolean;

const
  cSuffixes: array[0..3] of string = ('.Params', '.Parameters', '.ParamData', '.Fields');

function TSqlToken.IsWord(const AText: string): Boolean;
begin
  Result := (Kind = TSqlTokenKind.Word) and SameText(Text, AText);
end;

function TSqlToken.IsSymbol(const AText: string): Boolean;
begin
  Result := (Kind = TSqlTokenKind.Symbol) and (Text = AText);
end;

function IsWordStart(AC: Char): Boolean;
begin
  Result := CharInSet(AC, ['A'..'Z', 'a'..'z', '_', '@', '#']) or (Ord(AC) > 127);
end;

function IsWordChar(AC: Char): Boolean;
begin
  Result := IsWordStart(AC) or CharInSet(AC, ['0'..'9', '$']);
end;

function IsNumberChar(AC: Char): Boolean;
begin
  Result := CharInSet(AC, ['0'..'9', '.']);
end;

function MakeToken(AKind: TSqlTokenKind; const AText: string): TSqlToken;
begin
  Result.Kind := AKind;
  Result.Text := AText;
end;

/// <summary>Stehen an AIndex die Zeichen AFirst und ASecond?</summary>
function HasPair(const AText: string; AIndex: Integer; AFirst, ASecond: Char): Boolean;
begin
  Result := (AText[AIndex] = AFirst) and (AIndex < Length(AText)) and (AText[AIndex + 1] = ASecond);
end;

/// <summary>Steht an AIndex ein verdoppeltes Anführungszeichen ('')?</summary>
function IsDoubledQuote(const AText: string; AIndex: Integer): Boolean;
begin
  Result := HasPair(AText, AIndex, '''', '''');
end;

/// <summary>Position des schließenden Anführungszeichens zum öffnenden an AStart; '' gilt als Zeichen.
/// Length(AText) + 1, wenn das Literal nicht geschlossen wird.</summary>
function QuoteEnd(const AText: string; AStart: Integer): Integer;
begin
  Result := AStart + 1;
  while (Result <= Length(AText)) and ((AText[Result] <> '''') or IsDoubledQuote(AText, Result)) do
  begin
    if AText[Result] = '''' then
    begin
      Inc(Result, 2);
    end
    else
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Position hinter AClose ab AFrom; 0, wenn AClose nicht folgt.</summary>
function ClosedAfter(const AText, AClose: string; AFrom: Integer): Integer;
begin
  Result := PosEx(AClose, AText, AFrom);
  if Result > 0 then
  begin
    Inc(Result, Length(AClose));
  end;
end;

/// <summary>Erste Position ab AIndex, an der ATest nicht mehr gilt.</summary>
function SpanEnd(const AText: string; AIndex: Integer; ATest: TCharTest): Integer;
begin
  Result := AIndex;
  while (Result <= Length(AText)) and ATest(AText[Result]) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Zeilenende ab AIndex (Position von #10 bzw. #13 oder Length + 1).</summary>
function LineEnd(const AText: string; AIndex: Integer): Integer;
begin
  Result := AIndex;
  while (Result <= Length(AText)) and not CharInSet(AText[Result], [#10, #13]) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Überspringt Leerraum oder einen SQL-Kommentar an AIndex; False, wenn dort keiner beginnt.</summary>
function SkipIgnored(const ASql: string; var AIndex: Integer): Boolean;
begin
  Result := True;
  if ASql[AIndex] <= ' ' then
  begin
    Inc(AIndex);
  end
  else if HasPair(ASql, AIndex, '-', '-') then
  begin
    AIndex := LineEnd(ASql, AIndex);
  end
  else if HasPair(ASql, AIndex, '/', '*') then
  begin
    AIndex := ClosedAfter(ASql, '*/', AIndex + 2);
    if AIndex = 0 then
    begin
      AIndex := Length(ASql) + 1;
    end;
  end
  else
  begin
    Result := False;
  end;
end;

/// <summary>Position des schließenden Zeichens eines Bezeichners in "…", […] oder `…` ab AStart.</summary>
function QuotedNameEnd(const ASql: string; AStart: Integer): Integer;
var
  mClose: Char;
begin
  mClose := ASql[AStart];
  if mClose = '[' then
  begin
    mClose := ']';
  end;
  Result := AStart + 1;
  while (Result <= Length(ASql)) and (ASql[Result] <> mClose) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Liest das Token an AIndex; AIndex steht danach hinter ihm.</summary>
function ReadToken(const ASql: string; var AIndex: Integer): TSqlToken;
var
  mStart: Integer;
begin
  mStart := AIndex;
  if ASql[mStart] = '''' then
  begin
    AIndex := QuoteEnd(ASql, mStart) + 1;
    Result := MakeToken(TSqlTokenKind.Text, Copy(ASql, mStart, AIndex - mStart));
  end
  else if CharInSet(ASql[mStart], ['"', '[', '`']) then
  begin
    AIndex := QuotedNameEnd(ASql, mStart) + 1;
    Result := MakeToken(TSqlTokenKind.Quoted, Copy(ASql, mStart + 1, AIndex - mStart - 2));
  end
  else if IsWordStart(ASql[mStart]) then
  begin
    AIndex := SpanEnd(ASql, mStart, IsWordChar);
    Result := MakeToken(TSqlTokenKind.Word, Copy(ASql, mStart, AIndex - mStart));
  end
  else if CharInSet(ASql[mStart], ['0'..'9']) then
  begin
    AIndex := SpanEnd(ASql, mStart, IsNumberChar);
    Result := MakeToken(TSqlTokenKind.Number, Copy(ASql, mStart, AIndex - mStart));
  end
  else
  begin
    Inc(AIndex);
    Result := MakeToken(TSqlTokenKind.Symbol, ASql[mStart]);
  end;
end;

/// <summary>Zerlegt SQL in Wörter, Bezeichner in "…", […] oder `…`, Strings, Zahlen und Zeichen;
/// Kommentare entfallen.</summary>
function Tokenize(const ASql: string): TSqlTokens;
var
  mIndex: Integer;
begin
  Result := nil;
  mIndex := 1;
  while mIndex <= Length(ASql) do
  begin
    if not SkipIgnored(ASql, mIndex) then
    begin
      Result := Result + [ReadToken(ASql, mIndex)];
    end;
  end;
end;

function IsName(const AToken: TSqlToken): Boolean;
begin
  Result := AToken.Kind in [TSqlTokenKind.Word, TSqlTokenKind.Quoted];
end;

/// <summary>Wörter, die am Ende eines Ausdrucks stehen können, aber kein Aliasname sind.</summary>
function IsKeyword(const AToken: TSqlToken): Boolean;
begin
  Result := (AToken.Kind = TSqlTokenKind.Word) and (IndexText(AToken.Text,
    ['end', 'null', 'true', 'false', 'and', 'or', 'not', 'as', 'is', 'distinct']) >= 0);
end;

/// <summary>"Spalte" oder "T.Spalte": Namen abwechselnd mit Punkten.</summary>
function IsNameChain(const ATokens: TSqlTokens): Boolean;
var
  mIndex: Integer;
begin
  Result := Odd(Length(ATokens));
  for mIndex := 0 to High(ATokens) do
  begin
    if Odd(mIndex) then
    begin
      Result := Result and ATokens[mIndex].IsSymbol('.');
    end
    else
    begin
      Result := Result and IsName(ATokens[mIndex]);
    end;
  end;
end;

/// <summary>Ist das letzte Token ein Aliasname: hinter AS oder direkt hinter einem Namen, String, einer Zahl
/// oder ")"?</summary>
function EndsWithAlias(const ATokens: TSqlTokens): Boolean;
var
  mBefore: TSqlToken;
begin
  Result := Length(ATokens) >= 2;
  if Result then
  begin
    mBefore := ATokens[High(ATokens) - 1];
    Result := mBefore.IsWord('as') or (not IsKeyword(mBefore) and ((mBefore.Kind <> TSqlTokenKind.Symbol) or
      mBefore.IsSymbol(')')));
  end;
end;

/// <summary>Spaltenname eines Eintrags der SELECT-Liste; '' bei Ausdrücken ohne Alias.</summary>
function ColumnName(const ATokens: TSqlTokens; out AStar: Boolean): string;
var
  mLast: TSqlToken;
begin
  Result := '';
  AStar := False;
  if Length(ATokens) = 0 then
  begin
    Exit;
  end;
  mLast := ATokens[High(ATokens)];
  if mLast.IsSymbol('*') then
  begin
    AStar := (Length(ATokens) = 1) or ATokens[High(ATokens) - 1].IsSymbol('.');
  end
  else if IsName(mLast) and not IsKeyword(mLast) and (IsNameChain(ATokens) or EndsWithAlias(ATokens)) then
  begin
    Result := mLast.Text;
  end;
end;

/// <summary>Endet in ALine ein Kommentar, der an AIndex beginnt? Liefert die Position dahinter, AIndex ohne
/// Kommentar und 0, wenn der Kommentar bis zum Zeilenende reicht.</summary>
function AfterComment(const ALine: string; AIndex: Integer): Integer;
begin
  Result := AIndex;
  if HasPair(ALine, AIndex, '/', '/') then
  begin
    Result := 0;
  end
  else if ALine[AIndex] = '{' then
  begin
    Result := ClosedAfter(ALine, '}', AIndex + 1);
  end
  else if HasPair(ALine, AIndex, '(', '*') then
  begin
    Result := ClosedAfter(ALine, '*)', AIndex + 2);
  end;
end;

/// <summary>String-Literal in ALine, in dem der Cursor steht; Kommentare werden übersprungen. AOpen: Position
/// des öffnenden, AClose des schließenden Anführungszeichens (Length + 1 ohne).</summary>
function LiteralAt(const ALine: string; ACharacter: Integer; out AOpen, AClose: Integer): Boolean;
var
  mIndex, mNext: Integer;
begin
  Result := False;
  AOpen := 0;
  AClose := 0;
  mIndex := 1;
  while not Result and (mIndex > 0) and (mIndex <= Length(ALine)) do
  begin
    mNext := AfterComment(ALine, mIndex);
    if mNext <> mIndex then
    begin
      mIndex := mNext;
    end
    else if ALine[mIndex] = '''' then
    begin
      AOpen := mIndex;
      AClose := QuoteEnd(ALine, mIndex);
      Result := (AOpen <= ACharacter) and (ACharacter <= AClose - 1);
      mIndex := AClose + 1;
    end
    else
    begin
      Inc(mIndex);
    end;
  end;
end;

/// <summary>Zerlegt die Kette vor FieldByName und Co. in Datenmodul und Datenmenge: ohne "Self." und ohne
/// ".Params", ".Parameters", ".ParamData", ".Fields"; längere Ketten und leere Teile liefern False.</summary>
function SplitDataSet(const AChain: string; out AOwner, ADataSet: string): Boolean;
var
  mSuffix: string;
  mDot: Integer;
begin
  ADataSet := StringReplace(AChain, ' ', '', [rfReplaceAll]);
  if StartsText('Self.', ADataSet) then
  begin
    Delete(ADataSet, 1, 5);
  end;
  for mSuffix in cSuffixes do
  begin
    if EndsText(mSuffix, ADataSet) then
    begin
      SetLength(ADataSet, Length(ADataSet) - Length(mSuffix));
      Break;
    end;
  end;
  Result := (ADataSet <> '') and not SameText(ADataSet, 'Self');
  // DM.qryOrders: Datenmenge eines anderen Datenmoduls; längere Ketten nicht.
  AOwner := '';
  mDot := Pos('.', ADataSet);
  if mDot > 0 then
  begin
    AOwner := Copy(ADataSet, 1, mDot - 1);
    Delete(ADataSet, 1, mDot);
    Result := Result and (AOwner <> '') and (ADataSet <> '') and (Pos('.', ADataSet) = 0);
  end;
end;

const
  /// <summary>Was vor FieldByName und Co. ohne Datenmenge stehen darf (im Rumpf von "with Q do").</summary>
  cBarePrefix = '(?:(?:Fields|Params|Parameters|ParamData)\s*\.\s*)?';

/// <summary>Feldnamen, bei ParamByName und FindParam Parameternamen.</summary>
function KindOfMethod(const AMethod: string): TDataNameKind;
begin
  Result := TDataNameKind.Field;
  if SameText(AMethod, 'ParamByName') or SameText(AMethod, 'FindParam') then
  begin
    Result := TDataNameKind.Param;
  end;
end;

/// <summary>Inhalt des Literals AOpen..AClose in ACall und das Stück am Cursor.</summary>
procedure FinishCall(const ALine: string; ACharacter, AOpen, AClose: Integer; var ACall: TDataNameCall);
begin
  ACall.ContentStart := AOpen;
  ACall.ContentEnd := AClose - 1;
  ACall.Content := StringReplace(Copy(ALine, AOpen + 1, AClose - AOpen - 1), '''''', '''', [rfReplaceAll]);
  TDataNameSites.Narrow(ALine, ACharacter, ACall);
end;

/// <summary>Datenmenge eines Aufrufs ohne Datenmenge davor, der in Zeile ALineIndex von AText an Spalte AColumn
/// (0-basiert) steht: einziges Ziel des innersten with.</summary>
function WithDataSet(const AText: string; ALineIndex, AColumn: Integer; out AOwner, ADataSet: string): Boolean;
var
  mTarget: string;
begin
  AOwner := '';
  ADataSet := '';
  Result := TSqlInCode.WithTarget(AText, ALineIndex, AColumn, mTarget) and SplitDataSet(mTarget, AOwner, ADataSet);
end;

/// <summary>Beginnt an APos von AText ein mehrzeiliger String (drei Anführungszeichen, danach nur Leerraum bis zum
/// Zeilenende)?</summary>
function OpensMultilineString(const AText: string; APos: Integer): Boolean;
var
  mPos: Integer;
begin
  Result := Copy(AText, APos, 3) = '''''''';
  if not Result then
  begin
    Exit;
  end;
  mPos := APos + 3;
  while (mPos <= Length(AText)) and ((AText[mPos] = ' ') or (AText[mPos] = #9)) do
  begin
    Inc(mPos);
  end;
  Result := (mPos > Length(AText)) or (AText[mPos] = #13) or (AText[mPos] = #10);
end;

/// <summary>Letztes Zeichen Code vor der Stelle AEnd (1-basiert, ausschließlich) von AText, ohne Leerraum und ohne
/// Kommentare ("//", "{ }", "(* *)", auch über Zeilen); ein String zählt als Code (Ergebnis "'"). #0, wenn davor
/// nichts als Leerraum und Kommentare steht. Ein einfacher String endet spätestens am Zeilenende.</summary>
function LastCodeChar(const AText: string; AEnd: Integer): Char;
var
  mPos, mClose: Integer;
begin
  Result := #0;
  mPos := 1;
  while mPos < AEnd do
  begin
    if (AText[mPos] = '/') and (mPos + 1 < AEnd) and (AText[mPos + 1] = '/') then
    begin
      // Zeilenkommentar: bis zum Zeilenende.
      while (mPos < AEnd) and (AText[mPos] <> #13) and (AText[mPos] <> #10) do
      begin
        Inc(mPos);
      end;
    end
    else if AText[mPos] = '{' then
    begin
      // Reicht ein Kommentar bis AEnd, zählt, was vor ihm stand.
      mClose := PosEx('}', AText, mPos + 1);
      if (mClose = 0) or (mClose >= AEnd) then
      begin
        Exit;
      end;
      mPos := mClose + 1;
    end
    else if (AText[mPos] = '(') and (mPos + 1 < AEnd) and (AText[mPos + 1] = '*') then
    begin
      mClose := PosEx('*)', AText, mPos + 2);
      if (mClose = 0) or (mClose + 1 >= AEnd) then
      begin
        Exit;
      end;
      mPos := mClose + 2;
    end
    else if OpensMultilineString(AText, mPos) then
    begin
      // Mehrzeiliger String (Delphi 12): bis zu den nächsten drei Anführungszeichen.
      Result := '''';
      mClose := PosEx('''''''', AText, mPos + 3);
      if (mClose = 0) or (mClose + 2 >= AEnd) then
      begin
        Exit;
      end;
      mPos := mClose + 3;
    end
    else if AText[mPos] = '''' then
    begin
      // String; ein verdoppeltes Anführungszeichen gehört dazu.
      Result := '''';
      Inc(mPos);
      while (mPos < AEnd) and (AText[mPos] <> #13) and (AText[mPos] <> #10) do
      begin
        if AText[mPos] <> '''' then
        begin
          Inc(mPos);
        end
        else if (mPos + 1 < AEnd) and (AText[mPos + 1] = '''') then
        begin
          Inc(mPos, 2);
        end
        else
        begin
          Inc(mPos);
          Break;
        end;
      end;
    end
    else if AText[mPos] <= ' ' then
    begin
      Inc(mPos);
    end
    else
    begin
      Result := AText[mPos];
      Inc(mPos);
    end;
  end;
end;

/// <summary>Setzt der Aufruf ab Spalte ACallStart (ab 1) der Zeile ALine eine Kette fort ("X := qryB." und darunter
/// "FieldByName('…')")? Dann steht vor ihm in AText (ALine ist dort die Zeile ALineIndex) ein Punkt, über Leerraum,
/// Zeilenwechsel und Kommentare hinweg ("qryB. // Feld", "qryB.{ Feld }FieldByName", "(* … *)"); ein Punkt in einem
/// Kommentar oder String zählt nicht. Dann ist er kein Aufruf ohne Datenmenge.</summary>
function ContinuesChain(const ALine: string; ACallStart: Integer; const AText: string; ALineIndex: Integer): Boolean;
var
  mPos, mLine, mEnd: Integer;
begin
  Result := False;
  mPos := 1;
  mLine := 0;
  while (mLine < ALineIndex) and (mPos <= Length(AText)) do
  begin
    if AText[mPos] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mPos);
  end;
  if mLine < ALineIndex then
  begin
    Exit;
  end;
  // mPos: Anfang der Zeile ALineIndex in AText; der Aufruf steht dort ab ACallStart, höchstens hinter ALine.
  mEnd := mPos + Min(ACallStart, Length(ALine) + 1) - 1;
  Result := LastCodeChar(AText, Min(mEnd, Length(AText) + 1)) = '.';
end;

{ TDataFieldNames }

class function TDataFieldNames.CallAt(const ALine: string; ACharacter: Integer; out ACall: TDataNameCall): Boolean;
begin
  Result := CallAt(ALine, ACharacter, nil, ACall);
end;

class function TDataFieldNames.CallAt(const ALine: string; ACharacter: Integer;
  const ARoutines: TArray<TFieldNameRoutine>; out ACall: TDataNameCall): Boolean;
var
  mOpen, mClose: Integer;
  mMatch: TMatch;
begin
  ACall := Default(TDataNameCall);
  if not LiteralAt(ALine, ACharacter, mOpen, mClose) then
  begin
    Exit(False);
  end;
  mMatch := TRegEx.Match(Copy(ALine, 1, mOpen - 1),
    '(?:^|[^\w.])((?:\w+\s*\.\s*)*\w+)\s*\.\s*(FieldByName|FindField|ParamByName|FindParam)\s*\(\s*$', [roIgnoreCase]);
  Result := mMatch.Success and SplitDataSet(mMatch.Groups[1].Value, ACall.Owner, ACall.DataSet);
  if Result then
  begin
    ACall.Method := mMatch.Groups[2].Value;
    ACall.Kind := TDataNameKind.Field;
    if SameText(ACall.Method, 'ParamByName') or SameText(ACall.Method, 'FindParam') then
    begin
      ACall.Kind := TDataNameKind.Param;
    end;
  end
  else
  begin
    // Weitere Stellen: FieldValues, DS['…'], Locate, Lookup, Eigenschaften, FindComponent, eigene Routinen.
    ACall := Default(TDataNameCall);
    Result := TDataNameSites.Recognize(ALine, mOpen, mClose, ARoutines, ACall);
  end;
  if not Result then
  begin
    ACall := Default(TDataNameCall);
    Exit;
  end;
  FinishCall(ALine, ACharacter, mOpen, mClose, ACall);
end;

class function TDataFieldNames.WithCallAt(const ALine: string; ACharacter: Integer; const AText: string;
  ALineIndex: Integer; out ACall: TDataNameCall): Boolean;
var
  mOpen, mClose: Integer;
  mMatch: TMatch;
begin
  ACall := Default(TDataNameCall);
  if not LiteralAt(ALine, ACharacter, mOpen, mClose) then
  begin
    Exit(False);
  end;
  mMatch := TRegEx.Match(Copy(ALine, 1, mOpen - 1), cBareCallStart + '(' + cBarePrefix + ')' +
    '(FieldByName|FindField|ParamByName|FindParam)\s*\(\s*$', [roIgnoreCase]);
  Result := mMatch.Success and
    not ContinuesChain(ALine, mMatch.Groups[2].Index - Length(mMatch.Groups[1].Value), AText, ALineIndex) and
    WithDataSet(AText, ALineIndex, mMatch.Groups[2].Index - 1, ACall.Owner, ACall.DataSet);
  if not Result then
  begin
    ACall := Default(TDataNameCall);
    Exit;
  end;
  ACall.Method := mMatch.Groups[2].Value;
  ACall.Kind := KindOfMethod(ACall.Method);
  FinishCall(ALine, ACharacter, mOpen, mClose, ACall);
end;

/// <summary>TOP n, FIRST n, SKIP n: Wort vor einer Anzahl.</summary>
function IsCountWord(const AToken: TSqlToken): Boolean;
begin
  Result := AToken.IsWord('top') or AToken.IsWord('first') or AToken.IsWord('skip');
end;

/// <summary>DISTINCT, ALL, UNIQUE (AWidth 1) bzw. TOP n, FIRST n, SKIP n (AWidth 2) an AIndex.</summary>
function IsModifier(const ATokens: TSqlTokens; AIndex: Integer; out AWidth: Integer): Boolean;
begin
  AWidth := 0;
  if ATokens[AIndex].IsWord('distinct') or ATokens[AIndex].IsWord('all') or ATokens[AIndex].IsWord('unique') then
  begin
    AWidth := 1;
  end
  else if IsCountWord(ATokens[AIndex]) and (AIndex < High(ATokens)) and
    (ATokens[AIndex + 1].Kind = TSqlTokenKind.Number) then
  begin
    AWidth := 2;
  end;
  Result := AWidth > 0;
end;

/// <summary>Erstes Token der ersten SELECT-Liste hinter SELECT und ihren Zusätzen; hinter dem Ende ohne
/// SELECT.</summary>
function ListStart(const ATokens: TSqlTokens): Integer;
var
  mWidth: Integer;
begin
  Result := 0;
  while (Result <= High(ATokens)) and not ATokens[Result].IsWord('select') do
  begin
    Inc(Result);
  end;
  Inc(Result);
  while (Result <= High(ATokens)) and IsModifier(ATokens, Result, mWidth) do
  begin
    Inc(Result, mWidth);
  end;
end;

/// <summary>FROM, INTO oder ";" beendet die SELECT-Liste.</summary>
function IsListEnd(const AToken: TSqlToken): Boolean;
begin
  Result := AToken.IsWord('from') or AToken.IsWord('into') or AToken.IsSymbol(';');
end;

function DepthChange(const AToken: TSqlToken): Integer;
begin
  Result := 0;
  if AToken.IsSymbol('(') then
  begin
    Result := 1;
  end
  else if AToken.IsSymbol(')') then
  begin
    Result := -1;
  end;
end;

/// <summary>Nimmt den Spaltennamen des Eintrags AItem in AColumns auf und leert AItem.</summary>
procedure AddColumn(var AColumns: TArray<string>; var AItem: TSqlTokens; var AStar: Boolean);
var
  mName: string;
  mStar: Boolean;
begin
  mName := ColumnName(AItem, mStar);
  AStar := AStar or mStar;
  if (mName <> '') and (IndexText(mName, AColumns) < 0) then
  begin
    AColumns := AColumns + [mName];
  end;
  AItem := nil;
end;

class function TDataFieldNames.SelectColumns(const ASql: string; out AStar: Boolean): TArray<string>;
var
  mTokens, mItem: TSqlTokens;
  mIndex, mDepth: Integer;
begin
  Result := nil;
  AStar := False;
  mTokens := Tokenize(ASql);
  mIndex := ListStart(mTokens);
  mItem := nil;
  mDepth := 0;
  while (mIndex <= High(mTokens)) and ((mDepth <> 0) or not IsListEnd(mTokens[mIndex])) do
  begin
    if (mDepth = 0) and mTokens[mIndex].IsSymbol(',') then
    begin
      AddColumn(Result, mItem, AStar);
    end
    else
    begin
      mDepth := mDepth + DepthChange(mTokens[mIndex]);
      mItem := mItem + [mTokens[mIndex]];
    end;
    Inc(mIndex);
  end;
  AddColumn(Result, mItem, AStar);
end;

function FindObject(AObject: TDfmObject; const AName: string): TDfmObject;
var
  mChild: TDfmObject;
begin
  if (AObject.Kind <> TDfmObjectKind.Item) and SameText(AObject.Name, AName) then
  begin
    Exit(AObject);
  end;
  for mChild in AObject.Children do
  begin
    Result := FindObject(mChild, AName);
    if Result <> nil then
    begin
      Exit;
    end;
  end;
  Result := nil;
end;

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

/// <summary>Nimmt AItem in ANames auf; steht der Name schon darin, ergänzt es nur fehlenden Typ und fehlende
/// Feldart (die erste Quelle gewinnt).</summary>
procedure AddName(var ANames: TArray<TDataName>; const AItem: TDataName);
var
  mIndex: Integer;
begin
  if AItem.Name = '' then
  begin
    Exit;
  end;
  for mIndex := 0 to High(ANames) do
  begin
    if SameText(ANames[mIndex].Name, AItem.Name) then
    begin
      if ANames[mIndex].TypeName = '' then
      begin
        ANames[mIndex].TypeName := AItem.TypeName;
      end;
      if not ANames[mIndex].FieldKind.Known then
      begin
        ANames[mIndex].FieldKind := AItem.FieldKind;
      end;
      Exit;
    end;
  end;
  ANames := ANames + [AItem];
end;

procedure Add(var ANames: TArray<TDataName>; const AName, ATypeName: string);
var
  mItem: TDataName;
begin
  mItem := Default(TDataName);
  mItem.Name := AName;
  mItem.TypeName := ATypeName;
  AddName(ANames, mItem);
end;

/// <summary>TIntegerField → Integer, TWideStringField → WideString.</summary>
function FieldTypeName(const AClassName: string): string;
begin
  Result := AClassName;
  if StartsText('T', Result) then
  begin
    Delete(Result, 1, 1);
  end;
  if EndsText('Field', Result) then
  begin
    SetLength(Result, Length(Result) - 5);
  end;
end;

/// <summary>ftInteger → Integer, ftUnknown → ''.</summary>
function ParamTypeName(const ADataType: string): string;
begin
  Result := ADataType;
  if StartsText('ft', Result) then
  begin
    Delete(Result, 1, 2);
  end;
  if SameText(Result, 'Unknown') then
  begin
    Result := '';
  end;
end;

/// <summary>Eintrag der Params-, Parameters- oder ParamData-Sammlung: Name und ParamType bzw. Direction.</summary>
function ParamItem(AItem: TDfmObject; out AParam: TDataName): Boolean;
var
  mName, mDataType, mDummy: string;
begin
  AParam := Default(TDataName);
  Result := PropertyText(AItem, 'Name', mName) and (PropertyText(AItem, 'ParamType', mDummy) or
    PropertyText(AItem, 'Direction', mDummy));
  if Result then
  begin
    PropertyText(AItem, 'DataType', mDataType);
    AParam.Name := mName;
    AParam.TypeName := ParamTypeName(mDataType);
    AParam.FieldKind := TDataFieldKind.FromParamType(mDataType);
  end;
end;

/// <summary>Persistente Felder (Kindobjekte mit FieldName, nur für AKind = Field) nach AFields, Einträge der
/// Parametersammlungen nach AParams.</summary>
procedure CollectChildren(ADataSet: TDfmObject; AKind: TDataNameKind; var AFields, AParams: TArray<TDataName>);
var
  mChild: TDfmObject;
  mParam, mField: TDataName;
  mName: string;
begin
  for mChild in ADataSet.Children do
  begin
    if mChild.Kind = TDfmObjectKind.Item then
    begin
      if ParamItem(mChild, mParam) then
      begin
        AddName(AParams, mParam);
      end;
    end
    else if (AKind = TDataNameKind.Field) and PropertyText(mChild, 'FieldName', mName) then
    begin
      mField := Default(TDataName);
      mField.Name := mName;
      mField.TypeName := FieldTypeName(mChild.TypeName);
      mField.FieldKind := TDataFieldKind.FromFieldClass(mChild.TypeName);
      AddName(AFields, mField);
    end;
  end;
end;

/// <summary>Spaltennamen eines Eintrags der SELECT-Liste ohne Stern, wie SelectColumns sie liefert.</summary>
function SelectItemNames(const AItem: string): TArray<string>;
var
  mStar: Boolean;
begin
  Result := TDataFieldNames.SelectColumns('select ' + AItem, mStar);
end;

/// <summary>Feldart zum Typtext einer Schema-Spalte ("VARCHAR(40)", "NUMERIC(18,2)"), vorsichtig: Zeichen-Typen
/// ftString, ganzzahlige ftInteger bzw. ftLargeint, DATE/TIME/TIMESTAMP ftDateTime, BOOLEAN/BIT ftBoolean,
/// FLOAT/DOUBLE/REAL ftFloat, NUMERIC/DECIMAL ftCurrency bei höchstens 4 Nachkommastellen, sonst ftFloat; Unbekanntes
/// bleibt ohne Feldart.</summary>
function SchemaFieldKind(const ATypeText: string): TDataFieldKind;
var
  mBase, mFieldType: string;
  mEnd, mComma, mScale: Integer;
begin
  mEnd := 1;
  while (mEnd <= Length(ATypeText)) and CharInSet(ATypeText[mEnd], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
  begin
    Inc(mEnd);
  end;
  mBase := UpperCase(Copy(ATypeText, 1, mEnd - 1));
  mFieldType := '';
  if MatchStr(mBase, ['CHAR', 'VARCHAR', 'VARCHAR2', 'NCHAR', 'NVARCHAR', 'NVARCHAR2', 'CHARACTER', 'TEXT',
    'NTEXT', 'STRING']) then
  begin
    mFieldType := 'ftString';
  end
  else if MatchStr(mBase, ['INT', 'INTEGER', 'SMALLINT', 'TINYINT', 'MEDIUMINT', 'INT2', 'INT4', 'SERIAL',
    'SMALLSERIAL']) then
  begin
    mFieldType := 'ftInteger';
  end
  else if MatchStr(mBase, ['BIGINT', 'INT8', 'BIGSERIAL']) then
  begin
    mFieldType := 'ftLargeint';
  end
  else if MatchStr(mBase, ['DATE', 'TIME', 'TIMESTAMP', 'DATETIME', 'DATETIME2', 'SMALLDATETIME']) then
  begin
    mFieldType := 'ftDateTime';
  end
  else if MatchStr(mBase, ['BOOLEAN', 'BOOL', 'BIT']) then
  begin
    mFieldType := 'ftBoolean';
  end
  else if MatchStr(mBase, ['FLOAT', 'DOUBLE', 'REAL', 'FLOAT4', 'FLOAT8']) then
  begin
    mFieldType := 'ftFloat';
  end
  else if MatchStr(mBase, ['NUMERIC', 'DECIMAL', 'DEC']) then
  begin
    // Nachkommastellen hinter dem Komma in "(18,2)"; ohne Angabe 0.
    mComma := Pos(',', ATypeText);
    mScale := 0;
    if mComma > 0 then
    begin
      mScale := StrToIntDef(Trim(Copy(ATypeText, mComma + 1, Pos(')', ATypeText + ')') - mComma - 1)), 99);
    end;
    mFieldType := IfThen(mScale <= 4, 'ftCurrency', 'ftFloat');
  end;
  Result := Default(TDataFieldKind);
  if mFieldType <> '' then
  begin
    Result := TDataFieldKind.Create(mFieldType, ATypeText);
  end;
end;

/// <summary>Spalten einer SELECT-Liste mit Stern aus dem Schema (Tabelle und Typ am Namen, ein schon vorhandener
/// Name behält seinen Typ); False ohne Schema, dann gilt SelectColumns wie bisher.</summary>
function AddSchemaColumns(const ASql: string; const ASchemaFor: TSqlSchemaFunc; var ANames: TArray<TDataName>): Boolean;
var
  mColumns: TArray<TSqlSchemaColumn>;
  mColumn: TSqlSchemaColumn;
  mIndex: Integer;
begin
  Result := Assigned(ASchemaFor) and TSqlSchemaSelect.Columns(ASql, ASchemaFor(), SelectItemNames, mColumns);
  if not Result then
  begin
    Exit;
  end;
  for mColumn in mColumns do
  begin
    Add(ANames, mColumn.Name, '');
    for mIndex := 0 to High(ANames) do
    begin
      if SameText(ANames[mIndex].Name, mColumn.Name) and (ANames[mIndex].Table = '') then
      begin
        ANames[mIndex].Table := mColumn.Table;
        ANames[mIndex].SqlType := mColumn.TypeText;
        // Feldart aus dem Typtext (As…-Eigenschaft hinter FieldByName), wenn noch keine bekannt ist.
        if not ANames[mIndex].FieldKind.Known then
        begin
          ANames[mIndex].FieldKind := SchemaFieldKind(mColumn.TypeText);
        end;
      end;
    end;
  end;
end;

/// <summary>Spalten bzw. :Platzhalter der Anweisung und danach die Parameter der Sammlungen.</summary>
procedure AddSqlNames(const ASql: string; AKind: TDataNameKind; const AParams: TArray<TDataName>;
  const ASchemaFor: TSqlSchemaFunc; var ANames: TArray<TDataName>);
var
  mName: string;
  mStar: Boolean;
  mParam: TDataName;
  mColumns: TArray<string>;
begin
  if AKind = TDataNameKind.Field then
  begin
    mColumns := TDataFieldNames.SelectColumns(ASql, mStar);
    // Stern: Spalten aus dem Schema, sonst wie bisher keine Spalten aus dem Stern.
    if mStar and AddSchemaColumns(ASql, ASchemaFor, ANames) then
    begin
      Exit;
    end;
    for mName in mColumns do
    begin
      Add(ANames, mName, '');
    end;
    Exit;
  end;
  for mName in TSqlText.Params(ASql) do
  begin
    Add(ANames, mName, '');
  end;
  for mParam in AParams do
  begin
    AddName(ANames, mParam);
  end;
end;

/// <summary>Spalten bzw. :Platzhalter aus SQL im Quelltext. Die Params-Sammlung der Formulardatei entsteht zur
/// Laufzeit neu; sie liefert nur noch den Typ der Platzhalter, die der neue Text hat.</summary>
procedure AddCodeNames(const ACode: TCodeSql; AKind: TDataNameKind; const AFormParams: TArray<TDataName>;
  const ASchemaFor: TSqlSchemaFunc; var ANames: TArray<TDataName>);
var
  mParam: TDataName;
begin
  if AKind = TDataNameKind.Field then
  begin
    AddSqlNames(ACode.ColumnSql, AKind, nil, ASchemaFor, ANames);
    Exit;
  end;
  AddSqlNames(ACode.ParamSql, AKind, nil, ASchemaFor, ANames);
  for mParam in AFormParams do
  begin
    if TDataFieldNames.Contains(ANames, mParam.Name) then
    begin
      Add(ANames, mParam.Name, mParam.TypeName);
    end;
  end;
end;

/// <summary>Namen allein aus SQL im Quelltext (Datenmenge ohne Formulardatei); AFound = ACode.Found.</summary>
function CodeNames(const ACode: TCodeSql; AKind: TDataNameKind; const ASchemaFor: TSqlSchemaFunc;
  out ASql: string; out AFound: Boolean): TArray<TDataName>;
begin
  Result := nil;
  ASql := '';
  AFound := ACode.Found;
  if AFound then
  begin
    ASql := ACode.Text;
    AddCodeNames(ACode, AKind, nil, ASchemaFor, Result);
  end;
end;

/// <summary>Wie TDataFieldNames.FromForm; mit ACode.Found gilt das SQL aus dem Quelltext statt SQL.Strings bzw.
/// CommandText, persistente Felder bleiben erste Quelle.</summary>
function FormNames(const AFormText, ADataSet: string; AKind: TDataNameKind; const ACode: TCodeSql;
  const ASchemaFor: TSqlSchemaFunc; out ASql: string; out AFound: Boolean): TArray<TDataName>;
var
  mDocument: TDfmDocument;
  mDataSet: TDfmObject;
  mParams: TArray<TDataName>;
begin
  Result := nil;
  ASql := '';
  mParams := nil;
  mDocument := TDfmParser.Parse(AFormText);
  try
    mDataSet := nil;
    if mDocument.Root <> nil then
    begin
      mDataSet := FindObject(mDocument.Root, ADataSet);
    end;
    AFound := mDataSet <> nil;
    if AFound then
    begin
      ASql := TSqlText.FromForm(AFormText, ADataSet);
      CollectChildren(mDataSet, AKind, Result, mParams);
    end;
  finally
    mDocument.Free;
  end;
  if AFound and ACode.Found then
  begin
    ASql := ACode.Text;
    AddCodeNames(ACode, AKind, mParams, ASchemaFor, Result);
  end
  else if AFound then
  begin
    AddSqlNames(ASql, AKind, mParams, ASchemaFor, Result);
  end;
end;

class function TDataFieldNames.FromForm(const AFormText, ADataSet: string; AKind: TDataNameKind;
  const ASchemaFor: TSqlSchemaFunc; out ASql: string; out AFound: Boolean): TArray<TDataName>;
begin
  Result := FormNames(AFormText, ADataSet, AKind, Default(TCodeSql), ASchemaFor, ASql, AFound);
end;

class function TDataFieldNames.FromForm(const AFormText, ADataSet: string; AKind: TDataNameKind; out ASql: string;
  out AFound: Boolean): TArray<TDataName>;
begin
  Result := FromForm(AFormText, ADataSet, AKind, nil, ASql, AFound);
end;

class function TDataFieldNames.ShortSql(const ASql: string): string;
begin
  Result := ShortSql(ASql, 60);
end;

class function TDataFieldNames.ShortSql(const ASql: string; AMaxLength: Integer): string;
begin
  Result := Trim(TRegEx.Replace(ASql, '\s+', ' '));
  if Length(Result) > AMaxLength then
  begin
    Result := Copy(Result, 1, AMaxLength - 1) + '…';
  end;
end;

/// <summary>Name des Wurzelobjekts der Formulardatei; '' ohne.</summary>
function RootName(const AFormText: string): string;
var
  mDocument: TDfmDocument;
begin
  Result := '';
  mDocument := TDfmParser.Parse(AFormText);
  try
    if mDocument.Root <> nil then
    begin
      Result := mDocument.Root.Name;
    end;
  finally
    mDocument.Free;
  end;
end;

class function TDataLookupSource.Create(const AText, AFileName: string; const AIndex: ISymbolIndex;
  const AReadText: TDataTextReader): TDataLookupSource;
begin
  Result.Text := AText;
  Result.FileName := AFileName;
  Result.Index := AIndex;
  Result.ReadText := AReadText;
  Result.Line := -1;
  Result.Character := -1;
  Result.SchemaFor := nil;
end;

function TDataLookupSource.WithCursor(ALine, ACharacter: Integer): TDataLookupSource;
begin
  Result := Self;
  Result.Line := ALine;
  Result.Character := ACharacter;
end;

class function TDataFieldNames.Lookup(const ASource: TDataLookupSource; const ACall: TDataNameCall; out ASql: string;
  out AFound: Boolean): TArray<TDataName>;
var
  mCode: TCodeSql;

  function FromUnit(const AUnitFile, AUnitText: string; ARoot: Boolean; out ANames: TArray<TDataName>): Boolean;
  var
    mFormFile, mFormText: string;
  begin
    for mFormFile in TFormFiles.FormFiles(AUnitFile, AUnitText) do
    begin
      if ASource.ReadText(mFormFile, mFormText) and (not ARoot or SameText(RootName(mFormText), ACall.Owner)) then
      begin
        ANames := FormNames(mFormText, ACall.DataSet, ACall.Kind, mCode, ASource.SchemaFor, ASql, AFound);
        if AFound then
        begin
          Exit(True);
        end;
      end;
    end;
    Result := False;
  end;

  // Globale Variable des Datenmoduls: Formulardatei ihrer Unit.
  function FromOwnerUnit(out ANames: TArray<TDataName>): Boolean;
  var
    mLocation: TSymbolLocation;
    mUnitText: string;
  begin
    if (ACall.Owner <> '') and (ASource.Index <> nil) then
    begin
      for mLocation in ASource.Index.FindSymbols(ACall.Owner) do
      begin
        if (mLocation.Symbol.Kind = TIndexSymbolKind.Variable) and (mLocation.Symbol.Container = '') and
          not SameText(mLocation.FileName, ASource.FileName) and ASource.ReadText(mLocation.FileName, mUnitText) and
          FromUnit(mLocation.FileName, mUnitText, False, ANames) then
        begin
          Exit(True);
        end;
      end;
    end;
    ANames := nil;
    Result := False;
  end;

begin
  Result := nil;
  ASql := '';
  AFound := False;
  // SQL im Quelltext der Routine vor der Schreibmarke geht dem SQL der Formulardatei vor.
  mCode := TSqlInCode.Find(ASource.Text, ASource.Line, ASource.Character, ACall.DisplayName);
  if Assigned(ASource.ReadText) and (FromUnit(ASource.FileName, ASource.Text, ACall.Owner <> '', Result) or
    FromOwnerUnit(Result)) then
  begin
    Exit;
  end;
  // Datenmenge ohne Formulardatei (zur Laufzeit erzeugt): nur das SQL aus dem Quelltext.
  Result := CodeNames(mCode, ACall.Kind, ASource.SchemaFor, ASql, AFound);
end;

class function TDataFieldNames.Contains(const ANames: TArray<TDataName>; const AName: string): Boolean;
var
  mItem: TDataName;
begin
  for mItem in ANames do
  begin
    if SameText(mItem.Name, AName) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Aufruf vor dem Cursor wie bei MemberCallAt; ABare: ohne Datenmenge davor (nur Fields., Params. …),
/// die Datenmenge setzt dann der Aufrufer. AMatch: Gruppe 1 Kette, 2 Methode, 3 Name.</summary>
function MemberCall(const ALine: string; ACharacter: Integer; ABare: Boolean; out AMatch: TMatch;
  out ACall: TDataNameCall): Boolean;
var
  mStart, mChain: string;
  mOpen, mLiteralOpen, mLiteralClose: Integer;
begin
  ACall := Default(TDataNameCall);
  // Kette, Methode, ein einzelnes nicht leeres Literal, ")." und der getippte Anfang bis zum Cursor.
  mStart := '(?:^|[^\w.])';
  mChain := '((?:\w+\s*\.\s*)*\w+)\s*\.\s*';
  if ABare then
  begin
    mStart := TDataFieldNames.cBareCallStart;
    mChain := '(' + cBarePrefix + ')';
  end;
  AMatch := TRegEx.Match(Copy(ALine, 1, ACharacter),
    mStart + mChain + '(FieldByName|FindField|ParamByName|FindParam)\s*\(\s*''((?:[^'']|'''')+)''' +
    '\s*\)\s*\.\s*\w*$', [roIgnoreCase]);
  Result := AMatch.Success and (ABare or SplitDataSet(AMatch.Groups[1].Value, ACall.Owner, ACall.DataSet));
  if not Result then
  begin
    Exit;
  end;
  // Das Literal steht im Code, nicht in einem Kommentar und nicht als Teil eines anderen Strings.
  mOpen := AMatch.Groups[3].Index - 1;
  Result := LiteralAt(ALine, mOpen, mLiteralOpen, mLiteralClose) and (mLiteralOpen = mOpen) and
    (mLiteralClose = mOpen + Length(AMatch.Groups[3].Value) + 1);
  if not Result then
  begin
    ACall := Default(TDataNameCall);
    Exit;
  end;
  ACall.Method := AMatch.Groups[2].Value;
  ACall.Kind := KindOfMethod(ACall.Method);
  ACall.ContentStart := mOpen;
  ACall.ContentEnd := mLiteralClose - 1;
  ACall.Content := StringReplace(AMatch.Groups[3].Value, '''''', '''', [rfReplaceAll]);
end;

class function TDataFieldNames.MemberCallAt(const ALine: string; ACharacter: Integer;
  out ACall: TDataNameCall): Boolean;
var
  mMatch: TMatch;
begin
  Result := MemberCall(ALine, ACharacter, False, mMatch, ACall);
end;

class function TDataFieldNames.WithMemberCallAt(const ALine: string; ACharacter: Integer; const AText: string;
  ALineIndex: Integer; out ACall: TDataNameCall): Boolean;
var
  mMatch: TMatch;
begin
  Result := MemberCall(ALine, ACharacter, True, mMatch, ACall) and
    not ContinuesChain(ALine, mMatch.Groups[2].Index - Length(mMatch.Groups[1].Value), AText, ALineIndex) and
    WithDataSet(AText, ALineIndex, mMatch.Groups[2].Index - 1, ACall.Owner, ACall.DataSet);
  if not Result then
  begin
    ACall := Default(TDataNameCall);
  end;
end;

class function TDataFieldNames.FieldKindOf(const ANames: TArray<TDataName>; const AName: string;
  out AKind: TDataFieldKind): Boolean;
var
  mItem: TDataName;
begin
  AKind := Default(TDataFieldKind);
  for mItem in ANames do
  begin
    if SameText(mItem.Name, AName) then
    begin
      AKind := mItem.FieldKind;
      Exit(AKind.Known);
    end;
  end;
  Result := False;
end;

end.
