unit Shell.Workspace.Listings;

// Internals-Rolle Shell: Ordnerlisten und Dateizugriffe für Unit-Suche und Indexaufbau der Arbeitsbereiche.
// Die Listen der .pas- und .dcu-Dateien je Ordner teilen sich alle Projekte des Servers.

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Projects.UnitLookup,
  dpcc.Common.Index.ProjectFiles;

type
  /// <summary>.pas-Dateien (für uses-unit-not-found auch .dcu, #1016) je Ordner, geteilt von allen Projekten
  /// des Servers. Neu gelesen, wenn sich der Ordner geändert hat (Datei hinzugefügt oder entfernt).</summary>
  TSharedUnitListings = class
  private type
    TListing = record
      Stamp: TDateTime;
      Files: TArray<string>;
    end;
  private
    class var FLock: TObject;
    class var FListings: TDictionary<string, TListing>;
    class function Cached(const AKey: string; AStamp: TDateTime; out AFiles: TArray<string>): Boolean; static;
  public
    class constructor Create;
    class destructor Destroy;
    /// <summary>.pas-Dateien des Ordners.</summary>
    class function List(AFolder: string): TArray<string>; static;
    /// <summary>.pas- und .dcu-Dateien des Ordners.</summary>
    class function ListUnitFiles(AFolder: string): TArray<string>; static;
    class function Listed(const AFolder, APattern: string): TArray<string>; static;
    /// <summary>Leert die Listen. Für Tests: Je Testordner bliebe sonst ein Eintrag bis Programmende.</summary>
    class procedure Clear; static;
    /// <summary>List als Rückruf.</summary>
    class function ListFunc: TFunc<string, TArray<string>>; static;
    /// <summary>ListUnitFiles als Rückruf.</summary>
    class function ListUnitFilesFunc: TFunc<string, TArray<string>>; static;
  end;

  /// <summary>Stände von Ordnern außerhalb der beobachteten Wurzeln (L2): Suchpfade in anderen Repositories,
  /// Fremdquellen der Bibliothek, Zusatzordner und $(BDS) melden keine Ereignisse. Je Ordner merkt sich die Klasse
  /// einen Fingerabdruck aus Namen, Zeit und Größe der .pas-Dateien; ändert er sich, vergleicht Changes die Dateien
  /// mit dem Index. Auch der erste Blick vergleicht: Zwischen Aufbau und erstem Prüflauf meldet niemand Änderungen.
  /// Ein Stand gilt erst nach Commit; ein Ordner mit Lesefehler bleibt offen und wird beim nächsten Lauf wieder
  /// verglichen. Nicht threadsicher (ein Prüflauf zur Zeit).</summary>
  TShellFolderStamps = class
  private
    FPrints: TDictionary<string, string>;
    /// <summary>Stände des letzten Changes, die Commit übernimmt.</summary>
    FSeen: TDictionary<string, string>;
    /// <summary>Beginn der Beobachtung (UTC): Am ersten Blick gilt nur als neu, was danach entstanden ist.</summary>
    FStartedUtc: TDateTime;
    /// <summary>Vergleicht die .pas-Dateien von AFolder mit AIndex; False bei Lesefehler oder Abbruch.</summary>
    function CompareFolder(const AFolder: string; AFirst: Boolean; const AIndex: ISymbolIndex;
      const AFileSystem: IIndexFileSystem; const ACancelled: TFunc<Boolean>; AList: TList<TFileChange>): Boolean;
    /// <summary>Datei nach Beginn der Beobachtung angelegt oder geschrieben?</summary>
    function IsFresh(const AFileName: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Fingerabdruck von AFolder ('' wenn er fehlt).</summary>
    class function PrintOf(const AFolder: string): string; static;
    /// <summary>Änderungen in AFolders gegen AIndex: neue, geänderte (anderer Stand, wie
    /// TIndexBuilder.SourceStampOf über AFileSystem) und gelöschte .pas-Dateien. Verglichen wird ein Ordner beim
    /// ersten Blick und wenn sich sein Fingerabdruck geändert hat. Am ersten Blick gilt eine dem Index unbekannte
    /// Datei nur als neu, wenn sie seit dem Anlegen dieses Objekts entstanden ist: Ältere hat der Aufbau gesehen
    /// (ausgeschlossen, noch nicht eingelesen), sie alle zu melden hieße die Bibliothek einzulesen. ACancelled
    /// bricht ab (Ergebnis leer, nichts gilt). Die gesehenen Stände übernimmt erst Commit.</summary>
    function Changes(const AFolders: TArray<string>; const AIndex: ISymbolIndex;
      const AFileSystem: IIndexFileSystem; const ACancelled: TFunc<Boolean> = nil): TArray<TFileChange>;
    /// <summary>Die Stände des letzten Changes gelten: Seine Änderungen sind weitergegeben (oder es gab keine).
    /// Ohne Commit vergleicht der nächste Lauf dieselben Ordner noch einmal.</summary>
    procedure Commit;
    /// <summary>Gemerkte Ordner (Tests).</summary>
    function Count: Integer;
  end;

  /// <summary>Dateizugriffe als Rückrufe für Unit-Suche, Projektleser und Indexaufbau; nicht lesbare Ordner und
  /// Dateien tragen nichts bei.</summary>
  TShellFileAccess = class
  public
    /// <summary>Unterordner von AFolder, ungeteilt.</summary>
    class function Folders(AFolder: string): TArray<string>; static;
    /// <summary>.pas-Dateien von AFolder, ungeteilt (#648: alle Units der Such- und Bibliothekspfade).</summary>
    class function PasFiles(const AFolder: string): TArray<string>; static;
    class function Exists(AFileName: string): Boolean; static;
    /// <summary>Text der Datei in ihrer Kodierung; False, wenn sie fehlt oder nicht lesbar ist.</summary>
    class function ReadText(const AFileName: string; out AText: string): Boolean; static;
    // Als Rückrufe: Free Pascal bricht beim Zuweisen statischer Klassenmethoden einer anderen Unit an
    // Methodenreferenzen intern ab (EListError); eine anonyme Methode je Rückruf umgeht das.
    class function FoldersFunc: TFunc<string, TArray<string>>; static;
    class function PasFilesFunc: TIndexListUnits; static;
    class function ExistsFunc: TFunc<string, Boolean>; static;
    class function ReadTextFunc: TUnitLookupReadText; static;
  end;

implementation

uses
  System.IOUtils,
  System.DateUtils,
  System.Hash,
  dpcc.Common.Index.Builder,
  dpcc.Common.Documents.FileEncoding;

{ TShellFolderStamps }

constructor TShellFolderStamps.Create;
begin
  inherited Create;
  FPrints := TDictionary<string, string>.Create;
  FSeen := TDictionary<string, string>.Create;
  FStartedUtc := TTimeZone.Local.ToUniversalTime(Now);
end;

destructor TShellFolderStamps.Destroy;
begin
  FSeen.Free;
  FPrints.Free;
  inherited;
end;

procedure TShellFolderStamps.Commit;
var
  mPair: TPair<string, string>;
begin
  for mPair in FSeen do
  begin
    FPrints.AddOrSetValue(mPair.Key, mPair.Value);
  end;
  FSeen.Clear;
end;

function TShellFolderStamps.IsFresh(const AFileName: string): Boolean;
begin
  try
    // Auch die Anlagezeit: Eine hineinkopierte Datei behält ihre alte Schreibzeit.
    Result := (TFile.GetCreationTimeUtc(AFileName) >= FStartedUtc) or
      (TFile.GetLastWriteTimeUtc(AFileName) >= FStartedUtc);
  except
    on Exception do
      Result := False;
  end;
end;

function TShellFolderStamps.CompareFolder(const AFolder: string; AFirst: Boolean; const AIndex: ISymbolIndex;
  const AFileSystem: IIndexFileSystem; const ACancelled: TFunc<Boolean>; AList: TList<TFileChange>): Boolean;
var
  mFileName: string;
  mStamp: Int64;
  mUnit: TUnitIndex;
begin
  Result := True;
  for mFileName in TShellFileAccess.PasFiles(AFolder) do
  begin
    if Assigned(ACancelled) and ACancelled() then
    begin
      Exit(False);
    end;
    if not AIndex.FindHeader(mFileName, mUnit) then
    begin
      if not AFirst or IsFresh(mFileName) then
      begin
        AList.Add(TFileChange.Create(mFileName, TFileChangeKind.Created));
      end;
    end
    else if not TIndexBuilder.SourceStampOf(AFileSystem, mFileName, mStamp) then
    begin
      // Nicht lesbar (gesperrt, gerade ersetzt): Der Ordner bleibt offen, der nächste Lauf vergleicht ihn wieder.
      Result := False;
    end
    else if mStamp <> mUnit.Stamp then
    begin
      AList.Add(TFileChange.Create(mFileName, TFileChangeKind.Changed));
    end;
  end;
end;

function TShellFolderStamps.Count: Integer;
begin
  Result := FPrints.Count;
end;

class function TShellFolderStamps.PrintOf(const AFolder: string): string;
var
  mSearch: TSearchRec;
  mText: TStringBuilder;
  mCount: Integer;
begin
  Result := '';
  mCount := 0;
  mText := TStringBuilder.Create;
  try
    if FindFirst(IncludeTrailingPathDelimiter(AFolder) + '*.pas', faAnyFile, mSearch) = 0 then
    try
      repeat
        mText.Append(LowerCase(mSearch.Name)).Append('|').Append(mSearch.TimeStamp).Append('|').Append(mSearch.Size)
          .Append(';');
        Inc(mCount);
      until FindNext(mSearch) <> 0;
    finally
      FindClose(mSearch);
    end;
    if mCount > 0 then
    begin
      Result := IntToStr(mCount) + '#' + THashSHA1.GetHashString(mText.ToString);
    end;
  finally
    mText.Free;
  end;
end;

function TShellFolderStamps.Changes(const AFolders: TArray<string>; const AIndex: ISymbolIndex;
  const AFileSystem: IIndexFileSystem; const ACancelled: TFunc<Boolean>): TArray<TFileChange>;
var
  mFolder, mKey, mPrint, mKnown: string;
  mFirst, mCancelled: Boolean;
  mCatalog: TCatalogUnit;
  mCompared: TList<string>;
  mList: TList<TFileChange>;
begin
  Result := nil;
  FSeen.Clear;
  mCancelled := False;
  mCompared := TList<string>.Create;
  mList := TList<TFileChange>.Create;
  try
    for mFolder in AFolders do
    begin
      mCancelled := Assigned(ACancelled) and ACancelled();
      if mCancelled then
      begin
        Break;
      end;
      mKey := AnsiUpperCase(ExcludeTrailingPathDelimiter(mFolder));
      if mCompared.Contains(mKey) then
      begin
        Continue;
      end;
      mPrint := PrintOf(mFolder);
      mFirst := not FPrints.TryGetValue(mKey, mKnown);
      if not mFirst and (mKnown = mPrint) then
      begin
        Continue;
      end;
      if mFirst and (mPrint = '') then
      begin
        // Am ersten Blick leer, fehlend oder nicht erreichbar (Netzlaufwerk): nur merken, sonst verlöre der Index
        // die Units eines Ordners, der gerade nicht da ist.
        FSeen.AddOrSetValue(mKey, mPrint);
        Continue;
      end;
      mCompared.Add(mKey);
      if CompareFolder(ExcludeTrailingPathDelimiter(mFolder), mFirst, AIndex, AFileSystem, ACancelled, mList) then
      begin
        FSeen.AddOrSetValue(mKey, mPrint);
      end;
    end;
    // Gelöschte: Units des Index in einem verglichenen Ordner, deren Datei fehlt.
    if not mCancelled and (mCompared.Count > 0) then
    begin
      for mCatalog in AIndex.CatalogUnits do
      begin
        if mCompared.Contains(AnsiUpperCase(ExtractFileDir(mCatalog.FileName))) and not FileExists(mCatalog.FileName) then
        begin
          mList.Add(TFileChange.Create(mCatalog.FileName, TFileChangeKind.Deleted));
        end;
      end;
    end;
    mCancelled := mCancelled or (Assigned(ACancelled) and ACancelled());
    if mCancelled then
    begin
      // Abgebrochen: Nichts gilt, auch die schon verglichenen Ordner nicht.
      FSeen.Clear;
    end
    else
    begin
      Result := mList.ToArray;
    end;
  finally
    mList.Free;
    mCompared.Free;
  end;
end;

{ TSharedUnitListings }

class constructor TSharedUnitListings.Create;
begin
  FLock := TObject.Create;
  FListings := TDictionary<string, TListing>.Create;
end;

class destructor TSharedUnitListings.Destroy;
begin
  FListings.Free;
  FLock.Free;
end;

class procedure TSharedUnitListings.Clear;
begin
  TMonitor.Enter(FLock);
  try
    FListings.Clear;
  finally
    TMonitor.Exit(FLock);
  end;
end;

class function TSharedUnitListings.List(AFolder: string): TArray<string>;
begin
  Result := Listed(AFolder, '*.pas');
end;

class function TSharedUnitListings.ListUnitFiles(AFolder: string): TArray<string>;
begin
  Result := Listed(AFolder, '*.pas') + Listed(AFolder, '*.dcu');
end;

class function TSharedUnitListings.Cached(const AKey: string; AStamp: TDateTime; out AFiles: TArray<string>): Boolean;
var
  mListing: TListing;
begin
  TMonitor.Enter(FLock);
  try
    Result := FListings.TryGetValue(AKey, mListing) and (mListing.Stamp = AStamp);
    AFiles := mListing.Files;
  finally
    TMonitor.Exit(FLock);
  end;
end;

class function TSharedUnitListings.Listed(const AFolder, APattern: string): TArray<string>;
var
  mKey: string;
  mListing: TListing;
begin
  Result := nil;
  try
    if not TDirectory.Exists(AFolder) then
    begin
      Exit;
    end;
    mListing.Stamp := TDirectory.GetLastWriteTime(AFolder);
    mKey := AnsiLowerCase(ExcludeTrailingPathDelimiter(AFolder)) + '|' + APattern;
    if Cached(mKey, mListing.Stamp, Result) then
    begin
      Exit;
    end;
    mListing.Files := TDirectory.GetFiles(AFolder, APattern);
    TMonitor.Enter(FLock);
    try
      FListings.AddOrSetValue(mKey, mListing);
    finally
      TMonitor.Exit(FLock);
    end;
    Result := mListing.Files;
  except
    // Nicht lesbare Ordner (Rechte, Netzlaufwerk) tragen nichts bei.
    on Exception do
      Result := nil;
  end;
end;

class function TSharedUnitListings.ListFunc: TFunc<string, TArray<string>>;
begin
  Result :=
    function(AFolder: string): TArray<string>
    begin
      Result := List(AFolder);
    end;
end;

class function TSharedUnitListings.ListUnitFilesFunc: TFunc<string, TArray<string>>;
begin
  Result :=
    function(AFolder: string): TArray<string>
    begin
      Result := ListUnitFiles(AFolder);
    end;
end;

{ TShellFileAccess }

class function TShellFileAccess.FoldersFunc: TFunc<string, TArray<string>>;
begin
  Result :=
    function(AFolder: string): TArray<string>
    begin
      Result := Folders(AFolder);
    end;
end;

class function TShellFileAccess.PasFilesFunc: TIndexListUnits;
begin
  Result :=
    function(const AFolder: string): TArray<string>
    begin
      Result := PasFiles(AFolder);
    end;
end;

class function TShellFileAccess.ExistsFunc: TFunc<string, Boolean>;
begin
  Result :=
    function(AFileName: string): Boolean
    begin
      Result := Exists(AFileName);
    end;
end;

class function TShellFileAccess.ReadTextFunc: TUnitLookupReadText;
begin
  Result :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := ReadText(AFileName, AText);
    end;
end;

class function TShellFileAccess.Folders(AFolder: string): TArray<string>;
begin
  Result := nil;
  try
    if TDirectory.Exists(AFolder) then
    begin
      Result := TDirectory.GetDirectories(AFolder);
    end;
  except
    on Exception do
      Result := nil;
  end;
end;

class function TShellFileAccess.PasFiles(const AFolder: string): TArray<string>;
begin
  Result := nil;
  try
    if TDirectory.Exists(AFolder) then
    begin
      Result := TDirectory.GetFiles(AFolder, '*.pas');
    end;
  except
    // Nicht lesbare Ordner (Rechte, Netzlaufwerk) tragen nichts bei.
    on Exception do
      Result := nil;
  end;
end;

class function TShellFileAccess.Exists(AFileName: string): Boolean;
begin
  Result := FileExists(AFileName);
end;

class function TShellFileAccess.ReadText(const AFileName: string; out AText: string): Boolean;
var
  mFormat: TFileFormat;
begin
  Result := FileExists(AFileName);
  AText := '';
  if Result then
  try
    AText := TFileEncoding.LoadFromFile(AFileName, mFormat);
  except
    on Exception do
      Result := False;
  end;
end;

end.
