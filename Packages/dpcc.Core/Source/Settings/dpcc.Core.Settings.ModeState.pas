unit dpcc.Core.Settings.ModeState;

// Stand der Betriebsart in der laufenden Sitzung (Auftrag MS; Schritt 1: die Regeln, Schritt 2: verdrahtet in
// dpcc.IDE.Foundation.Settings, EffectiveMode), ohne VCL, ohne Registry und ohne Prozesszugriff; alles kommt als
// gemessene Angabe herein (TDpccModeFacts).
//   - Wirksame Betriebsart (EffectiveMode): Delphi 12 (BDS 23.0) liest seine Code-Insight-Optionen nur beim Start und
//     startet seinen Sprachserver nur je Projektgruppe. Dort gilt deshalb (Entscheidung des Nutzers vom 03.12.2026) bis
//     zum Neustart die Betriebsart, mit der die Sitzung begann; OK im Optionsdialog speichert nur die Wahl. Delphi 13
//     (BDS 37.0), neuere und unbekannte Versionen wechseln wie bisher sofort: wirksam ist die gewählte.
//   - IST-Satz (Sentence): genau ein Satz für die Optionsseite und den Meldungsreiter „dpcc“, gebildet aus dem, was
//     wirklich läuft (Umleitung, Prozesse, eingebauter Server), nie aus der Registry. Er nennt immer, was gewählt ist,
//     wer gerade antwortet und, wenn das abweicht, ab wann die Wahl gilt (Delphi 12: nach dem Neustart; sonst der
//     Auslöser, etwa das erneute Öffnen der Projektgruppe). Der Fall dahinter ist einzeln abfragbar (Situation).
//   - Hinweiszeile zum Wechsel (SwitchHint): nur unter Delphi 12, wenn die gewählte Betriebsart erst nach dem Neustart
//     gilt („Betriebsart X gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Y.“).
//   - Zeile nach einer geänderten Wahl (ChoiceHint, Schritt 2): nach OK im Optionsdialog bzw. nach der Wahl im
//     Code-Insight-Dialog der IDE, nur unter Delphi 12 und nur, wenn sich die Wahl geändert hat. Steht der Wechsel
//     aus, ist es SwitchHint; ist wieder die Betriebsart vom Start gewählt, sagt sie, dass kein Wechsel mehr aussteht.
//   - Betriebsart der Umleitung (RedirectMode, Schritt 2): wonach der Hook auf den Start von DelphiLSP.exe
//     entscheidet. Unter Delphi 12 immer die Betriebsart vom Start, weder die gespeicherte noch die der offenen Seite
//     „dpcc“; sonst wie bisher die der offenen Seite, ohne sie die gespeicherte.
// Wer antwortet (Responder), in dieser Reihenfolge: ein lebender umgeleiteter Prozess dpcc.LspServer.exe; der laufende
// eingebaute Sprachserver von dpcc (läuft das originale DelphiLSP daneben, wie unter Delphi 12 in der Betriebsart
// Plugin, wird es genannt); das laufende originale DelphiLSP; sonst niemand. Was der Hook nicht beobachten kann
// (Umleitung nicht eingebaut), gilt als nicht gestartet; in der Betriebsart Aus antwortet dann DelphiLSP.
// Texte in beiden Sprachen in der eigenen Tabelle (Muster aus dpcc.Core.Localization.Language); jede Textfunktion gibt
// es mit der Sprache als Parameter und ohne (aktuelle Sprache). Betriebsarten heißen wie auf der Seite dpcc (Aus,
// Plugin, Server bzw. Off, Plugin, Server). LogLine ist nie übersetzt.
// Schritt 3a (der gemessene Satz in der IDE):
//   - Messung (TDpccModeReading): die Rohwerte, wie die IDE-Schicht sie ohne Wartezeit liest (Zähler und
//     Prozessnummern der Umleitung, Lebenszeichen der beiden Prozesse, Stand des eingebauten Sprachservers aus dem
//     Zustand seiner Sitzung, TDpccBuiltInReading); Facts macht daraus die Angaben für den Satz.
//   - Eingebauter Sprachserver (BuiltInMayStart, BuiltInState, BuiltInBlockLine): Er darf nur in der wirksamen
//     Betriebsart Plugin starten und nie, solange ein umgeleitetes dpcc.LspServer.exe lebt; die Protokollzeile sagt,
//     was stattdessen antwortet.
//   - Ansage (TDpccModeAnnouncer): der Satz für den Meldungsreiter „dpcc“ nur, wenn er sich gegenüber dem zuletzt
//     gezeigten geändert hat (verglichen wird unabhängig von der Sprache), und nicht im Übergang „startet gerade“;
//     die Protokollzeile bei jeder Änderung der Angaben.
// Frühstart (EarlyStart): Der eingebaute Sprachserver startet nicht mehr erst mit der ersten Anfrage, sondern sobald
// in der wirksamen Betriebsart Plugin eine Quelltextdatei, die dpcc bedient, im Editor angezeigt wird. Die Regel
// (EarlyStart) sagt nur, ob jetzt angestoßen wird; gestartet wird wie bisher im Hintergrund, ohne Warten. Nie beim
// Laden des Packages ohne angezeigte Datei, nie in den Betriebsarten Aus und Server, nie neben einem lebenden
// dpcc.LspServer.exe, nicht während eines Starts und nicht, solange der Start zurückgehalten ist (Sperre nach
// Fehlstart, zweimal gleich abgestürzt, abgebaut). EarlyStartLine, EarlyStartDoneLine, EarlyStartCancelledLine und
// EarlyStartSkipLine sind die Zeilen fürs dpcc.log (nie übersetzt, ohne Pfade).

interface

uses
  dpcc.Core.Localization.Language,
  dpcc.Core.Lsp.SessionLifecycle,
  dpcc.Core.Settings.OperatingMode;

{$SCOPEDENUMS ON}

type
  /// <summary>Stand des eingebauten Sprachservers von dpcc: noch nicht angefragt (startet, sobald eine Quelltextdatei
  /// im Editor angezeigt wird, spätestens mit der ersten Anfrage), startet gerade, läuft, gesperrt (darf nicht starten,
  /// etwa solange dpcc.LspServer.exe läuft).</summary>
  TDpccBuiltInServerState = (NotRequested, Starting, Running, Blocked);

  /// <summary>Wer gerade wirklich antwortet: niemand, der eingebaute Sprachserver von dpcc (allein oder mit dem
  /// originalen DelphiLSP daneben), das originale DelphiLSP von Embarcadero oder das umgeleitete dpcc.LspServer.exe.
  /// </summary>
  TDpccModeResponder = (Nobody, BuiltIn, BuiltInBesideLsp, DelphiLsp, LspServer);

  /// <summary>Fall des IST-Satzes:
  /// Matches = es antwortet, wer zur gewählten Betriebsart gehört;
  /// RestartPending = gewählt ist eine andere als die wirksame (Delphi 12), gilt nach dem Neustart;
  /// ProjectGroup = ein Prozess der vorigen Betriebsart antwortet noch, bis die Projektgruppe neu geöffnet wird;
  /// FirstProject = noch kein Sprachserver der IDE gestartet, er startet mit dem ersten Projekt;
  /// FirstRequest = Plugin, der eingebaute Sprachserver ist noch nicht angefragt (er startet, sobald eine
  /// Quelltextdatei im Editor angezeigt wird);
  /// BuiltInStarting = Plugin, der eingebaute Sprachserver startet gerade;
  /// BuiltInBlocked = Plugin, der eingebaute Sprachserver ist gesperrt;
  /// BuiltInLeft = Aus oder Server, der eingebaute Sprachserver läuft noch;
  /// ServerExeMissing = Server, dpcc.LspServer.exe nicht gefunden;
  /// RedirectMissing = Server, der Hook ist nicht eingebaut;
  /// Ended = der zuletzt gestartete Sprachserver ist beendet, es antwortet niemand mehr.</summary>
  TDpccModeSituation = (Matches, RestartPending, ProjectGroup, FirstProject, FirstRequest, BuiltInStarting,
    BuiltInBlocked, BuiltInLeft, ServerExeMissing, RedirectMissing, Ended);

  /// <summary>Gemessene Angaben einer Sitzung, aus denen der IST-Satz entsteht (Prozess- und Umleitungszustand, nicht
  /// die Registry).</summary>
  TDpccModeFacts = record
    /// <summary>Gewählte (gespeicherte) Betriebsart.</summary>
    Chosen: TDpccOperatingMode;
    /// <summary>Wirksame Betriebsart der Sitzung (TDpccModeState.EffectiveMode).</summary>
    Effective: TDpccOperatingMode;
    /// <summary>Version der IDE ("23.0", "37.0"; auch mit Profil davor oder als Basisschlüssel).</summary>
    Version: string;
    /// <summary>Der Hook auf den Start von DelphiLSP.exe ist eingebaut (ohne ihn ist über die Prozesse nichts
    /// bekannt).</summary>
    HookInstalled: Boolean;
    /// <summary>Umleitungen auf dpcc.LspServer.exe in dieser Sitzung.</summary>
    RedirectCount: Integer;
    /// <summary>Das zuletzt umgeleitet gestartete dpcc.LspServer.exe lebt.</summary>
    RedirectedAlive: Boolean;
    /// <summary>Prozessnummer des zuletzt umgeleitet gestarteten dpcc.LspServer.exe; 0 = unbekannt.</summary>
    RedirectedPid: Integer;
    /// <summary>Das originale DelphiLSP.exe wurde in dieser Sitzung gestartet (soweit bekannt).</summary>
    OriginalStarted: Boolean;
    /// <summary>Das zuletzt gestartete originale DelphiLSP.exe lebt (soweit bekannt).</summary>
    OriginalAlive: Boolean;
    /// <summary>Prozessnummer des zuletzt gestarteten originalen DelphiLSP.exe; 0 = unbekannt (nur Protokoll).
    /// </summary>
    OriginalPid: Integer;
    /// <summary>Stand des eingebauten Sprachservers von dpcc.</summary>
    BuiltIn: TDpccBuiltInServerState;
    /// <summary>dpcc.LspServer.exe wurde gefunden.</summary>
    ServerExeFound: Boolean;
    /// <summary>Angaben für AChosen und AStartMode (Betriebsart beim Start der Sitzung) unter AVersion; Effective nach
    /// TDpccModeState.EffectiveMode, alle übrigen leer (nichts gemessen).</summary>
    class function ForSession(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): TDpccModeFacts;
      static;
  end;

  /// <summary>Gemessener Stand des eingebauten Sprachservers von dpcc (Schritt 3a), wie die IDE-Schicht ihn aus dem
  /// Manager liest.</summary>
  TDpccBuiltInReading = record
    /// <summary>Ein Start läuft im Hintergrund (auch „Index neu aufbauen“, das danach neu startet).</summary>
    Starting: Boolean;
    /// <summary>Die Sitzung ist bereit und ihr Serverprozess lebt.</summary>
    Running: Boolean;
    /// <summary>Ein Start ist zurückgehalten: zweimal gleich abgestürzt, Sperrzeit nach einem Fehlschlag oder Manager
    /// abgebaut.</summary>
    Held: Boolean;
    /// <summary>Aus dem Zustand der Sitzung ALifecycle zur Zeit ANow (ms): ASessionAlive = Serverprozess der bereiten
    /// Sitzung lebt, ACrashHeld = nach zwei gleichen Abstürzen angehalten. Ohne ALifecycle (kein Manager) gilt der
    /// Start als zurückgehalten.</summary>
    class function From(ALifecycle: TDpccSessionLifecycle; ASessionAlive, ACrashHeld: Boolean;
      ANow: UInt64): TDpccBuiltInReading; static;
  end;

  /// <summary>Angaben beim Anzeigen einer Datei im Editor, aus denen die Regel für den Frühstart entscheidet.
  /// </summary>
  TDpccEarlyStartFacts = record
    /// <summary>Wirksame Betriebsart der Sitzung.</summary>
    Effective: TDpccOperatingMode;
    /// <summary>Ein umgeleitet gestartetes dpcc.LspServer.exe lebt.</summary>
    RedirectedAlive: Boolean;
    /// <summary>Der Manager ist angemeldet und von der IDE nicht abgeschaltet (weder SetEnabled(False) noch abgebaut).
    /// </summary>
    ManagerEnabled: Boolean;
    /// <summary>Im Editor wird eine Datei angezeigt, die dpcc bedient (Quelltext, Sicherung nicht ausgelöst).
    /// </summary>
    FileHandled: Boolean;
    /// <summary>Stand des eingebauten Sprachservers.</summary>
    BuiltIn: TDpccBuiltInReading;
  end;

  /// <summary>Urteil der Regel für den Frühstart:
  /// Start = jetzt anstoßen;
  /// ManagerOff = Manager abgeschaltet oder abgebaut;
  /// NotPlugin = wirksame Betriebsart ist nicht Plugin;
  /// NoFile = keine Datei angezeigt, die dpcc bedient;
  /// RedirectAlive = ein umgeleitetes dpcc.LspServer.exe lebt (nie beide gleichzeitig);
  /// Running = der eingebaute Sprachserver läuft schon;
  /// Starting = ein Start läuft schon;
  /// Held = der Start ist zurückgehalten (Sperre nach Fehlstart, nach Abstürzen angehalten, abgebaut).</summary>
  TDpccEarlyStartVerdict = (Start, ManagerOff, NotPlugin, NoFile, RedirectAlive, Running, Starting, Held);

  /// <summary>Rohwerte einer Messung (Schritt 3a): was die Umleitung gezählt und gestartet hat, ob die beiden Prozesse
  /// leben und wie der eingebaute Sprachserver steht. Alles ohne Wartezeit lesbar; Facts bildet daraus die Angaben
  /// für den IST-Satz.</summary>
  TDpccModeReading = record
    /// <summary>Gewählte (gespeicherte) Betriebsart.</summary>
    Chosen: TDpccOperatingMode;
    /// <summary>Betriebsart, mit der die Sitzung begann.</summary>
    StartMode: TDpccOperatingMode;
    /// <summary>Version der IDE ("23.0", "37.0"; auch mit Profil davor).</summary>
    Version: string;
    /// <summary>Der Hook auf den Start von DelphiLSP.exe ist eingebaut.</summary>
    HookInstalled: Boolean;
    /// <summary>Umleitungen auf dpcc.LspServer.exe in dieser Sitzung.</summary>
    RedirectCount: Integer;
    /// <summary>Prozessnummer des zuletzt umgeleitet gestarteten dpcc.LspServer.exe; 0 ohne.</summary>
    ServerPid: Integer;
    /// <summary>Der Prozess ServerPid lebt.</summary>
    ServerRunning: Boolean;
    /// <summary>Prozessnummer des zuletzt nicht umgeleitet gestarteten DelphiLSP.exe; 0 ohne.</summary>
    OriginalPid: Integer;
    /// <summary>Der Prozess OriginalPid lebt.</summary>
    OriginalRunning: Boolean;
    /// <summary>dpcc.LspServer.exe wurde gefunden (zuletzt bekannter Stand der Suche).</summary>
    ServerExeFound: Boolean;
    /// <summary>Stand des eingebauten Sprachservers.</summary>
    BuiltIn: TDpccBuiltInReading;
    /// <summary>Angaben für den IST-Satz: wirksame Betriebsart nach TDpccModeState.EffectiveMode, ein Lebenszeichen
    /// zählt nur mit Prozessnummer, der eingebaute Sprachserver nach TDpccModeState.BuiltInState.</summary>
    function Facts: TDpccModeFacts;
  end;

  /// <summary>Was nach einer Messung auszugeben ist; beide leer = nichts.</summary>
  TDpccModeAnnouncement = record
    /// <summary>Satz für den Meldungsreiter „dpcc“; '' = nichts zeigen.</summary>
    Sentence: string;
    /// <summary>Zeile fürs Protokoll (nie übersetzt); '' = nichts schreiben.</summary>
    LogLine: string;
  end;

  /// <summary>Sagt den IST-Satz nur an, wenn er sich geändert hat (Schritt 3a): Update bekommt jede Messung und nennt
  /// den Satz genau dann, wenn er feststeht (Settled) und sich vom zuletzt genannten unterscheidet; die Protokollzeile
  /// bei jeder Änderung der Angaben. Verglichen wird der deutsche Satz, damit ein Wechsel der Sprache der Oberfläche
  /// nichts wiederholt. Ohne Zeitgeber und ohne eigenen Zustand außer dem zuletzt Genannten.</summary>
  TDpccModeAnnouncer = record
  private
    FShown: string;
    FLogged: string;
  public
    /// <summary>Steht der Satz zu AFacts fest? Nicht im Übergang „der eingebaute Sprachserver startet gerade“: Er
    /// endet von selbst in „antwortet“ oder im Stand davor.</summary>
    class function Settled(const AFacts: TDpccModeFacts): Boolean; static;
    /// <summary>Messung AFacts auswerten (Satz in der aktuellen Sprache bzw. ALanguage).</summary>
    function Update(const AFacts: TDpccModeFacts): TDpccModeAnnouncement; overload;
    function Update(const AFacts: TDpccModeFacts; ALanguage: TDpccLanguage): TDpccModeAnnouncement; overload;
    /// <summary>Vergessen, was zuletzt genannt wurde (neue Sitzung).</summary>
    procedure Reset;
  end;

  TDpccModeState = class
  public const
    /// <summary>Hauptversion, in der ein Wechsel der Betriebsart erst nach dem Neustart gilt (Delphi 12, BDS 23.0).
    /// </summary>
    cRestartVersion = 23;
  public
    /// <summary>Hauptversion aus AVersion ("23.0", "dpccSwitchTest 23.0", "Software\Embarcadero\BDS\23.0" → 23);
    /// 0 ohne erkennbare Version.</summary>
    class function MajorVersion(const AVersion: string): Integer; static;
    /// <summary>Gilt unter AVersion ein Wechsel der Betriebsart erst nach dem Neustart (Delphi 12)?</summary>
    class function SwitchNeedsRestart(const AVersion: string): Boolean; static;
    /// <summary>Wirksame Betriebsart der Sitzung: unter Delphi 12 immer AStartMode (Betriebsart beim Start der
    /// Sitzung), unter Delphi 13, neueren und unbekannten Versionen AChosen.</summary>
    class function EffectiveMode(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): TDpccOperatingMode;
      static;
    /// <summary>Wechsel steht aus: gewählt ist eine andere Betriebsart als die wirksame.</summary>
    class function SwitchPending(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): Boolean; static;
    /// <summary>Wer nach AFacts gerade wirklich antwortet (Reihenfolge im Kopf der Unit).</summary>
    class function Responder(const AFacts: TDpccModeFacts): TDpccModeResponder; static;
    /// <summary>Fall des IST-Satzes zu AFacts.</summary>
    class function Situation(const AFacts: TDpccModeFacts): TDpccModeSituation; static;
    /// <summary>Name der Betriebsart wie auf der Seite dpcc (aktuelle Sprache bzw. ALanguage).</summary>
    class function ModeName(AMode: TDpccOperatingMode): string; overload; static;
    class function ModeName(AMode: TDpccOperatingMode; ALanguage: TDpccLanguage): string; overload; static;
    /// <summary>Produktname zur Version: "Delphi 12" (23), "Delphi 13" (37), sonst "Delphi".</summary>
    class function DelphiName(const AVersion: string): string; static;
    /// <summary>Genau ein Satz: was gewählt ist, wer gerade antwortet und, falls abweichend, ab wann die Wahl gilt
    /// (aktuelle Sprache bzw. ALanguage).</summary>
    class function Sentence(const AFacts: TDpccModeFacts): string; overload; static;
    class function Sentence(const AFacts: TDpccModeFacts; ALanguage: TDpccLanguage): string; overload; static;
    /// <summary>Hinweiszeile zum Wechsel: nur wenn er aussteht (Delphi 12), sonst ''. „Betriebsart X gilt nach dem
    /// Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Y.“ (aktuelle Sprache bzw.
    /// ALanguage).</summary>
    class function SwitchHint(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): string; overload;
      static;
    class function SwitchHint(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string;
      ALanguage: TDpccLanguage): string; overload; static;
    /// <summary>Zeile nach einer geänderten Wahl der Betriebsart (OK im Optionsdialog, Wahl im Code-Insight-Dialog
    /// der IDE): APrevious = Wahl davor, AChosen = Wahl jetzt. Nur wo ein Wechsel erst nach dem Neustart gilt
    /// (Delphi 12) und nur bei geänderter Wahl, sonst ''. Steht der Wechsel aus: SwitchHint. Ist wieder die
    /// Betriebsart vom Start gewählt: „Betriebsart X gewählt: Das ist die Betriebsart, in der dpcc seit dem Start von
    /// Delphi 12 arbeitet; es steht kein Wechsel mehr aus.“ (aktuelle Sprache bzw. ALanguage).</summary>
    class function ChoiceHint(APrevious, AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): string;
      overload; static;
    class function ChoiceHint(APrevious, AChosen, AStartMode: TDpccOperatingMode; const AVersion: string;
      ALanguage: TDpccLanguage): string; overload; static;
    /// <summary>Betriebsart, nach der die Umleitung (Hook auf den Start von DelphiLSP.exe) entscheidet: unter
    /// Delphi 12 immer AStartMode (Betriebsart beim Start der Sitzung), weder die gespeicherte (AStored) noch die der
    /// offenen Seite „dpcc“ (APageOpen, APageMode). Unter Delphi 13, neueren und unbekannten Versionen die der offenen
    /// Seite, ohne sie die gespeicherte.</summary>
    class function RedirectMode(AStored, AStartMode: TDpccOperatingMode; APageOpen: Boolean;
      APageMode: TDpccOperatingMode; const AVersion: string): TDpccOperatingMode; static;
    /// <summary>Zeile fürs Protokoll (nie übersetzt) mit allen Angaben und dem Fall.</summary>
    class function LogLine(const AFacts: TDpccModeFacts): string; static;
    /// <summary>Darf der eingebaute Sprachserver von dpcc starten? Nur in der wirksamen Betriebsart Plugin und nie,
    /// solange ein umgeleitet gestartetes dpcc.LspServer.exe lebt (nie beide gleichzeitig).</summary>
    class function BuiltInMayStart(AEffective: TDpccOperatingMode; ARedirectedAlive: Boolean): Boolean; static;
    /// <summary>Stand des eingebauten Sprachservers aus der Messung AReading: läuft, wenn seine Sitzung bereit ist
    /// (auch in einer Betriebsart, in der er nicht mehr starten dürfte); startet gerade; gesperrt, wenn er nicht
    /// starten darf (BuiltInMayStart) oder der Start zurückgehalten ist; sonst noch nicht angefragt.</summary>
    class function BuiltInState(AEffective: TDpccOperatingMode; ARedirectedAlive: Boolean;
      const AReading: TDpccBuiltInReading): TDpccBuiltInServerState; static;
    /// <summary>Zeile fürs Protokoll (nie übersetzt), warum der eingebaute Sprachserver nicht startet, und wer an
    /// seiner Stelle antwortet; '' wenn er starten darf. Nennt die wirksame Betriebsart, nicht die nur gewählte.
    /// </summary>
    class function BuiltInBlockLine(const AFacts: TDpccModeFacts): string; static;
    /// <summary>Frühstart: Wird der Start des eingebauten Sprachservers jetzt angestoßen? Reihenfolge der Prüfung:
    /// Manager, Betriebsart, angezeigte Datei, umgeleiteter Prozess, läuft, startet, zurückgehalten.</summary>
    class function EarlyStart(const AFacts: TDpccEarlyStartFacts): TDpccEarlyStartVerdict; static;
    /// <summary>Kurzer Text zum Urteil fürs Protokoll (nie übersetzt).</summary>
    class function EarlyStartText(AVerdict: TDpccEarlyStartVerdict): string; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt), wenn der Frühstart angestoßen wird: nennt nur die Endung der
    /// angezeigten Datei (AFileName darf ein Pfad sein, er erscheint nicht).</summary>
    class function EarlyStartLine(const AFileName: string): string; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt) zum Ausgang eines Frühstarts: AAt = Uhrzeit des Anstoßes
    /// (hh:nn:ss), AElapsedMs = Zeit vom Anstoß bis der Server bereit war bzw. der Start endete.</summary>
    class function EarlyStartDoneLine(AAdopted: Boolean; const AAt: string; AElapsedMs: UInt64): string; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt): Der um AAt angestoßene Frühstart wurde abgebrochen (Betriebsart
    /// gewechselt, dpcc abgeschaltet), bevor der Server bereit war.</summary>
    class function EarlyStartCancelledLine(const AAt: string): string; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt), warum der Frühstart nicht angestoßen wird; '' für Start, Running
    /// und Starting (dort gibt es nichts zu melden).</summary>
    class function EarlyStartSkipLine(AVerdict: TDpccEarlyStartVerdict): string; static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Editor.CodeInsightKeys;

type
  /// <summary>Texte der Unit in beiden Sprachen.</summary>
  TModeStateText = (ModeOff, ModePlugin, ModeServer, WhoNobody, WhoBuiltIn, WhoBuiltInBesideLsp, WhoDelphiLsp,
    WhoLspServer, WhoLspServerPid, SentenceMatches, SentenceRestart, SentenceProjectGroup, SentenceFirstProject,
    SentenceFirstRequest, SentenceBuiltInStarting, SentenceBuiltInBlocked, SentenceBuiltInLeft, SentenceExeMissing,
    SentenceRedirectMissing, SentenceEnded, SentenceEndedAgain, HintRestart, HintNoSwitch);

const
  cTexts: array[TDpccLanguage, TModeStateText] of string = (
    ('Aus',
     'Plugin',
     'Server',
     'niemand',
     'der eingebaute Sprachserver von dpcc',
     'der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero)',
     'DelphiLSP von Embarcadero',
     'dpcc.LspServer.exe',
     'dpcc.LspServer.exe (PID %d)',
     '%s gewählt; es antwortet %s.',
     '%s gewählt; es antwortet noch %s, die Wahl gilt nach dem Neustart von %s.',
     '%s gewählt; es antwortet noch %s, bis die Projektgruppe neu geöffnet wird.',
     '%s gewählt; es antwortet noch %s, %s startet mit dem ersten Projekt.',
     '%s gewählt; es antwortet noch %s, der eingebaute Sprachserver von dpcc startet, sobald eine Quelltextdatei ' +
       'im Editor angezeigt wird.',
     '%s gewählt; es antwortet noch %s, der eingebaute Sprachserver von dpcc startet gerade.',
     '%s gewählt; es antwortet %s, weil der eingebaute Sprachserver von dpcc gesperrt ist.',
     '%s gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc ihn beendet.',
     '%s gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.',
     '%s gewählt; die Umleitung von dpcc ist nicht eingebaut, deshalb antwortet DelphiLSP von Embarcadero.',
     '%s gewählt; es antwortet niemand mehr, weil %s beendet ist; %s startet, wenn die Projektgruppe neu geöffnet ' +
       'wird.',
     '%s gewählt; es antwortet niemand mehr, weil %s beendet ist; er startet wieder, wenn die Projektgruppe neu ' +
       'geöffnet wird.',
     'Betriebsart %s gilt nach dem Neustart von %s; bis dahin arbeitet dpcc weiter in der Betriebsart %s.',
     'Betriebsart %s gewählt: Das ist die Betriebsart, in der dpcc seit dem Start von %s arbeitet; es steht kein ' +
       'Wechsel mehr aus.'),
    ('Off',
     'Plugin',
     'Server',
     'nobody',
     'the built-in language server of dpcc',
     'the built-in language server of dpcc (alongside DelphiLSP from Embarcadero)',
     'DelphiLSP from Embarcadero',
     'dpcc.LspServer.exe',
     'dpcc.LspServer.exe (PID %d)',
     '%s selected; %s answers.',
     '%s selected; for now %s answers, the choice takes effect after restarting %s.',
     '%s selected; for now %s answers, until the project group is reopened.',
     '%s selected; for now %s answers, %s starts with the first project.',
     '%s selected; for now %s answers, the built-in language server of dpcc starts as soon as a source file is ' +
       'shown in the editor.',
     '%s selected; for now %s answers, the built-in language server of dpcc is starting.',
     '%s selected; %s answers because the built-in language server of dpcc is blocked.',
     '%s selected; for now the built-in language server of dpcc answers, until dpcc stops it.',
     '%s selected; dpcc.LspServer.exe was not found, so DelphiLSP from Embarcadero answers.',
     '%s selected; the dpcc redirection is not installed, so DelphiLSP from Embarcadero answers.',
     '%s selected; nobody answers any more because %s has ended; %s starts when the project group is reopened.',
     '%s selected; nobody answers any more because %s has ended; it starts again when the project group is ' +
       'reopened.',
     'Mode %s takes effect after restarting %s; until then dpcc keeps working in mode %s.',
     'Mode %s selected: this is the mode dpcc has been working in since %s started; no switch is pending any ' +
       'more.'));

  cModeTexts: array[TDpccOperatingMode] of TModeStateText = (TModeStateText.ModeOff, TModeStateText.ModePlugin,
    TModeStateText.ModeServer);

  /// <summary>Namen fürs Protokoll (nie übersetzt).</summary>
  cSituationNames: array[TDpccModeSituation] of string = ('passt', 'Neustart', 'Projektgruppe', 'erstes Projekt',
    'wartet auf Datei', 'startet', 'gesperrt', 'eingebauter Server noch da', 'EXE fehlt', 'Umleitung fehlt', 'beendet');
  cBuiltInNames: array[TDpccBuiltInServerState] of string = ('nicht angefragt', 'startet', 'läuft', 'gesperrt');

function Txt(ALanguage: TDpccLanguage; AId: TModeStateText): string;
begin
  Result := cTexts[ALanguage, AId];
end;

/// <summary>Name der antwortenden Stelle; dpcc.LspServer.exe mit APid, wenn bekannt.</summary>
function WhoText(ALanguage: TDpccLanguage; AWho: TDpccModeResponder; APid: Integer): string;
begin
  case AWho of
    TDpccModeResponder.BuiltIn:
      Result := Txt(ALanguage, TModeStateText.WhoBuiltIn);
    TDpccModeResponder.BuiltInBesideLsp:
      Result := Txt(ALanguage, TModeStateText.WhoBuiltInBesideLsp);
    TDpccModeResponder.DelphiLsp:
      Result := Txt(ALanguage, TModeStateText.WhoDelphiLsp);
    TDpccModeResponder.LspServer:
      if APid > 0 then
      begin
        Result := Format(Txt(ALanguage, TModeStateText.WhoLspServerPid), [APid]);
      end
      else
      begin
        Result := Txt(ALanguage, TModeStateText.WhoLspServer);
      end;
  else
    Result := Txt(ALanguage, TModeStateText.WhoNobody);
  end;
end;

/// <summary>Wer in der Betriebsart AMode antworten soll, sobald alles läuft (ohne Prozessnummer).</summary>
function ExpectedOf(AMode: TDpccOperatingMode): TDpccModeResponder;
begin
  case AMode of
    TDpccOperatingMode.Plugin:
      Result := TDpccModeResponder.BuiltIn;
    TDpccOperatingMode.Server:
      Result := TDpccModeResponder.LspServer;
  else
    Result := TDpccModeResponder.DelphiLsp;
  end;
end;

/// <summary>Noch kein Sprachserver der IDE in dieser Sitzung gestartet (soweit bekannt): Es wurde nichts umgeleitet
/// und kein originales DelphiLSP gesehen.</summary>
function NothingStarted(const AFacts: TDpccModeFacts): Boolean;
begin
  Result := (AFacts.RedirectCount = 0) and not AFacts.RedirectedAlive and not AFacts.OriginalStarted and
    not AFacts.OriginalAlive;
end;

/// <summary>Der zuletzt gestartete, jetzt beendete Sprachserver der IDE: nach einer Umleitung dpcc.LspServer.exe,
/// sonst DelphiLSP.</summary>
function EndedOf(const AFacts: TDpccModeFacts): TDpccModeResponder;
begin
  if AFacts.RedirectCount > 0 then
  begin
    Result := TDpccModeResponder.LspServer;
  end
  else
  begin
    Result := TDpccModeResponder.DelphiLsp;
  end;
end;

{ TDpccModeFacts }

class function TDpccModeFacts.ForSession(AChosen, AStartMode: TDpccOperatingMode;
  const AVersion: string): TDpccModeFacts;
begin
  Result := Default(TDpccModeFacts);
  Result.Chosen := AChosen;
  Result.Version := AVersion;
  Result.Effective := TDpccModeState.EffectiveMode(AChosen, AStartMode, AVersion);
end;

{ TDpccBuiltInReading }

class function TDpccBuiltInReading.From(ALifecycle: TDpccSessionLifecycle; ASessionAlive, ACrashHeld: Boolean;
  ANow: UInt64): TDpccBuiltInReading;
begin
  Result := Default(TDpccBuiltInReading);
  if ALifecycle = nil then
  begin
    Result.Held := True;
    Exit;
  end;
  // Bereit ohne lebenden Prozess: Der Server endete von selbst; die nächste Anfrage startet ihn wieder.
  Result.Running := (ALifecycle.Phase = TDpccSessionPhase.Ready) and ASessionAlive;
  Result.Starting := (ALifecycle.Phase = TDpccSessionPhase.Starting) or ALifecycle.Rebuilding;
  Result.Held := ACrashHeld or ALifecycle.Blocked(ANow) or ALifecycle.Closed;
end;

{ TDpccModeReading }

function TDpccModeReading.Facts: TDpccModeFacts;
begin
  Result := TDpccModeFacts.ForSession(Chosen, StartMode, Version);
  Result.HookInstalled := HookInstalled;
  Result.RedirectCount := RedirectCount;
  Result.RedirectedPid := ServerPid;
  // Ohne Prozessnummer gibt es keinen Prozess, nach dem zu fragen wäre.
  Result.RedirectedAlive := (ServerPid <> 0) and ServerRunning;
  Result.OriginalPid := OriginalPid;
  Result.OriginalStarted := OriginalPid <> 0;
  Result.OriginalAlive := (OriginalPid <> 0) and OriginalRunning;
  Result.ServerExeFound := ServerExeFound;
  Result.BuiltIn := TDpccModeState.BuiltInState(Result.Effective, Result.RedirectedAlive, BuiltIn);
end;

{ TDpccModeAnnouncer }

class function TDpccModeAnnouncer.Settled(const AFacts: TDpccModeFacts): Boolean;
begin
  Result := TDpccModeState.Situation(AFacts) <> TDpccModeSituation.BuiltInStarting;
end;

function TDpccModeAnnouncer.Update(const AFacts: TDpccModeFacts): TDpccModeAnnouncement;
begin
  Result := Update(AFacts, TDpccTextLanguage.Current);
end;

function TDpccModeAnnouncer.Update(const AFacts: TDpccModeFacts; ALanguage: TDpccLanguage): TDpccModeAnnouncement;
var
  mLine, mKey: string;
begin
  Result := Default(TDpccModeAnnouncement);
  mLine := TDpccModeState.LogLine(AFacts);
  if mLine <> FLogged then
  begin
    FLogged := mLine;
    Result.LogLine := mLine;
  end;
  if not Settled(AFacts) then
  begin
    Exit;
  end;
  // Der deutsche Satz als Schlüssel: Eine andere Sprache der Oberfläche ist keine Änderung des Stands.
  mKey := TDpccModeState.Sentence(AFacts, TDpccLanguage.German);
  if mKey = FShown then
  begin
    Exit;
  end;
  FShown := mKey;
  Result.Sentence := TDpccModeState.Sentence(AFacts, ALanguage);
end;

procedure TDpccModeAnnouncer.Reset;
begin
  FShown := '';
  FLogged := '';
end;

{ TDpccModeState }

class function TDpccModeState.MajorVersion(const AVersion: string): Integer;
var
  mText: string;
  mSpace: Integer;
begin
  // Mit eigenem Registry-Profil steht das Profil davor ("dpccSwitchTest 23.0", TDpccIdeSettings.IdeScope).
  mText := Trim(AVersion);
  mSpace := LastDelimiter(' ', mText);
  if mSpace > 0 then
  begin
    mText := Copy(mText, mSpace + 1, MaxInt);
  end;
  Result := TDpccCodeInsightKeys.MajorVersion(mText);
end;

class function TDpccModeState.SwitchNeedsRestart(const AVersion: string): Boolean;
begin
  Result := MajorVersion(AVersion) = cRestartVersion;
end;

class function TDpccModeState.EffectiveMode(AChosen, AStartMode: TDpccOperatingMode;
  const AVersion: string): TDpccOperatingMode;
begin
  // Delphi 12: Optionen und Sprachserver gehören bis zum Neustart zur Betriebsart vom Start.
  if SwitchNeedsRestart(AVersion) then
  begin
    Result := AStartMode;
  end
  else
  begin
    Result := AChosen;
  end;
end;

class function TDpccModeState.SwitchPending(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): Boolean;
begin
  Result := EffectiveMode(AChosen, AStartMode, AVersion) <> AChosen;
end;

class function TDpccModeState.Responder(const AFacts: TDpccModeFacts): TDpccModeResponder;
begin
  if AFacts.RedirectedAlive then
  begin
    Result := TDpccModeResponder.LspServer;
  end
  else if AFacts.BuiltIn = TDpccBuiltInServerState.Running then
  begin
    if AFacts.OriginalAlive then
    begin
      Result := TDpccModeResponder.BuiltInBesideLsp;
    end
    else
    begin
      Result := TDpccModeResponder.BuiltIn;
    end;
  end
  else if AFacts.OriginalAlive then
  begin
    Result := TDpccModeResponder.DelphiLsp;
  end
  else
  begin
    Result := TDpccModeResponder.Nobody;
  end;
end;

class function TDpccModeState.Situation(const AFacts: TDpccModeFacts): TDpccModeSituation;
var
  mWho: TDpccModeResponder;
begin
  mWho := Responder(AFacts);
  // Delphi 12: Die Wahl gilt erst nach dem Neustart; bis dahin zählt nur, wer jetzt antwortet.
  if AFacts.Chosen <> AFacts.Effective then
  begin
    Exit(TDpccModeSituation.RestartPending);
  end;
  case AFacts.Effective of
    TDpccOperatingMode.Server:
      if mWho = TDpccModeResponder.LspServer then
      begin
        Result := TDpccModeSituation.Matches;
      end
      else if AFacts.BuiltIn in [TDpccBuiltInServerState.Running, TDpccBuiltInServerState.Starting] then
      begin
        Result := TDpccModeSituation.BuiltInLeft;
      end
      else if not AFacts.HookInstalled then
      begin
        Result := TDpccModeSituation.RedirectMissing;
      end
      else if not AFacts.ServerExeFound then
      begin
        Result := TDpccModeSituation.ServerExeMissing;
      end
      else if mWho = TDpccModeResponder.DelphiLsp then
      begin
        Result := TDpccModeSituation.ProjectGroup;
      end
      else if NothingStarted(AFacts) then
      begin
        Result := TDpccModeSituation.FirstProject;
      end
      else
      begin
        Result := TDpccModeSituation.Ended;
      end;
    TDpccOperatingMode.Plugin:
      if mWho = TDpccModeResponder.LspServer then
      begin
        // Wechsel Server → Plugin ohne Neustart: Der eingebaute Server wartet, bis die IDE ihren Server beendet.
        Result := TDpccModeSituation.ProjectGroup;
      end
      else if mWho in [TDpccModeResponder.BuiltIn, TDpccModeResponder.BuiltInBesideLsp] then
      begin
        Result := TDpccModeSituation.Matches;
      end
      else if AFacts.BuiltIn = TDpccBuiltInServerState.Starting then
      begin
        Result := TDpccModeSituation.BuiltInStarting;
      end
      else if AFacts.BuiltIn = TDpccBuiltInServerState.Blocked then
      begin
        Result := TDpccModeSituation.BuiltInBlocked;
      end
      else
      begin
        Result := TDpccModeSituation.FirstRequest;
      end;
  else
    // Aus: Ohne Hook ist über die Prozesse nichts bekannt; dann antwortet, wie immer in Aus, DelphiLSP.
    if mWho = TDpccModeResponder.LspServer then
    begin
      Result := TDpccModeSituation.ProjectGroup;
    end
    else if AFacts.BuiltIn in [TDpccBuiltInServerState.Running, TDpccBuiltInServerState.Starting] then
    begin
      Result := TDpccModeSituation.BuiltInLeft;
    end
    else if (mWho = TDpccModeResponder.DelphiLsp) or not AFacts.HookInstalled then
    begin
      Result := TDpccModeSituation.Matches;
    end
    else if NothingStarted(AFacts) then
    begin
      Result := TDpccModeSituation.FirstProject;
    end
    else
    begin
      Result := TDpccModeSituation.Ended;
    end;
  end;
end;

class function TDpccModeState.ModeName(AMode: TDpccOperatingMode): string;
begin
  Result := ModeName(AMode, TDpccTextLanguage.Current);
end;

class function TDpccModeState.ModeName(AMode: TDpccOperatingMode; ALanguage: TDpccLanguage): string;
begin
  Result := Txt(ALanguage, cModeTexts[AMode]);
end;

class function TDpccModeState.DelphiName(const AVersion: string): string;
begin
  case MajorVersion(AVersion) of
    23:
      Result := 'Delphi 12';
    37:
      Result := 'Delphi 13';
  else
    Result := 'Delphi';
  end;
end;

class function TDpccModeState.Sentence(const AFacts: TDpccModeFacts): string;
begin
  Result := Sentence(AFacts, TDpccTextLanguage.Current);
end;

class function TDpccModeState.Sentence(const AFacts: TDpccModeFacts; ALanguage: TDpccLanguage): string;
var
  mWho, mEnded, mExpected: TDpccModeResponder;
  mChosen, mWhoText: string;
begin
  mWho := Responder(AFacts);
  mChosen := ModeName(AFacts.Chosen, ALanguage);
  mWhoText := WhoText(ALanguage, mWho, AFacts.RedirectedPid);
  case Situation(AFacts) of
    TDpccModeSituation.Matches:
      begin
        // Aus ohne Hook: nicht beobachtet, aber in Aus antwortet immer DelphiLSP.
        if mWho = TDpccModeResponder.Nobody then
        begin
          mWhoText := WhoText(ALanguage, ExpectedOf(AFacts.Effective), AFacts.RedirectedPid);
        end;
        Result := Format(Txt(ALanguage, TModeStateText.SentenceMatches), [mChosen, mWhoText]);
      end;
    TDpccModeSituation.RestartPending:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceRestart), [mChosen, mWhoText,
        DelphiName(AFacts.Version)]);
    TDpccModeSituation.ProjectGroup:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceProjectGroup), [mChosen, mWhoText]);
    TDpccModeSituation.FirstProject:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceFirstProject), [mChosen, mWhoText,
        WhoText(ALanguage, ExpectedOf(AFacts.Effective), 0)]);
    TDpccModeSituation.FirstRequest:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceFirstRequest), [mChosen, mWhoText]);
    TDpccModeSituation.BuiltInStarting:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceBuiltInStarting), [mChosen, mWhoText]);
    TDpccModeSituation.BuiltInBlocked:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceBuiltInBlocked), [mChosen, mWhoText]);
    TDpccModeSituation.BuiltInLeft:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceBuiltInLeft), [mChosen]);
    TDpccModeSituation.ServerExeMissing:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceExeMissing), [mChosen]);
    TDpccModeSituation.RedirectMissing:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceRedirectMissing), [mChosen]);
  else
    begin
      // Beendet: Startet danach derselbe Server wieder, heißt es „er startet wieder“, sonst wird der nächste genannt.
      mEnded := EndedOf(AFacts);
      mExpected := ExpectedOf(AFacts.Effective);
      if mEnded = mExpected then
      begin
        Result := Format(Txt(ALanguage, TModeStateText.SentenceEndedAgain), [mChosen,
          WhoText(ALanguage, mEnded, AFacts.RedirectedPid)]);
      end
      else
      begin
        Result := Format(Txt(ALanguage, TModeStateText.SentenceEnded), [mChosen,
          WhoText(ALanguage, mEnded, AFacts.RedirectedPid), WhoText(ALanguage, mExpected, 0)]);
      end;
    end;
  end;
end;

class function TDpccModeState.SwitchHint(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): string;
begin
  Result := SwitchHint(AChosen, AStartMode, AVersion, TDpccTextLanguage.Current);
end;

class function TDpccModeState.SwitchHint(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string;
  ALanguage: TDpccLanguage): string;
begin
  Result := '';
  if SwitchPending(AChosen, AStartMode, AVersion) then
  begin
    Result := Format(Txt(ALanguage, TModeStateText.HintRestart), [ModeName(AChosen, ALanguage),
      DelphiName(AVersion), ModeName(EffectiveMode(AChosen, AStartMode, AVersion), ALanguage)]);
  end;
end;

class function TDpccModeState.ChoiceHint(APrevious, AChosen, AStartMode: TDpccOperatingMode;
  const AVersion: string): string;
begin
  Result := ChoiceHint(APrevious, AChosen, AStartMode, AVersion, TDpccTextLanguage.Current);
end;

class function TDpccModeState.ChoiceHint(APrevious, AChosen, AStartMode: TDpccOperatingMode; const AVersion: string;
  ALanguage: TDpccLanguage): string;
begin
  Result := '';
  // Delphi 13 wechselt sofort; ohne geänderte Wahl gibt es nichts zu sagen.
  if not SwitchNeedsRestart(AVersion) or (AChosen = APrevious) then
  begin
    Exit;
  end;
  if SwitchPending(AChosen, AStartMode, AVersion) then
  begin
    Result := SwitchHint(AChosen, AStartMode, AVersion, ALanguage);
  end
  else
  begin
    // Zurück auf die Betriebsart vom Start: Der zuvor angesagte Wechsel entfällt.
    Result := Format(Txt(ALanguage, TModeStateText.HintNoSwitch), [ModeName(AChosen, ALanguage),
      DelphiName(AVersion)]);
  end;
end;

class function TDpccModeState.RedirectMode(AStored, AStartMode: TDpccOperatingMode; APageOpen: Boolean;
  APageMode: TDpccOperatingMode; const AVersion: string): TDpccOperatingMode;
begin
  if SwitchNeedsRestart(AVersion) then
  begin
    // Delphi 12: Die Sitzung bleibt bis zum Neustart ganz in der Betriebsart vom Start.
    Result := AStartMode;
  end
  else if APageOpen then
  begin
    Result := APageMode;
  end
  else
  begin
    Result := AStored;
  end;
end;

class function TDpccModeState.LogLine(const AFacts: TDpccModeFacts): string;
const
  cHook: array[Boolean] of string = ('nicht eingebaut', 'eingebaut');
  cExe: array[Boolean] of string = ('nicht gefunden', 'gefunden');
var
  mServer, mOriginal: string;
begin
  if AFacts.RedirectedAlive then
  begin
    mServer := Format('läuft (PID %d)', [AFacts.RedirectedPid]);
  end
  else if AFacts.RedirectCount > 0 then
  begin
    mServer := Format('beendet (PID %d)', [AFacts.RedirectedPid]);
  end
  else
  begin
    mServer := 'nicht gestartet';
  end;
  if AFacts.OriginalAlive then
  begin
    mOriginal := Format('läuft (PID %d)', [AFacts.OriginalPid]);
  end
  else if AFacts.OriginalStarted then
  begin
    mOriginal := Format('beendet (PID %d)', [AFacts.OriginalPid]);
  end
  else
  begin
    mOriginal := 'nicht gestartet';
  end;
  Result := Format('Betriebsart in %s (%s): gewählt %s, wirksam %s; Umleitung %s, %d Umleitung(en), ' +
    'dpcc.LspServer.exe %s (%s); DelphiLSP %s; eingebauter Server %s; Fall %s', [DelphiName(AFacts.Version),
    Trim(AFacts.Version), TDpccOperatingModes.LogName(AFacts.Chosen), TDpccOperatingModes.LogName(AFacts.Effective),
    cHook[AFacts.HookInstalled], AFacts.RedirectCount, mServer, cExe[AFacts.ServerExeFound], mOriginal,
    cBuiltInNames[AFacts.BuiltIn], cSituationNames[Situation(AFacts)]]);
end;

class function TDpccModeState.BuiltInMayStart(AEffective: TDpccOperatingMode; ARedirectedAlive: Boolean): Boolean;
begin
  Result := (AEffective = TDpccOperatingMode.Plugin) and not ARedirectedAlive;
end;

class function TDpccModeState.BuiltInState(AEffective: TDpccOperatingMode; ARedirectedAlive: Boolean;
  const AReading: TDpccBuiltInReading): TDpccBuiltInServerState;
begin
  if AReading.Running then
  begin
    Result := TDpccBuiltInServerState.Running;
  end
  else if AReading.Starting then
  begin
    Result := TDpccBuiltInServerState.Starting;
  end
  else if AReading.Held or not BuiltInMayStart(AEffective, ARedirectedAlive) then
  begin
    Result := TDpccBuiltInServerState.Blocked;
  end
  else
  begin
    Result := TDpccBuiltInServerState.NotRequested;
  end;
end;

class function TDpccModeState.BuiltInBlockLine(const AFacts: TDpccModeFacts): string;
var
  mEffective: string;
begin
  Result := '';
  if BuiltInMayStart(AFacts.Effective, AFacts.RedirectedAlive) then
  begin
    Exit;
  end;
  mEffective := TDpccOperatingModes.LogName(AFacts.Effective);
  if AFacts.Effective = TDpccOperatingMode.Plugin then
  begin
    // Plugin gilt schon (Delphi 13 nach OK), aber der Server der IDE aus der Betriebsart davor lebt noch.
    Result := Format('Eingebauter Server wartet: Betriebsart %s, es antwortet noch dpcc.LspServer.exe (PID %d) an ' +
      'Stelle von DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)', [mEffective, AFacts.RedirectedPid]);
  end
  else if AFacts.RedirectedAlive then
  begin
    Result := Format('Eingebauter Server startet nicht: Betriebsart %s, es antwortet dpcc.LspServer.exe (PID %d) an ' +
      'Stelle von DelphiLSP', [mEffective, AFacts.RedirectedPid]);
  end
  else if AFacts.Effective = TDpccOperatingMode.Server then
  begin
    Result := Format('Eingebauter Server startet nicht: Betriebsart %s, dort antwortet dpcc.LspServer.exe an Stelle ' +
      'von DelphiLSP (Stand: %s)', [mEffective, cSituationNames[Situation(AFacts)]]);
  end
  else
  begin
    Result := Format('Eingebauter Server startet nicht: Betriebsart %s, dort antwortet DelphiLSP', [mEffective]);
  end;
  if AFacts.Chosen <> AFacts.Effective then
  begin
    Result := Result + Format('; gewählt ist %s, das gilt nach dem Neustart von %s',
      [TDpccOperatingModes.LogName(AFacts.Chosen), DelphiName(AFacts.Version)]);
  end;
end;

class function TDpccModeState.EarlyStart(const AFacts: TDpccEarlyStartFacts): TDpccEarlyStartVerdict;
begin
  if not AFacts.ManagerEnabled then
  begin
    Result := TDpccEarlyStartVerdict.ManagerOff;
  end
  else if AFacts.Effective <> TDpccOperatingMode.Plugin then
  begin
    Result := TDpccEarlyStartVerdict.NotPlugin;
  end
  else if not AFacts.FileHandled then
  begin
    // Nie beim Laden des Packages allein: erst, wenn eine Datei von dpcc angezeigt wird.
    Result := TDpccEarlyStartVerdict.NoFile;
  end
  else if not BuiltInMayStart(AFacts.Effective, AFacts.RedirectedAlive) then
  begin
    Result := TDpccEarlyStartVerdict.RedirectAlive;
  end
  else if AFacts.BuiltIn.Running then
  begin
    Result := TDpccEarlyStartVerdict.Running;
  end
  else if AFacts.BuiltIn.Starting then
  begin
    Result := TDpccEarlyStartVerdict.Starting;
  end
  else if AFacts.BuiltIn.Held then
  begin
    Result := TDpccEarlyStartVerdict.Held;
  end
  else
  begin
    Result := TDpccEarlyStartVerdict.Start;
  end;
end;

class function TDpccModeState.EarlyStartText(AVerdict: TDpccEarlyStartVerdict): string;
const
  cNames: array[TDpccEarlyStartVerdict] of string = ('anstoßen', 'Manager abgeschaltet', 'Betriebsart nicht Plugin',
    'keine Datei von dpcc angezeigt', 'dpcc.LspServer.exe läuft', 'läuft schon', 'startet schon', 'zurückgehalten');
begin
  Result := cNames[AVerdict];
end;

class function TDpccModeState.EarlyStartLine(const AFileName: string): string;
begin
  Result := Format('Frühstart: Start des eingebauten Servers angestoßen (Datei %s im Editor angezeigt, Betriebsart ' +
    'Plugin)', [LowerCase(ExtractFileExt(AFileName))]);
end;

class function TDpccModeState.EarlyStartDoneLine(AAdopted: Boolean; const AAt: string; AElapsedMs: UInt64): string;
begin
  if AAdopted then
  begin
    Result := Format('Frühstart: angestoßen um %s, eingebauter Server bereit nach %d ms', [AAt, Int64(AElapsedMs)]);
  end
  else
  begin
    Result := Format('Frühstart: angestoßen um %s, Start fehlgeschlagen oder verworfen nach %d ms', [AAt,
      Int64(AElapsedMs)]);
  end;
end;

class function TDpccModeState.EarlyStartCancelledLine(const AAt: string): string;
begin
  Result := Format('Frühstart: angestoßen um %s, Start abgebrochen, bevor der eingebaute Server bereit war', [AAt]);
end;

class function TDpccModeState.EarlyStartSkipLine(AVerdict: TDpccEarlyStartVerdict): string;
begin
  if AVerdict in [TDpccEarlyStartVerdict.Start, TDpccEarlyStartVerdict.Running, TDpccEarlyStartVerdict.Starting] then
  begin
    Result := '';
  end
  else
  begin
    Result := Format('Frühstart: nicht angestoßen (%s)', [EarlyStartText(AVerdict)]);
  end;
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Settings.ModeState', cTexts[TDpccLanguage.German],
    cTexts[TDpccLanguage.English]);

end.
