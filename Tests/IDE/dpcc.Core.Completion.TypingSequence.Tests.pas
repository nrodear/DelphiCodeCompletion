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
// Nicht hier prüfbar, weil es den Editor der IDE braucht: der Tastendruck selbst (Enter, Tab, Strg+Leertaste), das
// Einsetzen in den Text, der Einzug der IDE nach Enter und das Fenster der Liste.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Common.Lsp.Completion.TypingSequence.Fixture;

const
  cFindingNewNameOpens =
    'Befund: mit eingeschaltetem Öffnen beim Tippen geht die Liste auch beim Namen einer neuen Variable im ' +
    'var-Abschnitt auf; die Regel sieht nur das Wort, nicht die Stelle';
  cFindingKeywordNotPreselected =
    'Befund: zwischen Kopf und Rumpf ist bei "v" nicht das Schlüsselwort var vorgewählt, sondern die Konstante ' +
    'vkReturn einer eingebundenen Unit';
  cFindingBeginNotPreselected =
    'Befund: nach dem var-Abschnitt ist bei b und be nicht begin vorgewählt, sondern das getippte Wort selbst ' +
    'als Variable';
  cFindingTrueNotPreselected =
    'Befund: bei "t" nach ":=" ist die Variable test selbst vorgewählt, True steht dahinter';
  cFindingTrueFalseWithoutLetter =
    'Befund: nach ":= " ohne Buchstaben fehlen True und False in der Liste';
  cFindingSemicolonFixesCase =
    'Befund: bei offener Liste übernimmt ";" den gewählten Eintrag in dessen Schreibweise; aus dem getippten ' +
    '"true" wird "True"';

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
    /// <summary>Liste am Zwischenstand öffnen wie mit Strg+Leertaste (ATyping: wie beim Tippen geöffnet).</summary>
    procedure Open(AStage: TTypingStage; ATyping: Boolean = False); overload;
    procedure Open(const ATyped: string; ATyping: Boolean = False); overload;
    procedure CloseList;
    /// <summary>Entscheidung der Auslöseregel für das zuletzt getippte Zeichen von ATyped bei geschlossener Liste.
    /// </summary>
    function OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt.</summary>
    function AcceptedText(const ATyped: string): string;
    function State: string;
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
    /// <summary>Erwartung: das Schlüsselwort ist schon bei v vorgewählt.</summary>
    [Test]
    [Ignore(cFindingKeywordNotPreselected)]
    procedure Step1VarIsPreselectedForV;
    /// <summary>Heute: bei v ist die Konstante vkReturn vorgewählt, var steht an zweiter Stelle.</summary>
    [Test]
    procedure Step1TodayConstantIsPreselectedForV;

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
    /// <summary>Erwartung: begin ist schon bei b und be vorgewählt.</summary>
    [Test]
    [Ignore(cFindingBeginNotPreselected)]
    procedure Step6BeginIsPreselectedForBAndBe;
    /// <summary>Heute: bei b und be ist das getippte Wort selbst als Variable vorgewählt; begin steht bei be an
    /// zweiter, bei b an sechster Stelle.</summary>
    [Test]
    procedure Step6TodayTypedWordItselfIsPreselected;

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
    /// <summary>Erwartung: True ist schon bei t vorgewählt.</summary>
    [Test]
    [Ignore(cFindingTrueNotPreselected)]
    procedure Step9TrueIsPreselectedForT;
    /// <summary>Heute: bei t stehen die eigenen Boolean-Namen vor True.</summary>
    [Test]
    procedure Step9TodayOwnNamesPrecedeTrueForT;
    /// <summary>Erwartung: ohne Buchstaben stehen True und False vorn.</summary>
    [Test]
    [Ignore(cFindingTrueFalseWithoutLetter)]
    procedure Step9TrueAndFalseLeadWithoutALetter;
    /// <summary>Heute: ohne Buchstaben fehlen True und False, vorn stehen die passenden Namen des Projekts.
    /// </summary>
    [Test]
    procedure Step9TodayTrueAndFalseMissingWithoutALetter;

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
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Common.Configuration.Contract,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Providers.Server,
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
end;

procedure TDpccTypingSequenceTests.TearDown;
begin
  CloseList;
  FreeAndNil(FServer);
  FCommitted := '';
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
var
  mAnswer: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
begin
  CloseList;
  FCommitted := '';
  FProvider := TSequenceProvider.Create;
  FProviderRef := FProvider;
  mAnswer := FServer.Answer(ATyped);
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
  FController.OnCommit :=
    procedure(const AItem: TDpccCompletionItem)
    begin
      FCommitted := AItem.Name;
    end;
  mContext := Default(TDpccContext);
  mContext.FileName := cFormFile;
  TTypingSequenceServer.CursorOf(ATyped, mContext.Line, mContext.Character);
  mContext.Prefix := WordBefore(TTypingSequenceServer.LineOf(ATyped));
  mContext.Kind := TDpccContextKind.Identifier;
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
  Assert.AreEqual('var', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.Step1TodayConstantIsPreselectedForV;
begin
  Open(TTypingStage.KeywordV);
  Assert.AreEqual('vkReturn var Val Variant', FView.Names(4), State);
  Assert.AreEqual('vkReturn', FView.SelectedName, State);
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
  end;
end;

procedure TDpccTypingSequenceTests.Step6TodayTypedWordItselfIsPreselected;
begin
  Open(TTypingStage.BeginB);
  Assert.AreEqual('b bmCash bmCard btnRefresh btnRefreshClick begin', FView.Names(6), State);
  Assert.AreEqual('b', FView.SelectedName, State);
  Open(TTypingStage.BeginBe);
  Assert.AreEqual('be begin BeginBatch', FView.Names(3), State);
  Assert.AreEqual('be', FView.SelectedName, State);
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
  Assert.AreEqual('True', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.Step9TodayOwnNamesPrecedeTrueForT;
begin
  Open(TTypingStage.ValueT);
  Assert.AreEqual('test TestMode True', FView.Names(3), State);
  Assert.AreEqual('test', FView.SelectedName, State);
end;

procedure TDpccTypingSequenceTests.Step9TrueAndFalseLeadWithoutALetter;
var
  mHead: string;
begin
  Open(TTypingStage.AfterAssign);
  mHead := FView.Names(2);
  Assert.IsTrue((mHead = 'True False') or (mHead = 'False True'), State);
end;

procedure TDpccTypingSequenceTests.Step9TodayTrueAndFalseMissingWithoutALetter;
var
  mNames: string;
begin
  Open(TTypingStage.AfterAssign);
  mNames := ' ' + FView.Names(MaxInt) + ' ';
  Assert.IsFalse(mNames.Contains(' True '), State);
  Assert.IsFalse(mNames.Contains(' False '), State);
  Assert.AreEqual('test TestMode TraceEnabled TestOrder', FView.Names(4), State);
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

initialization
  TDUnitX.RegisterTestFixture(TDpccTypingSequenceTests);

end.
