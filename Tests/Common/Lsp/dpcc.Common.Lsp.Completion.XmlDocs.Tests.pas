unit dpcc.Common.Lsp.Completion.XmlDocs.Tests;

// Tests für die Vervollständigung in XMLDoc-Kommentaren (K4): Erkennung der Stelle in einer ///-Zeile, die Tags hinter
// "<" in ihrer Reihenfolge (nicht dokumentierte Parameter als eigene Einträge, schon vorhandene Einmal-Tags hinten),
// das eingesetzte Paar mit und ohne Snippets, das schließende Tag hinter "</", Parameter und Typparameter in
// name="…", Verweise in cref="…", kein Angebot in gewöhnlichen Kommentaren und keines im Code hinter "<". Quelltexte
// und Server: dpcc.Common.Lsp.Completion.XmlDocs.Fixture; in den getippten Texten steht "|" für den Cursor.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.XmlDocs.Fixture;

type
  [TestFixture]
  TCompletionXmlDocsTests = class
  private
    FServer: TXmlDocServer;
    /// <summary>labels der Einträge mit detail "XMLDoc" an der Stelle von "|" in ATyped.</summary>
    function Own(const ATyped: string; const ATrigger: string = ''): string;
    /// <summary>labels aller Einträge an der Stelle.</summary>
    function All(const ATyped: string; const ATrigger: string = ''): string;
    /// <summary>insertText des Eintrags ALabel ('' ohne), dahinter " [snippet]" bei insertTextFormat 2; "-", wenn
    /// der Eintrag fehlt.</summary>
    function InsertOf(const ATyped, ALabel: string): string;
    /// <summary>Stelle des Worts AWord in der Liste ALabels (ab 0); -1 ohne.</summary>
    function IndexIn(const ALabels, AWord: string): Integer;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Die Stelle aus dem Text der Zeile: hinter "&lt;", hinter "&lt;/", in name="…" und cref="…"; nicht
    /// vor den drei Schrägstrichen, nicht in anderen Attributen und nicht in gewöhnlichen Kommentaren.</summary>
    [Test]
    procedure RecognizesThePlace;
    /// <summary>Hinter "&lt;" alle Tags, die häufigen vorn; je nicht dokumentiertem Parameter ein Eintrag, das
    /// allgemeine param und typeparam hinten.</summary>
    [Test]
    procedure TagsAfterLessThan;
    /// <summary>Schon vorhandene summary und returns stehen hinten, ein dokumentierter Parameter fehlt als eigener
    /// Eintrag; ohne Ergebnis steht returns hinten.</summary>
    [Test]
    procedure PresentTagsMoveBehind;
    /// <summary>Das getippte Wort filtert.</summary>
    [Test]
    procedure TypedWordFilters;
    /// <summary>Eingesetzt wird das Paar mit dem Cursor dazwischen: als Klartext ohne snippetSupport, mit Platzhaltern
    /// ($1 im leeren Attribut, $0 dazwischen) mit snippetSupport; vor "&gt;" nur der Name.</summary>
    [Test]
    procedure InsertsThePair;
    /// <summary>Hinter "&lt;/" die offenen Tags, das innerste zuerst; geschlossene, leere und Kommentare zählen nicht.
    /// </summary>
    [Test]
    procedure ClosingTag;
    /// <summary>In name="…" von param die Parameter, nicht dokumentierte zuerst; in paramref in Deklarationsfolge;
    /// ohne Deklaration leer.</summary>
    [Test]
    procedure ParameterNames;
    /// <summary>In name="…" von typeparam die Typparameter einer generischen Methode bzw. eines generischen Typs.
    /// </summary>
    [Test]
    procedure TypeParameterNames;
    /// <summary>In cref="…" Typen und Symbole ohne Schlüsselwörter, Klammern und uses-Ergänzung; nach "TOrder." auch
    /// die Instanzmitglieder; bei exception die Exception-Klassen vorn.</summary>
    [Test]
    procedure ReferencesInCref;
    /// <summary>In //-, { }- und (* *)-Kommentaren keine Tags, mit dem Auslöser "&lt;" gar nichts.</summary>
    [Test]
    procedure NothingInOrdinaryComments;
    /// <summary>Im Code öffnen "&lt;" und '"' als Auslöser nichts; Strg+Leertaste bringt die gewöhnliche Liste.
    /// </summary>
    [Test]
    procedure NothingInCodeAfterLessThan;
    /// <summary>Hinter "&lt;" steht „Parameter abgleichen“ vor den Tags, wenn der Block nicht zur Signatur passt.
    /// </summary>
    [Test]
    procedure SynchronizeParametersStaysFirst;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.XmlDocs;

const
  cB = cDocBreak;

{ TCompletionXmlDocsTests }

procedure TCompletionXmlDocsTests.WarmUpFirstUse;
begin
  Setup;
  try
    Own('/// <|' + cB + cSum);
    All('/// <see cref="|"/>' + cB + cSum);
  finally
    TearDown;
  end;
end;

procedure TCompletionXmlDocsTests.Setup;
begin
  FServer := TXmlDocServer.Create;
end;

procedure TCompletionXmlDocsTests.TearDown;
begin
  FreeAndNil(FServer);
end;

function TCompletionXmlDocsTests.Own(const ATyped, ATrigger: string): string;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(ATyped, ATrigger);
  try
    Result := XmlDocOwnLabels(mAnswer);
  finally
    mAnswer.Free;
  end;
end;

function TCompletionXmlDocsTests.All(const ATyped, ATrigger: string): string;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(ATyped, ATrigger);
  try
    Result := XmlDocLabels(mAnswer);
  finally
    mAnswer.Free;
  end;
end;

function TCompletionXmlDocsTests.InsertOf(const ATyped, ALabel: string): string;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := FServer.Answer(ATyped);
  try
    mItem := XmlDocItem(mAnswer, ALabel);
    if mItem = nil then
    begin
      Exit('-');
    end;
    Result := mItem.GetValue<string>('insertText', '');
    if mItem.GetValue<Integer>('insertTextFormat', 1) = 2 then
    begin
      Result := Result + ' [snippet]';
    end;
  finally
    mAnswer.Free;
  end;
end;

function TCompletionXmlDocsTests.IndexIn(const ALabels, AWord: string): Integer;
var
  mWords: TArray<string>;
  mIndex: Integer;
begin
  mWords := ALabels.Split([' ']);
  for mIndex := 0 to High(mWords) do
  begin
    if mWords[mIndex] = AWord then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

procedure TCompletionXmlDocsTests.RecognizesThePlace;

  function PlaceAt(const ALine: string; ACharacter: Integer): string;
  var
    mSite: TXmlDocSite;
  begin
    if not TCompletionXmlDocs.SiteAt(TArray<string>.Create(ALine), TTextPosition.Create(0, ACharacter), mSite) then
    begin
      Exit('-');
    end;
    case mSite.Place of
      TXmlDocPlace.Tag:
        Result := 'tag';
      TXmlDocPlace.Closing:
        Result := 'closing';
      TXmlDocPlace.ParamName:
        Result := 'param';
      TXmlDocPlace.TypeParamName:
        Result := 'typeparam';
    else
      Result := 'cref';
    end;
    Result := Result + ':' + mSite.Prefix;
    if mSite.NameOnly then
    begin
      Result := Result + ':nameOnly';
    end;
  end;

  /// <summary>Wie PlaceAt mit dem Cursor am Ende der Zeile.</summary>
  function PlaceAtEnd(const ALine: string): string;
  begin
    Result := PlaceAt(ALine, Length(ALine));
  end;

var
  mSite: TXmlDocSite;
begin
  Assert.AreEqual('tag:', PlaceAtEnd('  /// <'));
  Assert.AreEqual('tag:su', PlaceAtEnd('  /// <su'));
  Assert.AreEqual('tag:', PlaceAtEnd('///<'), 'ohne Leerzeichen');
  Assert.AreEqual('tag:', PlaceAtEnd('/// <summary>Text <'), 'im Text');
  Assert.AreEqual('tag:su:nameOnly', PlaceAt('/// <su>', 7), 'vor ">"');
  Assert.AreEqual('tag:pa:nameOnly', PlaceAt('/// <pa name="A">', 7), 'vor einem Attribut');
  Assert.AreEqual('tag:', PlaceAt('/// < Text', 5), 'vor Fließtext');
  Assert.AreEqual('closing:', PlaceAtEnd('/// <summary>Text </'));
  Assert.AreEqual('closing:sum:nameOnly', PlaceAt('/// <summary>Text </sum>', 23));
  Assert.AreEqual('param:', PlaceAtEnd('/// <param name="'));
  Assert.AreEqual('param:AR', PlaceAtEnd('/// <param name="AR'));
  Assert.AreEqual('param:', PlaceAtEnd('/// Uses <paramref name="'));
  Assert.AreEqual('typeparam:', PlaceAtEnd('/// <typeparam name="'));
  Assert.AreEqual('typeparam:', PlaceAtEnd('/// <typeparamref  name = "'), 'Leerraum um "="');
  Assert.AreEqual('cref:', PlaceAtEnd('/// <see cref="'));
  Assert.AreEqual('cref:Ex', PlaceAtEnd('/// <exception cref="Ex'));
  Assert.AreEqual('cref:Cl', PlaceAtEnd('/// <seealso cref="TOrder.Cl'));
  Assert.IsTrue(TCompletionXmlDocs.SiteAt(TArray<string>.Create('/// <see cref="uErrors.Exc'),
    TTextPosition.Create(0, 26), mSite));
  Assert.AreEqual(1, Integer(Length(mSite.Qualifier)));
  Assert.AreEqual('uErrors', mSite.Qualifier[0]);
  Assert.AreEqual(23, mSite.WordStart.Character, 'Wort hinter dem Punkt');
  Assert.AreEqual('-', PlaceAtEnd('/// <param name="A.B'), 'Punkt im Parameternamen');
  Assert.AreEqual('-', PlaceAtEnd('/// <see href="'), 'anderes Attribut');
  Assert.AreEqual('-', PlaceAtEnd('/// <param name="ARate" '), 'hinter dem Wert');
  Assert.AreEqual('-', PlaceAtEnd('/// Text'), 'Fließtext');
  Assert.AreEqual('-', PlaceAtEnd('/// <1'), 'kein Tagname');
  Assert.AreEqual('-', PlaceAtEnd('// <'), 'gewöhnlicher Zeilenkommentar');
  Assert.AreEqual('-', PlaceAtEnd('X := A < B; /// <'), '/// hinter Code');
  Assert.AreEqual('-', PlaceAt('/// <', 2), 'in den Schrägstrichen');
  // Der Block reicht über alle ///-Zeilen um den Cursor.
  Assert.IsTrue(TCompletionXmlDocs.SiteAt(TArray<string>.Create('x', '/// a', '/// <', '/// b', 'y'),
    TTextPosition.Create(2, 5), mSite));
  Assert.AreEqual(1, mSite.FirstLine);
  Assert.AreEqual(3, mSite.LastLine);
end;

procedure TCompletionXmlDocsTests.TagsAfterLessThan;
begin
  Assert.AreEqual('summary param name="ACustomer" param name="ARate" param name="AExtra" returns remarks exception ' +
    'value see seealso paramref c code para example typeparamref inheritdoc param typeparam',
    Own('/// <|' + cB + cSum));
  // Eingerückt in einem Klassenrumpf und mit Attribut zwischen Block und Deklaration.
  Assert.AreEqual('summary param name="AOrder" remarks', Copy(Own('  /// <|' + cB + '  [Weak]' + cB + cReset), 1,
    Length('summary param name="AOrder" remarks')));
end;

procedure TCompletionXmlDocsTests.PresentTagsMoveBehind;
begin
  Assert.AreEqual('param name="ACustomer" param name="AExtra" remarks exception value see seealso paramref c code ' +
    'para example typeparamref inheritdoc summary param returns typeparam',
    Own('/// <summary>Adds.</summary>' + cB + '/// <param name="ARate">Rate.</param>' + cB +
    '/// <returns>Sum.</returns>' + cB + '/// <|' + cB + cSum));
  Assert.AreEqual('summary param name="AOrder" remarks exception value see seealso paramref c code para example ' +
    'typeparamref inheritdoc param returns typeparam', Own('/// <|' + cB + cReset), 'Prozedur: returns hinten');
  // Ohne Deklaration darunter (Leerzeile) bleiben param und typeparam vorn.
  Assert.AreEqual('summary param returns remarks exception typeparam', Copy(Own('/// <|' + cB + cB + cSum), 1,
    Length('summary param returns remarks exception typeparam')));
end;

procedure TCompletionXmlDocsTests.TypedWordFilters;
begin
  Assert.AreEqual('remarks', Own('/// <rem|' + cB + cSum));
  Assert.AreEqual('returns', Own('/// <ret|' + cB + cSum));
  Assert.IsTrue(Own('/// <pa|' + cB + cSum).StartsWith('param name="ACustomer"'));
  Assert.AreEqual('', Own('/// <xyz|' + cB + cSum), 'kein Tag passt');
end;

procedure TCompletionXmlDocsTests.InsertsThePair;
const
  cTyped = '/// <|' + cDocBreak + cSum;
begin
  Assert.AreEqual('summary></summary>', InsertOf(cTyped, 'summary'));
  Assert.AreEqual('param name="ACustomer"></param>', InsertOf(cTyped, 'param name="ACustomer"'));
  Assert.AreEqual('param name=""></param>', InsertOf(cTyped, 'param'));
  Assert.AreEqual('exception cref=""></exception>', InsertOf(cTyped, 'exception'));
  Assert.AreEqual('see cref=""/>', InsertOf(cTyped, 'see'));
  Assert.AreEqual('paramref name=""/>', InsertOf(cTyped, 'paramref'));
  Assert.AreEqual('inheritdoc/>', InsertOf(cTyped, 'inheritdoc'));
  FServer.SnippetSupport := True;
  Assert.AreEqual('summary>$0</summary> [snippet]', InsertOf(cTyped, 'summary'));
  Assert.AreEqual('param name="ACustomer">$0</param> [snippet]', InsertOf(cTyped, 'param name="ACustomer"'));
  Assert.AreEqual('param name="$1">$0</param> [snippet]', InsertOf(cTyped, 'param'));
  Assert.AreEqual('exception cref="$1">$0</exception> [snippet]', InsertOf(cTyped, 'exception'));
  Assert.AreEqual('see cref="$0"/> [snippet]', InsertOf(cTyped, 'see'));
  Assert.AreEqual('inheritdoc/>', InsertOf(cTyped, 'inheritdoc'), 'ohne Platzhalter kein Snippet');
  // Vor ">" bzw. einem Attribut nur der Name.
  Assert.AreEqual('', InsertOf('/// <sum|>Text</summary>' + cB + cSum, 'summary'));
  Assert.AreEqual('', InsertOf('/// <pa| name="ARate">' + cB + cSum, 'param'));
end;

procedure TCompletionXmlDocsTests.ClosingTag;
begin
  Assert.AreEqual('para summary', Own('/// <summary>Text <c>x</c> and' + cB + '/// <para>more </|' + cB + cSum));
  Assert.AreEqual('para>', InsertOf('/// <summary>Text <c>x</c> and' + cB + '/// <para>more </|' + cB + cSum,
    'para'));
  Assert.AreEqual('summary', Own('/// <summary>See <see cref="TOrder"/> and <!-- <c> --> </|' + cB + cSum),
    'leere Tags und Kommentare zählen nicht');
  Assert.AreEqual('', InsertOf('/// <summary>Text </|>' + cB + cSum, 'summary'), 'vor ">" nur der Name');
  Assert.AreEqual('', All('/// <summary>Text</summary> </|' + cB + cSum), 'nichts offen');
end;

procedure TCompletionXmlDocsTests.ParameterNames;
begin
  Assert.AreEqual('ACustomer AExtra ARate', Own('/// <param name="ARate">Rate.</param>' + cB + '/// <param name="|' +
    cB + cSum), 'nicht dokumentierte zuerst');
  Assert.AreEqual('ACustomer ARate AExtra', Own('/// <summary>Uses <paramref name="|' + cB + cSum),
    'paramref in Deklarationsfolge');
  Assert.AreEqual('AExtra', Own('/// <param name="AE|' + cB + cSum));
  Assert.AreEqual('ACustomer ARate AExtra', Own('/// <param name="|' + cB + cSum, '"'), 'mit dem Auslöser "');
  Assert.AreEqual('AOrder', Own('/// <param name="|"></param>' + cB + cReset), 'vor dem schließenden "');
  Assert.AreEqual('', All('/// <param name="|' + cB + cB + cSum), 'ohne Deklaration darunter leer');
end;

procedure TCompletionXmlDocsTests.TypeParameterNames;
const
  cFinder = 'type' + cDocBreak + '  TFinder = class' + cDocBreak;
  cFirst = cDocBreak + '    function First<T>(const AItems: array of T): T;' + cDocBreak + '  end;';
  cCache = cDocBreak + '  TCache<TKey; TValue: class> = class' + cDocBreak + '  end;';
begin
  Assert.AreEqual('T', Own(cFinder + '    /// <typeparam name="|' + cFirst));
  Assert.AreEqual('TKey TValue', Own('type' + cB + '  /// <typeparam name="|' + cCache));
  Assert.AreEqual('TValue TKey', Own('type' + cB + '  /// <typeparam name="TKey">Key.</typeparam>' + cB +
    '  /// <typeparam name="|' + cCache), 'nicht dokumentierte zuerst');
  Assert.IsTrue(Pos('typeparam name="T"', Own(cFinder + '    /// <|' + cFirst)) > 0, 'Tag je Typparameter');
end;

procedure TCompletionXmlDocsTests.ReferencesInCref;
var
  mLabels: string;
  mAnswer, mItem: TJSONObject;
begin
  mLabels := All('/// <see cref="|"/>' + cB + cSum);
  Assert.IsTrue(IndexIn(mLabels, 'TOrder') >= 0, mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'EOrderError') >= 0, mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'Exception') >= 0, 'aus uErrors: ' + mLabels);
  Assert.IsTrue(IndexIn(All('/// <see cref="TOr|"/>' + cB + cSum), 'TOrder') >= 0);
  Assert.AreEqual(-1, IndexIn(All('/// <see cref="be|"/>' + cB + cSum), 'begin'), 'keine Schlüsselwörter');
  // Nach einem Typnamen auch die Instanzmitglieder.
  mLabels := All('/// <seealso cref="TOrder.|"/>' + cB + cSum);
  Assert.IsTrue(IndexIn(mLabels, 'Clear') >= 0, mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'Total') >= 0, mLabels);
  // Ohne Klammern und ohne Zusatzänderungen.
  mAnswer := FServer.Answer('/// <see cref="TOrder.Cl|"/>' + cB + cSum);
  try
    mItem := XmlDocItem(mAnswer, 'Clear');
    Assert.IsNotNull(mItem);
    Assert.IsNull(mItem.GetValue('additionalTextEdits'));
    Assert.IsFalse((mItem.GetValue('data') is TJSONObject) and
      (TJSONObject(mItem.GetValue('data')).GetValue('parameters') <> nil), 'keine Klammern');
  finally
    mAnswer.Free;
  end;
  // Bei exception die Exception-Klassen vorn.
  mLabels := All('/// <exception cref="|">' + cB + cSum);
  Assert.IsTrue(IndexIn(mLabels, 'EOrderError') >= 0, mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'EOrderError') < IndexIn(mLabels, 'TOrder'), mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'Exception') < IndexIn(mLabels, 'TOrder'), mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'EConvertError') < IndexIn(mLabels, 'TOrder'), mLabels);
end;

procedure TCompletionXmlDocsTests.NothingInOrdinaryComments;
begin
  Assert.AreEqual(-1, IndexIn(All('// <|' + cB + cSum), 'summary'), '//');
  Assert.AreEqual(-1, IndexIn(All('{ <| }' + cB + cSum), 'summary'), '{ }');
  Assert.AreEqual(-1, IndexIn(All('(* <| *)' + cB + cSum), 'summary'), '(* *)');
  Assert.AreEqual(-1, IndexIn(All('{' + cB + '/// <|' + cB + '}' + cB + cSum), 'summary'), '/// in { }');
  Assert.AreEqual('', All('// <|' + cB + cSum, '<'), '// mit Auslöser');
  Assert.AreEqual('', All('// <param name="|' + cB + cSum, '"'), '// mit Auslöser "');
  Assert.AreEqual('', All('{ <see cref="|"/> }' + cB + cSum), 'cref in { }');
end;

procedure TCompletionXmlDocsTests.NothingInCodeAfterLessThan;
const
  cCode = 'function Less(A, B: Integer): Boolean;' + cDocBreak + 'begin' + cDocBreak + '  Result := A <|';
  cAfter = cDocBreak + 'end;';
var
  mLabels: string;
  mCapability: TJSONObject;
begin
  Assert.AreEqual('', All(cCode + cAfter, '<'), 'Vergleich mit Auslöser');
  Assert.AreEqual('', All('var' + cB + '  S: string = ''x"|'';' + cB, '"'), '" im String mit Auslöser');
  // Strg+Leertaste: die gewöhnliche Liste, keine Tags.
  mLabels := All(cCode + cAfter);
  Assert.AreEqual(-1, IndexIn(mLabels, 'summary'), mLabels);
  Assert.IsTrue(IndexIn(mLabels, 'A') >= 0, mLabels);
  // Die Auslöser stehen in den Capabilities.
  mCapability := TLspCompletion.Capability;
  try
    Assert.IsTrue(Pos('"<"', mCapability.ToJSON) > 0, mCapability.ToJSON);
  finally
    mCapability.Free;
  end;
end;

procedure TCompletionXmlDocsTests.SynchronizeParametersStaysFirst;
var
  mAnswer: TJSONObject;
  mFirst: TJSONObject;
begin
  mAnswer := FServer.Answer('/// <summary>Adds.</summary>' + cB + '/// <|' + cB + cSum);
  try
    mFirst := XmlDocItems(mAnswer).Items[0] as TJSONObject;
    Assert.AreEqual('Code Completion - dpcc', mFirst.GetValue<string>('detail', ''), 'Parameter abgleichen zuerst');
    Assert.AreEqual('param name="ACustomer"', (XmlDocItems(mAnswer).Items[1] as TJSONObject).GetValue<string>('label',
      ''));
  finally
    mAnswer.Free;
  end;
  // In name="…" nicht.
  Assert.AreEqual(All('/// <param name="|' + cB + cSum), Own('/// <param name="|' + cB + cSum));
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionXmlDocsTests);

end.
