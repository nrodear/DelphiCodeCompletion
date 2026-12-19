unit dpcc.Common.Lsp.DeclaringUnits.Tests;

// Wissensdienst, Stufe 1 (Server): Anfrage dpcc/declaringUnits über den Dispatcher. Rangfolge E5 (Herkunft Projekt,
// Suchpfad, Bibliothek, IDE; dann Scope im Projekt; dann Art), Kurzform über die Unit-Namespaces, mehrere Kandidaten,
// unbekannter Name, eigene Unit und Werte von Aufzählungen unter {$SCOPEDENUMS ON} fallen weg, leerer und ladender
// Index, fehlende Felder.

interface

uses
  DUnitX.TestFramework,
  System.JSON,
  dpcc.Common.Index.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.DeclaringUnits;

type
  [TestFixture]
  TLspDeclaringUnitsTests = class
  private
    FIndex: ISymbolIndex;
    FCompletion: TLspCompletion;
    FDeclaring: TLspDeclaringUnits;
    FDispatcher: TJsonRpcDispatcher;
    FId: Integer;
    /// <summary>Antwort des Dispatchers auf AMethod mit AParams (ganzes Objekt); gehört dem Aufrufer.</summary>
    function Request(const AMethod, AParams: string): TJSONObject;
    /// <summary>Ergebnis von dpcc/declaringUnits für AName aus Haupt.pas; gehört dem Aufrufer.</summary>
    function Ask(const AName: string): TJSONObject;
    /// <summary>Units der Antwort als "Unit:Herkunft:Art" mit Komma getrennt.</summary>
    function UnitsOf(const AName: string): string;
    procedure AddUnit(const AText, AFileName: string; ALibrary: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Projekt vor Suchpfad vor Bibliothek vor IDE-Package, unabhängig vom Namen.</summary>
    [Test]
    procedure OriginOrder;
    /// <summary>Scope in den Unit-Namespaces des Projekts vor fremdem Scope (Vcl vor FMX).</summary>
    [Test]
    procedure ProjectScopeFirst;
    /// <summary>Typ vor Routine vor Konstante bei gleicher Herkunft.</summary>
    [Test]
    procedure TypeBeforeRoutineBeforeConstant;
    /// <summary>Kurzform: shortForm und shortName nur mit passendem Namespace.</summary>
    [Test]
    procedure ShortForm;
    /// <summary>Ohne Treffer: leere Liste, aber available.</summary>
    [Test]
    procedure UnknownName;
    /// <summary>Groß/Klein egal, führendes &amp; fällt weg.</summary>
    [Test]
    procedure CaseAndAmpersand;
    [Test]
    procedure OwnUnitLeftOut;
    [Test]
    procedure ScopedEnumValueLeftOut;
    /// <summary>Leerer Index: available false; ladender Index: indexing true, ohne zu warten.</summary>
    [Test]
    procedure NotReady;
    [Test]
    procedure MissingFieldsGiveError;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Lsp.IdeTypes;

const
  CRLF = #13#10;
  cHauptFile = 'C:\P\Haupt.pas';
  cEigenFile = 'C:\P\Eigen.pas';
  cTeileFile = 'C:\Teile\Teile.pas';

function UnitText(const AName, ADeclarations: string): string;
begin
  Result := 'unit ' + AName + ';' + CRLF + 'interface' + CRLF + ADeclarations + CRLF + 'implementation' + CRLF + 'end.';
end;

{ TLspDeclaringUnitsTests }

procedure TLspDeclaringUnitsTests.Setup;
begin
  FIndex := TSymbolIndex.Create;
  FCompletion := TLspCompletion.Create(TDocumentStore.Create as IDocumentStore, FIndex);
  FDeclaring := TLspDeclaringUnits.Create(FIndex, FCompletion);
  FDeclaring.ProjectFor :=
    function(const AFileName: string; out AProject: TProjectInfo): Boolean
    var
      mUnit: TProjectUnit;
    begin
      AProject := Default(TProjectInfo);
      AProject.FileName := 'C:\P\Projekt.dproj';
      AProject.SearchPaths := ['C:\Teile\'];
      AProject.Namespaces := ['System', 'Vcl'];
      mUnit.Name := 'Eigen';
      mUnit.FileName := cEigenFile;
      AProject.Units := [mUnit];
      Result := True;
    end;
  FId := 0;
  FDispatcher := TJsonRpcDispatcher.Create;
  FDeclaring.Attach(FDispatcher);
end;

procedure TLspDeclaringUnitsTests.TearDown;
begin
  FDispatcher.Free;
  FDeclaring.Free;
  FCompletion.Free;
  FIndex := nil;
end;

procedure TLspDeclaringUnitsTests.AddUnit(const AText, AFileName: string; ALibrary: Boolean);
var
  mUnit: TUnitIndex;
begin
  mUnit := TIndexExtractor.ExtractText(AText, AFileName, nil);
  mUnit.Library_ := ALibrary;
  FIndex.AddUnit(mUnit);
end;

function TLspDeclaringUnitsTests.Request(const AMethod, AParams: string): TJSONObject;
var
  mRequest: TJSONObject;
begin
  Inc(FId);
  mRequest := TJSONObject.ParseJSONValue('{"jsonrpc":"2.0","id":' + IntToStr(FId) + ',"method":"' + AMethod +
    '","params":' + AParams + '}') as TJSONObject;
  try
    Result := FDispatcher.DispatchMessage(mRequest);
  finally
    mRequest.Free;
  end;
  Assert.IsNotNull(Result);
end;

function TLspDeclaringUnitsTests.Ask(const AName: string): TJSONObject;
var
  mResponse: TJSONObject;
begin
  mResponse := Request(TLspDeclaringUnits.cMethod, '{"textDocument":{"uri":"' +
    TDocumentUris.FromPath(cHauptFile).Replace('\', '\\') + '"},"name":"' + AName + '"}');
  try
    Assert.IsTrue(mResponse.GetValue('result') is TJSONObject, mResponse.ToJSON);
    Result := mResponse.GetValue('result').Clone as TJSONObject;
  finally
    mResponse.Free;
  end;
end;

function TLspDeclaringUnitsTests.UnitsOf(const AName: string): string;
var
  mAnswer: TJSONObject;
  mItem: TJSONValue;
begin
  Result := '';
  mAnswer := Ask(AName);
  try
    for mItem in mAnswer.GetValue<TJSONArray>('units') do
    begin
      if Result <> '' then
      begin
        Result := Result + ',';
      end;
      Result := Result + mItem.GetValue<string>('unit') + ':' + mItem.GetValue<string>('origin') + ':' +
        mItem.GetValue<string>('kind');
    end;
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclaringUnitsTests.OriginOrder;
var
  mIde: TIdeTypeEntry;
begin
  // Namen absichtlich gegen das Alphabet: Zzz (Projekt) vor Yyy (Suchpfad) vor Bibliothek vor IDE.
  AddUnit(UnitText('Aaa.Werte', 'type' + CRLF + '  TWert = class' + CRLF + '  end;'), 'C:\RTL\Aaa.Werte.pas', True);
  AddUnit(UnitText('Teile', 'type' + CRLF + '  TWert = record' + CRLF + '  end;'), cTeileFile, False);
  AddUnit(UnitText('Zzz', 'type' + CRLF + '  TWert = Integer;'), 'C:\P\Zzz.pas', False);
  mIde.Name := 'TWert';
  mIde.UnitName := 'Aab.Werte';
  mIde.Parent := 'System.TObject';
  FCompletion.Hooks.IdeTypesFor :=
    function: TArray<TIdeTypeEntry>
    begin
      Result := [mIde];
    end;
  Assert.AreEqual('Zzz:project:type,Teile:searchPath:record,Aaa.Werte:library:class,Aab.Werte:ide:class',
    UnitsOf('TWert'));
end;

procedure TLspDeclaringUnitsTests.ProjectScopeFirst;
begin
  AddUnit(UnitText('FMX.Grafik', 'type' + CRLF + '  TBild = class' + CRLF + '  end;'), 'C:\RTL\FMX.Grafik.pas', True);
  AddUnit(UnitText('Vcl.Grafik', 'type' + CRLF + '  TBild = class' + CRLF + '  end;'), 'C:\RTL\Vcl.Grafik.pas', True);
  Assert.AreEqual('Vcl.Grafik:library:class,FMX.Grafik:library:class', UnitsOf('TBild'));
end;

procedure TLspDeclaringUnitsTests.TypeBeforeRoutineBeforeConstant;
begin
  AddUnit(UnitText('Alpha', 'const' + CRLF + '  Rot = 1;'), 'C:\RTL\Alpha.pas', True);
  AddUnit(UnitText('Beta', 'function Rot: Integer;'), 'C:\RTL\Beta.pas', True);
  AddUnit(UnitText('Gamma', 'type' + CRLF + '  Rot = Integer;'), 'C:\RTL\Gamma.pas', True);
  AddUnit(UnitText('Delta', 'var' + CRLF + '  Rot: Integer;'), 'C:\RTL\Delta.pas', True);
  Assert.AreEqual('Gamma:library:type,Beta:library:routine,Delta:library:var,Alpha:library:const', UnitsOf('Rot'));
end;

procedure TLspDeclaringUnitsTests.ShortForm;
var
  mAnswer: TJSONObject;
  mUnits: TJSONArray;
begin
  AddUnit(UnitText('System.Liste', 'type' + CRLF + '  TListe = class' + CRLF + '  end;'), 'C:\RTL\System.Liste.pas',
    True);
  AddUnit(UnitText('Fremd.Liste', 'type' + CRLF + '  TListe = class' + CRLF + '  end;'), 'C:\RTL\Fremd.Liste.pas',
    True);
  mAnswer := Ask('TListe');
  try
    mUnits := mAnswer.GetValue<TJSONArray>('units');
    Assert.AreEqual(2, mUnits.Count);
    Assert.AreEqual('System.Liste', mUnits.Items[0].GetValue<string>('unit'));
    Assert.IsTrue(mUnits.Items[0].GetValue<Boolean>('shortForm'));
    Assert.AreEqual('Liste', mUnits.Items[0].GetValue<string>('shortName'));
    Assert.AreEqual('Fremd.Liste', mUnits.Items[1].GetValue<string>('unit'));
    Assert.IsFalse(mUnits.Items[1].GetValue<Boolean>('shortForm'));
    Assert.AreEqual('', mUnits.Items[1].GetValue<string>('shortName'));
    Assert.AreEqual(2, mAnswer.GetValue<Integer>('total'));
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclaringUnitsTests.UnknownName;
var
  mAnswer: TJSONObject;
begin
  AddUnit(UnitText('Eigen', 'type' + CRLF + '  TWert = Integer;'), cEigenFile, False);
  mAnswer := Ask('TGibtsNicht');
  try
    Assert.IsTrue(mAnswer.GetValue<Boolean>('available'));
    Assert.IsFalse(mAnswer.GetValue<Boolean>('indexing'));
    Assert.AreEqual(0, mAnswer.GetValue<TJSONArray>('units').Count);
    Assert.AreEqual(0, mAnswer.GetValue<Integer>('total'));
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclaringUnitsTests.CaseAndAmpersand;
begin
  AddUnit(UnitText('Eigen', 'type' + CRLF + '  TWert = Integer;'), cEigenFile, False);
  Assert.AreEqual('Eigen:project:type', UnitsOf('twert'));
  Assert.AreEqual('Eigen:project:type', UnitsOf('&TWert'));
end;

procedure TLspDeclaringUnitsTests.OwnUnitLeftOut;
begin
  AddUnit(UnitText('Haupt', 'type' + CRLF + '  TWert = Integer;'), cHauptFile, False);
  AddUnit(UnitText('Eigen', 'type' + CRLF + '  TWert = Integer;'), cEigenFile, False);
  Assert.AreEqual('Eigen:project:type', UnitsOf('TWert'));
end;

procedure TLspDeclaringUnitsTests.ScopedEnumValueLeftOut;
begin
  AddUnit(UnitText('Offen', 'type' + CRLF + '  TFarbe = (Blau, Gelb);'), 'C:\RTL\Offen.pas', True);
  AddUnit(UnitText('Streng', '{$SCOPEDENUMS ON}' + CRLF + 'type' + CRLF + '  TTon = (Blau, Hell);'),
    'C:\RTL\Streng.pas', True);
  Assert.AreEqual('Offen:library:enumvalue', UnitsOf('Blau'));
  Assert.AreEqual('', UnitsOf('Hell'));
end;

procedure TLspDeclaringUnitsTests.NotReady;
var
  mAnswer: TJSONObject;
begin
  mAnswer := Ask('TWert');
  try
    Assert.IsFalse(mAnswer.GetValue<Boolean>('available'), 'leerer Index');
    Assert.AreEqual(0, mAnswer.GetValue<TJSONArray>('units').Count);
  finally
    mAnswer.Free;
  end;
  FCompletion.Hooks.IndexingFor :=
    function: Boolean
    begin
      Result := True;
    end;
  AddUnit(UnitText('Eigen', 'type' + CRLF + '  TWert = Integer;'), cEigenFile, False);
  mAnswer := Ask('TWert');
  try
    Assert.IsTrue(mAnswer.GetValue<Boolean>('available'));
    Assert.IsTrue(mAnswer.GetValue<Boolean>('indexing'));
    Assert.AreEqual(1, mAnswer.GetValue<TJSONArray>('units').Count, 'was schon da ist, kommt mit');
  finally
    mAnswer.Free;
  end;
end;

procedure TLspDeclaringUnitsTests.MissingFieldsGiveError;
var
  mResponse: TJSONObject;
begin
  mResponse := Request(TLspDeclaringUnits.cMethod, '{"name":"TWert"}');
  try
    Assert.IsNotNull(mResponse.GetValue('error'), mResponse.ToJSON);
    Assert.AreEqual(-32602, mResponse.GetValue<Integer>('error.code'));
  finally
    mResponse.Free;
  end;
  mResponse := Request(TLspDeclaringUnits.cMethod, '{"textDocument":{"uri":"file:///C:/P/Haupt.pas"}}');
  try
    Assert.IsNotNull(mResponse.GetValue('error'), mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TLspDeclaringUnitsTests);

end.
