unit dpcc.Common.Lsp.Completion.Lists;

// Die Vorschlagsliste an einer Stelle (#31, #180, #616): Units in uses, Mitglieder nach "A.", Vorfahrmethoden
// nach "inherited ", sonst eigener Gültigkeitsbereich, Units aus uses und Importe; dazu Typargumente (#450),
// Attribute (#465), Exception-Klassen (#483), Postfix-Vorlagen (#188) und kontextabhängige Code-Vorlagen (#51).
// Wo beliebige Namen stehen dürfen, sind auch die Units selbst Einträge (kind 9, Einstieg für "System.SysUtils."):
// die eigene am Ende ihres Bereichs, die aus uses hinter deren Bezeichnern; sie passen auch ab einem späteren
// Namensteil ("SysU" → System.SysUtils). Nach "System." stehen hinter den Symbolen der Unit die übrigen Units der
// Stelle mit diesem Anfang (SysUtils, Classes …).
// Schlüsselwörter (#31) passend zur Stelle (TCompletionContexts.Keywords): Anweisung (dazu procedure und function
// für anonyme Methoden, am Anfang einer Anweisung auch goto und asm), Deklaration, Klassenrumpf; dazu im
// Klassenkopf sealed und abstract, hinter einem Routinenkopf die dort gültigen Direktiven (overload, virtual,
// stdcall, external …) und in einer property-Deklaration nur deren Wörter (read, write, default, stored …).
// An diesen drei Stellen (Klassenkopf, hinter einem Routinenkopf, property) stehen nur die Wörter, keine Bezeichner
// und keine Importe.
// Für Plugin und dpcc.LspServer.exe dieselben Listen.
// Aus dpcc.Common.Lsp.Completion herausgelöst.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Postfix;

type
  TCompletionLists = class
  public
    /// <summary>Die Liste an APosition, gestaffelt (#616): AOnPartial bekommt zuerst den eigenen
    /// Gültigkeitsbereich, dann die Units aus uses; das Ergebnis enthält nur noch den Rest (Importe, nicht
    /// verfügbare, Postfix-Vorlagen). Ohne AOnPartial alles im Ergebnis. Baum, Resolver, Index, Text, Position und
    /// Matching kommen aus ARequest.</summary>
    class function Collect(ARequest: TCompletionRequest; const APostfix: TPostfixOptions;
      const AOnPartial: TCompletionPartialProc): TCompletionItems; overload; static;
    /// <summary>Wie oben ohne Text, Postfix-Vorlagen und Staffelung.</summary>
    class function Collect(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree;
      const AFileName: string; const APosition: TTextPosition;
      AMatching: TCompletionMatching): TCompletionItems; overload; static;
    /// <summary>Wie oben mit AMatching = Fuzzy.</summary>
    class function Collect(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree;
      const AFileName: string; const APosition: TTextPosition): TCompletionItems; overload; static;
    /// <summary>Die Liste für die vorgegebene Stelle AContext statt der aus dem Baum an der Position der Anfrage:
    /// Verweise in XMLDoc-Kommentaren (cref, K4), wo der Baum nur einen Kommentar sieht. Ohne Postfix-Vorlagen,
    /// Staffelung und erwarteten Typ; nach einem Typnamen alle Mitglieder, nicht nur die der Klasse.</summary>
    class function CollectAt(ARequest: TCompletionRequest; const AContext: TCompletionContext): TCompletionItems;
      static;
  end;

var
  /// <summary>Schlüsselwörter passend zur Stelle (#31) auch ohne getippten Anfang; Vorgabe False. Nur
  /// dpcc.LspServer.exe setzt es für RAD Studio: Die IDE fragt ohne Eingabe und filtert selbst, DelphiLSP liefert
  /// die Schlüsselwörter auch dann, und sie stehen dort hinter den Namen (sortText k000 …).</summary>
  CompletionKeywordsWithoutPrefix: Boolean = False;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Math,
  System.Generics.Collections,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Editing.Contract,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Lsp.CompiledUnits,
  dpcc.Common.Diagnostics.RequestScope,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.CompletionUses,
  dpcc.Common.Lsp.CompletionGenerics,
  dpcc.Common.Lsp.CompletionAttributes,
  dpcc.Common.Lsp.CompletionExceptions,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.InheritedCalls;

const
  /// <summary>Art der Stelle im Diagnoselog (#647).</summary>
  cContextCodes: array[TCompletionContextKind] of string = ('none', 'scope', 'memberAccess', 'uses');
  cTypeKeywords: array[0..7] of string = ('string', 'array', 'set', 'record', 'packed', 'procedure', 'function',
    'reference');

type
  /// <summary>Baut die Liste für eine Anfrage; hält, was die Schritte teilen.</summary>
  TListBuilder = class
  private
    FRequest: TCompletionRequest;
    FPostfix: TPostfixOptions;
    FContext: TCompletionContext;
    FOnPartial: TCompletionPartialProc;
    FGenericOwner: TResolvedSymbol;
    FCollector: TCompletionCollector;
    FCandidates: TArray<TResolvedSymbol>;
    /// <summary>FContext ist vorgegeben (CollectAt), nicht aus dem Baum.</summary>
    FPreset: Boolean;
    // Stufe 2 der Liste (K5): an der Stelle nicht sichtbare Mitglieder, hinter allen übrigen Einträgen.
    FHiddenMembers: TArray<TResolvedSymbol>;
    procedure PrepareGeneric;
    procedure PrepareFilters;
    procedure NoteDiagnostics;
    procedure AddUnits;
    procedure AddMembers;
    procedure AddInherited;
    /// <summary>Units als Einträge nach ScopeUnitNames (AOwn: die eigene); nur, wo beliebige Namen stehen dürfen.
    /// </summary>
    procedure AddUnitNames(AOwn: Boolean);
    procedure AddScope;
    procedure AddImports;
    procedure AddNamed;
    function Finish: TCompletionItems;
  public
    constructor Create(ARequest: TCompletionRequest; const APostfix: TPostfixOptions;
      const AOnPartial: TCompletionPartialProc);
    /// <summary>Stelle vorgeben (CollectAt); Build liest sie dann nicht aus dem Baum.</summary>
    procedure Preset(const AContext: TCompletionContext);
    function Build: TCompletionItems;
  end;

/// <summary>Schlüsselwörter passend zur Stelle (#31, Place und Spot des Kontexts), erst ab einem getippten Zeichen;
/// ohne Eingabe gingen die Namen darin unter. Mit CompletionKeywordsWithoutPrefix auch ohne Eingabe.</summary>
function KeywordsAt(const AContext: TCompletionContext): TArray<string>;
var
  mWord: string;
begin
  Result := nil;
  if (AContext.Prefix = '') and not CompletionKeywordsWithoutPrefix then
  begin
    Exit;
  end;
  if AContext.Filter <> TCompletionFilter.Types then
  begin
    Result := TCompletionContexts.Keywords(AContext.Place, AContext.Spot);
    Exit;
  end;
  if AContext.TypeKeywords then
  begin
    for mWord in cTypeKeywords do
    begin
      Result := Result + [mWord];
    end;
  end;
end;

/// <summary>Exception-Klassen, die schon ohne Eingabe aus nicht eingebundenen Units kommen (#483): die gängigen
/// und, nach "on E: ", die aus dem try-Block.</summary>
function ExceptionImportNames(ARequest: TCompletionRequest; const AContext: TCompletionContext): TArray<string>;
var
  mSite: TExceptionSite;
  mName: string;
  mUnits: TArray<string>;
begin
  Result := nil;
  for mName in TCompletionExceptions.cCommonNames do
  begin
    Result := Result + [mName];
  end;
  if not TCompletionExceptions.SiteAt(ARequest.Tree.Tokens, AContext.ExceptionToken, mSite) then
  begin
    Exit;
  end;
  for mName in TCompletionExceptions.TryClasses(ARequest, mSite, mUnits) do
  begin
    if IndexText(mName, Result) < 0 then
    begin
      Result := Result + [mName];
    end;
  end;
end;

{ TListBuilder }

constructor TListBuilder.Create(ARequest: TCompletionRequest; const APostfix: TPostfixOptions;
  const AOnPartial: TCompletionPartialProc);
begin
  inherited Create;
  FRequest := ARequest;
  FPostfix := APostfix;
  FOnPartial := AOnPartial;
  FGenericOwner := Default(TResolvedSymbol);
end;

procedure TListBuilder.Preset(const AContext: TCompletionContext);
begin
  FContext := AContext;
  FPreset := True;
end;

procedure TListBuilder.PrepareGeneric;
var
  mCandidate: TResolvedSymbol;
begin
  // Typargument (#450): nur Typen, gefiltert nach den Constraints. Nicht gestaffelt, weil erst die ganze
  // Liste gefiltert wird.
  if not FContext.Generic or not FRequest.Settings.GenericConstraints then
  begin
    FContext.Generic := False;
    Exit;
  end;
  FContext.Generic := False;
  for mCandidate in FRequest.Resolver.ResolveAll(FRequest.Tree, FRequest.FileName, FContext.GenericOwnerPos) do
  begin
    if mCandidate.IsType and (mCandidate.TypeParams <> '') then
    begin
      FGenericOwner := mCandidate;
      FContext.Generic := True;
      FContext.Filter := TCompletionFilter.Types;
      FContext.TypeKeywords := False;
      FOnPartial := nil;
      Exit;
    end;
  end;
end;

procedure TListBuilder.PrepareFilters;
begin
  // Attribute (#465) und Exception-Klassen (#483): erst die ganze Liste filtern und sortieren, deshalb nicht
  // gestaffelt; abgeschaltet die gewöhnliche Liste.
  if FContext.Attribute and not FRequest.Settings.Attributes then
  begin
    FContext.Attribute := False;
    FContext.Filter := TCompletionFilter.Any;
  end;
  if FContext.Exceptions and not FRequest.Settings.ExceptionClasses then
  begin
    FContext.Exceptions := False;
    FContext.Filter := TCompletionFilter.Any;
  end;
  if FContext.Attribute or FContext.Exceptions then
  begin
    FOnPartial := nil;
  end;
end;

procedure TListBuilder.NoteDiagnostics;
begin
  // Diagnoselog (#647): nur Art und Längen, nie die Namen selbst.
  TRequestDiagnostics.Note('ctx', cContextCodes[FContext.Kind]);
  TRequestDiagnostics.Note('prefixLen', Length(FContext.Prefix));
  if FContext.Kind = TCompletionContextKind.Member then
  begin
    TRequestDiagnostics.Note('chainLen', Length(FContext.Names));
  end
  else if FContext.Kind = TCompletionContextKind.None then
  begin
    TRequestDiagnostics.Reason('noContext');
  end;
end;

procedure TListBuilder.AddUnits;
var
  mUnits: TArray<TCatalogUnit>;
  mUnit: TCatalogUnit;
  mCompiled: TCompiledUnit;
  mNames: TDictionary<string, Boolean>;
  mExclude: TCompletionExclusion;
  mUsed, mNamespaces: TArray<string>;
begin
  // Gruppen, Hinweise und Zirkelbezüge (#469); aus: alle Units als schlichte Liste (aus dem Katalog, auch verdrängte,
  // Speicher-Optimierung Phase 3).
  if FRequest.Settings.UsesDetails then
  begin
    TCompletionUses.Collect(FRequest, FContext, FCollector);
    Exit;
  end;
  mUnits := FRequest.Index.CatalogUnits;
  // T6: ohne die Units der Ausschlussliste, außer die Datei bindet sie schon ein.
  mExclude := FRequest.Settings.Exclude;
  mUsed := nil;
  mNamespaces := nil;
  if FRequest.Tree <> nil then
  begin
    mUsed := TUsesClauses.UsedUnits(FRequest.Tree.Tokens);
  end;
  if FRequest.Resolver <> nil then
  begin
    mNamespaces := FRequest.Resolver.Namespaces;
  end;
  mNames := TDictionary<string, Boolean>.Create;
  try
    for mUnit in mUnits do
    begin
      mNames.AddOrSetValue(UpperCase(mUnit.UnitName), True);
      if not mExclude.ExcludesUnit(mUnit.UnitName) or TUsesClauses.IsUsed(mUsed, mUnit.UnitName, mNamespaces) then
      begin
        FCollector.Add(mUnit.UnitName, mUnit.FileName, cKindModule, Default(TResolvedSymbol));
      end;
    end;
    // S3: dazu die Units nur als .dcu.
    for mCompiled in TCompletionUses.CompiledOnly(FRequest, mNames) do
    begin
      if not mExclude.ExcludesUnit(mCompiled.UnitName) or
        TUsesClauses.IsUsed(mUsed, mCompiled.UnitName, mNamespaces) then
      begin
        FCollector.Add(mCompiled.UnitName, mCompiled.FileName, cKindModule, Default(TResolvedSymbol));
      end;
    end;
  finally
    mNames.Free;
  end;
end;

procedure TListBuilder.AddMembers;
var
  mSite: TResolverMemberSite;
  mName: string;
begin
  // Nur passende Namen aufbauen (#616); der Filter gilt nur beim Sammeln, nicht für die Typprüfungen in Add.
  // Die Postfix-Vorlagen brauchen die Mitglieder (GetEnumerator).
  // Nach Ausdrücken (Liste[i]., (X as T)., P^.) über den Baum, nach einem Typnamen nur Klassenmitglieder (L3).
  mSite := TResolverMemberSite.Chain(FContext.Names, FContext.Offset);
  mSite.Called := FContext.Called;
  mSite.HasReceiver := FContext.HasReceiver;
  mSite.ReceiverEnd := FContext.ReceiverEnd;
  mSite.ReceiverNames := FContext.ReceiverNames;
  FCollector.SetNameFilter(True);
  // Stufe 2 (K5): dazu die Mitglieder, die hier nicht sichtbar sind (private, protected fremder Klassen).
  FRequest.Resolver.Candidates.CollectHiddenMembers := FRequest.More;
  try
    // Verweise (cref, CollectAt) nennen nach einem Typnamen auch dessen Instanzmitglieder: alle Mitglieder.
    if FPreset then
    begin
      FCandidates := FRequest.Resolver.Candidates.MemberCandidates(FRequest.Tree, FRequest.FileName,
        FContext.Names, FContext.Offset);
    end
    else
    begin
      FCandidates := FRequest.Resolver.Candidates.MemberCandidatesAt(FRequest.Tree, FRequest.FileName, mSite);
      FHiddenMembers := FRequest.Resolver.Candidates.HiddenMembers;
    end;
  finally
    FRequest.Resolver.Candidates.CollectHiddenMembers := False;
    FCollector.SetNameFilter(False);
  end;
  FCollector.AddCandidates(FCandidates);
  // Nach einer Unit, deren Name der Anfang weiterer Units der Stelle ist ("System."): deren Rest als Fortsetzung
  // (SysUtils, Generics.Collections), damit "System.SysUtils." erreichbar ist.
  for mName in FRequest.Resolver.Candidates.UnitContinuations(FRequest.Tree, FRequest.FileName, mSite) do
  begin
    FCollector.Add(mName, '', cKindModule, Default(TResolvedSymbol));
  end;
  FCollector.AddUnavailableMembers(FCandidates);
  // Helper aus nicht eingebundenen Units mit uses-Eintrag (#456), wie Symbole bei #180.
  FCollector.AddHelpersFromOtherUnits(FRequest.Resolver.Candidates.ReceiverTypesAt(FRequest.Tree,
    FRequest.FileName, mSite));
end;

procedure TListBuilder.AddInherited;
begin
  // Nach "inherited " nur Methoden der Vorfahren (#31).
  FCollector.SetNameFilter(True);
  try
    FCandidates := FRequest.Resolver.Candidates.InheritedCandidates(FRequest.Tree, FRequest.FileName,
      FContext.Offset);
  finally
    FCollector.SetNameFilter(False);
  end;
  // Vollständiger Aufruf mit den eigenen Parametern zuerst (#482).
  if FRequest.Settings.InheritedCall then
  begin
    TCompletionInheritedCalls.Add(FRequest, FContext, FCollector, FCandidates);
  end;
  FCollector.AddCandidates(FCandidates);
end;

procedure TListBuilder.AddUnitNames(AOwn: Boolean);
var
  mName: string;
  mMatch: TUsesMatch;
  mItem: TCompletionItem;
begin
  // An Typpositionen, nach "raise", in Attributklammern und bei Typargumenten bleibt es bei den gefilterten Typen.
  if FContext.Filter <> TCompletionFilter.Any then
  begin
    Exit;
  end;
  // Ohne Quelle (Unit-Name, kein Symbol). Wie im uses-Abschnitt passt das Getippte auch ab einem späteren
  // Namensteil ("SysU" findet System.SysUtils); usesFilter nennt dem Plugin diesen Teil.
  for mName in FRequest.Resolver.Candidates.ScopeUnitNames(AOwn) do
  begin
    if not TCompletionUses.Match(mName, FContext.Prefix, nil, FRequest.Matching, mMatch) then
    begin
      Continue;
    end;
    mItem := Default(TCompletionItem);
    mItem.Name := mName;
    mItem.Kind := cKindModule;
    // Der Editor filtert selbst nach dem getippten Wort; ohne passenden Anfang bekommt er es als filterText.
    if (FRequest.Matching = TCompletionMatching.Fuzzy) and not mName.StartsWith(FContext.Prefix, True) then
    begin
      mItem.FilterText := FContext.Prefix;
    end;
    if not SameText(mMatch.Filter, mName) then
    begin
      mItem.UsesFilter := mMatch.Filter;
    end;
    FCollector.AddItem(mItem, mMatch.Score);
  end;
end;

procedure TListBuilder.AddScope;
begin
  // Eigener Gültigkeitsbereich zuerst (#616): lokal, Self, eigene Unit; dann die Units aus uses.
  FCollector.SetNameFilter(True);
  try
    FCandidates := FRequest.Resolver.Candidates.OwnScopeCandidates(FRequest.Tree, FRequest.FileName,
      FContext.Offset);
  finally
    FCollector.SetNameFilter(False);
  end;
  FCollector.AddCandidates(FCandidates);
  FCollector.MarkUsedShadows;
  AddUnitNames(True);
  FCollector.SendStage;
  FCollector.SetNameFilter(True);
  try
    // Mit Eingabe auch die Bezeichner von System ohne Quelltext (#880): Assigned, SetLength, Integer ... Ohne
    // Eingabe nicht, die Liste ist dann ohnehin unvollständig (Incomplete); auf Stufe 2 (K5) auch ohne Eingabe.
    FCandidates := FRequest.Resolver.Candidates.UsedScopeCandidates((FContext.Prefix <> '') or FRequest.More);
  finally
    FCollector.SetNameFilter(False);
  end;
  FCollector.AddCandidates(FCandidates);
  // Gleichnamige Bezeichner aus anderen Units direkt hinter der aktiven Variante (#475).
  FCollector.AddSameNameVariants;
  AddUnitNames(False);
end;

procedure TListBuilder.AddImports;
begin
  // Danach die nicht eingebundenen Units; auf Stufe 2 (K5) ohne Mindestlänge des Anfangs.
  FCollector.SendStage;
  if FRequest.More or (Length(FContext.Prefix) >= cCompletionMinImportPrefix) then
  begin
    FCollector.AddFromOtherUnits;
    // Typen aus den Packages der IDE, die der Index nicht kennt (Units ohne Quelltext).
    FCollector.AddIdeTypes;
  end
  else if FContext.Attribute then
  begin
    // Bekannte Attribute (DUnitX, JSON) schon nach "[" mit uses-Eintrag (#465).
    FCollector.AddFromOtherUnits(TCompletionAttributes.KnownClassNames);
  end
  else if FContext.Exceptions then
  begin
    // Gängige Exception-Klassen schon nach "raise " bzw. "on E: " mit uses-Eintrag (#483).
    FCollector.AddFromOtherUnits(ExceptionImportNames(FRequest, FContext));
  end;
  FCollector.AddUnavailable;
  FCollector.AddKeywords(KeywordsAt(FContext));
end;

procedure TListBuilder.AddNamed;
begin
  if FContext.Kind = TCompletionContextKind.Member then
  begin
    AddMembers;
  end
  else if FContext.Filter = TCompletionFilter.InheritedCall then
  begin
    AddInherited;
  end
  else if (FContext.Filter = TCompletionFilter.Any) and TCompletionContexts.OnlyKeywords(FContext.Spot) then
  begin
    // Klassenkopf, hinter einem Routinenkopf, in einer property-Deklaration: Dort gilt kein Bezeichner, also auch
    // keiner aus nicht eingebundenen Units, nur die Wörter der Stelle (hinter read bzw. write ist es keine solche
    // Stelle, die Felder und Methoden kommen dort weiter).
    FCollector.AddKeywords(KeywordsAt(FContext));
  end
  else
  begin
    AddScope;
    AddImports;
  end;
end;

function TListBuilder.Finish: TCompletionItems;
var
  mPostfix: TArray<TCompletionItem>;
begin
  // Postfix-Vorlagen stehen immer hinter den echten Mitgliedern.
  mPostfix := nil;
  if (FContext.Kind = TCompletionContextKind.Member) and FPostfix.Enabled and (FRequest.Text <> '') then
  begin
    mPostfix := TCompletionPostfix.Items(FRequest, FContext, FCandidates, FPostfix);
  end;
  Result := Default(TCompletionItems);
  Result.Items := FCollector.Finish(Result.Incomplete);
  if FContext.Generic then
  begin
    Result.Items := TCompletionGenerics.Apply(FRequest, FContext, FGenericOwner, Result.Items);
    // Apply hängt fehlende Grundtypen hinten an (string, Variant …): gebräuchliche wieder nach vorn.
    if TCompletionCommonTypes.Applies(FContext) then
    begin
      Result.Items := TCompletionCommonTypes.Order(Result.Items, FContext.Prefix);
    end;
  end;
  if FContext.Attribute then
  begin
    Result.Items := TCompletionAttributes.Apply(FRequest, FContext, Result.Items);
  end;
  if FContext.Exceptions then
  begin
    // Platzhalter wie bei den Postfix-Vorlagen nach snippetSupport des Clients.
    Result.Items := TCompletionExceptions.Apply(FRequest, FContext, FPostfix.Snippet, Result.Items);
  end;
  Result.Items := Result.Items + mPostfix;
  // Stufe 2 (K5): nicht sichtbare Mitglieder markiert ganz am Ende.
  Result.Items := Result.Items + FCollector.HiddenItems(FHiddenMembers);
end;

function TListBuilder.Build: TCompletionItems;
var
  mExpected: string;
begin
  if not FPreset then
  begin
    FContext := TCompletionContexts.Analyze(FRequest.Tree, FRequest.Position);
  end;
  PrepareGeneric;
  PrepareFilters;
  NoteDiagnostics;
  mExpected := '';
  // Eine vorgegebene Stelle (cref in XMLDoc) erwartet keinen Typ; der Baum sieht dort nur den Kommentar.
  if not FPreset and (FContext.Kind in [TCompletionContextKind.Member, TCompletionContextKind.Scope]) then
  begin
    mExpected := TCompletionContexts.ExpectedType(FRequest.Resolver, FRequest.Tree, FRequest.FileName,
      FRequest.Position);
  end;
  // Viele Auflösungen auf demselben Baum: einmal auswerten. Hat Handle den Baum schon
  // gepinnt, zählt das nur hoch.
  if FRequest.Tree <> nil then
  begin
    FRequest.Resolver.PinTree(FRequest.Tree, FRequest.FileName);
  end;
  FCollector := TCompletionCollector.Create(FRequest, FContext, mExpected, FOnPartial);
  try
    if FContext.Attribute then
    begin
      FCollector.SetAdmit(TCompletionAttributes.Admit(FRequest.Resolver));
    end;
    if FContext.Exceptions then
    begin
      FCollector.SetAdmit(TCompletionExceptions.Admit(FRequest.Resolver));
    end;
    if FContext.Kind = TCompletionContextKind.UsesClause then
    begin
      AddUnits;
    end
    else if FContext.Kind in [TCompletionContextKind.Member, TCompletionContextKind.Scope] then
    begin
      AddNamed;
    end;
    Result := Finish;
  finally
    FreeAndNil(FCollector);
    if FRequest.Tree <> nil then
    begin
      FRequest.Resolver.UnpinTree;
    end;
  end;
end;

{ TCompletionLists }

class function TCompletionLists.Collect(ARequest: TCompletionRequest; const APostfix: TPostfixOptions;
  const AOnPartial: TCompletionPartialProc): TCompletionItems;
var
  mBuilder: TListBuilder;
begin
  mBuilder := TListBuilder.Create(ARequest, APostfix, AOnPartial);
  try
    Result := mBuilder.Build;
  finally
    mBuilder.Free;
  end;
end;

class function TCompletionLists.Collect(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree;
  const AFileName: string; const APosition: TTextPosition; AMatching: TCompletionMatching): TCompletionItems;
var
  mRequest: TCompletionRequest;
  mPostfix: TPostfixOptions;
begin
  mPostfix := TPostfixOptions.Default;
  mPostfix.Enabled := False;
  mRequest := TCompletionRequest.Create('', AFileName, APosition);
  try
    mRequest.Tree := ATree;
    mRequest.Resolver := AResolver;
    mRequest.Index := AIndex;
    mRequest.Matching := AMatching;
    Result := Collect(mRequest, mPostfix, nil);
  finally
    mRequest.Free;
  end;
end;

class function TCompletionLists.Collect(AResolver: TNameResolver; const AIndex: ISymbolIndex; ATree: TSyntaxTree;
  const AFileName: string; const APosition: TTextPosition): TCompletionItems;
begin
  Result := Collect(AResolver, AIndex, ATree, AFileName, APosition, TCompletionMatching.Fuzzy);
end;

class function TCompletionLists.CollectAt(ARequest: TCompletionRequest;
  const AContext: TCompletionContext): TCompletionItems;
var
  mPostfix: TPostfixOptions;
  mBuilder: TListBuilder;
begin
  mPostfix := TPostfixOptions.Default;
  mPostfix.Enabled := False;
  mBuilder := TListBuilder.Create(ARequest, mPostfix, nil);
  try
    mBuilder.Preset(AContext);
    Result := mBuilder.Build;
  finally
    mBuilder.Free;
  end;
end;

end.
