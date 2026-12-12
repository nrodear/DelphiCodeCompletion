unit dpcc.Common.Lsp.CompletionRest.Tests;

// Tests für Einfügen oder Ersetzen beim Übernehmen (dpcc.Common.Lsp.CompletionRest): Steht rechts vom Cursor noch
// ein Teil des Bezeichners, wird er nur ersetzt, wenn der Vorschlag mit ihm endet (Regel wie Zed replace_suffix);
// sonst wird nur eingefügt. Dazu die Klammern (TDpccParentheses.Wanted) und der Server-Weg über die
// Namensvorschläge (#452) bis zum textEdit der Antwort.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TCompletionRestTests = class
  public
    /// <summary>"Fo|oBar" + FooBar: Der Vorschlag endet mit dem Rest, er wird ersetzt.</summary>
    [Test]
    procedure MatchingRestIsReplaced;
    /// <summary>"Fo|Bar" + Format: Der Rest passt nicht, eingefügt wird nur bis zum Cursor.</summary>
    [Test]
    procedure OtherRestStays;
    /// <summary>Ohne Rest rechts (Zeilenende, Leerzeichen, Satzzeichen) bleibt das Ende am Cursor.</summary>
    [Test]
    procedure WithoutRestNothingChanges;
    /// <summary>Groß-/Kleinschreibung zählt nicht.</summary>
    [Test]
    procedure CaseDoesNotMatter;
    /// <summary>„Vorschlag = getippter Teil + Rest“ ist in der Regel enthalten, auch bei unscharfem Treffer.</summary>
    [Test]
    procedure TypedPartPlusRestIsCovered;
    /// <summary>Passt einer von mehreren Texten des Eintrags (Name, Einfügetext, textEdit), wird ersetzt.
    /// </summary>
    [Test]
    procedure AnyProposalCounts;
    /// <summary>Rest und Vergleich im Einzelnen: Umlaute gehören zum Bezeichner, leere Texte passen nie.</summary>
    [Test]
    procedure RestAndFitsInDetail;
    /// <summary>Klammer rechts: Ersetzt bis vor "(", entsteht keine zweite; bleibt ein Rest stehen, gibt es keine
    /// Klammern ("Format(|)Bar" wäre falsch).</summary>
    [Test]
    procedure ParenthesisOnTheRight;
    /// <summary>Bereich eines textEdit des Servers über den Cursor hinaus: bleibt, wenn der Text mit dem Stück
    /// endet, sonst endet er am Cursor; andere Bereiche bleiben.</summary>
    [Test]
    procedure ServerRangeIsFitted;
    /// <summary>Server-Weg: Namensvorschläge mitten in einem Namen ("Cust|List: TCustomerList"), textEdit der
    /// Antwort (JSON) bis zum Ende des Namens nur bei passendem Vorschlag.</summary>
    [Test]
    procedure NameSuggestionsKeepOrReplaceTheRest;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.Names,
  dpcc.Common.Lsp.CompletionRest,
  dpcc.Core.Completion.Parentheses;

const
  /// <summary>Feld mitten im Namen: Zeile 5 "    CustList: TCustomerList;", Cursor nach "Cust" (Zeichen 8).</summary>
  cFieldWithRest =
    'unit Haupt;'#10 +
    'interface'#10 +
    'type'#10 +
    '  TForm = class'#10 +
    '  private'#10 +
    '    CustList: TCustomerList;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'end.';

{ TCompletionRestTests }

procedure TCompletionRestTests.MatchingRestIsReplaced;
begin
  // "Fo|oBar" + FooBar → "FooBar": bis hinter "oBar".
  Assert.AreEqual(6, TCompletionRest.ReplaceEnd('FooBar', 2, ['FooBar']));
  // "Fo|Bar" + FooBar → "FooBar" (Beispiel von Zed).
  Assert.AreEqual(5, TCompletionRest.ReplaceEnd('FoBar', 2, ['FooBar']));
  // "  myList := TStringL|ist." + TStringList: bis vor den Punkt, kein "TStringListist".
  Assert.AreEqual(23, TCompletionRest.ReplaceEnd('  myList := TStringList.', 20, ['TStringList']));
end;

procedure TCompletionRestTests.OtherRestStays;
begin
  // "Fo|Bar" + Format → "Format|Bar".
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('FoBar', 2, ['Format']));
  // Der Rest ist länger als der Vorschlag.
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('FoBarBaz', 2, ['Baz']));
  // Der Vorschlag enthält den Rest, endet aber nicht damit.
  Assert.AreEqual(3, TCompletionRest.ReplaceEnd('StrList', 3, ['StringListHelper']));
end;

procedure TCompletionRestTests.WithoutRestNothingChanges;
begin
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('Fo', 2, ['Format']), 'Zeilenende');
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('Fo := 1;', 2, ['Format']), 'Leerzeichen dahinter');
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('Fo;', 2, ['Format']), 'Semikolon dahinter');
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('Fo.Bar', 2, ['Format']), 'Punkt dahinter');
  Assert.AreEqual(9, TCompletionRest.ReplaceEnd('Fo', 9, ['Format']), 'hinter dem Zeilenende');
  Assert.AreEqual('', TCompletionRest.After('Fo := 1;', 2));
end;

procedure TCompletionRestTests.CaseDoesNotMatter;
begin
  Assert.AreEqual(5, TCompletionRest.ReplaceEnd('fobar', 2, ['FooBar']), 'Rest klein');
  Assert.AreEqual(5, TCompletionRest.ReplaceEnd('FoBAR', 2, ['FooBar']), 'Rest groß');
  Assert.IsTrue(TCompletionRest.Fits('FooBar', 'BAR'));
  Assert.IsTrue(TCompletionRest.Fits('FOOBAR', 'bar'));
  Assert.IsFalse(TCompletionRest.Fits('FooBaz', 'BAR'));
end;

procedure TCompletionRestTests.TypedPartPlusRestIsCovered;
begin
  // "Str|ing" + String: getippter Teil + Rest = Vorschlag.
  Assert.AreEqual(6, TCompletionRest.ReplaceEnd('String', 3, ['String']));
  // Unscharfer Treffer "fb|ar" + FooBar: der getippte Teil ist kein Anfang, der Rest passt trotzdem.
  Assert.AreEqual(4, TCompletionRest.ReplaceEnd('fbar', 2, ['FooBar']));
end;

procedure TCompletionRestTests.AnyProposalCounts;
begin
  // Name passt nicht, Einfügetext schon (z. B. qualifiziert oder mit "&").
  Assert.AreEqual(5, TCompletionRest.ReplaceEnd('FoBar', 2, ['Format', 'Unit1.FooBar']));
  // Name passt, Text des textEdit (ganzer Methodenkopf) nicht: "procedure TFoo.Be|ta" + Beta.
  Assert.AreEqual(19, TCompletionRest.ReplaceEnd('procedure TFoo.Beta', 17, ['Beta', '',
    'Beta(Sender: TObject);']));
  // Keiner passt.
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('FoBar', 2, ['Format', '', 'FormatFloat']));
  // Nur leere Texte: nur einfügen.
  Assert.AreEqual(2, TCompletionRest.ReplaceEnd('FoBar', 2, ['', '']));
end;

procedure TCompletionRestTests.RestAndFitsInDetail;
begin
  Assert.AreEqual('oBar', TCompletionRest.After('FooBar', 2));
  Assert.AreEqual('öße', TCompletionRest.After('Größe(', 2), 'Umlaute gehören zum Bezeichner');
  Assert.AreEqual('_1', TCompletionRest.After('Wert_1;', 4));
  Assert.AreEqual('', TCompletionRest.After('x', 5));
  Assert.AreEqual('x', TCompletionRest.After('x', -1), 'negativer Cursor zählt als Zeilenanfang');
  Assert.IsFalse(TCompletionRest.Fits('Format', ''), 'kein Rest');
  Assert.IsFalse(TCompletionRest.Fits('', 'Bar'), 'kein Vorschlag');
  Assert.IsFalse(TCompletionRest.Fits('ar', 'Bar'), 'Rest länger als Vorschlag');
  Assert.IsTrue(TCompletionRest.Fits('Bar', 'Bar'), 'gleich');
  Assert.IsTrue(TCompletionRest.IsNameChar('_'));
  Assert.IsTrue(TCompletionRest.IsNameChar('9'));
  Assert.IsFalse(TCompletionRest.IsNameChar('('));
  Assert.IsFalse(TCompletionRest.IsNameChar('.'));
end;

procedure TCompletionRestTests.ParenthesisOnTheRight;
var
  mLine: string;
  mEnd: Integer;
begin
  // "Fo|oBar(1)" + FooBar: ersetzt bis vor "(", dahinter steht "(": keine zweite Klammer.
  mLine := 'FooBar(1)';
  mEnd := TCompletionRest.ReplaceEnd(mLine, 2, ['FooBar']);
  Assert.AreEqual(6, mEnd);
  Assert.IsTrue(mLine[mEnd + 1] = '(', 'Klammer direkt dahinter');
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, False, True, True, mLine[mEnd + 1]),
    'schon eine Klammer');
  // "Fo|Bar(1)" + Format: Der Rest bleibt; direkt dahinter steht ein Bezeichner, also keine Klammern.
  mLine := 'FoBar(1)';
  mEnd := TCompletionRest.ReplaceEnd(mLine, 2, ['Format']);
  Assert.AreEqual(2, mEnd);
  Assert.IsFalse(TDpccParentheses.OnCommit(True, False, False, False, True, True, mLine[mEnd + 1]),
    'Rest steht dahinter');
  Assert.IsFalse(TDpccParentheses.Wanted(True, True, 'B'), 'Bezeichner folgt');
  Assert.IsFalse(TDpccParentheses.Wanted(True, True, '_'), 'Bezeichner folgt');
  Assert.IsFalse(TDpccParentheses.Wanted(True, True, 'ä'), 'Bezeichner mit Umlaut folgt');
  // Ohne Rest wie bisher.
  Assert.IsTrue(TDpccParentheses.Wanted(True, True, ';'));
  Assert.IsTrue(TDpccParentheses.Wanted(True, True, ' '));
  Assert.IsTrue(TDpccParentheses.Wanted(True, True, #0));
  Assert.IsFalse(TDpccParentheses.Wanted(True, True, '('));
end;

procedure TCompletionRestTests.ServerRangeIsFitted;
var
  mRange, mFitted: TTextRange;
  mPosition: TTextPosition;
begin
  // "    Fo|oBar": Bereich 4 bis 10, Cursor an 6.
  mRange := TTextRange.Create(3, 4, 3, 10);
  mPosition := TTextPosition.Create(3, 6);
  mFitted := TCompletionRest.FitRange(mRange, mPosition, '    FooBar', 'FooBar');
  Assert.AreEqual(10, mFitted.EndPos.Character, 'passt: bis zum Ende');
  Assert.AreEqual(4, mFitted.StartPos.Character, 'Anfang bleibt');
  mFitted := TCompletionRest.FitRange(mRange, mPosition, '    FooBar', 'FOOBAR');
  Assert.AreEqual(10, mFitted.EndPos.Character, 'Groß-/Kleinschreibung egal');
  mFitted := TCompletionRest.FitRange(mRange, mPosition, '    FooBar', 'Format');
  Assert.AreEqual(6, mFitted.EndPos.Character, 'passt nicht: endet am Cursor');
  Assert.AreEqual(3, mFitted.EndPos.Line);
  Assert.AreEqual(4, mFitted.StartPos.Character, 'Anfang bleibt');
  // uses-Name mit Punkten: "Gener|ics.Collections".
  mRange := TTextRange.Create(2, 22, 2, 42);
  mPosition := TTextPosition.Create(2, 27);
  mFitted := TCompletionRest.FitRange(mRange, mPosition, 'uses System.SysUtils, Generics.Collections',
    'System.Generics.Collections');
  Assert.AreEqual(42, mFitted.EndPos.Character, 'voller Unitname passt');
  mFitted := TCompletionRest.FitRange(mRange, mPosition, 'uses System.SysUtils, Generics.Collections',
    'uGeneratorBeleg');
  Assert.AreEqual(27, mFitted.EndPos.Character, 'anderer Unitname: Rest bleibt');
  // Bereich endet am Cursor (Postfix, Ketten): unverändert.
  mRange := TTextRange.Create(3, 0, 3, 6);
  mFitted := TCompletionRest.FitRange(mRange, TTextPosition.Create(3, 6), '    FooBar', 'Format');
  Assert.AreEqual(6, mFitted.EndPos.Character);
  // Bereich in einer anderen Zeile bzw. ganz hinter dem Cursor: unverändert.
  mRange := TTextRange.Create(3, 4, 4, 2);
  mFitted := TCompletionRest.FitRange(mRange, TTextPosition.Create(3, 6), '    FooBar', 'Format');
  Assert.AreEqual(4, mFitted.EndPos.Line);
  Assert.AreEqual(2, mFitted.EndPos.Character);
  mRange := TTextRange.Create(3, 8, 3, 10);
  mFitted := TCompletionRest.FitRange(mRange, TTextPosition.Create(3, 6), '    FooBar', 'Format');
  Assert.AreEqual(10, mFitted.EndPos.Character, 'beginnt hinter dem Cursor');
end;

procedure TCompletionRestTests.NameSuggestionsKeepOrReplaceTheRest;
var
  mIndex: ISymbolIndex;
  mResolver: TNameResolver;
  mTree: TSyntaxTree;
  mRequest: TCompletionRequest;
  mSettings: TCompletionSettings;
  mItems: TCompletionItems;
  mItem: TCompletionItem;
  mJson: TJSONArray;
  mFound: Integer;
begin
  mIndex := TSymbolIndex.Create;
  mResolver := TNameResolver.Create(mIndex);
  mTree := TPascalParser.Parse(cFieldWithRest);
  mRequest := TCompletionRequest.Create(cFieldWithRest, 'C:\P\Haupt.pas', TTextPosition.Create(5, 8));
  try
    mRequest.Tree := mTree;
    mRequest.Index := mIndex;
    mRequest.Resolver := mResolver;
    mSettings := mRequest.Settings;
    mSettings.NameSuggestions := True;
    mRequest.Settings := mSettings;
    Assert.IsTrue(TCompletionNames.NameItems(mRequest, nil, mItems), 'Namensposition mit Typ');
    mFound := 0;
    for mItem in mItems.Items do
    begin
      Assert.IsTrue(mItem.HasTextEdit, mItem.Name);
      Assert.AreEqual(4, mItem.TextEdit.Range.StartPos.Character, 'ab dem Anfang des Namens: ' + mItem.Name);
      if mItem.Name = 'CustomerList' then
      begin
        // Endet mit dem Rest "List": der ganze Name "CustList" wird ersetzt.
        Assert.AreEqual(12, mItem.TextEdit.Range.EndPos.Character, mItem.Name);
        Inc(mFound);
        mJson := TLspCompletion.ToJson([mItem], 0);
        try
          Assert.AreEqual(12, (mJson.Items[0] as TJSONObject).GetValue<Integer>('textEdit.range.end.character'),
            'Antwort des Servers');
        finally
          mJson.Free;
        end;
      end
      else if mItem.Name = 'Customers' then
      begin
        // Endet nicht mit "List": nur bis zum Cursor, "List" bleibt stehen.
        Assert.AreEqual(8, mItem.TextEdit.Range.EndPos.Character, mItem.Name);
        Inc(mFound);
        mJson := TLspCompletion.ToJson([mItem], 0);
        try
          Assert.AreEqual(8, (mJson.Items[0] as TJSONObject).GetValue<Integer>('textEdit.range.end.character'),
            'Antwort des Servers');
        finally
          mJson.Free;
        end;
      end;
    end;
    Assert.AreEqual(2, mFound, 'CustomerList und Customers vorgeschlagen');
  finally
    mRequest.Free;
    mTree.Free;
    mResolver.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionRestTests);

end.
