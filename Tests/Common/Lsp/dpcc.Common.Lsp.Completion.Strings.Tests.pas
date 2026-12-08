unit dpcc.Common.Lsp.Completion.Strings.Tests;

// Tests für die Vervollständigung in Zeichenketten (K6): Platzhalter im Formatstring (Erkennung über die Routine und
// das Argument des Formatstrings, die zum nächsten Argument passenden vorn, Zählung der Argumente wie Format), keine
// allgemeine Liste in anderen String-Literalen, der Auslöser "%" und Dateinamen in {$R}, {$I} und {$L} über die
// Abstraktion des Dateisystems (ohne Platte). Quelltexte und Server: dpcc.Common.Lsp.Completion.Strings.Fixture; in
// den getippten Texten steht "|" für den Cursor.

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.Completion.Strings,
  dpcc.Common.Lsp.Completion.Strings.Fixture;

type
  [TestFixture]
  TCompletionStringsTests = class
  private
    FServer: TStringsServer;
    /// <summary>TCompletionStrings.FormatSite an der Stelle von "|" in InBody(ATyped).</summary>
    function SiteAt(const ATyped: string; out ASite: TFormatSite): Boolean;
    /// <summary>Die ersten ACount labels der Antwort an der Stelle von "|" in InBody(ATyped).</summary>
    function BodyFirst(const ATyped: string; ACount: Integer): string;
    /// <summary>Zahl der Einträge der Antwort an der Stelle von "|" in InBody(ATyped), mit Auslöser ATrigger.
    /// </summary>
    function BodyCount(const ATyped: string; const ATrigger: string = ''): Integer;
    /// <summary>labels der Antwort an der Stelle von "|" in ATyped (im implementation-Teil).</summary>
    function LabelsAt(const ATyped: string): string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    { Platzhalter }

    /// <summary>Direkt hinter "%" im Formatstring alle Platzhalter in fester Reihenfolge, mit Beschreibung.</summary>
    [Test]
    procedure PlaceholdersBehindThePercent;
    /// <summary>Ein Eintrag ersetzt das getippte "%" bis zum Cursor durch den ganzen Platzhalter.</summary>
    [Test]
    procedure TextEditReplacesThePercent;
    /// <summary>Ist das nächste Argument eine Ganzzahl, stehen %d, %x und %u vorn, %d vorgewählt.</summary>
    [Test]
    procedure IntegerArgumentLeadsWithIntegerPlaceholders;
    /// <summary>Gleitkommazahl: %.2f zuerst; Currency: %m zuerst; auch über ein Feld (Order.Total).</summary>
    [Test]
    procedure FloatAndCurrencyArguments;
    /// <summary>string und Char: %s zuerst; Pointer: %p zuerst.</summary>
    [Test]
    procedure TextCharAndPointerArguments;
    /// <summary>Literale in der Liste: Zahl, Gleitkommazahl, String.</summary>
    [Test]
    procedure LiteralArguments;
    /// <summary>Boolean passt zu keinem Platzhalter: feste Reihenfolge, nichts vorgewählt; ohne Liste ebenso.
    /// </summary>
    [Test]
    procedure WithoutFittingTypeTheOrderStays;
    /// <summary>Welches Argument der neue Platzhalter bekäme: wie Format mit Index (%1:s), "*" und "%%"; Literale
    /// davor mit + zählen mit, eine Konstante davor macht es unbekannt.</summary>
    [Test]
    procedure ArgumentsAreCountedLikeFormat;

    { Erkennung }

    /// <summary>Format, FmtStr, Exception.CreateFmt (auch an einer unbekannten Klasse), TStringBuilder.AppendFormat,
    /// ShowMessageFmt und System.SysUtils.Format.</summary>
    [Test]
    procedure RecognizedRoutines;
    /// <summary>Nur im Argument des Formatstrings: nicht in der Liste, nicht im ersten Argument von FmtStr.</summary>
    [Test]
    procedure OnlyTheFormatArgument;
    /// <summary>Andere Aufrufe (Trim, FormatFloat, Trim im Formatargument) bringen nichts.</summary>
    [Test]
    procedure OtherCallsGiveNothing;
    /// <summary>Im gewöhnlichen Literal, fertig oder unfertig, und im Formatstring ohne "%" davor: keine Einträge.
    /// </summary>
    [Test]
    procedure PlainLiteralsGiveNothing;
    /// <summary>"%%" ist ein Prozentzeichen: dahinter nichts, hinter "%%%" die Platzhalter.</summary>
    [Test]
    procedure PercentPercentIsAPercentSign;
    /// <summary>Ein eigenes Format der Unit ist keine Formatroutine (Namensauflösung vor dem Namen).</summary>
    [Test]
    procedure OwnFormatIsNoFormatRoutine;
    /// <summary>Auslöser "%": im Formatstring die Platzhalter, außerhalb eines Strings nichts.</summary>
    [Test]
    procedure PercentTriggerOpensOnlyAtPlaceholders;
    /// <summary>Art eines Arguments je Typname.</summary>
    [Test]
    procedure ArgumentClassTable;

    { Dateinamen in Direktiven }

    /// <summary>{$R : zuerst *.dfm und *.res, dann die .res des Ordners; gelesen über Hooks.ListFiles.</summary>
    [Test]
    procedure ResourceOffersFixedFormsAndResFiles;
    /// <summary>{$RESOURCE mit Anführungszeichen, angefangenes *. und getippter Unterordner.</summary>
    [Test]
    procedure ResourceLongFormQuotesAndSubfolder;
    /// <summary>In einem Programm (.dpr) steht *.res vor *.dfm.</summary>
    [Test]
    procedure ProgramPutsResFirst;
    /// <summary>{$L und {$LINK : die .obj des Ordners.</summary>
    [Test]
    procedure LinkOffersObjectFiles;
    /// <summary>{$I : die .inc des Ordners, gelesen über Hooks.ListFiles statt von der Platte.</summary>
    [Test]
    procedure IncludeReadsTheFolderThroughTheHook;
    /// <summary>{$R+}, {$R-}, {$L+} sind Schalter; hinter einem fertigen Namen kommt nichts mehr.</summary>
    [Test]
    procedure SwitchesAreNoFileNames;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  System.JSON,
  System.Masks,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Pascal.FormatStrings,
  dpcc.Common.Pascal.FormatRoutines,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Directives;

const
  // Alle Platzhalter in der Reihenfolge ohne bekannten Typ.
  cAll = '%s %d %.2f %f %n %m %x %u %g %e %p %-10s %0:s %%';

/// <summary>Dateinamen nach TCompletionDirectives.FileItems für die Zeile ALine (Cursor am Ende) in AFileName; im
/// Ordner liegt nur App.res. "-", wenn die Stelle kein Dateiname ist.</summary>
function DirectiveNames(const AFileName, ALine: string): string;
var
  mRequest: TCompletionRequest;
  mItems: TCompletionItems;
  mItem: TCompletionItem;
begin
  Result := '-';
  mRequest := TCompletionRequest.Create(ALine, AFileName, TTextPosition.Create(0, Length(ALine)));
  try
    mRequest.ListFiles :=
      function(const AFolder, AMask: string): TArray<string>
      begin
        Result := nil;
        if MatchesMask('App.res', AMask) then
        begin
          Result := ['App.res'];
        end;
      end;
    if TCompletionDirectives.FileItems(mRequest, mItems) then
    begin
      Result := '';
      for mItem in mItems.Items do
      begin
        Result := Trim(Result + ' ' + mItem.Name);
      end;
    end;
  finally
    mRequest.Free;
  end;
end;

{ TCompletionStringsTests }

procedure TCompletionStringsTests.WarmUpFirstUse;
var
  mSite: TFormatSite;
begin
  Setup;
  try
    BodyFirst('S := Format(''%|'', [N]);', 3);
    BodyCount('S := ''|''');
    SiteAt('S := Format(''%|'', [X]);', mSite);
    LabelsAt('{$R |');
  finally
    TearDown;
  end;
end;

procedure TCompletionStringsTests.Setup;
begin
  FServer := TStringsServer.Create;
end;

procedure TCompletionStringsTests.TearDown;
begin
  FreeAndNil(FServer);
end;

function TCompletionStringsTests.SiteAt(const ATyped: string; out ASite: TFormatSite): Boolean;
var
  mTyped, mText: string;
  mLine, mCharacter: Integer;
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mRequest: TCompletionRequest;
begin
  mTyped := TStringsServer.InBody(ATyped);
  mText := TStringsServer.TextOf(mTyped);
  TStringsServer.CursorOf(mTyped, mLine, mCharacter);
  mTree := TPascalParser.Parse(mText);
  try
    mResolver := TNameResolver.Create(FServer.Index);
    try
      mRequest := TCompletionRequest.Create(mText, cMainFile, TTextPosition.Create(mLine, mCharacter));
      try
        mRequest.Tree := mTree;
        mRequest.Resolver := mResolver;
        mRequest.Index := FServer.Index;
        Result := TCompletionStrings.FormatSite(mRequest, TCompletionStrings.Routines(TFormatRoutines.Defaults),
          ASite);
      finally
        mRequest.Free;
      end;
    finally
      mResolver.Free;
    end;
  finally
    mTree.Free;
  end;
end;

function TCompletionStringsTests.BodyFirst(const ATyped: string; ACount: Integer): string;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(TStringsServer.InBody(ATyped));
  try
    Result := StringsFirstLabels(mAnswer, ACount);
  finally
    mAnswer.Free;
  end;
end;

function TCompletionStringsTests.BodyCount(const ATyped: string; const ATrigger: string): Integer;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(TStringsServer.InBody(ATyped), ATrigger);
  try
    Result := StringsItems(mAnswer).Count;
  finally
    mAnswer.Free;
  end;
end;

function TCompletionStringsTests.LabelsAt(const ATyped: string): string;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(ATyped);
  try
    Result := StringsLabels(mAnswer);
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionStringsTests.PlaceholdersBehindThePercent;
var
  mAnswer, mItem: TJSONObject;
  mIndex: Integer;
begin
  // Unfertig wie beim Tippen: ohne schließendes Hochkomma und ohne Liste.
  mAnswer := FServer.Answer(TStringsServer.InBody('S := Format(''Summe: %|'));
  try
    Assert.AreEqual(cAll, StringsLabels(mAnswer));
    for mIndex := 0 to StringsItems(mAnswer).Count - 1 do
    begin
      mItem := StringsItems(mAnswer).Items[mIndex] as TJSONObject;
      Assert.AreNotEqual('', mItem.GetValue<string>('detail', ''), 'Beschreibung');
      Assert.AreEqual(cKindConstant, mItem.GetValue<Integer>('kind', 0), 'Art');
      Assert.IsNull(mItem.GetValue('preselect'), 'ohne bekannten Typ nichts vorgewählt');
    end;
  finally
    mAnswer.Free;
  end;
  // Im fertigen Literal mitten im Text ebenso.
  Assert.AreEqual(cAll, BodyFirst('S := Format(''Summe: %| Euro'', [B]);', MaxInt));
end;

procedure TCompletionStringsTests.TextEditReplacesThePercent;
var
  mTyped: string;
  mAnswer, mItem: TJSONObject;
  mLine, mCharacter: Integer;
begin
  mTyped := TStringsServer.InBody('S := Format(''Summe: %|');
  TStringsServer.CursorOf(mTyped, mLine, mCharacter);
  mAnswer := FServer.Answer(mTyped);
  try
    mItem := StringsItem(mAnswer, '%.2f');
    Assert.IsNotNull(mItem, '%.2f');
    Assert.AreEqual('%.2f', mItem.GetValue<string>('textEdit.newText', ''), 'eingesetzt');
    Assert.AreEqual(mLine, mItem.GetValue<Integer>('textEdit.range.start.line', -1), 'Zeile');
    Assert.AreEqual(mCharacter - 1, mItem.GetValue<Integer>('textEdit.range.start.character', -1), 'ab dem %');
    Assert.AreEqual(mCharacter, mItem.GetValue<Integer>('textEdit.range.end.character', -1), 'bis zum Cursor');
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionStringsTests.IntegerArgumentLeadsWithIntegerPlaceholders;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(TStringsServer.InBody('S := Format(''Anzahl: %|'', [N]);'));
  try
    Assert.AreEqual('%d %x %u %s', StringsFirstLabels(mAnswer, 4));
    Assert.AreEqual(14, StringsItems(mAnswer).Count, 'alle Platzhalter bleiben');
    Assert.IsTrue(StringsItem(mAnswer, '%d').GetValue<Boolean>('preselect', False), '%d vorgewählt');
    Assert.IsNull(StringsItem(mAnswer, '%x').GetValue('preselect'), 'nur der erste');
  finally
    mAnswer.Free;
  end;
  // Das zweite Argument zählt hinter dem ersten Platzhalter.
  Assert.AreEqual('%d %x %u', BodyFirst('S := Format(''%s: %|'', [S, N]);', 3));
end;

procedure TCompletionStringsTests.FloatAndCurrencyArguments;
begin
  Assert.AreEqual('%.2f %f %n %m %g %e %s', BodyFirst('S := Format(''%d Stück zu %|'', [N, X]);', 7));
  Assert.AreEqual('%m %.2f %f %n %g %e', BodyFirst('S := Format(''Preis %|'', [P]);', 6), 'Currency');
  Assert.AreEqual('%.2f', BodyFirst('S := Format(''%|'', [Order.Total]);', 1), 'Feld');
end;

procedure TCompletionStringsTests.TextCharAndPointerArguments;
begin
  Assert.AreEqual('%s %-10s %0:s %d', BodyFirst('S := Format(''Name: %|'', [S]);', 4));
  Assert.AreEqual('%s %-10s %0:s', BodyFirst('S := Format(''%|'', [C]);', 3), 'Char');
  Assert.AreEqual('%p %s', BodyFirst('S := Format(''%|'', [Q]);', 2), 'Pointer');
  Assert.AreEqual('%s', BodyFirst('S := Format(''%|'', [Order.Name]);', 1), 'Feld');
end;

procedure TCompletionStringsTests.LiteralArguments;
begin
  Assert.AreEqual('%d', BodyFirst('S := Format(''%|'', [42]);', 1), 'Zahl');
  Assert.AreEqual('%.2f', BodyFirst('S := Format(''%|'', [1.5]);', 1), 'Gleitkommazahl');
  Assert.AreEqual('%s', BodyFirst('S := Format(''%|'', [''abc'']);', 1), 'String');
end;

procedure TCompletionStringsTests.WithoutFittingTypeTheOrderStays;
begin
  Assert.AreEqual(cAll, BodyFirst('S := Format(''%|'', [B]);', MaxInt), 'Boolean');
  Assert.AreEqual(cAll, BodyFirst('S := Format(''%|'', [Order]);', MaxInt), 'Objekt');
  Assert.AreEqual(cAll, BodyFirst('S := Format(''%d %|'', [N]);', MaxInt), 'kein Eintrag für das Argument');
  Assert.AreEqual(cAll, BodyFirst('S := Format(''%|'', []);', MaxInt), 'leere Liste');
end;

procedure TCompletionStringsTests.ArgumentsAreCountedLikeFormat;

  procedure Check(const ATyped: string; AArgument: Integer; const AType: string);
  var
    mSite: TFormatSite;
  begin
    Assert.IsTrue(SiteAt(ATyped, mSite), ATyped);
    Assert.AreEqual(AArgument, mSite.Argument, ATyped + ': Argument');
    Assert.AreEqual(AType, mSite.ArgumentType, ATyped + ': Typ');
  end;

begin
  Check('S := Format(''%|'', [N]);', 0, 'Integer');
  Check('S := Format(''%d %s %|'', [N, S, X]);', 2, 'Double');
  Check('S := Format(''%1:s %|'', [N, S, X]);', 2, 'Double');
  Check('S := Format(''%*d %|'', [N, N, S]);', 2, 'string');
  Check('S := Format(''%% %|'', [N]);', 0, 'Integer');
  Check('S := Format(''%d'' + '' %|'', [N, S]);', 1, 'string');
  Check('S := Format(''%*:d %|'', [N]);', -1, '');
  Check('S := Format(Order.Name + '' %|'', [N]);', -1, '');
  Check('S := Format(''%|', 0, '');
end;

procedure TCompletionStringsTests.RecognizedRoutines;

  procedure Check(const ATyped, ARoutine: string);
  var
    mSite: TFormatSite;
  begin
    Assert.IsTrue(SiteAt(ATyped, mSite), ATyped);
    Assert.AreEqual(ARoutine, mSite.Routine, ATyped);
    Assert.AreEqual(14, BodyCount(ATyped), ATyped + ': Antwort des Servers');
  end;

begin
  Check('S := Format(''%|'', [N]);', 'System.SysUtils.Format');
  Check('S := System.SysUtils.Format(''%|'', [N]);', 'System.SysUtils.Format');
  Check('FmtStr(S, ''Wert %|'', [N]);', 'System.SysUtils.FmtStr');
  Check('raise Exception.CreateFmt(''Fehler %|'', [N]);', 'System.SysUtils.Exception.CreateFmt');
  Check('raise EImport.CreateFmt(''Fehler %|'', [N]);', 'System.SysUtils.Exception.CreateFmt');
  Check('Builder.AppendFormat(''%|'', [N]);', 'System.SysUtils.TStringBuilder.AppendFormat');
  Check('ShowMessageFmt(''%|'', [N]);', 'Vcl.Dialogs.ShowMessageFmt');
end;

procedure TCompletionStringsTests.OnlyTheFormatArgument;
var
  mSite: TFormatSite;
begin
  Assert.IsFalse(SiteAt('S := Format(''%s'', [''%|'']);', mSite), 'in der Liste');
  Assert.AreEqual(0, BodyCount('S := Format(''%s'', [''%|'']);'), 'in der Liste: nichts');
  Assert.IsFalse(SiteAt('FmtStr(''%|', mSite), 'erstes Argument von FmtStr');
end;

procedure TCompletionStringsTests.OtherCallsGiveNothing;
begin
  Assert.AreEqual(0, BodyCount('S := Trim(''%|'');'), 'Trim');
  Assert.AreEqual(0, BodyCount('S := Format(Trim(''%|''), [N]);'), 'Trim im Formatargument');
  Assert.AreEqual(0, BodyCount('S := FormatFloat(''%|'', X);'), 'FormatFloat');
end;

procedure TCompletionStringsTests.PlainLiteralsGiveNothing;
begin
  Assert.AreEqual(0, BodyCount('S := ''abc|'';'), 'fertiges Literal');
  Assert.AreEqual(0, BodyCount('S := ''|'), 'direkt hinter dem Hochkomma, unfertig');
  Assert.AreEqual(0, BodyCount('S := ''Sum|'), 'unfertig mit Text');
  Assert.AreEqual(0, BodyCount('S := Format(''Summe|'), 'Formatstring ohne % davor');
  Assert.AreEqual(0, BodyCount('S := Format(''%d|'', [N]);'), 'hinter einem fertigen Platzhalter');
end;

procedure TCompletionStringsTests.PercentPercentIsAPercentSign;
begin
  Assert.AreEqual(0, BodyCount('S := Format(''100%%|'), '%%');
  Assert.AreEqual(14, BodyCount('S := Format(''100%%%|'), '%%%');
end;

procedure TCompletionStringsTests.OwnFormatIsNoFormatRoutine;
const
  cOwnFormat =
    'function Format(const AText: string): string;' + cBreak +
    'begin' + cBreak +
    '  Result := AText;' + cBreak +
    'end;' + cBreak +
    cBreak;
var
  mAnswer: TJSONObject;
begin
  mAnswer := FServer.Answer(cOwnFormat + TStringsServer.InBody('S := Format(''%|'');'));
  try
    Assert.AreEqual(0, StringsItems(mAnswer).Count, StringsLabels(mAnswer));
  finally
    mAnswer.Free;
  end;
end;

procedure TCompletionStringsTests.PercentTriggerOpensOnlyAtPlaceholders;
begin
  Assert.AreEqual(14, BodyCount('S := Format(''%|', '%'), 'im Formatstring');
  Assert.AreEqual(0, BodyCount('N := %|', '%'), 'Binärzahl');
  Assert.AreEqual(0, BodyCount('S := ''100%|', '%'), 'gewöhnliches Literal');
end;

procedure TCompletionStringsTests.ArgumentClassTable;

  procedure Check(const ATypeName: string; AClass: TFormatArgumentClass);
  begin
    Assert.AreEqual(Ord(AClass), Ord(TCompletionStrings.ArgumentClass(ATypeName)), ATypeName);
  end;

begin
  Check('Integer', TFormatArgumentClass.Integer_);
  Check('int64', TFormatArgumentClass.Integer_);
  Check('Cardinal', TFormatArgumentClass.Integer_);
  Check('Double', TFormatArgumentClass.Float);
  Check('Currency', TFormatArgumentClass.Float);
  Check('TDateTime', TFormatArgumentClass.Float);
  Check('string', TFormatArgumentClass.Text);
  Check('PChar', TFormatArgumentClass.Text);
  Check('Char', TFormatArgumentClass.Character);
  Check('Boolean', TFormatArgumentClass.Bool);
  Check('Variant', TFormatArgumentClass.Variant_);
  Check('Pointer', TFormatArgumentClass.Pointer_);
  Check('TOrder', TFormatArgumentClass.Unknown);
end;

procedure TCompletionStringsTests.ResourceOffersFixedFormsAndResFiles;
var
  mAnswer, mItem: TJSONObject;
begin
  mAnswer := FServer.Answer('{$R |');
  try
    Assert.AreEqual('*.dfm *.res App.res Icons.res', StringsLabels(mAnswer));
    mItem := StringsItem(mAnswer, 'App.res');
    Assert.AreEqual(4, mItem.GetValue<Integer>('textEdit.range.start.character', -1), 'ab dem Namen');
    Assert.AreEqual('App.res', mItem.GetValue<string>('textEdit.newText', ''), 'eingesetzt');
    Assert.AreEqual('*.dfm', StringsItem(mAnswer, '*.dfm').GetValue<string>('textEdit.newText', ''));
    Assert.AreNotEqual('', StringsItem(mAnswer, '*.dfm').GetValue<string>('detail', ''), 'Beschreibung');
  finally
    mAnswer.Free;
  end;
  Assert.IsTrue(FServer.Listed.Contains(LowerCase(cMainFolder) + '|*.res'), 'über Hooks.ListFiles');
end;

procedure TCompletionStringsTests.ResourceLongFormQuotesAndSubfolder;
begin
  Assert.AreEqual('*.dfm *.res App.res Icons.res', LabelsAt('{$RESOURCE ''|'), 'Langform mit Anführungszeichen');
  Assert.AreEqual('*.dfm *.res App.res Icons.res', LabelsAt('{$R *.|'), 'angefangene feste Form');
  Assert.AreEqual('res\Extra.res', LabelsAt('{$R res\|'), 'Unterordner, ohne feste Formen');
end;

procedure TCompletionStringsTests.ProgramPutsResFirst;
begin
  Assert.AreEqual('*.res *.dfm App.res', DirectiveNames('C:\P\App.dpr', '{$R '), 'Programm');
  Assert.AreEqual('*.res *.dfm App.res', DirectiveNames('C:\P\Pkg.dpk', '{$R '), 'Package');
  Assert.AreEqual('*.dfm *.res App.res', DirectiveNames('C:\P\uMain.pas', '{$R '), 'Unit');
end;

procedure TCompletionStringsTests.LinkOffersObjectFiles;
begin
  Assert.AreEqual('Vendor.obj', LabelsAt('{$L |'));
  Assert.AreEqual('Vendor.obj', LabelsAt('{$LINK |'));
  Assert.IsTrue(FServer.Listed.Contains(LowerCase(cMainFolder) + '|*.obj'), 'über Hooks.ListFiles');
end;

procedure TCompletionStringsTests.IncludeReadsTheFolderThroughTheHook;
begin
  Assert.AreEqual('Shared.inc', LabelsAt('{$I |'));
  Assert.AreEqual('Shared.inc', LabelsAt('{$INCLUDE |'));
  Assert.IsTrue(FServer.Listed.Contains(LowerCase(cMainFolder) + '|*.inc'), 'über Hooks.ListFiles');
end;

procedure TCompletionStringsTests.SwitchesAreNoFileNames;
begin
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$R+'), '{$R+');
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$R-'), '{$R-');
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$L+'), '{$L+');
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$RANGECHECKS '), '{$RANGECHECKS');
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$R App.res '), 'hinter dem Namen');
  Assert.AreEqual('-', DirectiveNames(cMainFile, '{$R App.res} {$'), 'Direktive geschlossen');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionStringsTests);

end.
