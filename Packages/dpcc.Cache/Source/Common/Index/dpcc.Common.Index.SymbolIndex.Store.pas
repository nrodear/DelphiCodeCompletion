unit dpcc.Common.Index.SymbolIndex.Store;

// Zustand und Buchführung des Symbolindex (TSymbolIndexStore, Basisklasse von TSymbolIndex): Einträge und
// Zählerstände, Dateien je Unit-Name (L2) und Include-Dateien (L3), uses-Pins und Schutz, Verkleinern und Verdrängen,
// Nachladen kalter Units, Namensverzeichnis der kalten Units und die Namenssuche (FindSymbols, HasSymbol).
// Eigenständig, weil all das am selben Zustand hängt und nur unter der Sperre läuft; die öffentliche Schnittstelle
// (ISymbolIndex, IIndexIncludeOwners) baut dpcc.Common.Index.SymbolIndex darauf. Felder und Hilfsmethoden sind
// protected, damit die abgeleitete Klasse sie ohne Umweg nutzt (heißer Pfad: keine zusätzliche Indirektion). Die
// Beschreibung der Phasen steht im Kopf von dpcc.Common.Index.SymbolIndex.

interface

uses
  System.SysUtils,
  System.SyncObjs,
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.Memory,
  dpcc.Common.Index.SymbolIndex.Entries,
  dpcc.Common.Index.SymbolIndex.RefTables;

type
  /// <summary>Zustand des Symbolindex und alles, was unter seiner Sperre läuft (Phase 3 bis 5, L2, L3);
  /// TSymbolIndex erbt davon und stellt die öffentliche Schnittstelle bereit.</summary>
  TSymbolIndexStore = class(TInterfacedObject)
  public const
    /// <summary>Ab so vielen toten Verweisen (und mehr tot als lebend) werden die Tabellen neu gebaut.</summary>
    cRebuildDeadRefs = 4096;
    /// <summary>Obergrenze für verdrängbare (nicht gepinnte) geladene Units (Phase 3); bewusst keine Einstellung.
    /// </summary>
    cEvictableBudget = 32 * 1024 * 1024;
    /// <summary>Nach so vielen Ladevorgängen halbieren sich die Nutzungszähler (Alterung des LFU).</summary>
    cAgingLoads = 64;
    /// <summary>Ab so vielen Punkten der Nutzungsstatistik gilt eine Bibliotheks-Unit als oft genutzt: Sie wird beim
    /// Aufbau geladen und nie verdrängt.</summary>
    cHotScore = cIndexHotScore;
    /// <summary>Ladedauern für Median und Höchstwert (Ringpuffer).</summary>
    cLoadSamples = 256;
  protected
    FLock: TCriticalSection;
    // Schützt nur FPool (InternUnit außerhalb von FLock).
    FPoolLock: TCriticalSection;
    // Ergebnis von Units (nur geladene) bis zur nächsten Änderung; nil = neu aufbauen. Jede Änderung leert es,
    // damit ersetzte oder verdrängte Units nicht im Schnappschuss weiterleben.
    FUnitsSnapshot: TArray<TUnitIndex>;
    // Katalog aller Einträge bis zur nächsten Änderung der Generation.
    FCatalogSnapshot: TArray<TCatalogUnit>;
    // Dateischlüssel der Units mit Unavailable (#476).
    FUnavailable: TDictionary<string, Boolean>;
    // Dateiname (groß) → Eintrag
    FFiles: TObjectDictionary<string, TIndexEntry>;
    // Unit-Name (groß) → Dateinamen (groß), beste zuerst (L2: gleichnamige Units).
    FUnitFiles: TDictionary<string, TArray<string>>;
    // Dateiname (groß) → Nummer, mit der der Index ihn zuerst sah; Rang je Datei (L2). Unter FLock.
    FFileOrder: TDictionary<string, Int64>;
    FFileRank: TDictionary<string, Integer>;
    FFileOrderSerial: Int64;
    FUnitScopes: IIndexUnitScopes;
    // L2: Prüfung beim Nachladen kalter Units, ob die Datei neuer ist als der Block. Unter FLock gelesen.
    FStaleCheck: IIndexStaleCheck;
    // Zählerstände und Speicherschätzung aller geladenen Units.
    FTotals: TSymbolIndexTotals;
    FPool: TStringPool;
    FBudget: Int64;
    // Dateischlüssel der Units, die sich noch verkleinern lassen (nicht kompakt oder mit
    // Verwendungen); ShrinkLocked läuft nur über sie statt bei jeder Unit über alle.
    FShrinkable: TDictionary<string, Boolean>;
    FGeneration: Int64;
    FRefs: TSymbolRefTables;
    // Unit-Aliase (Vorgaben von Delphi und die der Projekte). Unter FLock.
    FAliases: TArray<TPair<string, string>>;
    // Phase 3: Laden und Verdrängen.
    FSerial: Int64;
    FClock: Int64;
    FEpoch: Integer;
    FLoadsInEpoch: Integer;
    // Geladene, nicht gepinnte Units mit Block; davon die nicht geschützten (nur sie zählen gegen das Budget).
    FEvictableBytes: Int64;
    FCandidateBytes: Int64;
    // Phase 4: uses der Projekt-Units haben sich geändert bzw. Stand der Alterung (FEpoch) beim letzten Prüfen des
    // Schutzes; der nächste Verdrängungslauf prüft ihn neu.
    FGuardDirty: Boolean;
    FGuardEpoch: Integer;
    FEvictionRuns: Integer;
    // So oft wurde der Schutz neu geprüft (Tests, Phase 5).
    FGuardRefreshes: Integer;
    FCatalogBytes: Int64;
    FColdSymbols: Integer;
    FLoads: Integer;
    FEvictions: Integer;
    FLoadMs: TArray<Double>;
    FLoadMsCount: Integer;
    FLoadMaxMs: Double;
    FLargestLoadBytes: Int64;
    FLargestLoadMs: Double;
    // uses der Projekt-Units (Name groß → Anzahl): Units dieses Namens bleiben geladen.
    FUsesPins: TDictionary<string, Integer>;
    // Name (Hash) → Eintrag mit diesem Symbol im Katalog, für FindSymbols über verdrängte Units; gilt für den Stand
    // FNameBuiltFor der Mitgliedschaft (Phase 4: nicht gepinnte Einträge mit Block, FNameMembership).
    FNameHashes: TArray<UInt64>;
    FNameKeys: TArray<string>;
    FNameMembership: Int64;
    FNameBuiltFor: Int64;
    FNameBuilds: Integer;
    FUsage: IIndexUsage;
    // L3: Include-Datei (groß) → Dateischlüssel der einbindenden Units in der Reihenfolge des Eintragens.
    FIncludeOwners: TDictionary<string, TArray<string>>;
    function NewEntry: TIndexEntry;
    /// <summary>Trägt AKey als einbindende Unit von AIncludes ein (L3).</summary>
    procedure LinkIncludesLocked(const AKey: string; const AIncludes: TArray<string>);
    /// <summary>Nimmt AKey bei AIncludes wieder heraus (L3).</summary>
    procedure UnlinkIncludesLocked(const AKey: string; const AIncludes: TArray<string>);
    procedure Account(AEntry: TIndexEntry; ASign: Integer);
    /// <summary>Gehört AEntry zum Namensverzeichnis der kalten Units (nicht gepinnt, mit Block)?</summary>
    class function NameRelevant(AEntry: TIndexEntry): Boolean; static; inline;
    procedure AddLocked(const AKey: string; const AUnit: TUnitIndex; APinned: Boolean;
      const ASource: IIndexUnitSource);
    /// <summary>Wie AddLocked mit vorab (außerhalb der Sperre) berechnetem Katalog und Größen.</summary>
    procedure AddPreparedLocked(const AKey: string; const AUnit: TUnitIndex; const ACatalog: TCatalogUnit;
      ABytes, AUsageBytes: Int64; APinned: Boolean; const ASource: IIndexUnitSource);
    /// <summary>Trägt die geladene Unit von AEntry mit ihren Größen in Tabellen und Zähler ein.</summary>
    procedure InstallLocked(const AKey: string; AEntry: TIndexEntry; ABytes, AUsageBytes: Int64);
    procedure ChangeUsesPins(const AUnit: TUnitIndex; ASign: Integer);
    function UsesPinned(AEntry: TIndexEntry): Boolean;
    /// <summary>Soll die geladene, nicht gepinnte Unit geschützt sein (uses einer Projekt-Unit, oft genutzt)?</summary>
    function ShouldGuardLocked(AEntry: TIndexEntry): Boolean;
    procedure SetGuardedLocked(AEntry: TIndexEntry; AValue: Boolean);
    /// <summary>Prüft den Schutz aller geladenen, nicht gepinnten Units neu.</summary>
    procedure RefreshGuardsLocked;
    procedure ShrinkLocked;
    function OverBudgetLocked: Boolean;
    /// <summary>Verkleinert die Unit AKey im Durchgang APass: 0 Bibliothek kompakt halten, 1 Verwendungen der
    /// Projekt-Units auslagern, 2 Projekt-Units kompakt halten.</summary>
    procedure ShrinkUnitLocked(APass: Integer; const AKey: string);
    procedure RemoveFileLocked(const AFileKey: string);
    /// <summary>Trägt AKey unter dem Unit-Namen AUnitName an seinem Rang ein (L2).</summary>
    procedure LinkUnitFileLocked(const AUnitName, AKey: string; ALibrary: Boolean);
    /// <summary>Nimmt AKey aus den Dateien von AUnitName; die anderen bleiben (L2).</summary>
    procedure UnlinkUnitFileLocked(const AUnitName, AKey: string);
    /// <summary>Baut die Tabellen neu, wenn die toten Verweise überwiegen.</summary>
    procedure CleanRefsLocked;
    /// <summary>Dateischlüssel zum Unit-Namen (auch über Aliase); '' wenn unbekannt.</summary>
    function UnitKeyLocked(const AUnitName: string): string;
    procedure TouchLocked(AEntry: TIndexEntry);
    /// <summary>Lädt die Unit AKey nach, falls sie verdrängt ist; liefert sie.</summary>
    function LoadKey(const AKey: string; out AUnit: TUnitIndex): Boolean;
    /// <summary>Ein Versuch von LoadKey; ARetry: Der Block war unlesbar, aber die Unit hat inzwischen einen neuen
    /// (BindSources nach dem Schreiben des Caches), also noch einmal (Phase 5).</summary>
    function LoadKeyOnce(const AKey: string; out AUnit: TUnitIndex; out ARetry: Boolean): Boolean;
    /// <summary>Verdrängt, bis die verdrängbaren Units wieder ins Budget passen; AKeep bleibt.</summary>
    procedure EvictLocked(AKeep: TIndexEntry); overload;
    /// <summary>Wie oben bis ABudget (L2: TrimEvictable mit 0).</summary>
    procedure EvictLocked(AKeep: TIndexEntry; ABudget: Int64); overload;
    procedure UnloadLocked(const AKey: string; AEntry: TIndexEntry);
    /// <summary>Einträge, deren Katalog vielleicht ein Symbol AName hat (gleicher Hash), über das Namensverzeichnis;
    /// AMembership ist der Stand der Mitgliedschaft, für den es gilt. Ohne Sperre.</summary>
    procedure ColdCandidates(const AName: string; out ACandidates: TArray<string>; out AMembership: Int64);
    /// <summary>Die kalten Einträge aus ACandidates, deren Katalog ein Symbol AName hat (Phase 5).</summary>
    function ColdKeysLocked(const AName: string; const ACandidates: TArray<string>): TArray<string>;
    /// <summary>Liest unter einer Sperre mit ARead die geladenen Units und liefert die kalten Units mit AName
    /// (Phase 5); hat sich die Menge der kalten Units während des Namensverzeichnisses geändert, noch einmal.</summary>
    function SnapshotNamed(const AName: string; const ARead: TProc): TArray<string>;
    /// <summary>Namensverzeichnis der kalten Units für die Mitgliedschaft FNameMembership; baut es außerhalb der Sperre
    /// neu, wenn es nicht mehr gilt. AMembership: Stand, für den das Ergebnis gilt.</summary>
    procedure NameLookup(out AHashes: TArray<UInt64>; out AKeys: TArray<string>; out AMembership: Int64);
    procedure NoteLoad(AMs: Double; ABytes: Int64);
    /// <summary>Nutzungsstatistik: Namen, die eine Projekt-Unit neu in ihre uses aufnimmt (angenommenes "+ Unit").
    /// </summary>
    procedure NoteAddedUsesLocked(const AOld, ANew: TUnitIndex);
  public
    constructor Create;
    destructor Destroy; override;
    { ISymbolIndex (TSymbolIndex erbt sie): Suche über geladene und kalte Units }
    function FindSymbols(const AName: string): TArray<TSymbolLocation>;
    function HasSymbol(const AName: string; const AMatch: TSymbolMatch): Boolean;
  end;

implementation

uses
  System.Classes,
  System.Diagnostics,
  System.Math,
  System.StrUtils,
  System.Generics.Defaults,
  dpcc.Common.Projects.UnitAliases,
  dpcc.Common.Index.Cache;

var
  // Jeder Index beginnt mit eigener Generation, damit ein neuer Index an derselben Adresse
  // nie für den alten gehalten wird (#617).
  IndexSerial: Int64;

{ TSymbolIndexStore }

constructor TSymbolIndexStore.Create;
begin
  inherited Create;
  FGeneration := TInterlocked.Increment(IndexSerial) shl 32;
  FLock := TCriticalSection.Create;
  FPoolLock := TCriticalSection.Create;
  FUnavailable := TDictionary<string, Boolean>.Create;
  FFiles := TObjectDictionary<string, TIndexEntry>.Create([doOwnsValues]);
  FUnitFiles := TDictionary<string, TArray<string>>.Create;
  FFileOrder := TDictionary<string, Int64>.Create;
  FFileRank := TDictionary<string, Integer>.Create;
  FPool := TStringPool.Create;
  FRefs := TSymbolRefTables.Create;
  FShrinkable := TDictionary<string, Boolean>.Create;
  FUsesPins := TDictionary<string, Integer>.Create;
  FIncludeOwners := TDictionary<string, TArray<string>>.Create;
  FAliases := TUnitAliases.Defaults;
  SetLength(FLoadMs, cLoadSamples);
  FNameBuiltFor := -1;
end;

destructor TSymbolIndexStore.Destroy;
begin
  FIncludeOwners.Free;
  FUsesPins.Free;
  FShrinkable.Free;
  FRefs.Free;
  FPool.Free;
  FFileRank.Free;
  FFileOrder.Free;
  FUnitFiles.Free;
  FFiles.Free;
  FUnavailable.Free;
  FPoolLock.Free;
  FLock.Free;
  inherited;
end;

procedure TSymbolIndexStore.LinkIncludesLocked(const AKey: string; const AIncludes: TArray<string>);
var
  mInclude, mIncludeKey: string;
  mOwners: TArray<string>;
begin
  for mInclude in AIncludes do
  begin
    mIncludeKey := AnsiUpperCase(mInclude);
    if not FIncludeOwners.TryGetValue(mIncludeKey, mOwners) then
    begin
      mOwners := nil;
    end
    else if IndexStr(AKey, mOwners) >= 0 then
    begin
      // Dieselbe Datei zweimal eingebunden ({$I} in mehreren Zweigen).
      Continue;
    end;
    FIncludeOwners.AddOrSetValue(mIncludeKey, mOwners + [AKey]);
  end;
end;

procedure TSymbolIndexStore.UnlinkIncludesLocked(const AKey: string; const AIncludes: TArray<string>);
var
  mInclude, mIncludeKey: string;
  mOwners: TArray<string>;
  mAt: Integer;
begin
  for mInclude in AIncludes do
  begin
    mIncludeKey := AnsiUpperCase(mInclude);
    if not FIncludeOwners.TryGetValue(mIncludeKey, mOwners) then
    begin
      Continue;
    end;
    mAt := IndexStr(AKey, mOwners);
    if mAt < 0 then
    begin
      Continue;
    end;
    // Kopie: Ein Leser könnte das alte Array noch halten.
    mOwners := Copy(mOwners);
    Delete(mOwners, mAt, 1);
    if Length(mOwners) = 0 then
    begin
      FIncludeOwners.Remove(mIncludeKey);
    end
    else
    begin
      FIncludeOwners.AddOrSetValue(mIncludeKey, mOwners);
    end;
  end;
end;

function TSymbolIndexStore.NewEntry: TIndexEntry;
begin
  Result := TIndexEntry.Create;
  Inc(FSerial);
  Result.Serial := FSerial;
  Result.HitEpoch := FEpoch;
end;

procedure TSymbolIndexStore.Account(AEntry: TIndexEntry; ASign: Integer);
begin
  if AEntry.Evictable then
  begin
    Inc(FEvictableBytes, ASign * AEntry.Bytes);
    // Nur nicht geschützte zählen gegen das Budget (Phase 4).
    if not AEntry.Guarded then
    begin
      Inc(FCandidateBytes, ASign * AEntry.Bytes);
    end;
  end;
end;

class function TSymbolIndexStore.NameRelevant(AEntry: TIndexEntry): Boolean;
begin
  Result := not AEntry.Pinned and (AEntry.Source <> nil);
end;

procedure TSymbolIndexStore.ChangeUsesPins(const AUnit: TUnitIndex; ASign: Integer);
var
  mName, mKey: string;
  mCount: Integer;
begin
  // Nur Projekt-Units: Was sie (auch beim Tippen, ApplyText) in die uses schreiben, bleibt geladen.
  if AUnit.Library_ then
  begin
    Exit;
  end;
  for mName in AUnit.InterfaceUses + AUnit.ImplementationUses do
  begin
    mKey := UpperCase(mName);
    if not FUsesPins.TryGetValue(mKey, mCount) then
    begin
      mCount := 0;
    end;
    Inc(mCount, ASign);
    if mCount <= 0 then
    begin
      // Ein Name fällt aus den uses: Der Schutz der Units gilt nicht mehr (Phase 4, beim nächsten Verdrängen geprüft).
      if FUsesPins.ContainsKey(mKey) then
      begin
        FUsesPins.Remove(mKey);
        FGuardDirty := True;
      end;
    end
    else
    begin
      // Nur ein neu hinzugekommener Name (0 → 1) ändert den Schutz. Beim Tippen zählt die neue Fassung vorab mit
      // (1 → 2 → 1 → 2 → 1): Das Sinken auf 1 ist kein Wegfall und darf nicht jedes Mal alle Units neu prüfen
      // (Phase 5, R1).
      if (ASign > 0) and (mCount = 1) then
      begin
        FGuardDirty := True;
      end;
      FUsesPins.AddOrSetValue(mKey, mCount);
    end;
  end;
end;

function TSymbolIndexStore.ShouldGuardLocked(AEntry: TIndexEntry): Boolean;
begin
  Result := UsesPinned(AEntry) or ((FUsage <> nil) and AEntry.Unit_.Library_ and
    (FUsage.Score(AEntry.Unit_.UnitName) >= cHotScore));
end;

procedure TSymbolIndexStore.SetGuardedLocked(AEntry: TIndexEntry; AValue: Boolean);
begin
  if AEntry.Guarded = AValue then
  begin
    Exit;
  end;
  Account(AEntry, -1);
  AEntry.Guarded := AValue;
  Account(AEntry, 1);
end;

procedure TSymbolIndexStore.RefreshGuardsLocked;
var
  mEntry: TIndexEntry;
begin
  for mEntry in FFiles.Values do
  begin
    if mEntry.Loaded and not mEntry.Pinned then
    begin
      SetGuardedLocked(mEntry, ShouldGuardLocked(mEntry));
    end;
  end;
  FGuardDirty := False;
  FGuardEpoch := FEpoch;
  Inc(FGuardRefreshes);
end;

function TSymbolIndexStore.UsesPinned(AEntry: TIndexEntry): Boolean;
var
  mName: string;
  mDot: Integer;
begin
  // Auch ohne Namespace genannt (uses Forms → Vcl.Forms).
  mName := UpperCase(AEntry.Unit_.UnitName);
  repeat
    if FUsesPins.ContainsKey(mName) then
    begin
      Exit(True);
    end;
    mDot := Pos('.', mName);
    if mDot > 0 then
    begin
      mName := Copy(mName, mDot + 1, MaxInt);
    end;
  until mDot = 0;
  Result := False;
end;

procedure TSymbolIndexStore.LinkUnitFileLocked(const AUnitName, AKey: string; ALibrary: Boolean);
var
  mFiles: TArray<string>;
  mOrder, mOther: Int64;
  mRank, mOtherRank, mIndex, mAt: Integer;
begin
  if not FFileOrder.TryGetValue(AKey, mOrder) then
  begin
    Inc(FFileOrderSerial);
    mOrder := FFileOrderSerial;
    FFileOrder.Add(AKey, mOrder);
  end;
  if FUnitScopes <> nil then
  begin
    mRank := FUnitScopes.RankOf(AKey, ALibrary);
  end
  else
  begin
    mRank := Ord(ALibrary);
  end;
  FFileRank.AddOrSetValue(AKey, mRank);
  if not FUnitFiles.TryGetValue(AUnitName, mFiles) then
  begin
    FUnitFiles.Add(AUnitName, TArray<string>.Create(AKey));
    Exit;
  end;
  // Schon eingetragen (neue Fassung derselben Datei): herausnehmen und am Rang neu einordnen.
  mAt := -1;
  for mIndex := 0 to High(mFiles) do
  begin
    if mFiles[mIndex] = AKey then
    begin
      mAt := mIndex;
      Break;
    end;
  end;
  if mAt >= 0 then
  begin
    Delete(mFiles, mAt, 1);
  end;
  mAt := Length(mFiles);
  for mIndex := 0 to High(mFiles) do
  begin
    if not FFileRank.TryGetValue(mFiles[mIndex], mOtherRank) then
    begin
      mOtherRank := MaxInt;
    end;
    if not FFileOrder.TryGetValue(mFiles[mIndex], mOther) then
    begin
      mOther := High(Int64);
    end;
    if (mRank < mOtherRank) or ((mRank = mOtherRank) and (mOrder < mOther)) then
    begin
      mAt := mIndex;
      Break;
    end;
  end;
  Insert(AKey, mFiles, mAt);
  FUnitFiles.AddOrSetValue(AUnitName, mFiles);
end;

procedure TSymbolIndexStore.UnlinkUnitFileLocked(const AUnitName, AKey: string);
var
  mFiles: TArray<string>;
  mIndex: Integer;
begin
  if not FUnitFiles.TryGetValue(AUnitName, mFiles) then
  begin
    Exit;
  end;
  for mIndex := High(mFiles) downto 0 do
  begin
    if mFiles[mIndex] = AKey then
    begin
      Delete(mFiles, mIndex, 1);
    end;
  end;
  if Length(mFiles) = 0 then
  begin
    FUnitFiles.Remove(AUnitName);
  end
  else
  begin
    FUnitFiles.AddOrSetValue(AUnitName, mFiles);
  end;
end;

procedure TSymbolIndexStore.RemoveFileLocked(const AFileKey: string);
var
  mExisting: TIndexEntry;
begin
  if not FFiles.TryGetValue(AFileKey, mExisting) then
  begin
    Exit;
  end;
  Account(mExisting, -1);
  if mExisting.Loaded then
  begin
    FTotals.Count(mExisting.Unit_, -1, mExisting.Bytes, mExisting.UsageBytes);
    FRefs.Drop(AFileKey);
    ChangeUsesPins(mExisting.Unit_, -1);
  end
  else
  begin
    Dec(FColdSymbols, mExisting.SymbolCount);
  end;
  if NameRelevant(mExisting) then
  begin
    Inc(FNameMembership);
  end;
  Dec(FCatalogBytes, mExisting.CatalogBytes);
  FUnitsSnapshot := nil;
  FCatalogSnapshot := nil;
  FUnavailable.Remove(AFileKey);
  FShrinkable.Remove(AFileKey);
  Inc(FGeneration);
  // L2: Nur diese Datei fällt weg; gleichnamige Units anderer Dateien bleiben unter dem Namen.
  UnlinkUnitFileLocked(UpperCase(mExisting.Unit_.UnitName), AFileKey);
  UnlinkIncludesLocked(AFileKey, mExisting.Unit_.Includes);
  FFiles.Remove(AFileKey);
end;

procedure TSymbolIndexStore.InstallLocked(const AKey: string; AEntry: TIndexEntry; ABytes, AUsageBytes: Int64);
begin
  // Jede abgelegte Fassung bekommt ihre eigene Namenstabelle (Diagnoselog 15.10.2026); FindUnit und
  // FindFile geben sie mit, die Namensauflösung sucht darüber statt linear. Anlegen kostet nur das leere Objekt;
  // gebaut wird sie beim ersten Zugriff.
  AEntry.Unit_.PrepareNames;
  AEntry.Loaded := True;
  AEntry.Bytes := ABytes;
  AEntry.UsageBytes := AUsageBytes;
  AEntry.SymbolCount := Length(AEntry.Unit_.Symbols);
  AEntry.UnavailableCount := Length(AEntry.Unit_.Unavailable);
  AEntry.UsageCount := Length(AEntry.Unit_.Usages);
  FUnitsSnapshot := nil;
  if Length(AEntry.Unit_.Unavailable) > 0 then
  begin
    FUnavailable.AddOrSetValue(AKey, True);
  end;
  FTotals.Count(AEntry.Unit_, 1, ABytes, AUsageBytes);
  if not AEntry.Unit_.Compact or (Length(AEntry.Unit_.Usages) > 0) then
  begin
    FShrinkable.AddOrSetValue(AKey, True);
  end;
  // Verdrängbare merken sich ihre Knoten (Phase 4).
  FRefs.Add(AKey, AEntry.Unit_, not AEntry.Pinned);
  ChangeUsesPins(AEntry.Unit_, 1);
  AEntry.Guarded := not AEntry.Pinned and ShouldGuardLocked(AEntry);
  Account(AEntry, 1);
end;

procedure TSymbolIndexStore.AddLocked(const AKey: string; const AUnit: TUnitIndex; APinned: Boolean;
  const ASource: IIndexUnitSource);
begin
  AddPreparedLocked(AKey, AUnit, TCatalogUnit.FromUnit(AUnit), TIndexMemory.UnitBytes(AUnit),
    TIndexMemory.UsageBytes(AUnit), APinned, ASource);
end;

procedure TSymbolIndexStore.AddPreparedLocked(const AKey: string; const AUnit: TUnitIndex; const ACatalog: TCatalogUnit;
  ABytes, AUsageBytes: Int64; APinned: Boolean; const ASource: IIndexUnitSource);
var
  mEntry: TIndexEntry;
begin
  mEntry := NewEntry;
  mEntry.Unit_ := AUnit;
  mEntry.Pinned := APinned;
  mEntry.Source := ASource;
  mEntry.Catalog := ACatalog;
  mEntry.CatalogBytes := mEntry.Catalog.Bytes;
  FFiles.Add(AKey, mEntry);
  Inc(FCatalogBytes, mEntry.CatalogBytes);
  FCatalogSnapshot := nil;
  Inc(FGeneration);
  if NameRelevant(mEntry) then
  begin
    Inc(FNameMembership);
  end;
  LinkUnitFileLocked(UpperCase(AUnit.UnitName), AKey, AUnit.Library_);
  LinkIncludesLocked(AKey, AUnit.Includes);
  InstallLocked(AKey, mEntry, ABytes, AUsageBytes);
end;

{ TSymbolIndexStore: Nachschlagetabellen und Budget }

procedure TSymbolIndexStore.CleanRefsLocked;
var
  mPair: TPair<string, TIndexEntry>;
begin
  if (FRefs.DeadRefs < cRebuildDeadRefs) or (FRefs.DeadRefs <= FRefs.LiveRefs) then
  begin
    Exit;
  end;
  FRefs.Clear;
  for mPair in FFiles do
  begin
    if mPair.Value.Loaded then
    begin
      FRefs.Add(mPair.Key, mPair.Value.Unit_, not mPair.Value.Pinned);
    end;
  end;
end;

function TSymbolIndexStore.OverBudgetLocked: Boolean;
begin
  Result := (FBudget > 0) and (FTotals.Bytes > FBudget);
end;

procedure TSymbolIndexStore.ShrinkUnitLocked(APass: Integer; const AKey: string);
var
  mExisting: TIndexEntry;
  mUnit: TUnitIndex;
  mPinned: Boolean;
  mSource: IIndexUnitSource;
begin
  if not FFiles.TryGetValue(AKey, mExisting) or not mExisting.Loaded then
  begin
    Exit;
  end;
  mUnit := mExisting.Unit_;
  mPinned := mExisting.Pinned;
  mSource := mExisting.Source;
  if APass = 1 then
  begin
    if Length(mUnit.Usages) > 0 then
    begin
      RemoveFileLocked(AKey);
      AddLocked(AKey, TIndexMemory.WithoutUsages(mUnit), mPinned, mSource);
    end;
  end
  else if not mUnit.Compact and ((APass = 2) or mUnit.Library_) then
  begin
    RemoveFileLocked(AKey);
    AddLocked(AKey, TIndexMemory.Compacted(TIndexMemory.WithoutUsages(mUnit)), mPinned, mSource);
  end;
end;

procedure TSymbolIndexStore.ShrinkLocked;
var
  mPass: Integer;
  mKey: string;
begin
  // Erst Bibliotheken kompakt halten, dann die Verwendungen der Projekt-Units auslagern (#492), dann
  // Projekt-Units kompakt halten; jeweils nur bis das Budget wieder reicht. Ohne Überschreitung nichts kopieren:
  // AddUnit ruft
  // das bei jeder Unit auf.
  if not OverBudgetLocked or (FShrinkable.Count = 0) then
  begin
    Exit;
  end;
  for mPass := 0 to 2 do
  begin
    for mKey in FShrinkable.Keys.ToArray do
    begin
      if not OverBudgetLocked then
      begin
        Exit;
      end;
      ShrinkUnitLocked(mPass, mKey);
    end;
  end;
end;

{ TSymbolIndexStore: Laden und Verdrängen (Phase 3) }

procedure TSymbolIndexStore.TouchLocked(AEntry: TIndexEntry);
var
  mShift: Integer;
  mNow: UInt64;
begin
  Inc(FClock);
  AEntry.LastUse := FClock;
  // Alterung erst beim nächsten Zugriff: je verstrichener Epoche die Hälfte.
  if AEntry.HitEpoch <> FEpoch then
  begin
    mShift := FEpoch - AEntry.HitEpoch;
    if mShift > 30 then
    begin
      mShift := 30;
    end;
    AEntry.Hits := AEntry.Hits shr mShift;
    AEntry.HitEpoch := FEpoch;
  end;
  if AEntry.Hits < MaxInt then
  begin
    Inc(AEntry.Hits);
  end;
  // Nutzungsstatistik: höchstens einmal je Sekunde und Unit, das ist etwa einmal je Anfrage (die Namensauflösung
  // fragt dieselbe Unit je Bezeichner).
  if (FUsage <> nil) and AEntry.Unit_.Library_ then
  begin
    mNow := TThread.GetTickCount64;
    if (AEntry.LastNote = 0) or (mNow - AEntry.LastNote >= 1000) then
    begin
      AEntry.LastNote := mNow;
      FUsage.Note(AEntry.Unit_.UnitName, 1);
      // Phase 4: Ist sie damit oft genutzt, zählt sie ab jetzt wie gepinnt nicht mehr gegen das Budget.
      if AEntry.Loaded and not AEntry.Pinned and not AEntry.Guarded and
        (FUsage.Score(AEntry.Unit_.UnitName) >= cHotScore) then
      begin
        SetGuardedLocked(AEntry, True);
      end;
    end;
  end;
end;

procedure TSymbolIndexStore.NoteLoad(AMs: Double; ABytes: Int64);
begin
  FLoadMs[FLoadMsCount mod cLoadSamples] := AMs;
  Inc(FLoadMsCount);
  if AMs > FLoadMaxMs then
  begin
    FLoadMaxMs := AMs;
  end;
  if ABytes > FLargestLoadBytes then
  begin
    FLargestLoadBytes := ABytes;
    FLargestLoadMs := AMs;
  end;
  Inc(FLoads);
  Inc(FLoadsInEpoch);
  if FLoadsInEpoch >= cAgingLoads then
  begin
    FLoadsInEpoch := 0;
    Inc(FEpoch);
  end;
end;

type
  /// <summary>Kandidat beim Verdrängen: Zähler nach Alterung und letzte Nutzung, einmal je Lauf ermittelt.</summary>
  TEvictCandidate = record
    Key: string;
    Entry: TIndexEntry;
    Hits: Integer;
    LastUse: Int64;
  end;

procedure TSymbolIndexStore.UnloadLocked(const AKey: string; AEntry: TIndexEntry);
begin
  Account(AEntry, -1);
  FRefs.Remove(AKey, AEntry.Unit_.Symbols);
  FTotals.Count(AEntry.Unit_, -1, AEntry.Bytes, AEntry.UsageBytes);
  ChangeUsesPins(AEntry.Unit_, -1);
  AEntry.SymbolCount := Length(AEntry.Unit_.Symbols);
  AEntry.UnavailableCount := Length(AEntry.Unit_.Unavailable);
  AEntry.UsageCount := Length(AEntry.Unit_.Usages);
  Inc(FColdSymbols, AEntry.SymbolCount);
  AEntry.Unit_ := HeaderOf(AEntry.Unit_);
  AEntry.Loaded := False;
  AEntry.Bytes := 0;
  AEntry.UsageBytes := 0;
  AEntry.Guarded := False;
  FUnavailable.Remove(AKey);
  FShrinkable.Remove(AKey);
  FUnitsSnapshot := nil;
  Inc(FEvictions);
end;

procedure TSymbolIndexStore.EvictLocked(AKeep: TIndexEntry);
begin
  EvictLocked(AKeep, cEvictableBudget);
end;

procedure TSymbolIndexStore.EvictLocked(AKeep: TIndexEntry; ABudget: Int64);
var
  mPair: TPair<string, TIndexEntry>;
  mCandidates: TList<TEvictCandidate>;
  mCandidate: TEvictCandidate;
begin
  // Ohne Überschreitung nichts zu tun. Die Summe aller verdrängbaren begrenzt die der nicht geschützten nach oben;
  // erst darüber lohnt das Prüfen.
  if FEvictableBytes <= ABudget then
  begin
    Exit;
  end;
  if FGuardDirty or (FGuardEpoch <> FEpoch) then
  begin
    RefreshGuardsLocked;
  end;
  if FCandidateBytes <= ABudget then
  begin
    Exit;
  end;
  Inc(FEvictionRuns);
  // Phase 4: Kandidaten einmal sammeln und sortieren, dann in einem Durchgang verdrängen (vorher je Opfer ein Lauf
  // über alle Units samt uses-Prüfung und Nutzungsstatistik).
  mCandidates := TList<TEvictCandidate>.Create;
  try
    for mPair in FFiles do
    begin
      if mPair.Value.Evictable and not mPair.Value.Guarded and (mPair.Value <> AKeep) then
      begin
        mCandidate.Key := mPair.Key;
        mCandidate.Entry := mPair.Value;
        mCandidate.Hits := mPair.Value.Hits shr Min(30, FEpoch - mPair.Value.HitEpoch);
        mCandidate.LastUse := mPair.Value.LastUse;
        mCandidates.Add(mCandidate);
      end;
    end;
    // Zuerst die am seltensten genutzte (Zähler nach Alterung), bei Gleichstand die am längsten nicht genutzte.
    mCandidates.Sort(TComparer<TEvictCandidate>.Construct(
      function(const ALeft, ARight: TEvictCandidate): Integer
      begin
        Result := CompareValue(ALeft.Hits, ARight.Hits);
        if Result = 0 then
        begin
          Result := CompareValue(ALeft.LastUse, ARight.LastUse);
        end;
      end));
    for mCandidate in mCandidates do
    begin
      if FCandidateBytes <= ABudget then
      begin
        Break;
      end;
      UnloadLocked(mCandidate.Key, mCandidate.Entry);
    end;
  finally
    mCandidates.Free;
  end;
end;

function TSymbolIndexStore.LoadKey(const AKey: string; out AUnit: TUnitIndex): Boolean;
var
  mAttempt: Integer;
  mRetry: Boolean;
  mCheck: IIndexStaleCheck;
  mEntry: TIndexEntry;
  mHeader: TUnitIndex;
begin
  // L2: Ist die Datei seit dem Block geändert (Quellen außerhalb der beobachteten Ordner), liest die Prüfung sie neu
  // ein; danach steht der neue Stand im Index. Eine Abfrage des Zeitstempels je Nachladen.
  mCheck := nil;
  FLock.Enter;
  try
    if (FStaleCheck <> nil) and FFiles.TryGetValue(AKey, mEntry) and not mEntry.Loaded and (mEntry.Loading = nil) then
    begin
      mCheck := FStaleCheck;
      mHeader := mEntry.Unit_;
    end;
  finally
    FLock.Leave;
  end;
  if mCheck <> nil then
  begin
    mCheck.Refresh(mHeader);
  end;
  // Höchstens drei Versuche: Ein neuer Block kommt nur nach dem Schreiben des Caches.
  mAttempt := 0;
  repeat
    Inc(mAttempt);
    Result := LoadKeyOnce(AKey, AUnit, mRetry);
  until not mRetry or (mAttempt >= 3);
end;

function TSymbolIndexStore.LoadKeyOnce(const AKey: string; out AUnit: TUnitIndex; out ARetry: Boolean): Boolean;
var
  mEntry: TIndexEntry;
  mSerial: Int64;
  mSource: IIndexUnitSource;
  mHeader, mFull: TUnitIndex;
  mLoaded, mSettled: Boolean;
  mWatch: TStopwatch;
  mMs: Double;
  mBytes, mUsageBytes: Int64;
  mWait, mOwn: IInterface;
begin
  AUnit := Default(TUnitIndex);
  ARetry := False;
  mSerial := 0;
  mBytes := 0;
  mUsageBytes := 0;
  // Lädt schon ein anderer Thread dieselbe Unit, auf ihn warten und sein Ergebnis übernehmen (Phase 4); vorher lasen
  // und dekodierten beide den Block.
  repeat
    mWait := nil;
    FLock.Enter;
    try
      if not FFiles.TryGetValue(AKey, mEntry) then
      begin
        Exit(False);
      end;
      if mEntry.Loaded then
      begin
        TouchLocked(mEntry);
        AUnit := mEntry.Unit_;
        Exit(True);
      end;
      if mEntry.Loading <> nil then
      begin
        mWait := mEntry.Loading;
      end
      else
      begin
        mOwn := TIndexLoadSignal.Create;
        mEntry.Loading := mOwn;
        mSerial := mEntry.Serial;
        mSource := mEntry.Source;
        mHeader := mEntry.Unit_;
      end;
    finally
      FLock.Leave;
    end;
    if mWait <> nil then
    begin
      (mWait as TIndexLoadSignal).WaitFor;
    end;
  until mWait = nil;
  mSettled := False;
  try
    // Block lesen und dekodieren ohne die Sperre: Andere Anfragen warten nicht auf große Units.
    mWatch := TStopwatch.StartNew;
    // Verwendungen nur, wenn die Unit sie führt (Phase 4: sonst überlesen statt dekodiert und verworfen).
    mLoaded := TIndexCache.LoadFrom(mSource, mFull, mHeader.UsagesIndexed);
    mMs := mWatch.Elapsed.TotalMilliseconds;
    if mLoaded then
    begin
      // Stand, Art und Defines des Eintrags gelten (der Block trägt den Stand beim Schreiben).
      mFull.FileName := mHeader.FileName;
      mFull.Stamp := mHeader.Stamp;
      mFull.Library_ := mHeader.Library_;
      mFull.DefinesKey := mHeader.DefinesKey;
      if not mHeader.UsagesIndexed then
      begin
        mFull.Usages := nil;
        mFull.UsagesIndexed := False;
        mFull.UsagesOffloaded := False;
      end;
      // Größen vor der Sperre und nur einmal (Phase 4).
      mBytes := TIndexMemory.UnitBytes(mFull);
      mUsageBytes := TIndexMemory.UsageBytes(mFull);
    end;
    FLock.Enter;
    try
      mSettled := True;
      if FFiles.TryGetValue(AKey, mEntry) and (mEntry.Loading = mOwn) then
      begin
        mEntry.Loading := nil;
      end;
      if not FFiles.TryGetValue(AKey, mEntry) or (mEntry.Serial <> mSerial) then
      begin
        // Inzwischen ersetzt: der neue Stand gilt (falls geladen).
        Result := (mEntry <> nil) and mEntry.Loaded;
        if Result then
        begin
          AUnit := mEntry.Unit_;
        end;
        Exit;
      end;
      if mEntry.Loaded then
      begin
        TouchLocked(mEntry);
        AUnit := mEntry.Unit_;
        Exit(True);
      end;
      if not mLoaded and (mEntry.Source <> mSource) then
      begin
        // Inzwischen an die neue Datei gebunden (Phase 5): Der alte Block war während des Schreibens nicht lesbar, der
        // neue gilt. Nicht aus dem Index nehmen, sondern noch einmal laden.
        ARetry := True;
        Exit(False);
      end;
      if not mLoaded then
      begin
        // Block fehlt oder ist beschädigt: Die Unit fällt aus dem Index; EnsureUnit liest sie aus der Datei neu.
        RemoveFileLocked(AKey);
        Exit(False);
      end;
      Dec(FColdSymbols, mEntry.SymbolCount);
      mEntry.Unit_ := mFull;
      InstallLocked(AKey, mEntry, mBytes, mUsageBytes);
      NoteLoad(mMs, mBytes);
      TouchLocked(mEntry);
      EvictLocked(mEntry);
      AUnit := mEntry.Unit_;
      Result := True;
    finally
      FLock.Leave;
    end;
  finally
    if not mSettled then
    begin
      // Ausnahme beim Lesen: Ohne das hier warteten spätere Leser für immer auf diesen Ladevorgang.
      FLock.Enter;
      try
        if FFiles.TryGetValue(AKey, mEntry) and (mEntry.Loading = mOwn) then
        begin
          mEntry.Loading := nil;
        end;
      finally
        FLock.Leave;
      end;
    end;
    (mOwn as TIndexLoadSignal).Signal;
  end;
end;

type
  /// <summary>Katalogsymbole eines Eintrags für das Namensverzeichnis (referenzgezählt, ohne Kopie der Symbole).
  /// </summary>
  TCatalogNames = record
    Key: string;
    Symbols: TArray<TCatalogSymbol>;
  end;

procedure TSymbolIndexStore.NameLookup(out AHashes: TArray<UInt64>; out AKeys: TArray<string>; out AMembership: Int64);
var
  mPair: TPair<string, TIndexEntry>;
  mUnits: TArray<TCatalogNames>;
  mMembership: Int64;
  mCount, mUnit, mIndex, mAt: Integer;
begin
  FLock.Enter;
  try
    if FNameBuiltFor = FNameMembership then
    begin
      AHashes := FNameHashes;
      AKeys := FNameKeys;
      AMembership := FNameBuiltFor;
      Exit;
    end;
    // Nur verdrängbare Units (nicht gepinnt, mit Block): Gepinnte sind immer geladen. Unter der Sperre nur die
    // Verweise auf die Kataloge sammeln (Phase 4).
    mMembership := FNameMembership;
    AMembership := mMembership;
    SetLength(mUnits, FFiles.Count);
    mCount := 0;
    for mPair in FFiles do
    begin
      if NameRelevant(mPair.Value) then
      begin
        mUnits[mCount].Key := mPair.Key;
        mUnits[mCount].Symbols := mPair.Value.Catalog.Symbols;
        Inc(mCount);
      end;
    end;
  finally
    FLock.Leave;
  end;
  // Hashen und Sortieren außerhalb der Sperre: Hash (obere 32 Bit) und Nummer des Eintrags (untere).
  mAt := 0;
  for mUnit := 0 to mCount - 1 do
  begin
    Inc(mAt, Length(mUnits[mUnit].Symbols));
  end;
  SetLength(AHashes, mAt);
  SetLength(AKeys, mCount);
  mAt := 0;
  for mUnit := 0 to mCount - 1 do
  begin
    AKeys[mUnit] := mUnits[mUnit].Key;
    for mIndex := 0 to High(mUnits[mUnit].Symbols) do
    begin
      AHashes[mAt] := (UInt64(Cardinal(NameHash(mUnits[mUnit].Symbols[mIndex].Name))) shl 32) or UInt64(mUnit);
      Inc(mAt);
    end;
  end;
  mUnits := nil;
  TArray.Sort<UInt64>(AHashes);
  FLock.Enter;
  try
    Inc(FNameBuilds);
    // Hat sich die Mitgliedschaft inzwischen wieder geändert, gilt das Ergebnis nur für diesen Aufruf.
    if FNameMembership = mMembership then
    begin
      FNameHashes := AHashes;
      FNameKeys := AKeys;
      FNameBuiltFor := mMembership;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndexStore.ColdCandidates(const AName: string; out ACandidates: TArray<string>;
  out AMembership: Int64);
var
  mHashes: TArray<UInt64>;
  mNameKeys: TArray<string>;
  mHash: UInt64;
  mLow, mHigh, mMiddle, mPosition: Integer;
  mKey: string;
begin
  ACandidates := nil;
  NameLookup(mHashes, mNameKeys, AMembership);
  if Length(mHashes) = 0 then
  begin
    Exit;
  end;
  // Erster Eintrag mit diesem Hash (obere 32 Bit), dann alle gleichen; ohne Sperre auf dem eigenen Stand.
  mHash := UInt64(Cardinal(NameHash(AName))) shl 32;
  mLow := 0;
  mHigh := Length(mHashes);
  while mLow < mHigh do
  begin
    mMiddle := (mLow + mHigh) shr 1;
    if mHashes[mMiddle] < mHash then
    begin
      mLow := mMiddle + 1;
    end
    else
    begin
      mHigh := mMiddle;
    end;
  end;
  mPosition := mLow;
  while (mPosition < Length(mHashes)) and ((mHashes[mPosition] shr 32) = (mHash shr 32)) do
  begin
    mKey := mNameKeys[Integer(mHashes[mPosition] and $FFFFFFFF)];
    if IndexText(mKey, ACandidates) < 0 then
    begin
      ACandidates := ACandidates + [mKey];
    end;
    Inc(mPosition);
  end;
end;

function TSymbolIndexStore.ColdKeysLocked(const AName: string; const ACandidates: TArray<string>): TArray<string>;
var
  mKey: string;
  mEntry: TIndexEntry;
  mSymbol: Integer;
begin
  Result := nil;
  for mKey in ACandidates do
  begin
    if not FFiles.TryGetValue(mKey, mEntry) or mEntry.Loaded then
    begin
      Continue;
    end;
    // Gleicher Hash heißt nicht gleicher Name.
    for mSymbol := 0 to High(mEntry.Catalog.Symbols) do
    begin
      if SameText(mEntry.Catalog.Symbols[mSymbol].Name, AName) then
      begin
        Result := Result + [mKey];
        Break;
      end;
    end;
  end;
end;

function TSymbolIndexStore.SnapshotNamed(const AName: string; const ARead: TProc): TArray<string>;
var
  mCandidates: TArray<string>;
  mMembership: Int64;
  mTry: Integer;
  mDone: Boolean;
begin
  Result := nil;
  mTry := 0;
  repeat
    Inc(mTry);
    ColdCandidates(AName, mCandidates, mMembership);
    FLock.Enter;
    try
      // Kam inzwischen eine kalte Unit hinzu, kennt das Namensverzeichnis sie nicht: noch einmal (höchstens dreimal).
      mDone := (mMembership = FNameMembership) or (mTry >= 3);
      if mDone then
      begin
        // Unter derselben Sperre: Jede Unit ist jetzt entweder geladen (ARead) oder kalt (Ergebnis).
        ARead();
        Result := ColdKeysLocked(AName, mCandidates);
      end;
    finally
      FLock.Leave;
    end;
  until mDone;
end;

/// <summary>Symbole AName der geladenen Unit AUnit wie TSymbolRefTables.Locations (Phase 5).</summary>
function NamedIn(const AUnit: TUnitIndex; const AName: string): TArray<TSymbolLocation>;
var
  mPosition, mCount: Integer;
begin
  Result := nil;
  mCount := 0;
  // Über den Index: die Symbol-Records nicht kopieren.
  for mPosition := 0 to High(AUnit.Symbols) do
  begin
    if CompareText(AUnit.Symbols[mPosition].Name, AName) = 0 then
    begin
      SetLength(Result, mCount + 1);
      Result[mCount].UnitName := AUnit.UnitName;
      Result[mCount].FileName := AUnit.Symbols[mPosition].FileName;
      if Result[mCount].FileName = '' then
      begin
        Result[mCount].FileName := AUnit.FileName;
      end;
      Result[mCount].Symbol := AUnit.Symbols[mPosition];
      Inc(mCount);
    end;
  end;
end;

/// <summary>Hat die geladene Unit AUnit ein Symbol AName, auf das AMatch passt (Phase 5)?</summary>
function HasNamedIn(const AUnit: TUnitIndex; const AName: string; const AMatch: TSymbolMatch): Boolean;
var
  mPosition: Integer;
begin
  for mPosition := 0 to High(AUnit.Symbols) do
  begin
    if (CompareText(AUnit.Symbols[mPosition].Name, AName) = 0) and AMatch(AUnit.Symbols[mPosition]) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

procedure TSymbolIndexStore.NoteAddedUsesLocked(const AOld, ANew: TUnitIndex);
var
  mName, mKey: string;
  mEntry: TIndexEntry;
begin
  for mName in ANew.InterfaceUses + ANew.ImplementationUses do
  begin
    if (IndexText(mName, AOld.InterfaceUses) >= 0) or (IndexText(mName, AOld.ImplementationUses) >= 0) then
    begin
      Continue;
    end;
    // Unter dem Namen der Unit zählen, wenn der Index sie kennt (auch über einen Alias).
    mKey := UnitKeyLocked(mName);
    if (mKey <> '') and FFiles.TryGetValue(mKey, mEntry) then
    begin
      FUsage.Note(mEntry.Unit_.UnitName, 4);
    end
    else
    begin
      FUsage.Note(mName, 4);
    end;
  end;
end;

function TSymbolIndexStore.UnitKeyLocked(const AUnitName: string): string;
var
  mTarget: string;
  mFiles: TArray<string>;
begin
  // L2: Mehrere Dateien gleichen Namens: die beste (Rang, dann Reihenfolge).
  if FUnitFiles.TryGetValue(UpperCase(AUnitName), mFiles) then
  begin
    Exit(mFiles[0]);
  end;
  // Wie dcc: uses WinTypes lädt Winapi.Windows. Eine Unit, die selbst so heißt, geht vor.
  Result := '';
  if TUnitAliases.Target(FAliases, AUnitName, mTarget) and FUnitFiles.TryGetValue(UpperCase(mTarget), mFiles) then
  begin
    Result := mFiles[0];
  end;
end;

{ TSymbolIndexStore: Suche über geladene und kalte Units (ISymbolIndex) }

function TSymbolIndexStore.FindSymbols(const AName: string): TArray<TSymbolLocation>;
var
  mFound: TArray<TSymbolLocation>;
  mKeys: TArray<string>;
  mKey: string;
  mUnit: TUnitIndex;
begin
  // Verweise der geladenen Units und die kalten Units mit diesem Namen oberster Ebene (Katalog) im selben Augenblick
  // (Phase 5).
  mKeys := SnapshotNamed(AName,
    procedure
    begin
      mFound := FRefs.ByName(AName);
    end);
  // Die kalten einzeln laden und ihre Symbole gleich übernehmen: Das Verdrängen läuft weiter (auch die eben geladene
  // darf wieder gehen), die Antwort bleibt vollständig, und nie liegen alle Units eines häufigen Namens zugleich im
  // Speicher.
  for mKey in mKeys do
  begin
    if LoadKey(mKey, mUnit) then
    begin
      mFound := mFound + NamedIn(mUnit, AName);
    end;
    mUnit := Default(TUnitIndex);
  end;
  Result := mFound;
end;

function TSymbolIndexStore.HasSymbol(const AName: string; const AMatch: TSymbolMatch): Boolean;
var
  mHas: Boolean;
  mKeys: TArray<string>;
  mKey: string;
  mUnit: TUnitIndex;
begin
  mHas := False;
  mKeys := SnapshotNamed(AName,
    procedure
    begin
      mHas := FRefs.HasName(AName, AMatch);
    end);
  if mHas then
  begin
    Exit(True);
  end;
  // Kalte Units nur, solange nichts gefunden ist (Phase 5).
  for mKey in mKeys do
  begin
    if LoadKey(mKey, mUnit) and HasNamedIn(mUnit, AName, AMatch) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

end.
