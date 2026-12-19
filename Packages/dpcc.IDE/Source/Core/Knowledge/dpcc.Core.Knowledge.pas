unit dpcc.Core.Knowledge;

// Wissensdienst, Stufe 1 (Plugin-Seite, ohne VCL und ohne Open Tools API): dpcc bietet anderen IDE-Plugins Wissen
// aus seinem Index an, nach dem Vertrag dpcc.Knowledge.Contract (IDpccKnowledge1). Nur Wissen: keine Diagnosen,
// keine Code-Aktionen, keine Oberfläche.
//   - TDpccKnowledgeCore: Zwischenspeicher, Anfrage im Hintergrund und Wartegrenze. DeclaringUnits schaut im
//     Zwischenspeicher nach; sonst schickt ein Arbeiter (Hooks.Post, in der IDE TDpccTimeLimit.Post) die Anfrage
//     dpcc/declaringUnits mit eigenem Zeitlimit (cRequestTimeoutMs), und der Hauptthread wartet höchstens AWaitMs
//     (gekappt auf DPCC_MAX_WAIT_MS = 250 ms, wie Strg+Klick). Eine späte Antwort landet im Zwischenspeicher; der
//     nächste Aufruf findet sie. Ein Fehler kommt als DPCC_ANSWER_NONE zurück, nie als Ausnahme.
//     Gültigkeit: fertige Antworten cLifetimeMs, Antworten während des Index-Aufbaus cIncompleteLifetimeMs, Fehler
//     cFailureLifetimeMs (so lange wird nicht neu gefragt). Ein neuer Stand des Index (generation der Antwort), ein
//     Wechsel des Zustands und das Abschalten verwerfen den Zwischenspeicher und erhöhen Generation.
//   - TDpccKnowledgeService: die Komponente mit dem festen Namen DPCC_KNOWLEDGE_COMPONENT unter Application
//     (Treffpunkt M1). Sie zählt keine Referenzen (TComponent); Aufrufer halten das Interface nur innerhalb eines
//     Aufrufs.
//   - TDpccKnowledgeRegistration: anmelden (Register, letzter Schritt) und abmelden (Unregister, erster Schritt),
//     Schalter KnowledgeService (Apply). Die IDE gibt Komponenten unter Application beim Beenden vor der
//     finalization von dpcc frei (O2-Probe): Der Destruktor setzt deshalb die eigene Referenz zurück, und Stop gibt
//     nur frei, was noch steht. Die finalization meldet ab, falls Unregister nicht lief, damit die IDE später keinen
//     Destruktor in entladenem Code ruft.
// Alle Methoden außer dem Arbeiter laufen im Hauptthread.

interface

uses
  System.SysUtils,
  System.Classes,
  System.SyncObjs,
  System.JSON,
  System.Generics.Collections,
  dpcc.Knowledge.Contract;

type
  /// <summary>Eine Unit aus der Antwort von dpcc/declaringUnits.</summary>
  TDpccDeclaringUnit = record
    UnitName: string;
    /// <summary>P, S, L, I (Herkunft wie im Vertrag); ? bei unbekannter Angabe des Servers.</summary>
    Origin: Char;
    Kind: string;
    Usage: Integer;
    ShortForm: Boolean;
    ShortName: string;
  end;

  /// <summary>Gelesene Antwort von dpcc/declaringUnits.</summary>
  TDpccDeclaringAnswer = record
    /// <summary>Der Index hat Units; sonst ist die leere Liste kein Ergebnis.</summary>
    Available: Boolean;
    /// <summary>Der Index wird noch aufgebaut.</summary>
    Indexing: Boolean;
    Generation: Int64;
    Units: TArray<TDpccDeclaringUnit>;
    /// <summary>Antwort aus AValue (Objekt des Servers); nil oder anderes: nicht verfügbar.</summary>
    class function FromJson(const AValue: TJSONValue): TDpccDeclaringAnswer; static;
    /// <summary>Zeilenform des Vertrags (dpcc.Knowledge.Contract), mit DPCC_LINE_INDEXING zuerst bei Indexing.
    /// </summary>
    function Lines: string;
  end;

  /// <summary>Fragt den Server (im Arbeiter-Thread); löst bei Fehlern aus. Das Ergebnis gehört dem Aufrufer.
  /// </summary>
  TDpccKnowledgeQuery = reference to function(const AFileName, AName: string; ATimeoutMs: Cardinal): TJSONValue;
  /// <summary>Zustand der Sitzung (DPCC_STATE_*), im Hauptthread.</summary>
  TDpccKnowledgeStateFunc = reference to function: Integer;
  /// <summary>Startet AProc im Hintergrund, ohne zu warten; False, wenn nichts gestartet wurde.</summary>
  TDpccKnowledgePost = reference to function(const AProc: TProc): Boolean;

  /// <summary>Was der Wissensdienst von dpcc braucht; Log darf fehlen.</summary>
  TDpccKnowledgeHooks = record
    State: TDpccKnowledgeStateFunc;
    Query: TDpccKnowledgeQuery;
    Post: TDpccKnowledgePost;
    Log: TProc<string>;
  end;

  /// <summary>Übergabe einer Anfrage zwischen Arbeiter und Hauptthread; referenzgezählt (der Arbeiter hält nur sie,
  /// nie den Kern). Nur für TDpccKnowledgeCore.</summary>
  IDpccKnowledgeSlot = interface
    ['{3F6A9C21-7B4E-4D85-A1C3-58E2D07B9F46}']
    procedure Complete(const AAnswer: TDpccDeclaringAnswer);
    procedure Fail(const AError: string);
    /// <summary>Wartet höchstens AMs auf das Ende; True, wenn fertig.</summary>
    function Await(AMs: Cardinal): Boolean;
    function Finished: Boolean;
    function Failed: Boolean;
    function Answer: TDpccDeclaringAnswer;
    function Error: string;
    /// <summary>Zeitpunkt des Endes (TThread.GetTickCount64); 0 solange es läuft.</summary>
    function FinishedAt: UInt64;
    /// <summary>Ergebnis schon ausgewertet (Generation, Protokoll)? Nur im Hauptthread.</summary>
    function Seen: Boolean;
    procedure MarkSeen;
  end;

  /// <summary>Zwischenspeicher, Arbeiter und Wartegrenze des Wissensdienstes; nur im Hauptthread.</summary>
  TDpccKnowledgeCore = class
  public const
    /// <summary>Zeitlimit der Anfrage im Hintergrund.</summary>
    cRequestTimeoutMs = 2000;
    /// <summary>So lange gilt eine fertige Antwort.</summary>
    cLifetimeMs = 10 * 60 * 1000;
    /// <summary>So lange gilt eine Antwort während des Index-Aufbaus (oder ohne Index).</summary>
    cIncompleteLifetimeMs = 3000;
    /// <summary>So lange wird nach einem Fehler nicht neu gefragt.</summary>
    cFailureLifetimeMs = 5000;
    /// <summary>Höchstens so viele Einträge; darüber fallen die fertigen weg.</summary>
    cMaxEntries = 256;
  private
    FHooks: TDpccKnowledgeHooks;
    FSlots: TDictionary<string, IDpccKnowledgeSlot>;
    FGeneration: Int64;
    FLastState: Integer;
    FServerGeneration: Int64;
    FHasServerGeneration: Boolean;
    procedure Log(const AText: string);
    procedure Observe(AState: Integer);
    procedure Forget;
    function Usable(const ASlot: IDpccKnowledgeSlot): Boolean;
    function Launch(const AFileName, AName: string): IDpccKnowledgeSlot;
    function Outcome(const ASlot: IDpccKnowledgeSlot; out AResult: string): Integer;
    procedure DropFinished(const AKeep: IDpccKnowledgeSlot);
  public
    constructor Create(const AHooks: TDpccKnowledgeHooks);
    destructor Destroy; override;
    function Capabilities: Cardinal;
    /// <summary>DPCC_STATE_*; ein Wechsel erhöht Generation.</summary>
    function State: Integer;
    function Generation: Int64;
    /// <summary>Siehe IDpccKnowledge1.DeclaringUnits.</summary>
    function DeclaringUnits(const AFileName, AName: string; AWaitMs: Cardinal; out AResult: string): Integer;
    /// <summary>Einträge im Zwischenspeicher (Tests).</summary>
    function Count: Integer;
  end;

  /// <summary>Komponente mit dem festen Namen unter Application (Treffpunkt des Vertrags).</summary>
  TDpccKnowledgeService = class(TComponent, IDpccKnowledge1)
  private
    FCore: TDpccKnowledgeCore;
  public
    /// <summary>Komponente unter AOwner mit eigenem Kern; den Namen setzt die Anmeldung.</summary>
    constructor CreateService(AOwner: TComponent; const AHooks: TDpccKnowledgeHooks);
    destructor Destroy; override;
    { IDpccKnowledge1 }
    function ContractVersion: Integer;
    function Capabilities: Cardinal;
    function State: Integer;
    function Generation: Int64;
    function DeclaringUnits(const AFileName, AName: string; AWaitMs: Cardinal; out AResult: string): Integer;
    property Core: TDpccKnowledgeCore read FCore;
  end;

  /// <summary>An- und Abmelden der Komponente; nur im Hauptthread.</summary>
  TDpccKnowledgeRegistration = class
  public
    /// <summary>Legt die Komponente unter AOwner an und gibt ihr den festen Namen. False, wenn sie schon steht, AOwner
    /// fehlt oder der Name unter AOwner schon vergeben ist (dann bleibt nichts zurück).</summary>
    class function Start(AOwner: TComponent; const AHooks: TDpccKnowledgeHooks): Boolean; static;
    /// <summary>Gibt die Komponente frei, wenn sie noch steht; mehrfach aufrufbar.</summary>
    class procedure Stop; static;
    /// <summary>Schalter KnowledgeService: an und noch nicht angemeldet → Start, aus → Stop. True, wenn die
    /// Komponente danach steht.</summary>
    class function Apply(AEnabled: Boolean; AOwner: TComponent; const AHooks: TDpccKnowledgeHooks): Boolean; static;
    /// <summary>Die angemeldete Komponente oder nil.</summary>
    class function Service: TDpccKnowledgeService; static;
  end;

implementation

{ TDpccDeclaringAnswer }

function OriginLetter(const AOrigin: string): Char;
begin
  if AOrigin = 'project' then
  begin
    Result := 'P';
  end
  else if AOrigin = 'searchPath' then
  begin
    Result := 'S';
  end
  else if AOrigin = 'library' then
  begin
    Result := 'L';
  end
  else if AOrigin = 'ide' then
  begin
    Result := 'I';
  end
  else
  begin
    Result := '?';
  end;
end;

/// <summary>Text ohne Tabulator und Zeilenwechsel (Spalten der Zeilenform).</summary>
function Cell(const AText: string): string;
begin
  Result := AText.Replace(#9, ' ').Replace(#13, ' ').Replace(#10, ' ');
end;

class function TDpccDeclaringAnswer.FromJson(const AValue: TJSONValue): TDpccDeclaringAnswer;
var
  mObject, mItemObject: TJSONObject;
  mUnits: TJSONArray;
  mItem: TJSONValue;
  mUnit: TDpccDeclaringUnit;
begin
  Result := Default(TDpccDeclaringAnswer);
  if not (AValue is TJSONObject) then
  begin
    Exit;
  end;
  mObject := TJSONObject(AValue);
  Result.Available := mObject.GetValue<Boolean>('available', False);
  Result.Indexing := mObject.GetValue<Boolean>('indexing', False);
  Result.Generation := mObject.GetValue<Int64>('generation', 0);
  if not mObject.TryGetValue<TJSONArray>('units', mUnits) then
  begin
    Exit;
  end;
  for mItem in mUnits do
  begin
    if not (mItem is TJSONObject) then
    begin
      Continue;
    end;
    mItemObject := TJSONObject(mItem);
    mUnit := Default(TDpccDeclaringUnit);
    mUnit.UnitName := Trim(mItemObject.GetValue<string>('unit', ''));
    if mUnit.UnitName = '' then
    begin
      Continue;
    end;
    mUnit.Origin := OriginLetter(mItemObject.GetValue<string>('origin', ''));
    mUnit.Kind := mItemObject.GetValue<string>('kind', '');
    mUnit.Usage := mItemObject.GetValue<Integer>('usage', 0);
    mUnit.ShortForm := mItemObject.GetValue<Boolean>('shortForm', False);
    if mUnit.ShortForm then
    begin
      mUnit.ShortName := mItemObject.GetValue<string>('shortName', '');
    end;
    Result.Units := Result.Units + [mUnit];
  end;
end;

function TDpccDeclaringAnswer.Lines: string;
const
  cFlags: array[Boolean] of string = ('0', '1');
var
  mLines: TArray<string>;
  mUnit: TDpccDeclaringUnit;
begin
  mLines := nil;
  if Indexing then
  begin
    mLines := mLines + [DPCC_LINE_INDEXING];
  end;
  for mUnit in Units do
  begin
    mLines := mLines + [Cell(mUnit.UnitName) + #9 + mUnit.Origin + #9 + Cell(mUnit.Kind) + #9 +
      IntToStr(mUnit.Usage) + #9 + cFlags[mUnit.ShortForm] + #9 + Cell(mUnit.ShortName)];
  end;
  Result := string.Join(#13#10, mLines);
end;

{ TKnowledgeSlot }

type
  TKnowledgeSlot = class(TInterfacedObject, IDpccKnowledgeSlot)
  private
    FLock: TObject;
    FDone: TEvent;
    FFinished: Boolean;
    FFailed: Boolean;
    FAnswer: TDpccDeclaringAnswer;
    FError: string;
    FFinishedAt: UInt64;
    FSeen: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Complete(const AAnswer: TDpccDeclaringAnswer);
    procedure Fail(const AError: string);
    function Await(AMs: Cardinal): Boolean;
    function Finished: Boolean;
    function Failed: Boolean;
    function Answer: TDpccDeclaringAnswer;
    function Error: string;
    function FinishedAt: UInt64;
    function Seen: Boolean;
    procedure MarkSeen;
  end;

constructor TKnowledgeSlot.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FDone := TEvent.Create(nil, True, False, '');
end;

destructor TKnowledgeSlot.Destroy;
begin
  FDone.Free;
  FLock.Free;
  inherited Destroy;
end;

procedure TKnowledgeSlot.Complete(const AAnswer: TDpccDeclaringAnswer);
begin
  TMonitor.Enter(FLock);
  try
    FAnswer := AAnswer;
    FFailed := False;
    FFinishedAt := TThread.GetTickCount64;
    FFinished := True;
  finally
    TMonitor.Exit(FLock);
  end;
  FDone.SetEvent;
end;

procedure TKnowledgeSlot.Fail(const AError: string);
begin
  TMonitor.Enter(FLock);
  try
    FError := AError;
    FFailed := True;
    FFinishedAt := TThread.GetTickCount64;
    FFinished := True;
  finally
    TMonitor.Exit(FLock);
  end;
  FDone.SetEvent;
end;

function TKnowledgeSlot.Await(AMs: Cardinal): Boolean;
begin
  Result := Finished or (FDone.WaitFor(AMs) = wrSignaled);
end;

function TKnowledgeSlot.Finished: Boolean;
begin
  TMonitor.Enter(FLock);
  try
    Result := FFinished;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TKnowledgeSlot.Failed: Boolean;
begin
  TMonitor.Enter(FLock);
  try
    Result := FFailed;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TKnowledgeSlot.Answer: TDpccDeclaringAnswer;
begin
  TMonitor.Enter(FLock);
  try
    Result := FAnswer;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TKnowledgeSlot.Error: string;
begin
  TMonitor.Enter(FLock);
  try
    Result := FError;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TKnowledgeSlot.FinishedAt: UInt64;
begin
  TMonitor.Enter(FLock);
  try
    Result := FFinishedAt;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TKnowledgeSlot.Seen: Boolean;
begin
  Result := FSeen;
end;

procedure TKnowledgeSlot.MarkSeen;
begin
  FSeen := True;
end;

{ TDpccKnowledgeCore }

constructor TDpccKnowledgeCore.Create(const AHooks: TDpccKnowledgeHooks);
begin
  inherited Create;
  FHooks := AHooks;
  FSlots := TDictionary<string, IDpccKnowledgeSlot>.Create;
  FLastState := -1;
end;

destructor TDpccKnowledgeCore.Destroy;
begin
  // Laufende Arbeiter halten ihren Slot selbst; der Kern gibt nur seine Referenzen ab.
  FSlots.Free;
  inherited Destroy;
end;

procedure TDpccKnowledgeCore.Log(const AText: string);
begin
  if Assigned(FHooks.Log) then
  begin
    FHooks.Log('Wissensdienst: ' + AText);
  end;
end;

function TDpccKnowledgeCore.Capabilities: Cardinal;
begin
  Result := DPCC_CAP_DECLARING_UNITS or DPCC_CAP_SHORT_FORM;
end;

procedure TDpccKnowledgeCore.Forget;
begin
  FSlots.Clear;
  FHasServerGeneration := False;
  FServerGeneration := 0;
end;

procedure TDpccKnowledgeCore.Observe(AState: Integer);
begin
  if AState = FLastState then
  begin
    Exit;
  end;
  // Server weg oder neu: Was er wusste, gilt nicht mehr.
  if (AState = DPCC_STATE_OFF) or (FLastState = DPCC_STATE_OFF) then
  begin
    Forget;
  end;
  FLastState := AState;
  Inc(FGeneration);
end;

function TDpccKnowledgeCore.State: Integer;
begin
  Result := DPCC_STATE_OFF;
  if Assigned(FHooks.State) then
  begin
    try
      Result := FHooks.State();
    except
      on E: Exception do
      begin
        Log('Zustand nicht lesbar: ' + E.ClassName + ': ' + E.Message);
        Result := DPCC_STATE_OFF;
      end;
    end;
  end;
  if (Result < DPCC_STATE_OFF) or (Result > DPCC_STATE_READY) then
  begin
    Result := DPCC_STATE_OFF;
  end;
  Observe(Result);
end;

function TDpccKnowledgeCore.Generation: Int64;
begin
  State;
  Result := FGeneration;
end;

function TDpccKnowledgeCore.Count: Integer;
begin
  Result := FSlots.Count;
end;

function TDpccKnowledgeCore.Usable(const ASlot: IDpccKnowledgeSlot): Boolean;
var
  mAge: UInt64;
  mAnswer: TDpccDeclaringAnswer;
begin
  if not ASlot.Finished then
  begin
    // Läuft noch: dieselbe Anfrage weiter abwarten.
    Exit(True);
  end;
  mAge := TThread.GetTickCount64 - ASlot.FinishedAt;
  if ASlot.Failed then
  begin
    Exit(mAge < cFailureLifetimeMs);
  end;
  mAnswer := ASlot.Answer;
  if mAnswer.Indexing or not mAnswer.Available then
  begin
    Exit(mAge < cIncompleteLifetimeMs);
  end;
  Result := (mAge < cLifetimeMs) and
    (not ASlot.Seen or not FHasServerGeneration or (mAnswer.Generation = FServerGeneration));
end;

procedure TDpccKnowledgeCore.DropFinished(const AKeep: IDpccKnowledgeSlot);
var
  mPair: TPair<string, IDpccKnowledgeSlot>;
  mDrop: TList<string>;
  mKey: string;
begin
  mDrop := TList<string>.Create;
  try
    for mPair in FSlots do
    begin
      if (mPair.Value <> AKeep) and mPair.Value.Finished then
      begin
        mDrop.Add(mPair.Key);
      end;
    end;
    for mKey in mDrop do
    begin
      FSlots.Remove(mKey);
    end;
  finally
    mDrop.Free;
  end;
end;

function TDpccKnowledgeCore.Launch(const AFileName, AName: string): IDpccKnowledgeSlot;
var
  mSlot: IDpccKnowledgeSlot;
  mQuery: TDpccKnowledgeQuery;
  mFileName, mName: string;
begin
  Result := nil;
  mQuery := FHooks.Query;
  if not Assigned(mQuery) or not Assigned(FHooks.Post) then
  begin
    Exit;
  end;
  mSlot := TKnowledgeSlot.Create;
  mFileName := AFileName;
  mName := AName;
  // Der Arbeiter hält nur den Slot und die Anfrage, nie den Kern: Er darf den Kern überleben.
  if not FHooks.Post(
    procedure
    var
      mValue: TJSONValue;
    begin
      try
        mValue := mQuery(mFileName, mName, cRequestTimeoutMs);
        try
          mSlot.Complete(TDpccDeclaringAnswer.FromJson(mValue));
        finally
          mValue.Free;
        end;
      except
        on E: Exception do
        begin
          mSlot.Fail(E.ClassName + ': ' + E.Message);
        end;
      end;
    end) then
  begin
    Exit;
  end;
  Result := mSlot;
end;

function TDpccKnowledgeCore.Outcome(const ASlot: IDpccKnowledgeSlot; out AResult: string): Integer;
var
  mAnswer: TDpccDeclaringAnswer;
begin
  AResult := '';
  if not ASlot.Finished then
  begin
    Exit(DPCC_ANSWER_PENDING);
  end;
  if ASlot.Failed then
  begin
    if not ASlot.Seen then
    begin
      ASlot.MarkSeen;
      Log('Anfrage fehlgeschlagen: ' + ASlot.Error);
    end;
    Exit(DPCC_ANSWER_NONE);
  end;
  mAnswer := ASlot.Answer;
  if not ASlot.Seen then
  begin
    ASlot.MarkSeen;
    // Neuer Stand des Index: Ältere fertige Antworten gelten nicht mehr.
    if mAnswer.Available and (not FHasServerGeneration or (mAnswer.Generation <> FServerGeneration)) then
    begin
      if FHasServerGeneration then
      begin
        DropFinished(ASlot);
        Inc(FGeneration);
      end;
      FServerGeneration := mAnswer.Generation;
      FHasServerGeneration := True;
    end;
  end;
  if not mAnswer.Available then
  begin
    // Ohne Index: während des Aufbaus später noch einmal, sonst gibt es nichts zu wissen.
    if mAnswer.Indexing then
    begin
      Exit(DPCC_ANSWER_PENDING);
    end;
    Exit(DPCC_ANSWER_NONE);
  end;
  AResult := mAnswer.Lines;
  Result := DPCC_ANSWER_READY;
end;

function TDpccKnowledgeCore.DeclaringUnits(const AFileName, AName: string; AWaitMs: Cardinal;
  out AResult: string): Integer;
var
  mName, mKey: string;
  mSlot: IDpccKnowledgeSlot;
  mWaitMs: Cardinal;
begin
  AResult := '';
  mName := Trim(AName);
  if (State = DPCC_STATE_OFF) or (mName = '') or (Trim(AFileName) = '') then
  begin
    Exit(DPCC_ANSWER_NONE);
  end;
  mWaitMs := AWaitMs;
  if mWaitMs > DPCC_MAX_WAIT_MS then
  begin
    mWaitMs := DPCC_MAX_WAIT_MS;
  end;
  mKey := AnsiLowerCase(AFileName) + #0 + AnsiUpperCase(mName);
  if not FSlots.TryGetValue(mKey, mSlot) or not Usable(mSlot) then
  begin
    FSlots.Remove(mKey);
    if FSlots.Count >= cMaxEntries then
    begin
      DropFinished(nil);
    end;
    mSlot := Launch(AFileName, mName);
    if mSlot = nil then
    begin
      Exit(DPCC_ANSWER_NONE);
    end;
    FSlots.Add(mKey, mSlot);
  end;
  if (mWaitMs > 0) and not mSlot.Finished then
  begin
    mSlot.Await(mWaitMs);
  end;
  Result := Outcome(mSlot, AResult);
end;

{ TDpccKnowledgeService }

var
  // Die angemeldete Komponente; ihr Destruktor setzt sie zurück (die IDE kann sie vor uns freigeben).
  GService: TDpccKnowledgeService;

constructor TDpccKnowledgeService.CreateService(AOwner: TComponent; const AHooks: TDpccKnowledgeHooks);
begin
  inherited Create(AOwner);
  FCore := TDpccKnowledgeCore.Create(AHooks);
end;

destructor TDpccKnowledgeService.Destroy;
begin
  if GService = Self then
  begin
    GService := nil;
  end;
  FreeAndNil(FCore);
  inherited Destroy;
end;

function TDpccKnowledgeService.ContractVersion: Integer;
begin
  Result := DPCC_KNOWLEDGE_CONTRACT;
end;

function TDpccKnowledgeService.Capabilities: Cardinal;
begin
  Result := 0;
  if FCore <> nil then
  begin
    Result := FCore.Capabilities;
  end;
end;

function TDpccKnowledgeService.State: Integer;
begin
  Result := DPCC_STATE_OFF;
  try
    if FCore <> nil then
    begin
      Result := FCore.State;
    end;
  except
    // Nie eine Ausnahme zum Aufrufer (Vertrag).
    on Exception do
    begin
      Result := DPCC_STATE_OFF;
    end;
  end;
end;

function TDpccKnowledgeService.Generation: Int64;
begin
  Result := 0;
  try
    if FCore <> nil then
    begin
      Result := FCore.Generation;
    end;
  except
    on Exception do
    begin
      Result := 0;
    end;
  end;
end;

function TDpccKnowledgeService.DeclaringUnits(const AFileName, AName: string; AWaitMs: Cardinal;
  out AResult: string): Integer;
begin
  AResult := '';
  Result := DPCC_ANSWER_NONE;
  try
    if FCore <> nil then
    begin
      Result := FCore.DeclaringUnits(AFileName, AName, AWaitMs, AResult);
    end;
  except
    on Exception do
    begin
      AResult := '';
      Result := DPCC_ANSWER_NONE;
    end;
  end;
end;

{ TDpccKnowledgeRegistration }

class function TDpccKnowledgeRegistration.Start(AOwner: TComponent; const AHooks: TDpccKnowledgeHooks): Boolean;
var
  mService: TDpccKnowledgeService;
begin
  Result := False;
  if (GService <> nil) or (AOwner = nil) or (AOwner.FindComponent(DPCC_KNOWLEDGE_COMPONENT) <> nil) then
  begin
    Exit;
  end;
  mService := TDpccKnowledgeService.CreateService(AOwner, AHooks);
  try
    mService.Name := DPCC_KNOWLEDGE_COMPONENT;
  except
    on Exception do
    begin
      mService.Free;
      Exit;
    end;
  end;
  GService := mService;
  Result := True;
end;

class procedure TDpccKnowledgeRegistration.Stop;
var
  mService: TDpccKnowledgeService;
begin
  mService := GService;
  GService := nil;
  mService.Free;
end;

class function TDpccKnowledgeRegistration.Apply(AEnabled: Boolean; AOwner: TComponent;
  const AHooks: TDpccKnowledgeHooks): Boolean;
begin
  if not AEnabled then
  begin
    Stop;
  end
  else if GService = nil then
  begin
    Start(AOwner, AHooks);
  end;
  Result := GService <> nil;
end;

class function TDpccKnowledgeRegistration.Service: TDpccKnowledgeService;
begin
  Result := GService;
end;

initialization

finalization
  // Sicherheitsnetz: Steht die Komponente noch unter Application, gäbe die IDE sie später in entladenem Code frei.
  TDpccKnowledgeRegistration.Stop;

end.
