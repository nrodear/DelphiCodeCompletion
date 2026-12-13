unit dpcc.Common.Lsp.CallArguments;

// Argumente vorbelegen (K2, Schritt 2): Anfrage dpcc/callArguments. Übernimmt der Nutzer eine Routine aus der
// Liste, fragt der Client mit textDocument, position (Stelle des Aufrufs) und data des gewählten Eintrags (so, wie
// completionItem/resolve es bekommt) nach dem Platzhaltertext für das Innere der Klammer. Antwort:
//   { "snippet": "${1:Liste}, ${2:AIndex}" }
// ohne $0 und ohne Klammern. Gibt es nichts vorzubelegen, ist snippet leer und reason nennt den Grund: symbol
// (Eintrag ohne Fundort oder Datei nicht lesbar), overloads (mehr als eine Überladung), header (Kopf nicht lesbar),
// parameters (keine Parameter ohne Vorgabewert). Ohne geöffnetes Dokument null.
//
// Den Kopf liest die Anfrage wie completionItem/resolve: data.file, line und character über
// TCompletionDetails.Declaration, gebundene Typparameter aus data.bindings. Vorbelegt wird nur bei genau einer
// Überladung: data.overloads leer und keine Direktive overload (dann kann es Überladungen in Vorfahren oder anderen
// Units geben). Parameter mit Vorgabewert fallen weg, ohne passenden Bezeichner steht der Parametername
// (TArgumentOptions.Default).
//
// Kandidaten sind die Werte des eigenen Bereichs an der Stelle (TResolverCandidates.OwnScopeCandidates): lokale
// Variablen und Konstanten, Parameter der umgebenden Routinen, Mitglieder der eigenen Klasse samt geerbter,
// Mitglieder von with-Objekten und Deklarationen der eigenen Unit; nur Variablen, Felder, Konstanten und Properties
// mit Typname, keine Routinen, Typen und Units. Zuweisbar (var, out) sind Variablen, Felder und Parameter ohne const
// bzw. constref; Konstanten, Inline-Konstanten, Properties und Self nicht. Der Typvergleich ist der der Liste für
// die Gruppe „passt zum erwarteten Typ“ (#417): TypeFits, bei Klassen die Abstammung über TypeDescendsFrom wie in
// TCompletionCollector.MemberFits.
//
// Ohne Namensbezug wählt Choose nur sichere Kandidaten: Lokale Namen, Parameter der umgebenden Routinen und
// Deklarationen der aktuellen Datei (eigene Felder und Mitglieder, auch geerbte aus derselben Datei, und die der
// eigenen Unit) gelten bei exakt gleichem Typ wie bisher. Ein Kandidat, dessen Typ nur laut TypeFits bzw.
// Abstammung passt (Integer für Word), und jedes Mitglied, dessen Deklaration in einer anderen Datei steht als der
// aktuellen (geerbte Mitglieder etwa aus der VCL, Mitglieder von with-Objekten fremder Typen;
// TArgumentCandidate.NameOnly), kommt nur in Frage, wenn sein Name zum Parameter passt (AYear, FYear, mYear oder
// Year für Year). Sonst bleibt der Parametername: In einem Formular ergibt EncodeDate also
// "${1:Year}, ${2:Month}, ${3:Day}" statt FClientWidth, FClientHeight und Left.
//
// Nicht bekannte Parameternamen als lokale Variablen: Nur wenn params "declare": true tragen (das IDE-Plugin,
// Schalter DeclareLocal), nennt die Antwort zusätzlich
//   "declarable": [1, 2, 3]
// die Nummern der Platzhalter, in denen der Rückfall Parametername steht und für die die Liste an dieser Stelle den
// Eintrag „var Name: Typ anlegen“ böte (TCompletionDeclareLocal.PlanName: Name bezeichnet noch nichts, Typ trägt
// eine Deklaration und gilt an der Stelle, Routine mit Einfügestelle, Index geladen, kein unbekannter Vorfahr).
// Angelegt wird hier nichts: Das Plugin öffnet an einem solchen Platzhalter die Liste, die Deklaration entsteht erst
// mit dem Übernehmen des Eintrags. Ohne "declare": true bleibt die Antwort, wie sie war.

interface

uses
  System.JSON,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Editing.CallArguments,
  dpcc.Common.Lsp.Completion;

type
  TLspCallArguments = class
  public const
    cMethod = 'dpcc/callArguments';
    /// <summary>Parameter, mit dem der Client die Platzhalter mit anlegbarem Namen erbittet (nur das Plugin).
    /// </summary>
    cDeclareParam = 'declare';
    /// <summary>Gründe für einen leeren Platzhaltertext (Feld reason).</summary>
    cReasonSymbol = 'symbol';
    cReasonOverloads = 'overloads';
    cReasonHeader = 'header';
    cReasonParameters = 'parameters';
  private
    FStore: IDocumentStore;
    FIndex: ISymbolIndex;
    FEnsureUnit: TEnsureUnitFunc;
    FCompletion: TLspCompletion;
    function Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken): TJSONValue;
    /// <summary>Text von AFileName: geöffnet aus dem Dokumentspeicher, sonst über Hooks.ReadText der
    /// Vervollständigung.</summary>
    function ReadSource(const AFileName: string; out AText: string): Boolean;
    /// <summary>Nummern (ab 1) der Platzhalter ohne Kandidaten (AChosen aus ChooseCandidates), deren Name sich an
    /// AOffset als lokale Variable anlegen ließe; leer ohne.</summary>
    function Declarable(AResolver: TNameResolver; ATree: TSyntaxTree; const ADocument: ITextDocument;
      const AFileName: string; AOffset: Integer; const AParameters: TCallParameters;
      const AChosen: TArray<Integer>): TArray<Integer>;
  public
    /// <summary>ACompletion gehört dem Aufrufer und muss länger leben; von ihr kommen ReadText und die
    /// Namensräume.</summary>
    constructor Create(const AStore: IDocumentStore; const AIndex: ISymbolIndex; const AEnsureUnit: TEnsureUnitFunc;
      ACompletion: TLspCompletion);
    procedure Attach(ADispatcher: TJsonRpcDispatcher);
    /// <summary>Platzhaltertext für den Eintrag mit AData an APosition in ADocument; '' ohne, AReason nennt dann
    /// den Grund (cReason…).</summary>
    function Snippet(const ADocument: ITextDocument; const APosition: TTextPosition; AData: TJSONObject;
      const ACancellation: IJsonRpcCancellationToken; out AReason: string): string; overload;
    /// <summary>Wie oben; mit ADeclare dazu die Nummern der Platzhalter mit anlegbarem Namen, sonst bleibt
    /// ADeclarable leer.</summary>
    function Snippet(const ADocument: ITextDocument; const APosition: TTextPosition; AData: TJSONObject;
      const ACancellation: IJsonRpcCancellationToken; ADeclare: Boolean; out AReason: string;
      out ADeclarable: TArray<Integer>): string; overload;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.Positions,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Details,
  dpcc.Common.Lsp.Completion.DeclareLocal,
  dpcc.Common.Lsp.Internals.Cancellation,
  dpcc.Common.Localization.Texts;

{$SCOPEDENUMS ON}

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TCallArgumentsText = (MissingFields);

const
  cTexts: array[TCallArgumentsText] of TDpccText = (
    (De: 'Felder "textDocument.uri", "position" und "data" fehlen in ';
     En: 'Fields "textDocument.uri", "position" and "data" missing in '));

{$SCOPEDENUMS OFF}

const
  /// <summary>Symbolarten mit einem Wert und einem Typ.</summary>
  cValueKinds = [TIndexSymbolKind.Constant, TIndexSymbolKind.Variable, TIndexSymbolKind.Field,
    TIndexSymbolKind.Property_];

/// <summary>Fundort der Deklaration aus data (file, line, character); False ohne.</summary>
function SymbolOf(AData: TJSONObject; out AFileName: string; out APosition: TTextPosition): Boolean;
begin
  APosition := TTextPosition.Create(0, 0);
  Result := (AData <> nil) and AData.TryGetValue<string>('file', AFileName) and
    AData.TryGetValue<Integer>('line', APosition.Line) and AData.TryGetValue<Integer>('character', APosition.Character);
end;

/// <summary>Weitere Überladungen in data.overloads (#425)?</summary>
function HasOverloads(AData: TJSONObject): Boolean;
begin
  Result := (AData.GetValue('overloads') is TJSONArray) and (TJSONArray(AData.GetValue('overloads')).Count > 0);
end;

/// <summary>Gebundene Typparameter (#450) aus data.bindings, wie bei completionItem/resolve.</summary>
function BindingsOf(AData: TJSONObject): TArray<string>;
var
  mBinding: TJSONValue;
begin
  Result := nil;
  if AData.GetValue('bindings') is TJSONArray then
  begin
    for mBinding in TJSONArray(AData.GetValue('bindings')) do
    begin
      Result := Result + [mBinding.Value];
    end;
  end;
end;

/// <summary>Knoten der Art AKind, der an AOffset beginnt; nil ohne.</summary>
function NodeStartingAt(ATree: TSyntaxTree; AOffset: Integer; AKind: TSyntaxKind): TSyntaxNode;
begin
  Result := ATree.Root.Search(
    function(ANode: TSyntaxNode): TSyntaxSearchStep
    begin
      if (ANode.Kind = AKind) and (ANode.StartOffset = AOffset) then
      begin
        Result := TSyntaxSearchStep.Found;
      end
      else if (ANode.StartOffset <= AOffset) and (AOffset <= ANode.EndOffset) then
      begin
        Result := TSyntaxSearchStep.Descend;
      end
      else
      begin
        Result := TSyntaxSearchStep.Skip;
      end;
    end);
end;

/// <summary>Herkunft von ASymbol wie die Bereichsstufen der Liste (ScopeOf im CompletionCollector, #488):
/// with-Mitglieder und die eigene Unit zählen als sonstige.</summary>
function ArgumentScopeOf(const ASymbol: TResolvedSymbol): TArgumentScope;
begin
  if ASymbol.WithOrigin <> '' then
  begin
    Result := TArgumentScope.Other;
  end
  else if ASymbol.Kind = TResolvedKind.Local then
  begin
    if ASymbol.IsParameter then
    begin
      Result := TArgumentScope.Parameter;
    end
    else
    begin
      Result := TArgumentScope.Local;
    end;
  end
  else if ASymbol.Container <> '' then
  begin
    Result := TArgumentScope.Field;
  end
  else
  begin
    Result := TArgumentScope.Other;
  end;
end;

/// <summary>Darf ASymbol als var- oder out-Argument stehen? Lokale Namen über ihren Knoten in ATree (Parameter mit
/// const bzw. constref und Inline-Konstanten nicht); im Zweifel nicht.</summary>
function IsAssignable(ATree: TSyntaxTree; const ADocument: ITextDocument; const ASymbol: TResolvedSymbol): Boolean;
var
  mOffset: Integer;
  mNode: TSyntaxNode;
begin
  if not (ASymbol.SymbolKind in [TIndexSymbolKind.Variable, TIndexSymbolKind.Field]) then
  begin
    // Konstanten und Properties.
    Exit(False);
  end;
  if ASymbol.Kind <> TResolvedKind.Local then
  begin
    Exit(True);
  end;
  if SameText(ASymbol.Name, 'Self') then
  begin
    Exit(False);
  end;
  mOffset := ADocument.OffsetAt(ASymbol.Range.StartPos);
  if ASymbol.IsParameter then
  begin
    mNode := NodeStartingAt(ATree, mOffset, TSyntaxKind.Parameter);
    Result := (mNode <> nil) and
      not (mNode.Modifier in [TParameterModifier.ConstParam, TParameterModifier.ConstRefParam]);
  end
  else
  begin
    Result := NodeStartingAt(ATree, mOffset, TSyntaxKind.InlineConst) = nil;
  end;
end;

/// <summary>Deklaration von ASymbol in einer anderen Datei als AFileName (geerbtes Mitglied aus einer anderen
/// Unit, Mitglied eines with-Objekts fremden Typs)? Lokale Namen und Symbole ohne Datei nie.</summary>
function IsForeign(const ASymbol: TResolvedSymbol; const AFileName: string): Boolean;
begin
  Result := (ASymbol.Kind <> TResolvedKind.Local) and (ASymbol.FileName <> '') and
    not SameText(ASymbol.FileName, AFileName);
end;

/// <summary>Werte des eigenen Bereichs an AOffset als Kandidaten, in der Reihenfolge des Resolvers; die aus anderen
/// Dateien nur bei passendem Namen (NameOnly).</summary>
function ScopeCandidates(AResolver: TNameResolver; ATree: TSyntaxTree; const ADocument: ITextDocument;
  const AFileName: string; AOffset: Integer): TArray<TArgumentCandidate>;
var
  mSymbol: TResolvedSymbol;
  mTypeName: string;
begin
  Result := nil;
  for mSymbol in AResolver.Candidates.OwnScopeCandidates(ATree, AFileName, AOffset) do
  begin
    if mSymbol.IsType or not (mSymbol.SymbolKind in cValueKinds) or (mSymbol.TypeName = '') then
    begin
      Continue;
    end;
    // TypeName trägt die Typargumente nicht: TList und Integer werden zu TList<Integer>.
    mTypeName := mSymbol.TypeName;
    if Pos('<', mTypeName) = 0 then
    begin
      mTypeName := TResolverText.FullType(mTypeName, mSymbol.TypeArgs);
    end;
    Result := Result + [TArgumentCandidate.Create(mSymbol.Name, mTypeName, ArgumentScopeOf(mSymbol),
      IsAssignable(ATree, ADocument, mSymbol), IsForeign(mSymbol, AFileName))];
  end;
end;

{ TLspCallArguments }

constructor TLspCallArguments.Create(const AStore: IDocumentStore; const AIndex: ISymbolIndex;
  const AEnsureUnit: TEnsureUnitFunc; ACompletion: TLspCompletion);
begin
  inherited Create;
  FStore := AStore;
  FIndex := AIndex;
  FEnsureUnit := AEnsureUnit;
  FCompletion := ACompletion;
end;

procedure TLspCallArguments.Attach(ADispatcher: TJsonRpcDispatcher);
begin
  ADispatcher.RegisterConcurrentRequest(cMethod, Handle);
end;

function TLspCallArguments.ReadSource(const AFileName: string; out AText: string): Boolean;
var
  mDocument: ITextDocument;
begin
  if (FStore <> nil) and FStore.TryGet(TDocumentUris.FromPath(AFileName), mDocument) then
  begin
    AText := mDocument.Text;
    Exit(True);
  end;
  Result := Assigned(FCompletion.Hooks.ReadText) and FCompletion.Hooks.ReadText(AFileName, AText);
end;

function TLspCallArguments.Declarable(AResolver: TNameResolver; ATree: TSyntaxTree;
  const ADocument: ITextDocument; const AFileName: string; AOffset: Integer; const AParameters: TCallParameters;
  const AChosen: TArray<Integer>): TArray<Integer>;
var
  mInput: TDeclareLocalInput;
  mIndex: Integer;
  mEdit: TTextEdit;
begin
  Result := nil;
  mInput := Default(TDeclareLocalInput);
  mInput.Resolver := AResolver;
  mInput.Tree := ATree;
  mInput.Text := ADocument.Text;
  mInput.FileName := AFileName;
  mInput.IndexLoading := Assigned(FCompletion.Hooks.IndexingFor) and FCompletion.Hooks.IndexingFor();
  for mIndex := 0 to High(AChosen) do
  begin
    // Nur der Rückfall Parametername.
    if (AChosen[mIndex] = TCallArguments.cNoCandidate) and TCompletionDeclareLocal.PlanName(mInput,
      AParameters[mIndex].Name, AParameters[mIndex].TypeName, AOffset, mEdit) then
    begin
      Result := Result + [mIndex + 1];
    end;
  end;
end;

function TLspCallArguments.Snippet(const ADocument: ITextDocument; const APosition: TTextPosition;
  AData: TJSONObject; const ACancellation: IJsonRpcCancellationToken; out AReason: string): string;
var
  mDeclarable: TArray<Integer>;
begin
  Result := Snippet(ADocument, APosition, AData, ACancellation, False, AReason, mDeclarable);
end;

function TLspCallArguments.Snippet(const ADocument: ITextDocument; const APosition: TTextPosition;
  AData: TJSONObject; const ACancellation: IJsonRpcCancellationToken; ADeclare: Boolean; out AReason: string;
  out ADeclarable: TArray<Integer>): string;
var
  mFileName, mSourceFile, mText, mHeader: string;
  mSymbolPosition: TTextPosition;
  mBindings: TArray<string>;
  mParameters: TCallParameters;
  mOptions: TArgumentOptions;
  mCancellation: IPascalCancellation;
  mShared: ISharedSyntaxTree;
  mTree: TSyntaxTree;
  mResolver: TNameResolver;
  mOffset: Integer;
  mCandidates: TArray<TArgumentCandidate>;
  mChosen: TArray<Integer>;
  mFits: TDictionary<string, Boolean>;
  mMatch: TArgumentTypeMatch;
begin
  Result := '';
  AReason := '';
  ADeclarable := nil;
  if not SymbolOf(AData, mSourceFile, mSymbolPosition) or not ReadSource(mSourceFile, mText) then
  begin
    AReason := cReasonSymbol;
    Exit;
  end;
  mHeader := TCompletionDetails.Declaration(FIndex, mSourceFile, mText, mSymbolPosition);
  if HasOverloads(AData) or (IndexText('overload', TCompletionDetails.Directives(mHeader)) >= 0) then
  begin
    AReason := cReasonOverloads;
    Exit;
  end;
  // Gebundene Typparameter (#450): "procedure Add(const Value: T)" wird zu "... Value: TKunde)".
  mBindings := BindingsOf(AData);
  if Length(mBindings) > 0 then
  begin
    mHeader := TInterfaceStubs.SubstituteWords(mHeader, mBindings);
  end;
  if not TCallArguments.TryParse(mHeader, mParameters) then
  begin
    AReason := cReasonHeader;
    Exit;
  end;
  mOptions := TArgumentOptions.Default;
  if Length(TCallArguments.ChooseCandidates(mParameters, nil, mOptions)) = 0 then
  begin
    AReason := cReasonParameters;
    Exit;
  end;
  mFileName := TDocumentUris.ToPath(ADocument.Uri);
  mOffset := ADocument.OffsetAt(APosition);
  mCancellation := TRequestCancellation.Create(ACancellation);
  mShared := TSyntaxTreeCache.Get(ADocument, mCancellation);
  mTree := mShared.Tree;
  ACancellation.ThrowIfCancellationRequested;
  mFits := TDictionary<string, Boolean>.Create;
  mResolver := TNameResolver.Create(FIndex, FEnsureUnit);
  try
    mResolver.Namespaces := FCompletion.Hooks.Namespaces;
    mResolver.PinTree(mTree, mFileName);
    try
      mCandidates := ScopeCandidates(mResolver, mTree, ADocument, mFileName, mOffset);
      // Wie MemberFits: gleiche Familie eingebauter Typen, sonst bei Klassen die Abstammung, je Typpaar einmal.
      mMatch :=
        function(const AParamType, ACandidateType: string): Boolean
        var
          mCheckDescent: Boolean;
          mKey: string;
        begin
          Result := TypeFits(ACandidateType, AParamType, mCheckDescent);
          if Result or not mCheckDescent then
          begin
            Exit;
          end;
          mKey := LowerCase(AParamType + '|' + ACandidateType);
          if not mFits.TryGetValue(mKey, Result) then
          begin
            Result := mResolver.Queries.TypeDescendsFrom(mTree, mFileName, mOffset, ACandidateType, AParamType);
            mFits.Add(mKey, Result);
          end;
        end;
      mChosen := TCallArguments.ChooseCandidates(mParameters, mCandidates, mOptions, mMatch);
      Result := TCallArguments.Snippet(TCallArguments.TextsOf(mParameters, mCandidates, mChosen, mOptions));
      if ADeclare and (Result <> '') then
      begin
        ADeclarable := Declarable(mResolver, mTree, ADocument, mFileName, mOffset, mParameters, mChosen);
      end;
    finally
      mResolver.UnpinTree;
    end;
  finally
    mResolver.Free;
    mFits.Free;
  end;
end;

function TLspCallArguments.Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken):
  TJSONValue;
var
  mUri, mSnippet, mReason: string;
  mPosition: TJSONValue;
  mData: TJSONObject;
  mDocument: ITextDocument;
  mResult: TJSONObject;
  mDeclare: Boolean;
  mDeclarable: TArray<Integer>;
  mNumber: Integer;
  mNumbers: TJSONArray;
begin
  if not ((AParams is TJSONObject) and TJSONObject(AParams).TryGetValue<string>('textDocument.uri', mUri) and
    TJSONObject(AParams).TryGetValue<TJSONValue>('position', mPosition) and
    (TJSONObject(AParams).GetValue('data') is TJSONObject)) then
  begin
    raise EJsonRpcError.Create(TJsonRpcErrorCode.cInvalidParams,
      cTexts[TCallArgumentsText.MissingFields].Text + cMethod);
  end;
  if not FStore.TryGet(mUri, mDocument) then
  begin
    Exit(TJSONNull.Create);
  end;
  mData := TJSONObject(TJSONObject(AParams).GetValue('data'));
  mDeclare := (TJSONObject(AParams).GetValue(cDeclareParam) is TJSONBool) and
    TJSONBool(TJSONObject(AParams).GetValue(cDeclareParam)).AsBoolean;
  mSnippet := Snippet(mDocument, TLspPositions.ReadPosition(mPosition), mData, ACancellation, mDeclare, mReason,
    mDeclarable);
  mResult := TJSONObject.Create;
  mResult.AddPair('snippet', mSnippet);
  if mReason <> '' then
  begin
    mResult.AddPair('reason', mReason);
  end;
  if Length(mDeclarable) > 0 then
  begin
    mNumbers := TJSONArray.Create;
    mResult.AddPair('declarable', mNumbers);
    for mNumber in mDeclarable do
    begin
      mNumbers.Add(mNumber);
    end;
  end;
  Result := mResult;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.CallArguments', cTexts);

end.
