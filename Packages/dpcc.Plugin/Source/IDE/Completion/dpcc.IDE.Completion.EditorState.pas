unit dpcc.IDE.Completion.EditorState;

// Vervollständigung im Editor (#410), unterste Stufe: Verträge zur Kompositionswurzel, Zustand der offenen Liste
// und Schließen. Die Klasse ist nach Aufgaben in eine Kette geteilt, damit jede Stufe überschaubar bleibt:
//   TDpccEditorCompletionState (Zustand, Schließen, Tastatur-Hook) → TDpccEditorCompletionOpen (Öffnen,
//   Verzögerung) → TDpccEditorCompletionCommit (Übernehmen, Einträge mit Platzhaltern einsetzen) →
//   TDpccEditorCompletion (dpcc.IDE.Completion.Editor: Tasten,
//   Weitertippen). Aufrufer verwenden nur TDpccEditorCompletion; Beschreibung des Ablaufs dort.
// Frühstart: Fällt eine Anfrage in den Start des eingebauten Servers (Haken OnStartPending), merkt NoteStartRequest
// ihre Stelle samt Auslöser; TDpccEditorCompletion.SessionStartDone holt sie nach dem Start nach.

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Types,
  Vcl.ExtCtrls,
  ToolsAPI,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Composite,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Fallback,
  dpcc.Core.Completion.Levels,
  dpcc.Core.Completion.Parentheses,
  dpcc.Core.Editor.CloseRules,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.IDE.Completion.Placeholders,
  dpcc.Core.Completion.Docs,
  dpcc.UI.Completion.Popup,
  dpcc.IDE.Completion.Docs,
  dpcc.IDE.Completion.Templates,
  dpcc.IDE.Foundation.KeyHook;

type
  /// <summary>Protokoll für die Diagnose (Registry-Wert Diagnose).</summary>
  TDpccLogProc = reference to procedure(const AMessage: string);

  /// <summary>Quellen der Vervollständigung aus dem Kern (Server, XMLDoc); setzt die Kompositionswurzel ein.
  /// </summary>
  TDpccCompletionSources = record
    /// <summary>Server; unterstützt auch IDpccCompletionResolver.</summary>
    Server: IDpccCompletionProvider;
    /// <summary>Lokale XMLDoc-Tags (#435); nil, seit der Server sie liefert (K4).</summary>
    XmlDoc: IDpccCompletionProvider;
    /// <summary>Bricht laufende Anfragen des Servers ab, ohne zu warten; auf ihre Arbeiter wartet der Stopp-Thread
    /// der Sitzung (WaitWorkersIdle) bzw. das Freigeben der Quelle.</summary>
    Shutdown: TProc;
  end;

  TDpccCompletionSourcesFactory = reference to function(const ASession: TDpccSessionFunc;
    const ALog: TDpccLogProc): TDpccCompletionSources;

  /// <summary>Verzögertes automatisches Öffnen (ARG-046): Ansicht, Zeile, Zeichen und Fenster beim Auslösen.
  /// </summary>
  TDpccEditorDelay = record
    Timer: TTimer;
    View: IOTAEditView;
    Line: Integer;
    Character: Integer;
    Window: HWND;
    State: TDpccEditorWindowState;
    /// <summary>Invoke kommt gerade aus dem Zeitgeber.</summary>
    Running: Boolean;
    /// <summary>Auslöser des vorgemerkten Öffnens: Zeichen (Trigger) oder Tippen eines Bezeichners (L5).</summary>
    Source: TDpccCompletionSource;
  end;

  /// <summary>Zustand der offenen Vervollständigung; Fenster beim Öffnen (Fokus, oberste Zeile, Größe) für
  /// TDpccCloseRules (#414).</summary>
  TDpccEditorOpenState = record
    View: IOTAEditView;
    Window: HWND;
    Line: Integer;
    WordStart: Integer;
    Opened: TDpccEditorWindowState;
    /// <summary>Text der Zeile beim Öffnen bzw. beim letzten Abgleich (Recheck), für
    /// TDpccCloseRules.TrailingBlanks.</summary>
    LineText: string;
    /// <summary>Leerraum, den der Editor am Zeilenende vor dem Wortanfang entfernt hat ('' ohne); das Übernehmen
    /// setzt ihn wieder vor den Eintrag.</summary>
    Lost: string;
  end;

  /// <summary>Commit über ein Zeichen (#429): Ende des Worts (-1 ohne) und Bytes des stehen bleibenden Zeichens.
  /// </summary>
  TDpccEditorCommitChar = record
    WordEnd: Integer;
    SuffixBytes: Integer;
  end;

  /// <summary>Freigabe absichern (#489): Zeile (ab 1) und Datei des zuletzt übernommenen Konstruktors (0 ohne);
  /// NewLine: Das nächste automatische Öffnen kommt vom Enter am Ende dieser Zeile.</summary>
  TDpccEditorGuard = record
    Line: Integer;
    FileName: string;
    NewLine: Boolean;
  end;

  /// <summary>"(" hinter einem Namen (#472): Das nächste automatische Öffnen kommt von dort; Stelle des zuletzt
  /// gefragten "(" (Datei, Zeile ab 1, Zeichen), damit dpcc nicht doppelt fragt.</summary>
  TDpccEditorCall = record
    Opened: Boolean;
    FileName: string;
    Line: Integer;
    Character: Integer;
  end;

  TDpccEditorCompletionState = class
  protected
    FSession: TDpccSessionFunc;
    FProviders: TDpccCompletionProviders;
    FProvidersRef: IDpccCompletionProvider;
    FSources: TDpccCompletionSources;
    FPlaceholders: TDpccEditorPlaceholders;
    FPopup: TDpccCompletionPopup;
    // Doku zum gewählten Eintrag neben der Liste (P1).
    FDocs: TDpccEditorCompletionDocs;
    // Automatisch eingefügte ")" nach dem Übernehmen (#430).
    FAutoParen: TDpccAutoParen;
    // Code-Vorlagen der IDE in der Liste (T3).
    FTemplates: TDpccIdeTemplates;
    FOnOpenSignature: TProc;
    FController: TDpccCompletionController;
    FTimer: TTimer;
    FDelay: TDpccEditorDelay;
    FKeys: TDpccKeyClient;
    FNotifierIndex: Integer;
    FLog: TDpccLogProc;
    FOpen: TDpccEditorOpenState;
    FCommitChar: TDpccEditorCommitChar;
    FGuard: TDpccEditorGuard;
    FCall: TDpccEditorCall;
    // Vorbelegte Argumente: Nummern der Platzhalter, an denen die Liste „var Name: Typ anlegen“ böte und noch nicht
    // von selbst geöffnet wurde (TDpccEditorCompletionCommit.PlaceholderSelected).
    FDeclarable: TArray<Integer>;
    // Zweites Strg+Leertaste nach leerem Ergebnis öffnet die Liste der IDE (L3).
    FFallback: TDpccCompletionFallback;
    // Gestufte Liste (K5): weiteres Strg+Leertaste an der Stelle der offenen Liste wechselt die Stufe.
    FLevels: TDpccListLevels;
    // Tippen eines Bezeichners (L5): letzter Stand der Zeile des Cursors.
    FTyping: TDpccTypingTracker;
    // Haken des Managers für das Öffnen beim Tippen (L5); nil = nicht gesetzt.
    FOnHandles: TFunc<string, Boolean>;
    FOnEnsureSession: TFunc<Boolean>;
    FOnIdeListOpen: TFunc<Boolean>;
    // Frühstart: läuft gerade ein Start der Sitzung? nil = nicht gesetzt.
    FOnStartPending: TFunc<Boolean>;
    // Frühstart: Anfrage, die in den Start fiel (Pending), mit Auslöser und Auslösezeichen; nur Hauptthread.
    FStartRequest: TDpccStartRequest;
    FStartSource: TDpccCompletionSource;
    FStartTrigger: string;
    /// <summary>Frühstart: Die Anfrage an ACharacter (0-basiert) der Zeile ALine (ab 1) geht jetzt hinaus bzw. bliebe
    /// ohne Sitzung aus. Läuft gerade ein Start, die Stelle merken (nach einem Auslösezeichen ATrigger nur genau
    /// dort); sonst eine früher gemerkte vergessen.</summary>
    procedure NoteStartRequest(const AFileName, ALineText: string; ALine, ACharacter: Integer;
      ASource: TDpccCompletionSource; const ATrigger: string);
    /// <summary>Ereignisse des Popups, die nur Ablauf, Einstellungen und Navigation brauchen.</summary>
    procedure WirePopup;
    /// <summary>Abgeschlossene Abfrage an den Merker für das zweite Strg+Leertaste; bleibt die Liste nach einem
    /// Strg+Leertaste leer, zeigt die Fußzeile den Hinweis darauf (L3).</summary>
    procedure WireFallback;
    procedure Log(const AMessage: string);
    /// <summary>Vor jedem Öffnen (Hauptthread): Einstellung IdeTemplates an die Vorlagen-Quelle (T3).</summary>
    procedure PrepareTemplates;
    procedure CancelDelay;
    procedure ActiveChanged;
    procedure InstallKeyHook;
    procedure RemoveKeyHook;
    /// <summary>Indiziert der Server gerade (#492)?</summary>
    function IndexingNow: Boolean;
    /// <summary>Zustand für TDpccCloseRules (#414); AWindow ist das Editorfenster mit dem Caret.</summary>
    class function WindowState(const AView: IOTAEditView; AWindow, AFocus: HWND): TDpccEditorWindowState; static;
  public
    /// <summary>ASources legt die Quellen des Kerns an (Kompositionswurzel).</summary>
    constructor Create(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc;
      const ASources: TDpccCompletionSourcesFactory);
    destructor Destroy; override;
    procedure Close;
    /// <summary>Andere Ansicht im Editor: Popup schließen und Platzhalter-Modus beenden.</summary>
    procedure ViewChanged;
    /// <summary>Bricht laufende Serveranfragen ab, ohne zu warten; vor dem Freigeben der Sitzung (gewartet wird im
    /// Stopp-Thread der Sitzung).</summary>
    procedure Shutdown;
    function Visible: Boolean;
    /// <summary>Läuft gerade der Platzhalter-Modus eines Eintrags (#51)?</summary>
    function PlaceholdersActive: Boolean;
    /// <summary>Darf Tippen (L5) bzw. "." (Delphi 12) jetzt die Liste öffnen? Ohne Platzhalter-Modus und in einer
    /// Sitzung mit vorbelegten Argumenten (K2) ja, in Vorlagen und anderen Sitzungen nein (TDpccPlaceholderRules).
    /// </summary>
    function ListOnTyping: Boolean;
    /// <summary>Esc hat den Parameter-Hint geschlossen (K2, Schritt 4b): Eine laufende Sitzung mit vorbelegten
    /// Argumenten endet mit, regulär an Ort und Stelle; andere Sitzungen bleiben. True, wenn eine endete.</summary>
    function EndArgumentPlaceholders: Boolean;
    /// <summary>Wurde in der Zeile des Cursors gerade ein Konstruktor übernommen (#489)? Dann fragt ";" dort
    /// nach „Mit try…finally absichern“.</summary>
    function GuardPending(const AView: IOTAEditView): Boolean;
    /// <summary>Hat Enter die Zeile des übernommenen Konstruktors gerade beendet (#489)? Der Cursor steht dann
    /// in einer leeren Zeile direkt darunter.</summary>
    function GuardNewLine(const AView: IOTAEditView): Boolean;
    /// <summary>Nach dem Übernehmen mit Klammern den Parameter-Hint öffnen (#430).</summary>
    property OnOpenSignature: TProc read FOnOpenSignature write FOnOpenSignature;
  end;

implementation

uses
  System.Math,
  Vcl.Forms,
  dpcc.Core.Completion.Placeholders,
  dpcc.Core.Completion.Templates,
  dpcc.Core.Diagnostics.Deadline,
  dpcc.Core.Settings.Plugin,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.Navigation,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Hover.HelpInsightHide,
  dpcc.UI.Completion.Strings;

const
  /// <summary>Takt, in dem die offene Liste den Cursor prüft.</summary>
  cTickMs = 50;

/// <summary>Größe des Editorfensters (Client-Bereich); (0, 0) ohne Fenster.</summary>
function EditorSize(AWindow: HWND): TPoint;
var
  mArea: TRect;
begin
  if (AWindow <> 0) and GetClientRect(AWindow, mArea) then
  begin
    Result := Point(mArea.Width, mArea.Height);
  end
  else
  begin
    Result := Point(0, 0);
  end;
end;

/// <summary>Gezogene Breite der Liste (#416) gilt auch beim nächsten Mal.</summary>
procedure WireSettings(APopup: TDpccCompletionPopup);
begin
  APopup.OnWidthChanged :=
    procedure(AListWidth: Integer)
    var
      mSettings: TDpccPluginSettings;
    begin
      mSettings := TDpccIdeSettings.Current;
      mSettings.ListWidth := AListWidth;
      TDpccIdeSettings.Update(mSettings);
    end;
end;

{ TDpccEditorCompletionState }

constructor TDpccEditorCompletionState.Create(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc;
  const ASources: TDpccCompletionSourcesFactory);
var
  mDescriber: IDpccCompletionDescriber;
begin
  inherited Create;
  FSession := ASession;
  FLog := ALog;
  FNotifierIndex := -1;
  FCommitChar.WordEnd := -1;
  FProviders := TDpccCompletionProviders.Create;
  FProvidersRef := FProviders;
  FSources := ASources(ASession,
    procedure(const AMessage: string)
    begin
      Log(AMessage);
    end);
  FProviders.Add(FSources.Server);
  // XMLDoc-Tags in ///-Kommentaren (#435), lokal; seit K4 liefert sie der Server, die Wurzel setzt keine.
  if FSources.XmlDoc <> nil then
  begin
    FProviders.Add(FSources.XmlDoc);
  end;
  // Code-Vorlagen der IDE (T3): Abschrift aus dem Hauptthread, Auswahl im Hintergrund.
  FTemplates := TDpccIdeTemplates.Create(
    procedure(const AMessage: string)
    begin
      Log(AMessage);
    end);
  FProviders.Add(TDpccTemplateCompletionProvider.Create(FTemplates.Store));
  FPlaceholders := TDpccEditorPlaceholders.Create;
  FPopup := TDpccCompletionPopup.Create(nil);
  FController := TDpccCompletionController.Create(FProvidersRef, FPopup);
  // Doku zum gewählten Eintrag neben der Liste (P1) über die Serverquelle; Einstellung bei jeder Änderung gelesen.
  if not Supports(FSources.Server, IDpccCompletionDescriber, mDescriber) then
  begin
    mDescriber := nil;
  end;
  // Vorlagen beschreibt ihr eigener Eintrag (Kurzform des Codes), alles andere die Serverquelle.
  mDescriber := TDpccTemplateDescriber.Create(mDescriber);
  FDocs := TDpccEditorCompletionDocs.Create(FPopup, FController, mDescriber,
    function: Boolean
    begin
      Result := TDpccIdeSettings.EffectiveEnabled and TDpccIdeSettings.Current.CompletionDocs;
    end,
    procedure(const AMessage: string)
    begin
      Log(AMessage);
    end);
  WirePopup;
  FFallback := TDpccCompletionFallback.Create;
  WireFallback;
  FLevels := TDpccListLevels.Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := cTickMs;
  FDelay.Timer := TTimer.Create(nil);
  FDelay.Timer.Enabled := False;
end;

destructor TDpccEditorCompletionState.Destroy;
begin
  // Erst schließen und Anfragen beenden, solange die Zeitgeber noch bestehen; dann freigeben.
  Shutdown;
  RemoveKeyHook;
  // Erst die Doku neben der Liste: Schließen der Liste meldet sich sonst bei ihr.
  FPopup.OnListChanged := nil;
  FreeAndNil(FDocs);
  FreeAndNil(FPlaceholders);
  FTimer.Free;
  FDelay.Timer.Free;
  FController.Free;
  FreeAndNil(FFallback);
  FreeAndNil(FLevels);
  FPopup.Free;
  FKeys.Free;
  FSources := Default(TDpccCompletionSources);
  FProvidersRef := nil;
  // Nach den Quellen: deren Arbeiter lesen die Abschrift der Vorlagen.
  FreeAndNil(FTemplates);
  inherited;
end;

procedure TDpccEditorCompletionState.WirePopup;
begin
  FPopup.OnSelect :=
    procedure(APosition: Integer)
    begin
      FController.Select(APosition);
    end;
  // Zeilenangabe der Warnleiste (#457): Liste schließen, Caret an den Fehler.
  FPopup.OnSyntaxLine :=
    procedure(ALine, ACharacter: Integer)
    begin
      Close;
      TDpccIdeNavigation.GoToPosition(ALine, Max(0, ACharacter));
    end;
  FPopup.OnAccept :=
    procedure(APosition: Integer)
    begin
      FController.Select(APosition);
      FController.CommitSelected;
    end;
  FPopup.OnListChanged :=
    procedure
    begin
      if FDocs <> nil then
      begin
        FDocs.ListChanged;
      end;
    end;
  WireSettings(FPopup);
end;

procedure TDpccEditorCompletionState.WireFallback;
begin
  // Verworfene doppelte Einträge ins Diagnoselog (Namen nur mit LogNames, siehe ApplyOptions).
  FController.OnLog :=
    procedure(const AMessage: string)
    begin
      Log(AMessage);
    end;
  FController.OnSettled :=
    procedure(AEmpty: Boolean)
    begin
      if (FFallback <> nil) and FFallback.Settled(AEmpty) then
      begin
        Log('Vervollständigung: leeres Ergebnis nach Strg+Leer, ein weiteres Strg+Leer öffnet die Liste der IDE');
        FPopup.ShowNotice(TDpccCompletionStrings.Text(TDpccCompletionTextId.IdeListAgain));
      end;
    end;
end;

class function TDpccEditorCompletionState.WindowState(const AView: IOTAEditView; AWindow,
  AFocus: HWND): TDpccEditorWindowState;
begin
  Result := Default(TDpccEditorWindowState);
  Result.AppActive := Application.Active;
  Result.Focus := AFocus;
  Result.Size := EditorSize(AWindow);
  if AView = nil then
  begin
    Exit;
  end;
  Result.TopRow := AView.TopRow;
  Result.Rows := AView.ViewSize.cy;
  if AView.Buffer <> nil then
  begin
    Result.FileName := AView.Buffer.FileName;
  end;
end;

procedure TDpccEditorCompletionState.PrepareTemplates;
begin
  if FTemplates <> nil then
  begin
    // Wirksame Betriebsart Plugin (Delphi 12: die vom Start der Sitzung).
    FTemplates.Prepare(TDpccIdeSettings.EffectiveEnabled and TDpccIdeSettings.Current.IdeTemplates);
  end;
end;

procedure TDpccEditorCompletionState.NoteStartRequest(const AFileName, ALineText: string; ALine,
  ACharacter: Integer; ASource: TDpccCompletionSource; const ATrigger: string);
begin
  // Eine neuere Anfrage ersetzt die gemerkte; außerhalb eines Starts gibt es nichts nachzuholen.
  FStartRequest := Default(TDpccStartRequest);
  FStartTrigger := '';
  if not Assigned(FOnStartPending) or not FOnStartPending() then
  begin
    Exit;
  end;
  FStartRequest := TDpccStartRequest.At(TDpccStartRequestKind.List, AFileName, ALineText, ALine, ACharacter,
    TDpccTicks.Now);
  FStartRequest.Exact := ATrigger <> '';
  FStartSource := ASource;
  FStartTrigger := ATrigger;
end;

procedure TDpccEditorCompletionState.Log(const AMessage: string);
begin
  if Assigned(FLog) then
  begin
    FLog(AMessage);
  end;
end;

procedure TDpccEditorCompletionState.Shutdown;
begin
  Close;
  if Assigned(FSources.Shutdown) then
  begin
    FSources.Shutdown();
  end;
end;

function TDpccEditorCompletionState.IndexingNow: Boolean;
var
  mSession: TLspSession;
begin
  Result := False;
  if not Assigned(FSession) then
  begin
    Exit;
  end;
  mSession := FSession();
  Result := (mSession <> nil) and (mSession.IndexingText <> '');
end;

function TDpccEditorCompletionState.PlaceholdersActive: Boolean;
begin
  Result := (FPlaceholders <> nil) and FPlaceholders.Active;
end;

function TDpccEditorCompletionState.ListOnTyping: Boolean;
begin
  Result := (FPlaceholders = nil) or TDpccPlaceholderRules.ListOnTyping(FPlaceholders.Active, FPlaceholders.Kind);
end;

function TDpccEditorCompletionState.EndArgumentPlaceholders: Boolean;
begin
  Result := (FPlaceholders <> nil) and FPlaceholders.EndArguments;
  if Result then
  begin
    Log('Argumente vorbelegen: Platzhalter-Modus mit dem Parameter-Hint beendet (Esc)');
  end;
end;

function TDpccEditorCompletionState.Visible: Boolean;
begin
  // Auch der leere Zustand (#423) nimmt Esc entgegen.
  Result := FController.Visible or FController.Empty;
end;

procedure TDpccEditorCompletionState.CancelDelay;
begin
  FDelay.Timer.Enabled := False;
  FDelay.View := nil;
end;

procedure TDpccEditorCompletionState.Close;
begin
  CancelDelay;
  FController.Close;
  ActiveChanged;
end;

procedure TDpccEditorCompletionState.ViewChanged;
begin
  Close;
  // Anderer Reiter oder Hauptschalter aus: Das zweite Strg+Leertaste gilt nur für dieselbe Stelle (L3, K5).
  FFallback.Reset;
  FLevels.Reset;
  if FPlaceholders <> nil then
  begin
    FPlaceholders.Stop;
  end;
end;

procedure TDpccEditorCompletionState.ActiveChanged;
begin
  FTimer.Enabled := FController.Active;
  // Help Insight der IDE verdeckt sonst die Liste (HI1): Solange sie aktiv ist, verbirgt dpcc das Fenster auch bei
  // ausgeschaltetem eigenem Tooltip; beim Öffnen einmal nachsehen, ob es schon sichtbar ist.
  TDpccHelpInsightHide.PopupChanged(FController.Active);
  if FController.Active then
  begin
    InstallKeyHook;
  end
  else
  begin
    RemoveKeyHook;
    FOpen.View := nil;
  end;
end;

procedure TDpccEditorCompletionState.InstallKeyHook;
begin
  TDpccKeyHook.Add(FKeys);
  if not TDpccKeyHook.Installed then
  begin
    Log('Vervollständigung: Tastatur-Hook nicht möglich: ' + SysErrorMessage(GetLastError));
  end;
end;

procedure TDpccEditorCompletionState.RemoveKeyHook;
begin
  TDpccKeyHook.Remove(FKeys);
end;

function TDpccEditorCompletionState.GuardNewLine(const AView: IOTAEditView): Boolean;
begin
  Result := (FGuard.Line > 0) and (AView <> nil) and (AView.Buffer <> nil) and
    (AView.CursorPos.Line = FGuard.Line + 1) and SameText(AView.Buffer.FileName, FGuard.FileName) and
    (Trim(TDpccEditorBuffer.LineText(AView, AView.CursorPos.Line)) = '') and
    not TDpccEditorBuffer.LineText(AView, FGuard.Line).TrimRight.EndsWith(';');
end;

function TDpccEditorCompletionState.GuardPending(const AView: IOTAEditView): Boolean;
begin
  Result := (FGuard.Line > 0) and (AView <> nil) and (AView.Buffer <> nil) and
    (AView.CursorPos.Line = FGuard.Line) and SameText(AView.Buffer.FileName, FGuard.FileName);
end;

end.
