unit dpcc.IDE.Foundation.Settings;

// Einstellungen des Plugins in der Registry (HKCU\Software\dpcc\IdePlugin, #227) und der aktuelle Stand für alle
// Teile des Plugins. Gelesen wird einmal beim ersten Zugriff, geschrieben über Update (Optionsseite, gezogene Breite
// der Liste).
// Ort der Einstellungen: index.extraSourceFolders (geschrieben) und hints.xmlDocMaxLines (nur gelesen) liegen in
// %APPDATA%\dpcc\settings.json (TDpccRoutedSettingsStore); der Server liest die Datei selbst und beobachtet sie.
// Seit S1 liegt dort auch completion.autoUses; einen DWORD AutoUses von vorher überträgt EnsureLoaded beim ersten
// Laden einmal in die Datei (TakeOverLegacy), solange sie lesbar ist und den Schlüssel noch nicht hat.
// Fest verdrahtet (OPT1): Die Optionen, die es auf der Seite nicht mehr gibt, lesen ihre Stellen aus
// TDpccFixedSettings (dpcc.Core.Settings.CompletionView); alte Registry-Werte dazu bleiben liegen.
// Seit OPT2 gibt es keine Schnellschalter-Sitzungswerte, Modul-Schalter, experimentellen Schalter, Umbenennungen,
// Abfrage-Übernahme und keinen Einstellungsverlauf (settings-history.json) mehr: Current ist genau der gespeicherte
// Stand, und Update schreibt nur noch die Werte der Seite (TDpccPluginSettings.StoredNames). Eine vorhandene
// settings-history.json und alte Registry-Werte bleiben liegen und werden nicht gelesen.
// Seit LOG1 gehört der DWORD Diagnose („Ablauf protokollieren (Log)“) zu den Werten der Seite. Weil der Support ihn
// auch von Hand setzt, liest RefreshDiagnose ihn vor dem Laden der Seite neu, und Update übernimmt den Stand der
// Registry, wenn der Aufrufer den Wert nicht geändert hat.
// Seit Stufe 2 von dpcc.LspServer.exe gilt die Betriebsart (Aus, Plugin, Server) je Delphi-Version
// ("OperatingMode 23.0" bzw. "OperatingMode 37.0", Version nach CompilerVersion, IdeVersion). Fehlt der Wert einer
// Version, überführt EnsureLoaded den früheren gemeinsamen DWORD Enabled (0 → Aus, sonst Plugin, ohne ihn Plugin) und
// schreibt das Ergebnis sofort unter dem Namen der Version; Enabled schreibt dpcc nicht mehr. Mit eigenem Registry-Profil
// (bds -r) gilt der Wert je Profil und Version ("OperatingMode dpccSwitchTest 23.0", IdeScope); das Standardprofil BDS
// behält die bisherigen Namen.
// Seit CI-OPT speichert SaveAdoption beim Start die einmal aus der IDE übernommenen Startwerte (OpenAfterDot,
// completion.keywords) und die Merker „IdeAdopted …“; die übrigen Werte schreibt weiter nur Update.
// Delphi 12 (Entscheidung vom 03.12.2026): PluginBesideLsp sagt den übrigen Teilen, dass dpcc neben DelphiLSP arbeitet
// (der Code-Insight-Manager der IDE bleibt DelphiLSP, TDpccIdeCheck.PluginKeepsLsp) und seine Auslöser für „.“, „(“
// und „,“ selbst erkennen muss.
// Server nach Art des Plugins (Entscheidung vom 04.12.2026): dpcc arbeitet in den Betriebsarten Plugin UND Server
// gleich (eigene Fenster, Auslöser, Tasten, Tooltip); in Server startet das Plugin dpcc.LspServer.exe selbst, in
// Plugin läuft der Sprachserver in der IDE. EffectiveEnabled ist die eine Abfrage „dpcc arbeitet in dieser Sitzung“
// (TDpccOperatingModes.Works), und PluginBesideLsp gilt für beide.
// Wirksame Betriebsart (Auftrag MS, Schritt 2, Entscheidung vom 03.12.2026): Unter Delphi 12 gilt ein Wechsel der
// Betriebsart erst nach dem Neustart. Current.Mode ist die gewählte (gespeicherte) Betriebsart: für das Speichern, die
// Anzeige der Wahl auf der Seite und den Registry-Plan für den nächsten Start. Alles, was die laufende Sitzung tut
// (Sprachserver von dpcc, eigene Fenster, Auslöser, Verbergen der IDE-Tooltips), fragt EffectiveMode bzw.
// EffectiveEnabled: unter Delphi 12 die Betriebsart, mit der die Sitzung begann (StartMode), unter Delphi 13 wie
// bisher die gewählte (Regel in TDpccModeState.EffectiveMode). Die Startbetriebsart steht nach dem Abgleich beim Start
// fest (FixStartMode, nach TDpccIdeInsightSwitch.ApplyAtStart, also nach Überführung, Vorgabe und Plan) und gilt je
// IDE-Prozess: Unter Delphi 12 merkt ein benanntes Speicherobjekt des Prozesses sie, damit sie auch gilt, wenn das
// Package in der laufenden IDE entladen und neu geladen wird (Neubau); es endet mit dem Prozess. Release verwirft sie
// nicht.

interface

uses
  System.SysUtils,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.Plugin;

type
  TDpccIdeSettings = class
  private class var
    FOnChanged: TProc;
  private
    class procedure EnsureLoaded; static;
  public
    /// <summary>Gespeicherte Werte (Registry, settings.json); Grundlage für alle Teile des Plugins, die Optionsseite
    /// und Update.</summary>
    class function Current: TDpccPluginSettings; static;
    /// <summary>Übernimmt und speichert ASettings: die Werte der Seite in die Registry, index.extraSourceFolders
    /// nach settings.json.</summary>
    class procedure Update(const ASettings: TDpccPluginSettings); static;
    /// <summary>Beim Start (CI-OPT): übernimmt ASettings als aktuellen Stand und speichert nur die aus der IDE
    /// übernommenen Startwerte samt Merkern „IdeAdopted …“ (TDpccPluginSettings.SaveAdoption; completion.keywords
    /// nach settings.json). Löst OnChanged nicht aus.</summary>
    class procedure SaveAdoption(const ASettings: TDpccPluginSettings); static;
    /// <summary>„Ablauf protokollieren“ (LOG1, DWORD Diagnose) neu aus der Registry in den aktuellen Stand: Der Support
    /// setzt den Wert auch von Hand, während die IDE läuft. Vor dem Laden der Optionsseite; ändert sonst nichts und
    /// löst OnChanged nicht aus.</summary>
    class procedure RefreshDiagnose; static;
    /// <summary>Beim Entladen: Stand verwerfen; der nächste Zugriff liest neu.</summary>
    class procedure Release; static;
    /// <summary>Version der IDE, deren Betriebsart gilt ("23.0" für Delphi 12, "37.0" für Delphi 13).</summary>
    class function IdeVersion: string; static;
    /// <summary>Geltungsbereich der Namen je Version (TDpccCodeInsightKeys.ScopeText): im Standardprofil IdeVersion,
    /// mit eigenem Registry-Profil (bds -r) Profil und Version, z. B. "dpccSwitchTest 23.0".</summary>
    class function IdeScope: string; static;
    /// <summary>Einmal True, wenn beim Laden für diese Version weder ein eigener Wert der Betriebsart noch das frühere
    /// Enabled stand (erster Start nach der Installation): Dann gilt die Vorgabe Server, ohne installierte
    /// dpcc.LspServer.exe die Vorgabe Plugin (in beiden Anbieter dpcc, unter Delphi 12 DelphiLSP).</summary>
    class function TakeFreshDefault: Boolean; static;
    /// <summary>Nach Update (Optionsseite, gezogene Breite): z. B. Hauptschalter und Tooltips abgleichen (#494).
    /// </summary>
    class property OnChanged: TProc read FOnChanged write FOnChanged;
    /// <summary>Delphi 12, Betriebsarten Plugin und Server: dpcc arbeitet, der Code-Insight-Manager der IDE bleibt aber
    /// DelphiLSP (TDpccIdeCheck.PluginKeepsLsp). Die IDE fragt dpcc dann bei „.“, „(“ und „,“ nicht; dpcc erkennt sie
    /// selbst.
    /// Unter Delphi 13 immer False. Nach der wirksamen Betriebsart (EffectiveEnabled).</summary>
    class function PluginBesideLsp: Boolean; static;
    /// <summary>Gilt in dieser IDE ein Wechsel der Betriebsart erst nach dem Neustart (Delphi 12,
    /// TDpccModeState.SwitchNeedsRestart)? Dann stellt OK im Optionsdialog in der laufenden Sitzung nichts um.
    /// </summary>
    class function SwitchNeedsRestart: Boolean; static;
    /// <summary>Betriebsart, mit der die Sitzung begann: vor FixStartMode die beim Laden gelesene (nach Überführung
    /// und Vorgabe), danach die nach dem Abgleich beim Start; nach einem Neuladen des Packages unter Delphi 12 die
    /// vom Start der IDE.</summary>
    class function StartMode: TDpccOperatingMode; static;
    /// <summary>Legt die Startbetriebsart der Sitzung fest: die jetzt gespeicherte, einmal je Sitzung, nach dem
    /// Abgleich beim Start (dpcc.IDE.Completion.Register, nach TDpccIdeInsightSwitch.ApplyAtStart). Hat der
    /// IDE-Prozess sie schon gemerkt (Package neu geladen, Delphi 12), bleibt es bei der gemerkten.</summary>
    class procedure FixStartMode; static;
    /// <summary>Wirksame Betriebsart der laufenden Sitzung (TDpccModeState.EffectiveMode): unter Delphi 12 StartMode,
    /// unter Delphi 13 die gewählte (Current.Mode). Danach richtet sich alles Laufzeitverhalten.</summary>
    class function EffectiveMode: TDpccOperatingMode; static;
    /// <summary>dpcc arbeitet in dieser Sitzung: Die wirksame Betriebsart ist Plugin oder Server
    /// (TDpccOperatingModes.Works; früher „Hauptschalter an“).</summary>
    class function EffectiveEnabled: Boolean; static;
    /// <summary>Gewählt ist eine andere Betriebsart als die wirksame (nur Delphi 12): gilt nach dem Neustart.
    /// </summary>
    class function SwitchPending: Boolean; static;
  end;

const
  cDpccRegistryKey = 'Software\dpcc\IdePlugin';

implementation

uses
  Winapi.Windows,
  System.IOUtils,
  System.Win.Registry,
  dpcc.Core.Files.TextFile,
  dpcc.Core.Settings.Scopes,
  dpcc.Core.Settings.ModeState,
  dpcc.Core.Settings.IdeCheck,
  dpcc.Core.Editor.CodeInsightKeys,
  dpcc.Core.Diagnostics.Guard,
  dpcc.IDE.Foundation.ModeReport,
  ToolsAPI;

type
  TRegistryStore = class(TInterfacedObject, IDpccSettingsStore)
  private
    FRegistry: TRegistry;
    FWritable: Boolean;
  public
    constructor Create(AWrite: Boolean);
    destructor Destroy; override;
    function ReadInteger(const AName: string; ADefault: Integer): Integer;
    procedure WriteInteger(const AName: string; AValue: Integer);
    function ReadString(const AName, ADefault: string): string;
    procedure WriteString(const AName, AValue: string);
  end;

{ TRegistryStore }

constructor TRegistryStore.Create(AWrite: Boolean);
begin
  inherited Create;
  if AWrite then
  begin
    FRegistry := TRegistry.Create(KEY_READ or KEY_WRITE);
  end
  else
  begin
    FRegistry := TRegistry.Create(KEY_READ);
  end;
  FRegistry.RootKey := HKEY_CURRENT_USER;
  if AWrite then
  begin
    FWritable := FRegistry.OpenKey(cDpccRegistryKey, True);
  end
  else
  begin
    FRegistry.OpenKeyReadOnly(cDpccRegistryKey);
  end;
end;

destructor TRegistryStore.Destroy;
begin
  FRegistry.Free;
  inherited Destroy;
end;

function TRegistryStore.ReadInteger(const AName: string; ADefault: Integer): Integer;
begin
  Result := ADefault;
  try
    if (FRegistry.CurrentKey <> 0) and FRegistry.ValueExists(AName) and
      (FRegistry.GetDataType(AName) = rdInteger) then
    begin
      Result := FRegistry.ReadInteger(AName);
    end;
  except
    on ERegistryException do
      Result := ADefault;
  end;
end;

procedure TRegistryStore.WriteInteger(const AName: string; AValue: Integer);
begin
  if not FWritable then
  begin
    Exit;
  end;
  try
    FRegistry.WriteInteger(AName, AValue);
  except
    // Ohne Schreibrecht bleiben die Werte für diese Sitzung bestehen.
    on ERegistryException do
      ;
  end;
end;

function TRegistryStore.ReadString(const AName, ADefault: string): string;
begin
  Result := ADefault;
  try
    if (FRegistry.CurrentKey <> 0) and FRegistry.ValueExists(AName) and
      (FRegistry.GetDataType(AName) in [rdString, rdExpandString]) then
    begin
      Result := FRegistry.ReadString(AName);
    end;
  except
    on ERegistryException do
      Result := ADefault;
  end;
end;

procedure TRegistryStore.WriteString(const AName, AValue: string);
begin
  if not FWritable then
  begin
    Exit;
  end;
  try
    FRegistry.WriteString(AName, AValue);
  except
    // Ohne Schreibrecht bleiben die Werte für diese Sitzung bestehen.
    on ERegistryException do
      ;
  end;
end;

type
  /// <summary>Zustand von TDpccIdeSettings.</summary>
  TSettingsState = record
    Settings: TDpccPluginSettings;
    Loaded: Boolean;
  end;

var
  GState: TSettingsState;
  /// <summary>Beim ersten Laden ohne jeden gespeicherten Wert der Betriebsart (TakeFreshDefault).</summary>
  GFreshDefault: Boolean;
  /// <summary>IdeScope, einmal ermittelt; '' = noch nicht.</summary>
  GScope: string;
  /// <summary>Betriebsart, mit der die Sitzung begann (StartMode); gilt erst mit GStartKnown. Übersteht Release.
  /// </summary>
  GStartMode: TDpccOperatingMode;
  GStartKnown: Boolean;
  /// <summary>FixStartMode lief (oder der IDE-Prozess hatte die Startbetriebsart schon gemerkt).</summary>
  GStartFixed: Boolean;

/// <summary>Name des Speicherobjekts, in dem dieser IDE-Prozess seine Startbetriebsart merkt (nur Delphi 12).
/// </summary>
function SessionMemoName: string;
begin
  Result := Format('Local\dpcc.StartMode.%d', [GetCurrentProcessId]);
end;

/// <summary>Startbetriebsart, die dieser IDE-Prozess schon gemerkt hat (vor einem Neuladen des Packages); False ohne.
/// </summary>
function ReadSessionMemo(out AMode: TDpccOperatingMode): Boolean;
var
  mMap: THandle;
  mView: PInteger;
  mValue: Integer;
begin
  Result := False;
  AMode := TDpccOperatingModes.cDefault;
  mMap := OpenFileMapping(FILE_MAP_READ, False, PChar(SessionMemoName));
  if mMap = 0 then
  begin
    Exit;
  end;
  try
    mView := MapViewOfFile(mMap, FILE_MAP_READ, 0, 0, SizeOf(Integer));
    if mView <> nil then
    begin
      try
        // Ord + 1; 0 = noch nicht geschrieben.
        mValue := mView^ - 1;
      finally
        UnmapViewOfFile(mView);
      end;
      if (mValue >= Ord(Low(TDpccOperatingMode))) and (mValue <= Ord(High(TDpccOperatingMode))) then
      begin
        AMode := TDpccOperatingMode(mValue);
        Result := True;
      end;
    end;
  finally
    CloseHandle(mMap);
  end;
end;

/// <summary>Startbetriebsart im IDE-Prozess merken. Das Handle bleibt mit Absicht offen: Das Objekt lebt so bis zum
/// Ende des Prozesses, auch wenn das Package entladen wird; es liegt im Speicher, nicht auf der Platte.</summary>
procedure WriteSessionMemo(AMode: TDpccOperatingMode);
var
  mMap: THandle;
  mView: PInteger;
begin
  mMap := CreateFileMapping(INVALID_HANDLE_VALUE, nil, PAGE_READWRITE, 0, SizeOf(Integer), PChar(SessionMemoName));
  if mMap = 0 then
  begin
    Exit;
  end;
  mView := MapViewOfFile(mMap, FILE_MAP_WRITE, 0, 0, SizeOf(Integer));
  if mView = nil then
  begin
    CloseHandle(mMap);
    Exit;
  end;
  try
    mView^ := Ord(AMode) + 1;
  finally
    UnmapViewOfFile(mView);
  end;
end;

function GlobalFile: string;
begin
  Result := TDpccSettingsFiles.GlobalFile(GetEnvironmentVariable('APPDATA'));
end;

/// <summary>False, wenn die Datei da, aber nicht lesbar ist; dann wird sie auch nicht geschrieben.</summary>
function LoadGlobal(out AContent: TDpccTextFileContent): Boolean;
begin
  AContent := Default(TDpccTextFileContent);
  AContent.Encoding := TDpccTextEncoding.Utf8;
  Result := True;
  try
    if (GlobalFile <> '') and TFile.Exists(GlobalFile) then
    begin
      AContent := TDpccTextFile.Load(GlobalFile);
    end;
  except
    // Gesperrt oder unlesbar: wie keine Datei für diese Sitzung, aber nicht überschreiben.
    on Exception do
    begin
      AContent.Text := '';
      Result := False;
    end;
  end;
end;

procedure SaveGlobal(const AContent: TDpccTextFileContent; const AText: string);
var
  mContent: TDpccTextFileContent;
begin
  if (GlobalFile = '') or (AText = AContent.Text) then
  begin
    Exit;
  end;
  mContent := AContent;
  mContent.Text := AText;
  try
    ForceDirectories(ExtractFileDir(GlobalFile));
    TDpccTextFile.Save(GlobalFile, mContent);
  except
    // Ohne Schreibrecht oder bei fremder Sperre bleiben die Werte für diese Sitzung bestehen. Ins
    // Protokoll ohne Pfad: Die Meldung von EDpccTextFileError nennt keinen, andere nur mit Klasse.
    on E: EDpccTextFileError do
      TDpccGuard.Log('Einstellungen nicht gespeichert: ' + TDpccGuard.MessageText(E.Message));
    on E: Exception do
      TDpccGuard.Log('Einstellungen nicht gespeichert: ' + E.ClassName);
  end;
end;

/// <summary>DWORD Diagnose (LOG1) jetzt in der Registry, wie TDpccPluginSettings ihn liest (ungleich 0 = an); ohne
/// Wert oder ohne Schlüssel ADefault.</summary>
function RegistryDiagnose(ADefault: Boolean): Boolean;
var
  mStore: IDpccSettingsStore;
  mDefault: Integer;
begin
  mDefault := 0;
  if ADefault then
  begin
    mDefault := 1;
  end;
  mStore := TRegistryStore.Create(False);
  Result := mStore.ReadInteger('Diagnose', mDefault) <> 0;
end;

{ TDpccIdeSettings }

class procedure TDpccIdeSettings.EnsureLoaded;
var
  mContent: TDpccTextFileContent;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mReadable, mServerMissing: Boolean;
begin
  if GState.Loaded then
  begin
    Exit;
  end;
  mReadable := LoadGlobal(mContent);
  mRouted := TDpccRoutedSettingsStore.Create(TRegistryStore.Create(False), mContent.Text);
  mStore := mRouted;
  // S1: Ein DWORD AutoUses von vor der Umleitung einmal nach settings.json, damit dpcc.LspServer.exe ihn liest (in
  // jeder Betriebsart, ohne dass die Seite geöffnet wird). Eine unlesbare Datei wird nicht geschrieben.
  if mReadable and mRouted.TakeOverLegacy then
  begin
    SaveGlobal(mContent, mRouted.Text);
    TDpccGuard.Log('Einstellungen: AutoUses aus der Registry nach settings.json übernommen (completion.autoUses)');
  end;
  // Betriebsart je Delphi-Version (mit eigenem Registry-Profil je Profil und Version, IdeScope): Load liest
  // "OperatingMode <Version>", ohne ihn das frühere Enabled.
  GState.Settings.IdeVersion := IdeScope;
  GState.Settings.Load(mStore);
  GState.Loaded := True;
  // Weder eigener Wert noch früheres Enabled: erster Start nach der Installation, Vorgabe Server (ApplyAtStart);
  // ohne installierte dpcc.LspServer.exe ist Server nicht wählbar, dann Plugin.
  GFreshDefault := GState.Settings.ModeFromDefault;
  GState.Settings.ModeFromDefault := False;
  mServerMissing := False;
  if GFreshDefault and (GState.Settings.Mode = TDpccOperatingMode.Server) and
    (TDpccOwnServer.ExeName = '') then
  begin
    mServerMissing := True;
    GState.Settings.Mode := TDpccOperatingModes.DefaultFor(False);
  end;
  if GState.Settings.ModeFromLegacy then
  begin
    // Überführung einmal festschreiben: ab jetzt gilt für diese Version der eigene Wert; Enabled bleibt, wie er ist
    // (andere Versionen ohne eigenen Wert überführen ihn genauso).
    GState.Settings.ModeFromLegacy := False;
    mStore := TRegistryStore.Create(True);
    mStore.WriteString(TDpccOperatingModes.ValueName(IdeScope), TDpccOperatingModes.IdOf(GState.Settings.Mode));
    TDpccGuard.Log(TDpccOperatingModes.TakeOverLogLine(IdeScope, GState.Settings.Mode, GFreshDefault,
      mServerMissing));
  end;
  // Startbetriebsart der Sitzung: beim ersten Laden vorläufig die gelesene (nach Überführung und Vorgabe); fest wird
  // sie mit FixStartMode nach dem Abgleich beim Start. Ein späteres Laden (nach Release) ändert sie nicht.
  if not GStartKnown then
  begin
    GStartMode := GState.Settings.Mode;
    GStartKnown := True;
  end;
end;

class function TDpccIdeSettings.SwitchNeedsRestart: Boolean;
begin
  Result := TDpccModeState.SwitchNeedsRestart(IdeVersion);
end;

class function TDpccIdeSettings.StartMode: TDpccOperatingMode;
begin
  EnsureLoaded;
  Result := GStartMode;
end;

class procedure TDpccIdeSettings.FixStartMode;
var
  mMemo: TDpccOperatingMode;
begin
  EnsureLoaded;
  if GStartFixed then
  begin
    Exit;
  end;
  GStartFixed := True;
  GStartMode := GState.Settings.Mode;
  // Unter Delphi 13 gilt immer die gewählte Betriebsart: dort weder Speicherobjekt noch Protokollzeile.
  if not SwitchNeedsRestart then
  begin
    Exit;
  end;
  try
    if ReadSessionMemo(mMemo) then
    begin
      // Package in der laufenden IDE neu geladen: Die Sitzung gehört weiter zur Betriebsart vom Start der IDE.
      GStartMode := mMemo;
      TDpccGuard.Log(Format('Betriebsart dieser Sitzung (Delphi 12, gilt bis zum Neustart): %s, vom Start der IDE ' +
        'übernommen (Package neu geladen); gewählt: %s', [TDpccOperatingModes.LogName(GStartMode),
        TDpccOperatingModes.LogName(GState.Settings.Mode)]));
    end
    else
    begin
      WriteSessionMemo(GStartMode);
      TDpccGuard.Log('Betriebsart dieser Sitzung (Delphi 12, gilt bis zum Neustart): ' +
        TDpccOperatingModes.LogName(GStartMode));
    end;
  except
    // Ohne Speicherobjekt gilt die Startbetriebsart, solange das Package geladen bleibt.
    on E: Exception do
      TDpccGuard.Log('Betriebsart dieser Sitzung: nicht im IDE-Prozess gemerkt: ' + E.ClassName);
  end;
end;

class function TDpccIdeSettings.EffectiveMode: TDpccOperatingMode;
begin
  EnsureLoaded;
  Result := TDpccModeState.EffectiveMode(GState.Settings.Mode, GStartMode, IdeVersion);
end;

class function TDpccIdeSettings.EffectiveEnabled: Boolean;
begin
  Result := TDpccOperatingModes.Works(EffectiveMode);
end;

class function TDpccIdeSettings.SwitchPending: Boolean;
begin
  EnsureLoaded;
  Result := TDpccModeState.SwitchPending(GState.Settings.Mode, GStartMode, IdeVersion);
end;

class function TDpccIdeSettings.IdeScope: string;
var
  mServices: IOTAServices;
begin
  // Einmal ermitteln (zuerst beim Laden im Hauptthread): Version, mit eigenem Profil (bds -r) davor das Profil.
  if GScope = '' then
  begin
    GScope := IdeVersion;
    if Supports(BorlandIDEServices, IOTAServices, mServices) and
      (TDpccCodeInsightKeys.VersionText(mServices.GetBaseRegistryKey) = IdeVersion) then
    begin
      GScope := TDpccCodeInsightKeys.ScopeText(mServices.GetBaseRegistryKey);
    end;
  end;
  Result := GScope;
end;

class function TDpccIdeSettings.TakeFreshDefault: Boolean;
begin
  EnsureLoaded;
  Result := GFreshDefault;
  GFreshDefault := False;
end;

class function TDpccIdeSettings.IdeVersion: string;
begin
  // Die Registry-Version der IDE, für die dieses Plugin gebaut ist (Delphi 12 = BDS 23.0, Delphi 13 = BDS 37.0);
  // ohne Open Tools API, damit es auch aus Hintergrund-Threads gilt.
{$IF CompilerVersion >= 37.0}
  Result := '37.0';
{$ELSE}
  Result := '23.0';
{$IFEND}
end;

class function TDpccIdeSettings.Current: TDpccPluginSettings;
begin
  EnsureLoaded;
  Result := GState.Settings;
end;

class function TDpccIdeSettings.PluginBesideLsp: Boolean;
begin
  // Wirksame Betriebsart Plugin oder Server (unter Delphi 12 die vom Start); die Version nach CompilerVersion
  // (IdeVersion), auch mit eigenem Registry-Profil.
  Result := TDpccIdeCheck.PluginKeepsLsp(IdeVersion) and EffectiveEnabled;
end;

class procedure TDpccIdeSettings.Update(const ASettings: TDpccPluginSettings);
var
  mContent: TDpccTextFileContent;
  mReadable: Boolean;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mNext: TDpccPluginSettings;
begin
  EnsureLoaded;
  mNext := ASettings;
  // Immer unter der Version dieser IDE (die Betriebsart gilt je Version).
  mNext.IdeVersion := IdeScope;
  mNext.ModeFromLegacy := False;
  mNext.Normalize;
  // Diagnose (LOG1) setzt der Support auch von Hand in der Registry: Ändert der Aufrufer den Wert nicht (gezogene
  // Breite der Liste, Betriebsart), gilt der Stand dort, statt ihn mit einem älteren zu überschreiben.
  if mNext.Diagnose = GState.Settings.Diagnose then
  begin
    mNext.Diagnose := RegistryDiagnose(mNext.Diagnose);
  end;
  GState.Settings := mNext;
  GState.Loaded := True;
  // settings.json frisch lesen: Der Server und andere Werkzeuge schreiben dieselbe Datei.
  mReadable := LoadGlobal(mContent);
  mRouted := TDpccRoutedSettingsStore.Create(TRegistryStore.Create(True), mContent.Text);
  mStore := mRouted;
  GState.Settings.Save(mStore);
  if mReadable then
  begin
    SaveGlobal(mContent, mRouted.Text);
  end;
  if Assigned(FOnChanged) then
  begin
    FOnChanged();
  end;
end;

class procedure TDpccIdeSettings.SaveAdoption(const ASettings: TDpccPluginSettings);
var
  mContent: TDpccTextFileContent;
  mReadable: Boolean;
  mRouted: TDpccRoutedSettingsStore;
  mStore: IDpccSettingsStore;
  mNext: TDpccPluginSettings;
begin
  EnsureLoaded;
  mNext := ASettings;
  mNext.IdeVersion := IdeScope;
  mNext.ModeFromLegacy := False;
  mNext.Normalize;
  GState.Settings := mNext;
  GState.Loaded := True;
  // Wie Update: settings.json frisch lesen und nur schreiben, wenn sie lesbar war.
  mReadable := LoadGlobal(mContent);
  mRouted := TDpccRoutedSettingsStore.Create(TRegistryStore.Create(True), mContent.Text);
  mStore := mRouted;
  GState.Settings.SaveAdoption(mStore);
  if mReadable then
  begin
    SaveGlobal(mContent, mRouted.Text);
  end;
end;

class procedure TDpccIdeSettings.RefreshDiagnose;
begin
  EnsureLoaded;
  GState.Settings.Diagnose := RegistryDiagnose(GState.Settings.Diagnose);
end;

class procedure TDpccIdeSettings.Release;
begin
  // Die Startbetriebsart der Sitzung (GStartMode) bleibt: Ein erneutes Anmelden gehört zur selben Sitzung der IDE.
  GState := Default(TSettingsState);
end;

end.
