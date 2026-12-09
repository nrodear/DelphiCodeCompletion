unit dpcc.Core.DataNames.Plugin.Tests;

// Tests für die Seite des Plugins bei Feld- und Parameternamen: Zwischenspeicher von completion.fieldNameRoutines
// (TDpccFieldNameRoutinesFile: Lesen, Freigeben ohne Leck) und das Öffnen der Liste mit "'" in FieldByName('…')
// ohne Datenmenge davor im Rumpf von "with Q do" (TDpccWord.InWithDataNameString).

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TDpccFieldNameRoutinesFile.CurrentOf, Cached und Release.</summary>
  [TestFixture]
  TFieldNameRoutinesCacheTests = class
  private
    /// <summary>Eigener Ordner als %APPDATA% (darunter dpcc\settings.json).</summary>
    FAppData: string;
    procedure WriteSettings(const AJson: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Gelesen, zwischengespeichert und nach Release leer; die Leckprüfung des Tests sieht nichts übrig.
    /// </summary>
    [Test]
    procedure ReleaseFreesTheCache;
    /// <summary>Ohne settings.json: keine Routinen, nichts zwischengespeichert.</summary>
    [Test]
    procedure MissingFileCachesNothing;
    /// <summary>Nach Release liest der nächste Aufruf neu (geänderter Inhalt kommt an).</summary>
    [Test]
    procedure ReadsAgainAfterRelease;
  end;

  /// <summary>TDpccWord.InWithDataNameString.</summary>
  [TestFixture]
  TWithQuoteTests = class
  public
    /// <summary>Im Rumpf von "with Q do" mit Q als einzigem Ziel: ja; ohne with oder mit mehreren Zielen: nein.
    /// </summary>
    [Test]
    procedure OpensInsideWith;
    /// <summary>Den Text der Unit holt dpcc nur, wenn die Zeile nach FieldByName(' ohne Datenmenge aussieht.
    /// </summary>
    [Test]
    procedure ReadsTextOnlyForBareCalls;
    /// <summary>Wie die Code-Insight-Abfrage: das gerade getippte "'" steht nur in der Zeile, nicht im Text.
    /// </summary>
    [Test]
    procedure TypedQuoteOnlyInLine;
    /// <summary>"Q2. FieldByName('" (Leerraum nach dem Punkt) ist kein Aufruf ohne Datenmenge; der Text der Unit
    /// bleibt ungelesen.</summary>
    [Test]
    procedure SpaceAfterDotReadsNoText;
    /// <summary>"X := Q2." am Ende der Zeile davor und "FieldByName('" am Anfang der nächsten: kein Aufruf ohne
    /// Datenmenge.</summary>
    [Test]
    procedure ChainOverTwoLinesIsNoWithString;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Core.Completion.Word,
  dpcc.Core.Settings.FieldNameRoutines;

const
  cRoutines =
    '{ "completion": { "fieldNameRoutines": [' +
    '{ "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },' +
    '{ "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" } ] } }';

/// <summary>Unit mit AStatements im Rumpf von TForm1.Lade (Zeile 6 ist die erste Zeile im Rumpf).</summary>
function InBody(const AStatements: string): string;
begin
  Result :=
    'unit Unit1;'#13#10 +
    'interface'#13#10 +
    'implementation'#13#10 +
    '{$R *.dfm}'#13#10 +
    'procedure TForm1.Lade;'#13#10 +
    'begin'#13#10 +
    AStatements +
    'end;'#13#10 +
    'end.'#13#10;
end;

{ TFieldNameRoutinesCacheTests }

procedure TFieldNameRoutinesCacheTests.Setup;
begin
  TDpccFieldNameRoutinesFile.Release;
  FAppData := TPath.Combine(TPath.GetTempPath, Format('dpcc-routines-%d-%d', [MainThreadID,
    TThread.GetTickCount64 mod 100000]));
  TDirectory.CreateDirectory(TPath.Combine(FAppData, 'dpcc'));
end;

procedure TFieldNameRoutinesCacheTests.TearDown;
begin
  // Auch nach einem roten Test nichts im Zwischenspeicher lassen, sonst zählt die Leckprüfung es zum Test.
  TDpccFieldNameRoutinesFile.Release;
  if TDirectory.Exists(FAppData) then
  begin
    TDirectory.Delete(FAppData, True);
  end;
  FAppData := '';
end;

procedure TFieldNameRoutinesCacheTests.WriteSettings(const AJson: string);
begin
  TFile.WriteAllText(TPath.Combine(TPath.Combine(FAppData, 'dpcc'), 'settings.json'), AJson, TEncoding.UTF8);
end;

procedure TFieldNameRoutinesCacheTests.ReleaseFreesTheCache;
var
  mRoutines: TArray<TFieldNameRoutine>;
begin
  WriteSettings(cRoutines);
  mRoutines := TDpccFieldNameRoutinesFile.CurrentOf(FAppData);
  Assert.AreEqual(2, Integer(Length(mRoutines)));
  Assert.AreEqual('GetStr', mRoutines[0].Name);
  Assert.IsTrue(TDpccFieldNameRoutinesFile.Cached, 'zwischengespeichert');
  mRoutines := nil;
  TDpccFieldNameRoutinesFile.Release;
  Assert.IsFalse(TDpccFieldNameRoutinesFile.Cached, 'freigegeben');
end;

procedure TFieldNameRoutinesCacheTests.MissingFileCachesNothing;
begin
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.CurrentOf(FAppData))));
  Assert.IsFalse(TDpccFieldNameRoutinesFile.Cached);
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.CurrentOf(''))), 'ohne Ordner');
  Assert.IsFalse(TDpccFieldNameRoutinesFile.Cached);
end;

procedure TFieldNameRoutinesCacheTests.ReadsAgainAfterRelease;
begin
  WriteSettings(cRoutines);
  Assert.AreEqual(2, Integer(Length(TDpccFieldNameRoutinesFile.CurrentOf(FAppData))));
  WriteSettings('{ "completion": { "fieldNameRoutines": [ { "name": "Einzig", "nameIndex": 0 } ] } }');
  TDpccFieldNameRoutinesFile.Release;
  Assert.AreEqual(1, Integer(Length(TDpccFieldNameRoutinesFile.CurrentOf(FAppData))));
  TDpccFieldNameRoutinesFile.Release;
end;

{ TWithQuoteTests }

/// <summary>Zeile ALine von AText ohne Zeilenende.</summary>
function LineOf(const AText: string; ALine: Integer): string;
begin
  Result := AText.Split([#10])[ALine].TrimRight([#13]);
end;

procedure TWithQuoteTests.OpensInsideWith;
var
  mText: string;
  mText2: string;
  mGet: TFunc<string>;
begin
  mText := InBody('  with Q do X := FieldByName(''Na'').AsString;'#13#10);
  mGet :=
    function: string
    begin
      Result := mText;
    end;
  // Zeile 6, Cursor hinter "Na".
  Assert.IsTrue(TDpccWord.InWithDataNameString(LineOf(mText, 6), Pos('Na''', LineOf(mText, 6)) + 1, 6, mGet));
  // Die Zeile allein sagt es nicht (bisherige Prüfung).
  Assert.IsFalse(TDpccWord.InDataNameString(LineOf(mText, 6), Pos('Na''', LineOf(mText, 6)) + 1));
  mText2 := InBody('  with Q, Q2 do X := FieldByName(''Na'').AsString;'#13#10);
  mGet :=
    function: string
    begin
      Result := mText2;
    end;
  Assert.IsFalse(TDpccWord.InWithDataNameString(LineOf(mText2, 6), Pos('Na''', LineOf(mText2, 6)) + 1, 6, mGet),
    'mehrere Ziele');
  mText2 := InBody('  X := FieldByName(''Na'').AsString;'#13#10);
  Assert.IsFalse(TDpccWord.InWithDataNameString(LineOf(mText2, 6), Pos('Na''', LineOf(mText2, 6)) + 1, 6, mGet),
    'ohne with');
end;

procedure TWithQuoteTests.ReadsTextOnlyForBareCalls;
var
  mCalls: Integer;
  mGet: TFunc<string>;
begin
  mCalls := 0;
  mGet :=
    function: string
    begin
      Inc(mCalls);
      Result := InBody('  with Q do ShowMessage(''Na'');'#13#10);
    end;
  Assert.IsFalse(TDpccWord.InWithDataNameString('  with Q do ShowMessage(''Na'');', 27, 6, mGet));
  Assert.IsFalse(TDpccWord.InWithDataNameString('  with Q do Q.FieldByName(''Na'');', 29, 6, mGet));
  Assert.AreEqual(0, mCalls, 'kein Text gelesen');
  Assert.IsFalse(TDpccWord.InWithDataNameString('  with Q do X := FieldByName(''Na'');', 31, 6, nil), 'ohne Text');
end;

procedure TWithQuoteTests.TypedQuoteOnlyInLine;
var
  mText: string;
  mGet: TFunc<string>;
begin
  // Im Puffer fehlt das getippte "'" noch; die Zeile der Abfrage hat es schon.
  mText := InBody('  with Q do X := FieldByName('#13#10);
  mGet :=
    function: string
    begin
      Result := mText;
    end;
  Assert.IsTrue(TDpccWord.InWithDataNameString('  with Q do X := FieldByName(''', 30, 6, mGet));
end;

procedure TWithQuoteTests.SpaceAfterDotReadsNoText;
var
  mCalls: Integer;
  mText, mLine: string;
  mGet: TFunc<string>;
begin
  mCalls := 0;
  mText := InBody('  with Q do Q2. FieldByName(''Na'');'#13#10);
  mGet :=
    function: string
    begin
      Inc(mCalls);
      Result := mText;
    end;
  mLine := LineOf(mText, 6);
  Assert.IsFalse(TDpccWord.InWithDataNameString(mLine, Pos('Na''', mLine) + 1, 6, mGet));
  Assert.AreEqual(0, mCalls, 'kein Text gelesen');
  // Leerraum nach "do" bleibt ein Aufruf ohne Datenmenge.
  mText := InBody('  with Q do  FieldByName(''Na'');'#13#10);
  mLine := LineOf(mText, 6);
  Assert.IsTrue(TDpccWord.InWithDataNameString(mLine, Pos('Na''', mLine) + 1, 6, mGet));
  Assert.AreEqual(1, mCalls);
end;

procedure TWithQuoteTests.ChainOverTwoLinesIsNoWithString;
var
  mText, mLine: string;
  mGet: TFunc<string>;
begin
  mText := InBody('  with Q do'#13#10'    X := Q2.'#13#10'      FieldByName(''Na'');'#13#10);
  mGet :=
    function: string
    begin
      Result := mText;
    end;
  mLine := LineOf(mText, 8);
  Assert.IsFalse(TDpccWord.InWithDataNameString(mLine, Pos('Na''', mLine) + 1, 8, mGet));
  // Ohne Punkt am Ende der Zeile davor: Aufruf im with.
  mText := InBody('  with Q do'#13#10'    X :='#13#10'      FieldByName(''Na'');'#13#10);
  mLine := LineOf(mText, 8);
  Assert.IsTrue(TDpccWord.InWithDataNameString(mLine, Pos('Na''', mLine) + 1, 8, mGet));
end;

initialization
  TDUnitX.RegisterTestFixture(TFieldNameRoutinesCacheTests);
  TDUnitX.RegisterTestFixture(TWithQuoteTests);

end.
