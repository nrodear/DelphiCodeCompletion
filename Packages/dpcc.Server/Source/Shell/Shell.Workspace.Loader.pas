unit Shell.Workspace.Loader;

// Internals-Rolle Shell: Projekt eines Arbeitsbereichs laden. Projektdatei finden (#648), Delphi-Version und
// Installation wählen (#47, #1321), die .dproj mit Konfiguration und Plattform lesen (#46) und den
// Projektkontext der IDE anwenden (#396, #615).
// Suchkette der Projektdatei je Arbeitsbereichsordner (E3.1): feste Datei (Projektgruppe, Eintrag des Plugins) →
// "projectFile" aus den Einstellungen des Editors (relativ zum Ordner oder absolut; fehlt sie, Warnung und weiter) →
// "project" aus dpcc.json → die einzige .dproj im Ordner → bei mehreren für fremde Clients die gemerkte Antwort, sonst
// die erste (alphabetisch) mit Rückfrage oder Warnung (IShellProjectChoice), für Plugin und RAD Studio die erste mit
// Info-Zeile wie bisher → Ordner ohne Projekt. Eine einzige .groupproj löst schon Shell.Composition.Folders auf.
// Projekt ohne .dproj (E3.2): Gibt es keine gültige .dproj, beschreibt dpcc.json das Projekt ("searchPaths", "defines",
// "namespaces", "libraryPaths"; "config" und "platform" wie bisher), nur für fremde Clients (Profil Generic). Relative
// Pfade gelten ab dem Ordner der dpcc.json, der Arbeitsbereichsordner ist immer Suchpfad. Die Delphi-Version wählt
// "delphiVersion" (settings.json oder Editor), sonst die erste Installation ab "minDelphiVersion" aus dpcc.json, sonst
// die neueste. Mit .dproj wirken die Schlüssel nicht; das Protokoll sagt es.
// Ohne Delphi-Installation (E3.3): "rtlSourcePath" (settings.json oder Editor) nennt den Quellordner einer
// Installation; er steht samt Unterordnern als Bibliothek für sie ein. Eine gefundene Installation geht vor. Ohne
// beides geht einmal je Sitzung window/showMessage an einen fremden Client (IShellClientNotices); Projekt-Units gehen
// weiter.

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.IdeProject,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Projects.DprojReader,
  Shell.Workspace.Setup,
  Shell.Workspace.Build,
  Shell.Workspace.State;

type
  /// <summary>Geladenes Projekt mit Installation und Projektkontext der IDE.</summary>
  TShellLoadedProject = record
    ProjectFile: string;
    /// <summary>ProjectVersion der .dproj; '' ohne.</summary>
    ProjectVersion: string;
    /// <summary>Gewählte Delphi-Version; ohne Installation die erwartete, sie liefert nur die Symbole
    /// (#1321).</summary>
    Version: string;
    /// <summary>nil ohne Installation.</summary>
    Installation: ILibraryPathProvider;
    Context: TIdeProjectContext;
    HasContext: Boolean;
    Options: TDprojOptions;
    Project: TProjectInfo;
    /// <summary>Bibliothekspfade für den Compiler; aus der IDE, wenn sie welche meldet.</summary>
    CompilerLibraryPaths: TArray<string>;
    /// <summary>Browsing Path aus der IDE (L2); leer = aus der Registry der Installation.</summary>
    ContextBrowsingPaths: TArray<string>;
    /// <summary>E3.2: Projekt aus der Beschreibung in dpcc.json (ohne .dproj).</summary>
    Described: Boolean;
    /// <summary>E3.3: Ohne Installation der Quellordner aus rtlSourcePath (absolut, ohne Trenner am Ende); '' ohne.
    /// Er steht dann für den Installationsordner: Seine Units zählen als Bibliothek.</summary>
    SourceRoot: string;
    /// <summary>E3.3: SourceRoot samt Unterordnern.</summary>
    SourceFolders: TArray<string>;
    /// <summary>Variablen der Installation ($(BDS) …); nil ohne Installation.</summary>
    function Variables: TArray<TPair<string, string>>;
    /// <summary>Bibliotheks- und Browsing-Pfade der Installation; ohne Installation nil, außer für ein Projekt aus
    /// dpcc.json (seine Bibliothekspfade) und mit Quellordner (E3.3: SourceFolders).</summary>
    function LibraryPaths: TArray<string>;
    /// <summary>Zusatz zum Schlüssel des Bibliotheks-Caches: ohne Installation Quellordner und Bibliothekspfade
    /// (E3.2/E3.3), sonst ''.</summary>
    function LibraryKey: string;
    /// <summary>Für den Compileraufruf; leer ohne Installation.</summary>
    function Install: TShellInstallInfo;
    /// <summary>Projekt-, Hauptdatei- und Unit-Namen, die das Server-Log verbirgt (#647).</summary>
    function Names: TArray<string>;
  end;

  TShellProjectLoader = class
  private
    FName: string;
    FRoot: string;
    FConfigRoot: string;
    FLogger: ILogger;
    FSetup: TShellWorkspaceSetup;
    FBuild: TShellBuildChoice;
    function ConfiguredProjectFile(const ASettings: TServerSettings): string;
    /// <summary>E3.1: "projectFile" des Editors als Pfad; '' mit Warnung, wenn sie fehlt oder keine .dproj ist.
    /// </summary>
    function ClientProjectFile(const ASettings: TServerSettings): string;
    function SingleProjectFile: string;
    /// <summary>E3.1: eine von mehreren .dproj (aufsteigend sortiert) für einen fremden Client.</summary>
    function ChosenAmong(const ACandidates: TArray<string>): string;
    /// <summary>Fehler-Fix nach E3: meldet der Wahl unter mehreren Projektdateien (nur fremde Clients), dass ohne
    /// Rückfrage gewählt ist (IShellProjectChoice.Decided).</summary>
    procedure NoteDecided(const AProjectFile, ASetting: string);
    function ChosenVersion(const ASettings: TServerSettings; const ALoaded: TShellLoadedProject;
      const AInstalled: TArray<string>): string;
    procedure ChooseInstallation(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject);
    /// <summary>E3.3: Ohne jede Installation den Quellordner aus rtlSourcePath als Bibliothek, sonst die Meldung an
    /// einen fremden Client (einmal je Sitzung).</summary>
    procedure UseSourceFolder(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject);
    /// <summary>E3.3: rtlSourcePath als vorhandener, absoluter Ordner ohne Trenner am Ende; '' mit Warnung.</summary>
    function SourceFolderOf(const APath: string): string;
    /// <summary>Profil Generic (dieselbe Weiche wie die Rückfrage, E3.1)?</summary>
    function GenericClient: Boolean;
    /// <summary>E3.2: APaths aus dpcc.json (Schlüssel AKey) mit aufgelösten $(Name) und %Name%, relativ zum Ordner
    /// der dpcc.json, ohne Doppelte; Unauflösbares und fehlende Ordner mit Warnung.</summary>
    function ExpandedPaths(const AKey: string; const APaths: TArray<string>;
      const ALoaded: TShellLoadedProject): TArray<string>;
    /// <summary>Konfiguration und Plattform: Einstellung, dann mit AWithChoice die gewählte (#46), dann die der
    /// IDE (#396).</summary>
    procedure SetTarget(const ASettings: TServerSettings; AWithChoice: Boolean; var ALoaded: TShellLoadedProject);
    function ReadProject(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject): Boolean;
    procedure ApplyContext(var ALoaded: TShellLoadedProject);
    /// <summary>Nennt Pfade mit unaufgelöstem Verweis im Protokoll (L2; vorher fielen sie still weg).</summary>
    procedure LogDropped(const AKind: string; const ADropped: TArray<string>);
  public
    constructor Create(const AName, ARoot: string; const ALogger: ILogger; ASetup: TShellWorkspaceSetup;
      ABuild: TShellBuildChoice);
    /// <summary>Feste Projektdatei (Projektgruppe), sonst "projectFile" des Editors, sonst "project" aus dpcc.json,
    /// sonst die einzige .dproj im Ordner (bei mehreren eine gewählte); '' ohne oder bei fehlender Datei.</summary>
    function FindProjectFile(const ASettings: TServerSettings): string;
    /// <summary>Lädt AProjectFile; False, wenn die .dproj nicht lesbar ist.</summary>
    function Load(const AProjectFile: string; const ASettings: TServerSettings;
      out ALoaded: TShellLoadedProject): Boolean;
    /// <summary>Ordner ohne Projekt (L2, lose Datei): Installation wie sonst, der Ordner als einziger Suchpfad, die
    /// üblichen Unit-Scope-Namen; seine Units lädt der Index bei Bedarf.</summary>
    function LoadLoose(const ASettings: TServerSettings; out ALoaded: TShellLoadedProject): Boolean;
    /// <summary>E3.2: Beschreibt dpcc.json ein Projekt ohne .dproj, das hier gilt (nur Profil Generic)? Für Plugin
    /// und RAD Studio nennt eine Info-Zeile, dass die Beschreibung nicht wirkt.</summary>
    function Describes(const ASettings: TServerSettings): Boolean;
    /// <summary>E3.2: Projekt aus der Beschreibung in dpcc.json: der Ordner und die Suchpfade, Symbole,
    /// Unit-Scope-Namen (sonst die üblichen) und Bibliothekspfade; Konfiguration und Plattform aus "config" und
    /// "platform" (Vorgabe Debug, Win32). Die Suchpfad-Units kommen ganz in den Index.</summary>
    function LoadDescribed(const ASettings: TServerSettings; out ALoaded: TShellLoadedProject): Boolean;
    /// <summary>E3.2: Ordner der gelesenen dpcc.json (Bezug relativer Pfade); Vorgabe der Arbeitsbereichsordner.
    /// </summary>
    property ConfigRoot: string read FConfigRoot write FConfigRoot;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  dpcc.Common.Documents.FileEncoding,
  dpcc.Common.Compiler.CommandLine,
  dpcc.Common.Projects.Paths,
  dpcc.Common.Projects.DelphiVersions,
  dpcc.Common.Index.ProjectFiles,
  Shell.Platform,
  Shell.Workspace.Listings,
  dpcc.Text.LogMarks;

const
  /// <summary>Vorgaben einer neuen VCL-Anwendung (DCC_Namespace) für Ordner ohne .dproj.</summary>
  cDefaultNamespaces: array[0..8] of string = ('Winapi', 'System.Win', 'Data.Win', 'System', 'Xml', 'Data', 'Vcl',
    'Vcl.Imaging', 'Vcl.Shell');
  /// <summary>E3.3: Höchstens so viele Ordner unter rtlSourcePath (die Quellen einer Installation haben einige
  /// hundert); ein zu weit gefasster Ordner bremst sonst jeden Aufbau.</summary>
  cMaxSourceFolders = 4000;

/// <summary>cDefaultNamespaces als Liste.</summary>
function DefaultNamespaces: TArray<string>;
var
  mNamespace: string;
begin
  Result := nil;
  for mNamespace in cDefaultNamespaces do
  begin
    Result := Result + [mNamespace];
  end;
end;

/// <summary>Wert einer Umgebungsvariablen des Prozesses ($(Name) und %Name% in Pfaden aus dpcc.json).</summary>
function EnvironmentOf: TIndexEnvironment;
begin
  Result :=
    function(const AName: string): string
    begin
      Result := GetEnvironmentVariable(AName);
    end;
end;

/// <summary>Ordnerliste für FolderTree.</summary>
function FoldersOf: TIndexListFolders;
var
  mFolders: TFunc<string, TArray<string>>;
begin
  mFolders := TShellFileAccess.FoldersFunc();
  Result :=
    function(const AFolder: string): TArray<string>
    begin
      Result := mFolders(AFolder);
    end;
end;

{ TShellLoadedProject }

function TShellLoadedProject.Variables: TArray<TPair<string, string>>;
begin
  Result := nil;
  if Installation <> nil then
  begin
    Result := Installation.Variables;
  end;
end;

function TShellLoadedProject.LibraryPaths: TArray<string>;
begin
  Result := nil;
  if Installation <> nil then
  begin
    // L2: Meldet die IDE ihren Browsing Path, gilt er (auch ungespeichert und mit Profil -r).
    if Length(ContextBrowsingPaths) > 0 then
    begin
      Result := CompilerLibraryPaths + ContextBrowsingPaths;
    end
    else
    begin
      Result := CompilerLibraryPaths + Installation.BrowsingPaths(Project.Platform);
    end;
  end
  else if Described or (SourceRoot <> '') then
  begin
    // E3.2/E3.3: ohne Installation die Bibliothekspfade aus dpcc.json und der Quellordner samt Unterordnern.
    Result := CompilerLibraryPaths + SourceFolders;
  end;
end;

function TShellLoadedProject.LibraryKey: string;
begin
  Result := '';
  if (Installation = nil) and (Described or (SourceRoot <> '')) then
  begin
    Result := '|' + AnsiUpperCase(SourceRoot + '|' + String.Join(';', CompilerLibraryPaths));
  end;
end;

function TShellLoadedProject.Install: TShellInstallInfo;
begin
  Result := Default(TShellInstallInfo);
  if Installation <> nil then
  begin
    Result.DelphiVersion := Version;
    Result.BdsRoot := TCompilerCommandLine.BdsRoot(Installation.Variables);
    Result.LibraryPaths := CompilerLibraryPaths;
  end
  else if SourceRoot <> '' then
  begin
    // E3.3: Der Quellordner steht für den Installationsordner; Dateien darunter gelten als Bibliothek.
    Result.DelphiVersion := Version;
    Result.BdsRoot := SourceRoot;
    Result.LibraryPaths := CompilerLibraryPaths;
  end
  else if Described then
  begin
    Result.LibraryPaths := CompilerLibraryPaths;
  end;
end;

function TShellLoadedProject.Names: TArray<string>;
var
  mUnit: TProjectUnit;
begin
  Result := TArray<string>.Create(ChangeFileExt(ExtractFileName(Project.FileName), ''),
    ChangeFileExt(ExtractFileName(Project.MainSource), ''));
  for mUnit in Project.Units do
  begin
    Result := Result + [mUnit.Name];
  end;
end;

/// <summary>ProjectVersion der .dproj; '' wenn nicht lesbar.</summary>
function ProjectVersionOfFile(const AProjectFile: string): string;
begin
  try
    Result := TDelphiVersions.ProjectVersionOf(TFileEncoding.LoadText(AProjectFile));
  except
    on Exception do
      Result := '';
  end;
end;

{ TShellProjectLoader }

constructor TShellProjectLoader.Create(const AName, ARoot: string; const ALogger: ILogger;
  ASetup: TShellWorkspaceSetup; ABuild: TShellBuildChoice);
begin
  inherited Create;
  FName := AName;
  FRoot := ARoot;
  FLogger := ALogger;
  FSetup := ASetup;
  FBuild := ABuild;
  FConfigRoot := ARoot;
end;

function TShellProjectLoader.ConfiguredProjectFile(const ASettings: TServerSettings): string;
begin
  Result := '';
  if TProjectPaths.IsAbsolute(ASettings.Project) then
  begin
    Result := ASettings.Project;
  end
  else if FRoot <> '' then
  begin
    Result := TProjectPaths.Combine(FRoot, ASettings.Project);
  end;
  if not FileExists(Result) then
  begin
    FLogger.Warning('Projektdatei nicht gefunden: ' + TLogMarks.Path(Result));
    Result := '';
  end;
end;

function TShellProjectLoader.ClientProjectFile(const ASettings: TServerSettings): string;
begin
  Result := '';
  if TProjectPaths.IsAbsolute(ASettings.ProjectFile) then
  begin
    Result := ASettings.ProjectFile;
  end
  else if FRoot <> '' then
  begin
    Result := TProjectPaths.Combine(FRoot, ASettings.ProjectFile);
  end;
  if (Result <> '') and not SameText(ExtractFileExt(Result), '.dproj') then
  begin
    FLogger.Warning(Format('%s: projectFile ist keine .dproj und wird übergangen: %s', [TLogMarks.Name(FName),
      TLogMarks.Path(ASettings.ProjectFile)]));
    Exit('');
  end;
  if (Result = '') or not FileExists(Result) then
  begin
    FLogger.Warning(Format('%s: projectFile nicht gefunden: %s', [TLogMarks.Name(FName),
      TLogMarks.Path(ASettings.ProjectFile)]));
    Exit('');
  end;
  FLogger.Info(Format('%s: Projekt aus projectFile (Einstellungen des Editors): %s', [TLogMarks.Name(FName),
    TLogMarks.Path(Result)]));
end;

function TShellProjectLoader.ChosenAmong(const ACandidates: TArray<string>): string;
var
  mRemembered: string;
begin
  // Gemerkte Antwort des Clients aus einer früheren Sitzung.
  mRemembered := FSetup.ProjectChoice.Remembered(FRoot, ACandidates);
  if mRemembered <> '' then
  begin
    FLogger.Info(Format('%d Projektdateien in %s; gewählt %s (gemerkte Antwort des Clients)', [Length(ACandidates),
      TLogMarks.Path(FRoot), TLogMarks.Path(ExtractFileName(mRemembered))]));
    NoteDecided(mRemembered, '');
    Exit(mRemembered);
  end;
  // Vorerst die erste; ohne Rückfrage eine Warnung, die als window/logMessage beim Client ankommt (E4.2): Die Wahl
  // bleibt so nicht still (Abnahme M2).
  Result := ACandidates[0];
  if FSetup.ProjectChoice.Ask(FRoot, ACandidates, Result) then
  begin
    FLogger.Info(Format('%d Projektdateien in %s; gewählt %s, bis der Client eine andere wählt',
      [Length(ACandidates), TLogMarks.Path(FRoot), TLogMarks.Path(ExtractFileName(Result))]));
  end
  else
  begin
    FLogger.Warning(Format(cSeveralProjectsWarning, [Length(ACandidates), TLogMarks.Path(FRoot),
      TLogMarks.Path(ExtractFileName(Result)), cConfigurationFileName]));
  end;
end;

function TShellProjectLoader.SingleProjectFile: string;
var
  mCandidates: TArray<string>;
begin
  Result := '';
  if (FRoot = '') or not TDirectory.Exists(FRoot) then
  begin
    Exit;
  end;
  mCandidates := TDirectory.GetFiles(FRoot, '*.dproj');
  if Length(mCandidates) = 1 then
  begin
    Result := mCandidates[0];
    NoteDecided(Result, '');
  end
  else if Length(mCandidates) > 1 then
  begin
    // L2: die erste (alphabetisch) statt keiner; "project" in dpcc.json wählt eine andere.
    TArray.Sort<string>(mCandidates);
    Result := mCandidates[0];
    // E3.1: Fremde Clients wählen über gemerkte Antwort, Rückfrage oder Warnung; Plugin und RAD Studio wie bisher.
    if (FSetup.ProjectChoice <> nil) and FSetup.ProjectChoice.Active then
    begin
      Result := ChosenAmong(mCandidates);
    end
    else
    begin
      FLogger.Info(Format('%d Projektdateien in %s; gewählt %s ("project" in %s wählt eine andere)',
        [Length(mCandidates), TLogMarks.Path(FRoot), TLogMarks.Path(ExtractFileName(Result)),
        cConfigurationFileName]));
    end;
  end;
end;

procedure TShellProjectLoader.NoteDecided(const AProjectFile, ASetting: string);
begin
  // Nur für fremde Clients; Plugin und RAD Studio kennen keine Rückfrage.
  if (FSetup.ProjectChoice <> nil) and FSetup.ProjectChoice.Active then
  begin
    FSetup.ProjectChoice.Decided(FRoot, AProjectFile, ASetting);
  end;
end;

function TShellProjectLoader.FindProjectFile(const ASettings: TServerSettings): string;
begin
  // Aus der Projektgruppe (#648): Die Datei ist vorgegeben, auch wenn mehrere im Ordner liegen.
  if FSetup.ProjectFile <> '' then
  begin
    Result := FSetup.ProjectFile;
    if not FileExists(Result) then
    begin
      FLogger.Warning('Projektdatei nicht gefunden: ' + TLogMarks.Path(Result));
      Result := '';
    end;
    Exit;
  end;
  // E3.1: "projectFile" des Editors vor "project" aus dpcc.json; fehlt die Datei, sucht es weiter.
  Result := '';
  if ASettings.ProjectFile <> '' then
  begin
    Result := ClientProjectFile(ASettings);
  end;
  if Result <> '' then
  begin
    NoteDecided(Result, '"projectFile"');
    Exit;
  end;
  if ASettings.Project <> '' then
  begin
    Result := ConfiguredProjectFile(ASettings);
    if Result <> '' then
    begin
      NoteDecided(Result, Format('"project" in %s', [cConfigurationFileName]));
    end;
  end
  else
  begin
    // Ohne Angabe: die einzige .dproj im Ordner, bei mehreren eine gewählte.
    Result := SingleProjectFile;
  end;
end;

function TShellProjectLoader.ChosenVersion(const ASettings: TServerSettings; const ALoaded: TShellLoadedProject;
  const AInstalled: TArray<string>): string;
var
  mConfiguredMissing: Boolean;
begin
  // In der IDE bestimmt die IDE die Delphi-Version (#396).
  if ALoaded.HasContext and (ALoaded.Context.BdsVersion <> '') and
    (IndexText(ALoaded.Context.BdsVersion, AInstalled) >= 0) then
  begin
    Exit(ALoaded.Context.BdsVersion);
  end;
  // Als Ersatz für DelphiLSP (dpcc.LspServer.exe) ist die Version der startenden IDE bekannt, bevor sie ihre
  // Projektdaten schickt: sonst begänne der Index nach der ProjectVersion der .dproj mit einer anderen Installation.
  if (FSetup.IdeProjects <> nil) and (FSetup.IdeProjects.ClientBdsVersion <> '') and
    (IndexText(FSetup.IdeProjects.ClientBdsVersion, AInstalled) >= 0) then
  begin
    Exit(FSetup.IdeProjects.ClientBdsVersion);
  end;
  // Konfiguration vor ProjectVersion der .dproj vor neuester Installation (#47); ohne Installation die
  // erwartete Version: Sie liefert nur die Symbole (#1321). E3.2: Ohne .dproj steht minDelphiVersion aus dpcc.json
  // für die ProjectVersion ("delphiVersion" bleibt ein Schlüssel von settings.json und Editor).
  if ALoaded.Described then
  begin
    Result := TDelphiVersions.ChooseAtLeast(ASettings.DelphiVersion, ASettings.MinDelphiVersion, AInstalled,
      mConfiguredMissing);
  end
  else
  begin
    Result := TDelphiVersions.Choose(ASettings.DelphiVersion, ALoaded.ProjectVersion, AInstalled,
      mConfiguredMissing);
  end;
  // Die Warnung steht auch an "delphiVersion" in dpcc.json (#47).
  if mConfiguredMissing then
  begin
    FLogger.Warning(Format('%s: delphiVersion %s ist nicht installiert; automatisch gewählt: %s',
      [TLogMarks.Name(FName), ASettings.DelphiVersion, Result]));
  end;
end;

procedure TShellProjectLoader.ChooseInstallation(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject);
var
  mInstalled: TArray<string>;
begin
  ALoaded.ProjectVersion := ProjectVersionOfFile(ALoaded.ProjectFile);
  ALoaded.Installation := nil;
  ALoaded.SourceRoot := '';
  ALoaded.SourceFolders := nil;
  mInstalled := TDelphiInstallation.Versions;
  try
    ALoaded.Version := ChosenVersion(ASettings, ALoaded, mInstalled);
    if not TDelphiVersions.IsInstalled(ALoaded.Version, mInstalled) then
    begin
      FLogger.Info(Format('%s: kein Delphi installiert; Symbole wie %s (BDS %s, ProjectVersion %s), ' +
        'ohne Bibliothekspfade', [TLogMarks.Name(FName), TDelphiVersions.ProductName(ALoaded.Version), ALoaded.Version,
        ALoaded.ProjectVersion]));
      // E3.3: Ohne jede Installation der Quellordner aus rtlSourcePath, sonst einmal die Meldung an fremde Clients.
      if Length(mInstalled) = 0 then
      begin
        UseSourceFolder(ASettings, ALoaded);
      end;
      Exit;
    end;
    // E3.3: Eine gefundene Installation geht dem Quellordner vor.
    if ASettings.RtlSourcePath <> '' then
    begin
      FLogger.Info(Format('%s: rtlSourcePath gilt nur ohne Delphi-Installation und bleibt unbenutzt',
        [TLogMarks.Name(FName)]));
    end;
    // L2: Mit eigenem Profil (bds -r) liest die IDE ihre Pfade unter einem anderen Schlüssel; den meldet das Plugin.
    if ALoaded.HasContext and SameText(ALoaded.Context.BdsVersion, ALoaded.Version) then
    begin
      ALoaded.Installation := TDelphiInstallation.Create(ALoaded.Version, ALoaded.Context.RegistryKey);
    end
    else
    begin
      ALoaded.Installation := TDelphiInstallation.Create(ALoaded.Version);
    end;
    FLogger.Info(Format('%s: %s (BDS %s, ProjectVersion %s)',
      [TLogMarks.Name(FName), TDelphiVersions.ProductName(ALoaded.Version), ALoaded.Version,
        ALoaded.ProjectVersion]));
  except
    // Version bleibt: CompilerVersion und VERxxx hängen nicht an den Pfaden der Installation (#1321).
    on E: EProjectError do
    begin
      FLogger.Warning('Delphi-Installation nicht gefunden: ' + TLogMarks.Text(E.Message));
      ALoaded.Installation := nil;
    end;
  end;
end;

function TShellProjectLoader.SourceFolderOf(const APath: string): string;
begin
  Result := '';
  if APath = '' then
  begin
    Exit;
  end;
  Result := TIndexProjectFiles.ExpandFolder(APath, nil, EnvironmentOf());
  if (Result = '') or not TProjectPaths.IsAbsolute(Result) then
  begin
    FLogger.Warning('rtlSourcePath muss ein absoluter Ordner sein und wird übergangen: ' + TLogMarks.Path(APath));
    Exit('');
  end;
  Result := ExcludeTrailingPathDelimiter(Result);
  if not TDirectory.Exists(Result) then
  begin
    FLogger.Warning('rtlSourcePath nicht gefunden: ' + TLogMarks.Path(Result));
    Result := '';
  end;
end;

procedure TShellProjectLoader.UseSourceFolder(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject);
var
  mRoot: string;
  mTruncated: Boolean;
  mNotices: IShellClientNotices;
begin
  mRoot := SourceFolderOf(ASettings.RtlSourcePath);
  if mRoot = '' then
  begin
    // Abnahme M2: genau eine Meldung je Sitzung an einen fremden Client; Plugin und RAD Studio bekommen nichts.
    if Supports(FSetup.ProjectChoice, IShellClientNotices, mNotices) then
    begin
      mNotices.NoInstallation;
    end;
    Exit;
  end;
  ALoaded.SourceRoot := mRoot;
  ALoaded.SourceFolders := TIndexProjectFiles.FolderTree(TArray<string>.Create(mRoot), FoldersOf(),
    cMaxSourceFolders, mTruncated);
  if mTruncated then
  begin
    FLogger.Warning(Format('rtlSourcePath: mehr als %d Ordner, der Rest bleibt außen vor', [cMaxSourceFolders]));
  end;
  FLogger.Info(Format('%s: ohne Delphi-Installation gelten die Quellen aus rtlSourcePath als Bibliothek: %s ' +
    '(%d Ordner)', [TLogMarks.Name(FName), TLogMarks.Path(mRoot), Length(ALoaded.SourceFolders)]));
end;

procedure TShellProjectLoader.SetTarget(const ASettings: TServerSettings; AWithChoice: Boolean;
  var ALoaded: TShellLoadedProject);
begin
  ALoaded.Options.Config := ASettings.Config;
  ALoaded.Options.Platform := ASettings.Platform;
  if AWithChoice then
  begin
    FBuild.ApplyTo(ALoaded.Options);
  end;
  if ALoaded.HasContext and (ALoaded.Context.Configuration <> '') then
  begin
    ALoaded.Options.Config := ALoaded.Context.Configuration;
  end;
  if ALoaded.HasContext and (ALoaded.Context.Platform <> '') then
  begin
    ALoaded.Options.Platform := ALoaded.Context.Platform;
  end;
end;

function TShellProjectLoader.ReadProject(const ASettings: TServerSettings; var ALoaded: TShellLoadedProject): Boolean;
begin
  ALoaded.Options := Default(TDprojOptions);
  SetTarget(ASettings, True, ALoaded);
  ALoaded.Options.FileExists := TShellFileAccess.ExistsFunc();
  ALoaded.Options.Variables := ALoaded.Variables;
  try
    ALoaded.Project := TDprojReader.Load(ALoaded.ProjectFile, ALoaded.Options);
    // Gemerkte Wahl (#46), die es im Projekt nicht mehr gibt: mit den Vorgaben weiter.
    if FBuild.DropUnknown(ALoaded.Project) then
    begin
      SetTarget(ASettings, False, ALoaded);
      ALoaded.Project := TDprojReader.Load(ALoaded.ProjectFile, ALoaded.Options);
    end;
    Result := True;
  except
    on E: EProjectError do
    begin
      FLogger.Error(Format('Projekt %s nicht lesbar: %s', [TLogMarks.Path(ALoaded.ProjectFile),
        TLogMarks.Text(E.Message)]));
      Result := False;
    end;
  end;
end;

procedure TShellProjectLoader.LogDropped(const AKind: string; const ADropped: TArray<string>);
var
  mPath: string;
begin
  for mPath in ADropped do
  begin
    FLogger.Warning(Format('%s: %s mit unaufgelöstem Verweis übergangen: %s', [TLogMarks.Name(FName), AKind,
      TLogMarks.Path(mPath)]));
  end;
end;

procedure TShellProjectLoader.ApplyContext(var ALoaded: TShellLoadedProject);
var
  mDropped: TArray<string>;
begin
  ALoaded.CompilerLibraryPaths := nil;
  ALoaded.ContextBrowsingPaths := nil;
  if ALoaded.Installation <> nil then
  begin
    ALoaded.CompilerLibraryPaths := ALoaded.Installation.LibraryPaths(ALoaded.Project.Platform);
  end;
  if ALoaded.HasContext then
  begin
    ALoaded.Context.ApplyTo(ALoaded.Project, ALoaded.Variables, mDropped);
    LogDropped('Suchpfad', mDropped);
    if Length(ALoaded.Context.LibraryPaths) > 0 then
    begin
      ALoaded.CompilerLibraryPaths := ALoaded.Context.ExpandedLibraryPaths(ALoaded.Project, ALoaded.Variables,
        mDropped);
      LogDropped('Bibliothekspfad', mDropped);
    end;
    if Length(ALoaded.Context.BrowsingPaths) > 0 then
    begin
      ALoaded.ContextBrowsingPaths := ALoaded.Context.ExpandedBrowsingPaths(ALoaded.Project, ALoaded.Variables,
        mDropped);
      LogDropped('Browsing-Pfad', mDropped);
    end;
    FLogger.Info(Format('%s: Projektkontext aus der IDE (%s, %s, %d Symbole, %d Suchpfade)',
      [TLogMarks.Name(FName), TLogMarks.Name(ALoaded.Project.Config),
      TLogMarks.Name(ALoaded.Project.Platform), Length(ALoaded.Project.Defines),
       Length(ALoaded.Project.SearchPaths)]));
  end;
  // Symbole aus den Projektoptionen der IDE gelten vor denen der Datei (#615).
  FBuild.ApplyDefines(ALoaded.Project);
end;

function TShellProjectLoader.LoadLoose(const ASettings: TServerSettings; out ALoaded: TShellLoadedProject): Boolean;
begin
  ALoaded := Default(TShellLoadedProject);
  ALoaded.ProjectFile := '';
  ChooseInstallation(ASettings, ALoaded);
  ALoaded.Project.FileName := '';
  ALoaded.Project.MainSource := '';
  ALoaded.Project.Config := ASettings.Config;
  if ALoaded.Project.Config = '' then
  begin
    ALoaded.Project.Config := 'Debug';
  end;
  ALoaded.Project.Platform := ASettings.Platform;
  if ALoaded.Project.Platform = '' then
  begin
    ALoaded.Project.Platform := 'Win32';
  end;
  ALoaded.Project.SearchPaths := TArray<string>.Create(FRoot);
  ALoaded.Project.Namespaces := DefaultNamespaces;
  ALoaded.CompilerLibraryPaths := nil;
  if ALoaded.Installation <> nil then
  begin
    ALoaded.CompilerLibraryPaths := ALoaded.Installation.LibraryPaths(ALoaded.Project.Platform);
  end;
  FLogger.Info(Format('%s: ohne Projekt, der Ordner gilt als Suchpfad', [TLogMarks.Name(FName)]));
  Result := True;
end;

function TShellProjectLoader.GenericClient: Boolean;
begin
  Result := (FSetup.ProjectChoice <> nil) and FSetup.ProjectChoice.Active;
end;

function TShellProjectLoader.Describes(const ASettings: TServerSettings): Boolean;
begin
  Result := ASettings.HasProjectDescription and GenericClient;
  if ASettings.HasProjectDescription and not Result then
  begin
    FLogger.Info(Format('%s: Die Projektbeschreibung in %s gilt nur für andere Editoren als Delphi; der Ordner ' +
      'bleibt wie bisher', [TLogMarks.Name(FName), cConfigurationFileName]));
  end;
end;

function TShellProjectLoader.ExpandedPaths(const AKey: string; const APaths: TArray<string>;
  const ALoaded: TShellLoadedProject): TArray<string>;
var
  mVariables: TArray<TPair<string, string>>;
  mItem, mPath: string;
begin
  Result := nil;
  mVariables := ALoaded.Variables + [TPair<string, string>.Create('Platform', ALoaded.Project.Platform),
    TPair<string, string>.Create('Config', ALoaded.Project.Config)];
  for mItem in APaths do
  begin
    if Trim(mItem) = '' then
    begin
      Continue;
    end;
    mPath := TIndexProjectFiles.ExpandFolder(mItem, mVariables, EnvironmentOf());
    if mPath = '' then
    begin
      FLogger.Warning(Format('%s: %s aus %s nicht auflösbar, übergangen: %s', [TLogMarks.Name(FName), AKey,
        cConfigurationFileName, TLogMarks.Path(mItem)]));
      Continue;
    end;
    mPath := ExcludeTrailingPathDelimiter(TProjectPaths.Combine(FConfigRoot, mPath));
    if not TDirectory.Exists(mPath) then
    begin
      FLogger.Warning(Format('%s: Ordner aus %s in %s fehlt: %s', [TLogMarks.Name(FName), AKey,
        cConfigurationFileName, TLogMarks.Path(mPath)]));
    end;
    if IndexText(mPath, Result) < 0 then
    begin
      Result := Result + [mPath];
    end;
  end;
end;

function TShellProjectLoader.LoadDescribed(const ASettings: TServerSettings;
  out ALoaded: TShellLoadedProject): Boolean;
var
  mPath, mDefine, mUpper, mNamespace: string;
begin
  ALoaded := Default(TShellLoadedProject);
  ALoaded.ProjectFile := '';
  ALoaded.Described := True;
  ChooseInstallation(ASettings, ALoaded);
  ALoaded.Project.FileName := '';
  ALoaded.Project.MainSource := '';
  ALoaded.Project.Config := ASettings.Config;
  if ALoaded.Project.Config = '' then
  begin
    ALoaded.Project.Config := 'Debug';
  end;
  ALoaded.Project.Platform := ASettings.Platform;
  if ALoaded.Project.Platform = '' then
  begin
    ALoaded.Project.Platform := 'Win32';
  end;
  // Der Ordner selbst wie bei einer losen Datei, dann die Suchpfade der Beschreibung.
  ALoaded.Project.SearchPaths := TArray<string>.Create(ExcludeTrailingPathDelimiter(FRoot));
  for mPath in ExpandedPaths('searchPaths', ASettings.ProjectSearchPaths, ALoaded) do
  begin
    if IndexText(mPath, ALoaded.Project.SearchPaths) < 0 then
    begin
      ALoaded.Project.SearchPaths := ALoaded.Project.SearchPaths + [mPath];
    end;
  end;
  ALoaded.Project.Defines := nil;
  for mDefine in ASettings.ProjectDefines do
  begin
    mUpper := UpperCase(Trim(mDefine));
    if (mUpper <> '') and (IndexStr(mUpper, ALoaded.Project.Defines) < 0) then
    begin
      ALoaded.Project.Defines := ALoaded.Project.Defines + [mUpper];
    end;
  end;
  ALoaded.Project.Namespaces := nil;
  for mNamespace in ASettings.ProjectNamespaces do
  begin
    if Trim(mNamespace) <> '' then
    begin
      ALoaded.Project.Namespaces := ALoaded.Project.Namespaces + [Trim(mNamespace)];
    end;
  end;
  if Length(ALoaded.Project.Namespaces) = 0 then
  begin
    ALoaded.Project.Namespaces := DefaultNamespaces;
  end;
  ALoaded.CompilerLibraryPaths := nil;
  if ALoaded.Installation <> nil then
  begin
    ALoaded.CompilerLibraryPaths := ALoaded.Installation.LibraryPaths(ALoaded.Project.Platform);
  end;
  ALoaded.CompilerLibraryPaths := ALoaded.CompilerLibraryPaths + ExpandedPaths('libraryPaths',
    ASettings.ProjectLibraryPaths, ALoaded);
  FLogger.Info(Format('%s: ohne .dproj, Projekt aus %s (%s, %s, %d Suchpfade, %d Symbole, %d Namespaces, ' +
    '%d Bibliothekspfade, %s)', [TLogMarks.Name(FName), cConfigurationFileName, TLogMarks.Name(ALoaded.Project.Config),
    TLogMarks.Name(ALoaded.Project.Platform), Length(ALoaded.Project.SearchPaths), Length(ALoaded.Project.Defines),
    Length(ALoaded.Project.Namespaces), Length(ASettings.ProjectLibraryPaths),
    TDelphiVersions.ProductName(ALoaded.Version)]));
  Result := True;
end;

function TShellProjectLoader.Load(const AProjectFile: string; const ASettings: TServerSettings;
  out ALoaded: TShellLoadedProject): Boolean;
begin
  ALoaded := Default(TShellLoadedProject);
  ALoaded.ProjectFile := AProjectFile;
  // In der IDE bestimmt die IDE Konfiguration, Plattform, Optionen und Delphi-Version (#396).
  ALoaded.HasContext := FSetup.IdeContext(AProjectFile, ALoaded.Context);
  ChooseInstallation(ASettings, ALoaded);
  FBuild.Restore(AProjectFile);
  Result := ReadProject(ASettings, ALoaded);
  if Result then
  begin
    ApplyContext(ALoaded);
    // E3.2: Die Beschreibung in dpcc.json gilt nur ohne gültige .dproj; erkennbar im Protokoll.
    if ASettings.HasProjectDescription then
    begin
      FLogger.Info(Format('%s: searchPaths, defines, namespaces und libraryPaths aus %s wirken nur ohne .dproj; ' +
        'es gilt %s', [TLogMarks.Name(FName), cConfigurationFileName, TLogMarks.Path(ExtractFileName(AProjectFile))]));
    end;
  end;
end;

end.
