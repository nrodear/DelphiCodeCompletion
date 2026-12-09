unit dpcc.Common.Lsp.Completion.TypingSequence.Tests;

// Tippabfolge "var-Abschnitt und erste Zuweisung in einer Methode" gegen die Antwort des Servers
// (textDocument/completion über den Dispatcher, Vorgaben nach der Installation: Schlüsselwörter an). Text und
// Zwischenstände stehen in dpcc.Common.Lsp.Completion.TypingSequence.Fixture; gefragt wird an jedem Zwischenstand,
// also im unfertigen Text, nicht erst am Ende.
// Je Schritt der Abfolge stehen hier die Erwartungen des Entwicklers als eigene Tests. Wo der Server heute anders
// antwortet, bleibt die Erwartung als Test stehen, ist aber mit [Ignore('Befund: …')] stillgelegt; daneben hält ein
// aktiver Test "…Today…" fest, was heute kommt. Wird der Befund behoben, schlägt der Today-Test fehl: dann ihn
// entfernen und das [Ignore] der Erwartung löschen.
// Die Reihenfolge hier ist die des Servers. Was der Entwickler in der IDE sieht, ordnet das Plugin neu; das prüft
// dpcc.Core.Completion.TypingSequence.Tests.
// Zwei Regeln gelten über die Abfolge hinaus und haben eigene Tests ("Rule…"): Am Anfang einer Deklaration trägt
// das Schlüsselwort, das mit dem Getippten beginnt, preselect (das Plugin stellt es nach vorn); direkt nach ":="
// stehen die Werte des erwarteten Typs vorn (Aufzählung, Boolean) und die Zielvariable hinter den übrigen passenden
// Einträgen.
// Dazu der gemeldete Text ("ReportedText…"): dieselbe Zuweisung mit zwei Leerzeichen Einzug und Leerzeichen um
// ":=", in der unfertigen und in der fertigen Methode, ohne und mit Formulardatei neben der Unit. Mit Formulardatei
// markiert der Server die Komponenten (data.form), stellt sie aber nicht voran: Sie zählen wie gewöhnliche Felder.
// Der gemeldete Punkt ("ReportedDot…"): "  test." im Rumpf, darüber im var-Abschnitt eine unfertige Deklaration
// (Syntaxfehler). Die Vorlage var ersetzt nur den Ausdruck vor dem Punkt, nichts trägt preselect, und Member stehen
// vor den Vorlagen.

interface

uses
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TypingSequence.Fixture;

const
  cFindingKeywordsOnly =
    'Befund: zwischen Methodenkopf und Rumpf stehen neben den Schlüsselwörtern auch Bezeichner ' +
    '(bei "v": Val, Variant, vkReturn vor var)';
  cFindingNewName =
    'Befund: beim Namen einer neuen Variable im var-Abschnitt antwortet der Server mit der ganzen Liste des ' +
    'Gültigkeitsbereichs, vorn das getippte Wort selbst als Variable';
  cFindingBeginOnly =
    'Befund: nach dem var-Abschnitt stehen neben begin auch Bezeichner, vorn das getippte Wort selbst als ' +
    'Variable (b, be)';
  cFindingLocalOrder =
    'Befund: bei "t" im Rumpf reiht der Server das geerbte Feld Tag vor die lokale Variable test (das Plugin ' +
    'stellt test nach vorn)';

  // Getippter Text für die Regeln über die Abfolge hinaus: zwei lokale Variablen einer Aufzählung bzw. Integer und
  // die Zuweisung an die zuerst deklarierte, bis hinter ":= ".
  cTypedEnumAssignment = 'var' + cBreak + '  mode, style: TextStyle;' + cBreak + 'begin' + cBreak + '  mode := ';
  cTypedIntegerAssignment = 'var' + cBreak + '  count, other: Integer;' + cBreak + 'begin' + cBreak + '  count := ';

type
  [TestFixture]
  TCompletionTypingSequenceTests = class
  private
    FServer: TTypingSequenceServer;
    FAnswer: TJSONObject;
    /// <summary>Antwort am Zwischenstand; gehört dem Test und wird in TearDown freigegeben.</summary>
    function Ask(AStage: TTypingStage): TJSONObject; overload;
    function Ask(const ATyped: string): TJSONObject; overload;
    function Ask(const ATyped, ATrigger: string): TJSONObject; overload;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Die Tabelle der Zwischenstände: Jeder Stand setzt den vorigen fort, der letzte ist zeichengenau
    /// der getippte Text; die Ausgangslage ist die leere Zeile unter dem Kopf, Cursor in Spalte 1.</summary>
    [Test]
    procedure StagesBuildTheTypedTextLetterByLetter;

    { Schritt 1: v, va, var in Spalte 1 zwischen Kopf und Rumpf }

    /// <summary>Das Schlüsselwort var wird bei v, va und var angeboten.</summary>
    [Test]
    procedure Step1VarIsOfferedForEachTypedLetter;
    /// <summary>Die Stelle kennt die Schlüsselwörter eines Deklarationsteils: var, const, type, begin, procedure.
    /// </summary>
    [Test]
    procedure Step1DeclarationKeywordsOfThePlaceAreOffered;
    /// <summary>Schlüsselwörter für Anweisungen (if, while, try) gehören nicht an die Stelle.</summary>
    [Test]
    procedure Step1StatementKeywordsAreNotOffered;
    /// <summary>Erwartung: nur Schlüsselwörter, keine Variablen, Typen oder Routinen.</summary>
    [Test]
    [Ignore(cFindingKeywordsOnly)]
    procedure Step1OnlyKeywordsBetweenHeadAndBody;
    /// <summary>Heute: Bezeichner stehen neben und bei v, va vor dem Schlüsselwort; erst bei var steht es vorn.
    /// </summary>
    [Test]
    procedure Step1TodayIdentifiersStandBesideTheKeyword;

    { Schritt 2: der Name einer neuen Variable im var-Abschnitt }

    /// <summary>Erwartung: nichts zu vervollständigen, also keine Einträge.</summary>
    [Test]
    [Ignore(cFindingNewName)]
    procedure Step2NewNameInVarSectionGetsNoEntries;
    /// <summary>Heute: die Liste des Gültigkeitsbereichs, vorn das getippte Wort selbst als Variable.</summary>
    [Test]
    procedure Step2TodayScopeListLedByTheTypedWordItself;

    { Schritt 3: Leerzeichen, Doppelpunkt, Leerzeichen }

    /// <summary>Hinter dem Doppelpunkt (mit und ohne Leerzeichen, noch ohne Buchstaben) nur Typen.</summary>
    [Test]
    procedure Step3OnlyTypesRightAfterTheColon;

    { Schritt 4: B, Bo, Boo nach dem Doppelpunkt }

    /// <summary>Nur Typen, keine Variablen, Konstanten oder Routinen.</summary>
    [Test]
    procedure Step4OnlyTypesWhileTypingTheTypeName;
    /// <summary>Boolean ist bei B, Bo und Boo dabei.</summary>
    [Test]
    procedure Step4BooleanIsOfferedForEachTypedLetter;
    /// <summary>Erwartung: Boolean steht bei Boo vorn (Reihenfolge des Servers), vor BOOL aus der eingebundenen
    /// Unit: gebräuchlicher Grundtyp an einer Typ-Stelle.</summary>
    [Test]
    procedure Step4BooleanLeadsTheServerOrderForBoo;
    /// <summary>Übernehmen ergibt Boolean: Der Eintrag setzt sein label ein (kein eigener Einfügetext).</summary>
    [Test]
    procedure Step4AcceptingInsertsBoolean;

    { Schritt 5: Semikolon, Enter }

    /// <summary>Semikolon und Zeilenumbruch als Auslöser bringen keine Einträge.</summary>
    [Test]
    procedure Step5SemicolonAndEnterBringNoEntries;

    { Schritt 6: b, be, begin in Spalte 1 nach dem var-Abschnitt }

    /// <summary>Das Schlüsselwort begin wird bei b, be und begin angeboten.</summary>
    [Test]
    procedure Step6BeginIsOfferedForEachTypedLetter;
    /// <summary>Erwartung: nur Schlüsselwörter.</summary>
    [Test]
    [Ignore(cFindingBeginOnly)]
    procedure Step6OnlyKeywordsAfterTheVarSection;
    /// <summary>Heute: bei b und be steht das getippte Wort selbst als Variable vorn, begin dahinter; erst das
    /// ausgeschriebene begin steht vorn.</summary>
    [Test]
    procedure Step6TodayTypedWordItselfLeadsAsVariable;

    { Schritt 7: Enter, ein Leerzeichen, t, te im Rumpf }

    /// <summary>Die lokale Variable test ist bei t und te dabei, als Variable vom Typ Boolean.</summary>
    [Test]
    procedure Step7LocalVariableIsOffered;
    /// <summary>Ohne Buchstaben (nur der Einzug) steht test vor allem anderen.</summary>
    [Test]
    procedure Step7LocalVariableLeadsBeforeTheFirstLetter;
    /// <summary>Bei te steht test vor Feldern, Methoden, Typen und Units.</summary>
    [Test]
    procedure Step7LocalVariableLeadsForTe;
    /// <summary>Erwartung: auch bei t steht test vorn (Reihenfolge des Servers).</summary>
    [Test]
    [Ignore(cFindingLocalOrder)]
    procedure Step7LocalVariableLeadsTheServerOrderForT;
    /// <summary>Heute: das geerbte Feld Tag steht vor test.</summary>
    [Test]
    procedure Step7TodayInheritedFieldPrecedesTheLocalForT;
    /// <summary>Übernehmen ergibt test: Der Eintrag setzt sein label ein.</summary>
    [Test]
    procedure Step7AcceptingInsertsTest;

    { Schritt 8 und 9: ":=", Leerzeichen, dann t, tr }

    /// <summary>True ist bei t, tr und true dabei, als Wert, der zum Typ der linken Seite passt.</summary>
    [Test]
    procedure Step9TrueIsOfferedAsFittingValue;
    /// <summary>Einträge, die zum Typ Boolean passen, stehen vor allen anderen.</summary>
    [Test]
    procedure Step9FittingEntriesPrecedeTheOthers;
    /// <summary>Bei tr steht True vorn; bei f entsprechend False.</summary>
    [Test]
    procedure Step9TrueLeadsForTr;
    /// <summary>True steht schon bei t vorn; die Variable test selbst steht hinter den übrigen passenden Einträgen.
    /// </summary>
    [Test]
    procedure Step9TrueLeadsForT;
    /// <summary>Nach ":=" und ":= " ohne Buchstaben stehen False und True vorn.</summary>
    [Test]
    procedure Step9TrueAndFalseLeadWithoutALetter;

    { Schritt 10: Semikolon }

    /// <summary>Das Semikolon am Ende bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure Step10SemicolonBringsNoEntries;

    { Regel 1 über die Abfolge hinaus: Schlüsselwort am Anfang einer Deklaration }

    /// <summary>Am Anfang einer Deklaration (unter dem Kopf, nach dem var-Abschnitt) trägt das Schlüsselwort, das
    /// mit dem Getippten beginnt, preselect: var, begin, procedure, const, type. Bezeichner tragen es nie.</summary>
    [Test]
    procedure RuleKeywordAtADeclarationStartIsMarkedForPreselection;
    /// <summary>Kein preselect, wo ein Name folgen muss (direkt hinter var) und wo Bezeichner gelten (im Rumpf, auch
    /// nach einer Anweisung): Dort bleibt die lokale Variable vor to, try und then.</summary>
    [Test]
    procedure RuleNoPreselectionBehindVarAndInTheBody;

    { Regel 2 über die Abfolge hinaus: Werte des erwarteten Typs nach ":=" }

    /// <summary>Aufzählung: die Werte vorn, die Zielvariable als data.target hinter der anderen passenden Variable.
    /// </summary>
    [Test]
    procedure RuleEnumValuesLeadAndTheTargetFollows;
    /// <summary>Integer hat keine eigenen Werte: kein True oder False ohne Buchstaben, kein data.target, die
    /// Zielvariable bleibt vor der später deklarierten.</summary>
    [Test]
    procedure RuleIntegerAssignmentStaysAsItWas;
    /// <summary>Boolean: False und True kommen als Werte nur, wenn ihr Name mit dem Getippten beginnt; bei "e"
    /// bleiben sie gewöhnliche Einträge. Ist die Zielvariable ganz getippt, steht sie vorn. Ein zusammengesetztes
    /// Ziel ("Self.TestMode := ") bekommt die Werte, aber kein data.target.</summary>
    [Test]
    procedure RuleBooleanValuesOnlyByTheirStartAndTheTargetWhenTypedInFull;
    /// <summary>Ein Feld als Ziel ("TestMode := ") verhält sich wie die lokale Variable: die Werte vorn, das Feld
    /// als data.target hinter den übrigen passenden Einträgen.</summary>
    [Test]
    procedure RuleBooleanFieldAsTargetGetsTheValuesToo;

    { Der gemeldete Text: "  test := " mit zwei Leerzeichen Einzug und Leerzeichen um ":=" }

    /// <summary>Der gemeldete Text zeichengenau; der Cursor steht hinter dem Leerzeichen nach ":=".</summary>
    [Test]
    procedure ReportedTextIsTheSequenceWithBlanksAroundTheAssignment;
    /// <summary>Am gemeldeten Text stehen False und True vorn: hinter "test :=" wie hinter "test := ", in der
    /// unfertigen Methode wie in der fertigen (darunter eine weitere Anweisung und "end;").</summary>
    [Test]
    procedure ReportedTextFalseAndTrueLead;
    /// <summary>Erst die Formulardatei neben der Unit markiert die Komponenten (data.form); sie stehen je einmal in
    /// der Liste, wie gewöhnliche Felder hinter der lokalen Variable.</summary>
    [Test]
    procedure FormFileMarksTheComponentsAsFields;
    /// <summary>Der gemeldete Text in einer Unit mit Formulardatei: False und True vorn; die Komponenten stehen
    /// nicht davor, sondern als gewöhnliche Felder hinter allem, was zu Boolean passt. Ebenso mit Buchstaben und
    /// bei einer Aufzählung.</summary>
    [Test]
    procedure ReportedTextInAFormUnitTheValuesLeadBeforeTheComponents;
    /// <summary>Regel vom 9.12.2026: Komponenten zählen wie gewöhnliche Felder. Ohne eigene Werte der Stelle
    /// (Integer) stehen sie hinter den passenden Variablen; beginnt ihr Name mit dem Getippten, stehen sie vorn,
    /// trägt nur die Mitte des Namens das Getippte, stehen Namen davor, die so beginnen.</summary>
    [Test]
    procedure RuleFormComponentsCountAsFields;

    { Der gemeldete Punkt: "  test." unter einer unfertigen Deklaration im var-Abschnitt }

    /// <summary>Die Vorlage var hinter "  test.v" ersetzt genau den Ausdruck samt Punkt und getipptem v (Zeichen 2
    /// bis 8 der Zeile), nicht den Einzug und nichts davor oder dahinter; ihr Text hat einen Platzhalter für den
    /// Namen und die Endposition hinter dem Strichpunkt. Sie bringt keine weitere Änderung mit.</summary>
    [Test]
    procedure ReportedDotVarTemplateReplacesOnlyTheExpression;
    /// <summary>Trotz des Syntaxfehlers darüber gilt die Stelle als Anweisung: Kein Eintrag trägt preselect, var
    /// kommt bei "test.v" als Vorlage und nicht als Schlüsselwort. Hat der Ausdruck Member ("edtSearch."), stehen
    /// nach dem Punkt nur sie da und bei "edtSearch.t" vor allen Vorlagen.</summary>
    [Test]
    procedure ReportedDotNothingIsMarkedForPreselectionAndMembersPrecedeTheTemplates;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections;

type
  TKindSet = set of Byte;

const
  // CompletionItemKind des LSP.
  cKindVariable = 6;
  cKindKeyword = 14;
  cKindSnippet = 15;
  cKindConstant = 21;
  /// <summary>Klasse, Interface, Aufzählung, sonstiger Typ, Typparameter.</summary>
  cTypeKinds: TKindSet = [7, 8, 13, 22, 25];
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

/// <summary>Die ersten ACount labels, durch Leerzeichen getrennt.</summary>
function Head(AAnswer: TJSONObject; ACount: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if mIndex >= ACount then
    begin
      Break;
    end;
    if mIndex > 0 then
    begin
      Result := Result + ' ';
    end;
    Result := Result + AnswerLabel(AAnswer, mIndex);
  end;
end;

/// <summary>Erster Eintrag, dessen kind nicht in AKinds liegt, als "label/kind"; '' wenn alle passen.</summary>
function FirstOutside(AAnswer: TJSONObject; const AKinds: TKindSet): string;
var
  mIndex, mKind: Integer;
begin
  Result := '';
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    mKind := AnswerKind(AAnswer, mIndex);
    if (mKind < 0) or (mKind > 255) or not (Byte(mKind) in AKinds) then
    begin
      Exit(AnswerLabel(AAnswer, mIndex) + '/' + IntToStr(mKind));
    end;
  end;
end;

/// <summary>kind des Eintrags mit dem label ALabel; 0 ohne.</summary>
function KindOfLabel(AAnswer: TJSONObject; const ALabel: string): Integer;
begin
  Result := AnswerKind(AAnswer, AnswerIndexOf(AAnswer, ALabel));
end;

/// <summary>Der Eintrag passt zum erwarteten Typ (data.fits = true).</summary>
function Fits(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue('data') is TJSONObject) and
    (TJSONObject(AItem.GetValue('data')).GetValue('fits') is TJSONTrue);
end;

/// <summary>Der Eintrag ist die Zielvariable der Zuweisung (data.target = true).</summary>
function IsTarget(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue('data') is TJSONObject) and
    (TJSONObject(AItem.GetValue('data')).GetValue('target') is TJSONTrue);
end;

/// <summary>Der Eintrag ist ein Wert des erwarteten Typs (data.ordinal gesetzt).</summary>
function IsValue(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue<Integer>('data.ordinal', 0) > 0);
end;

/// <summary>Formular, zu dem der Eintrag als Komponente gehört (data.form); '' sonst.</summary>
function FormOf(AItem: TJSONObject): string;
begin
  Result := '';
  if AItem <> nil then
  begin
    Result := AItem.GetValue<string>('data.form', '');
  end;
end;

/// <summary>labels der Einträge mit data.form in der Reihenfolge der Antwort, durch Leerzeichen getrennt; '' ohne.
/// </summary>
function FormMarked(AAnswer: TJSONObject): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if FormOf(AnswerItems(AAnswer).Items[mIndex] as TJSONObject) <> '' then
    begin
      Result := Trim(Result + ' ' + AnswerLabel(AAnswer, mIndex));
    end;
  end;
end;

/// <summary>Keiner der ersten ACount Einträge trägt data.form.</summary>
function NoComponentAmongFirst(AAnswer: TJSONObject; ACount: Integer): Boolean;
var
  mIndex: Integer;
begin
  Result := True;
  for mIndex := 0 to ACount - 1 do
  begin
    if (mIndex < AnswerCount(AAnswer)) and (FormOf(AnswerItems(AAnswer).Items[mIndex] as TJSONObject) <> '') then
    begin
      Result := False;
    end;
  end;
end;

/// <summary>Die ersten beiden Einträge sind False und True, beide als Werte der Stelle, die zum Typ passen.
/// </summary>
function BothValuesLead(AAnswer: TJSONObject): Boolean;
var
  mHead: string;
begin
  mHead := Head(AAnswer, 2);
  Result := ((mHead = 'False True') or (mHead = 'True False')) and
    IsValue(AnswerItem(AAnswer, 'False')) and IsValue(AnswerItem(AAnswer, 'True')) and
    Fits(AnswerItem(AAnswer, 'False')) and Fits(AnswerItem(AAnswer, 'True'));
end;

/// <summary>Der Eintrag ist zur Vorwahl bestimmt (preselect = true).</summary>
function IsPreselected(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue('preselect') is TJSONTrue);
end;

/// <summary>labels der Einträge mit preselect, durch Leerzeichen getrennt; '' ohne.</summary>
function Preselected(AAnswer: TJSONObject): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if IsPreselected(AnswerItems(AAnswer).Items[mIndex] as TJSONObject) then
    begin
      Result := Trim(Result + ' ' + AnswerLabel(AAnswer, mIndex));
    end;
  end;
end;

/// <summary>Stelle des letzten Eintrags, der zum erwarteten Typ passt; -1 ohne.</summary>
function LastFitting(AAnswer: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to AnswerCount(AAnswer) - 1 do
  begin
    if Fits(AnswerItems(AAnswer).Items[mIndex] as TJSONObject) then
    begin
      Result := mIndex;
    end;
  end;
end;

/// <summary>Der getippte Stand als Text für Meldungen: die Zeile des Cursors.</summary>
function Where(const ATyped: string): string; overload;
begin
  Result := '"' + TTypingSequenceServer.LineOf(ATyped) + '"';
end;

function Where(AStage: TTypingStage): string; overload;
begin
  Result := Where(cTypingStages[AStage]);
end;

{ TCompletionTypingSequenceTests }

procedure TCompletionTypingSequenceTests.WarmUpFirstUse;
var
  mStage: TTypingStage;
begin
  Setup;
  try
    for mStage := Low(TTypingStage) to High(TTypingStage) do
    begin
      Ask(mStage);
    end;
    Ask(cTypingStages[TTypingStage.Semicolon], ';');
    Ask(cTypingStages[TTypingStage.SectionEnd], #10);
    Ask(cTypedEnumAssignment);
    Ask(cTypedIntegerAssignment);
    Ask(cReportedAssignment);
    FServer.Rest := cMethodRest;
    FServer.AddFormFile;
    Ask(cReportedBody);
    Ask(cReportedAssignment);
    FormMarked(FAnswer);
    NoComponentAmongFirst(FAnswer, 2);
    BothValuesLead(FAnswer);
    FServer.Rest := '';
    Ask(cTypedIntegerAssignment);
    Preselected(FAnswer);
    LastFitting(FAnswer);
    Where(TTypingStage.Done);
    Head(FAnswer, cShown);
    AnswerHead(FAnswer, cShown);
    FirstOutside(FAnswer, cTypeKinds);
  finally
    TearDown;
  end;
end;

procedure TCompletionTypingSequenceTests.Setup;
begin
  FAnswer := nil;
  FServer := TTypingSequenceServer.Create;
end;

procedure TCompletionTypingSequenceTests.TearDown;
begin
  FreeAndNil(FAnswer);
  FreeAndNil(FServer);
end;

function TCompletionTypingSequenceTests.Ask(AStage: TTypingStage): TJSONObject;
begin
  Result := Ask(cTypingStages[AStage], '');
end;

function TCompletionTypingSequenceTests.Ask(const ATyped: string): TJSONObject;
begin
  Result := Ask(ATyped, '');
end;

function TCompletionTypingSequenceTests.Ask(const ATyped, ATrigger: string): TJSONObject;
begin
  FreeAndNil(FAnswer);
  FAnswer := FServer.Answer(ATyped, ATrigger);
  Result := FAnswer;
end;

procedure TCompletionTypingSequenceTests.StagesBuildTheTypedTextLetterByLetter;
var
  mStage: TTypingStage;
  mLine, mCharacter: Integer;
begin
  Assert.AreEqual(
    'var' + cBreak +
    '  test : Boolean;' + cBreak +
    'begin' + cBreak +
    ' test:= true;',
    cTypingStages[TTypingStage.Done], 'der getippte Text, zeichengenau');
  Assert.AreEqual('', cTypingStages[TTypingStage.Start]);
  for mStage := Succ(Low(TTypingStage)) to High(TTypingStage) do
  begin
    Assert.IsTrue(cTypingStages[mStage].StartsWith(cTypingStages[Pred(mStage)], False) and
      (Length(cTypingStages[mStage]) > Length(cTypingStages[Pred(mStage)])),
      'setzt den vorigen Stand fort: ' + Where(mStage));
  end;
  // Ausgangslage: die leere Zeile direkt unter dem Kopf, Cursor in Spalte 1.
  TTypingSequenceServer.CursorOf('', mLine, mCharacter);
  Assert.AreEqual(0, mCharacter, 'Spalte 1');
  Assert.AreEqual('', TTypingSequenceServer.LineOf(''));
  Assert.IsTrue(TTypingSequenceServer.TextOf('').Contains(cHeadLine + cBreak + cBreak), 'leere Zeile unter dem Kopf');
  // Ein Leerzeichen Einzug vor der Zuweisung, zwei vor der Deklaration.
  Assert.AreEqual(' test:= true;', TTypingSequenceServer.LineOf(cTypingStages[TTypingStage.Done]));
  Assert.AreEqual('  test : Boo', TTypingSequenceServer.LineOf(cTypingStages[TTypingStage.TypeBoo]));
end;

{ Schritt 1 }

procedure TCompletionTypingSequenceTests.Step1VarIsOfferedForEachTypedLetter;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.KeywordV, TTypingStage.KeywordVa, TTypingStage.KeywordVar);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, 'var'),
      Where(mStage) + ': var als Schlüsselwort; ' + AnswerHead(mAnswer, cShown));
  end;
end;

procedure TCompletionTypingSequenceTests.Step1DeclarationKeywordsOfThePlaceAreOffered;

  procedure Offers(const ATyped, AKeyword: string);
  var
    mAnswer: TJSONObject;
  begin
    mAnswer := Ask(ATyped);
    Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, AKeyword),
      Where(ATyped) + ': ' + AKeyword + '; ' + AnswerHead(mAnswer, cShown));
  end;

begin
  Offers('v', 'var');
  Offers('c', 'const');
  Offers('co', 'const');
  Offers('t', 'type');
  Offers('ty', 'type');
  Offers('b', 'begin');
  Offers('be', 'begin');
  Offers('p', 'procedure');
end;

procedure TCompletionTypingSequenceTests.Step1StatementKeywordsAreNotOffered;

  procedure OffersNot(const ATyped, AKeyword: string);
  var
    mAnswer: TJSONObject;
  begin
    mAnswer := Ask(ATyped);
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, AKeyword),
      Where(ATyped) + ': kein ' + AKeyword + '; ' + AnswerHead(mAnswer, cShown));
  end;

begin
  OffersNot('i', 'if');
  OffersNot('wh', 'while');
  OffersNot('tr', 'try');
  OffersNot('t', 'then');
end;

procedure TCompletionTypingSequenceTests.Step1OnlyKeywordsBetweenHeadAndBody;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.KeywordV, TTypingStage.KeywordVa, TTypingStage.KeywordVar);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual('', FirstOutside(mAnswer, [cKindKeyword]),
      Where(mStage) + ': nur Schlüsselwörter; ' + AnswerHead(mAnswer, cShown));
  end;
end;

procedure TCompletionTypingSequenceTests.Step1TodayIdentifiersStandBesideTheKeyword;
var
  mAnswer: TJSONObject;
begin
  // v: eingebaute Routine, eingebauter Typ und die Konstante der eingebundenen Unit vor dem Schlüsselwort.
  mAnswer := Ask(TTypingStage.KeywordV);
  Assert.AreEqual('Val Variant vkReturn var', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindConstant, KindOfLabel(mAnswer, 'vkReturn'));
  // va: weiterhin zwei Bezeichner davor.
  mAnswer := Ask(TTypingStage.KeywordVa);
  Assert.AreEqual('Val Variant var', Head(mAnswer, 3), AnswerHead(mAnswer, cShown));
  // var: das Schlüsselwort vorn, ein Typ bleibt dahinter.
  mAnswer := Ask(TTypingStage.KeywordVar);
  Assert.AreEqual('var Variant', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
end;

{ Schritt 2 }

procedure TCompletionTypingSequenceTests.Step2NewNameInVarSectionGetsNoEntries;
const
  cStages: array[0..3] of TTypingStage = (TTypingStage.NameT, TTypingStage.NameTe, TTypingStage.NameTes,
    TTypingStage.NameTest);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual(0, AnswerCount(mAnswer), Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
  end;
end;

procedure TCompletionTypingSequenceTests.Step2TodayScopeListLedByTheTypedWordItself;
var
  mAnswer: TJSONObject;
begin
  // Der halb getippte Name steht selbst als Variable vorn; dahinter Felder, Typen und Routinen mit dem Anfang.
  mAnswer := Ask(TTypingStage.NameT);
  Assert.AreEqual('t Tag Text True', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindVariable, AnswerKind(mAnswer, 0));
  mAnswer := Ask(TTypingStage.NameTe);
  Assert.AreEqual('te Text TEdit TestMode', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  mAnswer := Ask(TTypingStage.NameTes);
  Assert.AreEqual('tes TestMode TestOrder TestConnection', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  mAnswer := Ask(TTypingStage.NameTest);
  Assert.AreEqual('test TestMode TestOrder TestConnection', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindVariable, AnswerKind(mAnswer, 0));
end;

{ Schritt 3 }

procedure TCompletionTypingSequenceTests.Step3OnlyTypesRightAfterTheColon;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.Colon, TTypingStage.AfterColon);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual('', FirstOutside(mAnswer, cTypeKinds),
      Where(mStage) + ': nur Typen; ' + AnswerHead(mAnswer, cShown));
    Assert.IsTrue(AnswerIndexOf(mAnswer, 'TOrder') >= 0, Where(mStage) + ': TOrder; ' + AnswerHead(mAnswer, cShown));
    Assert.IsTrue(AnswerIndexOf(mAnswer, 'TButton') >= 0, Where(mStage) + ': TButton');
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'test'), Where(mStage) + ': die Variable selbst ist kein Typ');
  end;
end;

{ Schritt 4 }

procedure TCompletionTypingSequenceTests.Step4OnlyTypesWhileTypingTheTypeName;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.TypeB, TTypingStage.TypeBo, TTypingStage.TypeBoo);
  // Was im Projekt sonst mit B beginnt: Variable, Konstante, Routine, Feld, Methode, Aufzählungswert.
  cOthers: array[0..5] of string = ('BusyCount', 'BaseTitle', 'BeginBatch', 'btnRefresh', 'btnRefreshClick',
    'bmCash');
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
  mOther: string;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.IsTrue(AnswerCount(mAnswer) > 0, Where(mStage));
    Assert.AreEqual('', FirstOutside(mAnswer, cTypeKinds),
      Where(mStage) + ': nur Typen; ' + AnswerHead(mAnswer, cShown));
    for mOther in cOthers do
    begin
      Assert.AreEqual(-1, AnswerIndexOf(mAnswer, mOther), Where(mStage) + ': ' + mOther);
    end;
  end;
end;

procedure TCompletionTypingSequenceTests.Step4BooleanIsOfferedForEachTypedLetter;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.TypeB, TTypingStage.TypeBo, TTypingStage.TypeBoo);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.IsTrue(AnswerIndexOf(mAnswer, 'Boolean') >= 0, Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.IsTrue(Byte(KindOfLabel(mAnswer, 'Boolean')) in cTypeKinds, Where(mStage) + ': Boolean als Typ');
  end;
end;

procedure TCompletionTypingSequenceTests.Step4BooleanLeadsTheServerOrderForBoo;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.TypeBoo);
  Assert.AreEqual('Boolean', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step4AcceptingInsertsBoolean;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.TypeBoo);
  mItem := AnswerItem(mAnswer, 'Boolean');
  Assert.IsNotNull(mItem, AnswerHead(mAnswer, cShown));
  // Kein textEdit und kein insertText: Eingesetzt wird das label anstelle des getippten "Boo".
  Assert.IsNull(mItem.GetValue('textEdit'), 'textEdit');
  Assert.IsTrue(mItem.GetValue<string>('insertText', mItem.GetValue<string>('label', '')) = 'Boolean', 'Boolean');
  Assert.AreEqual('  test : Boolean', TTypingSequenceServer.LineOf(cTypingStages[TTypingStage.TypeAccepted]));
  // Ausgeschrieben bleibt Boolean der erste Eintrag.
  mAnswer := Ask(TTypingStage.TypeAccepted);
  Assert.AreEqual('Boolean', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

{ Schritt 5 }

procedure TCompletionTypingSequenceTests.Step5SemicolonAndEnterBringNoEntries;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(cTypingStages[TTypingStage.Semicolon], ';');
  Assert.AreEqual(0, AnswerCount(mAnswer), 'nach ";": ' + AnswerHead(mAnswer, cShown));
  mAnswer := Ask(cTypingStages[TTypingStage.SectionEnd], #10);
  Assert.AreEqual(0, AnswerCount(mAnswer), 'nach Enter: ' + AnswerHead(mAnswer, cShown));
end;

{ Schritt 6 }

procedure TCompletionTypingSequenceTests.Step6BeginIsOfferedForEachTypedLetter;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.BeginB, TTypingStage.BeginBe, TTypingStage.BeginWord);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, 'begin'),
      Where(mStage) + ': begin als Schlüsselwort; ' + AnswerHead(mAnswer, cShown));
  end;
end;

procedure TCompletionTypingSequenceTests.Step6OnlyKeywordsAfterTheVarSection;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.BeginB, TTypingStage.BeginBe, TTypingStage.BeginWord);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual('', FirstOutside(mAnswer, [cKindKeyword]),
      Where(mStage) + ': nur Schlüsselwörter; ' + AnswerHead(mAnswer, cShown));
  end;
end;

procedure TCompletionTypingSequenceTests.Step6TodayTypedWordItselfLeadsAsVariable;
var
  mAnswer: TJSONObject;
begin
  // b: das getippte Wort als Variable, dann Typen; begin steht weiter hinten.
  mAnswer := Ask(TTypingStage.BeginB);
  Assert.AreEqual('b BOOL Byte', Head(mAnswer, 3), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindVariable, AnswerKind(mAnswer, 0));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'begin') > 2, AnswerHead(mAnswer, 40));
  // be: das getippte Wort, eine Routine, dann begin.
  mAnswer := Ask(TTypingStage.BeginBe);
  Assert.AreEqual('be BeginBatch begin', Head(mAnswer, 3), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindVariable, AnswerKind(mAnswer, 0));
  // begin: das Schlüsselwort vorn, die Routine bleibt dahinter.
  mAnswer := Ask(TTypingStage.BeginWord);
  Assert.AreEqual('begin BeginBatch', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindKeyword, AnswerKind(mAnswer, 0));
end;

{ Schritt 7 }

procedure TCompletionTypingSequenceTests.Step7LocalVariableIsOffered;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.LocalT, TTypingStage.LocalTe);
var
  mStage: TTypingStage;
  mAnswer, mItem: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    mItem := AnswerItem(mAnswer, 'test');
    Assert.IsNotNull(mItem, Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.AreEqual(cKindVariable, mItem.GetValue<Integer>('kind', 0), Where(mStage) + ': als Variable');
    Assert.AreEqual('Boolean', mItem.GetValue<string>('detail', ''), Where(mStage) + ': mit ihrem Typ');
    Assert.AreEqual(1, mItem.GetValue<Integer>('data.scope', 0), Where(mStage) + ': als lokaler Name');
  end;
end;

procedure TCompletionTypingSequenceTests.Step7LocalVariableLeadsBeforeTheFirstLetter;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.BodyIndent);
  Assert.AreEqual('test', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step7LocalVariableLeadsForTe;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.LocalTe);
  Assert.AreEqual('test', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  // Dahinter das, was sonst mit Te beginnt: Feld, Typ, Routine, Methode.
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'TestMode') > 0, 'Feld TestMode');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'TextStyle') > 0, 'Typ TextStyle');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'TestOrder') > 0, 'Routine TestOrder');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'TestConnection') > 0, 'Methode TestConnection');
end;

procedure TCompletionTypingSequenceTests.Step7LocalVariableLeadsTheServerOrderForT;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.LocalT);
  Assert.AreEqual('test', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step7TodayInheritedFieldPrecedesTheLocalForT;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.LocalT);
  Assert.AreEqual('Tag test', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step7AcceptingInsertsTest;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.LocalTe);
  mItem := AnswerItem(mAnswer, 'test');
  Assert.IsNotNull(mItem, AnswerHead(mAnswer, cShown));
  Assert.IsNull(mItem.GetValue('textEdit'), 'textEdit');
  Assert.IsTrue(mItem.GetValue<string>('insertText', mItem.GetValue<string>('label', '')) = 'test', 'test');
  Assert.AreEqual(' test', TTypingSequenceServer.LineOf(cTypingStages[TTypingStage.LocalAccepted]));
  mAnswer := Ask(TTypingStage.LocalAccepted);
  Assert.AreEqual('test', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

{ Schritt 8 und 9 }

procedure TCompletionTypingSequenceTests.Step9TrueIsOfferedAsFittingValue;
const
  cStages: array[0..2] of TTypingStage = (TTypingStage.ValueT, TTypingStage.ValueTr, TTypingStage.ValueTrue);
var
  mStage: TTypingStage;
  mAnswer, mItem: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    mItem := AnswerItem(mAnswer, 'True');
    Assert.IsNotNull(mItem, Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.AreEqual(cKindConstant, mItem.GetValue<Integer>('kind', 0), Where(mStage) + ': als Konstante');
    Assert.AreEqual('Boolean', mItem.GetValue<string>('data.expected', ''), Where(mStage) + ': erwarteter Typ');
    Assert.IsTrue(Fits(mItem), Where(mStage) + ': passt zum Typ der linken Seite');
  end;
end;

procedure TCompletionTypingSequenceTests.Step9FittingEntriesPrecedeTheOthers;
const
  cStages: array[0..3] of TTypingStage = (TTypingStage.AssignSign, TTypingStage.AfterAssign, TTypingStage.ValueT,
    TTypingStage.ValueTr);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
  mIndex, mFitting: Integer;
  mOther: string;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    mOther := '';
    mFitting := 0;
    for mIndex := 0 to AnswerCount(mAnswer) - 1 do
    begin
      if Fits(AnswerItems(mAnswer).Items[mIndex] as TJSONObject) then
      begin
        Inc(mFitting);
        Assert.AreEqual('', mOther, Where(mStage) + ': ' + AnswerLabel(mAnswer, mIndex) + ' passt und steht hinter ' +
          mOther);
      end
      else if mOther = '' then
      begin
        mOther := AnswerLabel(mAnswer, mIndex);
      end;
    end;
    Assert.IsTrue(mFitting > 0, Where(mStage) + ': passende Einträge; ' + AnswerHead(mAnswer, cShown));
    // Passend sind die Boolean-Namen des Projekts, nicht passend etwa der Parameter Sender.
    Assert.IsFalse(Fits(AnswerItem(mAnswer, 'Sender')), Where(mStage) + ': Sender');
    Assert.IsFalse(Fits(AnswerItem(mAnswer, 'Tag')), Where(mStage) + ': Tag');
  end;
  mAnswer := Ask(TTypingStage.ValueT);
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'TestMode')), 'Feld TestMode: Boolean');
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'TraceEnabled')), 'Variable TraceEnabled: Boolean');
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'TestOrder')), 'Funktion TestOrder: Boolean');
end;

procedure TCompletionTypingSequenceTests.Step9TrueLeadsForTr;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.ValueTr);
  Assert.AreEqual('True', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  mAnswer := Ask(TTypingStage.ValueTrue);
  Assert.AreEqual('True', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  mAnswer := Ask(cTypedAssignment + 'f');
  Assert.AreEqual('False', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'False')), 'False passt');
end;

procedure TCompletionTypingSequenceTests.Step9TrueLeadsForT;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.ValueT);
  Assert.AreEqual('True TestMode', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  // Die Zielvariable bleibt in der Liste: als letzter passender Eintrag, vor allem, was nicht passt.
  Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'test')), 'test ist als Ziel markiert');
  Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'test'), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'Tag'), 'vor dem nicht passenden Tag');
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'TestMode')), 'TestMode ist kein Ziel');
end;

procedure TCompletionTypingSequenceTests.Step9TrueAndFalseLeadWithoutALetter;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.AssignSign, TTypingStage.AfterAssign);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
  mHead: string;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    mHead := Head(mAnswer, 2);
    Assert.IsTrue((mHead = 'True False') or (mHead = 'False True'), Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.IsTrue(Fits(AnswerItem(mAnswer, 'True')) and Fits(AnswerItem(mAnswer, 'False')), Where(mStage) + ': passen');
    // Dahinter die passenden Namen des Projekts wie bisher, die Zielvariable als letzter von ihnen.
    Assert.AreEqual('TestMode TraceEnabled TestOrder', Head(mAnswer, 5).Substring(Length(mHead) + 1),
      Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'test'), Where(mStage) + ': test');
    // Nur die Werte des erwarteten Typs kommen ohne Buchstaben dazu, keine anderen eingebauten Namen.
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'Assigned'), Where(mStage) + ': Assigned');
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'Integer'), Where(mStage) + ': Integer');
  end;
end;

{ Schritt 10 }

procedure TCompletionTypingSequenceTests.Step10SemicolonBringsNoEntries;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(cTypingStages[TTypingStage.Done], ';');
  Assert.AreEqual(0, AnswerCount(mAnswer), AnswerHead(mAnswer, cShown));
end;

{ Regel 1 }

procedure TCompletionTypingSequenceTests.RuleKeywordAtADeclarationStartIsMarkedForPreselection;

  procedure Marks(const ATyped, AKeyword: string);
  var
    mAnswer: TJSONObject;
    mIndex: Integer;
  begin
    mAnswer := Ask(ATyped);
    Assert.IsTrue(IsPreselected(AnswerItem(mAnswer, AKeyword)),
      Where(ATyped) + ': ' + AKeyword + ' mit preselect; ' + AnswerHead(mAnswer, cShown));
    // Nur Schlüsselwörter, und nur die, deren Name mit dem Getippten beginnt.
    for mIndex := 0 to AnswerCount(mAnswer) - 1 do
    begin
      if IsPreselected(AnswerItems(mAnswer).Items[mIndex] as TJSONObject) then
      begin
        Assert.AreEqual(cKindKeyword, AnswerKind(mAnswer, mIndex), Where(ATyped) + ': ' + AnswerLabel(mAnswer, mIndex));
        Assert.IsTrue(AnswerLabel(mAnswer, mIndex).StartsWith(TTypingSequenceServer.LineOf(ATyped), True),
          Where(ATyped) + ': ' + AnswerLabel(mAnswer, mIndex));
      end;
    end;
  end;

begin
  // Zwischen Kopf und Rumpf.
  Marks('v', 'var');
  Marks('va', 'var');
  Marks('p', 'procedure');
  Marks('c', 'const');
  Marks('ty', 'type');
  Marks('b', 'begin');
  // Nach dem var-Abschnitt, hinter dem ";" der letzten Deklaration.
  Marks(cTypedSection + 'b', 'begin');
  Marks(cTypedSection + 'be', 'begin');
  Marks(cTypedSection + 'c', 'const');
  // Bezeichner daneben bleiben unmarkiert in der Liste.
  Assert.AreEqual('var', Preselected(Ask('v')));
  Assert.IsTrue(AnswerIndexOf(FAnswer, 'vkReturn') >= 0, 'vkReturn bleibt; ' + AnswerHead(FAnswer, cShown));
  Assert.AreEqual('begin', Preselected(Ask(cTypedSection + 'b')));
end;

procedure TCompletionTypingSequenceTests.RuleNoPreselectionBehindVarAndInTheBody;
const
  cNextStatement = cTypedAssignment + 'true;' + cBreak + ' ';
var
  mAnswer: TJSONObject;
begin
  // Direkt hinter var muss ein Name folgen: type wird angeboten, aber nicht vorgewählt.
  mAnswer := Ask(TTypingStage.NameT);
  Assert.AreEqual('', Preselected(mAnswer), Where(TTypingStage.NameT));
  Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, 'type'), AnswerHead(mAnswer, cShown));
  // Im Rumpf gelten Bezeichner: kein preselect, die lokale Variable vor den Schlüsselwörtern mit t.
  mAnswer := Ask(TTypingStage.LocalT);
  Assert.AreEqual('', Preselected(mAnswer), Where(TTypingStage.LocalT));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'try'), 'test vor try');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'to'), 'test vor to');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'then'), 'test vor then');
  // Auch hinter dem ";" einer Anweisung: Die Stelle ist eine Anweisung, keine Deklaration.
  mAnswer := Ask(cNextStatement + 't');
  Assert.AreEqual('', Preselected(mAnswer), Where(cNextStatement + 't'));
  Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, 'try'), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'try'), 'test vor try');
  mAnswer := Ask(cNextStatement + 'b');
  Assert.AreEqual('', Preselected(mAnswer), Where(cNextStatement + 'b'));
  Assert.AreEqual(cKindKeyword, KindOfLabel(mAnswer, 'begin'), AnswerHead(mAnswer, cShown));
end;

{ Regel 2 }

procedure TCompletionTypingSequenceTests.RuleEnumValuesLeadAndTheTargetFollows;
var
  mAnswer: TJSONObject;
begin
  // Ohne Buchstaben: die Werte in Deklarationsreihenfolge, dann die andere Variable des Typs, dann das Ziel.
  mAnswer := Ask(cTypedEnumAssignment);
  Assert.AreEqual('tsPlain tsBold style mode', Head(mAnswer, 4), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'mode')), 'mode ist als Ziel markiert');
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'style')), 'style ist kein Ziel');
  Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'mode'), AnswerHead(mAnswer, cShown));
  Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'True'), 'kein True bei einer Aufzählung');
  // Mit Buchstaben ebenso.
  mAnswer := Ask(cTypedEnumAssignment + 't');
  Assert.AreEqual('tsPlain tsBold', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  mAnswer := Ask(cTypedEnumAssignment + 'm');
  Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'mode')), 'mode bei "m"; ' + AnswerHead(mAnswer, cShown));
  // Ganz getippt ist es ein gewöhnlicher Eintrag.
  mAnswer := Ask(cTypedEnumAssignment + 'mode');
  Assert.IsNotNull(AnswerItem(mAnswer, 'mode'), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'mode')), 'ganz getippt kein Ziel');
end;

procedure TCompletionTypingSequenceTests.RuleIntegerAssignmentStaysAsItWas;
var
  mAnswer: TJSONObject;
  mIndex: Integer;
begin
  mAnswer := Ask(cTypedIntegerAssignment);
  Assert.AreEqual('count other', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'count')) and Fits(AnswerItem(mAnswer, 'BusyCount')), 'Integer passt');
  Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'True'), 'kein True');
  Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'False'), 'kein False');
  for mIndex := 0 to AnswerCount(mAnswer) - 1 do
  begin
    Assert.IsFalse(IsTarget(AnswerItems(mAnswer).Items[mIndex] as TJSONObject), AnswerLabel(mAnswer, mIndex));
    Assert.IsFalse(IsValue(AnswerItems(mAnswer).Items[mIndex] as TJSONObject), AnswerLabel(mAnswer, mIndex));
  end;
  // Mit Buchstaben: True kommt wie jeder eingebaute Name, passt nicht zu Integer und ist kein Wert der Stelle.
  mAnswer := Ask(cTypedIntegerAssignment + 't');
  Assert.IsNotNull(AnswerItem(mAnswer, 'True'), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(Fits(AnswerItem(mAnswer, 'True')), 'True passt nicht zu Integer');
  Assert.IsFalse(IsValue(AnswerItem(mAnswer, 'True')), 'True ist kein Wert der Stelle');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'Tag') < AnswerIndexOf(mAnswer, 'True'), 'das passende Tag vor True');
end;

procedure TCompletionTypingSequenceTests.RuleBooleanValuesOnlyByTheirStartAndTheTargetWhenTypedInFull;
var
  mAnswer: TJSONObject;
begin
  // "f": nur False als Wert; True beginnt nicht so.
  mAnswer := Ask(cTypedAssignment + 'f');
  Assert.IsTrue(IsValue(AnswerItem(mAnswer, 'False')), AnswerHead(mAnswer, cShown));
  // "e" steht in True und False nur mittendrin: gewöhnliche Einträge, nicht vorn.
  mAnswer := Ask(cTypedAssignment + 'e');
  Assert.IsNotNull(AnswerItem(mAnswer, 'True'), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(IsValue(AnswerItem(mAnswer, 'True')), 'True bei "e"');
  Assert.IsFalse(IsValue(AnswerItem(mAnswer, 'False')), 'False bei "e"');
  // Die Zielvariable ganz getippt: vorn, ohne Markierung.
  mAnswer := Ask(cTypedAssignment + 'test');
  Assert.AreEqual('test', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'test')), 'ganz getippt kein Ziel');
  // Zusammengesetztes Ziel: die Werte vorn, das Feld bleibt, wo es steht.
  mAnswer := Ask(cTypedBody + 'Self.TestMode := ');
  Assert.AreEqual('False True', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  Assert.IsNotNull(AnswerItem(mAnswer, 'TestMode'), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'TestMode')), 'kein Ziel bei Self.TestMode');
  // In einer Bedingung ist Boolean erwartet, aber es ist keine Zuweisung: keine Werte vorab.
  mAnswer := Ask(cTypedBody + 'if ');
  Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'True'), 'kein True nach if; ' + AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.RuleBooleanFieldAsTargetGetsTheValuesToo;
const
  cFieldAssignment = cReportedBody + 'TestMode := ';
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(cFieldAssignment);
  Assert.IsTrue(BothValuesLead(mAnswer), Where(cFieldAssignment) + ': ' + AnswerHead(mAnswer, cShown));
  Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'TestMode')), 'TestMode ist als Ziel markiert');
  Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'TestMode'), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(IsTarget(AnswerItem(mAnswer, 'test')), 'die lokale Variable ist hier kein Ziel');
end;

{ Der gemeldete Text }

procedure TCompletionTypingSequenceTests.ReportedTextIsTheSequenceWithBlanksAroundTheAssignment;
var
  mLine, mCharacter: Integer;
begin
  Assert.AreEqual(
    'var' + cBreak +
    '  test : Boolean;' + cBreak +
    'begin' + cBreak +
    '  test := ',
    cReportedAssignment, 'der gemeldete Text, zeichengenau');
  Assert.AreEqual('  test := ', TTypingSequenceServer.LineOf(cReportedAssignment));
  // Zeichen 10 (0-basiert), im Editor Spalte 11: hinter dem Leerzeichen nach ":=".
  TTypingSequenceServer.CursorOf(cReportedAssignment, mLine, mCharacter);
  Assert.AreEqual(10, mCharacter, 'Cursor hinter dem Leerzeichen');
  TTypingSequenceServer.CursorOf(cReportedBody + 'test :=', mLine, mCharacter);
  Assert.AreEqual(9, mCharacter, 'Cursor direkt hinter ":="');
end;

procedure TCompletionTypingSequenceTests.ReportedTextFalseAndTrueLead;
const
  cPlaces: array[0..1] of string = (cReportedBody + 'test :=', cReportedAssignment);
  cRests: array[0..1] of string = ('', cMethodRest);
var
  mPlace, mRest, mWhere, mHead: string;
  mAnswer: TJSONObject;
begin
  for mRest in cRests do
  begin
    FServer.Rest := mRest;
    for mPlace in cPlaces do
    begin
      mAnswer := Ask(mPlace);
      mWhere := Where(mPlace);
      if mRest <> '' then
      begin
        mWhere := mWhere + ' in der fertigen Methode';
      end;
      Assert.IsTrue(BothValuesLead(mAnswer), mWhere + ': ' + AnswerHead(mAnswer, cShown));
      // Die Zielvariable bleibt in der Liste: als letzter passender Eintrag.
      Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'test')), mWhere + ': test ist als Ziel markiert');
      Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'test'),
        mWhere + ': ' + AnswerHead(mAnswer, cShown));
    end;
  end;
  // Hinter den Werten dieselben passenden Namen wie in der Abfolge (dort " test:= ").
  FServer.Rest := '';
  mAnswer := Ask(cReportedAssignment);
  mHead := Head(mAnswer, 2);
  Assert.AreEqual('TestMode TraceEnabled TestOrder', Head(mAnswer, 5).Substring(Length(mHead) + 1),
    AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.FormFileMarksTheComponentsAsFields;
var
  mAnswer: TJSONObject;
begin
  FServer.Rest := cMethodRest;
  // Ohne Formulardatei (so fragen alle Tests der Abfolge): die Komponenten sind Felder der Klasse, ohne Marke.
  mAnswer := Ask(cReportedBody);
  Assert.IsNotNull(AnswerItem(mAnswer, 'edtSearch'), AnswerHead(mAnswer, cShown));
  Assert.AreEqual('', FormMarked(mAnswer), 'ohne Formulardatei keine Marke');
  // Mit Formulardatei: beide Komponenten je einmal und markiert, aber wie Felder hinter der lokalen Variable.
  FServer.AddFormFile;
  mAnswer := Ask(cReportedBody);
  Assert.AreEqual('edtSearch btnRefresh', FormMarked(mAnswer), AnswerHead(mAnswer, cShown));
  Assert.AreEqual('frmOrders', FormOf(AnswerItem(mAnswer, 'edtSearch')));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'test') < AnswerIndexOf(mAnswer, 'edtSearch'),
    'die lokale Variable vor den Komponenten; ' + AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.ReportedTextInAFormUnitTheValuesLeadBeforeTheComponents;
const
  cPlaces: array[0..1] of string = (cReportedBody + 'test :=', cReportedAssignment);
var
  mPlace: string;
  mAnswer: TJSONObject;
begin
  FServer.AddFormFile;
  FServer.Rest := cMethodRest;
  for mPlace in cPlaces do
  begin
    mAnswer := Ask(mPlace);
    Assert.IsTrue(BothValuesLead(mAnswer), Where(mPlace) + ': ' + AnswerHead(mAnswer, cShown));
    // Die Komponenten bleiben in der Liste, je einmal und markiert, als Felder hinter allem, was zu Boolean passt.
    Assert.AreEqual('edtSearch btnRefresh', FormMarked(mAnswer), Where(mPlace) + ': ' + AnswerHead(mAnswer, cShown));
    Assert.IsNotNull(AnswerItem(mAnswer, 'edtSearch'), Where(mPlace) + ': edtSearch bleibt');
    Assert.IsNotNull(AnswerItem(mAnswer, 'btnRefresh'), Where(mPlace) + ': btnRefresh bleibt');
    Assert.IsTrue(AnswerIndexOf(mAnswer, 'edtSearch') > LastFitting(mAnswer),
      Where(mPlace) + ': edtSearch hinter den passenden Einträgen; ' + AnswerHead(mAnswer, cShown));
    Assert.IsTrue(IsTarget(AnswerItem(mAnswer, 'test')), Where(mPlace) + ': test ist als Ziel markiert');
    Assert.AreEqual(LastFitting(mAnswer), AnswerIndexOf(mAnswer, 'test'), Where(mPlace) + ': test');
  end;
  // Mit Buchstaben: der Wert, der so beginnt, vorn.
  mAnswer := Ask(cReportedAssignment + 't');
  Assert.AreEqual('True', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(NoComponentAmongFirst(mAnswer, 2), 'keine Komponente vorn bei "t"; ' + AnswerHead(mAnswer, cShown));
  mAnswer := Ask(cReportedAssignment + 'f');
  Assert.AreEqual('False', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(NoComponentAmongFirst(mAnswer, 2), 'keine Komponente vorn bei "f"; ' + AnswerHead(mAnswer, cShown));
  // Aufzählung: ebenso die Werte vorn.
  mAnswer := Ask(cTypedEnumAssignment);
  Assert.AreEqual('tsPlain tsBold', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
  Assert.IsTrue(NoComponentAmongFirst(mAnswer, 2), 'keine Komponente vor den Werten der Aufzählung; ' +
    AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.RuleFormComponentsCountAsFields;
var
  mAnswer: TJSONObject;
begin
  FServer.AddFormFile;
  FServer.Rest := cMethodRest;
  // Integer hat keine eigenen Werte: die passenden Variablen vorn, die Komponenten markiert dahinter.
  mAnswer := Ask(cTypedIntegerAssignment);
  Assert.AreEqual('edtSearch btnRefresh', FormMarked(mAnswer), AnswerHead(mAnswer, cShown));
  Assert.IsFalse(Fits(AnswerItem(mAnswer, 'edtSearch')), 'edtSearch passt nicht zu Integer');
  Assert.IsTrue(Fits(AnswerItem(mAnswer, 'count')), 'count passt');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'count') < AnswerIndexOf(mAnswer, 'edtSearch'),
    'count vor den Komponenten; ' + AnswerHead(mAnswer, cShown));
  // Der Name beginnt mit dem Getippten: am Anfang einer Anweisung steht die Komponente vorn, mit ihrer Marke.
  mAnswer := Ask(cReportedBody + 'ed');
  Assert.AreEqual('edtSearch', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
  Assert.AreEqual('frmOrders', FormOf(AnswerItem(mAnswer, 'edtSearch')), AnswerHead(mAnswer, cShown));
  // Rechts von "test := " (Boolean) bleibt sie auch bei "ed" hinter allem, was zu Boolean passt.
  mAnswer := Ask(cReportedAssignment + 'ed');
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'edtSearch') > LastFitting(mAnswer),
    'edtSearch hinter den passenden Einträgen; ' + AnswerHead(mAnswer, cShown));
  // Nur die Mitte des Namens trägt das Getippte: Self, das so beginnt, steht davor.
  mAnswer := Ask(cReportedAssignment + 'se');
  Assert.IsTrue((AnswerIndexOf(mAnswer, 'Self') >= 0) and
    (AnswerIndexOf(mAnswer, 'Self') < AnswerIndexOf(mAnswer, 'edtSearch')),
    'Self vor edtSearch bei "se"; ' + AnswerHead(mAnswer, cShown));
end;

{ Der gemeldete Punkt }

procedure TCompletionTypingSequenceTests.ReportedDotVarTemplateReplacesOnlyTheExpression;
var
  mAnswer, mItem: TJSONObject;
  mLine, mCharacter: Integer;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  Assert.AreEqual('  test.', TTypingSequenceServer.LineOf(cReportedDot), 'Zeile bis zum Cursor');
  Assert.IsTrue(Pos(cBreak + '  myint' + cBreak + 'begin' + cBreak, TTypingSequenceServer.TextOf(cReportedDot)) > 0,
    'die unfertige Deklaration steht über dem Rumpf');
  TTypingSequenceServer.CursorOf(cReportedDot, mLine, mCharacter);
  Assert.AreEqual(7, mCharacter, 'Cursor hinter dem Punkt');
  // Vorlagen kommen erst mit dem getippten Anfang ihres Schlüssels: "test.v".
  TTypingSequenceServer.CursorOf(cReportedDot + 'v', mLine, mCharacter);
  Assert.AreEqual(8, mCharacter, 'Cursor hinter dem v');
  mAnswer := Ask(cReportedDot + 'v');
  mItem := AnswerItem(mAnswer, 'var');
  Assert.IsNotNull(mItem, 'Vorlage var; ' + AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindSnippet, mItem.GetValue<Integer>('kind', 0), 'Art Vorlage');
  Assert.AreEqual('postfix', mItem.GetValue<string>('data.action', ''), 'Postfix-Vorlage');
  Assert.AreEqual(2, mItem.GetValue<Integer>('insertTextFormat', 0), 'Text mit Platzhaltern');
  // Der Bereich beginnt am Ausdruck, nicht am Zeilenanfang, und endet am Cursor (samt getipptem v).
  Assert.AreEqual(mLine, mItem.GetValue<Integer>('textEdit.range.start.line', -1), 'Anfang: Zeile');
  Assert.AreEqual(2, mItem.GetValue<Integer>('textEdit.range.start.character', -1), 'Anfang: hinter dem Einzug');
  Assert.AreEqual(mLine, mItem.GetValue<Integer>('textEdit.range.end.line', -1), 'Ende: Zeile');
  Assert.AreEqual(8, mItem.GetValue<Integer>('textEdit.range.end.character', -1), 'Ende: am Cursor');
  Assert.AreEqual('var ${1:Value} := test;$0', mItem.GetValue<string>('textEdit.newText', ''), 'eingesetzter Text');
  Assert.IsNull(mItem.GetValue('additionalTextEdits'), 'keine weitere Änderung');
end;

procedure TCompletionTypingSequenceTests.ReportedDotNothingIsMarkedForPreselectionAndMembersPrecedeTheTemplates;
var
  mAnswer, mItem: TJSONObject;
  mIndex, mFirstTemplate: Integer;
begin
  FServer.Snippets := True;
  FServer.Rest := cMethodRest;
  mAnswer := Ask(cReportedDot + 'v');
  Assert.AreEqual('', Preselected(mAnswer), Where(cReportedDot + 'v') + ': ' + AnswerHead(mAnswer, cShown));
  Assert.AreEqual(cKindSnippet, KindOfLabel(mAnswer, 'var'), 'var ist eine Vorlage; ' + AnswerHead(mAnswer, cShown));
  // Ein Ausdruck mit Membern: direkt nach dem Punkt nur Member, Text vorn.
  mAnswer := Ask(cReportedMemberDot, '.');
  Assert.AreEqual('', Preselected(mAnswer), Where(cReportedMemberDot) + ': ' + AnswerHead(mAnswer, cShown));
  Assert.AreEqual(0, AnswerIndexOf(mAnswer, 'Text'), 'der Member Text steht vorn; ' + AnswerHead(mAnswer, cShown));
  Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'tryf'), 'nach dem Punkt keine Vorlage; ' + AnswerHead(mAnswer, cShown));
  // Mit getipptem Anfang ("edtSearch.t" bringt tryf): erst alle passenden Member, dann nur noch Vorlagen.
  mAnswer := Ask(cReportedMemberDot + 't');
  Assert.AreEqual('', Preselected(mAnswer), Where(cReportedMemberDot + 't') + ': ' + AnswerHead(mAnswer, cShown));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'Text') >= 0, 'der Member Text; ' + AnswerHead(mAnswer, cShown));
  mFirstTemplate := -1;
  for mIndex := 0 to AnswerCount(mAnswer) - 1 do
  begin
    mItem := AnswerItems(mAnswer).Items[mIndex] as TJSONObject;
    if mItem.GetValue<string>('data.action', '') = 'postfix' then
    begin
      if mFirstTemplate < 0 then
      begin
        mFirstTemplate := mIndex;
      end;
    end
    else
    begin
      Assert.IsTrue(mFirstTemplate < 0, 'kein Member hinter einer Vorlage: ' + AnswerLabel(mAnswer, mIndex) + '; ' +
        AnswerHead(mAnswer, cShown));
    end;
  end;
  Assert.IsTrue(mFirstTemplate > 0, 'Vorlagen hinter den Membern; ' + AnswerHead(mAnswer, cShown));
  Assert.IsTrue(AnswerIndexOf(mAnswer, 'tryf') >= mFirstTemplate, 'tryf unter den Vorlagen');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionTypingSequenceTests);

end.
