unit dpcc.Common.Editing.SqlSchema;

// Schema aus SQL-Skripten ohne Datenbankverbindung (completion.schemaFiles): CREATE TABLE [IF NOT EXISTS]
// [schema.]name (spalte typ …, …), ALTER TABLE name ADD [COLUMN] spalte typ und CREATE VIEW name (spalten) AS …
// werden zu Tabellen mit Spaltennamen und Typtext. Tabellen-Constraints (PRIMARY KEY (…), CONSTRAINT …, FOREIGN KEY,
// UNIQUE, CHECK, INDEX/KEY) sind keine Spalten. Bezeichner in "…", […], `…` und ohne Anführung; Kommentare -- und
// /* */; Zeichenketten in '…' (und $$…$$ von PostgreSQL); geschachtelte Klammern in Typen und Vorgaben
// (NUMERIC(18,2), DEFAULT (getdate())). Gedacht für Firebird/InterBase, SQL Server, MySQL/MariaDB, PostgreSQL,
// SQLite und Oracle. Unverstandenes wird übersprungen, nie ein Fehler.
//
// Dazu die Sterne der ersten SELECT-Liste einer Anweisung (TSqlSchemaSelect): "select * from T" → Spalten von T;
// "select a.*, b.Name from T a join U b …" → Spalten von T an der Stelle des Sterns, dazu Name; "select * from T
// join U …" → Spalten beider Tabellen in Reihenfolge der Tabellen. Ist eine Quelle des Sterns im Schema unbekannt
// (auch eine Unterabfrage), gibt der Stern nichts; die ausdrücklich genannten Spalten bleiben.
//
// Reine Funktionen: Text hinein, Tabellen heraus. Laden und Zwischenspeichern der Dateien liegt in
// dpcc.Common.Editing.SqlSchemaFiles. Namen ohne Rücksicht auf Groß-/Kleinschreibung.

interface

uses
  System.SysUtils,
  System.Generics.Collections;

type
  /// <summary>Spalte einer Tabelle aus dem Skript.</summary>
  TSqlColumn = record
    /// <summary>Schreibweise wie im Skript, ohne Anführungszeichen.</summary>
    Name: string;
    /// <summary>Typ wie im Skript in einer Zeile, z. B. "VARCHAR(40)", "NUMERIC(18,2)", "DOUBLE PRECISION"; ''
    /// ohne Typ (Sicht, SQLite, berechnete Spalte).</summary>
    TypeText: string;
    class function Create(const AName, ATypeText: string): TSqlColumn; static;
  end;

  /// <summary>Tabelle oder Sicht aus dem Skript.</summary>
  TSqlTable = record
    /// <summary>Name ohne Schema ("KUNDE" bei dbo.KUNDE), Schreibweise wie im Skript.</summary>
    Name: string;
    Columns: TArray<TSqlColumn>;
    /// <summary>Nur Spalten aus ALTER TABLE … ADD zu einer Tabelle, die das Skript nicht anlegt: ergänzt die
    /// gleichnamige Tabelle einer früher gelisteten Datei.</summary>
    Additions: Boolean;
    /// <summary>Position der Spalte AName (ohne Groß-/Kleinschreibung); -1 ohne.</summary>
    function IndexOf(const AName: string): Integer;
  end;

  /// <summary>Spalte einer SELECT-Liste mit Stern: aus dem Schema mit Tabelle und Typ, ausdrücklich genannte
  /// ohne beides.</summary>
  TSqlSchemaColumn = record
    Name: string;
    /// <summary>Tabelle aus dem Schema; '' bei ausdrücklich genannten Spalten.</summary>
    Table: string;
    /// <summary>Typtext aus dem Schema; '' bei ausdrücklich genannten Spalten und Spalten ohne Typ.</summary>
    TypeText: string;
    /// <summary>Herkunft für den Detailtext eines Eintrags: „Spalte von KUNDE: VARCHAR(40)“, ohne Typ „Spalte von
    /// KUNDE“ (in der Sprache der Servertexte).</summary>
    class function Describe(const ATable, ATypeText: string): string; static;
  end;

  /// <summary>Tabellen aus den Schemadateien. Nach dem Bau unveränderlich und daher ohne Sperre aus mehreren
  /// Threads lesbar.</summary>
  ISqlSchema = interface
    ['{6C0F9A57-2B1E-4E0B-9A63-5D1C7E2F4A18}']
    /// <summary>Zahl der Tabellen und Sichten.</summary>
    function TableCount: Integer;
    /// <summary>Tabelle oder Sicht AName ohne Groß-/Kleinschreibung; ein Schema-Präfix ("dbo.KUNDE") zählt nicht.
    /// </summary>
    function TryTable(const AName: string; out ATable: TSqlTable): Boolean;
    /// <summary>Typ der Spalte AColumn von Tabelle ATable wie im Skript ("VARCHAR(40)"); False, wenn Tabelle oder
    /// Spalte fehlt. '' bei Spalten ohne Typ. Für die Wahl der As…-Eigenschaft gedacht.</summary>
    function ColumnType(const ATable, AColumn: string; out ATypeText: string): Boolean;
  end;

  /// <summary>Schema erst auf Nachfrage; nil, solange keins geladen ist oder completion.schemaFiles leer ist.
  /// </summary>
  TSqlSchemaFunc = reference to function: ISqlSchema;

  /// <summary>Spaltennamen eines Eintrags der SELECT-Liste ohne Stern; AItem ist sein Text, z. B. "b.Name" oder
  /// "count(*) as Anzahl".</summary>
  TSqlItemNamesFunc = reference to function(const AItem: string): TArray<string>;

  /// <summary>Schema aus Tabellen in Reihenfolge der Dateien.</summary>
  TSqlSchema = class(TInterfacedObject, ISqlSchema)
  private
    FTables: TDictionary<string, TSqlTable>;
  public
    /// <summary>Gleicher Name ersetzt die frühere Tabelle (die zuletzt gelistete Datei gewinnt); Additions ergänzt
    /// sie um Spalten, die sie noch nicht hat.</summary>
    constructor Create(const ATables: TArray<TSqlTable>);
    destructor Destroy; override;
    function TableCount: Integer;
    function TryTable(const AName: string; out ATable: TSqlTable): Boolean;
    function ColumnType(const ATable, AColumn: string; out ATypeText: string): Boolean;
  end;

  /// <summary>Zerlegt ein SQL-Skript in Tabellen.</summary>
  TSqlSchemaScript = class
  public
    /// <summary>Tabellen aus CREATE TABLE, ALTER TABLE … ADD und CREATE VIEW (…) in AScript, in Reihenfolge des
    /// ersten Auftretens; gleicher Name später im Skript ersetzt die Tabelle, ALTER TABLE ergänzt sie. Nie eine
    /// Ausnahme; Unverstandenes entfällt.</summary>
    class function Parse(const AScript: string): TArray<TSqlTable>; static;
  end;

  /// <summary>Sterne der ersten SELECT-Liste einer Anweisung über ein Schema.</summary>
  TSqlSchemaSelect = class
  public
    /// <summary>Spalten der ersten SELECT-Liste von ASql, wenn sie einen Stern enthält: Sterne werden zu den
    /// Spalten der Tabellen aus FROM (mit Tabelle und Typ), die übrigen Einträge zu den Namen aus AItemNames.
    /// False ohne Stern oder ohne Schema (dann gilt die gewöhnliche Zerlegung).</summary>
    class function Columns(const ASql: string; const ASchema: ISqlSchema; const AItemNames: TSqlItemNamesFunc;
      out AColumns: TArray<TSqlSchemaColumn>): Boolean; static;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Common.Localization.Texts;

{$SCOPEDENUMS ON}

type
  TTokenKind = (Word, Quoted, Text, Number, Symbol);
  /// <summary>Texte der Unit in beiden Sprachen.</summary>
  TSchemaText = (ColumnOf, ColumnOfWithType);

{$SCOPEDENUMS OFF}

const
  cTexts: array[TSchemaText] of TDpccText = (
    (De: 'Spalte von %s'; En: 'Column of %s'),
    (De: 'Spalte von %s: %s'; En: 'Column of %s: %s'));
  /// <summary>So viele Token darf CREATE … vor TABLE bzw. VIEW haben (OR REPLACE, GLOBAL TEMPORARY, DEFINER=…).
  /// </summary>
  cMaxCreateHead = 16;

type
  TToken = record
    Kind: TTokenKind;
    /// <summary>Wort, Zahl oder Zeichen; Bezeichner ohne Anführung; Zeichenkette mit Anführung.</summary>
    Text: string;
    /// <summary>Position im Text (1-basiert) und dahinter.</summary>
    Start: Integer;
    Stop: Integer;
    function IsWord(const AText: string): Boolean;
    function IsWordIn(const ATexts: array of string): Boolean;
    function IsSymbol(AChar: Char): Boolean;
    /// <summary>Bezeichner: Wort oder in Anführung.</summary>
    function IsName: Boolean;
  end;

  TTokens = TArray<TToken>;

  /// <summary>Eintrag der SELECT-Liste als Bereich der Token (Stop exklusiv).</summary>
  TItemRange = record
    First: Integer;
    Stop: Integer;
  end;

  /// <summary>Quelle aus FROM bzw. JOIN; Table '' bei Unterabfrage und Tabellenfunktion.</summary>
  TSqlSource = record
    Table: string;
    Alias: string;
  end;

  /// <summary>Liest Tabellen aus den Token eines Skripts.</summary>
  TScriptReader = class
  private
    FTokens: TTokens;
    FIndex: Integer;
    FTables: TArray<TSqlTable>;
    FCount: Integer;
    /// <summary>Großgeschriebener Name → Position in FTables.</summary>
    FPositions: TDictionary<string, Integer>;
    function Token(AIndex: Integer): TToken;
    function Current: TToken;
    function SkipWords(const AWords: array of string): Boolean;
    function ReadName(out AName: string): Boolean;
    function AtStatementEnd: Boolean;
    function IsConstraintAt(AIndex: Integer): Boolean;
    function IsTypeEnd(AIndex: Integer): Boolean;
    function TypeText(AFrom, AStop: Integer): string;
    function ReadColumn(out AColumn: TSqlColumn): Boolean;
    function SkipToItemEnd: Boolean;
    procedure SkipToClauseEnd;
    function ReadColumnList(out AColumns: TArray<TSqlColumn>): Boolean;
    function ReadNameList(out AColumns: TArray<TSqlColumn>): Boolean;
    function ReadAddition(var AColumns: TArray<TSqlColumn>): Boolean;
    function IsColumnStart: Boolean;
    procedure AddTable(const ATable: TSqlTable);
    procedure AddColumns(const AName: string; const AColumns: TArray<TSqlColumn>);
    procedure ReadCreate;
    procedure ReadCreateTable;
    procedure ReadCreateView;
    procedure ReadAlter;
  public
    constructor Create(const AScript: string);
    destructor Destroy; override;
    function Read: TArray<TSqlTable>;
  end;

{ Token }

function TToken.IsWord(const AText: string): Boolean;
begin
  Result := (Kind = TTokenKind.Word) and SameText(Text, AText);
end;

function TToken.IsWordIn(const ATexts: array of string): Boolean;
begin
  Result := (Kind = TTokenKind.Word) and (IndexText(Text, ATexts) >= 0);
end;

function TToken.IsSymbol(AChar: Char): Boolean;
begin
  Result := (Kind = TTokenKind.Symbol) and (Text = AChar);
end;

function TToken.IsName: Boolean;
begin
  Result := (Kind in [TTokenKind.Word, TTokenKind.Quoted]) and (Text <> '');
end;

function IsWordStart(AC: Char): Boolean;
begin
  Result := CharInSet(AC, ['A'..'Z', 'a'..'z', '_', '@', '#']) or (Ord(AC) > 127);
end;

function IsWordChar(AC: Char): Boolean;
begin
  Result := IsWordStart(AC) or CharInSet(AC, ['0'..'9', '$']);
end;

/// <summary>Position hinter dem schließenden AClose ab AFrom; mit ADoubled zählt ein verdoppeltes AClose als
/// Zeichen. Length + 1, wenn keins folgt.</summary>
function ClosingAfter(const AText: string; AFrom: Integer; AClose: Char; ADoubled: Boolean): Integer;
begin
  Result := AFrom;
  while Result <= Length(AText) do
  begin
    if AText[Result] = AClose then
    begin
      if ADoubled and (Result < Length(AText)) and (AText[Result + 1] = AClose) then
      begin
        Inc(Result, 2);
        Continue;
      end;
      Exit(Result + 1);
    end;
    Inc(Result);
  end;
  Result := Length(AText) + 1;
end;

/// <summary>Länge der Marke $tag$ an AIndex samt beider $ (PostgreSQL); 0, wenn dort keine steht.</summary>
function DollarTagLength(const AText: string; AIndex: Integer): Integer;
var
  mEnd: Integer;
begin
  Result := 0;
  if AText[AIndex] <> '$' then
  begin
    Exit;
  end;
  mEnd := AIndex + 1;
  while (mEnd <= Length(AText)) and CharInSet(AText[mEnd], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
  begin
    Inc(mEnd);
  end;
  if (mEnd <= Length(AText)) and (AText[mEnd] = '$') then
  begin
    Result := mEnd - AIndex + 1;
  end;
end;

/// <summary>Überspringt Leerraum oder einen Kommentar (-- bzw. /* */) an AIndex; False, wenn dort keiner beginnt.
/// </summary>
function SkipIgnored(const AText: string; var AIndex: Integer): Boolean;
begin
  Result := True;
  if AText[AIndex] <= ' ' then
  begin
    Inc(AIndex);
  end
  else if (AText[AIndex] = '-') and (AIndex < Length(AText)) and (AText[AIndex + 1] = '-') then
  begin
    while (AIndex <= Length(AText)) and not CharInSet(AText[AIndex], [#10, #13]) do
    begin
      Inc(AIndex);
    end;
  end
  else if (AText[AIndex] = '/') and (AIndex < Length(AText)) and (AText[AIndex + 1] = '*') then
  begin
    AIndex := PosEx('*/', AText, AIndex + 2);
    if AIndex = 0 then
    begin
      AIndex := Length(AText) + 1;
    end
    else
    begin
      Inc(AIndex, 2);
    end;
  end
  else
  begin
    Result := False;
  end;
end;

/// <summary>Bezeichner in "…", […] oder `…` an AIndex; verdoppeltes " bzw. ` zählt als Zeichen.</summary>
function ReadQuotedName(const AText: string; var AIndex: Integer): string;
var
  mStart: Integer;
  mClose: Char;
begin
  mStart := AIndex;
  mClose := AText[mStart];
  if mClose = '[' then
  begin
    mClose := ']';
  end;
  AIndex := ClosingAfter(AText, mStart + 1, mClose, mClose <> ']');
  Result := Copy(AText, mStart + 1, AIndex - mStart - 2);
  if mClose <> ']' then
  begin
    Result := StringReplace(Result, mClose + mClose, mClose, [rfReplaceAll]);
  end;
end;

/// <summary>Liest das Token an AIndex; AIndex steht danach hinter ihm.</summary>
function ReadToken(const AText: string; var AIndex: Integer): TToken;
var
  mStart, mTag: Integer;
begin
  mStart := AIndex;
  Result := Default(TToken);
  Result.Start := mStart;
  mTag := DollarTagLength(AText, mStart);
  if AText[mStart] = '''' then
  begin
    AIndex := ClosingAfter(AText, mStart + 1, '''', True);
    Result.Kind := TTokenKind.Text;
    Result.Text := Copy(AText, mStart, AIndex - mStart);
  end
  else if CharInSet(AText[mStart], ['"', '[', '`']) then
  begin
    Result.Kind := TTokenKind.Quoted;
    Result.Text := ReadQuotedName(AText, AIndex);
  end
  else if mTag > 0 then
  begin
    // $$ … $$ bzw. $body$ … $body$: Rumpf als Zeichenkette.
    AIndex := PosEx(Copy(AText, mStart, mTag), AText, mStart + mTag);
    if AIndex = 0 then
    begin
      AIndex := Length(AText) + 1;
    end
    else
    begin
      Inc(AIndex, mTag);
    end;
    Result.Kind := TTokenKind.Text;
    Result.Text := Copy(AText, mStart, AIndex - mStart);
  end
  else if IsWordStart(AText[mStart]) then
  begin
    AIndex := mStart + 1;
    while (AIndex <= Length(AText)) and IsWordChar(AText[AIndex]) do
    begin
      Inc(AIndex);
    end;
    Result.Kind := TTokenKind.Word;
    Result.Text := Copy(AText, mStart, AIndex - mStart);
  end
  else if CharInSet(AText[mStart], ['0'..'9']) then
  begin
    AIndex := mStart + 1;
    while (AIndex <= Length(AText)) and CharInSet(AText[AIndex], ['0'..'9', '.']) do
    begin
      Inc(AIndex);
    end;
    Result.Kind := TTokenKind.Number;
    Result.Text := Copy(AText, mStart, AIndex - mStart);
  end
  else
  begin
    AIndex := mStart + 1;
    Result.Kind := TTokenKind.Symbol;
    Result.Text := AText[mStart];
  end;
  Result.Stop := AIndex;
end;

/// <summary>Zerlegt SQL in Wörter, Bezeichner, Zeichenketten, Zahlen und Zeichen; Kommentare entfallen.</summary>
function Tokenize(const AText: string): TTokens;
var
  mIndex, mCount: Integer;
begin
  SetLength(Result, 64);
  mCount := 0;
  mIndex := 1;
  while mIndex <= Length(AText) do
  begin
    if not SkipIgnored(AText, mIndex) then
    begin
      if mCount = Length(Result) then
      begin
        SetLength(Result, mCount * 2);
      end;
      Result[mCount] := ReadToken(AText, mIndex);
      Inc(mCount);
    end;
  end;
  SetLength(Result, mCount);
end;

/// <summary>Wörter, die in FROM keine Aliasnamen sind.</summary>
function IsSourceKeyword(const AToken: TToken): Boolean;
begin
  Result := AToken.IsWordIn(['where', 'group', 'order', 'having', 'union', 'intersect', 'except', 'minus', 'limit',
    'offset', 'fetch', 'for', 'window', 'plan', 'rows', 'returning', 'into', 'start', 'connect', 'qualify', 'join',
    'inner', 'left', 'right', 'full', 'outer', 'cross', 'natural', 'straight_join', 'on', 'using', 'apply', 'with',
    'pivot', 'unpivot', 'tablesample', 'partition', 'lock', 'set', 'values']);
end;

/// <summary>Wörter, die den FROM-Teil beenden.</summary>
function IsFromEnd(const AToken: TToken): Boolean;
begin
  Result := AToken.IsWordIn(['where', 'group', 'order', 'having', 'union', 'intersect', 'except', 'minus', 'limit',
    'offset', 'fetch', 'for', 'window', 'plan', 'rows', 'returning', 'into', 'start', 'connect', 'qualify']);
end;

{ TSqlColumn }

class function TSqlColumn.Create(const AName, ATypeText: string): TSqlColumn;
begin
  Result.Name := AName;
  Result.TypeText := ATypeText;
end;

{ TSqlTable }

function TSqlTable.IndexOf(const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(Columns) do
  begin
    if AnsiSameText(Columns[mIndex].Name, AName) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

{ TSqlSchemaColumn }

class function TSqlSchemaColumn.Describe(const ATable, ATypeText: string): string;
begin
  if ATypeText = '' then
  begin
    Result := cTexts[TSchemaText.ColumnOf].Fmt([ATable]);
  end
  else
  begin
    Result := cTexts[TSchemaText.ColumnOfWithType].Fmt([ATable, ATypeText]);
  end;
end;

{ TSqlSchema }

/// <summary>"dbo.KUNDE" → "KUNDE".</summary>
function BareName(const AName: string): string;
begin
  Result := Copy(AName, LastDelimiter('.', AName) + 1, MaxInt);
end;

constructor TSqlSchema.Create(const ATables: TArray<TSqlTable>);
var
  mTable, mKnown: TSqlTable;
  mColumn: TSqlColumn;
  mKey: string;
begin
  inherited Create;
  FTables := TDictionary<string, TSqlTable>.Create;
  for mTable in ATables do
  begin
    mKey := AnsiUpperCase(mTable.Name);
    if mTable.Additions and FTables.TryGetValue(mKey, mKnown) then
    begin
      for mColumn in mTable.Columns do
      begin
        if mKnown.IndexOf(mColumn.Name) < 0 then
        begin
          mKnown.Columns := mKnown.Columns + [mColumn];
        end;
      end;
    end
    else
    begin
      mKnown := mTable;
    end;
    mKnown.Additions := False;
    FTables.AddOrSetValue(mKey, mKnown);
  end;
end;

destructor TSqlSchema.Destroy;
begin
  FTables.Free;
  inherited Destroy;
end;

function TSqlSchema.TableCount: Integer;
begin
  Result := FTables.Count;
end;

function TSqlSchema.TryTable(const AName: string; out ATable: TSqlTable): Boolean;
begin
  Result := FTables.TryGetValue(AnsiUpperCase(BareName(AName)), ATable);
end;

function TSqlSchema.ColumnType(const ATable, AColumn: string; out ATypeText: string): Boolean;
var
  mTable: TSqlTable;
  mIndex: Integer;
begin
  ATypeText := '';
  mIndex := -1;
  if TryTable(ATable, mTable) then
  begin
    mIndex := mTable.IndexOf(AColumn);
  end;
  Result := mIndex >= 0;
  if Result then
  begin
    ATypeText := mTable.Columns[mIndex].TypeText;
  end;
end;

{ TScriptReader }

constructor TScriptReader.Create(const AScript: string);
begin
  inherited Create;
  FTokens := Tokenize(AScript);
  FPositions := TDictionary<string, Integer>.Create;
end;

destructor TScriptReader.Destroy;
begin
  FPositions.Free;
  inherited Destroy;
end;

function TScriptReader.Token(AIndex: Integer): TToken;
begin
  if (AIndex >= 0) and (AIndex <= High(FTokens)) then
  begin
    Exit(FTokens[AIndex]);
  end;
  // Hinter dem Ende: ein leeres Zeichen, das auf nichts passt.
  Result := Default(TToken);
  Result.Kind := TTokenKind.Symbol;
end;

function TScriptReader.Current: TToken;
begin
  Result := Token(FIndex);
end;

/// <summary>Überspringt AWords, wenn sie genau so an FIndex stehen.</summary>
function TScriptReader.SkipWords(const AWords: array of string): Boolean;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(AWords) do
  begin
    if not Token(FIndex + mIndex).IsWord(AWords[mIndex]) then
    begin
      Exit(False);
    end;
  end;
  Inc(FIndex, Length(AWords));
  Result := True;
end;

/// <summary>"name", "schema.name" oder "db.schema.name" an FIndex: der letzte Teil; FIndex steht dahinter.</summary>
function TScriptReader.ReadName(out AName: string): Boolean;
begin
  AName := '';
  while Current.IsName do
  begin
    AName := Current.Text;
    Inc(FIndex);
    if not (Current.IsSymbol('.') and Token(FIndex + 1).IsName) then
    begin
      Break;
    end;
    Inc(FIndex);
  end;
  Result := AName <> '';
end;

/// <summary>Ende einer Anweisung, auch ohne Semikolon: ";", "^" (Firebird, SET TERM), GO oder der Anfang der
/// nächsten Anweisung.</summary>
function TScriptReader.AtStatementEnd: Boolean;
begin
  Result := Current.IsSymbol(';') or Current.IsSymbol('^') or
    Current.IsWordIn(['go', 'create', 'recreate', 'commit', 'grant', 'revoke', 'insert', 'exec', 'execute']) or
    (Current.IsWordIn(['alter', 'drop']) and Token(FIndex + 1).IsWordIn(['table', 'view', 'procedure', 'function',
    'trigger', 'sequence', 'generator', 'domain', 'database', 'schema', 'package', 'type', 'user', 'role']));
end;

/// <summary>Beginnt an AIndex ein Eintrag von CREATE TABLE (…) bzw. ADD, der keine Spalte ist (Tabellen-Constraint,
/// Index, Partition)? KEY, INDEX, EXCLUDE, PERIOD und PARTITION nur in ihrer Form als Constraint, damit Spalten
/// dieses Namens (in PostgreSQL erlaubt) Spalten bleiben.</summary>
function TScriptReader.IsConstraintAt(AIndex: Integer): Boolean;
var
  mToken, mNext: TToken;
begin
  mToken := Token(AIndex);
  mNext := Token(AIndex + 1);
  if mToken.IsWordIn(['key', 'index']) then
  begin
    // MySQL: KEY (a), KEY idx (a), KEY idx USING BTREE (a); SQL Server: INDEX ix (a). Aber: key VARCHAR(50).
    Exit(mNext.IsSymbol('(') or mNext.IsWord('using') or (mNext.IsName and (Token(AIndex + 2).IsWord('using') or
      (Token(AIndex + 2).IsSymbol('(') and Token(AIndex + 3).IsName))));
  end;
  if mToken.IsWord('exclude') then
  begin
    Exit(mNext.IsWord('using') or mNext.IsSymbol('('));
  end;
  if mToken.IsWord('period') then
  begin
    Exit(mNext.IsWord('for'));
  end;
  if mToken.IsWord('partition') then
  begin
    Exit(mNext.IsSymbol('('));
  end;
  Result := mToken.IsWordIn(['constraint', 'primary', 'foreign', 'unique', 'check', 'fulltext', 'spatial', 'like']);
end;

/// <summary>Beendet das Token an AIndex den Typ einer Spalte (NOT NULL, DEFAULT, PRIMARY KEY, COLLATE …)?
/// WITH bzw. WITHOUT TIME ZONE und WITH LOCAL TIME ZONE gehören zum Typ.</summary>
function TScriptReader.IsTypeEnd(AIndex: Integer): Boolean;
var
  mToken, mNext: TToken;
begin
  mToken := Token(AIndex);
  mNext := Token(AIndex + 1);
  if mToken.IsWordIn(['with', 'without']) then
  begin
    Exit(not mNext.IsWordIn(['time', 'local']));
  end;
  if mToken.IsWord('character') then
  begin
    // Firebird, MySQL: VARCHAR(40) CHARACTER SET UTF8; CHARACTER VARYING ist ein Typ.
    Exit(mNext.IsWord('set'));
  end;
  Result := mToken.IsWordIn(['not', 'null', 'default', 'primary', 'references', 'unique', 'check', 'constraint',
    'collate', 'generated', 'identity', 'auto_increment', 'autoincrement', 'comment', 'computed', 'as', 'on',
    'encrypted', 'sparse', 'rowguidcol', 'filestream', 'masked', 'after', 'first', 'invisible', 'visible', 'storage',
    'column_format', 'enable', 'disable', 'charset', 'compress', 'hidden', 'key', 'foreign', 'using']);
end;

/// <summary>Token AFrom bis vor AStop als Typtext: Wörter mit einem Leerzeichen dazwischen, Klammern und Kommas
/// ohne ("NUMERIC ( 18 , 2 )" → "NUMERIC(18,2)").</summary>
function TScriptReader.TypeText(AFrom, AStop: Integer): string;

  function IsWordish(const AToken: TToken): Boolean;
  begin
    Result := (AToken.Kind in [TTokenKind.Word, TTokenKind.Text, TTokenKind.Number]) or
      ((AToken.Kind = TTokenKind.Quoted) and (AToken.Text <> ''));
  end;

var
  mIndex: Integer;
  mPiece: string;
begin
  Result := '';
  for mIndex := AFrom to AStop - 1 do
  begin
    mPiece := FTokens[mIndex].Text;
    if (FTokens[mIndex].Kind = TTokenKind.Quoted) and (mPiece = '') then
    begin
      // PostgreSQL: INT[] (das Tokenisieren hält "[]" für einen leeren Bezeichner).
      mPiece := '[]';
    end;
    // Leerzeichen vor einem Wort hinter einem Wort oder ")": "INT(11) UNSIGNED", "TIMESTAMP(3) WITH TIME ZONE".
    if (mIndex > AFrom) and IsWordish(FTokens[mIndex]) and (IsWordish(FTokens[mIndex - 1]) or
      FTokens[mIndex - 1].IsSymbol(')')) then
    begin
      Result := Result + ' ';
    end;
    Result := Result + mPiece;
  end;
end;

/// <summary>Spalte "name typ …" an FIndex: Name und Typtext bis zum ersten Zusatz (NOT NULL, DEFAULT …) bzw. bis
/// "," oder ")" des Eintrags. False bei Tabellen-Constraints und anderem, das keine Spalte ist. FIndex steht danach
/// im Eintrag.</summary>
function TScriptReader.ReadColumn(out AColumn: TSqlColumn): Boolean;
var
  mDepth, mStart: Integer;
begin
  AColumn := Default(TSqlColumn);
  Result := Current.IsName and not IsConstraintAt(FIndex);
  if not Result then
  begin
    Exit;
  end;
  AColumn.Name := Current.Text;
  Inc(FIndex);
  mStart := FIndex;
  mDepth := 0;
  while (FIndex <= High(FTokens)) and not Current.IsSymbol(';') do
  begin
    if (mDepth = 0) and (Current.IsSymbol(',') or Current.IsSymbol(')') or IsTypeEnd(FIndex) or AtStatementEnd) then
    begin
      Break;
    end;
    if Current.IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if Current.IsSymbol(')') then
    begin
      Dec(mDepth);
    end;
    Inc(FIndex);
  end;
  AColumn.TypeText := TypeText(mStart, FIndex);
end;

/// <summary>Bis vor "," bzw. ")" des Eintrags (Tiefe 0); False bei ";" oder am Ende des Skripts.</summary>
function TScriptReader.SkipToItemEnd: Boolean;
var
  mDepth: Integer;
begin
  mDepth := 0;
  while FIndex <= High(FTokens) do
  begin
    if Current.IsSymbol(';') then
    begin
      Exit(False);
    end;
    if (mDepth = 0) and (Current.IsSymbol(',') or Current.IsSymbol(')')) then
    begin
      Exit(True);
    end;
    if Current.IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if Current.IsSymbol(')') then
    begin
      Dec(mDepth);
    end;
    Inc(FIndex);
  end;
  Result := False;
end;

/// <summary>Bis vor das "," der nächsten Klausel von ALTER TABLE bzw. bis zum Ende der Anweisung.</summary>
procedure TScriptReader.SkipToClauseEnd;
var
  mDepth: Integer;
begin
  mDepth := 0;
  while (FIndex <= High(FTokens)) and not Current.IsSymbol(';') do
  begin
    if (mDepth <= 0) and (Current.IsSymbol(',') or AtStatementEnd) then
    begin
      Break;
    end;
    if Current.IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if Current.IsSymbol(')') then
    begin
      Dec(mDepth);
    end;
    Inc(FIndex);
  end;
end;

/// <summary>Spalten der Liste "(spalte typ …, constraint …)" an FIndex; FIndex steht dahinter. False bei ";" vor
/// der schließenden Klammer oder am Ende (kaputtes Skript): Dann gilt die Liste nicht.</summary>
function TScriptReader.ReadColumnList(out AColumns: TArray<TSqlColumn>): Boolean;
var
  mColumn: TSqlColumn;
begin
  AColumns := nil;
  Inc(FIndex);
  while FIndex <= High(FTokens) do
  begin
    if Current.IsSymbol(')') then
    begin
      Inc(FIndex);
      Exit(True);
    end;
    if Current.IsSymbol(',') then
    begin
      Inc(FIndex);
      Continue;
    end;
    if ReadColumn(mColumn) then
    begin
      AColumns := AColumns + [mColumn];
    end;
    // Rest des Eintrags: Zusätze der Spalte bzw. der ganze Constraint.
    if not SkipToItemEnd then
    begin
      Exit(False);
    end;
  end;
  Result := False;
end;

/// <summary>"(name, name, …)" an FIndex: Spalten ohne Typ; False bei anderem Inhalt.</summary>
function TScriptReader.ReadNameList(out AColumns: TArray<TSqlColumn>): Boolean;
begin
  AColumns := nil;
  Inc(FIndex);
  while Current.IsName do
  begin
    AColumns := AColumns + [TSqlColumn.Create(Current.Text, '')];
    Inc(FIndex);
    if Current.IsSymbol(')') then
    begin
      Inc(FIndex);
      Exit(True);
    end;
    if not Current.IsSymbol(',') then
    begin
      Exit(False);
    end;
    Inc(FIndex);
  end;
  Result := False;
end;

/// <summary>Was hinter ADD steht: [COLUMN] [IF NOT EXISTS] spalte typ bzw. (spalte typ, …); Constraints und
/// Partitionen nicht. True, wenn eine einzelne Spalte gelesen ist (SQL Server: weitere ohne ADD dürfen folgen).
/// </summary>
function TScriptReader.ReadAddition(var AColumns: TArray<TSqlColumn>): Boolean;
var
  mList: TArray<TSqlColumn>;
  mColumn: TSqlColumn;
begin
  Result := False;
  if IsConstraintAt(FIndex) then
  begin
    Exit;
  end;
  SkipWords(['column']);
  SkipWords(['if', 'not', 'exists']);
  if Current.IsSymbol('(') then
  begin
    // Oracle, MySQL: ADD (spalte typ, …)
    if ReadColumnList(mList) then
    begin
      AColumns := AColumns + mList;
    end;
    Exit;
  end;
  Result := ReadColumn(mColumn);
  if Result then
  begin
    AColumns := AColumns + [mColumn];
  end;
end;

/// <summary>Klausel ohne ADD, die nach einer ADD-Spalte eine weitere Spalte ist (SQL Server: ADD a INT, b INT)?
/// </summary>
function TScriptReader.IsColumnStart: Boolean;
begin
  Result := Current.IsName and Token(FIndex + 1).IsName and not IsConstraintAt(FIndex) and
    not Current.IsWordIn(['add', 'drop', 'alter', 'modify', 'change', 'rename', 'set', 'reset', 'with', 'nocheck',
    'enable', 'disable', 'default', 'owner', 'inherit', 'no', 'validate', 'attach', 'detach', 'cluster', 'replica',
    'switch', 'rebuild', 'lock', 'algorithm', 'engine', 'convert', 'order', 'force']);
end;

procedure TScriptReader.AddTable(const ATable: TSqlTable);
var
  mKey: string;
  mIndex: Integer;
begin
  mKey := AnsiUpperCase(ATable.Name);
  if FPositions.TryGetValue(mKey, mIndex) then
  begin
    FTables[mIndex] := ATable;
    Exit;
  end;
  if FCount = Length(FTables) then
  begin
    SetLength(FTables, 16 + FCount * 2);
  end;
  FTables[FCount] := ATable;
  FPositions.Add(mKey, FCount);
  Inc(FCount);
end;

/// <summary>Spalten aus ALTER TABLE … ADD: an die Tabelle aus diesem Skript, sonst als Ergänzung einer Tabelle
/// aus einer früheren Datei.</summary>
procedure TScriptReader.AddColumns(const AName: string; const AColumns: TArray<TSqlColumn>);
var
  mIndex: Integer;
  mColumn: TSqlColumn;
  mTable: TSqlTable;
begin
  if FPositions.TryGetValue(AnsiUpperCase(AName), mIndex) then
  begin
    for mColumn in AColumns do
    begin
      if FTables[mIndex].IndexOf(mColumn.Name) < 0 then
      begin
        FTables[mIndex].Columns := FTables[mIndex].Columns + [mColumn];
      end;
    end;
    Exit;
  end;
  mTable := Default(TSqlTable);
  mTable.Name := AName;
  mTable.Columns := AColumns;
  mTable.Additions := True;
  AddTable(mTable);
end;

procedure TScriptReader.ReadCreate;
var
  mSteps: Integer;
begin
  Inc(FIndex);
  // Zusätze vor TABLE bzw. VIEW: OR REPLACE, OR ALTER, GLOBAL TEMPORARY, ALGORITHM=…, DEFINER=… Andere Objekte
  // (Prozeduren, Indizes, Domänen …) enden hier.
  mSteps := 0;
  while (FIndex <= High(FTokens)) and (mSteps < cMaxCreateHead) and not Current.IsWordIn(['table', 'view']) and
    not Current.IsSymbol('(') and not Current.IsSymbol(';') and not Current.IsWordIn(['procedure', 'function',
    'trigger', 'index', 'sequence', 'generator', 'domain', 'exception', 'package', 'type', 'database', 'schema',
    'role', 'user', 'unique', 'clustered', 'nonclustered', 'bitmap', 'event', 'synonym', 'as', 'select', 'begin',
    'extension', 'policy', 'rule']) do
  begin
    Inc(FIndex);
    Inc(mSteps);
  end;
  if Current.IsWord('table') then
  begin
    ReadCreateTable;
  end
  else if Current.IsWord('view') then
  begin
    ReadCreateView;
  end;
end;

procedure TScriptReader.ReadCreateTable;
var
  mTable: TSqlTable;
begin
  Inc(FIndex);
  SkipWords(['if', 'not', 'exists']);
  mTable := Default(TSqlTable);
  if not ReadName(mTable.Name) then
  begin
    Exit;
  end;
  // Firebird: EXTERNAL [FILE] 'datei' vor der Spaltenliste.
  if Current.IsWord('external') then
  begin
    Inc(FIndex);
    SkipWords(['file']);
    if Current.Kind = TTokenKind.Text then
    begin
      Inc(FIndex);
    end;
  end;
  // Ohne Spaltenliste (CREATE TABLE … AS SELECT, OF typ, PARTITION OF) keine Tabelle.
  if Current.IsSymbol('(') and ReadColumnList(mTable.Columns) then
  begin
    AddTable(mTable);
  end;
end;

procedure TScriptReader.ReadCreateView;
var
  mTable: TSqlTable;
begin
  Inc(FIndex);
  SkipWords(['if', 'not', 'exists']);
  mTable := Default(TSqlTable);
  // Nur mit ausdrücklicher Spaltenliste: Spalten aus der Abfrage selbst errät dpcc nicht.
  if ReadName(mTable.Name) and Current.IsSymbol('(') and ReadNameList(mTable.Columns) then
  begin
    AddTable(mTable);
  end;
end;

procedure TScriptReader.ReadAlter;
var
  mName: string;
  mColumns: TArray<TSqlColumn>;
  mColumn: TSqlColumn;
  mAdding: Boolean;
begin
  Inc(FIndex);
  if not Current.IsWord('table') then
  begin
    Exit;
  end;
  Inc(FIndex);
  SkipWords(['if', 'exists']);
  SkipWords(['only']);
  if not ReadName(mName) then
  begin
    Exit;
  end;
  mColumns := nil;
  mAdding := False;
  // Klauseln mit "," dazwischen bis zum Ende der Anweisung; nur ADD bringt Spalten.
  while (FIndex <= High(FTokens)) and not AtStatementEnd do
  begin
    if Current.IsWord('add') then
    begin
      Inc(FIndex);
      mAdding := ReadAddition(mColumns);
    end
    else if mAdding and IsColumnStart then
    begin
      mAdding := ReadColumn(mColumn);
      if mAdding then
      begin
        mColumns := mColumns + [mColumn];
      end;
    end
    else
    begin
      mAdding := False;
    end;
    SkipToClauseEnd;
    if Current.IsSymbol(',') then
    begin
      Inc(FIndex);
    end;
  end;
  if mColumns <> nil then
  begin
    AddColumns(mName, mColumns);
  end;
end;

function TScriptReader.Read: TArray<TSqlTable>;
begin
  FIndex := 0;
  while FIndex <= High(FTokens) do
  begin
    if Current.IsWordIn(['create', 'recreate']) then
    begin
      ReadCreate;
    end
    else if Current.IsWord('alter') then
    begin
      ReadAlter;
    end
    else
    begin
      Inc(FIndex);
    end;
  end;
  Result := Copy(FTables, 0, FCount);
end;

{ TSqlSchemaScript }

class function TSqlSchemaScript.Parse(const AScript: string): TArray<TSqlTable>;
var
  mReader: TScriptReader;
begin
  Result := nil;
  try
    mReader := TScriptReader.Create(AScript);
    try
      Result := mReader.Read;
    finally
      mReader.Free;
    end;
  except
    // Unverstandenes ist nie ein Fehler: dann eben keine Tabellen aus dieser Datei.
    on Exception do
      Result := nil;
  end;
end;

{ TSqlSchemaSelect }

function TokenAt(const ATokens: TTokens; AIndex: Integer): TToken;
begin
  if (AIndex >= 0) and (AIndex <= High(ATokens)) then
  begin
    Exit(ATokens[AIndex]);
  end;
  Result := Default(TToken);
  Result.Kind := TTokenKind.Symbol;
end;

procedure AddRange(var AItems: TArray<TItemRange>; AFirst, AStop: Integer);
var
  mItem: TItemRange;
begin
  if AStop > AFirst then
  begin
    mItem.First := AFirst;
    mItem.Stop := AStop;
    AItems := AItems + [mItem];
  end;
end;

/// <summary>Einträge der ersten SELECT-Liste wie TDataFieldNames.SelectColumns: hinter SELECT und DISTINCT, ALL,
/// UNIQUE, TOP n, FIRST n, SKIP n bis FROM, INTO oder ";" auf Tiefe 0. AEnd: Token hinter der Liste.</summary>
function SelectItems(const ATokens: TTokens; out AEnd: Integer): TArray<TItemRange>;
var
  mIndex, mDepth, mFirst: Integer;
begin
  Result := nil;
  mIndex := 0;
  while (mIndex <= High(ATokens)) and not ATokens[mIndex].IsWord('select') do
  begin
    Inc(mIndex);
  end;
  Inc(mIndex);
  while mIndex <= High(ATokens) do
  begin
    if ATokens[mIndex].IsWordIn(['distinct', 'all', 'unique']) then
    begin
      Inc(mIndex);
    end
    else if ATokens[mIndex].IsWordIn(['top', 'first', 'skip']) and
      (TokenAt(ATokens, mIndex + 1).Kind = TTokenKind.Number) then
    begin
      Inc(mIndex, 2);
    end
    else
    begin
      Break;
    end;
  end;
  mDepth := 0;
  mFirst := mIndex;
  while (mIndex <= High(ATokens)) and ((mDepth <> 0) or not (ATokens[mIndex].IsWordIn(['from', 'into']) or
    ATokens[mIndex].IsSymbol(';'))) do
  begin
    if (mDepth = 0) and ATokens[mIndex].IsSymbol(',') then
    begin
      AddRange(Result, mFirst, mIndex);
      mFirst := mIndex + 1;
    end
    else if ATokens[mIndex].IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol(')') then
    begin
      Dec(mDepth);
    end;
    Inc(mIndex);
  end;
  AddRange(Result, mFirst, mIndex);
  AEnd := mIndex;
end;

/// <summary>Ist der Eintrag "*" oder "q.*"? AQualifier: q bzw. '' ohne.</summary>
function IsStarItem(const ATokens: TTokens; const AItem: TItemRange; out AQualifier: string): Boolean;
var
  mLast: Integer;
begin
  AQualifier := '';
  mLast := AItem.Stop - 1;
  Result := ATokens[mLast].IsSymbol('*');
  if Result and (mLast > AItem.First) then
  begin
    Result := ATokens[mLast - 1].IsSymbol('.') and (mLast - 2 >= AItem.First) and ATokens[mLast - 2].IsName;
    if Result then
    begin
      AQualifier := ATokens[mLast - 2].Text;
    end;
  end;
end;

/// <summary>Position hinter der Klammer, die an AIndex öffnet.</summary>
function AfterParens(const ATokens: TTokens; AIndex: Integer): Integer;
var
  mDepth: Integer;
begin
  mDepth := 0;
  Result := AIndex;
  while Result <= High(ATokens) do
  begin
    if ATokens[Result].IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if ATokens[Result].IsSymbol(')') then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Exit(Result + 1);
      end;
    end;
    Inc(Result);
  end;
end;

/// <summary>Quelle an AIndex: [schema.]tabelle bzw. (Unterabfrage) oder funktion(…), dahinter [AS] alias.</summary>
function ReadSource(const ATokens: TTokens; var AIndex: Integer): TSqlSource;
begin
  Result := Default(TSqlSource);
  while TokenAt(ATokens, AIndex).IsWordIn(['lateral', 'only']) do
  begin
    Inc(AIndex);
  end;
  if TokenAt(ATokens, AIndex).IsSymbol('(') then
  begin
    // Unterabfrage: im Schema unbekannt.
    AIndex := AfterParens(ATokens, AIndex);
  end
  else
  begin
    while TokenAt(ATokens, AIndex).IsName do
    begin
      Result.Table := TokenAt(ATokens, AIndex).Text;
      Inc(AIndex);
      if not (TokenAt(ATokens, AIndex).IsSymbol('.') and TokenAt(ATokens, AIndex + 1).IsName) then
      begin
        Break;
      end;
      Inc(AIndex);
    end;
    if (Result.Table <> '') and TokenAt(ATokens, AIndex).IsSymbol('(') then
    begin
      // Tabellenfunktion bzw. gespeicherte Prozedur: unbekannt.
      Result.Table := '';
      AIndex := AfterParens(ATokens, AIndex);
    end;
  end;
  if TokenAt(ATokens, AIndex).IsWord('as') then
  begin
    Inc(AIndex);
  end;
  if TokenAt(ATokens, AIndex).IsName and not IsSourceKeyword(TokenAt(ATokens, AIndex)) then
  begin
    Result.Alias := TokenAt(ATokens, AIndex).Text;
    Inc(AIndex);
  end;
end;

/// <summary>Bis zur nächsten Quelle: True hinter "," bzw. JOIN oder APPLY auf Tiefe 0; False am Ende des
/// FROM-Teils (WHERE, GROUP …, ";" oder die schließende Klammer einer Hülle).</summary>
function NextSource(const ATokens: TTokens; var AIndex: Integer): Boolean;
var
  mDepth: Integer;
  mToken: TToken;
begin
  mDepth := 0;
  while AIndex <= High(ATokens) do
  begin
    mToken := ATokens[AIndex];
    if mToken.IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if mToken.IsSymbol(')') then
    begin
      Dec(mDepth);
      if mDepth < 0 then
      begin
        Exit(False);
      end;
    end
    else if mDepth = 0 then
    begin
      if mToken.IsSymbol(';') or IsFromEnd(mToken) then
      begin
        Exit(False);
      end;
      if mToken.IsSymbol(',') or mToken.IsWordIn(['join', 'apply', 'straight_join']) then
      begin
        Inc(AIndex);
        Exit(True);
      end;
    end;
    Inc(AIndex);
  end;
  Result := False;
end;

/// <summary>Quellen des FROM-Teils hinter der SELECT-Liste (ab AFrom; hinter INTO folgt FROM später).</summary>
function FromSources(const ATokens: TTokens; AFrom: Integer): TArray<TSqlSource>;
var
  mIndex, mDepth: Integer;
begin
  Result := nil;
  mIndex := AFrom;
  mDepth := 0;
  while (mIndex <= High(ATokens)) and not ((mDepth = 0) and ATokens[mIndex].IsWord('from')) do
  begin
    if ATokens[mIndex].IsSymbol(';') then
    begin
      Exit;
    end;
    if ATokens[mIndex].IsSymbol('(') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol(')') then
    begin
      Dec(mDepth);
      if mDepth < 0 then
      begin
        Exit;
      end;
    end;
    Inc(mIndex);
  end;
  Inc(mIndex);
  while mIndex <= High(ATokens) do
  begin
    Result := Result + [ReadSource(ATokens, mIndex)];
    if not NextSource(ATokens, mIndex) then
    begin
      Break;
    end;
  end;
end;

/// <summary>Quelle zum Präfix eines Sterns: erst nach Aliasnamen, sonst nach Tabellennamen; -1 ohne.</summary>
function SourceOf(const ASources: TArray<TSqlSource>; const AQualifier: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(ASources) do
  begin
    if AnsiSameText(ASources[mIndex].Alias, AQualifier) then
    begin
      Exit(mIndex);
    end;
  end;
  for mIndex := 0 to High(ASources) do
  begin
    if (ASources[mIndex].Table <> '') and AnsiSameText(ASources[mIndex].Table, AQualifier) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

function SchemaColumn(const AName, ATable, ATypeText: string): TSqlSchemaColumn;
begin
  Result.Name := AName;
  Result.Table := ATable;
  Result.TypeText := ATypeText;
end;

/// <summary>Spalten eines Sterns: ohne Präfix aller Quellen in Reihenfolge, mit Präfix der einen Quelle. Leer, wenn
/// eine dieser Quellen im Schema unbekannt ist.</summary>
function StarColumns(const ASchema: ISqlSchema; const ASources: TArray<TSqlSource>;
  const AQualifier: string): TArray<TSqlSchemaColumn>;
var
  mTables: TArray<TSqlTable>;
  mTable: TSqlTable;
  mSource: TSqlSource;
  mColumn: TSqlColumn;
  mIndex: Integer;
begin
  Result := nil;
  mTables := nil;
  if AQualifier = '' then
  begin
    for mSource in ASources do
    begin
      if (mSource.Table = '') or not ASchema.TryTable(mSource.Table, mTable) then
      begin
        Exit;
      end;
      mTables := mTables + [mTable];
    end;
  end
  else
  begin
    mIndex := SourceOf(ASources, AQualifier);
    if (mIndex < 0) or (ASources[mIndex].Table = '') or not ASchema.TryTable(ASources[mIndex].Table, mTable) then
    begin
      Exit;
    end;
    mTables := [mTable];
  end;
  for mTable in mTables do
  begin
    for mColumn in mTable.Columns do
    begin
      Result := Result + [SchemaColumn(mColumn.Name, mTable.Name, mColumn.TypeText)];
    end;
  end;
end;

class function TSqlSchemaSelect.Columns(const ASql: string; const ASchema: ISqlSchema;
  const AItemNames: TSqlItemNamesFunc; out AColumns: TArray<TSqlSchemaColumn>): Boolean;
var
  mTokens: TTokens;
  mItems: TArray<TItemRange>;
  mItem: TItemRange;
  mSources: TArray<TSqlSource>;
  mEnd: Integer;
  mQualifier, mName, mText: string;
begin
  AColumns := nil;
  Result := False;
  if ASchema = nil then
  begin
    Exit;
  end;
  mTokens := Tokenize(ASql);
  mItems := SelectItems(mTokens, mEnd);
  for mItem in mItems do
  begin
    Result := Result or IsStarItem(mTokens, mItem, mQualifier);
  end;
  if not Result then
  begin
    Exit;
  end;
  mSources := FromSources(mTokens, mEnd);
  for mItem in mItems do
  begin
    if IsStarItem(mTokens, mItem, mQualifier) then
    begin
      AColumns := AColumns + StarColumns(ASchema, mSources, mQualifier);
    end
    else if Assigned(AItemNames) then
    begin
      mText := Copy(ASql, mTokens[mItem.First].Start, mTokens[mItem.Stop - 1].Stop - mTokens[mItem.First].Start);
      for mName in AItemNames(mText) do
      begin
        AColumns := AColumns + [SchemaColumn(mName, '', '')];
      end;
    end;
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Editing.SqlSchema', cTexts);

end.
