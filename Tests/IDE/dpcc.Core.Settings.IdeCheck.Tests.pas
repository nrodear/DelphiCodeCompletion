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
// Betriebsart Server: seit Schritt A2 (siehe unten) für die IDE dasselbe wie Plugin; die Merker, die beim Nutzer aus
// früheren Fassungen stehen (UserDelphi12, UserDelphi13), gelten weiter.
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
// Schritt A2 (Entscheidung vom 04.12.2026): In der Betriebsart Server startet dpcc seinen Sprachserver als eigenen
// Prozess und zeigt dieselben Fenster wie in der Betriebsart Plugin; die Umleitung von DelphiLSP entfällt. Für die
// IDE sind beide Betriebsarten deshalb dasselbe: dieselben Ziele (Delphi 13: Anbieter dpcc; Delphi 12: der Manager
// bleibt DelphiLSP, fünf Optionen in dessen Satz aus), dieselben Merker, derselbe Rückweg; Plugin ↔ Server schreibt
// nichts. Die Tests, die die Ziele der früheren Betriebsart Server erwarteten (Optionen auf True, auch „Schritt 3b“
// oben), sind darauf umgestellt (Kommentar „Schritt A2“). Neu: der Übergang aus dem Stand der früheren Betriebsart
// Server (LegacyServerDelphi12, LegacyServerDelphi13; einmalige Überführung, Merker „IdeAdopted <Version>
// ServerProcess“).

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
    /// <summary>Betriebsart Server beim Start (Delphi 12 und 13), seit Schritt A2 für die IDE wie Plugin: Delphi 12
    /// bleibt mit DelphiLSP und ohne Anbieterwert Server (dpcc arbeitet, der Manager bleibt DelphiLSP, dieselben
    /// Schritte wie Plugin); Delphi 13 wird mit DelphiLSP Aus wie Plugin, außer beim einmaligen Altbestand aus der
    /// Zeit der Umleitung (bleibt Server, Anbieter dpcc). Mit dpcc als Anbieter bleibt Server, mit einem anderen
    /// Anbieter wird Aus.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerModeAtStart(ABaseKey: string);
    /// <summary>Server mit OK gewählt: aus Plugin (Delphi 13, Anbieter dpcc) wird nichts geschrieben, zurück ebenso,
    /// Aus danach geht zum gemerkten Anbieter und zu den Werten davor. Aus Aus (DelphiLSP, anderer Anbieter, ohne
    /// Anbieterwert; Delphi 12 und 13) tut Server an der IDE genau das, was Plugin tut, mit demselben Hinweis.
    /// </summary>
    [Test]
    procedure ServerOnFromEachMode;
    /// <summary>Von Server zu Plugin: nichts an der IDE. Von Server zu Aus (Delphi 12 und 13): alle Werte wie vor
    /// dpcc, Merker entfallen; Delphi 13 stellt den Anbieter zurück (Hinweis), Delphi 12 nennt die Zeile zum Neustart.
    /// </summary>
    [Test]
    procedure ServerToOffAndPlugin;
    /// <summary>Wahl im Code-Insight-Dialog der IDE: dpcc unter Server → bleibt Server, dpcc unter Aus → Plugin; ein
    /// anderer Anbieter unter Plugin oder Server (Delphi 13) → Aus; DelphiLSP unter Server (Delphi 12) → bleibt Server.
    /// </summary>
    [Test]
    procedure ProviderChoiceInDialog;
    /// <summary>Statuszeilen der Betriebsart Server: dieselben wie Plugin bis auf den Namen (Delphi 13: dpcc ist der
    /// Anbieter, ausstehender Neustart; Delphi 12: der Anbieter bleibt DelphiLSP), de/en, ohne Wortlaut der früheren
    /// Umleitung.</summary>
    [Test]
    procedure ServerStatusLines;
    /// <summary>Schritt A2: Server hat für die IDE dieselben Ziele wie Plugin (Delphi 12 und 13): gleiche Ziele,
    /// gleiche Prüfung und gleiche Pläne (mit OK und beim Start) für jede Stellung der eigenen Tooltips und jeden
    /// Anbieter. Ausdrücklich Aus → Server: Delphi 12 stellt im Satz von DelphiLSP fünf Optionen aus (Manager bleibt
    /// DelphiLSP), Delphi 13 stellt den Anbieter auf dpcc und die Tooltip-Schalter an beiden Orten aus; je mit Merker.
    /// Kein Plan schreibt Error Insight oder ErrorInsightLevel.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerHasPluginTargets(ABaseKey: string);
    /// <summary>Schritt A2: Der Wechsel zwischen Plugin und Server (Delphi 12 und 13) schreibt nichts an die IDE,
    /// ändert keinen Merker und sagt nichts an, auch mehrmals hin und her, mit jeder Betriebsart davor und mit dem
    /// gelesenen Stand der Betriebsart Plugin; ein Start in der anderen Betriebsart ändert ebenfalls nichts.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure PluginServerSwitchWritesNothing(ABaseKey: string);
    /// <summary>Schritt A2, Übergang unter Delphi 12 aus dem Stand der früheren Betriebsart Server (sechs Optionen auf
    /// True, Merker „True, davor False“ bzw. „True, davor True“): Beim ersten Start bleibt Server, fünf Optionen gehen
    /// auf False und behalten im Merker den Wert von vor dpcc, Auto Code Completions geht zurück auf den Wert des
    /// Nutzers; die Zeile „liest sie erst beim nächsten Start von Delphi 12“ nennt alle sechs. Der zweite Start
    /// ändert nichts; schreibt die IDE beim Beenden ihren Speicher zurück, geht kein Wert davor verloren; Aus stellt
    /// die Werte von vor dpcc her. Mit dem gelesenen Stand der Betriebsart Plugin ändert der erste Start nichts.
    /// </summary>
    [Test]
    procedure LegacyServerStateDelphi12;
    /// <summary>Server → Aus (Delphi 12 und 13): alle Werte zurück auf die Werte davor, alle Merker entfallen, Error
    /// Insight unberührt; ein vom Nutzer seither geänderter Wert bleibt, sein Merker entfällt trotzdem.</summary>
    [Test]
    procedure ServerToOffRestoresUserValues;
    /// <summary>Schritt A2, Übergang unter Delphi 13 aus dem Stand der früheren Betriebsart Server (Anbieter
    /// DelphiLSP, vier Optionen im Satz von DelphiLSP auf True): Beim ersten Start bleibt Server, der Anbieter wird
    /// dpcc (Hinweis), die Tooltip-Schalter gehen auf False und behalten im Merker den Wert des Nutzers. Danach gilt
    /// DelphiLSP als Anbieter wie bei Plugin als Aus; Aus stellt alles wieder her, wie es vor dpcc war.</summary>
    [Test]
    procedure LegacyServerStateDelphi13;
    /// <summary>Merker aus früheren Fassungen: Namen und Inhalt wie in der Registry gelesen (23.0 und 37.0) und ein
    /// älterer DWORD-Merker; Server plant damit dasselbe wie Plugin, und Aus endet mit den ursprünglichen Werten.
    /// </summary>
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
    /// Delphi 13 (auch mit eigenem Profil), nur wenn dpcc arbeitet (Plugin und seit Schritt A2 ebenso Server), nur in
    /// fehlende Werte von Borland.EditOptions.Pascal, nur wenn der Schlüssel da ist und DelphiLSP den Wert hat; danach
    /// nichts mehr zu tun.</summary>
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
    /// letzten Anlass, Neustart): dpcc gewählt → Plugin; DelphiLSP unter Plugin oder Server → Aus (Delphi 13) bzw.
    /// unverändert (Delphi 12, dort ist DelphiLSP der Anbieter beider Betriebsarten). Der frühere Anlass aus der beim
    /// Schließen gelesenen Betriebsart drehte die Wahl zurück.</summary>
    [Test]
    procedure ChoiceInDialogSurvivesOkAndExit;
    /// <summary>Fehler 2 (die Seite speichert die Betriebsart vor dem Plan), seit Schritt A2: Die Hinweise der
    /// Betriebsart Server sind die der Betriebsart Plugin, gleich welche Betriebsart davor galt; Plugin ↔ Server
    /// ohne Hinweis; kein Wortlaut der früheren Umleitung (de/en).</summary>
    [Test]
    procedure ServerNoticesAreThoseOfPlugin;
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
    /// Plugin ↔ Server), Start in jeder Betriebsart ohne Änderung; seit Schritt A2 schreibt Plugin ↔ Server nichts,
    /// gemerkt bleibt der Wert des Nutzers, alter Merker an Pascal aufgeräumt, am Ende alles wie vorher.</summary>
    [Test]
    procedure Delphi12PluginAndServerShareLspSet;
    /// <summary>Rückweg beim Beenden: Schreibt die IDE beim Beenden ihren Speicher zurück (gesehen in Delphi 12 nach
    /// OK im Optionsdialog: Server → Aus ließ damals Programmierhilfe und Code-Parameter auf True), schreibt dpcc den
    /// Rückweg erneut, aber nur, wo wieder der Wert von vor dem Rückweg steht. Seit Schritt A2 mit den Zielen, die
    /// Server mit Plugin teilt (fünf Optionen aus).</summary>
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
    /// Anbieter → Aus wie bisher; Aus unverändert; Server seit Schritt A2 wie Plugin. Delphi 13 mit denselben
    /// Eingaben wie bisher.</summary>
    [Test]
    procedure Delphi12PluginPlanAtStart;
    /// <summary>Delphi 12, Plugin: Auto Invoke und Auto Code Parameters aus, Help Insight und Declaration Information
    /// nur mit dem eigenen Tooltip, ToolTip Watches wie bisher; Auto Code Completions und Error Insight nie; je ein
    /// Merker mit dem Wert davor. Plugin ↔ Server ändert nichts (Schritt A2), Rückweg bei Plugin → Aus.</summary>
    [Test]
    procedure Delphi12PluginTargetsAndWayBack;
    /// <summary>Delphi 12: Die einmalige Übernahme der Startwerte nimmt die von dpcc geschriebenen False-Werte (Auto
    /// Invoke) nicht als Wunsch des Nutzers, sondern den Wert davor aus dem Merker.</summary>
    [Test]
    procedure Delphi12AdoptionIgnoresOwnValues;
    /// <summary>Delphi 12, Wahl im Code-Insight-Dialog (wie ProviderChosen, Gegenprüfung und AtExit): dpcc gewählt →
    /// Plugin (unter Server bleibt Server), der Anbieter geht zurück auf DelphiLSP und wird in keinem Anlass dpcc;
    /// DelphiLSP unter Plugin bleibt Plugin, unter Server Server, unter Aus Aus.</summary>
    [Test]
    procedure Delphi12ProviderChoice;
    /// <summary>Delphi 12, Plugin mit DelphiLSP: Statuszeilen und Prüfung ohne Fehler und ohne Abweichung,
    /// Protokollzeile „(Delphi 12: Manager bleibt DelphiLSP)“; läuft noch dpcc, wartet nur der Anbieter DelphiLSP auf
    /// den Neustart; Hinweis nach OK, wenn Optionen umgestellt wurden.</summary>
    [Test]
    procedure Delphi12PluginStatusAndLogLines;
    /// <summary>Schritt 3b, seit Schritt A2 wie Plugin: In der Betriebsart Server stehen Help Insight und ToolTip
    /// Watches an den Orten von dpcc auf False, je ein Merker „False, davor True“; die Prüfung kennt beide als Ziel
    /// (an = Abweichung). Aus stellt die Werte des Nutzers wieder her; ein Wert, den der Nutzer selbst aus hat, bleibt
    /// ohne Merker; ohne eigenen Tooltip sind beide kein Ziel.</summary>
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
    /// einer aus). Seit Schritt A2 schreibt Plugin ↔ Server dabei nichts; der Merker behält den Wert vor dem ersten
    /// Eingriff, auch wenn die IDE ihren Stand aus dem Speicher zurückschreibt und die Gegenprüfung erneut setzt.
    /// </summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure PluginServerOffEndsAtOriginalTooltipValues(ABaseKey: string);
    /// <summary>Schritt 3b, Altbestand unter Delphi 12 (Stand des Nutzers am 03.12.2026: Plugin, Help Insight und
    /// ToolTip Watches ohne Merker auf False): Steht die Überführung aus, schreibt der nächste Plan in der Betriebsart
    /// Plugin nur die beiden Merker „False, davor True“ (kein Wert der IDE ändert sich); Server tut dasselbe und
    /// ändert danach nichts (Schritt A2), Aus stellt auf True. Ohne Überführung gilt False als Wert des Nutzers. In
    /// der Betriebsart Aus bleibt sie offen.</summary>
    [Test]
    procedure LegacyTooltipValuesGetMarkersDelphi12;
    /// <summary>Schritt 3b, Altbestand unter Delphi 13 (beide Orte ohne Merker auf False): Plugin schreibt vier
    /// Merker; der Wechsel auf Server ändert danach nichts, und Server statt Plugin schreibt dieselben vier Merker
    /// (Schritt A2). Aus stellt an beiden Orten True her.</summary>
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
    /// <summary>Schritt A2: „Überführung der früheren Betriebsart Server steht aus“ kommt aus den Einstellungen (je
    /// Version, Merker „IdeAdopted &lt;Version&gt; ServerProcess“, den nur SaveAdoption schreibt); ohne Version nie.
    /// </summary>
    [Test]
    procedure LegacyServerFlagFromSettings;
    /// <summary>Schritt 3b: Kein Plan schreibt Error Insight oder ErrorInsightLevel, in keiner Betriebsart, unter
    /// Delphi 12 und 13, mit und ohne Überführung des Altbestands.</summary>
    [Test]
    procedure TooltipPlansNeverTouchErrorInsight;
    /// <summary>Schritt 3a, seit Schritt A2: Die Protokollzeile des Plans sagt in der Betriebsart Server „dpcc an“
    /// (Delphi 12 mit „Manager bleibt DelphiLSP“) wie in der Betriebsart Plugin und nichts mehr von einer Umleitung;
    /// in der Betriebsart Aus bleibt „dpcc aus“.</summary>
    [Test]
    [TestCase('Delphi 12', 'Software\Embarcadero\BDS\23.0')]
    [TestCase('Delphi 13', 'Software\Embarcadero\BDS\37.0')]
    procedure ServerLogLineSaysDpccOn(ABaseKey: string);
    /// <summary>Schritt 3a: Steht unter Delphi 12 ein Wechsel aus (wirksam ist eine andere Betriebsart als die
    /// gewählte), sagt die erste Statuszeile das, statt die gewählte als wirksam zu beschreiben; ohne Abweichung und
    /// unter Delphi 13 bleibt sie wie bisher.</summary>
    [Test]
    procedure StatusFirstLineWithPendingSwitch;
    /// <summary>Schritt 3a, Zeile nach dem Abgleich beim Start: unter Delphi 12 für geschriebene Optionen, die der
    /// Hinweis des Plans nicht schon nennt (Plugin und Server gleich; der Anbieter hat seinen eigenen Hinweis); unter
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
  dpcc.Tests.Settings,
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
  Assert.IsTrue(StartsText('Betriebsart Plugin: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).', mStatus),
    mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Von dpcc gesetzt: Insight Manager, Declaration Information'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Plugin: dpcc is the Code Insight provider (dpcc.CodeInsight).', mStatus), mStatus);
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

/// <summary>Gespeicherte Betriebsart Server (wie sie die Einstellungen liefern, bevor ein Plan gelaufen ist).
/// </summary>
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

const
  /// <summary>Stufe von Error Insight: gehört dem Nutzer, dpcc schreibt sie nie.</summary>
  cErrorInsightLevel = 'ErrorInsightLevel';
  /// <summary>Was die Betriebsarten Plugin und Server unter Delphi 12 im Satz von DelphiLSP ausstellen (mit eigenem
  /// Tooltip und Debugger-Werten).</summary>
  cKeepLspOff: array[0..4] of string = (TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cAutoCodeParameters,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cToolTipWatches);
  /// <summary>Die drei Tooltip-Schalter der IDE, die dpcc mit eigenem Tooltip ausstellt.</summary>
  cTooltipTargets: array[0..2] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cToolTipWatches);

/// <summary>Eigene Kopie: Dynamische Arrays teilen sich sonst die Elemente (SetValue ändert an Ort und Stelle).
/// </summary>
function Clone(const AInput: TDpccIdeCheckInput): TDpccIdeCheckInput;
begin
  Result := AInput;
  Result.Values := Copy(AInput.Values);
  Result.Keys := Copy(AInput.Keys);
  Result.Markers := Copy(AInput.Markers);
end;

/// <summary>AInput mit der gespeicherten Betriebsart AMode, sonst gleich (eigene Kopie).</summary>
function WithMode(const AInput: TDpccIdeCheckInput; AMode: TDpccOperatingMode): TDpccIdeCheckInput;
begin
  Result := Clone(AInput);
  Result.Dpcc.Mode := AMode;
  Result.Dpcc.Enabled := TDpccOperatingModes.Works(AMode);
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

/// <summary>Was ein Plan an der IDE und an den Merkern tut (Anbieter danach, Schreibaktionen, Merker, gemeldete
/// Namen), ohne Betriebsart, Protokollzeile und Hinweis: Damit lassen sich die Pläne der Betriebsarten Plugin und
/// Server vergleichen, die für die IDE dasselbe sind.</summary>
function IdeSide(const APlan: TDpccIdeContextPlan): string;
var
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
begin
  Result := 'Anbieter ' + APlan.ProviderAfter + ' |';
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
  Result := Result + ' | gesetzt ' + string.Join(',', APlan.SetNames) + ' | zurück ' +
    string.Join(',', APlan.RestoredNames) + ' | belassen ' + string.Join(',', APlan.KeptNames) + ' | aufgeräumt ' +
    string.Join(',', APlan.CleanedNames);
end;

/// <summary>Die Ziele als Text (Ort\Name=Wert), zum Vergleich.</summary>
function TargetsText(const ATargets: TArray<TDpccIdeTarget>): string;
var
  mTarget: TDpccIdeTarget;
begin
  Result := '';
  for mTarget in ATargets do
  begin
    Result := Result + mTarget.Key + '\' + mTarget.Name + '=' + mTarget.Value + ';';
  end;
end;

/// <summary>Der Plan schreibt nichts an die IDE, ändert keinen Merker und keinen Anbieter und sagt nichts an.
/// </summary>
procedure ExpectNothingAtIde(const APlan: TDpccIdeContextPlan; const AWhat: string);
begin
  Assert.AreEqual(0, Integer(Length(APlan.Writes)), AWhat + ': nichts an der IDE: ' + APlan.LogLine);
  Assert.AreEqual(0, Integer(Length(APlan.MarkerWrites)), AWhat + ': kein Merker geschrieben');
  Assert.AreEqual(0, Integer(Length(APlan.MarkerDeletes)), AWhat + ': kein Merker gelöscht');
  Assert.IsFalse(APlan.ProviderChanged, AWhat + ': Anbieter bleibt');
  Assert.AreEqual('', APlan.Notice, AWhat + ': kein Hinweis');
end;

/// <summary>Kein Schreiben und kein Merker des Plans nennt Error Insight oder ErrorInsightLevel.</summary>
procedure ExpectNoErrorInsight(const APlan: TDpccIdeContextPlan; const AWhat: string);
var
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
begin
  for mWrite in APlan.Writes do
  begin
    Assert.IsFalse(SameText(mWrite.Name, TDpccIdeCheck.cErrorInsight) or SameText(mWrite.Name, cErrorInsightLevel),
      AWhat + ': schreibt ' + mWrite.Key + '\' + mWrite.Name);
  end;
  for mMarker in APlan.MarkerWrites do
  begin
    Assert.IsFalse(SameText(mMarker.Name, TDpccIdeCheck.cErrorInsight) or SameText(mMarker.Name, cErrorInsightLevel),
      AWhat + ': Merker für ' + mMarker.Name);
  end;
end;

/// <summary>In AActual stehen genau die Werte von AExpected (kein Wert anders, keiner mehr, keiner weniger).
/// </summary>
procedure ExpectSameValues(const AExpected, AActual: TDpccIdeCheckInput; const AWhat: string);
var
  mValue, mFound: TDpccIdeRegValue;
begin
  for mValue in AExpected.Values do
  begin
    Assert.IsTrue(AActual.TryGet(mValue.Key, mValue.Name, mFound), AWhat + ': fehlt ' + mValue.Key + '\' +
      mValue.Name);
    Assert.AreEqual(mValue.Value, mFound.Value, AWhat + ': ' + mValue.Key + '\' + mValue.Name);
  end;
  Assert.AreEqual(Integer(Length(AExpected.Values)), Integer(Length(AActual.Values)), AWhat + ': keine neuen Werte');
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

/// <summary>Stand unter Delphi 12 nach dem 03.12.2026 (aus der Registry gelesen): Betriebsart Plugin, Anbieter
/// DelphiLSP; im Satz von DelphiLSP stehen Auto Invoke, Auto Code Parameters, Declaration Information, Help Insight
/// und ToolTip Watches auf False, je mit Merker (Auto Code Parameters: davor False, die übrigen: davor True); Auto
/// Code Completions steht ohne Merker auf False (Wert des Nutzers). Die Überführung der Betriebsart Server steht aus.
/// </summary>
function PluginDelphi12Now: TDpccIdeCheckInput;
var
  mName: string;
begin
  Result := Delphi12;
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  for mName in cKeepLspOff do
  begin
    Result.SetValue(cLsp, mName, 'False');
  end;
  Result.Markers := [
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cDeclarationInformation, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoInvoke, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cHelpInsight, 'False'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cToolTipWatches, 'False'#9'=True')];
  Result.Dpcc.LegacyServerPending := True;
end;

/// <summary>Stand unter Delphi 12 aus der Zeit der Umleitung (vor dem 04.12.2026, aus der Registry gelesen):
/// Betriebsart Server, Anbieter DelphiLSP, nur der Satz von DelphiLSP. Die frühere Betriebsart Server hatte dort sechs
/// Optionen auf True gestellt: Auto Code Completions und Auto Code Parameters (davor False), Auto Invoke, Declaration
/// Information, Help Insight und ToolTip Watches (davor True). Error Insight ist aus und trägt eine eigene Stufe
/// (Werte des Nutzers). Die Überführung auf den eigenen Prozess steht aus.</summary>
function LegacyServerDelphi12: TDpccIdeCheckInput;
begin
  Result := Delphi12;
  Result.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
  Result.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
  Result.SetValue(cLsp, cErrorInsightLevel, '2');
  Result.Markers := [
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeParameters, 'True'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True'#9'=False'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cAutoInvoke, 'True'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cDeclarationInformation, 'True'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cHelpInsight, 'True'#9'=True'),
    MarkerAt(cBase12, cLsp, TDpccIdeCheck.cToolTipWatches, 'True'#9'=True')];
  Result.Dpcc := ServerState;
  Result.Dpcc.LegacyServerPending := True;
end;

/// <summary>Stand unter Delphi 13 vor dpcc, wie der Prüfrechner ihn hatte (Delphi13), dazu Error Insight aus mit
/// eigener Stufe (Werte des Nutzers).</summary>
function BeforeDpccDelphi13: TDpccIdeCheckInput;
begin
  Result := Delphi13;
  Result.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
  Result.SetValue(cLsp, cErrorInsightLevel, '2');
  Result.Dpcc := State(False, True, True);
end;

/// <summary>Stand unter Delphi 13 aus der Zeit der Umleitung: Betriebsart Server, Anbieter DelphiLSP; die frühere
/// Betriebsart Server hatte im Satz von DelphiLSP Auto Code Completions, Declaration Information, Help Insight und
/// ToolTip Watches auf True gestellt (davor False, BeforeDpccDelphi13). Die Überführung steht aus.</summary>
function LegacyServerDelphi13: TDpccIdeCheckInput;
const
  cOld: array[0..3] of string = (TDpccIdeCheck.cAutoCodeCompletions, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches);
var
  mName: string;
begin
  Result := BeforeDpccDelphi13;
  for mName in cOld do
  begin
    Result.SetValue(cLsp, mName, 'True');
    Result.Markers := Result.Markers + [MarkerAt(cBase13, cLsp, mName, 'True'#9'=False')];
  end;
  Result.Dpcc := ServerState;
  Result.Dpcc.LegacyServerPending := True;
end;

procedure TDpccIdeCheckTests.ServerModeAtStart(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mProvider: string;
  mKeepsLsp: Boolean;
begin
  mKeepsLsp := ABaseKey = cBase12;
  // DelphiLSP gewählt und ohne Anbieterwert (Vorgabe der IDE = DelphiLSP).
  for mProvider in [TDpccIdeCheck.cDelphiLspId, ''] do
  begin
    mInput := WithProvider(ABaseKey, mProvider, ServerState);
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    if mKeepsLsp then
    begin
      // Delphi 12: DelphiLSP ist der Anbieter beider Betriebsarten; Server bleibt, dpcc arbeitet.
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server: "' + mProvider + '"');
      Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'dpcc arbeitet');
      Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged, 'an, nicht geändert');
      Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
      Assert.IsFalse(WritesAt(mPlan, cSrc) or mPlan.ProviderChanged, 'Anbieter unberührt');
      Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin),
        TDpccIdeContextTrigger.Start)), IdeSide(mPlan), 'dieselben Schritte wie Plugin');
      Assert.IsTrue(ContainsText(mPlan.LogLine, ' → dpcc an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Server'),
        mPlan.LogLine);
    end
    else
    begin
      // Delphi 13: wie bei Plugin heißt DelphiLSP als Anbieter „in der IDE abgewählt“: Aus.
      Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'DelphiLSP → Aus: "' + mProvider + '"');
      Assert.AreEqual(Ord(TDpccIdeMode.Ide), Ord(mPlan.Mode), 'Code Insight der IDE');
      Assert.IsTrue(mPlan.OperatingModeChanged and not mPlan.Enabled, 'geändert, aus');
      Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter nicht angefasst');
      Assert.AreEqual(Ord(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin),
        TDpccIdeContextTrigger.Start).OperatingMode), Ord(mPlan.OperatingMode), 'wie Plugin');
      // Altbestand aus der Zeit der Umleitung (dort war DelphiLSP der Anbieter der Betriebsart Server): einmalig
      // bleibt es Server, und der Anbieter wird dpcc.
      mInput.Dpcc.LegacyServerPending := True;
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Altbestand: bleibt Server');
      Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged, 'Altbestand: an, nicht geändert');
      Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
        (mWrite.Value = TDpccIdeCheck.cDpccId), 'Altbestand: Anbieter dpcc');
      Assert.IsTrue(mPlan.ProviderChanged, 'Altbestand: Anbieter gewechselt');
      Assert.IsTrue(ContainsText(mPlan.Notice, 'auf dpcc umgestellt'), mPlan.Notice);
      Assert.IsTrue(mPlan.LegacyServerDone, 'Altbestand: überführt');
      mPlan.ApplyTo(mInput);
      Assert.IsFalse(mInput.Dpcc.LegacyServerPending, 'Überführung erledigt');
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'nächster Start: Server');
      Assert.IsFalse(mPlan.HasChanges, 'nächster Start: nichts: ' + mPlan.LogLine);
    end;
  end;
  // dpcc als Anbieter: Server bleibt Server (dpcc arbeitet in beiden Betriebsarten); Delphi 12 stellt den Anbieter
  // zurück auf DelphiLSP.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDpccId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'dpcc: bleibt Server');
  Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged, 'dpcc: an, nicht geändert');
  if mKeepsLsp then
  begin
    Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
      (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Delphi 12: Anbieter zurück auf DelphiLSP');
  end
  else
  begin
    Assert.IsFalse(WritesAt(mPlan, cSrc), 'Delphi 13: Anbieter bleibt dpcc');
  end;
  Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin),
    TDpccIdeContextTrigger.Start)), IdeSide(mPlan), 'dpcc: dieselben Schritte wie Plugin');
  // Ein anderer Anbieter: Aus, der Anbieter bleibt; auch der Altbestand ändert daran nichts.
  mInput := WithProvider(ABaseKey, 'Borland.CodeInsight.Pascal', ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter → Aus');
  Assert.IsTrue(mPlan.OperatingModeChanged, 'geändert');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter nicht angefasst');
  mInput.Dpcc.LegacyServerPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter, Altbestand → Aus');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Altbestand: Anbieter nicht angefasst');
  // Plugin mit DelphiLSP: unter Delphi 13 wie früher Aus; Delphi 12 seit 03.12.2026: bleibt Plugin.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(True, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  if mKeepsLsp then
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
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan, mPlugin: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mBase, mProvider, mWhat: string;
begin
  // Delphi 13, aus Plugin (vorher ein anderer Anbieter, der Merker nennt ihn): Server mit OK schreibt nichts.
  mInput := WithProvider(cBase13, 'Acme.Insight', State(False, True, True));
  mBefore := Clone(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, 'Plugin: Anbieter dpcc');
  Assert.IsTrue(Length(mInput.Markers) > 1, 'Merker');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(mPlan.Enabled and mPlan.OperatingModeChanged and not mPlan.EnabledChanged,
    'dpcc arbeitet weiter, nur die Betriebsart ändert sich');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
  Assert.AreEqual('IDE-Kontext (Betriebsart Server): dpcc.CodeInsight → dpcc an; Betriebsart Server (geändert)',
    mPlan.LogLine);
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'nächster Start: nichts');
  // Zurück nach Plugin: wieder nichts.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin');
  ExpectNothingAtIde(mPlan, 'Server → Plugin');
  // Aus aus Server: zum gemerkten Anbieter und zu den Werten davor.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual('Acme.Insight', mPlan.ProviderAfter, 'Aus: gemerkter Anbieter');
  mPlan.ApplyTo(mInput);
  ExpectSameValues(mBefore, mInput, 'Server → Aus');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');

  // Aus Aus, mit DelphiLSP, einem anderen Anbieter und ohne Anbieterwert: Server mit OK tut an der IDE genau das, was
  // Plugin mit OK tut.
  for mBase in [cBase12, cBase13] do
  begin
    for mProvider in [TDpccIdeCheck.cDelphiLspId, 'Acme.Insight', ''] do
    begin
      mWhat := mBase + ', Anbieter "' + mProvider + '"';
      mInput := WithProvider(mBase, mProvider, State(False, True, True));
      mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
      mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
      mPlugin := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
      Assert.AreEqual(IdeSide(mPlugin), IdeSide(mPlan), mWhat + ': dieselben Schritte wie Plugin');
      Assert.AreEqual(StringReplace(mPlugin.Notice, 'Plugin', 'Server', [rfReplaceAll]), mPlan.Notice,
        mWhat + ': derselbe Hinweis');
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), mWhat + ': Server');
      Assert.IsTrue(mPlan.Enabled and mPlan.OperatingModeChanged and mPlan.EnabledChanged, mWhat + ': eingeschaltet');
      if mBase = cBase13 then
      begin
        Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
          (mWrite.Value = TDpccIdeCheck.cDpccId), mWhat + ': Anbieter dpcc');
        Assert.AreEqual('dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart ' +
          'von Delphi.', mPlan.Notice, mWhat);
      end
      else
      begin
        // Delphi 12: nie dpcc als Anbieter; ein anderer Anbieter geht zurück auf DelphiLSP.
        Assert.IsTrue((mProvider = 'Acme.Insight') = HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite),
          mWhat + ': Anbieter nur von einem anderen zurück');
        Assert.AreNotEqual(TDpccIdeCheck.cDpccId, mWrite.Value, mWhat + ': nie dpcc');
        Assert.IsTrue(mPlan.KeepsLsp, mWhat + ': Manager bleibt DelphiLSP');
      end;
      ExpectNoErrorInsight(mPlan, mWhat);
      mPlan.ApplyTo(mInput);
      Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges,
        mWhat + ': Gegenprüfung: nichts');
    end;
  end;
end;

procedure TDpccIdeCheckTests.ServerToOffAndPlugin;
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mBase: string;
begin
  for mBase in [cBase12, cBase13] do
  begin
    // Werte des Nutzers: Code-Parameter und der Wert-Tooltip des Debuggers aus.
    mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
    mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeParameters, 'False');
    mInput.SetValue(cLsp, TDpccIdeCheck.cToolTipWatches, 'False');
    mBefore := Clone(mInput);
    TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
    Assert.IsTrue(Length(mInput.Markers) > 0, mBase + ': Server hat Merker geschrieben');
    // Server → Plugin: nichts an der IDE.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), mBase + ': Plugin');
    Assert.IsTrue(mPlan.Enabled and mPlan.OperatingModeChanged and not mPlan.EnabledChanged, mBase + ': nur der Name');
    ExpectNothingAtIde(mPlan, mBase + ': Server → Plugin');
    // Server → Aus: alles wie vor dpcc.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), mBase + ': Aus');
    Assert.IsTrue(mPlan.OperatingModeChanged and mPlan.EnabledChanged and not mPlan.Enabled, mBase + ': ausgeschaltet');
    Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), mBase + ': nichts fremd geändert');
    if mBase = cBase13 then
    begin
      Assert.IsTrue(mPlan.ProviderChanged, mBase + ': Anbieter zurück');
      Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mPlan.ProviderAfter, mBase + ': DelphiLSP');
      Assert.IsTrue(ContainsText(mPlan.Notice, 'wieder auf DelphiLSP gestellt'), mPlan.Notice);
    end
    else
    begin
      Assert.IsFalse(mPlan.ProviderChanged or WritesAt(mPlan, cSrc), mBase + ': Anbieter bleibt DelphiLSP');
      Assert.IsTrue(StartsText('Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (',
        TDpccIdeContext.StartNotice(mPlan, mBase)), mBase + ': Zeile zum Neustart');
    end;
    mPlan.ApplyTo(mInput);
    Assert.AreEqual(0, Integer(Length(mInput.Markers)), mBase + ': Merker entfallen');
    ExpectSameValues(mBefore, mInput, mBase + ': Server → Aus');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges,
      mBase + ': nächster Start: nichts');
  end;
end;

procedure TDpccIdeCheckTests.ProviderChoiceInDialog;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
begin
  // Wie TDpccIdeInsightSwitch.ProviderChosen: Start mit dem gewählten Anbieter als Vorgabe.
  // Server gespeichert, dpcc gewählt: bleibt Server (dpcc arbeitet in beiden Betriebsarten).
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'dpcc gewählt unter Server → Server');
  // Aus gespeichert, dpcc gewählt: Plugin.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'dpcc gewählt unter Aus → Plugin');
  // Ein anderer Anbieter unter Plugin bzw. Server (Delphi 13): Aus.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter unter Plugin → Aus');
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDelphiLspId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'anderer Anbieter unter Server → Aus');
  // Delphi 12: DelphiLSP ist dort der Anbieter der Betriebsart Server.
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
  // Delphi 13: dpcc ist der Anbieter, wie in der Betriebsart Plugin.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  mInput.RunningProviderId := TDpccIdeCheck.cDpccId;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).', mStatus),
    mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'nächsten Start'), 'kein Wechsel offen: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Abweichung:'), 'keine Abweichung: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Umleitung') or ContainsText(mStatus, 'startet dpcc.LspServer.exe'),
    'kein Wortlaut der früheren Umleitung: ' + mStatus);
  // Dieselben Zeilen wie in der Betriebsart Plugin, bis auf den Namen.
  Assert.AreEqual(StringReplace(TDpccIdeContext.StatusText(WithMode(mInput, TDpccOperatingMode.Plugin)),
    'Betriebsart Plugin', 'Betriebsart Server', []), mStatus, 'wie Plugin');
  // Gerade erst gewählt: Die IDE arbeitet bis zum Neustart noch mit DelphiLSP.
  mInput.RunningProviderId := TDpccIdeCheck.cDelphiLspId;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(ContainsText(mStatus, 'Der Anbieter wird beim nächsten Start von Delphi dpcc.'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Server: dpcc is the Code Insight provider (dpcc.CodeInsight).', mStatus), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.German;
  // Delphi 12: Der Anbieter bleibt DelphiLSP.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.RunningProviderId := TDpccIdeCheck.cDelphiLspId;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server (Delphi 12): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP ' +
    '(Borland.CodeInsight.LSP.Pascal); Liste, Tooltip und Parameter-Hint zeigt dpcc daneben selbst.', mStatus),
    mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'nächsten Start'), 'nichts wartet: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Abweichung:'), 'keine Abweichung: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'Umleitung') or ContainsText(mStatus, 'startet dpcc.LspServer.exe'),
    'kein Wortlaut der früheren Umleitung: ' + mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Server (Delphi 12): the IDE''s Code Insight provider stays DelphiLSP', mStatus),
    mStatus);
end;

procedure TDpccIdeCheckTests.ServerHasPluginTargets(ABaseKey: string);
var
  mInput, mAsPlugin, mAsServer: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mHover, mDebug: Boolean;
  mProvider, mKey, mName, mWhat: string;
begin
  // Für jede Stellung der eigenen Tooltips und jeden Anbieter: dieselben Ziele, dieselbe Prüfung, dieselben Pläne.
  for mHover := False to True do
  begin
    for mDebug := False to True do
    begin
      for mProvider in [TDpccIdeCheck.cDelphiLspId, TDpccIdeCheck.cDpccId, ''] do
      begin
        mWhat := Format('Tooltip %s, Debugger-Werte %s, Anbieter "%s"', [BoolToStr(mHover, True),
          BoolToStr(mDebug, True), mProvider]);
        mInput := WithProvider(ABaseKey, mProvider, State(False, mHover, mDebug));
        mInput.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
        mInput.SetValue(cLsp, cErrorInsightLevel, '2');
        mAsPlugin := WithMode(mInput, TDpccOperatingMode.Plugin);
        mAsServer := WithMode(mInput, TDpccOperatingMode.Server);
        Assert.AreEqual(TargetsText(TDpccIdeContext.Targets(mAsPlugin)),
          TargetsText(TDpccIdeContext.Targets(mAsServer)), mWhat + ': Ziele');
        Assert.AreEqual(string.Join(',', TDpccIdeCheck.Evaluate(mAsPlugin).CheckedKeys),
          string.Join(',', TDpccIdeCheck.Evaluate(mAsServer).CheckedKeys), mWhat + ': geprüfte Orte');
        Assert.AreEqual(string.Join(',', TDpccIdeCheck.Evaluate(mAsPlugin).DeviationNames),
          string.Join(',', TDpccIdeCheck.Evaluate(mAsServer).DeviationNames), mWhat + ': Abweichungen');
        // Mit OK aus Aus.
        mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
        Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn)), IdeSide(mPlan),
          mWhat + ': mit OK');
        ExpectNoErrorInsight(mPlan, mWhat + ': mit OK');
        // Beim Start (gespeichert Server bzw. Plugin). Delphi 13 mit DelphiLSP: beide Aus.
        mPlan := TDpccIdeContext.Plan(mAsServer, TDpccIdeContextTrigger.Start);
        Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(mAsPlugin, TDpccIdeContextTrigger.Start)), IdeSide(mPlan),
          mWhat + ': beim Start');
        ExpectNoErrorInsight(mPlan, mWhat + ': beim Start');
        Assert.IsTrue(TDpccIdeContext.Plan(mAsPlugin, TDpccIdeContextTrigger.Start).Enabled = mPlan.Enabled,
          mWhat + ': dpcc arbeitet in beiden oder in keiner');
      end;
    end;
  end;

  // Ausdrücklich: Aus → Server mit eigenem Tooltip, alles an.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'dpcc arbeitet');
  if ABaseKey = cBase12 then
  begin
    // Delphi 12: Der Manager bleibt DelphiLSP; in dessen Satz fünf Optionen aus, je mit Merker.
    Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
    Assert.AreEqual(5, Integer(Length(mPlan.Writes)), 'genau fünf Optionen: ' + mPlan.LogLine);
    for mName in cKeepLspOff do
    begin
      Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
        mName + ': aus');
      Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and (mMarker.Written = 'False'), mName + ': Merker');
      Assert.AreEqual(TDpccIdeContext.MarkerName(cBase12, cLsp, mName), mMarker.StoreName, mName + ': Name');
    end;
    Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe unberührt');
    Assert.IsFalse(WritesAt(mPlan, cSrc), 'Anbieter unberührt');
    Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Borland.EditOptions.Pascal');
    Assert.IsFalse(WritesAt(mPlan, cGlobal), 'InsightGlobalOptions passt schon');
    Assert.IsTrue(StartsText('Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (', mPlan.Notice),
      mPlan.Notice);
    Assert.IsTrue(ContainsText(mPlan.Notice, 'erst beim nächsten Start von Delphi 12'), mPlan.Notice);
  end
  else
  begin
    // Delphi 13: Anbieter dpcc; an beiden Orten die drei Tooltip-Schalter aus, je mit Merker „False, davor True“.
    Assert.IsFalse(mPlan.KeepsLsp, 'Manager wird dpcc');
    Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
      (mWrite.Value = TDpccIdeCheck.cDpccId), 'Anbieter dpcc');
    Assert.AreEqual(7, Integer(Length(mPlan.Writes)), 'Anbieter und zweimal drei Schalter: ' + mPlan.LogLine);
    for mKey in [cPas, cLsp] do
    begin
      for mName in cTooltipTargets do
      begin
        Assert.IsTrue(HasWrite(mPlan, mKey, mName, mWrite) and (mWrite.Value = 'False'), mKey + '\' + mName + ': aus');
        Assert.IsTrue(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': Merker');
        Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
      end;
      Assert.IsFalse(HasWrite(mPlan, mKey, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe passt');
      Assert.IsFalse(HasWrite(mPlan, mKey, TDpccIdeCheck.cAutoCodeParameters, mWrite), 'Code-Parameter passt');
    end;
    Assert.IsTrue(ContainsText(mPlan.Notice, 'auf dpcc umgestellt'), mPlan.Notice);
  end;
  ExpectNoErrorInsight(mPlan, 'Aus → Server');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'danach keine Abweichung');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'nächster Start: nichts');
  // Die IDE schreibt beim Beenden ihren Stand aus dem Speicher zurück (dort noch an): Der Abgleich setzt erneut, der
  // Merker behält den Wert vor dem ersten Eingriff.
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'False'),
    'erneut aus');
  Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker) and mMarker.OriginalExists and
    (mMarker.Original = 'True'), 'Wert davor bleibt');
  // Ohne Schlüssel (Optionen nie gespeichert): wie Plugin nur am Ort von DelphiLSP, Borland.EditOptions.Pascal wird
  // nicht angelegt.
  mInput := Delphi13Keys([]);
  mInput.BaseKey := ABaseKey;
  mInput.Dpcc := State(False, True, True);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn)), IdeSide(mPlan),
    'ohne Schlüssel: wie Plugin');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'Borland.EditOptions.Pascal nicht angelegt');
end;

procedure TDpccIdeCheckTests.PluginServerSwitchWritesNothing(ABaseKey: string);
var
  mInput, mAsPlugin: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mRound: Integer;
  mBefore: TDpccOperatingMode;
  mWhat: string;
begin
  Assert.AreEqual(Ord(TDpccIdeContextTrigger.ServerOn), Ord(TDpccIdeContext.ModeTrigger(TDpccOperatingMode.Server)),
    'Anlass für Server');
  Assert.AreEqual(Ord(TDpccIdeContextTrigger.MasterOn), Ord(TDpccIdeContext.ModeTrigger(TDpccOperatingMode.Plugin)),
    'Anlass für Plugin');
  // Aus mit Werten des Nutzers, dann Plugin: Ausgangslage für den Wechsel.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cToolTipWatches, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
  mInput.SetValue(cLsp, cErrorInsightLevel, '2');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn).ApplyTo(mInput);
  mAsPlugin := Clone(mInput);
  for mRound := 1 to 2 do
  begin
    mWhat := Format('Runde %d', [mRound]);
    // Plugin → Server.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), mWhat + ': Server');
    Assert.IsTrue(mPlan.Enabled and mPlan.OperatingModeChanged and not mPlan.EnabledChanged,
      mWhat + ': nur die Betriebsart');
    ExpectNothingAtIde(mPlan, mWhat + ': Plugin → Server');
    Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, ABaseKey), mWhat + ': keine Zeile zum Neustart');
    mPlan.ApplyTo(mInput);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mInput.Dpcc.OperatingMode), mWhat + ': gespeichert Server');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges,
      mWhat + ': Gegenprüfung: nichts');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges,
      mWhat + ': Start als Server: nichts');
    // Server → Plugin.
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
    Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), mWhat + ': Plugin');
    ExpectNothingAtIde(mPlan, mWhat + ': Server → Plugin');
    Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, ABaseKey), mWhat + ': keine Zeile zum Neustart');
    mPlan.ApplyTo(mInput);
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges,
      mWhat + ': Start als Plugin: nichts');
  end;
  ExpectSameValues(mAsPlugin, mInput, 'nach zwei Runden');
  Assert.AreEqual(Integer(Length(mAsPlugin.Markers)), Integer(Length(mInput.Markers)), 'dieselben Merker');
  // Mit der Betriebsart davor, wie die Seite sie nach OK nennt (sie hat die neue schon gespeichert).
  for mBefore := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    ExpectNothingAtIde(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Server),
      TDpccIdeContextTrigger.ServerOn, mBefore), 'Server gespeichert, davor ' + IntToStr(Ord(mBefore)));
    ExpectNothingAtIde(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin),
      TDpccIdeContextTrigger.MasterOn, mBefore), 'Plugin gespeichert, davor ' + IntToStr(Ord(mBefore)));
  end;
  // Mit dem gelesenen Stand der Betriebsart Plugin.
  if ABaseKey = cBase12 then
  begin
    mInput := PluginDelphi12Now;
  end
  else
  begin
    mInput := UserDelphi13;
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'gelesener Stand: Server');
  ExpectNothingAtIde(mPlan, 'gelesener Stand: Plugin → Server');
  ExpectNoErrorInsight(mPlan, 'gelesener Stand');
end;

procedure TDpccIdeCheckTests.LegacyServerStateDelphi12;
const
  cLine = 'Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (%s). Die IDE liest sie erst beim nächsten ' +
    'Start von Delphi 12; bis dahin gelten die bisherigen.';
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mUndos: TArray<TDpccIdeUndo>;
  mRepairs: TArray<TDpccIdeWrite>;
  mName, mOriginal: string;
begin
  // Erster Start von Delphi 12 mit dem neuen Stand: gespeichert ist Server aus der Zeit der Umleitung.
  mInput := LegacyServerDelphi12;
  mBefore := Clone(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  // Die Betriebsart bleibt Server, dpcc arbeitet sofort, der Manager bleibt DelphiLSP.
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server');
  Assert.AreEqual(Ord(TDpccIdeMode.Dpcc), Ord(mPlan.Mode), 'dpcc arbeitet');
  Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged, 'an, Betriebsart nicht geändert');
  Assert.IsTrue(mPlan.KeepsLsp, 'Manager bleibt DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cSrc) or mPlan.ProviderChanged, 'Anbieter unberührt');
  Assert.IsTrue(mPlan.LegacyServerDone, 'Überführung erledigt');
  // Fünf Optionen gehen von True auf False (die Ziele der Betriebsart Plugin). Der Merker bleibt und behält den Wert
  // von vor dpcc: Auto Code Parameters False, die übrigen True.
  for mName in cKeepLspOff do
  begin
    mOriginal := 'True';
    if mName = TDpccIdeCheck.cAutoCodeParameters then
    begin
      mOriginal := 'False';
    end;
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
      mName + ': aus');
    Assert.IsTrue(MatchText(mName, mPlan.SetNames), mName + ': als gesetzt gemeldet');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker neu geschrieben');
    Assert.AreEqual('False', mMarker.Written, mName + ': geschrieben False');
    Assert.IsTrue(mMarker.OriginalExists, mName + ': Wert davor bleibt bekannt');
    Assert.AreEqual(mOriginal, mMarker.Original, mName + ': Wert von vor dpcc');
    Assert.AreEqual('IdeSet 23.0 ' + cLsp + '\' + mName, mMarker.StoreName, mName + ': derselbe Name in der Registry');
    Assert.IsFalse(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), mName + ': Merker nicht gelöscht');
  end;
  // Auto Code Completions ist unter Delphi 12 kein Ziel mehr: zurück auf den Wert des Nutzers (False), Merker weg.
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite) and (mWrite.Value = 'False') and
    not mWrite.Delete, 'Programmierhilfe zurück auf den Wert des Nutzers');
  Assert.IsTrue(MatchText(TDpccIdeCheck.cAutoCodeCompletions, mPlan.RestoredNames), 'als zurückgedreht gemeldet');
  Assert.IsTrue(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cAutoCodeCompletions, mOld) and
    MatchText(mOld.StoreName, mPlan.MarkerDeletes), 'Merker der Programmierhilfe entfällt');
  Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mMarker), 'kein neuer Merker');
  Assert.AreEqual(6, Integer(Length(mPlan.Writes)), 'genau diese sechs Werte: ' + mPlan.LogLine);
  Assert.AreEqual(5, Integer(Length(mPlan.MarkerWrites)), 'fünf Merker');
  Assert.AreEqual(1, Integer(Length(mPlan.MarkerDeletes)), 'ein Merker entfällt');
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'nichts als fremd geändert belassen');
  Assert.IsFalse(WritesAt(mPlan, cGlobal), 'InsightGlobalOptions passt schon');
  ExpectNoErrorInsight(mPlan, 'erster Start');
  Assert.AreEqual('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc an (Delphi 12: Manager bleibt ' +
    'DelphiLSP); Betriebsart Server; gesetzt: Auto Invoke, Auto Code Parameters, Help Insight, Declaration ' +
    'Information, ToolTip Watches; zurückgedreht: Auto Code Completions', mPlan.LogLine);
  // Delphi 12 liest diese Optionen nur beim Start: Die klare Zeile nennt alle sechs.
  Assert.AreEqual('', mPlan.Notice, 'der Plan selbst sagt beim Start nichts');
  Assert.AreEqual(Format(cLine, ['Auto Invoke, Auto Code Parameters, Help Insight, Declaration Information, ' +
    'ToolTip Watches, Auto Code Completions']), TDpccIdeContext.StartNotice(mPlan, cBase12));
  // Der Rückweg der Programmierhilfe trägt keinen Merker: Er steht für das Beenden in der Liste (siehe unten).
  mUndos := nil;
  TDpccIdeContext.TrackUndos(mUndos, mBefore, mPlan);
  Assert.AreEqual(1, Integer(Length(mUndos)), 'ein Rückweg ohne Merker');
  Assert.AreEqual(TDpccIdeCheck.cAutoCodeCompletions, mUndos[0].Write.Name, 'Programmierhilfe');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.Dpcc.LegacyServerPending, 'Überführung festgehalten');
  for mName in cKeepLspOff do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), mName + ': danach aus');
  end;
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Programmierhilfe wie vor dpcc');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cErrorInsight), 'Error Insight unberührt');
  Assert.AreEqual('2', ValueOf(mInput, cLsp, cErrorInsightLevel), 'ErrorInsightLevel unberührt');
  Assert.AreEqual(5, Integer(Length(mInput.Markers)), 'fünf Merker');
  Assert.AreEqual('Error Insight', string.Join(',', TDpccIdeCheck.Evaluate(mInput).DeviationNames),
    'nur der Wert des Nutzers weicht ab');
  // Zweiter Start: nichts mehr zu tun, keine Zeile.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'zweiter Start: Server');
  Assert.IsFalse(mPlan.HasChanges, 'zweiter Start: nichts: ' + mPlan.LogLine);
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'zweiter Start: keine Zeile');
  // Derselbe Stand, wie ihn die Betriebsart Plugin hätte: Der Wechsel zwischen beiden schreibt nichts.
  ExpectNothingAtIde(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn), 'Server → Plugin');
  ExpectNothingAtIde(TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin),
    TDpccIdeContextTrigger.Start), 'Start als Plugin');

  // Beim Beenden der ersten Sitzung schreibt die IDE ihren Speicher zurück (Stand beim Start: alle sechs an). Der
  // Abgleich beim Beenden setzt die fünf erneut, und kein Wert von dpcc wird zum Wert davor; die Programmierhilfe
  // repariert der Rückweg ohne Merker.
  mBefore := Clone(mInput);
  for mName in cKeepLspOff do
  begin
    mBefore.SetValue(cLsp, mName, 'True');
  end;
  mBefore.SetValue(cLsp, TDpccIdeCheck.cAutoCodeCompletions, 'True');
  mPlan := TDpccIdeContext.Plan(mBefore, TDpccIdeContextTrigger.ServerOn);
  for mName in cKeepLspOff do
  begin
    mOriginal := 'True';
    if mName = TDpccIdeCheck.cAutoCodeParameters then
    begin
      mOriginal := 'False';
    end;
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False'), mName + ': erneut aus');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker) and mMarker.OriginalExists and
      (mMarker.Original = mOriginal), mName + ': Wert von vor dpcc bleibt');
  end;
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'der Plan kennt sie nicht mehr');
  mRepairs := TDpccIdeContext.ExitRepairs(mBefore, mUndos);
  Assert.AreEqual(1, Integer(Length(mRepairs)), 'Rückweg erneut');
  Assert.AreEqual(TDpccIdeCheck.cAutoCodeCompletions, mRepairs[0].Name, 'Programmierhilfe');
  Assert.AreEqual('False', mRepairs[0].Value, 'Wert des Nutzers');

  // Aus stellt die Werte von vor dpcc wieder her.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'Aus: nichts fremd geändert');
  ExpectNoErrorInsight(mPlan, 'Aus');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), 'Aus: Programmierhilfe');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), 'Aus: Code-Parameter');
  for mName in [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cDeclarationInformation, TDpccIdeCheck.cHelpInsight,
    TDpccIdeCheck.cToolTipWatches] do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), 'Aus: ' + mName);
  end;
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Aus: keine Merker');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Aus: Anbieter DelphiLSP');

  // Ohne eigenen Tooltip für Debugger-Werte: ToolTip Watches ist kein Ziel; der Merker „True, davor True“ entfällt,
  // der Wert bleibt an.
  mInput := LegacyServerDelphi12;
  mInput.Dpcc.DebugHoverValues := False;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cToolTipWatches, mMarker), 'kein Merker');
  Assert.IsTrue(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cToolTipWatches, mOld) and
    MatchText(mOld.StoreName, mPlan.MarkerDeletes), 'alter Merker entfällt');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), 'ToolTip Watches bleibt an');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'Help Insight aus');

  // Der gelesene Stand der Betriebsart Plugin (seit dem 03.12.2026): Beim ersten Start ändert sich nichts an der IDE,
  // nur die Überführung wird festgehalten; es braucht keinen weiteren Neustart.
  mInput := PluginDelphi12Now;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Plugin bleibt');
  ExpectNothingAtIde(mPlan, 'gelesener Stand Plugin');
  Assert.IsTrue(mPlan.LegacyServerDone, 'Überführung auch hier erledigt');
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase12), 'keine Zeile zum Neustart');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.Dpcc.LegacyServerPending, 'festgehalten');
end;

procedure TDpccIdeCheckTests.ServerToOffRestoresUserValues;
var
  mInput, mBefore: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mBase, mName: string;
begin
  for mBase in [cBase12, cBase13] do
  begin
    // Aus mit DelphiLSP, alles an; Error Insight aus mit eigener Stufe.
    mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
    mInput.SetValue(cLsp, TDpccIdeCheck.cErrorInsight, 'False');
    mInput.SetValue(cLsp, cErrorInsightLevel, '2');
    mBefore := Clone(mInput);
    TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
    Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), mBase + ': Aus');
    for mName in cTooltipTargets do
    begin
      Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'True') and not mWrite.Delete,
        mBase + ': ' + mName + ' zurück auf den Wert davor');
      Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mBase + ': ' + mName + ' als zurückgedreht gemeldet');
    end;
    Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), mBase + ': nichts fremd geändert');
    Assert.AreEqual(Integer(Length(mInput.Markers)), Integer(Length(mPlan.MarkerDeletes)), mBase + ': alle Merker weg');
    ExpectNoErrorInsight(mPlan, mBase + ': Server → Aus');
    mPlan.ApplyTo(mInput);
    Assert.AreEqual(0, Integer(Length(mInput.Markers)), mBase + ': Merker entfallen');
    ExpectSameValues(mBefore, mInput, mBase + ': Server → Aus');
    Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges,
      mBase + ': nächster Start: nichts');
    // Vom Nutzer im Server-Betrieb geändert und seither nicht abgeglichen: bleibt, nur der Merker entfällt.
    mInput := Clone(mBefore);
    TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
    Assert.IsTrue(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cHelpInsight, mMarker), mBase + ': Merker Help Insight');
    mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
    Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite),
      mBase + ': fremd geändert: nicht schreiben');
    Assert.IsTrue(MatchText(TDpccIdeCheck.cHelpInsight, mPlan.KeptNames), mBase + ': als belassen gemeldet');
    Assert.IsTrue(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), mBase + ': Merker entfällt trotzdem');
    mPlan.ApplyTo(mInput);
    Assert.AreEqual(0, Integer(Length(mInput.Markers)), mBase + ': keine Merker mehr');
  end;
end;

procedure TDpccIdeCheckTests.LegacyServerStateDelphi13;
var
  mInput, mChoice: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker, mOld: TDpccIdeMarker;
  mName: string;
begin
  // Erster Start von Delphi 13 mit dem neuen Stand: gespeichert ist Server aus der Zeit der Umleitung (Anbieter
  // DelphiLSP).
  mInput := LegacyServerDelphi13;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server');
  Assert.IsTrue(mPlan.Enabled and not mPlan.OperatingModeChanged, 'an, Betriebsart nicht geändert');
  Assert.IsFalse(mPlan.KeepsLsp, 'Delphi 13: Anbieter wird dpcc');
  Assert.IsTrue(mPlan.LegacyServerDone, 'Überführung erledigt');
  // Anbieter dpcc, mit Merker für den Rückweg.
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDpccId), 'Anbieter dpcc');
  Assert.IsTrue(mPlan.ProviderChanged, 'Anbieter gewechselt');
  Assert.IsTrue(HasMarkerWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mMarker) and mMarker.OriginalExists and
    (mMarker.Original = TDpccIdeCheck.cDelphiLspId), 'Merker: davor DelphiLSP');
  Assert.AreEqual('dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart von ' +
    'Delphi.', mPlan.Notice);
  Assert.AreEqual('', TDpccIdeContext.StartNotice(mPlan, cBase13), 'keine Zeile für Delphi 12');
  Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc an; Betriebsart Server; ' +
    'Anbieter → dpcc.CodeInsight (wirkt nach dem Neustart)', mPlan.LogLine), mPlan.LogLine);
  // Satz von DelphiLSP: Programmierhilfe bleibt an (auch Ziel der Betriebsart Plugin), ihr Merker bleibt, wie er
  // ist. Die drei Tooltip-Schalter gehen von True auf False; die Merker behalten den Wert des Nutzers (False).
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mWrite), 'Programmierhilfe bleibt an');
  Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cAutoCodeCompletions, mMarker), 'ihr Merker unverändert');
  Assert.IsTrue(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cAutoCodeCompletions, mOld) and
    not MatchText(mOld.StoreName, mPlan.MarkerDeletes), 'ihr Merker bleibt');
  for mName in cTooltipTargets do
  begin
    Assert.IsTrue(HasWrite(mPlan, cLsp, mName, mWrite) and (mWrite.Value = 'False'), mName + ': aus');
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker neu geschrieben');
    Assert.AreEqual('False'#9'=False', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor False');
    Assert.IsFalse(MatchText(mMarker.StoreName, mPlan.MarkerDeletes), mName + ': Merker nicht gelöscht');
  end;
  // Satz von dpcc (Borland.EditOptions.Pascal): Declaration Information aus, mit Merker; die übrigen passen.
  Assert.IsTrue(HasWrite(mPlan, cPas, TDpccIdeCheck.cDeclarationInformation, mWrite) and (mWrite.Value = 'False'),
    'Pascal: Declaration Information aus');
  Assert.IsTrue(HasMarkerWrite(mPlan, cPas, TDpccIdeCheck.cDeclarationInformation, mMarker), 'Pascal: Merker');
  Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), 'Pascal: False, davor True');
  Assert.AreEqual(5, Integer(Length(mPlan.Writes)), 'Anbieter, drei im Satz von DelphiLSP, einer im Satz von dpcc: ' +
    mPlan.LogLine);
  Assert.AreEqual(0, Integer(Length(mPlan.MarkerDeletes)), 'kein Merker gelöscht');
  ExpectNoErrorInsight(mPlan, 'erster Start');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(mInput.Dpcc.LegacyServerPending, 'Überführung festgehalten');
  Assert.AreEqual(TDpccIdeCheck.cDpccId, mInput.ProviderId, 'Anbieter dpcc');
  Assert.AreEqual(0, CountOf(TDpccIdeCheck.Evaluate(mInput), TDpccIdeSeverity.Deviation), 'keine Abweichung');
  // Zweiter Start (die IDE arbeitet jetzt mit dpcc): nichts mehr zu tun.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'zweiter Start: Server');
  Assert.IsFalse(mPlan.HasChanges, 'zweiter Start: nichts: ' + mPlan.LogLine);
  // Der Wechsel nach Plugin schreibt nichts.
  ExpectNothingAtIde(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn), 'Server → Plugin');
  // Wählt der Nutzer später im Dialog der IDE DelphiLSP, gilt das wie bei Plugin als Aus (die Überführung ist
  // einmalig).
  mChoice := Clone(mInput);
  mChoice.SetValue(cSrc, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId);
  mChoice.ProviderId := TDpccIdeCheck.cDelphiLspId;
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(TDpccIdeContext.Plan(mChoice,
    TDpccIdeContextTrigger.Start).OperatingMode), 'DelphiLSP gewählt: Aus');
  // Aus stellt alles wieder her, wie es vor dpcc war.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  Assert.AreEqual(0, Integer(Length(mPlan.KeptNames)), 'Aus: nichts fremd geändert');
  ExpectNoErrorInsight(mPlan, 'Aus');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Aus: Anbieter DelphiLSP');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Aus: keine Merker');
  ExpectSameValues(BeforeDpccDelphi13, mInput, 'Aus');
end;

procedure TDpccIdeCheckTests.UserMarkersBeforeUpdate;
var
  mInput, mAsServer: TDpccIdeCheckInput;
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

  // Delphi 12 (Altbestand: Plugin mit dpcc als Anbieter): Server mit OK tut dasselbe wie Plugin mit OK, danach Aus.
  mInput := UserDelphi12;
  Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn)),
    IdeSide(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn)), '23.0: Server wie Plugin');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, '23.0 Server: Anbieter DelphiLSP');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions),
    '23.0 Server: Programmierhilfe zurück auf den Wert des Nutzers');
  for mName in cKeepLspOff do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), '23.0 Server: ' + mName + ' aus');
  end;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeCompletions), '23.0 Aus');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoCodeParameters), '23.0 Aus');
  for mName in cTooltipTargets do
  begin
    Assert.AreEqual('True', ValueOf(mInput, cLsp, mName), '23.0 Aus: ' + mName);
  end;
  Assert.AreEqual('<fehlt>', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoInvoke), '23.0 Aus: Auto Invoke fehlt wieder');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), '23.0: Merker entfallen');

  // Delphi 13 (Plugin mit dpcc als Anbieter): Server mit OK ändert an der IDE nichts; Aus stellt wieder her. Der Wert
  // ohne Merker am Ort von DelphiLSP gehört dem Nutzer und bleibt.
  mInput := UserDelphi13;
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, '37.0 Plugin: nichts');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  ExpectNothingAtIde(mPlan, '37.0: Plugin → Server');
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(2, Integer(Length(mInput.Markers)), '37.0: die beiden Merker bleiben');
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  Assert.AreEqual('True', ValueOf(mInput, cPas, TDpccIdeCheck.cDeclarationInformation), '37.0 Aus: Pascal');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cDeclarationInformation),
    '37.0 Aus: Wert des Nutzers am Ort von DelphiLSP');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, '37.0: Anbieter DelphiLSP');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), '37.0: Merker entfallen');

  // Älterer DWORD-Merker (vor IDECHECK) für Help Insight: Der Wert steht schon so, wie beide Betriebsarten ihn
  // wollen; Server plant dasselbe wie Plugin, und Aus stellt den Wert von vor dpcc her.
  mInput := Delphi12;
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
  Assert.IsTrue(TDpccIdeContext.DecodeLegacyMarker(cBase12,
    'IdeHelpInsightDisabled 23.0 Borland.EditOptions.Borland.CodeInsight.LSP.Pascal', 1, mMarker), 'DWORD-Merker');
  mInput.Markers := [mMarker];
  mAsServer := WithMode(mInput, TDpccOperatingMode.Server);
  mPlan := TDpccIdeContext.Plan(mAsServer, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start)), IdeSide(mPlan),
    'DWORD-Merker: Server wie Plugin');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight steht schon auf False');
  mPlan.ApplyTo(mAsServer);
  TDpccIdeContext.Plan(mAsServer, TDpccIdeContextTrigger.MasterOff).ApplyTo(mAsServer);
  Assert.AreEqual('True', ValueOf(mAsServer, cLsp, TDpccIdeCheck.cHelpInsight), 'Aus: Wert von vor dpcc');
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
  // Nur wenn dpcc arbeitet: in der Betriebsart Aus nichts. Schritt A2: Server kopiert dasselbe wie Plugin (für die
  // IDE derselbe Satz).
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(FeatureInput(cBase13), TDpccOperatingMode.Off))),
    'Betriebsart Aus');
  mWrites := TDpccIdeContext.FeatureCopies(FeatureInput(cBase13), TDpccOperatingMode.Server);
  Assert.AreEqual(3, Integer(Length(mWrites)), 'Betriebsart Server: dieselben drei Lücken');
  Assert.IsTrue(CopyOf(mWrites, TDpccIdeCheck.cBlockWrapStyle, mValue) and (mValue = '2'), 'Server: Block Wrap Style');
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.FeatureCopies(FeatureInput(cBase12),
    TDpccOperatingMode.Server))), 'Delphi 12, Server');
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

    // Server mit OK (Anlass aus der gespeicherten Betriebsart): bleibt beim nächsten Start Server.
    mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, ServerState);
    mTrigger := TDpccIdeContext.ModeTrigger(mInput.Dpcc.OperatingMode);
    Assert.AreEqual(Ord(TDpccIdeContextTrigger.ServerOn), Ord(mTrigger), mBase + ': Anlass Server');
    TDpccIdeContext.Plan(mInput, mTrigger).ApplyTo(mInput);
    Assert.AreEqual(Ord(TDpccOperatingMode.Server),
      Ord(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).OperatingMode), mBase + ': Server bleibt');
    // Schritt A2: Server, im Dialog DelphiLSP gewählt, OK: wie bei Plugin. Delphi 12 bleibt Server (DelphiLSP ist dort
    // der Anbieter beider Betriebsarten), Delphi 13 wird Aus.
    mChoice := Clone(mInput);
    mChoice.ProviderId := TDpccIdeCheck.cDelphiLspId;
    TDpccIdeContext.Plan(mChoice, TDpccIdeContextTrigger.Start).ApplyTo(mInput);
    if mBase = cBase12 then
    begin
      Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mInput.Dpcc.OperatingMode), mBase + ': DelphiLSP → Server');
      Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges,
        mBase + ': Gegenprüfung nichts');
    end
    else
    begin
      Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mInput.Dpcc.OperatingMode), mBase + ': DelphiLSP → Aus');
    end;
  end;
end;

procedure TDpccIdeCheckTests.ServerNoticesAreThoseOfPlugin;
var
  mInput: TDpccIdeCheckInput;
  mPlan, mPlugin: TDpccIdeContextPlan;
  mBase, mWhat: string;
  mBefore: TDpccOperatingMode;
begin
  for mBase in cBothBases do
  begin
    // Aus → Server: derselbe Hinweis wie Aus → Plugin, gleich welche Betriebsart die Seite als „davor“ nennt (sie hat
    // die neue schon gespeichert; der Hinweis hängt nicht mehr an der Betriebsart davor).
    for mBefore := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      mWhat := mBase + ', davor ' + IntToStr(Ord(mBefore));
      mInput := WithProvider(mBase, TDpccIdeCheck.cDelphiLspId, ServerState);
      mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, mBefore);
      mPlugin := TDpccIdeContext.Plan(WithMode(mInput, TDpccOperatingMode.Plugin), TDpccIdeContextTrigger.MasterOn,
        mBefore);
      Assert.IsTrue(mPlan.Notice <> '', mWhat + ': Hinweis');
      Assert.AreEqual(mPlugin.Notice, mPlan.Notice, mWhat + ': Hinweis wie Plugin');
      Assert.IsFalse(ContainsText(mPlan.Notice, 'Umleitung') or ContainsText(mPlan.Notice, 'Code-Insight-Server') or
        ContainsText(mPlan.Notice, 'originale DelphiLSP'), mWhat + ': Wortlaut der früheren Umleitung: ' +
        mPlan.Notice);
      // Danach kein Hinweis mehr: Server bleibt Server, und der Wechsel nach Plugin ändert an der IDE nichts.
      mPlan.ApplyTo(mInput);
      Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, mBefore).Notice,
        mWhat + ': Server bleibt Server');
      Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn,
        TDpccOperatingMode.Server).Notice, mWhat + ': Server → Plugin');
    end;
  end;
  // Delphi 12, Aus → Server: Die umgestellten Optionen liest die IDE erst beim nächsten Start; der Anbieter bleibt.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, TDpccOperatingMode.Off);
  Assert.IsTrue(StartsText('Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (', mPlan.Notice),
    mPlan.Notice);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'erst beim nächsten Start von Delphi 12'), mPlan.Notice);
  Assert.IsFalse(mPlan.ProviderChanged, 'Delphi 12: Anbieter bleibt');
  // Delphi 13, Aus → Server: Der Anbieter wird dpcc.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, TDpccOperatingMode.Off);
  Assert.AreEqual('dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart von ' +
    'Delphi.', mPlan.Notice);
  // Delphi 13, Server → Aus (die Seite hat Aus schon gespeichert): Der Anbieter geht zurück.
  mPlan.ApplyTo(mInput);
  mInput.Dpcc := State(False, True, True);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff, TDpccOperatingMode.Server);
  Assert.IsTrue(ContainsText(mPlan.Notice, 'wieder auf DelphiLSP gestellt'), mPlan.Notice);
  Assert.IsFalse(ContainsText(mPlan.Notice, 'originale DelphiLSP'), mPlan.Notice);
  // Ohne etwas zurückzustellen kein Hinweis, auch wenn davor Server galt.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff,
    TDpccOperatingMode.Off).Notice, 'Aus bleibt Aus');
  Assert.AreEqual('', TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff,
    TDpccOperatingMode.Server).Notice, 'Aus mit DelphiLSP: nichts zurückzustellen');
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn, TDpccOperatingMode.Off);
  Assert.AreEqual('dpcc switched the IDE''s Code Insight provider to dpcc; takes effect after restarting Delphi.',
    mPlan.Notice);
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
  Assert.IsTrue(StartsText('Betriebsart Plugin: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).', mStatus),
    mStatus);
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
  // Schritt A2, Plugin → Server (die IDE läuft mit dpcc): Für die IDE ändert sich nichts, nichts wartet auf den
  // Neustart.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDpccId, State(True, True, True));
  mInput.RunningProviderId := TDpccIdeCheck.cDpccId;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).', mStatus),
    mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'nächsten Start'), 'Plugin → Server: nichts offen: ' + mStatus);
  Assert.IsFalse(ContainsText(mStatus, 'dpcc.LspServer.exe'), 'kein Wortlaut der früheren Umleitung: ' + mStatus);
  // Aus → Server mit OK: wie bei Plugin wartet der Anbieter dpcc auf den Neustart.
  mInput := WithProvider(cBase13, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.RunningProviderId := TDpccIdeCheck.cDelphiLspId;
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).ApplyTo(mInput);
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Betriebsart Server: dpcc ist der Code-Insight-Anbieter (dpcc.CodeInsight).', mStatus),
    mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Der Anbieter wird beim nächsten Start von Delphi dpcc.'), mStatus);
  TDpccTextLanguage.Current := TDpccLanguage.English;
  mStatus := TDpccIdeContext.StatusText(mInput);
  Assert.IsTrue(StartsText('Mode Server: dpcc is the Code Insight provider (dpcc.CodeInsight).', mStatus), mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'The provider becomes dpcc at the next start of Delphi.'), mStatus);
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
    // Der Rückweg nennt die Betriebsart Aus; von einer Umleitung ist keine Rede mehr (Schritt A2).
    Assert.IsTrue(ContainsText(mReport, 'Betriebsart Aus') or ContainsText(mReport, 'mode Off'), mReport);
    Assert.IsFalse(ContainsText(mReport, 'Umleitung') or ContainsText(mReport, 'redirect'), mReport);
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

  // Plugin → Server (seit Schritt A2 dieselben Ziele): nichts an der IDE, Werte und Merker bleiben.
  Switch(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
  ExpectLsp('Plugin → Server', ['False', 'False', 'False', 'False', 'False']);
  ExpectMarkers('Plugin → Server', [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches]);
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');

  // Server → Plugin: wieder nichts.
  Switch(TDpccIdeContextTrigger.MasterOn, 'Server → Plugin');
  ExpectNothingAtIde(mPlan, 'Server → Plugin');
  ExpectLsp('Server → Plugin', ['False', 'False', 'False', 'False', 'False']);
  ExpectMarkers('Server → Plugin', [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches]);

  // Plugin → Aus: alles auf die Werte des Nutzers.
  Switch(TDpccIdeContextTrigger.MasterOff, 'Plugin → Aus');
  ExpectLsp('Plugin → Aus', ['False', 'False', 'True', 'True', 'True']);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Plugin → Aus: keine Merker');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Anbieter DelphiLSP');

  // Aus → Server und zurück: dieselben Werte und Merker wie bei Aus → Plugin.
  Switch(TDpccIdeContextTrigger.ServerOn, 'Aus → Server');
  Assert.IsFalse(WritesAt(mPlan, cPas), 'nichts an Pascal');
  ExpectLsp('Aus → Server', ['False', 'False', 'False', 'False', 'False']);
  ExpectMarkers('Aus → Server', [TDpccIdeCheck.cAutoInvoke, TDpccIdeCheck.cDeclarationInformation,
    TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches]);
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cAutoInvoke), 'Aus → Server: Auto Invoke aus');
  Assert.AreEqual(TDpccIdeCheck.cDelphiLspId, mInput.ProviderId, 'Aus → Server: Anbieter bleibt DelphiLSP');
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
  // Delphi 12, Server mit den Werten des Nutzers (alles an). Schritt A2: Server stellt wie Plugin fünf Optionen im
  // Satz von DelphiLSP aus, je mit Merker; Aus dreht sie zurück.
  mInput := Delphi12;
  mInput.Dpcc := State(False, True, True);
  mInput.SetValue(cLsp, TDpccIdeCheck.cAutoInvoke, 'True');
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
  Assert.AreEqual(5, Integer(Length(mUndos)), 'fünf Rückwege');
  Assert.AreEqual(0, Integer(Length(TDpccIdeContext.ExitRepairs(mInput, mUndos))), 'nichts überschrieben: nichts');
  // Beim Beenden schreibt die IDE ihren Speicher (Stand beim Start der Sitzung: aus) zurück; gesehen am 28.11.2026.
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'False');
  mInput.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'False');
  mRepairs := TDpccIdeContext.ExitRepairs(mInput, mUndos);
  Assert.AreEqual(2, Integer(Length(mRepairs)), 'beide erneut');
  Assert.AreEqual('True', mRepairs[0].Value, 'Wert des Nutzers');
  Assert.AreEqual('True', mRepairs[1].Value, 'Wert des Nutzers');
  // Hat der Nutzer etwas anderes eingestellt (hier: Wert entfernt), bleibt es.
  mInput.RemoveValue(cLsp, TDpccIdeCheck.cDeclarationInformation);
  Assert.AreEqual(1, Integer(Length(TDpccIdeContext.ExitRepairs(mInput, mUndos))), 'nur der überschriebene');
  // Setzt ein späterer Plan die Werte wieder mit Merker, entfällt der Rückweg.
  mInput.SetValue(cLsp, TDpccIdeCheck.cDeclarationInformation, 'True');
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
  mInput.Dpcc := ServerState;
  mBefore := Clone(mInput);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.TrackUndos(mUndos, mBefore, mPlan);
  Assert.AreEqual(0, Integer(Length(mUndos)), 'Server setzt alle fünf wieder mit Merkern');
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

  // Aus unverändert.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Off), Ord(mPlan.OperatingMode), 'Aus bleibt');
  Assert.IsFalse(mPlan.HasChanges, 'Aus: nichts');
  // Schritt A2, Server: bleibt Server, dpcc arbeitet, und der Plan tut an der IDE dasselbe wie für Plugin.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server bleibt');
  Assert.IsTrue(mPlan.Enabled and mPlan.KeepsLsp, 'Server: dpcc arbeitet, Manager bleibt DelphiLSP');
  Assert.IsFalse(WritesAt(mPlan, cSrc), 'Server: Anbieter unberührt');
  Assert.AreEqual(IdeSide(TDpccIdeContext.Plan(WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId,
    State(True, True, True)), TDpccIdeContextTrigger.Start)), IdeSide(mPlan), 'Server: dieselben Schritte wie Plugin');
  mPlan.ApplyTo(mInput);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'Server: danach nichts');
  // Server mit dpcc (im Dialog gewählt): bleibt Server, der Anbieter zurück auf DelphiLSP.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDpccId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server + dpcc: Server');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Server + dpcc: Anbieter DelphiLSP');
  Assert.IsTrue(StartsText('Betriebsart Server unter Delphi 12: dpcc hat den Code-Insight-Anbieter der IDE wieder ' +
    'auf DelphiLSP gestellt', mPlan.Notice), mPlan.Notice);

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

  // Plugin → Server (seit Schritt A2 dieselben Ziele): nichts an der IDE; die Merker bleiben und behalten den Wert des
  // Nutzers.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
  Assert.AreEqual(0, Integer(Length(mPlan.RestoredNames)), 'nichts zurückgedreht');
  mPlan.ApplyTo(mInput);
  for mName in cOwn do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), mName + ': bleibt in der Betriebsart Server aus');
    Assert.IsTrue(mInput.TryGetMarker(cLsp, mName, mMarker) and mMarker.OriginalExists and
      (mMarker.Original = 'True'), mName + ': Wert des Nutzers bleibt gemerkt');
  end;
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cErrorInsight), 'Server: Error Insight unberührt');

  // Server → Plugin: wieder nichts.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOn);
  ExpectNothingAtIde(mPlan, 'Server → Plugin');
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
  // Aus, im Dialog dpcc gewählt: Wunsch nach Plugin, Anbieter DelphiLSP. Unter Server bleibt Server (Schritt A2:
  // dpcc arbeitet dort schon), der Anbieter geht ebenso zurück auf DelphiLSP.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mPlan.OperatingMode), 'Aus + dpcc gewählt: Plugin');
  Assert.IsTrue(mPlan.EnabledChanged and mPlan.OperatingModeChanged, 'umgestellt');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Aus + dpcc gewählt: Anbieter DelphiLSP');
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mInput.ProviderId := TDpccIdeCheck.cDpccId;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server + dpcc gewählt: bleibt Server');
  Assert.IsFalse(mPlan.OperatingModeChanged, 'Server + dpcc gewählt: nicht umgestellt');
  Assert.IsTrue(HasWrite(mPlan, cSrc, TDpccIdeCheck.cProviderValue, mWrite) and
    (mWrite.Value = TDpccIdeCheck.cDelphiLspId), 'Server + dpcc gewählt: Anbieter DelphiLSP');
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
  mInput, mStart: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mResult: TDpccIdeCheckResult;
  mKeys: TArray<string>;
  mKey, mName: string;
begin
  // Betriebsart Aus mit DelphiLSP, alles an.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mStart := Clone(mInput);
  mKeys := TDpccIdeCheck.DpccKeys(mInput);
  // Schritt A2: Die Prüfung kennt beide in der Betriebsart Server als Ziel wie in Plugin: an = Abweichung.
  mResult := TDpccIdeCheck.Evaluate(WithMode(mInput, TDpccOperatingMode.Server));
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(MatchText(mName, mResult.DeviationNames), mName + ': Abweichung in der Betriebsart Server: ' +
      mResult.Report);
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasWrite(mPlan, mKey, mName, mWrite) and (mWrite.Value = 'False') and not mWrite.Delete,
        mKey + '\' + mName + ': aus');
      Assert.IsTrue(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': Merker');
      Assert.AreEqual(TDpccIdeContext.MarkerName(ABaseKey, mKey, mName), mMarker.StoreName, mName + ': Name');
      Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
      Assert.IsTrue(MatchText(mName, mPlan.SetNames), mName + ': als gesetzt gemeldet');
    end;
  end;
  if ABaseKey = cBase12 then
  begin
    Assert.IsFalse(WritesAt(mPlan, cPas), 'Delphi 12: Borland.EditOptions.Pascal unberührt');
  end;
  Assert.IsFalse(mPlan.LegacyTooltipDone, 'keine Überführung, wenn sie nicht aussteht');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'danach keine Abweichung: ' + mResult.Report);
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn).HasChanges, 'Gegenprüfung: nichts');
  Assert.IsFalse(TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start).HasChanges, 'Start danach: nichts');
  // Aus: die Werte des Nutzers, Merker entfallen.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff);
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasWrite(mPlan, mKey, mName, mWrite) and (mWrite.Value = 'True'), mKey + '\' + mName +
        ': zurück');
      Assert.IsTrue(MatchText(mName, mPlan.RestoredNames), mName + ': als zurückgedreht gemeldet');
    end;
  end;
  mPlan.ApplyTo(mInput);
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'Merker entfallen');
  ExpectSameValues(mStart, mInput, 'am Ende');
  // Hat der Nutzer beide Schalter selbst aus: nichts zu schreiben und kein Merker (der Wert gehört dem Nutzer); Aus
  // lässt sie aus.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  for mName in cTooltipNames do
  begin
    mInput.SetValue(cLsp, mName, 'False');
    mInput.SetValue(cPas, mName, 'False');
  end;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsFalse(HasWrite(mPlan, mKey, mName, mWrite), mKey + '\' + mName + ': passt schon');
      Assert.IsFalse(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': kein Merker');
    end;
  end;
  mPlan.ApplyTo(mInput);
  TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.MasterOff).ApplyTo(mInput);
  for mName in cTooltipNames do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), mName + ': Aus lässt den Wert des Nutzers');
  end;
  // Ohne eigenen Tooltip sind die Schalter kein Ziel: an bleibt an.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, False, False));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  for mKey in mKeys do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsFalse(HasWrite(mPlan, mKey, mName, mWrite), mKey + '\' + mName + ': ohne eigenen Tooltip unberührt');
    end;
  end;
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

  procedure ExpectUserWatches(const AWhat: string);
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), AWhat + ': ToolTip Watches');
    Assert.IsFalse(mInput.TryGetMarker(cLsp, TDpccIdeCheck.cToolTipWatches, mMarker),
      AWhat + ': kein Merker für den Wert des Nutzers');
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
  ExpectUserWatches('Aus → Plugin');

  // Plugin → Server (seit Schritt A2 dieselben Ziele): nichts geschrieben; Help Insight behält True als Wert davor,
  // ToolTip Watches bleibt der Wert des Nutzers ohne Merker.
  Step(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
  ExpectLsp('Plugin → Server', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  ExpectUserWatches('Plugin → Server');

  // Die IDE schreibt beim OK ihren Stand aus dem Speicher zurück (dort ist Help Insight noch an): Die Gegenprüfung
  // setzt erneut, und der Wert davor bleibt der vor dem ersten Eingriff.
  mInput.SetValue(cLsp, TDpccIdeCheck.cHelpInsight, 'True');
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite) and (mWrite.Value = 'False'),
    'Help Insight: erneut aus');
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cToolTipWatches, mWrite), 'ToolTip Watches: unberührt');
  mPlan.ApplyTo(mInput);
  ExpectLsp('nach dem Rückschreiben der IDE', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  ExpectUserWatches('nach dem Rückschreiben der IDE');

  // Server → Plugin → Server: nichts ändert sich.
  Step(TDpccIdeContextTrigger.MasterOn, 'Server → Plugin');
  ExpectNothingAtIde(mPlan, 'Server → Plugin');
  ExpectLsp('Server → Plugin', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  Step(TDpccIdeContextTrigger.ServerOn, 'Plugin → Server (zweites Mal)');
  ExpectNothingAtIde(mPlan, 'Plugin → Server (zweites Mal)');
  ExpectLsp('Plugin → Server (zweites Mal)', TDpccIdeCheck.cHelpInsight, 'False', 'True');
  ExpectUserWatches('Plugin → Server (zweites Mal)');

  // Server → Aus: die Werte von vor dpcc, keine Merker.
  Step(TDpccIdeContextTrigger.MasterOff, 'Server → Aus');
  Assert.AreEqual('True', ValueOf(mInput, cLsp, TDpccIdeCheck.cHelpInsight), 'am Ende: Help Insight an');
  Assert.AreEqual('False', ValueOf(mInput, cLsp, TDpccIdeCheck.cToolTipWatches), 'am Ende: ToolTip Watches aus');
  Assert.AreEqual(0, Integer(Length(mInput.Markers)), 'am Ende: keine Merker');
  ExpectSameValues(mStart, mInput, 'am Ende');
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

  // Wechsel auf Server (OK; seit Schritt A2 dieselben Ziele wie Plugin): nichts geschrieben, die fünf Merker bleiben.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
  mPlan.ApplyTo(mInput);
  mResult := TDpccIdeCheck.Evaluate(mInput);
  Assert.AreEqual(0, CountOf(mResult, TDpccIdeSeverity.Deviation), 'Server: keine Abweichung: ' + mResult.Report);
  Assert.AreEqual(5, Integer(Length(mInput.Markers)), 'dieselben fünf Merker');
  for mName in cTooltipNames do
  begin
    Assert.AreEqual('False', ValueOf(mInput, cLsp, mName), mName + ': bleibt in der Betriebsart Server aus');
  end;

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

  // Überführung steht aus, gespeichert ist schon Server (Start). Schritt A2: wie bei Plugin nur die beiden Merker
  // „False, davor True“, kein Wert der IDE ändert sich.
  mInput := LegacyDelphi12;
  mInput.Dpcc := ServerState;
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Server: überführt');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'Server: kein Wert der IDE geändert: ' + mPlan.LogLine);
  Assert.AreEqual(2, Integer(Length(mPlan.MarkerWrites)), 'Server: genau zwei Merker');
  for mName in cTooltipNames do
  begin
    Assert.IsTrue(HasMarkerWrite(mPlan, cLsp, mName, mMarker), mName + ': Merker');
    Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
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

  // Wechsel auf Server (seit Schritt A2 dieselben Ziele wie Plugin): nichts geschrieben, die Merker bleiben; Aus
  // stellt an beiden Orten den Wert von vor dpcc her.
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'Server');
  ExpectNothingAtIde(mPlan, 'Plugin → Server');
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

  // Überführung steht aus und der Nutzer wählt gleich Server: wie bei Plugin vier Merker „False, davor True“, kein
  // Wert der IDE ändert sich.
  mInput := UserDelphi13;
  mInput.Dpcc.LegacyTooltipPending := True;
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(mPlan.LegacyTooltipDone, 'Server: überführt');
  Assert.AreEqual(0, Integer(Length(mPlan.Writes)), 'Server: kein Wert der IDE geändert: ' + mPlan.LogLine);
  Assert.AreEqual(4, Integer(Length(mPlan.MarkerWrites)), 'Server: vier Merker');
  for mKey in [cPas, cLsp] do
  begin
    for mName in cTooltipNames do
    begin
      Assert.IsTrue(HasMarkerWrite(mPlan, mKey, mName, mMarker), mKey + '\' + mName + ': Merker');
      Assert.AreEqual('False'#9'=True', TDpccIdeContext.EncodeMarker(mMarker), mName + ': False, davor True');
      Assert.IsFalse(DeletesMarker(mPlan, cBase13, mKey, mName), mKey + '\' + mName + ': Merker nicht gelöscht');
    end;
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
  // Schritt A2: Server lässt Help Insight wie Plugin auf False; der Merker bleibt, wie er ist.
  Assert.IsFalse(HasWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mWrite), 'Help Insight bleibt False');
  Assert.IsFalse(HasMarkerWrite(mPlan, cLsp, TDpccIdeCheck.cHelpInsight, mMarker), 'Merker Help Insight unverändert');
  Assert.IsFalse(DeletesMarker(mPlan, cBase12, cLsp, TDpccIdeCheck.cHelpInsight), 'Merker Help Insight bleibt');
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

procedure TDpccIdeCheckTests.LegacyServerFlagFromSettings;
const
  cName12 = 'IdeAdopted 23.0 ServerProcess';
var
  mSettings, mLoaded: TDpccPluginSettings;
  mStore: IDpccMemorySettingsStore;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsFalse(mSettings.ServerProcessAdopted, 'Vorgabe: nicht festgehalten');
  Assert.IsFalse(TDpccIdeDpccState.From(mSettings).LegacyServerPending, 'ohne Version nie');
  mSettings.IdeVersion := '23.0';
  Assert.IsTrue(TDpccIdeDpccState.From(mSettings).LegacyServerPending, 'steht aus');
  mSettings.ServerProcessAdopted := True;
  Assert.IsFalse(TDpccIdeDpccState.From(mSettings).LegacyServerPending, 'erledigt');
  // Unabhängig von der Überführung der Tooltip-Merker (Schritt 3b).
  Assert.IsTrue(TDpccIdeDpccState.From(mSettings).LegacyTooltipPending, 'Tooltip-Merker stehen weiter aus');
  // Nur SaveAdoption schreibt den Merker, je Version (und Profil).
  Assert.AreEqual(cName12, TDpccPluginSettings.AdoptedName(TDpccPluginSettings.cAdoptedServerProcess, '23.0'),
    'Name');
  Assert.AreEqual('IdeAdopted dpccSwitchTest 37.0 ServerProcess', TDpccPluginSettings.AdoptedName(
    TDpccPluginSettings.cAdoptedServerProcess, TDpccCodeInsightKeys.ScopeText(cTestProfile13)), 'Name je Profil');
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.SaveAdoption(mStore);
  Assert.AreEqual(1, Integer(Length(mStore.Names)), string.Join(', ', mStore.Names));
  Assert.AreEqual('1', mStore.Text(cName12), 'Merker je Version');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '37.0';
  mLoaded.Load(mStore);
  Assert.IsFalse(mLoaded.ServerProcessAdopted, 'andere Version');
  Assert.IsTrue(TDpccIdeDpccState.From(mLoaded).LegacyServerPending, 'andere Version: steht aus');
  mLoaded := TDpccPluginSettings.Defaults;
  mLoaded.IdeVersion := '23.0';
  mLoaded.Load(mStore);
  Assert.IsTrue(mLoaded.ServerProcessAdopted, 'dieselbe Version');
  Assert.IsFalse(TDpccIdeDpccState.From(mLoaded).LegacyServerPending, 'dieselbe Version: erledigt');
  // Save (OK auf der Seite) schreibt den Merker nicht.
  mStore := TDpccMemorySettingsStore.Create;
  mSettings.Save(mStore);
  Assert.IsFalse(MatchText(cName12, mStore.Names), 'Save schreibt den Merker nicht');
  // Ohne Version schreibt auch SaveAdoption nichts.
  mSettings := TDpccPluginSettings.Defaults;
  mSettings.ServerProcessAdopted := True;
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

procedure TDpccIdeCheckTests.ServerLogLineSaysDpccOn(ABaseKey: string);
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mServer: string;
begin
  mServer := TDpccOperatingModes.LogName(TDpccOperatingMode.Server);
  // Betriebsart Server beim Start: dpcc arbeitet (eigene Fenster, Sprachserver als eigener Prozess); „dpcc aus“
  // stimmte dafür nie, und eine Umleitung gibt es seit Schritt A2 nicht mehr.
  if ABaseKey = cBase12 then
  begin
    // Delphi 12: DelphiLSP ist der Anbieter beider Betriebsarten.
    mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, ServerState);
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.IsTrue(StartsText('IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc an (Delphi 12: Manager ' +
      'bleibt DelphiLSP); Betriebsart ' + mServer, mPlan.LogLine), mPlan.LogLine);
  end
  else
  begin
    mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDpccId, ServerState);
    mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
    Assert.IsTrue(StartsText('IDE-Kontext (Start): dpcc.CodeInsight → dpcc an; Betriebsart ' + mServer,
      mPlan.LogLine), mPlan.LogLine);
  end;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mPlan.OperatingMode), 'bleibt Server');
  Assert.IsFalse(ContainsText(mPlan.LogLine, '→ dpcc aus') or ContainsText(mPlan.LogLine, 'Umleitung'),
    mPlan.LogLine);
  // Server mit OK aus Aus.
  mInput := WithProvider(ABaseKey, TDpccIdeCheck.cDelphiLspId, State(False, True, True));
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.ServerOn);
  Assert.IsTrue(StartsText('IDE-Kontext (Betriebsart Server): Borland.CodeInsight.LSP.Pascal → dpcc an',
    mPlan.LogLine), mPlan.LogLine);
  Assert.IsTrue(ContainsText(mPlan.LogLine, '; Betriebsart ' + mServer + ' (geändert)'), mPlan.LogLine);
  Assert.IsFalse(ContainsText(mPlan.LogLine, 'Umleitung'), mPlan.LogLine);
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
  Assert.IsFalse(ContainsText(mStatus, 'Betriebsart Server (Delphi 12): Der Code-Insight-Anbieter'),
    'gewählte nicht als wirksam: ' + mStatus);
  Assert.IsTrue(ContainsText(mStatus, 'Von dpcc gesetzt'), 'übrige Zeilen bleiben: ' + mStatus);
  // Wirksam ist die gewählte: wie ohne Angabe.
  Assert.AreEqual(TDpccIdeContext.StatusText(mInput), TDpccIdeContext.StatusText(mInput, TDpccOperatingMode.Server),
    'kein Wechsel offen');
  Assert.IsTrue(StartsText('Betriebsart Server (Delphi 12): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP',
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
  // Schritt A2, Server wie Plugin: Der Start in der Betriebsart Server bringt dieselbe Zeile, und sie nennt gesetzte
  // wie zurückgedrehte Werte.
  mInput := WithProvider(cBase12, TDpccIdeCheck.cDelphiLspId, ServerState);
  mPlan := TDpccIdeContext.Plan(mInput, TDpccIdeContextTrigger.Start);
  Assert.AreEqual('', mPlan.Notice, 'Server: Plan ohne Hinweis beim Start');
  Assert.AreEqual(Format(cLine, [mNames]), TDpccIdeContext.StartNotice(mPlan, cBase12), 'Start als Server');
  mPlan := Default(TDpccIdeContextPlan);
  mPlan.OperatingMode := TDpccOperatingMode.Server;
  mPlan.SetNames := [TDpccIdeCheck.cAutoInvoke];
  Assert.AreEqual(Format(cLine, [TDpccIdeCheck.cAutoInvoke]), TDpccIdeContext.StartNotice(mPlan, cBase12),
    'Server: gesetzt');
  mPlan.RestoredNames := [TDpccIdeCheck.cHelpInsight];
  Assert.AreEqual(Format(cLine, [TDpccIdeCheck.cAutoInvoke + ', ' + TDpccIdeCheck.cHelpInsight]),
    TDpccIdeContext.StartNotice(mPlan, cBase12), 'Server: gesetzt und zurückgedreht');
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
