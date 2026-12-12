unit dpcc.Common.Lsp.CompletionCollector.Ranking;

// Grundlagen der allgemeinen Vervollständigung, ausgelagert aus dpcc.Common.Lsp.CompletionCollector: Arten der
// Einträge (CompletionItemKind), Strafpunkte der Gruppen, der bewertete Eintrag TScoredItem mit seiner Sortierung,
// der Trefferwert (MatchScore, PrefixFilter) und die Reihenfolge der fertigen Liste (Stufen in Anweisungen, passende
// zuerst, Kürzen auf die Höchstzahl, gebräuchliche Grundtypen an Typ-Stellen). Eigenständig, weil nichts davon den
// Zustand des Sammlers braucht und die übrigen Teile (erwarteter Typ, Vorfahrenkette, andere Units) es gemeinsam
// benutzen. Der Sammler führt alles unter den bisherigen Namen weiter (Alias bzw. Weiterleitung).

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  System.Generics.Defaults,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest;

const
  // CompletionItemKind
  cKindMethod = 2;
  cKindFunction = 3;
  cKindConstructor = 4;
  cKindField = 5;
  cKindVariable = 6;
  cKindClass = 7;
  cKindInterface = 8;
  cKindModule = 9;
  cKindProperty = 10;
  cKindEnum = 13;
  cKindEnumMember = 20;
  cKindConstant = 21;
  cKindStruct = 22;
  cKindKeyword = 14;
  cKindSnippet = 15;
  /// <summary>Abzüge vom Trefferwert, die die Gruppenreihenfolge festlegen: eingebunden vor
  /// Schlüsselwörtern vor Projekt-Import vor Bibliotheks-Import vor nicht verfügbaren Einträgen.</summary>
  cPenaltyKeyword = 50;
  cPenaltyProjectImport = 100;
  cPenaltyLibraryImport = 200;
  cPenaltyUnavailable = 500;
  /// <summary>"+ Unit" für TList bzw. TList&lt;T&gt;, wenn das "&lt;" dahinter nicht dazu passt (L1).</summary>
  cPenaltyArityMismatch = 30;
  /// <summary>Typen im Index (#31: Filter nach "class(", ":", "is", "as").</summary>
  cIndexTypeKinds = [TIndexSymbolKind.ClassType, TIndexSymbolKind.ObjectType, TIndexSymbolKind.RecordType,
    TIndexSymbolKind.InterfaceType, TIndexSymbolKind.HelperType, TIndexSymbolKind.EnumType,
    TIndexSymbolKind.TypeAlias];

type
  TScoredItem = record
    Item: TCompletionItem;
    Score: Integer;
    Order: Integer;
    /// <summary>Stufe der Reihenfolge in Anweisungen (TCompletionCollector.MarkLeads), kleiner zuerst; 0, wo die
    /// Regel nicht gilt. Geht vor Score.</summary>
    Lead: Integer;
  end;

  TScoredItemComparer = class(TInterfacedObject, IComparer<TScoredItem>)
  public
    function Compare(const Left, Right: TScoredItem): Integer;
  end;

  /// <summary>Reihenfolge der fertigen Liste für TCompletionCollector (TakeStage, MarkLeads): Stufen in
  /// Anweisungen, passende zuerst, Kürzen auf die Höchstzahl.</summary>
  TCompletionListOrder = record
    /// <summary>Stufe von AItem für APrefix (nicht leer) in einer Anweisung (TCompletionCollector.MarkLeads).
    /// </summary>
    class function LeadOf(const AItem: TCompletionItem; const APrefix: string): Integer; static;
    /// <summary>Passende zuerst (#417): nach Fits gruppiert, sonst in der sortierten Reihenfolge. Ein
    /// vorzuwählendes Schlüsselwort der Stelle (Lead cLeadPreselect) steht davor: Dort folgt kein Wert, sondern das
    /// Wort.</summary>
    class procedure OrderFitting(AList: TList<TScoredItem>); static;
    /// <summary>Passt nichts, entfällt die Gruppierung nach dem erwarteten Typ.</summary>
    class procedure ClearExpected(AList: TList<TScoredItem>); static;
    /// <summary>Kürzt AList auf ARoom Einträge. Nahe Einträge (lokal, Parameter, eigene Mitglieder ohne geerbte,
    /// eigene Unit) nie abschneiden: Bei Formularen mit Hunderten geerbten Mitgliedern verdrängten kurze geerbte
    /// Namen sonst die eigenen Methoden mit längerem Namen (Rückmeldung 15.10.2026). Die Reihenfolge bleibt.
    /// Look-ahead: Einträge mit dem Namen AWholeWord (ganzes Wort unter dem Cursor) bleiben immer, auch über
    /// ARoom hinaus; '' ohne.</summary>
    class procedure KeepRoom(AList: TList<TScoredItem>; ARoom: Integer; const AWholeWord: string); static;
  end;

  /// <summary>Gebräuchliche Grundtypen an Typ-Stellen: hinter dem Doppelpunkt einer Deklaration (var, Parameter,
  /// Ergebnis, Feld) und als Typargument nach "TFoo&lt;". Zuerst gilt der Treffer (genau vor Anfang vor
  /// Wortanfängen vor Teilwort vor Teilfolge, wie TDpccCompletionMatcher im Plugin), innerhalb gleich guter Treffer
  /// stehen sie vor allen übrigen Einträgen, untereinander in der Reihenfolge der Tabelle; die übrigen bleiben, wie
  /// sie waren. Nicht in der Tabelle und damit ohne Vorrang: seltene Grundtypen (ShortInt, LongWord, BOOL, Real,
  /// AnsiString …), sie rücken so nicht vor eigene Typen. Die Regel ordnet nur um: Was die Stelle ausschließt
  /// (Constraint class nach "TObjectList&lt;"), kommt nicht dazu. Jeder dieser Einträge trägt seinen Rang
  /// (CommonType, data.commonType), danach ordnet das Plugin gleich.</summary>
  TCompletionCommonTypes = class
  private const
    /// <summary>Stufen der Treffergüte (MatchTier); nicht passende zum erwarteten Typ zählen so viel tiefer.</summary>
    cTierCount = 5;
  public const
    /// <summary>Die Tabelle; ihre Reihenfolge ist der Rang. Vorn, was die meisten Deklarationen tragen (Zähler,
    /// Texte, Schalter, Gleitkomma, Sender: TObject), dann große und vorzeichenlose Ganzzahlen, Zeichen, Datum und
    /// Geld, zuletzt die seltener gebrauchten.</summary>
    cNames: array[0..17] of string = ('Integer', 'string', 'Boolean', 'Double', 'TObject', 'Int64', 'Cardinal',
      'Byte', 'Char', 'TDateTime', 'Currency', 'Single', 'Word', 'Extended', 'Variant', 'Pointer', 'NativeInt',
      'UInt64');
  public
    /// <summary>Rang von AName in cNames ab 1, ohne Groß-/Kleinschreibung; 0, wenn er nicht darin steht.</summary>
    class function RankOf(const AName: string): Integer; static;
    /// <summary>Gilt der Vorrang an der Stelle AContext? Nur an Typ-Stellen nach ":" und bei Typargumenten; nicht
    /// in Ausdrücken, nicht nach "is", "as", "class(", in Attributklammern und bei Exception-Klassen.</summary>
    class function Applies(const AContext: TCompletionContext): Boolean; static;
    /// <summary>Treffergüte von AName für APrefix, kleiner ist besser: 0 genau, 1 Anfang (auch ohne Eingabe),
    /// 2 Wortanfänge, 3 Teilwort, 4 sonst.</summary>
    class function MatchTier(const AName, APrefix: string): Integer; static;
    /// <summary>AItems umgeordnet: jeder gebräuchliche Grundtyp vor dem ersten übrigen Eintrag mit gleicher oder
    /// schlechterer Treffergüte (mit erwartetem Typ: in seiner Gruppe), untereinander nach Güte und Rang; dazu
    /// CommonType gesetzt. Die übrigen behalten ihre Reihenfolge. Ohne solchen Eintrag AItems unverändert.</summary>
    class function Order(const AItems: TArray<TCompletionItem>; const APrefix: string): TArray<TCompletionItem>;
      static;
  end;

/// <summary>CompletionItemKind des LSP zur Symbolart.</summary>
function CompletionKindOf(AKind: TIndexSymbolKind): Integer;
/// <summary>Eintrag aus dem nächsten Gültigkeitsbereich: lokal, Parameter, eigenes Mitglied (nicht geerbt)
/// oder eigene Unit; solche Einträge fallen beim Kürzen auf MaxItems nie heraus.</summary>
function IsNearItem(const AItem: TCompletionItem): Boolean;
/// <summary>Punktzahl von AName; TFuzzyMatch.cNoMatch, wenn er nicht passt.</summary>
function MatchScore(const AName, APrefix: string; AMatching: TCompletionMatching): Integer;
/// <summary>Vorfilter des Resolvers (#616): nur Namen, die zu APrefix passen. GetEnumerator bleibt, weil die
/// Postfix-Vorlagen daran erkennen, ob der Typ aufzählbar ist; Add verwirft ihn ohne Treffer wieder.</summary>
function PrefixFilter(const APrefix: string; AMatching: TCompletionMatching): TCandidateNameFilter;

implementation

uses
  System.SysUtils,
  System.Math,
  System.StrUtils,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Text.Fuzzy;

const
  // Kürzel über Wortanfänge (#882): zwischen Anfang (TFuzzyMatch, ab etwa 3000) und Teilwort (höchstens
  // 2499 mit Wortanfang-Zuschlag), wie im Plugin (TDpccCompletionMatcher: Anfang vor Kürzel vor Teilwort).
  cWordStartsScore = 2600;

function CompletionKindOf(AKind: TIndexSymbolKind): Integer;
begin
  case AKind of
    TIndexSymbolKind.ClassType, TIndexSymbolKind.ObjectType, TIndexSymbolKind.HelperType, TIndexSymbolKind.TypeAlias:
      Result := cKindClass;
    TIndexSymbolKind.RecordType:
      Result := cKindStruct;
    TIndexSymbolKind.InterfaceType:
      Result := cKindInterface;
    TIndexSymbolKind.EnumType:
      Result := cKindEnum;
    TIndexSymbolKind.EnumMember:
      Result := cKindEnumMember;
    TIndexSymbolKind.Constant:
      Result := cKindConstant;
    TIndexSymbolKind.Field:
      Result := cKindField;
    TIndexSymbolKind.Property_:
      Result := cKindProperty;
    TIndexSymbolKind.Method:
      Result := cKindMethod;
    TIndexSymbolKind.Constructor_:
      Result := cKindConstructor;
    TIndexSymbolKind.Routine:
      Result := cKindFunction;
  else
    Result := cKindVariable;
  end;
end;

function IsNearItem(const AItem: TCompletionItem): Boolean;
begin
  Result := (AItem.Scope in [1, 2, 4]) or ((AItem.Scope = 3) and (AItem.Depth = 0));
end;

function TScoredItemComparer.Compare(const Left, Right: TScoredItem): Integer;
begin
  // Stufe in Anweisungen (Lead) zuerst, dann höhere Punktzahl, sonst Reihenfolge der Gültigkeitsbereiche.
  if Left.Lead <> Right.Lead then
  begin
    Result := Left.Lead - Right.Lead;
  end
  else if Left.Score <> Right.Score then
  begin
    Result := Right.Score - Left.Score;
  end
  else
  begin
    Result := Left.Order - Right.Order;
  end;
end;

function MatchScore(const AName, APrefix: string; AMatching: TCompletionMatching): Integer;
begin
  if APrefix = '' then
  begin
    Exit(0);
  end;
  if AMatching = TCompletionMatching.Prefix then
  begin
    if AName.StartsWith(APrefix, True) then
    begin
      Exit(0);
    end;
    Exit(TFuzzyMatch.cNoMatch);
  end;
  Result := TFuzzyMatch.CompletionScore(AName, APrefix);
  // Kürzel ("bs" → btnSave) vor Teilwort und Teilfolge (#882): Sonst fielen sie beim Kürzen auf MaxItems
  // hinter bloße Teilwörter zurück und erschienen erst mit passendem Anfang.
  if (Result <> TFuzzyMatch.cNoMatch) and not AName.StartsWith(APrefix, True) and
    TTextFuzzy.MatchesWordStarts(APrefix, AName) then
  begin
    Result := cWordStartsScore - Min(Length(AName) - Length(APrefix), 99);
  end;
end;

function PrefixFilter(const APrefix: string; AMatching: TCompletionMatching): TCandidateNameFilter;
begin
  Result :=
    function(const AName: string): Boolean
    begin
      Result := (MatchScore(AName, APrefix, AMatching) <> TFuzzyMatch.cNoMatch) or SameText(AName, 'GetEnumerator');
    end;
end;

{ TCompletionListOrder }

const
  // Stufen der Reihenfolge in Anweisungen (TScoredItem.Lead, MarkLeads); 0 = Regel gilt nicht.
  cLeadPreselect = 1;
  cLeadExact = 2;
  cLeadOwnStart = 3;
  cLeadOtherStart = 4;
  cLeadKeyword = 5;
  cLeadOwnStartOtherCase = 6;
  cLeadOtherStartOtherCase = 7;
  cLeadRest = 8;

class procedure TCompletionListOrder.OrderFitting(AList: TList<TScoredItem>);
var
  mIndex, mGroup: Integer;
  mScored: TScoredItem;
begin
  for mIndex := 0 to AList.Count - 1 do
  begin
    mScored := AList[mIndex];
    if mScored.Lead = cLeadPreselect then
    begin
      mGroup := 0;
    end
    else if mScored.Item.Fits then
    begin
      mGroup := 1;
    end
    else
    begin
      mGroup := 2;
    end;
    mScored.Order := mIndex + mGroup * AList.Count;
    AList[mIndex] := mScored;
  end;
  AList.Sort(TComparer<TScoredItem>.Construct(
    function(const ALeft, ARight: TScoredItem): Integer
    begin
      Result := ALeft.Order - ARight.Order;
    end));
end;

class procedure TCompletionListOrder.ClearExpected(AList: TList<TScoredItem>);
var
  mIndex: Integer;
  mScored: TScoredItem;
begin
  for mIndex := 0 to AList.Count - 1 do
  begin
    mScored := AList[mIndex];
    mScored.Item.Expected := '';
    AList[mIndex] := mScored;
  end;
end;

/// <summary>Look-ahead: Name von AItem ist das ganze Wort unter dem Cursor (AWholeWord, nicht leer).</summary>
function IsWholeWord(const AItem: TCompletionItem; const AWholeWord: string): Boolean;
begin
  Result := (AWholeWord <> '') and SameText(AItem.Name, AWholeWord);
end;

class procedure TCompletionListOrder.KeepRoom(AList: TList<TScoredItem>; ARoom: Integer;
  const AWholeWord: string);
var
  mNear, mOthersLeft, mKept, mWhole, mIndex: Integer;
  mScored: TScoredItem;
begin
  mNear := 0;
  for mIndex := 0 to AList.Count - 1 do
  begin
    if IsNearItem(AList[mIndex].Item) and not IsWholeWord(AList[mIndex].Item, AWholeWord) then
    begin
      Inc(mNear);
    end;
  end;
  mOthersLeft := Max(0, ARoom - mNear);
  mKept := 0;
  mWhole := 0;
  for mIndex := 0 to AList.Count - 1 do
  begin
    mScored := AList[mIndex];
    if IsWholeWord(mScored.Item, AWholeWord) then
    begin
      // Zählt nicht gegen ARoom.
      Inc(mWhole);
    end
    else if IsNearItem(mScored.Item) then
    begin
      if mKept - mWhole >= ARoom then
      begin
        Continue;
      end;
    end
    else if mOthersLeft > 0 then
    begin
      Dec(mOthersLeft);
    end
    else
    begin
      Continue;
    end;
    AList[mKept] := mScored;
    Inc(mKept);
  end;
  AList.Count := mKept;
end;

class function TCompletionListOrder.LeadOf(const AItem: TCompletionItem; const APrefix: string): Integer;
var
  mName: string;
  mSameCase, mOwn: Boolean;
begin
  if AItem.Preselect then
  begin
    Exit(cLeadPreselect);
  end;
  // Eine Umwandlung (#490) zählt wie ihr Original, vor dem sie steht.
  mName := AItem.Name;
  if AItem.Conversion <> '' then
  begin
    mName := AItem.ConvertFrom;
  end
  else if (AItem.AdditionalEdits <> nil) or AItem.Unavailable then
  begin
    Exit(cLeadRest);
  end;
  if not mName.StartsWith(APrefix, True) then
  begin
    Exit(cLeadRest);
  end;
  if SameText(mName, APrefix) then
  begin
    Exit(cLeadExact);
  end;
  // Bei einem Buchstaben entscheidet die Schreibweise nicht: "t" bringt Tag weiter vor test.
  mSameCase := (Length(APrefix) < 2) or mName.StartsWith(APrefix);
  mOwn := False;
  if AItem.Kind = cKindKeyword then
  begin
    if (Length(APrefix) >= 2) and mSameCase then
    begin
      Exit(cLeadKeyword);
    end;
  end
  else
  begin
    mOwn := AItem.Scope in [1, 2, 3, 4, 6];
  end;
  if mSameCase and mOwn then
  begin
    Result := cLeadOwnStart;
  end
  else if mSameCase then
  begin
    Result := cLeadOtherStart;
  end
  else if mOwn then
  begin
    Result := cLeadOwnStartOtherCase;
  end
  else
  begin
    Result := cLeadOtherStartOtherCase;
  end;
end;

{ TCompletionCommonTypes }

type
  /// <summary>Gebräuchlicher Grundtyp in der Liste für TCompletionCommonTypes.Order: Stelle, Güte und Rang.
  /// </summary>
  TCommonTypeEntry = record
    Index: Integer;
    Tier: Integer;
    Rank: Integer;
  end;

class function TCompletionCommonTypes.RankOf(const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := Low(cNames) to High(cNames) do
  begin
    if SameText(AName, cNames[mIndex]) then
    begin
      Exit(mIndex + 1);
    end;
  end;
  Result := 0;
end;

class function TCompletionCommonTypes.Applies(const AContext: TCompletionContext): Boolean;
begin
  // TypeKeywords gilt nur nach ":" einer Typ-Stelle; "on E: " ist eine Stelle für Exception-Klassen.
  Result := (AContext.Kind = TCompletionContextKind.Scope) and (AContext.Filter = TCompletionFilter.Types) and
    not AContext.Attribute and not AContext.Exceptions and (AContext.Generic or AContext.TypeKeywords);
end;

class function TCompletionCommonTypes.MatchTier(const AName, APrefix: string): Integer;
begin
  if SameText(AName, APrefix) then
  begin
    Result := 0;
  end
  else if AName.StartsWith(APrefix, True) then
  begin
    Result := 1;
  end
  else if TTextFuzzy.MatchesWordStarts(APrefix, AName) then
  begin
    Result := 2;
  end
  else if ContainsText(AName, APrefix) then
  begin
    Result := 3;
  end
  else
  begin
    Result := 4;
  end;
end;

class function TCompletionCommonTypes.Order(const AItems: TArray<TCompletionItem>;
  const APrefix: string): TArray<TCompletionItem>;
var
  mAnyFits: Boolean;
  mTiers, mRanks: TArray<Integer>;
  mCommon: TList<TCommonTypeEntry>;
  mEntry: TCommonTypeEntry;
  mOrdered: TArray<TCompletionItem>;
  mIndex, mNext, mCount: Integer;
begin
  Result := AItems;
  mAnyFits := False;
  for mIndex := 0 to High(AItems) do
  begin
    mAnyFits := mAnyFits or AItems[mIndex].Fits;
  end;
  SetLength(mTiers, Length(AItems));
  SetLength(mRanks, Length(AItems));
  mCommon := TList<TCommonTypeEntry>.Create;
  try
    for mIndex := 0 to High(AItems) do
    begin
      // Passende zum erwarteten Typ (#417) bleiben als Gruppe vorn: Die übrigen zählen um alle Stufen tiefer.
      mTiers[mIndex] := MatchTier(AItems[mIndex].Name, APrefix) +
        IfThen(mAnyFits and not AItems[mIndex].Fits, cTierCount, 0);
      mRanks[mIndex] := RankOf(AItems[mIndex].Name);
      if mRanks[mIndex] > 0 then
      begin
        mEntry.Index := mIndex;
        mEntry.Tier := mTiers[mIndex];
        mEntry.Rank := mRanks[mIndex];
        mCommon.Add(mEntry);
      end;
    end;
    if mCommon.Count = 0 then
    begin
      Exit;
    end;
    mCommon.Sort(TComparer<TCommonTypeEntry>.Construct(
      function(const ALeft, ARight: TCommonTypeEntry): Integer
      begin
        Result := ALeft.Tier - ARight.Tier;
        if Result = 0 then
        begin
          Result := ALeft.Rank - ARight.Rank;
        end;
        if Result = 0 then
        begin
          Result := ALeft.Index - ARight.Index;
        end;
      end));
    // Die übrigen in ihrer Reihenfolge; vor jeden die Grundtypen, deren Güte mindestens so gut ist wie seine.
    SetLength(mOrdered, Length(AItems));
    mCount := 0;
    mNext := 0;
    for mIndex := 0 to High(AItems) do
    begin
      if mRanks[mIndex] > 0 then
      begin
        Continue;
      end;
      while (mNext < mCommon.Count) and (mCommon[mNext].Tier <= mTiers[mIndex]) do
      begin
        mOrdered[mCount] := AItems[mCommon[mNext].Index];
        mOrdered[mCount].CommonType := mCommon[mNext].Rank;
        Inc(mCount);
        Inc(mNext);
      end;
      mOrdered[mCount] := AItems[mIndex];
      Inc(mCount);
    end;
    while mNext < mCommon.Count do
    begin
      mOrdered[mCount] := AItems[mCommon[mNext].Index];
      mOrdered[mCount].CommonType := mCommon[mNext].Rank;
      Inc(mCount);
      Inc(mNext);
    end;
    Result := mOrdered;
  finally
    mCommon.Free;
  end;
end;

end.
