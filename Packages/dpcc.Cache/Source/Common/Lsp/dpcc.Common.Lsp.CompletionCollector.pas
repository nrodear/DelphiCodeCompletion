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
// Root-Unit statt Internals: Der Sammler braucht TCompletionItem aus dpcc.Common.Lsp.CompletionRequest,
// und Internals dürfen das eigene Root nicht importieren (docs/Architektur.md, Importregeln).

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils,
  System.Generics.Collections,
  System.Generics.Defaults,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Index.NameIndex,
  dpcc.Common.Lsp.IdeTypes,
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
  TCompletionAdmitFunc = reference to function(const ASymbol: TResolvedSymbol): Boolean;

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

  TTypeFamily = (None, Integer_, Float, String_, Char_, Boolean_);

  /// <summary>Übliche Umwandlung eines Werts in den erwarteten Typ (#490): Text mit dem Ausdruck, benötigte
  /// Units; Lossy bei Gleitkomma nach Ganzzahl (dann ohne Text, nur der Hinweis auf Round und Trunc).</summary>
  TTypeConversion = record
    Text: string;
    Units: TArray<string>;
    Lossy: Boolean;
  end;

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
    FDescends: TDictionary<string, Boolean>;
    FTruncated: Boolean;
    FImportsCapped: Boolean;
    FAnyFits: Boolean;
    // Typkonvertierung (#490): Grundtyp nach Aliasen und Aufzählungstypen je Typname.
    FBaseTypes: TDictionary<string, string>;
    FUsed: TArray<string>;
    FUsedReady: Boolean;
    FAdmit: TCompletionAdmitFunc;
    // Vorfahrenkette für den Vorfilter (L3); nil, bis sie gebraucht wird.
    FAncestry: TCompletionAncestry;
    // Ausschlussliste (T6) der Anfrage, einmal kopiert (übersetzt beim Lesen der Einstellungen).
    FExclude: TCompletionExclusion;
    function MemberFits(const AMember: TResolvedSymbol): Boolean;
    /// <summary>Vorfahrenkette passend zum Vorfilter: raise/on bzw. Attributklammer wie in TListBuilder.Build;
    /// nil an anderen Stellen.</summary>
    function Ancestry: TCompletionAncestry;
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
  dpcc.Common.Pascal.Contract,
  System.Math,
  System.StrUtils,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionSameNames,
  dpcc.Common.Semantics.SystemIntrinsics,
  dpcc.Text.Fuzzy,
  dpcc.Common.Localization.Texts;

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TCompletionCollectorText = (AddToUses, InImplementationUses);

const
  cTexts: array[TCompletionCollectorText] of TDpccText = (
    (De: ' (uses ergänzen)'; En: ' (add to uses)'),
    (De: ' (steht im implementation-uses)'; En: ' (in implementation uses)'));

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

function PlainType(const AType: string): string;
begin
  Result := LowerCase(AType.Replace(' ', ''));
  if (Pos('<', Result) = 0) and (LastDelimiter('.', Result) > 0) then
  begin
    Result := Copy(Result, LastDelimiter('.', Result) + 1, MaxInt);
  end;
end;

function TypeFamily(const APlain: string): TTypeFamily;
begin
  if MatchText(APlain, ['integer', 'cardinal', 'int64', 'uint64', 'byte', 'word', 'shortint', 'smallint', 'longint',
    'longword', 'nativeint', 'nativeuint', 'int8', 'int16', 'int32', 'uint8', 'uint16', 'uint32', 'fixedint',
    'fixeduint']) then
  begin
    Result := TTypeFamily.Integer_;
  end
  else if MatchText(APlain, ['double', 'single', 'extended', 'real', 'currency', 'comp']) then
  begin
    Result := TTypeFamily.Float;
  end
  else if MatchText(APlain, ['string', 'unicodestring', 'ansistring', 'widestring', 'shortstring', 'rawbytestring',
    'utf8string']) then
  begin
    Result := TTypeFamily.String_;
  end
  else if MatchText(APlain, ['char', 'widechar', 'ansichar']) then
  begin
    Result := TTypeFamily.Char_;
  end
  else if MatchText(APlain, ['boolean', 'bytebool', 'wordbool', 'longbool']) then
  begin
    Result := TTypeFamily.Boolean_;
  end
  else
  begin
    Result := TTypeFamily.None;
  end;
end;

function TypeFits(const AActual, AExpected: string; out ACheckDescent: Boolean): Boolean;
var
  mActual, mExpected: TTypeFamily;
begin
  ACheckDescent := False;
  if (AActual = '') or (AExpected = '') then
  begin
    Exit(False);
  end;
  if PlainType(AActual) = PlainType(AExpected) then
  begin
    Exit(True);
  end;
  mActual := TypeFamily(PlainType(AActual));
  mExpected := TypeFamily(PlainType(AExpected));
  if mExpected <> TTypeFamily.None then
  begin
    Exit((mActual = mExpected) or (mExpected = TTypeFamily.Float) and (mActual = TTypeFamily.Integer_) or
      (mExpected = TTypeFamily.String_) and (mActual = TTypeFamily.Char_));
  end;
  ACheckDescent := mActual = TTypeFamily.None;
  Result := False;
end;

/// <summary>Umwandlung von AExpression (Typ APlain, Familie AActual) nach string; '' ohne. AHelperText: Helper-Stil,
/// '' ohne; AUnits nur, wenn nicht System.SysUtils.</summary>
function ToStringText(const APlain: string; AActual: TTypeFamily; const AEnumType, AExpression: string;
  out AHelperText: string; out AUnits: TArray<string>): string;
begin
  AHelperText := '';
  AUnits := nil;
  Result := '';
  if AEnumType <> '' then
  begin
    Result := 'GetEnumName(TypeInfo(' + AEnumType + '), Ord(' + AExpression + '))';
    AUnits := ['System.TypInfo'];
  end
  else if APlain = 'tdatetime' then
  begin
    Result := 'DateTimeToStr(' + AExpression + ')';
  end
  else if APlain = 'tdate' then
  begin
    Result := 'DateToStr(' + AExpression + ')';
  end
  else if APlain = 'ttime' then
  begin
    Result := 'TimeToStr(' + AExpression + ')';
  end
  else if AActual in [TTypeFamily.Integer_, TTypeFamily.Float] then
  begin
    Result := 'IntToStr(' + AExpression + ')';
    if AActual = TTypeFamily.Float then
    begin
      Result := 'FloatToStr(' + AExpression + ')';
    end;
    AHelperText := AExpression + '.ToString';
  end
  else if AActual = TTypeFamily.Boolean_ then
  begin
    // Ohne TUseBoolStrs.True liefert der Helper "-1" und "0".
    Result := 'BoolToStr(' + AExpression + ', True)';
    AHelperText := AExpression + '.ToString(TUseBoolStrs.True)';
  end;
end;

/// <summary>Umwandlung von AExpression (string) in die Zahlenfamilie AExpected (Typ APlainExpected); '' ohne.
/// </summary>
function FromStringText(const APlainExpected: string; AExpected: TTypeFamily; const AExpression: string;
  out AHelperText: string): string;
begin
  AHelperText := '';
  Result := '';
  if AExpected = TTypeFamily.Float then
  begin
    Result := 'StrToFloat(' + AExpression + ')';
    AHelperText := AExpression + '.ToDouble';
  end
  else if (AExpected = TTypeFamily.Integer_) and MatchText(APlainExpected, ['int64', 'uint64']) then
  begin
    Result := 'StrToInt64(' + AExpression + ')';
    AHelperText := AExpression + '.ToInt64';
  end
  else if AExpected = TTypeFamily.Integer_ then
  begin
    Result := 'StrToInt(' + AExpression + ')';
    AHelperText := AExpression + '.ToInteger';
  end;
end;

function TypeConversion(const AActual, AExpected, AEnumType, AExpression: string; AHelper: Boolean;
  out AResult: TTypeConversion): Boolean;
var
  mActual, mExpected: TTypeFamily;
  mPlain, mText, mHelper: string;
begin
  AResult := Default(TTypeConversion);
  mPlain := PlainType(AActual);
  mActual := TypeFamily(mPlain);
  mExpected := TypeFamily(PlainType(AExpected));
  mText := '';
  mHelper := '';
  if mExpected = TTypeFamily.String_ then
  begin
    mText := ToStringText(mPlain, mActual, AEnumType, AExpression, mHelper, AResult.Units);
  end
  else if mActual = TTypeFamily.String_ then
  begin
    mText := FromStringText(PlainType(AExpected), mExpected, AExpression, mHelper);
  end
  else if (mActual = TTypeFamily.Float) and (mExpected = TTypeFamily.Integer_) then
  begin
    // Verlustbehaftet: kein Vorschlag, nur der Hinweis.
    AResult.Lossy := True;
    Exit(True);
  end;
  Result := mText <> '';
  if not Result then
  begin
    Exit;
  end;
  AResult.Text := mText;
  if AHelper and (mHelper <> '') then
  begin
    AResult.Text := mHelper;
  end;
  if AResult.Units = nil then
  begin
    AResult.Units := ['System.SysUtils'];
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
  FDescends := TDictionary<string, Boolean>.Create;
  FBaseTypes := TDictionary<string, string>.Create;
  FSentNames := TDictionary<string, Boolean>.Create;
  FList := TList<TScoredItem>.Create(TScoredItemComparer.Create);
end;

destructor TCompletionCollector.Destroy;
begin
  FAncestry.Free;
  FList.Free;
  FSentNames.Free;
  FBaseTypes.Free;
  FDescends.Free;
  inherited;
end;

/// <summary>Typ eines Eintrags von System ohne Quelltext (T2): True und False sind Boolean, eingebaute Funktionen
/// liefern ihr Ergebnis, wenn alle Überladungen denselben einfachen Typ nennen (Assigned: Boolean); '' sonst.
/// </summary>
function IntrinsicType(const AName: string): string;
var
  mIntrinsic: TSystemIntrinsic;
  mText, mType: string;
  mColon: Integer;
begin
  Result := '';
  if SameText(AName, 'True') or SameText(AName, 'False') then
  begin
    Exit('Boolean');
  end;
  for mIntrinsic in TSystemIntrinsics.Find(AName) do
  begin
    mText := Trim(mIntrinsic.Declaration);
    if (mIntrinsic.Kind <> TIndexSymbolKind.Routine) or not StartsText('function ', mText) then
    begin
      Exit('');
    end;
    if EndsText(';', mText) then
    begin
      SetLength(mText, Length(mText) - 1);
    end;
    mColon := LastDelimiter(':', mText);
    if mColon <= LastDelimiter(')', mText) then
    begin
      Exit('');
    end;
    mType := Trim(Copy(mText, mColon + 1, MaxInt));
    if not IsValidIdent(mType) or ((Result <> '') and not SameText(Result, mType)) then
    begin
      Exit('');
    end;
    Result := mType;
  end;
end;

/// <summary>Erwartet ist eine Menge ("set of TFarbe" bei "X in |", T2): Passt ein Wert vom Typ ATypeText bzw. eine
/// anonyme Menge an AMember mit demselben Elementtyp? Je Typname einmal aufgelöst (FDescends).</summary>
function SetTypeFits(ACollector: TCompletionCollector; const AMember: TResolvedSymbol;
  const ATypeText: string): Boolean;
var
  mElement, mKey: string;
  mSymbol, mType: TResolvedSymbol;
begin
  mElement := PlainType(Copy(ACollector.FExpected, 8, MaxInt));
  if ATypeText = '' then
  begin
    Exit(SameText(AMember.TargetForm, 'set of') and (PlainType(AMember.TargetType) = mElement));
  end;
  if PlainType(ATypeText) = PlainType(ACollector.FExpected) then
  begin
    Exit(True);
  end;
  if ACollector.FRequest.Tree = nil then
  begin
    Exit(False);
  end;
  mKey := 'set:' + LowerCase(ATypeText);
  if ACollector.FDescends.TryGetValue(mKey, Result) then
  begin
    Exit;
  end;
  mSymbol := ACollector.FRequest.Resolver.ResolveChain(ACollector.FRequest.Tree, ACollector.FRequest.FileName,
    ATypeText.Split(['.']), ACollector.FContext.Offset);
  Result := mSymbol.Found and mSymbol.IsType and ACollector.FRequest.Resolver.TypeOf(mSymbol, mType) and
    SameText(mType.TargetForm, 'set of') and (PlainType(mType.TargetType) = mElement);
  ACollector.FDescends.AddOrSetValue(mKey, Result);
end;

const
  /// <summary>Grenze für den Weg über die Vorfahren in ClassTypeFits.</summary>
  cMaxClassDepth = 32;

/// <summary>Erwartet ist eine Klasse ("L := |" mit L: TList&lt;Integer&gt;): Passt die Klasse AType als
/// Konstruktoraufruf "AType.Create"? Ja, wenn sie die erwartete Klasse ist oder von ihr abstammt, soweit der Server
/// die Vorfahren kennt. Andere Typen (Records, Aufzählungen, eingebaute Typen) passen nie: Bei string, Integer und
/// Co. ist der Typ selbst kein Wert. Je Klasse einmal entschieden (FDescends), auch für die Vorfahren auf dem Weg.
/// </summary>
function ClassTypeFits(ACollector: TCompletionCollector; const AType: TResolvedSymbol): Boolean;
var
  mTarget, mCurrent, mNext: TResolvedSymbol;
  mVisited: TArray<string>;
  mKey: string;
  mDepth: Integer;
begin
  if AType.SymbolKind <> TIndexSymbolKind.ClassType then
  begin
    Exit(False);
  end;
  if PlainType(AType.Name) = PlainType(ACollector.FExpected) then
  begin
    Exit(True);
  end;
  // Von TObject stammt jede Klasse ab: Das sortiert nichts, nur TObject selbst passt.
  if (ACollector.FRequest.Tree = nil) or (PlainType(ACollector.FExpected) = 'tobject') then
  begin
    Exit(False);
  end;
  // Die erwartete Klasse einmal auflösen; ist sie keine Klasse, passt kein Typ.
  if not ACollector.FDescends.TryGetValue('class:', Result) then
  begin
    mTarget := ACollector.FRequest.Resolver.ResolveChain(ACollector.FRequest.Tree, ACollector.FRequest.FileName,
      ACollector.FExpected.Split(['.']), ACollector.FContext.Offset);
    Result := mTarget.Found and mTarget.IsType and (mTarget.SymbolKind = TIndexSymbolKind.ClassType);
    ACollector.FDescends.Add('class:', Result);
    if Result then
    begin
      ACollector.FDescends.AddOrSetValue('class:' + LowerCase(mTarget.QualifiedName + '@' + mTarget.UnitName),
        True);
    end;
  end;
  if not Result then
  begin
    Exit;
  end;
  // Über die Vorfahren bis zur erwarteten Klasse, einer schon entschiedenen oder dem Ende der Kette.
  Result := False;
  mVisited := nil;
  mCurrent := AType;
  for mDepth := 0 to cMaxClassDepth do
  begin
    mKey := 'class:' + LowerCase(mCurrent.QualifiedName + '@' + mCurrent.UnitName);
    if ACollector.FDescends.TryGetValue(mKey, Result) then
    begin
      Break;
    end;
    mVisited := mVisited + [mKey];
    if not ACollector.FRequest.Resolver.AncestorOf(mCurrent, mNext) then
    begin
      Break;
    end;
    mCurrent := mNext;
  end;
  for mKey in mVisited do
  begin
    ACollector.FDescends.AddOrSetValue(mKey, Result);
  end;
end;

function TCompletionCollector.MemberFits(const AMember: TResolvedSymbol): Boolean;
var
  mTypeText: string;
  mCheckDescent: Boolean;
begin
  // Typ des Werts: Variablen, Felder, Eigenschaften, Funktionsergebnis; Aufzählungswerte über ihren Typ.
  if AMember.SymbolKind = TIndexSymbolKind.EnumMember then
  begin
    mTypeText := AMember.Container;
  end
  else if AMember.IsType then
  begin
    // Typen nur bei erwarteter Klasse: der Konstruktoraufruf über den Typ.
    Exit(ClassTypeFits(Self, AMember));
  end
  else
  begin
    mTypeText := AMember.TypeName;
    // System ohne Quelltext (T2): True, False und Funktionen wie Assigned.
    if (mTypeText = '') and AMember.Builtin then
    begin
      mTypeText := IntrinsicType(AMember.Name);
    end;
  end;
  if StartsText('set of ', FExpected) then
  begin
    Exit(SetTypeFits(Self, AMember, mTypeText));
  end;
  Result := TypeFits(mTypeText, FExpected, mCheckDescent);
  if Result or not mCheckDescent then
  begin
    Exit;
  end;
  // Klassen: Nachfahr des erwarteten Typs; je Typname einmal auflösen.
  if not FDescends.TryGetValue(LowerCase(mTypeText), Result) then
  begin
    Result := FRequest.Resolver.Queries.TypeDescendsFrom(FRequest.Tree, FRequest.FileName, FContext.Offset, mTypeText,
      FExpected);
    FDescends.Add(LowerCase(mTypeText), Result);
  end;
end;

/// <summary>Eingebauter Typ oder TDateTime/TDate/TTime?</summary>
function KnownBaseType(const AText: string): Boolean;
begin
  Result := (TypeFamily(PlainType(AText)) <> TTypeFamily.None) or
    MatchText(PlainType(AText), ['tdatetime', 'tdate', 'ttime']);
end;

/// <summary>Zieltyp eines Alias ohne das Wort type ("TCaption = type string").</summary>
function AliasTarget(const ASymbol: TResolvedSymbol): string;
begin
  Result := Trim(ASymbol.TypeName);
  if Result.StartsWith('type ', True) then
  begin
    Result := Trim(Copy(Result, 6, MaxInt));
  end;
end;

/// <summary>Typ nach Aliasen bis zu einem eingebauten Typ oder TDateTime (TCaption → string); Aufzählungen mit dem
/// Präfix "enum:". Unbekannte bleiben, wie sie sind. Gemerkt in ACollector.FBaseTypes.</summary>
function BaseTypeOf(ACollector: TCompletionCollector; const AType: string): string;
var
  mCurrent: TResolvedSymbol;
  mDepth: Integer;
begin
  Result := AType;
  if (AType = '') or KnownBaseType(AType) then
  begin
    Exit;
  end;
  // Übliche Aliase der RTL und VCL auch ohne deren Quellen im Index.
  if MatchText(PlainType(AType), ['tcaption', 'tfilename']) then
  begin
    Exit('string');
  end;
  if ACollector.FBaseTypes.TryGetValue(LowerCase(AType), Result) then
  begin
    Exit;
  end;
  Result := AType;
  mCurrent := ACollector.FRequest.Resolver.ResolveChain(ACollector.FRequest.Tree, ACollector.FRequest.FileName,
    AType.Split(['.']), ACollector.FContext.Offset);
  mDepth := 0;
  while mCurrent.Found and mCurrent.IsType and (mDepth < 8) do
  begin
    if mCurrent.SymbolKind = TIndexSymbolKind.EnumType then
    begin
      Result := 'enum:' + AType;
      Break;
    end;
    if (mCurrent.SymbolKind <> TIndexSymbolKind.TypeAlias) or (mCurrent.TypeName = '') then
    begin
      Break;
    end;
    Result := AliasTarget(mCurrent);
    if KnownBaseType(Result) then
    begin
      Break;
    end;
    mCurrent := ACollector.FRequest.Resolver.ResolveChain(ACollector.FRequest.Tree, ACollector.FRequest.FileName,
      Result.Split(['.']), ACollector.FContext.Offset);
    Inc(mDepth);
  end;
  ACollector.FBaseTypes.AddOrSetValue(LowerCase(AType), Result);
end;

/// <summary>Ein Wert ohne Pflichtargumente; keine Typen und Aufzählungswerte.</summary>
function SymbolConvertible(const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := (ASymbol.Name <> '') and not ASymbol.IsType and (ASymbol.SymbolKind <> TIndexSymbolKind.EnumMember) and
    (ASymbol.MinArgs = 0) and (ASymbol.TypeName <> '');
end;

/// <summary>Umwandlungen eingeschaltet, erwarteter Typ bekannt, gewöhnliche Liste mit Baum.</summary>
function ContextConvertible(ACollector: TCompletionCollector): Boolean;
begin
  Result := (ACollector.FRequest.Settings.TypeConversion <> TCompletionTypeConversion.Off) and
    (ACollector.FExpected <> '') and (ACollector.FContext.Filter = TCompletionFilter.Any) and
    (ACollector.FRequest.Tree <> nil);
end;

/// <summary>Eingesetzt wird die ganze Kette: "Lines.Cou" → "IntToStr(Lines.Count)"; AStart ist ihr Anfang.
/// </summary>
function ConversionExpression(ACollector: TCompletionCollector; const AName: string;
  out AStart: TTextPosition): string;
var
  mRequest: TCompletionRequest;
begin
  mRequest := ACollector.FRequest;
  if ACollector.FContext.Kind = TCompletionContextKind.Member then
  begin
    AStart := ACollector.FContext.ChainStart;
    Result := Copy(mRequest.Text, mRequest.OffsetAt(AStart) + 1, mRequest.OffsetAt(ACollector.FContext.DotPos) -
      mRequest.OffsetAt(AStart)) + '.' + AName;
  end
  else
  begin
    AStart := TTextPosition.Create(mRequest.Position.Line, mRequest.Position.Character -
      Length(ACollector.FContext.Prefix));
    Result := AName;
  end;
end;

/// <summary>uses-Einträge für AUnits an AItem, wie bei #180. False, wenn eine fehlende Unit auf der
/// Ausschlussliste steht (T6): Dann entfällt die Umwandlung.</summary>
function AddConversionUnits(ACollector: TCompletionCollector; const AUnits: TArray<string>;
  var AItem: TCompletionItem): Boolean;
var
  mUnitName: string;
  mEdit: TRuleEdit;
begin
  Result := True;
  if not ACollector.FUsedReady then
  begin
    ACollector.FUsed := TUsesClauses.UsedUnits(ACollector.FRequest.Tree.Tokens);
    ACollector.FUsedReady := True;
  end;
  for mUnitName in AUnits do
  begin
    if TUsesClauses.IsUsed(ACollector.FUsed, mUnitName, ACollector.FRequest.Resolver.Namespaces) or
      TUsesClauses.IsUsed(ACollector.FUsed, mUnitName, ['System']) then
    begin
      Continue;
    end;
    if ACollector.FExclude.ExcludesUnit(mUnitName) then
    begin
      Exit(False);
    end;
    if TUsesClauses.AddUnit(ACollector.FRequest.Tree.Tokens, ACollector.FContext.Offset, mUnitName, #13#10, mEdit) then
    begin
      AItem.AdditionalEdits := AItem.AdditionalEdits + [mEdit];
    end;
  end;
end;

/// <summary>Umwandlungseintrag zu AOriginal (#490) bzw. Hinweis Lossy daran; False ohne Umwandlung.</summary>
function ConversionOf(ACollector: TCompletionCollector; const AName: string; const ASymbol: TResolvedSymbol;
  var AOriginal: TScoredItem; out AConverted: TScoredItem): Boolean;
var
  mActual, mExpected, mEnumType, mExpression: string;
  mConverted, mDisplay: TTypeConversion;
  mHelper: Boolean;
  mStart: TTextPosition;
begin
  AConverted := Default(TScoredItem);
  // Nur Werte ohne Pflichtargumente; Typen, Aufzählungswerte und Importe mit eigenem uses-Eintrag nicht.
  Result := ContextConvertible(ACollector) and SymbolConvertible(ASymbol) and
    (AOriginal.Item.AdditionalEdits = nil) and not AOriginal.Item.Unavailable;
  mActual := '';
  mExpected := '';
  if Result then
  begin
    mActual := BaseTypeOf(ACollector, ASymbol.TypeName);
    mExpected := BaseTypeOf(ACollector, ACollector.FExpected);
  end;
  if not Result or mExpected.StartsWith('enum:') then
  begin
    Exit(False);
  end;
  mEnumType := '';
  if mActual.StartsWith('enum:') then
  begin
    mEnumType := ACollector.FRequest.Resolver.Queries.UnqualifyType(Copy(mActual, 6, MaxInt), ACollector.FOwnUnit);
    mActual := '';
  end;
  mHelper := ACollector.FRequest.Settings.TypeConversion = TCompletionTypeConversion.Helper;
  mExpression := ConversionExpression(ACollector, AName, mStart);
  if (mStart.Character < 0) or not TypeConversion(mActual, mExpected, mEnumType, mExpression, mHelper,
    mConverted) then
  begin
    Exit(False);
  end;
  if mConverted.Lossy then
  begin
    AOriginal.Item.Lossy := ASymbol.TypeName;
    Exit(False);
  end;
  // Gezeigt wird nur der Name.
  TypeConversion(mActual, mExpected, mEnumType, AName, mHelper, mDisplay);
  AConverted := AOriginal;
  AConverted.Item.Name := mDisplay.Text;
  AConverted.Item.FilterText := AName;
  AConverted.Item.Conversion := ACollector.FExpected;
  AConverted.Item.ConvertFrom := AName;
  AConverted.Item.Overloads := nil;
  AConverted.Item.HasParameters := False;
  AConverted.Item.HasTextEdit := True;
  AConverted.Item.TextEdit := TRuleEdit.Create(TTextRange.Create(mStart, ACollector.FRequest.Position),
    mConverted.Text);
  Result := AddConversionUnits(ACollector, mConverted.Units, AConverted.Item);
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
  if not mScored.Item.Fits and ConversionOf(Self, AName, ASymbol, mScored, mConverted) then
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

/// <summary>Namen der Liste und der schon gesendeten Einträge, groß geschrieben. Der Aufrufer gibt frei.
/// </summary>
function KnownNames(ACollector: TCompletionCollector): TDictionary<string, Boolean>;
var
  mExisting: TScoredItem;
  mName: string;
begin
  Result := TDictionary<string, Boolean>.Create;
  for mExisting in ACollector.FList do
  begin
    Result.AddOrSetValue(UpperCase(mExisting.Item.Name), True);
  end;
  for mName in ACollector.FSentNames.Keys do
  begin
    Result.AddOrSetValue(mName, True);
  end;
end;

/// <summary>Passt die Symbolart AKind zum Filter der Anfrage (an Typpositionen nur Typen)?</summary>
function KindAllowed(ACollector: TCompletionCollector; AKind: TIndexSymbolKind): Boolean;
begin
  Result := (ACollector.FContext.Filter <> TCompletionFilter.Types) or (AKind in cIndexTypeKinds);
end;

/// <summary>Gehört ASymbol nicht zu AddUnavailable? Mitglieder nicht geltender Zweige zeigt AddUnavailableMembers
/// hinter "Objekt.", aus fremden Units nur das Interface.</summary>
function SkipsUnavailable(ACollector: TCompletionCollector; const ASymbol: TIndexSymbol; AOwnUnit: Boolean;
  AKnown: TDictionary<string, Boolean>): Boolean;
begin
  Result := (ASymbol.Container <> '') or not (ASymbol.InInterface or AOwnUnit) or
    AKnown.ContainsKey(UpperCase(ASymbol.Name)) or not KindAllowed(ACollector, ASymbol.Kind);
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
  mKnown := KnownNames(Self);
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

type
  /// <summary>Suche nach Symbolen nicht eingebundener Units (#180) über den Namensindex (#617). Seit
  /// Speicher-Optimierung Phase 3 über den Katalog: auch Units, deren volle Symbole nicht im Speicher sind.</summary>
  TImportScan = record
    Collector: TCompletionCollector;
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

/// <summary>Passt ASymbol aus AUnitInfo zum Getippten, und lässt der Filter von SetAdmit es zu? Bei raise und
/// Attributen entscheidet die Vorfahrenkette im Katalog (L3, TCompletionAncestry): Die Namensauflösung lud dafür
/// früher jede verdrängte Unit eines Kandidaten und seiner Vorfahren nach. Andere Filter bekommen das Symbol aus dem
/// Katalog samt Vorfahren.</summary>
function SymbolAdmitted(ACollector: TCompletionCollector; const AUnitInfo: TCatalogUnit;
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
    KindAllowed(Collector, ASymbol.Kind);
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
function GenericFollows(ACollector: TCompletionCollector): Boolean;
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
function UsesEditsFor(ACollector: TCompletionCollector; const AUnitName: string; out AEdits: TArray<TRuleEdit>;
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
function AddImport(ACollector: TCompletionCollector; const AUnitInfo: TCatalogUnit; const ASymbol: TCatalogSymbol;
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
procedure MergeImport(ACollector: TCompletionCollector; APosition: Integer; const ASymbol: TCatalogSymbol);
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
procedure AddImports(ACollector: TCompletionCollector; AWanted: TDictionary<string, Boolean>);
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
  mScan.Known := KnownNames(ACollector);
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

procedure TCompletionCollector.AddFromOtherUnits;
begin
  AddImports(Self, nil);
end;

procedure TCompletionCollector.AddFromOtherUnits(const ANames: TArray<string>);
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
function AddIdeType(ACollector: TCompletionCollector; const AType: TIdeTypeEntry; AUsed: Boolean): Boolean;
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
function IdeTypeAdmitted(ACollector: TCompletionCollector; const AType: TIdeTypeEntry): Boolean;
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

procedure TCompletionCollector.AddIdeTypes;
var
  mKnown: TDictionary<string, Boolean>;
  mType: TIdeTypeEntry;
  mUsed: TArray<string>;
  mOwn: string;
  mAdded, mRank: Integer;
begin
  if (Length(FRequest.IdeTypes) = 0) or not KindAllowed(Self, TIndexSymbolKind.ClassType) or
    (Assigned(FAdmit) and (Ancestry = nil)) then
  begin
    Exit;
  end;
  mKnown := KnownNames(Self);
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
    Collector: TCompletionCollector;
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
    not KindAllowed(Collector, AVariant.Symbol.Kind);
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
function VariantEdits(ACollector: TCompletionCollector; const AVariant: TSameNameVariant; const AKey: string;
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

procedure TCompletionCollector.AddSameNameVariants;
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
function HelperUnitSkipped(ACollector: TCompletionCollector; const AUnitName, AOwn: string;
  const AUsed: TArray<string>): Boolean;
begin
  Result := SameText(AUnitName, AOwn) or TUsesClauses.IsUsed(AUsed, AUnitName,
    ACollector.FRequest.Resolver.Namespaces) or TUsesClauses.IsUsed(AUsed, AUnitName, ['System']);
end;

/// <summary>Kommt AMember als öffentliches, neues und passendes Mitglied des Helpers AHelperName in Frage?
/// </summary>
function HelperMemberWanted(ACollector: TCompletionCollector; const AMember: TIndexSymbol;
  const AHelperName: string; AKnown: TDictionary<string, Boolean>): Boolean;
begin
  Result := SameText(AMember.Container, AHelperName) and
    (AMember.Visibility in [TIndexVisibility.Public, TIndexVisibility.Published]) and
    not AKnown.ContainsKey(UpperCase(AMember.Name)) and ((ACollector.FContext.Prefix = '') or
    (MatchScore(AMember.Name, ACollector.FContext.Prefix, ACollector.FRequest.Matching) <> TFuzzyMatch.cNoMatch));
end;

/// <summary>Mitglieder des Helpers AHelperName aus AUnitInfo mit dem uses-Eintrag AEdit, Stufe ADepth.</summary>
procedure AddHelperMembers(ACollector: TCompletionCollector; const AUnitInfo: TUnitIndex; const AHelperName: string;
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

procedure TCompletionCollector.AddHelpersFromOtherUnits(const ATypes: TArray<TResolvedSymbol>);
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
  mKnown := KnownNames(Self);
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

/// <summary>Passende zuerst (#417): nach Fits gruppiert, sonst in der sortierten Reihenfolge. Ein vorzuwählendes
/// Schlüsselwort der Stelle (Lead cLeadPreselect) steht davor: Dort folgt kein Wert, sondern das Wort.</summary>
procedure OrderFitting(AList: TList<TScoredItem>);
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

/// <summary>Passt nichts, entfällt die Gruppierung nach dem erwarteten Typ.</summary>
procedure ClearExpected(AList: TList<TScoredItem>);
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

/// <summary>Kürzt AList auf ARoom Einträge. Nahe Einträge (lokal, Parameter, eigene Mitglieder ohne geerbte,
/// eigene Unit) nie abschneiden: Bei Formularen mit Hunderten geerbten Mitgliedern verdrängten kurze geerbte
/// Namen sonst die eigenen Methoden mit längerem Namen (Rückmeldung 15.10.2026). Die Reihenfolge bleibt.
/// Look-ahead: Einträge mit dem Namen AWholeWord (ganzes Wort unter dem Cursor) bleiben immer, auch über ARoom
/// hinaus; '' ohne.</summary>
procedure KeepRoom(AList: TList<TScoredItem>; ARoom: Integer; const AWholeWord: string);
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

/// <summary>Stufe von AItem für APrefix (nicht leer) in einer Anweisung (TCompletionCollector.MarkLeads).</summary>
function LeadOf(const AItem: TCompletionItem; const APrefix: string): Integer;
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
      mScored.Lead := LeadOf(mScored.Item, FContext.Prefix);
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
    OrderFitting(FList);
  end
  else if not AStaged then
  begin
    ClearExpected(FList);
  end;
  mRoom := Max(0, MaxItems - FSent);
  if FList.Count > mRoom then
  begin
    FTruncated := True;
    KeepRoom(FList, mRoom, FContext.WholeWord);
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

const
  /// <summary>Wort der Sichtbarkeit nicht sichtbarer Mitglieder (K5) wie im Quelltext; '' für sichtbare.</summary>
  cHiddenWords: array[TIndexVisibility] of string = ('', '', 'protected', 'strict protected', 'private',
    'strict private');

/// <summary>Sichtbarkeit des Mitglieds namens AName aus AMembers als Wort (K5); '' ohne.</summary>
function HiddenWordOf(const AMembers: TArray<TResolvedSymbol>; const AName: string): string;
var
  mMember: TResolvedSymbol;
begin
  for mMember in AMembers do
  begin
    if SameText(mMember.Name, AName) then
    begin
      Exit(cHiddenWords[mMember.Visibility]);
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

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.CompletionCollector', cTexts);

end.
