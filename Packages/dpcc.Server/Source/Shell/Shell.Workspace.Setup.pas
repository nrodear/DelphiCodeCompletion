unit Shell.Workspace.Setup;

// Contract-Rolle Shell: Vorgaben eines Arbeitsbereichs, die der Aufrufer vor Load setzt (Projektgruppe #648,
// Index-Caches #1112, IDE-Projekte #396, Projektwahl #46, Prozessanmeldung #62, Wahl unter mehreren Projektdateien
// E3.1, Meldung an fremde Clients E3.3), und seine Ereignisse.

interface

uses
  System.SysUtils,
  System.Classes,
  dpcc.Common.Logging.Contract,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.IdeProject,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Projects.Selection,
  dpcc.Common.Index.Scheduler,
  dpcc.Common.Index.Processes;

const
  /// <summary>E3.1: Warnung, wenn unter mehreren Projektdateien ohne Rückfrage die erste gilt (Anzahl, Ordner, Datei,
  /// Name von dpcc.json). Loader und nachgeholte Rückfrage (Fehler-Fix nach E3) schreiben sie gleich.</summary>
  cSeveralProjectsWarning = '%d Projektdateien in %s; gewählt %s (die erste nach dem Alphabet). Eine andere wählt ' +
    '"projectFile" in den Einstellungen des Editors oder "project" in %s';

type
  /// <summary>Dienste, die ein Arbeitsbereich vom Server bekommt: Dokumente, Transport zum Client, Protokoll,
  /// der gemeinsame Symbolindex und das Fortschrittszeichen des Indexaufbaus.</summary>
  TShellWorkspaceServices = record
    Store: IDocumentStore;
    Transport: IJsonRpcTransport;
    Logger: ILogger;
    Index: ISymbolIndex;
    ProgressToken: string;
    class function Create(const AStore: IDocumentStore; const ATransport: IJsonRpcTransport; const ALogger: ILogger;
      const AIndex: ISymbolIndex; const AProgressToken: string): TShellWorkspaceServices; static;
  end;

  /// <summary>E3.1: Wahl unter mehreren Projektdateien eines Ordners für fremde Clients (Profil Generic), wenn
  /// weder "projectFile" des Editors noch "project" aus dpcc.json eine nennt. Umsetzung:
  /// Shell.Composition.ProjectQuestion.</summary>
  IShellProjectChoice = interface
    ['{4C8E2A71-5D3B-4F06-9A1E-7B2C6D0F3E58}']
    /// <summary>Gilt für diesen Client (Profil Generic)? Sonst bleibt es bei der ersten Datei mit Info-Zeile.
    /// </summary>
    function Active: Boolean;
    /// <summary>Gemerkte Antwort des Clients für AFolder, wenn sie unter ACandidates ist; sonst ''.</summary>
    function Remembered(const AFolder: string; const ACandidates: TArray<string>): string;
    /// <summary>Fragt den Client einmal je Ordner (window/showMessageRequest), wenn er es kann, und wartet nicht;
    /// AChosen ist die vorerst geladene Datei. True, wenn gefragt ist (jetzt oder früher in dieser Sitzung).
    /// </summary>
    function Ask(const AFolder: string; const ACandidates: TArray<string>; const AChosen: string): Boolean;
    /// <summary>Fehler-Fix nach E3: Die Suchkette hat für AFolder ohne Rückfrage AProjectFile gewählt. ASetting
    /// nennt die Einstellung, die es festlegt ("projectFile" oder "project" in dpcc.json), '' ohne (gemerkte Wahl,
    /// einzige .dproj). Eine zurückgestellte Rückfrage entfällt; die Antwort auf eine frühere schaltet über eine
    /// Einstellung nicht um.</summary>
    procedure Decided(const AFolder, AProjectFile, ASetting: string);
  end;

  /// <summary>E3.3: Meldungen an fremde Clients (Profil Generic) als window/showMessage, je Anlass einmal je Sitzung.
  /// Die Komposition setzt dafür kein eigenes Feld: Das Objekt hinter ProjectChoice (Shell.Composition.ProjectQuestion)
  /// setzt auch dieses Interface um; der Loader fragt es mit Supports ab.</summary>
  IShellClientNotices = interface
    ['{9E3A6C1B-47D2-4B8F-A05E-2C7D1F6B8E34}']
    /// <summary>Keine Delphi-Installation und kein brauchbarer Quellordner (rtlSourcePath): einmal je Sitzung
    /// window/showMessage an einen fremden Client, nie an Plugin oder RAD Studio. True, wenn jetzt gesendet.
    /// </summary>
    function NoInstallation: Boolean;
  end;

  /// <summary>Vor Load zu setzen; danach nur noch lesen.</summary>
  TShellWorkspaceSetup = class
  private
    FProjectFile: string;
    FCacheRoot: string;
    FPriority: Integer;
    FScheduler: TIndexScheduler;
    FDeferred: Boolean;
    FActivated: Boolean;
    FLooseFolder: Boolean;
    FLoopThreadId: TThreadID;
    FIdeProjects: TLspIdeProject;
    FIdeTypes: IRuleIdeTypes;
    FOrigin: string;
    FOnPackageFolders: TFunc<TArray<string>>;
    FOnGroupProjects: TFunc<TArray<string>>;
    FSelection: TProjectSelection;
    FProcessIdentity: TIndexProcessInfo;
    FProjectChoice: IShellProjectChoice;
    FGivesWay: Boolean;
  public
    constructor Create;
    /// <summary>Ordner aus OnPackageFolders; nil ohne Rückruf.</summary>
    function PackageFolders: TArray<string>;
    /// <summary>Was die IDE für AProjectFile meldet (#396); False ohne IDE-Projekte oder Eintrag.</summary>
    function IdeContext(const AProjectFile: string; out AContext: TIdeProjectContext): Boolean;
    /// <summary>Fest vorgegebene Projektdatei (Projektgruppe, #648); '' = im Ordner suchen.</summary>
    property ProjectFile: string read FProjectFile write FProjectFile;
    /// <summary>Ordner der Index-Caches (#1112, --index-cache); Vorgabe TIndexCacheDirectory.DefaultRoot.
    /// </summary>
    property CacheRoot: string read FCacheRoot write FCacheRoot;
    /// <summary>Reihenfolge im gemeinsamen Scheduler; auch die Nummer im Diagnoselog.</summary>
    property Priority: Integer read FPriority write FPriority;
    property Scheduler: TIndexScheduler read FScheduler write FScheduler;
    /// <summary>Aus der Projektgruppe: Mit index.projectGroup = false erst indizieren, wenn eine Datei des
    /// Projekts geöffnet wird (TShellWorkspace.Activate).</summary>
    property Deferred: Boolean read FDeferred write FDeferred;
    /// <summary>Eine Datei des zurückgestellten Projekts war offen.</summary>
    property Activated: Boolean read FActivated write FActivated;
    /// <summary>Ordner einer losen Datei ohne Projekt darüber (L2): ohne .dproj gilt der Ordner als Suchpfad, seine
    /// Units lädt der Index bei Bedarf.</summary>
    property LooseFolder: Boolean read FLooseFolder write FLooseFolder;
    /// <summary>Thread der Nachrichtenschleife: Reload aus einem anderen Thread löst EInvalidOpException aus
    ///. 0 = keine Prüfung, z. B. MCP, Linter, Tests.</summary>
    property LoopThreadId: TThreadID read FLoopThreadId write FLoopThreadId;
    /// <summary>Projektkontexte aus der IDE (#396): Was die IDE meldet, hat Vorrang vor der .dproj. nil ohne
    /// Plugin; gehört der Komposition.</summary>
    property IdeProjects: TLspIdeProject read FIdeProjects write FIdeProjects;
    /// <summary>Typen der laufenden IDE ohne Quelltext (dpcc/ideTypes) für die Prüfregeln; nil ohne Plugin.
    /// </summary>
    property IdeTypes: IRuleIdeTypes read FIdeTypes write FIdeTypes;
    /// <summary>Eintrag des Clients, aus dem der Arbeitsbereich stammt (TWorkspaceFolder.Key); zum Entfernen.</summary>
    property Origin: string read FOrigin write FOrigin;
    /// <summary>Ordner, in denen requires-Packages als .dpk gesucht werden (#46), z. B. die Projekte der Gruppe.
    /// Danach folgen Projektordner, Such- und Bibliothekspfade.</summary>
    property OnPackageFolders: TFunc<TArray<string>> read FOnPackageFolders write FOnPackageFolders;
    /// <summary>Projektdateien (.dproj) der Gruppe: Was sie in einen Suchpfad übersetzen, gilt für
    /// uses-unit-not-found als vorhanden. nil = nur dieses Projekt.</summary>
    property OnGroupProjects: TFunc<TArray<string>> read FOnGroupProjects write FOnGroupProjects;
    /// <summary>Gemerkte Wahl über Neustarts (#46): selectBuild merkt sie dort, der erste Indexaufbau übernimmt
    /// sie. Gehört der Komposition, nil = nichts merken.</summary>
    property Selection: TProjectSelection read FSelection write FSelection;
    /// <summary>Prozessnummer, Art (LSP/MCP) und Client für die Anmeldung am Cache (#62).</summary>
    property ProcessIdentity: TIndexProcessInfo read FProcessIdentity write FProcessIdentity;
    /// <summary>E3.1: Wahl unter mehreren Projektdateien; nil = die erste (alphabetisch) mit Info-Zeile.</summary>
    property ProjectChoice: IShellProjectChoice read FProjectChoice write FProjectChoice;
    /// <summary>G1/G2: Gemeldeter Ordner ohne Projekt, für dessen Dateien ein Ordner mit Projekt abgeleitet wurde
    /// (nur fremde Clients). Solange er ohne Projekt ist, gehören Dateien nach dem Ordner zuerst zu den übrigen
    /// Arbeitsbereichen.</summary>
    property GivesWay: Boolean read FGivesWay write FGivesWay;
  end;

  /// <summary>Ereignisse eines Arbeitsbereichs; jedes darf fehlen.</summary>
  TShellWorkspaceEvents = class
  private
    FOnProjectLoaded: TProc;
    FOnIndexFinished: TProc;
    FOnProjectReady: TProc;
    FOnIndexEvent: TProc<string>;
    FOnNames: TProc<TArray<string>>;
    FOnSettingsChanged: TProc<TServerSettings>;
  public
    procedure ProjectLoaded;
    procedure IndexFinished;
    procedure ProjectReady;
    procedure IndexEvent(const AText: string);
    procedure Names(const ANames: TArray<string>);
    procedure SettingsChanged(const ASettings: TServerSettings);
    /// <summary>Nach dem Laden eines Projekts (Defines und Namespaces neu).</summary>
    property OnProjectLoaded: TProc read FOnProjectLoaded write FOnProjectLoaded;
    /// <summary>Nach einem vollständigen (nicht abgebrochenen) Indexaufbau; im Index-Thread.</summary>
    property OnIndexFinished: TProc read FOnIndexFinished write FOnIndexFinished;
    /// <summary>Projektstufe des Aufbaus fertig (Projektdateien und über uses erreichbare Units); im
    /// Index-Thread.</summary>
    property OnProjectReady: TProc read FOnProjectReady write FOnProjectReady;
    /// <summary>Zeile fürs Diagnoselog (#647), nur Zahlen und feste Wörter; im Index- oder
    /// Nachrichten-Thread.</summary>
    property OnIndexEvent: TProc<string> read FOnIndexEvent write FOnIndexEvent;
    /// <summary>Projekt- und Unit-Namen nach dem Lesen der .dproj, damit das Server-Log sie verbirgt (#647).</summary>
    property OnNames: TProc<TArray<string>> read FOnNames write FOnNames;
    /// <summary>Nach dem Lesen der Einstellungen, für serverweite Werte wie das Zeitlimit (#283).</summary>
    property OnSettingsChanged: TProc<TServerSettings> read FOnSettingsChanged write FOnSettingsChanged;
  end;

implementation

uses
  dpcc.Common.Index.Adapters.CacheDirectory;

{ TShellWorkspaceServices }

class function TShellWorkspaceServices.Create(const AStore: IDocumentStore; const ATransport: IJsonRpcTransport;
  const ALogger: ILogger; const AIndex: ISymbolIndex; const AProgressToken: string): TShellWorkspaceServices;
begin
  Result.Store := AStore;
  Result.Transport := ATransport;
  Result.Logger := ALogger;
  Result.Index := AIndex;
  Result.ProgressToken := AProgressToken;
end;

{ TShellWorkspaceSetup }

constructor TShellWorkspaceSetup.Create;
begin
  inherited Create;
  FCacheRoot := TIndexCacheDirectory.DefaultRoot;
end;

function TShellWorkspaceSetup.PackageFolders: TArray<string>;
begin
  Result := nil;
  if Assigned(FOnPackageFolders) then
  begin
    Result := FOnPackageFolders();
  end;
end;

function TShellWorkspaceSetup.IdeContext(const AProjectFile: string; out AContext: TIdeProjectContext): Boolean;
begin
  AContext := Default(TIdeProjectContext);
  Result := (FIdeProjects <> nil) and (AProjectFile <> '') and FIdeProjects.Find(AProjectFile, AContext);
end;

{ TShellWorkspaceEvents }

procedure TShellWorkspaceEvents.ProjectLoaded;
begin
  if Assigned(FOnProjectLoaded) then
  begin
    FOnProjectLoaded();
  end;
end;

procedure TShellWorkspaceEvents.IndexFinished;
begin
  if Assigned(FOnIndexFinished) then
  begin
    FOnIndexFinished();
  end;
end;

procedure TShellWorkspaceEvents.ProjectReady;
begin
  if Assigned(FOnProjectReady) then
  begin
    FOnProjectReady();
  end;
end;

procedure TShellWorkspaceEvents.IndexEvent(const AText: string);
begin
  if Assigned(FOnIndexEvent) then
  begin
    FOnIndexEvent(AText);
  end;
end;

procedure TShellWorkspaceEvents.Names(const ANames: TArray<string>);
begin
  if Assigned(FOnNames) then
  begin
    FOnNames(ANames);
  end;
end;

procedure TShellWorkspaceEvents.SettingsChanged(const ASettings: TServerSettings);
begin
  if Assigned(FOnSettingsChanged) then
  begin
    FOnSettingsChanged(ASettings);
  end;
end;

end.
