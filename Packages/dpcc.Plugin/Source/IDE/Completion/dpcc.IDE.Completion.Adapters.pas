unit dpcc.IDE.Completion.Adapters;

// Adapter des Kerns für die Wurzel dpcc.IDE.Completion.Register (Rückbau R5): Sprachserver, Ordnerbeobachter und die
// Quellen von Vervollständigung (Server; eigene Code-Vorlagen gibt es seit S2 nicht mehr, die XML-Doku liefert seit
// K4 der Server) und Parameter-Hint. Anders als die frühere Composition.Adapters ohne Änderungsprotokoll, Updates und
// Editorbefehle: Code-Aktionen gibt es nicht mehr (OpenCodeActions bleibt nil).
// Sprachserver (NewLspServer, Entscheidung vom 04.12.2026): Die Fabrik läuft im Start-Thread der Sitzung, nie im
// Hauptthread. Sie nimmt die Betriebsart, die der Hauptthread für diesen Start gemerkt hat
// (TDpccOwnServer.WantedMode), sucht dpcc.LspServer.exe neu und wählt nach TDpccLspServerChoice: in Server mit
// gefundener EXE den eigenen Prozess (dpcc.Core.Lsp.Adapters.ServerProcess, Ablage ausdrücklich mit --cache-root),
// sonst den Server im IDE-Prozess (Package dpcc.Server). Ist die EXE zwischen Suche und Start verschwunden, arbeitet
// ebenfalls der eingebaute; lässt sie sich aus einem anderen Grund nicht starten, scheitert der Start mit einem Text,
// der statt des Pfads nur den Namen der EXE nennt. Beide Server laufen nie zugleich: Die Sitzung beendet den alten,
// bevor sie die Fabrik ruft (Stopp-Tor in dpcc.IDE.CodeInsight.Manager.Session).

interface

uses
  dpcc.IDE.CodeInsight.Manager.State;

/// <summary>Server, Ordnerbeobachter und Quellen von Vervollständigung und Parameter-Hint.</summary>
function CompletionAdapters: TDpccCodeInsightAdapters;

implementation

uses
  System.SysUtils,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Adapters.InProcess,
  dpcc.Core.Lsp.Adapters.ServerProcess,
  dpcc.Core.Lsp.ServerExe,
  dpcc.Core.Files.WatchedChanges,
  dpcc.Core.Files.Adapters.FolderWatcher,
  dpcc.Core.Signature.Contract,
  dpcc.Core.Signature.Providers.Server,
  dpcc.Core.Completion.Providers.Server,
  dpcc.IDE.Foundation.ModeReport,
  dpcc.IDE.Completion.Editor;

/// <summary>Quellen der Vervollständigung: der Server, mit Abbau. XMLDoc-Tags kommen seit K4 vom Server
/// (dpcc.Common.Lsp.Completion.XmlDocs); die lokale Quelle (#435) bliebe daneben doppelt und fehlt deshalb.</summary>
function CompletionSources(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc): TDpccCompletionSources;
var
  mServer: TDpccServerCompletionProvider;
begin
  mServer := TDpccServerCompletionProvider.Create(ASession);
  mServer.OnLog :=
    procedure(const AMessage: string)
    begin
      ALog(AMessage);
    end;
  // Die Schnittstellen halten die Quellen; die Funktion greift über das Objekt zu.
  Result.Server := mServer;
  Result.XmlDoc := nil;
  Result.Shutdown :=
    procedure
    begin
      mServer.Shutdown;
    end;
end;

/// <summary>Der Sprachserver für den laufenden Start (siehe Kopf der Unit); im Start-Thread.</summary>
function NewLspServer: IDpccLspServer;
var
  mChoice: TDpccLspServerChoice;
  mError: string;
begin
  // Jeder Start sucht neu: Eine inzwischen installierte oder entfernte EXE gilt ab diesem Start.
  TDpccOwnServer.LocateExe;
  mChoice := TDpccOwnServer.Choice(TDpccOwnServer.WantedMode);
  if mChoice.Kind = TDpccLspServerKind.Process then
  begin
    if TLspServerProcess.TryStart(TLspServerProcessStart.Create(mChoice.ExeName,
      TDpccLspServerExe.Arguments(TDpccOwnServer.CacheRoot)), Result, mError) then
    begin
      Exit;
    end;
    Result := nil;
    if FileExists(mChoice.ExeName) then
    begin
      // Der Fehlertext nennt den vollen Pfad der EXE; angezeigt und protokolliert wird nur ihr Name.
      raise ELspServerProcessError.Create(StringReplace(mError, mChoice.ExeName, TDpccLspServerExe.cServerExe,
        [rfReplaceAll, rfIgnoreCase]));
    end;
    // Zwischen Suche und Start verschwunden: neu suchen (für den Satz „wer antwortet“) und eingebaut starten.
    TDpccOwnServer.LocateExe;
  end;
  Result := TLspInProcessServer.Create;
end;

function CompletionAdapters: TDpccCodeInsightAdapters;
begin
  Result := Default(TDpccCodeInsightAdapters);
  // Closure statt Funktion: Eine Funktion ohne Parameter würde sonst sofort aufgerufen.
  Result.NewServer :=
    function: IDpccLspServer
    begin
      Result := NewLspServer;
    end;
  Result.NewFolderWatcher :=
    function(AChanges: TDpccWatchedChanges): IDpccFolderWatcher
    begin
      Result := TDpccFolderWatcher.Create(AChanges);
    end;
  Result.NewSignatureSource :=
    function(ASession: TDpccSessionFunc): IDpccSignatureSource
    begin
      Result := TDpccServerSignatureProvider.Create(ASession);
    end;
  Result.NewCompletionSources :=
    function(const ASession: TDpccSessionFunc; const ALog: TDpccLogProc): TDpccCompletionSources
    begin
      Result := CompletionSources(ASession, ALog);
    end;
end;

end.
