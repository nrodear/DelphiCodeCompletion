unit dpcc.Core.Completion.TypingSituations.Tests;

// Vier Tippsituationen gegen die Liste und den Parameter-Hint des Plugins, wie der Entwickler sie in der IDE sieht:
// Die Antwort des Servers (dpcc.Common.Lsp.Completion.TypingSituations.Fixture) geht durch die Umsetzung des Plugins
// (ItemsFromLsp, HelpFromLsp) in den Controller der Liste bzw. des Hints; geprüft wird, was vorn steht, was
// vorgewählt ist und was Übernehmen einsetzt.
//   S2  Member nach dem Punkt, verkettet:   edtName.Text := qryOrders.FieldByName('NAME').AsString;
//   S3  Aufruf mit Parametern:              ShowMessage(Format('%d Aufträge', [Count]));
//   S4  Objekt erzeugen und freigeben:      sl := TStringList.Create; try sl.Add('x'); finally sl.Free; end;
//   S5  Typ aus nicht eingebundener Unit:   TStringL… ohne System.Classes in uses; uses Sys…
// Stand nach der Installation (TDpccPluginSettings.Defaults): Schlüsselwörter an, completion.autoMinChars = 0 (die
// Liste geht beim Tippen nicht von selbst auf, nur nach "." und mit Strg+Leertaste), Parameter-Hint bei "(" und
// ",", Klammern bei Routinen mit Parametern, uses-Eintrag beim Übernehmen. Wo eine Einstellung das Ergebnis
// bestimmt, nennt der Test sie.
// Erwartungen des Entwicklers stehen als eigene Tests, ihr Name beginnt mit der Situation. Wo das Plugin heute
// anders antwortet, bleibt die Erwartung stehen, ist aber mit [Ignore('Befund: …')] stillgelegt; daneben hält ein
// aktiver Test "…Today…" fest, was heute kommt. Wird der Befund behoben, schlägt der Today-Test fehl: dann ihn
// entfernen und das [Ignore] der Erwartung löschen.
// Nicht hier, weil nur in der IDE prüfbar: der Tastendruck selbst, das Fenster der Liste und des Hints, das
// Einsetzen in den Editor samt Klammern und uses-Eintrag, die echten Code-Vorlagen der IDE (hier nur Abschriften)
// und die Sperre der IDE für Zeichenketten und Kommentare.

interface

uses
  System.JSON,
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Templates,
  dpcc.Core.Signature.Contract,
  dpcc.Core.Signature.Controller,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture;

const
  cFindingPostfixInTheList =
    'Befund: nach "Ausdruck." am Anweisungsanfang zeigt die Liste hinter den Membern sechs Postfix-Vorlagen ' +
    '(tryf, ifa, notnil, nil, free, var); abschaltbar mit completion.postfixTemplates';
  cFindingFormComponentsSelected =
    'Befund: rechts von "edtName.Text := " ist die Komponente edtName vorgewählt; die Einträge, die zu string ' +
    'passen, stehen hinter den vier Komponenten des Formulars';
  cFindingNoExpectedTypeAfterCall =
    'Befund: hinter dem Ergebnis eines Aufrufs steht AsString nicht vorn: nach dem Punkt ist Clear vorgewählt, ' +
    'bei As ist es AsFloat';
  cFindingListInsideLiteral =
    'Befund: unterhalb der IDE sperrt nichts die Zeichenkette: direkt nach dem Hochkomma zeigt die Liste die ' +
    'allgemeinen Einträge (in der IDE hält die Code-Insight-Abfrage die Stelle zu)';
  cFindingDestructorOnType =
    'Befund: nach "TStringList." zeigt die Liste neben Create und ClassName auch den Destruktor Destroy';
  cFindingEndNotSelected =
    'Befund: bei "en" ist edtName vorgewählt, end steht an zweiter Stelle';
  cFindingPrefixHitsOfUnusedUnits =
    'Befund: bei "TS" stehen Typen aus nicht eingebundenen Units (TStrings, TSQLQuery, TStringList, ' +
    'TStringStream) vor gültigen Einträgen, die nur unscharf passen (ToString, IntToStr, TFormatSettings)';

type
  /// <summary>Merkt sich, was die Liste zuletzt gezeigt hat.</summary>
  TSituationView = class(TInterfacedObject, IDpccCompletionView)
  public
    Shown: Boolean;
    Empty: Boolean;
    Items: TDpccCompletionItems;
    Order: TArray<Integer>;
    Selected: Integer;
    procedure ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>; ASelected: Integer;
      const APattern: string);
    procedure HideList;
    procedure ShowEmpty(const APrefix: string; ATotal: Integer);
    function PageSize: Integer;
    /// <summary>Die ersten ACount Namen in Anzeigereihenfolge, ohne Überschriften, durch Leerzeichen getrennt.
    /// </summary>
    function Names(ACount: Integer): string;
    /// <summary>Name des vorgewählten Eintrags; '' ohne.</summary>
    function SelectedName: string;
    /// <summary>Stelle des ersten Eintrags AName in der Anzeige (ohne Überschriften, ab 0); -1 ohne.</summary>
    function PlaceOf(const AName: string): Integer;
    /// <summary>Erster gezeigter Eintrag mit dem Namen AName; False ohne.</summary>
    function Find(const AName: string; out AItem: TDpccCompletionItem): Boolean;
    /// <summary>Zahl der gezeigten Einträge ohne Überschriften.</summary>
    function Count: Integer;
    /// <summary>Eintrag an der Stelle APlace der Anzeige (ohne Überschriften, ab 0).</summary>
    function ItemAt(APlace: Integer): TDpccCompletionItem;
  end;

  /// <summary>Liefert sofort feste Einträge und zählt die Anfragen.</summary>
  TSituationProvider = class(TInterfacedObject, IDpccCompletionProvider)
  public
    Items: TDpccCompletionItems;
    Queries: Integer;
    procedure Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
    procedure Cancel;
  end;

  /// <summary>Merkt sich, was der Parameter-Hint zuletzt gezeigt hat.</summary>
  TSituationHint = class(TInterfacedObject, IDpccSignatureView)
  public
    Shown: Boolean;
    Help: TDpccSignatureHelp;
    Signature: Integer;
    Parameter: Integer;
    procedure ShowSignature(const AHelp: TDpccSignatureHelp; ASignature, AParameter: Integer);
    procedure HideSignature;
    /// <summary>Text der gezeigten Signatur; '' ohne.</summary>
    function Text: string;
    /// <summary>Text des hervorgehobenen Parameters; '' ohne.</summary>
    function ParameterText: string;
  end;

  [TestFixture]
  TDpccTypingSituationsTests = class
  private
    FServer: TSituationServer;
    FView: TSituationView;
    FViewRef: IDpccCompletionView;
    FProvider: TSituationProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    FCommitted: string;
    FHint: TSituationHint;
    FHintRef: IDpccSignatureView;
    FSignature: TDpccSignatureController;
    /// <summary>Abschriften von Code-Vorlagen, wie die IDE sie liefert; leer = ohne Vorlagen.</summary>
    FTemplates: TArray<TDpccCodeTemplate>;
    /// <summary>Liste an der Marke öffnen: ATrigger = '' wie Strg+Leertaste, sonst nach diesem Zeichen von selbst.
    /// </summary>
    procedure Open(const AFile, AMarked: string; const ATrigger: string = '');
    procedure OpenBody(const ATyped: string; const ATrigger: string = '');
    /// <summary>Liste in der Unit uReport öffnen; die Bausteine wie TSituationServer.Report.</summary>
    procedure OpenReport(const AInterfaceUses, AField, AImplementationUses, AVar, ABody: string);
    procedure CloseList;
    /// <summary>Parameter-Hint an der Marke wie nach "(" oder ",": Aufruf lokal suchen, Server fragen, zeigen.
    /// Ohne offenen Aufruf an der Stelle schließt der Hint, wie im Editor.</summary>
    procedure Hint(const AFile, AMarked: string);
    procedure HintBody(const ATyped: string);
    /// <summary>Der Hint hinter ATyped zeigt die Routine ARoutine, hervorgehoben ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HintShows(const ATyped, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt (ohne
    /// Klammern); das getippte Wort, wenn nichts vorgewählt ist. ALine: Zeile bis zum Cursor.</summary>
    function AcceptedText(const ALine: string): string;
    /// <summary>Setzt Übernehmen von AItem mit Enter "(|)" dahinter? AEnabled: Option „Klammern bei Methoden
    /// ergänzen“; ANextChar: Zeichen hinter dem Cursor.</summary>
    function SetsParentheses(const AItem: TDpccCompletionItem; AEnabled: Boolean; ANextChar: Char = #0): Boolean;
    /// <summary>Öffnet das Tippen des letzten Zeichens von ATyped die Liste, wenn completion.autoMinChars den
    /// Wert AMinChars hat?</summary>
    function OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
    /// <summary>Erster gezeigter Name, der weder in AFirst noch in ASecond steht; '' wenn alle dazugehören.
    /// </summary>
    function FirstOutside(const AFirst, ASecond: array of string): string;
    /// <summary>Erster gezeigter Name aus ANames; '' ohne.</summary>
    function FirstOf(const ANames: array of string): string;
    /// <summary>Erster gezeigter Name der Art AKind; '' ohne.</summary>
    function FirstOfKind(AKind: TDpccItemKind): string;
    /// <summary>Erster gezeigter Eintrag, der eine Code-Vorlage der IDE ist; '' ohne.</summary>
    function FirstTemplate: string;
    /// <summary>Der vorgewählte Eintrag heißt AName und ist ein Schlüsselwort.</summary>
    function KeywordSelected(const AName: string): Boolean;
    function State: string;
    function HintState: string;
  public
    /// <summary>Erste Benutzung ungemessen vorwegnehmen.</summary>
    [SetupFixture]
    procedure WarmUpFirstUse;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    /// <summary>Stand nach der Installation: Schlüsselwörter an, Tippen öffnet nie (kein Buchstabe der vier
    /// Situationen öffnet die Liste), der Punkt öffnet, Parameter-Hint, Klammern und uses-Eintrag sind an.
    /// </summary>
    [Test]
    procedure InstalledStateTypingNeverOpensDotDoes;
    /// <summary>Delphi 12, Betriebsart Plugin: "." öffnet die Liste, "(" und "," den Parameter-Hint; im
    /// String-Literal keines von beiden, und ohne die jeweilige Einstellung auch nicht.</summary>
    [Test]
    procedure InstalledStateDotParenAndCommaTriggerOutsideLiterals;

    { S2: edtName. ▸ Te ▸ Text := qryOrders. ▸ FieldByName('NAME'). ▸ AsS ▸ AsString; }

    /// <summary>Nach dem Punkt zeigt die Liste alle Member des Eingabefelds, keine Variablen, keine Member des
    /// Formulars, keine Schlüsselwörter.</summary>
    [Test]
    procedure S2DotListShowsTheMembersOfTheEdit;
    /// <summary>Erwartung: nach dem Punkt zeigt die Liste nur Member des Eingabefelds (und von TObject).</summary>
    [Test]
    [Ignore(cFindingPostfixInTheList)]
    procedure S2DotListShowsOnlyMembersOfTheEdit;
    /// <summary>Heute: 18 Einträge, hinter den zwölf Membern die Postfix-Vorlagen (tryf, ifa …); vorgewählt ist
    /// Clear.</summary>
    [Test]
    procedure S2TodayPostfixTemplatesStandBehindTheMembers;
    /// <summary>Bei Te steht Text vorn und ist vorgewählt; Enter übernimmt Text.</summary>
    [Test]
    procedure S2TextIsPreselectedForTe;
    /// <summary>Erwartung: rechts von ":=" stehen die Einträge vorn, die zum Typ string der linken Seite passen.
    /// </summary>
    [Test]
    [Ignore(cFindingFormComponentsSelected)]
    procedure S2AfterTheAssignmentFittingEntriesLead;
    /// <summary>Heute: vorn die vier Komponenten des Formulars, edtName vorgewählt; dahinter die sechs passenden
    /// Einträge.</summary>
    [Test]
    procedure S2TodayFormComponentsLeadAfterTheAssignment;
    /// <summary>FieldByName steht bei Fie in der Liste; Übernehmen setzt die Klammern dahinter.</summary>
    [Test]
    procedure S2AcceptingFieldByNameSetsParentheses;
    /// <summary>Im Literal von FieldByName öffnet die Liste (anders als sonst in Zeichenketten) und zeigt die
    /// Feldnamen der Abfrage, mit der Abfrage als Herkunft; NAME ist bei 'NAME vorgewählt.</summary>
    [Test]
    procedure S2LiteralListShowsTheFieldNamesOfTheQuery;
    /// <summary>Nach dem Ergebnis des Aufrufs zeigt die Liste die Member des Felds.</summary>
    [Test]
    procedure S2CallResultListShowsMembersOfTheField;
    /// <summary>Erwartung: nach dem Punkt hinter dem Aufruf steht AsString vor AsBoolean, AsFloat und AsInteger;
    /// bei As ist AsString vorgewählt.</summary>
    [Test]
    [Ignore(cFindingNoExpectedTypeAfterCall)]
    procedure S2AsStringLeadsBecauseTheTargetIsAString;
    /// <summary>Heute: nach dem Punkt die Reihenfolge der Deklaration, Clear vorgewählt; bei A und As steht AsFloat
    /// vor AsString und ist vorgewählt.</summary>
    [Test]
    procedure S2TodayConversionsStandInDeclarationOrder;
    /// <summary>Bei AsS ist AsString vorgewählt; Enter übernimmt AsString, ohne Klammern.</summary>
    [Test]
    procedure S2AsStringIsPreselectedForAsS;

    { S3: ShowMessage( ▸ Format( ▸ '%d Aufträge' ▸ , [ ▸ Count])); }

    /// <summary>Bei ShowM ist ShowMessage vorgewählt.</summary>
    [Test]
    procedure S3ShowMessageIsPreselectedForShowM;
    /// <summary>Übernehmen einer Routine mit Parametern setzt "(|)" dahinter (Einstellung „Klammern bei Methoden
    /// ergänzen“, nach der Installation an); nicht, wenn schon eine Klammer folgt, nicht über ein Commit-Zeichen
    /// und nicht mit ausgeschalteter Einstellung.</summary>
    [Test]
    procedure S3AcceptingARoutineWithParametersSetsParentheses;
    /// <summary>Nach "(" zeigt der Hint ShowMessage, hervorgehoben Msg.</summary>
    [Test]
    procedure S3HintAfterTheOpenParen;
    /// <summary>Nach "Format(" zeigt der Hint die innerste offene Routine.</summary>
    [Test]
    procedure S3HintShowsTheInnermostRoutine;
    /// <summary>Bei Überladungen hält der Hint alle Signaturen: beide Format.</summary>
    [Test]
    procedure S3HintHoldsAllOverloads;
    /// <summary>Gezeigt ist die Überladung, die zur bisherigen Eingabe passt: mit zwei Argumenten die kurze, nach
    /// dem zweiten Komma die mit drei Parametern.</summary>
    [Test]
    procedure S3HintShowsTheOverloadFittingTheInput;
    /// <summary>Der hervorgehobene Parameter wandert mit dem Komma.</summary>
    [Test]
    procedure S3HintParameterMovesWithTheComma;
    /// <summary>Im String-Literal bleibt der Hint bei Format und dem ersten Parameter; ein Komma im Literal zählt
    /// nicht.</summary>
    [Test]
    procedure S3HintStaysInsideTheLiteral;
    /// <summary>Erwartung: im String-Literal öffnet keine Liste (Strg+Leertaste, completion.resourceStrings wie
    /// nach der Installation).</summary>
    [Test]
    [Ignore(cFindingListInsideLiteral)]
    procedure S3NoListInsideTheLiteral;
    /// <summary>Heute: direkt nach dem Hochkomma zeigt die Liste die allgemeinen Einträge, edtName vorgewählt; mit
    /// Text im Literal bleibt sie zu, weil kein Eintrag zum Wort vor dem Cursor passt.</summary>
    [Test]
    procedure S3TodayTheListOpensRightAfterTheQuote;
    /// <summary>Mit completion.resourceStrings = aus öffnet im Literal hinter "%d Auf" keine Liste (wie mit der
    /// Vorgabe: Kein Eintrag passt zu "Auf").</summary>
    [Test]
    procedure S3NoListInsideTheLiteralWithResourceStringsOff;
    /// <summary>In der Argumentliste ist die lokale Variable Count bei Co vorgewählt.</summary>
    [Test]
    procedure S3LocalCountIsPreselectedForCo;
    /// <summary>Nach der schließenden Klammer von Format zeigt der Hint wieder ShowMessage.</summary>
    [Test]
    procedure S3HintReturnsToTheOuterRoutine;
    /// <summary>Nach der letzten schließenden Klammer ist der Hint zu.</summary>
    [Test]
    procedure S3HintClosesAfterTheOuterParen;

    { S4: sl := TStringList. ▸ Cr ▸ Create; / tr ▸ try / sl. ▸ Add(…); / fin ▸ finally / sl. ▸ Fr ▸ Free; / en ▸ end; }

    /// <summary>Nach Typname und Punkt zeigt die Liste Create und ClassName, keine Instanz-Member.</summary>
    [Test]
    procedure S4TypeDotListShowsNoInstanceMembers;
    /// <summary>Erwartung: Auch der Destruktor gehört nicht hinter den Typnamen.</summary>
    [Test]
    [Ignore(cFindingDestructorOnType)]
    procedure S4TypeDotListShowsNoDestructor;
    /// <summary>Heute: Create, Destroy, ClassName; vorgewählt ist Create.</summary>
    [Test]
    procedure S4TodayTypeDotListShowsTheDestructor;
    /// <summary>Bei Cr ist Create vorgewählt; Enter übernimmt Create.</summary>
    [Test]
    procedure S4CreateIsPreselectedForCr;
    /// <summary>try ist bei tr und try als Schlüsselwort vorgewählt.</summary>
    [Test]
    procedure S4TryIsPreselectedForTr;
    /// <summary>finally ist bei fin als Schlüsselwort vorgewählt.</summary>
    [Test]
    procedure S4FinallyIsPreselectedForFin;
    /// <summary>Erwartung: end ist bei en und end als Schlüsselwort vorgewählt.</summary>
    [Test]
    [Ignore(cFindingEndNotSelected)]
    procedure S4EndIsPreselectedForEn;
    /// <summary>Heute: bei en ist edtName vorgewählt, end steht dahinter; beim ganzen Wort ist end vorgewählt.
    /// </summary>
    [Test]
    procedure S4TodayEdtNameIsPreselectedForEn;
    /// <summary>Mit Code-Vorlagen der IDE (hier Abschriften von try, trye, tryf) stehen die Vorlagen in der Liste,
    /// das Schlüsselwort try vor der gleichnamigen Vorlage; hinter einem Punkt gibt es keine Vorlagen.</summary>
    [Test]
    procedure S4CodeTemplatesStandBesideTheKeyword;
    /// <summary>"sl." zeigt die Instanz-Member der Liste, keine Variablen, keine Schlüsselwörter.</summary>
    [Test]
    procedure S4InstanceDotListShowsTheMembersOfTheList;
    /// <summary>Erwartung: "sl." zeigt nur Member der Liste und ihrer Vorfahren.</summary>
    [Test]
    [Ignore(cFindingPostfixInTheList)]
    procedure S4InstanceDotListShowsInstanceMembers;
    /// <summary>Heute: 18 Einträge, hinter den zwölf Membern die Postfix-Vorlagen; vorgewählt ist Create.</summary>
    [Test]
    procedure S4TodayPostfixTemplatesStandBehindTheMembersOfTheList;
    /// <summary>Bei Ad ist Add vorgewählt; Übernehmen setzt die Klammern.</summary>
    [Test]
    procedure S4AddIsPreselectedForAd;
    /// <summary>Bei Fr ist Free vorgewählt (vor FreeInstance); Enter übernimmt Free, ohne Klammern.</summary>
    [Test]
    procedure S4FreeIsPreselectedForFr;

    { S5: TStringL ▸ ohne System.Classes in uses; uses Sys ▸ }

    /// <summary>Der Typ aus der nicht eingebundenen Unit steht in der Liste, erkennbar an der Marke "+ Unit", und
    /// bringt den uses-Eintrag mit.</summary>
    [Test]
    procedure S5TypeOfAnUnusedUnitCarriesTheUnitTag;
    /// <summary>Er steht hinter den Einträgen, die ohne Zutun gelten: Bei TStringL ist TStringLayout der eigenen
    /// Unit vorgewählt, TStringList dahinter; bei TStringLi ist TStringList vorgewählt.</summary>
    [Test]
    procedure S5ValidEntriesStandBeforeThoseNeedingAUnit;
    /// <summary>Erwartung: Auch bei TS stehen alle Einträge, die ohne Zutun gelten, vor denen mit der Marke
    /// "+ Unit".</summary>
    [Test]
    [Ignore(cFindingPrefixHitsOfUnusedUnits)]
    procedure S5ValidEntriesStandBeforeThoseNeedingAUnitForTS;
    /// <summary>Heute: bei TS stehen vier Typen fremder Units, die mit TS beginnen, vor ToString, IntToStr und
    /// TFormatSettings; vorgewählt ist TStringLayout der eigenen Unit.</summary>
    [Test]
    procedure S5TodayPrefixHitsOfUnusedUnitsPrecedeValidFuzzyHits;
    /// <summary>Ist die Unit schon eingebunden, trägt der Typ keine Marke und keinen uses-Eintrag.</summary>
    [Test]
    procedure S5TypeOfAUsedUnitCarriesNoUnitTag;
    /// <summary>In der uses-Klausel zeigt die Liste nur Units; eine schon in der Klausel stehende nicht erneut.
    /// </summary>
    [Test]
    procedure S5UsesClauseListShowsOnlyUnitsNotYetThere;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  dpcc.Common.Configuration.Contract,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Parentheses,
  dpcc.Core.Completion.Presentation,
  dpcc.Core.Completion.Ranking,
  dpcc.Core.Completion.Word,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Signature.CallScanner,
  dpcc.Core.Signature.Providers.Server,
  dpcc.Core.Settings.CompletionView,
  dpcc.Core.Settings.Plugin;

const
  /// <summary>So viele Einträge nennt eine Meldung.</summary>
  cShown = 12;

  /// <summary>Member von TObject im Nachbau der Unit System.</summary>
  cObjectMembers: array[0..5] of string = ('Create', 'Free', 'FreeInstance', 'Destroy', 'ClassName', 'ToString');
  /// <summary>Öffentliche Member des Eingabefelds.</summary>
  cEditMembers: array[0..5] of string = ('Clear', 'SetFocus', 'Enabled', 'Tag', 'Text', 'TextHint');
  /// <summary>Öffentliche Member des Felds.</summary>
  cFieldMembers: array[0..6] of string = ('Clear', 'IsNull', 'AsBoolean', 'AsFloat', 'AsInteger', 'AsString',
    'FieldName');
  /// <summary>Öffentliche Member der Liste (ihr Destruktor zählt zu denen von TObject).</summary>
  cListMembers: array[0..5] of string = ('Add', 'Clear', 'Sort', 'CaseSensitive', 'Count', 'Sorted');
  /// <summary>Lokale Variablen, Parameter und Member des Formulars, die hinter einem Punkt nichts zu suchen haben.
  /// </summary>
  cScopeNames: array[0..4] of string = ('sl', 'Sender', 'edtName', 'qryOrders', 'btnLoad');

  cClassesUnit = 'System.Classes';
  cSysUtilsUnit = 'System.SysUtils';

{ TSituationView }

procedure TSituationView.ShowList(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  ASelected: Integer; const APattern: string);
begin
  Shown := True;
  Empty := False;
  Items := AItems;
  Order := AOrder;
  Selected := ASelected;
end;

procedure TSituationView.HideList;
begin
  Shown := False;
  Empty := False;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

procedure TSituationView.ShowEmpty(const APrefix: string; ATotal: Integer);
begin
  Shown := False;
  Empty := True;
  Items := nil;
  Order := nil;
  Selected := -1;
end;

function TSituationView.PageSize: Integer;
begin
  Result := 9;
end;

function TSituationView.Names(ACount: Integer): string;
var
  mPosition, mCount: Integer;
begin
  Result := '';
  mCount := 0;
  for mPosition := 0 to High(Order) do
  begin
    if mCount >= ACount then
    begin
      Break;
    end;
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      if mCount > 0 then
      begin
        Result := Result + ' ';
      end;
      Result := Result + Items[Order[mPosition]].Name;
      Inc(mCount);
    end;
  end;
end;

function TSituationView.SelectedName: string;
begin
  Result := '';
  if Shown and (Selected >= 0) and (Selected <= High(Order)) and not TDpccRanking.IsHeader(Order[Selected]) then
  begin
    Result := Items[Order[Selected]].Name;
  end;
end;

function TSituationView.PlaceOf(const AName: string): Integer;
var
  mPosition, mCount: Integer;
begin
  mCount := 0;
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      if Items[Order[mPosition]].Name = AName then
      begin
        Exit(mCount);
      end;
      Inc(mCount);
    end;
  end;
  Result := -1;
end;

function TSituationView.Find(const AName: string; out AItem: TDpccCompletionItem): Boolean;
var
  mPosition: Integer;
begin
  AItem := Default(TDpccCompletionItem);
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) and (Items[Order[mPosition]].Name = AName) then
    begin
      AItem := Items[Order[mPosition]];
      Exit(True);
    end;
  end;
  Result := False;
end;

function TSituationView.Count: Integer;
var
  mPosition: Integer;
begin
  Result := 0;
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      Inc(Result);
    end;
  end;
end;

function TSituationView.ItemAt(APlace: Integer): TDpccCompletionItem;
var
  mPosition, mCount: Integer;
begin
  Result := Default(TDpccCompletionItem);
  mCount := 0;
  for mPosition := 0 to High(Order) do
  begin
    if not TDpccRanking.IsHeader(Order[mPosition]) then
    begin
      if mCount = APlace then
      begin
        Exit(Items[Order[mPosition]]);
      end;
      Inc(mCount);
    end;
  end;
end;

{ TSituationProvider }

procedure TSituationProvider.Query(const AContext: TDpccContext; const ASink: IDpccCompletionSink);
begin
  Inc(Queries);
  if Length(Items) > 0 then
  begin
    ASink.AddItems(Items);
  end;
  ASink.Complete;
end;

procedure TSituationProvider.Cancel;
begin
end;

{ TSituationHint }

procedure TSituationHint.ShowSignature(const AHelp: TDpccSignatureHelp; ASignature, AParameter: Integer);
begin
  Shown := True;
  Help := AHelp;
  Signature := ASignature;
  Parameter := AParameter;
end;

procedure TSituationHint.HideSignature;
begin
  Shown := False;
  Help := Default(TDpccSignatureHelp);
  Signature := -1;
  Parameter := -1;
end;

function TSituationHint.Text: string;
begin
  Result := '';
  if Shown and (Signature >= 0) and (Signature <= High(Help.Signatures)) then
  begin
    Result := Help.Signatures[Signature].Label_;
  end;
end;

function TSituationHint.ParameterText: string;
begin
  Result := '';
  if Shown and (Signature >= 0) and (Signature <= High(Help.Signatures)) and (Parameter >= 0) and
    (Parameter <= High(Help.Signatures[Signature].Parameters)) then
  begin
    Result := Help.Signatures[Signature].Parameters[Parameter].Text(Help.Signatures[Signature].Label_);
  end;
end;

/// <summary>Arbeitet eingereihte Aufrufe ab, bis ACondition gilt oder die Zeit um ist.</summary>
function WaitFor(const ACondition: TFunc<Boolean>; ATimeoutMs: Cardinal = 3000): Boolean;
var
  mStart: UInt64;
begin
  mStart := TThread.GetTickCount64;
  repeat
    CheckSynchronize(5);
    if ACondition() then
    begin
      Exit(True);
    end;
  until TThread.GetTickCount64 - mStart > ATimeoutMs;
  Result := False;
end;

/// <summary>Der Name steht in ANames (Groß-/Kleinschreibung zählt).</summary>
function IsOneOf(const AName: string; const ANames: array of string): Boolean;
var
  mName: string;
begin
  for mName in ANames do
  begin
    if mName = AName then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Zeile des Cursors hinter ATyped im Rumpf.</summary>
function BodyLineOf(const ATyped: string): string;
begin
  Result := TSituationServer.LineOf(TSituationServer.InBody(ATyped));
end;

/// <summary>Die Zeile hinter ATyped im Rumpf in Anführungszeichen, für Meldungen.</summary>
function Where(const ATyped: string): string;
begin
  Result := '"' + BodyLineOf(ATyped) + '": ';
end;

/// <summary>Wort direkt vor dem Ende der Zeile.</summary>
function WordBefore(const ALine: string): string;
begin
  Result := Copy(ALine, TDpccWord.StartBefore(ALine, Length(ALine)) + 1, MaxInt);
end;

/// <summary>Zeile im Rumpf von Print mit dem getippten Wort und der Marke dahinter.</summary>
function ReportBodyLine(const AWord: string): string;
begin
  Result := '  ' + AWord + cCursor + cEol;
end;

/// <summary>Unfertige uses-Klausel in einer Zeile: "uses " und das Getippte, die Marke dahinter.</summary>
function UsesLine(const ATyped: string): string;
begin
  Result := 'uses ' + ATyped + cCursor + cEol + cEol;
end;

/// <summary>Abschriften dreier Code-Vorlagen für Anweisungen, wie die IDE sie für "try" führt.</summary>
function StatementTemplates: TArray<TDpccCodeTemplate>;

  function Template(const AName, ADescription, ACode: string): TDpccCodeTemplate;
  begin
    Result := Default(TDpccCodeTemplate);
    Result.Name := AName;
    Result.Description := ADescription;
    Result.Code := ACode;
    Result.Delimiter := '|';
    Result.Context := 'methodbody';
    Result.FileName := AName + '.xml';
  end;

begin
  Result := [
    Template('try', 'try finally', 'try' + cEol + '|*||selected||end|' + cEol + 'finally' + cEol + 'end;'),
    Template('trye', 'try except', 'try' + cEol + '|*||selected||end|' + cEol + 'except' + cEol + 'end;'),
    Template('tryf', 'try finally (with Create/Free)', '|variable| := |typename|.Create;' + cEol + 'try' + cEol +
      '|*||end|' + cEol + 'finally' + cEol + '|*||variable|.Free;' + cEol + 'end;')];
end;

{ TDpccTypingSituationsTests }

procedure TDpccTypingSituationsTests.WarmUpFirstUse;
var
  mItem: TDpccCompletionItem;
begin
  Setup;
  try
    OpenBody(cS2Dot, '.');
    State;
    AcceptedText(BodyLineOf(cS2Dot));
    FirstOutside(cEditMembers, cObjectMembers);
    FirstOf(cScopeNames);
    FirstOfKind(TDpccItemKind.Keyword);
    FirstTemplate;
    OpenBody(cS2Te);
    FController.CanCommitOnCharacter;
    FController.HandleKey(TDpccNavigationKey.Accept);
    OpenBody(cS2Assign);
    OpenBody(cS2Name);
    OpenBody(cS2AsS);
    OpenBody(cS3InLiteral);
    OpenBody(cS3Inner + '''');
    OpenBody(cS3Co);
    OpenBody(cS4Type, '.');
    OpenBody(cS4Dot, '.');
    OpenBody(cS4Fr);
    if FView.Find('Free', mItem) then
    begin
      SetsParentheses(mItem, True);
    end;
    KeywordSelected('try');
    FTemplates := StatementTemplates;
    OpenBody(cS4Tr);
    OpenBody(cS4Fin);
    OpenBody(cS4En);
    FTemplates := nil;
    OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TStringL'));
    if FView.Find('TStringList', mItem) then
    begin
      TDpccItemPresentation.MissingUnit(mItem);
      TDpccItemPresentation.TagText(mItem);
    end;
    OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TS'));
    OpenReport(UsesLine('Sys'), '', '', '', '');
    FView.Count;
    FView.ItemAt(0);
    FView.PlaceOf(cClassesUnit);
    HintBody(cS3Open);
    HintState;
    HintBody(cS3Inner);
    HintBody(cS3ListClosed + ', ');
    HintBody(cS3Done);
    HintState;
    OpensWhenTyped(cS4Tr, 1);
    Where(cS4Tr);
    TDpccAutoOpen.DotTrigger(BodyLineOf(cS2Dot), Length(BodyLineOf(cS2Dot)), True);
    TDpccAutoOpen.SignatureTrigger(BodyLineOf(cS3Open), Length(BodyLineOf(cS3Open)), True);
    TDpccWord.InDataNameString(BodyLineOf(cS2Name), Length(BodyLineOf(cS2Name)));
  finally
    TearDown;
  end;
end;

procedure TDpccTypingSituationsTests.Setup;
begin
  FServer := TSituationServer.Create;
  FController := nil;
  FCommitted := '';
  FTemplates := nil;
  FHint := TSituationHint.Create;
  FHintRef := FHint;
  FHint.HideSignature;
  FSignature := TDpccSignatureController.Create(FHintRef);
end;

procedure TDpccTypingSituationsTests.TearDown;
begin
  CloseList;
  FreeAndNil(FSignature);
  FHintRef := nil;
  FHint := nil;
  FreeAndNil(FServer);
  FTemplates := nil;
  FCommitted := '';
end;

procedure TDpccTypingSituationsTests.CloseList;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FView := nil;
  FProviderRef := nil;
  FProvider := nil;
end;

procedure TDpccTypingSituationsTests.Open(const AFile, AMarked, ATrigger: string);
var
  mReply: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
  mLine: string;
  mWordStart: Integer;
begin
  CloseList;
  FCommitted := '';
  mContext := Default(TDpccContext);
  mContext.FileName := AFile;
  TSituationServer.Split(AMarked, mContext.Text, mContext.Line, mContext.Character);
  // Wie der Editor den Kontext bildet: Wort vor dem Cursor, nach einem Punkt die Mitgliederliste.
  mLine := TSituationServer.LineOf(AMarked);
  mWordStart := TDpccWord.StartBefore(mLine, Length(mLine));
  mContext.Prefix := Copy(mLine, mWordStart + 1, MaxInt);
  if (mWordStart > 0) and (mLine[mWordStart] = '.') then
  begin
    mContext.Kind := TDpccContextKind.MemberAccess;
  end
  else
  begin
    mContext.Kind := TDpccContextKind.Identifier;
  end;
  mContext.Automatic := ATrigger <> '';
  // Der Punkt öffnet über die IDE ohne eigenes Auslösezeichen; "[", ";" und "(" gibt der Editor weiter.
  if ATrigger <> '.' then
  begin
    mContext.Trigger := ATrigger;
  end;
  FProvider := TSituationProvider.Create;
  FProviderRef := FProvider;
  mReply := FServer.Complete(AFile, AMarked, ATrigger);
  try
    FProvider.Items := TDpccServerCompletionProvider.ItemsFromLsp(mReply);
  finally
    mReply.Free;
  end;
  // Code-Vorlagen der IDE wie ihre Quelle: nur mit getipptem Anfang, nicht nach einem Punkt.
  if (FTemplates <> nil) and (mContext.Prefix <> '') and (mContext.Kind <> TDpccContextKind.MemberAccess) then
  begin
    FProvider.Items := FProvider.Items + TDpccCodeTemplates.Items(FTemplates,
      TDpccCodeTemplates.PlaceAt(mContext.Text, mContext.Line, mContext.Character), mContext.Prefix);
  end;
  FView := TSituationView.Create;
  FViewRef := FView;
  FView.Selected := -1;
  FController := TDpccCompletionController.Create(FProviderRef, FViewRef);
  // Wie das Plugin die Liste einstellt: feste Einstellungen und der Listenmodus nach der Installation; keine
  // gelernte Gewichtung, keine Favoriten.
  FController.GroupInherited := TDpccFixedSettings.cGroupInherited;
  FController.ListMode := TDpccListModes.ModeOf(TDpccPluginSettings.Defaults.CompletionListMode);
  FController.ListScope := TDpccListModes.ScopeOf(TDpccFixedSettings.cCompletionListScope);
  FController.OnCommit :=
    procedure(const AItem: TDpccCompletionItem)
    begin
      FCommitted := AItem.Name;
    end;
  FController.Start(mContext);
  mController := FController;
  Assert.IsTrue(WaitFor(
    function: Boolean
    begin
      Result := not mController.Loading;
    end), 'Abfrage abgeschlossen');
end;

procedure TDpccTypingSituationsTests.OpenBody(const ATyped, ATrigger: string);
begin
  Open(cOrderFormFile, TSituationServer.InBody(ATyped), ATrigger);
end;

procedure TDpccTypingSituationsTests.OpenReport(const AInterfaceUses, AField, AImplementationUses, AVar,
  ABody: string);
begin
  Open(cReportFile, TSituationServer.Report(AInterfaceUses, AField, AImplementationUses, AVar, ABody));
end;

procedure TDpccTypingSituationsTests.Hint(const AFile, AMarked: string);
var
  mText: string;
  mLine, mCharacter: Integer;
  mSite: TDpccCallSite;
  mReply: TJSONObject;
begin
  TSituationServer.Split(AMarked, mText, mLine, mCharacter);
  mSite := TDpccCallScanner.Scan(mText, Pos(cCursor, AMarked) - 1);
  if not mSite.Found then
  begin
    FSignature.Close;
    Exit;
  end;
  mReply := FServer.Signature(AFile, AMarked);
  try
    if mReply = nil then
    begin
      FSignature.Close;
    end
    else
    begin
      FSignature.Show(TDpccServerSignatureProvider.HelpFromLsp(mReply), mSite.ActiveParameter);
    end;
  finally
    mReply.Free;
  end;
end;

procedure TDpccTypingSituationsTests.HintBody(const ATyped: string);
begin
  Hint(cOrderFormFile, TSituationServer.InBody(ATyped));
end;

procedure TDpccTypingSituationsTests.HintShows(const ATyped, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
begin
  HintBody(ATyped);
  Assert.IsTrue(FHint.Shown, Where(ATyped) + 'Hint offen');
  Assert.IsTrue(FHint.Text.Contains(ARoutine + '('), Where(ATyped) + 'Signatur von ' + ARoutine + '; ' + HintState);
  Assert.AreEqual(AParameter, FHint.Parameter, Where(ATyped) + 'hervorgehobener Parameter; ' + HintState);
  Assert.IsTrue(FHint.ParameterText.Contains(AParameterPart),
    Where(ATyped) + 'Parameter mit "' + AParameterPart + '"; ' + HintState);
end;

function TDpccTypingSituationsTests.AcceptedText(const ALine: string): string;
var
  mItem: TDpccCompletionItem;
  mWord: string;
begin
  mWord := WordBefore(ALine);
  Result := mWord;
  if (FController <> nil) and FController.SelectedItem(mItem) then
  begin
    Result := TDpccCompletionMatcher.CommitText(mWord, mItem.Name, TDpccFixedSettings.cFixCase);
  end;
end;

function TDpccTypingSituationsTests.SetsParentheses(const AItem: TDpccCompletionItem; AEnabled: Boolean;
  ANextChar: Char): Boolean;
begin
  // Wie der Editor beim Übernehmen mit Enter fragt.
  Result := TDpccParentheses.OnCommit(AEnabled, False, Pos('$0', AItem.InsertText) > 0, AItem.HasTextEdit,
    AItem.Kind in [TDpccItemKind.Method, TDpccItemKind.Function_, TDpccItemKind.Procedure_,
    TDpccItemKind.Constructor_], AItem.HasParameters, ANextChar);
end;

function TDpccTypingSituationsTests.OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
var
  mLine: string;
begin
  mLine := BodyLineOf(ATyped);
  Result := TDpccAutoOpen.Action(TDpccCompletionSource.Typing, mLine, Length(mLine), False, AMinChars) =
    TDpccAutoOpenAction.Query;
end;

function TDpccTypingSituationsTests.FirstOutside(const AFirst, ASecond: array of string): string;
var
  mPlace: Integer;
  mName: string;
begin
  Result := '';
  for mPlace := 0 to FView.Count - 1 do
  begin
    mName := FView.ItemAt(mPlace).Name;
    if not IsOneOf(mName, AFirst) and not IsOneOf(mName, ASecond) then
    begin
      Exit(mName);
    end;
  end;
end;

function TDpccTypingSituationsTests.FirstOf(const ANames: array of string): string;
var
  mPlace: Integer;
begin
  Result := '';
  for mPlace := 0 to FView.Count - 1 do
  begin
    if IsOneOf(FView.ItemAt(mPlace).Name, ANames) then
    begin
      Exit(FView.ItemAt(mPlace).Name);
    end;
  end;
end;

function TDpccTypingSituationsTests.FirstOfKind(AKind: TDpccItemKind): string;
var
  mPlace: Integer;
begin
  Result := '';
  for mPlace := 0 to FView.Count - 1 do
  begin
    if FView.ItemAt(mPlace).Kind = AKind then
    begin
      Exit(FView.ItemAt(mPlace).Name);
    end;
  end;
end;

function TDpccTypingSituationsTests.FirstTemplate: string;
var
  mPlace: Integer;
begin
  Result := '';
  for mPlace := 0 to FView.Count - 1 do
  begin
    if FView.ItemAt(mPlace).CodeTemplate <> '' then
    begin
      Exit(FView.ItemAt(mPlace).Name);
    end;
  end;
end;

function TDpccTypingSituationsTests.KeywordSelected(const AName: string): Boolean;
var
  mItem: TDpccCompletionItem;
begin
  Result := (FController <> nil) and FController.SelectedItem(mItem) and (mItem.Name = AName) and
    (mItem.Kind = TDpccItemKind.Keyword);
end;

function TDpccTypingSituationsTests.State: string;
begin
  if FView = nil then
  begin
    Exit('keine Liste');
  end;
  Result := Format('gezeigt=%s leer=%s vorgewählt="%s" passiv=%s: %s', [BoolToStr(FView.Shown, True),
    BoolToStr(FView.Empty, True), FView.SelectedName, BoolToStr(FController.Passive, True), FView.Names(cShown)]);
end;

function TDpccTypingSituationsTests.HintState: string;
var
  mIndex: Integer;
begin
  if not FHint.Shown then
  begin
    Exit('kein Hint');
  end;
  Result := Format('Signatur %d von %d, Parameter %d "%s": %s', [FHint.Signature, Length(FHint.Help.Signatures),
    FHint.Parameter, FHint.ParameterText, FHint.Text]);
  for mIndex := 0 to High(FHint.Help.Signatures) do
  begin
    Result := Result + Format(' | %d passt=%s mismatch=%s', [mIndex, BoolToStr(FSignature.OverloadFits(mIndex), True),
      BoolToStr(FHint.Help.Signatures[mIndex].TypeMismatch, True)]);
  end;
end;

{ Stand nach der Installation }

procedure TDpccTypingSituationsTests.InstalledStateTypingNeverOpensDotDoes;
const
  cLetterStages: array[0..12] of string = (cS2Te, cS2Query + 'Fie', cS2Name, cS2AsS, '  ShowM', cS3Open + 'Fo',
    cS3Co, cS4Cr, cS4Tr, cS4Dot + 'Ad', cS4Fin, cS4Fr, cS4En);
var
  mSettings: TDpccPluginSettings;
  mTyped: string;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.IsTrue(mSettings.ShowKeywords, 'Schlüsselwörter an');
  Assert.AreEqual(0, mSettings.AutoMinChars, 'completion.autoMinChars');
  Assert.IsTrue(mSettings.OpenAfterDot, 'Nach dem Punkt automatisch öffnen');
  Assert.IsTrue(mSettings.ParameterHints, 'Parameter-Hint bei ( und ,');
  Assert.IsTrue(mSettings.AutoParentheses, 'Klammern bei Methoden ergänzen');
  Assert.IsTrue(mSettings.AutoUses, 'uses-Eintrag beim Übernehmen');
  Assert.IsTrue(mSettings.IdeTemplates, 'Code-Vorlagen der IDE in der Liste');
  Assert.IsFalse(mSettings.ArgumentPlaceholders, 'Argumente nicht vorbelegt');
  // Der Punkt darf die Liste öffnen, mit ausgeschalteter Einstellung nicht.
  Assert.IsTrue(TDpccAutoOpen.TriggerAllowed('.', mSettings.OpenAfterDot), 'Punkt öffnet');
  Assert.IsFalse(TDpccAutoOpen.TriggerAllowed('.', False), 'Punkt öffnet nicht ohne die Einstellung');
  // Kein Buchstabe der vier Situationen öffnet die Liste; mit autoMinChars = 1 täte es jeder außerhalb eines
  // Literals und nicht hinter einem Punkt.
  for mTyped in cLetterStages do
  begin
    Assert.IsFalse(OpensWhenTyped(mTyped, mSettings.AutoMinChars), 'öffnet nicht: ' + Where(mTyped));
  end;
  Assert.IsTrue(OpensWhenTyped('  ShowM', 1), 'mit autoMinChars = 1 öffnet "  ShowM"');
  Assert.IsTrue(OpensWhenTyped(cS4Tr, 1), 'mit autoMinChars = 1 öffnet "  tr"');
  Assert.IsFalse(OpensWhenTyped(cS2Te, 1), 'hinter dem Punkt öffnet Tippen auch dann nicht (das tut der Punkt)');
  Assert.IsFalse(OpensWhenTyped(cS3InLiteral, 1), 'im Literal öffnet Tippen auch dann nicht');
end;

procedure TDpccTypingSituationsTests.InstalledStateDotParenAndCommaTriggerOutsideLiterals;

  function Dot(const ATyped: string; AOpenAfterDot: Boolean): Boolean;
  begin
    Result := TDpccAutoOpen.DotTrigger(BodyLineOf(ATyped), Length(BodyLineOf(ATyped)), AOpenAfterDot);
  end;

  function Paren(const ATyped: string; AParameterHints: Boolean): Boolean;
  begin
    Result := TDpccAutoOpen.SignatureTrigger(BodyLineOf(ATyped), Length(BodyLineOf(ATyped)), AParameterHints);
  end;

begin
  Assert.IsTrue(Dot(cS2Dot, True), '"edtName." öffnet');
  Assert.IsTrue(Dot(cS2Query, True), '"qryOrders." öffnet');
  Assert.IsTrue(Dot(cS2Field, True), 'der Punkt hinter dem Aufruf öffnet');
  Assert.IsTrue(Dot(cS4Type, True), '"TStringList." öffnet');
  Assert.IsFalse(Dot(cS2Dot, False), 'ohne „Nach dem Punkt automatisch öffnen“ nicht');
  Assert.IsFalse(Dot(cS3Inner + '''%d.', True), 'ein Punkt im Literal öffnet nicht');
  Assert.IsTrue(Paren(cS3Open, True), '"ShowMessage(" öffnet den Hint');
  Assert.IsTrue(Paren(cS3Inner, True), '"Format(" öffnet den Hint');
  Assert.IsTrue(Paren(cS3CommaOnly, True), 'das Komma hinter dem Literal öffnet den Hint');
  Assert.IsFalse(Paren(cS3Open, False), 'ohne „Parameter-Hint bei ( und ,“ nicht');
  Assert.IsFalse(Paren(cS3Inner + '''%d,', True), 'ein Komma im Literal öffnet nicht');
  Assert.IsFalse(Paren(cS3Inner + '''(', True), 'eine Klammer im Literal öffnet nicht');
end;

{ S2 }

procedure TDpccTypingSituationsTests.S2DotListShowsTheMembersOfTheEdit;
var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  OpenBody(cS2Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cEditMembers do
  begin
    Assert.IsTrue(FView.Find(mName, mItem), mName + ' in der Liste; ' + State);
  end;
  Assert.AreEqual('', FirstOf(cScopeNames), 'keine Variable, kein Member des Formulars; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituationsTests.S2DotListShowsOnlyMembersOfTheEdit;
begin
  OpenBody(cS2Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstOutside(cEditMembers, cObjectMembers), 'nur Member von TEdit und TObject; ' + State);
end;

procedure TDpccTypingSituationsTests.S2TodayPostfixTemplatesStandBehindTheMembers;
const
  cMembers = 'Clear SetFocus Enabled Tag Text TextHint Create Free FreeInstance Destroy ClassName ToString';
  cMemberCount = 12;
  cTemplateCount = 6;
begin
  OpenBody(cS2Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cMembers, FView.Names(cMemberCount), State);
  Assert.AreEqual(cMemberCount + cTemplateCount, FView.Count, 'zwölf Member und sechs Vorlagen');
  Assert.AreEqual('Clear', FView.SelectedName, 'vorgewählt');
  Assert.AreEqual(cMemberCount, FView.PlaceOf('tryf'), 'tryf direkt hinter den Membern');
  Assert.AreEqual(cMemberCount + 1, FView.PlaceOf('ifa'), 'ifa dahinter');
  Assert.IsTrue(FView.ItemAt(cMemberCount).Kind = TDpccItemKind.Snippet, 'tryf ist eine Vorlage');
end;

procedure TDpccTypingSituationsTests.S2TextIsPreselectedForTe;
begin
  OpenBody(cS2Te);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('Text', FView.SelectedName, State);
  Assert.AreEqual(0, FView.PlaceOf('Text'), 'Text an erster Stelle; ' + State);
  Assert.AreEqual(1, FView.PlaceOf('TextHint'), 'TextHint dahinter; ' + State);
  Assert.IsFalse(FController.Passive, 'Enter gehört der Liste');
  Assert.AreEqual('Text', AcceptedText(BodyLineOf(cS2Te)), 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('Text', FCommitted, 'Enter übernimmt Text');
end;

procedure TDpccTypingSituationsTests.S2AfterTheAssignmentFittingEntriesLead;
var
  mPlace, mLastFitting, mFirstOther: Integer;
begin
  OpenBody(cS2Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  mLastFitting := -1;
  mFirstOther := FView.Count;
  for mPlace := FView.Count - 1 downto 0 do
  begin
    if FView.ItemAt(mPlace).Fits then
    begin
      if mLastFitting < 0 then
      begin
        mLastFitting := mPlace;
      end;
    end
    else
    begin
      mFirstOther := mPlace;
    end;
  end;
  Assert.IsTrue(mLastFitting >= 0, 'Einträge, die zu string passen; ' + State);
  Assert.IsTrue(FView.ItemAt(0).Fits, 'der erste Eintrag passt zu string; ' + State);
  Assert.IsTrue(mLastFitting < mFirstOther,
    Format('passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [mLastFitting,
    mFirstOther, State]));
end;

procedure TDpccTypingSituationsTests.S2TodayFormComponentsLeadAfterTheAssignment;
const
  cToday = 'edtName btnLoad qryOrders qryOrdersID Caption ClassName ToString Format IntToStr Trim Count sl';
  cComponents = 4;
  cFitting = 6;
var
  mPlace: Integer;
begin
  OpenBody(cS2Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cToday, FView.Names(cShown), State);
  Assert.AreEqual('edtName', FView.SelectedName, 'vorgewählt');
  for mPlace := 0 to cComponents - 1 do
  begin
    Assert.IsFalse(FView.ItemAt(mPlace).Fits, FView.ItemAt(mPlace).Name + ': ohne Marke "passt"');
  end;
  for mPlace := cComponents to cComponents + cFitting - 1 do
  begin
    Assert.IsTrue(FView.ItemAt(mPlace).Fits, FView.ItemAt(mPlace).Name + ': passt zu string');
  end;
  Assert.IsFalse(FView.ItemAt(cComponents + cFitting).Fits, 'Count passt nicht zu string');
end;

procedure TDpccTypingSituationsTests.S2AcceptingFieldByNameSetsParentheses;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS2Query + 'Fie');
  Assert.IsTrue(FView.Find('FieldByName', mItem), 'FieldByName in der Liste; ' + State);
  Assert.IsTrue(mItem.HasParameters, 'Routine mit Parametern');
  Assert.IsTrue(SetsParentheses(mItem, TDpccPluginSettings.Defaults.AutoParentheses), 'Klammern nach Enter');
end;

procedure TDpccTypingSituationsTests.S2LiteralListShowsTheFieldNamesOfTheQuery;
const
  cFieldNames: array[0..2] of string = ('ID', 'NAME', 'TOTAL');

  function InDataName(const ATyped: string): Boolean;
  begin
    Result := TDpccWord.InDataNameString(BodyLineOf(ATyped), Length(BodyLineOf(ATyped)));
  end;

var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  // Die Stelle zählt als Feldname einer Datenmenge: Dort öffnet das Plugin trotz Zeichenkette.
  Assert.IsTrue(InDataName(cS2Quote), 'nach dem Hochkomma');
  Assert.IsTrue(InDataName(cS2Name), 'im Namen');
  Assert.IsFalse(InDataName(cS3InLiteral), 'das Literal von Format zählt nicht dazu');
  OpenBody(cS2Quote);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cFieldNames do
  begin
    Assert.IsTrue(FView.Find(mName, mItem), mName + ' in der Liste; ' + State);
    Assert.AreEqual('qryOrders', mItem.DataSet, mName + ': Datenmenge');
  end;
  Assert.AreEqual('', FirstOutside(cFieldNames, []), 'nur Feldnamen; ' + State);
  OpenBody(cS2Name);
  Assert.AreEqual('NAME', FView.SelectedName, State);
  Assert.AreEqual('NAME', AcceptedText(BodyLineOf(cS2Name)), 'eingesetzter Text');
end;

procedure TDpccTypingSituationsTests.S2CallResultListShowsMembersOfTheField;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS2Field, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('AsString', mItem), 'AsString in der Liste; ' + State);
  Assert.AreEqual('', FirstOutside(cFieldMembers, cObjectMembers), 'nur Member von TField und TObject; ' + State);
  Assert.AreEqual('', FirstOf(cScopeNames), 'keine Variable, kein Member des Formulars; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituationsTests.S2AsStringLeadsBecauseTheTargetIsAString;
const
  cOthers: array[0..2] of string = ('AsBoolean', 'AsFloat', 'AsInteger');
var
  mOther: string;
begin
  OpenBody(cS2Field, '.');
  Assert.IsTrue(FView.PlaceOf('AsString') >= 0, 'AsString in der Liste; ' + State);
  for mOther in cOthers do
  begin
    Assert.IsTrue(FView.PlaceOf('AsString') < FView.PlaceOf(mOther), 'AsString vor ' + mOther + '; ' + State);
  end;
  OpenBody(cS2Field + 'As');
  Assert.AreEqual('AsString', FView.SelectedName, 'bei As: ' + State);
  Assert.AreEqual(0, FView.PlaceOf('AsString'), 'bei As an erster Stelle; ' + State);
end;

procedure TDpccTypingSituationsTests.S2TodayConversionsStandInDeclarationOrder;
begin
  OpenBody(cS2Field, '.');
  Assert.AreEqual('Clear IsNull AsBoolean AsFloat AsInteger AsString FieldName', FView.Names(7), State);
  Assert.AreEqual('Clear', FView.SelectedName, 'vorgewählt nach dem Punkt');
  OpenBody(cS2Field + 'A');
  Assert.AreEqual('AsFloat AsString AsBoolean AsInteger Clear FieldName ClassName Create FreeInstance',
    FView.Names(cShown), State);
  Assert.AreEqual('AsFloat', FView.SelectedName, 'vorgewählt bei A');
  OpenBody(cS2Field + 'As');
  Assert.AreEqual('AsFloat AsString AsBoolean AsInteger ClassName', FView.Names(cShown), State);
  Assert.AreEqual('AsFloat', FView.SelectedName, 'vorgewählt bei As');
end;

procedure TDpccTypingSituationsTests.S2AsStringIsPreselectedForAsS;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS2AsS);
  Assert.AreEqual('AsString', FView.SelectedName, State);
  Assert.AreEqual('AsString', AcceptedText(BodyLineOf(cS2AsS)), 'eingesetzter Text');
  Assert.IsTrue(FController.SelectedItem(mItem), 'vorgewählt');
  Assert.IsFalse(SetsParentheses(mItem, TDpccPluginSettings.Defaults.AutoParentheses), 'keine Klammern');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('AsString', FCommitted, 'Enter übernimmt AsString');
end;

{ S3 }

procedure TDpccTypingSituationsTests.S3ShowMessageIsPreselectedForShowM;
begin
  OpenBody('  ShowM');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('ShowMessage', FView.SelectedName, State);
  Assert.AreEqual('ShowMessage', AcceptedText('  ShowM'), 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('ShowMessage', FCommitted, 'Enter übernimmt ShowMessage');
end;

procedure TDpccTypingSituationsTests.S3AcceptingARoutineWithParametersSetsParentheses;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody('  ShowM');
  Assert.IsTrue(FView.Find('ShowMessage', mItem), 'ShowMessage in der Liste; ' + State);
  Assert.IsTrue(mItem.HasParameters, 'Routine mit Parametern');
  Assert.IsTrue(TDpccPluginSettings.Defaults.AutoParentheses, 'nach der Installation an');
  Assert.IsTrue(SetsParentheses(mItem, True), 'Enter setzt "(|)"');
  Assert.IsFalse(SetsParentheses(mItem, True, '('), 'nicht, wenn schon "(" folgt');
  Assert.IsFalse(SetsParentheses(mItem, False), 'nicht mit ausgeschalteter Einstellung');
  // Über ein Commit-Zeichen (etwa "(" selbst) bleibt das Zeichen stehen, dpcc setzt keine Klammern.
  Assert.IsFalse(TDpccParentheses.OnCommit(True, True, False, mItem.HasTextEdit, True, mItem.HasParameters, #0),
    'nicht über ein Commit-Zeichen');
end;

procedure TDpccTypingSituationsTests.S3HintAfterTheOpenParen;
begin
  HintShows(cS3Open, 'ShowMessage', 0, 'Msg');
  Assert.AreEqual(1, Length(FHint.Help.Signatures), 'eine Signatur; ' + HintState);
end;

procedure TDpccTypingSituationsTests.S3HintShowsTheInnermostRoutine;
begin
  HintShows(cS3Inner, 'Format', 0, 'Format');
  Assert.IsFalse(FHint.Text.Contains('ShowMessage'), 'nicht die äußere; ' + HintState);
  // Solange der Name der inneren Routine getippt wird, gilt noch die äußere.
  HintShows(cS3Open + 'Format', 'ShowMessage', 0, 'Msg');
end;

procedure TDpccTypingSituationsTests.S3HintHoldsAllOverloads;
begin
  HintBody(cS3Inner);
  Assert.IsTrue(FHint.Shown, 'Hint offen');
  Assert.AreEqual(2, Length(FHint.Help.Signatures), HintState);
  Assert.IsTrue(FHint.Help.Signatures[0].Label_.Contains('Format(') and
    FHint.Help.Signatures[1].Label_.Contains('Format('), 'beide Format; ' + HintState);
  Assert.IsTrue(FSignature.OverloadFits(0) and FSignature.OverloadFits(1), 'noch passen beide; ' + HintState);
end;

procedure TDpccTypingSituationsTests.S3HintShowsTheOverloadFittingTheInput;
begin
  HintBody(cS3ListClosed);
  Assert.IsTrue(FHint.Shown, 'Hint offen');
  Assert.IsFalse(FHint.Text.Contains('AFormatSettings'), 'zwei Argumente: die kurze Überladung; ' + HintState);
  HintBody(cS3ListClosed + ', ');
  Assert.IsTrue(FHint.Shown, 'Hint offen');
  Assert.IsTrue(FHint.Text.Contains('AFormatSettings'), 'drittes Argument: die mit AFormatSettings; ' + HintState);
  Assert.AreEqual(2, FHint.Parameter, 'dritter Parameter; ' + HintState);
  Assert.IsTrue(FHint.ParameterText.Contains('AFormatSettings'), HintState);
end;

procedure TDpccTypingSituationsTests.S3HintParameterMovesWithTheComma;
begin
  HintShows(cS3Inner, 'Format', 0, 'Format');
  HintShows(cS3Literal, 'Format', 0, 'Format');
  HintShows(cS3CommaOnly, 'Format', 1, 'Args');
  HintShows(cS3Comma, 'Format', 1, 'Args');
  HintShows(cS3Bracket, 'Format', 1, 'Args');
  HintShows(cS3Count, 'Format', 1, 'Args');
  HintShows(cS3ListClosed, 'Format', 1, 'Args');
end;

procedure TDpccTypingSituationsTests.S3HintStaysInsideTheLiteral;
begin
  HintShows(cS3Inner + '''', 'Format', 0, 'Format');
  HintShows(cS3InLiteral, 'Format', 0, 'Format');
  HintShows(cS3Inner + '''%d, Auf', 'Format', 0, 'Format');
  HintShows(cS3Inner + '''(%d) Auf', 'Format', 0, 'Format');
end;

procedure TDpccTypingSituationsTests.S3NoListInsideTheLiteral;
begin
  OpenBody(cS3InLiteral);
  Assert.IsFalse(FView.Shown, Where(cS3InLiteral) + State);
  OpenBody(cS3Inner + '''');
  Assert.IsFalse(FView.Shown, Where(cS3Inner + '''') + State);
end;

procedure TDpccTypingSituationsTests.S3TodayTheListOpensRightAfterTheQuote;
const
  cToday = 'edtName btnLoad qryOrders qryOrdersID Caption ClassName ToString Format IntToStr Trim Count sl';
begin
  OpenBody(cS3Inner + '''');
  Assert.IsTrue(FView.Shown, Where(cS3Inner + '''') + State);
  Assert.AreEqual(cToday, FView.Names(cShown), State);
  Assert.AreEqual('edtName', FView.SelectedName, 'vorgewählt');
  OpenBody(cS3InLiteral);
  Assert.IsFalse(FView.Shown, Where(cS3InLiteral) + State);
  Assert.IsTrue(FView.Empty, Where(cS3InLiteral) + 'kein Eintrag passt zu "Auf"; ' + State);
end;

procedure TDpccTypingSituationsTests.S3NoListInsideTheLiteralWithResourceStringsOff;
var
  mSettings: TCompletionSettings;
begin
  mSettings := TCompletionSettings.Default;
  mSettings.ResourceStrings := False;
  FServer.Settings := mSettings;
  OpenBody(cS3InLiteral);
  Assert.IsFalse(FView.Shown, Where(cS3InLiteral) + State);
end;

procedure TDpccTypingSituationsTests.S3LocalCountIsPreselectedForCo;
begin
  OpenBody(cS3Co);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('Count', FView.SelectedName, State);
  Assert.AreEqual('Count', AcceptedText(BodyLineOf(cS3Co)), 'eingesetzter Text');
end;

procedure TDpccTypingSituationsTests.S3HintReturnsToTheOuterRoutine;
begin
  HintShows(cS3InnerClosed, 'ShowMessage', 0, 'Msg');
end;

procedure TDpccTypingSituationsTests.S3HintClosesAfterTheOuterParen;
begin
  HintBody(cS3InnerClosed);
  Assert.IsTrue(FHint.Shown, 'vor der letzten Klammer offen');
  HintBody(cS3OuterClosed);
  Assert.IsFalse(FHint.Shown, Where(cS3OuterClosed) + HintState);
  HintBody(cS3Done);
  Assert.IsFalse(FHint.Shown, Where(cS3Done) + HintState);
end;

{ S4 }

procedure TDpccTypingSituationsTests.S4TypeDotListShowsNoInstanceMembers;
const
  cInstanceMembers: array[0..8] of string = ('Add', 'Clear', 'Sort', 'CaseSensitive', 'Count', 'Sorted', 'Free',
    'FreeInstance', 'ToString');
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS4Type, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('Create', mItem), 'Create in der Liste; ' + State);
  Assert.IsTrue(FView.Find('ClassName', mItem), 'ClassName in der Liste; ' + State);
  Assert.AreEqual('', FirstOf(cInstanceMembers), 'kein Instanz-Member; ' + State);
  Assert.AreEqual('', FirstOf(cScopeNames), 'keine Variable; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituationsTests.S4TypeDotListShowsNoDestructor;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS4Type, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsFalse(FView.Find('Destroy', mItem), 'kein Destruktor; ' + State);
end;

procedure TDpccTypingSituationsTests.S4TodayTypeDotListShowsTheDestructor;
begin
  OpenBody(cS4Type, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('Create Destroy ClassName', FView.Names(cShown), State);
  Assert.AreEqual('Create', FView.SelectedName, 'vorgewählt');
end;

procedure TDpccTypingSituationsTests.S4CreateIsPreselectedForCr;
begin
  OpenBody(cS4Cr);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('Create', FView.SelectedName, State);
  Assert.AreEqual(0, FView.PlaceOf('Create'), 'Create an erster Stelle; ' + State);
  Assert.AreEqual('Create', AcceptedText(BodyLineOf(cS4Cr)), 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('Create', FCommitted, 'Enter übernimmt Create');
end;

procedure TDpccTypingSituationsTests.S4TryIsPreselectedForTr;
begin
  OpenBody(cS4Tr);
  Assert.IsTrue(KeywordSelected('try'), Where(cS4Tr) + State);
  Assert.AreEqual('try', AcceptedText(BodyLineOf(cS4Tr)), 'eingesetzter Text');
  OpenBody(cS4Try);
  Assert.IsTrue(KeywordSelected('try'), Where(cS4Try) + State);
end;

procedure TDpccTypingSituationsTests.S4FinallyIsPreselectedForFin;
begin
  OpenBody(cS4Fin);
  Assert.IsTrue(KeywordSelected('finally'), Where(cS4Fin) + State);
  Assert.AreEqual('finally', AcceptedText(BodyLineOf(cS4Fin)), 'eingesetzter Text');
end;

procedure TDpccTypingSituationsTests.S4EndIsPreselectedForEn;
begin
  OpenBody(cS4En);
  Assert.IsTrue(KeywordSelected('end'), Where(cS4En) + State);
  Assert.AreEqual('end', AcceptedText(BodyLineOf(cS4En)), 'eingesetzter Text');
  OpenBody(cS4End);
  Assert.IsTrue(KeywordSelected('end'), Where(cS4End) + State);
end;

procedure TDpccTypingSituationsTests.S4TodayEdtNameIsPreselectedForEn;
begin
  OpenBody(cS4En);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('edtName end Enabled Sender', FView.Names(4), State);
  Assert.AreEqual('edtName', FView.SelectedName, 'vorgewählt bei en');
  Assert.AreEqual('edtName', AcceptedText(BodyLineOf(cS4En)), 'eingesetzter Text');
  OpenBody(cS4End);
  Assert.IsTrue(KeywordSelected('end'), Where(cS4End) + State);
end;

procedure TDpccTypingSituationsTests.S4CodeTemplatesStandBesideTheKeyword;
var
  mItem: TDpccCompletionItem;
begin
  FTemplates := StatementTemplates;
  OpenBody(cS4Tr);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('tryf', mItem), 'Vorlage tryf in der Liste; ' + State);
  Assert.AreEqual('tryf', mItem.CodeTemplate, 'als Code-Vorlage');
  Assert.IsTrue(FView.Find('trye', mItem), 'Vorlage trye in der Liste; ' + State);
  // Der erste Eintrag namens try ist das Schlüsselwort, die gleichnamige Vorlage steht dahinter.
  Assert.IsTrue(FView.Find('try', mItem), 'try in der Liste; ' + State);
  Assert.IsTrue((mItem.Kind = TDpccItemKind.Keyword) and (mItem.CodeTemplate = ''),
    'das Schlüsselwort try vor der Vorlage try; ' + State);
  Assert.IsTrue(FView.PlaceOf('try') < FView.PlaceOf('tryf'), 'try vor tryf; ' + State);
  // Nach einem Punkt gibt es keine Vorlagen.
  OpenBody(cS4Cr);
  Assert.AreEqual('', FirstTemplate, 'hinter dem Punkt keine Vorlage; ' + State);
end;

procedure TDpccTypingSituationsTests.S4InstanceDotListShowsTheMembersOfTheList;
var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  OpenBody(cS4Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cListMembers do
  begin
    Assert.IsTrue(FView.Find(mName, mItem), mName + ' in der Liste; ' + State);
  end;
  Assert.IsTrue(FView.Find('Free', mItem), 'Free in der Liste; ' + State);
  Assert.AreEqual('', FirstOf(cScopeNames), 'keine Variable; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituationsTests.S4InstanceDotListShowsInstanceMembers;
begin
  OpenBody(cS4Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstOutside(cListMembers, cObjectMembers), 'nur Member von TStringList und TObject; ' + State);
end;

procedure TDpccTypingSituationsTests.S4TodayPostfixTemplatesStandBehindTheMembersOfTheList;
const
  cMembers = 'Create Destroy Add Clear Sort CaseSensitive Count Sorted Free FreeInstance ClassName ToString';
  cMemberCount = 12;
  cTemplateCount = 6;
begin
  OpenBody(cS4Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cMembers, FView.Names(cMemberCount), State);
  Assert.AreEqual(cMemberCount + cTemplateCount, FView.Count, 'zwölf Member und sechs Vorlagen');
  Assert.AreEqual('Create', FView.SelectedName, 'vorgewählt');
  Assert.AreEqual(cMemberCount, FView.PlaceOf('tryf'), 'tryf direkt hinter den Membern');
  Assert.AreEqual(cMemberCount + 1, FView.PlaceOf('ifa'), 'ifa dahinter');
end;

procedure TDpccTypingSituationsTests.S4AddIsPreselectedForAd;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS4Dot + 'Ad');
  Assert.AreEqual('Add', FView.SelectedName, State);
  Assert.IsTrue(FController.SelectedItem(mItem), 'vorgewählt');
  Assert.IsTrue(SetsParentheses(mItem, TDpccPluginSettings.Defaults.AutoParentheses), 'Klammern nach Enter');
end;

procedure TDpccTypingSituationsTests.S4FreeIsPreselectedForFr;
var
  mItem: TDpccCompletionItem;
begin
  OpenBody(cS4Fr);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('Free', FView.SelectedName, State);
  Assert.AreEqual(0, FView.PlaceOf('Free'), 'Free an erster Stelle; ' + State);
  Assert.AreEqual('Free', AcceptedText(BodyLineOf(cS4Fr)), 'eingesetzter Text');
  Assert.IsTrue(FController.SelectedItem(mItem), 'vorgewählt');
  Assert.IsFalse(SetsParentheses(mItem, TDpccPluginSettings.Defaults.AutoParentheses), 'keine Klammern');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('Free', FCommitted, 'Enter übernimmt Free');
end;

{ S5 }

procedure TDpccTypingSituationsTests.S5TypeOfAnUnusedUnitCarriesTheUnitTag;
var
  mItem: TDpccCompletionItem;
begin
  OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TStringL'));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('TStringList', mItem), 'TStringList in der Liste; ' + State);
  Assert.IsFalse(mItem.UnitUsed, 'Unit nicht eingebunden');
  Assert.AreEqual(cClassesUnit, TDpccItemPresentation.MissingUnit(mItem), 'fehlende Unit');
  Assert.IsTrue(TDpccItemPresentation.TagText(mItem).Contains('+ ' + cClassesUnit),
    'Marke "+ System.Classes"; Marken: ' + TDpccItemPresentation.TagText(mItem));
  Assert.IsTrue(Length(mItem.AdditionalEdits) > 0, 'bringt den uses-Eintrag mit');
end;

procedure TDpccTypingSituationsTests.S5ValidEntriesStandBeforeThoseNeedingAUnit;
var
  mItem: TDpccCompletionItem;
begin
  OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TStringL'));
  Assert.IsTrue(FView.PlaceOf('TStringLayout') >= 0, 'TStringLayout in der Liste; ' + State);
  Assert.IsTrue(FView.PlaceOf('TStringLayout') < FView.PlaceOf('TStringList'),
    'TStringLayout vor TStringList; ' + State);
  Assert.AreEqual('TStringLayout', FView.SelectedName, State);
  Assert.IsTrue(FView.Find('TStringLayout', mItem) and (TDpccItemPresentation.MissingUnit(mItem) = ''),
    'TStringLayout gilt ohne Zutun');
  OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TStringLi'));
  Assert.AreEqual('TStringList', FView.SelectedName, 'bei TStringLi: ' + State);
end;

procedure TDpccTypingSituationsTests.S5ValidEntriesStandBeforeThoseNeedingAUnitForTS;
var
  mPlace, mLastValid, mFirstMissing: Integer;
begin
  OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TS'));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  mLastValid := -1;
  mFirstMissing := FView.Count;
  for mPlace := FView.Count - 1 downto 0 do
  begin
    if TDpccItemPresentation.MissingUnit(FView.ItemAt(mPlace)) <> '' then
    begin
      mFirstMissing := mPlace;
    end
    else if mLastValid < 0 then
    begin
      mLastValid := mPlace;
    end;
  end;
  Assert.IsTrue(mFirstMissing < FView.Count, 'es gibt Einträge mit der Marke "+ Unit"; ' + State);
  Assert.IsTrue(mLastValid < mFirstMissing,
    Format('gültige vor denen mit "+ Unit" (letzter gültiger an %d, erster mit Marke an %d); %s', [mLastValid,
    mFirstMissing, State]));
end;

procedure TDpccTypingSituationsTests.S5TodayPrefixHitsOfUnusedUnitsPrecedeValidFuzzyHits;
const
  cToday = 'TStringLayout TStrings TSQLQuery TStringList TStringStream ToString IntToStr TFormatSettings ' +
    'TDataSet SetString ShortString PShortString';
var
  mItem: TDpccCompletionItem;
begin
  OpenReport(cS5UsesDialogs, '', cS5UsesSysUtils, '', ReportBodyLine('TS'));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cToday, FView.Names(cShown), State);
  Assert.AreEqual('TStringLayout', FView.SelectedName, 'vorgewählt');
  Assert.IsTrue(FView.Find('TStrings', mItem) and (TDpccItemPresentation.MissingUnit(mItem) = cClassesUnit),
    'TStrings braucht System.Classes');
  Assert.IsTrue(FView.Find('ToString', mItem) and (TDpccItemPresentation.MissingUnit(mItem) = ''),
    'ToString gilt ohne Zutun');
end;

procedure TDpccTypingSituationsTests.S5TypeOfAUsedUnitCarriesNoUnitTag;
var
  mItem: TDpccCompletionItem;
begin
  OpenReport(cS5UsesClasses, '', cS5UsesSysUtils, '', ReportBodyLine('TStringL'));
  Assert.IsTrue(FView.Find('TStringList', mItem), 'TStringList in der Liste; ' + State);
  Assert.AreEqual('', TDpccItemPresentation.MissingUnit(mItem), 'keine fehlende Unit');
  Assert.IsFalse(TDpccItemPresentation.TagText(mItem).Contains('+ '),
    'keine Marke "+ Unit"; Marken: ' + TDpccItemPresentation.TagText(mItem));
  Assert.AreEqual(0, Length(mItem.AdditionalEdits), 'kein uses-Eintrag');
end;

procedure TDpccTypingSituationsTests.S5UsesClauseListShowsOnlyUnitsNotYetThere;
var
  mItem: TDpccCompletionItem;
  mPlace: Integer;
begin
  OpenReport(UsesLine('Sys'), '', '', '', '');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find(cClassesUnit, mItem), 'System.Classes in der Liste; ' + State);
  Assert.IsTrue(FView.Find(cSysUtilsUnit, mItem), 'System.SysUtils in der Liste; ' + State);
  for mPlace := 0 to FView.Count - 1 do
  begin
    Assert.IsTrue(FView.ItemAt(mPlace).Kind = TDpccItemKind.Unit_,
      FView.ItemAt(mPlace).Name + ' ist eine Unit; ' + State);
  end;
  OpenReport('uses' + cEol + '  System.SysUtils, Sys' + cCursor + cEol + cEol, '', '', '', '');
  Assert.IsFalse(FView.Find(cSysUtilsUnit, mItem), 'System.SysUtils steht schon in der Klausel; ' + State);
  Assert.IsTrue(FView.Find(cClassesUnit, mItem), 'System.Classes weiter in der Liste; ' + State);
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccTypingSituationsTests);

end.
