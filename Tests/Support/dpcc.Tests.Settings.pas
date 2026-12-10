unit dpcc.Tests.Settings;

// Test-Hilfen für die Einstellungen des Plugins, früher im Produkt (dpcc.Core.Settings.Plugin und
// dpcc.Core.Settings.CompletionView), aber nur von Tests benutzt:
// - TDpccMemorySettingsStore: Einstellungen im Arbeitsspeicher statt in der Registry.
// - TDpccPluginSettings.StoredNames (Helfer): Namen, die Save schreibt.
// - TDpccCompletionView.SettingNames: Namen der Einstellungen auf der Seite „dpcc“.

interface

uses
  System.Generics.Collections,
  dpcc.Core.Settings.Plugin;

type
  /// <summary>Einstellungen im Arbeitsspeicher (Tests); Namen ohne Groß-/Kleinschreibung wie in der Registry.
  /// </summary>
  IDpccMemorySettingsStore = interface(IDpccSettingsStore)
    ['{8E1F4C62-3A7D-4B95-9C20-5D6E7F8A1B34}']
    function HasInteger(const AName: string): Boolean;
    /// <summary>Alle Namen in der Reihenfolge des ersten Schreibens.</summary>
    function Names: TArray<string>;
    /// <summary>Wert als Text (Zahl bzw. String) für Vergleiche; '' ohne.</summary>
    function Text(const AName: string): string;
  end;

  TDpccMemorySettingsStore = class(TInterfacedObject, IDpccSettingsStore, IDpccMemorySettingsStore)
  private
    FIntegers: TDictionary<string, Integer>;
    FStrings: TDictionary<string, string>;
    FNames: TList<string>;
    procedure Remember(const AName: string);
  public
    constructor Create;
    destructor Destroy; override;
    function ReadInteger(const AName: string; ADefault: Integer): Integer;
    procedure WriteInteger(const AName: string; AValue: Integer);
    function ReadString(const AName, ADefault: string): string;
    procedure WriteString(const AName, AValue: string);
    function HasInteger(const AName: string): Boolean;
    function Names: TArray<string>;
    function Text(const AName: string): string;
    /// <summary>Speicher mit den Werten, die ASettings.Save schreibt.</summary>
    class function FromSettings(const ASettings: TDpccPluginSettings): IDpccMemorySettingsStore; static;
  end;

  /// <summary>Namen, die TDpccPluginSettings.Save schreibt (über TDpccMemorySettingsStore).</summary>
  TDpccPluginSettingsNames = record helper for TDpccPluginSettings
    /// <summary>Namen, die Save schreibt, in der Reihenfolge des Schreibens.</summary>
    class function StoredNames: TArray<string>; static;
  end;

  TDpccCompletionView = class
  public
    /// <summary>Namen der Einstellungen auf der Seite in der Reihenfolge von cPageItems (mit Hauptschalter).
    /// </summary>
    class function SettingNames: TArray<string>; static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Settings.CompletionView;

{ TDpccPluginSettingsNames }

class function TDpccPluginSettingsNames.StoredNames: TArray<string>;
var
  mSettings: TDpccPluginSettings;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Result := TDpccMemorySettingsStore.FromSettings(mSettings).Names;
end;

{ TDpccMemorySettingsStore }

constructor TDpccMemorySettingsStore.Create;
begin
  inherited Create;
  FIntegers := TDictionary<string, Integer>.Create;
  FStrings := TDictionary<string, string>.Create;
  FNames := TList<string>.Create;
end;

destructor TDpccMemorySettingsStore.Destroy;
begin
  FNames.Free;
  FStrings.Free;
  FIntegers.Free;
  inherited Destroy;
end;

procedure TDpccMemorySettingsStore.Remember(const AName: string);
begin
  if FNames.IndexOf(AName) < 0 then
  begin
    FNames.Add(AName);
  end;
end;

function TDpccMemorySettingsStore.ReadInteger(const AName: string; ADefault: Integer): Integer;
begin
  if not FIntegers.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := ADefault;
  end;
end;

procedure TDpccMemorySettingsStore.WriteInteger(const AName: string; AValue: Integer);
begin
  FIntegers.AddOrSetValue(LowerCase(AName), AValue);
  Remember(AName);
end;

function TDpccMemorySettingsStore.ReadString(const AName, ADefault: string): string;
begin
  if not FStrings.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := ADefault;
  end;
end;

procedure TDpccMemorySettingsStore.WriteString(const AName, AValue: string);
begin
  FStrings.AddOrSetValue(LowerCase(AName), AValue);
  Remember(AName);
end;

function TDpccMemorySettingsStore.HasInteger(const AName: string): Boolean;
begin
  Result := FIntegers.ContainsKey(LowerCase(AName));
end;

function TDpccMemorySettingsStore.Names: TArray<string>;
begin
  Result := FNames.ToArray;
end;

function TDpccMemorySettingsStore.Text(const AName: string): string;
var
  mValue: Integer;
begin
  if FIntegers.TryGetValue(LowerCase(AName), mValue) then
  begin
    Result := IntToStr(mValue);
  end
  else if not FStrings.TryGetValue(LowerCase(AName), Result) then
  begin
    Result := '';
  end;
end;

class function TDpccMemorySettingsStore.FromSettings(const ASettings: TDpccPluginSettings): IDpccMemorySettingsStore;
var
  mSettings: TDpccPluginSettings;
begin
  Result := TDpccMemorySettingsStore.Create;
  mSettings := ASettings;
  mSettings.Save(Result);
end;

{ TDpccCompletionView }

class function TDpccCompletionView.SettingNames: TArray<string>;
var
  mItem: TDpccPageItem;
begin
  Result := nil;
  for mItem in cPageItems do
  begin
    if mItem.Kind = pkSetting then
    begin
      Result := Result + [mItem.Name];
    end;
  end;
end;

end.
