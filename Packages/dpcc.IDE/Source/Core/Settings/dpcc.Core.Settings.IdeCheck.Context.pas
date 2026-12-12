unit dpcc.Core.Settings.IdeCheck.Context;

// Der IDE-Kontext der Betriebsart (TDpccIdeContext) mit seinem Plan (TDpccIdeContextPlan): Ziele der Betriebsarten
// Plugin und Server, Plan mit Merkern und Rückwegen (Ensure, Restore, Altbestand), Reparatur beim Beenden, Übernahme
// der IDE-Funktionen (FeatureCopies), Merker lesen und schreiben, Statuszeilen und Hinweise. Eigene Unit, weil das
// der größte, in sich geschlossene Teil von dpcc.Core.Settings.IdeCheck ist; dort stehen TDpccIdeContext und
// TDpccIdeContextPlan als Aliasse. TDpccIdeCheck (Orte, Anbieter, Evaluate) kommt aus dpcc.Core.Settings.IdeCheck
// und ist nur im implementation-Teil eingebunden. „Siehe Kopf der Unit“ meint hier den Kopf von
// dpcc.Core.Settings.IdeCheck.

interface

uses
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.IdeCheck.Types;

type
  TDpccIdeContextPlan = record
    Trigger: TDpccIdeContextTrigger;
    Mode: TDpccIdeMode;
    ProviderBefore: string;
    ProviderAfter: string;
    /// <summary>dpcc danach an (Betriebsart Plugin oder Server).</summary>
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
    /// <summary>Betriebsart Plugin oder Server ohne Managerwechsel (Delphi 12, TDpccIdeCheck.PluginKeepsLsp): Der
    /// Anbieter bleibt bzw. wird DelphiLSP, dpcc arbeitet daneben.</summary>
    KeepsLsp: Boolean;
    /// <summary>Altbestand Server: Die Überführung stand aus (AInput.Dpcc.LegacyServerPending); mit diesem Plan ist
    /// sie erledigt. Die IDE-Schicht hält das nach dem Ausführen fest; ApplyTo nimmt LegacyServerPending zurück.
    /// </summary>
    LegacyServerDone: Boolean;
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

  TDpccIdeContext = class
  public const
    /// <summary>Anfang der Merker-Namen: "IdeSet &lt;Version&gt; &lt;Schlüssel&gt;\&lt;Wert&gt;".</summary>
    cMarkerPrefix = 'IdeSet ';
    /// <summary>Erste Hauptversion, deren IDE für dpcc den Satz Borland.EditOptions.Pascal liest (Delphi 13, gemessen
    /// am 28.11.2026); nur dort übernimmt FeatureCopies die Funktionen der IDE.</summary>
    cFeatureCopyVersion = 37;
  public
    /// <summary>Funktionen der IDE in den Satz von dpcc (CI-OPT; Startweg, nicht Teil von Plan): nur unter Delphi 13
    /// (Hauptversion ab cFeatureCopyVersion) und nur in den Betriebsarten Plugin und Server (AMode, wie der Plan beim
    /// Start sie ergibt) je ein Schreiben nach TDpccIdeCheck.cPascalKey für jeden Wert aus
    /// TDpccIdeCheck.FeatureValueNames, der dort fehlt und im Satz von DelphiLSP (cLspKey) steht, mit dessen Wert.
    /// Gibt es cPascalKey nicht, nichts (kein Schlüssel wird angelegt). Ohne Merker: Der Wert gehört danach dem
    /// Nutzer, kein Rückweg.</summary>
    class function FeatureCopies(const AInput: TDpccIdeCheckInput; AMode: TDpccOperatingMode): TArray<TDpccIdeWrite>;
      static;
    /// <summary>Werte, die dpcc in den Betriebsarten Plugin und Server setzt, nach den dpcc-Einstellungen in
    /// AInput.Dpcc (die Betriebsart selbst zählt nicht): Anbieter = dpcc; an jedem Ort aus
    /// TDpccIdeCheck.DpccKeys(AInput) Auto Code Completions = True, Auto Invoke = True, Auto Invoke Delay = -1, Auto
    /// Code Parameters = True, bei eigenem Tooltip Help Insight und Declaration Information = False, mit Werten beim
    /// Debuggen ToolTip Watches = False;
    /// AutoInvokeCompletionOnParameterInsight = False. Unter Delphi 12 (TDpccIdeCheck.PluginKeepsLsp) ohne Anbieter
    /// und ohne Auto Code Completions, dafür Auto Invoke und Auto Code Parameters = False (siehe Kopf der Unit).
    /// </summary>
    class function Targets(const AInput: TDpccIdeCheckInput): TArray<TDpccIdeTarget>; static;
    /// <summary>Passt der Wert (fehlend: Vorgabe der IDE) zu ATarget?</summary>
    class function Matches(AExists: Boolean; const AValue: TDpccIdeRegValue; const ATarget: string;
      AKind: TDpccIdeValueKind): Boolean; static;
    /// <summary>Schreibaktionen für den Anlass ATrigger (siehe Kopf der Unit); die Betriebsart davor ist die
    /// gespeicherte (AInput.Dpcc). Steht die Überführung des Altbestands aus (AInput.Dpcc.LegacyTooltipPending) und
    /// ergibt der Plan Plugin oder Server, ergänzt er zuerst die fehlenden Merker für Help Insight und ToolTip
    /// Watches (LegacyNames) und meldet LegacyTooltipDone. Jeder Plan meldet LegacyServerDone, wenn die Überführung
    /// der Betriebsart Server ausstand.</summary>
    class function Plan(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger): TDpccIdeContextPlan;
      overload; static;
    /// <summary>Wie oben mit der Betriebsart vor dem Anlass (AModeBefore): Die Seite dpcc speichert die neue
    /// Betriebsart schon mit OK. Der Plan hängt seit dem 04.12.2026 nicht mehr davon ab (die Hinweise zum Wechsel
    /// Aus ↔ Server sind entfallen).</summary>
    class function Plan(const AInput: TDpccIdeCheckInput; ATrigger: TDpccIdeContextTrigger;
      AModeBefore: TDpccOperatingMode): TDpccIdeContextPlan; overload; static;
    /// <summary>Anlass, der eine Betriebsart herstellt: Plugin = MasterOn, Server = ServerOn, Aus = MasterOff. Nach OK
    /// im Optionsdialog gilt die Betriebsart, die beim Ausführen gespeichert ist (auch eine Wahl im Code-Insight-Dialog
    /// der IDE im selben OK), nicht die beim Schließen gelesene.</summary>
    class function ModeTrigger(AMode: TDpccOperatingMode): TDpccIdeContextTrigger; static;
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
    /// geschrieben (gesetzt oder zurückgedreht; in jeder Betriebsart), die sein Hinweis (Notice) nicht schon nennt,
    /// dieselbe klare Zeile wie nach OK: Die IDE liest sie erst beim nächsten Start, bis dahin gelten die bisherigen.
    /// '' ohne solche Werte und unter jeder anderen Version von ABaseKey (Basisschlüssel oder Version wie "23.0").
    /// </summary>
    class function StartNotice(const APlan: TDpccIdeContextPlan; const ABaseKey: string): string; static;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  dpcc.Core.Settings.ModeState,
  dpcc.Core.Editor.CodeInsightKeys,
  dpcc.Core.Settings.IdeCheck,
  dpcc.Core.Settings.IdeCheck.Texts;

{ TDpccIdeContext }

/// <summary>Ziele der Betriebsarten Plugin und Server unter Delphi 12 (TDpccIdeCheck.PluginKeepsLsp): Der Anbieter
/// bleibt DelphiLSP (kein Anbieter-Ziel); an jedem Ort aus DpccKeys (dort nur der Satz von DelphiLSP) Auto Invoke und
/// Auto Code Parameters = False, damit DelphiLSP neben dpcc keine eigene Liste und keine eigene Parameterhilfe öffnet,
/// Auto Invoke Delay = -1 wie bisher; Help Insight, Declaration Information und ToolTip Watches wie in Delphi 13. Auto
/// Code Completions bleibt (Strg+Leertaste der IDE als zweiter Weg).</summary>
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
/// auch wenn dpcc den Wert früher anders gesetzt hatte (etwa die Betriebsart Server vor dem 04.12.2026: True). Steht
/// der Wert schon richtig, nennt aber ein Merker einen anderen geschriebenen Wert (dpcc hatte ihn in der anderen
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
  mBack: string;
  mHasProviderMarker, mExplicitBack, mKeepsLsp, mLspLike: Boolean;
  mProvider: TDpccIdeProvider;
  mStored: TDpccOperatingMode;
begin
  Result := Default(TDpccIdeContextPlan);
  Result.Trigger := ATrigger;
  Result.ProviderBefore := Trim(AInput.ProviderId);
  Result.ProviderAfter := Result.ProviderBefore;
  mProvider := TDpccIdeCheck.ProviderOf(AInput.ProviderId);
  // Delphi 12: Betriebsarten Plugin und Server ohne Managerwechsel (siehe Kopf der Unit).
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
        // Für die IDE wie Plugin: dieselben Ziele, derselbe Anbieter; nur der Sprachserver von dpcc ist ein eigener
        // Prozess.
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Server;
      end;
  else
    begin
      // Beim Start entscheidet der gewählte Anbieter: dpcc → dpcc arbeitet (Plugin; eine gespeicherte Betriebsart
      // Server bleibt Server). Sonst Aus (wie früher „Hauptschalter aus“), mit zwei Ausnahmen (siehe unten).
      mStored := AInput.Dpcc.OperatingMode;
      mLspLike := mProvider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown];
      if mProvider = TDpccIdeProvider.Dpcc then
      begin
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Plugin;
        if mStored = TDpccOperatingMode.Server then
        begin
          Result.OperatingMode := TDpccOperatingMode.Server;
        end;
      end
      else if mKeepsLsp and TDpccOperatingModes.Works(mStored) and mLspLike then
      begin
        // Delphi 12: DelphiLSP ist in den Betriebsarten Plugin und Server der Normalfall, kein Grund für Aus.
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := mStored;
      end
      else if (mStored = TDpccOperatingMode.Server) and mLspLike and AInput.Dpcc.LegacyServerPending then
      begin
        // Altbestand (Delphi 13): Server aus der Zeit der Umleitung hat DelphiLSP als Anbieter. Einmalig bleibt es
        // Server, und der Plan stellt den Anbieter unten auf dpcc.
        Result.Mode := TDpccIdeMode.Dpcc;
        Result.OperatingMode := TDpccOperatingMode.Server;
      end
      else
      begin
        Result.Mode := TDpccIdeMode.Ide;
        Result.OperatingMode := TDpccOperatingMode.Off;
      end;
    end;
  end;
  Result.Enabled := Result.Mode = TDpccIdeMode.Dpcc;
  Result.EnabledChanged := Result.Enabled <> AInput.Dpcc.Works;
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
      // Anbieter dpcc (Altbestand, Wahl im Dialog der IDE) oder ein anderer (Plugin bzw. Server mit OK): zurück auf
      // DelphiLSP, ohne Merker; ohne Wert (Vorgabe der IDE) und mit DelphiLSP nichts.
      if mProvider in [TDpccIdeProvider.Dpcc, TDpccIdeProvider.Other] then
      begin
        AddWrite(Result, TDpccIdeCheck.cSourceOptionsKey, TDpccIdeCheck.cProviderValue, TDpccIdeCheck.cDelphiLspId,
          False);
        AddName(Result.RestoredNames, TDpccIdeCheck.cProviderValue);
        Result.ProviderAfter := TDpccIdeCheck.cDelphiLspId;
        Result.ProviderChanged := True;
        Result.Notice := Format(Txt(TIdeCheckText.NoticePluginKeepsLsp),
          [TDpccModeState.ModeName(Result.OperatingMode)]);
      end
      else if (ATrigger in [TDpccIdeContextTrigger.MasterOn, TDpccIdeContextTrigger.ServerOn]) and
        (Length(Result.SetNames) + Length(Result.RestoredNames) > 0) then
      begin
        // Plugin bzw. Server mit OK: Bis zum Neustart öffnet DelphiLSP seine eigene Liste weiter (Optionen beim Start
        // gelesen).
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
  // Betriebsart Aus: alles zurückdrehen, was dpcc selbst geändert hat (nur, was noch so steht), auch die Merker aus
  // der früheren Betriebsart Server. Aus ausdrücklich gewählt, während dpcc Anbieter ist: Der Anbieter geht in jedem
  // Fall zurück (gemerkter Wert, sonst DelphiLSP), auch wenn der Nutzer dpcc in den Optionen der IDE selbst gewählt
  // hatte.
  mExplicitBack := (ATrigger = TDpccIdeContextTrigger.MasterOff) and (mProvider = TDpccIdeProvider.Dpcc);
  for mMarker in AInput.Markers do
  begin
    if mExplicitBack and IsProviderValue(mMarker.Key, mMarker.Name) then
    begin
      AddName(Result.MarkerDeletes, mMarker.StoreName);
    end
    else
    begin
      // Zurück, soweit es noch so steht, wie dpcc es schrieb.
      Restore(Result, AInput, mMarker);
    end;
  end;
  if mExplicitBack then
  begin
    mBack := TDpccIdeCheck.cDelphiLspId;
    if mHasProviderMarker and mProviderMarker.OriginalExists and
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
  if Result.ProviderChanged then
  begin
    Result.Notice := Format(Txt(TIdeCheckText.NoticeSwitchedToIde),
      [ProviderName(TDpccIdeCheck.ProviderOf(Result.ProviderAfter), Result.ProviderAfter)]);
  end
  else if (ATrigger = TDpccIdeContextTrigger.Start) and mHasProviderMarker and
    SameText(mProviderMarker.Written, TDpccIdeCheck.cDpccId) and AInput.Dpcc.Works then
  begin
    // dpcc hatte den Anbieter gesetzt; beim Start ist er es nicht mehr.
    Result.Notice := Txt(TIdeCheckText.NoticeProviderLost);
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
  // Altbestand Server: Jeder Plan erledigt die Überführung (beim Start hat PlanFor sie berücksichtigt).
  Result.LegacyServerDone := AInput.Dpcc.LegacyServerPending;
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
    // Mit den ergänzten Merkern planen wie sonst: Ein Ziel, das schon passt, bleibt stehen, und was die Betriebsart
    // nicht braucht, geht zurück.
    mInput := AInput;
    mInput.Markers := AInput.Markers + mLegacy;
    Result := PlanFor(mInput, ATrigger, AModeBefore);
    Result.LegacyServerDone := AInput.Dpcc.LegacyServerPending;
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
  if not TDpccOperatingModes.Works(AMode) or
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
  for mName in APlan.SetNames do
  begin
    AddName(mNames, mName);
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
  // Plugin bzw. Server mit OK: Der Hinweis des Plans ist schon genau diese Zeile.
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
  mKeepsLsp, mWorks: Boolean;
  mPending, mModeName: string;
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
    mWorks := AInput.Dpcc.Works;
    // Delphi 12, Wechsel steht aus: Die gewählte Betriebsart gilt noch nicht; die Zeile sagt, was bis zum Neustart
    // gilt, statt die gewählte als wirksam zu beschreiben.
    mPending := TDpccModeState.SwitchHint(AInput.Dpcc.OperatingMode, AEffective, AInput.BaseKey);
    if mPending <> '' then
    begin
      mLines.Add(mPending);
    end
    else
    begin
      // Plugin und Server sind für die IDE dasselbe; die Zeile nennt die gewählte der beiden.
      mModeName := TDpccModeState.ModeName(AInput.Dpcc.OperatingMode);
      if not mWorks then
      begin
        mLines.Add(Format(Txt(TIdeCheckText.StatusModeIde), [ProviderName(mProvider, Trim(AInput.ProviderId))]));
      end
      else if not mKeepsLsp then
      begin
        mLines.Add(Format(Txt(TIdeCheckText.StatusModeDpcc), [mModeName, Trim(AInput.ProviderId)]));
      end
      else if Trim(AInput.ProviderId) = '' then
      begin
        // Delphi 12: DelphiLSP als Anbieter ist in den Betriebsarten Plugin und Server so vorgesehen.
        mLines.Add(Format(Txt(TIdeCheckText.StatusModePluginLsp), [mModeName,
          Txt(TIdeCheckText.ProviderNameUnknown)]));
      end
      else
      begin
        mLines.Add(Format(Txt(TIdeCheckText.StatusModePluginLsp), [mModeName, Trim(AInput.ProviderId)]));
      end;
    end;
    // Betriebsart und Anbieter der laufenden IDE passen nicht zusammen: Der Wechsel wirkt erst nach dem Neustart.
    // Delphi 12, Plugin oder Server: Nur ein anderer laufender Anbieter als DelphiLSP wartet auf den Neustart.
    if mKeepsLsp and mWorks then
    begin
      if not (mRunning in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
      begin
        mLines.Add(Format(Txt(TIdeCheckText.StatusPendingIde),
          [ProviderName(TDpccIdeCheck.ProviderOf(TDpccIdeCheck.cDelphiLspId), TDpccIdeCheck.cDelphiLspId)]));
      end;
    end
    else if mWorks and (mRunning <> TDpccIdeProvider.Dpcc) then
    begin
      mLines.Add(Txt(TIdeCheckText.StatusPendingDpcc));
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
  if LegacyServerDone then
  begin
    AInput.Dpcc.LegacyServerPending := False;
  end;
end;

end.
