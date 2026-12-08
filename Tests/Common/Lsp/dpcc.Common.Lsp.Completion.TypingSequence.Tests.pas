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
  cFindingBooleanOrder =
    'Befund: bei "Boo" reiht der Server BOOL vor Boolean (das Plugin stellt Boolean nach vorn)';
  cFindingBeginOnly =
    'Befund: nach dem var-Abschnitt stehen neben begin auch Bezeichner, vorn das getippte Wort selbst als ' +
    'Variable (b, be)';
  cFindingLocalOrder =
    'Befund: bei "t" im Rumpf reiht der Server das geerbte Feld Tag vor die lokale Variable test (das Plugin ' +
    'stellt test nach vorn)';
  cFindingTrueOrder =
    'Befund: bei "t" nach ":=" steht die Variable test selbst vor True';
  cFindingTrueFalseWithoutLetter =
    'Befund: nach ":= " ohne Buchstaben fehlen True und False; eingebaute Namen kommen erst mit einem Buchstaben';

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
    /// <summary>Erwartung: Boolean steht bei Boo vorn (Reihenfolge des Servers).</summary>
    [Test]
    [Ignore(cFindingBooleanOrder)]
    procedure Step4BooleanLeadsTheServerOrderForBoo;
    /// <summary>Heute: BOOL aus der eingebundenen Unit steht vor Boolean.</summary>
    [Test]
    procedure Step4TodayBoolPrecedesBooleanForBoo;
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
    /// <summary>Erwartung: True steht schon bei t vorn.</summary>
    [Test]
    [Ignore(cFindingTrueOrder)]
    procedure Step9TrueLeadsForT;
    /// <summary>Heute: bei t steht die Variable test selbst vor True.</summary>
    [Test]
    procedure Step9TodayAssignedVariablePrecedesTrueForT;
    /// <summary>Erwartung: nach ":= " ohne Buchstaben stehen True und False vorn.</summary>
    [Test]
    [Ignore(cFindingTrueFalseWithoutLetter)]
    procedure Step9TrueAndFalseLeadWithoutALetter;
    /// <summary>Heute: ohne Buchstaben fehlen True und False, vorn stehen die passenden Namen des Projekts.
    /// </summary>
    [Test]
    procedure Step9TodayTrueAndFalseMissingWithoutALetter;

    { Schritt 10: Semikolon }

    /// <summary>Das Semikolon am Ende bringt als Auslöser keine Einträge.</summary>
    [Test]
    procedure Step10SemicolonBringsNoEntries;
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

procedure TCompletionTypingSequenceTests.Step4TodayBoolPrecedesBooleanForBoo;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.TypeBoo);
  Assert.AreEqual('BOOL Boolean', Head(mAnswer, 2), AnswerHead(mAnswer, cShown));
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
  Assert.AreEqual('True', AnswerLabel(mAnswer, 0), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step9TodayAssignedVariablePrecedesTrueForT;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask(TTypingStage.ValueT);
  Assert.AreEqual('test True TestMode', Head(mAnswer, 3), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step9TrueAndFalseLeadWithoutALetter;
var
  mAnswer: TJSONObject;
  mHead: string;
begin
  mAnswer := Ask(TTypingStage.AfterAssign);
  mHead := Head(mAnswer, 2);
  Assert.IsTrue((mHead = 'True False') or (mHead = 'False True'), AnswerHead(mAnswer, cShown));
end;

procedure TCompletionTypingSequenceTests.Step9TodayTrueAndFalseMissingWithoutALetter;
const
  cStages: array[0..1] of TTypingStage = (TTypingStage.AssignSign, TTypingStage.AfterAssign);
var
  mStage: TTypingStage;
  mAnswer: TJSONObject;
begin
  for mStage in cStages do
  begin
    mAnswer := Ask(mStage);
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'True'), Where(mStage) + ': True');
    Assert.AreEqual(-1, AnswerIndexOf(mAnswer, 'False'), Where(mStage) + ': False');
    Assert.AreEqual('test TestMode TraceEnabled TestOrder', Head(mAnswer, 4),
      Where(mStage) + ': ' + AnswerHead(mAnswer, cShown));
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

initialization
  TDUnitX.RegisterTestFixture(TCompletionTypingSequenceTests);

end.
