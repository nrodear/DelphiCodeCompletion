unit dpcc.Core.Settings.ProviderSync.Tests;

// Tests für den Abgleich der beiden Stellen in Tools › Optionen (dpcc.Core.Settings.ProviderSync): Zuordnung
// Betriebsart ↔ Anbieter in beiden Richtungen, „zuletzt geändert gilt“, erster Blick auf das Feld, gesperrtes Setzen
// (Delphi 12 ohne Projekt) und Abbrechen (der Stand lebt nur mit dem Dialog).
// Seit dem 04.12.2026 gehört zur Betriebsart Server derselbe Anbieter wie zu Plugin (Delphi 13: dpcc, Delphi 12:
// DelphiLSP bleibt): Ein Wechsel zwischen Plugin und Server setzt am Feld der IDE nichts.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccProviderSyncTests = class
  public
    /// <summary>Stelle 2 → 1: Plugin und Server → dpcc (auch aus einem anderen Anbieter), Aus → aus dpcc der
    /// gemerkte Anbieter bzw. DelphiLSP, sonst bleibt der Anbieter.</summary>
    [Test]
    procedure ProviderForEachMode;
    /// <summary>Stelle 1 → 2: dpcc → Plugin (eine gewählte Betriebsart Server bleibt Server); DelphiLSP und jeder
    /// andere Anbieter → Aus (unter Delphi 13 auch aus Server).</summary>
    [Test]
    procedure ModeForEachProvider;
    /// <summary>Übereinstimmung beider Stellen.</summary>
    [Test]
    procedure MatchesBothPlaces;
    /// <summary>Seite ändert: Plugin → Server setzt nichts (der Anbieter bleibt dpcc); Aus setzt den gemerkten
    /// Anbieter, nach dem Setzen ist nichts mehr offen, und das gesetzte Feld zählt nicht als Wahl an Stelle 1.
    /// </summary>
    [Test]
    procedure PageChangeIsPushed;
    /// <summary>Feld ändert nach dem ersten Blick: Die Seite folgt (dpcc → Plugin, dpcc bei Server bleibt Server,
    /// DelphiLSP aus Plugin oder Server → Aus), und eine offene Änderung der Seite verfällt (zuletzt geändert gilt).
    /// </summary>
    [Test]
    procedure FieldChangeIsPulled;
    /// <summary>Wechselfolge: Seite, Feld, Seite – es gilt jeweils die letzte Änderung.</summary>
    [Test]
    procedure LastChangeWins;
    /// <summary>Erster Blick: Feld = womit die IDE arbeitet und passt zur Seite → nichts; passt nicht → Seite gilt
    /// (setzen); Feld weicht schon ab (im Dialog vor dem Öffnen der Seite geändert) → Feld gilt.</summary>
    [Test]
    procedure FirstSight;
    /// <summary>Gesperrtes Setzen: nichts mehr offen, Blocked; das unveränderte Feld zieht die Seite nicht zurück.
    /// </summary>
    [Test]
    procedure BlockedPushKeepsPage;
    /// <summary>Abbrechen: Ein neuer Dialog beginnt mit dem gespeicherten Stand, nichts vom alten bleibt.</summary>
    [Test]
    procedure CancelStartsFresh;
    /// <summary>Die IDE lädt ihr Feld beim Anzeigen der Seite neu: Eine Änderung, die nicht an einem schon sichtbaren
    /// Feld geschah, ist keine Wahl an Stelle 1; das Feld wird erneut gesetzt. Am sichtbaren Feld gilt die Wahl.</summary>
    [Test]
    procedure ReloadIsNotAChoice;
    /// <summary>Plugin und Server verlangen unter Delphi 13 wie unter Delphi 12 denselben Anbieter: Ein Wechsel
    /// zwischen beiden auf der Seite setzt am Feld nichts, in beiden Richtungen.</summary>
    [Test]
    procedure PluginAndServerShareProvider;
    /// <summary>Delphi 12 (APluginKeepsLsp): Plugin und Server verlangen DelphiLSP, nie dpcc; dpcc im Feld → Plugin
    /// (Server bleibt Server); DelphiLSP lässt Plugin und Server stehen, aus Aus bleibt Aus; ein anderer Anbieter →
    /// Aus. Ohne Schalter wie bisher.</summary>
    [Test]
    procedure PluginKeepsLspRules;
    /// <summary>Delphi 12 im offenen Dialog: Plugin mit DelphiLSP im Feld ist kein Abgleich; dpcc im Feld gewählt →
    /// Plugin, das Feld wird nicht auf dpcc gesetzt; Seite auf Plugin aus Aus setzt das Feld nicht auf dpcc.</summary>
    [Test]
    procedure PluginKeepsLspInDialog;
  end;

implementation

uses
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ProviderSync;

const
  cDpcc = TDpccProviderSync.cDpccId;
  cLsp = TDpccProviderSync.cDelphiLspId;
  cOther = 'Borland.CodeInsight.Pascal';

{ TDpccProviderSyncTests }

procedure TDpccProviderSyncTests.ProviderForEachMode;
begin
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cLsp, ''), 'Plugin');
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cOther, cLsp), 'Plugin aus anderem');
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cDpcc, cOther), 'Server bei dpcc');
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cLsp, ''), 'Server aus DelphiLSP');
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cOther, ''), 'Server aus anderem');
  Assert.AreEqual(cOther, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, cOther), 'Aus: gemerkt');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, ''), 'Aus: ohne Merker');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, cDpcc), 'Aus: Merker dpcc');
  Assert.AreEqual(cOther, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cOther, cLsp), 'Aus: bleibt');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cLsp, cOther), 'Aus: LSP bleibt');
  Assert.AreEqual('', TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, '', cOther), 'Aus: keiner bleibt');
end;

procedure TDpccProviderSyncTests.ModeForEachProvider;
var
  mMode, mExpected: TDpccOperatingMode;
begin
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    // dpcc bedient Plugin und Server: Eine gewählte Betriebsart Server bleibt, sonst Plugin.
    mExpected := TDpccOperatingMode.Plugin;
    if mMode = TDpccOperatingMode.Server then
    begin
      mExpected := TDpccOperatingMode.Server;
    end;
    Assert.AreEqual(Ord(mExpected), Ord(TDpccProviderSync.ModeFor(cDpcc, mMode)), 'dpcc');
    Assert.AreEqual(Ord(mExpected), Ord(TDpccProviderSync.ModeFor(' DPCC.CodeInsight ', mMode)),
      'ohne Groß-/Kleinschreibung');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cOther, mMode)), 'anderer');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor('', mMode)), 'keiner');
    // Delphi 13: Mit DelphiLSP als Anbieter arbeitet dpcc nicht, auch nicht in Server.
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cLsp, mMode)), 'DelphiLSP');
  end;
end;

procedure TDpccProviderSyncTests.MatchesBothPlaces;
begin
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cDpcc), 'Plugin/dpcc');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cLsp), 'Plugin/LSP');
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Server, cDpcc), 'Server/dpcc');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Server, cLsp), 'Server/LSP');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Server, cOther), 'Server/anderer');
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Off, cLsp), 'Aus/LSP');
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Off, cOther), 'Aus/anderer');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Off, cDpcc), 'Aus/dpcc');
end;

procedure TDpccProviderSyncTests.PageChangeIsPushed;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, cOther);
  try
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'erster Blick');
    Assert.IsFalse(mSync.Target(cDpcc, mTarget), 'nichts offen');
    // Plugin → Server: Der Anbieter bleibt dpcc, am Feld ist nichts zu setzen.
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Pending, 'offen');
    Assert.IsFalse(mSync.Target(cDpcc, mTarget), 'Server bei dpcc: nichts zu setzen');
    Assert.AreEqual(cDpcc, mTarget);
    Assert.IsFalse(mSync.Pending, 'erledigt');
    // Aus: zurück auf den gemerkten Anbieter.
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget), 'setzen');
    Assert.AreEqual(cOther, mTarget, 'gemerkt');
    mSync.Pushed(mTarget);
    Assert.IsFalse(mSync.Pending, 'erledigt');
    // Das Feld zeigt jetzt, was dpcc gesetzt hat: keine Wahl an Stelle 1.
    Assert.IsFalse(mSync.Observe(cOther, cDpcc), 'gesetztes Feld');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Aus bleibt');
    // Server aus Aus: dpcc; danach Plugin: nichts.
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Target(cOther, mTarget));
    Assert.AreEqual(cDpcc, mTarget);
    mSync.Pushed(mTarget);
    mSync.PageChanged(TDpccOperatingMode.Plugin);
    Assert.IsFalse(mSync.Target(cDpcc, mTarget), 'Server → Plugin: nichts zu setzen');
    Assert.IsFalse(mSync.Pending, 'nichts offen');
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.FieldChangeIsPulled;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Off, '');
  try
    mSync.Observe(cLsp, cLsp);
    Assert.IsTrue(mSync.Observe(cDpcc, cLsp), 'dpcc gewählt');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode), 'Plugin');
    Assert.IsTrue(mSync.Observe(cLsp, cLsp), 'LSP aus Plugin');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Aus');
  finally
    mSync.Free;
  end;
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Server, '');
  try
    // Server mit dpcc im Feld passt; dpcc erneut gewählt ändert nichts.
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'Server bei dpcc passt');
    Assert.IsFalse(mSync.Pending, 'nichts offen');
    // Im Feld DelphiLSP gewählt: Unter Delphi 13 arbeitet dpcc damit nicht → Aus.
    Assert.IsTrue(mSync.Observe(cLsp, cDpcc), 'LSP aus Server');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Aus');
    Assert.IsFalse(mSync.Target(cLsp, mTarget), 'nichts zu setzen');
    // Wieder dpcc: Plugin (Server war nicht mehr gewählt).
    Assert.IsTrue(mSync.Observe(cDpcc, cDpcc), 'dpcc aus Aus');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
  finally
    mSync.Free;
  end;
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    // Seite auf Server, dann wählt der Nutzer im Feld dpcc erneut bzw. einen anderen Anbieter.
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Observe(cOther, cDpcc), 'anderer Anbieter bei Server');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Aus');
    // Im Feld dpcc gewählt, während die Seite Server zeigt: Server bleibt.
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'dpcc bei Server: Seite bleibt');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSync.Mode), 'Server bleibt');
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.LastChangeWins;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    // Seite: Server, aber das Feld ist (noch) nicht gesetzt; dann wählt der Nutzer im Feld dpcc erneut aus …
    mSync.PageChanged(TDpccOperatingMode.Server);
    // … das Feld ändert sich (etwa auf einen anderen Anbieter): Die Wahl im Feld ist die letzte und gilt.
    Assert.IsTrue(mSync.Observe(cOther, cDpcc));
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Feld zuletzt');
    Assert.IsFalse(mSync.Target(cOther, mTarget), 'Seite verfallen');
    // Wieder die Seite: Plugin → setzen.
    mSync.PageChanged(TDpccOperatingMode.Plugin);
    Assert.IsTrue(mSync.Target(cOther, mTarget));
    Assert.AreEqual(cDpcc, mTarget, 'Seite zuletzt');
    mSync.Pushed(mTarget);
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'gesetzt, keine Wahl');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.FirstSight;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Server, '');
  try
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'passt');
    Assert.IsFalse(mSync.Pending, 'nichts offen');
    Assert.IsTrue(mSync.Seen);
  finally
    mSync.Free;
  end;
  // Server gespeichert, die IDE arbeitet noch mit DelphiLSP (Stand aus der Zeit der Umleitung): Seite gilt, dpcc.
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Server, '');
  try
    Assert.IsFalse(mSync.Observe(cLsp, cLsp), 'Seite bleibt Server');
    Assert.IsTrue(mSync.Target(cLsp, mTarget), 'setzen');
    Assert.AreEqual(cDpcc, mTarget);
  finally
    mSync.Free;
  end;
  // Die IDE arbeitet noch mit dpcc, die Seite steht auf Aus (Wechsel wartet auf den Neustart): Seite gilt.
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Off, cOther);
  try
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'Seite bleibt');
    Assert.IsTrue(mSync.Target(cDpcc, mTarget), 'setzen');
    Assert.AreEqual(cOther, mTarget);
  finally
    mSync.Free;
  end;
  // Vor dem Öffnen der Seite im Feld dpcc gewählt: Feld gilt.
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Off, '');
  try
    Assert.IsTrue(mSync.Observe(cDpcc, cLsp), 'Feld gilt');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
    Assert.IsFalse(mSync.Pending);
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.BlockedPushKeepsPage;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    mSync.Block;
    Assert.IsTrue(mSync.Blocked, 'gesperrt');
    Assert.IsFalse(mSync.Pending, 'nicht erneut versuchen');
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'unverändertes Feld zieht nicht');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Seite bleibt Aus');
    // Eine neue Wahl auf der Seite versucht es erneut.
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsFalse(mSync.Blocked);
    Assert.IsTrue(mSync.Pending);
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.CancelStartsFresh;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  // Dialog 1: Seite auf Aus, Feld gesetzt, dann Abbrechen (gespeichert bleibt Plugin, die IDE arbeitet mit dpcc).
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    mSync.Pushed(mTarget);
  finally
    mSync.Free;
  end;
  // Dialog 2: beginnt mit dem gespeicherten Stand; das Feld zeigt wieder dpcc: passt, nichts offen.
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc));
    Assert.IsFalse(mSync.Pending);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.ReloadIsNotAChoice;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    // Feld gesehen (sichtbar), dann die Seite dpcc: Aus, gesetzt, während das Feld verborgen ist.
    mSync.Observe(cDpcc, cDpcc, True);
    Assert.IsFalse(mSync.Observe(cDpcc, '', False), 'verborgen, unverändert');
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    mSync.Pushed(mTarget);
    // Die Seite der IDE wird angezeigt und lädt dpcc neu: keine Wahl, wieder setzen.
    Assert.IsFalse(mSync.Observe(cDpcc, '', True), 'neu geladen beim Anzeigen');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode), 'Aus bleibt');
    Assert.IsTrue(mSync.Target(cDpcc, mTarget), 'erneut setzen');
    Assert.AreEqual(cLsp, mTarget);
    mSync.Pushed(mTarget);
    Assert.IsFalse(mSync.Observe(cLsp, '', True), 'gesetzt');
    // Jetzt am sichtbaren Feld dpcc gewählt: Wahl an Stelle 1.
    Assert.IsTrue(mSync.Observe(cDpcc, '', True), 'Wahl am sichtbaren Feld');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
    // Verborgen von der IDE auf DelphiLSP geladen: passt nicht zu Plugin → setzen, Seite bleibt.
    Assert.IsFalse(mSync.Observe(cLsp, '', False), 'verborgen geladen');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode), 'Plugin bleibt');
    Assert.IsTrue(mSync.Target(cLsp, mTarget));
    Assert.AreEqual(cDpcc, mTarget);
  finally
    mSync.Free;
  end;
end;

procedure TDpccProviderSyncTests.PluginAndServerShareProvider;
var
  mKeepsLsp: Boolean;
  mCurrent, mField, mTarget: string;
  mSync: TDpccProviderSync;
begin
  for mKeepsLsp := False to True do
  begin
    for mCurrent in [cDpcc, cLsp, cOther, ''] do
    begin
      Assert.AreEqual(TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, mCurrent, cOther, mKeepsLsp),
        TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, mCurrent, cOther, mKeepsLsp),
        'derselbe Anbieter aus "' + mCurrent + '"');
      Assert.AreEqual(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, mCurrent, mKeepsLsp),
        TDpccProviderSync.Matches(TDpccOperatingMode.Server, mCurrent, mKeepsLsp), 'passt gleich: "' + mCurrent + '"');
    end;
    // Im offenen Dialog: Das Feld zeigt den Anbieter der Betriebsart (Delphi 13 dpcc, Delphi 12 DelphiLSP).
    mField := cDpcc;
    if mKeepsLsp then
    begin
      mField := cLsp;
    end;
    mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '', mKeepsLsp);
    try
      Assert.IsFalse(mSync.Observe(mField, mField), 'Plugin passt');
      mSync.PageChanged(TDpccOperatingMode.Server);
      Assert.IsFalse(mSync.Target(mField, mTarget), 'Plugin → Server setzt nichts');
      Assert.AreEqual(mField, mTarget, 'Ziel ist der Anbieter, der schon gilt');
      mSync.PageChanged(TDpccOperatingMode.Plugin);
      Assert.IsFalse(mSync.Target(mField, mTarget), 'Server → Plugin setzt nichts');
      Assert.IsFalse(mSync.Observe(mField, mField), 'das Feld blieb, wie es war');
      Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
    finally
      mSync.Free;
    end;
  end;
end;

procedure TDpccProviderSyncTests.PluginKeepsLspRules;
var
  mMode: TDpccOperatingMode;
begin
  // Stelle 2 → Stelle 1: dpcc ist nie ein Ziel.
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cLsp, '', True), 'Plugin/LSP');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cDpcc, cOther, True),
    'Plugin aus dpcc');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cOther, '', True),
    'Plugin aus anderem');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cDpcc, '', True), 'Server');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, cDpcc, True), 'Aus: Merker dpcc');
  Assert.AreEqual(cOther, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cOther, '', True), 'Aus: bleibt');
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    Assert.AreNotEqual(cDpcc, TDpccProviderSync.ProviderFor(mMode, cDpcc, cDpcc, True), 'nie dpcc');
    // Stelle 1 → Stelle 2: dpcc gewählt = Wunsch nach Plugin (Server bleibt Server); ein anderer Anbieter → Aus.
    if mMode = TDpccOperatingMode.Server then
    begin
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(TDpccProviderSync.ModeFor(cDpcc, mMode, True)),
        'dpcc bei Server');
    end
    else
    begin
      Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccProviderSync.ModeFor(cDpcc, mMode, True)), 'dpcc');
    end;
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cOther, mMode, True)), 'anderer');
  end;
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Plugin,
    True)), 'LSP bei Plugin: bleibt Plugin');
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Server,
    True)), 'LSP bei Server');
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Off, True)),
    'LSP bei Aus');
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cLsp, True), 'Plugin/LSP passt');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cDpcc, True), 'Plugin/dpcc passt nicht');
  // Ohne Schalter (Delphi 13) unverändert.
  Assert.AreEqual(cDpcc, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Plugin, cLsp, ''), 'D13 Plugin');
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Plugin)),
    'D13 LSP bei Plugin');
end;

procedure TDpccProviderSyncTests.PluginKeepsLspInDialog;
var
  mSync: TDpccProviderSync;
  mTarget: string;
begin
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '', True);
  try
    Assert.IsTrue(mSync.KeepsLsp);
    Assert.IsFalse(mSync.Observe(cLsp, cLsp), 'Plugin mit DelphiLSP: passt');
    Assert.IsFalse(mSync.Pending, 'nichts zu setzen');
    Assert.IsFalse(mSync.Target(cLsp, mTarget));
    // Am sichtbaren Feld dpcc gewählt: Plugin bleibt, das Feld wird nicht angefasst.
    Assert.IsFalse(mSync.Observe(cDpcc, '', True), 'dpcc gewählt: Seite bleibt Plugin');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
    Assert.IsFalse(mSync.Target(cDpcc, mTarget), 'kein Setzen');
    // Am sichtbaren Feld zurück auf DelphiLSP: Plugin bleibt.
    Assert.IsFalse(mSync.Observe(cLsp, '', True), 'LSP gewählt: Plugin bleibt');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
  finally
    mSync.Free;
  end;
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Off, '', True);
  try
    mSync.Observe(cLsp, cLsp);
    mSync.PageChanged(TDpccOperatingMode.Plugin);
    Assert.IsFalse(mSync.Target(cLsp, mTarget), 'Aus → Plugin: Feld bleibt DelphiLSP');
    Assert.AreEqual(cLsp, mTarget);
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsFalse(mSync.Target(cLsp, mTarget), 'Server: Feld bleibt DelphiLSP');
    // Aus mit dpcc im Feld (Altbestand): zurück auf DelphiLSP, nie dpcc.
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    Assert.AreEqual(cLsp, mTarget);
  finally
    mSync.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccProviderSyncTests);

end.
