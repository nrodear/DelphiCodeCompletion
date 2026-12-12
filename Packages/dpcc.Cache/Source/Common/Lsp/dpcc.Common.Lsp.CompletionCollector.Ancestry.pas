unit dpcc.Common.Lsp.CompletionCollector.Ancestry;

// Vorfahrenkette für den Vorfilter der allgemeinen Vervollständigung (L3, L4), ausgelagert aus
// dpcc.Common.Lsp.CompletionCollector: nach raise und on nur Exception-Klassen, in Attributklammern nur
// Attributklassen, entschieden über den Katalog und die Typen der IDE, ohne kalte Units nachzuladen; dazu
// Katalogeintrag und Symbol zu einem Listeneintrag, nur aus dem Speicher. Eigenständig, weil TCompletionAncestry
// eigenen Zustand hat und nur Index und IDE-Typen braucht, nicht den Sammler. Der Sammler führt Typen und Routinen
// unter den bisherigen Namen weiter.

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Index.NameIndex,
  dpcc.Common.Lsp.IdeTypes,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Wurzel der Vorfahrenkette für den Vorfilter (L3): Exception nach raise und on, TCustomAttribute in
  /// Attributklammern.</summary>
  TCompletionAncestryKind = (Exceptions, Attributes);

  /// <summary>Klasse bzw. Typ-Alias oberster Ebene aus dem Katalog samt Unit (L4): Damit bestimmt die
  /// Nachbearbeitung der Listen nach raise, on und in Attributklammern Art, Klasse und Vorfahren eines Eintrags,
  /// ohne seine Unit nachzuladen.</summary>
  TCompletionCatalogType = record
    Symbol: TCatalogSymbol;
    UnitName: string;
    FileName: string;
    Library_: Boolean;
    /// <summary>Unit.Name in Großbuchstaben: dieselbe Klasse über mehrere Units nur einmal.</summary>
    function Key: string;
  end;

  /// <summary>Vorfahrenkette für den Vorfilter bei raise und Attributen (L3), nur über die Vorfahren im Katalog
  /// (TImportNames.Types, TCatalogSymbol.Ancestors) und die Vorfahren der IDE-Typen (TIdeTypeEntry.Parent): Kalte
  /// Units lädt sie dafür nicht nach. Eine Klasse gilt, wenn ihre Kette die Wurzel erreicht oder an einem
  /// unbekannten Vorfahren endet, dessen Name danach aussieht (wie TResolverQueries.ExceptionClassOf und
  /// AttributeClassOf). Gleichnamige Typen genügen einzeln; Ergebnisse je Name gemerkt. Eine Instanz je Anfrage.
  /// </summary>
  TCompletionAncestry = class
  private type
    TReach = record
      Reached: Boolean;
      /// <summary>Erster Vorfahr, der weder im Katalog noch unter den IDE-Typen steht; '' ohne.</summary>
      Open: string;
    end;
  private const
    /// <summary>Höchste Tiefe der Kette (Schutz vor Zyklen und kaputten Daten).</summary>
    cMaxDepth = 32;
  private
    FIndex: ISymbolIndex;
    FKind: TCompletionAncestryKind;
    FRoot: string;
    FIdeTypes: TArray<TIdeTypeEntry>;
    FTypes: TImportTypeTable;
    FTypesReady: Boolean;
    // IDE-Typ (Name groß) → Position in FIdeTypes; nil, bis ein Name nicht im Katalog steht.
    FIde: TDictionary<string, Integer>;
    // Typname (groß) → Ergebnis.
    FMemo: TDictionary<string, TReach>;
    procedure EnsureTypes;
    function IdeParent(const AName: string; out AParent: string): Boolean;
    function Reach(const AName: string; ADepth: Integer): TReach;
    function Accepts(const AReach: TReach): Boolean;
  public
    /// <summary>AIndex liefert den Katalog (nil = nur die IDE-Typen), AIdeTypes die Typen der IDE.</summary>
    constructor Create(const AIndex: ISymbolIndex; AKind: TCompletionAncestryKind;
      const AIdeTypes: TArray<TIdeTypeEntry>);
    destructor Destroy; override;
    /// <summary>Lässt der Vorfilter den Katalogeintrag ASymbol zu (Klasse bzw. Alias mit passender Kette)?</summary>
    function AdmitsCatalog(const ASymbol: TCatalogSymbol): Boolean;
    /// <summary>Lässt der Vorfilter den IDE-Typ AType zu (Kette über Parent)?</summary>
    function AdmitsIde(const AType: TIdeTypeEntry): Boolean;
    /// <summary>Katalogeintrag (Klasse oder Typ-Alias oberster Ebene) zum Listeneintrag AItem über Datei, Stelle und
    /// Namen (L4); lädt nichts nach. False ohne Katalog (AIndex nil) oder wenn der Eintrag nicht darin steht.
    /// </summary>
    function ItemType(const AItem: TCompletionItem; out AType: TCompletionCatalogType): Boolean;
    /// <summary>Klasse hinter AType (L4): die Klasse selbst, bei einem Alias sein Ziel im Katalog (die Unit vor dem
    /// Namen zuerst, höchstens cMaxDepth Stufen). False, wenn das Ziel keine Klasse im Katalog ist.</summary>
    function ClassOf(const AType: TCompletionCatalogType; out AClass: TCompletionCatalogType): Boolean;
    /// <summary>Namen der Klasse AClass und ihrer Vorfahren, die Klasse zuerst (wie
    /// TResolverQueries.AncestorNames), nur über den Katalog und die Vorfahren der IDE-Typen (L4). Endet nach dem
    /// ersten Vorfahren, der in keinem von beiden steht.</summary>
    function AncestorNames(const AClass: TCompletionCatalogType): TArray<string>;
    property Kind: TCompletionAncestryKind read FKind;
  end;

/// <summary>Ist AItem ein Typ aus den Packages der IDE (TCompletionCollector.AddIdeTypes, L3)? Dann AType mit
/// Unit und Vorfahr. Für die Nachbearbeitung der Exception- und Attributlisten, die solche Einträge ohne Quelle
/// sonst verwürfen.</summary>
function IdeTypeOfItem(ARequest: TCompletionRequest; const AItem: TCompletionItem;
  out AType: TIdeTypeEntry): Boolean;
/// <summary>Symbol zum Listeneintrag AItem wie TCompletionGenerics.ItemSymbol, lädt aber keine Unit nach (L4): nur
/// aus der eigenen Datei (Baum) und aus Units, deren Symbole im Speicher sind (ISymbolIndex.FindHeader); bei
/// Include-Dateien über ihre einbindende Unit (IIndexIncludeOwners). AUnits merkt die Units je Datei.</summary>
function LoadedItemSymbol(ARequest: TCompletionRequest; AUnits: TDictionary<string, TUnitIndex>;
  const AItem: TCompletionItem; out ASymbol: TResolvedSymbol): Boolean;
/// <summary>Symbol zum Katalogeintrag AType, wenn seine Unit gerade im Speicher ist (L4); lädt nichts nach.</summary>
function LoadedTypeSymbol(const AIndex: ISymbolIndex; const AType: TCompletionCatalogType;
  out ASymbol: TResolvedSymbol): Boolean;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.CompletionCollector.Ranking;

{ TCompletionAncestry }

constructor TCompletionAncestry.Create(const AIndex: ISymbolIndex; AKind: TCompletionAncestryKind;
  const AIdeTypes: TArray<TIdeTypeEntry>);
begin
  inherited Create;
  FIndex := AIndex;
  FKind := AKind;
  FRoot := 'Exception';
  if AKind = TCompletionAncestryKind.Attributes then
  begin
    FRoot := 'TCustomAttribute';
  end;
  FIdeTypes := AIdeTypes;
  FMemo := TDictionary<string, TReach>.Create;
end;

destructor TCompletionAncestry.Destroy;
begin
  FMemo.Free;
  FIde.Free;
  inherited;
end;

procedure TCompletionAncestry.EnsureTypes;
begin
  if FTypesReady then
  begin
    Exit;
  end;
  FTypesReady := True;
  FTypes := Default(TImportTypeTable);
  if FIndex <> nil then
  begin
    FTypes := TImportNames.Types(FIndex);
  end;
end;

function TCompletionAncestry.IdeParent(const AName: string; out AParent: string): Boolean;
var
  mPosition: Integer;
begin
  AParent := '';
  if Length(FIdeTypes) = 0 then
  begin
    Exit(False);
  end;
  if FIde = nil then
  begin
    FIde := TDictionary<string, Integer>.Create;
    for mPosition := 0 to High(FIdeTypes) do
    begin
      // Gleichnamige Typen mehrerer Units: der erste zählt.
      if not FIde.ContainsKey(UpperCase(FIdeTypes[mPosition].Name)) then
      begin
        FIde.Add(UpperCase(FIdeTypes[mPosition].Name), mPosition);
      end;
    end;
  end;
  Result := FIde.TryGetValue(UpperCase(AName), mPosition);
  if Result then
  begin
    AParent := FIdeTypes[mPosition].Parent;
  end;
end;

function TCompletionAncestry.Reach(const AName: string; ADepth: Integer): TReach;
var
  mBare, mKey, mNext, mParent: string;
  mEntry: Integer;
  mSymbol: TCatalogSymbol;
  mFound: Boolean;
  mSub: TReach;
begin
  Result := Default(TReach);
  mBare := TResolverText.BareTypeName(AName);
  if (mBare = '') or TResolverText.IsObjectRoot(mBare) then
  begin
    Exit;
  end;
  if SameText(mBare, FRoot) then
  begin
    Result.Reached := True;
    Exit;
  end;
  mKey := UpperCase(mBare);
  if FMemo.TryGetValue(mKey, Result) or (ADepth >= cMaxDepth) then
  begin
    Exit;
  end;
  // Vorläufig "nicht erreicht": schützt vor Zyklen (TA = class(TB), TB = class(TA)).
  FMemo.AddOrSetValue(mKey, Result);
  EnsureTypes;
  mFound := False;
  for mEntry in FTypes.Named(mBare) do
  begin
    mFound := True;
    mSymbol := FTypes.Symbol(mEntry);
    mNext := '';
    if mSymbol.Kind = TIndexSymbolKind.TypeAlias then
    begin
      mNext := mSymbol.TypeName;
    end
    else if Length(mSymbol.Ancestors) > 0 then
    begin
      mNext := mSymbol.Ancestors[0];
    end;
    if mNext = '' then
    begin
      Continue;
    end;
    mSub := Reach(mNext, ADepth + 1);
    if mSub.Reached then
    begin
      Result := mSub;
      Break;
    end;
    if Result.Open = '' then
    begin
      Result.Open := mSub.Open;
    end;
  end;
  // Typen der IDE ohne Quelltext: Vorfahr über Parent (Unit.Typ).
  if not mFound and IdeParent(mBare, mParent) then
  begin
    mFound := True;
    if mParent <> '' then
    begin
      Result := Reach(mParent, ADepth + 1);
    end;
  end;
  if not mFound then
  begin
    Result.Open := mBare;
  end;
  FMemo.AddOrSetValue(mKey, Result);
end;

function TCompletionAncestry.Accepts(const AReach: TReach): Boolean;
begin
  if AReach.Reached then
  begin
    Exit(True);
  end;
  if AReach.Open = '' then
  begin
    Exit(False);
  end;
  // Kette endet an einem unbekannten Vorfahren: nach dem Namen wie die Namensauflösung.
  if FKind = TCompletionAncestryKind.Exceptions then
  begin
    Result := TResolverText.LooksLikeException(AReach.Open);
  end
  else
  begin
    Result := EndsText('Attribute', AReach.Open);
  end;
end;

function TCompletionAncestry.AdmitsCatalog(const ASymbol: TCatalogSymbol): Boolean;
var
  mNext: string;
begin
  // Die Wurzel selbst: Exception ja, TCustomAttribute nicht (wie AttributeClassOf).
  if (ASymbol.Kind = TIndexSymbolKind.ClassType) and SameText(ASymbol.Name, FRoot) then
  begin
    Exit(FKind = TCompletionAncestryKind.Exceptions);
  end;
  if ASymbol.Kind = TIndexSymbolKind.TypeAlias then
  begin
    mNext := ASymbol.TypeName;
  end
  else if (ASymbol.Kind = TIndexSymbolKind.ClassType) and (Length(ASymbol.Ancestors) > 0) then
  begin
    mNext := ASymbol.Ancestors[0];
  end
  else
  begin
    Exit(False);
  end;
  Result := Accepts(Reach(mNext, 0));
end;

function TCompletionAncestry.AdmitsIde(const AType: TIdeTypeEntry): Boolean;
begin
  if SameText(AType.Name, FRoot) then
  begin
    Exit(FKind = TCompletionAncestryKind.Exceptions);
  end;
  Result := (AType.Parent <> '') and Accepts(Reach(AType.Parent, 0));
end;

{ TCompletionCatalogType }

function TCompletionCatalogType.Key: string;
begin
  Result := UpperCase(UnitName + '.' + Symbol.Name);
end;

/// <summary>Katalogeintrag AEntry der Typtabelle ATypes mit seiner Unit.</summary>
function CatalogTypeAt(const ATypes: TImportTypeTable; AEntry: Integer): TCompletionCatalogType;
var
  mUnit: TCatalogUnit;
begin
  mUnit := ATypes.Names.Units[ATypes.Names.Entries[AEntry].UnitPos];
  Result.Symbol := ATypes.Symbol(AEntry);
  Result.UnitName := mUnit.UnitName;
  Result.FileName := mUnit.FileName;
  Result.Library_ := mUnit.Library_;
end;

/// <summary>Name ohne Typparameter: "TFoo&lt;T&gt;" → "TFoo".</summary>
function WithoutTypeParams(const AName: string): string;
begin
  Result := AName;
  if Pos('<', Result) > 0 then
  begin
    Result := Copy(Result, 1, Pos('<', Result) - 1);
  end;
end;

function TCompletionAncestry.ItemType(const AItem: TCompletionItem; out AType: TCompletionCatalogType): Boolean;
var
  mEntry: Integer;
  mCandidate: TCompletionCatalogType;
begin
  AType := Default(TCompletionCatalogType);
  if (FIndex = nil) or (AItem.SourceFile = '') then
  begin
    Exit(False);
  end;
  EnsureTypes;
  // Generische Typen heißen in der Liste "TFoo<T>" (L1); der Katalog kennt nur den Namen.
  for mEntry in FTypes.Named(WithoutTypeParams(AItem.Name)) do
  begin
    mCandidate := CatalogTypeAt(FTypes, mEntry);
    if (mCandidate.Symbol.Start.Line = AItem.SourcePosition.Line) and
      (mCandidate.Symbol.Start.Character = AItem.SourcePosition.Character) and
      SameText(mCandidate.FileName, AItem.SourceFile) then
    begin
      AType := mCandidate;
      Exit(True);
    end;
  end;
  Result := False;
end;

function TCompletionAncestry.ClassOf(const AType: TCompletionCatalogType; out AClass: TCompletionCatalogType): Boolean;
var
  mTarget, mBare, mUnitName: string;
  mEntry, mDepth: Integer;
  mCandidate, mFirst: TCompletionCatalogType;
  mFound: Boolean;
begin
  AClass := AType;
  EnsureTypes;
  for mDepth := 0 to cMaxDepth do
  begin
    if AClass.Symbol.Kind <> TIndexSymbolKind.TypeAlias then
    begin
      Exit(AClass.Symbol.Kind = TIndexSymbolKind.ClassType);
    end;
    // "EFoo = Vendor.Errors.EBase": die Unit vor dem Namen zuerst, sonst eine Klasse dieses Namens, sonst ein
    // anderer Eintrag (nie der Alias selbst: "TestAttribute = DUnitX.Attributes.TestAttribute").
    mTarget := WithoutTypeParams(AClass.Symbol.TypeName);
    mBare := TResolverText.BareTypeName(mTarget);
    mUnitName := '';
    if LastDelimiter('.', mTarget) > 0 then
    begin
      mUnitName := Copy(mTarget, 1, LastDelimiter('.', mTarget) - 1);
    end;
    if mBare = '' then
    begin
      Exit(False);
    end;
    mFound := False;
    mFirst := Default(TCompletionCatalogType);
    for mEntry in FTypes.Named(mBare) do
    begin
      mCandidate := CatalogTypeAt(FTypes, mEntry);
      if SameText(mCandidate.FileName, AClass.FileName) and (mCandidate.Symbol.Start.Line = AClass.Symbol.Start.Line)
        and (mCandidate.Symbol.Start.Character = AClass.Symbol.Start.Character) then
      begin
        Continue;
      end;
      if (mUnitName <> '') and SameText(mCandidate.UnitName, mUnitName) then
      begin
        mFirst := mCandidate;
        mFound := True;
        Break;
      end;
      if not mFound or ((mFirst.Symbol.Kind <> TIndexSymbolKind.ClassType) and
        (mCandidate.Symbol.Kind = TIndexSymbolKind.ClassType)) then
      begin
        mFirst := mCandidate;
        mFound := True;
      end;
    end;
    if not mFound then
    begin
      Exit(False);
    end;
    AClass := mFirst;
  end;
  Result := False;
end;

function TCompletionAncestry.AncestorNames(const AClass: TCompletionCatalogType): TArray<string>;
var
  mNext, mBare, mParent: string;
  mEntry, mDepth: Integer;
  mSymbol: TCatalogSymbol;
  mFound: Boolean;
begin
  Result := [AClass.Symbol.Name];
  mNext := '';
  if Length(AClass.Symbol.Ancestors) > 0 then
  begin
    mNext := AClass.Symbol.Ancestors[0];
  end;
  EnsureTypes;
  for mDepth := 0 to cMaxDepth do
  begin
    mBare := TResolverText.BareTypeName(mNext);
    if mBare = '' then
    begin
      Exit;
    end;
    Result := Result + [mBare];
    if TResolverText.IsObjectRoot(mBare) then
    begin
      Exit;
    end;
    mFound := False;
    for mEntry in FTypes.Named(mBare) do
    begin
      mSymbol := FTypes.Symbol(mEntry);
      if mSymbol.Kind = TIndexSymbolKind.ClassType then
      begin
        mNext := '';
        if Length(mSymbol.Ancestors) > 0 then
        begin
          mNext := mSymbol.Ancestors[0];
        end;
        mFound := True;
        Break;
      end;
    end;
    if not mFound then
    begin
      // Typen der IDE ohne Quelltext: Vorfahr über Parent; sonst endet die Kette hier.
      if not IdeParent(mBare, mParent) then
      begin
        Exit;
      end;
      mNext := mParent;
    end;
  end;
end;

function IdeTypeOfItem(ARequest: TCompletionRequest; const AItem: TCompletionItem;
  out AType: TIdeTypeEntry): Boolean;
var
  mType: TIdeTypeEntry;
begin
  AType := Default(TIdeTypeEntry);
  if (AItem.SourceFile <> '') or (AItem.Kind <> cKindClass) then
  begin
    Exit(False);
  end;
  // Detail wie in AddIdeType: die Unit, mit uses-Eintrag dahinter " (uses ergänzen)".
  for mType in ARequest.IdeTypes do
  begin
    if SameText(mType.Name, AItem.Name) and (SameText(AItem.Detail, mType.UnitName) or
      StartsText(mType.UnitName + ' (', AItem.Detail)) then
    begin
      AType := mType;
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Symbol an der Stelle APosition namens AName in AUnit; False ohne.</summary>
function SymbolAt(const AUnit: TUnitIndex; const AName: string; const APosition: TTextPosition;
  out ASymbol: TResolvedSymbol): Boolean;
var
  mSymbol: TIndexSymbol;
begin
  for mSymbol in AUnit.Symbols do
  begin
    if (mSymbol.SelectionRange.StartPos.Line = APosition.Line) and
      (mSymbol.SelectionRange.StartPos.Character = APosition.Character) and SameText(mSymbol.Name, AName) then
    begin
      ASymbol := TResolvedSymbol.FromIndex(AUnit, mSymbol);
      Exit(True);
    end;
  end;
  ASymbol := Default(TResolvedSymbol);
  Result := False;
end;

/// <summary>Unit der Datei AFileName ohne Nachladen: die Unit selbst oder die, die sie per $I einbindet; nur mit
/// Symbolen im Speicher.</summary>
function LoadedUnitOf(const AIndex: ISymbolIndex; const AFileName: string; out AUnit: TUnitIndex): Boolean;
var
  mOwners: IIndexIncludeOwners;
  mOwner: string;
begin
  AUnit := Default(TUnitIndex);
  if AIndex = nil then
  begin
    Exit(False);
  end;
  Result := AIndex.FindHeader(AFileName, AUnit);
  if not Result and Supports(AIndex, IIndexIncludeOwners, mOwners) then
  begin
    mOwner := mOwners.IncludeOwner(AFileName);
    Result := (mOwner <> '') and AIndex.FindHeader(mOwner, AUnit);
  end;
  // Eine verdrängte Unit kommt als Kopf ohne Symbole.
  Result := Result and (Length(AUnit.Symbols) > 0);
end;

function LoadedItemSymbol(ARequest: TCompletionRequest; AUnits: TDictionary<string, TUnitIndex>;
  const AItem: TCompletionItem; out ASymbol: TResolvedSymbol): Boolean;
var
  mUnitInfo: TUnitIndex;
begin
  ASymbol := Default(TResolvedSymbol);
  if AItem.SourceFile = '' then
  begin
    Exit(False);
  end;
  if not AUnits.TryGetValue(UpperCase(AItem.SourceFile), mUnitInfo) then
  begin
    // Die eigene Unit aus dem Baum, sie steht vielleicht noch nicht (aktuell) im Index.
    if SameText(AItem.SourceFile, ARequest.FileName) and (ARequest.Tree <> nil) then
    begin
      mUnitInfo := ARequest.UnitIndex;
    end
    else if not LoadedUnitOf(ARequest.Index, AItem.SourceFile, mUnitInfo) then
    begin
      mUnitInfo := Default(TUnitIndex);
    end;
    AUnits.Add(UpperCase(AItem.SourceFile), mUnitInfo);
  end;
  Result := SymbolAt(mUnitInfo, AItem.Name, AItem.SourcePosition, ASymbol);
end;

function LoadedTypeSymbol(const AIndex: ISymbolIndex; const AType: TCompletionCatalogType;
  out ASymbol: TResolvedSymbol): Boolean;
var
  mUnitInfo: TUnitIndex;
begin
  ASymbol := Default(TResolvedSymbol);
  Result := LoadedUnitOf(AIndex, AType.FileName, mUnitInfo) and
    SymbolAt(mUnitInfo, AType.Symbol.Name, AType.Symbol.Start, ASymbol);
end;

end.
