unit dpcc.Common.Editing.SqlSchemaFiles;

// Laden und Zwischenspeichern der Schemadateien aus completion.schemaFiles (Zerlegen: dpcc.Common.Editing.SqlSchema).
//
// Nie auf dem Weg einer Vorschlagsanfrage: Current liefert sofort das zuletzt geladene Schema zu Mustern und Wurzel
// (nil, solange keins da ist; dann verhält sich dpcc wie ohne Einstellung) und stößt bei Bedarf einen Ladelauf in
// einem eigenen Thread an: beim ersten Bedarf und danach höchstens alle cSchemaRecheckMs, um Änderungen zu sehen.
// Gelesen wird nur eine Datei, deren Änderungszeit oder Größe sich geändert hat; die übrigen kommen aus dem
// Zwischenspeicher. Technik wie beim Sichern der Nutzungsdaten im Index (TIndexService): ein Thread ohne
// FreeOnTerminate, freigegeben beim nächsten Anstoß bzw. in Destroy nach WaitFor; immer nur einer zur Zeit.
// Grenzen: cMaxSchemaFileBytes je Datei, cMaxSchemaFiles Dateien, cMaxSchemaLoadMs je Lauf. Davon darf das Auflisten
// höchstens cMaxSchemaListMs brauchen (geprüft vor jedem weiteren Ordner und alle cGoOnEvery Einträge eines Ordners,
// ebenso das Herunterfahren); was bis dahin gefunden ist, wird gelesen. Das Lesen bekommt den Rest, mindestens
// cMaxSchemaLoadMs - cMaxSchemaListMs.
//
// Muster: Pfade mit * und ? im Dateinamen (nicht in Ordnernamen), "/" oder "\", relativ zur Wurzel (Projektordner,
// sonst Wurzel des Arbeitsbereichs, ohne beide der Arbeitsordner des Servers) oder absolut. Ein Ordner "**" (einmal
// je Muster) steht für den Ordner davor und alle Unterordner beliebiger Tiefe ("sql/**/*.sql"); dabei höchstens
// cMaxSchemaFolders Ordner bis zur Tiefe cMaxSchemaDepth, ohne versteckte Ordner (Name mit "." am Anfang), ohne
// __history und __recovery und ohne Verknüpfungen. Bei "**" werden die Dateien schon beim Gang durch die Ordner
// gelistet (Breite zuerst): der Ordner davor zuerst und ohne Rückfrage, dann Ebene für Ebene. Sind es mehr als
// cMaxSchemaFiles, bleiben die zuerst gefundenen. Die Dateien eines Musters zählen danach nach dem ganzen Pfad
// geordnet; bei gleichem Tabellennamen gewinnt die zuletzt gelistete Datei.

interface

uses
  System.SysUtils,
  System.Classes,
  System.Diagnostics,
  System.Generics.Collections,
  dpcc.Common.Editing.SqlSchema;

const
  /// <summary>Größere Schemadateien liest dpcc nicht.</summary>
  cMaxSchemaFileBytes = 4 * 1024 * 1024;
  /// <summary>Höchstens so viele Dateien aus allen Mustern zusammen; weitere entfallen.</summary>
  cMaxSchemaFiles = 200;
  /// <summary>Gesamtzeit eines Ladelaufs; danach entfallen die übrigen Dateien bis zum nächsten Lauf.</summary>
  cMaxSchemaLoadMs = 3000;
  /// <summary>Höchstens so viel von cMaxSchemaLoadMs darf das Auflisten der Dateien brauchen; der Rest bleibt dem
  /// Lesen.</summary>
  cMaxSchemaListMs = cMaxSchemaLoadMs div 2;
  /// <summary>Frühestens nach dieser Zeit prüft dpcc die Dateien erneut auf Änderungen.</summary>
  cSchemaRecheckMs = 3000;
  /// <summary>So viele Kombinationen aus Mustern und Wurzel (etwa mehrere Projekte) hält der Zwischenspeicher.
  /// </summary>
  cMaxSchemaSets = 8;
  /// <summary>Höchstens so viele Ordner durchsucht ein Muster mit "**" (der Ordner davor zählt mit).</summary>
  cMaxSchemaFolders = 2000;
  /// <summary>So tief steigt "**" höchstens in Unterordner hinab.</summary>
  cMaxSchemaDepth = 16;
  /// <summary>Ordnername für beliebig tiefe Unterordner in completion.schemaFiles.</summary>
  cDeepFolders = '**';
  /// <summary>Beim Auflisten fragt dpcc innerhalb eines Ordners nach so vielen Einträgen, ob es weitergehen soll.
  /// </summary>
  cGoOnEvery = 64;

type
  /// <summary>Dateien zu einem absoluten Muster, nach Namen geordnet; leer ohne Treffer.</summary>
  TSqlSchemaListFunc = reference to function(const APattern: string): TArray<string>;
  /// <summary>Weiter auflisten? False, wenn die Zeit fürs Auflisten um ist oder dpcc herunterfährt.</summary>
  TSqlSchemaGoOnFunc = reference to function: Boolean;
  /// <summary>Wie TSqlSchemaListFunc; fragt vor jedem weiteren Ordner und alle cGoOnEvery Einträge eines Ordners
  /// AGoOn und liefert nach False die bis dahin gefundenen Dateien.</summary>
  TSqlSchemaListUntilFunc = reference to function(const APattern: string;
    const AGoOn: TSqlSchemaGoOnFunc): TArray<string>;
  /// <summary>Änderungsstand (Zeit und Größe) als Text und Größe in Bytes; False, wenn die Datei fehlt.</summary>
  TSqlSchemaStampFunc = reference to function(const AFileName: string; out AStamp: string;
    out ASize: Int64): Boolean;
  /// <summary>Text der Datei; False, wenn sie nicht lesbar ist.</summary>
  TSqlSchemaReadFunc = reference to function(const AFileName: string; out AText: string): Boolean;

  /// <summary>Zugriff auf Dateien beim Laden; Tests setzen Dateien im Speicher.</summary>
  TSqlSchemaFileAccess = record
    /// <summary>Ohne ListUntil; List von der Platte hört nach cMaxSchemaListMs auf.</summary>
    List: TSqlSchemaListFunc;
    /// <summary>Gesetzt, nimmt Load diese statt List (Zeit und Herunterfahren vor jedem weiteren Ordner und alle
    /// cGoOnEvery Einträge geprüft).</summary>
    ListUntil: TSqlSchemaListUntilFunc;
    Stamp: TSqlSchemaStampFunc;
    Read: TSqlSchemaReadFunc;
    /// <summary>Von der Platte: Platzhalter nur im Dateinamen, dazu einmal "**" als Ordner, höchstens
    /// cMaxSchemaFiles Treffer je Muster; Text mit erkannter Kodierung (BOM, UTF-8, sonst ANSI).</summary>
    class function Disk: TSqlSchemaFileAccess; static;
  end;

  /// <summary>Schemata zu Mustern und Wurzel, im Hintergrund geladen. Current ist aus mehreren Threads aufrufbar.
  /// </summary>
  TSqlSchemaFiles = class
  private type
    TFileEntry = record
      Stamp: string;
      Tables: TArray<TSqlTable>;
    end;
    TSchemaSet = record
      Schema: ISqlSchema;
      CheckedAt: UInt64;
    end;
  private
    FAccess: TSqlSchemaFileAccess;
    /// <summary>Schützt FSets, FThread und FStopping.</summary>
    FLock: TObject;
    FSets: TDictionary<string, TSchemaSet>;
    FThread: TThread;
    FStopping: Boolean;
    /// <summary>Ein Ladelauf zur Zeit; schützt FFiles.</summary>
    FLoadLock: TObject;
    /// <summary>Großgeschriebener Pfad → Stand und Tabellen der Datei.</summary>
    FFiles: TDictionary<string, TFileEntry>;
    function Stopping: Boolean;
    function ListFiles(const APatterns: TArray<string>; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>;
    function StartLoad(const APatterns: TArray<string>; const ARoot: string): TThread;
    procedure Publish(const AKey: string; const ASchema: ISqlSchema);
  public
    /// <summary>Mit Dateien von der Platte.</summary>
    constructor Create; overload;
    constructor Create(const AAccess: TSqlSchemaFileAccess); overload;
    /// <summary>Hält einen laufenden Ladelauf an und wartet auf ihn.</summary>
    destructor Destroy; override;
    /// <summary>Schema zu APatterns (completion.schemaFiles) und ARoot, ohne zu warten: das zuletzt geladene bzw.
    /// nil, solange keins da ist oder APatterns leer ist. Stößt beim ersten Bedarf und danach höchstens alle
    /// cSchemaRecheckMs einen Ladelauf im Hintergrund an.</summary>
    function Current(const APatterns: TArray<string>; const ARoot: string): ISqlSchema;
    /// <summary>Lädt im aufrufenden Thread (Ladethread und Tests): liest geänderte Dateien, nimmt die übrigen aus
    /// dem Zwischenspeicher und legt das Ergebnis für Current ab.</summary>
    function Load(const APatterns: TArray<string>; const ARoot: string): ISqlSchema;
    /// <summary>Wartet auf einen laufenden Ladelauf (Tests).</summary>
    procedure WaitForLoad;
    /// <summary>Absolute Muster: relative gegen ARoot (ohne Wurzel der Arbeitsordner), "/" wird "\", leere entfallen.
    /// </summary>
    class function Resolve(const APatterns: TArray<string>; const ARoot: string): TArray<string>; static;
    /// <summary>Passt AName auf AMask ("*" beliebig viele, "?" ein Zeichen, ohne Groß-/Kleinschreibung)?</summary>
    class function MatchesMask(const AName, AMask: string): Boolean; static;
  end;

implementation

uses
  System.StrUtils,
  System.Generics.Defaults,
  dpcc.Common.Documents.FileEncoding;

function HasWildcard(const AText: string): Boolean;
begin
  Result := (Pos('*', AText) > 0) or (Pos('?', AText) > 0);
end;

function DiskListUntil(const APattern: string; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>; forward;

/// <summary>Aufhören nach ASeen Einträgen eines Ordners? Alle cGoOnEvery Einträge fragt es AGoOn.</summary>
function StopsAt(ASeen: Integer; const AGoOn: TSqlSchemaGoOnFunc): Boolean;
begin
  Result := (ASeen mod cGoOnEvery = 0) and not AGoOn();
end;

function ByName(const AFiles: TArray<string>): TArray<string>;
begin
  Result := AFiles;
  TArray.Sort<string>(Result, TComparer<string>.Construct(
    function(const ALeft, ARight: string): Integer
    begin
      Result := CompareText(ALeft, ARight);
    end));
end;

/// <summary>Zerlegt APattern am Ordner "**": Teil davor (mit "\" am Ende) und danach. False ohne "**" als Ordner
/// (als Dateiname wirkt "**" wie "*"); ABase und ARest bleiben dann leer. Mehr als ein "**": True mit leerem ABase
/// (keine Treffer).</summary>
function SplitDeep(const APattern: string; out ABase, ARest: string): Boolean;
var
  mParts: TArray<string>;
  mIndex, mDeep: Integer;
begin
  ABase := '';
  ARest := '';
  mParts := APattern.Split([PathDelim]);
  mDeep := -1;
  for mIndex := 0 to High(mParts) - 1 do
  begin
    if mParts[mIndex] = cDeepFolders then
    begin
      if mDeep >= 0 then
      begin
        // Zweites "**": nicht unterstützt, keine Treffer.
        Exit(True);
      end;
      mDeep := mIndex;
    end;
  end;
  Result := mDeep >= 0;
  if not Result then
  begin
    Exit;
  end;
  for mIndex := 0 to mDeep - 1 do
  begin
    ABase := ABase + mParts[mIndex] + PathDelim;
  end;
  for mIndex := mDeep + 1 to High(mParts) do
  begin
    if ARest <> '' then
    begin
      ARest := ARest + PathDelim;
    end;
    ARest := ARest + mParts[mIndex];
  end;
end;

/// <summary>Wird ein Unterordner bei "**" übersprungen? Versteckte (Punkt am Anfang), __history, __recovery und
/// Verknüpfungen.</summary>
function SkipsFolder(const ARecord: TSearchRec): Boolean;
begin
  {$WARN SYMBOL_PLATFORM OFF}
  Result := ((ARecord.Attr and faDirectory) = 0) or ((ARecord.Attr and faSymLink) <> 0) or
    StartsStr('.', ARecord.Name) or SameText(ARecord.Name, '__history') or SameText(ARecord.Name, '__recovery');
  {$WARN SYMBOL_PLATFORM DEFAULT}
end;

/// <summary>Hängt die Unterordner von AFolders[AIndex] an (ohne die nach SkipsFolder), bis es cMaxSchemaFolders
/// sind; fragt alle cGoOnEvery Einträge AGoOn und hört bei False auf.</summary>
procedure AddSubFolders(var AFolders: TArray<string>; var ADepths: TArray<Integer>; AIndex: Integer;
  const AGoOn: TSqlSchemaGoOnFunc);
var
  mRecord: TSearchRec;
  mSeen: Integer;
begin
  if (Length(AFolders) >= cMaxSchemaFolders) or (FindFirst(AFolders[AIndex] + '*', faDirectory, mRecord) <> 0) then
  begin
    Exit;
  end;
  mSeen := 0;
  try
    repeat
      if not SkipsFolder(mRecord) then
      begin
        AFolders := AFolders + [AFolders[AIndex] + mRecord.Name + PathDelim];
        ADepths := ADepths + [ADepths[AIndex] + 1];
      end;
      Inc(mSeen);
    until (Length(AFolders) >= cMaxSchemaFolders) or StopsAt(mSeen, AGoOn) or (FindNext(mRecord) <> 0);
  finally
    FindClose(mRecord);
  end;
end;

/// <summary>Dateien zu "Ordner\**\Rest": Rest in ABase und seinen Unterordnern (Breite zuerst, höchstens
/// cMaxSchemaFolders bis zur Tiefe cMaxSchemaDepth); die Dateien jedes Ordners werden gleich beim Gang gelistet,
/// ABase zuerst und ohne Rückfrage. Vor jedem weiteren Ordner und alle cGoOnEvery Einträge fragt es AGoOn; nach
/// False bleiben die bis dahin gefundenen Dateien, ohne weitere Fragen. Mehr als cMaxSchemaFiles: die zuerst
/// gefundenen; danach nach dem ganzen Pfad geordnet.</summary>
function DeepList(const ABase, ARest: string; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>;
var
  mAsk, mGoOn: TSqlSchemaGoOnFunc;
  mStopped: Boolean;
  mFolders: TArray<string>;
  mDepths: TArray<Integer>;
  mIndex: Integer;
begin
  Result := nil;
  if (ABase = '') or (ARest = '') or HasWildcard(ABase) or not DirectoryExists(ABase) then
  begin
    Exit;
  end;
  // Nach dem ersten False fragt niemand mehr.
  mAsk := AGoOn;
  mStopped := False;
  mGoOn :=
    function: Boolean
    begin
      if not mStopped then
      begin
        mStopped := not mAsk();
      end;
      Result := not mStopped;
    end;
  mFolders := [ABase];
  mDepths := [0];
  mIndex := 0;
  try
    while (mIndex < Length(mFolders)) and (Length(Result) < cMaxSchemaFiles) do
    begin
      if (mIndex > 0) and not mGoOn() then
      begin
        Break;
      end;
      Result := Result + DiskListUntil(mFolders[mIndex] + ARest, mGoOn);
      if not mStopped and (mDepths[mIndex] < cMaxSchemaDepth) then
      begin
        AddSubFolders(mFolders, mDepths, mIndex, mGoOn);
      end;
      Inc(mIndex);
    end;
  except
    on Exception do
      Result := nil;
  end;
  // Erst in der Reihenfolge des Findens schneiden, dann ordnen: Der Ordner vor "**" fällt nicht weg.
  if Length(Result) > cMaxSchemaFiles then
  begin
    SetLength(Result, cMaxSchemaFiles);
  end;
  Result := ByName(Result);
end;

function DiskListUntil(const APattern: string; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>;
var
  mFolder, mMask, mBase, mRest: string;
  mRecord: TSearchRec;
  mSeen: Integer;
begin
  Result := nil;
  if SplitDeep(APattern, mBase, mRest) then
  begin
    Exit(DeepList(mBase, mRest, AGoOn));
  end;
  mFolder := ExtractFilePath(APattern);
  mMask := ExtractFileName(APattern);
  if HasWildcard(mFolder) or (mMask = '') then
  begin
    Exit;
  end;
  if not HasWildcard(mMask) then
  begin
    if FileExists(APattern) then
    begin
      Result := [APattern];
    end;
    Exit;
  end;
  mSeen := 0;
  try
    if FindFirst(mFolder + '*', faAnyFile, mRecord) = 0 then
    try
      repeat
        if ((mRecord.Attr and faDirectory) = 0) and TSqlSchemaFiles.MatchesMask(mRecord.Name, mMask) then
        begin
          Result := Result + [mFolder + mRecord.Name];
        end;
        Inc(mSeen);
      until (Length(Result) >= cMaxSchemaFiles) or StopsAt(mSeen, AGoOn) or (FindNext(mRecord) <> 0);
    finally
      FindClose(mRecord);
    end;
  except
    on Exception do
      Result := nil;
  end;
  Result := ByName(Result);
end;

/// <summary>DiskListUntil mit eigener Zeitgrenze cMaxSchemaListMs (TSqlSchemaFileAccess.List).</summary>
function DiskList(const APattern: string): TArray<string>;
var
  mWatch: TStopwatch;
begin
  mWatch := TStopwatch.StartNew;
  Result := DiskListUntil(APattern,
    function: Boolean
    begin
      Result := mWatch.ElapsedMilliseconds <= cMaxSchemaListMs;
    end);
end;

function DiskStamp(const AFileName: string; out AStamp: string; out ASize: Int64): Boolean;
var
  mRecord: TSearchRec;
begin
  AStamp := '';
  ASize := 0;
  Result := FindFirst(AFileName, faAnyFile, mRecord) = 0;
  if Result then
  try
    ASize := mRecord.Size;
    AStamp := FloatToStr(mRecord.TimeStamp) + '|' + IntToStr(ASize);
  finally
    FindClose(mRecord);
  end;
end;

function DiskRead(const AFileName: string; out AText: string): Boolean;
begin
  AText := '';
  try
    AText := TFileEncoding.LoadText(AFileName);
    Result := True;
  except
    on Exception do
      Result := False;
  end;
end;

/// <summary>Schlüssel des Zwischenspeichers zu Mustern und Wurzel.</summary>
function KeyOf(const APatterns: TArray<string>; const ARoot: string): string;
begin
  Result := AnsiUpperCase(ARoot + #1 + string.Join(#1, APatterns));
end;

{ TSqlSchemaFileAccess }

class function TSqlSchemaFileAccess.Disk: TSqlSchemaFileAccess;
begin
  Result.List := DiskList;
  Result.ListUntil := DiskListUntil;
  Result.Stamp := DiskStamp;
  Result.Read := DiskRead;
end;

{ TSqlSchemaFiles }

constructor TSqlSchemaFiles.Create;
begin
  Create(TSqlSchemaFileAccess.Disk);
end;

constructor TSqlSchemaFiles.Create(const AAccess: TSqlSchemaFileAccess);
begin
  inherited Create;
  FAccess := AAccess;
  FLock := TObject.Create;
  FLoadLock := TObject.Create;
  FSets := TDictionary<string, TSchemaSet>.Create;
  FFiles := TDictionary<string, TFileEntry>.Create;
end;

destructor TSqlSchemaFiles.Destroy;
begin
  System.TMonitor.Enter(FLock);
  try
    FStopping := True;
  finally
    System.TMonitor.Exit(FLock);
  end;
  WaitForLoad;
  FFiles.Free;
  FSets.Free;
  FLoadLock.Free;
  FLock.Free;
  inherited Destroy;
end;

function TSqlSchemaFiles.Stopping: Boolean;
begin
  System.TMonitor.Enter(FLock);
  try
    Result := FStopping;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

class function TSqlSchemaFiles.Resolve(const APatterns: TArray<string>; const ARoot: string): TArray<string>;
var
  mRoot, mPattern, mText: string;
begin
  Result := nil;
  mRoot := ARoot;
  if mRoot = '' then
  begin
    mRoot := GetCurrentDir;
  end;
  for mPattern in APatterns do
  begin
    mText := StringReplace(Trim(mPattern), '/', PathDelim, [rfReplaceAll]);
    if mText = '' then
    begin
      Continue;
    end;
    // Absolut: mit Laufwerk, UNC-Pfad oder "\" am Anfang.
    if (ExtractFileDrive(mText) = '') and (mText[1] <> PathDelim) then
    begin
      mText := IncludeTrailingPathDelimiter(mRoot) + mText;
    end;
    Result := Result + [ExpandFileName(mText)];
  end;
end;

class function TSqlSchemaFiles.MatchesMask(const AName, AMask: string): Boolean;
var
  mName, mMask: string;
  mN, mM, mStarM, mStarN: Integer;
begin
  mName := AnsiUpperCase(AName);
  mMask := AnsiUpperCase(AMask);
  mN := 1;
  mM := 1;
  mStarM := 0;
  mStarN := 0;
  while mN <= Length(mName) do
  begin
    if (mM <= Length(mMask)) and ((mMask[mM] = '?') or (mMask[mM] = mName[mN])) then
    begin
      Inc(mN);
      Inc(mM);
    end
    else if (mM <= Length(mMask)) and (mMask[mM] = '*') then
    begin
      // Stern merken; zunächst für null Zeichen.
      mStarM := mM;
      mStarN := mN;
      Inc(mM);
    end
    else if mStarM > 0 then
    begin
      // Der letzte Stern nimmt ein Zeichen mehr.
      mM := mStarM + 1;
      Inc(mStarN);
      mN := mStarN;
    end
    else
    begin
      Exit(False);
    end;
  end;
  while (mM <= Length(mMask)) and (mMask[mM] = '*') do
  begin
    Inc(mM);
  end;
  Result := mM > Length(mMask);
end;

function TSqlSchemaFiles.ListFiles(const APatterns: TArray<string>; const AGoOn: TSqlSchemaGoOnFunc): TArray<string>;
var
  mPattern, mFile: string;
  mListed: TArray<string>;
  mIndex: Integer;
begin
  Result := nil;
  for mPattern in APatterns do
  begin
    if not AGoOn() or (Length(Result) >= cMaxSchemaFiles) then
    begin
      Break;
    end;
    if Assigned(FAccess.ListUntil) then
    begin
      mListed := FAccess.ListUntil(mPattern, AGoOn);
    end
    else
    begin
      mListed := FAccess.List(mPattern);
    end;
    for mFile in mListed do
    begin
      // Doppelt gelistet: Es zählt die letzte Stelle.
      mIndex := IndexText(mFile, Result);
      if mIndex >= 0 then
      begin
        Delete(Result, mIndex, 1);
      end;
      Result := Result + [mFile];
    end;
  end;
  if Length(Result) > cMaxSchemaFiles then
  begin
    SetLength(Result, cMaxSchemaFiles);
  end;
end;

function TSqlSchemaFiles.Load(const APatterns: TArray<string>; const ARoot: string): ISqlSchema;
var
  mWatch, mReadWatch: TStopwatch;
  mFiles: TArray<string>;
  mTables: TArray<TSqlTable>;
  mFile, mKey, mStamp, mText: string;
  mSize, mListMs, mReadMs: Int64;
  mEntry: TFileEntry;
begin
  System.TMonitor.Enter(FLoadLock);
  try
    mWatch := TStopwatch.StartNew;
    mFiles := ListFiles(Resolve(APatterns, ARoot),
      function: Boolean
      begin
        Result := not Stopping and (mWatch.ElapsedMilliseconds <= cMaxSchemaListMs);
      end);
    // Das Lesen bekommt die übrige Zeit, mindestens aber seinen Anteil, auch wenn das Auflisten länger gebraucht hat.
    mListMs := mWatch.ElapsedMilliseconds;
    if mListMs > cMaxSchemaListMs then
    begin
      mListMs := cMaxSchemaListMs;
    end;
    mReadMs := cMaxSchemaLoadMs - mListMs;
    mReadWatch := TStopwatch.StartNew;
    if FFiles.Count > cMaxSchemaFiles * cMaxSchemaSets then
    begin
      FFiles.Clear;
    end;
    mTables := nil;
    for mFile in mFiles do
    begin
      if Stopping or (mReadWatch.ElapsedMilliseconds > mReadMs) then
      begin
        Break;
      end;
      if not FAccess.Stamp(mFile, mStamp, mSize) or (mSize > cMaxSchemaFileBytes) then
      begin
        Continue;
      end;
      mKey := AnsiUpperCase(mFile);
      if not FFiles.TryGetValue(mKey, mEntry) or (mEntry.Stamp <> mStamp) then
      begin
        if not FAccess.Read(mFile, mText) then
        begin
          Continue;
        end;
        mEntry.Stamp := mStamp;
        mEntry.Tables := TSqlSchemaScript.Parse(mText);
        FFiles.AddOrSetValue(mKey, mEntry);
      end;
      mTables := mTables + mEntry.Tables;
    end;
    Result := TSqlSchema.Create(mTables);
  finally
    System.TMonitor.Exit(FLoadLock);
  end;
  Publish(KeyOf(APatterns, ARoot), Result);
end;

procedure TSqlSchemaFiles.Publish(const AKey: string; const ASchema: ISqlSchema);
var
  mSet: TSchemaSet;
begin
  System.TMonitor.Enter(FLock);
  try
    if not FSets.TryGetValue(AKey, mSet) then
    begin
      mSet.CheckedAt := TThread.GetTickCount64;
    end;
    mSet.Schema := ASchema;
    FSets.AddOrSetValue(AKey, mSet);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TSqlSchemaFiles.StartLoad(const APatterns: TArray<string>; const ARoot: string): TThread;
var
  mPatterns: TArray<string>;
  mRoot: string;
begin
  mPatterns := Copy(APatterns);
  mRoot := ARoot;
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      TThread.NameThreadForDebugging('dpcc.SqlSchema');
      try
        Load(mPatterns, mRoot);
      except
        // Nie aus dem Thread heraus: Im IDE-Prozess fängt sonst niemand.
        on Exception do
          ;
      end;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

function TSqlSchemaFiles.Current(const APatterns: TArray<string>; const ARoot: string): ISqlSchema;
var
  mKey: string;
  mSet: TSchemaSet;
  mKnown: Boolean;
  mDone: TThread;
  mNow: UInt64;
begin
  Result := nil;
  if Length(APatterns) = 0 then
  begin
    Exit;
  end;
  mKey := KeyOf(APatterns, ARoot);
  mNow := TThread.GetTickCount64;
  mDone := nil;
  System.TMonitor.Enter(FLock);
  try
    mKnown := FSets.TryGetValue(mKey, mSet);
    if mKnown then
    begin
      Result := mSet.Schema;
    end;
    if (FThread <> nil) and FThread.Finished then
    begin
      mDone := FThread;
      FThread := nil;
    end;
    // Ein Lauf zur Zeit: beim ersten Bedarf sofort, danach höchstens alle cSchemaRecheckMs.
    if not FStopping and (FThread = nil) and (not mKnown or (mNow - mSet.CheckedAt >= cSchemaRecheckMs)) then
    begin
      if not mKnown and (FSets.Count >= cMaxSchemaSets) then
      begin
        FSets.Clear;
      end;
      mSet.Schema := Result;
      mSet.CheckedAt := mNow;
      FSets.AddOrSetValue(mKey, mSet);
      FThread := StartLoad(APatterns, ARoot);
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
  // Der vorige Lauf ist fertig (Finished); freigeben außerhalb der Sperre.
  mDone.Free;
end;

procedure TSqlSchemaFiles.WaitForLoad;
var
  mThread: TThread;
begin
  System.TMonitor.Enter(FLock);
  try
    mThread := FThread;
    FThread := nil;
  finally
    System.TMonitor.Exit(FLock);
  end;
  if mThread <> nil then
  begin
    mThread.WaitFor;
    mThread.Free;
  end;
end;

end.
