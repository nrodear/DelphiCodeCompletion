unit dpcc.Core.Settings.IdeCheck.Tests;

// Tests für die Betriebsart von dpcc in der IDE (Auftrag IDECHECK, dpcc.Core.Settings.IdeCheck), ohne Registry:
// Prüfregeln für Delphi 12 (BDS 23.0) und Delphi 13 (BDS 37.0), fehlende Werte und Schlüssel, die Schreibaktionen
// beim Start und mit dem Hauptschalter in beide Richtungen, Rückdrehen nur eigener Änderungen, fremd geänderte Werte
// bleiben, ältere Merker (IdeHelpInsightDisabled …) und das Format der neuen Merker. Die Eingaben spiegeln den
// gelesenen Stand der Prüfrechner (Delphi 13: Auto Code Completions = False unter DelphiLSP; Delphi 12: nur der Ort
// von DelphiLSP, kein Borland.EditOptions.Pascal). Orte der Betriebsart dpcc (D12KEY, seit HI1 ohne Sonderregel für
// Delphi 12): unter Delphi 12 wie unter Delphi 13 jeder vorhandene aus Borland.EditOptions.Pascal und dem Ort von
// DelphiLSP; die alten Merker für Borland.EditOptions.Pascal unter 23.0 gelten dann als eigene Merker der Betriebsart
// dpcc. Aufgeräumt (CleanedNames) wird nur noch ein Merker an einem Ort, der kein Ort der Betriebsart dpcc ist.
// Betriebsart Server: die vier Code-Insight-Optionen für den Server (ServerTargets) beim Wechsel aus Aus und Plugin,
// zurück nach Plugin und Aus, beim Start mit ausgeschalteten Optionen und mit den Merkern, die beim Nutzer vor dieser
// Fassung standen (UserDelphi12, UserDelphi13).
// CI-OPT A: Unter Delphi 12 ist der Satz von DelphiLSP der einzige Ort der Betriebsart dpcc (GetOptionSetName nennt
// ihn); alte Merker an Borland.EditOptions.Pascal werden aufgeräumt; Plugin und Server teilen sich den Satz.
// Fehler der IDE-Prüfung vom 28.11.2026: Wahl im Code-Insight-Dialog samt OK und Beenden, Hinweis bei Aus ↔ Server,
// Merker je Registry-Profil, „wartet auf den Neustart“, Texte ohne Hauptschalter, Protokollzeile ohne Enabled.
// Delphi 12 seit 03.12.2026 (Entscheidung des Nutzers): In der Betriebsart Plugin bleibt der Code-Insight-Manager
// DelphiLSP (TDpccIdeCheck.PluginKeepsLsp). Ein gespeichertes Plugin mit DelphiLSP bleibt beim Start Plugin, dpcc wird
// nie Anbieter, und dpcc stellt dort Auto Invoke und Auto Code Parameters aus, Auto Code Completions nicht mehr an.
// Die Tests mit Delphi-12-Eingaben, die das frühere Verhalten erwarteten, sind darauf angepasst (Kommentar „Delphi 12
// seit 03.12.2026“); Delphi 13 bleibt unverändert.
// Auftrag MS, Schritt 3b (Entscheidung vom 03.12.2026, „mit Rückweg“): Help Insight und ToolTip Watches sind auch
// Ziele der Betriebsart Server (True am Ort von DelphiLSP, mit Merker); Plugin stellt sie wie bisher auf False, Aus
// stellt den Wert von vor dpcc wieder her. Dazu die einmalige Überführung des Altbestands (Wert False ohne Merker in
// den Betriebsarten Plugin und Server: als Wert davor gilt die Vorgabe der IDE, True). Tests, die den Rückweg der
// beiden Schalter beim Wechsel auf Server erwarteten, sind darauf angepasst (Kommentar „Schritt 3b“).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccIdeCheckTests = class
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Delphi 13, DelphiLSP gewählt: dpcc aus, nichts zu schreiben; geprüft wird der Ort von DelphiLSP,
    /// einzige Abweichung Auto Code Completions (nur Protokoll).</summary>
    [Test]
    procedure Delphi13StartWithDelphiLspTurnsDpccOff;
    /// <summary>Delphi 12, DelphiLSP gewählt: Ort von DelphiLSP auch unter 23.0; Error Insight fehlt = an.</summary>
    [Test]
    procedure Delphi12StartWithDelphiLspUsesProviderKey;
    /// <summary>Schlüssel fehlt ganz: Hinweis „Schlüssel fehlt“, kein Fehler; Regeln mit den Vorgaben der IDE. Gibt
    /// es nur Borland.EditOptions.Pascal (Option Set von dpcc), bleibt es unter 12 und 13 beim Ort von DelphiLSP
    /// (D12-PREP; vorher galt unter 23.0 Borland.EditOptions.Pascal als Ort der Version).</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure MissingKeyIsHintWithDefaults(ABaseKey: string);
    /// <summary>Hauptschalter an (Delphi 13): Anbieter auf dpcc, nur die abweichenden Schalter an beiden vorhandenen
    /// Orten (Borland.EditOptions.Pascal und Ort von DelphiLSP), je ein Merker mit dem Wert davor; danach keine
    /// Abweichung. Derselbe Wert an zwei Orten zählt als eine Abweichung.</summary>
    [Test]
    procedure Delphi13MasterOnSetsProviderAndSwitches;
    /// <summary>Delphi 13: nur vorhandene Orte werden gesetzt, ein fehlender nicht angelegt; fehlen beide, gilt der
    /// Ort von DelphiLSP. Unbekannte Version wie Delphi 13.</summary>
    [Test]
    procedure Delphi13DpccUsesExistingKeysOnly;
    /// <summary>Hauptschalter an, dann aus: alles wieder wie vorher, keine Merker.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure MasterOnThenOffRestoresEverything(ABaseKey: string);
    /// <summary>Fremd geänderter Wert (Nutzer oder IDE) bleibt beim Rückweg; nur der Merker entfällt.</summary>
    [Test]
    procedure RestoreKeepsForeignChange;
    /// <summary>Delphi 12, dpcc gewählt (CI-OPT A): Plan und Prüfung nur am Satz von DelphiLSP, auch wenn es
    /// Borland.EditOptions.Pascal gibt; Help Insight, Declaration Information, ToolTip Watches dort False, Merker mit
    /// Wert davor. Delphi 13 bleibt bei beiden vorhandenen Orten.</summary>
    [Test]
    procedure Delphi12DpccUsesExistingKeys;
    /// <summary>Delphi 12: immer der Satz von DelphiLSP (nur Pascal da, keiner da, beide da); Aus stellt alles wieder
    /// her, Pascal bleibt unberührt.</summary>
    [Test]
    procedure Delphi12DpccUsesExistingKeysOnly;
    /// <summary>Delphi 12, zurück zu DelphiLSP (Hauptschalter aus bzw. DelphiLSP im Dialog der IDE): die Werte am Ort
    /// von DelphiLSP wieder True (geschrieben, nicht gelöscht), nichts an Borland.EditOptions.Pascal.</summary>
    [Test]
    procedure Delphi12BackToLspRestoresLspKey;
    /// <summary>Delphi 12 mit alten Merkern für Borland.EditOptions.Pascal (CI-OPT A): Der Schlüssel ist unter 23.0
    /// kein Ort der Betriebsart dpcc mehr; die Merker werden an ihrem Ort zurückgedreht (von dpcc angelegte Werte
    /// gelöscht) und als „aufgeräumt (alter Ort)“ gemeldet, in jeder Betriebsart; vom Nutzer geänderte Werte bleiben.
    /// </summary>
    [Test]
    procedure Delphi12OldPascalMarkersAreCleanedUp;
    /// <summary>Ein Merker an einem Ort unter Code Insight, der kein Ort der Betriebsart dpcc ist (anderer Anbieter):
    /// unter Delphi 12 und 13 an seinem eigenen Ort zurückgedreht, als „aufgeräumt (alter Ort)“ gemeldet.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure MarkerOutsideDpccKeysIsCleanedUp(ABaseKey: string);
    /// <summary>In der Betriebsart dpcc: Tooltip aus → Help Insight und Declaration Information zurück, der Rest
    /// bleibt.</summary>
    [Test]
    procedure TooltipOffRestoresOnlyItsSwitches;
    /// <summary>Beim zweiten Plan nach dem Ausführen ist nichts mehr zu tun (Gegenprüfung nach OK, Beenden).</summary>
    [Test]
    procedure PlanIsIdempotent;
    /// <summary>Der Anbieter war von dpcc gesetzt, beim Start ist er es nicht mehr: dpcc aus und ein Hinweis.</summary>
    [Test]
    procedure ProviderLostAtStartGivesNotice;
    /// <summary>Ältere DWORD-Merker: Name mit Version und Ort, ohne (nur ab Delphi 13), andere Version, Wert 0.</summary>
    [Test]
    procedure LegacyMarkers;
    /// <summary>Beim Start mit DelphiLSP dreht ein älterer Merker Help Insight zurück und entfällt.</summary>
    [Test]
    procedure LegacyMarkerIsRestoredAtStart;
    /// <summary>Neue Merker: Name je Version, Inhalt mit und ohne Wert davor; falsche Version oder Inhalt.</summary>
    [Test]
    procedure MarkerRoundTrip;
    /// <summary>Vergleich mit Vorgaben: Schalter ohne Wert = an, Verzögerung unter 0 = aus, Anbieter ohne Wert =
    /// DelphiLSP.</summary>
    [Test]
    procedure MatchesUsesIdeDefaults;
    /// <summary>Error Insight aus unter DelphiLSP ist eine Abweichung; dpcc als Anbieter nur ein Hinweis.</summary>
    [Test]
    procedure ErrorInsightAndProviderHint;
    /// <summary>Statuszeilen und Protokollzeilen.</summary>
    [Test]
    procedure StatusAndLogLines;
    /// <summary>Auto Invoke („Automatisch aufrufen“) wird gelesen; in der Betriebsart dpcc Soll True: gesetzt mit
    /// Merker (Wert davor), mit dem Hauptschalter aus wieder zurück; fehlt er, passt die Vorgabe der IDE.</summary>
    [Test]
    procedure AutoInvokeIsSetAndRestored;
    /// <summary>Unter DelphiLSP ist Auto Invoke = False nur eine Abweichung im Protokoll, dpcc schreibt nichts.
    /// </summary>
    [Test]
    procedure AutoInvokeOnlyCheckedUnderDelphiLsp;
    /// <summary>Beschriftungen: Auto Code Completions = „Programmierhilfe“, Auto Invoke = „Automatisch aufrufen“
    /// (de/en).</summary>
    [Test]
    procedure AutoInvokeCaptions;
    /// <summary>Betriebsart Server beim Start (Delphi 12 und 13): bleibt mit DelphiLSP und ohne Anbieterwert (Vorgabe
    /// der IDE) stehen, ohne etwas zu schreiben; mit dpcc als Anbieter wird Plugin, mit einem anderen Anbieter Aus
    /// (mit Hinweis). Plugin mit DelphiLSP wird wie früher Aus.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerModeAtStart(ABaseKey: string);
    /// <summary>Server mit OK gewählt: aus Plugin (Anbieter dpcc) zurück auf DelphiLSP, auch wenn der Merker einen
    /// anderen Anbieter nennt, eigene Schalter zurück außer Declaration Information am Ort von DelphiLSP (braucht der
    /// Server, Merker bleibt), Hinweis „Neustart“; aus Aus (DelphiLSP, alles an) nichts zu schreiben, Hinweis
    /// „nächster Serverstart“; aus einem anderen Anbieter ebenfalls DelphiLSP.</summary>
    [Test]
    procedure ServerOnFromEachMode;
    /// <summary>Von Server zu Aus: nichts zu schreiben, Hinweis „nächstes Öffnen einer Projektgruppe“; von Server zu
    /// Plugin: Anbieter dpcc und Schalter wie beim Hauptschalter an (wirkt nach dem Neustart).</summary>
    [Test]
    procedure ServerToOffAndPlugin;
    /// <summary>Wahl im Code-Insight-Dialog der IDE: dpcc → Plugin (auch aus Server); ein anderer Anbieter unter
    /// Plugin → Aus; DelphiLSP unter Server → bleibt Server.</summary>
    [Test]
    procedure ProviderChoiceInDialog;
    /// <summary>Statuszeilen der Betriebsart Server und des ausstehenden Wechsels; Protokollzeile nennt die
    /// Betriebsart.</summary>
    [Test]
    procedure ServerStatusLines;
    /// <summary>Aus → Server (Delphi 12): die vier Code-Insight-Optionen für den Server am Ort von DelphiLSP auf True,
    /// je ein Merker mit dem Wert davor, sonst nichts (kein Help Insight, kein Borland.EditOptions.Pascal, kein
    /// Anbieter); Hinweis „nächster Serverstart“ und „erst beim nächsten Start von Delphi“. Schreibt die IDE ihren
    /// Stand zurück, setzt die Gegenprüfung erneut, der Merker behält den Wert davor. Ohne Schlüssel nichts anlegen.
    /// </summary>
    [Test]
    procedure ServerFromOffSetsInsightOptions;
    /// <summary>Plugin → Server mit den Merkern des Nutzers (Delphi 12, gelesener Stand): Auto Code Completions und
    /// Auto Code Parameters bleiben stehen (kein Zurück und wieder Vor), ihre Merker unverändert; Declaration
    /// Information wird True, der Merker behält True als Wert davor; Help Insight und ToolTip Watches zurück, ihre
    /// Merker entfallen; Anbieter DelphiLSP. Schreibt die IDE danach ihren Plugin-Stand zurück, wird kein Wert von dpcc
    /// zum Wert davor. Ein späteres Aus endet mit den ursprünglichen Werten.</summary>
    [Test]
    procedure PluginToServerWithUserMarkers;
    /// <summary>Server → Plugin: gemeinsame Ziele bleiben ohne Schreiben stehen, die Merker behalten den Wert des
    /// Nutzers; Declaration Information und Help Insight auf False; Aus danach wie vorher. Plugin → Server → Plugin in
    /// einer Sitzung (die IDE schreibt dazwischen ihren Plugin-Stand zurück): der Merker gilt danach für False, Aus
    /// stellt den Wert des Nutzers her.</summary>
    [Test]
    procedure ServerToPluginKeepsUserValues;
    /// <summary>Server → Aus: die vier Optionen zurück auf die Werte davor, Merker entfallen, Hinweis „originale
    /// DelphiLSP“; vom Nutzer seither geänderter Wert bleibt.</summary>
    [Test]
    procedure ServerToOffRestoresUserValues;
    /// <summary>Start im Server-Betrieb mit ausgeschalteten Optionen (Delphi 12 und 13): Prüfung meldet die vier,
    /// der Plan setzt sie mit Merker, danach keine Abweichung. Schaltet der Nutzer eine im Server-Betrieb im Dialog
    /// der IDE aus, gilt dieselbe Regel wie in der Betriebsart Plugin: dpcc setzt sie beim nächsten Abgleich erneut,
    /// der Merker nimmt den Wert des Nutzers, Aus stellt ihn her.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerStartWithOptionsOff(ABaseKey: string);
    /// <summary>Merker aus der Zeit vor dem Server-Betrieb mit Optionen: Namen und Inhalt wie in der Registry gelesen
    /// (23.0 und 37.0) und ein älterer DWORD-Merker; der Wechsel auf Server und danach Aus enden mit den ursprünglichen
    /// Werten.</summary>
    [Test]
    procedure UserMarkersBeforeUpdate;
    /// <summary>CI-OPT: Startwerte ohne Merker aus dem Satz von DelphiLSP (Delphi 12 und 13): „Nach dem Punkt
    /// automatisch öffnen“ = Auto Code Completions und Auto Invoke, „Reservierte Wörter in der Liste zeigen“ = Show
    /// Reserved Words; fehlend = an, DWORD 0 = aus; der Satz von dpcc zählt nicht.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure StartValuesWithoutMarkers(ABaseKey: string);
    /// <summary>CI-OPT: Steht ein Merker „IdeSet“ (Delphi 12 mit den Merkern des Nutzers, Delphi 13 nach dem Plan der
    /// Betriebsart Plugin), gilt der Wert des Nutzers davor, nicht der von dpcc geschriebene; ohne Wert davor die
    /// Vorgabe.</summary>
    [Test]
    procedure StartValuesWithMarkers;
    /// <summary>CI-OPT: Übernahme einmalig: Merker „IdeAdopted …“ mit den Werten gespeichert (SaveAdoption, sonst
    /// nichts) und geladen; der zweite Start liest nichts mehr aus der IDE, auch nicht nach einer Änderung auf der
    /// Seite; ein schon gespeicherter eigener Wert gilt; ohne Basisschlüssel keine Übernahme; der Merker der
    /// Funktionen der IDE gilt je Version.</summary>
    [Test]
    procedure StartValuesAdoptedOnce;
    /// <summary>CI-OPT: Funktionen der IDE (Blockvervollständigung, Umbruchstil, Vorlagen, Hinweise) nur unter
    /// Delphi 13 (auch mit eigenem Profil), nur in der Betriebsart Plugin, nur in fehlende Werte von
    /// Borland.EditOptions.Pascal,
    /// nur wenn der Schlüssel da ist und DelphiLSP den Wert hat; danach nichts mehr zu tun.</summary>
    [Test]
    procedure FeatureCopiesOnlyIntoGapsUnderDelphi13;
    /// <summary>CI-OPT: Der Plan (Start, Plugin, Aus, Server) ist mit den neu gelesenen Werten (Show Reserved Words und
    /// die Funktionen der IDE) derselbe wie ohne sie und schreibt keinen davon, für die Betriebsarten Aus, Server und
    /// Plugin unter Delphi 12 und 13.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure PlanUnchangedForOffAndServer(ABaseKey: string);
    /// <summary>Fehler 1: Wahl im Code-Insight-Dialog der IDE samt OK und Beenden, wie die IDE-Schicht sie abarbeitet
    /// (ProviderChosen, AfterOptions mit dem Anlass aus der beim Ausführen gespeicherten Betriebsart, AtExit mit dem
    /// letzten Anlass, Neustart): dpcc gewählt → Plugin, DelphiLSP unter Plugin → Aus, DelphiLSP unter Server →
    /// Server. Der frühere Anlass aus der beim Schließen gelesenen Betriebsart drehte die Wahl zurück.</summary>
    [Test]
    procedure ChoiceInDialogSurvivesOkAndExit;
    /// <summary>Fehler 2: Die Seite speichert die Betriebsart vor dem Plan; mit der Betriebsart davor gibt es den
    /// Hinweis bei Aus → Server und Server → Aus.</summary>
    [Test]
    procedure NoticeOffServerWithModeBefore;
    /// <summary>Fehler 3: Merker je Registry-Profil (Standardprofil unverändert, eigenes Profil mit Namen), ältere
    /// Merker nur im Standardprofil, Betriebsart je Profil.</summary>
    [Test]
    procedure MarkersPerRegistryProfile;
    /// <summary>Fehler 4a: „wartet auf den Neustart“ nach dem Anbieter der laufenden IDE, nicht nach dem schon
    /// umgestellten Wert der Registry.</summary>
    [Test]
    procedure StatusShowsPendingRestart;
    /// <summary>Fehler 5: Texte nennen die Betriebsart statt des Hauptschalters (de/en).</summary>
    [Test]
    procedure TextsNameOperatingMode;
    /// <summary>Fehler 6: Protokollzeile ohne gespeicherte Betriebsart und ohne früheres Enabled: Vorgabe, nicht
    /// „übernommen“.</summary>
    [Test]
    procedure TakeOverLogLineWithoutLegacy;
    /// <summary>CI-OPT A: Delphi 12 mit einem Satz für Plugin und Server: alle Wechsel (Aus ↔ Plugin, Aus ↔ Server,
    /// Plugin ↔ Server), Start in jeder Betriebsart ohne Änderung, gemeinsame Optionen bleiben stehen, gemerkt bleibt
    /// der Wert des Nutzers, alter Merker an Pascal aufgeräumt, am Ende alles wie vorher.</summary>
    [Test]
    procedure Delphi12PluginAndServerShareLspSet;
    /// <summary>Rückweg beim Beenden: Schreibt die IDE beim Beenden ihren Speicher zurück (gesehen in Delphi 12 nach
    /// OK im Optionsdialog: Server → Aus ließ Programmierhilfe und Code-Parameter auf True), schreibt dpcc den Rückweg
    /// erneut, aber nur, wo wieder der Wert von vor dem Rückweg steht.</summary>
    [Test]
    procedure ExitRepairsRestoreAfterIdeWriteBack;
    /// <summary>Delphi 12 (Entscheidung vom 03.12.2026): Betriebsart Plugin ohne Managerwechsel nur unter BDS 23.0
    /// (auch mit eigenem Registry-Profil und als blanke Version), nicht unter 37.0, nicht ohne Basisschlüssel.
    /// </summary>
    [Test]
    procedure PluginKeepsLspOnlyDelphi12;
    /// <summary>Delphi 12, Start: Plugin mit DelphiLSP (oder ohne Anbieterwert) bleibt Plugin, der Anbieter bleibt
    /// unberührt; Plugin mit dpcc (Altbestand) bleibt Plugin, der Anbieter geht ohne Merker zurück auf DelphiLSP, der
    /// Merker „Anbieter = dpcc“ entfällt, Hinweis „wirkt nach dem Neustart von Delphi 12“; Plugin mit einem anderen
    /// Anbieter → Aus wie bisher; Aus und Server unverändert. Delphi 13 mit denselben Eingaben wie bisher.</summary>
    [Test]
    procedure Delphi12PluginPlanAtStart;
    /// <summary>Delphi 12, Plugin: Auto Invoke und Auto Code Parameters aus, Help Insight und Declaration Information
    /// nur mit dem eigenen Tooltip, ToolTip Watches wie bisher; Auto Code Completions und Error Insight nie; je ein
    /// Merker mit dem Wert davor. Rückweg bei Plugin → Server und Plugin → Aus, Hinweg Server → Plugin.</summary>
    [Test]
    procedure Delphi12PluginTargetsAndWayBack;
    /// <summary>Delphi 12: Die einmalige Übernahme der Startwerte nimmt die von dpcc geschriebenen False-Werte (Auto
    /// Invoke) nicht als Wunsch des Nutzers, sondern den Wert davor aus dem Merker.</summary>
    [Test]
    procedure Delphi12AdoptionIgnoresOwnValues;
    /// <summary>Delphi 12, Wahl im Code-Insight-Dialog (wie ProviderChosen, Gegenprüfung und AtExit): dpcc gewählt →
    /// Plugin, der Anbieter geht zurück auf DelphiLSP und wird in keinem Anlass dpcc; DelphiLSP unter Plugin bleibt
    /// Plugin, unter Server Server, unter Aus Aus.</summary>
    [Test]
    procedure Delphi12ProviderChoice;
    /// <summary>Delphi 12, Plugin mit DelphiLSP: Statuszeilen und Prüfung ohne Fehler und ohne Abweichung,
    /// Protokollzeile „(Delphi 12: Manager bleibt DelphiLSP)“; läuft noch dpcc, wartet nur der Anbieter DelphiLSP auf
    /// den Neustart; Hinweis nach OK, wenn Optionen umgestellt wurden.</summary>
    [Test]
    procedure Delphi12PluginStatusAndLogLines;
    /// <summary>Schritt 3b, Server: Help Insight und ToolTip Watches am Ort von DelphiLSP auf True, je ein Merker mit
    /// dem Wert des Nutzers davor; Borland.EditOptions.Pascal bleibt unberührt. Die Prüfung kennt beide als Ziel des
    /// Servers (aus = Abweichung). Aus stellt die Werte des Nutzers wieder her; ein fehlender Wert gilt als an.
    /// </summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerSetsTooltipSwitchesWithMarkers(ABaseKey: string);
    /// <summary>Schritt 3b, Plugin: Help Insight und ToolTip Watches an den Orten von dpcc auf False (Delphi 12: nur
    /// der Satz von DelphiLSP, Delphi 13: beide Orte), je ein Merker „False, davor True“; Aus stellt wieder her.
    /// </summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure PluginSetsTooltipSwitchesWithMarkers(ABaseKey: string);
    /// <summary>Schritt 3b: Aus → Plugin → Server → Plugin → Server → Aus endet bei den Werten des Nutzers (einer an,
    /// einer aus). Der Merker behält über jeden Wechsel den Wert vor dem ersten Eingriff, auch wenn die IDE den
    /// Zwischenwert aus ihrem Speicher zurückschreibt und die Gegenprüfung erneut setzt.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure PluginServerOffEndsAtOriginalTooltipValues(ABaseKey: string);
    /// <summary>Schritt 3b, Altbestand unter Delphi 12 (Stand des Nutzers am 03.12.2026: Plugin, Help Insight und
    /// ToolTip Watches ohne Merker auf False): Steht die Überführung aus, schreibt der nächste Plan in der Betriebsart
    /// Plugin nur die beiden Merker „False, davor True“ (kein Wert der IDE ändert sich); Server stellt danach auf True,
    /// Aus zurück auf True. Ohne Überführung gilt False als Wert des Nutzers. In der Betriebsart Aus bleibt sie offen.
    /// </summary>
    [Test]
    procedure LegacyTooltipValuesGetMarkersDelphi12;
    /// <summary>Schritt 3b, Altbestand unter Delphi 13 (beide Orte ohne Merker auf False): Plugin schreibt vier
    /// Merker; Server stellt den Ort von DelphiLSP auf True (Merker „True, davor True“) und Borland.EditOptions.Pascal
    /// zurück auf True, ohne Merker.</summary>
    [Test]
    procedure LegacyTooltipValuesGetMarkersDelphi13;
    /// <summary>Schritt 3b, Grenzen der Überführung: Ein vorhandener Merker (auch ein älterer DWORD-Merker) bleibt
    /// maßgeblich; True und fehlende Werte sind kein Altbestand; mit eigenem Registry-Profil trägt der Merker dessen
    /// Namen; ohne Basisschlüssel keine Überführung; eigener Tooltip aus: der Wert geht zurück auf True.</summary>
    [Test]
    procedure LegacyTooltipOnlyWithoutMarker;
    /// <summary>Schritt 3b: „Überführung steht aus“ kommt aus den Einstellungen (je Version, Merker „IdeAdopted
    /// &lt;Version&gt; TooltipMarkers“, den nur SaveAdoption schreibt); ohne Version nie.</summary>
    [Test]
    procedure LegacyTooltipFlagFromSettings;
    /// <summary>Schritt 3b: Kein Plan schreibt Error Insight oder ErrorInsightLevel, in keiner Betriebsart, unter
    /// Delphi 12 und 13, mit und ohne Überführung des Altbestands.</summary>
    [Test]
    procedure TooltipPlansNeverTouchErrorInsight;
    /// <summary>Schritt 3a, ersetzter Text: Die Protokollzeile des Plans sagt in der Betriebsart Server „Umleitung
    /// von DelphiLSP auf dpcc.LspServer.exe“, nicht mehr „dpcc aus“; in der Betriebsart Aus bleibt „dpcc aus“.
    /// </summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerLogLineSaysRedirect(ABaseKey: string);
    /// <summary>Schritt 3a: Steht unter Delphi 12 ein Wechsel aus (wirksam ist eine andere Betriebsart als die
    /// gewählte), sagt die erste Statuszeile das, statt die gewählte als wirksam zu beschreiben; ohne Abweichung und
    /// unter Delphi 13 bleibt sie wie bisher.</summary>
    [Test]
    procedure StatusFirstLineWithPendingSwitch;
    /// <summary>Schritt 3a, Zeile nach dem Abgleich beim Start: unter Delphi 12 für geschriebene Optionen, die der
    /// Hinweis des Plans nicht schon nennt (Server: eingeschaltete nennt er; Anbieter hat eigenen Hinweis); unter
    /// Delphi 13 und ohne geschriebene Werte nichts.</summary>
    [Test]
    procedure StartNoticeForWrittenOptions;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Core.Localization.Language,
  dpcc.Core.Editor.CodeInsightKeys,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.IdeCheck;

const
  cBase12 = 'Software\Embarcadero\BDS\23.0';
  cBase13 = 'Software\Embarcadero\BDS\37.0';
  cLsp = TDpccIdeCheck.cLspKey;
  cPas = TDpccIdeCheck.cPascalKey;
  cSrc = TDpccIdeCheck.cSourceOptionsKey;
  cGlobal = TDpccIdeCheck.cGlobalKey;

var
  SavedLanguage: TDpccLanguage;

function State(AEnabled, AHover, ADebug: Boolean): TDpccIdeDpccState;
begin
  // Alles vorbelegt (seit der Betriebsart hat der Stand auch Mode).
  Result := Default(TDpccIdeDpccState);
  Result.Enabled := AEnabled;
  if AEnabled then
  begin
    Result.Mode := TDpccOperatingMode.Plugin;
  end;
  Result.HoverTooltip := AHover;
  Result.DebugHoverValues := ADebug;
  Result.AutoMinChars := 0;
end;

procedure AddSwitches(var AInput: TDpccIdeCheckInput; const AKey, ACompletions, ADelay, AParameters, ADeclaration,
  AHelp, AWatches: string);
begin
  AInput.AddKey(AKey);
  AInput.Add(AKey, TDpccIdeCheck.cAutoCodeCompletions, ACompletions);
  AInput.Add(AKey, TDpccIdeCheck.cAutoInvokeDelay, ADelay);
  AInput.Add(AKey, TDpccIdeCheck.cAutoCodeParameters, AParameters);
  AInput.Add(AKey, TDpccIdeCheck.cDeclarationInformation, ADeclaration);
  AInput.Add(AKey, TDpccIdeCheck.cHelpInsight, AHelp);
  AInput.Add(AKey, TDpccIdeCheck.cToolTipWatches, AWatches);
end;

/// <summary>Stand von Delphi 13 auf dem Prüfrechner (gelesen 18.11.2026): DelphiLSP, Auto Code Completions = False.
/// </summary>
function Delphi13: TDpccIdeCheckInput;
begin
  Result := Default(TDpccIdeCheckInput);
  Result.BaseKey := cBase13;
  Result.ProviderId := TDpccIdeCheck.cDelphiLspId;
  Result.Add(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
  AddSwitches(Result, cLsp, 'False', '-1', 'True', 'False', 'False', 'False');
  AddSwitches(Result, cPas, 'True', '-1', 'True', 'True', 'False', 'False');
  Result.Add(cGlobal, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'False');
  Result.Dpcc := State(True, True, True);
end;

/// <summary>Stand von Delphi 12 auf dem Prüfrechner: DelphiLSP, nur dessen Ort, alles an, Error Insight fehlt.
/// </summary>
function Delphi12: TDpccIdeCheckInput;
begin
  Result := Default(TDpccIdeCheckInput);
  Result.BaseKey := cBase12;
  Result.ProviderId := TDpccIdeCheck.cDelphiLspId;
  Result.Add(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
  AddSwitches(Result, cLsp, 'True', '-1', 'True', 'True', 'True', 'True');
  Result.Add(cGlobal, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'False');
  Result.Dpcc := State(True, True, True);
end;

/// <summary>Merker von Delphi 12 aus Ort, Wertname und Inhalt, wie er unter HKCU\Software\dpcc\IdePlugin steht.
/// </summary>
function Marker12(const AKey, AName, AText: string): TDpccIdeMarker;
begin
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cBase12, TDpccIdeContext.MarkerName(cBase12, AKey, AName), AText,
    Result), 'Merker ' + AName);
end;

/// <summary>Stand von Delphi 12 auf dem Prüfrechner vor D12KEY (gelesen 19.11.2026): dpcc gewählt (von dpcc gesetzt),
/// Borland.EditOptions.Pascal nur mit den drei Werten, die dpcc dort angelegt hatte (ohne Wert davor), am Ort von
/// DelphiLSP alles an.</summary>
function Delphi12WithOldMarkers: TDpccIdeCheckInput;
begin
  Result := Delphi12;
  Result.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  Result.ProviderId := TDpccIdeCheck.cDpccId;
  Result.SetValue(cPas, TDpccIdeCheck.cHelpInsight, 'False');
  Result.SetValue(cPas, TDpccIdeCheck.cDeclarationInformation, 'False');
  Result.SetValue(cPas, TDpccIdeCheck.cToolTipWatches, 'False');
  Result.Markers := [
    Marker12(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId + #9'=' + TDpccIdeCheck.cDelphiLspId),
    Marker12(cPas, TDpccIdeCheck.cHelpInsight, 'False'#9'-'),
    Marker12(cPas, TDpccIdeCheck.cDeclarationInformation, 'False'#9'-'),
    Marker12(cPas, TDpccIdeCheck.cToolTipWatches, 'False'#9'-')];
end;

/// <summary>Delphi 13 mit DelphiLSP und nur den Orten AKeys (alle Schalter an).</summary>
function Delphi13Keys(const AKeys: array of string): TDpccIdeCheckInput;
var
  mIndex: Integer;
begin
  Result := Default(TDpccIdeCheckInput);
  Result.BaseKey := cBase13;
  Result.ProviderId := TDpccIdeCheck.cDelphiLspId;
  Result.Add(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
  for mIndex := Low(AKeys) to High(AKeys) do
  begin
    AddSwitches(Result, AKeys[mIndex], 'True', '-1', 'True', 'True', 'True', 'True');
  end;
  Result.Add(cGlobal, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'False');
  Result.Dpcc := State(True, True, True);
end;

/// <summary>Wie Delphi13Keys, aber Delphi 12 (BDS 23.0).</summary>
function Delphi12Keys(const AKeys: array of string): TDpccIdeCheckInput;
begin
  Result := Delphi13Keys(AKeys);
  Result.BaseKey := cBase12;
end;

/// <summary>Schreibt der Plan etwas unter AKey?</summary>
function WritesAt(const APlan: TDpccIdeContextPlan; const AKey: string): Boolean;
var
  mWrite: TDpccIdeWrite;
begin
  for mWrite in APlan.Writes do
  begin
    if SameText(mWrite.Key, AKey) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function ValueOf(const AInput: TDpccIdeCheckInput; const AKey, AName: string): string;
var
  mValue: TDpccIdeRegValue;
begin
  if AInput.TryGet(AKey, AName, mValue) then
  begin
    Result := mValue.Value;
  end
  else
  begin
    Result := '<fehlt>';
  end;
end;

function HasWrite(const APlan: TDpccIdeContextPlan; const AKey, AName: string; out AWrite: TDpccIdeWrite): Boolean;
var
  mWrite: TDpccIdeWrite;
begin
  for mWrite in APlan.Writes do
  begin
    if SameText(mWrite.Key, AKey) and SameText(mWrite.Name, AName) then
    begin
      AWrite := mWrite;
      Exit(True);
    end;
  end;
  AWrite := Default(TDpccIdeWrite);
  Result := False;
end;

function CountOf(const AResult: TDpccIdeCheckResult; ASeverity: TDpccIdeSeverity): Integer;
begin
  Result := AResult.Count(ASeverity);
end;

{ TDpccIdeCheckTests }

procedure TDpccIdeCheckTests.Setup;
begin
  SavedLanguage := TDpccTextLanguage.Current;
  TDpccTextLanguage.Current := TDpccLanguage.German;
end;

procedure TDpccIdeCheckTests.TearDown;
begin
  TDpccTextLanguage.Current := SavedLanguage;
end;

procedure TDpccIdeCheckTests.Delphi13StartWithDelphiLspTurnsDpccOff;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mResult: TDpccIdeCheckResult;
begin
  mInput := Delphi13;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart');
  Assert.IsFalse(mPlan.Enabled, 'dpcc aus');
  Assert.IsTrue(mPlan.EnabledChanged, 'Hauptschalter umgestellt');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts zu schreiben');
  Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cLsp, mResult.ActiveKey, 'Ort von DelphiLSP');
  Assert.IsFalse(mResult.ActiveKeyMissing, 'Schlüssel da');
  Assert.AreEqual('Auto Code Completions', string.Join(',', mResult.DeviationNames), 'Abweichungen');
  Assert.IsTrue(StartsText('IDE-Einstellungen: 1 Abweichung: Auto Code Completions', mResult.LogLine),
    mResult.LogLine);
  // Die Werte unter Borland.EditOptions.Pascal zählen unter DelphiLSP nicht.
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Hint), 'keine Hinweise');
end;

procedure TDpccIdeCheckTests.Delphi12StartWithDelphiLspUsesProviderKey;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mResult: TDpccIdeCheckResult;
begin
  mInput := Delphi12;
  // Delphi 12 seit 03.12.2026: Ein gespeichertes Plugin bliebe mit DelphiLSP Plugin (Delphi12PluginPlanAtStart);
  // hier die Betriebsart Aus.
  mInput.Dpcc := State(False, True, True);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart');
  Assert.IsFalse(mPlan.Enabled, 'dpcc aus');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts zu schreiben');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cLsp, mResult.ActiveKey, 'auch unter 23.0 der Ort von DelphiLSP');
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'keine Abweichung: ' + mResult.Report);
  // Auto Code Completions, Auto Invoke (fehlt = an), Auto Code Parameters, Error Insight (fehlt = an).
  Assert.AreEqual(4, Integer(Length(mResult.Findings)), 'Regeln unter DelphiLSP');
end;

procedure TDpccIdeCheckTests.MissingKeyIsHintWithDefaults(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mResult: TDpccIdeCheckResult;
  mFinding: TDpccIdeFinding;
  mHint: Boolean;
begin
  mInput := Default(TDpccIdeCheckInput);
  mInput.BaseKey := ABaseKey;
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mInput.Dpcc := State(False, True, True);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cLsp, mResult.ActiveKey, 'Ersatz: Ort von DelphiLSP');
  Assert.IsTrue(mResult.ActiveKeyMissing, 'Schlüssel fehlt');
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'Vorgaben der IDE passen');
  mHint := False;
  for mFinding in mResult.Findings do
  begin
    if (mFinding.Severity = TDpccIdeSeverity.Hint) and (mFinding.ValueName = '') then
    begin
      mHint := True;
      Assert.AreEqual('Schlüssel fehlt (IDE-Vorgabe)', mFinding.Actual, 'Text');
    end;
  end;
  Assert.IsTrue(mHint, 'Hinweis zum Schlüssel');
  Assert.IsTrue(ContainsText(mResult.LogLine, 'Schlüssel fehlt'), mResult.LogLine);
  // Nur das Option Set von dpcc gibt es: DelphiLSP liest es weder unter 23.0 noch unter 37.0 (gelesener Stand von
  // Delphi 12: Code Insight nur mit dem Ort von DelphiLSP, HTML und StyleSheet).
  mInput.AddKey(cPas);
  Assert.AreEqual(cLsp, TDpccIdeCheck.ActiveKey(mInput), 'Ort von DelphiLSP, nicht das Option Set von dpcc');
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.IsTrue(mResult.ActiveKeyMissing, 'Ort von DelphiLSP fehlt weiter');
end;

procedure TDpccIdeCheckTests.Delphi13MasterOnSetsProviderAndSwitches;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mResult: TDpccIdeCheckResult;
begin
  mInput := Delphi13;
  // Vorher (Hauptschalter an, Anbieter noch DelphiLSP): beide Orte geprüft, je eine Abweichung.
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cPas + ',' + cLsp, string.Join(',', mResult.CheckedKeys), 'beide vorhandenen Orte');
  Assert.AreEqual('Declaration Information,Auto Code Completions', string.Join(',', mResult.DeviationNames),
    'Abweichungen vorher');
  Assert.IsTrue(ContainsText(mResult.LogLine, 'geprüft ' + cPas + ' + ' + cLsp), mResult.LogLine);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'Betriebsart');
  Assert.IsTrue(mPlan.Enabled, 'dpcc an');
  Assert.IsFalse(mPlan.EnabledChanged, 'war schon an');
  Assert.IsTrue(mPlan.ProviderChanged, 'Anbieter umgestellt');
  Assert.AreNotEqual('', mPlan.Notice, 'Hinweis zum Neustart');
  // Anbieter, Declaration Information (Borland.EditOptions.Pascal) und Auto Code Completions (Ort von DelphiLSP)
  // weichen ab; der Rest passt an beiden Orten schon.
  Assert.AreEqual(3, Integer(Length(mPlan.Writes)), 'Schreibaktionen');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter');
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mWrite.Value);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cDeclarationInformation, mWrite), 'Declaration Information');
  Assert.AreEqual('False', mWrite.Value);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Ort von DelphiLSP mit gesetzt');
  Assert.AreEqual('True', mWrite.Value);
  Assert.AreEqual(3, Integer(Length(mPlan.MarkerWrites)), 'Merker');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.IsTrue(mMarker.OriginalExists, mMarker.Name + ': Wert davor');
    Assert.IsTrue(StartsText('IdeSet 37.0 ', mMarker.StoreName), mMarker.StoreName);
    if SameText(mMarker.Name, TDpccIdeCheck.cProviderValue) then
    begin
      Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mMarker.Original, 'Anbieter davor');
    end
    else if SameText(mMarker.Name, TDpccIdeCheck.cDeclarationInformation) then
    begin
      Assert.AreEqual(cPas, mMarker.Key, 'Ort von Declaration Information');
      Assert.AreEqual('True', mMarker.Original, 'Declaration Information davor');
    end
    else
    begin
      Assert.AreEqual(cLsp, mMarker.Key, 'Ort von Auto Code Completions');
      Assert.AreEqual('False', mMarker.Original, 'Auto Code Completions davor');
    end;
  end;
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cPas, mResult.ActiveKey, 'erster vorhandener Ort');
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'danach passt alles: ' + mResult.Report);
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'gesetzt: Insight Manager, Declaration Information, Auto Code Completions'),
    mPlan.LogLine);
  // Derselbe Wert weicht an beiden Orten ab: eine Abweichung, nicht zwei.
  mInput := Delphi13;
  mInput.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'True');
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual('Declaration Information,Auto Code Completions', string.Join(',', mResult.DeviationNames),
    'ohne Doppel');
  Assert.IsTrue(StartsText('IDE-Einstellungen: 2 Abweichungen: Declaration Information, Auto Code Completions',
    mResult.LogLine), mResult.LogLine);
end;

procedure TDpccIdeCheckTests.Delphi13DpccUsesExistingKeysOnly;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
begin
  // Nur Borland.EditOptions.Pascal: der Ort von DelphiLSP wird nicht angelegt.
  mInput := Delphi13Keys([cPas]);
  Assert.AreEqual(cPas, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'nur Pascal');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight an Pascal');
  Assert.IsFalse(WritesAt(mPlan, cLsp), 'nichts am fehlenden Ort von DelphiLSP');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.HasKey(cLsp), 'Ort von DelphiLSP nicht angelegt');
  // Nur der Ort von DelphiLSP: Borland.EditOptions.Pascal wird nicht angelegt.
  mInput := Delphi13Keys([cLsp]);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'nur DelphiLSP');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight am Ort von DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts am fehlenden Pascal');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.HasKey(cPas), 'Pascal nicht angelegt');
  // Keiner da: Ersatz ist der Ort von DelphiLSP (sonst wirkte dpcc nicht), kein Pascal.
  mInput := Delphi13Keys([]);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'Ersatz');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight am Ersatz');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'kein Pascal');
  // Beide da, Version unbekannt: wie Delphi 13.
  mInput := Delphi13Keys([cLsp, cPas]);
  mInput.BaseKey := 'Software\Embarcadero\BDS';
  Assert.AreEqual(cPas + ',' + cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'unbekannte Version');
  // Unter 23.0 seit CI-OPT A nur der Satz von DelphiLSP (GetOptionSetName nennt ihn dort).
  mInput.BaseKey := cBase12;
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'Delphi 12: Satz von DelphiLSP');
end;

procedure TDpccIdeCheckTests.MasterOnThenOffRestoresEverything(ABaseKey: string);
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mValue: TDpccIdeRegValue;
  mKey: string;
begin
  // Ort der Betriebsart dpcc: unter 23.0 (Stand des Prüfrechners ohne Borland.EditOptions.Pascal) der Ort von
  // DelphiLSP, unter 37.0 (auch) Borland.EditOptions.Pascal.
  if ABaseKey = cBase12 then
  begin
    mInput := Delphi12;
    mKey := cLsp;
  end
  else
  begin
    mInput := Delphi13;
    mKey := cPas;
  end;
  // Abweichende Werte an diesem Ort, damit alle Schalter geschrieben werden.
  mInput.SetValue(mKey, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.SetValue(mKey, TDpccIdeCheck.cAutoInvokeDelay, '300');
  mInput.SetValue(mKey, TDpccIdeCheck.cHelpInsight, 'True');
  mInput.SetValue(cGlobal, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'True');
  // Eigene Kopie der Werte: Dynamische Arrays teilen sich sonst die Elemente.
  mBefore := mInput;
  mBefore.Values := Copy(mInput.Values);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  mPlan.ApplyTo(mInput);
  // Delphi 12 seit 03.12.2026: Der Anbieter bleibt DelphiLSP.
  if ABaseKey = cBase12 then
  begin
    Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Delphi 12: Anbieter bleibt DelphiLSP');
  end
  else
  begin
    Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, 'Anbieter dpcc');
  end;
  Assert.AreEqual('-1', ValueOf(mInput, mKey, TDpccIdeCheck.cAutoInvokeDelay), 'Verzögerung');
  Assert.AreEqual('False', ValueOf(mInput, mKey, TDpccIdeCheck.cHelpInsight), 'Help Insight');
  Assert.AreEqual('False', ValueOf(mInput, cGlobal, TDpccIdeCheck.cAutoInvokeOnParameterInsight), 'global');
  Assert.IsTrue(Length(mInput.Markers) >= 5, 'Merker');
  if ABaseKey = cBase12 then
  begin
    Assert.IsFalse(mInput.HasKey(cPas), 'fehlendes Borland.EditOptions.Pascal nicht angelegt');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart IDE');
  Assert.IsFalse(mPlan.Enabled, 'dpcc aus');
  // Delphi 12 seit 03.12.2026: Der Anbieter war nie umgestellt, nichts zurückzustellen.
  Assert.IsTrue((ABaseKey <> cBase12) = mPlan.ProviderChanged, 'Anbieter zurück (nur Delphi 13)');
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'nichts fremd geändert');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');
  for mValue in mBefore.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), mValue.Key + '\' + mValue.Name);
  end;
  Assert.AreEqual(Integer(Length(mBefore.Values)), Integer(Length(mInput.Values)), 'keine neuen Werte');
end;

procedure TDpccIdeCheckTests.RestoreKeepsForeignChange;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
begin
  mInput := Delphi13;
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvokeDelay, '500');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  Assert.AreEqual('-1', ValueOf(mInput, cPas, TDpccIdeCheck.cAutoInvokeDelay), 'dpcc hat -1 gesetzt');
  // Der Nutzer stellt die Verzögerung danach selbst auf 200.
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvokeDelay, '200');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.IsFalse(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvokeDelay, mWrite), 'fremd geändert: nicht schreiben');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoInvokeDelay, mPlan.KeptNames), 'als belassen gemeldet');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('200', ValueOf(mInput, cPas, TDpccIdeCheck.cAutoInvokeDelay), 'Wert des Nutzers bleibt');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen trotzdem');
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'fremd geändert, belassen: Auto Invoke Delay'), mPlan.LogLine);
end;

procedure TDpccIdeCheckTests.Delphi12DpccUsesExistingKeys;
const
  cNames: array[0..2] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cToolTipWatches);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mResult: TDpccIdeCheckResult;
  mName: string;
begin
  mInput := Delphi12;
  // Im Code-Insight-Dialog der IDE dpcc gewählt, dpcc war aus. Borland.EditOptions.Pascal gibt es (leer); seit CI-OPT
  // A gehört er unter 23.0 nicht mehr dazu: Delphi 12 liest für dpcc den Satz von DelphiLSP (GetOptionSetName).
  mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mInput.Dpcc.Enabled := False;
  mInput.AddKey(cPas);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'nur der Satz von DelphiLSP');
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cLsp, mResult.ActiveKey, 'geprüft wird der Satz von DelphiLSP');
  Assert.IsFalse(mResult.ActiveKeyMissing, 'Schlüssel da');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'Betriebsart dpcc');
  Assert.IsTrue(mPlan.Enabled and mPlan.EnabledChanged, 'Plugin an');
  // Delphi 12 seit 03.12.2026: Der Anbieter dpcc geht zurück auf DelphiLSP (ohne Merker), dpcc stellt dort Auto
  // Invoke und Auto Code Parameters aus.
  Assert.IsTrue(mPlan.ProviderChanged, 'Anbieter zurück auf DelphiLSP');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Anbieter DelphiLSP');
  // Werte mit passender Vorgabe bzw. schon passend (Verzögerung) bleiben; Programmierhilfe fasst dpcc nicht an.
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe unberührt');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoInvokeDelay, mWrite), '-1 passt');
  for mName in cNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ' am Ort von DelphiLSP');
  end;
  for mName in [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cAutoCodeParameters] do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ' am Ort von DelphiLSP aus');
  end;
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
  Assert.AreEqual(6, Integer(Length(mPlan.Writes)), 'Schreibaktionen');
  Assert.AreEqual(5, Integer(Length(mPlan.MarkerWrites)), 'Merker');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.IsTrue(StartsText('IdeSet 23.0 Code Insight\', mMarker.StoreName), mMarker.StoreName);
    Assert.AreEqual(cLsp, mMarker.Key, mMarker.Name + ': Ort');
    if SameText(mMarker.Name, TDpccIdeCheck.cAutoInvoke) then
    begin
      Assert.IsFalse(mMarker.OriginalExists, mMarker.Name + ': fehlte davor');
    end
    else
    begin
      Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), mMarker.Name + ': davor True');
    end;
  end;
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'gesetzt: Auto Invoke, Auto Code Parameters, Help Insight, ' +
    'Declaration Information, ToolTip Watches'), mPlan.LogLine);
  Assert.AreEqual(0, Integer(Length(mPlan.CleanedNames)), 'nichts aufzuräumen');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'danach passt alles: ' + mResult.Report);
  Assert.AreEqual(cLsp, string.Join(',', mResult.CheckedKeys), 'geprüfter Ort');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'Gegenprüfung: nichts');
  // Delphi 13 mit denselben Orten bleibt bei beiden (gemessen: Delphi 13 liest für dpcc Borland.EditOptions.Pascal).
  mInput := Delphi13Keys([cLsp, cPas]);
  Assert.AreEqual(cPas + ',' + cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'Delphi 13: beide');
end;

procedure TDpccIdeCheckTests.Delphi12DpccUsesExistingKeysOnly;
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mValue: TDpccIdeRegValue;
begin
  // Unter Delphi 12 gilt immer der Satz von DelphiLSP, auch wenn es nur Borland.EditOptions.Pascal gibt.
  mInput := Delphi12Keys([cPas]);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'nur Pascal da: trotzdem DelphiLSP');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight im Satz von DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Pascal');
  // Keiner da: der Satz von DelphiLSP.
  mInput := Delphi12Keys([]);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'keiner da');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight im Satz von DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'kein Pascal');
  // Beide da: nur DelphiLSP gesetzt, Pascal unberührt; Aus stellt alles wieder her.
  mInput := Delphi12Keys([cLsp, cPas]);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'beide da: DelphiLSP');
  mBefore := mInput;
  mBefore.Values := Copy(mInput.Values);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'False'), 'DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'Pascal unberührt');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cHelpInsight), 'Pascal danach unverändert');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'DelphiLSP danach');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(0, Integer(Length(mPlan.CleanedNames)), 'nichts als alter Ort aufgeräumt');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cHelpInsight, mPlan.RestoredNames), 'zurückgedreht');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mBefore.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), mValue.Key + '\' + mValue.Name);
  end;
end;

procedure TDpccIdeCheckTests.Delphi12BackToLspRestoresLspKey;
const
  cNames: array[0..2] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cToolTipWatches);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mPass: Integer;
  mTrigger: TDpccIdeContextTrigger;
  mName: string;
begin
  // 0: Hauptschalter aus; 1: Neustart mit gespeicherter Betriebsart Aus. Delphi 12 seit 03.12.2026: Durchgang 1 war
  // „DelphiLSP im Code-Insight-Dialog der IDE“; das lässt Plugin jetzt stehen (Delphi12ProviderChoice).
  for mPass := 0 to 1 do
  begin
    mInput := Delphi12;
    TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
    Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'dpcc hat Help Insight aus');
    if mPass = 0 then
    begin
      mTrigger := TDpccIdeContextTrigger.MasterOff;
    end
    else
    begin
      mTrigger := TDpccIdeContextTrigger.Start;
      mInput.Dpcc.Enabled := False;
    end;
    mPlan := TDpccIdeContext.Plan(mInput, mTrigger);
    Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart IDE, Durchgang ' + IntToStr(mPass));
    for mName in cNames do
    begin
      Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite), mName + ': zurück am Ort von DelphiLSP');
      Assert.IsFalse(mWrite.Delete, mName + ': geschrieben, nicht gelöscht');
      Assert.AreEqual('True', mWrite.Value, mName + ': Wert davor');
      Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
    end;
    Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
    Assert.AreEqual(0, Integer(Length(mPlan.CleanedNames)), 'nichts aufzuräumen');
    // Delphi 12 seit 03.12.2026: Der Anbieter blieb DelphiLSP, nichts zurückzustellen.
    Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter unberührt');
    mPlan.ApplyTo(mInput);
    Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'DelphiLSP');
    for mName in cNames do
    begin
      Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), mName + ': wie vorher');
    end;
    Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
    Assert.IsFalse(mInput.HasKey(cPas), 'kein Borland.EditOptions.Pascal angelegt');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, mTrigger).HasChanges, 'danach nichts mehr zu tun');
  end;
end;

procedure TDpccIdeCheckTests.Delphi12OldPascalMarkersAreCleanedUp;
const
  cNames: array[0..2] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cToolTipWatches);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mName: string;
begin
  // Betriebsart Plugin: Borland.EditOptions.Pascal ist unter 23.0 kein Ort der Betriebsart dpcc mehr (CI-OPT A). Die
  // alten Merker dort werden an ihrem Ort zurückgedreht (von dpcc ohne Wert davor angelegte Werte gelöscht) und als
  // „aufgeräumt (alter Ort)“ gemeldet; gesetzt wird der Satz von DelphiLSP.
  mInput := Delphi12WithOldMarkers;
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'nur DelphiLSP');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'Betriebsart dpcc');
  for mName in cNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ': am Ort von DelphiLSP gesetzt');
    Assert.IsTrue(HasWrite(mPlan, cPas, mName, mWrite) and mWrite.Delete, mName + ': an Pascal gelöscht');
    Assert.IsTrue(mInput.TryGetMarker(cPas, mName, mOld), mName + ': alter Merker');
    Assert.IsTrue(MatchText(mOld.StoreName, mPlan.MarkerDeletes), mName + ': alter Merker entfällt');
    Assert.IsTrue(MatchText(mName, mPlan.CleanedNames), mName + ': aufgeräumt');
  end;
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'aufgeräumt (alter Ort)'), mPlan.LogLine);
  // Delphi 12 seit 03.12.2026: dazu Auto Invoke und Auto Code Parameters aus; der Anbieter zurück auf DelphiLSP, sein
  // Merker entfällt.
  Assert.AreEqual(5, Integer(Length(mPlan.MarkerWrites)), 'neue Merker nur am Ort von DelphiLSP');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.AreEqual(cLsp, mMarker.Key, mMarker.Name + ': neuer Merker am Ort von DelphiLSP');
    Assert.IsTrue(SameText(mMarker.Name, TDpccIdeCheck.cAutoInvoke) or
      (mMarker.OriginalExists and (mMarker.Original = 'True')), mMarker.Name + ': davor True');
  end;
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Anbieter zurück auf DelphiLSP');
  Assert.IsTrue(mInput.TryGetMarker(cSrc, TDpccIdeCheck.cProviderValue, mOld) and
    MatchText(mOld.StoreName, mPlan.MarkerDeletes), 'Merker des Anbieters entfällt');
  mPlan.ApplyTo(mInput);
  for mName in cNames do
  begin
    Assert.AreEqual('<fehlt>', ValueOf(mInput, cPas, mName), mName + ': an Pascal wieder ohne Wert');
  end;
  Assert.AreEqual(5, Integer(Length(mInput.Markers)), 'fünf Merker am Ort von DelphiLSP, keiner für den Anbieter');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'danach nichts mehr');
  // Zurück zu DelphiLSP: am Ort von DelphiLSP wieder die Werte des Nutzers, keine Merker.
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  for mName in cNames do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), mName + ': am Ort von DelphiLSP zurück');
  end;
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');

  // Betriebsart Aus mit den alten Merkern: Pascal zurückgedreht, der Ort von DelphiLSP unberührt. Delphi 12 seit
  // 03.12.2026: ausdrücklich gespeichert Aus (ein gespeichertes Plugin bliebe mit DelphiLSP Plugin).
  mInput := Delphi12WithOldMarkers;
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mInput.Dpcc.Enabled := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart IDE');
  Assert.IsFalse(WritesAt(mPlan, cLsp), 'Ort von DelphiLSP unberührt');
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite) and mWrite.Delete, 'Pascal zurückgedreht');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');

  // Vom Nutzer an Pascal geänderter Wert: bleibt (auch in der Betriebsart Plugin), nur der Merker entfällt.
  mInput := Delphi12WithOldMarkers;
  mInput.SetValue(cPas, TDpccIdeCheck.cHelpInsight, 'True');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsFalse(HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite), 'Wert des Nutzers bleibt');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cHelpInsight, mPlan.KeptNames), 'als belassen gemeldet');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cHelpInsight), 'wie vom Nutzer gesetzt');
  Assert.IsFalse(mInput.TryGetMarker(cPas, TDpccIdeCheck.cHelpInsight, mOld), 'alter Merker entfällt');
end;

procedure TDpccIdeCheckTests.MarkerOutsideDpccKeysIsCleanedUp(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mForeign: string;
begin
  if ABaseKey = cBase12 then
  begin
    mInput := Delphi12Keys([cLsp, cPas]);
  end
  else
  begin
    mInput := Delphi13Keys([cLsp, cPas]);
  end;
  mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  // Ort eines anderen Anbieters unter Code Insight: nie ein Ort der Betriebsart dpcc.
  mForeign := TDpccIdeCheck.ProviderKey('Acme.Insight');
  mInput.SetValue(mForeign, TDpccIdeCheck.cHelpInsight, 'False');
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(ABaseKey, TDpccIdeContext.MarkerName(ABaseKey, mForeign,
    TDpccIdeCheck.cHelpInsight), 'False'#9'=True', mMarker), 'Merker am fremden Ort');
  mInput.Markers := [mMarker];
  // Delphi 12 (CI-OPT A): nur der Satz von DelphiLSP; Delphi 13: beide vorhandenen.
  if ABaseKey = cBase12 then
  begin
    Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'fremder Ort gehört nicht dazu');
  end
  else
  begin
    Assert.AreEqual(cPas + ',' + cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)),
      'fremder Ort gehört nicht dazu');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'Betriebsart dpcc');
  Assert.IsTrue(HasWrite(mPlan, mForeign, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'True') and
    not mWrite.Delete, 'an seinem eigenen Ort zurückgedreht');
  Assert.AreEqual(TDpccIdeCheck.cHelpInsight, string.Join(',', mPlan.CleanedNames), 'aufgeräumt');
  Assert.IsTrue(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), 'Merker entfällt');
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'aufgeräumt (alter Ort): Help Insight'), mPlan.LogLine);
  // Die Orte der Betriebsart dpcc werden trotzdem gesetzt.
  Assert.IsTrue((ABaseKey = cBase13) = (HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite) and
    (mWrite.Value = 'False')), 'Pascal nur unter Delphi 13');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'False'), 'DelphiLSP');
end;

procedure TDpccIdeCheckTests.TooltipOffRestoresOnlyItsSwitches;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
begin
  mInput := Delphi13;
  mInput.SetValue(cPas, TDpccIdeCheck.cHelpInsight, 'True');
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvokeDelay, '100');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  mInput.Dpcc.HoverTooltip := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'bleibt dpcc');
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight zurück');
  Assert.AreEqual('True', mWrite.Value);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cDeclarationInformation, mWrite), 'Declaration zurück');
  Assert.IsFalse(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvokeDelay, mWrite), 'Verzögerung bleibt -1');
  Assert.IsFalse(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter bleibt');
end;

procedure TDpccIdeCheckTests.PlanIsIdempotent;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mTrigger: TDpccIdeContextTrigger;
begin
  for mTrigger := Low(TDpccIdeContextTrigger) to High(TDpccIdeContextTrigger) do
  begin
    mInput := Delphi12;
    mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
    TDpccIdeContext.Plan(mInput, mTrigger).ApplyTo(mInput);
    mPlan := TDpccIdeContext.Plan(mInput, mTrigger);
    Assert.IsFalse(mPlan.HasChanges, 'Anlass ' + IntToStr(Ord(mTrigger)) + ': ' + mPlan.LogLine);
    Assert.IsTrue(ContainsText(mPlan.LogLine, 'nichts zu ändern'), mPlan.LogLine);
  end;
end;

procedure TDpccIdeCheckTests.ProviderLostAtStartGivesNotice;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
begin
  mInput := Delphi13;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  // Die IDE hat ihre Wahl beim Beenden zurückgeschrieben.
  mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart IDE');
  Assert.IsFalse(mPlan.Enabled, 'dpcc aus');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'nicht mehr dpcc'), mPlan.Notice);
  Assert.IsTrue(MatchText(TDpccIdeCheck.cProviderValue, mPlan.KeptNames), 'Anbieter nicht überschrieben');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cDeclarationInformation, mPlan.RestoredNames), 'Schalter zurück');
end;

procedure TDpccIdeCheckTests.LegacyMarkers;
var
  mMarker: TDpccIdeMarker;
begin
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase13,
    'IdeHelpInsightDisabled 37.0 Borland.EditOptions.Borland.CodeInsight.LSP.Pascal', 1, mMarker), 'mit Ort');
  Assert.AreEqual(cLsp, mMarker.Key);
  Assert.AreEqual(TDpccIdeCheck.cHelpInsight, mMarker.Name);
  Assert.AreEqual('False', mMarker.Written);
  Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), 'davor an');
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase12, 'IdeTooltipWatchesDisabled 23.0 Borland.EditOptions.Pascal',
    1, mMarker), 'Delphi 12');
  Assert.AreEqual(cPas, mMarker.Key);
  Assert.AreEqual(TDpccIdeCheck.cToolTipWatches, mMarker.Name);
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cBase12,
    'IdeHelpInsightDisabled 37.0 Borland.EditOptions.Pascal', 1, mMarker), 'andere Version');
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cBase13,
    'IdeHelpInsightDisabled 37.0 Borland.EditOptions.Pascal', 0, mMarker), 'Wert 0');
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase13, 'IdeHelpInsightDisabled', 1, mMarker),
    'ohne Version ab Delphi 13');
  Assert.AreEqual(cLsp, mMarker.Key, 'Ort von DelphiLSP');
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cBase12, 'IdeHelpInsightDisabled', 1, mMarker),
    'ohne Version nicht unter Delphi 12');
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cBase13, 'IdeStructureDisabled 37.0 Editor', 1, mMarker),
    'fremder Merker');
end;

procedure TDpccIdeCheckTests.LegacyMarkerIsRestoredAtStart;
var
  mInput: TDpccIdeCheckInput;
  mMarker: TDpccIdeMarker;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
begin
  mInput := Delphi13;
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase13,
    'IdeHelpInsightDisabled 37.0 Borland.EditOptions.Borland.CodeInsight.LSP.Pascal', 1, mMarker));
  mInput.Markers := [mMarker];
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight zurück');
  Assert.AreEqual('True', mWrite.Value);
  Assert.IsTrue(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), 'alter Merker entfällt');
end;

procedure TDpccIdeCheckTests.MarkerRoundTrip;
var
  mMarker, mBack: TDpccIdeMarker;
begin
  mMarker := Default(TDpccIdeMarker);
  mMarker.Key := cPas;
  mMarker.Name := TDpccIdeCheck.cAutoInvokeDelay;
  mMarker.Written := '-1';
  mMarker.OriginalExists := True;
  mMarker.Original := '500';
  mMarker.StoreName := TDpccIdeContext.MarkerName(cBase13, mMarker.Key, mMarker.Name);
  Assert.AreEqual('IdeSet 37.0 Code Insight\Borland.EditOptions.Pascal\Auto Invoke Delay', mMarker.StoreName);
  Assert.AreEqual('-1'#9'=500', TDpccIdeContext.EncodeMarker(mMarker));
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cBase13, mMarker.StoreName, TDpccIdeContext.EncodeMarker(mMarker),
    mBack), 'lesbar');
  Assert.AreEqual(mMarker.Key, mBack.Key);
  Assert.AreEqual(mMarker.Name, mBack.Name);
  Assert.AreEqual('-1', mBack.Written);
  Assert.IsTrue(mBack.OriginalExists and (mBack.Original = '500'), 'Wert davor');
  // Ohne Wert davor, Anbieter mit Punkt im Namen.
  mMarker.Key := cSrc;
  mMarker.Name := TDpccIdeCheck.cProviderValue;
  mMarker.Written := TDpccIdeCheck.cDpccId;
  mMarker.OriginalExists := False;
  mMarker.Original := '';
  mMarker.StoreName := TDpccIdeContext.MarkerName(cBase12, mMarker.Key, mMarker.Name);
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cBase12, mMarker.StoreName, TDpccIdeContext.EncodeMarker(mMarker),
    mBack), 'ohne Wert davor');
  Assert.AreEqual(cSrc, mBack.Key);
  Assert.AreEqual(TDpccIdeCheck.cProviderValue, mBack.Name);
  Assert.IsFalse(mBack.OriginalExists, 'kein Wert davor');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cBase13, mMarker.StoreName, TDpccIdeContext.EncodeMarker(mMarker),
    mBack), 'andere Version');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cBase12, mMarker.StoreName, 'kaputt', mBack), 'ohne Tab');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cBase12, mMarker.StoreName, 'x'#9'?', mBack), 'unbekannter Inhalt');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cBase12, 'HoverTooltip', 'x'#9'-', mBack), 'kein Merker');
end;

procedure TDpccIdeCheckTests.MatchesUsesIdeDefaults;
var
  mValue: TDpccIdeRegValue;
begin
  mValue := Default(TDpccIdeRegValue);
  Assert.IsTrue(TDpccIdeContext.Matches(False, mValue, 'True', TDpccIdeValueKind.Flag), 'Schalter fehlt = an');
  Assert.IsFalse(TDpccIdeContext.Matches(False, mValue, 'False', TDpccIdeValueKind.Flag), 'fehlt ist nicht aus');
  Assert.IsTrue(TDpccIdeContext.Matches(False, mValue, '-1', TDpccIdeValueKind.Number), 'Verzögerung fehlt = -1');
  Assert.IsTrue(TDpccIdeContext.Matches(False, mValue, TDpccIdeCheck.cDelphiLspId, TDpccIdeValueKind.Text),
    'Anbieter fehlt = DelphiLSP');
  mValue.Value := '-5';
  Assert.IsTrue(TDpccIdeContext.Matches(True, mValue, '-1', TDpccIdeValueKind.Number), 'unter 0 = aus');
  mValue.Value := '0';
  Assert.IsFalse(TDpccIdeContext.Matches(True, mValue, '-1', TDpccIdeValueKind.Number), '0 = sofort');
  mValue.Value := 'false';
  Assert.IsTrue(TDpccIdeContext.Matches(True, mValue, 'False', TDpccIdeValueKind.Flag), 'Groß/klein');
  mValue.Value := '1';
  mValue.IsDword := True;
  Assert.IsTrue(TDpccIdeContext.Matches(True, mValue, 'True', TDpccIdeValueKind.Flag), 'DWORD 1');
  mValue.IsDword := False;
  mValue.Value := 'dpcc.codeinsight';
  Assert.IsTrue(TDpccIdeContext.Matches(True, mValue, TDpccIdeCheck.cDpccId, TDpccIdeValueKind.Text), 'Anbieter');
end;

procedure TDpccIdeCheckTests.ErrorInsightAndProviderHint;
var
  mInput: TDpccIdeCheckInput;
  mResult: TDpccIdeCheckResult;
begin
  mInput := Delphi12;
  mInput.Dpcc.Enabled := False;
  mInput.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual('Error Insight', string.Join(',', mResult.DeviationNames), 'Error Insight aus');
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mInput.Dpcc.Enabled := True;
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(Ord(TDpccIdeProvider.Dpcc), Ord(mResult.Provider), 'Anbieter');
  Assert.IsTrue(CountOf(mResult, TDpccIdeSeverity.Hint) >= 1, 'Hinweis zum Anbieter');
  Assert.IsFalse(MatchText('Error Insight', mResult.DeviationNames), 'Error Insight zählt dann nicht');
  Assert.AreEqual(Ord(TDpccIdeProvider.Other), Ord(TDpccIdeCheck.ProviderOf('Acme.Insight')), 'anderer');
  Assert.AreEqual(Ord(TDpccIdeProvider.Unknown), Ord(TDpccIdeCheck.ProviderOf('  ')), 'leer');
  Assert.AreEqual(TDpccIdeCheck.cCodeInsightRoot + '\Borland.EditOptions.Acme.Insight',
    TDpccIdeCheck.ProviderKey('Acme.Insight'), 'Ort eines anderen Anbieters');
end;

procedure TDpccIdeCheckTests.StatusAndLogLines;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mStatus: string;
begin
  mInput := Delphi13;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc aus', mPlan.LogLine),
    mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart IDE: Anbieter DelphiLSP, dpcc ist aus.', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Von dpcc gesetzt: nichts'), mStatus);
  Assert.IsTrue(ContainsText(mStatus, '1 Abweichung: Auto Code Completions'), mStatus);
  // Hauptschalter an, Anbieter umgestellt, aber noch nicht neu gestartet.
  mInput.Dpcc.Enabled := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(StartsText('IDE-Kontext (Hauptschalter an): Borland.CodeInsight.LSP.Pascal → dpcc an', mPlan.LogLine),
    mPlan.LogLine);
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'wirkt nach dem Neustart'), mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart dpcc', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Von dpcc gesetzt: Insight Manager, Declaration Information'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode dpcc', mStatus), mStatus);
end;

procedure TDpccIdeCheckTests.AutoInvokeIsSetAndRestored;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mFound: Boolean;
begin
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.CodeInsightValueNames), 'wird gelesen');
  Assert.AreEqual('Auto Invoke', TDpccIdeCheck.cAutoInvoke, 'Name des Werts in der Registry');
  // Fehlt der Wert, gilt die Vorgabe der IDE (an): nichts zu schreiben.
  mInput := Delphi13;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsFalse(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvoke, mWrite), 'Vorgabe passt');
  // Aus unter Borland.EditOptions.Pascal (unter 37.0 ein Ort der Betriebsart dpcc): setzen, mit Merker und Wert davor.
  mInput := Delphi13;
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvoke, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvoke, mWrite), 'Auto Invoke gesetzt');
  Assert.AreEqual('True', mWrite.Value);
  Assert.IsFalse(mWrite.Delete, 'geschrieben, nicht gelöscht');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoInvoke, mPlan.SetNames), 'als gesetzt gemeldet');
  Assert.IsTrue(ContainsText(mPlan.LogLine, TDpccIdeCheck.cAutoInvoke), mPlan.LogLine);
  mFound := False;
  for mMarker in mPlan.MarkerWrites do
  begin
    if SameText(mMarker.Name, TDpccIdeCheck.cAutoInvoke) then
    begin
      mFound := True;
      Assert.AreEqual(cPas, mMarker.Key, 'Ort des Merkers');
      Assert.AreEqual('True', mMarker.Written, 'geschrieben');
      Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'False'), 'Wert davor');
      Assert.AreEqual('IdeSet 37.0 Code Insight\Borland.EditOptions.Pascal\Auto Invoke', mMarker.StoreName);
    end;
  end;
  Assert.IsTrue(mFound, 'Merker für Auto Invoke');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cAutoInvoke), 'danach an');
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'danach passt alles');
  // Gegenprüfung nach OK: nichts mehr zu tun.
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'idempotent');
  // Die IDE schreibt ihren Stand zurück (Auto Invoke wieder False): die Gegenprüfung setzt ihn erneut, der Merker
  // behält den Wert vor der ersten Änderung.
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvoke, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvoke, mWrite) and (mWrite.Value = 'True'),
    'erneut gesetzt');
  mPlan.ApplyTo(mInput);
  // Hauptschalter aus: zurück auf False, Merker entfällt.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cAutoInvoke, mWrite), 'zurückgedreht');
  Assert.AreEqual('False', mWrite.Value, 'Wert davor');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoInvoke, mPlan.RestoredNames), 'als zurückgedreht gemeldet');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cPas, TDpccIdeCheck.cAutoInvoke), 'wie vorher');
  Assert.IsFalse(mInput.TryGetMarker(cPas, TDpccIdeCheck.cAutoInvoke, mMarker), 'Merker entfallen');
end;

procedure TDpccIdeCheckTests.AutoInvokeOnlyCheckedUnderDelphiLsp;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mResult: TDpccIdeCheckResult;
  mWrite: TDpccIdeWrite;
begin
  mInput := Delphi12;
  // Delphi 12 seit 03.12.2026: Betriebsart Aus (ein gespeichertes Plugin bliebe mit DelphiLSP Plugin).
  mInput.Dpcc.Enabled := False;
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Betriebsart IDE');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoInvoke, mWrite), 'unter DelphiLSP nichts schreiben');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts zu schreiben');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual('Auto Invoke', string.Join(',', mResult.DeviationNames), 'nur Protokoll: Abweichung');
  Assert.IsTrue(ContainsText(mResult.LogLine, '1 Abweichung: Auto Invoke'), mResult.LogLine);
end;

procedure TDpccIdeCheckTests.AutoInvokeCaptions;
var
  mInput: TDpccIdeCheckInput;
  mResult: TDpccIdeCheckResult;
  mFinding: TDpccIdeFinding;
  mCompletions, mInvoke: string;
begin
  mInput := Delphi12;
  mInput.Dpcc.Enabled := False;
  mResult := TDpccIdeCheck.Evaluate(mInput);
  mCompletions := '';
  mInvoke := '';
  for mFinding in mResult.Findings do
  begin
    if SameText(mFinding.ValueName, TDpccIdeCheck.cAutoCodeCompletions) then
    begin
      mCompletions := mFinding.Caption;
    end
    else if SameText(mFinding.ValueName, TDpccIdeCheck.cAutoInvoke) then
    begin
      mInvoke := mFinding.Caption;
    end;
  end;
  Assert.AreEqual('Programmierhilfe', mCompletions, 'Auto Code Completions (de)');
  Assert.AreEqual('Automatisch aufrufen', mInvoke, 'Auto Invoke (de)');
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mResult := TDpccIdeCheck.Evaluate(mInput);
  for mFinding in mResult.Findings do
  begin
    if SameText(mFinding.ValueName, TDpccIdeCheck.cAutoCodeCompletions) then
    begin
      Assert.AreEqual('Code completion', mFinding.Caption, 'Auto Code Completions (en)');
    end
    else if SameText(mFinding.ValueName, TDpccIdeCheck.cAutoInvoke) then
    begin
      Assert.AreEqual('Auto invoke', mFinding.Caption, 'Auto Invoke (en)');
    end;
  end;
end;

/// <summary>Gespeicherte Betriebsart Server (Hauptschalter aus, eigene Fenster aus).</summary>
function ServerState: TDpccIdeDpccState;
begin
  Result := State(False, True, True);
  Result.Mode := TDpccOperatingMode.Server;
end;

/// <summary>Delphi 12 bzw. 13 (ABaseKey) mit beiden Orten, Anbieter AProvider ('' = kein Wert) und dpcc-Stand
/// AState.</summary>
function WithProvider(const ABaseKey, AProvider: string; const AState: TDpccIdeDpccState): TDpccIdeCheckInput;
begin
  Result := Delphi13Keys([cLsp, cPas]);
  Result.BaseKey := ABaseKey;
  Result.RemoveValue(cSrc, TDpccIdeCheck.cProviderValue);
  Result.ProviderId := AProvider;
  if AProvider <> '' then
  begin
    Result.SetValue(cSrc, TDpccIdeCheck.cProviderValue, AProvider);
  end;
  Result.Dpcc := AState;
end;

procedure TDpccIdeCheckTests.ServerModeAtStart(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mProvider: string;
begin
  // DelphiLSP gewählt und ohne Anbieterwert (Vorgabe der IDE = DelphiLSP): Server bleibt, nichts zu tun.
  for mProvider in [TDpccIdeCheck.cDelphiLspId, ''] do
  begin
    mInput := WithProvider(ABaseKey, mProvider, ServerState);
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server: "' + mProvider + '"');
    Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Code Insight der IDE');
    Assert.IsFalse(mPlan.Enabled, 'eigene Fenster aus');
    Assert.IsFalse(mPlan.OperatingModeChanged, 'nicht geändert');
    Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts zu schreiben');
    Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt');
    Assert.IsFalse(mPlan.HasChanges, mPlan.LogLine);
    Assert.IsTrue(ContainsText(mPlan.LogLine, 'Betriebsart Server'), mPlan.LogLine);
  end;
  // dpcc als Anbieter (im Dialog der IDE gewählt): Plugin.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDpccId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'dpcc → Plugin');
  Assert.IsTrue(mPlan.Enabled and mPlan.OperatingModeChanged, 'Plugin an');
  // Ein anderer Anbieter: Aus, mit Hinweis.
  mInput := WithProvider(ABaseKey, 'Borland.CodeInsight.Pascal', ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter → Aus');
  Assert.IsTrue(mPlan.OperatingModeChanged, 'geändert');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'anderer Code-Insight-Anbieter'), mPlan.Notice);
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter nicht angefasst');
  // Plugin mit DelphiLSP: unter Delphi 13 wie früher Aus; Delphi 12 seit 03.12.2026: bleibt Plugin.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  if ABaseKey = cBase12 then
  begin
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Delphi 12: Plugin mit DelphiLSP bleibt');
  end
  else
  begin
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Plugin mit DelphiLSP → Aus');
  end;
end;

procedure TDpccIdeCheckTests.ServerOnFromEachMode;
var
  mInput: TDpccIdeCheckInput;
  mPlan, mOff: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  // Aus Plugin: vorher ein anderer Anbieter (Merker nennt ihn), dpcc hat auf sich gestellt und Schalter gesetzt.
  mInput := WithProvider(cBase13, 'Acme.Insight', State(True, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, 'Plugin: Anbieter dpcc');
  Assert.IsTrue(Length(mInput.Markers) > 1, 'Merker');
  // Zum Vergleich: Aus ginge zum gemerkten Anbieter zurück.
  mOff := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual('Acme.Insight', mOff.ProviderAfter, 'Aus: gemerkter Anbieter');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsFalse(mPlan.Enabled, 'eigene Fenster aus');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter geschrieben');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mWrite.Value, 'Server: immer DelphiLSP');
  Assert.IsTrue(mPlan.ProviderChanged, 'Anbieter gewechselt');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cHelpInsight, mPlan.RestoredNames), 'Schalter zurück');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Neustart'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'dpcc.LspServer.exe'), mPlan.Notice);
  Assert.IsTrue(StartsText('IDE-Kontext (Betriebsart Server)', mPlan.LogLine), mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'Help Insight wieder an');
  // Declaration Information braucht auch der Server, seit Schritt 3b ebenso Help Insight und ToolTip Watches: am Ort
  // von DelphiLSP True, die Merker bleiben mit dem Wert vor dem ersten Eingriff für den Rückweg mit Aus; alle anderen
  // Merker (Borland.EditOptions.Pascal, Anbieter) entfallen.
  Assert.AreEqual(3, Integer(Length(mInput.Markers)), 'nur die Merker für den Server');
  for mName in [TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mMarker), mName + ': Merker am Ort von DelphiLSP');
    Assert.AreEqual('True', mMarker.Written, mName + ': geschrieben');
    Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), mName + ': Wert vor dem ersten Eingriff');
    Assert.AreEqual('True', ValueOf(mInput, cPas, mName), mName + ': an Pascal zurück');
  end;
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation), 'Declaration Information an');
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cDeclarationInformation), 'an Pascal zurück');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  // Aus Aus (DelphiLSP): nichts zu schreiben, wirkt beim nächsten Serverstart der IDE.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(mPlan.OperatingModeChanged, 'geändert');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts an der IDE');
  Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'nächsten Start'), mPlan.Notice);
  // Aus einem anderen Anbieter: DelphiLSP.
  mInput := WithProvider(cBase13, 'Acme.Insight', State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter geschrieben');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mWrite.Value, 'DelphiLSP');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Neustart'), mPlan.Notice);
end;

procedure TDpccIdeCheckTests.ServerToOffAndPlugin;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
begin
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Aus');
  Assert.IsTrue(mPlan.OperatingModeChanged, 'geändert');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'nichts an der IDE');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'originale DelphiLSP'), mPlan.Notice);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin');
  Assert.IsTrue(mPlan.Enabled, 'eigene Fenster an');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter');
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mWrite.Value, 'dpcc');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Neustart'), mPlan.Notice);
end;

procedure TDpccIdeCheckTests.ProviderChoiceInDialog;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
begin
  // Wie TDpccIdeInsightSwitch.ProviderChosen: Start mit dem gewählten Anbieter als Vorgabe.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'dpcc gewählt → Plugin');
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter unter Plugin → Aus');
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'DelphiLSP unter Server → Server');
end;

procedure TDpccIdeCheckTests.ServerStatusLines;
var
  mInput: TDpccIdeCheckInput;
  mStatus: string;
begin
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server: Die IDE startet dpcc.LspServer.exe', mStatus), mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'nächsten Start'), 'kein Wechsel offen: ' + mStatus);
  // Server gewählt, aber dpcc noch Anbieter bis zum Neustart.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, ServerState);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(ContainsText(mStatus, 'erst dann übernimmt dpcc.LspServer.exe'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Server: the IDE starts dpcc.LspServer.exe', mStatus), mStatus);
end;

const
  /// <summary>Die vier Code-Insight-Optionen, ohne die die IDE den Server nicht fragt (die ersten vier von
  /// ServerTargets; seit Schritt 3b folgen dort Help Insight und ToolTip Watches, siehe cTooltipNames).</summary>
  cServerNames: array[0..3] of string = (TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoInvoke,
    TDpccIdeCheck.cAutoCodeParameters, TDpccIdeCheck.cDeclarationInformation);

/// <summary>Eigene Kopie: Dynamische Arrays teilen sich sonst die Elemente (SetValue ändert an Ort und Stelle).
/// </summary>
function Clone(const AInput: TDpccIdeCheckInput): TDpccIdeCheckInput;
begin
  Result := AInput;
  Result.Values := Copy(AInput.Values);
  Result.Keys := Copy(AInput.Keys);
  Result.Markers := Copy(AInput.Markers);
end;

/// <summary>Merker von ABaseKey aus Ort, Wertname und Inhalt, wie er unter HKCU\Software\dpcc\IdePlugin steht.
/// </summary>
function MarkerAt(const ABaseKey, AKey, AName, AText: string): TDpccIdeMarker;
begin
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(ABaseKey, TDpccIdeContext.MarkerName(ABaseKey, AKey, AName), AText,
    Result), 'Merker ' + AName);
end;

/// <summary>Schreibt der Plan einen Merker für AKey\AName?</summary>
function HasMarkerWrite(const APlan: TDpccIdeContextPlan; const AKey, AName: string;
  out AMarker: TDpccIdeMarker): Boolean;
var
  mMarker: TDpccIdeMarker;
begin
  for mMarker in APlan.MarkerWrites do
  begin
    if SameText(mMarker.Key, AKey) and SameText(mMarker.Name, AName) then
    begin
      AMarker := mMarker;
      Exit(True);
    end;
  end;
  AMarker := Default(TDpccIdeMarker);
  Result := False;
end;

/// <summary>Stand des Nutzers unter Delphi 12 (aus der Registry gelesen): Betriebsart Plugin, Anbieter dpcc, nur der
/// Ort von DelphiLSP; dpcc hatte dort Auto Code Completions und Auto Code Parameters auf True (vorher False) und Help
/// Insight, Declaration Information und ToolTip Watches auf False (vorher True) gestellt. Auto Invoke fehlt (an).
/// </summary>
function UserDelphi12: TDpccIdeCheckInput;
begin
  Result := Delphi12;
  Result.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  Result.ProviderId := TDpccIdeCheck.cDpccId;
  Result.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cToolTipWatches, 'False');
  Result.Markers := [
    MarkerAt(cBase12, cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId + #9'=' + TDpccIdeCheck.cDelphiLspId),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeParameters, 'True'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cHelpInsight, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cDeclarationInformation, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cToolTipWatches, 'False'#9'=True')];
end;

/// <summary>Stand des Nutzers unter Delphi 13 (aus der Registry gelesen): Betriebsart Plugin, Anbieter dpcc, beide
/// Orte; Merker nur für den Anbieter und Declaration Information an Borland.EditOptions.Pascal (False, vorher True).
/// Am Ort von DelphiLSP steht Declaration Information ohne Merker auf False (Wert des Nutzers).</summary>
function UserDelphi13: TDpccIdeCheckInput;
begin
  Result := Delphi13;
  Result.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  Result.ProviderId := TDpccIdeCheck.cDpccId;
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True');
  Result.SetValue(cPas, TDpccIdeCheck.cDeclarationInformation, 'False');
  Result.Markers := [
    MarkerAt(cBase13, cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId + #9'=' + TDpccIdeCheck.cDelphiLspId),
    MarkerAt(cBase13, cPas, TDpccIdeCheck.cDeclarationInformation, 'False'#9'=True')];
end;

/// <summary>Delphi 12, Betriebsart Aus (DelphiLSP); der Nutzer hat die vier Optionen für den Server selbst aus.
/// </summary>
function OffWithServerOptionsOff: TDpccIdeCheckInput;
var
  mName: string;
begin
  Result := Delphi12;
  Result.Dpcc := State(False, True, True);
  for mName in cServerNames do
  begin
    Result.SetValue(cLsp, mName, 'False');
  end;
end;

procedure TDpccIdeCheckTests.ServerFromOffSetsInsightOptions;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  mInput := OffWithServerOptionsOff;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Code Insight der IDE');
  Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt DelphiLSP');
  Assert.AreEqual(4, Integer(Length(mPlan.Writes)), 'genau die vier Optionen');
  for mName in cServerNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True') and not mWrite.Delete,
      mName + ': am Ort von DelphiLSP True');
  end;
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight unberührt');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cErrorInsight, mWrite), 'Error Insight unberührt');
  Assert.IsFalse(WritesAt(mPlan, cGlobal), 'InsightGlobalOptions unberührt');
  Assert.AreEqual(4, Integer(Length(mPlan.MarkerWrites)), 'je ein Merker');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.AreEqual(cLsp, mMarker.Key, mMarker.Name + ': Ort');
    Assert.AreEqual('True', mMarker.Written, mMarker.Name + ': geschrieben');
    Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'False'), mMarker.Name + ': Wert des Nutzers davor');
    Assert.AreEqual('IdeSet 23.0 ' + cLsp + '\' + mMarker.Name, mMarker.StoreName, 'Name des Merkers');
    Assert.AreEqual('True'#9'=False', TDpccIdeContext.EncodeMarker(mMarker), 'Inhalt des Merkers');
  end;
  Assert.IsTrue(ContainsText(mPlan.Notice, 'nächsten Start des Code-Insight-Servers'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'erst beim nächsten Start von Delphi'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Declaration Information'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.LogLine,
    'gesetzt: Auto Code Completions, Auto Invoke, Auto Code Parameters, Declaration Information'), mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'danach keine Abweichung');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'nächster Start: nichts');
  // Die IDE schreibt beim Beenden ihren Stand aus dem Speicher zurück (dort noch aus): AtExit setzt erneut, der Wert
  // davor bleibt der des Nutzers.
  for mName in cServerNames do
  begin
    mInput.SetValue(cLsp, mName, 'False');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(4, Integer(Length(mPlan.Writes)), 'erneut gesetzt');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'False'), mMarker.Name + ': Wert davor bleibt');
  end;
  // Ohne Schlüssel (Optionen nie gespeichert): Vorgabe der IDE = an, nichts zu schreiben und nichts anzulegen.
  mInput := Delphi13Keys([]);
  mInput.Dpcc := State(False, True, True);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'Vorgabe passt');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.HasKey(cLsp), 'Ort von DelphiLSP nicht angelegt');
end;

procedure TDpccIdeCheckTests.PluginToServerWithUserMarkers;
const
  cShared: array[0..1] of string = (TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoCodeParameters);
  cTooltipSwitches: array[0..1] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches);
var
  mInput, mBack: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mName: string;
begin
  mInput := UserDelphi12;
  // Delphi 12 seit 03.12.2026: Diese Ausgangslage (Anbieter dpcc) ist Altbestand; ein Start in der Betriebsart Plugin
  // stellte den Anbieter zurück auf DelphiLSP (Delphi12PluginPlanAtStart). Hier geht es direkt mit OK nach Server.
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, TDpccIdeContext.Plan(mInput,
    TDpccIdeContextTrigger.Start).ProviderAfter, 'Plugin: Anbieter zurück auf DelphiLSP');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Anbieter DelphiLSP');
  // Beide Betriebsarten wollen True: nicht zurück und wieder vor, Merker unverändert (Wert davor False).
  for mName in cShared do
  begin
    Assert.IsFalse(HasWrite(mPlan, cLsp, mName, mWrite), mName + ': kein Schreiben');
    Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mOld), mName + ': Merker da');
    Assert.IsFalse(MatchText(mOld.StoreName, mPlan.MarkerDeletes), mName + ': Merker bleibt');
    Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker unverändert');
    Assert.IsFalse(MatchText(mName, mPlan.RestoredNames), mName + ': nicht zurückgedreht');
  end;
  // Declaration Information: Plugin aus, Server an. Der Wert davor bleibt der des Nutzers (True), nicht False.
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'True'),
    'Declaration Information True');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker), 'Merker angepasst');
  Assert.AreEqual('True', mMarker.Written, 'geschrieben');
  Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), 'Wert davor: der des Nutzers');
  Assert.IsFalse(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), 'Merker nicht gelöscht');
  // Help Insight und ToolTip Watches (Schritt 3b): Plugin aus, Server an. Wie Declaration Information: gesetzt, nicht
  // zurückgedreht; der Merker bleibt und behält den Wert des Nutzers (True), nicht den Zwischenwert False.
  for mName in cTooltipSwitches do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(MatchText(mName, mPlan.SetNames), mName + ': als gesetzt gemeldet');
    Assert.IsFalse(MatchText(mName, mPlan.RestoredNames), mName + ': nicht zurückgedreht');
    Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mOld) and not MatchText(mOld.StoreName, mPlan.MarkerDeletes),
      mName + ': Merker bleibt');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and (mMarker.Written = 'True') and
      mMarker.OriginalExists and (mMarker.Original = 'True'), mName + ': Merker True, davor True');
  end;
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoInvoke, mWrite), 'Auto Invoke fehlt = an');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Neustart'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'eingeschaltet: Declaration Information'), mPlan.Notice);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter');
  Assert.AreEqual(5, Integer(Length(mInput.Markers)),
    'Merker: Auto Code Completions, Auto Code Parameters, Declaration Information, Help Insight, ToolTip Watches');
  for mName in [TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoCodeParameters,
    TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), mName + ': im Server-Betrieb');
  end;
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'Server: keine Abweichung');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  // Die IDE schreibt ihren Stand aus dem Speicher zurück (die Sitzung lief noch als Plugin): Gegenprüfung bzw. AtExit
  // setzt erneut, und kein Wert, den dpcc als Plugin gesetzt hatte, wird zum Wert davor.
  mBack := Clone(mInput);
  mBack.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  mBack.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mBack.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mBack, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'True'),
    'erneut True');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker) and
    mMarker.OriginalExists and (mMarker.Original = 'True'), 'Wert davor bleibt True');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Anbieter erneut DelphiLSP');
  // Später Aus: die ursprünglichen Werte des Nutzers.
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Auto Code Completions');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), 'Auto Code Parameters');
  for mName in [TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), mName + ': wie vor dpcc');
  end;
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).HasChanges, 'danach nichts');
end;

procedure TDpccIdeCheckTests.ServerToPluginKeepsUserValues;
const
  cShared: array[0..1] of string = (TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoInvoke);
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mValue: TDpccIdeRegValue;
  mName: string;
begin
  // Aus (Delphi 13, beide Orte) mit Werten des Nutzers: Programmierhilfe und Automatisch aufrufen aus.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  mBefore := Clone(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Server: an');
  // Server → Plugin.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin');
  for mName in cShared do
  begin
    Assert.IsFalse(HasWrite(mPlan, cLsp, mName, mWrite), mName + ': kein Schreiben');
    Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker unverändert');
    Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mOld) and not MatchText(mOld.StoreName, mPlan.MarkerDeletes),
      mName + ': Merker bleibt');
    Assert.IsTrue(mOld.OriginalExists and (mOld.Original = 'False'), mName + ': Wert des Nutzers');
  end;
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'False'),
    'Declaration Information aus');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker) and
    mMarker.OriginalExists and (mMarker.Original = 'True'), 'Declaration Information: Wert davor True');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'False'),
    'Help Insight aus');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDpccId), 'Anbieter dpcc');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'Gegenprüfung: nichts');
  // Aus: alles wie vor dem ersten Eingriff.
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mBefore.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), mValue.Key + '\' + mValue.Name);
  end;
  Assert.AreEqual(Integer(Length(mBefore.Values)), Integer(Length(mInput.Values)), 'keine neuen Werte');

  // Plugin → Server → Plugin in einer Sitzung: Die IDE schreibt dazwischen ihren Plugin-Stand zurück (Symbol-Insight
  // aus). Der Wert steht dann schon so, wie Plugin ihn will; der Merker gilt danach für False, sonst hielte Aus ihn
  // für fremd geändert.
  mInput := UserDelphi12;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  mInput.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite), 'steht schon auf False');
  Assert.IsFalse(MatchText(TDpccIdeCheck.cDeclarationInformation, mPlan.SetNames), 'nicht als gesetzt gemeldet');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker), 'Merker angepasst');
  Assert.AreEqual('False', mMarker.Written, 'gilt jetzt für False');
  Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), 'Wert davor bleibt True');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'Gegenprüfung: nichts');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.IsFalse(MatchText(TDpccIdeCheck.cDeclarationInformation, mPlan.KeptNames), 'nicht als fremd belassen');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation), 'Wert des Nutzers');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Auto Code Completions');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
end;

procedure TDpccIdeCheckTests.ServerToOffRestoresUserValues;
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mValue: TDpccIdeRegValue;
  mName: string;
begin
  mInput := OffWithServerOptionsOff;
  mBefore := Clone(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  Assert.AreEqual(4, Integer(Length(mInput.Markers)), 'Server: vier Merker');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Aus');
  Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt DelphiLSP');
  Assert.AreEqual(4, Integer(Length(mPlan.Writes)), 'nur die vier Optionen');
  for mName in cServerNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ': zurück auf den Wert davor');
    Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
  end;
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'nichts fremd geändert');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'originale DelphiLSP'), mPlan.Notice);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mBefore.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), mValue.Key + '\' + mValue.Name);
  end;
  Assert.AreEqual(Integer(Length(mBefore.Values)), Integer(Length(mInput.Values)), 'keine neuen Werte');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'nächster Start: nichts');
  // Vom Nutzer im Server-Betrieb geändert und seither nicht abgeglichen: bleibt, nur der Merker entfällt.
  mInput := OffWithServerOptionsOff;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeParameters, mWrite), 'fremd geändert: nicht schreiben');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoCodeParameters, mPlan.KeptNames), 'als belassen gemeldet');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen trotzdem');
end;

procedure TDpccIdeCheckTests.ServerStartWithOptionsOff(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mResult: TDpccIdeCheckResult;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, ServerState);
  for mName in cServerNames do
  begin
    mInput.SetValue(cLsp, mName, 'False');
  end;
  // Prüfung in der Betriebsart Server: genau die vier am Ort von DelphiLSP.
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(cLsp, string.Join(',', mResult.CheckedKeys), 'Ort von DelphiLSP');
  Assert.AreEqual('Auto Code Completions,Auto Invoke,Auto Code Parameters,Declaration Information',
    string.Join(',', mResult.DeviationNames), 'die vier');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server');
  Assert.IsFalse(mPlan.OperatingModeChanged, 'nicht geändert');
  Assert.AreEqual(4, Integer(Length(mPlan.Writes)), 'die vier');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
  for mName in cServerNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName);
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'False'), mName + ': Wert davor');
    Assert.AreEqual(TDpccIdeContext.MarkerName(ABaseKey, cLsp, mName), mMarker.StoreName, mName + ': Name');
  end;
  Assert.IsTrue(ContainsText(mPlan.Notice, 'erst beim nächsten Start von Delphi'), mPlan.Notice);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'danach keine Abweichung');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'danach nichts');
  // Der Nutzer schaltet eine Option im Server-Betrieb wieder aus: Der nächste Abgleich (Gegenprüfung, Beenden, Start)
  // setzt sie erneut; der Merker behält den Wert vor dem ersten Eingriff.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite) and (mWrite.Value = 'True'),
    'erneut gesetzt');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mMarker) and
    (mMarker.Original = 'False'), 'Wert davor bleibt');

  // Dieselbe Regel wie in der Betriebsart Plugin, erst ohne Merker: alles an, der Nutzer schaltet im Dialog der IDE
  // Symbol-Insight aus. dpcc setzt es beim nächsten Abgleich wieder, der Merker nimmt den Wert des Nutzers, Aus stellt
  // ihn her.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'True'),
    'Server: wieder an');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker) and
    (mMarker.Original = 'False'), 'Server: Merker mit dem Wert des Nutzers');
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation),
    'Server → Aus: Wert des Nutzers');
  // Zum Vergleich die Betriebsart Plugin mit Programmierhilfe. Delphi 12 seit 03.12.2026: Programmierhilfe fasst
  // dpcc dort nicht an; dieselbe Regel mit Auto Code Parameters (Plugin: aus, Wert des Nutzers an).
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDpccId, State(True, True, True));
  if ABaseKey = cBase12 then
  begin
    mName := TDpccIdeCheck.cAutoCodeParameters;
    mInput.SetValue(cLsp, mName, 'True');
  end
  else
  begin
    mName := TDpccIdeCheck.cAutoCodeCompletions;
    mInput.SetValue(cLsp, mName, 'False');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value <> ValueOf(mInput, cLsp, mName)),
    'Plugin: wieder gesetzt');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and
    (mMarker.Original = ValueOf(mInput, cLsp, mName)), 'Plugin: Merker mit dem Wert des Nutzers');
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual(mMarker.Original, ValueOf(mInput, cLsp, mName), 'Plugin → Aus: Wert des Nutzers');
end;

procedure TDpccIdeCheckTests.UserMarkersBeforeUpdate;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  // Namen und Inhalt, wie sie beim Nutzer unter HKCU\Software\dpcc\IdePlugin stehen.
  Assert.AreEqual('IdeSet 23.0 Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal\Auto Code Completions',
    TDpccIdeContext.MarkerName(cBase12, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Name 23.0');
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cBase12,
    'IdeSet 23.0 Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal\Auto Code Completions',
    'True'#9'=False', mMarker), 'lesbar');
  Assert.AreEqual(cLsp, mMarker.Key, 'Ort');
  Assert.AreEqual(TDpccIdeCheck.cAutoCodeCompletions, mMarker.Name, 'Wert');
  Assert.AreEqual('True', mMarker.Written, 'von dpcc gesetzt');
  Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'False'), 'Wert des Nutzers');
  Assert.AreEqual('IdeSet 23.0 Editor\Source Options\Borland.EditOptions.Pascal\Insight Manager',
    TDpccIdeContext.MarkerName(cBase12, cSrc, TDpccIdeCheck.cProviderValue), 'Anbieter 23.0');
  Assert.AreEqual('IdeSet 37.0 Code Insight\Borland.EditOptions.Pascal\Declaration Information',
    TDpccIdeContext.MarkerName(cBase13, cPas, TDpccIdeCheck.cDeclarationInformation), 'Name 37.0');

  // Delphi 12: Server, danach Aus (ausführlich in PluginToServerWithUserMarkers).
  mInput := UserDelphi12;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), '23.0 Server: an');
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), '23.0 Server: an');
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation), '23.0 Server: an');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), '23.0 Aus');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), '23.0 Aus');
  for mName in [TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), '23.0 Aus: ' + mName);
  end;
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), '23.0: Merker entfallen');

  // Delphi 13: Der Merker an Borland.EditOptions.Pascal geht zurück (liest die IDE mit DelphiLSP nicht); am Ort von
  // DelphiLSP setzt der Server Declaration Information mit dem Wert des Nutzers (False) als Wert davor, seit
  // Schritt 3b ebenso Help Insight und ToolTip Watches (hier ohne Überführung des Altbestands: False ohne Merker ist
  // der Wert des Nutzers; mit Überführung siehe LegacyTooltipValuesGetMarkers).
  mInput := UserDelphi13;
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, '37.0 Plugin: nichts');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'True'),
    '37.0: Pascal zurück');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cDeclarationInformation, mPlan.RestoredNames), '37.0: zurückgedreht');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'True'),
    '37.0: DelphiLSP für den Server');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cDeclarationInformation, mMarker) and
    mMarker.OriginalExists and (mMarker.Original = 'False'), '37.0: Wert des Nutzers als Wert davor');
  for mName in [TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), '37.0: ' + mName + ' an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and mMarker.OriginalExists and
      (mMarker.Original = 'False'), '37.0: ' + mName + ', Wert des Nutzers als Wert davor');
    Assert.IsFalse(HasWrite(mPlan, cPas, mName, mWrite), '37.0: ' + mName + ' an Pascal unberührt');
  end;
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(3, Integer(Length(mInput.Markers)), '37.0: drei Merker für den Server');
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), '37.0: keine Abweichung');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation), '37.0 Aus: DelphiLSP');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), '37.0 Aus: Help Insight des Nutzers');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), '37.0 Aus: ToolTip Watches');
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cDeclarationInformation), '37.0 Aus: Pascal');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, '37.0: Anbieter DelphiLSP');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), '37.0: Merker entfallen');

  // Älterer DWORD-Merker (vor IDECHECK) für Help Insight: Der Server stellt den Wert auf True (seit Schritt 3b ein
  // Ziel des Servers), der neue Merker übernimmt den Wert davor (True) und ersetzt den DWORD-Merker.
  mInput := Delphi12;
  mInput.Dpcc := ServerState;
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase12,
    'IdeHelpInsightDisabled 23.0 Borland.EditOptions.Borland.CodeInsight.LSP.Pascal', 1, mMarker), 'DWORD-Merker');
  mInput.Markers := [mMarker];
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'True'),
    'Help Insight an');
  Assert.IsTrue(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), 'DWORD-Merker entfällt');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker) and (mMarker.Written = 'True') and
    mMarker.OriginalExists and (mMarker.Original = 'True'), 'neuer Merker: True, davor True');
  Assert.AreEqual(TDpccIdeContext.MarkerName(cBase12, cLsp, TDpccIdeCheck.cHelpInsight), mMarker.StoreName,
    'neuer Name');
end;

/// <summary>Wert, den AWrites für AName schreibt (CI-OPT, FeatureCopies); False ohne.</summary>
function CopyOf(const AWrites: TArray<TDpccIdeWrite>; const AName: string; out AValue: string): Boolean;
var
  mWrite: TDpccIdeWrite;
begin
  for mWrite in AWrites do
  begin
    if SameText(mWrite.Name, AName) then
    begin
      AValue := mWrite.Value;
      Exit(True);
    end;
  end;
  AValue := '';
  Result := False;
end;

/// <summary>Delphi 13 bzw. 12 (ABaseKey), Betriebsart Plugin mit dpcc als Anbieter, beide Orte; DelphiLSP mit allen
/// fünf Funktionen der IDE, der Satz von dpcc nur mit Blockvervollständigung und Code-Vorlagen (Werte des Nutzers).
/// </summary>
function FeatureInput(const ABaseKey: string): TDpccIdeCheckInput;
begin
  Result := WithProvider(ABaseKey, TDpccIdeCheck.cDpccId, State(True, True, True));
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoBlockCompletion, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cBlockWrapStyle, '2');
  Result.SetValue(cLsp, TDpccIdeCheck.cCodeTemplates, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoCompleteTemplates, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cSyncEditHints, 'False');
  Result.SetValue(cPas, TDpccIdeCheck.cAutoBlockCompletion, 'True');
  Result.SetValue(cPas, TDpccIdeCheck.cCodeTemplates, 'True');
end;

/// <summary>Alles, was ein Plan tut, als Text (Vergleich zweier Pläne).</summary>
function PlanText(const APlan: TDpccIdeContextPlan): string;
var
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  Result := APlan.LogLine + ' | ' + APlan.Notice + ' | ' + APlan.ProviderAfter + ' | ' +
    IntToStr(Ord(APlan.OperatingMode)) + ' |';
  for mWrite in APlan.Writes do
  begin
    Result := Result + ' ' + mWrite.Key + '\' + mWrite.Name + '=' + mWrite.Value + BoolToStr(mWrite.Delete, True);
  end;
  for mMarker in APlan.MarkerWrites do
  begin
    Result := Result + ' +' + mMarker.StoreName + '=' + TDpccIdeContext.EncodeMarker(mMarker);
  end;
  for mName in APlan.MarkerDeletes do
  begin
    Result := Result + ' -' + mName;
  end;
end;

procedure TDpccIdeCheckTests.StartValuesWithoutMarkers(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mSettings: TDpccPluginSettings;
  mAdopted: TArray<string>;
begin
  // Delphi12Keys/Delphi13Keys legen Auto Invoke und Show Reserved Words nicht an: fehlend = an.
  mInput := Delphi13Keys([cLsp, cPas]);
  mInput.BaseKey := ABaseKey;
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'fehlend: an');
  Assert.IsTrue(TDpccIdeStartValues.ShowKeywords(mInput), 'fehlend: an');
  // Die IDE öffnet nach „.“ nur mit beiden.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'Automatisch aufrufen aus');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'Programmierhilfe aus');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True');
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'beide an');
  mInput.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'False');
  Assert.IsFalse(TDpccIdeStartValues.ShowKeywords(mInput), 'Reservierte Wörter aus');
  // Nur der Satz von DelphiLSP zählt, nicht der von dpcc.
  mInput.SetValue(cPas, TDpccIdeCheck.cShowReservedWords, 'True');
  mInput.SetValue(cPas, TDpccIdeCheck.cAutoInvoke, 'False');
  Assert.IsFalse(TDpccIdeStartValues.ShowKeywords(mInput), 'Satz von dpcc zählt nicht');
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'Satz von dpcc zählt nicht');
  // DWORD wie TDpccIdeRegValue sie liest: 0 = aus.
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cShowReservedWords);
  mInput.Add(cLsp, TDpccIdeCheck.cShowReservedWords, '0', True);
  Assert.IsFalse(TDpccIdeStartValues.ShowKeywords(mInput), 'DWORD 0');
  // Übernahme in die Plugin-Einstellungen.
  mSettings := TDpccPluginSettings.Defaults;
  mAdopted := TDpccIdeStartValues.Adopt(mInput, mSettings);
  Assert.AreEqual(2, Integer(Length(mAdopted)), string.Join('; ', mAdopted));
  Assert.IsTrue(mSettings.OpenAfterDot, 'Nach dem Punkt');
  Assert.IsFalse(mSettings.ShowKeywords, 'Reservierte Wörter');
  Assert.IsTrue(mSettings.OpenAfterDotAdopted and mSettings.KeywordsAdopted, 'Merker gesetzt');
  Assert.IsTrue(ContainsText(mAdopted[1], TDpccIdeCheck.cShowReservedWords), mAdopted[1]);
end;

procedure TDpccIdeCheckTests.StartValuesWithMarkers;
var
  mInput: TDpccIdeCheckInput;
begin
  // Delphi 12 (Stand des Nutzers): dpcc hatte Auto Code Completions von False auf True gestellt; Auto Invoke fehlt.
  mInput := UserDelphi12;
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'von dpcc gesetzt');
  Assert.IsFalse(TDpccIdeStartValues.UserFlag(mInput, TDpccIdeCheck.cAutoCodeCompletions, True),
    'Wert des Nutzers davor');
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'Nach dem Punkt wie vor dpcc: aus');
  // Merker ohne Wert davor ("-"): die Vorgabe.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  mInput.Markers := mInput.Markers + [MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoInvoke, 'False'#9'-')];
  Assert.IsTrue(TDpccIdeStartValues.UserFlag(mInput, TDpccIdeCheck.cAutoInvoke, True), 'ohne Wert davor: an');
  Assert.IsFalse(TDpccIdeStartValues.UserFlag(mInput, TDpccIdeCheck.cAutoInvoke, False), 'ohne Wert davor: Vorgabe');
  // Merker auch für Show Reserved Words: der Wert davor, nicht der geschriebene.
  mInput.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'False');
  mInput.Markers := mInput.Markers + [MarkerAt(cBase12, cLsp, TDpccIdeCheck.cShowReservedWords, 'False'#9'=True')];
  Assert.IsTrue(TDpccIdeStartValues.ShowKeywords(mInput), 'Reservierte Wörter: Wert davor');
  // Fehlt der Wert inzwischen, gilt der Merker ebenso.
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions);
  Assert.IsFalse(TDpccIdeStartValues.UserFlag(mInput, TDpccIdeCheck.cAutoCodeCompletions, True), 'Wert fehlt');
  // Delphi 13: Der Plan der Betriebsart Plugin stellt Programmierhilfe am Ort von DelphiLSP auf True; der Startwert
  // bleibt der des Nutzers (False).
  mInput := Delphi13;
  mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'vor dem Plan');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'vom Plan gesetzt');
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'nach dem Plan: Wert des Nutzers');
end;

procedure TDpccIdeCheckTests.StartValuesAdoptedOnce;
var
  mInput: TDpccIdeCheckInput;
  mSettings, mLoaded: TDpccPluginSettings;
  mStore: IDpccMemorySettingsStore;
  mAdopted: TArray<string>;
begin
  mInput := Delphi13Keys([cLsp, cPas]);
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'False');
  // Erster Start nach dem Update: noch nichts gespeichert.
  mStore := TDpccMemorySettingsStore.Create;
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.IdeVersion := '37.0';
  mSettings.Load(mStore);
  Assert.IsFalse(mSettings.OpenAfterDotAdopted or mSettings.KeywordsAdopted, 'noch nicht übernommen');
  Assert.IsFalse(mSettings.OpenAfterDotStored or mSettings.KeywordsStored, 'kein eigener Wert');
  Assert.IsTrue(mSettings.OpenAfterDot and mSettings.ShowKeywords, 'Vorgaben');
  mAdopted := TDpccIdeStartValues.Adopt(mInput, mSettings);
  Assert.AreEqual(2, Integer(Length(mAdopted)), string.Join('; ', mAdopted));
  Assert.IsFalse(mSettings.OpenAfterDot, 'aus der IDE: Nach dem Punkt');
  Assert.IsFalse(mSettings.ShowKeywords, 'aus der IDE: Reservierte Wörter');
  // Gespeichert werden genau die beiden Werte und ihre Merker.
  mSettings.SaveAdoption(mStore);
  Assert.AreEqual(4, Integer(Length(mStore.Names)), string.Join(', ', mStore.Names));
  Assert.AreEqual('0', mStore.Text(TDpccPluginSettings.cOpenAfterDotName), 'OpenAfterDot');
  Assert.AreEqual('0', mStore.Text(TDpccPluginSettings.cKeywordsName), 'CompletionKeywords');
  Assert.AreEqual('1', mStore.Text('IdeAdopted OpenAfterDot'), 'Merker OpenAfterDot');
  Assert.AreEqual('1', mStore.Text('IdeAdopted CompletionKeywords'), 'Merker CompletionKeywords');
  // Zweiter Start: Die IDE steht inzwischen anders; dpcc liest nichts mehr aus ihr.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
  mInput.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'True');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '37.0';
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.OpenAfterDotAdopted and mLoaded.KeywordsAdopted, 'Merker geladen');
  Assert.AreEqual(0, Integer(Length(TDpccIdeStartValues.Adopt(mInput, mLoaded))), 'zweiter Start liest nicht');
  Assert.IsFalse(mLoaded.OpenAfterDot or mLoaded.ShowKeywords, 'Werte von der Übernahme');
  // Der Nutzer stellt auf der Seite um (OK): Das gilt; Save fasst die Merker nicht an.
  mLoaded.OpenAfterDot := True;
  mLoaded.Save(mStore);
  Assert.AreEqual('1', mStore.Text('IdeAdopted OpenAfterDot'), 'Merker bleibt nach OK');
  mLoaded.Load(mStore);
  Assert.AreEqual(0, Integer(Length(TDpccIdeStartValues.Adopt(mInput, mLoaded))), 'auch danach nicht');
  Assert.IsTrue(mLoaded.OpenAfterDot, 'Wert des Nutzers');
  // Je Schalter: Ist nur „Nach dem Punkt“ übernommen, wird nur der andere gelesen; ein schon gespeicherter eigener
  // Wert (completion.keywords stand in settings.json) gilt, und nur der Merker kommt dazu.
  mStore := TDpccMemorySettingsStore.Create;
  mStore.WriteInteger('IdeAdopted OpenAfterDot', 1);
  mStore.WriteInteger(TDpccPluginSettings.cOpenAfterDotName, 1);
  mStore.WriteInteger(TDpccPluginSettings.cKeywordsName, 1);
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.KeywordsStored, 'eigener Wert gelesen');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'False');
  mAdopted := TDpccIdeStartValues.Adopt(mInput, mLoaded);
  Assert.AreEqual(1, Integer(Length(mAdopted)), string.Join('; ', mAdopted));
  Assert.IsTrue(ContainsText(mAdopted[0], 'eigener Wert'), mAdopted[0]);
  Assert.IsTrue(mLoaded.OpenAfterDot, 'schon übernommen: bleibt');
  Assert.IsTrue(mLoaded.ShowKeywords, 'eigener Wert gilt');
  Assert.IsTrue(mLoaded.KeywordsAdopted, 'Merker gesetzt');
  // Ohne Basisschlüssel (keine IDE): keine Übernahme, kein Merker.
  mInput.BaseKey := '';
  mLoaded := TDpccPluginSettings.Defaults;
  Assert.AreEqual(0, Integer(Length(TDpccIdeStartValues.Adopt(mInput, mLoaded))), 'ohne IDE');
  Assert.IsFalse(mLoaded.OpenAfterDotAdopted or mLoaded.KeywordsAdopted, 'ohne IDE kein Merker');
  // Der Merker der Funktionen der IDE gilt je Version.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.IdeVersion := '37.0';
  mSettings.IdeFeaturesAdopted := True;
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.SaveAdoption(mStore);
  Assert.AreEqual(1, Integer(Length(mStore.Names)), string.Join(', ', mStore.Names));
  Assert.AreEqual('1', mStore.Text('IdeAdopted 37.0 IdeFeatures'), 'Merker je Version');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '23.0';
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.IdeFeaturesAdopted, 'andere Version');
  mLoaded.IdeVersion := '37.0';
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.IdeFeaturesAdopted, 'dieselbe Version');
end;

procedure TDpccIdeCheckTests.FeatureCopiesOnlyIntoGapsUnderDelphi13;
var
  mInput: TDpccIdeCheckInput;
  mWrites: TArray<TDpccIdeWrite>;
  mWrite: TDpccIdeWrite;
  mMode: TDpccOperatingMode;
  mValue: string;
begin
  // Delphi 13, Plugin: genau die drei Lücken im Satz von dpcc, mit den Werten von DelphiLSP.
  mInput := FeatureInput(cBase13);
  mWrites := TDpccIdeContext.FeatureCopies(mInput, TDpccOperatingMode.Plugin);
  Assert.AreEqual(3, Integer(Length(mWrites)), 'drei Lücken');
  for mWrite in mWrites do
  begin
    Assert.AreEqual(cPas, mWrite.Key, mWrite.Name + ': Ort');
    Assert.IsFalse(mWrite.Delete, mWrite.Name + ': schreiben');
  end;
  Assert.IsTrue(CopyOf(mWrites, TDpccIdeCheck.cBlockWrapStyle, mValue) and (mValue = '2'), 'Block Wrap Style');
  Assert.IsTrue(CopyOf(mWrites, TDpccIdeCheck.cAutoCompleteTemplates, mValue) and (mValue = 'False'),
    'Auto Complete Templates');
  Assert.IsTrue(CopyOf(mWrites, TDpccIdeCheck.cSyncEditHints, mValue) and (mValue = 'False'), 'Sync Edit Hints');
  Assert.IsFalse(CopyOf(mWrites, TDpccIdeCheck.cAutoBlockCompletion, mValue), 'vorhandener Wert bleibt');
  Assert.IsFalse(CopyOf(mWrites, TDpccIdeCheck.cCodeTemplates, mValue), 'vorhandener Wert bleibt');
  // Angewandt: danach nichts mehr zu tun; die Werte des Nutzers stehen unverändert.
  for mWrite in mWrites do
  begin
    mInput.SetValue(mWrite.Key, mWrite.Name, mWrite.Value);
  end;
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(mInput, TDpccOperatingMode.Plugin))),
    'zweiter Lauf');
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cAutoBlockCompletion), 'Wert des Nutzers');
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cCodeTemplates), 'Wert des Nutzers');
  // Nur in der Betriebsart Plugin.
  for mMode in [TDpccOperatingMode.Off, TDpccOperatingMode.Server] do
  begin
    Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(FeatureInput(cBase13), mMode))),
      'Betriebsart ' + IntToStr(Ord(mMode)));
  end;
  // Delphi 12 liest für dpcc keinen Satz: nichts.
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(FeatureInput(cBase12),
    TDpccOperatingMode.Plugin))), 'Delphi 12');
  // Ohne den Schlüssel Borland.EditOptions.Pascal: nichts, kein Schlüssel wird angelegt.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
  mInput.Keys := [cSrc, cLsp];
  mInput.Values := nil;
  mInput.Add(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mInput.Add(cLsp, TDpccIdeCheck.cBlockWrapStyle, '2');
  Assert.IsFalse(mInput.HasKey(cPas), 'Satz von dpcc fehlt');
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(mInput, TDpccOperatingMode.Plugin))),
    'ohne Schlüssel');
  // Fehlt der Wert auch bei DelphiLSP, bleibt die Lücke (die IDE nimmt ihre Vorgabe).
  mInput := FeatureInput(cBase13);
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cSyncEditHints);
  mWrites := TDpccIdeContext.FeatureCopies(mInput, TDpccOperatingMode.Plugin);
  Assert.AreEqual(2, Integer(Length(mWrites)), 'ohne Wert bei DelphiLSP');
  Assert.IsFalse(CopyOf(mWrites, TDpccIdeCheck.cSyncEditHints, mValue), 'Sync Edit Hints fehlt bei DelphiLSP');
  // Eigenes Profil (bds -r): Basisschlüssel des Profils, die Version aus seinem letzten Teil.
  Assert.AreEqual(3, Integer(Length(TDpccIdeContext.FeatureCopies(FeatureInput('Software\Embarcadero\Test\37.0'),
    TDpccOperatingMode.Plugin))), 'eigenes Profil');
end;

procedure TDpccIdeCheckTests.PlanUnchangedForOffAndServer(ABaseKey: string);
const
  cTriggers: array[0..3] of TDpccIdeContextTrigger = (TDpccIdeContextTrigger.Start,
    TDpccIdeContextTrigger.MasterOn, TDpccIdeContextTrigger.MasterOff, TDpccIdeContextTrigger.ServerOn);
var
  mStates: TArray<TDpccIdeDpccState>;
  mState: TDpccIdeDpccState;
  mProvider, mName: string;
  mTrigger: TDpccIdeContextTrigger;
  mBase, mWith: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mNew: TArray<string>;
begin
  mNew := TDpccIdeCheck.FeatureValueNames + [TDpccIdeCheck.cShowReservedWords];
  // Aus, Server und zum Vergleich Plugin.
  mStates := [State(False, True, True), ServerState, State(True, True, True)];
  for mState in mStates do
  begin
    for mProvider in [TDpccIdeCheck.cDelphiLspId, TDpccIdeCheck.cDpccId] do
    begin
      mBase := WithProvider(ABaseKey, mProvider, mState);
      // Dieselbe Eingabe mit den neu gelesenen Werten: Show Reserved Words an beiden Orten, die Funktionen nur bei
      // DelphiLSP (Lücken im Satz von dpcc).
      mWith := Clone(mBase);
      mWith.SetValue(cLsp, TDpccIdeCheck.cShowReservedWords, 'False');
      mWith.SetValue(cPas, TDpccIdeCheck.cShowReservedWords, 'False');
      for mName in TDpccIdeCheck.FeatureValueNames do
      begin
        mWith.SetValue(cLsp, mName, 'False');
      end;
      for mTrigger in cTriggers do
      begin
        mPlan := TDpccIdeContext.Plan(mWith, mTrigger);
        Assert.AreEqual(PlanText(TDpccIdeContext.Plan(mBase, mTrigger)), PlanText(mPlan),
          Format('Plan %d, Anbieter %s, Betriebsart %d', [Ord(mTrigger), mProvider, Ord(mState.OperatingMode)]));
        for mWrite in mPlan.Writes do
        begin
          Assert.IsFalse(MatchText(mWrite.Name, mNew), mWrite.Name + ' geschrieben');
        end;
      end;
      // Die Prüfung ebenso.
      Assert.AreEqual(TDpccIdeCheck.Evaluate(mBase).LogLine, TDpccIdeCheck.Evaluate(mWith).LogLine, 'Prüfung');
    end;
  end;
end;


const
  cTestProfile12 = 'Software\Embarcadero\dpccSwitchTest\23.0';
  cTestProfile13 = 'Software\Embarcadero\dpccSwitchTest\37.0';
  cBothBases: array[0..1] of string = (cBase12, cBase13);

procedure TDpccIdeCheckTests.ChoiceInDialogSurvivesOkAndExit;
var
  mBase: string;
  mInput, mChoice: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mTrigger: TDpccIdeContextTrigger;
begin
  for mBase in cBothBases do
  begin
    // Aus, im Code-Insight-Dialog dpcc gewählt, OK. ProviderChosen: Start mit dem gewählten Anbieter (die IDE hat ihn
    // noch nicht geschrieben), Betriebsart gespeichert.
    mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
    mChoice := Clone(mInput);
    mChoice.ProviderId := TDpccIdeCheck.cDpccId;
    TDpccIdeContext.Plan(mChoice, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mInput.Dpcc.OperatingMode), mBase + ': Wahl dpcc → Plugin');
    // Delphi 12 seit 03.12.2026: Der Plan stellt den Anbieter in der Registry gleich zurück auf DelphiLSP.
    Assert.IsTrue((mBase = cBase12) = SameText(mInput.ProviderId, TDpccIdeCheck.cDelphiLspId),
      mBase + ': Anbieter nach der Wahl');
    // Die IDE schreibt den gewählten Anbieter.
    mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
    mInput.ProviderId := TDpccIdeCheck.cDpccId;
    // Früher: AfterOptions mit der beim Schließen gelesenen Betriebsart (Aus) drehte die Wahl zurück.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContext.ModeTrigger(TDpccOperatingMode.Off));
    Assert.IsTrue(mPlan.ProviderChanged and SameText(mPlan.ProviderAfter, TDpccIdeCheck.cDelphiLspId),
      mBase + ': alter Anlass hätte zurückgedreht');
    // Jetzt: Anlass aus der beim Ausführen gespeicherten Betriebsart.
    mTrigger := TDpccIdeContext.ModeTrigger(mInput.Dpcc.OperatingMode);
    Assert.AreEqual(Ord(TDpccIdeContextTrigger.MasterOn), Ord(mTrigger), mBase + ': Anlass Plugin');
    mPlan := TDpccIdeContext.Plan(mInput, mTrigger);
    // Delphi 12 seit 03.12.2026: Die Gegenprüfung stellt den Anbieter wieder auf DelphiLSP, nie dpcc.
    if mBase = cBase12 then
    begin
      Assert.IsTrue(mPlan.ProviderChanged and SameText(mPlan.ProviderAfter, TDpccIdeCheck.cDelphiLspId),
        mBase + ': Anbieter wieder DelphiLSP');
    end
    else
    begin
      Assert.IsFalse(mPlan.ProviderChanged, mBase + ': Anbieter bleibt dpcc');
    end;
    mPlan.ApplyTo(mInput);
    // Beim Beenden (AtExit, letzter Anlass): kein Anbieterwechsel.
    mPlan := TDpccIdeContext.Plan(mInput, mTrigger);
    Assert.IsFalse(WritesAt(mPlan, cSrc), mBase + ': beim Beenden bleibt der Anbieter');
    if mBase = cBase12 then
    begin
      Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, mBase + ': Anbieter DelphiLSP');
    end
    else
    begin
      Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, mBase + ': Anbieter dpcc');
    end;
    // Neustart: Plugin ohne Wechsel.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), mBase + ': nach dem Neustart Plugin');
    Assert.IsFalse(mPlan.HasChanges, mBase + ': nach dem Neustart nichts zu tun: ' + mPlan.LogLine);

    // Plugin, im Dialog DelphiLSP gewählt, OK.
    mChoice := Clone(mInput);
    mChoice.ProviderId := TDpccIdeCheck.cDelphiLspId;
    TDpccIdeContext.Plan(mChoice, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
    if mBase = cBase12 then
    begin
      // Delphi 12 seit 03.12.2026: DelphiLSP ist der Anbieter der Betriebsart Plugin; sie bleibt
      // (Delphi12ProviderChoice).
      Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mInput.Dpcc.OperatingMode), mBase + ': DelphiLSP → Plugin');
      Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges,
        mBase + ': Gegenprüfung nichts');
    end
    else
    begin
      Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mInput.Dpcc.OperatingMode), mBase + ': DelphiLSP → Aus');
      mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
      mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
      // Früher: Anlass Plugin (beim Schließen gelesen) schrieb dpcc wieder als Anbieter.
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContext.ModeTrigger(TDpccOperatingMode.Plugin));
      Assert.IsTrue(SameText(mPlan.ProviderAfter, TDpccIdeCheck.cDpccId),
        mBase + ': alter Anlass hätte dpcc geschrieben');
      mTrigger := TDpccIdeContext.ModeTrigger(mInput.Dpcc.OperatingMode);
      Assert.AreEqual(Ord(TDpccIdeContextTrigger.MasterOff), Ord(mTrigger), mBase + ': Anlass Aus');
      TDpccIdeContext.Plan(mInput, mTrigger).ApplyTo(mInput);
      mPlan := TDpccIdeContext.Plan(mInput, mTrigger);
      Assert.IsFalse(mPlan.HasChanges, mBase + ': beim Beenden nichts: ' + mPlan.LogLine);
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
      Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), mBase + ': nach dem Neustart Aus');
      Assert.AreEqual(0, Integer(Length(mPlan.Notice)), mBase + ': keine Meldung: ' + mPlan.Notice);
    end;

    // Server, im Dialog DelphiLSP gewählt (die IDE meldet keinen Wechsel): Server bleibt.
    mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, ServerState);
    mTrigger := TDpccIdeContext.ModeTrigger(mInput.Dpcc.OperatingMode);
    Assert.AreEqual(Ord(TDpccIdeContextTrigger.ServerOn), Ord(mTrigger), mBase + ': Anlass Server');
    TDpccIdeContext.Plan(mInput, mTrigger).ApplyTo(mInput);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server),
      Ord(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).OperatingMode), mBase + ': Server bleibt');
  end;
end;

procedure TDpccIdeCheckTests.NoticeOffServerWithModeBefore;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
begin
  // Aus → Server: Die Seite hat Server schon gespeichert.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual('', mPlan.Notice, 'ohne Betriebsart davor kein Hinweis (früherer Fehler)');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, TDpccOperatingMode.Off);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'nächsten Start des Code-Insight-Servers'), mPlan.Notice);
  Assert.IsFalse(mPlan.ProviderChanged, 'Anbieter bleibt');
  // Server → Aus: Die Seite hat Aus schon gespeichert.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual('', mPlan.Notice, 'ohne Betriebsart davor kein Hinweis (früherer Fehler)');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff, TDpccOperatingMode.Server);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'originale DelphiLSP'), mPlan.Notice);
  // Ohne Wechsel kein Hinweis.
  Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff,
    TDpccOperatingMode.Off).Notice, 'Aus bleibt Aus');
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn,
    TDpccOperatingMode.Server).Notice, 'Server bleibt Server');
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, TDpccOperatingMode.Off);
  Assert.IsTrue(StartsText('Mode Server:', mPlan.Notice), mPlan.Notice);
end;

procedure TDpccIdeCheckTests.MarkersPerRegistryProfile;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mMarker: TDpccIdeMarker;
  mDefaultName, mProfileName: string;
begin
  Assert.AreEqual('23.0', TDpccCodeInsightKeys.ScopeText(cBase12), 'Standardprofil: nur die Version');
  Assert.AreEqual('37.0', TDpccCodeInsightKeys.ScopeText('\' + cBase13 + '\'), 'Standardprofil mit Backslashes');
  Assert.AreEqual('dpccSwitchTest 23.0', TDpccCodeInsightKeys.ScopeText(cTestProfile12), 'eigenes Profil');
  Assert.AreEqual('dpccSwitchTest', TDpccCodeInsightKeys.ProfileText(cTestProfile12), 'Profil');
  Assert.AreEqual('BDS', TDpccCodeInsightKeys.ProfileText(cBase12), 'Profil BDS');
  Assert.IsTrue(TDpccCodeInsightKeys.IsDefaultProfile(cBase12), 'BDS ist Standard');
  Assert.IsFalse(TDpccCodeInsightKeys.IsDefaultProfile(cTestProfile12), 'Testprofil nicht');
  Assert.AreEqual('', TDpccCodeInsightKeys.ScopeText(''), 'ohne Basis');
  // Namen: im Standardprofil wie bisher (die Merker des Nutzers gelten weiter), sonst mit Profil.
  mDefaultName := TDpccIdeContext.MarkerName(cBase12, cLsp, TDpccIdeCheck.cAutoCodeCompletions);
  Assert.AreEqual('IdeSet 23.0 ' + cLsp + '\' + TDpccIdeCheck.cAutoCodeCompletions, mDefaultName, 'Standardprofil');
  mProfileName := TDpccIdeContext.MarkerName(cTestProfile12, cLsp, TDpccIdeCheck.cAutoCodeCompletions);
  Assert.AreEqual('IdeSet dpccSwitchTest 23.0 ' + cLsp + '\' + TDpccIdeCheck.cAutoCodeCompletions, mProfileName,
    'eigenes Profil');
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cBase12, mDefaultName, 'True'#9'=False', mMarker),
    'Merker des Nutzers gelten weiter');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cTestProfile12, mDefaultName, 'True'#9'=False', mMarker),
    'Testprofil liest die Merker des Standardprofils nicht (früherer Fehler)');
  Assert.IsFalse(TDpccIdeContext.DecodeMarker(cBase12, mProfileName, 'True'#9'=False', mMarker),
    'Standardprofil liest die Merker des Testprofils nicht');
  Assert.IsTrue(TDpccIdeContext.DecodeMarker(cTestProfile12, mProfileName, 'True'#9'=False', mMarker),
    'Testprofil liest seine eigenen');
  Assert.AreEqual(cLsp, mMarker.Key, 'Ort');
  Assert.AreEqual(TDpccIdeCheck.cAutoCodeCompletions, mMarker.Name, 'Wert');
  // Ältere DWORD-Merker stammen aus der Zeit vor den Profilen: nur im Standardprofil.
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase13, 'IdeHelpInsightDisabled', 1, mMarker), 'Standard');
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cTestProfile13, 'IdeHelpInsightDisabled', 1, mMarker),
    'Testprofil: alter Merker ohne Version');
  Assert.IsFalse(TDpccIdeContext.DecodeLegacyMarker(cTestProfile13,
    'IdeHelpInsightDisabled 37.0 Borland.EditOptions.Pascal', 1, mMarker), 'Testprofil: alter Merker mit Version');
  // Der Plan im Testprofil schreibt Merker mit Profil.
  mInput := WithProvider(cTestProfile12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(Length(mPlan.MarkerWrites) > 0, 'Merker geschrieben');
  for mMarker in mPlan.MarkerWrites do
  begin
    Assert.IsTrue(StartsText('IdeSet dpccSwitchTest 23.0 ', mMarker.StoreName), mMarker.StoreName);
  end;
  // Betriebsart und Merker „IdeAdopted <Version> …“ mit demselben Geltungsbereich.
  Assert.AreEqual('OperatingMode dpccSwitchTest 23.0',
    TDpccOperatingModes.ValueName(TDpccCodeInsightKeys.ScopeText(cTestProfile12)), 'Betriebsart je Profil');
  Assert.AreEqual('OperatingMode 23.0', TDpccOperatingModes.ValueName(TDpccCodeInsightKeys.ScopeText(cBase12)),
    'Betriebsart im Standardprofil unverändert');
  Assert.AreEqual('IdeAdopted dpccSwitchTest 37.0 IdeFeatures', TDpccPluginSettings.AdoptedName(
    TDpccPluginSettings.cAdoptedFeatures, TDpccCodeInsightKeys.ScopeText(cTestProfile13)), 'Übernahme je Profil');
end;

procedure TDpccIdeCheckTests.StatusShowsPendingRestart;
var
  mInput: TDpccIdeCheckInput;
  mStatus: string;
begin
  // Aus → Plugin mit OK: dpcc hat den Anbieter in der Registry umgestellt, die IDE läuft weiter mit DelphiLSP.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.RunningProviderId := TDpccIdeCheck.cDelphiLspId;
  mInput.Dpcc.Enabled := True;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, 'Registry: dpcc');
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart dpcc', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Der Anbieter wird beim nächsten Start von Delphi dpcc.'), mStatus);
  // Früher verglich die Zeile mit dem schon umgestellten Wert: ohne laufenden Anbieter keine Zeile.
  mInput.RunningProviderId := '';
  Assert.IsFalse(ContainsText(TDpccIdeContext.StatusText(mInput), 'nächsten Start'), 'ohne laufenden Anbieter');
  // Nach dem Neustart arbeitet die IDE mit dpcc: nichts offen.
  mInput.RunningProviderId := TDpccIdeCheck.cDpccId;
  Assert.IsFalse(ContainsText(TDpccIdeContext.StatusText(mInput), 'nächsten Start'), 'nach dem Neustart');
  // Plugin → Aus, die IDE läuft noch mit dpcc.
  mInput.Dpcc.Enabled := False;
  mInput.Dpcc.Mode := TDpccOperatingMode.Off;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Registry: DelphiLSP');
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart IDE', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'beim nächsten Start von Delphi wieder DelphiLSP'), mStatus);
  // Plugin → Server, die IDE läuft noch mit dpcc.
  mInput.Dpcc.Mode := TDpccOperatingMode.Server;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'erst dann übernimmt dpcc.LspServer.exe'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(ContainsText(mStatus, 'only then dpcc.LspServer.exe takes over'), mStatus);
end;

procedure TDpccIdeCheckTests.TextsNameOperatingMode;
var
  mLanguage: TDpccLanguage;
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mReport: string;
begin
  for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
  begin
    TDpccTextLanguage.Current := mLanguage;
    // Prüfbericht mit dpcc als Anbieter (Grund des Anbieters, Grund der Betriebsart Plugin).
    mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
    mReport := TDpccIdeCheck.Evaluate(mInput).Report;
    Assert.IsFalse(ContainsText(mReport, 'Hauptschalter') or ContainsText(mReport, 'master switch'), mReport);
    Assert.IsTrue(ContainsText(mReport, 'Server'), mReport);
    // Hinweis „Anbieter nicht mehr dpcc“ beim Start.
    mInput := UserDelphi13;
    mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
    mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.IsTrue(mPlan.Notice <> '', 'Hinweis');
    Assert.IsFalse(ContainsText(mPlan.Notice, 'Hauptschalter') or ContainsText(mPlan.Notice, 'master switch'),
      mPlan.Notice);
    Assert.IsTrue(ContainsText(mPlan.Notice, 'Plugin'), mPlan.Notice);
  end;
end;

procedure TDpccIdeCheckTests.TakeOverLogLineWithoutLegacy;
var
  mLine: string;
  mFromLegacy: Boolean;
begin
  // Weder eigener Wert noch Enabled: Vorgabe Server, kein „aus dem früheren Hauptschalter übernommen“.
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(TDpccOperatingModes.Resolve(False, '', False, 0, mFromLegacy)),
    'Vorgabe');
  Assert.IsTrue(mFromLegacy, 'ohne eigenen Wert');
  mLine := TDpccOperatingModes.TakeOverLogLine('23.0', TDpccOperatingMode.Server, True);
  Assert.IsFalse(ContainsText(mLine, 'übernommen'), mLine);
  Assert.IsTrue(ContainsText(mLine, 'Vorgabe Server'), mLine);
  Assert.IsTrue(ContainsText(mLine, 'Delphi 23.0'), mLine);
  // Mit Enabled: übernommen.
  mLine := TDpccOperatingModes.TakeOverLogLine('dpccSwitchTest 37.0', TDpccOperatingMode.Off, False);
  Assert.AreEqual('Betriebsart für Delphi dpccSwitchTest 37.0 aus dem früheren Hauptschalter übernommen: Aus', mLine);
end;

procedure TDpccIdeCheckTests.Delphi12PluginAndServerShareLspSet;
const
  cShared: array[0..4] of string = (TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoCodeParameters,
    TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches);
var
  mInput, mStart: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mValue: TDpccIdeRegValue;

  procedure Switch(ATrigger: TDpccIdeContextTrigger; const AWhat: string);
  begin
    mPlan := TDpccIdeContext.Plan(mInput, ATrigger);
    mPlan.ApplyTo(mInput);
    // Gegenprüfung, Beenden und Neustart ändern danach nichts mehr.
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, ATrigger).HasChanges, AWhat + ': Gegenprüfung ohne Änderung');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges,
      AWhat + ': Start danach ohne Änderung: ' + TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).LogLine);
  end;

  procedure ExpectLsp(const AWhat: string; const AValues: array of string);
  var
    mIndex: Integer;
  begin
    for mIndex := 0 to High(cShared) do
    begin
      Assert.AreEqual(AValues[mIndex], ValueOf(mInput, cLsp, cShared[mIndex]), AWhat + ': ' + cShared[mIndex]);
    end;
  end;

  procedure ExpectMarkers(const AWhat: string; const ANames: array of string);
  var
    mName: string;
    mCount: Integer;
    mMarker: TDpccIdeMarker;
  begin
    mCount := 0;
    for mMarker in mInput.Markers do
    begin
      if SameText(mMarker.Key, cLsp) then
      begin
        Inc(mCount);
      end;
    end;
    Assert.AreEqual(Integer(Length(ANames)), mCount, AWhat + ': Zahl der Merker im Satz von DelphiLSP');
    for mName in ANames do
    begin
      Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mMarker), AWhat + ': Merker ' + mName);
      // Ohne Wert davor (Auto Invoke fehlte): der Merker sagt „-“.
      Assert.AreEqual(ValueOf(mStart, cLsp, mName), IfThen(mMarker.OriginalExists, mMarker.Original, '<fehlt>'),
        AWhat + ': ' + mName + ' gemerkt vom Nutzer');
    end;
  end;

begin
  // Stand des Nutzers unter Delphi 12: Aus, Programmierhilfe und Code-Parameter aus, Tooltips an; an
  // Borland.EditOptions.Pascal ein alter Merker (Help Insight = False, von dpcc ohne Wert davor angelegt).
  mInput := Delphi12;
  mInput.Dpcc := State(False, True, True);
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
  mInput.AddKey(cPas);
  mInput.Add(cPas, TDpccIdeCheck.cHelpInsight, 'False');
  mInput.Markers := [MarkerAt(cBase12, cPas, TDpccIdeCheck.cHelpInsight, 'False'#9'-')];
  mStart := Clone(mInput);
  Assert.AreEqual(cLsp, string.Join(',', TDpccIdeCheck.DpccKeys(mInput)), 'ein Satz für Plugin und Server');

  // Aus → Plugin: alles im Satz von DelphiLSP, der alte Merker an Pascal aufgeräumt. Delphi 12 seit 03.12.2026:
  // Programmierhilfe bleibt beim Wert des Nutzers, Code-Parameter und Auto Invoke aus (Code-Parameter war schon aus:
  // kein Merker), der Anbieter bleibt DelphiLSP.
  Switch(TDpccIdeContextTrigger.MasterOn, 'Aus → Plugin');
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cHelpInsight, mWrite) and mWrite.Delete, 'Pascal aufgeräumt');
  Assert.AreEqual(TDpccIdeCheck.cHelpInsight, string.Join(',', mPlan.CleanedNames), 'aufgeräumt (alter Ort)');
  ExpectLsp('Aus → Plugin', ['False', 'False', 'False', 'False', 'False']);
  ExpectMarkers('Aus → Plugin', [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches]);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoInvoke), 'Auto Invoke aus');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter bleibt DelphiLSP');

  // Plugin → Server: Programmierhilfe, Code-Parameter, Auto Invoke und Declaration Information an (Merker mit dem
  // Wert des Nutzers); seit Schritt 3b ebenso Help Insight und ToolTip Watches (die Merker bleiben).
  Switch(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe an');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeParameters, mWrite), 'Code-Parameter an');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Pascal');
  ExpectLsp('Plugin → Server', ['True', 'True', 'True', 'True', 'True']);
  ExpectMarkers('Plugin → Server', [TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoInvoke,
    TDpccIdeCheck.cAutoCodeParameters, TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight,
    TDpccIdeCheck.cToolTipWatches]);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');

  // Server → Plugin: Programmierhilfe zurück auf den Wert des Nutzers, die übrigen aus.
  Switch(TDpccIdeContextTrigger.MasterOn, 'Server → Plugin');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite) and (mWrite.Value = 'False'),
    'Programmierhilfe zurück');
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeParameters, mWrite) and (mWrite.Value = 'False'),
    'Code-Parameter aus');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Pascal');
  ExpectLsp('Server → Plugin', ['False', 'False', 'False', 'False', 'False']);
  ExpectMarkers('Server → Plugin', [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cAutoCodeParameters,
    TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches]);

  // Plugin → Aus: alles auf die Werte des Nutzers.
  Switch(TDpccIdeContextTrigger.MasterOff, 'Plugin → Aus');
  ExpectLsp('Plugin → Aus', ['False', 'False', 'True', 'True', 'True']);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Plugin → Aus: keine Merker');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');

  // Aus → Server und zurück.
  Switch(TDpccIdeContextTrigger.ServerOn, 'Aus → Server');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Pascal');
  ExpectLsp('Aus → Server', ['True', 'True', 'True', 'True', 'True']);
  ExpectMarkers('Aus → Server', [TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cAutoCodeParameters]);
  Switch(TDpccIdeContextTrigger.MasterOff, 'Server → Aus');
  ExpectLsp('Server → Aus', ['False', 'False', 'True', 'True', 'True']);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Server → Aus: keine Merker');

  // Am Ende alles wie vorher (außer dem aufgeräumten alten Wert an Pascal).
  for mValue in mStart.Values do
  begin
    if SameText(mValue.Key, cPas) then
    begin
      Continue;
    end;
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), 'am Ende: ' + mValue.Key + '\' +
      mValue.Name);
  end;
  Assert.AreEqual('<fehlt>', ValueOf(mInput, cPas, TDpccIdeCheck.cHelpInsight), 'alter Wert an Pascal entfernt');
end;

procedure TDpccIdeCheckTests.ExitRepairsRestoreAfterIdeWriteBack;
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mUndos: TArray<TDpccIdeUndo>;
  mRepairs: TArray<TDpccIdeWrite>;
begin
  // Delphi 12, Server mit den Werten des Nutzers (Programmierhilfe und Code-Parameter aus): Aus dreht zurück.
  mInput := Delphi12;
  mInput.Dpcc := State(False, True, True);
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
  mUndos := nil;
  mBefore := Clone(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.TrackUndos(mUndos, mBefore, mPlan);
  Assert.AreEqual(0, Integer(Length(mUndos)), 'Server setzt mit Merkern: kein Rückweg ohne Merker');
  mBefore := Clone(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff, TDpccOperatingMode.Server);
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.TrackUndos(mUndos, mBefore, mPlan);
  Assert.AreEqual(2, Integer(Length(mUndos)), 'zwei Rückwege');
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.ExitRepairs(mInput, mUndos))), 'nichts überschrieben: nichts');
  // Beim Beenden schreibt die IDE ihren Speicher (Stand beim Start: True) zurück; gesehen am 28.11.2026.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'True');
  mRepairs := TDpccIdeContext.ExitRepairs(mInput, mUndos);
  Assert.AreEqual(2, Integer(Length(mRepairs)), 'beide erneut');
  Assert.AreEqual('False', mRepairs[0].Value, 'Wert des Nutzers');
  // Hat der Nutzer etwas anderes eingestellt (hier: Wert entfernt), bleibt es.
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cAutoCodeParameters);
  Assert.AreEqual(1, Integer(Length(TDpccIdeContext.ExitRepairs(mInput, mUndos))), 'nur der überschriebene');
  // Setzt ein späterer Plan den Wert wieder mit Merker, entfällt der Rückweg. Delphi 12 seit 03.12.2026: Plugin setzt
  // Programmierhilfe und Code-Parameter dort nicht mehr auf True; Server tut es (mit Merkern).
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.Dpcc := ServerState;
  mBefore := Clone(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.TrackUndos(mUndos, mBefore, mPlan);
  Assert.AreEqual(0, Integer(Length(mUndos)), 'Server setzt beide mit Merkern');
end;

{ Delphi 12: Betriebsart Plugin ohne Managerwechsel (Entscheidung vom 03.12.2026) }

procedure TDpccIdeCheckTests.PluginKeepsLspOnlyDelphi12;
begin
  Assert.AreEqual(23, TDpccIdeCheck.cPluginKeepsLspVersion, 'Delphi 12');
  Assert.IsTrue(TDpccIdeCheck.PluginKeepsLsp(cBase12), 'BDS 23.0');
  Assert.IsTrue(TDpccIdeCheck.PluginKeepsLsp(cTestProfile12), 'eigenes Profil 23.0');
  Assert.IsTrue(TDpccIdeCheck.PluginKeepsLsp('23.0'), 'blanke Version (TDpccIdeSettings.IdeVersion)');
  Assert.IsFalse(TDpccIdeCheck.PluginKeepsLsp(cBase13), 'Delphi 13');
  Assert.IsFalse(TDpccIdeCheck.PluginKeepsLsp(cTestProfile13), 'eigenes Profil 37.0');
  Assert.IsFalse(TDpccIdeCheck.PluginKeepsLsp('37.0'), 'blanke Version 37.0');
  Assert.IsFalse(TDpccIdeCheck.PluginKeepsLsp(''), 'ohne Basisschlüssel');
  Assert.IsFalse(TDpccIdeCheck.PluginKeepsLsp('Software\Embarcadero\BDS'), 'unbekannte Version');
end;

procedure TDpccIdeCheckTests.Delphi12PluginPlanAtStart;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mProvider: string;
begin
  // Plugin mit DelphiLSP und ohne Anbieterwert (Vorgabe der IDE): Plugin bleibt, der Anbieter bleibt unberührt.
  for mProvider in [TDpccIdeCheck.cDelphiLspId, ''] do
  begin
    mInput := WithProvider(cBase12, mProvider, State(True, True, True));
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin bleibt: "' + mProvider + '"');
    Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'eigene Fenster von dpcc');
    Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged and not mPlan.EnabledChanged, 'nicht geändert');
    Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
    Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter unberührt');
    Assert.IsFalse(mPlan.ProviderChanged, 'kein Anbieterwechsel');
    Assert.AreEqual(mInput.ProviderId, mPlan.ProviderAfter, 'Anbieter danach');
    Assert.IsTrue(ContainsText(mPlan.LogLine,
      ' → dpcc an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin'), mPlan.LogLine);
    mPlan.ApplyTo(mInput);
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'danach nichts');
  end;
  Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc an (Delphi 12: Manager ' +
    'bleibt DelphiLSP); Betriebsart Plugin', TDpccIdeContext.Plan(WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId,
    State(True, True, True)), TDpccIdeContextTrigger.Start).LogLine), 'Startzeile');

  // Plugin mit dpcc (Altbestand vor dem 03.12.2026, Merker „Anbieter = dpcc“ mit einem anderen Wert davor): Plugin,
  // der Anbieter zurück auf DelphiLSP (nicht auf den gemerkten Wert), ohne neuen Merker; der alte entfällt.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDpccId, State(True, True, True));
  mOld := MarkerAt(cBase12, cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId + #9'=Acme.Insight');
  mInput.Markers := [mOld];
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'dpcc: Plugin');
  Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite), 'Anbieter geschrieben');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mWrite.Value, 'zurück auf DelphiLSP');
  Assert.IsTrue(mPlan.ProviderChanged, 'Anbieterwechsel');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mPlan.ProviderAfter, 'Anbieter danach');
  Assert.IsTrue(MatchText(mOld.StoreName, mPlan.MarkerDeletes), 'Merker „Anbieter = dpcc“ entfällt');
  Assert.IsFalse(HasMarkerWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mMarker), 'kein Merker für den Anbieter');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'wirkt nach dem Neustart von Delphi 12'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.LogLine, '; Anbieter → Borland.CodeInsight.LSP.Pascal (wirkt nach dem Neustart)'),
    mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'danach DelphiLSP');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'Neustart: nichts');

  // Plugin mit einem anderen Anbieter: Aus wie bisher, der Anbieter bleibt.
  mInput := WithProvider(cBase12, 'Acme.Insight', State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter: Aus');
  Assert.IsFalse(mPlan.KeepsLsp, 'nicht im Plugin-Betrieb');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'anderer Anbieter bleibt');

  // Aus und Server unverändert.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Aus bleibt');
  Assert.IsFalse(mPlan.HasChanges, 'Aus: nichts');
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server bleibt');
  Assert.IsFalse(mPlan.HasChanges, 'Server: nichts');
  // Server mit dpcc (im Dialog gewählt): Wunsch nach Plugin, der Anbieter zurück auf DelphiLSP.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDpccId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Server + dpcc: Plugin');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Server + dpcc: Anbieter DelphiLSP');

  // Delphi 13 unverändert: Plugin mit DelphiLSP → Aus; Plugin mit dpcc bleibt dpcc.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Delphi 13: Plugin + DelphiLSP → Aus');
  Assert.IsFalse(mPlan.KeepsLsp, 'Delphi 13');
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Delphi 13: dpcc → Plugin');
  Assert.IsFalse(mPlan.KeepsLsp, 'Delphi 13: Manager dpcc');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Delphi 13: Anbieter bleibt dpcc');
  Assert.IsFalse(ContainsText(mPlan.LogLine, 'Delphi 12'), mPlan.LogLine);
  mPlan := TDpccIdeContext.Plan(WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(True, True, True)),
    TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDpccId), 'Delphi 13: Plugin mit OK stellt dpcc');
end;

procedure TDpccIdeCheckTests.Delphi12PluginTargetsAndWayBack;
const
  cOwn: array[0..4] of string = (TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cAutoCodeParameters,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cToolTipWatches);
  cTooltip: array[0..2] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cToolTipWatches);
var
  mInput, mStart: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mValue: TDpccIdeRegValue;
  mName: string;
begin
  // Werte des Nutzers: alles an, Error Insight aus (gehört dem Nutzer, dpcc fasst ihn nie an).
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
  mInput.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
  mStart := Clone(mInput);

  // Aus → Plugin (OK).
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
  for mName in cOwn do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ': aus');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.IsTrue(mMarker.OriginalExists and (mMarker.Original = 'True'), mName + ': Wert davor');
    Assert.AreEqual(TDpccIdeContext.MarkerName(cBase12, cLsp, mName), mMarker.StoreName, mName + ': Name');
  end;
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe unberührt');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cErrorInsight, mWrite), 'Error Insight unberührt');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter unberührt');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'erst beim nächsten Start von Delphi 12'), mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, TDpccIdeCheck.cAutoInvoke), mPlan.Notice);
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('Error Insight', string.Join(',', TDpccIdeCheck.Evaluate(mInput).DeviationNames),
    'nur der Wert des Nutzers weicht ab');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'Gegenprüfung: nichts');

  // Eigener Tooltip aus: Help Insight, Declaration Information und ToolTip Watches zurück, Auto Invoke bleibt aus.
  mInput.Dpcc.HoverTooltip := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  for mName in cTooltip do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': zurück');
    Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
  end;
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoInvoke, mWrite), 'Auto Invoke bleibt aus');
  mPlan.ApplyTo(mInput);
  mInput.Dpcc.HoverTooltip := True;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);

  // Plugin → Server: Auto Invoke, Auto Code Parameters und Declaration Information braucht der Server an, seit
  // Schritt 3b auch Help Insight und ToolTip Watches; die Merker bleiben und behalten den Wert des Nutzers.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  for mName in cOwn do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and mMarker.OriginalExists and
      (mMarker.Original = 'True'), mName + ': Wert des Nutzers bleibt gemerkt');
    Assert.IsFalse(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), mName + ': Merker bleibt');
  end;
  Assert.AreEqual(0, Integer(Length(mPlan.RestoredNames)), 'nichts zurückgedreht');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter bleibt DelphiLSP');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cErrorInsight, mWrite), 'Server: Error Insight unberührt');
  mPlan.ApplyTo(mInput);

  // Server → Plugin: wieder aus, die Merker behalten den Wert des Nutzers.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  for mName in cOwn do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False'), mName + ': Plugin aus');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and mMarker.OriginalExists and
      (mMarker.Original = 'True'), mName + ': Server → Plugin, Wert des Nutzers');
  end;
  mPlan.ApplyTo(mInput);

  // Plugin → Aus: alles wie vorher, keine Merker, kein Anbieterwechsel.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.IsFalse(mPlan.ProviderChanged, 'Aus: Anbieter bleibt');
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'nichts fremd geändert');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mStart.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), 'am Ende: ' + mValue.Key + '\' +
      mValue.Name);
  end;
  Assert.AreEqual(Integer(Length(mStart.Values)), Integer(Length(mInput.Values)), 'keine neuen Werte');
end;

procedure TDpccIdeCheckTests.Delphi12AdoptionIgnoresOwnValues;
var
  mInput: TDpccIdeCheckInput;
  mSettings: TDpccPluginSettings;
begin
  // Nutzer: Programmierhilfe und Automatisch aufrufen an. dpcc stellt Auto Invoke im Plugin-Betrieb aus.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'vor dem Plan: an');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoInvoke), 'dpcc hat Auto Invoke aus');
  Assert.IsTrue(TDpccIdeStartValues.UserFlag(mInput, TDpccIdeCheck.cAutoInvoke, False), 'Wert des Nutzers davor');
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'nach dem Plan: Wert des Nutzers');
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.OpenAfterDot := False;
  TDpccIdeStartValues.Adopt(mInput, mSettings);
  Assert.IsTrue(mSettings.OpenAfterDot, 'Übernahme: an, nicht der Wert von dpcc');
  // Ohne Wert davor (Auto Invoke fehlte = an): die Vorgabe, nicht das von dpcc geschriebene False.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoInvoke), 'von dpcc angelegt');
  Assert.IsTrue(TDpccIdeStartValues.OpenAfterDot(mInput), 'fehlte: an');
  // Ein Wert ohne Merker (Programmierhilfe fasst dpcc unter Delphi 12 nicht an) gilt, wie er steht.
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  Assert.IsFalse(TDpccIdeStartValues.OpenAfterDot(mInput), 'Programmierhilfe vom Nutzer aus');
end;

procedure TDpccIdeCheckTests.Delphi12ProviderChoice;
var
  mInput, mChoice: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mTrigger: TDpccIdeContextTrigger;
begin
  // Plugin (DelphiLSP), im Dialog dpcc gewählt: ProviderChosen plant den Start mit dpcc als Vorgabe.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mChoice := Clone(mInput);
  mChoice.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mChoice, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'dpcc gewählt: Plugin');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Anbieter in der Registry zurück auf DelphiLSP');
  Assert.IsTrue(ContainsText(mPlan.Notice, 'Neustart von Delphi 12'), mPlan.Notice);
  mPlan.ApplyTo(mInput);
  // Mit OK schreibt die IDE danach dpcc; die Gegenprüfung (MasterOn, ohne Vorgabe) liest die Registry.
  mInput.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Gegenprüfung: wieder DelphiLSP');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(WritesAt(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn), cSrc),
    'beim Beenden: Anbieter bleibt DelphiLSP');
  // In keinem Anlass wird der Anbieter dpcc, auch nicht mit dpcc als Vorgabe (LastProvider von AtExit).
  mChoice := Clone(mInput);
  mChoice.ProviderId := TDpccIdeCheck.cDpccId;
  mChoice.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDpccId);
  for mTrigger := Low(TDpccIdeContextTrigger) to High(TDpccIdeContextTrigger) do
  begin
    mPlan := TDpccIdeContext.Plan(mChoice, mTrigger);
    Assert.IsFalse(SameText(mPlan.ProviderAfter, TDpccIdeCheck.cDpccId), 'nie dpcc, Anlass ' +
      IntToStr(Ord(mTrigger)));
    if HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) then
    begin
      Assert.AreNotEqual(TDpccIdeCheck.cDpccId, mWrite.Value, 'nie dpcc geschrieben, Anlass ' +
        IntToStr(Ord(mTrigger)));
    end;
  end;
  // Aus bzw. Server, im Dialog dpcc gewählt: Wunsch nach Plugin, Anbieter DelphiLSP.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Aus + dpcc gewählt: Plugin');
  Assert.IsTrue(mPlan.EnabledChanged and mPlan.OperatingModeChanged, 'umgestellt');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Aus + dpcc gewählt: Anbieter DelphiLSP');
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(TDpccIdeContext.Plan(mInput,
    TDpccIdeContextTrigger.Start).OperatingMode), 'Server + dpcc gewählt: Plugin');
  // Plugin, im Dialog DelphiLSP gewählt (ProviderChosen(False)): bleibt Plugin, kein Wechsel nach Aus oder Server.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin + DelphiLSP gewählt: Plugin');
  Assert.IsFalse(mPlan.OperatingModeChanged, 'nicht umgestellt');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter unberührt');
  Assert.AreEqual(Ord(TDpccIdeContextTrigger.MasterOn), Ord(TDpccIdeContext.ModeTrigger(mPlan.OperatingMode)),
    'Gegenprüfung danach: Plugin');
  // Server bzw. Aus, DelphiLSP gewählt: bleibt.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(TDpccIdeContext.Plan(mInput,
    TDpccIdeContextTrigger.Start).OperatingMode), 'Server + DelphiLSP: Server');
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccIdeContext.Plan(mInput,
    TDpccIdeContextTrigger.Start).OperatingMode), 'Aus + DelphiLSP: Aus');
end;

procedure TDpccIdeCheckTests.Delphi12PluginStatusAndLogLines;
var
  mInput: TDpccIdeCheckInput;
  mResult: TDpccIdeCheckResult;
  mStatus: string;
  mPlan: TDpccIdeContextPlan;
begin
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mInput.RunningProviderId := TDpccIdeCheck.cDelphiLspId;
  // Vor dem Abgleich: Die Prüfung nennt nur die Schalter, die dpcc stellt, und keinen Fehler am Anbieter.
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Hint), 'Anbieter DelphiLSP: kein Hinweis');
  Assert.IsFalse(MatchText(TDpccIdeCheck.cProviderValue, mResult.DeviationNames), 'Anbieter keine Abweichung');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'danach keine Abweichung: ' + mResult.Report);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Hint), 'danach kein Hinweis: ' + mResult.Report);
  Assert.IsTrue(StartsText('IDE-Einstellungen: keine Abweichung', mResult.LogLine), mResult.LogLine);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Plugin (Delphi 12): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP ' +
    '(Borland.CodeInsight.LSP.Pascal)', mStatus), mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'nächsten Start'), 'nichts wartet: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Abweichung:'), 'keine Abweichung: ' + mStatus);
  // Die IDE arbeitet noch mit dpcc (Wahl im Dialog bzw. Altbestand): DelphiLSP wartet auf den Neustart.
  mInput.RunningProviderId := TDpccIdeCheck.cDpccId;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(ContainsText(mStatus, 'Der Anbieter wird beim nächsten Start von Delphi wieder DelphiLSP.'), mStatus);
  // Ohne laufenden Anbieter (nicht ermittelt): nichts offen.
  mInput.RunningProviderId := '';
  Assert.IsFalse(ContainsText(TDpccIdeContext.StatusText(mInput), 'nächsten Start'), 'ohne laufenden Anbieter');
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Plugin (Delphi 12): the IDE''s Code Insight provider stays DelphiLSP', mStatus),
    mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.German;
  // Plugin mit OK aus Aus: Hinweis auf die Optionen, die erst nach dem Neustart gelten.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(StartsText('IDE-Kontext (Hauptschalter an): Borland.CodeInsight.LSP.Pascal → dpcc an (Delphi 12: ' +
    'Manager bleibt DelphiLSP); Betriebsart Plugin (geändert)', mPlan.LogLine), mPlan.LogLine);
  Assert.IsFalse(ContainsText(mPlan.LogLine, 'Anbieter →'), mPlan.LogLine);
  Assert.IsTrue(StartsText('Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (', mPlan.Notice),
    mPlan.Notice);
  // Eine Gegenprüfung ohne Änderung bringt keinen Hinweis.
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).Notice, 'Gegenprüfung');
end;

const
  /// <summary>Help Insight und ToolTip Watches: seit Schritt 3b in beiden Betriebsarten Ziele des Plans.</summary>
  cTooltipNames: array[0..1] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches);

/// <summary>Stand des Nutzers unter Delphi 12 am 03.12.2026 (aus der Registry gelesen): Betriebsart Plugin, Anbieter
/// DelphiLSP, nur der Ort von DelphiLSP. Auto Invoke, Auto Code Parameters und Declaration Information tragen einen
/// Merker; Help Insight und ToolTip Watches stehen ohne Merker auf False. Die Überführung des Altbestands steht aus.
/// </summary>
function LegacyDelphi12: TDpccIdeCheckInput;
begin
  Result := Delphi12;
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
  Result.Add(cLsp, TDpccIdeCheck.cAutoInvoke, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
  Result.SetValue(cLsp, TDpccIdeCheck.cToolTipWatches, 'False');
  Result.Markers := [
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cDeclarationInformation, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoInvoke, 'False'#9'=True')];
  Result.Dpcc.LegacyTooltipPending := True;
end;

/// <summary>Steht der Name des Merkers für AKey\AName in MarkerDeletes von APlan?</summary>
function DeletesMarker(const APlan: TDpccIdeContextPlan; const ABaseKey, AKey, AName: string): Boolean;
begin
  Result := MatchText(TDpccIdeContext.MarkerName(ABaseKey, AKey, AName), APlan.MarkerDeletes);
end;

procedure TDpccIdeCheckTests.ServerSetsTooltipSwitchesWithMarkers(ABaseKey: string);
var
  mInput, mStart, mCheck: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mResult: TDpccIdeCheckResult;
  mValue: TDpccIdeRegValue;
  mName: string;
begin
  // Betriebsart Aus mit DelphiLSP; der Nutzer hat beide Schalter selbst aus (an beiden Orten).
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  for mName in cTooltipNames do
  begin
    mInput.SetValue(cLsp, mName, 'False');
    mInput.SetValue(cPas, mName, 'False');
  end;
  mStart := Clone(mInput);
  // Die Prüfung kennt beide im Server-Betrieb als Ziel: aus = Abweichung.
  mCheck := Clone(mInput);
  mCheck.Dpcc := ServerState;
  mResult := TDpccIdeCheck.Evaluate(mCheck);
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(MatchText(mName, mResult.DeviationNames), mName + ': Abweichung im Server-Betrieb: ' +
      mResult.Report);
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.AreEqual(2, Integer(Length(mPlan.Writes)), 'genau die beiden Schalter: ' + mPlan.LogLine);
  Assert.AreEqual(2, Integer(Length(mPlan.MarkerWrites)), 'zwei Merker');
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True') and not mWrite.Delete,
      mName + ': an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.AreEqual(TDpccIdeContext.MarkerName(ABaseKey, cLsp, mName), mMarker.StoreName, mName + ': Name');
    Assert.AreEqual('True'#9'=False', TDpccIdeContext.EncodeMarker(mMarker), mName + ': True, davor False');
    Assert.IsTrue(MatchText(mName, mPlan.SetNames), mName + ': als gesetzt gemeldet');
    Assert.IsTrue(ContainsText(mPlan.Notice, mName), mName + ' im Hinweis: ' + mPlan.Notice);
  end;
  Assert.IsFalse(WritesAt(mPlan, cPas), 'Borland.EditOptions.Pascal unberührt');
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'keine Überführung, wenn sie nicht aussteht');
  Assert.IsTrue(ContainsText(mPlan.LogLine, 'gesetzt: Help Insight, ToolTip Watches'), mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'danach keine Abweichung: ' + mResult.Report);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'Start danach: nichts');
  // Aus: die Werte des Nutzers, Merker entfallen.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False'), mName + ': zurück');
    Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
  end;
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mStart.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), 'am Ende: ' + mValue.Key + '\' +
      mValue.Name);
  end;
  // Fehlt der Wert (Vorgabe der IDE = an): nichts zu schreiben, kein Merker.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  for mName in cTooltipNames do
  begin
    mInput.RemoveValue(cLsp, mName);
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'fehlt = an: nichts zu schreiben');
  Assert.AreEqual(0, Integer(Length(mPlan.MarkerWrites)), 'fehlt = an: kein Merker');
end;

procedure TDpccIdeCheckTests.PluginSetsTooltipSwitchesWithMarkers(ABaseKey: string);
var
  mInput, mStart: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mValue: TDpccIdeRegValue;
  mKeys: TArray<string>;
  mKey, mName: string;
begin
  // Betriebsart Aus mit DelphiLSP, alles an.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mStart := Clone(mInput);
  mKeys := TDpccIdeCheck.DpccKeys(mInput);
  if ABaseKey = cBase12 then
  begin
    Assert.AreEqual(cLsp, string.Join(',', mKeys), 'Delphi 12: nur der Satz von DelphiLSP');
  end
  else
  begin
    Assert.AreEqual(2, Integer(Length(mKeys)), 'Delphi 13: beide Orte');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin');
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasWrite(mPlan, mKey, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
        mKey + '\' + mName + ': aus');
      Assert.IsTrue(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': Merker');
      Assert.AreEqual(TDpccIdeContext.MarkerName(ABaseKey, mKey, mName), mMarker.StoreName, mName + ': Name');
      Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
    end;
  end;
  if ABaseKey = cBase12 then
  begin
    Assert.IsFalse(WritesAt(mPlan, cPas), 'Delphi 12: Borland.EditOptions.Pascal unberührt');
  end;
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'keine Überführung, wenn sie nicht aussteht');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).HasChanges, 'Gegenprüfung: nichts');
  // Aus: alles wie vorher, Merker entfallen.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasWrite(mPlan, mKey, mName, mWrite) and (mWrite.Value = 'True'), mKey + '\' + mName +
        ': zurück');
    end;
  end;
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  for mValue in mStart.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), 'am Ende: ' + mValue.Key + '\' +
      mValue.Name);
  end;
end;

procedure TDpccIdeCheckTests.PluginServerOffEndsAtOriginalTooltipValues(ABaseKey: string);
var
  mInput, mStart: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mValue: TDpccIdeRegValue;
  mName: string;

  procedure Step(ATrigger: TDpccIdeContextTrigger; const AWhat: string);
  begin
    mPlan := TDpccIdeContext.Plan(mInput, ATrigger);
    mPlan.ApplyTo(mInput);
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, ATrigger).HasChanges, AWhat + ': Gegenprüfung ohne Änderung');
  end;

  procedure ExpectLsp(const AWhat, AName, AValue, AOriginal: string);
  var
    mKnown: TDpccIdeMarker;
  begin
    Assert.AreEqual(AValue, ValueOf(mInput, cLsp, AName), AWhat + ': ' + AName);
    Assert.IsTrue(mInput.TryGetMarker(cLsp, AName, mKnown), AWhat + ': Merker ' + AName);
    Assert.AreEqual(AValue, mKnown.Written, AWhat + ': ' + AName + ' geschrieben');
    Assert.IsTrue(mKnown.OriginalExists, AWhat + ': ' + AName + ' mit Wert davor');
    Assert.AreEqual(AOriginal, mKnown.Original, AWhat + ': ' + AName + ' Wert vor dem ersten Eingriff');
  end;

begin
  // Werte des Nutzers: Help Insight an, ToolTip Watches aus (an beiden Orten).
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cToolTipWatches, 'False');
  mInput.SetValue(cPas, TDpccIdeCheck.cToolTipWatches, 'False');
  mStart := Clone(mInput);

  // Aus → Plugin: Help Insight aus (Merker), ToolTip Watches passte schon (kein Merker, der Wert gehört dem Nutzer).
  Step(TDpccIdeContextTrigger.MasterOn, 'Aus → Plugin');
  ExpectLsp('Aus → Plugin', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), 'Aus → Plugin: ToolTip Watches');
  Assert.IsFalse(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cToolTipWatches, mMarker),
    'Aus → Plugin: kein Merker für den Wert des Nutzers');

  // Plugin → Server: beide an; Help Insight behält True als Wert davor (nicht den Zwischenwert False), ToolTip
  // Watches bekommt jetzt seinen Merker mit dem Wert des Nutzers.
  Step(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server');
  ExpectLsp('Plugin → Server', TDpccIdeCheck.cHelpInsight, 'True', 'True');
  ExpectLsp('Plugin → Server', TDpccIdeCheck.cToolTipWatches, 'True', 'False');

  // Die IDE schreibt beim OK ihren Stand aus dem Speicher zurück (die Sitzung lief noch als Plugin): Die Gegenprüfung
  // setzt erneut, und der Zwischenwert wird nicht zum Wert davor.
  for mName in cTooltipNames do
  begin
    mInput.SetValue(cLsp, mName, 'False');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': erneut an');
  end;
  mPlan.ApplyTo(mInput);
  ExpectLsp('nach dem Rückschreiben der IDE', TDpccIdeCheck.cHelpInsight, 'True', 'True');
  ExpectLsp('nach dem Rückschreiben der IDE', TDpccIdeCheck.cToolTipWatches, 'True', 'False');

  // Server → Plugin → Server: Die Merker wandern mit, der Wert davor bleibt.
  Step(TDpccIdeContextTrigger.MasterOn, 'Server → Plugin');
  ExpectLsp('Server → Plugin', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  ExpectLsp('Server → Plugin', TDpccIdeCheck.cToolTipWatches, 'False', 'False');
  Step(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server (zweites Mal)');
  ExpectLsp('Plugin → Server (zweites Mal)', TDpccIdeCheck.cHelpInsight, 'True', 'True');
  ExpectLsp('Plugin → Server (zweites Mal)', TDpccIdeCheck.cToolTipWatches, 'True', 'False');

  // Server → Aus: die Werte von vor dpcc, keine Merker.
  Step(TDpccIdeContextTrigger.MasterOff, 'Server → Aus');
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'am Ende: Help Insight an');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), 'am Ende: ToolTip Watches aus');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'am Ende: keine Merker');
  for mValue in mStart.Values do
  begin
    Assert.AreEqual(mValue.Value, ValueOf(mInput, mValue.Key, mValue.Name), 'am Ende: ' + mValue.Key + '\' +
      mValue.Name);
  end;
end;

procedure TDpccIdeCheckTests.LegacyTooltipValuesGetMarkersDelphi12;
const
  cHelpMarker = 'IdeSet 23.0 Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal\Help Insight';
  cWatchesMarker = 'IdeSet 23.0 Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal\ToolTip Watches';
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mResult: TDpccIdeCheckResult;
  mName: string;
begin
  // Ohne Überführung (wie vor Schritt 3b bzw. nach ihr): Der Plan findet nichts zu tun, False gilt als Wert des
  // Nutzers.
  mInput := LegacyDelphi12;
  mInput.Dpcc.LegacyTooltipPending := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin bleibt');
  Assert.IsFalse(mPlan.HasChanges, 'ohne Überführung nichts: ' + mPlan.LogLine);
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'nichts überführt');

  // Nächster Start von Delphi 12 mit diesem Stand: nur die beiden Merker, kein Wert der IDE ändert sich.
  mInput := LegacyDelphi12;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin bleibt');
  Assert.IsFalse(mPlan.OperatingModeChanged or mPlan.ProviderChanged, 'Betriebsart und Anbieter bleiben');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'kein Wert der IDE geändert: ' + mPlan.LogLine);
  Assert.AreEqual(0, Integer(Length(mPlan.MarkerDeletes)), 'kein Merker gelöscht');
  Assert.AreEqual(2, Integer(Length(mPlan.MarkerWrites)), 'genau zwei Merker');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Merker Help Insight');
  Assert.AreEqual(cHelpMarker, mMarker.StoreName, 'Name in der Registry');
  Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), 'False, davor True');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cToolTipWatches, mMarker), 'Merker ToolTip Watches');
  Assert.AreEqual(cWatchesMarker, mMarker.StoreName, 'Name in der Registry');
  Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), 'False, davor True');
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'überführt');
  Assert.AreEqual('Help Insight,ToolTip Watches', string.Join(',', mPlan.LegacyNames), 'Namen');
  Assert.AreEqual(0, Integer(Length(mPlan.SetNames)) + Integer(Length(mPlan.RestoredNames)),
    'nichts gesetzt, nichts zurückgedreht');
  Assert.AreEqual('', mPlan.Notice, 'kein Hinweis: in der IDE ändert sich nichts');
  Assert.IsTrue(mPlan.HasChanges, 'die Merker sind zu schreiben');
  Assert.IsTrue(ContainsText(mPlan.LogLine,
    'Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches'), mPlan.LogLine);
  Assert.IsFalse(ContainsText(mPlan.LogLine, 'nichts zu ändern'), mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.Dpcc.LegacyTooltipPending, 'Überführung erledigt');
  Assert.AreEqual(5, Integer(Length(mInput.Markers)), 'drei alte und zwei neue Merker');
  for mName in cTooltipNames do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), mName + ': bleibt im Plugin-Betrieb aus');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsFalse(mPlan.HasChanges, 'zweiter Start: nichts: ' + mPlan.LogLine);
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'zweiter Start: keine Überführung mehr');

  // Wechsel auf Server (OK): alle sechs Optionen an; Help Insight und ToolTip Watches mit True als Wert davor.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(6, Integer(Length(mPlan.Writes)), 'sechs Optionen: ' + mPlan.LogLine);
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.AreEqual('True'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': True, davor True');
  end;
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cErrorInsight, mWrite), 'Error Insight unberührt');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'Server: keine Abweichung: ' + mResult.Report);
  Assert.AreEqual(6, Integer(Length(mInput.Markers)), 'sechs Merker für den Server');

  // Aus: der Wert von vor dpcc (True), nicht das False des Altbestands.
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  for mName in [TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cAutoInvoke] do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), 'Aus: ' + mName);
  end;
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Aus: Programmierhilfe');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), 'Aus: Code-Parameter');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Aus: keine Merker');

  // Überführung steht aus, gespeichert ist schon Server (Start): gleich True, Merker „True, davor True“.
  mInput := LegacyDelphi12;
  mInput.Dpcc := ServerState;
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Server: überführt');
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.AreEqual('True'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': True, davor True');
    Assert.IsFalse(DeletesMarker(mPlan, cBase12, cLsp, mName), mName + ': Merker nicht gelöscht');
  end;
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'Server: danach nichts');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  for mName in cTooltipNames do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), 'Server → Aus: ' + mName);
  end;

  // Betriebsart Aus: Die Überführung bleibt offen, an den beiden Werten ändert sich nichts.
  mInput := LegacyDelphi12;
  mInput.Dpcc := State(False, True, True);
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Aus');
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'Aus: nicht überführt');
  Assert.AreEqual(0, Integer(Length(mPlan.LegacyNames)), 'Aus: keine Namen');
  for mName in cTooltipNames do
  begin
    Assert.IsFalse(HasWrite(mPlan, cLsp, mName, mWrite), 'Aus: ' + mName + ' unberührt');
    Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, mName, mMarker), 'Aus: kein Merker für ' + mName);
  end;
  mPlan.ApplyTo(mInput);
  Assert.IsTrue(mInput.Dpcc.LegacyTooltipPending, 'Aus: steht weiter aus');
  // Später Plugin mit OK: jetzt die Überführung.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Aus → Plugin: überführt');
  for mName in cTooltipNames do
  begin
    Assert.IsFalse(HasWrite(mPlan, cLsp, mName, mWrite), 'Aus → Plugin: ' + mName + ' bleibt False');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), 'Aus → Plugin: Merker für ' + mName);
    Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
  end;
end;

procedure TDpccIdeCheckTests.LegacyTooltipValuesGetMarkersDelphi13;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mKey, mName: string;
begin
  // Stand des Nutzers unter Delphi 13: Plugin, Anbieter dpcc, Help Insight und ToolTip Watches an beiden Orten ohne
  // Merker auf False. Ohne Überführung: nichts zu tun (UserMarkersBeforeUpdate).
  mInput := UserDelphi13;
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin bleibt');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'kein Wert der IDE geändert: ' + mPlan.LogLine);
  Assert.AreEqual(0, Integer(Length(mPlan.MarkerDeletes)), 'kein Merker gelöscht');
  Assert.AreEqual(4, Integer(Length(mPlan.MarkerWrites)), 'vier Merker (zwei Orte, zwei Schalter)');
  for mKey in [cPas, cLsp] do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': Merker');
      Assert.AreEqual(TDpccIdeContext.MarkerName(cBase13, mKey, mName), mMarker.StoreName, mName + ': Name');
      Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
    end;
  end;
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'überführt');
  Assert.AreEqual('Help Insight,ToolTip Watches', string.Join(',', mPlan.LegacyNames), 'jeder Name einmal');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'zweiter Start: nichts');

  // Wechsel auf Server: am Ort von DelphiLSP an (Merker „True, davor True“), Borland.EditOptions.Pascal zurück auf
  // True, dort ohne Merker.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.AreEqual('True'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': True, davor True');
    Assert.IsTrue(HasWrite(mPlan, cPas, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Pascal zurück');
    Assert.IsTrue(DeletesMarker(mPlan, cBase13, cPas, mName), mName + ': Merker an Pascal entfällt');
  end;
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  for mKey in [cPas, cLsp] do
  begin
    for mName in cTooltipNames do
    begin
      Assert.AreEqual('True', ValueOf(mInput, mKey, mName), 'Aus: ' + mKey + '\' + mName);
    end;
  end;
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Aus: keine Merker');

  // Überführung steht aus und der Nutzer wählt gleich Server: Die Merker an Borland.EditOptions.Pascal standen nie in
  // der Registry, also schreibt und löscht der Plan dort keinen; der Wert geht trotzdem zurück auf True.
  mInput := UserDelphi13;
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Server: überführt');
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cPas, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Pascal zurück');
    Assert.IsFalse(HasMarkerWrite(mPlan, cPas, mName, mMarker), mName + ': kein Merker an Pascal');
    Assert.IsFalse(DeletesMarker(mPlan, cBase13, cPas, mName), mName + ': kein Löschen an Pascal');
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': Server an');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker am Ort von DelphiLSP');
    Assert.AreEqual('True'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': True, davor True');
    Assert.IsFalse(DeletesMarker(mPlan, cBase13, cLsp, mName), mName + ': Merker nicht gelöscht');
  end;
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
end;

procedure TDpccIdeCheckTests.LegacyTooltipOnlyWithoutMarker;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mLegacy: TDpccIdeMarker;
  mName: string;
begin
  // Ein älterer DWORD-Merker für Help Insight sagt schon, was davor stand: keine Überführung für diesen Wert, der
  // Merker bleibt. ToolTip Watches ohne Merker wird überführt.
  mInput := LegacyDelphi12;
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase12,
    'IdeHelpInsightDisabled 23.0 Borland.EditOptions.Borland.CodeInsight.LSP.Pascal', 1, mLegacy), 'DWORD-Merker');
  mInput.Markers := mInput.Markers + [mLegacy];
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(TDpccIdeCheck.cToolTipWatches, string.Join(',', mPlan.LegacyNames), 'nur ToolTip Watches');
  Assert.AreEqual(1, Integer(Length(mPlan.MarkerWrites)), 'ein Merker');
  Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Help Insight: kein neuer Merker');
  Assert.IsFalse(MatchText(mLegacy.StoreName, mPlan.MarkerDeletes), 'DWORD-Merker bleibt');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'kein Wert geändert');

  // Ein neuer Merker mit dem Wert des Nutzers (False): Er gilt, Server → Aus endet bei False.
  mInput := LegacyDelphi12;
  mInput.Markers := mInput.Markers + [MarkerAt(cBase12, cLsp, TDpccIdeCheck.cHelpInsight, 'False'#9'=False')];
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(TDpccIdeCheck.cToolTipWatches, string.Join(',', mPlan.LegacyNames), 'nur ToolTip Watches');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Merker Help Insight');
  Assert.AreEqual('True'#9'=False', TDpccIdeContext.EncodeMarker(mMarker), 'Wert des Nutzers bleibt gemerkt');
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'Aus: Wert des Nutzers');
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), 'Aus: Vorgabe der IDE');

  // True und fehlende Werte sind kein Altbestand: Der Plan arbeitet wie sonst, die Überführung gilt als erledigt.
  mInput := Delphi12;
  mInput.Dpcc.LegacyTooltipPending := True;
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cToolTipWatches);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'geprüft');
  Assert.AreEqual(0, Integer(Length(mPlan.LegacyNames)), 'kein Altbestand');
  Assert.IsFalse(ContainsText(mPlan.LogLine, 'Altbestand'), mPlan.LogLine);
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Help Insight wie sonst');
  Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), 'gelesener Wert davor');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cToolTipWatches, mMarker), 'ToolTip Watches wie sonst');
  Assert.AreEqual('False'#9'-', TDpccIdeContext.EncodeMarker(mMarker), 'fehlte davor');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.Dpcc.LegacyTooltipPending, 'erledigt');

  // Eigenes Registry-Profil (bds -r): Der Merker trägt den Profilnamen.
  mInput := LegacyDelphi12;
  mInput.BaseKey := cTestProfile12;
  mInput.Markers := nil;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Profil: Merker');
  Assert.AreEqual('IdeSet dpccSwitchTest 23.0 Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal\' +
    'Help Insight', mMarker.StoreName, 'Profil: Name');

  // Ohne Basisschlüssel (keine IDE): keine Überführung, sie bleibt offen.
  mInput := LegacyDelphi12;
  mInput.BaseKey := '';
  mInput.Markers := nil;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'ohne Basisschlüssel nicht');
  Assert.AreEqual(0, Integer(Length(mPlan.LegacyNames)), 'ohne Basisschlüssel keine Namen');

  // Eigener Tooltip aus: Plugin braucht die Schalter nicht; der Altbestand geht zurück auf die Vorgabe der IDE, ohne
  // Merker (es gab keinen zu löschen und es bleibt keiner).
  mInput := LegacyDelphi12;
  mInput.Dpcc.HoverTooltip := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Tooltip aus: überführt');
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True'), mName + ': zurück auf True');
    Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
    Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': kein Merker');
    Assert.IsFalse(DeletesMarker(mPlan, cBase12, cLsp, mName), mName + ': kein Löschen');
  end;
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'danach nichts');
end;

procedure TDpccIdeCheckTests.LegacyTooltipFlagFromSettings;
const
  cName12 = 'IdeAdopted 23.0 TooltipMarkers';
var
  mSettings, mLoaded: TDpccPluginSettings;
  mStore: IDpccMemorySettingsStore;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsFalse(mSettings.TooltipMarkersAdopted, 'Vorgabe: nicht festgehalten');
  Assert.IsFalse(TDpccIdeDpccState.From(mSettings).LegacyTooltipPending, 'ohne Version nie');
  mSettings.IdeVersion := '23.0';
  Assert.IsTrue(TDpccIdeDpccState.From(mSettings).LegacyTooltipPending, 'steht aus');
  mSettings.TooltipMarkersAdopted := True;
  Assert.IsFalse(TDpccIdeDpccState.From(mSettings).LegacyTooltipPending, 'erledigt');
  // Nur SaveAdoption schreibt den Merker, je Version (und Profil).
  Assert.AreEqual(cName12, TDpccPluginSettings.AdoptedName(TDpccPluginSettings.cAdoptedTooltipMarkers, '23.0'),
    'Name');
  Assert.AreEqual('IdeAdopted dpccSwitchTest 23.0 TooltipMarkers', TDpccPluginSettings.AdoptedName(
    TDpccPluginSettings.cAdoptedTooltipMarkers, TDpccCodeInsightKeys.ScopeText(cTestProfile12)), 'Name je Profil');
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.SaveAdoption(mStore);
  Assert.AreEqual(1, Integer(Length(mStore.Names)), string.Join(', ', mStore.Names));
  Assert.AreEqual('1', mStore.Text(cName12), 'Merker je Version');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '37.0';
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.TooltipMarkersAdopted, 'andere Version');
  Assert.IsTrue(TDpccIdeDpccState.From(mLoaded).LegacyTooltipPending, 'andere Version: steht aus');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '23.0';
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.TooltipMarkersAdopted, 'dieselbe Version');
  Assert.IsFalse(TDpccIdeDpccState.From(mLoaded).LegacyTooltipPending, 'dieselbe Version: erledigt');
  // Save (OK auf der Seite) schreibt den Merker nicht.
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.Save(mStore);
  Assert.IsFalse(MatchText(cName12, mStore.Names), 'Save schreibt den Merker nicht');
  // Ohne Version schreibt auch SaveAdoption nichts.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.TooltipMarkersAdopted := True;
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.SaveAdoption(mStore);
  Assert.AreEqual(0, Integer(Length(mStore.Names)), string.Join(', ', mStore.Names));
end;

procedure TDpccIdeCheckTests.TooltipPlansNeverTouchErrorInsight;
const
  cLevel = 'ErrorInsightLevel';
  cSteps: array[0..6] of TDpccIdeContextTrigger = (TDpccIdeContextTrigger.MasterOn, TDpccIdeContextTrigger.ServerOn,
    TDpccIdeContextTrigger.Start, TDpccIdeContextTrigger.MasterOn, TDpccIdeContextTrigger.ServerOn,
    TDpccIdeContextTrigger.MasterOff, TDpccIdeContextTrigger.Start);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mBase, mKey, mName, mWhat: string;
  mPending: Boolean;
  mStep: Integer;
begin
  for mBase in [cBase12, cBase13] do
  begin
    for mPending := False to True do
    begin
      // Werte des Nutzers: Error Insight aus, eine eigene Stufe; die beiden Tooltip-Schalter aus (ohne Merker).
      mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
      mInput.Dpcc.LegacyTooltipPending := mPending;
      for mKey in [cLsp, cPas] do
      begin
        mInput.SetValue(mKey, TDpccIdeCheck.cErrorInsight, 'False');
        mInput.Add(mKey, cLevel, '2');
        for mName in cTooltipNames do
        begin
          mInput.SetValue(mKey, mName, 'False');
        end;
      end;
      for mStep := Low(cSteps) to High(cSteps) do
      begin
        mWhat := Format('%s, Altbestand %s, Schritt %d', [mBase, BoolToStr(mPending, True), mStep]);
        mPlan := TDpccIdeContext.Plan(mInput, cSteps[mStep]);
        for mWrite in mPlan.Writes do
        begin
          Assert.IsFalse(SameText(mWrite.Name, TDpccIdeCheck.cErrorInsight) or SameText(mWrite.Name, cLevel),
            mWhat + ': schreibt ' + mWrite.Key + '\' + mWrite.Name);
        end;
        for mMarker in mPlan.MarkerWrites do
        begin
          Assert.IsFalse(SameText(mMarker.Name, TDpccIdeCheck.cErrorInsight) or SameText(mMarker.Name, cLevel),
            mWhat + ': Merker für ' + mMarker.Name);
        end;
        mPlan.ApplyTo(mInput);
        for mKey in [cLsp, cPas] do
        begin
          Assert.AreEqual('False', ValueOf(mInput, mKey, TDpccIdeCheck.cErrorInsight), mWhat + ': Error Insight');
          Assert.AreEqual('2', ValueOf(mInput, mKey, cLevel), mWhat + ': ErrorInsightLevel');
        end;
      end;
    end;
  end;
end;

procedure TDpccIdeCheckTests.ServerLogLineSaysRedirect(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
begin
  // Betriebsart Server: dpcc.LspServer.exe antwortet; „dpcc aus“ stimmte dafür nicht.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server');
  Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → Umleitung von DelphiLSP auf ' +
    'dpcc.LspServer.exe (eigene Fenster und eingebauter Server von dpcc aus); Betriebsart ' +
    TDpccOperatingModes.LogName(TDpccOperatingMode.Server), mPlan.LogLine), mPlan.LogLine);
  Assert.IsFalse(ContainsText(mPlan.LogLine, '→ dpcc aus'), mPlan.LogLine);
  // Server mit OK.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(StartsText('IDE-Kontext (Betriebsart Server): Borland.CodeInsight.LSP.Pascal → Umleitung von ' +
    'DelphiLSP auf dpcc.LspServer.exe', mPlan.LogLine), mPlan.LogLine);
  // Betriebsart Aus: dort ist dpcc wirklich aus.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'bleibt Aus');
  Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc aus; Betriebsart ' +
    TDpccOperatingModes.LogName(TDpccOperatingMode.Off), mPlan.LogLine), mPlan.LogLine);
end;

procedure TDpccIdeCheckTests.StatusFirstLineWithPendingSwitch;
var
  mInput: TDpccIdeCheckInput;
  mStatus: string;
begin
  // Delphi 12: Server gewählt, die Sitzung arbeitet bis zum Neustart als Plugin.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mStatus := TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Plugin);
  Assert.IsTrue(StartsText('Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter ' +
    'in der Betriebsart Plugin.', mStatus), mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Die IDE startet dpcc.LspServer.exe'), 'gewählte nicht als wirksam: ' + mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Von dpcc gesetzt'), 'übrige Zeilen bleiben: ' + mStatus);
  // Wirksam ist die gewählte: wie ohne Angabe.
  Assert.AreEqual(TDpccIdeContext.StatusText(mInput), TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Server),
    'kein Wechsel offen');
  Assert.IsTrue(StartsText('Betriebsart Server: Die IDE startet dpcc.LspServer.exe',
    TDpccIdeContext.StatusText(mInput)), TDpccIdeContext.StatusText(mInput));
  // Plugin gewählt, die Sitzung arbeitet als Server.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mStatus := TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Server);
  Assert.IsTrue(StartsText('Betriebsart Plugin gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter ' +
    'in der Betriebsart Server.', mStatus), mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Betriebsart Plugin (Delphi 12): Der Code-Insight-Anbieter'), mStatus);
  // Aus gewählt, die Sitzung arbeitet als Server.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mStatus := TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Server);
  Assert.IsTrue(StartsText('Betriebsart Aus gilt nach dem Neustart von Delphi 12;', mStatus), mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'dpcc ist aus'), 'Aus gilt noch nicht: ' + mStatus);
  // Delphi 13: Wirksam ist immer die gewählte; eine abweichende Angabe ändert die Zeilen nicht.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  Assert.AreEqual(TDpccIdeContext.StatusText(mInput), TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Plugin),
    'Delphi 13');
  // Englisch.
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mStatus := TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Plugin);
  Assert.IsTrue(StartsText('Mode Server takes effect after restarting Delphi 12; until then dpcc keeps working in ' +
    'mode Plugin.', mStatus), mStatus);
end;

procedure TDpccIdeCheckTests.StartNoticeForWrittenOptions;
const
  cLine = 'Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (%s). Die IDE liest sie erst beim nächsten ' +
    'Start von Delphi 12; bis dahin gelten die bisherigen.';
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mNames: string;
begin
  // Delphi 12, Plugin, Abgleich beim Start stellt Schalter: Der Plan selbst sagt dazu nichts, die Zeile schon.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsTrue(Length(mPlan.SetNames) + Length(mPlan.RestoredNames) > 0, 'der Plan schreibt: ' + mPlan.LogLine);
  Assert.AreEqual('', mPlan.Notice, 'Plan ohne Hinweis beim Start');
  mNames := string.Join(', ', mPlan.SetNames + mPlan.RestoredNames);
  Assert.AreEqual(Format(cLine, [mNames]), TDpccIdeContext.StartNotice(mPlan, cBase12));
  Assert.AreEqual(Format(cLine, [mNames]), TDpccIdeContext.StartNotice(mPlan, '23.0'), 'Version statt Schlüssel');
  // Delphi 13: Dort gibt es die Zeile nicht.
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase13), 'Delphi 13');
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, ''), 'ohne Version');
  // Danach ist nichts mehr zu schreiben: keine Zeile.
  mPlan.ApplyTo(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'nichts geschrieben');
  // Erster Start als Plugin (wie Plugin mit OK): Der Hinweis des Plans ist schon diese Zeile, nicht doppelt.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.IsTrue(StartsText('Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (', mPlan.Notice),
    mPlan.Notice);
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'schon im Hinweis des Plans');
  // Server: Was der Plan einschaltet, nennt sein eigener Hinweis; zurückgedrehte Werte nennt die Zeile.
  mPlan := Default(TDpccIdeContextPlan);
  mPlan.OperatingMode := TDpccOperatingMode.Server;
  mPlan.SetNames := [TDpccIdeCheck.cAutoInvoke];
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'Server: nur eingeschaltet');
  mPlan.RestoredNames := [TDpccIdeCheck.cHelpInsight];
  Assert.AreEqual(Format(cLine, [TDpccIdeCheck.cHelpInsight]), TDpccIdeContext.StartNotice(mPlan, cBase12));
  // Der Anbieter hat seinen eigenen Hinweis (wirkt nach dem Neustart).
  mPlan := Default(TDpccIdeContextPlan);
  mPlan.OperatingMode := TDpccOperatingMode.Plugin;
  mPlan.ProviderChanged := True;
  mPlan.RestoredNames := [TDpccIdeCheck.cProviderValue];
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'nur der Anbieter');
  mPlan.RestoredNames := [TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cAutoInvoke];
  Assert.AreEqual(Format(cLine, [TDpccIdeCheck.cAutoInvoke]), TDpccIdeContext.StartNotice(mPlan, cBase12));
  // Aus (Altbestand zurückgedreht): auch das gilt erst nach dem Neustart.
  mPlan := Default(TDpccIdeContextPlan);
  mPlan.OperatingMode := TDpccOperatingMode.Off;
  mPlan.RestoredNames := [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cAutoCodeParameters];
  Assert.AreEqual(Format(cLine, [TDpccIdeCheck.cAutoInvoke + ', ' + TDpccIdeCheck.cAutoCodeParameters]),
    TDpccIdeContext.StartNotice(mPlan, cBase12));
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase13), 'Aus unter Delphi 13');
  // Englisch.
  TDpccTextLanguage.Current := TDpccLanguage.English;
  Assert.IsTrue(StartsText('Delphi 12: dpcc changed Code Insight options of the IDE (',
    TDpccIdeContext.StartNotice(mPlan, cBase12)), TDpccIdeContext.StartNotice(mPlan, cBase12));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccIdeCheckTests);

end.
