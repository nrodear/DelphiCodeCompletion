unit dpcc.Common.Lsp.Completion.TypingSituations3.Tests;

// Fünf weitere Tippsituationen gegen die Antwort des Servers (textDocument/completion und textDocument/signatureHelp
// über den Dispatcher, Vorgaben nach der Installation). Texte, Stellen und Zwischenstände stehen in
// dpcc.Common.Lsp.Completion.TypingSituations3.Fixture; gefragt wird an jedem Zwischenstand, also im unfertigen Text.
//   S10 Methodenkopf:        procedure Rename(const ANewName: string); / procedure TfrmCustomer.DoSomething(…);
//   S11 Überschreiben:       procedure Loaded; override; / override Destroy / inherited Create(AOwner);
//   S12 Property:            property Name: string read FName write SetName; / FCustomer.Name := s;
//   S13 Exception:           raise EArgumentException.Create('…'); / try … except on E: EConvertError do … end;
//   S14 Generische Sammlung: Numbers: TList<Integer>; / L := TList<Integer>.Create; / L.Add(42); / for x in L do
// Je Stelle stehen hier die Erwartungen des Entwicklers als eigene Tests, ihr Name beginnt mit der Situation. Wo der
// Server anders antwortet, bleibt die Erwartung als Test stehen und wird mit [Ignore('Befund: …')] stillgelegt;
// daneben hält dann ein aktiver Test "…Today…" fest, was heute kommt (wie in
// dpcc.Common.Lsp.Completion.TypingSituations.Tests).
// Die Reihenfolge hier ist die des Servers. Was der Entwickler in der IDE sieht, ordnet und filtert das Plugin neu;
// das prüft dpcc.Core.Completion.TypingSituations3.Tests.

interface

uses
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture,
  dpcc.Common.Lsp.Completion.TypingSituations3.Fixture;

const
  cFindingOverrideOrder =
    'Befund: die Liste zum Überschreiben folgt der Reihenfolge der Vorfahren, nicht dem Getippten: bei ' +
    '"procedure No" steht Loaded vor Notification (das Plugin filtert)';
  cFindingNoDestructorToOverride =
    'Befund: Destroy wird nie zum Überschreiben angeboten: "override De" bringt Loaded, Notification und ' +
    'ToString, "destructor " die allgemeine Liste der Typen';
  cFindingComponentLeads =
    'Befund: die Komponente btnSave des Formulars steht an erster Stelle, auch wo sie nicht passt: nach ' +
    '"inherited ", in der Liste nach "raise " und "on E: " (sonst nur Exception-Klassen) und bei "L := T"';
  cFindingCreateOfferLeads =
    'Befund: bei "read F" steht das angepinnte Angebot "GetName anlegen" vor dem Feld FName';
  cFindingExceptOrder =
    'Befund: bei "ex" stehen Exp, Exit, Exclude, Extended, Exception und Extended80 vor except';
  cFindingHandlerVariableUnknown =
    'Befund: im Zweig "on E: EConvertError do" kennt der Server E nicht: "E." und "E.Me" bringen keinen Eintrag';
  cFindingTypeArgumentOrder =
    'Befund: bei Typargumenten stehen die Grundtypen nicht nach dem Getippten geordnet: bei "TList<Int" Int64 ' +
    'vor Integer, bei "TDictionary<st" string hinter zehn anderen Typen';

type
  [TestFixture]
  TCompletionTypingSituations3Tests = class
  private
    FServer: TSituation3Server;
    FReply: TJSONObject;
    FHelp: TJSONObject;
    /// <summary>Antwort der Vervollständigung an der Marke in AMarked; gehört dem Test und wird in TearDown
    /// freigegeben.</summary>
    function Ask(const AMarked: string; const ATrigger: string = ''): TJSONObject;
    /// <summary>Antwort der Parameterhilfe an der Marke; nil, wenn der Server keine hat.</summary>
    function AskHelp(const AMarked: string): TJSONObject;
    /// <summary>An der Marke steht ALabel mit der Art AKind (CompletionItemKind) in der Antwort.</summary>
    procedure Offers(const AMarked, ALabel: string; AKind: Integer);
    /// <summary>An der Marke steht das Schlüsselwort AWord in der Antwort.</summary>
    procedure OffersKeyword(const AMarked, AWord: string);
    /// <summary>An der Marke stehen alle Namen aus ANames in der Antwort.</summary>
    procedure OffersAll(const AMarked: string; const ANames: array of string; const ATrigger: string = '');
    /// <summary>An der Marke steht keiner der Namen aus ANames in der Antwort.</summary>
    procedure OffersNone(const AMarked: string; const ANames: array of string; const ATrigger: string = '');
    /// <summary>An der Marke steht ALabel an erster Stelle.</summary>
    procedure Leads(const AMarked, ALabel: string; const ATrigger: string = '');
    /// <summary>An der Marke bringt das Auslösezeichen ATrigger keinen einzigen Eintrag.</summary>
    procedure BringsNothing(const AMarked, ATrigger: string);
    /// <summary>Die Parameterhilfe an der Marke zeigt die Routine ARoutine, aktiv ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HelpShows(const AMarked, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Die ganze Zeile der Marke, nachdem der Eintrag ALabel übernommen wurde (textEdit bzw. insertText
    /// anstelle des getippten Worts); ohne die weiteren Änderungen.</summary>
    function AcceptedLine(const AMarked, ALabel: string): string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Die Zwischenstände ergeben zeichengenau die getippten Zeilen, die Stellen liegen, wo sie sollen.
    /// </summary>
    [Test]
    procedure StagesBuildTheTypedLines;

    { S10: procedure Rename(const ANewName: st ▸ string); / function CountOrders: Integ ▸ Integer; /
      procedure TfrmCustomer. ▸ Do ▸ DoSomething(const AName: string); / function TfrmCustomer. ▸ GetTotal }

    /// <summary>In der Klasse wird hinter "const ANewName: " bei st der Typ string angeboten.</summary>
    [Test]
    procedure S10TypesAreOfferedForAParameter;
    /// <summary>Bei st steht string vorn.</summary>
    [Test]
    procedure S10StringLeadsForSt;
    /// <summary>Hinter dem Doppelpunkt eines Parameters stehen Typen (TCustomer), keine Felder und Methoden des
    /// Formulars.</summary>
    [Test]
    procedure S10OnlyTypesAfterTheColonOfAParameter;
    /// <summary>Hinter "function CountOrders: " wird bei Int der Typ Integer angeboten.</summary>
    [Test]
    procedure S10IntegerIsOfferedForTheResult;
    /// <summary>Bei Integ steht Integer vorn.</summary>
    [Test]
    procedure S10IntegerLeadsForInteg;
    /// <summary>Hinter dem Doppelpunkt des Ergebnisses stehen keine Felder und Methoden des Formulars.</summary>
    [Test]
    procedure S10ResultTypeListHasNoMembers;
    /// <summary>Nach "procedure TfrmCustomer." im implementation-Teil steht die noch nicht implementierte Methode
    /// DoSomething vorn, als erste offene (data.ordinal 1).</summary>
    [Test]
    procedure S10UnimplementedMethodLeadsAfterTheDot;
    /// <summary>Danach folgen die schon implementierten Prozeduren in der Reihenfolge der Deklaration.</summary>
    [Test]
    procedure S10ListShowsTheProceduresInOrder;
    /// <summary>Nach "procedure TfrmCustomer." keine Funktionen, kein Konstruktor, keine lokalen Namen, keine
    /// Schlüsselwörter.</summary>
    [Test]
    procedure S10NoFunctionsOrConstructorsAfterProcedure;
    /// <summary>Der Punkt als Auslöser bringt dieselbe Liste wie Strg+Leertaste.</summary>
    [Test]
    procedure S10DotTriggerBringsTheSameList;
    /// <summary>Übernehmen von DoSomething schreibt den ganzen Kopf wie in der Deklaration.</summary>
    [Test]
    procedure S10AcceptWritesTheWholeHead;
    /// <summary>Übernehmen schreibt nur den Kopf; einen Rumpf legt dpcc dabei nicht an.</summary>
    [Test]
    procedure S10AcceptWritesOnlyTheHead;
    /// <summary>Bei "TfrmCustomer.Do" steht DoSomething vorn, Übernehmen ersetzt Do durch den ganzen Kopf.</summary>
    [Test]
    procedure S10TypedStartKeepsTheMethod;
    /// <summary>Stehen die Parameter schon rechts vom Cursor, setzt Übernehmen nur den Namen ein.</summary>
    [Test]
    procedure S10NameOnlyBeforeExistingParameters;
    /// <summary>Nach "function TfrmCustomer." nur die Funktionen: GetTotal (offen) vor IsValid.</summary>
    [Test]
    procedure S10FunctionHeadOffersOnlyFunctions;
    /// <summary>Übernehmen von GetTotal schreibt den Ergebnistyp mit.</summary>
    [Test]
    procedure S10FunctionHeadWritesTheResultType;
    /// <summary>Nach "procedure TfrmC" im implementation-Teil wird die Klasse TfrmCustomer angeboten.</summary>
    [Test]
    procedure S10ClassIsOfferedAfterProcedure;
    /// <summary>Das Semikolon am Ende eines Kopfs bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S10SemicolonBringsNoEntries;

    { S11: procedure ▸ Lo ▸ Loaded; override; / function ▸ ToString / override ▸ Lo, De / destructor ▸ Destroy /
      procedure Loaded; ov ▸ override; / inh ▸ inherited ▸ Cr ▸ Create(AOwner); }

    /// <summary>In der Klasse bringt "procedure " die überschreibbaren Prozeduren der Vorfahren: Loaded und
    /// Notification, als Angebot zum Überschreiben.</summary>
    [Test]
    procedure S11OverridableProceduresAfterProcedure;
    /// <summary>Nach "procedure " stehen genau Loaded und Notification: keine Funktion, kein Konstruktor, kein
    /// Destruktor.</summary>
    [Test]
    procedure S11OnlyProceduresAfterProcedure;
    /// <summary>Übernehmen von Loaded setzt "Loaded; override;" ein.</summary>
    [Test]
    procedure S11LoadedInsertsTheDeclarationWithOverride;
    /// <summary>Übernehmen von Loaded legt den Rumpf mit inherited an.</summary>
    [Test]
    procedure S11LoadedCreatesTheBodyWithInherited;
    /// <summary>Notification übernimmt die Parameter des Vorfahren.</summary>
    [Test]
    procedure S11NotificationKeepsItsParameters;
    /// <summary>Bei No steht Notification vorn.</summary>
    [Test]
    [Ignore(cFindingOverrideOrder)]
    procedure S11NotificationLeadsForNo;
    /// <summary>Heute: bei "procedure No" kommen Loaded und Notification in dieser Reihenfolge.</summary>
    [Test]
    procedure S11TodayLoadedStaysInFrontForNo;
    /// <summary>"function " bringt die virtuelle Funktion ToString; ihr Rumpf liefert "Result := inherited ToString;".
    /// </summary>
    [Test]
    procedure S11FunctionOffersToString;
    /// <summary>Create überschreibt die Klasse schon; "override " bietet es nicht noch einmal an.</summary>
    [Test]
    procedure S11AlreadyOverriddenCreateIsNotOffered;
    /// <summary>"override " bringt Prozeduren und Funktionen der Vorfahren.</summary>
    [Test]
    procedure S11OverrideOffersBothKinds;
    /// <summary>Übernehmen nach "override Lo" macht aus der Zeile die Deklaration "procedure Loaded; override;".
    /// </summary>
    [Test]
    procedure S11OverrideLineBecomesTheDeclaration;
    /// <summary>"override De" bietet den virtuellen Destruktor Destroy an; der Rumpf ruft inherited ohne Result.
    /// </summary>
    [Test]
    [Ignore(cFindingNoDestructorToOverride)]
    procedure S11DestroyIsOfferedAfterOverride;
    /// <summary>"destructor " bietet Destroy mit override an.</summary>
    [Test]
    [Ignore(cFindingNoDestructorToOverride)]
    procedure S11DestroyIsOfferedAfterDestructor;
    /// <summary>Heute: "override De" bringt Loaded, Notification und ToString, "destructor " die Typen, beide ohne
    /// Destroy.</summary>
    [Test]
    procedure S11TodayDestroyIsNotOffered;
    /// <summary>Hinter dem Kopf einer Methode wird bei ov die Direktive override angeboten.</summary>
    [Test]
    procedure S11OverrideIsOfferedAsDirective;
    /// <summary>Bei overr steht override vorn.</summary>
    [Test]
    procedure S11OverrideLeadsForOverr;
    /// <summary>Am Anfang eines Mitglieds wird bei ov das Wort override angeboten.</summary>
    [Test]
    procedure S11OverrideIsOfferedAtTheStartOfAMember;
    /// <summary>Im Rumpf des Konstruktors wird bei inh das Schlüsselwort inherited angeboten.</summary>
    [Test]
    procedure S11InheritedIsOfferedAsKeyword;
    /// <summary>Bei inh steht inherited vorn.</summary>
    [Test]
    procedure S11InheritedLeadsForInh;
    /// <summary>Nach "inherited " steht der Aufruf mit den eigenen Parametern vorn: Create(AOwner), gleiche
    /// Parameter.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S11InheritedCallWithTheOwnParametersLeads;
    /// <summary>Heute: nach "inherited " steht btnSave vor Create(AOwner).</summary>
    [Test]
    procedure S11TodayAComponentPrecedesTheInheritedCall;
    /// <summary>Bei "inherited Cr" setzt Übernehmen "Create(AOwner);" ein.</summary>
    [Test]
    procedure S11InheritedCallInsertsTheArguments;
    /// <summary>Nach "inherited Create(" zeigt die Parameterhilfe den Konstruktor des Vorfahren mit AOwner.
    /// </summary>
    [Test]
    procedure S11ParameterHelpShowsTheInheritedConstructor;
    /// <summary>Das Semikolon hinter Direktive und Aufruf bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S11SemicolonBringsNoEntries;

    { S12: property Name: string r ▸ read ▸ F ▸ FName w ▸ write ▸ S ▸ SetName; / … FActive st, de /
      FCustomer. ▸ Na ▸ Name := }

    /// <summary>Hinter dem Typ einer Property wird bei r das Wort read angeboten.</summary>
    [Test]
    procedure S12ReadIsOfferedAsKeyword;
    /// <summary>Bei r steht read vorn.</summary>
    [Test]
    procedure S12ReadLeadsForR;
    /// <summary>Nach "read " stehen die Felder vom Typ string und die Getter mit Ergebnis string.</summary>
    [Test]
    procedure S12ReadOffersFieldsAndGettersOfTheType;
    /// <summary>Nach "read " keine Felder und Getter anderen Typs, keine Setter, keine Prozeduren.</summary>
    [Test]
    procedure S12ReadLeavesOutOtherTypesAndSetters;
    /// <summary>Unter den Namen (ohne Angebote, Code anzulegen) steht nach "read " das Feld FName zuerst.</summary>
    [Test]
    procedure S12FieldOfTheSameNameComesFirstAfterRead;
    /// <summary>Nach "read " gibt es das Angebot, den Getter GetName anzulegen, samt Deklaration.</summary>
    [Test]
    procedure S12GetterCanBeCreatedAfterRead;
    /// <summary>FName gibt es schon; kein Angebot, es anzulegen.</summary>
    [Test]
    procedure S12NoFieldToCreateWhenItExists;
    /// <summary>Bei "read F" steht FName vorn.</summary>
    [Test]
    [Ignore(cFindingCreateOfferLeads)]
    procedure S12FieldLeadsForF;
    /// <summary>Heute: bei "read F" kommen "GetName anlegen", FName und FCity.</summary>
    [Test]
    procedure S12TodayTheCreateOfferPrecedesTheFieldForF;
    /// <summary>Hinter dem Getter wird bei w das Wort write angeboten.</summary>
    [Test]
    procedure S12WriteIsOfferedBehindTheGetter;
    /// <summary>Nach "write " stehen der Setter SetName und das Feld FName, kein Getter, kein Setter anderen Typs.
    /// </summary>
    [Test]
    procedure S12WriteOffersSetterAndField;
    /// <summary>SetName und FName gibt es schon; nach "write " kein Angebot, Code anzulegen.</summary>
    [Test]
    procedure S12NothingToCreateAfterWrite;
    /// <summary>Bei "write S" steht SetName vorn.</summary>
    [Test]
    procedure S12SetterLeadsForS;
    /// <summary>Hinter den Zugriffen wird bei st das Wort stored angeboten und steht vorn.</summary>
    [Test]
    procedure S12StoredIsOfferedBehindTheAccessors;
    /// <summary>Hinter den Zugriffen wird bei de das Wort default angeboten und steht vorn.</summary>
    [Test]
    procedure S12DefaultIsOfferedBehindTheAccessors;
    /// <summary>Nach "FCustomer." stehen die Properties Name, DisplayName und Age, keine lokale Variable, kein
    /// Schlüsselwort.</summary>
    [Test]
    procedure S12PropertyIsOfferedBehindTheObject;
    /// <summary>Bei Na steht Name vorn.</summary>
    [Test]
    procedure S12NameLeadsForNa;
    /// <summary>Rechts von "FCustomer.Name := " ist string erwartet: s passt, n nicht.</summary>
    [Test]
    procedure S12AssignmentExpectsAString;
    /// <summary>Das Semikolon am Ende der Property und der Zuweisung bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S12SemicolonBringsNoEntries;

    { S13: ra ▸ raise ▸ E ▸ EArg ▸ EArgumentException. ▸ Cr ▸ Create( / try … ex ▸ except / on ▸ on E: ▸ E ▸
      EConvertError do s := E. ▸ Me ▸ Message; / on E: (zweiter Zweig) }

    /// <summary>Bei ra wird raise als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S13RaiseIsOfferedAsKeyword;
    /// <summary>Bei ra steht raise vorn.</summary>
    [Test]
    procedure S13RaiseLeadsForRa;
    /// <summary>Nach "raise " nur Exception-Klassen: die eigene und die der Bibliothek, keine anderen Typen,
    /// Variablen, Routinen oder Schlüsselwörter.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S13OnlyExceptionClassesAfterRaise;
    /// <summary>Bei "raise E" steht die Klasse des Projekts EOrderError vor denen der Bibliothek.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S13OwnExceptionLeadsAfterRaise;
    /// <summary>Heute: nach "raise " und bei "raise E" steht btnSave vor EOrderError; sonst nur Exception-Klassen.
    /// </summary>
    [Test]
    procedure S13TodayAComponentStandsInTheRaiseList;
    /// <summary>Bei EArg steht EArgumentException vorn.</summary>
    [Test]
    procedure S13ArgumentExceptionLeadsForEArg;
    /// <summary>Übernehmen nach raise setzt "EArgumentException.Create('')" ein.</summary>
    [Test]
    procedure S13RaiseInsertsCreateWithAMessage;
    /// <summary>Direkt dahinter steht EArgumentException.CreateFmt mit "CreateFmt('', [])".</summary>
    [Test]
    procedure S13CreateFmtStandsBesideCreate;
    /// <summary>Mit Platzhaltern steht der Cursor nach dem Übernehmen zwischen den Anführungszeichen.</summary>
    [Test]
    procedure S13RaiseWithSnippetsPutsTheCursorIntoTheMessage;
    /// <summary>Nach "EArgumentException." stehen Create und CreateFmt, kein Schlüsselwort.</summary>
    [Test]
    procedure S13CreateIsOfferedBehindTheClass;
    /// <summary>Bei Cr steht Create vorn.</summary>
    [Test]
    procedure S13CreateLeadsForCr;
    /// <summary>Nach "Create(" zeigt die Parameterhilfe den Konstruktor mit Msg.</summary>
    [Test]
    procedure S13ParameterHelpShowsTheMessage;
    /// <summary>Hinter dem try-Block wird bei ex das Schlüsselwort except angeboten.</summary>
    [Test]
    procedure S13ExceptIsOfferedAfterTheTryBlock;
    /// <summary>Bei ex steht except vorn.</summary>
    [Test]
    [Ignore(cFindingExceptOrder)]
    procedure S13ExceptLeadsForEx;
    /// <summary>Heute: bei ex stehen sechs Routinen und Typen vor except.</summary>
    [Test]
    procedure S13TodayIdentifiersPrecedeExceptForEx;
    /// <summary>Im except-Block wird on als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S13OnIsOfferedInTheExceptBlock;
    /// <summary>Nach "on E: " nur Exception-Klassen.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S13OnlyExceptionClassesAfterOnE;
    /// <summary>Nach "on E: " steht EConvertError vorn: StrToInt im try-Block löst sie aus (Gruppe try, passt).
    /// </summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S13ClassFromTheTryBlockLeads;
    /// <summary>Bei "on E: E" bleibt es bei Exception-Klassen, EConvertError vorn.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S13HandlerListKeepsOnlyExceptionClassesWhileTyping;
    /// <summary>Heute: nach "on E: " und bei "on E: E" steht btnSave vor EConvertError (Gruppe try, passt).
    /// </summary>
    [Test]
    procedure S13TodayAComponentStandsInTheHandlerList;
    /// <summary>Nach "E." im Zweig wird Message angeboten.</summary>
    [Test]
    [Ignore(cFindingHandlerVariableUnknown)]
    procedure S13MessageIsOfferedBehindTheHandlerVariable;
    /// <summary>Bei Me steht Message vorn.</summary>
    [Test]
    [Ignore(cFindingHandlerVariableUnknown)]
    procedure S13MessageLeadsForMe;
    /// <summary>Heute: "E." und "E.Me" im Zweig bringen keinen Eintrag.</summary>
    [Test]
    procedure S13TodayTheHandlerVariableBringsNothing;
    /// <summary>Im zweiten Zweig fehlt EConvertError, das der erste schon behandelt; Exception bleibt.</summary>
    [Test]
    procedure S13HandledClassIsMissingInTheNextBranch;
    /// <summary>Das Semikolon hinter raise … bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S13SemicolonBringsNoEntries;

    { S14: Numbers: TList< ▸ Int ▸ Integer>; / Customers: TObjectList< / Ages: TDictionary<st ▸ string, ▸ Integer>; /
      L := T ▸ TList<Integer>. ▸ Cr ▸ Create; / L. ▸ Add( ▸ 42); / for x in ▸ L d ▸ do / D. ▸ Tr / TryGetValue( /
      D.Items[ }

    /// <summary>Nach "TList<" stehen die Typen als Typargument: Integer, string, TCustomer.</summary>
    [Test]
    procedure S14TypeArgumentsAfterTheAngleBracket;
    /// <summary>Nach "TList<" keine Variablen, Felder oder Methoden.</summary>
    [Test]
    procedure S14NoVariablesAsTypeArgument;
    /// <summary>Bei Int steht Integer vorn.</summary>
    [Test]
    [Ignore(cFindingTypeArgumentOrder)]
    procedure S14IntegerLeadsForInt;
    /// <summary>Heute: bei Int steht Int64 vor Integer.</summary>
    [Test]
    procedure S14TodayInt64PrecedesIntegerForInt;
    /// <summary>Die Typargumente tragen den Typparameter T.</summary>
    [Test]
    procedure S14TypeParameterIsNamed;
    /// <summary>TObjectList<T: class> bietet nur Klassen an: TCustomer, nicht Integer oder string.</summary>
    [Test]
    procedure S14ObjectListOffersOnlyClasses;
    /// <summary>Beim Schlüssel des Wörterbuchs steht bei st string vorn.</summary>
    [Test]
    [Ignore(cFindingTypeArgumentOrder)]
    procedure S14StringLeadsForTheKey;
    /// <summary>Heute: beim Schlüssel steht bei st string als letzter von elf Einträgen.</summary>
    [Test]
    procedure S14TodayStringStandsLastForTheKey;
    /// <summary>Nach "TDictionary<string, " wird Integer für TValue angeboten.</summary>
    [Test]
    procedure S14ValueTypeIsOfferedForTheSecondParameter;
    /// <summary>Rechts von "L := " steht bei T der Typ der Variablen, TList, vorn.</summary>
    [Test]
    [Ignore(cFindingComponentLeads)]
    procedure S14ListTypeLeadsAfterTheAssignment;
    /// <summary>Heute: rechts von "L := " steht bei T btnSave vorn, TList an siebter Stelle.</summary>
    [Test]
    procedure S14TodayAComponentPrecedesTheListTypeForT;
    /// <summary>Nach "TList<Integer>." wird Create angeboten.</summary>
    [Test]
    procedure S14CreateIsOfferedBehindTheGenericType;
    /// <summary>Nach "L." stehen Add, Count und Clear, keine lokale Variable.</summary>
    [Test]
    procedure S14MembersOfTheListAfterTheDot;
    /// <summary>Nach "L.Add(" zeigt die Parameterhilfe Add mit dem eingesetzten Typ Integer statt T.</summary>
    [Test]
    procedure S14ParameterHelpShowsTheTypeArgument;
    /// <summary>Nach "for x in " wird die Liste L angeboten, bei L steht sie vorn.</summary>
    [Test]
    procedure S14ListVariableIsOfferedInForIn;
    /// <summary>Hinter der Sammlung wird bei d das Schlüsselwort do angeboten.</summary>
    [Test]
    procedure S14DoIsOfferedBehindTheCollection;
    /// <summary>Nach "D." stehen TryGetValue, ContainsKey, Items und Count.</summary>
    [Test]
    procedure S14DictionaryMembersAfterTheDot;
    /// <summary>Bei Tr steht TryGetValue vorn.</summary>
    [Test]
    procedure S14TryGetValueLeadsForTr;
    /// <summary>Nach "TryGetValue(" ist Key mit dem Typ string aktiv.</summary>
    [Test]
    procedure S14TryGetValueShowsTheKeyType;
    /// <summary>Nach "TryGetValue(s, " ist Value mit dem Typ Integer aktiv.</summary>
    [Test]
    procedure S14TryGetValueShowsTheValueType;
    /// <summary>Nach "D.Items[" zeigt die Parameterhilfe den Index Key mit dem Typ string.</summary>
    [Test]
    procedure S14ItemsShowsTheKeyType;
    /// <summary>Das Semikolon hinter Create und Add bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S14SemicolonBringsNoEntries;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Configuration.Contract;

const
  // CompletionItemKind des LSP.
  cKindMethod = 2;
  cKindConstructor = 4;
  cKindClass = 7;
  cKindKeyword = 14;
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

  /// <summary>Felder und Methoden des Formulars.</summary>
  cFormMembers: array[0..6] of string = ('btnSave', 'FCustomer', 'FOrders', 'DoSomething', 'GetTotal', 'IsValid',
    'Refresh');
  /// <summary>Lokale Variablen von btnSaveClick.</summary>
  cLocals: array[0..4] of string = ('s', 'n', 'x', 'L', 'D');
  /// <summary>Exception-Klassen aus Projekt und Bibliothek.</summary>
  cExceptionClasses: array[0..3] of string = ('Exception', 'EConvertError', 'EArgumentException', 'EOrderError');
  /// <summary>Namen, die keine Exception-Klassen sind.</summary>
  cNoExceptions: array[0..10] of string = ('TCustomer', 'TfrmCustomer', 'TObject', 'TComponent', 'TList', 's', 'n',
    'btnSave', 'FCustomer', 'Refresh', 'StrToInt');

/// <summary>Der Name steht in ANames (Groß-/Kleinschreibung zählt).</summary>
function IsOneOf(const AName: string; const ANames: array of string): Boolean;
var
  mName: string;
begin
  for mName in ANames do
  begin
    if mName = AName then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Erster Eintrag, dessen label in ANames steht; '' ohne.</summary>
function FirstOfNames(AReply: TJSONObject; const ANames: array of string): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if IsOneOf(ReplyLabel(AReply, mIndex), ANames) then
    begin
      Exit(ReplyLabel(AReply, mIndex));
    end;
  end;
end;

/// <summary>Erster Name aus ANames, der in der Antwort fehlt; '' wenn alle da sind.</summary>
function FirstMissing(AReply: TJSONObject; const ANames: array of string): string;
var
  mName: string;
begin
  Result := '';
  for mName in ANames do
  begin
    if ReplyIndexOf(AReply, mName) < 0 then
    begin
      Exit(mName);
    end;
  end;
end;

/// <summary>Erster Eintrag der Art AKind; '' ohne.</summary>
function FirstOfKind(AReply: TJSONObject; AKind: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if ReplyKind(AReply, mIndex) = AKind then
    begin
      Exit(ReplyLabel(AReply, mIndex));
    end;
  end;
end;

/// <summary>Stelle des ersten Eintrags mit dem label ALabel und der Art AKind; -1 ohne.</summary>
function IndexOfKind(AReply: TJSONObject; const ALabel: string; AKind: Integer): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if (ReplyLabel(AReply, mIndex) = ALabel) and (ReplyKind(AReply, mIndex) = AKind) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

/// <summary>Eintrag an der Stelle AIndex der Antwort; nil außerhalb.</summary>
function ItemAt(AReply: TJSONObject; AIndex: Integer): TJSONObject;
begin
  Result := nil;
  if (AIndex >= 0) and (AIndex < ReplyCount(AReply)) then
  begin
    Result := ReplyItems(AReply).Items[AIndex] as TJSONObject;
  end;
end;

/// <summary>Wahrheitswert unter APath im Eintrag; False ohne.</summary>
function Flag(AItem: TJSONObject; const APath: string): Boolean;
begin
  Result := (AItem <> nil) and AItem.GetValue<Boolean>(APath, False);
end;

/// <summary>Der Eintrag passt zum erwarteten Typ (data.fits = true).</summary>
function Fits(AItem: TJSONObject): Boolean;
begin
  Result := Flag(AItem, 'data.fits');
end;

/// <summary>Text unter APath im Eintrag; '' ohne.</summary>
function TextOf(AItem: TJSONObject; const APath: string): string;
begin
  Result := '';
  if AItem <> nil then
  begin
    Result := AItem.GetValue<string>(APath, '');
  end;
end;

/// <summary>Der Eintrag bringt weitere Änderungen mit, etwa den Rumpf einer Methode.</summary>
function HasMoreEdits(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue('additionalTextEdits') is TJSONArray) and
    (TJSONArray(AItem.GetValue('additionalTextEdits')).Count > 0);
end;

/// <summary>Eingesetzter Text aller weiteren Änderungen des Eintrags hintereinander.</summary>
function MoreEditsText(AItem: TJSONObject): string;
var
  mEdit: TJSONValue;
begin
  Result := '';
  if HasMoreEdits(AItem) then
  begin
    for mEdit in TJSONArray(AItem.GetValue('additionalTextEdits')) do
    begin
      Result := Result + mEdit.GetValue<string>('newText', '');
    end;
  end;
end;

/// <summary>Erster Eintrag mit der Aktion AAction (data.action); nil ohne.</summary>
function ItemWithAction(AReply: TJSONObject; const AAction: string): TJSONObject;
var
  mIndex: Integer;
begin
  Result := nil;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if TextOf(ItemAt(AReply, mIndex), 'data.action') = AAction then
    begin
      Exit(ItemAt(AReply, mIndex));
    end;
  end;
end;

/// <summary>Ein Eintrag mit der Aktion create setzt AText ein.</summary>
function CreatesName(AReply: TJSONObject; const AText: string): Boolean;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if (TextOf(ItemAt(AReply, mIndex), 'data.action') = 'create') and
      (InsertedText(ItemAt(AReply, mIndex)) = AText) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Die ersten ACount labels ohne die Einträge, die Code anlegen (data.action = create), durch
/// Leerzeichen getrennt.</summary>
function NamesWithoutCreate(AReply: TJSONObject; ACount: Integer): string;
var
  mIndex, mCount: Integer;
begin
  Result := '';
  mCount := 0;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if mCount >= ACount then
    begin
      Break;
    end;
    if TextOf(ItemAt(AReply, mIndex), 'data.action') <> 'create' then
    begin
      if mCount > 0 then
      begin
        Result := Result + ' ';
      end;
      Result := Result + ReplyLabel(AReply, mIndex);
      Inc(mCount);
    end;
  end;
end;

/// <summary>Der Stand als Text für Meldungen: die Zeile der Marke bis zur Marke.</summary>
function Where(const AMarked: string): string;
begin
  Result := '"' + TSituationServer.LineOf(AMarked) + '"';
end;

function Esc(const AText: string): string;
begin
  Result := AText.Replace(#13, '\r').Replace(#10, '\n');
end;

{ TCompletionTypingSituations3Tests }

procedure TCompletionTypingSituations3Tests.WarmUpFirstUse;
var
  mSettings: TCompletionSettings;
begin
  Setup;
  try
    Ask(TSituation3Server.InForm(cS10DeclSt));
    Ask(TSituation3Server.InImpl(cS10Head), '.');
    Ask(TSituation3Server.InForm(cS11Proc));
    Ask(TSituation3Server.InForm(cS11Override));
    Ask(TSituation3Server.InCreate(cS11Inherited));
    Ask(TSituation3Server.InCustomer(cS12Read));
    Ask(TSituation3Server.InCustomer(cS12FlagSt));
    Ask(TSituation3Server.InBody(cS12ObjDot), '.');
    Ask(TSituation3Server.InBody(cS13Raise));
    Ask(TSituation3Server.InBody(cS13Handler));
    Ask(TSituation3Server.InVar(cS14Var));
    Ask(TSituation3Server.InBody(cS14AddDot), '.');
    AskHelp(TSituation3Server.InBody(cS13RaiseOpen));
    AskHelp(TSituation3Server.InBody(cS14AddOpen));
    SignatureState(FHelp);
    ActiveSignatureLabel(FHelp);
    ActiveParameterText(FHelp);
    mSettings := TCompletionSettings.Default;
    mSettings.PostfixTemplates := False;
    FServer.Settings := mSettings;
    Ask(TSituation3Server.InBody(cS14AddDot), '.');
    FirstOfNames(FReply, cLocals);
    FirstMissing(FReply, cExceptionClasses);
    FirstOfKind(FReply, cKindKeyword);
    IndexOfKind(FReply, 'Add', cKindMethod);
    ItemWithAction(FReply, 'create');
    CreatesName(FReply, 'GetName');
    NamesWithoutCreate(FReply, cShown);
    MoreEditsText(ItemAt(FReply, 0));
    InsertedText(ItemAt(FReply, 0));
    Fits(ItemAt(FReply, 0));
    TextOf(ItemAt(FReply, 0), 'data.expected');
    ReplyHead(FReply, cShown);
    ReplyNames(FReply, cShown);
    Esc(cEol);
    Where(TSituation3Server.InBody(cS14AddDot));
    AcceptedLine(TSituation3Server.InImpl(cS10Head), 'DoSomething');
  finally
    TearDown;
  end;
end;

procedure TCompletionTypingSituations3Tests.Setup;
begin
  FReply := nil;
  FHelp := nil;
  FServer := TSituation3Server.Create;
end;

procedure TCompletionTypingSituations3Tests.TearDown;
begin
  FreeAndNil(FReply);
  FreeAndNil(FHelp);
  FreeAndNil(FServer);
end;

function TCompletionTypingSituations3Tests.Ask(const AMarked, ATrigger: string): TJSONObject;
begin
  FreeAndNil(FReply);
  FReply := FServer.Complete(AMarked, ATrigger);
  Result := FReply;
end;

function TCompletionTypingSituations3Tests.AskHelp(const AMarked: string): TJSONObject;
begin
  FreeAndNil(FHelp);
  FHelp := FServer.Signature(AMarked);
  Result := FHelp;
end;

procedure TCompletionTypingSituations3Tests.Offers(const AMarked, ALabel: string; AKind: Integer);
var
  mReply: TJSONObject;
begin
  mReply := Ask(AMarked);
  Assert.IsTrue(IndexOfKind(mReply, ALabel, AKind) >= 0,
    Format('%s: %s/%d angeboten; %s', [Where(AMarked), ALabel, AKind, ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations3Tests.OffersKeyword(const AMarked, AWord: string);
begin
  Offers(AMarked, AWord, cKindKeyword);
end;

procedure TCompletionTypingSituations3Tests.OffersAll(const AMarked: string; const ANames: array of string;
  const ATrigger: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(AMarked, ATrigger);
  Assert.AreEqual('', FirstMissing(mReply, ANames), Where(AMarked) + ': fehlt; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.OffersNone(const AMarked: string; const ANames: array of string;
  const ATrigger: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(AMarked, ATrigger);
  Assert.AreEqual('', FirstOfNames(mReply, ANames), Where(AMarked) + ': gehört nicht dazu; ' +
    ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.Leads(const AMarked, ALabel, ATrigger: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(AMarked, ATrigger);
  Assert.AreEqual(ALabel, ReplyLabel(mReply, 0), Format('%s: %s vorn (steht an Stelle %d); %s', [Where(AMarked),
    ALabel, ReplyIndexOf(mReply, ALabel), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations3Tests.BringsNothing(const AMarked, ATrigger: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(AMarked, ATrigger);
  Assert.AreEqual(0, ReplyCount(mReply),
    Format('%s, Auslöser "%s": %s', [Where(AMarked), ATrigger, ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations3Tests.HelpShows(const AMarked, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
var
  mHelp: TJSONObject;
begin
  mHelp := AskHelp(AMarked);
  Assert.IsNotNull(mHelp, Where(AMarked) + ': Parameterhilfe von ' + ARoutine);
  Assert.IsTrue(ActiveSignatureLabel(mHelp).Contains(ARoutine),
    Where(AMarked) + ': Signatur von ' + ARoutine + '; ' + SignatureState(mHelp));
  Assert.AreEqual(AParameter, mHelp.GetValue<Integer>('activeParameter', -1),
    Where(AMarked) + ': aktiver Parameter; ' + SignatureState(mHelp));
  Assert.IsTrue(ActiveParameterText(mHelp).Contains(AParameterPart),
    Where(AMarked) + ': Parameter mit "' + AParameterPart + '"; ' + SignatureState(mHelp));
end;

function TCompletionTypingSituations3Tests.AcceptedLine(const AMarked, ALabel: string): string;
var
  mReply, mItem: TJSONObject;
  mText, mLineText: string;
  mLine, mCharacter, mStart: Integer;
  mEdits: TJSONArray;
begin
  mReply := Ask(AMarked);
  mItem := ReplyItem(mReply, ALabel);
  Assert.IsNotNull(mItem, Where(AMarked) + ': ' + ALabel + ' angeboten; ' + ReplyHead(mReply, cShown));
  TSituationServer.Split(AMarked, mText, mLine, mCharacter);
  if mItem.GetValue('textEdit') is TJSONObject then
  begin
    mEdits := TJSONArray.Create;
    try
      mEdits.AddElement(mItem.GetValue('textEdit').Clone as TJSONValue);
      Result := ApplyEdits(mText, mEdits).Split([cEol])[mLine];
    finally
      mEdits.Free;
    end;
  end
  else
  begin
    // Ohne textEdit ersetzt der Editor das Wort vor dem Cursor durch insertText.
    mLineText := TSituationServer.LineOf(AMarked);
    mStart := Length(mLineText);
    while (mStart > 0) and CharInSet(mLineText[mStart], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
    begin
      Dec(mStart);
    end;
    Result := Copy(mLineText, 1, mStart) + InsertedText(mItem);
  end;
end;

procedure TCompletionTypingSituations3Tests.StagesBuildTheTypedLines;
var
  mBody: string;
begin
  Assert.AreEqual('    procedure Rename(const ANewName: string);', cS10DeclDone, 'S10, Deklaration');
  Assert.AreEqual('    function CountOrders: Integer;', cS10FuncDone, 'S10, Funktion');
  Assert.AreEqual('procedure TfrmCustomer.DoSomething(const AName: string);', cS10HeadDone, 'S10, Kopf');
  Assert.AreEqual('function TfrmCustomer.GetTotal: Integer;', cS10FuncHeadDone, 'S10, Kopf einer Funktion');
  Assert.AreEqual('    procedure Loaded; override;', cS11DirectiveDone, 'S11, Direktive');
  Assert.AreEqual('  inherited Create(AOwner);', cS11InheritedDone, 'S11, inherited');
  Assert.AreEqual('    property Name: string read FName write SetName;', cS12Line, 'S12, Property');
  Assert.AreEqual('    property Active: Boolean read FActive write FActive default False;', cS12FlagDone,
    'S12, Direktive');
  Assert.AreEqual('  FCustomer.Name := s;', cS12ObjDone, 'S12, Zugriff');
  Assert.AreEqual('  raise EArgumentException.Create(''Name fehlt'');', cS13RaiseDone, 'S13, raise');
  Assert.AreEqual(
    '  try' + cEol +
    '    n := StrToInt(s);' + cEol +
    '  except' + cEol +
    '    on E: EConvertError do' + cEol +
    '      s := E.Message;' + cEol +
    '  end;',
    cS13Done, 'S13, try … except');
  Assert.AreEqual('  Numbers: TList<Integer>;', cS14VarDone, 'S14, Variable');
  Assert.AreEqual('  Ages: TDictionary<string, Integer>;', cS14DictDone, 'S14, Wörterbuch');
  Assert.AreEqual(
    '  L := TList<Integer>.Create;' + cEol +
    '  L.Add(42);' + cEol +
    '  for x in L do',
    cS14ForDone, 'S14, Liste im Rumpf');
  Assert.AreEqual('  if D.TryGetValue(s, n) then', cS14TryDone, 'S14, TryGetValue');
  Assert.AreEqual('  n := D.Items[s];', cS14ItemsDone, 'S14, Items');
  // Die Stellen: Zeile des Cursors und was darunter steht.
  Assert.AreEqual('procedure TfrmCustomer.', TSituationServer.LineOf(TSituation3Server.InImpl(cS10HeadBeforeParams)),
    'Cursor vor den Parametern');
  Assert.IsTrue(TSituation3Server.InImpl(cS10Head).Contains(cS10Head + cCursor + cEol + cEol + 'end.'),
    'InImpl: darunter end.');
  Assert.IsTrue(TSituation3Server.InForm(cS11Proc).Contains('override;' + cEol + cS11Proc + cCursor + cEol +
    '  end;'), 'InForm: hinter dem Konstruktor');
  Assert.IsTrue(TSituation3Server.InCreate(cS11Inh).Contains(cS11Inh + cCursor + cEol +
    '  FCustomer := TCustomer.Create;'), 'InCreate: vor der Anweisung');
  Assert.IsTrue(TSituation3Server.InCustomer(cS12Read).Contains('SetAge;' + cEol + cS12Read + cCursor + cEol +
    '  end;'), 'InCustomer: hinter den Properties');
  Assert.IsTrue(TSituation3Server.InVar(cS14Var).Contains(cS14Var + cCursor + cEol + 'begin'),
    'InVar: vor begin');
  mBody := TSituation3Server.InBody(cS13Raise);
  Assert.IsTrue(mBody.Contains(cS13Raise + cCursor + cEol + 'end;'), 'InBody: darunter end;');
  Assert.IsTrue(mBody.Contains(cS12Line), 'InBody: die Property aus S12 steht schon da');
  Assert.IsFalse(TSituation3Server.InCustomer(cS12Read).Contains(cS12Line), 'InCustomer: ohne die fertige Zeile');
  Assert.IsTrue(TSituation3Server.FileText.Contains(cS12Line), 'Datei: mit der fertigen Property');
  Assert.IsFalse(TSituation3Server.FileText.Contains(cCursor), 'Datei: ohne Marke');
  Assert.IsFalse(TSituation3Server.FileText.Contains('@@'), 'Datei: ohne Platzhalter');
end;

{ S10 }

procedure TCompletionTypingSituations3Tests.S10TypesAreOfferedForAParameter;
begin
  OffersKeyword(TSituation3Server.InForm(cS10DeclSt), 'string');
end;

procedure TCompletionTypingSituations3Tests.S10StringLeadsForSt;
begin
  Leads(TSituation3Server.InForm(cS10DeclSt), 'string');
end;

procedure TCompletionTypingSituations3Tests.S10OnlyTypesAfterTheColonOfAParameter;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InForm(cS10Decl);
  OffersAll(mMarked, ['TCustomer']);
  OffersNone(mMarked, cFormMembers);
end;

procedure TCompletionTypingSituations3Tests.S10IntegerIsOfferedForTheResult;
begin
  OffersAll(TSituation3Server.InForm(cS10FuncInt), ['Integer']);
end;

procedure TCompletionTypingSituations3Tests.S10IntegerLeadsForInteg;
begin
  Leads(TSituation3Server.InForm(cS10FuncInteg), 'Integer');
end;

procedure TCompletionTypingSituations3Tests.S10ResultTypeListHasNoMembers;
begin
  OffersNone(TSituation3Server.InForm(cS10Func), cFormMembers);
end;

procedure TCompletionTypingSituations3Tests.S10UnimplementedMethodLeadsAfterTheDot;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InImpl(cS10Head);
  Leads(mMarked, 'DoSomething');
  Assert.AreEqual(1, ReplyItem(FReply, 'DoSomething').GetValue<Integer>('data.ordinal', 0),
    'erste noch nicht implementierte Methode');
  Assert.AreEqual(cKindMethod, ReplyKind(FReply, 0), 'als Methode');
end;

procedure TCompletionTypingSituations3Tests.S10ListShowsTheProceduresInOrder;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InImpl(cS10Head));
  Assert.AreEqual('DoSomething FormCreate btnSaveClick Refresh', ReplyNames(mReply, 10),
    'offene zuerst, dann die implementierten in Deklarationsfolge');
end;

procedure TCompletionTypingSituations3Tests.S10NoFunctionsOrConstructorsAfterProcedure;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InImpl(cS10Head);
  OffersNone(mMarked, ['GetTotal', 'IsValid', 'Create']);
  OffersNone(mMarked, cLocals);
  Assert.AreEqual('', FirstOfKind(FReply, cKindKeyword), 'kein Schlüsselwort; ' + ReplyHead(FReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S10DotTriggerBringsTheSameList;
begin
  Leads(TSituation3Server.InImpl(cS10Head), 'DoSomething', '.');
  Assert.AreEqual('DoSomething FormCreate btnSaveClick Refresh', ReplyNames(FReply, 10), 'nach dem Punkt');
end;

procedure TCompletionTypingSituations3Tests.S10AcceptWritesTheWholeHead;
begin
  Assert.AreEqual(cS10HeadDone, AcceptedLine(TSituation3Server.InImpl(cS10Head), 'DoSomething'),
    'Kopf wie in der Deklaration');
end;

procedure TCompletionTypingSituations3Tests.S10AcceptWritesOnlyTheHead;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InImpl(cS10Head));
  mItem := ReplyItem(mReply, 'DoSomething');
  Assert.IsNotNull(mItem, 'DoSomething angeboten; ' + ReplyHead(mReply, cShown));
  Assert.IsFalse(HasMoreEdits(mItem), 'keine weiteren Änderungen: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations3Tests.S10TypedStartKeepsTheMethod;
begin
  Leads(TSituation3Server.InImpl(cS10HeadDo), 'DoSomething');
  Assert.AreEqual(cS10HeadDone, AcceptedLine(TSituation3Server.InImpl(cS10HeadDo), 'DoSomething'),
    'Do wird zum ganzen Kopf');
end;

procedure TCompletionTypingSituations3Tests.S10NameOnlyBeforeExistingParameters;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InImpl(cS10HeadBeforeParams);
  Assert.AreEqual(cS10HeadDone, AcceptedLine(mMarked, 'DoSomething'), 'Parameter nicht doppelt');
  Assert.AreEqual('DoSomething', InsertedText(ReplyItem(FReply, 'DoSomething')), 'nur der Name');
end;

procedure TCompletionTypingSituations3Tests.S10FunctionHeadOffersOnlyFunctions;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InImpl(cS10FuncHead), '.');
  Assert.AreEqual('GetTotal IsValid', ReplyNames(mReply, 10), 'nur Funktionen, die offene zuerst');
end;

procedure TCompletionTypingSituations3Tests.S10FunctionHeadWritesTheResultType;
begin
  Assert.AreEqual(cS10FuncHeadDone, AcceptedLine(TSituation3Server.InImpl(cS10FuncHead), 'GetTotal'),
    'mit Ergebnistyp');
end;

procedure TCompletionTypingSituations3Tests.S10ClassIsOfferedAfterProcedure;
begin
  Offers(TSituation3Server.InImpl(cS10HeadClass), 'TfrmCustomer', cKindClass);
end;

procedure TCompletionTypingSituations3Tests.S10SemicolonBringsNoEntries;
begin
  BringsNothing(TSituation3Server.InImpl(cS10HeadDone), ';');
  BringsNothing(TSituation3Server.InForm(cS10DeclDone), ';');
  BringsNothing(TSituation3Server.InForm(cS10FuncDone), ';');
end;

{ S11 }

procedure TCompletionTypingSituations3Tests.S11OverridableProceduresAfterProcedure;
const
  cNames: array[0..1] of string = ('Loaded', 'Notification');
var
  mReply: TJSONObject;
  mName: string;
begin
  mReply := Ask(TSituation3Server.InForm(cS11Proc));
  for mName in cNames do
  begin
    Assert.IsNotNull(ReplyItem(mReply, mName), mName + ' angeboten; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('override', TextOf(ReplyItem(mReply, mName), 'data.action'), mName + ': zum Überschreiben');
  end;
end;

procedure TCompletionTypingSituations3Tests.S11OnlyProceduresAfterProcedure;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InForm(cS11Proc));
  Assert.AreEqual('Loaded Notification', ReplyNames(mReply, 10), 'genau die überschreibbaren Prozeduren');
end;

procedure TCompletionTypingSituations3Tests.S11LoadedInsertsTheDeclarationWithOverride;
begin
  Assert.AreEqual('    procedure Loaded; override;', AcceptedLine(TSituation3Server.InForm(cS11ProcLo), 'Loaded'),
    'Deklaration mit override');
end;

procedure TCompletionTypingSituations3Tests.S11LoadedCreatesTheBodyWithInherited;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InForm(cS11ProcLo));
  mItem := ReplyItem(mReply, 'Loaded');
  Assert.IsNotNull(mItem, 'Loaded angeboten; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(MoreEditsText(mItem).Contains('procedure TfrmCustomer.Loaded;'),
    'Kopf des Rumpfs: ' + Esc(MoreEditsText(mItem)));
  Assert.IsTrue(MoreEditsText(mItem).Contains('  inherited;'), 'ruft inherited: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations3Tests.S11NotificationKeepsItsParameters;
var
  mReply, mItem: TJSONObject;
begin
  Assert.AreEqual('    procedure Notification(AComponent: TComponent; Operation: TOperation); override;',
    AcceptedLine(TSituation3Server.InForm(cS11ProcNo), 'Notification'), 'Parameter des Vorfahren');
  mReply := Ask(TSituation3Server.InForm(cS11ProcNo));
  mItem := ReplyItem(mReply, 'Notification');
  Assert.IsTrue(MoreEditsText(mItem).Contains(
    'procedure TfrmCustomer.Notification(AComponent: TComponent; Operation: TOperation);'),
    'Rumpf mit den Parametern: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations3Tests.S11NotificationLeadsForNo;
begin
  Leads(TSituation3Server.InForm(cS11ProcNo), 'Notification');
end;

procedure TCompletionTypingSituations3Tests.S11TodayLoadedStaysInFrontForNo;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InForm(cS11ProcNo);
  mReply := Ask(mMarked);
  Assert.AreEqual('Loaded Notification', ReplyNames(mReply, MaxInt), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S11FunctionOffersToString;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InForm(cS11Function));
  mItem := ReplyItem(mReply, 'ToString');
  Assert.IsNotNull(mItem, 'ToString angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('ToString: string; override;', InsertedText(mItem), 'Deklaration mit override');
  Assert.IsTrue(MoreEditsText(mItem).Contains('function TfrmCustomer.ToString: string;'),
    'Kopf des Rumpfs: ' + Esc(MoreEditsText(mItem)));
  Assert.IsTrue(MoreEditsText(mItem).Contains('Result := inherited ToString;'),
    'Ergebnis vom Vorfahren: ' + Esc(MoreEditsText(mItem)));
  Assert.AreEqual('', FirstOfNames(mReply, ['Loaded', 'Notification', 'ClassName']),
    'keine Prozedur, keine nicht virtuelle Funktion; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S11AlreadyOverriddenCreateIsNotOffered;
begin
  OffersNone(TSituation3Server.InForm(cS11Override), ['Create']);
end;

procedure TCompletionTypingSituations3Tests.S11OverrideOffersBothKinds;
begin
  OffersAll(TSituation3Server.InForm(cS11Override), ['Loaded', 'Notification', 'ToString']);
end;

procedure TCompletionTypingSituations3Tests.S11OverrideLineBecomesTheDeclaration;
begin
  Assert.AreEqual('    procedure Loaded; override;', AcceptedLine(TSituation3Server.InForm(cS11OverrideLo), 'Loaded'),
    'aus "override Lo" wird die Deklaration');
end;

procedure TCompletionTypingSituations3Tests.S11DestroyIsOfferedAfterOverride;
var
  mMarked: string;
  mItem: TJSONObject;
begin
  mMarked := TSituation3Server.InForm(cS11OverrideDe);
  Assert.AreEqual('    destructor Destroy; override;', AcceptedLine(mMarked, 'Destroy'), 'Deklaration');
  mItem := ReplyItem(FReply, 'Destroy');
  Assert.IsTrue(MoreEditsText(mItem).Contains('destructor TfrmCustomer.Destroy;'),
    'Kopf des Rumpfs: ' + Esc(MoreEditsText(mItem)));
  Assert.IsTrue(MoreEditsText(mItem).Contains('  inherited;'), 'ruft inherited: ' + Esc(MoreEditsText(mItem)));
  Assert.IsFalse(MoreEditsText(mItem).Contains('Result'), 'ohne Result: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations3Tests.S11DestroyIsOfferedAfterDestructor;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InForm(cS11Destructor));
  mItem := ReplyItem(mReply, 'Destroy');
  Assert.IsNotNull(mItem, 'Destroy angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('Destroy; override;', InsertedText(mItem), 'Deklaration mit override');
end;

procedure TCompletionTypingSituations3Tests.S11TodayDestroyIsNotOffered;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InForm(cS11OverrideDe);
  mReply := Ask(mMarked);
  Assert.AreEqual('Loaded Notification ToString', ReplyNames(mReply, MaxInt), Where(mMarked));
  mMarked := TSituation3Server.InForm(cS11Destructor);
  mReply := Ask(mMarked);
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'Destroy'), Where(mMarked) + 'kein Destroy');
  Assert.AreEqual('EOrderError TCustomer TfrmCustomer', ReplyNames(mReply, 3), Where(mMarked) + 'die Typen');
end;

procedure TCompletionTypingSituations3Tests.S11OverrideIsOfferedAsDirective;
begin
  OffersKeyword(TSituation3Server.InForm(cS11DirectiveOv), 'override');
end;

procedure TCompletionTypingSituations3Tests.S11OverrideLeadsForOverr;
begin
  Leads(TSituation3Server.InForm(cS11DirectiveOverr), 'override');
end;

procedure TCompletionTypingSituations3Tests.S11OverrideIsOfferedAtTheStartOfAMember;
begin
  OffersKeyword(TSituation3Server.InForm(cS11Ov), 'override');
end;

procedure TCompletionTypingSituations3Tests.S11InheritedIsOfferedAsKeyword;
begin
  OffersKeyword(TSituation3Server.InCreate(cS11Inh), 'inherited');
end;

procedure TCompletionTypingSituations3Tests.S11InheritedLeadsForInh;
begin
  Leads(TSituation3Server.InCreate(cS11Inh), 'inherited');
end;

procedure TCompletionTypingSituations3Tests.S11InheritedCallWithTheOwnParametersLeads;
begin
  Leads(TSituation3Server.InCreate(cS11Inherited), 'Create(AOwner)');
  Assert.AreEqual('same', TextOf(ItemAt(FReply, 0), 'data.inheritedMatch'), 'gleiche Parameter');
  Assert.AreEqual(cKindConstructor, ReplyKind(FReply, 0), 'als Konstruktor');
end;

procedure TCompletionTypingSituations3Tests.S11TodayAComponentPrecedesTheInheritedCall;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InCreate(cS11Inherited);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave Create(AOwner) Create', ReplyNames(mReply, 3), Where(mMarked));
  Assert.AreEqual('same', TextOf(ItemAt(mReply, 1), 'data.inheritedMatch'), 'gleiche Parameter');
  Assert.AreEqual(cKindConstructor, ReplyKind(mReply, 1), 'als Konstruktor');
end;

procedure TCompletionTypingSituations3Tests.S11InheritedCallInsertsTheArguments;
begin
  Assert.AreEqual(cS11InheritedDone, AcceptedLine(TSituation3Server.InCreate(cS11InheritedCr), 'Create(AOwner)'),
    'Aufruf mit Argument und Semikolon');
end;

procedure TCompletionTypingSituations3Tests.S11ParameterHelpShowsTheInheritedConstructor;
begin
  HelpShows(TSituation3Server.InCreate(cS11InheritedOpen), 'Create', 0, 'AOwner');
end;

procedure TCompletionTypingSituations3Tests.S11SemicolonBringsNoEntries;
begin
  BringsNothing(TSituation3Server.InForm(cS11DirectiveDone), ';');
  BringsNothing(TSituation3Server.InCreate(cS11InheritedDone), ';');
end;

{ S12 }

procedure TCompletionTypingSituations3Tests.S12ReadIsOfferedAsKeyword;
begin
  OffersKeyword(TSituation3Server.InCustomer(cS12R), 'read');
end;

procedure TCompletionTypingSituations3Tests.S12ReadLeadsForR;
begin
  Leads(TSituation3Server.InCustomer(cS12R), 'read');
end;

procedure TCompletionTypingSituations3Tests.S12ReadOffersFieldsAndGettersOfTheType;
begin
  OffersAll(TSituation3Server.InCustomer(cS12Read), ['FName', 'FCity', 'GetDisplayName']);
end;

procedure TCompletionTypingSituations3Tests.S12ReadLeavesOutOtherTypesAndSetters;
begin
  OffersNone(TSituation3Server.InCustomer(cS12Read), ['FAge', 'FActive', 'GetAge', 'SetName', 'SetAge', 'Clear']);
end;

procedure TCompletionTypingSituations3Tests.S12FieldOfTheSameNameComesFirstAfterRead;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InCustomer(cS12Read));
  Assert.AreEqual('FName', NamesWithoutCreate(mReply, 1), 'erster Name; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S12GetterCanBeCreatedAfterRead;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InCustomer(cS12Read));
  mItem := ItemWithAction(mReply, 'create');
  Assert.IsNotNull(mItem, 'Angebot, Code anzulegen; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('GetName', InsertedText(mItem), 'Name des Getters');
  Assert.IsTrue(MoreEditsText(mItem).Contains('function GetName: string;'),
    'Deklaration: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations3Tests.S12NoFieldToCreateWhenItExists;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InCustomer(cS12Read));
  Assert.IsFalse(CreatesName(mReply, 'FName'), 'FName gibt es schon; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S12FieldLeadsForF;
begin
  Leads(TSituation3Server.InCustomer(cS12ReadF), 'FName');
end;

procedure TCompletionTypingSituations3Tests.S12TodayTheCreateOfferPrecedesTheFieldForF;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InCustomer(cS12ReadF);
  mReply := Ask(mMarked);
  Assert.AreEqual('GetName anlegen FName FCity', ReplyNames(mReply, MaxInt), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S12WriteIsOfferedBehindTheGetter;
begin
  OffersKeyword(TSituation3Server.InCustomer(cS12W), 'write');
end;

procedure TCompletionTypingSituations3Tests.S12WriteOffersSetterAndField;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InCustomer(cS12Write);
  OffersAll(mMarked, ['SetName', 'FName']);
  OffersNone(mMarked, ['GetDisplayName', 'GetAge', 'SetAge', 'FAge', 'Clear']);
end;

procedure TCompletionTypingSituations3Tests.S12NothingToCreateAfterWrite;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InCustomer(cS12Write));
  Assert.IsNull(ItemWithAction(mReply, 'create'), 'nichts anzulegen; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S12SetterLeadsForS;
begin
  Leads(TSituation3Server.InCustomer(cS12WriteS), 'SetName');
end;

procedure TCompletionTypingSituations3Tests.S12StoredIsOfferedBehindTheAccessors;
begin
  OffersKeyword(TSituation3Server.InCustomer(cS12FlagSt), 'stored');
  Leads(TSituation3Server.InCustomer(cS12FlagSt), 'stored');
end;

procedure TCompletionTypingSituations3Tests.S12DefaultIsOfferedBehindTheAccessors;
begin
  OffersKeyword(TSituation3Server.InCustomer(cS12FlagDe), 'default');
  Leads(TSituation3Server.InCustomer(cS12FlagDe), 'default');
end;

procedure TCompletionTypingSituations3Tests.S12PropertyIsOfferedBehindTheObject;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS12ObjDot);
  OffersAll(mMarked, ['Name', 'DisplayName', 'Age'], '.');
  OffersNone(mMarked, cLocals, '.');
  Assert.AreEqual('', FirstOfKind(FReply, cKindKeyword), 'kein Schlüsselwort; ' + ReplyHead(FReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S12NameLeadsForNa;
begin
  Leads(TSituation3Server.InBody(cS12ObjNa), 'Name');
  Assert.AreEqual('Name', InsertedText(ItemAt(FReply, 0)), 'eingesetzter Text');
end;

procedure TCompletionTypingSituations3Tests.S12AssignmentExpectsAString;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InBody(cS12ObjAssign));
  mItem := ReplyItem(mReply, 's');
  Assert.IsNotNull(mItem, 's angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('string', TextOf(mItem, 'data.expected'), 'erwarteter Typ');
  Assert.IsTrue(Fits(mItem), 's passt');
  Assert.IsFalse(Fits(ReplyItem(mReply, 'n')), 'n passt nicht');
end;

procedure TCompletionTypingSituations3Tests.S12SemicolonBringsNoEntries;
begin
  BringsNothing(TSituation3Server.InCustomer(cS12Line), ';');
  BringsNothing(TSituation3Server.InBody(cS12ObjDone), ';');
end;

{ S13 }

procedure TCompletionTypingSituations3Tests.S13RaiseIsOfferedAsKeyword;
begin
  OffersKeyword(TSituation3Server.InBody(cS13Ra), 'raise');
end;

procedure TCompletionTypingSituations3Tests.S13RaiseLeadsForRa;
begin
  Leads(TSituation3Server.InBody(cS13Ra), 'raise');
end;

procedure TCompletionTypingSituations3Tests.S13OnlyExceptionClassesAfterRaise;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS13Raise);
  OffersAll(mMarked, cExceptionClasses);
  OffersNone(mMarked, cNoExceptions);
  Assert.AreEqual('', FirstOfKind(FReply, cKindKeyword), 'kein Schlüsselwort; ' + ReplyHead(FReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S13OwnExceptionLeadsAfterRaise;
begin
  Leads(TSituation3Server.InBody(cS13RaiseE), 'EOrderError');
end;

procedure TCompletionTypingSituations3Tests.S13TodayAComponentStandsInTheRaiseList;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InBody(cS13Raise);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave EOrderError EOrderError.CreateFmt', ReplyNames(mReply, 3), Where(mMarked));
  Assert.AreEqual(13, ReplyCount(mReply), Where(mMarked) + 'btnSave und sechs Klassen mit CreateFmt');
  Assert.AreEqual('', FirstMissing(mReply, cExceptionClasses), Where(mMarked) + 'fehlt');
  mMarked := TSituation3Server.InBody(cS13RaiseE);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave EOrderError EOrderError.CreateFmt', ReplyNames(mReply, 3), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S13ArgumentExceptionLeadsForEArg;
begin
  Leads(TSituation3Server.InBody(cS13RaiseEArg), 'EArgumentException');
end;

procedure TCompletionTypingSituations3Tests.S13RaiseInsertsCreateWithAMessage;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InBody(cS13RaiseEArg));
  mItem := ReplyItem(mReply, 'EArgumentException');
  Assert.IsNotNull(mItem, 'EArgumentException angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('EArgumentException.Create('''')', InsertedText(mItem), 'mit Create und leerer Meldung');
  Assert.AreEqual('raise', TextOf(mItem, 'data.exceptionGroup'), 'Gruppe');
end;

procedure TCompletionTypingSituations3Tests.S13CreateFmtStandsBesideCreate;
var
  mReply: TJSONObject;
  mIndex: Integer;
begin
  mReply := Ask(TSituation3Server.InBody(cS13RaiseEArg));
  mIndex := ReplyIndexOf(mReply, 'EArgumentException');
  Assert.IsTrue(mIndex >= 0, 'EArgumentException angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('EArgumentException.CreateFmt', ReplyLabel(mReply, mIndex + 1), 'direkt dahinter');
  Assert.AreEqual('EArgumentException.CreateFmt('''', [])', InsertedText(ItemAt(mReply, mIndex + 1)),
    'mit Format und Argumenten');
end;

procedure TCompletionTypingSituations3Tests.S13RaiseWithSnippetsPutsTheCursorIntoTheMessage;
var
  mReply: TJSONObject;
begin
  FServer.Snippets := True;
  mReply := Ask(TSituation3Server.InBody(cS13RaiseEArg));
  Assert.AreEqual('EArgumentException.Create(''$0'')', InsertedText(ReplyItem(mReply, 'EArgumentException')),
    'Cursor in der Meldung; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S13CreateIsOfferedBehindTheClass;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS13RaiseDot);
  OffersAll(mMarked, ['Create', 'CreateFmt'], '.');
  Assert.AreEqual('', FirstOfKind(FReply, cKindKeyword), 'kein Schlüsselwort; ' + ReplyHead(FReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S13CreateLeadsForCr;
begin
  Leads(TSituation3Server.InBody(cS13RaiseCr), 'Create');
end;

procedure TCompletionTypingSituations3Tests.S13ParameterHelpShowsTheMessage;
begin
  HelpShows(TSituation3Server.InBody(cS13RaiseOpen), 'Create', 0, 'Msg');
end;

procedure TCompletionTypingSituations3Tests.S13ExceptIsOfferedAfterTheTryBlock;
begin
  OffersKeyword(TSituation3Server.InBody(cS13Ex), 'except');
end;

procedure TCompletionTypingSituations3Tests.S13ExceptLeadsForEx;
begin
  Leads(TSituation3Server.InBody(cS13Ex), 'except');
end;

procedure TCompletionTypingSituations3Tests.S13TodayIdentifiersPrecedeExceptForEx;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InBody(cS13Ex);
  mReply := Ask(mMarked);
  Assert.AreEqual('Exp Exit Exclude Extended Exception Extended80 except', ReplyNames(mReply, 7), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S13OnIsOfferedInTheExceptBlock;
begin
  OffersKeyword(TSituation3Server.InBody(cS13On), 'on');
end;

procedure TCompletionTypingSituations3Tests.S13OnlyExceptionClassesAfterOnE;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS13Handler);
  OffersAll(mMarked, cExceptionClasses);
  OffersNone(mMarked, cNoExceptions);
  Assert.AreEqual('', FirstOfKind(FReply, cKindKeyword), 'kein Schlüsselwort; ' + ReplyHead(FReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S13ClassFromTheTryBlockLeads;
begin
  Leads(TSituation3Server.InBody(cS13Handler), 'EConvertError');
  Assert.AreEqual('try', TextOf(ItemAt(FReply, 0), 'data.exceptionGroup'), 'Gruppe „Aus dem try-Block“');
  Assert.IsTrue(Fits(ItemAt(FReply, 0)), 'passt');
end;

procedure TCompletionTypingSituations3Tests.S13HandlerListKeepsOnlyExceptionClassesWhileTyping;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS13HandlerE);
  OffersNone(mMarked, cNoExceptions);
  Leads(mMarked, 'EConvertError');
end;

procedure TCompletionTypingSituations3Tests.S13TodayAComponentStandsInTheHandlerList;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InBody(cS13Handler);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave EConvertError EOrderError Exception EAbort EArgumentException ' +
    'EArgumentOutOfRangeException', ReplyNames(mReply, MaxInt), Where(mMarked));
  Assert.AreEqual('try', TextOf(ItemAt(mReply, 1), 'data.exceptionGroup'), 'Gruppe „Aus dem try-Block“');
  Assert.IsTrue(Fits(ItemAt(mReply, 1)), 'EConvertError passt');
  mMarked := TSituation3Server.InBody(cS13HandlerE);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave EConvertError', ReplyNames(mReply, 2), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S13MessageIsOfferedBehindTheHandlerVariable;
begin
  OffersAll(TSituation3Server.InBody(cS13MessageDot), ['Message'], '.');
end;

procedure TCompletionTypingSituations3Tests.S13MessageLeadsForMe;
begin
  Leads(TSituation3Server.InBody(cS13MessageMe), 'Message');
end;

procedure TCompletionTypingSituations3Tests.S13TodayTheHandlerVariableBringsNothing;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InBody(cS13MessageDot);
  mReply := Ask(mMarked, '.');
  Assert.AreEqual(0, ReplyCount(mReply), Where(mMarked) + ReplyHead(mReply, cShown));
  mMarked := TSituation3Server.InBody(cS13MessageMe);
  mReply := Ask(mMarked);
  Assert.AreEqual(0, ReplyCount(mReply), Where(mMarked) + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S13HandledClassIsMissingInTheNextBranch;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS13Second);
  OffersNone(mMarked, ['EConvertError']);
  OffersAll(mMarked, ['Exception', 'EArgumentException']);
end;

procedure TCompletionTypingSituations3Tests.S13SemicolonBringsNoEntries;
begin
  BringsNothing(TSituation3Server.InBody(cS13RaiseDone), ';');
  BringsNothing(TSituation3Server.InBody(cS13Done), ';');
end;

{ S14 }

procedure TCompletionTypingSituations3Tests.S14TypeArgumentsAfterTheAngleBracket;
begin
  OffersAll(TSituation3Server.InVar(cS14Var), ['Integer', 'string', 'TCustomer']);
end;

procedure TCompletionTypingSituations3Tests.S14NoVariablesAsTypeArgument;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InVar(cS14Var);
  OffersNone(mMarked, cLocals);
  OffersNone(mMarked, cFormMembers);
end;

procedure TCompletionTypingSituations3Tests.S14IntegerLeadsForInt;
begin
  Leads(TSituation3Server.InVar(cS14VarInt), 'Integer');
end;

procedure TCompletionTypingSituations3Tests.S14TodayInt64PrecedesIntegerForInt;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InVar(cS14VarInt);
  mReply := Ask(mMarked);
  Assert.AreEqual('Int64 Integer UInt64', ReplyNames(mReply, 3), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S14TypeParameterIsNamed;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InVar(cS14Var));
  Assert.AreEqual('T', TextOf(ReplyItem(mReply, 'Integer'), 'data.typeParam'), 'Typparameter; ' +
    ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S14ObjectListOffersOnlyClasses;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InVar(cS14ObjList);
  OffersAll(mMarked, ['TCustomer']);
  OffersNone(mMarked, ['Integer', 'string', 'Boolean']);
  Assert.AreEqual('class', TextOf(ReplyItem(FReply, 'TCustomer'), 'data.constraint'), 'Constraint');
end;

procedure TCompletionTypingSituations3Tests.S14StringLeadsForTheKey;
begin
  Leads(TSituation3Server.InVar(cS14DictSt), 'string');
end;

procedure TCompletionTypingSituations3Tests.S14TodayStringStandsLastForTheKey;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InVar(cS14DictSt);
  mReply := Ask(mMarked);
  Assert.AreEqual(11, ReplyCount(mReply), Where(mMarked) + ReplyHead(mReply, cShown));
  Assert.AreEqual(10, ReplyIndexOf(mReply, 'string'), Where(mMarked) + ReplyHead(mReply, cShown));
  Assert.AreEqual('AnsiString', ReplyLabel(mReply, 0), Where(mMarked));
end;

procedure TCompletionTypingSituations3Tests.S14ValueTypeIsOfferedForTheSecondParameter;
var
  mReply: TJSONObject;
begin
  mReply := Ask(TSituation3Server.InVar(cS14DictSecond));
  Assert.IsNotNull(ReplyItem(mReply, 'Integer'), 'Integer angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('TValue', TextOf(ReplyItem(mReply, 'Integer'), 'data.typeParam'), 'zweiter Typparameter');
end;

procedure TCompletionTypingSituations3Tests.S14ListTypeLeadsAfterTheAssignment;
begin
  Leads(TSituation3Server.InBody(cS14AssignT), 'TList');
end;

procedure TCompletionTypingSituations3Tests.S14TodayAComponentPrecedesTheListTypeForT;
var
  mMarked: string;
  mReply: TJSONObject;
begin
  mMarked := TSituation3Server.InBody(cS14AssignT);
  mReply := Ask(mMarked);
  Assert.AreEqual('btnSave', ReplyLabel(mReply, 0), Where(mMarked) + ReplyHead(mReply, cShown));
  Assert.AreEqual(6, ReplyIndexOf(mReply, 'TList'), Where(mMarked) + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations3Tests.S14CreateIsOfferedBehindTheGenericType;
begin
  OffersAll(TSituation3Server.InBody(cS14TypeDot), ['Create'], '.');
end;

procedure TCompletionTypingSituations3Tests.S14MembersOfTheListAfterTheDot;
var
  mMarked: string;
begin
  mMarked := TSituation3Server.InBody(cS14AddDot);
  OffersAll(mMarked, ['Add', 'Count', 'Clear'], '.');
  OffersNone(mMarked, cLocals, '.');
end;

procedure TCompletionTypingSituations3Tests.S14ParameterHelpShowsTheTypeArgument;
var
  mHelp: TJSONObject;
begin
  HelpShows(TSituation3Server.InBody(cS14AddOpen), 'Add', 0, 'Integer');
  mHelp := FHelp;
  Assert.IsFalse(ActiveParameterText(mHelp).Contains(': T'), 'T ist eingesetzt; ' + SignatureState(mHelp));
end;

procedure TCompletionTypingSituations3Tests.S14ListVariableIsOfferedInForIn;
begin
  OffersAll(TSituation3Server.InBody(cS14For), ['L']);
  Leads(TSituation3Server.InBody(cS14ForL), 'L');
end;

procedure TCompletionTypingSituations3Tests.S14DoIsOfferedBehindTheCollection;
begin
  OffersKeyword(TSituation3Server.InBody(cS14ForD), 'do');
end;

procedure TCompletionTypingSituations3Tests.S14DictionaryMembersAfterTheDot;
begin
  OffersAll(TSituation3Server.InBody(cS14DictDot), ['TryGetValue', 'ContainsKey', 'Items', 'Count'], '.');
end;

procedure TCompletionTypingSituations3Tests.S14TryGetValueLeadsForTr;
begin
  Leads(TSituation3Server.InBody(cS14DictTr), 'TryGetValue');
end;

procedure TCompletionTypingSituations3Tests.S14TryGetValueShowsTheKeyType;
begin
  HelpShows(TSituation3Server.InBody(cS14TryOpen), 'TryGetValue', 0, 'string');
end;

procedure TCompletionTypingSituations3Tests.S14TryGetValueShowsTheValueType;
begin
  HelpShows(TSituation3Server.InBody(cS14TrySecond), 'TryGetValue', 1, 'Integer');
end;

procedure TCompletionTypingSituations3Tests.S14ItemsShowsTheKeyType;
begin
  HelpShows(TSituation3Server.InBody(cS14Items), 'Items', 0, 'string');
end;

procedure TCompletionTypingSituations3Tests.S14SemicolonBringsNoEntries;
begin
  BringsNothing(TSituation3Server.InBody(cS14Create), ';');
  BringsNothing(TSituation3Server.InBody(cS14AddDone), ';');
  BringsNothing(TSituation3Server.InVar(cS14VarDone), ';');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionTypingSituations3Tests);

end.
