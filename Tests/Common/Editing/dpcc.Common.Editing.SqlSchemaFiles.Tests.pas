unit dpcc.Common.Editing.SqlSchemaFiles.Tests;

// Tests für das Laden der Schemadateien (completion.schemaFiles): Auflösen der Muster, Zwischenspeicher nach Stand,
// Grenzen, Laden im Hintergrund; die Einstellung in settings.json; die Spalten in FieldByName samt Detailtext.

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DUnitX.TestFramework,
  dpcc.Common.Editing.SqlSchema,
  dpcc.Common.Editing.SqlSchemaFiles;

type
  /// <summary>Datei im Speicher.</summary>
  TMemoryFile = record
    Name: string;
    Text: string;
    Stamp: string;
    /// <summary>Gemeldete Größe; -1: Länge des Texts.</summary>
    Size: Int64;
  end;

  /// <summary>Dateien im Speicher für TSqlSchemaFiles; zählt das Lesen.</summary>
  TMemoryFiles = class
  private
    FFiles: TList<TMemoryFile>;
    FReads: Integer;
    function IndexOf(const AName: string): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Put(const AName, AText: string; const AStamp: string = '1'; ASize: Int64 = -1);
    function Access: TSqlSchemaFileAccess;
    property Reads: Integer read FReads;
  end;

  /// <summary>TSqlSchemaFiles: Muster, Zwischenspeicher, Grenzen, Hintergrund.</summary>
  [TestFixture]
  TSqlSchemaFilesTests = class
  private
    FMemory: TMemoryFiles;
    FFiles: TSqlSchemaFiles;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Vorgabe leer: kein Schema, kein Ladelauf, nichts gelesen.</summary>
    [Test]
    procedure EmptySettingGivesNoSchema;
    /// <summary>Die erste Anfrage wartet nicht: nil, bis der Ladelauf fertig ist; danach das Schema.</summary>
    [Test]
    procedure FirstRequestDoesNotWait;
    /// <summary>Relativ zur Wurzel (ohne Wurzel zum Arbeitsordner), absolut, "/" und "..".</summary>
    [Test]
    procedure PatternsResolveAgainstRoot;
    /// <summary>"*" und "?" ohne Groß-/Kleinschreibung.</summary>
    [Test]
    procedure MasksMatchStarAndQuestionMark;
    /// <summary>Unveränderte Dateien (Zeit und Größe) werden nicht erneut gelesen, geänderte schon.</summary>
    [Test]
    procedure UnchangedFilesAreNotReadAgain;
    /// <summary>Gleicher Tabellenname: Die zuletzt gelistete Datei gewinnt; ein Muster listet nach Namen.</summary>
    [Test]
    procedure LaterListedFileWins;
    /// <summary>Dateien über cMaxSchemaFileBytes werden nicht gelesen.</summary>
    [Test]
    procedure LargeFilesAreSkipped;
    /// <summary>Höchstens cMaxSchemaFiles Dateien.</summary>
    [Test]
    procedure AtMostMaxFiles;
    /// <summary>Fehlende Dateien: ein leeres Schema, kein Fehler.</summary>
    [Test]
    procedure MissingFilesGiveEmptySchema;
  end;

  /// <summary>completion.schemaFiles in settings.json.</summary>
  [TestFixture]
  TSqlSchemaSettingTests = class
  public
    [Test]
    procedure DefaultIsEmpty;
    /// <summary>Liste aus settings.json, Leerraum am Rand und leere Einträge entfallen; keine Meldung.</summary>
    [Test]
    procedure ReadsListFromSettingsJson;
    /// <summary>Text mit ";" wie bei completion.exclude.</summary>
    [Test]
    procedure AcceptsTextWithSemicolons;
    /// <summary>Weder Liste noch Text: Meldung, Vorgabe bleibt.</summary>
    [Test]
    procedure OtherValuesAreReported;
  end;

  /// <summary>FieldByName mit Schema: Spalten aus dem Stern, Herkunft im Detailtext.</summary>
  [TestFixture]
  TSqlSchemaFieldNameTests = class
  private
    FSchema: ISqlSchema;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>"select * from KUNDE": die Spalten von KUNDE mit Tabelle und Typ.</summary>
    [Test]
    procedure StarGivesSchemaColumns;
    /// <summary>Persistente Felder der .dfm bleiben erste Quelle und behalten ihren Typ.</summary>
    [Test]
    procedure PersistentFieldsStayFirst;
    /// <summary>Ohne Schema (nicht gesetzt oder noch nicht geladen) wie bisher keine Spalten aus dem Stern.</summary>
    [Test]
    procedure WithoutSchemaAsBefore;
    /// <summary>ParamByName bleibt unberührt.</summary>
    [Test]
    procedure ParamsAreUnaffected;
    /// <summary>Feldart aus dem Typtext der Schema-Spalte (As…-Eigenschaft hinter FieldByName): Zeichen-Typen
    /// ftString, ganzzahlige ftInteger/ftLargeint, Datum ftDateTime, BIT ftBoolean, DOUBLE ftFloat, NUMERIC bis 4
    /// Nachkommastellen ftCurrency, darüber ftFloat; Unbekanntes ohne Feldart, persistente Felder behalten ihre.
    /// </summary>
    [Test]
    procedure StarColumnsCarryFieldKind;
    /// <summary>Detailtext am Eintrag: „Spalte von KUNDE: varchar(40)“.</summary>
    [Test]
    procedure DetailNamesTableAndType;
  end;

implementation

uses
  System.Generics.Defaults,
  dpcc.Common.Localization.Texts,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.Parser,
  dpcc.Common.Configuration.Scopes,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Forms;

{ TMemoryFiles }

constructor TMemoryFiles.Create;
begin
  inherited Create;
  FFiles := TList<TMemoryFile>.Create;
end;

destructor TMemoryFiles.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

function TMemoryFiles.IndexOf(const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to FFiles.Count - 1 do
  begin
    if SameText(FFiles[mIndex].Name, AName) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

procedure TMemoryFiles.Put(const AName, AText: string; const AStamp: string; ASize: Int64);
var
  mFile: TMemoryFile;
  mIndex: Integer;
begin
  mFile.Name := AName;
  mFile.Text := AText;
  mFile.Stamp := AStamp;
  mFile.Size := ASize;
  mIndex := IndexOf(AName);
  if mIndex >= 0 then
  begin
    FFiles[mIndex] := mFile;
  end
  else
  begin
    FFiles.Add(mFile);
  end;
end;

function TMemoryFiles.Access: TSqlSchemaFileAccess;
begin
  Result.List :=
    function(const APattern: string): TArray<string>
    var
      mFile: TMemoryFile;
    begin
      Result := nil;
      for mFile in FFiles do
      begin
        if SameText(ExtractFilePath(mFile.Name), ExtractFilePath(APattern)) and
          TSqlSchemaFiles.MatchesMask(ExtractFileName(mFile.Name), ExtractFileName(APattern)) then
        begin
          Result := Result + [mFile.Name];
        end;
      end;
      TArray.Sort<string>(Result, TComparer<string>.Construct(
        function(const ALeft, ARight: string): Integer
        begin
          Result := CompareText(ALeft, ARight);
        end));
    end;
  Result.Stamp :=
    function(const AFileName: string; out AStamp: string; out ASize: Int64): Boolean
    var
      mIndex: Integer;
    begin
      mIndex := IndexOf(AFileName);
      Result := mIndex >= 0;
      AStamp := '';
      ASize := 0;
      if Result then
      begin
        AStamp := FFiles[mIndex].Stamp;
        ASize := FFiles[mIndex].Size;
        if ASize < 0 then
        begin
          ASize := Length(FFiles[mIndex].Text);
        end;
      end;
    end;
  Result.Read :=
    function(const AFileName: string; out AText: string): Boolean
    var
      mIndex: Integer;
    begin
      mIndex := IndexOf(AFileName);
      Result := mIndex >= 0;
      AText := '';
      if Result then
      begin
        Inc(FReads);
        AText := FFiles[mIndex].Text;
      end;
    end;
end;

function TableText(const ASchema: ISqlSchema; const AName: string): string;
var
  mTable: TSqlTable;
  mColumn: TSqlColumn;
  mParts: TArray<string>;
begin
  Result := '-';
  if (ASchema = nil) or not ASchema.TryTable(AName, mTable) then
  begin
    Exit;
  end;
  mParts := nil;
  for mColumn in mTable.Columns do
  begin
    mParts := mParts + [mColumn.Name + ':' + mColumn.TypeText];
  end;
  Result := mTable.Name + '(' + string.Join(',', mParts) + ')';
end;

{ TSqlSchemaFilesTests }

procedure TSqlSchemaFilesTests.Setup;
begin
  FMemory := TMemoryFiles.Create;
  FFiles := TSqlSchemaFiles.Create(FMemory.Access);
end;

procedure TSqlSchemaFilesTests.TearDown;
begin
  // Zuerst: wartet auf einen laufenden Ladelauf, der FMemory liest.
  FreeAndNil(FFiles);
  FreeAndNil(FMemory);
end;

procedure TSqlSchemaFilesTests.EmptySettingGivesNoSchema;
begin
  FMemory.Put('C:\P\db\kunde.sql', 'create table KUNDE (ID int);');
  Assert.IsNull(FFiles.Current(nil, 'C:\P'));
  FFiles.WaitForLoad;
  Assert.IsNull(FFiles.Current(nil, 'C:\P'));
  Assert.AreEqual(0, FMemory.Reads, 'nichts gelesen');
end;

procedure TSqlSchemaFilesTests.FirstRequestDoesNotWait;
var
  mSchema: ISqlSchema;
begin
  FMemory.Put('C:\P\db\kunde.sql', 'create table KUNDE (ID int, NAME varchar(40));');
  // Erste Anfrage: sofort nil, das Laden läuft im Hintergrund.
  Assert.IsNull(FFiles.Current(['db\*.sql'], 'C:\P'));
  FFiles.WaitForLoad;
  mSchema := FFiles.Current(['db\*.sql'], 'C:\P');
  Assert.IsNotNull(mSchema);
  Assert.AreEqual('KUNDE(ID:int,NAME:varchar(40))', TableText(mSchema, 'kunde'));
  // Innerhalb von cSchemaRecheckMs kein neuer Lauf.
  FFiles.WaitForLoad;
  Assert.AreEqual(1, FMemory.Reads);
  // Andere Muster bzw. Wurzel: ein eigenes Schema, wieder erst nach dem Laden.
  Assert.IsNull(FFiles.Current(['db\*.sql'], 'C:\Q'));
  FFiles.WaitForLoad;
  Assert.AreEqual('-', TableText(FFiles.Current(['db\*.sql'], 'C:\Q'), 'KUNDE'));
  Assert.IsNotNull(FFiles.Current(['db\*.sql'], 'C:\P'), 'das erste bleibt im Zwischenspeicher');
end;

procedure TSqlSchemaFilesTests.PatternsResolveAgainstRoot;
var
  mResolved: TArray<string>;
begin
  mResolved := TSqlSchemaFiles.Resolve(['db\*.sql', 'C:\Abs\x.sql', 'db/sub/y.sql', '  ', '..\schema\a.sql'],
    'C:\P\Proj');
  Assert.AreEqual('C:\P\Proj\db\*.sql|C:\Abs\x.sql|C:\P\Proj\db\sub\y.sql|C:\P\schema\a.sql',
    string.Join('|', mResolved));
  mResolved := TSqlSchemaFiles.Resolve(['x.sql'], '');
  Assert.AreEqual(ExpandFileName(IncludeTrailingPathDelimiter(GetCurrentDir) + 'x.sql'), string.Join('|', mResolved),
    'ohne Wurzel der Arbeitsordner');
  mResolved := TSqlSchemaFiles.Resolve(['\\server\share\s.sql'], 'C:\P');
  Assert.AreEqual('\\server\share\s.sql', string.Join('|', mResolved), 'UNC-Pfad');
end;

procedure TSqlSchemaFilesTests.MasksMatchStarAndQuestionMark;
begin
  Assert.IsTrue(TSqlSchemaFiles.MatchesMask('Kunde.SQL', '*.sql'));
  Assert.IsFalse(TSqlSchemaFiles.MatchesMask('kunde.sqlx', '*.sql'));
  Assert.IsTrue(TSqlSchemaFiles.MatchesMask('v1.sql', 'v?.sql'));
  Assert.IsFalse(TSqlSchemaFiles.MatchesMask('v10.sql', 'v?.sql'));
  Assert.IsTrue(TSqlSchemaFiles.MatchesMask('abc', 'a*c'));
  Assert.IsFalse(TSqlSchemaFiles.MatchesMask('ab', 'a*c'));
  Assert.IsTrue(TSqlSchemaFiles.MatchesMask('schema.sql', 'schema.sql'));
  Assert.IsTrue(TSqlSchemaFiles.MatchesMask('', '*'));
end;

procedure TSqlSchemaFilesTests.UnchangedFilesAreNotReadAgain;
var
  mSchema: ISqlSchema;
begin
  FMemory.Put('C:\P\kunde.sql', 'create table KUNDE (ID int);', 'A');
  FMemory.Put('C:\P\ort.sql', 'create table ORT (PLZ char(5));', 'A');
  FFiles.Load(['*.sql'], 'C:\P');
  Assert.AreEqual(2, FMemory.Reads);
  mSchema := FFiles.Load(['*.sql'], 'C:\P');
  Assert.AreEqual(2, FMemory.Reads, 'unverändert: aus dem Zwischenspeicher');
  Assert.AreEqual('KUNDE(ID:int)', TableText(mSchema, 'KUNDE'));
  FMemory.Put('C:\P\kunde.sql', 'create table KUNDE (ID int, NAME varchar(40));', 'B');
  mSchema := FFiles.Load(['*.sql'], 'C:\P');
  Assert.AreEqual(3, FMemory.Reads, 'nur die geänderte Datei');
  Assert.AreEqual('KUNDE(ID:int,NAME:varchar(40))', TableText(mSchema, 'KUNDE'));
  Assert.AreEqual('ORT(PLZ:char(5))', TableText(mSchema, 'ORT'));
  // Die geladene Fassung gilt auch für Current.
  Assert.AreEqual('KUNDE(ID:int,NAME:varchar(40))', TableText(FFiles.Current(['*.sql'], 'C:\P'), 'KUNDE'));
end;

procedure TSqlSchemaFilesTests.LaterListedFileWins;
begin
  FMemory.Put('C:\P\a.sql', 'create table KUNDE (A int);');
  FMemory.Put('C:\P\b.sql', 'create table KUNDE (B int); alter table ORT add X int;');
  FMemory.Put('C:\P\c.sql', 'create table ORT (PLZ char(5));');
  Assert.AreEqual('KUNDE(A:int)', TableText(FFiles.Load(['b.sql', 'a.sql'], 'C:\P'), 'KUNDE'));
  Assert.AreEqual('KUNDE(B:int)', TableText(FFiles.Load(['*.sql'], 'C:\P'), 'KUNDE'), 'nach Namen: b nach a');
  Assert.AreEqual('KUNDE(A:int)', TableText(FFiles.Load(['*.sql', 'a.sql'], 'C:\P'), 'KUNDE'),
    'doppelt gelistet: die letzte Stelle zählt');
  // ALTER TABLE vor CREATE TABLE in einer späteren Datei: Die spätere Datei ersetzt.
  Assert.AreEqual('ORT(PLZ:char(5))', TableText(FFiles.Load(['*.sql'], 'C:\P'), 'ORT'));
  Assert.AreEqual('ORT(PLZ:char(5),X:int)', TableText(FFiles.Load(['c.sql', 'b.sql'], 'C:\P'), 'ORT'));
end;

procedure TSqlSchemaFilesTests.LargeFilesAreSkipped;
var
  mSchema: ISqlSchema;
begin
  FMemory.Put('C:\P\gross.sql', 'create table GROSS (A int);', '1', cMaxSchemaFileBytes + 1);
  FMemory.Put('C:\P\klein.sql', 'create table KLEIN (A int);', '1', cMaxSchemaFileBytes);
  mSchema := FFiles.Load(['*.sql'], 'C:\P');
  Assert.AreEqual('-', TableText(mSchema, 'GROSS'));
  Assert.AreEqual('KLEIN(A:int)', TableText(mSchema, 'KLEIN'));
  Assert.AreEqual(1, FMemory.Reads);
end;

procedure TSqlSchemaFilesTests.AtMostMaxFiles;
var
  mIndex: Integer;
  mSchema: ISqlSchema;
begin
  for mIndex := 1 to cMaxSchemaFiles + 5 do
  begin
    FMemory.Put(Format('C:\P\many\f%.4d.sql', [mIndex]), Format('create table T%d (A int);', [mIndex]));
  end;
  mSchema := FFiles.Load(['many\*.sql'], 'C:\P');
  Assert.AreEqual(cMaxSchemaFiles, mSchema.TableCount);
  Assert.AreEqual('-', TableText(mSchema, Format('T%d', [cMaxSchemaFiles + 1])));
end;

procedure TSqlSchemaFilesTests.MissingFilesGiveEmptySchema;
var
  mSchema: ISqlSchema;
begin
  mSchema := FFiles.Load(['fehlt\*.sql', 'auch.sql'], 'C:\P');
  Assert.IsNotNull(mSchema);
  Assert.AreEqual(0, mSchema.TableCount);
end;

{ TSqlSchemaSettingTests }

function SettingsOf(const AGlobalText: string; out AIssues: TArray<TConfigurationIssue>): TServerSettings;
begin
  Result := TConfigurationParser.Parse(TConfigurationScopes.Effective(AGlobalText, '', ''), AIssues);
end;

function IssuesAbout(const AIssues: TArray<TConfigurationIssue>; const AText: string): Integer;
var
  mIssue: TConfigurationIssue;
begin
  Result := 0;
  for mIssue in AIssues do
  begin
    if Pos(AText, mIssue.Message) > 0 then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TSqlSchemaSettingTests.DefaultIsEmpty;
var
  mIssues: TArray<TConfigurationIssue>;
begin
  Assert.AreEqual(0, Integer(Length(TCompletionSettings.Default.SchemaFiles)));
  Assert.AreEqual(0, Integer(Length(SettingsOf('{"completion":{"keywords":true}}', mIssues).Completion.SchemaFiles)));
end;

procedure TSqlSchemaSettingTests.ReadsListFromSettingsJson;
var
  mIssues: TArray<TConfigurationIssue>;
  mSettings: TServerSettings;
begin
  mSettings := SettingsOf('{"completion":{"chainProposals":true,' +
    '"schemaFiles":["db/*.sql"," C:\\Schema\\kunde.sql ",""]}}', mIssues);
  Assert.AreEqual('db/*.sql|C:\Schema\kunde.sql', string.Join('|', mSettings.Completion.SchemaFiles));
  Assert.AreEqual(0, IssuesAbout(mIssues, 'schemaFiles'), 'bekannter Schlüssel, keine Meldung');
end;

procedure TSqlSchemaSettingTests.AcceptsTextWithSemicolons;
var
  mIssues: TArray<TConfigurationIssue>;
begin
  Assert.AreEqual('a.sql|b/*.sql', string.Join('|',
    SettingsOf('{"completion":{"schemaFiles":"a.sql; b/*.sql;"}}', mIssues).Completion.SchemaFiles));
end;

procedure TSqlSchemaSettingTests.OtherValuesAreReported;
var
  mIssues: TArray<TConfigurationIssue>;
  mSettings: TServerSettings;
begin
  mSettings := SettingsOf('{"completion":{"schemaFiles":5}}', mIssues);
  Assert.AreEqual(0, Integer(Length(mSettings.Completion.SchemaFiles)));
  Assert.IsTrue(IssuesAbout(mIssues, 'schemaFiles') > 0, 'Meldung zum Wert');
end;

{ TSqlSchemaFieldNameTests }

const
  cForm =
    'object frmKunden: TfrmKunden'#13#10 +
    '  object qryKunden: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select * from KUNDE where ID = :Id'')'#13#10 +
    '  end'#13#10 +
    '  object qryFeste: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select k.*, 1 as EINS from KUNDE k'')'#13#10 +
    '    object qryFesteNAME: TStringField'#13#10 +
    '      FieldName = ''NAME'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

function NamesText(const ANames: TArray<TDataName>): string;
var
  mName: TDataName;
  mParts: TArray<string>;
begin
  mParts := nil;
  for mName in ANames do
  begin
    mParts := mParts + [mName.Name + '|' + mName.TypeName + '|' + mName.Table + '|' + mName.SqlType];
  end;
  Result := string.Join(' ', mParts);
end;

procedure TSqlSchemaFieldNameTests.TearDown;
begin
  // Schema freigeben, damit der erste Test kein Leck zeigt.
  FSchema := nil;
end;

procedure TSqlSchemaFieldNameTests.Setup;
begin
  FSchema := TSqlSchema.Create(TSqlSchemaScript.Parse(
    'create table KUNDE (ID integer not null, NAME varchar(40), ORT varchar(30));'));
end;

procedure TSqlSchemaFieldNameTests.StarGivesSchemaColumns;
var
  mSchema: ISqlSchema;
  mSql: string;
  mFound: Boolean;
begin
  mSchema := FSchema;
  Assert.AreEqual('ID||KUNDE|integer NAME||KUNDE|varchar(40) ORT||KUNDE|varchar(30)', NamesText(
    TDataFieldNames.FromForm(cForm, 'qryKunden', TDataNameKind.Field,
    function: ISqlSchema
    begin
      Result := mSchema;
    end, mSql, mFound)));
  Assert.IsTrue(mFound);
end;

procedure TSqlSchemaFieldNameTests.PersistentFieldsStayFirst;
var
  mSchema: ISqlSchema;
  mSql: string;
  mFound: Boolean;
begin
  mSchema := FSchema;
  Assert.AreEqual('NAME|String|KUNDE|varchar(40) ID||KUNDE|integer ORT||KUNDE|varchar(30) EINS|||', NamesText(
    TDataFieldNames.FromForm(cForm, 'qryFeste', TDataNameKind.Field,
    function: ISqlSchema
    begin
      Result := mSchema;
    end, mSql, mFound)));
end;

procedure TSqlSchemaFieldNameTests.WithoutSchemaAsBefore;
var
  mSql: string;
  mFound: Boolean;
begin
  Assert.AreEqual('', NamesText(TDataFieldNames.FromForm(cForm, 'qryKunden', TDataNameKind.Field, mSql, mFound)));
  Assert.AreEqual('', NamesText(TDataFieldNames.FromForm(cForm, 'qryKunden', TDataNameKind.Field,
    function: ISqlSchema
    begin
      // Noch nicht geladen.
      Result := nil;
    end, mSql, mFound)));
  Assert.AreEqual('NAME|String|| EINS|||', NamesText(TDataFieldNames.FromForm(cForm, 'qryFeste', TDataNameKind.Field,
    nil, mSql, mFound)));
end;

procedure TSqlSchemaFieldNameTests.StarColumnsCarryFieldKind;
const
  cKindForm =
    'object frmTypen: TfrmTypen'#13#10 +
    '  object qryTypen: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select * from TYPEN'')'#13#10 +
    '    object qryTypenNAME: TWideStringField'#13#10 +
    '      FieldName = ''NAME'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    'end'#13#10;
var
  mSchema: ISqlSchema;
  mSql, mParts: string;
  mFound: Boolean;
  mName: TDataName;
begin
  mSchema := TSqlSchema.Create(TSqlSchemaScript.Parse('create table TYPEN (NAME char(10), ID bigint, NR int, ' +
    'AM timestamp, AKTIV bit, WERT double precision, PREIS numeric(18,2), KURS decimal(18,6), BILD blob, ' +
    'ORT nvarchar(30));'));
  mParts := '';
  for mName in TDataFieldNames.FromForm(cKindForm, 'qryTypen', TDataNameKind.Field,
    function: ISqlSchema
    begin
      Result := mSchema;
    end, mSql, mFound) do
  begin
    mParts := mParts + ' ' + mName.Name + '=' + mName.FieldKind.FieldType;
  end;
  Assert.AreEqual(' NAME=ftWideString ID=ftLargeint NR=ftInteger AM=ftDateTime AKTIV=ftBoolean WERT=ftFloat ' +
    'PREIS=ftCurrency KURS=ftFloat BILD= ORT=ftString', mParts);
end;

procedure TSqlSchemaFieldNameTests.ParamsAreUnaffected;
var
  mSchema: ISqlSchema;
  mSql: string;
  mFound: Boolean;
begin
  mSchema := FSchema;
  Assert.AreEqual('Id|||', NamesText(TDataFieldNames.FromForm(cForm, 'qryKunden', TDataNameKind.Param,
    function: ISqlSchema
    begin
      Result := mSchema;
    end, mSql, mFound)));
end;

procedure TSqlSchemaFieldNameTests.DetailNamesTableAndType;
const
  cUnit = 'unit Haupt;'#13#10'{$R *.dfm}'#13#10'  qryKunden.FieldByName(''na'').AsString;'#13#10;
var
  mSchema: ISqlSchema;
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
  mOld: TTextLanguage;
begin
  mSchema := FSchema;
  mOld := TDpccLocale.Language;
  mRequest := TCompletionRequest.Create(cUnit, 'C:\P\Haupt.pas', TTextPosition.Create(2, 27));
  try
    TDpccLocale.Use(TTextLanguage.German);
    mRequest.ReadText :=
      function(const AFileName: string; out AText: string): Boolean
      begin
        AText := cForm;
        Result := SameText(ExtractFileExt(AFileName), '.dfm');
      end;
    // Ohne Schema wie bisher: im String, aber ohne Spalten aus dem Stern.
    Assert.IsTrue(TCompletionForms.DataNameItems(mRequest, mItems));
    Assert.AreEqual(0, Integer(Length(mItems.Items)));
    mRequest.SqlSchemaFor :=
      function: ISqlSchema
      begin
        Result := mSchema;
      end;
    Assert.IsTrue(TCompletionForms.DataNameItems(mRequest, mItems));
    Assert.AreEqual(3, Integer(Length(mItems.Items)));
    Assert.AreEqual('ID', mItems.Items[0].Name);
    Assert.AreEqual('Spalte von KUNDE: integer', mItems.Items[0].Detail);
    Assert.AreEqual('NAME', mItems.Items[1].Name);
    Assert.AreEqual('Spalte von KUNDE: varchar(40)', mItems.Items[1].Detail);
    Assert.AreEqual('select * from KUNDE where ID = :Id', mItems.Items[1].DataSource);
    TDpccLocale.Use(TTextLanguage.English);
    Assert.IsTrue(TCompletionForms.DataNameItems(mRequest, mItems));
    Assert.AreEqual('Column of KUNDE: varchar(30)', mItems.Items[2].Detail);
  finally
    TDpccLocale.Use(mOld);
    mRequest.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlSchemaFilesTests);
  TDUnitX.RegisterTestFixture(TSqlSchemaSettingTests);
  TDUnitX.RegisterTestFixture(TSqlSchemaFieldNameTests);

end.
