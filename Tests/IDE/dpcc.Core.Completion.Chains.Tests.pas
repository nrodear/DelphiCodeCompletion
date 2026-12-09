unit dpcc.Core.Completion.Chains.Tests;

// Kettenvorschläge zum erwarteten Typ (K7) auf der Ebene des Plugins, ohne IDE: die Antwort des Servers auf Stufe 2
// (dpcc.Common.Lsp.Completion.Chains.Tests) als Liste des Plugins.
//   - Gruppe und Rang: Ketten stehen mit eigener Überschrift hinter den direkt passenden Einträgen und vor dem Rest,
//     kürzere vor längeren; das Getippte filtert über jedes Glied, ein Gliedanfang vor einem Treffer mitten im Namen.
//   - Marke „Kette“ (de) bzw. „chain“ (en) und Überschrift „Ketten zu string“.
//   - Übernehmen: Der textEdit ersetzt das Getippte durch die ganze Kette; eine Funktion am Ende bekommt keine
//     Klammern.
//   - Einstellung ChainProposals: Vorgabe an, liegt als completion.chainProposals in settings.json.
// Nicht hier prüfbar, weil es die IDE braucht: wie die Marke im Popup aussieht und dass Enter im Editor die Kette
// tatsächlich einsetzt.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Common.Lsp.Completion.Chains;

type
  [TestFixture]
  TDpccChainTests = class
  private
    FSaved: TCompletionChainLimits;
    /// <summary>Antwort des Servers hinter ATyped auf Stufe 2 als Einträge des Plugins.</summary>
    function ItemsAt(const ATyped: string): TDpccCompletionItems;
    /// <summary>Stelle von AName in AOrder (ohne Überschriften mitzuzählen: Stelle in AOrder); -1 ohne.</summary>
    function PositionOf(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
      const AName: string): Integer;
    function IndexOfName(const AItems: TDpccCompletionItems; const AName: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Ohne Muster: erst die direkt passenden Einträge, dann eine Überschrift und die Ketten (kürzere zuerst,
    /// lokal vor Parameter vor Feld), dann der Rest.</summary>
    [Test]
    procedure ChainsFormTheirOwnGroupAfterFitting;
    /// <summary>Muster "ci": Customer.Address.City (Gliedanfang) vor Customer.Specialty (mitten im Namen);
    /// Customer.Name fällt heraus.</summary>
    [Test]
    procedure PatternFiltersOverLinks;
    /// <summary>Marke „Kette“ bzw. „chain“ und Überschrift der Gruppe.</summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure ChainTagAndHeader(AEnglish: Boolean);
    /// <summary>Der textEdit ersetzt "ci" durch Customer.Address.City; Customer.Address.Format (Funktion) bekommt
    /// beim Übernehmen keine Klammern.</summary>
    [Test]
    procedure AcceptReplacesTypedTextWithoutParentheses;
    /// <summary>ChainProposals: Vorgabe an, als completion.chainProposals in settings.json umgeleitet.</summary>
    [Test]
    procedure SettingDefaultOnRoutedToSettingsJson;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Presentation,
  dpcc.Core.Completion.Parentheses,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.Scopes,
  dpcc.UI.Strings,
  dpcc.UI.Completion.PopupTexts,
  dpcc.Common.Lsp.Completion.Chains.Tests;

{ TDpccChainTests }

procedure TDpccChainTests.Setup;
begin
  FSaved := CompletionChainLimits;
  CompletionChainLimits := TCompletionChainLimits.Default;
  CompletionChainLimits.BudgetMs := 60000;
end;

procedure TDpccChainTests.TearDown;
begin
  CompletionChainLimits := FSaved;
end;

function TDpccChainTests.ItemsAt(const ATyped: string): TDpccCompletionItems;
var
  mServer: TChainServer;
  mAnswer: TJSONObject;
begin
  mServer := TChainServer.Create;
  try
    mAnswer := mServer.Answer(ATyped, 2);
    try
      Result := TDpccServerCompletionProvider.ItemsFromLsp(mAnswer);
    finally
      mAnswer.Free;
    end;
  finally
    mServer.Free;
  end;
end;

function TDpccChainTests.IndexOfName(const AItems: TDpccCompletionItems; const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(AItems) do
  begin
    if AItems[mIndex].Name = AName then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

function TDpccChainTests.PositionOf(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  const AName: string): Integer;
var
  mPosition: Integer;
begin
  for mPosition := 0 to High(AOrder) do
  begin
    if not TDpccRanking.IsHeader(AOrder[mPosition]) and (AItems[AOrder[mPosition]].Name = AName) then
    begin
      Exit(mPosition);
    end;
  end;
  Result := -1;
end;

procedure TDpccChainTests.ChainsFormTheirOwnGroupAfterFitting;
var
  mItems: TDpccCompletionItems;
  mOrder: TArray<Integer>;
  mPosition, mIndex, mFirstChain, mLastChain, mLastFitting, mFirstOther, mDots, mPrevDots: Integer;
begin
  mItems := ItemsAt(cChainsString);
  Assert.IsTrue(mItems[IndexOfName(mItems, 'Customer.Address.City')].Chain, 'Chain gelesen');
  mOrder := TDpccRanking.Order(mItems, '', TDpccRankOptions.Defaults);
  mFirstChain := MaxInt;
  mLastChain := -1;
  mLastFitting := -1;
  mFirstOther := MaxInt;
  mPrevDots := 0;
  for mPosition := 0 to High(mOrder) do
  begin
    mIndex := mOrder[mPosition];
    if TDpccRanking.IsHeader(mIndex) then
    begin
      Continue;
    end;
    if mItems[mIndex].Chain then
    begin
      if mPosition < mFirstChain then
      begin
        mFirstChain := mPosition;
      end;
      mLastChain := mPosition;
      mDots := mItems[mIndex].Name.CountChar('.');
      Assert.IsTrue(mDots >= mPrevDots, 'kürzere zuerst: ' + mItems[mIndex].Name);
      mPrevDots := mDots;
    end
    else if mItems[mIndex].Fits then
    begin
      mLastFitting := mPosition;
    end
    else if mPosition < mFirstOther then
    begin
      mFirstOther := mPosition;
    end;
  end;
  Assert.IsTrue(mLastChain >= 0, 'Ketten in der Liste');
  Assert.IsTrue(mLastFitting < mFirstChain, 'passende vor den Ketten');
  Assert.IsTrue(mLastChain < mFirstOther, 'Ketten vor dem Rest');
  // Eigene Gruppe: eine Überschrift direkt vor der ersten Kette.
  Assert.IsTrue(TDpccRanking.IsHeader(mOrder[mFirstChain - 1]), 'Überschrift vor den Ketten');
  Assert.IsTrue(PositionOf(mItems, mOrder, 'Customer.Name') < PositionOf(mItems, mOrder, 'ACustomer.Name'),
    'lokal vor Parameter');
  Assert.IsTrue(PositionOf(mItems, mOrder, 'ACustomer.Name') < PositionOf(mItems, mOrder, 'FCustomer.Name'),
    'Parameter vor Feld');
end;

procedure TDpccChainTests.PatternFiltersOverLinks;
var
  mItems: TDpccCompletionItems;
  mOrder: TArray<Integer>;
begin
  // Weitertippen filtert im Plugin über die vorhandene Liste.
  mItems := ItemsAt(cChainsString);
  mOrder := TDpccRanking.Order(mItems, 'ci', TDpccRankOptions.Defaults);
  Assert.IsTrue(PositionOf(mItems, mOrder, 'Customer.Address.City') >= 0, 'City');
  Assert.IsTrue(PositionOf(mItems, mOrder, 'Customer.Specialty') >= 0, 'Specialty');
  Assert.AreEqual(-1, PositionOf(mItems, mOrder, 'Customer.Name'), 'Name');
  Assert.IsTrue(PositionOf(mItems, mOrder, 'Customer.Address.City') < PositionOf(mItems, mOrder,
    'Customer.Specialty'), 'Gliedanfang zuerst');
  Assert.AreEqual(TDpccCompletionMatcher.cScorePrefix, TDpccCompletionMatcher.ChainScore('ci',
    'Customer.Address.City'), 'Punkte über das Glied City');
end;

procedure TDpccChainTests.ChainTagAndHeader(AEnglish: Boolean);
var
  mItems: TDpccCompletionItems;
  mItem: TDpccCompletionItem;
  mTag: TDpccTag;
  mText, mHeader: string;
  mOrder: TArray<Integer>;
  mPosition: Integer;
begin
  mItems := ItemsAt(cChainsString);
  mItem := mItems[IndexOfName(mItems, 'Customer.Address.City')];
  if AEnglish then
  begin
    TDpccStrings.Language := High(TDpccLanguage);
  end
  else
  begin
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
  try
    mText := '';
    for mTag in TDpccItemPresentation.Tags(mItem) do
    begin
      if mTag.Id = TDpccTagId.Chain then
      begin
        mText := TDpccCompletionTexts.TagText(mTag);
      end;
    end;
    // Überschrift über der ersten Kette, wie die Liste sie zeigt.
    mOrder := TDpccRanking.Order(mItems, '', TDpccRankOptions.Defaults);
    mPosition := 0;
    while (mPosition < Length(mOrder)) and ((mOrder[mPosition] < 0) or not mItems[mOrder[mPosition]].Chain) do
    begin
      Inc(mPosition);
    end;
    Assert.IsTrue((mPosition > 0) and (mPosition < Length(mOrder)), 'Kette in der Liste');
    Assert.IsTrue(TDpccRanking.IsHeader(mOrder[mPosition - 1]), 'Überschrift vor der ersten Kette');
    mHeader := TDpccCompletionTexts.HeaderText(mItems, mOrder, mPosition - 1);
    if AEnglish then
    begin
      Assert.AreEqual('chain', mText, 'Marke');
      Assert.AreEqual('Chains to string', mHeader, 'Überschrift');
    end
    else
    begin
      Assert.AreEqual('Kette', mText, 'Marke');
      Assert.AreEqual('Ketten zu string', mHeader, 'Überschrift');
    end;
    // Ein gewöhnlicher Eintrag trägt die Marke nicht.
    for mTag in TDpccItemPresentation.Tags(mItems[IndexOfName(mItems, 'Customer')]) do
    begin
      Assert.IsFalse(mTag.Id = TDpccTagId.Chain, 'keine Marke an Customer');
    end;
  finally
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccChainTests.AcceptReplacesTypedTextWithoutParentheses;
var
  mItems: TDpccCompletionItems;
  mItem: TDpccCompletionItem;
begin
  mItems := ItemsAt('  S := ci');
  mItem := mItems[IndexOfName(mItems, 'Customer.Address.City')];
  Assert.IsTrue(mItem.HasTextEdit, 'textEdit');
  Assert.AreEqual('Customer.Address.City', mItem.TextEdit.NewText, 'ganze Kette');
  Assert.AreEqual(Length('  S := '), mItem.TextEdit.StartCharacter, 'ersetzt ab dem Getippten');
  Assert.AreEqual(Length('  S := ci'), mItem.TextEdit.EndCharacter, 'bis zum Cursor');
  Assert.AreEqual(mItem.TextEdit.StartLine, mItem.TextEdit.EndLine, 'eine Zeile');
  mItems := ItemsAt(cChainsString);
  mItem := mItems[IndexOfName(mItems, 'Customer.Address.Format')];
  Assert.AreEqual('Customer.Address.Format', mItem.TextEdit.NewText, 'ohne Klammern im Text');
  Assert.IsFalse(mItem.HasParameters, 'ohne Parameter');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, mItem.HasTextEdit, True, mItem.HasParameters, ';'),
    'keine Klammern beim Übernehmen');
end;

procedure TDpccChainTests.SettingDefaultOnRoutedToSettingsJson;
var
  mSetting: TDpccRoutedSetting;
begin
  Assert.IsTrue(TDpccPluginSettings.Defaults.ChainProposals, 'Vorgabe an');
  Assert.IsTrue(TDpccSettingsScopes.TryRouted(TDpccPluginSettings.cChainProposalsName, mSetting), 'umgeleitet');
  Assert.AreEqual('completion.chainProposals', mSetting.Path, 'Schlüssel');
  Assert.IsTrue(mSetting.Flag, 'true/false');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccChainTests);

end.
