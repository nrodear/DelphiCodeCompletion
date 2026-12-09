unit dpcc.Common.Editing.SqlSchemaFiles.Deep.Tests;

// Tests für "**" in den Mustern von completion.schemaFiles (beliebig tiefe Unterordner): Liste von der Platte in
// einem eigenen Ordner unter %TEMP%, übersprungene Ordner, Grenzen und das Laden des Schemas über ein relatives
// Muster.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TSqlSchemaDeepFolderTests = class
  private
    FRoot: string;
    procedure Put(const ARelative, AText: string);
    /// <summary>Dateien zu APattern (relativ zu FRoot) über TSqlSchemaFileAccess.Disk, ohne FRoot, mit Komma.
    /// </summary>
    function ListOf(const APattern: string): string;
  public
    /// <summary>Einmal echt laden: Was die RTL beim ersten Lesen und Zerlegen einmalig anlegt, zählt sonst
    /// als Leck des ersten Tests.</summary>
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>"db\**\*.sql": der Ordner selbst und alle Unterordner, nach dem ganzen Pfad geordnet.</summary>
    [Test]
    procedure DeepFolderFindsAllLevels;
    /// <summary>Feste Ordner und Dateinamen hinter "**"; "**" steht auch für keinen Ordner.</summary>
    [Test]
    procedure FixedPartsAfterDeepFolder;
    /// <summary>Versteckte Ordner (Punkt am Anfang), __history und __recovery werden übersprungen.</summary>
    [Test]
    procedure HiddenAndBackupFoldersAreSkipped;
    /// <summary>Zweites "**", fehlender Ordner, "**" im Namen eines Ordners: keine Treffer; als Dateiname wie "*".
    /// </summary>
    [Test]
    procedure LimitsOfDeepFolder;
    /// <summary>Relatives Muster mit "/" gegen die Wurzel; das Schema enthält die Tabellen aller Ebenen.</summary>
    [Test]
    procedure SchemaLoadsFromAllLevels;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  dpcc.Common.Editing.SqlSchema,
  dpcc.Common.Editing.SqlSchemaFiles;

{ TSqlSchemaDeepFolderTests }

procedure TSqlSchemaDeepFolderTests.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, Format('dpcc-deep-%d-%d', [MainThreadID,
    TThread.GetTickCount64 mod 100000]));
  Put('db\kunde.sql', 'create table KUNDE (ID integer, NAME varchar(40));');
  Put('db\a\artikel.sql', 'create table ARTIKEL (ID integer, TITEL varchar(80));');
  Put('db\a\notiz.txt', 'create table NOTIZ (ID integer);');
  Put('db\a\b\c\tief.sql', 'create table TIEF (ID integer);');
  Put('db\.git\versteckt.sql', 'create table VERSTECKT (ID integer);');
  Put('db\__history\alt.sql', 'create table ALT (ID integer);');
  Put('db\__recovery\rest.sql', 'create table REST (ID integer);');
end;

procedure TSqlSchemaDeepFolderTests.WarmUp;
var
  mFiles: TSqlSchemaFiles;
begin
  Setup;
  try
    mFiles := TSqlSchemaFiles.Create;
    try
      mFiles.Load(['db/**/*.sql'], FRoot);
    finally
      mFiles.Free;
    end;
  finally
    TearDown;
  end;
end;

procedure TSqlSchemaDeepFolderTests.TearDown;
begin
  if TDirectory.Exists(FRoot) then
  begin
    TDirectory.Delete(FRoot, True);
  end;
  FRoot := '';
end;

procedure TSqlSchemaDeepFolderTests.Put(const ARelative, AText: string);
var
  mFile: string;
begin
  mFile := TPath.Combine(FRoot, ARelative);
  TDirectory.CreateDirectory(ExtractFileDir(mFile));
  TFile.WriteAllText(mFile, AText);
end;

function TSqlSchemaDeepFolderTests.ListOf(const APattern: string): string;
var
  mFile, mPrefix: string;
begin
  Result := '';
  mPrefix := IncludeTrailingPathDelimiter(FRoot);
  for mFile in TSqlSchemaFileAccess.Disk.List(TSqlSchemaFiles.Resolve([APattern], FRoot)[0]) do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    Result := Result + StringReplace(mFile, mPrefix, '', [rfIgnoreCase]);
  end;
end;

procedure TSqlSchemaDeepFolderTests.DeepFolderFindsAllLevels;
begin
  Assert.AreEqual('db\a\artikel.sql,db\a\b\c\tief.sql,db\kunde.sql', ListOf('db\**\*.sql'));
  Assert.AreEqual('db\a\artikel.sql,db\a\b\c\tief.sql,db\kunde.sql', ListOf('db/**/*.sql'), 'mit "/"');
  Assert.AreEqual('db\a\artikel.sql,db\a\b\c\tief.sql,db\kunde.sql', ListOf('**\*.sql'), 'ab der Wurzel');
  Assert.AreEqual('db\a\notiz.txt', ListOf('db\**\*.txt'), 'andere Maske');
end;

procedure TSqlSchemaDeepFolderTests.FixedPartsAfterDeepFolder;
begin
  Assert.AreEqual('db\a\b\c\tief.sql', ListOf('db\**\c\*.sql'), 'fester Ordner dahinter');
  Assert.AreEqual('db\kunde.sql', ListOf('db\**\kunde.sql'), 'kein Ordner');
  Assert.AreEqual('db\a\artikel.sql', ListOf('db\**\ART*.SQL'), 'ohne Groß-/Kleinschreibung');
  Assert.AreEqual('db\a\b\c\tief.sql', ListOf('db\a\**\tief.sql'));
end;

procedure TSqlSchemaDeepFolderTests.HiddenAndBackupFoldersAreSkipped;
var
  mList: string;
begin
  mList := ListOf('db\**\*.sql');
  Assert.IsFalse(Pos('versteckt', mList) > 0, mList);
  Assert.IsFalse(Pos('alt.sql', mList) > 0, mList);
  Assert.IsFalse(Pos('rest.sql', mList) > 0, mList);
  // Direkt genannt bleiben sie erreichbar.
  Assert.AreEqual('db\.git\versteckt.sql', ListOf('db\.git\*.sql'));
end;

procedure TSqlSchemaDeepFolderTests.LimitsOfDeepFolder;
begin
  Assert.AreEqual('', ListOf('db\**\a\**\*.sql'), 'zweites "**"');
  Assert.AreEqual('', ListOf('fehlt\**\*.sql'), 'fehlender Ordner');
  Assert.AreEqual('', ListOf('db\x**\*.sql'), '"**" in einem Ordnernamen');
  Assert.AreEqual('db\kunde.sql', ListOf('db\**'), 'als Dateiname wie "*"');
  Assert.AreEqual('', ListOf('db\**\'), 'ohne Dateiname');
end;

procedure TSqlSchemaDeepFolderTests.SchemaLoadsFromAllLevels;
var
  mFiles: TSqlSchemaFiles;
  mSchema: ISqlSchema;
  mTable: TSqlTable;
begin
  mFiles := TSqlSchemaFiles.Create;
  try
    mSchema := mFiles.Load(['db/**/*.sql'], FRoot);
    Assert.IsNotNull(mSchema);
    Assert.AreEqual(3, mSchema.TableCount);
    Assert.IsTrue(mSchema.TryTable('KUNDE', mTable));
    Assert.IsTrue(mSchema.TryTable('ARTIKEL', mTable));
    Assert.IsTrue(mSchema.TryTable('TIEF', mTable));
    Assert.IsFalse(mSchema.TryTable('VERSTECKT', mTable));
    mSchema := nil;
  finally
    mFiles.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlSchemaDeepFolderTests);

end.
