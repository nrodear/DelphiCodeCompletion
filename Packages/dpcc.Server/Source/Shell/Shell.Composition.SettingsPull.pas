unit Shell.Composition.SettingsPull;

// Internals-Rolle Shell: Einstellungen des Editors per Pull (E3.5, Konzept „dpcc Sprachserver in fremden Editoren“).
// Meldet ein fremder Client (Profil Generic) capabilities.workspace.configuration, holt der Server den Abschnitt
// "dpcc" selbst: workspace/configuration mit einem Eintrag {scopeUri, section} je Arbeitsbereichsordner, ohne Ordner
// ein Eintrag ohne scopeUri. Gesendet wird über TLspClientRequests; der Server wartet nie: Die Ordner laden sofort mit
// dem, was da ist (settings.json, initializationOptions, didChangeConfiguration), die Antwort gilt, sobald sie kommt.
// Gefragt wird nach initialized, bei jedem workspace/didChangeConfiguration (im Pull-Modell oft ohne Inhalt) und für
// neue Ordner aus workspace/didChangeWorkspaceFolders. Meldet der Client
// workspace.didChangeConfiguration.dynamicRegistration, meldet der Server die Benachrichtigung einmal mit dem
// Abschnitt "dpcc" an (client/registerCapability); VS Code schickt sie ohne synchronize.configurationSection sonst nie.
// Rangfolge (TShellSettings.EditorSettingsFor, dann TConfigurationScopes.Effective): settings.json < Editor-Ebene
// (initializationOptions bzw. Inhalt von didChangeConfiguration, für alle Ordner) < Antwort ohne scopeUri < Antwort
// des Ordners < dpcc.json (Projekt-Schlüssel). Die Antwort gehört zur Editor-Ebene: Die Orte der Schlüssel bleiben,
// "projectFile", "delphiVersion" und "rtlSourcePath" wirken also auch aus ihr.
// Ändert die Antwort den Text eines Ordners, bekommen seine Arbeitsbereiche die neue Editor-Ebene
// (TLspConfiguration.SetEditorSettings: Neuberechnung, Suchkette, neuer Aufbau nur bei geänderten Dateien); bleibt er
// gleich, geschieht nichts. Fehlerantwort, null, keine Liste, falsche Anzahl, entfernter Ordner, neuere Anfrage oder
// keine Antwort: nur eine Info-Zeile, es bleibt bei den übrigen Ebenen. Das Plugin (Projekt über dpcc/projectContext)
// und RAD Studio (eingefrorener Dialekt) fragt der Server nie: Active ist für sie False.
// Erste Runde (Fehler-Fix nach E3): Vor dem Anlegen der Ordner merkt Expect sie als „erste Antwort offen“; das endet
// je Ordner mit der Antwort seiner jüngsten Anfrage (übernommen oder nicht), einer Fehlerantwort, einer verworfenen
// Antwort, dem Entfernen des Ordners oder wenn die Anfrage nicht gesendet wird. Danach meldet Settled es der
// Rückfrage (Shell.Composition.ProjectQuestion), die bis dahin wartet; geladen wird weiter sofort.

interface

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.Lsp.ClientProfile,
  dpcc.Common.Lsp.ClientRequests,
  dpcc.Common.Lsp.WorkspaceFolders,
  Shell.Composition.Settings;

type
  /// <summary>Was der Pull von der Komposition braucht; die Funktionen fragen erst beim Aufruf.</summary>
  TShellSettingsPullServices = record
    Logger: ILogger;
    /// <summary>Profil und Fähigkeiten des Clients; gelten ab initialize.</summary>
    ClientCaps: TFunc<TClientCaps>;
    /// <summary>Anfragen an den Client; nil liefern = keine Anfrage.</summary>
    Requests: TFunc<TLspClientRequests>;
    /// <summary>Ebenen der Einstellungen samt Antworten je Ordner; nil liefern = nichts übernehmen.</summary>
    Settings: TFunc<TShellSettings>;
    /// <summary>Fehler-Fix nach E3: Die erste Runde mindestens eines Ordners ist zu Ende (nach dem Übernehmen der
    /// Antwort); nil = nichts.</summary>
    Settled: TProc;
  end;

  /// <summary>Holt die Einstellungen des Editors per workspace/configuration (Profil Generic). Alle Aufrufe und die
  /// Antworten laufen in der Nachrichtenschleife; Detach darf aus einem anderen Thread kommen.</summary>
  TShellSettingsPull = class(TInterfacedObject)
  public const
    cMethod = 'workspace/configuration';
    cRegisterMethod = 'client/registerCapability';
    cRegistrationId = 'dpcc/didChangeConfiguration';
  private
    FLock: TObject;
    FServices: TShellSettingsPullServices;
    /// <summary>Gemeldete Arbeitsbereichsordner in der Reihenfolge des Clients.</summary>
    FFolders: TList<TWorkspaceFolder>;
    /// <summary>Schlüssel des Ordners (TShellSettings.FolderKey) → Nummer der jüngsten Anfrage für ihn.</summary>
    FPending: TDictionary<string, Integer>;
    /// <summary>Fehler-Fix nach E3: Schlüssel der Ordner, deren erste Antwort noch aussteht ('' = ohne Ordner).
    /// </summary>
    FAwaiting: TDictionary<string, Boolean>;
    FGeneration: Integer;
    FStarted: Boolean;
    FRegistered: Boolean;
    function Services: TShellSettingsPullServices;
    /// <summary>Gemeldete Ordner; ohne Ordner ein Eintrag ohne Pfad (Anfrage ohne scopeUri).</summary>
    function Targets: TArray<TWorkspaceFolder>;
    function IndexOfFolder(const AKey: string): Integer;
    procedure Pull(const AFolders: TArray<TWorkspaceFolder>; const AReason: string);
    procedure RegisterChange;
    procedure Answered(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>; const AResult: TJSONValue;
      const AError: string);
    procedure ApplyAnswer(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>; const AResult: TJSONValue;
      const AError: string);
    /// <summary>Fehler-Fix nach E3: Die Runde AGeneration ist für AFolders zu Ende, außer wo eine neuere Anfrage
    /// aussteht (AGeneration 0: ohne diese Prüfung); endet dabei eine erste Runde, kommt Settled.</summary>
    procedure EndRound(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>);
  public
    constructor Create(const AServices: TShellSettingsPullServices);
    destructor Destroy; override;
    /// <summary>Ende des Servers: danach weder Anfrage noch Übernahme einer Antwort.</summary>
    procedure Detach;
    /// <summary>Profil Generic mit capabilities.workspace.configuration (nach initialize).</summary>
    function Active: Boolean;
    /// <summary>Fehler-Fix nach E3: vor dem Anlegen der Ordner (initialized, didChangeWorkspaceFolders): Ihre erste
    /// Antwort steht aus, bis ihre erste Runde endet; ohne Ordner gilt das für alle. Nur wenn Active.</summary>
    procedure Expect(const AFolders: TArray<TWorkspaceFolder>);
    /// <summary>Fehler-Fix nach E3: Steht für die Wurzel ARoot eines Arbeitsbereichs die erste Antwort eines Ordners,
    /// der sie enthält, noch aus?</summary>
    function FirstAnswerPending(const ARoot: string): Boolean;
    /// <summary>Nach initialized mit den Ordnern aus initialize: anmelden (falls gemeldet) und alle Ordner fragen.
    /// </summary>
    procedure Initialized(const AFolders: TArray<TWorkspaceFolder>);
    /// <summary>workspace/didChangeConfiguration ist angekommen: alle Ordner neu fragen.</summary>
    procedure Changed;
    /// <summary>workspace/didChangeWorkspaceFolders: Antworten entfernter Ordner vergessen, neue Ordner fragen.
    /// </summary>
    procedure FoldersChanged(const AAdded, ARemoved: TArray<TWorkspaceFolder>);
    /// <summary>Im Pull-Modell bleibt die Editor-Ebene bei didChangeConfiguration ohne Objekt "settings" (VS Code
    /// schickt dann null); sonst False, und der Inhalt gilt wie bisher.</summary>
    function KeepsEditorLayer(const AParams: TJSONValue): Boolean;
    /// <summary>Parameter von workspace/configuration: je Ordner {scopeUri, section "dpcc"}, ohne Pfad ohne
    /// scopeUri. Der Aufrufer übernimmt das Objekt.</summary>
    class function RequestParams(const AFolders: TArray<TWorkspaceFolder>): TJSONObject; static;
    /// <summary>Parameter von client/registerCapability für workspace/didChangeConfiguration mit dem Abschnitt
    /// "dpcc". Der Aufrufer übernimmt das Objekt.</summary>
    class function RegistrationParams: TJSONObject; static;
    /// <summary>Text der Editor-Ebene aus einem Eintrag der Antwort: ein Objekt ohne null-Werte und ohne leere
    /// Objekte als JSON; '' für null, ein leeres Objekt und alles andere.</summary>
    class function SectionText(const AValue: TJSONValue): string; static;
    /// <summary>scopeUri eines Ordners: die uri des Clients, sonst aus dem Pfad; '' ohne Pfad.</summary>
    class function ScopeUriOf(const AFolder: TWorkspaceFolder): string; static;
  end;

implementation

uses
  dpcc.Common.Documents.Uris,
  dpcc.Common.Lsp.Configuration,
  dpcc.Text.LogMarks;

/// <summary>AObject ohne null-Werte; Objekte darin ebenso, leere fallen weg. Der Aufrufer übernimmt das Ergebnis.
/// </summary>
function WithoutNulls(const AObject: TJSONObject): TJSONObject;
var
  mPair: TJSONPair;
  mInner: TJSONObject;
begin
  Result := TJSONObject.Create;
  for mPair in AObject do
  begin
    if mPair.JsonValue is TJSONNull then
    begin
      Continue;
    end;
    if mPair.JsonValue is TJSONObject then
    begin
      mInner := WithoutNulls(TJSONObject(mPair.JsonValue));
      if mInner.Count = 0 then
      begin
        mInner.Free;
        Continue;
      end;
      Result.AddPair(mPair.JsonString.Value, mInner);
    end
    else
    begin
      Result.AddPair(mPair.JsonString.Value, TJSONValue(mPair.JsonValue.Clone));
    end;
  end;
end;

/// <summary>Ordner fürs Protokoll.</summary>
function FolderLabel(const AFolder: TWorkspaceFolder): string;
begin
  if AFolder.Path = '' then
  begin
    Result := '(ohne Ordner)';
  end
  else
  begin
    Result := TLogMarks.Path(ExcludeTrailingPathDelimiter(AFolder.Path));
  end;
end;

{ TShellSettingsPull }

constructor TShellSettingsPull.Create(const AServices: TShellSettingsPullServices);
begin
  inherited Create;
  FLock := TObject.Create;
  FServices := AServices;
  FFolders := TList<TWorkspaceFolder>.Create;
  FPending := TDictionary<string, Integer>.Create;
  FAwaiting := TDictionary<string, Boolean>.Create;
end;

destructor TShellSettingsPull.Destroy;
begin
  FAwaiting.Free;
  FPending.Free;
  FFolders.Free;
  FLock.Free;
  inherited;
end;

procedure TShellSettingsPull.Detach;
begin
  TMonitor.Enter(FLock);
  try
    FServices := Default(TShellSettingsPullServices);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TShellSettingsPull.Services: TShellSettingsPullServices;
begin
  TMonitor.Enter(FLock);
  try
    Result := FServices;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TShellSettingsPull.Active: Boolean;
var
  mServices: TShellSettingsPullServices;
begin
  mServices := Services;
  Result := Assigned(mServices.ClientCaps) and mServices.ClientCaps().SettingsPullAllowed;
end;

procedure TShellSettingsPull.Expect(const AFolders: TArray<TWorkspaceFolder>);
var
  mFolder: TWorkspaceFolder;
begin
  if not Active then
  begin
    Exit;
  end;
  TMonitor.Enter(FLock);
  try
    if Length(AFolders) = 0 then
    begin
      FAwaiting.AddOrSetValue('', True);
    end;
    for mFolder in AFolders do
    begin
      FAwaiting.AddOrSetValue(TShellSettings.FolderKey(mFolder.Path), True);
    end;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TShellSettingsPull.FirstAnswerPending(const ARoot: string): Boolean;
var
  mRoot, mKey: string;
begin
  Result := False;
  if not Active then
  begin
    Exit;
  end;
  mRoot := TShellSettings.FolderKey(ARoot) + '\';
  TMonitor.Enter(FLock);
  try
    for mKey in FAwaiting.Keys do
    begin
      // Ohne Ordner ('') gilt die Anfrage für alle Wurzeln.
      if (mKey = '') or (Copy(mRoot, 1, Length(mKey) + 1) = mKey + '\') then
      begin
        Exit(True);
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
end;

procedure TShellSettingsPull.EndRound(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>);
var
  mFolder: TWorkspaceFolder;
  mKey: string;
  mPending: Integer;
  mEnded: Boolean;
  mServices: TShellSettingsPullServices;
begin
  mEnded := False;
  TMonitor.Enter(FLock);
  try
    for mFolder in AFolders do
    begin
      mKey := TShellSettings.FolderKey(mFolder.Path);
      if (AGeneration <> 0) and FPending.TryGetValue(mKey, mPending) then
      begin
        // Eine neuere Anfrage für den Ordner steht aus: Die Runde geht mit ihr weiter.
        if mPending <> AGeneration then
        begin
          Continue;
        end;
        FPending.Remove(mKey);
      end;
      if FAwaiting.ContainsKey(mKey) then
      begin
        FAwaiting.Remove(mKey);
        mEnded := True;
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  mServices := Services;
  if mEnded and Assigned(mServices.Settled) then
  begin
    mServices.Settled();
  end;
end;

function TShellSettingsPull.IndexOfFolder(const AKey: string): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to FFolders.Count - 1 do
  begin
    if TShellSettings.FolderKey(FFolders[mIndex].Path) = AKey then
    begin
      Exit(mIndex);
    end;
  end;
end;

function TShellSettingsPull.Targets: TArray<TWorkspaceFolder>;
begin
  TMonitor.Enter(FLock);
  try
    Result := FFolders.ToArray;
  finally
    TMonitor.Exit(FLock);
  end;
  if Length(Result) = 0 then
  begin
    Result := TArray<TWorkspaceFolder>.Create(TWorkspaceFolder.Create('', ''));
  end;
end;

procedure TShellSettingsPull.Initialized(const AFolders: TArray<TWorkspaceFolder>);
var
  mFolder: TWorkspaceFolder;
begin
  if not Active then
  begin
    Exit;
  end;
  TMonitor.Enter(FLock);
  try
    FStarted := True;
    FFolders.Clear;
    for mFolder in AFolders do
    begin
      if IndexOfFolder(TShellSettings.FolderKey(mFolder.Path)) < 0 then
      begin
        FFolders.Add(mFolder);
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  Pull(Targets, 'initialized');
  RegisterChange;
end;

procedure TShellSettingsPull.Changed;
begin
  if not Active or not FStarted then
  begin
    Exit;
  end;
  Pull(Targets, TLspConfiguration.cDidChangeConfigurationMethod);
end;

procedure TShellSettingsPull.FoldersChanged(const AAdded, ARemoved: TArray<TWorkspaceFolder>);
var
  mFolder: TWorkspaceFolder;
  mKey: string;
  mIndex: Integer;
  mNew, mKnown: TArray<TWorkspaceFolder>;
  mServices: TShellSettingsPullServices;
  mSettings: TShellSettings;
  mForgotten: Boolean;
begin
  if not Active or not FStarted then
  begin
    Exit;
  end;
  mServices := Services;
  mSettings := nil;
  if Assigned(mServices.Settings) then
  begin
    mSettings := mServices.Settings();
  end;
  mForgotten := False;
  mNew := nil;
  mKnown := nil;
  TMonitor.Enter(FLock);
  try
    for mFolder in ARemoved do
    begin
      mKey := TShellSettings.FolderKey(mFolder.Path);
      mIndex := IndexOfFolder(mKey);
      if mIndex >= 0 then
      begin
        FFolders.Delete(mIndex);
      end;
      // Eine offene Antwort für den Ordner gilt nicht mehr; seine Arbeitsbereiche sind fort.
      FPending.Remove(mKey);
      FAwaiting.Remove(mKey);
    end;
    for mFolder in AAdded do
    begin
      if IndexOfFolder(TShellSettings.FolderKey(mFolder.Path)) < 0 then
      begin
        FFolders.Add(mFolder);
        mNew := mNew + [mFolder];
      end
      else
      begin
        mKnown := mKnown + [mFolder];
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  // Schon bekannte Ordner fragt der Server nicht neu: Für sie wartet nichts auf eine erste Antwort.
  if Length(mKnown) > 0 then
  begin
    EndRound(0, mKnown);
  end;
  for mFolder in ARemoved do
  begin
    if (mSettings <> nil) and mSettings.RemoveFolderEditorSettings(mFolder.Path) then
    begin
      mForgotten := True;
    end;
  end;
  // Verschachtelte Ordner: Arbeitsbereiche unter einem entfernten Ordner, die bleiben, nehmen die nächste Ebene.
  if mForgotten then
  begin
    mSettings.ApplyEditorSettings;
  end;
  if Length(mNew) > 0 then
  begin
    Pull(mNew, TLspWorkspaceFolders.cDidChangeMethod);
  end;
end;

function TShellSettingsPull.KeepsEditorLayer(const AParams: TJSONValue): Boolean;
begin
  Result := Active and not ((AParams is TJSONObject) and (TJSONObject(AParams).GetValue('settings') is TJSONObject));
end;

class function TShellSettingsPull.ScopeUriOf(const AFolder: TWorkspaceFolder): string;
begin
  Result := AFolder.Uri;
  if (Result = '') and (AFolder.Path <> '') then
  begin
    Result := TDocumentUris.FromPath(AFolder.Path);
  end;
end;

class function TShellSettingsPull.RequestParams(const AFolders: TArray<TWorkspaceFolder>): TJSONObject;
var
  mItems: TJSONArray;
  mItem: TJSONObject;
  mFolder: TWorkspaceFolder;
  mScope: string;
begin
  mItems := TJSONArray.Create;
  for mFolder in AFolders do
  begin
    mItem := TJSONObject.Create;
    mScope := ScopeUriOf(mFolder);
    if mScope <> '' then
    begin
      mItem.AddPair('scopeUri', mScope);
    end;
    mItem.AddPair('section', TLspConfiguration.cEditorSection);
    mItems.AddElement(mItem);
  end;
  Result := TJSONObject.Create;
  Result.AddPair('items', mItems);
end;

class function TShellSettingsPull.RegistrationParams: TJSONObject;
var
  mOptions, mRegistration: TJSONObject;
  mRegistrations: TJSONArray;
begin
  mOptions := TJSONObject.Create;
  mOptions.AddPair('section', TLspConfiguration.cEditorSection);
  mRegistration := TJSONObject.Create;
  mRegistration.AddPair('id', cRegistrationId);
  mRegistration.AddPair('method', TLspConfiguration.cDidChangeConfigurationMethod);
  mRegistration.AddPair('registerOptions', mOptions);
  mRegistrations := TJSONArray.Create;
  mRegistrations.AddElement(mRegistration);
  Result := TJSONObject.Create;
  Result.AddPair('registrations', mRegistrations);
end;

class function TShellSettingsPull.SectionText(const AValue: TJSONValue): string;
var
  mClean: TJSONObject;
begin
  Result := '';
  if not (AValue is TJSONObject) then
  begin
    Exit;
  end;
  mClean := WithoutNulls(TJSONObject(AValue));
  try
    if mClean.Count > 0 then
    begin
      Result := mClean.ToJSON;
    end;
  finally
    mClean.Free;
  end;
end;

procedure TShellSettingsPull.RegisterChange;
var
  mServices: TShellSettingsPullServices;
  mRequests: TLspClientRequests;
  mKeep: IInterface;
  mLogger: ILogger;
begin
  mServices := Services;
  if not Assigned(mServices.ClientCaps) or not mServices.ClientCaps().ConfigurationRegistration or
    not Assigned(mServices.Requests) or FRegistered then
  begin
    Exit;
  end;
  mRequests := mServices.Requests();
  if mRequests = nil then
  begin
    Exit;
  end;
  FRegistered := True;
  mKeep := Self;
  mLogger := mServices.Logger;
  if mRequests.Send(cRegisterMethod, RegistrationParams,
    procedure(const AResult: TJSONValue; const AError: string)
    begin
      // Abgelehnt: Der Client meldet Änderungen dann nur, wenn er es selbst so eingestellt hat.
      if (mKeep <> nil) and (AError <> '') and (Services.Logger <> nil) then
      begin
        Services.Logger.Info('Anmeldung von workspace/didChangeConfiguration abgelehnt: ' + TLogMarks.Text(AError));
      end;
    end) <> '' then
  begin
    mLogger.Info('workspace/didChangeConfiguration beim Client angemeldet (Abschnitt "dpcc")');
  end;
end;

procedure TShellSettingsPull.Pull(const AFolders: TArray<TWorkspaceFolder>; const AReason: string);
var
  mServices: TShellSettingsPullServices;
  mRequests: TLspClientRequests;
  mFolder: TWorkspaceFolder;
  mGeneration: Integer;
  mKeep: IInterface;
begin
  mServices := Services;
  mRequests := nil;
  if Assigned(mServices.Requests) then
  begin
    mRequests := mServices.Requests();
  end;
  if mRequests = nil then
  begin
    // Nichts gesendet: Eine erste Antwort kommt nicht mehr.
    EndRound(0, AFolders);
    Exit;
  end;
  // Nur die jüngste Anfrage eines Ordners zählt; eine ältere Antwort danach änderte nichts mehr.
  TMonitor.Enter(FLock);
  try
    Inc(FGeneration);
    mGeneration := FGeneration;
    for mFolder in AFolders do
    begin
      FPending.AddOrSetValue(TShellSettings.FolderKey(mFolder.Path), mGeneration);
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  // Die Antwort kann nach dem Abbau der Komposition kommen: Der Rückruf hält das Objekt selbst.
  mKeep := Self;
  if mRequests.Send(cMethod, RequestParams(AFolders),
    procedure(const AResult: TJSONValue; const AError: string)
    begin
      if mKeep <> nil then
      begin
        Answered(mGeneration, AFolders, AResult, AError);
      end;
    end) <> '' then
  begin
    mServices.Logger.Info(Format('workspace/configuration an den Client (%s): %d Einträge', [AReason,
      Length(AFolders)]));
  end
  else
  begin
    mServices.Logger.Info('workspace/configuration nicht gesendet (Verbindung zu)');
    EndRound(mGeneration, AFolders);
  end;
end;

procedure TShellSettingsPull.Answered(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>;
  const AResult: TJSONValue; const AError: string);
begin
  try
    ApplyAnswer(AGeneration, AFolders, AResult, AError);
  finally
    // Erst nach dem Übernehmen: Die Suchkette hat dann schon mit der Antwort gewählt.
    EndRound(AGeneration, AFolders);
  end;
end;

procedure TShellSettingsPull.ApplyAnswer(AGeneration: Integer; const AFolders: TArray<TWorkspaceFolder>;
  const AResult: TJSONValue; const AError: string);
var
  mServices: TShellSettingsPullServices;
  mSettings: TShellSettings;
  mItems: TJSONArray;
  mIndex, mPending: Integer;
  mKey: string;
  mCurrent, mChanged: Boolean;
begin
  mServices := Services;
  // Nach Detach: Der Server endet, nichts mehr anfassen.
  if mServices.Logger = nil then
  begin
    Exit;
  end;
  if AError <> '' then
  begin
    mServices.Logger.Info(Format('workspace/configuration ohne Antwort (%s); es gelten weiter settings.json, ' +
      'initializationOptions und didChangeConfiguration', [TLogMarks.Text(AError)]));
    Exit;
  end;
  if not (AResult is TJSONArray) then
  begin
    mServices.Logger.Info('workspace/configuration: Antwort ohne Liste; es gelten weiter settings.json, ' +
      'initializationOptions und didChangeConfiguration');
    Exit;
  end;
  mItems := TJSONArray(AResult);
  if mItems.Count <> Length(AFolders) then
  begin
    mServices.Logger.Info(Format('workspace/configuration: %d Einträge statt %d; Antwort verworfen',
      [mItems.Count, Length(AFolders)]));
    Exit;
  end;
  mSettings := nil;
  if Assigned(mServices.Settings) then
  begin
    mSettings := mServices.Settings();
  end;
  if mSettings = nil then
  begin
    Exit;
  end;
  mChanged := False;
  for mIndex := 0 to High(AFolders) do
  begin
    mKey := TShellSettings.FolderKey(AFolders[mIndex].Path);
    TMonitor.Enter(FLock);
    try
      mCurrent := FPending.TryGetValue(mKey, mPending) and (mPending = AGeneration);
      if mCurrent then
      begin
        FPending.Remove(mKey);
      end;
    finally
      TMonitor.Exit(FLock);
    end;
    if not mCurrent then
    begin
      mServices.Logger.Info(Format('workspace/configuration: Antwort für %s gilt nicht mehr (Ordner entfernt oder ' +
        'neu gefragt)', [FolderLabel(AFolders[mIndex])]));
      Continue;
    end;
    if mSettings.SetFolderEditorSettings(AFolders[mIndex].Path, SectionText(mItems.Items[mIndex])) then
    begin
      mChanged := True;
      mServices.Logger.Info(Format('Einstellungen des Editors für %s aus workspace/configuration übernommen',
        [FolderLabel(AFolders[mIndex])]));
    end
    else
    begin
      mServices.Logger.Info(Format('Einstellungen des Editors für %s unverändert (workspace/configuration)',
        [FolderLabel(AFolders[mIndex])]));
    end;
  end;
  if mChanged then
  begin
    mSettings.ApplyEditorSettings;
  end;
end;

end.
