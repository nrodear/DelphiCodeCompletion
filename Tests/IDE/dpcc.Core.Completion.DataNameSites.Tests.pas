unit dpcc.Core.Completion.DataNameSites.Tests;

// Tests für die Auslöser des Plugins an den weiteren Stellen mit Feld-, Parameter- und Komponentennamen
// (TDpccWord.InDataNameString mit den Regeln des Servers) und für das Lesen der eigenen Hilfsroutinen aus
// settings.json (TDpccFieldNameRoutinesFile.FromText).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccDataNameSitesTests = class
  public
    /// <summary>"'" öffnet die Liste auch in FindParam, FieldValues, DS['…'], Locate, Lookup, DataField und
    /// Verwandten, FindComponent und FindChildControl; in anderen Strings nicht.</summary>
    [Test]
    procedure TriggersAtTheFurtherSites;
    /// <summary>Wie die Code-Insight-Abfrage: Das gerade getippte "'" steht noch nicht in der Zeile.</summary>
    [Test]
    procedure TriggersWithTheTypedQuote;
    /// <summary>Ein getipptes ' öffnet an der Kurzform DS['…'] nicht von selbst (Dict['…'] wäre sonst ein leeres
    /// Fenster); Strg+Leertaste gilt dort weiter, die anderen Stellen öffnen wie bisher.</summary>
    [Test]
    procedure ShortFormOpensOnlyOnRequest;
    /// <summary>Eigene Hilfsroutinen lösen nur mit Eintrag aus und nur im eingestellten Argument.</summary>
    [Test]
    procedure TriggersInConfiguredRoutines;
    /// <summary>completion.fieldNameRoutines aus dem Text von settings.json: gültige Einträge, ungültige entfallen,
    /// Kommentare erlaubt; ohne Schlüssel, mit einem Wert, der keine Liste ist, und bei kaputtem Text keine.</summary>
    [Test]
    procedure ReadsRoutinesFromSettingsText;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Core.Completion.Word,
  dpcc.Core.Settings.FieldNameRoutines;

/// <summary>InDataNameString an der Stelle von "|" in ATyped.</summary>
function InString(const ATyped: string; const ARoutines: TArray<TFieldNameRoutine>): Boolean;
begin
  Result := TDpccWord.InDataNameString(StringReplace(ATyped, '|', '', []), Pos('|', ATyped) - 1, ARoutines);
end;

/// <summary>Wie TDpccCodeInsightQueries.InDataNameString(True): erst die Zeile, dann mit "'" am Cursor.</summary>
function WithTypedQuote(const ATyped: string): Boolean;
var
  mLine: string;
  mCharacter: Integer;
begin
  mCharacter := Pos('|', ATyped) - 1;
  mLine := StringReplace(ATyped, '|', '', []);
  Result := TDpccWord.InDataNameString(mLine, mCharacter);
  if not Result then
  begin
    Insert('''', mLine, mCharacter + 1);
    Result := TDpccWord.InDataNameString(mLine, mCharacter + 1);
  end;
end;

{ TDpccDataNameSitesTests }

procedure TDpccDataNameSitesTests.TriggersAtTheFurtherSites;
begin
  Assert.IsTrue(InString('  qryOrders.FindParam(''|', nil), 'FindParam');
  Assert.IsTrue(InString('  V := qryOrders.FieldValues[''|', nil), 'FieldValues');
  Assert.IsTrue(InString('  V := qryOrders[''|', nil), 'DS[…]');
  Assert.IsTrue(InString('  qryOrders.Locate(''ID;|', nil), 'Locate');
  Assert.IsTrue(InString('  V := qryCustomers.Lookup(''ID'', 5, ''|', nil), 'Lookup, drittes Argument');
  Assert.IsTrue(InString('  edtName.DataField := ''|', nil), 'DataField');
  Assert.IsTrue(InString('  qryOrders.IndexFieldNames := ''NAME;|', nil), 'IndexFieldNames');
  Assert.IsTrue(InString('  qryOrders.MasterFields := ''|', nil), 'MasterFields');
  Assert.IsTrue(InString('  cbxCustomer.ListField := ''|', nil), 'ListField');
  Assert.IsTrue(InString('  C := FindComponent(''|', nil), 'FindComponent');
  Assert.IsTrue(InString('  C := pnlTop.FindChildControl(''|', nil), 'FindChildControl');
  // Wie bisher.
  Assert.IsTrue(InString('  qryOrders.FieldByName(''cu|', nil), 'FieldByName');
  // Grenzen.
  Assert.IsFalse(InString('  ShowMessage(''|', nil), 'anderer Aufruf');
  Assert.IsFalse(InString('  edtName.Caption := ''|', nil), 'andere Eigenschaft');
  Assert.IsFalse(InString('  qryCustomers.Lookup(''ID'', ''|', nil), 'Lookup, zweites Argument');
  Assert.IsFalse(InString('  // edtName.DataField := ''|', nil), 'Kommentar');
  Assert.IsFalse(InString('  edtName.DataField := ''ID''|;', nil), 'hinter dem String');
end;

procedure TDpccDataNameSitesTests.TriggersWithTheTypedQuote;
begin
  Assert.IsTrue(WithTypedQuote('  edtName.DataField := |'), 'DataField');
  Assert.IsTrue(WithTypedQuote('  qryOrders.Locate(|'), 'Locate');
  Assert.IsTrue(WithTypedQuote('  V := qryOrders.FieldValues[|'), 'FieldValues');
  Assert.IsTrue(WithTypedQuote('  C := FindComponent(|'), 'FindComponent');
  Assert.IsFalse(WithTypedQuote('  S := |'), 'Variable');
end;

procedure TDpccDataNameSitesTests.ShortFormOpensOnlyOnRequest;
begin
  Assert.IsFalse(TDpccWord.OpensOnQuote('  V := qryOrders[''', 18, nil), 'DS[…]');
  Assert.IsFalse(TDpccWord.OpensOnQuote('  V := Dict[''', 13, nil), 'Dict[…]');
  Assert.IsTrue(TDpccWord.InDataNameString('  V := qryOrders[''', 18, nil), 'Strg+Leertaste an DS[…]');
  Assert.IsTrue(TDpccWord.OpensOnQuote('  V := qryOrders.FieldValues[''', 30, nil), 'FieldValues');
  Assert.IsTrue(TDpccWord.OpensOnQuote('  qryOrders.FieldByName(''', 25, nil), 'FieldByName');
  Assert.IsTrue(TDpccWord.OpensOnQuote('  edtName.DataField := ''', 24, nil), 'DataField');
end;

procedure TDpccDataNameSitesTests.TriggersInConfiguredRoutines;
var
  Routines: TArray<TFieldNameRoutine>;
  Routine: TFieldNameRoutine;
begin
  Assert.IsFalse(InString('  S := GetStr(qryOrders, ''|', nil), 'ohne Eintrag');
  Assert.IsTrue(TFieldNameRoutines.TryCreate('GetStr', 1, 0, '', Routine));
  Routines := [Routine];
  Assert.IsTrue(TFieldNameRoutines.TryCreate('TDataSetHelper.Str', 0, TFieldNameRoutines.cObjectBeforeDot, '',
    Routine));
  Routines := Routines + [Routine];
  Assert.IsTrue(InString('  S := GetStr(qryOrders, ''|', Routines), 'GetStr');
  Assert.IsTrue(InString('  S := qryOrders.Str(''|', Routines), 'DS.Str');
  Assert.IsFalse(InString('  S := GetStr(''|', Routines), 'anderes Argument');
  Assert.IsFalse(InString('  S := Str(''|', Routines), 'ohne Objekt');
end;

procedure TDpccDataNameSitesTests.ReadsRoutinesFromSettingsText;
var
  Routines: TArray<TFieldNameRoutine>;
begin
  Routines := TDpccFieldNameRoutinesFile.FromText(
    '{'#13#10 +
    '  // eigene Ankerstellen'#13#10 +
    '  "completion": {'#13#10 +
    '    "fieldNameRoutines": ['#13#10 +
    '      { "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },'#13#10 +
    '      { "name": "TDataSetHelper.Str", "nameIndex": 0 },'#13#10 +
    '      { "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" },'#13#10 +
    '      { "name": "OhneIndex" },'#13#10 +
    '      { "name": "Text", "nameIndex": "1" },'#13#10 +
    '      { "name": "Art", "nameIndex": 0, "kind": 1 },'#13#10 +
    '      { "name": 5, "nameIndex": 0 },'#13#10 +
    '      "GetInt"'#13#10 +
    '    ]'#13#10 +
    '  }'#13#10 +
    '}');
  Assert.AreEqual(3, Integer(Length(Routines)), 'drei gültige');
  Assert.AreEqual('GetStr', Routines[0].Name);
  Assert.AreEqual(0, Routines[0].DataSetIndex);
  Assert.IsTrue(Routines[1].FromObject, 'ohne dataSetIndex');
  Assert.IsTrue(Routines[2].Params, 'kind param');
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.FromText('{ "completion": { "keywords": true } }'))),
    'ohne Schlüssel');
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.FromText(
    '{ "completion": { "fieldNameRoutines": "GetStr" } }'))), 'keine Liste');
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.FromText('{ "completion": '))), 'kaputt');
  Assert.AreEqual(0, Integer(Length(TDpccFieldNameRoutinesFile.FromText(''))), 'leer');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccDataNameSitesTests);

end.
