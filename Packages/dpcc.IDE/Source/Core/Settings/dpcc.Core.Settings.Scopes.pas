unit dpcc.Core.Settings.Scopes;

// Wo die Plugin-Einstellungen liegen (#227): fast alle in der Registry (HKCU\Software\dpcc\IdePlugin), vier in
// %APPDATA%\dpcc\settings.json, weil der Server sie aus derselben Datei liest:
// - index.extraSourceFolders (L2, Text mit ";"): Option der Seite „dpcc“, gelesen und geschrieben;
// - completion.keywords (CI-OPT, true/false): „Reservierte Wörter in der Liste zeigen“, gelesen und geschrieben;
// - completion.autoUses (S1, true/false): „Unit automatisch in uses eintragen“, gelesen und geschrieben; lag bis dahin
//   als DWORD AutoUses in der Registry. TakeOverLegacy überträgt einen solchen Wert einmal in die Datei, damit
//   dpcc.LspServer.exe ihn sieht, ohne dass der Nutzer die Seite öffnet;
// - completion.exclude (T6, Text mit ";"): Ausschlussliste der Seite „dpcc“, gelesen und geschrieben; der Server
//   filtert damit seine Liste (in der Datei auch als Liste erlaubt);
// - completion.chainProposals (K7, true/false): „Ketten zum erwarteten Typ vorschlagen“, gelesen und geschrieben;
//   der Server bringt damit auf Stufe 2 der Liste die Kettenvorschläge;
// - hints.xmlDocMaxLines: nur gelesen; über settings.json einstellbar, dpcc schreibt den Wert nicht.
// Nicht umgeleitet, weil keine Option der Seite: completion.fieldNameRoutines (Liste von Objekten; das Plugin liest
// sie selbst über dpcc.Core.Settings.FieldNameRoutines) und completion.schemaFiles (liest nur der Server).
// TDpccRoutedSettingsStore leitet diese Namen in den Text von settings.json um, alle übrigen in die Registry. Steht
// ein umgeleiteter Wert noch nicht in der Datei, gilt ein alter Registry-Wert (aus der Zeit vor der Umleitung), sonst
// die Vorgabe. Eine kaputte Datei wird nicht angefasst; ein geschriebener Wert geht dann für diese Sitzung in die
// Registry.
// Seit OPT2 leitet dpcc nichts weiter um: Schnellbefehle, Code-Metriken, Kompilieren nach dem Speichern, Architektur,
// Abfragen, Prüfregeln, Hotspots, Verwendungen, Navigation, betroffene Tests, Tracker, Versionsverwaltung und
// experimental.enabled schreibt das Plugin nicht mehr in settings.json. Werte, die dort schon stehen, bleiben liegen;
// der Server kennt die Schlüssel weiter (keine Meldung) und nimmt ohne sie seine eigenen Vorgaben, die den früheren
// des Plugins gleichen. Die einmalige Übernahme alter Registry-Werte in die Datei (Migrate) entfällt: Das Lesen fällt
// ohnehin auf die Registry zurück. Ausnahme seit S1: AutoUses (TakeOverLegacy), weil dpcc.LspServer.exe die Registry
// nicht liest.

interface

uses
  System.SysUtils,
  dpcc.Core.Settings.Plugin;

type
  TDpccRoutedSetting = record
    /// <summary>Name in TDpccPluginSettings.Load/Save, z. B. "XmlDocMaxLines".</summary>
    Name: string;
    /// <summary>Pfad in settings.json, z. B. "hints.xmlDocMaxLines".</summary>
    Path: string;
    /// <summary>Wahrheitswert (true/false); sonst ganze Zahl.</summary>
    Flag: Boolean;
    /// <summary>Zeichenkette (ReadString/WriteString), z. B. "IndexExtraSourceFolders".</summary>
    Text: Boolean;
    /// <summary>Nur gelesen: dpcc schreibt den Wert nie (hints.xmlDocMaxLines).</summary>
    ReadOnly: Boolean;
    /// <summary>Erst nachträglich umgeleitet (AutoUses, S1): Ein Registry-Wert von vorher geht einmal in die Datei
    /// (TDpccRoutedSettingsStore.TakeOverLegacy).</summary>
    Legacy: Boolean;
  end;

  TDpccSettingsScopes = class
  public
    /// <summary>Plugin-Einstellungen, die in settings.json liegen.</summary>
    class function Routed: TArray<TDpccRoutedSetting>; static;
    class function TryRouted(const AName: string; out ASetting: TDpccRoutedSetting): Boolean; static;
  end;

  /// <summary>Speicher für TDpccPluginSettings: umgeleitete Namen in den Text von settings.json, alle übrigen
  /// in AInner (Registry). Text ist danach der neue Inhalt der Datei.</summary>
  TDpccRoutedSettingsStore = class(TInterfacedObject, IDpccSettingsStore)
  private
    FInner: IDpccSettingsStore;
    FText: string;
    function JsonValue(const APath: string): string;
    function Writable: Boolean;
  public
    constructor Create(const AInner: IDpccSettingsStore; const AGlobalText: string);
    function ReadInteger(const AName: string; ADefault: Integer): Integer;
    procedure WriteInteger(const AName: string; AValue: Integer);
    function ReadString(const AName, ADefault: string): string;
    procedure WriteString(const AName, AValue: string);
    /// <summary>Für jeden Wert mit Legacy, der noch nicht im Text steht, aber in AInner (Registry): einmal in den
    /// Text übernehmen (Zahl bzw. Wahrheitswert). Eine kaputte Datei bleibt unangetastet. True, wenn sich der Text
    /// geändert hat.</summary>
    function TakeOverLegacy: Boolean;
    property Text: string read FText;
  end;

  /// <summary>Die globale Datei settings.json (wie im Server) und die übrigen Dateien des Plugins im selben Ordner.
  /// </summary>
  TDpccSettingsFiles = class
  public const
    cGlobalFolder = 'dpcc';
    cGlobalName = 'settings.json';
    /// <summary>Verlauf der lernenden Gewichtung (#418, dpcc.IDE.Completion.History).</summary>
    cUsageName = 'usage.json';
    /// <summary>Angeheftete Favoriten (#458, dpcc.IDE.Completion.Favorites).</summary>
    cFavoritesName = 'favorites.json';
  public
    /// <summary>Globale Datei unter AAppData (%APPDATA%); '' ohne AAppData.</summary>
    class function GlobalFile(const AAppData: string): string; static;
    /// <summary>Datei AName im Ordner von dpcc unter AAppData (%APPDATA%\dpcc\AName), nach derselben Regel wie
    /// GlobalFile; '' ohne AAppData oder ohne AName.</summary>
    class function DataFile(const AAppData, AName: string): string; static;
  end;

implementation

uses
  System.IOUtils,
  System.JSON,
  dpcc.Core.Settings.JsonText;

function Setting(const AName, APath: string; AFlag: Boolean): TDpccRoutedSetting;
begin
  Result := Default(TDpccRoutedSetting);
  Result.Name := AName;
  Result.Path := APath;
  Result.Flag := AFlag;
end;

function TextSetting(const AName, APath: string): TDpccRoutedSetting;
begin
  Result := Setting(AName, APath, False);
  Result.Text := True;
end;

function ReadOnlySetting(const AName, APath: string; AFlag: Boolean): TDpccRoutedSetting;
begin
  Result := Setting(AName, APath, AFlag);
  Result.ReadOnly := True;
end;

function LegacySetting(const AName, APath: string; AFlag: Boolean): TDpccRoutedSetting;
begin
  Result := Setting(AName, APath, AFlag);
  Result.Legacy := True;
end;

{ TDpccSettingsScopes }

class function TDpccSettingsScopes.Routed: TArray<TDpccRoutedSetting>;
begin
  Result := [
    // Zeilen des XMLDoc-Texts im Tooltip: fest 0 (alle), über settings.json einstellbar; Server und Plugin lesen
    // denselben Wert.
    ReadOnlySetting('XmlDocMaxLines', 'hints.xmlDocMaxLines', False),
    // L2: zusätzliche Quellordner (Text mit ";"); der Server liest denselben Wert.
    TextSetting('IndexExtraSourceFolders', 'index.extraSourceFolders'),
    // CI-OPT: „Reservierte Wörter in der Liste zeigen“ (true/false); der Server filtert damit seine Liste (ListCase)
    // und liest die Datei neu, sobald sie sich ändert.
    Setting(TDpccPluginSettings.cKeywordsName, 'completion.keywords', True),
    // S1: „Unit automatisch in uses eintragen“ (true/false); im Server-Betrieb fehlen ohne ihn die Einträge aus nicht
    // eingebundenen Units. Bis dahin DWORD AutoUses in der Registry (Legacy).
    LegacySetting('AutoUses', 'completion.autoUses', True),
    // T6: Ausschlussliste (Text mit ";"); der Server übersetzt die Muster beim Lesen der Datei.
    TextSetting(TDpccPluginSettings.cCompletionExcludeName, 'completion.exclude'),
    // K7: Kettenvorschläge zum erwarteten Typ auf Stufe 2 der Liste (true/false); der Server sucht sie.
    Setting(TDpccPluginSettings.cChainProposalsName, 'completion.chainProposals', True)];
end;

class function TDpccSettingsScopes.TryRouted(const AName: string; out ASetting: TDpccRoutedSetting): Boolean;
var
  mItem: TDpccRoutedSetting;
begin
  for mItem in Routed do
  begin
    if SameText(mItem.Name, AName) then
    begin
      ASetting := mItem;
      Exit(True);
    end;
  end;
  ASetting := Default(TDpccRoutedSetting);
  Result := False;
end;

/// <summary>Text eines JSON-Strings, sonst ADefault.</summary>
function StringValue(const AJson, ADefault: string): string;
var
  mValue: TJSONValue;
begin
  Result := ADefault;
  mValue := TJSONObject.ParseJSONValue(AJson);
  try
    if mValue is TJSONString then
    begin
      Result := TJSONString(mValue).Value;
    end;
  finally
    mValue.Free;
  end;
end;

{ TDpccRoutedSettingsStore }

constructor TDpccRoutedSettingsStore.Create(const AInner: IDpccSettingsStore; const AGlobalText: string);
begin
  inherited Create;
  FInner := AInner;
  FText := AGlobalText;
end;

function TDpccRoutedSettingsStore.JsonValue(const APath: string): string;
var
  mRoot: TJSONObject;
begin
  Result := '';
  mRoot := TDpccJsonText.Parse(FText);
  try
    if mRoot <> nil then
    begin
      Result := TDpccJsonText.ValueAt(mRoot, APath);
    end;
  finally
    mRoot.Free;
  end;
end;

function TDpccRoutedSettingsStore.Writable: Boolean;
var
  mRoot: TJSONObject;
begin
  // Eine kaputte Datei wird nicht angefasst; die Werte bleiben dann für diese Sitzung.
  if Trim(FText) = '' then
  begin
    Exit(True);
  end;
  mRoot := TDpccJsonText.Parse(FText);
  Result := mRoot <> nil;
  mRoot.Free;
end;

function TDpccRoutedSettingsStore.ReadInteger(const AName: string; ADefault: Integer): Integer;
var
  mRouted: TDpccRoutedSetting;
  mValue: string;
begin
  if not TDpccSettingsScopes.TryRouted(AName, mRouted) then
  begin
    Exit(FInner.ReadInteger(AName, ADefault));
  end;
  mValue := JsonValue(mRouted.Path);
  if mValue = 'true' then
  begin
    Result := 1;
  end
  else if mValue = 'false' then
  begin
    Result := 0;
  end
  else if mValue <> '' then
  begin
    Result := StrToIntDef(mValue, ADefault);
  end
  else
  begin
    // Noch nicht in settings.json: alter Wert aus der Registry, sonst die Vorgabe.
    Result := FInner.ReadInteger(AName, ADefault);
  end;
end;

procedure TDpccRoutedSettingsStore.WriteInteger(const AName: string; AValue: Integer);
var
  mRouted: TDpccRoutedSetting;
  mJson: string;
begin
  if not TDpccSettingsScopes.TryRouted(AName, mRouted) then
  begin
    FInner.WriteInteger(AName, AValue);
    Exit;
  end;
  // Nur gelesen: weder in die Datei noch in die Registry.
  if mRouted.ReadOnly then
  begin
    Exit;
  end;
  if not Writable then
  begin
    FInner.WriteInteger(AName, AValue);
    Exit;
  end;
  if not mRouted.Flag then
  begin
    mJson := IntToStr(AValue);
  end
  else if AValue <> 0 then
  begin
    mJson := 'true';
  end
  else
  begin
    mJson := 'false';
  end;
  if JsonValue(mRouted.Path) <> mJson then
  begin
    FText := TDpccJsonText.SetValue(FText, mRouted.Path, mJson);
  end;
end;

function TDpccRoutedSettingsStore.ReadString(const AName, ADefault: string): string;
var
  mRouted: TDpccRoutedSetting;
  mJson: string;
begin
  if not TDpccSettingsScopes.TryRouted(AName, mRouted) or not mRouted.Text then
  begin
    Exit(FInner.ReadString(AName, ADefault));
  end;
  mJson := JsonValue(mRouted.Path);
  if mJson = '' then
  begin
    // Noch nicht in settings.json: alter Wert aus der Registry, sonst die Vorgabe.
    Result := FInner.ReadString(AName, ADefault);
  end
  else
  begin
    Result := StringValue(mJson, ADefault);
  end;
end;

procedure TDpccRoutedSettingsStore.WriteString(const AName, AValue: string);
var
  mRouted: TDpccRoutedSetting;
  mJson: string;
begin
  if not TDpccSettingsScopes.TryRouted(AName, mRouted) or not mRouted.Text then
  begin
    FInner.WriteString(AName, AValue);
    Exit;
  end;
  // Nur gelesen: weder in die Datei noch in die Registry.
  if mRouted.ReadOnly then
  begin
    Exit;
  end;
  if not Writable then
  begin
    FInner.WriteString(AName, AValue);
    Exit;
  end;
  mJson := TDpccJsonText.Quote(AValue);
  if JsonValue(mRouted.Path) <> mJson then
  begin
    FText := TDpccJsonText.SetValue(FText, mRouted.Path, mJson);
  end;
end;

function TDpccRoutedSettingsStore.TakeOverLegacy: Boolean;
const
  cMissing = Low(Integer);
var
  mRouted: TDpccRoutedSetting;
  mBefore: string;
  mValue: Integer;
begin
  mBefore := FText;
  if Writable then
  begin
    for mRouted in TDpccSettingsScopes.Routed do
    begin
      if not mRouted.Legacy or mRouted.ReadOnly or mRouted.Text or (JsonValue(mRouted.Path) <> '') then
      begin
        Continue;
      end;
      mValue := FInner.ReadInteger(mRouted.Name, cMissing);
      if mValue <> cMissing then
      begin
        WriteInteger(mRouted.Name, mValue);
      end;
    end;
  end;
  Result := FText <> mBefore;
end;

{ TDpccSettingsFiles }

class function TDpccSettingsFiles.GlobalFile(const AAppData: string): string;
begin
  Result := DataFile(AAppData, cGlobalName);
end;

class function TDpccSettingsFiles.DataFile(const AAppData, AName: string): string;
begin
  Result := '';
  if (AAppData <> '') and (AName <> '') then
  begin
    Result := TPath.Combine(TPath.Combine(AAppData, cGlobalFolder), AName);
  end;
end;

end.
