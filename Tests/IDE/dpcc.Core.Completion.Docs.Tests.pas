unit dpcc.Core.Completion.Docs.Tests;

// Tests für die Doku zum gewählten Eintrag neben der Liste (P1, dpcc.Core.Completion.Docs): Inhalt je Art des
// Eintrags, nichts über die Zeile hinaus ergibt keinen Bereich, Überladungen, Verzögerung und Abbruch überholter
// Antworten, Lage rechts, links, schmaler und am Bildschirmrand, Umbruch mit Auslassung. Dazu der Fundort aus den
// Daten eines Eintrags (Serverquelle).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccCompletionDocsTests = class
  public
    [Test]
    procedure RowShowingEverythingAddsNoDeclaration;
    [Test]
    procedure CutRowOrDirectivesAddDeclaration;
    [Test]
    procedure MethodWithXmlDocShowsSummary;
    [Test]
    procedure EntryWithoutDocsHasNoArea;
    [Test]
    procedure MissingHoverHasNoArea;
    [Test]
    procedure DeprecationKeepsItsText;
    [Test]
    procedure PlainTextFallsBackToFirstParagraph;
    [Test]
    procedure OverloadsAreCountedAndLimited;
    [Test]
    procedure RequestsWaitBeforeLoading;
    [Test]
    procedure NewerSelectionDropsOlderAnswers;
    [Test]
    procedure PlacedRightThenLeftThenNarrower;
    [Test]
    procedure PlacementStaysOnScreen;
    [Test]
    procedure WrapLimitsLinesWithEllipsis;
    [Test]
    procedure SourceComesFromItemData;
  end;

implementation

uses
  System.SysUtils,
  System.Types,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Docs,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Documentation.Contract,
  dpcc.Core.Hover.Contract;

function Item(const AName, ASignature: string): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := AName;
  Result.Signature := ASignature;
  Result.ResolveData := '{"file":"C:\\p\\uMain.pas","line":12,"character":14}';
end;

function Hover(const ADeclaration, ASummary: string): TDpccHoverData;
var
  mSection: TDpccDocSection;
begin
  Result := Default(TDpccHoverData);
  Result.Declaration := ADeclaration;
  if ASummary <> '' then
  begin
    mSection := Default(TDpccDocSection);
    mSection.Kind := TDpccDocSectionKind.Summary;
    mSection.Runs := [TDpccDocRun.Create(TDpccDocRunKind.Text, ASummary)];
    Result.Doc.Sections := [mSection];
  end;
end;

/// <summary>7 px je Zeichen.</summary>
function Measure(const AText: string): Integer;
begin
  Result := 7 * Length(AText);
end;

{ TDpccCompletionDocsTests }

procedure TDpccCompletionDocsTests.RowShowingEverythingAddsNoDeclaration;
begin
  // Methode: Art und Klasse vor dem Namen zählen nicht, Leerraum und ";" auch nicht.
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('Add', '(const S: string): Integer'),
    'function TStrings.Add(const S: string):  Integer;', False), 'Methode');
  // Feld, Eigenschaft ohne Zugriff, generische Klasse.
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('FCount', ': Integer'), 'FCount: Integer', False), 'Feld');
  // Die Liste zeigt den Typ ohne Doppelpunkt (Zeile „field  FName  string“).
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('FName', 'string'), 'FName: string;', False),
    'Feld ohne Doppelpunkt');
  // Nur der Rückgabetyp in der Zeile: die Parameter fehlen dort.
  Assert.IsTrue(TDpccCompletionDoc.DeclarationAdds(Item('Twice', 'Integer'),
    'function TProbe.Twice(const A: Integer): Integer;', False), 'Parameter fehlen in der Zeile');
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('Add', '(const Value: T): Integer'),
    'function TList<T>.Add(const Value: T): Integer;', False), 'generisch');
  // Signatur mit Art und Namen in der Zeile.
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('Clear', 'procedure Clear'), 'procedure TStrings.Clear;',
    False), 'Art in der Signatur');
  Assert.IsFalse(TDpccCompletionDoc.DeclarationAdds(Item('Clear', ''), '', True), 'ohne Deklaration');
end;

procedure TDpccCompletionDocsTests.CutRowOrDirectivesAddDeclaration;
begin
  Assert.IsTrue(TDpccCompletionDoc.DeclarationAdds(Item('Add', '(const S: string): Integer'),
    'function Add(const S: string): Integer;', True), 'gekürzte Zeile');
  Assert.IsTrue(TDpccCompletionDoc.DeclarationAdds(Item('Add', '(const S: string): Integer'),
    'function Add(const S: string): Integer; overload; virtual;', False), 'Direktiven');
  Assert.IsTrue(TDpccCompletionDoc.DeclarationAdds(Item('Items', ': TItem'),
    'property Items[Index: Integer]: TItem read GetItem; default;', False), 'Eigenschaft');
end;

procedure TDpccCompletionDocsTests.MethodWithXmlDocShowsSummary;
var
  mDoc: TDpccCompletionDoc;
begin
  mDoc := TDpccCompletionDoc.Build(Item('Add', '(const S: string): Integer'),
    Hover('function TStrings.Add(const S: string): Integer;', '  Fügt  S'#13#10'am Ende an. '), nil, False);
  Assert.IsFalse(mDoc.IsEmpty, 'Bereich');
  Assert.AreEqual('', mDoc.Declaration, 'Zeile zeigt die Deklaration schon');
  Assert.AreEqual('Fügt S am Ende an.', mDoc.Summary);
  Assert.AreEqual(1, mDoc.OverloadCount);
  // Gekürzte Zeile: die volle Deklaration kommt dazu.
  mDoc := TDpccCompletionDoc.Build(Item('Add', '(const S: string): Integer'),
    Hover('function TStrings.Add(const S: string): Integer;', 'Fügt S an.'), nil, True);
  Assert.AreEqual('function TStrings.Add(const S: string): Integer;', mDoc.Declaration);
end;

procedure TDpccCompletionDocsTests.EntryWithoutDocsHasNoArea;
begin
  Assert.IsTrue(TDpccCompletionDoc.Build(Item('FCount', ': Integer'), Hover('FCount: Integer', ''), nil,
    False).IsEmpty, 'nichts über die Zeile hinaus');
end;

procedure TDpccCompletionDocsTests.MissingHoverHasNoArea;
var
  mItem: TDpccCompletionItem;
begin
  mItem := Item('Add', '(const S: string)');
  mItem.OverloadData := ['{}', '{}'];
  Assert.IsTrue(TDpccCompletionDoc.Build(mItem, Default(TDpccHoverData), ['procedure Add(I: Integer)'],
    False).IsEmpty, 'ohne Antwort kein Bereich, auch nicht für Überladungen');
end;

procedure TDpccCompletionDocsTests.DeprecationKeepsItsText;
var
  mHover: TDpccHoverData;
  mDoc: TDpccCompletionDoc;
begin
  mHover := Hover('procedure Old;', '');
  mHover.Deprecation := 'deprecated: Neu  verwenden';
  mDoc := TDpccCompletionDoc.Build(Item('Old', ''), mHover, nil, False);
  Assert.IsFalse(mDoc.IsEmpty);
  Assert.AreEqual('deprecated: Neu verwenden', mDoc.Deprecation);
  Assert.AreEqual('', mDoc.Declaration, 'procedure Old zeigt die Zeile');
end;

procedure TDpccCompletionDocsTests.PlainTextFallsBackToFirstParagraph;
var
  mHover: TDpccHoverData;
begin
  mHover := Hover('procedure X;', '');
  mHover.Documentation := '**Erster** Absatz mit `Code`.'#10#10'Zweiter Absatz.';
  Assert.AreEqual('Erster Absatz mit Code.', TDpccCompletionDoc.SummaryOf(mHover));
  // Strukturierte Doku ohne summary: kein Rückfall auf den Klartext (Parameter usw. zeigt der Tooltip).
  mHover.Doc.Sections := [Default(TDpccDocSection)];
  mHover.Doc.Sections[0].Kind := TDpccDocSectionKind.Remarks;
  Assert.AreEqual('', TDpccCompletionDoc.SummaryOf(mHover));
end;

procedure TDpccCompletionDocsTests.OverloadsAreCountedAndLimited;
var
  mItem: TDpccCompletionItem;
  mDoc: TDpccCompletionDoc;
begin
  mItem := Item('Add', '(const S: string): Integer');
  mItem.OverloadData := ['{}', '{}', '{}', '{}', '{}'];
  // Die gewählte Deklaration und Doppelte zählen nicht als weitere Zeile; höchstens cMaxOverloads Zeilen.
  mDoc := TDpccCompletionDoc.Build(mItem, Hover('function Add(const S: string): Integer;', ''),
    ['function Add(const S: string): Integer;', 'function Add(I: Integer): Integer;',
    'function Add(I: Integer): Integer;', 'function Add(D: Double): Integer;', 'function Add(C: Char): Integer;',
    'function Add(B: Byte): Integer;'], False);
  Assert.IsFalse(mDoc.IsEmpty, 'Überladungen allein ergeben einen Bereich');
  Assert.AreEqual(6, mDoc.OverloadCount, 'Zahl aus dem Eintrag');
  Assert.AreEqual(TDpccCompletionDoc.cMaxOverloads, Integer(Length(mDoc.Overloads)));
  Assert.AreEqual('function Add(I: Integer): Integer;', mDoc.Overloads[0]);
  Assert.AreEqual('function Add(D: Double): Integer;', mDoc.Overloads[1]);
end;

procedure TDpccCompletionDocsTests.RequestsWaitBeforeLoading;
var
  mRequests: TDpccDocRequests;
  mGeneration: Integer;
begin
  mRequests := TDpccDocRequests.Create;
  try
    Assert.IsTrue(mRequests.Select('A', 1000), 'neuer Eintrag');
    Assert.IsFalse(mRequests.Due(1000 + TDpccDocRequests.cDelayMs - 1, mGeneration), 'zu früh');
    Assert.IsTrue(mRequests.Due(1000 + TDpccDocRequests.cDelayMs, mGeneration), 'fällig');
    Assert.IsFalse(mRequests.Due(5000, mGeneration), 'nur einmal');
    Assert.IsTrue(mRequests.Current(mGeneration), 'Antwort gilt');
    // Derselbe Eintrag (Liste neu gefiltert, Auswahl gleich): kein neues Laden, die Antwort gilt weiter.
    Assert.IsFalse(mRequests.Select('A', 6000), 'derselbe Eintrag');
    Assert.IsFalse(mRequests.Pending);
    Assert.IsTrue(mRequests.Current(mGeneration), 'gilt weiter');
  finally
    mRequests.Free;
  end;
end;

procedure TDpccCompletionDocsTests.NewerSelectionDropsOlderAnswers;
var
  mRequests: TDpccDocRequests;
  mFirst, mSecond: Integer;
begin
  mRequests := TDpccDocRequests.Create;
  try
    mRequests.Select('A', 0);
    Assert.IsTrue(mRequests.Due(300, mFirst));
    // Schnelles Blättern: B, C, D in kurzen Abständen; erst D wird nach der Wartezeit geladen.
    mRequests.Select('B', 400);
    Assert.IsFalse(mRequests.Current(mFirst), 'Antwort zu A überholt');
    mRequests.Select('C', 450);
    mRequests.Select('D', 500);
    Assert.IsFalse(mRequests.Due(400 + TDpccDocRequests.cDelayMs, mSecond), 'B nicht geladen');
    Assert.IsTrue(mRequests.Due(500 + TDpccDocRequests.cDelayMs, mSecond), 'D geladen');
    Assert.AreEqual('D', mRequests.Key);
    Assert.IsTrue(mRequests.Current(mSecond));
    // Liste zu: auch die Antwort zu D verfällt, und derselbe Eintrag lädt beim nächsten Öffnen wieder.
    mRequests.Clear;
    Assert.IsFalse(mRequests.Current(mSecond), 'Liste zu');
    Assert.IsTrue(mRequests.Select('D', 2000), 'wieder geöffnet');
  finally
    mRequests.Free;
  end;
end;

procedure TDpccCompletionDocsTests.PlacedRightThenLeftThenNarrower;
var
  mRect: TRect;
begin
  // Platz rechts: rechts mit Abstand, oben bündig.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(100, 200, 500, 400), Rect(0, 0, 1920, 1040), 420, 150, 200, 2, mRect));
  Assert.AreEqual(502, mRect.Left, 'rechts');
  Assert.AreEqual(420, mRect.Width);
  Assert.AreEqual(200, mRect.Top, 'oben bündig');
  Assert.AreEqual(150, mRect.Height);
  // Liste am rechten Bildschirmrand: links.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(1500, 200, 1900, 400), Rect(0, 0, 1920, 1040), 420, 150, 200, 2,
    mRect));
  Assert.AreEqual(1500 - 2 - 420, mRect.Left, 'links');
  Assert.AreEqual(1498, mRect.Right);
  // Beide Seiten zu schmal für die volle Breite: die breitere Seite, schmaler.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(300, 200, 700, 400), Rect(0, 0, 1000, 1040), 420, 150, 200, 2,
    mRect));
  Assert.AreEqual(702, mRect.Left, 'rechts ist breiter');
  Assert.AreEqual(298, mRect.Width, 'bis an den Rand');
  // Keine Seite hat die Mindestbreite: kein Bereich.
  Assert.IsFalse(TDpccDocPlacement.Place(Rect(100, 200, 900, 400), Rect(0, 0, 1000, 1040), 420, 150, 200, 2,
    mRect));
end;

procedure TDpccCompletionDocsTests.PlacementStaysOnScreen;
var
  mRect: TRect;
begin
  // Liste unten am Bildschirm: der Bereich rückt nach oben, bleibt im Arbeitsbereich.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(100, 900, 500, 1030), Rect(0, 0, 1920, 1040), 420, 300, 200, 2, mRect));
  Assert.AreEqual(1040, mRect.Bottom, 'unten am Rand');
  Assert.AreEqual(740, mRect.Top);
  // Zweiter Monitor links (negative Koordinaten): links bleibt im Monitor.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(-500, 100, -10, 300), Rect(-1920, 0, 0, 1040), 420, 100, 200, 2,
    mRect));
  Assert.AreEqual(-500 - 2 - 420, mRect.Left, 'links im zweiten Monitor');
  Assert.IsTrue(mRect.Left >= -1920);
  // Höher als der Arbeitsbereich: auf dessen Höhe begrenzt.
  Assert.IsTrue(TDpccDocPlacement.Place(Rect(100, 100, 500, 300), Rect(0, 0, 1920, 600), 420, 900, 200, 2, mRect));
  Assert.AreEqual(0, mRect.Top);
  Assert.AreEqual(600, mRect.Height);
end;

procedure TDpccCompletionDocsTests.WrapLimitsLinesWithEllipsis;
var
  mLines: TArray<string>;
begin
  // 10 Zeichen je Zeile (70 px).
  mLines := TDpccDocWrap.Lines('eins zwei drei vier', 70, 5, Measure);
  Assert.AreEqual(2, Integer(Length(mLines)));
  Assert.AreEqual('eins zwei', mLines[0]);
  Assert.AreEqual('drei vier', mLines[1]);
  // Mehr Text als Zeilen: die letzte endet mit Auslassung und passt in die Breite.
  mLines := TDpccDocWrap.Lines('eins zwei drei vier fünf sechs sieben', 70, 2, Measure);
  Assert.AreEqual(2, Integer(Length(mLines)));
  Assert.AreEqual('eins zwei', mLines[0]);
  Assert.IsTrue(mLines[1].EndsWith(TDpccDocWrap.cEllipsis), 'Auslassung: ' + mLines[1]);
  Assert.IsTrue(Measure(mLines[1]) <= 70, 'passt');
  Assert.IsTrue(mLines[1].StartsWith('drei'), mLines[1]);
  // Ein Wort länger als die Zeile wird hart getrennt.
  mLines := TDpccDocWrap.Lines('Donaudampfschifffahrt', 70, 5, Measure);
  Assert.AreEqual('Donaudampf', mLines[0]);
  Assert.AreEqual('schifffahr', mLines[1]);
  Assert.AreEqual('t', mLines[2]);
  Assert.AreEqual(0, Integer(Length(TDpccDocWrap.Lines('  ', 70, 5, Measure))), 'leer');
  Assert.AreEqual('abc', TDpccDocWrap.Fit('abc', 70, Measure));
  Assert.AreEqual('abcdefghi' + TDpccDocWrap.cEllipsis, TDpccDocWrap.Fit('abcdefghijklmno', 70, Measure));
end;

procedure TDpccCompletionDocsTests.SourceComesFromItemData;
var
  mFile: string;
  mLine, mCharacter: Integer;
begin
  Assert.IsTrue(TDpccServerCompletionProvider.SourceOf(Item('Add', '').ResolveData, mFile, mLine, mCharacter));
  Assert.AreEqual('C:\p\uMain.pas', mFile);
  Assert.AreEqual(12, mLine);
  Assert.AreEqual(14, mCharacter);
  // Schlüsselwörter, Vorlagen: keine Daten bzw. kein Fundort.
  Assert.IsFalse(TDpccServerCompletionProvider.SourceOf('', mFile, mLine, mCharacter), 'ohne Daten');
  Assert.IsFalse(TDpccServerCompletionProvider.SourceOf('{"scope":3}', mFile, mLine, mCharacter), 'ohne Datei');
  Assert.IsFalse(TDpccServerCompletionProvider.SourceOf('kein JSON', mFile, mLine, mCharacter), 'kaputt');
end;

end.
