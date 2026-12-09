unit dpcc.Common.Lsp.Completion.TypingSituations2.Tests;

// Vier weitere Tippsituationen gegen die Antwort des Servers (textDocument/completion und
// textDocument/signatureHelp über den Dispatcher, Vorgaben nach der Installation: Schlüsselwörter an). Texte und
// Zwischenstände stehen in dpcc.Common.Lsp.Completion.TypingSituations2.Fixture; gefragt wird an jedem Zwischenstand,
// also im unfertigen Text.
//   S6  Schleife:            for i := 0 to List.Count - 1 do / for item in List do / while not qry.Eof do … qry.Next;
//   S7  Bedingung:           if Assigned(x) and (x.Count > 0) then … else … / if not FLoaded then
//   S8  Aufzählung:          Align := alClient; / case Kind of … end; / Anchors := [akLeft, akTop]; / if Align = al…
//   S9  Ereignis zuweisen:   btnOk.OnClick := btnOkClick; / OnClick := nil; / btnNew := TButton.Create(Self); …
// Je Stelle stehen hier die Erwartungen des Entwicklers als eigene Tests, ihr Name beginnt mit der Situation. Wo der
// Server anders antwortet, bleibt die Erwartung als Test stehen und wird mit [Ignore('Befund: …')] stillgelegt;
// daneben hält dann ein aktiver Test "…Today…" fest, was heute kommt (wie in
// dpcc.Common.Lsp.Completion.TypingSituations.Tests).
// Die Reihenfolge hier ist die des Servers. Was der Entwickler in der IDE sieht, ordnet das Plugin neu; das prüft
// dpcc.Core.Completion.TypingSituations2.Tests.

interface

uses
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture,
  dpcc.Common.Lsp.Completion.TypingSituations2.Fixture;

const
  cFindingForOrder =
    'Befund: bei "fo" reiht der Server Format, FormCreate und Vcl.Forms vor for (das Plugin stellt for nach vorn)';
  cFindingFalseBeforeField =
    'Befund: nach "if not " steht bei F der Wert False vor dem Feld FLoaded (beide passen zu Boolean)';
  cFindingKeywordBehindIdentifiers =
    'Befund: das Schlüsselwort, das an der Stelle folgen muss, steht hinter Routinen, Typen und Feldern: to ' +
    'hinter 30 Einträgen (bei t), do hinter 8 (bei d), in hinter 15 (bei i), and hinter 3 (bei an), case hinter ' +
    '2 (bei ca), of hinter 9 (bei o)';
  cFindingEndOrder =
    'Befund: bei "en" steht Enabled vor end';
  cFindingUsedCaseValueLeads =
    'Befund: am Anfang des zweiten case-Zweigs steht der schon vergebene Wert okOffer weiter vor den fehlenden ' +
    '(okOrder, okInvoice)';

type
  [TestFixture]
  TCompletionTypingSituations2Tests = class
  private
    FServer: TSituation2Server;
    FReply: TJSONObject;
    FHelp: TJSONObject;
    /// <summary>Antwort der Vervollständigung hinter ATyped im Rumpf von FormCreate; gehört dem Test und wird in
    /// TearDown freigegeben.</summary>
    function Ask(const ATyped: string; const ATrigger: string = ''): TJSONObject;
    /// <summary>Antwort der Parameterhilfe hinter ATyped im Rumpf; nil, wenn der Server keine hat.</summary>
    function AskHelp(const ATyped: string): TJSONObject;
    /// <summary>Hinter ATyped steht ALabel mit der Art AKind (CompletionItemKind) in der Antwort.</summary>
    procedure Offers(const ATyped, ALabel: string; AKind: Integer);
    /// <summary>Hinter ATyped steht das Schlüsselwort AWord in der Antwort.</summary>
    procedure OffersKeyword(const ATyped, AWord: string);
    /// <summary>Hinter ATyped steht ALabel an erster Stelle.</summary>
    procedure Leads(const ATyped, ALabel: string);
    /// <summary>Hinter ATyped bringt das Auslösezeichen ATrigger keinen einzigen Eintrag.</summary>
    procedure BringsNothing(const ATyped, ATrigger: string);
    /// <summary>Die Parameterhilfe hinter ATyped zeigt die Routine ARoutine, aktiv ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HelpShows(const ATyped, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Hinter ATyped stehen die drei Methoden, die zu TNotifyEvent passen, und sonst nichts aus der
    /// allgemeinen Liste; als Schlüsselwort nur nil.</summary>
    procedure OffersOnlyFittingHandlers(const ATyped: string);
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

    { S6: fo ▸ for i := 0 t ▸ to List. ▸ Co ▸ Count - 1 d ▸ do / for it ▸ item i ▸ in Li ▸ List do /
      wh ▸ while n ▸ not q ▸ qry. ▸ Eo ▸ Eof d ▸ do … qry. ▸ Ne ▸ Next; en ▸ end; }

    /// <summary>for wird bei f, fo und for als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6ForIsOfferedAsKeyword;
    /// <summary>Bei fo steht for vorn.</summary>
    [Test]
    [Ignore(cFindingForOrder)]
    procedure S6ForLeadsForFo;
    /// <summary>Heute: Format, FormCreate und Vcl.Forms stehen bei fo vor for; erst beim ganzen Wort steht for
    /// vorn.</summary>
    [Test]
    procedure S6TodayRoutinesPrecedeForForFo;
    /// <summary>Nach "for " stehen die lokalen Variablen i und item in der Antwort.</summary>
    [Test]
    procedure S6LoopVariablesAreOfferedAfterFor;
    /// <summary>Bei "for i" steht die lokale Variable i vorn.</summary>
    [Test]
    procedure S6LoopVariableLeadsForI;
    /// <summary>Hinter dem Startwert wird to bei t und to als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6ToIsOfferedBehindTheStartValue;
    /// <summary>Hinter dem Startwert steht to bei t vorn.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S6ToLeadsForT;
    /// <summary>Heute: hinter dem Startwert stehen bei t 30 Einträge vor to, voran Tag, Trim, Text und True; erst
    /// beim ganzen Wort steht to vorn.</summary>
    [Test]
    procedure S6TodayIdentifiersPrecedeToForT;
    /// <summary>Nach "to " wird die lokale Liste angeboten, bei Li steht sie vorn.</summary>
    [Test]
    procedure S6ListLeadsAsEndValue;
    /// <summary>Nach "List." stehen die Member der Liste mit Count, keine lokalen Variablen und keine
    /// Schlüsselwörter; gleich, ob der Punkt auslöst oder Strg+Leertaste.</summary>
    [Test]
    procedure S6CountIsOfferedBehindTheList;
    /// <summary>Bei Co steht Count vorn; Übernehmen ergibt Count.</summary>
    [Test]
    procedure S6CountLeadsForCo;
    /// <summary>Am Ende des Schleifenkopfs wird do bei d und do als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6DoIsOfferedAtTheEndOfTheHead;
    /// <summary>Am Ende des Schleifenkopfs steht do bei d vorn.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S6DoLeadsForD;
    /// <summary>Heute: am Ende des Schleifenkopfs stehen bei d acht Einträge vor do, voran Dec und Delete.</summary>
    [Test]
    procedure S6TodayIdentifiersPrecedeDoForD;
    /// <summary>Bei "for it" steht die lokale Variable item vorn.</summary>
    [Test]
    procedure S6ElementVariableLeadsForIt;
    /// <summary>Hinter "for item " wird in bei i und in als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6InIsOfferedBehindTheElementVariable;
    /// <summary>Hinter "for item " steht in bei i vorn: Dort kann nur in folgen.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S6InLeadsBehindTheElementVariable;
    /// <summary>Heute: hinter "for item " stehen bei i 15 Einträge vor in, voran die Variable i; erst beim
    /// ganzen Wort steht in vorn.</summary>
    [Test]
    procedure S6TodayIdentifiersPrecedeInBehindTheElementVariable;
    /// <summary>Nach "in " wird die lokale Liste angeboten, bei Li steht sie vorn.</summary>
    [Test]
    procedure S6CollectionLeadsAfterIn;
    /// <summary>while wird bei w und wh als Schlüsselwort angeboten und steht bei wh vorn.</summary>
    [Test]
    procedure S6WhileLeadsForWh;
    /// <summary>In der Bedingung wird not bei n und not als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6NotIsOfferedInTheCondition;
    /// <summary>Nach "while not " steht die Abfrage bei q vorn.</summary>
    [Test]
    procedure S6QueryLeadsAfterNot;
    /// <summary>Nach "qry." in der Bedingung stehen die Member der Abfrage mit Eof, keine lokalen Variablen und
    /// keine Schlüsselwörter.</summary>
    [Test]
    procedure S6EofIsOfferedBehindTheQuery;
    /// <summary>Nach "qry." in der Bedingung stehen die Member vorn, die einen Wahrheitswert liefern (IsEmpty,
    /// Active, Bof, Eof).</summary>
    [Test]
    procedure S6BooleanMembersLeadInTheCondition;
    /// <summary>Bei Eo steht Eof vorn; Übernehmen ergibt Eof.</summary>
    [Test]
    procedure S6EofLeadsForEo;
    /// <summary>Im Schleifenrumpf zeigt "qry." auch Next; bei Ne steht Next vorn, Übernehmen ergibt Next.</summary>
    [Test]
    procedure S6NextLeadsInTheLoopBody;
    /// <summary>Das Semikolon hinter "qry.Next" bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S6SemicolonBringsNoEntries;
    /// <summary>Unter dem Schleifenrumpf wird end bei en als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S6EndIsOfferedBehindTheLoopBody;

    { S7: i ▸ if As ▸ Assigned( ▸ x) an ▸ and ( ▸ x. ▸ Count > 0) th ▸ then / x.Clear / el ▸ else / Close;
      if n ▸ not F ▸ FLoaded then / be ▸ begin … en ▸ end; }

    /// <summary>if wird bei i und if als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7IfIsOfferedAsKeyword;
    /// <summary>Beim ganzen Wort if steht das Schlüsselwort vorn.</summary>
    [Test]
    procedure S7IfLeadsForTheWholeWord;
    /// <summary>Nach "if " stehen die Einträge vorn, die einen Wahrheitswert liefern; das Feld FLoaded gehört dazu.
    /// </summary>
    [Test]
    procedure S7BooleanEntriesLeadAfterIf;
    /// <summary>Assigned wird bei A und As angeboten.</summary>
    [Test]
    procedure S7AssignedIsOfferedForAs;
    /// <summary>Bei As steht Assigned vorn.</summary>
    [Test]
    procedure S7AssignedLeadsForAs;
    /// <summary>Nach "Assigned(" zeigt die Parameterhilfe Assigned mit seinem Parameter.</summary>
    [Test]
    procedure S7ParameterHelpShowsAssigned;
    /// <summary>Als Argument steht die lokale Variable x bei x vorn.</summary>
    [Test]
    procedure S7LocalLeadsAsArgument;
    /// <summary>Hinter der ersten Bedingung wird and bei a, an und and als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7AndIsOfferedBehindTheFirstCondition;
    /// <summary>Hinter der ersten Bedingung steht and bei an vorn.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S7AndLeadsForAn;
    /// <summary>Heute: hinter der ersten Bedingung stehen bei an drei Einträge vor and, voran Anchors; erst beim
    /// ganzen Wort steht and vorn.</summary>
    [Test]
    procedure S7TodayIdentifiersPrecedeAndForAn;
    /// <summary>Die öffnende Klammer um die zweite Bedingung bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S7OpenParenBringsNoEntries;
    /// <summary>Nach "x." in der Klammer stehen die Member der Liste mit Count, keine lokalen Variablen und keine
    /// Schlüsselwörter; bei Co steht Count vorn.</summary>
    [Test]
    procedure S7MembersOfTheLocalInTheParenthesis;
    /// <summary>Hinter der Bedingung wird then bei t, th und then als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7ThenIsOfferedBehindTheCondition;
    /// <summary>Hinter der Bedingung steht then bei th vorn.</summary>
    [Test]
    procedure S7ThenLeadsForTh;
    /// <summary>Unter dem then-Zweig wird else bei e, el und else als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7ElseIsOfferedAfterTheThenBranch;
    /// <summary>Unter dem then-Zweig steht else bei el vorn.</summary>
    [Test]
    procedure S7ElseLeadsForEl;
    /// <summary>Nach "if " wird not bei n und not als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7NotIsOfferedAfterIf;
    /// <summary>Nach "if not " steht bei F das Feld FLoaded vorn, weil dort ein Wahrheitswert erwartet wird.
    /// </summary>
    [Test]
    [Ignore(cFindingFalseBeforeField)]
    procedure S7BooleanFieldLeadsAfterNot;
    /// <summary>Heute: nach "if not " steht bei F der Wert False vor dem Feld FLoaded.</summary>
    [Test]
    procedure S7TodayFalsePrecedesTheBooleanField;
    /// <summary>Hinter einer Bedingung wird or bei o und or als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S7OrIsOfferedBehindACondition;
    /// <summary>Unter "if … then" wird begin bei b und be als Schlüsselwort angeboten und steht bei be vorn.
    /// </summary>
    [Test]
    procedure S7BeginLeadsForBe;
    /// <summary>Unter dem Block steht end bei en vorn.</summary>
    [Test]
    [Ignore(cFindingEndOrder)]
    procedure S7EndLeadsForEn;
    /// <summary>Heute: Enabled steht bei en vor end.</summary>
    [Test]
    procedure S7TodayEnabledPrecedesEndForEn;
    /// <summary>Das Semikolon am Ende der Anweisung bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S7SemicolonBringsNoEntries;

    { S8: Al ▸ Align := ▸ alC ▸ alClient; / ca ▸ case K ▸ Kind o ▸ of / ok ▸ okOffer: …; / en ▸ end; /
      Anchors := [ ▸ akLeft, ak ▸ akTop]; / if Align = al ▸ alClient then }

    /// <summary>Die Eigenschaft Align des Formulars wird bei A und Al angeboten.</summary>
    [Test]
    procedure S8AlignIsOfferedForAl;
    /// <summary>Bei Al steht Align vorn.</summary>
    [Test]
    procedure S8AlignLeadsForAl;
    /// <summary>Rechts von "Align := " stehen die sieben Werte von TAlign in der Reihenfolge der Deklaration vor
    /// allem anderen.</summary>
    [Test]
    procedure S8ValuesOfTheEnumLeadAfterTheAssignment;
    /// <summary>Die Werte sind Aufzählungswerte, passen zur linken Seite (data.fits) und nennen TAlign als
    /// erwarteten Typ.</summary>
    [Test]
    procedure S8ValuesOfTheEnumAreMarkedAsFitting;
    /// <summary>Bei alC steht alClient vorn, dahinter alCustom; Übernehmen ergibt alClient.</summary>
    [Test]
    procedure S8AlClientLeadsForAlC;
    /// <summary>case wird bei c, ca und case als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S8CaseIsOfferedAsKeyword;
    /// <summary>Bei ca steht case vorn.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S8CaseLeadsForCa;
    /// <summary>Heute: Caption und Cardinal stehen bei ca vor case.</summary>
    [Test]
    procedure S8TodayIdentifiersPrecedeCaseForCa;
    /// <summary>Nach "case " steht die lokale Variable Kind bei K vorn.</summary>
    [Test]
    procedure S8SelectorLeadsAfterCase;
    /// <summary>Hinter dem Selektor wird of bei o und of als Schlüsselwort angeboten.</summary>
    [Test]
    procedure S8OfIsOfferedBehindTheSelector;
    /// <summary>Hinter dem Selektor steht of bei o vorn: Dort kann nur of folgen.</summary>
    [Test]
    [Ignore(cFindingKeywordBehindIdentifiers)]
    procedure S8OfLeadsBehindTheSelector;
    /// <summary>Heute: hinter dem Selektor stehen bei o neun Einträge vor of, voran Odd und Ord.</summary>
    [Test]
    procedure S8TodayIdentifiersPrecedeOfBehindTheSelector;
    /// <summary>Am Anfang eines Zweigs stehen die drei Werte von TOrderKind in der Reihenfolge der Deklaration
    /// vorn (ein Angebot, alle Zweige einzufügen, darf davor stehen).</summary>
    [Test]
    procedure S8BranchOffersTheValuesOfTheSelector;
    /// <summary>Am Anfang des ersten Zweigs steht an erster Stelle das Angebot, alle Zweige auf einmal einzufügen;
    /// sein Text nennt die drei Werte.</summary>
    [Test]
    procedure S8BranchOffersToInsertAllValues;
    /// <summary>Bei ok stehen die drei Werte vorn, okOffer zuerst; Übernehmen ergibt okOffer.</summary>
    [Test]
    procedure S8OkOfferLeadsForOk;
    /// <summary>Am Anfang des zweiten Zweigs stehen die noch fehlenden Werte okOrder und okInvoice vor allen
    /// gewöhnlichen Einträgen.</summary>
    [Test]
    procedure S8SecondBranchOffersTheRemainingValues;
    /// <summary>Am Anfang des zweiten Zweigs steht der schon vergebene Wert okOffer nicht mehr vor den fehlenden.
    /// </summary>
    [Test]
    [Ignore(cFindingUsedCaseValueLeads)]
    procedure S8UsedValueNoLongerLeadsInTheSecondBranch;
    /// <summary>Heute: am Anfang des zweiten Zweigs stehen alle drei Werte in der Reihenfolge der Deklaration,
    /// okOffer zuerst.</summary>
    [Test]
    procedure S8TodayTheUsedValueStaysInFrontInTheSecondBranch;
    /// <summary>In der Klammer hinter "Anchors := " stehen genau die vier Werte von TAnchorKind, als Werte der
    /// Menge gekennzeichnet (data.setOf) und noch nicht gesetzt; gleich, ob die Klammer auslöst oder Strg+Leertaste.
    /// </summary>
    [Test]
    procedure S8SetBracketOffersOnlyTheValuesOfTheSet;
    /// <summary>Hinter "[akLeft, " ist akLeft als schon gesetzt gekennzeichnet (data.checked), akTop nicht; bei ak
    /// bleibt es dabei.</summary>
    [Test]
    procedure S8SetMarksTheValueAlreadyThere;
    /// <summary>Eine eckige Klammer hinter einem Namen ("List[") ist keine Menge und bringt als Auslöser keine
    /// Einträge.</summary>
    [Test]
    procedure S8IndexBracketBringsNoEntries;
    /// <summary>Im Vergleich "if Align = " stehen die sieben Werte von TAlign vorn, auch bei al.</summary>
    [Test]
    procedure S8ComparisonOffersTheValuesOfTheEnum;

    { S9: btnOk. ▸ On ▸ OnClick := ▸ btnOkC ▸ btnOkClick; / OnClick := ni ▸ nil; /
      btnNew := TButton.Create( ▸ Self); / btnNew. ▸ On ▸ OnClick := ▸ btnOkClick; }

    /// <summary>Nach "btnOk." stehen die Member der Schaltfläche mit dem Ereignis OnClick, keine lokalen
    /// Variablen und keine Schlüsselwörter.</summary>
    [Test]
    procedure S9OnClickIsOfferedBehindTheButton;
    /// <summary>Bei On steht OnClick vorn; Übernehmen ergibt OnClick.</summary>
    [Test]
    procedure S9OnClickLeadsForOn;
    /// <summary>Rechts von "btnOk.OnClick := " stehen die Methoden des Formulars, die zu TNotifyEvent passen
    /// (FormCreate, btnOkClick, btnCancelClick), und keine Methode mit anderer Signatur, keine lokale Variable,
    /// keine Komponente, als Schlüsselwort nur nil.</summary>
    [Test]
    procedure S9OnlyFittingMethodsFollowTheAssignment;
    /// <summary>Die passenden Methoden sind Methoden, passen zur linken Seite (data.fits) und nennen TNotifyEvent
    /// als erwarteten Typ.</summary>
    [Test]
    procedure S9FittingMethodsAreMarked;
    /// <summary>Rechts von "btnOk.OnClick := " steht die Methode vorn, die nach Komponente und Ereignis heißt:
    /// btnOkClick.</summary>
    [Test]
    procedure S9HandlerOfTheButtonLeads;
    /// <summary>Hinter dem Handler der Komponente stehen die übrigen passenden Methoden in der Reihenfolge der
    /// Deklaration: btnOkClick, FormCreate, btnCancelClick.</summary>
    [Test]
    procedure S9OtherFittingMethodsFollowInDeclarationOrder;
    /// <summary>Bei "btnCancel.OnClick := " steht btnCancelClick vorn, auch wenn es zuletzt deklariert ist.</summary>
    [Test]
    procedure S9HandlerOfTheOtherButtonLeads;
    /// <summary>Für die zur Laufzeit erzeugte Schaltfläche gibt es keinen Handler btnNewClick: Die passenden
    /// Methoden stehen in der Reihenfolge der Deklaration.</summary>
    [Test]
    procedure S9WithoutHandlerTheDeclarationOrderStays;
    /// <summary>An letzter Stelle steht das Angebot, eine neue Methode anzulegen: btnOkClick2 (btnOkClick gibt es
    /// schon), mit Deklaration und leerem Rumpf.</summary>
    [Test]
    procedure S9NewMethodIsOfferedLast;
    /// <summary>Beim Tippen (btn, btnOkC) bleibt btnOkClick in der Antwort; Übernehmen ergibt den Namen ohne
    /// weitere Änderungen.</summary>
    [Test]
    procedure S9HandlerIsOfferedWhileTyping;
    /// <summary>Rechts von "OnClick := " wird auch nil angeboten, bei ni ebenso: Ein Ereignis lässt sich lösen.
    /// </summary>
    [Test]
    procedure S9NilIsOfferedForTheEvent;
    /// <summary>nil steht hinter den passenden Methoden und direkt vor der neuen Methode, als Schlüsselwort, das
    /// zum Ereignis passt (data.fits, TNotifyEvent), und setzt nur nil ein.</summary>
    [Test]
    procedure S9NilStandsBeforeTheNewMethod;
    /// <summary>Auch beim eigenen Ereignis des Formulars ("OnClick := ") stehen die passenden Methoden und keine
    /// andere.</summary>
    [Test]
    procedure S9OwnEventOffersTheFittingMethods;
    /// <summary>Die neue Methode für das eigene Ereignis des Formulars heißt wie in Delphi FormClick, nicht nach der
    /// Klasse (frmOrderListClick); ebenso nach "Self.".</summary>
    [Test]
    procedure S9NewMethodOfTheFormIsNamedFormClick;
    /// <summary>Beim eigenen OnCreate steht FormCreate vorn.</summary>
    [Test]
    procedure S9FormCreateLeadsForOnCreate;
    /// <summary>Die zur Laufzeit erzeugte Schaltfläche zeigt nach dem Punkt ihr Ereignis OnClick, bei On steht es
    /// vorn.</summary>
    [Test]
    procedure S9EventOfTheRuntimeComponentIsOffered;
    /// <summary>Rechts von "btnNew.OnClick := " stehen dieselben passenden Methoden und keine andere.</summary>
    [Test]
    procedure S9RuntimeComponentOffersTheFittingMethods;
    /// <summary>Die neue Methode für die zur Laufzeit erzeugte Schaltfläche heißt nach ihr: btnNewClick.</summary>
    [Test]
    procedure S9NewMethodIsNamedAfterTheRuntimeComponent;
    /// <summary>Nach "TButton.Create(" zeigt die Parameterhilfe den Konstruktor mit dem Parameter AOwner.</summary>
    [Test]
    procedure S9ParameterHelpShowsTheConstructor;
    /// <summary>Das Semikolon hinter der Zuweisung bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure S9SemicolonBringsNoEntries;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Configuration.Contract;

const
  // CompletionItemKind des LSP.
  cKindMethod = 2;
  cKindKeyword = 14;
  cKindSnippet = 15;
  cKindEnumMember = 20;
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

  /// <summary>Werte von TAlign in der Reihenfolge der Deklaration.</summary>
  cAlignValues: array[0..6] of string = ('alNone', 'alTop', 'alBottom', 'alLeft', 'alRight', 'alClient',
    'alCustom');
  cAlignNames = 'alNone alTop alBottom alLeft alRight alClient alCustom';
  /// <summary>Werte von TAnchorKind in der Reihenfolge der Deklaration.</summary>
  cAnchorNames = 'akLeft akTop akRight akBottom';
  /// <summary>Werte von TOrderKind in der Reihenfolge der Deklaration.</summary>
  cKindValues: array[0..2] of string = ('okOffer', 'okOrder', 'okInvoice');
  cKindNames = 'okOffer okOrder okInvoice';
  /// <summary>Methoden des Formulars, die zu TNotifyEvent passen.</summary>
  cFittingHandlers: array[0..2] of string = ('FormCreate', 'btnOkClick', 'btnCancelClick');
  /// <summary>Methoden des Formulars und seiner Vorfahren mit anderer Signatur.</summary>
  cOtherMethods: array[0..5] of string = ('edtFilterKeyPress', 'IsReady', 'Refresh', 'Close', 'Hide', 'Free');
  /// <summary>Lokale Variablen von FormCreate.</summary>
  cLocals: array[0..5] of string = ('i', 'item', 'List', 'x', 'Kind', 'btnNew');
  /// <summary>Komponenten des Formulars.</summary>
  cComponents: array[0..3] of string = ('edtFilter', 'btnOk', 'btnCancel', 'qry');
  /// <summary>S9: Ereignis der zweiten Schaltfläche, eigenes OnCreate und eigenes Ereignis nach "Self.".</summary>
  cS9CancelAssign = '  btnCancel.OnClick := ';
  cS9OwnCreate = '  OnCreate := ';
  cS9SelfAssign = '  Self.OnClick := ';
  /// <summary>Member der Abfrage, die einen Wahrheitswert liefern.</summary>
  cQueryBooleans: array[0..3] of string = ('IsEmpty', 'Active', 'Bof', 'Eof');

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

/// <summary>Der Eintrag bringt weitere Änderungen mit, etwa Deklaration und Rumpf einer neuen Methode.</summary>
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
    if Fits(ItemAt(AReply, mIndex)) then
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
    if not Fits(ItemAt(AReply, mIndex)) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := ReplyCount(AReply);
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

/// <summary>Die ersten ACount labels ohne die Einträge, die eine Aktion sind (data.action), durch Leerzeichen
/// getrennt.</summary>
function NamesWithoutActions(AReply: TJSONObject; ACount: Integer): string;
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
    if TextOf(ItemAt(AReply, mIndex), 'data.action') = '' then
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

/// <summary>Stelle des ersten gewöhnlichen Eintrags: weder Aufzählungswert noch Aktion; Zahl der Einträge ohne.
/// </summary>
function FirstOrdinary(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if (ReplyKind(AReply, mIndex) <> cKindEnumMember) and (TextOf(ItemAt(AReply, mIndex), 'data.action') = '') then
    begin
      Exit(mIndex);
    end;
  end;
  Result := ReplyCount(AReply);
end;

/// <summary>Der Stand als Text für Meldungen: die Zeile des Cursors hinter ATyped im Rumpf.</summary>
function Where(const ATyped: string): string;
begin
  Result := '"' + TSituationServer.LineOf(TSituation2Server.InBody(ATyped)) + '"';
end;

function Esc(const AText: string): string;
begin
  Result := AText.Replace(#13, '\r').Replace(#10, '\n');
end;

{ TCompletionTypingSituations2Tests }

procedure TCompletionTypingSituations2Tests.WarmUpFirstUse;
var
  mSettings: TCompletionSettings;
begin
  Setup;
  try
    Ask(cS6Fo);
    Ask(cS6ListDot, '.');
    Ask(cS6Co);
    Ask(cS6InI);
    Ask(cS6WhileDot, '.');
    Ask(cS6BodyNext, ';');
    Ask(cS7If);
    Ask(cS7As);
    Ask(cS7Paren, '(');
    Ask(cS7Th);
    Ask(cS7El);
    Ask(cS8Assign);
    Ask(cS8AlC);
    Ask(cS8Branch);
    Ask(cS8Branch2);
    Ask(cS8SetOpen, '[');
    Ask(cS8SetSecond);
    Ask(cS8Compare);
    Ask(cS9Dot, '.');
    Ask(cS9Assign);
    Ask(cS9Ni);
    Ask(cS9NewAssign);
    AskHelp(cS7Open);
    AskHelp(cS9NewCreate);
    SignatureState(FHelp);
    ActiveSignatureLabel(FHelp);
    ActiveParameterText(FHelp);
    mSettings := TCompletionSettings.Default;
    mSettings.PostfixTemplates := False;
    FServer.Settings := mSettings;
    Ask(cS9Dot, '.');
    FirstOfNames(FReply, cLocals);
    FirstMissing(FReply, cFittingHandlers);
    FirstOfKind(FReply, cKindKeyword);
    IndexOfKind(FReply, 'for', cKindKeyword);
    LastFitting(FReply);
    FirstUnfitting(FReply);
    FirstOrdinary(FReply);
    NamesWithoutActions(FReply, cShown);
    ItemWithAction(FReply, 'create');
    MoreEditsText(ItemAt(FReply, 0));
    InsertedText(ItemAt(FReply, 0));
    TextOf(ItemAt(FReply, 0), 'data.expected');
    ReplyHead(FReply, cShown);
    ReplyNames(FReply, cShown);
    Esc(cEol);
    Where(cS9Done);
  finally
    TearDown;
  end;
end;

procedure TCompletionTypingSituations2Tests.Setup;
begin
  FReply := nil;
  FHelp := nil;
  FServer := TSituation2Server.Create;
end;

procedure TCompletionTypingSituations2Tests.TearDown;
begin
  FreeAndNil(FReply);
  FreeAndNil(FHelp);
  FreeAndNil(FServer);
end;

function TCompletionTypingSituations2Tests.Ask(const ATyped, ATrigger: string): TJSONObject;
begin
  FreeAndNil(FReply);
  FReply := FServer.Complete(TSituation2Server.InBody(ATyped), ATrigger);
  Result := FReply;
end;

function TCompletionTypingSituations2Tests.AskHelp(const ATyped: string): TJSONObject;
begin
  FreeAndNil(FHelp);
  FHelp := FServer.Signature(TSituation2Server.InBody(ATyped));
  Result := FHelp;
end;

procedure TCompletionTypingSituations2Tests.Offers(const ATyped, ALabel: string; AKind: Integer);
var
  mReply: TJSONObject;
begin
  mReply := Ask(ATyped);
  Assert.IsTrue(IndexOfKind(mReply, ALabel, AKind) >= 0,
    Format('%s: %s/%d angeboten; %s', [Where(ATyped), ALabel, AKind, ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations2Tests.OffersKeyword(const ATyped, AWord: string);
begin
  Offers(ATyped, AWord, cKindKeyword);
end;

procedure TCompletionTypingSituations2Tests.Leads(const ATyped, ALabel: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(ATyped);
  Assert.AreEqual(ALabel, ReplyLabel(mReply, 0), Format('%s: %s vorn (steht an Stelle %d); %s', [Where(ATyped),
    ALabel, ReplyIndexOf(mReply, ALabel), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations2Tests.BringsNothing(const ATyped, ATrigger: string);
var
  mReply: TJSONObject;
begin
  mReply := Ask(ATyped, ATrigger);
  Assert.AreEqual(0, ReplyCount(mReply),
    Format('%s, Auslöser "%s": %s', [Where(ATyped), ATrigger, ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations2Tests.HelpShows(const ATyped, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
var
  mHelp: TJSONObject;
begin
  mHelp := AskHelp(ATyped);
  Assert.IsNotNull(mHelp, Where(ATyped) + ': Parameterhilfe von ' + ARoutine);
  Assert.IsTrue(ActiveSignatureLabel(mHelp).Contains(ARoutine + '('),
    Where(ATyped) + ': Signatur von ' + ARoutine + '; ' + SignatureState(mHelp));
  Assert.AreEqual(AParameter, mHelp.GetValue<Integer>('activeParameter', -1),
    Where(ATyped) + ': aktiver Parameter; ' + SignatureState(mHelp));
  Assert.IsTrue(ActiveParameterText(mHelp).Contains(AParameterPart),
    Where(ATyped) + ': Parameter mit "' + AParameterPart + '"; ' + SignatureState(mHelp));
end;

procedure TCompletionTypingSituations2Tests.OffersOnlyFittingHandlers(const ATyped: string);
var
  mReply: TJSONObject;
  mIndex: Integer;
begin
  mReply := Ask(ATyped);
  Assert.AreEqual('', FirstMissing(mReply, cFittingHandlers),
    Where(ATyped) + ': alle passenden Methoden; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cOtherMethods),
    Where(ATyped) + ': keine Methode mit anderer Signatur; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cLocals),
    Where(ATyped) + ': keine lokale Variable; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cComponents),
    Where(ATyped) + ': keine Komponente; ' + ReplyHead(mReply, cShown));
  // Als Schlüsselwort nur nil (S9): ein Ereignis lässt sich lösen.
  for mIndex := 0 to ReplyCount(mReply) - 1 do
  begin
    if ReplyKind(mReply, mIndex) = cKindKeyword then
    begin
      Assert.AreEqual('nil', ReplyLabel(mReply, mIndex),
        Where(ATyped) + ': als Schlüsselwort nur nil; ' + ReplyHead(mReply, cShown));
    end;
  end;
end;

procedure TCompletionTypingSituations2Tests.StagesBuildTheTypedLines;
begin
  Assert.AreEqual('  for i := 0 to List.Count - 1 do', cS6ForDone, 'S6, Zählschleife');
  Assert.AreEqual('  for item in List do', cS6InDone, 'S6, Schleife über eine Sammlung');
  Assert.AreEqual(
    '  while not qry.Eof do' + cEol +
    '  begin' + cEol +
    '    qry.Next;' + cEol +
    '  end;',
    cS6WhileDone, 'S6, Schleife mit Bedingung');
  Assert.AreEqual(
    '  if Assigned(x) and (x.Count > 0) then' + cEol +
    '    x.Clear' + cEol +
    '  else' + cEol +
    '    Close;',
    cS7Done, 'S7, zeichengenau');
  Assert.AreEqual(
    '  if not FLoaded then' + cEol +
    '  begin' + cEol +
    '    Close;' + cEol +
    '  end;',
    cS7NotDone, 'S7, verneint mit Block');
  Assert.AreEqual('  if FLoaded or ', cS7Or, 'S7, zweite Bedingung');
  Assert.AreEqual('  Align := alClient;', cS8AssignDone, 'S8, Zuweisung');
  Assert.AreEqual(
    '  case Kind of' + cEol +
    '    okOffer: Close;' + cEol +
    '  end;',
    cS8CaseDone, 'S8, Fallunterscheidung');
  Assert.AreEqual('  Anchors := [akLeft, akTop];', cS8SetDone, 'S8, Menge');
  Assert.AreEqual('  if Align = alClient then', cS8CompareDone, 'S8, Vergleich');
  Assert.AreEqual('  btnOk.OnClick := btnOkClick;', cS9Done, 'S9, Komponente des Formulars');
  Assert.AreEqual('  OnClick := nil;', cS9NilDone, 'S9, Ereignis lösen');
  Assert.AreEqual(
    '  btnNew := TButton.Create(Self);' + cEol +
    '  btnNew.OnClick := btnOkClick;',
    cS9NewDone, 'S9, zur Laufzeit erzeugte Komponente');
  Assert.AreEqual('  for i := 0 to List.Co', TSituationServer.LineOf(TSituation2Server.InBody(cS6Co)),
    'Zeile des Cursors');
  Assert.AreEqual('    qry.Ne', TSituationServer.LineOf(TSituation2Server.InBody(cS6BodyNe)), 'Zeile des Cursors');
  // Der Rumpf gehört zur Methode des Formulars, unter der getippten Stelle steht ihr "end;".
  Assert.IsTrue(TSituation2Server.InBody(cS6Fo).Contains(cListBodyHead), 'Kopf der Methode');
  Assert.IsTrue(TSituation2Server.InBody(cS6Fo).Contains(cS6Fo + cCursor + cEol + 'end;'), 'end; darunter');
end;

{ S6 }

procedure TCompletionTypingSituations2Tests.S6ForIsOfferedAsKeyword;
begin
  OffersKeyword('  f', 'for');
  OffersKeyword(cS6Fo, 'for');
  OffersKeyword('  for', 'for');
end;

procedure TCompletionTypingSituations2Tests.S6ForLeadsForFo;
begin
  Leads(cS6Fo, 'for');
end;

procedure TCompletionTypingSituations2Tests.S6TodayRoutinesPrecedeForForFo;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6Fo);
  Assert.AreEqual('Format FormCreate Vcl.Forms for frmOrderList TForm TypeInfo', ReplyNames(mReply, MaxInt),
    Where(cS6Fo));
  mReply := Ask(cS6Fo + 'r');
  Assert.AreEqual('for', ReplyLabel(mReply, 0), Where(cS6Fo + 'r') + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S6LoopVariablesAreOfferedAfterFor;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6For);
  Assert.AreEqual('', FirstMissing(mReply, ['i', 'item']),
    Where(cS6For) + ': lokale Variablen; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S6LoopVariableLeadsForI;
begin
  Leads(cS6ForI, 'i');
end;

procedure TCompletionTypingSituations2Tests.S6ToIsOfferedBehindTheStartValue;
begin
  OffersKeyword(cS6T, 'to');
  OffersKeyword(cS6Start + 'to', 'to');
end;

procedure TCompletionTypingSituations2Tests.S6ToLeadsForT;
begin
  Leads(cS6T, 'to');
end;

procedure TCompletionTypingSituations2Tests.S6TodayIdentifiersPrecedeToForT;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6T);
  Assert.AreEqual('Tag Trim Text True TEdit TForm Trunc TField', ReplyNames(mReply, 8), Where(cS6T));
  Assert.AreEqual(30, ReplyIndexOf(mReply, 'to'), Where(cS6T) + ': Stelle von to');
  mReply := Ask(cS6T + 'o');
  Assert.AreEqual('to', ReplyLabel(mReply, 0), Where(cS6T + 'o') + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S6ListLeadsAsEndValue;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6To);
  Assert.IsTrue(ReplyIndexOf(mReply, 'List') >= 0, Where(cS6To) + ': List angeboten; ' + ReplyHead(mReply, cShown));
  Leads(cS6ToLi, 'List');
end;

procedure TCompletionTypingSituations2Tests.S6CountIsOfferedBehindTheList;

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
  begin
    mReply := Ask(cS6ListDot, ATrigger);
    Assert.IsTrue(ReplyIndexOf(mReply, 'Count') >= 0, AHow + ': Count angeboten; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfNames(mReply, cLocals), AHow + ': keine lokale Variable; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), AHow + ': kein Schlüsselwort');
  end;

begin
  Check('.', 'nach dem Punkt');
  Check('', 'mit Strg+Leertaste');
end;

procedure TCompletionTypingSituations2Tests.S6CountLeadsForCo;
var
  mReply: TJSONObject;
begin
  Leads(cS6Co, 'Count');
  mReply := Ask(cS6Co);
  Assert.AreEqual('Count', InsertedText(ReplyItem(mReply, 'Count')), 'eingesetzter Text');
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'Count')), 'keine weiteren Änderungen');
end;

procedure TCompletionTypingSituations2Tests.S6DoIsOfferedAtTheEndOfTheHead;
begin
  OffersKeyword(cS6D, 'do');
  OffersKeyword(cS6ForDone, 'do');
  OffersKeyword(cS6InD, 'do');
  OffersKeyword(cS6WhileD, 'do');
end;

procedure TCompletionTypingSituations2Tests.S6DoLeadsForD;
begin
  Leads(cS6D, 'do');
end;

procedure TCompletionTypingSituations2Tests.S6TodayIdentifiersPrecedeDoForD;
begin
  Assert.AreEqual('Dec Delete Double Destroy Default Dispose Data.DB Data.SqlExpr do div downto TDataSet',
    ReplyNames(Ask(cS6D), 12), Where(cS6D));
end;

procedure TCompletionTypingSituations2Tests.S6ElementVariableLeadsForIt;
begin
  Leads(cS6InIt, 'item');
end;

procedure TCompletionTypingSituations2Tests.S6InIsOfferedBehindTheElementVariable;
begin
  OffersKeyword(cS6InI, 'in');
  OffersKeyword(cS6InItem + 'in', 'in');
end;

procedure TCompletionTypingSituations2Tests.S6InLeadsBehindTheElementVariable;
begin
  Leads(cS6InI, 'in');
end;

procedure TCompletionTypingSituations2Tests.S6TodayIdentifiersPrecedeInBehindTheElementVariable;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6InI);
  Assert.AreEqual('i Inc Int item Int64', ReplyNames(mReply, 5), Where(cS6InI));
  Assert.AreEqual(15, ReplyIndexOf(mReply, 'in'), Where(cS6InI) + ': Stelle von in');
  mReply := Ask(cS6InI + 'n');
  Assert.AreEqual('in', ReplyLabel(mReply, 0), Where(cS6InI + 'n') + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S6CollectionLeadsAfterIn;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6In);
  Assert.IsTrue(ReplyIndexOf(mReply, 'List') >= 0, Where(cS6In) + ': List angeboten; ' + ReplyHead(mReply, cShown));
  Leads(cS6InLi, 'List');
end;

procedure TCompletionTypingSituations2Tests.S6WhileLeadsForWh;
begin
  OffersKeyword('  w', 'while');
  OffersKeyword(cS6Wh, 'while');
  Leads(cS6Wh, 'while');
end;

procedure TCompletionTypingSituations2Tests.S6NotIsOfferedInTheCondition;
begin
  OffersKeyword(cS6WhileN, 'not');
  OffersKeyword(cS6While + 'not', 'not');
end;

procedure TCompletionTypingSituations2Tests.S6QueryLeadsAfterNot;
begin
  Leads(cS6WhileQ, 'qry');
end;

procedure TCompletionTypingSituations2Tests.S6EofIsOfferedBehindTheQuery;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6WhileDot, '.');
  Assert.AreEqual('', FirstMissing(mReply, cQueryBooleans),
    Where(cS6WhileDot) + ': Eof und die übrigen Wahrheitswerte; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'Next') >= 0, 'auch Next; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cLocals), 'keine lokale Variable; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), 'kein Schlüsselwort');
end;

procedure TCompletionTypingSituations2Tests.S6BooleanMembersLeadInTheCondition;
var
  mReply: TJSONObject;
  mName: string;
begin
  mReply := Ask(cS6WhileDot, '.');
  for mName in cQueryBooleans do
  begin
    Assert.IsTrue(Fits(ReplyItem(mReply, mName)), mName + ': passt zu Boolean; ' + ReplyHead(mReply, cShown));
  end;
  Assert.IsTrue(Fits(ItemAt(mReply, 0)),
    Where(cS6WhileDot) + ': der erste Member liefert einen Wahrheitswert; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(LastFitting(mReply) < FirstUnfitting(mReply),
    Format('%s: passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [
    Where(cS6WhileDot), LastFitting(mReply), FirstUnfitting(mReply), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations2Tests.S6EofLeadsForEo;
var
  mReply: TJSONObject;
begin
  Leads(cS6WhileEo, 'Eof');
  mReply := Ask(cS6WhileEo);
  Assert.AreEqual('Eof', InsertedText(ReplyItem(mReply, 'Eof')), 'eingesetzter Text');
end;

procedure TCompletionTypingSituations2Tests.S6NextLeadsInTheLoopBody;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS6BodyDot, '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Next') >= 0,
    Where(cS6BodyDot) + ': Next angeboten; ' + ReplyHead(mReply, cShown));
  Leads(cS6BodyNe, 'Next');
  mReply := Ask(cS6BodyNe);
  Assert.AreEqual('Next', InsertedText(ReplyItem(mReply, 'Next')), 'eingesetzter Text');
end;

procedure TCompletionTypingSituations2Tests.S6SemicolonBringsNoEntries;
begin
  BringsNothing(cS6BodyNext, ';');
end;

procedure TCompletionTypingSituations2Tests.S6EndIsOfferedBehindTheLoopBody;
begin
  OffersKeyword(cS6WhileEn, 'end');
end;

{ S7 }

procedure TCompletionTypingSituations2Tests.S7IfIsOfferedAsKeyword;
begin
  OffersKeyword(cS7I, 'if');
  OffersKeyword(cS7IfWord, 'if');
end;

procedure TCompletionTypingSituations2Tests.S7IfLeadsForTheWholeWord;
begin
  Leads(cS7IfWord, 'if');
end;

procedure TCompletionTypingSituations2Tests.S7BooleanEntriesLeadAfterIf;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS7If);
  Assert.IsTrue(Fits(ReplyItem(mReply, 'FLoaded')),
    Where(cS7If) + ': FLoaded passt zu Boolean; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(Fits(ItemAt(mReply, 0)),
    Where(cS7If) + ': der erste Eintrag liefert einen Wahrheitswert; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(LastFitting(mReply) < FirstUnfitting(mReply),
    Format('%s: passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [Where(cS7If),
    LastFitting(mReply), FirstUnfitting(mReply), ReplyHead(mReply, cShown)]));
end;

procedure TCompletionTypingSituations2Tests.S7AssignedIsOfferedForAs;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS7If + 'A');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Assigned') >= 0, 'bei A: Assigned angeboten; ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS7As);
  Assert.IsTrue(ReplyIndexOf(mReply, 'Assigned') >= 0, 'bei As: Assigned angeboten; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S7AssignedLeadsForAs;
begin
  Leads(cS7As, 'Assigned');
end;

procedure TCompletionTypingSituations2Tests.S7ParameterHelpShowsAssigned;
begin
  HelpShows(cS7Open, 'Assigned', 0, 'P');
  HelpShows(cS7Arg, 'Assigned', 0, 'P');
end;

procedure TCompletionTypingSituations2Tests.S7LocalLeadsAsArgument;
begin
  Leads(cS7Arg, 'x');
end;

procedure TCompletionTypingSituations2Tests.S7AndIsOfferedBehindTheFirstCondition;
begin
  OffersKeyword(cS7First + 'a', 'and');
  OffersKeyword(cS7An, 'and');
  OffersKeyword(cS7First + 'and', 'and');
end;

procedure TCompletionTypingSituations2Tests.S7AndLeadsForAn;
begin
  Leads(cS7An, 'and');
end;

procedure TCompletionTypingSituations2Tests.S7TodayIdentifiersPrecedeAndForAn;
begin
  Assert.AreEqual('Anchors AnsiChar AnsiString and alNone', ReplyNames(Ask(cS7An), 5), Where(cS7An));
  Assert.AreEqual('and FreeAndNil TypeHandle', ReplyNames(Ask(cS7An + 'd'), MaxInt), Where(cS7An + 'd'));
end;

procedure TCompletionTypingSituations2Tests.S7OpenParenBringsNoEntries;
begin
  BringsNothing(cS7Paren, '(');
  BringsNothing(cS7Open, '(');
end;

procedure TCompletionTypingSituations2Tests.S7MembersOfTheLocalInTheParenthesis;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS7XDot, '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Count') >= 0,
    Where(cS7XDot) + ': Count angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cLocals), 'keine lokale Variable; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), 'kein Schlüsselwort');
  Leads(cS7XCo, 'Count');
end;

procedure TCompletionTypingSituations2Tests.S7ThenIsOfferedBehindTheCondition;
begin
  OffersKeyword(cS7Condition + 't', 'then');
  OffersKeyword(cS7Th, 'then');
  OffersKeyword(cS7Condition + 'then', 'then');
end;

procedure TCompletionTypingSituations2Tests.S7ThenLeadsForTh;
begin
  Leads(cS7Th, 'then');
end;

procedure TCompletionTypingSituations2Tests.S7ElseIsOfferedAfterTheThenBranch;
begin
  OffersKeyword(cS7Line2 + '  e', 'else');
  OffersKeyword(cS7El, 'else');
  OffersKeyword(cS7Line2 + '  else', 'else');
end;

procedure TCompletionTypingSituations2Tests.S7ElseLeadsForEl;
begin
  Leads(cS7El, 'else');
end;

procedure TCompletionTypingSituations2Tests.S7NotIsOfferedAfterIf;
begin
  OffersKeyword(cS7IfN, 'not');
  OffersKeyword(cS7If + 'not', 'not');
end;

procedure TCompletionTypingSituations2Tests.S7BooleanFieldLeadsAfterNot;
begin
  Leads(cS7IfNotF, 'FLoaded');
end;

procedure TCompletionTypingSituations2Tests.S7TodayFalsePrecedesTheBooleanField;
begin
  Assert.AreEqual('False FLoaded FileExists Eof', ReplyNames(Ask(cS7IfNotF), 4), Where(cS7IfNotF));
end;

procedure TCompletionTypingSituations2Tests.S7OrIsOfferedBehindACondition;
begin
  OffersKeyword(cS7O, 'or');
  OffersKeyword(cS7If + 'FLoaded or', 'or');
end;

procedure TCompletionTypingSituations2Tests.S7BeginLeadsForBe;
begin
  OffersKeyword(cS7NotLine1 + '  b', 'begin');
  OffersKeyword(cS7Be, 'begin');
  Leads(cS7Be, 'begin');
end;

procedure TCompletionTypingSituations2Tests.S7EndLeadsForEn;
begin
  OffersKeyword(cS7En, 'end');
  Leads(cS7En, 'end');
end;

procedure TCompletionTypingSituations2Tests.S7TodayEnabledPrecedesEndForEn;
begin
  Assert.AreEqual('Enabled end TStringsEnumerator Sender', ReplyNames(Ask(cS7En), 4), Where(cS7En));
end;

procedure TCompletionTypingSituations2Tests.S7SemicolonBringsNoEntries;
begin
  BringsNothing(cS7Done, ';');
end;

{ S8 }

procedure TCompletionTypingSituations2Tests.S8AlignIsOfferedForAl;
var
  mReply: TJSONObject;
begin
  mReply := Ask('  A');
  Assert.IsTrue(ReplyIndexOf(mReply, 'Align') >= 0, 'bei A: Align angeboten; ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS8Al);
  Assert.IsTrue(ReplyIndexOf(mReply, 'Align') >= 0, 'bei Al: Align angeboten; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S8AlignLeadsForAl;
begin
  Leads(cS8Al, 'Align');
end;

procedure TCompletionTypingSituations2Tests.S8ValuesOfTheEnumLeadAfterTheAssignment;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8Assign);
  Assert.AreEqual(cAlignNames, ReplyNames(mReply, Length(cAlignValues)),
    Where(cS8Assign) + ': ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S8ValuesOfTheEnumAreMarkedAsFitting;
var
  mReply, mItem: TJSONObject;
  mName: string;
begin
  mReply := Ask(cS8Assign);
  for mName in cAlignValues do
  begin
    mItem := ReplyItem(mReply, mName);
    Assert.IsNotNull(mItem, mName + ' angeboten; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual(cKindEnumMember, mItem.GetValue<Integer>('kind', 0), mName + ': Wert einer Aufzählung');
    Assert.IsTrue(Fits(mItem), mName + ': passt zur linken Seite');
    Assert.AreEqual('TAlign', TextOf(mItem, 'data.expected'), mName + ': erwarteter Typ');
  end;
end;

procedure TCompletionTypingSituations2Tests.S8AlClientLeadsForAlC;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8AlC);
  Assert.AreEqual('alClient', ReplyLabel(mReply, 0), Where(cS8AlC) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('alCustom', ReplyLabel(mReply, 1), Where(cS8AlC) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('alClient', InsertedText(ReplyItem(mReply, 'alClient')), 'eingesetzter Text');
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'alClient')), 'keine weiteren Änderungen');
end;

procedure TCompletionTypingSituations2Tests.S8CaseIsOfferedAsKeyword;
begin
  OffersKeyword('  c', 'case');
  OffersKeyword(cS8Ca, 'case');
  OffersKeyword('  case', 'case');
end;

procedure TCompletionTypingSituations2Tests.S8CaseLeadsForCa;
begin
  Leads(cS8Ca, 'case');
end;

procedure TCompletionTypingSituations2Tests.S8TodayIdentifiersPrecedeCaseForCa;
begin
  Assert.AreEqual('Caption Cardinal case btnCancel btnCancelClick Concat Truncate', ReplyNames(Ask(cS8Ca), MaxInt),
    Where(cS8Ca));
end;

procedure TCompletionTypingSituations2Tests.S8SelectorLeadsAfterCase;
begin
  Leads(cS8CaseK, 'Kind');
end;

procedure TCompletionTypingSituations2Tests.S8OfIsOfferedBehindTheSelector;
begin
  OffersKeyword(cS8CaseO, 'of');
  OffersKeyword(cS8CaseKind + 'of', 'of');
end;

procedure TCompletionTypingSituations2Tests.S8OfLeadsBehindTheSelector;
begin
  Leads(cS8CaseO, 'of');
end;

procedure TCompletionTypingSituations2Tests.S8TodayIdentifiersPrecedeOfBehindTheSelector;
begin
  Assert.AreEqual('Odd Ord OnClick okOffer okOrder OnCreate okInvoice OpenString OleVariant of on or',
    ReplyNames(Ask(cS8CaseO), 12), Where(cS8CaseO));
end;

procedure TCompletionTypingSituations2Tests.S8BranchOffersTheValuesOfTheSelector;
var
  mReply: TJSONObject;
  mName: string;
begin
  mReply := Ask(cS8Branch);
  Assert.AreEqual(cKindNames, NamesWithoutActions(mReply, Length(cKindValues)),
    'am Anfang des Zweigs: ' + ReplyHead(mReply, cShown));
  for mName in cKindValues do
  begin
    Assert.IsTrue(IndexOfKind(mReply, mName, cKindEnumMember) >= 0, mName + ': Wert einer Aufzählung');
    Assert.IsTrue(Fits(ReplyItem(mReply, mName)), mName + ': passt zum Selektor');
  end;
end;

procedure TCompletionTypingSituations2Tests.S8BranchOffersToInsertAllValues;
var
  mReply, mItem: TJSONObject;
  mName: string;
begin
  mReply := Ask(cS8Branch);
  mItem := ItemWithAction(mReply, 'case');
  Assert.IsNotNull(mItem, 'Angebot, alle Zweige einzufügen; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ItemAt(mReply, 0) = mItem, 'steht an erster Stelle; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual(cKindSnippet, mItem.GetValue<Integer>('kind', 0), 'als Vorlage');
  for mName in cKindValues do
  begin
    Assert.IsTrue(InsertedText(mItem).Contains(mName), mName + ' im eingesetzten Text: ' + Esc(InsertedText(mItem)));
  end;
end;

procedure TCompletionTypingSituations2Tests.S8OkOfferLeadsForOk;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8BranchOk);
  Assert.AreEqual(cKindNames, NamesWithoutActions(mReply, Length(cKindValues)),
    Where(cS8BranchOk) + ': ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('okOffer', InsertedText(ReplyItem(mReply, 'okOffer')), 'eingesetzter Text');
end;

procedure TCompletionTypingSituations2Tests.S8SecondBranchOffersTheRemainingValues;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8Branch2);
  Assert.IsTrue(IndexOfKind(mReply, 'okOrder', cKindEnumMember) >= 0, 'okOrder; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(IndexOfKind(mReply, 'okInvoice', cKindEnumMember) >= 0, 'okInvoice; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'okOrder') < FirstOrdinary(mReply),
    'okOrder vor den gewöhnlichen Einträgen; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'okInvoice') < FirstOrdinary(mReply),
    'okInvoice vor den gewöhnlichen Einträgen; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S8UsedValueNoLongerLeadsInTheSecondBranch;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8Branch2);
  Assert.AreEqual('okOrder okInvoice', NamesWithoutActions(mReply, 2),
    'am Anfang des zweiten Zweigs: ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S8TodayTheUsedValueStaysInFrontInTheSecondBranch;
begin
  Assert.AreEqual('okOffer okOrder okInvoice Kind FKind', NamesWithoutActions(Ask(cS8Branch2), 5),
    'am Anfang des zweiten Zweigs');
end;

procedure TCompletionTypingSituations2Tests.S8SetBracketOffersOnlyTheValuesOfTheSet;

  procedure Check(const ATrigger, AHow: string);
  var
    mReply: TJSONObject;
    mIndex: Integer;
  begin
    mReply := Ask(cS8SetOpen, ATrigger);
    Assert.AreEqual(cAnchorNames, ReplyNames(mReply, MaxInt), AHow);
    for mIndex := 0 to ReplyCount(mReply) - 1 do
    begin
      Assert.AreEqual('TAnchorKind', TextOf(ItemAt(mReply, mIndex), 'data.setOf'),
        AHow + ': ' + ReplyLabel(mReply, mIndex) + ' ist ein Wert der Menge');
      Assert.IsFalse(Flag(ItemAt(mReply, mIndex), 'data.checked'),
        AHow + ': ' + ReplyLabel(mReply, mIndex) + ' ist noch nicht gesetzt');
    end;
  end;

begin
  Check('[', 'nach der Klammer');
  Check('', 'mit Strg+Leertaste');
end;

procedure TCompletionTypingSituations2Tests.S8SetMarksTheValueAlreadyThere;

  procedure Check(const ATyped: string);
  var
    mReply: TJSONObject;
  begin
    mReply := Ask(ATyped);
    Assert.AreEqual(cAnchorNames, ReplyNames(mReply, MaxInt), Where(ATyped));
    Assert.IsTrue(Flag(ReplyItem(mReply, 'akLeft'), 'data.checked'), Where(ATyped) + ': akLeft steht schon da');
    Assert.IsFalse(Flag(ReplyItem(mReply, 'akTop'), 'data.checked'), Where(ATyped) + ': akTop noch nicht');
  end;

begin
  Check(cS8SetFirst);
  Check(cS8SetSecond);
end;

procedure TCompletionTypingSituations2Tests.S8IndexBracketBringsNoEntries;
begin
  BringsNothing('  List[', '[');
end;

procedure TCompletionTypingSituations2Tests.S8ComparisonOffersTheValuesOfTheEnum;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS8Compare);
  Assert.AreEqual(cAlignNames, ReplyNames(mReply, Length(cAlignValues)),
    Where(cS8Compare) + ': ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS8CompareAl);
  Assert.AreEqual(cAlignNames, ReplyNames(mReply, Length(cAlignValues)),
    Where(cS8CompareAl) + ': ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(IndexOfKind(mReply, 'alClient', cKindEnumMember) >= 0, 'alClient als Wert einer Aufzählung');
end;

{ S9 }

procedure TCompletionTypingSituations2Tests.S9OnClickIsOfferedBehindTheButton;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS9Dot, '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'OnClick') >= 0,
    Where(cS9Dot) + ': OnClick angeboten; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ReplyIndexOf(mReply, 'Caption') >= 0, 'auch Caption; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cLocals), 'keine lokale Variable; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfKind(mReply, cKindKeyword), 'kein Schlüsselwort');
end;

procedure TCompletionTypingSituations2Tests.S9OnClickLeadsForOn;
var
  mReply: TJSONObject;
begin
  Leads(cS9On, 'OnClick');
  mReply := Ask(cS9On);
  Assert.AreEqual('OnClick', InsertedText(ReplyItem(mReply, 'OnClick')), 'eingesetzter Text');
end;

procedure TCompletionTypingSituations2Tests.S9OnlyFittingMethodsFollowTheAssignment;
begin
  OffersOnlyFittingHandlers(cS9Assign);
end;

procedure TCompletionTypingSituations2Tests.S9FittingMethodsAreMarked;
var
  mReply, mItem: TJSONObject;
  mName: string;
begin
  mReply := Ask(cS9Assign);
  for mName in cFittingHandlers do
  begin
    mItem := ReplyItem(mReply, mName);
    Assert.IsNotNull(mItem, mName + ' angeboten; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual(cKindMethod, mItem.GetValue<Integer>('kind', 0), mName + ': Methode');
    Assert.IsTrue(Fits(mItem), mName + ': passt zum Ereignis');
    Assert.AreEqual('TNotifyEvent', TextOf(mItem, 'data.expected'), mName + ': erwarteter Typ');
  end;
end;

procedure TCompletionTypingSituations2Tests.S9HandlerOfTheButtonLeads;
begin
  Leads(cS9Assign, 'btnOkClick');
end;

procedure TCompletionTypingSituations2Tests.S9OtherFittingMethodsFollowInDeclarationOrder;
begin
  Assert.AreEqual('btnOkClick FormCreate btnCancelClick', NamesWithoutActions(Ask(cS9Assign), 3),
    Where(cS9Assign));
end;

procedure TCompletionTypingSituations2Tests.S9HandlerOfTheOtherButtonLeads;
begin
  Leads(cS9CancelAssign, 'btnCancelClick');
  Assert.AreEqual('btnCancelClick FormCreate btnOkClick', NamesWithoutActions(FReply, 3), Where(cS9CancelAssign));
end;

procedure TCompletionTypingSituations2Tests.S9WithoutHandlerTheDeclarationOrderStays;
begin
  Assert.AreEqual('FormCreate btnOkClick btnCancelClick', NamesWithoutActions(Ask(cS9NewAssign), 3),
    Where(cS9NewAssign));
end;

procedure TCompletionTypingSituations2Tests.S9NewMethodIsOfferedLast;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(cS9Assign);
  mItem := ItemWithAction(mReply, 'create');
  Assert.IsNotNull(mItem, 'Angebot, eine neue Methode anzulegen; ' + ReplyHead(mReply, cShown));
  Assert.IsTrue(ItemAt(mReply, ReplyCount(mReply) - 1) = mItem,
    'steht an letzter Stelle; ' + ReplyNames(mReply, MaxInt));
  Assert.AreEqual('btnOkClick2', InsertedText(mItem), 'Name der neuen Methode');
  Assert.IsTrue(MoreEditsText(mItem).Contains('procedure TfrmOrderList.btnOkClick2(Sender: TObject)'),
    'legt den Rumpf an: ' + Esc(MoreEditsText(mItem)));
  Assert.IsTrue(MoreEditsText(mItem).Contains('procedure btnOkClick2(Sender: TObject);'),
    'legt die Deklaration an: ' + Esc(MoreEditsText(mItem)));
end;

procedure TCompletionTypingSituations2Tests.S9HandlerIsOfferedWhileTyping;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS9Btn);
  Assert.IsTrue(ReplyIndexOf(mReply, 'btnOkClick') >= 0,
    Where(cS9Btn) + ': btnOkClick angeboten; ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS9BtnOkC);
  Assert.IsTrue(ReplyIndexOf(mReply, 'btnOkClick') >= 0,
    Where(cS9BtnOkC) + ': btnOkClick angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('btnOkClick', InsertedText(ReplyItem(mReply, 'btnOkClick')), 'eingesetzter Text');
  Assert.IsFalse(HasMoreEdits(ReplyItem(mReply, 'btnOkClick')), 'keine weiteren Änderungen');
end;

procedure TCompletionTypingSituations2Tests.S9NilIsOfferedForTheEvent;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS9Own);
  Assert.IsTrue(ReplyIndexOf(mReply, 'nil') >= 0, Where(cS9Own) + ': nil angeboten; ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS9Ni);
  Assert.IsTrue(ReplyIndexOf(mReply, 'nil') >= 0, Where(cS9Ni) + ': nil angeboten; ' + ReplyHead(mReply, cShown));
  mReply := Ask(cS9Assign + 'ni');
  Assert.IsTrue(ReplyIndexOf(mReply, 'nil') >= 0,
    Where(cS9Assign + 'ni') + ': nil angeboten; ' + ReplyHead(mReply, cShown));
end;

procedure TCompletionTypingSituations2Tests.S9NilStandsBeforeTheNewMethod;
var
  mTyped: string;
  mReply, mItem: TJSONObject;
begin
  for mTyped in TArray<string>.Create(cS9Assign, cS9Own, cS9Ni) do
  begin
    mReply := Ask(mTyped);
    Assert.AreEqual(5, ReplyCount(mReply), Where(mTyped) + ': drei Methoden, nil und die neue Methode; ' +
      ReplyNames(mReply, MaxInt));
    Assert.AreEqual(3, ReplyIndexOf(mReply, 'nil'), Where(mTyped) + ': nil hinter den Methoden; ' +
      ReplyNames(mReply, MaxInt));
    Assert.IsTrue(ItemAt(mReply, 4) = ItemWithAction(mReply, 'create'),
      Where(mTyped) + ': die neue Methode zuletzt; ' + ReplyNames(mReply, MaxInt));
    mItem := ReplyItem(mReply, 'nil');
    Assert.AreEqual(cKindKeyword, mItem.GetValue<Integer>('kind', 0), Where(mTyped) + ': nil als Schlüsselwort');
    Assert.IsTrue(Fits(mItem), Where(mTyped) + ': nil passt zum Ereignis');
    Assert.AreEqual('TNotifyEvent', TextOf(mItem, 'data.expected'), Where(mTyped) + ': erwarteter Typ');
    Assert.AreEqual('nil', InsertedText(mItem), Where(mTyped) + ': eingesetzter Text');
    Assert.IsFalse(HasMoreEdits(mItem), Where(mTyped) + ': keine weiteren Änderungen');
  end;
end;

procedure TCompletionTypingSituations2Tests.S9OwnEventOffersTheFittingMethods;
begin
  OffersOnlyFittingHandlers(cS9Own);
end;

procedure TCompletionTypingSituations2Tests.S9NewMethodOfTheFormIsNamedFormClick;
var
  mTyped: string;
  mReply, mItem: TJSONObject;
begin
  for mTyped in TArray<string>.Create(cS9Own, cS9Ni, cS9SelfAssign) do
  begin
    mReply := Ask(mTyped);
    mItem := ItemWithAction(mReply, 'create');
    Assert.IsNotNull(mItem, Where(mTyped) + ': Angebot, eine neue Methode anzulegen; ' + ReplyHead(mReply, cShown));
    Assert.AreEqual('FormClick', InsertedText(mItem), Where(mTyped) + ': Name der neuen Methode');
    Assert.IsTrue(MoreEditsText(mItem).Contains('procedure TfrmOrderList.FormClick(Sender: TObject)'),
      Where(mTyped) + ': legt den Rumpf an: ' + Esc(MoreEditsText(mItem)));
  end;
end;

procedure TCompletionTypingSituations2Tests.S9FormCreateLeadsForOnCreate;
var
  mItem: TJSONObject;
begin
  Leads(cS9OwnCreate, 'FormCreate');
  mItem := ItemWithAction(FReply, 'create');
  Assert.IsNotNull(mItem, Where(cS9OwnCreate) + ': Angebot, eine neue Methode anzulegen');
  Assert.AreEqual('FormCreate2', InsertedText(mItem), Where(cS9OwnCreate) + ': Name der neuen Methode');
end;

procedure TCompletionTypingSituations2Tests.S9EventOfTheRuntimeComponentIsOffered;
var
  mReply: TJSONObject;
begin
  mReply := Ask(cS9NewDot, '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'OnClick') >= 0,
    Where(cS9NewDot) + ': OnClick angeboten; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('', FirstOfNames(mReply, cLocals), 'keine lokale Variable; ' + ReplyHead(mReply, cShown));
  Leads(cS9NewOn, 'OnClick');
end;

procedure TCompletionTypingSituations2Tests.S9RuntimeComponentOffersTheFittingMethods;
begin
  OffersOnlyFittingHandlers(cS9NewAssign);
end;

procedure TCompletionTypingSituations2Tests.S9NewMethodIsNamedAfterTheRuntimeComponent;
var
  mReply, mItem: TJSONObject;
begin
  mReply := Ask(cS9NewAssign);
  mItem := ItemWithAction(mReply, 'create');
  Assert.IsNotNull(mItem, 'Angebot, eine neue Methode anzulegen; ' + ReplyHead(mReply, cShown));
  Assert.AreEqual('btnNewClick', InsertedText(mItem), 'Name der neuen Methode');
end;

procedure TCompletionTypingSituations2Tests.S9ParameterHelpShowsTheConstructor;
begin
  HelpShows(cS9NewCreate, 'Create', 0, 'AOwner');
end;

procedure TCompletionTypingSituations2Tests.S9SemicolonBringsNoEntries;
begin
  BringsNothing(cS9Done, ';');
  BringsNothing(cS9NilDone, ';');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionTypingSituations2Tests);

end.
