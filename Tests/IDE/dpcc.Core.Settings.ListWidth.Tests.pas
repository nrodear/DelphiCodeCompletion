unit dpcc.Core.Settings.ListWidth.Tests;

// Eine Untergrenze für die Breite der Liste (r6): Einstellung (TDpccPluginSettings) und Popup (TDpccPopupWidth)
// teilen dieselben Grenzen 240 bis 720. Normalize (auch am Ende von Load) hebt eine kleinere gespeicherte Breite auf
// 240, kürzt eine größere auf 720 und lässt 0 (automatisch) stehen; Ziehen am rechten Rand endet ebenfalls bei 240.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccListWidthTests = class
  public
    /// <summary>Einstellung und Popup nennen dieselben Grenzen: 240 und 720.</summary>
    [Test]
    procedure OneLowerBound;
    /// <summary>Gespeicherte Breite unter 240 (auch negativ) wird 240.</summary>
    [Test]
    procedure NormalizeRaisesSmallWidth;
    /// <summary>Grenze: 240 bis 720 bleibt, auch 250 und 279 (unter der früheren Untergrenze des Popups).</summary>
    [Test]
    procedure NormalizeKeepsRange;
    /// <summary>Über 720 wird 720.</summary>
    [Test]
    procedure NormalizeLimitsLargeWidth;
    /// <summary>Grenze: 0 heißt automatisch und bleibt 0.</summary>
    [Test]
    procedure ZeroStaysAutomatic;
    /// <summary>Ziehen (Fit mit den Grenzen des Popups) endet bei 240 und lässt 250 stehen.</summary>
    [Test]
    procedure DragStopsAtSameBound;
  end;

implementation

uses
  dpcc.Core.Completion.Width,
  dpcc.Core.Settings.Plugin;

/// <summary>ListWidth nach Normalize, ausgehend von den Vorgaben.</summary>
function Normalized(AWidth: Integer): Integer;
var
  mSettings: TDpccPluginSettings;
begin
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.ListWidth := AWidth;
  mSettings.Normalize;
  Result := mSettings.ListWidth;
end;

{ TDpccListWidthTests }

procedure TDpccListWidthTests.OneLowerBound;
var
  mSettingsMin, mSettingsMax, mPopupMin, mPopupMax: Integer;
begin
  // Über Variablen: Der Vergleich der Konstanten selbst ergibt W1022.
  mSettingsMin := TDpccPluginSettings.cMinListWidth;
  mSettingsMax := TDpccPluginSettings.cMaxListWidth;
  mPopupMin := TDpccPopupWidth.cMinListWidth;
  mPopupMax := TDpccPopupWidth.cMaxListWidth;
  Assert.AreEqual(240, mSettingsMin, 'Untergrenze der Einstellung');
  Assert.AreEqual(mPopupMin, mSettingsMin, 'eine Untergrenze');
  Assert.AreEqual(720, mSettingsMax, 'Obergrenze der Einstellung');
  Assert.AreEqual(mPopupMax, mSettingsMax, 'eine Obergrenze');
end;

procedure TDpccListWidthTests.NormalizeRaisesSmallWidth;
begin
  Assert.AreEqual(240, Normalized(100), '100');
  Assert.AreEqual(240, Normalized(239), '239');
  Assert.AreEqual(240, Normalized(-5), '-5');
end;

procedure TDpccListWidthTests.NormalizeKeepsRange;
begin
  Assert.AreEqual(240, Normalized(240), '240');
  Assert.AreEqual(250, Normalized(250), '250');
  Assert.AreEqual(279, Normalized(279), '279');
  Assert.AreEqual(400, Normalized(400), '400');
  Assert.AreEqual(720, Normalized(720), '720');
end;

procedure TDpccListWidthTests.NormalizeLimitsLargeWidth;
begin
  Assert.AreEqual(720, Normalized(721), '721');
  Assert.AreEqual(720, Normalized(5000), '5000');
end;

procedure TDpccListWidthTests.ZeroStaysAutomatic;
begin
  Assert.AreEqual(0, Normalized(0));
end;

procedure TDpccListWidthTests.DragStopsAtSameBound;
begin
  Assert.AreEqual(240, TDpccPopupWidth.Fit(100, TDpccPopupWidth.cMinListWidth, TDpccPopupWidth.cMaxListWidth),
    'zu schmal gezogen');
  Assert.AreEqual(250, TDpccPopupWidth.Fit(250, TDpccPopupWidth.cMinListWidth, TDpccPopupWidth.cMaxListWidth),
    '250 bleibt');
  Assert.AreEqual(720, TDpccPopupWidth.Fit(900, TDpccPopupWidth.cMinListWidth, TDpccPopupWidth.cMaxListWidth),
    'zu breit gezogen');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccListWidthTests);

end.
