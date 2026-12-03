unit dpcc.Core.Settings.ProviderSync.Tests;

// Tests für den Abgleich der beiden Stellen in Tools › Optionen (dpcc.Core.Settings.ProviderSync): Zuordnung
// Betriebsart ↔ Anbieter in beiden Richtungen, „zuletzt geändert gilt“, erster Blick auf das Feld, gesperrtes Setzen
// (Delphi 12 ohne Projekt) und Abbrechen (der Stand lebt nur mit dem Dialog).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccProviderSyncTests = class
  public
    /// <summary>Stelle 2 → 1: Plugin → dpcc, Server → DelphiLSP (auch aus einem anderen Anbieter), Aus → aus dpcc der
    /// gemerkte Anbieter bzw. DelphiLSP, sonst bleibt der Anbieter.</summary>
    [Test]
    procedure ProviderForEachMode;
    /// <summary>Stelle 1 → 2: dpcc → Plugin; DelphiLSP bei Server → Server; DelphiLSP bei Plugin oder Aus → Aus;
    /// anderer Anbieter → Aus (auch aus Server).</summary>
    [Test]
    procedure ModeForEachProvider;
    /// <summary>Übereinstimmung beider Stellen.</summary>
    [Test]
    procedure MatchesBothPlaces;
    /// <summary>Seite ändert (Plugin → Server): Ziel DelphiLSP, nach dem Setzen nichts mehr offen; das gesetzte Feld
    /// zählt nicht als Wahl an Stelle 1.</summary>
    [Test]
    procedure PageChangeIsPushed;
    /// <summary>Feld ändert nach dem ersten Blick: Die Seite folgt (dpcc → Plugin, DelphiLSP aus Plugin → Aus,
    /// DelphiLSP bei Server bleibt Server), und eine offene Änderung der Seite verfällt (zuletzt geändert gilt).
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
    procedure CancelStartsFresh;    /// <summary>Die IDE lädt ihr Feld beim Anzeigen der Seite neu: Eine Änderung, die nicht an einem schon sichtbaren
    /// Feld geschah, ist keine Wahl an Stelle 1; das Feld wird erneut gesetzt. Am sichtbaren Feld gilt die Wahl.</summary>
    [Test]
    procedure ReloadIsNotAChoice;
    /// <summary>Hinweis nach einem Sofortwechsel durch die IDE: ohne gesetzte Optionen und ohne laufendes originales
    /// DelphiLSP keiner; läuft DelphiLSP noch (Server), der Hinweis auf das nächste Öffnen der Projektgruppe; gesetzte
    /// Optionen des Servers kommen dazu.</summary>
    [Test]
    procedure SwitchedNowNotice;
    /// <summary>Delphi 12 (APluginKeepsLsp): Plugin verlangt DelphiLSP, nie dpcc; dpcc im Feld → Plugin; DelphiLSP
    /// lässt Plugin und Server stehen, aus Aus bleibt Aus; ein anderer Anbieter → Aus. Ohne Schalter wie bisher.
    /// </summary>
    [Test]
    procedure PluginKeepsLspRules;
    /// <summary>Delphi 12 im offenen Dialog: Plugin mit DelphiLSP im Feld ist kein Abgleich; dpcc im Feld gewählt →
    /// Plugin, das Feld wird nicht auf dpcc gesetzt; Seite auf Plugin aus Aus setzt das Feld nicht auf dpcc.</summary>
    [Test]
    procedure PluginKeepsLspInDialog;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.IdeCheck,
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
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cDpcc, cOther), 'Server aus dpcc');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Server, cOther, ''), 'Server aus anderem');
  Assert.AreEqual(cOther, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, cOther), 'Aus: gemerkt');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, ''), 'Aus: ohne Merker');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cDpcc, cDpcc), 'Aus: Merker dpcc');
  Assert.AreEqual(cOther, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cOther, cLsp), 'Aus: bleibt');
  Assert.AreEqual(cLsp, TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, cLsp, cOther), 'Aus: LSP bleibt');
  Assert.AreEqual('', TDpccProviderSync.ProviderFor(TDpccOperatingMode.Off, '', cOther), 'Aus: keiner bleibt');
end;

procedure TDpccProviderSyncTests.ModeForEachProvider;
var
  mMode: TDpccOperatingMode;
begin
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccProviderSync.ModeFor(cDpcc, mMode)), 'dpcc');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccProviderSync.ModeFor(' DPCC.CodeInsight ', mMode)),
      'ohne Groß-/Kleinschreibung');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cOther, mMode)), 'anderer');
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor('', mMode)), 'keiner');
  end;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Server)),
    'LSP bei Server');
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Plugin)),
    'LSP bei Plugin');
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccProviderSync.ModeFor(cLsp, TDpccOperatingMode.Off)),
    'LSP bei Aus');
end;

procedure TDpccProviderSyncTests.MatchesBothPlaces;
begin
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cDpcc), 'Plugin/dpcc');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Plugin, cLsp), 'Plugin/LSP');
  Assert.IsTrue(TDpccProviderSync.Matches(TDpccOperatingMode.Server, cLsp), 'Server/LSP');
  Assert.IsFalse(TDpccProviderSync.Matches(TDpccOperatingMode.Server, cDpcc), 'Server/dpcc');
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
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Pending, 'offen');
    Assert.IsTrue(mSync.Target(cDpcc, mTarget), 'setzen');
    Assert.AreEqual(cLsp, mTarget);
    mSync.Pushed(mTarget);
    Assert.IsFalse(mSync.Pending, 'erledigt');
    // Das Feld zeigt jetzt, was dpcc gesetzt hat: keine Wahl an Stelle 1.
    Assert.IsFalse(mSync.Observe(cLsp, cDpcc), 'gesetztes Feld');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSync.Mode), 'Server bleibt');
    // Aus: zurück auf den gemerkten Anbieter? Nein – das Feld zeigt DelphiLSP, nicht dpcc: bleibt.
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsFalse(mSync.Target(cLsp, mTarget), 'Aus bei LSP: nichts');
    Assert.IsFalse(mSync.Pending, 'nichts offen');
    // Plugin: dpcc; danach Aus: der gemerkte Anbieter.
    mSync.PageChanged(TDpccOperatingMode.Plugin);
    Assert.IsTrue(mSync.Target(cLsp, mTarget));
    Assert.AreEqual(cDpcc, mTarget);
    mSync.Pushed(mTarget);
    mSync.PageChanged(TDpccOperatingMode.Off);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    Assert.AreEqual(cOther, mTarget, 'gemerkt');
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
    mSync.Observe(cLsp, cLsp);
    Assert.IsTrue(mSync.Observe(cDpcc, cLsp), 'dpcc bei Server');
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mSync.Mode));
    // Zurück auf DelphiLSP: Plugin galt zuletzt → Aus (wie ProviderChosen).
    Assert.IsTrue(mSync.Observe(cLsp, cLsp));
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode));
  finally
    mSync.Free;
  end;
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Server, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    // Seite Server, Feld noch dpcc: offen. Dann wählt der Nutzer im Feld DelphiLSP: Server bleibt, nichts offen.
    Assert.IsTrue(mSync.Pending, 'Seite gilt beim ersten Blick');
    Assert.IsFalse(mSync.Observe(cLsp, cDpcc), 'LSP bei Server');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSync.Mode), 'Server bleibt');
    Assert.IsFalse(mSync.Target(cLsp, mTarget), 'nichts zu setzen');
    // Anderer Anbieter bei Server: Aus.
    Assert.IsTrue(mSync.Observe(cOther, cDpcc));
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mSync.Mode));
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
    Assert.IsFalse(mSync.Observe(cLsp, cLsp), 'passt');
    Assert.IsFalse(mSync.Pending, 'nichts offen');
    Assert.IsTrue(mSync.Seen);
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
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    mSync.Block;
    Assert.IsTrue(mSync.Blocked, 'gesperrt');
    Assert.IsFalse(mSync.Pending, 'nicht erneut versuchen');
    Assert.IsFalse(mSync.Observe(cDpcc, cDpcc), 'unverändertes Feld zieht nicht');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSync.Mode), 'Seite bleibt Server');
    // Eine neue Wahl auf der Seite versucht es erneut.
    mSync.PageChanged(TDpccOperatingMode.Off);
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
  // Dialog 1: Seite auf Server, Feld gesetzt, dann Abbrechen (gespeichert bleibt Plugin, die IDE arbeitet mit dpcc).
  mSync := TDpccProviderSync.Create(TDpccOperatingMode.Plugin, '');
  try
    mSync.Observe(cDpcc, cDpcc);
    mSync.PageChanged(TDpccOperatingMode.Server);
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
    // Feld gesehen (sichtbar), dann die Seite dpcc: Server, gesetzt, während das Feld verborgen ist.
    mSync.Observe(cDpcc, cDpcc, True);
    Assert.IsFalse(mSync.Observe(cDpcc, '', False), 'verborgen, unverändert');
    mSync.PageChanged(TDpccOperatingMode.Server);
    Assert.IsTrue(mSync.Target(cDpcc, mTarget));
    mSync.Pushed(mTarget);
    // Die Seite der IDE wird angezeigt und lädt dpcc neu: keine Wahl, wieder setzen.
    Assert.IsFalse(mSync.Observe(cDpcc, '', True), 'neu geladen beim Anzeigen');
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mSync.Mode), 'Server bleibt');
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

procedure TDpccProviderSyncTests.SwitchedNowNotice;
var
  mPlan: TDpccIdeContextPlan;
  mText: string;
begin
  mPlan := Default(TDpccIdeContextPlan);
  mPlan.OperatingMode := TDpccOperatingMode.Plugin;
  Assert.AreEqual('', TDpccIdeContext.SwitchedNowNotice(mPlan, True), 'Plugin: nichts');
  mPlan.OperatingMode := TDpccOperatingMode.Server;
  Assert.AreEqual('', TDpccIdeContext.SwitchedNowNotice(mPlan, False), 'Server ohne alles: nichts');
  mText := TDpccIdeContext.SwitchedNowNotice(mPlan, True);
  Assert.IsTrue(ContainsText(mText, 'dpcc.LspServer.exe'), mText);
  mPlan.SetNames := ['Auto Code Parameters'];
  mText := TDpccIdeContext.SwitchedNowNotice(mPlan, False);
  Assert.IsTrue(ContainsText(mText, 'Auto Code Parameters'), mText);
  mText := TDpccIdeContext.SwitchedNowNotice(mPlan, True);
  Assert.IsTrue(ContainsText(mText, 'dpcc.LspServer.exe') and ContainsText(mText, 'Auto Code Parameters'), mText);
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
    // Stelle 1 → Stelle 2: dpcc gewählt = Wunsch nach Plugin; ein anderer Anbieter → Aus.
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccProviderSync.ModeFor(cDpcc, mMode, True)), 'dpcc');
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
