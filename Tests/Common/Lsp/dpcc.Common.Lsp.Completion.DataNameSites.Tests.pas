unit dpcc.Common.Lsp.Completion.DataNameSites.Tests;

// Tests für die weiteren Stellen mit Feld-, Parameter- und Komponentennamen (dpcc.Common.Editing.DataNameSites):
// FieldValues und DS['…'], FindParam, Locate und Lookup mit Listen, Zuweisungen an DataField und Verwandte über die
// Kette in der Formulardatei, FindComponent und FindChildControl, gespeicherte Prozeduren und eigene Hilfsroutinen aus
// completion.fieldNameRoutines (Lesen der Einstellung und Erkennen). In den getippten Zeilen steht "|" für den Cursor.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Lsp.CompletionRequest;

type
  [TestFixture]
  TDataNameSitesTests = class
  private
    FRoutines: TArray<TFieldNameRoutine>;
    /// <summary>TDataFieldNames.CallAt an der Stelle von "|" in ATyped, mit FRoutines.</summary>
    function CallOf(const ATyped: string; out ACall: TDataNameCall): Boolean;
    /// <summary>TCompletionForms.DataNameItems an der Stelle von "|" in ATyped (Zeile 3 einer Unit mit
    /// {$R *.dfm}, Formular cForm), completion.fieldNameRoutines = FRoutines.</summary>
    function ItemsOf(const ATyped: string; out AItems: TCompletionItems): Boolean;
    /// <summary>Namen der Einträge, mit Komma getrennt.</summary>
    function NamesOf(const AItems: TCompletionItems): string;
    /// <summary>Hängt einen gültigen Eintrag an FRoutines an.</summary>
    procedure AddRoutine(const AName: string; ANameIndex, ADataSetIndex: Integer; const AKind: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    { Erkennen der Stelle }

    /// <summary>FindParam und Params.FindParam: Parameternamen wie ParamByName, auch ohne Formular eine Stelle.
    /// </summary>
    [Test]
    procedure FindParamIsLikeParamByName;
    /// <summary>DS.FieldValues['…'] und DS['…'] sind Feldnamen, DS.ParamValues['…'] Parameternamen; nicht hinter
    /// ".Fields", nicht hinter einem Aufruf und nicht ohne Namen vor "[".</summary>
    [Test]
    procedure IndexSites;
    /// <summary>Locate im ersten, Lookup im ersten und dritten Argument, beide als Liste; nicht im zweiten
    /// Argument, nicht ohne Datenmenge und nur, wenn das Literal das ganze Argument ist.</summary>
    [Test]
    procedure LocateAndLookupArguments;
    /// <summary>Die acht Eigenschaften mit ihrem Weg zur Datenmenge; andere Eigenschaften und Zuweisungen ohne
    /// Objekt davor nicht.</summary>
    [Test]
    procedure PropertyAssignments;
    /// <summary>FindComponent: ohne Objekt bzw. Self das eigene Formular, frmX das Formular frmX, längere Ketten
    /// nicht. FindChildControl: ohne Objekt das Formular, sonst das Objekt X.</summary>
    [Test]
    procedure ComponentSites;
    /// <summary>In Listen mit ";" ersetzt ein Eintrag nur das Stück am Cursor (ohne Leerraum am Rand); die übrigen
    /// Stücke sind schon genannt, ohne Zusatz wie ":D". Ohne Liste der ganze Inhalt.</summary>
    [Test]
    procedure ListItemAtTheCursor;

    { Eigene Hilfsroutinen }

    /// <summary>Datenmenge als Argument (vor oder hinter dem Namen) bzw. als Objekt vor dem Punkt, Feld- oder
    /// Parameternamen; nur im eingestellten Argument, nicht ohne Eintrag, nicht mit einem Ausdruck als
    /// Datenmenge.</summary>
    [Test]
    procedure ConfiguredRoutinesAreRecognized;
    /// <summary>completion.fieldNameRoutines: gültige Einträge in der Reihenfolge der Datei, ungültige entfallen
    /// ohne Meldung; kein Eintrag als Vorgabe und bei einem Wert, der keine Liste ist.</summary>
    [Test]
    procedure ReadFromSettings;
    /// <summary>TryCreate: Grenzen der Indizes, Name als Bezeichner bzw. Kette, Art.</summary>
    [Test]
    procedure TryCreateChecksEachEntry;

    { Namen aus der Formulardatei }

    /// <summary>FieldValues und DS['…'] bringen die Felder der Datenmenge; ein unbekanntes Objekt vor "[" ist ein
    /// String wie jeder andere.</summary>
    [Test]
    procedure IndexOffersFieldNames;
    /// <summary>Locate und Lookup: Felder der Datenmenge ohne die schon genannten; der Eintrag ersetzt nur das
    /// Stück am Cursor.</summary>
    [Test]
    procedure LocateAndLookupOfferTheRest;
    /// <summary>DataField über DataSource, KeyField und ListField über ListSource, MasterFields über MasterSource,
    /// IndexFieldNames der Datenmenge selbst, KeyFields der Datenmenge des Felds, LookupKeyFields und
    /// LookupResultField der LookupDataSet.</summary>
    [Test]
    procedure PropertiesFollowTheChain;
    /// <summary>Ohne DataSource bzw. mit einer Datenmenge in einem nicht auffindbaren Datenmodul: keine Stelle.
    /// </summary>
    [Test]
    procedure UnresolvedChainGivesNothing;
    /// <summary>FindComponent: alle Komponenten des Formulars mit Typ; FindChildControl: die direkten
    /// Steuerelemente, am Formular ohne nicht-visuelle Komponenten; ein unbekanntes Formular bringt nichts.</summary>
    [Test]
    procedure ComponentNamesFromTheForm;
    /// <summary>Gespeicherte Prozedur: ParamByName und FindParam aus der ParamData-Sammlung.</summary>
    [Test]
    procedure StoredProcedureParams;
    /// <summary>Eigene Hilfsroutinen bringen die Felder bzw. Parameter der Datenmenge aus dem Argument oder vor dem
    /// Punkt.</summary>
    [Test]
    procedure ConfiguredRoutinesOfferNames;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Configuration.Parser,
  dpcc.Common.Editing.DataNameSites,
  dpcc.Common.Lsp.Completion.Forms,
  dpcc.Common.Lsp.Completion.TestSupport;

const
  cForm =
    'object frmOrders: TfrmOrders'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Width = 400'#13#10 +
    '  Height = 300'#13#10 +
    '  object pnlTop: TPanel'#13#10 +
    '    Left = 0'#13#10 +
    '    Top = 0'#13#10 +
    '    Width = 400'#13#10 +
    '    Height = 41'#13#10 +
    '    object edtName: TDBEdit'#13#10 +
    '      Left = 8'#13#10 +
    '      Top = 8'#13#10 +
    '      Width = 121'#13#10 +
    '      Height = 21'#13#10 +
    '      DataField = ''CUSTOMER_ID'''#13#10 +
    '      DataSource = dsOrders'#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object cbxCustomer: TDBLookupComboBox'#13#10 +
    '    Left = 8'#13#10 +
    '    Top = 60'#13#10 +
    '    Width = 145'#13#10 +
    '    Height = 21'#13#10 +
    '    DataSource = dsOrders'#13#10 +
    '    ListSource = dsCustomers'#13#10 +
    '  end'#13#10 +
    '  object qryOrders: TFDQuery'#13#10 +
    '    MasterSource = dsCustomers'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select O.ID, O.CUSTOMER_ID, O.COUNTRY, O.CITY from ORDERS O'')'#13#10 +
    '    Left = 40'#13#10 +
    '    Top = 100'#13#10 +
    '    object qryOrdersCUSTOMER_NAME: TStringField'#13#10 +
    '      FieldKind = fkLookup'#13#10 +
    '      FieldName = ''CUSTOMER_NAME'''#13#10 +
    '      LookupDataSet = qryCustomers'#13#10 +
    '      Lookup = True'#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    '  object dsOrders: TDataSource'#13#10 +
    '    DataSet = qryOrders'#13#10 +
    '    Left = 80'#13#10 +
    '    Top = 100'#13#10 +
    '  end'#13#10 +
    '  object qryCustomers: TFDQuery'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select C.ID, C.NAME, C.ZIP from CUSTOMERS C'')'#13#10 +
    '    Left = 120'#13#10 +
    '    Top = 100'#13#10 +
    '  end'#13#10 +
    '  object dsCustomers: TDataSource'#13#10 +
    '    DataSet = qryCustomers'#13#10 +
    '    Left = 160'#13#10 +
    '    Top = 100'#13#10 +
    '  end'#13#10 +
    '  object spCalc: TFDStoredProc'#13#10 +
    '    StoredProcName = ''CALC'''#13#10 +
    '    ParamData = <'#13#10 +
    '      item'#13#10 +
    '        Name = ''@RETURN_VALUE'''#13#10 +
    '        DataType = ftInteger'#13#10 +
    '        ParamType = ptResult'#13#10 +
    '      end'#13#10 +
    '      item'#13#10 +
    '        Name = ''AMOUNT'''#13#10 +
    '        DataType = ftCurrency'#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end>'#13#10 +
    '    Left = 200'#13#10 +
    '    Top = 100'#13#10 +
    '  end'#13#10 +
    '  object dsExtern: TDataSource'#13#10 +
    '    DataSet = DM.qryArticles'#13#10 +
    '    Left = 240'#13#10 +
    '    Top = 100'#13#10 +
    '  end'#13#10 +
    '  object edtArticle: TDBEdit'#13#10 +
    '    Left = 8'#13#10 +
    '    Top = 90'#13#10 +
    '    Width = 121'#13#10 +
    '    Height = 21'#13#10 +
    '    DataSource = dsExtern'#13#10 +
    '  end'#13#10 +
    '  object edtLoose: TDBEdit'#13#10 +
    '    Left = 8'#13#10 +
    '    Top = 120'#13#10 +
    '    Width = 121'#13#10 +
    '    Height = 21'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  /// <summary>Felder von qryOrders: persistentes Feld, dann die Spalten der Anweisung.</summary>
  cOrderFields = 'CUSTOMER_NAME,ID,CUSTOMER_ID,COUNTRY,CITY';
  cCustomerFields = 'ID,NAME,ZIP';

/// <summary>Zeile ohne "|" und Zeichen vor dem Cursor.</summary>
procedure Cursor(const ATyped: string; out ALine: string; out ACharacter: Integer);
begin
  ACharacter := Pos('|', ATyped) - 1;
  ALine := StringReplace(ATyped, '|', '', []);
end;

{ TDataNameSitesTests }

procedure TDataNameSitesTests.TearDown;
begin
  // Einträge freigeben, sonst zählt die Leckprüfung sie zum Test.
  FRoutines := nil;
end;

procedure TDataNameSitesTests.Setup;
begin
  FRoutines := nil;
end;

procedure TDataNameSitesTests.AddRoutine(const AName: string; ANameIndex, ADataSetIndex: Integer;
  const AKind: string);
var
  mRoutine: TFieldNameRoutine;
begin
  Assert.IsTrue(TFieldNameRoutines.TryCreate(AName, ANameIndex, ADataSetIndex, AKind, mRoutine), AName);
  FRoutines := FRoutines + [mRoutine];
end;

function TDataNameSitesTests.CallOf(const ATyped: string; out ACall: TDataNameCall): Boolean;
var
  mLine: string;
  mCharacter: Integer;
begin
  Cursor(ATyped, mLine, mCharacter);
  Result := TDataFieldNames.CallAt(mLine, mCharacter, FRoutines, ACall);
end;

function TDataNameSitesTests.ItemsOf(const ATyped: string; out AItems: TCompletionItems): Boolean;
var
  mLine: string;
  mCharacter: Integer;
  mRequest: TCompletionRequest;
  mSettings: TCompletionSettings;
begin
  Cursor(ATyped, mLine, mCharacter);
  mRequest := RequestOf(LookupOf(nil, nil, nil, 'unit Haupt;'#13#10'{$R *.dfm}'#13#10 + mLine + #13#10,
    function(const AFileName: string; out AText: string): Boolean
    begin
      AText := cForm;
      Result := SameText(ExtractFileExt(AFileName), '.dfm');
    end), TTextPosition.Create(2, mCharacter));
  try
    mSettings := mRequest.Settings;
    mSettings.FieldNameRoutines := FRoutines;
    mRequest.Settings := mSettings;
    Result := TCompletionForms.DataNameItems(mRequest, AItems);
  finally
    mRequest.Free;
  end;
end;

function TDataNameSitesTests.NamesOf(const AItems: TCompletionItems): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems.Items do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    Result := Result + mItem.Name;
  end;
end;

procedure TDataNameSitesTests.FindParamIsLikeParamByName;
var
  Call: TDataNameCall;
begin
  Assert.IsTrue(CallOf('  qryOrders.FindParam(''|'')', Call), 'FindParam');
  Assert.AreEqual(Ord(TDataNameKind.Param), Ord(Call.Kind), 'Parameter');
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.IsTrue(TDataNameSites.IsClassic(Call), 'wie ParamByName');
  Assert.IsTrue(CallOf('  qryOrders.Params.FindParam(''Or|'')', Call), 'Params.FindParam');
  Assert.AreEqual('qryOrders', Call.DataSet, 'ohne .Params');
  Assert.IsTrue(CallOf('  DM.qryOrders.FieldByName(''|'')', Call), 'wie bisher');
  Assert.AreEqual('DM', Call.Owner);
  Assert.AreEqual(Ord(TDataNameVia.DataSet), Ord(Call.Via), 'Datenmenge selbst');
end;

procedure TDataNameSitesTests.IndexSites;
var
  Call: TDataNameCall;
begin
  Assert.IsTrue(CallOf('  V := qryOrders.FieldValues[''CI|''];', Call), 'FieldValues');
  Assert.AreEqual(Ord(TDataNameKind.Field), Ord(Call.Kind));
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.AreEqual('FieldValues', Call.Method);
  Assert.IsFalse(TDataNameSites.IsClassic(Call), 'nur mit Datenmenge');
  Assert.IsTrue(CallOf('  V := DM.qryOrders[''|''];', Call), 'Kurzform');
  Assert.AreEqual('DM', Call.Owner);
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.AreEqual('', Call.Method, 'Kurzform ohne Methode');
  Assert.IsTrue(CallOf('  qryOrders.ParamValues[''|''] := 1;', Call), 'ParamValues');
  Assert.AreEqual(Ord(TDataNameKind.Param), Ord(Call.Kind));
  Assert.IsTrue(CallOf('  qryOrders.Params.ParamValues[''|''] := 1;', Call), 'Params.ParamValues');
  Assert.AreEqual('qryOrders', Call.DataSet);
  // Grenzen.
  Assert.IsFalse(CallOf('  V := qryOrders.Fields[''|''];', Call), 'Fields[] nimmt eine Zahl');
  Assert.IsFalse(CallOf('  V := GetData()[''|''];', Call), 'hinter einem Aufruf');
  Assert.IsFalse(CallOf('  V := [''|''];', Call), 'ohne Namen');
  Assert.IsFalse(CallOf('  V := FieldValues[''|''];', Call), 'FieldValues ohne Datenmenge');
  Assert.IsFalse(CallOf('  V := A.B.C[''|''];', Call), 'zu lange Kette');
end;

procedure TDataNameSitesTests.LocateAndLookupArguments;
var
  Call: TDataNameCall;
begin
  Assert.IsTrue(CallOf('  if qryOrders.Locate(''CI|'', V, []) then', Call), 'Locate');
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.AreEqual('Locate', Call.Method);
  Assert.IsTrue(Call.List, 'Liste');
  Assert.IsTrue(CallOf('  V := qryCustomers.Lookup(''ID'', 5, ''NA|'');', Call), 'Lookup, drittes Argument');
  Assert.AreEqual('qryCustomers', Call.DataSet);
  Assert.IsTrue(CallOf('  V := qryCustomers.Lookup(''I|D'', 5, ''NAME'');', Call), 'Lookup, erstes Argument');
  Assert.IsTrue(CallOf('  V := qryCustomers.Lookup(''ID'', VarArrayOf([5, ''x'']), ''|'');', Call),
    'Klammern und Strings davor');
  // Grenzen.
  Assert.IsFalse(CallOf('  V := qryCustomers.Lookup(''ID'', ''|'', ''NAME'');', Call), 'zweites Argument');
  Assert.IsFalse(CallOf('  qryOrders.Locate(''ID'', ''|'', []);', Call), 'Locate, zweites Argument');
  Assert.IsFalse(CallOf('  Locate(''|'', V, []);', Call), 'ohne Datenmenge');
  Assert.IsFalse(CallOf('  qryOrders.Locate(Prefix + ''|'', V, []);', Call), 'nicht das ganze Argument');
  Assert.IsFalse(CallOf('  qryOrders.Locate(Trim(''|''), V, []);', Call), 'innerster Aufruf ist Trim');
end;

procedure TDataNameSitesTests.PropertyAssignments;
const
  cNames: array[0..7] of string = ('DataField', 'IndexFieldNames', 'MasterFields', 'KeyFields', 'LookupKeyFields',
    'LookupResultField', 'KeyField', 'ListField');
  cVia: array[0..7] of TDataNameVia = (TDataNameVia.DataSource, TDataNameVia.DataSet, TDataNameVia.MasterSource,
    TDataNameVia.FieldOwner, TDataNameVia.LookupDataSet, TDataNameVia.LookupDataSet, TDataNameVia.ListSource,
    TDataNameVia.ListSource);
  cList: array[0..7] of Boolean = (False, True, True, True, True, False, False, True);
var
  Call: TDataNameCall;
  Index: Integer;
begin
  for Index := 0 to High(cNames) do
  begin
    Assert.IsTrue(CallOf('  Self.X.' + cNames[Index] + ' := ''|'';', Call), cNames[Index]);
    Assert.AreEqual('X', Call.DataSet, cNames[Index] + ': Objekt');
    Assert.AreEqual(Ord(cVia[Index]), Ord(Call.Via), cNames[Index] + ': Weg');
    Assert.IsTrue(cList[Index] = Call.List, cNames[Index] + ': Liste');
    Assert.AreEqual(Ord(TDataNameKind.Field), Ord(Call.Kind), cNames[Index] + ': Feldnamen');
  end;
  Assert.IsTrue(CallOf('  frmMain.edtName.DataField:=''|''', Call), 'mit Formular, ohne Leerraum');
  Assert.AreEqual('frmMain', Call.Owner);
  // Grenzen.
  Assert.IsFalse(CallOf('  DataField := ''|'';', Call), 'ohne Objekt (with)');
  Assert.IsFalse(CallOf('  edtName.Caption := ''|'';', Call), 'andere Eigenschaft');
  Assert.IsFalse(CallOf('  S := ''|'';', Call), 'Variable');
  Assert.IsFalse(CallOf('  edtName.DataField := Prefix + ''|'';', Call), 'nicht der ganze rechte Teil');
end;

procedure TDataNameSitesTests.ComponentSites;
var
  Call: TDataNameCall;
begin
  Assert.IsTrue(CallOf('  C := FindComponent(''|'');', Call), 'FindComponent');
  Assert.AreEqual(Ord(TDataNameKind.Component), Ord(Call.Kind));
  Assert.AreEqual(Ord(TDataNameVia.Components), Ord(Call.Via));
  Assert.AreEqual('', Call.Owner, 'eigenes Formular');
  Assert.IsTrue(CallOf('  C := Self.FindComponent(''|'');', Call), 'Self');
  Assert.AreEqual('', Call.Owner);
  Assert.IsTrue(CallOf('  C := frmMain.FindComponent(''btn|'');', Call), 'Formularvariable');
  Assert.AreEqual('frmMain', Call.Owner);
  Assert.IsFalse(CallOf('  C := A.B.FindComponent(''|'');', Call), 'längere Kette');
  Assert.IsFalse(CallOf('  C := FindComponent(Prefix + ''|'');', Call), 'nicht das ganze Argument');
  Assert.IsTrue(CallOf('  C := FindChildControl(''|'');', Call), 'FindChildControl');
  Assert.AreEqual(Ord(TDataNameVia.Children), Ord(Call.Via));
  Assert.AreEqual('', Call.DataSet, 'Formular');
  Assert.IsTrue(CallOf('  C := pnlTop.FindChildControl(''|'');', Call), 'an einem Steuerelement');
  Assert.AreEqual('pnlTop', Call.DataSet);
  Assert.IsFalse(CallOf('  C := FindComponentEx(''|'');', Call), 'andere Routine');
end;

procedure TDataNameSitesTests.ListItemAtTheCursor;
var
  Call: TDataNameCall;
  Line: string;
  Character: Integer;
begin
  Cursor('  qryOrders.Locate(''COUNTRY; CI|TY ;ID'', V, []);', Line, Character);
  Assert.IsTrue(TDataFieldNames.CallAt(Line, Character, nil, Call));
  Assert.AreEqual(Pos('CITY', Line) - 1, Call.ItemStart, 'Anfang ohne Leerraum');
  Assert.AreEqual(Pos('CITY', Line) + 3, Call.ItemEnd, 'Ende ohne Leerraum');
  Assert.AreEqual('CITY', Call.Item);
  Assert.AreEqual('COUNTRY|ID', string.Join('|', Call.Taken), 'schon genannt');
  Assert.AreEqual(Pos('''', Line), Call.ContentStart, 'Inhalt bleibt');
  // Direkt hinter ";": leeres Stück.
  Cursor('  qryOrders.IndexFieldNames := ''NAME:D;|'';', Line, Character);
  Assert.IsTrue(TDataFieldNames.CallAt(Line, Character, nil, Call));
  Assert.AreEqual(Character, Call.ItemStart, 'leeres Stück am Cursor');
  Assert.AreEqual(Character, Call.ItemEnd);
  Assert.AreEqual('NAME', string.Join('|', Call.Taken), 'ohne :D');
  // Ohne Liste: der ganze Inhalt, nichts genannt.
  Cursor('  edtName.DataField := ''A;|B'';', Line, Character);
  Assert.IsTrue(TDataFieldNames.CallAt(Line, Character, nil, Call));
  Assert.AreEqual(Call.ContentStart, Call.ItemStart);
  Assert.AreEqual(Call.ContentEnd, Call.ItemEnd);
  Assert.AreEqual(0, Integer(Length(Call.Taken)));
  // FieldByName wie bisher.
  Cursor('  qryOrders.FieldByName(''A;|B'')', Line, Character);
  Assert.IsTrue(TDataFieldNames.CallAt(Line, Character, Call));
  Assert.AreEqual(Call.ContentStart, Call.ItemStart, 'FieldByName: ganzer Inhalt');
  Assert.AreEqual('A;B', Call.Item);
end;

procedure TDataNameSitesTests.ConfiguredRoutinesAreRecognized;
var
  Call: TDataNameCall;
begin
  Assert.IsFalse(CallOf('  S := GetStr(qryOrders, ''|'');', Call), 'ohne Eintrag');
  AddRoutine('GetStr', 1, 0, '');
  AddRoutine('TDataSetHelper.Str', 0, TFieldNameRoutines.cObjectBeforeDot, 'field');
  AddRoutine('ParamFirst', 0, 1, '');
  AddRoutine('SetParam', 1, 0, 'param');
  Assert.IsTrue(CallOf('  S := GetStr(qryOrders, ''|'');', Call), 'Datenmenge im Argument davor');
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.AreEqual(Ord(TDataNameKind.Field), Ord(Call.Kind));
  Assert.IsTrue(CallOf('  S := Utils.GetStr(DM.qryOrders, ''|'');', Call), 'mit Qualifizierer');
  Assert.AreEqual('DM', Call.Owner);
  Assert.IsTrue(CallOf('  S := qryOrders.Str(''|'');', Call), 'Objekt vor dem Punkt');
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.IsTrue(CallOf('  ParamFirst(''|'', qryOrders);', Call), 'Datenmenge im Argument dahinter');
  Assert.AreEqual('qryOrders', Call.DataSet);
  Assert.IsTrue(CallOf('  SetParam(spCalc, ''|'', 5);', Call), 'Parameternamen');
  Assert.AreEqual(Ord(TDataNameKind.Param), Ord(Call.Kind));
  // Grenzen.
  Assert.IsFalse(CallOf('  S := GetStr(''|'', qryOrders);', Call), 'anderes Argument');
  Assert.IsFalse(CallOf('  S := Str(''|'');', Call), 'Methode ohne Objekt');
  Assert.IsFalse(CallOf('  S := GetStr(Data(1), ''|'');', Call), 'Ausdruck als Datenmenge');
  Assert.IsFalse(CallOf('  S := GetStr(qryOrders);''|''', Call), 'nicht im Aufruf');
end;

procedure TDataNameSitesTests.ReadFromSettings;
var
  Settings: TServerSettings;
  Issues: TArray<TConfigurationIssue>;
begin
  Assert.AreEqual(0, Integer(Length(TCompletionSettings.Default.FieldNameRoutines)), 'Vorgabe leer');
  Settings := TConfigurationParser.Parse('{ "completion": { "fieldNameRoutines": [' +
    '{ "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },' +
    '{ "name": "TDataSetHelper.Str", "nameIndex": 0 },' +
    '{ "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" },' +
    '{ "nameIndex": 0 },' +
    '{ "name": "OhneIndex" },' +
    '{ "name": "Gleich", "nameIndex": 1, "dataSetIndex": 1 },' +
    '{ "name": "Art", "nameIndex": 0, "kind": "table" },' +
    '{ "name": "Text", "nameIndex": "1" },' +
    '{ "name": "Bruch", "nameIndex": 1.5 },' +
    '{ "name": "1x", "nameIndex": 0 },' +
    '"GetInt"] } }', Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'ungültige Einträge ohne Meldung');
  Assert.AreEqual(3, Integer(Length(Settings.Completion.FieldNameRoutines)), 'drei gültige');
  Assert.AreEqual('GetStr', Settings.Completion.FieldNameRoutines[0].Name);
  Assert.AreEqual(1, Settings.Completion.FieldNameRoutines[0].NameIndex);
  Assert.AreEqual(0, Settings.Completion.FieldNameRoutines[0].DataSetIndex);
  Assert.IsFalse(Settings.Completion.FieldNameRoutines[0].Params);
  Assert.IsTrue(Settings.Completion.FieldNameRoutines[1].FromObject, 'ohne dataSetIndex: Objekt vor dem Punkt');
  Assert.AreEqual('Str', Settings.Completion.FieldNameRoutines[1].ShortName);
  Assert.IsTrue(Settings.Completion.FieldNameRoutines[2].Params, 'kind param');
  Settings := TConfigurationParser.Parse('{ "completion": { "fieldNameRoutines": 5 } }', Issues);
  Assert.AreEqual(0, Integer(Length(Issues)), 'keine Liste: ohne Meldung');
  Assert.AreEqual(0, Integer(Length(Settings.Completion.FieldNameRoutines)), 'keine Liste: leer');
end;

procedure TDataNameSitesTests.TryCreateChecksEachEntry;
var
  Routine: TFieldNameRoutine;
begin
  Assert.IsTrue(TFieldNameRoutines.TryCreate(' Unit1.TFoo.Get ', 0, TFieldNameRoutines.cObjectBeforeDot, '',
    Routine), 'Kette');
  Assert.AreEqual('Unit1.TFoo.Get', Routine.Name, 'ohne Leerraum');
  Assert.IsTrue(TFieldNameRoutines.TryCreate('Get', TFieldNameRoutines.cMaxIndex, 0, 'PARAM', Routine), 'Grenze');
  Assert.IsTrue(Routine.Params, 'Art ohne Groß-/Kleinschreibung');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get', TFieldNameRoutines.cMaxIndex + 1, 0, '', Routine), 'zu groß');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get', -1, 0, '', Routine), 'negativ');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get', 0, -2, '', Routine), 'dataSetIndex negativ');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get', 0, 0, '', Routine), 'gleiches Argument');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('', 0, 1, '', Routine), 'ohne Namen');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get.', 0, 1, '', Routine), 'Punkt am Ende');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get Str', 0, 1, '', Routine), 'Leerzeichen im Namen');
  Assert.IsFalse(TFieldNameRoutines.TryCreate('Get', 0, 1, 'component', Routine), 'unbekannte Art');
end;

procedure TDataNameSitesTests.IndexOffersFieldNames;
var
  Found: TCompletionItems;
begin
  Assert.IsTrue(ItemsOf('  V := qryOrders.FieldValues[''CI|''];', Found), 'FieldValues');
  Assert.AreEqual(cOrderFields, NamesOf(Found));
  Assert.AreEqual('qryOrders', Found.Items[0].DataSet);
  Assert.IsTrue(ItemsOf('  V := qryOrders[''|''];', Found), 'Kurzform');
  Assert.AreEqual(cOrderFields, NamesOf(Found));
  Assert.IsTrue(ItemsOf('  qryOrders.ParamValues[''|''] := 1;', Found), 'ParamValues');
  Assert.AreEqual('', NamesOf(Found), 'Anweisung ohne Platzhalter');
  // Unbekanntes Objekt: ein String wie jeder andere.
  Assert.IsFalse(ItemsOf('  V := Dict[''|''];', Found), 'keine Datenmenge');
end;

procedure TDataNameSitesTests.LocateAndLookupOfferTheRest;
var
  Found: TCompletionItems;
  Line: string;
  Character: Integer;
begin
  Assert.IsTrue(ItemsOf('  qryOrders.Locate(''COUNTRY; CI|'', V, []);', Found), 'Locate');
  Assert.AreEqual('CUSTOMER_NAME,ID,CUSTOMER_ID,CITY', NamesOf(Found), 'ohne COUNTRY');
  Cursor('  qryOrders.Locate(''COUNTRY; CI|'', V, []);', Line, Character);
  Assert.AreEqual(Pos(' CI', Line), Found.Items[0].TextEdit.Range.StartPos.Character, 'nur das Stück');
  Assert.AreEqual(Character, Found.Items[0].TextEdit.Range.EndPos.Character);
  Assert.IsTrue(ItemsOf('  V := qryCustomers.Lookup(''ID'', 5, ''NAME;|'');', Found), 'Lookup');
  Assert.AreEqual('ID,ZIP', NamesOf(Found), 'ohne NAME');
  Assert.IsTrue(ItemsOf('  V := qryCustomers.Lookup(''|'', 5, ''NAME'');', Found), 'Lookup, Schlüssel');
  Assert.AreEqual(cCustomerFields, NamesOf(Found), 'andere Argumente zählen nicht');
end;

procedure TDataNameSitesTests.PropertiesFollowTheChain;
var
  Found: TCompletionItems;
begin
  Assert.IsTrue(ItemsOf('  edtName.DataField := ''|'';', Found), 'DataField');
  Assert.AreEqual(cOrderFields, NamesOf(Found), 'über dsOrders');
  Assert.AreEqual('qryOrders', Found.Items[0].DataSet, 'Datenmenge am Ende der Kette');
  Assert.IsTrue(ItemsOf('  cbxCustomer.KeyField := ''|'';', Found), 'KeyField');
  Assert.AreEqual(cCustomerFields, NamesOf(Found), 'über ListSource');
  Assert.IsTrue(ItemsOf('  cbxCustomer.ListField := ''NAME;|'';', Found), 'ListField');
  Assert.AreEqual('ID,ZIP', NamesOf(Found));
  Assert.IsTrue(ItemsOf('  cbxCustomer.DataField := ''|'';', Found), 'DataField am Lookup-Steuerelement');
  Assert.AreEqual(cOrderFields, NamesOf(Found));
  Assert.IsTrue(ItemsOf('  qryOrders.MasterFields := ''|'';', Found), 'MasterFields');
  Assert.AreEqual(cCustomerFields, NamesOf(Found), 'über MasterSource');
  Assert.IsTrue(ItemsOf('  qryCustomers.IndexFieldNames := ''NAME:D;|'';', Found), 'IndexFieldNames');
  Assert.AreEqual('ID,ZIP', NamesOf(Found));
  Assert.IsTrue(ItemsOf('  qryOrdersCUSTOMER_NAME.KeyFields := ''|'';', Found), 'KeyFields');
  Assert.AreEqual(cOrderFields, NamesOf(Found), 'Datenmenge des Felds');
  Assert.IsTrue(ItemsOf('  qryOrdersCUSTOMER_NAME.LookupKeyFields := ''|'';', Found), 'LookupKeyFields');
  Assert.AreEqual(cCustomerFields, NamesOf(Found), 'LookupDataSet');
  Assert.IsTrue(ItemsOf('  Self.qryOrdersCUSTOMER_NAME.LookupResultField := ''|'';', Found), 'LookupResultField');
  Assert.AreEqual(cCustomerFields, NamesOf(Found));
  Assert.IsTrue(ItemsOf('  frmOrders.edtName.DataField := ''|'';', Found), 'Formular ist das eigene');
  Assert.AreEqual(cOrderFields, NamesOf(Found));
end;

procedure TDataNameSitesTests.UnresolvedChainGivesNothing;
var
  Found: TCompletionItems;
begin
  Assert.IsFalse(ItemsOf('  edtLoose.DataField := ''|'';', Found), 'ohne DataSource');
  Assert.IsFalse(ItemsOf('  edtArticle.DataField := ''|'';', Found), 'Datenmodul DM ohne Index');
  Assert.IsFalse(ItemsOf('  edtUnknown.DataField := ''|'';', Found), 'Objekt nicht im Formular');
  Assert.IsFalse(ItemsOf('  qryCustomers.MasterFields := ''|'';', Found), 'ohne MasterSource');
  Assert.IsFalse(ItemsOf('  qryOrders.KeyFields := ''|'';', Found), 'Datenmenge statt Feld');
end;

procedure TDataNameSitesTests.ComponentNamesFromTheForm;
var
  Found: TCompletionItems;
begin
  Assert.IsTrue(ItemsOf('  C := FindComponent(''|'');', Found), 'FindComponent');
  Assert.AreEqual('pnlTop,edtName,cbxCustomer,qryOrders,qryOrdersCUSTOMER_NAME,dsOrders,qryCustomers,dsCustomers,' +
    'spCalc,dsExtern,edtArticle,edtLoose', NamesOf(Found));
  Assert.AreEqual('TPanel', Found.Items[0].Detail, 'Typ');
  Assert.AreEqual('', Found.Items[0].DataSet, 'keine Datenmenge');
  Assert.IsTrue(ItemsOf('  C := frmOrders.FindComponent(''|'');', Found), 'über den Namen des Formulars');
  Assert.AreEqual(12, Integer(Length(Found.Items)));
  Assert.IsFalse(ItemsOf('  C := frmOther.FindComponent(''|'');', Found), 'unbekanntes Formular');
  Assert.IsTrue(ItemsOf('  C := FindChildControl(''|'');', Found), 'FindChildControl');
  Assert.AreEqual('pnlTop,cbxCustomer,edtArticle,edtLoose', NamesOf(Found), 'ohne nicht-visuelle');
  Assert.IsTrue(ItemsOf('  C := pnlTop.FindChildControl(''|'');', Found), 'am Panel');
  Assert.AreEqual('edtName', NamesOf(Found));
end;

procedure TDataNameSitesTests.StoredProcedureParams;
var
  Found: TCompletionItems;
begin
  Assert.IsTrue(ItemsOf('  spCalc.ParamByName(''|'').AsCurrency := 1;', Found), 'ParamByName');
  Assert.AreEqual('@RETURN_VALUE,AMOUNT', NamesOf(Found));
  Assert.AreEqual('Currency', Found.Items[1].Detail, 'Typ aus DataType');
  Assert.IsTrue(ItemsOf('  if spCalc.FindParam(''|'') <> nil then', Found), 'FindParam');
  Assert.AreEqual('@RETURN_VALUE,AMOUNT', NamesOf(Found));
end;

procedure TDataNameSitesTests.ConfiguredRoutinesOfferNames;
var
  Found: TCompletionItems;
begin
  Assert.IsFalse(ItemsOf('  S := GetStr(qryOrders, ''|'');', Found), 'ohne Eintrag');
  AddRoutine('GetStr', 1, 0, '');
  AddRoutine('TDataSetHelper.Str', 0, TFieldNameRoutines.cObjectBeforeDot, '');
  AddRoutine('SetParam', 1, 0, 'param');
  Assert.IsTrue(ItemsOf('  S := GetStr(qryOrders, ''|'');', Found), 'Argument');
  Assert.AreEqual(cOrderFields, NamesOf(Found));
  Assert.IsTrue(ItemsOf('  S := qryCustomers.Str(''|'');', Found), 'Objekt vor dem Punkt');
  Assert.AreEqual(cCustomerFields, NamesOf(Found));
  Assert.IsTrue(ItemsOf('  SetParam(spCalc, ''|'', 5);', Found), 'Parameter');
  Assert.AreEqual('@RETURN_VALUE,AMOUNT', NamesOf(Found));
  Assert.IsFalse(ItemsOf('  S := GetStr(qryUnknown, ''|'');', Found), 'unbekannte Datenmenge');
end;

initialization
  TDUnitX.RegisterTestFixture(TDataNameSitesTests);

end.
