unit dpcc.IDE.CodeInsight.Manager.Gotos;

// Gehe zu Definition im Code Insight-Manager, fünfte Stufe der Klassenkette (… Crashes → Gotos → Manager): einen
// Sprungwunsch im Hintergrund fragen und höchstens cWaitMs warten (AskDefinition), ihn während des Starts merken und
// danach fragen (RememberStartGoto, ResumeStartGoto), nachgereichte Sprungziele (LateGoto), die Rückmeldung in
// dpcc.log und im Meldungsfenster (FinishGoto, GotoLog, GotoNotice, NoticeIfSelected) und das Nachhelfen beim
// Strg+Linksklick (TAssistClicks). Eigene Stufe, weil dieser Teil eigenen Zustand (FGotoGeneration, FStartGoto,
// FGotoNotices, FAssist) und Hintergrund-Threads hat; GotoDefinition selbst bleibt als Methode der Open Tools API im
// Manager und ruft die Methoden hier. Alles bis zur Aufteilung unverändert im Manager (dpcc.IDE.CodeInsight.Manager).
// Rückmeldung zu Sprüngen: Jeder Sprungwunsch ohne Ziel schreibt genau eine Zeile ins dpcc.log (TDpccGuard.Log,
// TDpccGotoLog: Ausgang samt Grund des Servers aus dpcc/noTarget, Dauer, Datei ohne Pfad, Zeile:Spalte); ein
// gelungener nur mit Diagnose = 1, ein nachgereichter immer. Den Grund (Unit nur als Package, nicht gefunden, Name
// nicht aufgelöst, keine Antwort …) zeigt das Meldungsfenster (Gruppe dpcc, TDpccGotoNotice), dieselbe Meldung nicht
// mehrfach hintereinander; verworfene späte Antworten (Cursor bewegt, andere Datei, neuer Sprung) nur im Protokoll.
// Startet der Server noch, merkt sich GotoDefinition den Wunsch (FStartGoto, Meldung „dpcc startet noch“);
// SessionStartDone fragt ihn nach dem Start im Hintergrund, die Antwort läuft über LateGoto mit derselben Prüfung.
// Nachhelfen beim Strg+Linksklick (TAssistClicks, Regel TDpccAssistJump in dpcc.Core.Editor.Navigation): In Delphi 12
// bleibt in den Betriebsarten Plugin und Server DelphiLSP der Code-Insight-Manager; die IDE ruft GotoDefinition dieses
// Managers dort nie. Kennt DelphiLSP ein Ziel nicht, springt die IDE nicht. Der Manager hört deshalb die Mausklicks
// des Editors mit (INTACodeEditorEvents; der Klick lässt sich dort nicht verschlucken und wird es auch nicht), fragt
// bei Strg+Linksklick auf ein Wort den Sprachserver von dpcc im Hintergrund und springt selbst, wenn die Antwort da
// ist, die Frist cGraceMs seit dem Loslassen der Maustaste um ist und die IDE dann noch in derselben Datei im Wort
// der Klickstelle (oder am Cursor von vorher) steht. Der Hauptthread wartet nie: Der Klick reiht das Fragen ein
// (ForceQueue), ein Zeitgeber prüft den offenen Klick im Takt cPollMs. Nur angelegt, wo die IDE DelphiLSP behält
// (TDpccIdeCheck.PluginKeepsLsp); in Delphi 13 gibt es die Anbindung nicht. Jeder Klick schreibt seinen Ausgang als
// eine Zeile ins dpcc.log („Gehe zu Definition: Nachhelfen: …“), mit Ablaufprotokoll dazu Stelle, Wort und die
// Schritte der Sitzung. UNGEPRÜFT (ohne IDE nicht prüfbar): ob die Benachrichtigung vor oder nach der eigenen
// Verarbeitung des Klicks durch die IDE kommt und ob die IDE den Cursor beim Strg+Klick versetzt; die Regel lässt
// deshalb den Cursor im Wort der Klickstelle wie an der Stelle von vorher gelten.

interface

uses
  System.SysUtils,
  ToolsAPI,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.IDE.CodeInsight.Manager.Crashes,
  dpcc.IDE.CodeInsight.Manager.Queries,
  dpcc.Core.Editor.Navigation;

type
  /// <summary>Gehe zu Definition: Sprungwünsche, nachgereichte Ziele, Rückmeldung und Nachhelfen beim
  /// Strg+Linksklick.</summary>
  TDpccCodeInsightGotos = class(TDpccCodeInsightCrashes)
  protected type
    /// <summary>Was ein Sprungwunsch für Protokoll und Rückmeldung liefert.</summary>
    TGotoReport = record
      /// <summary>Stelle des Wunschs; gilt nur mit HasPlace (nach GotoPlace).</summary>
      Place: TDpccGotoPlace;
      HasPlace: Boolean;
      /// <summary>Grund des Servers ohne Ziel (NotFound).</summary>
      NoTarget: TDpccNoTarget;
      /// <summary>Fehlertext (TimedOut, NotOffered, Failed) bzw. Grund bei NoSession; '' ohne.</summary>
      Detail: string;
      /// <summary>NoSession: dpcc ist für die Datei zuständig, aber kein Server läuft (sonst Hauptschalter aus,
      /// Manager abgeschaltet oder Datei nicht von dpcc).</summary>
      Responsible: Boolean;
      /// <summary>Kennung im Ablaufprotokoll (LOG1); 0 = nicht protokolliert.</summary>
      Flow: Integer;
    end;
  private
    /// <summary>Rückmeldungen zu Sprüngen im Meldungsfenster, gegen Fluten (nur Hauptthread).</summary>
    FGotoNotices: TDpccNoticeRepeat;
    /// <summary>Nachgereichtes Sprungziel (Hauptthread): springen, wenn es noch passt, sonst verwerfen; jeder Ausgang
    /// als Zeile im dpcc.log, ein Grund ohne Ziel auch im Meldungsfenster.</summary>
    procedure LateGoto(const AOrigin: TDpccGotoOrigin; const AAnswer: TDpccAnswer);
    /// <summary>AText im Meldungsfenster (Gruppe dpcc), dieselbe Meldung nicht mehrfach hintereinander.</summary>
    procedure GotoNotice(const AText: string);
    /// <summary>Für GotoPlace: Zeilen unter der Kennung AFlow ins Ablaufprotokoll (LOG1); nil bei AFlow = 0, dann
    /// baut GotoPlace keinen Text.</summary>
    function GotoPlaceLog(AFlow: Integer): TProc<string>;
  protected
    /// <summary>Laufende Nummer der Sprungwünsche: Ein nachgereichtes Ziel gilt nur für den neuesten. Nur
    /// Hauptthread.</summary>
    FGotoGeneration: Cardinal;
    /// <summary>Sprungwunsch, der auf den Start der Sitzung wartet (Origin.Generation 0 = keiner). Nur Hauptthread.
    /// </summary>
    FStartGoto: TDpccGotoPlace;
    /// <summary>Nachhelfen beim Strg+Linksklick (TAssistClicks im Implementierungsteil); nil, wo dpcc selbst der
    /// Code-Insight-Manager ist (Delphi 13), und nach Shutdown. Nur Hauptthread.</summary>
    FAssist: TObject;
    /// <summary>AWork in einem Hintergrund-Thread (FThreads); der Stopp im Hintergrund wartet über das
    /// Leerlauf-Signal (BeginServerCommand), bevor er die Sitzung freigibt. AWork beendet das Signal selbst.</summary>
    procedure StartWork(const AWork: TProc);
    /// <summary>Sprungwunsch an AView: abgleichen, im Hintergrund fragen, höchstens cWaitMs warten. Deferred, wenn
    /// die Antwort später kommt (LateGoto). Unerwartete Fehler kommen als Exception (AReport ist dann schon gefüllt).
    /// </summary>
    function AskDefinition(const AView: IOTAEditView; AIndex: Integer; out AFileName: string;
      out ALine: Integer; var AReport: TGotoReport): TDpccGotoOutcome;
    /// <summary>Der Server startet noch: Stelle des Wunschs an AView merken (FStartGoto); Starting, oder NoView
    /// außerhalb des Puffers.</summary>
    function RememberStartGoto(const AView: IOTAEditView; var AReport: TGotoReport): TDpccGotoOutcome;
    /// <summary>Gemerkten Sprungwunsch nach dem Start fragen, wenn er noch passt (Datei, Cursor, Alter, Text); die
    /// Antwort geht wie eine nachgereichte über LateGoto. Sonst verwerfen (Zeile im Protokoll).</summary>
    procedure ResumeStartGoto(const APlace: TDpccGotoPlace; AAdopted: Boolean);
    /// <summary>Ausgang eines Sprungwunschs aus GotoDefinition: Zeile im dpcc.log (ohne Ziel immer, mit Ziel nur mit
    /// Diagnose = 1) und Rückmeldung im Meldungsfenster. Deferred und Starting schreiben ihre Zeile später.</summary>
    procedure FinishGoto(AOutcome: TDpccGotoOutcome; const AReport: TGotoReport; const AView: IOTAEditView;
      AStartedMs: UInt64);
    /// <summary>Zeile „Gehe zu Definition: AOutcome nach n ms, Datei Zeile:Spalte (Maus|Cursor)“ ins dpcc.log; nur
    /// bei AAlways oder mit Diagnose = 1.</summary>
    procedure GotoLog(AAlways: Boolean; const AOutcome: string; const AOrigin: TDpccGotoOrigin);
    /// <summary>Einmal je Sitzung (NAV): Ist dpcc für die Datei im Editor der gewählte Anbieter, eine Zeile im
    /// Meldungsfenster, was dann fehlt und dass Strg+Klick über dpcc läuft.</summary>
    procedure NoticeIfSelected;
    /// <summary>Nachhelfen beim Strg+Linksklick anlegen (FAssist, TAssistClicks im Implementierungsteil); ruft der
    /// Konstruktor des Managers, wo die IDE DelphiLSP behält.</summary>
    procedure CreateAssist;
  end;

implementation

uses
  Winapi.Windows,
  System.Classes,
  System.Types,
  System.UITypes,
  Vcl.Controls,
  Vcl.ExtCtrls,
  ToolsAPI.Editor,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.SessionStart,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Hangs,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Flow,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Foundation.Navigation,
  dpcc.Core.Localization.Language,
  dpcc.IDE.CodeInsight.Manager.State,
  dpcc.IDE.CodeInsight.Manager.Common;

type
  /// <summary>Nachhelfen beim Strg+Linksklick (Kopf der Unit; Regel TDpccAssistJump): Mausklicks des Editors mithören,
  /// den Sprachserver von dpcc im Hintergrund fragen und springen, wenn die IDE es nicht selbst getan hat. Höchstens
  /// ein offener Klick. Gehört dem Manager (FAssist), lebt bis Shutdown; nur Hauptthread.</summary>
  TAssistClicks = class
  private type
    TEvents = class(TNTACodeEditorNotifier)
    protected
      function AllowedEvents: TCodeEditorEvents; override;
    end;
  private
    FManager: TDpccCodeInsightGotos;
    FEvents: TEvents;
    FEventsRef: INTACodeEditorEvents;
    FIndex: Integer;
    /// <summary>Läuft nur, solange ein Klick offen ist.</summary>
    FTimer: TTimer;
    /// <summary>Ein Klick ist offen (die Felder darunter gelten).</summary>
    FOpen: Boolean;
    /// <summary>Check läuft gerade (der Sprung kann Meldungen der IDE abarbeiten lassen).</summary>
    FChecking: Boolean;
    /// <summary>Stelle des Klicks; Text bleibt leer (nur zum Abgleich gelesen).</summary>
    FPlace: TDpccGotoPlace;
    /// <summary>Anfrage an den Server; nil, solange nicht gefragt ist (die Sitzung startet noch).</summary>
    FSlot: IDpccAnswerSlot;
    /// <summary>„dpcc startet noch“ steht schon im Ablaufprotokoll.</summary>
    FStartNoted: Boolean;
    /// <summary>Loslassen der Maustaste; 0 = noch gedrückt.</summary>
    FReleasedMs: UInt64;
    FDragged: Boolean;
    /// <summary>Editor und Stelle des Drückens (Clientkoordinaten), nur zum Vergleich beim Loslassen.</summary>
    FEditor: Pointer;
    FDown: TPoint;
    procedure EditorMouseDown(const Editor: TWinControl; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure EditorMouseUp(const Editor: TWinControl; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure TimerTick(Sender: TObject);
    /// <summary>Mausklick im Editor: Ist er ein Fall fürs Nachhelfen (TDpccAssistJump.Gate), wird er der offene Klick
    /// und das Fragen eingereiht. Liest nur Klickstelle und Cursor, nie den Puffer.</summary>
    procedure Click(const AEditor: TWinControl; AButton: TMouseButton; AShift: TShiftState; AX, AY: Integer);
    /// <summary>Den offenen Klick beurteilen (TDpccAssistJump.Verdict): fragen, sobald die Sitzung steht; warten;
    /// springen oder mit einer Zeile beenden. Wartet nie auf den Server.</summary>
    procedure Check;
    /// <summary>Puffer abgleichen und die Anfrage im Hintergrund starten. False ohne Anfrage: AGiveUp nennt den Grund
    /// zum Aufgeben, '' = die Sitzung startet noch (später wieder versuchen).</summary>
    function TryAsk(out AGiveUp: string): Boolean;
    /// <summary>Den offenen Klick schließen (Zeitgeber aus), ohne Zeile.</summary>
    procedure Close;
    /// <summary>Den offenen Klick schließen und seinen Ausgang AText schreiben.</summary>
    procedure Finish(const AText: string);
    /// <summary>Ausgang AText des Klicks AOrigin: Zeile der Kette im Ablaufprotokoll und immer eine Zeile im dpcc.log.
    /// </summary>
    class procedure Report(const AOrigin: TDpccGotoOrigin; const AText: string); static;
  public
    constructor Create(AManager: TDpccCodeInsightGotos);
    destructor Destroy; override;
    /// <summary>Eingereiht nach dem Klick AGeneration (TDpccMainThread.ForceQueue): prüfen und fragen, wenn er noch
    /// der offene ist.</summary>
    procedure Ask(AGeneration: Cardinal);
  end;

const
  /// <summary>Namen für die gedrosselten Zeilen im Protokoll (TDpccGuard.ReportProviderSlow: je Name höchstens eine
  /// Zeile je Minute).</summary>
  cGotoSlowName = 'Gehe zu Definition';
  cGotoLateName = 'Gehe zu Definition (nachgereicht)';

/// <summary>„Maus“ (Strg+Klick) bzw. „Cursor“ als Quelle der Stelle.</summary>
function PlaceSource(AMouse: Boolean): string;
begin
  if AMouse then
  begin
    Result := 'Maus';
  end
  else
  begin
    Result := 'Cursor';
  end;
end;

/// <summary>Ziel einer nachgereichten Antwort fürs Ablaufprotokoll: Stelle, „kein Ziel“ oder der Fehler.</summary>
function LateTargetText(const AAnswer: TDpccAnswer): string;
begin
  if AAnswer.Error <> TDpccAnswerError.None then
  begin
    Result := 'Fehler (' + AAnswer.ErrorText + ')';
  end
  else if TDpccCodeInsightQueries.TargetOf(AAnswer) then
  begin
    Result := TDpccFlow.PlaceText(AAnswer.FileName, AAnswer.Line + 1, AAnswer.Character);
  end
  else
  begin
    Result := 'keins';
  end;
end;

/// <summary>Nachgereichtes Sprungziel im Hauptthread: an den lebenden Manager, sonst verworfen.</summary>
procedure DeliverLateGoto(const AOrigin: TDpccGotoOrigin; const AAnswer: TDpccAnswer);
var
  mManager: TObject;
begin
  mManager := LiveManagerObject;
  if mManager is TDpccCodeInsightGotos then
  begin
    TDpccCodeInsightGotos(mManager).LateGoto(AOrigin, AAnswer);
  end;
end;

/// <summary>Aus dem Hintergrund-Thread: AAnswer über TDpccMainThread.Queue nachreichen (beim Entladen verworfen).
/// </summary>
procedure QueueLateGoto(const AOrigin: TDpccGotoOrigin; const AAnswer: TDpccAnswer);
var
  mOrigin: TDpccGotoOrigin;
  mAnswer: TDpccAnswer;
begin
  mOrigin := AOrigin;
  mAnswer := AAnswer;
  TDpccMainThread.Queue(TDpccFeature.GoToDefinition,
    procedure
    begin
      DeliverLateGoto(mOrigin, mAnswer);
    end);
end;

/// <summary>Arbeit des Hintergrund-Threads für einen Sprungwunsch: GotoTargetAt ohne Abgleich (Sync vorher im
/// Hauptthread), Antwort in ASlot; kam sie für den Hauptthread zu spät, reicht der Thread sie nach. Hält nur die
/// Sitzung (der Stopp wartet über ASignals), den Slot und Kopien, nie den Manager.</summary>
function GotoWork(ASession: TLspSession; const ASignals: IDpccIdleSignals; const ASlot: IDpccAnswerSlot;
  const APlace: TDpccGotoPlace): TProc;
var
  mSession: TLspSession;
  mSignals: IDpccIdleSignals;
  mSlot: IDpccAnswerSlot;
  mOrigin: TDpccGotoOrigin;
  mLineText: string;
begin
  mSession := ASession;
  mSignals := ASignals;
  mSlot := ASlot;
  mOrigin := APlace.Origin;
  mLineText := APlace.LineText;
  Result :=
    procedure
    var
      mAnswer: TDpccAnswer;
      mLocation: TLspLocation;
      mNoTarget: TDpccNoTarget;
    begin
      try
        try
          TThread.NameThreadForDebugging('dpcc.GotoDefinition');
          mAnswer := Default(TDpccAnswer);
          try
            // Mit der Kennung des Ablaufprotokolls (LOG1): Die Sitzung schreibt declaration, OnTarget und definition.
            mAnswer.Found := mSession.GotoTargetAt(mOrigin.FileName, mLineText, mOrigin.AtLine - 1,
              mOrigin.AtCharacter, TDpccLateAnswers.cMaxAgeMs, mLocation, mNoTarget, mOrigin.FlowId);
            mAnswer.FileName := mLocation.FileName;
            mAnswer.Line := mLocation.Line;
            mAnswer.Character := mLocation.Character;
            mAnswer.NoTarget := mNoTarget;
          except
            on E: Exception do
            begin
              FailAnswer(E, mAnswer);
            end;
          end;
          // Das Alter einer späten Antwort zählt bis hier, nicht bis zur Zustellung im Hauptthread.
          mAnswer.ArrivedMs := TThread.GetTickCount64;
          if not mSlot.Complete(mAnswer) then
          begin
            if mOrigin.FlowId > 0 then
            begin
              TDpccFlow.Step(mOrigin.FlowId, TDpccFlowArea.Jump, Format('Antwort nach %d ms, der Hauptthread wartet ' +
                'nicht mehr: wird nachgereicht', [Int64(mAnswer.ArrivedMs - mOrigin.StartedMs)]));
            end;
            QueueLateGoto(mOrigin, mAnswer);
          end;
        except
          // Hintergrund-Thread: nie eine Ausnahme nach außen.
          on Exception do
          begin
          end;
        end;
      finally
        // Nie am Manager: Der Stopp im Hintergrund wartet auf dieses Signal, bevor er die Sitzung freigibt.
        mSignals.EndServerCommand;
      end;
    end;
end;

/// <summary>Eingereihtes Fragen des Nachhelfens im Hauptthread: an den lebenden Manager, sonst verworfen.</summary>
procedure DeliverAssistAsk(AGeneration: Cardinal);
var
  mManager: TObject;
begin
  mManager := LiveManagerObject;
  if (mManager is TDpccCodeInsightGotos) and (TDpccCodeInsightGotos(mManager).FAssist is TAssistClicks) then
  begin
    TAssistClicks(TDpccCodeInsightGotos(mManager).FAssist).Ask(AGeneration);
  end;
end;

/// <summary>Fragen des Nachhelfens für den Klick AGeneration einreihen (läuft nach dem laufenden Ereignis, also nie in
/// der Benachrichtigung der IDE). Der Eintrag hält weder Manager noch Anbindung.</summary>
procedure QueueAssistAsk(AGeneration: Cardinal);
var
  mGeneration: Cardinal;
begin
  mGeneration := AGeneration;
  TDpccMainThread.ForceQueue(TDpccFeature.GoToDefinition, 'Gehe zu Definition (Nachhelfen)',
    procedure
    begin
      DeliverAssistAsk(mGeneration);
    end);
end;

/// <summary>Ist die linke Maustaste (nach der Zuordnung des Nutzers) gerade gedrückt?</summary>
function LeftMouseButtonDown: Boolean;
var
  mKey: Integer;
begin
  // GetAsyncKeyState meldet die physische Taste; mit vertauschten Tasten ist die linke die physisch rechte.
  mKey := VK_LBUTTON;
  if GetSystemMetrics(SM_SWAPBUTTON) <> 0 then
  begin
    mKey := VK_RBUTTON;
  end;
  Result := GetAsyncKeyState(mKey) < 0;
end;

{ TAssistClicks.TEvents }

function TAssistClicks.TEvents.AllowedEvents: TCodeEditorEvents;
begin
  Result := [cevMouseEvents];
end;

{ TAssistClicks }

constructor TAssistClicks.Create(AManager: TDpccCodeInsightGotos);
var
  mServices: INTACodeEditorServices;
begin
  inherited Create;
  FManager := AManager;
  FIndex := -1;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := TDpccAssistJump.cPollMs;
  FTimer.OnTimer := TimerTick;
  FEvents := TEvents.Create;
  FEventsRef := FEvents;
  FEvents.OnEditorMouseDown := EditorMouseDown;
  FEvents.OnEditorMouseUp := EditorMouseUp;
  if Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    FIndex := mServices.AddEditorEventsNotifier(FEventsRef);
  end;
end;

destructor TAssistClicks.Destroy;
var
  mServices: INTACodeEditorServices;
begin
  // Erst abmelden, dann freigeben (#493).
  if (FIndex >= 0) and Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    mServices.RemoveEditorEventsNotifier(FIndex);
  end;
  FIndex := -1;
  if FEvents <> nil then
  begin
    FEvents.OnEditorMouseDown := nil;
    FEvents.OnEditorMouseUp := nil;
  end;
  FEventsRef := nil;
  FOpen := False;
  FSlot := nil;
  FreeAndNil(FTimer);
  inherited Destroy;
end;

procedure TAssistClicks.EditorMouseDown(const Editor: TWinControl; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  try
    Click(Editor, Button, Shift, X, Y);
  except
    on E: Exception do
    begin
      Close;
      ReportFailure(TDpccFeature.GoToDefinition, E);
    end;
  end;
end;

procedure TAssistClicks.EditorMouseUp(const Editor: TWinControl; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if not FOpen or (Button <> TMouseButton.mbLeft) then
  begin
    Exit;
  end;
  if FReleasedMs = 0 then
  begin
    FReleasedMs := TThread.GetTickCount64;
  end;
  // Mit gedrückter Taste gezogen (markiert oder verschoben): kein Klick.
  if (Pointer(Editor) = FEditor) and ((Abs(X - FDown.X) > GetSystemMetrics(SM_CXDRAG)) or
    (Abs(Y - FDown.Y) > GetSystemMetrics(SM_CYDRAG))) then
  begin
    FDragged := True;
  end;
end;

procedure TAssistClicks.TimerTick(Sender: TObject);
begin
  try
    Check;
  except
    on E: Exception do
    begin
      Close;
      ReportFailure(TDpccFeature.GoToDefinition, E);
    end;
  end;
end;

procedure TAssistClicks.Ask(AGeneration: Cardinal);
begin
  if not FOpen or (FPlace.Origin.Generation <> AGeneration) then
  begin
    Exit;
  end;
  try
    Check;
  except
    on E: Exception do
    begin
      Close;
      ReportFailure(TDpccFeature.GoToDefinition, E);
    end;
  end;
end;

procedure TAssistClicks.Close;
begin
  FOpen := False;
  FSlot := nil;
  FStartNoted := False;
  FPlace := Default(TDpccGotoPlace);
  if FTimer <> nil then
  begin
    FTimer.Enabled := False;
  end;
end;

class procedure TAssistClicks.Report(const AOrigin: TDpccGotoOrigin; const AText: string);
var
  mElapsed: Int64;
  mNowMs: UInt64;
begin
  mElapsed := 0;
  mNowMs := TThread.GetTickCount64;
  if (AOrigin.StartedMs > 0) and (mNowMs > AOrigin.StartedMs) then
  begin
    mElapsed := Int64(mNowMs - AOrigin.StartedMs);
  end;
  if AOrigin.FlowId > 0 then
  begin
    FlowStep(AOrigin.FlowId, Format('Nachhelfen: %s nach %d ms', [AText, mElapsed]));
  end;
  // Immer, auch wenn die IDE selbst gesprungen ist: Eine Meldung „springt nicht“ ist so ohne Raten lesbar (kam der
  // Klick an, was hat dpcc gesehen). Eine Zeile je Strg+Klick, nur wo das Nachhelfen gilt.
  TDpccGuard.Log(TDpccGotoLog.Line('Nachhelfen: ' + AText, mElapsed, AOrigin.FileName, AOrigin.AtLine,
    AOrigin.AtCharacter, True));
end;

procedure TAssistClicks.Finish(const AText: string);
var
  mOrigin: TDpccGotoOrigin;
begin
  mOrigin := FPlace.Origin;
  Close;
  Report(mOrigin, AText);
end;

procedure TAssistClicks.Click(const AEditor: TWinControl; AButton: TMouseButton; AShift: TShiftState; AX,
  AY: Integer);
var
  mActivity: IInterface;
  mView: IOTAEditView;
  mPlace: TDpccGotoPlace;
  mHasPlace, mOnWord, mIsManager: Boolean;
  mGate: TDpccAssistGate;
  mFlow: Integer;
begin
  if FManager.FShutDown then
  begin
    Exit;
  end;
  // Jeder weitere Mausklick im Editor beendet einen offenen: Der Nutzer ist weitergegangen.
  if FOpen then
  begin
    Finish(TDpccAssistJump.ResultText(TDpccAssistVerdict.Superseded, Default(TDpccAssistState),
      Default(TDpccGotoNow)));
  end;
  // Alles außer Strg+Linksklick: kein Zugriff auf Editor und Einstellungen.
  if TDpccAssistJump.Gate(True, False, True, AButton = TMouseButton.mbLeft, AShift, True) <>
    TDpccAssistGate.Go then
  begin
    Exit;
  end;
  mActivity := TDpccActivity.Scope('Strg+Klick (Nachhelfen)');
  mHasPlace := TDpccCodeInsightQueries.ClickPlace(AEditor, AX, AY, mView, mPlace, mOnWord);
  // dpcc ist der Manager: nicht neben DelphiLSP (Delphi 13) oder für diese Datei der gewählte Anbieter; die IDE fragt
  // dann GotoDefinition.
  mIsManager := not TDpccIdeSettings.PluginBesideLsp or
    (mHasPlace and not IdeListReachable(mPlace.Origin.FileName));
  mGate := TDpccAssistJump.Gate(TDpccIdeSettings.EffectiveEnabled, mIsManager,
    TDpccIdeSettings.Current.CtrlClickAssist, True, AShift, mHasPlace and mOnWord);
  // Still, wo das Nachhelfen nicht gilt: nicht im Text, keine Datei von dpcc, abgeschaltet.
  if (mGate in [TDpccAssistGate.NotCtrlLeft, TDpccAssistGate.NotWorking, TDpccAssistGate.IsManager]) or
    not mHasPlace or not FManager.Handles(mPlace.Origin.FileName) or
    TDpccGuard.Disabled(TDpccFeature.GoToDefinition) then
  begin
    Exit;
  end;
  // Ablaufprotokoll (LOG1): eine Kennung für alle Zeilen dieses Klicks; 0 = nicht protokolliert.
  mFlow := TDpccFlow.Start(TDpccFlowArea.Jump);
  if mGate <> TDpccAssistGate.Go then
  begin
    if mFlow > 0 then
    begin
      FlowStep(mFlow, Format('Strg+Klick an %s (Maus): kein Nachhelfen, %s', [TDpccFlow.PlaceText(
        mPlace.Origin.FileName, mPlace.Origin.AtLine, mPlace.Origin.AtCharacter), TDpccAssistJump.GateText(mGate)]));
    end;
    Exit;
  end;
  // Wie jeder Sprungwunsch: macht ältere, noch ausstehende ungültig.
  Inc(FManager.FGotoGeneration);
  mPlace.Origin.Generation := FManager.FGotoGeneration;
  mPlace.Origin.FlowId := mFlow;
  FPlace := mPlace;
  FSlot := nil;
  FStartNoted := False;
  FReleasedMs := 0;
  FDragged := False;
  FEditor := Pointer(AEditor);
  FDown := Point(AX, AY);
  FOpen := True;
  if mFlow > 0 then
  begin
    FlowStep(mFlow, Format('Strg+Klick (Nachhelfen): Stelle %s (Maus), Wort %s, Cursor beim Klick %d:%d; die IDE ' +
      'fragt DelphiLSP, dpcc springt nur, wenn sie %d ms nach dem Loslassen nicht gesprungen ist', [
      TDpccFlow.PlaceText(mPlace.Origin.FileName, mPlace.Origin.AtLine, mPlace.Origin.AtCharacter),
      TDpccFlow.WordText(mPlace.LineText, mPlace.Origin.AtWordStart, mPlace.Origin.AtWordEnd),
      mPlace.Origin.CaretLine, mPlace.Origin.CaretCharacter + 1, TDpccAssistJump.cGraceMs]));
  end;
  // Nie in der Benachrichtigung der IDE: Fragen braucht Sitzung, Puffertext und Abgleich.
  QueueAssistAsk(mPlace.Origin.Generation);
  FTimer.Enabled := True;
end;

function TAssistClicks.TryAsk(out AGiveUp: string): Boolean;
var
  mSession: TLspSession;
  mView: IOTAEditView;
begin
  Result := False;
  AGiveUp := '';
  if TDpccGuard.Disabled(TDpccFeature.GoToDefinition) then
  begin
    AGiveUp := 'verworfen: Gehe zu Definition ist von der Sicherung abgeschaltet (bis zum Neustart der IDE)';
    Exit;
  end;
  if not FManager.Handles(FPlace.Origin.FileName) then
  begin
    AGiveUp := 'verworfen: dpcc ist für die Datei nicht zuständig';
    Exit;
  end;
  mSession := nil;
  if not FManager.FEnabled then
  begin
    // Von der IDE abgeschaltet (SetEnabled): kein Start; eine laufende Sitzung bleibt nutzbar (wie Tooltip und
    // Tippen).
    mSession := FManager.RunningSession;
    if mSession = nil then
    begin
      AGiveUp := 'verworfen: keine Sitzung (Manager von der IDE abgeschaltet, kein Server läuft)';
      Exit;
    end;
  end
  else if not FManager.StartPending then
  begin
    // EnsureSession wartet nie; ohne Sitzung stößt es den Start an.
    if FManager.EnsureSession then
    begin
      mSession := FManager.FSession;
    end
    else if not FManager.StartPending then
    begin
      AGiveUp := 'verworfen: keine Sitzung (Server nicht gestartet, Start gesperrt oder nach Abstürzen angehalten)';
      Exit;
    end;
  end;
  if mSession = nil then
  begin
    // Der Start läuft im Hintergrund: Der Klick bleibt offen, der Zeitgeber fragt, sobald die Sitzung steht.
    if not FStartNoted then
    begin
      FStartNoted := True;
      FlowStep(FPlace.Origin.FlowId, 'dpcc startet noch: gefragt wird, sobald die Sitzung steht');
    end;
    Exit;
  end;
  if not mSession.Offers(cDefinitionMethod) then
  begin
    AGiveUp := 'kein Ziel (Server bietet keine Sprungziele)';
    Exit;
  end;
  mView := TDpccEditorBuffer.ActiveView;
  if (mView = nil) or (mView.Buffer = nil) or not SameFileName(mView.Buffer.FileName, FPlace.Origin.FileName) then
  begin
    // Andere Datei aktiv: Das Urteil des nächsten Takts beendet den Klick.
    Exit;
  end;
  try
    // Abgleich im Hauptthread: braucht den Puffertext, wartet nicht auf den Server.
    mSession.Sync(FPlace.Origin.FileName, TDpccEditorBuffer.Text(mView.Buffer));
  except
    on E: ELspClientError do
    begin
      AGiveUp := 'verworfen: Server getrennt beim Abgleich (' + TDpccGuard.ErrorText(E) + ')';
      Exit;
    end;
  end;
  FSlot := TDpccAnswerSlot.Create(FPlace.Origin.StartedMs);
  // Der Hintergrund-Thread gibt die Antwort im Slot ab; abgeholt wird sie hier im Takt (nie Await: sonst reichte der
  // Thread sie über LateGoto nach).
  FManager.StartWork(GotoWork(mSession, FManager.FSignals, FSlot, FPlace));
  FlowStep(FPlace.Origin.FlowId, 'Server im Hintergrund gefragt');
  Result := True;
end;

procedure TAssistClicks.Check;
var
  mState: TDpccAssistState;
  mNow: TDpccGotoNow;
  mAnswer: TDpccAnswer;
  mVerdict: TDpccAssistVerdict;
  mOrigin: TDpccGotoOrigin;
  mLineText, mGiveUp, mText, mFileName, mProblem: string;
  mLine, mCharacter: Integer;
  mOpened: Boolean;
begin
  if not FOpen then
  begin
    FTimer.Enabled := False;
    Exit;
  end;
  if FChecking then
  begin
    Exit;
  end;
  FChecking := True;
  try
    if FManager.FShutDown then
    begin
      Close;
      Exit;
    end;
    // Das Loslassen meldet der Editor (EditorMouseUp); kam die Benachrichtigung nicht an, gilt der Stand der Taste.
    if (FReleasedMs = 0) and not LeftMouseButtonDown then
    begin
      FReleasedMs := TThread.GetTickCount64;
    end;
    mState := Default(TDpccAssistState);
    mState.Origin := FPlace.Origin;
    mState.ReleasedMs := FReleasedMs;
    mState.Dragged := FDragged;
    mAnswer := Default(TDpccAnswer);
    if (FSlot <> nil) and FSlot.Done then
    begin
      mAnswer := FSlot.Answer;
      mState.Answered := True;
      mState.Found := TDpccCodeInsightQueries.TargetOf(mAnswer);
      mState.TargetFile := mAnswer.FileName;
      mState.TargetLine := mAnswer.Line;
      mState.TargetCharacter := mAnswer.Character;
    end;
    mNow := TDpccCodeInsightQueries.GotoNow(FManager.FGotoGeneration);
    mNow.ArrivedMs := mAnswer.ArrivedMs;
    mState.Edited := TDpccCodeInsightQueries.ActiveLineText(FPlace.Origin.FileName, FPlace.Origin.AtLine,
      mLineText) and (mLineText <> FPlace.LineText);
    mVerdict := TDpccAssistJump.Verdict(mState, mNow, TDpccAssistJump.cGraceMs, TDpccLateAnswers.cMaxAgeMs);
    case mVerdict of
      TDpccAssistVerdict.Wait:
        begin
          if FSlot = nil then
          begin
            // Noch nicht gefragt: jetzt, wenn die Sitzung steht.
            if not TryAsk(mGiveUp) and (mGiveUp <> '') then
            begin
              Finish(mGiveUp);
            end;
          end
          else if mNow.NowMs >= FPlace.Origin.StartedMs + TDpccLateAnswers.cMaxAgeMs then
          begin
            // Obergrenze auch mit Antwort, etwa bei lange gehaltener Maustaste.
            Finish(TDpccAssistJump.ResultText(TDpccAssistVerdict.TooOld, mState, mNow));
          end;
        end;
      TDpccAssistVerdict.Jump:
        begin
          mText := TDpccAssistJump.ResultText(mVerdict, mState, mNow);
          mOrigin := FPlace.Origin;
          mFileName := mState.TargetFile;
          mLine := mState.TargetLine;
          mCharacter := mState.TargetCharacter;
          // Erst schließen: Das Öffnen der Datei kann Meldungen abarbeiten lassen (Zeitgeber, weiterer Klick).
          Close;
          mOpened := False;
          mProblem := '';
          TDpccGuard.RunIde(
            procedure
            begin
              mOpened := TDpccIdeNavigation.TryGoToLocation(mFileName, mLine, mCharacter, mProblem);
            end);
          if mOpened then
          begin
            FManager.FGotoNotices.Reset;
          end
          else
          begin
            mText := 'Fehler beim Öffnen des Ziels (' + mProblem + ')';
          end;
          Report(mOrigin, mText);
        end;
      TDpccAssistVerdict.NoTarget:
        begin
          if mAnswer.Error <> TDpccAnswerError.None then
          begin
            Finish('kein Ziel (Anfrage fehlgeschlagen: ' + TDpccGuard.MessageText(mAnswer.ErrorText) + ')');
          end
          else
          begin
            Finish(TDpccGotoLog.NoTargetOutcome(TDpccCodeInsightQueries.NoTargetOf(mAnswer)));
          end;
        end;
    else
      Finish(TDpccAssistJump.ResultText(mVerdict, mState, mNow));
    end;
  finally
    FChecking := False;
  end;
end;

{ TDpccCodeInsightGotos }

procedure TDpccCodeInsightGotos.CreateAssist;
begin
  FAssist := TAssistClicks.Create(Self);
end;

procedure TDpccCodeInsightGotos.StartWork(const AWork: TProc);
begin
  // Vor dem Start: Der Thread beendet das Signal, auch wenn er sofort fertig ist.
  FSignals.BeginServerCommand;
  try
    FThreads.Start(AWork);
  except
    FSignals.EndServerCommand;
    raise;
  end;
end;

function TDpccCodeInsightGotos.AskDefinition(const AView: IOTAEditView; AIndex: Integer; out AFileName: string;
  out ALine: Integer; var AReport: TGotoReport): TDpccGotoOutcome;
var
  mSlot: IDpccAnswerSlot;
  mAnswer: TDpccAnswer;
begin
  AFileName := '';
  ALine := 0;
  if not TDpccCodeInsightQueries.GotoPlace(AView, GotoPlaceLog(AReport.Flow), AReport.Place) then
  begin
    Exit(TDpccGotoOutcome.NoView);
  end;
  AReport.HasPlace := True;
  AReport.Place.Origin.FlowId := AReport.Flow;
  if AReport.Flow > 0 then
  begin
    TDpccFlow.Step(AReport.Flow, TDpccFlowArea.Jump, Format('Stelle %s (%s), Wort %s', [TDpccFlow.PlaceText(
      AReport.Place.Origin.FileName, AReport.Place.Origin.AtLine, AReport.Place.Origin.AtCharacter),
      PlaceSource(AReport.Place.Mouse), TDpccFlow.WordText(AReport.Place.LineText,
      AReport.Place.Origin.AtWordStart, AReport.Place.Origin.AtWordEnd)]));
  end;
  // Jeder Sprungwunsch macht ältere, noch ausstehende ungültig (auch einen, der auf den Start wartet).
  Inc(FGotoGeneration);
  AReport.Place.Origin.Generation := FGotoGeneration;
  // Abgleich im Hauptthread: braucht den Puffertext, wartet nicht auf den Server.
  FSession.Sync(AReport.Place.Origin.FileName, AReport.Place.Text);
  mSlot := TDpccAnswerSlot.Create(AReport.Place.Origin.StartedMs);
  StartWork(GotoWork(FSession, FSignals, mSlot, AReport.Place));
  if not mSlot.Await(TDpccLateAnswers.cWaitMs) then
  begin
    // Die Anfrage läuft weiter (nicht abgebrochen); die IDE bricht still ab, LateGoto meldet später den Ausgang.
    TDpccGuard.ReportProviderSlow(cGotoSlowName, Format('keine Antwort innerhalb von %d ms, Sprung wird nachgereicht',
      [TDpccLateAnswers.cWaitMs]));
    if AReport.Flow > 0 then
    begin
      FlowStep(AReport.Flow, Format('keine Antwort binnen %d ms: die IDE bekommt kein Ziel, der Sprung wird ' +
        'nachgereicht (LateGoto, höchstens %d s nach dem Klick)', [TDpccLateAnswers.cWaitMs,
        TDpccLateAnswers.cMaxAgeMs div 1000]));
    end;
    Exit(TDpccGotoOutcome.Deferred);
  end;
  mAnswer := mSlot.Answer;
  case mAnswer.Error of
    TDpccAnswerError.MethodNotFound:
      begin
        // Erst jetzt als fehlend erkannt (-32601): Server ohne Sprungziele.
        FlowStep(AReport.Flow, 'Ende: Server ohne Sprungziele (-32601): ' + mAnswer.ErrorText);
        AReport.Detail := TDpccGuard.MessageText(mAnswer.ErrorText);
        Exit(TDpccGotoOutcome.NotOffered);
      end;
    TDpccAnswerError.ClientError:
      begin
        // Beendeter Server: erwartbar, keine Sicherung.
        FlowStep(AReport.Flow, 'Ende: Server getrennt oder Zeitlimit: ' + mAnswer.ErrorText);
        AReport.Detail := TDpccGuard.MessageText(mAnswer.ErrorText);
        Exit(TDpccGotoOutcome.TimedOut);
      end;
    TDpccAnswerError.Other:
      begin
        // Wie ein Fehler im Hauptthread: Meldung und Sicherung (GotoDefinition).
        raise Exception.Create(mAnswer.ErrorText);
      end;
  end;
  Result := TDpccGotoOutcome.NotFound;
  if TDpccCodeInsightQueries.TargetOf(mAnswer) then
  begin
    AFileName := mAnswer.FileName;
    ALine := mAnswer.Line;
    Result := TDpccGotoOutcome.Found;
    if AReport.Flow > 0 then
    begin
      FlowStep(AReport.Flow, Format('Antwort der Sitzung nach %d ms: %s', [Int64(mAnswer.ArrivedMs -
        AReport.Place.Origin.StartedMs), TDpccFlow.PlaceText(mAnswer.FileName, mAnswer.Line + 1,
        mAnswer.Character)]));
    end;
  end
  else
  begin
    AReport.NoTarget := TDpccCodeInsightQueries.NoTargetOf(mAnswer);
    if AReport.Flow > 0 then
    begin
      FlowStep(AReport.Flow, 'Antwort der Sitzung: ' + TDpccGotoLog.NoTargetOutcome(AReport.NoTarget));
    end;
  end;
end;

function TDpccCodeInsightGotos.RememberStartGoto(const AView: IOTAEditView;
  var AReport: TGotoReport): TDpccGotoOutcome;
begin
  if not TDpccCodeInsightQueries.GotoPlace(AView, GotoPlaceLog(AReport.Flow), AReport.Place) then
  begin
    Exit(TDpccGotoOutcome.NoView);
  end;
  AReport.HasPlace := True;
  AReport.Place.Origin.FlowId := AReport.Flow;
  if AReport.Flow > 0 then
  begin
    FlowStep(AReport.Flow, Format('Stelle %s (%s), Wort %s; gemerkt bis zum Start', [TDpccFlow.PlaceText(
      AReport.Place.Origin.FileName, AReport.Place.Origin.AtLine, AReport.Place.Origin.AtCharacter),
      PlaceSource(AReport.Place.Mouse), TDpccFlow.WordText(AReport.Place.LineText, AReport.Place.Origin.AtWordStart,
      AReport.Place.Origin.AtWordEnd)]));
  end;
  // Wie ein Sprungwunsch an den Server: Ein neuerer (oder ein späterer Klick) macht ihn ungültig.
  Inc(FGotoGeneration);
  AReport.Place.Origin.Generation := FGotoGeneration;
  FStartGoto := AReport.Place;
  Result := TDpccGotoOutcome.Starting;
end;

procedure TDpccCodeInsightGotos.ResumeStartGoto(const APlace: TDpccGotoPlace; AAdopted: Boolean);
var
  mActivity: IInterface;
  mNow: TDpccGotoNow;
  mVerdict: TDpccGotoVerdict;
  mView: IOTAEditView;
  mSlot: IDpccAnswerSlot;
begin
  mActivity := TDpccActivity.Scope('Gehe zu Definition (nach dem Start)');
  if not AAdopted or (FSession = nil) then
  begin
    GotoLog(True, 'nach dem Start verworfen: Start fehlgeschlagen oder verworfen', APlace.Origin);
    Exit;
  end;
  if FShutDown or not FEnabled or TDpccGuard.Disabled(TDpccFeature.GoToDefinition) then
  begin
    GotoLog(True, 'nach dem Start verworfen: dpcc abgeschaltet', APlace.Origin);
    Exit;
  end;
  // Dieselbe Prüfung wie für eine nachgereichte Antwort, nur noch ohne Antwort (Ziel angenommen).
  mNow := TDpccCodeInsightQueries.GotoNow(FGotoGeneration);
  mVerdict := TDpccLateGoto.Verdict(APlace.Origin, mNow, True, TDpccLateAnswers.cMaxAgeMs);
  if mVerdict <> TDpccGotoVerdict.Jump then
  begin
    GotoLog(True, Format('nach dem Start verworfen: %s (Start nach %d ms)', [TDpccLateGoto.VerdictText(mVerdict),
      Int64(TDpccLateGoto.AgeMs(APlace.Origin, mNow))]), APlace.Origin);
    Exit;
  end;
  // Der Puffer muss noch der vom Klick sein: Die Stelle bezieht sich auf diesen Text.
  mView := TDpccEditorBuffer.ActiveView;
  if (mView = nil) or (mView.Buffer = nil) or (TDpccEditorBuffer.Text(mView.Buffer) <> APlace.Text) then
  begin
    GotoLog(True, 'nach dem Start verworfen: Text geändert', APlace.Origin);
    Exit;
  end;
  if not FSession.Offers(cDefinitionMethod) then
  begin
    GotoLog(True, 'nach dem Start: Server bietet keine Sprungziele', APlace.Origin);
    GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.NotOffered, '', 0, False));
    Exit;
  end;
  FlowStep(APlace.Origin.FlowId, 'nach dem Start: frage den Server, die Antwort geht über LateGoto');
  FSession.Sync(APlace.Origin.FileName, APlace.Text);
  mSlot := TDpccAnswerSlot.Create(APlace.Origin.StartedMs);
  StartWork(GotoWork(FSession, FSignals, mSlot, APlace));
  // Nicht warten: Ab jetzt reicht der Thread die Antwort nach (LateGoto). War er schon fertig, gleich hier.
  if mSlot.Await(0) then
  begin
    LateGoto(APlace.Origin, mSlot.Answer);
  end;
end;

procedure TDpccCodeInsightGotos.LateGoto(const AOrigin: TDpccGotoOrigin; const AAnswer: TDpccAnswer);
var
  mActivity: IInterface;
  mVerdict: TDpccGotoVerdict;
  mNow: TDpccGotoNow;
  mCurrent, mOpened: Boolean;
  mArrival, mFileName, mProblem, mFlowText: string;
  mLine, mCharacter: Integer;
begin
  // Abgebaut: Protokoll und Editor gehören nicht mehr uns.
  if FShutDown then
  begin
    Exit;
  end;
  mActivity := TDpccActivity.Scope('Gehe zu Definition (nachgereicht)');
  mNow := TDpccCodeInsightQueries.GotoNow(FGotoGeneration);
  mNow.ArrivedMs := AAnswer.ArrivedMs;
  mArrival := Format(' (Antwort nach %d ms)', [Int64(TDpccLateGoto.AgeMs(AOrigin, mNow))]);
  // Nur der neueste Sprungwunsch bekommt eine Meldung; ältere stehen nur im Protokoll.
  mCurrent := AOrigin.Generation = FGotoGeneration;
  // Ablaufprotokoll (LOG1); ohne Kennung (vor dem Einschalten gefragt) wie bisher nur mit Diagnose = 1.
  if Diagnosing then
  begin
    mFlowText := Format('LateGoto: Antwort nach %d ms, Cursor jetzt %s %d:%d, gefragt %d:%d, Cursor beim Fragen ' +
      '%d:%d; Ziel %s', [Int64(TDpccLateGoto.AgeMs(AOrigin, mNow)), TDpccFlow.FileText(mNow.FileName),
      mNow.CaretLine, mNow.CaretCharacter + 1, AOrigin.AtLine, AOrigin.AtCharacter + 1, AOrigin.CaretLine,
      AOrigin.CaretCharacter + 1, LateTargetText(AAnswer)]);
    if AOrigin.FlowId > 0 then
    begin
      FlowStep(AOrigin.FlowId, mFlowText);
    end
    else
    begin
      Diagnose('Gehe zu Definition nachgereicht: ' + mFlowText);
    end;
  end;
  if not FEnabled or TDpccGuard.Disabled(TDpccFeature.GoToDefinition) then
  begin
    GotoLog(True, 'nachgereicht verworfen: dpcc abgeschaltet' + mArrival, AOrigin);
    Exit;
  end;
  if AAnswer.Error <> TDpccAnswerError.None then
  begin
    // Auch ein spätes Zeitlimit nicht stumm: gedrosselt ins Protokoll, dazu die Zeile zum Sprung.
    TDpccGuard.ReportProviderSlow(cGotoLateName, AAnswer.ErrorText);
    case AAnswer.Error of
      TDpccAnswerError.MethodNotFound:
        begin
          GotoLog(True, 'nachgereicht: Server bietet keine Sprungziele' + mArrival, AOrigin);
          if mCurrent then
          begin
            GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.NotOffered, '', 0,
              False));
          end;
        end;
      TDpccAnswerError.ClientError:
        begin
          if TDpccLateGoto.AgeMs(AOrigin, mNow) >= TDpccLateAnswers.cMaxAgeMs then
          begin
            GotoLog(True, 'nachgereicht: Zeitlimit' + mArrival, AOrigin);
            if mCurrent then
            begin
              GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.TimedOut, '',
                TDpccLateAnswers.cMaxAgeMs div 1000, False));
            end;
          end
          else
          begin
            GotoLog(True, 'nachgereicht: Server getrennt, ' + TDpccGuard.MessageText(AAnswer.ErrorText) + mArrival,
              AOrigin);
            if mCurrent then
            begin
              GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.ServerLost, '', 0,
                False));
            end;
          end;
        end;
    else
      GotoLog(True, 'nachgereicht: Fehler ' + TDpccGuard.MessageText(AAnswer.ErrorText) + mArrival, AOrigin);
    end;
    Exit;
  end;
  mVerdict := TDpccLateGoto.Verdict(AOrigin, mNow, TDpccCodeInsightQueries.TargetOf(AAnswer),
    TDpccLateAnswers.cMaxAgeMs);
  case mVerdict of
    TDpccGotoVerdict.NoTarget:
      begin
        GotoLog(True, 'nachgereicht ' + TDpccGotoLog.NoTargetOutcome(TDpccCodeInsightQueries.NoTargetOf(AAnswer)) +
          mArrival, AOrigin);
        if mCurrent then
        begin
          GotoNotice(TDpccGotoNotice.ForNoTarget(TDpccTextLanguage.Current,
            TDpccCodeInsightQueries.NoTargetOf(AAnswer)));
        end;
        Exit;
      end;
    TDpccGotoVerdict.TooOld:
      begin
        // Eine Antwort nach der Frist: für den Nutzer wie keine Antwort.
        GotoLog(True, 'nachgereicht verworfen: zu spät' + mArrival, AOrigin);
        GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.TimedOut, '',
          TDpccLateAnswers.cMaxAgeMs div 1000, False));
        Exit;
      end;
    TDpccGotoVerdict.CursorMoved:
      begin
        GotoLog(True, Format('nachgereicht verworfen: Cursor bewegt (jetzt %d:%d)%s', [mNow.CaretLine,
          mNow.CaretCharacter + 1, mArrival]), AOrigin);
        Exit;
      end;
    TDpccGotoVerdict.Superseded, TDpccGotoVerdict.OtherFile:
      begin
        GotoLog(True, 'nachgereicht verworfen: ' + TDpccLateGoto.VerdictText(mVerdict) + mArrival, AOrigin);
        Exit;
      end;
  end;
  // Wie die IDE bei einer rechtzeitigen Antwort: Datei zeigen (nur öffnen, wenn nötig), Cursor aufs Ziel.
  mFileName := AAnswer.FileName;
  mLine := AAnswer.Line;
  mCharacter := AAnswer.Character;
  mOpened := False;
  mProblem := '';
  TDpccGuard.RunIde(
    procedure
    begin
      mOpened := TDpccIdeNavigation.TryGoToLocation(mFileName, mLine, mCharacter, mProblem);
    end);
  if mOpened then
  begin
    FGotoNotices.Reset;
    GotoLog(True, 'nachgereicht gesprungen' + mArrival, AOrigin);
  end
  else
  begin
    GotoLog(True, 'nachgereicht: Fehler beim Öffnen (' + mProblem + ')' + mArrival, AOrigin);
    GotoNotice(TDpccGotoNotice.ForKind(TDpccTextLanguage.Current, TDpccGotoNoticeKind.OpenFailed,
      ExtractFileName(mFileName), 0, False));
  end;
end;

procedure TDpccCodeInsightGotos.FinishGoto(AOutcome: TDpccGotoOutcome; const AReport: TGotoReport;
  const AView: IOTAEditView; AStartedMs: UInt64);
var
  mOrigin: TDpccGotoOrigin;
  mLanguage: TDpccLanguage;
begin
  // Stelle fürs Protokoll: die des Wunschs, sonst der Cursor der Ansicht (Spalte des Editors).
  if AReport.HasPlace then
  begin
    mOrigin := AReport.Place.Origin;
  end
  else
  begin
    mOrigin := Default(TDpccGotoOrigin);
    if (AView <> nil) and (AView.Buffer <> nil) then
    begin
      mOrigin.FileName := AView.Buffer.FileName;
      mOrigin.AtLine := AView.CursorPos.Line;
      mOrigin.AtCharacter := AView.CursorPos.Col - 1;
    end;
  end;
  mOrigin.StartedMs := AStartedMs;
  // Ablaufprotokoll (LOG1): Ende und Ergebnis dieses Aufrufs schreibt GotoDefinition selbst; GotoLog ergänzt die Kette
  // nur für spätere Ausgänge (LateGoto, nach dem Start).
  mOrigin.FlowId := 0;
  mLanguage := TDpccTextLanguage.Current;
  case AOutcome of
    TDpccGotoOutcome.Found:
      begin
        FGotoNotices.Reset;
        GotoLog(False, 'gesprungen', mOrigin);
      end;
    TDpccGotoOutcome.NotFound:
      begin
        GotoLog(True, TDpccGotoLog.NoTargetOutcome(AReport.NoTarget), mOrigin);
        GotoNotice(TDpccGotoNotice.ForNoTarget(mLanguage, AReport.NoTarget));
      end;
    TDpccGotoOutcome.Disabled:
      GotoLog(True, 'abgeschaltet (Sicherung)', mOrigin);
    TDpccGotoOutcome.NoView:
      GotoLog(True, 'keine Editoransicht oder Stelle außerhalb des Puffers', mOrigin);
    TDpccGotoOutcome.NoSession:
      begin
        GotoLog(True, AReport.Detail, mOrigin);
        if AReport.Responsible then
        begin
          GotoNotice(TDpccGotoNotice.ForKind(mLanguage, TDpccGotoNoticeKind.NotRunning, '', 0, False));
        end;
      end;
    TDpccGotoOutcome.NotOffered:
      begin
        GotoLog(True, 'Server bietet keine Sprungziele', mOrigin);
        GotoNotice(TDpccGotoNotice.ForKind(mLanguage, TDpccGotoNoticeKind.NotOffered, '', 0, False));
      end;
    TDpccGotoOutcome.TimedOut:
      begin
        // Binnen cWaitMs ist das kein Zeitlimit, sondern ein beendeter Server.
        GotoLog(True, 'Server getrennt: ' + AReport.Detail, mOrigin);
        GotoNotice(TDpccGotoNotice.ForKind(mLanguage, TDpccGotoNoticeKind.ServerLost, '', 0, False));
      end;
    TDpccGotoOutcome.Failed:
      // Die Meldung zeigt ReportError schon.
      GotoLog(True, 'Fehler ' + AReport.Detail, mOrigin);
    TDpccGotoOutcome.Starting:
      // Die Zeile zum Ausgang schreibt SessionStartDone.
      GotoNotice(TDpccGotoNotice.ForKind(mLanguage, TDpccGotoNoticeKind.Starting, '',
        TDpccLateAnswers.cMaxAgeMs div 1000, False));
  end;
  // Deferred: Die Zeile schreibt LateGoto.
end;

procedure TDpccCodeInsightGotos.GotoLog(AAlways: Boolean; const AOutcome: string; const AOrigin: TDpccGotoOrigin);
var
  mElapsed: Int64;
begin
  // Ablaufprotokoll (LOG1): derselbe Ausgang als Zeile der Kette, auch für nachgereichte und verworfene Antworten.
  if AOrigin.FlowId > 0 then
  begin
    FlowStep(AOrigin.FlowId, 'Ausgang (dpcc.log): ' + AOutcome);
  end;
  if not AAlways and not Diagnosing then
  begin
    Exit;
  end;
  mElapsed := 0;
  if (AOrigin.StartedMs > 0) and (TThread.GetTickCount64 > AOrigin.StartedMs) then
  begin
    mElapsed := Int64(TThread.GetTickCount64 - AOrigin.StartedMs);
  end;
  TDpccGuard.Log(TDpccGotoLog.Line(AOutcome, mElapsed, AOrigin.FileName, AOrigin.AtLine, AOrigin.AtCharacter,
    AOrigin.AtMouse));
end;

/// <summary>Zeile in der Meldungsansicht, Gruppe „dpcc“; nur im Hauptthread.</summary>
procedure MessageLine(const AText: string);
var
  mMessages: IOTAMessageServices;
  mGroup: IOTAMessageGroup;
begin
  if not Supports(BorlandIDEServices, IOTAMessageServices, mMessages) then
  begin
    Exit;
  end;
  mGroup := mMessages.GetGroup('Code Completion - dpcc');
  if mGroup = nil then
  begin
    mGroup := mMessages.AddMessageGroup('Code Completion - dpcc');
  end;
  mMessages.AddTitleMessage(AText, mGroup);
end;

procedure TDpccCodeInsightGotos.NoticeIfSelected;
var
  mView: IOTAEditView;
begin
  // Schnell, solange schon gezeigt: AllowCodeInsight ruft es bei jeder Taste.
  if not TDpccProviderNotice.Pending then
  begin
    Exit;
  end;
  mView := TDpccCodeInsightQueries.CurrentEditView;
  if (mView = nil) or (mView.Buffer = nil) or IdeListReachable(mView.Buffer.FileName) then
  begin
    Exit;
  end;
  if TDpccProviderNotice.TakeFirst then
  begin
    MessageLine(TDpccProviderNotice.Text(TDpccTextLanguage.Current));
    Diagnose('Hinweis: dpcc ist der gewählte Code-Insight-Anbieter');
  end;
end;

function TDpccCodeInsightGotos.GotoPlaceLog(AFlow: Integer): TProc<string>;
var
  mFlow: Integer;
begin
  Result := nil;
  if AFlow <= 0 then
  begin
    Exit;
  end;
  mFlow := AFlow;
  Result :=
    procedure(AMessage: string)
    begin
      FlowStep(mFlow, AMessage);
    end;
end;

procedure TDpccCodeInsightGotos.GotoNotice(const AText: string);
begin
  // Wie der Hinweis oben: Zeile in der Gruppe dpcc, ohne das Meldungsfenster nach vorn zu holen (kein Fokuswechsel
  // nach Strg+Klick).
  if FGotoNotices.Take(AText, TThread.GetTickCount64) then
  begin
    MessageLine(AText);
  end;
end;

end.
