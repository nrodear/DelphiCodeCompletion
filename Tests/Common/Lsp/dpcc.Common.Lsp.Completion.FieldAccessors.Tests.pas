unit dpcc.Common.Lsp.Completion.FieldAccessors.Tests;

// As…-Eigenschaft zur Feldart hinter FieldByName('Preis'). (TCompletionFieldAccessors, TDataFieldKind,
// TDataFieldNames.MemberCallAt): Tabelle der Feldarten, Feldart aus der Formulardatei, Erkennen der Stelle, Reihenfolge
// und Vorwahl in der Liste; dazu die Antwort des Servers an den Tippsituationen (Formular mit der Abfrage qryOrders,
// persistentes Feld ID: TIntegerField, Spalten NAME und TOTAL nur aus der SQL-Anweisung).

interface

uses
  System.Generics.Collections,
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture;

type
  [TestFixture]
  TCompletionFieldAccessorsTests = class
  private
    FServer: TSituationServer;
    FReply: TJSONObject;
    /// <summary>Antwort an ATyped im Rumpf von btnLoadClick; gehört dem Test.</summary>
    function AskBody(const ATyped: string; const ATrigger: string = ''): TJSONObject;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Feldklassen aus Data.DB: die vereinbarte As…-Eigenschaft zuerst.</summary>
    [Test]
    procedure FieldClassesMapToTheirAccessor;
    /// <summary>Parameter (TParam): nach DataType, mit den Eigenschaften von TParam (ftBCD → AsBCD).</summary>
    [Test]
    procedure ParamTypesMapToTParamAccessors;
    /// <summary>Unbekannte Klassen und Typen haben keine Feldart und keine Eigenschaften.</summary>
    [Test]
    procedure UnknownKindsOfferNoAccessor;
    /// <summary>Weitere Quellen (Schema-Dateien): TDataFieldKind.Create mit TFieldType-Namen.</summary>
    [Test]
    procedure CreateAcceptsFieldTypeNamesOnly;
    /// <summary>Persistentes Feld: Feldart aus der Klasse; Spalte nur aus der Anweisung: unbekannt. Name ohne
    /// Groß-/Kleinschreibung.</summary>
    [Test]
    procedure FormGivesTheKindOfPersistentFields;
    /// <summary>Params-Sammlung: Feldart aus DataType, auch wenn der Platzhalter zuerst kommt.</summary>
    [Test]
    procedure FormGivesTheKindOfParams;
    /// <summary>Hinter FieldByName('…'). bzw. FindField, Fields.FieldByName, ParamByName, auch mit getipptem Anfang.
    /// </summary>
    [Test]
    procedure MemberCallAtFindsTheCallResult;
    /// <summary>Variable, Konstante, zusammengesetzter Ausdruck, Kommentar, Cursor im Literal oder hinter einer
    /// weiteren Eigenschaft: keine solche Stelle.</summary>
    [Test]
    procedure MemberCallAtSkipsOtherPlaces;
    /// <summary>Hinter FindParam('…'). wie hinter ParamByName: Parametername, Feldart aus DataType, mit und ohne
    /// Datenmenge davor (im Rumpf von "with Q do").</summary>
    [Test]
    procedure FindParamGivesTheParamAccessor;
    /// <summary>Ohne erwarteten Typ: vorn, vorgewählt, Detail mit Feld und Klasse.</summary>
    [Test]
    procedure ApplyPutsTheAccessorFirst;
    /// <summary>Mit erwartetem Typ: dessen Gruppe bleibt vorn, die Eigenschaft direkt dahinter, nicht vorgewählt.
    /// </summary>
    [Test]
    procedure ApplyKeepsTheExpectedTypeFirst;
    /// <summary>Passt die Eigenschaft selbst zum erwarteten Typ: am Anfang der Gruppe.</summary>
    [Test]
    procedure ApplyPutsAFittingAccessorFirstInItsGroup;
    /// <summary>Fehlt die beste Eigenschaft (AsSingle), gilt der Ersatz (AsFloat); fehlt jede, bleibt die Liste.
    /// </summary>
    [Test]
    procedure ApplyUsesOnlyEntriesOfTheList;
    /// <summary>Server: FieldByName('ID'). wählt AsInteger vor (persistentes Feld TIntegerField).</summary>
    [Test]
    procedure ServerPreselectsTheAccessorOfAPersistentField;
    /// <summary>Server: Name in anderer Schreibweise, FindField und getippter Anfang.</summary>
    [Test]
    procedure ServerMatchesTheNameWithoutCase;
    /// <summary>Server: Zuweisung an string; AsString und die übrigen passenden zuerst, AsInteger direkt dahinter.
    /// </summary>
    [Test]
    procedure ServerKeepsTheExpectedTypeFirst;
    /// <summary>Server: Spalte nur aus der SQL-Anweisung und zusammengesetzter Name: alles wie ohne Feldart.</summary>
    [Test]
    procedure ServerLeavesUnknownKindsAlone;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.FieldAccessors;

const
  cFormText =
    'object frmOrders: TfrmOrders'#13#10 +
    '  object qryOrders: TSQLQuery'#13#10 +
    '    Params = <'#13#10 +
    '      item'#13#10 +
    '        DataType = ftBCD'#13#10 +
    '        Name = ''Limit'''#13#10 +
    '        ParamType = ptInput'#13#10 +
    '      end>'#13#10 +
    '    SQL.Strings = ('#13#10 +
    '      ''select PREIS, MENGE from POSTEN where PREIS > :Limit'')'#13#10 +
    '    object qryOrdersPREIS: TCurrencyField'#13#10 +
    '      FieldName = ''PREIS'''#13#10 +
    '    end'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

function Prop(const AName: string; AFits: Boolean = False): TCompletionItem;
begin
  Result := Default(TCompletionItem);
  Result.Name := AName;
  Result.Kind := cKindProperty;
  Result.Detail := 'property';
  Result.Fits := AFits;
  if AFits then
  begin
    Result.Expected := 'Integer';
  end;
end;

function NamesOf(const AItems: TArray<TCompletionItem>): string;
var
  mItem: TCompletionItem;
begin
  Result := '';
  for mItem in AItems do
  begin
    if Result <> '' then
    begin
      Result := Result + ',';
    end;
    Result := Result + mItem.Name;
  end;
end;

function PreselectedCount(const AItems: TArray<TCompletionItem>): Integer;
var
  mItem: TCompletionItem;
begin
  Result := 0;
  for mItem in AItems do
  begin
    if mItem.Preselect then
    begin
      Inc(Result);
    end;
  end;
end;

function FirstAccessor(const AKind: TDataFieldKind; ANameKind: TDataNameKind): string;
var
  mAccessors: TArray<string>;
begin
  mAccessors := AKind.Accessors(ANameKind);
  Result := '';
  if Length(mAccessors) > 0 then
  begin
    Result := mAccessors[0];
  end;
end;

/// <summary>Eintrag AIndex der Antwort; nil ohne.</summary>
function ItemAt(AReply: TJSONObject; AIndex: Integer): TJSONObject;
begin
  Result := nil;
  if (AIndex >= 0) and (AIndex < ReplyCount(AReply)) then
  begin
    Result := ReplyItems(AReply).Items[AIndex] as TJSONObject;
  end;
end;

function IsPreselected(AItem: TJSONObject): Boolean;
begin
  Result := (AItem <> nil) and (AItem.GetValue('preselect') is TJSONTrue);
end;

function FieldKindOf(AItem: TJSONObject): string;
begin
  Result := '';
  if AItem <> nil then
  begin
    Result := AItem.GetValue<string>('data.fieldKind', '');
  end;
end;

/// <summary>So viele Einträge der Antwort tragen preselect bzw. data.fieldKind.</summary>
function MarkedCount(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  Result := 0;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if IsPreselected(ItemAt(AReply, mIndex)) or (FieldKindOf(ItemAt(AReply, mIndex)) <> '') then
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Stelle des letzten Eintrags mit data.fits; -1 ohne.</summary>
function LastFitting(AReply: TJSONObject): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to ReplyCount(AReply) - 1 do
  begin
    if ItemAt(AReply, mIndex).GetValue<Boolean>('data.fits', False) then
    begin
      Result := mIndex;
    end;
  end;
end;

{ TCompletionFieldAccessorsTests }

procedure TCompletionFieldAccessorsTests.Setup;
begin
  FReply := nil;
  FServer := TSituationServer.Create;
end;

procedure TCompletionFieldAccessorsTests.TearDown;
begin
  FreeAndNil(FReply);
  FreeAndNil(FServer);
end;

function TCompletionFieldAccessorsTests.AskBody(const ATyped, ATrigger: string): TJSONObject;
begin
  FreeAndNil(FReply);
  FReply := FServer.Complete(cOrderFormFile, TSituationServer.InBody(ATyped), ATrigger);
  Result := FReply;
end;

procedure TCompletionFieldAccessorsTests.FieldClassesMapToTheirAccessor;
const
  cPairs: array[0..26, 0..1] of string = (
    ('TStringField', 'AsString'), ('TWideStringField', 'AsString'), ('TMemoField', 'AsString'),
    ('TWideMemoField', 'AsString'), ('TIntegerField', 'AsInteger'), ('TSmallintField', 'AsInteger'),
    ('TWordField', 'AsInteger'), ('TShortintField', 'AsInteger'), ('TByteField', 'AsInteger'),
    ('TAutoIncField', 'AsInteger'), ('TLargeintField', 'AsLargeInt'), ('TLongWordField', 'AsLongWord'),
    ('TFloatField', 'AsFloat'), ('TSingleField', 'AsSingle'), ('TExtendedField', 'AsExtended'),
    ('TCurrencyField', 'AsCurrency'), ('TBCDField', 'AsCurrency'), ('TFMTBCDField', 'AsBCD'),
    ('TDateField', 'AsDateTime'), ('TTimeField', 'AsDateTime'), ('TDateTimeField', 'AsDateTime'),
    ('TSQLTimeStampField', 'AsSQLTimeStamp'), ('TBooleanField', 'AsBoolean'), ('TBlobField', 'AsBytes'),
    ('TGraphicField', 'AsBytes'), ('TGuidField', 'AsGuid'), ('TVariantField', 'AsVariant'));
var
  mIndex: Integer;
  mKind: TDataFieldKind;
begin
  for mIndex := Low(cPairs) to High(cPairs) do
  begin
    mKind := TDataFieldKind.FromFieldClass(cPairs[mIndex, 0]);
    Assert.IsTrue(mKind.Known, cPairs[mIndex, 0]);
    Assert.AreEqual(cPairs[mIndex, 1], FirstAccessor(mKind, TDataNameKind.Field), cPairs[mIndex, 0]);
    Assert.AreEqual(cPairs[mIndex, 0], mKind.Origin, 'Herkunft');
  end;
  Assert.AreEqual('AsBytes', FirstAccessor(TDataFieldKind.FromFieldClass('TBytesField'), TDataNameKind.Field));
  Assert.AreEqual('AsBytes', FirstAccessor(TDataFieldKind.FromFieldClass('TVarBytesField'), TDataNameKind.Field));
  // Klassenname ohne Rücksicht auf die Schreibweise.
  Assert.AreEqual('AsCurrency', FirstAccessor(TDataFieldKind.FromFieldClass('tcurrencyfield'), TDataNameKind.Field));
end;

procedure TCompletionFieldAccessorsTests.ParamTypesMapToTParamAccessors;
var
  mKind: TDataFieldKind;
begin
  mKind := TDataFieldKind.FromParamType('ftInteger');
  Assert.AreEqual('AsInteger', FirstAccessor(mKind, TDataNameKind.Param));
  Assert.AreEqual('ftInteger', mKind.Origin);
  Assert.AreEqual('AsCurrency', FirstAccessor(TDataFieldKind.FromParamType('ftCurrency'), TDataNameKind.Param));
  Assert.AreEqual('AsBCD', FirstAccessor(TDataFieldKind.FromParamType('ftBCD'), TDataNameKind.Param));
  Assert.AreEqual('AsDate', FirstAccessor(TDataFieldKind.FromParamType('ftDate'), TDataNameKind.Param));
  Assert.AreEqual('AsString', FirstAccessor(TDataFieldKind.FromParamType('ftString'), TDataNameKind.Param));
  // Dieselbe Feldart als Feld: TBCDField liest AsCurrency.
  Assert.AreEqual('AsCurrency', FirstAccessor(TDataFieldKind.FromParamType('ftBCD'), TDataNameKind.Field));
end;

procedure TCompletionFieldAccessorsTests.UnknownKindsOfferNoAccessor;
var
  mKind: TDataFieldKind;
begin
  Assert.IsFalse(TDataFieldKind.FromFieldClass('TMyField').Known, 'eigene Klasse');
  Assert.IsFalse(TDataFieldKind.FromFieldClass('TAggregateField').Known, 'ohne As…-Eigenschaft');
  Assert.IsFalse(TDataFieldKind.FromFieldClass('').Known, 'leer');
  Assert.IsFalse(TDataFieldKind.FromParamType('ftUnknown').Known, 'ftUnknown');
  Assert.IsFalse(TDataFieldKind.FromParamType('').Known, 'ohne DataType');
  mKind := Default(TDataFieldKind);
  Assert.AreEqual(0, Integer(Length(mKind.Accessors(TDataNameKind.Field))));
end;

procedure TCompletionFieldAccessorsTests.CreateAcceptsFieldTypeNamesOnly;
var
  mKind: TDataFieldKind;
begin
  mKind := TDataFieldKind.Create('FTINTEGER', 'INTEGER');
  Assert.IsTrue(mKind.Known);
  Assert.AreEqual('ftInteger', mKind.FieldType, 'Schreibweise der Tabelle');
  Assert.AreEqual('INTEGER', mKind.Origin);
  Assert.IsFalse(TDataFieldKind.Create('VARCHAR', 'VARCHAR(20)').Known, 'kein TFieldType');
end;

procedure TCompletionFieldAccessorsTests.FormGivesTheKindOfPersistentFields;
var
  mNames: TArray<TDataName>;
  mSql: string;
  mFound: Boolean;
  mKind: TDataFieldKind;
begin
  mNames := TDataFieldNames.FromForm(cFormText, 'qryOrders', TDataNameKind.Field, mSql, mFound);
  Assert.IsTrue(mFound);
  Assert.IsTrue(TDataFieldNames.FieldKindOf(mNames, 'preis', mKind), 'persistentes Feld, andere Schreibweise');
  Assert.AreEqual('ftCurrency', mKind.FieldType);
  Assert.AreEqual('TCurrencyField', mKind.Origin);
  // Typname wie bisher.
  Assert.AreEqual('Currency', mNames[0].TypeName);
  Assert.IsFalse(TDataFieldNames.FieldKindOf(mNames, 'MENGE', mKind), 'Spalte nur aus der Anweisung');
  Assert.IsFalse(mKind.Known);
  Assert.IsFalse(TDataFieldNames.FieldKindOf(mNames, 'FEHLT', mKind), 'unbekannter Name');
end;

procedure TCompletionFieldAccessorsTests.FormGivesTheKindOfParams;
var
  mNames: TArray<TDataName>;
  mSql: string;
  mFound: Boolean;
  mKind: TDataFieldKind;
begin
  mNames := TDataFieldNames.FromForm(cFormText, 'qryOrders', TDataNameKind.Param, mSql, mFound);
  Assert.IsTrue(mFound);
  Assert.AreEqual(1, Integer(Length(mNames)), 'Platzhalter und Eintrag der Sammlung sind ein Name');
  Assert.IsTrue(TDataFieldNames.FieldKindOf(mNames, 'LIMIT', mKind));
  Assert.AreEqual('ftBCD', mKind.Origin);
  Assert.AreEqual('AsBCD', FirstAccessor(mKind, TDataNameKind.Param));
end;

procedure TCompletionFieldAccessorsTests.MemberCallAtFindsTheCallResult;

  function CallOf(const ALine: string): TDataNameCall;
  begin
    Assert.IsTrue(TDataFieldNames.MemberCallAt(ALine, Length(ALine), Result), ALine);
  end;

var
  mCall: TDataNameCall;
  mLine: string;
begin
  mCall := CallOf('  qryOrders.FieldByName(''Preis'').');
  Assert.AreEqual('qryOrders', mCall.DataSet);
  Assert.AreEqual('', mCall.Owner);
  Assert.AreEqual('Preis', mCall.Content);
  Assert.AreEqual('FieldByName', mCall.Method);
  Assert.IsTrue(mCall.Kind = TDataNameKind.Field);
  Assert.AreEqual(25, mCall.ContentStart, 'hinter dem öffnenden Anführungszeichen');
  Assert.AreEqual(30, mCall.ContentEnd, 'vor dem schließenden');
  mCall := CallOf('  X := qryOrders.FindField(''Preis'').AsCur');
  Assert.AreEqual('Preis', mCall.Content);
  Assert.AreEqual('FindField', mCall.Method);
  mCall := CallOf('  DM.qryOrders.Fields.FieldByName( ''Preis'' ) . ');
  Assert.AreEqual('DM', mCall.Owner);
  Assert.AreEqual('qryOrders', mCall.DataSet);
  mCall := CallOf('  Self.qryOrders.Params.ParamByName(''Limit'').');
  Assert.AreEqual('qryOrders', mCall.DataSet);
  Assert.IsTrue(mCall.Kind = TDataNameKind.Param);
  mCall := CallOf('  qryOrders.FieldByName(''O''''Brien'').');
  Assert.AreEqual('O''Brien', mCall.Content, 'verdoppeltes Anführungszeichen');
  // Cursor mitten im getippten Namen: nur der Teil davor zählt.
  mLine := '  qryOrders.FieldByName(''Preis'').AsCurrency := 1;';
  Assert.IsTrue(TDataFieldNames.MemberCallAt(mLine, Length('  qryOrders.FieldByName(''Preis'').AsC'), mCall));
end;

procedure TCompletionFieldAccessorsTests.FindParamGivesTheParamAccessor;
const
  cWithLine = '  with qryOrders do X := FindParam(''Limit'').As';
var
  mCall: TDataNameCall;
  mLine, mText, mSql: string;
  mNames: TArray<TDataName>;
  mFound: Boolean;
  mKind: TDataFieldKind;
begin
  mLine := '  X := qryOrders.FindParam(''Limit'').As';
  Assert.IsTrue(TDataFieldNames.MemberCallAt(mLine, Length(mLine), mCall), mLine);
  Assert.AreEqual('qryOrders', mCall.DataSet);
  Assert.AreEqual('FindParam', mCall.Method);
  Assert.AreEqual('Limit', mCall.Content);
  Assert.IsTrue(mCall.Kind = TDataNameKind.Param);
  mNames := TDataFieldNames.FromForm(cFormText, mCall.DataSet, mCall.Kind, mSql, mFound);
  Assert.IsTrue(TDataFieldNames.FieldKindOf(mNames, mCall.Content, mKind));
  Assert.AreEqual('AsBCD', FirstAccessor(mKind, mCall.Kind));
  // Ohne Datenmenge davor im Rumpf von "with qryOrders do".
  mText := 'unit uOrders;'#13#10'interface'#13#10'implementation'#13#10'procedure TfrmOrders.Lade;'#13#10'begin'#13#10 + cWithLine +
    #13#10'end;'#13#10'end.'#13#10;
  Assert.IsTrue(TDataFieldNames.WithMemberCallAt(cWithLine, Length(cWithLine), mText, 5, mCall), cWithLine);
  Assert.AreEqual('qryOrders', mCall.DataSet);
  Assert.AreEqual('FindParam', mCall.Method);
  Assert.IsTrue(mCall.Kind = TDataNameKind.Param);
  mNames := TDataFieldNames.FromForm(cFormText, mCall.DataSet, mCall.Kind, mSql, mFound);
  Assert.IsTrue(TDataFieldNames.FieldKindOf(mNames, mCall.Content, mKind));
  Assert.AreEqual('AsBCD', FirstAccessor(mKind, mCall.Kind));
end;

procedure TCompletionFieldAccessorsTests.MemberCallAtSkipsOtherPlaces;

  procedure IsNot(const ALine: string; ACharacter: Integer = -1);
  var
    mCall: TDataNameCall;
  begin
    if ACharacter < 0 then
    begin
      ACharacter := Length(ALine);
    end;
    Assert.IsFalse(TDataFieldNames.MemberCallAt(ALine, ACharacter, mCall), ALine);
    Assert.AreEqual('', mCall.Content, ALine);
  end;

begin
  IsNot('  qryOrders.FieldByName(cPreis).');
  IsNot('  qryOrders.FieldByName(Name).');
  IsNot('  qryOrders.FieldByName(''Pre'' + ''is'').');
  IsNot('  qryOrders.FieldByName('''').');
  IsNot('  // qryOrders.FieldByName(''Preis'').');
  IsNot('  { qryOrders.FieldByName(''Preis''). }', Length('  { qryOrders.FieldByName(''Preis'').'));
  IsNot('  S := ''x.FieldByName(''''Preis'''').');
  IsNot('  qryOrders.FieldByName(''Preis'').AsString := ');
  IsNot('  qryOrders.FieldByName(''Preis'').FieldName.');
  IsNot('  FieldByName(''Preis'').');
  IsNot('  qryOrders.FieldByName(''Pre', Length('  qryOrders.FieldByName(''Pre'));
end;

procedure TCompletionFieldAccessorsTests.ApplyPutsTheAccessorFirst;
var
  mItems: TArray<TCompletionItem>;
begin
  mItems := TCompletionFieldAccessors.Apply([Prop('AsBoolean'), Prop('AsCurrency'), Prop('AsFloat'), Prop('Value')],
    TDataNameKind.Field, 'Preis', TDataFieldKind.FromFieldClass('TCurrencyField'));
  Assert.AreEqual('AsCurrency,AsBoolean,AsFloat,Value', NamesOf(mItems));
  Assert.IsTrue(mItems[0].Preselect);
  Assert.AreEqual(1, PreselectedCount(mItems));
  Assert.AreEqual('Feld Preis: TCurrencyField', mItems[0].Detail);
  Assert.AreEqual('TCurrencyField', mItems[0].FieldKind);
  Assert.AreEqual('property', mItems[1].Detail, 'die übrigen unverändert');
  mItems := TCompletionFieldAccessors.Apply([Prop('AsBCD'), Prop('AsInteger')], TDataNameKind.Param, 'Limit',
    TDataFieldKind.FromParamType('ftInteger'));
  Assert.AreEqual('AsInteger,AsBCD', NamesOf(mItems));
  Assert.AreEqual('Parameter Limit: ftInteger', mItems[0].Detail);
end;

procedure TCompletionFieldAccessorsTests.ApplyKeepsTheExpectedTypeFirst;
var
  mItems, mConverted: TArray<TCompletionItem>;
begin
  // I := DS.FieldByName('Preis').: AsInteger und FieldNo passen zu Integer, AsCurrency direkt dahinter.
  mItems := TCompletionFieldAccessors.Apply([Prop('AsInteger', True), Prop('FieldNo', True), Prop('AsBoolean'),
    Prop('AsCurrency'), Prop('AsFloat')], TDataNameKind.Field, 'Preis',
    TDataFieldKind.FromFieldClass('TCurrencyField'));
  Assert.AreEqual('AsInteger,FieldNo,AsCurrency,AsBoolean,AsFloat', NamesOf(mItems));
  Assert.AreEqual(0, PreselectedCount(mItems), 'nicht vorgewählt');
  Assert.AreEqual('Feld Preis: TCurrencyField', mItems[2].Detail);
  Assert.IsFalse(mItems[2].Fits);
  // Ihre Umwandlung (#490) steht direkt vor ihr und zieht mit.
  mConverted := [Prop('AsInteger', True), Prop('AsBoolean'), Prop('Round(AsCurrency)'), Prop('AsCurrency')];
  mConverted[2].Conversion := 'Integer';
  mConverted[2].ConvertFrom := 'AsCurrency';
  mItems := TCompletionFieldAccessors.Apply(mConverted, TDataNameKind.Field, 'Preis',
    TDataFieldKind.FromFieldClass('TCurrencyField'));
  Assert.AreEqual('AsInteger,Round(AsCurrency),AsCurrency,AsBoolean', NamesOf(mItems));
  Assert.AreEqual('', mItems[1].FieldKind, 'die Umwandlung trägt keine Marke');
end;

procedure TCompletionFieldAccessorsTests.ApplyPutsAFittingAccessorFirstInItsGroup;
var
  mItems: TArray<TCompletionItem>;
begin
  mItems := TCompletionFieldAccessors.Apply([Prop('FieldNo', True), Prop('Size', True), Prop('AsInteger', True),
    Prop('AsBoolean')], TDataNameKind.Field, 'Menge', TDataFieldKind.FromFieldClass('TIntegerField'));
  Assert.AreEqual('AsInteger,FieldNo,Size,AsBoolean', NamesOf(mItems));
  Assert.AreEqual(0, PreselectedCount(mItems));
end;

procedure TCompletionFieldAccessorsTests.ApplyUsesOnlyEntriesOfTheList;
var
  mItems, mConverted: TArray<TCompletionItem>;
begin
  mItems := TCompletionFieldAccessors.Apply([Prop('AsBoolean'), Prop('AsFloat')], TDataNameKind.Field, 'Anteil',
    TDataFieldKind.FromFieldClass('TSingleField'));
  Assert.AreEqual('AsFloat,AsBoolean', NamesOf(mItems), 'Ersatz AsFloat');
  mItems := TCompletionFieldAccessors.Apply([Prop('AsBoolean'), Prop('AsFloat')], TDataNameKind.Field, 'Preis',
    TDataFieldKind.FromFieldClass('TCurrencyField'));
  Assert.AreEqual('AsBoolean,AsFloat', NamesOf(mItems), 'ohne AsCurrency unverändert');
  Assert.AreEqual(0, PreselectedCount(mItems));
  mItems := TCompletionFieldAccessors.Apply([Prop('AsBoolean'), Prop('AsCurrency')], TDataNameKind.Field, 'Preis',
    Default(TDataFieldKind));
  Assert.AreEqual('AsBoolean,AsCurrency', NamesOf(mItems), 'unbekannte Feldart');
  Assert.AreEqual(0, PreselectedCount(mItems));
  // Eine Umwandlung (AsCurrency.ToString) ist nicht die Eigenschaft selbst.
  mConverted := [Prop('AsBoolean'), Prop('AsCurrency'), Prop('AsCurrency')];
  mConverted[1].Conversion := 'string';
  mItems := TCompletionFieldAccessors.Apply(mConverted, TDataNameKind.Field, 'Preis',
    TDataFieldKind.FromFieldClass('TCurrencyField'));
  Assert.AreEqual('', mItems[0].Conversion);
  Assert.AreEqual('string', mItems[2].Conversion);
end;

procedure TCompletionFieldAccessorsTests.ServerPreselectsTheAccessorOfAPersistentField;
const
  cTyped = '  qryOrders.FieldByName(''ID'').';
var
  mReply: TJSONObject;
  mFirst: TJSONObject;
begin
  mReply := AskBody(cTyped, '.');
  mFirst := ItemAt(mReply, 0);
  Assert.AreEqual('AsInteger', ReplyLabel(mReply, 0), ReplyHead(mReply, 8));
  Assert.IsTrue(IsPreselected(mFirst), 'vorgewählt');
  Assert.AreEqual('Feld ID: TIntegerField', mFirst.GetValue<string>('detail', ''));
  Assert.AreEqual('TIntegerField', FieldKindOf(mFirst));
  Assert.AreEqual(1, MarkedCount(mReply), 'nur dieser Eintrag');
end;

procedure TCompletionFieldAccessorsTests.ServerMatchesTheNameWithoutCase;
var
  mReply: TJSONObject;
begin
  mReply := AskBody('  qryOrders.FieldByName(''id'').', '.');
  Assert.AreEqual('AsInteger', ReplyLabel(mReply, 0), ReplyHead(mReply, 8));
  Assert.IsTrue(IsPreselected(ItemAt(mReply, 0)));
  mReply := AskBody('  qryOrders.FindField(''Id'').As');
  Assert.AreEqual('AsInteger', ReplyLabel(mReply, 0), ReplyHead(mReply, 8));
  Assert.IsTrue(IsPreselected(ItemAt(mReply, 0)));
end;

procedure TCompletionFieldAccessorsTests.ServerKeepsTheExpectedTypeFirst;
const
  cString = '  edtName.Text := qryOrders.FieldByName(''ID'').';
  cInteger = '  Count := qryOrders.FieldByName(''ID'').';
var
  mReply: TJSONObject;
  mLast, mBehind: Integer;
begin
  mReply := AskBody(cString, '.');
  mLast := LastFitting(mReply);
  Assert.IsTrue(mLast >= 0, 'passende Einträge; ' + ReplyHead(mReply, 8));
  Assert.IsTrue(ReplyIndexOf(mReply, 'AsString') <= mLast, 'AsString passt und steht vorn');
  // Direkt dahinter; eine Umwandlung von AsInteger in string (#490) steht unmittelbar davor.
  mBehind := mLast + 1;
  if ItemAt(mReply, mBehind).GetValue<string>('data.convertFrom', '') = 'AsInteger' then
  begin
    Inc(mBehind);
  end;
  Assert.AreEqual(mBehind, ReplyIndexOf(mReply, 'AsInteger'), 'direkt dahinter; ' + ReplyHead(mReply, 8));
  Assert.AreEqual('TIntegerField', FieldKindOf(ReplyItem(mReply, 'AsInteger')));
  Assert.IsFalse(IsPreselected(ReplyItem(mReply, 'AsInteger')), 'nicht vorgewählt');
  // Passt die Eigenschaft selbst: am Anfang der passenden.
  mReply := AskBody(cInteger, '.');
  Assert.AreEqual('AsInteger', ReplyLabel(mReply, 0), ReplyHead(mReply, 8));
  Assert.IsTrue(ItemAt(mReply, 0).GetValue<Boolean>('data.fits', False));
end;

procedure TCompletionFieldAccessorsTests.ServerLeavesUnknownKindsAlone;
var
  mReply: TJSONObject;
begin
  mReply := AskBody('  qryOrders.FieldByName(''NAME'').', '.');
  Assert.IsTrue(ReplyIndexOf(mReply, 'AsInteger') >= 0, ReplyHead(mReply, 8));
  Assert.AreEqual(0, MarkedCount(mReply), 'Spalte nur aus der Anweisung');
  Assert.AreEqual('', FieldKindOf(ReplyItem(mReply, 'AsString')));
  mReply := AskBody('  qryOrders.FieldByName(''I'' + ''D'').', '.');
  Assert.AreEqual(0, MarkedCount(mReply), 'zusammengesetzter Name');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionFieldAccessorsTests);

end.
