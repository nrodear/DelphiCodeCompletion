unit dpcc.Core.Settings.IdeCheck;

// Betriebsart von dpcc in der IDE und die Code-Insight-Schalter dazu (Auftrag IDECHECK), ohne VCL und ohne Registry.
// Zwei Betriebsarten, die sich ausschließen:
//   - „IDE“: Ein anderer Code-Insight-Anbieter (Vorgabe DelphiLSP) bedient Delphi-Dateien. dpcc ist aus
//     (Hauptschalter), und dpcc dreht zurück, was es selbst an den Schaltern der IDE geändert hatte.
//   - „dpcc“: dpcc ist der Anbieter. Hauptschalter an; dpcc setzt die Schalter, die es braucht (Targets), an den
//     Orten, die die IDE dieser Version dafür liest (TDpccIdeCheck.DpccKeys, siehe unten), und in
//     InsightGlobalOptions.
// Wer entscheidet: beim Start von Delphi der Wert "Insight Manager" (TDpccIdeContextTrigger.Start); der Hauptschalter
// der Optionsseite mit OK (MasterOn stellt den Anbieter auf dpcc, MasterOff zurück auf den gemerkten bzw. DelphiLSP).
// Jede Änderung hält ein Merker fest (geschriebener Wert und Wert davor, TDpccIdeMarker unter
// HKCU\Software\dpcc\IdePlugin, je Version). Zurückgedreht wird nur, was noch so steht, wie dpcc es geschrieben hat;
// hat der Nutzer oder die IDE den Wert seither geändert, bleibt er, und nur der Merker entfällt.
// Versionsneutral für Delphi 12 (BDS 23.0) und Delphi 13 (BDS 37.0); Orte relativ zum Basisschlüssel der IDE
// (IOTAServices.GetBaseRegistryKey):
//   - Anbieter: Editor\Source Options\Borland.EditOptions.Pascal, Wert "Insight Manager"
//     (Borland.CodeInsight.LSP.Pascal = DelphiLSP, dpcc.CodeInsight = dpcc, die IDString des Managers);
//   - DelphiLSP: Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal, unter 12 und 13 gleich (Delphi 12
//     hatte auf dem Prüfrechner gar kein Borland.EditOptions.Pascal; den früheren Ersatz "Ort der Version"
//     Borland.EditOptions.Pascal unter 23.0 gibt es seit D12-PREP nicht mehr; das gilt nur für die Prüfung in der
//     Betriebsart IDE, nicht für DpccKeys);
//   - dpcc (DpccKeys, Aufträge D12KEY und HI1): unter Delphi 12 (BDS 23.0), Delphi 13 (BDS 37.0) und unbekannter
//       Version gleich. Welcher Ort mit dpcc als Anbieter gilt, ist nicht sicher belegt: Unter 37.0 schreibt die IDE
//       beide Schlüssel voll (je 42 Werte), und coreide/delphicoreide kennen beide Namen ("Borland.EditOptions." +
//       Option Set bzw. "Code Insight\Borland.EditOptions.Pascal"). Unter 23.0 war auf dem Prüfrechner nur der Ort
//       von DelphiLSP gefüllt; die Annahme aus D12KEY, Delphi 12 lese Help Insight nur dort, hat sich nicht
//       bestätigt (Help Insight blieb auch mit False dort an). Deshalb robust und ohne Sonderregel je Version: jeder
//       vorhandene der beiden Orte (Borland.EditOptions.Pascal, dann der Ort von DelphiLSP) wird gesetzt und
//       geprüft; ein fehlender wird nicht angelegt. Nur wenn keiner da ist, gilt der Ort von DelphiLSP, sonst bliebe
//       die Betriebsart dpcc ohne Wirkung. Unabhängig von der Registry verbirgt die IDE-Schicht das Fenster von Help
//       Insight zur Laufzeit (dpcc.Core.Editor.HelpInsightRule, dpcc.IDE.Hover.HelpInsightHide).
//     Merker an einem Ort unter Code Insight, der nicht (mehr) zu DpccKeys gehört, werden beim nächsten Plan an
//     ihrem eigenen Ort zurückgedreht (nur, was noch so steht, wie dpcc es schrieb) und entfallen (CleanedNames).
//     Seit HI1 gehört Borland.EditOptions.Pascal auch unter 23.0 dazu, sobald es den Schlüssel gibt: Die alten
//     Merker dafür (vor D12KEY) gelten dann wieder als eigene Merker der Betriebsart dpcc und werden nicht mehr
//     gegen das neue Schreiben aufgeräumt.
//   - InsightGlobalOptions: AutoInvokeCompletionOnParameterInsight.
// Betriebsart Server (Mode IDE mit OperatingMode Server, Anbieter DelphiLSP): Ohne vier Code-Insight-Optionen fragt
// die IDE dpcc.LspServer.exe nicht (Liste nach „.“, Parameter-Hint, Kurzhinweis beim Verweilen). dpcc setzt sie am
// Ort von DelphiLSP auf True (TDpccIdeContext.ServerTargets: Auto Code Completions, Auto Invoke, Auto Code Parameters,
// Declaration Information), mit denselben Merkern wie in der Betriebsart dpcc, und dreht sie mit Aus zurück. Seit
// Schritt 3b ebenso Help Insight und ToolTip Watches (siehe unten, „Auftrag MS, Schritt 3b“). Sonst stellt Server
// nichts (Error Insight und ErrorInsightLevel bleiben unberührt). Beim Wechsel zwischen den Betriebsarten
// dpcc und Server bleibt ein Merker, dessen Wert beide brauchen, stehen (kein Hin und Her, kein Zwischenstand als Wert
// davor); was nur die Betriebsart dpcc stellt, geht beim Wechsel auf Server zurück wie bei Aus. Ein Merker behält
// immer den Wert vor dem ersten Eingriff von dpcc, auch über einen Wechsel der Betriebsart (Ensure).
// Ein fehlender Wert gilt mit der Vorgabe der IDE (an bzw. -1); fehlt der geprüfte Schlüssel ganz, ist das kein
// Fehler, sondern ein Hinweis „Schlüssel fehlt (IDE-Vorgabe)“. Evaluate prüft nur und liefert Befunde (für das
// Protokoll und die Optionsseite); TDpccIdeContext.Plan liefert die Schreibaktionen, die die IDE-Schicht
// (dpcc.IDE.Foundation.InsightSwitch) ausführt. Die IDE liest die Werte beim Start; ein Wechsel wirkt nach dem
// nächsten Start von Delphi.
// Seit CI-OPT (Plugin-Betrieb, Messung vom 28.11.2026: Delphi 13 liest für dpcc Borland.EditOptions.Pascal, Delphi 12
// keinen Satz der Registry) zwei Wege neben dem Plan, beide nur im Startweg:
//   - TDpccIdeStartValues: Startwerte der Schalter „Nach dem Punkt automatisch öffnen“ (Auto Code Completions und
//     Auto Invoke) und „Reservierte Wörter in der Liste zeigen“ (Show Reserved Words) einmal aus dem Satz von
//     DelphiLSP; steht ein Merker „IdeSet“, gilt der Wert des Nutzers davor. Danach liest dpcc sie nie wieder aus der
//     IDE.
//   - TDpccIdeContext.FeatureCopies: unter Delphi 13 in der Betriebsart Plugin Blockvervollständigung, Vorlagen und
//     Hinweise der Synchron-Bearbeitung aus dem Satz von DelphiLSP in Borland.EditOptions.Pascal, nur wo der Wert dort
//     fehlt, ohne Merker. Nicht im Plan: Der Plan läuft auch nach OK, nach dem Dialog und beim Beenden und dreht jedes
//     Schreiben über Merker zurück; diese Werte gehören danach dem Nutzer und haben keinen Rückweg.
// Plan, Targets, ServerTargets und Evaluate sind dafür unverändert (Betriebsarten Aus und Server wie bisher).
// CI-OPT A (Delphi 12, freigegeben am 28.11.2026): Der dpcc-Manager nennt unter Delphi 12 als Optionssatz den von
// DelphiLSP (GetOptionSetName = Borland.EditOptions.Borland.CodeInsight.LSP.Pascal); DpccKeys ist dort nur cLspKey.
// Plugin und Server teilen sich unter Delphi 12 damit einen Ort: Gemeinsame Ziele (Auto Code Completions, Auto Invoke,
// Auto Code Parameters) bleiben beim Wechsel stehen (Ensure, kein Zurück und wieder Vor), Declaration Information geht
// zwischen False (Plugin mit eigenem Tooltip) und True (Server), der Merker behält den Wert vor dem ersten Eingriff.
// Merker am alten Ort Borland.EditOptions.Pascal unter 23.0 räumt der nächste Plan auf (IsOrphan, CleanedNames).
// Merker gelten je Registry-Profil: Im Standardprofil (BDS) heißen sie wie bisher „IdeSet 23.0 …“, mit eigenem Profil
// (bds -r) „IdeSet <Profil> 23.0 …“ (TDpccCodeInsightKeys.ScopeText); ältere DWORD-Merker nur im Standardprofil.
// Delphi 12 (BDS 23.0, Entscheidung des Nutzers vom 03.12.2026; TDpccIdeCheck.PluginKeepsLsp): In der Betriebsart
// Plugin bleibt der Code-Insight-Manager der IDE DelphiLSP. Mit jedem anderen Manager läuft dort ein Parser der IDE,
// der abstürzt, und Delphi 12 stellt den Manager zur Laufzeit nur halb um. dpcc zeigt seine Fenster daneben und löst
// Liste und Parameter-Hint selbst aus (dpcc.IDE.Completion.Editor). Der Plan dafür:
//   - Start: Anbieter DelphiLSP (oder ohne Wert) mit gespeicherter Betriebsart Plugin bleibt Plugin; Anbieter dpcc
//     (Altbestand oder im Dialog der IDE gewählt) heißt Plugin, der Anbieter geht ausdrücklich zurück auf DelphiLSP
//     (ein Merker „Anbieter = dpcc“ entfällt, kein neuer), wirkt nach dem Neustart; ein fremder Anbieter heißt wie
//     bisher Aus. Server und Aus wie bisher.
//   - Ziele (Targets) am Ort von DelphiLSP: Auto Invoke und Auto Code Parameters = False (sonst öffnet DelphiLSP seine
//     eigene Liste bzw. Parameterhilfe), Auto Invoke Delay = -1, Help Insight, Declaration Information und ToolTip
//     Watches wie bisher, AutoInvokeCompletionOnParameterInsight = False; kein Anbieter-Ziel. Auto Code Completions
//     bleibt (Strg+Leertaste der IDE als zweiter Weg); Error Insight und ErrorInsightLevel fasst dpcc nie an.
//   Merker und Rückweg wie bei allen Zielen (Ensure, Restore); Plugin und Server teilen sich den Ort.
// Delphi 13 (37.0) und unbekannte Versionen: unverändert (dpcc ist in der Betriebsart Plugin der gewählte Manager).
// Auftrag MS, Schritt 3b (Entscheidung des Nutzers vom 03.12.2026, „mit Rückweg“): Help Insight und ToolTip Watches
// gehören in beiden Betriebsarten zum Plan. Server stellt sie am Ort von DelphiLSP auf True (ServerTargets; die IDE
// zeigt dort ihre eigenen Tooltips aus den Antworten von dpcc.LspServer.exe, und mit Help Insight = False ist auch ihr
// Befehl „Symbolbeschreibung“ gesperrt), Plugin wie bisher auf False (Targets, mit eigenem Tooltip), Aus stellt den
// Wert von vor dpcc wieder her. Derselbe Weg wie für alle Ziele (Ensure, Restore): Beim Wechsel Plugin ↔ Server
// bleibt der Merker stehen und behält den Wert vor dem ersten Eingriff.
// Altbestand (TDpccIdeDpccState.LegacyTooltipPending, einmalig je Version und Profil): Vor diesem Stand konnte Help
// Insight bzw. ToolTip Watches ohne Merker auf False stehen bleiben. dpcc hatte den Wert im Plugin-Betrieb gestellt;
// beim Wechsel auf Server drehte der Plan ihn zurück und löschte den Merker, die IDE schrieb danach ihren Stand aus
// dem Speicher bzw. dem Satz von dpcc wieder in die Registry (False), und Ensure legt für einen Wert, der schon passt,
// keinen Merker an (gesehen unter Delphi 12 am 28.11.2026, dpcc.log). Solange die Überführung aussteht, gilt deshalb
// in den Betriebsarten Plugin und Server für jeden der beiden Werte, der an einem Ort von dpcc (DpccKeys und der Ort
// von DelphiLSP) ohne Merker auf False steht, die Vorgabe der IDE (True) als Wert davor: Der Plan ergänzt den Merker
// „False, davor True“ und arbeitet damit wie sonst (Plugin lässt den Wert stehen, Server stellt ihn auf True, ein Ort,
// den die Betriebsart nicht braucht, geht zurück auf True). In der Betriebsart Aus geschieht nichts, die Überführung
// bleibt offen. Danach (TDpccIdeContextPlan.LegacyTooltipDone, die IDE-Schicht hält es mit „IdeAdopted <Version>
// TooltipMarkers“ fest; nach einer frischen Installation sofort) gilt ein Wert ohne Merker wieder als der des Nutzers.

interface

uses
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.OperatingMode;

{$SCOPEDENUMS ON}

type
  /// <summary>Gewählter Code-Insight-Anbieter für Delphi-Dateien.</summary>
  TDpccIdeProvider = (Unknown, DelphiLsp, Dpcc, Other);

  /// <summary>Ergebnis einer Prüfregel: passt, weicht ab oder nur ein Hinweis.</summary>
  TDpccIdeSeverity = (Ok, Deviation, Hint);

  /// <summary>Betriebsart: IDE = ein anderer Anbieter, dpcc aus; Dpcc = dpcc ist Anbieter und an.</summary>
  TDpccIdeMode = (Ide, Dpcc);

  /// <summary>Anlass: Start von Delphi (auch Abgleich nach OK ohne Wechsel des Hauptschalters), Betriebsart mit OK
  /// gewählt: Plugin (MasterOn), Aus (MasterOff) oder Server (ServerOn; wie MasterOff, der Anbieter wird aber in
  /// jedem Fall DelphiLSP, und dpcc setzt die Code-Insight-Optionen für den Server, TDpccIdeContext.ServerTargets).
  /// </summary>
  TDpccIdeContextTrigger = (Start, MasterOn, MasterOff, ServerOn);

  /// <summary>Art eines Werts für den Vergleich.</summary>
  TDpccIdeValueKind = (Flag, Number, Text);

  /// <summary>Ein gelesener Wert der IDE-Registry.</summary>
  TDpccIdeRegValue = record
    /// <summary>Schlüssel relativ zum Basisschlüssel, z. B. "Code Insight\Borland.EditOptions.Pascal".</summary>
    Key: string;
    Name: string;
    /// <summary>Text des Werts; bei REG_DWORD die Zahl dezimal.</summary>
    Value: string;
    IsDword: Boolean;
  end;

  /// <summary>Was dpcc an einem Wert der IDE geändert hat.</summary>
  TDpccIdeMarker = record
    Key: string;
    Name: string;
    /// <summary>Von dpcc geschriebener Wert.</summary>
    Written: string;
    /// <summary>Gab es den Wert vorher? Sonst löscht der Rückweg ihn.</summary>
    OriginalExists: Boolean;
    Original: string;
    /// <summary>Name des Merkers unter HKCU\Software\dpcc\IdePlugin.</summary>
    StoreName: string;
  end;

  /// <summary>Die dpcc-Einstellungen, von denen die Regeln abhängen.</summary>
  TDpccIdeDpccState = record
    /// <summary>Betriebsart Plugin (früher Hauptschalter an).</summary>
    Enabled: Boolean;
    /// <summary>Gespeicherte Betriebsart; zählt nur ohne Enabled (Server oder Aus).</summary>
    Mode: TDpccOperatingMode;
    HoverTooltip: Boolean;
    DebugHoverValues: Boolean;
    AutoMinChars: Integer;
    /// <summary>Altbestand (Schritt 3b): Die einmalige Überführung für Help Insight und ToolTip Watches steht für
    /// diese Version (und dieses Profil) noch aus. Dann gilt in den Betriebsarten Plugin und Server für einen der
    /// beiden Werte, der ohne Merker auf False steht, die Vorgabe der IDE (True) als Wert davor (siehe Kopf der Unit).
    /// Aus den Einstellungen: nicht TooltipMarkersAdopted; ohne Version (Tests) nie.</summary>
    LegacyTooltipPending: Boolean;
    class function From(const ASettings: TDpccPluginSettings): TDpccIdeDpccState; static;
    /// <summary>Geltende Betriebsart: Enabled = Plugin, sonst Server, wenn so gespeichert, sonst Aus.</summary>
    function OperatingMode: TDpccOperatingMode;
  end;

  /// <summary>Eingabe: Basisschlüssel, Anbieter, gelesene Werte (nur vorhandene), Schlüssel, Merker, dpcc-Stand.
  /// </summary>
  TDpccIdeCheckInput = record
    /// <summary>Basisschlüssel der IDE unter HKEY_CURRENT_USER, z. B. "Software\Embarcadero\BDS\37.0".</summary>
    BaseKey: string;
    /// <summary>Kennung des gewählten Anbieters ("Insight Manager"); '' = nicht ermittelt.</summary>
    ProviderId: string;
    Values: TArray<TDpccIdeRegValue>;
    /// <summary>Schlüssel, die es gibt (auch ohne einen der gelesenen Werte).</summary>
    Keys: TArray<string>;
    /// <summary>Merker dieser Version (und dieses Registry-Profils, TDpccCodeInsightKeys.ScopeText).</summary>
    Markers: TArray<TDpccIdeMarker>;
    Dpcc: TDpccIdeDpccState;
    /// <summary>Anbieter, mit dem die laufende IDE arbeitet (beim Start gelesen bzw. im Code-Insight-Dialog der IDE
    /// gewählt); '' = wie ProviderId. Weicht ProviderId davon ab (dpcc hat den Anbieter umgestellt), wartet der
    /// Wechsel auf den Neustart (StatusText).</summary>
    RunningProviderId: string;
    procedure Add(const AKey, AName, AValue: string; AIsDword: Boolean = False);
    /// <summary>Den Schlüssel AKey gibt es.</summary>
    procedure AddKey(const AKey: string);
    /// <summary>Wert setzen (als Zeichenkette) bzw. löschen; für Tests und um einen Plan nachzuvollziehen.</summary>
    procedure SetValue(const AKey, AName, AValue: string);
    procedure RemoveValue(const AKey, AName: string);
    function TryGet(const AKey, AName: string; out AValue: TDpccIdeRegValue): Boolean;
    function TryGetMarker(const AKey, AName: string; out AMarker: TDpccIdeMarker): Boolean;
    /// <summary>Gibt es AKey (AddKey) oder wurde darunter ein Wert gelesen?</summary>
    function HasKey(const AKey: string): Boolean;
  end;

  /// <summary>Befund einer Prüfregel.</summary>
  TDpccIdeFinding = record
    /// <summary>Anzeigename wie in den Optionen der IDE (aktuelle Sprache).</summary>
    Caption: string;
    Key: string;
    /// <summary>Wertname; '' bei einem Befund zum Schlüssel selbst.</summary>
    ValueName: string;
    Exists: Boolean;
    Actual: string;
    /// <summary>Geltender Wert: gelesen oder Vorgabe der IDE.</summary>
    Effective: string;
    /// <summary>Soll; '' bei einem Hinweis.</summary>
    Expected: string;
    Reason: string;
    Severity: TDpccIdeSeverity;
  end;

  TDpccIdeCheckResult = record
    BaseKey: string;
    ProviderId: string;
    Provider: TDpccIdeProvider;
    /// <summary>Betriebsart nach dem Hauptschalter (an = dpcc).</summary>
    Mode: TDpccIdeMode;
    /// <summary>Geprüfter Ort der Code-Insight-Schalter (relativ zum Basisschlüssel).</summary>
    ActiveKey: string;
    ActiveKeyMissing: Boolean;
    /// <summary>Alle geprüften Orte der Code-Insight-Schalter; mit Hauptschalter an DpccKeys (unter 23.0 und 37.0
    /// bis zu zwei), sonst nur ActiveKey.</summary>
    CheckedKeys: TArray<string>;
    Findings: TArray<TDpccIdeFinding>;
    function Count(ASeverity: TDpccIdeSeverity): Integer;
    /// <summary>Wertnamen der Abweichungen in der Reihenfolge der Befunde, ohne Doppel (derselbe Wert an zwei Orten
    /// zählt einmal).</summary>
    function DeviationNames: TArray<string>;
    /// <summary>Eine Zeile (aktuelle Sprache), z. B. „1 Abweichung: Auto Code Completions“.</summary>
    function Summary: string;
    /// <summary>Zeile fürs Protokoll (nie übersetzt), z. B. „IDE-Einstellungen: 1 Abweichung: Auto Code Completions;
    /// …“.</summary>
    function LogLine: string;
    /// <summary>Alle Befunde als Text (aktuelle Sprache): Ist → Soll und Grund.</summary>
    function Report: string;
  end;

  /// <summary>Ein Wert, den dpcc in der Betriebsart dpcc braucht.</summary>
  TDpccIdeTarget = record
    Key: string;
    Name: string;
    Value: string;
    Kind: TDpccIdeValueKind;
    Caption: string;
    Reason: string;
  end;

  /// <summary>Eine Schreibaktion in der Registry der IDE.</summary>
  TDpccIdeWrite = record
    Key: string;
    Name: string;
    /// <summary>True: Wert löschen; sonst Value als Zeichenkette (REG_SZ) schreiben, wie die IDE es tut.</summary>
    Delete: Boolean;
    Value: string;
  end;

  /// <summary>Ein Rückweg dieser Sitzung ohne Merker danach: dpcc hat Write geschrieben, wo vorher Replaced stand
  /// (bzw. kein Wert). Für die Reparatur beim Beenden (TDpccIdeContext.ExitRepairs).</summary>
  TDpccIdeUndo = record
    Write: TDpccIdeWrite;
    ReplacedExists: Boolean;
    Replaced: string;
  end;

  TDpccIdeContextPlan = record
    Trigger: TDpccIdeContextTrigger;
    Mode: TDpccIdeMode;
    ProviderBefore: string;
    ProviderAfter: string;
    /// <summary>Hauptschalter danach (Betriebsart Plugin).</summary>
    Enabled: Boolean;
    EnabledChanged: Boolean;
    /// <summary>Betriebsart danach (Aus, Plugin, Server) und ob sie sich gegenüber AInput.Dpcc ändert; mit
    /// Speichern schreibt die IDE-Schicht sie dann.</summary>
    OperatingMode: TDpccOperatingMode;
    OperatingModeChanged: Boolean;
    Writes: TArray<TDpccIdeWrite>;
    /// <summary>Zu schreibende Merker (StoreName und Inhalt).</summary>
    MarkerWrites: TArray<TDpccIdeMarker>;
    /// <summary>Zu löschende Merker (StoreName).</summary>
    MarkerDeletes: TArray<string>;
    /// <summary>Wertnamen, die dpcc gesetzt bzw. zurückgedreht hat, und solche, die seit dpcc fremd geändert sind
    /// (bleiben, nur der Merker entfällt).</summary>
    SetNames: TArray<string>;
    RestoredNames: TArray<string>;
    KeptNames: TArray<string>;
    /// <summary>Wertnamen, die dpcc an einem Ort unter Code Insight zurückgedreht hat, der nicht (mehr) zu DpccKeys
    /// gehört (alte Merker an einem Ort, den es nicht mehr gibt oder der kein Ort der Betriebsart dpcc ist).
    /// </summary>
    CleanedNames: TArray<string>;
    /// <summary>Der Anbieter wurde umgestellt: wirkt nach dem Neustart von Delphi.</summary>
    ProviderChanged: Boolean;
    /// <summary>Hinweis für das Meldungsfenster (aktuelle Sprache); '' ohne.</summary>
    Notice: string;
    /// <summary>Betriebsart Plugin ohne Managerwechsel (Delphi 12, TDpccIdeCheck.PluginKeepsLsp): Der Anbieter bleibt
    /// bzw. wird DelphiLSP, dpcc arbeitet daneben.</summary>
    KeepsLsp: Boolean;
    /// <summary>Altbestand (Schritt 3b): Die Überführung stand aus (AInput.Dpcc.LegacyTooltipPending), und der Plan
    /// gilt für die Betriebsart Plugin oder Server: Damit ist sie erledigt, auch wenn nichts zu überführen war. Die
    /// IDE-Schicht hält das nach dem Ausführen fest; ApplyTo nimmt LegacyTooltipPending zurück.</summary>
    LegacyTooltipDone: Boolean;
    /// <summary>Wertnamen, für die die Überführung einen Merker „False, davor True“ ergänzt hat (ohne Doppel).
    /// </summary>
    LegacyNames: TArray<string>;
    function HasChanges: Boolean;
    /// <summary>Zeile fürs Protokoll (nie übersetzt), z. B. „IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal →
    /// dpcc aus, …; zurückgedreht: Help Insight“.</summary>
    function LogLine: string;
    /// <summary>Schreibaktionen auf AInput anwenden (Werte, Anbieter, Merker, Hauptschalter), wie die IDE-Schicht sie
    /// ausführt.</summary>
    procedure ApplyTo(var AInput: TDpccIdeCheckInput);
  end;

  TDpccIdeCheck = class
  public const
    cSourceOptionsKey = 'Editor\Source Options\Borland.EditOptions.Pascal';
    cProviderValue = 'Insight Manager';
    cDelphiLspId = 'Borland.CodeInsight.LSP.Pascal';
    /// <summary>IDString des dpcc-Managers (cManagerId in dpcc.IDE.CodeInsight.Manager).</summary>
    cDpccId = 'dpcc.CodeInsight';
    cCodeInsightRoot = 'Code Insight';
    cEditOptionsPrefix = 'Borland.EditOptions.';
    cLspKey = 'Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal';
    /// <summary>Option Set, das GetOptionSetName des dpcc-Managers nennt; unter Delphi 12 und 13 einer der Orte von
    /// DpccKeys, wenn es den Schlüssel gibt (HI1; die Sonderregel cAllKeysVersion für Delphi 12 ist entfallen).
    /// </summary>
    cPascalKey = 'Code Insight\Borland.EditOptions.Pascal';
    /// <summary>Erste Hauptversion, deren dpcc-Manager den Satz Borland.EditOptions.Pascal nennt (Delphi 13, BDS 37).
    /// Darunter (Delphi 12) nennt GetOptionSetName den Satz von DelphiLSP, und DpccKeys ist nur cLspKey.</summary>
    cPascalSetVersion = 37;
    /// <summary>Einzige Hauptversion, in der die Betriebsart Plugin den Code-Insight-Manager der IDE nicht wechselt
    /// (Delphi 12, BDS 23.0; PluginKeepsLsp).</summary>
    cPluginKeepsLspVersion = 23;
    cGlobalKey = 'InsightGlobalOptions';
    cAutoCodeCompletions = 'Auto Code Completions';
    cAutoInvokeDelay = 'Auto Invoke Delay';
    /// <summary>„Automatisch aufrufen“ der Code-Vervollständigung (REG_SZ True/False); Auto Code Completions ist
    /// „Programmierhilfe“.</summary>
    cAutoInvoke = 'Auto Invoke';
    cAutoCodeParameters = 'Auto Code Parameters';
    cDeclarationInformation = 'Declaration Information';
    cHelpInsight = 'Help Insight';
    cToolTipWatches = 'ToolTip Watches';
    cErrorInsight = 'Error Insight';
    cAutoInvokeOnParameterInsight = 'AutoInvokeCompletionOnParameterInsight';
    /// <summary>„Reservierte Wörter anzeigen“ (Startwert von „Reservierte Wörter in der Liste zeigen“, CI-OPT).
    /// </summary>
    cShowReservedWords = 'Show Reserved Words';
    /// <summary>Funktionen, die die IDE selbst ausführt (Blockvervollständigung, Vorlagen; CI-OPT): dpcc übernimmt sie
    /// unter Delphi 13 einmal aus dem Satz von DelphiLSP in den Satz von dpcc, wo sie dort fehlen.</summary>
    cAutoBlockCompletion = 'Auto-block Completion';
    cBlockWrapStyle = 'Block Wrap Style';
    cCodeTemplates = 'Code Templates';
    cAutoCompleteTemplates = 'Auto Complete Templates';
    cSyncEditHints = 'Sync Edit Hints';
  public
    /// <summary>Betriebsart Plugin ohne Managerwechsel: Hauptversion von ABaseKey (Basisschlüssel oder Version wie
    /// "23.0") ist cPluginKeepsLspVersion (Delphi 12), auch mit eigenem Registry-Profil. Dann bleibt der
    /// Code-Insight-Manager der IDE in der Betriebsart Plugin DelphiLSP; sonst (Delphi 13, unbekannt) wird es dpcc.
    /// </summary>
    class function PluginKeepsLsp(const ABaseKey: string): Boolean; static;
    class function ProviderOf(const AId: string): TDpccIdeProvider; static;
    /// <summary>Ort der Schalter eines Anbieters: Code Insight\Borland.EditOptions.&lt;AId&gt;.</summary>
    class function ProviderKey(const AId: string): string; static;
    /// <summary>Schlüssel, deren Code-Insight-Werte die IDE-Schicht lesen soll (ohne Doppel).</summary>
    class function KeysToRead(const AProviderId: string): TArray<string>; static;
    /// <summary>Wertnamen unter Code Insight\…, die die Regeln, die Startwerte (TDpccIdeStartValues) und die Übernahme
    /// der IDE-Funktionen (TDpccIdeContext.FeatureCopies) brauchen.</summary>
    class function CodeInsightValueNames: TArray<string>; static;
    /// <summary>Die Funktionen der IDE, die dpcc unter Delphi 13 in den Satz von dpcc übernimmt (CI-OPT).</summary>
    class function FeatureValueNames: TArray<string>; static;
    /// <summary>Ort, den die IDE für den gewählten Anbieter liest (siehe Kopf der Unit).</summary>
    class function ActiveKey(const AInput: TDpccIdeCheckInput): string; static;
    /// <summary>Orte der Code-Insight-Schalter in der Betriebsart dpcc (siehe Kopf der Unit): unter Delphi 12 nur
    /// cLspKey (der Satz, den GetOptionSetName dort nennt); unter Delphi 13 und unbekannter Version jeder vorhandene
    /// aus cPascalKey und cLspKey, ohne einen davon nur cLspKey. Nie leer.</summary>
    class function DpccKeys(const AInput: TDpccIdeCheckInput): TArray<string>; static;
    /// <summary>Prüfen ohne zu ändern: mit Hauptschalter an gegen Targets, in der Betriebsart Server gegen
    /// ServerTargets (dazu Error Insight), sonst die Regeln für DelphiLSP.</summary>
    class function Evaluate(const AInput: TDpccIdeCheckInput): TDpccIdeCheckResult; static;
  end;

  TDpccIdeContext = class
  public const
    /// <summary>Anfang der Merker-Namen: "IdeSet &lt;Version&gt; &lt;Schlüssel&gt;\&lt;Wert&gt;".</summary>
    cMarkerPrefix = 'IdeSet ';
    /// <summary>Erste Hauptversion, deren IDE für dpcc den Satz Borland.EditOptions.Pascal liest (Delphi 13, gemessen
    /// am 28.11.2026); nur dort übernimmt FeatureCopies die Funktionen der IDE.</summary>
    cFeatureCopyVersion = 37;
  public
    /// <summary>Funktionen der IDE in den Satz von dpcc (CI-OPT; Startweg, nicht Teil von Plan): nur unter Delphi 13
    /// (Hauptversion ab cFeatureCopyVersion) und nur in der Betriebsart Plugin (AMode, wie der Plan beim Start sie
    /// ergibt) je ein Schreiben nach TDpccIdeCheck.cPascalKey für jeden Wert aus TDpccIdeCheck.FeatureValueNames, der
    /// dort fehlt und im Satz von DelphiLSP (cLspKey) steht, mit dessen Wert. Gibt es cPascalKey nicht, nichts (kein
    /// Schlüssel wird angelegt). Ohne Merker: Der Wert gehört danach dem Nutzer, kein Rückweg.</summary>
    class function FeatureCopies(const AInput: TDpccIdeCheckInput; AMode: TDpccOperatingMode): TArray<TDpccIdeWrite>;
      static;
    /// <summary>Werte, die dpcc in der Betriebsart dpcc setzt, nach den dpcc-Einstellungen in AInput.Dpcc (der
    /// Hauptschalter selbst zählt nicht): Anbieter = dpcc; an jedem Ort aus TDpccIdeCheck.DpccKeys(AInput) Auto Code
    /// Completions = True, Auto Invoke = True, Auto Invoke Delay = -1, Auto Code Parameters = True, bei eigenem
    /// Tooltip Help Insight und Declaration Information = False, mit Werten beim Debuggen ToolTip Watches = False;
    /// AutoInvokeCompletionOnParameterInsight = False. Unter Delphi 12 (TDpccIdeCheck.PluginKeepsLsp) ohne Anbieter
    /// und ohne Auto Code Completions, dafür Auto Invoke und Auto Code Parameters = False (siehe Kopf der Unit).
    /// </summary>
    class function Targets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>; static;
    /// <summary>Werte, die dpcc in der Betriebsart Server setzt (unabhängig von den übrigen dpcc-Einstellungen): am
    /// Ort von DelphiLSP (TDpccIdeCheck.cLspKey, den die IDE mit DelphiLSP als Anbieter liest) Auto Code Completions,
    /// Auto Invoke, Auto Code Parameters und Declaration Information = True. Ohne sie fragt die IDE
    /// dpcc.LspServer.exe nicht. Seit Schritt 3b dazu Help Insight und ToolTip Watches = True: Die IDE zeigt im
    /// Server-Betrieb ihre eigenen Tooltips (Symbolbeschreibung aus den Antworten des Servers, Werte beim Debuggen).
    /// </summary>
    class function ServerTargets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>; static;
    /// <summary>Passt der Wert (fehlend: Vorgabe der IDE) zu ATarget?</summary>
    class function Matches(AExists: Boolean; const AValue: TDpccIdeRegValue; const ATarget: string;
      AKind: TDpccIdeValueKind): Boolean; static;
    /// <summary>Schreibaktionen für den Anlass ATrigger (siehe Kopf der Unit); die Betriebsart davor ist die
    /// gespeicherte (AInput.Dpcc). Steht die Überführung des Altbestands aus (AInput.Dpcc.LegacyTooltipPending) und
    /// ergibt der Plan Plugin oder Server, ergänzt er zuerst die fehlenden Merker für Help Insight und ToolTip
    /// Watches (LegacyNames) und meldet LegacyTooltipDone.</summary>
    class function Plan(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger): TDpccIdeContextPlan;
      overload; static;
    /// <summary>Wie oben mit der Betriebsart vor dem Anlass (AModeBefore): Die Seite dpcc speichert die neue
    /// Betriebsart schon mit OK, der Plan danach sähe sonst keinen Wechsel (Hinweise bei Aus ↔ Server).</summary>
    class function Plan(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger;
      AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan; overload; static;
    /// <summary>Anlass, der eine Betriebsart herstellt: Plugin = MasterOn, Server = ServerOn, Aus = MasterOff. Nach OK
    /// im Optionsdialog gilt die Betriebsart, die beim Ausführen gespeichert ist (auch eine Wahl im Code-Insight-Dialog
    /// der IDE im selben OK), nicht die beim Schließen gelesene.</summary>
    class function ModeTrigger(AMode: TDpccOperatingMode): TDpccIdeContextTrigger; static;
    /// <summary>Hinweis, wenn die IDE den Anbieter mit OK schon selbst umgestellt hat (Abgleich der beiden Stellen im
    /// Optionsdialog, dpcc.Core.Settings.ProviderSync): Der Anbieterwechsel des Plans wartet dann auf keinen Neustart;
    /// es bleibt nur der Hinweis auf die Code-Insight-Optionen des Servers, wenn der Plan welche setzt (die liest die IDE
    /// erst beim nächsten Start). '' ohne.</summary>
    /// AOriginalLspRunning: Das originale DelphiLSP.exe läuft noch (Wechsel auf Server mit OK, die IDE startet ihren
    /// Server erst beim nächsten Öffnen einer Projektgruppe neu); dann zuerst dieser Hinweis.
    class function SwitchedNowNotice(const APlan: TDpccIdeContextPlan; AOriginalLspRunning: Boolean = False): string;
      static;
    /// <summary>Rückwege der Sitzung nach einem ausgeführten Plan fortschreiben: Jedes Schreiben von APlan, für das
    /// der Plan keinen Merker schreibt (zurückgedreht, Merker entfällt), kommt mit dem Wert davor aus AInput (Stand vor
    /// dem Plan) in die Liste; ein späteres Schreiben desselben Werts ersetzt den Eintrag, ein Merker (der Wert gehört
    /// wieder dpcc) entfernt ihn.</summary>
    class procedure TrackUndos(var AUndos: TArray<TDpccIdeUndo>; const AInput: TDpccIdeCheckInput;
      const APlan: TDpccIdeContextPlan); static;
    /// <summary>Beim Beenden: Die IDE schreibt ihre Editoroptionen aus dem Speicher zurück (nach einem OK im
    /// Optionsdialog auch Delphi 12), also oft die Werte von vor dem Rückweg. Für jeden Rückweg, dessen Wert jetzt
    /// wieder genau so steht wie vor dem Rückweg (Replaced), dasselbe Schreiben noch einmal; steht etwas anderes da
    /// (Nutzer), bleibt es.</summary>
    class function ExitRepairs(const AInput: TDpccIdeCheckInput; const AUndos: TArray<TDpccIdeUndo>):
      TArray<TDpccIdeWrite>; static;
    /// <summary>Name des Merkers für AKey\AName unter der Version (und dem Profil) von ABaseKey: „IdeSet 23.0 …“ im
    /// Standardprofil, „IdeSet dpccSwitchTest 23.0 …“ mit eigenem Profil (TDpccCodeInsightKeys.ScopeText).</summary>
    class function MarkerName(const ABaseKey, AKey, AName: string): string; static;
    /// <summary>Inhalt eines Merkers: geschriebener Wert, Tab, "=" und Wert davor bzw. "-" ohne.</summary>
    class function EncodeMarker(const AMarker: TDpccIdeMarker): string; static;
    /// <summary>Merker aus Name und Inhalt; False, wenn der Name nicht zu dieser Version gehört oder der Inhalt nicht
    /// passt.</summary>
    class function DecodeMarker(const ABaseKey, AStoreName, AText: string; out AMarker: TDpccIdeMarker): Boolean;
      static;
    /// <summary>Älterer Merker (DWORD, vor IDECHECK) für Help Insight bzw. ToolTip Watches: "IdeHelpInsightDisabled
    /// &lt;Version&gt; &lt;Unterschlüssel&gt;" oder ohne Version und Ort (nur ab Delphi 13, Ort von DelphiLSP). Wert
    /// ungleich 0 = dpcc hat den Schalter von True auf False gestellt.</summary>
    class function DecodeLegacyMarker(const ABaseKey, AStoreName: string; AValue: Int64;
      out AMarker: TDpccIdeMarker): Boolean; static;
    /// <summary>Statuszeilen für die Optionsseite (aktuelle Sprache): Betriebsart und Anbieter, was dpcc gesetzt
    /// hat, Ergebnis der Prüfung. Die erste Zeile beschreibt die gespeicherte (gewählte) Betriebsart.</summary>
    class function StatusText(const AInput: TDpccIdeCheckInput): string; overload; static;
    /// <summary>Wie oben mit der wirksamen Betriebsart der Sitzung (Schritt 3a): Weicht sie unter Delphi 12 von der
    /// gewählten ab (Wechsel steht aus), sagt die erste Zeile genau das (TDpccModeState.SwitchHint), statt die
    /// gewählte Betriebsart als schon wirksam zu beschreiben. Sonst wie ohne AEffective.</summary>
    class function StatusText(const AInput: TDpccIdeCheckInput; AEffective: TDpccOperatingMode): string; overload;
      static;
    /// <summary>Zeile nach dem Abgleich beim START (Schritt 3a), nur unter Delphi 12: Hat APlan dabei Optionen der IDE
    /// geschrieben (gesetzt oder zurückgedreht), die sein Hinweis (Notice) nicht schon nennt, dieselbe klare Zeile wie
    /// nach OK: Die IDE liest sie erst beim nächsten Start, bis dahin gelten die bisherigen. '' ohne solche Werte und
    /// unter jeder anderen Version von ABaseKey (Basisschlüssel oder Version wie "23.0").</summary>
    class function StartNotice(const APlan: TDpccIdeContextPlan; const ABaseKey: string): string; static;
  end;

  /// <summary>Startwerte der Schalter „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste
  /// zeigen“ (CI-OPT): einmal nach dem Update aus dem Satz von DelphiLSP (TDpccIdeCheck.cLspKey) der laufenden Version
  /// unter ihrem Basisschlüssel (auch mit eigenem Profil, bds -r), danach nie wieder.</summary>
  TDpccIdeStartValues = class
  public
    /// <summary>Wert des Nutzers für AName im Satz von DelphiLSP: Steht dafür ein Merker „IdeSet“ und der Wert noch
    /// so, wie dpcc ihn schrieb (oder fehlt er), gilt der gemerkte Wert davor (ohne Wert davor ADefault); sonst der
    /// gelesene Wert; fehlt er, ADefault.</summary>
    class function UserFlag(const AInput: TDpccIdeCheckInput; const AName: string; ADefault: Boolean): Boolean;
      static;
    /// <summary>„Nach dem Punkt“: Auto Code Completions und Auto Invoke (je fehlend = an, Vorgabe der IDE).</summary>
    class function OpenAfterDot(const AInput: TDpccIdeCheckInput): Boolean; static;
    /// <summary>„Reservierte Wörter“: Show Reserved Words (fehlend = an).</summary>
    class function ShowKeywords(const AInput: TDpccIdeCheckInput): Boolean; static;
    /// <summary>Einmalige Übernahme: Für jeden der beiden Schalter ohne Merker „übernommen“ den Startwert aus AInput
    /// setzen (stand schon ein eigener Wert im Speicher, bleibt er) und den Merker setzen. Ohne Basisschlüssel (keine
    /// IDE) nichts. Liefert je übernommenem Schalter eine Angabe fürs Protokoll (nie übersetzt); leer = nichts zu
    /// speichern.</summary>
    class function Adopt(const AInput: TDpccIdeCheckInput; var ASettings: TDpccPluginSettings): TArray<string>;
      static;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.ModeState,
  dpcc.Core.Editor.CodeInsightKeys;

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TIdeCheckText = (CaptionProvider, CaptionAutoCompletions, CaptionAutoInvokeDelay, CaptionAutoParameters,
    CaptionDeclaration, CaptionHelpInsight, CaptionTooltipWatches, CaptionErrorInsight, CaptionParameterInsight,
    ReasonProvider, ReasonAutoCompletions, ReasonAutoInvokeDelay, ReasonAutoParameters, ReasonDeclaration,
    ReasonHelpInsight, ReasonTooltipWatches, ReasonErrorInsight, ReasonParameterInsight, ReasonProviderDpcc,
    ReasonProviderUnknown, ReasonProviderOther, CaptionKey, ReasonKeyMissing, KeyMissing, ProviderNameUnknown,
    MissingValue, SeverityOk, SeverityDeviation, SeverityHint, ReportProvider, ReportKey, ReportActualExpected,
    ReportActual, ReportReason, SummaryNone, SummaryOne, SummaryMore, SummaryHintOne, SummaryHintMore, StatusModeDpcc,
    StatusModeIde, StatusPendingDpcc, StatusPendingIde, StatusSet, StatusSetNone, NoticeSwitchedToDpcc,
    NoticeSwitchedToIde, NoticeProviderLost, CaptionAutoInvoke, ReasonAutoInvoke, NoticeServerRestart,
    NoticeServerNextStart, NoticeOffNextStart, NoticeServerOtherProvider, StatusModeServer, StatusPendingServer,
    ReasonServerDeclaration, NoticeServerOptions, ReasonAutoInvokeLsp, ReasonAutoParametersLsp, ReasonProviderDpccLsp,
    StatusModePluginLsp, NoticePluginKeepsLsp, NoticeKeepLspOptions, ReasonServerHelpInsight,
    ReasonServerTooltipWatches);

const
  cTexts: array[TDpccLanguage, TIdeCheckText] of string = (
    ('Code-Insight-Anbieter für Delphi',
     'Programmierhilfe',
     'Code-Vervollständigung: Verzögerung beim Tippen',
     'Code-Parameter: Automatisch aufrufen',
     'Kurzhinweis Symbol-Insight',
     'Kurzhinweis Hilfe-Insight',
     'Kurzhinweis Ausdrucksauswertung',
     'Error Insight',
     'Code-Vervollständigung mit dem Parameter-Insight öffnen',
     'Betriebsart Plugin: dpcc bedient Delphi-Dateien selbst.',
     'Aus: Nach „.“ öffnet keine Liste.',
     'Ab 0 öffnet die IDE beim Tippen nach dieser Verzögerung zusätzlich ihre eigene Liste.',
     'Aus: Der Parameter-Hint öffnet bei „(“ und „,“ nicht von selbst.',
     'An: Die IDE zeigt ihren Kurzhinweis neben dem dpcc-Tooltip.',
     'An: Die IDE zeigt Help Insight neben dem dpcc-Tooltip.',
     'An: Die IDE zeigt beim Debuggen ihren Wert-Tooltip neben dem dpcc-Hover.',
     'Aus: Die Fehlermarkierungen von DelphiLSP fehlen im Editor.',
     'An: Die IDE öffnet mit dem Parameter-Hint zusätzlich ihre eigene Liste.',
     'dpcc ist der Code-Insight-Anbieter: Error Insight fehlt, Strg+Klick läuft über dpcc. Zurück zu DelphiLSP: ' +
       'auf der Seite dpcc die Betriebsart Aus oder Server wählen oder in den Optionen der IDE DelphiLSP wählen.',
     'Der gewählte Anbieter ließ sich nicht ermitteln; geprüft wird der Ort von DelphiLSP.',
     'Gewählt ist ein anderer Anbieter (%s); dpcc ist aus.',
     'Ort der Code-Insight-Schalter',
     'Der Schlüssel fehlt; die IDE nutzt ihre Vorgaben. Er entsteht, sobald die Code-Insight-Optionen einmal mit ' +
       'OK gespeichert werden.',
     'Schlüssel fehlt (IDE-Vorgabe)',
     'nicht ermittelt',
     'fehlt, Vorgabe %s',
     'passt',
     'abweichend',
     'Hinweis',
     'Anbieter: %s',
     'Geprüfter Ort: %s',
     'Ist: %s → Soll: %s',
     'Ist: %s',
     'Grund: %s',
     'Keine Abweichung (%d Einstellungen geprüft).',
     '1 Abweichung: %s',
     '%d Abweichungen: %s',
     '1 Hinweis',
     '%d Hinweise',
     'Betriebsart dpcc: dpcc ist der Code-Insight-Anbieter (%s).',
     'Betriebsart IDE: Anbieter %s, dpcc ist aus.',
     'Der Anbieter wird beim nächsten Start von Delphi dpcc.',
     'Der Anbieter wird beim nächsten Start von Delphi wieder %s.',
     'Von dpcc gesetzt: %s',
     'Von dpcc gesetzt: nichts',
     'dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart von Delphi.',
     'dpcc hat den Code-Insight-Anbieter der IDE wieder auf %s gestellt; wirkt nach dem Neustart von Delphi. Bis ' +
       'dahin ruft die IDE weiter den bisherigen Anbieter.',
     'Der Code-Insight-Anbieter ist nicht mehr dpcc (in den Optionen der IDE geändert oder von der IDE ' +
       'zurückgeschrieben); dpcc ist aus (Betriebsart Aus). Zum Einschalten auf der Seite dpcc die Betriebsart Plugin ' +
       'wählen.',
     'Automatisch aufrufen',
     'Aus: Die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf.',
     'Betriebsart Server: dpcc hat den Code-Insight-Anbieter der IDE auf DelphiLSP gestellt; wirkt nach dem ' +
       'Neustart von Delphi. Danach startet die IDE dpcc.LspServer.exe an Stelle von DelphiLSP.exe.',
     'Betriebsart Server: Beim nächsten Start des Code-Insight-Servers der IDE (nächstes Öffnen einer ' +
       'Projektgruppe) startet dpcc.LspServer.exe an Stelle von DelphiLSP.exe; ein schon laufendes DelphiLSP bleibt ' +
       'bis dahin.',
     'Betriebsart Aus: Beim nächsten Öffnen einer Projektgruppe startet die IDE wieder das originale DelphiLSP; ein ' +
       'schon laufendes dpcc.LspServer.exe bleibt bis dahin.',
     'Betriebsart Server ist aus: In den Optionen der IDE ist ein anderer Code-Insight-Anbieter gewählt (%s). Zum ' +
       'Einschalten dort DelphiLSP wählen und auf der Seite dpcc „Server“.',
     'Betriebsart Server: Die IDE startet dpcc.LspServer.exe an Stelle von DelphiLSP.exe (Anbieter %s).',
     'Der Anbieter wird beim nächsten Start von Delphi DelphiLSP; erst dann übernimmt dpcc.LspServer.exe.',
     'Aus: Beim Verweilen über einem Bezeichner fragt die IDE dpcc.LspServer.exe nicht.',
     'Für den Server hat dpcc in den Code-Insight-Optionen der IDE eingeschaltet: %s. Diese Optionen liest die IDE ' +
       'erst beim nächsten Start von Delphi; bis dahin gelten die bisherigen.',
     'An: DelphiLSP öffnet nach „.“ zusätzlich zur Liste von dpcc seine eigene.',
     'An: DelphiLSP öffnet bei „(“ und „,“ zusätzlich zum Parameter-Hint von dpcc seinen eigenen.',
     'Delphi 12: In der Betriebsart Plugin bleibt DelphiLSP der Code-Insight-Anbieter; dpcc stellt ihn wieder auf ' +
       'DelphiLSP (wirkt nach dem Neustart von Delphi 12).',
     'Betriebsart Plugin (Delphi 12): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP (%s); Liste, Tooltip und ' +
       'Parameter-Hint zeigt dpcc daneben selbst.',
     'Betriebsart Plugin unter Delphi 12: dpcc hat den Code-Insight-Anbieter der IDE wieder auf DelphiLSP gestellt; ' +
       'wirkt nach dem Neustart von Delphi 12. Liste, Tooltip und Parameter-Hint zeigt dpcc weiter selbst.',
     'Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (%s). Die IDE liest sie erst beim nächsten Start ' +
       'von Delphi 12; bis dahin gelten die bisherigen.',
     'Aus: Die IDE zeigt beim Verweilen keine Symbolbeschreibung (Hilfe-Insight) aus den Antworten von ' +
       'dpcc.LspServer.exe; ihr Befehl „Symbolbeschreibung“ (Strg+Umsch+H) ist gesperrt.',
     'Aus: Die IDE zeigt beim Debuggen keinen Wert im Kurzhinweis.'),
    ('Code Insight provider for Delphi',
     'Code completion',
     'Code completion: Delay while typing',
     'Code parameters: Auto invoke',
     'Tooltip symbol insight',
     'Tooltip help insight',
     'Tooltip expression evaluation',
     'Error Insight',
     'Open code completion with parameter insight',
     'Mode Plugin: dpcc serves Delphi files itself.',
     'Off: no list opens after “.”.',
     'From 0 on, the IDE additionally opens its own list while typing after this delay.',
     'Off: the parameter hint does not open on “(” and “,” by itself.',
     'On: the IDE shows its tooltip next to the dpcc tooltip.',
     'On: the IDE shows Help Insight next to the dpcc tooltip.',
     'On: while debugging, the IDE shows its value tooltip next to the dpcc hover.',
     'Off: the DelphiLSP error marks are missing in the editor.',
     'On: the IDE additionally opens its own list with the parameter hint.',
     'dpcc is the Code Insight provider: Error Insight is missing, Ctrl+click goes through dpcc. Back to DelphiLSP: ' +
       'choose mode Off or Server on the dpcc page or select DelphiLSP in the IDE options.',
     'The selected provider could not be determined; the DelphiLSP location is checked.',
     'Another provider is selected (%s); dpcc is off.',
     'Location of the Code Insight switches',
     'The key is missing; the IDE uses its defaults. It is created as soon as the Code Insight options are saved ' +
       'with OK once.',
     'key missing (IDE default)',
     'not determined',
     'missing, default %s',
     'ok',
     'differs',
     'note',
     'Provider: %s',
     'Checked location: %s',
     'Current: %s → expected: %s',
     'Current: %s',
     'Reason: %s',
     'No difference (%d settings checked).',
     '1 difference: %s',
     '%d differences: %s',
     '1 note',
     '%d notes',
     'Mode dpcc: dpcc is the Code Insight provider (%s).',
     'Mode IDE: provider %s, dpcc is off.',
     'The provider becomes dpcc at the next start of Delphi.',
     'The provider becomes %s again at the next start of Delphi.',
     'Set by dpcc: %s',
     'Set by dpcc: nothing',
     'dpcc switched the IDE''s Code Insight provider to dpcc; takes effect after restarting Delphi.',
     'dpcc switched the IDE''s Code Insight provider back to %s; takes effect after restarting Delphi. Until then ' +
       'the IDE keeps calling the previous provider.',
     'The Code Insight provider is no longer dpcc (changed in the IDE options or written back by the IDE); dpcc ' +
       'is off (mode Off). To turn it on, choose mode Plugin on the dpcc page.',
     'Auto invoke',
     'Off: the IDE does not invoke code completion after “.” by itself.',
     'Mode Server: dpcc switched the IDE''s Code Insight provider to DelphiLSP; takes effect after restarting ' +
       'Delphi. From then on the IDE starts dpcc.LspServer.exe instead of DelphiLSP.exe.',
     'Mode Server: the next time the IDE starts its Code Insight server (next time a project group is opened), ' +
       'dpcc.LspServer.exe starts instead of DelphiLSP.exe; a DelphiLSP that is already running stays until then.',
     'Mode Off: the next time a project group is opened, the IDE starts the original DelphiLSP again; a ' +
       'dpcc.LspServer.exe that is already running stays until then.',
     'Mode Server is off: another Code Insight provider is selected in the IDE options (%s). To turn it on, ' +
       'select DelphiLSP there and “Server” on the dpcc page.',
     'Mode Server: the IDE starts dpcc.LspServer.exe instead of DelphiLSP.exe (provider %s).',
     'The provider becomes DelphiLSP at the next start of Delphi; only then dpcc.LspServer.exe takes over.',
     'Off: the IDE does not ask dpcc.LspServer.exe when hovering an identifier.',
     'For the server, dpcc turned on in the IDE''s Code Insight options: %s. The IDE reads these options only at ' +
       'the next start of Delphi; until then the previous ones apply.',
     'On: DelphiLSP opens its own list after “.” in addition to the dpcc list.',
     'On: DelphiLSP opens its own parameter hint on “(” and “,” in addition to the dpcc hint.',
     'Delphi 12: in mode Plugin DelphiLSP stays the Code Insight provider; dpcc switches it back to DelphiLSP ' +
       '(takes effect after restarting Delphi 12).',
     'Mode Plugin (Delphi 12): the IDE''s Code Insight provider stays DelphiLSP (%s); dpcc shows the list, tooltip ' +
       'and parameter hint next to it itself.',
     'Mode Plugin on Delphi 12: dpcc switched the IDE''s Code Insight provider back to DelphiLSP; takes effect after ' +
       'restarting Delphi 12. dpcc keeps showing the list, tooltip and parameter hint itself.',
     'Delphi 12: dpcc changed Code Insight options of the IDE (%s). The IDE reads them only at the next start of ' +
       'Delphi 12; until then the previous ones apply.',
     'Off: when hovering, the IDE shows no Help Insight from the answers of dpcc.LspServer.exe; its Help Insight ' +
       'command (Ctrl+Shift+H) is disabled.',
     'Off: while debugging, the IDE shows no value in the tooltip.'));

function Txt(AId: TIdeCheckText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

function SwitchText(AEnabled: Boolean): string;
begin
  Result := 'False';
  if AEnabled then
  begin
    Result := 'True';
  end;
end;

/// <summary>Schalter aus einem Wert: "True"/"False" wie die IDE sie schreibt, REG_DWORD ungleich 0; sonst ADefault.
/// </summary>
function FlagOf(const AValue: TDpccIdeRegValue; ADefault: Boolean): Boolean;
begin
  if AValue.IsDword then
  begin
    Result := StrToInt64Def(AValue.Value, 0) <> 0;
  end
  else if SameText(Trim(AValue.Value), 'True') then
  begin
    Result := True;
  end
  else if SameText(Trim(AValue.Value), 'False') then
  begin
    Result := False;
  end
  else
  begin
    Result := ADefault;
  end;
end;

/// <summary>An AList anhängen, ohne Doppel.</summary>
procedure AddName(var AList: TArray<string>; const AName: string);
var
  mKnown: string;
begin
  for mKnown in AList do
  begin
    if SameText(mKnown, AName) then
    begin
      Exit;
    end;
  end;
  AList := AList + [AName];
end;

function ProviderName(AProvider: TDpccIdeProvider; const AId: string): string;
begin
  case AProvider of
    TDpccIdeProvider.DelphiLsp:
      Result := 'DelphiLSP';
    TDpccIdeProvider.Dpcc:
      Result := 'dpcc';
    TDpccIdeProvider.Other:
      Result := AId;
  else
    Result := Txt(TIdeCheckText.ProviderNameUnknown);
  end;
end;

{ TDpccIdeDpccState }

class function TDpccIdeDpccState.From(const ASettings: TDpccPluginSettings): TDpccIdeDpccState;
begin
  Result := Default(TDpccIdeDpccState);
  Result.Enabled := ASettings.Enabled;
  Result.Mode := ASettings.Mode;
  Result.HoverTooltip := ASettings.HoverTooltip;
  Result.DebugHoverValues := ASettings.DebugHoverValues;
  Result.AutoMinChars := ASettings.AutoMinChars;
  // Ohne Version ließe sich „erledigt“ nicht festhalten (der Merker gilt je Version): dann keine Überführung.
  Result.LegacyTooltipPending := (ASettings.IdeVersion <> '') and not ASettings.TooltipMarkersAdopted;
end;

function TDpccIdeDpccState.OperatingMode: TDpccOperatingMode;
begin
  if Enabled then
  begin
    Result := TDpccOperatingMode.Plugin;
  end
  else if Mode = TDpccOperatingMode.Server then
  begin
    Result := TDpccOperatingMode.Server;
  end
  else
  begin
    Result := TDpccOperatingMode.Off;
  end;
end;

{ TDpccIdeCheckInput }

procedure TDpccIdeCheckInput.Add(const AKey, AName, AValue: string; AIsDword: Boolean);
var
  mValue: TDpccIdeRegValue;
begin
  mValue.Key := AKey;
  mValue.Name := AName;
  mValue.Value := AValue;
  mValue.IsDword := AIsDword;
  Values := Values + [mValue];
end;

procedure TDpccIdeCheckInput.AddKey(const AKey: string);
var
  mKey: string;
begin
  for mKey in Keys do
  begin
    if SameText(mKey, AKey) then
    begin
      Exit;
    end;
  end;
  Keys := Keys + [AKey];
end;

procedure TDpccIdeCheckInput.SetValue(const AKey, AName, AValue: string);
var
  mIndex: Integer;
begin
  AddKey(AKey);
  for mIndex := 0 to High(Values) do
  begin
    if SameText(Values[mIndex].Key, AKey) and SameText(Values[mIndex].Name, AName) then
    begin
      Values[mIndex].Value := AValue;
      Values[mIndex].IsDword := False;
      Exit;
    end;
  end;
  Add(AKey, AName, AValue);
end;

procedure TDpccIdeCheckInput.RemoveValue(const AKey, AName: string);
var
  mIndex: Integer;
begin
  for mIndex := High(Values) downto 0 do
  begin
    if SameText(Values[mIndex].Key, AKey) and SameText(Values[mIndex].Name, AName) then
    begin
      Delete(Values, mIndex, 1);
    end;
  end;
end;

function TDpccIdeCheckInput.TryGet(const AKey, AName: string; out AValue: TDpccIdeRegValue): Boolean;
var
  mValue: TDpccIdeRegValue;
begin
  for mValue in Values do
  begin
    if SameText(mValue.Key, AKey) and SameText(mValue.Name, AName) then
    begin
      AValue := mValue;
      Exit(True);
    end;
  end;
  AValue := Default(TDpccIdeRegValue);
  Result := False;
end;

function TDpccIdeCheckInput.TryGetMarker(const AKey, AName: string; out AMarker: TDpccIdeMarker): Boolean;
var
  mMarker: TDpccIdeMarker;
begin
  for mMarker in Markers do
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

function TDpccIdeCheckInput.HasKey(const AKey: string): Boolean;
var
  mValue: TDpccIdeRegValue;
  mKey: string;
begin
  for mKey in Keys do
  begin
    if SameText(mKey, AKey) then
    begin
      Exit(True);
    end;
  end;
  for mValue in Values do
  begin
    if SameText(mValue.Key, AKey) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

{ TDpccIdeCheckResult }

function TDpccIdeCheckResult.Count(ASeverity: TDpccIdeSeverity): Integer;
var
  mFinding: TDpccIdeFinding;
begin
  Result := 0;
  for mFinding in Findings do
  begin
    if mFinding.Severity = ASeverity then
    begin
      Inc(Result);
    end;
  end;
end;

function TDpccIdeCheckResult.DeviationNames: TArray<string>;
var
  mFinding: TDpccIdeFinding;
begin
  Result := nil;
  for mFinding in Findings do
  begin
    if mFinding.Severity = TDpccIdeSeverity.Deviation then
    begin
      AddName(Result, mFinding.ValueName);
    end;
  end;
end;

function TDpccIdeCheckResult.Summary: string;
var
  mDeviations, mHints: Integer;
begin
  // Je Wertname gezählt: Weicht derselbe Wert an zwei Orten ab (unter 37.0), ist das eine Abweichung.
  mDeviations := Length(DeviationNames);
  mHints := Count(TDpccIdeSeverity.Hint);
  case mDeviations of
    0:
      Result := Format(Txt(TIdeCheckText.SummaryNone), [Length(Findings) - mHints]);
    1:
      Result := Format(Txt(TIdeCheckText.SummaryOne), [string.Join(', ', DeviationNames)]);
  else
    Result := Format(Txt(TIdeCheckText.SummaryMore), [mDeviations, string.Join(', ', DeviationNames)]);
  end;
  if mHints = 1 then
  begin
    Result := Result + ' · ' + Txt(TIdeCheckText.SummaryHintOne);
  end
  else if mHints > 1 then
  begin
    Result := Result + ' · ' + Format(Txt(TIdeCheckText.SummaryHintMore), [mHints]);
  end;
end;

function TDpccIdeCheckResult.LogLine: string;
var
  mDeviations, mHints: Integer;
  mChecked: string;
begin
  mDeviations := Length(DeviationNames);
  mHints := Count(TDpccIdeSeverity.Hint);
  case mDeviations of
    0:
      Result := 'IDE-Einstellungen: keine Abweichung';
    1:
      Result := 'IDE-Einstellungen: 1 Abweichung: ' + string.Join(', ', DeviationNames);
  else
    Result := Format('IDE-Einstellungen: %d Abweichungen: %s', [mDeviations, string.Join(', ', DeviationNames)]);
  end;
  if mHints = 1 then
  begin
    Result := Result + '; 1 Hinweis';
  end
  else if mHints > 1 then
  begin
    Result := Result + Format('; %d Hinweise', [mHints]);
  end;
  mChecked := ActiveKey;
  if Length(CheckedKeys) > 0 then
  begin
    mChecked := string.Join(' + ', CheckedKeys);
  end;
  Result := Result + Format('; Anbieter „%s“, geprüft %s', [ProviderId, mChecked]);
  if ActiveKeyMissing then
  begin
    Result := Result + ' (Schlüssel fehlt, IDE-Vorgabe)';
  end;
end;

function ActualText(const AFinding: TDpccIdeFinding): string;
begin
  if AFinding.Exists then
  begin
    Result := AFinding.Actual;
  end
  else
  begin
    Result := Format(Txt(TIdeCheckText.MissingValue), [AFinding.Effective]);
  end;
end;

/// <summary>Voller Schlüssel für die Anzeige: HKCU\&lt;ABaseKey&gt;\&lt;AKey&gt;.</summary>
function RootedKey(const ABaseKey, AKey: string): string;
begin
  Result := 'HKCU';
  if ABaseKey <> '' then
  begin
    Result := Result + '\' + ABaseKey;
  end;
  if AKey <> '' then
  begin
    Result := Result + '\' + AKey;
  end;
end;

function TDpccIdeCheckResult.Report: string;
const
  cSeverity: array[TDpccIdeSeverity] of TIdeCheckText = (TIdeCheckText.SeverityOk, TIdeCheckText.SeverityDeviation,
    TIdeCheckText.SeverityHint);
var
  mLines: TStringList;
  mFinding: TDpccIdeFinding;
  mKey, mKeys, mAt: string;
begin
  mLines := TStringList.Create;
  try
    mLines.Add(Format(Txt(TIdeCheckText.ReportProvider), [ProviderName(Provider, ProviderId)]));
    mKeys := RootedKey(BaseKey, ActiveKey);
    if Length(CheckedKeys) > 0 then
    begin
      mKeys := '';
      for mKey in CheckedKeys do
      begin
        if mKeys <> '' then
        begin
          mKeys := mKeys + ', ';
        end;
        mKeys := mKeys + RootedKey(BaseKey, mKey);
      end;
    end;
    mLines.Add(Format(Txt(TIdeCheckText.ReportKey), [mKeys]));
    mLines.Add(Summary);
    for mFinding in Findings do
    begin
      mLines.Add('');
      if mFinding.ValueName = '' then
      begin
        mLines.Add('[' + Txt(cSeverity[mFinding.Severity]) + '] ' + mFinding.Caption + ': ' +
          RootedKey(BaseKey, mFinding.Key));
      end
      else
      begin
        // Mehrere geprüfte Orte (unter 23.0 und 37.0 möglich): Ort zum Wert nennen, sonst stünde derselbe Wert
        // zweimal da.
        mAt := '';
        if Length(CheckedKeys) > 1 then
        begin
          mAt := ', ' + mFinding.Key;
        end;
        mLines.Add('[' + Txt(cSeverity[mFinding.Severity]) + '] ' + mFinding.Caption + ' (' + mFinding.ValueName +
          mAt + ')');
      end;
      if mFinding.Expected = '' then
      begin
        mLines.Add('    ' + Format(Txt(TIdeCheckText.ReportActual), [ActualText(mFinding)]));
      end
      else
      begin
        mLines.Add('    ' + Format(Txt(TIdeCheckText.ReportActualExpected), [ActualText(mFinding),
          mFinding.Expected]));
      end;
      if mFinding.Reason <> '' then
      begin
        mLines.Add('    ' + Format(Txt(TIdeCheckText.ReportReason), [mFinding.Reason]));
      end;
    end;
    Result := TrimRight(mLines.Text);
  finally
    mLines.Free;
  end;
end;

{ TDpccIdeCheck }

class function TDpccIdeCheck.PluginKeepsLsp(const ABaseKey: string): Boolean;
begin
  // Nur Delphi 12: Mit einem anderen Manager als DelphiLSP läuft dort ein Parser der IDE, der abstürzt.
  Result := TDpccCodeInsightKeys.MajorVersion(ABaseKey) = cPluginKeepsLspVersion;
end;

class function TDpccIdeCheck.ProviderOf(const AId: string): TDpccIdeProvider;
begin
  if Trim(AId) = '' then
  begin
    Result := TDpccIdeProvider.Unknown;
  end
  else if SameText(Trim(AId), cDelphiLspId) then
  begin
    Result := TDpccIdeProvider.DelphiLsp;
  end
  else if SameText(Trim(AId), cDpccId) then
  begin
    Result := TDpccIdeProvider.Dpcc;
  end
  else
  begin
    Result := TDpccIdeProvider.Other;
  end;
end;

class function TDpccIdeCheck.ProviderKey(const AId: string): string;
begin
  Result := cCodeInsightRoot + '\' + cEditOptionsPrefix + Trim(AId);
end;

class function TDpccIdeCheck.KeysToRead(const AProviderId: string): TArray<string>;
begin
  Result := nil;
  AddName(Result, cLspKey);
  AddName(Result, cPascalKey);
  if ProviderOf(AProviderId) = TDpccIdeProvider.Other then
  begin
    AddName(Result, ProviderKey(AProviderId));
  end;
end;

class function TDpccIdeCheck.CodeInsightValueNames: TArray<string>;
var
  mName: string;
begin
  Result := nil;
  AddName(Result, cAutoCodeCompletions);
  AddName(Result, cAutoInvoke);
  AddName(Result, cAutoInvokeDelay);
  AddName(Result, cAutoCodeParameters);
  AddName(Result, cDeclarationInformation);
  AddName(Result, cHelpInsight);
  AddName(Result, cToolTipWatches);
  AddName(Result, cErrorInsight);
  // CI-OPT: Startwert der reservierten Wörter und die Funktionen der IDE (nur gelesen, Evaluate prüft sie nicht).
  AddName(Result, cShowReservedWords);
  for mName in FeatureValueNames do
  begin
    AddName(Result, mName);
  end;
end;

class function TDpccIdeCheck.FeatureValueNames: TArray<string>;
begin
  Result := [cAutoBlockCompletion, cBlockWrapStyle, cCodeTemplates, cAutoCompleteTemplates, cSyncEditHints];
end;

/// <summary>Orte in der Reihenfolge, in der ActiveKey sie versucht; der erste ist der Ersatz, wenn keiner da ist.
/// </summary>
function KeyCandidates(const AInput: TDpccIdeCheckInput): TArray<string>;
begin
  Result := nil;
  case TDpccIdeCheck.ProviderOf(AInput.ProviderId) of
    TDpccIdeProvider.Dpcc:
      // Die Orte der Betriebsart dpcc (unter 23.0 und 37.0 der erste vorhandene).
      Result := TDpccIdeCheck.DpccKeys(AInput);
    TDpccIdeProvider.Other:
      begin
        AddName(Result, TDpccIdeCheck.ProviderKey(AInput.ProviderId));
        AddName(Result, TDpccIdeCheck.cLspKey);
      end;
  else
    // DelphiLSP, und ohne ermittelten Anbieter dessen Ort (Vorgabe der IDE).
    AddName(Result, TDpccIdeCheck.cLspKey);
  end;
  // Kein Ersatz über die Version mehr: Delphi 12 liest DelphiLSP wie Delphi 13 nur am Ort von DelphiLSP
  // (gelesener Stand von 23.0, D12-PREP).
end;

class function TDpccIdeCheck.DpccKeys(const AInput: TDpccIdeCheckInput): TArray<string>;
var
  mMajor: Integer;
begin
  Result := nil;
  // Delphi 12 (CI-OPT A): Der dpcc-Manager nennt dort als Optionssatz den von DelphiLSP (GetOptionSetName); die IDE
  // liest für dpcc genau diesen Satz. Plugin und Server teilen sich damit einen Ort; Borland.EditOptions.Pascal gehört
  // unter 23.0 nicht mehr dazu (alte Merker dort räumt der Plan auf, IsOrphan).
  mMajor := TDpccCodeInsightKeys.MajorVersion(AInput.BaseKey);
  if (mMajor > 0) and (mMajor < cPascalSetVersion) then
  begin
    AddName(Result, cLspKey);
    Exit;
  end;
  // Delphi 12 wie Delphi 13 (HI1, auch ohne bekannte Version): welcher Ort gilt, ist nicht belegt; jeder vorhandene,
  // keinen anlegen.
  if AInput.HasKey(cPascalKey) then
  begin
    AddName(Result, cPascalKey);
  end;
  if AInput.HasKey(cLspKey) then
  begin
    AddName(Result, cLspKey);
  end;
  if Length(Result) = 0 then
  begin
    // Keiner da (Optionen nie gespeichert): der Ort von DelphiLSP, sonst wirkte dpcc gar nicht.
    AddName(Result, cLspKey);
  end;
end;

class function TDpccIdeCheck.ActiveKey(const AInput: TDpccIdeCheckInput): string;
var
  mCandidates: TArray<string>;
  mKey: string;
begin
  // Versionsneutral (Delphi 12 und 13): der erste Ort, den es gibt; sonst der erste Kandidat (Schlüssel fehlt).
  mCandidates := KeyCandidates(AInput);
  for mKey in mCandidates do
  begin
    if AInput.HasKey(mKey) then
    begin
      Exit(mKey);
    end;
  end;
  Result := mCandidates[0];
end;

/// <summary>Befund zu einem Ziel: gelesener bzw. Vorgabewert gegen ATarget.</summary>
function TargetFinding(const AInput: TDpccIdeCheckInput; const ATarget: TDpccIdeTarget): TDpccIdeFinding;
var
  mValue: TDpccIdeRegValue;
begin
  Result := Default(TDpccIdeFinding);
  Result.Caption := ATarget.Caption;
  Result.Key := ATarget.Key;
  Result.ValueName := ATarget.Name;
  Result.Reason := ATarget.Reason;
  Result.Expected := ATarget.Value;
  Result.Exists := AInput.TryGet(ATarget.Key, ATarget.Name, mValue);
  if Result.Exists then
  begin
    Result.Actual := mValue.Value;
  end;
  case ATarget.Kind of
    TDpccIdeValueKind.Flag:
      begin
        Result.Effective := SwitchText(not Result.Exists or FlagOf(mValue, True));
      end;
    TDpccIdeValueKind.Number:
      begin
        Result.Effective := '-1';
        if Result.Exists then
        begin
          Result.Effective := IntToStr(StrToIntDef(Trim(mValue.Value), -1));
        end;
      end;
  else
    begin
      Result.Effective := TDpccIdeCheck.cDelphiLspId;
      if Result.Exists and (Trim(mValue.Value) <> '') then
      begin
        Result.Effective := Trim(mValue.Value);
      end;
    end;
  end;
  if TDpccIdeContext.Matches(Result.Exists, mValue, ATarget.Value, ATarget.Kind) then
  begin
    Result.Severity := TDpccIdeSeverity.Ok;
  end
  else
  begin
    Result.Severity := TDpccIdeSeverity.Deviation;
  end;
end;

function NewTarget(const AKey, AName, AValue: string; AKind: TDpccIdeValueKind; ACaption,
  AReason: TIdeCheckText): TDpccIdeTarget;
begin
  Result.Key := AKey;
  Result.Name := AName;
  Result.Value := AValue;
  Result.Kind := AKind;
  Result.Caption := Txt(ACaption);
  Result.Reason := Txt(AReason);
end;

procedure AddFinding(var AResult: TDpccIdeCheckResult; const AFinding: TDpccIdeFinding);
begin
  AResult.Findings := AResult.Findings + [AFinding];
end;

/// <summary>Hinweis ohne Soll.</summary>
function HintFinding(const AKey, AName: string; ACaption: TIdeCheckText; const AActual, AReason: string):
  TDpccIdeFinding;
begin
  Result := Default(TDpccIdeFinding);
  Result.Caption := Txt(ACaption);
  Result.Key := AKey;
  Result.ValueName := AName;
  Result.Exists := True;
  Result.Actual := AActual;
  Result.Effective := AActual;
  Result.Reason := AReason;
  Result.Severity := TDpccIdeSeverity.Hint;
end;

class function TDpccIdeCheck.Evaluate(const AInput: TDpccIdeCheckInput): TDpccIdeCheckResult;
var
  mKey, mProviderText: string;
  mTarget: TDpccIdeTarget;
begin
  Result := Default(TDpccIdeCheckResult);
  Result.BaseKey := AInput.BaseKey;
  Result.ProviderId := Trim(AInput.ProviderId);
  Result.Provider := ProviderOf(AInput.ProviderId);
  if AInput.Dpcc.Enabled then
  begin
    Result.Mode := TDpccIdeMode.Dpcc;
  end
  else
  begin
    Result.Mode := TDpccIdeMode.Ide;
  end;
  mKey := ActiveKey(AInput);
  Result.ActiveKey := mKey;
  Result.ActiveKeyMissing := not AInput.HasKey(mKey);
  mProviderText := Result.ProviderId;
  if mProviderText = '' then
  begin
    mProviderText := Txt(TIdeCheckText.ProviderNameUnknown);
  end;
  case Result.Provider of
    TDpccIdeProvider.Dpcc:
      if PluginKeepsLsp(AInput.BaseKey) then
      begin
        // Delphi 12: dpcc als Anbieter ist nur ein Übergang, der Plan stellt ihn auf DelphiLSP zurück.
        AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider,
          mProviderText, Txt(TIdeCheckText.ReasonProviderDpccLsp)));
      end
      else
      begin
        AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider,
          mProviderText, Txt(TIdeCheckText.ReasonProviderDpcc)));
      end;
    TDpccIdeProvider.Other:
      AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider, mProviderText,
        Format(Txt(TIdeCheckText.ReasonProviderOther), [Result.ProviderId])));
    TDpccIdeProvider.Unknown:
      AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider, mProviderText,
        Txt(TIdeCheckText.ReasonProviderUnknown)));
  end;
  // Den geprüften Ort gibt es nicht: kein Fehler, die Regeln gelten mit den Vorgaben der IDE.
  if Result.ActiveKeyMissing then
  begin
    AddFinding(Result, HintFinding(mKey, '', TIdeCheckText.CaptionKey, Txt(TIdeCheckText.KeyMissing),
      Txt(TIdeCheckText.ReasonKeyMissing)));
  end;
  if Result.Mode = TDpccIdeMode.Dpcc then
  begin
    // Hauptschalter an: genau die Werte, die dpcc setzt (der Anbieter selbst steht oben bzw. in StatusText), an allen
    // Orten der Betriebsart dpcc.
    Result.CheckedKeys := DpccKeys(AInput);
    for mTarget in TDpccIdeContext.Targets(AInput) do
    begin
      if not SameText(mTarget.Key, cSourceOptionsKey) then
      begin
        AddFinding(Result, TargetFinding(AInput, mTarget));
      end;
    end;
    // Delphi 12: DelphiLSP bleibt Anbieter und liefert die Fehlermarkierung; nur geprüft, dpcc stellt sie nie.
    if PluginKeepsLsp(AInput.BaseKey) and
      (Result.Provider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
    begin
      AddFinding(Result, TargetFinding(AInput, NewTarget(cLspKey, cErrorInsight, 'True', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionErrorInsight, TIdeCheckText.ReasonErrorInsight)));
    end;
  end
  else if AInput.Dpcc.OperatingMode = TDpccOperatingMode.Server then
  begin
    // Betriebsart Server: genau die Werte, die dpcc für den Server setzt (am Ort von DelphiLSP); Error Insight nur
    // geprüft (dpcc.LspServer.exe liefert ohnehin keine Diagnosen, dpcc stellt den Wert nicht).
    Result.CheckedKeys := [cLspKey];
    for mTarget in TDpccIdeContext.ServerTargets(AInput) do
    begin
      AddFinding(Result, TargetFinding(AInput, mTarget));
    end;
    if Result.Provider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown] then
    begin
      AddFinding(Result, TargetFinding(AInput, NewTarget(cLspKey, cErrorInsight, 'True', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionErrorInsight, TIdeCheckText.ReasonErrorInsight)));
    end;
  end
  else
  begin
    // Betriebsart Aus: was DelphiLSP (bzw. der andere Anbieter) braucht; dpcc ändert hier nichts, nur Protokoll.
    Result.CheckedKeys := [mKey];
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoCodeCompletions, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoCompletions, TIdeCheckText.ReasonAutoCompletions)));
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoInvoke, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoInvoke, TIdeCheckText.ReasonAutoInvoke)));
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoCodeParameters, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoParameters, TIdeCheckText.ReasonAutoParameters)));
    // Error Insight liefert nur DelphiLSP; ohne Wert gilt die Vorgabe der IDE: an.
    if Result.Provider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown] then
    begin
      AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cErrorInsight, 'True', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionErrorInsight, TIdeCheckText.ReasonErrorInsight)));
    end;
  end;
end;

{ TDpccIdeContext }

/// <summary>Ziele der Betriebsart Plugin unter Delphi 12 (TDpccIdeCheck.PluginKeepsLsp): Der Anbieter bleibt
/// DelphiLSP (kein Anbieter-Ziel); an jedem Ort aus DpccKeys (dort nur der Satz von DelphiLSP) Auto Invoke und Auto
/// Code Parameters = False, damit DelphiLSP neben dpcc keine eigene Liste und keine eigene Parameterhilfe öffnet, Auto
/// Invoke Delay = -1 wie bisher; Help Insight, Declaration Information und ToolTip Watches wie in Delphi 13. Auto Code
/// Completions bleibt (Strg+Leertaste der IDE als zweiter Weg).</summary>
function KeepLspTargets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>;
var
  mKey: string;
begin
  Result := nil;
  for mKey in TDpccIdeCheck.DpccKeys(AInput) do
  begin
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoInvoke, 'False', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoInvoke, TIdeCheckText.ReasonAutoInvokeLsp)];
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoInvokeDelay, '-1', TDpccIdeValueKind.Number,
      TIdeCheckText.CaptionAutoInvokeDelay, TIdeCheckText.ReasonAutoInvokeDelay)];
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoCodeParameters, 'False', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoParameters, TIdeCheckText.ReasonAutoParametersLsp)];
    if AInput.Dpcc.HoverTooltip then
    begin
      Result := Result + [NewTarget(mKey, TDpccIdeCheck.cHelpInsight, 'False', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionHelpInsight, TIdeCheckText.ReasonHelpInsight)];
      Result := Result + [NewTarget(mKey, TDpccIdeCheck.cDeclarationInformation, 'False', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionDeclaration, TIdeCheckText.ReasonDeclaration)];
      if AInput.Dpcc.DebugHoverValues then
      begin
        Result := Result + [NewTarget(mKey, TDpccIdeCheck.cToolTipWatches, 'False', TDpccIdeValueKind.Flag,
          TIdeCheckText.CaptionTooltipWatches, TIdeCheckText.ReasonTooltipWatches)];
      end;
    end;
  end;
  Result := Result + [NewTarget(TDpccIdeCheck.cGlobalKey, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'False',
    TDpccIdeValueKind.Flag, TIdeCheckText.CaptionParameterInsight, TIdeCheckText.ReasonParameterInsight)];
end;

class function TDpccIdeContext.Targets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>;
var
  mKey: string;
begin
  // Delphi 12: Der Manager bleibt DelphiLSP; eigene Ziele (siehe Kopf der Unit).
  if TDpccIdeCheck.PluginKeepsLsp(AInput.BaseKey) then
  begin
    Exit(KeepLspTargets(AInput));
  end;
  Result := nil;
  Result := Result + [NewTarget(TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue,
    TDpccIdeCheck.cDpccId, TDpccIdeValueKind.Text, TIdeCheckText.CaptionProvider, TIdeCheckText.ReasonProvider)];
  // Je Ort der Betriebsart dpcc dieselben Schalter (jeder vorhandene, siehe Kopf der Unit).
  for mKey in TDpccIdeCheck.DpccKeys(AInput) do
  begin
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoCodeCompletions, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoCompletions, TIdeCheckText.ReasonAutoCompletions)];
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoInvoke, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoInvoke, TIdeCheckText.ReasonAutoInvoke)];
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoInvokeDelay, '-1', TDpccIdeValueKind.Number,
      TIdeCheckText.CaptionAutoInvokeDelay, TIdeCheckText.ReasonAutoInvokeDelay)];
    Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoCodeParameters, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoParameters, TIdeCheckText.ReasonAutoParameters)];
    if AInput.Dpcc.HoverTooltip then
    begin
      Result := Result + [NewTarget(mKey, TDpccIdeCheck.cHelpInsight, 'False', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionHelpInsight, TIdeCheckText.ReasonHelpInsight)];
      Result := Result + [NewTarget(mKey, TDpccIdeCheck.cDeclarationInformation, 'False', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionDeclaration, TIdeCheckText.ReasonDeclaration)];
      if AInput.Dpcc.DebugHoverValues then
      begin
        Result := Result + [NewTarget(mKey, TDpccIdeCheck.cToolTipWatches, 'False', TDpccIdeValueKind.Flag,
          TIdeCheckText.CaptionTooltipWatches, TIdeCheckText.ReasonTooltipWatches)];
      end;
    end;
  end;
  Result := Result + [NewTarget(TDpccIdeCheck.cGlobalKey, TDpccIdeCheck.cAutoInvokeOnParameterInsight, 'False',
    TDpccIdeValueKind.Flag, TIdeCheckText.CaptionParameterInsight, TIdeCheckText.ReasonParameterInsight)];
end;

class function TDpccIdeContext.ServerTargets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>;
var
  mKey: string;
begin
  // Nur der Ort von DelphiLSP: Den liest die IDE mit DelphiLSP als Anbieter (unter Delphi 12 und 13 gleich). Fehlt
  // der Schlüssel, gilt die Vorgabe der IDE (an); dann ist nichts zu schreiben und nichts anzulegen.
  mKey := TDpccIdeCheck.cLspKey;
  Result := nil;
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoCodeCompletions, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionAutoCompletions, TIdeCheckText.ReasonAutoCompletions)];
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoInvoke, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionAutoInvoke, TIdeCheckText.ReasonAutoInvoke)];
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cAutoCodeParameters, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionAutoParameters, TIdeCheckText.ReasonAutoParameters)];
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cDeclarationInformation, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionDeclaration, TIdeCheckText.ReasonServerDeclaration)];
  // Schritt 3b: Im Server-Betrieb zeigt die IDE ihre eigenen Tooltips; beide an, mit Merker und Rückweg wie die
  // übrigen (Plugin stellt sie am selben Ort auf False, der Merker behält den Wert vor dem ersten Eingriff).
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cHelpInsight, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionHelpInsight, TIdeCheckText.ReasonServerHelpInsight)];
  Result := Result + [NewTarget(mKey, TDpccIdeCheck.cToolTipWatches, 'True', TDpccIdeValueKind.Flag,
    TIdeCheckText.CaptionTooltipWatches, TIdeCheckText.ReasonServerTooltipWatches)];
end;

class function TDpccIdeContext.Matches(AExists: Boolean; const AValue: TDpccIdeRegValue; const ATarget: string;
  AKind: TDpccIdeValueKind): Boolean;
var
  mText: string;
begin
  case AKind of
    TDpccIdeValueKind.Flag:
      begin
        // Ohne Wert gilt die Vorgabe der IDE: an.
        Result := (not AExists or FlagOf(AValue, True)) = SameText(ATarget, 'True');
      end;
    TDpccIdeValueKind.Number:
      begin
        // Ohne Wert -1; alle Werte unter 0 heißen „aus“.
        mText := '-1';
        if AExists then
        begin
          mText := Trim(AValue.Value);
        end;
        if StrToIntDef(ATarget, 0) < 0 then
        begin
          Result := StrToIntDef(mText, -1) < 0;
        end
        else
        begin
          Result := StrToIntDef(mText, -1) = StrToIntDef(ATarget, 0);
        end;
      end;
  else
    begin
      // Anbieter: ohne Wert gilt die Vorgabe DelphiLSP.
      mText := TDpccIdeCheck.cDelphiLspId;
      if AExists and (Trim(AValue.Value) <> '') then
      begin
        mText := Trim(AValue.Value);
      end;
      Result := SameText(mText, Trim(ATarget));
    end;
  end;
end;

/// <summary>Art des Werts AKey\AName für den Vergleich beim Rückweg.</summary>
function KindOf(const AKey, AName: string): TDpccIdeValueKind;
begin
  if SameText(AName, TDpccIdeCheck.cAutoInvokeDelay) then
  begin
    Result := TDpccIdeValueKind.Number;
  end
  else if SameText(AKey, TDpccIdeCheck.cSourceOptionsKey) then
  begin
    Result := TDpccIdeValueKind.Text;
  end
  else
  begin
    Result := TDpccIdeValueKind.Flag;
  end;
end;

procedure AddWrite(var APlan: TDpccIdeContextPlan; const AKey, AName, AValue: string; ADelete: Boolean);
var
  mWrite: TDpccIdeWrite;
begin
  mWrite.Key := AKey;
  mWrite.Name := AName;
  mWrite.Delete := ADelete;
  mWrite.Value := AValue;
  APlan.Writes := APlan.Writes + [mWrite];
end;

function IsProviderValue(const AKey, AName: string): Boolean;
begin
  Result := SameText(AKey, TDpccIdeCheck.cSourceOptionsKey) and SameText(AName, TDpccIdeCheck.cProviderValue);
end;

/// <summary>Merker an einem Ort unter Code Insight, der nicht (mehr) zu DpccKeys gehört. Seit HI1 hängt das wie
/// DpccKeys nicht mehr von der Version ab: Ein Merker für Borland.EditOptions.Pascal ist unter 23.0 nur dann alt, wenn
/// es den Schlüssel nicht gibt; sonst gehört er zu den Orten, an denen dpcc jetzt schreibt, und wird nicht gegen das
/// neue Schreiben aufgeräumt.</summary>
function IsOrphan(const AInput: TDpccIdeCheckInput; const AMarker: TDpccIdeMarker): Boolean;
var
  mKey: string;
begin
  Result := False;
  if not AMarker.Key.StartsWith(TDpccIdeCheck.cCodeInsightRoot + '\', True) then
  begin
    Exit;
  end;
  for mKey in TDpccIdeCheck.DpccKeys(AInput) do
  begin
    if SameText(mKey, AMarker.Key) then
    begin
      Exit;
    end;
  end;
  Result := True;
end;

/// <summary>Rückweg eines Merkers: nur wenn der Wert noch so steht, wie dpcc ihn schrieb (nur zurückdrehen, was
/// dpcc selbst geändert hat). Immer an seinem eigenen Ort: Ein alter Merker (IsOrphan) wirkt nie auf einen anderen
/// Ort, er räumt nur seinen auf (CleanedNames) und entfällt.</summary>
procedure Restore(var APlan: TDpccIdeContextPlan; const AInput: TDpccIdeCheckInput; const AMarker: TDpccIdeMarker);
var
  mValue: TDpccIdeRegValue;
begin
  if AInput.TryGet(AMarker.Key, AMarker.Name, mValue) and
    TDpccIdeContext.Matches(True, mValue, AMarker.Written, KindOf(AMarker.Key, AMarker.Name)) then
  begin
    if AMarker.OriginalExists then
    begin
      AddWrite(APlan, AMarker.Key, AMarker.Name, AMarker.Original, False);
    end
    else
    begin
      AddWrite(APlan, AMarker.Key, AMarker.Name, '', True);
    end;
    if IsOrphan(AInput, AMarker) then
    begin
      AddName(APlan.CleanedNames, AMarker.Name);
    end
    else
    begin
      AddName(APlan.RestoredNames, AMarker.Name);
    end;
    if IsProviderValue(AMarker.Key, AMarker.Name) then
    begin
      APlan.ProviderAfter := AMarker.Original;
      APlan.ProviderChanged := True;
    end;
  end
  else
  begin
    // Seit dpcc fremd geändert (Nutzer oder IDE): Der Wert bleibt.
    AddName(APlan.KeptNames, AMarker.Name);
  end;
  AddName(APlan.MarkerDeletes, AMarker.StoreName);
end;

/// <summary>Hat dpcc laut AMarker genau den Wert von ATarget geschrieben?</summary>
function WrittenMatches(const AMarker: TDpccIdeMarker; const ATarget: TDpccIdeTarget): Boolean;
var
  mWritten: TDpccIdeRegValue;
begin
  mWritten := Default(TDpccIdeRegValue);
  mWritten.Key := AMarker.Key;
  mWritten.Name := AMarker.Name;
  mWritten.Value := AMarker.Written;
  Result := TDpccIdeContext.Matches(True, mWritten, ATarget.Value, ATarget.Kind);
end;

/// <summary>Ziel setzen, wenn es nicht schon passt; der Merker behält den Wert vor der ersten Änderung durch dpcc,
/// auch wenn dpcc den Wert in einer anderen Betriebsart gesetzt hatte (Wechsel zwischen dpcc und Server). Steht der
/// Wert schon richtig, nennt aber ein Merker einen anderen geschriebenen Wert (dpcc hatte ihn in der anderen
/// Betriebsart gesetzt, seither hat die IDE ihn so zurückgeschrieben), gilt der Merker danach für das Ziel; sonst
/// hielte der Rückweg den Wert für fremd geändert und ließe ihn stehen.</summary>
procedure Ensure(var APlan: TDpccIdeContextPlan; const AInput: TDpccIdeCheckInput; const ATarget: TDpccIdeTarget);
var
  mValue: TDpccIdeRegValue;
  mExists, mHasOld: Boolean;
  mMarker, mOld: TDpccIdeMarker;
begin
  mExists := AInput.TryGet(ATarget.Key, ATarget.Name, mValue);
  mHasOld := AInput.TryGetMarker(ATarget.Key, ATarget.Name, mOld);
  if TDpccIdeContext.Matches(mExists, mValue, ATarget.Value, ATarget.Kind) then
  begin
    if not mHasOld or WrittenMatches(mOld, ATarget) then
    begin
      Exit;
    end;
  end
  else
  begin
    AddWrite(APlan, ATarget.Key, ATarget.Name, ATarget.Value, False);
    AddName(APlan.SetNames, ATarget.Name);
  end;
  mMarker := Default(TDpccIdeMarker);
  mMarker.Key := ATarget.Key;
  mMarker.Name := ATarget.Name;
  mMarker.Written := ATarget.Value;
  mMarker.StoreName := TDpccIdeContext.MarkerName(AInput.BaseKey, ATarget.Key, ATarget.Name);
  if mHasOld then
  begin
    // Schon einmal von dpcc gesetzt und seither geändert: der Wert vor der ersten Änderung bleibt der Rückweg.
    mMarker.OriginalExists := mOld.OriginalExists;
    mMarker.Original := mOld.Original;
    // Ein älterer Merker (DWORD) hat einen anderen Namen: durch den neuen ersetzen.
    if not SameText(mOld.StoreName, mMarker.StoreName) then
    begin
      AddName(APlan.MarkerDeletes, mOld.StoreName);
    end;
  end
  else
  begin
    mMarker.OriginalExists := mExists;
    mMarker.Original := mValue.Value;
  end;
  APlan.MarkerWrites := APlan.MarkerWrites + [mMarker];
end;

function IsTarget(const ATargets: TArray<TDpccIdeTarget>; const AKey, AName: string): Boolean;
var
  mTarget: TDpccIdeTarget;
begin
  for mTarget in ATargets do
  begin
    if SameText(mTarget.Key, AKey) and SameText(mTarget.Name, AName) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

class function TDpccIdeContext.SwitchedNowNotice(const APlan: TDpccIdeContextPlan;
  AOriginalLspRunning: Boolean): string;
var
  mOptions: string;
begin
  Result := '';
  if (APlan.OperatingMode = TDpccOperatingMode.Server) and AOriginalLspRunning then
  begin
    Result := Txt(TIdeCheckText.NoticeServerNextStart);
  end;
  if (APlan.OperatingMode = TDpccOperatingMode.Server) and (Length(APlan.SetNames) > 0) then
  begin
    mOptions := Format(Txt(TIdeCheckText.NoticeServerOptions), [string.Join(', ', APlan.SetNames)]);
    if Result = '' then
    begin
      Result := mOptions;
    end
    else
    begin
      Result := Result + ' ' + mOptions;
    end;
  end;
end;

class function TDpccIdeContext.ModeTrigger(AMode: TDpccOperatingMode): TDpccIdeContextTrigger;
begin
  case AMode of
    TDpccOperatingMode.Plugin:
      Result := TDpccIdeContextTrigger.MasterOn;
    TDpccOperatingMode.Server:
      Result := TDpccIdeContextTrigger.ServerOn;
  else
    Result := TDpccIdeContextTrigger.MasterOff;
  end;
end;

class function TDpccIdeContext.Plan(const AInput: TDpccIdeCheckInput;
  ATrigger: TDpccIdeContextTrigger): TDpccIdeContextPlan;
begin
  Result := Plan(AInput, ATrigger, AInput.Dpcc.OperatingMode);
end;

/// <summary>Der Plan für ATrigger aus Werten und Merkern von AInput, ohne die Überführung des Altbestands (die
/// ergänzt TDpccIdeContext.Plan davor).</summary>
function PlanFor(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger;
  AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan;
var
  mTargets: TArray<TDpccIdeTarget>;
  mTarget: TDpccIdeTarget;
  mMarker, mProviderMarker: TDpccIdeMarker;
  mBack, mOptionsNotice: string;
  mHasProviderMarker, mExplicitBack, mKeepsLsp: Boolean;
  mProvider: TDpccIdeProvider;
begin
  Result := Default(TDpccIdeContextPlan);
  Result.Trigger := ATrigger;
  Result.ProviderBefore := Trim(AInput.ProviderId);
  Result.ProviderAfter := Result.ProviderBefore;
  mProvider := TDpccIdeCheck.ProviderOf(AInput.ProviderId);
  // Delphi 12: Betriebsart Plugin ohne Managerwechsel (siehe Kopf der Unit).
  mKeepsLsp := TDpccIdeCheck.PluginKeepsLsp(AInput.BaseKey);
  case ATrigger of
    TDpccIdeContextTrigger.MasterOn:
      begin
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Plugin;
      end;
    TDpccIdeContextTrigger.MasterOff:
      begin
        Result.Mode := TDpccIdeMode.Ide;
        Result.OperatingMode := TDpccOperatingMode.Off;
      end;
    TDpccIdeContextTrigger.ServerOn:
      begin
        // Wie Aus (eigene Code-Insight-Schalter zurück), dazu die Umleitung auf dpcc.LspServer.exe; der Anbieter muss
        // DelphiLSP sein, sonst startet die IDE gar kein DelphiLSP.exe.
        Result.Mode := TDpccIdeMode.Ide;
        Result.OperatingMode := TDpccOperatingMode.Server;
      end;
  else
    begin
      // Beim Start entscheidet der gewählte Anbieter: dpcc → Plugin. DelphiLSP (oder ohne Wert, Vorgabe der IDE)
      // lässt eine gespeicherte Betriebsart Server stehen; sonst Aus (wie früher „Hauptschalter aus“).
      if mProvider = TDpccIdeProvider.Dpcc then
      begin
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Plugin;
      end
      else if mKeepsLsp and (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Plugin) and
        (mProvider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
      begin
        // Delphi 12: DelphiLSP ist in der Betriebsart Plugin der Normalfall, kein Grund für Aus.
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Plugin;
      end
      else
      begin
        Result.Mode := TDpccIdeMode.Ide;
        Result.OperatingMode := TDpccOperatingMode.Off;
        if (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Server) and
          (mProvider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
        begin
          Result.OperatingMode := TDpccOperatingMode.Server;
        end;
      end;
    end;
  end;
  Result.Enabled := Result.Mode = TDpccIdeMode.Dpcc;
  Result.EnabledChanged := Result.Enabled <> AInput.Dpcc.Enabled;
  Result.OperatingModeChanged := Result.OperatingMode <> AInput.Dpcc.OperatingMode;
  mHasProviderMarker := AInput.TryGetMarker(TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue,
    mProviderMarker);
  if Result.Mode = TDpccIdeMode.Dpcc then
  begin
    Result.KeepsLsp := mKeepsLsp;
    // Die Schalter nach den dpcc-Einstellungen (Targets hängt nicht vom Hauptschalter ab), an den Orten von DpccKeys.
    mTargets := TDpccIdeContext.Targets(AInput);
    for mTarget in mTargets do
    begin
      Ensure(Result, AInput, mTarget);
    end;
    // Was dpcc gesetzt hatte und jetzt nicht mehr braucht (etwa Tooltip aus), zurückdrehen. Delphi 12: Ein Merker
    // „Anbieter = dpcc“ wird nicht zurückgedreht (sein Wert davor kann ein anderer Anbieter sein), er entfällt; den
    // Anbieter stellt der Plan unten ausdrücklich auf DelphiLSP.
    for mMarker in AInput.Markers do
    begin
      if mKeepsLsp and IsProviderValue(mMarker.Key, mMarker.Name) then
      begin
        AddName(Result.MarkerDeletes, mMarker.StoreName);
      end
      else if not IsTarget(mTargets, mMarker.Key, mMarker.Name) then
      begin
        Restore(Result, AInput, mMarker);
      end;
    end;
    if mKeepsLsp then
    begin
      // Anbieter dpcc (Altbestand, Wahl im Dialog der IDE) oder ein anderer (Plugin mit OK): zurück auf DelphiLSP,
      // ohne Merker (wie Server mit OK); ohne Wert (Vorgabe der IDE) und mit DelphiLSP nichts.
      if mProvider in [TDpccIdeProvider.Dpcc, TDpccIdeProvider.Other] then
      begin
        AddWrite(Result, TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId,
          False);
        AddName(Result.RestoredNames, TDpccIdeCheck.cProviderValue);
        Result.ProviderAfter := TDpccIdeCheck.cDelphiLspId;
        Result.ProviderChanged := True;
        Result.Notice := Txt(TIdeCheckText.NoticePluginKeepsLsp);
      end
      else if (ATrigger = TDpccIdeContextTrigger.MasterOn) and
        (Length(Result.SetNames) + Length(Result.RestoredNames) > 0) then
      begin
        // Plugin mit OK: Bis zum Neustart öffnet DelphiLSP seine eigene Liste weiter (Optionen beim Start gelesen).
        Result.Notice := Format(Txt(TIdeCheckText.NoticeKeepLspOptions),
          [string.Join(', ', Result.SetNames + Result.RestoredNames)]);
      end;
      Exit;
    end;
    if not SameText(Result.ProviderBefore, TDpccIdeCheck.cDpccId) then
    begin
      Result.ProviderAfter := TDpccIdeCheck.cDpccId;
      Result.ProviderChanged := True;
      Result.Notice := Txt(TIdeCheckText.NoticeSwitchedToDpcc);
    end;
    Exit;
  end;
  // Betriebsart IDE: alles zurückdrehen, was dpcc selbst geändert hat (nur, was noch so steht), in der Betriebsart
  // Server außer den Code-Insight-Optionen für den Server (ServerTargets, siehe unten). Hauptschalter
  // ausdrücklich aus, während dpcc Anbieter ist: Der Anbieter geht in jedem Fall zurück (gemerkter Wert, sonst
  // DelphiLSP), auch wenn der Nutzer dpcc in den Optionen der IDE selbst gewählt hatte.
  // Betriebsart Server mit OK: Der Anbieter wird in jedem Fall DelphiLSP (auch aus einem anderen Anbieter), nicht der
  // gemerkte Wert.
  mExplicitBack := ((ATrigger = TDpccIdeContextTrigger.MasterOff) and (mProvider = TDpccIdeProvider.Dpcc)) or
    ((ATrigger = TDpccIdeContextTrigger.ServerOn) and (mProvider in [TDpccIdeProvider.Dpcc, TDpccIdeProvider.Other]));
  // Betriebsart Server: die Code-Insight-Optionen, ohne die die IDE dpcc.LspServer.exe nicht fragt, wie in der
  // Betriebsart dpcc setzen (Ensure: Merker mit dem Wert vor dem ersten Eingriff, auch über den Wechsel hinweg). In
  // der Betriebsart Aus bleibt mTargets leer: alles zurück wie bisher.
  mTargets := nil;
  if Result.OperatingMode = TDpccOperatingMode.Server then
  begin
    mTargets := TDpccIdeContext.ServerTargets(AInput);
    for mTarget in mTargets do
    begin
      Ensure(Result, AInput, mTarget);
    end;
  end;
  for mMarker in AInput.Markers do
  begin
    if mExplicitBack and IsProviderValue(mMarker.Key, mMarker.Name) then
    begin
      AddName(Result.MarkerDeletes, mMarker.StoreName);
    end
    else if not IsTarget(mTargets, mMarker.Key, mMarker.Name) then
    begin
      // Braucht die Betriebsart nicht (mehr): zurück, soweit es noch so steht, wie dpcc es schrieb.
      Restore(Result, AInput, mMarker);
    end;
    // Sonst ein Ziel der Betriebsart Server: Der Merker bleibt (Ensure hat ihn falls nötig angepasst); nicht erst
    // zurückdrehen und neu setzen, sonst würde ein Zwischenstand zum Wert davor.
  end;
  if mExplicitBack then
  begin
    mBack := TDpccIdeCheck.cDelphiLspId;
    if (ATrigger = TDpccIdeContextTrigger.MasterOff) and mHasProviderMarker and mProviderMarker.OriginalExists and
      (Trim(mProviderMarker.Original) <> '') and
      (TDpccIdeCheck.ProviderOf(mProviderMarker.Original) <> TDpccIdeProvider.Dpcc) then
    begin
      mBack := Trim(mProviderMarker.Original);
    end;
    AddWrite(Result, TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue, mBack, False);
    AddName(Result.RestoredNames, TDpccIdeCheck.cProviderValue);
    Result.ProviderAfter := mBack;
    Result.ProviderChanged := True;
  end;
  if Result.ProviderChanged and (Result.OperatingMode = TDpccOperatingMode.Server) and
    (TDpccIdeCheck.ProviderOf(Result.ProviderAfter) = TDpccIdeProvider.DelphiLsp) then
  begin
    Result.Notice := Txt(TIdeCheckText.NoticeServerRestart);
  end
  else if Result.ProviderChanged then
  begin
    Result.Notice := Format(Txt(TIdeCheckText.NoticeSwitchedToIde),
      [ProviderName(TDpccIdeCheck.ProviderOf(Result.ProviderAfter), Result.ProviderAfter)]);
  end
  else if (ATrigger = TDpccIdeContextTrigger.ServerOn) and (AModeBefore <> TDpccOperatingMode.Server) then
  begin
    // Schon im LSP-Betrieb: Die Umleitung greift beim nächsten Serverstart der IDE, ohne Neustart von Delphi.
    Result.Notice := Txt(TIdeCheckText.NoticeServerNextStart);
  end
  else if (ATrigger = TDpccIdeContextTrigger.MasterOff) and (AModeBefore = TDpccOperatingMode.Server) then
  begin
    Result.Notice := Txt(TIdeCheckText.NoticeOffNextStart);
  end
  else if (ATrigger = TDpccIdeContextTrigger.Start) and
    (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Server) and (mProvider = TDpccIdeProvider.Other) then
  begin
    Result.Notice := Format(Txt(TIdeCheckText.NoticeServerOtherProvider), [Result.ProviderBefore]);
  end
  else if (ATrigger = TDpccIdeContextTrigger.Start) and mHasProviderMarker and
    SameText(mProviderMarker.Written, TDpccIdeCheck.cDpccId) and AInput.Dpcc.Enabled then
  begin
    // dpcc hatte den Anbieter gesetzt; beim Start ist er es nicht mehr.
    Result.Notice := Txt(TIdeCheckText.NoticeProviderLost);
  end;
  // Code-Insight-Optionen für den Server gesetzt: Die IDE liest sie erst beim nächsten Start von Delphi, auch wenn die
  // Umleitung schon beim nächsten Serverstart greift.
  if (Result.OperatingMode = TDpccOperatingMode.Server) and (Length(Result.SetNames) > 0) then
  begin
    mOptionsNotice := Format(Txt(TIdeCheckText.NoticeServerOptions), [string.Join(', ', Result.SetNames)]);
    if Result.Notice = '' then
    begin
      Result.Notice := mOptionsNotice;
    end
    else
    begin
      Result.Notice := Result.Notice + ' ' + mOptionsNotice;
    end;
  end;
end;

/// <summary>Altbestand (Schritt 3b, siehe Kopf der Unit): je ein Merker „False, davor True“ für Help Insight und
/// ToolTip Watches an jedem Ort von dpcc (DpccKeys und der Ort von DelphiLSP), an dem der Wert ohne Merker auf False
/// steht. Ein fehlender Wert gilt ohnehin als an; ein vorhandener Merker (auch ein älterer DWORD-Merker) sagt schon,
/// was davor stand.</summary>
function LegacyTooltipMarkers(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeMarker>;
const
  cNames: array[0..1] of string = (TDpccIdeCheck.cHelpInsight, TDpccIdeCheck.cToolTipWatches);
var
  mKeys: TArray<string>;
  mKey, mName: string;
  mValue: TDpccIdeRegValue;
  mKnown, mMarker: TDpccIdeMarker;
begin
  Result := nil;
  mKeys := TDpccIdeCheck.DpccKeys(AInput);
  AddName(mKeys, TDpccIdeCheck.cLspKey);
  for mKey in mKeys do
  begin
    for mName in cNames do
    begin
      if not AInput.TryGet(mKey, mName, mValue) or FlagOf(mValue, True) or
        AInput.TryGetMarker(mKey, mName, mKnown) then
      begin
        Continue;
      end;
      mMarker := Default(TDpccIdeMarker);
      mMarker.Key := mKey;
      mMarker.Name := mName;
      mMarker.Written := 'False';
      mMarker.OriginalExists := True;
      mMarker.Original := 'True';
      mMarker.StoreName := TDpccIdeContext.MarkerName(AInput.BaseKey, mKey, mName);
      Result := Result + [mMarker];
    end;
  end;
end;

class function TDpccIdeContext.Plan(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger;
  AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan;
var
  mInput: TDpccIdeCheckInput;
  mLegacy: TArray<TDpccIdeMarker>;
  mMarker, mWritten: TDpccIdeMarker;
  mIndex: Integer;
  mHandled: Boolean;
begin
  Result := PlanFor(AInput, ATrigger, AModeBefore);
  // Altbestand: nur solange die Überführung aussteht und nur in den Betriebsarten Plugin und Server; Aus lässt sie
  // offen. Ohne Version im Basisschlüssel hätte ein Merker keinen Namen.
  if not AInput.Dpcc.LegacyTooltipPending or (Result.OperatingMode = TDpccOperatingMode.Off) or
    (TDpccCodeInsightKeys.ScopeText(AInput.BaseKey) = '') then
  begin
    Exit;
  end;
  mLegacy := LegacyTooltipMarkers(AInput);
  if Length(mLegacy) > 0 then
  begin
    // Mit den ergänzten Merkern planen wie sonst: Ein Ziel, das schon passt, bleibt stehen (Plugin), ein anderes Ziel
    // wird gesetzt und behält True als Wert davor (Server), und was die Betriebsart nicht braucht, geht zurück.
    mInput := AInput;
    mInput.Markers := AInput.Markers + mLegacy;
    Result := PlanFor(mInput, ATrigger, AModeBefore);
    for mMarker in mLegacy do
    begin
      AddName(Result.LegacyNames, mMarker.Name);
      mHandled := False;
      // Zurückgedreht: Der ergänzte Merker stand nie in der Registry, also ist auch keiner zu löschen.
      for mIndex := High(Result.MarkerDeletes) downto 0 do
      begin
        if SameText(Result.MarkerDeletes[mIndex], mMarker.StoreName) then
        begin
          Delete(Result.MarkerDeletes, mIndex, 1);
          mHandled := True;
        end;
      end;
      // Vom Plan mit neuem Wert geschrieben: Dessen Merker gilt (er trägt True als Wert davor).
      for mWritten in Result.MarkerWrites do
      begin
        if SameText(mWritten.StoreName, mMarker.StoreName) then
        begin
          mHandled := True;
        end;
      end;
      if not mHandled then
      begin
        Result.MarkerWrites := Result.MarkerWrites + [mMarker];
      end;
    end;
  end;
  Result.LegacyTooltipDone := True;
end;

class procedure TDpccIdeContext.TrackUndos(var AUndos: TArray<TDpccIdeUndo>; const AInput: TDpccIdeCheckInput;
  const APlan: TDpccIdeContextPlan);

  procedure Drop(const AKey, AName: string);
  var
    mIndex: Integer;
  begin
    for mIndex := High(AUndos) downto 0 do
    begin
      if SameText(AUndos[mIndex].Write.Key, AKey) and SameText(AUndos[mIndex].Write.Name, AName) then
      begin
        Delete(AUndos, mIndex, 1);
      end;
    end;
  end;

var
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mUndo: TDpccIdeUndo;
  mValue: TDpccIdeRegValue;
  mOwned: Boolean;
begin
  for mWrite in APlan.Writes do
  begin
    Drop(mWrite.Key, mWrite.Name);
    // Mit Merker gehört der Wert dpcc: Den stellt der Plan beim Beenden ohnehin wieder her.
    mOwned := False;
    for mMarker in APlan.MarkerWrites do
    begin
      if SameText(mMarker.Key, mWrite.Key) and SameText(mMarker.Name, mWrite.Name) then
      begin
        mOwned := True;
        Break;
      end;
    end;
    if mOwned then
    begin
      Continue;
    end;
    mUndo := Default(TDpccIdeUndo);
    mUndo.Write := mWrite;
    mUndo.ReplacedExists := AInput.TryGet(mWrite.Key, mWrite.Name, mValue);
    if mUndo.ReplacedExists then
    begin
      mUndo.Replaced := mValue.Value;
    end;
    AUndos := AUndos + [mUndo];
  end;
  for mMarker in APlan.MarkerWrites do
  begin
    Drop(mMarker.Key, mMarker.Name);
  end;
end;

class function TDpccIdeContext.ExitRepairs(const AInput: TDpccIdeCheckInput;
  const AUndos: TArray<TDpccIdeUndo>): TArray<TDpccIdeWrite>;
var
  mUndo: TDpccIdeUndo;
  mValue: TDpccIdeRegValue;
  mExists: Boolean;
begin
  Result := nil;
  for mUndo in AUndos do
  begin
    mExists := AInput.TryGet(mUndo.Write.Key, mUndo.Write.Name, mValue);
    // Nur wenn wieder der Wert von vor dem Rückweg steht (die IDE hat ihren Speicher zurückgeschrieben).
    if not mExists or not mUndo.ReplacedExists then
    begin
      Continue;
    end;
    if Matches(True, mValue, mUndo.Replaced, KindOf(mUndo.Write.Key, mUndo.Write.Name)) and
      not (not mUndo.Write.Delete and Matches(True, mValue, mUndo.Write.Value,
      KindOf(mUndo.Write.Key, mUndo.Write.Name))) then
    begin
      Result := Result + [mUndo.Write];
    end;
  end;
end;

class function TDpccIdeContext.FeatureCopies(const AInput: TDpccIdeCheckInput;
  AMode: TDpccOperatingMode): TArray<TDpccIdeWrite>;
var
  mName: string;
  mValue, mExisting: TDpccIdeRegValue;
  mWrite: TDpccIdeWrite;
begin
  Result := nil;
  // Delphi 12 liest für dpcc keinen Satz der Registry (gemessen am 28.11.2026): dort wäre jedes Schreiben wirkungslos.
  if (AMode <> TDpccOperatingMode.Plugin) or
    (TDpccCodeInsightKeys.MajorVersion(AInput.BaseKey) < cFeatureCopyVersion) or
    not AInput.HasKey(TDpccIdeCheck.cPascalKey) then
  begin
    Exit;
  end;
  for mName in TDpccIdeCheck.FeatureValueNames do
  begin
    // Nur in eine Lücke: Ein vorhandener Wert gehört dem Nutzer (oder der IDE), auch wenn er von DelphiLSP abweicht.
    if AInput.TryGet(TDpccIdeCheck.cPascalKey, mName, mExisting) or
      not AInput.TryGet(TDpccIdeCheck.cLspKey, mName, mValue) then
    begin
      Continue;
    end;
    mWrite := Default(TDpccIdeWrite);
    mWrite.Key := TDpccIdeCheck.cPascalKey;
    mWrite.Name := mName;
    mWrite.Value := mValue.Value;
    Result := Result + [mWrite];
  end;
end;

class function TDpccIdeContext.MarkerName(const ABaseKey, AKey, AName: string): string;
begin
  // Im Standardprofil unverändert "IdeSet 23.0 …" (vorhandene Merker gelten weiter); mit eigenem Profil (bds -r)
  // "IdeSet <Profil> 23.0 …", damit sich die Profile einer Version ihre Merker nicht gegenseitig nehmen.
  Result := cMarkerPrefix + TDpccCodeInsightKeys.ScopeText(ABaseKey) + ' ' + AKey + '\' + AName;
end;

class function TDpccIdeContext.EncodeMarker(const AMarker: TDpccIdeMarker): string;
begin
  Result := AMarker.Written + #9;
  if AMarker.OriginalExists then
  begin
    Result := Result + '=' + AMarker.Original;
  end
  else
  begin
    Result := Result + '-';
  end;
end;

class function TDpccIdeContext.DecodeMarker(const ABaseKey, AStoreName, AText: string;
  out AMarker: TDpccIdeMarker): Boolean;
var
  mVersion, mPrefix, mPath, mRest: string;
  mSlash, mTab: Integer;
begin
  AMarker := Default(TDpccIdeMarker);
  Result := False;
  mVersion := TDpccCodeInsightKeys.ScopeText(ABaseKey);
  mPrefix := cMarkerPrefix + mVersion + ' ';
  if (mVersion = '') or not AStoreName.StartsWith(mPrefix, True) then
  begin
    Exit;
  end;
  mPath := AStoreName.Substring(mPrefix.Length);
  mSlash := mPath.LastIndexOf('\');
  mTab := AText.IndexOf(#9);
  if (mSlash <= 0) or (mSlash = mPath.Length - 1) or (mTab < 0) then
  begin
    Exit;
  end;
  mRest := AText.Substring(mTab + 1);
  if mRest.StartsWith('=') then
  begin
    AMarker.OriginalExists := True;
    AMarker.Original := mRest.Substring(1);
  end
  else if mRest = '-' then
  begin
    AMarker.OriginalExists := False;
  end
  else
  begin
    Exit;
  end;
  AMarker.Key := mPath.Substring(0, mSlash);
  AMarker.Name := mPath.Substring(mSlash + 1);
  AMarker.Written := AText.Substring(0, mTab);
  AMarker.StoreName := AStoreName;
  Result := True;
end;

class function TDpccIdeContext.DecodeLegacyMarker(const ABaseKey, AStoreName: string; AValue: Int64;
  out AMarker: TDpccIdeMarker): Boolean;
const
  cHelp = 'IdeHelpInsightDisabled';
  cWatches = 'IdeTooltipWatchesDisabled';
var
  mBase, mValueName, mPrefix, mSubKey: string;
begin
  AMarker := Default(TDpccIdeMarker);
  Result := False;
  // Ältere Merker stammen aus der Zeit vor den Profilen: Sie gehören zum Standardprofil.
  if (AValue = 0) or not TDpccCodeInsightKeys.IsDefaultProfile(ABaseKey) then
  begin
    Exit;
  end;
  if AStoreName.StartsWith(cHelp, True) then
  begin
    mBase := cHelp;
    mValueName := TDpccIdeCheck.cHelpInsight;
  end
  else if AStoreName.StartsWith(cWatches, True) then
  begin
    mBase := cWatches;
    mValueName := TDpccIdeCheck.cToolTipWatches;
  end
  else
  begin
    Exit;
  end;
  if AStoreName.Length = mBase.Length then
  begin
    // Merker vor #1246: ohne Version und Ort, nur ab Delphi 13 und nur am Ort von DelphiLSP.
    if not TDpccCodeInsightKeys.UsesLegacyMarker(ABaseKey, TDpccCodeInsightKeys.cProviderKey) then
    begin
      Exit;
    end;
    mSubKey := TDpccCodeInsightKeys.cProviderKey;
  end
  else
  begin
    mPrefix := mBase + ' ' + TDpccCodeInsightKeys.VersionText(ABaseKey) + ' ';
    if (TDpccCodeInsightKeys.VersionText(ABaseKey) = '') or not AStoreName.StartsWith(mPrefix, True) then
    begin
      Exit;
    end;
    mSubKey := AStoreName.Substring(mPrefix.Length);
    if mSubKey = '' then
    begin
      Exit;
    end;
  end;
  AMarker.Key := TDpccIdeCheck.cCodeInsightRoot + '\' + mSubKey;
  AMarker.Name := mValueName;
  AMarker.Written := 'False';
  AMarker.OriginalExists := True;
  AMarker.Original := 'True';
  AMarker.StoreName := AStoreName;
  Result := True;
end;

class function TDpccIdeContext.StatusText(const AInput: TDpccIdeCheckInput): string;
begin
  Result := StatusText(AInput, AInput.Dpcc.OperatingMode);
end;

class function TDpccIdeContext.StartNotice(const APlan: TDpccIdeContextPlan; const ABaseKey: string): string;
var
  mNames: TArray<string>;
  mName: string;
begin
  Result := '';
  // Delphi 13 und unbekannte Versionen: wie bisher nur der Hinweis des Plans.
  if not TDpccModeState.SwitchNeedsRestart(ABaseKey) then
  begin
    Exit;
  end;
  mNames := nil;
  // Betriebsart Server: Was der Plan für den Server einschaltet, nennt sein Hinweis schon (NoticeServerOptions).
  if APlan.OperatingMode <> TDpccOperatingMode.Server then
  begin
    for mName in APlan.SetNames do
    begin
      AddName(mNames, mName);
    end;
  end;
  for mName in APlan.RestoredNames do
  begin
    // Der Anbieter hat seinen eigenen Hinweis (wirkt nach dem Neustart).
    if not (APlan.ProviderChanged and SameText(mName, TDpccIdeCheck.cProviderValue)) then
    begin
      AddName(mNames, mName);
    end;
  end;
  if Length(mNames) = 0 then
  begin
    Exit;
  end;
  Result := Format(Txt(TIdeCheckText.NoticeKeepLspOptions), [string.Join(', ', mNames)]);
  // Plugin mit OK bzw. erster Start in der Betriebsart Plugin: Der Hinweis des Plans ist schon genau diese Zeile.
  if Result = APlan.Notice then
  begin
    Result := '';
  end;
end;

class function TDpccIdeContext.StatusText(const AInput: TDpccIdeCheckInput; AEffective: TDpccOperatingMode): string;
var
  mLines: TStringList;
  mResult: TDpccIdeCheckResult;
  mProvider, mRunning: TDpccIdeProvider;
  mSet: TArray<string>;
  mMarker: TDpccIdeMarker;
  mKeepsLsp: Boolean;
  mPending: string;
begin
  mProvider := TDpccIdeCheck.ProviderOf(AInput.ProviderId);
  // Anbieter der laufenden IDE: Den umgestellten Wert in der Registry liest sie erst beim nächsten Start.
  mRunning := mProvider;
  if Trim(AInput.RunningProviderId) <> '' then
  begin
    mRunning := TDpccIdeCheck.ProviderOf(AInput.RunningProviderId);
  end;
  mResult := TDpccIdeCheck.Evaluate(AInput);
  mLines := TStringList.Create;
  try
    // Erste Zeile nach der gespeicherten Betriebsart, mit dem Anbieter, der in der Registry steht.
    mKeepsLsp := TDpccIdeCheck.PluginKeepsLsp(AInput.BaseKey);
    // Delphi 12, Wechsel steht aus: Die gewählte Betriebsart gilt noch nicht; die Zeile sagt, was bis zum Neustart
    // gilt, statt die gewählte als wirksam zu beschreiben.
    mPending := TDpccModeState.SwitchHint(AInput.Dpcc.OperatingMode, AEffective, AInput.BaseKey);
    if mPending <> '' then
    begin
      mLines.Add(mPending);
    end
    else
    begin
      case AInput.Dpcc.OperatingMode of
        TDpccOperatingMode.Plugin:
          if mKeepsLsp then
          begin
            // Delphi 12: DelphiLSP als Anbieter ist in der Betriebsart Plugin so vorgesehen, keine Abweichung.
            if Trim(AInput.ProviderId) = '' then
            begin
              mLines.Add(Format(Txt(TIdeCheckText.StatusModePluginLsp), [Txt(TIdeCheckText.ProviderNameUnknown)]));
            end
            else
            begin
              mLines.Add(Format(Txt(TIdeCheckText.StatusModePluginLsp), [Trim(AInput.ProviderId)]));
            end;
          end
          else
          begin
            mLines.Add(Format(Txt(TIdeCheckText.StatusModeDpcc), [Trim(AInput.ProviderId)]));
          end;
        TDpccOperatingMode.Server:
          mLines.Add(Format(Txt(TIdeCheckText.StatusModeServer),
            [ProviderName(mProvider, Trim(AInput.ProviderId))]));
      else
        mLines.Add(Format(Txt(TIdeCheckText.StatusModeIde), [ProviderName(mProvider, Trim(AInput.ProviderId))]));
      end;
    end;
    // Betriebsart und Anbieter der laufenden IDE passen nicht zusammen: Der Wechsel wirkt erst nach dem Neustart.
    // Delphi 12 Plugin: Nur ein anderer laufender Anbieter als DelphiLSP wartet auf den Neustart.
    if mKeepsLsp and (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Plugin) then
    begin
      if not (mRunning in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
      begin
        mLines.Add(Format(Txt(TIdeCheckText.StatusPendingIde),
          [ProviderName(TDpccIdeCheck.ProviderOf(TDpccIdeCheck.cDelphiLspId), TDpccIdeCheck.cDelphiLspId)]));
      end;
    end
    else if (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Plugin) and (mRunning <> TDpccIdeProvider.Dpcc) then
    begin
      mLines.Add(Txt(TIdeCheckText.StatusPendingDpcc));
    end
    else if (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Server) and (mRunning = TDpccIdeProvider.Dpcc) then
    begin
      mLines.Add(Txt(TIdeCheckText.StatusPendingServer));
    end
    else if (AInput.Dpcc.OperatingMode = TDpccOperatingMode.Off) and (mRunning = TDpccIdeProvider.Dpcc) then
    begin
      mLines.Add(Format(Txt(TIdeCheckText.StatusPendingIde),
        [ProviderName(TDpccIdeCheck.ProviderOf(TDpccIdeCheck.cDelphiLspId), TDpccIdeCheck.cDelphiLspId)]));
    end;
    mSet := nil;
    for mMarker in AInput.Markers do
    begin
      AddName(mSet, mMarker.Name);
    end;
    if Length(mSet) = 0 then
    begin
      mLines.Add(Txt(TIdeCheckText.StatusSetNone));
    end
    else
    begin
      mLines.Add(Format(Txt(TIdeCheckText.StatusSet), [string.Join(', ', mSet)]));
    end;
    mLines.Add(mResult.Summary);
    Result := TrimRight(mLines.Text);
  finally
    mLines.Free;
  end;
end;

{ TDpccIdeContextPlan }

function TDpccIdeContextPlan.HasChanges: Boolean;
begin
  Result := (Length(Writes) > 0) or (Length(MarkerWrites) > 0) or (Length(MarkerDeletes) > 0) or EnabledChanged or
    OperatingModeChanged;
end;

function TDpccIdeContextPlan.LogLine: string;
const
  cTriggers: array[TDpccIdeContextTrigger] of string = ('Start', 'Hauptschalter an', 'Hauptschalter aus',
    'Betriebsart Server');
var
  mProvider: string;
begin
  mProvider := ProviderBefore;
  if mProvider = '' then
  begin
    mProvider := '(nicht ermittelt)';
  end;
  if (Mode = TDpccIdeMode.Dpcc) and KeepsLsp then
  begin
    Result := Format('IDE-Kontext (%s): %s → dpcc an (Delphi 12: Manager bleibt DelphiLSP)',
      [cTriggers[Trigger], mProvider]);
  end
  else if Mode = TDpccIdeMode.Dpcc then
  begin
    Result := Format('IDE-Kontext (%s): %s → dpcc an', [cTriggers[Trigger], mProvider]);
  end
  else if OperatingMode = TDpccOperatingMode.Server then
  begin
    // Nicht „dpcc aus“: In der Betriebsart Server antwortet dpcc.LspServer.exe; aus sind nur die eigenen Fenster und
    // der eingebaute Server des Plugins.
    Result := Format('IDE-Kontext (%s): %s → Umleitung von DelphiLSP auf dpcc.LspServer.exe (eigene Fenster und ' +
      'eingebauter Server von dpcc aus)', [cTriggers[Trigger], mProvider]);
  end
  else
  begin
    Result := Format('IDE-Kontext (%s): %s → dpcc aus', [cTriggers[Trigger], mProvider]);
  end;
  Result := Result + '; Betriebsart ' + TDpccOperatingModes.LogName(OperatingMode);
  if OperatingModeChanged then
  begin
    Result := Result + ' (geändert)';
  end;
  if ProviderChanged then
  begin
    Result := Result + Format('; Anbieter → %s (wirkt nach dem Neustart)', [ProviderAfter]);
  end;
  if Length(SetNames) > 0 then
  begin
    Result := Result + '; gesetzt: ' + string.Join(', ', SetNames);
  end;
  if Length(RestoredNames) > 0 then
  begin
    Result := Result + '; zurückgedreht: ' + string.Join(', ', RestoredNames);
  end;
  if Length(KeptNames) > 0 then
  begin
    Result := Result + '; fremd geändert, belassen: ' + string.Join(', ', KeptNames);
  end;
  if Length(CleanedNames) > 0 then
  begin
    Result := Result + '; aufgeräumt (alter Ort): ' + string.Join(', ', CleanedNames);
  end;
  if Length(LegacyNames) > 0 then
  begin
    Result := Result + '; Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): ' +
      string.Join(', ', LegacyNames);
  end;
  if not HasChanges then
  begin
    Result := Result + '; nichts zu ändern';
  end;
end;

procedure TDpccIdeContextPlan.ApplyTo(var AInput: TDpccIdeCheckInput);
var
  mWrite: TDpccIdeWrite;
  mName: string;
  mMarker: TDpccIdeMarker;
  mIndex: Integer;
begin
  for mWrite in Writes do
  begin
    if mWrite.Delete then
    begin
      AInput.RemoveValue(mWrite.Key, mWrite.Name);
    end
    else
    begin
      AInput.SetValue(mWrite.Key, mWrite.Name, mWrite.Value);
    end;
    if IsProviderValue(mWrite.Key, mWrite.Name) then
    begin
      AInput.ProviderId := mWrite.Value;
    end;
  end;
  for mName in MarkerDeletes do
  begin
    for mIndex := High(AInput.Markers) downto 0 do
    begin
      if SameText(AInput.Markers[mIndex].StoreName, mName) then
      begin
        Delete(AInput.Markers, mIndex, 1);
      end;
    end;
  end;
  for mMarker in MarkerWrites do
  begin
    for mIndex := High(AInput.Markers) downto 0 do
    begin
      if SameText(AInput.Markers[mIndex].StoreName, mMarker.StoreName) then
      begin
        Delete(AInput.Markers, mIndex, 1);
      end;
    end;
    AInput.Markers := AInput.Markers + [mMarker];
  end;
  AInput.Dpcc.Enabled := Enabled;
  AInput.Dpcc.Mode := OperatingMode;
  // Altbestand überführt (die IDE-Schicht hält das mit dem Merker „IdeAdopted … TooltipMarkers“ fest).
  if LegacyTooltipDone then
  begin
    AInput.Dpcc.LegacyTooltipPending := False;
  end;
end;

{ TDpccIdeStartValues }

class function TDpccIdeStartValues.UserFlag(const AInput: TDpccIdeCheckInput; const AName: string;
  ADefault: Boolean): Boolean;
var
  mValue, mOriginal: TDpccIdeRegValue;
  mExists: Boolean;
  mMarker: TDpccIdeMarker;
begin
  mExists := AInput.TryGet(TDpccIdeCheck.cLspKey, AName, mValue);
  // Von dpcc gesetzt (Betriebsart Plugin oder Server) und seither nicht geändert: Der Wert gehört dpcc, der des
  // Nutzers steht im Merker. Hat der Nutzer oder die IDE ihn seither geändert, gilt der gelesene Wert.
  if AInput.TryGetMarker(TDpccIdeCheck.cLspKey, AName, mMarker) and
    (not mExists or TDpccIdeContext.Matches(True, mValue, mMarker.Written, TDpccIdeValueKind.Flag)) then
  begin
    if not mMarker.OriginalExists then
    begin
      Exit(ADefault);
    end;
    mOriginal := Default(TDpccIdeRegValue);
    mOriginal.Value := mMarker.Original;
    Exit(FlagOf(mOriginal, ADefault));
  end;
  if not mExists then
  begin
    Exit(ADefault);
  end;
  Result := FlagOf(mValue, ADefault);
end;

class function TDpccIdeStartValues.OpenAfterDot(const AInput: TDpccIdeCheckInput): Boolean;
begin
  // Die IDE öffnet nach „.“ nur, wenn beide an sind.
  Result := UserFlag(AInput, TDpccIdeCheck.cAutoCodeCompletions, True) and
    UserFlag(AInput, TDpccIdeCheck.cAutoInvoke, True);
end;

class function TDpccIdeStartValues.ShowKeywords(const AInput: TDpccIdeCheckInput): Boolean;
begin
  Result := UserFlag(AInput, TDpccIdeCheck.cShowReservedWords, True);
end;

class function TDpccIdeStartValues.Adopt(const AInput: TDpccIdeCheckInput;
  var ASettings: TDpccPluginSettings): TArray<string>;
begin
  Result := nil;
  // Ohne IDE (kein Basisschlüssel) gibt es nichts zu lesen; der nächste Start versucht es erneut.
  if AInput.BaseKey = '' then
  begin
    Exit;
  end;
  if not ASettings.OpenAfterDotAdopted then
  begin
    if ASettings.OpenAfterDotStored then
    begin
      Result := Result + [TDpccPluginSettings.cOpenAfterDotName + ' = ' + SwitchText(ASettings.OpenAfterDot) +
        ' (eigener Wert)'];
    end
    else
    begin
      ASettings.OpenAfterDot := OpenAfterDot(AInput);
      Result := Result + [TDpccPluginSettings.cOpenAfterDotName + ' = ' + SwitchText(ASettings.OpenAfterDot) +
        ' (IDE: ' + TDpccIdeCheck.cAutoCodeCompletions + ' und ' + TDpccIdeCheck.cAutoInvoke + ')'];
    end;
    ASettings.OpenAfterDotAdopted := True;
  end;
  if not ASettings.KeywordsAdopted then
  begin
    // Ein Wert completion.keywords in settings.json stand schon vor dem Schalter: Er gilt weiter.
    if ASettings.KeywordsStored then
    begin
      Result := Result + [TDpccPluginSettings.cKeywordsName + ' = ' + SwitchText(ASettings.ShowKeywords) +
        ' (eigener Wert)'];
    end
    else
    begin
      ASettings.ShowKeywords := ShowKeywords(AInput);
      Result := Result + [TDpccPluginSettings.cKeywordsName + ' = ' + SwitchText(ASettings.ShowKeywords) +
        ' (IDE: ' + TDpccIdeCheck.cShowReservedWords + ')'];
    end;
    ASettings.KeywordsAdopted := True;
  end;
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Settings.IdeCheck', cTexts[TDpccLanguage.German],
    cTexts[TDpccLanguage.English]);

end.
