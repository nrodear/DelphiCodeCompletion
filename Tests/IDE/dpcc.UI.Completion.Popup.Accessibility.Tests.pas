unit dpcc.UI.Completion.Popup.Accessibility.Tests;

// Bedienungshilfen der Vervollständigungsliste (#447) nach dem Neufiltern: UI Automation fragt mit alten Positionen
// und, bei einer passiven Liste, ohne Auswahl (-1). Keine Abfrage darf eine Ausnahme auslösen; eine ERangeError in
// AccessibleIsHeader schaltete die Vervollständigung nach drei Fehlern ab. Das Fenster bekommt ein Handle, bleibt
// aber unsichtbar (wie in den Zeichentests).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccPopupAccessibilityTests = class
  public
    /// <summary>Erstes Anzeigen und Ansagen legen bleibende Daten an (Texte der Sprache, VCL, UI Automation): die
    /// Fälle einmal vorab, damit die Leckprüfung nur die Tests selbst misst.</summary>
    [SetupFixture]
    procedure Prewarm;
    /// <summary>Fünf Einträge, Auswahl am Ende, neu gefiltert auf weniger (mit Überschrift) und auf keine: alle
    /// Abfragen für alte und neue Positionen ohne Ausnahme, mit sinnvollen Werten.</summary>
    [Test]
    procedure QueriesSurviveRefilter;
    /// <summary>Passive Liste (-1) und Auswahl hinter dem Ende: keine Auswahl, kein gewählter Eintrag.</summary>
    [Test]
    procedure SelectionWithoutValidPosition;
    /// <summary>Die UI-Automation-Liste fragt ihre Quelle nur nach Positionen innerhalb der Liste.</summary>
    [Test]
    procedure ListAsksOnlyValidPositions;
    /// <summary>Der Zustand eines Eintrags nennt seine Sichtbarkeit (Marke vor dem Namen): „Sichtbarkeit protected“,
    /// bei nicht sichtbaren Mitgliedern (K5) „private, hier nicht zugänglich“ ohne das Wort doppelt; public ohne.
    /// </summary>
    [Test]
    procedure StatusNamesVisibility;
  end;

implementation

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Types,
  dpcc.Common.Localization.Texts,
  dpcc.Core.Localization.Language,
  dpcc.Core.Style.Palette,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Ranking,
  dpcc.UI.Popup.Accessibility,
  dpcc.UI.Completion.Popup;

type
  /// <summary>Liste, die nie sichtbar wird.</summary>
  THiddenList = class(TDpccCompletionPopup)
  protected
    procedure WndProc(var Message: TMessage); override;
  end;

  /// <summary>Quelle wie die frühere ungeprüfte Fassung: Jede Position außerhalb der Liste löst ERangeError aus.
  /// </summary>
  TStrictSource = class(TInterfacedObject, IDpccAccessibleItems)
  private
    FCount: Integer;
    FSelected: Integer;
    FHeader: Integer;
    procedure Check(APosition: Integer);
  public
    constructor Create(ACount, ASelected, AHeader: Integer);
    function AccessibleCount: Integer;
    function AccessibleSelected: Integer;
    function AccessibleId(APosition: Integer): Integer;
    function AccessibleName(APosition: Integer): string;
    function AccessibleStatus(APosition: Integer): string;
    function AccessibleHelp(APosition: Integer): string;
    function AccessibleIsHeader(APosition: Integer): Boolean;
    function AccessibleBounds(APosition: Integer; out ARect: TRect): Boolean;
    procedure AccessibleSelect(APosition: Integer);
  end;

procedure THiddenList.WndProc(var Message: TMessage);
begin
  if Message.Msg = WM_WINDOWPOSCHANGING then
  begin
    PWindowPos(Message.LParam)^.flags := PWindowPos(Message.LParam)^.flags and not SWP_SHOWWINDOW;
  end;
  inherited WndProc(Message);
end;

constructor TStrictSource.Create(ACount, ASelected, AHeader: Integer);
begin
  inherited Create;
  FCount := ACount;
  FSelected := ASelected;
  FHeader := AHeader;
end;

procedure TStrictSource.Check(APosition: Integer);
begin
  if (APosition < 0) or (APosition >= FCount) then
  begin
    raise ERangeError.CreateFmt('Position %d außerhalb von %d', [APosition, FCount]);
  end;
end;

function TStrictSource.AccessibleCount: Integer;
begin
  Result := FCount;
end;

function TStrictSource.AccessibleSelected: Integer;
begin
  Result := FSelected;
end;

function TStrictSource.AccessibleId(APosition: Integer): Integer;
begin
  Check(APosition);
  Result := APosition;
end;

function TStrictSource.AccessibleName(APosition: Integer): string;
begin
  Check(APosition);
  Result := 'Eintrag ' + IntToStr(APosition);
end;

function TStrictSource.AccessibleStatus(APosition: Integer): string;
begin
  Check(APosition);
  Result := '';
end;

function TStrictSource.AccessibleHelp(APosition: Integer): string;
begin
  Check(APosition);
  Result := '';
end;

function TStrictSource.AccessibleIsHeader(APosition: Integer): Boolean;
begin
  Check(APosition);
  Result := APosition = FHeader;
end;

function TStrictSource.AccessibleBounds(APosition: Integer; out ARect: TRect): Boolean;
begin
  Check(APosition);
  ARect := TRect.Empty;
  Result := False;
end;

procedure TStrictSource.AccessibleSelect(APosition: Integer);
begin
  Check(APosition);
end;

function Entry(const AName: string): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Kind := TDpccItemKind.Variable;
  Result.UnitUsed := True;
end;

function NewList: THiddenList;
var
  mArea: TRect;
begin
  Result := THiddenList.Create(nil);
  Result.Colors := TDpccColors.Light;
  Result.SetScaling(96, 1, 'Consolas', 10);
  Result.VisibleRows := 10;
  mArea := THiddenList.WorkAreaAt(Point(0, 0));
  Result.Anchor := Rect(mArea.Left + 40, mArea.Top + 40, mArea.Left + 100, mArea.Top + 58);
end;

/// <summary>Alle Abfragen für die Positionen -2 bis AUpTo; Ausnahmen schlagen den Test fehl.</summary>
procedure AskAll(const AItems: IDpccAccessibleItems; AUpTo: Integer);
var
  mPosition: Integer;
  mRect: TRect;
begin
  AItems.AccessibleCount;
  AItems.AccessibleSelected;
  for mPosition := -2 to AUpTo do
  begin
    AItems.AccessibleId(mPosition);
    AItems.AccessibleName(mPosition);
    AItems.AccessibleStatus(mPosition);
    AItems.AccessibleHelp(mPosition);
    AItems.AccessibleIsHeader(mPosition);
    AItems.AccessibleBounds(mPosition, mRect);
    AItems.AccessibleSelect(mPosition);
  end;
end;

{ TDpccPopupAccessibilityTests }

procedure TDpccPopupAccessibilityTests.Prewarm;
begin
  // Dieselbe Sprache wie in den Tests (TLeakMonitor.PreSetup).
  TDpccLocale.Use(TTextLanguage.German);
  QueriesSurviveRefilter;
  SelectionWithoutValidPosition;
end;

procedure TDpccPopupAccessibilityTests.QueriesSurviveRefilter;
var
  mList: THiddenList;
  mItems: IDpccAccessibleItems;
  mEntries: TDpccCompletionItems;
  mRect: TRect;
begin
  mEntries := [Entry('override'), Entry('overload'), Entry('Overflow'), Entry('OverrideMe'), Entry('overlay')];
  mList := NewList;
  try
    Assert.IsTrue(Supports(mList, IDpccAccessibleItems, mItems));
    // Fünf Einträge, der letzte gewählt.
    mList.ShowList(mEntries, [0, 1, 2, 3, 4], 4, 'ov');
    Assert.IsFalse(mList.IsShown, 'Fenster wurde sichtbar');
    Assert.AreEqual(4, mItems.AccessibleSelected);
    Assert.AreEqual('overlay', mItems.AccessibleName(4));
    AskAll(mItems, 7);
    // Neu gefiltert auf zwei Einträge mit Überschrift dazwischen; die alte Auswahl 4 liegt hinter dem Ende.
    mList.ShowList(mEntries, [1, TDpccRanking.cRestHeader, 3], 4, 'ove');
    Assert.AreEqual(-1, mItems.AccessibleSelected, 'alte Auswahl hinter dem Ende');
    AskAll(mItems, 7);
    Assert.AreEqual(1, mItems.AccessibleId(0));
    Assert.AreEqual('overload', mItems.AccessibleName(0));
    Assert.IsTrue(mItems.AccessibleIsHeader(1));
    Assert.IsFalse(mItems.AccessibleIsHeader(2));
    Assert.AreEqual('OverrideMe', mItems.AccessibleName(2));
    // Alte Positionen: neutral.
    Assert.AreEqual(cDpccNoAccessibleId, mItems.AccessibleId(4));
    Assert.AreEqual('', mItems.AccessibleName(4));
    Assert.AreEqual('', mItems.AccessibleStatus(4));
    Assert.AreEqual('', mItems.AccessibleHelp(4));
    Assert.IsFalse(mItems.AccessibleIsHeader(4));
    Assert.IsFalse(mItems.AccessibleBounds(4, mRect));
    // Auf keinen Eintrag gefiltert (ShowList mit leerer Reihenfolge und leerer Zustand).
    mList.ShowList(mEntries, nil, 4, 'overx');
    Assert.AreEqual(-1, mItems.AccessibleSelected);
    AskAll(mItems, 7);
    mList.ShowEmpty('overxy', 5);
    Assert.AreEqual(0, mItems.AccessibleCount);
    Assert.AreEqual(-1, mItems.AccessibleSelected);
    AskAll(mItems, 7);
    mList.HideList;
    AskAll(mItems, 7);
  finally
    mItems := nil;
    mList.Free;
  end;
end;

procedure TDpccPopupAccessibilityTests.SelectionWithoutValidPosition;
var
  mList: THiddenList;
  mItems: IDpccAccessibleItems;
  mAccessible: TDpccAccessibleList;
  mKeep: IDpccRawElementProvider;
  mEntries: TDpccCompletionItems;
begin
  mEntries := [Entry('virtual'), Entry('VirtualAlloc'), Entry('Visible')];
  mList := NewList;
  mAccessible := nil;
  try
    Assert.IsTrue(Supports(mList, IDpccAccessibleItems, mItems));
    mAccessible := TDpccAccessibleList.Create(0, 'Liste', mItems);
    mKeep := mAccessible;
    // Passive Liste (#471): ohne Auswahl; das löste in SelectionChanged die ERangeError aus.
    mList.ShowList(mEntries, [0, 1, 2], -1, 'vi');
    Assert.AreEqual(-1, mItems.AccessibleSelected);
    Assert.IsFalse(mItems.AccessibleIsHeader(-1));
    Assert.IsTrue(mAccessible.SelectedItem = nil);
    mAccessible.SelectionChanged;
    mAccessible.ItemsChanged;
    // Auswahl hinter dem Ende wird zu keiner Auswahl.
    mList.ShowList(mEntries, [0], 2, 'vir');
    Assert.AreEqual(-1, mItems.AccessibleSelected);
    Assert.IsTrue(mAccessible.SelectedItem = nil);
    mAccessible.SelectionChanged;
    // Gültige Auswahl bleibt.
    mList.ShowList(mEntries, [0, 1], 1, 'vi');
    Assert.AreEqual(1, mItems.AccessibleSelected);
  finally
    if mAccessible <> nil then
    begin
      mAccessible.Detach;
    end;
    mKeep := nil;
    mItems := nil;
    mList.Free;
  end;
end;

/// <summary>Gibt die Liste über einer strengen Quelle einen gewählten Eintrag zurück? Fragt sie die Quelle außerhalb
/// der Liste, schlägt der Test mit ERangeError fehl.</summary>
function HasSelected(ACount, ASelected, AHeader: Integer): Boolean;
var
  mSource: IDpccAccessibleItems;
  mAccessible: TDpccAccessibleList;
  mKeep: IDpccRawElementProvider;
begin
  mSource := TStrictSource.Create(ACount, ASelected, AHeader);
  mAccessible := TDpccAccessibleList.Create(0, 'Liste', mSource);
  mKeep := mAccessible;
  try
    Result := mAccessible.SelectedItem <> nil;
    mAccessible.SelectionChanged;
  finally
    mAccessible.Detach;
  end;
end;

procedure TDpccPopupAccessibilityTests.ListAsksOnlyValidPositions;
begin
  // Ohne Auswahl, hinter dem Ende, leere Liste: keine Frage an die Quelle außerhalb, kein Eintrag.
  Assert.IsFalse(HasSelected(3, -1, -1), 'ohne Auswahl');
  Assert.IsFalse(HasSelected(3, 3, -1), 'direkt hinter dem Ende');
  Assert.IsFalse(HasSelected(3, 7, -1), 'weit hinter dem Ende');
  Assert.IsFalse(HasSelected(0, 0, -1), 'leere Liste');
  // Gewählt ist ein Eintrag bzw. eine Überschrift.
  Assert.IsTrue(HasSelected(3, 1, 0), 'Eintrag');
  Assert.IsFalse(HasSelected(3, 0, 0), 'Überschrift');
end;

procedure TDpccPopupAccessibilityTests.StatusNamesVisibility;
var
  mList: THiddenList;
  mItems: IDpccAccessibleItems;
  mEntries: TDpccCompletionItems;
  mLanguage: TDpccLanguage;
begin
  mEntries := [Entry('FArea'), Entry('FSecret'), Entry('Name')];
  mEntries[0].Visibility := TDpccVisibility.Protected_;
  mEntries[1].Visibility := TDpccVisibility.Private_;
  mEntries[1].Hidden := True;
  mLanguage := TDpccTextLanguage.Current;
  TDpccTextLanguage.Current := TDpccLanguage.German;
  mList := NewList;
  try
    Assert.IsTrue(Supports(mList, IDpccAccessibleItems, mItems));
    mList.ShowList(mEntries, [0, 1, 2], 0, '');
    Assert.AreEqual('Sichtbarkeit protected', mItems.AccessibleStatus(0), 'protected');
    Assert.AreEqual('private, hier nicht zugänglich', mItems.AccessibleStatus(1), 'nicht sichtbar');
    Assert.AreEqual('', mItems.AccessibleStatus(2), 'public');
    Assert.AreEqual('FArea', mItems.AccessibleName(0), 'Name bleibt der Bezeichner');
  finally
    mItems := nil;
    mList.Free;
    TDpccTextLanguage.Current := mLanguage;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccPopupAccessibilityTests);

end.
