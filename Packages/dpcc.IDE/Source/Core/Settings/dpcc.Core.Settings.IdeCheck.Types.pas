unit dpcc.Core.Settings.IdeCheck.Types;

// Datentypen der IDE-Prüfung (dpcc.Core.Settings.IdeCheck): Aufzählungen, gelesene Werte, Merker, dpcc-Stand,
// Eingabe, Befunde und Ergebnis, Ziele, Schreibaktionen und Rückwege, dazu kleine Grundbausteine (Schalterwerte,
// Namenslisten ohne Doppel, Anbietername, Ziel anlegen), die Prüfung und Plan gemeinsam nutzen. Eigene Unit, damit
// dpcc.Core.Settings.IdeCheck.Context diese Typen im interface benutzen kann, ohne dpcc.Core.Settings.IdeCheck dort
// einzubinden; dpcc.Core.Settings.IdeCheck führt sie als Aliasse weiter. „Siehe Kopf der Unit“ meint hier den Kopf
// von dpcc.Core.Settings.IdeCheck.

interface

uses
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.IdeCheck.Texts;

{$SCOPEDENUMS ON}

type
  /// <summary>Gewählter Code-Insight-Anbieter für Delphi-Dateien.</summary>
  TDpccIdeProvider = (Unknown, DelphiLsp, Dpcc, Other);

  /// <summary>Ergebnis einer Prüfregel: passt, weicht ab oder nur ein Hinweis.</summary>
  TDpccIdeSeverity = (Ok, Deviation, Hint);

  /// <summary>Betriebsart: IDE = ein anderer Anbieter, dpcc aus; Dpcc = dpcc arbeitet (Betriebsart Plugin oder
  /// Server; unter Delphi 13 als Anbieter, unter Delphi 12 neben DelphiLSP).</summary>
  TDpccIdeMode = (Ide, Dpcc);

  /// <summary>Anlass: Start von Delphi (auch Abgleich nach OK ohne Wechsel des Hauptschalters), Betriebsart mit OK
  /// gewählt: Plugin (MasterOn), Aus (MasterOff) oder Server (ServerOn; für die IDE wie MasterOn, nur die
  /// Betriebsart danach ist Server).</summary>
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
    /// <summary>dpcc an (früher Hauptschalter): mit Mode = Server die Betriebsart Server, sonst Plugin.</summary>
    Enabled: Boolean;
    /// <summary>Gespeicherte Betriebsart: Server gilt auch ohne Enabled; Plugin und Aus entscheidet Enabled.
    /// </summary>
    Mode: TDpccOperatingMode;
    HoverTooltip: Boolean;
    DebugHoverValues: Boolean;
    AutoMinChars: Integer;
    /// <summary>Altbestand (Schritt 3b): Die einmalige Überführung für Help Insight und ToolTip Watches steht für
    /// diese Version (und dieses Profil) noch aus. Dann gilt in den Betriebsarten Plugin und Server für einen der
    /// beiden Werte, der ohne Merker auf False steht, die Vorgabe der IDE (True) als Wert davor (siehe Kopf der Unit).
    /// Aus den Einstellungen: nicht TooltipMarkersAdopted; ohne Version (Tests) nie.</summary>
    LegacyTooltipPending: Boolean;
    /// <summary>Altbestand Server (siehe Kopf der Unit): Die einmalige Überführung einer Betriebsart Server aus der
    /// Zeit der Umleitung steht für diese Version (und dieses Profil) noch aus. Aus den Einstellungen: nicht
    /// ServerProcessAdopted; ohne Version (Tests) nie.</summary>
    LegacyServerPending: Boolean;
    class function From(const ASettings: TDpccPluginSettings): TDpccIdeDpccState; static;
    /// <summary>Geltende Betriebsart: Server, wenn so gespeichert; sonst Enabled = Plugin, sonst Aus.</summary>
    function OperatingMode: TDpccOperatingMode;
    /// <summary>dpcc arbeitet (Betriebsart Plugin oder Server).</summary>
    function Works: Boolean;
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

/// <summary>"True" bzw. "False", wie die IDE einen Schalter schreibt.</summary>
function SwitchText(AEnabled: Boolean): string;
/// <summary>Schalter aus einem Wert: "True"/"False" wie die IDE sie schreibt, REG_DWORD ungleich 0; sonst ADefault.
/// </summary>
function FlagOf(const AValue: TDpccIdeRegValue; ADefault: Boolean): Boolean;
/// <summary>An AList anhängen, ohne Doppel.</summary>
procedure AddName(var AList: TArray<string>; const AName: string);
/// <summary>Anzeigename eines Anbieters: DelphiLSP, dpcc, sonst die Kennung AId; ohne ermittelten Anbieter
/// „nicht ermittelt“ (aktuelle Sprache).</summary>
function ProviderName(AProvider: TDpccIdeProvider; const AId: string): string;
/// <summary>Ziel mit Anzeigename und Grund in der aktuellen Sprache.</summary>
function NewTarget(const AKey, AName, AValue: string; AKind: TDpccIdeValueKind; ACaption,
  AReason: TIdeCheckText): TDpccIdeTarget;

implementation

uses
  System.SysUtils,
  System.Classes;

function SwitchText(AEnabled: Boolean): string;
begin
  Result := 'False';
  if AEnabled then
  begin
    Result := 'True';
  end;
end;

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
  Result.LegacyServerPending := (ASettings.IdeVersion <> '') and not ASettings.ServerProcessAdopted;
end;

function TDpccIdeDpccState.OperatingMode: TDpccOperatingMode;
begin
  if Mode = TDpccOperatingMode.Server then
  begin
    Result := TDpccOperatingMode.Server;
  end
  else if Enabled then
  begin
    Result := TDpccOperatingMode.Plugin;
  end
  else
  begin
    Result := TDpccOperatingMode.Off;
  end;
end;

function TDpccIdeDpccState.Works: Boolean;
begin
  Result := TDpccOperatingModes.Works(OperatingMode);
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

end.
