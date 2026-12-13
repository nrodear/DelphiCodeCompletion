unit Shell.Composition.FileChanges;

// Internals-Rolle Shell: Dateiänderungen. Meldungen des Clients und des eigenen Beobachters (workspace/
// didChangeWatchedFiles) ordnet es ein: Einstellungsdateien lesen neu, Projektdateien laden ihren Ordner neu,
// Quelltexte aktualisieren den Index (#500, #264). Ungespeicherte Stände gehen nach der Tipp-Pause in den Index
// (#492), auch ein beim Öffnen schon ungespeicherter Stand; geänderte uses prüfen offene Units neu (#896).
// L2: Ordner außerhalb der beobachteten Wurzeln (Suchpfade anderer Repositories, Fremdquellen der Bibliothek,
// Zusatzordner, $(BDS)) prüft der Server selbst: bei Ereignissen aus dem Editor höchstens alle 10 s, in einem
// eigenen Thread (TShellFolderStamps). Was sich dort geändert hat, geht wie eine Meldung des Beobachters durch Handle.
// Lebensdauer: Die Übernahme nach der Tipp-Pause meldet sich an jedem Arbeitsbereich als Nutzer an (HoldAll), ein
// entfernter wird erst danach freigegeben. Stop beendet Tipp-Pause und Prüflauf, bevor Verbindung und Ordner
// abgebaut werden; eingereihte Ergebnisse eines Prüflaufs tun danach nichts mehr. Beim Schließen einer Datei gilt
// ihr Stand der Platte erst, wenn keine Übernahme ihres Editor-Stands mehr läuft (TLspIndexRefresh.Closed).

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.WatchedFiles,
  dpcc.Common.Lsp.IndexRefresh,
  Shell.Workspace,
  Shell.Workspace.Listings,
  Shell.Composition.Workspaces,
  Shell.Composition.Configuration;

type
  TShellFileChangesProc = reference to procedure;
  TShellFileChangesFilesProc = reference to procedure(const AFiles: TArray<string>);

  /// <summary>Was die Dateiänderungen von der Komposition brauchen.</summary>
  TShellFileChangesServices = record
    Logger: ILogger;
    Workspaces: TShellWorkspaceRegistry;
    Transport: IJsonRpcTransport;
    Configuration: TShellConfiguration;
    /// <summary>Offene Dateien gebündelt neu prüfen.</summary>
    RefreshLater: TShellFileChangesProc;
    /// <summary>Im Editor getippt: Die Projektprüfung macht Platz (#1247).</summary>
    Typed: TShellFileChangesProc;
    /// <summary>Gespeichert oder von außen geändert: die Dateien und ihre Nutzer neu prüfen (#1247).</summary>
    Affected: TShellFileChangesFilesProc;
    /// <summary>Optional (L2): reiht Arbeit in die Nachrichtenschleife ein; False ohne Verbindung. Ohne: keine
    /// Prüfung der Ordner außerhalb der beobachteten Wurzeln.</summary>
    Queue: TFunc<TProc, Boolean>;
  end;

  /// <summary>Endezeichen, das Prüf-Thread und eingereihte Arbeit teilen; es überlebt TShellFileChanges.</summary>
  IShellStopFlag = interface
    ['{5B0E7C32-9A41-4E86-B7D3-1F6A28C4E950}']
    function Stopped: Boolean;
    procedure Stop;
  end;

  /// <summary>Dateiänderungen von außen und aus dem Editor für Index, Ordner und Einstellungen.</summary>
  TShellFileChanges = class
  private
    FServices: TShellFileChangesServices;
    FWatchedFiles: TLspWatchedFiles;
    FIndexRefresh: TLspIndexRefresh;
    FUsesChanges: TLspUsesChanges;
    /// <summary>L2: Stände der Ordner außerhalb der beobachteten Wurzeln, ihr Prüf-Thread und wann er wieder darf.
    /// FStamps nutzt nur der Prüf-Thread; FScanThread und FNextScan stehen unter FScanLock (Stop kann aus einem
    /// anderen Thread kommen als die Ereignisse des Editors).</summary>
    FStamps: TShellFolderStamps;
    FScanLock: TObject;
    FScanThread: TThread;
    FNextScan: UInt64;
    FStop: IShellStopFlag;
    /// <summary>Startet die Prüfung der Ordner, wenn sie fällig ist und keine läuft.</summary>
    procedure ScanLater;
    /// <summary>Rumpf des Prüf-Threads: Ordner aller Arbeitsbereiche gegen den Index.</summary>
    procedure ScanFolders;
    /// <summary>Nach der Tipp-Pause: ungespeicherten Stand in alle Ordner, die die Datei kennen.</summary>
    procedure ApplyTypedText(const AFileName, AText: string);
    /// <summary>Kennt der Index eines Arbeitsbereichs die Pascal-Quelle AFileName mit einem anderen Stand als AText
    /// (beim Öffnen schon ungespeichert geändert)? Nur Kopf und Prüfsumme, nichts wird eingelesen.</summary>
    function DiffersFromIndex(const AFileName, AText: string): Boolean;
    procedure RefreshFailed(E: Exception);
    /// <summary>Ordnet eine Änderung ein: Einstellungen, Projektdatei (AReload) oder Quelltext (ASources).
    /// </summary>
    procedure Classify(const AChange: TFileChange; AReload: TList<TShellWorkspace>; ASources: TList<TFileChange>);
    /// <summary>Lädt die Ordner mit geänderter Projektdatei neu.</summary>
    procedure ReloadWorkspaces(AReload: TList<TShellWorkspace>);
    /// <summary>Geänderte Quelltexte in den Index und in die Projektprüfung.</summary>
    procedure ApplySources(const ASources: TArray<TFileChange>);
    /// <summary>Beendet die Tipp-Pause und wartet auf eine laufende Übernahme.</summary>
    procedure StopRefresh;
  protected
    /// <summary>Ordner und Index für einen Prüflauf, unter der Sperre des Registers gelesen; False ohne beides.
    /// Virtuell, damit Tests den Prüflauf an dieser Stelle anhalten können.</summary>
    function ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean; virtual;
    /// <summary>Ungespeicherten Text in einen Arbeitsbereich; läuft außerhalb der Sperre des Registers, der
    /// Arbeitsbereich ist als Nutzer angemeldet. Virtuell für Tests.</summary>
    function ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean; virtual;
  public
    constructor Create(const AServices: TShellFileChangesServices);
    destructor Destroy; override;
    /// <summary>Meldet didChangeWatchedFiles am Dispatcher an.</summary>
    procedure Attach(ADispatcher: TJsonRpcDispatcher);
    /// <summary>Meldet die Beobachtung beim Client an, sofern er sie kann.</summary>
    procedure RegisterWatchers(const AInitializeParams: TJSONObject);
    /// <summary>Beendet Tipp-Pause und Prüflauf und wartet auf beide; zuerst beim Beenden, vor Verbindung und
    /// Ordnern, die beide nutzen. Danach startet kein Prüflauf mehr, und schon eingereihte Ergebnisse tun nichts.
    /// Mehrfach aufrufbar; nicht unter der Sperre des Registers aufrufen (der Prüflauf nimmt sie).</summary>
    procedure Stop;
    /// <summary>Dateiänderungen von außen: Projektdateien laden neu, Quelltexte aktualisieren den Index.</summary>
    procedure Handle(const AChanges: TArray<TFileChange>);
    /// <summary>Dokument im Editor geöffnet, geändert oder geschlossen: Tipp-Pause bzw. Stand der Platte (#492).
    /// </summary>
    procedure DocumentEvent(AKind: TDocumentEventKind; const AFileName, AText: string);
  public const
    /// <summary>Höchstens so oft prüft der Server die Ordner außerhalb der beobachteten Wurzeln (L2).</summary>
    cScanIntervalMs = 10000;
  end;

implementation

uses
  System.StrUtils,
  System.SyncObjs,
  dpcc.Common.Index.Adapters.DiskFileSystem,
  dpcc.Common.Index.Cache,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Text.LogMarks;

type
  TShellStopFlag = class(TInterfacedObject, IShellStopFlag)
  private
    FStopped: Integer;
  public
    function Stopped: Boolean;
    procedure Stop;
  end;

function TShellStopFlag.Stopped: Boolean;
begin
  Result := TInterlocked.CompareExchange(FStopped, 0, 0) <> 0;
end;

procedure TShellStopFlag.Stop;
begin
  TInterlocked.Exchange(FStopped, 1);
end;

constructor TShellFileChanges.Create(const AServices: TShellFileChangesServices);
begin
  inherited Create;
  FServices := AServices;
  FScanLock := TObject.Create;
  FStop := TShellStopFlag.Create;
  FWatchedFiles := TLspWatchedFiles.Create(FServices.Transport);
  FWatchedFiles.OnChanged := Handle;
  FUsesChanges := TLspUsesChanges.Create;
  FIndexRefresh := TLspIndexRefresh.Create(TLspIndexRefresh.cDefaultDelayMs, ApplyTypedText);
  FIndexRefresh.OnError := RefreshFailed;
  FStamps := TShellFolderStamps.Create;
end;

destructor TShellFileChanges.Destroy;
begin
  // Derselbe Weg wie beim Beenden: Übernahme und Prüflauf enden, bevor ihre Teile freigegeben werden.
  Stop;
  FreeAndNil(FStamps);
  FreeAndNil(FWatchedFiles);
  FreeAndNil(FScanLock);
  inherited Destroy;
end;

procedure TShellFileChanges.Stop;
var
  mThread: TThread;
begin
  // Zuerst das Zeichen: Kein neuer Prüflauf, der laufende endet am nächsten Ordner, Eingereihtes tut nichts.
  if FStop <> nil then
  begin
    FStop.Stop;
  end;
  StopRefresh;
  if FScanLock = nil then
  begin
    Exit;
  end;
  System.TMonitor.Enter(FScanLock);
  try
    mThread := FScanThread;
    FScanThread := nil;
  finally
    System.TMonitor.Exit(FScanLock);
  end;
  // Außerhalb aller Sperren warten: Der Prüflauf nimmt die Sperre des Registers.
  if mThread <> nil then
  begin
    mThread.WaitFor;
    mThread.Free;
  end;
end;

procedure TShellFileChanges.ScanLater;
begin
  if not Assigned(FServices.Queue) then
  begin
    Exit;
  end;
  System.TMonitor.Enter(FScanLock);
  try
    if FStop.Stopped or (TThread.GetTickCount64 < FNextScan) then
    begin
      Exit;
    end;
    if FScanThread <> nil then
    begin
      if not FScanThread.Finished then
      begin
        Exit;
      end;
      FreeAndNil(FScanThread);
    end;
    FNextScan := TThread.GetTickCount64 + cScanIntervalMs;
    FScanThread := TThread.CreateAnonymousThread(ScanFolders);
    FScanThread.FreeOnTerminate := False;
    FScanThread.Start;
  finally
    System.TMonitor.Exit(FScanLock);
  end;
end;

function TShellFileChanges.ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean;
var
  mWorkspace: TShellWorkspace;
begin
  AFolders := nil;
  AIndex := nil;
  System.TMonitor.Enter(FServices.Workspaces.Lock);
  try
    // Nach FreeWorkspaces (Beenden) gibt es nichts mehr zu prüfen.
    if FServices.Workspaces.Items <> nil then
    begin
      for mWorkspace in FServices.Workspaces.Items do
      begin
        AFolders := AFolders + mWorkspace.ScanFolders;
        if AIndex = nil then
        begin
          AIndex := mWorkspace.IndexStatusIndex;
        end;
      end;
    end;
  finally
    System.TMonitor.Exit(FServices.Workspaces.Lock);
  end;
  Result := (AIndex <> nil) and (Length(AFolders) > 0);
end;

procedure TShellFileChanges.ScanFolders;
var
  mFolders: TArray<string>;
  mIndex: ISymbolIndex;
  mChanges: TArray<TFileChange>;
  mStop: IShellStopFlag;
begin
  // Das Zeichen selbst halten: Die eingereihte Arbeit prüft es, auch wenn dieses Objekt schon abgebaut wäre.
  mStop := FStop;
  try
    if mStop.Stopped or not ScanTargets(mFolders, mIndex) or mStop.Stopped then
    begin
      Exit;
    end;
    mChanges := FStamps.Changes(mFolders, mIndex, TDiskIndexFileSystem.Shared,
      function: Boolean
      begin
        Result := mStop.Stopped;
      end);
    if mStop.Stopped then
    begin
      Exit;
    end;
    if Length(mChanges) = 0 then
    begin
      FStamps.Commit;
      Exit;
    end;
    // Übernehmen wie eine Meldung des Beobachters, in der Nachrichtenschleife. Die Stände gelten erst, wenn die
    // Arbeit eingereiht ist; ohne Verbindung meldet der nächste Lauf dieselben Änderungen noch einmal.
    if FServices.Queue(
      procedure
      begin
        if mStop.Stopped then
        begin
          Exit;
        end;
        FServices.Logger.Info(Format('%d Dateiänderungen in Ordnern außerhalb der beobachteten Wurzeln',
          [Length(mChanges)]));
        Handle(mChanges);
      end) then
    begin
      FStamps.Commit;
    end;
  except
    // Ein Prüflauf darf den Server nicht beenden; der nächste versucht es wieder.
    on E: Exception do
      FServices.Logger.Warning('Prüfung der Ordner außerhalb der beobachteten Wurzeln: ' + E.ClassName);
  end;
end;

procedure TShellFileChanges.Attach(ADispatcher: TJsonRpcDispatcher);
begin
  FWatchedFiles.Attach(ADispatcher);
end;

procedure TShellFileChanges.RegisterWatchers(const AInitializeParams: TJSONObject);
begin
  FWatchedFiles.RegisterWatchers(AInitializeParams);
end;

procedure TShellFileChanges.StopRefresh;
begin
  FreeAndNil(FIndexRefresh);
  FreeAndNil(FUsesChanges);
end;

procedure TShellFileChanges.ApplyTypedText(const AFileName, AText: string);
var
  mWorkspace: TShellWorkspace;
  mTargets: TArray<TShellWorkspace>;
  mUpdated: Boolean;
begin
  mUpdated := False;
  // Läuft im Thread der Tipp-Pause, während die Nachrichtenschleife Ordner entfernen kann: Jeder Arbeitsbereich ist
  // bis Release als Nutzer angemeldet, FreeWhenUnused wartet so lange. Das Einlesen läuft außerhalb der Sperre.
  mTargets := FServices.Workspaces.HoldAll;
  try
    for mWorkspace in mTargets do
    begin
      if ApplyTextTo(mWorkspace, AFileName, AText) then
      begin
        mUpdated := True;
      end;
    end;
  finally
    FServices.Workspaces.Release(mTargets);
  end;
  if mUpdated then
  begin
    FServices.Logger.Debug(Format('Index nach Tipp-Pause aktualisiert: %s',
      [TLogMarks.Path(ExtractFileName(AFileName))]));
  end;
  // Geänderte uses (#896): Ein Unit-Zyklus anderer offener Units kann über diese Unit laufen; der Graph
  // folgt dem Index, die Neuprüfung ist gebündelt.
  if mUpdated and FUsesChanges.Changed(AFileName, AText) then
  begin
    FServices.RefreshLater();
  end;
end;

function TShellFileChanges.ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean;
begin
  Result := AWorkspace.ApplyText(AFileName, AText);
end;

function TShellFileChanges.DiffersFromIndex(const AFileName, AText: string): Boolean;
var
  mWorkspace: TShellWorkspace;
  mIndex: ISymbolIndex;
  mUnit: TUnitIndex;
  mHash: string;
begin
  Result := False;
  if not TLspIndexRefresh.Applies(AFileName) then
  begin
    Exit;
  end;
  mHash := TIndexCache.HashOf(AText);
  System.TMonitor.Enter(FServices.Workspaces.Lock);
  try
    for mWorkspace in FServices.Workspaces.Items do
    begin
      mIndex := mWorkspace.IndexStatusIndex;
      if (mIndex <> nil) and mIndex.FindHeader(AFileName, mUnit) and (mUnit.Hash <> mHash) then
      begin
        Exit(True);
      end;
    end;
  finally
    System.TMonitor.Exit(FServices.Workspaces.Lock);
  end;
end;

procedure TShellFileChanges.RefreshFailed(E: Exception);
begin
  FServices.Logger.Warning('Index nach Tipp-Pause: ' + TLogMarks.Text(E.Message));
end;

procedure TShellFileChanges.DocumentEvent(AKind: TDocumentEventKind; const AFileName, AText: string);
begin
  if FIndexRefresh = nil then
  begin
    Exit;
  end;
  // L2: Arbeit im Editor ist der Anlass, die Ordner außerhalb der beobachteten Wurzeln zu prüfen.
  ScanLater;
  case AKind of
    TDocumentEventKind.Opened:
      // Ein schon beim Öffnen ungespeicherter Stand (Puffer der IDE vor dem Start von dpcc, Unit in einem anderen
      // Reiter) geht nach derselben Pause in den Index; sonst führten Sprünge dorthin auf die Zeilen der Platte.
      // Nur wenn der Text vom Stand im Index abweicht: Das Öffnen gespeicherter Dateien plant nichts.
      if DiffersFromIndex(AFileName, AText) then
      begin
        FIndexRefresh.Changed(AFileName, AText);
      end
      else
      begin
        // Neu geöffnet mit dem Stand des Index: Eine ältere Übernahme derselben Datei gilt nicht mehr.
        FIndexRefresh.Invalidate(AFileName);
      end;
    TDocumentEventKind.Changed:
      begin
        FIndexRefresh.Changed(AFileName, AText);
        FServices.Typed();
      end;
    TDocumentEventKind.Closed:
      if TLspIndexRefresh.Applies(AFileName) then
      begin
        // Erst die Übernahmen der Datei entwerten, dann – sobald keine mehr läuft – den Stand der Platte: Eine
        // schon laufende schriebe ihren Editor-Stand sonst danach über ihn, und ihre uses kämen nach Forget zurück.
        FIndexRefresh.Closed(AFileName,
          procedure
          begin
            FUsesChanges.Forget(AFileName);
            Handle(TArray<TFileChange>.Create(TFileChange.Create(AFileName, TFileChangeKind.Changed)));
          end);
      end;
  else
    // Übrige Werte bewusst ohne Wirkung.
  end;
end;

procedure TShellFileChanges.Handle(const AChanges: TArray<TFileChange>);
var
  mChange: TFileChange;
  mSources: TArray<TFileChange>;
  mCollected: TList<TFileChange>;
  mReload: TList<TShellWorkspace>;
begin
  mReload := TList<TShellWorkspace>.Create;
  // Liste statt Anhängen an ein Array: Ein Prüflauf oder ein Branch-Wechsel meldet Tausende Dateien auf einmal.
  mCollected := TList<TFileChange>.Create;
  try
    mCollected.Capacity := Length(AChanges);
    for mChange in AChanges do
    begin
      Classify(mChange, mReload, mCollected);
    end;
    mSources := mCollected.ToArray;
    ReloadWorkspaces(mReload);
  finally
    mCollected.Free;
    mReload.Free;
  end;
  if Length(mSources) > 0 then
  begin
    ApplySources(mSources);
  end;
end;

procedure TShellFileChanges.Classify(const AChange: TFileChange; AReload: TList<TShellWorkspace>;
  ASources: TList<TFileChange>);
var
  mWorkspace: TShellWorkspace;
begin
  if FServices.Configuration.IsGlobalSettingsFile(AChange.FileName) then
  begin
    FServices.Configuration.LoadGlobalSettings;
  end
  else if IsConfigurationFileName(ExtractFileName(AChange.FileName)) then
  begin
    FServices.Configuration.FileChanged(AChange.FileName);
  end
  else if TLspWatchedFiles.IsProjectFile(AChange.FileName) then
  begin
    System.TMonitor.Enter(FServices.Workspaces.Lock);
    try
      mWorkspace := FServices.Workspaces.WorkspaceOf(AChange.FileName);
    finally
      System.TMonitor.Exit(FServices.Workspaces.Lock);
    end;
    // Nur der Thread der Nachrichtenschleife entfernt Ordner; mWorkspace bleibt gültig.
    if (mWorkspace <> nil) and not AReload.Contains(mWorkspace) then
    begin
      AReload.Add(mWorkspace);
    end;
  end
  // .inc (#264): der Index liest die einbindenden Units neu ein.
  else if MatchText(ExtractFileExt(AChange.FileName), ['.pas', '.dpr', '.inc']) then
  begin
    ASources.Add(AChange);
    // Editor-Bäume mit $I neu lesen (#860): Die Symbole der .inc wählen ihre Zweige.
    if SameText(ExtractFileExt(AChange.FileName), '.inc') then
    begin
      TSyntaxTreeCache.IncludesChanged;
      FServices.RefreshLater();
    end;
  end;
end;

procedure TShellFileChanges.ReloadWorkspaces(AReload: TList<TShellWorkspace>);
var
  mWorkspace: TShellWorkspace;
begin
  // Neu aufbauen: Suchpfade, Defines oder Units können sich geändert haben.
  for mWorkspace in AReload do
  begin
    FServices.Logger.Info(Format('Projektdatei in %s geändert, Symbolindex wird neu aufgebaut',
      [TLogMarks.Path(mWorkspace.Root)]));
    mWorkspace.Reload;
  end;
end;

procedure TShellFileChanges.ApplySources(const ASources: TArray<TFileChange>);
var
  mWorkspace: TShellWorkspace;
  mUpdated, mIndex: Integer;
  mNames: TArray<string>;
begin
  // Jeder Ordner aktualisiert die Units, die sein Aufbau kennt.
  mUpdated := 0;
  for mWorkspace in FServices.Workspaces.Items.ToArray do
  begin
    Inc(mUpdated, mWorkspace.ApplyChanges(ASources));
  end;
  FServices.Logger.Debug(Format('%d Dateiänderungen von außen, %d Units im Index aktualisiert',
    [Length(ASources), mUpdated]));
  SetLength(mNames, Length(ASources));
  for mIndex := 0 to High(ASources) do
  begin
    mNames[mIndex] := ASources[mIndex].FileName;
  end;
  FServices.Affected(mNames);
end;

end.
