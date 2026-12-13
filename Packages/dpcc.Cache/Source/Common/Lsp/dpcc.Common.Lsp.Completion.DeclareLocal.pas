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
//
// Argument eines Aufrufs (ArgumentItem, nur für das Plugin: TCompletionRequest.DeclareArguments): Ist das Argument an
// der Schreibmarke genau ein Bezeichner, der wie der Parameter an dieser Stelle heißt und noch nichts bezeichnet
// (so belegt „Argumente vorbelegen“ die Platzhalter ohne passenden Bezeichner: EncodeDate(Year, Month, Day)), steht
// ganz oben „var Year: Word anlegen“. Der Typ ist der Typtext des Parameters aus dem Kopf; er muss an der Stelle ohne
// neuen uses-Eintrag gültig sein. Nur bei genau einer Überladung. Die Deklaration kommt über TDeclareLocal.NameEdit:
// "Year: Word;" wird beim nächsten Namen gleichen Typs zu "Year, Month: Word;". PlanName prüft Name, Typ und
// Einfügestelle; dpcc/callArguments nennt damit die Platzhalter, für die es den Eintrag gäbe (declarable).
// Direkt darunter „const Year = 0 anlegen“ (PlanConst), wenn der Parameter weder var noch out ist und sein Typ einen
// neutralen Wert hat (ConstValue): Ganzzahl 0, Gleitkomma und Datum 0.0, Zeichenkette '', Zeichen #0, Boolean False.
// Die Konstante ist untypisiert und kommt über TDeclareLocal.ConstEdit in den const-Abschnitt der Routine. Beide
// Einträge tragen preselect; der var-Eintrag steht zuerst und ist damit vorgewählt.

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
    /// <summary>Ist der Typtext ATypeText (auch generisch) an AOffset ohne neuen uses-Eintrag gültig? Braucht von
    /// AInput nur Resolver, Tree und FileName.</summary>
    class function TypeVisibleAt(const AInput: TDeclareLocalInput; const ATypeText: string; AOffset: Integer): Boolean;
      static;
    /// <summary>Plant die Deklaration von AName mit dem Typtext ATypeText für die Stelle AOffset im Rumpf einer
    /// Routine (Argument eines Aufrufs). False, solange der Index lädt, außerhalb einer Routine, wenn AName schon
    /// etwas bezeichnet (auch bei unbekanntem Vorfahren der Klasse), wenn der Typ keine Deklaration tragen kann oder
    /// an der Stelle nicht gilt, und ohne sichere Einfügestelle. Braucht von AInput Resolver, Tree, Text, FileName
    /// und IndexLoading.</summary>
    class function PlanName(const AInput: TDeclareLocalInput; const AName, ATypeText: string; AOffset: Integer;
      out AEdit: TTextEdit): Boolean; static;
    /// <summary>Neutraler Wert für eine Konstante vom Typ ATypeText (auch "System.Word"): 0, 0.0, '', #0 oder False;
    /// False bei allen anderen Typen.</summary>
    class function ConstValue(const ATypeText: string; out AValue: string): Boolean; static;
    /// <summary>Wie PlanName für die Konstante "AName = AValue;" mit dem neutralen Wert des Typs ATypeText
    /// (ConstValue). Der Typ selbst steht nicht in der Deklaration.</summary>
    class function PlanConst(const AInput: TDeclareLocalInput; const AName, ATypeText: string; AOffset: Integer;
      out AValue: string; out AEdit: TTextEdit): Boolean; static;
    /// <summary>Angeheftete Listeneinträge am Argument eines Aufrufs, das genau der noch nicht bekannte Name des
    /// Parameters ist: „var Name: Typ anlegen“ und, wenn der Parameter weder var noch out ist und sein Typ einen
    /// neutralen Wert hat, „const Name = Wert anlegen“. Nur mit ARequest.DeclareArguments und ohne Auslösezeichen;
    /// der Name bleibt stehen, die Deklaration kommt als Zusatzänderung.</summary>
    class function ArgumentItems(ARequest: TCompletionRequest): TArray<TCompletionItem>; static;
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
  dpcc.Common.Editing.CallArguments,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Localization.Texts;

type
  TDeclareLocalText = (Title, WithUnit, ConstTitle);

const
  cTexts: array[TDeclareLocalText] of TDpccText = (
    (De: 'var %s: %s anlegen'; En: 'Create var %s: %s'),
    (De: '%s + uses %s'; En: '%s + uses %s'),
    (De: 'const %s = %s anlegen'; En: 'Create const %s = %s'));
  /// <summary>Datumstypen der RTL: Gleitkommazahlen, neutraler Wert 0.0.</summary>
  cDateTypes: array[0..2] of string = ('TDateTime', 'TDate', 'TTime');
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

class function TCompletionDeclareLocal.TypeVisibleAt(const AInput: TDeclareLocalInput; const ATypeText: string;
  AOffset: Integer): Boolean;
begin
  Result := TypeVisible(AInput, ATypeText, AOffset, 0);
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

/// <summary>Routine, in deren Rumpf AOffset liegt, wenn AName dort noch nichts bezeichnet; nil, solange der Index
/// lädt, außerhalb einer Routine und wenn der Name schon gilt (bei unbekanntem Vorfahren kann er geerbt sein).
/// </summary>
function FreeNameRoutine(const AInput: TDeclareLocalInput; const AName: string; AOffset: Integer): TSyntaxNode;
begin
  Result := nil;
  if AInput.IndexLoading or (AInput.Resolver = nil) or (AInput.Tree = nil) or not IsValidIdent(AName) then
  begin
    Exit;
  end;
  Result := TDeclareLocal.RoutineAt(AInput.Tree, AOffset);
  if Result = nil then
  begin
    Exit;
  end;
  if AInput.Resolver.ResolveChain(AInput.Tree, AInput.FileName, [AName], AOffset).Found or
    AInput.Resolver.IsUnitPrefix(AName) or AInput.Resolver.HasUnknownAncestor then
  begin
    Result := nil;
  end;
end;

class function TCompletionDeclareLocal.PlanName(const AInput: TDeclareLocalInput; const AName, ATypeText: string;
  AOffset: Integer; out AEdit: TTextEdit): Boolean;
var
  mRoutine: TSyntaxNode;
begin
  AEdit := Default(TTextEdit);
  Result := False;
  if not TDeclareLocal.IsDeclarableType(ATypeText) then
  begin
    Exit;
  end;
  mRoutine := FreeNameRoutine(AInput, AName, AOffset);
  if (mRoutine = nil) or not TypeVisible(AInput, ATypeText, AOffset, 0) then
  begin
    Exit;
  end;
  Result := TDeclareLocal.NameEdit(AInput.Tree, AInput.Text, mRoutine, AName, ATypeText, AEdit);
end;

class function TCompletionDeclareLocal.ConstValue(const ATypeText: string; out AValue: string): Boolean;
const
  cSystem = 'System.';
var
  mName: string;
begin
  AValue := '';
  mName := Trim(ATypeText);
  if StartsText(cSystem, mName) then
  begin
    mName := Copy(mName, Length(cSystem) + 1, MaxInt);
  end;
  if TResolverText.IsIntegerName(mName) then
  begin
    AValue := '0';
  end
  else if TResolverText.IsFloatName(mName) or MatchText(mName, cDateTypes) then
  begin
    AValue := '0.0';
  end
  else if TResolverText.IsStringName(mName) then
  begin
    AValue := '''''';
  end
  else if TResolverText.IsCharName(mName) then
  begin
    AValue := '#0';
  end
  else if SameText(mName, 'Boolean') then
  begin
    AValue := 'False';
  end;
  Result := AValue <> '';
end;

class function TCompletionDeclareLocal.PlanConst(const AInput: TDeclareLocalInput; const AName, ATypeText: string;
  AOffset: Integer; out AValue: string; out AEdit: TTextEdit): Boolean;
var
  mRoutine: TSyntaxNode;
begin
  AEdit := Default(TTextEdit);
  Result := False;
  if not ConstValue(ATypeText, AValue) then
  begin
    Exit;
  end;
  mRoutine := FreeNameRoutine(AInput, AName, AOffset);
  Result := (mRoutine <> nil) and TDeclareLocal.ConstEdit(AInput.Tree, AInput.Text, mRoutine, AName, AValue, AEdit);
end;

/// <summary>Argument an der Schreibmarke, das genau der Name des Parameters an dieser Stelle ist: AToken ist der
/// Bezeichner, AParameter der Parameter der einzigen Überladung. False ohne ARequest.DeclareArguments, mit
/// Auslösezeichen und an jeder anderen Stelle.</summary>
function ArgumentSite(ARequest: TCompletionRequest; out AToken: TPascalToken;
  out AParameter: TCallParameter): Boolean;
var
  mSite: TCallSite;
  mFirst: Integer;
  mCallees: TArray<TResolvedSymbol>;
  mParameters: TCallParameters;
begin
  AToken := Default(TPascalToken);
  AParameter := Default(TCallParameter);
  Result := False;
  if not ARequest.DeclareArguments or (ARequest.Trigger <> '') or (ARequest.Resolver = nil) or
    (ARequest.Tree = nil) then
  begin
    Exit;
  end;
  mSite := TLspSignatureHelp.CallSiteAt(ARequest.Tree, ARequest.Position);
  if not mSite.Found or (mSite.ActiveParameter < 0) or (mSite.ActiveParameter > High(mSite.ArgumentFirst)) or
    (mSite.ActiveParameter > High(mSite.ArgumentLast)) then
  begin
    Exit;
  end;
  // Das Argument ist genau ein Bezeichner, die Schreibmarke steht in ihm oder an seinem Ende.
  mFirst := mSite.ArgumentFirst[mSite.ActiveParameter];
  if (mFirst <> mSite.ArgumentLast[mSite.ActiveParameter]) or (mFirst < 0) or
    (mFirst > High(ARequest.Tree.Tokens)) then
  begin
    Exit;
  end;
  AToken := ARequest.Tree.Tokens[mFirst];
  if (AToken.Kind <> TPascalTokenKind.Identifier) or (AToken.StartPos.Line <> ARequest.Position.Line) or
    (AToken.EndPos.Line <> ARequest.Position.Line) or (ARequest.Position.Character < AToken.StartPos.Character) or
    (ARequest.Position.Character > AToken.EndPos.Character) then
  begin
    Exit;
  end;
  // Genau eine Überladung, und ihr Parameter an dieser Stelle heißt wie das Argument.
  mCallees := ARequest.Resolver.ResolveAll(ARequest.Tree, ARequest.FileName, mSite.NamePosition);
  if (Length(mCallees) <> 1) or not mCallees[0].Found or (mCallees[0].Signature = '') then
  begin
    Exit;
  end;
  if not TCallArguments.TryParse(TInterfaceStubs.SubstituteWords(mCallees[0].Signature, mCallees[0].Bindings),
    mParameters) or (mSite.ActiveParameter > High(mParameters)) then
  begin
    Exit;
  end;
  AParameter := mParameters[mSite.ActiveParameter];
  Result := SameText(AParameter.Name, AToken.Text);
end;

/// <summary>Eintrag ATitle mit der Deklaration ADetail für den Bezeichner AToken: Der Name bleibt stehen, wie ihn der
/// Kopf schreibt (AName), AEdit kommt als Zusatzänderung.</summary>
function ArgumentEntry(const ATitle, ADetail, AName: string; AKind: Integer; const AToken: TPascalToken;
  const AEdit: TTextEdit): TCompletionItem;
begin
  Result := Default(TCompletionItem);
  Result.Name := ATitle;
  Result.FilterText := AName;
  Result.Kind := AKind;
  Result.Detail := ADetail;
  Result.Fits := True;
  Result.Pinned := True;
  // Der Name steht als Platzhalter schon da und ist die beste Wahl: Das Plugin stellt den Eintrag ganz nach oben
  // und wählt ihn vor (preselect), solange das Getippte der Anfang des Namens ist.
  Result.Preselect := True;
  Result.Action := TCompletionDeclareLocal.cAction;
  Result.HasTextEdit := True;
  Result.TextEdit := TRuleEdit.Create(TTextRange.Create(AToken.StartPos, AToken.EndPos), AName);
  Result.AdditionalEdits := [AEdit];
end;

class function TCompletionDeclareLocal.ArgumentItems(ARequest: TCompletionRequest): TArray<TCompletionItem>;
var
  mToken: TPascalToken;
  mParameter: TCallParameter;
  mInput: TDeclareLocalInput;
  mEdit: TTextEdit;
  mValue: string;
begin
  Result := nil;
  if not ArgumentSite(ARequest, mToken, mParameter) then
  begin
    Exit;
  end;
  mInput := Default(TDeclareLocalInput);
  mInput.Resolver := ARequest.Resolver;
  mInput.Tree := ARequest.Tree;
  mInput.Text := ARequest.Text;
  mInput.FileName := ARequest.FileName;
  mInput.IndexLoading := ARequest.IndexLoading;
  if PlanName(mInput, mParameter.Name, mParameter.TypeName, mToken.Offset, mEdit) then
  begin
    Result := Result + [ArgumentEntry(cTexts[TDeclareLocalText.Title].Fmt([mParameter.Name, mParameter.TypeName]),
      TDeclareLocal.Declaration(mParameter.Name, mParameter.TypeName), mParameter.Name, cKindVariable, mToken,
      mEdit)];
  end;
  // Eine Konstante kann kein var- oder out-Argument sein.
  if not (mParameter.Modifier in [TCallParameterModifier.Var_, TCallParameterModifier.Out_]) and
    PlanConst(mInput, mParameter.Name, mParameter.TypeName, mToken.Offset, mValue, mEdit) then
  begin
    Result := Result + [ArgumentEntry(cTexts[TDeclareLocalText.ConstTitle].Fmt([mParameter.Name, mValue]),
      TDeclareLocal.ConstDeclaration(mParameter.Name, mValue), mParameter.Name, cKindConstant, mToken, mEdit)];
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.Completion.DeclareLocal', cTexts);

end.
