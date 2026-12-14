unit Shell.Composition.Workspaces;

// Internals-Rolle Shell: Register der Arbeitsbereiche des Servers. Hält die Liste, ihre Sperre, die Nutzer
// außerhalb der Sperre (EnsureUnit), die Projekte der Projektgruppen und die gewählten Projekte je Datei. Anlegen,
// Laden und Verdrahten der Arbeitsbereiche bleibt in der Komposition. Den Vorrat der Projekte für projektweite
// Prüfregeln (#1102) gibt es seit Rückbau R3 (K13) nicht mehr.
// Sprung in ein anderes Package: PackageFolders nennt die Ordner aller gemeldeten Projekte, auch derer, deren
// Arbeitsbereich noch nicht angelegt ist (NoteProjects vor dem Anlegen); sonst sah das zuerst angelegte, aktive
// Projekt die .dpk seiner requires nie.
// G1/G2 (E7): Ein gemeldeter Ordner ohne Projekt, der einem abgeleiteten Ordner mit Projekt Platz gemacht hat
// (TShellWorkspaceSetup.GivesWay), bekommt eine Datei nach dem Ordner nur, wenn kein anderer Arbeitsbereich sie
// enthält.

interface

uses
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  Shell.Workspace,
  Shell.Composition.Contract;

type
  /// <summary>Gemerktes Projekt zu einem Ursprung (Ordner oder Projektgruppe), leer ohne Wahl.</summary>
  TShellRegistrySelectedFunc = reference to function(const AOrigin: string): string;
  /// <summary>In der IDE aktives Projekt, leer ohne.</summary>
  TShellRegistryActiveFunc = reference to function: string;

  /// <summary>Was das Register von der Komposition braucht.</summary>
  TShellWorkspaceRegistryServices = record
    Logger: ILogger;
    SelectedProject: TShellRegistrySelectedFunc;
    ActiveProject: TShellRegistryActiveFunc;
  end;

  /// <summary>Arbeitsbereiche des Servers. Ändern nur im Thread der Nachrichtenschleife unter Lock, weil
  /// Anfrage-Threads lesen; Items, WorkspaceOf, Pick, IsLibrarySource, Hold und Touch nur unter Lock.</summary>
  TShellWorkspaceRegistry = class
  private
    FServices: TShellWorkspaceRegistryServices;
    FItems: TObjectList<TShellWorkspace>;
    FLock: TObject;
    /// <summary>Je Arbeitsbereich die Anfragen, die ihn außerhalb der Sperre nutzen; ein entfernter wird erst
    /// freigegeben, wenn er hier fehlt.</summary>
    FUsers: TDictionary<TShellWorkspace, Integer>;
    /// <summary>Zuletzt gewähltes Projekt je Datei, die zu mehreren Projekten gehört (#46), fürs Log.</summary>
    FChoices: TDictionary<string, string>;
    /// <summary>Projekte aller gemeldeten Projektgruppen, schon bevor ihre Arbeitsbereiche geladen sind.</summary>
    FGroupProjectFiles: TArray<string>;
    function FolderWorkspace(const AFileName: string): TShellWorkspace;
    function ChooseProject(const AFileName: string; const ACandidates: TArray<TShellWorkspace>): TShellWorkspace;
    function PreferredProject(const ACandidates: TArray<TShellWorkspace>; out AReason: string): TShellWorkspace;
    procedure LogChoice(const AFileName: string; ACount: Integer; AChosen: TShellWorkspace; const AReason: string);
    /// <summary>Hängt die noch nicht gemerkten Projekte aus AProjects an FGroupProjectFiles; unter der Sperre.
    /// </summary>
    procedure AddKnown(const AProjects: TArray<string>);
  public
    constructor Create(const AServices: TShellWorkspaceRegistryServices);
    destructor Destroy; override;
    /// <summary>Gibt die Arbeitsbereiche frei; Sperre und Nutzer bleiben bis Destroy, weil deren Index-Threads
    /// beim Beenden noch melden.</summary>
    procedure FreeWorkspaces;
    /// <summary>Nimmt einen Arbeitsbereich auf (unter der Sperre).</summary>
    procedure Add(AWorkspace: TShellWorkspace);
    /// <summary>Merkt die Projekte einer Gruppe; True, wenn schon Arbeitsbereiche bestehen.</summary>
    function AddGroupProjects(const AProjects: TArray<string>): Boolean;
    /// <summary>Merkt Projekte, die gleich angelegt werden (alle Einträge einer Meldung des Clients), damit schon das
    /// erste die Ordner der übrigen kennt (PackageFolders).</summary>
    procedure NoteProjects(const AProjects: TArray<string>);
    function HasProject(const AProjectFile: string): Boolean;
    /// <summary>Projekte der Gruppen und aller Arbeitsbereiche (uses-unit-not-found).</summary>
    function GroupProjectFiles: TArray<string>;
    /// <summary>Ordner aller Projekte ohne Doppelte, auch der gemerkten ohne Arbeitsbereich, für requires-Packages
    /// als Quelle (#46).</summary>
    function PackageFolders: TArray<string>;
    /// <summary>Alle Arbeitsbereiche vergessen die Units, die EnsureUnit nicht gefunden hat (ein Projekt kam dazu
    /// oder ist fertig indiziert). Jeder Thread; die Arbeitsbereiche nutzt es außerhalb der Sperre.</summary>
    procedure ForgetFailedUnits;
    /// <summary>Nimmt alle Arbeitsbereiche des Ursprungs heraus, ohne sie freizugeben.</summary>
    function Extract(const AOrigin: string; out ARemaining: TArray<TShellWorkspace>): TArray<TShellWorkspace>;
    /// <summary>Gibt einen herausgenommenen Arbeitsbereich frei, sobald keine Anfrage ihn mehr nutzt.</summary>
    procedure FreeWhenUnused(AWorkspace: TShellWorkspace);
    /// <summary>Wartet, bis kein Nutzer außerhalb der Sperre (Hold, HoldAll) einen herausgenommenen Arbeitsbereich
    /// mehr hält.</summary>
    procedure WaitUnused(AWorkspace: TShellWorkspace);
    /// <summary>Arbeitsbereich, zu dem die Datei gehört, oder nil.</summary>
    function WorkspaceOf(const AFileName: string): TShellWorkspace;
    /// <summary>Arbeitsbereich zur Datei, ohne passenden der einzige.</summary>
    function Pick(const AFileName: string): TShellWorkspace;
    function IsSelected(AWorkspace: TShellWorkspace): Boolean;
    /// <summary>Datei liegt in keinem Projekt, aber in der Bibliothek (diagnostics.librarySources).</summary>
    function IsLibrarySource(const AFileName: string): Boolean;
    /// <summary>Meldet Nutzer außerhalb der Sperre an; Release meldet sie (unter der Sperre) ab.</summary>
    procedure Hold(const AWorkspaces: TArray<TShellWorkspace>);
    procedure Release(const AWorkspaces: TArray<TShellWorkspace>);
    /// <summary>Alle Arbeitsbereiche, je als Nutzer angemeldet: Kopie und Anmeldung in einem Schritt unter der
    /// Sperre, für Arbeit außerhalb der Sperre in jedem Thread. Bis Release gibt FreeWhenUnused keinen davon frei.
    /// Leer nach FreeWorkspaces.</summary>
    function HoldAll: TArray<TShellWorkspace>;
    /// <summary>Höchster Ladefortschritt aller Indexe, -1 ohne Aufbau.</summary>
    function IndexLoading: Integer;
    /// <summary>Ein Projekt wird noch indiziert.</summary>
    function ProjectIndexPending: Boolean;
    /// <summary>Ruft AVisit mit allen Arbeitsbereichen unter der Sperre auf.</summary>
    procedure Visit(const AVisit: TShellWorkspacesProc);
    property Lock: TObject read FLock;
    property Items: TObjectList<TShellWorkspace> read FItems;
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  System.StrUtils,
  dpcc.Common.Lsp.WorkspaceFolders,
  dpcc.Common.Rules.LibrarySources,
  dpcc.Text.LogMarks;

const
  cWaitForever = Cardinal($FFFFFFFF);

constructor TShellWorkspaceRegistry.Create(const AServices: TShellWorkspaceRegistryServices);
begin
  inherited Create;
  FServices := AServices;
  FItems := TObjectList<TShellWorkspace>.Create(True);
  FLock := TObject.Create;
  FUsers := TDictionary<TShellWorkspace, Integer>.Create;
  FChoices := TDictionary<string, string>.Create;
end;

destructor TShellWorkspaceRegistry.Destroy;
begin
  FreeWorkspaces;
  FChoices.Free;
  FUsers.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure TShellWorkspaceRegistry.FreeWorkspaces;
begin
  // Nicht FreeAndNil: Index-Threads der Arbeitsbereiche melden beim Beenden und lesen dabei die Liste.
  FItems.Free;
  FItems := nil;
end;

procedure TShellWorkspaceRegistry.Add(AWorkspace: TShellWorkspace);
begin
  System.TMonitor.Enter(FLock);
  try
    FItems.Add(AWorkspace);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TShellWorkspaceRegistry.AddGroupProjects(const AProjects: TArray<string>): Boolean;
begin
  System.TMonitor.Enter(FLock);
  try
    Result := FItems.Count > 0;
    AddKnown(AProjects);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TShellWorkspaceRegistry.AddKnown(const AProjects: TArray<string>);
var
  mProject: string;
begin
  for mProject in AProjects do
  begin
    if (mProject <> '') and (IndexText(mProject, FGroupProjectFiles) < 0) then
    begin
      FGroupProjectFiles := FGroupProjectFiles + [mProject];
    end;
  end;
end;

procedure TShellWorkspaceRegistry.NoteProjects(const AProjects: TArray<string>);
begin
  System.TMonitor.Enter(FLock);
  try
    AddKnown(AProjects);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TShellWorkspaceRegistry.HasProject(const AProjectFile: string): Boolean;
var
  mExisting: TShellWorkspace;
begin
  Result := False;
  System.TMonitor.Enter(FLock);
  try
    for mExisting in FItems do
    begin
      if SameText(mExisting.Setup.ProjectFile, AProjectFile) then
      begin
        Exit(True);
      end;
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TShellWorkspaceRegistry.GroupProjectFiles: TArray<string>;
var
  mOther: TShellWorkspace;
begin
  System.TMonitor.Enter(FLock);
  try
    // Auch Projekte, deren Arbeitsbereich erst nach diesem entsteht: Die Unit-Suche wird beim Laden gebaut.
    Result := FGroupProjectFiles;
    for mOther in FItems do
    begin
      if mOther.Setup.ProjectFile <> '' then
      begin
        Result := Result + [mOther.Setup.ProjectFile];
      end;
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

/// <summary>Hängt den Ordner von AProjectFile an AFolders, wenn er dort noch fehlt.</summary>
procedure AddFolderOf(const AProjectFile: string; var AFolders: TArray<string>);
var
  mFolder: string;
begin
  if AProjectFile = '' then
  begin
    Exit;
  end;
  mFolder := ExtractFileDir(AProjectFile);
  if (mFolder <> '') and (IndexText(mFolder, AFolders) < 0) then
  begin
    AFolders := AFolders + [mFolder];
  end;
end;

function TShellWorkspaceRegistry.PackageFolders: TArray<string>;
var
  mOther: TShellWorkspace;
  mProject: string;
begin
  Result := nil;
  System.TMonitor.Enter(FLock);
  try
    // Erst die angelegten, dann die gemerkten: Die Projekte einer Meldung entstehen nacheinander, und das erste (das
    // aktive) indiziert sofort; ohne die gemerkten fände es die .dpk seiner requires nicht.
    for mOther in FItems do
    begin
      AddFolderOf(mOther.Setup.ProjectFile, Result);
    end;
    for mProject in FGroupProjectFiles do
    begin
      AddFolderOf(mProject, Result);
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TShellWorkspaceRegistry.ForgetFailedUnits;
var
  mTargets: TArray<TShellWorkspace>;
  mWorkspace: TShellWorkspace;
begin
  mTargets := HoldAll;
  try
    for mWorkspace in mTargets do
    begin
      mWorkspace.ForgetFailedUnits;
    end;
  finally
    Release(mTargets);
  end;
end;

function TShellWorkspaceRegistry.Extract(const AOrigin: string;
  out ARemaining: TArray<TShellWorkspace>): TArray<TShellWorkspace>;
var
  mIndex: Integer;
begin
  Result := nil;
  System.TMonitor.Enter(FLock);
  try
    for mIndex := FItems.Count - 1 downto 0 do
    begin
      if SameText(FItems[mIndex].Setup.Origin, AOrigin) then
      begin
        Result := Result + [FItems.Extract(FItems[mIndex])];
      end;
    end;
    ARemaining := FItems.ToArray;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TShellWorkspaceRegistry.FreeWhenUnused(AWorkspace: TShellWorkspace);
begin
  WaitUnused(AWorkspace);
  AWorkspace.Free;
end;

procedure TShellWorkspaceRegistry.WaitUnused(AWorkspace: TShellWorkspace);
begin
  // Bis keine Anfrage ihn mehr außerhalb der Sperre nutzt (EnsureUnit, Übernahme nach der Tipp-Pause). Neue
  // sehen ihn nicht mehr, das Warten endet also.
  System.TMonitor.Enter(FLock);
  try
    while FUsers.ContainsKey(AWorkspace) do
    begin
      System.TMonitor.Wait(FLock, cWaitForever);
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

/// <summary>Arbeitsbereich mit der Projektdatei AFileName oder nil.</summary>
function ProjectFileWorkspace(const AItems: TObjectList<TShellWorkspace>; const AFileName: string): TShellWorkspace;
var
  mWorkspace: TShellWorkspace;
begin
  Result := nil;
  for mWorkspace in AItems do
  begin
    if SameText(mWorkspace.State.ProjectFileName, AFileName) then
    begin
      Exit(mWorkspace);
    end;
  end;
end;

/// <summary>G1/G2: Hat AWorkspace (gemeldet, ohne Projekt) einem abgeleiteten Ordner Platz gemacht?</summary>
function GivesWay(AWorkspace: TShellWorkspace): Boolean;
begin
  Result := AWorkspace.Setup.GivesWay and AWorkspace.State.WithoutProject;
end;

/// <summary>Der Arbeitsbereich aus AItems mit dem längsten Ordner über AFileName; mit ASkipGivingWay ohne die, die
/// Platz gemacht haben. nil ohne Treffer.</summary>
function InnermostFolder(const AItems: TList<TShellWorkspace>; const AFileName: string;
  ASkipGivingWay: Boolean): TShellWorkspace;
var
  mFolders: TArray<TWorkspaceFolder>;
  mCandidates: TArray<TShellWorkspace>;
  mWorkspace: TShellWorkspace;
  mIndex: Integer;
begin
  mFolders := nil;
  mCandidates := nil;
  for mWorkspace in AItems do
  begin
    if not ASkipGivingWay or not GivesWay(mWorkspace) then
    begin
      mFolders := mFolders + [TWorkspaceFolder.Create(mWorkspace.Root, mWorkspace.Name)];
      mCandidates := mCandidates + [mWorkspace];
    end;
  end;
  mIndex := TLspWorkspaceFolders.FolderOf(mFolders, AFileName);
  Result := nil;
  if mIndex >= 0 then
  begin
    Result := mCandidates[mIndex];
  end;
end;

function TShellWorkspaceRegistry.FolderWorkspace(const AFileName: string): TShellWorkspace;
var
  mWorkspace: TShellWorkspace;
begin
  // G1/G2: Ein gemeldeter Ordner ohne Projekt, der einem abgeleiteten Ordner Platz gemacht hat, kommt nur zum Zug,
  // wenn kein anderer die Datei enthält (Ordner darunter: der abgeleitete liegt darüber).
  for mWorkspace in FItems do
  begin
    if GivesWay(mWorkspace) then
    begin
      Result := InnermostFolder(FItems, AFileName, True);
      if Result <> nil then
      begin
        Exit;
      end;
      Break;
    end;
  end;
  Result := InnermostFolder(FItems, AFileName, False);
end;

function TShellWorkspaceRegistry.WorkspaceOf(const AFileName: string): TShellWorkspace;
var
  mWorkspace: TShellWorkspace;
  mCandidates: TArray<TShellWorkspace>;
begin
  // Die .dproj gehört zu ihrem eigenen Projekt (#46), auch wenn mehrere im selben Ordner liegen.
  if SameText(ExtractFileExt(AFileName), '.dproj') then
  begin
    Result := ProjectFileWorkspace(FItems, AFileName);
    if Result <> nil then
    begin
      Exit;
    end;
  end;
  // Zuerst das Projekt, das die Datei enthält (#648); mehrere Projekte können im selben Ordner liegen,
  // und eine Unit kann in mehreren Projekten der Gruppe stehen (#46).
  mCandidates := nil;
  for mWorkspace in FItems do
  begin
    if mWorkspace.State.ContainsFile(AFileName) then
    begin
      mCandidates := mCandidates + [mWorkspace];
    end;
  end;
  case Length(mCandidates) of
    0:
      Result := FolderWorkspace(AFileName);
    1:
      Result := mCandidates[0];
  else
    Result := ChooseProject(AFileName, mCandidates);
  end;
end;

function TShellWorkspaceRegistry.IsSelected(AWorkspace: TShellWorkspace): Boolean;
var
  mSelected: string;
begin
  mSelected := FServices.SelectedProject(AWorkspace.Setup.Origin);
  Result := (mSelected <> '') and SameText(mSelected, AWorkspace.State.ProjectFileName);
end;

function TShellWorkspaceRegistry.PreferredProject(const ACandidates: TArray<TShellWorkspace>;
  out AReason: string): TShellWorkspace;
var
  mWorkspace: TShellWorkspace;
  mActive: string;
begin
  for mWorkspace in ACandidates do
  begin
    if IsSelected(mWorkspace) then
    begin
      AReason := 'ausgewählt';
      Exit(mWorkspace);
    end;
  end;
  mActive := FServices.ActiveProject();
  if mActive <> '' then
  begin
    for mWorkspace in ACandidates do
    begin
      if SameText(mWorkspace.State.ProjectFileName, mActive) then
      begin
        AReason := 'aktiv in der IDE';
        Exit(mWorkspace);
      end;
    end;
  end;
  AReason := 'erstes der Gruppe';
  Result := ACandidates[0];
end;

procedure TShellWorkspaceRegistry.LogChoice(const AFileName: string; ACount: Integer; AChosen: TShellWorkspace;
  const AReason: string);
var
  mKnown: string;
begin
  // Nur Wechsel ins Log, nicht jede Anfrage.
  if not FChoices.TryGetValue(AnsiUpperCase(AFileName), mKnown) or not SameText(mKnown, AChosen.Name) then
  begin
    FChoices.AddOrSetValue(AnsiUpperCase(AFileName), AChosen.Name);
    FServices.Logger.Info(Format('%s gehört zu %d Projekten; es gilt %s (%s)',
      [TLogMarks.Path(ExtractFileName(AFileName)), ACount,
      TLogMarks.Name(AChosen.Name), TLogMarks.Text(AReason)]));
  end;
end;

function TShellWorkspaceRegistry.ChooseProject(const AFileName: string;
  const ACandidates: TArray<TShellWorkspace>): TShellWorkspace;
var
  mReason: string;
begin
  Result := PreferredProject(ACandidates, mReason);
  LogChoice(AFileName, Length(ACandidates), Result, mReason);
end;

function TShellWorkspaceRegistry.Pick(const AFileName: string): TShellWorkspace;
begin
  Result := TShellWorkspaces.Choose(WorkspaceOf(AFileName), FItems);
end;

function TShellWorkspaceRegistry.IsLibrarySource(const AFileName: string): Boolean;
var
  mWorkspace: TShellWorkspace;
  mRoots, mProjectRoots: TArray<string>;
begin
  mRoots := nil;
  mProjectRoots := nil;
  for mWorkspace in FItems do
  begin
    if mWorkspace.State.ContainsFile(AFileName) then
    begin
      Exit(False);
    end;
    mProjectRoots := mProjectRoots + [mWorkspace.Root];
    if mWorkspace.State.BdsRoot <> '' then
    begin
      mRoots := mRoots + [mWorkspace.State.BdsRoot];
    end;
    mRoots := mRoots + mWorkspace.State.Install.LibraryPaths;
  end;
  Result := TLibrarySources.Create(mRoots, mProjectRoots).IsLibraryFile(AFileName);
end;

procedure TShellWorkspaceRegistry.Hold(const AWorkspaces: TArray<TShellWorkspace>);
var
  mWorkspace: TShellWorkspace;
  mUsers: Integer;
begin
  for mWorkspace in AWorkspaces do
  begin
    if FUsers.TryGetValue(mWorkspace, mUsers) then
    begin
      FUsers[mWorkspace] := mUsers + 1;
    end
    else
    begin
      FUsers.Add(mWorkspace, 1);
    end;
  end;
end;

function TShellWorkspaceRegistry.HoldAll: TArray<TShellWorkspace>;
begin
  Result := nil;
  System.TMonitor.Enter(FLock);
  try
    // Nach FreeWorkspaces (Beenden) gibt es keine mehr.
    if FItems <> nil then
    begin
      Result := FItems.ToArray;
      Hold(Result);
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TShellWorkspaceRegistry.Release(const AWorkspaces: TArray<TShellWorkspace>);
var
  mWorkspace: TShellWorkspace;
  mUsers: Integer;
begin
  System.TMonitor.Enter(FLock);
  try
    for mWorkspace in AWorkspaces do
    begin
      mUsers := FUsers[mWorkspace] - 1;
      if mUsers = 0 then
      begin
        FUsers.Remove(mWorkspace);
      end
      else
      begin
        FUsers[mWorkspace] := mUsers;
      end;
    end;
    System.TMonitor.PulseAll(FLock);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TShellWorkspaceRegistry.IndexLoading: Integer;
var
  mWorkspace: TShellWorkspace;
begin
  Result := -1;
  System.TMonitor.Enter(FLock);
  try
    for mWorkspace in FItems do
    begin
      Result := Max(Result, mWorkspace.IndexLoading);
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

function TShellWorkspaceRegistry.ProjectIndexPending: Boolean;
var
  mWorkspace: TShellWorkspace;
begin
  Result := False;
  System.TMonitor.Enter(FLock);
  try
    for mWorkspace in FItems do
    begin
      if mWorkspace.State.ProjectPending then
      begin
        Exit(True);
      end;
    end;
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TShellWorkspaceRegistry.Visit(const AVisit: TShellWorkspacesProc);
begin
  System.TMonitor.Enter(FLock);
  try
    AVisit(FItems.ToArray);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

end.
