unit dpcc.Core.Completion.RecordConsts.Tests;

// Felder in Record-Konstanten auf der Ebene des Plugins, ohne IDE: was die Liste zeigt und vorwählt (Antwort des
// Servers → TDpccServerCompletionProvider.ItemsFromLsp → TDpccCompletionController mit den festen Einstellungen des
// Plugins) und was Übernehmen einsetzt (Einfügetext des Eintrags, sonst sein Name, durch
// TDpccCompletionMatcher.CommitText – dieselben zwei Schritte wie beim Einsetzen im Editor).
// Quelltexte: dpcc.Common.Lsp.Completion.RecordConsts.Fixture. Die Antwort des Servers selbst prüft
// dpcc.Common.Lsp.Completion.RecordConsts.Tests.
// Nicht hier prüfbar, weil es den Editor der IDE braucht: der Tastendruck, das Einsetzen in den Text und das Fenster
// der Liste.

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Common.Lsp.Completion.RecordConsts.Fixture;

type
  /// <summary>Merkt sich, was die Liste zuletzt gezeigt hat.</summary>
  TRecordConstView = class(TInterfacedObject, IDpccCompletionView)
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
    /// <summary>Zahl der Einträge ohne Überschriften.</summary>
    function Count: Integer;
    /// <summary>Name des vorgewählten Eintrags; '' ohne.</summary>
    function SelectedName: string;
  end;

  /// <summary>Liefert sofort feste Einträge.</summary>
  TRecordConstProvider = class(TInterfacedObject, IDpccCompletionProvider)
  public
    Items: TDpccCompletionItems;
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    procedure Cancel;
  end;

  [TestFixture]
  TDpccRecordConstTests = class
  private
    FServer: TRecordConstServer;
    FView: TRecordConstView;
    FViewRef: IDpccCompletionView;
    FProvider: TRecordConstProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    /// <summary>Liste an der Stelle von "|" in ATyped öffnen wie mit Strg+Leertaste.</summary>
    procedure Open(const ATyped: string);
    procedure CloseList;
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt; das getippte
    /// Wort, wenn nichts vorgewählt ist.</summary>
    function AcceptedText(const ATyped: string): string;
    /// <summary>Die Liste in einer Zeile: gezeigt oder leer, Vorwahl, die ersten Einträge.</summary>
    function State: string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Hinter "(" zeigt die Liste nur die Felder des Record-Typs in Deklarationsfolge, das erste
    /// vorgewählt; hinter ";" nur die noch nicht belegten.</summary>
    [Test]
    procedure FieldPlaceShowsTheMissingFieldsInDeclarationOrder;
    /// <summary>Getippte Buchstaben filtern die Felder; die Vorwahl folgt.</summary>
    [Test]
    procedure TypedLettersFilterTheFields;
    /// <summary>Übernehmen setzt "Feld: " ein, auch nach klein getipptem Anfang; vor einem ":" nur den Namen.
    /// </summary>
    [Test]
    procedure AcceptingInsertsNameColonSpace;
    /// <summary>Sind alle Felder belegt, zeigt das Plugin keine Liste.</summary>
    [Test]
    procedure AllFieldsAssignedShowsNoList;
    /// <summary>Verschachtelt (Record im Record, Array von Records) die Felder des Typs der innersten Klammer.
    /// </summary>
    [Test]
    procedure NestedParensShowTheInnermostType;
    /// <summary>Hinter "Feld:" stehen die Werte des Feldtyps vorn und der erste ist vorgewählt: die Werte der
    /// Aufzählung, bei Boolean False und True.</summary>
    [Test]
    procedure ValuePlaceLeadsWithTheValuesOfTheFieldType;
    /// <summary>Eine gewöhnliche Klammer zeigt weiter die allgemeine Liste.</summary>
    [Test]
    procedure OrdinaryParenKeepsTheGeneralList;
    /// <summary>Die Code-Vorlagen der IDE bleiben aus der Klammer heraus: Hinter ";" beginnt dort keine
    /// Deklaration. Vor und hinter der Konstanten bleibt die Stelle für Vorlagen, wie sie war.</summary>
    [Test]
    procedure TemplatesStayOutOfTheRecordConstant;
    /// <summary>Gibt zu den Beispielen der Aufgabe aus, was der Server antwortet und was die Liste des Plugins zeigt
    /// (Zeilen "[recordConst]" in der Ausgabe); prüft nur, dass jede Anfrage beantwortet wird.</summary>
    [Test]
    procedure ProtocolOfTheExamples;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Common.Configuration.Contract,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Completion.Templates,
  dpcc.Core.Settings.CompletionView,
  dpcc.Core.Settings.Plugin;

const
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

{ TRecordConstView }

procedure TRecordConstView.ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  ASelected: Integer; const APattern: string);
begin
  Shown := True;
  Empty := False;
  Items := AItems;
  Order := AOrder;
  Selected := ASelected;
end;

procedure TRecordConstView.HideList;
begin
  Shown := False;
  Empty := False;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

procedure TRecordConstView.ShowEmpty(const APrefix: string; ATotal: Integer);
begin
  Shown := False;
  Empty := True;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

function TRecordConstView.PageSize: Integer;
begin
  Result := 9;
end;

function TRecordConstView.Names(ACount: Integer): string;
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

function TRecordConstView.Count: Integer;
var
  mPosition: Integer;
begin
  Result := 0;
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      Inc(Result);
    end;
  end;
end;

function TRecordConstView.SelectedName: string;
begin
  Result := '';
  if Shown and (Selected >= 0) and (Selected <= High(Order)) and not TDpccRanking.IsHeader(Order[Selected]) then
  begin
    Result := Items[Order[Selected]].Name;
  end;
end;

{ TRecordConstProvider }

procedure TRecordConstProvider.Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
begin
  if Length(Items) > 0 then
  begin
    ASink.AddItems(Items);
  end;
  ASink.Complete;
end;

procedure TRecordConstProvider.Cancel;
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

{ TDpccRecordConstTests }

procedure TDpccRecordConstTests.WarmUpFirstUse;
begin
  Setup;
  try
    Open(cTypedOrigin);
    State;
    AcceptedText(cTypedOrigin);
    Open(cTypedShape + 'Color: ');
    State;
    Open(cTypedShape + 'Visible: t');
    AcceptedText(cTypedShape + 'Visible: t');
    Open(cTypedShape + 'Weight: ');
  finally
    TearDown;
  end;
end;

procedure TDpccRecordConstTests.Setup;
begin
  FServer := TRecordConstServer.Create;
  FController := nil;
end;

procedure TDpccRecordConstTests.TearDown;
begin
  CloseList;
  FreeAndNil(FServer);
end;

procedure TDpccRecordConstTests.CloseList;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FView := nil;
  FProviderRef := nil;
  FProvider := nil;
end;

procedure TDpccRecordConstTests.Open(const ATyped: string);
var
  mAnswer: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
begin
  CloseList;
  FProvider := TRecordConstProvider.Create;
  FProviderRef := FProvider;
  mAnswer := FServer.Answer(ATyped);
  try
    FProvider.Items := TDpccServerCompletionProvider.ItemsFromLsp(mAnswer);
  finally
    mAnswer.Free;
  end;
  FView := TRecordConstView.Create;
  FViewRef := FView;
  FView.Selected := -1;
  FController := TDpccCompletionController.Create(FProviderRef, FViewRef);
  // Wie das Plugin die Liste einstellt: feste Einstellungen und der Listenmodus nach der Installation; keine
  // gelernte Gewichtung, keine Favoriten.
  FController.GroupInherited := TDpccFixedSettings.cGroupInherited;
  FController.ListMode := TDpccListModes.ModeOf(TDpccPluginSettings.Defaults.CompletionListMode);
  FController.ListScope := TDpccListModes.ScopeOf(TDpccFixedSettings.cCompletionListScope);
  mContext := Default(TDpccContext);
  mContext.FileName := cShapesFile;
  TRecordConstServer.CursorOf(ATyped, mContext.Line, mContext.Character);
  mContext.Prefix := WordBefore(TRecordConstServer.LineOf(ATyped));
  mContext.Kind := TDpccContextKind.Identifier;
  FController.Start(mContext);
  mController := FController;
  Assert.IsTrue(WaitFor(
    function: Boolean
    begin
      Result := not mController.Loading;
    end), 'Abfrage abgeschlossen');
end;

function TDpccRecordConstTests.AcceptedText(const ATyped: string): string;
var
  mItem: TDpccCompletionItem;
  mWord, mText: string;
begin
  mWord := WordBefore(TRecordConstServer.LineOf(ATyped));
  Result := mWord;
  if (FController <> nil) and FController.SelectedItem(mItem) then
  begin
    // Wie beim Einsetzen im Editor: der Einfügetext des Eintrags, sonst sein Name, in der Schreibweise des Eintrags.
    mText := mItem.InsertText;
    if mText = '' then
    begin
      mText := mItem.Name;
    end;
    Result := TDpccCompletionMatcher.CommitText(mWord, mText, TDpccFixedSettings.cFixCase);
  end;
end;

function TDpccRecordConstTests.State: string;
begin
  if FView = nil then
  begin
    Exit('keine Liste');
  end;
  if not FView.Shown then
  begin
    Exit('leer');
  end;
  Result := Format('Anzahl %d, Vorwahl "%s": %s', [FView.Count, FView.SelectedName, FView.Names(cShown)]);
end;

procedure TDpccRecordConstTests.FieldPlaceShowsTheMissingFieldsInDeclarationOrder;
begin
  Open(cTypedOrigin);
  Assert.IsTrue(FView.Shown, State);
  Assert.AreEqual('X Y', FView.Names(cShown));
  Assert.AreEqual(2, FView.Count);
  Assert.AreEqual('X', FView.SelectedName);
  Open(cTypedShape);
  Assert.AreEqual('Pos Size Color Border Sides Visible Name Weight', FView.Names(cShown));
  Assert.AreEqual(8, FView.Count, 'nur die Felder');
  Assert.AreEqual('Pos', FView.SelectedName);
  Open(cTypedOrigin + 'X: 1; ');
  Assert.AreEqual('Y', FView.Names(cShown));
  Assert.AreEqual('Y', FView.SelectedName);
  Open(cTypedShape + 'Color: clRed; Pos: (X: 1; Y: 2); ');
  Assert.AreEqual('Size Border Sides Visible Name Weight', FView.Names(cShown), 'Deklarationsfolge');
end;

procedure TDpccRecordConstTests.TypedLettersFilterTheFields;
begin
  Open(cTypedOrigin + 'X: 1; Y');
  Assert.AreEqual('Y', FView.Names(cShown));
  Assert.AreEqual('Y', FView.SelectedName);
  Open(cTypedShape + 'We');
  Assert.AreEqual('Weight', FView.Names(cShown));
  Open(cTypedShape + 'Si');
  Assert.AreEqual('Size', FView.SelectedName, State);
  Assert.IsTrue(Pos('Sides', FView.Names(cShown)) > 0, State);
  Assert.IsFalse(Pos('Weight', FView.Names(cShown)) > 0, State);
end;

procedure TDpccRecordConstTests.AcceptingInsertsNameColonSpace;
begin
  Open(cTypedOrigin);
  Assert.AreEqual('X: ', AcceptedText(cTypedOrigin));
  Open(cTypedOrigin + 'X: 1; y');
  Assert.AreEqual('Y: ', AcceptedText(cTypedOrigin + 'X: 1; y'), 'Schreibweise der Deklaration');
  Open(cTypedShape + 'vis');
  Assert.AreEqual('Visible: ', AcceptedText(cTypedShape + 'vis'));
  // Vor einem ":" nur der Name.
  Open(cTypedOrigin + 'x|: 1; Y: 2);');
  Assert.AreEqual('X', FView.Names(cShown));
  Assert.AreEqual('X', AcceptedText(cTypedOrigin + 'x|: 1; Y: 2);'));
end;

procedure TDpccRecordConstTests.AllFieldsAssignedShowsNoList;
begin
  Open(cTypedOrigin + 'X: 1; Y: 2; ');
  Assert.IsFalse(FView.Shown, State);
  Assert.AreEqual('', AcceptedText(cTypedOrigin + 'X: 1; Y: 2; '), 'nichts zu übernehmen');
end;

procedure TDpccRecordConstTests.NestedParensShowTheInnermostType;
begin
  Open(cTypedShape + 'Pos: (X: 1; ');
  Assert.AreEqual('Y', FView.Names(cShown));
  Assert.AreEqual('Y: ', AcceptedText(cTypedShape + 'Pos: (X: 1; '));
  Open(cTypedShape + 'Pos: (X: 1; Y: 2); Size: (');
  Assert.AreEqual('Width Height', FView.Names(cShown));
  Open(cTypedCorners + '(X: 1; Y: 2), (');
  Assert.AreEqual('X Y', FView.Names(cShown));
  Assert.AreEqual('X', FView.SelectedName);
end;

procedure TDpccRecordConstTests.ValuePlaceLeadsWithTheValuesOfTheFieldType;
begin
  Open(cTypedShape + 'Color: ');
  Assert.AreEqual('clRed clGreen clBlue', FView.Names(3), State);
  Assert.AreEqual('clRed', FView.SelectedName);
  Assert.AreEqual('clRed', AcceptedText(cTypedShape + 'Color: '));
  Open(cTypedShape + 'Color: clRed; Border: bdS');
  Assert.AreEqual('bdSingle', FView.SelectedName, State);
  Open(cTypedShape + 'Visible: ');
  Assert.AreEqual('False True', FView.Names(2), State);
  Assert.AreEqual('False', FView.SelectedName);
  Open(cTypedShape + 'Visible: t');
  Assert.AreEqual('True', FView.SelectedName, State);
  Assert.AreEqual('True', AcceptedText(cTypedShape + 'Visible: t'));
  // Integer-Feld: nicht mehr nur Typen; ein Eintrag mit passendem Typ ist vorgewählt.
  Open(cTypedShape + 'Weight: ');
  Assert.AreEqual('ShapeCount', FView.SelectedName, State);
end;

procedure TDpccRecordConstTests.OrdinaryParenKeepsTheGeneralList;
const
  cTyped = 'const' + cBreak + '  Limit: Integer = (';
begin
  Open(cTyped);
  Assert.IsTrue(FView.Shown, State);
  Assert.IsTrue(FView.Count > 8, State);
  Assert.IsTrue(Pos('TShape', FView.Names(MaxInt)) > 0, State);
  Assert.IsTrue(Pos('ShapeCount', FView.Names(MaxInt)) > 0, State);
end;

procedure TDpccRecordConstTests.TemplatesStayOutOfTheRecordConstant;

  function PlaceOf(const ATyped: string): Integer;
  var
    mLine, mCharacter: Integer;
  begin
    TRecordConstServer.CursorOf(ATyped, mLine, mCharacter);
    Result := Ord(TDpccCodeTemplates.PlaceAt(TRecordConstServer.TextOf(ATyped), mLine, mCharacter));
  end;

begin
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), PlaceOf(cTypedOrigin + 'X: 1; p'), 'hinter ";" in der Klammer');
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), PlaceOf(cTypedShape + 'Pos: (X: 1; p'), 'innere Klammer');
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), PlaceOf(cTypedOrigin + 'p'), 'hinter "("');
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), PlaceOf(cTypedOrigin + 'X: p'), 'hinter "Feld:"');
  // Vor und hinter der Konstanten beginnt weiter eine Deklaration.
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), PlaceOf('const' + cBreak + '  p'), 'hinter const');
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), PlaceOf(cTypedOrigin + 'X: 1; Y: 2);' + cBreak + '  p'),
    'hinter der Konstanten');
end;

procedure TDpccRecordConstTests.ProtocolOfTheExamples;
const
  cExamples: array[0..9] of string = (
    cTypedOrigin,
    cTypedOrigin + 'X: 1; ',
    cTypedOrigin + 'X: 1; Y',
    cTypedOrigin + 'X: ',
    cTypedShape + 'Color: ',
    cTypedShape + 'Visible: ',
    cTypedShape + 'Visible: t',
    cTypedShape + 'Pos: (X: 1; ',
    cTypedCorners + '(X: 1; Y: 2), (',
    cTypedShape + 'Pos: (X: 1; Y: 2); Size: (Width: 3; Height: 4); Color: clRed; Border: bdNone; ' +
      'Sides: []; Visible: True; Name: ''a''; Weight: 5; ');
var
  mExample, mShort: string;
  mAnswer: TJSONObject;
begin
  for mExample in cExamples do
  begin
    mShort := Copy(mExample, Pos(cBreak, mExample) + Length(cBreak), MaxInt).TrimLeft;
    mAnswer := FServer.Answer(mExample);
    try
      Assert.IsNotNull(mAnswer.GetValue('items'), mShort);
      if IsConsole then
      begin
        System.Writeln('[recordConst] ' + mShort + '|');
        System.Writeln('[recordConst]   Server: ' + RecordConstHead(mAnswer, cShown));
      end;
    finally
      mAnswer.Free;
    end;
    Open(mExample);
    if IsConsole then
    begin
      System.Writeln('[recordConst]   Plugin: ' + State);
      System.Writeln('[recordConst]   Einsetzen: [' + AcceptedText(mExample) + ']');
    end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccRecordConstTests);

end.
