unit dpcc.Common.Index.CacheWriterWait.Tests;

// G3 (E7): Zwei Instanzen am selben Projekt-Cache (zwei Fenster eines Editors, zwei IDEs). Die zweite liest nur
// (ReadOnlyCache) und wartet nur, solange die erste an einem Stand baut: Sperre samt Zeichen des Aufbaus
// (TIndexCacheDirectory.WriterBusy, wie Shell.Workspace.Indexing). Auf eine untätige erste mit fertigem Cache wartet
// sie nicht, ebenso nicht auf eine, die mitten im Aufbau endet; baut die erste gerade, übernimmt die zweite danach
// ihren Stand. Beide Instanzen laufen hier im selben Prozess: Eigene Sperren und Zeichen beantwortet der Prozess
// selbst, wie es zwei Prozesse über die Dateien tun.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TIndexCacheWriterWaitTests = class
  private
    FFolder: string;
    FCacheFile: string;
    /// <summary>P.dpr und B.pas in AFolder.</summary>
    procedure WriteSources(const AFolder: string);
  public
    /// <summary>Einmal-Belegungen eines Aufbaus mit Cache vor dem Leckmonitor.</summary>
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Die erste hat ihren Cache geschrieben und hält nur noch die Sperre: Die zweite wartet nicht und
    /// nimmt alles aus dem Cache.</summary>
    [Test]
    procedure IdleWriterIsNotAwaited;
    /// <summary>Die erste baut gerade (Zeichen gesetzt): Die zweite wartet, bis der Cache geschrieben ist, nicht die
    /// volle Zeit, und übernimmt den Stand der ersten, ohne selbst zu lesen.</summary>
    [Test]
    procedure BuildingWriterIsAwaitedAndTakenOver;
    /// <summary>Die erste endet mitten im Aufbau (wie ein Absturz: Sperre und Zeichen gehen mit dem Prozess): Die
    /// zweite wartet nicht die volle Zeit; die Datei des Zeichens bleibt liegen und gilt nicht.</summary>
    [Test]
    procedure WriterEndingMidBuildIsNotAwaited;
    /// <summary>Zeichen desselben Prozesses zählen: erst das letzte gibt die Datei frei; Done wirkt einmal, das
    /// Freigeben des Verweises ersetzt Done. WriterBusy nur mit Sperre und Zeichen.</summary>
    [Test]
    procedure MarksAreCounted;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.Diagnostics,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.Builder,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Service,
  dpcc.Common.Index.Adapters.DiskFileSystem,
  dpcc.Common.Index.Adapters.CacheDirectory;

const
  /// <summary>So lange wartete die zweite höchstens (wie cCacheWaitMs im Server, nur kürzer).</summary>
  cWaitMs = 20000;
  /// <summary>Darunter gilt „nicht gewartet“.</summary>
  cQuickMs = 5000;
  /// <summary>So lange baut die erste im Test, bevor sie liest und schreibt.</summary>
  cBuildMs = 1500;

/// <summary>Auftrag über P.dpr in AFolder mit dem Projekt-Cache ACacheFile.</summary>
function SourceRequest(const AFolder, ACacheFile: string): TIndexRequest;
begin
  Result := Default(TIndexRequest);
  Result.Defines := ['DEBUG', 'MSWINDOWS'];
  Result.Files := [TPath.Combine(AFolder, 'P.dpr')];
  Result.ResolveUnit :=
    function(const AUnitName: string): string
    begin
      Result := TPath.Combine(AFolder, AUnitName + '.pas');
      if not TFile.Exists(Result) then
      begin
        Result := '';
      end;
    end;
  Result.CacheFile := ACacheFile;
end;

/// <summary>Auftrag der zweiten Instanz: nur lesen, warten wie im Server (WriterBusy), höchstens cWaitMs.</summary>
function ReaderRequest(const AFolder, ACacheFile: string): TIndexRequest;
begin
  Result := SourceRequest(AFolder, ACacheFile);
  Result.ReadOnlyCache := True;
  Result.CacheBusy :=
    function: Boolean
    begin
      Result := TIndexCacheDirectory.WriterBusy(ACacheFile);
    end;
  Result.CacheWaitMs := cWaitMs;
end;

/// <summary>Auftrag der ersten Instanz: schreibt den Cache und gibt danach AMark frei (wie PrepareCache).</summary>
function WriterRequest(const AFolder, ACacheFile: string; const AMark: IIndexBuildMark): TIndexRequest;
begin
  Result := SourceRequest(AFolder, ACacheFile);
  Result.BuildDone :=
    procedure
    begin
      AMark.Done;
    end;
end;

/// <summary>Dienst mit eigenem Index und eigener Platte (wie ein eigener Prozess); merkt das Ergebnis.</summary>
function NewService(var AResult: TIndexBuildResult): TIndexService;
var
  mResult: ^TIndexBuildResult;
begin
  mResult := @AResult;
  Result := TIndexService.Create(TSymbolIndex.Create, TDiskIndexFileSystem.Create);
  Result.OnFinished :=
    procedure(const ABuilt: TIndexBuildResult; AElapsedMs: Int64)
    begin
      mResult^ := ABuilt;
    end;
end;

/// <summary>Ein ganzer Aufbau mit ARequest; liefert die Dauer in ms.</summary>
function RunService(const ARequest: TIndexRequest; out AResult: TIndexBuildResult): Int64;
var
  mService: TIndexService;
  mWatch: TStopwatch;
begin
  AResult := Default(TIndexBuildResult);
  mService := NewService(AResult);
  try
    mWatch := TStopwatch.StartNew;
    mService.Start(ARequest);
    mService.WaitFor;
    Result := mWatch.ElapsedMilliseconds;
  finally
    mService.Free;
  end;
end;

{ TIndexCacheWriterWaitTests }

procedure TIndexCacheWriterWaitTests.WriteSources(const AFolder: string);
begin
  ForceDirectories(AFolder);
  TFile.WriteAllText(TPath.Combine(AFolder, 'P.dpr'), 'program P;'#13#10'uses B;'#13#10'begin end.');
  TFile.WriteAllText(TPath.Combine(AFolder, 'B.pas'), 'unit B;'#13#10'interface'#13#10'type TB = class end;'#13#10 +
    'procedure RunB;'#13#10'implementation'#13#10'procedure RunB; begin end;'#13#10'end.');
end;

procedure TIndexCacheWriterWaitTests.WarmUp;
var
  mFolder: string;
  mMark: IIndexBuildMark;
  mLock: TStream;
  mResult: TIndexBuildResult;
begin
  mFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-g3-warm-%d', [MainThreadID]));
  WriteSources(mFolder);
  mLock := TIndexCacheDirectory.TryLock(TPath.Combine(mFolder, 'Cache\index.dpccidx'));
  try
    mMark := TIndexCacheDirectory.MarkBuilding(TPath.Combine(mFolder, 'Cache\index.dpccidx'));
    RunService(WriterRequest(mFolder, TPath.Combine(mFolder, 'Cache\index.dpccidx'), mMark), mResult);
    mMark := nil;
    RunService(ReaderRequest(mFolder, TPath.Combine(mFolder, 'Cache\index.dpccidx')), mResult);
  finally
    mLock.Free;
  end;
  try
    TDirectory.Delete(mFolder, True);
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
end;

procedure TIndexCacheWriterWaitTests.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-g3-%d-%d', [MainThreadID,
    TThread.GetTickCount64]));
  WriteSources(FFolder);
  FCacheFile := TPath.Combine(FFolder, 'Cache\index.dpccidx');
  ForceDirectories(ExtractFileDir(FCacheFile));
end;

procedure TIndexCacheWriterWaitTests.TearDown;
begin
  try
    TDirectory.Delete(FFolder, True);
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
  // Leer wie vor dem ersten Setup: Sonst zählte der Leckmonitor die Pfade als Rest.
  FFolder := '';
  FCacheFile := '';
end;

procedure TIndexCacheWriterWaitTests.IdleWriterIsNotAwaited;
var
  mLock: TStream;
  mMark: IIndexBuildMark;
  mResult: TIndexBuildResult;
  mElapsed: Int64;
begin
  // Die erste wie im Server: Zeichen, Sperre, Aufbau, Cache schreiben, Zeichen frei; die Sperre bleibt.
  mMark := TIndexCacheDirectory.MarkBuilding(FCacheFile);
  mLock := TIndexCacheDirectory.TryLock(FCacheFile);
  try
    Assert.IsNotNull(mLock, 'die erste sperrt den Cache');
    RunService(WriterRequest(FFolder, FCacheFile, mMark), mResult);
    mMark := nil;
    Assert.IsTrue(TFile.Exists(FCacheFile), 'die erste hat ihren Cache geschrieben');
    Assert.IsTrue(TIndexCacheDirectory.IsLocked(FCacheFile), 'die erste hält die Sperre weiter');
    Assert.IsFalse(TIndexCacheDirectory.IsBuilding(FCacheFile), 'die erste ist untätig');
    mElapsed := RunService(ReaderRequest(FFolder, FCacheFile), mResult);
    Assert.IsTrue(mElapsed < cQuickMs, Format('die zweite wartet nicht: %d ms', [mElapsed]));
    Assert.AreEqual(0, mResult.Parsed, 'nichts neu eingelesen');
    Assert.IsTrue(mResult.FromCache > 0, 'alles aus dem Cache der ersten');
  finally
    mLock.Free;
  end;
end;

procedure TIndexCacheWriterWaitTests.BuildingWriterIsAwaitedAndTakenOver;
var
  mLock: TStream;
  mMark: IIndexBuildMark;
  mFirst: TIndexService;
  mFirstResult, mResult: TIndexBuildResult;
  mRequest: TIndexRequest;
  mElapsed: Int64;
begin
  mMark := TIndexCacheDirectory.MarkBuilding(FCacheFile);
  mLock := TIndexCacheDirectory.TryLock(FCacheFile);
  try
    Assert.IsNotNull(mLock, 'die erste sperrt den Cache');
    mFirstResult := Default(TIndexBuildResult);
    mFirst := NewService(mFirstResult);
    try
      mRequest := WriterRequest(FFolder, FCacheFile, mMark);
      // Ein langer Aufbau: Bevor die erste liest und schreibt, vergeht cBuildMs.
      mRequest.Prepare :=
        procedure
        begin
          TThread.Sleep(cBuildMs);
        end;
      mFirst.Start(mRequest);
      mMark := nil;
      Assert.IsTrue(TIndexCacheDirectory.WriterBusy(FCacheFile), 'die erste baut');
      mElapsed := RunService(ReaderRequest(FFolder, FCacheFile), mResult);
      mFirst.WaitFor;
    finally
      mFirst.Free;
    end;
    Assert.IsTrue(mElapsed >= cBuildMs div 2, Format('die zweite hat gewartet: %d ms', [mElapsed]));
    Assert.IsTrue(mElapsed < cWaitMs - 2000, Format('nicht die volle Zeit: %d ms', [mElapsed]));
    Assert.IsTrue(mFirstResult.Parsed > 0, 'die erste hat gelesen');
    Assert.AreEqual(0, mResult.Parsed, 'die zweite liest nichts selbst');
    Assert.IsTrue(mResult.FromCache > 0, 'sie übernimmt den Stand der ersten');
    Assert.IsFalse(TIndexCacheDirectory.IsBuilding(FCacheFile), 'Zeichen nach dem Schreiben frei');
  finally
    mLock.Free;
  end;
end;

procedure TIndexCacheWriterWaitTests.WriterEndingMidBuildIsNotAwaited;
var
  mLock: TStream;
  mMark: IIndexBuildMark;
  mEnd: TThread;
  mResult: TIndexBuildResult;
  mElapsed: Int64;
begin
  mMark := TIndexCacheDirectory.MarkBuilding(FCacheFile);
  mLock := TIndexCacheDirectory.TryLock(FCacheFile);
  Assert.IsNotNull(mLock, 'die erste sperrt den Cache');
  Assert.IsTrue(TIndexCacheDirectory.WriterBusy(FCacheFile), 'die erste baut');
  // Die erste endet nach einer halben Sekunde ohne Cache: Mit dem Prozess gehen Sperre und Zeichen.
  mEnd := TThread.CreateAnonymousThread(
    procedure
    begin
      TThread.Sleep(500);
      // Done statt nil: Den Verweis hält auch ein Zwischenwert des Aufrufs bis zum Ende der Methode.
      mMark.Done;
      FreeAndNil(mLock);
    end);
  mEnd.FreeOnTerminate := False;
  try
    mEnd.Start;
    mElapsed := RunService(ReaderRequest(FFolder, FCacheFile), mResult);
    mEnd.WaitFor;
  finally
    mEnd.Free;
  end;
  Assert.IsTrue(mElapsed < cQuickMs, Format('die zweite wartet nicht die volle Zeit: %d ms', [mElapsed]));
  Assert.IsTrue(mResult.Parsed > 0, 'ohne Cache liest sie selbst');
  Assert.IsTrue(TFile.Exists(FCacheFile + TIndexCacheDirectory.cBuildingExtension +
    TIndexCacheDirectory.cLockExtension), 'die Datei des Zeichens bleibt liegen');
  Assert.IsFalse(TIndexCacheDirectory.IsBuilding(FCacheFile), 'und gilt nicht');
end;

procedure TIndexCacheWriterWaitTests.MarksAreCounted;
var
  mFirst, mSecond: IIndexBuildMark;
  mLock: TStream;
begin
  Assert.IsFalse(TIndexCacheDirectory.IsBuilding(FCacheFile), 'ohne Zeichen');
  mFirst := TIndexCacheDirectory.MarkBuilding(FCacheFile);
  mSecond := TIndexCacheDirectory.MarkBuilding(FCacheFile);
  Assert.IsTrue(TIndexCacheDirectory.IsBuilding(FCacheFile), 'zwei Zeichen');
  Assert.IsFalse(TIndexCacheDirectory.WriterBusy(FCacheFile), 'ohne Sperre lohnt kein Warten');
  mLock := TIndexCacheDirectory.TryLock(FCacheFile);
  try
    Assert.IsTrue(TIndexCacheDirectory.WriterBusy(FCacheFile), 'Sperre und Zeichen');
    mFirst.Done;
    mFirst.Done;
    Assert.IsTrue(TIndexCacheDirectory.IsBuilding(FCacheFile), 'das zweite gilt noch, Done wirkt einmal');
    mFirst := nil;
    Assert.IsTrue(TIndexCacheDirectory.IsBuilding(FCacheFile), 'auch nach dem Freigeben des ersten');
    mSecond := nil;
    Assert.IsFalse(TIndexCacheDirectory.IsBuilding(FCacheFile), 'das letzte gibt die Datei frei');
    Assert.IsFalse(TIndexCacheDirectory.WriterBusy(FCacheFile), 'die Sperre allein lohnt kein Warten');
  finally
    mLock.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TIndexCacheWriterWaitTests);

end.
