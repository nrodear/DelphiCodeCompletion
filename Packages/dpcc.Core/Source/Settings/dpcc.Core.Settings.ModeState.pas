unit dpcc.Core.Settings.ModeState;

// Stand der Betriebsart in der laufenden Sitzung (Auftrag MS; Schritt 1: die Regeln, Schritt 2: verdrahtet in
// dpcc.IDE.Foundation.Settings, EffectiveMode), ohne VCL, ohne Registry und ohne Prozesszugriff; alles kommt als
// gemessene Angabe herein (TDpccModeFacts).
//   - Wirksame Betriebsart (EffectiveMode): Delphi 12 (BDS 23.0) liest seine Code-Insight-Optionen nur beim Start.
//     Dort gilt deshalb (Entscheidung des Nutzers vom 03.12.2026) bis zum Neustart die Betriebsart, mit der die
//     Sitzung begann; OK im Optionsdialog speichert nur die Wahl. Delphi 13 (BDS 37.0), neuere und unbekannte
//     Versionen wechseln wie bisher sofort: wirksam ist die gewählte.
//   - IST-Satz (Sentence): genau ein Satz für die Optionsseite und den Meldungsreiter „dpcc“, gebildet aus dem, was
//     wirklich läuft (Sprachserver von dpcc, seine Prozessnummer, DelphiLSP der IDE), nie aus der Registry. Er nennt
//     immer, was gewählt ist, wer gerade antwortet und, wenn das abweicht, ab wann die Wahl gilt (Delphi 12: nach dem
//     Neustart) bzw. was als Nächstes startet. Der Fall dahinter ist einzeln abfragbar (Situation).
//   - Hinweiszeile zum Wechsel (SwitchHint): nur unter Delphi 12, wenn die gewählte Betriebsart erst nach dem Neustart
//     gilt („Betriebsart X gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Y.“).
//   - Zeile nach einer geänderten Wahl (ChoiceHint, Schritt 2): nach OK im Optionsdialog bzw. nach der Wahl im
//     Code-Insight-Dialog der IDE, nur unter Delphi 12 und nur, wenn sich die Wahl geändert hat. Steht der Wechsel
//     aus, ist es SwitchHint; ist wieder die Betriebsart vom Start gewählt, sagt sie, dass kein Wechsel mehr aussteht.
//   - RedirectMode: nur noch für den stillgelegten Hook auf den Start von DelphiLSP.exe (die Umleitung gibt es seit
//     dem 04.12.2026 nicht mehr; der Hook wird in keiner Betriebsart eingebaut).
// Seit dem 04.12.2026 arbeitet dpcc in den Betriebsarten Plugin UND Server (TDpccOperatingModes.Works) mit eigenen
// Fenstern; der Unterschied ist nur der Sprachserver: in Plugin der eingebaute, in Server der eigene Prozess
// dpcc.LspServer.exe, den das Plugin selbst startet (fehlt er, der eingebaute). „Sprachserver von dpcc“ meint hier
// immer den der Sitzung, welcher von beiden es auch ist (UsesProcess).
// Wer antwortet (Responder), in dieser Reihenfolge: der laufende Sprachserver von dpcc (eingebaut oder
// dpcc.LspServer.exe; lebt DelphiLSP der IDE daneben, wie unter Delphi 12, wird es genannt); das laufende DelphiLSP;
// sonst niemand. DelphiLSP misst die IDE-Schicht als Kindprozess der IDE; in der Betriebsart Aus ohne lebendes
// DelphiLSP sagt der Satz genau das. In der wirksamen Betriebsart Aus antwortet dpcc nie: Ein eingebauter
// Sprachserver, der dort noch bereitsteht (Delphi 13 lässt ihn nach dem Abschalten stehen, damit schnelles Umschalten
// nicht jedes Mal neu startet), zählt nicht; ein dpcc.LspServer.exe beendet dpcc beim Abschalten.
// Wechsel zwischen Plugin und Server (ServerSwap, SwapNeeded): Für die IDE ändert sich nichts, nur der Sprachserver
// wird getauscht, und zwar genau dann, wenn der laufende bzw. startende nicht der ist, den die wirksame Betriebsart
// verlangt (ohne dpcc.LspServer.exe verlangen beide den eingebauten, dann wird nichts neu gestartet).
// Texte in beiden Sprachen in der eigenen Tabelle (Muster aus dpcc.Core.Localization.Language); jede Textfunktion gibt
// es mit der Sprache als Parameter und ohne (aktuelle Sprache). Betriebsarten heißen wie auf der Seite dpcc (Aus,
// Plugin, Server bzw. Off, Plugin, Server). LogLine ist nie übersetzt.
// Der gemessene Satz in der IDE:
//   - Messung (TDpccModeReading): die Rohwerte, wie die IDE-Schicht sie ohne Wartezeit liest (Art und Prozessnummer
//     des zuletzt gestarteten Sprachservers, Lebenszeichen, Stand der Suche nach dpcc.LspServer.exe, DelphiLSP der
//     IDE, Stand der Sitzung, TDpccOwnServerReading); Facts macht daraus die Angaben für den Satz.
//   - Sprachserver von dpcc (ServerMayStart, OwnServerState, StartBlockLine): Er darf in jeder wirksamen Betriebsart
//     starten, in der dpcc arbeitet (Plugin, Server), nie in Aus.
//   - Ansage (TDpccModeAnnouncer): der Satz für den Meldungsreiter „dpcc“ nur, wenn er sich gegenüber dem zuletzt
//     gezeigten geändert hat (verglichen wird unabhängig von der Sprache), und nicht im Übergang „startet gerade“;
//     die Protokollzeile bei jeder Änderung der Angaben.
// Frühstart (EarlyStart): Der Sprachserver von dpcc startet nicht erst mit der ersten Anfrage, sondern sobald in einer
// wirksamen Betriebsart, in der dpcc arbeitet, eine Quelltextdatei, die dpcc bedient, im Editor angezeigt wird. Die
// Regel (EarlyStart) sagt nur, ob jetzt angestoßen wird; gestartet wird wie bisher im Hintergrund, ohne Warten. Nie
// beim Laden des Packages ohne angezeigte Datei, nie in der Betriebsart Aus, nicht während eines Starts und nicht,
// solange der Start zurückgehalten ist (Sperre nach Fehlstart, zweimal gleich abgestürzt, abgebaut). EarlyStartLine,
// EarlyStartDoneLine, EarlyStartCancelledLine und EarlyStartSkipLine sind die Zeilen fürs dpcc.log (nie übersetzt,
// ohne Pfade).

interface

uses
  dpcc.Core.Localization.Language,
  dpcc.Core.Lsp.SessionLifecycle,
  dpcc.Core.Settings.OperatingMode;

{$SCOPEDENUMS ON}

type
  /// <summary>Stand des Sprachservers von dpcc (eingebaut oder dpcc.LspServer.exe): noch nicht angefragt (startet,
  /// sobald eine Quelltextdatei im Editor angezeigt wird, spätestens mit der ersten Anfrage), startet gerade, läuft,
  /// gesperrt (darf nicht starten: Betriebsart Aus oder Start zurückgehalten).</summary>
  TDpccOwnServerState = (NotRequested, Starting, Running, Blocked);

  /// <summary>Wer gerade wirklich antwortet: niemand, der eingebaute Sprachserver von dpcc (allein oder mit DelphiLSP
  /// daneben), DelphiLSP von Embarcadero oder das von dpcc gestartete dpcc.LspServer.exe (allein oder mit DelphiLSP
  /// daneben).</summary>
  TDpccModeResponder = (Nobody, BuiltIn, BuiltInBesideLsp, DelphiLsp, LspServer, LspServerBesideLsp);

  /// <summary>Fall des IST-Satzes:
  /// Matches = es antwortet, wer zur gewählten Betriebsart gehört;
  /// RestartPending = gewählt ist eine andere als die wirksame (Delphi 12), gilt nach dem Neustart;
  /// FirstRequest = dpcc arbeitet, sein Sprachserver ist noch nicht angefragt (er startet, sobald eine Quelltextdatei
  /// im Editor angezeigt wird);
  /// ServerStarting = der Sprachserver von dpcc startet gerade;
  /// ServerBlocked = der Sprachserver von dpcc ist gesperrt (Start zurückgehalten);
  /// ServerLeft = nach einem Wechsel zwischen Plugin und Server läuft noch der jeweils andere Sprachserver von dpcc,
  /// bis dpcc ihn beendet;
  /// ServerExeMissing = Server, dpcc.LspServer.exe nicht gefunden: Es arbeitet der eingebaute Sprachserver;
  /// Ended = das von dpcc gestartete dpcc.LspServer.exe ist von selbst beendet; die nächste Anfrage startet es neu.
  /// </summary>
  TDpccModeSituation = (Matches, RestartPending, FirstRequest, ServerStarting, ServerBlocked, ServerLeft,
    ServerExeMissing, Ended);

  /// <summary>Gemessene Angaben einer Sitzung, aus denen der IST-Satz entsteht (Zustand der Prozesse und der Sitzung,
  /// nicht die Registry).</summary>
  TDpccModeFacts = record
    /// <summary>Gewählte (gespeicherte) Betriebsart.</summary>
    Chosen: TDpccOperatingMode;
    /// <summary>Wirksame Betriebsart der Sitzung (TDpccModeState.EffectiveMode).</summary>
    Effective: TDpccOperatingMode;
    /// <summary>Version der IDE ("23.0", "37.0"; auch mit Profil davor oder als Basisschlüssel).</summary>
    Version: string;
    /// <summary>dpcc.LspServer.exe wurde gefunden.</summary>
    ServerExeFound: Boolean;
    /// <summary>Der Sprachserver von dpcc ist der eigene Prozess dpcc.LspServer.exe (sonst der eingebaute): der
    /// laufende bzw. startende, sonst der, den der nächste Start nimmt (TDpccModeState.ProcessWanted).</summary>
    UsesProcess: Boolean;
    /// <summary>Prozessnummer des zuletzt von dpcc gestarteten dpcc.LspServer.exe; 0 = keines, auch nachdem dpcc es
    /// selbst beendet hat.</summary>
    ProcessPid: Integer;
    /// <summary>Der Prozess ProcessPid lebt.</summary>
    ProcessAlive: Boolean;
    /// <summary>DelphiLSP.exe der IDE lebt (Kindprozess der IDE).</summary>
    LspAlive: Boolean;
    /// <summary>Prozessnummer dieses DelphiLSP.exe; 0 = unbekannt (nur Protokoll).</summary>
    LspPid: Integer;
    /// <summary>Stand des Sprachservers von dpcc.</summary>
    Own: TDpccOwnServerState;
    /// <summary>Angaben für AChosen und AStartMode (Betriebsart beim Start der Sitzung) unter AVersion; Effective nach
    /// TDpccModeState.EffectiveMode, alle übrigen leer (nichts gemessen).</summary>
    class function ForSession(AChosen, AStartMode: TDpccOperatingMode; const AVersion: string): TDpccModeFacts;
      static;
  end;

  /// <summary>Gemessener Stand des Sprachservers von dpcc, wie die IDE-Schicht ihn aus dem Manager liest.</summary>
  TDpccOwnServerReading = record
    /// <summary>Ein Start läuft im Hintergrund (auch „Index neu aufbauen“, das danach neu startet).</summary>
    Starting: Boolean;
    /// <summary>Die Sitzung ist bereit und ihr Server lebt.</summary>
    Running: Boolean;
    /// <summary>Ein Start ist zurückgehalten: zweimal gleich abgestürzt, Sperrzeit nach einem Fehlschlag oder Manager
    /// abgebaut.</summary>
    Held: Boolean;
    /// <summary>Aus dem Zustand der Sitzung ALifecycle zur Zeit ANow (ms): ASessionAlive = Server der bereiten
    /// Sitzung lebt, ACrashHeld = nach zwei gleichen Abstürzen angehalten. Ohne ALifecycle (kein Manager) gilt der
    /// Start als zurückgehalten.</summary>
    class function From(ALifecycle: TDpccSessionLifecycle; ASessionAlive, ACrashHeld: Boolean;
      ANow: UInt64): TDpccOwnServerReading; static;
  end;

  /// <summary>Angaben beim Anzeigen einer Datei im Editor, aus denen die Regel für den Frühstart entscheidet.
  /// </summary>
  TDpccEarlyStartFacts = record
    /// <summary>Wirksame Betriebsart der Sitzung.</summary>
    Effective: TDpccOperatingMode;
    /// <summary>Der Manager ist angemeldet und von der IDE nicht abgeschaltet (weder SetEnabled(False) noch abgebaut).
    /// </summary>
    ManagerEnabled: Boolean;
    /// <summary>Im Editor wird eine Datei angezeigt, die dpcc bedient (Quelltext, Sicherung nicht ausgelöst).
    /// </summary>
    FileHandled: Boolean;
    /// <summary>Stand des Sprachservers von dpcc.</summary>
    Own: TDpccOwnServerReading;
  end;

  /// <summary>Urteil der Regel für den Frühstart:
  /// Start = jetzt anstoßen;
  /// ManagerOff = Manager abgeschaltet oder abgebaut;
  /// ModeOff = in der wirksamen Betriebsart arbeitet dpcc nicht (Aus);
  /// NoFile = keine Datei angezeigt, die dpcc bedient;
  /// Running = der Sprachserver von dpcc läuft schon;
  /// Starting = ein Start läuft schon;
  /// Held = der Start ist zurückgehalten (Sperre nach Fehlstart, nach Abstürzen angehalten, abgebaut).</summary>
  TDpccEarlyStartVerdict = (Start, ManagerOff, ModeOff, NoFile, Running, Starting, Held);

  /// <summary>Rohwerte einer Messung: welchen Sprachserver dpcc zuletzt gestartet hat, ob dessen Prozess lebt, ob
  /// DelphiLSP der IDE lebt und wie die Sitzung steht. Alles ohne Wartezeit lesbar; Facts bildet daraus die Angaben
  /// für den IST-Satz.</summary>
  TDpccModeReading = record
    /// <summary>Gewählte (gespeicherte) Betriebsart.</summary>
    Chosen: TDpccOperatingMode;
    /// <summary>Betriebsart, mit der die Sitzung begann.</summary>
    StartMode: TDpccOperatingMode;
    /// <summary>Version der IDE ("23.0", "37.0"; auch mit Profil davor).</summary>
    Version: string;
    /// <summary>dpcc.LspServer.exe wurde gefunden (zuletzt bekannter Stand der Suche).</summary>
    ServerExeFound: Boolean;
    /// <summary>Der zuletzt gestartete Sprachserver von dpcc ist dpcc.LspServer.exe (False: der eingebaute oder noch
    /// keiner).</summary>
    StartedProcess: Boolean;
    /// <summary>Prozessnummer des zuletzt von dpcc gestarteten dpcc.LspServer.exe; 0 ohne.</summary>
    ProcessPid: Integer;
    /// <summary>Der Prozess ProcessPid lebt.</summary>
    ProcessRunning: Boolean;
    /// <summary>Prozessnummer eines DelphiLSP.exe, das die IDE gestartet hat; 0 ohne.</summary>
    LspPid: Integer;
    /// <summary>Der Prozess LspPid lebt.</summary>
    LspRunning: Boolean;
    /// <summary>Stand des Sprachservers von dpcc.</summary>
    Own: TDpccOwnServerReading;
    /// <summary>Angaben für den IST-Satz: wirksame Betriebsart nach TDpccModeState.EffectiveMode, ein Lebenszeichen
    /// zählt nur mit Prozessnummer, der Sprachserver nach TDpccModeState.OwnServerState; UsesProcess nach dem
    /// laufenden bzw. startenden Server, sonst nach TDpccModeState.ProcessWanted.</summary>
    function Facts: TDpccModeFacts;
  end;

  /// <summary>Was nach einer Messung auszugeben ist; beide leer = nichts.</summary>
  TDpccModeAnnouncement = record
    /// <summary>Satz für den Meldungsreiter „dpcc“; '' = nichts zeigen.</summary>
    Sentence: string;
    /// <summary>Zeile fürs Protokoll (nie übersetzt); '' = nichts schreiben.</summary>
    LogLine: string;
  end;

  /// <summary>Sagt den IST-Satz nur an, wenn er sich geändert hat: Update bekommt jede Messung und nennt den Satz
  /// genau dann, wenn er feststeht (Settled) und sich vom zuletzt genannten unterscheidet; die Protokollzeile bei jeder
  /// Änderung der Angaben. Verglichen wird der deutsche Satz, damit ein Wechsel der Sprache der Oberfläche nichts
  /// wiederholt. Ohne Zeitgeber und ohne eigenen Zustand außer dem zuletzt Genannten.</summary>
  TDpccModeAnnouncer = record
  private
    FShown: string;
    FLogged: string;
  public
    /// <summary>Steht der Satz zu AFacts fest? Nicht im Übergang „der Sprachserver startet gerade“: Er endet von
    /// selbst in „antwortet“ oder im Stand davor.</summary>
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
    /// <summary>Wechsel der wirksamen Betriebsart von AFrom nach ATo, bei dem die IDE nichts merkt und nur der
    /// Sprachserver von dpcc getauscht wird: zwischen Plugin und Server. Die Sitzung wird dann beendet und mit dem
    /// anderen Server neu gestartet (unter Delphi 12 ändert sich die wirksame Betriebsart in einer Sitzung nie).
    /// </summary>
    class function ServerSwap(AFrom, ATo: TDpccOperatingMode): Boolean; static;
    /// <summary>Muss der laufende bzw. startende Sprachserver von dpcc getauscht werden? AStartedProcess = er ist
    /// dpcc.LspServer.exe (sonst der eingebaute). Ja, wenn dpcc in AEffective arbeitet und die Betriebsart den jeweils
    /// anderen verlangt (ProcessWanted). Ob überhaupt einer läuft oder startet, prüft der Aufrufer.</summary>
    class function SwapNeeded(AEffective: TDpccOperatingMode; AServerExeFound, AStartedProcess: Boolean): Boolean;
      static;
    /// <summary>Nimmt der nächste Start in der wirksamen Betriebsart AEffective den eigenen Prozess
    /// dpcc.LspServer.exe? Nur in Server und nur, wenn die EXE gefunden wurde; sonst den eingebauten Sprachserver.
    /// </summary>
    class function ProcessWanted(AEffective: TDpccOperatingMode; AServerExeFound: Boolean): Boolean; static;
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
    /// bzw. was als Nächstes startet (aktuelle Sprache bzw. ALanguage).</summary>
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
    /// <summary>Nur noch für den stillgelegten Hook auf den Start von DelphiLSP.exe (er wird in keiner Betriebsart
    /// mehr eingebaut): unter Delphi 12 AStartMode, sonst die Betriebsart der offenen Seite „dpcc“ (APageOpen,
    /// APageMode), ohne sie die gespeicherte (AStored).</summary>
    class function RedirectMode(AStored, AStartMode: TDpccOperatingMode; APageOpen: Boolean;
      APageMode: TDpccOperatingMode; const AVersion: string): TDpccOperatingMode; static;
    /// <summary>Zeile fürs Protokoll (nie übersetzt) mit allen Angaben und dem Fall.</summary>
    class function LogLine(const AFacts: TDpccModeFacts): string; static;
    /// <summary>Darf der Sprachserver von dpcc starten? In jeder wirksamen Betriebsart, in der dpcc arbeitet (Plugin,
    /// Server), nie in Aus.</summary>
    class function ServerMayStart(AEffective: TDpccOperatingMode): Boolean; static;
    /// <summary>Stand des Sprachservers von dpcc aus der Messung AReading: läuft, wenn seine Sitzung bereit ist (auch
    /// in einer Betriebsart, in der er nicht mehr starten dürfte); startet gerade; gesperrt, wenn er nicht starten
    /// darf (ServerMayStart) oder der Start zurückgehalten ist; sonst noch nicht angefragt.</summary>
    class function OwnServerState(AEffective: TDpccOperatingMode;
      const AReading: TDpccOwnServerReading): TDpccOwnServerState; static;
    /// <summary>Zeile fürs Protokoll (nie übersetzt), warum der Sprachserver von dpcc nicht startet; '' wenn er
    /// starten darf. Nennt die wirksame Betriebsart, nicht die nur gewählte.</summary>
    class function StartBlockLine(const AFacts: TDpccModeFacts): string; static;
    /// <summary>Frühstart: Wird der Start des Sprachservers von dpcc jetzt angestoßen? Reihenfolge der Prüfung:
    /// Manager, Betriebsart, angezeigte Datei, läuft, startet, zurückgehalten.</summary>
    class function EarlyStart(const AFacts: TDpccEarlyStartFacts): TDpccEarlyStartVerdict; static;
    /// <summary>Kurzer Text zum Urteil fürs Protokoll (nie übersetzt).</summary>
    class function EarlyStartText(AVerdict: TDpccEarlyStartVerdict): string; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt), wenn der Frühstart angestoßen wird: nennt nur die Endung der
    /// angezeigten Datei (AFileName darf ein Pfad sein, er erscheint nicht) und die wirksame Betriebsart.</summary>
    class function EarlyStartLine(const AFileName: string; AEffective: TDpccOperatingMode): string; static;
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
  TModeStateText = (ModeOff, ModePlugin, ModeServer, WhoNobody, WhoBuiltIn, WhoDelphiLsp, WhoLspServer,
    WhoLspServerPid, WhoLspServerPidBesideLsp, WhoBesideLsp, SentenceMatches, SentenceOffIdle, SentenceRestart,
    SentenceFirstRequest, SentenceStarting, SentenceBlocked, SentenceLeft, SentenceExeMissing,
    SentenceExeMissingWaiting, SentenceEnded, HintRestart, HintNoSwitch);

const
  cTexts: array[TDpccLanguage, TModeStateText] of string = (
    ('Aus',
     'Plugin',
     'Server',
     'niemand',
     'der eingebaute Sprachserver von dpcc',
     'DelphiLSP von Embarcadero',
     'dpcc.LspServer.exe',
     'dpcc.LspServer.exe (PID %d, gestartet von dpcc)',
     'dpcc.LspServer.exe (PID %d, gestartet von dpcc; daneben DelphiLSP von Embarcadero)',
     '%s (daneben DelphiLSP von Embarcadero)',
     '%s gewählt; es antwortet %s.',
     '%s gewählt; dpcc antwortet nicht, DelphiLSP von Embarcadero läuft gerade nicht.',
     '%s gewählt; es antwortet noch %s, die Wahl gilt nach dem Neustart von %s.',
     '%s gewählt; es antwortet noch %s, %s startet, sobald eine Quelltextdatei im Editor angezeigt wird.',
     '%s gewählt; es antwortet noch %s, %s startet gerade.',
     '%s gewählt; es antwortet %s, weil %s gesperrt ist.',
     '%s gewählt; es antwortet noch %s, bis dpcc diesen Sprachserver beendet.',
     '%s gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet %s.',
     '%s gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb startet der eingebaute Sprachserver von dpcc, ' +
       'sobald eine Quelltextdatei im Editor angezeigt wird.',
     '%s gewählt; dpcc.LspServer.exe (PID %d) ist beendet, dpcc startet es mit der nächsten Anfrage neu.',
     'Betriebsart %s gilt nach dem Neustart von %s; bis dahin arbeitet dpcc weiter in der Betriebsart %s.',
     'Betriebsart %s gewählt: Das ist die Betriebsart, in der dpcc seit dem Start von %s arbeitet; es steht kein ' +
       'Wechsel mehr aus.'),
    ('Off',
     'Plugin',
     'Server',
     'nobody',
     'the built-in language server of dpcc',
     'DelphiLSP from Embarcadero',
     'dpcc.LspServer.exe',
     'dpcc.LspServer.exe (PID %d, started by dpcc)',
     'dpcc.LspServer.exe (PID %d, started by dpcc; alongside DelphiLSP from Embarcadero)',
     '%s (alongside DelphiLSP from Embarcadero)',
     '%s selected; %s answers.',
     '%s selected; dpcc does not answer, DelphiLSP from Embarcadero is not running at the moment.',
     '%s selected; for now %s answers, the choice takes effect after restarting %s.',
     '%s selected; for now %s answers, %s starts as soon as a source file is shown in the editor.',
     '%s selected; for now %s answers, %s is starting.',
     '%s selected; %s answers because %s is blocked.',
     '%s selected; for now %s answers, until dpcc stops this language server.',
     '%s selected; dpcc.LspServer.exe was not found, so %s answers.',
     '%s selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc starts as soon as a ' +
       'source file is shown in the editor.',
     '%s selected; dpcc.LspServer.exe (PID %d) has ended, dpcc restarts it with the next request.',
     'Mode %s takes effect after restarting %s; until then dpcc keeps working in mode %s.',
     'Mode %s selected: this is the mode dpcc has been working in since %s started; no switch is pending any ' +
       'more.'));

  cModeTexts: array[TDpccOperatingMode] of TModeStateText = (TModeStateText.ModeOff, TModeStateText.ModePlugin,
    TModeStateText.ModeServer);

  /// <summary>Namen fürs Protokoll (nie übersetzt).</summary>
  cSituationNames: array[TDpccModeSituation] of string = ('passt', 'Neustart', 'wartet auf Datei', 'startet',
    'gesperrt', 'voriger Sprachserver noch da', 'EXE fehlt', 'beendet');
  cOwnNames: array[TDpccOwnServerState] of string = ('nicht angefragt', 'startet', 'läuft', 'gesperrt');
  cKindNames: array[Boolean] of string = ('eingebaut', 'dpcc.LspServer.exe');

function Txt(ALanguage: TDpccLanguage; AId: TModeStateText): string;
begin
  Result := cTexts[ALanguage, AId];
end;

/// <summary>Name des Sprachservers von dpcc: der eingebaute bzw. dpcc.LspServer.exe, mit APid, wenn bekannt.
/// </summary>
function OwnText(ALanguage: TDpccLanguage; AProcess: Boolean; APid: Integer): string;
begin
  if not AProcess then
  begin
    Result := Txt(ALanguage, TModeStateText.WhoBuiltIn);
  end
  else if APid > 0 then
  begin
    Result := Format(Txt(ALanguage, TModeStateText.WhoLspServerPid), [APid]);
  end
  else
  begin
    Result := Txt(ALanguage, TModeStateText.WhoLspServer);
  end;
end;

/// <summary>Name der antwortenden Stelle; dpcc.LspServer.exe mit APid, wenn bekannt.</summary>
function WhoText(ALanguage: TDpccLanguage; AWho: TDpccModeResponder; APid: Integer): string;
begin
  case AWho of
    TDpccModeResponder.BuiltIn:
      Result := OwnText(ALanguage, False, 0);
    TDpccModeResponder.BuiltInBesideLsp:
      Result := Format(Txt(ALanguage, TModeStateText.WhoBesideLsp), [OwnText(ALanguage, False, 0)]);
    TDpccModeResponder.DelphiLsp:
      Result := Txt(ALanguage, TModeStateText.WhoDelphiLsp);
    TDpccModeResponder.LspServer:
      Result := OwnText(ALanguage, True, APid);
    TDpccModeResponder.LspServerBesideLsp:
      if APid > 0 then
      begin
        // Eine Klammer statt zweier hintereinander.
        Result := Format(Txt(ALanguage, TModeStateText.WhoLspServerPidBesideLsp), [APid]);
      end
      else
      begin
        Result := Format(Txt(ALanguage, TModeStateText.WhoBesideLsp), [OwnText(ALanguage, True, 0)]);
      end;
  else
    Result := Txt(ALanguage, TModeStateText.WhoNobody);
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

{ TDpccOwnServerReading }

class function TDpccOwnServerReading.From(ALifecycle: TDpccSessionLifecycle; ASessionAlive, ACrashHeld: Boolean;
  ANow: UInt64): TDpccOwnServerReading;
begin
  Result := Default(TDpccOwnServerReading);
  if ALifecycle = nil then
  begin
    Result.Held := True;
    Exit;
  end;
  // Bereit ohne lebenden Server: Er endete von selbst; die nächste Anfrage startet ihn wieder.
  Result.Running := (ALifecycle.Phase = TDpccSessionPhase.Ready) and ASessionAlive;
  Result.Starting := (ALifecycle.Phase = TDpccSessionPhase.Starting) or ALifecycle.Rebuilding;
  Result.Held := ACrashHeld or ALifecycle.Blocked(ANow) or ALifecycle.Closed;
end;

{ TDpccModeReading }

function TDpccModeReading.Facts: TDpccModeFacts;
begin
  Result := TDpccModeFacts.ForSession(Chosen, StartMode, Version);
  Result.ServerExeFound := ServerExeFound;
  Result.ProcessPid := ProcessPid;
  // Ohne Prozessnummer gibt es keinen Prozess, nach dem zu fragen wäre.
  Result.ProcessAlive := (ProcessPid <> 0) and ProcessRunning;
  Result.LspPid := LspPid;
  Result.LspAlive := (LspPid <> 0) and LspRunning;
  Result.Own := TDpccModeState.OwnServerState(Result.Effective, Own);
  if Result.Own in [TDpccOwnServerState.Running, TDpccOwnServerState.Starting] then
  begin
    // Was läuft oder gerade startet, ist der zuletzt gestartete Server, auch nach einem Wechsel der Betriebsart.
    Result.UsesProcess := StartedProcess;
  end
  else
  begin
    Result.UsesProcess := TDpccModeState.ProcessWanted(Result.Effective, ServerExeFound);
  end;
end;

{ TDpccModeAnnouncer }

class function TDpccModeAnnouncer.Settled(const AFacts: TDpccModeFacts): Boolean;
begin
  Result := TDpccModeState.Situation(AFacts) <> TDpccModeSituation.ServerStarting;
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
  // Delphi 12: Die Optionen der IDE gehören bis zum Neustart zur Betriebsart vom Start.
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

class function TDpccModeState.ServerSwap(AFrom, ATo: TDpccOperatingMode): Boolean;
begin
  Result := (AFrom <> ATo) and TDpccOperatingModes.Works(AFrom) and TDpccOperatingModes.Works(ATo);
end;

class function TDpccModeState.SwapNeeded(AEffective: TDpccOperatingMode; AServerExeFound,
  AStartedProcess: Boolean): Boolean;
begin
  Result := TDpccOperatingModes.Works(AEffective) and
    (AStartedProcess <> ProcessWanted(AEffective, AServerExeFound));
end;

class function TDpccModeState.ProcessWanted(AEffective: TDpccOperatingMode; AServerExeFound: Boolean): Boolean;
begin
  Result := (AEffective = TDpccOperatingMode.Server) and AServerExeFound;
end;

class function TDpccModeState.Responder(const AFacts: TDpccModeFacts): TDpccModeResponder;
begin
  // In Aus antwortet dpcc nie, auch wenn sein Sprachserver noch bereitsteht.
  if (AFacts.Own = TDpccOwnServerState.Running) and TDpccOperatingModes.Works(AFacts.Effective) then
  begin
    if AFacts.UsesProcess then
    begin
      if AFacts.LspAlive then
      begin
        Result := TDpccModeResponder.LspServerBesideLsp;
      end
      else
      begin
        Result := TDpccModeResponder.LspServer;
      end;
    end
    else if AFacts.LspAlive then
    begin
      Result := TDpccModeResponder.BuiltInBesideLsp;
    end
    else
    begin
      Result := TDpccModeResponder.BuiltIn;
    end;
  end
  else if AFacts.LspAlive then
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
  mWanted, mMissing: Boolean;
begin
  // Delphi 12: Die Wahl gilt erst nach dem Neustart; bis dahin zählt nur, wer jetzt antwortet.
  if AFacts.Chosen <> AFacts.Effective then
  begin
    Exit(TDpccModeSituation.RestartPending);
  end;
  if not TDpccOperatingModes.Works(AFacts.Effective) then
  begin
    // Aus: dpcc antwortet nicht (Responder), was immer von seinem Sprachserver noch bereitsteht.
    Exit(TDpccModeSituation.Matches);
  end;
  mWanted := ProcessWanted(AFacts.Effective, AFacts.ServerExeFound);
  mMissing := (AFacts.Effective = TDpccOperatingMode.Server) and not AFacts.ServerExeFound;
  case AFacts.Own of
    TDpccOwnServerState.Running:
      if AFacts.UsesProcess <> mWanted then
      begin
        // Nach einem Wechsel zwischen Plugin und Server läuft noch der andere, bis dpcc ihn beendet.
        Result := TDpccModeSituation.ServerLeft;
      end
      else if mMissing then
      begin
        Result := TDpccModeSituation.ServerExeMissing;
      end
      else
      begin
        Result := TDpccModeSituation.Matches;
      end;
    TDpccOwnServerState.Starting:
      Result := TDpccModeSituation.ServerStarting;
    TDpccOwnServerState.Blocked:
      Result := TDpccModeSituation.ServerBlocked;
  else
    if mWanted and (AFacts.ProcessPid <> 0) and not AFacts.ProcessAlive then
    begin
      // Von selbst beendet (ein gewollter Stopp vergisst die Prozessnummer).
      Result := TDpccModeSituation.Ended;
    end
    else if mMissing then
    begin
      Result := TDpccModeSituation.ServerExeMissing;
    end
    else
    begin
      Result := TDpccModeSituation.FirstRequest;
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
  mWho: TDpccModeResponder;
  mChosen, mWhoText, mOwn: string;
begin
  mWho := Responder(AFacts);
  mChosen := ModeName(AFacts.Chosen, ALanguage);
  mWhoText := WhoText(ALanguage, mWho, AFacts.ProcessPid);
  // Der Sprachserver von dpcc, um den es geht, ohne Prozessnummer: Er läuft in diesen Fällen (noch) nicht.
  mOwn := OwnText(ALanguage, AFacts.UsesProcess, 0);
  case Situation(AFacts) of
    TDpccModeSituation.Matches:
      if (mWho = TDpccModeResponder.Nobody) and not TDpccOperatingModes.Works(AFacts.Effective) then
      begin
        // Aus und kein DelphiLSP gemessen (noch kein Projekt, oder die IDE nutzt einen anderen Anbieter).
        Result := Format(Txt(ALanguage, TModeStateText.SentenceOffIdle), [mChosen]);
      end
      else
      begin
        Result := Format(Txt(ALanguage, TModeStateText.SentenceMatches), [mChosen, mWhoText]);
      end;
    TDpccModeSituation.RestartPending:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceRestart), [mChosen, mWhoText,
        DelphiName(AFacts.Version)]);
    TDpccModeSituation.FirstRequest:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceFirstRequest), [mChosen, mWhoText, mOwn]);
    TDpccModeSituation.ServerStarting:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceStarting), [mChosen, mWhoText, mOwn]);
    TDpccModeSituation.ServerBlocked:
      Result := Format(Txt(ALanguage, TModeStateText.SentenceBlocked), [mChosen, mWhoText, mOwn]);
    TDpccModeSituation.ServerLeft:
      // Der noch laufende (oder noch startende) Sprachserver von dpcc, mit Prozessnummer, wenn er ein Prozess ist.
      Result := Format(Txt(ALanguage, TModeStateText.SentenceLeft), [mChosen,
        OwnText(ALanguage, AFacts.UsesProcess, AFacts.ProcessPid)]);
    TDpccModeSituation.ServerExeMissing:
      if AFacts.Own = TDpccOwnServerState.Running then
      begin
        Result := Format(Txt(ALanguage, TModeStateText.SentenceExeMissing), [mChosen, mWhoText]);
      end
      else
      begin
        Result := Format(Txt(ALanguage, TModeStateText.SentenceExeMissingWaiting), [mChosen]);
      end;
  else
    Result := Format(Txt(ALanguage, TModeStateText.SentenceEnded), [mChosen, AFacts.ProcessPid]);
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
  cExe: array[Boolean] of string = ('nicht gefunden', 'gefunden');
var
  mProcess, mLsp: string;
begin
  if AFacts.ProcessAlive then
  begin
    mProcess := Format('läuft (PID %d)', [AFacts.ProcessPid]);
  end
  else if AFacts.ProcessPid <> 0 then
  begin
    mProcess := Format('beendet (PID %d)', [AFacts.ProcessPid]);
  end
  else
  begin
    mProcess := 'nicht gestartet';
  end;
  if AFacts.LspAlive then
  begin
    mLsp := Format('läuft (PID %d)', [AFacts.LspPid]);
  end
  else
  begin
    mLsp := 'läuft nicht';
  end;
  Result := Format('Betriebsart in %s (%s): gewählt %s, wirksam %s; Sprachserver von dpcc %s (%s); ' +
    'dpcc.LspServer.exe %s (%s); DelphiLSP %s; Fall %s', [DelphiName(AFacts.Version), Trim(AFacts.Version),
    TDpccOperatingModes.LogName(AFacts.Chosen), TDpccOperatingModes.LogName(AFacts.Effective),
    cOwnNames[AFacts.Own], cKindNames[AFacts.UsesProcess], mProcess, cExe[AFacts.ServerExeFound], mLsp,
    cSituationNames[Situation(AFacts)]]);
end;

class function TDpccModeState.ServerMayStart(AEffective: TDpccOperatingMode): Boolean;
begin
  Result := TDpccOperatingModes.Works(AEffective);
end;

class function TDpccModeState.OwnServerState(AEffective: TDpccOperatingMode;
  const AReading: TDpccOwnServerReading): TDpccOwnServerState;
begin
  if AReading.Running then
  begin
    Result := TDpccOwnServerState.Running;
  end
  else if AReading.Starting then
  begin
    Result := TDpccOwnServerState.Starting;
  end
  else if AReading.Held or not ServerMayStart(AEffective) then
  begin
    Result := TDpccOwnServerState.Blocked;
  end
  else
  begin
    Result := TDpccOwnServerState.NotRequested;
  end;
end;

class function TDpccModeState.StartBlockLine(const AFacts: TDpccModeFacts): string;
begin
  Result := '';
  if ServerMayStart(AFacts.Effective) then
  begin
    Exit;
  end;
  Result := Format('Sprachserver von dpcc startet nicht: Betriebsart %s, dort antwortet DelphiLSP',
    [TDpccOperatingModes.LogName(AFacts.Effective)]);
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
  else if not ServerMayStart(AFacts.Effective) then
  begin
    Result := TDpccEarlyStartVerdict.ModeOff;
  end
  else if not AFacts.FileHandled then
  begin
    // Nie beim Laden des Packages allein: erst, wenn eine Datei von dpcc angezeigt wird.
    Result := TDpccEarlyStartVerdict.NoFile;
  end
  else if AFacts.Own.Running then
  begin
    Result := TDpccEarlyStartVerdict.Running;
  end
  else if AFacts.Own.Starting then
  begin
    Result := TDpccEarlyStartVerdict.Starting;
  end
  else if AFacts.Own.Held then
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
  cNames: array[TDpccEarlyStartVerdict] of string = ('anstoßen', 'Manager abgeschaltet', 'Betriebsart Aus',
    'keine Datei von dpcc angezeigt', 'läuft schon', 'startet schon', 'zurückgehalten');
begin
  Result := cNames[AVerdict];
end;

class function TDpccModeState.EarlyStartLine(const AFileName: string; AEffective: TDpccOperatingMode): string;
begin
  Result := Format('Frühstart: Start des Sprachservers angestoßen (Datei %s im Editor angezeigt, Betriebsart %s)',
    [LowerCase(ExtractFileExt(AFileName)), TDpccOperatingModes.LogName(AEffective)]);
end;

class function TDpccModeState.EarlyStartDoneLine(AAdopted: Boolean; const AAt: string; AElapsedMs: UInt64): string;
begin
  if AAdopted then
  begin
    Result := Format('Frühstart: angestoßen um %s, Sprachserver bereit nach %d ms', [AAt, Int64(AElapsedMs)]);
  end
  else
  begin
    Result := Format('Frühstart: angestoßen um %s, Start fehlgeschlagen oder verworfen nach %d ms', [AAt,
      Int64(AElapsedMs)]);
  end;
end;

class function TDpccModeState.EarlyStartCancelledLine(const AAt: string): string;
begin
  Result := Format('Frühstart: angestoßen um %s, Start abgebrochen, bevor der Sprachserver bereit war', [AAt]);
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
