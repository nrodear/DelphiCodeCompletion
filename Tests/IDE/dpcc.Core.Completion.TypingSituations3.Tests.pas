unit dpcc.Core.Completion.TypingSituations3.Tests;

// Fünf weitere Tippsituationen gegen die Liste und den Parameter-Hint des Plugins, wie der Entwickler sie in der IDE
// sieht: Die Antwort des Servers (dpcc.Common.Lsp.Completion.TypingSituations3.Fixture) geht durch die Umsetzung des
// Plugins (ItemsFromLsp, HelpFromLsp) in den Controller der Liste bzw. des Hints; geprüft wird, was gezeigt wird,
// was vorgewählt ist und was Übernehmen einsetzt.
//   S10 Methodenkopf:        procedure Rename(const ANewName: string); / procedure TfrmCustomer.DoSomething(…);
//   S11 Überschreiben:       procedure Loaded; override; / override Destroy / inherited Create(AOwner);
//   S12 Property:            property Name: string read FName write SetName; / FCustomer.Name := s;
//   S13 Exception:           raise EArgumentException.Create('…'); / try … except on E: EConvertError do … end;
//   S14 Generische Sammlung: Numbers: TList<Integer>; / L := TList<Integer>.Create; / L.Add(42); / for x in L do
// Stand nach der Installation (TDpccPluginSettings.Defaults) wie in dpcc.Core.Completion.TypingSituations.Tests; von
// dort kommen auch die Attrappen für Liste, Quelle und Hint (TSituationView, TSituationProvider, TSituationHint).
// Erwartungen des Entwicklers stehen als eigene Tests, ihr Name beginnt mit der Situation. Wo das Plugin anders
// antwortet, bleibt die Erwartung stehen und wird mit [Ignore('Befund: …')] stillgelegt; daneben hält dann ein
// aktiver Test "…Today…" fest, was heute kommt.
// Nicht hier, weil nur in der IDE prüfbar: der Tastendruck selbst, das Fenster der Liste und des Hints und das
// Einsetzen in den Editor (Kopf, Deklaration mit override, Rumpf, Getter samt Deklaration).

interface

uses
  DUnitX.TestFramework,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Signature.Contract,
  dpcc.Core.Signature.Controller,
  dpcc.Common.Lsp.Completion.TypingSituations.Fixture,
  dpcc.Common.Lsp.Completion.TypingSituations3.Fixture,
  dpcc.Core.Completion.TypingSituations.Tests;

const
  cFindingNoDestructorToOverride =
    'Befund: Destroy wird nie zum Überschreiben angeboten; bei "override De" zeigt die Liste nur Loaded';
  cFindingComponentSelected =
    'Befund: die Komponente btnSave des Formulars steht vorn und ist vorgewählt, auch wo sie nicht passt: nach ' +
    '"inherited ", in der Liste nach "raise " und "on E: " (sonst nur Exception-Klassen) und bei "L := T"';
  cFindingCreateOfferSelected =
    'Befund: nach "read " ist das angepinnte Angebot "GetName anlegen" vorgewählt, nicht das Feld FName';
  cFindingHandlerVariableUnknown =
    'Befund: im Zweig "on E: EConvertError do" bleibt die Liste bei "E.Me" leer, der Server kennt E nicht';
  cFindingTypeArgumentOrder =
    'Befund: bei "TList<Int" ist Int64 vorgewählt, Integer steht an zweiter Stelle';

type
  [TestFixture]
  TDpccTypingSituations3Tests = class
  private
    FServer: TSituation3Server;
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
    /// <summary>Liste an der Marke in AMarked öffnen (Text von uCustomer): ATrigger = '' wie Strg+Leertaste, sonst
    /// nach diesem Zeichen von selbst.</summary>
    procedure Open(const AMarked: string; const ATrigger: string = '');
    procedure CloseList;
    /// <summary>Parameter-Hint an der Marke wie nach "(" oder ",": Aufruf lokal suchen, Server fragen, zeigen.
    /// Ohne offenen Aufruf an der Stelle schließt der Hint, wie im Editor.</summary>
    procedure Hint(const AMarked: string);
    /// <summary>Der Hint an der Marke zeigt die Routine ARoutine, hervorgehoben ist der Parameter AParameter
    /// (ab 0), dessen Text AParameterPart enthält.</summary>
    procedure HintShows(const AMarked, ARoutine: string; AParameter: Integer; const AParameterPart: string);
    /// <summary>Text, den Übernehmen des vorgewählten Eintrags anstelle des getippten Worts einsetzt (nur der
    /// Name); das getippte Wort, wenn nichts vorgewählt ist.</summary>
    function AcceptedText(const AMarked: string): string;
    /// <summary>Öffnet das Tippen des letzten Zeichens an der Marke die Liste, wenn completion.autoMinChars den
    /// Wert AMinChars hat?</summary>
    function OpensWhenTyped(const AMarked: string; AMinChars: Integer): Boolean;
    /// <summary>Erster gezeigter Name aus ANames; '' ohne.</summary>
    function FirstOf(const ANames: array of string): string;
    /// <summary>Erster gezeigter Name der Art AKind; '' ohne.</summary>
    function FirstOfKind(AKind: TDpccItemKind): string;
    /// <summary>Alle Namen aus ANames werden gezeigt; sonst der erste fehlende.</summary>
    function FirstMissing(const ANames: array of string): string;
    /// <summary>Der vorgewählte Eintrag heißt AName und ist ein Schlüsselwort.</summary>
    function KeywordSelected(const AName: string): Boolean;
    /// <summary>An der Marke ist das Schlüsselwort AWord vorgewählt; Übernehmen setzt es ein.</summary>
    procedure SelectsKeyword(const AMarked, AWord: string);
    /// <summary>An der Marke ist AName vorgewählt; Übernehmen setzt den Namen ein, Enter übernimmt den Eintrag.
    /// </summary>
    procedure Selects(const AMarked, AName: string; const ATrigger: string = '');
    /// <summary>An der Marke ist AName vorgewählt; Enter übernimmt den Eintrag (was er einsetzt, prüft der Test).
    /// </summary>
    procedure AcceptsSelected(const AMarked, AName: string; const ATrigger: string = '');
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

    /// <summary>Stand nach der Installation: Kein Buchstabe der fünf Situationen öffnet die Liste von selbst, der
    /// Punkt öffnet sie, die Klammer eines Aufrufs öffnet den Parameter-Hint.</summary>
    [Test]
    procedure InstalledStateTypingNeverOpensDotAndParenDo;

    { S10: procedure Rename(const ANewName: st ▸ string); / function CountOrders: Integ ▸ Integer; /
      procedure TfrmCustomer. ▸ Do ▸ DoSomething(const AName: string); / function TfrmCustomer. ▸ GetTotal }

    /// <summary>Hinter "const ANewName: " ist bei st das Schlüsselwort string vorgewählt.</summary>
    [Test]
    procedure S10StringIsPreselectedForSt;
    /// <summary>Hinter "function CountOrders: " ist bei Integ der Typ Integer vorgewählt.</summary>
    [Test]
    procedure S10IntegerIsPreselectedForInteg;
    /// <summary>Hinter dem Doppelpunkt des Ergebnisses zeigt die Liste keine Felder und Methoden des Formulars.
    /// </summary>
    [Test]
    procedure S10ResultTypeListShowsNoMembers;
    /// <summary>Nach "procedure TfrmCustomer." ist die noch nicht implementierte Methode DoSomething vorgewählt.
    /// </summary>
    [Test]
    procedure S10UnimplementedMethodIsPreselectedAfterTheDot;
    /// <summary>Enter schreibt den ganzen Kopf "DoSomething(const AName: string);".</summary>
    [Test]
    procedure S10EnterWritesTheWholeHead;
    /// <summary>Die schon implementierten Methoden stehen hinter DoSomething.</summary>
    [Test]
    procedure S10ImplementedMethodsStandBehind;
    /// <summary>Nach "function TfrmCustomer." zeigt die Liste nur Funktionen, GetTotal ist vorgewählt; Enter
    /// schreibt den Ergebnistyp mit.</summary>
    [Test]
    procedure S10FunctionHeadListShowsOnlyFunctions;
    /// <summary>Bei "TfrmCustomer.Do" ist DoSomething vorgewählt.</summary>
    [Test]
    procedure S10TypedStartPreselectsTheMethod;
    /// <summary>Stehen die Parameter schon rechts vom Cursor, setzt Enter nur den Namen ein.</summary>
    [Test]
    procedure S10NameOnlyBeforeExistingParameters;
    /// <summary>Ein neuer Name in der Klasse ("procedure DoS") wählt kein Angebot zum Überschreiben vor; Enter
    /// ersetzt das Getippte nicht durch Loaded oder Notification.</summary>
    [Test]
    procedure S10NewNameInTheClassPreselectsNoOverride;

    { S11: procedure ▸ Lo ▸ Loaded; override; / function ▸ ToString / override De ▸ Destroy /
      procedure Loaded; overr ▸ override; / inh ▸ inherited ▸ Cr ▸ Create(AOwner); }

    /// <summary>"procedure " zeigt Loaded und Notification zum Überschreiben, nicht Create, Destroy oder ToString.
    /// </summary>
    [Test]
    procedure S11ProcedureListShowsTheOverridableProcedures;
    /// <summary>Bei Lo ist Loaded vorgewählt; Enter setzt "Loaded; override;" ein und legt den Rumpf an.</summary>
    [Test]
    procedure S11LoadedIsPreselectedForLo;
    /// <summary>Bei No ist Notification vorgewählt.</summary>
    [Test]
    procedure S11NotificationIsPreselectedForNo;
    /// <summary>"function " zeigt ToString zum Überschreiben und wählt es vor.</summary>
    [Test]
    procedure S11FunctionListShowsToString;
    /// <summary>Bei "override De" ist der Destruktor Destroy vorgewählt.</summary>
    [Test]
    [Ignore(cFindingNoDestructorToOverride)]
    procedure S11DestroyIsPreselectedAfterOverride;
    /// <summary>Heute: bei "override De" zeigt die Liste nur Loaded und wählt es vor.</summary>
    [Test]
    procedure S11TodayOnlyLoadedIsShownAfterOverrideDe;
    /// <summary>Hinter dem Kopf einer Methode ist bei overr die Direktive override vorgewählt.</summary>
    [Test]
    procedure S11OverrideIsPreselectedForOverr;
    /// <summary>Im Rumpf des Konstruktors ist bei inh das Schlüsselwort inherited vorgewählt.</summary>
    [Test]
    procedure S11InheritedIsPreselectedForInh;
    /// <summary>Nach "inherited " ist Create(AOwner) vorgewählt; Enter setzt "Create(AOwner);" ein.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S11InheritedCallIsPreselected;
    /// <summary>Heute: nach "inherited " ist btnSave vorgewählt, Create(AOwner) steht an zweiter Stelle.</summary>
    [Test]
    procedure S11TodayAComponentIsPreselectedAfterInherited;
    /// <summary>Bei "inherited Cr" bleibt Create(AOwner) vorgewählt.</summary>
    [Test]
    procedure S11InheritedCallIsPreselectedForCr;
    /// <summary>Nach "inherited Create(" zeigt der Hint den Konstruktor mit AOwner.</summary>
    [Test]
    procedure S11HintShowsTheInheritedConstructor;

    { S12: property Name: string r ▸ read ▸ F ▸ FName write ▸ S ▸ SetName; / … FActive st, de / FCustomer. ▸ Na }

    /// <summary>Hinter dem Typ einer Property ist bei r das Wort read vorgewählt.</summary>
    [Test]
    procedure S12ReadIsPreselectedForR;
    /// <summary>Nach "read " zeigt die Liste die Felder und Getter vom Typ string und keine anderen Mitglieder.
    /// </summary>
    [Test]
    procedure S12ListAfterReadShowsOnlyFittingMembers;
    /// <summary>Nach "read " ist das Feld FName vorgewählt.</summary>
    [Test]
    [Ignore(cFindingCreateOfferSelected)]
    procedure S12FieldOfTheSameNameIsPreselectedAfterRead;
    /// <summary>Heute: nach "read " ist "GetName anlegen" vorgewählt, FName steht an zweiter Stelle.</summary>
    [Test]
    procedure S12TodayTheCreateOfferIsPreselectedAfterRead;
    /// <summary>Bei "read F" ist FName vorgewählt; Enter setzt FName ein.</summary>
    [Test]
    procedure S12FieldIsPreselectedForF;
    /// <summary>Nach "read " steht das Angebot, GetName anzulegen, in der Liste.</summary>
    [Test]
    procedure S12CreateGetterStandsInTheList;
    /// <summary>Bei "write S" ist SetName vorgewählt.</summary>
    [Test]
    procedure S12SetterIsPreselectedForS;
    /// <summary>Hinter den Zugriffen ist bei st das Wort stored vorgewählt.</summary>
    [Test]
    procedure S12StoredIsPreselectedForSt;
    /// <summary>Hinter den Zugriffen ist bei de das Wort default vorgewählt.</summary>
    [Test]
    procedure S12DefaultIsPreselectedForDe;
    /// <summary>Nach "FCustomer." zeigt die Liste die Properties, keine lokale Variable.</summary>
    [Test]
    procedure S12DotListShowsThePropertiesOfTheObject;
    /// <summary>Bei Na ist Name vorgewählt.</summary>
    [Test]
    procedure S12NameIsPreselectedForNa;

    { S13: ra ▸ raise ▸ E ▸ EArg ▸ EArgumentException. ▸ Cr ▸ Create( / ex ▸ except / on E: ▸ … E. ▸ Me }

    /// <summary>Bei ra ist das Schlüsselwort raise vorgewählt.</summary>
    [Test]
    procedure S13RaiseIsPreselectedForRa;
    /// <summary>Nach "raise " zeigt die Liste nur Exception-Klassen.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S13RaiseListShowsOnlyExceptionClasses;
    /// <summary>Bei "raise E" ist die eigene Klasse EOrderError vorgewählt.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S13OwnExceptionIsPreselectedForE;
    /// <summary>Heute: nach "raise " und bei "raise E" ist btnSave vorgewählt, EOrderError steht dahinter.
    /// </summary>
    [Test]
    procedure S13TodayAComponentIsPreselectedAfterRaise;
    /// <summary>Bei EArg ist EArgumentException vorgewählt; Enter setzt "EArgumentException.Create('')" ein.
    /// </summary>
    [Test]
    procedure S13EnterInsertsCreateWithTheMessage;
    /// <summary>EArgumentException.CreateFmt steht direkt hinter EArgumentException.</summary>
    [Test]
    procedure S13CreateFmtStandsRightBehindCreate;
    /// <summary>Nach "EArgumentException." ist bei Cr Create vorgewählt.</summary>
    [Test]
    procedure S13CreateIsPreselectedForCr;
    /// <summary>Nach "Create(" zeigt der Hint den Konstruktor mit Msg.</summary>
    [Test]
    procedure S13HintShowsTheMessageParameter;
    /// <summary>Hinter dem try-Block ist bei ex das Schlüsselwort except vorgewählt, nicht Exception.</summary>
    [Test]
    procedure S13ExceptIsPreselectedForEx;
    /// <summary>Nach "on E: " zeigt die Liste nur Exception-Klassen.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S13HandlerListShowsOnlyExceptionClasses;
    /// <summary>Nach "on E: " ist EConvertError vorgewählt, das StrToInt im try-Block auslöst.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S13ClassFromTheTryBlockIsPreselected;
    /// <summary>Heute: nach "on E: " ist btnSave vorgewählt, EConvertError steht dahinter.</summary>
    [Test]
    procedure S13TodayAComponentIsPreselectedAfterOnE;
    /// <summary>Im Zweig ist nach "E." bei Me Message vorgewählt.</summary>
    [Test]
    [Ignore(cFindingHandlerVariableUnknown)]
    procedure S13MessageIsPreselectedForMe;
    /// <summary>Heute: bei "E.Me" bleibt die Liste zu.</summary>
    [Test]
    procedure S13TodayNoListForTheHandlerVariable;

    { S14: Numbers: TList<Int ▸ Integer>; / Customers: TObjectList< / Ages: TDictionary<st ▸ string, … /
      L := T ▸ TList<Integer>.Cr ▸ Create; / L.Ad ▸ Add( / for x in L / TryGetValue(s, / D.Items[ }

    /// <summary>Nach "TList<" ist bei Int der Typ Integer vorgewählt.</summary>
    [Test]
    [Ignore(cFindingTypeArgumentOrder)]
    procedure S14IntegerIsPreselectedForInt;
    /// <summary>Heute: bei Int ist Int64 vorgewählt, Integer steht an zweiter Stelle.</summary>
    [Test]
    procedure S14TodayInt64IsPreselectedForInt;
    /// <summary>Nach "TList<" zeigt die Liste Typen, keine Variablen und keine Mitglieder des Formulars.</summary>
    [Test]
    procedure S14TypeArgumentListShowsNoVariables;
    /// <summary>Nach "TObjectList<" zeigt die Liste Klassen, nicht Integer und string.</summary>
    [Test]
    procedure S14ObjectListShowsOnlyClasses;
    /// <summary>Beim Schlüssel des Wörterbuchs ist bei st string vorgewählt.</summary>
    [Test]
    procedure S14StringIsPreselectedForTheKey;
    /// <summary>Rechts von "L := " ist bei T der Typ der Variablen TList vorgewählt.</summary>
    [Test]
    [Ignore(cFindingComponentSelected)]
    procedure S14ListTypeIsPreselectedAfterTheAssignment;
    /// <summary>Heute: rechts von "L := " ist bei T btnSave vorgewählt, TList steht an zehnter Stelle.</summary>
    [Test]
    procedure S14TodayAComponentIsPreselectedAfterTheAssignment;
    /// <summary>Nach "TList<Integer>." ist bei Cr Create vorgewählt.</summary>
    [Test]
    procedure S14CreateIsPreselectedBehindTheGenericType;
    /// <summary>Nach "L." ist bei Ad Add vorgewählt.</summary>
    [Test]
    procedure S14AddIsPreselectedForAd;
    /// <summary>Nach "L.Add(" zeigt der Hint Add mit dem Typ Integer.</summary>
    [Test]
    procedure S14HintShowsAddWithTheTypeArgument;
    /// <summary>Nach "for x in " ist bei L die Liste L vorgewählt.</summary>
    [Test]
    procedure S14ListVariableIsPreselectedInForIn;
    /// <summary>Nach "TryGetValue(s, " hebt der Hint Value mit dem Typ Integer hervor.</summary>
    [Test]
    procedure S14HintShowsTryGetValueWithTheValueType;
    /// <summary>Nach "D.Items[" zeigt der Hint den Index Key mit dem Typ string.</summary>
    [Test]
    procedure S14HintShowsTheKeyOfItems;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Completion.Matching,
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

  /// <summary>Felder und Methoden des Formulars.</summary>
  cFormMembers: array[0..6] of string = ('btnSave', 'FCustomer', 'FOrders', 'DoSomething', 'GetTotal', 'IsValid',
    'Refresh');
  /// <summary>Lokale Variablen von btnSaveClick.</summary>
  cLocals: array[0..4] of string = ('s', 'n', 'x', 'L', 'D');
  /// <summary>Exception-Klassen aus Projekt und Bibliothek.</summary>
  cExceptionClasses: array[0..3] of string = ('Exception', 'EConvertError', 'EArgumentException', 'EOrderError');
  /// <summary>Namen, die keine Exception-Klassen sind.</summary>
  cNoExceptions: array[0..10] of string = ('TCustomer', 'TfrmCustomer', 'TObject', 'TComponent', 'TList', 's', 'n',
    'btnSave', 'FCustomer', 'Refresh', 'StrToInt');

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

/// <summary>Die Zeile in Anführungszeichen bis zur Marke, für Meldungen.</summary>
function Where(const AMarked: string): string;
begin
  Result := '"' + TSituationServer.LineOf(AMarked) + '": ';
end;

/// <summary>Wort direkt vor dem Ende der Zeile.</summary>
function WordBefore(const ALine: string): string;
begin
  Result := Copy(ALine, TDpccWord.StartBefore(ALine, Length(ALine)) + 1, MaxInt);
end;

{ TDpccTypingSituations3Tests }

procedure TDpccTypingSituations3Tests.WarmUpFirstUse;
begin
  Setup;
  try
    Open(TSituation3Server.InImpl(cS10Head), '.');
    State;
    AcceptedText(TSituation3Server.InImpl(cS10Head));
    FirstOf(cFormMembers);
    FirstMissing(cFormMembers);
    FirstOfKind(TDpccItemKind.Keyword);
    FController.HandleKey(TDpccNavigationKey.Accept);
    KeywordSelected('override');
    Open(TSituation3Server.InForm(cS11Proc));
    Open(TSituation3Server.InCreate(cS11Inherited));
    Open(TSituation3Server.InCustomer(cS12Read));
    Open(TSituation3Server.InBody(cS13Raise));
    Open(TSituation3Server.InVar(cS14Var));
    Open(TSituation3Server.InBody(cS14AddDot), '.');
    FView.Count;
    FView.PlaceOf('Add');
    Hint(TSituation3Server.InBody(cS13RaiseOpen));
    HintState;
    Hint(TSituation3Server.InBody(cS14AddOpen));
    OpensWhenTyped(TSituation3Server.InBody(cS13Ra), 1);
    Where(TSituation3Server.InBody(cS13Ra));
  finally
    TearDown;
  end;
end;

procedure TDpccTypingSituations3Tests.Setup;
begin
  FServer := TSituation3Server.Create;
  FController := nil;
  FCommitted := Default(TDpccCompletionItem);
  FCommits := 0;
  FHint := TSituationHint.Create;
  FHintRef := FHint;
  FHint.HideSignature;
  FSignature := TDpccSignatureController.Create(FHintRef);
end;

procedure TDpccTypingSituations3Tests.TearDown;
begin
  CloseList;
  FreeAndNil(FSignature);
  FHintRef := nil;
  FHint := nil;
  FreeAndNil(FServer);
  FCommitted := Default(TDpccCompletionItem);
end;

procedure TDpccTypingSituations3Tests.CloseList;
begin
  FreeAndNil(FController);
  FViewRef := nil;
  FView := nil;
  FProviderRef := nil;
  FProvider := nil;
end;

procedure TDpccTypingSituations3Tests.Open(const AMarked, ATrigger: string);
var
  mReply: TJSONObject;
  mContext: TDpccContext;
  mController: TDpccCompletionController;
  mLine: string;
  mWordStart: Integer;
begin
  CloseList;
  FCommitted := Default(TDpccCompletionItem);
  FCommits := 0;
  mContext := Default(TDpccContext);
  mContext.FileName := cCustomerFile;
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
  mReply := FServer.Complete(AMarked, ATrigger);
  try
    FProvider.Items := TDpccServerCompletionProvider.ItemsFromLsp(mReply);
  finally
    mReply.Free;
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

procedure TDpccTypingSituations3Tests.Hint(const AMarked: string);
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
  mReply := FServer.Signature(AMarked);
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

procedure TDpccTypingSituations3Tests.HintShows(const AMarked, ARoutine: string; AParameter: Integer;
  const AParameterPart: string);
begin
  Hint(AMarked);
  Assert.IsTrue(FHint.Shown, Where(AMarked) + 'Hint offen');
  Assert.IsTrue(FHint.Text.Contains(ARoutine), Where(AMarked) + 'Signatur von ' + ARoutine + '; ' + HintState);
  Assert.AreEqual(AParameter, FHint.Parameter, Where(AMarked) + 'hervorgehobener Parameter; ' + HintState);
  Assert.IsTrue(FHint.ParameterText.Contains(AParameterPart),
    Where(AMarked) + 'Parameter mit "' + AParameterPart + '"; ' + HintState);
end;

function TDpccTypingSituations3Tests.AcceptedText(const AMarked: string): string;
var
  mItem: TDpccCompletionItem;
  mWord: string;
begin
  mWord := WordBefore(TSituationServer.LineOf(AMarked));
  Result := mWord;
  if (FController <> nil) and FController.SelectedItem(mItem) then
  begin
    Result := TDpccCompletionMatcher.CommitText(mWord, mItem.Name, TDpccFixedSettings.cFixCase);
  end;
end;

function TDpccTypingSituations3Tests.OpensWhenTyped(const AMarked: string; AMinChars: Integer): Boolean;
var
  mLine: string;
begin
  mLine := TSituationServer.LineOf(AMarked);
  Result := TDpccAutoOpen.Action(TDpccCompletionSource.Typing, mLine, Length(mLine), False, AMinChars) =
    TDpccAutoOpenAction.Query;
end;

function TDpccTypingSituations3Tests.FirstOf(const ANames: array of string): string;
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

function TDpccTypingSituations3Tests.FirstOfKind(AKind: TDpccItemKind): string;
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

function TDpccTypingSituations3Tests.FirstMissing(const ANames: array of string): string;
var
  mName: string;
begin
  Result := '';
  for mName in ANames do
  begin
    if FView.PlaceOf(mName) < 0 then
    begin
      Exit(mName);
    end;
  end;
end;

function TDpccTypingSituations3Tests.KeywordSelected(const AName: string): Boolean;
var
  mItem: TDpccCompletionItem;
begin
  Result := (FController <> nil) and FController.SelectedItem(mItem) and (mItem.Name = AName) and
    (mItem.Kind = TDpccItemKind.Keyword);
end;

procedure TDpccTypingSituations3Tests.SelectsKeyword(const AMarked, AWord: string);
begin
  Open(AMarked);
  Assert.IsTrue(FView.Shown, Where(AMarked) + 'Liste offen; ' + State);
  Assert.IsTrue(KeywordSelected(AWord), Where(AMarked) + 'Schlüsselwort ' + AWord + ' vorgewählt; ' + State);
  Assert.AreEqual(AWord, AcceptedText(AMarked), Where(AMarked) + 'eingesetzter Text');
end;

procedure TDpccTypingSituations3Tests.Selects(const AMarked, AName, ATrigger: string);
begin
  Open(AMarked, ATrigger);
  Assert.IsTrue(FView.Shown, Where(AMarked) + 'Liste offen; ' + State);
  Assert.AreEqual(AName, FView.SelectedName, Where(AMarked) + State);
  Assert.IsFalse(FController.Passive, Where(AMarked) + 'Enter gehört der Liste');
  Assert.AreEqual(AName, AcceptedText(AMarked), Where(AMarked) + 'eingesetzter Text');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(AName, FCommitted.Name, Where(AMarked) + 'Enter übernimmt ' + AName);
end;

procedure TDpccTypingSituations3Tests.AcceptsSelected(const AMarked, AName, ATrigger: string);
begin
  Open(AMarked, ATrigger);
  Assert.IsTrue(FView.Shown, Where(AMarked) + 'Liste offen; ' + State);
  Assert.AreEqual(AName, FView.SelectedName, Where(AMarked) + State);
  Assert.IsFalse(FController.Passive, Where(AMarked) + 'Enter gehört der Liste');
  FController.HandleKey(TDpccNavigationKey.Accept);
  Assert.AreEqual(1, FCommits, Where(AMarked) + 'Enter übernimmt');
  Assert.AreEqual(AName, FCommitted.Name, Where(AMarked) + 'Enter übernimmt ' + AName);
end;

function TDpccTypingSituations3Tests.State: string;
begin
  if (FView = nil) or (FController = nil) then
  begin
    Exit('keine Liste');
  end;
  Result := Format('gezeigt=%s leer=%s vorgewählt="%s" passiv=%s: %s', [BoolToStr(FView.Shown, True),
    BoolToStr(FView.Empty, True), FView.SelectedName, BoolToStr(FController.Passive, True), FView.Names(cShown)]);
end;

function TDpccTypingSituations3Tests.HintState: string;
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

procedure TDpccTypingSituations3Tests.InstalledStateTypingNeverOpensDotAndParenDo;

  function Dot(const AMarked: string; AOpenAfterDot: Boolean): Boolean;
  var
    mLine: string;
  begin
    mLine := TSituationServer.LineOf(AMarked);
    Result := TDpccAutoOpen.DotTrigger(mLine, Length(mLine), AOpenAfterDot);
  end;

  function Paren(const AMarked: string; AParameterHints: Boolean): Boolean;
  var
    mLine: string;
  begin
    mLine := TSituationServer.LineOf(AMarked);
    Result := TDpccAutoOpen.SignatureTrigger(mLine, Length(mLine), AParameterHints);
  end;

var
  mSettings: TDpccPluginSettings;
  mLetterStages: TArray<string>;
  mMarked: string;
begin
  mSettings := TDpccPluginSettings.Defaults;
  Assert.AreEqual(0, mSettings.AutoMinChars, 'completion.autoMinChars');
  mLetterStages := [TSituation3Server.InForm(cS10DeclSt), TSituation3Server.InForm(cS10FuncInteg),
    TSituation3Server.InImpl(cS10HeadDo), TSituation3Server.InForm(cS11ProcLo),
    TSituation3Server.InForm(cS11DirectiveOverr), TSituation3Server.InCreate(cS11Inh),
    TSituation3Server.InCustomer(cS12R), TSituation3Server.InCustomer(cS12ReadF), TSituation3Server.InBody(cS13Ra),
    TSituation3Server.InBody(cS13RaiseEArg), TSituation3Server.InBody(cS13Ex), TSituation3Server.InVar(cS14VarInt),
    TSituation3Server.InBody(cS14ForL)];
  for mMarked in mLetterStages do
  begin
    Assert.IsFalse(OpensWhenTyped(mMarked, mSettings.AutoMinChars), 'öffnet nicht: ' + Where(mMarked));
  end;
  Assert.IsTrue(OpensWhenTyped(TSituation3Server.InBody(cS13Ra), 1), 'mit autoMinChars = 1 öffnet "  ra"');
  Assert.IsTrue(Dot(TSituation3Server.InImpl(cS10Head), mSettings.OpenAfterDot), '"TfrmCustomer." öffnet');
  Assert.IsTrue(Dot(TSituation3Server.InBody(cS12ObjDot), mSettings.OpenAfterDot), '"FCustomer." öffnet');
  Assert.IsTrue(Dot(TSituation3Server.InBody(cS13RaiseDot), mSettings.OpenAfterDot), '"EArgumentException." öffnet');
  Assert.IsTrue(Dot(TSituation3Server.InBody(cS14AddDot), mSettings.OpenAfterDot), '"L." öffnet');
  Assert.IsTrue(Paren(TSituation3Server.InCreate(cS11InheritedOpen), mSettings.ParameterHints),
    '"inherited Create(" öffnet den Hint');
  Assert.IsTrue(Paren(TSituation3Server.InBody(cS13RaiseOpen), mSettings.ParameterHints),
    '"EArgumentException.Create(" öffnet den Hint');
  Assert.IsTrue(Paren(TSituation3Server.InBody(cS14AddOpen), mSettings.ParameterHints), '"L.Add(" öffnet den Hint');
  Assert.IsTrue(Paren(TSituation3Server.InBody(cS14TryOpen), mSettings.ParameterHints),
    '"D.TryGetValue(" öffnet den Hint');
end;

{ S10 }

procedure TDpccTypingSituations3Tests.S10StringIsPreselectedForSt;
begin
  SelectsKeyword(TSituation3Server.InForm(cS10DeclSt), 'string');
end;

procedure TDpccTypingSituations3Tests.S10IntegerIsPreselectedForInteg;
begin
  Selects(TSituation3Server.InForm(cS10FuncInteg), 'Integer');
end;

procedure TDpccTypingSituations3Tests.S10ResultTypeListShowsNoMembers;
begin
  Open(TSituation3Server.InForm(cS10Func));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstOf(cFormMembers), 'keine Mitglieder des Formulars; ' + State);
end;

procedure TDpccTypingSituations3Tests.S10UnimplementedMethodIsPreselectedAfterTheDot;
begin
  Open(TSituation3Server.InImpl(cS10Head), '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('DoSomething', FView.SelectedName, State);
  Assert.AreEqual(0, FView.PlaceOf('DoSomething'), 'an erster Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S10EnterWritesTheWholeHead;
begin
  AcceptsSelected(TSituation3Server.InImpl(cS10Head), 'DoSomething', '.');
  Assert.IsTrue(FCommitted.HasTextEdit, 'mit Textänderung');
  Assert.AreEqual('DoSomething(const AName: string);', FCommitted.TextEdit.NewText, 'der ganze Kopf');
  Assert.AreEqual(0, Length(FCommitted.AdditionalEdits), 'kein Rumpf, keine weiteren Änderungen');
end;

procedure TDpccTypingSituations3Tests.S10ImplementedMethodsStandBehind;
const
  cImplemented: array[0..2] of string = ('FormCreate', 'btnSaveClick', 'Refresh');
var
  mName: string;
begin
  Open(TSituation3Server.InImpl(cS10Head), '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  for mName in cImplemented do
  begin
    Assert.IsTrue(FView.PlaceOf(mName) > FView.PlaceOf('DoSomething'), mName + ' hinter DoSomething; ' + State);
  end;
end;

procedure TDpccTypingSituations3Tests.S10FunctionHeadListShowsOnlyFunctions;
begin
  AcceptsSelected(TSituation3Server.InImpl(cS10FuncHead), 'GetTotal', '.');
  Assert.AreEqual('GetTotal: Integer;', FCommitted.TextEdit.NewText, 'mit Ergebnistyp');
  Open(TSituation3Server.InImpl(cS10FuncHead), '.');
  Assert.AreEqual('', FirstOf(['DoSomething', 'FormCreate', 'btnSaveClick', 'Refresh']), 'keine Prozedur; ' + State);
end;

procedure TDpccTypingSituations3Tests.S10TypedStartPreselectsTheMethod;
begin
  AcceptsSelected(TSituation3Server.InImpl(cS10HeadDo), 'DoSomething');
  Assert.AreEqual('DoSomething(const AName: string);', FCommitted.TextEdit.NewText, 'der ganze Kopf');
end;

procedure TDpccTypingSituations3Tests.S10NameOnlyBeforeExistingParameters;
begin
  AcceptsSelected(TSituation3Server.InImpl(cS10HeadBeforeParams), 'DoSomething');
  Assert.AreEqual('DoSomething', FCommitted.TextEdit.NewText, 'nur der Name');
end;

procedure TDpccTypingSituations3Tests.S10NewNameInTheClassPreselectsNoOverride;
begin
  Open(TSituation3Server.InForm(cS10NewName));
  Assert.IsFalse(FView.Shown and IsOneOf(FView.SelectedName, ['Loaded', 'Notification']),
    'kein Überschreiben vorgewählt; ' + State);
  Assert.AreEqual('DoS', AcceptedText(TSituation3Server.InForm(cS10NewName)), 'das Getippte bleibt');
end;

{ S11 }

procedure TDpccTypingSituations3Tests.S11ProcedureListShowsTheOverridableProcedures;
begin
  Open(TSituation3Server.InForm(cS11Proc));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(['Loaded', 'Notification']), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(['Create', 'Destroy', 'ToString']), 'kein Konstruktor, Destruktor, Funktion; ' +
    State);
end;

procedure TDpccTypingSituations3Tests.S11LoadedIsPreselectedForLo;
begin
  AcceptsSelected(TSituation3Server.InForm(cS11ProcLo), 'Loaded');
  Assert.AreEqual('Loaded; override;', FCommitted.InsertText, 'Deklaration mit override');
  Assert.AreEqual(1, Length(FCommitted.AdditionalEdits), 'mit Rumpf');
end;

procedure TDpccTypingSituations3Tests.S11NotificationIsPreselectedForNo;
begin
  AcceptsSelected(TSituation3Server.InForm(cS11ProcNo), 'Notification');
  Assert.AreEqual('Notification(AComponent: TComponent; Operation: TOperation); override;', FCommitted.InsertText,
    'Deklaration mit den Parametern des Vorfahren');
end;

procedure TDpccTypingSituations3Tests.S11FunctionListShowsToString;
begin
  AcceptsSelected(TSituation3Server.InForm(cS11Function), 'ToString');
  Assert.AreEqual('ToString: string; override;', FCommitted.InsertText, 'Deklaration mit override');
end;

procedure TDpccTypingSituations3Tests.S11DestroyIsPreselectedAfterOverride;
begin
  AcceptsSelected(TSituation3Server.InForm(cS11OverrideDe), 'Destroy');
  Assert.AreEqual('destructor Destroy; override;', FCommitted.TextEdit.NewText, 'Deklaration des Destruktors');
end;

procedure TDpccTypingSituations3Tests.S11TodayOnlyLoadedIsShownAfterOverrideDe;
begin
  Open(TSituation3Server.InForm(cS11OverrideDe));
  Assert.AreEqual(1, FView.Count, 'nur ein Eintrag; ' + State);
  Assert.AreEqual(-1, FView.PlaceOf('Destroy'), 'kein Destroy; ' + State);
  AcceptsSelected(TSituation3Server.InForm(cS11OverrideDe), 'Loaded');
  Assert.AreEqual('procedure Loaded; override;', FCommitted.TextEdit.NewText, 'Deklaration von Loaded');
end;

procedure TDpccTypingSituations3Tests.S11OverrideIsPreselectedForOverr;
begin
  SelectsKeyword(TSituation3Server.InForm(cS11DirectiveOverr), 'override');
end;

procedure TDpccTypingSituations3Tests.S11InheritedIsPreselectedForInh;
begin
  SelectsKeyword(TSituation3Server.InCreate(cS11Inh), 'inherited');
end;

procedure TDpccTypingSituations3Tests.S11InheritedCallIsPreselected;
begin
  AcceptsSelected(TSituation3Server.InCreate(cS11Inherited), 'Create(AOwner)');
  Assert.AreEqual('Create(AOwner);', FCommitted.TextEdit.NewText, 'Aufruf mit Argument');
  Assert.AreEqual('same', FCommitted.InheritedMatch, 'gleiche Parameter');
end;

procedure TDpccTypingSituations3Tests.S11TodayAComponentIsPreselectedAfterInherited;
begin
  Open(TSituation3Server.InCreate(cS11Inherited));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('btnSave', FView.SelectedName, State);
  Assert.AreEqual(1, FView.PlaceOf('Create(AOwner)'), 'Create(AOwner) an zweiter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S11InheritedCallIsPreselectedForCr;
begin
  AcceptsSelected(TSituation3Server.InCreate(cS11InheritedCr), 'Create(AOwner)');
  Assert.AreEqual('Create(AOwner);', FCommitted.TextEdit.NewText, 'Aufruf mit Argument');
end;

procedure TDpccTypingSituations3Tests.S11HintShowsTheInheritedConstructor;
begin
  HintShows(TSituation3Server.InCreate(cS11InheritedOpen), 'Create', 0, 'AOwner');
end;

{ S12 }

procedure TDpccTypingSituations3Tests.S12ReadIsPreselectedForR;
begin
  SelectsKeyword(TSituation3Server.InCustomer(cS12R), 'read');
end;

procedure TDpccTypingSituations3Tests.S12ListAfterReadShowsOnlyFittingMembers;
begin
  Open(TSituation3Server.InCustomer(cS12Read));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(['FName', 'FCity', 'GetDisplayName']), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(['FAge', 'FActive', 'GetAge', 'SetName', 'SetAge', 'Clear']),
    'gehört nicht dazu; ' + State);
end;

procedure TDpccTypingSituations3Tests.S12FieldOfTheSameNameIsPreselectedAfterRead;
begin
  Open(TSituation3Server.InCustomer(cS12Read));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('FName', FView.SelectedName, State);
end;

procedure TDpccTypingSituations3Tests.S12TodayTheCreateOfferIsPreselectedAfterRead;
begin
  Open(TSituation3Server.InCustomer(cS12Read));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('GetName anlegen', FView.SelectedName, State);
  Assert.AreEqual(1, FView.PlaceOf('FName'), 'FName an zweiter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S12FieldIsPreselectedForF;
begin
  Selects(TSituation3Server.InCustomer(cS12ReadF), 'FName');
  Assert.IsFalse(FCommitted.IsAction, 'Enter legt nichts an');
end;

procedure TDpccTypingSituations3Tests.S12CreateGetterStandsInTheList;
var
  mPlace: Integer;
  mFound: Boolean;
begin
  Open(TSituation3Server.InCustomer(cS12Read));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  mFound := False;
  for mPlace := 0 to FView.Count - 1 do
  begin
    if FView.ItemAt(mPlace).IsAction and FView.ItemAt(mPlace).HasTextEdit and
      (FView.ItemAt(mPlace).TextEdit.NewText = 'GetName') then
    begin
      mFound := True;
    end;
  end;
  Assert.IsTrue(mFound, 'Angebot, GetName anzulegen; ' + State);
end;

procedure TDpccTypingSituations3Tests.S12SetterIsPreselectedForS;
begin
  Selects(TSituation3Server.InCustomer(cS12WriteS), 'SetName');
end;

procedure TDpccTypingSituations3Tests.S12StoredIsPreselectedForSt;
begin
  SelectsKeyword(TSituation3Server.InCustomer(cS12FlagSt), 'stored');
end;

procedure TDpccTypingSituations3Tests.S12DefaultIsPreselectedForDe;
begin
  SelectsKeyword(TSituation3Server.InCustomer(cS12FlagDe), 'default');
end;

procedure TDpccTypingSituations3Tests.S12DotListShowsThePropertiesOfTheObject;
begin
  Open(TSituation3Server.InBody(cS12ObjDot), '.');
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(['Name', 'DisplayName', 'Age']), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(cLocals), 'keine lokale Variable; ' + State);
end;

procedure TDpccTypingSituations3Tests.S12NameIsPreselectedForNa;
begin
  Selects(TSituation3Server.InBody(cS12ObjNa), 'Name');
end;

{ S13 }

procedure TDpccTypingSituations3Tests.S13RaiseIsPreselectedForRa;
begin
  SelectsKeyword(TSituation3Server.InBody(cS13Ra), 'raise');
end;

procedure TDpccTypingSituations3Tests.S13RaiseListShowsOnlyExceptionClasses;
begin
  Open(TSituation3Server.InBody(cS13Raise));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(cExceptionClasses), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(cNoExceptions), 'keine andere Klasse, Variable oder Routine; ' + State);
  Assert.AreEqual('', FirstOfKind(TDpccItemKind.Keyword), 'kein Schlüsselwort; ' + State);
end;

procedure TDpccTypingSituations3Tests.S13OwnExceptionIsPreselectedForE;
begin
  Open(TSituation3Server.InBody(cS13RaiseE));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('EOrderError', FView.SelectedName, State);
end;

procedure TDpccTypingSituations3Tests.S13TodayAComponentIsPreselectedAfterRaise;
begin
  Open(TSituation3Server.InBody(cS13Raise));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('btnSave', FView.SelectedName, State);
  Assert.AreEqual('btnSave', FirstOf(cNoExceptions), 'einzige andere; ' + State);
  Assert.AreEqual(1, FView.PlaceOf('EOrderError'), 'EOrderError an zweiter Stelle; ' + State);
  Open(TSituation3Server.InBody(cS13RaiseE));
  Assert.AreEqual('btnSave', FView.SelectedName, 'bei "raise E"; ' + State);
  Assert.AreEqual(1, FView.PlaceOf('EOrderError'), 'EOrderError an zweiter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S13EnterInsertsCreateWithTheMessage;
begin
  AcceptsSelected(TSituation3Server.InBody(cS13RaiseEArg), 'EArgumentException');
  Assert.AreEqual('EArgumentException.Create('''')', FCommitted.InsertText, 'mit Create und leerer Meldung');
end;

procedure TDpccTypingSituations3Tests.S13CreateFmtStandsRightBehindCreate;
begin
  Open(TSituation3Server.InBody(cS13RaiseEArg));
  Assert.IsTrue(FView.PlaceOf('EArgumentException') >= 0, 'EArgumentException gezeigt; ' + State);
  Assert.AreEqual(FView.PlaceOf('EArgumentException') + 1, FView.PlaceOf('EArgumentException.CreateFmt'),
    'CreateFmt direkt dahinter; ' + State);
end;

procedure TDpccTypingSituations3Tests.S13CreateIsPreselectedForCr;
begin
  Selects(TSituation3Server.InBody(cS13RaiseCr), 'Create');
end;

procedure TDpccTypingSituations3Tests.S13HintShowsTheMessageParameter;
begin
  HintShows(TSituation3Server.InBody(cS13RaiseOpen), 'Create', 0, 'Msg');
end;

procedure TDpccTypingSituations3Tests.S13ExceptIsPreselectedForEx;
begin
  SelectsKeyword(TSituation3Server.InBody(cS13Ex), 'except');
end;

procedure TDpccTypingSituations3Tests.S13HandlerListShowsOnlyExceptionClasses;
begin
  Open(TSituation3Server.InBody(cS13Handler));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(cExceptionClasses), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(cNoExceptions), 'keine andere Klasse, Variable oder Routine; ' + State);
end;

procedure TDpccTypingSituations3Tests.S13ClassFromTheTryBlockIsPreselected;
begin
  Open(TSituation3Server.InBody(cS13Handler));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('EConvertError', FView.SelectedName, State);
end;

procedure TDpccTypingSituations3Tests.S13TodayAComponentIsPreselectedAfterOnE;
begin
  Open(TSituation3Server.InBody(cS13Handler));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('btnSave', FView.SelectedName, State);
  Assert.AreEqual('btnSave', FirstOf(cNoExceptions), 'einzige andere; ' + State);
  Assert.AreEqual(1, FView.PlaceOf('EConvertError'), 'EConvertError an zweiter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S13MessageIsPreselectedForMe;
begin
  Selects(TSituation3Server.InBody(cS13MessageMe), 'Message');
end;

procedure TDpccTypingSituations3Tests.S13TodayNoListForTheHandlerVariable;
begin
  Open(TSituation3Server.InBody(cS13MessageMe));
  Assert.IsFalse(FView.Shown, State);
  Assert.AreEqual(0, FView.Count, State);
end;

{ S14 }

procedure TDpccTypingSituations3Tests.S14IntegerIsPreselectedForInt;
begin
  Selects(TSituation3Server.InVar(cS14VarInt), 'Integer');
end;

procedure TDpccTypingSituations3Tests.S14TodayInt64IsPreselectedForInt;
begin
  Selects(TSituation3Server.InVar(cS14VarInt), 'Int64');
  Open(TSituation3Server.InVar(cS14VarInt));
  Assert.AreEqual(1, FView.PlaceOf('Integer'), 'Integer an zweiter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S14TypeArgumentListShowsNoVariables;
begin
  Open(TSituation3Server.InVar(cS14Var));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('', FirstMissing(['Integer', 'string', 'TCustomer']), 'fehlt; ' + State);
  Assert.AreEqual('', FirstOf(cLocals), 'keine lokale Variable; ' + State);
  Assert.AreEqual('', FirstOf(cFormMembers), 'keine Mitglieder des Formulars; ' + State);
end;

procedure TDpccTypingSituations3Tests.S14ObjectListShowsOnlyClasses;
begin
  Open(TSituation3Server.InVar(cS14ObjList));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.IsTrue(FView.PlaceOf('TCustomer') >= 0, 'TCustomer gezeigt; ' + State);
  Assert.AreEqual('', FirstOf(['Integer', 'string', 'Boolean']), 'keine Grundtypen; ' + State);
end;

procedure TDpccTypingSituations3Tests.S14StringIsPreselectedForTheKey;
begin
  Open(TSituation3Server.InVar(cS14DictSt));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('string', FView.SelectedName, State);
  Assert.AreEqual('string', AcceptedText(TSituation3Server.InVar(cS14DictSt)), 'eingesetzter Text');
end;

procedure TDpccTypingSituations3Tests.S14ListTypeIsPreselectedAfterTheAssignment;
begin
  Selects(TSituation3Server.InBody(cS14AssignT), 'TList');
end;

procedure TDpccTypingSituations3Tests.S14TodayAComponentIsPreselectedAfterTheAssignment;
begin
  Open(TSituation3Server.InBody(cS14AssignT));
  Assert.IsTrue(FView.Shown, 'Liste offen; ' + State);
  Assert.AreEqual('btnSave', FView.SelectedName, State);
  Assert.AreEqual(9, FView.PlaceOf('TList'), 'TList an zehnter Stelle; ' + State);
end;

procedure TDpccTypingSituations3Tests.S14CreateIsPreselectedBehindTheGenericType;
begin
  Selects(TSituation3Server.InBody(cS14TypeCr), 'Create');
end;

procedure TDpccTypingSituations3Tests.S14AddIsPreselectedForAd;
begin
  Selects(TSituation3Server.InBody(cS14AddAd), 'Add');
end;

procedure TDpccTypingSituations3Tests.S14HintShowsAddWithTheTypeArgument;
begin
  HintShows(TSituation3Server.InBody(cS14AddOpen), 'Add', 0, 'Integer');
end;

procedure TDpccTypingSituations3Tests.S14ListVariableIsPreselectedInForIn;
begin
  Selects(TSituation3Server.InBody(cS14ForL), 'L');
end;

procedure TDpccTypingSituations3Tests.S14HintShowsTryGetValueWithTheValueType;
begin
  HintShows(TSituation3Server.InBody(cS14TrySecond), 'TryGetValue', 1, 'Integer');
end;

procedure TDpccTypingSituations3Tests.S14HintShowsTheKeyOfItems;
begin
  HintShows(TSituation3Server.InBody(cS14Items), 'Items', 0, 'string');
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccTypingSituations3Tests);

end.
