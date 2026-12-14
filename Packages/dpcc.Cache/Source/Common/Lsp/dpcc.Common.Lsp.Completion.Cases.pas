unit dpcc.Common.Lsp.Completion.Cases;

// Die Fälle von textDocument/completion in fester Reihenfolge: ohne Syntaxbaum (Direktiven, Feldnamen in
// Strings) und mit Baum und Resolver (Angebote oben in der Liste, exklusive Listen, die allgemeine Liste). Aus
// dpcc.Common.Lsp.Completion herausgelöst. Seit dem Rückbau R2 ohne Schnellbefehle (#293), Wertdarstellungen
// (#854), Code-Erzeugung (resourcestring #473, try…finally #489, Methode anlegen #472, with auflösen #50, Felder
// zuweisen #491, Deklarieren #471) und Kontext-Vorlagen mit Klassen-/Typbefehlen (#51).

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Forms,
  dpcc.Common.Lsp.Completion.Postfix,
  dpcc.Common.Lsp.Completion.Hooks;

type
  /// <summary>Ergebnis eines Falls der Vervollständigung: weiter mit dem nächsten Fall oder
  /// fertig mit TCompletionAnswer.Exclusive.</summary>
  TCompletionOutcome = (Next, Answered);

  /// <summary>Antwort im Aufbau (4.2 Schritt 5): Hinweise oben, vorab bestimmte Einträge
  /// (Aufzählungswerte; bei Staffelung schon gesendet), die allgemeine Liste und der Schluss
  /// (seit dem Rückbau R2 leer). Ein exklusiver Fall antwortet mit Exclusive allein.</summary>
  TCompletionAnswer = class
  public
    Hints: TArray<TCompletionItem>;
    Prefetched: TArray<TCompletionItem>;
    /// <summary>Komponenten des Formulars an dieser Stelle (#455, TCompletionForms.ComponentItems): Sie stehen nicht
    /// vorab, sondern als gewöhnliche Felder in der allgemeinen Liste und tragen dort nur die Marke Form. Die nur über
    /// ihren Typ passenden (ByType) hängt die allgemeine Liste hinten an.</summary>
    Components: TArray<TCompletionItem>;
    /// <summary>Zielvariable der Zuweisung, wenn Prefetched die Werte ihres Typs bringt
    /// (TCompletionValues.ExpectedValues): Die allgemeine Liste stellt sie hinter die übrigen passenden Einträge.
    /// '' sonst.</summary>
    Target: string;
    Body: TArray<TCompletionItem>;
    Tail: TArray<TCompletionItem>;
    Incomplete: Boolean;
    Exclusive: TCompletionItems;
    /// <summary>Postfix-Vorlagen des Dokuments (#188), gesetzt vor der allgemeinen Liste.</summary>
    Postfix: TPostfixOptions;
    /// <summary>partialResultToken (#616); '' ohne Staffelung.</summary>
    Token: string;
    /// <summary>Schon als $/progress gesendete Einträge; die Antwort setzt sortText dahinter fort.</summary>
    SentCount: Integer;
    Partial: TCompletionPartialProc;
    Cancellation: IJsonRpcCancellationToken;
    Forms: TCompletionFormFunc;
    /// <summary>Rückrufe und Schalter der Vervollständigung; gehört der TLspCompletion.</summary>
    Hooks: TCompletionHooks;
  end;

  /// <summary>Ein Fall von textDocument/completion; die Reihenfolge legen TextCases und TreeCases fest.
  /// </summary>
  TCompletionCase = reference to function(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;

  TCompletionCases = class
  public
    /// <summary>Fälle ohne Syntaxbaum, in dieser Reihenfolge: Direktiven (#102), Feld- und Parameternamen im
    /// String-Literal (#461).</summary>
    class function TextCases: TArray<TCompletionCase>; static;
    /// <summary>Fälle mit Baum und Resolver, in der Reihenfolge der Auswertung.</summary>
    class function TreeCases: TArray<TCompletionCase>; static;
    /// <summary>Läuft ACases der Reihe nach, bis einer antwortet; True dann.</summary>
    class function Run(const ACases: TArray<TCompletionCase>; ARequest: TCompletionRequest;
      AAnswer: TCompletionAnswer): Boolean; static;
    /// <summary>"Sender." in einem Ereignisbehandler mit "Sender: TObject" (#480): Ist die Methode im Formular
    /// Komponenten zugewiesen, die Mitglieder des nächsten gemeinsamen Vorfahren ihrer Typen. Jeder Eintrag
    /// ersetzt "Sender.Na" (TextEdit) durch die Umwandlung nach Settings.SenderCast und den Namen. False ohne
    /// Zuweisung im Formular (über AForms), bei bereits umgewandeltem Sender oder wenn der gemeinsame Typ TObject
    /// ist.</summary>
    class function SenderItems(ARequest: TCompletionRequest; const AForms: TCompletionFormFunc;
      out AItems: TCompletionItems): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Common.Pascal.FormatRoutines,
  dpcc.Common.Editing.Contract,
  dpcc.Common.Editing.DocComments,
  dpcc.Common.Lsp.ConditionalSymbols,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.CompletionJson,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.Values,
  dpcc.Common.Lsp.Completion.Declarations,
  dpcc.Common.Lsp.Completion.Names,
  dpcc.Common.Lsp.Completion.Methods,
  dpcc.Common.Lsp.Completion.MethodHeads,
  dpcc.Common.Lsp.Completion.RecordConsts,
  dpcc.Common.Lsp.Completion.XmlDocs,
  dpcc.Common.Lsp.Completion.Directives,
  dpcc.Common.Lsp.Completion.Lists,
  dpcc.Common.Lsp.Completion.Strings,
  dpcc.Common.Lsp.Completion.FieldAccessors,
  dpcc.Common.Lsp.Completion.DeclareLocal,
  dpcc.Common.Diagnostics.RequestScope;

/// <summary>Answered, wenn AFound; sonst Next.</summary>
function AnsweredIf(AFound: Boolean): TCompletionOutcome;
begin
  Result := TCompletionOutcome.Next;
  if AFound then
  begin
    Result := TCompletionOutcome.Answered;
  end;
end;

/// <summary>AAnswer antwortet mit AItem allein.</summary>
function AnswerWith(AAnswer: TCompletionAnswer; const AItem: TCompletionItem): TCompletionOutcome;
begin
  AAnswer.Exclusive := Default(TCompletionItems);
  AAnswer.Exclusive.Items := [AItem];
  Result := TCompletionOutcome.Answered;
end;

/// <summary>AItems ohne die Schlüsselwörter aus AddKeywords (#31).</summary>
function WithoutKeywords(const AItems: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mItem: TCompletionItem;
  mCount: Integer;
begin
  // Einmal anlegen statt je Eintrag anhängen, wie WithoutNames.
  Result := nil;
  SetLength(Result, Length(AItems));
  mCount := 0;
  for mItem in AItems do
  begin
    if mItem.Kind <> cKindKeyword then
    begin
      Result[mCount] := mItem;
      Inc(mCount);
    end;
  end;
  SetLength(Result, mCount);
end;

/// <summary>AItems ohne die Namen aus ANames (#448: vorab bestimmte Einträge).</summary>
function WithoutNames(const AItems, ANames: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mNames: TDictionary<string, Boolean>;
  mItem: TCompletionItem;
  mCount: Integer;
begin
  if Length(ANames) = 0 then
  begin
    Exit(AItems);
  end;
  mNames := TDictionary<string, Boolean>.Create;
  try
    for mItem in ANames do
    begin
      mNames.AddOrSetValue(LowerCase(mItem.Name), True);
    end;
    Result := nil;
    SetLength(Result, Length(AItems));
    mCount := 0;
    for mItem in AItems do
    begin
      if not mNames.ContainsKey(LowerCase(mItem.Name)) then
      begin
        Result[mCount] := mItem;
        Inc(mCount);
      end;
    end;
    SetLength(Result, mCount);
  finally
    mNames.Free;
  end;
end;

/// <summary>AItems mit der Marke Form an den Feldern der Klasse, die Komponenten des Formulars sind (#455): Name wie
/// eine der AComponents, Feld der Klasse (Scope 3). Rang und Stelle bleiben die eines gewöhnlichen Felds.</summary>
function WithFormMarks(const AItems, AComponents: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mForms: TDictionary<string, string>;
  mComponent: TCompletionItem;
  mForm: string;
  mIndex: Integer;
begin
  Result := AItems;
  if (Length(AComponents) = 0) or (Length(AItems) = 0) then
  begin
    Exit;
  end;
  mForms := TDictionary<string, string>.Create;
  try
    for mComponent in AComponents do
    begin
      if not mComponent.ByType then
      begin
        mForms.AddOrSetValue(LowerCase(mComponent.Name), mComponent.Form);
      end;
    end;
    Result := Copy(AItems);
    for mIndex := 0 to High(Result) do
    begin
      if (Result[mIndex].Kind = cKindField) and (Result[mIndex].Scope = 3) and (Result[mIndex].Form = '') and
        mForms.TryGetValue(LowerCase(Result[mIndex].Name), mForm) then
      begin
        Result[mIndex].Form := mForm;
      end;
    end;
  finally
    mForms.Free;
  end;
end;

/// <summary>Komponenten aus AComponents, die AItems nicht hat, damit keine aus der Liste verschwindet: die nur über
/// ihren Typ passenden ("button" findet btnSave: TButton; die allgemeine Liste bringt sie nicht, ihr Name passt ja
/// nicht) und die nur in der Formulardatei stehenden (dort umbenannt, die Unit noch nicht). Letztere nur, wo AItems
/// Felder des Formulars zeigt (eines trägt die Marke Form), nicht etwa nach "raise ".</summary>
function MissingComponents(const AComponents, AItems: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mComponent, mItem: TCompletionItem;
  mFields: Boolean;
begin
  mFields := False;
  for mItem in AItems do
  begin
    if mItem.Form <> '' then
    begin
      mFields := True;
      Break;
    end;
  end;
  Result := nil;
  for mComponent in AComponents do
  begin
    if mComponent.ByType or mFields then
    begin
      Result := Result + [mComponent];
    end;
  end;
  Result := WithoutNames(Result, AItems);
end;

/// <summary>AItems mit der Zielvariablen ATarget der Zuweisung hinter den übrigen passenden Einträgen (Fits) und
/// als AssignTarget markiert: "Fertig := |" erwartet einen Wert, selten die Variable selbst. Sie bleibt in der
/// Liste. Ohne ATarget und ohne passenden Eintrag dieses Namens unverändert.</summary>
function WithTargetLast(const AItems: TArray<TCompletionItem>; const ATarget: string): TArray<TCompletionItem>;
var
  mIndex, mFound, mLast: Integer;
  mItem: TCompletionItem;
begin
  Result := AItems;
  if ATarget = '' then
  begin
    Exit;
  end;
  mFound := -1;
  mLast := -1;
  for mIndex := 0 to High(AItems) do
  begin
    if not AItems[mIndex].Fits then
    begin
      Continue;
    end;
    mLast := mIndex;
    // Der Eintrag selbst, nicht seine Umwandlung (#490) oder eine gleichnamige Variante (#475).
    if (mFound < 0) and SameText(AItems[mIndex].Name, ATarget) and (AItems[mIndex].Conversion = '') and
      (AItems[mIndex].SameNameOf = '') and (AItems[mIndex].Action = '') then
    begin
      mFound := mIndex;
    end;
  end;
  // Mit gleichnamigen Varianten direkt dahinter (#475) bleibt der Eintrag bei ihnen.
  if (mFound < 0) or ((mFound < High(AItems)) and (AItems[mFound + 1].SameNameOf <> '')) then
  begin
    Exit;
  end;
  Result := Copy(AItems);
  mItem := Result[mFound];
  mItem.AssignTarget := True;
  for mIndex := mFound to mLast - 1 do
  begin
    Result[mIndex] := Result[mIndex + 1];
  end;
  Result[mLast] := mItem;
end;

/// <summary>„Parameter abgleichen“ (#88) als Eintrag, wenn der Cursor in einem ///-Block über einer Routine
/// steht, deren Signatur nicht mehr zum Block passt: An der Cursorstelle ändert sich nichts, fehlende
/// &lt;param&gt; und markierte überzählige kommen als Zusatzänderungen.</summary>
function DocParamsItem(ARequest: TCompletionRequest; out AItem: TCompletionItem): Boolean;
var
  mAction: TCodeAction;
begin
  AItem := Default(TCompletionItem);
  Result := TDocComments.AdjustBlock(ARequest.Text, ARequest.Tree, ARequest.Position.Line, mAction);
  if not Result then
  begin
    Exit;
  end;
  AItem.Name := mAction.Title;
  AItem.Kind := cKindSnippet;
  AItem.Detail := 'Code Completion - dpcc';
  AItem.Fits := True;
  AItem.Pinned := True;
  AItem.Action := 'docParams';
  AItem.HasTextEdit := True;
  AItem.TextEdit := TRuleEdit.Create(TTextRange.Create(ARequest.Position, ARequest.Position), '');
  AItem.AdditionalEdits := mAction.Edits;
end;

/// <summary>Sendet AItems als $/progress und zählt sie zu den gesendeten.</summary>
procedure SendProgress(AAnswer: TCompletionAnswer; const AItems: TArray<TCompletionItem>);
var
  mParams: TJSONObject;
begin
  mParams := TJSONObject.Create;
  mParams.AddPair('token', AAnswer.Token);
  mParams.AddPair('value', CompletionItemsToJson(AItems, AAnswer.SentCount));
  Inc(AAnswer.SentCount, Length(AItems));
  AAnswer.Hooks.Notify('$/progress', mParams);
end;

/// <summary>Teilergebnisse als $/progress (#616); zwischen den Stufen bricht eine veraltete Anfrage ab.</summary>
function PartialSender(AAnswer: TCompletionAnswer): TCompletionPartialProc;
begin
  Result :=
    procedure(const AItems: TArray<TCompletionItem>)
    var
      mItems: TArray<TCompletionItem>;
    begin
      AAnswer.Cancellation.ThrowIfCancellationRequested;
      // Die vorab bestimmten Einträge kamen schon (#448); die Zielvariable der Zuweisung hinter die passenden.
      mItems := WithTargetLast(WithFormMarks(WithoutNames(AItems, AAnswer.Prefetched), AAnswer.Components),
        AAnswer.Target);
      if Length(mItems) > 0 then
      begin
        SendProgress(AAnswer, mItems);
      end;
    end;
end;

{ Fälle ohne Syntaxbaum }

function DirectiveCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mContext: TConditionalContext;
begin
  mContext := TConditionalContext.Default;
  if Assigned(AAnswer.Hooks.SymbolsFor) then
  begin
    mContext := AAnswer.Hooks.SymbolsFor(ARequest.Uri);
  end;
  Result := AnsweredIf(TCompletionDirectives.SymbolItems(ARequest, mContext, AAnswer.Exclusive) or
    TCompletionDirectives.DirectiveItems(ARequest, AAnswer.Exclusive));
  // Abgeschaltet (directives.completion): in der Direktive gar nichts, auch nicht die übrige Liste.
  if (Result = TCompletionOutcome.Answered) and not mContext.CompletionEnabled then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
  end;
end;

function DataNameCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionForms.DataNameItems(ARequest, AAnswer.Exclusive));
end;

{ Fälle mit Baum und Resolver }

/// <summary>XMLDoc-Kommentare (K4, dpcc.Common.Lsp.Completion.XmlDocs): in einer ///-Zeile hinter "&lt;" die Tags,
/// hinter "&lt;/" die offenen Tags, in name="…" die Parameter bzw. Typparameter der Deklaration darunter, in
/// cref="…" Typen und Symbole; nur diese Liste, auch leer. Hinter "&lt;" steht „Parameter abgleichen“ (#88) davor,
/// wenn es gilt. Mit den Auslösern "&lt;" und '"' antwortet jede andere Stelle leer: Im Code öffnen sie nichts.
/// </summary>
function XmlDocCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mSite: TXmlDocSite;
  mItem: TCompletionItem;
begin
  Result := TCompletionOutcome.Next;
  if TCompletionXmlDocs.SiteAt(ARequest, mSite) then
  begin
    AAnswer.Exclusive := TCompletionXmlDocs.Items(ARequest, mSite, AAnswer.Hooks.SnippetSupport);
    if (mSite.Place = TXmlDocPlace.Tag) and (not Assigned(AAnswer.Hooks.DocCommentsFor) or
      AAnswer.Hooks.DocCommentsFor(ARequest.Uri)) and DocParamsItem(ARequest, mItem) then
    begin
      AAnswer.Exclusive.Items := [mItem] + AAnswer.Exclusive.Items;
    end;
    TRequestDiagnostics.Note('ctx', 'xmlDoc');
    TRequestDiagnostics.ResultCount(Length(AAnswer.Exclusive.Items));
    if Length(AAnswer.Exclusive.Items) = 0 then
    begin
      TRequestDiagnostics.DefaultReason('noCandidates');
    end;
    Exit(TCompletionOutcome.Answered);
  end;
  if (ARequest.Trigger = '<') or (ARequest.Trigger = '"') then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
    Result := TCompletionOutcome.Answered;
  end;
end;

/// <summary>„Parameter abgleichen“ (#88): Strg+Leer in einem ///-Block, dessen Routine andere Parameter hat; dann
/// nur dieses Angebot. An den Stellen von XmlDocCase steht es dort vor den Tags.</summary>
function DocParamsCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItem: TCompletionItem;
begin
  Result := TCompletionOutcome.Next;
  if (not Assigned(AAnswer.Hooks.DocCommentsFor) or AAnswer.Hooks.DocCommentsFor(ARequest.Uri)) and
    DocParamsItem(ARequest, mItem) then
  begin
    Result := AnswerWith(AAnswer, mItem);
  end;
end;

/// <summary>Zeichenketten (K6): direkt hinter "%" im Formatstring einer Formatroutine nur die Platzhalter
/// (TCompletionStrings), in jedem anderen String-Literal nichts statt der allgemeinen Liste. Nach dem Auslöser "%"
/// außerhalb eines Formatstrings ebenfalls nichts (dort ist "%" der Anfang einer Binärzahl). Fremde Editoren lösen
/// auch nach "'" aus (E2.4): hinter dem schließenden Hochkomma dann nichts statt der allgemeinen Liste.</summary>
function StringCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mRoutines: TArray<TFormatRoutine>;
begin
  Result := TCompletionOutcome.Next;
  if (ARequest.Trigger <> '%') and not TCompletionStrings.InLiteral(ARequest) then
  begin
    if ARequest.QuoteTrigger and (ARequest.Trigger = '''') then
    begin
      AAnswer.Exclusive := Default(TCompletionItems);
      Result := TCompletionOutcome.Answered;
      TRequestDiagnostics.Note('ctx', 'afterStringLiteral');
      TRequestDiagnostics.ResultCount(0);
      TRequestDiagnostics.DefaultReason('noCandidates');
    end;
    Exit;
  end;
  Result := TCompletionOutcome.Answered;
  mRoutines := TCompletionStrings.Routines(AAnswer.Hooks.FormatRoutinesOf(ARequest.Uri));
  if TCompletionStrings.FormatItems(ARequest, mRoutines, AAnswer.Exclusive) then
  begin
    TRequestDiagnostics.Note('ctx', 'formatPlaceholder');
    TRequestDiagnostics.ResultCount(Length(AAnswer.Exclusive.Items));
    Exit;
  end;
  AAnswer.Exclusive := Default(TCompletionItems);
  TRequestDiagnostics.Note('ctx', 'stringLiteral');
  TRequestDiagnostics.ResultCount(0);
  TRequestDiagnostics.DefaultReason('noCandidates');
end;

/// <summary>Nach ";" bzw. Zeilenende (#10): Das Plugin fragt dort noch (früher „Freigabe absichern“, #489); seit
/// dem Rückbau R2 antwortet die Vervollständigung leer statt mit der allgemeinen Liste.</summary>
function StatementEndCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := TCompletionOutcome.Next;
  if (ARequest.Trigger = ';') or (ARequest.Trigger = #10) then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
    Result := TCompletionOutcome.Answered;
  end;
end;

/// <summary>Nach dem Auslöser "(" ohne anonyme Methode (früher „Methode aus Aufruf anlegen“, #472): leer statt
/// der allgemeinen Liste (Rückbau R2).</summary>
function OpenParenCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := TCompletionOutcome.Next;
  if ARequest.Trigger = '(' then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
    Result := TCompletionOutcome.Answered;
  end;
end;

/// <summary>Anonyme Methoden (#468): Erwartet das Argument einen Methodenreferenztyp, nach "(" nur das Gerüst
/// (dort gibt es keine unbekannte Methode anzulegen), mit Strg+Leer ganz oben in der Liste.</summary>
function AnonymousCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItem: TCompletionItem;
begin
  Result := TCompletionOutcome.Next;
  if not TCompletionMethods.AnonymousItem(ARequest, AAnswer.Hooks.SnippetSupport, AAnswer.Hooks.NamingFor,
    mItem) then
  begin
    Exit;
  end;
  if ARequest.Trigger = '(' then
  begin
    Exit(AnswerWith(AAnswer, mItem));
  end;
  AAnswer.Hints := AAnswer.Hints + [mItem];
end;

/// <summary>Lokale Variable aus Zuweisung deklarieren: Mit Strg+Leer am Ende von "Name := Ausdruck;" oder direkt
/// hinter dem unbekannten Namen ganz oben „var Name: Typ anlegen“ (TCompletionDeclareLocal). Für das Plugin
/// (TCompletionRequest.DeclareArguments) ebenso am Argument eines Aufrufs, das genau der noch nicht bekannte Name des
/// Parameters ist, dort auch „const Name = Wert anlegen“ (ArgumentItems).</summary>
function DeclareLocalCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItem: TCompletionItem;
begin
  Result := TCompletionOutcome.Next;
  if TCompletionDeclareLocal.Item(ARequest, mItem) then
  begin
    AAnswer.Hints := AAnswer.Hints + [mItem];
  end
  else
  begin
    AAnswer.Hints := AAnswer.Hints + TCompletionDeclareLocal.ArgumentItems(ARequest);
  end;
end;

/// <summary>Kopf einer Methodenimplementierung ("procedure TFoo.|" im implementation-Teil): nur die Methoden des
/// Typs aus dieser Datei, die zum Schlüsselwort passen, die noch nicht implementierten zuerst. Der exklusive Weg
/// meldet Kontext und Anzahl selbst.</summary>
function MethodHeadCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionMethodHeads.Items(ARequest, AAnswer.Exclusive));
  if Result = TCompletionOutcome.Answered then
  begin
    TRequestDiagnostics.Note('ctx', 'methodHead');
    TRequestDiagnostics.ResultCount(Length(AAnswer.Exclusive.Items));
    if Length(AAnswer.Exclusive.Items) = 0 then
    begin
      TRequestDiagnostics.DefaultReason('noCandidates');
    end;
  end;
end;

/// <summary>Namensvorschläge (#452): an der Namensposition einer Deklaration mit bekanntem Typ nur die Namen.
/// </summary>
/// <summary>In der Klammer einer Record-Konstanten ("const Origin: TPoint = (X: 1; |") nur die noch nicht belegten
/// Felder des Record-Typs, auch keines, wenn alle belegt sind. Steht hinter den Fällen für "(", ";" und Enter als
/// Auslöser: Tippen dieser Zeichen öffnet die Liste weiterhin nicht.</summary>
function RecordConstCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionRecordConsts.Items(ARequest, AAnswer.Exclusive));
  if Result = TCompletionOutcome.Answered then
  begin
    TRequestDiagnostics.Note('ctx', 'recordConst');
    TRequestDiagnostics.ResultCount(Length(AAnswer.Exclusive.Items));
    if Length(AAnswer.Exclusive.Items) = 0 then
    begin
      TRequestDiagnostics.DefaultReason('noCandidates');
    end;
  end;
end;

function NameCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionNames.NameItems(ARequest, AAnswer.Hooks.NamingFor, AAnswer.Exclusive));
end;

/// <summary>Methoden überschreiben (#443) vor der allgemeinen Vervollständigung.</summary>
function OverrideCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionDeclarations.OverrideItems(ARequest, AAnswer.Exclusive));
end;

/// <summary>Property-Zugriffe (#31): nach read bzw. write nur passende Felder und Methoden.</summary>
function PropertyCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionDeclarations.PropertyItems(ARequest, AAnswer.Exclusive));
end;

/// <summary>Ereignis-Zuweisung (#444).</summary>
function EventCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionMethods.EventItems(ARequest, AAnswer.Exclusive));
end;

/// <summary>Interface implementieren (#466): auf leerer Zeile der Klasse nur die fehlenden Methoden mit
/// Kontrollkästchen; bei angefangenem Wort ein Hinweis oben in der normalen Liste.</summary>
function InterfaceCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItems: TArray<TCompletionItem>;
  mBatch: Boolean;
begin
  Result := TCompletionOutcome.Next;
  if not TCompletionDeclarations.InterfaceItems(ARequest, mItems, mBatch) then
  begin
    Exit;
  end;
  if mBatch then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
    AAnswer.Exclusive.Items := mItems;
    Exit(TCompletionOutcome.Answered);
  end;
  AAnswer.Hints := mItems;
end;

/// <summary>Aufzählungen und Mengen (#448): im Mengenkonstruktor nur dessen Werte; sonst die Werte des erwarteten
/// Aufzählungstyps vorab und vor der übrigen Liste, direkt nach ":=" zu einem Boolean ebenso False und True. dpcc
/// fragt bei "[" mit triggerCharacter: ohne Menge nichts.</summary>
function EnumCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItems: TArray<TCompletionItem>;
  mSetMode: Boolean;
  mTarget: string;
begin
  Result := TCompletionOutcome.Next;
  if TCompletionValues.ExpectedValues(ARequest, mItems, mSetMode, mTarget) then
  begin
    AAnswer.Prefetched := mItems;
    AAnswer.Target := mTarget;
  end;
  if mSetMode or (ARequest.Trigger = '[') then
  begin
    AAnswer.Exclusive := Default(TCompletionItems);
    if mSetMode then
    begin
      AAnswer.Exclusive.Items := AAnswer.Prefetched;
    end;
    Result := TCompletionOutcome.Answered;
  end;
end;

/// <summary>Komponenten aus dem Formular (#455) zählen wie gewöhnliche Felder der Klasse (Entscheidung vom
/// 9.12.2026): kein Vorrang, nichts vorab. Hier nur bestimmen, welche es an der Stelle gibt; die allgemeine Liste
/// markiert ihre Felder (Form) und hängt die nur über den Typ passenden hinten an.</summary>
function ComponentCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mItems: TArray<TCompletionItem>;
begin
  Result := TCompletionOutcome.Next;
  if TCompletionForms.ComponentItems(ARequest, AAnswer.Forms, mItems) then
  begin
    AAnswer.Components := mItems;
  end;
end;

/// <summary>Postfix-Vorlagen je Dokument; gestaffelt (#616), wenn der Client einen partialResultToken
/// mitschickt: Teilergebnisse als $/progress mit CompletionItem[], die vorab bestimmten Einträge zuerst, der
/// Rest in der Antwort.</summary>
function PostfixCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := TCompletionOutcome.Next;
  AAnswer.Postfix := AAnswer.Hooks.PostfixOf(ARequest.Uri);
  if AAnswer.Token = '' then
  begin
    Exit;
  end;
  AAnswer.Partial := PartialSender(AAnswer);
  if Length(AAnswer.Prefetched) > 0 then
  begin
    SendProgress(AAnswer, AAnswer.Prefetched);
  end;
end;

/// <summary>Sender mit Typumwandlung (#480): statt der Mitglieder von TObject die des zugewiesenen
/// Komponententyps.</summary>
function SenderCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
begin
  Result := AnsweredIf(TCompletionCases.SenderItems(ARequest, AAnswer.Forms, AAnswer.Exclusive));
end;

/// <summary>Die allgemeine Liste ohne die vorab bestimmten Namen, die Zielvariable einer Zuweisung hinter den
/// übrigen passenden Einträgen (TCompletionAnswer.Target); Komponenten des Formulars als markierte Felder, die nur
/// über den Typ passenden und die nur in der Formulardatei stehenden am Ende (#455); Schlüsselwörter abschaltbar
/// (#31, completion.keywords); hinter FieldByName('Preis'). die As…-Eigenschaft zur Feldart vorn
/// (TCompletionFieldAccessors).</summary>
function ListCase(ARequest: TCompletionRequest; AAnswer: TCompletionAnswer): TCompletionOutcome;
var
  mCollected: TCompletionItems;
begin
  Result := TCompletionOutcome.Next;
  mCollected := TCompletionLists.Collect(ARequest, AAnswer.Postfix, AAnswer.Partial);
  AAnswer.Body := WithTargetLast(WithFormMarks(WithoutNames(mCollected.Items, AAnswer.Prefetched),
    AAnswer.Components), AAnswer.Target);
  AAnswer.Body := AAnswer.Body + MissingComponents(AAnswer.Components, AAnswer.Body);
  if not ARequest.Settings.Keywords then
  begin
    AAnswer.Body := WithoutKeywords(AAnswer.Body);
  end;
  // Hinter FieldByName('Preis'). die As…-Eigenschaft zur Feldart vorn bzw. hinter den passenden Einträgen.
  AAnswer.Body := TCompletionFieldAccessors.Order(ARequest, AAnswer.Body);
  AAnswer.Incomplete := mCollected.Incomplete;
end;

/// <summary>Hängt ACase an ACases an.</summary>
procedure AddCase(var ACases: TArray<TCompletionCase>; const ACase: TCompletionCase);
begin
  SetLength(ACases, Length(ACases) + 1);
  ACases[High(ACases)] := ACase;
end;

{ TCompletionCases }

class function TCompletionCases.TextCases: TArray<TCompletionCase>;
begin
  Result := nil;
  AddCase(Result, DirectiveCase);
  AddCase(Result, DataNameCase);
end;

class function TCompletionCases.TreeCases: TArray<TCompletionCase>;
begin
  Result := nil;
  AddCase(Result, XmlDocCase);
  AddCase(Result, DocParamsCase);
  AddCase(Result, StringCase);
  AddCase(Result, StatementEndCase);
  AddCase(Result, AnonymousCase);
  AddCase(Result, DeclareLocalCase);
  AddCase(Result, OpenParenCase);
  AddCase(Result, MethodHeadCase);
  AddCase(Result, RecordConstCase);
  AddCase(Result, NameCase);
  AddCase(Result, OverrideCase);
  AddCase(Result, PropertyCase);
  AddCase(Result, EventCase);
  AddCase(Result, InterfaceCase);
  AddCase(Result, EnumCase);
  AddCase(Result, ComponentCase);
  AddCase(Result, PostfixCase);
  AddCase(Result, SenderCase);
  AddCase(Result, ListCase);
end;

class function TCompletionCases.Run(const ACases: TArray<TCompletionCase>; ARequest: TCompletionRequest;
  AAnswer: TCompletionAnswer): Boolean;
var
  mStep: TCompletionCase;
begin
  for mStep in ACases do
  begin
    if mStep(ARequest, AAnswer) = TCompletionOutcome.Answered then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

class function TCompletionCases.SenderItems(ARequest: TCompletionRequest; const AForms: TCompletionFormFunc;
  out AItems: TCompletionItems): Boolean;
var
  mSite: TSenderSite;
  mRequest: TCompletionRequest;
  mPostfix: TPostfixOptions;
begin
  AItems := Default(TCompletionItems);
  Result := TCompletionForms.SenderSite(ARequest, AForms, mSite);
  if not Result then
  begin
    Exit;
  end;
  // Mitglieder wie bei "Sender: <Typ>": den umgeschriebenen Text neu zerlegen; die Position bleibt gleich.
  mRequest := TCompletionRequest.Create(mSite.PatchedText, ARequest.FileName, ARequest.Position);
  try
    mRequest.Tree := TSyntaxTreeCache.Parse(mSite.PatchedText);
    try
      mRequest.Resolver := ARequest.Resolver;
      mRequest.Index := ARequest.Index;
      mRequest.Matching := ARequest.Matching;
      mPostfix := TPostfixOptions.Default;
      mPostfix.Enabled := False;
      AItems := TCompletionLists.Collect(mRequest, mPostfix, nil);
    finally
      mRequest.Tree.Free;
    end;
  finally
    mRequest.Free;
  end;
  TCompletionForms.ApplySender(mSite, ARequest.Position, AItems);
end;

end.
