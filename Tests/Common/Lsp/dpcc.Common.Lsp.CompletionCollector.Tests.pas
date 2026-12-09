unit dpcc.Common.Lsp.CompletionCollector.Tests;

// Sammler der Vervollständigung: kein geteilter Zustand zwischen
// Einträgen, Strafpunkte legen die Gruppen fest, Staffelung und Unvollständigkeit; Typkonvertierung (#490);
// gebräuchliche Grundtypen an Typ-Stellen (TCompletionCommonTypes); Reihenfolge in Anweisungen (Schlüsselwort der
// Stelle, eigener Bereich, Schreibweise).

interface

uses
  DUnitX.TestFramework,
  dpcc.Common.Lsp.CompletionRequest;

type
  [TestFixture]
  TCompletionCollectorTests = class
  private
    function ScopeContext(const APrefix: string): TCompletionContext;
  public
    [Test]
    procedure AddKeepsNoStateBetweenCalls;
    [Test]
    procedure PenaltiesOrderGroups;
    [Test]
    procedure AddRejectsWhatDoesNotMatch;
    [Test]
    procedure SendStageHandsOverAndFinishKeepsRest;
    [Test]
    procedure FinishMarksShortScopePrefixIncomplete;
    [Test]
    procedure TypeFitsFamiliesAndDescent;
    [Test]
    procedure ScopeOnlyInScopeContext;
    [Test]
    procedure TypeConversionPairs;
    [Test]
    procedure ConversionStandsBeforeOriginal;
    /// <summary>Tabelle der gebräuchlichen Grundtypen: Reihenfolge ist der Rang, ohne Groß-/Kleinschreibung;
    /// seltene Grundtypen stehen nicht darin.</summary>
    [Test]
    procedure CommonTypesTableGivesTheRank;
    /// <summary>Der Vorrang gilt nach ":" einer Typ-Stelle und bei Typargumenten, nicht in Ausdrücken, nach "is",
    /// in Attributklammern und bei Exception-Klassen.</summary>
    [Test]
    procedure CommonTypesOnlyAtTypePositions;
    /// <summary>Erst der Treffer (Anfang vor Mitte), dann der Rang; die übrigen behalten ihre Reihenfolge, ein
    /// eigener Typ bleibt vor einem seltenen Grundtyp; ohne Getipptes die Tabelle vorn; nichts kommt dazu.</summary>
    [Test]
    procedure CommonTypesLeadEqualMatches;
    /// <summary>Der Sammler ordnet so an einer Typ-Stelle; im Ausdruck bleibt kürzer vor länger.</summary>
    [Test]
    procedure CollectorOrdersCommonTypesAtTypePositions;
    /// <summary>Der Rang steht unter data.commonType, sonst kein Feld.</summary>
    [Test]
    procedure CommonTypeIsWrittenToData;
    /// <summary>In Anweisungen ordnet der Sammler wie die Vorauswahl des Plugins: ein Schlüsselwort, das an der
    /// Stelle folgt (LeadWords), trägt Preselect und steht vor allem, auch vor dem genauen Treffer; ab zwei Zeichen
    /// ein Schlüsselwort gleicher Schreibweise vor Namen, die nur ohne sie so beginnen; ein Name, der mit dem
    /// Getippten beginnt, vor einem Schlüsselwort, das nur unscharf passt. Außerhalb von Anweisungen wie bisher.
    /// </summary>
    [Test]
    procedure StatementOrderLeadsWithTheKeywordOfThePlace;
    /// <summary>In Anweisungen stehen Namen des eigenen Bereichs vor gleich beginnenden aus anderen Units ("Co":
    /// die lokale Count vor Cos); bei einem Buchstaben entscheidet die Schreibweise nicht ("t": Tag vor test).
    /// </summary>
    [Test]
    procedure StatementOrderPutsOwnNamesBeforeOtherUnits;
    /// <summary>Bei erwartetem Boolean passt not, wenn es mit dem Getippten beginnt; nil passt nicht.</summary>
    [Test]
    procedure NotFitsAnExpectedBoolean;
  end;

implementation

uses
  dpcc.Common.Lsp.Completion.Lists,
  System.SysUtils,
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Extractor,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.CompletionCollector;

function TCompletionCollectorTests.ScopeContext(const APrefix: string): TCompletionContext;
begin
  Result := Default(TCompletionContext);
  Result.Kind := TCompletionContextKind.Scope;
  Result.Prefix := APrefix;
end;

function Joined(const AItems: TArray<TCompletionItem>): string;
var
  Item: TCompletionItem;
begin
  Result := '';
  for Item in AItems do
  begin
    Result := Result + ' ' + Item.Name;
  end;
  Result := Result.Trim;
end;

procedure TCompletionCollectorTests.AddKeepsNoStateBetweenCalls;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Import: TResolvedSymbol;
  Items: TArray<TCompletionItem>;
  Incomplete: Boolean;
begin
  Request := TCompletionRequest.Create('', 'C:\P\Haupt.pas', TTextPosition.Create(0, 0));
  Collector := TCompletionCollector.Create(Request, ScopeContext(''), '', nil);
  try
    Import := Default(TResolvedSymbol);
    Import.Name := 'ShowMessage';
    Import.MaxArgs := 1;
    Import.FileName := 'C:\Lib\Dialogs.pas';
    Import.SelectionRange.StartPos := TTextPosition.Create(7, 2);
    Assert.IsTrue(Collector.Add('ShowMessage', 'Dialogs (uses ergänzen)', cKindFunction, cPenaltyLibraryImport, Import,
      [TRuleEdit.Create(TTextRange.Create(TTextPosition.Create(2, 0), TTextPosition.Create(2, 0)), 'Dialogs, ')]));
    Assert.IsTrue(Collector.Add('begin', '', cKindKeyword, cPenaltyKeyword, Default(TResolvedSymbol)));
    Items := Collector.Finish(Incomplete);
    Assert.AreEqual('begin ShowMessage', Joined(Items));
    // Das Schlüsselwort erbt nichts vom Import davor.
    Assert.AreEqual(0, Integer(Length(Items[0].AdditionalEdits)));
    Assert.AreEqual('', Items[0].SourceFile);
    Assert.IsFalse(Items[0].HasParameters);
    Assert.AreEqual(0, Items[0].Scope);
    Assert.AreEqual(1, Integer(Length(Items[1].AdditionalEdits)));
    Assert.AreEqual('C:\Lib\Dialogs.pas', Items[1].SourceFile);
    Assert.AreEqual(7, Items[1].SourcePosition.Line);
    Assert.IsTrue(Items[1].HasParameters);
  finally
    Collector.Free;
    Request.Free;
  end;
end;

procedure TCompletionCollectorTests.PenaltiesOrderGroups;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Incomplete: Boolean;
begin
  // Nur nach dem Anfang: alle Namen haben dieselbe Punktzahl, es entscheiden die Strafen.
  Request := TCompletionRequest.Create('', 'C:\P\Haupt.pas', TTextPosition.Create(0, 0));
  Request.Matching := TCompletionMatching.Prefix;
  Collector := TCompletionCollector.Create(Request, ScopeContext('We'), '', nil);
  try
    Collector.Add('WertU', '', cKindVariable, cPenaltyUnavailable, Default(TResolvedSymbol));
    Collector.Add('WertB', '', cKindVariable, cPenaltyLibraryImport, Default(TResolvedSymbol));
    Collector.Add('WertP', '', cKindVariable, cPenaltyProjectImport, Default(TResolvedSymbol));
    Collector.Add('WertK', '', cKindKeyword, cPenaltyKeyword, Default(TResolvedSymbol));
    Collector.Add('WertE', '', cKindVariable, Default(TResolvedSymbol));
    Assert.AreEqual('WertE WertK WertP WertB WertU', Joined(Collector.Finish(Incomplete)));
  finally
    Collector.Free;
    Request.Free;
  end;
end;

procedure TCompletionCollectorTests.AddRejectsWhatDoesNotMatch;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Incomplete: Boolean;
  Items: TArray<TCompletionItem>;
begin
  Request := TCompletionRequest.Create('', '', TTextPosition.Create(0, 0));
  Collector := TCompletionCollector.Create(Request, ScopeContext('zae'), '', nil);
  try
    Assert.IsFalse(Collector.Add('Rechne', '', cKindFunction, Default(TResolvedSymbol)));
    // Unscharf: Teilwort trifft, filterText ist das Getippte.
    Assert.IsTrue(Collector.Add('Zaehler', '', cKindField, Default(TResolvedSymbol)));
    Items := Collector.Finish(Incomplete);
    Assert.AreEqual('Zaehler', Joined(Items));
    Assert.AreEqual('', Items[0].FilterText, 'Anfang passt ohne Rücksicht auf Groß/klein');
  finally
    Collector.Free;
    Request.Free;
  end;
end;

procedure TCompletionCollectorTests.SendStageHandsOverAndFinishKeepsRest;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Incomplete: Boolean;
  Sent: TArray<TCompletionItem>;
begin
  Sent := nil;
  Request := TCompletionRequest.Create('', '', TTextPosition.Create(0, 0));
  Collector := TCompletionCollector.Create(Request, ScopeContext(''), '',
    procedure(const AItems: TArray<TCompletionItem>)
    begin
      Sent := Sent + AItems;
    end);
  try
    Collector.Add('Lokal', '', cKindVariable, Default(TResolvedSymbol));
    Collector.Add('Feld', '', cKindField, Default(TResolvedSymbol));
    Collector.SendStage;
    Assert.AreEqual('Lokal Feld', Joined(Sent));
    // Leere Stufe: nichts gesendet.
    Collector.SendStage;
    Assert.AreEqual(2, Integer(Length(Sent)));
    Collector.Add('Global', '', cKindVariable, Default(TResolvedSymbol));
    Assert.AreEqual('Global', Joined(Collector.Finish(Incomplete)));
  finally
    Collector.Free;
    Request.Free;
  end;
end;

procedure TCompletionCollectorTests.FinishMarksShortScopePrefixIncomplete;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Context: TCompletionContext;
  Incomplete: Boolean;
begin
  Request := TCompletionRequest.Create('', '', TTextPosition.Create(0, 0));
  try
    // Ein Zeichen im Gültigkeitsbereich: Importe fehlen noch.
    Collector := TCompletionCollector.Create(Request, ScopeContext('W'), '', nil);
    try
      Collector.Finish(Incomplete);
      Assert.IsTrue(Incomplete);
    finally
      Collector.Free;
    end;
    Collector := TCompletionCollector.Create(Request, ScopeContext('We'), '', nil);
    try
      Collector.Finish(Incomplete);
      Assert.IsFalse(Incomplete);
    finally
      Collector.Free;
    end;
    // Nach einem Punkt kommen keine Importe dazu.
    Context := ScopeContext('');
    Context.Kind := TCompletionContextKind.Member;
    Collector := TCompletionCollector.Create(Request, Context, '', nil);
    try
      Collector.Finish(Incomplete);
      Assert.IsFalse(Incomplete);
    finally
      Collector.Free;
    end;
  finally
    Request.Free;
  end;
end;

procedure TCompletionCollectorTests.TypeFitsFamiliesAndDescent;
var
  CheckDescent: Boolean;
begin
  Assert.IsTrue(TypeFits('Integer', 'Double', CheckDescent));
  Assert.IsTrue(TypeFits('Char', 'string', CheckDescent));
  Assert.IsTrue(TypeFits('System.Classes.TStrings', 'TStrings', CheckDescent));
  Assert.IsFalse(TypeFits('Double', 'Integer', CheckDescent));
  Assert.IsFalse(CheckDescent);
  Assert.IsFalse(TypeFits('TButton', 'TControl', CheckDescent));
  Assert.IsTrue(CheckDescent, 'Klassen klärt die Namensauflösung');
end;

procedure TCompletionCollectorTests.ScopeOnlyInScopeContext;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Context: TCompletionContext;
  Symbol: TResolvedSymbol;
  Items: TArray<TCompletionItem>;
  Incomplete: Boolean;
begin
  Symbol := Default(TResolvedSymbol);
  Symbol.Name := 'Rechne';
  Symbol.UnitName := 'Werkzeug';
  Request := TCompletionRequest.Create('', '', TTextPosition.Create(0, 0));
  try
    Collector := TCompletionCollector.Create(Request, ScopeContext(''), '', nil);
    try
      Collector.Add('Rechne', 'Werkzeug', cKindFunction, Symbol);
      Items := Collector.Finish(Incomplete);
      Assert.AreEqual(5, Items[0].Scope);
      Assert.AreEqual('Werkzeug', Items[0].UnitName);
    finally
      Collector.Free;
    end;
    Context := ScopeContext('');
    Context.Kind := TCompletionContextKind.Member;
    Collector := TCompletionCollector.Create(Request, Context, '', nil);
    try
      Collector.Add('Rechne', 'Werkzeug', cKindFunction, Symbol);
      Items := Collector.Finish(Incomplete);
      Assert.AreEqual(0, Items[0].Scope);
      Assert.AreEqual('', Items[0].UnitName);
    finally
      Collector.Free;
    end;
  finally
    Request.Free;
  end;
end;

function Converted(const AActual, AExpected: string; AHelper: Boolean): string;
var
  Conversion: TTypeConversion;
begin
  Result := '-';
  if TypeConversion(AActual, AExpected, '', 'X', AHelper, Conversion) then
  begin
    if Conversion.Lossy then
    begin
      Result := 'lossy';
    end
    else
    begin
      Result := Conversion.Text + ' | ' + string.Join(',', Conversion.Units);
    end;
  end;
end;

procedure TCompletionCollectorTests.TypeConversionPairs;
var
  Conversion: TTypeConversion;
begin
  // Tabelle aus #490, Funktions- und Helper-Stil.
  Assert.AreEqual('IntToStr(X) | System.SysUtils', Converted('Integer', 'string', False));
  Assert.AreEqual('X.ToString | System.SysUtils', Converted('Int64', 'string', True));
  Assert.AreEqual('StrToInt(X) | System.SysUtils', Converted('string', 'Integer', False));
  Assert.AreEqual('X.ToInteger | System.SysUtils', Converted('string', 'Integer', True));
  Assert.AreEqual('X.ToInt64 | System.SysUtils', Converted('string', 'Int64', True));
  Assert.AreEqual('FloatToStr(X) | System.SysUtils', Converted('Currency', 'string', False));
  Assert.AreEqual('X.ToString | System.SysUtils', Converted('Double', 'string', True));
  Assert.AreEqual('StrToFloat(X) | System.SysUtils', Converted('string', 'Double', False));
  Assert.AreEqual('X.ToDouble | System.SysUtils', Converted('string', 'Double', True));
  Assert.AreEqual('BoolToStr(X, True) | System.SysUtils', Converted('Boolean', 'string', False));
  Assert.AreEqual('X.ToString(TUseBoolStrs.True) | System.SysUtils', Converted('Boolean', 'string', True));
  // TDateTime und Aufzählung haben keinen Helper: immer die Funktion.
  Assert.AreEqual('DateTimeToStr(X) | System.SysUtils', Converted('TDateTime', 'string', True));
  Assert.IsTrue(TypeConversion('', 'string', 'TFarbe', 'X', True, Conversion));
  Assert.AreEqual('GetEnumName(TypeInfo(TFarbe), Ord(X))', Conversion.Text);
  Assert.AreEqual('System.TypInfo', string.Join(',', Conversion.Units));
  // Verlustbehaftet nur als Hinweis; Passendes und Unbekanntes ohne Umwandlung.
  Assert.AreEqual('lossy', Converted('Double', 'Integer', True));
  Assert.AreEqual('-', Converted('Integer', 'Double', True));
  Assert.AreEqual('-', Converted('string', 'string', True));
  Assert.AreEqual('-', Converted('TKunde', 'string', True));
end;

procedure TCompletionCollectorTests.ConversionStandsBeforeOriginal;
const
  FileName = 'C:\P\Haupt.pas';
  Head =
    'unit Haupt;'#10 +
    'interface'#10 +
    'uses'#10 +
    '  System.Classes;'#10 +
    'type'#10 +
    '  TFarbe = (Rot, Gruen);'#10 +
    '  TListe = class'#10 +
    '    Count: Integer;'#10 +
    '    Preis: Double;'#10 +
    '    Farbe: TFarbe;'#10 +
    '  end;'#10 +
    '  TCaption = type string;'#10 +
    '  TLabel = class'#10 +
    '    Caption: TCaption;'#10 +
    '  end;'#10 +
    'implementation'#10 +
    'procedure Run;'#10 +
    'var'#10 +
    '  Lines: TListe;'#10 +
    '  lblCount: TLabel;'#10 +
    '  I: Integer;'#10 +
    'begin'#10 +
    '  ';
  Tail = #10'end;'#10'end.'#10;

  function Items(const ALine: string; AStyle: TCompletionTypeConversion): TArray<TCompletionItem>;
  var
    Index: ISymbolIndex;
    Text: string;
    Tree: TSyntaxTree;
    Resolver: TNameResolver;
    Request: TCompletionRequest;
    Settings: TCompletionSettings;
    Postfix: TPostfixOptions;
  begin
    Text := Head + ALine + Tail;
    Index := TSymbolIndex.Create;
    Index.AddUnit(TIndexExtractor.ExtractText(Text, FileName, nil));
    Tree := TPascalParser.Parse(Text);
    Resolver := TNameResolver.Create(Index);
    Request := TCompletionRequest.Create(Text, FileName, TTextPosition.Create(22, 2 + Length(ALine)));
    try
      Request.Tree := Tree;
      Request.Resolver := Resolver;
      Request.Index := Index;
      Request.Matching := TCompletionMatching.Prefix;
      Settings := TCompletionSettings.Default;
      Settings.TypeConversion := AStyle;
      Request.Settings := Settings;
      Postfix := TPostfixOptions.Default;
      Postfix.Enabled := False;
      Result := TCompletionLists.Collect(Request, Postfix, nil).Items;
    finally
      Request.Free;
      Resolver.Free;
      Tree.Free;
    end;
  end;

var
  List: TArray<TCompletionItem>;
begin
  // Aus #490: "lblCount.Caption := Lines.Cou" zeigt Count.ToString mit "→ string" vor Count.
  List := Items('lblCount.Caption := Lines.Cou', TCompletionTypeConversion.Helper);
  Assert.AreEqual('Count.ToString Count', Joined(List));
  Assert.AreEqual('TCaption', List[0].Conversion);
  Assert.AreEqual('Count', List[0].ConvertFrom);
  Assert.AreEqual('Count', List[0].FilterText);
  Assert.IsTrue(List[0].HasTextEdit);
  Assert.AreEqual('Lines.Count.ToString', List[0].TextEdit.NewText);
  Assert.AreEqual(22, List[0].TextEdit.Range.StartPos.Line);
  Assert.AreEqual(22, List[0].TextEdit.Range.StartPos.Character);
  Assert.AreEqual(31, List[0].TextEdit.Range.EndPos.Character);
  Assert.AreEqual(1, Integer(Length(List[0].AdditionalEdits)), 'System.SysUtils ins uses');
  Assert.AreEqual('', List[1].Conversion);
  Assert.IsFalse(List[1].HasTextEdit);
  // Funktionsstil setzt die ganze Kette ein.
  List := Items('lblCount.Caption := Lines.Cou', TCompletionTypeConversion.Function_);
  Assert.AreEqual('IntToStr(Count) Count', Joined(List));
  Assert.AreEqual('IntToStr(Lines.Count)', List[0].TextEdit.NewText);
  // Aufzählung nach string mit System.TypInfo.
  List := Items('lblCount.Caption := Lines.Far', TCompletionTypeConversion.Helper);
  Assert.AreEqual('GetEnumName(TypeInfo(TFarbe), Ord(Lines.Farbe))', List[0].TextEdit.NewText);
  // Gleitkomma nach Ganzzahl: kein Eintrag, nur der Hinweis am Original.
  List := Items('I := Lines.Pre', TCompletionTypeConversion.Helper);
  Assert.AreEqual('Preis', Joined(List));
  Assert.AreEqual('Double', List[0].Lossy);
  // Aus: nichts dazu.
  List := Items('lblCount.Caption := Lines.Cou', TCompletionTypeConversion.Off);
  Assert.AreEqual('Count', Joined(List));
  Assert.AreEqual('', List[0].Lossy);
end;

/// <summary>Einträge mit den Namen ANames in dieser Reihenfolge; AFits: die ersten so viele passen zum erwarteten
/// Typ.</summary>
function NamedItems(const ANames: array of string; AFits: Integer = 0): TArray<TCompletionItem>;
var
  Index: Integer;
begin
  SetLength(Result, Length(ANames));
  for Index := 0 to High(ANames) do
  begin
    Result[Index] := Default(TCompletionItem);
    Result[Index].Name := ANames[Index];
    Result[Index].Fits := Index < AFits;
    if AFits > 0 then
    begin
      Result[Index].Expected := 'TFarbe';
    end;
  end;
end;

/// <summary>Stelle des Typs nach ":" (AColon) bzw. ohne beides im Gültigkeitsbereich.</summary>
function TypeContext(const APrefix: string; AColon, AGeneric: Boolean): TCompletionContext;
begin
  Result := Default(TCompletionContext);
  Result.Kind := TCompletionContextKind.Scope;
  Result.Prefix := APrefix;
  Result.Filter := TCompletionFilter.Types;
  Result.TypeKeywords := AColon;
  Result.Generic := AGeneric;
end;

procedure TCompletionCollectorTests.CommonTypesTableGivesTheRank;
begin
  Assert.AreEqual('Integer string Boolean Double TObject Int64 Cardinal Byte Char TDateTime Currency Single Word ' +
    'Extended Variant Pointer NativeInt UInt64', string.Join(' ', TCompletionCommonTypes.cNames));
  Assert.AreEqual(1, TCompletionCommonTypes.RankOf('Integer'));
  Assert.AreEqual(2, TCompletionCommonTypes.RankOf('STRING'), 'ohne Groß-/Kleinschreibung');
  Assert.AreEqual(18, TCompletionCommonTypes.RankOf('UInt64'));
  Assert.AreEqual(0, TCompletionCommonTypes.RankOf('BOOL'), 'selten');
  Assert.AreEqual(0, TCompletionCommonTypes.RankOf('ShortInt'), 'selten');
  Assert.AreEqual(0, TCompletionCommonTypes.RankOf('TCustomer'));
end;

procedure TCompletionCollectorTests.CommonTypesOnlyAtTypePositions;
var
  Context: TCompletionContext;
begin
  Assert.IsTrue(TCompletionCommonTypes.Applies(TypeContext('Int', True, False)), 'nach ":"');
  Assert.IsTrue(TCompletionCommonTypes.Applies(TypeContext('Int', False, True)), 'Typargument');
  Assert.IsFalse(TCompletionCommonTypes.Applies(ScopeContext('Int')), 'Ausdruck');
  Assert.IsFalse(TCompletionCommonTypes.Applies(TypeContext('Int', False, False)), 'nach "is", "as", "class("');
  Context := TypeContext('E', True, False);
  Context.Exceptions := True;
  Assert.IsFalse(TCompletionCommonTypes.Applies(Context), '"on E: "');
  Context := TypeContext('T', False, False);
  Context.Attribute := True;
  Assert.IsFalse(TCompletionCommonTypes.Applies(Context), 'Attributklammer');
  Context := TypeContext('Int', True, False);
  Context.Kind := TCompletionContextKind.Member;
  Assert.IsFalse(TCompletionCommonTypes.Applies(Context), 'nach einem Punkt');
end;

procedure TCompletionCollectorTests.CommonTypesLeadEqualMatches;
var
  Items: TArray<TCompletionItem>;
begin
  // "Int": Anfang vor Mitte (UInt64), darin der Rang (Integer vor Int64), dann die übrigen wie geliefert.
  Items := TCompletionCommonTypes.Order(NamedItems(['UInt64', 'Int8', 'Int64', 'IntRange', 'Integer']), 'Int');
  Assert.AreEqual('Integer Int64 Int8 IntRange UInt64', Joined(Items));
  Assert.AreEqual(1, Items[0].CommonType);
  Assert.AreEqual(6, Items[1].CommonType);
  Assert.AreEqual(0, Items[2].CommonType, 'Int8 ist selten');
  Assert.AreEqual(0, Items[3].CommonType);
  Assert.AreEqual(18, Items[4].CommonType);
  // Der bessere Treffer bleibt vorn: genau getippt.
  Assert.AreEqual('Int Integer', Joined(TCompletionCommonTypes.Order(NamedItems(['Int', 'Integer']), 'Int')));
  // "Bo": Boolean vor BOOL.
  Assert.AreEqual('Boolean BOOL', Joined(TCompletionCommonTypes.Order(NamedItems(['BOOL', 'Boolean']), 'Bo')));
  // Ohne Getipptes die Tabelle vorn; der eigene Typ bleibt vor den seltenen Grundtypen.
  Items := TCompletionCommonTypes.Order(NamedItems(['TCustomer', 'AnsiString', 'Boolean', 'ShortInt', 'string',
    'Integer']), '');
  Assert.AreEqual('Integer string Boolean TCustomer AnsiString ShortInt', Joined(Items));
  // "T": TObject und TDateTime vor dem eigenen Typ; der folgt wie bisher.
  Assert.AreEqual('TObject TDateTime TDate TCustomer TTextLineBreakStyle', Joined(TCompletionCommonTypes.Order(
    NamedItems(['TDate', 'TObject', 'TCustomer', 'TDateTime', 'TTextLineBreakStyle']), 'T')));
  // Passende zum erwarteten Typ bleiben als Gruppe vorn.
  Assert.AreEqual('Rot Integer Gruen', Joined(TCompletionCommonTypes.Order(NamedItems(['Rot', 'Gruen', 'Integer'],
    1), '')));
  // Ohne gebräuchlichen Grundtyp unverändert; nichts kommt dazu.
  Assert.AreEqual('TCustomer TKunde', Joined(TCompletionCommonTypes.Order(NamedItems(['TCustomer', 'TKunde']), 'T')));
  Assert.AreEqual(0, Integer(Length(TCompletionCommonTypes.Order(nil, 'Int'))));
end;

procedure TCompletionCollectorTests.CollectorOrdersCommonTypesAtTypePositions;

  function Collected(const AContext: TCompletionContext): string;
  const
    Names: array[0..3] of string = ('IntRange', 'Integer', 'Int8', 'Int64');
  var
    Request: TCompletionRequest;
    Collector: TCompletionCollector;
    Incomplete: Boolean;
    Name: string;
  begin
    Request := TCompletionRequest.Create('', 'C:\P\Haupt.pas', TTextPosition.Create(0, 0));
    Request.Matching := TCompletionMatching.Fuzzy;
    Collector := TCompletionCollector.Create(Request, AContext, '', nil);
    try
      for Name in Names do
      begin
        Collector.Add(Name, '', cKindStruct, Default(TResolvedSymbol));
      end;
      Result := Joined(Collector.Finish(Incomplete));
    finally
      Collector.Free;
      Request.Free;
    end;
  end;

begin
  // Ohne Vorrang entscheidet die Länge: kürzere Namen zuerst.
  Assert.AreEqual('Int8 Int64 Integer IntRange', Collected(ScopeContext('Int')));
  Assert.AreEqual('Integer Int64 Int8 IntRange', Collected(TypeContext('Int', True, False)));
end;

procedure TCompletionCollectorTests.CommonTypeIsWrittenToData;
var
  Items: TCompletionItems;
  Json: TJSONObject;
begin
  Items := Default(TCompletionItems);
  Items.Items := NamedItems(['Integer', 'TCustomer']);
  Items.Items[0].CommonType := 1;
  Json := TLspCompletion.ToJson(Items);
  try
    Assert.AreEqual(1, Json.GetValue<Integer>('items[0].data.commonType'));
    Assert.IsNull(Json.FindValue('items[1].data'), 'ohne Rang kein data');
  finally
    Json.Free;
  end;
end;

/// <summary>Stelle in einer Anweisung mit dem getippten Anfang APrefix und den Wörtern ALeadWords, die dort folgen.
/// </summary>
function StatementContext(const APrefix: string; const ALeadWords: TArray<string>): TCompletionContext;
begin
  Result := Default(TCompletionContext);
  Result.Kind := TCompletionContextKind.Scope;
  Result.Place := TCompletionPlace.Statement;
  Result.Prefix := APrefix;
  Result.LeadWords := ALeadWords;
end;

/// <summary>Bezeichner AName: AScope 1 lokal, 3 Mitglied von Self, sonst aus der Unit System.</summary>
function ScopedSymbol(const AName: string; AScope: Integer): TResolvedSymbol;
begin
  Result := Default(TResolvedSymbol);
  Result.Name := AName;
  if AScope = 1 then
  begin
    Result.Kind := TResolvedKind.Local;
  end
  else if AScope = 3 then
  begin
    Result.Container := 'TControl';
  end
  else
  begin
    Result.UnitName := 'System';
  end;
end;

/// <summary>Antwort des Sammlers an AContext auf die Namen ANames (Bereich je AScopes, gleiche Stelle) und die
/// Schlüsselwörter AKeywords; AExpected der erwartete Typ.</summary>
function Collected(const AContext: TCompletionContext; const ANames: TArray<string>; const AScopes: TArray<Integer>;
  const AKeywords: TArray<string>; const AExpected: string = ''): TArray<TCompletionItem>;
var
  Request: TCompletionRequest;
  Collector: TCompletionCollector;
  Index: Integer;
  Incomplete: Boolean;
begin
  Request := TCompletionRequest.Create('', '', TTextPosition.Create(0, 0));
  try
    Collector := TCompletionCollector.Create(Request, AContext, AExpected, nil);
    try
      for Index := 0 to High(ANames) do
      begin
        Collector.Add(ANames[Index], '', cKindFunction, ScopedSymbol(ANames[Index], AScopes[Index]));
      end;
      Collector.AddKeywords(AKeywords);
      Result := Collector.Finish(Incomplete);
    finally
      Collector.Free;
    end;
  finally
    Request.Free;
  end;
end;

/// <summary>Eintrag namens AName aus AItems; Default ohne.</summary>
function ItemNamed(const AItems: TArray<TCompletionItem>; const AName: string): TCompletionItem;
var
  Item: TCompletionItem;
begin
  Result := Default(TCompletionItem);
  for Item in AItems do
  begin
    if Item.Name = AName then
    begin
      Exit(Item);
    end;
  end;
end;

procedure TCompletionCollectorTests.StatementOrderLeadsWithTheKeywordOfThePlace;
var
  Items: TArray<TCompletionItem>;
begin
  // "tr" am Anfang einer Anweisung: try vor Trim und True, die nur ohne die Schreibweise so beginnen.
  Items := Collected(StatementContext('tr', nil), ['Trim', 'True'], [5, 5], ['try']);
  Assert.AreEqual('try Trim True', Joined(Items));
  Assert.IsFalse(ItemNamed(Items, 'try').Preselect, 'ohne Wort der Stelle kein Preselect');
  // Außerhalb von Anweisungen wie bisher.
  Assert.AreEqual('Trim True try', Joined(Collected(ScopeContext('tr'), ['Trim', 'True'], [5, 5], ['try'])));
  // "for item i": in folgt an der Stelle und steht vor dem genauen Treffer i; if steht hinter den Namen.
  Items := Collected(StatementContext('i', ['in']), ['i', 'Inc'], [1, 5], ['if', 'in']);
  Assert.AreEqual('in i Inc if', Joined(Items));
  Assert.IsTrue(ItemNamed(Items, 'in').Preselect, 'in mit Preselect');
  Assert.IsFalse(ItemNamed(Items, 'if').Preselect, 'if ohne Preselect');
  // "case Kind f": of passt nur unscharf, der Name mit dem Anfang f bleibt vorn.
  Items := Collected(StatementContext('f', ['of', 'or']), ['Format'], [5], ['of']);
  Assert.AreEqual('Format of', Joined(Items));
  Assert.IsFalse(ItemNamed(Items, 'of').Preselect, 'unscharf kein Preselect');
  // "then b": begin vor dem Feld, das mit b beginnt; am Anfang einer Anweisung das Feld vor begin.
  Assert.AreEqual('begin btnOk', Joined(Collected(StatementContext('b', ['begin']), ['btnOk'], [3], ['begin'])));
  Assert.AreEqual('btnOk begin', Joined(Collected(StatementContext('b', nil), ['btnOk'], [3], ['begin'])));
end;

procedure TCompletionCollectorTests.StatementOrderPutsOwnNamesBeforeOtherUnits;
begin
  Assert.AreEqual('Count Cos Copy', Joined(Collected(StatementContext('Co', nil), ['Cos', 'Copy', 'Count'],
    [5, 5, 1], nil)));
  Assert.AreEqual('Tag test True try', Joined(Collected(StatementContext('t', nil), ['True', 'Tag', 'test'],
    [5, 3, 1], ['try'])));
end;

procedure TCompletionCollectorTests.NotFitsAnExpectedBoolean;
var
  Items: TArray<TCompletionItem>;
begin
  Items := Collected(StatementContext('n', nil), nil, nil, ['nil', 'not'], 'Boolean');
  Assert.IsTrue(ItemNamed(Items, 'not').Fits, 'not passt zu Boolean');
  Assert.IsFalse(ItemNamed(Items, 'nil').Fits, 'nil passt nicht');
  Assert.AreEqual('not nil', Joined(Items), 'das passende Wort zuerst');
  Items := Collected(StatementContext('t', nil), nil, nil, ['not'], 'Boolean');
  Assert.IsFalse(ItemNamed(Items, 'not').Fits, 'nur mitten im Wort getroffen: passt nicht');
end;

initialization
  TDUnitX.RegisterTestFixture(TCompletionCollectorTests);

end.
