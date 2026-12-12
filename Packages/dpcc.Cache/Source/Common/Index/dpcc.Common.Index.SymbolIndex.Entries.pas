unit dpcc.Common.Index.SymbolIndex.Entries;

// Bausteine des Symbolindex je Unit: Eintrag (TIndexEntry), Ladevorgang einer kalten Unit (TIndexLoadSignal),
// Zählerstände (TSymbolIndexTotals) und HeaderOf. Eigenständig, weil der Zustand des Index
// (dpcc.Common.Index.SymbolIndex.Store) und die öffentliche Klasse (dpcc.Common.Index.SymbolIndex) sie beide
// brauchen; dpcc.Common.Index.SymbolIndex reicht die Typen unter denselben Namen weiter.

interface

uses
  System.SyncObjs,
  dpcc.Common.Index.Contract;

type
  /// <summary>Zählerstände des Symbolindex: Symbole, geschätzte Bytes samt Anteilen (#1356: Verwendungen aller Units,
  /// Bibliotheks-Units ohne Verwendungen), kompakte Units und Units mit ausgelagerten Verwendungen.</summary>
  TSymbolIndexTotals = record
    SymbolCount: Integer;
    Bytes: Int64;
    UsageBytes: Int64;
    LibraryBytes: Int64;
    CompactCount: Integer;
    OffloadedCount: Integer;
    /// <summary>Zählt AUnit hinzu (ASign = 1) oder heraus (ASign = -1); ABytes und AUsageBytes sind ihre geschätzten
    /// Größen (TIndexMemory.UnitBytes, UsageBytes), einmal berechnet (Phase 4).</summary>
    procedure Count(const AUnit: TUnitIndex; ASign: Integer; ABytes, AUsageBytes: Int64);
  end;

  /// <summary>Ein Ladevorgang einer kalten Unit (Phase 4): Ein zweiter Leser derselben Unit wartet darauf, statt ihren
  /// Block noch einmal zu lesen. Referenzgezählt, damit der Wartende ihn auch hält, wenn der Eintrag inzwischen
  /// ersetzt ist.</summary>
  TIndexLoadSignal = class(TInterfacedObject)
  private
    FDone: TEvent;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Signal;
    procedure WaitFor;
  end;

  /// <summary>Eine Unit im Index (Phase 3): Kopf oder volle Unit, Katalog, Block und Zähler für das Verdrängen.
  /// Nur unter der Sperre des Index benutzen.</summary>
  TIndexEntry = class
  public
    /// <summary>Eindeutig je Eintrag: Ein Ladevorgang außerhalb der Sperre erkennt daran, dass sein Eintrag noch gilt.
    /// </summary>
    Serial: Int64;
    /// <summary>Mit Symbolen, wenn Loaded; sonst nur der Kopf.</summary>
    Unit_: TUnitIndex;
    Catalog: TCatalogUnit;
    CatalogBytes: Int64;
    Source: IIndexUnitSource;
    Loaded: Boolean;
    Pinned: Boolean;
    /// <summary>Geschätzter Bedarf der geladenen Unit (TIndexMemory.UnitBytes) und davon der Verwendungen.</summary>
    Bytes: Int64;
    UsageBytes: Int64;
    /// <summary>Aus den uses einer Projekt-Unit oder oft genutzt (Phase 4): wird nicht verdrängt und zählt nicht gegen
    /// das Budget; nur bei geladenen, nicht gepinnten Units gepflegt.</summary>
    Guarded: Boolean;
    /// <summary>Laufender Ladevorgang (TIndexLoadSignal) oder nil.</summary>
    Loading: IInterface;
    SymbolCount: Integer;
    UnavailableCount: Integer;
    UsageCount: Integer;
    /// <summary>Nutzungen mit Alterung (HitEpoch) und letzte Nutzung (Zähler des Index).</summary>
    Hits: Integer;
    HitEpoch: Integer;
    LastUse: Int64;
    /// <summary>Zuletzt an die Nutzungsstatistik gemeldet (Ticks).</summary>
    LastNote: UInt64;
    /// <summary>Geladen, nicht gepinnt und mit Block: darf verdrängt werden.</summary>
    function Evictable: Boolean;
  end;

/// <summary>Kopf einer Unit ohne Symbole, nicht geltende Deklarationen, Verwendungen und Namenstabelle.</summary>
function HeaderOf(const AUnit: TUnitIndex): TUnitIndex;

implementation

function HeaderOf(const AUnit: TUnitIndex): TUnitIndex;
begin
  Result := AUnit;
  Result.Symbols := nil;
  Result.Unavailable := nil;
  Result.Usages := nil;
  Result.NameTable := nil;
end;

{ TIndexEntry }

function TIndexEntry.Evictable: Boolean;
begin
  Result := Loaded and not Pinned and (Source <> nil);
end;

{ TIndexLoadSignal }

constructor TIndexLoadSignal.Create;
begin
  inherited Create;
  FDone := TEvent.Create(nil, True, False, '');
end;

destructor TIndexLoadSignal.Destroy;
begin
  FDone.Free;
  inherited;
end;

procedure TIndexLoadSignal.Signal;
begin
  FDone.SetEvent;
end;

procedure TIndexLoadSignal.WaitFor;
begin
  FDone.WaitFor(INFINITE);
end;

{ TSymbolIndexTotals }

procedure TSymbolIndexTotals.Count(const AUnit: TUnitIndex; ASign: Integer; ABytes, AUsageBytes: Int64);
begin
  Inc(SymbolCount, ASign * Length(AUnit.Symbols));
  Inc(Bytes, ASign * ABytes);
  Inc(UsageBytes, ASign * AUsageBytes);
  if AUnit.Library_ then
  begin
    Inc(LibraryBytes, ASign * (ABytes - AUsageBytes));
  end;
  if AUnit.Compact then
  begin
    Inc(CompactCount, ASign);
  end;
  if AUnit.UsagesOffloaded then
  begin
    Inc(OffloadedCount, ASign);
  end;
end;

end.
