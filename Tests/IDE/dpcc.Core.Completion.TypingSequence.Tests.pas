unit dpcc.Core.Completion.TypingSequence.Tests;

// Tippabfolge "var-Abschnitt und erste Zuweisung in einer Methode" auf der Ebene des Plugins, ohne IDE: was die
// Liste zeigt und vorwählt (Antwort des Servers → TDpccServerCompletionProvider.ItemsFromLsp →
// TDpccCompletionController mit den festen Einstellungen des Plugins), ob sie beim Tippen von selbst aufgeht
// (TDpccAutoOpen, TDpccTypingTracker) und was Übernehmen einsetzt (TDpccCompletionMatcher.CommitText).
// Text und Zwischenstände: dpcc.Common.Lsp.Completion.TypingSequence.Fixture. Die Antwort des Servers selbst prüft
// dpcc.Common.Lsp.Completion.TypingSequence.Tests.
// Stand nach der Installation (TDpccPluginSettings.Defaults): Schlüsselwörter an, Tippen öffnet die Liste nie
// (completion.autoMinChars = 0); sie kommt mit Strg+Leertaste. "Open" unten ist dieses Strg+Leertaste am
// Zwischenstand.
// Erwartungen des Entwicklers, die dpcc heute nicht erfüllt, bleiben als Test stehen und sind mit
// [Ignore('Befund: …')] stillgelegt; ein aktiver Test "…Today…" hält daneben fest, was heute geschieht.
// Zwei Regeln gelten über die Abfolge hinaus und haben eigene Tests ("Rule…"): Am Anfang einer Deklaration ist das
// Schlüsselwort vorgewählt, das mit dem Getippten beginnt; direkt nach ":=" stehen die Werte des erwarteten Typs
// vorn (Aufzählung, Boolean) und die Zielvariable hinter den übrigen passenden Einträgen.
// Dazu der gemeldete Text ("ReportedText…"): dieselbe Zuweisung als "  test := " in einer Unit mit Formulardatei.
// Die Komponenten zählen wie gewöhnliche Felder: markiert, aber nie vor den Werten des erwarteten Typs; vorn stehen
// sie nur, wenn ihr Name mit dem Getippten beginnt.
// Nicht hier prüfbar, weil es den Editor der IDE braucht: der Tastendruck selbst (Enter, Tab, Strg+Leertaste), das
// Einsetzen in den Text, der Einzug der IDE nach Enter und das Fenster der Liste. Vom Schließen der Liste sind nur
// die Regeln prüfbar (TDpccCloseRules.TrailingBlanks und PopupWord, in der Reihenfolge von Recheck des Plugins),
// nicht, was der Editor mit Zeile und Cursor tut.
// Das kurz aufgehende Fenster ("ReportedFlicker…"): Die Liste ist hinter "  test := " geöffnet, und der Editor nimmt
// das Leerzeichen am Zeilenende aus dem Puffer. Die Liste bleibt offen, der Wortanfang rückt auf das Zeilenende, und
// das Übernehmen setzt den Leerraum wieder davor. Zurückgehen und gelöschter Text schließen weiter.
// Der gemeldete Punkt ("ReportedDot…"): "  test." im Rumpf, darüber im var-Abschnitt eine unfertige Deklaration; die
// Vorlage var nach dem getippten v übernommen ("  test.v"; direkt nach dem Punkt stehen nur Member), dann Tab am
// einzigen Platzhalter. Prüfbar sind die Vorwahl (ein Member, nie eine Vorlage,
// solange es Member gibt), der eingesetzte Text mit seinem Platzhalter (TInsertedTemplate: wie
// TDpccEditorCompletionCommit.CommitPlaceholders ohne Editor) und das Modell des Modus (TDpccPlaceholderSession): Nach
// Tab gibt es keinen weiteren Platzhalter, die Endposition liegt am Zeilenende, der Text ist derselbe. Dass das
// Plugin am Ende des Modus nichts in den Puffer schreibt und die Undo-Liste nicht anfasst
// (TDpccEditorPlaceholders.Finish), zeigt nur der Editor der IDE.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Usage,
  dpcc.Common.Lsp.Completion.TypingSequence.Fixture;

const
  cFindingNewNameOpens =
    'Befund: mit eingeschaltetem Öffnen beim Tippen geht die Liste auch beim Namen einer neuen Variable im ' +
    'var-Abschnitt auf; die Regel sieht nur das Wort, nicht die Stelle';
  cFindingSemicolonFixesCase =
    'Befund: bei offener Liste übernimmt ";" den gewählten Eintrag in dessen Schreibweise; aus dem getippten ' +
    '"true" wird "True"';

  // Getippter Text für die Regeln über die Abfolge hinaus: zwei lokale Variablen einer Aufzählung bzw. Integer und
  // die Zuweisung an die zuerst deklarierte, bis hinter ":= ".
  cTypedEnumAssignment = 'var' + cBreak + '  mode, style: TextStyle;' + cBreak + 'begin' + cBreak + '  mode := ';
  cTypedIntegerAssignment = 'var' + cBreak + '  count, other: Integer;' + cBreak + 'begin' + cBreak + '  count := ';

type
  /// <summary>Merkt sich, was die Liste zuletzt gezeigt hat.</summary>
  TSequenceView = class(TInterfacedObject, IDpccCompletionView)
  public
    Shown: Boolean;
    Empty: Boolean;
    Items: TDpccCompletionItems;
    Order: TArray<Integer>;
    Selected: Integer;
    procedure ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>; ASelected: Integer;
      const APattern: string);
    procedure HideList;
    procedure ShowEmpty(const APrefix: string; ATotal: Integer);
    function PageSize: Integer;
    /// <summary>Die ersten ACount Namen in Anzeigereihenfolge, ohne Überschriften, durch Leerzeichen getrennt.
    /// </summary>
    function Names(ACount: Integer): string;
    /// <summary>Name des vorgewählten Eintrags; '' ohne.</summary>
    function SelectedName: string;
  end;

  /// <summary>Liefert sofort feste Einträge und zählt die Anfragen.</summary>
  TSequenceProvider = class(TInterfacedObject, IDpccCompletionProvider)
  public
    Items: TDpccCompletionItems;
    Queries: Integer;
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    procedure Cancel;
  end;

  [TestFixture]
  TDpccTypingSequenceTests = class
  private
    FServer: TTypingSequenceServer;
    FView: TSequenceView;
    FViewRef: IDpccCompletionView;
    FProvider: TSequenceProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    FCommitted: string;
    /// <summary>Der zuletzt übernommene Eintrag ganz.</summary>
    FCommittedItem: TDpccCompletionItem;
    /// <summary>Gelernte Gewichtung für die nächsten Listen; nil (Vorgabe) = keine.</summary>
    FUsage: TDpccUsage;
    /// <summary>Zeilen, die der Controller ins Diagnoselog schreibt.</summary>
    FLogged: TArray<string>;
    /// <summary>Liste am Zwischenstand öffnen wie mit Strg+Leertaste (ATyping: wie beim Tippen geöffnet).</summary>
    procedure Open(AStage: TTypingStage; ATyping: Boolean = False); overload;
    procedure Open(const ATyped: string; ATyping: Boolean = False); overload;
    /// <summary>Mitgliederliste mit Strg+Leertaste hinter ATyped, das hinter dem Punkt schon einen Wortanfang hat.
    /// </summary>
    procedure OpenMembers(const ATyped: string);
    procedure OpenWith(const ATyped, ATrigger: string; AKind: TDpccContextKind; ATyping: Boolean);
    /// <summary>Stelle von AName in der Anzeigereihenfolge mit Überschriften (für Select); -1 ohne.</summary>
    function DisplayPositionOf(const AName: string): Integer;
    /// <summary>Die Vorlage var hinter cReportedDot + 'v' wählen und mit Enter übernehmen; FCommittedItem ist sie
    /// danach.</summary>
    procedure AcceptVarBehindTheReportedDot;
    procedure CloseList;
    /// <summary>Entscheidung der Auslöseregel für das zuletzt getippte Zeichen von ATyped bei geschlossener Liste.
    /// </summary>
    function OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt.</summary>
    function AcceptedText(const ATyped: string): string;
    function State: string;
    /// <summary>Stelle von AName in der Anzeigereihenfolge ohne Überschriften, ab 0; -1 ohne.</summary>
    function PositionOf(const AName: string): Integer;
    /// <summary>Der vorgewählte Eintrag ist ein Schlüsselwort.</summary>
    function KeywordSelected: Boolean;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Stand nach der Installation: Schlüsselwörter an, Tippen öffnet nie, Zeichen wie ";" übernehmen.
    /// </summary>
    [Test]
    procedure InstalledStateKeywordsOnTypingNeverOpens;
    /// <summary>Nach der Installation öffnet kein Tastendruck der ganzen Abfolge die Liste von selbst.</summary>
    [Test]
    procedure InstalledStateNoKeystrokeOfTheSequenceOpensTheList;
    /// <summary>Mit eingeschaltetem Öffnen beim Tippen (ab 1 Zeichen) geht die Liste an den Stellen der Abfolge auf,
    /// an denen der Entwickler eine erwartet: Schlüsselwort, Typ, begin, lokale Variable, Wert.</summary>
    [Test]
    procedure TypingOpenOnOpensAtEveryPlaceWithAnExpectedList;

    { Schritt 1: v, va, var in Spalte 1 zwischen Kopf und Rumpf }

    /// <summary>var steht bei v, va und var in der Liste.</summary>
    [Test]
    procedure Step1VarIsListedForEachTypedLetter;
    /// <summary>Ab va steht var vorn und ist vorgewählt.</summary>
    [Test]
    procedure Step1VarIsPreselectedFromTheSecondLetter;
    /// <summary>Das Schlüsselwort ist schon bei v vorgewählt; die Bezeichner mit v stehen dahinter.</summary>
    [Test]
    procedure Step1VarIsPreselectedForV;

    { Schritt 2: der Name einer neuen Variable im var-Abschnitt }

    /// <summary>Erwartung: auch mit eingeschaltetem Öffnen beim Tippen keine Liste, es gibt nichts zu
    /// vervollständigen.</summary>
    [Test]
    [Ignore(cFindingNewNameOpens)]
    procedure Step2NewNameOpensNoListWithTypingOpenOn;
    /// <summary>Heute: die Liste geht auf, vorn das getippte Wort selbst; vorgewählt ist nichts, Enter bleibt beim
    /// Editor.</summary>
    [Test]
    procedure Step2TodayNewNameOpensAPassiveListWithTypingOpenOn;

    { Schritt 4: B, Bo, Boo nach dem Doppelpunkt }

    /// <summary>Die Liste zeigt nur Typen.</summary>
    [Test]
    procedure Step4OnlyTypesAreListed;
    /// <summary>Bei Boo steht Boolean vorn und ist vorgewählt.</summary>
    [Test]
    procedure Step4BooleanIsPreselectedForBoo;
    /// <summary>Übernehmen ergibt Boolean.</summary>
    [Test]
    procedure Step4AcceptingGivesBoolean;

    { Schritt 6: b, be, begin in Spalte 1 nach dem var-Abschnitt }

    /// <summary>begin steht bei b, be und begin in der Liste.</summary>
    [Test]
    procedure Step6BeginIsListedForEachTypedLetter;
    /// <summary>Ausgeschrieben steht begin vorn und ist vorgewählt.</summary>
    [Test]
    procedure Step6BeginIsPreselectedWhenTypedInFull;
    /// <summary>begin ist schon bei b und be vorgewählt; das getippte Wort selbst als Variable steht dahinter.
    /// </summary>
    [Test]
    procedure Step6BeginIsPreselectedForBAndBe;

    { Schritt 7: t, te im Rumpf }

    /// <summary>Die lokale Variable test steht bei t und te vor allem anderen und ist vorgewählt.</summary>
    [Test]
    procedure Step7LocalVariableIsPreselected;
    /// <summary>Übernehmen ergibt test.</summary>
    [Test]
    procedure Step7AcceptingGivesTest;

    { Schritt 9: t, tr nach ":=" an eine Boolean-Variable }

    /// <summary>Was zum Typ Boolean passt, steht in der Liste vor allem anderen.</summary>
    [Test]
    procedure Step9FittingEntriesAreListedFirst;
    /// <summary>Bei tr steht True vorn und ist vorgewählt.</summary>
    [Test]
    procedure Step9TrueIsPreselectedForTr;
    /// <summary>True ist schon bei t vorgewählt; die Variable test selbst steht hinter den übrigen passenden
    /// Einträgen mit t.</summary>
    [Test]
    procedure Step9TrueIsPreselectedForT;
    /// <summary>Ohne Buchstaben stehen False und True vorn, dahinter die passenden Namen des Projekts.</summary>
    [Test]
    procedure Step9TrueAndFalseLeadWithoutALetter;

    { Schritt 10: Semikolon }

    /// <summary>Nach der Installation ist die Liste beim Semikolon zu: Es übernimmt nichts, "true" bleibt stehen.
    /// </summary>
    [Test]
    procedure Step10ClosedListLeavesTheTypedTextAlone;
    /// <summary>Erwartung: auch bei offener Liste bleibt das ausgeschriebene "true", wie es getippt wurde.</summary>
    [Test]
    [Ignore(cFindingSemicolonFixesCase)]
    procedure Step10SemicolonKeepsTheTypedSpelling;
    /// <summary>Heute: bei offener Liste übernimmt ";" den Eintrag True in dessen Schreibweise.</summary>
    [Test]
    procedure Step10TodaySemicolonAcceptsTheListedSpelling;

    { Regel 1 über die Abfolge hinaus: Schlüsselwort am Anfang einer Deklaration }

    /// <summary>Auch andere Schlüsselwörter sind am Anfang einer Deklaration vorgewählt: procedure, type,
    /// destructor und const unter dem Kopf, procedure nach dem var-Abschnitt.</summary>
    [Test]
    procedure RuleOtherKeywordsArePreselectedAtADeclarationStart;
    /// <summary>Im Rumpf bleibt es bei den Bezeichnern, auch nach einer Anweisung: Bei t ist die lokale Variable
    /// vorgewählt, nicht to, try oder then.</summary>
    [Test]
    procedure RuleInTheBodyTheLocalStaysBeforeTheKeywords;

    { Regel 2 über die Abfolge hinaus: Werte des erwarteten Typs nach ":=" }

    /// <summary>Aufzählung: die Werte vorn in Deklarationsreihenfolge, die Zielvariable hinter der anderen
    /// passenden Variable.</summary>
    [Test]
    procedure RuleEnumValuesLeadAndTheTargetFollows;
    /// <summary>Integer hat keine eigenen Werte: Die Liste bleibt, wie sie war, die Zielvariable vorn.</summary>
    [Test]
    procedure RuleIntegerAssignmentStaysAsItWas;
    /// <summary>Ist die Zielvariable ganz getippt, steht sie als genauer Treffer wieder vorn.</summary>
    [Test]
    procedure RuleTargetLeadsAgainWhenTypedInFull;

    { Der gemeldete Text: "  test := " mit zwei Leerzeichen Einzug und Leerzeichen um ":=" }

    /// <summary>Am gemeldeten Text stehen False und True vorn und der erste ist vorgewählt: hinter "test :=" wie
    /// hinter "test := ", in der unfertigen Methode wie in der fertigen.</summary>
    [Test]
    procedure ReportedTextFalseAndTrueLead;
    /// <summary>Dasselbe in einer Unit mit Formulardatei: False und True vorn, die Komponenten des Formulars
    /// dahinter und hinter allem, was zu Boolean passt. Ebenso mit Buchstaben und bei einer Aufzählung.</summary>
    [Test]
    procedure ReportedTextInAFormUnitFalseAndTrueLead;
    /// <summary>Regel vom 9.12.2026: Komponenten zählen wie gewöhnliche Felder. Ohne eigene Werte der Stelle
    /// (Integer) ist die passende Variable vorgewählt, die Komponenten stehen markiert dahinter; beginnt ihr Name
    /// mit dem Getippten, steht die Komponente vorn, trägt nur die Mitte des Namens das Getippte, nicht.</summary>
    [Test]
    procedure RuleFormComponentsCountAsFields;

    { Das kurz aufgehende Fenster: Leerraum am Zeilenende verschwindet unter der offenen Liste }

    /// <summary>Die Liste ist hinter "  test := " geöffnet (Wortanfang hinter dem Leerzeichen). Fehlt das
    /// Leerzeichen am Zeilenende danach, bleibt sie offen: Der Wortanfang rückt auf das Zeilenende, das Präfix
    /// bleibt leer, das Leerzeichen ist gemerkt und steht beim Übernehmen wieder vor dem Eintrag. Gleich, ob der
    /// Cursor in Spalte 11 hinter dem Zeilenende bleibt oder in Spalte 10 steht; auch die nächsten Abgleiche
    /// ändern nichts mehr.</summary>
    [Test]
    procedure ReportedFlickerTheListStaysOpenWhenTheBlankBehindTheAssignmentVanishes;
    /// <summary>Danach weitergetippt: Schreibt der Editor beim Tippen hinter dem Zeilenende das Leerzeichen zurück
    /// ("  test := T"), rückt der Wortanfang wieder dahinter und das Übernehmen setzt kein zweites. Steht der
    /// Buchstabe direkt hinter ":=", filtert die Liste ab dort und das Übernehmen bringt das Leerzeichen zurück.
    /// Beide Male "  test := True" mit genau einem Leerzeichen.</summary>
    [Test]
    procedure ReportedFlickerTypingOnKeepsTheListAndOneBlank;
    /// <summary>Gegenfall: Der Cursor geht wirklich zurück (Zeile unverändert, oder ohne Leerzeichen und vor dem
    /// Zeilenende). Die Liste schließt wie bisher mit „Cursor vor dem Wortanfang“; eine andere Zeile schließt mit
    /// „andere Zeile“.</summary>
    [Test]
    procedure ReportedFlickerMovingBackStillCloses;
    /// <summary>Gegenfall: Es fehlt mehr als Leerraum (das "=" gelöscht, das getippte Wort samt Leerzeichen
    /// gelöscht, Text hinter dem Cursor entfernt, Zeile geändert). Die Liste schließt wie bisher.</summary>
    [Test]
    procedure ReportedFlickerDeletedTextStillCloses;
    /// <summary>Dasselbe mit Tabs: Einzug mit Tab und Tab hinter ":=" (Spalte und Zeichen fallen auseinander),
    /// mehrere Zeichen Leerraum, und eine Zeile, die nur aus Einzug bestand. Der gemerkte Leerraum ist genau der
    /// entfernte.</summary>
    [Test]
    procedure ReportedFlickerWithTabsTheListStaysOpenToo;
    /// <summary>Unverändert: Ist die Liste direkt hinter ":=" geöffnet (kein Leerraum weggefallen), schließt ein
    /// getipptes Leerzeichen sie, auch zusammen mit einem Buchstaben. Ebenso ein zweites Leerzeichen, das hinter
    /// dem zurückgeschriebenen steht.</summary>
    [Test]
    procedure ReportedFlickerABlankTypedBehindTheWordStartStillCloses;

    { Der gemeldete Punkt: "  test." unter einer unfertigen Deklaration, Vorlage var, Tab }

    /// <summary>Hinter dem Punkt ist ein Member vorgewählt, nie eine Vorlage, solange es Member gibt ("edtSearch.t"):
    /// Die Vorlagen stehen hinter den Membern. Das gilt trotz des Syntaxfehlers im var-Abschnitt darüber und auch,
    /// nachdem die Vorlage tryf mehrfach übernommen wurde (gelernte Gewichtung).</summary>
    [Test]
    procedure ReportedDotAMemberIsPreselectedNeverATemplate;
    /// <summary>Heute, ohne Member: Hinter "test.v" kennt die Liste im Test nur Vorlagen (der Helper der RTL für
    /// Boolean fehlt im Index des Tests); dann ist die erste Vorlage vorgewählt.</summary>
    [Test]
    procedure ReportedDotTodayWithoutMembersTheFirstTemplateIsPreselected;
    /// <summary>Das Diagnoselog nennt beim Übernehmen die Stelle des Eintrags und ob er vorgewählt war oder selbst
    /// gewählt wurde, ohne Namen aus dem Quelltext.</summary>
    [Test]
    procedure ReportedDotTheLogTellsWhetherTheEntryWasPreselectedOrChosen;
    /// <summary>Die Vorlage var bei "  test.v" übernommen: In der Zeile steht "  var Value := test;", der Einzug
    /// bleibt, alle anderen Zeilen bleiben. Ein Platzhalter (Fußzeile 1 / 1), Value ist markiert.</summary>
    [Test]
    procedure ReportedDotAcceptingVarWritesTheLineWithOnePlaceholder;
    /// <summary>Tab am einzigen Platzhalter: Es gibt keinen nächsten, der Modus endet mit dem Cursor hinter dem
    /// Strichpunkt am Zeilenende. Der Text ist danach derselbe, die Zeile steht noch da; ebenso, wenn vorher ein
    /// Name über die Vorgabe getippt wurde.</summary>
    [Test]
    procedure ReportedDotTabAtTheOnlyPlaceholderEndsAtTheLineEndAndKeepsTheLine;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Common.Configuration.Contract,
  dpcc.Core.Editor.CloseRules,
  dpcc.Core.Editor.TabStops,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Word,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Completion.Placeholders,
  dpcc.Text.Lines,
  dpcc.Core.Settings.CompletionView,
  dpcc.Core.Settings.Plugin;

const
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;
  /// <summary>Arten, die ein Typ in der Liste haben kann.</summary>
  cTypeKinds = [TDpccItemKind.Type_, TDpccItemKind.Class_, TDpccItemKind.Interface_, TDpccItemKind.Record_,
    TDpccItemKind.Enum];

{ TSequenceView }

procedure TSequenceView.ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  ASelected: Integer; const APattern: string);
begin
  Shown := True;
  Empty := False;
  Items := AItems;
  Order := AOrder;
  Selected := ASelected;
end;

procedure TSequenceView.HideList;
begin
  Shown := False;
  Empty := False;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

procedure TSequenceView.ShowEmpty(const APrefix: string; ATotal: Integer);
begin
  Shown := False;
  Empty := True;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

function TSequenceView.PageSize: Integer;
begin
  Result := 9;
end;

function TSequenceView.Names(ACount: Integer): string;
var
  mPosition, mCount: Integer;
begin
  Result := '';
  mCount := 0;
  for mPosition := 0 to High(Order) do
  begin
    if mCount >= ACount then
    begin
      Break;
    end;
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      if mCount > 0 then
      begin
        Result := Result + ' ';
      end;
      Result := Result + Items[Order[mPosition]].Name;
      Inc(mCount);
    end;
  end;
end;

function TSequenceView.SelectedName: string;
begin
  Result := '';
  if Shown and (Selected >= 0) and (Selected <= High(Order)) and not TDpccRanking.IsHeader(Order[Selected]) then
  begin
    Result := Items[Order[Selected]].Name;
  end;
end;

{ TSequenceProvider }

procedure TSequenceProvider.Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
begin
  Inc(Queries);
  if Length(Items) > 0 then
  begin
    ASink.AddItems(Items);
  end;
  ASink.Complete;
end;

procedure TSequenceProvider.Cancel;
begin
end;

/// <summary>Arbeitet eingereihte Aufrufe ab, bis ACondition gilt oder die Zeit um ist.</summary>
function WaitFor(const ACondition: TFunc<Boolean>; ATimeoutMs: Cardinal = 3000): Boolean;
var
  mStart: UInt64;
begin
  mStart := TThread.GetTickCount64;
  repeat
    CheckSynchronize(5);
    if ACondition() then
    begin
      Exit(True);
    end;
  until TThread.GetTickCount64 - mStart > ATimeoutMs;
  Result := False;
end;

/// <summary>Das Wort direkt vor dem Cursor am Ende von ALine.</summary>
function WordBefore(const ALine: string): string;
var
  mStart: Integer;
begin
  mStart := Length(ALine);
  while (mStart > 0) and CharInSet(ALine[mStart], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
  begin
    Dec(mStart);
  end;
  Result := Copy(ALine, mStart + 1, MaxInt);
end;

{ TDpccTypingSequenceTests }

procedure TDpccTypingSequenceTests.WarmUpFirstUse;
var
  mStage: TTypingStage;
begin
  Setup;
  try
    for mStage := Low(TTypingStage) to High(TTypingStage) do
    begin
      Open(mStage);
      State;
      AcceptedText(cTypingStages[mStage]);
      FController.CanCommitOnCharacter;
    end;
    Open(TTypingStage.NameTest, True);
    Open(cTypedEnumAssignment);
    Open(cTypedIntegerAssignment);
    Open(cReportedAssignment);
    FServer.Rest := cMethodRest;
    FServer.AddFormFile;
    Open(cReportedAssignment);
    Open(cTypedIntegerAssignment);
    FServer.Rest := '';
    Open(cTypedEnumAssignment);
    PositionOf('mode');
    KeywordSelected;
    Open(TTypingStage.TypeBoo);
    FController.HandleKey(TDpccNavigationKey.Accept);
    OpensWhenTyped(cTypingStages[TTypingStage.Done], 1);
  finally
    TearDown;
  end;
end;

procedure TDpccTypingSequenceTests.Setup;
begin
  FServer := TTypingSequenceServer.Create;
  FController := nil;
  FCommitted := '';
  FCommittedItem := Default(TDpccCompletionItem);
  FUsage := nil;
  FLogged := nil;
end;

procedure TDpccTypingSequenceTests.TearDown;
begin
  CloseList;
  FreeAndNil(FUsage);
  FreeAndNil(FServer);
  FCommitted := '';
  FCommittedItem := Default(TDpccCompletionItem);
  FLogged := nil;
end;

procedure TDpccTypingSequenceTests.CloseList;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FView := nil;
  FProviderRef := nil;
  FProvider := nil;
end;

procedure TDpccTypingSequenceTests.Open(AStage: TTypingStage; ATyping: Boolean);
begin
  Open(cTypingStages[AStage], ATyping);
end;

procedure TDpccTypingSequenceTests.Open(const ATyped: string; ATyping: Boolean);
begin
  OpenWith(ATyped, '', TDpccContextKind.Identifier, ATyping);
end;

procedure TDpccTypingSequenceTests.OpenMembers(const ATyped: string);
begin
  OpenWith(ATyped, '', TDpccContextKind.MemberAccess, False);
end;

procedure TDpccTypingSequenceTests.OpenWith(const ATyped, ATrigger: string; AKind: TDpccContextKind;
  ATyping: Boolean);
var
  mAnswer: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
begin
  CloseList;
  FCommitted := '';
  FCommittedItem := Default(TDpccCompletionItem);
  FProvider := TSequenceProvider.Create;
  FProviderRef := FProvider;
  mAnswer := FServer.Answer(ATyped, ATrigger);
  try
    FProvider.Items := TDpccServerCompletionProvider.ItemsFromLsp(mAnswer);
  finally
    mAnswer.Free;
  end;
  FView := TSequenceView.Create;
  FViewRef := FView;
  FView.Selected := -1;
  FController := TDpccCompletionController.Create(FProviderRef, FViewRef);
  // Wie das Plugin die Liste einstellt: feste Einstellungen und der Listenmodus nach der Installation; keine
  // gelernte Gewichtung, keine Favoriten.
  FController.GroupInherited := TDpccFixedSettings.cGroupInherited;
  FController.ListMode := TDpccListModes.ModeOf(TDpccPluginSettings.Defaults.CompletionListMode);
  FController.ListScope := TDpccListModes.ScopeOf(TDpccFixedSettings.cCompletionListScope);
  FController.Usage := FUsage;
  FController.OnCommit :=
    procedure(const AItem: TDpccCompletionItem)
    begin
      FCommitted := AItem.Name;
      FCommittedItem := AItem;
    end;
  FController.OnLog :=
    procedure(const AMessage: string)
    begin
      FLogged := FLogged + [AMessage];
    end;
  mContext := Default(TDpccContext);
  mContext.FileName := cFormFile;
  TTypingSequenceServer.CursorOf(ATyped, mContext.Line, mContext.Character);
  mContext.Prefix := WordBefore(TTypingSequenceServer.LineOf(ATyped));
  mContext.Kind := AKind;
  mContext.Trigger := ATrigger;
  mContext.Automatic := ATyping;
  mContext.Typed := ATyping;
  FController.Start(mContext);
  mController := FController;
  Assert.IsTrue(WaitFor(
    function: Boolean
    begin
      Result := not mController.Loading;
    end), 'Abfrage abgeschlossen');
end;

function TDpccTypingSequenceTests.OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
var
  mLine: string;
begin
  mLine := TTypingSequenceServer.LineOf(ATyped);
  Result := TDpccAutoOpen.Action(TDpccCompletionSource.Typing, mLine, Length(mLine), False, AMinChars) =
    TDpccAutoOpenAction.Query;
end;

function TDpccTypingSequenceTests.AcceptedText(const ATyped: string): string;
var
  mItem: TDpccCompletionItem;
  mWord: string;
begin
  mWord := WordBefore(TTypingSequenceServer.LineOf(ATyped));
  Result := mWord;
  if (FController <> nil) and FController.SelectedItem(mItem) then
  begin
    Result := TDpccCompletionMatcher.CommitText(mWord, mItem.Name, TDpccFixedSettings.cFixCase);
  end;
end;

function TDpccTypingSequenceTests.State: string;
begin
  if FView = nil then
  begin
    Exit('keine Liste');
  end;
  Result := Format('gezeigt=%s vorgewählt="%s" passiv=%s: %s', [BoolToStr(FView.Shown, True), FView.SelectedName,
    BoolToStr(FController.Passive, True), FView.Names(cShown)]);
end;

function TDpccTypingSequenceTests.PositionOf(const AName: string): Integer;
var
  mPosition: Integer;
begin
  Result := -1;
  if FView = nil then
  begin
    Exit;
  end;
  for mPosition := 0 to High(FView.Order) do
  begin
    if TDpccRanking.IsHeader(FView.Order[mPosition]) then
    begin
      Continue;
    end;
    Inc(Result);
    if FView.Items[FView.Order[mPosition]].Name = AName then
    begin
      Exit;
    end;
  end;
  Result := -1;
end;

function TDpccTypingSequenceTests.KeywordSelected: Boolean;
var
  mItem: TDpccCompletionItem;
begin
  Result := (FController <> nil) and FController.SelectedItem(mItem) and (mItem.Kind = TDpccItemKind.Keyword);
end;

procedure TDpccTypingSequenceTests.InstalledStateKeywordsOnTypingNeverOpens;
begin
  Assert.IsTrue(TDpccPluginSettings.Defaults.ShowKeywords, 'Plugin: Schlüsselwörter anbieten');
  Assert.IsTrue(TCompletionSettings.Default.Keywords, 'Server: completion.keywords');
  Assert.AreEqual(0, TDpccPluginSettings.Defaults.AutoMinChars, 'completion.autoMinChars: Tippen öffnet nie');
  Assert.IsTrue(TDpccPluginSettings.Defaults.CommitCharacters, 'Zeichen wie ";" übernehmen');
  Assert.IsTrue(TDpccFixedSettings.cFixCase, 'Schreibweise beim Übernehmen korrigieren');
end;

procedure TDpccTypingSequenceTests.InstalledStateNoKeystrokeOfTheSequenceOpensTheList;
var
  mTyped, mLine: string;
  mLength, mRow, mCharacter, mLetters: Integer;
  mTracker: TDpccTypingTracker;
begin
  mTracker := Default(TDpccTypingTracker);
  mTyped := cTypingStages[TTypingStage.Done];
  mLetters := 0;
  for mLength := 1 to Length(mTyped) do
  begin
    // Enter ist ein Tastendruck: #13#10 zusammen.
    if mTyped[mLength] = #13 then
    begin
      Continue;
    end;
    mLine := TTypingSequenceServer.LineOf(Copy(mTyped, 1, mLength));
    TTypingSequenceServer.CursorOf(Copy(mTyped, 1, mLength), mRow, mCharacter);
    if mTracker.Typed(cFormFile, mRow, mCharacter, mLine) then
    begin
      Inc(mLetters);
    end;
    Assert.IsTrue(TDpccAutoOpen.Action(TDpccCompletionSource.Typing, mLine, mCharacter, False,
      TDpccPluginSettings.Defaults.AutoMinChars) = TDpccAutoOpenAction.None, 'öffnet nicht: "' + mLine + '"');
  end;
  // Der Tracker hat die Buchstaben als getippt erkannt (der erste je Zeile hat keinen vorigen Stand).
  Assert.IsTrue(mLetters >= 20, IntToStr(mLetters) + ' getippte Buchstaben erkannt');
end;

procedure TDpccTypingSequenceTests.TypingOpenOnOpensAtEveryPlaceWithAnExpectedList;
const
  cStages: array[0..5] of TTypingStage = (TTypingStage.KeywordV, TTypingStage.TypeB, TTypingStage.BeginB,
    TTypingStage.LocalT, TTypingStage.ValueT, TTypingStage.ValueTr);
  cQuiet: array[0..7] of TTypingStage = (TTypingStage.NameSpace, TTypingStage.Colon, TTypingStage.AfterColon,
    TTypingStage.Semicolon, TTypingStage.SectionEnd, TTypingStage.AssignSign, TTypingStage.AfterAssign,
    TTypingStage.Done);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Assert.IsTrue(OpensWhenTyped(cTypingStages[mStage], 1),
      'öffnet: "' + TTypingSequenceServer.LineOf(cTypingStages[mStage]) + '"');
  end;
  // Leerzeichen, Doppelpunkt, Semikolon, Enter und ":=" öffnen auch dann nicht.
  for mStage in cQuiet do
  begin
    Assert.IsFalse(OpensWhenTyped(cTypingStages[mStage], 1),
      'öffnet nicht: "' + TTypingSequenceServer.LineOf(cTypingStages[mStage]) + '"');
  end;
  // Ab 3 Zeichen: erst beim dritten Buchstaben.
  Assert.IsFalse(OpensWhenTyped(cTypingStages[TTypingStage.KeywordVa], 3));
  Assert.IsTrue(OpensWhenTyped(cTypingStages[TTypingStage.KeywordVar], 3));
  Assert.IsTrue(OpensWhenTyped(cTypingStages[TTypingStage.TypeBoo], 3));
end;

{ Schritt 1 }

procedure TDpccTypingSequenceTests.Step1VarIsListedForEachTypedLetter;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.KeywordV, TTypingStage.KeywordVa, TTypingStage.KeywordVar);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.IsTrue(FView.Shown, State);
    Assert.IsTrue((' ' + FView.Names(MaxInt) + ' ').Contains(' var '), State);
  end;
end;

procedure TDpccTypingSequenceTests.Step1VarIsPreselectedFromTheSecondLetter;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.KeywordVa, TTypingStage.KeywordVar);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.AreEqual('var', FView.Names(1), State);
    Assert.AreEqual('var', FView.SelectedName, State);
  end;
end;

procedure TDpccTypingSequenceTests.Step1VarIsPreselectedForV;
begin
  Open(TTypingStage.KeywordV);
  Assert.AreEqual('var vkReturn Val Variant', FView.Names(4), State);
  Assert.AreEqual('var', FView.SelectedName, State);
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.KeywordV]) = 'var', 'Übernehmen ergibt var; ' + State);
end;

{ Schritt 2 }

procedure TDpccTypingSequenceTests.Step2NewNameOpensNoListWithTypingOpenOn;
const
  cStages: array[0..3] of TTypingStage = (TTypingStage.NameT, TTypingStage.NameTe, TTypingStage.NameTes,
    TTypingStage.NameTest);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    if OpensWhenTyped(cTypingStages[mStage], 1) then
    begin
      Open(mStage, True);
      Assert.IsFalse(FView.Shown, State);
    end;
  end;
end;

procedure TDpccTypingSequenceTests.Step2TodayNewNameOpensAPassiveListWithTypingOpenOn;
const
  cStages: array[0..3] of TTypingStage = (TTypingStage.NameT, TTypingStage.NameTe, TTypingStage.NameTes,
    TTypingStage.NameTest);
var
  mStage: TTypingStage;
  mWord: string;
begin
  for mStage in cStages do
  begin
    mWord := WordBefore(TTypingSequenceServer.LineOf(cTypingStages[mStage]));
    // Die Regel sieht nur das Wort vor dem Cursor: Sie fragt.
    Assert.IsTrue(OpensWhenTyped(cTypingStages[mStage], 1), mWord);
    Open(mStage, True);
    Assert.AreEqual(1, FProvider.Queries, mWord);
    Assert.IsTrue(FView.Shown, mWord + ': ' + State);
    // Vorn das getippte Wort selbst; weil es schon dasteht, ist nichts vorgewählt.
    Assert.AreEqual(mWord, FView.Names(1), State);
    Assert.IsTrue(FController.Passive, State);
    Assert.AreEqual('', FView.SelectedName, State);
    Assert.IsFalse(FController.HandleKey(TDpccNavigationKey.Accept), 'Enter gehört dem Editor');
    Assert.AreEqual('', FCommitted);
  end;
end;

{ Schritt 4 }

procedure TDpccTypingSequenceTests.Step4OnlyTypesAreListed;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.TypeB, TTypingStage.TypeBo, TTypingStage.TypeBoo);
var
  mStage: TTypingStage;
  mPosition: Integer;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.IsTrue(FView.Shown, State);
    for mPosition := 0 to High(FView.Order) do
    begin
      if not TDpccRanking.IsHeader(FView.Order[mPosition]) then
      begin
        Assert.IsTrue(FView.Items[FView.Order[mPosition]].Kind in cTypeKinds,
          FView.Items[FView.Order[mPosition]].Name + ' ist kein Typ; ' + State);
      end;
    end;
    Assert.IsTrue((' ' + FView.Names(MaxInt) + ' ').Contains(' Boolean '), State);
  end;
end;

procedure TDpccTypingSequenceTests.Step4BooleanIsPreselectedForBoo;
begin
  Open(TTypingStage.TypeBoo);
  Assert.AreEqual('Boolean', FView.Names(1), State);
  Assert.AreEqual('Boolean', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.Step4AcceptingGivesBoolean;
begin
  Open(TTypingStage.TypeBoo);
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.TypeBoo]) = 'Boolean', 'eingesetzt wird Boolean; ' + State);
  Assert.IsTrue(FController.HandleKey(TDpccNavigationKey.Accept), 'Enter übernimmt');
  Assert.IsTrue(FCommitted = 'Boolean', 'übernommen: ' + FCommitted);
  Assert.IsFalse(FController.Active, 'die Liste ist danach zu');
end;

{ Schritt 6 }

procedure TDpccTypingSequenceTests.Step6BeginIsListedForEachTypedLetter;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.BeginB, TTypingStage.BeginBe, TTypingStage.BeginWord);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.IsTrue(FView.Shown, State);
    Assert.IsTrue((' ' + FView.Names(MaxInt) + ' ').Contains(' begin '), State);
  end;
end;

procedure TDpccTypingSequenceTests.Step6BeginIsPreselectedWhenTypedInFull;
begin
  Open(TTypingStage.BeginWord);
  Assert.AreEqual('begin BeginBatch', FView.Names(2), State);
  Assert.AreEqual('begin', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.Step6BeginIsPreselectedForBAndBe;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.BeginB, TTypingStage.BeginBe);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.AreEqual('begin', FView.SelectedName, State);
    Assert.IsTrue(AcceptedText(cTypingStages[mStage]) = 'begin', 'Übernehmen ergibt begin; ' + State);
  end;
  // Das getippte Wort selbst (als Variable gelesen) und die Bezeichner bleiben dahinter in der Liste.
  Open(TTypingStage.BeginB);
  Assert.AreEqual('begin b bmCash bmCard btnRefresh btnRefreshClick', FView.Names(6), State);
  Open(TTypingStage.BeginBe);
  Assert.AreEqual('begin be BeginBatch', FView.Names(3), State);
end;

{ Schritt 7 }

procedure TDpccTypingSequenceTests.Step7LocalVariableIsPreselected;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.LocalT, TTypingStage.LocalTe);
var
  mStage: TTypingStage;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    Assert.AreEqual('test', FView.Names(1), State);
    Assert.AreEqual('test', FView.SelectedName, State);
  end;
end;

procedure TDpccTypingSequenceTests.Step7AcceptingGivesTest;
begin
  Open(TTypingStage.LocalTe);
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.LocalTe]) = 'test', 'eingesetzt wird test; ' + State);
  Assert.IsTrue(FController.HandleKey(TDpccNavigationKey.Accept), 'Enter übernimmt');
  Assert.IsTrue(FCommitted = 'test', 'übernommen: ' + FCommitted);
end;

{ Schritt 9 }

procedure TDpccTypingSequenceTests.Step9FittingEntriesAreListedFirst;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.AfterAssign, TTypingStage.ValueT, TTypingStage.ValueTr);
var
  mStage: TTypingStage;
  mPosition, mFitting: Integer;
  mOther: string;
  mItem: TDpccCompletionItem;
begin
  for mStage in cStages do
  begin
    Open(mStage);
    mOther := '';
    mFitting := 0;
    for mPosition := 0 to High(FView.Order) do
    begin
      if TDpccRanking.IsHeader(FView.Order[mPosition]) then
      begin
        Continue;
      end;
      mItem := FView.Items[FView.Order[mPosition]];
      if mItem.Fits then
      begin
        Inc(mFitting);
        Assert.AreEqual('Boolean', mItem.ExpectedType, mItem.Name + ': erwarteter Typ');
        Assert.AreEqual('', mOther, mItem.Name + ' passt und steht hinter ' + mOther + '; ' + State);
      end
      else if mOther = '' then
      begin
        mOther := mItem.Name;
      end;
    end;
    Assert.IsTrue(mFitting > 0, State);
  end;
end;

procedure TDpccTypingSequenceTests.Step9TrueIsPreselectedForTr;
begin
  Open(TTypingStage.ValueTr);
  Assert.AreEqual('True', FView.Names(1), State);
  Assert.AreEqual('True', FView.SelectedName, State);
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.ValueTr]) = 'True', 'Übernehmen ergibt True');
end;

procedure TDpccTypingSequenceTests.Step9TrueIsPreselectedForT;
begin
  Open(TTypingStage.ValueT);
  Assert.AreEqual('True TestMode', FView.Names(2), State);
  Assert.AreEqual('True', FView.SelectedName, State);
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.ValueT]) = 'True', 'Übernehmen ergibt True; ' + State);
  // Die Zielvariable bleibt in der Liste: hinter den übrigen passenden Namen mit t, vor dem nicht passenden Tag.
  Assert.IsTrue(PositionOf('test') > PositionOf('TestMode'), 'test hinter TestMode; ' + State);
  Assert.IsTrue(PositionOf('test') > PositionOf('TraceEnabled'), 'test hinter TraceEnabled; ' + State);
  Assert.IsTrue(PositionOf('test') > PositionOf('TestOrder'), 'test hinter TestOrder; ' + State);
  Assert.IsTrue((PositionOf('Tag') < 0) or (PositionOf('test') < PositionOf('Tag')), 'test vor Tag; ' + State);
end;

procedure TDpccTypingSequenceTests.Step9TrueAndFalseLeadWithoutALetter;
var
  mHead: string;
begin
  Open(TTypingStage.AfterAssign);
  mHead := FView.Names(2);
  Assert.IsTrue((mHead = 'True False') or (mHead = 'False True'), State);
  // Dahinter die passenden Namen des Projekts wie bisher, die Zielvariable als letzter von ihnen.
  Assert.AreEqual('TestMode TraceEnabled TestOrder', FView.Names(5).Substring(Length(mHead) + 1), State);
  Assert.IsTrue(PositionOf('test') > PositionOf('TestOrder'), 'test hinter TestOrder; ' + State);
  Assert.IsTrue(PositionOf('test') < PositionOf('Sender'), 'test vor dem nicht passenden Sender; ' + State);
end;

{ Schritt 10 }

procedure TDpccTypingSequenceTests.Step10ClosedListLeavesTheTypedTextAlone;
var
  mViewRef: IDpccCompletionView;
  mProviderRef: IDpccCompletionProvider;
  mController: TDpccCompletionController;
begin
  // Nach der Installation hat kein Tastendruck die Liste geöffnet (siehe oben): Ein Controller, der nie gestartet
  // wurde, übernimmt bei ";" nichts.
  mViewRef := TSequenceView.Create;
  mProviderRef := TSequenceProvider.Create;
  mController := TDpccCompletionController.Create(mProviderRef, mViewRef);
  try
    Assert.IsFalse(mController.Active);
    Assert.IsFalse(mController.CanCommitOnCharacter, '";" übernimmt nichts');
  finally
    mController.Free;
  end;
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.ValueTrue]) = 'true', 'ohne Liste bleibt das Getippte');
end;

procedure TDpccTypingSequenceTests.Step10SemicolonKeepsTheTypedSpelling;
var
  mText: string;
begin
  Open(TTypingStage.ValueTrue);
  mText := 'true';
  if FController.CanCommitOnCharacter then
  begin
    mText := AcceptedText(cTypingStages[TTypingStage.ValueTrue]);
  end;
  // Zeichengenau: Groß- und Kleinschreibung zählen.
  Assert.IsTrue(mText = 'true', 'im Text steht "' + mText + '"; ' + State);
end;

procedure TDpccTypingSequenceTests.Step10TodaySemicolonAcceptsTheListedSpelling;
begin
  Open(TTypingStage.ValueTrue);
  Assert.AreEqual('True', FView.SelectedName, State);
  Assert.IsTrue(FController.CanCommitOnCharacter, '";" übernimmt den gewählten Eintrag');
  Assert.IsTrue(AcceptedText(cTypingStages[TTypingStage.ValueTrue]) = 'True', 'aus "true" wird "True"; ' + State);
end;

{ Regel 1 }

procedure TDpccTypingSequenceTests.RuleOtherKeywordsArePreselectedAtADeclarationStart;
begin
  Open('p');
  Assert.AreEqual('procedure', FView.SelectedName, State);
  Open('ty');
  Assert.AreEqual('type', FView.SelectedName, State);
  Open('d');
  Assert.AreEqual('destructor', FView.SelectedName, State);
  // Mehrere Schlüsselwörter mit dem Anfang (const, constructor, class; type, threadvar): eines von ihnen, kein
  // Bezeichner.
  Open('c');
  Assert.IsTrue(KeywordSelected, State);
  Open('co');
  Assert.IsTrue(KeywordSelected, State);
  Open('t');
  Assert.IsTrue(KeywordSelected, State);
  // Ausgeschrieben das Wort selbst.
  Open('const');
  Assert.AreEqual('const', FView.SelectedName, State);
  // Nach dem var-Abschnitt ebenso.
  Open(cTypedSection + 'co');
  Assert.IsTrue(KeywordSelected, State);
  Open(cTypedSection + 'p');
  Assert.AreEqual('procedure', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.RuleInTheBodyTheLocalStaysBeforeTheKeywords;
const
  cNextStatement = cTypedAssignment + 'true;' + cBreak + ' ';
begin
  Open(cNextStatement + 't');
  Assert.AreEqual('test', FView.Names(1), State);
  Assert.AreEqual('test', FView.SelectedName, State);
  Assert.IsTrue(PositionOf('try') > PositionOf('test'), 'try hinter test; ' + State);
  Open(cNextStatement + 'te');
  Assert.AreEqual('test', FView.SelectedName, State);
  // "b" im Rumpf: begin ist ein Schlüsselwort der Stelle, aber nicht vor die Bezeichner gestellt.
  Open(cNextStatement + 'b');
  Assert.IsTrue(PositionOf('begin') > 0, 'begin nicht vorn; ' + State);
  Assert.IsFalse(KeywordSelected, State);
end;

{ Regel 2 }

procedure TDpccTypingSequenceTests.RuleEnumValuesLeadAndTheTargetFollows;
begin
  Open(cTypedEnumAssignment);
  Assert.AreEqual('tsPlain tsBold style mode', FView.Names(4), State);
  Assert.AreEqual('tsPlain', FView.SelectedName, State);
  // Mit Buchstaben: die Werte weiter vorn.
  Open(cTypedEnumAssignment + 't');
  Assert.AreEqual('tsPlain tsBold', FView.Names(2), State);
  // "m": Nur die Zielvariable beginnt so; sie ist dann der erste Eintrag.
  Open(cTypedEnumAssignment + 'm');
  Assert.AreEqual('mode', FView.Names(1), State);
end;

procedure TDpccTypingSequenceTests.RuleIntegerAssignmentStaysAsItWas;
var
  mNames: string;
begin
  Open(cTypedIntegerAssignment);
  Assert.AreEqual('count other', FView.Names(2), State);
  mNames := ' ' + FView.Names(MaxInt) + ' ';
  Assert.IsFalse(mNames.Contains(' True '), State);
  Assert.IsFalse(mNames.Contains(' False '), State);
  // Mit Buchstaben: das passende Feld vor True, das zu Integer nicht passt.
  Open(cTypedIntegerAssignment + 't');
  Assert.AreEqual('Tag', FView.Names(1), State);
  Assert.IsTrue(PositionOf('True') > PositionOf('Tag'), 'True hinter Tag; ' + State);
end;

procedure TDpccTypingSequenceTests.RuleTargetLeadsAgainWhenTypedInFull;
begin
  Open(cTypedAssignment + 'test');
  Assert.AreEqual('test', FView.Names(1), State);
  // "f": False vorn; "e": kein Wert der Stelle beginnt so, vorn bleibt ein Name des Projekts.
  Open(cTypedAssignment + 'f');
  Assert.AreEqual('False', FView.Names(1), State);
  Assert.AreEqual('False', FView.SelectedName, State);
  Open(cTypedAssignment + 'e');
  Assert.AreNotEqual('True', FView.Names(1), State);
  Assert.AreNotEqual('False', FView.Names(1), State);
end;

{ Der gemeldete Text }

procedure TDpccTypingSequenceTests.ReportedTextFalseAndTrueLead;
const
  cPlaces: array[0..1] of string = (cReportedBody + 'test :=', cReportedAssignment);
  cRests: array[0..1] of string = ('', cMethodRest);
var
  mPlace, mRest, mHead: string;
begin
  for mRest in cRests do
  begin
    FServer.Rest := mRest;
    for mPlace in cPlaces do
    begin
      Open(mPlace);
      Assert.IsTrue(FView.Shown, State);
      mHead := FView.Names(2);
      Assert.IsTrue((mHead = 'False True') or (mHead = 'True False'), State);
      Assert.AreEqual(FView.Names(1), FView.SelectedName, 'der erste Wert ist vorgewählt; ' + State);
      Assert.IsTrue(PositionOf('test') > PositionOf('TestOrder'), 'test hinter TestOrder; ' + State);
      Assert.IsTrue(PositionOf('test') < PositionOf('Sender'), 'test vor dem nicht passenden Sender; ' + State);
    end;
  end;
  // Hinter den Werten dieselben passenden Namen wie in der Abfolge (dort " test:= ").
  FServer.Rest := '';
  Open(cReportedAssignment);
  mHead := FView.Names(2);
  Assert.AreEqual('TestMode TraceEnabled TestOrder', FView.Names(5).Substring(Length(mHead) + 1), State);
end;

procedure TDpccTypingSequenceTests.ReportedTextInAFormUnitFalseAndTrueLead;
const
  cPlaces: array[0..1] of string = (cReportedBody + 'test :=', cReportedAssignment);
var
  mPlace, mHead: string;
begin
  FServer.AddFormFile;
  FServer.Rest := cMethodRest;
  for mPlace in cPlaces do
  begin
    Open(mPlace);
    Assert.IsTrue(FView.Shown, State);
    mHead := FView.Names(2);
    Assert.IsTrue((mHead = 'False True') or (mHead = 'True False'), State);
    Assert.AreEqual(FView.Names(1), FView.SelectedName, 'der erste Wert ist vorgewählt; ' + State);
    // Die Komponenten bleiben in der Liste, hinter allem, was zu Boolean passt.
    Assert.IsTrue(PositionOf('edtSearch') > PositionOf('test'), 'edtSearch hinter test; ' + State);
    Assert.IsTrue(PositionOf('btnRefresh') > PositionOf('test'), 'btnRefresh hinter test; ' + State);
    Assert.IsTrue(PositionOf('test') > PositionOf('TestOrder'), 'test hinter TestOrder; ' + State);
  end;
  // Mit Buchstaben: der Wert, der so beginnt, vorn und vorgewählt.
  Open(cReportedAssignment + 't');
  Assert.AreEqual('True', FView.Names(1), State);
  Assert.AreEqual('True', FView.SelectedName, State);
  Open(cReportedAssignment + 'f');
  Assert.AreEqual('False', FView.Names(1), State);
  Assert.AreEqual('False', FView.SelectedName, State);
  // Aufzählung: ebenso die Werte vorn.
  Open(cTypedEnumAssignment);
  Assert.AreEqual('tsPlain tsBold', FView.Names(2), State);
  Assert.AreEqual('tsPlain', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.RuleFormComponentsCountAsFields;
var
  mForm: string;
  mIndex: Integer;
begin
  FServer.AddFormFile;
  FServer.Rest := cMethodRest;
  // Integer: die Zielvariable passt und ist vorgewählt, beide Komponenten stehen markiert dahinter.
  Open(cTypedIntegerAssignment);
  Assert.IsTrue(FView.Shown, State);
  Assert.AreEqual('count', FView.SelectedName, State);
  Assert.IsTrue(PositionOf('edtSearch') > PositionOf('count'), 'edtSearch hinter count; ' + State);
  Assert.IsTrue(PositionOf('btnRefresh') > PositionOf('count'), 'btnRefresh hinter count; ' + State);
  mForm := '';
  for mIndex := 0 to High(FView.Items) do
  begin
    if FView.Items[mIndex].Name = 'edtSearch' then
    begin
      mForm := FView.Items[mIndex].Form;
    end;
  end;
  Assert.AreEqual('frmOrders', mForm, 'edtSearch trägt die Marke des Formulars; ' + State);
  // Der Name beginnt mit dem Getippten: am Anfang einer Anweisung steht die Komponente vorn und ist vorgewählt.
  Open(cReportedBody + 'ed');
  Assert.AreEqual('edtSearch', FView.Names(1), State);
  Assert.AreEqual('edtSearch', FView.SelectedName, State);
  // Rechts von "test := " (Boolean) bleibt sie auch bei "ed" hinter Assigned, das zu Boolean passt.
  Open(cReportedAssignment + 'ed');
  Assert.IsTrue((PositionOf('Assigned') >= 0) and (PositionOf('Assigned') < PositionOf('edtSearch')),
    'Assigned vor edtSearch; ' + State);
  // Nur die Mitte des Namens trägt das Getippte: Self, das so beginnt, steht davor.
  Open(cReportedAssignment + 'se');
  Assert.IsTrue((PositionOf('Self') >= 0) and (PositionOf('Self') < PositionOf('edtSearch')),
    'Self vor edtSearch bei "se"; ' + State);
end;

{ Das kurz aufgehende Fenster }

const
  // Die gemeldete Zeile: geöffnet hinter dem Leerzeichen nach ":=" (Editorspalte 11, Zeichen 10); kurz danach fehlt
  // das Leerzeichen im Puffer.
  cFlickerOpened = '  test := ';
  cFlickerStripped = '  test :=';
  cFlickerColumn = 11;

type
  /// <summary>Wort einer offenen Liste, wie das Plugin es führt (TDpccEditorCompletion.Recheck ohne Editor): Zeile
  /// beim letzten Abgleich, Wortanfang und am Zeilenende weggefallener Leerraum.</summary>
  TOpenWord = record
    Tabs: TDpccTabStops;
    LineText: string;
    WordStart: Integer;
    Lost: string;
    /// <summary>Cursor (0-basiert), Verschiebung des Wortanfangs und Stelle des störenden Zeichens beim letzten
    /// Abgleich.</summary>
    Character: Integer;
    Shift: TDpccWordShift;
    Index: Integer;
    /// <summary>Strg+Leertaste in ALineText an Editorspalte AColumn (ab 1): Wortanfang wie beim Öffnen.</summary>
    class function OpenAt(const ALineText: string; AColumn: Integer): TOpenWord; static;
    /// <summary>Abgleich mit der Zeile und der Spalte jetzt, in der Reihenfolge von Recheck: erst der Leerraum am
    /// Zeilenende, dann die Regel fürs Schließen. None: Die Liste bleibt offen.</summary>
    function Check(const ALineText: string; AColumn: Integer): TDpccCloseReason;
    /// <summary>Präfix, mit dem die Liste nach dem letzten Abgleich filtert.</summary>
    function Prefix: string;
    /// <summary>Zeile nach dem Übernehmen von AName: das Wort ab dem Wortanfang ersetzt, der weggefallene Leerraum
    /// davor. Das Einsetzen selbst (TCommitRun im Plugin) braucht den Editor; hier zählt, dass Wortanfang und
    /// gemerkter Leerraum zusammen diesen Text ergeben.</summary>
    function Committed(const AName: string): string;
  end;

class function TOpenWord.OpenAt(const ALineText: string; AColumn: Integer): TOpenWord;
begin
  Result := Default(TOpenWord);
  Result.Tabs := TDpccTabStops.Uniform(TDpccTabStops.cDefaultWidth);
  Result.LineText := ALineText;
  Result.Character := Result.Tabs.ColumnToIndex(ALineText, AColumn);
  Result.WordStart := TDpccWord.StartBefore(ALineText, Result.Character);
end;

function TOpenWord.Check(const ALineText: string; AColumn: Integer): TDpccCloseReason;
begin
  Character := Tabs.ColumnToIndex(ALineText, AColumn);
  Shift := TDpccCloseRules.TrailingBlanks(LineText, ALineText, Character, WordStart, Lost);
  Result := TDpccCloseRules.PopupWord(True, ALineText, WordStart, Character, Index);
  if Result = TDpccCloseReason.None then
  begin
    LineText := ALineText;
  end;
end;

function TOpenWord.Prefix: string;
begin
  Result := Copy(LineText, WordStart + 1, Character - WordStart);
end;

function TOpenWord.Committed(const AName: string): string;
begin
  Result := Copy(LineText, 1, WordStart) + Lost + AName +
    Copy(LineText, TDpccWord.EndAfter(LineText, Character) + 1, MaxInt);
end;

procedure TDpccTypingSequenceTests.ReportedFlickerTheListStaysOpenWhenTheBlankBehindTheAssignmentVanishes;
var
  mWord: TOpenWord;
  mColumn: Integer;
begin
  // Geöffnet hinter dem Leerzeichen: Wortanfang und Cursor an Zeichen 10. Unverändert bleibt die Liste offen.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.AreEqual(10, mWord.WordStart, 'Wortanfang beim Öffnen');
  Assert.IsTrue(mWord.Check(cFlickerOpened, cFlickerColumn) = TDpccCloseReason.None, 'unveränderte Zeile');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None, 'unveränderte Zeile: nichts nachgeführt');
  Assert.AreEqual('  test := True', mWord.Committed('True'), 'Übernehmen ohne Kürzung');
  // Dieselbe Zeile ohne das Leerzeichen am Ende. Die Spalte des Cursors zählt höchstens bis zur Länge der Zeile:
  // Zeichen 9, gleich, ob er in Spalte 11 hinter dem Zeilenende bleibt oder in Spalte 10 steht.
  for mColumn := cFlickerColumn - 1 to cFlickerColumn do
  begin
    mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
    Assert.IsTrue(mWord.Check(cFlickerStripped, mColumn) = TDpccCloseReason.None,
      Format('bleibt offen (Cursor in Spalte %d)', [mColumn]));
    Assert.AreEqual(9, mWord.Character, 'Cursor am Zeilenende');
    Assert.IsTrue(mWord.Shift = TDpccWordShift.Pulled, 'Wortanfang nachgezogen');
    Assert.AreEqual(9, mWord.WordStart, 'Wortanfang am Zeilenende');
    Assert.AreEqual(' ', mWord.Lost, 'das Leerzeichen ist gemerkt');
    Assert.AreEqual('', mWord.Prefix, 'Präfix bleibt leer: keine neue Anfrage, die laufende Antwort gilt');
    // Die nächsten Abgleiche (Zeitgeber alle 50 ms) finden nichts mehr zu tun.
    Assert.IsTrue(mWord.Check(cFlickerStripped, mColumn) = TDpccCloseReason.None, 'bleibt offen beim nächsten Mal');
    Assert.IsTrue(mWord.Shift = TDpccWordShift.None, 'nur einmal nachgezogen');
    Assert.AreEqual(9, mWord.WordStart);
    Assert.AreEqual(' ', mWord.Lost);
    // Übernehmen: das Leerzeichen kommt zurück, genau eines.
    Assert.AreEqual('  test := True', mWord.Committed('True'), 'Übernehmen setzt das Leerzeichen wieder davor');
  end;
end;

procedure TDpccTypingSequenceTests.ReportedFlickerTypingOnKeepsTheListAndOneBlank;
const
  cRefilled = '  test := T';
  cDirect = '  test :=T';
var
  mWord: TOpenWord;
begin
  // Cursor hinter dem Zeilenende, ein Buchstabe getippt: Der Editor füllt die Lücke, das Leerzeichen steht wieder.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.None, 'gekürzt: bleibt offen');
  Assert.IsTrue(mWord.Check(cRefilled, cFlickerColumn + 1) = TDpccCloseReason.None, 'weitergetippt: bleibt offen');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.Restored, 'Wortanfang wieder hinter dem Leerzeichen');
  Assert.AreEqual(10, mWord.WordStart);
  Assert.AreEqual('', mWord.Lost, 'nichts mehr gemerkt');
  Assert.AreEqual('T', mWord.Prefix);
  Assert.AreEqual('  test := True', mWord.Committed('True'), 'ein Leerzeichen, kein zweites');
  // Das Leerzeichen kommt allein zurück (erst die Lücke, dann der Buchstabe): ebenso.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.None);
  Assert.IsTrue(mWord.Check(cFlickerOpened, cFlickerColumn) = TDpccCloseReason.None, 'Leerzeichen wieder da');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.Restored);
  Assert.IsTrue(mWord.Check(cRefilled, cFlickerColumn + 1) = TDpccCloseReason.None, 'dann der Buchstabe');
  Assert.AreEqual('T', mWord.Prefix);
  Assert.AreEqual('  test := True', mWord.Committed('True'));
  // Der Cursor ist mit ans Zeilenende gewandert, der Buchstabe steht direkt hinter ":=": Die Liste filtert ab dort.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn - 1) = TDpccCloseReason.None);
  Assert.IsTrue(mWord.Check(cDirect, cFlickerColumn) = TDpccCloseReason.None, 'Buchstabe direkt hinter ":="');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None);
  Assert.AreEqual(9, mWord.WordStart);
  Assert.AreEqual('T', mWord.Prefix);
  Assert.AreEqual('  test := True', mWord.Committed('True'), 'das gemerkte Leerzeichen kommt zurück');
end;

procedure TDpccTypingSequenceTests.ReportedFlickerMovingBackStillCloses;
var
  mWord: TOpenWord;
  mIndex: Integer;
begin
  // Zeile unverändert, Cursor eine Spalte zurück: vor dem Wortanfang.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerOpened, cFlickerColumn - 1) = TDpccCloseReason.BeforeWord, 'eine Spalte zurück');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None, 'nichts nachgeführt');
  Assert.AreEqual(10, mWord.WordStart, 'Wortanfang unverändert');
  Assert.AreEqual('Cursor vor dem Wortanfang', TDpccCloseRules.Name(TDpccCloseReason.BeforeWord));
  // An den Zeilenanfang.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerOpened, 1) = TDpccCloseReason.BeforeWord, 'Zeilenanfang');
  // Leerzeichen weg und der Cursor steht vor dem Zeilenende: Er wurde bewegt.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn - 2) = TDpccCloseReason.BeforeWord,
    'gekürzt und zurückgegangen');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None);
  // Nach dem Nachziehen zurück: vor dem neuen Wortanfang.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.None);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn - 2) = TDpccCloseReason.BeforeWord,
    'nach dem Nachziehen zurückgegangen');
  // Andere Zeile: Dort fragt Recheck die Regel für den Leerraum gar nicht.
  Assert.IsTrue(TDpccCloseRules.PopupWord(False, '', 10, 0, mIndex) = TDpccCloseReason.OtherLine, 'andere Zeile');
end;

procedure TDpccTypingSequenceTests.ReportedFlickerDeletedTextStillCloses;
const
  cWithWord = '  test := Tr';
  cWithRest = '  test := ; // x';
var
  mWord: TOpenWord;
begin
  // Rücktaste über Leerzeichen und "=": Es fehlt mehr als Leerraum.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check('  test :', 9) = TDpccCloseReason.BeforeWord, '"=" gelöscht');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None, 'nichts nachgeführt');
  Assert.AreEqual(10, mWord.WordStart);
  Assert.AreEqual('', mWord.Lost);
  // Das getippte Wort und das Leerzeichen davor gelöscht.
  mWord := TOpenWord.OpenAt(cWithWord, Length(cWithWord) + 1);
  Assert.AreEqual(10, mWord.WordStart);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn - 1) = TDpccCloseReason.BeforeWord, 'Wort gelöscht');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None);
  // Hinter dem Cursor stand Text; jetzt endet die Zeile vor dem Wortanfang.
  mWord := TOpenWord.OpenAt(cWithRest, cFlickerColumn);
  Assert.AreEqual(10, mWord.WordStart);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.BeforeWord, 'Rest der Zeile gelöscht');
  // Die Zeile ist kürzer, aber eine andere (Zeile gelöscht, die nächste rückt nach).
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check('  best :=', cFlickerColumn) = TDpccCloseReason.BeforeWord, 'anderer Text');
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check('', cFlickerColumn) = TDpccCloseReason.BeforeWord, 'leere Zeile statt der Zuweisung');
  // Nach dem Nachziehen weiter gelöscht: schließt.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.None);
  Assert.IsTrue(mWord.Check('  test :', 9) = TDpccCloseReason.BeforeWord, 'nach dem Nachziehen "=" gelöscht');
end;

procedure TDpccTypingSequenceTests.ReportedFlickerWithTabsTheListStaysOpenToo;
const
  cTabOpened = #9'test :='#9;
  cTabStripped = #9'test :=';
  cMixedOpened = '  test :='#9' ';
  cIndentOnly = '    ';
var
  mWord: TOpenWord;
  mTabs: TDpccTabStops;
  mColumn: Integer;
begin
  mTabs := TDpccTabStops.Uniform(TDpccTabStops.cDefaultWidth);
  // Einzug mit Tab, Tab hinter ":=": Der Cursor steht in Spalte 17, das ist Zeichen 9.
  mColumn := mTabs.IndexToColumn(cTabOpened, Length(cTabOpened));
  Assert.AreEqual(17, mColumn, 'Spalte hinter dem zweiten Tab');
  mWord := TOpenWord.OpenAt(cTabOpened, mColumn);
  Assert.AreEqual(9, mWord.WordStart, 'Wortanfang hinter dem Tab');
  Assert.IsTrue(mWord.Check(cTabStripped, mColumn) = TDpccCloseReason.None, 'Tab am Zeilenende weg: bleibt offen');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.Pulled);
  Assert.AreEqual(8, mWord.WordStart);
  Assert.AreEqual(#9, mWord.Lost, 'der Tab ist gemerkt');
  Assert.AreEqual(#9'test :='#9'True', mWord.Committed('True'), 'Übernehmen setzt den Tab wieder davor');
  // Der Tab steht wieder, ein Buchstabe dahinter.
  Assert.IsTrue(mWord.Check(cTabOpened + 'T', mColumn + 1) = TDpccCloseReason.None, 'weitergetippt');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.Restored);
  Assert.AreEqual(9, mWord.WordStart);
  Assert.AreEqual(#9'test :='#9'True', mWord.Committed('True'));
  // Zurückgehen in der Zeile mit Tabs schließt weiter: Spalte 16 ist das Zeichen vor dem zweiten Tab.
  mWord := TOpenWord.OpenAt(cTabOpened, mColumn);
  Assert.IsTrue(mWord.Check(cTabOpened, mTabs.IndexToColumn(cTabOpened, 8)) = TDpccCloseReason.BeforeWord,
    'vor den Tab zurück');
  // Tab und Leerzeichen hinter ":=": beides fällt weg, beides ist gemerkt.
  mColumn := mTabs.IndexToColumn(cMixedOpened, Length(cMixedOpened));
  mWord := TOpenWord.OpenAt(cMixedOpened, mColumn);
  Assert.AreEqual(11, mWord.WordStart);
  Assert.IsTrue(mWord.Check(cFlickerStripped, mColumn) = TDpccCloseReason.None, 'Tab und Leerzeichen weg');
  Assert.AreEqual(9, mWord.WordStart);
  Assert.AreEqual(#9' ', mWord.Lost);
  Assert.AreEqual(cMixedOpened + 'True', mWord.Committed('True'));
  // In zwei Schritten weggefallen: erst das Leerzeichen, dann der Tab.
  mWord := TOpenWord.OpenAt(cMixedOpened, mColumn);
  Assert.IsTrue(mWord.Check('  test :='#9, mColumn) = TDpccCloseReason.None, 'erst das Leerzeichen');
  Assert.AreEqual(' ', mWord.Lost);
  Assert.IsTrue(mWord.Check(cFlickerStripped, mColumn) = TDpccCloseReason.None, 'dann der Tab');
  Assert.AreEqual(#9' ', mWord.Lost, 'in der Reihenfolge der Zeile');
  Assert.AreEqual(cMixedOpened + 'True', mWord.Committed('True'));
  // Die Zeile bestand nur aus Einzug (vier Leerzeichen, Liste dahinter geöffnet) und ist jetzt leer.
  mWord := TOpenWord.OpenAt(cIndentOnly, Length(cIndentOnly) + 1);
  Assert.AreEqual(4, mWord.WordStart);
  Assert.IsTrue(mWord.Check('', Length(cIndentOnly) + 1) = TDpccCloseReason.None, 'Einzug weg: bleibt offen');
  Assert.AreEqual(0, mWord.WordStart);
  Assert.AreEqual(cIndentOnly, mWord.Lost);
  Assert.AreEqual('    True', mWord.Committed('True'), 'der Eintrag steht wieder im Einzug');
end;

procedure TDpccTypingSequenceTests.ReportedFlickerABlankTypedBehindTheWordStartStillCloses;
const
  cWithLetter = '  test := t';
var
  mWord: TOpenWord;
begin
  // Geöffnet direkt hinter ":=" (Wortanfang 9), nichts weggefallen: Ein Leerzeichen schließt.
  mWord := TOpenWord.OpenAt(cFlickerStripped, cFlickerColumn - 1);
  Assert.AreEqual(9, mWord.WordStart);
  Assert.IsTrue(mWord.Check(cFlickerOpened, cFlickerColumn) = TDpccCloseReason.NonIdentifier, 'Leerzeichen getippt');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.None, 'kein Leerraum gemerkt, nichts nachgeführt');
  Assert.AreEqual(' ', string(cFlickerOpened[mWord.Index]), 'das Leerzeichen hinter ":="');
  // Ebenso Leerzeichen und Buchstabe auf einmal (Cursor stand hinter dem Zeilenende).
  mWord := TOpenWord.OpenAt(cFlickerStripped, cFlickerColumn);
  Assert.AreEqual(9, mWord.WordStart);
  Assert.IsTrue(mWord.Check(cWithLetter, cFlickerColumn + 1) = TDpccCloseReason.NonIdentifier,
    'Leerzeichen und Buchstabe');
  Assert.AreEqual(11, mWord.Character, 'Cursor hinter dem Buchstaben');
  Assert.AreEqual(' ', string(cWithLetter[mWord.Index]));
  // Leerraum weggefallen, dann hinter dem Zeilenende ein Leerzeichen getippt: Das erste ist das zurückgeschriebene,
  // das zweite ist getippt und schließt.
  mWord := TOpenWord.OpenAt(cFlickerOpened, cFlickerColumn);
  Assert.IsTrue(mWord.Check(cFlickerStripped, cFlickerColumn) = TDpccCloseReason.None);
  Assert.IsTrue(mWord.Check(cFlickerOpened + ' ', cFlickerColumn + 1) = TDpccCloseReason.NonIdentifier,
    'zweites Leerzeichen');
  Assert.IsTrue(mWord.Shift = TDpccWordShift.Restored);
  Assert.AreEqual(11, mWord.Index, 'das zweite Leerzeichen');
end;

{ Der gemeldete Punkt }

type
  /// <summary>Eintrag mit Platzhaltern, eingesetzt wie im Plugin (TDpccEditorCompletionCommit.CommitPlaceholders, ohne
  /// Editor): Der Bereich des Eintrags in der Zeile des Cursors weicht dem Text der Vorlage mit dem Einzug der Zeile
  /// und den Zeilenumbrüchen des Texts, alles andere bleibt.</summary>
  TInsertedTemplate = record
    /// <summary>Text vor und nach dem Einsetzen.</summary>
    Before: string;
    After: string;
    /// <summary>Anfang der Vorlage in After (Zeichen ab 0).</summary>
    Offset: Integer;
    Expansion: TDpccPlaceholderExpansion;
    /// <summary>AItem in AText an der Stelle ALine/ACharacter (0-basiert) einsetzen.</summary>
    class function Insert(const AText: string; ALine, ACharacter: Integer;
      const AItem: TDpccCompletionItem): TInsertedTemplate; static;
    /// <summary>Zeile ALine (0-basiert) von AText ohne Zeilenende.</summary>
    class function LineOf(const AText: string; ALine: Integer): string; static;
  end;

class function TInsertedTemplate.LineOf(const AText: string; ALine: Integer): string;
var
  mLines: TArray<string>;
begin
  Result := '';
  mLines := AText.Split([cBreak]);
  if (ALine >= 0) and (ALine <= High(mLines)) then
  begin
    Result := mLines[ALine];
  end;
end;

class function TInsertedTemplate.Insert(const AText: string; ALine, ACharacter: Integer;
  const AItem: TDpccCompletionItem): TInsertedTemplate;
var
  mLines: TArray<string>;
  mIndex, mLineStart: Integer;
begin
  Result := Default(TInsertedTemplate);
  Result.Before := AText;
  mLines := AText.Split([cBreak]);
  mLineStart := 0;
  for mIndex := 0 to ALine - 1 do
  begin
    Inc(mLineStart, Length(mLines[mIndex]) + Length(cBreak));
  end;
  // Wie im Plugin: ab dem Anfang des Bereichs, den der Eintrag nennt, bis zum Cursor.
  Assert.IsTrue(AItem.HasTextEdit and (AItem.TextEdit.StartLine = ALine), 'der Eintrag nennt seinen Bereich');
  Result.Offset := mLineStart + AItem.TextEdit.StartCharacter;
  Result.Expansion := TDpccPlaceholderText.Expand(AItem.PlaceholderText, TTextLines.IndentOf(mLines[ALine]),
    TTextLines.LineBreakOf(AText));
  Result.After := Copy(AText, 1, Result.Offset) + Result.Expansion.Text +
    Copy(AText, mLineStart + ACharacter + 1, MaxInt);
end;

function TDpccTypingSequenceTests.DisplayPositionOf(const AName: string): Integer;
var
  mPosition: Integer;
begin
  Result := -1;
  if FView = nil then
  begin
    Exit;
  end;
  for mPosition := 0 to High(FView.Order) do
  begin
    if not TDpccRanking.IsHeader(FView.Order[mPosition]) and (FView.Items[FView.Order[mPosition]].Name = AName) then
    begin
      Exit(mPosition);
    end;
  end;
end;

procedure TDpccTypingSequenceTests.AcceptVarBehindTheReportedDot;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  OpenMembers(cReportedDot + 'v');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(DisplayPositionOf('var') >= 0, 'die Vorlage var steht in der Liste; ' + State);
  FController.Select(DisplayPositionOf('var'));
  Assert.AreEqual('var', FView.SelectedName, 'var gewählt; ' + State);
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('var', FCommitted, 'Enter übernimmt die Vorlage');
  Assert.IsTrue(FCommittedItem.Postfix, 'eine Postfix-Vorlage');
  Assert.AreEqual('var ${1:Value} := test;$0', FCommittedItem.PlaceholderText, 'Text mit Platzhaltern');
end;

procedure TDpccTypingSequenceTests.ReportedDotAMemberIsPreselectedNeverATemplate;
var
  mItem: TDpccCompletionItem;
  mPosition, mRound: Integer;
  mSeenTemplate: Boolean;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  // Runde 0 ohne gelernte Gewichtung; Runde 1, nachdem die Vorlage tryf sechsmal übernommen wurde ("häufig").
  for mRound := 0 to 1 do
  begin
    OpenMembers(cReportedMemberDot + 't');
    Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
    Assert.IsFalse(FController.Passive, 'Enter gehört der Liste');
    Assert.AreEqual('Text', FView.SelectedName, Format('vorgewählt ist der Member (Runde %d); %s', [mRound, State]));
    Assert.IsTrue(FController.SelectedItem(mItem) and not mItem.Postfix, 'der vorgewählte Eintrag ist keine Vorlage');
    Assert.AreEqual(0, PositionOf('Text'), 'der Member steht vorn; ' + State);
    Assert.IsTrue(PositionOf('tryf') > 0, 'die Vorlage tryf steht dahinter; ' + State);
    // Erst alle Member, dann nur noch Vorlagen.
    mSeenTemplate := False;
    for mPosition := 0 to High(FView.Order) do
    begin
      if TDpccRanking.IsHeader(FView.Order[mPosition]) then
      begin
        Continue;
      end;
      if FView.Items[FView.Order[mPosition]].Postfix then
      begin
        mSeenTemplate := True;
      end
      else
      begin
        Assert.IsFalse(mSeenTemplate, 'kein Member hinter einer Vorlage; ' + State);
      end;
    end;
    Assert.IsTrue(mSeenTemplate, 'die Liste zeigt Vorlagen; ' + State);
    if mRound = 0 then
    begin
      Assert.IsTrue(FController.SelectedItem(mItem), 'ein Eintrag ist gewählt');
      mItem := FView.Items[FView.Order[DisplayPositionOf('tryf')]];
      FUsage := TDpccUsage.Create;
      for mPosition := 1 to TDpccUsage.cFrequentCount + 1 do
      begin
        FUsage.Record_(mItem);
      end;
    end;
  end;
end;

procedure TDpccTypingSequenceTests.ReportedDotTodayWithoutMembersTheFirstTemplateIsPreselected;
var
  mItem: TDpccCompletionItem;
  mPosition: Integer;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  OpenMembers(cReportedDot + 'v');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mPosition := 0 to High(FView.Order) do
  begin
    Assert.IsTrue(TDpccRanking.IsHeader(FView.Order[mPosition]) or FView.Items[FView.Order[mPosition]].Postfix,
      'nur Vorlagen; ' + State);
  end;
  Assert.IsTrue(FController.SelectedItem(mItem) and mItem.Postfix, 'eine Vorlage ist vorgewählt; ' + State);
  Assert.AreEqual(FView.Names(1), FView.SelectedName, 'die erste; ' + State);
  Assert.IsTrue(PositionOf('var') >= 0, 'var ist darunter; ' + State);
end;

procedure TDpccTypingSequenceTests.ReportedDotTheLogTellsWhetherTheEntryWasPreselectedOrChosen;
var
  mCount, mPlace: Integer;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  // Enter auf dem vorgewählten Member.
  OpenMembers(cReportedMemberDot + 't');
  mCount := TDpccRanking.ItemCount(FView.Order);
  FLogged := nil;
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('Text', FCommitted, 'Enter übernimmt den Member');
  Assert.AreEqual(1, Integer(Length(FLogged)), 'eine Zeile');
  Assert.AreEqual(Format('Vervollständigung: übernommen wird Eintrag an Stelle 1 von %d, vorgewählt', [mCount]),
    FLogged[0]);
  // Mit der Maus oder den Pfeiltasten auf die Vorlage tryf gegangen, dann Enter.
  OpenMembers(cReportedMemberDot + 't');
  mPlace := PositionOf('tryf') + 1;
  FController.Select(DisplayPositionOf('tryf'));
  FLogged := nil;
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('tryf', FCommitted, 'Enter übernimmt die Vorlage');
  Assert.AreEqual(1, Integer(Length(FLogged)), 'eine Zeile');
  Assert.AreEqual(Format('Vervollständigung: übernommen wird Postfix-Vorlage an Stelle %d von %d, selbst gewählt ' +
    '(Pfeiltasten oder Maus)', [mPlace, mCount]), FLogged[0]);
end;

procedure TDpccTypingSequenceTests.ReportedDotAcceptingVarWritesTheLineWithOnePlaceholder;
var
  mText: string;
  mLine, mCharacter, mIndex: Integer;
  mInserted: TInsertedTemplate;
  mBefore, mAfter: TArray<string>;
  mSession: TDpccPlaceholderSession;
begin
  AcceptVarBehindTheReportedDot;
  mText := TTypingSequenceServer.TextOf(cReportedDot + 'v' + cMethodRest);
  TTypingSequenceServer.CursorOf(cReportedDot + 'v', mLine, mCharacter);
  Assert.AreEqual('  test.v', TInsertedTemplate.LineOf(mText, mLine), 'Zeile vor dem Übernehmen');
  Assert.AreEqual('  myint', TInsertedTemplate.LineOf(mText, mLine - 3), 'die unfertige Deklaration darüber');
  // Der Bereich des Eintrags: der Ausdruck samt Punkt und v, ohne den Einzug.
  Assert.AreEqual(mLine, FCommittedItem.TextEdit.StartLine, 'Bereich: Zeile');
  Assert.AreEqual(2, FCommittedItem.TextEdit.StartCharacter, 'Bereich: ab dem Ausdruck');
  Assert.AreEqual(0, Integer(Length(FCommittedItem.AdditionalEdits)), 'keine weitere Änderung');
  mInserted := TInsertedTemplate.Insert(mText, mLine, mCharacter, FCommittedItem);
  // Nur diese Zeile ändert sich; der Einzug bleibt.
  mBefore := mInserted.Before.Split([cBreak]);
  mAfter := mInserted.After.Split([cBreak]);
  Assert.AreEqual(Integer(Length(mBefore)), Integer(Length(mAfter)), 'gleich viele Zeilen');
  for mIndex := 0 to High(mBefore) do
  begin
    if mIndex = mLine then
    begin
      Assert.AreEqual('  var Value := test;', mAfter[mIndex], 'die Zeile nach dem Übernehmen');
    end
    else
    begin
      Assert.AreEqual(mBefore[mIndex], mAfter[mIndex], Format('Zeile %d bleibt', [mIndex + 1]));
    end;
  end;
  // Ein Platzhalter und die Endposition ("2 Platzhalter" im Protokoll des Plugins), Fußzeile 1 / 1.
  Assert.AreEqual(2, Integer(Length(mInserted.Expansion.Stops)), 'Platzhalter und Endposition');
  mSession := TDpccPlaceholderSession.Create(mInserted.After, mInserted.Offset, mInserted.Expansion);
  try
    Assert.AreEqual(1, mSession.Position, 'Fußzeile: Platzhalter 1');
    Assert.AreEqual(1, mSession.Count, 'Fußzeile: von 1');
    Assert.AreEqual('Value', mSession.FieldText(mSession.Current), 'markiert');
    Assert.AreEqual(mInserted.Offset + Length('var '), mSession.Current.Start, 'Value hinter "var "');
  finally
    mSession.Free;
  end;
end;

procedure TDpccTypingSequenceTests.ReportedDotTabAtTheOnlyPlaceholderEndsAtTheLineEndAndKeepsTheLine;
const
  cLine = '  var Value := test;';
  cRenamed = '  var ok := test;';
var
  mText, mTyped: string;
  mLine, mCharacter, mEndLine, mEndCharacter: Integer;
  mInserted: TInsertedTemplate;
  mSession: TDpccPlaceholderSession;
begin
  AcceptVarBehindTheReportedDot;
  mText := TTypingSequenceServer.TextOf(cReportedDot + 'v' + cMethodRest);
  TTypingSequenceServer.CursorOf(cReportedDot + 'v', mLine, mCharacter);
  mInserted := TInsertedTemplate.Insert(mText, mLine, mCharacter, FCommittedItem);
  // Tab gleich nach dem Übernehmen: kein nächster Platzhalter, der Modus endet an der Endposition.
  mSession := TDpccPlaceholderSession.Create(mInserted.After, mInserted.Offset, mInserted.Expansion);
  try
    Assert.IsFalse(mSession.Next, 'Tab: es gibt keinen nächsten Platzhalter');
    Assert.AreEqual(0, mSession.CurrentNumber, 'der Modus ist vorbei');
    Assert.AreEqual(mInserted.After, mSession.Text, 'der Text ist derselbe wie nach dem Übernehmen');
    TDpccPlaceholderSession.Locate(mSession.Text, mSession.FinalOffset, mEndLine, mEndCharacter);
    Assert.AreEqual(mLine, mEndLine, 'Endposition: dieselbe Zeile');
    Assert.AreEqual(Integer(Length(cLine)), mEndCharacter, 'Endposition: hinter dem Strichpunkt am Zeilenende');
    Assert.AreEqual(cLine, TInsertedTemplate.LineOf(mSession.Text, mEndLine), 'die Zeile steht noch da');
    Assert.AreEqual('  test := true;', TInsertedTemplate.LineOf(mSession.Text, mEndLine - 1), 'die Zeile darüber');
    Assert.AreEqual('  FOrders.Free;', TInsertedTemplate.LineOf(mSession.Text, mEndLine + 1), 'die Zeile darunter');
  finally
    mSession.Free;
  end;
  // Erst einen Namen über die Vorgabe getippt, dann Tab.
  mSession := TDpccPlaceholderSession.Create(mInserted.After, mInserted.Offset, mInserted.Expansion);
  try
    mTyped := Copy(mInserted.After, 1, mSession.Current.Start) + 'ok' +
      Copy(mInserted.After, mSession.Current.Stop + 1, MaxInt);
    Assert.IsTrue(mSession.Update(mTyped), 'Tippen im Platzhalter lässt den Modus laufen');
    Assert.AreEqual(0, Integer(Length(mSession.MirrorEdits)), 'nichts anzugleichen');
    Assert.IsFalse(mSession.Next, 'Tab: es gibt keinen nächsten Platzhalter');
    Assert.AreEqual(mTyped, mSession.Text, 'der Text ist der getippte');
    TDpccPlaceholderSession.Locate(mSession.Text, mSession.FinalOffset, mEndLine, mEndCharacter);
    Assert.AreEqual(mLine, mEndLine, 'Endposition: dieselbe Zeile');
    Assert.AreEqual(Integer(Length(cRenamed)), mEndCharacter, 'Endposition: hinter dem Strichpunkt am Zeilenende');
    Assert.AreEqual(cRenamed, TInsertedTemplate.LineOf(mSession.Text, mEndLine), 'die Zeile mit dem Namen');
  finally
    mSession.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccTypingSequenceTests);

end.
