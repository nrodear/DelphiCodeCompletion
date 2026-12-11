unit dpcc.Common.Lsp.CompiledUnits;

// Units, die nur als .dcu vorliegen (S3), für die Vervollständigung in der uses-Klausel. Quelle sind die Ordner, in
// denen auch der Compiler sucht: Suchpfade des Projekts und Bibliothekspfad der Plattform (im Plugin-Betrieb aus der
// IDE, im Server-Betrieb aus -U der dccOptions, sonst aus der Registry der Installation). Gelesen werden nur die
// Verzeichnislisten (*.dcu), nie die Dateien.
// - Lookup wartet nie: Kennt das Verzeichnis den Pfadsatz noch nicht, plant es das Sammeln im eigenen Thread und
//   antwortet sofort mit False; die Liste kommt dann wie bisher nur aus dem Index. Gesammelt wird einmal je Pfadsatz.
// - Je Ordner bleibt die Auflistung mit dem Änderungszeitpunkt des Ordners im Speicher. Ist der Stand eines
//   Pfadsatzes älter als RecheckMs, vergleicht ein neuer Lauf im Hintergrund die Zeitpunkte und liest nur geänderte
//   Ordner neu; bis dahin gilt der alte Stand.
// - Fehlende Ordner zählen nicht. Fehler beim Lesen (Netzlaufwerk, Rechte) landen im Protokoll (OnLog), der Ordner
//   gilt dann als leer. Nach TimeLimitMs je Lauf bleiben die übrigen Ordner aus (Protokoll); ein Ordner, der länger
//   als cSlowMs braucht, steht ebenfalls im Protokoll.
// - Gleiche Namen in mehreren Ordnern zählen einmal, in der Suchreihenfolge der Ordner (wie beim Compiler).

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Lsp.Internals.Debouncer;

type
  /// <summary>Unit aus einer .dcu-Datei.</summary>
  TCompiledUnit = record
    /// <summary>Name wie die Datei ohne Endung (FireDAC.Comp.Client).</summary>
    UnitName: string;
    /// <summary>Voller Pfad der .dcu.</summary>
    FileName: string;
  end;

  TCompiledUnitLog = reference to procedure(const AText: string);

  /// <summary>Verzeichnis der Units aus .dcu-Dateien je Pfadsatz; threadsicher.</summary>
  TCompiledUnitDirectory = class
  public const
    /// <summary>Ein Ordner, dessen Auflistung länger dauert, steht im Protokoll.</summary>
    cSlowMs = 2000;
    /// <summary>Höchstens so viele Pfadsätze; danach beginnt das Verzeichnis neu (die Ordner bleiben).</summary>
    cMaxSets = 32;
  private type
    TFolder = record
      Stamp: TDateTime;
      Units: TArray<TCompiledUnit>;
    end;

    TPathSet = record
      Units: TArray<TCompiledUnit>;
      Ready: Boolean;
      Pending: Boolean;
      Checked: UInt64;
    end;
  private
    FLock: TObject;
    FScheduler: TDebouncer;
    // Ordner (groß, ohne abschließenden Trenner) → Auflistung. Unter FLock.
    FFolders: TDictionary<string, TFolder>;
    // Pfadsatz (Ordner groß, mit ; verbunden) → zusammengeführte Units. Unter FLock.
    FSets: TDictionary<string, TPathSet>;
    FStopping: Boolean;
    FOnLog: TCompiledUnitLog;
    FTimeLimitMs: Cardinal;
    FRecheckMs: Cardinal;
    function IsStopping: Boolean;
    procedure Log(const AText: string);
    /// <summary>Units in AFolder, aus dem Speicher, solange sich der Ordner nicht geändert hat.</summary>
    function FolderUnits(const AFolder: string): TArray<TCompiledUnit>;
    function ListFolder(const AFolder: string): TArray<TCompiledUnit>;
    /// <summary>Sammelt die Units von AFolders (Thread des Schedulers) und trägt sie unter AKey ein.</summary>
    procedure Collect(const AKey: string; const AFolders: TArray<string>);
    /// <summary>Stand von AKey; plant mit AStart das Sammeln, wenn nötig. Unter FLock.</summary>
    function Peek(const AKey: string; AStart: Boolean; out AUnits: TArray<TCompiledUnit>;
      out ASchedule: Boolean): Boolean;
  public
    /// <summary>ADelayMs: Verzögerung vor dem Sammeln im eigenen Thread; 0 sammelt sofort im aufrufenden Thread (für
    /// Tests).</summary>
    constructor Create(ADelayMs: Cardinal = 20);
    /// <summary>Hält das Sammeln an und wartet auf einen laufenden Ordner.</summary>
    destructor Destroy; override;
    /// <summary>Units aus AFolders ohne Doppelte; False (AUnits nil), solange der Pfadsatz noch nicht gesammelt ist.
    /// Wartet nie auf das Dateisystem.</summary>
    function Lookup(const AFolders: TArray<string>; out AUnits: TArray<TCompiledUnit>): Boolean;
    /// <summary>Beendet laufende Läufe beim nächsten Ordner; Lookup plant danach nichts mehr.</summary>
    procedure Stop;
    /// <summary>Ist AName ein möglicher Unit-Name (Bezeichner, durch Punkte getrennt)?</summary>
    class function IsUnitName(const AName: string): Boolean; static;
    /// <summary>Meldungen (Fehler, Zeitgrenze, Ergebnis); aus dem Thread des Schedulers.</summary>
    property OnLog: TCompiledUnitLog read FOnLog write FOnLog;
    /// <summary>Höchste Dauer eines Laufs; Vorgabe 10 s.</summary>
    property TimeLimitMs: Cardinal read FTimeLimitMs write FTimeLimitMs;
    /// <summary>Abstand, nach dem ein gesammelter Pfadsatz im Hintergrund auf Änderungen geprüft wird; Vorgabe 60 s.
    /// </summary>
    property RecheckMs: Cardinal read FRecheckMs write FRecheckMs;
  end;

implementation

uses
  System.Classes,
  System.IOUtils,
  dpcc.Text.LogMarks;

{ TCompiledUnitDirectory }

constructor TCompiledUnitDirectory.Create(ADelayMs: Cardinal);
begin
  inherited Create;
  FLock := TObject.Create;
  FFolders := TDictionary<string, TFolder>.Create;
  FSets := TDictionary<string, TPathSet>.Create;
  FTimeLimitMs := 10000;
  FRecheckMs := 60000;
  FScheduler := TDebouncer.Create(ADelayMs);
  FScheduler.OnError :=
    procedure(E: Exception)
    begin
      Log(Format('uses: Verzeichnis der .dcu-Units: %s', [TLogMarks.Text(E.Message)]));
    end;
end;

destructor TCompiledUnitDirectory.Destroy;
begin
  Stop;
  // Wartet auf einen laufenden Ordner; danach greift niemand mehr auf die Felder zu.
  FScheduler.Free;
  FSets.Free;
  FFolders.Free;
  FLock.Free;
  inherited;
end;

procedure TCompiledUnitDirectory.Stop;
begin
  TMonitor.Enter(FLock);
  try
    FStopping := True;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TCompiledUnitDirectory.IsStopping: Boolean;
begin
  TMonitor.Enter(FLock);
  try
    Result := FStopping;
  finally
    TMonitor.Exit(FLock);
  end;
end;

procedure TCompiledUnitDirectory.Log(const AText: string);
begin
  if Assigned(FOnLog) then
  begin
    FOnLog(AText);
  end;
end;

class function TCompiledUnitDirectory.IsUnitName(const AName: string): Boolean;
var
  mPart: string;
  mIndex: Integer;
begin
  Result := AName <> '';
  for mPart in AName.Split(['.']) do
  begin
    if (mPart = '') or not CharInSet(mPart[1], ['A'..'Z', 'a'..'z', '_']) then
    begin
      Exit(False);
    end;
    for mIndex := 2 to Length(mPart) do
    begin
      if not CharInSet(mPart[mIndex], ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      begin
        Exit(False);
      end;
    end;
  end;
end;

function TCompiledUnitDirectory.ListFolder(const AFolder: string): TArray<TCompiledUnit>;
var
  mRecord: TSearchRec;
  mList: TList<TCompiledUnit>;
  mUnit: TCompiledUnit;
begin
  mList := TList<TCompiledUnit>.Create;
  try
    if FindFirst(IncludeTrailingPathDelimiter(AFolder) + '*.dcu', faAnyFile, mRecord) = 0 then
    begin
      try
        repeat
          // "*.dcu" findet unter Windows auch längere Endungen; nur echte .dcu zählen.
          if (mRecord.Attr and faDirectory = 0) and SameText(ExtractFileExt(mRecord.Name), '.dcu') then
          begin
            mUnit.UnitName := ChangeFileExt(mRecord.Name, '');
            mUnit.FileName := IncludeTrailingPathDelimiter(AFolder) + mRecord.Name;
            if IsUnitName(mUnit.UnitName) then
            begin
              mList.Add(mUnit);
            end;
          end;
        until IsStopping or (FindNext(mRecord) <> 0);
      finally
        FindClose(mRecord);
      end;
    end;
    Result := mList.ToArray;
  finally
    mList.Free;
  end;
end;

function TCompiledUnitDirectory.FolderUnits(const AFolder: string): TArray<TCompiledUnit>;
var
  mKey: string;
  mFolder: TFolder;
  mStamp: TDateTime;
  mStart, mElapsed: UInt64;
begin
  Result := nil;
  mKey := UpperCase(ExcludeTrailingPathDelimiter(AFolder));
  try
    mStart := TThread.GetTickCount64;
    // Fehlende Ordner (etwa $(BDSUSERDIR)\Imports) sind üblich und kein Fehler.
    if (AFolder = '') or not DirectoryExists(AFolder) then
    begin
      Exit;
    end;
    mStamp := TDirectory.GetLastWriteTime(AFolder);
    TMonitor.Enter(FLock);
    try
      if FFolders.TryGetValue(mKey, mFolder) and (mFolder.Stamp = mStamp) then
      begin
        Exit(mFolder.Units);
      end;
    finally
      TMonitor.Exit(FLock);
    end;
    mFolder.Stamp := mStamp;
    mFolder.Units := ListFolder(AFolder);
    mElapsed := TThread.GetTickCount64 - mStart;
    if mElapsed > cSlowMs then
    begin
      Log(Format('uses: Ordner %s brauchte %d ms für die Liste der .dcu', [TLogMarks.Path(AFolder),
        Int64(mElapsed)]));
    end;
    if not IsStopping then
    begin
      TMonitor.Enter(FLock);
      try
        FFolders.AddOrSetValue(mKey, mFolder);
      finally
        TMonitor.Exit(FLock);
      end;
    end;
    Result := mFolder.Units;
  except
    // lsp-ignore: catch-all-without-raise -- Fehlergrenze je Ordner; der Ordner gilt als leer, OnLog meldet
    on E: Exception do
    begin
      Log(Format('uses: Ordner %s nicht lesbar: %s', [TLogMarks.Path(AFolder), TLogMarks.Text(E.Message)]));
      Result := nil;
    end;
  end;
end;

procedure TCompiledUnitDirectory.Collect(const AKey: string; const AFolders: TArray<string>);
var
  mStart: UInt64;
  mSeen: TDictionary<string, Boolean>;
  mUnits: TList<TCompiledUnit>;
  mFolder: string;
  mUnit: TCompiledUnit;
  mRead: Integer;
  mSet: TPathSet;
  mFirst: Boolean;
begin
  mStart := TThread.GetTickCount64;
  mRead := 0;
  mSeen := TDictionary<string, Boolean>.Create;
  mUnits := TList<TCompiledUnit>.Create;
  try
    for mFolder in AFolders do
    begin
      if IsStopping then
      begin
        Exit;
      end;
      if TThread.GetTickCount64 - mStart > FTimeLimitMs then
      begin
        Log(Format('uses: Zeitgrenze von %d ms für die .dcu-Units erreicht, %d von %d Ordnern gelesen',
          [FTimeLimitMs, mRead, Length(AFolders)]));
        Break;
      end;
      for mUnit in FolderUnits(mFolder) do
      begin
        if not mSeen.ContainsKey(UpperCase(mUnit.UnitName)) then
        begin
          mSeen.Add(UpperCase(mUnit.UnitName), True);
          mUnits.Add(mUnit);
        end;
      end;
      Inc(mRead);
    end;
    // Gemeldet wird nur ein neuer oder geänderter Stand, nicht jede Prüfung.
    mFirst := False;
    TMonitor.Enter(FLock);
    try
      // Fehlt der Pfadsatz, hat Lookup das Verzeichnis inzwischen neu begonnen (cMaxSets).
      if FSets.TryGetValue(AKey, mSet) then
      begin
        mFirst := not mSet.Ready or (Length(mSet.Units) <> mUnits.Count);
        mSet.Units := mUnits.ToArray;
        mSet.Ready := True;
        mSet.Pending := False;
        mSet.Checked := TThread.GetTickCount64;
        FSets[AKey] := mSet;
      end;
    finally
      TMonitor.Exit(FLock);
    end;
    if mFirst then
    begin
      Log(Format('uses: %d Units als .dcu aus %d Ordnern in %d ms (im Hintergrund)',
        [mUnits.Count, mRead, Int64(TThread.GetTickCount64 - mStart)]));
    end;
  finally
    mUnits.Free;
    mSeen.Free;
  end;
end;

function TCompiledUnitDirectory.Peek(const AKey: string; AStart: Boolean; out AUnits: TArray<TCompiledUnit>;
  out ASchedule: Boolean): Boolean;
var
  mSet: TPathSet;
  mKnown: Boolean;
begin
  AUnits := nil;
  ASchedule := False;
  mKnown := FSets.TryGetValue(AKey, mSet);
  Result := mKnown and mSet.Ready;
  if Result then
  begin
    AUnits := mSet.Units;
  end;
  if not AStart or FStopping then
  begin
    Exit;
  end;
  if not mKnown then
  begin
    if FSets.Count >= cMaxSets then
    begin
      FSets.Clear;
    end;
    mSet := Default(TPathSet);
  end
  else if mSet.Pending or (mSet.Ready and (TThread.GetTickCount64 - mSet.Checked < FRecheckMs)) then
  begin
    Exit;
  end;
  mSet.Pending := True;
  FSets.AddOrSetValue(AKey, mSet);
  ASchedule := True;
end;

function TCompiledUnitDirectory.Lookup(const AFolders: TArray<string>; out AUnits: TArray<TCompiledUnit>): Boolean;
var
  mKey, mFolder: string;
  mFolders: TArray<string>;
  mSchedule: Boolean;
begin
  AUnits := nil;
  if Length(AFolders) = 0 then
  begin
    Exit(False);
  end;
  mKey := '';
  for mFolder in AFolders do
  begin
    mKey := mKey + UpperCase(ExcludeTrailingPathDelimiter(mFolder)) + ';';
  end;
  TMonitor.Enter(FLock);
  try
    Result := Peek(mKey, True, AUnits, mSchedule);
  finally
    TMonitor.Exit(FLock);
  end;
  if not mSchedule then
  begin
    Exit;
  end;
  mFolders := Copy(AFolders);
  FScheduler.Schedule(mKey,
    procedure
    begin
      Collect(mKey, mFolders);
    end);
  // Ohne Verzögerung (Tests) ist der Lauf hier schon fertig; sonst bleibt es beim Stand von eben.
  TMonitor.Enter(FLock);
  try
    Result := Peek(mKey, False, AUnits, mSchedule);
  finally
    TMonitor.Exit(FLock);
  end;
end;

end.
