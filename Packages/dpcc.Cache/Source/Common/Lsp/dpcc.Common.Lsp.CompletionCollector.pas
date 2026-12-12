unit dpcc.Common.Lsp.CompletionCollector;

// Sammler der allgemeinen Vervollständigung: vorher 13
// verschachtelte Routinen in TCompletionLists.Collect mit 18 geteilten Variablen. Jeder Eintrag entsteht aus
// Name, Detail, Art, Strafpunkten und dem aufgelösten Symbol; Quelle und Merkmale kommen aus dem Symbol,
// nicht aus geteiltem Zustand. Bewertet wird nach Treffer (unscharf oder Anfang), Strafpunkten für die
// Gruppen (eingebunden, Schlüsselwörter, Projekt-Import, Bibliotheks-Import, nicht verfügbar), dann nach
// Reihenfolge der Gültigkeitsbereiche; passende Einträge zum erwarteten Typ (#417) kommen zuerst. In Anweisungen
// mit getipptem Anfang gilt davor die Regel der Vorauswahl im Plugin (MarkLeads): das Schlüsselwort, das an der
// Stelle folgt, vor allem; eigener Bereich vor anderen Units; ab zwei Zeichen die Schreibweise. An Typ-Stellen
// stehen gebräuchliche Grundtypen (Integer, string, Boolean …) vor gleich guten Treffern (TCompletionCommonTypes).
// Gestaffelt (#616) gibt SendStage den bisherigen Stand an den Aufrufer weiter.
// Ausschlussliste (T6, completion.exclude): Was nur über einen neuen uses-Eintrag erreichbar wäre (Importe, IDE-Typen,
// Helper-Mitglieder, gleichnamige Varianten, Units einer Typkonvertierung), fällt weg, wenn die Liste seine Unit oder
// das Symbol nennt. Einträge aus schon eingebundenen Units und Mitglieder nach "." bleiben.
//
// Aufgeteilt am 12.12.2026 (reine Verschiebung): Arten, Strafpunkte, Trefferwert und Reihenfolge der Liste in
// dpcc.Common.Lsp.CompletionCollector.Ranking, erwarteter Typ und Typkonvertierung in
// dpcc.Common.Lsp.CompletionCollector.ExpectedType, Vorfahrenkette in
// dpcc.Common.Lsp.CompletionCollector.Ancestry, Vorschläge aus anderen Units in
// dpcc.Common.Lsp.CompletionCollector.OtherUnits. Was davon öffentlich war, steht hier weiter unter
// demselben Namen (Alias bzw. Weiterleitung), damit die Nutzer unverändert übersetzen.
//
// Root-Unit statt Internals: Der Sammler braucht TCompletionItem aus dpcc.Common.Lsp.CompletionRequest,
// und Internals dürfen das eigene Root nicht importieren (docs/Architektur.md, Importregeln).

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.IdeTypes,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector.Ranking,
  dpcc.Common.Lsp.CompletionCollector.ExpectedType,
  dpcc.Common.Lsp.CompletionCollector.Ancestry,
  dpcc.Common.Lsp.CompletionCollector.OtherUnits;

const
  // CompletionItemKind (dpcc.Common.Lsp.CompletionCollector.Ranking)
  cKindMethod = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindMethod;
  cKindFunction = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindFunction;
  cKindConstructor = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindConstructor;
  cKindField = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindField;
  cKindVariable = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindVariable;
  cKindClass = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindClass;
  cKindInterface = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindInterface;
  cKindModule = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindModule;
  cKindProperty = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindProperty;
  cKindEnum = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindEnum;
  cKindEnumMember = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindEnumMember;
  cKindConstant = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindConstant;
  cKindStruct = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindStruct;
  cKindKeyword = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindKeyword;
  cKindSnippet = dpcc.Common.Lsp.CompletionCollector.Ranking.cKindSnippet;
  /// <summary>Abzüge vom Trefferwert, die die Gruppenreihenfolge festlegen: eingebunden vor
  /// Schlüsselwörtern vor Projekt-Import vor Bibliotheks-Import vor nicht verfügbaren Einträgen.</summary>
  cPenaltyKeyword = dpcc.Common.Lsp.CompletionCollector.Ranking.cPenaltyKeyword;
  cPenaltyProjectImport = dpcc.Common.Lsp.CompletionCollector.Ranking.cPenaltyProjectImport;
  cPenaltyLibraryImport = dpcc.Common.Lsp.CompletionCollector.Ranking.cPenaltyLibraryImport;
  cPenaltyUnavailable = dpcc.Common.Lsp.CompletionCollector.Ranking.cPenaltyUnavailable;
  /// <summary>"+ Unit" für TList bzw. TList&lt;T&gt;, wenn das "&lt;" dahinter nicht dazu passt (L1).</summary>
  cPenaltyArityMismatch = dpcc.Common.Lsp.CompletionCollector.Ranking.cPenaltyArityMismatch;
  /// <summary>Typen im Index (#31: Filter nach "class(", ":", "is", "as").</summary>
  cIndexTypeKinds = dpcc.Common.Lsp.CompletionCollector.Ranking.cIndexTypeKinds;
  /// <summary>Höchstzahl der Einträge einer Antwort (TLspCompletion.cMaxItems).</summary>
  cCompletionMaxItems = 1000;
  /// <summary>Höchstzahl der Vorschläge aus nicht eingebundenen Units (TLspCompletion.cMaxImportItems).</summary>
  cCompletionMaxImportItems = 200;
  /// <summary>So viele Zeichen muss der Name haben, bevor nicht eingebundene Units mitsuchen.</summary>
  cCompletionMinImportPrefix = 2;
  /// <summary>Höchstzahl der Einträge auf Stufe 2 der Liste (K5, zweites Strg+Leertaste); gilt, wenn
  /// CompletionMaxItems nicht ohnehin höher liegt.</summary>
  cCompletionMaxItemsMore = 5000;
  /// <summary>Höchstzahl der Vorschläge aus nicht eingebundenen Units auf Stufe 2 der Liste (K5).</summary>
  cCompletionMaxImportItemsMore = 1000;

var
  /// <summary>Höchstzahl der Einträge einer Antwort im laufenden Prozess; Vorgabe cCompletionMaxItems. Nur
  /// dpcc.LspServer.exe hebt sie für RAD Studio an: DelphiLSP schickt der IDE die ganze Liste (gemessen 27.11.2026:
  /// 2475 Bezeichner, 2381 Units), bei 1000 fehlten etwa alle Units ab „S“.</summary>
  CompletionMaxItems: Integer = cCompletionMaxItems;

type
  /// <summary>Vorfilter für Kandidaten und Symbole aus anderen Units (#465: nur Attributklassen).</summary>
  TCompletionAdmitFunc = dpcc.Common.Lsp.CompletionCollector.OtherUnits.TCompletionAdmitFunc;

  TScoredItem = dpcc.Common.Lsp.CompletionCollector.Ranking.TScoredItem;
  TScoredItemComparer = dpcc.Common.Lsp.CompletionCollector.Ranking.TScoredItemComparer;

  TTypeFamily = dpcc.Common.Lsp.CompletionCollector.ExpectedType.TTypeFamily;

  /// <summary>Übliche Umwandlung eines Werts in den erwarteten Typ (#490): Text mit dem Ausdruck, benötigte
  /// Units; Lossy bei Gleitkomma nach Ganzzahl (dann ohne Text, nur der Hinweis auf Round und Trunc).</summary>
  TTypeConversion = dpcc.Common.Lsp.CompletionCollector.ExpectedType.TTypeConversion;

  /// <summary>Wurzel der Vorfahrenkette für den Vorfilter (L3): Exception nach raise und on, TCustomAttribute in
  /// Attributklammern.</summary>
  TCompletionAncestryKind = dpcc.Common.Lsp.CompletionCollector.Ancestry.TCompletionAncestryKind;

  /// <summary>Klasse bzw. Typ-Alias oberster Ebene aus dem Katalog samt Unit (L4): Damit bestimmt die
  /// Nachbearbeitung der Listen nach raise, on und in Attributklammern Art, Klasse und Vorfahren eines Eintrags,
  /// ohne seine Unit nachzuladen.</summary>
  TCompletionCatalogType = dpcc.Common.Lsp.CompletionCollector.Ancestry.TCompletionCatalogType;

  /// <summary>Vorfahrenkette für den Vorfilter bei raise und Attributen (L3), nur über Katalog und IDE-Typen;
  /// siehe dpcc.Common.Lsp.CompletionCollector.Ancestry.</summary>
  TCompletionAncestry = dpcc.Common.Lsp.CompletionCollector.Ancestry.TCompletionAncestry;

  TCompletionCollector = class
  private
    // Nicht besessen.
    FRequest: TCompletionRequest;
    FContext: TCompletionContext;
    FExpected: string;
    FOwnUnit: string;
    FOnPartial: TCompletionPartialProc;
    FList: TList<TScoredItem>;
    // Gestaffelt (#616): schon gesendete Einträge und ihre Namen.
    FSentNames: TDictionary<string, Boolean>;
    FSent: Integer;
    FTruncated: Boolean;
    FImportsCapped: Boolean;
    FAnyFits: Boolean;
    // Erwarteter Typ (#417) und Typkonvertierung (#490) mit gemerkten Nachfahren, Grundtypen und uses.
    FTypeFits: TCompletionTypeFits;
    FAdmit: TCompletionAdmitFunc;
    // Vorfahrenkette für den Vorfilter (L3); nil, bis sie gebraucht wird.
    FAncestry: TCompletionAncestry;
    // Ausschlussliste (T6) der Anfrage, einmal kopiert (übersetzt beim Lesen der Einstellungen).
    FExclude: TCompletionExclusion;
    function MemberFits(const AMember: TResolvedSymbol): Boolean;
    /// <summary>Vorfahrenkette passend zum Vorfilter: raise/on bzw. Attributklammer wie in TListBuilder.Build;
    /// nil an anderen Stellen.</summary>
    function Ancestry: TCompletionAncestry;
    /// <summary>Vorschläge aus anderen Units über Liste, Vorfilter und Add dieses Sammlers (TCompletionOtherUnits);
    /// der Aufrufer gibt frei.</summary>
    function CreateOtherUnits: TCompletionOtherUnits;
    /// <summary>Reihenfolge in Anweisungen mit getipptem Anfang (TScoredItem.Lead), wie die Vorauswahl im Plugin:
    /// vorzuwählende Schlüsselwörter der Stelle (Preselect) vor allem; dann der genaue Treffer; dann Namen, die mit
    /// dem Getippten beginnen, die des eigenen Bereichs (lokal, Parameter, Self, eigene Unit, with) vor denen
    /// anderer Units; ab zwei Zeichen zuerst die mit gleicher Schreibweise, dahinter ein Schlüsselwort der Stelle,
    /// das genau so beginnt, dann die übrigen Anfänge; zuletzt alles andere (unscharfe Treffer, Importe, nicht
    /// verfügbare). Bei einem Buchstaben zählt die Schreibweise nicht ("t": Tag vor test). Sonst Lead 0 für alle.
    /// </summary>
    procedure MarkLeads;
    function TakeStage(AStaged: Boolean): TArray<TCompletionItem>;
    /// <summary>Höchstzahl der Einträge der Antwort: auf Stufe 2 (K5) großzügiger.</summary>
    function MaxItems: Integer;
    /// <summary>Höchstzahl der Vorschläge aus nicht eingebundenen Units: auf Stufe 2 (K5) großzügiger.</summary>
    function ImportCap: Integer;
  public
    /// <summary>ARequest liefert Baum, Resolver, Index, Datei und Matching; AExpected ist der erwartete Typ
    /// (#417), '' ohne. AOnPartial bekommt die Teilergebnisse von SendStage; nil = alles in Finish.</summary>
    constructor Create(ARequest: TCompletionRequest; const AContext: TCompletionContext; const AExpected: string;
      const AOnPartial: TCompletionPartialProc);
    destructor Destroy; override;
    /// <summary>Ein Eintrag AName; Quelle (FileName, SelectionRange) und Merkmale aus ASymbol, dessen Name ''
    /// „kein Symbol“ bedeutet (Schlüsselwörter, Units). False, wenn AName nicht zum Getippten passt.</summary>
    function Add(const AName, ADetail: string; AKind: Integer; const ASymbol: TResolvedSymbol): Boolean; overload;
    /// <summary>Wie oben, APenalty vom Trefferwert abgezogen.</summary>
    function Add(const AName, ADetail: string; AKind, APenalty: Integer;
      const ASymbol: TResolvedSymbol): Boolean; overload;
    /// <summary>Wie oben, mit weiteren Änderungen beim Annehmen (uses-Eintrag).</summary>
    function Add(const AName, ADetail: string; AKind, APenalty: Integer; const ASymbol: TResolvedSymbol;
      const AEdits: TArray<TRuleEdit>): Boolean; overload;
    /// <summary>Fertiger Eintrag mit eigener Punktzahl (uses-Abschnitt, #469); kein Abgleich mit dem Getippten.
    /// </summary>
    procedure AddItem(const AItem: TCompletionItem; AScore: Integer);
    /// <summary>Letzten Eintrag als nicht verfügbar markieren (#476).</summary>
    procedure MarkLastUnavailable;
    /// <summary>Kandidaten des Resolvers; an Typpositionen (#31) nur Typen.</summary>
    procedure AddCandidates(const ACandidates: TArray<TResolvedSymbol>);
    /// <summary>Mitglieder aus nicht geltenden Zweigen der Typen, deren Mitglieder AMembers schon zeigt (#476):
    /// abgeschwächt am Ende, wie die übrigen nicht verfügbaren Einträge.</summary>
    procedure AddUnavailableMembers(const AMembers: TArray<TResolvedSymbol>);
    /// <summary>Deklarationen der eigenen und eingebundener Units, die nur unter anderen Bedingungen existieren
    /// (#476): ans Ende, mit Bedingung und als nicht verfügbar markiert.</summary>
    procedure AddUnavailable;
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
    /// <summary>Schlüsselwörter (#31) mit PenaltyKeyword; am Anfang einer Deklaration (DeclarationStart des
    /// Kontexts) und in Anweisungen die Wörter, die an der Stelle folgen (LeadWords), tragen Preselect, wenn ihr
    /// Name mit dem Getippten beginnt. Ein Wort, das so beginnt und einen Wert des erwarteten Typs einleitet
    /// (not bei Boolean), passt zu ihm (Fits).</summary>
    procedure AddKeywords(const AWords: TArray<string>);
    /// <summary>Namen des eigenen Bereichs, die gleichnamige Deklarationen aus uses verdecken (#488): vor dem
    /// Senden der ersten Stufe vermerken, die zweite bringt diese Namen nicht mehr.</summary>
    procedure MarkUsedShadows;
    /// <summary>Vorfilter des Resolvers nach dem Getippten an (#616) bzw. aus.</summary>
    procedure SetNameFilter(AOn: Boolean);
    /// <summary>Nur Kandidaten (AddCandidates) und Symbole anderer Units (AddFromOtherUnits), für die AAdmit
    /// True liefert; nil = alle. Vor dem Kürzen auf die Höchstzahl, damit passende nicht wegfallen.</summary>
    procedure SetAdmit(const AAdmit: TCompletionAdmitFunc);
    /// <summary>Teilergebnis senden (#616); ohne AOnPartial bleibt alles für Finish liegen.</summary>
    procedure SendStage;
    /// <summary>Rest der Liste, sortiert und gekürzt. AIncomplete nur, wenn beim Weitertippen etwas dazukommen
    /// kann (#616): gekürzt, Importe gekappt oder noch nicht gesucht (zu kurzer Name).</summary>
    function Finish(out AIncomplete: Boolean): TArray<TCompletionItem>;
    /// <summary>Stufe 2 der Liste (K5): Einträge für die nicht sichtbaren Mitglieder AMembers, sortiert, jeder mit
    /// seiner Sichtbarkeit in Hidden und ohne erwarteten Typ; ohne die Namen, die die Antwort schon hat. Nach Finish
    /// aufrufen und hinter alle übrigen Einträge hängen.</summary>
    function HiddenItems(const AMembers: TArray<TResolvedSymbol>): TArray<TCompletionItem>;
    /// <summary>Passt ein Wert wie ASymbol zum erwarteten Typ? Dieselbe Prüfung wie für Fits der Einträge (#417);
    /// False ohne erwarteten Typ. Für die Kettenvorschläge (K7).</summary>
    function SymbolFits(const ASymbol: TResolvedSymbol): Boolean;
    /// <summary>Erwarteter Typ der Liste (#417); '' ohne.</summary>
    property Expected: string read FExpected;
  end;

  /// <summary>Gebräuchliche Grundtypen an Typ-Stellen; siehe dpcc.Common.Lsp.CompletionCollector.Ranking.
  /// </summary>
  TCompletionCommonTypes = dpcc.Common.Lsp.CompletionCollector.Ranking.TCompletionCommonTypes;

/// <summary>CompletionItemKind des LSP zur Symbolart.</summary>
function CompletionKindOf(AKind: TIndexSymbolKind): Integer;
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
/// <summary>Eintrag aus dem nächsten Gültigkeitsbereich: lokal, Parameter, eigenes Mitglied (nicht geerbt)
/// oder eigene Unit; solche Einträge fallen beim Kürzen auf MaxItems nie heraus.</summary>
function IsNearItem(const AItem: TCompletionItem): Boolean;
/// <summary>Typname für den Vergleich: ohne Leerzeichen und Unit-Präfix, klein.</summary>
function PlainType(const AType: string): string;
/// <summary>Familie eingebauter Typen für die Zuweisungsverträglichkeit (#417).</summary>
function TypeFamily(const APlain: string): TTypeFamily;
/// <summary>Ein Wert vom Typ AActual passt zu AExpected: gleich, gleiche Familie eingebauter Typen,
/// Integer zu Gleitkomma, Char zu String. ACheckDescent: Beides sind keine eingebauten Typen; ob AActual
/// von AExpected abstammt, muss die Namensauflösung klären.</summary>
function TypeFits(const AActual, AExpected: string; out ACheckDescent: Boolean): Boolean;
/// <summary>Umwandlung von AExpression (Typ AActual, nach Aliasen) in AExpected (#490): Zahl, Boolean,
/// TDateTime/TDate/TTime und Aufzählung (AEnumType, '' sonst) nach string; string nach Ganzzahl und
/// Gleitkomma. AHelper: Helper-Stil (X.ToString), wo es ihn gibt. False ohne Umwandlung und ohne Hinweis.</summary>
function TypeConversion(const AActual, AExpected, AEnumType, AExpression: string; AHelper: Boolean;
  out AResult: TTypeConversion): Boolean;
/// <summary>Punktzahl von AName; TFuzzyMatch.cNoMatch, wenn er nicht passt.</summary>
function MatchScore(const AName, APrefix: string; AMatching: TCompletionMatching): Integer;
/// <summary>Vorfilter des Resolvers (#616): nur Namen, die zu APrefix passen. GetEnumerator bleibt, weil die
/// Postfix-Vorlagen daran erkennen, ob der Typ aufzählbar ist; Add verwirft ihn ohne Treffer wieder.</summary>
function PrefixFilter(const APrefix: string; AMatching: TCompletionMatching): TCandidateNameFilter;

implementation

uses
  dpcc.Common.Documents.Contract,
  System.Math,
  System.StrUtils,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.FuzzyMatch;

// Weiterleitungen an die ausgelagerten Units: Die Nutzer finden die Routinen weiter unter diesem Unit-Namen.

function CompletionKindOf(AKind: TIndexSymbolKind): Integer;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ranking.CompletionKindOf(AKind);
end;

function IdeTypeOfItem(ARequest: TCompletionRequest; const AItem: TCompletionItem;
  out AType: TIdeTypeEntry): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ancestry.IdeTypeOfItem(ARequest, AItem, AType);
end;

function LoadedItemSymbol(ARequest: TCompletionRequest; AUnits: TDictionary<string, TUnitIndex>;
  const AItem: TCompletionItem; out ASymbol: TResolvedSymbol): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ancestry.LoadedItemSymbol(ARequest, AUnits, AItem, ASymbol);
end;

function LoadedTypeSymbol(const AIndex: ISymbolIndex; const AType: TCompletionCatalogType;
  out ASymbol: TResolvedSymbol): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ancestry.LoadedTypeSymbol(AIndex, AType, ASymbol);
end;

function IsNearItem(const AItem: TCompletionItem): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ranking.IsNearItem(AItem);
end;

function PlainType(const AType: string): string;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.ExpectedType.PlainType(AType);
end;

function TypeFamily(const APlain: string): TTypeFamily;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.ExpectedType.TypeFamily(APlain);
end;

function TypeFits(const AActual, AExpected: string; out ACheckDescent: Boolean): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.ExpectedType.TypeFits(AActual, AExpected, ACheckDescent);
end;

function TypeConversion(const AActual, AExpected, AEnumType, AExpression: string; AHelper: Boolean;
  out AResult: TTypeConversion): Boolean;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.ExpectedType.TypeConversion(AActual, AExpected, AEnumType,
    AExpression, AHelper, AResult);
end;

function MatchScore(const AName, APrefix: string; AMatching: TCompletionMatching): Integer;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ranking.MatchScore(AName, APrefix, AMatching);
end;

function PrefixFilter(const APrefix: string; AMatching: TCompletionMatching): TCandidateNameFilter;
begin
  Result := dpcc.Common.Lsp.CompletionCollector.Ranking.PrefixFilter(APrefix, AMatching);
end;

{ TCompletionCollector }

constructor TCompletionCollector.Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  const AExpected: string; const AOnPartial: TCompletionPartialProc);
begin
  inherited Create;
  FRequest := ARequest;
  FContext := AContext;
  FExpected := AExpected;
  FOnPartial := AOnPartial;
  FExclude := ARequest.Settings.Exclude;
  // Name der eigenen Unit für die Bereichsstufe (#488).
  FOwnUnit := '';
  if ARequest.Tree <> nil then
  begin
    FOwnUnit := TUsesClauses.OwnName(ARequest.Tree.Tokens);
  end;
  FTypeFits := TCompletionTypeFits.Create(ARequest, AContext, FOwnUnit, FExclude);
  FSentNames := TDictionary<string, Boolean>.Create;
  FList := TList<TScoredItem>.Create(TScoredItemComparer.Create);
end;

destructor TCompletionCollector.Destroy;
begin
  FAncestry.Free;
  FList.Free;
  FSentNames.Free;
  FTypeFits.Free;
  inherited;
end;

function TCompletionCollector.MemberFits(const AMember: TResolvedSymbol): Boolean;
begin
  Result := FTypeFits.MemberFits(AMember, FExpected);
end;

/// <summary>Bereichsstufe (#488) für einen Eintrag aus AMember; 0 ohne Symbol oder nach einem Punkt.</summary>
function ScopeOf(ACollector: TCompletionCollector; const AMember: TResolvedSymbol; out AUnitName: string): Integer;
begin
  AUnitName := '';
  // Bereichsstufe nur im Gültigkeitsbereich, nicht nach einem Punkt (#488).
  Result := 0;
  if (ACollector.FContext.Kind <> TCompletionContextKind.Scope) or (AMember.Name = '') then
  begin
    Exit;
  end;
  if AMember.WithOrigin <> '' then
  begin
    // Mitglied eines with-Objekts (#481), auch wenn es zur eigenen Klasse gehört (with Self do); abgeschaltet
    // ohne Angabe statt einer falschen.
    if ACollector.FRequest.Settings.WithOrigin then
    begin
      Result := 6;
    end;
  end
  else if AMember.Kind = TResolvedKind.Local then
  begin
    if AMember.IsParameter then
    begin
      Result := 2;
    end
    else
    begin
      Result := 1;
    end;
  end
  else if AMember.Container <> '' then
  begin
    Result := 3;
  end
  else if (ACollector.FOwnUnit <> '') and SameText(AMember.UnitName, ACollector.FOwnUnit) then
  begin
    Result := 4;
  end
  else
  begin
    Result := 5;
    AUnitName := AMember.UnitName;
  end;
end;

const
  /// <summary>Sichtbarkeit von Mitgliedern als Wort wie im Quelltext (data.visibility, auf Stufe 2 auch data.hidden);
  /// '' für public und published.</summary>
  cMemberVisibilityWords: array[TIndexVisibility] of string = ('', '', 'protected', 'strict protected', 'private',
    'strict private');

/// <summary>Merkmale und Quelle des Eintrags aus ASymbol: gebundene Typparameter, Bereich, Überladungen.</summary>
procedure FillFromSymbol(ACollector: TCompletionCollector; const ASymbol: TResolvedSymbol;
  var AItem: TCompletionItem);
var
  mBinding, mParams, mUnitName: string;
  mRange: TTextRange;
begin
  // Gebundene Typparameter (#450): FItems: TObjectList<TKunde> zeigt Add(const Value: TKunde), ohne Unit davor.
  for mBinding in ASymbol.Bindings do
  begin
    AItem.Bindings := AItem.Bindings + [Copy(mBinding, 1, Pos('=', mBinding)) +
      ACollector.FRequest.Resolver.Queries.UnqualifyType(Copy(mBinding, Pos('=', mBinding) + 1, MaxInt),
      ACollector.FOwnUnit)];
  end;
  // Wo die Deklaration steht, für completionItem/resolve.
  AItem.SourceFile := ASymbol.FileName;
  AItem.SourcePosition := ASymbol.SelectionRange.StartPos;
  AItem.Container := ASymbol.Container;
  AItem.Depth := ASymbol.Depth;
  AItem.IsHelper := ASymbol.IsHelper;
  // Sichtbarkeit von Mitgliedern für die Marke am Eintrag; public und published ohne.
  if ASymbol.Container <> '' then
  begin
    AItem.Visibility := cMemberVisibilityWords[ASymbol.Visibility];
  end;
  AItem.HasParameters := ASymbol.MaxArgs > 0;
  // Veraltet (deprecated, auch mit Grund): Die Liste markiert den Eintrag (tags [1]).
  AItem.Deprecated := IndexText('deprecated', ASymbol.Directives) >= 0;
  AItem.Condition := ASymbol.Condition;
  AItem.VariantBranch := ASymbol.VariantBranch;
  AItem.Scope := ScopeOf(ACollector, ASymbol, mUnitName);
  AItem.UnitName := mUnitName;
  AItem.Hides := ASymbol.Hides;
  if AItem.Scope = 6 then
  begin
    AItem.WithOrigin := ASymbol.WithOrigin;
    AItem.WithShadows := ASymbol.WithShadows;
  end;
  for mParams in ASymbol.VariantParams do
  begin
    if mParams <> '' then
    begin
      AItem.HasParameters := True;
    end;
  end;
  for mRange in ASymbol.Overloads do
  begin
    AItem.Overloads := AItem.Overloads + [mRange.StartPos];
  end;
end;

function TCompletionCollector.Add(const AName, ADetail: string; AKind: Integer;
  const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := Add(AName, ADetail, AKind, 0, ASymbol, nil);
end;

function TCompletionCollector.Add(const AName, ADetail: string; AKind, APenalty: Integer;
  const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := Add(AName, ADetail, AKind, APenalty, ASymbol, nil);
end;

function TCompletionCollector.Add(const AName, ADetail: string; AKind, APenalty: Integer;
  const ASymbol: TResolvedSymbol; const AEdits: TArray<TRuleEdit>): Boolean;
var
  mScored, mConverted: TScoredItem;
begin
  // Jeder Eintrag frisch: Nichts bleibt vom vorigen stehen, z. B. HasTextEdit und TextEdit
  // (im Plugin löschte das alles bis zum Wort).
  mScored := Default(TScoredItem);
  mScored.Score := MatchScore(AName, FContext.Prefix, FRequest.Matching);
  if mScored.Score = TFuzzyMatch.cNoMatch then
  begin
    Exit(False);
  end;
  Dec(mScored.Score, APenalty);
  mScored.Item.Name := AName;
  // Der Index führt Namen ohne Escape-&; reservierte Wörter und &-Namen brauchen es im Quelltext (#1137).
  if (ASymbol.Name <> '') and (TPascalLexer.SourceName(AName) <> AName) then
  begin
    mScored.Item.InsertText := TPascalLexer.SourceName(AName);
  end;
  mScored.Item.AdditionalEdits := AEdits;
  FillFromSymbol(Self, ASymbol, mScored.Item);
  mScored.Item.Detail := TInterfaceStubs.SubstituteWords(ADetail, mScored.Item.Bindings);
  mScored.Item.Kind := AKind;
  // Der Editor filtert selbst nach dem getippten Wort; unscharfe Treffer bekommen es
  // als filterText, damit er sie nicht verwirft.
  if (FRequest.Matching = TCompletionMatching.Fuzzy) and not AName.StartsWith(FContext.Prefix, True) then
  begin
    mScored.Item.FilterText := FContext.Prefix;
  end;
  // Erwarteter Typ (#417): dpcc gruppiert nach Fits.
  mScored.Item.Expected := FExpected;
  mScored.Item.Fits := (FExpected <> '') and (ASymbol.Name <> '') and MemberFits(ASymbol);
  if mScored.Item.Fits then
  begin
    FAnyFits := True;
  end;
  // Typkonvertierung (#490): Umwandlung direkt vor dem Original, das mit seinem Typ wählbar bleibt.
  if not mScored.Item.Fits and FTypeFits.ConversionOf(AName, ASymbol, FExpected, mScored, mConverted) then
  begin
    mConverted.Order := FList.Count;
    FList.Add(mConverted);
  end;
  mScored.Order := FList.Count;
  FList.Add(mScored);
  Result := True;
end;

procedure TCompletionCollector.AddItem(const AItem: TCompletionItem; AScore: Integer);
var
  mScored: TScoredItem;
begin
  mScored := Default(TScoredItem);
  mScored.Item := AItem;
  mScored.Score := AScore;
  mScored.Order := FList.Count;
  FList.Add(mScored);
end;

procedure TCompletionCollector.MarkLastUnavailable;
var
  mScored: TScoredItem;
begin
  if FList.Count = 0 then
  begin
    Exit;
  end;
  mScored := FList[FList.Count - 1];
  mScored.Item.Unavailable := True;
  FList[FList.Count - 1] := mScored;
end;

/// <summary>Bedingungen (AConditions) und nicht geltende Deklarationen (AMissing) der obersten Ebene von AOwn,
/// je Name groß geschrieben.</summary>
procedure CollectOwnConditions(const AOwn: TUnitIndex; AConditions, AMissing: TDictionary<string, string>);
var
  mSymbol: TIndexSymbol;
  mActive: TDictionary<string, Boolean>;
begin
  mActive := TDictionary<string, Boolean>.Create;
  try
    for mSymbol in AOwn.Symbols do
    begin
      if mSymbol.Container = '' then
      begin
        mActive.AddOrSetValue(UpperCase(mSymbol.Name), True);
      end;
      if (mSymbol.Container = '') and (mSymbol.Condition <> '') then
      begin
        AConditions.AddOrSetValue(UpperCase(mSymbol.Name), mSymbol.Condition);
      end;
    end;
    // Seit L1 stehen auch Varianten eines geltenden Namens unter Unavailable ({$IFDEF WIN64} F {$ELSE} F): Der
    // geltende Eintrag bleibt verfügbar.
    for mSymbol in AOwn.Unavailable do
    begin
      if (mSymbol.Container = '') and not mActive.ContainsKey(UpperCase(mSymbol.Name)) then
      begin
        AMissing.AddOrSetValue(UpperCase(mSymbol.Name), mSymbol.Condition);
      end;
    end;
  finally
    mActive.Free;
  end;
end;

/// <summary>Bedingung für AScored aus AMissing (dann nicht verfügbar) bzw. AConditions; False ohne Treffer.
/// </summary>
function ApplyOwnCondition(var AScored: TScoredItem; AConditions, AMissing: TDictionary<string, string>): Boolean;
var
  mCondition: string;
begin
  Result := True;
  if AMissing.TryGetValue(UpperCase(AScored.Item.Name), mCondition) then
  begin
    AScored.Item.Condition := mCondition;
    AScored.Item.Unavailable := True;
    // Wie die übrigen nicht verfügbaren Einträge ans Ende.
    Dec(AScored.Score, cPenaltyUnavailable);
  end
  else if AConditions.TryGetValue(UpperCase(AScored.Item.Name), mCondition) then
  begin
    AScored.Item.Condition := mCondition;
  end
  else
  begin
    Result := False;
  end;
end;

/// <summary>Eintrag aus der Datei der Anfrage ohne Bedingung? Gleichnamige aus anderen Units bleiben unberührt.
/// </summary>
function IsOwnPlainEntry(ACollector: TCompletionCollector; const AItem: TCompletionItem): Boolean;
begin
  Result := (AItem.Condition = '') and ((AItem.SourceFile = '') or
    SameText(AItem.SourceFile, ACollector.FRequest.FileName));
end;

/// <summary>Einträge aus der eigenen Datei: Der Baum des Editors kennt keine {$IFDEF}-Zweige.
/// Bedingung und Verfügbarkeit kommen aus dem Index dieser Unit, der mit Präprozessor gelesen ist (#476).</summary>
procedure MarkOwnConditions(ACollector: TCompletionCollector);
var
  mOwn: TUnitIndex;
  mConditions, mMissing: TDictionary<string, string>;
  mIndex: Integer;
  mScored: TScoredItem;
begin
  if (ACollector.FRequest.Index = nil) or
    not ACollector.FRequest.Index.FindFile(ACollector.FRequest.FileName, mOwn) then
  begin
    Exit;
  end;
  mConditions := TDictionary<string, string>.Create;
  mMissing := TDictionary<string, string>.Create;
  try
    CollectOwnConditions(mOwn, mConditions, mMissing);
    if (mConditions.Count = 0) and (mMissing.Count = 0) then
    begin
      Exit;
    end;
    for mIndex := 0 to ACollector.FList.Count - 1 do
    begin
      mScored := ACollector.FList[mIndex];
      if IsOwnPlainEntry(ACollector, mScored.Item) and ApplyOwnCondition(mScored, mConditions, mMissing) then
      begin
        ACollector.FList[mIndex] := mScored;
      end;
    end;
  finally
    mMissing.Free;
    mConditions.Free;
  end;
end;

/// <summary>Gehört ASymbol nicht zu AddUnavailable? Mitglieder nicht geltender Zweige zeigt AddUnavailableMembers
/// hinter "Objekt.", aus fremden Units nur das Interface.</summary>
function SkipsUnavailable(ACollector: TCompletionCollector; const ASymbol: TIndexSymbol; AOwnUnit: Boolean;
  AKnown: TDictionary<string, Boolean>): Boolean;
begin
  Result := (ASymbol.Container <> '') or not (ASymbol.InInterface or AOwnUnit) or
    AKnown.ContainsKey(UpperCase(ASymbol.Name)) or
    not TCompletionOtherUnits.KindAllowed(ACollector.FContext, ASymbol.Kind);
end;

/// <summary>Die nicht geltenden Deklarationen von AUnitInfo als nicht verfügbare Einträge.</summary>
procedure AddUnavailableOf(ACollector: TCompletionCollector; const AUnitInfo: TUnitIndex; AOwnUnit: Boolean;
  AKnown: TDictionary<string, Boolean>);
var
  mSymbol: TIndexSymbol;
  mMember: TResolvedSymbol;
begin
  for mSymbol in AUnitInfo.Unavailable do
  begin
    if SkipsUnavailable(ACollector, mSymbol, AOwnUnit, AKnown) then
    begin
      Continue;
    end;
    mMember := Default(TResolvedSymbol);
    mMember.Name := mSymbol.Name;
    mMember.Condition := mSymbol.Condition;
    mMember.FileName := AUnitInfo.FileName;
    mMember.SelectionRange.StartPos := mSymbol.SelectionRange.StartPos;
    if ACollector.Add(mSymbol.Name, AUnitInfo.UnitName, CompletionKindOf(mSymbol.Kind), cPenaltyUnavailable,
      mMember) then
    begin
      ACollector.MarkLastUnavailable;
      AKnown.AddOrSetValue(UpperCase(mSymbol.Name), True);
    end;
  end;
end;

procedure TCompletionCollector.AddUnavailable;
var
  mKnown: TDictionary<string, Boolean>;
  mUsed: TArray<string>;
  mOwn: string;
  mUnitInfo: TUnitIndex;
  mOwnUnit: Boolean;
begin
  mKnown := TCompletionOtherUnits.KnownNames(FList, FSentNames);
  try
    mUsed := TUsesClauses.UsedUnits(FRequest.Tree.Tokens);
    mOwn := TUsesClauses.OwnName(FRequest.Tree.Tokens);
    for mUnitInfo in FRequest.Index.UnavailableUnits do
    begin
      mOwnUnit := SameText(mUnitInfo.UnitName, mOwn);
      if (Length(mUnitInfo.Unavailable) > 0) and (mOwnUnit or
        TUsesClauses.IsUsed(mUsed, mUnitInfo.UnitName, FRequest.Resolver.Namespaces)) then
      begin
        AddUnavailableOf(Self, mUnitInfo, mOwnUnit, mKnown);
      end;
    end;
  finally
    mKnown.Free;
  end;
end;

function TCompletionCollector.Ancestry: TCompletionAncestry;
begin
  if (FAncestry = nil) and (FContext.Exceptions or FContext.Attribute) then
  begin
    // Wie TListBuilder.Build: Der Filter für raise/on ersetzt den für Attribute.
    if FContext.Exceptions then
    begin
      FAncestry := TCompletionAncestry.Create(FRequest.Index, TCompletionAncestryKind.Exceptions,
        FRequest.IdeTypes);
    end
    else
    begin
      FAncestry := TCompletionAncestry.Create(FRequest.Index, TCompletionAncestryKind.Attributes,
        FRequest.IdeTypes);
    end;
  end;
  Result := FAncestry;
end;

function TCompletionCollector.CreateOtherUnits: TCompletionOtherUnits;
begin
  // Die Vorfahrenkette bleibt verzögert: Ancestry legt sie erst an, wenn ein Vorfilter sie braucht.
  Result := TCompletionOtherUnits.Create(FRequest, FContext, FExclude, FAdmit,
    function: TCompletionAncestry
    begin
      Result := Ancestry;
    end,
    FList, FSentNames, ImportCap,
    function(const AName, ADetail: string; AKind, APenalty: Integer; const ASymbol: TResolvedSymbol;
      const AEdits: TArray<TRuleEdit>): Boolean
    begin
      Result := Add(AName, ADetail, AKind, APenalty, ASymbol, AEdits);
    end);
end;

procedure TCompletionCollector.AddFromOtherUnits;
var
  mOther: TCompletionOtherUnits;
begin
  mOther := CreateOtherUnits;
  try
    mOther.AddFromOtherUnits;
  finally
    FImportsCapped := FImportsCapped or mOther.ImportsCapped;
    mOther.Free;
  end;
end;

procedure TCompletionCollector.AddFromOtherUnits(const ANames: TArray<string>);
var
  mOther: TCompletionOtherUnits;
begin
  mOther := CreateOtherUnits;
  try
    mOther.AddFromOtherUnits(ANames);
  finally
    FImportsCapped := FImportsCapped or mOther.ImportsCapped;
    mOther.Free;
  end;
end;

procedure TCompletionCollector.AddIdeTypes;
var
  mOther: TCompletionOtherUnits;
begin
  mOther := CreateOtherUnits;
  try
    mOther.AddIdeTypes;
  finally
    FImportsCapped := FImportsCapped or mOther.ImportsCapped;
    mOther.Free;
  end;
end;

procedure TCompletionCollector.AddSameNameVariants;
var
  mOther: TCompletionOtherUnits;
begin
  mOther := CreateOtherUnits;
  try
    mOther.AddSameNameVariants;
  finally
    mOther.Free;
  end;
end;

procedure TCompletionCollector.AddHelpersFromOtherUnits(const ATypes: TArray<TResolvedSymbol>);
var
  mOther: TCompletionOtherUnits;
begin
  mOther := CreateOtherUnits;
  try
    mOther.AddHelpersFromOtherUnits(ATypes);
  finally
    mOther.Free;
  end;
end;

procedure TCompletionCollector.MarkLeads;
var
  mActive: Boolean;
  mIndex: Integer;
  mScored: TScoredItem;
begin
  mActive := (FContext.Kind = TCompletionContextKind.Scope) and (FContext.Place = TCompletionPlace.Statement) and
    (FContext.Filter = TCompletionFilter.Any) and (FContext.Prefix <> '');
  for mIndex := 0 to FList.Count - 1 do
  begin
    mScored := FList[mIndex];
    if mActive then
    begin
      mScored.Lead := TCompletionListOrder.LeadOf(mScored.Item, FContext.Prefix);
    end
    else
    begin
      mScored.Lead := 0;
    end;
    FList[mIndex] := mScored;
  end;
end;

/// <summary>Sortiert die gesammelten Einträge, kürzt auf den Rest von MaxItems und leert die Liste.
/// AStaged: Teilergebnis; dann bleibt Expected stehen, weil spätere Stufen noch passende Einträge bringen
/// können (dpcc gruppiert erst, wenn einer passt).</summary>
function TCompletionCollector.TakeStage(AStaged: Boolean): TArray<TCompletionItem>;
var
  mRoom, mIndex: Integer;
begin
  MarkOwnConditions(Self);
  MarkLeads;
  FList.Sort;
  if FAnyFits then
  begin
    TCompletionListOrder.OrderFitting(FList);
  end
  else if not AStaged then
  begin
    TCompletionListOrder.ClearExpected(FList);
  end;
  mRoom := Max(0, MaxItems - FSent);
  if FList.Count > mRoom then
  begin
    FTruncated := True;
    TCompletionListOrder.KeepRoom(FList, mRoom, FContext.WholeWord);
  end;
  Result := nil;
  SetLength(Result, FList.Count);
  for mIndex := 0 to FList.Count - 1 do
  begin
    Result[mIndex] := FList[mIndex].Item;
    FSentNames.AddOrSetValue(UpperCase(FList[mIndex].Item.Name), True);
  end;
  Inc(FSent, FList.Count);
  FList.Clear;
  // An Typ-Stellen gebräuchliche Grundtypen vor gleich gute Treffer; gestaffelt innerhalb jeder Stufe.
  if TCompletionCommonTypes.Applies(FContext) then
  begin
    Result := TCompletionCommonTypes.Order(Result, FContext.Prefix);
  end;
end;

procedure TCompletionCollector.SendStage;
var
  mItems: TArray<TCompletionItem>;
begin
  if not Assigned(FOnPartial) or (FList.Count = 0) then
  begin
    Exit;
  end;
  mItems := TakeStage(True);
  if Length(mItems) > 0 then
  begin
    FOnPartial(mItems);
  end;
end;

procedure TCompletionCollector.SetNameFilter(AOn: Boolean);
begin
  if AOn and (FContext.Prefix <> '') then
  begin
    FRequest.Resolver.Candidates.NameFilter := PrefixFilter(FContext.Prefix, FRequest.Matching);
  end
  else
  begin
    FRequest.Resolver.Candidates.NameFilter := nil;
  end;
end;

procedure TCompletionCollector.MarkUsedShadows;
var
  mNames: TDictionary<string, Integer>;
  mShadows: TArray<TResolvedSymbol>;
  mShadow: TResolvedSymbol;
  mIndex: Integer;
  mText: string;
  mScored: TScoredItem;
begin
  mNames := TDictionary<string, Integer>.Create;
  try
    for mIndex := 0 to FList.Count - 1 do
    begin
      if ((FList[mIndex].Item.Scope >= 1) and (FList[mIndex].Item.Scope <= 4)) or (FList[mIndex].Item.Scope = 6) then
      begin
        mNames.AddOrSetValue(UpperCase(FList[mIndex].Item.Name), mIndex);
      end;
    end;
    if mNames.Count = 0 then
    begin
      Exit;
    end;
    FRequest.Resolver.Candidates.NameFilter :=
      function(const AName: string): Boolean
      begin
        Result := mNames.ContainsKey(UpperCase(AName));
      end;
    try
      mShadows := FRequest.Resolver.Candidates.UsedScopeShadows;
    finally
      FRequest.Resolver.Candidates.NameFilter := nil;
    end;
    for mShadow in mShadows do
    begin
      if mNames.TryGetValue(UpperCase(mShadow.Name), mIndex) then
      begin
        mScored := FList[mIndex];
        mText := mShadow.ShadowText;
        if not MatchText(mText, mScored.Item.Hides) then
        begin
          mScored.Item.Hides := mScored.Item.Hides + [mText];
          FList[mIndex] := mScored;
        end;
      end;
    end;
  finally
    mNames.Free;
  end;
end;

/// <summary>Leitet das Schlüsselwort AWord einen Wert des erwarteten Typs AExpected ein? not einen Wahrheitswert.
/// </summary>
function KeywordFits(const AWord, AExpected: string): Boolean;
begin
  Result := SameText(AWord, 'not') and (TypeFamily(PlainType(AExpected)) = TTypeFamily.Boolean_);
end;

procedure TCompletionCollector.AddKeywords(const AWords: TArray<string>);
var
  mWord: string;
  mTyped, mStarts: Boolean;
  mScored: TScoredItem;
begin
  // Am Anfang einer Deklaration gilt kein vorhandener Bezeichner: Ein Schlüsselwort, das mit dem Getippten beginnt,
  // ist dort vorzuwählen ("v" vor dem Rumpf meint var, nicht eine Konstante auf V). In einer Anweisung ebenso die
  // Wörter, die an der Stelle folgen: "for item i" meint in, "case Kind o" of, "then b" begin.
  mTyped := (FContext.Filter = TCompletionFilter.Any) and (FContext.Prefix <> '');
  for mWord in AWords do
  begin
    if not Add(mWord, '', cKindKeyword, cPenaltyKeyword, Default(TResolvedSymbol)) then
    begin
      Continue;
    end;
    mStarts := mTyped and mWord.StartsWith(FContext.Prefix, True);
    mScored := FList[FList.Count - 1];
    mScored.Item.Preselect := mStarts and (FContext.DeclarationStart or MatchText(mWord, FContext.LeadWords));
    // "if n": not leitet einen Wahrheitswert ein und steht bei den passenden Einträgen, vor Enabled, das n nur
    // mitten im Namen trägt.
    if mStarts and KeywordFits(mWord, FExpected) then
    begin
      mScored.Item.Fits := True;
      FAnyFits := True;
    end;
    FList[FList.Count - 1] := mScored;
  end;
end;

procedure TCompletionCollector.AddUnavailableMembers(const AMembers: TArray<TResolvedSymbol>);
var
  mContainers, mKnown: TDictionary<string, Boolean>;
  mCandidate, mMember: TResolvedSymbol;
  mUnitInfo: TUnitIndex;
  mSymbol: TIndexSymbol;
  mExisting: TScoredItem;
begin
  mContainers := TDictionary<string, Boolean>.Create;
  mKnown := TDictionary<string, Boolean>.Create;
  try
    for mCandidate in AMembers do
    begin
      if mCandidate.Container <> '' then
      begin
        mContainers.AddOrSetValue(UpperCase(mCandidate.Container), True);
      end;
    end;
    if mContainers.Count = 0 then
    begin
      Exit;
    end;
    for mExisting in FList do
    begin
      mKnown.AddOrSetValue(UpperCase(mExisting.Item.Name), True);
    end;
    for mUnitInfo in FRequest.Index.UnavailableUnits do
    begin
      for mSymbol in mUnitInfo.Unavailable do
      begin
        if (mSymbol.Container = '') or not mContainers.ContainsKey(UpperCase(mSymbol.Container)) or
          mKnown.ContainsKey(UpperCase(mSymbol.Name)) then
        begin
          Continue;
        end;
        mMember := Default(TResolvedSymbol);
        mMember.Name := mSymbol.Name;
        mMember.Container := mSymbol.Container;
        mMember.Condition := mSymbol.Condition;
        mMember.FileName := mUnitInfo.FileName;
        mMember.SelectionRange.StartPos := mSymbol.SelectionRange.StartPos;
        if Add(mSymbol.Name, mSymbol.Container, CompletionKindOf(mSymbol.Kind), cPenaltyUnavailable, mMember) then
        begin
          MarkLastUnavailable;
          mKnown.AddOrSetValue(UpperCase(mSymbol.Name), True);
        end;
      end;
    end;
  finally
    mKnown.Free;
    mContainers.Free;
  end;
end;

procedure TCompletionCollector.SetAdmit(const AAdmit: TCompletionAdmitFunc);
begin
  FAdmit := AAdmit;
end;

procedure TCompletionCollector.AddCandidates(const ACandidates: TArray<TResolvedSymbol>);
var
  mCandidate: TResolvedSymbol;
begin
  for mCandidate in ACandidates do
  begin
    // Typposition (#31): nur Typen.
    if (FContext.Filter = TCompletionFilter.Types) and not mCandidate.IsType then
    begin
      Continue;
    end;
    if Assigned(FAdmit) and not FAdmit(mCandidate) then
    begin
      Continue;
    end;
    if mCandidate.TypeName <> '' then
    begin
      Add(mCandidate.Name, mCandidate.TypeName, CompletionKindOf(mCandidate.SymbolKind), mCandidate);
    end
    else if mCandidate.Container <> '' then
    begin
      Add(mCandidate.Name, mCandidate.Container, CompletionKindOf(mCandidate.SymbolKind), mCandidate);
    end
    else
    begin
      Add(mCandidate.Name, mCandidate.UnitName, CompletionKindOf(mCandidate.SymbolKind), mCandidate);
    end;
  end;
end;

function TCompletionCollector.Finish(out AIncomplete: Boolean): TArray<TCompletionItem>;
begin
  Result := TakeStage(FSent > 0);
  // Auf Stufe 2 (K5) suchen nicht eingebundene Units auch ohne Mindestlänge mit.
  AIncomplete := FTruncated or FImportsCapped or
    ((FContext.Kind = TCompletionContextKind.Scope) and not FRequest.More and
    (Length(FContext.Prefix) < cCompletionMinImportPrefix));
end;

function TCompletionCollector.MaxItems: Integer;
begin
  Result := CompletionMaxItems;
  if FRequest.More then
  begin
    Result := Max(Result, cCompletionMaxItemsMore);
  end;
end;

function TCompletionCollector.ImportCap: Integer;
begin
  Result := cCompletionMaxImportItems;
  if FRequest.More then
  begin
    Result := cCompletionMaxImportItemsMore;
  end;
end;

/// <summary>Sichtbarkeit des Mitglieds namens AName aus AMembers als Wort (K5); '' ohne.</summary>
function HiddenWordOf(const AMembers: TArray<TResolvedSymbol>; const AName: string): string;
var
  mMember: TResolvedSymbol;
begin
  for mMember in AMembers do
  begin
    if SameText(mMember.Name, AName) then
    begin
      Exit(cMemberVisibilityWords[mMember.Visibility]);
    end;
  end;
  Result := '';
end;

function TCompletionCollector.HiddenItems(const AMembers: TArray<TResolvedSymbol>): TArray<TCompletionItem>;
var
  mUsual: TList<TScoredItem>;
  mExpected: string;
  mAnyFits: Boolean;
  mIndex: Integer;
  mItem: TCompletionItem;
begin
  Result := nil;
  if Length(AMembers) = 0 then
  begin
    Exit;
  end;
  // Eigene Liste: Die nicht sichtbaren Mitglieder zählen nicht zur Höchstzahl und mischen sich nicht unter die
  // übrigen; ohne erwarteten Typ, sie gruppieren nicht nach oben.
  mUsual := FList;
  mExpected := FExpected;
  mAnyFits := FAnyFits;
  FList := TList<TScoredItem>.Create(TScoredItemComparer.Create);
  try
    FExpected := '';
    AddCandidates(AMembers);
    FList.Sort;
    for mIndex := 0 to FList.Count - 1 do
    begin
      mItem := FList[mIndex].Item;
      if FSentNames.ContainsKey(UpperCase(mItem.Name)) then
      begin
        Continue;
      end;
      mItem.Hidden := HiddenWordOf(AMembers, mItem.Name);
      if mItem.Hidden = '' then
      begin
        Continue;
      end;
      mItem.Expected := '';
      mItem.Fits := False;
      Result := Result + [mItem];
    end;
  finally
    FList.Free;
    FList := mUsual;
    FExpected := mExpected;
    FAnyFits := mAnyFits;
  end;
end;

function TCompletionCollector.SymbolFits(const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := (FExpected <> '') and (ASymbol.Name <> '') and MemberFits(ASymbol);
end;

end.
