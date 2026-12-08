unit dpcc.Core.Completion.TypingSituations2.Tests;

// Vier weitere Tippsituationen gegen die Liste und den Parameter-Hint des Plugins, wie der Entwickler sie in der IDE
// sieht: Die Antwort des Servers (dpcc.Common.Lsp.Completion.TypingSituations2.Fixture) geht durch die Umsetzung des
// Plugins (ItemsFromLsp, HelpFromLsp) in den Controller der Liste bzw. des Hints; geprüft wird, was vorn steht, was
// vorgewählt ist und was Übernehmen einsetzt.
//   S6  Schleife:            for i := 0 to List.Count - 1 do / for item in List do / while not qry.Eof do … qry.Next;
//   S7  Bedingung:           if Assigned(x) and (x.Count > 0) then … else … / if not FLoaded then
//   S8  Aufzählung:          Align := alClient; / case Kind of … end; / Anchors := [akLeft, akTop]; / if Align = al…
//   S9  Ereignis zuweisen:   btnOk.OnClick := btnOkClick; / OnClick := nil; / btnNew := TButton.Create(Self); …
// Stand nach der Installation (TDpccPluginSettings.Defaults) wie in dpcc.Core.Completion.TypingSituations.Tests; von
// dort kommen auch die Attrappen für Liste, Quelle und Hint (TSituationView, TSituationProvider, TSituationHint).
// Erwartungen des Entwicklers stehen als eigene Tests, ihr Name beginnt mit der Situation. Wo das Plugin anders
// antwortet, bleibt die Erwartung stehen und wird mit [Ignore('Befund: …')] stillgelegt; daneben hält dann ein
// aktiver Test "…Today…" fest, was heute kommt.
// Nicht hier, weil nur in der IDE prüfbar: der Tastendruck selbst, das Fenster der Liste und des Hints, das
// Einsetzen in den Editor (Klammern, Menge, neue Methode samt Deklaration) und die echten Code-Vorlagen der IDE
// (hier nur Abschriften).

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Templates,
  dpcc.Core.Signature.Contract,
  dpcc.Core.Signature.Controller,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture,
  dpcc.Common.Lsp.Completion.TypingSituations2.Fixture,
  dpcc.Core.Completion.TypingSituations.Tests;

const
  cFindingFuzzyComponentSelected =
    'Befund: vorgewählt ist eine Komponente des Formulars, die das Getippte nur irgendwo im Namen trägt (edtFilter ' +
    'bei i, t, d und F; btnCancel bei an, el und ca; btnOk bei n und o); Enter setzt die Komponente ein';
  cFindingComponentsLeadAfterIf =
    'Befund: nach "if " stehen die vier Komponenten des Formulars (edtFilter, btnOk, btnCancel, qry) vor den ' +
    'Einträgen, die einen Wahrheitswert liefern; vorgewählt ist edtFilter';
  cFindingHandlerOrder =
    'Befund: rechts von "btnOk.OnClick := " ist FormCreate vorgewählt, die erste deklarierte Methode; btnOkClick ' +
    'steht an zweiter Stelle';
  cFindingNoNilForEvent =
    'Befund: rechts von "OnClick := " fehlt nil; bei ni bleibt nur das Angebot einer neuen Methode stehen und ist ' +
    'vorgewählt, Enter legt die Methode frmOrderListClick an';

type
  [TestFixture]
  TDpccTypingSituations2Tests = class
  private
    FServer: TSituation2Server;
    FView: TSituationView;
    FViewRef: IDpccCompletionView;
    FProvider: TSituationProvider;
    FProviderRef: IDpccCompletionProvider;
    FController: TDpccCompletionController;
    /// <summary>Was die Liste zuletzt übernommen hat; FCommits zählt die Übernahmen.</summary>
    FCommitted: TDpccCompletionItem;
    FCommits: Integer;
    FHint: TSituationHint;
    FHintRef: IDpccSignatureView;
    FSignature: TDpccSignatureController;
    /// <summary>Abschriften von Code-Vorlagen, wie die IDE sie liefert; leer = ohne Vorlagen.</summary>
    FTemplates: TArray<TDpccCodeTemplate>;
    /// <summary>Liste hinter ATyped im Rumpf von FormCreate öffnen: ATrigger = '' wie Strg+Leertaste, sonst nach
    /// diesem Zeichen von selbst.</summary>
    procedure Open(const ATyped: string; const ATrigger: string = '');
    procedure CloseList;
    /// <summary>Parameter-Hint hinter ATyped wie nach "(" oder ",": Aufruf lokal suchen, Server fragen, zeigen.
    /// Ohne offenen Aufruf an der Stelle schließt der Hint, wie im Editor.</summary>
    procedure Hint(const ATyped: string);
    /// <summary>Der Hint hinter ATyped zeigt die Routine ARoutine, hervorgehoben ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HintShows(const ATyped, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt (ohne
    /// Klammern); das getippte Wort, wenn nichts vorgewählt ist.</summary>
    function AcceptedText(const ATyped: string): string;
    /// <summary>Setzt Übernehmen von AItem mit Enter "(|)" dahinter? AEnabled: Option „Klammern bei Methoden
    /// ergänzen“; ANextChar: Zeichen hinter dem Cursor.</summary>
    function SetsParentheses(const AItem: TDpccCompletionItem; AEnabled: Boolean; ANextChar: Char = #0): Boolean;
    /// <summary>Öffnet das Tippen des letzten Zeichens von ATyped die Liste, wenn completion.autoMinChars den
    /// Wert AMinChars hat?</summary>
    function OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
    /// <summary>Erster gezeigter Name aus ANames; '' ohne.</summary>
    function FirstOf(const ANames: array of string): string;
    /// <summary>Erster gezeigter Name der Art AKind; '' ohne.</summary>
    function FirstOfKind(AKind: TDpccItemKind): string;
    /// <summary>Die ersten ACount gezeigten Namen ohne Angebote, die mehr tun als einen Namen einzusetzen (neue
    /// Methode, alle Zweige einfügen), durch Leerzeichen getrennt.</summary>
    function NamesWithoutActions(ACount: Integer): string;
    /// <summary>Der vorgewählte Eintrag heißt AName und ist ein Schlüsselwort.</summary>
    function KeywordSelected(const AName: string): Boolean;
    /// <summary>Hinter ATyped ist das Schlüsselwort AWord vorgewählt; Übernehmen setzt es ein.</summary>
    procedure SelectsKeyword(const ATyped, AWord: string);
    /// <summary>Hinter ATyped ist AName vorgewählt; Übernehmen setzt den Namen ein, Enter übernimmt den Eintrag.
    /// </summary>
    procedure Selects(const ATyped, AName: string);
    /// <summary>Wählt den gezeigten Eintrag AName wie mit den Pfeiltasten.</summary>
    procedure SelectNamed(const AName: string);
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

    /// <summary>Stand nach der Installation: Kein Buchstabe der vier Situationen öffnet die Liste von selbst, der
    /// Punkt öffnet sie, die Klammer eines Aufrufs öffnet den Parameter-Hint.</summary>
    [Test]
    procedure InstalledStateTypingNeverOpensDotAndParenDo;

    { S6: fo ▸ for i := 0 t ▸ to List. ▸ Co ▸ Count - 1 d ▸ do / for item i ▸ in List do /
      wh ▸ while not qry. ▸ Eo ▸ Eof do … qry. ▸ Ne ▸ Next; }

    /// <summary>Bei fo ist das Schlüsselwort for vorgewählt.</summary>
    [Test]
    procedure S6ForIsPreselectedForFo;
    /// <summary>Bei "for i" ist die lokale Variable i vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S6LoopVariableIsPreselectedForI;
    /// <summary>Heute: bei "for i" ist edtFilter vorgewählt, die Variable i steht dahinter.</summary>
    [Test]
    procedure S6TodayAComponentIsPreselectedForI;
    /// <summary>Hinter dem Startwert ist bei t das Schlüsselwort to vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S6ToIsPreselectedForT;
    /// <summary>Heute: hinter dem Startwert ist bei t edtFilter vorgewählt; to steht hinter den drei Komponenten
    /// und ist erst beim ganzen Wort vorgewählt.</summary>
    [Test]
    procedure S6TodayAComponentIsPreselectedForT;
    /// <summary>Nach "List." zeigt die Liste die Member mit Count, keine lokalen Variablen und keine
    /// Schlüsselwörter.</summary>
    [Test]
    procedure S6DotListShowsCountBehindTheList;
    /// <summary>Bei Co ist Count vorgewählt; Enter übernimmt Count ohne Klammern.</summary>
    [Test]
    procedure S6CountIsPreselectedForCo;
    /// <summary>Am Ende des Schleifenkopfs ist bei d das Schlüsselwort do vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S6DoIsPreselectedForD;
    /// <summary>Heute: am Ende des Schleifenkopfs ist bei d edtFilter vorgewählt, do steht dahinter.</summary>
    [Test]
    procedure S6TodayAComponentIsPreselectedForD;
    /// <summary>Hinter "for item " ist bei i das Schlüsselwort in vorgewählt: Dort kann nur in folgen.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S6InIsPreselectedBehindTheElementVariable;
    /// <summary>Heute: hinter "for item " ist bei i edtFilter vorgewählt; in steht an fünfter Stelle und ist erst
    /// beim ganzen Wort vorgewählt.</summary>
    [Test]
    procedure S6TodayAComponentIsPreselectedBehindTheElementVariable;
    /// <summary>Bei wh ist das Schlüsselwort while vorgewählt.</summary>
    [Test]
    procedure S6WhileIsPreselectedForWh;
    /// <summary>Bei Eo hinter "qry." ist Eof vorgewählt.</summary>
    [Test]
    procedure S6EofIsPreselectedForEo;
    /// <summary>Im Schleifenrumpf ist bei Ne hinter "qry." Next vorgewählt, eine Routine ohne Parameter.</summary>
    [Test]
    procedure S6NextIsPreselectedForNe;
    /// <summary>Mit den Code-Vorlagen der IDE stehen bei fo neben dem Schlüsselwort for die Vorlagen for, forb und
    /// forin, bei wh neben while die Vorlagen while und whileb; das Schlüsselwort steht vor der gleichnamigen
    /// Vorlage.</summary>
    [Test]
    procedure S6CodeTemplatesStandBesideTheLoopKeywords;

    { S7: if As ▸ Assigned( ▸ x) an ▸ and (x.Count > 0) th ▸ then / x.Clear / el ▸ else / Close;
      if n ▸ not F ▸ FLoaded then / be ▸ begin … en ▸ end; }

    /// <summary>Beim ganzen Wort if ist das Schlüsselwort vorgewählt.</summary>
    [Test]
    procedure S7IfIsPreselectedForTheWholeWord;
    /// <summary>Nach "if " stehen die Einträge vorn, die einen Wahrheitswert liefern.</summary>
    [Test]
    [Ignore(cFindingComponentsLeadAfterIf)]
    procedure S7BooleanEntriesLeadAfterIf;
    /// <summary>Heute: nach "if " stehen die vier Komponenten vorn, dahinter die Einträge mit Wahrheitswert.
    /// </summary>
    [Test]
    procedure S7TodayFormComponentsLeadAfterIf;
    /// <summary>Bei As ist Assigned vorgewählt; Enter übernimmt es und setzt die Klammern.</summary>
    [Test]
    procedure S7AssignedIsPreselectedForAs;
    /// <summary>Nach "Assigned(" zeigt der Hint Assigned mit seinem Parameter.</summary>
    [Test]
    procedure S7HintShowsAssigned;
    /// <summary>Hinter der ersten Bedingung ist bei an das Schlüsselwort and vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S7AndIsPreselectedForAn;
    /// <summary>Heute: hinter der ersten Bedingung ist bei an btnCancel vorgewählt; and steht dahinter und ist
    /// erst beim ganzen Wort vorgewählt.</summary>
    [Test]
    procedure S7TodayAComponentIsPreselectedForAn;
    /// <summary>Hinter der Bedingung ist bei th das Schlüsselwort then vorgewählt.</summary>
    [Test]
    procedure S7ThenIsPreselectedForTh;
    /// <summary>Unter dem then-Zweig ist bei el das Schlüsselwort else vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S7ElseIsPreselectedForEl;
    /// <summary>Heute: unter dem then-Zweig ist bei el btnCancel vorgewählt, else steht dahinter.</summary>
    [Test]
    procedure S7TodayAComponentIsPreselectedForEl;
    /// <summary>Nach "if " ist bei n das Schlüsselwort not vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S7NotIsPreselectedForN;
    /// <summary>Heute: nach "if " ist bei n btnOk vorgewählt; not steht an zehnter Stelle hinter Einträgen, die
    /// n nur im Namen tragen.</summary>
    [Test]
    procedure S7TodayAComponentIsPreselectedForN;
    /// <summary>Nach "if not " ist bei F das Feld FLoaded vorgewählt, weil dort ein Wahrheitswert erwartet wird.
    /// </summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S7BooleanFieldIsPreselectedAfterNot;
    /// <summary>Heute: nach "if not " ist bei F edtFilter vorgewählt, das Feld FLoaded steht dahinter.</summary>
    [Test]
    procedure S7TodayAComponentIsPreselectedForF;
    /// <summary>Unter "if … then" ist bei be das Schlüsselwort begin vorgewählt.</summary>
    [Test]
    procedure S7BeginIsPreselectedForBe;
    /// <summary>Unter dem Block ist bei en das Schlüsselwort end vorgewählt.</summary>
    [Test]
    procedure S7EndIsPreselectedForEn;
    /// <summary>Mit den Code-Vorlagen der IDE stehen beim Wort if neben dem Schlüsselwort die Vorlagen if und ifb;
    /// das Schlüsselwort steht vor der gleichnamigen Vorlage.</summary>
    [Test]
    procedure S7CodeTemplatesStandBesideIf;

    { S8: Al ▸ Align := ▸ alC ▸ alClient; / ca ▸ case Kind o ▸ of / ok ▸ okOffer: …; /
      Anchors := [ ▸ akLeft, ak ▸ akTop]; / if Align = al ▸ alClient then }

    /// <summary>Bei Al ist die Eigenschaft Align vorgewählt.</summary>
    [Test]
    procedure S8AlignIsPreselectedForAl;
    /// <summary>Rechts von "Align := " zeigt die Liste zuerst die sieben Werte von TAlign in der Reihenfolge der
    /// Deklaration; vorgewählt ist der erste.</summary>
    [Test]
    procedure S8ListShowsTheValuesOfTheEnumFirst;
    /// <summary>Bei alC ist alClient vorgewählt, dahinter steht alCustom; Enter übernimmt alClient.</summary>
    [Test]
    procedure S8AlClientIsPreselectedForAlC;
    /// <summary>Bei ca ist das Schlüsselwort case vorgewählt.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S8CaseIsPreselectedForCa;
    /// <summary>Heute: bei ca ist btnCancel vorgewählt, case steht dahinter.</summary>
    [Test]
    procedure S8TodayAComponentIsPreselectedForCa;
    /// <summary>Hinter dem Selektor ist bei o das Schlüsselwort of vorgewählt: Dort kann nur of folgen.</summary>
    [Test]
    [Ignore(cFindingFuzzyComponentSelected)]
    procedure S8OfIsPreselectedBehindTheSelector;
    /// <summary>Heute: hinter dem Selektor ist bei o btnOk vorgewählt; of steht hinter den drei Werten des
    /// Selektors.</summary>
    [Test]
    procedure S8TodayAComponentIsPreselectedBehindTheSelector;
    /// <summary>Am Anfang eines Zweigs zeigt die Liste die drei Werte von TOrderKind vorn (ein Angebot, alle
    /// Zweige einzufügen, darf davor stehen).</summary>
    [Test]
    procedure S8BranchListShowsTheValuesOfTheSelector;
    /// <summary>Am Anfang eines Zweigs ist bei ok der Wert okOffer vorgewählt.</summary>
    [Test]
    procedure S8OkOfferIsPreselectedForOk;
    /// <summary>In der Klammer hinter "Anchors := " ist die Liste im Mengenmodus: genau die vier Werte von
    /// TAnchorKind, keiner angehakt.</summary>
    [Test]
    procedure S8SetListShowsTheValuesUnchecked;
    /// <summary>Hinter "[akLeft, ak" ist akLeft angehakt; Enter auf akTop schreibt die Klammer als
    /// "[akLeft, akTop]".</summary>
    [Test]
    procedure S8EnterAddsTheChosenValueToTheSet;
    /// <summary>In der leeren Klammer hakt die Leertaste akLeft und akTop an; Enter schreibt "[akLeft, akTop]".
    /// </summary>
    [Test]
    procedure S8SpaceTogglesAndEnterWritesTheSet;
    /// <summary>Im Vergleich "if Align = al" zeigt die Liste zuerst die Werte von TAlign; bei alC ist alClient
    /// vorgewählt.</summary>
    [Test]
    procedure S8ComparisonListShowsTheValuesOfTheEnum;

    { S9: btnOk. ▸ On ▸ OnClick := ▸ btnOkC ▸ btnOkClick; / OnClick := ni ▸ nil; /
      btnNew := TButton.Create( ▸ Self); / btnNew.OnClick := btn ▸ btnOkClick; }

    /// <summary>Nach "btnOk." zeigt die Liste die Member der Schaltfläche mit OnClick, keine lokalen Variablen und
    /// keine Schlüsselwörter.</summary>
    [Test]
    procedure S9DotListShowsTheEventOfTheButton;
    /// <summary>Bei On ist OnClick vorgewählt; Enter übernimmt es ohne Klammern.</summary>
    [Test]
    procedure S9OnClickIsPreselectedForOn;
    /// <summary>Rechts von "btnOk.OnClick := " zeigt die Liste die drei Methoden, die zu TNotifyEvent passen, und
    /// keine Methode mit anderer Signatur, keine lokale Variable, keine Komponente, kein Schlüsselwort.</summary>
    [Test]
    procedure S9ListShowsOnlyFittingMethods;
    /// <summary>Rechts von "btnOk.OnClick := " ist die Methode vorgewählt, die nach Komponente und Ereignis heißt:
    /// btnOkClick.</summary>
    [Test]
    [Ignore(cFindingHandlerOrder)]
    procedure S9HandlerOfTheButtonIsPreselected;
    /// <summary>Heute: FormCreate ist vorgewählt und steht vor btnOkClick und btnCancelClick.</summary>
    [Test]
    procedure S9TodayTheFirstDeclaredMethodIsPreselected;
    /// <summary>Bei btnOkC ist btnOkClick vorgewählt; Enter übernimmt den Namen ohne Klammern dahinter.</summary>
    [Test]
    procedure S9HandlerIsPreselectedForBtnOkC;
    /// <summary>Das Angebot, eine neue Methode anzulegen (btnOkClick2), steht an letzter Stelle.</summary>
    [Test]
    procedure S9NewMethodStandsLast;
    /// <summary>Rechts von "OnClick := " ist bei ni das Schlüsselwort nil vorgewählt; Enter setzt nil ein und legt
    /// keine Methode an.</summary>
    [Test]
    [Ignore(cFindingNoNilForEvent)]
    procedure S9NilIsPreselectedForNi;
    /// <summary>Heute: bei ni bleibt ein einziger Eintrag, das Angebot der neuen Methode frmOrderListClick; Enter
    /// legt sie an.</summary>
    [Test]
    procedure S9TodayOnlyTheNewMethodRemainsForNi;
    /// <summary>Auch beim eigenen Ereignis des Formulars zeigt die Liste die passenden Methoden und keine andere.
    /// </summary>
    [Test]
    procedure S9OwnEventListShowsTheFittingMethods;
    /// <summary>Für die zur Laufzeit erzeugte Schaltfläche zeigt die Liste rechts von "btnNew.OnClick := btn" die
    /// passenden Methoden; bei btnOkC ist btnOkClick vorgewählt.</summary>
    [Test]
    procedure S9RuntimeComponentListShowsTheFittingMethods;
    /// <summary>Nach "TButton.Create(" zeigt der Hint den Konstruktor mit dem Parameter AOwner.</summary>
    [Test]
    procedure S9HintShowsTheConstructorOfTheButton;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Parentheses,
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

  /// <summary>Werte von TAlign in der Reihenfolge der Deklaration.</summary>
  cAlignCount = 7;
  cAlignNames = 'alNone alTop alBottom alLeft alRight alClient alCustom';
  /// <summary>Werte von TAnchorKind in der Reihenfolge der Deklaration.</summary>
  cAnchorNames = 'akLeft akTop akRight akBottom';
  /// <summary>Werte von TOrderKind in der Reihenfolge der Deklaration.</summary>
  cKindNames = 'okOffer okOrder okInvoice';
  /// <summary>Methoden des Formulars, die zu TNotifyEvent passen.</summary>
  cFittingHandlers: array[0..2] of string = ('FormCreate', 'btnOkClick', 'btnCancelClick');
  /// <summary>Methoden des Formulars und seiner Vorfahren mit anderer Signatur.</summary>
  cOtherMethods: array[0..5] of string = ('edtFilterKeyPress', 'IsReady', 'Refresh', 'Close', 'Hide', 'Free');
  /// <summary>Lokale Variablen von FormCreate.</summary>
  cLocals: array[0..5] of string = ('i', 'item', 'List', 'x', 'Kind', 'btnNew');
  /// <summary>Komponenten des Formulars.</summary>
  cComponents: array[0..3] of string = ('edtFilter', 'btnOk', 'btnCancel', 'qry');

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
  Result := TSituationServer.LineOf(TSituation2Server.InBody(ATyped));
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

/// <summary>Abschriften der Code-Vorlagen für Schleifen, Bedingungen und Fallunterscheidung, wie die IDE sie führt:
/// Name, Datei, Beschreibung und Text. Der Name der Vorlage weicht bei einigen vom Namen der Datei ab.</summary>
function StatementTemplates: TArray<TDpccCodeTemplate>;
const
  cBlock = 'begin' + cEol + '|selected||*||end|' + cEol + 'end;';

  function Template(const AName, AFileName, ADescription, ACode: string): TDpccCodeTemplate;
  begin
    Result := Default(TDpccCodeTemplate);
    Result.Name := AName;
    Result.Description := ADescription;
    Result.Code := ACode;
    Result.Delimiter := '|';
    Result.Context := 'methodbody';
    Result.FileName := AFileName;
  end;

begin
  Result := [
    Template('for', 'fors.xml', 'for (no begin/end)', 'for |index| := |val| to |count| do' + cEol + '|*||end|' + cEol),
    Template('forb', 'for.xml', 'for loop', 'for |index| := |val| to |count| - 1 do' + cEol + cBlock + cEol),
    Template('forin', 'forin.xml', 'for in loop', 'for |ident| in |collection| do' + cEol + cBlock + cEol),
    Template('while', 'whiles.xml', 'while (no begin)', 'while |expr| do' + cEol + '|end|' + cEol),
    Template('whileb', 'while.xml', 'while statement', 'while |expr| do' + cEol + cBlock + cEol),
    Template('if', 'ifs.xml', 'if (no begin/end)', 'if |expr| then' + cEol + '|end|'),
    Template('ifb', 'if.xml', 'if statement', 'if |expr| then' + cEol + cBlock),
    Template('case', 'case.xml', 'case statement', 'case |expression| of' + cEol + '|end||*||cases|' + cEol + 'end;' +
      cEol)];
end;

{ TDpccTypingSituations2Tests }

procedure TDpccTypingSituations2Tests.WarmUpFirstUse;
begin
  Setup;
  try
    Open(cS6ListDot, '.');
    State;
    AcceptedText(cS6ListDot);
    FirstOf(cLocals);
    FirstOfKind(TDpccItemKind.Keyword);
    NamesWithoutActions(cShown);
    Open(cS6Co);
    FController.CanCommitOnCharacter;
    FController.HandleKey(TDpccNavigationKey.Accept);
    SetsParentheses(FCommitted, True);
    KeywordSelected('for');
    FTemplates := StatementTemplates;
    Open(cS6Fo);
    Open(cS6Wh);
    Open(cS7IfWord);
    FTemplates := nil;
    Open(cS7If);
    Open(cS7As);
    Open(cS7Th);
    Open(cS8Assign);
    Open(cS8AlC);
    Open(cS8Branch);
    Open(cS8SetOpen, '[');
    FController.SetMode;
    if FView.Shown and (FView.Count > 1) then
    begin
      SelectNamed(FView.ItemAt(1).Name);
      FController.HandleKey(TDpccNavigationKey.Toggle);
      FController.HandleKey(TDpccNavigationKey.Accept);
    end;
    Open(cS8SetSecond);
    Open(cS9Dot, '.');
    Open(cS9Assign);
    Open(cS9BtnOkC);
    Open(cS9Ni);
    FView.Count;
    FView.ItemAt(0);
    FView.PlaceOf('btnOkClick');
    Hint(cS7Open);
    HintState;
    Hint(cS9NewCreate);
    Hint(cS9Done);
    HintState;
    OpensWhenTyped(cS6Fo, 1);
    Where(cS6Fo);
    TDpccAutoOpen.DotTrigger(BodyLineOf(cS9Dot), Length(BodyLineOf(cS9Dot)), True);
    TDpccAutoOpen.SignatureTrigger(BodyLineOf(cS7Open), Length(BodyLineOf(cS7Open)), True);
  finally
    TearDown;
  end;
end;

procedure TDpccTypingSituations2Tests.Setup;
begin
  FServer := TSituation2Server.Create;
  FController := nil;
  FCommitted := Default(TDpccCompletionItem);
  FCommits := 0;
  FTemplates := nil;
  FHint := TSituationHint.Create;
  FHintRef := FHint;
  FHint.HideSignature;
  FSignature := TDpccSignatureController.Create(FHintRef);
end;

procedure TDpccTypingSituations2Tests.TearDown;
begin
  CloseList;
  FreeAndNil(FSignature);
  FHintRef := nil;
  FHint := nil;
  FreeAndNil(FServer);
  FTemplates := nil;
  FCommitted := Default(TDpccCompletionItem);
end;

procedure TDpccTypingSituations2Tests.CloseList;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FView := nil;
  FProviderRef := nil;
  FProvider := nil;
end;

procedure TDpccTypingSituations2Tests.Open(const ATyped, ATrigger: string);
var
  mReply: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
  mMarked, mLine: string;
  mWordStart: Integer;
begin
  CloseList;
  FCommitted := Default(TDpccCompletionItem);
  FCommits := 0;
  mMarked := TSituation2Server.InBody(ATyped);
  mContext := Default(TDpccContext);
  mContext.FileName := cListFormFile;
  TSituationServer.Split(mMarked, mContext.Text, mContext.Line, mContext.Character);
  // Wie der Editor den Kontext bildet: Wort vor dem Cursor, nach einem Punkt die Mitgliederliste.
  mLine := TSituationServer.LineOf(mMarked);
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
  mReply := FServer.Complete(mMarked, ATrigger);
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
      FCommitted := AItem;
      Inc(FCommits);
    end;
  FController.Start(mContext);
  mController := FController;
  Assert.IsTrue(WaitFor(
    function: Boolean
    begin
      Result := not mController.Loading;
    end), 'Abfrage abgeschlossen');
end;

procedure TDpccTypingSituations2Tests.Hint(const ATyped: string);
var
  mMarked, mText: string;
  mLine, mCharacter: Integer;
  mSite: TDpccCallSite;
  mReply: TJSONObject;
begin
  mMarked := TSituation2Server.InBody(ATyped);
  TSituationServer.Split(mMarked, mText, mLine, mCharacter);
  mSite := TDpccCallScanner.Scan(mText, Pos(cCursor, mMarked) - 1);
  if not mSite.Found then
  begin
    FSignature.Close;
    Exit;
  end;
  mReply := FServer.Signature(mMarked);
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

procedure TDpccTypingSituations2Tests.HintShows(const ATyped, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
begin
  Hint(ATyped);
  Assert.IsTrue(FHint.Shown, Where(ATyped) + 'Hint offen');
  Assert.IsTrue(FHint.Text.Contains(ARoutine + '('), Where(ATyped) + 'Signatur von ' + ARoutine + '; ' + HintState);
  Assert.AreEqual(AParameter, FHint.Parameter, Where(ATyped) + 'hervorgehobener Parameter; ' + HintState);
  Assert.IsTrue(FHint.ParameterText.Contains(AParameterPart),
    Where(ATyped) + 'Parameter mit "' + AParameterPart + '"; ' + HintState);
end;

function TDpccTypingSituations2Tests.AcceptedText(const ATyped: string): string;
var
  mItem: TDpccCompletionItem;
  mWord: string;
begin
  mWord := WordBefore(BodyLineOf(ATyped));
  Result := mWord;
  if (FController <> nil) and FController.SelectedItem(mItem) then
  begin
    Result := TDpccCompletionMatcher.CommitText(mWord, mItem.Name, TDpccFixedSettings.cFixCase);
  end;
end;

function TDpccTypingSituations2Tests.SetsParentheses(const AItem: TDpccCompletionItem; AEnabled: Boolean;
  ANextChar: Char): Boolean;
begin
  // Wie der Editor beim Übernehmen mit Enter fragt.
  Result := TDpccParentheses.OnCommit(AEnabled, False, Pos('$0', AItem.InsertText) > 0, AItem.HasTextEdit,
    AItem.Kind in [TDpccItemKind.Method, TDpccItemKind.Function_, TDpccItemKind.Procedure_,
    TDpccItemKind.Constructor_], AItem.HasParameters, ANextChar);
end;

function TDpccTypingSituations2Tests.OpensWhenTyped(const ATyped: string; AMinChars: Integer): Boolean;
var
  mLine: string;
begin
  mLine := BodyLineOf(ATyped);
  Result := TDpccAutoOpen.Action(TDpccCompletionSource.Typing, mLine, Length(mLine), False, AMinChars) =
    TDpccAutoOpenAction.Query;
end;

function TDpccTypingSituations2Tests.FirstOf(const ANames: array of string): string;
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

function TDpccTypingSituations2Tests.FirstOfKind(AKind: TDpccItemKind): string;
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

function TDpccTypingSituations2Tests.NamesWithoutActions(ACount: Integer): string;
var
  mPlace, mCount: Integer;
  mItem: TDpccCompletionItem;
begin
  Result := '';
  mCount := 0;
  for mPlace := 0 to FView.Count - 1 do
  begin
    if mCount >= ACount then
    begin
      Break;
    end;
    mItem := FView.ItemAt(mPlace);
    if not (mItem.IsAction or mItem.Pinned) then
    begin
      if mCount > 0 then
      begin
        Result := Result + ' ';
      end;
      Result := Result + mItem.Name;
      Inc(mCount);
    end;
  end;
end;

function TDpccTypingSituations2Tests.KeywordSelected(const AName: string): Boolean;
var
  mItem: TDpccCompletionItem;
begin
  Result := (FController <> nil) and FController.SelectedItem(mItem) and (mItem.Name = AName) and
    (mItem.Kind = TDpccItemKind.Keyword);
end;

procedure TDpccTypingSituations2Tests.SelectsKeyword(const ATyped, AWord: string);
begin
  Open(ATyped);
  Assert.IsTrue(FView.Shown, Where(ATyped) + 'Liste offen; ' + State);
  Assert.IsTrue(KeywordSelected(AWord), Where(ATyped) + 'Schlüsselwort ' + AWord + ' vorgewählt; ' + State);
  Assert.AreEqual(AWord, AcceptedText(ATyped), Where(ATyped) + 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.Selects(const ATyped, AName: string);
begin
  Open(ATyped);
  Assert.IsTrue(FView.Shown, Where(ATyped) + 'Liste offen; ' + State);
  Assert.AreEqual(AName, FView.SelectedName, Where(ATyped) + State);
  Assert.IsFalse(FController.Passive, Where(ATyped) + 'Enter gehört der Liste');
  Assert.AreEqual(AName, AcceptedText(ATyped), Where(ATyped) + 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(AName, FCommitted.Name, Where(ATyped) + 'Enter übernimmt ' + AName);
end;

procedure TDpccTypingSituations2Tests.SelectNamed(const AName: string);
var
  mPosition: Integer;
begin
  for mPosition := 0 to High(FView.Order) do
  begin
    if not TDpccRanking.IsHeader(FView.Order[mPosition]) and (FView.Items[FView.Order[mPosition]].Name = AName) then
    begin
      FController.Select(mPosition);
      Exit;
    end;
  end;
  Assert.Fail(AName + ' steht nicht in der Liste; ' + State);
end;

function TDpccTypingSituations2Tests.State: string;
begin
  if (FView = nil) or (FController = nil) then
  begin
    Exit('keine Liste');
  end;
  Result := Format('gezeigt=%s leer=%s vorgewählt="%s" passiv=%s: %s', [BoolToStr(FView.Shown, True),
    BoolToStr(FView.Empty, True), FView.SelectedName, BoolToStr(FController.Passive, True), FView.Names(cShown)]);
end;

function TDpccTypingSituations2Tests.HintState: string;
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

procedure TDpccTypingSituations2Tests.InstalledStateTypingNeverOpensDotAndParenDo;
const
  cLetterStages: array[0..17] of string = (cS6Fo, cS6ForI, cS6T, cS6ToLi, cS6Co, cS6D, cS6InI, cS6Wh, cS6WhileEo,
    cS7As, cS7An, cS7Th, cS7El, cS8Al, cS8AlC, cS8Ca, cS8BranchOk, cS9BtnOkC);

  function Dot(const ATyped: string; AOpenAfterDot: Boolean): Boolean;
  begin
    Result := TDpccAutoOpen.DotTrigger(BodyLineOf(ATyped), Length(BodyLineOf(ATyped)), AOpenAfterDot);
  end;

  function Paren(const ATyped: string; AParameterHints: Boolean): Boolean;
  begin
    Result := TDpccAutoOpen.SignatureTrigger(BodyLineOf(ATyped), Length(BodyLineOf(ATyped)), AParameterHints);
  end;

var
  mSettings: TDpccPluginSettings;
  mTyped: string;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.AreEqual(0, mSettings.AutoMinChars, 'completion.autoMinChars');
  for mTyped in cLetterStages do
  begin
    Assert.IsFalse(OpensWhenTyped(mTyped, mSettings.AutoMinChars), 'öffnet nicht: ' + Where(mTyped));
  end;
  Assert.IsTrue(OpensWhenTyped(cS6Fo, 1), 'mit autoMinChars = 1 öffnet "  fo"');
  Assert.IsFalse(OpensWhenTyped(cS6Co, 1), 'hinter dem Punkt öffnet Tippen auch dann nicht (das tut der Punkt)');
  Assert.IsTrue(Dot(cS6ListDot, mSettings.OpenAfterDot), '"List." öffnet');
  Assert.IsTrue(Dot(cS6WhileDot, mSettings.OpenAfterDot), '"qry." öffnet');
  Assert.IsTrue(Dot(cS7XDot, mSettings.OpenAfterDot), '"x." in der Klammer öffnet');
  Assert.IsTrue(Dot(cS9Dot, mSettings.OpenAfterDot), '"btnOk." öffnet');
  Assert.IsFalse(Dot(cS9Dot, False), 'ohne „Nach dem Punkt automatisch öffnen“ nicht');
  Assert.IsTrue(Paren(cS7Open, mSettings.ParameterHints), '"Assigned(" öffnet den Hint');
  Assert.IsTrue(Paren(cS9NewCreate, mSettings.ParameterHints), '"TButton.Create(" öffnet den Hint');
  Assert.IsFalse(Paren(cS7Open, False), 'ohne „Parameter-Hint bei ( und ,“ nicht');
end;

{ S6 }

procedure TDpccTypingSituations2Tests.S6ForIsPreselectedForFo;
begin
  SelectsKeyword(cS6Fo, 'for');
end;

procedure TDpccTypingSituations2Tests.S6LoopVariableIsPreselectedForI;
begin
  Selects(cS6ForI, 'i');
end;

procedure TDpccTypingSituations2Tests.S6TodayAComponentIsPreselectedForI;
begin
  Open(cS6ForI);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter i item if in', FView.Names(5), State);
  Assert.AreEqual('edtFilter', AcceptedText(cS6ForI), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S6ToIsPreselectedForT;
begin
  SelectsKeyword(cS6T, 'to');
end;

procedure TDpccTypingSituations2Tests.S6TodayAComponentIsPreselectedForT;
begin
  Open(cS6T);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter btnOk btnCancel to try then', FView.Names(6), State);
  Assert.AreEqual('edtFilter', AcceptedText(cS6T), 'eingesetzter Text');
  Open(cS6T + 'o');
  Assert.IsTrue(KeywordSelected('to'), 'beim ganzen Wort ist to vorgewählt; ' + State);
end;

procedure TDpccTypingSituations2Tests.S6DotListShowsCountBehindTheList;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS6ListDot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('Count', mItem), 'Count in der Liste; ' + State);
  Assert.AreEqual('', FirstOf(cLocals), 'keine lokale Variable; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituations2Tests.S6CountIsPreselectedForCo;
begin
  Selects(cS6Co, 'Count');
  Assert.IsFalse(SetsParentheses(FCommitted, TDpccPluginSettings.Defaults.AutoParentheses), 'keine Klammern');
end;

procedure TDpccTypingSituations2Tests.S6DoIsPreselectedForD;
begin
  SelectsKeyword(cS6D, 'do');
end;

procedure TDpccTypingSituations2Tests.S6TodayAComponentIsPreselectedForD;
begin
  Open(cS6D);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter do div downto', FView.Names(4), State);
  Assert.AreEqual('edtFilter', AcceptedText(cS6D), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S6InIsPreselectedBehindTheElementVariable;
begin
  SelectsKeyword(cS6InI, 'in');
end;

procedure TDpccTypingSituations2Tests.S6TodayAComponentIsPreselectedBehindTheElementVariable;
begin
  Open(cS6InI);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter i item if in', FView.Names(5), State);
  Assert.AreEqual('edtFilter', AcceptedText(cS6InI), 'eingesetzter Text');
  Open(cS6InI + 'n');
  Assert.IsTrue(KeywordSelected('in'), 'beim ganzen Wort ist in vorgewählt; ' + State);
end;

procedure TDpccTypingSituations2Tests.S6WhileIsPreselectedForWh;
begin
  SelectsKeyword(cS6Wh, 'while');
end;

procedure TDpccTypingSituations2Tests.S6EofIsPreselectedForEo;
begin
  Selects(cS6WhileEo, 'Eof');
end;

procedure TDpccTypingSituations2Tests.S6NextIsPreselectedForNe;
begin
  Selects(cS6BodyNe, 'Next');
  Assert.IsFalse(FCommitted.HasParameters, 'Next hat keine Parameter');
end;

procedure TDpccTypingSituations2Tests.S6CodeTemplatesStandBesideTheLoopKeywords;

  procedure KeywordBeforeTemplate(const ATyped, AWord: string);
  var
    mItem: TDpccCompletionItem;
  begin
    // Der erste Eintrag dieses Namens ist das Schlüsselwort, die gleichnamige Vorlage steht dahinter.
    Assert.IsTrue(FView.Find(AWord, mItem), Where(ATyped) + AWord + ' in der Liste; ' + State);
    Assert.IsTrue((mItem.Kind = TDpccItemKind.Keyword) and (mItem.CodeTemplate = ''),
      Where(ATyped) + 'das Schlüsselwort ' + AWord + ' vor der Vorlage ' + AWord + '; ' + State);
  end;

  procedure TemplateShown(const ATyped, AName: string);
  var
    mItem: TDpccCompletionItem;
  begin
    Assert.IsTrue(FView.Find(AName, mItem), Where(ATyped) + 'Vorlage ' + AName + ' in der Liste; ' + State);
    Assert.AreEqual(AName, mItem.CodeTemplate, Where(ATyped) + AName + ' als Code-Vorlage');
  end;

begin
  FTemplates := StatementTemplates;
  Open(cS6Fo);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  KeywordBeforeTemplate(cS6Fo, 'for');
  TemplateShown(cS6Fo, 'forb');
  TemplateShown(cS6Fo, 'forin');
  Assert.IsTrue(FView.PlaceOf('for') < FView.PlaceOf('forb'), 'for vor forb; ' + State);
  Open(cS6Wh);
  KeywordBeforeTemplate(cS6Wh, 'while');
  TemplateShown(cS6Wh, 'whileb');
  // Nach einem Punkt gibt es keine Vorlagen.
  Open(cS6Co);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Snippet), 'hinter dem Punkt keine Vorlage; ' + State);
end;

{ S7 }

procedure TDpccTypingSituations2Tests.S7IfIsPreselectedForTheWholeWord;
begin
  SelectsKeyword(cS7IfWord, 'if');
end;

procedure TDpccTypingSituations2Tests.S7BooleanEntriesLeadAfterIf;
var
  mPlace, mLastFitting, mFirstOther: Integer;
begin
  Open(cS7If);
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
  Assert.IsTrue(mLastFitting >= 0, 'Einträge, die zu Boolean passen; ' + State);
  Assert.IsTrue(FView.ItemAt(0).Fits, 'der erste Eintrag liefert einen Wahrheitswert; ' + State);
  Assert.IsTrue(mLastFitting < mFirstOther,
    Format('passende vor den übrigen (letzter passender an %d, erster anderer an %d); %s', [mLastFitting,
    mFirstOther, State]));
end;

procedure TDpccTypingSituations2Tests.S7TodayFormComponentsLeadAfterIf;
begin
  Open(cS7If);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter btnOk btnCancel qry FLoaded IsReady Enabled Visible FileExists', FView.Names(9),
    State);
  Assert.IsFalse(FView.ItemAt(0).Fits, 'edtFilter liefert keinen Wahrheitswert');
  Assert.IsTrue(FView.ItemAt(4).Fits, 'FLoaded passt zu Boolean');
end;

procedure TDpccTypingSituations2Tests.S7AssignedIsPreselectedForAs;
begin
  Selects(cS7As, 'Assigned');
  Assert.IsTrue(FCommitted.HasParameters, 'Routine mit Parametern');
  Assert.IsTrue(SetsParentheses(FCommitted, TDpccPluginSettings.Defaults.AutoParentheses), 'Enter setzt "(|)"');
end;

procedure TDpccTypingSituations2Tests.S7HintShowsAssigned;
begin
  HintShows(cS7Open, 'Assigned', 0, 'P');
end;

procedure TDpccTypingSituations2Tests.S7AndIsPreselectedForAn;
begin
  SelectsKeyword(cS7An, 'and');
end;

procedure TDpccTypingSituations2Tests.S7TodayAComponentIsPreselectedForAn;
begin
  Open(cS7An);
  Assert.AreEqual('btnCancel', FView.SelectedName, State);
  Assert.AreEqual('btnCancel and Anchors', FView.Names(3), State);
  Assert.AreEqual('btnCancel', AcceptedText(cS7An), 'eingesetzter Text');
  Open(cS7An + 'd');
  Assert.IsTrue(KeywordSelected('and'), 'beim ganzen Wort ist and vorgewählt; ' + State);
end;

procedure TDpccTypingSituations2Tests.S7ThenIsPreselectedForTh;
begin
  SelectsKeyword(cS7Th, 'then');
end;

procedure TDpccTypingSituations2Tests.S7ElseIsPreselectedForEl;
begin
  SelectsKeyword(cS7El, 'else');
end;

procedure TDpccTypingSituations2Tests.S7TodayAComponentIsPreselectedForEl;
begin
  Open(cS7El);
  Assert.AreEqual('btnCancel', FView.SelectedName, State);
  Assert.AreEqual('btnCancel else Self btnCancelClick Delete TField Writeln', FView.Names(12), State);
  Assert.AreEqual('btnCancel', AcceptedText(cS7El), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S7NotIsPreselectedForN;
begin
  SelectsKeyword(cS7IfN, 'not');
end;

procedure TDpccTypingSituations2Tests.S7TodayAComponentIsPreselectedForN;
begin
  Open(cS7IfN);
  Assert.AreEqual('btnOk', FView.SelectedName, State);
  Assert.AreEqual('btnOk btnCancel Enabled Eoln IsConstValue IsManagedType Assigned SeekEoln nil not',
    FView.Names(10), State);
  Assert.AreEqual('btnOk', AcceptedText(cS7IfN), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S7BooleanFieldIsPreselectedAfterNot;
begin
  Selects(cS7IfNotF, 'FLoaded');
end;

procedure TDpccTypingSituations2Tests.S7TodayAComponentIsPreselectedForF;
begin
  Open(cS7IfNotF);
  Assert.AreEqual('edtFilter', FView.SelectedName, State);
  Assert.AreEqual('edtFilter FLoaded False FileExists', FView.Names(4), State);
  Assert.AreEqual('edtFilter', AcceptedText(cS7IfNotF), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S7BeginIsPreselectedForBe;
begin
  SelectsKeyword(cS7Be, 'begin');
end;

procedure TDpccTypingSituations2Tests.S7EndIsPreselectedForEn;
begin
  SelectsKeyword(cS7En, 'end');
end;

procedure TDpccTypingSituations2Tests.S7CodeTemplatesStandBesideIf;
var
  mItem: TDpccCompletionItem;
begin
  FTemplates := StatementTemplates;
  Open(cS7IfWord);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('if', mItem), 'if in der Liste; ' + State);
  Assert.IsTrue((mItem.Kind = TDpccItemKind.Keyword) and (mItem.CodeTemplate = ''),
    'das Schlüsselwort if vor der Vorlage if; ' + State);
  Assert.IsTrue(FView.Find('ifb', mItem), 'Vorlage ifb in der Liste; ' + State);
  Assert.AreEqual('ifb', mItem.CodeTemplate, 'ifb als Code-Vorlage');
  Assert.IsTrue(KeywordSelected('if'), 'vorgewählt bleibt das Schlüsselwort; ' + State);
end;

{ S8 }

procedure TDpccTypingSituations2Tests.S8AlignIsPreselectedForAl;
begin
  Selects(cS8Al, 'Align');
end;

procedure TDpccTypingSituations2Tests.S8ListShowsTheValuesOfTheEnumFirst;
var
  mPlace: Integer;
begin
  Open(cS8Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cAlignNames, FView.Names(cAlignCount), State);
  for mPlace := 0 to cAlignCount - 1 do
  begin
    Assert.IsTrue(FView.ItemAt(mPlace).Kind = TDpccItemKind.EnumMember,
      FView.ItemAt(mPlace).Name + ': Wert einer Aufzählung');
    Assert.IsTrue(FView.ItemAt(mPlace).Fits, FView.ItemAt(mPlace).Name + ': passt zur linken Seite');
  end;
  Assert.AreEqual('alNone', FView.SelectedName, 'vorgewählt');
end;

procedure TDpccTypingSituations2Tests.S8AlClientIsPreselectedForAlC;
begin
  Open(cS8AlC);
  Assert.AreEqual(1, FView.PlaceOf('alCustom'), 'alCustom an zweiter Stelle; ' + State);
  Selects(cS8AlC, 'alClient');
  Assert.AreEqual(1, FCommits, 'eine Übernahme');
end;

procedure TDpccTypingSituations2Tests.S8CaseIsPreselectedForCa;
begin
  SelectsKeyword(cS8Ca, 'case');
end;

procedure TDpccTypingSituations2Tests.S8TodayAComponentIsPreselectedForCa;
begin
  Open(cS8Ca);
  Assert.AreEqual('btnCancel', FView.SelectedName, State);
  Assert.AreEqual('btnCancel case Caption Cardinal btnCancelClick Concat Truncate', FView.Names(12), State);
  Assert.AreEqual('btnCancel', AcceptedText(cS8Ca), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S8OfIsPreselectedBehindTheSelector;
begin
  SelectsKeyword(cS8CaseO, 'of');
end;

procedure TDpccTypingSituations2Tests.S8TodayAComponentIsPreselectedBehindTheSelector;
begin
  Open(cS8CaseO);
  Assert.AreEqual('btnOk', FView.SelectedName, State);
  Assert.AreEqual('btnOk okOffer okOrder okInvoice of on or', FView.Names(7), State);
  Assert.AreEqual('btnOk', AcceptedText(cS8CaseO), 'eingesetzter Text');
end;

procedure TDpccTypingSituations2Tests.S8BranchListShowsTheValuesOfTheSelector;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS8Branch);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cKindNames, NamesWithoutActions(3), State);
  Assert.IsTrue(FView.Find('okInvoice', mItem), 'okInvoice in der Liste; ' + State);
  Assert.IsTrue(mItem.Kind = TDpccItemKind.EnumMember, 'okInvoice: Wert einer Aufzählung');
end;

procedure TDpccTypingSituations2Tests.S8OkOfferIsPreselectedForOk;
begin
  Selects(cS8BranchOk, 'okOffer');
end;

procedure TDpccTypingSituations2Tests.S8SetListShowsTheValuesUnchecked;
var
  mPlace: Integer;
begin
  Open(cS8SetOpen, '[');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FController.SetMode, 'Mengenmodus; ' + State);
  Assert.AreEqual(cAnchorNames, FView.Names(MaxInt), State);
  for mPlace := 0 to FView.Count - 1 do
  begin
    Assert.AreEqual('TAnchorKind', FView.ItemAt(mPlace).SetOf, FView.ItemAt(mPlace).Name + ': Wert der Menge');
    Assert.IsFalse(FView.ItemAt(mPlace).Checked, FView.ItemAt(mPlace).Name + ': nicht angehakt');
  end;
end;

procedure TDpccTypingSituations2Tests.S8EnterAddsTheChosenValueToTheSet;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS8SetSecond);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FController.SetMode, 'Mengenmodus; ' + State);
  Assert.IsTrue(FView.Find('akLeft', mItem), 'akLeft in der Liste; ' + State);
  Assert.IsTrue(mItem.Checked, 'akLeft steht schon in der Klammer und ist angehakt');
  Assert.IsTrue(FView.Find('akTop', mItem), 'akTop in der Liste; ' + State);
  Assert.IsFalse(mItem.Checked, 'akTop ist noch nicht angehakt');
  SelectNamed('akTop');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(1, FCommits, 'Enter übernimmt');
  Assert.IsTrue(FCommitted.HasTextEdit, 'die Übernahme ersetzt die Klammer');
  Assert.AreEqual('[akLeft, akTop]', FCommitted.TextEdit.NewText, 'neuer Inhalt der Klammer');
end;

procedure TDpccTypingSituations2Tests.S8SpaceTogglesAndEnterWritesTheSet;
begin
  Open(cS8SetOpen, '[');
  Assert.IsTrue(FController.SetMode, 'Mengenmodus; ' + State);
  SelectNamed('akLeft');
  Assert.IsTrue(FController.HandleKey(TDpccNavigationKey.Toggle), 'die Leertaste gehört der Liste');
  SelectNamed('akTop');
  FController.HandleKey(TDpccNavigationKey.Toggle);
  Assert.AreEqual(0, FCommits, 'die Leertaste übernimmt noch nichts');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(1, FCommits, 'Enter übernimmt');
  Assert.AreEqual('[akLeft, akTop]', FCommitted.TextEdit.NewText, 'neuer Inhalt der Klammer');
end;

procedure TDpccTypingSituations2Tests.S8ComparisonListShowsTheValuesOfTheEnum;
begin
  Open(cS8CompareAl);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(cAlignNames, FView.Names(cAlignCount), State);
  Selects(cS8Compare + 'alC', 'alClient');
end;

{ S9 }

procedure TDpccTypingSituations2Tests.S9DotListShowsTheEventOfTheButton;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS9Dot, '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('OnClick', mItem), 'OnClick in der Liste; ' + State);
  Assert.IsTrue(FView.Find('Caption', mItem), 'Caption in der Liste; ' + State);
  Assert.AreEqual('', FirstOf(cLocals), 'keine lokale Variable; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituations2Tests.S9OnClickIsPreselectedForOn;
begin
  Selects(cS9On, 'OnClick');
  Assert.IsFalse(SetsParentheses(FCommitted, TDpccPluginSettings.Defaults.AutoParentheses), 'keine Klammern');
end;

procedure TDpccTypingSituations2Tests.S9ListShowsOnlyFittingMethods;
var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  Open(cS9Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cFittingHandlers do
  begin
    Assert.IsTrue(FView.Find(mName, mItem), mName + ' in der Liste; ' + State);
    Assert.IsTrue(mItem.Fits, mName + ': passt zum Ereignis');
  end;
  Assert.AreEqual('', FirstOf(cOtherMethods), 'keine Methode mit anderer Signatur; ' + State);
  Assert.AreEqual('', FirstOf(cLocals), 'keine lokale Variable; ' + State);
  Assert.AreEqual('', FirstOf(cComponents), 'keine Komponente; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituations2Tests.S9HandlerOfTheButtonIsPreselected;
begin
  Open(cS9Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('btnOkClick', FView.SelectedName, State);
  Assert.AreEqual(0, FView.PlaceOf('btnOkClick'), 'btnOkClick an erster Stelle; ' + State);
end;

procedure TDpccTypingSituations2Tests.S9TodayTheFirstDeclaredMethodIsPreselected;
begin
  Open(cS9Assign);
  Assert.AreEqual('FormCreate', FView.SelectedName, State);
  Assert.AreEqual('FormCreate btnOkClick btnCancelClick', NamesWithoutActions(MaxInt), State);
end;

procedure TDpccTypingSituations2Tests.S9HandlerIsPreselectedForBtnOkC;
begin
  Selects(cS9BtnOkC, 'btnOkClick');
  Assert.IsFalse(SetsParentheses(FCommitted, TDpccPluginSettings.Defaults.AutoParentheses),
    'keine Klammern hinter dem Methodennamen');
  Assert.AreEqual(0, Length(FCommitted.AdditionalEdits), 'keine weiteren Änderungen');
end;

procedure TDpccTypingSituations2Tests.S9NewMethodStandsLast;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS9Assign);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  mItem := FView.ItemAt(FView.Count - 1);
  Assert.IsTrue(mItem.IsAction, 'der letzte Eintrag legt etwas an: ' + mItem.Name + '; ' + State);
  Assert.AreEqual('btnOkClick2', mItem.InsertText, 'Name der neuen Methode');
  Assert.IsTrue(Length(mItem.AdditionalEdits) > 0, 'mit Deklaration und Rumpf');
end;

procedure TDpccTypingSituations2Tests.S9NilIsPreselectedForNi;
begin
  Open(cS9Ni);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('nil', FView.SelectedName, State);
  Assert.AreEqual('nil', AcceptedText(cS9Ni), 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual('nil', FCommitted.Name, 'Enter übernimmt nil');
  Assert.IsFalse(FCommitted.IsAction, 'Enter legt keine Methode an');
end;

procedure TDpccTypingSituations2Tests.S9TodayOnlyTheNewMethodRemainsForNi;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS9Ni);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual(1, FView.Count, State);
  Assert.AreEqual(-1, FView.PlaceOf('nil'), 'kein nil; ' + State);
  Assert.IsTrue(FController.SelectedItem(mItem), 'der Eintrag ist vorgewählt; ' + State);
  Assert.IsTrue(mItem.IsAction, 'der Eintrag legt eine Methode an');
  Assert.AreEqual('frmOrderListClick', mItem.InsertText, 'Name der neuen Methode');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(1, FCommits, 'Enter übernimmt');
  Assert.IsTrue(FCommitted.IsAction, 'Enter legt die Methode an');
end;

procedure TDpccTypingSituations2Tests.S9OwnEventListShowsTheFittingMethods;
var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  Open(cS9Own);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cFittingHandlers do
  begin
    Assert.IsTrue(FView.Find(mName, mItem), mName + ' in der Liste; ' + State);
  end;
  Assert.AreEqual('', FirstOf(cOtherMethods), 'keine Methode mit anderer Signatur; ' + State);
end;

procedure TDpccTypingSituations2Tests.S9RuntimeComponentListShowsTheFittingMethods;
var
  mItem: TDpccCompletionItem;
begin
  Open(cS9NewBtn);
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.Find('btnOkClick', mItem), 'btnOkClick in der Liste; ' + State);
  Assert.IsTrue(FView.Find('btnCancelClick', mItem), 'btnCancelClick in der Liste; ' + State);
  Assert.AreEqual('', FirstOf(cOtherMethods), 'keine Methode mit anderer Signatur; ' + State);
  Assert.AreEqual('', FirstOf(cComponents), 'keine Komponente; ' + State);
  Selects(cS9NewAssign + 'btnOkC', 'btnOkClick');
end;

procedure TDpccTypingSituations2Tests.S9HintShowsTheConstructorOfTheButton;
begin
  HintShows(cS9NewCreate, 'Create', 0, 'AOwner');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccTypingSituations2Tests);

end.
