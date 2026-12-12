unit dpcc.Common.Index.SymbolIndex;

// Threadsicherer Symbolindex im Speicher. Schlüssel sind Unit-Namen und
// Dateinamen ohne Groß-/Kleinschreibung; Symbolnamen und Vorfahren werden
// beim Hinzufügen einer Unit in Nachschlagetabellen eingetragen.
//
// Nachschlagetabellen (Diagnoselog 15.10.2026): FindSymbols und Descendants
// liefen früher über alle Symbole aller Units. Mit eingelesener Bibliothek
// (über 5000 Units) kostete jeder Aufruf mehrere Zehntel Sekunden; Prüfregeln
// rufen ihn je Methode und Vorfahr auf, eine Datei brauchte so 30 s bis über
// 200 s. Jetzt verweist je Name (und je Vorfahr ohne Unit-Präfix) eine Liste
// auf Platz der Unit und Position des Symbols. Ersetzte oder entfernte Units
// lassen ihre Verweise als tot zurück (Platz ohne Datei); überwiegen die
// toten, werden die Tabellen neu aufgebaut.
//
// Speicherbudget (#185): Zeichenketten kommen in einen Pool. Übersteigt der
// geschätzte Bedarf das Budget, werden zuerst Bibliotheks-Units kompakt
// gehalten (nur interface-Symbole, ohne Verwendungen), dann die Verwendungen
// der Projekt-Units ausgelagert (#492; sie bleiben im Cache auf der Platte),
// zuletzt Projekt-Units kompakt gehalten. Die Verwendungen der Projekt-Units
// gehen erst nach den Bibliotheken: Ohne sie lesen projektweite Regeln
// (unused-public-member) jede Datei der Gruppe, und der Prüflauf staut sich
// (Abbrüche in 2.0-stable). MemoryParts teilt
// die Schätzung für das Fenster „dpcc-Server“ (#1356) in Projekt, Bibliothek
// und Verwendungen; die Anteile laufen beim Hinzufügen und Entfernen mit.
//
// Heißer Pfad: Units liefert einen Schnappschuss, der bis zur nächsten Änderung gilt,
// statt bei jedem Aufruf alle Units zu kopieren; UnavailableUnits nur die Units mit nicht geltenden
// Zweigen. Das Einordnen der Zeichenketten in den Pool läuft außerhalb der Index-Sperre unter einer
// eigenen, damit Leser nicht auf das Einlesen großer Units warten.
//
// Gleichnamige Units (L2): Je Unit-Name stehen alle Dateien in FUnitFiles, nach Rang (IIndexUnitScopes.RankOf,
// ohne: Projekt vor Bibliothek) und bei gleichem Rang in der Reihenfolge, in der der Index die Datei zum ersten Mal
// sah. FindUnit nimmt die erste; welche für eine Datei gilt, entscheidet die Namensauflösung über UnitFiles und
// UnitScopes. Entfernen einer Datei lässt die anderen gleichen Namens stehen (vorher verlor der Name den Eintrag).
//
// Unit-Aliase: FindUnit führt einen Alias (WinTypes → Winapi.Windows) auf seine
// Unit, wenn es keine Unit dieses Namens gibt. Die Vorgaben von Delphi gelten
// immer, AddUnitAliases ergänzt die Aliase der geladenen Projekte.
//
// Speicher (Speicher-Optimierung Phase 2, c4): Die Nachschlagetabellen vergleichen Namen ohne Groß-/Kleinschreibung
// (wie CompareText) und nutzen den Namen des Symbols selbst als Schlüssel statt einer großgeschriebenen Kopie. Je
// Schlüssel steht nur der Anfang und das Ende einer Kette; die Verweise liegen in Blöcken zu cNodeChunk Knoten statt
// in einer eigenen Liste je Name (vorher rund 44 MB für die Bibliothek).
//
// Speicher-Optimierung Phase 3 (bedarfsweises Laden):
// - Jede Unit hat einen Eintrag (TIndexEntry) mit Kopf und Katalog (TCatalogUnit: importierbare Symbole, uses,
//   erste Typen). Die vollen Symbole hält der Index nur für geladene Units. Gepinnt (nie verdrängt) sind alle
//   Units, die AddUnit bringt (Projekt, Suchpfade, uses-Hülle der Projekte) und die, deren Namen eine Projekt-Unit
//   in ihren uses nennt (auch offene Dokumente nach dem Tippen). Bibliotheks-Units aus der Bibliotheksstufe kommen
//   über AddCold nur mit Katalog und Block (IIndexUnitSource) bzw. über AddEvictable verdrängbar in den Index.
// - FindUnit und FindFile laden eine verdrängte Unit aus ihrem Block nach (außerhalb der Sperre; ein zweiter
//   Leser derselben Unit übernimmt das erste Ergebnis). FindSymbols und HasSymbol laden vorher die verdrängten
//   Units, deren Katalog einen Eintrag dieses Namens hat (Symbole oberster Ebene); Mitglieder verdrängter Units
//   finden sie nicht. Descendants sieht nur geladene Units. FindHeader und FindUnitHeader laden nie.
// - Verdrängt wird immer die ganze Unit, sobald die verdrängbaren Units zusammen mehr als cEvictableBudget
//   belegen: zuerst die am seltensten genutzte (Zähler mit Alterung je cAgingLoads Ladevorgänge), bei Gleichstand
//   die am längsten nicht genutzte. Der Katalogeintrag bleibt. Ihre Verweise entfernt der Index gezielt aus den
//   Nachschlagetabellen (die Knoten kommen in eine Freiliste) statt tote zurückzulassen.
// - Laden und Verdrängen ändern Generation nicht: Katalog, Namensindex der Import-Vorschläge (TImportNames) und
//   gemerkte Antworten (TIndexNameFacts) bleiben gültig. Leser halten referenzgezählte Kopien der Symbole; eine
//   Unit zu verdrängen gibt nur die Verweise des Index frei.
//
// Speicher-Optimierung Phase 4 (Korrektheit, Verdrängen ohne Flattern, kürzere Sperren):
// - FindSymbols und HasSymbol finden alle Units eines Namens, auch wenn das Laden der letzten eine eben geladene
//   desselben Namens wieder verdrängt (seit Phase 5 ohne aufgeschobenes Verdrängen, siehe unten).
// - Units aus den uses einer Projekt-Unit und oft genutzte (Nutzungsstatistik) gelten als geschützt (Guarded) und
//   zählen wie gepinnte nicht gegen cEvictableBudget; das Budget gilt nur für die tatsächlich verdrängbaren
//   (FCandidateBytes). Vorher zählten sie mit, wurden aber nie verdrängt: Lagen sie über 32 MB, verdrängte jedes
//   Nachladen alle übrigen. Ändern sich die uses, prüft der nächste Verdrängungslauf den Schutz neu (FGuardDirty).
// - Verdrängen sammelt die Kandidaten einmal, sortiert sie (seltener genutzt, länger nicht genutzt) und verdrängt dann
//   in einem Durchgang; ohne Überschreitung kostet es nichts.
// - Die Verweise einer verdrängbaren Unit merkt sich ihr Platz (Knotennummern). Verdrängen markiert sie tot, räumt
//   kurze Ketten gleich auf und lange beim nächsten Lesen (statt jede Namenskette wie Create oder Count ganz zu
//   durchlaufen); der Platz wird wiederverwendet.
// - Das Namensverzeichnis der kalten Units (FNameHashes) hängt an der Menge der verdrängbaren Einträge
//   (FNameMembership), nicht an Generation: Tippen in einer Projekt-Unit baut es nicht neu. Gebaut wird es außerhalb
//   der Sperre.
// - Lädt ein zweiter Thread dieselbe kalte Unit, wartet er auf das Ergebnis des ersten (TIndexLoadSignal), statt den
//   Block ein zweites Mal zu lesen. Größe und Katalog einer Unit entstehen vor der Sperre und nur einmal.
//
// Speicher-Optimierung Phase 5 (Review der Phase 4):
// - FindSymbols liest unter einer Sperre die Verweise der geladenen Units und merkt sich die kalten Units, deren
//   Katalog den Namen hat; jede Unit ist in diesem Augenblick entweder geladen oder kalt. Danach lädt es die kalten
//   einzeln und übernimmt ihre Symbole dieses Namens sofort; das Verdrängen läuft dabei normal weiter, für alle
//   Threads. Phase 4 schob es für den ganzen Index auf, solange eine Suche lud (FEvictDefer): Bei häufigen Namen
//   (Register) lagen alle ihre Units zugleich im Speicher, und auch andere Threads verdrängten nichts. Die Spitze einer
//   Suche ist jetzt höchstens die Grenze der verdrängbaren Units plus eine Unit plus die gefundenen Symbole.
// - HasSymbol prüft erst die geladenen Units und lädt kalte nur, solange es nichts gefunden hat.
// - Beim Tippen ändert sich der Schutz der Units aus den uses nicht mehr bei jeder neuen Fassung (nur ein neu
//   hinzugekommener oder weggefallener Name macht ihn ungültig, FGuardDirty).
// - Scheitert das Nachladen, weil der Block inzwischen an eine neue Datei gebunden wurde (BindSources), lädt LoadKey
//   aus dem neuen Block, statt die Unit aus dem Index zu nehmen.
//
// L3 (Include-Dateien verdrängter Units): Je Include-Datei (groß) die Dateischlüssel der Units, die sie einbinden
// (FIncludeOwners, IIndexIncludeOwners), gepflegt beim Eintragen und Entfernen jeder Unit aus ihrem Kopf
// (TUnitIndex.Includes); kalte Units bringen ihn aus dem Verzeichnis des Caches mit. Nur verwaltete Verweise auf die
// Schlüssel; ein Eintrag je Include-Datei.
//
// Aufteilung: Die Nachschlagetabellen stehen in dpcc.Common.Index.SymbolIndex.RefTables, Eintrag, Ladevorgang und
// Zählerstände in dpcc.Common.Index.SymbolIndex.Entries, Zustand und Buchführung unter der Sperre samt Laden,
// Verdrängen und Namenssuche in dpcc.Common.Index.SymbolIndex.Store (Basisklasse TSymbolIndexStore). Hier bleiben
// die öffentliche Klasse TSymbolIndex und die bisherigen Typnamen als Aliase.

interface

uses
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.SymbolIndex.RefTables,
  dpcc.Common.Index.SymbolIndex.Entries,
  dpcc.Common.Index.SymbolIndex.Store;

type
  // Unter den bisherigen Namen; die Typen stehen in den Units RefTables und Entries.
  TSymbolRefTables = dpcc.Common.Index.SymbolIndex.RefTables.TSymbolRefTables;
  TSymbolIndexTotals = dpcc.Common.Index.SymbolIndex.Entries.TSymbolIndexTotals;
  TIndexLoadSignal = dpcc.Common.Index.SymbolIndex.Entries.TIndexLoadSignal;
  TIndexEntry = dpcc.Common.Index.SymbolIndex.Entries.TIndexEntry;

  /// <summary>Öffentliche Schnittstelle des Symbolindex. Konstanten (cEvictableBudget …), Felder, die Arbeit unter
  /// der Sperre sowie FindSymbols und HasSymbol erbt die Klasse von TSymbolIndexStore.</summary>
  TSymbolIndex = class(TSymbolIndexStore, ISymbolIndex, IIndexIncludeOwners)
  public
    destructor Destroy; override;
    { ISymbolIndex }
    procedure AddUnit(const AUnit: TUnitIndex);
    procedure RemoveFile(const AFileName: string);
    function FindUnit(const AUnitName: string; out AUnit: TUnitIndex): Boolean;
    procedure AddUnitAliases(const AAliases: TArray<TPair<string, string>>);
    function FindFile(const AFileName: string; out AUnit: TUnitIndex): Boolean;
    function Descendants(const ATypeName: string): TArray<TSymbolLocation>;
    function Units: TArray<TUnitIndex>;
    function UnavailableUnits: TArray<TUnitIndex>;
    function UnitCount: Integer;
    function SymbolCount: Integer;
    function MemoryBytes: Int64;
    function MemoryParts: TIndexMemoryParts;
    function CompactCount: Integer;
    function OffloadedCount: Integer;
    procedure SetBudget(ABytes: Int64);
    function Budget: Int64;
    function Generation: Int64;
    procedure ReleaseStringPool;
    function FindHeader(const AFileName: string; out AUnit: TUnitIndex): Boolean;
    function FindUnitHeader(const AUnitName: string; out AUnit: TUnitIndex): Boolean;
    function CatalogUnits: TArray<TCatalogUnit>;
    function StoredUnits: TArray<TIndexStoredUnit>;
    procedure AddEvictable(const AUnit: TUnitIndex; const ASource: IIndexUnitSource);
    procedure AddCold(const AHeader: TUnitIndex; const ACatalog: TCatalogUnit; const ASource: IIndexUnitSource;
      ASymbolCount, AUnavailableCount, AUsageCount: Integer);
    function Pin(const AFileName: string; out AWasPinned: Boolean): Boolean;
    function BindSources(const AHeaders: TArray<TUnitIndex>; const ASources: TArray<IIndexUnitSource>): Integer;
    function LazyStats: TIndexLazyStats;
    procedure SetUsage(const AUsage: IIndexUsage);
    function Usage: IIndexUsage;
    function UnitFiles(const AUnitName: string): TArray<string>;
    procedure SetUnitScopes(const AScopes: IIndexUnitScopes);
    function UnitScopes: IIndexUnitScopes;
    procedure SetStaleCheck(const ACheck: IIndexStaleCheck);
    function StaleCheck: IIndexStaleCheck;
    procedure TrimEvictable;
    { IIndexIncludeOwners }
    function IncludeOwner(const AIncludeFile: string): string;
    /// <summary>So oft wurde das Namensverzeichnis der kalten Units gebaut (Tests, Phase 4).</summary>
    function NameLookupBuilds: Integer;
    /// <summary>So oft suchte der Index Units zum Verdrängen (Tests, Phase 4).</summary>
    function EvictionRuns: Integer;
    /// <summary>So oft prüfte der Index den Schutz aller geladenen Units neu (Tests, Phase 5).</summary>
    function GuardRefreshes: Integer;
    /// <summary>Belegte Plätze und Knoten der Verweistabellen (Tests, Phase 4).</summary>
    function RefSlots: Integer;
    function RefNodes: Integer;
  end;

implementation

uses
  System.SysUtils,
  System.SyncObjs,
  System.Math,
  dpcc.Common.Projects.UnitAliases,
  dpcc.Common.Index.Memory,
  dpcc.Common.Index.NameIndex;

{ TSymbolIndex }

destructor TSymbolIndex.Destroy;
begin
  // Namensindex der Import-Vorschläge (#617) hält sonst unseren Katalog fest.
  TImportNames.Forget(Self);
  inherited;
end;

function TSymbolIndex.IncludeOwner(const AIncludeFile: string): string;
var
  mOwners: TArray<string>;
  mKey: string;
  mEntry: TIndexEntry;
  mRank, mBestRank: Integer;
begin
  Result := '';
  FLock.Enter;
  try
    if not FIncludeOwners.TryGetValue(AnsiUpperCase(AIncludeFile), mOwners) then
    begin
      Exit;
    end;
    mBestRank := MaxInt;
    for mKey in mOwners do
    begin
      if not FFiles.TryGetValue(mKey, mEntry) then
      begin
        Continue;
      end;
      // Eine geladene Unit braucht kein Nachladen.
      if mEntry.Loaded then
      begin
        Exit(mEntry.Unit_.FileName);
      end;
      if not FFileRank.TryGetValue(mKey, mRank) then
      begin
        mRank := MaxInt - 1;
      end;
      if mRank < mBestRank then
      begin
        mBestRank := mRank;
        Result := mEntry.Unit_.FileName;
      end;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.TrimEvictable;
begin
  FLock.Enter;
  try
    EvictLocked(nil, 0);
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.AddUnit(const AUnit: TUnitIndex);
var
  mKey: string;
  mPooled: TUnitIndex;
  mOld: TIndexEntry;
  mCatalog: TCatalogUnit;
  mBytes, mUsageBytes: Int64;
begin
  mKey := AnsiUpperCase(AUnit.FileName);
  mPooled := AUnit;
  // Eigene Kopie der Arrays, damit der Pool die Einträge des Aufrufers nicht ändert. Kopieren und Einordnen
  // in den Pool außerhalb von FLock: Leser warten sonst auf jede große Unit. Zwei
  // gleichzeitige Aufrufe für dieselbe Datei können sich dadurch überholen; das Ergebnis ist dann wie bei
  // umgekehrter Aufrufreihenfolge. Der Index-Builder liest jede Datei nur aus einem Thread.
  mPooled.InterfaceUses := Copy(AUnit.InterfaceUses);
  mPooled.ImplementationUses := Copy(AUnit.ImplementationUses);
  mPooled.Symbols := Copy(AUnit.Symbols);
  FPoolLock.Enter;
  try
    FPool.InternUnit(mPooled);
  finally
    FPoolLock.Leave;
  end;
  // Katalog und Größen ebenfalls vor der Sperre und nur einmal (Phase 4).
  mCatalog := TCatalogUnit.FromUnit(mPooled);
  mBytes := TIndexMemory.UnitBytes(mPooled);
  mUsageBytes := TIndexMemory.UsageBytes(mPooled);
  FLock.Enter;
  try
    // Eine Projekt-Unit ändert sich (Tippen, Speichern): neue uses zählen in der Nutzungsstatistik (Phase 3).
    if (FUsage <> nil) and not mPooled.Library_ and FFiles.TryGetValue(mKey, mOld) and mOld.Loaded then
    begin
      NoteAddedUsesLocked(mOld.Unit_, mPooled);
    end;
    // Die uses der neuen Fassung zählen schon, bevor die alte herausfällt: Namen in beiden Fassungen fallen so nicht
    // kurz aus den uses, und der Schutz ihrer Units muss nicht neu geprüft werden (Tippen, Phase 4).
    ChangeUsesPins(mPooled, 1);
    try
      RemoveFileLocked(mKey);
      AddPreparedLocked(mKey, mPooled, mCatalog, mBytes, mUsageBytes, True, nil);
    finally
      ChangeUsesPins(mPooled, -1);
    end;
    ShrinkLocked;
    CleanRefsLocked;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.AddEvictable(const AUnit: TUnitIndex; const ASource: IIndexUnitSource);
var
  mKey: string;
  mPooled: TUnitIndex;
  mCatalog: TCatalogUnit;
  mBytes, mUsageBytes: Int64;
begin
  mKey := AnsiUpperCase(AUnit.FileName);
  mPooled := AUnit;
  mPooled.InterfaceUses := Copy(AUnit.InterfaceUses);
  mPooled.ImplementationUses := Copy(AUnit.ImplementationUses);
  mPooled.Symbols := Copy(AUnit.Symbols);
  FPoolLock.Enter;
  try
    FPool.InternUnit(mPooled);
  finally
    FPoolLock.Leave;
  end;
  mCatalog := TCatalogUnit.FromUnit(mPooled);
  mBytes := TIndexMemory.UnitBytes(mPooled);
  mUsageBytes := TIndexMemory.UsageBytes(mPooled);
  FLock.Enter;
  try
    RemoveFileLocked(mKey);
    AddPreparedLocked(mKey, mPooled, mCatalog, mBytes, mUsageBytes, False, ASource);
    EvictLocked(nil);
    CleanRefsLocked;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.AddCold(const AHeader: TUnitIndex; const ACatalog: TCatalogUnit;
  const ASource: IIndexUnitSource; ASymbolCount, AUnavailableCount, AUsageCount: Integer);
var
  mKey: string;
  mEntry: TIndexEntry;
begin
  mKey := AnsiUpperCase(AHeader.FileName);
  FLock.Enter;
  try
    RemoveFileLocked(mKey);
    mEntry := NewEntry;
    mEntry.Unit_ := HeaderOf(AHeader);
    mEntry.Catalog := ACatalog;
    mEntry.CatalogBytes := ACatalog.Bytes;
    mEntry.Source := ASource;
    mEntry.SymbolCount := ASymbolCount;
    mEntry.UnavailableCount := AUnavailableCount;
    mEntry.UsageCount := AUsageCount;
    FFiles.Add(mKey, mEntry);
    Inc(FCatalogBytes, mEntry.CatalogBytes);
    Inc(FColdSymbols, ASymbolCount);
    FCatalogSnapshot := nil;
    Inc(FGeneration);
    if NameRelevant(mEntry) then
    begin
      Inc(FNameMembership);
    end;
    LinkUnitFileLocked(UpperCase(AHeader.UnitName), mKey, AHeader.Library_);
    LinkIncludesLocked(mKey, AHeader.Includes);
    CleanRefsLocked;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.Pin(const AFileName: string; out AWasPinned: Boolean): Boolean;
var
  mKey: string;
  mEntry: TIndexEntry;
  mUnit: TUnitIndex;
  mLoaded: Boolean;
begin
  AWasPinned := False;
  mKey := AnsiUpperCase(AFileName);
  FLock.Enter;
  try
    if not FFiles.TryGetValue(mKey, mEntry) then
    begin
      Exit(False);
    end;
    AWasPinned := mEntry.Pinned;
    // Gepinnte gehören nicht mehr ins Namensverzeichnis der kalten Units (Phase 4).
    if NameRelevant(mEntry) then
    begin
      Inc(FNameMembership);
    end;
    Account(mEntry, -1);
    mEntry.Pinned := True;
    mEntry.Guarded := False;
    Account(mEntry, 1);
    mLoaded := mEntry.Loaded;
  finally
    FLock.Leave;
  end;
  Result := mLoaded or LoadKey(mKey, mUnit);
end;

function TSymbolIndex.BindSources(const AHeaders: TArray<TUnitIndex>;
  const ASources: TArray<IIndexUnitSource>): Integer;
var
  mIndex: Integer;
  mEntry: TIndexEntry;
begin
  Result := 0;
  FLock.Enter;
  try
    for mIndex := 0 to Min(High(AHeaders), High(ASources)) do
    begin
      // Auch gepinnte: Ihr Block dient dem nächsten Cache als Kopie (verdrängt werden sie trotzdem nie).
      if (ASources[mIndex] = nil) or not FFiles.TryGetValue(AnsiUpperCase(AHeaders[mIndex].FileName), mEntry) or
        (mEntry.Unit_.Hash <> AHeaders[mIndex].Hash) or (mEntry.Unit_.Stamp <> AHeaders[mIndex].Stamp) then
      begin
        Continue;
      end;
      Account(mEntry, -1);
      // Eine nicht gepinnte Unit bekommt ihren ersten Block: Ab jetzt gehört sie ins Namensverzeichnis der kalten
      // Units (Phase 4; vorher fehlte sie dort, war sie einmal verdrängt).
      if (mEntry.Source = nil) and not mEntry.Pinned then
      begin
        Inc(FNameMembership);
      end;
      mEntry.Source := ASources[mIndex];
      Account(mEntry, 1);
      Inc(Result);
    end;
    // Ohne Block blieben im Bibliotheksstufen-Aufbau ohne Cache alle Units geladen; jetzt dürfen sie gehen.
    EvictLocked(nil);
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.RemoveFile(const AFileName: string);
begin
  FLock.Enter;
  try
    RemoveFileLocked(AnsiUpperCase(AFileName));
    CleanRefsLocked;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.UnitFiles(const AUnitName: string): TArray<string>;
begin
  FLock.Enter;
  try
    if FUnitFiles.TryGetValue(UpperCase(AUnitName), Result) then
    begin
      // Kopie: Das Array im Index ändert sich mit jedem Eintragen.
      Result := Copy(Result);
    end
    else
    begin
      Result := nil;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.SetUnitScopes(const AScopes: IIndexUnitScopes);
begin
  FLock.Enter;
  try
    FUnitScopes := AScopes;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.UnitScopes: IIndexUnitScopes;
begin
  FLock.Enter;
  try
    Result := FUnitScopes;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.SetStaleCheck(const ACheck: IIndexStaleCheck);
begin
  FLock.Enter;
  try
    FStaleCheck := ACheck;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.StaleCheck: IIndexStaleCheck;
begin
  FLock.Enter;
  try
    Result := FStaleCheck;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.FindUnit(const AUnitName: string; out AUnit: TUnitIndex): Boolean;
var
  mKey: string;
  mEntry: TIndexEntry;
  mCold: Boolean;
begin
  mCold := False;
  FLock.Enter;
  try
    mKey := UnitKeyLocked(AUnitName);
    Result := (mKey <> '') and FFiles.TryGetValue(mKey, mEntry);
    if Result then
    begin
      if mEntry.Loaded then
      begin
        TouchLocked(mEntry);
        AUnit := mEntry.Unit_;
      end
      else
      begin
        mCold := True;
      end;
    end;
  finally
    FLock.Leave;
  end;
  if mCold then
  begin
    Result := LoadKey(mKey, AUnit);
  end;
end;

function TSymbolIndex.FindUnitHeader(const AUnitName: string; out AUnit: TUnitIndex): Boolean;
var
  mKey: string;
  mEntry: TIndexEntry;
begin
  FLock.Enter;
  try
    mKey := UnitKeyLocked(AUnitName);
    Result := (mKey <> '') and FFiles.TryGetValue(mKey, mEntry);
    if Result then
    begin
      AUnit := mEntry.Unit_;
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.AddUnitAliases(const AAliases: TArray<TPair<string, string>>);
begin
  FLock.Enter;
  try
    // Die neuen zuerst: Ein Projekt kann einen Alias der Vorgaben anders belegen.
    FAliases := TUnitAliases.Merge(AAliases, FAliases);
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.FindFile(const AFileName: string; out AUnit: TUnitIndex): Boolean;
var
  mKey: string;
  mEntry: TIndexEntry;
  mCold: Boolean;
begin
  mKey := AnsiUpperCase(AFileName);
  mCold := False;
  FLock.Enter;
  try
    Result := FFiles.TryGetValue(mKey, mEntry);
    if Result then
    begin
      if mEntry.Loaded then
      begin
        TouchLocked(mEntry);
        AUnit := mEntry.Unit_;
      end
      else
      begin
        mCold := True;
      end;
    end;
  finally
    FLock.Leave;
  end;
  if mCold then
  begin
    Result := LoadKey(mKey, AUnit);
  end;
end;

function TSymbolIndex.FindHeader(const AFileName: string; out AUnit: TUnitIndex): Boolean;
var
  mEntry: TIndexEntry;
begin
  FLock.Enter;
  try
    Result := FFiles.TryGetValue(AnsiUpperCase(AFileName), mEntry);
    if Result then
    begin
      AUnit := mEntry.Unit_;
    end;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.Descendants(const ATypeName: string): TArray<TSymbolLocation>;
var
  mKey: string;
begin
  mKey := LastPart(ATypeName);
  if mKey = '' then
  begin
    Exit(nil);
  end;
  // Nur geladene Units: Der Katalog kennt die Vorfahren der Mitglieder verdrängter Units nicht (Phase 3).
  FLock.Enter;
  try
    Result := FRefs.ByAncestor(mKey);
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.Units: TArray<TUnitIndex>;
var
  mList: TList<TUnitIndex>;
  mEntry: TIndexEntry;
begin
  FLock.Enter;
  try
    // Schnappschuss der geladenen Units bis zur nächsten Änderung; dynamische Arrays sind referenzgezählt.
    if FUnitsSnapshot = nil then
    begin
      mList := TList<TUnitIndex>.Create;
      try
        mList.Capacity := FFiles.Count;
        for mEntry in FFiles.Values do
        begin
          if mEntry.Loaded then
          begin
            mList.Add(mEntry.Unit_);
          end;
        end;
        FUnitsSnapshot := mList.ToArray;
      finally
        mList.Free;
      end;
    end;
    Result := FUnitsSnapshot;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.CatalogUnits: TArray<TCatalogUnit>;
var
  mEntry: TIndexEntry;
  mIndex: Integer;
begin
  FLock.Enter;
  try
    if (FCatalogSnapshot = nil) and (FFiles.Count > 0) then
    begin
      SetLength(FCatalogSnapshot, FFiles.Count);
      mIndex := 0;
      for mEntry in FFiles.Values do
      begin
        FCatalogSnapshot[mIndex] := mEntry.Catalog;
        Inc(mIndex);
      end;
    end;
    Result := FCatalogSnapshot;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.StoredUnits: TArray<TIndexStoredUnit>;
var
  mEntry: TIndexEntry;
  mIndex: Integer;
begin
  FLock.Enter;
  try
    SetLength(Result, FFiles.Count);
    mIndex := 0;
    for mEntry in FFiles.Values do
    begin
      Result[mIndex].Unit_ := mEntry.Unit_;
      Result[mIndex].Catalog := mEntry.Catalog;
      Result[mIndex].Source := mEntry.Source;
      Result[mIndex].Loaded := mEntry.Loaded;
      Result[mIndex].Pinned := mEntry.Pinned;
      Result[mIndex].SymbolCount := mEntry.SymbolCount;
      Result[mIndex].UnavailableCount := mEntry.UnavailableCount;
      Result[mIndex].UsageCount := mEntry.UsageCount;
      Inc(mIndex);
    end;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.UnavailableUnits: TArray<TUnitIndex>;
var
  mKey: string;
  mFound: TList<TUnitIndex>;
  mEntry: TIndexEntry;
begin
  mFound := TList<TUnitIndex>.Create;
  try
    FLock.Enter;
    try
      for mKey in FUnavailable.Keys do
      begin
        if FFiles.TryGetValue(mKey, mEntry) and mEntry.Loaded then
        begin
          mFound.Add(mEntry.Unit_);
        end;
      end;
    finally
      FLock.Leave;
    end;
    Result := mFound.ToArray;
  finally
    mFound.Free;
  end;
end;

function TSymbolIndex.Generation: Int64;
begin
  FLock.Enter;
  try
    Result := FGeneration;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.UnitCount: Integer;
begin
  FLock.Enter;
  try
    Result := FFiles.Count;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.MemoryBytes: Int64;
begin
  FLock.Enter;
  try
    // Geladene Units und der Katalog aller Units (Phase 3).
    Result := FTotals.Bytes + FCatalogBytes;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.MemoryParts: TIndexMemoryParts;
begin
  FLock.Enter;
  try
    Result.UsageBytes := FTotals.UsageBytes;
    // Der Katalog zählt zur Bibliothek (fast alle seine Units sind Bibliotheks-Units).
    Result.LibraryBytes := FTotals.LibraryBytes + FCatalogBytes;
    Result.ProjectBytes := FTotals.Bytes - FTotals.UsageBytes - FTotals.LibraryBytes;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.CompactCount: Integer;
begin
  FLock.Enter;
  try
    Result := FTotals.CompactCount;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.OffloadedCount: Integer;
begin
  FLock.Enter;
  try
    Result := FTotals.OffloadedCount;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.SetBudget(ABytes: Int64);
begin
  FLock.Enter;
  try
    FBudget := ABytes;
    ShrinkLocked;
    CleanRefsLocked;
  finally
    FLock.Leave;
  end;
end;

procedure TSymbolIndex.ReleaseStringPool;
begin
  FPoolLock.Enter;
  try
    FPool.Free;
    FPool := TStringPool.Create;
  finally
    FPoolLock.Leave;
  end;
end;

function TSymbolIndex.Budget: Int64;
begin
  FLock.Enter;
  try
    Result := FBudget;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.SymbolCount: Integer;
begin
  FLock.Enter;
  try
    // Auch die Symbole verdrängter Units (Zahl aus dem Verzeichnis des Caches).
    Result := FTotals.SymbolCount + FColdSymbols;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.LazyStats: TIndexLazyStats;
var
  mEntry: TIndexEntry;
  mSamples: TArray<Double>;
  mCount: Integer;
begin
  Result := Default(TIndexLazyStats);
  FLock.Enter;
  try
    Result.CatalogUnits := FFiles.Count;
    Result.CatalogBytes := FCatalogBytes;
    // Geschützte (uses einer Projekt-Unit, oft genutzt) zählen wie gepinnte (Phase 4).
    if FGuardDirty then
    begin
      RefreshGuardsLocked;
    end;
    for mEntry in FFiles.Values do
    begin
      if not mEntry.Loaded then
      begin
        Inc(Result.Cold);
        Continue;
      end;
      Inc(Result.Loaded);
      if mEntry.Pinned or (mEntry.Source = nil) or mEntry.Guarded then
      begin
        Inc(Result.Pinned);
      end
      else
      begin
        Inc(Result.Evictable);
      end;
    end;
    Result.EvictableBytes := FCandidateBytes;
    Result.Loads := FLoads;
    Result.Evictions := FEvictions;
    Result.LoadMaxMs := FLoadMaxMs;
    Result.LargestLoadBytes := FLargestLoadBytes;
    Result.LargestLoadMs := FLargestLoadMs;
    mCount := Min(FLoadMsCount, cLoadSamples);
    mSamples := Copy(FLoadMs, 0, mCount);
  finally
    FLock.Leave;
  end;
  if Length(mSamples) > 0 then
  begin
    TArray.Sort<Double>(mSamples);
    Result.LoadMedianMs := mSamples[Length(mSamples) div 2];
  end;
end;

procedure TSymbolIndex.SetUsage(const AUsage: IIndexUsage);
begin
  FLock.Enter;
  try
    FUsage := AUsage;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.Usage: IIndexUsage;
begin
  FLock.Enter;
  try
    Result := FUsage;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.NameLookupBuilds: Integer;
begin
  FLock.Enter;
  try
    Result := FNameBuilds;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.EvictionRuns: Integer;
begin
  FLock.Enter;
  try
    Result := FEvictionRuns;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.GuardRefreshes: Integer;
begin
  FLock.Enter;
  try
    Result := FGuardRefreshes;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.RefSlots: Integer;
begin
  FLock.Enter;
  try
    Result := FRefs.SlotCount;
  finally
    FLock.Leave;
  end;
end;

function TSymbolIndex.RefNodes: Integer;
begin
  FLock.Enter;
  try
    Result := FRefs.NodeCount;
  finally
    FLock.Leave;
  end;
end;

end.
