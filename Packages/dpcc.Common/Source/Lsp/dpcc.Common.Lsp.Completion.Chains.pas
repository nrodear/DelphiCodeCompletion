unit dpcc.Common.Lsp.Completion.Chains;

// Kettenvorschläge zum erwarteten Typ (K7): Auf Stufe 2 der Liste ("dpccLevel": 2, zweites Strg+Leertaste) und nur,
// wo der Server einen Typ erwartet, stehen hinter den direkt passenden Einträgen auch Ketten wie
// Customer.Address.City, deren Ergebnis passt (dieselbe Prüfung wie data.fits).
// - Wurzeln: lokale Variablen, Parameter, Felder und Eigenschaften der eigenen Klasse; nicht Self und nicht Result
//   (das ist der Wert, der gerade entsteht).
// - Schritte: lesbare, sichtbare Felder, Eigenschaften und Funktionen ohne Parameter, höchstens zwei Punkte.
// - Nicht: derselbe Typ zweimal in einer Kette (s.Trim.Trim, Parent.Parent), Indexzugriffe, Aufrufe mit
//   Parametern, Konstruktoren, class- und static-Methoden, Funktionen mit Nebenwirkung nach ihrem Namen (Free,
//   Clear, Execute …).
// - Eindämmung: Mitglieder aus Bibliotheks-Units nur als einziger Schritt direkt an einer lokalen Variablen oder
//   einem Parameter, dort nur Felder und Eigenschaften und keine aus TObject, TPersistent, TComponent; Felder der
//   eigenen Klasse (im Formular meist Komponenten) führen nur in eigene Typen. Eingebaute Typen (string, Integer)
//   haben keine Schritte, ihre Helper sind Umwandlungen (#490). Je Wurzel höchstens zehn Ketten.
// - Grenzen: 50 Wurzeln, 2000 besuchte Mitglieder, 100 Ketten, eine Viertelsekunde; Abbruch der Anfrage beendet
//   die Suche, es bleibt bei den gefundenen Ketten.
// - Reihenfolge: mit Eingabe zuerst Ketten, bei denen ein Glied mit dem Getippten anfängt; dann kürzere vor
//   längeren, Wurzeln nach Nähe (lokal, Parameter, Feld), sonst in der Reihenfolge des Findens.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector;

type
  /// <summary>Grenzen der Kettensuche (K7); Tests setzen sie über CompletionChainLimits herab.</summary>
  TCompletionChainLimits = record
    /// <summary>Höchstens so viele Wurzeln (lokale Variablen, Parameter, Felder).</summary>
    MaxRoots: Integer;
    /// <summary>Höchstens so viele besuchte Mitglieder über alle Wurzeln.</summary>
    MaxMembers: Integer;
    /// <summary>Höchstens so viele Ketten in der Liste.</summary>
    MaxChains: Integer;
    /// <summary>Höchstens so viele Ketten je Wurzel (Eindämmung).</summary>
    MaxPerRoot: Integer;
    /// <summary>Zeitbudget in Millisekunden; danach bleibt es bei den gefundenen Ketten.</summary>
    BudgetMs: Integer;
    /// <summary>50 Wurzeln, 2000 Mitglieder, 100 Ketten, zehn je Wurzel, 250 ms.</summary>
    class function Default: TCompletionChainLimits; static;
  end;

  /// <summary>Kettenvorschläge zum erwarteten Typ (K7), auf dem Hintergrundweg der Anfrage.</summary>
  TCompletionChains = class
  public
    const
      /// <summary>Höchstens so viele Punkte in einer Kette.</summary>
      cMaxDots = 2;
    /// <summary>Gilt die Kettensuche an der Stelle? Stufe 2 der Liste, completion.chainProposals an, ein erwarteter
    /// Typ AExpected, beliebige Namen (keine Typ-Stelle, kein Mitglied nach einem Punkt, keine Schlüsselwort-Stelle).
    /// </summary>
    class function Applies(ARequest: TCompletionRequest; const AContext: TCompletionContext;
      const AExpected: string): Boolean; static;
    /// <summary>Die Ketten an der Stelle AContext, deren Ergebnis zum erwarteten Typ von ACollector passt
    /// (TCompletionCollector.SymbolFits), sortiert; nach dem Sammeln des Collectors aufrufen, der Baum ist dann noch
    /// gepinnt.</summary>
    class function Items(ARequest: TCompletionRequest; const AContext: TCompletionContext;
      ACollector: TCompletionCollector): TArray<TCompletionItem>; static;
    /// <summary>AChains hinter den passenden Einträgen am Anfang von AItems, vor dem Rest.</summary>
    class function Insert(const AItems, AChains: TArray<TCompletionItem>): TArray<TCompletionItem>; static;
  end;

var
  /// <summary>Grenzen der Kettensuche; Vorgabe TCompletionChainLimits.Default.</summary>
  CompletionChainLimits: TCompletionChainLimits;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Diagnostics,
  System.Generics.Collections,
  System.Generics.Defaults,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Diagnostics.RequestScope,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.Completion.Context;

const
  /// <summary>Rang der Wurzeln nach Nähe.</summary>
  cRankLocal = 1;
  cRankParameter = 2;
  cRankField = 3;
  /// <summary>Basisklassen der Bibliothek, deren Mitglieder als Kettenende nur Rauschen wären.</summary>
  cNoiseContainers: array[0..6] of string = ('tobject', 'tpersistent', 'tcomponent', 'tinterfacedobject',
    'tinterfacedpersistent', 'taggregatedobject', 'tcontainedobject');
  /// <summary>Mitglieder, die fast jede Bibliotheksklasse hat und die als Kettenende nichts sagen.</summary>
  cNoiseNames: array[0..19] of string = ('ClassName', 'ClassType', 'ClassParent', 'ClassInfo', 'QualifiedClassName',
    'UnitName', 'UnitScope', 'ToString', 'GetHashCode', 'InstanceSize', 'Name', 'Tag', 'Owner', 'ComponentCount',
    'ComponentIndex', 'ComponentState', 'ComponentStyle', 'DesignInfo', 'Observers', 'RefCount');
  /// <summary>Anfangswörter von Funktionen mit Nebenwirkung: Free, CreateForm, ExecuteSql, ClearAll …</summary>
  cSideEffectWords: array[0..61] of string = ('Create', 'Free', 'Destroy', 'Release', 'Execute', 'Exec', 'Open',
    'Close', 'Show', 'Run', 'Pop', 'Extract', 'Dequeue', 'Add', 'Append', 'Delete', 'Remove', 'Insert', 'Clear',
    'Lock', 'Unlock', 'Acquire', 'Post', 'Cancel', 'Refresh', 'Reset', 'Load', 'Save', 'Send', 'Write', 'Read',
    'Clone', 'Detach', 'Take', 'Update', 'Inc', 'Dec', 'New', 'Build', 'Make', 'Fetch', 'Process', 'Handle', 'Do',
    'Start', 'Stop', 'Flush', 'Commit', 'Rollback', 'Apply', 'Assign', 'Init', 'Initialize', 'Next', 'Move', 'Push',
    'Set', 'Edit', 'Print', 'Kill', 'Terminate', 'Notify');

type
  /// <summary>Wurzel einer Kette mit ihrem Rang (lokal, Parameter, Feld).</summary>
  TChainRoot = record
    Symbol: TResolvedSymbol;
    Rank: Integer;
  end;

  /// <summary>Angefangene Kette: Index der Wurzel, Namen der Glieder und deren Typen (PlainType, die Wurzel
  /// eingeschlossen; nil, solange der Typ der Wurzel noch nicht bestimmt ist).</summary>
  TChainPath = record
    Root: Integer;
    Names: TArray<string>;
    Types: TArray<string>;
  end;

  /// <summary>Gefundene Kette mit den Sortierschlüsseln.</summary>
  TChainFound = record
    Item: TCompletionItem;
    /// <summary>0: ein Glied fängt mit dem Getippten an (oder nichts getippt), 1: Treffer mitten im Namen.</summary>
    Tier: Integer;
    Dots: Integer;
    Rank: Integer;
    Order: Integer;
  end;

  /// <summary>Eine Suche: Wurzeln sammeln, Glied für Glied in die Breite gehen (erst alle Ketten mit einem Punkt).
  /// </summary>
  TChainSearch = class
  private
    FRequest: TCompletionRequest;
    FContext: TCompletionContext;
    FCollector: TCompletionCollector;
    FLimits: TCompletionChainLimits;
    FWatch: TStopwatch;
    FRoots: TArray<TChainRoot>;
    FPerRoot: TArray<Integer>;
    FFound: TList<TChainFound>;
    FSeen: TDictionary<string, Boolean>;
    FLibrary: TDictionary<string, Boolean>;
    FVisited: Integer;
    FStopped: Boolean;
    function Expired: Boolean;
    function IsLibrary(const ASymbol: TResolvedSymbol): Boolean;
    function RootRank(const ASymbol: TResolvedSymbol): Integer;
    procedure CollectRoots;
    function PathType(const ANames: TArray<string>; out AType: TResolvedSymbol): Boolean;
    function StepAllowed(const AMember: TResolvedSymbol): Boolean;
    function LibraryStepAllowed(const AMember: TResolvedSymbol): Boolean;
    procedure Offer(const APath: TChainPath; const ALink: TResolvedSymbol);
    procedure Walk(const APath: TChainPath; ANext: TList<TChainPath>);
  public
    constructor Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
      ACollector: TCompletionCollector);
    destructor Destroy; override;
    function Run: TArray<TCompletionItem>;
  end;

/// <summary>Fängt AName mit einem Wort aus cSideEffectWords an, das dort als Wort endet (CreateForm, Free,
/// Clear_All; nicht Settings oder Document)?</summary>
function IsSideEffectName(const AName: string): Boolean;
var
  mWord: string;
  mNext: Char;
begin
  for mWord in cSideEffectWords do
  begin
    if not StartsText(mWord, AName) then
    begin
      Continue;
    end;
    if Length(AName) = Length(mWord) then
    begin
      Exit(True);
    end;
    mNext := AName[Length(mWord) + 1];
    if CharInSet(mNext, ['A'..'Z', '0'..'9', '_']) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Ist AMember eine Eigenschaft, die man lesen kann und die keinen Index braucht? Eigenschaften ohne
/// read und write (nur veröffentlicht, "property Text;") gelten als lesbar.</summary>
function ReadableProperty(const AMember: TResolvedSymbol): Boolean;
begin
  Result := (AMember.MinArgs = 0) and not AMember.SignatureContains('[') and
    (AMember.SignatureContains(' read ') or not AMember.SignatureContains(' write '));
end;

{ TCompletionChainLimits }

class function TCompletionChainLimits.Default: TCompletionChainLimits;
begin
  Result.MaxRoots := 50;
  Result.MaxMembers := 2000;
  Result.MaxChains := 100;
  Result.MaxPerRoot := 10;
  Result.BudgetMs := 250;
end;

{ TChainSearch }

constructor TChainSearch.Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  ACollector: TCompletionCollector);
begin
  inherited Create;
  FRequest := ARequest;
  FContext := AContext;
  FCollector := ACollector;
  FLimits := CompletionChainLimits;
  FFound := TList<TChainFound>.Create;
  FSeen := TDictionary<string, Boolean>.Create;
  FLibrary := TDictionary<string, Boolean>.Create;
end;

destructor TChainSearch.Destroy;
begin
  FLibrary.Free;
  FSeen.Free;
  FFound.Free;
  inherited;
end;

function TChainSearch.Expired: Boolean;
begin
  // Zeitbudget und Abbruch der Anfrage ($/cancelRequest, neuere Anfrage): Es bleibt bei den gefundenen Ketten.
  if not FStopped and ((FWatch.ElapsedMilliseconds > FLimits.BudgetMs) or
    (Assigned(FRequest.Cancellation) and FRequest.Cancellation.IsCancelled)) then
  begin
    FStopped := True;
  end;
  Result := FStopped;
end;

function TChainSearch.IsLibrary(const ASymbol: TResolvedSymbol): Boolean;
var
  mKey: string;
  mUnit: TUnitIndex;
begin
  // Je Unit einmal; ohne Unit im Index zählt nur die eigene Datei zum Projekt.
  mKey := LowerCase(ASymbol.UnitName);
  if mKey = '' then
  begin
    mKey := LowerCase(ASymbol.FileName);
  end;
  if FLibrary.TryGetValue(mKey, Result) then
  begin
    Exit;
  end;
  if FRequest.Resolver.DeclaringUnit(ASymbol, mUnit) then
  begin
    Result := mUnit.Library_;
  end
  else
  begin
    Result := ASymbol.Builtin or not SameText(ASymbol.FileName, FRequest.FileName);
  end;
  FLibrary.Add(mKey, Result);
end;

function TChainSearch.RootRank(const ASymbol: TResolvedSymbol): Integer;
begin
  Result := 0;
  // Eingebaute Typen (string, Integer) haben keine Schritte; sie belegen keinen Platz unter den Wurzeln.
  if (ASymbol.WithOrigin <> '') or SameText(ASymbol.Name, 'Self') or SameText(ASymbol.Name, 'Result') or
    ((ASymbol.TypeName <> '') and (TypeFamily(PlainType(ASymbol.TypeName)) <> TTypeFamily.None)) then
  begin
    Exit;
  end;
  if (ASymbol.Kind = TResolvedKind.Local) and (ASymbol.SymbolKind = TIndexSymbolKind.Variable) then
  begin
    if ASymbol.IsParameter then
    begin
      Result := cRankParameter;
    end
    else
    begin
      Result := cRankLocal;
    end;
  end
  else if (ASymbol.Kind = TResolvedKind.Symbol) and (ASymbol.Container <> '') and
    ((ASymbol.SymbolKind = TIndexSymbolKind.Field) or
    ((ASymbol.SymbolKind = TIndexSymbolKind.Property_) and ReadableProperty(ASymbol))) and
    not ASymbol.Builtin and ((ASymbol.Depth = 0) or not IsLibrary(ASymbol)) then
  begin
    // Felder und Eigenschaften der eigenen Klasse; geerbte nur aus eigenen Units, nicht die von TForm.
    Result := cRankField;
  end;
end;

procedure TChainSearch.CollectRoots;
var
  mFilter: TCandidateNameFilter;
  mCandidates: TArray<TResolvedSymbol>;
  mCandidate: TResolvedSymbol;
  mRanked: TArray<TChainRoot>;
  mRoot: TChainRoot;
  mNames: TDictionary<string, Boolean>;
  mRank: Integer;
begin
  // Der eigene Gültigkeitsbereich ohne Namensfilter: Die Wurzel muss nicht zum Getippten passen, ein späteres Glied
  // genügt.
  mFilter := FRequest.Resolver.Candidates.NameFilter;
  FRequest.Resolver.Candidates.NameFilter := nil;
  try
    mCandidates := FRequest.Resolver.Candidates.OwnScopeCandidates(FRequest.Tree, FRequest.FileName,
      FContext.Offset);
  finally
    FRequest.Resolver.Candidates.NameFilter := mFilter;
  end;
  mRanked := nil;
  mNames := TDictionary<string, Boolean>.Create;
  try
    for mCandidate in mCandidates do
    begin
      // Verdeckte gleichnamige Namen weiter außen zählen nicht; der innerste kommt zuerst.
      if mNames.ContainsKey(LowerCase(mCandidate.Name)) then
      begin
        Continue;
      end;
      mRank := RootRank(mCandidate);
      if mRank = 0 then
      begin
        Continue;
      end;
      mNames.Add(LowerCase(mCandidate.Name), True);
      mRoot.Symbol := mCandidate;
      mRoot.Rank := mRank;
      mRanked := mRanked + [mRoot];
    end;
  finally
    mNames.Free;
  end;
  // Nach Nähe, innerhalb eines Rangs in der Reihenfolge des Gültigkeitsbereichs (stabil).
  FRoots := nil;
  for mRank := cRankLocal to cRankField do
  begin
    for mRoot in mRanked do
    begin
      if (mRoot.Rank = mRank) and (Length(FRoots) < FLimits.MaxRoots) then
      begin
        FRoots := FRoots + [mRoot];
      end;
    end;
  end;
  SetLength(FPerRoot, Length(FRoots));
end;

function TChainSearch.PathType(const ANames: TArray<string>; out AType: TResolvedSymbol): Boolean;
var
  mChain: TResolvedChainType;
begin
  // Nur Typen mit Mitgliedern: Klassen, Records, Interfaces; eingebaute Typen haben keine Schritte.
  Result := FRequest.Resolver.ChainType(FRequest.Tree, FRequest.FileName, ANames, FContext.Offset, mChain) and
    mChain.TypeFound and not mChain.TypeInfo.Builtin and (mChain.TypeInfo.SymbolKind in [TIndexSymbolKind.ClassType,
    TIndexSymbolKind.ObjectType, TIndexSymbolKind.RecordType, TIndexSymbolKind.InterfaceType]);
  AType := mChain.TypeInfo;
end;

function TChainSearch.StepAllowed(const AMember: TResolvedSymbol): Boolean;
begin
  if AMember.Builtin or AMember.IsType or (AMember.WithOrigin <> '') then
  begin
    Exit(False);
  end;
  case AMember.SymbolKind of
    TIndexSymbolKind.Field:
      Result := True;
    TIndexSymbolKind.Property_:
      Result := ReadableProperty(AMember);
    TIndexSymbolKind.Method:
      // Funktionen ohne Parameter, nicht class/static, ohne Nebenwirkung nach dem Namen.
      Result := (AMember.TypeName <> '') and (AMember.MinArgs = 0) and
        (IndexText('class', AMember.Directives) < 0) and (IndexText('static', AMember.Directives) < 0) and
        not IsSideEffectName(AMember.Name);
  else
    Result := False;
  end;
end;

function TChainSearch.LibraryStepAllowed(const AMember: TResolvedSymbol): Boolean;
begin
  // Aus der Bibliothek nur Felder und Eigenschaften, nicht aus den Basisklassen und nicht die üblichen Namen.
  Result := (AMember.SymbolKind in [TIndexSymbolKind.Field, TIndexSymbolKind.Property_]) and
    (IndexText(PlainType(AMember.Container), cNoiseContainers) < 0) and (IndexText(AMember.Name, cNoiseNames) < 0);
end;

procedure TChainSearch.Offer(const APath: TChainPath; const ALink: TResolvedSymbol);
var
  mNames: TArray<string>;
  mName, mText, mInsert: string;
  mFound: TChainFound;
  mMatched: Boolean;
  mStart: Integer;
begin
  mNames := APath.Names + [ALink.Name];
  mText := string.Join('.', mNames);
  if FSeen.ContainsKey(LowerCase(mText)) or (FPerRoot[APath.Root] >= FLimits.MaxPerRoot) then
  begin
    Exit;
  end;
  // Das Getippte filtert über jedes Glied ("ci" findet Customer.Address.City); ein Glied, das damit anfängt, geht
  // einem Treffer mitten im Namen vor.
  mFound := Default(TChainFound);
  mFound.Tier := 0;
  if FContext.Prefix <> '' then
  begin
    mMatched := False;
    mFound.Tier := 1;
    for mName in mNames do
    begin
      if MatchScore(mName, FContext.Prefix, FRequest.Matching) <> TFuzzyMatch.cNoMatch then
      begin
        mMatched := True;
        if StartsText(FContext.Prefix, mName) then
        begin
          mFound.Tier := 0;
        end;
      end;
    end;
    if not mMatched then
    begin
      Exit;
    end;
  end;
  if FFound.Count >= FLimits.MaxChains then
  begin
    FStopped := True;
    Exit;
  end;
  FSeen.Add(LowerCase(mText), True);
  Inc(FPerRoot[APath.Root]);
  mInsert := '';
  for mName in mNames do
  begin
    if mInsert <> '' then
    begin
      mInsert := mInsert + '.';
    end;
    mInsert := mInsert + TPascalLexer.SourceName(mName);
  end;
  mFound.Item := Default(TCompletionItem);
  mFound.Item.Name := mText;
  mFound.Item.Detail := ALink.TypeName;
  mFound.Item.Kind := CompletionKindOf(ALink.SymbolKind);
  mFound.Item.Expected := FCollector.Expected;
  mFound.Item.Fits := True;
  mFound.Item.Chain := True;
  mFound.Item.SourceFile := ALink.FileName;
  mFound.Item.SourcePosition := ALink.SelectionRange.StartPos;
  // Ersetzt das Getippte durch die ganze Kette; auch eine Funktion am Ende bekommt keine Klammern.
  mStart := FRequest.Position.Character - Length(FContext.Prefix);
  if mStart < 0 then
  begin
    mStart := 0;
  end;
  mFound.Item.HasTextEdit := True;
  mFound.Item.TextEdit := TRuleEdit.Create(TTextRange.Create(FRequest.Position.Line, mStart,
    FRequest.Position.Line, FRequest.Position.Character), mInsert);
  // Der Editor filtert selbst nach dem getippten Wort; ohne passenden Anfang bekommt er es als filterText.
  if (FContext.Prefix <> '') and not StartsText(FContext.Prefix, mText) then
  begin
    mFound.Item.FilterText := FContext.Prefix;
  end;
  mFound.Dots := Length(mNames) - 1;
  mFound.Rank := FRoots[APath.Root].Rank;
  mFound.Order := FFound.Count;
  FFound.Add(mFound);
end;

procedure TChainSearch.Walk(const APath: TChainPath; ANext: TList<TChainPath>);
var
  mType, mMember, mLink: TResolvedSymbol;
  mTypes: TArray<string>;
  mDots: Integer;
  mFromParameter, mLibraryMember: Boolean;
  mPlain: string;
  mStep: TChainPath;
begin
  if Expired or not PathType(APath.Names, mType) then
  begin
    Exit;
  end;
  mTypes := APath.Types;
  if mTypes = nil then
  begin
    mTypes := [PlainType(mType.Name)];
  end;
  // Punkte der Ketten, die hier entstehen; Bibliotheksmitglieder nur direkt an lokalen Namen und Parametern.
  mDots := Length(APath.Names);
  mFromParameter := (mDots = 1) and (FRoots[APath.Root].Rank <= cRankParameter);
  if not mFromParameter and IsLibrary(mType) then
  begin
    Exit;
  end;
  for mMember in FRequest.Resolver.Candidates.MemberCandidates(FRequest.Tree, FRequest.FileName, APath.Names,
    FContext.Offset) do
  begin
    Inc(FVisited);
    if FVisited > FLimits.MaxMembers then
    begin
      FStopped := True;
    end;
    if FStopped or (((FVisited and 63) = 0) and Expired) then
    begin
      Exit;
    end;
    if not StepAllowed(mMember) then
    begin
      Continue;
    end;
    mLibraryMember := IsLibrary(mMember);
    if mLibraryMember and (not mFromParameter or not LibraryStepAllowed(mMember)) then
    begin
      Continue;
    end;
    // Typparameter einsetzen (#450): Items: T von TObjectList<TKunde> liefert TKunde.
    mLink := mMember;
    if mLink.Bindings <> nil then
    begin
      mLink.TypeName := TInterfaceStubs.SubstituteWords(mLink.TypeName, mLink.Bindings);
    end;
    mPlain := PlainType(mLink.TypeName);
    // Kein Typ zweimal (s.Trim.Trim, Parent.Parent) und kein Name zweimal.
    if (mPlain = '') or (IndexText(mPlain, mTypes) >= 0) or (IndexText(mLink.Name, APath.Names) >= 0) then
    begin
      Continue;
    end;
    if FCollector.SymbolFits(mLink) then
    begin
      Offer(APath, mLink);
    end;
    // Weiter nur über eigene Mitglieder, nicht über eingebaute Typen.
    if (mDots < TCompletionChains.cMaxDots) and not mLibraryMember and (TypeFamily(mPlain) = TTypeFamily.None) then
    begin
      mStep.Root := APath.Root;
      mStep.Names := APath.Names + [mLink.Name];
      mStep.Types := mTypes + [mPlain];
      ANext.Add(mStep);
    end;
  end;
end;

function TChainSearch.Run: TArray<TCompletionItem>;
var
  mLevel, mNext: TList<TChainPath>;
  mPath: TChainPath;
  mIndex, mDots: Integer;
begin
  FWatch := TStopwatch.StartNew;
  CollectRoots;
  mLevel := TList<TChainPath>.Create;
  mNext := TList<TChainPath>.Create;
  try
    for mIndex := 0 to High(FRoots) do
    begin
      mPath := Default(TChainPath);
      mPath.Root := mIndex;
      mPath.Names := [FRoots[mIndex].Symbol.Name];
      mLevel.Add(mPath);
    end;
    // In die Breite: erst alle Ketten mit einem Punkt, dann die mit zweien.
    for mDots := 1 to TCompletionChains.cMaxDots do
    begin
      for mPath in mLevel do
      begin
        if Expired then
        begin
          Break;
        end;
        Walk(mPath, mNext);
      end;
      mLevel.Clear;
      mLevel.AddRange(mNext);
      mNext.Clear;
    end;
  finally
    mNext.Free;
    mLevel.Free;
  end;
  FFound.Sort(TComparer<TChainFound>.Construct(
    function(const ALeft, ARight: TChainFound): Integer
    begin
      Result := ALeft.Tier - ARight.Tier;
      if Result = 0 then
      begin
        Result := ALeft.Dots - ARight.Dots;
      end;
      if Result = 0 then
      begin
        Result := ALeft.Rank - ARight.Rank;
      end;
      if Result = 0 then
      begin
        Result := ALeft.Order - ARight.Order;
      end;
    end));
  SetLength(Result, FFound.Count);
  for mIndex := 0 to FFound.Count - 1 do
  begin
    Result[mIndex] := FFound[mIndex].Item;
  end;
  // Diagnoselog (#647): nur Zahlen.
  TRequestDiagnostics.Note('chains', FFound.Count);
  TRequestDiagnostics.Note('chainMembers', FVisited);
end;

{ TCompletionChains }

class function TCompletionChains.Applies(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  const AExpected: string): Boolean;
begin
  Result := ARequest.More and ARequest.Settings.ChainProposals and (AExpected <> '') and (ARequest.Tree <> nil) and
    (ARequest.Resolver <> nil) and (AContext.Kind = TCompletionContextKind.Scope) and
    (AContext.Filter = TCompletionFilter.Any) and not AContext.Generic and not AContext.Attribute and
    not AContext.Exceptions and not TCompletionContexts.OnlyKeywords(AContext.Spot);
end;

class function TCompletionChains.Items(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  ACollector: TCompletionCollector): TArray<TCompletionItem>;
var
  mSearch: TChainSearch;
begin
  mSearch := TChainSearch.Create(ARequest, AContext, ACollector);
  try
    Result := mSearch.Run;
  finally
    mSearch.Free;
  end;
end;

class function TCompletionChains.Insert(const AItems, AChains: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mAt: Integer;
begin
  if AChains = nil then
  begin
    Exit(AItems);
  end;
  // Hinter dem vorzuwählenden Schlüsselwort der Stelle und den direkt passenden Einträgen (beide stellt der
  // Collector nach vorn, OrderFitting), vor dem Rest.
  mAt := 0;
  while (mAt < Length(AItems)) and (AItems[mAt].Preselect or AItems[mAt].Fits) do
  begin
    Inc(mAt);
  end;
  Result := Copy(AItems, 0, mAt) + AChains + Copy(AItems, mAt, Length(AItems) - mAt);
end;

initialization
  CompletionChainLimits := TCompletionChainLimits.Default;

end.
