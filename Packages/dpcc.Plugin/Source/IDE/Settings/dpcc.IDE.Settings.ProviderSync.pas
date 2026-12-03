unit dpcc.IDE.Settings.ProviderSync;

// Abgleich der beiden Stellen in Tools › Optionen, an denen man dpcc ein- und ausschaltet, solange der Dialog offen ist:
// das Feld „Code Insight-Manager“ der IDE (Editor › Sprache › Code Insight) und die Betriebsart auf der Seite „dpcc“.
// Die Regeln (zuletzt geändert gilt, Zuordnung Betriebsart ↔ Anbieter) stehen getestet in
// dpcc.Core.Settings.ProviderSync; hier werden sie an den Dialog angeschlossen.
// Die Open Tools API hat keinen Weg, den Anbieter zur Laufzeit zu setzen oder die Seite der IDE zu benachrichtigen
// (IOTACodeInsightServices kennt nur An- und Abmelden und HandlesFile, IOTAEditOptions keinen Anbieter,
// IOTACodeInsightManagerEnvOptions meldet die Wahl erst mit OK). Die Seite „dpcc“ lebt aber im selben Dialog und im
// selben Prozess: Sie sucht das Bedienelement der Nachbarseite über die VCL-Komponenten des Dialogs (Name
// CodeInsightManagerCombo, Klasse TComboBox, daneben die Sprachauswahl cmbxSourceFileType), liest es und setzt es so,
// wie der Nutzer es täte (Eintrag wählen, dann das OnSelect der IDE). Kein Hook, keine Fensternachrichten, keine
// festen Positionen; wird nichts gefunden, geschieht still nichts (eine Zeile im Protokoll).
// Ablauf: Ein Timer der Seite (cTickMs) sieht nach, solange die Seite besteht – die Seite der IDE entsteht erst, wenn
// man sie öffnet. Er gleicht nur ab, wenn die Sprachauswahl Delphi zeigt. Was das Feld zeigt, ordnet er über die
// angemeldeten Manager (DisplayName bzw. Name → IDString) einem Anbieter zu; womit die IDE arbeitet, sagt
// IOTACodeInsightServices.HandlesFile. Wählt der Nutzer auf der Seite eine Betriebsart, setzt er das Feld sofort bzw.
// sobald es da ist; ändert sich das Feld, zeigt die Seite die passende Betriebsart. Mit OK übernimmt die IDE ihr Feld
// selbst (ManagerEnabled/ManagerDisabled → TDpccIdeInsightSwitch.ProviderChosen), die Seite ihre Betriebsart; beide
// sagen dasselbe. Abbrechen verwirft beides, denn gesetzt ist nur der Inhalt des Dialogs.
// Falle Delphi 12 ohne geöffnetes Projekt: Wechselt das Feld auf DelphiLSP und wird OK gedrückt, wirft die IDE eine
// Zugriffsverletzung in IDELSP290.bpl (TLSPKibitzManager.ManagerEnabled, Fehler der IDE). Dort setzt dpcc das Feld auf
// keinen anderen Anbieter als dpcc; die Wahl auf der Seite gilt dann wie bisher über die Registry (nach dem Neustart).
// Delphi 12 seit 03.12.2026 (TDpccIdeCheck.PluginKeepsLsp): Die Betriebsart Plugin gehört dort zu DelphiLSP. Der
// Abgleich setzt das Feld nie auf dpcc; Plugin und Server verlangen DelphiLSP (zeigt das Feld es schon, geschieht
// nichts, also auch kein OK-Wechsel, der die Zugriffsverletzung auslöst). dpcc im Feld gewählt zeigt auf der Seite
// Plugin, DelphiLSP lässt Plugin stehen. Den Anbieter dpcc nach einer Wahl im Feld stellt der Plan nach dem Dialog in
// der Registry zurück (TDpccIdeInsightSwitch.ProviderChosen).
// Delphi 12 seit Auftrag MS, Schritt 2 (Entscheidung vom 03.12.2026): Ein Wechsel der Betriebsart gilt dort erst nach
// dem Neustart; die laufende Sitzung bleibt, wie sie begann. Der Abgleich setzt das Feld der IDE dort deshalb gar nicht
// mehr (PushAllowed): Mit OK übernähme die IDE ein gesetztes Feld, riefe ManagerEnabled/ManagerDisabled und stellte den
// Anbieter in der laufenden Sitzung halb um. Auch die Betriebsart der offenen Seite geht nicht mehr an die Umleitung
// (ReportMode). Es bleibt die Richtung Feld → Seite: Wählt der Nutzer im Feld selbst einen Anbieter, zeigt die Seite
// die passende Betriebsart (nur die Wahl; sie gilt nach dem Neustart). Delphi 13 gleicht ab wie bisher.

interface

uses
  dpcc.UI.Settings.Page;

type
  TDpccProviderFieldSync = class
  public
    /// <summary>Abgleich für die Seite APage einschalten (nach LoadFrom); lebt und endet mit der Seite.</summary>
    class procedure Attach(APage: TDpccSettingsPage); static;
    /// <summary>Beim Schließen des Dialogs (DialogClosed, nach dem Speichern der Seite): Hat der Abgleich das Feld
    /// der IDE gesetzt und wurde mit OK (AAccepted) geschlossen, hat die IDE den Anbieter schon selbst umgestellt –
    /// dann dessen Kennung, sonst '' (unter Delphi 12 immer ''). Gibt die Betriebsart für die Umleitung wieder frei
    /// (ClearPendingMode).</summary>
    class function TakeCommitted(AAccepted: Boolean): string; static;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.StrUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.Forms,
  ToolsAPI,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ProviderSync,
  dpcc.Core.Settings.IdeCheck,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.IdeSettingsCheck,
  dpcc.IDE.Foundation.LspRedirect;

const
  cComboName = 'CodeInsightManagerCombo';
  cLanguageName = 'cmbxSourceFileType';
  /// <summary>Takt des Abgleichs.</summary>
  cTickMs = 200;
  /// <summary>Suche nach dem Feld höchstens so oft (die Seite der IDE entsteht erst beim Öffnen).</summary>
  cSearchMs = 600;
  /// <summary>Beispieldatei für HandlesFile (wie dpcc.IDE.Completion.Register).</summary>
  cSample = 'dpcc.pas';

type
  TFieldSync = class(TComponent)
  private
    FPage: TDpccSettingsPage;
    FSync: TDpccProviderSync;
    FTimer: TTimer;
    FCombo: TComboBox;
    FLanguage: TComboBox;
    FLastSearch: UInt64;
    FLoggedOtherLanguage: Boolean;
    FBusy: Boolean;
    /// <summary>Womit die IDE beim ersten Blick auf das Feld arbeitete; was dpcc zuletzt gesetzt hat ('' = nichts).
    /// </summary>
    FCommitted: string;
    FPushed: string;
    /// <summary>Was das Feld beim letzten Blick zeigte (Sprache Delphi).</summary>
    FFieldNow: string;
    /// <summary>Betriebsart an die Umleitung melden (gilt bis zum Speichern bzw. Abbrechen); unter Delphi 12 nicht.
    /// </summary>
    procedure ReportMode;
    procedure Tick(Sender: TObject);
    procedure ModeChanged;
    procedure Search;
    function DelphiShown: Boolean;
    function FieldProvider: string;
    function DisplayFor(const AId: string): string;
    function PushAllowed(const ATarget: string; out AReason: string): Boolean;
    procedure Push(const AField, ATarget: string);
    procedure LogFound(ACandidates: Integer);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(APage: TDpccSettingsPage); reintroduce;
    destructor Destroy; override;
  end;

/// <summary>Text, unter dem die IDE einen Manager im Feld führt: IOTACodeInsightSelection.DisplayName, sonst Name.
/// </summary>
function DisplayOf(const AManager: IOTACodeInsightManager): string;
var
  mSelection: IOTACodeInsightSelection;
begin
  Result := '';
  if AManager = nil then
  begin
    Exit;
  end;
  if Supports(AManager, IOTACodeInsightSelection, mSelection) then
  begin
    Result := mSelection.DisplayName;
  end;
  if Trim(Result) = '' then
  begin
    Result := AManager.Name;
  end;
end;

/// <summary>Anbieter, mit dem die IDE jetzt Delphi-Dateien bedient ('' = unbekannt).</summary>
function CommittedProvider: string;
var
  mServices: IOTACodeInsightServices;
  mIndex: Integer;
  mManager: IOTACodeInsightManager;
begin
  Result := '';
  if not Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    Exit;
  end;
  for mIndex := 0 to mServices.CodeInsightManagerCount - 1 do
  begin
    mManager := mServices.CodeInsightManager[mIndex];
    if (mManager <> nil) and mServices.HandlesFile(cSample, mManager.GetIDString) then
    begin
      Result := mManager.GetIDString;
    end;
  end;
  if Result = '' then
  begin
    Result := TDpccIdeSettingsCheck.RunningProvider;
  end;
end;

/// <summary>Alle TComboBox mit dem Namen AName unter AParent (rekursiv über die Bedienelemente).</summary>
procedure CollectCombos(AParent: TWinControl; const AName: string; var AFound: TArray<TComboBox>);
var
  mIndex: Integer;
  mControl: TControl;
begin
  for mIndex := 0 to AParent.ControlCount - 1 do
  begin
    mControl := AParent.Controls[mIndex];
    if (mControl is TComboBox) and SameText(mControl.Name, AName) then
    begin
      AFound := AFound + [TComboBox(mControl)];
    end;
    if mControl is TWinControl then
    begin
      CollectCombos(TWinControl(mControl), AName, AFound);
    end;
  end;
end;

/// <summary>Die Sprachauswahl derselben Seite wie ACombo (gleicher Besitzer), sonst nil.</summary>
function LanguageOf(ACombo: TComboBox): TComboBox;
var
  mFound: TComponent;
begin
  Result := nil;
  if ACombo.Owner = nil then
  begin
    Exit;
  end;
  mFound := ACombo.Owner.FindComponent(cLanguageName);
  if mFound is TComboBox then
  begin
    Result := TComboBox(mFound);
  end;
end;

/// <summary>Name der Sprache Delphi, wie die Sprachauswahl ihn zeigt (IOTAEditOptions.OptionsName).</summary>
function DelphiLanguageName: string;
var
  mServices: IOTAEditorServices70;
  mOptions: IOTAEditOptions;
begin
  Result := '';
  if Supports(BorlandIDEServices, IOTAEditorServices70, mServices) then
  begin
    mOptions := mServices.GetEditOptions(cDefEdPascal);
    if mOptions <> nil then
    begin
      Result := mOptions.OptionsName;
    end;
  end;
end;

/// <summary>Gemerkter Anbieter von vor dpcc (Merker „Insight Manager“), '' ohne.</summary>
function RememberedProvider: string;
var
  mInput: TDpccIdeCheckInput;
  mMarker: TDpccIdeMarker;
begin
  Result := '';
  mInput := TDpccIdeSettingsCheck.Read(TDpccIdeSettings.Current);
  if mInput.TryGetMarker(TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue, mMarker) and
    mMarker.OriginalExists then
  begin
    Result := Trim(mMarker.Original);
  end;
end;

var
  /// <summary>Abgleich des offenen Dialogs (es gibt höchstens einen); nil ohne.</summary>
  GCurrent: TFieldSync;

{ TFieldSync }

constructor TFieldSync.Create(APage: TDpccSettingsPage);
var
  mRemembered: string;
begin
  inherited Create(APage);
  FPage := APage;
  mRemembered := '';
  try
    mRemembered := RememberedProvider;
  except
    on E: Exception do
      TDpccGuard.Log('Abgleich Code-Insight-Manager: Merker nicht gelesen: ' + TDpccGuard.ErrorText(E));
  end;
  FSync := TDpccProviderSync.Create(APage.Mode, mRemembered,
    TDpccIdeCheck.PluginKeepsLsp(TDpccIdeSettingsCheck.BaseKey));
  FPage.OnModeChanged :=
    procedure
    begin
      ModeChanged;
    end;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := cTickMs;
  FTimer.OnTimer := Tick;
  FTimer.Enabled := True;
  GCurrent := Self;
  ReportMode;
end;

procedure TFieldSync.ReportMode;
begin
  // Delphi 12: Die Umleitung bleibt bis zum Neustart bei der Betriebsart vom Start; die offene Seite ändert nichts.
  if TDpccIdeSettings.SwitchNeedsRestart then
  begin
    Exit;
  end;
  TDpccLspRedirectHook.SetPendingMode(FSync.Mode);
end;

destructor TFieldSync.Destroy;
begin
  if FTimer <> nil then
  begin
    FTimer.Enabled := False;
  end;
  if FPage <> nil then
  begin
    FPage.OnModeChanged := nil;
  end;
  if GCurrent = Self then
  begin
    GCurrent := nil;
  end;
  FreeAndNil(FSync);
  inherited;
end;

procedure TFieldSync.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
  begin
    if AComponent = FCombo then
    begin
      FCombo := nil;
      FLanguage := nil;
    end
    else if AComponent = FLanguage then
    begin
      FLanguage := nil;
    end;
  end;
end;

procedure TFieldSync.LogFound(ACandidates: Integer);
var
  mServices: IOTACodeInsightServices;
  mIndex: Integer;
  mManagers, mItems: string;
  mManager: IOTACodeInsightManager;
begin
  mManagers := '';
  if Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    for mIndex := 0 to mServices.CodeInsightManagerCount - 1 do
    begin
      mManager := mServices.CodeInsightManager[mIndex];
      if mManager <> nil then
      begin
        mManagers := mManagers + Format('%s„%s“ = %s', [IfThen(mManagers <> '', '; ', ''), DisplayOf(mManager),
          mManager.GetIDString]);
      end;
    end;
  end;
  mItems := string.Join(' | ', FCombo.Items.ToStringArray);
  TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Feld gefunden (%d Kandidat(en), Seite %s, Sprachauswahl %s); ' +
    'Einträge: %s; Manager: %s', [ACandidates, IfThen(FCombo.Owner <> nil, FCombo.Owner.ClassName, '-'),
    IfThen(FLanguage <> nil, '„' + FLanguage.Text + '“', 'nicht gefunden'), mItems, mManagers]));
end;

procedure TFieldSync.Search;
var
  mForm: TCustomForm;
  mFound: TArray<TComboBox>;
  mCombo: TComboBox;
begin
  mForm := GetParentForm(FPage);
  if mForm = nil then
  begin
    Exit;
  end;
  mFound := nil;
  CollectCombos(mForm, cComboName, mFound);
  // Nur das Feld einer Seite mit Sprachauswahl (Editor › Sprache); gibt es keins, das erste.
  for mCombo in mFound do
  begin
    if LanguageOf(mCombo) <> nil then
    begin
      FCombo := mCombo;
      Break;
    end;
  end;
  if (FCombo = nil) and (Length(mFound) > 0) then
  begin
    FCombo := mFound[0];
  end;
  if FCombo = nil then
  begin
    Exit;
  end;
  FCombo.FreeNotification(Self);
  FLanguage := LanguageOf(FCombo);
  if FLanguage <> nil then
  begin
    FLanguage.FreeNotification(Self);
  end;
  LogFound(Length(mFound));
end;

function TFieldSync.DelphiShown: Boolean;
var
  mName: string;
begin
  // Ohne Sprachauswahl nichts anfassen: Das Feld könnte einer anderen Sprache gehören.
  Result := False;
  if FLanguage = nil then
  begin
    Exit;
  end;
  mName := DelphiLanguageName;
  Result := (mName <> '') and SameText(Trim(FLanguage.Text), Trim(mName));
  if not Result and not FLoggedOtherLanguage then
  begin
    FLoggedOtherLanguage := True;
    TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Sprachauswahl zeigt „%s“, nicht „%s“ – kein Abgleich, ' +
      'solange nicht Delphi gewählt ist', [FLanguage.Text, mName]));
  end;
end;

function TFieldSync.FieldProvider: string;
var
  mServices: IOTACodeInsightServices;
  mIndex: Integer;
  mText: string;
  mManager: IOTACodeInsightManager;
begin
  Result := '';
  if FCombo.ItemIndex < 0 then
  begin
    Exit;
  end;
  mText := FCombo.Items[FCombo.ItemIndex];
  if not Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    Exit;
  end;
  for mIndex := 0 to mServices.CodeInsightManagerCount - 1 do
  begin
    mManager := mServices.CodeInsightManager[mIndex];
    if (mManager <> nil) and SameText(DisplayOf(mManager), mText) then
    begin
      Exit(mManager.GetIDString);
    end;
  end;
end;

function TFieldSync.DisplayFor(const AId: string): string;
var
  mServices: IOTACodeInsightServices;
  mIndex: Integer;
  mManager: IOTACodeInsightManager;
begin
  Result := '';
  if not Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    Exit;
  end;
  for mIndex := 0 to mServices.CodeInsightManagerCount - 1 do
  begin
    mManager := mServices.CodeInsightManager[mIndex];
    if (mManager <> nil) and SameText(mManager.GetIDString, AId) then
    begin
      Exit(DisplayOf(mManager));
    end;
  end;
end;

function TFieldSync.PushAllowed(const ATarget: string; out AReason: string): Boolean;
begin
  AReason := '';
  Result := True;
  // Delphi 12: Ein Wechsel der Betriebsart gilt nach dem Neustart. dpcc setzt das Feld der IDE dort nie: Mit OK
  // übernähme die IDE es und stellte den Anbieter in der laufenden Sitzung um (ohne geöffnetes Projekt bringt ein
  // Wechsel auf DelphiLSP dort sogar eine Zugriffsverletzung der IDE in IDELSP290.bpl). Die Wahl der Seite gilt mit OK
  // über die Registry.
  if TDpccIdeSettings.SwitchNeedsRestart then
  begin
    AReason := 'Delphi 12: Ein Wechsel der Betriebsart gilt nach dem Neustart, dpcc setzt das Feld der IDE in der ' +
      'laufenden Sitzung nicht (Ziel wäre „' + ATarget + '“); die Wahl gilt mit OK über die Registry';
    Result := False;
  end;
end;

procedure TFieldSync.Push(const AField, ATarget: string);
var
  mDisplay, mReason: string;
  mIndex: Integer;
begin
  if not PushAllowed(ATarget, mReason) then
  begin
    FSync.Block;
    TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Feld bleibt auf „%s“ statt „%s“: %s', [AField, ATarget,
      mReason]));
    Exit;
  end;
  mDisplay := DisplayFor(ATarget);
  mIndex := -1;
  if mDisplay <> '' then
  begin
    mIndex := FCombo.Items.IndexOf(mDisplay);
  end;
  if mIndex < 0 then
  begin
    FSync.Block;
    TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: kein Eintrag für „%s“ im Feld, es bleibt auf „%s“',
      [ATarget, AField]));
    Exit;
  end;
  // Wie der Nutzer: Eintrag wählen, dann das Ereignis der IDE (sie merkt sich die Wahl für OK).
  FCombo.ItemIndex := mIndex;
  if Assigned(FCombo.OnSelect) then
  begin
    FCombo.OnSelect(FCombo);
  end;
  FSync.Pushed(ATarget);
  FPushed := ATarget;
  FFieldNow := ATarget;
  TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Betriebsart %s auf der Seite dpcc → Feld „%s“ (%s, vorher %s)',
    [TDpccOperatingModes.LogName(FSync.Mode), mDisplay, ATarget, IfThen(AField <> '', AField, '-')]));
end;

procedure TFieldSync.Tick(Sender: TObject);
var
  mField, mCommitted, mTarget: string;
  mFirst: Boolean;
begin
  if FBusy then
  begin
    Exit;
  end;
  FBusy := True;
  try
    try
      if FCombo = nil then
      begin
        if GetTickCount64 - FLastSearch < cSearchMs then
        begin
          Exit;
        end;
        FLastSearch := GetTickCount64;
        Search;
        if FCombo = nil then
        begin
          Exit;
        end;
      end;
      if not DelphiShown then
      begin
        Exit;
      end;
      mField := FieldProvider;
      FFieldNow := mField;
      mFirst := not FSync.Seen;
      mCommitted := '';
      if mFirst then
      begin
        mCommitted := CommittedProvider;
        FCommitted := mCommitted;
      end;
      // Nur am sichtbaren Feld kann der Nutzer wählen; beim Anzeigen lädt die IDE es neu (Observe).
      if FSync.Observe(mField, mCommitted, FCombo.Showing) then
      begin
        FPage.ShowMode(FSync.Mode);
        ReportMode;
        TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Feld „%s“ → Betriebsart %s auf der Seite dpcc',
          [mField, TDpccOperatingModes.LogName(FSync.Mode)]));
      end
      else if mFirst then
      begin
        TDpccGuard.Log(Format('Abgleich Code-Insight-Manager: Feld zeigt „%s“, die IDE arbeitet mit „%s“, Seite %s%s',
          [mField, mCommitted, TDpccOperatingModes.LogName(FSync.Mode), IfThen(FSync.Pending, ' – Feld folgt der Seite',
          '')]));
      end;
      if FSync.Target(mField, mTarget) then
      begin
        Push(mField, mTarget);
      end;
    except
      on E: Exception do
      begin
        // Nie den Dialog stören: abschalten, eine Zeile ins Protokoll.
        FTimer.Enabled := False;
        TDpccGuard.Log('Abgleich Code-Insight-Manager: abgeschaltet nach Fehler: ' + TDpccGuard.ErrorText(E));
      end;
    end;
  finally
    FBusy := False;
  end;
end;

procedure TFieldSync.ModeChanged;
begin
  FSync.PageChanged(FPage.Mode);
  ReportMode;
  Tick(nil);
end;

{ TDpccProviderFieldSync }

class procedure TDpccProviderFieldSync.Attach(APage: TDpccSettingsPage);
begin
  if APage <> nil then
  begin
    TFieldSync.Create(APage);
  end;
end;

class function TDpccProviderFieldSync.TakeCommitted(AAccepted: Boolean): string;
begin
  Result := '';
  try
    // Mit OK übernimmt die IDE ihr Feld (gemessen in Delphi 13 am 30.11.2026: auch ein Feld, das dpcc gesetzt hat,
    // während ihre Seite verborgen war) und stellt den Anbieter sofort um.
    if AAccepted and (GCurrent <> nil) and GCurrent.FSync.Seen and (GCurrent.FFieldNow <> '') and
      not SameText(GCurrent.FFieldNow, GCurrent.FCommitted) then
    begin
      Result := GCurrent.FFieldNow;
{$IF CompilerVersion < 37.0}
      // Delphi 12 übernimmt das Feld zwar, stellt aber nicht vollständig um (gemessen am 30.11.2026: nach Aus → Plugin
      // mit OK zeigte die IDE weiter ihre eigene Liste über DelphiLSP, nach dem Neustart die von dpcc). Dort gilt der
      // Wechsel deshalb wie bisher nach dem Neustart, mit dem Hinweis dazu.
      TDpccGuard.Log('Abgleich Code-Insight-Manager: Delphi 12 übernimmt das Feld „' + Result + '“ mit OK, stellt ' +
        'aber erst nach dem Neustart vollständig um');
      Result := '';
{$ENDIF}
    end;
  finally
    TDpccLspRedirectHook.ClearPendingMode;
  end;
end;

end.
