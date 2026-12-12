unit dpcc.Common.Index.SymbolIndex.RefTables;

// Nachschlagetabellen des Symbolindex (TSymbolRefTables): je Name und je Vorfahr eine Kette von Verweisen auf den
// Platz der Unit und die Position des Symbols, in Knotenblöcken mit Freiliste. Eigenständig, weil die Tabellen keinen
// Zustand von TSymbolIndex brauchen (nicht threadsicher; der Index nutzt sie unter seiner Sperre). Ausgelagert aus
// dpcc.Common.Index.SymbolIndex, das den Typ unter demselben Namen weiterreicht. NameHash und LastPart nutzt auch
// der Index selbst (Namensverzeichnis der kalten Units, Descendants).

interface

uses
  System.Generics.Collections,
  dpcc.Common.Index.Contract;

type
  /// <summary>Nachschlagetabellen des Symbolindex: je Name und je Vorfahr Verweise auf Platz der Unit und Position
  /// des Symbols. Nicht threadsicher; TSymbolIndex nutzt sie unter seiner Sperre.</summary>
  TSymbolRefTables = class
  private type
    /// <summary>Verweis auf ein Symbol: Platz der Unit (FSlotKeys) und Position in ihren Symbolen; Next ist der
    /// nächste Verweis desselben Schlüssels (-1 = Ende).</summary>
    TSymbolRef = record
      Slot: Integer;
      Position: Integer;
      Next: Integer;
    end;
    /// <summary>Verweise eines Schlüssels in der Reihenfolge des Eintragens.</summary>
    TSymbolChain = record
      First: Integer;
      Last: Integer;
      Count: Integer;
    end;
    TSymbolTable = TDictionary<string, TSymbolChain>;
    /// <summary>Was die Suche nach Namen von der Unit eines Platzes braucht. FFiles.TryGetValue kopierte je
    /// Wechsel den ganzen TUnitIndex samt verwalteter Felder; die Symbole teilt sich dieser Eintrag mit ihm
    /// (dynamisches Array, nur gezählt).</summary>
    TSlotUnit = record
      Known: Boolean;
      UnitName: string;
      FileName: string;
      Symbols: TArray<TIndexSymbol>;
    end;
  private const
    /// <summary>Knoten je Block (12 Byte je Knoten).</summary>
    cNodeChunk = 16384;
    /// <summary>Ketten bis zu dieser Länge räumt das Verdrängen sofort auf; längere beim nächsten Lesen (Phase 4).
    /// </summary>
    cShortChain = 32;
  private
    // Name → Verweise; Vorfahr ohne Unit-Präfix und Typargumente → Verweise; beide ohne Groß-/Kleinschreibung.
    FByName: TSymbolTable;
    FByAncestor: TSymbolTable;
    // Alle Verweise, in Blöcken; FNodeCount belegt (samt freier).
    FNodes: TArray<TArray<TSymbolRef>>;
    FNodeCount: Integer;
    // Freiliste (Phase 3): Knoten entfernter Units, verkettet über Next; -1 = leer.
    FFreeNode: Integer;
    // Platz → Dateischlüssel ('' = Unit ersetzt oder entfernt) und Zahl seiner Verweise (bei ersetzten: der noch in
    // den Ketten stehenden).
    FSlotKeys: TList<string>;
    FSlotRefs: TList<Integer>;
    // Platz → Unit für die Suche (Known = False, wenn ersetzt oder entfernt); parallel zu FSlotKeys.
    FSlotUnits: TList<TSlotUnit>;
    // Platz → Knoten seiner Verweise, nur bei verdrängbaren Units (Phase 4: gezielt tot markieren); sonst nil.
    FSlotNodes: TList<TArray<Integer>>;
    // Freie Plätze (Phase 4): Kein Knoten verweist mehr auf sie.
    FFreeSlots: TList<Integer>;
    // Tote Knoten verdrängter Units je langer Kette (Phase 4); erreichen sie die Hälfte, wird die Kette aufgeräumt.
    FNameDead: TDictionary<string, Integer>;
    FAncestorDead: TDictionary<string, Integer>;
    // Dateischlüssel → aktueller Platz.
    FFileSlots: TDictionary<string, Integer>;
    FLiveRefs: Integer;
    // Tote Verweise, die noch in Ketten stehen (ersetzte Units, verdrängte in langen Ketten).
    FDeadRefs: Integer;
    function AddRef(ATable: TSymbolTable; const AKey: string; ASlot, APosition: Integer): Integer;
    function NodeAt(AIndex: Integer): TSymbolRef; inline;
    procedure SetNext(AIndex, ANext: Integer); inline;
    function NewSlot(const AKey: string; const ASlotUnit: TSlotUnit): Integer;
    /// <summary>Knoten in die Freiliste.</summary>
    procedure FreeNode(AIndex: Integer);
    /// <summary>Hängt den Knoten ANode (Vorgänger APrevious, -1 = Anfang) aus AChain aus und gibt ihn frei; war er
    /// tot, zählt er nicht mehr als tot, und ein ersetzter Platz ohne Verweise wird frei.</summary>
    procedure UnlinkDead(var AChain: TSymbolChain; APrevious, ANode: Integer);
    /// <summary>Ist der Verweis tot (verdrängte oder ersetzte Unit)?</summary>
    function IsDead(const ARef: TSymbolRef): Boolean; inline;
    procedure StoreChain(ATable: TSymbolTable; const AKey: string; const AChain: TSymbolChain);
    /// <summary>Zähler der toten Knoten zu ATable.</summary>
    function DeadOf(ATable: TSymbolTable): TDictionary<string, Integer>;
    /// <summary>Hängt alle toten Verweise aus der Kette von AKey aus.</summary>
    procedure CompactChain(ATable: TSymbolTable; const AKey: string);
    /// <summary>Ein Knoten der Kette von AKey ist eben tot geworden: kurze Ketten gleich aufräumen, lange, sobald die
    /// Hälfte tot ist (Kosten je totem Knoten gleichbleibend).</summary>
    procedure NoteDead(ATable: TSymbolTable; const AKey: string);
    /// <summary>Verdrängt den Platz einer verdrängbaren Unit: Knoten tot, kurze Ketten gleich aufgeräumt, Platz frei.
    /// </summary>
    procedure KillSlot(ASlot: Integer);
    function Locations(ATable: TSymbolTable; const AKey: string): TArray<TSymbolLocation>;
    /// <summary>Entfernt aus der Kette von AKey alle Verweise auf ASlot.</summary>
    procedure Unlink(ATable: TSymbolTable; const AKey: string; ASlot: Integer);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    /// <summary>Trägt die Symbole von AUnit (Dateischlüssel AKey) auf einem neuen oder frei gewordenen Platz ein.
    /// ATrack (verdrängbare Units): Der Platz merkt sich seine Knoten, damit Remove sie ohne Durchlauf der Ketten
    /// findet.</summary>
    procedure Add(const AKey: string; const AUnit: TUnitIndex; ATrack: Boolean = False);
    /// <summary>Macht die Verweise der Unit AKey tot.</summary>
    procedure Drop(const AKey: string);
    /// <summary>Entfernt die Verweise der Unit AKey mit den Symbolen ASymbols (Verdrängen, Phase 3); mit gemerkten
    /// Knoten (Phase 4) ohne Durchlauf der Ketten.</summary>
    procedure Remove(const AKey: string; const ASymbols: TArray<TIndexSymbol>);
    /// <summary>Belegte Plätze samt freier (Tests).</summary>
    function SlotCount: Integer;
    /// <summary>Belegte Knoten samt freier (Tests).</summary>
    property NodeCount: Integer read FNodeCount;
    /// <summary>Symbole mit dem Namen AName (ohne Groß-/Kleinschreibung).</summary>
    function ByName(const AName: string): TArray<TSymbolLocation>;
    /// <summary>Symbole mit dem Vorfahren AName (ohne Unit-Präfix und Typargumente, ohne Groß-/Kleinschreibung).
    /// </summary>
    function ByAncestor(const AName: string): TArray<TSymbolLocation>;
    function HasName(const AName: string; const AMatch: TSymbolMatch): Boolean;
    property LiveRefs: Integer read FLiveRefs;
    property DeadRefs: Integer read FDeadRefs;
  end;

/// <summary>FNV-1a über die Zeichen, a–z wie A–Z (passt zu CompareText).</summary>
function NameHash(const AName: string): Integer;
/// <summary>Unit.TFoo und TFoo&lt;T&gt; auf TFoo zurückführen (ohne Unit-Präfix und Typargumente).</summary>
function LastPart(const AName: string): string;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Defaults;

function LastPart(const AName: string): string;
var
  mDot: Integer;
begin
  // Unit.TFoo und TFoo<T> auf TFoo zurückführen.
  Result := AName;
  mDot := Pos('<', Result);
  if mDot > 0 then
  begin
    Result := Copy(Result, 1, mDot - 1);
  end;
  mDot := LastDelimiter('.', Result);
  if mDot > 0 then
  begin
    Result := Copy(Result, mDot + 1, MaxInt);
  end;
end;

{ TSymbolRefTables }

function NameHash(const AName: string): Integer;
var
  mHash: Cardinal;
  mIndex: Integer;
  mCode: Cardinal;
begin
  mHash := 2166136261;
  for mIndex := 1 to Length(AName) do
  begin
    mCode := Ord(AName[mIndex]);
    if (mCode >= Ord('a')) and (mCode <= Ord('z')) then
    begin
      Dec(mCode, 32);
    end;
    mHash := Cardinal(UInt64(mHash xor mCode) * 16777619);
  end;
  Result := Integer(mHash);
end;

/// <summary>Schlüssel ohne Groß-/Kleinschreibung wie früher UpperCase (nur a–z), ohne Kopie des Namens.</summary>
function NameComparer: IEqualityComparer<string>;
begin
  Result := TEqualityComparer<string>.Construct(
    function(const ALeft, ARight: string): Boolean
    begin
      Result := CompareText(ALeft, ARight) = 0;
    end,
    function(const AValue: string): Integer
    begin
      Result := NameHash(AValue);
    end);
end;

constructor TSymbolRefTables.Create;
begin
  inherited Create;
  FByName := TSymbolTable.Create(NameComparer);
  FByAncestor := TSymbolTable.Create(NameComparer);
  FSlotKeys := TList<string>.Create;
  FSlotRefs := TList<Integer>.Create;
  FSlotUnits := TList<TSlotUnit>.Create;
  FSlotNodes := TList<TArray<Integer>>.Create;
  FFreeSlots := TList<Integer>.Create;
  FNameDead := TDictionary<string, Integer>.Create(NameComparer);
  FAncestorDead := TDictionary<string, Integer>.Create(NameComparer);
  FFileSlots := TDictionary<string, Integer>.Create;
  FFreeNode := -1;
end;

destructor TSymbolRefTables.Destroy;
begin
  FFileSlots.Free;
  FAncestorDead.Free;
  FNameDead.Free;
  FFreeSlots.Free;
  FSlotNodes.Free;
  FSlotUnits.Free;
  FSlotRefs.Free;
  FSlotKeys.Free;
  FByAncestor.Free;
  FByName.Free;
  inherited;
end;

procedure TSymbolRefTables.Clear;
begin
  FByName.Clear;
  FByAncestor.Clear;
  FNodes := nil;
  FNodeCount := 0;
  FFreeNode := -1;
  FSlotKeys.Clear;
  FSlotRefs.Clear;
  FSlotUnits.Clear;
  FSlotNodes.Clear;
  FFreeSlots.Clear;
  FNameDead.Clear;
  FAncestorDead.Clear;
  FFileSlots.Clear;
  FLiveRefs := 0;
  FDeadRefs := 0;
end;

function TSymbolRefTables.SlotCount: Integer;
begin
  Result := FSlotKeys.Count;
end;

function TSymbolRefTables.NodeAt(AIndex: Integer): TSymbolRef;
begin
  Result := FNodes[AIndex div cNodeChunk][AIndex mod cNodeChunk];
end;

procedure TSymbolRefTables.SetNext(AIndex, ANext: Integer);
begin
  FNodes[AIndex div cNodeChunk][AIndex mod cNodeChunk].Next := ANext;
end;

function TSymbolRefTables.AddRef(ATable: TSymbolTable; const AKey: string; ASlot, APosition: Integer): Integer;
var
  mChain: TSymbolChain;
  mBlock: Integer;
begin
  // Erst die Freiliste (Knoten verdrängter Units), dann ein neuer Knoten.
  if FFreeNode >= 0 then
  begin
    Result := FFreeNode;
    FFreeNode := NodeAt(Result).Next;
  end
  else
  begin
    Result := FNodeCount;
    mBlock := Result div cNodeChunk;
    if mBlock >= Length(FNodes) then
    begin
      SetLength(FNodes, mBlock + 1);
      SetLength(FNodes[mBlock], cNodeChunk);
    end;
    Inc(FNodeCount);
  end;
  FNodes[Result div cNodeChunk][Result mod cNodeChunk].Slot := ASlot;
  FNodes[Result div cNodeChunk][Result mod cNodeChunk].Position := APosition;
  FNodes[Result div cNodeChunk][Result mod cNodeChunk].Next := -1;
  if ATable.TryGetValue(AKey, mChain) then
  begin
    SetNext(mChain.Last, Result);
    mChain.Last := Result;
    Inc(mChain.Count);
    ATable[AKey] := mChain;
  end
  else
  begin
    mChain.First := Result;
    mChain.Last := Result;
    mChain.Count := 1;
    ATable.Add(AKey, mChain);
  end;
end;

/// <summary>Vorfahren eines Symbols ohne Unit-Präfix und Typargumente, jeden einmal ohne Groß-/Kleinschreibung
/// (class(TFoo, IFoo) mit Unit.TFoo und TFoo&lt;T&gt;).</summary>
function AncestorKeys(const ASymbol: TIndexSymbol): TArray<string>;
var
  mIndex: Integer;
  mKey: string;
begin
  Result := nil;
  for mIndex := 0 to High(ASymbol.Ancestors) do
  begin
    mKey := LastPart(ASymbol.Ancestors[mIndex]);
    if (mKey <> '') and (IndexText(mKey, Result) < 0) then
    begin
      Result := Result + [mKey];
    end;
  end;
end;

function TSymbolRefTables.NewSlot(const AKey: string; const ASlotUnit: TSlotUnit): Integer;
begin
  // Phase 4: Plätze verdrängter Units wiederverwenden; vorher kam bei jedem Laden ein neuer hinzu.
  if FFreeSlots.Count > 0 then
  begin
    Result := FFreeSlots[FFreeSlots.Count - 1];
    FFreeSlots.Delete(FFreeSlots.Count - 1);
    FSlotKeys[Result] := AKey;
    FSlotRefs[Result] := 0;
    FSlotUnits[Result] := ASlotUnit;
    FSlotNodes[Result] := nil;
  end
  else
  begin
    Result := FSlotKeys.Add(AKey);
    FSlotRefs.Add(0);
    FSlotUnits.Add(ASlotUnit);
    FSlotNodes.Add(nil);
  end;
end;

procedure TSymbolRefTables.Add(const AKey: string; const AUnit: TUnitIndex; ATrack: Boolean);
var
  mSlot, mPosition, mCount: Integer;
  mKey: string;
  mSlotUnit: TSlotUnit;
  mNodes: TArray<Integer>;

  procedure Track(ANode: Integer);
  begin
    if mCount >= Length(mNodes) then
    begin
      SetLength(mNodes, Length(mNodes) * 2 + 16);
    end;
    mNodes[mCount] := ANode;
  end;

begin
  mSlotUnit.Known := True;
  mSlotUnit.UnitName := AUnit.UnitName;
  mSlotUnit.FileName := AUnit.FileName;
  mSlotUnit.Symbols := AUnit.Symbols;
  mSlot := NewSlot(AKey, mSlotUnit);
  FFileSlots.AddOrSetValue(AKey, mSlot);
  mCount := 0;
  mNodes := nil;
  if ATrack then
  begin
    SetLength(mNodes, Length(AUnit.Symbols));
  end;
  // Zugriff über den Index, damit die Symbol-Records nicht kopiert werden.
  for mPosition := 0 to High(AUnit.Symbols) do
  begin
    // Der Name selbst ist der Schlüssel (geteilter Puffer, keine Kopie).
    if ATrack then
    begin
      Track(AddRef(FByName, AUnit.Symbols[mPosition].Name, mSlot, mPosition));
    end
    else
    begin
      AddRef(FByName, AUnit.Symbols[mPosition].Name, mSlot, mPosition);
    end;
    Inc(mCount);
    for mKey in AncestorKeys(AUnit.Symbols[mPosition]) do
    begin
      if ATrack then
      begin
        Track(AddRef(FByAncestor, mKey, mSlot, mPosition));
      end
      else
      begin
        AddRef(FByAncestor, mKey, mSlot, mPosition);
      end;
      Inc(mCount);
    end;
  end;
  if ATrack then
  begin
    SetLength(mNodes, mCount);
    // Leere Unit: ein leeres, aber gesetztes Feld kennzeichnet den Platz trotzdem als verfolgt.
    if mCount = 0 then
    begin
      mNodes := [-1];
    end;
    FSlotNodes[mSlot] := mNodes;
  end;
  FSlotRefs[mSlot] := mCount;
  Inc(FLiveRefs, mCount);
end;

function TSymbolRefTables.IsDead(const ARef: TSymbolRef): Boolean;
begin
  // Slot -1: Knoten einer verdrängten Unit; sonst ein Platz, dessen Unit ersetzt oder entfernt ist. Über List ohne
  // Kopie des Eintrags (verwaltete Felder).
  Result := (ARef.Slot < 0) or not FSlotUnits.List[ARef.Slot].Known;
end;

procedure TSymbolRefTables.FreeNode(AIndex: Integer);
begin
  // Slot -1 hält den Knoten aus jeder Suche heraus.
  FNodes[AIndex div cNodeChunk][AIndex mod cNodeChunk].Slot := -1;
  SetNext(AIndex, FFreeNode);
  FFreeNode := AIndex;
end;

procedure TSymbolRefTables.UnlinkDead(var AChain: TSymbolChain; APrevious, ANode: Integer);
var
  mRef: TSymbolRef;
begin
  mRef := NodeAt(ANode);
  if APrevious < 0 then
  begin
    AChain.First := mRef.Next;
  end
  else
  begin
    SetNext(APrevious, mRef.Next);
  end;
  if AChain.Last = ANode then
  begin
    AChain.Last := APrevious;
  end;
  Dec(AChain.Count);
  Dec(FDeadRefs);
  // Verweis auf einen ersetzten Platz: Ist es sein letzter, wird der Platz frei.
  if mRef.Slot >= 0 then
  begin
    FSlotRefs[mRef.Slot] := FSlotRefs[mRef.Slot] - 1;
    if FSlotRefs[mRef.Slot] = 0 then
    begin
      FFreeSlots.Add(mRef.Slot);
    end;
  end;
  FreeNode(ANode);
end;

procedure TSymbolRefTables.StoreChain(ATable: TSymbolTable; const AKey: string; const AChain: TSymbolChain);
begin
  if AChain.Count <= 0 then
  begin
    ATable.Remove(AKey);
  end
  else
  begin
    ATable[AKey] := AChain;
  end;
end;

function TSymbolRefTables.DeadOf(ATable: TSymbolTable): TDictionary<string, Integer>;
begin
  if ATable = FByName then
  begin
    Result := FNameDead;
  end
  else
  begin
    Result := FAncestorDead;
  end;
end;

procedure TSymbolRefTables.CompactChain(ATable: TSymbolTable; const AKey: string);
var
  mChain: TSymbolChain;
  mNode, mPrevious, mNext: Integer;
  mChanged: Boolean;
begin
  DeadOf(ATable).Remove(AKey);
  if not ATable.TryGetValue(AKey, mChain) then
  begin
    Exit;
  end;
  mChanged := False;
  mPrevious := -1;
  mNode := mChain.First;
  while mNode >= 0 do
  begin
    mNext := NodeAt(mNode).Next;
    if IsDead(NodeAt(mNode)) then
    begin
      UnlinkDead(mChain, mPrevious, mNode);
      mChanged := True;
    end
    else
    begin
      mPrevious := mNode;
    end;
    mNode := mNext;
  end;
  if mChanged then
  begin
    StoreChain(ATable, AKey, mChain);
  end;
end;

procedure TSymbolRefTables.NoteDead(ATable: TSymbolTable; const AKey: string);
var
  mChain: TSymbolChain;
  mDead: TDictionary<string, Integer>;
  mCount: Integer;
begin
  if not ATable.TryGetValue(AKey, mChain) then
  begin
    Exit;
  end;
  if mChain.Count <= cShortChain then
  begin
    CompactChain(ATable, AKey);
    Exit;
  end;
  mDead := DeadOf(ATable);
  if not mDead.TryGetValue(AKey, mCount) then
  begin
    mCount := 0;
  end;
  Inc(mCount);
  if mCount * 2 >= mChain.Count then
  begin
    CompactChain(ATable, AKey);
  end
  else
  begin
    mDead.AddOrSetValue(AKey, mCount);
  end;
end;

procedure TSymbolRefTables.KillSlot(ASlot: Integer);
var
  mNodes: TArray<Integer>;
  mSymbols: TArray<TIndexSymbol>;
  mIndex, mPosition: Integer;
  mKey: string;
begin
  mNodes := FSlotNodes[ASlot];
  mSymbols := FSlotUnits[ASlot].Symbols;
  // Erst alle Knoten tot (Slot -1): Danach verweist keiner mehr auf den Platz, er ist sofort wieder frei.
  for mIndex := 0 to High(mNodes) do
  begin
    if mNodes[mIndex] >= 0 then
    begin
      FNodes[mNodes[mIndex] div cNodeChunk][mNodes[mIndex] mod cNodeChunk].Slot := -1;
      Inc(FDeadRefs);
    end;
  end;
  Dec(FLiveRefs, FSlotRefs[ASlot]);
  FSlotKeys[ASlot] := '';
  FSlotUnits[ASlot] := Default(TSlotUnit);
  FSlotNodes[ASlot] := nil;
  FSlotRefs[ASlot] := 0;
  FFreeSlots.Add(ASlot);
  // Kurze Ketten gleich aufräumen; lange (Create, Count …) erst, wenn die Hälfte tot ist, oder beim nächsten Lesen,
  // statt sie hier jedes Mal ganz zu durchlaufen. Je Knoten einmal gezählt, in derselben Reihenfolge wie Add.
  for mPosition := 0 to High(mSymbols) do
  begin
    NoteDead(FByName, mSymbols[mPosition].Name);
    for mKey in AncestorKeys(mSymbols[mPosition]) do
    begin
      NoteDead(FByAncestor, mKey);
    end;
  end;
end;

procedure TSymbolRefTables.Drop(const AKey: string);
var
  mSlot: Integer;
begin
  if not FFileSlots.TryGetValue(AKey, mSlot) then
  begin
    Exit;
  end;
  FFileSlots.Remove(AKey);
  if FSlotNodes[mSlot] <> nil then
  begin
    KillSlot(mSlot);
    Exit;
  end;
  // Ohne gemerkte Knoten: Die Verweise bleiben tot in den Ketten, bis Lesen oder Neuaufbau sie entfernen; der Platz
  // wird frei, sobald keiner mehr auf ihn verweist.
  FSlotKeys[mSlot] := '';
  FSlotUnits[mSlot] := Default(TSlotUnit);
  Dec(FLiveRefs, FSlotRefs[mSlot]);
  Inc(FDeadRefs, FSlotRefs[mSlot]);
  if FSlotRefs[mSlot] = 0 then
  begin
    FFreeSlots.Add(mSlot);
  end;
end;

procedure TSymbolRefTables.Unlink(ATable: TSymbolTable; const AKey: string; ASlot: Integer);
var
  mChain: TSymbolChain;
  mNode, mPrevious, mNext: Integer;
  mRef: TSymbolRef;
begin
  if not ATable.TryGetValue(AKey, mChain) then
  begin
    Exit;
  end;
  mPrevious := -1;
  mNode := mChain.First;
  while mNode >= 0 do
  begin
    mRef := NodeAt(mNode);
    mNext := mRef.Next;
    if mRef.Slot = ASlot then
    begin
      if mPrevious < 0 then
      begin
        mChain.First := mNext;
      end
      else
      begin
        SetNext(mPrevious, mNext);
      end;
      if mChain.Last = mNode then
      begin
        mChain.Last := mPrevious;
      end;
      Dec(mChain.Count);
      FreeNode(mNode);
    end
    else
    begin
      mPrevious := mNode;
    end;
    mNode := mNext;
  end;
  StoreChain(ATable, AKey, mChain);
end;

procedure TSymbolRefTables.Remove(const AKey: string; const ASymbols: TArray<TIndexSymbol>);
var
  mSlot, mPosition: Integer;
  mNames, mAncestors: TDictionary<string, Boolean>;
  mKey: string;
begin
  if not FFileSlots.TryGetValue(AKey, mSlot) then
  begin
    Exit;
  end;
  FFileSlots.Remove(AKey);
  // Phase 4: Mit gemerkten Knoten ohne Durchlauf der Ketten.
  if FSlotNodes[mSlot] <> nil then
  begin
    KillSlot(mSlot);
    Exit;
  end;
  // Sonst jeden Schlüssel der Unit einmal: seine Kette verliert alle Verweise auf diesen Platz.
  mNames := TDictionary<string, Boolean>.Create(NameComparer);
  mAncestors := TDictionary<string, Boolean>.Create(NameComparer);
  try
    for mPosition := 0 to High(ASymbols) do
    begin
      mNames.AddOrSetValue(ASymbols[mPosition].Name, True);
      for mKey in AncestorKeys(ASymbols[mPosition]) do
      begin
        mAncestors.AddOrSetValue(mKey, True);
      end;
    end;
    for mKey in mNames.Keys do
    begin
      Unlink(FByName, mKey, mSlot);
    end;
    for mKey in mAncestors.Keys do
    begin
      Unlink(FByAncestor, mKey, mSlot);
    end;
  finally
    mAncestors.Free;
    mNames.Free;
  end;
  FSlotKeys[mSlot] := '';
  FSlotUnits[mSlot] := Default(TSlotUnit);
  Dec(FLiveRefs, FSlotRefs[mSlot]);
  FSlotRefs[mSlot] := 0;
  FFreeSlots.Add(mSlot);
end;

function TSymbolRefTables.Locations(ATable: TSymbolTable; const AKey: string): TArray<TSymbolLocation>;
var
  mChain: TSymbolChain;
  mNode, mNext, mPrevious, mCount, mLastSlot: Integer;
  mRef: TSymbolRef;
  mOwner: TSlotUnit;
  mChanged: Boolean;
begin
  Result := nil;
  if not ATable.TryGetValue(AKey, mChain) then
  begin
    Exit;
  end;
  // Direkt ins Ergebnis statt über eine Liste und ToArray: jedes Symbol ist ein großer Record mit verwalteten
  // Feldern, häufige Namen (Create, Count) haben Tausende Verweise, und die Regeln fragen je Bezeichner.
  SetLength(Result, mChain.Count);
  mCount := 0;
  mLastSlot := -1;
  mOwner := Default(TSlotUnit);
  mPrevious := -1;
  mChanged := False;
  mNode := mChain.First;
  while mNode >= 0 do
  begin
    mRef := NodeAt(mNode);
    mNext := mRef.Next;
    // Tote Verweise (Phase 4: verdrängte Units in langen Ketten, ersetzte Units) beim Lesen aushängen.
    if IsDead(mRef) then
    begin
      UnlinkDead(mChain, mPrevious, mNode);
      mChanged := True;
      mNode := mNext;
      Continue;
    end;
    mPrevious := mNode;
    mNode := mNext;
    // Verweise einer Unit stehen beieinander: den Platz nur beim Wechsel lesen.
    if mRef.Slot <> mLastSlot then
    begin
      mLastSlot := mRef.Slot;
      mOwner := FSlotUnits[mRef.Slot];
    end;
    if mRef.Position > High(mOwner.Symbols) then
    begin
      Continue;
    end;
    Result[mCount].UnitName := mOwner.UnitName;
    Result[mCount].FileName := mOwner.Symbols[mRef.Position].FileName;
    if Result[mCount].FileName = '' then
    begin
      Result[mCount].FileName := mOwner.FileName;
    end;
    Result[mCount].Symbol := mOwner.Symbols[mRef.Position];
    Inc(mCount);
  end;
  if mChanged then
  begin
    StoreChain(ATable, AKey, mChain);
    DeadOf(ATable).Remove(AKey);
  end;
  SetLength(Result, mCount);
end;

function TSymbolRefTables.ByName(const AName: string): TArray<TSymbolLocation>;
begin
  Result := Locations(FByName, AName);
end;

function TSymbolRefTables.ByAncestor(const AName: string): TArray<TSymbolLocation>;
begin
  Result := Locations(FByAncestor, AName);
end;

function TSymbolRefTables.HasName(const AName: string; const AMatch: TSymbolMatch): Boolean;
var
  mChain: TSymbolChain;
  mNode, mNext, mPrevious, mLastSlot: Integer;
  mRef: TSymbolRef;
  mOwner: TSlotUnit;
  mChanged: Boolean;
begin
  Result := False;
  if not FByName.TryGetValue(AName, mChain) then
  begin
    Exit;
  end;
  mLastSlot := -1;
  mOwner := Default(TSlotUnit);
  mPrevious := -1;
  mChanged := False;
  mNode := mChain.First;
  while mNode >= 0 do
  begin
    mRef := NodeAt(mNode);
    mNext := mRef.Next;
    if IsDead(mRef) then
    begin
      UnlinkDead(mChain, mPrevious, mNode);
      mChanged := True;
      mNode := mNext;
      Continue;
    end;
    mPrevious := mNode;
    mNode := mNext;
    // Wie Locations: der Eintrag des Platzes, nicht der ganze TUnitIndex aus FFiles.
    if mRef.Slot <> mLastSlot then
    begin
      mLastSlot := mRef.Slot;
      mOwner := FSlotUnits[mRef.Slot];
    end;
    if (mRef.Position <= High(mOwner.Symbols)) and AMatch(mOwner.Symbols[mRef.Position]) then
    begin
      Result := True;
      Break;
    end;
  end;
  if mChanged then
  begin
    StoreChain(FByName, AName, mChain);
    FNameDead.Remove(AName);
  end;
end;

end.
