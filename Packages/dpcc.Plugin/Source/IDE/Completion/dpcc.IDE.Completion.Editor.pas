unit dpcc.IDE.Completion.Editor;

// Vervollständigung im Editor der IDE (#410, #414, #407): verbindet Datenquelle
// (#408), Ablauf (TDpccCompletionController) und Popup (dpcc.UI) mit dem
// Editor. Der Code Insight-Manager ruft Invoke statt der eingebauten Liste.
//   - Start: Wort vor dem Cursor als Präfix, Caret-Rechteck als Anker des Popups.
//   - Weitertippen: EditorViewModified und ein Zeitgeber (für Cursorbewegungen)
//     lesen die aktuelle Zeile und filtern neu.
//   - Schließen (#414): Cursor verlässt das Wort oder die Zeile, Editor verliert
//     den Fokus, IDE wird inaktiv, Editor scrollt, Ansicht wechselt. Die Zeile im Protokoll nennt beim Verlassen des
//     Worts Spalte, Zeichen, Wortanfang und Zeilenlänge.
//   - Leerraum am Zeilenende: Nimmt der Editor Leerzeichen oder Tabs vor dem Wortanfang aus der Zeile
//     ("  test := " + Strg+Leer, kurz danach fehlt das letzte Leerzeichen im Puffer), bleibt die Liste offen
//     (TDpccCloseRules.TrailingBlanks in Recheck): Der Wortanfang rückt auf das Zeilenende, die laufende Anfrage
//     bleibt gültig (kein neues Präfix, keine neue Anfrage), und das Übernehmen setzt den Leerraum wieder vor den
//     Eintrag (FOpen.Lost, dpcc.IDE.Completion.EditorCommit).
//   - Tasten: Nur solange das Popup offen ist, nimmt es über den gemeinsamen
//     Tastatur-Hook (dpcc.IDE.Foundation.KeyHook) ↑ ↓ Bild↑ Bild↓ Pos1 Ende Enter Tab Esc
//     ohne Umschalt/Strg/Alt entgegen; sonst gehen alle Tasten an den Editor.
//   - Übernahme: ein Undo-Schritt (CreateUndoableWriter) für Name und uses-Ergänzung.
//   - Das Detailpanel (#424) mit Überladungen (Alt+Pfeil, #425) und XMLDoc gibt es seit S7a nicht mehr; die
//     schlichte Liste (S6) fragt keine Details beim Server nach. Strg+Q und Strg+C gehören wieder dem Editor.
//     Seit P1 steht die Doku zum gewählten Eintrag in einem eigenen, schmalen Fenster neben der Liste
//     (dpcc.IDE.Completion.Docs): verzögert, im Hintergrund über den Hover am Fundort, abschaltbar; ohne eigene Tasten.
//   - Commit-Zeichen (#429): Wird hinter dem Wort "(", ";" oder "." getippt und trifft
//     der gewählte Eintrag klar, wird er übernommen und das Zeichen bleibt stehen;
//     sonst bleibt nur das Zeichen und das Popup schließt. Erkannt nach dem Tippen im
//     Puffer, nicht über eine Tastenbindung: unabhängig vom Tastaturlayout.
//   - Einträge mit Platzhaltern (#51, vom Server, etwa Postfix-Vorlagen oder Gerüste anonymer Methoden):
//     Übernehmen setzt den Text mit der Einrückung der Zeile ein und startet den Platzhalter-Modus
//     (dpcc.IDE.Completion.Placeholders). Eigene Code-Vorlagen gibt es seit S2 nicht mehr.
//   - Diagnosemodus (#479): Invoke nimmt nur bei eingeschalteter Messung beim Aufruf einen Zeitstempel
//     (TDpccContext.Started); der Kontext reicht von dort bis zur Anfrage.
//   - Favoriten (#458, Einstellung Favorites): Strg+D im offenen Popup heftet den gewählten Eintrag an oder löst
//     ihn (TDpccIdeFavorites, sofort gespeichert); Ergebnis bzw. „Schon 5 Favoriten …“ als Hinweis in der
//     Fußzeile. Strg+D gehört bei offener Liste immer dem Popup, nie dem Editor.
//   - Art-Filter (AF, Einstellung KindFilter, Regeln in TDpccKindFilter): Strg+→ schaltet die offene Liste reihum auf
//     Methoden, Eigenschaften, Felder/Variablen/Konstanten, Typen und Alle, Strg+← und Strg+Umschalt+→ rückwärts.
//     Nur bei sichtbarer Liste; dann gehören die Tasten dem Popup (im Editor sprängen sie aus dem Wort und schlössen
//     die Liste ohnehin). Geschlossene Liste oder Einstellung aus: Die Tasten gehen an den Editor.
//   - Zweites Strg+Leertaste (L3): KeyInvoke fragt TDpccCompletionFallback. Blieb die Liste nach dem vorigen
//     Strg+Leertaste an derselben Stelle ohne Eingabe dazwischen leer, schließt dpcc und die Taste geht an die IDE
//     (DelphiLSP öffnet ihre Liste); die Fußzeile des leeren Zustands weist darauf hin. L4: nur, wenn die Liste der
//     IDE erreichbar ist (dpcc nicht der gewählte Code-Insight-Anbieter); ist sie schon offen, gehört ihr die Taste
//     und dpcc öffnet keine zweite Liste (TDpccIdeList, ermittelt vom Code Insight-Manager).
//   - Gestufte Liste (K5, Einstellung ListLevels): Gehört die Taste nicht der IDE, fragt KeyInvoke TDpccListLevels.
//     Steht die offene Liste genau an der Stelle des Cursors, wechselt ein weiteres Strg+Leertaste ihre Stufe
//     (üblich, mehr, wieder üblich); die Liste bleibt stehen, bis die Antwort da ist. Refilter meldet die Stelle
//     nach jeder Eingabe mit.
//   - Tippen (L5, completion.autoMinChars, Regel in TDpccAutoOpen): Jede Änderung führt den Stand der Zeile nach
//     (TDpccTypingTracker). Ist genau ein Zeichen eines Bezeichners ohne Punkt davor getippt worden und hat das Wort
//     die Schwelle erreicht (Vorgabe 0 = aus, eingeschaltet etwa 5 Zeichen), öffnet dpcc die Liste wie ein
//     automatischer Auslöser (mit Verzögerung, Esc-Sperre). Darunter keine Anfrage. Nur in Dateien, die dpcc bedient (OnHandles), nicht im
//     Platzhalter-Modus und nicht, solange die Liste der IDE offen ist (OnIdeListOpen). Eine offene Liste filtert
//     wie bisher weiter; Strg+Leertaste öffnet bei jeder Länge. Ausnahme seit K2, Schritt 4b: In einer Sitzung mit
//     vorbelegten Argumenten öffnen Tippen und "." die Liste wie sonst im Code (ListOnTyping).
// Aufgeteilt in eine Kette von Stufen (dpcc.IDE.Completion.EditorState …EditorCommit); hier Tasten und
// Weitertippen. Die Vorschau im Editor (#434) ist seit OPT2 entfallen (war fest aus).
// Delphi 12, Betriebsart Plugin (TDpccIdeSettings.PluginBesideLsp): Der Code-Insight-Anbieter der IDE bleibt DelphiLSP,
// die IDE fragt dpcc daher weder nach „.“ noch nach „(“ und „,“. Eigene Auslöser nach dem Tippen ersetzen das:
//   - CheckDot: „.“ öffnet die Liste von dpcc (TDpccAutoOpen.DotTrigger, „Nach dem Punkt automatisch öffnen“).
//   - CheckSignature: „(“ und „,“ im Code öffnen den Parameter-Hint von dpcc (TDpccAutoOpen.SignatureTrigger,
//     „Parameter-Hint bei ( und ,“) über OnTypedSignature. CheckCallOpened (#472) bleibt davon unberührt.
//   - CheckXmlDoc: „<“ und „"“ hinter name= bzw. cref= in einer ///-Zeile öffnen die Liste (K4,
//     TDpccAutoOpen.XmlDocTrigger), auch bei completion.autoMinChars = 0; Tags und Namen liefert der Server.
// Weitere Auslöser der IDE (etwa „[“ oder Tippen nach der Verzögerung) baut dpcc nicht nach. Delphi 13 fragt dpcc
// als gewählten Anbieter selbst; dort laufen diese Auslöser nicht.
// Frühstart (SessionStartDone): Fiel eine Anfrage in den Start des eingebauten Servers, blieb die Liste leer oder
// zeigte nur die übrigen Quellen. Ist der Server bereit, fragt dpcc an derselben Stelle noch einmal (ohne
// Verzögerung, mit demselben Auslöser), wenn der Cursor noch im Wort steht, höchstens TDpccLateAnswers.cMaxAgeMs
// vergangen sind, die Liste dort nicht mit Esc geschlossen wurde und keine Liste der IDE offen ist (Regel
// TDpccLateStart.Verdict). Jeder Ausgang steht als eine Zeile im dpcc.log.

interface

uses
  System.SysUtils,
  System.Classes,
  ToolsAPI,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Fallback,
  dpcc.Core.Editor.CloseRules,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.IDE.Completion.EditorState,
  dpcc.IDE.Completion.EditorCommit;

type
  /// <summary>Protokoll für die Diagnose (Registry-Wert Diagnose).</summary>
  TDpccLogProc = dpcc.IDE.Completion.EditorState.TDpccLogProc;
  /// <summary>Quellen der Vervollständigung aus dem Kern; setzt die Kompositionswurzel ein.</summary>
  TDpccCompletionSources = dpcc.IDE.Completion.EditorState.TDpccCompletionSources;
  TDpccCompletionSourcesFactory = dpcc.IDE.Completion.EditorState.TDpccCompletionSourcesFactory;

  TDpccEditorCompletion = class(TDpccEditorCompletionCommit)
  private
    FOnTypedSignature: TProc<IOTAEditView>;
    procedure Recheck;
    /// <summary>IDE inaktiv, anderes Fenster im Fokus, gescrollt, Größe geändert (#414): schließt; True dann.
    /// </summary>
    function WindowLeft: Boolean;
    /// <summary>Cursor hat das Wort verlassen: übernehmen über ein Commit-Zeichen (#429) oder schließen. AColumn:
    /// Spalte des Cursors im Editor (fürs Protokoll).</summary>
    procedure LeaveWord(AReason: TDpccCloseReason; const ALineText: string; AIndex, ACharacter, AColumn: Integer);
    /// <summary>Leerraum am Zeilenende vor dem Wortanfang nachführen (TDpccCloseRules.TrailingBlanks) und die
    /// Zeile fürs Protokoll schreiben. Nur in der Zeile der Liste.</summary>
    procedure FollowBlanks(const ALineText: string; ACharacter, AColumn: Integer);
    /// <summary>Neues Präfix: lokal weiterfiltern, bei Bedarf im Hintergrund neu fragen.</summary>
    procedure Refilter(const ALineText: string; ALine, ACharacter: Integer);
    procedure TimerTick(Sender: TObject);
    /// <summary>Gehört die Taste gerade dem Popup?</summary>
    function WantsKey(AKey: TDpccNavigationKey): Boolean;
    /// <summary>Gewählten Eintrag als Favorit (#458) anheften bzw. lösen (Strg+D). Speichert und zeigt das Ergebnis
    /// in der Fußzeile.</summary>
    procedure ToggleFavorite;
    /// <summary>Gleich nach der Benachrichtigung automatisch öffnen; AFromGuard: nach dem Enter hinter einem
    /// Konstruktor (#489), sonst nach "(" hinter einem Namen (#472).</summary>
    procedure QueueInvoke(const AView: IOTAEditView; AFromGuard: Boolean);
    procedure SetPending(AFromGuard, AValue: Boolean);
    /// <summary>"(" hinter einem Namen (#472): fragen, ob der Server die Methode anlegen kann; einmal je Stelle.
    /// </summary>
    procedure CheckCallOpened(const AView: IOTAEditView);
    /// <summary>Stand der Zeile des Cursors nachführen (L5); True, wenn gerade ein Zeichen eines Bezeichners getippt
    /// wurde. ALineText und ACharacter: Zeile und Zeichen vor dem Cursor.</summary>
    function TrackTyping(const AView: IOTAEditView; out ALineText: string; out ACharacter: Integer): Boolean;
    /// <summary>Getipptes Zeichen (L5): ab completion.autoMinChars Zeichen gleich nach der Benachrichtigung öffnen.
    /// </summary>
    procedure CheckTyped(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
    /// <summary>Frühstart: Tippen (L5) wollte öffnen, aber die Sitzung startet noch; Stelle des Cursors merken.
    /// </summary>
    procedure NoteTyped(const AView: IOTAEditView);
    /// <summary>Delphi 12, Betriebsart Plugin: gerade getippter „.“ öffnet die Liste selbst
    /// (TDpccAutoOpen.DotTrigger), weil die IDE mit DelphiLSP als Anbieter dpcc nicht fragt.</summary>
    procedure CheckDot(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
    /// <summary>Delphi 12, Betriebsart Plugin: gerade getipptes „(“ oder „,“ im Code öffnet den Parameter-Hint von
    /// dpcc (TDpccAutoOpen.SignatureTrigger, OnTypedSignature), weil die IDE dpcc auch dafür nicht fragt.</summary>
    procedure CheckSignature(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
    /// <summary>Delphi 12, Betriebsart Plugin: gerade getipptes „&lt;“ bzw. „"“ hinter name= oder cref= in einer
    /// ///-Zeile öffnet die Liste (TDpccAutoOpen.XmlDocTrigger, K4), weil die IDE dpcc dafür nicht fragt.</summary>
    procedure CheckXmlDoc(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
    /// <summary>")" vor der automatischen Klammer (#430): diese überspringen.</summary>
    procedure TrackAutoParen(const AView: IOTAEditView);
    /// <summary>Stelle des Cursors in AView für das zweite Strg+Leertaste (L3): Datei, Zeile, Zeichen, Zeilentext.
    /// </summary>
    function CursorPlace(const AView: IOTAEditView): TDpccCompletionPlace;
  public
    /// <summary>ASources legt die Quellen des Kerns an (Kompositionswurzel).</summary>
    constructor Create(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc;
      const ASources: TDpccCompletionSourcesFactory);
    destructor Destroy; override;
    /// <summary>Taste aus dem Tastatur-Hook; True, wenn verbraucht.</summary>
    function HandleKey(AKey: TDpccNavigationKey): Boolean;
    /// <summary>Befehl im offenen Popup: Strg+D Favorit (#458), Strg+→ / Strg+← Art-Filter (AF).</summary>
    function WantsCommand(AKey: Word; AShift: TShiftState): Boolean;
    procedure HandleCommand(AKey: Word; AShift: TShiftState);
    /// <summary>Editortext wurde geändert.</summary>
    procedure EditorModified(const AView: IOTAEditView);
    /// <summary>Strg+Leertaste über die Taste von dpcc (L3). False: Die Taste gehört der IDE, weil an derselben
    /// Stelle nach dem vorigen Strg+Leertaste ohne Eingabe dazwischen die Liste leer blieb und die Liste der IDE
    /// erreichbar ist, oder weil die Liste der IDE schon offen ist (L4, AIde); dann ist die Liste von dpcc
    /// geschlossen. Sonst öffnet dpcc die Vervollständigung (Invoke), True.</summary>
    function KeyInvoke(const AView: IOTAEditView; const AIde: TDpccIdeList): Boolean;
    /// <summary>Stand der Zeile des Cursors in AView merken, ohne etwas auszulösen (L5): Der Manager legt die
    /// Vervollständigung erst beim ersten Tippen in einer Datei von dpcc an; das nächste Zeichen zählt dann.</summary>
    procedure SeedTyping(const AView: IOTAEditView);
    /// <summary>Frühstart: Ein Start der Sitzung ist fertig (AAdopted = übernommen). Eine Anfrage, die in den Start
    /// fiel, an der Stelle des Cursors noch einmal stellen, wenn sie noch passt (TDpccLateStart.Verdict); sonst nur
    /// die Zeile im dpcc.log. AView und ANow: aktive Ansicht (nil ohne) und Stand ihres Cursors. Nur im Hauptthread.
    /// </summary>
    procedure SessionStartDone(AAdopted: Boolean; const AView: IOTAEditView; const ANow: TDpccStartNow);
    /// <summary>Bedient dpcc die Datei (Hauptschalter, Endung, Sicherung)? Ohne Haken öffnet Tippen nichts (L5).
    /// </summary>
    property OnHandles: TFunc<string, Boolean> read FOnHandles write FOnHandles;
    /// <summary>Sitzung starten bzw. laufende melden, nur im Hauptthread; vor dem Öffnen beim Tippen (L5).</summary>
    property OnEnsureSession: TFunc<Boolean> read FOnEnsureSession write FOnEnsureSession;
    /// <summary>Ist die Liste der IDE gerade offen (L4)? Dann öffnet Tippen keine zweite Liste (L5).</summary>
    property OnIdeListOpen: TFunc<Boolean> read FOnIdeListOpen write FOnIdeListOpen;
    /// <summary>Frühstart: Läuft gerade ein Start der Sitzung? Dann merkt sich die Vervollständigung die Anfrage.
    /// </summary>
    property OnStartPending: TFunc<Boolean> read FOnStartPending write FOnStartPending;
    /// <summary>Delphi 12, Betriebsart Plugin: „(“ oder „,“ wurde im Code getippt (CheckSignature); öffnet den
    /// Parameter-Hint von dpcc. Gerufen gleich nach der Benachrichtigung im Hauptthread.</summary>
    property OnTypedSignature: TProc<IOTAEditView> read FOnTypedSignature write FOnTypedSignature;
  end;

implementation

uses
  Winapi.Windows,
  DockForm,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Flow,
  dpcc.Core.Completion.Parentheses,
  dpcc.Core.Completion.Favorites,
  dpcc.Core.Completion.Word,
  dpcc.IDE.Foundation.KeyHook,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Completion.History,
  dpcc.IDE.Completion.Favorites,
  dpcc.UI.Completion.Strings;

type
  TDpccEditNotifier = class(TNotifierObject, INTAEditServicesNotifier)
  private
    FOwner: TDpccEditorCompletion;
  public
    constructor Create(AOwner: TDpccEditorCompletion);
    procedure WindowShow(const EditWindow: INTAEditWindow; Show, LoadedFromDesktop: Boolean);
    procedure WindowNotification(const EditWindow: INTAEditWindow; Operation: TOperation);
    procedure WindowActivated(const EditWindow: INTAEditWindow);
    procedure WindowCommand(const EditWindow: INTAEditWindow; Command, Param: Integer; var Handled: Boolean);
    procedure EditorViewActivated(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
    procedure EditorViewModified(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
    procedure DockFormVisibleChanged(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
    procedure DockFormUpdated(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
    procedure DockFormRefresh(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
  end;

  /// <summary>Tasten des Popups über den gemeinsamen Hook; Priorität vor dem Parameter-Hint.</summary>
  TCompletionKeys = class(TDpccKeyClient)
  private
    FOwner: TDpccEditorCompletion;
  protected
    function WantsKey(AKey: Word; AShift: TShiftState): Boolean; override;
    procedure HandleKey(AKey: Word; AShift: TShiftState); override;
  public
    constructor Create(AOwner: TDpccEditorCompletion);
  end;

function NavigationKey(AKey: Word; out ANavigation: TDpccNavigationKey): Boolean;
begin
  Result := True;
  case AKey of
    VK_UP: ANavigation := TDpccNavigationKey.Up;
    VK_DOWN: ANavigation := TDpccNavigationKey.Down;
    VK_PRIOR: ANavigation := TDpccNavigationKey.PageUp;
    VK_NEXT: ANavigation := TDpccNavigationKey.PageDown;
    VK_HOME: ANavigation := TDpccNavigationKey.First;
    VK_END: ANavigation := TDpccNavigationKey.Last;
    VK_RETURN, VK_TAB: ANavigation := TDpccNavigationKey.Accept;
    VK_ESCAPE: ANavigation := TDpccNavigationKey.Cancel;
    // Mengenmodus (#448): anhaken; sonst gehört die Leertaste dem Editor (WantsKey).
    VK_SPACE: ANavigation := TDpccNavigationKey.Toggle;
  else
    Result := False;
  end;
end;

/// <summary>Taste des Art-Filters (AF): Strg+→ vorwärts, Strg+← und Strg+Umschalt+→ rückwärts.</summary>
function KindFilterKey(AKey: Word; AShift: TShiftState; out AForward: Boolean): Boolean;
begin
  AForward := (AKey = VK_RIGHT) and (AShift = [ssCtrl]);
  Result := AForward or ((AKey = VK_LEFT) and (AShift = [ssCtrl])) or
    ((AKey = VK_RIGHT) and (AShift = [ssCtrl, ssShift]));
end;

{ TCompletionKeys }

constructor TCompletionKeys.Create(AOwner: TDpccEditorCompletion);
begin
  inherited Create(0);
  FOwner := AOwner;
end;

function TCompletionKeys.WantsKey(AKey: Word; AShift: TShiftState): Boolean;
var
  mNavigation: TDpccNavigationKey;
begin
  Result := ((AShift = []) and NavigationKey(AKey, mNavigation) and FOwner.WantsKey(mNavigation)) or
    FOwner.WantsCommand(AKey, AShift);
end;

procedure TCompletionKeys.HandleKey(AKey: Word; AShift: TShiftState);
var
  mNavigation: TDpccNavigationKey;
begin
  try
    if FOwner.WantsCommand(AKey, AShift) then
    begin
      FOwner.HandleCommand(AKey, AShift);
    end
    else if NavigationKey(AKey, mNavigation) then
    begin
      FOwner.HandleKey(mNavigation);
    end;
  except
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Completion, E);
  end;
end;
{ TDpccEditNotifier }

constructor TDpccEditNotifier.Create(AOwner: TDpccEditorCompletion);
begin
  inherited Create;
  FOwner := AOwner;
end;

procedure TDpccEditNotifier.WindowShow(const EditWindow: INTAEditWindow; Show, LoadedFromDesktop: Boolean);
begin
end;

procedure TDpccEditNotifier.WindowNotification(const EditWindow: INTAEditWindow; Operation: TOperation);
begin
end;

procedure TDpccEditNotifier.WindowActivated(const EditWindow: INTAEditWindow);
begin
end;

procedure TDpccEditNotifier.WindowCommand(const EditWindow: INTAEditWindow; Command, Param: Integer;
  var Handled: Boolean);
begin
end;

procedure TDpccEditNotifier.EditorViewActivated(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
begin
  // Tab-Wechsel schließt (#414).
  try
    FOwner.ViewChanged;
  except
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Completion, E);
  end;
end;

procedure TDpccEditNotifier.EditorViewModified(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
begin
  try
    FOwner.EditorModified(EditView);
  except
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Completion, E);
  end;
end;

procedure TDpccEditNotifier.DockFormVisibleChanged(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

procedure TDpccEditNotifier.DockFormUpdated(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

procedure TDpccEditNotifier.DockFormRefresh(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

{ TDpccEditorCompletion }

constructor TDpccEditorCompletion.Create(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc;
  const ASources: TDpccCompletionSourcesFactory);
var
  mEditor: IOTAEditorServices;
  mNotifier: INTAEditServicesNotifier;
begin
  inherited Create(ASession, ALog, ASources);
  FController.OnCommit :=
    procedure(const AItem: TDpccCompletionItem)
    begin
      Commit(AItem);
      if FController.Usage <> nil then
      begin
        TDpccIdeHistory.Committed;
      end;
    end;
  FKeys := TCompletionKeys.Create(Self);
  FTimer.OnTimer := TimerTick;
  FDelay.Timer.OnTimer := DelayTimerTick;
  if Supports(BorlandIDEServices, IOTAEditorServices, mEditor) then
  begin
    mNotifier := TDpccEditNotifier.Create(Self);
    FNotifierIndex := mEditor.AddNotifier(mNotifier);
  end;
end;

destructor TDpccEditorCompletion.Destroy;
var
  mEditor: IOTAEditorServices;
begin
  // Erst abmelden, dann freigeben: Die IDE ruft sonst noch in freigegebene Objekte (#493).
  RemoveKeyHook;
  if (FNotifierIndex >= 0) and Supports(BorlandIDEServices, IOTAEditorServices, mEditor) then
  begin
    mEditor.RemoveNotifier(FNotifierIndex);
    FNotifierIndex := -1;
  end;
  inherited;
end;

function TDpccEditorCompletion.WantsKey(AKey: TDpccNavigationKey): Boolean;
begin
  // Liste offen: alle Navigationstasten, die Leertaste nur im Mengenmodus (#448). Leerer Zustand (#423): nur Esc.
  if AKey = TDpccNavigationKey.Toggle then
  begin
    Result := FController.Visible and FController.SetMode;
  end
  // Nur Deklarationen eines unbekannten Namens, nichts gewählt (#471): Enter gehört dem Editor.
  else if (AKey = TDpccNavigationKey.Accept) and FController.Passive then
  begin
    FController.Close;
    Result := False;
  end
  else
  begin
    Result := FController.Visible or (FController.Empty and (AKey = TDpccNavigationKey.Cancel));
  end;
end;

function TDpccEditorCompletion.WantsCommand(AKey: Word; AShift: TShiftState): Boolean;
var
  mForward: Boolean;
begin
  // Strg+D Favorit (#458; bei offener Liste nie an den Editor).
  Result := FController.Visible and (AKey = Ord('D')) and (AShift = [ssCtrl]) and (FController.Favorites <> nil);
  // Art-Filter (AF): nur bei sichtbarer Liste und eingeschalteter Einstellung.
  Result := Result or (KindFilterKey(AKey, AShift, mForward) and FController.Visible and
    TDpccIdeSettings.Current.KindFilter);
end;

procedure TDpccEditorCompletion.HandleCommand(AKey: Word; AShift: TShiftState);
var
  mForward: Boolean;
begin
  if (AKey = Ord('D')) and (AShift = [ssCtrl]) then
  begin
    ToggleFavorite;
  end
  else if KindFilterKey(AKey, AShift, mForward) then
  begin
    // Die Liste kann seit dem Tastendruck zugegangen sein; dann geschieht nichts.
    FController.CycleKindGroup(mForward);
    ActiveChanged;
  end;
end;

procedure TDpccEditorCompletion.ToggleFavorite;
var
  mItem: TDpccCompletionItem;
  mOutcome: TDpccFavoriteToggle;
begin
  mOutcome := FController.ToggleSelectedFavorite(mItem);
  case mOutcome of
    TDpccFavoriteToggle.Added:
      begin
        TDpccIdeFavorites.Save;
        FPopup.ShowNotice(TDpccCompletionStrings.Fmt(TDpccCompletionTextId.FavoritePinned, [mItem.Name]));
      end;
    TDpccFavoriteToggle.Removed:
      begin
        TDpccIdeFavorites.Save;
        FPopup.ShowNotice(TDpccCompletionStrings.Fmt(TDpccCompletionTextId.FavoriteUnpinned, [mItem.Name]));
      end;
    // Ein sechster Favorit ersetzt keinen (#458).
    TDpccFavoriteToggle.Full:
      FPopup.ShowNotice(TDpccCompletionStrings.Fmt(TDpccCompletionTextId.FavoritesFull, [TDpccFavorites.cMaxPerType,
        TDpccFavorites.TypeNameOf(mItem)]));
  else
    if FController.Favorites <> nil then
    begin
      FPopup.ShowNotice(TDpccCompletionStrings.Text(TDpccCompletionTextId.FavoriteNotAllowed));
    end;
  end;
  ActiveChanged;
end;

function TDpccEditorCompletion.HandleKey(AKey: TDpccNavigationKey): Boolean;
begin
  Result := FController.HandleKey(AKey);
  ActiveChanged;
end;

procedure TDpccEditorCompletion.SetPending(AFromGuard, AValue: Boolean);
begin
  if AFromGuard then
  begin
    FGuard.NewLine := AValue;
  end
  else
  begin
    FCall.Opened := AValue;
  end;
end;

procedure TDpccEditorCompletion.QueueInvoke(const AView: IOTAEditView; AFromGuard: Boolean);
var
  mView: IOTAEditView;
begin
  mView := AView;
  // Nicht im Benachrichtigungsaufruf selbst, sondern gleich danach.
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    begin
      if (mView.Buffer <> nil) and not FController.Active then
      begin
        SetPending(AFromGuard, True);
        if not Invoke(mView, True) then
        begin
          SetPending(AFromGuard, False);
        end;
      end;
    end);
end;

procedure TDpccEditorCompletion.CheckCallOpened(const AView: IOTAEditView);
var
  mLineText: string;
  mLine, mCharacter: Integer;
begin
  mLine := AView.CursorPos.Line;
  mLineText := TDpccEditorBuffer.LineText(AView, mLine);
  mCharacter := TLspSession.ColumnToIndex(mLineText, AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer));
  if not TDpccParentheses.CallOpened(mLineText, mCharacter) then
  begin
    Exit;
  end;
  if (FCall.Line = mLine) and (FCall.Character = mCharacter) and SameText(FCall.FileName, AView.Buffer.FileName) then
  begin
    Exit;
  end;
  FCall.FileName := AView.Buffer.FileName;
  FCall.Line := mLine;
  FCall.Character := mCharacter;
  QueueInvoke(AView, False);
end;

function TDpccEditorCompletion.TrackTyping(const AView: IOTAEditView; out ALineText: string;
  out ACharacter: Integer): Boolean;
var
  mLine: Integer;
begin
  mLine := AView.CursorPos.Line;
  ALineText := TDpccEditorBuffer.LineText(AView, mLine);
  ACharacter := TLspSession.ColumnToIndex(ALineText, AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer));
  Result := FTyping.Typed(AView.Buffer.FileName, mLine, ACharacter, ALineText);
end;

procedure TDpccEditorCompletion.SeedTyping(const AView: IOTAEditView);
var
  mLineText: string;
  mCharacter: Integer;
begin
  if (AView <> nil) and (AView.Buffer <> nil) then
  begin
    TrackTyping(AView, mLineText, mCharacter);
  end;
end;

procedure TDpccEditorCompletion.CheckTyped(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
var
  mView: IOTAEditView;
begin
  // Unter der Schwelle (oder 0 = aus) bleibt es bei der Rechnung hier: keine Anfrage an den Server.
  if TDpccAutoOpen.Action(TDpccCompletionSource.Typing, ALineText, ACharacter, FController.Active,
    TDpccIdeSettings.Current.AutoMinChars) <> TDpccAutoOpenAction.Query then
  begin
    Exit;
  end;
  // Im Platzhalter-Modus nur bei vorbelegten Argumenten (K2, Schritt 4b); Vorlagen sperren weiter.
  if not Assigned(FOnHandles) or not FOnHandles(AView.Buffer.FileName) or not ListOnTyping or
    (Assigned(FOnIdeListOpen) and FOnIdeListOpen()) then
  begin
    Exit;
  end;
  mView := AView;
  // Nicht im Benachrichtigungsaufruf selbst, sondern gleich danach (wie QueueInvoke).
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    begin
      if (mView.Buffer <> nil) and not FController.Active then
      begin
        if not Assigned(FOnEnsureSession) or FOnEnsureSession() then
        begin
          Invoke(mView, TDpccCompletionSource.Typing);
        end
        else
        begin
          // Frühstart: Die Sitzung startet noch; die Stelle merken, SessionStartDone holt die Anfrage nach.
          NoteTyped(mView);
        end;
      end;
    end);
end;

procedure TDpccEditorCompletion.NoteTyped(const AView: IOTAEditView);
var
  mLine, mCharacter: Integer;
  mLineText: string;
begin
  mLine := AView.CursorPos.Line;
  mLineText := TDpccEditorBuffer.LineText(AView, mLine);
  mCharacter := TLspSession.ColumnToIndex(mLineText, AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer));
  NoteStartRequest(AView.Buffer.FileName, mLineText, mLine, mCharacter, TDpccCompletionSource.Typing, '');
end;

procedure TDpccEditorCompletion.SessionStartDone(AAdopted: Boolean; const AView: IOTAEditView;
  const ANow: TDpccStartNow);
var
  mRequest: TDpccStartRequest;
  mSource: TDpccCompletionSource;
  mTrigger: string;
  mNow: TDpccStartNow;
  mVerdict: TDpccStartVerdict;
  mPlace: TDpccContext;
  mFlow: Integer;
begin
  if not FStartRequest.Pending then
  begin
    Exit;
  end;
  mRequest := FStartRequest;
  mSource := FStartSource;
  mTrigger := FStartTrigger;
  FStartRequest := Default(TDpccStartRequest);
  FStartTrigger := '';
  mNow := ANow;
  if (mNow.Obstacle = TDpccStartObstacle.None) and (AView <> nil) then
  begin
    // Stelle des Worts wie beim Öffnen (TWordPlace): Wurde die Liste dort mit Esc geschlossen (#414), bleibt sie zu.
    mPlace := Default(TDpccContext);
    mPlace.FileName := mNow.FileName;
    mPlace.Line := mNow.Line - 1;
    mPlace.Character := mNow.Character;
    mPlace.Prefix := Copy(mNow.LineText, mRequest.Anchor + 1, mNow.Character - mRequest.Anchor);
    if FController.Dismissed(mPlace) then
    begin
      mNow.Obstacle := TDpccStartObstacle.Dismissed;
    end
    // Keine zweite Liste neben der offenen der IDE (L4); im Platzhalter-Modus einer Vorlage öffnet nichts von
    // selbst (wie CheckTyped und CheckDot), nur Strg+Leertaste.
    else if (Assigned(FOnIdeListOpen) and FOnIdeListOpen()) or
      ((mSource <> TDpccCompletionSource.Key) and not ListOnTyping) then
    begin
      mNow.Obstacle := TDpccStartObstacle.OtherPopup;
    end;
  end;
  mVerdict := TDpccLateStart.Verdict(mRequest, mNow, AAdopted, TDpccLateAnswers.cMaxAgeMs);
  // Immer eine Zeile (ohne Datei und Quelltext): nachgeholt oder aus welchem Grund nicht.
  TDpccGuard.Log(TDpccLateStart.LogLine(TDpccStartRequestKind.List, mVerdict,
    TDpccLateStart.AgeMs(mRequest, mNow.NowMs)));
  if (mVerdict <> TDpccStartVerdict.Replay) or (AView = nil) then
  begin
    Exit;
  end;
  // Ablaufprotokoll (LOG1): eigene Kennung; Invoke und der Controller schreiben darunter weiter.
  mFlow := TDpccFlow.Start(TDpccFlowArea.Completion);
  TDpccFlow.Step(mFlow, TDpccFlowArea.Completion, 'Eintritt nach dem Start des eingebauten Servers: Die Anfrage ' +
    'aus dem Start wird nachgeholt');
  // Das leere Ergebnis der ersten Anfrage zählt nicht für das zweite Strg+Leertaste (L3).
  FFallback.Reset;
  // Der Auslöser der ersten Anfrage ist verbraucht (AutomaticTrigger): für diese eine wiederherstellen.
  if mSource = TDpccCompletionSource.Trigger then
  begin
    if mTrigger = '(' then
    begin
      FCall.Opened := True;
    end
    else if mTrigger = #10 then
    begin
      FGuard.NewLine := True;
    end
    else if mTrigger = ';' then
    begin
      FGuard.Line := mNow.Line;
      FGuard.FileName := mNow.FileName;
    end;
  end;
  // Ohne Verzögerung: Sie ist seit der ersten Anfrage längst vorbei.
  FDelay.Running := True;
  try
    Invoke(AView, mSource);
  finally
    FDelay.Running := False;
    FCall.Opened := False;
    FGuard.NewLine := False;
  end;
end;

procedure TDpccEditorCompletion.CheckDot(const AView: IOTAEditView; const ALineText: string; ACharacter: Integer);
var
  mView: IOTAEditView;
begin
  // Delphi 12, Betriebsart Plugin (siehe Kopf).
  if (FTyping.Added <> '.') or
    not TDpccAutoOpen.DotTrigger(ALineText, ACharacter, TDpccIdeSettings.Current.OpenAfterDot) then
  begin
    Exit;
  end;
  // Dieselben Vorprüfungen wie CheckTyped: Datei von dpcc, kein Platzhalter-Modus außer vorbelegten Argumenten (K2),
  // Liste der IDE nicht offen.
  if not Assigned(FOnHandles) or not FOnHandles(AView.Buffer.FileName) or not ListOnTyping or
    (Assigned(FOnIdeListOpen) and FOnIdeListOpen()) then
  begin
    Exit;
  end;
  Log('Punkt → Liste (Delphi 12, eigener Auslöser)');
  mView := AView;
  // Nicht im Benachrichtigungsaufruf selbst, sondern gleich danach (wie CheckTyped). Wie der Weg der IDE nach „.“
  // (InvokeCodeCompletion): Sitzung anstoßen und trotzdem fragen; die übrigen Quellen liefern auch ohne Server.
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    begin
      if (mView.Buffer <> nil) and not FController.Active then
      begin
        if Assigned(FOnEnsureSession) then
        begin
          FOnEnsureSession();
        end;
        Invoke(mView, TDpccCompletionSource.Trigger);
      end;
    end);
end;

procedure TDpccEditorCompletion.CheckSignature(const AView: IOTAEditView; const ALineText: string;
  ACharacter: Integer);
var
  mView: IOTAEditView;
  mOpen: TProc<IOTAEditView>;
begin
  // Delphi 12, Betriebsart Plugin (siehe Kopf). Ob der Parameter-Hint von der Sicherung abgeschaltet ist, prüft der
  // Haken (OnTypedSignature) des Managers.
  if not CharInSet(FTyping.Added, ['(', ',']) or not Assigned(FOnTypedSignature) or
    not TDpccAutoOpen.SignatureTrigger(ALineText, ACharacter, TDpccIdeSettings.Current.ParameterHints) then
  begin
    Exit;
  end;
  if not Assigned(FOnHandles) or not FOnHandles(AView.Buffer.FileName) then
  begin
    Exit;
  end;
  Log(Format('„%s“ → Parameter-Hint (Delphi 12, eigener Auslöser)', [string(FTyping.Added)]));
  mView := AView;
  mOpen := FOnTypedSignature;
  // Nicht im Benachrichtigungsaufruf selbst, sondern gleich danach (wie CheckDot).
  TDpccMainThread.ForceQueue(TDpccFeature.Signature,
    procedure
    begin
      if mView.Buffer <> nil then
      begin
        mOpen(mView);
      end;
    end);
end;

procedure TDpccEditorCompletion.CheckXmlDoc(const AView: IOTAEditView; const ALineText: string;
  ACharacter: Integer);
var
  mView: IOTAEditView;
begin
  // Delphi 12, Betriebsart Plugin (siehe Kopf).
  if not CharInSet(FTyping.Added, ['<', '"']) or not TDpccAutoOpen.XmlDocTrigger(ALineText, ACharacter) then
  begin
    Exit;
  end;
  // Dieselben Vorprüfungen wie CheckDot.
  if not Assigned(FOnHandles) or not FOnHandles(AView.Buffer.FileName) or not ListOnTyping or
    (Assigned(FOnIdeListOpen) and FOnIdeListOpen()) then
  begin
    Exit;
  end;
  Log(Format('„%s“ in ///-Zeile → Liste (Delphi 12, eigener Auslöser)', [string(FTyping.Added)]));
  mView := AView;
  // Nicht im Benachrichtigungsaufruf selbst, sondern gleich danach (wie CheckDot).
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    begin
      if (mView.Buffer <> nil) and not FController.Active then
      begin
        if Assigned(FOnEnsureSession) then
        begin
          FOnEnsureSession();
        end;
        Invoke(mView, TDpccCompletionSource.Trigger);
      end;
    end);
end;

procedure TDpccEditorCompletion.TrackAutoParen(const AView: IOTAEditView);
var
  mRemoveAt: Integer;
begin
  if AView.CursorPos.Line <> FAutoParen.Line then
  begin
    FAutoParen.Stop;
    Exit;
  end;
  FAutoParen.Update(TDpccEditorBuffer.LineText(AView, FAutoParen.Line), mRemoveAt);
  if mRemoveAt >= 0 then
  begin
    SkipAutoParen(AView, mRemoveAt);
  end;
end;

function TDpccEditorCompletion.CursorPlace(const AView: IOTAEditView): TDpccCompletionPlace;
var
  mLine: Integer;
  mLineText: string;
begin
  mLine := AView.CursorPos.Line;
  mLineText := TDpccEditorBuffer.LineText(AView, mLine);
  Result := TDpccCompletionPlace.At(AView.Buffer.FileName, mLine,
    TLspSession.ColumnToIndex(mLineText, AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer)), mLineText);
end;

function TDpccEditorCompletion.KeyInvoke(const AView: IOTAEditView; const AIde: TDpccIdeList): Boolean;
var
  mPlace: TDpccCompletionPlace;
  mLevel: TDpccListLevel;
begin
  Result := True;
  if (AView = nil) or (AView.Buffer = nil) then
  begin
    Invoke(AView);
    Exit;
  end;
  mPlace := CursorPlace(AView);
  if FFallback.Press(mPlace, AIde) = TDpccCompletionRoute.Ide then
  begin
    // Ablaufprotokoll (LOG1): Ende der Kette dieses Strg+Leer.
    if AIde.Open then
    begin
      TDpccFlow.Step(TDpccFlow.Current(TDpccFlowArea.Completion), TDpccFlowArea.Completion, 'Ende: Liste der IDE ' +
        'ist offen, die Taste gehört ihr');
    end
    else
    begin
      TDpccFlow.Step(TDpccFlow.Current(TDpccFlowArea.Completion), TDpccFlowArea.Completion, 'Ende: zweites ' +
        'Strg+Leer an derselben Stelle nach leerer Liste, die Liste der IDE übernimmt (L3)');
    end;
    Close;
    Exit(False);
  end;
  // Gestufte Liste (K5): Ein weiteres Strg+Leertaste an der Stelle der offenen Liste wechselt ihre Stufe, die Liste
  // bleibt bis zur Antwort stehen; sonst wie bisher die übliche Liste.
  mLevel := FLevels.Press(mPlace, FController.Active, FController.Level, TDpccIdeSettings.Current.ListLevels);
  Invoke(AView, mLevel, FLevels.Stepped);
end;

procedure TDpccEditorCompletion.EditorModified(const AView: IOTAEditView);
var
  mHasBuffer, mTyped: Boolean;
  mLineText: string;
  mCharacter: Integer;
begin
  mHasBuffer := (AView <> nil) and (AView.Buffer <> nil);
  // Tippen (L5): Stand der Zeile bei jeder Änderung nachführen, auch bei offener Liste.
  mTyped := False;
  mCharacter := 0;
  if mHasBuffer then
  begin
    mTyped := TrackTyping(AView, mLineText, mCharacter);
  end;
  // Eingabe verwirft den Merker für das zweite Strg+Leertaste, sobald sich die Stelle geändert hat (L3).
  if FFallback.State <> TDpccFallbackState.Idle then
  begin
    if (AView <> nil) and (AView.Buffer <> nil) then
    begin
      FFallback.Edited(CursorPlace(AView));
    end
    else
    begin
      FFallback.Reset;
    end;
  end;
  if FController.Active then
  begin
    Recheck;
  end;
  if FPlaceholders <> nil then
  begin
    FPlaceholders.EditorModified(AView);
  end;
  // Enter am Ende der Zeile eines übernommenen Konstruktors (#489): nach dem Zeilenende anbieten.
  if not FController.Active and GuardNewLine(AView) then
  begin
    FGuard.Line := 0;
    QueueInvoke(AView, True);
  end
  else if not FController.Active and mHasBuffer then
  begin
    CheckCallOpened(AView);
    if mTyped then
    begin
      CheckTyped(AView, mLineText, mCharacter);
    end
    // Delphi 12, Betriebsart Plugin: eigene Auslöser für „.“ sowie „(“ und „,“ (siehe Kopf).
    else if TDpccIdeSettings.PluginBesideLsp then
    begin
      CheckDot(AView, mLineText, mCharacter);
      CheckSignature(AView, mLineText, mCharacter);
      CheckXmlDoc(AView, mLineText, mCharacter);
    end;
  end;
  if FAutoParen.Active and mHasBuffer then
  begin
    TrackAutoParen(AView);
  end;
end;

procedure TDpccEditorCompletion.TimerTick(Sender: TObject);
begin
  try
    Recheck;
  except
    on E: Exception do
    begin
      Log('Vervollständigung: ' + E.Message);
      TDpccGuard.Report(TDpccFeature.Completion, E);
      Close;
    end;
  end;
end;

function TDpccEditorCompletion.WindowLeft: Boolean;
var
  mReason: TDpccCloseReason;
begin
  mReason := TDpccCloseRules.Popup(FOpen.Opened, WindowState(FOpen.View, FOpen.Window, GetFocus));
  Result := mReason <> TDpccCloseReason.None;
  if Result then
  begin
    Log('Vervollständigung geschlossen: ' + TDpccCloseRules.Name(mReason));
    Close;
  end;
end;

procedure TDpccEditorCompletion.LeaveWord(AReason: TDpccCloseReason; const ALineText: string; AIndex,
  ACharacter, AColumn: Integer);
var
  mPlace: string;
begin
  // Stelle fürs Protokoll, ohne Text der Zeile: Spalte wie im Editor (ab 1), Zeichen und Wortanfang 0-basiert.
  // Steht die Spalte hinter dem Zeilenende, ist das Zeichen auf die Zeilenlänge begrenzt.
  mPlace := Format(' (Spalte %d, Zeichen %d, Wortanfang %d, Zeilenlänge %d)', [AColumn, ACharacter, FOpen.WordStart,
    Integer(Length(ALineText))]);
  // Andere Zeile: Recheck liest deren Text nicht; es zählen die Zeilen.
  if (AReason = TDpccCloseReason.OtherLine) and (FOpen.View <> nil) then
  begin
    mPlace := Format(' (Zeile %d statt %d, Spalte %d)', [FOpen.View.CursorPos.Line, FOpen.Line, AColumn]);
  end;
  if AReason <> TDpccCloseReason.NonIdentifier then
  begin
    Log('Vervollständigung geschlossen: ' + TDpccCloseRules.Name(AReason) + mPlace);
    Close;
    Exit;
  end;
  // Commit-Zeichen direkt hinter dem Wort (#429): übernehmen, das Zeichen bleibt.
  if TDpccIdeSettings.Current.CommitCharacters and (AIndex = ACharacter) and
    CharInSet(ALineText[AIndex], ['(', ';', '.']) and FController.CanCommitOnCharacter then
  begin
    FCommitChar.WordEnd := ACharacter - 1;
    FCommitChar.SuffixBytes := TEncoding.UTF8.GetByteCount(string(ALineText[AIndex]));
    try
      FController.CommitSelected;
    finally
      FCommitChar.WordEnd := -1;
    end;
    ActiveChanged;
    Exit;
  end;
  Log(Format('Vervollständigung geschlossen: Zeichen #%d getippt', [Ord(ALineText[AIndex])]) + mPlace);
  Close;
end;

procedure TDpccEditorCompletion.FollowBlanks(const ALineText: string; ACharacter, AColumn: Integer);
var
  mWordStart: Integer;
begin
  mWordStart := FOpen.WordStart;
  case TDpccCloseRules.TrailingBlanks(FOpen.LineText, ALineText, ACharacter, FOpen.WordStart, FOpen.Lost) of
    TDpccWordShift.Pulled:
      Log(Format('Vervollständigung: Leerraum am Zeilenende entfernt (gemerkt %d Zeichen), Liste bleibt offen; ' +
        'Wortanfang von %d auf %d (Spalte %d, Zeichen %d, Zeilenlänge %d)', [Integer(Length(FOpen.Lost)), mWordStart,
        FOpen.WordStart, AColumn, ACharacter, Integer(Length(ALineText))]));
    TDpccWordShift.Restored:
      Log(Format('Vervollständigung: Leerraum am Zeilenende steht wieder; Wortanfang von %d auf %d (Spalte %d, ' +
        'Zeichen %d, Zeilenlänge %d)', [mWordStart, FOpen.WordStart, AColumn, ACharacter,
        Integer(Length(ALineText))]));
  end;
end;

procedure TDpccEditorCompletion.Refilter(const ALineText: string; ALine, ACharacter: Integer);
var
  mPrefix, mRest: string;
begin
  mPrefix := Copy(ALineText, FOpen.WordStart + 1, ACharacter - FOpen.WordStart);
  // Look-ahead: Rest neu bestimmen, Entf hinter dem Cursor ändert ihn bei gleichem Präfix.
  mRest := Copy(ALineText, ACharacter + 1, TDpccWord.EndAfter(ALineText, ACharacter) - ACharacter);
  // Gekürzte Liste (#431) oder Wort nicht mehr Fortsetzung der Anfrage (Rücktaste, #616): lokal weiterfiltern
  // und im Hintergrund neu fragen. Sonst nur lokal; der Server wird beim Tippen nicht mehr gefragt.
  // Gestufte Liste (K5): Die offene Liste steht jetzt hier; ein Strg+Leertaste an dieser Stelle wechselt ihre Stufe.
  FLevels.Follow(TDpccCompletionPlace.At(FOpen.View.Buffer.FileName, ALine, ACharacter, ALineText));
  if (mPrefix <> FController.Prefix) and FController.NeedsQuery(mPrefix) then
  begin
    FController.Requery(ContextAt(FOpen.View, ALineText, ALine, ACharacter, FOpen.WordStart));
  end
  else
  begin
    FController.UpdatePrefix(mPrefix, mRest);
  end;
end;

procedure TDpccEditorCompletion.Recheck;
var
  mCursor: TOTAEditPos;
  mLineText: string;
  mCharacter, mIndex: Integer;
  mReason: TDpccCloseReason;
begin
  if not FController.Active or (FOpen.View = nil) then
  begin
    ActiveChanged;
    Exit;
  end;
  if WindowLeft then
  begin
    Exit;
  end;
  mCursor := FOpen.View.CursorPos;
  mLineText := '';
  mCharacter := 0;
  if mCursor.Line = FOpen.Line then
  begin
    mLineText := TDpccEditorBuffer.LineText(FOpen.View, mCursor.Line);
    mCharacter := TLspSession.ColumnToIndex(mLineText, mCursor.Col, TDpccEditorBuffer.TabStops(FOpen.View.Buffer));
    // Hat der Editor nur Leerraum am Zeilenende vor dem Wortanfang entfernt, ist das kein „vor dem Wortanfang“.
    FollowBlanks(mLineText, mCharacter, mCursor.Col);
  end;
  // Andere Zeile, Cursor vor dem Wortanfang oder ein Zeichen, das kein Bezeichner ist: Wort verlassen.
  mReason := TDpccCloseRules.PopupWord(mCursor.Line = FOpen.Line, mLineText, FOpen.WordStart, mCharacter, mIndex);
  if mReason <> TDpccCloseReason.None then
  begin
    LeaveWord(mReason, mLineText, mIndex, mCharacter, mCursor.Col);
    Exit;
  end;
  // Stand der Zeile für den nächsten Abgleich.
  FOpen.LineText := mLineText;
  Refilter(mLineText, mCursor.Line, mCharacter);
  ActiveChanged;
end;

end.
