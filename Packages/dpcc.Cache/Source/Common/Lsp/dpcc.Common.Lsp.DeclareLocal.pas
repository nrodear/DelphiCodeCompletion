unit dpcc.Common.Lsp.DeclareLocal;

// Lokale Variable aus Zuweisung deklarieren, Anfrage dpcc/declareLocal für den Befehl „Anweisung vervollständigen“
// (Alt+Enter): Steht die Schreibmarke in einer Zeile "Name := Ausdruck;" einer Routine und ist Name noch unbekannt,
// antwortet der Server mit der Deklaration für den var-Abschnitt:
//   { "name": "Wert", "type": "Integer", "edits": [ { "range": …, "newText": … } ] }
// Die edits stehen aufsteigend nach Position und enden alle vor der Zeile der Schreibmarke (ein uses-Eintrag und
// die Zeile im var-Abschnitt). Ohne geöffnetes Dokument oder ohne sichere Deklaration null. Die Regeln stehen in
// dpcc.Common.Lsp.Completion.DeclareLocal; completion.autoUses und completion.exclude gelten wie in der Liste.

interface

uses
  System.JSON,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Completion.DeclareLocal;

type
  TLspDeclareLocal = class
  public const
    cMethod = 'dpcc/declareLocal';
  private
    FStore: IDocumentStore;
    FIndex: ISymbolIndex;
    FEnsureUnit: TEnsureUnitFunc;
    FCompletion: TLspCompletion;
    function Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken): TJSONValue;
  public
    /// <summary>ACompletion gehört dem Aufrufer und muss länger leben; von ihr kommen Einstellungen, Namensräume und
    /// der Ladezustand des Index.</summary>
    constructor Create(const AStore: IDocumentStore; const AIndex: ISymbolIndex; const AEnsureUnit: TEnsureUnitFunc;
      ACompletion: TLspCompletion);
    procedure Attach(ADispatcher: TJsonRpcDispatcher);
    /// <summary>Plan für die Zeile APosition.Line von ADocument; False ohne sichere Deklaration.</summary>
    function Plan(const ADocument: ITextDocument; const APosition: TTextPosition;
      const ACancellation: IJsonRpcCancellationToken; out APlan: TDeclareLocalPlan): Boolean;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Editing.DeclareLocal,
  dpcc.Common.Lsp.Positions,
  dpcc.Common.Lsp.Internals.Cancellation,
  dpcc.Common.Localization.Texts;

{$SCOPEDENUMS ON}

type
  TDeclareLocalRequestText = (MissingFields);

const
  cTexts: array[TDeclareLocalRequestText] of TDpccText = (
    (De: 'Felder "textDocument.uri" und "position" fehlen in ';
     En: 'Fields "textDocument.uri" and "position" missing in '));

{ TLspDeclareLocal }

constructor TLspDeclareLocal.Create(const AStore: IDocumentStore; const AIndex: ISymbolIndex;
  const AEnsureUnit: TEnsureUnitFunc; ACompletion: TLspCompletion);
begin
  inherited Create;
  FStore := AStore;
  FIndex := AIndex;
  FEnsureUnit := AEnsureUnit;
  FCompletion := ACompletion;
end;

procedure TLspDeclareLocal.Attach(ADispatcher: TJsonRpcDispatcher);
begin
  ADispatcher.RegisterConcurrentRequest(cMethod, Handle);
end;

function TLspDeclareLocal.Plan(const ADocument: ITextDocument; const APosition: TTextPosition;
  const ACancellation: IJsonRpcCancellationToken; out APlan: TDeclareLocalPlan): Boolean;
var
  mInput: TDeclareLocalInput;
  mShared: ISharedSyntaxTree;
  mCancellation: IPascalCancellation;
  mResolver: TNameResolver;
begin
  APlan := Default(TDeclareLocalPlan);
  mInput := Default(TDeclareLocalInput);
  mInput.Text := ADocument.Text;
  mInput.FileName := TDocumentUris.ToPath(ADocument.Uri);
  mInput.Position := APosition;
  mInput.Mode := TDeclareLocalMode.Line;
  mInput.Settings := FCompletion.Hooks.SettingsOf(ADocument.Uri);
  mInput.IndexLoading := Assigned(FCompletion.Hooks.IndexingFor) and FCompletion.Hooks.IndexingFor();
  // In einer Variablen halten: direkt als const-Parameter übergeben, würde das Objekt nie gezählt und nie frei.
  mCancellation := TRequestCancellation.Create(ACancellation);
  mShared := TSyntaxTreeCache.Get(ADocument, mCancellation);
  mInput.Tree := mShared.Tree;
  ACancellation.ThrowIfCancellationRequested;
  mResolver := TNameResolver.Create(FIndex, FEnsureUnit);
  try
    mResolver.Namespaces := FCompletion.Hooks.Namespaces;
    mResolver.PinTree(mInput.Tree, mInput.FileName);
    try
      mInput.Resolver := mResolver;
      Result := TCompletionDeclareLocal.Plan(mInput, APlan);
    finally
      mResolver.UnpinTree;
    end;
  finally
    mResolver.Free;
  end;
end;

function TLspDeclareLocal.Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken):
  TJSONValue;
var
  mUri: string;
  mPosition: TJSONValue;
  mDocument: ITextDocument;
  mPlan: TDeclareLocalPlan;
  mResult, mEditJson: TJSONObject;
  mEdits: TJSONArray;
  mEdit: TTextEdit;
begin
  if not ((AParams is TJSONObject) and TJSONObject(AParams).TryGetValue<string>('textDocument.uri', mUri) and
    TJSONObject(AParams).TryGetValue<TJSONValue>('position', mPosition)) then
  begin
    raise EJsonRpcError.Create(TJsonRpcErrorCode.cInvalidParams,
      cTexts[TDeclareLocalRequestText.MissingFields].Text + cMethod);
  end;
  if not FStore.TryGet(mUri, mDocument) or
    not Plan(mDocument, TLspPositions.ReadPosition(mPosition), ACancellation, mPlan) then
  begin
    Exit(TJSONNull.Create);
  end;
  mResult := TJSONObject.Create;
  mResult.AddPair('name', mPlan.Site.Name);
  mResult.AddPair('type', mPlan.TypeText);
  mEdits := TJSONArray.Create;
  mResult.AddPair('edits', mEdits);
  for mEdit in mPlan.Edits do
  begin
    mEditJson := TJSONObject.Create;
    mEditJson.AddPair('range', TLspPositions.RangeToJson(mEdit.Range));
    mEditJson.AddPair('newText', mEdit.NewText);
    mEdits.AddElement(mEditJson);
  end;
  Result := mResult;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.DeclareLocal', cTexts);

end.
