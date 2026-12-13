unit dpcc.Core.Completion.Contract;

// Datenquelle der Vervollständigung (#408): Die Oberfläche (Popup, #410) kennt
// nur IDpccCompletionProvider und weiß nicht, woher die Einträge kommen.
// Standardquelle ist der dpcc-Server; weitere Quellen
// (XMLDoc-Tags #435, DelphiLSP #63, Testdaten) werden über TDpccCompletionProviders
// zusammengeführt.
//
// Ablauf: Query kehrt sofort zurück. Die Quelle liefert ihre Einträge in
// beliebig vielen Teilmengen über AddItems und meldet zum Schluss genau einmal
// Complete, auch wenn sie nichts gefunden hat oder ein Fehler auftrat. Beides
// darf aus jedem Thread kommen; die Oberfläche leitet es selbst in den
// Hauptthread. Nach Cancel oder einem neuen Query ruft die Quelle die Senke
// des alten Query nicht mehr auf.

interface

uses
  System.SysUtils,
  dpcc.Core.Documentation.Contract;

{$SCOPEDENUMS ON}

type
  /// <summary>Was an der Cursorstelle vervollständigt wird.</summary>
  TDpccContextKind = (Unknown, Identifier, MemberAccess, ClassDeclaration, EventAssignment, Directive, XmlDoc);

  /// <summary>Art eines Eintrags (Symbol und Badge im Popup, #421).</summary>
  TDpccItemKind = (Unknown, Method, Function_, Procedure_, Constructor_, Destructor_, Property_, Field, Event,
    Variable, Parameter, Constant, Type_, Class_, Interface_, Record_, Enum, EnumMember, Unit_, Keyword, Snippet,
    XmlDocTag);

  TDpccVisibility = (Unknown, StrictPrivate, Private_, StrictProtected, Protected_, Public_, Published_);

  /// <summary>Lernende Gewichtung (#418): zuletzt bzw. häufig gewählt.</summary>
  TDpccUsageMark = (None, Recent, Frequent);

  /// <summary>Stufe der Liste (K5): Usual ist die übliche Liste; More kommt mit einem zweiten Strg+Leertaste an
  /// derselben Stelle und bringt dazu nicht sichtbare Mitglieder (markiert, am Ende), Symbole aller Units des
  /// Index ohne Mindestlänge des Anfangs und eine großzügigere Grenze.</summary>
  TDpccListLevel = (Usual, More);

  /// <summary>Wie sicher die Quelle den Kontext bestimmen konnte (#457): sicher, eingeschränkt (Syntaxfehler vor dem
  /// Cursor in der aktuellen Routine), unbekannt (dazu keine Einträge).</summary>
  TDpccSyntaxTrust = (Sure, Limited, Unknown);

  /// <summary>Hinweis bei unvollständigem Code (#457): Status und erster Fehler, Zeile und Spalte 0-basiert.
  /// </summary>
  TDpccSyntaxNotice = record
    Trust: TDpccSyntaxTrust;
    Line: Integer;
    Character: Integer;
    Message: string;
  end;

  /// <summary>Zustand einer abgerufenen Liste: gekürzt (LSP isIncomplete, #431) und Hinweis bei unvollständigem
  /// Code (#457).</summary>
  TDpccFetchState = record
    Incomplete: Boolean;
    Syntax: TDpccSyntaxNotice;
  end;

  /// <summary>Textänderung, 0-basiert in UTF-16-Einheiten wie im LSP.</summary>
  TDpccTextEdit = record
    StartLine: Integer;
    StartCharacter: Integer;
    EndLine: Integer;
    EndCharacter: Integer;
    NewText: string;
  end;

  /// <summary>Besondere Werte von TDpccContext.Trigger.</summary>
  TDpccTriggers = record
  public const
    /// <summary>Verlauf der Debug-Dialoge (#538) statt einer Anfrage an den Server.</summary>
    cHistory = 'history';
  end;

  TDpccContext = record
    FileName: string;
    /// <summary>Editortext beim Auslösen, im Hauptthread gelesen (auch ungespeichert).</summary>
    Text: string;
    /// <summary>0-basiert.</summary>
    Line: Integer;
    /// <summary>0-basiert, UTF-16-Einheiten.</summary>
    Character: Integer;
    /// <summary>Schon getippter Anfang des Namens.</summary>
    Prefix: string;
    /// <summary>Wortrest rechts des Cursors bis zum Wortende ("ing" in "str|ing"); '' am Wortende. Ist Prefix +
    /// Rest der Name eines Eintrags, wählt die Liste ihn vor (Look-ahead); gefiltert wird nur nach Prefix.
    /// </summary>
    Rest: string;
    /// <summary>Erwarteter Typ an der Stelle, '' wenn unbekannt.</summary>
    ExpectedType: string;
    Kind: TDpccContextKind;
    /// <summary>Automatisch nach diesem Zeichen geöffnet, '' bei Strg+Leer. Nach "[" (#448) bietet der Server nur
    /// Mengenwerte an; ohne die bleibt das Popup zu.</summary>
    Trigger: string;
    /// <summary>Von der IDE oder nach einem Zeichen geöffnet, nicht mit Strg+Leer. Nach Esc im selben Wort
    /// öffnet dpcc dann nicht wieder (#414).</summary>
    Automatic: Boolean;
    /// <summary>Beim Tippen eines Bezeichners automatisch geöffnet (L5, completion.autoMinChars). Ohne Einträge
    /// schließt die Liste dann still; ist das getippte Wort schon der gewählte Name, gehört Enter dem Editor.
    /// </summary>
    Typed: Boolean;
    /// <summary>Diagnosemodus (#479): Zeitstempel (TDpccQueryTimings.Stamp) des auslösenden Ereignisses, ab dem
    /// der Kontext ermittelt wurde; 0 = nicht gemessen.</summary>
    Started: Int64;
    /// <summary>Stufe der Liste (K5); Vorgabe Usual. More schickt der Server-Anbieter als "dpccLevel": 2 mit.
    /// </summary>
    Level: TDpccListLevel;
  end;

  /// <summary>Zeile von „Alle Felder zuweisen“ (#491): Feld, sein Typ und die Zuweisung samt Zeilenumbruch und
  /// Einrückung für die nächste Zeile.</summary>
  TDpccAssignment = record
    Name: string;
    Detail: string;
    Text: string;
  end;

  TDpccCompletionItem = record
    Name: string;
    Kind: TDpccItemKind;
    /// <summary>Signatur bzw. Typangabe, z. B. "procedure Add(const S: string)".</summary>
    Signature: string;
    ReturnType: string;
    DeclaringClass: string;
    DeclaringUnit: string;
    Visibility: TDpccVisibility;
    /// <summary>z. B. virtual, override, deprecated. Aus der Liste des Servers kommt nur deprecated (tags [1]).
    /// </summary>
    Directives: TArray<string>;
    /// <summary>XMLDoc bzw. Dokumentation als Klartext.</summary>
    Documentation: string;
    /// <summary>Signaturen der weiteren Überladungen.</summary>
    Overloads: TArray<string>;
    /// <summary>Unit des Symbols ist schon eingebunden (sonst trägt AdditionalEdits sie ein, #180).</summary>
    UnitUsed: Boolean;
    /// <summary>Text beim Übernehmen; '' = Name. "$0" markiert die Cursorposition danach.</summary>
    InsertText: string;
    /// <summary>Text, gegen den gefiltert wird; '' = Name.</summary>
    FilterText: string;
    /// <summary>Rang der Quelle, kleiner = weiter oben.</summary>
    Rank: Integer;
    /// <summary>Weitere Änderungen beim Übernehmen, z. B. der uses-Eintrag.</summary>
    AdditionalEdits: TArray<TDpccTextEdit>;
    /// <summary>Ersetzt TextEdit statt des getippten Worts, z. B. bei Postfix-Vorlagen wie Liste.for (#188):
    /// vom Anfang des Ausdrucks bis zum Cursor.</summary>
    HasTextEdit: Boolean;
    TextEdit: TDpccTextEdit;
    /// <summary>Daten der Quelle, um Details nachzufragen (#424); '' ohne.</summary>
    ResolveData: string;
    /// <summary>Vererbungstiefe bei Mitgliedern: 0 = eigener Typ, 1 = direkter Vorfahr (#419).</summary>
    Depth: Integer;
    /// <summary>Mitglied aus einem Class- bzw. Record-Helper (#456).</summary>
    IsHelper: Boolean;
    /// <summary>Bedingung der Deklaration ("WIN64", "platform"); '' = immer (#476).</summary>
    Condition: string;
    /// <summary>Feld im varianten Teil eines Records: Marken seines Zweigs ("0", "1 › 0", #846); '' = keiner.
    /// </summary>
    VariantBranch: string;
    /// <summary>Unter der aktiven Konfiguration nicht deklariert: abgeschwächt und am Ende (#476).</summary>
    Unavailable: Boolean;
    /// <summary>Nur auf Stufe More (K5): Mitglied, das an der Stelle nicht sichtbar ist (private, protected einer
    /// fremden Klasse); Visibility nennt seine Sichtbarkeit. Markiert, abgeschwächt und ganz am Ende.</summary>
    Hidden: Boolean;
    /// <summary>Gültigkeitsbereich (#488): 1 lokal, 2 Parameter, 3 Mitglied von Self, 4 eigene Unit,
    /// 5 andere Unit, 6 Mitglied eines with-Objekts (#481); 0 ohne Angabe.</summary>
    Scope: Integer;
    /// <summary>Verdeckte gleichnamige Deklarationen weiter außen (#488), z. B. "Feld TKunde.Total";
    /// das Detailpanel nennt sie.</summary>
    Hides: TArray<string>;
    /// <summary>Bei Scope 6 (#481): Ausdruck des with-Objekts ("qryOrders") und verdeckte lokale Namen bzw.
    /// Mitglieder von Self ("Self.Name"), als Marken „aus …“ und „verdeckt …“.</summary>
    WithOrigin: string;
    WithShadows: TArray<string>;
    /// <summary>ResolveData der weiteren Überladungen (#425); die erste ist ResolveData.</summary>
    OverloadData: TArray<string>;
    /// <summary>Routine mit Parametern (#430): beim Übernehmen Klammern ergänzen.</summary>
    HasParameters: Boolean;
    /// <summary>Vom Controller gesetzt (#418).</summary>
    Usage: TDpccUsageMark;
    /// <summary>Angeheftet (#458), vom Controller gesetzt: steht vor allen anderen Gruppen, wenn er zum
    /// getippten Präfix passt, und trägt links einen Stern.</summary>
    Favorite: Boolean;
    /// <summary>Erwarteter Typ an der Stelle (#417, #444); '' ohne. Die Liste gruppiert dann nach Fits.</summary>
    ExpectedType: string;
    /// <summary>Eintrag passt zu ExpectedType.</summary>
    Fits: Boolean;
    /// <summary>Kettenvorschlag zum erwarteten Typ (K7, Server data.chain, nur auf Stufe More): Name ist die ganze
    /// Kette ("Customer.Address.City"), Detail der Ergebnistyp. Eigene Gruppe hinter den direkt passenden Einträgen,
    /// das Getippte filtert über jedes Glied; der textEdit ersetzt das Getippte durch die Kette, ohne Klammern.
    /// </summary>
    Chain: Boolean;
    /// <summary>Zielvariable der Zuweisung, deren rechte Seite hier beginnt ("Fertig := |", Server data.target), wenn
    /// der erwartete Typ eigene Werte hat (Aufzählung, Boolean): Bei gleicher Treffergüte steht sie hinter den
    /// übrigen passenden Einträgen, sie bleibt aber in der Liste.</summary>
    AssignTarget: Boolean;
    /// <summary>Vom Server zur Vorwahl bestimmt (LSP preselect): Schlüsselwort am Anfang einer Deklaration, wo kein
    /// vorhandener Bezeichner gilt ("v" vor dem Rumpf meint var). Beginnt sein Name mit dem Getippten, steht es
    /// vor allen anderen Treffern und ist damit vorgewählt.</summary>
    Preselect: Boolean;
    /// <summary>Eintrag erzeugt Code („Neue Methode …“, #444): in Akzentfarbe, zuletzt. Ausnahme: mit Preselect und
    /// FilterText („var Year: Word anlegen“ am Argument eines Aufrufs) steht er ganz oben, solange das Getippte der
    /// Anfang von FilterText ist.</summary>
    IsAction: Boolean;
    /// <summary>Postfix-Vorlage des Servers (#188): steht hinter allen Mitgliedern, Marke „Postfix“; gefiltert wird
    /// über FilterText (Kürzel).</summary>
    Postfix: Boolean;
    /// <summary>Wert einer Aufzählung (#448): Stelle in der Deklaration ab 1, 0 sonst. Ohne Getipptes stehen die
    /// Werte in dieser Reihenfolge vor den übrigen passenden Einträgen.</summary>
    Ordinal: Integer;
    /// <summary>Mengenmodus (#448): Aufzählungstyp der Menge, '' sonst. Dann zeigt das Popup
    /// Kontrollkästchen.</summary>
    SetOf: string;
    /// <summary>Im Mengenmodus angehakt.</summary>
    Checked: Boolean;
    /// <summary>Im Mengenmodus: was Enter ersetzt, von "[" bis hinter "]" (NewText leer).</summary>
    SetRange: TDpccTextEdit;
    /// <summary>Steht immer oben und passt zu jedem getippten Wort („Alle Werte einfügen“, #449).</summary>
    Pinned: Boolean;
    /// <summary>Zahl als Tag, etwa die fehlenden Werte (#449); 0 ohne.</summary>
    Count: Integer;
    /// <summary>Deklariert diesen unbekannten Namen (#471): Gruppe „Name ist unbekannt“ am Ende der Liste.</summary>
    Unknown: string;
    /// <summary>Interface implementieren (#466): Liste mit Kontrollkästchen wie im Mengenmodus (SetOf = Interfaces,
    /// SetRange = getipptes Wort); Enter übernimmt die AdditionalEdits aller angehakten Einträge.</summary>
    Batch: Boolean;
    /// <summary>Hinweis „3 Methoden von IExporter fehlen“ (#466): ganz oben, nie vorgewählt.</summary>
    Hint: Boolean;
    /// <summary>Komponente aus dem Formular (#455): Name des Formulars, '' sonst. Gruppe „Formular …“ ganz
    /// oben.</summary>
    Form: string;
    /// <summary>Die Komponente passt nur über ihren Typ ("button" → btnSave): immer sichtbar, hinter den
    /// Namenstreffern.</summary>
    ByType: Boolean;
    /// <summary>Sender mit Typumwandlung (#480): Typ, als der Sender gilt („als TButton“); '' sonst.</summary>
    Sender: string;
    /// <summary>Komponenten, denen der Ereignisbehandler zugewiesen ist: "btnSave, btnLoad".</summary>
    SenderOf: string;
    /// <summary>Typkonvertierung (#490): Umwandlung in diesen Typ („→ string“), Name ist der Ausdruck
    /// (Count.ToString); ConvertFrom ist der Name des Originals, vor dem der Eintrag steht und nach dem er
    /// filtert. '' bei anderen Einträgen.</summary>
    Conversion: string;
    ConvertFrom: string;
    /// <summary>Gleitkommawert für eine Ganzzahl (#490): sein Typ; das Detailpanel nennt Round und Trunc.</summary>
    Lossy: string;
    /// <summary>„Alle Felder zuweisen“ mit mehr als 15 Feldern (#491): Übernehmen zeigt erst diese Zeilen mit
    /// Kontrollkästchen. Leer bei anderen Einträgen.</summary>
    Assignments: TArray<TDpccAssignment>;
    /// <summary>Zeile dieser Liste (#491, Batch): Überschrift „Alle Felder zuweisen · Typ“.</summary>
    Assign: Boolean;
    /// <summary>Feld- oder Parametername (#461): Datenmenge, aus der er stammt; '' sonst.</summary>
    DataSet: string;
    /// <summary>Kurzform der SQL-Anweisung für die Fußzeile; '' ohne Anweisung.</summary>
    DataSource: string;
    /// <summary>Freigabe absichern (#489): Angebot nach dem ";" eines Konstruktors. Weitertippen verwirft es.</summary>
    Guard: Boolean;
    /// <summary>Code-Vorlage der IDE (T3, nur Betriebsart Plugin): ihr Kürzel und ihre Datei; '' bei anderen
    /// Einträgen. Übernehmen setzt die Vorlage über die IDE ein (dpcc.Core.Completion.Templates).</summary>
    CodeTemplate: string;
    TemplateFile: string;
    /// <summary>Eintrag mit Platzhaltern (#51, vom Server mit insertTextFormat 2): Text mit Platzhaltern
    /// (${1:Name}, $0, Format von TDpccPlaceholderText); '' sonst. Beim Übernehmen setzt der Editor ihn mit der
    /// Einrückung der Zeile ein und startet den Platzhalter-Modus.</summary>
    PlaceholderText: string;
    /// <summary>Auch die AdditionalEdits tragen Platzhalter im Format von PlaceholderText (#473); gleiche Nummern
    /// sind mit denen des Haupttexts verknüpft (der Name eines resourcestring an Stelle und Deklaration).</summary>
    LinkedEdits: Boolean;
    /// <summary>Befehl des Servers, den der Editor nach dem Übernehmen ausführt (workspace/executeCommand, #473);
    /// '' ohne. CommandArguments: die Argumente als JSON-Array.</summary>
    Command: string;
    CommandArguments: string;
    /// <summary>Typargument nach "TFoo&lt;" (#450): Typparameter ("T"), sein Constraint ("class"), der Code der
    /// Erklärung (classes, values, constructible, implements:X, descends:X) und die ausgeblendeten Arten
    /// ("records,enums"); '' sonst.</summary>
    TypeParam: string;
    Constraint: string;
    ConstraintHint: string;
    HiddenKinds: string;
    /// <summary>Gebräuchlicher Grundtyp an einer Typ-Stelle (Server data.commonType): Rang in dessen Tabelle ab 1
    /// (Integer, string, Boolean …); 0 sonst. Bei gleicher Treffergüte steht er vor den übrigen Einträgen.</summary>
    CommonType: Integer;
    /// <summary>As…-Eigenschaft zur Feldart hinter FieldByName('Preis'). (Server data.fieldKind): Herkunft der
    /// Feldart ("TCurrencyField"), '' sonst. Steht vorn in ihrer Gruppe, mit Präfix vor gleich guten Treffern.
    /// </summary>
    FieldKind: string;
    /// <summary>Attribut nach "[" (#465): Name ohne Endung Attribute, Badge "at".</summary>
    Attribute: Boolean;
    /// <summary>Gerüst einer anonymen Methode (#468): erwarteter Methodenreferenztyp, als Tag gezeigt; '' sonst.
    /// </summary>
    MethodRef: string;
    /// <summary>Exception-Klassen (#483): Gruppe ("raise" nach raise, "try" bzw. "general" nach "on E: " mit den
    /// Überschriften „Aus dem try-Block“ und „Allgemein“; '' sonst) und die Klasse eines früheren Zweigs, die diese
    /// schon fängt (Marke „nie erreicht“; '' sonst).</summary>
    ExceptionGroup: string;
    Unreachable: string;
    /// <summary>uses-Abschnitt (#469): Gruppe ("project", "rtl", "library"), Abschnitt, in dem die Unit schon steht
    /// ("interface", "implementation"; '' sonst), Kette eines Zirkelbezugs ("uA → uB → Haupt"; '' ohne), die ersten
    /// exportierten Typen samt ihrer Gesamtzahl und die schon eingebundenen Units für die Fußzeile.</summary>
    UsesGroup: string;
    UsesElsewhere: string;
    UsesCycle: string;
    UsesTypes: TArray<string>;
    UsesTypeCount: Integer;
    UsesHidden: TArray<string>;
    /// <summary>Vollständiger inherited-Aufruf (#482): "same", "overload" bzw. "other"; '' sonst. Dazu die
    /// ausgelassenen abstrakten Vorfahrmethoden ("TBasis.Zeichnen") für die Fußzeile.</summary>
    InheritedMatch: string;
    InheritedAbstract: TArray<string>;
    /// <summary>Gleichnamige Bezeichner aus verschiedenen Units (#475): Variante, die der Compiler wählt
    /// (Marke „aktiv“); bei den übrigen die Unit der aktiven und was Enter tut ("prefix", "prefixAdd", "move",
    /// "add"); alle deklarierenden Units (aktive zuerst) und die ausgeblendeten FMX-Varianten ("Unit.Name").
    /// </summary>
    SameNameActive: Boolean;
    SameNameOf: string;
    SameNameInsert: string;
    SameNameUnits: TArray<string>;
    SameNameHidden: TArray<string>;
    /// <summary>Zahl der Überladungen samt dieser (mindestens 1).</summary>
    function OverloadCount: Integer;
  end;

  TDpccCompletionItems = TArray<TDpccCompletionItem>;

  TDpccDocEntry = record
    /// <summary>Parametername bzw. Exception-Klasse.</summary>
    Name: string;
    Text: string;
  end;

  /// <summary>Details zum gewählten Eintrag für das Detailpanel (#424, #426, #427).</summary>
  TDpccItemDetails = record
    Declaration: string;
    UnitName: string;
    Container: string;
    /// <summary>Mitglied eines Class- bzw. Record-Helpers (#456): Container ist der Helper, das Panel zeigt
    /// „Helper · Unit“.</summary>
    IsHelper: Boolean;
    /// <summary>Unit, die Enter in die uses einträgt (Helper aus nicht eingebundener Unit, #456); '' sonst.
    /// </summary>
    AddsUnit: string;
    /// <summary>public, protected, ... bzw. '' bei Symbolen außerhalb von Klassen.</summary>
    Visibility: string;
    Directives: TArray<string>;
    IsDeprecated: Boolean;
    /// <summary>Text hinter deprecated, '' ohne.</summary>
    DeprecatedText: string;
    Summary: string;
    Returns: string;
    Remarks: string;
    Params: TArray<TDpccDocEntry>;
    Exceptions: TArray<TDpccDocEntry>;
    /// <summary>Vollständige XMLDoc (#654); leer bei fremden Servern (dann gelten Summary bis Exceptions).</summary>
    Doc: TDpccDoc;
    /// <summary>Anzeige laut Server (data.dpcc.xmlDoc); Known = False ohne Angabe.</summary>
    Display: TDpccDocDisplay;
    /// <summary>Vom gewählten Eintrag verdeckte Deklarationen (#488).</summary>
    Hides: TArray<string>;
    /// <summary>with-Objekt, dem der gewählte Eintrag gehört (#481); '' sonst.</summary>
    WithOrigin: string;
    /// <summary>Warum der Eintrag im aktiven Ziel fehlt (#476); '' = verfügbar.</summary>
    Availability: string;
    /// <summary>Gleitkomma für eine Ganzzahl (#490): Typ des Werts und erwarteter Typ; '' sonst.</summary>
    LossyFrom: string;
    LossyTo: string;
    /// <summary>Unit im uses-Abschnitt (#469): Pfad (gekürzt, "$(BDS)\source\…"), die ersten exportierten Typen
    /// und ihre Gesamtzahl, Kette eines Zirkelbezugs ("uA → Haupt") und der Abschnitt, in dem sie schon steht
    /// ("interface", "implementation"); leer sonst.</summary>
    UnitPath: string;
    UnitTypes: TArray<string>;
    UnitTypeCount: Integer;
    UsesCycle: string;
    UsesElsewhere: string;
    /// <summary>Gleichnamige Bezeichner (#475) für „DEKLARIERT IN“: alle Units (die aktive zuerst), die
    /// ausgeblendeten FMX-Varianten ("Unit.Name"), die Unit des gewählten Eintrags und bei einer nicht aktiven
    /// Variante, was Enter tut ("prefix", "prefixAdd", "move", "add"); leer sonst.</summary>
    SameNameUnits: TArray<string>;
    SameNameHidden: TArray<string>;
    SameNameThis: string;
    SameNameInsert: string;
    function IsEmpty: Boolean;
  end;

  TDpccDetailsCallback = reference to procedure(const ADetails: TDpccItemDetails);

  /// <summary>Quelle, die Details zu einem ihrer Einträge nachliefern kann.</summary>
  IDpccCompletionResolver = interface
    ['{7D1E4A92-3B6C-4F8E-A5D0-9C2B81E6F347}']
    /// <summary>Fragt die Details zu AItem an; ACallback im Hauptthread, nur für die jüngste Anfrage.
    /// False, wenn die Quelle zu AItem nichts weiß.</summary>
    function Resolve(const AItem: TDpccCompletionItem; const ACallback: TDpccDetailsCallback): Boolean;
  end;

  IDpccCompletionSink = interface
    ['{5B0E6F3A-2C47-4D8E-9A1F-7E3C2B9D4A61}']
    procedure AddItems(const AItems: TDpccCompletionItems);
    /// <summary>Die Liste ist gekürzt (LSP isIncomplete): Beim Weitertippen neu fragen (#431).
    /// Vor Complete aufzurufen.</summary>
    procedure MarkIncomplete;
    /// <summary>Hinweis bei unvollständigem Code (#457), nur wenn nicht sicher; vor Complete aufzurufen.</summary>
    procedure MarkSyntax(const ANotice: TDpccSyntaxNotice);
    /// <summary>Die Quelle ist fertig; genau einmal je Query.</summary>
    procedure Complete;
  end;

  IDpccCompletionProvider = interface
    ['{C3A8D1E4-6F2B-4B7A-8E5D-1A9F0C3E7B24}']
    /// <summary>Startet die Suche und kehrt sofort zurück; bricht einen laufenden Query ab.</summary>
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    /// <summary>Bricht den laufenden Query ab; seine Senke wird nicht mehr aufgerufen.</summary>
    procedure Cancel;
  end;

  /// <summary>Quelle mit Namen (#493): Die Sicherung zählt ihre Fehler getrennt und schaltet nur sie ab.</summary>
  IDpccNamedProvider = interface
    ['{4E7B2C19-8D3A-4F6E-B1C5-9A0D7E3F2B68}']
    function ProviderName: string;
  end;

implementation

{ TDpccCompletionItem }

function TDpccCompletionItem.OverloadCount: Integer;
begin
  Result := 1 + Length(OverloadData);
end;

{ TDpccItemDetails }

function TDpccItemDetails.IsEmpty: Boolean;
begin
  Result := (Declaration = '') and (Summary = '') and (UnitName = '') and (Availability = '') and (LossyFrom = '') and
    (AddsUnit = '') and (UnitPath = '') and (Length(SameNameUnits) = 0);
end;

end.
