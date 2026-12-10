unit dpcc.IDE.CodeInsight.Manager.Commands;

// Befehle des Code Insight-Managers an den Server, dritte Stufe der Klassenkette: Bedienbefehle (#874) laufen im
// Hintergrund und antworten im Hauptthread; der Stopp im Hintergrund (StopDetachedAsync) wartet auf sie, bevor er die
// Sitzung freigibt. Ob Bedienbefehle laufen, steht in den referenzgezählten Leerlauf-Signalen (FSignals): Die Threads
// fassen danach den Manager nicht mehr an.

interface

uses
  System.SysUtils,
  System.JSON,
  dpcc.Core.Lsp.Session,
  dpcc.IDE.CodeInsight.Manager.Session;

type
  /// <summary>Befehle und Benachrichtigungen an den Server, im Hintergrund oder sofort.</summary>
  TDpccCodeInsightCommands = class(TDpccCodeInsightSession)
  protected
    /// <summary>Führt AWork mit ASession in einem eigenen Thread aus und ruft ADone im Hauptthread (#874).
    /// ASession nil: ADone(nil) sofort.</summary>
    procedure RunInBackground(ASession: TLspSession; const AWork: TFunc<TLspSession, TJSONValue>;
      const ADone: TProc<TJSONValue>);
  public
    /// <summary>Gespeichert: didSave an den Server, falls eine Sitzung läuft (Prüfung mit dcc).</summary>
    procedure NotifySaved(const AFileName: string);
    /// <summary>Die IDE hat AFileName geschlossen: didClose an den Server, falls die Datei abgeglichen ist, und den
    /// gemerkten Stand des Editorpuffers verwerfen (a1, Speicher-Optimierung Phase 2). Startet keinen Server.
    /// </summary>
    procedure NotifyClosed(const AFileName: string);
    /// <summary>Wie RunServerCommand, aber im Hintergrund (#874): ADone im Hauptthread mit der Antwort oder nil;
    /// den Wert gibt der Manager nach ADone frei. Startet keinen Server.</summary>
    procedure RunServerCommandAsync(const ACommand, AArgumentsJson: string; ATimeoutMs: Cardinal;
      const ADone: TProc<TJSONValue>);
  end;

implementation

uses
  System.SyncObjs,
  dpcc.Core.Lsp.SessionStart,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.IDE.Foundation.EditorSnapshot;

const
  cExecuteCommandMethod = 'workspace/executeCommand';

/// <summary>ASession, wenn der Server AMethod (bei workspace/executeCommand den Befehl ACommand) anbietet; sonst nil:
/// Dann antwortet RunInBackground sofort mit „keine“, ohne Anfrage und ohne Thread.</summary>
function OfferingSession(ASession: TLspSession; const AMethod, ACommand: string): TLspSession;
begin
  Result := ASession;
  if (Result <> nil) and not Result.Offers(AMethod, ACommand) then
  begin
    Result := nil;
  end;
end;

/// <summary>Antwort als JSON-Text; '' ohne Antwort. Gibt AAnswer frei.</summary>
function TakeJson(AAnswer: TJSONValue): string;
begin
  Result := '';
  try
    if AAnswer <> nil then
    begin
      Result := AAnswer.ToJSON;
    end;
  finally
    AAnswer.Free;
  end;
end;

/// <summary>Arbeit im Hintergrund; Fehler, Zeitlimit oder geschlossene Verbindung: Antwort „keine“ ('').</summary>
function WorkJson(ASession: TLspSession; const AWork: TFunc<TLspSession, TJSONValue>): string;
var
  mAnswer: TJSONValue;
begin
  try
    mAnswer := AWork(ASession);
  except
    on Exception do
    begin
      mAnswer := nil;
    end;
  end;
  Result := TakeJson(mAnswer);
end;

/// <summary>Antwort als Text in den Hauptthread: Verwirft TDpccMainThread den Eintrag (Entladen), bleibt nichts
/// liegen. ADone bekommt den Wert und der Wert wird danach freigegeben.</summary>
procedure DeliverJson(const AJson: string; const ADone: TProc<TJSONValue>);
var
  mJson: string;
  mDone: TProc<TJSONValue>;
begin
  mJson := AJson;
  mDone := ADone;
  TDpccMainThread.Queue(TDpccFeature.Server,
    procedure
    var
      mValue: TJSONValue;
    begin
      mValue := nil;
      if mJson <> '' then
      begin
        mValue := TJSONObject.ParseJSONValue(mJson);
      end;
      try
        if Assigned(mDone) then
        begin
          mDone(mValue);
        end;
      finally
        mValue.Free;
      end;
    end);
end;

procedure TDpccCodeInsightCommands.RunServerCommandAsync(const ACommand, AArgumentsJson: string;
  ATimeoutMs: Cardinal; const ADone: TProc<TJSONValue>);
var
  mCommand, mArguments: string;
  mTimeout: Cardinal;
begin
  mCommand := ACommand;
  mArguments := AArgumentsJson;
  mTimeout := ATimeoutMs;
  RunInBackground(OfferingSession(RunningSession, cExecuteCommandMethod, mCommand),
    function(ASession: TLspSession): TJSONValue
    begin
      Result := ASession.RunCommand(mCommand, mArguments, mTimeout);
    end, ADone);
end;

procedure TDpccCodeInsightCommands.RunInBackground(ASession: TLspSession;
  const AWork: TFunc<TLspSession, TJSONValue>; const ADone: TProc<TJSONValue>);
var
  mSession: TLspSession;
  mSignals: IDpccIdleSignals;
  mWork: TFunc<TLspSession, TJSONValue>;
  mDone: TProc<TJSONValue>;
begin
  mDone := ADone;
  mSession := ASession;
  if mSession = nil then
  begin
    if Assigned(mDone) then
    begin
      mDone(nil);
    end;
    Exit;
  end;
  mWork := AWork;
  FSignals.BeginServerCommand;
  mSignals := FSignals;
  FThreads.Start(
    procedure
    begin
      try
        DeliverJson(WorkJson(mSession, mWork), mDone);
      finally
        // Nie am Manager: Der Stopp im Hintergrund wartet genau auf dieses Signal.
        mSignals.EndServerCommand;
      end;
    end);
end;

procedure TDpccCodeInsightCommands.NotifySaved(const AFileName: string);
begin
  if (FSession = nil) or not FSession.Initialized then
  begin
    Exit;
  end;
  try
    FSession.Saved(AFileName);
  except
    on E: Exception do
    begin
      Diagnose('didSave nicht gesendet: ' + E.Message);
    end;
  end;
end;

procedure TDpccCodeInsightCommands.NotifyClosed(const AFileName: string);
begin
  TDpccEditorSnapshots.Forget(AFileName);
  if (FSession = nil) or not FSession.Initialized then
  begin
    Exit;
  end;
  try
    // Nur abgeglichene Dateien; sonst tut Close nichts.
    FSession.Close(AFileName);
  except
    on E: Exception do
    begin
      Diagnose('didClose nicht gesendet: ' + E.Message);
    end;
  end;
end;

end.
