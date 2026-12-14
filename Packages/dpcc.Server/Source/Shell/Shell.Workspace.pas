unit Shell.Workspace;

// Host-Rolle Shell: ein Ordner des Arbeitsbereichs mit eigener
// dpcc.json, eigenem Projekt und eigenem Indexaufbau. Alle Ordner
// schreiben in denselben Symbolindex, damit Navigation und Suche über
// Ordnergrenzen funktionieren.
// Projektgruppe (#648): Je Projekt der Gruppe ein Arbeitsbereich mit fest
// vorgegebener Projektdatei (Setup.ProjectFile); mehrere können denselben Ordner
// haben. Der gemeinsame Scheduler ordnet ihre Aufbauten. Kommt ein Package-Projekt
// später dazu, lädt RefreshPackages ein Package neu, damit seine requires es sehen.
// Die Teile stehen in eigenen Units: Vorgaben und Ereignisse (Setup), Stand des
// geladenen Projekts (State), Projektwahl (Build), Index-Cache (Cache), Laden
// (Loader), Indexauftrag (Requests) und Aufbau (Indexing).

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.Configuration,
  dpcc.Common.Index.Contract,
  Shell.Workspace.Setup,
  Shell.Workspace.State,
  Shell.Workspace.Build,
  Shell.Workspace.Cache,
  Shell.Workspace.Indexing;

type
  TShellWorkspace = class
  private
    FRoot: string;
    FName: string;
    FLogger: ILogger;
    FConfiguration: TLspConfiguration;
    FSetup: TShellWorkspaceSetup;
    FEvents: TShellWorkspaceEvents;
    FState: TShellProjectState;
    FBuild: TShellBuildChoice;
    FCache: TShellWorkspaceCache;
    FIndexing: TShellWorkspaceIndexing;
    procedure SettingsChanged(const ASettings: TServerSettings);
    procedure StartIndex(const ASettings: TServerSettings);
  public
    constructor Create(const ARoot, AName: string; const AServices: TShellWorkspaceServices);
    destructor Destroy; override;
    /// <summary>Liest dpcc.json des Ordners und startet den Indexaufbau.</summary>
    procedure Load; overload;
    /// <summary>Wie Load, mit der globalen settings.json AGlobalSettings; der Index startet nur einmal.</summary>
    procedure Load(const AGlobalSettings: string); overload;
    /// <summary>Wie Load, mit globaler settings.json und Editor-Ebene: Der Index startet nur einmal, und die erste
    /// Suchkette kennt schon alle Ebenen.</summary>
    procedure Load(const AGlobalSettings, AEditorSettings: string); overload;
    /// <summary>Lädt das Projekt neu, auch wenn sich die Einstellungen nicht geändert haben.</summary>
    procedure Reload;
    /// <summary>Baut den Index ohne Cache neu auf (Befehl „Index neu aufbauen“, #49).</summary>
    procedure Rebuild;
    /// <summary>Hält den Indexaufbau an.</summary>
    procedure Stop;
    /// <summary>Hält den Aufbau an und gibt die Sperre des eigenen Caches frei, damit „Index löschen“ (#492)
    /// ihn entfernen kann; Rebuild sperrt ihn wieder.</summary>
    procedure ReleaseCache;
    function EnsureUnit(const AUnitName: string): Boolean;
    /// <summary>Vergisst die Units, die EnsureUnit nicht gefunden hat. Threadsicher.</summary>
    procedure ForgetFailedUnits;
    /// <summary>Ein Package-Projekt ist zur Gruppe gekommen: Ist das eigene Projekt ein Package, lädt es neu, damit
    /// seine requires das neue Package sehen. Der Aufbau startet nur, wenn sich dabei die Dateien ändern. Nur im
    /// Thread der Nachrichtenschleife.</summary>
    procedure RefreshPackages;
    /// <summary>Unit-Suche des Projekts (Reihenfolge des Compilers, L2) als Rückruf; nil ohne Aufbau. Threadsicher;
    /// der Rückruf hält seinen Resolver selbst.</summary>
    function UnitFileResolver: TUnitFileResolver;
    /// <summary>Ordner außerhalb des Projektordners, deren Stände der Server selbst prüft (L2). Threadsicher.
    /// </summary>
    function ScanFolders: TArray<string>;
    /// <summary>Der gemeinsame Symbolindex (L2: Prüfung der Ordner).</summary>
    function IndexStatusIndex: ISymbolIndex;
    function ApplyChanges(const AChanges: TArray<TFileChange>): Integer;
    function ApplyText(const AFileName, AText: string): Boolean;
    /// <summary>Fortschritt des laufenden Indexaufbaus in Prozent; -1, wenn keiner läuft (#647).</summary>
    function IndexLoading: Integer;
    /// <summary>Projekt aus der Gruppe, das mit index.projectGroup = false noch wartet: jetzt indizieren.</summary>
    procedure Activate;
    property Root: string read FRoot;
    property Name: string read FName;
    property Configuration: TLspConfiguration read FConfiguration;
    /// <summary>Vorgaben, vor Load zu setzen (Projektgruppe, Cache-Ordner, IDE-Projekte, Projektwahl …).</summary>
    property Setup: TShellWorkspaceSetup read FSetup;
    property Events: TShellWorkspaceEvents read FEvents;
    /// <summary>Stand des geladenen Projekts: Projekt, Symbole, Namespaces, Dateien, Unit-Suche. Threadsicher.
    /// </summary>
    property State: TShellProjectState read FState;
    /// <summary>Eigener Index-Cache und die daran angemeldeten Prozesse (#62).</summary>
    property Cache: TShellWorkspaceCache read FCache;
  end;

  TShellWorkspaces = class
  public
    /// <summary>Arbeitsbereich zu einer Datei: AFound, sonst bei genau einem Arbeitsbereich dieser,
    /// sonst nil. Eine Regel für alle Einstellungs- und Pfadabfragen des Servers.</summary>
    class function Choose(AFound: TShellWorkspace; const AAll: TList<TShellWorkspace>): TShellWorkspace; static;
  end;

implementation

uses
  System.Classes,
  dpcc.Common.Documents.FileEncoding,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Index.Scheduler,
  Shell.Bootstrap,
  Shell.Workspace.Loader,
  dpcc.Text.LogMarks;

/// <summary>Teile für den Indexaufbau eines Arbeitsbereichs.</summary>
function IndexingParts(const ARoot, AName: string; const AServices: TShellWorkspaceServices;
  ASetup: TShellWorkspaceSetup; AEvents: TShellWorkspaceEvents; AState: TShellProjectState): TShellIndexingParts;
begin
  Result.Name := AName;
  Result.Root := ARoot;
  Result.Logger := AServices.Logger;
  Result.Transport := AServices.Transport;
  Result.Index := AServices.Index;
  Result.ProgressToken := AServices.ProgressToken;
  Result.Setup := ASetup;
  Result.Events := AEvents;
  Result.State := AState;
  Result.Cache := nil;
end;

{ TShellWorkspace }

constructor TShellWorkspace.Create(const ARoot, AName: string; const AServices: TShellWorkspaceServices);
var
  mParts: TShellIndexingParts;
begin
  inherited Create;
  FRoot := ARoot;
  FName := AName;
  FLogger := AServices.Logger;
  FSetup := TShellWorkspaceSetup.Create;
  FEvents := TShellWorkspaceEvents.Create;
  FState := TShellProjectState.Create(FSetup);
  FBuild := TShellBuildChoice.Create(AName, AServices.Logger, FSetup);
  FCache := TShellWorkspaceCache.Create(AName, AServices.Logger, FSetup, FEvents);
  mParts := IndexingParts(ARoot, AName, AServices, FSetup, FEvents, FState);
  mParts.Cache := FCache;
  FIndexing := TShellWorkspaceIndexing.Create(mParts);
  FConfiguration := TLspConfiguration.Create(AServices.Store, AServices.Transport,
    function(const AFileName: string; out AText: string): Boolean
    begin
      Result := TShellBootstrap.ReadSourceText(AFileName, AText);
    end);
  FConfiguration.OnChanged :=
    procedure(const ASettings: TServerSettings)
    begin
      SettingsChanged(ASettings);
    end;
end;

destructor TShellWorkspace.Destroy;
begin
  if FRoot <> '' then
  begin
    TFileEncodingDefaults.RemoveFolder(FRoot);
  end;
  // Zuerst der Aufbau: Seine Rückrufe erreichen Zustand, Cache und Ereignisse.
  FIndexing.Free;
  FCache.Free;
  FConfiguration.Free;
  FBuild.Free;
  FState.Free;
  FEvents.Free;
  FSetup.Free;
  FLogger := nil;
  inherited;
end;

procedure TShellWorkspace.SettingsChanged(const ASettings: TServerSettings);
begin
  FLogger.Info(Format('Einstellungen für %s: Delphi %s, Projekt %s, %d Regeleinstellungen, %d Ausschlüsse',
    [TLogMarks.Name(FName), ASettings.DelphiVersion, TLogMarks.Path(ASettings.Project), Length(ASettings.Rules),
      Length(ASettings.Exclude)]));
  // Vorgabe-Kodierung (#121) gilt für alle Lese- und Schreibpfade unter diesem Ordner.
  if FRoot <> '' then
  begin
    TFileEncodingDefaults.SetFolder(FRoot, ASettings.DefaultEncoding);
  end;
  // Der Index ist gemeinsam; bei mehreren Ordnern gilt das zuletzt gelesene Budget.
  FIndexing.Index.SetBudget(Int64(ASettings.MemoryBudgetMb) * 1024 * 1024);
  FEvents.SettingsChanged(ASettings);
  StartIndex(ASettings);
end;

procedure TShellWorkspace.StartIndex(const ASettings: TServerSettings);
var
  mLoader: TShellProjectLoader;
  mProjectFile: string;
  mLoaded: TShellLoadedProject;
  mLoadedOk, mDescribed: Boolean;
begin
  // Mit index.projectGroup = false nur das Projekt der geöffneten Datei (#648).
  if FSetup.Deferred and not FSetup.Activated and not ASettings.IndexProjectGroup then
  begin
    FLogger.Info(Format('%s: index.projectGroup ist aus; indiziert wird, sobald eine Datei des Projekts offen ist',
      [TLogMarks.Name(FName)]));
    FState.WithoutProject := True;
    Exit;
  end;
  mLoader := TShellProjectLoader.Create(FName, FRoot, FLogger, FSetup, FBuild);
  try
    // E3.2: Relative Pfade der Projektbeschreibung gelten ab dem Ordner der dpcc.json (auch über dem Arbeitsbereich).
    mLoader.ConfigRoot := FConfiguration.ConfigRoot;
    mProjectFile := mLoader.FindProjectFile(ASettings);
    // E3.2: Ohne .dproj beschreibt dpcc.json das Projekt (nur fremde Clients).
    mDescribed := (mProjectFile = '') and mLoader.Describes(ASettings);
    // Ohne Projekt indiziert dieser Arbeitsbereich nichts; Prüfungen sollen dann nicht auf ihn warten. Sonst liefen
    // die indexabhängigen Regeln in einem Ordner ohne Projekt nie (#1220). L2: Der Ordner einer losen Datei gilt
    // ohne Projekt als Suchpfad.
    FState.WithoutProject := (mProjectFile = '') and not FSetup.LooseFolder and not mDescribed;
    if mDescribed then
    begin
      mLoadedOk := mLoader.LoadDescribed(ASettings, mLoaded);
    end
    else if (mProjectFile = '') and FSetup.LooseFolder then
    begin
      mLoadedOk := mLoader.LoadLoose(ASettings, mLoaded);
    end
    else
    begin
      mLoadedOk := not FState.WithoutProject and mLoader.Load(mProjectFile, ASettings, mLoaded);
      // E3.2: Eine .dproj, die sich nicht lesen lässt, ist keine gültige; dann gilt die Beschreibung.
      if not mLoadedOk and (mProjectFile <> '') and mLoader.Describes(ASettings) then
      begin
        mLoadedOk := mLoader.LoadDescribed(ASettings, mLoaded);
      end;
    end;
  finally
    mLoader.Free;
  end;
  if not mLoadedOk then
  begin
    Exit;
  end;
  FEvents.Names(mLoaded.Names);
  FState.SetProject(mLoaded.Project, mLoaded.Install);
  if FIndexing.Start(mLoaded, ASettings) then
  begin
    FEvents.ProjectLoaded;
  end;
end;

procedure TShellWorkspace.Load;
begin
  FConfiguration.LoadWorkspace(FRoot);
end;

procedure TShellWorkspace.Load(const AGlobalSettings: string);
begin
  FConfiguration.LoadWorkspace(FRoot, AGlobalSettings);
end;

procedure TShellWorkspace.Load(const AGlobalSettings, AEditorSettings: string);
begin
  FConfiguration.LoadWorkspace(FRoot, AGlobalSettings, AEditorSettings);
end;

procedure TShellWorkspace.Reload;
begin
  // StartIndex ändert Zustand ohne Sperre: Andere Threads stellen Reload über TJsonRpcConnection.Queue
  // in die Schleife.
  if (FSetup.LoopThreadId <> 0) and (TThread.Current.ThreadID <> FSetup.LoopThreadId) then
  begin
    raise EInvalidOpException.Create('Reload nur im Thread der Nachrichtenschleife');
  end;
  FIndexing.Forget;
  StartIndex(FConfiguration.Settings);
end;

procedure TShellWorkspace.Rebuild;
begin
  FIndexing.DiscardNext;
  Reload;
end;

procedure TShellWorkspace.Stop;
begin
  FIndexing.Stop;
end;

procedure TShellWorkspace.ReleaseCache;
begin
  FIndexing.Stop;
  FCache.Release;
end;

function TShellWorkspace.EnsureUnit(const AUnitName: string): Boolean;
begin
  Result := FIndexing.EnsureUnit(AUnitName);
end;

procedure TShellWorkspace.ForgetFailedUnits;
begin
  FIndexing.ForgetFailedUnits;
end;

procedure TShellWorkspace.RefreshPackages;
var
  mProject: TProjectInfo;
begin
  // Nur Packages haben requires; ohne geladenes Projekt (noch nicht geladen, zurückgestellt) nichts zu tun.
  if not FState.Project(mProject) or not SameText(ExtractFileExt(mProject.MainSource), '.dpk') then
  begin
    Exit;
  end;
  if (FSetup.LoopThreadId <> 0) and (TThread.Current.ThreadID <> FSetup.LoopThreadId) then
  begin
    raise EInvalidOpException.Create('RefreshPackages nur im Thread der Nachrichtenschleife');
  end;
  // Ohne Forget: Gleiche Dateien starten keinen neuen Aufbau.
  StartIndex(FConfiguration.Settings);
end;

function TShellWorkspace.UnitFileResolver: TUnitFileResolver;
begin
  Result := FIndexing.UnitFileResolver();
end;

function TShellWorkspace.ScanFolders: TArray<string>;
begin
  Result := FIndexing.ScanFolders;
end;

function TShellWorkspace.IndexStatusIndex: ISymbolIndex;
begin
  Result := FIndexing.Index;
end;

function TShellWorkspace.ApplyText(const AFileName, AText: string): Boolean;
begin
  Result := FIndexing.ApplyText(AFileName, AText);
end;

function TShellWorkspace.ApplyChanges(const AChanges: TArray<TFileChange>): Integer;
begin
  Result := FIndexing.ApplyChanges(AChanges);
end;

function TShellWorkspace.IndexLoading: Integer;
begin
  Result := FIndexing.Loading;
end;

procedure TShellWorkspace.Activate;
begin
  if not FSetup.Deferred or FSetup.Activated then
  begin
    Exit;
  end;
  FSetup.Activated := True;
  // Mit index.projectGroup = true ist der Arbeitsbereich schon indiziert.
  if FConfiguration.Settings.IndexProjectGroup then
  begin
    Exit;
  end;
  FLogger.Info(Format('%s: Datei des Projekts geöffnet, Index wird aufgebaut', [TLogMarks.Name(FName)]));
  Reload;
end;

{ TShellWorkspaces }

class function TShellWorkspaces.Choose(AFound: TShellWorkspace; const AAll: TList<TShellWorkspace>): TShellWorkspace;
begin
  Result := AFound;
  if (Result = nil) and (AAll <> nil) and (AAll.Count = 1) then
  begin
    Result := AAll[0];
  end;
end;

end.
