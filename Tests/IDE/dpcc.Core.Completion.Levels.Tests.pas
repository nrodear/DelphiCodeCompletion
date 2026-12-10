unit dpcc.Core.Completion.Levels.Tests;

// Gestufte Liste (K5) auf der Ebene des Plugins, ohne IDE:
//   - TDpccListLevels: Ein weiteres Strg+Leertaste an der Stelle der offenen Liste hebt die Stufe, ein drittes kehrt
//     zurück; eine andere Stelle, eine geschlossene Liste oder die ausgeschaltete Einstellung beginnt mit Usual.
//   - TDpccCompletionController.ChangeLevel: Die offene Liste bleibt stehen (kein HideList), bis die Antwort der neuen
//     Stufe vollständig da ist, und wird dann in einem Schritt ersetzt; ohne Einträge bleibt sie. Die Stufe reist im
//     Kontext zur Quelle und gilt beim Weitertippen (Requery) weiter; Close setzt sie zurück.
//   - Fußzeile (TDpccCompletionTexts): „Strg+Leertaste: mehr zeigen“ bzw. „Alle Einträge · Strg+Leertaste: weniger“,
//     ausgeschaltet die üblichen Tasten.
//   - Antwort des Servers auf Stufe 2 (dpcc.Common.Lsp.Completion.Levels.Tests) als Liste des Plugins: nicht sichtbare
//     Mitglieder markiert (Hidden, Sichtbarkeit als Marke) und ganz am Ende.
//   - Einstellung ListLevels: Vorgabe an, als DWORD in der Registry.
// Nicht hier prüfbar, weil es die IDE braucht: der Tastendruck selbst, dass das Fenster beim Wechsel nicht flackert
// und dass der Hauptthread nicht wartet (die Anfrage läuft im Zeitlimit-Arbeiter des Server-Anbieters).

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller;

type
  /// <summary>Zählt, was die Liste zeigt und wie oft sie verschwindet.</summary>
  TLevelsView = class(TInterfacedObject, IDpccCompletionView)
  public
    Shown: Boolean;
    Hides: Integer;
    Shows: Integer;
    Items: TDpccCompletionItems;
    Order: TArray<Integer>;
    procedure ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>; ASelected: Integer;
      const APattern: string);
    procedure HideList;
    procedure ShowEmpty(const APrefix: string; ATotal: Integer);
    function PageSize: Integer;
    /// <summary>Namen in Anzeigereihenfolge ohne Überschriften, durch Leerzeichen getrennt.</summary>
    function Names: string;
  end;

  /// <summary>Antwortet erst auf Zuruf (Deliver, Finish) wie ein Server im Hintergrund; merkt sich den Kontext.
  /// </summary>
  TLevelsProvider = class(TInterfacedObject, IDpccCompletionProvider)
  public
    Sink: IDpccCompletionSink;
    Context: TDpccContext;
    Queries: Integer;
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    procedure Cancel;
    procedure Deliver(const AItems: TDpccCompletionItems);
    procedure Finish;
  end;

  [TestFixture]
  TDpccListLevelsTests = class
  public
    /// <summary>Ohne gemeldete Liste: Usual, kein Wechsel.</summary>
    [Test]
    procedure FirstPressIsUsual;
    /// <summary>Offene Liste an derselben Stelle: More, Stepped.</summary>
    [Test]
    procedure SecondPressAtSamePlaceRaisesLevel;
    /// <summary>Offene Liste auf More an derselben Stelle: zurück zu Usual, Stepped.</summary>
    [Test]
    procedure ThirdPressReturnsToUsual;
    /// <summary>Andere Zeichenposition, anderer Text der Zeile oder andere Datei: Usual, kein Wechsel.</summary>
    [Test]
    procedure OtherPlaceStartsWithUsual;
    /// <summary>Geschlossene Liste: Usual, auch wenn die Stelle stimmt.</summary>
    [Test]
    procedure ClosedListStartsWithUsual;
    /// <summary>Einstellung aus: immer Usual, nie ein Wechsel.</summary>
    [Test]
    procedure SwitchedOffNeverSteps;
    /// <summary>Die Liste folgt dem Tippen (Follow): Strg+Leertaste an der neuen Stelle wechselt, an der alten nicht.
    /// </summary>
    [Test]
    procedure ListFollowsTyping;
    /// <summary>Reset vergisst die Stelle.</summary>
    [Test]
    procedure ResetForgetsPlace;
  end;

  [TestFixture]
  TDpccLevelControllerTests = class
  private
    FView: TLevelsView;
    FViewRef: IDpccCompletionView;
    FProvider: TLevelsProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    function Context(ALevel: TDpccListLevel): TDpccContext;
    /// <summary>Liste mit Alpha und Beta auf Usual geöffnet und beantwortet.</summary>
    procedure OpenUsual;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Die Stufe reist im Kontext zur Quelle; Start übernimmt sie in Level.</summary>
    [Test]
    procedure LevelTravelsWithTheContext;
    /// <summary>ChangeLevel: kein HideList, die alte Liste bleibt sichtbar auch nach einem Teilergebnis; erst mit
    /// Complete ersetzt die neue sie in einem Schritt.</summary>
    [Test]
    procedure ChangeLevelKeepsListUntilAnswerIsComplete;
    /// <summary>Kommt auf der neuen Stufe nichts, bleibt die bisherige Liste.</summary>
    [Test]
    procedure ChangeLevelWithoutItemsKeepsList;
    /// <summary>Nicht sichtbare Mitglieder stehen in der Liste hinter allen übrigen, auch wenn sie besser passen.
    /// </summary>
    [Test]
    procedure HiddenItemsAreListedLast;
    /// <summary>Weitertippen (Requery) fragt auf der Stufe der offenen Liste; Close setzt sie zurück.</summary>
    [Test]
    procedure RequeryKeepsLevelCloseResets;
    /// <summary>Eine eigene Wahl (Pfeiltasten) bleibt nach dem Wechsel auf demselben Namen.</summary>
    [Test]
    procedure ChangeLevelKeepsUserChoice;
  end;

  [TestFixture]
  TDpccLevelPresentationTests = class
  public
    /// <summary>Fußzeile auf Deutsch und Englisch: Usual „mehr zeigen“, More „Alle Einträge · … weniger“; ohne
    /// gestufte Liste die üblichen Tasten.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure FooterNamesTheLevel(AEnglish: Boolean);
    /// <summary>Antwort des Servers auf Stufe 2 als Liste des Plugins: FSecret und Paint sind Hidden mit ihrer
    /// Sichtbarkeit, tragen sie als Marke und stehen hinter Name und Draw.</summary>
    [Test]
    procedure ServerAnswerOnLevelTwoReadsHiddenLast;
    /// <summary>Einstellung ListLevels: Vorgabe an, als DWORD unter ihrem Namen gespeichert und geladen.</summary>
    [Test]
    procedure ListLevelsSettingDefaultOnInRegistry;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  dpcc.Core.Completion.Fallback,
  dpcc.Core.Completion.Levels,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Presentation,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.Plugin,
  dpcc.Tests.Settings,
  dpcc.UI.Strings,
  dpcc.UI.Completion.PopupTexts,
  dpcc.Common.Lsp.Completion.Levels.Tests;

const
  cFile = 'C:\P\uMain.pas';

function Item(const AName: string; AHidden: Boolean): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Kind := TDpccItemKind.Field;
  Result.Hidden := AHidden;
  if AHidden then
  begin
    Result.Visibility := TDpccVisibility.Private_;
  end;
end;

{ TLevelsView }

procedure TLevelsView.ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  ASelected: Integer; const APattern: string);
begin
  Shown := True;
  Inc(Shows);
  Items := AItems;
  Order := AOrder;
end;

procedure TLevelsView.HideList;
begin
  Shown := False;
  Inc(Hides);
  Items := nil;
  Order := nil;
end;

procedure TLevelsView.ShowEmpty(const APrefix: string; ATotal: Integer);
begin
  Shown := False;
  Items := nil;
  Order := nil;
end;

function TLevelsView.PageSize: Integer;
begin
  Result := 9;
end;

function TLevelsView.Names: string;
var
  mPosition: Integer;
begin
  Result := '';
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      Result := Result + ' ' + Items[Order[mPosition]].Name;
    end;
  end;
  Result := Result.Trim;
end;

{ TLevelsProvider }

procedure TLevelsProvider.Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
begin
  Inc(Queries);
  Context := AContext;
  Sink := ASink;
end;

procedure TLevelsProvider.Cancel;
begin
end;

procedure TLevelsProvider.Deliver(const AItems: TDpccCompletionItems);
begin
  Sink.AddItems(AItems);
end;

procedure TLevelsProvider.Finish;
begin
  Sink.Complete;
end;

{ TDpccListLevelsTests }

function Place(ACharacter: Integer; const ALineText: string): TDpccCompletionPlace;
begin
  Result := TDpccCompletionPlace.At(cFile, 12, ACharacter, ALineText);
end;

procedure TDpccListLevelsTests.FirstPressIsUsual;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'Stufe');
    Assert.IsFalse(mLevels.Stepped, 'kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.SecondPressAtSamePlaceRaisesLevel;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    // Das erste Strg+Leertaste öffnet die Liste dort (Press merkt sich die Stelle, Open meldet sie mit Follow).
    mLevels.Press(Place(9, '  AShape.'), False, TDpccListLevel.Usual, True);
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.More), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'Stufe');
    Assert.IsTrue(mLevels.Stepped, 'Wechsel der offenen Liste');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.ThirdPressReturnsToUsual;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.More), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'zweiter Druck');
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.More,
      True)), 'dritter Druck');
    Assert.IsTrue(mLevels.Stepped, 'auch zurück ohne Schließen');
    Assert.AreEqual(Ord(TDpccListLevel.More), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'vierter Druck');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.OtherPlaceStartsWithUsual;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(8, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'anderes Zeichen');
    Assert.IsFalse(mLevels.Stepped, 'anderes Zeichen: kein Wechsel');
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShope.'), True, TDpccListLevel.Usual,
      True)), 'anderer Text');
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(TDpccCompletionPlace.At('C:\P\uOther.pas', 12, 9,
      '  AShape.'), True, TDpccListLevel.Usual, True)), 'andere Datei');
    Assert.IsFalse(mLevels.Stepped, 'andere Datei: kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.ClosedListStartsWithUsual;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), False, TDpccListLevel.More,
      True)), 'Stufe');
    Assert.IsFalse(mLevels.Stepped, 'kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.SwitchedOffNeverSteps;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    mLevels.Follow(Place(9, '  AShape.'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      False)), 'Stufe');
    Assert.IsFalse(mLevels.Stepped, 'kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.ListFollowsTyping;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    // Geöffnet hinter "AShape.", dann "Dr" getippt: Die Liste filtert mit und steht hinter "Dr".
    mLevels.Follow(Place(9, '  AShape.'));
    mLevels.Follow(Place(11, '  AShape.Dr'));
    Assert.AreEqual(Ord(TDpccListLevel.More), Ord(mLevels.Press(Place(11, '  AShape.Dr'), True,
      TDpccListLevel.Usual, True)), 'neue Stelle');
    mLevels.Follow(Place(11, '  AShape.Dr'));
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.More,
      True)), 'alte Stelle');
    Assert.IsFalse(mLevels.Stepped, 'alte Stelle: kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

procedure TDpccListLevelsTests.ResetForgetsPlace;
var
  mLevels: TDpccListLevels;
begin
  mLevels := TDpccListLevels.Create;
  try
    mLevels.Follow(Place(9, '  AShape.'));
    mLevels.Reset;
    Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(mLevels.Press(Place(9, '  AShape.'), True, TDpccListLevel.Usual,
      True)), 'Stufe');
    Assert.IsFalse(mLevels.Stepped, 'kein Wechsel');
  finally
    mLevels.Free;
  end;
end;

{ TDpccLevelControllerTests }

procedure TDpccLevelControllerTests.Setup;
begin
  FView := TLevelsView.Create;
  FViewRef := FView;
  FProvider := TLevelsProvider.Create;
  FProviderRef := FProvider;
  FController := TDpccCompletionController.Create(FProviderRef, FViewRef);
end;

procedure TDpccLevelControllerTests.TearDown;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FProviderRef := nil;
end;

function TDpccLevelControllerTests.Context(ALevel: TDpccListLevel): TDpccContext;
begin
  Result := Default(TDpccContext);
  Result.FileName := cFile;
  Result.Line := 11;
  Result.Character := 9;
  Result.Kind := TDpccContextKind.MemberAccess;
  Result.Level := ALevel;
end;

procedure TDpccLevelControllerTests.OpenUsual;
begin
  FController.Start(Context(TDpccListLevel.Usual));
  FProvider.Deliver([Item('Alpha', False), Item('Beta', False)]);
  FProvider.Finish;
end;

procedure TDpccLevelControllerTests.LevelTravelsWithTheContext;
begin
  OpenUsual;
  Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(FProvider.Context.Level), 'erste Anfrage');
  Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(FController.Level), 'Stufe der Liste');
  FController.ChangeLevel(Context(TDpccListLevel.More));
  Assert.AreEqual(2, FProvider.Queries, 'neue Anfrage');
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FProvider.Context.Level), 'zweite Anfrage');
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FController.Level), 'Stufe der Liste');
  Assert.IsTrue(FController.Holding, 'wartet auf die Antwort');
end;

procedure TDpccLevelControllerTests.ChangeLevelKeepsListUntilAnswerIsComplete;
var
  mHides: Integer;
begin
  OpenUsual;
  Assert.AreEqual('Alpha Beta', FView.Names, 'Stufe 1');
  mHides := FView.Hides;
  FController.ChangeLevel(Context(TDpccListLevel.More));
  Assert.AreEqual(mHides, FView.Hides, 'kein HideList beim Wechsel');
  Assert.IsTrue(FView.Shown and FController.Active, 'Liste offen');
  FProvider.Deliver([Item('Alpha', False), Item('Beta', False)]);
  Assert.AreEqual('Alpha Beta', FView.Names, 'Teilergebnis ändert die Liste nicht');
  FProvider.Deliver([Item('Gamma', False), Item('Secret', True)]);
  Assert.AreEqual('Alpha Beta', FView.Names, 'auch das zweite Teilergebnis nicht');
  FProvider.Finish;
  Assert.AreEqual(mHides, FView.Hides, 'auch danach kein HideList');
  Assert.AreEqual('Alpha Beta Gamma Secret', FView.Names, 'Stufe 2 in einem Schritt');
  Assert.IsFalse(FController.Holding, 'fertig');
  Assert.IsFalse(FController.Loading, 'geladen');
end;

procedure TDpccLevelControllerTests.ChangeLevelWithoutItemsKeepsList;
begin
  OpenUsual;
  FController.ChangeLevel(Context(TDpccListLevel.More));
  FProvider.Finish;
  Assert.IsTrue(FView.Shown, 'Liste offen');
  Assert.AreEqual('Alpha Beta', FView.Names, 'bisherige Liste');
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FController.Level), 'Stufe');
end;

procedure TDpccLevelControllerTests.HiddenItemsAreListedLast;
begin
  OpenUsual;
  FController.ChangeLevel(Context(TDpccListLevel.More));
  // "Aaa" passt alphabetisch vor alle; als nicht sichtbares Mitglied steht es trotzdem am Ende.
  FProvider.Deliver([Item('Aaa', True), Item('Alpha', False), Item('Beta', False), Item('Abc', True)]);
  FProvider.Finish;
  Assert.AreEqual('Alpha Beta Aaa Abc', FView.Names, 'nicht sichtbare zuletzt');
end;

procedure TDpccLevelControllerTests.RequeryKeepsLevelCloseResets;
begin
  OpenUsual;
  FController.ChangeLevel(Context(TDpccListLevel.More));
  FProvider.Deliver([Item('Alpha', False), Item('Secret', True)]);
  FProvider.Finish;
  // Der Editor baut den Kontext beim Weitertippen neu (ohne Stufe); der Controller fragt auf der Stufe der Liste.
  FController.Requery(Context(TDpccListLevel.Usual));
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FProvider.Context.Level), 'Requery auf Stufe 2');
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FController.Level), 'Stufe bleibt');
  FController.Close;
  Assert.AreEqual(Ord(TDpccListLevel.Usual), Ord(FController.Level), 'Close setzt zurück');
end;

procedure TDpccLevelControllerTests.ChangeLevelKeepsUserChoice;
begin
  OpenUsual;
  Assert.IsTrue(FController.HandleKey(TDpccNavigationKey.Down), 'Pfeil nach unten');
  FController.ChangeLevel(Context(TDpccListLevel.More));
  FProvider.Deliver([Item('Aardvark', False), Item('Alpha', False), Item('Beta', False)]);
  FProvider.Finish;
  Assert.AreEqual('Beta', FView.Items[FView.Order[FController.Selected]].Name, 'Wahl bleibt auf Beta');
end;

{ TDpccLevelPresentationTests }

procedure TDpccLevelPresentationTests.FooterNamesTheLevel(AEnglish: Boolean);
var
  mList: TDpccCompletionList;
begin
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  try
    mList := Default(TDpccCompletionList);
    mList.Items := [Item('Alpha', False)];
    mList.Order := [0];
    mList.RestFrom := -1;
    mList.Levels := True;
    mList.Level := TDpccListLevel.Usual;
    if AEnglish then
    begin
      Assert.AreEqual('Ctrl+Space: show more', TDpccCompletionTexts.FooterLeftText(mList), 'Usual');
    end
    else
    begin
      Assert.AreEqual('Strg+Leertaste: mehr zeigen', TDpccCompletionTexts.FooterLeftText(mList), 'Usual');
    end;
    mList.Level := TDpccListLevel.More;
    if AEnglish then
    begin
      Assert.AreEqual('All entries · Ctrl+Space: fewer', TDpccCompletionTexts.FooterLeftText(mList), 'More');
    end
    else
    begin
      Assert.AreEqual('Alle Einträge · Strg+Leertaste: weniger', TDpccCompletionTexts.FooterLeftText(mList), 'More');
    end;
    // Ausgeschaltet: die üblichen Tasten, gleich welche Stufe.
    mList.Levels := False;
    if AEnglish then
    begin
      Assert.AreEqual('Enter to accept · Esc to close', TDpccCompletionTexts.FooterLeftText(mList), 'aus');
    end
    else
    begin
      Assert.AreEqual('Enter übernehmen · Esc schließen', TDpccCompletionTexts.FooterLeftText(mList), 'aus');
    end;
    // Ein Hinweis der Fußzeile (Favoriten) hat weiter Vorrang.
    mList.Levels := True;
    mList.Notice := 'Hinweis';
    Assert.AreEqual('Hinweis', TDpccCompletionTexts.FooterLeftText(mList), 'Hinweis');
  finally
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccLevelPresentationTests.ServerAnswerOnLevelTwoReadsHiddenLast;
var
  mServer: TListLevelsServer;
  mAnswer: TJSONObject;
  mItems: TDpccCompletionItems;
  mOrder: TArray<Integer>;
  mPosition, mIndex, mLastVisible, mFirstHidden: Integer;
  mTag: TDpccTag;
  mTagged: Boolean;
begin
  mServer := TListLevelsServer.Create;
  try
    mAnswer := mServer.Answer(cLevelsMemberAccess, 2);
    try
      mItems := TDpccServerCompletionProvider.ItemsFromLsp(mAnswer);
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
  end;
  mOrder := TDpccRanking.Order(mItems, '', TDpccRankOptions.Defaults);
  mLastVisible := -1;
  mFirstHidden := MaxInt;
  for mPosition := 0 to High(mOrder) do
  begin
    mIndex := mOrder[mPosition];
    if TDpccRanking.IsHeader(mIndex) then
    begin
      Continue;
    end;
    if mItems[mIndex].Hidden then
    begin
      if mPosition < mFirstHidden then
      begin
        mFirstHidden := mPosition;
      end;
    end
    else
    begin
      mLastVisible := mPosition;
    end;
    if mItems[mIndex].Name = 'FSecret' then
    begin
      Assert.IsTrue(mItems[mIndex].Hidden, 'FSecret Hidden');
      Assert.AreEqual(Ord(TDpccVisibility.Private_), Ord(mItems[mIndex].Visibility), 'FSecret private');
      mTagged := False;
      for mTag in TDpccItemPresentation.Tags(mItems[mIndex]) do
      begin
        mTagged := mTagged or (mTag.Text = 'private');
      end;
      Assert.IsTrue(mTagged, 'Marke private');
    end
    else if mItems[mIndex].Name = 'Paint' then
    begin
      Assert.IsTrue(mItems[mIndex].Hidden, 'Paint Hidden');
      Assert.AreEqual(Ord(TDpccVisibility.Protected_), Ord(mItems[mIndex].Visibility), 'Paint protected');
    end
    else if (mItems[mIndex].Name = 'Name') or (mItems[mIndex].Name = 'Draw') then
    begin
      Assert.IsFalse(mItems[mIndex].Hidden, mItems[mIndex].Name + ' sichtbar');
    end;
  end;
  Assert.IsTrue(mFirstHidden < MaxInt, 'nicht sichtbare Mitglieder in der Liste');
  Assert.IsTrue(mLastVisible < mFirstHidden, Format('sichtbar bis %d, nicht sichtbar ab %d', [mLastVisible,
    mFirstHidden]));
end;

procedure TDpccLevelPresentationTests.ListLevelsSettingDefaultOnInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsTrue(mSettings.ListLevels, 'Vorgabe an');
  mSettings.ListLevels := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mSettings.Save(mRegistry);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cListLevelsName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cListLevelsName), 'aus gespeichert');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.ListLevels, 'geladen aus');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccListLevelsTests);
  TDUnitX.RegisterTestFixture(TDpccLevelControllerTests);
  TDUnitX.RegisterTestFixture(TDpccLevelPresentationTests);

end.
