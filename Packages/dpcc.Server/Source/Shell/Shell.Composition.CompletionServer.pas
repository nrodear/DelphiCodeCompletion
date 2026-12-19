unit Shell.Composition.CompletionServer;

// Host-Rolle Shell: Wurzel des Completion-Servers (Schritt 2). Sie verdrahtet nur, was die Code Completion braucht:
// Protokoll mit Lebenszyklus (Shell.Composition.Protocol), Sitzung (Shell.Composition.Session),
// Dokumente mit Synchronisation, den schlanken Kern mit Arbeitsbereichen, Ordnern, Einstellungen, dpcc.json und
// Direktiven (Shell.Composition.CoreBase), Index mit den Ersatz-Units der IDE (Shell.Composition.IndexArea),
// Nachrichten aus der IDE (Shell.Composition.Ide), Dateiänderungen (Shell.Composition.FileChanges), Vervollständigung
// samt resolve, dpcc/expressionCompletion und dpcc/postfixTemplates (Shell.Composition.Completion), Hover,
// Parameterhilfe und Sprungziele (textDocument/definition, declaration, typeDefinition; Auftrag NAV: Strg+Klick, wenn
// dpcc der gewählte Code-Insight-Anbieter ist; ohne Ziel vorher dpcc/noTarget mit dem Grund). Keine Diagnosen, kein Compiler, keine Befehle (executeCommand), keine Refactorings, kein MCP,
// keine Absturzfälle (Rückbau R3).
// Vorladen beim Öffnen und Aktivieren (dpcc/prewarm, Shell.Composition.Prewarm): Baum und Units der uses im eigenen
// Thread; Destroy hält es vor allem anderen an.
// Client-Profil (E1, dpcc.Common.Lsp.ClientProfile, gehalten im Lebenszyklus): Capabilities je Profil, Fortschritt
// der Arbeitsbereiche über TLspProgressGate nur an Clients, die ihn annehmen, und dpcc/noTarget sowie
// dpcc/ideMembersWanted nur an das Plugin, RAD Studio und fremde Clients mit Opt-in (NotifyOwn).
// Mehrere Projektdateien in einem Ordner (E3.1): Fremde Clients bekommen die gemerkte Antwort, eine Rückfrage per
// window/showMessageRequest (TLspClientRequests, Shell.Composition.ProjectQuestion) oder eine Warnung; die Antwort
// lädt die Arbeitsbereiche des Ordners neu (ReloadFolder).
// Einstellungen per Pull (E3.5): Fremde Clients mit workspace.configuration werden nach initialized, bei
// didChangeConfiguration und für neue Ordner je Ordner nach dem Abschnitt "dpcc" gefragt
// (Shell.Composition.SettingsPull).
//
// Der Transport kommt von außen (Create bzw. CreateForStreams); diese Unit liegt im Package dpcc.Server. Dieselbe
// Wurzel läuft im Prozess der IDE (Shell.Composition.InProcess, Konzept Abschnitt 4.5) und in dpcc.LspServer.exe über
// stdin/stdout (Shell.LspServer.Host).

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Common.Logging.Contract,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Connection,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.FormatRoutines,
  dpcc.Common.Projects.Selection,
  dpcc.Common.Lsp.TextDocumentSync,
  dpcc.Common.Lsp.Hover,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.Definition,
  dpcc.Common.Lsp.CompiledUnits,
  dpcc.Common.Lsp.ClientRequests,
  Shell.Workspace.Setup,
  Shell.Composition.Channel,
  Shell.Composition.Protocol,
  Shell.Composition.Session,
  Shell.Composition.CoreBase,
  Shell.Composition.IndexArea,
  Shell.Composition.Ide,
  Shell.Composition.FileChanges,
  Shell.Composition.Completion,
  Shell.Composition.Prewarm,
  Shell.Composition.ProjectQuestion,
  Shell.Composition.SettingsPull;

type
  /// <summary>Teile des Completion-Servers; öffentliche Felder, weil nur die Wurzel sie setzt. Die Dienste der Teile
  /// sind Methoden, die die Felder erst beim Aufruf lesen. Destroy hält die Reihenfolge des Beendens.</summary>
  TShellCompletionServerParts = class
  public const
    /// <summary>Anfragen, die länger laufen, werden abgebrochen und gemeldet.</summary>
    cRequestTimeoutMs = 10000;
  private
    /// <summary>Teil von Destroy: gibt Features, Ordner und Index frei.</summary>
    procedure FreeFeatures;
    /// <summary>Teil von Destroy, wenn Anfragen noch laufen (a4): übergibt Verbindung, Features, Ordner und Index
    /// einem eigenen Thread, der sie freigibt, sobald die letzte dieser Anfragen endet, und dann OnLateRelease ruft.
    /// </summary>
    procedure ReleaseLater;
    function ReadText(const AFileName: string; out AText: string): Boolean;
    function BuildCapabilities: TJSONObject;
    /// <summary>Eigene Meldung (dpcc/noTarget, dpcc/ideMembersWanted) nur, wenn das Client-Profil sie erlaubt
    /// (E1.4); sonst wird AParams freigegeben.</summary>
    procedure NotifyOwn(const AMethod: string; AParams: TJSONObject);
    function CoreServices: TShellCoreBaseServices;
    function IndexServices: TShellIndexAreaServices;
    function SessionServices: TShellSessionServices;
    function IdeServices: TShellIdeServices;
    function FileChangesServices: TShellFileChangesServices;
    function CompletionServices: TShellCompletionServices;
    function PrewarmServices: TShellPrewarmServices;
    function ProjectQuestionServices: TShellProjectQuestionServices;
    /// <summary>E3.5: Was der Pull der Einstellungen braucht.</summary>
    function SettingsPullServices: TShellSettingsPullServices;
    /// <summary>E3.1: Lädt die Arbeitsbereiche des Ordners AFolder ohne feste Projektdatei neu (Antwort auf die
    /// Rückfrage); in der Nachrichtenschleife.</summary>
    procedure ReloadFolder(AFolder: string);
    procedure CreateDocuments;
    procedure CreateCore;
    procedure CreateIde;
    procedure CreateFeatures;
    procedure SettingsChanged(ASettings: TServerSettings);
    procedure NamespacesChanged(const ANamespaces: TArray<string>);
    function Queue(const AWork: TProc): Boolean;
    function NamingPrefixFor(const AUri: string; AKind: TNamingKind): string;
    function FormatRoutinesFor(const AUri: string): TArray<TFormatRoutine>;
    /// <summary>Units nur als .dcu für die uses-Klausel (S3): aus Suchpfaden des Projekts und Bibliothekspfad der
    /// Plattform; nil ohne Projekt oder solange CompiledUnits sammelt.</summary>
    function CompiledUnitsFor(const AFileName: string): TArray<TCompiledUnit>;
    /// <summary>Wurzel für relative Pfade in completion.schemaFiles: Ordner des Projekts zur Datei, sonst Wurzel ihres
    /// Arbeitsbereichs; '' ohne Arbeitsbereich.</summary>
    function SchemaRootFor(const AUri: string): string;
    procedure Initialized;
  public
    /// <summary>Logger, Transport und Anonymisierer.</summary>
    Channel: TShellServerChannel;
    Protocol: TShellProtocol;
    Session: TShellSession;
    Documents: IDocumentStore;
    TextDocumentSync: TLspTextDocumentSync;
    Core: TShellCoreBase;
    IndexArea: TShellIndexArea;
    Ide: TShellIde;
    /// <summary>Gemerkte Projektwahl über Neustarts (#46).</summary>
    Selection: TProjectSelection;
    /// <summary>E3.1: Anfragen des Servers an den Client (Antwort über die id).</summary>
    ClientRequests: TLspClientRequests;
    /// <summary>E3.1: Rückfrage bei mehreren Projektdateien; gezählt über ProjectChoice.</summary>
    ProjectQuestion: TShellProjectQuestion;
    ProjectChoice: IShellProjectChoice;
    /// <summary>E3.5: Einstellungen per workspace/configuration (nur Profil Generic); gezählt über SettingsPullRef.
    /// </summary>
    SettingsPull: TShellSettingsPull;
    SettingsPullRef: IInterface;
    FileChanges: TShellFileChanges;
    Completion: TShellCompletion;
    /// <summary>Verzeichnis der Units nur als .dcu (S3); sammelt im eigenen Thread.</summary>
    CompiledUnits: TCompiledUnitDirectory;
    Hover: TLspHover;
    SignatureHelp: TLspSignatureHelp;
    /// <summary>Sprungziele (NAV): Strg+Klick und „Deklaration suchen“, wenn dpcc der gewählte Anbieter ist.
    /// </summary>
    Definition: TLspDefinition;
    /// <summary>Vorladen beim Öffnen und Aktivieren (dpcc/prewarm): Baum und Units der uses im Hintergrund.</summary>
    Prewarm: TShellPrewarm;
    Connection: TJsonRpcConnection;
    /// <summary>Der Client hat keinen brauchbaren Ordner gemeldet (RAD Studio, #175).</summary>
    DeriveWorkspaces: Boolean;
    /// <summary>Liefen beim Ende der Schleife noch Anfragen (UnfinishedWork), wartet Destroy so lange weiter auf
    /// sie, bevor es Index und Features freigibt. 0 = nicht warten, Objekte stehen lassen. Der In-Process-Betrieb
    /// setzt eine Zeitgrenze, weil der Prozess (die IDE) weiterläuft.</summary>
    UnfinishedWaitMs: Cardinal;
    /// <summary>Destroy ließ Features und Index stehen, weil Anfragen auch nach UnfinishedWaitMs noch liefen; ihr
    /// Code muss dann geladen bleiben (In-Process-Modus).</summary>
    OnLeftWork: TProc;
    /// <summary>Gesetzt (In-Process-Modus): Was Destroy wegen laufender Anfragen stehen ließ, gibt ein eigener
    /// Thread frei, sobald sie enden (a4, Speicher-Optimierung Phase 2), und ruft danach OnLateRelease (aus jenem
    /// Thread). nil: stehen lassen wie bisher.</summary>
    OnLateRelease: TProc;
    /// <summary>Hält Wächter, Verbindung und Index-Threads an und gibt alle Teile rückwärts frei.</summary>
    destructor Destroy; override;
    /// <summary>Schickt eine Benachrichtigung an den Client.</summary>
    procedure NotifyClient(const AMethod: string; AParams: TJSONObject);
    /// <summary>Gemeinsamer Symbolindex; nil vor der Teilwurzel Index und nach dem Freigeben.</summary>
    function Index: ISymbolIndex;
  end;

  /// <summary>Wurzel des Completion-Servers.</summary>
  TShellCompletionServer = class
  private
    FParts: TShellCompletionServerParts;
    function GetDocuments: IDocumentStore;
  public
    /// <summary>Verdrahtet alle Teile am Transport ATransport mit dem Logger ALogger.</summary>
    constructor Create(const ATransport: IJsonRpcTransport; const ALogger: ILogger);
    destructor Destroy; override;
    /// <summary>Mit einem Paar aus Ein- und Ausgabe-Stream (Pipes, Speicher), etwa für Tests; mit AOwnsStreams gibt
    /// der Transport die Streams frei. Der Anonymisierer ist der Vorgabe-Anonymisierer.</summary>
    class function CreateForStreams(AInput, AOutput: TStream; AOwnsStreams: Boolean;
      const ALogger: ILogger): TShellCompletionServer; static;
    /// <summary>Verarbeitet Nachrichten bis exit oder Ende der Eingabe und liefert den Exit-Code.</summary>
    function Run: Integer;
    /// <summary>Gemeinsamer Symbolindex; nil vor dem Index und nach dem Freigeben.</summary>
    function Index: ISymbolIndex;
    property Documents: IDocumentStore read GetDocuments;
    /// <summary>Teile der Wurzel, für Tests und den In-Process-Modus.</summary>
    property Parts: TShellCompletionServerParts read FParts;
  end;

implementation

uses
  dpcc.Common.JsonRpc.Messages,
  dpcc.Common.JsonRpc.StreamTransport,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Diagnostics.Contract,
  dpcc.Common.Diagnostics.Anonymizer,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Index.Adapters.CacheDirectory,
  dpcc.Common.Lsp.IdeProject,
  dpcc.Common.Lsp.IdeTypes,
  dpcc.Common.Lsp.IdeUnits,
  dpcc.Common.Lsp.WatchedFiles,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.Names,
  dpcc.Common.Lsp.Lifecycle,
  dpcc.Common.Lsp.ClientProfile,
  dpcc.Common.Lsp.WorkDoneProgress,
  dpcc.Common.Lsp.WorkspaceFolders,
  dpcc.Common.Rules.Contract,
  System.IOUtils,
  Shell.Platform,
  Shell.Workspace,
  Shell.Composition.DocumentEvents,
  Shell.Composition.ClientStart,
  Shell.Composition.Settings,
  Shell.Composition.CompletionCapabilities;

/// <summary>Kanonischer Pfad für den Dokumentspeicher.</summary>
function CanonicalPath(const APath: string): string;
begin
  Result := TShellPlatform.CanonicalizePath(APath);
end;

{ TShellCompletionServerParts }

destructor TShellCompletionServerParts.Destroy;
var
  mUnfinished: Boolean;
begin
  // Globale Anbieter nur zurücknehmen, wenn noch die eigenen gesetzt sind: Im IDE-Prozess kann ein neuerer Server
  // sie schon ersetzt haben (Neustart).
  if IndexArea <> nil then
  begin
    IndexArea.ReleaseDeclaredProvider;
  end;
  // E3.1: Ab hier weder Rückfrage noch Neuladen nach einer Antwort.
  if ProjectQuestion <> nil then
  begin
    ProjectQuestion.Detach;
  end;
  // E3.5: ebenso keine Anfrage und keine Übernahme einer Antwort mehr.
  if SettingsPull <> nil then
  begin
    SettingsPull.Detach;
  end;
  // Zuerst: Eine laufende Übernahme und der Prüflauf der Ordner greifen auf Ordner und Verbindung zu. Stop wartet
  // auf beide, auch wenn die Objekte erst später freigegeben werden (ReleaseLater).
  if FileChanges <> nil then
  begin
    FileChanges.Stop;
  end;
  // Ebenso früh: Das Vorladen nutzt Ordner, Index und Diagnoselog; Stop bricht ab und wartet auf seinen Thread.
  if Prewarm <> nil then
  begin
    Prewarm.Stop;
  end;
  // Das Sammeln der .dcu-Units (S3) endet beim nächsten Ordner; freigegeben wird es mit den Features.
  if CompiledUnits <> nil then
  begin
    CompiledUnits.Stop;
  end;
  // Vor der Verbindung: Der Wächter der Einstellungen ruft Connection.
  if Core <> nil then
  begin
    Core.Configuration.StopWatching;
  end;
  // Liefen beim Ende noch Handler, die ihr Abbruchsignal nicht prüfen, nutzen sie Features und Ordner weiter. Im
  // IDE-Prozess endet der Prozess nicht: weiter warten (abgebrochen sind sie schon), dann freigeben.
  mUnfinished := (Connection <> nil) and Connection.UnfinishedWork;
  if mUnfinished and (UnfinishedWaitMs > 0) then
  begin
    mUnfinished := not Connection.WaitForUnfinishedWork(UnfinishedWaitMs);
    if not mUnfinished then
    begin
      Channel.Logger.Info('Beim Beenden noch laufende Anfragen sind fertig');
    end;
  end;
  // Laufen noch Anfragen und gibt ein späterer Thread frei (a4), braucht der die Verbindung, um auf sie zu warten.
  if not (mUnfinished and Assigned(OnLateRelease)) then
  begin
    FreeAndNil(Connection);
  end;
  if Protocol <> nil then
  begin
    Protocol.Dispatcher.Watchdog := nil;
  end;
  // Index-Threads anhalten, solange das Diagnoselog noch lebt: Ein abgebrochener Aufbau meldet sich dort.
  if Core <> nil then
  begin
    Core.StopIndexThreads;
  end;
  // Der Baum-Cache ist global; ohne Projekte gelten wieder die Vordefinitionen (#845).
  if Core <> nil then
  begin
    Core.ReleaseTreeProviders;
  end;
  if Protocol <> nil then
  begin
    Protocol.Dispatcher.Observer := nil;
  end;
  FreeAndNil(Session);
  if mUnfinished then
  begin
    // Speicher stehen lassen, statt ihn unter einem laufenden Handler freizugeben; der Gastgeber muss den Code
    // geladen lassen (OnLeftWork).
    if Assigned(OnLeftWork) then
    begin
      OnLeftWork();
    end;
    if Assigned(OnLateRelease) then
    begin
      Channel.Logger.Warning('Beim Beenden liefen noch Anfragen; ihre Objekte werden freigegeben, sobald sie enden');
      ReleaseLater;
    end
    else
    begin
      Channel.Logger.Warning('Beim Beenden liefen noch Anfragen; ihre Objekte werden nicht freigegeben');
    end;
  end
  else
  begin
    FreeFeatures;
  end;
  Channel := Default(TShellServerChannel);
  inherited;
end;

procedure TShellCompletionServerParts.FreeFeatures;
begin
  // Das Vorladen zuerst (sein Thread endet in Stop): Es nutzt Ordner und Index.
  FreeAndNil(Prewarm);
  // Ordner vor dem Index: ihre Index-Threads laufen noch.
  if Core <> nil then
  begin
    Core.FreeWorkspaces;
  end;
  FreeAndNil(Core);
  FreeAndNil(IndexArea);
  // Danach die Features; Protokoll und Absturzfälle zuletzt.
  FreeAndNil(Definition);
  FreeAndNil(SignatureHelp);
  FreeAndNil(Hover);
  FreeAndNil(Completion);
  // Nach der Vervollständigung, die es fragt.
  FreeAndNil(CompiledUnits);
  FreeAndNil(FileChanges);
  FreeAndNil(Ide);
  // E3.1: Die Rückfrage gibt sich selbst frei, sobald auch der Verteiler ihre offene Antwort loslässt.
  ProjectQuestion := nil;
  ProjectChoice := nil;
  SettingsPull := nil;
  SettingsPullRef := nil;
  FreeAndNil(ClientRequests);
  FreeAndNil(Selection);
  FreeAndNil(TextDocumentSync);
  Documents := nil;
  // Nach der Verbindung und dem Watchdog.
  FreeAndNil(Protocol);
end;

procedure TShellCompletionServerParts.ReleaseLater;
const
  /// <summary>So oft fragt der Thread, ob die Anfragen fertig sind.</summary>
  cStepMs = 1000;
var
  mLeft: TShellCompletionServerParts;
  mDone: TProc;
  mThread: TThread;
begin
  // Alles, was FreeFeatures freigibt, samt Verbindung (wartet auf die Anfragen) und Kanal (Logger) übernehmen; die
  // eigenen Felder leeren, damit Destroy nichts davon anfasst.
  mLeft := TShellCompletionServerParts.Create;
  mLeft.Channel := Channel;
  mLeft.Connection := Connection;
  mLeft.Protocol := Protocol;
  mLeft.Documents := Documents;
  mLeft.TextDocumentSync := TextDocumentSync;
  mLeft.Core := Core;
  mLeft.IndexArea := IndexArea;
  mLeft.Ide := Ide;
  mLeft.Selection := Selection;
  mLeft.ClientRequests := ClientRequests;
  mLeft.ProjectQuestion := ProjectQuestion;
  mLeft.ProjectChoice := ProjectChoice;
  mLeft.SettingsPull := SettingsPull;
  mLeft.SettingsPullRef := SettingsPullRef;
  mLeft.FileChanges := FileChanges;
  mLeft.Completion := Completion;
  mLeft.CompiledUnits := CompiledUnits;
  mLeft.Hover := Hover;
  mLeft.SignatureHelp := SignatureHelp;
  mLeft.Definition := Definition;
  mLeft.Prewarm := Prewarm;
  Connection := nil;
  Protocol := nil;
  Documents := nil;
  TextDocumentSync := nil;
  Core := nil;
  IndexArea := nil;
  Ide := nil;
  Selection := nil;
  ClientRequests := nil;
  ProjectQuestion := nil;
  ProjectChoice := nil;
  SettingsPull := nil;
  SettingsPullRef := nil;
  FileChanges := nil;
  Completion := nil;
  CompiledUnits := nil;
  Hover := nil;
  SignatureHelp := nil;
  Definition := nil;
  Prewarm := nil;
  mDone := OnLateRelease;
  mThread := TThread.CreateAnonymousThread(
    procedure
    begin
      TThread.NameThreadForDebugging('dpcc.Server (late release)');
      try
        while not mLeft.Connection.WaitForUnfinishedWork(cStepMs) do
        begin
          // weiter warten: die Anfragen sind abgebrochen, prüfen ihr Signal aber nicht
        end;
        mLeft.Channel.Logger.Info('Beim Beenden stehen gelassene Anfragen sind fertig; Index und Features frei');
        FreeAndNil(mLeft.Connection);
        mLeft.FreeFeatures;
        mLeft.Channel := Default(TShellServerChannel);
        mLeft.Free;
      except
        // Nie aus dem Thread heraus: Im IDE-Prozess fängt sonst niemand.
        on Exception do
          ;
      end;
      if Assigned(mDone) then
      begin
        mDone();
      end;
    end);
  mThread.Start;
end;

procedure TShellCompletionServerParts.NotifyClient(const AMethod: string; AParams: TJSONObject);
var
  mNotification: TJSONObject;
begin
  mNotification := TJsonRpcMessages.Notification(AMethod, AParams);
  try
    Channel.Transport.WriteMessage(mNotification);
  finally
    mNotification.Free;
  end;
end;

procedure TShellCompletionServerParts.NotifyOwn(const AMethod: string; AParams: TJSONObject);
begin
  if (Protocol <> nil) and not Protocol.Lifecycle.ClientCaps.OwnMessagesAllowed then
  begin
    AParams.Free;
    Channel.Logger.Debug(AMethod + ' nicht gesendet: Client ohne ' + TClientCaps.cExtensionsOption);
    Exit;
  end;
  NotifyClient(AMethod, AParams);
end;

function TShellCompletionServerParts.Index: ISymbolIndex;
begin
  Result := nil;
  if IndexArea <> nil then
  begin
    Result := IndexArea.Index;
  end;
end;

function TShellCompletionServerParts.ReadText(const AFileName: string; out AText: string): Boolean;
begin
  Result := Core.ReadText(AFileName, AText);
end;

function TShellCompletionServerParts.BuildCapabilities: TJSONObject;
begin
  // Aus dem Verteiler: gemeldet wird nur, was angemeldet ist. Eigen-Benachrichtigungen kennt der Verteiler nicht
  // als Liste; es sind die von Vervollständigung, Index und IDE-Nachrichten.
  // Je Client-Profil (E1.2, E1.4); der Lebenszyklus hat es vor diesem Aufruf gelesen.
  Result := TShellCompletionCapabilities.Build(Protocol.Dispatcher.Methods,
    [TLspCompletion.cPostfixTemplatesMethod, TIdeUnits.cMethod, TLspIdeTypes.cMethod, TLspIdeProject.cMethod,
     TLspDefinition.cNoTargetMethod, TShellPrewarm.cMethod], Protocol.Lifecycle.ClientCaps);
end;

procedure TShellCompletionServerParts.CreateDocuments;
var
  mServices: TShellProtocolServices;
begin
  mServices.Logger := Channel.Logger;
  mServices.TimeoutMs := cRequestTimeoutMs;
  // Closure statt Methode: Eine Funktion ohne Parameter würde sonst sofort aufgerufen.
  mServices.Capabilities :=
    function: TJSONObject
    begin
      Result := BuildCapabilities;
    end;
  Protocol := TShellProtocol.Create(mServices);
  Documents := TDocumentStore.Create(CanonicalPath);
  TextDocumentSync := TLspTextDocumentSync.Create(Documents);
  TextDocumentSync.Attach(Protocol.Dispatcher);
end;

function TShellCompletionServerParts.CoreServices: TShellCoreBaseServices;
var
  mLifecycle: TLspLifecycle;
  mLogger: ILogger;
begin
  Result := Default(TShellCoreBaseServices);
  Result.Logger := Channel.Logger;
  // E1.3: Den Fortschritt der Arbeitsbereiche (window/workDoneProgress/create, $/progress) bekommt nur ein Client,
  // der ihn annimmt (window.workDoneProgress, Plugin, RAD Studio); sonst steht er im Protokoll. Gefragt wird beim
  // ersten Aufbau, also nach initialize.
  mLifecycle := Protocol.Lifecycle;
  mLogger := Channel.Logger;
  Result.Transport := TLspProgressGate.Create(Channel.Transport,
    function: Boolean
    begin
      Result := mLifecycle.ClientCaps.ProgressAllowed;
    end,
    procedure(AText: string)
    begin
      mLogger.Info(AText);
    end);
  Result.Documents := Documents;
  Result.Index :=
    function: ISymbolIndex
    begin
      Result := Index;
    end;
  // Projektwahl, IDE und Index entstehen nach dem Kern; der Kern fragt erst beim Laden der Ordner.
  Result.SelectedProject :=
    function(const AOrigin: string): string
    begin
      Result := Selection.Project(AOrigin);
    end;
  Result.ActiveProject :=
    function: string
    begin
      Result := Ide.Project.ActiveProject;
    end;
  Result.IdeProject :=
    function: TLspIdeProject
    begin
      Result := Ide.Project;
    end;
  Result.IdeTypes :=
    function: IRuleIdeTypes
    begin
      Result := Ide.Types.Catalog;
    end;
  Result.IdeText :=
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := '';
      Result := (IndexArea <> nil) and IndexArea.IdeUnits.ReadText(AFileName, AText);
    end;
  Result.Selection :=
    function: TProjectSelection
    begin
      Result := Selection;
    end;
  Result.Anonymizer :=
    function: ILogAnonymizer
    begin
      Result := Channel.Anonymizer;
    end;
  Result.ClientName :=
    function: string
    begin
      Result := '';
      if Session <> nil then
      begin
        Result := Session.ClientName;
      end;
    end;
  Result.ProjectLoaded :=
    procedure
    begin
      IndexArea.ProjectLoaded;
    end;
  Result.IndexStageDone :=
    procedure(AProjectStage: Boolean)
    begin
      IndexArea.IndexStageDone(AProjectStage);
    end;
  Result.IndexEvent :=
    procedure(AText: string)
    begin
      // Absicherung: Beim Beenden ist das Diagnoselog schon fort.
      if Session <> nil then
      begin
        // Mit der Zeile „mem“ nach Start und Ende eines Aufbaus (a0).
        Session.Diagnostics.IndexEvent(AText);
      end;
    end;
  Result.SettingsChanged := SettingsChanged;
  // E3.1: Wahl unter mehreren Projektdateien (fremde Clients).
  Result.ProjectChoice :=
    function: IShellProjectChoice
    begin
      Result := ProjectChoice;
    end;
  // Im Thread der Nachrichtenschleife verarbeiten wie eine Meldung des Clients.
  Result.FilesChanged :=
    procedure(const AFiles: TArray<string>)
    begin
      Connection.Post(TLspWatchedFiles.Notification(AFiles));
    end;
end;

procedure TShellCompletionServerParts.SettingsChanged(ASettings: TServerSettings);
begin
  Protocol.Dispatcher.Watchdog.SetTimeout(ASettings.RequestTimeoutMs);
  Session.ApplySettings(ASettings);
end;

procedure TShellCompletionServerParts.CreateCore;
var
  mEvents: TShellDocumentEventServices;
begin
  Core := TShellCoreBase.Create(CoreServices);
  mEvents := Default(TShellDocumentEventServices);
  mEvents.Core :=
    function: TShellCoreBase
    begin
      Result := Core;
    end;
  // Ohne Compiler: CompileOnSave bleibt nil.
  mEvents.FileChanges :=
    function: TShellFileChanges
    begin
      Result := FileChanges;
    end;
  mEvents.DeriveWorkspaces :=
    function: Boolean
    begin
      Result := DeriveWorkspaces;
    end;
  TShellDocumentEvents.Attach(Documents, mEvents);
  Core.Attach(Protocol.Dispatcher);
end;

function TShellCompletionServerParts.Queue(const AWork: TProc): Boolean;
begin
  Result := (Connection <> nil) and Connection.Queue(AWork);
end;

procedure TShellCompletionServerParts.NamespacesChanged(const ANamespaces: TArray<string>);
begin
  Completion.Completion.Hooks.Namespaces := ANamespaces;
  Hover.Namespaces := ANamespaces;
  SignatureHelp.Namespaces := ANamespaces;
  Definition.Namespaces := ANamespaces;
end;

function TShellCompletionServerParts.IndexServices: TShellIndexAreaServices;
begin
  // Ohne Diagnosen und Compiler: IndexStarted, Refresh, Recheck, RefreshLater und ProjectStarted bleiben nil.
  Result := Default(TShellIndexAreaServices);
  Result.Dispatcher := Protocol.Dispatcher;
  Result.Core :=
    function: TShellCoreBase
    begin
      Result := Core;
    end;
  Result.Anonymizer :=
    function: ILogAnonymizer
    begin
      Result := Channel.Anonymizer;
    end;
  Result.NamespacesChanged := NamespacesChanged;
  Result.LibraryRootsChanged :=
    procedure(const ARoots: TArray<string>)
    begin
      Session.Diagnostics.SetLibraryRoots(ARoots);
    end;
  Result.Queue := Queue;
  // E3.5: Neue Ordner fragen ihre Einstellungen per workspace/configuration ab, entfernte vergessen ihre Antwort.
  Result.FoldersChanged :=
    procedure(const AAdded, ARemoved: TArray<TWorkspaceFolder>)
    var
      mFolder: TWorkspaceFolder;
      mRemoved: TArray<string>;
    begin
      if SettingsPull <> nil then
      begin
        SettingsPull.FoldersChanged(AAdded, ARemoved);
      end;
      // Fehler-Fix nach E3: Zurückgestellte Rückfragen entfernter Ordner entfallen.
      mRemoved := nil;
      for mFolder in ARemoved do
      begin
        mRemoved := mRemoved + [mFolder.Path];
      end;
      if (ProjectQuestion <> nil) and (Length(mRemoved) > 0) then
      begin
        ProjectQuestion.FoldersRemoved(mRemoved);
      end;
    end;
  // Fehler-Fix nach E3: Neue Ordner warten vor dem Anlegen auf ihre erste Antwort (Rückfrage erst danach).
  Result.FoldersAdding :=
    procedure(const AFolders: TArray<TWorkspaceFolder>)
    begin
      if SettingsPull <> nil then
      begin
        SettingsPull.Expect(AFolders);
      end;
    end;
  // Danach fragt die IDE-Seite nach den Mitgliedern der Units ohne Quelltext.
  Result.IndexFinished :=
    procedure
    begin
      if Ide <> nil then
      begin
        Ide.IndexFinished;
      end;
      // Während des Aufbaus gemeldetes Vorladen einmal nachholen.
      if Prewarm <> nil then
      begin
        Prewarm.IndexFinished;
      end;
    end;
end;

function TShellCompletionServerParts.SessionServices: TShellSessionServices;
begin
  Result.Logger := Channel.Logger;
  Result.Documents := Documents;
  Result.Index := Index;
  Result.Dispatcher := Protocol.Dispatcher;
  Result.IndexLoading :=
    function: Integer
    begin
      Result := Core.Workspaces.IndexLoading;
    end;
end;

function TShellCompletionServerParts.IdeServices: TShellIdeServices;
begin
  // Ohne Diagnosen: neue Präfixe und IDE-Typen lösen nichts aus (NamingChanged und TypesChanged bleiben nil).
  Result := Default(TShellIdeServices);
  Result.Logger := Channel.Logger;
  Result.Workspaces := Core.Workspaces;
  Result.IdeUnits := IndexArea.IdeUnits;
  Result.Index := Index;
  // dpcc/ideMembersWanted nur nach Client-Profil (E1.4).
  Result.Notify := NotifyOwn;
end;

function TShellCompletionServerParts.FileChangesServices: TShellFileChangesServices;
begin
  Result := Default(TShellFileChangesServices);
  Result.Logger := Channel.Logger;
  Result.Workspaces := Core.Workspaces;
  Result.Transport := Channel.Transport;
  Result.Configuration := Core.Configuration;
  // Ohne Diagnosen nichts neu zu prüfen.
  Result.RefreshLater :=
    procedure
    begin
    end;
  Result.Typed :=
    procedure
    begin
    end;
  Result.Affected :=
    procedure(const AFiles: TArray<string>)
    begin
    end;
  // L2: Ordner außerhalb der beobachteten Wurzeln; Ergebnisse in der Nachrichtenschleife.
  Result.Queue :=
    function(AWork: TProc): Boolean
    begin
      Result := Queue(AWork);
    end;
end;

procedure TShellCompletionServerParts.CreateIde;
begin
  Ide := TShellIde.Create(IdeServices);
  Ide.Attach(Protocol.Dispatcher);
  // Projektwahl je Benutzer über Neustarts (#46).
  Selection := TProjectSelection.Create(TPath.Combine(TIndexCacheDirectory.DefaultRoot, 'projektauswahl.json'));
  // E3.1: Anfragen an den Client und die Rückfrage bei mehreren Projektdateien (nur Profil Generic).
  ClientRequests := TLspClientRequests.Create(Channel.Transport, Protocol.Dispatcher);
  ProjectQuestion := TShellProjectQuestion.Create(ProjectQuestionServices);
  ProjectChoice := ProjectQuestion;
  // Fehler-Fix nach E3: Eine Rückfrage, die auf eine Pull-Antwort wartet, kommt nach der Frist mit dem nächsten
  // Dokumentereignis (der Server hat keinen eigenen Zeitgeber in der Nachrichtenschleife).
  Documents.Subscribe(
    procedure(AKind: TDocumentEventKind; const ADocument: ITextDocument)
    begin
      if ProjectQuestion <> nil then
      begin
        ProjectQuestion.Resume;
      end;
    end);
  // E3.5: Einstellungen des Editors per workspace/configuration (nur Profil Generic mit der Fähigkeit).
  SettingsPull := TShellSettingsPull.Create(SettingsPullServices);
  SettingsPullRef := SettingsPull;
  FileChanges := TShellFileChanges.Create(FileChangesServices);
  FileChanges.Attach(Protocol.Dispatcher);
end;

function TShellCompletionServerParts.ProjectQuestionServices: TShellProjectQuestionServices;
begin
  Result := Default(TShellProjectQuestionServices);
  Result.Logger := Channel.Logger;
  Result.ClientCaps :=
    function: TClientCaps
    begin
      Result := Default(TClientCaps);
      if Protocol <> nil then
      begin
        Result := Protocol.Lifecycle.ClientCaps;
      end;
    end;
  Result.Requests :=
    function: TLspClientRequests
    begin
      Result := ClientRequests;
    end;
  Result.Selection :=
    function: TProjectSelection
    begin
      Result := Selection;
    end;
  Result.ReloadFolder := ReloadFolder;
  // Fehler-Fix nach E3: Rückfrage erst nach der ersten Antwort auf workspace/configuration.
  Result.PullPending :=
    function(AFolder: string): Boolean
    begin
      Result := (SettingsPull <> nil) and SettingsPull.FirstAnswerPending(AFolder);
    end;
  // E3.3: Meldung „keine Delphi-Installation“ an fremde Clients, erst nach initialize.
  Result.Notify :=
    procedure(AMethod: string; AParams: TJSONObject)
    begin
      NotifyClient(AMethod, AParams);
    end;
  Result.Initialized :=
    function: Boolean
    begin
      Result := (Protocol <> nil) and (Protocol.Lifecycle.InitializeParams <> nil);
    end;
end;

function TShellCompletionServerParts.SettingsPullServices: TShellSettingsPullServices;
begin
  Result := Default(TShellSettingsPullServices);
  Result.Logger := Channel.Logger;
  Result.ClientCaps :=
    function: TClientCaps
    begin
      Result := Default(TClientCaps);
      if Protocol <> nil then
      begin
        Result := Protocol.Lifecycle.ClientCaps;
      end;
    end;
  Result.Requests :=
    function: TLspClientRequests
    begin
      Result := ClientRequests;
    end;
  Result.Settings :=
    function: TShellSettings
    begin
      Result := nil;
      if Core <> nil then
      begin
        Result := Core.Settings;
      end;
    end;
  // Fehler-Fix nach E3: Nach der ersten Antwort holt die Rückfrage nach, was auf sie gewartet hat.
  Result.Settled :=
    procedure
    begin
      if ProjectQuestion <> nil then
      begin
        ProjectQuestion.Resume;
      end;
    end;
end;

procedure TShellCompletionServerParts.ReloadFolder(AFolder: string);
var
  mWorkspace: TShellWorkspace;
  mFolder: string;
begin
  if Core = nil then
  begin
    Exit;
  end;
  mFolder := ExcludeTrailingPathDelimiter(AFolder);
  // Nur Arbeitsbereiche ohne feste Projektdatei: Projekte einer Gruppe und Einträge des Plugins bleiben.
  for mWorkspace in Core.Workspaces.Items.ToArray do
  begin
    if (mWorkspace.Setup.ProjectFile = '') and SameText(ExcludeTrailingPathDelimiter(mWorkspace.Root), mFolder) then
    begin
      mWorkspace.Reload;
    end;
  end;
end;

function TShellCompletionServerParts.NamingPrefixFor(const AUri: string; AKind: TNamingKind): string;
var
  mWorkspace: TShellWorkspace;
  mProject: TProjectInfo;
  mContext: TIdeProjectContext;
  mFound: Boolean;
begin
  // Präfix der Namensvorschläge (#452): Vorgabe der Projektdatei .dpcc aus der IDE, sonst die Zählung im Index.
  System.TMonitor.Enter(Core.Workspaces.Lock);
  try
    mWorkspace := Core.Workspaces.WorkspaceOf(TDocumentUris.ToPath(AUri));
    mFound := (mWorkspace <> nil) and mWorkspace.State.Project(mProject);
  finally
    System.TMonitor.Exit(Core.Workspaces.Lock);
  end;
  if mFound and Ide.Project.Find(mProject.FileName, mContext) and mContext.HasNaming[AKind] then
  begin
    Exit(mContext.Naming[AKind]);
  end;
  Result := TCompletionNames.NamingPrefix(IndexArea.EditorIndex, AKind);
end;

function TShellCompletionServerParts.FormatRoutinesFor(const AUri: string): TArray<TFormatRoutine>;
var
  mWorkspace: TShellWorkspace;
  mProject: TProjectInfo;
  mContext: TIdeProjectContext;
  mFound: Boolean;
begin
  // Formatfunktionen (format-args in der Parameterhilfe): Vorgaben und die des IDE-Projekts. "formatMethods" aus
  // den Regeloptionen fehlt hier, weil die Wurzel keine Regel-Engine kennt.
  Result := TFormatRoutines.Defaults;
  System.TMonitor.Enter(Core.Workspaces.Lock);
  try
    mWorkspace := Core.Workspaces.WorkspaceOf(TDocumentUris.ToPath(AUri));
    mFound := (mWorkspace <> nil) and mWorkspace.State.Project(mProject);
  finally
    System.TMonitor.Exit(Core.Workspaces.Lock);
  end;
  if mFound and Ide.Project.Find(mProject.FileName, mContext) then
  begin
    Result := Result + mContext.FormatFunctions;
  end;
end;

function TShellCompletionServerParts.SchemaRootFor(const AUri: string): string;
var
  mWorkspace: TShellWorkspace;
  mProject: TProjectInfo;
begin
  Result := '';
  System.TMonitor.Enter(Core.Workspaces.Lock);
  try
    mWorkspace := Core.Workspaces.Pick(TDocumentUris.ToPath(AUri));
    if mWorkspace <> nil then
    begin
      Result := mWorkspace.Root;
      if mWorkspace.State.Project(mProject) and (mProject.FileName <> '') then
      begin
        Result := ExtractFileDir(mProject.FileName);
      end;
    end;
  finally
    System.TMonitor.Exit(Core.Workspaces.Lock);
  end;
end;

function TShellCompletionServerParts.CompiledUnitsFor(const AFileName: string): TArray<TCompiledUnit>;
var
  mWorkspace: TShellWorkspace;
  mProject: TProjectInfo;
  mLibraryPaths: TArray<string>;
  mFound: Boolean;
begin
  Result := nil;
  mLibraryPaths := nil;
  System.TMonitor.Enter(Core.Workspaces.Lock);
  try
    mWorkspace := Core.Workspaces.Pick(AFileName);
    mFound := (mWorkspace <> nil) and mWorkspace.State.Project(mProject);
    if mFound then
    begin
      // Bibliothekspfad wie für den Compiler: aus der IDE (Plugin), aus -U der dccOptions (Server-Betrieb), sonst aus
      // der Registry der Installation.
      mLibraryPaths := mWorkspace.State.Install.LibraryPaths;
    end;
  finally
    System.TMonitor.Exit(Core.Workspaces.Lock);
  end;
  if mFound and (CompiledUnits <> nil) then
  begin
    CompiledUnits.Lookup(mProject.SearchPaths + mLibraryPaths, Result);
  end;
end;

function TShellCompletionServerParts.CompletionServices: TShellCompletionServices;
var
  mCore: TShellCoreBase;
begin
  mCore := Core;
  Result := Default(TShellCompletionServices);
  Result.Documents := Documents;
  // Mit den Ersatz-Units der IDE: Mitglieder von Typen aus Packages ohne Quelltext.
  Result.Index := IndexArea.EditorIndex;
  Result.EnsureUnit := mCore.Folders.EnsureUnitFunc();
  Result.ReadText := ReadText;
  Result.CompletionSettingsFor :=
    function(const AUri: string): TCompletionSettings
    begin
      Result := mCore.Settings.Completion(AUri);
    end;
  // Nur für Postfix-Vorlagen (Inline-Variablen).
  Result.RefactoringSettingsFor :=
    function(const AUri: string): TRefactoringSettings
    begin
      Result := mCore.Settings.Refactoring(AUri);
    end;
  Result.LanguageLevelFor := mCore.Language.LanguageLevelFor;
  Result.NamingFor := NamingPrefixFor;
  Result.IdeTypesFor :=
    function: TArray<TIdeTypeEntry>
    begin
      Result := Ide.Types.Catalog.Entries;
    end;
  Result.HintsFor :=
    function(const AUri: string): THintSettings
    begin
      Result := mCore.Settings.Hints(AUri);
    end;
  Result.DocCommentsFor := mCore.Language.DocCommentsFor;
  Result.SymbolsFor := mCore.Directives.ConditionalContext();
  Result.Notify := NotifyClient;
  Result.Log :=
    procedure(const AText: string)
    begin
      Channel.Logger.Debug(AText);
    end;
  Result.SchemaRootFor := SchemaRootFor;
  // Wissensdienst (dpcc/declaringUnits): Suchpfade, Projekt-Units und Namespaces des Projekts zur Datei.
  Result.ProjectFor :=
    function(const AFileName: string; out AProject: TProjectInfo): Boolean
    var
      mWorkspace: TShellWorkspace;
    begin
      System.TMonitor.Enter(mCore.Workspaces.Lock);
      try
        mWorkspace := mCore.Workspaces.Pick(AFileName);
        Result := (mWorkspace <> nil) and mWorkspace.State.Project(AProject);
      finally
        System.TMonitor.Exit(mCore.Workspaces.Lock);
      end;
      if not Result then
      begin
        AProject := Default(TProjectInfo);
      end;
    end;
end;

function TShellCompletionServerParts.PrewarmServices: TShellPrewarmServices;
var
  mCore: TShellCoreBase;
begin
  mCore := Core;
  Result := Default(TShellPrewarmServices);
  Result.Documents := Documents;
  // Derselbe Index und dasselbe Nachladen wie hover, definition und completion. Die Teile leben, bis Destroy das
  // Vorladen angehalten hat (Stop vor Session, Index und Ordnern).
  Result.Index :=
    function: ISymbolIndex
    begin
      Result := nil;
      if IndexArea <> nil then
      begin
        Result := IndexArea.EditorIndex;
      end;
    end;
  Result.EnsureUnit := mCore.Folders.EnsureUnitFunc();
  Result.Namespaces :=
    function: TArray<string>
    begin
      Result := nil;
      if Definition <> nil then
      begin
        Result := Definition.Namespaces;
      end;
    end;
  Result.IndexBuilding :=
    function: Boolean
    begin
      Result := (mCore.Workspaces.IndexLoading >= 0) or mCore.Workspaces.ProjectIndexPending;
    end;
  Result.Log :=
    procedure(AText: string)
    begin
      if Session <> nil then
      begin
        Session.Diagnostics.IndexEvent(AText);
      end;
    end;
  Result.DocumentLabel :=
    function(AFileName: string): string
    begin
      Result := '';
      if Session <> nil then
      begin
        Result := Session.Diagnostics.DocumentLabel(AFileName);
      end;
    end;
end;

procedure TShellCompletionServerParts.CreateFeatures;
var
  mCore: TShellCoreBase;
  mLifecycle: TLspLifecycle;
  mClientCaps: TFunc<TClientCaps>;
begin
  // Form der Antworten je Client (E2.1, E2.3, E2.4); gefragt wird je Anfrage, weil initialize erst nach dem Aufbau
  // kommt.
  mLifecycle := Protocol.Lifecycle;
  mClientCaps :=
    function: TClientCaps
    begin
      Result := mLifecycle.ClientCaps;
    end;
  mCore := Core;
  Completion := TShellCompletion.Create(CompletionServices);
  Completion.Completion.ClientCaps := mClientCaps;
  // S3: Units nur als .dcu in der uses-Klausel; gesammelt im eigenen Thread, die Anfrage wartet nie.
  CompiledUnits := TCompiledUnitDirectory.Create;
  CompiledUnits.OnLog :=
    procedure(const AText: string)
    begin
      Channel.Logger.Info(AText);
    end;
  Completion.Completion.Hooks.CompiledUnitsFor := CompiledUnitsFor;
  // K6: Platzhalter im Formatstring mit denselben Formatroutinen wie die Parameterhilfe.
  Completion.Completion.Hooks.FormatRoutinesFor := FormatRoutinesFor;
  // S1: Solange der Index lädt, aus nicht eingebundenen Units nur Treffer am Namens- oder Wortanfang (wie bei
  // Definition.Indexing).
  Completion.Completion.Hooks.IndexingFor :=
    function: Boolean
    begin
      Result := (mCore.Workspaces.IndexLoading >= 0) or mCore.Workspaces.ProjectIndexPending;
    end;
  Completion.Attach(Protocol.Dispatcher);
  Hover := TLspHover.Create(Documents, IndexArea.EditorIndex, ReadText, mCore.Folders.EnsureUnitFunc());
  Hover.VersionProvider := mCore.Language.DelphiVersionFor;
  Hover.HintsFor :=
    function(const AUri: string): THintSettings
    begin
      Result := mCore.Settings.Hints(AUri);
    end;
  // Seit Rückbau R3 ohne Begründungen (Rationale), DataSet-Hinweise, "neu zugewiesen" und Doku-Links.
  Hover.SymbolsFor := mCore.Directives.ConditionalContext();
  Hover.Attach(Protocol.Dispatcher);
  SignatureHelp := TLspSignatureHelp.Create(Documents, IndexArea.EditorIndex, ReadText,
    mCore.Folders.EnsureUnitFunc());
  SignatureHelp.FormatRoutinesFor := FormatRoutinesFor;
  SignatureHelp.ClientCaps := mClientCaps;
  SignatureHelp.Attach(Protocol.Dispatcher);
  // Sprungziele wie beim Hover (NAV): derselbe Index samt gleichnamigen Units (L2); kalte Units lädt die
  // Namensauflösung über EnsureUnit nach (nur die gesuchte), ReadText für Sprünge aus Formulardateien.
  Definition := TLspDefinition.Create(Documents, IndexArea.EditorIndex, mCore.Folders.EnsureUnitFunc());
  Definition.ReadText := ReadText;
  Definition.ClientCaps := mClientCaps;
  // Kein Ziel: dpcc/noTarget mit Grund vor der leeren Antwort, im Thread der Anfrage über denselben Transport; nur
  // nach Client-Profil (E1.4).
  Definition.Notify := NotifyOwn;
  Definition.Indexing :=
    function: Boolean
    begin
      Result := (mCore.Workspaces.IndexLoading >= 0) or mCore.Workspaces.ProjectIndexPending;
    end;
  Definition.Attach(Protocol.Dispatcher);
  // Vorladen beim Öffnen und Aktivieren (dpcc/prewarm): Baum und Units der uses im eigenen Thread, damit die erste
  // Anfrage nach dem Öffnen nichts nachladen muss.
  Prewarm := TShellPrewarm.Create(PrewarmServices);
  Prewarm.Attach(Protocol.Dispatcher);
end;

procedure TShellCompletionServerParts.Initialized;
var
  mStart: TShellClientStartParts;
begin
  mStart := Default(TShellClientStartParts);
  mStart.Logger := Channel.Logger;
  mStart.Lifecycle := Protocol.Lifecycle;
  mStart.Session := Session;
  mStart.Core := Core;
  mStart.IdeProject := Ide.Project;
  mStart.FileChanges := FileChanges;
  mStart.Hover := Hover;
  mStart.Completion := Completion.Completion;
  mStart.SetDeriveWorkspaces :=
    procedure(ADerive: Boolean)
    begin
      DeriveWorkspaces := ADerive;
    end;
  // Fehler-Fix nach E3: Vor dem ersten Laden merken, welche Ordner gleich gefragt werden; ihre Rückfrage wartet.
  SettingsPull.Expect(TLspWorkspaceFolders.FromInitialize(Protocol.Lifecycle.InitializeParams));
  TShellClientStart.Initialized(mStart);
  // E3.5: Erst nach dem ersten Laden fragen; die Ordner laden ohne Warten mit dem, was schon da ist.
  SettingsPull.Initialized(TLspWorkspaceFolders.FromInitialize(Protocol.Lifecycle.InitializeParams));
end;

{ TShellCompletionServer }

constructor TShellCompletionServer.Create(const ATransport: IJsonRpcTransport; const ALogger: ILogger);
var
  mParts: TShellCompletionServerParts;
begin
  inherited Create;
  mParts := TShellCompletionServerParts.Create;
  FParts := mParts;
  mParts.Channel.Transport := ATransport;
  mParts.Channel.Logger := ALogger;
  // Reihenfolge: Protokoll und Dokumente, Kern, Index, Sitzung, IDE, Features. Die Dienste fragen spätere Teile
  // erst beim Aufruf.
  mParts.CreateDocuments;
  mParts.CreateCore;
  mParts.IndexArea := TShellIndexArea.Create(mParts.IndexServices);
  mParts.Session := TShellSession.Create(mParts.SessionServices, TShellCompletionServerParts.cRequestTimeoutMs);
  mParts.CreateIde;
  mParts.CreateFeatures;
  mParts.Protocol.Lifecycle.OnInitialized := mParts.Initialized;
  mParts.Connection := TJsonRpcConnection.Create(mParts.Channel.Transport, mParts.Protocol.Dispatcher);
  mParts.Connection.OnError :=
    procedure(const AError: Exception)
    begin
      mParts.Channel.Logger.Error('Fehler bei der Verarbeitung: ' + mParts.Session.DescribeFailure(AError));
    end;
  mParts.Protocol.Lifecycle.OnExit :=
    procedure
    begin
      mParts.Session.EndReason := TDiagnosticEndReason.Clean;
      mParts.Connection.Stop;
    end;
end;

destructor TShellCompletionServer.Destroy;
begin
  FreeAndNil(FParts);
  inherited;
end;

class function TShellCompletionServer.CreateForStreams(AInput, AOutput: TStream; AOwnsStreams: Boolean;
  const ALogger: ILogger): TShellCompletionServer;
begin
  Result := TShellCompletionServer.Create(TJsonRpcStreamTransport.Create(AInput, AOutput, AOwnsStreams), ALogger);
  // Er sammelt die Namen der Projekte für den anonymen Status (#1356).
  Result.FParts.Channel.Anonymizer := TLogAnonymizer.Create(TProcessInfo.IdentityNames);
end;

function TShellCompletionServer.Run: Integer;
begin
  Result := FParts.Session.Run(FParts.Connection, FParts.Protocol.Lifecycle);
end;

function TShellCompletionServer.Index: ISymbolIndex;
begin
  Result := FParts.Index;
end;

function TShellCompletionServer.GetDocuments: IDocumentStore;
begin
  Result := FParts.Documents;
end;

end.
