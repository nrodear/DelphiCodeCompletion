unit dpcc.Common.Lsp.IndexRefresh;

// Index der aktiven Unit nach der Tipp-Pause (#492): didChange plant das
// Neueinlesen des ungespeicherten Texts; erst nach ADelayMs ohne weitere
// Änderung läuft AApply (im Hintergrund-Thread des Debouncers). So steht eine
// neue Deklaration ohne Speichern in Vervollständigung und Hover bereit.
// Beim Schließen verwirft Closed eine geplante Aktion; der Aufrufer liest die
// Datei dann wieder von der Platte ein (ARestore).
// Jede geplante Übernahme trägt die Nummer ihres Ereignisses. Der Timer nimmt
// eine fällige Aktion aus seiner Liste, bevor sie läuft; Cancel erreicht sie
// dann nicht mehr. Deshalb prüft die Aktion selbst, ob ihre Nummer noch gilt
// (seither nicht neu geplant, geöffnet oder geschlossen), und Prüfung samt
// Übernahme laufen unter derselben Sperre wie ARestore: Ein Editor-Stand kann
// den Stand der Platte nach dem Schließen nicht mehr überschreiben.
// TLspUsesChanges (#896) merkt je Datei die uses-Listen des zuletzt
// übernommenen Texts: Ändern sie sich, prüft der Aufrufer die übrigen offenen
// Units neu, denn ihr Unit-Zyklus (uses-cycle) kann über die geänderte Unit
// laufen. Änderungen außerhalb der uses lösen das nicht aus.

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Lsp.Internals.Debouncer;

type
  /// <summary>Ungespeicherten Text von AFileName in den Index übernehmen.</summary>
  TIndexTextApply = reference to procedure(const AFileName, AText: string);

  TLspIndexRefresh = class
  public const
    cDefaultDelayMs = 500;
  private
    FDebouncer: TDebouncer;
    FApply: TIndexTextApply;
    /// <summary>Schützt FRevisions und FCounter.</summary>
    FLock: TObject;
    /// <summary>Datei (groß) -> Nummer der jüngsten geplanten Übernahme; ohne Eintrag gilt keine.</summary>
    FRevisions: TDictionary<string, Int64>;
    FCounter: Int64;
    /// <summary>Eine Übernahme oder ein Wiederherstellen (Closed) zur Zeit.</summary>
    FGate: TObject;
    function GetOnError: TProc<Exception>;
    procedure SetOnError(const AValue: TProc<Exception>);
    /// <summary>Neue Nummer für die Datei; ältere Übernahmen gelten damit nicht mehr.</summary>
    function Advance(const AKey: string): Int64;
    function IsCurrent(const AKey: string; ARevision: Int64): Boolean;
  public
    /// <summary>Bei ADelayMs = 0 läuft AApply sofort im aufrufenden Thread (Tests).</summary>
    constructor Create(ADelayMs: Cardinal; const AApply: TIndexTextApply);
    /// <summary>Verwirft Geplantes und wartet auf eine laufende Übernahme.</summary>
    destructor Destroy; override;
    /// <summary>Text einer Pascal-Quelle hat sich geändert; andere Dateien werden ignoriert.</summary>
    procedure Changed(const AFileName, AText: string);
    /// <summary>Entwertet geplante und schon entnommene Übernahmen der Datei, etwa beim erneuten Öffnen.</summary>
    procedure Invalidate(const AFileName: string);
    /// <summary>Datei geschlossen: entwertet ihre Übernahmen wie Invalidate. ARestore (Stand der Platte einlesen)
    /// läuft danach im aufrufenden Thread, sobald keine Übernahme mehr läuft; solange es läuft, beginnt keine.
    /// </summary>
    procedure Closed(const AFileName: string; const ARestore: TProc = nil);
    /// <summary>Gehört AFileName zu den Units, die beim Tippen neu eingelesen werden?</summary>
    class function Applies(const AFileName: string): Boolean; static;
    property OnError: TProc<Exception> read GetOnError write SetOnError;
  end;

  /// <summary>uses-Listen je Datei seit der letzten Übernahme (#896). Threadsicher.</summary>
  TLspUsesChanges = class
  private
    FLock: TObject;
    /// <summary>Datei (groß) -> Signatur der uses-Listen.</summary>
    FSignatures: TDictionary<string, string>;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Haben sich die uses-Listen von AFileName gegenüber dem letzten Aufruf geändert? Beim ersten
    /// Aufruf je Datei True (der Stand davor ist unbekannt).</summary>
    function Changed(const AFileName, AText: string): Boolean;
    /// <summary>Datei geschlossen: Der nächste Changed gilt wieder als erster.</summary>
    procedure Forget(const AFileName: string);
    /// <summary>Abschnitt und Name jedes uses-Eintrags in Reihenfolge, z. B. "I:SYSUTILS|M:UKUNDE".</summary>
    class function Signature(const AText: string): string; static;
  end;

implementation

uses
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.UsesClause;

constructor TLspIndexRefresh.Create(ADelayMs: Cardinal; const AApply: TIndexTextApply);
begin
  inherited Create;
  FApply := AApply;
  FLock := TObject.Create;
  FGate := TObject.Create;
  FRevisions := TDictionary<string, Int64>.Create;
  FDebouncer := TDebouncer.Create(ADelayMs);
end;

destructor TLspIndexRefresh.Destroy;
begin
  // Zuerst der Timer: Eine laufende Aktion nutzt Sperren und Nummern.
  FDebouncer.Free;
  FRevisions.Free;
  FGate.Free;
  FLock.Free;
  inherited;
end;

function TLspIndexRefresh.Advance(const AKey: string): Int64;
begin
  TMonitor.Enter(FLock);
  try
    // Fortlaufend über alle Dateien: Eine Nummer von vor dem Schließen kommt nach dem Öffnen nicht wieder.
    Inc(FCounter);
    Result := FCounter;
    FRevisions.AddOrSetValue(AKey, Result);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TLspIndexRefresh.IsCurrent(const AKey: string; ARevision: Int64): Boolean;
var
  mRevision: Int64;
begin
  TMonitor.Enter(FLock);
  try
    Result := FRevisions.TryGetValue(AKey, mRevision) and (mRevision = ARevision);
  finally
    TMonitor.Exit(FLock);
  end;
end;

class function TLspIndexRefresh.Applies(const AFileName: string): Boolean;
var
  mExtension: string;
begin
  mExtension := LowerCase(ExtractFileExt(AFileName));
  Result := (mExtension = '.pas') or (mExtension = '.dpr');
end;

procedure TLspIndexRefresh.Changed(const AFileName, AText: string);
var
  mApply: TIndexTextApply;
  mKey: string;
  mRevision: Int64;
begin
  if not Applies(AFileName) or not Assigned(FApply) then
  begin
    Exit;
  end;
  mApply := FApply;
  mKey := AnsiUpperCase(AFileName);
  mRevision := Advance(mKey);
  FDebouncer.Schedule(mKey,
    procedure
    begin
      TMonitor.Enter(FGate);
      try
        // Seit dem Planen neu geplant, geöffnet oder geschlossen: Dieser Stand ist überholt.
        if IsCurrent(mKey, mRevision) then
        begin
          mApply(AFileName, AText);
        end;
      finally
        TMonitor.Exit(FGate);
      end;
    end);
end;

procedure TLspIndexRefresh.Invalidate(const AFileName: string);
var
  mKey: string;
begin
  mKey := AnsiUpperCase(AFileName);
  TMonitor.Enter(FLock);
  try
    FRevisions.Remove(mKey);
  finally
    TMonitor.Exit(FLock);
  end;
  FDebouncer.Cancel(mKey);
end;

procedure TLspIndexRefresh.Closed(const AFileName: string; const ARestore: TProc);
begin
  // Erst entwerten, dann wiederherstellen: Eine Übernahme, die der Timer schon entnommen hat, sieht ihre Nummer
  // nicht mehr; eine, die gerade läuft, ist beim Betreten der Sperre fertig.
  Invalidate(AFileName);
  if Assigned(ARestore) then
  begin
    TMonitor.Enter(FGate);
    try
      ARestore();
    finally
      TMonitor.Exit(FGate);
    end;
  end;
end;

function TLspIndexRefresh.GetOnError: TProc<Exception>;
begin
  Result := FDebouncer.OnError;
end;

procedure TLspIndexRefresh.SetOnError(const AValue: TProc<Exception>);
begin
  FDebouncer.OnError := AValue;
end;

{ TLspUsesChanges }

constructor TLspUsesChanges.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FSignatures := TDictionary<string, string>.Create;
end;

destructor TLspUsesChanges.Destroy;
begin
  FSignatures.Free;
  FLock.Free;
  inherited;
end;

class function TLspUsesChanges.Signature(const AText: string): string;
var
  mReference: TUsesReference;
begin
  Result := '';
  for mReference in TUsesClauses.References(TPascalLexer.Tokenize(AText)) do
  begin
    if Result <> '' then
    begin
      Result := Result + '|';
    end;
    if mReference.InInterface then
    begin
      Result := Result + 'I:';
    end
    else
    begin
      Result := Result + 'M:';
    end;
    Result := Result + UpperCase(mReference.Name);
  end;
end;

function TLspUsesChanges.Changed(const AFileName, AText: string): Boolean;
var
  mCurrent, mPrevious: string;
begin
  mCurrent := Signature(AText);
  System.TMonitor.Enter(FLock);
  try
    Result := not FSignatures.TryGetValue(UpperCase(AFileName), mPrevious) or (mPrevious <> mCurrent);
    FSignatures.AddOrSetValue(UpperCase(AFileName), mCurrent);
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

procedure TLspUsesChanges.Forget(const AFileName: string);
begin
  System.TMonitor.Enter(FLock);
  try
    FSignatures.Remove(UpperCase(AFileName));
  finally
    System.TMonitor.Exit(FLock);
  end;
end;

end.
