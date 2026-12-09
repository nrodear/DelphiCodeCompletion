unit dpcc.Core.Completion.FieldKind.Tests;

// Rangfolge des Plugins für die As…-Eigenschaft zur Feldart hinter FieldByName('Preis'). (Server data.fieldKind,
// TDpccCompletionItem.FieldKind): vorn in ihrer Gruppe, mit Präfix vor gleich guten Treffern; die Gruppe des
// erwarteten Typs bleibt davor. Dazu das Lesen von data.fieldKind aus der Antwort des Servers.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccFieldKindRankingTests = class
  public
    /// <summary>Ohne erwarteten Typ und ohne Präfix: die Eigenschaft zuerst.</summary>
    [Test]
    procedure AccessorLeadsWithoutPattern;
    /// <summary>Mit Präfix: vor gleich guten Treffern, nicht vor besseren.</summary>
    [Test]
    procedure AccessorLeadsEqualMatches;
    /// <summary>Mit erwartetem Typ: die passenden zuerst, die Eigenschaft vorn in der Gruppe dahinter.</summary>
    [Test]
    procedure ExpectedTypeGroupStaysFirst;
    /// <summary>Gruppierte Liste (geerbte Mitglieder mit Überschriften): vorn in ihrer Gruppe.</summary>
    [Test]
    procedure AccessorLeadsInGroupedList;
    /// <summary>Der Anbieter des Servers liest data.fieldKind.</summary>
    [Test]
    procedure ServerProviderReadsFieldKind;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Providers.Server;

function Prop(const AName: string; ARank: Integer): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Kind := TDpccItemKind.Property_;
  Result.DeclaringClass := 'TField';
  Result.Rank := ARank;
end;

function Names(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex in AOrder do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    if TDpccRanking.IsHeader(mIndex) then
    begin
      Result := Result + '#';
    end
    else
    begin
      Result := Result + AItems[mIndex].Name;
    end;
  end;
end;

function FieldItems: TDpccCompletionItems;
begin
  Result := [Prop('AsBoolean', 0), Prop('AsCurrency', 1), Prop('AsFloat', 2), Prop('AsInteger', 3)];
  Result[1].FieldKind := 'TCurrencyField';
end;

function OrderOf(const AItems: TDpccCompletionItems; const APattern: string): string;
begin
  Result := Names(AItems, TDpccRanking.Order(AItems, APattern, TDpccRankOptions.Defaults));
end;

procedure TDpccFieldKindRankingTests.AccessorLeadsWithoutPattern;
var
  mItems: TDpccCompletionItems;
begin
  mItems := FieldItems;
  Assert.IsTrue(OrderOf(mItems, '').StartsWith('AsCurrency,'), OrderOf(mItems, ''));
  // Gegenprobe ohne Marke: Reihenfolge des Servers.
  mItems[1].FieldKind := '';
  Assert.IsTrue(OrderOf(mItems, '').StartsWith('AsBoolean,'), OrderOf(mItems, ''));
end;

procedure TDpccFieldKindRankingTests.AccessorLeadsEqualMatches;
var
  mItems: TDpccCompletionItems;
begin
  mItems := FieldItems;
  Assert.IsTrue(OrderOf(mItems, 'As').StartsWith('AsCurrency,'), OrderOf(mItems, 'As'));
  // Ein genauer Treffer bleibt vorn.
  Assert.IsTrue(OrderOf(mItems, 'AsFloat').StartsWith('AsFloat'), OrderOf(mItems, 'AsFloat'));
end;

procedure TDpccFieldKindRankingTests.ExpectedTypeGroupStaysFirst;
var
  mItems: TDpccCompletionItems;
  mIndex: Integer;
begin
  mItems := FieldItems;
  for mIndex := 0 to High(mItems) do
  begin
    mItems[mIndex].ExpectedType := 'Integer';
  end;
  mItems[3].Fits := True;
  Assert.AreEqual('#,AsInteger,#,AsCurrency,AsBoolean,AsFloat', OrderOf(mItems, ''));
  Assert.AreEqual('#,AsInteger,#,AsCurrency,AsBoolean,AsFloat', OrderOf(mItems, 'As'));
end;

procedure TDpccFieldKindRankingTests.AccessorLeadsInGroupedList;
var
  mItems: TDpccCompletionItems;
  mOptions: TDpccRankOptions;
  mOrder: string;
begin
  mItems := FieldItems + [Prop('ClassName', 4)];
  mItems[4].DeclaringClass := 'TObject';
  mItems[4].Depth := 1;
  mOptions := TDpccRankOptions.Defaults;
  mOptions.GroupInherited := True;
  mOrder := Names(mItems, TDpccRanking.Order(mItems, '', mOptions));
  Assert.IsTrue(mOrder.StartsWith('AsCurrency,'), mOrder);
  Assert.IsTrue(mOrder.EndsWith('ClassName'), mOrder);
end;

procedure TDpccFieldKindRankingTests.ServerProviderReadsFieldKind;
var
  mJson: TJSONObject;
  mItem: TDpccCompletionItem;
begin
  mJson := TJSONObject.ParseJSONValue(
    '{"label":"AsCurrency","kind":10,"detail":"Feld Preis: TCurrencyField","preselect":true,' +
    '"data":{"fieldKind":"TCurrencyField"}}') as TJSONObject;
  try
    mItem := TDpccServerCompletionProvider.ItemFromLsp(mJson, 0);
    Assert.AreEqual('TCurrencyField', mItem.FieldKind);
    Assert.IsTrue(mItem.Preselect);
    Assert.AreEqual('Feld Preis: TCurrencyField', mItem.Signature);
  finally
    mJson.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccFieldKindRankingTests);

end.
