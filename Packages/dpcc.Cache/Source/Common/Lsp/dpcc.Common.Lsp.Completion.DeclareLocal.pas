unit dpcc.Common.Lsp.Completion.DeclareLocal;

// Lokale Variable aus Zuweisung deklarieren: Zu "Name := Ausdruck;" in einer Routine, deren Name noch unbekannt ist,
// die Deklaration "Name: Typ;" im var-Abschnitt der Routine planen. Die Stelle und die Einfügestelle bestimmt
// dpcc.Common.Editing.DeclareLocal; hier kommen Namensauflösung, Typ der rechten Seite und uses dazu.
//
// Der Typ der rechten Seite:
//   - Literale: Integer, Double, string, Char, Boolean (nil und [] nicht).
//   - TFoo.Create (auch Unit.TFoo.Create, TList<TKunde>.Create): der Typ vor dem Konstruktor, so wie er im Quelltext
//     steht.
//   - Sonst der Typ, den die Namensauflösung für den Ausdruck liefert: Funktionsergebnis, Property, Feld, Variable
//     (FieldByName('X').AsString → string). Generische Typen nur, wenn alle Teile hier sichtbar sind.
//   - Kein Ergebnis bei unbekanntem Typ, bei einem Typ- oder Unitnamen als Wert, bei Prozeduren und bei Typtexten,
//     die keine Typnamen sind (array of …, set of …).
//
// Kein Angebot, solange der Index lädt, wenn der Name schon etwas bezeichnet (Variable, Parameter, Feld, Property,
// Routine, Typ, Unit) oder wenn die Klasse der Routine einen unbekannten Vorfahren hat (der Name kann geerbt sein).
// Liegt der Typ in einer Unit, die an der Stelle nicht eingebunden ist, gibt es den Eintrag nur mit uses-Eintrag
// derselben Art wie „+ Unit“ der Liste: bei eingeschaltetem completion.autoUses und nicht ausgeschlossener Unit.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Editing.DeclareLocal,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Eingaben für TCompletionDeclareLocal.Plan.</summary>
  TDeclareLocalInput = record
    Resolver: TNameResolver;
    Tree: TSyntaxTree;
    Text: string;
    FileName: string;
    Position: TTextPosition;
    Mode: TDeclareLocalMode;
    /// <summary>AutoUses und Exclude entscheiden über einen nötigen uses-Eintrag.</summary>
    Settings: TCompletionSettings;
    IndexLoading: Boolean;
  end;

  /// <summary>Geplante Deklaration: Stelle, Typtext, nötige Unit und die Änderungen aufsteigend nach Position.
  /// </summary>
  TDeclareLocalPlan = record
    Site: TDeclareLocalSite;
    TypeText: string;
    /// <summary>Unit, die der uses-Eintrag einbindet; '' ohne.</summary>
    UsesUnit: string;
    Edits: TArray<TTextEdit>;
  end;

  TCompletionDeclareLocal = class
  public const
    /// <summary>data.action des Listeneintrags.</summary>
    cAction = 'declareLocal';
  public
    /// <summary>Plant die Deklaration für die Zuweisung an AInput.Position; False, wenn die Stelle, der Name, der
    /// Typ oder die Einfügestelle nicht sicher passen.</summary>
    class function Plan(const AInput: TDeclareLocalInput; out APlan: TDeclareLocalPlan): Boolean; static;
    /// <summary>Typtext der rechten Seite von ASite; AUnitName ist die Unit des Typs, wenn er nur über die
    /// Namensauflösung bekannt ist ('' bei eingebauten Typen und Typtexten aus dem Quelltext).</summary>
    class function ValueType(const AInput: TDeclareLocalInput; const ASite: TDeclareLocalSite;
      out ATypeText, AUnitName: string): Boolean; static;
    /// <summary>Angehefteter Listeneintrag „var Name: Typ anlegen“ (nur mit Strg+Leer, ohne Auslösezeichen): Die
    /// Zeile bleibt, wie sie ist; die Deklaration kommt als Zusatzänderung.</summary>
    class function Item(ARequest: TCompletionRequest; out AItem: TCompletionItem): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Text.Lines,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver.Symbols,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Localization.Texts;

type
  TDeclareLocalText = (Title, WithUnit);

const
  cTexts: array[TDeclareLocalText] of TDpccText = (
    (De: 'var %s: %s anlegen'; En: 'Create var %s: %s'),
    (De: '%s + uses %s'; En: '%s + uses %s'));
  /// <summary>Literaltypen, die eine Deklaration übernimmt.</summary>
  cLiteralTypes: array[0..4] of string = ('Integer', 'Double', 'string', 'Char', 'Boolean');

/// <summary>Quelltext von ANode ohne Leerraum.</summary>
function CompactText(const AText: string; ANode: TSyntaxNode): string;
var
  mIndex: Integer;
  mPart: string;
begin
  mPart := Copy(AText, ANode.StartOffset + 1, ANode.EndOffset - ANode.StartOffset);
  Result := '';
  for mIndex := 1 to Length(mPart) do
  begin
    if not CharInSet(mPart[mIndex], [' ', #9, #10, #13]) then
    begin
      Result := Result + mPart[mIndex];
    end;
  end;
end;

/// <summary>Ist AUnitName an AOffset eingebunden (eigene Unit und System zählen mit)?</summary>
function UnitVisible(const AInput: TDeclareLocalInput; const AUnitName: string; AOffset: Integer): Boolean;
begin
  Result := (AUnitName = '') or SameText(AUnitName, 'System') or
    SameText(AUnitName, TUsesClauses.OwnName(AInput.Tree.Tokens)) or
    TUsesClauses.IsUsed(TUsesClauses.UsedUnitsAt(AInput.Tree.Tokens, AOffset), AUnitName,
      AInput.Resolver.Namespaces);
end;

/// <summary>Ist der Typtext ATypeText (auch generisch) an AOffset ohne neuen uses-Eintrag gültig?</summary>
function TypeVisible(const AInput: TDeclareLocalInput; const ATypeText: string; AOffset, ADepth: Integer): Boolean;
var
  mBase, mArgs, mArg: string;
  mType: TResolvedSymbol;
begin
  Result := False;
  if ADepth > 8 then
  begin
    Exit;
  end;
  TResolverText.SplitGeneric(ATypeText, mBase, mArgs);
  if mArgs = '' then
  begin
    if TResolverText.IsBuiltinTypeName(ATypeText) then
    begin
      Exit(True);
    end;
    mType := AInput.Resolver.ResolveChain(AInput.Tree, AInput.FileName, SplitString(ATypeText, '.'), AOffset);
    Exit(mType.Found and mType.IsType and (mType.Builtin or UnitVisible(AInput, mType.UnitName, AOffset)));
  end;
  // Generisch: der Grundtyp mit Typparametern und jedes Typargument.
  mType := AInput.Resolver.ResolveChain(AInput.Tree, AInput.FileName, SplitString(mBase, '.'), AOffset);
  if not (mType.Found and mType.IsType and (mType.TypeParams <> '') and
    (mType.Builtin or UnitVisible(AInput, mType.UnitName, AOffset))) then
  begin
    Exit;
  end;
  for mArg in TResolverText.SplitArgs(mArgs) do
  begin
    if not TypeVisible(AInput, Trim(mArg), AOffset, ADepth + 1) then
    begin
      Exit;
    end;
  end;
  Result := True;
end;

/// <summary>Literaltyp der rechten Seite ('' ohne).</summary>
function LiteralType(const AInput: TDeclareLocalInput; AValue: TSyntaxNode): string;
var
  mFirst, mLast: Integer;
begin
  Result := '';
  mFirst := AInput.Tree.FirstTokenFrom(AValue.StartOffset);
  mLast := AInput.Tree.FirstTokenFrom(AValue.EndOffset) - 1;
  if mFirst <= mLast then
  begin
    Result := TLspSignatureHelp.ArgumentType(nil, AInput.Tree, AInput.FileName, mFirst, mLast);
  end;
end;

/// <summary>Aufgerufener Ausdruck: bei Call das erste Kind, sonst AValue selbst.</summary>
function CalleeOf(AValue: TSyntaxNode): TSyntaxNode;
begin
  Result := AValue;
  if (AValue.Kind = TSyntaxKind.Call) and (AValue.ChildCount > 0) then
  begin
    Result := AValue.Children[0];
  end;
end;

/// <summary>Typtext vor dem Konstruktor ("TFoo" in "TFoo.Create(…)") aus dem Quelltext; '' wenn davor kein Typ
/// steht.</summary>
function ConstructedType(const AInput: TDeclareLocalInput; AValue: TSyntaxNode; const AConstructor: string;
  AOffset: Integer): string;
var
  mCallee: string;
  mDot, mDepth, mIndex: Integer;
begin
  Result := '';
  mCallee := CompactText(AInput.Text, CalleeOf(AValue));
  // Letzter Punkt außerhalb von <>.
  mDot := 0;
  mDepth := 0;
  for mIndex := 1 to Length(mCallee) do
  begin
    case mCallee[mIndex] of
      '<':
        Inc(mDepth);
      '>':
        Dec(mDepth);
      '.':
        if mDepth = 0 then
        begin
          mDot := mIndex;
        end;
    end;
  end;
  if (mDot <= 1) or not SameText(Copy(mCallee, mDot + 1, MaxInt), AConstructor) then
  begin
    Exit;
  end;
  Result := Copy(mCallee, 1, mDot - 1);
  if not TDeclareLocal.IsDeclarableType(Result) or not TypeVisible(AInput, Result, AOffset, 0) then
  begin
    Result := '';
  end;
end;

{ TCompletionDeclareLocal }

class function TCompletionDeclareLocal.ValueType(const AInput: TDeclareLocalInput; const ASite: TDeclareLocalSite;
  out ATypeText, AUnitName: string): Boolean;
var
  mSymbol, mType: TResolvedSymbol;
  mTypeFound: Boolean;
  mOffset: Integer;
begin
  ATypeText := '';
  AUnitName := '';
  mOffset := ASite.Statement.StartOffset;
  // Literale.
  ATypeText := LiteralType(AInput, ASite.Value);
  if ATypeText <> '' then
  begin
    Result := MatchText(ATypeText, cLiteralTypes);
    if not Result then
    begin
      ATypeText := '';
    end;
    Exit;
  end;
  Result := False;
  if not AInput.Resolver.NodeType(AInput.Tree, AInput.FileName, ASite.Value, mSymbol, mType, mTypeFound) or
    not mTypeFound then
  begin
    Exit;
  end;
  // Konstruktor: der Typ davor so, wie er dasteht.
  if mSymbol.SymbolKind = TIndexSymbolKind.Constructor_ then
  begin
    ATypeText := ConstructedType(AInput, ASite.Value, mSymbol.Name, mOffset);
    Exit(ATypeText <> '');
  end;
  // Ein Typ- oder Unitname ist kein Wert; Prozeduren haben keinen Typ.
  if mSymbol.IsType or (mSymbol.SymbolKind in [TIndexSymbolKind.EnumType, TIndexSymbolKind.TypeAlias]) or
    mType.IsTypeParameter then
  begin
    Exit;
  end;
  if mType.Builtin then
  begin
    ATypeText := mType.Name;
  end
  else if mType.TypeParams <> '' then
  begin
    // Generisch: nur der deklarierte Text, wenn alle Teile hier sichtbar sind.
    if (Length(mSymbol.Bindings) > 0) or mSymbol.IsTypeParameter or (mSymbol.TypeArgs = '') then
    begin
      Exit;
    end;
    ATypeText := TResolverText.FullType(mSymbol.TypeName, mSymbol.TypeArgs);
    if (Pos('<', ATypeText) = 0) or not TypeVisible(AInput, ATypeText, mOffset, 0) then
    begin
      ATypeText := '';
      Exit;
    end;
  end
  else
  begin
    ATypeText := mType.QualifiedName;
    if not UnitVisible(AInput, mType.UnitName, mOffset) then
    begin
      AUnitName := mType.UnitName;
    end;
  end;
  Result := TDeclareLocal.IsDeclarableType(ATypeText);
  if not Result then
  begin
    ATypeText := '';
    AUnitName := '';
  end;
end;

class function TCompletionDeclareLocal.Plan(const AInput: TDeclareLocalInput; out APlan: TDeclareLocalPlan): Boolean;
var
  mOffset: Integer;
  mKnown: TResolvedSymbol;
  mUses, mDeclaration: TTextEdit;
  mUnit: string;
begin
  APlan := Default(TDeclareLocalPlan);
  Result := False;
  if AInput.IndexLoading or (AInput.Resolver = nil) or (AInput.Tree = nil) or
    not TDeclareLocal.SiteAt(AInput.Tree, AInput.Text, AInput.Position, AInput.Mode, APlan.Site) then
  begin
    Exit;
  end;
  // Der Name darf noch nichts bezeichnen.
  mOffset := APlan.Site.Statement.StartOffset;
  mKnown := AInput.Resolver.ResolveChain(AInput.Tree, AInput.FileName, [APlan.Site.Name], mOffset);
  if mKnown.Found or AInput.Resolver.IsUnitPrefix(APlan.Site.Name) or AInput.Resolver.HasUnknownAncestor then
  begin
    Exit;
  end;
  if not ValueType(AInput, APlan.Site, APlan.TypeText, mUnit) then
  begin
    Exit;
  end;
  APlan.Edits := nil;
  if mUnit <> '' then
  begin
    if not AInput.Settings.AutoUses or AInput.Settings.Exclude.ExcludesUnit(mUnit) or
      not TUsesClauses.AddUnit(AInput.Tree.Tokens, mOffset, mUnit, TTextLines.LineBreakOf(AInput.Text), mUses) then
    begin
      Exit;
    end;
    APlan.UsesUnit := mUnit;
    APlan.Edits := [mUses];
  end;
  if not TDeclareLocal.DeclarationEdit(AInput.Tree, AInput.Text, APlan.Site, APlan.TypeText, mDeclaration) then
  begin
    Exit;
  end;
  // Der uses-Eintrag steht vor der Routine, also vor der Deklaration.
  APlan.Edits := APlan.Edits + [mDeclaration];
  Result := True;
end;

class function TCompletionDeclareLocal.Item(ARequest: TCompletionRequest; out AItem: TCompletionItem): Boolean;
var
  mInput: TDeclareLocalInput;
  mPlan: TDeclareLocalPlan;
  mStart: TTextPosition;
begin
  AItem := Default(TCompletionItem);
  Result := False;
  if ARequest.Trigger <> '' then
  begin
    Exit;
  end;
  mInput := Default(TDeclareLocalInput);
  mInput.Resolver := ARequest.Resolver;
  mInput.Tree := ARequest.Tree;
  mInput.Text := ARequest.Text;
  mInput.FileName := ARequest.FileName;
  mInput.Position := ARequest.Position;
  mInput.Mode := TDeclareLocalMode.List;
  mInput.Settings := ARequest.Settings;
  mInput.IndexLoading := ARequest.IndexLoading;
  if not Plan(mInput, mPlan) then
  begin
    Exit;
  end;
  AItem.Name := cTexts[TDeclareLocalText.Title].Fmt([mPlan.Site.Name, mPlan.TypeText]);
  AItem.FilterText := mPlan.Site.Name;
  AItem.Kind := cKindVariable;
  AItem.Detail := TDeclareLocal.Declaration(mPlan.Site.Name, mPlan.TypeText);
  if mPlan.UsesUnit <> '' then
  begin
    AItem.Detail := cTexts[TDeclareLocalText.WithUnit].Fmt([AItem.Detail, mPlan.UsesUnit]);
  end;
  AItem.Fits := True;
  AItem.Pinned := True;
  AItem.Action := cAction;
  // Die Zeile bleibt: Name bis Schreibmarke wird durch denselben Text ersetzt.
  mStart := mPlan.Site.NameRange.StartPos;
  AItem.HasTextEdit := True;
  AItem.TextEdit := TRuleEdit.Create(TTextRange.Create(mStart, ARequest.Position),
    Copy(ARequest.LineText(mStart.Line), mStart.Character + 1, ARequest.Position.Character - mStart.Character));
  AItem.AdditionalEdits := mPlan.Edits;
  Result := True;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.Completion.DeclareLocal', cTexts);

end.
