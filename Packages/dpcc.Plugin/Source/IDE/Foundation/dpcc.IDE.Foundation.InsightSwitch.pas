unit dpcc.IDE.Foundation.InsightSwitch;

// Betriebsart von dpcc in der IDE (Auftrag IDECHECK): dpcc entscheidet, in welchem Kontext es läuft, und stellt die
// Code-Insight-Schalter der IDE selbst. Die Regeln (ohne Registry, getestet) stehen in dpcc.Core.Settings.IdeCheck
// (TDpccIdeContext.Plan); hier werden sie gelesen (dpcc.IDE.Foundation.IdeSettingsCheck), ausgeführt und gemeldet.
//   - Beim Start von Delphi (ApplyAtStart, vor dem Anmelden des Managers): Ist DelphiLSP (oder ein anderer Anbieter)
//     gewählt, schaltet dpcc sich aus (Hauptschalter) und dreht zurück, was es selbst geändert hatte; die Werte, die
//     DelphiLSP braucht, prüft es nur (Protokoll). Ist dpcc gewählt, bleibt bzw. wird der Hauptschalter an, und dpcc
//     setzt die nötigen Schalter (Help Insight, Declaration Information, ToolTip Watches, Auto Code Completions
//     „Programmierhilfe“, Auto Invoke „Automatisch aufrufen“, Auto Invoke Delay, Auto Code Parameters,
//     AutoInvokeCompletionOnParameterInsight).
//   - Hauptschalter der Seite „dpcc“ mit OK (AfterOptions): aus → an stellt den Anbieter auf dpcc, an → aus zurück
//     (gemerkter Wert, sonst DelphiLSP). Erst nach dem Dialog, denn mit OK schreibt die IDE danach ihre
//     Editoroptionen aus dem Speicher zurück; danach eine Gegenprüfung, die überschriebene Werte erneut schreibt.
//   - Wahl im Code-Insight-Dialog der IDE (ProviderChosen, IOTACodeInsightManagerEnvOptions.ManagerEnabled/Disabled):
//     dieselbe Logik mit dem gewählten Anbieter, sofort für den Hauptschalter; die Schalter der IDE wirken nach dem
//     nächsten Start. Mit OK schreibt die IDE danach ihre Editoroptionen aus dem Speicher zurück und überschreibt
//     dabei Werte von dpcc (Help Insight, Declaration Information, ToolTip Watches wieder True). Deshalb folgt eine
//     verzögerte Gegenprüfung (ScheduleRecheck): Ein Timer fragt alle cRecheckPollMs, ob der Optionsdialog zu ist
//     (kein modales Fenster mehr, zwei Takte hintereinander), höchstens cRecheckMaxMs lang, und wendet dann denselben
//     Plan an wie die Gegenprüfung nach OK (Werte nachsetzen, Merker pflegen): dpcc gewählt mit MasterOn, ein anderer
//     Anbieter mit MasterOff.
//   - Beim Beenden (AtExit): den zuletzt gewollten Stand noch einmal schreiben, falls die IDE ihn überschrieben hat.
//     Zuletzt gewollt ist der Anlass des letzten Plans (Apply und Recheck setzen ihn). AfterOptions plant mit der
//     Betriebsart, die beim Ausführen gespeichert ist (nach einer Wahl im Code-Insight-Dialog die gewählte), nicht mit
//     der beim Schließen gelesenen; sonst drehte es die Wahl zurück, und AtExit schrieb den alten Stand.
// Hinweise stehen im eigenen Reiter „dpcc“ des Meldungsfensters (nicht in „Erzeugen“, den ein Build leert).
// Jede Änderung hält ein Merker unter HKCU\Software\dpcc\IdePlugin fest (je Version); zurückgedreht wird nur, was
// noch so steht, wie dpcc es geschrieben hat. Ältere Merker (IdeHelpInsightDisabled, IdeTooltipWatchesDisabled)
// gelten weiter und gehen beim nächsten Schreiben in die neuen über. Den Anbieterwechsel liest die IDE erst beim
// Start: Nach einem Wechsel meldet dpcc einmal „wirkt nach dem Neustart von Delphi“ im Meldungsfenster.
// Error Insight fasst dpcc nicht an (der frühere Knopf dafür war entfallen, der Code ohne Aufrufer; seit IDECHECK
// entfernt); die Prüfung meldet es nur.
// Drei Betriebsarten (je Delphi-Version gespeichert): Plugin ≙ MasterOn, Aus ≙ MasterOff, Server ≙ ServerOn. Seit dem
// 04.12.2026 ist Server für die IDE dasselbe wie Plugin (dieselben Ziele, derselbe Anbieter, dieselben Merker); der
// Unterschied liegt nur im Sprachserver, den das Plugin startet (dpcc.LspServer.exe als eigener Prozess). Die
// Umleitung von DelphiLSP gibt es nicht mehr. Wählt der Nutzer im Dialog der IDE dpcc, bleibt eine gewählte
// Betriebsart Server stehen, sonst gilt Plugin; ein anderer Anbieter: Aus (Delphi 12: DelphiLSP lässt Plugin und
// Server stehen). Der Weg: Registry und Merker (Execute), Gegenprüfung nach OK bzw. nach dem Dialog (Recheck) und
// erneutes Schreiben beim Beenden (AtExit). Einen Laufzeitweg über IOTAEnvironmentOptions.Values gibt es hier
// nicht: Die IDE liest die Werte beim nächsten Start von Delphi.
// Altbestand der Betriebsart Server (aus der Zeit der Umleitung: Anbieter DelphiLSP, vier Optionen am Ort von
// DelphiLSP an, mit Merkern): Der erste Plan überführt ihn auf die Ziele von heute; die Merker behalten ihren Wert
// davor (TDpccIdeContextPlan.LegacyServerDone, dpcc.Core.Settings.IdeCheck). Ist er geschrieben, hält
// NoteLegacyServer das einmal je Version und Profil fest (Merker „IdeAdopted <Version> ServerProcess“).
// Help Insight (HI1): Die Orte der Betriebsart dpcc sind unter Delphi 12 und 13 gleich (jeder vorhandene aus
// Borland.EditOptions.Pascal und dem Ort von DelphiLSP, TDpccIdeCheck.DpccKeys). Weil der Registry-Wert unter
// Delphi 12 nicht sicher wirkt, verbirgt dpcc.IDE.Hover.HelpInsightHide das Fenster zusätzlich zur Laufzeit; beim
// Start steht der gelesene Wert "Help Insight" je Ort als eine Zeile im Protokoll (ApplyAtStart).
// CI-OPT (nur Startweg, Plan unverändert): Nach dem Abgleich in den Betriebsarten Plugin und Server übernimmt
// ApplyAtStart einmal die Startwerte der Schalter „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in
// der Liste zeigen“ aus dem Satz von DelphiLSP (AdoptStartValues, Merker „IdeAdopted …“) und unter Delphi 13 einmal
// die Funktionen der IDE (Blockvervollständigung, Vorlagen, Hinweise) nach Borland.EditOptions.Pascal, nur in Lücken
// und ohne Merker
// (CopyIdeFeatures, Merker „IdeAdopted 37.0 IdeFeatures“). Unter Delphi 12 schreibt dpcc dafür nichts; in der
// Betriebsart Aus keins von beiden.
// Delphi 12 (BDS 23.0, Entscheidung des Nutzers vom 03.12.2026, TDpccIdeCheck.PluginKeepsLsp): In den Betriebsarten
// Plugin und Server bleibt der Code-Insight-Manager der IDE DelphiLSP (mit jedem anderen läuft dort ein Parser der
// IDE, der abstürzt, und Delphi 12 stellt den Manager zur Laufzeit nur halb um). Der Plan stellt dort nie dpcc als
// Anbieter:
//   - Start: Plugin bzw. Server mit DelphiLSP bleibt; mit dpcc (Altbestand) stellt der Plan den Anbieter zurück auf
//     DelphiLSP (wirkt nach dem Neustart von Delphi 12, Hinweis im Meldungsfenster); ein anderer Anbieter → Aus.
//   - Plugin und Server setzen im Satz von DelphiLSP Auto Invoke und Auto Code Parameters aus (sonst öffnete
//     DelphiLSP neben dpcc seine eigene Liste und Parameterhilfe), mit eigenem Tooltip Help Insight, Declaration
//     Information und ToolTip Watches wie unter Delphi 13; je ein Merker mit dem Wert davor, Rückweg mit Aus. Error
//     Insight und Auto Code Completions fasst dpcc dort nicht an. Die IDE liest diese Werte erst beim nächsten Start.
//   - ProviderChosen: dpcc im Dialog der IDE gewählt = Wunsch nach dpcc (Plugin, eine gewählte Betriebsart Server
//     bleibt); der Anbieter geht in der Registry zurück auf DelphiLSP (Plan und Gegenprüfung nach dem Dialog).
//     DelphiLSP gewählt lässt Plugin und Server stehen.
//   - AtExit schreibt denselben Plan, also nie dpcc als Anbieter.
// Delphi 13 ist davon unberührt.
// Delphi 12 seit Auftrag MS, Schritt 2 (Entscheidung vom 03.12.2026): Ein Wechsel der Betriebsart gilt nach dem
// Neustart. Alles hier arbeitet weiter mit der gewählten (gespeicherten) Betriebsart, denn der Plan schreibt nur die
// Registry für den nächsten Start (Optionen der IDE, Merker) und speichert die Wahl; die laufende Sitzung fragt
// TDpccIdeSettings.EffectiveMode und bleibt in der Betriebsart vom Start. Nach dem Start (ApplyAtStart ist durch)
// sagt unter Delphi 12 genau eine Zeile die Wahl an, im Reiter „dpcc“ des Meldungsfensters und im dpcc.log
// (AnnounceChoice, TDpccModeState.ChoiceHint): „Betriebsart X gilt nach dem Neustart von Delphi 12; bis dahin arbeitet
// dpcc weiter in der Betriebsart Y.“ bzw., zurück auf die Betriebsart vom Start, dass kein Wechsel mehr aussteht. Sie
// ersetzt dort den Hinweis des Plans, der einen Sofortwechsel beschriebe (etwa „beim nächsten Öffnen einer
// Projektgruppe“); ohne geänderte Wahl bleibt der Hinweis des Plans (er nennt dann nur Optionen, die die IDE beim
// nächsten Start liest). Das gilt für OK auf der Seite „dpcc“ (AfterOptions) wie für die Wahl im Code-Insight-Dialog
// der IDE (ProviderChosen): Beides ist unter Delphi 12 nur die Wahl für den nächsten Start.
// Auftrag MS, Schritt 3b (Entscheidung vom 03.12.2026): Help Insight und ToolTip Watches gehören zum Plan (mit
// Merker; Aus stellt den Wert von vor dpcc wieder her).
// Altbestand ohne Merker überführt der Plan einmal je Version und Profil (TDpccIdeContextPlan.LegacyTooltipDone,
// siehe dpcc.Core.Settings.IdeCheck); ist er ausgeführt, hält NoteLegacyTooltips das mit dem Merker „IdeAdopted
// <Version> TooltipMarkers“ fest (nach Apply und nach der Gegenprüfung). Beim ersten Start ohne gespeicherte
// Betriebsart gibt es keinen Altbestand: ApplyAtStart setzt den Merker dann vor dem Plan, und ein Wert False, den der
// Nutzer selbst gestellt hat, bleibt sein Wert davor.

interface

uses
  dpcc.Core.Settings.IdeCheck,
  dpcc.Core.Settings.OperatingMode;

type
  TDpccIdeInsightSwitch = class
  private
    /// <summary>Plan ausführen: Registry der IDE und Merker schreiben; mit AUpdateSettings auch den Hauptschalter
    /// speichern. True, wenn alles geschrieben werden konnte.</summary>
    class function Execute(const APlan: TDpccIdeContextPlan; AUpdateSettings: Boolean): Boolean; static;
    /// <summary>Lesen, planen, ausführen, protokollieren, Hinweis zeigen. AModeBefore: Betriebsart vor dem Anlass
    /// (nach OK schon gespeichert); ohne ihn die gespeicherte.</summary>
    class function Apply(ATrigger: TDpccIdeContextTrigger; const AProviderOverride: string;
      AUpdateSettings: Boolean): TDpccIdeContextPlan; overload; static;
    class function Apply(ATrigger: TDpccIdeContextTrigger; const AProviderOverride: string;
      AUpdateSettings: Boolean; AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan; overload; static;
  public const
    /// <summary>Takt, in dem die Gegenprüfung nach der Wahl im Dialog nachsieht, ob der Dialog zu ist.</summary>
    cRecheckPollMs = 500;
    /// <summary>So lange wartet sie höchstens auf das Schließen des Dialogs.</summary>
    cRecheckMaxMs = 10 * 60 * 1000;
  public
    /// <summary>Gegenprüfung: Plan für ATrigger (mit AProviderOverride, falls gesetzt) erneut lesen und schreiben,
    /// was die IDE überschrieben hat (ohne den Hauptschalter); AReason für das Protokoll.</summary>
    class procedure Recheck(ATrigger: TDpccIdeContextTrigger; const AProviderOverride, AReason: string); static;
    /// <summary>Gegenprüfung nach dem Schließen des Optionsdialogs einplanen (siehe Kopf); ersetzt eine noch
    /// wartende.</summary>
    class procedure ScheduleRecheck(ATrigger: TDpccIdeContextTrigger; const AProviderOverride: string); static;
    /// <summary>Beim Entladen: wartende Gegenprüfung samt Timer abbauen (nur Hauptthread).</summary>
    class procedure Release; static;
    /// <summary>Beim Start von Delphi: Betriebsart nach dem gewählten Anbieter (eine Zeile ins Protokoll).</summary>
    class procedure ApplyAtStart; static;
    /// <summary>Nach ApplyAtStart und nachdem die Startbetriebsart der Sitzung feststeht
    /// (TDpccIdeSettings.FixStartMode): Ab jetzt sagt unter Delphi 12 eine Zeile jede geänderte Wahl der Betriebsart an
    /// (gilt nach dem Neustart). Steht nach einem Neuladen des Packages schon ein Wechsel aus, kommt die Zeile gleich.
    /// </summary>
    class procedure StartFinished; static;
    /// <summary>Nach OK im Optionsdialog (in die Warteschlange gestellt): AWasMode = Betriebsart beim Schließen vor
    /// dem Speichern der Seite, APageMode = gespeicherte Betriebsart der Seite (gleich AWasMode, wenn die Seite nicht
    /// offen war). Es gilt die Betriebsart, die beim Ausführen gespeichert ist: Eine Wahl im Code-Insight-Dialog der
    /// IDE im selben OK (ProviderChosen, vorher in der Warteschlange) hat sie schon umgestellt.</summary>
    /// AIdeSwitchedTo: Anbieter, den die IDE mit OK schon selbst umgestellt hat, weil der Abgleich ihr Feld gesetzt
    /// hat (dpcc.IDE.Settings.ProviderSync); '' = keiner. Dann arbeitet die IDE ab sofort damit (Statuszeilen), und
    /// der Hinweis „wirkt nach dem Neustart“ für den Anbieter entfällt.
    class procedure AfterOptions(AWasMode, APageMode: TDpccOperatingMode; const AIdeSwitchedTo: string = '');
      static;
    /// <summary>Wahl im Code-Insight-Dialog der IDE: ASelected = dpcc gewählt.</summary>
    class procedure ProviderChosen(ASelected: Boolean); static;
    /// <summary>Beim Beenden: den zuletzt gewollten Stand erneut schreiben (nur Registry, ohne Einstellungen).
    /// </summary>
    class procedure AtExit; static;
  end;

implementation

uses
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Guard,
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Win.Registry,
  Vcl.Forms,
  Vcl.ExtCtrls,
  ToolsAPI,
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.ModeState,
  dpcc.Core.Localization.Language,
  dpcc.Core.Editor.CodeInsightKeys,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.IdeSettingsCheck;

type
  /// <summary>Wartet mit einem Timer, bis der Optionsdialog zu ist, und startet dann die Gegenprüfung.</summary>
  TRecheckWaiter = class
  private
    FTimer: TTimer;
    FTrigger: TDpccIdeContextTrigger;
    FProvider: string;
    FDeadline: UInt64;
    /// <summary>Takte hintereinander ohne modales Fenster.</summary>
    FQuietTicks: Integer;
    procedure Tick(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Arm(ATrigger: TDpccIdeContextTrigger; const AProvider: string);
  end;

const
  /// <summary>Reiter des Meldungsfensters für die Hinweise (wie dpcc.IDE.Foundation.Host).</summary>
  cMessageGroup = 'dpcc';

var
  // Zuletzt gewollter Anlass dieser Sitzung (für AtExit); Applied = es wurde schon einmal geplant. Jeder Plan, der
  // schreibt (Apply, Recheck), setzt ihn: Beim Beenden gilt der zuletzt gewollte Stand.
  LastTrigger: TDpccIdeContextTrigger = TDpccIdeContextTrigger.Start;
  LastProvider: string;
  Applied: Boolean;
  // Rückwege dieser Sitzung ohne Merker danach (TDpccIdeContext.TrackUndos); AtExit schreibt sie erneut, wenn die IDE
  // beim Beenden ihre Editoroptionen aus dem Speicher zurückgeschrieben hat.
  SessionUndos: TArray<TDpccIdeUndo>;
  // Schon gezeigte Hinweise dieser Sitzung (jeder nur einmal, kein Dauernerv).
  ShownNotices: TArray<string>;
  // Die IDE hat den Anbieter mit OK schon selbst umgestellt (AfterOptions): kein Hinweis auf den Neustart dafür.
  SwitchedNow: Boolean;
  // Wartende Gegenprüfung nach der Wahl im Code-Insight-Dialog; nil ohne.
  Waiter: TRecheckWaiter;
  // ApplyAtStart ist durch: Ab jetzt ist jede Änderung der Betriebsart eine Wahl des Nutzers in der laufenden Sitzung.
  StartDone: Boolean;
  // Delphi 12: zuletzt angesagte Wahl der Betriebsart (AnnounceChoice); beim Start die gespeicherte.
  AnnouncedMode: TDpccOperatingMode;

/// <summary>Ist noch ein modales Fenster offen (Optionsdialog der IDE)?</summary>
function ModalWindowOpen: Boolean;
begin
  Result := (Application <> nil) and (Application.ModalLevel > 0);
  if not Result and (Screen <> nil) and (Screen.ActiveCustomForm <> nil) then
  begin
    Result := fsModal in Screen.ActiveCustomForm.FormState;
  end;
end;

{ TRecheckWaiter }

constructor TRecheckWaiter.Create;
begin
  inherited Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := TDpccIdeInsightSwitch.cRecheckPollMs;
  FTimer.OnTimer := Tick;
end;

destructor TRecheckWaiter.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TRecheckWaiter.Arm(ATrigger: TDpccIdeContextTrigger; const AProvider: string);
begin
  FTrigger := ATrigger;
  FProvider := AProvider;
  FDeadline := TThread.GetTickCount64 + TDpccIdeInsightSwitch.cRecheckMaxMs;
  FQuietTicks := 0;
  FTimer.Enabled := False;
  FTimer.Enabled := True;
end;

procedure TRecheckWaiter.Tick(Sender: TObject);
begin
  TDpccGuard.Run(TDpccFeature.Settings,
    procedure
    begin
      if TThread.GetTickCount64 >= FDeadline then
      begin
        FTimer.Enabled := False;
        TDpccGuard.Log('IDE-Kontext: Gegenprüfung nach der Wahl im Dialog aufgegeben (Dialog nach 10 min noch offen)');
        Exit;
      end;
      // Die IDE schreibt ihre Editoroptionen beim OK des Dialogs zurück; erst danach prüfen.
      if ModalWindowOpen then
      begin
        FQuietTicks := 0;
        Exit;
      end;
      Inc(FQuietTicks);
      if FQuietTicks < 2 then
      begin
        Exit;
      end;
      FTimer.Enabled := False;
      TDpccIdeInsightSwitch.Recheck(FTrigger, FProvider, 'nach der Wahl im Code-Insight-Dialog');
    end);
end;

/// <summary>Zeile in den Reiter „dpcc“ des Meldungsfensters (nach dem laufenden Ereignis); beim Laden des Plugins ist
/// es noch nicht bereit.</summary>
procedure ShowLine(const AText: string);
var
  mText: string;
begin
  if AText = '' then
  begin
    Exit;
  end;
  mText := AText;
  TDpccMainThread.ForceQueue(TDpccFeature.EditorCommands,
    procedure
    var
      mMessages: IOTAMessageServices;
      mGroup: IOTAMessageGroup;
    begin
      if Supports(BorlandIDEServices, IOTAMessageServices, mMessages) then
      begin
        // Eigener Reiter „dpcc“ wie die übrigen Meldungen von dpcc: Ohne Gruppe landete der Hinweis im Reiter
        // „Erzeugen“, den der nächste Build leert.
        mGroup := mMessages.GetGroup(cMessageGroup);
        if mGroup = nil then
        begin
          mGroup := mMessages.AddMessageGroup(cMessageGroup);
        end;
        mMessages.AddTitleMessage('dpcc: ' + mText, mGroup);
      end;
    end);
end;

/// <summary>Hinweis ins Meldungsfenster, je Sitzung nur einmal.</summary>
procedure ShowNotice(const AText: string);
var
  mShown: string;
begin
  if AText = '' then
  begin
    Exit;
  end;
  for mShown in ShownNotices do
  begin
    if mShown = AText then
    begin
      Exit;
    end;
  end;
  ShownNotices := ShownNotices + [AText];
  ShowLine(AText);
end;

/// <summary>Delphi 12, nach dem Start: Hat sich die gewählte Betriebsart seit der letzten Ansage geändert, die eine
/// klare Zeile dazu (TDpccModeState.ChoiceHint) in den Reiter „dpcc“ und ins dpcc.log; True, wenn angesagt. Jedes
/// Mal, nicht nur einmal je Sitzung: Die Zeile gehört zu genau dieser Wahl. Kein Fenster, kein Dialog.</summary>
function AnnounceChoice: Boolean;
var
  mChosen, mStart: TDpccOperatingMode;
  mVersion: string;
begin
  Result := False;
  if not StartDone or not TDpccIdeSettings.SwitchNeedsRestart then
  begin
    Exit;
  end;
  mChosen := TDpccIdeSettings.Current.Mode;
  if mChosen = AnnouncedMode then
  begin
    Exit;
  end;
  mStart := TDpccIdeSettings.StartMode;
  mVersion := TDpccIdeSettings.IdeVersion;
  // Protokoll nie übersetzt; das Meldungsfenster in der Sprache der Oberfläche.
  TDpccGuard.Log(Format('Betriebsart: Wahl %s → %s, wirksam bleibt %s. %s', [
    TDpccOperatingModes.LogName(AnnouncedMode), TDpccOperatingModes.LogName(mChosen),
    TDpccOperatingModes.LogName(TDpccIdeSettings.EffectiveMode),
    TDpccModeState.ChoiceHint(AnnouncedMode, mChosen, mStart, mVersion, TDpccLanguage.German)]));
  ShowLine(TDpccModeState.ChoiceHint(AnnouncedMode, mChosen, mStart, mVersion));
  AnnouncedMode := mChosen;
  Result := True;
end;

/// <summary>Schritt 3b: Hat der Plan den Altbestand für Help Insight und ToolTip Watches überführt und ist er
/// geschrieben (AWritten), das einmal je Version und Profil festhalten (Merker „IdeAdopted … TooltipMarkers“). Ohne
/// geschriebenen Plan bleibt die Überführung offen, und der nächste Plan versucht es erneut.</summary>
procedure NoteLegacyTooltips(const APlan: TDpccIdeContextPlan; AWritten: Boolean);
var
  mSettings: TDpccPluginSettings;
begin
  if not APlan.LegacyTooltipDone or not AWritten then
  begin
    Exit;
  end;
  mSettings := TDpccIdeSettings.Current;
  if mSettings.TooltipMarkersAdopted then
  begin
    Exit;
  end;
  mSettings.TooltipMarkersAdopted := True;
  TDpccIdeSettings.SaveAdoption(mSettings);
  if Length(APlan.LegacyNames) > 0 then
  begin
    TDpccGuard.Log('IDE-Kontext: Altbestand überführt (einmalig): Help Insight bzw. ToolTip Watches standen ohne ' +
      'Merker auf False; als Wert davor gilt die Vorgabe der IDE (True)');
  end
  else
  begin
    TDpccGuard.Log('IDE-Kontext: kein Altbestand für Help Insight und ToolTip Watches (einmalig geprüft)');
  end;
end;

/// <summary>Altbestand der Betriebsart Server (Umleitung von DelphiLSP): Hat ein Plan ihn berücksichtigt und ist er
/// geschrieben (AWritten), das einmal je Version und Profil festhalten (Merker „IdeAdopted … ServerProcess“). Danach
/// ist „Server mit Anbieter DelphiLSP“ unter Delphi 13 kein Altbestand mehr, sondern die Wahl des Nutzers im Dialog der
/// IDE (→ Aus). Ohne geschriebenen Plan bleibt die Überführung offen.</summary>
procedure NoteLegacyServer(const APlan: TDpccIdeContextPlan; AWritten: Boolean);
var
  mSettings: TDpccPluginSettings;
begin
  if not APlan.LegacyServerDone or not AWritten then
  begin
    Exit;
  end;
  mSettings := TDpccIdeSettings.Current;
  if mSettings.ServerProcessAdopted then
  begin
    Exit;
  end;
  mSettings.ServerProcessAdopted := True;
  TDpccIdeSettings.SaveAdoption(mSettings);
  TDpccGuard.Log('IDE-Kontext: Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von ' +
    'DelphiLSP gibt es nicht mehr, dpcc startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der ' +
    'Betriebsart Plugin');
end;

class function TDpccIdeInsightSwitch.Execute(const APlan: TDpccIdeContextPlan; AUpdateSettings: Boolean): Boolean;
var
  mBase: string;
  mRegistry: TRegistry;
  mWrite: TDpccIdeWrite;
  mMarker: TDpccIdeMarker;
  mName: string;
  mSettings: TDpccPluginSettings;
begin
  Result := True;
  mBase := TDpccIdeSettingsCheck.BaseKey;
  if (mBase <> '') and ((Length(APlan.Writes) > 0) or (Length(APlan.MarkerWrites) > 0) or
    (Length(APlan.MarkerDeletes) > 0)) then
  begin
    mRegistry := TRegistry.Create(KEY_READ or KEY_WRITE);
    try
      mRegistry.RootKey := HKEY_CURRENT_USER;
      try
        for mWrite in APlan.Writes do
        begin
          if mWrite.Delete then
          begin
            if mRegistry.OpenKey(mBase + '\' + mWrite.Key, False) and mRegistry.ValueExists(mWrite.Name) then
            begin
              mRegistry.DeleteValue(mWrite.Name);
            end;
          end
          else if mRegistry.OpenKey(mBase + '\' + mWrite.Key, True) then
          begin
            // Als Zeichenkette, wie die IDE ihre Schalter schreibt ("True"/"False", "-1").
            mRegistry.WriteString(mWrite.Name, mWrite.Value);
          end
          else
          begin
            Result := False;
          end;
          mRegistry.CloseKey;
        end;
        // Merker erst nach den Werten: Ohne geschriebenen Wert gäbe es nichts zurückzudrehen.
        if mRegistry.OpenKey(cDpccRegistryKey, True) then
        begin
          for mName in APlan.MarkerDeletes do
          begin
            if mRegistry.ValueExists(mName) then
            begin
              mRegistry.DeleteValue(mName);
            end;
          end;
          for mMarker in APlan.MarkerWrites do
          begin
            mRegistry.WriteString(mMarker.StoreName, TDpccIdeContext.EncodeMarker(mMarker));
          end;
        end
        else
        begin
          Result := False;
        end;
        mRegistry.CloseKey;
      except
        // Ohne Schreibrecht bleibt die IDE, wie sie ist.
        on E: ERegistryException do
        begin
          TDpccGuard.Log('IDE-Kontext: Registry nicht beschreibbar: ' + TDpccGuard.ErrorText(E));
          Result := False;
        end;
      end;
    finally
      mRegistry.Free;
    end;
  end;
  if AUpdateSettings and (APlan.OperatingModeChanged or APlan.EnabledChanged) then
  begin
    // Betriebsart dieser Version (Aus, Plugin, Server); Enabled ist daraus abgeleitet.
    mSettings := TDpccIdeSettings.Current;
    mSettings.Mode := APlan.OperatingMode;
    TDpccIdeSettings.Update(mSettings);
  end;
end;

class function TDpccIdeInsightSwitch.Apply(ATrigger: TDpccIdeContextTrigger; const AProviderOverride: string;
  AUpdateSettings: Boolean): TDpccIdeContextPlan;
begin
  Result := Apply(ATrigger, AProviderOverride, AUpdateSettings, TDpccIdeSettings.Current.Mode);
end;

class function TDpccIdeInsightSwitch.Apply(ATrigger: TDpccIdeContextTrigger; const AProviderOverride: string;
  AUpdateSettings: Boolean; AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan;
var
  mInput: TDpccIdeCheckInput;
  mWritten: Boolean;
  mStartNotice: string;
begin
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  if AProviderOverride <> '' then
  begin
    mInput.ProviderId := AProviderOverride;
  end;
  Result := TDpccIdeContext.Plan(mInput, ATrigger, AModeBefore);
  Applied := True;
  LastTrigger := ATrigger;
  LastProvider := AProviderOverride;
  mWritten := Execute(Result, AUpdateSettings);
  if not mWritten then
  begin
    TDpccGuard.Log('IDE-Kontext: nicht alles geschrieben');
  end;
  TDpccIdeContext.TrackUndos(SessionUndos, mInput, Result);
  if Result.HasChanges or (ATrigger = TDpccIdeContextTrigger.Start) then
  begin
    TDpccGuard.Log(Result.LogLine);
  end;
  // Schritt 3b: Altbestand überführt und geschrieben; nach Execute, das die Betriebsart speichert.
  NoteLegacyTooltips(Result, mWritten);
  NoteLegacyServer(Result, mWritten);
  // Delphi 12, Wahl nach dem Start geändert: Die eine Zeile von AnnounceChoice sagt alles (gilt nach dem Neustart);
  // der Hinweis des Plans beschriebe einen Wechsel der laufenden Sitzung und entfällt dann.
  if AnnounceChoice then
  begin
    Exit;
  end;
  // Hat die IDE den Anbieter mit OK schon selbst umgestellt, arbeitet sie bereits damit: Der Hinweis des Plans
  // („wirkt nach dem Neustart“) träfe dann nicht zu und entfällt.
  if not (SwitchedNow and Result.ProviderChanged) then
  begin
    ShowNotice(Result.Notice);
  end;
  // Schritt 3a, Delphi 12: Musste schon der Abgleich beim Start Optionen der IDE schreiben (erster Start nach dem
  // Setup, Altbestand), hat die IDE sie für diese Sitzung längst gelesen. Dann dieselbe klare Zeile wie nach OK,
  // soweit der Hinweis des Plans sie nicht schon enthält (TDpccIdeContext.StartNotice; '' unter Delphi 13).
  if not StartDone and mWritten then
  begin
    mStartNotice := TDpccIdeContext.StartNotice(Result, mInput.BaseKey);
    if mStartNotice <> '' then
    begin
      TDpccGuard.Log('IDE-Kontext: Die beim Start geschriebenen Optionen liest Delphi 12 erst beim nächsten Start; ' +
        'bis dahin gelten die bisherigen');
      ShowNotice(mStartNotice);
    end;
  end;
end;

/// <summary>CI-OPT: Startwerte von „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste zeigen“
/// einmal aus dem Satz von DelphiLSP dieser Version (TDpccIdeStartValues), beim ersten Start in einer Betriebsart, in
/// der dpcc arbeitet (Plugin oder Server; AMode, wie der Plan ihn ergibt); danach nie wieder. Nach dem Abgleich: Was
/// der Plan am Ort von DelphiLSP gesetzt hat, trägt einen Merker, und es gilt der Wert des Nutzers davor. In der
/// Betriebsart Aus nichts, damit sich dort nichts ändert. Delphi 12: Auto Invoke = False schreibt dpcc dort selbst
/// (mit Merker); TDpccIdeStartValues.UserFlag nimmt dann den Wert davor, nicht dieses False.</summary>
procedure AdoptStartValues(AMode: TDpccOperatingMode);
var
  mInput: TDpccIdeCheckInput;
  mSettings: TDpccPluginSettings;
  mAdopted: TArray<string>;
begin
  mSettings := TDpccIdeSettings.Current;
  if not TDpccOperatingModes.Works(AMode) or (mSettings.OpenAfterDotAdopted and mSettings.KeywordsAdopted) then
  begin
    Exit;
  end;
  mInput := TDpccIdeSettingsCheck.Read(mSettings);
  mAdopted := TDpccIdeStartValues.Adopt(mInput, mSettings);
  if Length(mAdopted) = 0 then
  begin
    Exit;
  end;
  TDpccIdeSettings.SaveAdoption(mSettings);
  TDpccGuard.Log('Startwerte aus den Code-Insight-Optionen der IDE übernommen (einmalig, ' +
    TDpccIdeCheck.cLspKey + '): ' + string.Join('; ', mAdopted));
end;

/// <summary>CI-OPT: unter Delphi 13 in den Betriebsarten Plugin und Server die Funktionen der IDE
/// (Blockvervollständigung, Vorlagen, Hinweise) einmal aus dem Satz von DelphiLSP nach Borland.EditOptions.Pascal,
/// nur wo der Wert dort fehlt (TDpccIdeContext.FeatureCopies); ohne Merker, der Wert gehört danach dem Nutzer. Unter
/// Delphi 12 nichts: Die IDE liest dort für dpcc keinen Satz.</summary>
procedure CopyIdeFeatures(AMode: TDpccOperatingMode);
var
  mSettings: TDpccPluginSettings;
  mInput: TDpccIdeCheckInput;
  mWrites: TArray<TDpccIdeWrite>;
  mWrite: TDpccIdeWrite;
  mBase: string;
  mRegistry: TRegistry;
  mNames: TArray<string>;
begin
  mSettings := TDpccIdeSettings.Current;
  if mSettings.IdeFeaturesAdopted or not TDpccOperatingModes.Works(AMode) or
    (TDpccCodeInsightKeys.MajorVersion(TDpccIdeSettingsCheck.BaseKey) < TDpccIdeContext.cFeatureCopyVersion) then
  begin
    Exit;
  end;
  mInput := TDpccIdeSettingsCheck.Read(mSettings);
  mWrites := TDpccIdeContext.FeatureCopies(mInput, AMode);
  mBase := mInput.BaseKey;
  mNames := nil;
  if (mBase <> '') and (Length(mWrites) > 0) then
  begin
    mRegistry := TRegistry.Create(KEY_READ or KEY_WRITE);
    try
      mRegistry.RootKey := HKEY_CURRENT_USER;
      try
        for mWrite in mWrites do
        begin
          // Den Schlüssel gibt es (FeatureCopies prüft das); nicht anlegen.
          if mRegistry.OpenKey(mBase + '\' + mWrite.Key, False) then
          begin
            mRegistry.WriteString(mWrite.Name, mWrite.Value);
            mNames := mNames + [mWrite.Name + ' = ' + mWrite.Value];
          end;
          mRegistry.CloseKey;
        end;
      except
        on E: ERegistryException do
        begin
          TDpccGuard.Log('IDE-Funktionen: Registry nicht beschreibbar: ' + TDpccGuard.ErrorText(E));
          Exit;
        end;
      end;
    finally
      mRegistry.Free;
    end;
  end;
  if mBase = '' then
  begin
    Exit;
  end;
  // Einmalig je Version: Auch ohne Lücke gilt die Übernahme als erledigt.
  mSettings.IdeFeaturesAdopted := True;
  TDpccIdeSettings.SaveAdoption(mSettings);
  if Length(mNames) > 0 then
  begin
    TDpccGuard.Log('IDE-Funktionen in den Satz von dpcc übernommen (einmalig, ' + TDpccIdeCheck.cPascalKey +
      ', nur fehlende Werte): ' + string.Join('; ', mNames));
  end
  else
  begin
    TDpccGuard.Log('IDE-Funktionen: im Satz von dpcc nichts zu übernehmen (' + TDpccIdeCheck.cPascalKey + ')');
  end;
end;

class procedure TDpccIdeInsightSwitch.ApplyAtStart;
var
  mInput: TDpccIdeCheckInput;
  mPlan: TDpccIdeContextPlan;
  mFresh: Boolean;
  mSettings: TDpccPluginSettings;
begin
  // Diagnose (HI1): "Help Insight" an den Orten von DelphiLSP, dpcc und HTML, wie die IDE sie beim Start vorfand
  // (vor dem Abgleich; nur gelesen). Ein Fehler hier kostet nur diese Zeile, nie den Abgleich.
  try
    TDpccGuard.Log(TDpccIdeSettingsCheck.HelpInsightLine + ' (beim Start, vor dem Abgleich)');
  except
    on E: Exception do
    begin
      TDpccGuard.Log('Help Insight in der Registry: nicht gelesen: ' + TDpccGuard.ErrorText(E));
    end;
  end;
  // Mit diesem Anbieter arbeitet die IDE in dieser Sitzung (sie hat ihn vor dem Laden von dpcc gelesen); stellt dpcc
  // ihn um, wartet das auf den Neustart (StatusText).
  TDpccIdeSettingsCheck.RunningProvider := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current).ProviderId;
  mFresh := TDpccIdeSettings.TakeFreshDefault;
  // Ohne ausdrücklichen Anbieter: AtExit folgt dann dem, was in der Registry steht (wählt der Nutzer im Dialog der
  // IDE DelphiLSP, schreibt dpcc beim Beenden den Anbieter nicht wieder auf dpcc).
  if mFresh then
  begin
    // Erster Start nach der Installation (kein gespeicherter Wert, auch kein früheres Enabled): Vorgabe Server, also
    // wie Server mit OK; ohne dpcc.LspServer.exe hat EnsureLoaded Plugin gesetzt, dann wie Plugin mit OK. In beiden
    // Anbieter dpcc (wirkt nach dem Neustart; unter Delphi 12 bleibt DelphiLSP). Hinweise nur, wenn der Plan etwas
    // umstellt.
    TDpccGuard.Log('IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe ' +
      TDpccOperatingModes.LogName(TDpccIdeSettings.Current.Mode));
    // Schritt 3b: Hier gab es keinen früheren dpcc-Stand, also keinen Altbestand. Vor dem Plan festhalten: Steht Help
    // Insight oder ToolTip Watches auf False, hat der Nutzer das gestellt, und der Merker des Plans nennt False.
    // Ebenso gibt es keinen Altbestand der Betriebsart Server aus der Zeit der Umleitung.
    mSettings := TDpccIdeSettings.Current;
    if not mSettings.TooltipMarkersAdopted or not mSettings.ServerProcessAdopted then
    begin
      mSettings.TooltipMarkersAdopted := True;
      mSettings.ServerProcessAdopted := True;
      TDpccIdeSettings.SaveAdoption(mSettings);
    end;
    mPlan := Apply(TDpccIdeContext.ModeTrigger(TDpccIdeSettings.Current.Mode), '', True);
  end
  else
  begin
    mPlan := Apply(TDpccIdeContextTrigger.Start, '', True);
  end;
  // CI-OPT: Startwerte der beiden Schalter, nur in den Betriebsarten Plugin und Server, nach dem Abgleich (hat der
  // Plan am Ort von DelphiLSP geschrieben, gilt über den Merker der Wert des Nutzers). Ein Fehler kostet nur die
  // Übernahme.
  try
    AdoptStartValues(mPlan.OperatingMode);
  except
    on E: Exception do
    begin
      TDpccGuard.Log('Startwerte aus der IDE: nicht übernommen: ' + TDpccGuard.ErrorText(E));
    end;
  end;
  // CI-OPT: nur in den Betriebsarten Plugin und Server und nur unter Delphi 13, nach dem Abgleich (der Plan legt
  // keinen Schlüssel an, FeatureCopies ebenso nicht).
  try
    CopyIdeFeatures(mPlan.OperatingMode);
  except
    on E: Exception do
    begin
      TDpccGuard.Log('IDE-Funktionen: nicht übernommen: ' + TDpccGuard.ErrorText(E));
    end;
  end;
  // Danach prüfen, was gilt (Betriebsart IDE: die Werte von DelphiLSP, nur Protokoll).
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  TDpccGuard.Log(TDpccIdeCheck.Evaluate(mInput).LogLine);
end;

class procedure TDpccIdeInsightSwitch.StartFinished;
var
  mHint: string;
begin
  // Ab jetzt ist jede Änderung der Betriebsart eine Wahl in der laufenden Sitzung (AnnounceChoice).
  StartDone := True;
  AnnouncedMode := TDpccIdeSettings.Current.Mode;
  if not TDpccIdeSettings.SwitchPending then
  begin
    Exit;
  end;
  // Delphi 12, Package in der laufenden IDE neu geladen, während eine andere Betriebsart gewählt ist: dieselbe Zeile
  // wie nach OK, damit klar bleibt, in welcher Betriebsart die Sitzung arbeitet.
  mHint := TDpccModeState.SwitchHint(AnnouncedMode, TDpccIdeSettings.StartMode, TDpccIdeSettings.IdeVersion,
    TDpccLanguage.German);
  TDpccGuard.Log('Betriebsart: ' + mHint);
  ShowLine(TDpccModeState.SwitchHint(AnnouncedMode, TDpccIdeSettings.StartMode, TDpccIdeSettings.IdeVersion));
end;

class procedure TDpccIdeInsightSwitch.AfterOptions(AWasMode, APageMode: TDpccOperatingMode;
  const AIdeSwitchedTo: string);
var
  mTrigger: TDpccIdeContextTrigger;
  mIsMode, mBefore: TDpccOperatingMode;
begin
  // Es gilt die Betriebsart, die jetzt gespeichert ist: Plugin und Server = dpcc arbeitet, Aus = IDE (auch ohne
  // Umschalten, etwa wenn der Wechsel noch auf den Neustart wartet, sich der Tooltip geändert hat oder die IDE ihre
  // Editoroptionen zurückgeschrieben hat). Zwischen Plugin und Server ändert der Plan nichts an der IDE. Nicht die
  // beim Schließen gelesene: Wählt der Nutzer im selben OK im Code-Insight-Dialog der IDE einen Anbieter, hat
  // ProviderChosen die Betriebsart schon danach umgestellt; ein Plan mit der alten Betriebsart drehte die Wahl zurück
  // und hinterließe AtExit den falschen Anlass.
  // Delphi 12 (Auftrag MS, Schritt 2): Das ist die gewählte Betriebsart. Der Plan schreibt nur die Registry für den
  // nächsten Start; die laufende Sitzung bleibt in der Betriebsart vom Start (TDpccIdeSettings.EffectiveMode), und
  // Apply sagt die Wahl mit einer Zeile an.
  mIsMode := TDpccIdeSettings.Current.Mode;
  mTrigger := TDpccIdeContext.ModeTrigger(mIsMode);
  mBefore := mIsMode;
  if (AWasMode <> APageMode) and TDpccIdeSettings.SwitchNeedsRestart then
  begin
    // mBefore bleibt die gewählte: Unter Delphi 12 gibt es in der laufenden Sitzung keinen Wechsel.
    TDpccGuard.Log(Format('IDE-Kontext: Betriebsart mit OK gewählt: %s → %s (Delphi 12: gilt nach dem Neustart; die ' +
      'Sitzung arbeitet weiter in der Betriebsart %s)', [TDpccOperatingModes.LogName(AWasMode),
      TDpccOperatingModes.LogName(APageMode), TDpccOperatingModes.LogName(TDpccIdeSettings.EffectiveMode)]));
  end
  else if AWasMode <> APageMode then
  begin
    TDpccGuard.Log(Format('IDE-Kontext: Betriebsart mit OK umgestellt: %s → %s', [TDpccOperatingModes.LogName(AWasMode),
      TDpccOperatingModes.LogName(APageMode)]));
    // Die Seite hat die neue Betriebsart schon gespeichert: Für die Hinweise gilt die davor.
    mBefore := AWasMode;
  end;
  if mIsMode <> APageMode then
  begin
    TDpccGuard.Log(Format('IDE-Kontext: Betriebsart nach der Wahl im Code-Insight-Dialog: %s',
      [TDpccOperatingModes.LogName(mIsMode)]));
  end;
  if AIdeSwitchedTo <> '' then
  begin
    // Abgleich der beiden Stellen: Die IDE hat ihr Feld mit OK übernommen und den Anbieter sofort umgestellt.
    TDpccIdeSettingsCheck.RunningProvider := AIdeSwitchedTo;
    TDpccGuard.Log('IDE-Kontext: Die IDE hat den Anbieter mit OK selbst umgestellt: ' + AIdeSwitchedTo +
      ' (gilt sofort, ohne Neustart)');
  end;
  SwitchedNow := AIdeSwitchedTo <> '';
  try
    Apply(mTrigger, '', False, mBefore);
  finally
    SwitchedNow := False;
  end;
  // Gegenprüfung nach dem Rückschreiben der IDE: was überschrieben ist, erneut schreiben.
  TDpccMainThread.ForceQueue(TDpccFeature.Settings,
    procedure
    begin
      TDpccGuard.Run(TDpccFeature.Settings,
        procedure
        begin
          TDpccIdeInsightSwitch.Recheck(mTrigger, '', 'nach OK');
        end);
    end);
end;

class procedure TDpccIdeInsightSwitch.Recheck(ATrigger: TDpccIdeContextTrigger; const AProviderOverride,
  AReason: string);
var
  mInput: TDpccIdeCheckInput;
  mCheck: TDpccIdeContextPlan;
  mWritten: Boolean;
begin
  mWritten := True;
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  if AProviderOverride <> '' then
  begin
    mInput.ProviderId := AProviderOverride;
  end;
  mCheck := TDpccIdeContext.Plan(mInput, ATrigger);
  // Der zuletzt gewollte Stand gilt auch beim Beenden (AtExit).
  Applied := True;
  LastTrigger := ATrigger;
  LastProvider := AProviderOverride;
  if (Length(mCheck.Writes) > 0) or (Length(mCheck.MarkerWrites) > 0) or (Length(mCheck.MarkerDeletes) > 0) then
  begin
    TDpccGuard.Log('IDE-Kontext: Gegenprüfung ' + AReason + ', von der IDE überschrieben, erneut geschrieben');
    // Nur Registry und Merker; den Hauptschalter hat der Anlass selbst schon gesetzt.
    mWritten := Execute(mCheck, False);
    TDpccIdeContext.TrackUndos(SessionUndos, mInput, mCheck);
    TDpccGuard.Log(mCheck.LogLine);
  end
  else
  begin
    TDpccGuard.Log('IDE-Kontext: Gegenprüfung ' + AReason + ': nichts überschrieben');
  end;
  // Schritt 3b: wie nach Apply (etwa wenn dort das Schreiben scheiterte).
  NoteLegacyTooltips(mCheck, mWritten);
  NoteLegacyServer(mCheck, mWritten);
end;

class procedure TDpccIdeInsightSwitch.ScheduleRecheck(ATrigger: TDpccIdeContextTrigger;
  const AProviderOverride: string);
begin
  if Waiter = nil then
  begin
    Waiter := TRecheckWaiter.Create;
  end;
  Waiter.Arm(ATrigger, AProviderOverride);
end;

class procedure TDpccIdeInsightSwitch.Release;
begin
  FreeAndNil(Waiter);
end;

class procedure TDpccIdeInsightSwitch.ProviderChosen(ASelected: Boolean);
var
  mSelected: Boolean;
begin
  mSelected := ASelected;
  // Nach dem laufenden Ereignis der IDE; der Anbieter steht dann noch nicht in der Registry, deshalb ausdrücklich.
  TDpccMainThread.ForceQueue(TDpccFeature.Settings,
    procedure
    begin
      TDpccGuard.Run(TDpccFeature.Settings,
        procedure
        var
          mPlan: TDpccIdeContextPlan;
          mKeepsLsp: Boolean;
        begin
          mKeepsLsp := TDpccIdeCheck.PluginKeepsLsp(TDpccIdeSettingsCheck.BaseKey);
          // Die IDE arbeitet ab jetzt mit dem gewählten Anbieter (Statuszeilen der Optionsseite).
          if mSelected then
          begin
            TDpccIdeSettingsCheck.RunningProvider := TDpccIdeCheck.cDpccId;
          end
          else
          begin
            TDpccIdeSettingsCheck.RunningProvider := TDpccIdeCheck.cDelphiLspId;
          end;
          if mSelected and mKeepsLsp then
          begin
            // Delphi 12: Wunsch nach dpcc (Plugin; eine gewählte Betriebsart Server bleibt); der Plan stellt den
            // Anbieter in der Registry zurück auf DelphiLSP. Die Gegenprüfung nach dem Dialog liest die Registry (ohne
            // Vorgabe dpcc): Schreibt die IDE mit OK dpcc, stellt sie DelphiLSP erneut. Auch das ist nur die Wahl für
            // den nächsten Start (Auftrag MS, Schritt 2): Apply speichert die Betriebsart und sagt es mit einer Zeile
            // an, die Sitzung bleibt in der Betriebsart vom Start.
            TDpccGuard.Log('IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt (Delphi 12: dpcc arbeitet, der ' +
              'Anbieter bleibt DelphiLSP; wirkt nach dem Neustart von Delphi 12)');
            mPlan := TDpccIdeInsightSwitch.Apply(TDpccIdeContextTrigger.Start, TDpccIdeCheck.cDpccId, True);
            TDpccIdeInsightSwitch.ScheduleRecheck(TDpccIdeContext.ModeTrigger(mPlan.OperatingMode), '');
          end
          else if mSelected then
          begin
            TDpccGuard.Log('IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt');
            mPlan := TDpccIdeInsightSwitch.Apply(TDpccIdeContextTrigger.Start, TDpccIdeCheck.cDpccId, True);
            // Mit OK schreibt die IDE danach ihre Editoroptionen zurück: nach dem Dialog nachsetzen (mit der
            // Betriebsart des Plans: Plugin, eine gewählte Betriebsart Server bleibt).
            TDpccIdeInsightSwitch.ScheduleRecheck(TDpccIdeContext.ModeTrigger(mPlan.OperatingMode),
              TDpccIdeCheck.cDpccId);
          end
          else
          begin
            // Plugin bzw. Server → Aus. Delphi 12: Plugin und Server bleiben mit DelphiLSP stehen (dort ihr Anbieter).
            TDpccGuard.Log('IDE-Kontext: anderer Anbieter im Code-Insight-Dialog der IDE gewählt');
            mPlan := TDpccIdeInsightSwitch.Apply(TDpccIdeContextTrigger.Start, TDpccIdeCheck.cDelphiLspId, True);
            if mKeepsLsp and TDpccOperatingModes.Works(mPlan.OperatingMode) then
            begin
              TDpccGuard.Log(Format('IDE-Kontext: Delphi 12, Betriebsart %s bleibt (DelphiLSP ist dort der Anbieter)',
                [TDpccOperatingModes.LogName(mPlan.OperatingMode)]));
            end;
            TDpccIdeInsightSwitch.ScheduleRecheck(TDpccIdeContext.ModeTrigger(mPlan.OperatingMode),
              TDpccIdeCheck.cDelphiLspId);
          end;
        end);
    end);
end;

class procedure TDpccIdeInsightSwitch.AtExit;
var
  mInput: TDpccIdeCheckInput;
  mPlan, mRepair: TDpccIdeContextPlan;
  mWrite: TDpccIdeWrite;
  mNames: TArray<string>;
begin
  if not Applied then
  begin
    Exit;
  end;
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  if LastProvider <> '' then
  begin
    mInput.ProviderId := LastProvider;
  end;
  mPlan := TDpccIdeContext.Plan(mInput, LastTrigger);
  if Length(mPlan.Writes) > 0 then
  begin
    Execute(mPlan, False);
    TDpccGuard.Log('IDE-Kontext beim Beenden erneut geschrieben: ' + mPlan.LogLine);
  end;
  // Rückwege ohne Merker (Aus, Server → Aus, Tooltip aus): Hat die IDE beim Beenden die Werte von vor dem Rückweg
  // aus ihrem Speicher zurückgeschrieben (gesehen in Delphi 12 nach einem OK im Optionsdialog), noch einmal.
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  mRepair := Default(TDpccIdeContextPlan);
  mRepair.Writes := TDpccIdeContext.ExitRepairs(mInput, SessionUndos);
  if Length(mRepair.Writes) > 0 then
  begin
    Execute(mRepair, False);
    mNames := nil;
    for mWrite in mRepair.Writes do
    begin
      mNames := mNames + [mWrite.Name];
    end;
    TDpccGuard.Log('IDE-Kontext beim Beenden: Rückweg erneut geschrieben (die IDE hatte ihn überschrieben): ' +
      string.Join(', ', mNames));
  end;
end;

initialization

finalization
  // Sicherheitsnetz, falls Release beim Abmelden nicht lief: kein Timer überlebt das Package.
  FreeAndNil(Waiter);

end.
