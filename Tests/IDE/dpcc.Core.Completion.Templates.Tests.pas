unit dpcc.Core.Completion.Templates.Tests;

// Tests für die Code-Vorlagen der IDE in der Liste (T3): Lesen des Codes einer Vorlage (Punkte, Trennzeichen, |*|,
// |end|, |selected|), Umsetzung in Platzhalter, Kurzform, Stelle im Quelltext, Einträge und Abschrift. Die
// Beispielvorlagen sind eigene, kleine Vorlagen im Format der IDE.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccCodeTemplatesTests = class
  public
    [Test]
    procedure ContextsMapToPlaces;
    [Test]
    procedure PointsBecomePlaceholders;
    [Test]
    procedure SameNamedPointsAreLinked;
    [Test]
    procedure OtherDelimiterAndEscapes;
    [Test]
    procedure FixedPointsAndUnknownNamesBecomeText;
    [Test]
    procedure PreviewIsShortAndUsesDefaults;
    [Test]
    procedure StatementStartOffersBodyTemplates;
    [Test]
    procedure NoTemplatesInsideExpressions;
    [Test]
    procedure DeclarationPlaces;
    [Test]
    procedure ItemsNeedPrefixAndFittingPlace;
    /// <summary>Zeile der Liste: Art template, Beschreibung als Detail, auch wenn sie mit dem Kürzel beginnt.
    /// </summary>
    [Test]
    procedure RowShowsKindAndDescription;
    [Test]
    procedure StoreKeepsSnapshot;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Presentation,
  dpcc.Core.Completion.Templates;

function Point(const AName, AText: string; AEditable: Boolean = True): TDpccTemplatePoint;
begin
  Result := Default(TDpccTemplatePoint);
  Result.Name := AName;
  Result.Text := AText;
  Result.Editable := AEditable;
end;

/// <summary>Kleine Vorlage mit Kontext methodbody.</summary>
function Sample(const AName, ACode: string; const APoints: TArray<TDpccTemplatePoint>;
  const AContext: string = 'methodbody'): TDpccCodeTemplate;
begin
  Result := Default(TDpccCodeTemplate);
  Result.Name := AName;
  Result.Description := 'Beispiel ' + AName;
  Result.Code := ACode;
  Result.Delimiter := '|';
  Result.Context := AContext;
  Result.FileName := AName + '.xml';
  Result.Points := APoints;
end;

/// <summary>Stelle an "¦" in AText (das Zeichen wird entfernt).</summary>
function PlaceIn(const AText: string): TDpccTemplatePlace;
var
  mLines: TArray<string>;
  mLine, mColumn: Integer;
begin
  mLines := AText.Split([#10]);
  for mLine := 0 to High(mLines) do
  begin
    mColumn := Pos('¦', mLines[mLine]);
    if mColumn > 0 then
    begin
      Exit(TDpccCodeTemplates.PlaceAt(AText.Replace('¦', ''), mLine, mColumn - 1));
    end;
  end;
  raise Exception.Create('Kein Cursor im Text');
end;

function InBody(const AStatements: string): string;
begin
  Result := 'unit U;'#10'interface'#10'implementation'#10'procedure P;'#10'var'#10'  X: Integer;'#10'begin'#10 +
    AStatements + #10'end;'#10'end.'#10;
end;

{ TDpccCodeTemplatesTests }

procedure TDpccCodeTemplatesTests.ContextsMapToPlaces;
begin
  Assert.AreEqual(Ord(TDpccTemplatePlace.Statement), Ord(TDpccCodeTemplates.PlaceOfContext('methodbody')));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Member), Ord(TDpccCodeTemplates.PlaceOfContext('memberdecl')));
  Assert.AreEqual(Ord(TDpccTemplatePlace.TypeDecl), Ord(TDpccCodeTemplates.PlaceOfContext('typedecl')));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), Ord(TDpccCodeTemplates.PlaceOfContext('decl')));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), Ord(TDpccCodeTemplates.PlaceOfContext('MethodDecl')));
  // Ohne Kontext (Kommentare, XMLDoc, region …) und Unbekanntes: nicht angeboten.
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(TDpccCodeTemplates.PlaceOfContext('')));
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(TDpccCodeTemplates.PlaceOfContext('comment')));
end;

procedure TDpccCodeTemplatesTests.PointsBecomePlaceholders;
var
  mTemplate: TDpccCodeTemplate;
begin
  // Vorgaben getrimmt (die IDE liefert sie aus dem XML mit Leerraum), |*| eine Stufe, |selected| leer, |end| $0,
  // Leerraum am Ende weg, CR LF wie LF.
  mTemplate := Sample('schleife', 'for |zahl| := 0 to |grenze| do'#13#10'begin'#13#10'|*||selected||end|'#13#10 +
    'end;'#13#10, [Point('zahl', #10'    J'#10'  '), Point('grenze', 'Anzahl - 1')]);
  Assert.AreEqual('for ${1:J} := 0 to ${2:Anzahl - 1} do'#10'begin'#10'  $0'#10'end;',
    TDpccCodeTemplates.ToPlaceholders(mTemplate));
end;

procedure TDpccCodeTemplatesTests.SameNamedPointsAreLinked;
var
  mTemplate: TDpccCodeTemplate;
begin
  mTemplate := Sample('frei', '|obj| := TObject.Create;'#10'try'#10'|*||end|'#10'finally'#10'|*||obj|.Free;'#10 +
    'end;', [Point('obj', 'Liste')]);
  Assert.AreEqual('${1:Liste} := TObject.Create;'#10'try'#10'  $0'#10'finally'#10'  ${1:Liste}.Free;'#10'end;',
    TDpccCodeTemplates.ToPlaceholders(mTemplate));
end;

procedure TDpccCodeTemplatesTests.OtherDelimiterAndEscapes;
var
  mTemplate: TDpccCodeTemplate;
begin
  // Trennzeichen "$": "$$" ist das Zeichen selbst und bleibt im Format der Platzhalter "$$".
  mTemplate := Sample('hex', 'X := $$FF + $wert$;', [Point('wert', '1')]);
  mTemplate.Delimiter := '$';
  Assert.AreEqual('X := $$FF + ${1:1};', TDpccCodeTemplates.ToPlaceholders(mTemplate));
  // Trennzeichen "|": "||" ist ein "|", ein "$" im Code wird "$$".
  mTemplate := Sample('rohr', 'S := ''a||b'' + IntToHex($10, |n|);', [Point('n', '2')]);
  Assert.AreEqual('S := ''a|b'' + IntToHex($$10, ${1:2});', TDpccCodeTemplates.ToPlaceholders(mTemplate));
  // Ohne Trennzeichen gilt "|"; ein einzelnes ohne Gegenstück bleibt stehen.
  mTemplate := Sample('rest', 'A := |p|; B := 1 | 2', [Point('p', 'x')]);
  mTemplate.Delimiter := '';
  Assert.AreEqual('A := ${1:x}; B := 1 | 2', TDpccCodeTemplates.ToPlaceholders(mTemplate));
end;

procedure TDpccCodeTemplatesTests.FixedPointsAndUnknownNamesBecomeText;
var
  mTemplate: TDpccCodeTemplate;
begin
  // Nicht editierbarer Punkt: nur sein Text; Punkt ohne Vorgabe: sein Name; Name ohne Punkt: entfällt.
  mTemplate := Sample('fest', '|a|(|b|)|unbekannt|;', [Point('a', 'Machen', False), Point('b', '')]);
  Assert.AreEqual('Machen(${1:b});', TDpccCodeTemplates.ToPlaceholders(mTemplate));
end;

procedure TDpccCodeTemplatesTests.PreviewIsShortAndUsesDefaults;
var
  mTemplate: TDpccCodeTemplate;
begin
  mTemplate := Sample('schleife', 'while |bed| do'#10'begin'#10'|*||selected||end|'#10'end;'#10,
    [Point('bed', ' True ')]);
  Assert.AreEqual('while True do begin end;', TDpccCodeTemplates.Preview(mTemplate));
  mTemplate := Sample('lang', StringOfChar('a', 400), nil);
  Assert.AreEqual(TDpccCodeTemplates.cPreviewLength, Length(TDpccCodeTemplates.Preview(mTemplate)));
  Assert.IsTrue(TDpccCodeTemplates.Preview(mTemplate).EndsWith('…'));
end;

procedure TDpccCodeTemplatesTests.StatementStartOffersBodyTemplates;
begin
  Assert.AreEqual(Ord(TDpccTemplatePlace.Statement), Ord(PlaceIn(InBody('  X := 1;'#10'  fo¦'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Statement), Ord(PlaceIn(InBody('  fo¦'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Statement), Ord(PlaceIn(InBody('  if X > 0 then'#10'    tr¦'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Statement), Ord(PlaceIn(InBody('  try'#10'    X := 2;'#10'  finally'#10 +
    '    fo¦'#10'  end;'))));
end;

procedure TDpccCodeTemplatesTests.NoTemplatesInsideExpressions;
begin
  // Ausdruck, nach ".", Kommentar, Zeichenkette, Typ nach ":".
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn(InBody('  X := fo¦'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn(InBody('  X := X.fo¦'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn(InBody('  { fo¦ }'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn(InBody('  X := Length(''fo¦'');'))));
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn(InBody('  var Y: fo¦'))));
  // uses.
  Assert.AreEqual(Ord(TDpccTemplatePlace.None), Ord(PlaceIn('unit U;'#10'interface'#10'uses'#10'  Sy¦'#10 +
    'implementation'#10'end.'#10)));
end;

procedure TDpccCodeTemplatesTests.DeclarationPlaces;
begin
  // type-Abschnitt, auch hinter einer Klasse.
  Assert.AreEqual(Ord(TDpccTemplatePlace.TypeDecl), Ord(PlaceIn('unit U;'#10'interface'#10'type'#10'  cl¦'#10 +
    'implementation'#10'end.'#10)));
  Assert.AreEqual(Ord(TDpccTemplatePlace.TypeDecl), Ord(PlaceIn('unit U;'#10'interface'#10'type'#10 +
    '  TFoo = class'#10'  end;'#10'  cl¦'#10'implementation'#10'end.'#10)));
  // Klassenrumpf am Anfang eines Mitglieds.
  Assert.AreEqual(Ord(TDpccTemplatePlace.Member), Ord(PlaceIn('unit U;'#10'interface'#10'type'#10 +
    '  TFoo = class'#10'  public'#10'    Cr¦'#10'  end;'#10'implementation'#10'end.'#10)));
  // Deklarationsteil: var-Abschnitt und hinter einer Routine.
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), Ord(PlaceIn('unit U;'#10'interface'#10'implementation'#10 +
    'var'#10'  G: Integer;'#10'  ar¦'#10'end.'#10)));
  Assert.AreEqual(Ord(TDpccTemplatePlace.Declaration), Ord(PlaceIn('unit U;'#10'interface'#10'implementation'#10 +
    'procedure P;'#10'begin'#10'end;'#10#10'pr¦'#10'end.'#10)));
end;

procedure TDpccCodeTemplatesTests.ItemsNeedPrefixAndFittingPlace;
var
  mTemplates: TArray<TDpccCodeTemplate>;
  mItems: TDpccCompletionItems;
begin
  mTemplates := [Sample('forb', 'for |i| := 0 to 9 do', [Point('i', 'I')]),
    Sample('fors', 'for |i| := 0 to 9 do', [Point('i', 'I')]),
    Sample('klasse', 'TKlasse = class end;', nil, 'typedecl'),
    Sample('formel', 'Kommentar', nil, ''),
    Sample('fehlt', '', nil)];
  // Ohne getippten Anfang nichts, an der falschen Stelle nichts.
  Assert.AreEqual(0, Integer(Length(TDpccCodeTemplates.Items(mTemplates, TDpccTemplatePlace.Statement, ''))));
  Assert.AreEqual(0, Integer(Length(TDpccCodeTemplates.Items(mTemplates, TDpccTemplatePlace.None, 'fo'))));
  // Am Anweisungsanfang nur die Rumpf-Vorlagen mit dem Anfang; ohne Kontext und ohne Code nicht.
  mItems := TDpccCodeTemplates.Items(mTemplates, TDpccTemplatePlace.Statement, 'FO');
  Assert.AreEqual(2, Integer(Length(mItems)));
  Assert.AreEqual('forb', mItems[0].Name);
  Assert.AreEqual('forb', mItems[0].CodeTemplate);
  Assert.AreEqual('forb.xml', mItems[0].TemplateFile);
  Assert.AreEqual(Ord(TDpccItemKind.Snippet), Ord(mItems[0].Kind));
  Assert.AreEqual('Beispiel forb', mItems[0].Signature);
  Assert.AreEqual('for I := 0 to 9 do', mItems[0].Documentation);
  Assert.IsTrue(mItems[0].UnitUsed);
  Assert.AreEqual('', mItems[0].PlaceholderText);
  Assert.AreEqual(0, Integer(Length(TDpccCodeTemplates.Items(mTemplates, TDpccTemplatePlace.Statement, 'fe'))));
  mItems := TDpccCodeTemplates.Items(mTemplates, TDpccTemplatePlace.TypeDecl, 'k');
  Assert.AreEqual(1, Integer(Length(mItems)));
  Assert.AreEqual('klasse', mItems[0].Name);
end;

procedure TDpccCodeTemplatesTests.RowShowsKindAndDescription;
var
  mTemplate: TDpccCodeTemplate;
  mItem: TDpccCompletionItem;
  mRow: TDpccPlainRow;
begin
  mTemplate := Sample('for', 'for |i| := 0 to 9 do', [Point('i', 'I')]);
  mTemplate.Description := 'for (ohne begin/end)';
  mItem := TDpccCodeTemplates.Item(mTemplate);
  mRow := TDpccItemPresentation.PlainRow(mItem, TDpccItemPresentation.Detail(mItem), '');
  Assert.AreEqual('template', mRow.Kind);
  Assert.AreEqual('', mRow.Params);
  Assert.AreEqual('for (ohne begin/end)', mRow.Detail);
end;

procedure TDpccCodeTemplatesTests.StoreKeepsSnapshot;var
  mStore: TDpccTemplateStore;
  mFound: TDpccCodeTemplate;
begin
  mStore := TDpccTemplateStore.Create;
  try
    Assert.IsFalse(mStore.Loaded);
    Assert.IsTrue(mStore.Active);
    mStore.Assign([Sample('try', 'try end;', nil), Sample('try', 'try finally end;', nil)]);
    mStore.Assign([Sample('trye', 'try except end;', nil)] + mStore.Snapshot);
    Assert.IsTrue(mStore.Loaded);
    Assert.AreEqual(3, Integer(Length(mStore.Snapshot)));
    Assert.IsTrue(mStore.Find('TRY', '', mFound));
    Assert.AreEqual('try end;', mFound.Code);
    Assert.IsFalse(mStore.Find('try', 'andere.xml', mFound));
    Assert.IsFalse(mStore.Find('fehlt', '', mFound));
    mStore.Invalidate;
    Assert.IsFalse(mStore.Loaded);
    // Die Abschrift bleibt bis zum nächsten Lesen.
    Assert.AreEqual(3, Integer(Length(mStore.Snapshot)));
    mStore.Active := False;
    Assert.IsFalse(mStore.Active);
  finally
    mStore.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccCodeTemplatesTests);

end.
