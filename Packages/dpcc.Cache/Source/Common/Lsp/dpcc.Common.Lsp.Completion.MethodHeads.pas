unit dpcc.Common.Lsp.Completion.MethodHeads;

// Methodenliste im Kopf einer Methodenimplementierung: Nach "procedure TKlasse." im implementation-Teil (auch
// function, constructor, destructor, class procedure …, class operator) kommen die Methoden des Typs aus dieser
// Datei, die zum Schlüsselwort passen – die noch nicht implementierten zuerst in der Reihenfolge der Deklaration,
// danach die schon implementierten. Übernehmen setzt den ganzen Kopf wie in der Deklaration ein
// ("Button1Click(Sender: TObject);", ohne Standardwerte und Direktiven, in einer Zeile), wenn rechts vom Wort
// nichts mehr steht, sonst nur den Namen.
//
// Die Stelle wird an den Token vor dem Cursor erkannt, nicht am Baum: Ein angefangener Kopf ohne Namen oder ohne
// ";" zieht beim Zerlegen die folgenden Rümpfe in sich hinein (sie gälten als nicht implementiert). Für die
// Zuordnung von Deklaration und Rumpf (TClassCompletion.DeclaredMethods) wird der angefangene Kopf deshalb
// ausgeblendet und der Text neu zerlegt; die Positionen der übrigen Zeilen bleiben gleich.
//
// Nicht dabei und wie bisher beantwortet: Typen, die nicht in der Datei stehen, Interfaces, generische Typen und
// Methodenzuordnungen in einer Klasse (procedure IFoo.Bar = Baz). Abstrakte, externe und forward-Methoden fehlen in
// der Liste.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Wie der angefangene Kopf für die Zuordnung der Rümpfe behandelt wird.</summary>
  TMethodHeadPatch = (
    /// <summary>Der Kopf geht hinter dem Wort weiter ("(", ":", ";", "&lt;") oder sein Rumpf folgt: Baum der
    /// Anfrage.</summary>
    None,
    /// <summary>Kopf ohne Fortsetzung: ausblenden (Leerzeichen) und neu zerlegen.</summary>
    Blank,
    /// <summary>Fortsetzung ohne Namen ("procedure TFoo.|(Sender: TObject);"): Platzhalternamen einsetzen und neu
    /// zerlegen.</summary>
    Name);

  /// <summary>Kopf einer Methodenimplementierung am Cursor.</summary>
  TMethodHeadSite = record
    /// <summary>Typ vor dem Punkt, bei verschachtelten Typen mit dem umgebenden ("TAussen.TInnen").</summary>
    TypeName: string;
    /// <summary>procedure, function, constructor, destructor oder operator (klein).</summary>
    Kind: string;
    /// <summary>"class" steht vor dem Schlüsselwort.</summary>
    IsClass: Boolean;
    /// <summary>Anfang des Worts am Cursor; die Cursorstelle, wenn dort kein Wort steht.</summary>
    WordStart: TTextPosition;
    /// <summary>Rechts vom Wort steht in der Zeile nichts mehr: Dann kommt der ganze Kopf.</summary>
    RestEmpty: Boolean;
    Patch: TMethodHeadPatch;
    /// <summary>Offsets (ab 0) im Text: Anfang des Kopfs (class bzw. das Schlüsselwort) und Ende des Worts bzw.
    /// die Cursorstelle.</summary>
    HeadOffset: Integer;
    WordEndOffset: Integer;
  end;

  TCompletionMethodHeads = class
  public
    /// <summary>Steht der Cursor im Kopf einer Methodenimplementierung hinter dem Punkt ("procedure TFoo.|",
    /// "class function TAussen.TInnen.Na|") und ist der Typ ein nicht generischer Typ dieser Datei (Klasse,
    /// Record, Objekt oder Helper)? Nur im implementation-Teil und außerhalb jeder Typdeklaration.</summary>
    class function SiteAt(ARequest: TCompletionRequest; out ASite: TMethodHeadSite): Boolean; static;
    /// <summary>Die Methoden des Typs, die zum Schlüsselwort passen: nicht implementierte zuerst in
    /// Deklarationsfolge (Ordinal ab 1), dann die implementierten (Ordinal 0, Implemented). Ein Rumpf, dessen
    /// Kopf in der Cursorzeile steht, zählt als nicht implementiert. Je Überladung ein Eintrag. False, wenn die
    /// Stelle kein solcher Kopf ist (SiteAt); True auch mit leerer Liste.</summary>
    class function Items(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Common.Pascal.TreeCache,
  dpcc.Common.Index.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Editing.ClassCompletion,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Context;

const
  /// <summary>Typen, deren Methoden einen Rumpf im implementation-Teil haben.</summary>
  cOwnerKinds = [TIndexSymbolKind.ClassType, TIndexSymbolKind.ObjectType, TIndexSymbolKind.RecordType,
    TIndexSymbolKind.HelperType];
  /// <summary>Alle Typen mit Rumpf in der Deklaration; in ihnen steht kein Kopf einer Implementierung.</summary>
  cBodyKinds = cOwnerKinds + [TIndexSymbolKind.InterfaceType];
  /// <summary>Name, mit dem ein Kopf ohne Namen für das Zerlegen vollständig wird.</summary>
  cPlaceholderName = 'dpccMethodHead';
  /// <summary>Ein Kopf hat höchstens so viele Token; ein Kopf ohne ";" liest sonst bis zum Ende der Datei.</summary>
  cMaxTailTokens = 2000;

type
  /// <summary>Kopf einer deklarierten Methode, wie ihn der Rumpf braucht.</summary>
  TDeclaredHead = record
    /// <summary>procedure, function, constructor, destructor oder operator (klein).</summary>
    Kind: string;
    /// <summary>Name wie geschrieben (mit "&amp;", wenn er eines trägt).</summary>
    Name: string;
    /// <summary>Hinter dem Namen bis vor das ";": "(Sender: TObject)" bzw. "(A: Integer): string"; ohne
    /// Kommentare und Standardwerte, in einer Zeile.</summary>
    Tail: string;
    /// <summary>Tail lässt sich so in den Rumpf übernehmen: keine Typparameter (deren Constraints stehen nur in
    /// der Deklaration) und keine Compileranweisung im Kopf.</summary>
    Plain: Boolean;
  end;

  /// <summary>Stand beim Lesen eines Kopfs hinter dem Namen.</summary>
  TTailReader = record
    Depth: Integer;
    Angles: Integer;
    /// <summary>Im Standardwert eines Parameters; er steht nur in der Deklaration.</summary>
    InDefault: Boolean;
    /// <summary>Ende des zuletzt gelesenen Tokens; zwischen zwei Token mit Abstand steht ein Leerzeichen.</summary>
    LastEnd: Integer;
    Gap: Boolean;
    Text: string;
    function Step(const AToken: TPascalToken): Boolean;
    procedure Append(const AToken: TPascalToken; const AText: string);
    procedure Read(const AToken: TPascalToken);
  end;

/// <summary>procedure, function, constructor, destructor oder operator.</summary>
function IsRoutineWord(const AToken: TPascalToken): Boolean;
begin
  Result := IsKeywordIn(AToken, ['procedure', 'function', 'constructor', 'destructor']) or
    ((AToken.Kind = TPascalTokenKind.Identifier) and SameText(AToken.Text, 'operator'));
end;

/// <summary>Steht das Token AIndex im implementation-Teil? Ohne "implementation" davor nur in einer Unit nicht;
/// Programme und Bibliotheken haben keinen interface-Teil.</summary>
function InImplementationPart(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mIndex: Integer;
begin
  for mIndex := AIndex downto 0 do
  begin
    if ATokens[mIndex].IsKeyword('implementation') then
    begin
      Exit(True);
    end;
  end;
  mIndex := NextCode(ATokens, 0);
  Result := not ((mIndex <= High(ATokens)) and ATokens[mIndex].IsKeyword('unit'));
end;

/// <summary>Letztes Token, das vor APosition beginnt (binäre Suche, die Token sind nach Position sortiert); -1
/// ohne.</summary>
function LastTokenBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mLow, mHigh, mMiddle: Integer;
begin
  Result := -1;
  mLow := 0;
  mHigh := High(ATokens);
  while mLow <= mHigh do
  begin
    mMiddle := (mLow + mHigh) div 2;
    if ComparePositions(ATokens[mMiddle].StartPos, APosition) < 0 then
    begin
      Result := mMiddle;
      mLow := mMiddle + 1;
    end
    else
    begin
      mHigh := mMiddle - 1;
    end;
  end;
end;

/// <summary>Token, das genau an APosition beginnt; -1 ohne.</summary>
function TokenStartingAt(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
begin
  Result := LastTokenBefore(ATokens, APosition) + 1;
  if (Result > High(ATokens)) or (ComparePositions(ATokens[Result].StartPos, APosition) <> 0) then
  begin
    Result := -1;
  end;
end;

function IsWordToken(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword];
end;

/// <summary>Wort am Cursor und der Punkt davor. AWord: Token, in dem oder an dessen Ende der Cursor steht (auch
/// ein halbes Schlüsselwort wie "in"), oder der Bezeichner, der am Cursor beginnt; -1 ohne Wort. ANext: erstes
/// Code-Token hinter dem Wort bzw. hinter dem Cursor. False, wenn vor dem Wort kein Punkt steht oder der Cursor
/// in einem Kommentar oder Literal steht.</summary>
function WordAfterDot(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition; out AWord, ADot,
  ANext: Integer): Boolean;
var
  mLast: Integer;
begin
  AWord := -1;
  ADot := -1;
  ANext := -1;
  mLast := LastTokenBefore(ATokens, APosition);
  if mLast < 0 then
  begin
    Exit(False);
  end;
  if IsWordToken(ATokens[mLast]) and (ComparePositions(APosition, ATokens[mLast].EndPos) <= 0) then
  begin
    AWord := mLast;
  end
  else if ComparePositions(APosition, ATokens[mLast].EndPos) < 0 then
  begin
    // Mitten in einem Kommentar, String oder einer Zahl.
    Exit(False);
  end
  else if IsTrivia(ATokens[mLast]) and (ComparePositions(APosition, ATokens[mLast].EndPos) = 0) and
    ATokens[mLast].Text.StartsWith('//') then
  begin
    // Ein Zeilenkommentar reicht bis zum Zeilenende.
    Exit(False);
  end
  else if (mLast < High(ATokens)) and (ATokens[mLast + 1].Kind = TPascalTokenKind.Identifier) and
    (ComparePositions(ATokens[mLast + 1].StartPos, APosition) = 0) then
  begin
    // Cursor direkt vor einem Namen: "procedure TFoo.|Bar;".
    AWord := mLast + 1;
  end;
  if AWord >= 0 then
  begin
    ADot := PreviousCode(ATokens, AWord);
    ANext := NextCode(ATokens, AWord + 1);
  end
  else
  begin
    ADot := PreviousCode(ATokens, mLast + 1);
    ANext := NextCode(ATokens, mLast + 1);
  end;
  Result := (ADot >= 0) and ATokens[ADot].IsSymbol('.');
end;

/// <summary>Namen vor dem Punkt ADot, mit Punkten verbunden ("TAussen.TInnen"); AFirst ist das erste Token der
/// Kette. False ohne Namen und bei Typargumenten (TListe&lt;T&gt;.): Generische Typen bleiben wie bisher.
/// </summary>
function QualifierBefore(const ATokens: TArray<TPascalToken>; ADot: Integer; out AName: string;
  out AFirst: Integer): Boolean;
var
  mIndex: Integer;
begin
  AName := '';
  AFirst := -1;
  mIndex := ADot;
  repeat
    mIndex := PreviousCode(ATokens, mIndex);
    if (mIndex < 0) or (ATokens[mIndex].Kind <> TPascalTokenKind.Identifier) then
    begin
      Exit(False);
    end;
    if AName = '' then
    begin
      AName := CleanName(ATokens[mIndex].Text);
    end
    else
    begin
      AName := CleanName(ATokens[mIndex].Text) + '.' + AName;
    end;
    AFirst := mIndex;
    mIndex := PreviousCode(ATokens, mIndex);
  until (mIndex < 0) or not ATokens[mIndex].IsSymbol('.');
  Result := True;
end;

/// <summary>Schlüsselwort (und "class") vor dem Qualifizierer ab AFirst; AHead ist das erste Token des Kopfs.
/// False ohne Schlüsselwort und wo "procedure" kein Kopf einer Implementierung ist: in einem Prozedurtyp, als
/// anonyme Methode in einem Ausdruck.</summary>
function KeywordBefore(const ATokens: TArray<TPascalToken>; AFirst: Integer; var ASite: TMethodHeadSite;
  out AHead: Integer): Boolean;
var
  mBefore: Integer;
begin
  AHead := PreviousCode(ATokens, AFirst);
  if (AHead < 0) or not IsRoutineWord(ATokens[AHead]) then
  begin
    Exit(False);
  end;
  ASite.Kind := LowerCase(ATokens[AHead].Text);
  mBefore := PreviousCode(ATokens, AHead);
  if (mBefore >= 0) and ATokens[mBefore].IsKeyword('class') then
  begin
    ASite.IsClass := True;
    AHead := mBefore;
    mBefore := PreviousCode(ATokens, AHead);
  end;
  // operator ist nur hinter class ein Schlüsselwort.
  Result := ASite.IsClass or (ASite.Kind <> 'operator');
  if Result and (mBefore >= 0) then
  begin
    Result := not (ATokens[mBefore].IsSymbol('=') or ATokens[mBefore].IsSymbol(':') or
      ATokens[mBefore].IsSymbol(':=') or ATokens[mBefore].IsSymbol('(') or ATokens[mBefore].IsSymbol(',') or
      IsKeywordIn(ATokens[mBefore], ['to', 'of']));
  end;
end;

function TypeNameOf(const ASymbol: TIndexSymbol): string;
begin
  if ASymbol.Container <> '' then
  begin
    Result := ASymbol.Container + '.' + ASymbol.Name;
  end
  else
  begin
    Result := ASymbol.Name;
  end;
end;

function RangeContains(const ARange: TTextRange; const APosition: TTextPosition): Boolean;
begin
  Result := (ComparePositions(ARange.StartPos, APosition) <= 0) and (ComparePositions(APosition, ARange.EndPos) <= 0);
end;

/// <summary>Generisch ist ein Typ mit Typparametern; die kennt der Index nicht immer, dann steht "&lt;" hinter dem
/// Namen (wie in TClassCompletion).</summary>
function IsGenericType(ARequest: TCompletionRequest; const AType: TIndexSymbol): Boolean;
begin
  Result := (AType.TypeParams <> '') or TrimLeft(Copy(ARequest.LineText(AType.SelectionRange.EndPos.Line),
    AType.SelectionRange.EndPos.Character + 1, MaxInt)).StartsWith('<');
end;

/// <summary>Steht der Cursor außerhalb jeder Typdeklaration, und gibt es den nicht generischen Typ ATypeName in
/// der Datei?</summary>
function OwnerInFile(ARequest: TCompletionRequest; const ATypeName: string): Boolean;
var
  mSymbol: TIndexSymbol;
begin
  Result := False;
  for mSymbol in ARequest.UnitIndex.Symbols do
  begin
    if not (mSymbol.Kind in cBodyKinds) then
    begin
      Continue;
    end;
    if RangeContains(mSymbol.Range, ARequest.Position) then
    begin
      Exit(False);
    end;
    if (mSymbol.Kind in cOwnerKinds) and SameText(TypeNameOf(mSymbol), ATypeName) and
      not IsGenericType(ARequest, mSymbol) then
    begin
      Result := True;
    end;
  end;
end;

/// <summary>Geht der Kopf am Token AIndex weiter (Parameter, Ergebnistyp, Typparameter, Ende) oder folgt sein
/// Rumpf?</summary>
function HeadContinues(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(ATokens)) and (ATokens[AIndex].IsSymbol('(') or
    ATokens[AIndex].IsSymbol(':') or ATokens[AIndex].IsSymbol(';') or ATokens[AIndex].IsSymbol('<') or
    IsKeywordIn(ATokens[AIndex], ['begin', 'asm']));
end;

{ TTailReader }

function TTailReader.Step(const AToken: TPascalToken): Boolean;
begin
  // Wie beim Zuordnen der Rümpfe: Der Kopf endet am ersten ";" außerhalb von Klammern und Typparameterlisten.
  Result := False;
  if AToken.IsSymbol('(') or AToken.IsSymbol('[') then
  begin
    Inc(Depth);
  end
  else if AToken.IsSymbol(')') or AToken.IsSymbol(']') then
  begin
    Dec(Depth);
  end
  else if Depth = 0 then
  begin
    if AToken.IsSymbol('<') then
    begin
      Inc(Angles);
    end
    else if (Angles > 0) and AToken.IsSymbol('>') then
    begin
      Dec(Angles);
    end
    else
    begin
      Result := (Angles = 0) and AToken.IsSymbol(';');
    end;
  end;
end;

procedure TTailReader.Append(const AToken: TPascalToken; const AText: string);
begin
  // Ein Leerzeichen, wo im Quelltext Abstand war (auch ein Zeilenumbruch oder ein Kommentar); nie hinter "(" und
  // nie vor ")", ";" und ",".
  if (Text <> '') and (Gap or (AToken.Offset > LastEnd)) and not Text.EndsWith('(') and
    not (AToken.IsSymbol(')') or AToken.IsSymbol(';') or AToken.IsSymbol(',')) then
  begin
    Text := Text + ' ';
  end;
  Text := Text + AText;
end;

procedure TTailReader.Read(const AToken: TPascalToken);
var
  mBefore: Integer;
begin
  mBefore := Depth;
  Step(AToken);
  if InDefault then
  begin
    // Der Standardwert endet am ";" der Parameterliste oder an ihrer ")".
    InDefault := not (((mBefore = 1) and (Depth = 1) and AToken.IsSymbol(';')) or (Depth = 0));
    if InDefault then
    begin
      Exit;
    end;
    Gap := False;
    LastEnd := AToken.Offset;
  end
  else if (mBefore = 1) and (Depth = 1) and (AToken.IsSymbol('=') or AToken.IsSymbol('>=')) then
  begin
    InDefault := True;
    // "A: TFunc<T>= nil": Der Lexer liest ">=" als ein Zeichen.
    if AToken.IsSymbol('>=') then
    begin
      Append(AToken, '>');
    end;
    Exit;
  end;
  Append(AToken, AToken.Text);
  Gap := False;
  LastEnd := AToken.Offset + Length(AToken.Text);
end;

/// <summary>Liest den Kopf der Deklaration ADeclaration aus den Token: Schlüsselwort, Name und was hinter dem Namen
/// bis vor das ";" steht. False, wenn sich der Kopf nicht lesen lässt.</summary>
function ReadDeclaredHead(const ATokens: TArray<TPascalToken>; const ADeclaration: TIndexSymbol;
  out AHead: TDeclaredHead): Boolean;
var
  mName, mWord, mIndex: Integer;
  mReader: TTailReader;
begin
  AHead := Default(TDeclaredHead);
  mName := TokenStartingAt(ATokens, ADeclaration.SelectionRange.StartPos);
  if mName < 0 then
  begin
    Exit(False);
  end;
  mWord := PreviousCode(ATokens, mName);
  if (mWord < 0) or not IsRoutineWord(ATokens[mWord]) then
  begin
    Exit(False);
  end;
  AHead.Kind := LowerCase(ATokens[mWord].Text);
  AHead.Name := ATokens[mName].Text;
  AHead.Plain := True;
  mReader := Default(TTailReader);
  mReader.LastEnd := ATokens[mName].Offset + Length(ATokens[mName].Text);
  mIndex := mName + 1;
  while (mIndex <= High(ATokens)) and (mIndex - mName <= cMaxTailTokens) do
  begin
    if ATokens[mIndex].Kind = TPascalTokenKind.Comment then
    begin
      mReader.Gap := True;
    end
    else if ATokens[mIndex].Kind = TPascalTokenKind.Directive then
    begin
      // Bedingte Übersetzung im Kopf: Welche Teile gelten, ist offen.
      AHead.Plain := False;
      mReader.Gap := True;
    end
    else
    begin
      if (mReader.Depth = 0) and (mReader.Angles = 0) and ATokens[mIndex].IsSymbol(';') then
      begin
        AHead.Tail := mReader.Text;
        Exit(True);
      end;
      if (mIndex = mName + 1) and ATokens[mIndex].IsSymbol('<') then
      begin
        AHead.Plain := False;
      end;
      mReader.Read(ATokens[mIndex]);
    end;
    Inc(mIndex);
  end;
  Result := False;
end;

/// <summary>Eintrag für die deklarierte Methode AMethod; eingesetzt wird der Kopf, sonst der Name.</summary>
function HeadItem(ARequest: TCompletionRequest; const ASite: TMethodHeadSite; const AMethod: TDeclaredMethod;
  const AHead: TDeclaredHead): TCompletionItem;
var
  mText: string;
begin
  Result := Default(TCompletionItem);
  Result.Name := AMethod.Declaration.Name;
  Result.Kind := CompletionKindOf(AMethod.Declaration.Kind);
  Result.Detail := AHead.Tail;
  Result.Container := AMethod.TypeName;
  Result.SourceFile := ARequest.FileName;
  Result.SourcePosition := AMethod.Declaration.SelectionRange.StartPos;
  Result.HasParameters := AMethod.Declaration.MaxArgs > 0;
  Result.Deprecated := AMethod.Declaration.HasDirective('deprecated');
  mText := AHead.Name;
  if ASite.RestEmpty and AHead.Plain then
  begin
    mText := mText + AHead.Tail + ';';
  end;
  Result.HasTextEdit := True;
  Result.TextEdit := TRuleEdit.Create(TTextRange.Create(ASite.WordStart, ARequest.Position), mText);
end;

/// <summary>Einträge zu den Methoden des Typs aus ATree und AText (der Text der Anfrage, bei ausgeblendetem Kopf
/// der geänderte), die zum Schlüsselwort passen.</summary>
function MethodItems(ARequest: TCompletionRequest; const ASite: TMethodHeadSite; ATree: TSyntaxTree;
  const AText: string): TArray<TCompletionItem>;
var
  mMethods: TArray<TDeclaredMethod>;
  mTokens: TArray<TPascalToken>;
  mItems: TArray<TCompletionItem>;
  mHead: TDeclaredHead;
  mIndex, mCount, mOpen, mNext: Integer;
begin
  mMethods := TClassCompletion.DeclaredMethods(ATree, AText);
  mTokens := ATree.Tokens;
  // Einmal anlegen statt je Eintrag anhängen: Eine Formular-Unit hat leicht einige hundert Methoden.
  mItems := nil;
  SetLength(mItems, Length(mMethods));
  mCount := 0;
  mOpen := 0;
  for mIndex := 0 to High(mMethods) do
  begin
    if not SameText(mMethods[mIndex].TypeName, ASite.TypeName) or
      not ReadDeclaredHead(mTokens, mMethods[mIndex].Declaration, mHead) or (mHead.Kind <> ASite.Kind) or
      (mMethods[mIndex].Declaration.HasDirective('class') <> ASite.IsClass) then
    begin
      Continue;
    end;
    mItems[mCount] := HeadItem(ARequest, ASite, mMethods[mIndex], mHead);
    // Der Rumpf, dessen Kopf gerade bearbeitet wird, zählt nicht: Sein Name soll oben stehen.
    mItems[mCount].Implemented := mMethods[mIndex].HasBody and
      (mMethods[mIndex].Body.SelectionRange.StartPos.Line <> ARequest.Position.Line);
    if not mItems[mCount].Implemented then
    begin
      Inc(mOpen);
      mItems[mCount].Ordinal := mOpen;
    end;
    Inc(mCount);
  end;
  // Nicht implementierte zuerst, beide Gruppen in Deklarationsfolge.
  Result := nil;
  SetLength(Result, mCount);
  mNext := 0;
  for mIndex := 0 to mCount - 1 do
  begin
    if not mItems[mIndex].Implemented then
    begin
      Result[mNext] := mItems[mIndex];
      Inc(mNext);
    end;
  end;
  for mIndex := 0 to mCount - 1 do
  begin
    if mItems[mIndex].Implemented then
    begin
      Result[mNext] := mItems[mIndex];
      Inc(mNext);
    end;
  end;
end;

/// <summary>Text der Anfrage mit ausgeblendetem bzw. vervollständigtem Kopf (ASite.Patch); die Zeilen und alle
/// Spalten außerhalb der Cursorzeile bleiben, wo sie sind.</summary>
function PatchedText(ARequest: TCompletionRequest; const ASite: TMethodHeadSite): string;
var
  mIndex: Integer;
begin
  Result := ARequest.Text;
  if ASite.Patch = TMethodHeadPatch.Name then
  begin
    Insert(cPlaceholderName, Result, ASite.WordEndOffset + 1);
    Exit;
  end;
  UniqueString(Result);
  for mIndex := ASite.HeadOffset + 1 to ASite.WordEndOffset do
  begin
    if (mIndex <= Length(Result)) and not CharInSet(Result[mIndex], [#13, #10]) then
    begin
      Result[mIndex] := ' ';
    end;
  end;
end;

{ TCompletionMethodHeads }

class function TCompletionMethodHeads.SiteAt(ARequest: TCompletionRequest; out ASite: TMethodHeadSite): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mWord, mDot, mNext, mFirst, mHead: Integer;
  mLine: string;
  mWordEnd: TTextPosition;
begin
  ASite := Default(TMethodHeadSite);
  if ARequest.Tree = nil then
  begin
    Exit(False);
  end;
  mTokens := ARequest.Tree.Tokens;
  Result := WordAfterDot(mTokens, ARequest.Position, mWord, mDot, mNext) and
    QualifierBefore(mTokens, mDot, ASite.TypeName, mFirst) and KeywordBefore(mTokens, mFirst, ASite, mHead) and
    InImplementationPart(mTokens, mHead) and OwnerInFile(ARequest, ASite.TypeName);
  if not Result then
  begin
    Exit;
  end;
  ASite.HeadOffset := mTokens[mHead].Offset;
  if mWord >= 0 then
  begin
    ASite.WordStart := mTokens[mWord].StartPos;
    mWordEnd := mTokens[mWord].EndPos;
    ASite.WordEndOffset := mTokens[mWord].Offset + Length(mTokens[mWord].Text);
  end
  else
  begin
    ASite.WordStart := ARequest.Position;
    mWordEnd := ARequest.Position;
    ASite.WordEndOffset := ARequest.OffsetAt(ARequest.Position);
  end;
  mLine := ARequest.LineText(mWordEnd.Line);
  ASite.RestEmpty := Trim(Copy(mLine, mWordEnd.Character + 1, MaxInt)) = '';
  if not HeadContinues(mTokens, mNext) then
  begin
    ASite.Patch := TMethodHeadPatch.Blank;
  end
  else if mWord < 0 then
  begin
    ASite.Patch := TMethodHeadPatch.Name;
  end;
end;

class function TCompletionMethodHeads.Items(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean;
var
  mSite: TMethodHeadSite;
  mText: string;
  mTree: TSyntaxTree;
begin
  AItems := Default(TCompletionItems);
  Result := SiteAt(ARequest, mSite);
  if not Result then
  begin
    Exit;
  end;
  if mSite.Patch = TMethodHeadPatch.None then
  begin
    AItems.Items := MethodItems(ARequest, mSite, ARequest.Tree, ARequest.Text);
    Exit;
  end;
  mText := PatchedText(ARequest, mSite);
  mTree := TSyntaxTreeCache.Parse(mText);
  try
    AItems.Items := MethodItems(ARequest, mSite, mTree, mText);
  finally
    mTree.Free;
  end;
end;

end.
