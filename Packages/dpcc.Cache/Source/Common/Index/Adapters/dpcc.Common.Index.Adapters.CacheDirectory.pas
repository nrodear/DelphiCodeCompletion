unit dpcc.Common.Index.Adapters.CacheDirectory;

// Cache-Ordner auf der Platte (#184, #492):
// - Ablage: <Wurzel>\Index\<IDE-Version>\<Projekt-Hash>\index-<Format>.dpccidx,
//   der Bibliotheks-Index getrennt unter <Wurzel>\Index\<IDE-Version>\Bibliothek\
//   <Hash>\index-<Format>.dpccidx. Die Wurzel ist %LOCALAPPDATA%\dpcc, mit der Umgebungsvariablen
//   DPCC_CACHE_ROOT ein eigener Ordner (Messprogramm, Tests).
// - Die Formatversion im Dateinamen trennt Server verschiedener dpcc-Versionen:
//   Laufen etwa ein installierter und ein neuer Server nebeneinander, schrieben
//   sie sonst abwechselnd dieselbe Datei, und jeder verwarf beim nächsten Start
//   den Cache des anderen („Formatversion 27 statt 29“) und baute alles neu auf.
//   Caches ohne Format im Namen (index.dpccidx) zählen beim Aufräumen mit.
// - Ältere Formate (Index-Inhalte L1): Ist ein Cache im aktuellen Format geschrieben, löscht
//   RemoveOlderFormats im selben Ordner die Dateien index-NN.dpccidx mit kleinerer Nummer samt
//   Sperrdatei, sofern keine andere Instanz sie sperrt. Andere Dateien bleiben.
// - Sperre je Cache-Datei über "<cache>.lock", offen gehalten ohne Mitbenutzung.
//   Öffnen mehrere Serverinstanzen dasselbe Projekt, schreibt nur die erste den
//   Cache; die anderen lesen ihn nur.
// - Zeichen des Aufbaus (G3) über "<cache>.aufbau.lock": Die schreibende Instanz
//   hält es nur, solange sie an einem Stand baut, bis der Cache geschrieben ist.
//   Eine lesende wartet nur dann auf sie (WriterBusy); eine untätige Instanz mit
//   fertigem Cache hält nur die Sperre. Endet ein Prozess, gibt das System beide
//   Dateien frei, ein Zeichen gilt also nie über einen Absturz hinaus.
// - Ein Name je Projektschlüssel, gleich für LSP- und MCP-Modus (#62).
// - Aufräumen auf eine Höchstgröße, älteste Caches zuerst; Caches im alten
//   Format (index-*.json direkt in der Wurzel) zählen mit und gehen zuerst.
// - Leeren auf Wunsch (Kommandozeile --clear-cache, Befehl „Index löschen“).
// - Verwaiste Caches löschen (index.removeOrphans): Neben jedem Projekt-Cache
//   steht in projekt.txt die Projektdatei (ohne Projektdatei der Arbeitsordner).
//   Fehlt sie, gelten die Projekt-Units aus dem Cache als Herkunft; die erste
//   noch vorhandene wird als projekt.txt nachgetragen, damit der Cache nur
//   einmal gelesen wird. Existiert nichts mehr davon, geht der Cache. Liegt die
//   Herkunft auf einem Laufwerk, das gerade fehlt (USB, Netz), bleibt er.
//   Caches im alten Format (index-*.json) liest keine Version mehr; sie gehen
//   immer. Ebenso die Datei des letzten Builds, wenn ihr Projekt fehlt.
// - Ungenutzte Caches löschen (index.cacheMaxAgeDays): Jedes Laden eines
//   Projekts erneuert benutzt.stamp neben Projekt- und Bibliotheks-Cache; als
//   letzte Benutzung gilt der jüngere Zeitpunkt von Cache und Marke. Dieselbe
//   Zeit ordnet auch das Aufräumen nach Größe.

interface

uses
  System.SysUtils,
  System.Classes;

type
  /// <summary>Zeichen „baut gerade an diesem Cache“ (G3). Done gibt es frei, einmal; ohne Done das Freigeben des
  /// letzten Verweises.</summary>
  IIndexBuildMark = interface
    ['{6B0D2F3E-8C41-4E57-9A1D-3F25C7E90B48}']
    procedure Done;
  end;

  TIndexCacheDirectory = class
  public const
    /// <summary>Caches bis Format 11 direkt in der Wurzel.</summary>
    cLegacyPattern = 'index-*.json';
    cCachePattern = '*.dpccidx';
    cIndexFolder = 'Index';
    cLibraryFolder = 'Bibliothek';
    /// <summary>Gemeinsame Caches der Suchpfad-Units (Speicher, Rückmeldung 01.11.2026).</summary>
    cSearchFolder = 'Suchpfade';
    /// <summary>Gemeinsame Caches der zusätzlichen Quellordner (L2, index.extraSourceFolders).</summary>
    cExtraFolder = 'Zusatzordner';
    /// <summary>Ordnername ohne bekannte Delphi-Version.</summary>
    cNoVersion = 'ohne-Delphi';
    cLockExtension = '.lock';
    /// <summary>Zeichen des Aufbaus (G3): "&lt;cache&gt;.aufbau.lock".</summary>
    cBuildingExtension = '.aufbau';
    /// <summary>Herkunft eines Projekt-Caches (Projektdatei oder Arbeitsordner), neben der Cache-Datei.</summary>
    cOriginFileName = 'projekt.txt';
    cBuildPattern = 'build-*.json';
    /// <summary>Zuletzt berechnete Architekturstände (#1367):
    /// &lt;Wurzel&gt;\Architektur\&lt;Hash&gt;\architecture-last.json.
    /// </summary>
    cArchitectureFolder = 'Architektur';
    cArchitectureFileName = 'architecture-last.json';
    /// <summary>Marke der letzten Benutzung neben jedem Cache.</summary>
    cUseMarkerFileName = 'benutzt.stamp';
    /// <summary>Umgebungsvariable mit einem eigenen Ordner statt %LOCALAPPDATA%\dpcc (Messprogramm, Tests).</summary>
    cRootVariable = 'DPCC_CACHE_ROOT';
  public
    /// <summary>Name der Cache-Datei mit der Formatversion (index-29.dpccidx), damit Server verschiedener
    /// Versionen sich die Caches nicht gegenseitig überschreiben.</summary>
    class function CacheFileName: string; static;
    /// <summary>Nach dem Schreiben von ACacheFile im aktuellen Format (L1): löscht im selben Ordner die Caches
    /// index-NN.dpccidx älterer Formate (NN kleiner als TIndexCache.cFormatVersion) samt ihrer Sperrdatei, wenn keine
    /// andere Instanz sie sperrt. Nur dieses Muster, nur dieser Ordner; nichts, wenn ACacheFile nicht
    /// CacheFileName heißt. Liefert die Zahl der gelöschten Caches.</summary>
    class function RemoveOlderFormats(const ACacheFile: string): Integer; static;
    /// <summary>Ordner der Caches und Logs des Servers: DPCC_CACHE_ROOT, sonst %LOCALAPPDATA%\dpcc (die Variable
    /// aus der Umgebung des Prozesses, ohne sie der Shell-Ordner).</summary>
    class function DefaultRoot: string; static;
    /// <summary>Kurzer, stabiler Hash (16 Hex-Zeichen, ohne Groß-/Kleinschreibung) eines Schlüssels.</summary>
    class function KeyHash(const AKey: string): string; static;
    /// <summary>Ordner für AIdeVersion (BDS-Version wie "37.0"; '' = ohne Installation).</summary>
    class function VersionFolder(const ARoot, AIdeVersion: string): string; static;
    /// <summary>Cache-Datei des Projekts zum Projektschlüssel (TIndexProjectFiles.Signature).
    /// Hängt nur an Version und Schlüssel, damit LSP- und MCP-Prozess denselben Cache teilen (#62).</summary>
    class function FileFor(const ARoot, AIdeVersion, ASignature: string): string; static;
    /// <summary>Gemeinsamer Bibliotheks-Cache (TIndexProjectFiles.LibrarySignature), getrennt vom Projekt.</summary>
    class function LibraryFileFor(const ARoot, AIdeVersion, ASignature: string): string; static;
    /// <summary>Gemeinsamer Cache der Suchpfad-Units aller Projekte mit gleicher ASignature (Suchpfade, Defines,
    /// Include-Pfade), getrennt vom Projekt.</summary>
    class function SearchFileFor(const ARoot, AIdeVersion, ASignature: string): string; static;
    /// <summary>Gemeinsamer Cache der zusätzlichen Quellordner (L2): &lt;Version&gt;\Zusatzordner\&lt;Hash&gt;\…
    /// </summary>
    class function ExtraFileFor(const ARoot, AIdeVersion, ASignature: string): string; static;
    /// <summary>Datei des letzten IDE-Builds für den Arbeitsordner AWorkspace (#556), gleich für LSP- und
    /// MCP-Prozess; bewusst kein Index-Cache, damit das Aufräumen sie nicht erfasst.</summary>
    class function BuildFileFor(const ARoot, AWorkspace: string): string; static;
    /// <summary>Zuletzt berechneter Architekturstand (#1367) zum Umfang AScopeKey (Projekt bzw. Projektgruppe,
    /// TArchitectureRequest.ScopeKey), gleich für LSP- und MCP-Prozess; außerhalb von Index, damit das Aufräumen
    /// der Index-Caches ihn nicht erfasst.</summary>
    class function ArchitectureFileFor(const ARoot, AScopeKey: string): string; static;
    /// <summary>Sperrt ACacheFile; nil, wenn eine andere Instanz sie hält. Freigeben hebt die Sperre auf.
    /// Hält dieser Prozess die Sperre schon (anderes Projekt der Gruppe), gleich nil, ohne die Datei zu öffnen.
    /// </summary>
    class function TryLock(const ACacheFile: string): TStream; static;
    /// <summary>True, wenn eine andere Instanz oder dieser Prozess ACacheFile gesperrt hat. Eigene Sperren
    /// beantwortet der Prozess selbst (#1479).</summary>
    class function IsLocked(const ACacheFile: string): Boolean; static;
    /// <summary>G3: Setzt das Zeichen „baut gerade an ACacheFile“ bis Done. Zeichen desselben Prozesses (ein neuer
    /// Aufbau, bevor der alte endet) teilen sich die offene Datei; sie bleibt offen, bis das letzte fertig ist.
    /// </summary>
    class function MarkBuilding(const ACacheFile: string): IIndexBuildMark; static;
    /// <summary>G3: Hält dieser oder ein anderer Prozess das Zeichen des Aufbaus von ACacheFile?</summary>
    class function IsBuilding(const ACacheFile: string): Boolean; static;
    /// <summary>G3: Lohnt es, auf ACacheFile zu warten? Nur wenn eine Instanz ihn sperrt und gerade daran baut; eine
    /// untätige mit fertigem Cache hält nur die Sperre.</summary>
    class function WriterBusy(const ACacheFile: string): Boolean; static;
    /// <summary>Löscht die ältesten Caches über AMaxBytes; liefert die Anzahl.</summary>
    class function Cleanup(const ARoot: string; AMaxBytes: Int64; const AKeep: string): Integer; overload; static;
    /// <summary>Wie oben mit mehreren eigenen Caches (Projekt und Bibliothek, #616).</summary>
    class function Cleanup(const ARoot: string; AMaxBytes: Int64; const AKeep: TArray<string>): Integer; overload;
      static;
    /// <summary>Löscht verwaiste Caches (Herkunft gelöscht) und Build-Dateien gelöschter Projekte; AKeep
    /// (eigene Caches) und gesperrte bleiben. Liefert die Anzahl.</summary>
    class function RemoveOrphans(const ARoot: string; const AKeep: TArray<string>): Integer; static;
    /// <summary>Schreibt die Herkunft (Projektdatei, sonst Arbeitsordner) neben ACacheFile, wenn sie sich
    /// ändert.</summary>
    class procedure WriteOrigin(const ACacheFile, AOrigin: string); static;
    /// <summary>Löscht Caches, die vor mehr als AMaxAgeDays Tagen zuletzt benutzt wurden (0 = keine); AKeep
    /// und gesperrte bleiben. Liefert die Anzahl.</summary>
    class function RemoveUnused(const ARoot: string; AMaxAgeDays: Integer; const AKeep: TArray<string>): Integer;
      static;
    /// <summary>Vermerkt die Benutzung von ACacheFile (benutzt.stamp).</summary>
    class procedure TouchUse(const ACacheFile: string); static;
    /// <summary>Letzte Benutzung: jüngerer Zeitpunkt von Cache und Marke.</summary>
    class function LastUse(const ACacheFile: string): TDateTime; static;
    /// <summary>Herkunft aus WriteOrigin; '' = unbekannt.</summary>
    class function ReadOrigin(const ACacheFile: string): string; static;
    /// <summary>True, wenn die Datei oder der Ordner existiert oder sein Laufwerk gerade fehlt (dann ist nichts
    /// entschieden).</summary>
    class function OriginExists(const APath: string): Boolean; static;
    /// <summary>Löscht alle nicht gesperrten Caches; liefert die Anzahl.</summary>
    class function Clear(const ARoot: string): Integer; static;
    /// <summary>Löscht die genannten Caches samt Sperrdatei, wenn keine andere Instanz sie hält.</summary>
    class function Remove(const AFiles: TArray<string>): Integer; static;
    /// <summary>Größe der vorhandenen Dateien in Byte.</summary>
    class function SizeOf(const AFiles: TArray<string>): Int64; static;
    /// <summary>Größe aller Index-Caches unter ARoot in Byte.</summary>
    class function TotalSize(const ARoot: string): Int64; static;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  System.JSON,
  System.Generics.Collections,
  System.SyncObjs,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.Cache,
  dpcc.Common.Index.CacheHousekeeping;

class function TIndexCacheDirectory.CacheFileName: string;
begin
  Result := Format('index-%d.dpccidx', [TIndexCache.cFormatVersion]);
end;

/// <summary>Formatnummer aus "index-NN.dpccidx"; False bei anderen Namen.</summary>
function FormatOfName(const AFileName: string; out AFormat: Integer): Boolean;
const
  cPrefix = 'index-';
  cSuffix = '.dpccidx';
var
  mName: string;
begin
  mName := ExtractFileName(AFileName);
  Result := StartsText(cPrefix, mName) and EndsText(cSuffix, mName) and
    TryStrToInt(Copy(mName, Length(cPrefix) + 1, Length(mName) - Length(cPrefix) - Length(cSuffix)), AFormat) and
    (AFormat >= 0);
end;

class function TIndexCacheDirectory.RemoveOlderFormats(const ACacheFile: string): Integer;
var
  mFolder, mFileName: string;
  mFormat: Integer;
begin
  Result := 0;
  if not SameText(ExtractFileName(ACacheFile), CacheFileName) then
  begin
    Exit;
  end;
  mFolder := ExtractFileDir(ACacheFile);
  try
    if (mFolder = '') or not TDirectory.Exists(mFolder) then
    begin
      Exit;
    end;
    for mFileName in TDirectory.GetFiles(mFolder, 'index-*' + ExtractFileExt(CacheFileName)) do
    begin
      if FormatOfName(mFileName, mFormat) and (mFormat < TIndexCache.cFormatVersion) and not IsLocked(mFileName) and
        System.SysUtils.DeleteFile(mFileName) then
      begin
        System.SysUtils.DeleteFile(mFileName + cLockExtension);
        System.SysUtils.DeleteFile(mFileName + cBuildingExtension + cLockExtension);
        Inc(Result);
      end;
    end;
  except
    // Aufräumen nach Kräften: Bleibt eine alte Datei liegen, entfernt sie das Aufräumen nach Alter oder Größe.
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      ;
  end;
end;

class function TIndexCacheDirectory.DefaultRoot: string;
var
  mLocal: string;
begin
  // Einstellbar (Messprogramm, Tests): DPCC_CACHE_ROOT ersetzt den ganzen Ordner, sonst gilt LOCALAPPDATA aus der
  // Umgebung. TPath.GetCachePath fragt den Shell-Ordner ab und übersah beides; so lasen Tests mit eigenem
  // LOCALAPPDATA den echten Bibliotheks-Cache und erneuerten dort Sperre und Benutzungsmarke.
  Result := Trim(GetEnvironmentVariable(cRootVariable));
  if Result <> '' then
  begin
    Exit(ExcludeTrailingPathDelimiter(Result));
  end;
  mLocal := Trim(GetEnvironmentVariable('LOCALAPPDATA'));
  if mLocal = '' then
  begin
    mLocal := TPath.GetCachePath;
  end;
  Result := TPath.Combine(mLocal, 'dpcc');
end;

// FNV-1a rechnet modulo 2^64: die Überlaufprüfung ist nur hier aus, danach wie vorher (#972).
{$IFOPT Q+}{$DEFINE DPCC_HASH_UEBERLAUF}{$Q-}{$ENDIF}
class function TIndexCacheDirectory.KeyHash(const AKey: string): string;
var
  mKey: string;
  mHash: UInt64;
  mIndex: Integer;
begin
  // FNV-1a mit 64 Bit über die UTF-16-Zeichen; GetHashCode ist nur 32 Bit und nicht über
  // Versionen hinweg zugesichert.
  mKey := AnsiUpperCase(AKey);
  mHash := UInt64($CBF29CE484222325);
  for mIndex := 1 to Length(mKey) do
  begin
    mHash := mHash xor Ord(mKey[mIndex]);
    mHash := mHash * UInt64($100000001B3);
  end;
  Result := IntToHex(Int64(mHash), 16);
end;
{$IFDEF DPCC_HASH_UEBERLAUF}{$Q+}{$UNDEF DPCC_HASH_UEBERLAUF}{$ENDIF}

function SafeFolderName(const AValue: string): string;
var
  mIndex: Integer;
begin
  Result := Trim(AValue);
  for mIndex := 1 to Length(Result) do
  begin
    if not CharInSet(Result[mIndex], ['0'..'9', 'A'..'Z', 'a'..'z', '.', '-', '_']) then
    begin
      Result[mIndex] := '_';
    end;
  end;
end;

class function TIndexCacheDirectory.VersionFolder(const ARoot, AIdeVersion: string): string;
var
  mName: string;
begin
  mName := SafeFolderName(AIdeVersion);
  if mName = '' then
  begin
    mName := cNoVersion;
  end;
  Result := TPath.Combine(TPath.Combine(ARoot, cIndexFolder), mName);
end;

class function TIndexCacheDirectory.FileFor(const ARoot, AIdeVersion, ASignature: string): string;
begin
  Result := TPath.Combine(TPath.Combine(VersionFolder(ARoot, AIdeVersion), KeyHash(ASignature)), CacheFileName);
end;

class function TIndexCacheDirectory.LibraryFileFor(const ARoot, AIdeVersion, ASignature: string): string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.Combine(VersionFolder(ARoot, AIdeVersion), cLibraryFolder),
    KeyHash(ASignature)), CacheFileName);
end;

class function TIndexCacheDirectory.SearchFileFor(const ARoot, AIdeVersion, ASignature: string): string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.Combine(VersionFolder(ARoot, AIdeVersion), cSearchFolder),
    KeyHash(ASignature)), CacheFileName);
end;

class function TIndexCacheDirectory.ExtraFileFor(const ARoot, AIdeVersion, ASignature: string): string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.Combine(VersionFolder(ARoot, AIdeVersion), cExtraFolder),
    KeyHash(ASignature)), CacheFileName);
end;

class function TIndexCacheDirectory.BuildFileFor(const ARoot, AWorkspace: string): string;
var
  mKey: string;
begin
  mKey := AnsiUpperCase(ExcludeTrailingPathDelimiter(AWorkspace.Replace('/', '\')));
  Result := TPath.Combine(ARoot, Format('build-%.8x.json', [Cardinal(mKey.GetHashCode)]));
end;

class function TIndexCacheDirectory.ArchitectureFileFor(const ARoot, AScopeKey: string): string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.Combine(ARoot, cArchitectureFolder), KeyHash(AScopeKey)),
    cArchitectureFileName);
end;

type
  /// <summary>Sperrdateien, die dieser Prozess offen hält (#1479). Das Aufräumen fragt bei jedem Projektstart
  /// alle Caches ab, ob sie gesperrt sind; in einer Projektgruppe hält der eigene Prozess die Sperren der schon
  /// gestarteten Projekte. Die Probe über die Datei schlägt dann nur fehl, kostet aber: Free Pascal wartet unter
  /// Linux bei belegter Sperre, bevor es aufgibt (gemessen 14 von 17 s bis „bereit“ bei 18 Projekten). Ist keine
  /// Sperre mehr gehalten, gibt Remove die Tabelle frei; sonst blieb sie nach dem Ende des Servers so groß wie beim
  /// höchsten Stand (Leckmonitor: 48 Byte je nach Zeitablauf).</summary>
  TIndexCacheHeldLocks = class
  strict private
    class var FLock: TObject;
    class var FFiles: TDictionary<string, Boolean>;
  public
    class constructor Create;
    class destructor Destroy;
    class function KeyOf(const ACacheFile: string): string; static;
    class function Held(const ACacheFile: string): Boolean; static;
    class procedure Add(const AKey: string); static;
    class procedure Remove(const AKey: string); static;
  end;

  /// <summary>Offene Sperrdatei; meldet sich in TIndexCacheHeldLocks an und beim Freigeben ab.</summary>
  TIndexCacheLockStream = class(TFileStream)
  strict private
    FKey: string;
  public
    constructor Create(const ACacheFile: string);
    destructor Destroy; override;
  end;

  /// <summary>Offene Datei eines Zeichens des Aufbaus und die Zahl der Zeichen dieses Prozesses dazu (G3).</summary>
  TIndexBuildMarkEntry = record
    Count: Integer;
    Stream: TStream;
  end;

  /// <summary>Zeichen des Aufbaus dieses Prozesses (G3), gezählt je Cache-Datei.</summary>
  TIndexBuildMarks = class
  strict private
    // Kritischer Abschnitt statt TMonitor: Dessen Ereignis bei Gedränge bliebe als Einmal-Belegung im Speicher.
    class var FLock: TCriticalSection;
    class var FEntries: TDictionary<string, TIndexBuildMarkEntry>;
  public
    class constructor Create;
    class destructor Destroy;
    /// <summary>Zählt ein Zeichen für ACacheFile; das erste öffnet die Datei. Liefert den Schlüssel.</summary>
    class function Acquire(const ACacheFile: string): string; static;
    /// <summary>Gibt ein Zeichen frei, wenn ADone noch False ist; das letzte schließt die Datei.</summary>
    class procedure Release(const AKey: string; var ADone: Boolean); static;
  end;

  TIndexBuildMark = class(TInterfacedObject, IIndexBuildMark)
  strict private
    FKey: string;
    FDone: Boolean;
  public
    constructor Create(const ACacheFile: string);
    destructor Destroy; override;
    procedure Done;
  end;

const
  /// <summary>So oft versucht Acquire die Datei des Zeichens zu öffnen: Eine Probe (IsBuilding) hält sie nur kurz.
  /// Hält sie ein anderer Prozess, der baut, kostet es höchstens cMarkAttempts * cMarkRetryMs.</summary>
  cMarkAttempts = 4;
  cMarkRetryMs = 5;

{ TIndexBuildMarks }

class constructor TIndexBuildMarks.Create;
begin
  FLock := TCriticalSection.Create;
  FEntries := TDictionary<string, TIndexBuildMarkEntry>.Create;
end;

class destructor TIndexBuildMarks.Destroy;
var
  mEntry: TIndexBuildMarkEntry;
begin
  for mEntry in FEntries.Values do
  begin
    mEntry.Stream.Free;
  end;
  FreeAndNil(FEntries);
  FreeAndNil(FLock);
end;

class function TIndexBuildMarks.Acquire(const ACacheFile: string): string;
var
  mEntry: TIndexBuildMarkEntry;
  mAttempt: Integer;
begin
  Result := TIndexCacheHeldLocks.KeyOf(ACacheFile);
  FLock.Enter;
  try
    if FEntries.TryGetValue(Result, mEntry) then
    begin
      Inc(mEntry.Count);
    end
    else
    begin
      mEntry.Count := 1;
      mEntry.Stream := nil;
      // Hält ein anderer Prozess die Datei nur für eine Probe, ist sie gleich wieder frei.
      for mAttempt := 1 to cMarkAttempts do
      begin
        mEntry.Stream := TIndexCacheDirectory.TryLock(ACacheFile + TIndexCacheDirectory.cBuildingExtension);
        if mEntry.Stream <> nil then
        begin
          Break;
        end;
        TThread.Sleep(cMarkRetryMs);
      end;
    end;
    FEntries.AddOrSetValue(Result, mEntry);
  finally
    FLock.Leave;
  end;
end;

class procedure TIndexBuildMarks.Release(const AKey: string; var ADone: Boolean);
var
  mEntry: TIndexBuildMarkEntry;
begin
  if FLock = nil then
  begin
    Exit;
  end;
  FLock.Enter;
  try
    if ADone then
    begin
      Exit;
    end;
    ADone := True;
    if not FEntries.TryGetValue(AKey, mEntry) then
    begin
      Exit;
    end;
    Dec(mEntry.Count);
    if mEntry.Count > 0 then
    begin
      FEntries.AddOrSetValue(AKey, mEntry);
      Exit;
    end;
    FEntries.Remove(AKey);
    // Wie bei TIndexCacheHeldLocks: ohne Zeichen die Bucket-Tabelle freigeben.
    if FEntries.Count = 0 then
    begin
      FEntries.Clear;
    end;
    mEntry.Stream.Free;
  finally
    FLock.Leave;
  end;
end;

{ TIndexBuildMark }

constructor TIndexBuildMark.Create(const ACacheFile: string);
begin
  inherited Create;
  FKey := TIndexBuildMarks.Acquire(ACacheFile);
end;

destructor TIndexBuildMark.Destroy;
begin
  Done;
  inherited Destroy;
end;

procedure TIndexBuildMark.Done;
begin
  TIndexBuildMarks.Release(FKey, FDone);
end;

{ TIndexCacheHeldLocks }

class constructor TIndexCacheHeldLocks.Create;
begin
  FLock := TObject.Create;
  FFiles := TDictionary<string, Boolean>.Create;
end;

class destructor TIndexCacheHeldLocks.Destroy;
begin
  // Eine Sperre, die erst nach dieser Unit freigegeben wird, meldet sich dann ins Leere ab (Remove prüft nil).
  FreeAndNil(FFiles);
  FreeAndNil(FLock);
end;

class function TIndexCacheHeldLocks.KeyOf(const ACacheFile: string): string;
begin
  Result := AnsiUpperCase(ExpandFileName(ACacheFile));
end;

class function TIndexCacheHeldLocks.Held(const ACacheFile: string): Boolean;
begin
  System.TMonitor.Enter(FLock);
  try
    Result := FFiles.ContainsKey(KeyOf(ACacheFile));
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

class procedure TIndexCacheHeldLocks.Add(const AKey: string);
begin
  System.TMonitor.Enter(FLock);
  try
    FFiles.AddOrSetValue(AKey, True);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

class procedure TIndexCacheHeldLocks.Remove(const AKey: string);
begin
  if FLock = nil then
  begin
    Exit;
  end;
  System.TMonitor.Enter(FLock);
  try
    FFiles.Remove(AKey);
    // Ohne Sperre die Bucket-Tabelle freigeben: Remove verkleinert sie nie, sie bliebe so groß wie beim höchsten
    // Stand gleichzeitig gehaltener Sperren (Projekte der Gruppe plus gemeinsame Caches beim Schreiben) über das Ende
    // des Servers hinaus belegt. Clear gibt sie frei (Delphi 12 und 13).
    if FFiles.Count = 0 then
    begin
      FFiles.Clear;
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

{ TIndexCacheLockStream }

constructor TIndexCacheLockStream.Create(const ACacheFile: string);
begin
  inherited Create(ACacheFile + TIndexCacheDirectory.cLockExtension, fmCreate or fmShareExclusive);
  // Erst nach dem Öffnen anmelden: Scheitert es, gehört die Sperre einem anderen.
  FKey := TIndexCacheHeldLocks.KeyOf(ACacheFile);
  TIndexCacheHeldLocks.Add(FKey);
end;

destructor TIndexCacheLockStream.Destroy;
begin
  // Abmelden vor dem Schließen: Danach darf eine Probe die Datei wieder öffnen.
  if FKey <> '' then
  begin
    TIndexCacheHeldLocks.Remove(FKey);
  end;
  inherited;
end;

class function TIndexCacheDirectory.TryLock(const ACacheFile: string): TStream;
begin
  if TIndexCacheHeldLocks.Held(ACacheFile) then
  begin
    Exit(nil);
  end;
  try
    ForceDirectories(ExtractFileDir(ACacheFile));
    Result := TIndexCacheLockStream.Create(ACacheFile);
  except
    on EStreamError do
      Result := nil;
    on EInOutError do
      Result := nil;
  end;
end;

class function TIndexCacheDirectory.IsLocked(const ACacheFile: string): Boolean;
var
  mLock: TStream;
begin
  if not FileExists(ACacheFile + cLockExtension) then
  begin
    Exit(False);
  end;
  if TIndexCacheHeldLocks.Held(ACacheFile) then
  begin
    Exit(True);
  end;
  mLock := TryLock(ACacheFile);
  Result := mLock = nil;
  mLock.Free;
end;

class function TIndexCacheDirectory.MarkBuilding(const ACacheFile: string): IIndexBuildMark;
begin
  Result := TIndexBuildMark.Create(ACacheFile);
end;

class function TIndexCacheDirectory.IsBuilding(const ACacheFile: string): Boolean;
begin
  Result := IsLocked(ACacheFile + cBuildingExtension);
end;

class function TIndexCacheDirectory.WriterBusy(const ACacheFile: string): Boolean;
begin
  Result := IsLocked(ACacheFile) and IsBuilding(ACacheFile);
end;

function CacheFiles(const ARoot: string): TArray<string>;
var
  mFolder: string;
begin
  Result := nil;
  if not TDirectory.Exists(ARoot) then
  begin
    Exit;
  end;
  Result := TDirectory.GetFiles(ARoot, TIndexCacheDirectory.cLegacyPattern);
  mFolder := TPath.Combine(ARoot, TIndexCacheDirectory.cIndexFolder);
  if TDirectory.Exists(mFolder) then
  begin
    Result := Result + TDirectory.GetFiles(mFolder, TIndexCacheDirectory.cCachePattern, TSearchOption.soAllDirectories);
  end;
end;

function ListCaches(const ARoot: string): TArray<TCacheFileInfo>;
var
  mFileName: string;
  mInfo: TCacheFileInfo;
begin
  Result := nil;
  for mFileName in CacheFiles(ARoot) do
  begin
    mInfo.FileName := mFileName;
    mInfo.Size := TFile.GetSize(mFileName);
    mInfo.LastWrite := TIndexCacheDirectory.LastUse(mFileName);
    mInfo.Locked := TIndexCacheDirectory.IsLocked(mFileName);
    Result := Result + [mInfo];
  end;
end;

function RemoveCache(const AFileName: string): Boolean;
var
  mFolder: string;
begin
  Result := System.SysUtils.DeleteFile(AFileName);
  if not Result then
  begin
    Exit;
  end;
  System.SysUtils.DeleteFile(AFileName + TIndexCacheDirectory.cLockExtension);
  System.SysUtils.DeleteFile(AFileName + TIndexCacheDirectory.cBuildingExtension + TIndexCacheDirectory.cLockExtension);
  // Leeren Projektordner mitnehmen; der Versionsordner bleibt. Herkunft und Marke gehören auch einem Cache
  // anderen Formats im selben Ordner und bleiben, solange einer da ist.
  mFolder := ExtractFileDir(AFileName);
  if Length(TDirectory.GetFiles(mFolder, TIndexCacheDirectory.cCachePattern)) > 0 then
  begin
    Exit;
  end;
  System.SysUtils.DeleteFile(TPath.Combine(mFolder, TIndexCacheDirectory.cOriginFileName));
  System.SysUtils.DeleteFile(TPath.Combine(mFolder, TIndexCacheDirectory.cUseMarkerFileName));
  try
    if TDirectory.Exists(mFolder) and TDirectory.IsEmpty(mFolder) then
    begin
      TDirectory.Delete(mFolder);
    end;
  except
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      ;
  end;
end;

class function TIndexCacheDirectory.Cleanup(const ARoot: string; AMaxBytes: Int64; const AKeep: string): Integer;
begin
  Result := Cleanup(ARoot, AMaxBytes, TArray<string>.Create(AKeep));
end;

class function TIndexCacheDirectory.Cleanup(const ARoot: string; AMaxBytes: Int64;
  const AKeep: TArray<string>): Integer;
var
  mFileName: string;
begin
  Result := 0;
  for mFileName in TIndexCacheHousekeeping.SelectForRemoval(ListCaches(ARoot), AMaxBytes, AKeep) do
  begin
    if RemoveCache(mFileName) then
    begin
      Inc(Result);
    end;
  end;
end;

function IsLegacyCache(const ARoot, AFileName: string): Boolean;
begin
  Result := SameText(ExcludeTrailingPathDelimiter(ExtractFileDir(AFileName)), ExcludeTrailingPathDelimiter(ARoot));
end;

function IsLibraryCache(const AFileName: string): Boolean;
var
  mFolder: string;
begin
  // Gemeinsame Caches ohne Projekt als Herkunft: <Version>\Bibliothek\<Hash>\index-<Format>.dpccidx und
  // <Version>\Suchpfade\<Hash>\… (mehrere Projekte teilen sie), seit L2 auch <Version>\Zusatzordner\<Hash>\….
  mFolder := ExtractFileName(ExtractFileDir(ExtractFileDir(AFileName)));
  Result := SameText(mFolder, TIndexCacheDirectory.cLibraryFolder) or
    SameText(mFolder, TIndexCacheDirectory.cSearchFolder) or SameText(mFolder, TIndexCacheDirectory.cExtraFolder);
end;

/// <summary>Projekt-Units eines Caches ohne projekt.txt (Caches vor dieser Änderung).</summary>
function ProjectUnitsOf(const ACacheFile: string): TArray<string>;
var
  mEntry: TIndexCacheEntry;
  mReason: string;
begin
  Result := nil;
  try
    // Format 34: nur Kopf und Verzeichnis lesen, nicht die ganze Datei.
    for mEntry in TIndexCache.ReadEntries(TIndexBlockFiles.Open(ACacheFile), mReason) do
    begin
      if not mEntry.Header.Library_ and (mEntry.Header.FileName <> '') then
      begin
        Result := Result + [mEntry.Header.FileName];
      end;
    end;
  except
    // Nicht lesbar (gesperrt, beschädigt): Herkunft unbekannt, der Cache bleibt.
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      Result := nil;
  end;
end;

function OriginsOf(const ACacheFile: string): TArray<string>;
var
  mOrigin: string;
begin
  Result := nil;
  if IsLibraryCache(ACacheFile) then
  begin
    Exit;
  end;
  mOrigin := TIndexCacheDirectory.ReadOrigin(ACacheFile);
  if mOrigin <> '' then
  begin
    Result := [mOrigin];
    Exit;
  end;
  Result := ProjectUnitsOf(ACacheFile);
  for mOrigin in Result do
  begin
    if FileExists(mOrigin) then
    begin
      // Nachtragen, damit der Cache beim nächsten Mal nicht wieder gelesen wird.
      TIndexCacheDirectory.WriteOrigin(ACacheFile, mOrigin);
      Break;
    end;
  end;
end;

/// <summary>Projekt einer Build-Datei (#556); '' = unbekannt.</summary>
function BuildProjectOf(const AFileName: string): string;
var
  mRoot: TJSONValue;
begin
  Result := '';
  try
    mRoot := TJSONObject.ParseJSONValue(TFile.ReadAllText(AFileName, TEncoding.UTF8));
    try
      if mRoot is TJSONObject then
      begin
        Result := TJSONObject(mRoot).GetValue<string>('project', '');
      end;
    finally
      mRoot.Free;
    end;
  except
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      Result := '';
  end;
end;

class procedure TIndexCacheDirectory.TouchUse(const ACacheFile: string);
var
  mMarker: string;
begin
  // Ohne Cache-Datei (kein Bibliotheks- oder Suchpfad-Cache) gibt es nichts zu vermerken; sonst entstünde die
  // Marke im aktuellen Ordner.
  if ACacheFile = '' then
  begin
    Exit;
  end;
  mMarker := TPath.Combine(ExtractFileDir(ACacheFile), cUseMarkerFileName);
  try
    ForceDirectories(ExtractFileDir(mMarker));
    if FileExists(mMarker) then
    begin
      TFile.SetLastWriteTime(mMarker, Now);
    end
    else
    begin
      TFile.WriteAllText(mMarker, '');
    end;
  except
    // Ohne Marke zählt die Zeit des Caches; schlimmstenfalls wird er früher neu aufgebaut.
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      ;
  end;
end;

class function TIndexCacheDirectory.LastUse(const ACacheFile: string): TDateTime;
var
  mMarker: string;
  mUsed: TDateTime;
begin
  Result := 0;
  try
    if FileExists(ACacheFile) then
    begin
      Result := TFile.GetLastWriteTime(ACacheFile);
    end;
    mMarker := TPath.Combine(ExtractFileDir(ACacheFile), cUseMarkerFileName);
    if FileExists(mMarker) then
    begin
      mUsed := TFile.GetLastWriteTime(mMarker);
      if mUsed > Result then
      begin
        Result := mUsed;
      end;
    end;
  except
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      ;
  end;
end;

class function TIndexCacheDirectory.RemoveUnused(const ARoot: string; AMaxAgeDays: Integer;
  const AKeep: TArray<string>): Integer;
var
  mFileName: string;
begin
  Result := 0;
  if AMaxAgeDays <= 0 then
  begin
    Exit;
  end;
  for mFileName in TIndexCacheHousekeeping.SelectUnused(ListCaches(ARoot), AKeep, Now, AMaxAgeDays) do
  begin
    if RemoveCache(mFileName) then
    begin
      Inc(Result);
    end;
  end;
end;

class function TIndexCacheDirectory.ReadOrigin(const ACacheFile: string): string;
var
  mFileName: string;
begin
  Result := '';
  mFileName := TPath.Combine(ExtractFileDir(ACacheFile), cOriginFileName);
  try
    if FileExists(mFileName) then
    begin
      Result := Trim(TFile.ReadAllText(mFileName, TEncoding.UTF8));
    end;
  except
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      Result := '';
  end;
end;

class procedure TIndexCacheDirectory.WriteOrigin(const ACacheFile, AOrigin: string);
begin
  if (AOrigin = '') or SameText(ReadOrigin(ACacheFile), AOrigin) then
  begin
    Exit;
  end;
  try
    ForceDirectories(ExtractFileDir(ACacheFile));
    TFile.WriteAllText(TPath.Combine(ExtractFileDir(ACacheFile), cOriginFileName), AOrigin, TEncoding.UTF8);
  except
    // Ohne Herkunft bleibt der Cache nur beim Aufräumen nach Größe.
    // lsp-ignore: catch-all-without-raise -- Cache nach Kräften; Fehler heißt kein Eintrag
    on Exception do
      ;
  end;
end;

class function TIndexCacheDirectory.OriginExists(const APath: string): Boolean;
var
  mDrive: string;
begin
  if FileExists(APath) or DirectoryExists(APath) then
  begin
    Exit(True);
  end;
  // Fehlt das Laufwerk oder die Freigabe (USB-Platte, Netz), ist das Projekt nicht gelöscht, nur nicht da.
  mDrive := ExtractFileDrive(APath);
  Result := (mDrive <> '') and not DirectoryExists(IncludeTrailingPathDelimiter(mDrive));
end;

/// <summary>Löscht die Build-Stände (build-*.json) in ARoot, deren Projekt es nicht mehr gibt; Anzahl.</summary>
function RemoveOrphanBuilds(const ARoot: string): Integer;
var
  mFileName, mProject: string;
begin
  Result := 0;
  if not TDirectory.Exists(ARoot) then
  begin
    Exit;
  end;
  for mFileName in TDirectory.GetFiles(ARoot, TIndexCacheDirectory.cBuildPattern) do
  begin
    mProject := BuildProjectOf(mFileName);
    if (mProject <> '') and not TIndexCacheDirectory.OriginExists(mProject) and
      System.SysUtils.DeleteFile(mFileName) then
    begin
      Inc(Result);
    end;
  end;
end;

class function TIndexCacheDirectory.RemoveOrphans(const ARoot: string; const AKeep: TArray<string>): Integer;
var
  mFileName: string;
  mInfos: TList<TCacheFileInfo>;
  mInfo: TCacheFileInfo;
  mExists: TFunc<string, Boolean>;
begin
  Result := 0;
  mInfos := TList<TCacheFileInfo>.Create;
  try
    for mFileName in CacheFiles(ARoot) do
    begin
      mInfo := Default(TCacheFileInfo);
      mInfo.FileName := mFileName;
      mInfo.Locked := IsLocked(mFileName);
      if IsLegacyCache(ARoot, mFileName) then
      begin
        // Format bis 11: liest keine Version mehr.
        if not mInfo.Locked and (IndexText(mFileName, AKeep) < 0) and RemoveCache(mFileName) then
        begin
          Inc(Result);
        end;
        Continue;
      end;
      if not mInfo.Locked then
      begin
        mInfo.Origins := OriginsOf(mFileName);
      end;
      mInfos.Add(mInfo);
    end;
    mExists :=
      function(APath: string): Boolean
      begin
        Result := TIndexCacheDirectory.OriginExists(APath);
      end;
    for mFileName in TIndexCacheHousekeeping.SelectOrphans(mInfos.ToArray, AKeep, mExists) do
    begin
      if RemoveCache(mFileName) then
      begin
        Inc(Result);
      end;
    end;
  finally
    mInfos.Free;
  end;
  Inc(Result, RemoveOrphanBuilds(ARoot));
end;

class function TIndexCacheDirectory.Clear(const ARoot: string): Integer;
var
  mInfo: TCacheFileInfo;
begin
  Result := 0;
  for mInfo in ListCaches(ARoot) do
  begin
    if not mInfo.Locked and RemoveCache(mInfo.FileName) then
    begin
      Inc(Result);
    end;
  end;
end;

class function TIndexCacheDirectory.Remove(const AFiles: TArray<string>): Integer;
var
  mFileName: string;
begin
  Result := 0;
  for mFileName in AFiles do
  begin
    if (mFileName <> '') and FileExists(mFileName) and not IsLocked(mFileName) and RemoveCache(mFileName) then
    begin
      Inc(Result);
    end;
  end;
end;

class function TIndexCacheDirectory.TotalSize(const ARoot: string): Int64;
begin
  Result := SizeOf(CacheFiles(ARoot));
end;

class function TIndexCacheDirectory.SizeOf(const AFiles: TArray<string>): Int64;
var
  mFileName: string;
begin
  Result := 0;
  for mFileName in AFiles do
  begin
    if (mFileName <> '') and FileExists(mFileName) then
    begin
      Inc(Result, TFile.GetSize(mFileName));
    end;
  end;
end;

end.
