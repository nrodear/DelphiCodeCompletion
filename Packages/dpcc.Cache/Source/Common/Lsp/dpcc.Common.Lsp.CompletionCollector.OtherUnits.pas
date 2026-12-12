unit dpcc.Common.Lsp.CompletionCollector.OtherUnits;

// Vorschläge aus anderen Units für die allgemeine Vervollständigung, ausgelagert aus
// dpcc.Common.Lsp.CompletionCollector: Symbole nicht eingebundener Units mit uses-Eintrag (#180, über den
// Namensindex #617, Rangfolge vor der Kappung S1), Typen aus den Packages der IDE, gleichnamige Bezeichner anderer
// Units (#475) und Mitglieder von Helpern aus nicht eingebundenen Units (#456). Eigenständig, weil diese Suche über
// Katalog und uses-Abschnitte nur Anfrage, Stelle, Vorfilter, Liste und das Hinzufügen des Sammlers braucht: Das
// bekommt TCompletionOtherUnits je Aufruf vom Sammler, der die Methoden unter den bisherigen Namen weiterführt.

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector.Ranking,
  dpcc.Common.Lsp.CompletionCollector.Ancestry;

type
  /// <summary>Vorfilter für Kandidaten und Symbole aus anderen Units (#465: nur Attributklassen).</summary>
  TCompletionAdmitFunc = reference to function(const ASymbol: TResolvedSymbol): Boolean;

  /// <summary>Neuer Eintrag wie TCompletionCollector.Add: AName mit Detail, Art, Strafpunkten, Symbol und weiteren
  /// Änderungen beim Annehmen (uses-Eintrag); False, wenn AName nicht zum Getippten passt.</summary>
  TCompletionAddFunc = reference to function(const AName, ADetail: string; AKind, APenalty: Integer;
    const ASymbol: TResolvedSymbol; const AEdits: TArray<TRuleEdit>): Boolean;

  /// <summary>Vorschläge aus anderen Units für TCompletionCollector. Eine Instanz je Aufruf: Liste, gesendete Namen,
  /// Vorfilter und Add gehören dem Sammler, die Vorfahrenkette holt er erst auf Nachfrage (AAncestryOf). Ob die
  /// Höchstzahl der Importe griff, steht danach in ImportsCapped.</summary>
  TCompletionOtherUnits = class
  private
    // Nicht besessen.
    FRequest: TCompletionRequest;
    FContext: TCompletionContext;
    // Ausschlussliste (T6) der Anfrage.
    FExclude: TCompletionExclusion;
    FAdmit: TCompletionAdmitFunc;
    FAncestryOf: TFunc<TCompletionAncestry>;
    // Liste und schon gesendete Namen des Sammlers.
    FList: TList<TScoredItem>;
    FSentNames: TDictionary<string, Boolean>;
    FImportCap: Integer;
    FAdd: TCompletionAddFunc;
    FImportsCapped: Boolean;
    function Add(const AName, ADetail: string; AKind: Integer; const ASymbol: TResolvedSymbol): Boolean; overload;
    function Add(const AName, ADetail: string; AKind, APenalty: Integer; const ASymbol: TResolvedSymbol;
      const AEdits: TArray<TRuleEdit>): Boolean; overload;
    /// <summary>Vorfahrenkette des Sammlers passend zum Vorfilter; nil an anderen Stellen.</summary>
    function Ancestry: TCompletionAncestry;
    /// <summary>Höchstzahl der Vorschläge aus nicht eingebundenen Units (TCompletionCollector.ImportCap).</summary>
    property ImportCap: Integer read FImportCap;
  public
    /// <summary>Zustand des Sammlers ARequest bis AImportCap; AAdd fügt wie TCompletionCollector.Add hinzu.</summary>
    constructor Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
      const AExclude: TCompletionExclusion; const AAdmit: TCompletionAdmitFunc;
      const AAncestryOf: TFunc<TCompletionAncestry>; AList: TList<TScoredItem>;
      ASentNames: TDictionary<string, Boolean>; AImportCap: Integer; const AAdd: TCompletionAddFunc);
    /// <summary>Namen der Liste AList und der schon gesendeten Einträge ASentNames, groß geschrieben. Der Aufrufer
    /// gibt frei.</summary>
    class function KnownNames(AList: TList<TScoredItem>;
      ASentNames: TDictionary<string, Boolean>): TDictionary<string, Boolean>; static;
    /// <summary>Passt die Symbolart AKind zum Filter der Stelle AContext (an Typpositionen nur Typen)?</summary>
    class function KindAllowed(const AContext: TCompletionContext; AKind: TIndexSymbolKind): Boolean; static;
    /// <summary>Symbole aus nicht eingebundenen Units (#180) mit uses-Eintrag; Projekt-Units vor Bibliotheken.
    /// </summary>
    procedure AddFromOtherUnits; overload;
    /// <summary>Nur die Symbole namens ANames aus nicht eingebundenen Units (#465: bekannte Attributklassen schon
    /// nach "[" ohne Eingabe); der Name muss zum getippten Anfang passen.</summary>
    procedure AddFromOtherUnits(const ANames: TArray<string>); overload;
    /// <summary>Typen aus den Packages der IDE (TCompletionRequest.IdeTypes), die weder die Liste noch der Index
    /// bringt: aus eingebundenen Units ohne Quelltext direkt, sonst mit uses-Eintrag wie Bibliotheks-Importe.
    /// Mit Vorfilter (SetAdmit) nach raise und in Attributklammern nur Klassen, deren Vorfahr (Parent) zur Wurzel
    /// führt (L3, TCompletionAncestry); bei anderen Vorfiltern keine.</summary>
    procedure AddIdeTypes;
    /// <summary>Gleichnamige Bezeichner aus anderen Units (#475): je Eintrag aus einer eingebundenen Unit, dessen
    /// Name weitere Units deklarieren, diese Varianten direkt dahinter; der Eintrag selbst trägt „aktiv“.
    /// Nach den Units aus uses aufrufen, vor dem Senden ihrer Stufe.</summary>
    procedure AddSameNameVariants;
    /// <summary>Mitglieder von Helpern für ATypes (Typ und Vorfahren, nächster zuerst) aus nicht eingebundenen
    /// Units (#456) mit uses-Eintrag, hinter den übrigen Mitgliedern.</summary>
    procedure AddHelpersFromOtherUnits(const ATypes: TArray<TResolvedSymbol>);
    property ImportsCapped: Boolean read FImportsCapped;
  end;

implementation

uses
  System.Generics.Defaults,
  System.StrUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Index.NameIndex,
  dpcc.Common.Lsp.IdeTypes,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionSameNames,
  dpcc.Text.Fuzzy,
  dpcc.Common.Localization.Texts;

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TCompletionCollectorText = (AddToUses, InImplementationUses);

const
  cTexts: array[TCompletionCollectorText] of TDpccText = (
    (De: ' (uses ergänzen)'; En: ' (add to uses)'),
    (De: ' (steht im implementation-uses)'; En: ' (in implementation uses)'));

type
  /// <summary>Suche nach Symbolen nicht eingebundener Units (#180) über den Namensindex (#617). Seit
  /// Speicher-Optimierung Phase 3 über den Katalog: auch Units, deren volle Symbole nicht im Speicher sind.</summary>
  TImportScan = record
    Collector: TCompletionOtherUnits;
    Names: TImportNameIndex;
    QueryMask: UInt64;
    Used: TArray<string>;
    Own: string;
    // Je Unit: 0 = noch nicht geprüft, 1 = überspringen (eigene, schon eingebunden oder ausgeschlossen, T6),
    // 2 = vorschlagen.
    UnitState: TArray<Byte>;
    Known: TDictionary<string, Boolean>;
    // nil = alle Namen, sonst nur diese (Großbuchstaben).
    Wanted: TDictionary<string, Boolean>;
    // Hinter dem Wort folgt "<" (L1): generische Typen trotz gleichnamigem Eintrag (TList aus System.Classes).
    GenericFollows: Boolean;
    // Schon vorgeschlagen (ImportKey) → Position in der Liste. Der Katalog führt jede Überladung als eigenes Symbol,
    // und dieselbe Unit kann mehrfach darin stehen (gleichnamige Datei in zwei Projekten der Gruppe, Ersatz-Unit
    // der IDE neben der echten, TIdeIndex): ohne Abgleich kam derselbe Vorschlag mehrfach.
    Added: TDictionary<string, Integer>;
    /// <summary>Kann AEntry passen (Zeichenmaske) und gehört er zu einer Unit, die nicht eingebunden ist?
    /// </summary>
    function Candidate(const AEntry: TImportNameEntry): Boolean;
    /// <summary>Kommt ASymbol aus AUnitName in Frage (gewünscht, neu, Art, nicht ausgeschlossen, Treffer)? AScore ist
    /// dann seine Punktzahl. Den Filter von SetAdmit prüft erst SymbolAdmitted, nach der Rangfolge (S1).</summary>
    function Fits(const AUnitName: string; const ASymbol: TCatalogSymbol; out AScore: Integer): Boolean;
  end;

  /// <summary>Treffer aus einer nicht eingebundenen Unit vor der Kappung auf cCompletionMaxImportItems (S1).
  /// </summary>
  TImportHit = record
    /// <summary>Position in TImportNameIndex.Entries.</summary>
    Entry: Integer;
    /// <summary>0 = Name beginnt mit dem Getippten, 1 = Wortanfänge, 2 = schwächer (Teilwort, Teilfolge).</summary>
    Rank: Integer;
    Library_: Boolean;
    Score: Integer;
  end;

{ TCompletionOtherUnits }

constructor TCompletionOtherUnits.Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  const AExclude: TCompletionExclusion; const AAdmit: TCompletionAdmitFunc;
  const AAncestryOf: TFunc<TCompletionAncestry>; AList: TList<TScoredItem>;
  ASentNames: TDictionary<string, Boolean>; AImportCap: Integer; const AAdd: TCompletionAddFunc);
begin
  inherited Create;
  FRequest := ARequest;
  FContext := AContext;
  FExclude := AExclude;
  FAdmit := AAdmit;
  FAncestryOf := AAncestryOf;
  FList := AList;
  FSentNames := ASentNames;
  FImportCap := AImportCap;
  FAdd := AAdd;
end;

function TCompletionOtherUnits.Add(const AName, ADetail: string; AKind: Integer;
  const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := FAdd(AName, ADetail, AKind, 0, ASymbol, nil);
end;

function TCompletionOtherUnits.Add(const AName, ADetail: string; AKind, APenalty: Integer;
  const ASymbol: TResolvedSymbol; const AEdits: TArray<TRuleEdit>): Boolean;
begin
  Result := FAdd(AName, ADetail, AKind, APenalty, ASymbol, AEdits);
end;

function TCompletionOtherUnits.Ancestry: TCompletionAncestry;
begin
  Result := FAncestryOf();
end;

class function TCompletionOtherUnits.KnownNames(AList: TList<TScoredItem>;
  ASentNames: TDictionary<string, Boolean>): TDictionary<string, Boolean>;
var
  mExisting: TScoredItem;
  mName: string;
begin
  Result := TDictionary<string, Boolean>.Create;
  for mExisting in AList do
  begin
    Result.AddOrSetValue(UpperCase(mExisting.Item.Name), True);
  end;
  for mName in ASentNames.Keys do
  begin
    Result.AddOrSetValue(mName, True);
  end;
end;

class function TCompletionOtherUnits.KindAllowed(const AContext: TCompletionContext;
  AKind: TIndexSymbolKind): Boolean;
begin
  Result := (AContext.Filter <> TCompletionFilter.Types) or (AKind in cIndexTypeKinds);
end;

/// <summary>Passt ASymbol aus AUnitInfo zum Getippten, und lässt der Filter von SetAdmit es zu? Bei raise und
/// Attributen entscheidet die Vorfahrenkette im Katalog (L3, TCompletionAncestry): Die Namensauflösung lud dafür
/// früher jede verdrängte Unit eines Kandidaten und seiner Vorfahren nach. Andere Filter bekommen das Symbol aus dem
/// Katalog samt Vorfahren.</summary>
function SymbolAdmitted(ACollector: TCompletionOtherUnits; const AUnitInfo: TCatalogUnit;
  const ASymbol: TCatalogSymbol): Boolean;
var
  mAncestry: TCompletionAncestry;
begin
  if MatchScore(ASymbol.Name, ACollector.FContext.Prefix, ACollector.FRequest.Matching) = TFuzzyMatch.cNoMatch then
  begin
    Exit(False);
  end;
  if not Assigned(ACollector.FAdmit) then
  begin
    Exit(True);
  end;
  mAncestry := ACollector.Ancestry;
  if mAncestry <> nil then
  begin
    Exit(mAncestry.AdmitsCatalog(ASymbol));
  end;
  Result := ACollector.FAdmit(TResolvedSymbol.FromIndex(AUnitInfo.Header, ASymbol.ToSymbol));
end;

function TImportScan.Candidate(const AEntry: TImportNameEntry): Boolean;
var
  mUnitName: string;
begin
  if not TImportNameIndex.MayMatch(AEntry.Mask, QueryMask) then
  begin
    Exit(False);
  end;
  if UnitState[AEntry.UnitPos] = 0 then
  begin
    mUnitName := Names.Units[AEntry.UnitPos].UnitName;
    UnitState[AEntry.UnitPos] := 2;
    // Ausschlussliste (T6): je Unit einmal geprüft, nicht je Symbol.
    if SameText(mUnitName, Own) or TUsesClauses.IsUsed(Used, mUnitName, Collector.FRequest.Resolver.Namespaces) or
      Collector.FExclude.ExcludesUnit(mUnitName) then
    begin
      UnitState[AEntry.UnitPos] := 1;
    end;
  end;
  Result := UnitState[AEntry.UnitPos] = 2;
end;

function TImportScan.Fits(const AUnitName: string; const ASymbol: TCatalogSymbol; out AScore: Integer): Boolean;
var
  mName: string;
begin
  AScore := TFuzzyMatch.cNoMatch;
  mName := UpperCase(ASymbol.Name);
  Result := ((Wanted = nil) or Wanted.ContainsKey(mName)) and
    (not Known.ContainsKey(mName) or (GenericFollows and (ASymbol.Arity > 0))) and
    TCompletionOtherUnits.KindAllowed(Collector.FContext, ASymbol.Kind);
  // Ausgeschlossenes Symbol (T6) zählt nicht zur Höchstzahl; seine Unit ist nicht eingebunden (Candidate).
  if Result and Collector.FExclude.ExcludesSymbol(AUnitName, ASymbol.Name) then
  begin
    Result := False;
  end;
  if Result then
  begin
    AScore := MatchScore(ASymbol.Name, Collector.FContext.Prefix, Collector.FRequest.Matching);
    Result := AScore <> TFuzzyMatch.cNoMatch;
  end;
end;

/// <summary>Rang eines Treffers für die Auswahl aus nicht eingebundenen Units (S1): 0 = AName beginnt mit APrefix
/// (ohne Groß-/Kleinschreibung), 1 = Wortanfänge ("bs" → btnSave), 2 = schwächer. Ohne Eingabe alle 0.</summary>
function ImportRank(const AName, APrefix: string): Integer;
begin
  if (APrefix = '') or AName.StartsWith(APrefix, True) then
  begin
    Exit(0);
  end;
  if TTextFuzzy.MatchesWordStarts(APrefix, AName) then
  begin
    Exit(1);
  end;
  Result := 2;
end;

/// <summary>Reihenfolge der Import-Treffer vor der Kappung (S1): Rang, dann Projekt vor Bibliothek (#492), dann
/// Punktzahl, sonst wie im Namensindex.</summary>
function CompareImportHits(const A, B: TImportHit): Integer;
begin
  Result := A.Rank - B.Rank;
  if Result = 0 then
  begin
    Result := Ord(A.Library_) - Ord(B.Library_);
  end;
  if Result = 0 then
  begin
    Result := B.Score - A.Score;
  end;
  if Result = 0 then
  begin
    Result := A.Entry - B.Entry;
  end;
end;

/// <summary>Abzug für Symbole aus AUnitInfo: eingebundenes zuerst, dann Projekt-Units, dann RTL/VCL und andere
/// Bibliotheken.</summary>
function ImportPenalty(ALibrary: Boolean): Integer;
begin
  Result := cPenaltyProjectImport;
  if ALibrary then
  begin
    Result := cPenaltyLibraryImport;
  end;
end;

/// <summary>Folgt im Quelltext hinter dem Wort an der Stelle der Anfrage ein "&lt;" (TList&lt;…)? Dann ist der
/// generische Typ gemeint (L1).</summary>
function GenericFollows(ACollector: TCompletionOtherUnits): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mIndex: Integer;
begin
  Result := False;
  if ACollector.FRequest.Tree = nil then
  begin
    Exit;
  end;
  mTokens := ACollector.FRequest.Tree.Tokens;
  for mIndex := 0 to High(mTokens) do
  begin
    if mTokens[mIndex].Offset + Length(mTokens[mIndex].Text) <= ACollector.FContext.Offset then
    begin
      Continue;
    end;
    // Das Wort an der Stelle selbst überspringen, dann das nächste Zeichen außer Kommentaren.
    if (mTokens[mIndex].Kind = TPascalTokenKind.Identifier) and (mTokens[mIndex].Offset <= ACollector.FContext.Offset)
      then
    begin
      Continue;
    end;
    if mTokens[mIndex].Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive] then
    begin
      Continue;
    end;
    Exit(mTokens[mIndex].IsSymbol('<'));
  end;
end;

/// <summary>Typparameter als Platzhalter für die Anzeige: 1 → "&lt;T&gt;", 2 → "&lt;T1, T2&gt;".</summary>
function ArityText(AArity: Integer): string;
var
  mIndex: Integer;
begin
  if AArity = 1 then
  begin
    Exit('<T>');
  end;
  Result := '';
  for mIndex := 1 to AArity do
  begin
    if Result <> '' then
    begin
      Result := Result + ', ';
    end;
    Result := Result + 'T' + IntToStr(mIndex);
  end;
  Result := '<' + Result + '>';
end;

/// <summary>uses-Änderungen für AUnitName an der Stelle des Collectors (#180) und das Detail dazu ("Unit (uses
/// ergänzen)"); False ohne Stelle für den Eintrag. S5: Steht die Unit nur im uses des implementation-Teils und wird
/// im interface-Teil getippt, gilt sie dort nicht: Sie kommt ins uses des interface-Teils und fällt aus dem des
/// implementation-Teils heraus (eine Unit in beiden übersetzt nicht). Ist das Streichen nicht sicher (Liste mit
/// Direktiven oder //-Kommentaren), bleibt es bei der Ergänzung, und das Detail sagt "steht im
/// implementation-uses".</summary>
function UsesEditsFor(ACollector: TCompletionOtherUnits; const AUnitName: string; out AEdits: TArray<TRuleEdit>;
  out ADetail: string): Boolean;
var
  mAdd, mRemove: TRuleEdit;
begin
  AEdits := nil;
  ADetail := AUnitName + cTexts[TCompletionCollectorText.AddToUses].Text;
  // Fest #13#10 wie bisher (eigener Befund: uses-Eintrag in LF-Dateien, siehe CHANGELOG).
  Result := TUsesClauses.AddUnit(ACollector.FRequest.Tree.Tokens, ACollector.FContext.Offset, AUnitName, #13#10,
    mAdd);
  if not Result then
  begin
    Exit;
  end;
  AEdits := [mAdd];
  case TUsesClauses.RemoveFromImplementation(ACollector.FRequest.Tree.Tokens, ACollector.FContext.Offset, AUnitName,
    ACollector.FRequest.Resolver.Namespaces, mRemove) of
    TUsesRemoval.Removed:
      AEdits := AEdits + [mRemove];
    TUsesRemoval.Kept:
      ADetail := AUnitName + cTexts[TCompletionCollectorText.InImplementationUses].Text;
  end;
end;

/// <summary>Eintrag für ASymbol aus AUnitInfo mit den uses-Änderungen AEdits und dem Detail ADetail (UsesEditsFor);
/// False, wenn er nicht passt.</summary>
function AddImport(ACollector: TCompletionOtherUnits; const AUnitInfo: TCatalogUnit; const ASymbol: TCatalogSymbol;
  const AEdits: TArray<TRuleEdit>; const ADetail: string; AGenericFollows: Boolean): Boolean;
var
  mMember: TResolvedSymbol;
  mScored: TScoredItem;
begin
  // Merkmale und Quelle aus dem Indexsymbol (sonst fehlten z. B. die Klammern bei ShowMessage aus
  // Vcl.Dialogs).
  mMember := Default(TResolvedSymbol);
  mMember.Name := ASymbol.Name;
  mMember.MinArgs := ASymbol.MinArgs;
  mMember.MaxArgs := ASymbol.MaxArgs;
  mMember.FileName := AUnitInfo.FileName;
  mMember.SelectionRange.StartPos := ASymbol.Start;
  // Gleichnamige Symbole verschiedener Units bleiben alle wählbar.
  Result := ACollector.Add(ASymbol.Name, ADetail, CompletionKindOf(ASymbol.Kind), ImportPenalty(AUnitInfo.Library_),
    mMember, AEdits);
  if not Result or (ACollector.FList.Count = 0) then
  begin
    Exit;
  end;
  // Generik-Arität (L1): TList<T> zeigt die Typparameter und fügt nur den Namen ein; steht hinter dem Wort ein "<",
  // kommen die generischen Typen zuerst, sonst die übrigen (TList aus System.Classes vor TList<T>).
  mScored := ACollector.FList[ACollector.FList.Count - 1];
  if ASymbol.Arity > 0 then
  begin
    mScored.Item.Name := ASymbol.Name + ArityText(ASymbol.Arity);
    mScored.Item.InsertText := TPascalLexer.SourceName(ASymbol.Name);
    if mScored.Item.FilterText = '' then
    begin
      mScored.Item.FilterText := ASymbol.Name;
    end;
  end;
  if (ASymbol.Arity > 0) <> AGenericFollows then
  begin
    Dec(mScored.Score, cPenaltyArityMismatch);
  end;
  ACollector.FList[ACollector.FList.Count - 1] := mScored;
end;

/// <summary>Schlüssel eines Import-Vorschlags: Unit, Name und Generik-Arität (TList und TList&lt;T&gt; bleiben
/// beide), groß geschrieben.</summary>
function ImportKey(const AUnitName: string; const ASymbol: TCatalogSymbol): string;
begin
  Result := UpperCase(AUnitName + '.' + ASymbol.Name) + '/' + IntToStr(ASymbol.Arity);
end;

/// <summary>Weitere Überladung bzw. zweite Datei desselben Vorschlags (Position APosition): kein neuer Eintrag;
/// hat sie Parameter, setzt das Plugin beim Übernehmen Klammern (#430).</summary>
procedure MergeImport(ACollector: TCompletionOtherUnits; APosition: Integer; const ASymbol: TCatalogSymbol);
var
  mScored: TScoredItem;
begin
  if (ASymbol.MaxArgs <= 0) or (APosition < 0) or (APosition >= ACollector.FList.Count) then
  begin
    Exit;
  end;
  mScored := ACollector.FList[APosition];
  if not mScored.Item.HasParameters then
  begin
    mScored.Item.HasParameters := True;
    ACollector.FList[APosition] := mScored;
  end;
end;

/// <summary>Wie AddFromOtherUnits; AWanted = nil heißt alle Namen, sonst nur diese (Großbuchstaben).</summary>
procedure AddImports(ACollector: TCompletionOtherUnits; AWanted: TDictionary<string, Boolean>);
var
  mScan: TImportScan;
  mEntry: TImportNameEntry;
  mUnitInfo: TCatalogUnit;
  mSymbol: TCatalogSymbol;
  mEdits: TArray<TRuleEdit>;
  mAdded, mPosition, mEntryPos, mScore, mCount: Integer;
  mGenericFollows: Boolean;
  mKey, mDetail: string;
  mHits: TArray<TImportHit>;
  mHit, mLast: TImportHit;
begin
  mScan := Default(TImportScan);
  mScan.Collector := ACollector;
  mScan.Wanted := AWanted;
  mScan.Known := TCompletionOtherUnits.KnownNames(ACollector.FList, ACollector.FSentNames);
  mScan.Added := TDictionary<string, Integer>.Create;
  try
    // S5: im interface-Teil nur dessen uses; eine Unit nur aus dem implementation-uses gilt dort nicht.
    mScan.Used := TUsesClauses.UsedUnitsAt(ACollector.FRequest.Tree.Tokens, ACollector.FContext.Offset);
    mScan.Own := TUsesClauses.OwnName(ACollector.FRequest.Tree.Tokens);
    // Projekt-Units vor der Bibliothek: Sonst füllen RTL/VCL die Höchstzahl, bevor eine
    // gerade getippte Klasse aus dem eigenen Projekt drankommt (#492). Der Namensindex (#617)
    // ist schon so sortiert und enthält nur importierbare Symbole; die Zeichenmaske spart den
    // unscharfen Vergleich für fast alle Namen.
    mScan.Names := TImportNames.Current(ACollector.FRequest.Index);
    mScan.QueryMask := TImportNameIndex.MaskOf(ACollector.FContext.Prefix);
    SetLength(mScan.UnitState, Length(mScan.Names.Units));
    mAdded := 0;
    mGenericFollows := GenericFollows(ACollector);
    mScan.GenericFollows := mGenericFollows;
    // S1: erst alle Treffer sammeln und nach Rang ordnen, dann kappen. Vorher kappte die Schleife nach den ersten
    // 200 Treffern in der Reihenfolge des Namensindex (Unit für Unit): Bei "TSt" füllten Teilfolgen aus Units, die
    // früher im Katalog stehen (Vcl.ComCtrls, Typbibliotheken), die Höchstzahl, und TStringList aus System.Classes
    // fehlte. Solange der Index lädt, nur Treffer am Namens- oder Wortanfang.
    SetLength(mHits, 64);
    mCount := 0;
    for mEntryPos := 0 to High(mScan.Names.Entries) do
    begin
      mEntry := mScan.Names.Entries[mEntryPos];
      if not mScan.Candidate(mEntry) then
      begin
        Continue;
      end;
      mUnitInfo := mScan.Names.Units[mEntry.UnitPos];
      mSymbol := mUnitInfo.Symbols[mEntry.SymbolPos];
      if not mScan.Fits(mUnitInfo.UnitName, mSymbol, mScore) then
      begin
        Continue;
      end;
      mHit.Entry := mEntryPos;
      mHit.Rank := ImportRank(mSymbol.Name, ACollector.FContext.Prefix);
      if (mHit.Rank > 1) and ACollector.FRequest.IndexLoading then
      begin
        Continue;
      end;
      mHit.Library_ := mUnitInfo.Library_;
      mHit.Score := mScore;
      if mCount = Length(mHits) then
      begin
        SetLength(mHits, mCount * 2);
      end;
      mHits[mCount] := mHit;
      Inc(mCount);
    end;
    SetLength(mHits, mCount);
    TArray.Sort<TImportHit>(mHits, TComparer<TImportHit>.Construct(CompareImportHits));
    mLast := Default(TImportHit);
    for mHit in mHits do
    begin
      mEntry := mScan.Names.Entries[mHit.Entry];
      mUnitInfo := mScan.Names.Units[mEntry.UnitPos];
      mSymbol := mUnitInfo.Symbols[mEntry.SymbolPos];
      // Derselbe Vorschlag schon da (Überladung, gleichnamige Unit in einer zweiten Datei): nur zusammenführen.
      mKey := ImportKey(mUnitInfo.UnitName, mSymbol);
      if mScan.Added.TryGetValue(mKey, mPosition) then
      begin
        MergeImport(ACollector, mPosition, mSymbol);
        Continue;
      end;
      if mAdded >= ACollector.ImportCap then
      begin
        ACollector.FImportsCapped := True;
        // Überladungen des letzten Eintrags stehen gleichauf dahinter; danach ist Schluss.
        if (mHit.Rank <> mLast.Rank) or (mHit.Library_ <> mLast.Library_) or (mHit.Score <> mLast.Score) then
        begin
          Exit;
        end;
        Continue;
      end;
      if not SymbolAdmitted(ACollector, mUnitInfo, mSymbol) then
      begin
        Continue;
      end;
      if not UsesEditsFor(ACollector, mUnitInfo.UnitName, mEdits, mDetail) then
      begin
        Exit;
      end;
      if AddImport(ACollector, mUnitInfo, mSymbol, mEdits, mDetail, mGenericFollows) then
      begin
        // AddImport hängt den Eintrag zuletzt an (eine Typkonvertierung steht davor).
        mScan.Added.Add(mKey, ACollector.FList.Count - 1);
        Inc(mAdded);
        mLast := mHit;
      end;
    end;
  finally
    mScan.Added.Free;
    mScan.Known.Free;
  end;
end;

procedure TCompletionOtherUnits.AddFromOtherUnits;
begin
  AddImports(Self, nil);
end;

procedure TCompletionOtherUnits.AddFromOtherUnits(const ANames: TArray<string>);
var
  mWanted: TDictionary<string, Boolean>;
  mName: string;
begin
  mWanted := TDictionary<string, Boolean>.Create;
  try
    for mName in ANames do
    begin
      mWanted.AddOrSetValue(UpperCase(mName), True);
    end;
    AddImports(Self, mWanted);
  finally
    mWanted.Free;
  end;
end;

/// <summary>Eintrag für den IDE-Typ AType; AUsed: seine Unit steht schon im uses. False, wenn er nicht passt.
/// </summary>
function AddIdeType(ACollector: TCompletionOtherUnits; const AType: TIdeTypeEntry; AUsed: Boolean): Boolean;
var
  mEdits: TArray<TRuleEdit>;
  mDetail: string;
begin
  if AUsed then
  begin
    Exit(ACollector.Add(AType.Name, AType.UnitName, cKindClass, Default(TResolvedSymbol)));
  end;
  // Ausschlussliste (T6): nur über einen neuen uses-Eintrag erreichbar.
  if ACollector.FExclude.Excludes(AType.UnitName, AType.Name) then
  begin
    Exit(False);
  end;
  // Wie bei AddImports, auch das Verschieben aus dem implementation-uses (S5).
  Result := UsesEditsFor(ACollector, AType.UnitName, mEdits, mDetail) and ACollector.Add(AType.Name, mDetail,
    cKindClass, cPenaltyLibraryImport, Default(TResolvedSymbol), mEdits);
end;

/// <summary>Lässt der Vorfilter von SetAdmit den IDE-Typ AType zu? Ohne Filter alle; bei raise und Attributen
/// nur passende Namen mit passender Vorfahrenkette (L3); bei anderen Filtern keinen, denn die Art des Typs ist
/// unbekannt.</summary>
function IdeTypeAdmitted(ACollector: TCompletionOtherUnits; const AType: TIdeTypeEntry): Boolean;
var
  mAncestry: TCompletionAncestry;
begin
  if not Assigned(ACollector.FAdmit) then
  begin
    Exit(True);
  end;
  mAncestry := ACollector.Ancestry;
  Result := (mAncestry <> nil) and (MatchScore(AType.Name, ACollector.FContext.Prefix,
    ACollector.FRequest.Matching) <> TFuzzyMatch.cNoMatch) and mAncestry.AdmitsIde(AType);
end;

procedure TCompletionOtherUnits.AddIdeTypes;
var
  mKnown: TDictionary<string, Boolean>;
  mType: TIdeTypeEntry;
  mUsed: TArray<string>;
  mOwn: string;
  mAdded, mRank: Integer;
begin
  if (Length(FRequest.IdeTypes) = 0) or not KindAllowed(FContext, TIndexSymbolKind.ClassType) or
    (Assigned(FAdmit) and (Ancestry = nil)) then
  begin
    Exit;
  end;
  mKnown := KnownNames(FList, FSentNames);
  try
    mUsed := TUsesClauses.UsedUnitsAt(FRequest.Tree.Tokens, FContext.Offset);
    mOwn := TUsesClauses.OwnName(FRequest.Tree.Tokens);
    mAdded := 0;
    // Wie AddImports (S1): erst Namensanfang, dann Wortanfänge, dann schwächere Treffer; gekappt nach dem Rang.
    for mRank := 0 to 2 do
    begin
      for mType in FRequest.IdeTypes do
      begin
        if (MatchScore(mType.Name, FContext.Prefix, FRequest.Matching) = TFuzzyMatch.cNoMatch) or
          (ImportRank(mType.Name, FContext.Prefix) <> mRank) or
          mKnown.ContainsKey(UpperCase(mType.Name)) or SameText(mType.UnitName, mOwn) or
          not IdeTypeAdmitted(Self, mType) or
          not AddIdeType(Self, mType, TUsesClauses.IsUsed(mUsed, mType.UnitName, FRequest.Resolver.Namespaces)) then
        begin
          Continue;
        end;
        mKnown.AddOrSetValue(UpperCase(mType.Name), True);
        Inc(mAdded);
        if mAdded >= ImportCap then
        begin
          FImportsCapped := True;
          Exit;
        end;
      end;
    end;
  finally
    mKnown.Free;
  end;
end;

const
  /// <summary>Platz für Varianten in der Reihenfolge hinter jedem Eintrag.</summary>
  cVariantSlots = 1000;

type
  TSameNameVariant = record
    Active: Integer;
    UnitInfo: TCatalogUnit;
    Symbol: TCatalogSymbol;
  end;

  /// <summary>Gleichnamige Bezeichner aus anderen Units (#475) für AddSameNameVariants.</summary>
  TSameNameScan = record
    Collector: TCompletionOtherUnits;
    // Je Name groß geschrieben die Position der aktiven Variante in der Liste.
    Active: TDictionary<string, Integer>;
    Variants: TList<TSameNameVariant>;
    // Je Position der aktiven Variante: Units weiterer Varianten und ausgeblendete (FMX).
    Units, Hidden: TArray<TArray<string>>;
    Own: string;
    // Units der Datei (beide uses); eine ausgeschlossene Unit (T6) bleibt nur, wenn sie hier steht.
    Used: TArray<string>;
    // Hinzugefügte Varianten, für ihre Reihenfolge.
    Count: Integer;
    /// <summary>Aktiv ist, was die Namensauflösung aus den uses brachte (letzte Unit gewinnt).</summary>
    procedure FindActive;
    /// <summary>Varianten der aktiven Namen aus dem Namensindex.</summary>
    procedure Collect;
    function Skips(const AVariant: TSameNameVariant): Boolean;
    procedure Take(const AVariant: TSameNameVariant);
    /// <summary>Die aktive Variante nennt alle Units, die den Namen deklarieren.</summary>
    procedure MarkActive;
    /// <summary>AVariant direkt hinter ihrer aktiven Variante.</summary>
    procedure AddVariant(const AVariant: TSameNameVariant; const AUsed: TArray<string>; const ARange: TTextRange);
    /// <summary>Die übrigen behalten ihre Reihenfolge, mit Platz für die Varianten dahinter.</summary>
    procedure Spread;
  end;

procedure TSameNameScan.FindActive;
var
  mIndex: Integer;
  mItem: TCompletionItem;
begin
  for mIndex := 0 to Collector.FList.Count - 1 do
  begin
    mItem := Collector.FList[mIndex].Item;
    if (mItem.Scope = 5) and (mItem.UnitName <> '') and (mItem.Action = '') and not mItem.Unavailable and
      (mItem.Conversion = '') then
    begin
      Active.AddOrSetValue(UpperCase(mItem.Name), mIndex);
    end;
  end;
end;

procedure TSameNameScan.Collect;
var
  mNames: TImportNameIndex;
  mEntry: TImportNameEntry;
  mQueryMask: UInt64;
  mVariant: TSameNameVariant;
begin
  mNames := TImportNames.Current(Collector.FRequest.Index);
  mQueryMask := TImportNameIndex.MaskOf(Collector.FContext.Prefix);
  for mEntry in mNames.Entries do
  begin
    if not TImportNameIndex.MayMatch(mEntry.Mask, mQueryMask) then
    begin
      Continue;
    end;
    mVariant.Symbol := mNames.Units[mEntry.UnitPos].Symbols[mEntry.SymbolPos];
    if Active.TryGetValue(UpperCase(mVariant.Symbol.Name), mVariant.Active) then
    begin
      mVariant.UnitInfo := mNames.Units[mEntry.UnitPos];
      Take(mVariant);
    end;
  end;
end;

function TSameNameScan.Skips(const AVariant: TSameNameVariant): Boolean;
begin
  Result := ((AVariant.Symbol.Flags and TCatalogSymbol.cCatalogUnavailable) <> 0) or
    SameText(AVariant.UnitInfo.UnitName, Own) or
    SameText(AVariant.UnitInfo.UnitName, Collector.FList[AVariant.Active].Item.UnitName) or
    MatchText(AVariant.UnitInfo.UnitName, Units[AVariant.Active]) or
    not TCompletionOtherUnits.KindAllowed(Collector.FContext, AVariant.Symbol.Kind);
  // Ausschlussliste (T6): Varianten aus nicht eingebundenen Units bräuchten einen uses-Eintrag.
  if not Result and Collector.FExclude.Excludes(AVariant.UnitInfo.UnitName, AVariant.Symbol.Name) then
  begin
    Result := not TUsesClauses.IsUsed(Used, AVariant.UnitInfo.UnitName, Collector.FRequest.Resolver.Namespaces);
  end;
end;

procedure TSameNameScan.Take(const AVariant: TSameNameVariant);
var
  mText: string;
begin
  if Skips(AVariant) then
  begin
    Exit;
  end;
  if TCompletionSameNames.IsFmx(AVariant.UnitInfo.UnitName) and not Collector.FRequest.Settings.ShowFmxUnits then
  begin
    mText := AVariant.UnitInfo.UnitName + '.' + AVariant.Symbol.Name;
    if not MatchText(mText, Hidden[AVariant.Active]) then
    begin
      Hidden[AVariant.Active] := Hidden[AVariant.Active] + [mText];
    end;
    Exit;
  end;
  Units[AVariant.Active] := Units[AVariant.Active] + [AVariant.UnitInfo.UnitName];
  Variants.Add(AVariant);
end;

procedure TSameNameScan.MarkActive;
var
  mIndex: Integer;
  mScored: TScoredItem;
begin
  for mIndex := 0 to Collector.FList.Count - 1 do
  begin
    if (Length(Units[mIndex]) > 0) or (Length(Hidden[mIndex]) > 0) then
    begin
      mScored := Collector.FList[mIndex];
      mScored.Item.SameNameActive := True;
      mScored.Item.SameNameUnits := [mScored.Item.UnitName] + Units[mIndex];
      mScored.Item.SameNameHidden := Hidden[mIndex];
      Collector.FList[mIndex] := mScored;
    end;
  end;
end;

/// <summary>Einfügeart für AVariant (aktiv aus Unit AKey) und die Änderungen dazu: uses umstellen oder ergänzen.
/// False, wenn der uses-Eintrag nicht geht.</summary>
function VariantEdits(ACollector: TCompletionOtherUnits; const AVariant: TSameNameVariant; const AKey: string;
  const AUsed: TArray<string>; out AMode: string; out AEdits: TArray<TRuleEdit>): Boolean;
var
  mIsUsed, mMovable: Boolean;
  mMoved: TArray<TRuleEdit>;
  mEdit: TRuleEdit;
begin
  mIsUsed := TUsesClauses.IsUsed(AUsed, AVariant.UnitInfo.UnitName, ACollector.FRequest.Resolver.Namespaces);
  mMovable := mIsUsed and TCompletionSameNames.MoveToEnd(ACollector.FRequest.Tree.Tokens,
    AVariant.UnitInfo.UnitName, AKey, ACollector.FRequest.Resolver.Namespaces, mMoved);
  AMode := TCompletionSameNames.InsertMode(ACollector.FRequest.Settings.SameNameInsert, mIsUsed, mMovable);
  AEdits := nil;
  Result := True;
  if AMode = TCompletionSameNames.cInsertMove then
  begin
    AEdits := mMoved;
  end
  else if (AMode = TCompletionSameNames.cInsertAdd) or (AMode = TCompletionSameNames.cInsertPrefixAdd) then
  begin
    Result := TUsesClauses.AddUnit(ACollector.FRequest.Tree.Tokens, ACollector.FContext.Offset,
      AVariant.UnitInfo.UnitName, ACollector.FRequest.LineBreak, mEdit);
    if Result then
    begin
      AEdits := [mEdit];
    end;
  end;
end;

/// <summary>Symbol zum Eintrag von AVariant: Merkmale und Quelle aus dem Index.</summary>
function VariantSymbol(const AVariant: TSameNameVariant): TResolvedSymbol;
begin
  Result := Default(TResolvedSymbol);
  Result.Kind := TResolvedKind.Symbol;
  Result.Name := AVariant.Symbol.Name;
  Result.UnitName := AVariant.UnitInfo.UnitName;
  Result.MinArgs := AVariant.Symbol.MinArgs;
  Result.MaxArgs := AVariant.Symbol.MaxArgs;
  Result.FileName := AVariant.UnitInfo.FileName;
  Result.SelectionRange.StartPos := AVariant.Symbol.Start;
end;

procedure TSameNameScan.AddVariant(const AVariant: TSameNameVariant; const AUsed: TArray<string>;
  const ARange: TTextRange);
var
  mActive, mScored: TScoredItem;
  mMode: string;
  mEdits: TArray<TRuleEdit>;
  mPosition: Integer;
begin
  mActive := Collector.FList[AVariant.Active];
  if not VariantEdits(Collector, AVariant, mActive.Item.UnitName, AUsed, mMode, mEdits) or
    not Collector.Add(AVariant.Symbol.Name, AVariant.UnitInfo.UnitName, CompletionKindOf(AVariant.Symbol.Kind), 0,
    VariantSymbol(AVariant), mEdits) then
  begin
    Exit;
  end;
  // Direkt hinter der aktiven Variante: gleiche Punktzahl, Reihenfolge gleich dahinter (siehe Spread).
  mPosition := Collector.FList.Count - 1;
  mScored := Collector.FList[mPosition];
  mScored.Score := mActive.Score;
  Inc(Count);
  mScored.Order := mActive.Order * cVariantSlots + Count;
  mScored.Item.SameNameOf := mActive.Item.UnitName;
  mScored.Item.SameNameInsert := mMode;
  mScored.Item.SameNameUnits := mActive.Item.SameNameUnits;
  mScored.Item.SameNameHidden := mActive.Item.SameNameHidden;
  if mScored.Item.FilterText = '' then
  begin
    mScored.Item.FilterText := AVariant.Symbol.Name;
  end;
  if (mMode = TCompletionSameNames.cInsertPrefix) or (mMode = TCompletionSameNames.cInsertPrefixAdd) then
  begin
    mScored.Item.HasTextEdit := True;
    mScored.Item.TextEdit := TRuleEdit.Create(ARange, AVariant.UnitInfo.UnitName + '.' + AVariant.Symbol.Name);
  end;
  // Kein uses-Eintrag im Sinne von #180: dpcc soll die Edits nicht als „+ Unit“ zeigen.
  mScored.Item.Action := 'sameName';
  Collector.FList[mPosition] := mScored;
end;

procedure TSameNameScan.Spread;
var
  mIndex: Integer;
  mScored: TScoredItem;
begin
  if Count = 0 then
  begin
    Exit;
  end;
  for mIndex := 0 to Collector.FList.Count - 1 do
  begin
    if Collector.FList[mIndex].Item.SameNameOf = '' then
    begin
      mScored := Collector.FList[mIndex];
      mScored.Order := mScored.Order * cVariantSlots;
      Collector.FList[mIndex] := mScored;
    end;
  end;
end;

procedure TCompletionOtherUnits.AddSameNameVariants;
var
  mScan: TSameNameScan;
  mUsed: TArray<string>;
  mRange: TTextRange;
  mVariant: TSameNameVariant;
begin
  if not FRequest.Settings.SameNameVariants or (FContext.Kind <> TCompletionContextKind.Scope) or
    (FRequest.Tree = nil) or (FRequest.Index = nil) then
  begin
    Exit;
  end;
  mScan := Default(TSameNameScan);
  mScan.Collector := Self;
  mScan.Active := TDictionary<string, Integer>.Create;
  mScan.Variants := TList<TSameNameVariant>.Create;
  try
    mScan.FindActive;
    if mScan.Active.Count = 0 then
    begin
      Exit;
    end;
    mScan.Own := TUsesClauses.OwnName(FRequest.Tree.Tokens);
    mUsed := TUsesClauses.UsedUnits(FRequest.Tree.Tokens);
    mScan.Used := mUsed;
    SetLength(mScan.Units, FList.Count);
    SetLength(mScan.Hidden, FList.Count);
    mScan.Collect;
    mScan.MarkActive;
    mRange := TTextRange.Create(FRequest.Position.Line, FRequest.Position.Character - Length(FContext.Prefix),
      FRequest.Position.Line, FRequest.Position.Character);
    for mVariant in mScan.Variants do
    begin
      mScan.AddVariant(mVariant, mUsed, mRange);
    end;
  finally
    mScan.Spread;
    mScan.Variants.Free;
    mScan.Active.Free;
  end;
end;

/// <summary>Stufe des ersten Typs aus ATypes, den AHelper erweitert; -1 ohne.</summary>
function HelperDepth(const AHelper: TCatalogSymbol; const ATypes: TArray<TResolvedSymbol>): Integer;
var
  mPosition: Integer;
begin
  Result := -1;
  for mPosition := 0 to High(ATypes) do
  begin
    if TResolverText.HelperTargets(AHelper.Ancestors[High(AHelper.Ancestors)], ATypes[mPosition]) then
    begin
      Exit(mPosition);
    end;
  end;
end;

/// <summary>Ist AUnitName die eigene oder schon eingebunden (System immer)?</summary>
function HelperUnitSkipped(ACollector: TCompletionOtherUnits; const AUnitName, AOwn: string;
  const AUsed: TArray<string>): Boolean;
begin
  Result := SameText(AUnitName, AOwn) or TUsesClauses.IsUsed(AUsed, AUnitName,
    ACollector.FRequest.Resolver.Namespaces) or TUsesClauses.IsUsed(AUsed, AUnitName, ['System']);
end;

/// <summary>Kommt AMember als öffentliches, neues und passendes Mitglied des Helpers AHelperName in Frage?
/// </summary>
function HelperMemberWanted(ACollector: TCompletionOtherUnits; const AMember: TIndexSymbol;
  const AHelperName: string; AKnown: TDictionary<string, Boolean>): Boolean;
begin
  Result := SameText(AMember.Container, AHelperName) and
    (AMember.Visibility in [TIndexVisibility.Public, TIndexVisibility.Published]) and
    not AKnown.ContainsKey(UpperCase(AMember.Name)) and ((ACollector.FContext.Prefix = '') or
    (MatchScore(AMember.Name, ACollector.FContext.Prefix, ACollector.FRequest.Matching) <> TFuzzyMatch.cNoMatch));
end;

/// <summary>Mitglieder des Helpers AHelperName aus AUnitInfo mit dem uses-Eintrag AEdit, Stufe ADepth.</summary>
procedure AddHelperMembers(ACollector: TCompletionOtherUnits; const AUnitInfo: TUnitIndex; const AHelperName: string;
  ADepth: Integer; const AEdit: TRuleEdit; AKnown: TDictionary<string, Boolean>);
var
  mSymbol: TIndexSymbol;
  mMember: TResolvedSymbol;
begin
  for mSymbol in AUnitInfo.Symbols do
  begin
    if not HelperMemberWanted(ACollector, mSymbol, AHelperName, AKnown) then
    begin
      Continue;
    end;
    mMember := TResolvedSymbol.FromIndex(AUnitInfo, mSymbol);
    mMember.IsHelper := True;
    mMember.Depth := ADepth;
    if ACollector.Add(mSymbol.Name, AUnitInfo.UnitName + cTexts[TCompletionCollectorText.AddToUses].Text,
      CompletionKindOf(mSymbol.Kind),
      ImportPenalty(AUnitInfo.Library_), mMember, [AEdit]) then
    begin
      AKnown.AddOrSetValue(UpperCase(mSymbol.Name), True);
    end;
  end;
end;

procedure TCompletionOtherUnits.AddHelpersFromOtherUnits(const ATypes: TArray<TResolvedSymbol>);
var
  mKnown: TDictionary<string, Boolean>;
  mUsed: TArray<string>;
  mOwn: string;
  mNames: TImportNameIndex;
  mEntry: TImportNameEntry;
  mUnitInfo: TCatalogUnit;
  mHelper: TCatalogSymbol;
  mFull: TUnitIndex;
  mEdit: TRuleEdit;
  mDepth: Integer;
begin
  if Length(ATypes) = 0 then
  begin
    Exit;
  end;
  mKnown := KnownNames(FList, FSentNames);
  try
    mUsed := TUsesClauses.UsedUnits(FRequest.Tree.Tokens);
    mOwn := TUsesClauses.OwnName(FRequest.Tree.Tokens);
    mNames := TImportNames.Current(FRequest.Index);
    for mEntry in mNames.Helpers do
    begin
      mUnitInfo := mNames.Units[mEntry.UnitPos];
      // Ausschlussliste (T6): Mitglieder eines Helpers aus einer nicht eingebundenen Unit bräuchten deren uses-Eintrag.
      if HelperUnitSkipped(Self, mUnitInfo.UnitName, mOwn, mUsed) or FExclude.ExcludesUnit(mUnitInfo.UnitName) then
      begin
        Continue;
      end;
      mHelper := mUnitInfo.Symbols[mEntry.SymbolPos];
      mDepth := HelperDepth(mHelper, ATypes);
      if mDepth < 0 then
      begin
        Continue;
      end;
      // Erst die billige Prüfung, ob sich die Unit einbinden lässt (sonst endet die Suche ohnehin), dann die Unit des
      // Helpers holen: Die Mitglieder kennt der Katalog nicht, FindFile lädt sie nach, wenn sie verdrängt ist (Phase 4:
      // vorher auch dann gelesen, wenn danach nichts kam).
      if not TUsesClauses.AddUnit(FRequest.Tree.Tokens, FContext.Offset, mUnitInfo.UnitName, #13#10, mEdit) then
      begin
        Exit;
      end;
      if not FRequest.Index.FindFile(mUnitInfo.FileName, mFull) then
      begin
        Continue;
      end;
      AddHelperMembers(Self, mFull, mHelper.Name, mDepth, mEdit, mKnown);
    end;
  finally
    mKnown.Free;
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.CompletionCollector', cTexts);

end.
