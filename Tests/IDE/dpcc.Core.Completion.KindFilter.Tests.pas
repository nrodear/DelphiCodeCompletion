unit dpcc.Core.Completion.KindFilter.Tests;

// Art-Filter in der offenen Liste (AF), ohne IDE:
//   - TDpccKindFilter: Gruppen nach der Art der Einträge, Schlüsselwörter, Vorlagen und Anlege-Einträge nur unter
//     „Alle“; reihum vorwärts und rückwärts, Gruppen ohne Treffer übersprungen, der Rest (#497) zählt nicht;
//     Filtern lässt die Reihenfolge, Überschriften nur über verbliebenen Einträgen, die Stelle des Rests rückt mit.
//   - TDpccCompletionController: CycleKindGroup filtert die offene Liste und meldet die Gruppe der Ansicht; die Vorwahl
//     springt auf den ersten Eintrag der Gruppe; Getipptes filtert weiter (ohne Treffer der Gruppe zeigt die Liste
//     alle Treffer, die Wahl bleibt); ein Stufenwechsel (K5) behält den Filter; Schließen und eine neue Liste fallen
//     auf „Alle“ zurück; ohne Liste und im Mengenmodus (#448) keine Wirkung.
//   - Fußzeile (TDpccCompletionTexts): „Methoden (3) · Strg+→ weiter“ nur mit aktivem Filter; ein Hinweis hat Vorrang.
//   - Einstellung KindFilter: Vorgabe an, als DWORD in der Registry.
// Nicht hier prüfbar, weil es die IDE braucht: die Tasten selbst (Strg+→, Strg+←, Strg+Umschalt+→ über den
// Tastatur-Hook, nur bei sichtbarer Liste) und das Zeichnen der Fußzeile.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.KindFilter;

type
  /// <summary>Merkt sich die gezeigte Liste und die gemeldete Gruppe des Art-Filters.</summary>
  TKindView = class(TInterfacedObject, IDpccCompletionView, IDpccCompletionKindView)
  public
    Items: TDpccCompletionItems;
    Order: TArray<Integer>;
    Group: TDpccKindGroup;
    GroupCalls: Integer;
    procedure ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>; ASelected: Integer;
      const APattern: string);
    procedure HideList;
    procedure ShowEmpty(const APrefix: string; ATotal: Integer);
    function PageSize: Integer;
    procedure ShowKindGroup(AGroup: TDpccKindGroup);
    /// <summary>Namen in Anzeigereihenfolge ohne Überschriften, durch Leerzeichen getrennt.</summary>
    function Names: string;
    /// <summary>Zahl der Einträge ohne Überschriften.</summary>
    function NameCount: Integer;
    /// <summary>Stehen nur Einträge der Gruppe AGroup in der Liste (und mindestens einer)?</summary>
    function OnlyGroup(AGroup: TDpccKindGroup): Boolean;
  end;

  /// <summary>Antwortet erst auf Zuruf (Deliver, Finish) wie ein Server im Hintergrund.</summary>
  TKindProvider = class(TInterfacedObject, IDpccCompletionProvider)
  public
    Sink: IDpccCompletionSink;
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    procedure Cancel;
    procedure Deliver(const AItems: TDpccCompletionItems);
    procedure Finish;
  end;

  [TestFixture]
  TDpccKindFilterTests = class
  public
    /// <summary>Gruppen nach der Art: Methoden, Eigenschaften (samt Ereignissen), Felder/Variablen/Konstanten (samt
    /// Parametern und Aufzählungswerten), Typen (samt Attributen); Schlüsselwörter, Snippets, Units, XMLDoc-Tags und
    /// Unbekanntes zu keiner Gruppe.</summary>
    [Test]
    procedure GroupsFollowTheKind;
    /// <summary>Vorlagen und Anlege-Einträge gehören zu keiner Gruppe, auch wenn sie als Methode gemeldet werden; unter
    /// „Alle“ stehen sie.</summary>
    [Test]
    procedure TemplatesAndCreatorsOnlyUnderAll;
    /// <summary>Vorwärts: Alle, Methoden, Eigenschaften, Felder, Typen, Alle.</summary>
    [Test]
    procedure CyclesForward;
    /// <summary>Rückwärts: Alle, Typen, Felder, Eigenschaften, Methoden, Alle.</summary>
    [Test]
    procedure CyclesBackward;
    /// <summary>Gruppen ohne Treffer werden in beiden Richtungen übersprungen.</summary>
    [Test]
    procedure SkipsEmptyGroups;
    /// <summary>Hat keine Gruppe Treffer (nur Schlüsselwörter), bleibt es bei „Alle“.</summary>
    [Test]
    procedure WithoutGroupsStaysAll;
    /// <summary>Einträge im gedämpften Rest (#497) zählen nicht als Treffer einer Gruppe.</summary>
    [Test]
    procedure RestDoesNotCount;
    /// <summary>Filtern lässt die Reihenfolge, Überschriften bleiben nur über verbliebenen Einträgen, die Stelle des
    /// Rests rückt mit.</summary>
    [Test]
    procedure ApplyKeepsOrderHeadersAndRest;
    /// <summary>Hat die gewählte Gruppe keinen Treffer, bleibt die Liste unverändert und die gezeigte Gruppe ist All.
    /// </summary>
    [Test]
    procedure ApplyWithoutHitsShowsAll;
  end;

  [TestFixture]
  TDpccKindFilterControllerTests = class
  private
    FView: TKindView;
    FViewRef: IDpccCompletionView;
    FProvider: TKindProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    function Context(ALevel: TDpccListLevel): TDpccContext;
    procedure Open;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Vorwärts filtert die offene Liste auf Methoden und meldet die Gruppe der Ansicht; weiter reihum bis
    /// „Alle“.</summary>
    [Test]
    procedure CycleFiltersOpenList;
    /// <summary>Rückwärts von „Alle“ auf Typen.</summary>
    [Test]
    procedure CycleBackwardStartsWithTypes;
    /// <summary>Die Vorwahl springt auf den ersten Eintrag der Gruppe, auch nach eigener Wahl mit Pfeiltasten.
    /// </summary>
    [Test]
    procedure PreselectsFirstOfGroup;
    /// <summary>Getipptes filtert weiter in der Gruppe; ohne Treffer der Gruppe alle Treffer (gezeigt „Alle“), mit
    /// Treffern wieder die Gruppe.</summary>
    [Test]
    procedure TypingFiltersWithinGroup;
    /// <summary>Stufe 2 (K5): Der Filter bleibt beim Wechsel und gilt für die neuen Einträge.</summary>
    [Test]
    procedure LevelTwoKeepsFilter;
    /// <summary>Schließen fällt auf „Alle“ zurück; die nächste Liste zeigt alles.</summary>
    [Test]
    procedure CloseFallsBackToAll;
    /// <summary>Ohne offene Liste und im Mengenmodus (#448) bewirkt die Taste nichts.</summary>
    [Test]
    procedure NoEffectWithoutListOrInSetMode;
  end;

  [TestFixture]
  TDpccKindFilterPresentationTests = class
  public
    /// <summary>Fußzeile auf Deutsch und Englisch: Gruppe, Zahl, Taste; ohne Filter wie bisher; Hinweis hat Vorrang.
    /// </summary>
    [Test]
    [TestCase('Deutsch', 'False')]
    [TestCase('Englisch', 'True')]
    procedure FooterNamesTheFilter(AEnglish: Boolean);
    /// <summary>Einstellung KindFilter: Vorgabe an, als DWORD unter ihrem Namen gespeichert und geladen.</summary>
    [Test]
    procedure KindFilterSettingDefaultOnInRegistry;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.Plugin,
  dpcc.Tests.Settings,
  dpcc.UI.Strings,
  dpcc.UI.Completion.PopupTexts;

const
  cFile = 'C:\P\uMain.pas';

function Item(const AName: string; AKind: TDpccItemKind): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Kind := AKind;
end;

/// <summary>Eine Liste mit allen vier Gruppen und einem Schlüsselwort.</summary>
function Mixed: TDpccCompletionItems;
begin
  Result := [Item('Append', TDpccItemKind.Procedure_), Item('Caption', TDpccItemKind.Property_),
    Item('FCount', TDpccItemKind.Field), Item('TList', TDpccItemKind.Class_), Item('begin', TDpccItemKind.Keyword),
    Item('Assign', TDpccItemKind.Procedure_), Item('Clear', TDpccItemKind.Procedure_)];
end;

function ListOf(const AItems: TDpccCompletionItems): TDpccKindList;
var
  mOrder: TArray<Integer>;
  mIndex: Integer;
begin
  mOrder := nil;
  for mIndex := 0 to High(AItems) do
  begin
    mOrder := mOrder + [mIndex];
  end;
  Result := TDpccKindList.Make(AItems, mOrder, -1);
end;

function GroupName(AGroup: TDpccKindGroup): string;
begin
  Result := IntToStr(Ord(AGroup));
end;

{ TKindView }

procedure TKindView.ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>; ASelected: Integer;
  const APattern: string);
begin
  Items := AItems;
  Order := AOrder;
end;

procedure TKindView.HideList;
begin
  Items := nil;
  Order := nil;
end;

procedure TKindView.ShowEmpty(const APrefix: string; ATotal: Integer);
begin
  Items := nil;
  Order := nil;
end;

function TKindView.PageSize: Integer;
begin
  Result := 9;
end;

procedure TKindView.ShowKindGroup(AGroup: TDpccKindGroup);
begin
  Group := AGroup;
  Inc(GroupCalls);
end;

function TKindView.Names: string;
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

function TKindView.NameCount: Integer;
begin
  Result := TDpccRanking.ItemCount(Order);
end;

function TKindView.OnlyGroup(AGroup: TDpccKindGroup): Boolean;
var
  mPosition, mCount: Integer;
begin
  mCount := 0;
  for mPosition := 0 to High(Order) do
  begin
    if TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      Continue;
    end;
    if TDpccKindFilter.GroupOf(Items[Order[mPosition]]) <> AGroup then
    begin
      Exit(False);
    end;
    Inc(mCount);
  end;
  Result := mCount > 0;
end;

{ TKindProvider }

procedure TKindProvider.Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
begin
  Sink := ASink;
end;

procedure TKindProvider.Cancel;
begin
end;

procedure TKindProvider.Deliver(const AItems: TDpccCompletionItems);
begin
  Sink.AddItems(AItems);
end;

procedure TKindProvider.Finish;
begin
  Sink.Complete;
end;

{ TDpccKindFilterTests }

procedure TDpccKindFilterTests.GroupsFollowTheKind;
const
  cMethods: array[0..4] of TDpccItemKind = (TDpccItemKind.Method, TDpccItemKind.Function_,
    TDpccItemKind.Procedure_, TDpccItemKind.Constructor_, TDpccItemKind.Destructor_);
  cProperties: array[0..1] of TDpccItemKind = (TDpccItemKind.Property_, TDpccItemKind.Event);
  cVariables: array[0..4] of TDpccItemKind = (TDpccItemKind.Field, TDpccItemKind.Variable,
    TDpccItemKind.Parameter, TDpccItemKind.Constant, TDpccItemKind.EnumMember);
  cTypes: array[0..4] of TDpccItemKind = (TDpccItemKind.Type_, TDpccItemKind.Class_, TDpccItemKind.Interface_,
    TDpccItemKind.Record_, TDpccItemKind.Enum);
  cNone: array[0..4] of TDpccItemKind = (TDpccItemKind.Unknown, TDpccItemKind.Unit_, TDpccItemKind.Keyword,
    TDpccItemKind.Snippet, TDpccItemKind.XmlDocTag);
var
  mKind: TDpccItemKind;
  mAttribute: TDpccCompletionItem;
begin
  for mKind in cMethods do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.Methods), Ord(TDpccKindFilter.GroupOf(Item('X', mKind))),
      'Methode ' + IntToStr(Ord(mKind)));
  end;
  for mKind in cProperties do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.Properties), Ord(TDpccKindFilter.GroupOf(Item('X', mKind))),
      'Eigenschaft ' + IntToStr(Ord(mKind)));
  end;
  for mKind in cVariables do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.Variables), Ord(TDpccKindFilter.GroupOf(Item('X', mKind))),
      'Feld ' + IntToStr(Ord(mKind)));
  end;
  for mKind in cTypes do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.Types), Ord(TDpccKindFilter.GroupOf(Item('X', mKind))),
      'Typ ' + IntToStr(Ord(mKind)));
  end;
  for mKind in cNone do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.All), Ord(TDpccKindFilter.GroupOf(Item('X', mKind))),
      'keine Gruppe ' + IntToStr(Ord(mKind)));
    Assert.IsFalse(TDpccKindFilter.InGroup(Item('X', mKind), TDpccKindGroup.Methods), 'nicht unter Methoden');
    Assert.IsTrue(TDpccKindFilter.InGroup(Item('X', mKind), TDpccKindGroup.All), 'unter Alle');
  end;
  // Attribute nach "[" (#465) zeigt die Liste als type.
  mAttribute := Item('Test', TDpccItemKind.Class_);
  mAttribute.Attribute := True;
  Assert.AreEqual(Ord(TDpccKindGroup.Types), Ord(TDpccKindFilter.GroupOf(mAttribute)), 'Attribut');
end;

procedure TDpccKindFilterTests.TemplatesAndCreatorsOnlyUnderAll;
var
  mItems: TDpccCompletionItems;
  mItem: TDpccCompletionItem;
  mIndex: Integer;
begin
  mItems := nil;
  for mIndex := 0 to 9 do
  begin
    mItems := mItems + [Item('X' + IntToStr(mIndex), TDpccItemKind.Method)];
  end;
  mItems[0].IsAction := True;
  mItems[1].Postfix := True;
  mItems[2].PlaceholderText := 'for ${1:I} := 0 to $0';
  mItems[3].CodeTemplate := 'forb';
  mItems[4].Unknown := 'Rechne';
  mItems[5].Hint := True;
  mItems[6].Pinned := True;
  mItems[7].Guard := True;
  mItems[8].Assign := True;
  mItems[9].MethodRef := 'TProc';
  for mItem in mItems do
  begin
    Assert.AreEqual(Ord(TDpccKindGroup.All), Ord(TDpccKindFilter.GroupOf(mItem)), mItem.Name + ': keine Gruppe');
    Assert.IsFalse(TDpccKindFilter.InGroup(mItem, TDpccKindGroup.Methods), mItem.Name + ': nicht unter Methoden');
    Assert.IsTrue(TDpccKindFilter.InGroup(mItem, TDpccKindGroup.All), mItem.Name + ': unter Alle');
  end;
  Assert.AreEqual(0, TDpccKindFilter.Count(ListOf(mItems), TDpccKindGroup.Methods), 'keine Methode');
  Assert.AreEqual(Ord(TDpccKindGroup.All), Ord(TDpccKindFilter.Next(ListOf(mItems), TDpccKindGroup.All, True)),
    'nichts zu filtern');
end;

procedure TDpccKindFilterTests.CyclesForward;
var
  mList: TDpccKindList;
begin
  mList := ListOf(Mixed);
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.All,
    True)), 'Alle -> Methoden');
  Assert.AreEqual(GroupName(TDpccKindGroup.Properties), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Methods, True)), 'Methoden -> Eigenschaften');
  Assert.AreEqual(GroupName(TDpccKindGroup.Variables), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Properties, True)), 'Eigenschaften -> Felder');
  Assert.AreEqual(GroupName(TDpccKindGroup.Types), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Variables,
    True)), 'Felder -> Typen');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Types,
    True)), 'Typen -> Alle');
  Assert.AreEqual(3, TDpccKindFilter.Count(mList, TDpccKindGroup.Methods), 'drei Methoden');
  Assert.AreEqual(7, TDpccKindFilter.Count(mList, TDpccKindGroup.All), 'alle samt Schlüsselwort');
end;

procedure TDpccKindFilterTests.CyclesBackward;
var
  mList: TDpccKindList;
begin
  mList := ListOf(Mixed);
  Assert.AreEqual(GroupName(TDpccKindGroup.Types), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.All,
    False)), 'Alle -> Typen');
  Assert.AreEqual(GroupName(TDpccKindGroup.Variables), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Types,
    False)), 'Typen -> Felder');
  Assert.AreEqual(GroupName(TDpccKindGroup.Properties), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Variables, False)), 'Felder -> Eigenschaften');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Properties, False)), 'Eigenschaften -> Methoden');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Methods,
    False)), 'Methoden -> Alle');
end;

procedure TDpccKindFilterTests.SkipsEmptyGroups;
var
  mList: TDpccKindList;
begin
  // Keine Eigenschaften, keine Typen.
  mList := ListOf([Item('Append', TDpccItemKind.Procedure_), Item('FCount', TDpccItemKind.Field),
    Item('begin', TDpccItemKind.Keyword)]);
  Assert.AreEqual(GroupName(TDpccKindGroup.Variables), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Methods, True)), 'vorwärts über Eigenschaften hinweg');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Variables,
    True)), 'vorwärts über Typen hinweg');
  Assert.AreEqual(GroupName(TDpccKindGroup.Variables), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.All,
    False)), 'rückwärts über Typen hinweg');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(TDpccKindFilter.Next(mList,
    TDpccKindGroup.Variables, False)), 'rückwärts über Eigenschaften hinweg');
end;

procedure TDpccKindFilterTests.WithoutGroupsStaysAll;
var
  mList: TDpccKindList;
begin
  mList := ListOf([Item('begin', TDpccItemKind.Keyword), Item('end', TDpccItemKind.Keyword)]);
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.All, True)),
    'vorwärts');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.All, False)),
    'rückwärts');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(TDpccKindList.Make(nil, nil, -1),
    TDpccKindGroup.All, True)), 'leere Liste');
end;

procedure TDpccKindFilterTests.RestDoesNotCount;
var
  mList: TDpccKindList;
begin
  // Treffer: Append; Rest (#497) ab Position 2 hinter der Überschrift: Caption.
  mList := TDpccKindList.Make([Item('Append', TDpccItemKind.Procedure_), Item('Caption', TDpccItemKind.Property_)],
    [0, TDpccRanking.cRestHeader, 1], 2);
  Assert.AreEqual(0, TDpccKindFilter.Count(mList, TDpccKindGroup.Properties), 'Rest ist kein Treffer');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Next(mList, TDpccKindGroup.Methods,
    True)), 'Eigenschaften übersprungen');
end;

procedure TDpccKindFilterTests.ApplyKeepsOrderHeadersAndRest;
var
  mItems: TDpccCompletionItems;
  mList, mResult: TDpccKindList;
  mShown: TDpccKindGroup;
begin
  // 0 Append, 1 Caption, 2 Assign, 3 Align, 4 Clear, 5 begin
  mItems := [Item('Append', TDpccItemKind.Procedure_), Item('Caption', TDpccItemKind.Property_),
    Item('Assign', TDpccItemKind.Procedure_), Item('Align', TDpccItemKind.Property_),
    Item('Clear', TDpccItemKind.Procedure_), Item('begin', TDpccItemKind.Keyword)];
  // Gruppe 1: Append Caption; Gruppe 2 (geerbt): Align; Gruppe 3: Assign; Rest: Clear begin.
  mList := TDpccKindList.Make(mItems, [TDpccRanking.cHeader, 0, 1, TDpccRanking.cHeader, 3, TDpccRanking.cHeader, 2,
    TDpccRanking.cRestHeader, 4, 5], 8);
  mResult := TDpccKindFilter.Apply(mList, TDpccKindGroup.Methods, mShown);
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(mShown), 'gezeigt');
  // Die Überschrift über Align allein entfällt; die übrigen bleiben über ihren Methoden.
  Assert.AreEqual(Integer(6), Integer(Length(mResult.Order)), 'Länge');
  Assert.AreEqual(TDpccRanking.cHeader, mResult.Order[0], 'Überschrift 1');
  Assert.AreEqual(0, mResult.Order[1], 'Append');
  Assert.AreEqual(TDpccRanking.cHeader, mResult.Order[2], 'Überschrift 3');
  Assert.AreEqual(2, mResult.Order[3], 'Assign');
  Assert.AreEqual(TDpccRanking.cRestHeader, mResult.Order[4], 'Überschrift Rest');
  Assert.AreEqual(4, mResult.Order[5], 'Clear');
  Assert.AreEqual(5, mResult.RestStart, 'Rest beginnt bei Clear');
  // Ohne Methode im Rest entfällt auch dessen Überschrift.
  mList := TDpccKindList.Make(mItems, [0, 2, TDpccRanking.cRestHeader, 1, 5], 3);
  mResult := TDpccKindFilter.Apply(mList, TDpccKindGroup.Methods, mShown);
  Assert.AreEqual(Integer(2), Integer(Length(mResult.Order)), 'nur Append und Assign');
  Assert.AreEqual(-1, mResult.RestStart, 'kein Rest');
end;

procedure TDpccKindFilterTests.ApplyWithoutHitsShowsAll;
var
  mList, mResult: TDpccKindList;
  mShown: TDpccKindGroup;
begin
  mList := ListOf([Item('Append', TDpccItemKind.Procedure_), Item('begin', TDpccItemKind.Keyword)]);
  mResult := TDpccKindFilter.Apply(mList, TDpccKindGroup.Types, mShown);
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(mShown), 'gezeigt Alle');
  Assert.AreEqual(Integer(2), Integer(Length(mResult.Order)), 'unverändert');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(TDpccKindFilter.Effective(mList, TDpccKindGroup.Types)),
    'Effective');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(TDpccKindFilter.Effective(mList,
    TDpccKindGroup.Methods)), 'Effective mit Treffer');
end;

{ TDpccKindFilterControllerTests }

procedure TDpccKindFilterControllerTests.Setup;
begin
  FView := TKindView.Create;
  FViewRef := FView;
  FProvider := TKindProvider.Create;
  FProviderRef := FProvider;
  FController := TDpccCompletionController.Create(FProviderRef, FViewRef);
end;

procedure TDpccKindFilterControllerTests.TearDown;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FProviderRef := nil;
end;

function TDpccKindFilterControllerTests.Context(ALevel: TDpccListLevel): TDpccContext;
begin
  Result := Default(TDpccContext);
  Result.FileName := cFile;
  Result.Line := 11;
  Result.Character := 9;
  Result.Kind := TDpccContextKind.MemberAccess;
  Result.Level := ALevel;
end;

procedure TDpccKindFilterControllerTests.Open;
begin
  FController.Start(Context(TDpccListLevel.Usual));
  FProvider.Deliver(Mixed);
  FProvider.Finish;
end;

procedure TDpccKindFilterControllerTests.CycleFiltersOpenList;
var
  mAll: Integer;
begin
  Open;
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'zuerst Alle');
  mAll := FView.NameCount;
  Assert.IsTrue(mAll > 3, 'mehr als die Methoden: ' + FView.Names);
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(FController.KindGroup), 'Gruppe');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(FView.Group), 'der Ansicht gemeldet');
  Assert.IsTrue(FView.OnlyGroup(TDpccKindGroup.Methods), 'nur Methoden: ' + FView.Names);
  Assert.AreEqual(3, FView.NameCount, 'drei Methoden: ' + FView.Names);
  Assert.IsTrue(FController.CycleKindGroup(True), 'Eigenschaften');
  Assert.AreEqual('Caption', FView.Names, 'Eigenschaften');
  Assert.IsTrue(FController.CycleKindGroup(True), 'Felder');
  Assert.AreEqual('FCount', FView.Names, 'Felder');
  Assert.IsTrue(FController.CycleKindGroup(True), 'Typen');
  Assert.AreEqual('TList', FView.Names, 'Typen');
  Assert.IsTrue(FController.CycleKindGroup(True), 'Alle');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FView.Group), 'Alle gemeldet');
  Assert.AreEqual(mAll, FView.NameCount, 'wieder alle: ' + FView.Names);
end;

procedure TDpccKindFilterControllerTests.CycleBackwardStartsWithTypes;
begin
  Open;
  Assert.IsTrue(FController.CycleKindGroup(False), 'rückwärts');
  Assert.AreEqual(GroupName(TDpccKindGroup.Types), GroupName(FController.KindGroup), 'Typen');
  Assert.AreEqual('TList', FView.Names, 'nur der Typ');
  Assert.IsTrue(FController.CycleKindGroup(False), 'weiter rückwärts');
  Assert.AreEqual(GroupName(TDpccKindGroup.Variables), GroupName(FController.KindGroup), 'Felder');
end;

procedure TDpccKindFilterControllerTests.PreselectsFirstOfGroup;
var
  mFirst: Integer;
begin
  Open;
  // Eigene Wahl weiter unten in der ganzen Liste.
  FController.HandleKey(TDpccNavigationKey.Last);
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  mFirst := 0;
  while TDpccRanking.IsHeader(FView.Order[mFirst]) do
  begin
    Inc(mFirst);
  end;
  Assert.AreEqual(mFirst, FController.Selected, 'erster Eintrag der Gruppe vorgewählt');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods),
    GroupName(TDpccKindFilter.GroupOf(FView.Items[FView.Order[FController.Selected]])), 'eine Methode');
end;

procedure TDpccKindFilterControllerTests.TypingFiltersWithinGroup;
begin
  Open;
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  FController.UpdatePrefix('Cl');
  Assert.IsTrue(FView.OnlyGroup(TDpccKindGroup.Methods), 'nur Methoden: ' + FView.Names);
  Assert.IsTrue(Pos('Clear', FView.Names) > 0, 'Clear passt: ' + FView.Names);
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(FController.KindGroup), 'Gruppe bleibt');
  // Keine Methode passt zu "Capt": alle Treffer, gezeigt „Alle“.
  FController.UpdatePrefix('Capt');
  Assert.IsTrue(Pos('Caption', FView.Names) > 0, 'Caption gezeigt: ' + FView.Names);
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'gezeigt Alle');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FView.Group), 'Ansicht ohne Filterzeile');
  // Rücktaste: Die Gruppe hat wieder Treffer und gilt wieder.
  FController.UpdatePrefix('Cl');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(FController.KindGroup), 'Wahl gilt wieder');
  Assert.IsTrue(FView.OnlyGroup(TDpccKindGroup.Methods), 'wieder nur Methoden: ' + FView.Names);
end;

procedure TDpccKindFilterControllerTests.LevelTwoKeepsFilter;
var
  mSecret: TDpccCompletionItem;
begin
  Open;
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  FController.ChangeLevel(Context(TDpccListLevel.More));
  mSecret := Item('Secret', TDpccItemKind.Procedure_);
  mSecret.Hidden := True;
  mSecret.Visibility := TDpccVisibility.Private_;
  FProvider.Deliver(Mixed + [mSecret, Item('FHidden', TDpccItemKind.Field)]);
  FProvider.Finish;
  Assert.AreEqual(Ord(TDpccListLevel.More), Ord(FController.Level), 'Stufe 2');
  Assert.AreEqual(GroupName(TDpccKindGroup.Methods), GroupName(FController.KindGroup), 'Filter bleibt');
  Assert.IsTrue(FView.OnlyGroup(TDpccKindGroup.Methods), 'nur Methoden: ' + FView.Names);
  Assert.IsTrue(Pos('Secret', FView.Names) > 0, 'neue Methode der Stufe 2: ' + FView.Names);
end;

procedure TDpccKindFilterControllerTests.CloseFallsBackToAll;
var
  mAll: Integer;
begin
  Open;
  mAll := FView.NameCount;
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  FController.Close;
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'nach Close');
  Open;
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'neue Liste');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FView.Group), 'Ansicht ohne Filter');
  Assert.AreEqual(mAll, FView.NameCount, 'wieder alle: ' + FView.Names);
  // Auch eine neue Liste ohne Close dazwischen (Start) beginnt mit „Alle“.
  Assert.IsTrue(FController.CycleKindGroup(True), 'Methoden');
  Open;
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'nach Start');
end;

procedure TDpccKindFilterControllerTests.NoEffectWithoutListOrInSetMode;
var
  mValues: TDpccCompletionItems;
begin
  Assert.IsFalse(FController.CycleKindGroup(True), 'ohne Liste');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'ohne Liste Alle');
  // Mengenmodus (#448): Werte einer Aufzählung mit Kontrollkästchen.
  mValues := [Item('akLeft', TDpccItemKind.EnumMember), Item('akTop', TDpccItemKind.EnumMember)];
  mValues[0].SetOf := 'TAnchorKind';
  mValues[1].SetOf := 'TAnchorKind';
  FController.Start(Context(TDpccListLevel.Usual));
  FProvider.Deliver(mValues);
  FProvider.Finish;
  Assert.IsFalse(FController.CycleKindGroup(True), 'Mengenmodus');
  Assert.AreEqual(GroupName(TDpccKindGroup.All), GroupName(FController.KindGroup), 'Mengenmodus Alle');
end;

{ TDpccKindFilterPresentationTests }

procedure TDpccKindFilterPresentationTests.FooterNamesTheFilter(AEnglish: Boolean);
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
    mList.Items := [Item('Append', TDpccItemKind.Procedure_), Item('Assign', TDpccItemKind.Procedure_),
      Item('Clear', TDpccItemKind.Procedure_)];
    mList.Order := [0, 1, 2];
    mList.RestFrom := -1;
    // Ohne Filter: die üblichen Tasten, keine Filterzeile.
    Assert.AreEqual('', TDpccCompletionTexts.KindFilterText(mList), 'ohne Filter');
    if AEnglish then
    begin
      Assert.AreEqual('Enter to accept · Esc to close', TDpccCompletionTexts.Footer(mList).Left, 'ohne Filter');
    end
    else
    begin
      Assert.AreEqual('Enter übernehmen · Esc schließen', TDpccCompletionTexts.Footer(mList).Left, 'ohne Filter');
    end;
    mList.KindGroup := TDpccKindGroup.Methods;
    if AEnglish then
    begin
      Assert.AreEqual('Methods (3) · Ctrl+→ next', TDpccCompletionTexts.Footer(mList).Left, 'Methoden');
    end
    else
    begin
      Assert.AreEqual('Methoden (3) · Strg+→ weiter', TDpccCompletionTexts.Footer(mList).Left, 'Methoden');
    end;
    // Überschriften zählen nicht mit.
    mList.Order := [TDpccRanking.cHeader, 0, 1];
    mList.KindGroup := TDpccKindGroup.Variables;
    if AEnglish then
    begin
      Assert.AreEqual('Fields, variables, constants (2) · Ctrl+→ next', TDpccCompletionTexts.Footer(mList).Left,
        'Felder');
    end
    else
    begin
      Assert.AreEqual('Felder, Variablen, Konstanten (2) · Strg+→ weiter', TDpccCompletionTexts.Footer(mList).Left,
        'Felder');
    end;
    // Ein Hinweis der Fußzeile (Favoriten) hat Vorrang.
    mList.Notice := 'Hinweis';
    Assert.AreEqual('Hinweis', TDpccCompletionTexts.Footer(mList).Left, 'Hinweis');
  finally
    TDpccStrings.Language := Low(TDpccLanguage);
  end;
end;

procedure TDpccKindFilterPresentationTests.KindFilterSettingDefaultOnInRegistry;
var
  mRegistry: IDpccMemorySettingsStore;
  mSettings, mLoaded: TDpccPluginSettings;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsTrue(mSettings.KindFilter, 'Vorgabe an');
  mSettings.KindFilter := False;
  mRegistry := TDpccMemorySettingsStore.Create;
  mSettings.Save(mRegistry);
  Assert.IsTrue(mRegistry.HasInteger(TDpccPluginSettings.cKindFilterName), 'DWORD');
  Assert.AreEqual('0', mRegistry.Text(TDpccPluginSettings.cKindFilterName), 'aus gespeichert');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mRegistry);
  Assert.IsFalse(mLoaded.KindFilter, 'geladen aus');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccKindFilterTests);
  TDUnitX.RegisterTestFixture(TDpccKindFilterControllerTests);
  TDUnitX.RegisterTestFixture(TDpccKindFilterPresentationTests);

end.
