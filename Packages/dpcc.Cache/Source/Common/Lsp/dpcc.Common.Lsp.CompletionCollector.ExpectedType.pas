unit dpcc.Common.Lsp.CompletionCollector.ExpectedType;

// Erwarteter Typ der allgemeinen Vervollständigung, ausgelagert aus dpcc.Common.Lsp.CompletionCollector: ob ein
// Eintrag zum erwarteten Typ passt (#417: gleiche Familie eingebauter Typen, Nachfahren, Mengen, Konstruktoraufruf
// einer erwarteten Klasse) und die übliche Umwandlung in ihn (#490: IntToStr, StrToInt … samt uses-Eintrag).
// Eigenständig, weil die Prüfung nur Anfrage, Stelle und eigene gemerkte Ergebnisse braucht (TCompletionTypeFits),
// nicht die Liste des Sammlers. Der Sammler führt Typen und Routinen unter den bisherigen Namen weiter.

interface

{$SCOPEDENUMS ON}

uses
  System.Generics.Collections,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector.Ranking;

type
  TTypeFamily = (None, Integer_, Float, String_, Char_, Boolean_);

  /// <summary>Übliche Umwandlung eines Werts in den erwarteten Typ (#490): Text mit dem Ausdruck, benötigte
  /// Units; Lossy bei Gleitkomma nach Ganzzahl (dann ohne Text, nur der Hinweis auf Round und Trunc).</summary>
  TTypeConversion = record
    Text: string;
    Units: TArray<string>;
    Lossy: Boolean;
  end;

  /// <summary>Passt ein Eintrag zum erwarteten Typ (#417), und wie lautet seine Umwandlung in ihn (#490)? Gemerkt
  /// je Typname: Nachfahren und Mengen (FDescends), Grundtypen nach Aliasen (FBaseTypes), dazu die Units der Datei
  /// (FUsed). Eine Instanz je TCompletionCollector; den erwarteten Typ bekommt jeder Aufruf, weil
  /// TCompletionCollector.HiddenItems ihn zeitweise leert.</summary>
  TCompletionTypeFits = class
  private
    // Nicht besessen.
    FRequest: TCompletionRequest;
    FContext: TCompletionContext;
    FOwnUnit: string;
    // Ausschlussliste (T6) der Anfrage.
    FExclude: TCompletionExclusion;
    FDescends: TDictionary<string, Boolean>;
    // Typkonvertierung (#490): Grundtyp nach Aliasen und Aufzählungstypen je Typname.
    FBaseTypes: TDictionary<string, string>;
    FUsed: TArray<string>;
    FUsedReady: Boolean;
  public
    /// <summary>ARequest liefert Baum, Resolver und Einstellungen, AContext die Stelle; AOwnUnit ist der Name der
    /// eigenen Unit, AExclude die Ausschlussliste (T6).</summary>
    constructor Create(ARequest: TCompletionRequest; const AContext: TCompletionContext; const AOwnUnit: string;
      const AExclude: TCompletionExclusion);
    destructor Destroy; override;
    /// <summary>Passt ein Wert wie AMember zum erwarteten Typ AExpected (#417)? Klassen über die Nachfahren, je
    /// Typname einmal aufgelöst.</summary>
    function MemberFits(const AMember: TResolvedSymbol; const AExpected: string): Boolean;
    /// <summary>Umwandlungseintrag zu AOriginal (#490) bzw. Hinweis Lossy daran; False ohne Umwandlung. AExpected
    /// ist der erwartete Typ der Liste, '' ohne.</summary>
    function ConversionOf(const AName: string; const ASymbol: TResolvedSymbol; const AExpected: string;
      var AOriginal: TScoredItem; out AConverted: TScoredItem): Boolean;
  end;

/// <summary>Typname für den Vergleich: ohne Leerzeichen und Unit-Präfix, klein.</summary>
function PlainType(const AType: string): string;
/// <summary>Familie eingebauter Typen für die Zuweisungsverträglichkeit (#417).</summary>
function TypeFamily(const APlain: string): TTypeFamily;
/// <summary>Ein Wert vom Typ AActual passt zu AExpected: gleich, gleiche Familie eingebauter Typen,
/// Integer zu Gleitkomma, Char zu String. ACheckDescent: Beides sind keine eingebauten Typen; ob AActual
/// von AExpected abstammt, muss die Namensauflösung klären.</summary>
function TypeFits(const AActual, AExpected: string; out ACheckDescent: Boolean): Boolean;
/// <summary>Umwandlung von AExpression (Typ AActual, nach Aliasen) in AExpected (#490): Zahl, Boolean,
/// TDateTime/TDate/TTime und Aufzählung (AEnumType, '' sonst) nach string; string nach Ganzzahl und
/// Gleitkomma. AHelper: Helper-Stil (X.ToString), wo es ihn gibt. False ohne Umwandlung und ohne Hinweis.</summary>
function TypeConversion(const AActual, AExpected, AEnumType, AExpression: string; AHelper: Boolean;
  out AResult: TTypeConversion): Boolean;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Semantics.SystemIntrinsics;

function PlainType(const AType: string): string;
begin
  Result := LowerCase(AType.Replace(' ', ''));
  if (Pos('<', Result) = 0) and (LastDelimiter('.', Result) > 0) then
  begin
    Result := Copy(Result, LastDelimiter('.', Result) + 1, MaxInt);
  end;
end;

function TypeFamily(const APlain: string): TTypeFamily;
begin
  if MatchText(APlain, ['integer', 'cardinal', 'int64', 'uint64', 'byte', 'word', 'shortint', 'smallint', 'longint',
    'longword', 'nativeint', 'nativeuint', 'int8', 'int16', 'int32', 'uint8', 'uint16', 'uint32', 'fixedint',
    'fixeduint']) then
  begin
    Result := TTypeFamily.Integer_;
  end
  else if MatchText(APlain, ['double', 'single', 'extended', 'real', 'currency', 'comp']) then
  begin
    Result := TTypeFamily.Float;
  end
  else if MatchText(APlain, ['string', 'unicodestring', 'ansistring', 'widestring', 'shortstring', 'rawbytestring',
    'utf8string']) then
  begin
    Result := TTypeFamily.String_;
  end
  else if MatchText(APlain, ['char', 'widechar', 'ansichar']) then
  begin
    Result := TTypeFamily.Char_;
  end
  else if MatchText(APlain, ['boolean', 'bytebool', 'wordbool', 'longbool']) then
  begin
    Result := TTypeFamily.Boolean_;
  end
  else
  begin
    Result := TTypeFamily.None;
  end;
end;

function TypeFits(const AActual, AExpected: string; out ACheckDescent: Boolean): Boolean;
var
  mActual, mExpected: TTypeFamily;
begin
  ACheckDescent := False;
  if (AActual = '') or (AExpected = '') then
  begin
    Exit(False);
  end;
  if PlainType(AActual) = PlainType(AExpected) then
  begin
    Exit(True);
  end;
  mActual := TypeFamily(PlainType(AActual));
  mExpected := TypeFamily(PlainType(AExpected));
  if mExpected <> TTypeFamily.None then
  begin
    Exit((mActual = mExpected) or (mExpected = TTypeFamily.Float) and (mActual = TTypeFamily.Integer_) or
      (mExpected = TTypeFamily.String_) and (mActual = TTypeFamily.Char_));
  end;
  ACheckDescent := mActual = TTypeFamily.None;
  Result := False;
end;

/// <summary>Umwandlung von AExpression (Typ APlain, Familie AActual) nach string; '' ohne. AHelperText: Helper-Stil,
/// '' ohne; AUnits nur, wenn nicht System.SysUtils.</summary>
function ToStringText(const APlain: string; AActual: TTypeFamily; const AEnumType, AExpression: string;
  out AHelperText: string; out AUnits: TArray<string>): string;
begin
  AHelperText := '';
  AUnits := nil;
  Result := '';
  if AEnumType <> '' then
  begin
    Result := 'GetEnumName(TypeInfo(' + AEnumType + '), Ord(' + AExpression + '))';
    AUnits := ['System.TypInfo'];
  end
  else if APlain = 'tdatetime' then
  begin
    Result := 'DateTimeToStr(' + AExpression + ')';
  end
  else if APlain = 'tdate' then
  begin
    Result := 'DateToStr(' + AExpression + ')';
  end
  else if APlain = 'ttime' then
  begin
    Result := 'TimeToStr(' + AExpression + ')';
  end
  else if AActual in [TTypeFamily.Integer_, TTypeFamily.Float] then
  begin
    Result := 'IntToStr(' + AExpression + ')';
    if AActual = TTypeFamily.Float then
    begin
      Result := 'FloatToStr(' + AExpression + ')';
    end;
    AHelperText := AExpression + '.ToString';
  end
  else if AActual = TTypeFamily.Boolean_ then
  begin
    // Ohne TUseBoolStrs.True liefert der Helper "-1" und "0".
    Result := 'BoolToStr(' + AExpression + ', True)';
    AHelperText := AExpression + '.ToString(TUseBoolStrs.True)';
  end;
end;

/// <summary>Umwandlung von AExpression (string) in die Zahlenfamilie AExpected (Typ APlainExpected); '' ohne.
/// </summary>
function FromStringText(const APlainExpected: string; AExpected: TTypeFamily; const AExpression: string;
  out AHelperText: string): string;
begin
  AHelperText := '';
  Result := '';
  if AExpected = TTypeFamily.Float then
  begin
    Result := 'StrToFloat(' + AExpression + ')';
    AHelperText := AExpression + '.ToDouble';
  end
  else if (AExpected = TTypeFamily.Integer_) and MatchText(APlainExpected, ['int64', 'uint64']) then
  begin
    Result := 'StrToInt64(' + AExpression + ')';
    AHelperText := AExpression + '.ToInt64';
  end
  else if AExpected = TTypeFamily.Integer_ then
  begin
    Result := 'StrToInt(' + AExpression + ')';
    AHelperText := AExpression + '.ToInteger';
  end;
end;

function TypeConversion(const AActual, AExpected, AEnumType, AExpression: string; AHelper: Boolean;
  out AResult: TTypeConversion): Boolean;
var
  mActual, mExpected: TTypeFamily;
  mPlain, mText, mHelper: string;
begin
  AResult := Default(TTypeConversion);
  mPlain := PlainType(AActual);
  mActual := TypeFamily(mPlain);
  mExpected := TypeFamily(PlainType(AExpected));
  mText := '';
  mHelper := '';
  if mExpected = TTypeFamily.String_ then
  begin
    mText := ToStringText(mPlain, mActual, AEnumType, AExpression, mHelper, AResult.Units);
  end
  else if mActual = TTypeFamily.String_ then
  begin
    mText := FromStringText(PlainType(AExpected), mExpected, AExpression, mHelper);
  end
  else if (mActual = TTypeFamily.Float) and (mExpected = TTypeFamily.Integer_) then
  begin
    // Verlustbehaftet: kein Vorschlag, nur der Hinweis.
    AResult.Lossy := True;
    Exit(True);
  end;
  Result := mText <> '';
  if not Result then
  begin
    Exit;
  end;
  AResult.Text := mText;
  if AHelper and (mHelper <> '') then
  begin
    AResult.Text := mHelper;
  end;
  if AResult.Units = nil then
  begin
    AResult.Units := ['System.SysUtils'];
  end;
end;

{ TCompletionTypeFits }

constructor TCompletionTypeFits.Create(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  const AOwnUnit: string; const AExclude: TCompletionExclusion);
begin
  inherited Create;
  FRequest := ARequest;
  FContext := AContext;
  FOwnUnit := AOwnUnit;
  FExclude := AExclude;
  FDescends := TDictionary<string, Boolean>.Create;
  FBaseTypes := TDictionary<string, string>.Create;
end;

destructor TCompletionTypeFits.Destroy;
begin
  FBaseTypes.Free;
  FDescends.Free;
  inherited;
end;

/// <summary>Typ eines Eintrags von System ohne Quelltext (T2): True und False sind Boolean, eingebaute Funktionen
/// liefern ihr Ergebnis, wenn alle Überladungen denselben einfachen Typ nennen (Assigned: Boolean); '' sonst.
/// </summary>
function IntrinsicType(const AName: string): string;
var
  mIntrinsic: TSystemIntrinsic;
  mText, mType: string;
  mColon: Integer;
begin
  Result := '';
  if SameText(AName, 'True') or SameText(AName, 'False') then
  begin
    Exit('Boolean');
  end;
  for mIntrinsic in TSystemIntrinsics.Find(AName) do
  begin
    mText := Trim(mIntrinsic.Declaration);
    if (mIntrinsic.Kind <> TIndexSymbolKind.Routine) or not StartsText('function ', mText) then
    begin
      Exit('');
    end;
    if EndsText(';', mText) then
    begin
      SetLength(mText, Length(mText) - 1);
    end;
    mColon := LastDelimiter(':', mText);
    if mColon <= LastDelimiter(')', mText) then
    begin
      Exit('');
    end;
    mType := Trim(Copy(mText, mColon + 1, MaxInt));
    if not IsValidIdent(mType) or ((Result <> '') and not SameText(Result, mType)) then
    begin
      Exit('');
    end;
    Result := mType;
  end;
end;

/// <summary>Erwartet ist eine Menge ("set of TFarbe" bei "X in |", T2): Passt ein Wert vom Typ ATypeText bzw. eine
/// anonyme Menge an AMember mit demselben Elementtyp? Je Typname einmal aufgelöst (FDescends).</summary>
function SetTypeFits(AFits: TCompletionTypeFits; const AMember: TResolvedSymbol;
  const ATypeText, AExpected: string): Boolean;
var
  mElement, mKey: string;
  mSymbol, mType: TResolvedSymbol;
begin
  mElement := PlainType(Copy(AExpected, 8, MaxInt));
  if ATypeText = '' then
  begin
    Exit(SameText(AMember.TargetForm, 'set of') and (PlainType(AMember.TargetType) = mElement));
  end;
  if PlainType(ATypeText) = PlainType(AExpected) then
  begin
    Exit(True);
  end;
  if AFits.FRequest.Tree = nil then
  begin
    Exit(False);
  end;
  mKey := 'set:' + LowerCase(ATypeText);
  if AFits.FDescends.TryGetValue(mKey, Result) then
  begin
    Exit;
  end;
  mSymbol := AFits.FRequest.Resolver.ResolveChain(AFits.FRequest.Tree, AFits.FRequest.FileName,
    ATypeText.Split(['.']), AFits.FContext.Offset);
  Result := mSymbol.Found and mSymbol.IsType and AFits.FRequest.Resolver.TypeOf(mSymbol, mType) and
    SameText(mType.TargetForm, 'set of') and (PlainType(mType.TargetType) = mElement);
  AFits.FDescends.AddOrSetValue(mKey, Result);
end;

const
  /// <summary>Grenze für den Weg über die Vorfahren in ClassTypeFits.</summary>
  cMaxClassDepth = 32;

/// <summary>Erwartet ist eine Klasse ("L := |" mit L: TList&lt;Integer&gt;): Passt die Klasse AType als
/// Konstruktoraufruf "AType.Create"? Ja, wenn sie die erwartete Klasse ist oder von ihr abstammt, soweit der Server
/// die Vorfahren kennt. Andere Typen (Records, Aufzählungen, eingebaute Typen) passen nie: Bei string, Integer und
/// Co. ist der Typ selbst kein Wert. Je Klasse einmal entschieden (FDescends), auch für die Vorfahren auf dem Weg.
/// </summary>
function ClassTypeFits(AFits: TCompletionTypeFits; const AType: TResolvedSymbol;
  const AExpected: string): Boolean;
var
  mTarget, mCurrent, mNext: TResolvedSymbol;
  mVisited: TArray<string>;
  mKey: string;
  mDepth: Integer;
begin
  if AType.SymbolKind <> TIndexSymbolKind.ClassType then
  begin
    Exit(False);
  end;
  if PlainType(AType.Name) = PlainType(AExpected) then
  begin
    Exit(True);
  end;
  // Von TObject stammt jede Klasse ab: Das sortiert nichts, nur TObject selbst passt.
  if (AFits.FRequest.Tree = nil) or (PlainType(AExpected) = 'tobject') then
  begin
    Exit(False);
  end;
  // Die erwartete Klasse einmal auflösen; ist sie keine Klasse, passt kein Typ.
  if not AFits.FDescends.TryGetValue('class:', Result) then
  begin
    mTarget := AFits.FRequest.Resolver.ResolveChain(AFits.FRequest.Tree, AFits.FRequest.FileName,
      AExpected.Split(['.']), AFits.FContext.Offset);
    Result := mTarget.Found and mTarget.IsType and (mTarget.SymbolKind = TIndexSymbolKind.ClassType);
    AFits.FDescends.Add('class:', Result);
    if Result then
    begin
      AFits.FDescends.AddOrSetValue('class:' + LowerCase(mTarget.QualifiedName + '@' + mTarget.UnitName),
        True);
    end;
  end;
  if not Result then
  begin
    Exit;
  end;
  // Über die Vorfahren bis zur erwarteten Klasse, einer schon entschiedenen oder dem Ende der Kette.
  Result := False;
  mVisited := nil;
  mCurrent := AType;
  for mDepth := 0 to cMaxClassDepth do
  begin
    mKey := 'class:' + LowerCase(mCurrent.QualifiedName + '@' + mCurrent.UnitName);
    if AFits.FDescends.TryGetValue(mKey, Result) then
    begin
      Break;
    end;
    mVisited := mVisited + [mKey];
    if not AFits.FRequest.Resolver.AncestorOf(mCurrent, mNext) then
    begin
      Break;
    end;
    mCurrent := mNext;
  end;
  for mKey in mVisited do
  begin
    AFits.FDescends.AddOrSetValue(mKey, Result);
  end;
end;

function TCompletionTypeFits.MemberFits(const AMember: TResolvedSymbol; const AExpected: string): Boolean;
var
  mTypeText: string;
  mCheckDescent: Boolean;
begin
  // Typ des Werts: Variablen, Felder, Eigenschaften, Funktionsergebnis; Aufzählungswerte über ihren Typ.
  if AMember.SymbolKind = TIndexSymbolKind.EnumMember then
  begin
    mTypeText := AMember.Container;
  end
  else if AMember.IsType then
  begin
    // Typen nur bei erwarteter Klasse: der Konstruktoraufruf über den Typ.
    Exit(ClassTypeFits(Self, AMember, AExpected));
  end
  else
  begin
    mTypeText := AMember.TypeName;
    // System ohne Quelltext (T2): True, False und Funktionen wie Assigned.
    if (mTypeText = '') and AMember.Builtin then
    begin
      mTypeText := IntrinsicType(AMember.Name);
    end;
  end;
  if StartsText('set of ', AExpected) then
  begin
    Exit(SetTypeFits(Self, AMember, mTypeText, AExpected));
  end;
  Result := TypeFits(mTypeText, AExpected, mCheckDescent);
  if Result or not mCheckDescent then
  begin
    Exit;
  end;
  // Klassen: Nachfahr des erwarteten Typs; je Typname einmal auflösen.
  if not FDescends.TryGetValue(LowerCase(mTypeText), Result) then
  begin
    Result := FRequest.Resolver.Queries.TypeDescendsFrom(FRequest.Tree, FRequest.FileName, FContext.Offset, mTypeText,
      AExpected);
    FDescends.Add(LowerCase(mTypeText), Result);
  end;
end;

/// <summary>Eingebauter Typ oder TDateTime/TDate/TTime?</summary>
function KnownBaseType(const AText: string): Boolean;
begin
  Result := (TypeFamily(PlainType(AText)) <> TTypeFamily.None) or
    MatchText(PlainType(AText), ['tdatetime', 'tdate', 'ttime']);
end;

/// <summary>Zieltyp eines Alias ohne das Wort type ("TCaption = type string").</summary>
function AliasTarget(const ASymbol: TResolvedSymbol): string;
begin
  Result := Trim(ASymbol.TypeName);
  if Result.StartsWith('type ', True) then
  begin
    Result := Trim(Copy(Result, 6, MaxInt));
  end;
end;

/// <summary>Typ nach Aliasen bis zu einem eingebauten Typ oder TDateTime (TCaption → string); Aufzählungen mit dem
/// Präfix "enum:". Unbekannte bleiben, wie sie sind. Gemerkt in AFits.FBaseTypes.</summary>
function BaseTypeOf(AFits: TCompletionTypeFits; const AType: string): string;
var
  mCurrent: TResolvedSymbol;
  mDepth: Integer;
begin
  Result := AType;
  if (AType = '') or KnownBaseType(AType) then
  begin
    Exit;
  end;
  // Übliche Aliase der RTL und VCL auch ohne deren Quellen im Index.
  if MatchText(PlainType(AType), ['tcaption', 'tfilename']) then
  begin
    Exit('string');
  end;
  if AFits.FBaseTypes.TryGetValue(LowerCase(AType), Result) then
  begin
    Exit;
  end;
  Result := AType;
  mCurrent := AFits.FRequest.Resolver.ResolveChain(AFits.FRequest.Tree, AFits.FRequest.FileName,
    AType.Split(['.']), AFits.FContext.Offset);
  mDepth := 0;
  while mCurrent.Found and mCurrent.IsType and (mDepth < 8) do
  begin
    if mCurrent.SymbolKind = TIndexSymbolKind.EnumType then
    begin
      Result := 'enum:' + AType;
      Break;
    end;
    if (mCurrent.SymbolKind <> TIndexSymbolKind.TypeAlias) or (mCurrent.TypeName = '') then
    begin
      Break;
    end;
    Result := AliasTarget(mCurrent);
    if KnownBaseType(Result) then
    begin
      Break;
    end;
    mCurrent := AFits.FRequest.Resolver.ResolveChain(AFits.FRequest.Tree, AFits.FRequest.FileName,
      Result.Split(['.']), AFits.FContext.Offset);
    Inc(mDepth);
  end;
  AFits.FBaseTypes.AddOrSetValue(LowerCase(AType), Result);
end;

/// <summary>Ein Wert ohne Pflichtargumente; keine Typen und Aufzählungswerte.</summary>
function SymbolConvertible(const ASymbol: TResolvedSymbol): Boolean;
begin
  Result := (ASymbol.Name <> '') and not ASymbol.IsType and (ASymbol.SymbolKind <> TIndexSymbolKind.EnumMember) and
    (ASymbol.MinArgs = 0) and (ASymbol.TypeName <> '');
end;

/// <summary>Umwandlungen eingeschaltet, erwarteter Typ bekannt, gewöhnliche Liste mit Baum.</summary>
function ContextConvertible(AFits: TCompletionTypeFits; const AExpected: string): Boolean;
begin
  Result := (AFits.FRequest.Settings.TypeConversion <> TCompletionTypeConversion.Off) and
    (AExpected <> '') and (AFits.FContext.Filter = TCompletionFilter.Any) and
    (AFits.FRequest.Tree <> nil);
end;

/// <summary>Eingesetzt wird die ganze Kette: "Lines.Cou" → "IntToStr(Lines.Count)"; AStart ist ihr Anfang.
/// </summary>
function ConversionExpression(AFits: TCompletionTypeFits; const AName: string;
  out AStart: TTextPosition): string;
var
  mRequest: TCompletionRequest;
begin
  mRequest := AFits.FRequest;
  if AFits.FContext.Kind = TCompletionContextKind.Member then
  begin
    AStart := AFits.FContext.ChainStart;
    Result := Copy(mRequest.Text, mRequest.OffsetAt(AStart) + 1, mRequest.OffsetAt(AFits.FContext.DotPos) -
      mRequest.OffsetAt(AStart)) + '.' + AName;
  end
  else
  begin
    AStart := TTextPosition.Create(mRequest.Position.Line, mRequest.Position.Character -
      Length(AFits.FContext.Prefix));
    Result := AName;
  end;
end;

/// <summary>uses-Einträge für AUnits an AItem, wie bei #180. False, wenn eine fehlende Unit auf der
/// Ausschlussliste steht (T6): Dann entfällt die Umwandlung.</summary>
function AddConversionUnits(AFits: TCompletionTypeFits; const AUnits: TArray<string>;
  var AItem: TCompletionItem): Boolean;
var
  mUnitName: string;
  mEdit: TRuleEdit;
begin
  Result := True;
  if not AFits.FUsedReady then
  begin
    AFits.FUsed := TUsesClauses.UsedUnits(AFits.FRequest.Tree.Tokens);
    AFits.FUsedReady := True;
  end;
  for mUnitName in AUnits do
  begin
    if TUsesClauses.IsUsed(AFits.FUsed, mUnitName, AFits.FRequest.Resolver.Namespaces) or
      TUsesClauses.IsUsed(AFits.FUsed, mUnitName, ['System']) then
    begin
      Continue;
    end;
    if AFits.FExclude.ExcludesUnit(mUnitName) then
    begin
      Exit(False);
    end;
    if TUsesClauses.AddUnit(AFits.FRequest.Tree.Tokens, AFits.FContext.Offset, mUnitName, #13#10, mEdit) then
    begin
      AItem.AdditionalEdits := AItem.AdditionalEdits + [mEdit];
    end;
  end;
end;

function TCompletionTypeFits.ConversionOf(const AName: string; const ASymbol: TResolvedSymbol;
  const AExpected: string; var AOriginal: TScoredItem; out AConverted: TScoredItem): Boolean;
var
  mActual, mExpected, mEnumType, mExpression: string;
  mConverted, mDisplay: TTypeConversion;
  mHelper: Boolean;
  mStart: TTextPosition;
begin
  AConverted := Default(TScoredItem);
  // Nur Werte ohne Pflichtargumente; Typen, Aufzählungswerte und Importe mit eigenem uses-Eintrag nicht.
  Result := ContextConvertible(Self, AExpected) and SymbolConvertible(ASymbol) and
    (AOriginal.Item.AdditionalEdits = nil) and not AOriginal.Item.Unavailable;
  mActual := '';
  mExpected := '';
  if Result then
  begin
    mActual := BaseTypeOf(Self, ASymbol.TypeName);
    mExpected := BaseTypeOf(Self, AExpected);
  end;
  if not Result or mExpected.StartsWith('enum:') then
  begin
    Exit(False);
  end;
  mEnumType := '';
  if mActual.StartsWith('enum:') then
  begin
    mEnumType := FRequest.Resolver.Queries.UnqualifyType(Copy(mActual, 6, MaxInt), FOwnUnit);
    mActual := '';
  end;
  mHelper := FRequest.Settings.TypeConversion = TCompletionTypeConversion.Helper;
  mExpression := ConversionExpression(Self, AName, mStart);
  if (mStart.Character < 0) or not TypeConversion(mActual, mExpected, mEnumType, mExpression, mHelper,
    mConverted) then
  begin
    Exit(False);
  end;
  if mConverted.Lossy then
  begin
    AOriginal.Item.Lossy := ASymbol.TypeName;
    Exit(False);
  end;
  // Gezeigt wird nur der Name.
  TypeConversion(mActual, mExpected, mEnumType, AName, mHelper, mDisplay);
  AConverted := AOriginal;
  AConverted.Item.Name := mDisplay.Text;
  AConverted.Item.FilterText := AName;
  AConverted.Item.Conversion := AExpected;
  AConverted.Item.ConvertFrom := AName;
  AConverted.Item.Overloads := nil;
  AConverted.Item.HasParameters := False;
  AConverted.Item.HasTextEdit := True;
  AConverted.Item.TextEdit := TRuleEdit.Create(TTextRange.Create(mStart, FRequest.Position),
    mConverted.Text);
  Result := AddConversionUnits(Self, mConverted.Units, AConverted.Item);
end;

end.
