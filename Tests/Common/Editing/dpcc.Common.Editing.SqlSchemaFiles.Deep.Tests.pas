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
    /// <summary>Wie ListOf über TSqlSchemaFileAccess.Disk.ListUntil; AGoOn antwortet ALimit-mal True, danach
    /// False. ACalls: Zahl der Fragen.</summary>
    function ListUntilOf(const APattern: string; ALimit: Integer; out ACalls: Integer): string;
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
    /// <summary>Hat das Auflisten die ganze Zeit des Ladelaufs gebraucht, liest Load die gefundenen Dateien
    /// trotzdem (eigener Anteil fürs Lesen) statt ein leeres Schema abzulegen.</summary>
    [Test]
    procedure SlowListingStillReads;
    /// <summary>"**" fragt vor jedem Ordner außer dem ersten, ob es weitergehen soll; nach False bleiben die bis
    /// dahin gefundenen Dateien, ohne weitere Fragen.</summary>
    [Test]
    procedure DeepListingStopsWhenAsked;
    /// <summary>"**" listet die Dateien schon beim Gang durch die Ordner, der Ordner vor "**" zuerst und ohne Frage:
    /// Auch wenn die Zeit gleich abläuft, bleiben seine Dateien.</summary>
    [Test]
    procedure DeepListingKeepsBaseFolder;
    /// <summary>Mehr als cMaxSchemaFiles Treffer: Es bleiben die zuerst gefundenen (Ordner vor "**" zuerst), erst
    /// danach wird nach dem Pfad geordnet.</summary>
    [Test]
    procedure CutKeepsFirstFound;
    /// <summary>Ordner mit vielen Einträgen: Auch innerhalb eines Ordners fragt das Auflisten alle 64 Einträge,
    /// ob es weitergehen soll, bei Dateien wie bei Unterordnern.</summary>
    [Test]
    procedure ManyEntriesAskToGoOn;
    /// <summary>Ein Auflisten ohne Ende hört nach cMaxSchemaListMs auf; die bis dahin gefundenen Dateien liest
    /// Load.</summary>
    [Test]
    procedure ListingStopsAtHalfAndReads;
    /// <summary>Free während eines langen Auflistens wartet nicht auf dessen Zeitgrenze.</summary>
    [Test]
    procedure FreeStopsListing;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.Diagnostics,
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

function TSqlSchemaDeepFolderTests.ListUntilOf(const APattern: string; ALimit: Integer; out ACalls: Integer): string;
var
  mFile, mPrefix: string;
  mCalls: Integer;
begin
  Result := '';
  mCalls := 0;
  mPrefix := IncludeTrailingPathDelimiter(FRoot);
  for mFile in TSqlSchemaFileAccess.Disk.ListUntil(TSqlSchemaFiles.Resolve([APattern], FRoot)[0],
    function: Boolean
    begin
      Inc(mCalls);
      Result := mCalls <= ALimit;
    end) do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    Result := Result + StringReplace(mFile, mPrefix, '', [rfIgnoreCase]);
  end;
  ACalls := mCalls;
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

procedure TSqlSchemaDeepFolderTests.SlowListingStillReads;
var
  mAccess: TSqlSchemaFileAccess;
  mFiles: TSqlSchemaFiles;
  mSchema: ISqlSchema;
  mTable: TSqlTable;
begin
  // Wie ein Auflisten über sehr viele Ordner: Es dauert länger als der ganze Ladelauf.
  mAccess.List :=
    function(const APattern: string): TArray<string>
    begin
      Sleep(cMaxSchemaLoadMs + 200);
      Result := ['C:\Schema\spaet.sql'];
    end;
  mAccess.Stamp :=
    function(const AFileName: string; out AStamp: string; out ASize: Int64): Boolean
    begin
      AStamp := '1';
      ASize := 40;
      Result := True;
    end;
  mAccess.Read :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := 'create table SPAET (ID integer);';
      Result := True;
    end;
  mFiles := TSqlSchemaFiles.Create(mAccess);
  try
    mSchema := mFiles.Load(['C:\Schema\*.sql'], '');
    Assert.IsNotNull(mSchema);
    Assert.IsTrue(mSchema.TryTable('SPAET', mTable), 'gelistete Datei gelesen');
    mSchema := nil;
  finally
    mFiles.Free;
  end;
end;

procedure TSqlSchemaDeepFolderTests.DeepListingStopsWhenAsked;
var
  mCalls: Integer;
begin
  Assert.AreEqual('db\a\artikel.sql,db\a\b\c\tief.sql,db\kunde.sql', ListUntilOf('db\**\*.sql', MaxInt, mCalls));
  // Vier Ordner (db, a, b, c): je eine Frage vor a, b und c.
  Assert.AreEqual(3, mCalls, 'Fragen ohne Abbruch');
  // db, a und b gelistet, vor c aufgehört: Was gefunden ist, bleibt.
  Assert.AreEqual('db\a\artikel.sql,db\kunde.sql', ListUntilOf('db\**\*.sql', 2, mCalls), 'Abbruch vor c');
  Assert.AreEqual(3, mCalls, 'keine Frage nach False');
end;

procedure TSqlSchemaDeepFolderTests.DeepListingKeepsBaseFolder;
var
  mCalls: Integer;
begin
  // Nein schon bei der ersten Frage (vor a): die Dateien von db bleiben.
  Assert.AreEqual('db\kunde.sql', ListUntilOf('db\**\*.sql', 0, mCalls), 'sofort aufhören');
  Assert.AreEqual(1, mCalls);
  // Nein vor b: db und a sind gelistet.
  Assert.AreEqual('db\a\artikel.sql,db\kunde.sql', ListUntilOf('db\**\*.sql', 1, mCalls), 'Abbruch vor b');
  Assert.AreEqual(2, mCalls);
end;

procedure TSqlSchemaDeepFolderTests.CutKeepsFirstFound;
var
  mIndex: Integer;
  mList: string;
begin
  Put('gross\kunde.sql', 'create table KUNDE (ID integer);');
  for mIndex := 0 to cMaxSchemaFiles + 9 do
  begin
    Put(Format('gross\a\m%.3d.sql', [mIndex]), Format('create table M%d (ID integer);', [mIndex]));
  end;
  mList := ListOf('gross\**\*.sql');
  Assert.AreEqual(cMaxSchemaFiles, Length(mList.Split([','])), 'höchstens cMaxSchemaFiles');
  Assert.IsTrue(Pos('gross\kunde.sql', mList) > 0, 'Datei im Ordner vor "**" bleibt');
  Assert.IsTrue(Pos('gross\a\m000.sql', mList) > 0, 'zuerst gefundene aus a');
  Assert.IsFalse(Pos(Format('gross\a\m%.3d.sql', [cMaxSchemaFiles + 9]), mList) > 0, 'die letzten aus a fallen weg');
  // Danach nach dem ganzen Pfad geordnet: a\… vor kunde.sql.
  Assert.IsTrue(mList.EndsWith('gross\kunde.sql'), 'geordnet');
end;

procedure TSqlSchemaDeepFolderTests.ManyEntriesAskToGoOn;
var
  mIndex, mCalls, mCount: Integer;
  mList: string;
begin
  for mIndex := 0 to 149 do
  begin
    Put(Format('viele\f%.3d.sql', [mIndex]), 'create table F (ID integer);');
  end;
  Put('tief\a-kopf.sql', 'create table KOPF (ID integer);');
  for mIndex := 0 to 99 do
  begin
    Put(Format('tief\sub\d%.3d\x.sql', [mIndex]), 'create table X (ID integer);');
  end;
  // Einfache Maske: Nein nach 64 Einträgen, es bleiben die bis dahin gefundenen.
  mList := ListUntilOf('viele\*.sql', 0, mCalls);
  mCount := Length(mList.Split([',']));
  Assert.IsTrue((mList <> '') and (mCount <= 64), Format('%d Dateien', [mCount]));
  Assert.AreEqual(1, mCalls, 'Frage nach 64 Einträgen');
  Assert.AreEqual(150, Length(ListUntilOf('viele\*.sql', MaxInt, mCalls).Split([','])), 'ohne Abbruch alle');
  Assert.AreEqual(2, mCalls, 'nach 64 und 128 Einträgen');
  // "**": in sub je eine Frage beim Listen der Dateien und der Unterordner, dazu je Ordner außer dem ersten.
  Assert.AreEqual(101, Length(ListUntilOf('tief\**\*.sql', MaxInt, mCalls).Split([','])), 'ohne Abbruch alle');
  Assert.AreEqual(1 + 2 + 100, mCalls, 'Fragen ohne Abbruch');
  // Nein beim Sammeln der Unterordner von sub: nur die Datei im Ordner vor "**".
  Assert.AreEqual('tief\a-kopf.sql', ListUntilOf('tief\**\*.sql', 2, mCalls), 'Abbruch unter den Unterordnern');
  Assert.AreEqual(3, mCalls, 'keine Frage nach False');
end;

/// <summary>Zugriff im Speicher: ListUntil liefert je Frage mit True eine weitere Datei (bis AGoOn False sagt),
/// AStarted wird beim Beginn gesetzt; jede Datei enthält die Tabelle LISTE.</summary>
function EndlessAccess(const AStarted: TProc): TSqlSchemaFileAccess;
begin
  Result.List := nil;
  Result.ListUntil :=
    function(const APattern: string; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>
    begin
      Result := nil;
      AStarted();
      while AGoOn() do
      begin
        if Length(Result) < 3 then
        begin
          Result := Result + [Format('C:\Schema\liste%d.sql', [Length(Result)])];
        end;
        Sleep(5);
      end;
    end;
  Result.Stamp :=
    function(const AFileName: string; out AStamp: string; out ASize: Int64): Boolean
    begin
      AStamp := '1';
      ASize := 40;
      Result := True;
    end;
  Result.Read :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := 'create table LISTE (ID integer);';
      Result := True;
    end;
end;

procedure TSqlSchemaDeepFolderTests.ListingStopsAtHalfAndReads;
var
  mFiles: TSqlSchemaFiles;
  mSchema: ISqlSchema;
  mTable: TSqlTable;
  mWatch: TStopwatch;
begin
  mFiles := TSqlSchemaFiles.Create(EndlessAccess(
    procedure
    begin
    end));
  try
    mWatch := TStopwatch.StartNew;
    mSchema := mFiles.Load(['C:\Schema\*.sql'], '');
    Assert.IsTrue(mWatch.ElapsedMilliseconds >= cMaxSchemaListMs, 'Auflisten bis zur Grenze');
    Assert.IsTrue(mWatch.ElapsedMilliseconds < cMaxSchemaLoadMs, Format('nicht die ganze Zeit: %d ms',
      [mWatch.ElapsedMilliseconds]));
    Assert.IsTrue(mSchema.TryTable('LISTE', mTable), 'gefundene Dateien gelesen');
    mSchema := nil;
  finally
    mFiles.Free;
  end;
end;

procedure TSqlSchemaDeepFolderTests.FreeStopsListing;
var
  mFiles: TSqlSchemaFiles;
  mStarted: Boolean;
  mWatch: TStopwatch;
begin
  mStarted := False;
  mFiles := TSqlSchemaFiles.Create(EndlessAccess(
    procedure
    begin
      mStarted := True;
    end));
  try
    // Erster Bedarf: Der Ladelauf beginnt im Hintergrund.
    Assert.IsNull(mFiles.Current(['C:\Schema\*.sql'], ''));
    mWatch := TStopwatch.StartNew;
    while not mStarted and (mWatch.ElapsedMilliseconds < 2000) do
    begin
      Sleep(5);
    end;
    Assert.IsTrue(mStarted, 'Auflisten begonnen');
  finally
    mWatch := TStopwatch.StartNew;
    mFiles.Free;
  end;
  Assert.IsTrue(mWatch.ElapsedMilliseconds < cMaxSchemaListMs div 2, Format('Free nach %d ms',
    [mWatch.ElapsedMilliseconds]));
end;

initialization
  TDUnitX.RegisterTestFixture(TSqlSchemaDeepFolderTests);

end.
