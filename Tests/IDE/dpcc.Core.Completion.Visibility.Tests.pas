unit dpcc.Core.Completion.Visibility.Tests;

// Sichtbarkeit am Eintrag im Plugin: vom Index über die Antwort des Servers (data.visibility, data.hidden) bis in
// TDpccCompletionItem.Visibility, die Marke vor dem Namen (Schlüssel für protected, Schloss für private, strict
// gefüllt; public und published ohne), ihre Farbe je Stufe der Darstellung und der Text für Screenreader auf Deutsch
// und Englisch. Der Server kommt aus dpcc.Common.Lsp.Completion.Visibility.Tests.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Localization.Language;

type
  [TestFixture]
  TDpccVisibilityTests = class
  private
    FLanguage: TDpccLanguage;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Index → Server → Eintrag: In TCircle.Grow nach "Self." tragen FRadius, FCache, FCore, FArea und
    /// Paint ihre Sichtbarkeit, ohne Hidden; Name und Tag (public, published) ohne Sichtbarkeit und ohne Marke.
    /// </summary>
    [Test]
    procedure ServerVisibilityReachesTheItem;
    /// <summary>Stufe 2 (K5) nach "AShape.": nicht sichtbare Mitglieder sind Hidden und behalten ihre Sichtbarkeit
    /// samt Marke; Name bleibt sichtbar und ohne Marke.</summary>
    [Test]
    procedure HiddenMembersKeepTheirVisibility;
    /// <summary>data.visibility allein (sichtbar), data.hidden allein (älterer Server), beides, unbekannte Wörter.
    /// </summary>
    [Test]
    procedure ItemsFromLspReadVisibility;
    /// <summary>Marke je Sichtbarkeit: Schloss für private, Schlüssel für protected, strict gefüllt; public, published
    /// und Unknown ohne.</summary>
    [Test]
    procedure MarkFollowsVisibility;
    /// <summary>Text für Screenreader: „Sichtbarkeit protected“ bzw. „visibility protected“, bei nicht sichtbaren
    /// Mitgliedern „strict private, hier nicht zugänglich“ bzw. „…, not accessible here“; public ohne Text.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure AccessibleTextNamesVisibility(AEnglish: Boolean);
    /// <summary>Zustand für UI Automation: angeheftet, Sichtbarkeit, Marken; das Wort der Sichtbarkeit nicht
    /// sichtbarer Mitglieder steht nur einmal darin.</summary>
    [Test]
    procedure StatusNamesVisibilityOnce;
    /// <summary>Farbe der Marke je Stufe: sichtbar wie die Art-Spalte, nicht sichtbar in Look.TagWarn (Unscheinbar
    /// gedämpft), gewählte Zeile in den Farben von Marked und nie gedämpft, gedämpfte Zeile gemischt.</summary>
    [Test]
    procedure MarkColorFollowsTheLook;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  dpcc.Core.Style.Color,
  dpcc.Core.Style.Palette,
  dpcc.Core.Style.Look,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Presentation,
  dpcc.Core.Completion.Providers.Server,
  dpcc.UI.Completion.RowColors,
  dpcc.Common.Lsp.Completion.Visibility.Tests;

/// <summary>Liste des Plugins aus der Antwort des Servers hinter ATyped in AFileName auf Stufe ALevel.</summary>
function ServerItems(const AFileName, ATyped: string; ALevel: Integer): TDpccCompletionItems;
var
  mServer: TVisibilityServer;
  mAnswer: TJSONObject;
begin
  mServer := TVisibilityServer.Create;
  try
    mAnswer := mServer.Answer(AFileName, ATyped, ALevel);
    try
      Result := TDpccServerCompletionProvider.ItemsFromLsp(mAnswer);
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
  end;
end;

/// <summary>Eintrag namens AName; der Test schlägt fehl, wenn er fehlt.</summary>
function ItemNamed(const AItems: TDpccCompletionItems; const AName: string): TDpccCompletionItem;
var
  mItem: TDpccCompletionItem;
begin
  for mItem in AItems do
  begin
    if mItem.Name = AName then
    begin
      Exit(mItem);
    end;
  end;
  Assert.Fail(AName + ' fehlt in der Liste');
  Result := Default(TDpccCompletionItem);
end;

/// <summary>Sichtbarkeit, Hidden und Marke des Eintrags AName.</summary>
procedure CheckItem(const AItems: TDpccCompletionItems; const AName: string; AVisibility: TDpccVisibility;
  AHidden: Boolean; AMark: TDpccVisibilityMark);
var
  mItem: TDpccCompletionItem;
begin
  mItem := ItemNamed(AItems, AName);
  Assert.AreEqual(Ord(AVisibility), Ord(mItem.Visibility), AName + ': Visibility');
  Assert.AreEqual(Ord(AHidden), Ord(mItem.Hidden), AName + ': Hidden');
  Assert.AreEqual(Ord(AMark), Ord(TDpccItemPresentation.VisibilityMark(mItem)), AName + ': Marke');
end;

/// <summary>Eintrag eines Felds mit Sichtbarkeit AVisibility, an der Stelle nicht sichtbar bei AHidden.</summary>
function Member(const AName: string; AVisibility: TDpccVisibility; AHidden: Boolean): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Kind := TDpccItemKind.Field;
  Result.UnitUsed := True;
  Result.Visibility := AVisibility;
  Result.Hidden := AHidden;
end;

procedure Same(AExpected, AActual: TDpccColor; const AName: string);
begin
  Assert.AreEqual(TDpccColorMath.ToHex(AExpected), TDpccColorMath.ToHex(AActual), AName);
end;

{ TDpccVisibilityTests }

procedure TDpccVisibilityTests.Setup;
begin
  FLanguage := TDpccTextLanguage.Current;
  TDpccTextLanguage.Current := TDpccLanguage.German;
end;

procedure TDpccVisibilityTests.TearDown;
begin
  TDpccTextLanguage.Current := FLanguage;
end;

procedure TDpccVisibilityTests.ServerVisibilityReachesTheItem;
var
  mItems: TDpccCompletionItems;
begin
  mItems := ServerItems(cVisibilityCircleFile, cVisibilitySelfAccess, 0);
  CheckItem(mItems, 'FRadius', TDpccVisibility.StrictPrivate, False, TDpccVisibilityMark.LockStrict);
  CheckItem(mItems, 'FCache', TDpccVisibility.Private_, False, TDpccVisibilityMark.Lock);
  CheckItem(mItems, 'FCore', TDpccVisibility.StrictProtected, False, TDpccVisibilityMark.KeyStrict);
  CheckItem(mItems, 'FArea', TDpccVisibility.Protected_, False, TDpccVisibilityMark.Key);
  CheckItem(mItems, 'Paint', TDpccVisibility.Protected_, False, TDpccVisibilityMark.Key);
  CheckItem(mItems, 'Name', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
  CheckItem(mItems, 'Tag', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
  // Sichtbare Mitglieder bekommen keine Marke rechts; die Sichtbarkeit steht nur vor dem Namen.
  Assert.AreEqual(0, Length(TDpccItemPresentation.PlainTags(TDpccItemPresentation.Tags(ItemNamed(mItems,
    'FArea')))), 'FArea ohne Marke rechts');
end;

procedure TDpccVisibilityTests.HiddenMembersKeepTheirVisibility;
var
  mItems: TDpccCompletionItems;
begin
  mItems := ServerItems(cVisibilityMainFile, cVisibilityForeignAccess, 2);
  CheckItem(mItems, 'FLocked', TDpccVisibility.StrictPrivate, True, TDpccVisibilityMark.LockStrict);
  CheckItem(mItems, 'FSecret', TDpccVisibility.Private_, True, TDpccVisibilityMark.Lock);
  CheckItem(mItems, 'FCore', TDpccVisibility.StrictProtected, True, TDpccVisibilityMark.KeyStrict);
  CheckItem(mItems, 'FArea', TDpccVisibility.Protected_, True, TDpccVisibilityMark.Key);
  CheckItem(mItems, 'Name', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
  Assert.AreEqual('private, hier nicht zugänglich',
    TDpccItemPresentation.AccessibleVisibility(ItemNamed(mItems, 'FSecret')), 'Text für Screenreader');
end;

procedure TDpccVisibilityTests.ItemsFromLspReadVisibility;
var
  mResponse: TJSONValue;
  mItems: TDpccCompletionItems;
begin
  mResponse := TJSONObject.ParseJSONValue('{"isIncomplete":false,"items":[' +
    '{"label":"FArea","kind":5,"data":{"container":"TShape","visibility":"protected"}},' +
    '{"label":"FOld","kind":5,"data":{"container":"TShape","hidden":"private"}},' +
    '{"label":"FBoth","kind":5,"data":{"container":"TShape","visibility":"strict private",' +
    '"hidden":"strict private"}},' +
    '{"label":"FOdd","kind":5,"data":{"container":"TShape","visibility":"internal"}},' +
    '{"label":"Name","kind":5,"data":{"container":"TShape"}},' +
    '{"label":"Plain","kind":6}]}');
  try
    mItems := TDpccServerCompletionProvider.ItemsFromLsp(mResponse);
  finally
    mResponse.Free;
  end;
  CheckItem(mItems, 'FArea', TDpccVisibility.Protected_, False, TDpccVisibilityMark.Key);
  CheckItem(mItems, 'FOld', TDpccVisibility.Private_, True, TDpccVisibilityMark.Lock);
  CheckItem(mItems, 'FBoth', TDpccVisibility.StrictPrivate, True, TDpccVisibilityMark.LockStrict);
  CheckItem(mItems, 'FOdd', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
  CheckItem(mItems, 'Name', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
  CheckItem(mItems, 'Plain', TDpccVisibility.Unknown, False, TDpccVisibilityMark.None);
end;

procedure TDpccVisibilityTests.MarkFollowsVisibility;
const
  cMarks: array[TDpccVisibility] of TDpccVisibilityMark = (TDpccVisibilityMark.None,
    TDpccVisibilityMark.LockStrict, TDpccVisibilityMark.Lock, TDpccVisibilityMark.KeyStrict, TDpccVisibilityMark.Key,
    TDpccVisibilityMark.None, TDpccVisibilityMark.None);
  cWords: array[TDpccVisibility] of string = ('', 'strict private', 'private', 'strict protected', 'protected', '',
    '');
var
  mVisibility: TDpccVisibility;
  mName: string;
begin
  for mVisibility := Low(TDpccVisibility) to High(TDpccVisibility) do
  begin
    mName := 'Sichtbarkeit ' + IntToStr(Ord(mVisibility));
    Assert.AreEqual(Ord(cMarks[mVisibility]),
      Ord(TDpccItemPresentation.VisibilityMark(Member('F', mVisibility, False))), mName + ': Marke');
    Assert.AreEqual(Ord(cMarks[mVisibility]),
      Ord(TDpccItemPresentation.VisibilityMark(Member('F', mVisibility, True))), mName + ': Marke nicht sichtbar');
    Assert.AreEqual(cWords[mVisibility], TDpccItemPresentation.VisibilityWord(mVisibility), mName + ': Wort');
  end;
end;

procedure TDpccVisibilityTests.AccessibleTextNamesVisibility(AEnglish: Boolean);
begin
  if AEnglish then
  begin
    TDpccTextLanguage.Current := TDpccLanguage.English;
    Assert.AreEqual('visibility protected', TDpccItemPresentation.AccessibleVisibility(
      Member('FArea', TDpccVisibility.Protected_, False)));
    Assert.AreEqual('strict private, not accessible here', TDpccItemPresentation.AccessibleVisibility(
      Member('FLocked', TDpccVisibility.StrictPrivate, True)));
  end
  else
  begin
    Assert.AreEqual('Sichtbarkeit protected', TDpccItemPresentation.AccessibleVisibility(
      Member('FArea', TDpccVisibility.Protected_, False)));
    Assert.AreEqual('strict private, hier nicht zugänglich', TDpccItemPresentation.AccessibleVisibility(
      Member('FLocked', TDpccVisibility.StrictPrivate, True)));
  end;
  Assert.AreEqual('', TDpccItemPresentation.AccessibleVisibility(Member('Name', TDpccVisibility.Public_, False)),
    'public');
  Assert.AreEqual('', TDpccItemPresentation.AccessibleVisibility(Member('Tag', TDpccVisibility.Published_, False)),
    'published');
  Assert.AreEqual('', TDpccItemPresentation.AccessibleVisibility(Member('X', TDpccVisibility.Unknown, False)),
    'ohne Angabe');
end;

procedure TDpccVisibilityTests.StatusNamesVisibilityOnce;
var
  mHidden, mVisible, mPublic: TDpccCompletionItem;
begin
  mHidden := Member('FSecret', TDpccVisibility.Private_, True);
  mVisible := Member('FArea', TDpccVisibility.Protected_, False);
  mPublic := Member('Name', TDpccVisibility.Unknown, False);
  // Die Marke rechts „private“ bleibt in der Zeile; der Zustand nennt das Wort einmal.
  Assert.AreEqual('private', TDpccItemPresentation.TagText(mHidden), 'Marke rechts');
  Assert.AreEqual('private, hier nicht zugänglich',
    TDpccItemPresentation.AccessibleStatus(mHidden, TDpccItemPresentation.Tags(mHidden), ''), 'nicht sichtbar');
  Assert.AreEqual('angeheftet, Sichtbarkeit protected',
    TDpccItemPresentation.AccessibleStatus(mVisible, TDpccItemPresentation.Tags(mVisible), 'angeheftet'),
    'sichtbar, angeheftet');
  Assert.AreEqual('', TDpccItemPresentation.AccessibleStatus(mPublic, TDpccItemPresentation.Tags(mPublic), ''),
    'public ohne Zustand');
  // Übrige Marken bleiben in ihrer Reihenfolge hinter der Sichtbarkeit.
  mVisible.Directives := ['deprecated'];
  Assert.AreEqual('Sichtbarkeit protected, deprecated',
    TDpccItemPresentation.AccessibleStatus(mVisible, TDpccItemPresentation.Tags(mVisible), ''), 'mit deprecated');
end;

procedure TDpccVisibilityTests.MarkColorFollowsTheLook;
var
  mLevel: TDpccLookLevel;
  mLook: TDpccLook;
  mName: string;
begin
  for mLevel := Low(TDpccLookLevel) to High(TDpccLookLevel) do
  begin
    mLook := TDpccLook.From(TDpccColors.Light, mLevel);
    mName := DpccLookLevelToId(mLevel);
    Same(TDpccCompletionRowColors.KindColor(mLook, 'field'),
      TDpccCompletionRowColors.VisibilityColor(mLook, 'field', False, False, False), mName + ': wie die Art');
    Same(mLook.TagWarn, TDpccCompletionRowColors.VisibilityColor(mLook, 'field', True, False, False),
      mName + ': nicht sichtbar in Warnfarbe');
    Same(TDpccCompletionRowColors.KindColor(mLook.Marked, 'field'),
      TDpccCompletionRowColors.VisibilityColor(mLook, 'field', False, True, False), mName + ': gewählt');
    Same(mLook.Marked.TagWarn, TDpccCompletionRowColors.VisibilityColor(mLook, 'field', True, True, True),
      mName + ': gewählt nie gedämpft');
    Same(TDpccCompletionRowColors.Dim(mLook, mLook.TagWarn, True),
      TDpccCompletionRowColors.VisibilityColor(mLook, 'field', True, False, True), mName + ': gedämpft');
  end;
  // Unscheinbar: auch die Marke nicht sichtbarer Mitglieder gedämpft statt in Warnfarbe.
  mLook := TDpccLook.From(TDpccColors.Light, TDpccLookLevel.Plain);
  Same(mLook.Colors.Muted, TDpccCompletionRowColors.VisibilityColor(mLook, 'field', True, False, False),
    'Unscheinbar gedämpft');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccVisibilityTests);

end.
