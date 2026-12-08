unit dpcc.Common.Lsp.Completion.TypingSituations.Tests;

// Vier Tippsituationen gegen die Antwort des Servers (textDocument/completion und textDocument/signatureHelp über den
// Dispatcher, Vorgaben nach der Installation: Schlüsselwörter an). Texte und Zwischenstände stehen in
// dpcc.Common.Lsp.Completion.TypingSituations.Fixture; gefragt wird an jedem Zwischenstand, also im unfertigen Text.
//   S2  Member nach dem Punkt, verkettet:   edtName.Text := qryOrders.FieldByName('NAME').AsString;
//   S3  Aufruf mit Parametern:              ShowMessage(Format('%d Aufträge', [Count]));
//   S4  Objekt erzeugen und freigeben:      sl := TStringList.Create; try sl.Add('x'); finally sl.Free; end;
//   S5  Typ aus nicht eingebundener Unit:   TStringL… ohne System.Classes in uses; uses Sys…
// Je Stelle stehen hier die Erwartungen des Entwicklers als eigene Tests, ihr Name beginnt mit der Situation. Wo der
// Server heute anders antwortet, bleibt die Erwartung als Test stehen, ist aber mit [Ignore('Befund: …')]
// stillgelegt; daneben hält ein aktiver Test "…Today…" fest, was heute kommt. Wird der Befund behoben, schlägt der
// Today-Test fehl: dann ihn entfernen und das [Ignore] der Erwartung löschen.
// Die Reihenfolge hier ist die des Servers. Was der Entwickler in der IDE sieht, ordnet das Plugin neu; das prüft
// dpcc.Core.Completion.TypingSituations.Tests.
// Tests "…Measured…" halten Beobachtungen fest, zu denen es keine Erwartung des Entwicklers gibt.
// Einstellungen, von denen ein Ergebnis abhängt, nennt der Test: completion.postfixTemplates (Vorlagen hinter den
// Membern), completion.usesDetails (uses-Klausel ohne die schon gelisteten Units), completion.autoUses (wirkt nicht
// im Kern, sondern im Übersetzer für RAD Studio und beim Übernehmen in der IDE), completion.resourceStrings (ohne
// Wirkung gemessen).

interface

uses
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture;

const
  cFindingPostfixAfterDot =
    'Befund: nach "Ausdruck." am Anweisungsanfang stehen hinter den Membern sechs Postfix-Vorlagen (tryf, ifa, ' +
    'notnil, nil, free, var); abschaltbar mit completion.postfixTemplates';
  cFindingFormComponentsLead =
    'Befund: rechts von "edtName.Text := " stehen die vier Komponenten des Formulars (edtName, btnLoad, ' +
    'qryOrders, qryOrdersID) vor den Einträgen, die zu string passen';
  cFindingNoExpectedTypeAfterCall =
    'Befund: hinter dem Ergebnis eines Aufrufs (qryOrders.FieldByName(…).) kennt der Server den erwarteten Typ ' +
    'der Zuweisung nicht: AsString steht nicht vorn, kein Eintrag trägt data.expected oder data.fits';
  cFindingLiteralGetsGeneralList =
    'Befund: im unfertigen String-Literal antwortet der Server mit der allgemeinen Liste (50 Einträge) und dem ' +
    'Hinweis "Unvollständiger String"; completion.resourceStrings ändert daran nichts';
  cFindingServerOrderCount =
    'Befund: bei "[Co" reiht der Server Cos, Copy und Comp vor die lokale Variable Count (das Plugin stellt ' +
    'Count nach vorn)';
  cFindingDestructorOnType =
    'Befund: nach "TStringList." steht neben Create und ClassName auch der Destruktor Destroy';
  cFindingServerOrderTry =
    'Befund: bei "tr" reiht der Server Trim, True, Trunc und Truncate vor try (das Plugin stellt try nach vorn)';
  cFindingServerOrderFinally =
    'Befund: bei "fin" reiht der Server Finalize vor finally (das Plugin stellt finally nach vorn)';
  cFindingEndOrder =
    'Befund: bei "en" stehen edtName und Enabled vor end';
  cFindingFinallyOutsideTry =
    'Befund: finally wird auch außerhalb eines try-Blocks angeboten (erste Zeile des Rumpfs)';
  cFindingPrefixHitsOfUnusedUnits =
    'Befund: bei "TS" stehen Typen aus nicht eingebundenen Units (TStrings, TSQLQuery, TStringList, ' +
    'TStringStream) vor gültigen Einträgen, die nur unscharf passen (ToString, IntToStr, TFormatSettings)';
  cFindingTypeOfImplementationUnit =
    'Befund: steht die Unit nur in der uses-Klausel des implementation-Teils, wird ihr Typ im interface-Teil ' +
    'gar nicht angeboten';
  cFindingUsesOffersUnitOfInterface =
    'Befund: die uses-Klausel des implementation-Teils bietet eine Unit an, die schon im interface-Teil steht ' +
    '(gekennzeichnet mit data.usesElsewhere)';

type
  [TestFixture]
  TCompletionTypingSituationsTests = class
  private
    FServer: TSituationServer;
    FReply: TJSONObject;
    FHelp: TJSONObject;
    /// <summary>Antwort der Vervollständigung an der Marke; gehört dem Test und wird in TearDown freigegeben.
    /// </summary>
    function Ask(const AFile, AMarked: string; const ATrigger: string = ''): TJSONObject;
    /// <summary>Wie Ask, ATyped im Rumpf von btnLoadClick.</summary>
    function AskBody(const ATyped: string; const ATrigger: string = ''): TJSONObject;
    /// <summary>Antwort der Parameterhilfe hinter ATyped im Rumpf; nil, wenn der Server keine hat.</summary>
    function AskHelp(const ATyped: string): TJSONObject;
    /// <summary>Die Parameterhilfe hinter ATyped zeigt die Routine ARoutine, aktiv ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HelpShows(const ATyped, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Text von AMarked (ohne Marke), nachdem der Eintrag ALabel der letzten Antwort seine weiteren
    /// Änderungen (additionalTextEdits) angewendet hat; das getippte Wort selbst bleibt stehen.</summary>
    function AfterAccepting(const AMarked, ALabel: string): string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Die Zwischenstände ergeben zeichengenau die getippten Zeilen.</summary>
    [Test]
    procedure StagesBuildTheTypedLines;

    { S2: edtName. ▸ Te ▸ Text := qryOrders. ▸ FieldByName('NAME'). ▸ AsS ▸ AsString; }

    /// <summary>Nach dem Punkt stehen alle Member des Eingabefelds, keine lokalen Variablen, keine Member des
    /// Formulars, keine Routinen und keine Schlüsselwörter; gleich, ob der Punkt auslöst oder Strg+Leertaste.
    /// </summary>
    [Test]
    procedure S2DotOffersTheMembersOfTheEdit;
    /// <summary>Erwartung: nach dem Punkt nur Member des Eingabefelds (und seines Vorfahren TObject).</summary>
    [Test]
    [Ignore(cFindingPostfixAfterDot)]
    procedure S2DotOffersOnlyMembersOfTheEdit;
    /// <summary>Heute: hinter den zwölf Membern stehen sechs Postfix-Vorlagen (completion.postfixTemplates, nach
    /// der Installation an); rechts von ":=" gibt es keine.</summary>
    [Test]
    procedure S2TodayPostfixTemplatesFollowTheMembers;
    /// <summary>Mit completion.postfixTemplates = aus stehen nach dem Punkt nur die Member.</summary>
    [Test]
    procedure S2DotOffersOnlyMembersWithPostfixTemplatesOff;
    /// <summary>Bei Te steht Text vorn, dahinter TextHint.</summary>
    [Test]
    procedure S2TextLeadsForTe;
    /// <summary>Übernehmen ergibt Text: Der Eintrag setzt seinen Namen ein.</summary>
    [Test]
    procedure S2AcceptingInsertsText;
    /// <summary>Erwartung: rechts von ":=" stehen die Einträge, die zum Typ string der linken Seite passen, vor
    /// allen anderen.</summary>
    [Test]
    [Ignore(cFindingFormComponentsLead)]
    procedure S2AfterTheAssignmentFittingEntriesLead;
    /// <summary>Heute: vorn die vier Komponenten des Formulars ohne Marke, dann die sechs passenden Einträge, dann
    /// der Rest.</summary>
    [Test]
    procedure S2TodayFormComponentsPrecedeTheFittingEntries;
    /// <summary>Hinter "qryOrders." rechts von ":=" stehen die Member vorn, die zu string passen.</summary>
    [Test]
    procedure S2FittingMembersLeadBehindTheDot;
    /// <summary>Nach "qryOrders." nur Member der Abfrage und ihrer Vorfahren, FieldByName ist bei F, Fi und Fie
    /// dabei.</summary>
    [Test]
    procedure S2QueryDotOffersMembersOfTheQuery;
    /// <summary>FieldByName ist eine Routine mit Parametern (data.parameters), sein Einfügetext der Name.</summary>
    [Test]
    procedure S2FieldByNameIsARoutineWithParameters;
    /// <summary>Nach "FieldByName(" zeigt die Parameterhilfe FieldByName mit dem Parameter FieldName.</summary>
    [Test]
    procedure S2ParameterHelpShowsFieldByName;
    /// <summary>Im Literal 'NAME' kein allgemeines Angebot: keine Variablen, Routinen, Typen, Schlüsselwörter.
    /// </summary>
    [Test]
    procedure S2LiteralOffersNoGeneralList;
    /// <summary>Im Literal von FieldByName stehen die Feldnamen der Abfrage aus der Formulardatei: das persistente
    /// Feld und die Spalten der SQL-Anweisung; Übernehmen ergibt den Feldnamen.</summary>
    [Test]
    procedure S2LiteralOffersTheFieldNamesOfTheQuery;
    /// <summary>Gemessen: Der Server grenzt die Feldnamen nicht auf das Getippte ein (bei 'N und 'NAME weiter ID,
    /// NAME, TOTAL); das Eingrenzen macht die Liste des Plugins.</summary>
    [Test]
    procedure S2MeasuredTheServerDoesNotNarrowTheFieldNames;
    /// <summary>Auch nach dem Ergebnis eines Aufrufs nur Member: die des Felds, nicht die der Abfrage.</summary>
    [Test]
    procedure S2CallResultDotOffersMembersOfTheField;
    /// <summary>Erwartung: nach dem Punkt hinter dem Aufruf und bei A, As steht AsString vor AsBoolean, AsFloat und
    /// AsInteger, weil links ein string steht.</summary>
    [Test]
    [Ignore(cFindingNoExpectedTypeAfterCall)]
    procedure S2AsStringPrecedesTheOtherConversions;
    /// <summary>Erwartung: AsString trägt die Marke "passt zum erwarteten Typ" (data.fits), AsInteger nicht.
    /// </summary>
    [Test]
    [Ignore(cFindingNoExpectedTypeAfterCall)]
    procedure S2AsStringIsMarkedAsFitting;
    /// <summary>Erwartung, Gegenprobe mit einfachem Ziel vom Typ Integer ("Count := …"): bei As steht AsInteger
    /// vorn.</summary>
    [Test]
    [Ignore(cFindingNoExpectedTypeAfterCall)]
    procedure S2IntegerTargetPutsAsIntegerFirst;
    /// <summary>Heute: nach dem Punkt die Reihenfolge der Deklaration, bei A und As AsFloat vor AsString; mit dem
    /// Ziel Integer dieselbe Reihenfolge.</summary>
    [Test]
    procedure S2TodayConversionsKeepOneOrderWhateverTheTarget;
    /// <summary>Heute: hinter dem Aufruf nennt kein Eintrag einen erwarteten Typ; hinter "qryOrders." nennt ihn
    /// jeder, mit einem getippten Buchstaben dahinter wieder keiner.</summary>
    [Test]
    procedure S2TodayNoExpectedTypeBehindTheCallResult;
    /// <summary>Bei AsS steht AsString vorn; Übernehmen ergibt AsString.</summary>
    [Test]
    procedure S2AsStringLeadsForAsS;
    /// <summary>Das Semikolon am Ende bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S2SemicolonBringsNoEntries;

    { S3: ShowMessage( ▸ Format( ▸ '%d Aufträge' ▸ , [ ▸ Count])); }

    /// <summary>ShowMessage steht bei ShowM vorn und ist eine Routine mit Parametern (das Plugin setzt danach die
    /// Klammern).</summary>
    [Test]
    procedure S3ShowMessageLeadsForShowM;
    /// <summary>Nach "(" zeigt die Parameterhilfe ShowMessage mit dem Parameter Msg.</summary>
    [Test]
    procedure S3ParameterHelpAfterTheOpenParen;
    /// <summary>Nach "Format(" gilt die innerste offene Routine: Format, nicht ShowMessage.</summary>
    [Test]
    procedure S3ParameterHelpShowsTheInnermostRoutine;
    /// <summary>Bei Überladungen stehen alle Signaturen in der Antwort: beide Format.</summary>
    [Test]
    procedure S3AllOverloadsAreListed;
    /// <summary>Gewählt ist die Überladung, die zur bisherigen Eingabe passt: mit zwei Argumenten die kurze, nach
    /// dem zweiten Komma die mit drei Parametern.</summary>
    [Test]
    procedure S3TheOverloadFittingTheInputIsSelected;
    /// <summary>Der aktive Parameter wandert mit dem Komma: erst Format, nach dem Komma Args, auch in der
    /// eckigen Klammer.</summary>
    [Test]
    procedure S3ActiveParameterMovesWithTheComma;
    /// <summary>Im String-Literal bleibt die Parameterhilfe bei Format und dem ersten Parameter; ein Komma im
    /// Literal zählt nicht.</summary>
    [Test]
    procedure S3ParameterHelpStaysInsideTheLiteral;
    /// <summary>Erwartung: im String-Literal gibt es keine Vervollständigungsliste, also keine Einträge.</summary>
    [Test]
    [Ignore(cFindingLiteralGetsGeneralList)]
    procedure S3NoEntriesInsideTheLiteral;
    /// <summary>Erwartung: im String-Literal stehen keine Bezeichner und keine Schlüsselwörter.</summary>
    [Test]
    [Ignore(cFindingLiteralGetsGeneralList)]
    procedure S3NoIdentifiersOrKeywordsInsideTheLiteral;
    /// <summary>Heute: im unfertigen Literal die allgemeine Liste, gekürzt auf 50 Einträge, mit dem Hinweis
    /// "Unvollständiger String".</summary>
    [Test]
    procedure S3TodayTheUnfinishedLiteralBringsTheGeneralList;
    /// <summary>Erwartung: mit completion.resourceStrings = aus bringt das Literal keinen einzigen Eintrag.
    /// </summary>
    [Test]
    [Ignore(cFindingLiteralGetsGeneralList)]
    procedure S3NoEntriesInsideTheLiteralWithResourceStringsOff;
    /// <summary>Heute: mit completion.resourceStrings = aus dieselbe Liste wie mit der Vorgabe.</summary>
    [Test]
    procedure S3TodayTheLiteralListIsTheSameWithResourceStringsOff;
    /// <summary>Gemessen: Auch mit dem Cursor im fertigen Literal der vollständigen Zeile kommt kein Angebot zum
    /// Auslagern als resourcestring, und completion.resourceStrings ändert die Antwort nicht.</summary>
    [Test]
    procedure S3MeasuredNoResourceStringOfferInTheFinishedLiteral;
    /// <summary>Erwartung: in der Argumentliste steht die lokale Variable Count bei Co vorn.</summary>
    [Test]
    [Ignore(cFindingServerOrderCount)]
    procedure S3LocalCountLeadsInTheArgumentList;
    /// <summary>Heute: Cos, Copy und Comp stehen vor Count; erst beim ganzen Wort steht Count vorn.</summary>
    [Test]
    procedure S3TodayRoutinesPrecedeTheLocalCountForCo;
    /// <summary>Nach der schließenden Klammer von Format gilt wieder ShowMessage.</summary>
    [Test]
    procedure S3AfterTheInnerParenTheOuterRoutineApplies;
    /// <summary>Nach der letzten schließenden Klammer gibt es keine Parameterhilfe mehr.</summary>
    [Test]
    procedure S3AfterTheOuterParenNoParameterHelp;
    /// <summary>Die Auslöser "(" und ";" bringen keine Vervollständigungsliste.</summary>
    [Test]
    procedure S3ParenAndSemicolonBringNoEntries;

    { S4: sl := TStringList. ▸ Cr ▸ Create; / tr ▸ try / sl. ▸ Add(…); / fin ▸ finally / sl. ▸ Fr ▸ Free; / en ▸ end; }

    /// <summary>Nach Typname und Punkt stehen der Konstruktor Create und die Klassenmethode ClassName.</summary>
    [Test]
    procedure S4TypeDotOffersConstructorAndClassMethod;
    /// <summary>Nach Typname und Punkt keine Instanz-Member (Add, Clear, Sort, Count, Sorted, Free) und keine
    /// lokalen Variablen.</summary>
    [Test]
    procedure S4TypeDotOffersNoInstanceMembers;
    /// <summary>Erwartung: Auch der Destruktor gehört nicht hinter den Typnamen.</summary>
    [Test]
    [Ignore(cFindingDestructorOnType)]
    procedure S4TypeDotOffersNoDestructor;
    /// <summary>Heute: Create, Destroy, ClassName – rechts von ":=" wie am Anweisungsanfang.</summary>
    [Test]
    procedure S4TodayTypeDotOffersTheDestructor;
    /// <summary>Bei Cr steht Create vorn; Übernehmen ergibt Create.</summary>
    [Test]
    procedure S4CreateLeadsForCr;
    /// <summary>try wird bei t, tr und try als Schlüsselwort angeboten, finally im try-Block bei f bis finally,
    /// end bei e, en und end.</summary>
    [Test]
    procedure S4KeywordsAreOfferedAtTheirPlace;
    /// <summary>Erwartung: bei tr steht try vorn.</summary>
    [Test]
    [Ignore(cFindingServerOrderTry)]
    procedure S4TryLeadsForTr;
    /// <summary>Heute: Trim, True, Trunc und Truncate stehen vor try, der Server wählt im Rumpf kein Schlüsselwort
    /// vor; erst beim ganzen Wort steht try vorn.</summary>
    [Test]
    procedure S4TodayRoutinesPrecedeTryForTr;
    /// <summary>Erwartung: bei fin steht finally vorn.</summary>
    [Test]
    [Ignore(cFindingServerOrderFinally)]
    procedure S4FinallyLeadsForFin;
    /// <summary>Heute: Finalize steht bei fi, fin und fina vor finally.</summary>
    [Test]
    procedure S4TodayFinalizePrecedesFinallyForFin;
    /// <summary>Erwartung: bei en steht end vorn.</summary>
    [Test]
    [Ignore(cFindingEndOrder)]
    procedure S4EndLeadsForEn;
    /// <summary>Heute: edtName und Enabled stehen vor end; erst beim ganzen Wort steht end vorn.</summary>
    [Test]
    procedure S4TodayIdentifiersPrecedeEndForEn;
    /// <summary>Erwartung: finally gehört nur in einen try-Block; in der ersten Zeile des Rumpfs wird es nicht
    /// angeboten.</summary>
    [Test]
    [Ignore(cFindingFinallyOutsideTry)]
    procedure S4FinallyIsNotOfferedOutsideATryBlock;
    /// <summary>Heute: in der ersten Zeile des Rumpfs dieselbe Liste wie im try-Block.</summary>
    [Test]
    procedure S4TodayFinallyIsOfferedInTheFirstLineOfTheBody;
    /// <summary>"sl." zeigt die Instanz-Member der Liste (Add, Clear, Sort, Count, Sorted, Free), keine lokalen
    /// Variablen und keine Schlüsselwörter.</summary>
    [Test]
    procedure S4InstanceDotOffersTheMembersOfTheList;
    /// <summary>Erwartung: "sl." zeigt nur Member der Liste und ihrer Vorfahren.</summary>
    [Test]
    [Ignore(cFindingPostfixAfterDot)]
    procedure S4InstanceDotOffersInstanceMembers;
    /// <summary>Heute: hinter den zwölf Membern die sechs Postfix-Vorlagen, in beiden Zeilen mit "sl.".</summary>
    [Test]
    procedure S4TodayPostfixTemplatesFollowTheMembersOfTheList;
    /// <summary>Bei Ad steht Add vorn, eine Routine mit Parametern.</summary>
    [Test]
    procedure S4AddLeadsForAd;
    /// <summary>Bei Fr steht Free vorn (vor FreeInstance); Übernehmen ergibt Free.</summary>
    [Test]
    procedure S4FreeLeadsForFr;

    { S5: TStringL ▸ ohne System.Classes in uses; uses Sys ▸ }

    /// <summary>Der Typ aus der nicht eingebundenen Unit wird im Rumpf, im var-Abschnitt und in der
    /// Felddeklaration angeboten.</summary>
    [Test]
    procedure S5TypeOfAnUnusedUnitIsOffered;
    /// <summary>Der Eintrag ist als "aus anderer Unit" erkennbar: detail nennt die Unit mit dem Zusatz
    /// "(uses ergänzen)", und er bringt den uses-Eintrag mit; der Typ der eigenen Unit nicht.</summary>
    [Test]
    procedure S5EntryNamesItsUnit;
    /// <summary>Gemessen: Die Unit steht beim Eintrag aus der fremden Unit nur im detail, data.unit fehlt; beim
    /// Eintrag aus einer eingebundenen Unit ist data.unit gesetzt.</summary>
    [Test]
    procedure S5MeasuredOnlyTheDetailNamesTheUnit;
    /// <summary>Bei TStringL steht der Typ der eigenen Unit (TStringLayout) vor dem mit uses-Eintrag
    /// (TStringList).</summary>
    [Test]
    procedure S5ValidTypeStandsBeforeTheOneNeedingAUnit;
    /// <summary>Erwartung: Einträge mit uses-Eintrag stehen hinter allen, die ohne Zutun gelten – auch bei TS und
    /// TStr.</summary>
    [Test]
    [Ignore(cFindingPrefixHitsOfUnusedUnits)]
    procedure S5EntriesOfUnusedUnitsStandBehindTheValidOnes;
    /// <summary>Heute: bei TS stehen vier Typen fremder Units, die mit TS beginnen, vor gültigen Einträgen, die nur
    /// unscharf passen.</summary>
    [Test]
    procedure S5TodayPrefixHitsOfUnusedUnitsPrecedeValidFuzzyHits;
    /// <summary>Gemessen: Einträge aus nicht eingebundenen Units kommen erst ab zwei getippten Zeichen.</summary>
    [Test]
    procedure S5MeasuredEntriesOfUnusedUnitsComeFromTheSecondLetter;
    /// <summary>Im Rumpf und im var-Abschnitt trägt Übernehmen die Unit in die uses-Klausel des
    /// implementation-Teils ein; die des interface-Teils bleibt.</summary>
    [Test]
    procedure S5AcceptingInTheImplementationAddsToItsUses;
    /// <summary>In der Felddeklaration der Klasse trägt Übernehmen die Unit in die uses-Klausel des
    /// interface-Teils ein; die des implementation-Teils bleibt.</summary>
    [Test]
    procedure S5AcceptingInTheInterfaceAddsToItsUses;
    /// <summary>Fehlt die uses-Klausel des Abschnitts, legt Übernehmen sie dort an.</summary>
    [Test]
    procedure S5AcceptingCreatesAMissingUsesClause;
    /// <summary>Ist die Unit schon eingebunden (interface-Teil), kommt der Typ ohne uses-Eintrag.</summary>
    [Test]
    procedure S5UnitAlreadyUsedIsNotAddedAgain;
    /// <summary>Erwartung: Steht die Unit nur im implementation-Teil und der Typ wird im interface-Teil gebraucht,
    /// steht sie nach dem Übernehmen genau einmal im Text, und zwar im interface-Teil.</summary>
    [Test]
    [Ignore(cFindingTypeOfImplementationUnit)]
    procedure S5UnitOfTheImplementationMovesToTheInterface;
    /// <summary>Heute: In der Felddeklaration kommt nur der Typ der eigenen Unit, TStringList fehlt.</summary>
    [Test]
    procedure S5TodayTypeOfAnImplementationUnitIsMissingInTheInterface;
    /// <summary>Gemessen: Der uses-Eintrag bringt seine Zeilenwechsel fest als CR LF mit, auch in einem Dokument
    /// nur mit LF.</summary>
    [Test]
    procedure S5MeasuredTheUsesEntryAlwaysCarriesCarriageReturns;
    /// <summary>Gemessen: completion.autoUses = aus wirkt nicht im Kern, der uses-Eintrag kommt weiter mit. Die
    /// Einstellung greift im Übersetzer für RAD Studio (Shell.LspServer.Parts.Tests,
    /// CompletionUsesFollowsAutoUses) und beim Übernehmen in der IDE.</summary>
    [Test]
    procedure S5MeasuredTheCoreDeliversUsesEntriesWithAutoUsesOff;
    /// <summary>In der uses-Klausel nur Unit-Namen; bei Sys sind System.Classes und System.SysUtils dabei.
    /// </summary>
    [Test]
    procedure S5UsesClauseOffersOnlyUnits;
    /// <summary>Übernehmen in der uses-Klausel ergibt den vollen Namen der Unit.</summary>
    [Test]
    procedure S5AcceptingInTheUsesClauseInsertsTheUnitName;
    /// <summary>Eine Unit, die in derselben Klausel schon steht, wird nicht erneut angeboten; die eigene Unit
    /// auch nicht (completion.usesDetails, nach der Installation an).</summary>
    [Test]
    procedure S5UsesClauseOffersNoUnitTwice;
    /// <summary>Gemessen: Mit completion.usesDetails = aus kommt die schlichte Liste aller Units, die schon
    /// gelistete Unit eingeschlossen.</summary>
    [Test]
    procedure S5MeasuredWithUsesDetailsOffTheListedUnitReturns;
    /// <summary>Erwartung: Eine Unit, die schon im interface-Teil steht, wird in der uses-Klausel des
    /// implementation-Teils nicht erneut angeboten.</summary>
    [Test]
    [Ignore(cFindingUsesOffersUnitOfInterface)]
    procedure S5ImplementationUsesOffersNoUnitOfTheInterface;
    /// <summary>Heute: Sie wird angeboten und trägt data.usesElsewhere = "interface"; umgekehrt im interface-Teil
    /// "implementation".</summary>
    [Test]
    procedure S5TodayImplementationUsesOffersTheUnitOfTheInterface;
    /// <summary>Gemessen: Die uses-Klausel bietet auch die Unit System an (Gruppe "library", zuletzt), obwohl sie
    /// immer eingebunden ist.</summary>
    [Test]
    procedure S5MeasuredUsesClauseOffersTheUnitSystem;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Configuration.Contract;

type
  TKindSet = set of Byte;

const
  // CompletionItemKind des LSP.
  cKindModule = 9;
  cKindKeyword = 14;
  cKindSnippet = 15;
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

  /// <summary>Member von TObject im Nachbau der Unit System.</summary>
  cObjectMembers: array[0..5] of string = ('Create', 'Free', 'FreeInstance', 'Destroy', 'ClassName', 'ToString');
  /// <summary>Öffentliche Member des Eingabefelds.</summary>
  cEditMembers: array[0..5] of string = ('Clear', 'SetFocus', 'Enabled', 'Tag', 'Text', 'TextHint');
  /// <summary>Öffentliche Member der Abfrage und ihres Vorfahren TDataSet.</summary>
  cQueryMembers: array[0..8] of string = ('ExecSQL', 'CommandText', 'Open', 'Close', 'FieldByName', 'FindField',
    'Active', 'FieldCount', 'Name');
  /// <summary>Öffentliche Member des Felds.</summary>
  cFieldMembers: array[0..6] of string = ('Clear', 'IsNull', 'AsBoolean', 'AsFloat', 'AsInteger', 'AsString',
    'FieldName');
  /// <summary>Öffentliche Member der Liste (ihr Destruktor zählt zu denen von TObject).</summary>
  cListMembers: array[0..5] of string = ('Add', 'Clear', 'Sort', 'CaseSensitive', 'Count', 'Sorted');
  /// <summary>Was eine allgemeine Liste im Rumpf enthielte: lokale Variablen, Member des Formulars, Routinen,
  /// Typen, Schlüsselwörter, Werte.</summary>
  cGeneralNames: array[0..13] of string = ('Count', 'sl', 'Sender', 'Self', 'edtName', 'qryOrders', 'btnLoad',
    'Caption', 'ShowMessage', 'Format', 'TStringList', 'begin', 'if', 'True');

  cClassesUnit = 'System.Classes';
  cSysUtilsUnit = 'System.SysUtils';
  cDialogsUnit = 'Vcl.Dialogs';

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

/// <summary>Erster Eintrag, dessen label weder in AFirst noch in ASecond steht, als "label/kind"; '' wenn alle
/// dazugehören.</summary>
function FirstOutsideNames(AReply: TJSONObject; const AFirst, ASecond: array of string): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if not IsOneOf(ReplyLabel(AReply, mIndex), AFirst) and not IsOneOf(ReplyLabel(AReply, mIndex), ASecond) then
    begin
      Exit(ReplyLabel(AReply, mIndex) + '/' + IntToStr(ReplyKind(AReply, mIndex)));
    end;
  end;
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

/// <summary>Erster Eintrag, dessen kind nicht in AKinds liegt, als "label/kind"; '' wenn alle passen.</summary>
function FirstOutsideKinds(AReply: TJSONObject; const AKinds: TKindSet): string;
var
  mIndex, mKind: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    mKind := ReplyKind(AReply, mIndex);
    if (mKind < 0) or (mKind > 255) or not (Byte(mKind) in AKinds) then
    begin
      Exit(ReplyLabel(AReply, mIndex) + '/' + IntToStr(mKind));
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

/// <summary>kind des Eintrags mit dem label ALabel; 0 ohne.</summary>
function KindOfLabel(AReply: TJSONObject; const ALabel: string): Integer;
begin
  Result := ReplyKind(AReply, ReplyIndexOf(AReply, ALabel));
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

/// <summary>Eintrag an der Stelle AIndex der Antwort.</summary>
function ItemAt(AReply: TJSONObject; AIndex: Integer): TJSONObject;
begin
  Result := ReplyItems(AReply).Items[AIndex] as TJSONObject;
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

/// <summary>Erster Eintrag, der einen erwarteten Typ nennt (data.expected), als "label: Typ"; '' ohne.</summary>
function FirstWithExpected(AReply: TJSONObject): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if TextOf(ItemAt(AReply, mIndex), 'data.expected') <> '' then
    begin
      Exit(ReplyLabel(AReply, mIndex) + ': ' + TextOf(ItemAt(AReply, mIndex), 'data.expected'));
    end;
  end;
end;

/// <summary>Erster Eintrag, dessen label AText enthält (Groß-/Kleinschreibung zählt nicht); '' ohne.</summary>
function FirstLabelContaining(AReply: TJSONObject; const AText: string): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if ReplyLabel(AReply, mIndex).ToLower.Contains(AText.ToLower) then
    begin
      Exit(ReplyLabel(AReply, mIndex));
    end;
  end;
end;

/// <summary>Der Eintrag bringt weitere Änderungen mit, etwa den uses-Eintrag.</summary>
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

/// <summary>Stelle des letzten Eintrags, der zum erwarteten Typ passt; -1 ohne.</summary>
function LastFitting(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if Fits(ReplyItems(AReply).Items[mIndex] as TJSONObject) then
    begin
      Result := mIndex;
    end;
  end;
end;

/// <summary>Stelle des ersten Eintrags, der nicht zum erwarteten Typ passt; Zahl der Einträge ohne.</summary>
function FirstUnfitting(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if not Fits(ReplyItems(AReply).Items[mIndex] as TJSONObject) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := ReplyCount(AReply);
end;

/// <summary>Stelle des ersten Eintrags mit weiteren Änderungen; Zahl der Einträge ohne.</summary>
function FirstWithMoreEdits(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if HasMoreEdits(ReplyItems(AReply).Items[mIndex] as TJSONObject) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := ReplyCount(AReply);
end;

/// <summary>Stelle des letzten Eintrags ohne weitere Änderungen; -1 ohne.</summary>
function LastWithoutMoreEdits(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if not HasMoreEdits(ReplyItems(AReply).Items[mIndex] as TJSONObject) then
    begin
      Result := mIndex;
    end;
  end;
end;

/// <summary>Die Unit AUnit steht in der Liste AUses ("A, B").</summary>
function ListsUnit(const AUses, AUnit: string): Boolean;
begin
  Result := (', ' + AUses + ',').Contains(', ' + AUnit + ',');
end;

/// <summary>Der Stand als Text für Meldungen: die Zeile des Cursors.</summary>
function Where(const AMarked: string): string;
begin
  Result := '"' + TSituationServer.LineOf(AMarked) + '"';
end;

function WhereBody(const ATyped: string): string;
begin
  Result := Where(TSituationServer.InBody(ATyped));
end;

/// <summary>Zeile im Rumpf von Print mit dem getippten Wort und der Marke dahinter.</summary>
function BodyLine(const AWord: string): string;
begin
  Result := '  ' + AWord + cCursor + cEol;
end;

/// <summary>Zeile im var-Abschnitt von Print: eine Variable, deren Typ gerade getippt wird.</summary>
function VarLine(const AWord: string): string;
begin
  Result := '  Lines: ' + AWord + cCursor + cEol;
end;

/// <summary>Zeile im private-Teil der Klasse: ein Feld, dessen Typ gerade getippt wird.</summary>
function FieldLine(const AWord: string): string;
begin
  Result := '    FLines: ' + AWord + cCursor + cEol;
end;

/// <summary>Unfertige uses-Klausel in einer Zeile: "uses " und das Getippte, die Marke dahinter.</summary>
function UsesLine(const ATyped: string): string;
begin
  Result := 'uses ' + ATyped + cCursor + cEol + cEol;
end;

function Esc(const AText: string): string;
begin
  Result := AText.Replace(#13, '\r').Replace(#10, '\n');
end;

{ TCompletionTypingSituationsTests }

procedure TCompletionTypingSituationsTests.WarmUpFirstUse;
var
  mSettings: TCompletionSettings;
  mMarked: string;
begin
  Setup;
  try
    AskBody(cS2Dot, '.');
    AskBody(cS2Te);
    AskBody(cS2Assign);
    AskBody(cS2Name);
    AskBody(cS2AsS);
    AskBody(cS2Done, ';');
    AskBody(cS3Open, '(');
    AskBody(cS3InLiteral);
    AskBody(cS3Co);
    AskHelp(cS3Open);
    AskHelp(cS3Inner);
    AskHelp(cS3Comma);
    AskHelp(cS3Done);
    SignatureState(FHelp);
    ActiveSignatureLabel(FHelp);
    ActiveParameterText(FHelp);
    AskBody(cS4Type, '.');
    AskBody(cS4Tr);
    AskBody(cS4Fin);
    AskBody(cS4Fr);
    AskBody(cS4En);
    mMarked := TSituationServer.Report(cS5UsesDialogs, '', '', '', BodyLine('TStringL'));
    Ask(cReportFile, mMarked);
    if ReplyItem(FReply, 'TStringList') <> nil then
    begin
      ListsUnit(UsesOf(AfterAccepting(mMarked, 'TStringList'), True), cClassesUnit);
      MoreEditsText(ReplyItem(FReply, 'TStringList'));
    end;
    WordCount(mMarked, cClassesUnit);
    Ask(cReportFile, TSituationServer.Report(UsesLine('Sys'), '', '', '', ''));
    mSettings := TCompletionSettings.Default;
    mSettings.ResourceStrings := False;
    mSettings.AutoUses := False;
    mSettings.PostfixTemplates := False;
    mSettings.UsesDetails := False;
    FServer.Settings := mSettings;
    AskBody(cS3InLiteral);
    AskBody(cS2Dot, '.');
    Ask(cReportFile, TSituationServer.Report(UsesLine('Sys'), '', '', '', ''));
    Ask(cOrderFormFile, TSituationServer.InBody(cS3InLiteral).Replace(cCursor, cCursor + 'träge'', [Count]));'));
    FirstWithExpected(FReply);
    FirstLabelContaining(FReply, 'resourcestring');
    TextOf(ReplyItem(FReply, 'edtName'), 'data.form');
    Esc(cEol);
    FirstOutsideNames(FReply, cEditMembers, cObjectMembers);
    FirstOfNames(FReply, cGeneralNames);
    FirstMissing(FReply, cGeneralNames);
    FirstOutsideKinds(FReply, [cKindModule]);
    FirstOfKind(FReply, cKindKeyword);
    LastFitting(FReply);
    FirstUnfitting(FReply);
    FirstWithMoreEdits(FReply);
    LastWithoutMoreEdits(FReply);
    ReplyHead(FReply, cShown);
    ReplyNames(FReply, cShown);
    WhereBody(cS2Done);
  finally
    TearDown;
  end;
end;

procedure TCompletionTypingSituationsTests.Setup;
begin
  FReply := nil;
  FHelp := nil;
  FServer := TSituationServer.Create;
end;

procedure TCompletionTypingSituationsTests.TearDown;
begin
  FreeAndNil(FReply);
  FreeAndNil(FHelp);
  FreeAndNil(FServer);
end;

function TCompletionTypingSituationsTests.Ask(const AFile, AMarked, ATrigger: string): TJSONObject;
begin
  FreeAndNil(FReply);
  FReply := FServer.Complete(AFile, AMarked, ATrigger);
  Result := FReply;
end;

function TCompletionTypingSituationsTests.AskBody(const ATyped, ATrigger: string): TJSONObject;
begin
  Result := Ask(cOrderFormFile, TSituationServer.InBody(ATyped), ATrigger);
end;

function TCompletionTypingSituationsTests.AskHelp(const ATyped: string): TJSONObject;
begin
  FreeAndNil(FHelp);
  FHelp := FServer.Signature(cOrderFormFile, TSituationServer.InBody(ATyped));
  Result := FHelp;
end;

procedure TCompletionTypingSituationsTests.HelpShows(const ATyped, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
var
  mHelp: TJSONObject;
begin
  mHelp := AskHelp(ATyped);
  Assert.IsTrue(ActiveSignatureLabel(mHelp).Contains(ARoutine + '('),
    WhereBody(ATyped) + ': Signatur von ' + ARoutine + '; ' + SignatureState(mHelp));
  Assert.AreEqual(AParameter, mHelp.GetValue<Integer>('activeParameter', -1),
    WhereBody(ATyped) + ': aktiver Parameter; ' + SignatureState(mHelp));
  Assert.IsTrue(ActiveParameterText(mHelp).Contains(AParameterPart),
    WhereBody(ATyped) + ': Parameter mit "' + AParameterPart + '"; ' + SignatureState(mHelp));
end;

function TCompletionTypingSituationsTests.AfterAccepting(const AMarked, ALabel: string): string;
var
  mText: string;
  mLine, mCharacter: Integer;
  mItem: TJSONObject;
begin
  TSituationServer.Split(AMarked, mText, mLine, mCharacter);
  mItem := ReplyItem(FReply, ALabel);
  Assert.IsNotNull(mItem, Where(AMarked) + ': ' + ALabel + ' angeboten; ' + ReplyHead(FReply, cShown));
  Result := ApplyEdits(mText, mItem.GetValue('additionalTextEdits'));
end;

procedure TCompletionTypingSituationsTests.StagesBuildTheTypedLines;
begin
  Assert.AreEqual('  edtName.Text := qryOrders.FieldByName(''NAME'').AsString;', cS2Done, 'S2, zeichengenau');
  Assert.AreEqual('  ShowMessage(Format(''%d Aufträge'', [Count]));', cS3Done, 'S3, zeichengenau');
  Assert.AreEqual(
    '  sl := TStringList.Create;' + cEol +
    '  try' + cEol +
    '    sl.Add(''x'');' + cEol +
    '  finally' + cEol +
    '    sl.Free;' + cEol +
    '  end;',
    cS4Done, 'S4, zeichengenau');
  Assert.AreEqual('  edtName.Te', TSituationServer.LineOf(TSituationServer.InBody(cS2Te)));
  Assert.AreEqual('    sl.Fr', TSituationServer.LineOf(TSituationServer.InBody(cS4Fr)), 'Zeile des Cursors');
  // Der Rumpf gehört zur Methode des Formulars, unter der getippten Stelle steht ihr "end;".
  Assert.IsTrue(TSituationServer.InBody(cS2Te).Contains(cBodyHead), 'Kopf der Methode');
  Assert.IsTrue(TSituationServer.InBody(cS2Te).Contains(cS2Te + cCursor + cEol + 'end;'), 'end; darunter');
  // S5: Die Unit der Liste steht in keiner uses-Klausel der zweiten Unit.
  Assert.AreEqual(0, WordCount(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '',
    BodyLine('TStringL')), cClassesUnit), 'System.Classes nicht eingebunden');
  Assert.AreEqual(cDialogsUnit, UsesOf(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', ''), False));
  Assert.AreEqual(cSysUtilsUnit, UsesOf(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', ''), True));
end;

{ S2 }

procedure TCompletionTypingSituationsTests.S2DotOffersTheMembersOfTheEdit;

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(cS2Dot, ATrigger);
    Assert.IsTrue(ReplyIndexOf(mReply, 'Text') >= 0, AHow + ': Text angeboten; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstMissing(mReply, cEditMembers), AHow + ': alle Member; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfNames(mReply, cGeneralNames),
      AHow + ': kein Eintrag der allgemeinen Liste; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), AHow + ': kein Schlüsselwort');
  end;

begin
  Check('.', 'nach dem Punkt');
  Check('', 'mit Strg+Leertaste');
end;

procedure TCompletionTypingSituationsTests.S2DotOffersOnlyMembersOfTheEdit;

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(cS2Dot, ATrigger);
    Assert.AreEqual('', FirstOutsideNames(mReply, cEditMembers, cObjectMembers),
      AHow + ': nur Member von TEdit und TObject; ' + ReplyHead(mReply, cShown));
  end;

begin
  Check('.', 'nach dem Punkt');
  Check('', 'mit Strg+Leertaste');
end;

procedure TCompletionTypingSituationsTests.S2TodayPostfixTemplatesFollowTheMembers;
const
  cToday = 'Clear SetFocus Enabled Tag Text TextHint Create Free FreeInstance Destroy ClassName ToString ' +
    'tryf ifa notnil nil free var';
  cMembers = 12;

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
    mIndex: Integer;
  begin
    mReply := AskBody(cS2Dot, ATrigger);
    Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), AHow);
    for mIndex := cMembers to ReplyCount(mReply) - 1 do
    begin
      Assert.AreEqual(cKindSnippet, ReplyKind(mReply, mIndex),
        AHow + ': ' + ReplyLabel(mReply, mIndex) + ' ist eine Vorlage');
      Assert.AreEqual('postfix', TextOf(ItemAt(mReply, mIndex), 'data.action'),
        AHow + ': ' + ReplyLabel(mReply, mIndex) + ' ist eine Postfix-Vorlage');
    end;
  end;

var
  mReply: TJSONObject;
begin
  Assert.IsTrue(TCompletionSettings.Default.PostfixTemplates,
    'nach der Installation ist completion.postfixTemplates an');
  Check('.', 'nach dem Punkt');
  Check('', 'mit Strg+Leertaste');
  // Rechts von ":=" steht kein Anweisungsanfang: keine Vorlagen.
  mReply := AskBody(cS2Query, '.');
  Assert.AreEqual('', FirstOfKind(mReply, cKindSnippet), WhereBody(cS2Query) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S2DotOffersOnlyMembersWithPostfixTemplatesOff;
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
begin
  mSettings := TCompletionSettings.Default;
  mSettings.PostfixTemplates := False;
  FServer.Settings := mSettings;
  mReply := AskBody(cS2Dot, '.');
  Assert.AreEqual('', FirstMissing(mReply, cEditMembers), 'alle Member; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOutsideNames(mReply, cEditMembers, cObjectMembers),
    'nur Member von TEdit und TObject; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S2TextLeadsForTe;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Te);
  Assert.AreEqual('Text', ReplyLabel(mReply, 0), WhereBody(cS2Te) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('TextHint', ReplyLabel(mReply, 1), WhereBody(cS2Te) + ': ' + ReplyHead(mReply, cShown));
  mReply := AskBody(cS2Dot + 'T');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Text') >= 0, 'schon bei T dabei; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S2AcceptingInsertsText;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Te);
  Assert.AreEqual('Text', InsertedText(ReplyItem(mReply, 'Text')), ReplyHead(mReply, cShown));
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'Text')), 'keine weiteren Änderungen');
end;

procedure TCompletionTypingSituationsTests.S2AfterTheAssignmentFittingEntriesLead;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Assign);
  Assert.IsTrue(LastFitting(mReply) >= 0,
    WhereBody(cS2Assign) + ': Einträge, die zu string passen; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(Fits(ReplyItems(mReply).Items[0] as TJSONObject),
    WhereBody(cS2Assign) + ': der erste Eintrag passt zu string; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(LastFitting(mReply) < FirstUnfitting(mReply),
    Format('%s: passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [
    WhereBody(cS2Assign), LastFitting(mReply), FirstUnfitting(mReply), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituationsTests.S2TodayFormComponentsPrecedeTheFittingEntries;
const
  cToday = 'edtName btnLoad qryOrders qryOrdersID Caption ClassName ToString Format IntToStr Trim Count sl';
  cComponents = 4;
  cFitting = 6;
var
  mReply: TJSONObject;
  mIndex: Integer;
begin
  mReply := AskBody(cS2Assign);
  Assert.AreEqual(cToday, ReplyNames(mReply, cShown), WhereBody(cS2Assign));
  for mIndex := 0 to cComponents - 1 do
  begin
    Assert.AreEqual('frmOrders', TextOf(ItemAt(mReply, mIndex), 'data.form'),
      ReplyLabel(mReply, mIndex) + ': Komponente des Formulars');
    Assert.AreEqual('', TextOf(ItemAt(mReply, mIndex), 'data.expected'),
      ReplyLabel(mReply, mIndex) + ': ohne erwarteten Typ');
    Assert.IsFalse(Fits(ItemAt(mReply, mIndex)), ReplyLabel(mReply, mIndex) + ': ohne Marke "passt"');
  end;
  for mIndex := cComponents to cComponents + cFitting - 1 do
  begin
    Assert.AreEqual('string', TextOf(ItemAt(mReply, mIndex), 'data.expected'),
      ReplyLabel(mReply, mIndex) + ': erwarteter Typ');
    Assert.IsTrue(Fits(ItemAt(mReply, mIndex)), ReplyLabel(mReply, mIndex) + ': passt zu string');
  end;
  Assert.AreEqual(cComponents + cFitting - 1, LastFitting(mReply), 'dahinter passt kein Eintrag mehr');
end;

procedure TCompletionTypingSituationsTests.S2FittingMembersLeadBehindTheDot;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Query, '.');
  Assert.IsTrue(Fits(ReplyItem(mReply, 'CommandText')), 'CommandText passt zu string; ' + ReplyHead(mReply, cShown));
  Assert.IsFalse(Fits(ReplyItem(mReply, 'FieldCount')), 'FieldCount passt nicht zu string');
  Assert.IsTrue(Fits(ItemAt(mReply, 0)),
    WhereBody(cS2Query) + ': der erste Eintrag passt zu string; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(LastFitting(mReply) < FirstUnfitting(mReply),
    Format('%s: passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [
    WhereBody(cS2Query), LastFitting(mReply), FirstUnfitting(mReply), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituationsTests.S2QueryDotOffersMembersOfTheQuery;
const
  cTyped: array[0..2] of string = ('F', 'Fi', 'Fie');
var
  mReply: TJSONObject;
  mTyped: string;
begin
  mReply := AskBody(cS2Query, '.');
  Assert.AreEqual('', FirstMissing(mReply, cQueryMembers), 'alle Member; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOutsideNames(mReply, cQueryMembers, cObjectMembers),
    WhereBody(cS2Query) + ': nur Member von TSQLQuery, TDataSet und TObject; ' + ReplyHead(mReply, cShown));
  for mTyped in cTyped do
  begin
    mReply := AskBody(cS2Query + mTyped);
    Assert.IsTrue(ReplyIndexOf(mReply, 'FieldByName') >= 0,
      WhereBody(cS2Query + mTyped) + ': FieldByName dabei; ' + ReplyHead(mReply, cShown));
  end;
end;

procedure TCompletionTypingSituationsTests.S2FieldByNameIsARoutineWithParameters;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Query + 'Fie');
  Assert.IsTrue(Flag(ReplyItem(mReply, 'FieldByName'), 'data.parameters'),
    'data.parameters; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('FieldByName', InsertedText(ReplyItem(mReply, 'FieldByName')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S2ParameterHelpShowsFieldByName;
begin
  HelpShows(cS2Open, 'FieldByName', 0, 'FieldName');
  HelpShows(cS2Name, 'FieldByName', 0, 'FieldName');
end;

procedure TCompletionTypingSituationsTests.S2LiteralOffersNoGeneralList;

  procedure Check(const ATyped, ATrigger: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped, ATrigger);
    Assert.AreEqual('', FirstOfNames(mReply, cGeneralNames),
      WhereBody(ATyped) + ': kein Eintrag der allgemeinen Liste; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), WhereBody(ATyped) + ': kein Schlüsselwort');
  end;

begin
  Check(cS2Quote, '');
  Check(cS2Quote, '''');
  Check(cS2Quote + 'N', '');
  Check(cS2Name, '');
end;

procedure TCompletionTypingSituationsTests.S2LiteralOffersTheFieldNamesOfTheQuery;
const
  cFieldNames: array[0..2] of string = ('ID', 'NAME', 'TOTAL');
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Quote);
  Assert.AreEqual('', FirstMissing(mReply, cFieldNames),
    WhereBody(cS2Quote) + ': ID, NAME, TOTAL; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOutsideNames(mReply, cFieldNames, []),
    WhereBody(cS2Quote) + ': nur Feldnamen; ' + ReplyHead(mReply, cShown));
  mReply := AskBody(cS2Quote + 'N');
  Assert.IsTrue(ReplyIndexOf(mReply, 'NAME') >= 0,
    WhereBody(cS2Quote + 'N') + ': NAME dabei; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('NAME', InsertedText(ReplyItem(mReply, 'NAME')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S2MeasuredTheServerDoesNotNarrowTheFieldNames;
const
  cToday = 'ID NAME TOTAL';
var
  mReply: TJSONObject;
begin
  Assert.AreEqual(cToday, ReplyNames(AskBody(cS2Quote), MaxInt), WhereBody(cS2Quote));
  Assert.AreEqual(cToday, ReplyNames(AskBody(cS2Quote, ''''), MaxInt), 'ausgelöst vom Hochkomma');
  Assert.AreEqual(cToday, ReplyNames(AskBody(cS2Quote + 'N'), MaxInt), WhereBody(cS2Quote + 'N'));
  mReply := AskBody(cS2Name);
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), WhereBody(cS2Name));
  Assert.AreEqual('qryOrders', TextOf(ReplyItem(mReply, 'NAME'), 'data.dataSet'), 'Herkunft: die Abfrage');
  Assert.AreEqual('Integer', TextOf(ReplyItem(mReply, 'ID'), 'detail'), 'Typ des persistenten Felds');
end;

procedure TCompletionTypingSituationsTests.S2CallResultDotOffersMembersOfTheField;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Field, '.');
  Assert.AreEqual('', FirstMissing(mReply, cFieldMembers), 'alle Member; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOutsideNames(mReply, cFieldMembers, cObjectMembers),
    WhereBody(cS2Field) + ': nur Member von TField und TObject; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'FieldByName'), 'kein Member der Abfrage');
  Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), 'kein Schlüsselwort');
end;

procedure TCompletionTypingSituationsTests.S2AsStringPrecedesTheOtherConversions;

  procedure Check(const ATyped, ATrigger: string);
  const
    cOthers: array[0..2] of string = ('AsBoolean', 'AsFloat', 'AsInteger');
  var
    mReply: TJSONObject;
    mOther: string;
    mString: Integer;
  begin
    mReply := AskBody(ATyped, ATrigger);
    mString := ReplyIndexOf(mReply, 'AsString');
    Assert.IsTrue(mString >= 0, WhereBody(ATyped) + ': AsString dabei; ' + ReplyHead(mReply, cShown));
    for mOther in cOthers do
    begin
      Assert.IsTrue(mString < ReplyIndexOf(mReply, mOther),
        WhereBody(ATyped) + ': AsString vor ' + mOther + '; ' + ReplyHead(mReply, cShown));
    end;
  end;

begin
  Check(cS2Field, '.');
  Check(cS2Field + 'A', '');
  Check(cS2Field + 'As', '');
end;

procedure TCompletionTypingSituationsTests.S2AsStringIsMarkedAsFitting;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Field + 'As');
  Assert.IsTrue(Fits(ReplyItem(mReply, 'AsString')), 'AsString passt zu string; ' + ReplyHead(mReply, cShown));
  Assert.IsFalse(Fits(ReplyItem(mReply, 'AsInteger')), 'AsInteger passt nicht zu string');
end;

procedure TCompletionTypingSituationsTests.S2AsStringLeadsForAsS;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2AsS);
  Assert.AreEqual('AsString', ReplyLabel(mReply, 0), WhereBody(cS2AsS) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('AsString', InsertedText(ReplyItem(mReply, 'AsString')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S2IntegerTargetPutsAsIntegerFirst;
const
  cTyped = '  Count := qryOrders.FieldByName(''ID'').As';
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cTyped);
  Assert.AreEqual('AsInteger', ReplyLabel(mReply, 0), WhereBody(cTyped) + ': ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(Fits(ReplyItem(mReply, 'AsInteger')), 'AsInteger passt zu Integer');
end;

procedure TCompletionTypingSituationsTests.S2TodayConversionsKeepOneOrderWhateverTheTarget;
const
  cAfterDot = 'Clear IsNull AsBoolean AsFloat AsInteger AsString FieldName';
  cForA = 'AsFloat AsString AsBoolean AsInteger ClassName Clear Create FieldName FreeInstance';
  cForAs = 'AsFloat AsString AsBoolean AsInteger ClassName';
  cIntegerTarget = '  Count := qryOrders.FieldByName(''ID'').';
  cOwnMembers = 7;
begin
  Assert.AreEqual(cAfterDot, ReplyNames(AskBody(cS2Field, '.'), cOwnMembers), WhereBody(cS2Field));
  Assert.AreEqual(cForA, ReplyNames(AskBody(cS2Field + 'A'), MaxInt), WhereBody(cS2Field + 'A'));
  Assert.AreEqual(cForAs, ReplyNames(AskBody(cS2Field + 'As'), MaxInt), WhereBody(cS2Field + 'As'));
  Assert.AreEqual(cAfterDot, ReplyNames(AskBody(cIntegerTarget, '.'), cOwnMembers), WhereBody(cIntegerTarget));
  Assert.AreEqual(cForAs, ReplyNames(AskBody(cIntegerTarget + 'As'), MaxInt), WhereBody(cIntegerTarget + 'As'));
end;

procedure TCompletionTypingSituationsTests.S2TodayNoExpectedTypeBehindTheCallResult;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Field, '.');
  Assert.AreEqual('', FirstWithExpected(mReply), WhereBody(cS2Field) + ': kein erwarteter Typ');
  Assert.AreEqual(-1, LastFitting(mReply), WhereBody(cS2Field) + ': kein Eintrag mit der Marke "passt"');
  mReply := AskBody(cS2Field + 'As');
  Assert.AreEqual('', FirstWithExpected(mReply), WhereBody(cS2Field + 'As') + ': kein erwarteter Typ');
  // Gegenprobe: Hinter der Variable kennt der Server den Typ der linken Seite, solange nichts getippt ist.
  mReply := AskBody(cS2Query, '.');
  Assert.AreEqual('CommandText: string', FirstWithExpected(mReply), WhereBody(cS2Query));
  mReply := AskBody(cS2Query + 'F');
  Assert.AreEqual('', FirstWithExpected(mReply), WhereBody(cS2Query + 'F') + ': kein erwarteter Typ');
end;

procedure TCompletionTypingSituationsTests.S2SemicolonBringsNoEntries;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS2Done, ';');
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS2Done) + ': ' + ReplyHead(mReply, cShown));
end;

{ S3 }

procedure TCompletionTypingSituationsTests.S3ShowMessageLeadsForShowM;
var
  mReply: TJSONObject;
begin
  mReply := AskBody('  ShowM');
  Assert.AreEqual('ShowMessage', ReplyLabel(mReply, 0), WhereBody('  ShowM') + ': ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(Flag(ReplyItem(mReply, 'ShowMessage'), 'data.parameters'), 'Routine mit Parametern');
  Assert.AreEqual('ShowMessage', InsertedText(ReplyItem(mReply, 'ShowMessage')), 'Einfügetext');
  mReply := AskBody('  Sh');
  Assert.IsTrue(ReplyIndexOf(mReply, 'ShowMessage') >= 0, 'schon bei Sh dabei; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S3ParameterHelpAfterTheOpenParen;
var
  mHelp: TJSONObject;
begin
  HelpShows(cS3Open, 'ShowMessage', 0, 'Msg');
  mHelp := AskHelp(cS3Open);
  Assert.AreEqual(1, SignatureCount(mHelp), 'eine Signatur; ' + SignatureState(mHelp));
end;

procedure TCompletionTypingSituationsTests.S3ParameterHelpShowsTheInnermostRoutine;
var
  mHelp: TJSONObject;
begin
  HelpShows(cS3Inner, 'Format', 0, 'Format');
  mHelp := AskHelp(cS3Inner);
  Assert.IsFalse(ActiveSignatureLabel(mHelp).Contains('ShowMessage'), 'nicht die äußere; ' + SignatureState(mHelp));
  // Solange der Name der inneren Routine getippt wird, gilt noch die äußere.
  HelpShows(cS3Open + 'Format', 'ShowMessage', 0, 'Msg');
end;

procedure TCompletionTypingSituationsTests.S3AllOverloadsAreListed;
var
  mHelp: TJSONObject;
begin
  mHelp := AskHelp(cS3Inner);
  Assert.AreEqual(2, SignatureCount(mHelp), WhereBody(cS3Inner) + ': ' + SignatureState(mHelp));
  Assert.IsTrue(SignatureLabel(mHelp, 0).Contains('Format(') and SignatureLabel(mHelp, 1).Contains('Format('),
    'beide Format; ' + SignatureState(mHelp));
  Assert.IsTrue(SignatureLabel(mHelp, 0).Contains('AFormatSettings') <>
    SignatureLabel(mHelp, 1).Contains('AFormatSettings'), 'eine mit, eine ohne AFormatSettings');
end;

procedure TCompletionTypingSituationsTests.S3TheOverloadFittingTheInputIsSelected;
var
  mHelp: TJSONObject;
begin
  // Zwei Argumente: die Überladung mit zwei Parametern.
  mHelp := AskHelp(cS3ListClosed);
  Assert.IsFalse(ActiveSignatureLabel(mHelp).Contains('AFormatSettings'),
    WhereBody(cS3ListClosed) + ': die kurze Überladung; ' + SignatureState(mHelp));
  // Nach dem zweiten Komma passt nur noch die mit drei Parametern.
  mHelp := AskHelp(cS3ListClosed + ', ');
  Assert.IsTrue(ActiveSignatureLabel(mHelp).Contains('AFormatSettings'),
    WhereBody(cS3ListClosed + ', ') + ': die Überladung mit AFormatSettings; ' + SignatureState(mHelp));
  Assert.AreEqual(2, mHelp.GetValue<Integer>('activeParameter', -1), 'dritter Parameter');
end;

procedure TCompletionTypingSituationsTests.S3ActiveParameterMovesWithTheComma;
begin
  HelpShows(cS3Inner, 'Format', 0, 'Format');
  HelpShows(cS3Literal, 'Format', 0, 'Format');
  HelpShows(cS3CommaOnly, 'Format', 1, 'Args');
  HelpShows(cS3Comma, 'Format', 1, 'Args');
  HelpShows(cS3Bracket, 'Format', 1, 'Args');
  HelpShows(cS3Count, 'Format', 1, 'Args');
  HelpShows(cS3ListClosed, 'Format', 1, 'Args');
end;

procedure TCompletionTypingSituationsTests.S3ParameterHelpStaysInsideTheLiteral;
begin
  HelpShows(cS3Inner + '''', 'Format', 0, 'Format');
  HelpShows(cS3InLiteral, 'Format', 0, 'Format');
  HelpShows(cS3Inner + '''%d, Auf', 'Format', 0, 'Format');
  HelpShows(cS3Inner + '''(%d) Auf', 'Format', 0, 'Format');
end;

procedure TCompletionTypingSituationsTests.S3NoEntriesInsideTheLiteral;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS3InLiteral);
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS3InLiteral) + ': ' + ReplyHead(mReply, cShown));
  mReply := AskBody(cS3Inner + '''');
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS3Inner + '''') + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S3NoIdentifiersOrKeywordsInsideTheLiteral;

  procedure Check(const ATyped: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped);
    Assert.AreEqual('', FirstOfNames(mReply, cGeneralNames),
      WhereBody(ATyped) + ': kein Eintrag der allgemeinen Liste; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), WhereBody(ATyped) + ': kein Schlüsselwort');
  end;

begin
  Check(cS3Inner + '''');
  Check(cS3InLiteral);
  Check(cS3Inner + '''%d Co');
end;

procedure TCompletionTypingSituationsTests.S3TodayTheUnfinishedLiteralBringsTheGeneralList;
const
  cToday = 'edtName btnLoad qryOrders qryOrdersID Caption ClassName ToString Format IntToStr Trim Count sl';
  cNotice = 'Unvollständiger String (wie E2052).';
  cLimit = 50;

  procedure Check(const ATyped: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped);
    Assert.AreEqual(cLimit, ReplyCount(mReply), WhereBody(ATyped) + ': Zahl der Einträge');
    Assert.IsTrue(mReply.GetValue<Boolean>('isIncomplete', False), WhereBody(ATyped) + ': gekürzt');
    Assert.AreEqual(cToday, ReplyNames(mReply, cShown), WhereBody(ATyped));
    Assert.AreEqual(cNotice, mReply.GetValue<string>('syntaxNotice.message', ''), WhereBody(ATyped) + ': Hinweis');
  end;

begin
  Check(cS3Inner + '''');
  Check(cS3InLiteral);
end;

procedure TCompletionTypingSituationsTests.S3NoEntriesInsideTheLiteralWithResourceStringsOff;
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
begin
  mSettings := TCompletionSettings.Default;
  Assert.IsTrue(mSettings.ResourceStrings, 'nach der Installation ist completion.resourceStrings an');
  mSettings.ResourceStrings := False;
  FServer.Settings := mSettings;
  mReply := AskBody(cS3InLiteral);
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS3InLiteral) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S3TodayTheLiteralListIsTheSameWithResourceStringsOff;
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
  mDefault: string;
begin
  mReply := AskBody(cS3InLiteral);
  mDefault := ReplyNames(mReply, MaxInt);
  Assert.AreEqual('', FirstLabelContaining(mReply, 'resourcestring'), 'kein Angebot zum Auslagern');
  mSettings := TCompletionSettings.Default;
  mSettings.ResourceStrings := False;
  FServer.Settings := mSettings;
  mReply := AskBody(cS3InLiteral);
  Assert.IsTrue(ReplyCount(mReply) > 0, WhereBody(cS3InLiteral) + ': weiter Einträge');
  Assert.AreEqual(mDefault, ReplyNames(mReply, MaxInt), 'dieselbe Liste wie mit der Vorgabe');
end;

procedure TCompletionTypingSituationsTests.S3MeasuredNoResourceStringOfferInTheFinishedLiteral;
const
  // Rest der fertigen Zeile hinter dem Cursor.
  cTail = 'träge'', [Count]));';
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
  mMarked, mDefault: string;
begin
  mMarked := TSituationServer.InBody(cS3InLiteral).Replace(cCursor, cCursor + cTail);
  Assert.AreEqual(cS3InLiteral, TSituationServer.LineOf(mMarked), 'Cursor im fertigen Literal');
  mSettings := TCompletionSettings.Default;
  Assert.IsTrue(mSettings.ResourceStrings, 'nach der Installation ist completion.resourceStrings an');
  mReply := Ask(cOrderFormFile, mMarked);
  mDefault := ReplyNames(mReply, MaxInt);
  Assert.AreEqual('', FirstLabelContaining(mReply, 'resourcestring'),
    'kein Angebot zum Auslagern; ' + ReplyHead(mReply, cShown));
  mSettings.ResourceStrings := False;
  FServer.Settings := mSettings;
  mReply := Ask(cOrderFormFile, mMarked);
  Assert.AreEqual(mDefault, ReplyNames(mReply, MaxInt), 'mit completion.resourceStrings = aus dieselbe Antwort');
end;

procedure TCompletionTypingSituationsTests.S3LocalCountLeadsInTheArgumentList;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS3Co);
  Assert.AreEqual('Count', ReplyLabel(mReply, 0), WhereBody(cS3Co) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('Count', InsertedText(ReplyItem(mReply, 'Count')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S3TodayRoutinesPrecedeTheLocalCountForCo;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS3Co);
  Assert.AreEqual('Cos Copy Comp Count', ReplyNames(mReply, 4), WhereBody(cS3Co));
  mReply := AskBody(cS3Count);
  Assert.AreEqual('Count', ReplyLabel(mReply, 0), WhereBody(cS3Count) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S3AfterTheInnerParenTheOuterRoutineApplies;
begin
  HelpShows(cS3InnerClosed, 'ShowMessage', 0, 'Msg');
end;

procedure TCompletionTypingSituationsTests.S3AfterTheOuterParenNoParameterHelp;
var
  mHelp: TJSONObject;
begin
  mHelp := AskHelp(cS3OuterClosed);
  Assert.AreEqual(0, SignatureCount(mHelp), WhereBody(cS3OuterClosed) + ': ' + SignatureState(mHelp));
  mHelp := AskHelp(cS3Done);
  Assert.AreEqual(0, SignatureCount(mHelp), WhereBody(cS3Done) + ': ' + SignatureState(mHelp));
end;

procedure TCompletionTypingSituationsTests.S3ParenAndSemicolonBringNoEntries;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS3Open, '(');
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS3Open) + ': ' + ReplyHead(mReply, cShown));
  mReply := AskBody(cS3Done, ';');
  Assert.AreEqual(0, ReplyCount(mReply), WhereBody(cS3Done) + ': ' + ReplyHead(mReply, cShown));
end;

{ S4 }

procedure TCompletionTypingSituationsTests.S4TypeDotOffersConstructorAndClassMethod;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Type, '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Create') >= 0, 'Create; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'ClassName') >= 0, 'ClassName; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), 'kein Schlüsselwort');
end;

procedure TCompletionTypingSituationsTests.S4TypeDotOffersNoInstanceMembers;
const
  cInstanceMembers: array[0..8] of string = ('Add', 'Clear', 'Sort', 'CaseSensitive', 'Count', 'Sorted', 'Free',
    'FreeInstance', 'ToString');
  cLocals: array[0..3] of string = ('sl', 'Sender', 'edtName', 'qryOrders');

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(cS4Type, ATrigger);
    Assert.AreEqual('', FirstOfNames(mReply, cInstanceMembers),
      AHow + ': kein Instanz-Member; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfNames(mReply, cLocals), AHow + ': keine Variable; ' + ReplyHead(mReply, cShown));
  end;

begin
  Check('.', 'nach dem Punkt');
  Check('', 'mit Strg+Leertaste');
end;

procedure TCompletionTypingSituationsTests.S4TypeDotOffersNoDestructor;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Type, '.');
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'Destroy'), WhereBody(cS4Type) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S4TodayTypeDotOffersTheDestructor;
const
  cToday = 'Create Destroy ClassName';
begin
  Assert.AreEqual(cToday, ReplyNames(AskBody(cS4Type, '.'), MaxInt), 'rechts von ":=", nach dem Punkt');
  Assert.AreEqual(cToday, ReplyNames(AskBody(cS4Type), MaxInt), 'rechts von ":=", mit Strg+Leertaste');
  Assert.AreEqual(cToday, ReplyNames(AskBody('  TStringList.', '.'), MaxInt), 'am Anweisungsanfang');
end;

procedure TCompletionTypingSituationsTests.S4CreateLeadsForCr;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Cr);
  Assert.AreEqual('Create', ReplyLabel(mReply, 0), WhereBody(cS4Cr) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('Create', InsertedText(ReplyItem(mReply, 'Create')), 'Einfügetext');
  mReply := AskBody(cS4Type + 'C');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Create') >= 0, 'schon bei C dabei; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S4KeywordsAreOfferedAtTheirPlace;

  procedure Offers(const ATyped, AKeyword: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped);
    Assert.AreEqual(cKindKeyword, KindOfLabel(mReply, AKeyword),
      WhereBody(ATyped) + ': ' + AKeyword + ' als Schlüsselwort; ' + ReplyHead(mReply, cShown));
  end;

begin
  Offers(cS4Line1 + '  t', 'try');
  Offers(cS4Tr, 'try');
  Offers(cS4Try, 'try');
  Offers(cS4Line3 + '  f', 'finally');
  Offers(cS4Line3 + '  fi', 'finally');
  Offers(cS4Fin, 'finally');
  Offers(cS4Finally, 'finally');
  Offers(cS4Line5 + '  e', 'end');
  Offers(cS4En, 'end');
  Offers(cS4End, 'end');
end;

procedure TCompletionTypingSituationsTests.S4TryLeadsForTr;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Tr);
  Assert.AreEqual('try', ReplyLabel(mReply, 0), WhereBody(cS4Tr) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('try', InsertedText(ReplyItem(mReply, 'try')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S4TodayRoutinesPrecedeTryForTr;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Tr);
  Assert.AreEqual('Trim True Trunc Truncate try', ReplyNames(mReply, 5), WhereBody(cS4Tr));
  Assert.IsFalse(Flag(ReplyItem(mReply, 'try'), 'preselect'), 'im Rumpf wählt der Server kein Schlüsselwort vor');
  mReply := AskBody(cS4Try);
  Assert.AreEqual('try', ReplyLabel(mReply, 0), WhereBody(cS4Try) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S4FinallyLeadsForFin;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Fin);
  Assert.AreEqual('finally', ReplyLabel(mReply, 0), WhereBody(cS4Fin) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('finally', InsertedText(ReplyItem(mReply, 'finally')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S4TodayFinalizePrecedesFinallyForFin;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Line3 + '  fi');
  Assert.AreEqual('FilePos FileSize Finalize FileExists finally', ReplyNames(mReply, 5), 'bei fi');
  mReply := AskBody(cS4Fin);
  Assert.AreEqual('Finalize finally FreeInstance', ReplyNames(mReply, MaxInt), WhereBody(cS4Fin));
  Assert.IsFalse(Flag(ReplyItem(mReply, 'finally'), 'preselect'), 'der Server wählt finally nicht vor');
  mReply := AskBody(cS4Line3 + '  fina');
  Assert.AreEqual('Finalize finally', ReplyNames(mReply, MaxInt), 'bei fina');
  mReply := AskBody(cS4Finally);
  Assert.AreEqual('finally', ReplyNames(mReply, MaxInt), WhereBody(cS4Finally));
end;

procedure TCompletionTypingSituationsTests.S4EndLeadsForEn;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4En);
  Assert.AreEqual('end', ReplyLabel(mReply, 0), WhereBody(cS4En) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('end', InsertedText(ReplyItem(mReply, 'end')), 'Einfügetext');
end;

procedure TCompletionTypingSituationsTests.S4TodayIdentifiersPrecedeEndForEn;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4En);
  Assert.AreEqual('edtName Enabled end Sender', ReplyNames(mReply, 4), WhereBody(cS4En));
  Assert.IsFalse(Flag(ReplyItem(mReply, 'end'), 'preselect'), 'der Server wählt end nicht vor');
  mReply := AskBody(cS4End);
  Assert.AreEqual('end Sender Append Extended Extended80', ReplyNames(mReply, MaxInt), WhereBody(cS4End));
end;

procedure TCompletionTypingSituationsTests.S4FinallyIsNotOfferedOutsideATryBlock;
var
  mReply: TJSONObject;
begin
  mReply := AskBody('  fin');
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'finally'), WhereBody('  fin') + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S4TodayFinallyIsOfferedInTheFirstLineOfTheBody;
var
  mReply: TJSONObject;
begin
  mReply := AskBody('  fin');
  Assert.AreEqual('Finalize finally FreeInstance', ReplyNames(mReply, MaxInt), WhereBody('  fin'));
  Assert.AreEqual(cKindKeyword, KindOfLabel(mReply, 'finally'), 'finally als Schlüsselwort');
end;

procedure TCompletionTypingSituationsTests.S4InstanceDotOffersTheMembersOfTheList;
const
  cLocals: array[0..3] of string = ('sl', 'Sender', 'edtName', 'qryOrders');

  procedure Check(const ATyped: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped, '.');
    Assert.AreEqual('', FirstMissing(mReply, cListMembers),
      WhereBody(ATyped) + ': alle Member der Liste; ' + ReplyHead(mReply, cShown));
    Assert.IsTrue(ReplyIndexOf(mReply, 'Free') >= 0, WhereBody(ATyped) + ': Free; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfNames(mReply, cLocals), WhereBody(ATyped) + ': keine Variable');
    Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), WhereBody(ATyped) + ': kein Schlüsselwort');
  end;

begin
  Check(cS4Dot);
  Check(cS4FreeDot);
end;

procedure TCompletionTypingSituationsTests.S4InstanceDotOffersInstanceMembers;

  procedure Check(const ATyped: string);
  var
    mReply: TJSONObject;
  begin
    mReply := AskBody(ATyped, '.');
    Assert.AreEqual('', FirstMissing(mReply, cListMembers),
      WhereBody(ATyped) + ': alle Member der Liste; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOutsideNames(mReply, cListMembers, cObjectMembers),
      WhereBody(ATyped) + ': nur Member von TStringList und TObject; ' + ReplyHead(mReply, cShown));
  end;

begin
  Check(cS4Dot);
  Check(cS4FreeDot);
end;

procedure TCompletionTypingSituationsTests.S4TodayPostfixTemplatesFollowTheMembersOfTheList;
const
  cToday = 'Create Destroy Add Clear Sort CaseSensitive Count Sorted Free FreeInstance ClassName ToString ' +
    'tryf ifa notnil nil free var';
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Dot, '.');
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), 'im try-Block');
  Assert.AreEqual('postfix', TextOf(ReplyItem(mReply, 'tryf'), 'data.action'), 'tryf ist eine Postfix-Vorlage');
  mReply := AskBody(cS4FreeDot, '.');
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), 'im finally-Teil');
end;

procedure TCompletionTypingSituationsTests.S4AddLeadsForAd;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Dot + 'Ad');
  Assert.AreEqual('Add', ReplyLabel(mReply, 0), WhereBody(cS4Dot + 'Ad') + ': ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(Flag(ReplyItem(mReply, 'Add'), 'data.parameters'), 'Routine mit Parametern');
end;

procedure TCompletionTypingSituationsTests.S4FreeLeadsForFr;
var
  mReply: TJSONObject;
begin
  mReply := AskBody(cS4Fr);
  Assert.AreEqual('Free', ReplyLabel(mReply, 0), WhereBody(cS4Fr) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('Free', InsertedText(ReplyItem(mReply, 'Free')), 'Einfügetext');
  Assert.IsFalse(Flag(ReplyItem(mReply, 'Free'), 'data.parameters'), 'Routine ohne Parameter');
end;

{ S5 }

procedure TCompletionTypingSituationsTests.S5TypeOfAnUnusedUnitIsOffered;

  procedure Check(const AMarked, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := Ask(cReportFile, AMarked);
    Assert.IsTrue(ReplyIndexOf(mReply, 'TStringList') >= 0,
      AHow + ' ' + Where(AMarked) + ': TStringList angeboten; ' + ReplyHead(mReply, cShown));
  end;

begin
  Check(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')), 'Rumpf');
  Check(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, VarLine('TStringL'), ''), 'var-Abschnitt');
  Check(TSituationServer.Report(cS5UsesDialogs, FieldLine('TStringL'), cS5UsesSysUtils, '', ''), 'Feld');
end;

procedure TCompletionTypingSituationsTests.S5EntryNamesItsUnit;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  mItem := ReplyItem(mReply, 'TStringList');
  Assert.IsNotNull(mItem, 'TStringList angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('System.Classes (uses ergänzen)', mItem.GetValue<string>('detail', ''), 'detail');
  Assert.IsTrue(HasMoreEdits(mItem), 'bringt den uses-Eintrag mit');
  // Der Typ der eigenen Unit gilt ohne Zutun.
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'TStringLayout')), 'TStringLayout ohne uses-Eintrag');
  Assert.IsFalse(TextOf(ReplyItem(mReply, 'TStringLayout'), 'detail').Contains('uses ergänzen'),
    'TStringLayout ohne Zusatz');
end;

procedure TCompletionTypingSituationsTests.S5MeasuredOnlyTheDetailNamesTheUnit;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  mItem := ReplyItem(mReply, 'TStringList');
  Assert.IsNotNull(mItem, 'TStringList angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('System.Classes (uses ergänzen)', TextOf(mItem, 'detail'), 'fremde Unit: detail');
  Assert.AreEqual('', TextOf(mItem, 'data.unit'), 'fremde Unit: data.unit fehlt');
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesClasses, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  mItem := ReplyItem(mReply, 'TStringList');
  Assert.IsNotNull(mItem, 'TStringList angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual(cClassesUnit, TextOf(mItem, 'detail'), 'eingebundene Unit: detail');
  Assert.AreEqual(cClassesUnit, TextOf(mItem, 'data.unit'), 'eingebundene Unit: data.unit');
end;

procedure TCompletionTypingSituationsTests.S5ValidTypeStandsBeforeTheOneNeedingAUnit;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  Assert.AreEqual('TStringLayout', ReplyLabel(mReply, 0), ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'TStringLayout') < ReplyIndexOf(mReply, 'TStringList'),
    'TStringLayout vor TStringList; ' + ReplyHead(mReply, cShown));
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'TStringLayout')), 'TStringLayout gilt ohne Zutun');
  Assert.IsTrue(HasMoreEdits(ReplyItem(mReply, 'TStringList')), 'TStringList braucht den uses-Eintrag');
end;

procedure TCompletionTypingSituationsTests.S5EntriesOfUnusedUnitsStandBehindTheValidOnes;

  procedure Check(const AWord: string);
  var
    mReply: TJSONObject;
    mMarked: string;
  begin
    mMarked := TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine(AWord));
    mReply := Ask(cReportFile, mMarked);
    Assert.IsTrue(FirstWithMoreEdits(mReply) < ReplyCount(mReply),
      Where(mMarked) + ': es gibt Einträge mit uses-Eintrag; ' + ReplyHead(mReply, cShown));
    Assert.IsTrue(LastWithoutMoreEdits(mReply) < FirstWithMoreEdits(mReply),
      Format('%s: gültige vor denen mit uses-Eintrag (letzter gültiger an %d, erster mit uses-Eintrag an %d); %s',
      [Where(mMarked), LastWithoutMoreEdits(mReply), FirstWithMoreEdits(mReply), ReplyHead(mReply, cShown)]));
  end;

var
  mReply: TJSONObject;
begin
  Check('TS');
  Check('TStr');
  Check('TStringL');
  mReply := FReply;
  Assert.IsTrue(ReplyIndexOf(mReply, 'TStringLayout') < ReplyIndexOf(mReply, 'TStringList'),
    'TStringLayout vor TStringList; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('TStringLayout', ReplyLabel(mReply, 0), ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5TodayPrefixHitsOfUnusedUnitsPrecedeValidFuzzyHits;
const
  cToday = 'TStringLayout TStrings TSQLQuery TStringList TStringStream ToString IntToStr TFormatSettings ' +
    'TDataSet SetString ShortString PShortString FileExists';
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TS')));
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), 'bei TS');
  Assert.IsTrue(HasMoreEdits(ReplyItem(mReply, 'TStrings')), 'TStrings braucht den uses-Eintrag');
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'ToString')), 'ToString gilt ohne Zutun');
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'TFormatSettings')), 'TFormatSettings gilt ohne Zutun');
  Assert.IsTrue(HasMoreEdits(ReplyItem(mReply, 'TDataSet')), 'TDataSet braucht den uses-Eintrag');
end;

procedure TCompletionTypingSituationsTests.S5MeasuredEntriesOfUnusedUnitsComeFromTheSecondLetter;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('T')));
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'TStringList'), 'bei T noch nicht; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual(ReplyCount(mReply), FirstWithMoreEdits(mReply), 'bei T kein Eintrag mit uses-Eintrag');
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TS')));
  Assert.IsTrue(HasMoreEdits(ReplyItem(mReply, 'TStringList')),
    'ab TS mit uses-Eintrag; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5AcceptingInTheImplementationAddsToItsUses;

  procedure Check(const AMarked, AHow: string);
  var
    mAfter: string;
  begin
    Ask(cReportFile, AMarked);
    mAfter := AfterAccepting(AMarked, 'TStringList');
    Assert.IsTrue(ListsUnit(UsesOf(mAfter, True), cClassesUnit),
      AHow + ': System.Classes im implementation-Teil; dort steht "' + UsesOf(mAfter, True) + '"');
    Assert.IsTrue(ListsUnit(UsesOf(mAfter, True), cSysUtilsUnit),
      AHow + ': System.SysUtils bleibt; dort steht "' + UsesOf(mAfter, True) + '"');
    Assert.AreEqual(cDialogsUnit, UsesOf(mAfter, False), AHow + ': interface-Teil unverändert');
    Assert.AreEqual(1, WordCount(mAfter, cClassesUnit), AHow + ': genau einmal');
  end;

begin
  Check(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')), 'Rumpf');
  Check(TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, VarLine('TStringL'), ''), 'var-Abschnitt');
end;

procedure TCompletionTypingSituationsTests.S5AcceptingInTheInterfaceAddsToItsUses;
var
  mMarked, mAfter: string;
begin
  mMarked := TSituationServer.Report(cS5UsesDialogs, FieldLine('TStringL'), cS5UsesSysUtils, '', '');
  Ask(cReportFile, mMarked);
  mAfter := AfterAccepting(mMarked, 'TStringList');
  Assert.IsTrue(ListsUnit(UsesOf(mAfter, False), cClassesUnit),
    'System.Classes im interface-Teil; dort steht "' + UsesOf(mAfter, False) + '"');
  Assert.IsTrue(ListsUnit(UsesOf(mAfter, False), cDialogsUnit),
    'Vcl.Dialogs bleibt; dort steht "' + UsesOf(mAfter, False) + '"');
  Assert.AreEqual(cSysUtilsUnit, UsesOf(mAfter, True), 'implementation-Teil unverändert');
  Assert.AreEqual(1, WordCount(mAfter, cClassesUnit), 'genau einmal');
end;

procedure TCompletionTypingSituationsTests.S5AcceptingCreatesAMissingUsesClause;
var
  mMarked, mAfter: string;
begin
  // Rumpf, der implementation-Teil hat keine uses-Klausel.
  mMarked := TSituationServer.Report(cS5UsesDialogs, '', '', '', BodyLine('TStringL'));
  Ask(cReportFile, mMarked);
  mAfter := AfterAccepting(mMarked, 'TStringList');
  Assert.AreEqual(cClassesUnit, UsesOf(mAfter, True), 'neue uses-Klausel im implementation-Teil');
  Assert.AreEqual(cDialogsUnit, UsesOf(mAfter, False), 'interface-Teil unverändert');
  // Feld, der interface-Teil hat keine uses-Klausel.
  mMarked := TSituationServer.Report('', FieldLine('TStringL'), cS5UsesSysUtils, '', '');
  Ask(cReportFile, mMarked);
  mAfter := AfterAccepting(mMarked, 'TStringList');
  Assert.AreEqual(cClassesUnit, UsesOf(mAfter, False), 'neue uses-Klausel im interface-Teil');
  Assert.AreEqual(cSysUtilsUnit, UsesOf(mAfter, True), 'implementation-Teil unverändert');
end;

procedure TCompletionTypingSituationsTests.S5UnitAlreadyUsedIsNotAddedAgain;
var
  mMarked, mAfter: string;
  mReply, mItem: TJSONObject;
begin
  mMarked := TSituationServer.Report(cS5UsesClasses, '', cS5UsesSysUtils, '', BodyLine('TStringL'));
  mReply := Ask(cReportFile, mMarked);
  mItem := ReplyItem(mReply, 'TStringList');
  Assert.IsNotNull(mItem, 'TStringList angeboten; ' + ReplyHead(mReply, cShown));
  Assert.IsFalse(HasMoreEdits(mItem), 'kein uses-Eintrag: ' + MoreEditsText(mItem));
  Assert.IsFalse(mItem.GetValue<string>('detail', '').Contains('uses ergänzen'),
    'detail ohne Zusatz: ' + mItem.GetValue<string>('detail', ''));
  mAfter := AfterAccepting(mMarked, 'TStringList');
  Assert.AreEqual(1, WordCount(mAfter, cClassesUnit), 'weiter genau einmal');
  // Dasselbe, wenn die Unit im implementation-Teil steht und dort getippt wird.
  mMarked := TSituationServer.Report(cS5UsesDialogs, '', cS5UsesClasses, '', BodyLine('TStringL'));
  mReply := Ask(cReportFile, mMarked);
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'TStringList')),
    'im implementation-Teil eingebunden: kein uses-Eintrag; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5UnitOfTheImplementationMovesToTheInterface;
var
  mMarked, mAfter: string;
begin
  mMarked := TSituationServer.Report(cS5UsesDialogs, FieldLine('TStringL'), cS5UsesClasses, '', '');
  Ask(cReportFile, mMarked);
  mAfter := AfterAccepting(mMarked, 'TStringList');
  Assert.IsTrue(ListsUnit(UsesOf(mAfter, False), cClassesUnit),
    'System.Classes im interface-Teil; dort steht "' + UsesOf(mAfter, False) + '"');
  Assert.AreEqual(1, WordCount(mAfter, cClassesUnit),
    'genau einmal im Text; interface: "' + UsesOf(mAfter, False) + '", implementation: "' + UsesOf(mAfter, True) +
    '"');
end;

procedure TCompletionTypingSituationsTests.S5TodayTypeOfAnImplementationUnitIsMissingInTheInterface;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, FieldLine('TStringL'), cS5UsesClasses, '', ''));
  Assert.AreEqual('TStringLayout', ReplyNames(mReply, MaxInt), 'Feld im interface-Teil');
  // Im Rumpf, wo die Unit gilt, kommt der Typ ohne uses-Eintrag.
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesClasses, '', BodyLine('TStringL')));
  Assert.IsTrue(ReplyIndexOf(mReply, 'TStringList') >= 0, 'im Rumpf angeboten; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5MeasuredTheUsesEntryAlwaysCarriesCarriageReturns;
const
  cNewClause = #13#10#13#10 + 'uses' + #13#10 + '  System.Classes;';
  cNewEntry = ',' + #13#10 + '  System.Classes';
var
  mMarked: string;
  mReply: TJSONObject;
begin
  // Dokument nur mit LF, der implementation-Teil hat keine uses-Klausel: Der Eintrag legt sie an.
  mMarked := StringReplace(TSituationServer.Report(cS5UsesDialogs, '', '', '', BodyLine('TStringL')), cEol, #10,
    [rfReplaceAll]);
  Assert.AreEqual(0, Pos(#13, mMarked), 'Dokument nur mit LF');
  mReply := Ask(cReportFile, mMarked);
  Assert.AreEqual(Esc(cNewClause), Esc(MoreEditsText(ReplyItem(mReply, 'TStringList'))),
    'neue Klausel im Dokument nur mit LF');
  // Dokument mit CR LF und vorhandener Klausel.
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  Assert.AreEqual(Esc(cNewEntry), Esc(MoreEditsText(ReplyItem(mReply, 'TStringList'))),
    'Eintrag in die vorhandene Klausel');
end;

procedure TCompletionTypingSituationsTests.S5MeasuredTheCoreDeliversUsesEntriesWithAutoUsesOff;
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
begin
  mSettings := TCompletionSettings.Default;
  Assert.IsTrue(mSettings.AutoUses, 'nach der Installation ist completion.autoUses an');
  mSettings.AutoUses := False;
  FServer.Settings := mSettings;
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesDialogs, '', cS5UsesSysUtils, '', BodyLine('TStringL')));
  Assert.AreEqual('TStringLayout TStringList', ReplyNames(mReply, MaxInt), 'dieselben Einträge');
  Assert.IsTrue(HasMoreEdits(ReplyItem(mReply, 'TStringList')), 'der uses-Eintrag kommt weiter mit');
end;

procedure TCompletionTypingSituationsTests.S5UsesClauseOffersOnlyUnits;

  procedure Check(const AMarked, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := Ask(cReportFile, AMarked);
    Assert.IsTrue(ReplyIndexOf(mReply, cClassesUnit) >= 0,
      AHow + ': System.Classes; ' + ReplyHead(mReply, cShown));
    Assert.IsTrue(ReplyIndexOf(mReply, cSysUtilsUnit) >= 0,
      AHow + ': System.SysUtils; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOutsideKinds(mReply, [cKindModule]),
      AHow + ': nur Units; ' + ReplyHead(mReply, cShown));
  end;

begin
  Check(TSituationServer.Report(UsesLine('Sys'), '', '', '', ''), 'interface-Teil');
  Check(TSituationServer.Report('', '', UsesLine('Sys'), '', ''), 'implementation-Teil');
  Check(TSituationServer.Report(UsesLine('S'), '', '', '', ''), 'ein Buchstabe');
end;

procedure TCompletionTypingSituationsTests.S5AcceptingInTheUsesClauseInsertsTheUnitName;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(UsesLine('Sys'), '', '', '', ''));
  Assert.AreEqual(cClassesUnit, InsertedText(ReplyItem(mReply, cClassesUnit)), ReplyHead(mReply, cShown));
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, cClassesUnit)), 'keine weiteren Änderungen');
end;

procedure TCompletionTypingSituationsTests.S5UsesClauseOffersNoUnitTwice;
var
  mReply: TJSONObject;
begin
  Assert.IsTrue(TCompletionSettings.Default.UsesDetails, 'nach der Installation ist completion.usesDetails an');
  mReply := Ask(cReportFile, TSituationServer.Report('uses' + cEol + '  System.SysUtils, Sys' + cCursor + cEol +
    cEol, '', '', '', ''));
  Assert.AreEqual(-1, ReplyIndexOf(mReply, cSysUtilsUnit),
    'System.SysUtils steht schon in der Klausel; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, cClassesUnit) >= 0, 'System.Classes weiter dabei');
  mReply := Ask(cReportFile, TSituationServer.Report(UsesLine('u'), '', '', '', ''));
  Assert.AreEqual(-1, ReplyIndexOf(mReply, 'uReport'), 'die eigene Unit nicht; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'uOrderForm') >= 0, 'die andere Unit des Projekts; ' +
    ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5MeasuredWithUsesDetailsOffTheListedUnitReturns;
var
  mSettings: TCompletionSettings;
  mReply: TJSONObject;
begin
  mSettings := TCompletionSettings.Default;
  mSettings.UsesDetails := False;
  FServer.Settings := mSettings;
  mReply := Ask(cReportFile, TSituationServer.Report('uses' + cEol + '  System.SysUtils, Sys' + cCursor + cEol +
    cEol, '', '', '', ''));
  Assert.AreEqual('System System.Classes System.SysUtils', ReplyNames(mReply, MaxInt), ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituationsTests.S5ImplementationUsesOffersNoUnitOfTheInterface;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesClasses, '', UsesLine('Sys'), '', ''));
  Assert.AreEqual(-1, ReplyIndexOf(mReply, cClassesUnit),
    'System.Classes steht schon im interface-Teil; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, cSysUtilsUnit) >= 0, 'System.SysUtils weiter dabei');
end;

procedure TCompletionTypingSituationsTests.S5TodayImplementationUsesOffersTheUnitOfTheInterface;
const
  cToday = 'System.Classes System.SysUtils System';
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(cS5UsesClasses, '', UsesLine('Sys'), '', ''));
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), 'implementation-Teil');
  Assert.AreEqual('interface', TextOf(ReplyItem(mReply, cClassesUnit), 'data.usesElsewhere'),
    'System.Classes: Hinweis auf den interface-Teil');
  Assert.AreEqual('', TextOf(ReplyItem(mReply, cSysUtilsUnit), 'data.usesElsewhere'), 'System.SysUtils: ohne Hinweis');
  // Umgekehrt: im interface-Teil getippt, die Unit steht im implementation-Teil.
  mReply := Ask(cReportFile, TSituationServer.Report(UsesLine('Sys'), '', cS5UsesClasses, '', ''));
  Assert.AreEqual(cToday, ReplyNames(mReply, MaxInt), 'interface-Teil');
  Assert.AreEqual('implementation', TextOf(ReplyItem(mReply, cClassesUnit), 'data.usesElsewhere'),
    'System.Classes: Hinweis auf den implementation-Teil');
end;

procedure TCompletionTypingSituationsTests.S5MeasuredUsesClauseOffersTheUnitSystem;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cReportFile, TSituationServer.Report(UsesLine('Sys'), '', '', '', ''));
  Assert.AreEqual('System.Classes System.SysUtils System', ReplyNames(mReply, MaxInt), ReplyHead(mReply, cShown));
  Assert.AreEqual('library', TextOf(ReplyItem(mReply, 'System'), 'data.usesGroup'), 'Gruppe von System');
  Assert.AreEqual('rtl', TextOf(ReplyItem(mReply, cClassesUnit), 'data.usesGroup'), 'Gruppe von System.Classes');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionTypingSituationsTests);

end.
