unit dpcc.Common.Semantics.NameResolver.Candidates;

// Kandidaten der Namensauflösung für die Vervollständigung: alle Namen, die an einer Stelle sichtbar sind, vom
// innersten Gültigkeitsbereich nach außen (with, lokal, Parameter, Self, eigene Unit, uses, System), dazu die
// Mitglieder hinter einem Punkt und die Methoden für inherited. Gleichnamige weiter außen verdeckt der nähere
// Eintrag; er nennt sie aber (#488).

interface

uses
  System.Generics.Collections,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Index.Contract,
  dpcc.Common.Semantics.NameResolver.Symbols,
  dpcc.Common.Semantics.NameResolver.Expressions,
  dpcc.Common.Semantics.NameResolver.Chains;

type
  /// <summary>Gültigkeitsbereich, aus dem gerade gesammelt wird (für Warnungen zu verdeckenden with-Mitgliedern).
  /// </summary>
  TCandidateStage = (Other, Local, OwnClass);

  /// <summary>Gesammelte Kandidaten: je Name ein Eintrag, Überladungen und verdeckte Namen daran vermerkt.</summary>
  TResolverCandidateList = class
  private
    FList: TList<TResolvedSymbol>;
    FSeen: TDictionary<string, Boolean>;
    FOwnedSeen: TDictionary<string, Boolean>;
    FStage: TCandidateStage;
    function IndexOfName(const AName: string): Integer;
    procedure Merge(AIndex: Integer; const ASymbol: TResolvedSymbol);
  public
    /// <summary>Liste mit eigener Menge gesehener Namen.</summary>
    constructor Create; overload;
    /// <summary>Liste, die gesehene Namen in ASeen vermerkt (geteilt über mehrere Sammlungen).</summary>
    constructor Create(ASeen: TDictionary<string, Boolean>); overload;
    destructor Destroy; override;
    /// <summary>Nimmt ASymbol auf; ist der Name schon da, als Überladung oder verdeckte Deklaration.</summary>
    procedure Add(const ASymbol: TResolvedSymbol);
    /// <summary>Hängt ASymbol ohne Vergleich an und vermerkt den Namen.</summary>
    procedure Append(const ASymbol: TResolvedSymbol);
    /// <summary>Vermerkt AName als gesehen, ohne Eintrag (unsichtbare Deklaration).</summary>
    procedure MarkSeen(const AName: string);
    function IsSeen(const AName: string): Boolean;
    /// <summary>Ist der letzte Eintrag das eingebaute AName, steigt seine Höchstzahl an Argumenten auf AMaxArgs.
    /// </summary>
    procedure WidenLast(const AName: string; AMaxArgs: Integer);
    function ToArray: TArray<TResolvedSymbol>;
    property Stage: TCandidateStage read FStage write FStage;
  end;

  TResolverCandidates = class
  private
    FParts: TResolverParts;
    FExpressions: TResolverExpressions;
    FChains: TResolverChains;
    FNameFilter: TCandidateNameFilter;
    // Zwischen OwnScopeCandidates und UsedScopeCandidates: gesehene Namen und die Stelle des ersten Teils.
    FScopeSeen: TDictionary<string, Boolean>;
    FScopeUnit: TUnitIndex;
    FScopeInImplementation: Boolean;
    FScopeOpen: Boolean;
    // Stufe 2 der Liste (K5): nicht sichtbare Mitglieder, nur während MemberCandidatesAt gesetzt.
    FCollectHidden: Boolean;
    FHidden: TResolverCandidateList;
    FHiddenMembers: TArray<TResolvedSymbol>;
    function NameWanted(const AName: string): Boolean;
    /// <summary>Nimmt das an der Stelle unsichtbare Mitglied ASymbol in FHidden auf (K5), wenn es eine
    /// Deklaration mit eingeschränkter Sichtbarkeit ist und sein Name noch fehlt.</summary>
    procedure CollectHidden(const AType: TResolvedSymbol; const AUnit: TUnitIndex; const ASymbol: TIndexSymbol;
      ADepth: Integer);
    procedure CollectNames(ANode: TSyntaxNode; AKind: TIndexSymbolKind; AIsParameter: Boolean;
      AList: TResolverCandidateList);
    procedure CollectHelperLevel(const AHelper: TResolvedSymbol; ADepth: Integer; AList: TResolverCandidateList);
    procedure CollectHelperMembers(const AType: TResolvedSymbol; ADepth: Integer; AList: TResolverCandidateList);
    procedure CollectOwnMembers(const AType: TResolvedSymbol; const AUnit: TUnitIndex; ADepth: Integer;
      ALocalChain: Boolean; AList: TResolverCandidateList);
    procedure CollectMembers(const AType: TResolvedSymbol; AList: TResolverCandidateList);
    procedure CollectUnit(const AUnit: TUnitIndex; AOnlyInterface: Boolean; AList: TResolverCandidateList);
    procedure CollectUsedUnits(AList: TResolverCandidateList);
    procedure CollectDeclarations(ANode: TSyntaxNode; AList: TResolverCandidateList);
    procedure CollectInlineVars(ANode: TSyntaxNode; AList: TResolverCandidateList);
    procedure CollectWithMembers(AList: TResolverCandidateList);
    procedure CollectRoutineScope(ARoutine: TSyntaxNode; AList: TResolverCandidateList);
    procedure CollectSelf(AList: TResolverCandidateList);
    procedure CollectIntrinsics(AList: TResolverCandidateList);
    /// <summary>Wert bzw. Typ vor dem Punkt an ASite (L3): über den Baum, wenn ein Ausdruck davor steht, sonst über
    /// die Kette. ATypeName: Ein Typ steht als Name da (TFoo., nicht TFoo(X). und nicht Self.).</summary>
    function SiteOwner(ATree: TSyntaxTree; const AFileName: string; const ASite: TResolverMemberSite;
      out AOwner: TResolvedSymbol; out ATypeName: Boolean): Boolean;
    /// <summary>Typ, dessen Mitglieder hinter dem Punkt nach AOwner gelten, samt Klassenreferenzen und Zeigern
    /// (L3); AClassOnly: nur Klassenmitglieder.</summary>
    function OwnerType(const AOwner: TResolvedSymbol; ATypeName: Boolean; out AType: TResolvedSymbol;
      out AClassOnly: Boolean): Boolean;
  public
    constructor Create(const AParts: TResolverParts; AExpressions: TResolverExpressions; AChains: TResolverChains);
    destructor Destroy; override;
    /// <summary>OwnScopeCandidates und UsedScopeCandidates zusammen.</summary>
    function ScopeCandidates(ATree: TSyntaxTree; const AFileName: string; AOffset: Integer): TArray<TResolvedSymbol>;
    /// <summary>Namen aus with, Routinen, eigener Klasse und eigener Unit an AOffset; öffnet den zweiten Teil.
    /// </summary>
    function OwnScopeCandidates(ATree: TSyntaxTree; const AFileName: string;
      AOffset: Integer): TArray<TResolvedSymbol>;
    /// <summary>Deklarationen aus den Units in uses, die NameFilter durchlässt; verdeckte erscheinen nicht.
    /// </summary>
    function UsedScopeCandidates: TArray<TResolvedSymbol>; overload;
    /// <summary>Wie oben; AWithIntrinsics: zuletzt die Bezeichner von System ohne Quelltext (#880).</summary>
    function UsedScopeCandidates(AWithIntrinsics: Boolean): TArray<TResolvedSymbol>; overload;
    /// <summary>Deklarationen aus den Units in uses, auch die von OwnScopeCandidates verdeckten.</summary>
    function UsedScopeShadows: TArray<TResolvedSymbol>;
    /// <summary>Units als Einträge der Vervollständigung (Einstieg für "Unit."), gültig nach OwnScopeCandidates:
    /// mit AOwn der Name der eigenen Unit, sonst die Units aus uses an der Stelle, wie sie dort stehen
    /// (System.SysUtils als ein Name), letzte uses-Einträge zuerst und System zuletzt. Nur Units, die der Index
    /// kennt, jeder Name einmal.</summary>
    function ScopeUnitNames(AOwn: Boolean): TArray<string>;
    /// <summary>Mitglieder hinter der Kette ANames (Unit oder Typ).</summary>
    function MemberCandidates(ATree: TSyntaxTree; const AFileName: string; const ANames: TArray<string>;
      AOffset: Integer): TArray<TResolvedSymbol>;
    /// <summary>Mitglieder hinter dem Punkt an ASite (L3): auch nach Ausdrücken (Liste[i]., (X as T)., P^.,
    /// Literale, Foo(1).); nach einem Typnamen nur Klassenmitglieder (Klassenmethoden, Konstruktoren, class var,
    /// class property, Konstanten, verschachtelte Typen, Enum-Werte).</summary>
    function MemberCandidatesAt(ATree: TSyntaxTree; const AFileName: string;
      const ASite: TResolverMemberSite): TArray<TResolvedSymbol>;
    /// <summary>Steht vor dem Punkt an ASite eine Unit, deren Name der Anfang weiterer Units der Stelle ist
    /// ("System." mit System.SysUtils in uses): der Rest dieser Namen (SysUtils, Generics.Collections), jeder
    /// einmal; sonst nil. Nach MemberCandidatesAt aufrufen (gleiche Stelle).</summary>
    function UnitContinuations(ATree: TSyntaxTree; const AFileName: string;
      const ASite: TResolverMemberSite): TArray<string>;
    /// <summary>Wie ReceiverTypes für ASite (L3).</summary>
    function ReceiverTypesAt(ATree: TSyntaxTree; const AFileName: string;
      const ASite: TResolverMemberSite): TArray<TResolvedSymbol>;
    /// <summary>Typ der Kette ANames und seine Vorfahren, nächster zuerst.</summary>
    function ReceiverTypes(ATree: TSyntaxTree; const AFileName: string; const ANames: TArray<string>;
      AOffset: Integer): TArray<TResolvedSymbol>;
    /// <summary>Methoden des Vorfahren der Methodenklasse an AOffset, für inherited.</summary>
    function InheritedCandidates(ATree: TSyntaxTree; const AFileName: string;
      AOffset: Integer): TArray<TResolvedSymbol>;
    /// <summary>Überladungen der lokalen Routine ASymbol in ihrer umgebenden Routine (#881).</summary>
    function LocalOverloads(const ASymbol: TResolvedSymbol): TArray<TResolvedSymbol>;
    property NameFilter: TCandidateNameFilter read FNameFilter write FNameFilter;
    /// <summary>Stufe 2 der Liste (K5): MemberCandidatesAt sammelt zusätzlich die Mitglieder, die an der Stelle
    /// nicht sichtbar sind (private, protected fremder Klassen), in HiddenMembers. Vorgabe aus.</summary>
    property CollectHiddenMembers: Boolean read FCollectHidden write FCollectHidden;
    /// <summary>Nicht sichtbare Mitglieder aus dem letzten MemberCandidatesAt mit CollectHiddenMembers, je Name
    /// einmal und ohne die Namen, die dort sichtbar sind; nil sonst.</summary>
    property HiddenMembers: TArray<TResolvedSymbol> read FHiddenMembers;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Semantics.SystemIntrinsics;

/// <summary>Bezeichner von System ohne Quelltext als Kandidat (#880); Überladungen erscheinen einmal.</summary>
function IntrinsicSymbol(const AIntrinsic: TSystemIntrinsic): TResolvedSymbol;
begin
  Result := TResolvedSymbol.Empty;
  Result.Kind := TResolvedKind.Symbol;
  Result.Name := AIntrinsic.Name;
  Result.UnitName := 'System';
  Result.SymbolKind := AIntrinsic.Kind;
  Result.MinArgs := AIntrinsic.MinArgs;
  Result.MaxArgs := AIntrinsic.MaxArgs;
  Result.InInterface := True;
  Result.Builtin := True;
end;

/// <summary>ASymbol gehört zur selben Überladungsgruppe wie AExisting: gleiche Klasse und Datei, gleicher Abschnitt
/// (Rümpfe in implementation zählen nicht), eine Routine.</summary>
function SameOverloadGroup(const AExisting, ASymbol: TResolvedSymbol): Boolean;
begin
  Result := SameText(AExisting.Container, ASymbol.Container) and SameText(AExisting.FileName, ASymbol.FileName) and
    (AExisting.SymbolKind in cRoutineKinds) and (AExisting.InInterface = ASymbol.InInterface);
end;

/// <summary>Warnung, wenn ein with-Mitglied ASymbol aus dem Gültigkeitsbereich AStage verdeckt (#481); '' sonst.
/// </summary>
function WithShadowText(AStage: TCandidateStage; const ASymbol: TResolvedSymbol): string;
begin
  case AStage of
    TCandidateStage.Local:
      Result := ASymbol.ShadowText;
    TCandidateStage.OwnClass:
      Result := 'Self.' + ASymbol.Name;
  else
    Result := '';
  end;
end;

/// <summary>Hängt AText an AList, wenn es dort noch nicht steht.</summary>
procedure AddText(var AList: TArray<string>; const AText: string);
begin
  if (AText <> '') and not MatchText(AText, AList) then
  begin
    AList := AList + [AText];
  end;
end;

{ TResolverCandidateList }

constructor TResolverCandidateList.Create;
begin
  FOwnedSeen := TDictionary<string, Boolean>.Create;
  Create(FOwnedSeen);
end;

constructor TResolverCandidateList.Create(ASeen: TDictionary<string, Boolean>);
begin
  inherited Create;
  FList := TList<TResolvedSymbol>.Create;
  FSeen := ASeen;
end;

destructor TResolverCandidateList.Destroy;
begin
  FList.Free;
  FOwnedSeen.Free;
  inherited;
end;

function TResolverCandidateList.IndexOfName(const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := FList.Count - 1 downto 0 do
  begin
    if SameText(FList[mIndex].Name, AName) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

procedure TResolverCandidateList.Merge(AIndex: Integer; const ASymbol: TResolvedSymbol);
var
  mExisting: TResolvedSymbol;
  mParams: string;
begin
  mExisting := FList[AIndex];
  // Andere Parametertypen als jede bisherige Variante: eine Überladung (Rümpfe überladener Methoden wiederholen
  // sie).
  mParams := string.Join(';', ASymbol.ParamTypes);
  if SameOverloadGroup(mExisting, ASymbol) and not MatchText(mParams, mExisting.VariantParams) then
  begin
    mExisting.Overloads := mExisting.Overloads + [ASymbol.SelectionRange];
    mExisting.VariantParams := mExisting.VariantParams + [mParams];
  end
  else if mExisting.IsOtherDeclaration(ASymbol) then
  begin
    // Verdeckt (#488): Das Detailpanel nennt die Deklaration weiter außen.
    AddText(mExisting.Hides, ASymbol.ShadowText);
    // with-Mitglied über einem lokalen Namen oder einem Mitglied von Self (#481): Warnung in der Liste.
    if mExisting.WithOrigin <> '' then
    begin
      AddText(mExisting.WithShadows, WithShadowText(FStage, ASymbol));
    end;
  end
  else
  begin
    Exit;
  end;
  FList[AIndex] := mExisting;
end;

procedure TResolverCandidateList.Add(const ASymbol: TResolvedSymbol);
var
  mKey: string;
  mIndex: Integer;
begin
  // Der nächste Gültigkeitsbereich verdeckt gleichnamige weiter außen; Überladungen erscheinen einmal,
  // ihre Positionen merkt sich der erste Eintrag (#425).
  mKey := UpperCase(ASymbol.Name);
  if mKey = '' then
  begin
    Exit;
  end;
  if not FSeen.ContainsKey(mKey) then
  begin
    FSeen.Add(mKey, True);
    FList.Add(ASymbol);
    Exit;
  end;
  mIndex := IndexOfName(ASymbol.Name);
  if mIndex >= 0 then
  begin
    Merge(mIndex, ASymbol);
  end;
end;

procedure TResolverCandidateList.Append(const ASymbol: TResolvedSymbol);
begin
  FSeen.Add(UpperCase(ASymbol.Name), True);
  FList.Add(ASymbol);
end;

procedure TResolverCandidateList.MarkSeen(const AName: string);
begin
  FSeen.AddOrSetValue(UpperCase(AName), True);
end;

function TResolverCandidateList.IsSeen(const AName: string): Boolean;
begin
  Result := FSeen.ContainsKey(UpperCase(AName));
end;

procedure TResolverCandidateList.WidenLast(const AName: string; AMaxArgs: Integer);
var
  mLast: TResolvedSymbol;
begin
  if FList.Count = 0 then
  begin
    Exit;
  end;
  mLast := FList[FList.Count - 1];
  if SameText(mLast.Name, AName) and mLast.Builtin and (AMaxArgs > mLast.MaxArgs) then
  begin
    mLast.MaxArgs := AMaxArgs;
    FList[FList.Count - 1] := mLast;
  end;
end;

function TResolverCandidateList.ToArray: TArray<TResolvedSymbol>;
begin
  Result := FList.ToArray;
end;

{ TResolverCandidates }

constructor TResolverCandidates.Create(const AParts: TResolverParts; AExpressions: TResolverExpressions;
  AChains: TResolverChains);
begin
  inherited Create;
  FParts := AParts;
  FExpressions := AExpressions;
  FChains := AChains;
  FScopeSeen := TDictionary<string, Boolean>.Create;
end;

destructor TResolverCandidates.Destroy;
begin
  FScopeSeen.Free;
  inherited;
end;

function TResolverCandidates.NameWanted(const AName: string): Boolean;
begin
  // Vor FromIndex prüfen: Das Aufbauen der Records kostet bei großen Units die meiste Zeit (#616).
  Result := not Assigned(FNameFilter) or FNameFilter(AName);
end;

procedure TResolverCandidates.CollectNames(ANode: TSyntaxNode; AKind: TIndexSymbolKind; AIsParameter: Boolean;
  AList: TResolverCandidateList);
var
  mName: string;
begin
  for mName in ANode.Name.Split([',']) do
  begin
    AList.Add(FParts.Locals.FromNode(ANode, mName.Trim, AKind, AIsParameter));
  end;
end;

procedure TResolverCandidates.CollectHelperLevel(const AHelper: TResolvedSymbol; ADepth: Integer;
  AList: TResolverCandidateList);
var
  mUnit: TUnitIndex;
  mPosition: Integer;
begin
  if not FParts.Units.UnitOf(AHelper, mUnit) then
  begin
    Exit;
  end;
  // Über den Index statt for-in: keine Kopie des Symbol-Records je geprüftem Symbol.
  for mPosition := 0 to High(mUnit.Symbols) do
  begin
    if SameText(mUnit.Symbols[mPosition].Container, AHelper.QualifiedName) and
      FParts.Typing.IsVisible(mUnit.Symbols[mPosition], mUnit, AHelper, False) and
      NameWanted(mUnit.Symbols[mPosition].Name) then
    begin
      AList.Add(TResolvedSymbol.FromIndex(mUnit, mUnit.Symbols[mPosition]).AsMember(ADepth, True));
    end;
  end;
end;

procedure TResolverCandidates.CollectHelperMembers(const AType: TResolvedSymbol; ADepth: Integer;
  AList: TResolverCandidateList);
var
  mHelper, mParent: TResolvedSymbol;
  mHelperDepth: Integer;
begin
  // Mitglieder des Helfers zuerst (#263), auch für eingebaute Typen. Vorfahr-Helfer danach (#848); gleichnamige
  // verdeckt der abgeleitete.
  if not FParts.Typing.HelperFor(AType, mHelper) then
  begin
    Exit;
  end;
  for mHelperDepth := 0 to cMaxDepth do
  begin
    CollectHelperLevel(mHelper, ADepth, AList);
    if not FParts.Typing.HelperParent(mHelper, mParent) then
    begin
      Break;
    end;
    mHelper := mParent;
  end;
end;

procedure TResolverCandidates.CollectHidden(const AType: TResolvedSymbol; const AUnit: TUnitIndex;
  const ASymbol: TIndexSymbol; ADepth: Integer);
var
  mMember: TResolvedSymbol;
begin
  // Nur Deklarationen, die der Typ selbst mit eingeschränkter Sichtbarkeit nennt; Rümpfe aus implementation
  // fremder Units nicht.
  if not (ASymbol.Visibility in [TIndexVisibility.Protected, TIndexVisibility.StrictProtected,
    TIndexVisibility.Private, TIndexVisibility.StrictPrivate]) then
  begin
    Exit;
  end;
  if not ASymbol.InInterface and not FParts.Place.IsCurrentFile(AUnit.FileName) then
  begin
    Exit;
  end;
  if FHidden.IsSeen(ASymbol.Name) or not NameWanted(ASymbol.Name) then
  begin
    Exit;
  end;
  mMember := TResolvedSymbol.FromIndex(AUnit, ASymbol).AsMember(ADepth, False);
  mMember.Bindings := AType.Bindings;
  FHidden.Append(mMember);
end;

procedure TResolverCandidates.CollectOwnMembers(const AType: TResolvedSymbol; const AUnit: TUnitIndex;
  ADepth: Integer; ALocalChain: Boolean; AList: TResolverCandidateList);
var
  mTypeName: string;
  mPosition: Integer;
  mMember: TResolvedSymbol;
begin
  mTypeName := AType.QualifiedName;
  for mPosition := 0 to High(AUnit.Symbols) do
  begin
    if not SameText(AUnit.Symbols[mPosition].Container, mTypeName) then
    begin
      Continue;
    end;
    if not FParts.Typing.IsVisible(AUnit.Symbols[mPosition], AUnit, AType, ALocalChain) then
    begin
      // Unsichtbare Deklaration: auch ihren Rumpf aus implementation nicht anbieten.
      AList.MarkSeen(AUnit.Symbols[mPosition].Name);
      if FHidden <> nil then
      begin
        CollectHidden(AType, AUnit, AUnit.Symbols[mPosition], ADepth);
      end;
    end
    else if NameWanted(AUnit.Symbols[mPosition].Name) then
    begin
      // Gebundene Typparameter des Typs (#450): Mitglieder von TObjectList<TKunde> kennen T=TKunde.
      mMember := TResolvedSymbol.FromIndex(AUnit, AUnit.Symbols[mPosition]).AsMember(ADepth, False);
      mMember.Bindings := AType.Bindings;
      AList.Add(mMember);
    end;
  end;
end;

procedure TResolverCandidates.CollectMembers(const AType: TResolvedSymbol; AList: TResolverCandidateList);
var
  mCurrent, mAncestor: TResolvedSymbol;
  mOwnerUnit: TUnitIndex;
  mDepth: Integer;
  mLocalChain: Boolean;
begin
  mCurrent := AType;
  mLocalChain := False;
  for mDepth := 0 to cMaxDepth do
  begin
    CollectHelperMembers(mCurrent, mDepth, AList);
    if mCurrent.Builtin or not FParts.Units.UnitOf(mCurrent, mOwnerUnit) then
    begin
      Exit;
    end;
    mLocalChain := mLocalChain or FParts.Place.IsCurrentFile(mOwnerUnit.FileName);
    CollectOwnMembers(mCurrent, mOwnerUnit, mDepth, mLocalChain, AList);
    if not FParts.Typing.AncestorOf(mCurrent, mAncestor) then
    begin
      Exit;
    end;
    mCurrent := mAncestor;
  end;
end;

procedure TResolverCandidates.CollectUnit(const AUnit: TUnitIndex; AOnlyInterface: Boolean;
  AList: TResolverCandidateList);
var
  mPosition: Integer;
begin
  // Über den Index statt for-in: keine Kopie des Symbol-Records je übersprungenem Symbol.
  for mPosition := 0 to High(AUnit.Symbols) do
  begin
    if AOnlyInterface and not AUnit.Symbols[mPosition].InInterface then
    begin
      Continue;
    end;
    if (AUnit.Symbols[mPosition].Container <> '') and
      ((AUnit.Symbols[mPosition].Kind <> TIndexSymbolKind.EnumMember) or AUnit.Symbols[mPosition].ScopedEnum) then
    begin
      Continue;
    end;
    if NameWanted(AUnit.Symbols[mPosition].Name) then
    begin
      AList.Add(TResolvedSymbol.FromIndex(AUnit, AUnit.Symbols[mPosition]));
    end;
  end;
end;

procedure TResolverCandidates.CollectUsedUnits(AList: TResolverCandidateList);
var
  mUnitName: string;
  mUsed: PUnitIndex;
begin
  for mUnitName in FParts.Units.ScopeUnits(FScopeUnit, FScopeInImplementation) do
  begin
    if FParts.Units.FindUnitRef(mUnitName, mUsed) then
    begin
      CollectUnit(mUsed^, True, AList);
    end;
  end;
end;

procedure TResolverCandidates.CollectDeclarations(ANode: TSyntaxNode; AList: TResolverCandidateList);
var
  mIndex: Integer;
  mChild: TSyntaxNode;
begin
  for mIndex := 0 to ANode.ChildCount - 1 do
  begin
    mChild := ANode[mIndex];
    case mChild.Kind of
      TSyntaxKind.VarSection, TSyntaxKind.ConstSection, TSyntaxKind.TypeSection:
        CollectDeclarations(mChild, AList);
      TSyntaxKind.VarDecl, TSyntaxKind.ConstDecl:
        CollectNames(mChild, TResolverNodes.DeclarationKind(mChild), False, AList);
      TSyntaxKind.TypeDecl:
        AList.Add(FParts.Locals.FromNode(mChild, mChild.Name, TIndexSymbolKind.TypeAlias, False));
      TSyntaxKind.RoutineDecl:
        AList.Add(FParts.Locals.FromNode(mChild, mChild.Name, TIndexSymbolKind.Routine, False));
    else
      // Übrige Werte bewusst ohne Wirkung.
    end;
  end;
end;

procedure TResolverCandidates.CollectInlineVars(ANode: TSyntaxNode; AList: TResolverCandidateList);
var
  mPending: TStack<TSyntaxNode>;
  mChild: TSyntaxNode;
  mOffset: Integer;
begin
  // Wie LookupInlineVars: nur bis zum Cursor, nicht in verschachtelte Routinen; iterativ.
  mOffset := FParts.Place.Offset;
  mPending := TStack<TSyntaxNode>.Create;
  try
    TResolverNodes.PushChildrenBefore(mPending, ANode, mOffset);
    while mPending.Count > 0 do
    begin
      mChild := mPending.Pop;
      if mChild.Kind in [TSyntaxKind.InlineVar, TSyntaxKind.InlineConst] then
      begin
        if mChild.EndOffset <= mOffset then
        begin
          CollectNames(mChild, TIndexSymbolKind.Variable, False, AList);
        end;
      end
      else if (mChild.Kind <> TSyntaxKind.RoutineDecl) and TResolverNodes.Contains(mChild, mOffset) then
      begin
        TResolverNodes.PushChildrenBefore(mPending, mChild, mOffset);
      end;
    end;
  finally
    mPending.Free;
  end;
end;

procedure TResolverCandidates.CollectWithMembers(AList: TResolverCandidateList);
var
  mWith: TSyntaxNode;
  mIndex: Integer;
  mType, mMember: TResolvedSymbol;
  mMembers: TResolverCandidateList;
  mOrigin: string;
begin
  for mWith in FParts.Place.EnclosingWiths do
  begin
    for mIndex := mWith.ChildCount - 2 downto 0 do
    begin
      // Unbekannter Typ: keine Mitglieder; Namen weiter außen bleiben dann ohne Hinweis.
      if not FExpressions.WithElementType(mWith, mIndex, mType) then
      begin
        Continue;
      end;
      // Eigene Sammlung: Unsichtbare Mitglieder des with-Typs dürfen äußere Namen nicht ausblenden.
      mMembers := TResolverCandidateList.Create;
      try
        CollectMembers(mType, mMembers);
        mOrigin := TResolverNodes.NodeSource(FParts.Place.Tree, mWith[mIndex]);
        for mMember in mMembers.ToArray do
        begin
          mType := mMember;
          mType.WithOrigin := mOrigin;
          AList.Add(mType);
        end;
      finally
        mMembers.Free;
      end;
    end;
  end;
end;

procedure TResolverCandidates.CollectRoutineScope(ARoutine: TSyntaxNode; AList: TResolverCandidateList);
var
  mHeader, mParams, mHandler: TSyntaxNode;
  mIndex: Integer;
begin
  // Die Variable eines Zweigs "on E: EFoo do" um die Stelle zuerst, der innerste Zweig vorn: Sie verdeckt alle
  // gleichnamigen Namen weiter außen, wie in LookupLocal.
  for mHandler in FParts.Locals.HandlersAround(ARoutine) do
  begin
    AList.Add(FParts.Locals.FromNode(mHandler, mHandler.Name, TIndexSymbolKind.Variable, False));
  end;
  // Lokale Namen vor den Parametern (#488): Stufe 1 vor Stufe 2.
  CollectInlineVars(ARoutine, AList);
  CollectDeclarations(ARoutine, AList);
  mHeader := TResolverNodes.RoutineHeaderOf(ARoutine);
  if mHeader = nil then
  begin
    Exit;
  end;
  mParams := mHeader.FindChild(TSyntaxKind.Parameters);
  if mParams <> nil then
  begin
    for mIndex := 0 to mParams.ChildCount - 1 do
    begin
      if mParams[mIndex].Kind = TSyntaxKind.Parameter then
      begin
        CollectNames(mParams[mIndex], TIndexSymbolKind.Variable, True, AList);
      end;
    end;
  end;
  if mHeader.FindChild(TSyntaxKind.TypeReference) <> nil then
  begin
    AList.Add(FParts.Locals.FromNode(mHeader, 'Result', TIndexSymbolKind.Variable, False));
  end;
end;

procedure TResolverCandidates.CollectSelf(AList: TResolverCandidateList);
var
  mClass, mSelf: TResolvedSymbol;
begin
  if not FParts.Typing.MethodClass(mClass) then
  begin
    Exit;
  end;
  mSelf := mClass;
  mSelf.Name := 'Self';
  mSelf.Kind := TResolvedKind.Local;
  mSelf.SymbolKind := TIndexSymbolKind.Variable;
  mSelf.TypeName := mClass.QualifiedName;
  AList.Add(mSelf);
  AList.Stage := TCandidateStage.OwnClass;
  CollectMembers(mClass, AList);
end;

procedure TResolverCandidates.CollectIntrinsics(AList: TResolverCandidateList);
var
  mIntrinsic: TSystemIntrinsic;
begin
  // Zuletzt, was System ohne Quelltext mitbringt: Indexiertes und Eigenes verdeckt gleichnamige Einträge.
  for mIntrinsic in TSystemIntrinsics.All do
  begin
    if not AList.IsSeen(mIntrinsic.Name) and NameWanted(mIntrinsic.Name) then
    begin
      AList.Append(IntrinsicSymbol(mIntrinsic));
    end
    else
    begin
      // Weitere Überladung: Parameter zeigt der Eintrag schon an, wenn eine Variante welche hat.
      AList.WidenLast(mIntrinsic.Name, mIntrinsic.MaxArgs);
    end;
  end;
end;

function TResolverCandidates.ScopeCandidates(ATree: TSyntaxTree; const AFileName: string;
  AOffset: Integer): TArray<TResolvedSymbol>;
begin
  Result := OwnScopeCandidates(ATree, AFileName, AOffset);
  Result := Result + UsedScopeCandidates;
end;

function TResolverCandidates.OwnScopeCandidates(ATree: TSyntaxTree; const AFileName: string;
  AOffset: Integer): TArray<TResolvedSymbol>;
var
  mList: TResolverCandidateList;
  mRoutine: TSyntaxNode;
begin
  Result := nil;
  FScopeOpen := False;
  FScopeSeen.Clear;
  // Ohne Baum bleibt keine Unit einer früheren Anfrage für ScopeUnitNames stehen.
  FScopeUnit := Default(TUnitIndex);
  if ATree = nil then
  begin
    Exit;
  end;
  FParts.Place.MoveTo(ATree, AFileName, AOffset);
  mList := TResolverCandidateList.Create(FScopeSeen);
  try
    // with-Objekte verdecken alles weiter außen (#481); innerstes zuerst.
    mList.Stage := TCandidateStage.Other;
    CollectWithMembers(mList);
    mList.Stage := TCandidateStage.Local;
    for mRoutine in FParts.Place.EnclosingRoutines do
    begin
      CollectRoutineScope(mRoutine, mList);
    end;
    CollectSelf(mList);
    mList.Stage := TCandidateStage.Other;
    CollectUnit(FParts.Place.Current, not FParts.Place.InImplementation, mList);
    // Für den zweiten Teil merken: Andere Aufrufe dazwischen (z. B. Typprüfungen) bereiten den Zustand neu vor.
    FScopeUnit := FParts.Place.Current;
    FScopeInImplementation := FParts.Place.InImplementation;
    FScopeOpen := True;
    Result := mList.ToArray;
  finally
    mList.Free;
  end;
end;

function TResolverCandidates.UsedScopeCandidates: TArray<TResolvedSymbol>;
begin
  Result := UsedScopeCandidates(False);
end;

function TResolverCandidates.UsedScopeCandidates(AWithIntrinsics: Boolean): TArray<TResolvedSymbol>;
var
  mList: TResolverCandidateList;
begin
  Result := nil;
  if not FScopeOpen then
  begin
    Exit;
  end;
  FScopeOpen := False;
  mList := TResolverCandidateList.Create(FScopeSeen);
  try
    CollectUsedUnits(mList);
    if AWithIntrinsics then
    begin
      CollectIntrinsics(mList);
    end;
    Result := mList.ToArray;
  finally
    mList.Free;
    FScopeSeen.Clear;
  end;
end;

function TResolverCandidates.UsedScopeShadows: TArray<TResolvedSymbol>;
var
  mList: TResolverCandidateList;
begin
  Result := nil;
  if not FScopeOpen then
  begin
    Exit;
  end;
  mList := TResolverCandidateList.Create;
  try
    CollectUsedUnits(mList);
    Result := mList.ToArray;
  finally
    mList.Free;
  end;
end;

function TResolverCandidates.ScopeUnitNames(AOwn: Boolean): TArray<string>;
var
  mUnitName: string;
  mUsed: PUnitIndex;
begin
  Result := nil;
  if AOwn then
  begin
    if FScopeUnit.UnitName <> '' then
    begin
      Result := [FScopeUnit.UnitName];
    end;
    Exit;
  end;
  // Dieselbe Folge wie CollectUsedUnits; FindUnitRef hat die Antworten dort schon gemerkt.
  for mUnitName in FParts.Units.ScopeUnits(FScopeUnit, FScopeInImplementation) do
  begin
    if not SameText(mUnitName, FScopeUnit.UnitName) and (IndexText(mUnitName, Result) < 0) and
      FParts.Units.FindUnitRef(mUnitName, mUsed) then
    begin
      Result := Result + [mUnitName];
    end;
  end;
end;

function TResolverCandidates.MemberCandidates(ATree: TSyntaxTree; const AFileName: string;
  const ANames: TArray<string>; AOffset: Integer): TArray<TResolvedSymbol>;
var
  mOwner, mType: TResolvedSymbol;
  mOwnerUnit: TUnitIndex;
  mList: TResolverCandidateList;
begin
  Result := nil;
  // ResolveChain bereitet die Stelle (aktuelle Unit, Abschnitt) vor.
  mOwner := FChains.ResolveChain(ATree, AFileName, ANames, AOffset, False);
  if not mOwner.Found then
  begin
    Exit;
  end;
  mList := TResolverCandidateList.Create;
  try
    if mOwner.Kind <> TResolvedKind.UnitName then
    begin
      if FParts.Typing.TypeOf(mOwner, mType) then
      begin
        CollectMembers(mType, mList);
      end;
    end
    else if FParts.Units.FindUnit(mOwner.UnitName, mOwnerUnit) then
    begin
      CollectUnit(mOwnerUnit, not FParts.Place.IsCurrentFile(mOwnerUnit.FileName), mList);
    end;
    Result := mList.ToArray;
  finally
    mList.Free;
  end;
end;

/// <summary>Gehört ASymbol nach einem Typnamen in die Liste (L3)? Klassenmethoden und -properties, class var,
/// Konstruktoren, Konstanten, verschachtelte Typen und Enum-Werte; keine Operatoren und keine Destruktoren (der
/// Index führt sie wie Konstruktoren, mit dem Eintrag "destructor"): TStringList.Destroy gibt es nicht.</summary>
function IsClassLevel(const ASymbol: TResolvedSymbol): Boolean;
begin
  if (IndexText('operator', ASymbol.Directives) >= 0) or (IndexText('destructor', ASymbol.Directives) >= 0) then
  begin
    Exit(False);
  end;
  Result := (ASymbol.SymbolKind in cTypeKinds) or (ASymbol.SymbolKind in [TIndexSymbolKind.Constant,
    TIndexSymbolKind.EnumMember, TIndexSymbolKind.Constructor_]) or (IndexText('class', ASymbol.Directives) >= 0) or
    (IndexText('static', ASymbol.Directives) >= 0);
end;

function TResolverCandidates.SiteOwner(ATree: TSyntaxTree; const AFileName: string;
  const ASite: TResolverMemberSite; out AOwner: TResolvedSymbol; out ATypeName: Boolean): Boolean;
begin
  ATypeName := False;
  AOwner := TResolvedSymbol.Empty;
  if ATree = nil then
  begin
    Exit(False);
  end;
  if ASite.HasReceiver then
  begin
    FParts.Place.MoveTo(ATree, AFileName, ASite.Offset);
    if FChains.ReceiverOwnerAt(ASite.ReceiverEnd, ASite.ReceiverNames, AOwner) then
    begin
      ATypeName := AOwner.IsType;
      Exit(True);
    end;
  end;
  // Ohne Empfänger im Baum über die Kette (bei Foo(1). auch, wenn der Baum an der Stelle nichts hergibt).
  if Length(ASite.Names) = 0 then
  begin
    Exit(False);
  end;
  AOwner := FChains.ResolveChain(ATree, AFileName, ASite.Names, ASite.Offset, False);
  Result := AOwner.Found;
  ATypeName := Result and AOwner.IsType and not ASite.Called and not SameText(ASite.Names[High(ASite.Names)],
    'Self');
end;

function TResolverCandidates.OwnerType(const AOwner: TResolvedSymbol; ATypeName: Boolean;
  out AType: TResolvedSymbol; out AClassOnly: Boolean): Boolean;
var
  mTarget: TResolvedSymbol;
begin
  AClassOnly := ATypeName;
  Result := (AOwner.Kind <> TResolvedKind.UnitName) and FParts.Typing.TypeOf(AOwner, AType);
  if not Result then
  begin
    Exit;
  end;
  // Wert einer Klassenreferenz (FKlasse: TFooClass): die Klassenmitglieder der Zielklasse.
  if not AOwner.IsType and FParts.Typing.ClassRefTargetOf(AType, mTarget) then
  begin
    AType := mTarget;
    AClassOnly := True;
  end;
  AType := FParts.Typing.MemberHost(AType);
end;

/// <summary>Steht in AList ein Eintrag namens AName (K5: ein sichtbares Mitglied gleichen Namens)?</summary>
function HasVisibleName(AList: TResolverCandidateList; const AName: string): Boolean;
var
  mSymbol: TResolvedSymbol;
begin
  for mSymbol in AList.ToArray do
  begin
    if SameText(mSymbol.Name, AName) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function TResolverCandidates.MemberCandidatesAt(ATree: TSyntaxTree; const AFileName: string;
  const ASite: TResolverMemberSite): TArray<TResolvedSymbol>;
var
  mOwner, mType, mCandidate: TResolvedSymbol;
  mOwnerUnit: TUnitIndex;
  mList: TResolverCandidateList;
  mTypeName: Boolean;
begin
  Result := nil;
  FHiddenMembers := nil;
  if not SiteOwner(ATree, AFileName, ASite, mOwner, mTypeName) then
  begin
    Exit;
  end;
  if mOwner.Kind = TResolvedKind.UnitName then
  begin
    mList := TResolverCandidateList.Create;
    try
      if FParts.Units.FindUnit(mOwner.UnitName, mOwnerUnit) then
      begin
        CollectUnit(mOwnerUnit, not FParts.Place.IsCurrentFile(mOwnerUnit.FileName), mList);
      end;
      Result := mList.ToArray;
    finally
      mList.Free;
    end;
    Exit;
  end;
  if not OwnerType(mOwner, mTypeName, mType, mTypeName) then
  begin
    Exit;
  end;
  mList := TResolverCandidateList.Create;
  try
    if FCollectHidden then
    begin
      FHidden := TResolverCandidateList.Create;
    end;
    CollectMembers(mType, mList);
    for mCandidate in mList.ToArray do
    begin
      if not mTypeName or IsClassLevel(mCandidate) then
      begin
        Result := Result + [mCandidate];
      end;
    end;
    // Stufe 2 (K5): nicht sichtbare Mitglieder, deren Name nicht schon sichtbar ist (Überschreibung im Nachfahren).
    if FHidden <> nil then
    begin
      for mCandidate in FHidden.ToArray do
      begin
        if (not mTypeName or IsClassLevel(mCandidate)) and not HasVisibleName(mList, mCandidate.Name) then
        begin
          FHiddenMembers := FHiddenMembers + [mCandidate];
        end;
      end;
    end;
  finally
    FreeAndNil(FHidden);
    mList.Free;
  end;
end;

function TResolverCandidates.UnitContinuations(ATree: TSyntaxTree; const AFileName: string;
  const ASite: TResolverMemberSite): TArray<string>;
var
  mLead, mName, mRest: string;
  mNames: TArray<string>;
  mOwner: TResolvedSymbol;
  mTypeName, mAny: Boolean;
begin
  Result := nil;
  if ASite.HasReceiver or ASite.Called or (Length(ASite.Names) = 0) then
  begin
    Exit;
  end;
  // Erst billig über die Namen: Nur wenn eine Unit der Stelle mit der Kette und Punkt beginnt, die Kette auflösen.
  mLead := string.Join('.', ASite.Names) + '.';
  mNames := ScopeUnitNames(True) + ScopeUnitNames(False);
  mAny := False;
  for mName in mNames do
  begin
    if StartsText(mLead, mName) then
    begin
      mAny := True;
      Break;
    end;
  end;
  // Steht dort ein gleichnamiger Bezeichner (Variable Data bei Data.DB in uses), gilt er und nicht die Unit.
  if not mAny or not SiteOwner(ATree, AFileName, ASite, mOwner, mTypeName) or
    (mOwner.Kind <> TResolvedKind.UnitName) then
  begin
    Exit;
  end;
  mLead := mOwner.UnitName + '.';
  for mName in mNames do
  begin
    if StartsText(mLead, mName) and (Length(mName) > Length(mLead)) then
    begin
      mRest := Copy(mName, Length(mLead) + 1, MaxInt);
      if IndexText(mRest, Result) < 0 then
      begin
        Result := Result + [mRest];
      end;
    end;
  end;
end;

function TResolverCandidates.ReceiverTypesAt(ATree: TSyntaxTree; const AFileName: string;
  const ASite: TResolverMemberSite): TArray<TResolvedSymbol>;
var
  mOwner, mCurrent, mAncestor: TResolvedSymbol;
  mDepth: Integer;
  mTypeName, mClassOnly: Boolean;
begin
  Result := nil;
  if not SiteOwner(ATree, AFileName, ASite, mOwner, mTypeName) or
    not OwnerType(mOwner, mTypeName, mCurrent, mClassOnly) then
  begin
    Exit;
  end;
  for mDepth := 0 to cMaxDepth do
  begin
    Result := Result + [mCurrent];
    if mCurrent.Builtin or not FParts.Typing.AncestorOf(mCurrent, mAncestor) then
    begin
      Break;
    end;
    mCurrent := mAncestor;
  end;
end;

function TResolverCandidates.ReceiverTypes(ATree: TSyntaxTree; const AFileName: string;
  const ANames: TArray<string>; AOffset: Integer): TArray<TResolvedSymbol>;
var
  mChain: TResolvedChainType;
  mCurrent, mAncestor: TResolvedSymbol;
  mDepth: Integer;
begin
  Result := nil;
  if not FChains.ChainType(ATree, AFileName, ANames, AOffset, mChain) or not mChain.TypeFound then
  begin
    Exit;
  end;
  mCurrent := mChain.TypeInfo;
  for mDepth := 0 to cMaxDepth do
  begin
    Result := Result + [mCurrent];
    if mCurrent.Builtin or not FParts.Typing.AncestorOf(mCurrent, mAncestor) then
    begin
      Break;
    end;
    mCurrent := mAncestor;
  end;
end;

function TResolverCandidates.InheritedCandidates(ATree: TSyntaxTree; const AFileName: string;
  AOffset: Integer): TArray<TResolvedSymbol>;
var
  mClass, mAncestor, mCandidate: TResolvedSymbol;
  mList: TResolverCandidateList;
begin
  Result := nil;
  if ATree = nil then
  begin
    Exit;
  end;
  FParts.Place.MoveTo(ATree, AFileName, AOffset);
  if not FParts.Typing.MethodClass(mClass) or not FParts.Typing.AncestorOf(mClass, mAncestor) then
  begin
    Exit;
  end;
  mList := TResolverCandidateList.Create;
  try
    // Wie Mitglieder des Vorfahren, gesehen aus der eigenen Methode (protected sichtbar).
    CollectMembers(mAncestor, mList);
    for mCandidate in mList.ToArray do
    begin
      if mCandidate.SymbolKind in [TIndexSymbolKind.Method, TIndexSymbolKind.Constructor_] then
      begin
        Result := Result + [mCandidate.AsMember(mCandidate.Depth + 1, mCandidate.IsHelper)];
      end;
    end;
  finally
    mList.Free;
  end;
end;

function TResolverCandidates.LocalOverloads(const ASymbol: TResolvedSymbol): TArray<TResolvedSymbol>;
begin
  Result := FParts.Locals.LocalOverloads(ASymbol);
end;

end.
