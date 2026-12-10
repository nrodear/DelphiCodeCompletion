unit dpcc.Common.Lsp.Completion.Context;

// Was an der Cursorstelle vervollständigt wird (#31, #188, #450, #465, #483) und welcher Typ dort erwartet
// wird (#417, #468). Aus dpcc.Common.Lsp.Completion herausgelöst; die Fälle der Vervollständigung bauen
// darauf auf. Für die Schlüsselwörter (#31) unterscheidet der Kontext neben der Stelle (Anweisung, Deklaration,
// Klassenrumpf) auch den Anfang einer Anweisung, den Klassenkopf, den Platz hinter einem Routinenkopf und die
// property-Deklaration (TCompletionSpot); erkannt an den Token vor dem Cursor, die Art des Typs aus dem Baum.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest;

type
  TCompletionContexts = class
  public
    /// <summary>Was an APosition vervollständigt wird.</summary>
    class function Analyze(ATree: TSyntaxTree; const APosition: TTextPosition): TCompletionContext; static;
    /// <summary>Erwarteter Typ an APosition (#417): Typ des aktiven Parameters im innersten Aufruf, sonst der
    /// linken Seite einer Zuweisung (auch Result); '' wenn unbekannt.</summary>
    class function ExpectedType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
      const APosition: TTextPosition): string; static;
    /// <summary>Wie ExpectedType, bei Zuweisungen aber samt Typargumenten der linken Seite (TProc&lt;string&gt;
    /// statt TProc, #468). ExpectedType bleibt ohne, weil die Gruppierung nach Fits mit den Typnamen der
    /// Kandidaten ohne Typargumente vergleicht.</summary>
    class function ExpectedFullType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
      const APosition: TTextPosition): string; static;
    /// <summary>Beginnt an APosition die rechte Seite einer Zuweisung ("Ziel := |", "Ziel := Anf|", auch vor einer
    /// Kette "Ziel := A.B.Anf|")? ANames ist dann die Kette links vom ":=" (['Ziel'], ['Self', 'FZiel']); nil, wenn
    /// dort kein Name steht ("A[I] := "). False hinter einem Operator oder einer Klammer ("Ziel := not |").
    /// </summary>
    class function AssignmentTarget(ATree: TSyntaxTree; const APosition: TTextPosition;
      out ANames: TArray<string>): Boolean; static;
    /// <summary>Schlüsselwörter für APlace (#31), klein geschrieben.</summary>
    class function Keywords(APlace: TCompletionPlace): TArray<string>; overload; static;
    /// <summary>Wie oben mit der genaueren Stelle ASpot: am Anfang einer Anweisung, im Klassenkopf und hinter
    /// einem Routinenkopf zusätzlich die dort gültigen Wörter, in einer property-Deklaration nur deren Wörter.
    /// Jedes Wort einmal.</summary>
    class function Keywords(APlace: TCompletionPlace; ASpot: TCompletionSpot): TArray<string>; overload; static;
    /// <summary>Sind an ASpot nur Wörter gültig (Klassenkopf, hinter einem Routinenkopf, in einer
    /// property-Deklaration an der Stelle eines ihrer Wörter)? Dann gehören weder Bezeichner noch Einträge aus
    /// nicht eingebundenen Units in die Liste; der Beginn der nächsten Deklaration steht unter den Wörtern.</summary>
    class function OnlyKeywords(ASpot: TCompletionSpot): Boolean; static;
  end;

/// <summary>Negativ, wenn A vor B liegt, 0 bei Gleichheit, sonst positiv.</summary>
function ComparePositions(const A, B: TTextPosition): Integer;
/// <summary>Name ohne führendes &amp;.</summary>
function CleanName(const AText: string): string;
/// <summary>Index des Tokens vor AIndex ohne Kommentare und Direktiven; -1 am Anfang.</summary>
function PreviousIndex(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
/// <summary>Index der öffnenden Klammer zu ")" an AIndex; -1, wenn sie fehlt.</summary>
function OpeningParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
/// <summary>Steht das Token AIndex in einer uses-, contains- oder requires-Klausel?</summary>
function InUsesClause(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Index.Contract,
  dpcc.Common.Pascal.DirectiveNames,
  dpcc.Common.Editing.InterfaceStubs,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.CompletionEnums,
  dpcc.Common.Lsp.CompletionGenerics,
  dpcc.Common.Lsp.CompletionAttributes,
  dpcc.Common.Lsp.CompletionExceptions,
  dpcc.Common.Lsp.Completion.RecordConsts,
  dpcc.Common.Pascal.TokenCursor;

const
  // Schlüsselwörter je Stelle (#31). In Anweisungen auch procedure und function (anonyme Methoden in Ausdrücken).
  cStatementKeywords: array[0..36] of string = ('begin', 'end', 'if', 'then', 'else', 'case', 'of', 'for', 'to',
    'downto', 'do', 'while', 'repeat', 'until', 'try', 'except', 'finally', 'on', 'raise', 'with', 'inherited',
    'var', 'const', 'nil', 'not', 'and', 'or', 'xor', 'div', 'mod', 'shl', 'shr', 'in', 'is', 'as', 'procedure',
    'function');
  cDeclarationKeywords: array[0..18] of string = ('procedure', 'function', 'constructor', 'destructor', 'var',
    'const', 'type', 'begin', 'end', 'class', 'record', 'uses', 'implementation', 'initialization', 'finalization',
    'resourcestring', 'threadvar', 'label', 'exports');
  // Die Direktiven der Methoden stehen nur noch hinter einem Methodenkopf; override bleibt auch am Anfang eines
  // Mitglieds, weil "override " dort die überschreibbaren Methoden anbietet (#443).
  cClassBodyKeywords: array[0..16] of string = ('procedure', 'function', 'constructor', 'destructor', 'property',
    'private', 'protected', 'public', 'published', 'strict', 'class', 'var', 'const', 'type', 'end', 'case',
    'override');
  /// <summary>Zweistellige Operatoren als Wort: Sie können hinter jedem fertigen Operanden folgen (LeadWords).
  /// </summary>
  cOperatorWords: array[0..9] of string = ('and', 'or', 'xor', 'div', 'mod', 'shl', 'shr', 'in', 'is', 'as');
  /// <summary>Hier endet die Suche rückwärts nach dem Kopf einer Anweisung (LeadWords): Davor beginnt sie.
  /// </summary>
  cStatementBounds: array[0..10] of string = ('begin', 'end', 'then', 'else', 'do', 'of', 'repeat', 'until', 'try',
    'finally', 'except');
  /// <summary>Nur am Anfang einer Anweisung, nicht mitten in einem Ausdruck.</summary>
  cStatementStartKeywords: array[0..1] of string = ('goto', 'asm');
  /// <summary>Im Klassenkopf "TFoo = class |" vor "(" bzw. dem Rumpf; final gibt es dort in Delphi nicht.</summary>
  cClassHeadKeywords: array[0..1] of string = ('sealed', 'abstract');
  // Direktiven hinter einem Routinenkopf: Aufrufkonventionen und Hinweise gelten überall außer in dispinterface.
  cConventionKeywords: array[0..4] of string = ('register', 'pascal', 'cdecl', 'stdcall', 'safecall');
  cHintKeywords: array[0..3] of string = ('deprecated', 'platform', 'experimental', 'library');
  cClassMethodKeywords: array[0..9] of string = ('overload', 'inline', 'virtual', 'dynamic', 'override', 'abstract',
    'reintroduce', 'final', 'static', 'message');
  cRecordMethodKeywords: array[0..2] of string = ('overload', 'inline', 'static');
  cInterfaceMethodKeywords: array[0..0] of string = ('overload');
  cDispMethodKeywords: array[0..0] of string = ('dispid');
  /// <summary>Routinen außerhalb von Typen; im implementation-Teil dazu cImplementationRoutineKeywords.</summary>
  cRoutineKeywords: array[0..3] of string = ('overload', 'inline', 'external', 'varargs');
  cImplementationRoutineKeywords: array[0..1] of string = ('forward', 'assembler');
  // Wörter einer property-Deklaration; stored, nodefault und implements nur in Klassen.
  cClassPropertyKeywords: array[0..6] of string = ('read', 'write', 'index', 'default', 'nodefault', 'stored',
    'implements');
  cOtherPropertyKeywords: array[0..3] of string = ('read', 'write', 'index', 'default');
  cDispPropertyKeywords: array[0..2] of string = ('readonly', 'writeonly', 'dispid');
  /// <summary>Hinter diesen Wörtern einer property-Deklaration folgt ein Name oder Wert, kein weiteres Wort.
  /// </summary>
  cPropertyValueWords: array[0..6] of string = ('read', 'write', 'index', 'default', 'stored', 'implements',
    'dispid');
  /// <summary>Hier endet die Suche rückwärts nach einem Routinenkopf bzw. nach property ohne Treffer.</summary>
  cDeclarationStops: array[0..20] of string = ('begin', 'end', 'class', 'record', 'object', 'interface',
    'dispinterface', 'implementation', 'unit', 'program', 'uses', 'type', 'var', 'const', 'threadvar',
    'resourcestring', 'label', 'exports', 'property', 'initialization', 'finalization');
  /// <summary>Typknoten, deren Rumpf als Klassenrumpf gilt.</summary>
  cTypeBodyKinds = [TSyntaxKind.ClassType, TSyntaxKind.ObjectType, TSyntaxKind.RecordType,
    TSyntaxKind.InterfaceType, TSyntaxKind.HelperType];
  /// <summary>Ergebnis von AssignmentBefore, wenn die Kette vor dem Cursor kein Bezeichner ist.</summary>
  cBrokenChain = -2;

function ComparePositions(const A, B: TTextPosition): Integer;
begin
  if A.Line <> B.Line then
  begin
    Result := A.Line - B.Line;
  end
  else
  begin
    Result := A.Character - B.Character;
  end;
end;

function CleanName(const AText: string): string;
begin
  if (AText <> '') and (AText[1] = '&') then
  begin
    Result := Copy(AText, 2, MaxInt);
  end
  else
  begin
    Result := AText;
  end;
end;

function PreviousIndex(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex - 1;
  while (Result >= 0) and IsTrivia(ATokens[Result]) do
  begin
    Dec(Result);
  end;
end;

function OpeningParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
var
  mDepth: Integer;
begin
  mDepth := 0;
  Result := AIndex;
  while Result >= 0 do
  begin
    if ATokens[Result].IsSymbol(')') then
    begin
      Inc(mDepth);
    end
    else if ATokens[Result].IsSymbol('(') then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Exit;
      end;
    end
    else if ATokens[Result].IsSymbol(';') or ATokens[Result].IsKeyword('begin') then
    begin
      Break;
    end;
    Dec(Result);
  end;
  Result := -1;
end;

function InUsesClause(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mToken: TPascalToken;
begin
  // Rückwärts über Unit-Namen, Punkte, Kommas und "in 'Datei'" bis zum uses.
  while AIndex >= 0 do
  begin
    mToken := ATokens[AIndex];
    if mToken.IsKeyword('uses') or mToken.IsKeyword('contains') or mToken.IsKeyword('requires') then
    begin
      Exit(True);
    end;
    if not ((mToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.StringLiteral]) or
      mToken.IsSymbol('.') or mToken.IsSymbol(',') or mToken.IsKeyword('in') or IsTrivia(mToken)) then
    begin
      Exit(False);
    end;
    Dec(AIndex);
  end;
  Result := False;
end;

/// <summary>Letztes Token, das vor APosition beginnt; -1 ohne.</summary>
function LastTokenBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to High(ATokens) do
  begin
    if ComparePositions(ATokens[mIndex].StartPos, APosition) >= 0 then
    begin
      Break;
    end;
    Result := mIndex;
  end;
end;

/// <summary>Prägender Knoten an AOffset (#31): innerster Knoten, dann nach außen der erste Typrumpf
/// (cTypeBodyKinds) oder die erste Anweisung; nil, wenn keiner (Deklaration).</summary>
function PlaceNodeAt(ARoot: TSyntaxNode; AOffset: Integer): TSyntaxNode;
var
  mNode, mChild: TSyntaxNode;
  mIndex: Integer;
  mFound: Boolean;
begin
  Result := nil;
  if ARoot = nil then
  begin
    Exit;
  end;
  mNode := ARoot;
  repeat
    mFound := False;
    for mIndex := 0 to mNode.ChildCount - 1 do
    begin
      mChild := mNode[mIndex];
      if (mChild.StartOffset <= AOffset) and (AOffset <= mChild.EndOffset) then
      begin
        mNode := mChild;
        mFound := True;
        Break;
      end;
    end;
  until not mFound;
  while mNode <> nil do
  begin
    if (mNode.Kind in cTypeBodyKinds) or (mNode.Kind in [TSyntaxKind.Block .. TSyntaxKind.EmptyStatement]) then
    begin
      Exit(mNode);
    end;
    mNode := mNode.Parent;
  end;
end;

/// <summary>Anweisung, Deklaration oder Klassenrumpf an AOffset (#31), nach PlaceNodeAt.</summary>
function PlaceAt(ARoot: TSyntaxNode; AOffset: Integer): TCompletionPlace;
var
  mNode: TSyntaxNode;
begin
  if ARoot = nil then
  begin
    Exit(TCompletionPlace.Unknown);
  end;
  mNode := PlaceNodeAt(ARoot, AOffset);
  if mNode = nil then
  begin
    Result := TCompletionPlace.Declaration;
  end
  else if mNode.Kind in cTypeBodyKinds then
  begin
    Result := TCompletionPlace.ClassBody;
  end
  else
  begin
    Result := TCompletionPlace.Statement;
  end;
end;

/// <summary>"is", "as" oder "is not" an ALast.</summary>
function IsTypeOperator(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
var
  mBefore: Integer;
begin
  Result := ATokens[ALast].IsKeyword('is') or ATokens[ALast].IsKeyword('as');
  if not Result and ATokens[ALast].IsKeyword('not') then
  begin
    mBefore := PreviousIndex(ATokens, ALast);
    Result := (mBefore >= 0) and ATokens[mBefore].IsKeyword('is');
  end;
end;

/// <summary>":" an ALast leitet einen Typ ein: in Deklarationen immer außer hinter einem Feldnamen in der Klammer
/// einer Record-Konstanten ("= (X: |", dort beginnt ein Wert), in Anweisungen nur bei inline var/const und "on E:".
/// </summary>
function ColonTypePosition(const ATokens: TArray<TPascalToken>; ALast: Integer; APlace: TCompletionPlace): Boolean;
var
  mIndex, mBefore: Integer;
begin
  if APlace <> TCompletionPlace.Statement then
  begin
    Exit(not TCompletionRecordConsts.IsValueColon(ATokens, ALast));
  end;
  // var A, B: | bzw. on E: |
  Result := False;
  mIndex := PreviousIndex(ATokens, ALast);
  while (mIndex >= 0) and not Result and ((ATokens[mIndex].Kind = TPascalTokenKind.Identifier) or
    ATokens[mIndex].IsSymbol(',')) do
  begin
    mBefore := PreviousIndex(ATokens, mIndex);
    Result := SameText(ATokens[mIndex].Text, 'on') and (mBefore >= 0) and not ATokens[mBefore].IsSymbol('.');
    mIndex := mBefore;
  end;
  Result := Result or (mIndex >= 0) and (ATokens[mIndex].IsKeyword('var') or ATokens[mIndex].IsKeyword('const'));
end;

/// <summary>In der Vorfahrenliste: TFoo = class(TBasis, IFoo, |</summary>
function AncestorListPosition(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
var
  mIndex, mBefore: Integer;
begin
  mIndex := ALast;
  while (mIndex >= 0) and ((ATokens[mIndex].Kind = TPascalTokenKind.Identifier) or ATokens[mIndex].IsSymbol(',') or
    ATokens[mIndex].IsSymbol('.')) do
  begin
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
  if (mIndex < 0) or not ATokens[mIndex].IsSymbol('(') then
  begin
    Exit(False);
  end;
  mBefore := PreviousIndex(ATokens, mIndex);
  Result := (mBefore >= 0) and (ATokens[mBefore].IsKeyword('class') or ATokens[mBefore].IsKeyword('interface') or
    ATokens[mBefore].IsKeyword('object') or ATokens[mBefore].IsKeyword('dispinterface'));
end;

/// <summary>An dieser Stelle kann nur ein Typ stehen (#31): nach "is", "is not", "as", in der Vorfahrenliste
/// "class(…" und nach ":" in Deklarationen (in Anweisungen nur bei inline var/const und "on E:").
/// AKeywords: auch string, array … anbieten (nur nach ":").</summary>
function TypePosition(const ATokens: TArray<TPascalToken>; ALast: Integer; APlace: TCompletionPlace;
  out AKeywords: Boolean): Boolean;
begin
  AKeywords := False;
  if ALast < 0 then
  begin
    Result := False;
  end
  else if ATokens[ALast].IsSymbol(':') then
  begin
    Result := ColonTypePosition(ATokens, ALast, APlace);
    AKeywords := Result;
  end
  else
  begin
    Result := IsTypeOperator(ATokens, ALast) or AncestorListPosition(ATokens, ALast);
  end;
end;

/// <summary>"TFoo&lt;|&gt;": Der Lexer liest "&lt;&gt;" als ein Token; Typargument wie nach "TFoo&lt;" (#450).
/// </summary>
function DiamondContext(ATree: TSyntaxTree; ALast: Integer; const APosition: TTextPosition;
  var AContext: TCompletionContext): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mBefore: Integer;
begin
  mTokens := ATree.Tokens;
  mBefore := PreviousIndex(mTokens, ALast);
  Result := mTokens[ALast].IsSymbol('<>') and (APosition.Character = mTokens[ALast].StartPos.Character + 1) and
    (mBefore >= 0) and (mTokens[mBefore].Kind = TPascalTokenKind.Identifier);
  if Result then
  begin
    AContext.Kind := TCompletionContextKind.Scope;
    AContext.Offset := mTokens[ALast].Offset + 1;
    AContext.Place := PlaceAt(ATree.Root, AContext.Offset);
    AContext.Generic := True;
    AContext.GenericOwnerPos := mTokens[mBefore].StartPos;
    AContext.GenericParam := 0;
  end;
end;

/// <summary>Angefangener Name bis zum Cursor; auch ein halbes Schlüsselwort wie "beg" gilt als Anfang.</summary>
function PrefixOf(const AToken: TPascalToken; const APosition: TTextPosition): string;
begin
  Result := Copy(AToken.Text, 1, APosition.Character - AToken.StartPos.Character);
  if AToken.Kind = TPascalTokenKind.Identifier then
  begin
    Result := CleanName(Result);
  end;
end;

/// <summary>Liest das Token ALast am Cursor: angefangener Name, Kommentar, mitten in einem Token. False, wenn die
/// Antwort damit feststeht (nichts anbieten bzw. Typargument in "&lt;&gt;").</summary>
function ReadAtCursor(ATree: TSyntaxTree; const APosition: TTextPosition; var ALast: Integer;
  var AContext: TCompletionContext): Boolean;
var
  mToken: TPascalToken;
begin
  mToken := ATree.Tokens[ALast];
  AContext.Offset := mToken.Offset + Length(mToken.Text);
  if ComparePositions(APosition, mToken.EndPos) < 0 then
  begin
    // Cursor mitten in einem Token: in Kommentaren, Strings und Zahlen nichts anbieten. Mitten in einem
    // Schlüsselwort gilt wie bei Bezeichnern der Teil links als Präfix ("str|ing" nach ":" bietet string an).
    if DiamondContext(ATree, ALast, APosition, AContext) or
      not (mToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) then
    begin
      Exit(False);
    end;
  end;
  Result := True;
  if (mToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) and
    (ComparePositions(APosition, mToken.EndPos) <= 0) then
  begin
    AContext.Prefix := PrefixOf(mToken, APosition);
    // Look-ahead: Mitten im Wort zählt das ganze Wort; am Wortende bleibt es leer.
    if ComparePositions(APosition, mToken.EndPos) < 0 then
    begin
      AContext.WholeWord := PrefixOf(mToken, mToken.EndPos);
    end;
    AContext.Offset := mToken.Offset;
    ALast := PreviousIndex(ATree.Tokens, ALast);
  end
  else if IsTrivia(mToken) then
  begin
    // Zeilenkommentar reicht bis zum Zeilenende.
    Result := not ((ComparePositions(APosition, mToken.EndPos) <= 0) and mToken.Text.StartsWith('//'));
    ALast := PreviousIndex(ATree.Tokens, ALast + 1);
  end;
end;

/// <summary>Bezeichner vor der Klammer, die zu ")" an AIndex gehört; -1, wenn es keinen gibt.</summary>
function CallBefore(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := OpeningParen(ATokens, AIndex);
  if Result >= 0 then
  begin
    Result := PreviousIndex(ATokens, Result);
  end;
  if (Result >= 0) and (ATokens[Result].Kind <> TPascalTokenKind.Identifier) then
  begin
    Result := -1;
  end;
end;

/// <summary>Kann AToken das Ende eines Ausdrucks vor einem Punkt sein, der kein Name ist (L3): ], ^, ) einer
/// Klammer, &gt; von Typargumenten, Literale.</summary>
function IsReceiverEnd(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(']') or AToken.IsSymbol('^') or AToken.IsSymbol('>') or AToken.IsSymbol(')') or
    (AToken.Kind in [TPascalTokenKind.Number, TPascalTokenKind.StringLiteral, TPascalTokenKind.CharLiteral]);
end;

/// <summary>Index der öffnenden Klammer AOpen zur schließenden an AIndex; -1 ohne.</summary>
function MatchingOpener(const ATokens: TArray<TPascalToken>; AIndex: Integer; const AOpen, AClose: string): Integer;
var
  mDepth: Integer;
begin
  mDepth := 0;
  Result := AIndex;
  while Result >= 0 do
  begin
    if ATokens[Result].IsSymbol(AClose) then
    begin
      Inc(mDepth);
    end
    else if ATokens[Result].IsSymbol(AOpen) then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Exit;
      end;
    end
    else if ATokens[Result].IsSymbol(';') or ATokens[Result].IsKeyword('begin') then
    begin
      Break;
    end;
    Result := PreviousIndex(ATokens, Result);
  end;
  Result := -1;
end;

/// <summary>Erstes Token des Ausdrucks, der an AIndex endet (L3), über Klammern, Namen, Punkte und ^; für den Text
/// der Kette (ChainStart).</summary>
function ExpressionStart(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
var
  mIndex, mOpen: Integer;
begin
  Result := AIndex;
  mIndex := AIndex;
  while mIndex >= 0 do
  begin
    mOpen := -1;
    if ATokens[mIndex].IsSymbol(')') then
    begin
      mOpen := MatchingOpener(ATokens, mIndex, '(', ')');
    end
    else if ATokens[mIndex].IsSymbol(']') then
    begin
      mOpen := MatchingOpener(ATokens, mIndex, '[', ']');
    end
    else if ATokens[mIndex].IsSymbol('>') then
    begin
      mOpen := MatchingOpener(ATokens, mIndex, '<', '>');
    end
    else if ATokens[mIndex].IsSymbol('^') then
    begin
      mOpen := mIndex;
    end
    else if ATokens[mIndex].Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Number,
      TPascalTokenKind.StringLiteral, TPascalTokenKind.CharLiteral] then
    begin
      Result := mIndex;
      mIndex := PreviousIndex(ATokens, mIndex);
      if (mIndex < 0) or not ATokens[mIndex].IsSymbol('.') then
      begin
        Exit;
      end;
      mIndex := PreviousIndex(ATokens, mIndex);
      Continue;
    end;
    if mOpen < 0 then
    begin
      Exit;
    end;
    Result := mOpen;
    mIndex := PreviousIndex(ATokens, mOpen);
    if (mIndex < 0) or not (IsReceiverEnd(ATokens[mIndex]) or
      (ATokens[mIndex].Kind = TPascalTokenKind.Identifier)) then
    begin
      Exit;
    end;
  end;
end;

/// <summary>Merkt den Ausdruck, der an AIndex endet, als Empfänger der Namen ANames (L3).</summary>
procedure MarkReceiver(const ATokens: TArray<TPascalToken>; AIndex: Integer; const ANames: TArray<string>;
  var AContext: TCompletionContext);
begin
  AContext.HasReceiver := True;
  AContext.ReceiverEnd := ATokens[AIndex].Offset + Length(ATokens[AIndex].Text);
  AContext.ReceiverNames := ANames;
end;

/// <summary>Vor den Namen ANames steht ein Ausdruck, der an AIndex endet und kein Name ist (L3): Liste[i].,
/// (X as T)., P^., 'abc'.; die Kette taugt dann nicht als Rückfall.</summary>
function SetReceiver(const ATokens: TArray<TPascalToken>; AIndex: Integer; var ANames: TArray<string>;
  var AContext: TCompletionContext): Boolean;
begin
  if not AContext.HasReceiver then
  begin
    MarkReceiver(ATokens, AIndex, ANames, AContext);
  end;
  ANames := nil;
  AContext.ChainStart := ATokens[ExpressionStart(ATokens, AIndex)].StartPos;
  Result := True;
end;

/// <summary>Kette vor dem Punkt an ALast ("A.B(1)."); vor einem Ausdruck (Liste[i]., (X as T)., P^., 'abc'.)
/// dessen Ende als Empfänger (L3). False, wenn davor nichts Auflösbares steht.</summary>
function ChainNames(const ATokens: TArray<TPascalToken>; ALast: Integer; var AContext: TCompletionContext;
  out ANames: TArray<string>): Boolean;
var
  mIndex, mCall: Integer;
begin
  ANames := nil;
  mIndex := PreviousIndex(ATokens, ALast);
  while mIndex >= 0 do
  begin
    // Foo(1). oder TFoo(X).: Klammern überspringen, das Glied davor ist ein Aufruf bzw. eine Typumwandlung (#188).
    if ATokens[mIndex].IsSymbol(')') then
    begin
      mCall := CallBefore(ATokens, mIndex);
      if mCall < 0 then
      begin
        // (Sender as TFoo). (L3)
        Exit(SetReceiver(ATokens, mIndex, ANames, AContext));
      end;
      // Der letzte Aufruf ist Empfänger (L3): Überladung, Prozedurtypen, generische Routinen über den Baum. Die
      // Namen bleiben als Rückfall und für die Postfix-Vorlagen.
      if not AContext.HasReceiver then
      begin
        MarkReceiver(ATokens, mIndex, ANames, AContext);
      end;
      AContext.Called := AContext.Called or (ANames = nil);
      mIndex := mCall;
    end
    else if IsReceiverEnd(ATokens[mIndex]) then
    begin
      // Liste[i]., P^., TListe<T>., 'abc'., 42. (L3)
      Exit(SetReceiver(ATokens, mIndex, ANames, AContext));
    end;
    if ATokens[mIndex].Kind <> TPascalTokenKind.Identifier then
    begin
      Break;
    end;
    ANames := [CleanName(ATokens[mIndex].Text)] + ANames;
    AContext.ChainStart := ATokens[mIndex].StartPos;
    mIndex := PreviousIndex(ATokens, mIndex);
    if (mIndex < 0) or not ATokens[mIndex].IsSymbol('.') then
    begin
      Break;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
  Result := (ANames <> nil) and not ((mIndex >= 0) and ATokens[mIndex].IsSymbol('.'));
end;

/// <summary>Nach "Kette.": Mitglieder, in uses der Rest des Unit-Namens.</summary>
procedure SetMember(const ATokens: TArray<TPascalToken>; ALast: Integer; const ANames: TArray<string>;
  var AContext: TCompletionContext);
begin
  if InUsesClause(ATokens, ALast) then
  begin
    // uses System.Sys…: der Anfang gehört zum Unit-Namen.
    AContext.Kind := TCompletionContextKind.UsesClause;
    AContext.Prefix := string.Join('.', ANames) + '.' + AContext.Prefix;
  end
  else
  begin
    AContext.Kind := TCompletionContextKind.Member;
    AContext.Names := ANames;
    AContext.Offset := ATokens[ALast].Offset;
    AContext.DotPos := ATokens[ALast].StartPos;
  end;
end;

/// <summary>Ist AToken ein Bezeichner oder Schlüsselwort aus AWords (ohne Groß-/Kleinschreibung)?</summary>
function WordIn(const AToken: TPascalToken; const AWords: array of string): Boolean;
var
  mWord: string;
begin
  Result := False;
  if not (AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) then
  begin
    Exit;
  end;
  for mWord in AWords do
  begin
    if SameText(AToken.Text, mWord) then
    begin
      Exit(True);
    end;
  end;
end;

/// <summary>Beginnt hinter ALast eine Anweisung (#31): nach ";", begin, then, else, do, repeat, try, finally,
/// except und nach dem ":" einer case- oder Sprungmarke. Sonst steht der Cursor mitten in einem Ausdruck.
/// </summary>
function StatementStartAt(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
begin
  Result := (ALast >= 0) and (ATokens[ALast].IsSymbol(';') or ATokens[ALast].IsSymbol(':') or
    IsKeywordIn(ATokens[ALast], ['begin', 'then', 'else', 'do', 'repeat', 'try', 'finally', 'except']));
end;

/// <summary>Klassenkopf "TFoo = class |" (#31): ALast ist class direkt hinter "=".</summary>
function ClassHeadAt(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
var
  mBefore: Integer;
begin
  if (ALast < 0) or not ATokens[ALast].IsKeyword('class') then
  begin
    Exit(False);
  end;
  mBefore := PreviousIndex(ATokens, ALast);
  Result := (mBefore >= 0) and ATokens[mBefore].IsSymbol('=');
end;

/// <summary>procedure, function, constructor, destructor oder operator.</summary>
function IsRoutineWord(const AToken: TPascalToken): Boolean;
begin
  Result := IsKeywordIn(AToken, ['procedure', 'function', 'constructor', 'destructor']) or
    ((AToken.Kind = TPascalTokenKind.Identifier) and SameText(AToken.Text, 'operator'));
end;

/// <summary>Ab AHeader (procedure …) bis ";" an ALast steht ein Routinenkopf mit Namen, danach nur Abschnitte,
/// die mit einer Direktive beginnen ("virtual;", "message WM_PAINT;", "external 'x';"). AQualified: Der Name
/// enthält einen Punkt (Methodenrumpf TFoo.Bar).</summary>
function DirectivesFollow(const ATokens: TArray<TPascalToken>; AHeader, ALast: Integer;
  out AQualified: Boolean): Boolean;
var
  mIndex, mDepth: Integer;
  mInName, mStart: Boolean;
begin
  AQualified := False;
  mIndex := NextCode(ATokens, AHeader + 1);
  if (mIndex >= ALast) or (ATokens[mIndex].Kind <> TPascalTokenKind.Identifier) then
  begin
    // Ohne Namen ein Prozedurtyp: TProc = procedure(A: Integer);
    Exit(False);
  end;
  // Der Kopf reicht bis zum ersten ";" außerhalb von Klammern.
  mInName := True;
  mDepth := 0;
  while (mIndex < ALast) and not ((mDepth = 0) and ATokens[mIndex].IsSymbol(';')) do
  begin
    if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
    begin
      Inc(mDepth);
      mInName := False;
    end
    else if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
    begin
      Dec(mDepth);
    end
    else if ATokens[mIndex].IsSymbol(':') then
    begin
      mInName := False;
    end
    else if mInName and ATokens[mIndex].IsSymbol('.') then
    begin
      AQualified := True;
    end;
    mIndex := NextCode(ATokens, mIndex + 1);
  end;
  mStart := True;
  mIndex := NextCode(ATokens, mIndex + 1);
  while mIndex <= ALast do
  begin
    if mStart then
    begin
      if not (ATokens[mIndex].Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) or
        not TDirectiveNames.IsRoutineDirective(ATokens[mIndex].Text) then
      begin
        Exit(False);
      end;
      mStart := False;
    end
    else if ATokens[mIndex].IsSymbol(';') then
    begin
      mStart := True;
    end;
    mIndex := NextCode(ATokens, mIndex + 1);
  end;
  Result := True;
end;

/// <summary>Steht vor dem Cursor ein vollständiger Routinenkopf (#31), ALast ist sein ";" bzw. das einer
/// Direktive dahinter: "procedure X(A: Integer);", "function Y: T; overload;". AQualified wie bei
/// DirectivesFollow.</summary>
function RoutineHeaderAt(const ATokens: TArray<TPascalToken>; ALast: Integer; out AQualified: Boolean): Boolean;
var
  mIndex, mDepth: Integer;
begin
  AQualified := False;
  Result := False;
  if (ALast < 0) or not ATokens[ALast].IsSymbol(';') then
  begin
    Exit;
  end;
  // Rückwärts bis zum Schlüsselwort des Kopfs außerhalb von Klammern; Felder, Konstanten, Typen und Rümpfe
  // brechen ab.
  mDepth := 0;
  mIndex := PreviousIndex(ATokens, ALast);
  while mIndex >= 0 do
  begin
    if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
    begin
      Dec(mDepth);
      if mDepth < 0 then
      begin
        Exit;
      end;
    end
    else if mDepth = 0 then
    begin
      if IsRoutineWord(ATokens[mIndex]) then
      begin
        Exit(DirectivesFollow(ATokens, mIndex, ALast, AQualified));
      end;
      if ATokens[mIndex].IsSymbol('=') or IsKeywordIn(ATokens[mIndex], cDeclarationStops) then
      begin
        Exit;
      end;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
end;

/// <summary>Steht der Cursor in einer property-Deklaration an einer Stelle für ihre Wörter (#31): hinter Name,
/// Typ oder einem Wert ("property Wert: Integer read FWert |"), nicht direkt hinter property, read, write,
/// default … und nicht nach einem Satzzeichen (":" ist eine Typposition).</summary>
function InPropertyDeclaration(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
var
  mIndex, mDepth: Integer;
begin
  Result := False;
  if (ALast < 0) or ATokens[ALast].IsKeyword('property') or WordIn(ATokens[ALast], cPropertyValueWords) then
  begin
    Exit;
  end;
  if (ATokens[ALast].Kind = TPascalTokenKind.Symbol) and not (ATokens[ALast].IsSymbol(')') or
    ATokens[ALast].IsSymbol('>')) then
  begin
    Exit;
  end;
  mDepth := 0;
  mIndex := ALast;
  while mIndex >= 0 do
  begin
    if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
    begin
      Dec(mDepth);
      if mDepth < 0 then
      begin
        Exit;
      end;
    end
    else if mDepth = 0 then
    begin
      if ATokens[mIndex].IsKeyword('property') then
      begin
        Exit(True);
      end;
      if ATokens[mIndex].IsSymbol(';') or IsKeywordIn(ATokens[mIndex], cDeclarationStops) then
      begin
        Exit;
      end;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
end;

/// <summary>Steht ALast im implementation-Teil? Ohne "implementation" davor nur in einer Unit nicht (dort ist es
/// der interface-Teil); Programme und Bibliotheken haben keinen.</summary>
function InImplementationPart(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
var
  mIndex: Integer;
begin
  for mIndex := ALast downto 0 do
  begin
    if ATokens[mIndex].IsKeyword('implementation') then
    begin
      Exit(True);
    end;
  end;
  mIndex := NextCode(ATokens, 0);
  Result := not ((mIndex <= High(ATokens)) and ATokens[mIndex].IsKeyword('unit'));
end;

/// <summary>Genauere Stelle im Rumpf des Typs ANode (#31): Methodenkopf bzw. property, je nach Art des Typs.
/// </summary>
function TypeBodySpot(ATree: TSyntaxTree; ANode: TSyntaxNode; AProperty: Boolean): TCompletionSpot;
var
  mIndex: Integer;
begin
  if (ANode = nil) or (ANode.Kind in [TSyntaxKind.ClassType, TSyntaxKind.ObjectType]) then
  begin
    if AProperty then
    begin
      Exit(TCompletionSpot.ClassProperty);
    end;
    Exit(TCompletionSpot.ClassMethod);
  end;
  if ANode.Kind = TSyntaxKind.InterfaceType then
  begin
    // Der Knoten beginnt mit interface bzw. dispinterface.
    mIndex := TokenExactly(ATree.Tokens, ANode.StartOffset);
    if (mIndex >= 0) and ATree.Tokens[mIndex].IsKeyword('dispinterface') then
    begin
      if AProperty then
      begin
        Exit(TCompletionSpot.DispProperty);
      end;
      Exit(TCompletionSpot.DispMethod);
    end;
    if AProperty then
    begin
      Exit(TCompletionSpot.OtherProperty);
    end;
    Exit(TCompletionSpot.InterfaceMethod);
  end;
  // record und helper
  if AProperty then
  begin
    Exit(TCompletionSpot.OtherProperty);
  end;
  Result := TCompletionSpot.RecordMethod;
end;

/// <summary>Genauere Stelle für die Schlüsselwörter (#31) hinter dem Token ALast an APlace.</summary>
function SpotAt(ATree: TSyntaxTree; ALast: Integer; APlace: TCompletionPlace; AOffset: Integer): TCompletionSpot;
var
  mTokens: TArray<TPascalToken>;
  mQualified: Boolean;
begin
  Result := TCompletionSpot.Plain;
  mTokens := ATree.Tokens;
  if ALast < 0 then
  begin
    Exit;
  end;
  if APlace = TCompletionPlace.Statement then
  begin
    if StatementStartAt(mTokens, ALast) then
    begin
      Result := TCompletionSpot.StatementStart;
    end;
    Exit;
  end;
  if ClassHeadAt(mTokens, ALast) then
  begin
    Exit(TCompletionSpot.ClassHead);
  end;
  if APlace = TCompletionPlace.ClassBody then
  begin
    if InPropertyDeclaration(mTokens, ALast) then
    begin
      Result := TypeBodySpot(ATree, PlaceNodeAt(ATree.Root, AOffset), True);
    end
    else if RoutineHeaderAt(mTokens, ALast, mQualified) then
    begin
      Result := TypeBodySpot(ATree, PlaceNodeAt(ATree.Root, AOffset), False);
    end;
  end
  else if (APlace = TCompletionPlace.Declaration) and RoutineHeaderAt(mTokens, ALast, mQualified) and
    not mQualified then
  begin
    // Ein Methodenrumpf (TFoo.Bar) bekommt keine Direktiven, sie gehören in die Klassendeklaration.
    if InImplementationPart(mTokens, ALast) then
    begin
      Result := TCompletionSpot.Routine;
    end
    else
    begin
      Result := TCompletionSpot.InterfaceRoutine;
    end;
  end;
end;

/// <summary>Beginnt hinter dem Token ALast an APlace eine Deklaration (TCompletionContext.DeclarationStart)? Hinter
/// dem ";" der vorigen (auch des Routinenkopfs, eines Parameters oder des var-Abschnitts) und hinter implementation
/// bzw. interface; nicht direkt hinter var, const und type, wo ein Name folgen muss.</summary>
function DeclarationStartAt(const ATokens: TArray<TPascalToken>; ALast: Integer; APlace: TCompletionPlace): Boolean;
begin
  Result := (APlace = TCompletionPlace.Declaration) and (ALast >= 0) and (ATokens[ALast].IsSymbol(';') or
    ATokens[ALast].IsKeyword('implementation') or ATokens[ALast].IsKeyword('interface'));
end;

/// <summary>Endet mit AToken ein Operand (Name, Zahl, Literal, nil, ")", "]", "^")? Dahinter folgt kein Bezeichner,
/// nur ein Operator oder ein Wort der Anweisung.</summary>
function EndsOperand(const AToken: TPascalToken): Boolean;
begin
  Result := (AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Number, TPascalTokenKind.StringLiteral,
    TPascalTokenKind.CharLiteral]) or AToken.IsSymbol(')') or AToken.IsSymbol(']') or AToken.IsSymbol('^') or
    AToken.IsKeyword('nil');
end;

/// <summary>Wörter, die hinter dem Operanden an ALast den Kopf der Anweisung fortsetzen: rückwärts über Klammerpaare
/// bis zum Kopf (if → then, case → of, while, with, on → do; for → in hinter der Variablen, to und downto hinter
/// dem Startwert, do hinter der Grenze bzw. der Sammlung). AOperators: Dahinter können auch Operatoren folgen
/// (nicht hinter der Variablen einer for-Schleife). In einer offenen Klammer und ohne Kopf keine Wörter.</summary>
function HeadWordsAt(const ATokens: TArray<TPascalToken>; ALast: Integer; out AOperators: Boolean): TArray<string>;
var
  mIndex, mDepth: Integer;
  mAssign, mBound, mIn: Boolean;
  mToken: TPascalToken;
begin
  Result := nil;
  AOperators := True;
  mDepth := 0;
  mAssign := False;
  mBound := False;
  mIn := False;
  mIndex := ALast;
  while mIndex >= 0 do
  begin
    mToken := ATokens[mIndex];
    if mToken.IsSymbol(')') or mToken.IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if mToken.IsSymbol('(') or mToken.IsSymbol('[') then
    begin
      Dec(mDepth);
      if mDepth < 0 then
      begin
        Exit;
      end;
    end
    else if mDepth = 0 then
    begin
      if mToken.IsSymbol(';') or IsKeywordIn(mToken, cStatementBounds) then
      begin
        Exit;
      end;
      if mToken.IsSymbol(':=') then
      begin
        mAssign := True;
      end
      else if IsKeywordIn(mToken, ['to', 'downto']) then
      begin
        mBound := True;
      end
      else if mToken.IsKeyword('in') then
      begin
        mIn := True;
      end
      else if mToken.IsKeyword('if') then
      begin
        Result := ['then'];
        Exit;
      end
      else if mToken.IsKeyword('case') then
      begin
        Result := ['of'];
        Exit;
      end
      else if IsKeywordIn(mToken, ['while', 'with']) or WordIn(mToken, ['on']) then
      begin
        Result := ['do'];
        Exit;
      end
      else if mToken.IsKeyword('for') then
      begin
        if mBound or mIn then
        begin
          Result := ['do'];
        end
        else if mAssign then
        begin
          Result := ['to', 'downto'];
        end
        else
        begin
          // "for item |": Dort kann nur in folgen (oder ":=").
          Result := ['in'];
          AOperators := False;
        end;
        Exit;
      end;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
end;

/// <summary>Schlüsselwörter, die hinter ALast in einer Anweisung folgen (TCompletionContext.LeadWords): direkt
/// hinter then, do und else begin; hinter einem fertigen Operanden die Wörter des Kopfs (HeadWordsAt) und die
/// zweistelligen Operatoren. Leer außerhalb von Anweisungen und an anderen Stellen.</summary>
function LeadWordsAt(const ATokens: TArray<TPascalToken>; ALast: Integer; APlace: TCompletionPlace): TArray<string>;
var
  mOperators: Boolean;
  mWord: string;
begin
  Result := nil;
  if (APlace <> TCompletionPlace.Statement) or (ALast < 0) then
  begin
    Exit;
  end;
  if IsKeywordIn(ATokens[ALast], ['then', 'do', 'else']) then
  begin
    Result := ['begin'];
    Exit;
  end;
  // Hinter "on" folgt der Name der Variablen bzw. der Klasse, kein Wort.
  if not EndsOperand(ATokens[ALast]) or WordIn(ATokens[ALast], ['on']) then
  begin
    Exit;
  end;
  Result := HeadWordsAt(ATokens, ALast, mOperators);
  if mOperators then
  begin
    for mWord in cOperatorWords do
    begin
      Result := Result + [mWord];
    end;
  end;
end;

/// <summary>Kontexte ohne Typauflösung im Gültigkeitsbereich (#31, #450, #465, #483).</summary>
procedure SetScope(ATree: TSyntaxTree; ALast: Integer; var AContext: TCompletionContext);
var
  mTokens: TArray<TPascalToken>;
  mSite: TGenericArgSite;
  mExceptionSite: TExceptionSite;
begin
  mTokens := ATree.Tokens;
  AContext.Kind := TCompletionContextKind.Scope;
  AContext.Place := PlaceAt(ATree.Root, AContext.Offset);
  AContext.Spot := SpotAt(ATree, ALast, AContext.Place, AContext.Offset);
  AContext.DeclarationStart := DeclarationStartAt(mTokens, ALast, AContext.Place);
  AContext.LeadWords := LeadWordsAt(mTokens, ALast, AContext.Place);
  if (ALast >= 0) and mTokens[ALast].IsKeyword('inherited') then
  begin
    AContext.Filter := TCompletionFilter.InheritedCall;
    Exit;
  end;
  if TypePosition(mTokens, ALast, AContext.Place, AContext.TypeKeywords) then
  begin
    AContext.Filter := TCompletionFilter.Types;
  end
  else if TCompletionAttributes.SiteAt(mTokens, ALast) then
  begin
    // Attribut nach "[" vor einer Deklaration (#465); ob es gilt, entscheidet Collect nach der Einstellung.
    AContext.Attribute := True;
    AContext.Filter := TCompletionFilter.Types;
    Exit;
  end;
  // Exception-Klassen nach "raise " und "on E: " (#483); ob es gilt, entscheidet Collect nach der Einstellung.
  if TCompletionExceptions.SiteAt(mTokens, ALast, mExceptionSite) then
  begin
    AContext.Exceptions := True;
    AContext.ExceptionToken := ALast;
    AContext.Filter := TCompletionFilter.Types;
    Exit;
  end;
  // Typargument nach "TFoo<" (#450); ob TFoo ein generischer Typ ist, klärt Collect.
  mSite := TCompletionGenerics.SiteAt(mTokens, ALast);
  if mSite.Found then
  begin
    AContext.Generic := True;
    AContext.GenericOwnerPos := mSite.OwnerPosition;
    AContext.GenericParam := mSite.Parameter;
  end;
end;

/// <summary>Argument eines Aufrufs: Typ des aktiven Parameters (erste passende Überladung). False außerhalb
/// eines Aufrufs.</summary>
function ArgumentType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition; out AType: string): Boolean;
var
  mSite: TCallSite;
  mCallee: TResolvedSymbol;
begin
  AType := '';
  mSite := TLspSignatureHelp.CallSiteAt(ATree, APosition);
  Result := mSite.Found;
  if not Result then
  begin
    Exit;
  end;
  // Exit(…) ist kein gewöhnlicher Aufruf: Den Typ bestimmt die umgebende Funktion (T2, ExpectedAfter).
  if (mSite.NameIndex >= 0) and (mSite.NameIndex <= High(ATree.Tokens)) and
    SameText(ATree.Tokens[mSite.NameIndex].Text, 'Exit') then
  begin
    Exit(False);
  end;
  mCallee := AResolver.Resolve(ATree, AFileName, mSite.NamePosition);
  // Mitglied einer generischen Instanz (TBox<TKunde>.Where): Typparameter der Klasse einsetzen (#468).
  if mCallee.Found and (mSite.ActiveParameter < Length(mCallee.ParamTypes)) then
  begin
    AType := TInterfaceStubs.SubstituteWords(mCallee.ParamTypes[mSite.ActiveParameter], mCallee.Bindings);
  end;
end;

/// <summary>Token vor der Kette am Cursor ("if A.B.Anf|" → if); -1 am Anfang. Aufrufe, Indexzugriffe und
/// Klammern gehören zur Kette ("Ziel := A.B(X).Anf|", "Ziel := A[I].|" → :=), über ExpressionStart wie beim
/// Empfänger (L3). cBrokenChain, wenn vor einem Punkt weder ein Bezeichner noch ein Ausdrucksende steht oder
/// eine Klammer offen bleibt.</summary>
function OperandBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mStart: Integer;
begin
  Result := PreviousIndex(ATokens, LastTokenBefore(ATokens, APosition) + 1);
  if (Result >= 0) and (ATokens[Result].Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) and
    (ComparePositions(APosition, ATokens[Result].EndPos) <= 0) then
  begin
    Result := PreviousIndex(ATokens, Result);
  end;
  while (Result >= 0) and ATokens[Result].IsSymbol('.') do
  begin
    Result := PreviousIndex(ATokens, Result);
    if (Result >= 0) and IsReceiverEnd(ATokens[Result]) then
    begin
      // Ergebnis eines Aufrufs oder Indexzugriffs: Der erwartete Typ gilt für die ganze Kette.
      mStart := ExpressionStart(ATokens, Result);
      if ATokens[mStart].IsSymbol(')') or ATokens[mStart].IsSymbol(']') or ATokens[mStart].IsSymbol('>') then
      begin
        Exit(cBrokenChain);
      end;
      Exit(PreviousIndex(ATokens, mStart));
    end;
    if (Result < 0) or (ATokens[Result].Kind <> TPascalTokenKind.Identifier) then
    begin
      Exit(cBrokenChain);
    end;
    Result := PreviousIndex(ATokens, Result);
  end;
end;

/// <summary>"Ziel := A.B.Anf|", auch "Ziel := A.B(X).Anf|": Index des ":=" rückwärts über die Kette rechts; -1
/// ohne Zuweisung, cBrokenChain, wenn vor einem Punkt kein Bezeichner steht.</summary>
function AssignmentBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
begin
  Result := OperandBefore(ATokens, APosition);
  if (Result >= 0) and not ATokens[Result].IsSymbol(':=') then
  begin
    Result := -1;
  end;
end;

/// <summary>Vergleich ("Shape.Kind = ") und case-Zweig (#448): Typ der Kette. Ein Typ selbst steht bei typisierten
/// Konstanten und Standardwerten ("const C: TAlign = ", "A: TAlign = ").</summary>
function ComparedType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition): string;
var
  mSlot: TEnumValueSlot;
  mTarget: TResolvedSymbol;
begin
  Result := '';
  if not TCompletionEnums.ValueSlot(ATree.Tokens, APosition, mSlot) then
  begin
    Exit;
  end;
  mTarget := AResolver.ResolveChain(ATree, AFileName, mSlot.Names, mSlot.Offset);
  if mTarget.Found and mTarget.IsType then
  begin
    Result := mTarget.Name;
  end
  else if mTarget.Found then
  begin
    Result := mTarget.TypeName;
  end;
end;

/// <summary>Kette links vom ":=" an AIndex.</summary>
function TargetNames(const ATokens: TArray<TPascalToken>; AIndex: Integer): TArray<string>;
var
  mIndex: Integer;
begin
  Result := nil;
  mIndex := PreviousIndex(ATokens, AIndex);
  while (mIndex >= 0) and (ATokens[mIndex].Kind = TPascalTokenKind.Identifier) do
  begin
    Result := [CleanName(ATokens[mIndex].Text)] + Result;
    mIndex := PreviousIndex(ATokens, mIndex);
    if (mIndex < 0) or not ATokens[mIndex].IsSymbol('.') then
    begin
      Break;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
end;

/// <summary>Rückgabetyp der Funktion, in deren Rumpf APosition steht; '' ohne.</summary>
function ResultTypeAt(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition): string;
var
  mSymbol: TIndexSymbol;
begin
  Result := '';
  for mSymbol in AResolver.ExtractedUnit(ATree, AFileName).Symbols do
  begin
    if (mSymbol.Kind in [TIndexSymbolKind.Method, TIndexSymbolKind.Routine]) and (mSymbol.TypeName <> '') and
      (mSymbol.Range.StartPos.Line < APosition.Line) and (mSymbol.Range.EndPos.Line >= APosition.Line) then
    begin
      Result := mSymbol.TypeName;
    end;
  end;
end;

/// <summary>Typ eines Zuweisungsziels; mit AWithArgs samt Typargumenten.</summary>
function TargetType(const ATarget: TResolvedSymbol; AWithArgs: Boolean): string;
begin
  Result := '';
  if ATarget.Found and not ATarget.IsType and (ATarget.SymbolKind <> TIndexSymbolKind.Routine) and
    (ATarget.SymbolKind <> TIndexSymbolKind.Method) then
  begin
    Result := ATarget.TypeName;
    if AWithArgs and (Result <> '') and (ATarget.TypeArgs <> '') then
    begin
      Result := Result + '<' + ATarget.TypeArgs + '>';
    end;
  end;
end;

const
  /// <summary>Grenze für die Suche nach dem erwarteten Typ über Klammern und Operatoren (T2).</summary>
  cMaxExpectedDepth = 8;

/// <summary>Erwarteter Typ am Cursor (siehe TCompletionContexts.ExpectedType); mit AWithArgs bei Zuweisungen samt
/// Typargumenten der Variablen.</summary>
function ExpectedTypeOf(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition; AWithArgs: Boolean): string; forward;

/// <summary>Typ des Ziels der Zuweisung an AIndex (":="), bei Result der Rückgabetyp der umgebenden Funktion; mit
/// AWithArgs samt Typargumenten. '' ohne.</summary>
function AssignedType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string; AIndex: Integer;
  const APosition: TTextPosition; AWithArgs: Boolean): string;
var
  mNames: TArray<string>;
begin
  Result := '';
  mNames := TargetNames(ATree.Tokens, AIndex);
  if mNames = nil then
  begin
    Exit;
  end;
  Result := TargetType(AResolver.ResolveChain(ATree, AFileName, mNames, ATree.Tokens[AIndex].Offset), AWithArgs);
  // Result: Rückgabetyp der umgebenden Funktion.
  if (Result = '') and (Length(mNames) = 1) and SameText(mNames[0], 'Result') then
  begin
    Result := ResultTypeAt(AResolver, ATree, AFileName, APosition);
  end;
end;

/// <summary>AType als erwarteter Typ an den Stellen aus T2; '' bei Variant, "const" (array of const) und allem, was
/// kein einfacher, auch qualifizierter Name ist (Teilbereiche, Typargumente): lieber keiner als ein falscher.
/// </summary>
function Settled(const AType: string): string;
begin
  Result := Trim(AType);
  if not IsValidIdent(Result, True) or MatchText(Result, ['Variant', 'OleVariant', 'const']) then
  begin
    Result := '';
  end;
end;

/// <summary>Vergleich: =, &lt;&gt;, &lt;, &gt;, &lt;=, &gt;=, in, is.</summary>
function IsRelational(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol('=') or AToken.IsSymbol('<>') or AToken.IsSymbol('<') or AToken.IsSymbol('>') or
    AToken.IsSymbol('<=') or AToken.IsSymbol('>=') or IsKeywordIn(AToken, ['in', 'is']);
end;

/// <summary>Kann AToken im linken Operanden von and, or, xor stehen (Namen, Literale, Rechenzeichen, not …)?
/// </summary>
function InOperand(const AToken: TPascalToken): Boolean;
begin
  Result := (AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Number, TPascalTokenKind.StringLiteral,
    TPascalTokenKind.CharLiteral]) or AToken.IsSymbol('.') or AToken.IsSymbol('^') or AToken.IsSymbol('@') or
    AToken.IsSymbol('+') or AToken.IsSymbol('-') or AToken.IsSymbol('*') or AToken.IsSymbol('/') or
    IsKeywordIn(AToken, ['not', 'and', 'or', 'xor', 'div', 'mod', 'shl', 'shr', 'nil', 'as']);
end;

/// <summary>Token vor dem linken Operanden des Operators an AIndex ("if A and |" → if), über Klammerpaare hinweg;
/// -1 bei einem Vergleich davor ("if X = 1 and |" ist unklar) und ohne Anfang.</summary>
function OperandStop(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := PreviousIndex(ATokens, AIndex);
  while Result >= 0 do
  begin
    if ATokens[Result].IsSymbol(')') then
    begin
      Result := MatchingOpener(ATokens, Result, '(', ')');
    end
    else if ATokens[Result].IsSymbol(']') then
    begin
      Result := MatchingOpener(ATokens, Result, '[', ']');
    end
    else if IsRelational(ATokens[Result]) then
    begin
      Exit(-1);
    end
    else if not InOperand(ATokens[Result]) then
    begin
      Exit;
    end;
    if Result < 0 then
    begin
      Exit(-1);
    end;
    Result := PreviousIndex(ATokens, Result);
  end;
end;

/// <summary>Gehört die runde Klammer an AIndex zu einem Aufruf (Name, Typargumente oder Ausdruck davor)?</summary>
function IsCallParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mPrevious: Integer;
begin
  mPrevious := PreviousIndex(ATokens, AIndex);
  Result := (mPrevious >= 0) and ((ATokens[mPrevious].Kind = TPascalTokenKind.Identifier) or
    ATokens[mPrevious].IsSymbol(')') or ATokens[mPrevious].IsSymbol(']') or ATokens[mPrevious].IsSymbol('>') or
    ATokens[mPrevious].IsSymbol('^'));
end;

/// <summary>Ist AIndex die runde Klammer von "Exit("?</summary>
function IsExitParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mName, mBefore: Integer;
begin
  Result := False;
  if (AIndex < 0) or not ATokens[AIndex].IsSymbol('(') then
  begin
    Exit;
  end;
  mName := PreviousIndex(ATokens, AIndex);
  if (mName < 0) or (ATokens[mName].Kind <> TPascalTokenKind.Identifier) or
    not SameText(ATokens[mName].Text, 'Exit') then
  begin
    Exit;
  end;
  mBefore := PreviousIndex(ATokens, mName);
  Result := (mBefore < 0) or not ATokens[mBefore].IsSymbol('.');
end;

/// <summary>Erwarteter Typ eines Operanden, der hinter dem Token AIndex beginnt (T2): nach if, while, until (auch
/// im Bedingungsteil eines if-Ausdrucks) Boolean; nach not, and, or, xor der Typ des ganzen Ausdrucks (Bedingung
/// oder Zuweisung, bei Ganzzahlen also Integer); in einer Klammer um einen Teilausdruck der Typ um die Klammer; in
/// "Exit(" der Rückgabetyp der umgebenden Funktion. '' wenn unklar, etwa in einem Aufruf.</summary>
function ExpectedAfter(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string; AIndex,
  ADepth: Integer; AWithArgs: Boolean): string;
var
  mToken: TPascalToken;
begin
  Result := '';
  if (AIndex < 0) or (ADepth > cMaxExpectedDepth) then
  begin
    Exit;
  end;
  mToken := ATree.Tokens[AIndex];
  if IsKeywordIn(mToken, ['if', 'while', 'until']) then
  begin
    Result := 'Boolean';
  end
  else if mToken.IsKeyword('not') then
  begin
    Result := ExpectedAfter(AResolver, ATree, AFileName, PreviousIndex(ATree.Tokens, AIndex), ADepth + 1,
      AWithArgs);
  end
  else if IsKeywordIn(mToken, ['and', 'or', 'xor']) then
  begin
    Result := ExpectedAfter(AResolver, ATree, AFileName, OperandStop(ATree.Tokens, AIndex), ADepth + 1, AWithArgs);
  end
  else if IsExitParen(ATree.Tokens, AIndex) then
  begin
    Result := ResultTypeAt(AResolver, ATree, AFileName, mToken.StartPos);
  end
  else if mToken.IsSymbol('(') and not IsCallParen(ATree.Tokens, AIndex) then
  begin
    Result := ExpectedAfter(AResolver, ATree, AFileName, PreviousIndex(ATree.Tokens, AIndex), ADepth + 1,
      AWithArgs);
  end
  else if mToken.IsSymbol(':=') then
  begin
    Result := AssignedType(AResolver, ATree, AFileName, AIndex, mToken.StartPos, AWithArgs);
  end;
end;

/// <summary>Innerste offene Klammer ("(" oder "[") ab AIndex rückwärts in derselben Anweisung; -1 ohne.</summary>
function OpenBracket(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
var
  mDepth: Integer;
begin
  mDepth := 0;
  Result := AIndex;
  while Result >= 0 do
  begin
    if ATokens[Result].IsSymbol(')') or ATokens[Result].IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if ATokens[Result].IsSymbol('(') or ATokens[Result].IsSymbol('[') then
    begin
      if mDepth = 0 then
      begin
        Exit;
      end;
      Dec(mDepth);
    end
    else if ATokens[Result].IsSymbol(';') or IsKeywordIn(ATokens[Result], ['begin', 'end', 'then', 'do', 'else',
      'of', 'repeat', 'until', 'try', 'finally', 'except']) then
    begin
      Break;
    end;
    Result := PreviousIndex(ATokens, Result);
  end;
  Result := -1;
end;

/// <summary>Erstes Token der Kette A.B.C, die vor AIndex endet; AIndex, wenn davor kein Bezeichner steht.</summary>
function ChainFirst(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
var
  mIndex: Integer;
begin
  Result := AIndex;
  mIndex := PreviousIndex(ATokens, AIndex);
  while (mIndex >= 0) and (ATokens[mIndex].Kind = TPascalTokenKind.Identifier) do
  begin
    Result := mIndex;
    mIndex := PreviousIndex(ATokens, mIndex);
    if (mIndex < 0) or not ATokens[mIndex].IsSymbol('.') then
    begin
      Break;
    end;
    mIndex := PreviousIndex(ATokens, mIndex);
  end;
end;

/// <summary>Typ des linken Operanden zum Operator an AOperator (T2): Literal, Kette oder Ausdruck, den die
/// Namensauflösung typisiert; AFirst ist sein erstes Token. '' ohne linken Operanden (Vorzeichen) oder unbekannt.
/// </summary>
function LeftOperandType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  AOperator: Integer; out AFirst: Integer): string;
var
  mLast: Integer;
begin
  Result := '';
  AFirst := -1;
  mLast := PreviousIndex(ATree.Tokens, AOperator);
  if (mLast < 0) or not ((ATree.Tokens[mLast].Kind = TPascalTokenKind.Identifier) or
    IsReceiverEnd(ATree.Tokens[mLast])) then
  begin
    Exit;
  end;
  AFirst := ExpressionStart(ATree.Tokens, mLast);
  Result := TLspSignatureHelp.ArgumentType(AResolver, ATree, AFileName, AFirst, mLast);
end;

/// <summary>"for I := 0 to |" (T2): Typ der Laufvariablen (bei "for var I: T :=" der angegebene); '' außerhalb
/// einer for-Schleife.</summary>
function LoopType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string; ATo: Integer): string;
var
  mTokens: TArray<TPascalToken>;
  mIndex, mDepth, mBefore: Integer;
begin
  Result := '';
  mTokens := ATree.Tokens;
  mDepth := 0;
  mIndex := PreviousIndex(mTokens, ATo);
  while (mIndex >= 0) and not ((mDepth = 0) and mTokens[mIndex].IsSymbol(':=')) do
  begin
    if mTokens[mIndex].IsSymbol(')') or mTokens[mIndex].IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if mTokens[mIndex].IsSymbol('(') or mTokens[mIndex].IsSymbol('[') then
    begin
      Dec(mDepth);
    end
    else if mTokens[mIndex].IsSymbol(';') or IsKeywordIn(mTokens[mIndex], ['begin', 'do', 'then', 'for']) then
    begin
      Exit;
    end;
    if mDepth < 0 then
    begin
      Exit;
    end;
    mIndex := PreviousIndex(mTokens, mIndex);
  end;
  if mIndex < 0 then
  begin
    Exit;
  end;
  mBefore := PreviousIndex(mTokens, ChainFirst(mTokens, mIndex));
  if (mBefore >= 0) and mTokens[mBefore].IsSymbol(':') then
  begin
    Result := string.Join('.', TargetNames(mTokens, mIndex));
  end
  else if (mBefore >= 0) and IsKeywordIn(mTokens[mBefore], ['for', 'var']) then
  begin
    Result := AssignedType(AResolver, ATree, AFileName, mIndex, mTokens[mIndex].StartPos, False);
  end;
end;

/// <summary>Erwarteter Typ hinter dem Operator an ABefore (T2): "X in |" die Menge des Typs von X, to/downto der Typ
/// der Laufvariablen, + - * div mod und &lt; &gt; &lt;= &gt;= der Typ des linken Operanden (Zeichen + … string,
/// Zeiger keiner), "/" Double bei Zahlen. '' sonst.</summary>
function OperatorType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  ABefore: Integer): string;
var
  mToken: TPascalToken;
  mFirst, mBefore: Integer;
begin
  Result := '';
  mToken := ATree.Tokens[ABefore];
  if mToken.IsKeyword('in') then
  begin
    Result := Settled(LeftOperandType(AResolver, ATree, AFileName, ABefore, mFirst));
    // for X in Liste: eine Sammlung, keine Menge.
    mBefore := -1;
    if mFirst >= 0 then
    begin
      mBefore := PreviousIndex(ATree.Tokens, mFirst);
    end;
    if (Result <> '') and (mBefore >= 0) and not IsKeywordIn(ATree.Tokens[mBefore], ['for', 'var']) then
    begin
      Result := 'set of ' + Result;
    end
    else
    begin
      Result := '';
    end;
  end
  else if IsKeywordIn(mToken, ['to', 'downto']) then
  begin
    Result := Settled(LoopType(AResolver, ATree, AFileName, ABefore));
  end
  else if mToken.IsSymbol('/') then
  begin
    if MatchText(LeftOperandType(AResolver, ATree, AFileName, ABefore, mFirst), ['Integer', 'Cardinal', 'Int64',
      'UInt64', 'NativeInt', 'NativeUInt', 'Byte', 'Word', 'ShortInt', 'SmallInt', 'LongInt', 'LongWord', 'Double',
      'Single', 'Extended', 'Currency', 'Real']) then
    begin
      Result := 'Double';
    end;
  end
  else if IsKeywordIn(mToken, ['div', 'mod']) or mToken.IsSymbol('+') or mToken.IsSymbol('-') or
    mToken.IsSymbol('*') or mToken.IsSymbol('<') or mToken.IsSymbol('>') or mToken.IsSymbol('<=') or
    mToken.IsSymbol('>=') then
  begin
    Result := Settled(LeftOperandType(AResolver, ATree, AFileName, ABefore, mFirst));
    if mToken.IsSymbol('+') and MatchText(Result, ['Char', 'WideChar', 'AnsiChar']) then
    begin
      Result := 'string';
    end
    else if MatchText(Result, ['Pointer', 'PChar', 'PWideChar', 'PAnsiChar', 'PByte']) then
    begin
      Result := '';
    end;
  end;
end;

/// <summary>Elementtyp des Mengen- bzw. Array-Typs AType (set of T, array of T, TArray&lt;T&gt;, benannte Typen
/// über die Namensauflösung); '' sonst.</summary>
function ElementOfType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName, AType: string;
  AOffset: Integer): string;
var
  mText: string;
  mSymbol, mType: TResolvedSymbol;
begin
  Result := '';
  mText := Trim(AType);
  if StartsText('set of ', mText) then
  begin
    Exit(Trim(Copy(mText, 8, MaxInt)));
  end;
  if StartsText('array of ', mText) then
  begin
    Exit(Trim(Copy(mText, 10, MaxInt)));
  end;
  if StartsText('TArray<', mText) and EndsText('>', mText) then
  begin
    Exit(Trim(Copy(mText, 8, Length(mText) - 8)));
  end;
  if not IsValidIdent(mText, True) then
  begin
    Exit;
  end;
  mSymbol := AResolver.ResolveChain(ATree, AFileName, mText.Split(['.']), AOffset);
  if mSymbol.Found and mSymbol.IsType and AResolver.TypeOf(mSymbol, mType) and
    (SameText(mType.TargetForm, 'set of') or StartsText('array', mType.TargetForm)) then
  begin
    Result := TInterfaceStubs.SubstituteWords(mType.TargetType, mType.Bindings);
  end;
end;

/// <summary>Haben alle gleich guten Überladungen des Aufrufs um APosition denselben Typ am aktiven Parameter? True
/// außerhalb eines Aufrufs (T2: im Zweifel kein erwarteter Typ).</summary>
function SameParameterTypes(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition): Boolean;
var
  mSite: TCallSite;
  mCandidate: TResolvedSymbol;
  mType, mFirst: string;
  mSeen: Boolean;
begin
  Result := True;
  mSite := TLspSignatureHelp.CallSiteAt(ATree, APosition);
  if not mSite.Found then
  begin
    Exit;
  end;
  mSeen := False;
  mFirst := '';
  for mCandidate in AResolver.ResolveAll(ATree, AFileName, mSite.NamePosition) do
  begin
    mType := '';
    if mSite.ActiveParameter < Length(mCandidate.ParamTypes) then
    begin
      mType := TInterfaceStubs.SubstituteWords(mCandidate.ParamTypes[mSite.ActiveParameter], mCandidate.Bindings);
    end;
    if mSeen and not SameText(mType.Replace(' ', ''), mFirst.Replace(' ', '')) then
    begin
      Exit(False);
    end;
    mFirst := mType;
    mSeen := True;
  end;
end;

/// <summary>Elementtyp im Mengen- bzw. Array-Konstruktor ab AOpen (T2): bei "X in [" der Typ von X, sonst das
/// Element des Typs, der an der Klammer erwartet wird (Zuweisung, Argument, Operator); '' bei Überladungen mit
/// verschiedenen Parametertypen.</summary>
function ConstructorElement(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  AOpen: Integer): string;
var
  mPrevious, mFirst: Integer;
  mBracket: TTextPosition;
begin
  Result := '';
  mPrevious := PreviousIndex(ATree.Tokens, AOpen);
  if mPrevious < 0 then
  begin
    Exit;
  end;
  if ATree.Tokens[mPrevious].IsKeyword('in') then
  begin
    Exit(LeftOperandType(AResolver, ATree, AFileName, mPrevious, mFirst));
  end;
  mBracket := ATree.Tokens[AOpen].StartPos;
  if (ATree.Tokens[mPrevious].IsSymbol('(') or ATree.Tokens[mPrevious].IsSymbol(',')) and
    not SameParameterTypes(AResolver, ATree, AFileName, mBracket) then
  begin
    Exit;
  end;
  Result := ElementOfType(AResolver, ATree, AFileName, ExpectedTypeOf(AResolver, ATree, AFileName, mBracket, False),
    ATree.Tokens[AOpen].Offset);
end;

/// <summary>Kommas auf oberster Ebene zwischen AOpen und ALast: Nummer des Index (0 = erster).</summary>
function CommasBetween(const ATokens: TArray<TPascalToken>; AOpen, ALast: Integer): Integer;
var
  mIndex, mDepth: Integer;
begin
  Result := 0;
  mDepth := 0;
  for mIndex := AOpen + 1 to ALast do
  begin
    if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
    begin
      Dec(mDepth);
    end
    else if (mDepth = 0) and ATokens[mIndex].IsSymbol(',') then
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Typ einer Grenze aus "array[…]": ein Typname (TFarbe, Byte), bei Bereichen aus Zahlen Integer, aus
/// Zeichen Char; '' sonst (auch bei Bereichen aus Aufzählungswerten).</summary>
function BoundType(const ABound: string): string;
var
  mLow: string;
begin
  Result := '';
  if Pos('..', ABound) = 0 then
  begin
    if IsValidIdent(ABound, True) then
    begin
      Result := ABound;
    end;
    Exit;
  end;
  mLow := Trim(Copy(ABound, 1, Pos('..', ABound) - 1));
  if mLow = '' then
  begin
    Exit;
  end;
  if CharInSet(mLow[1], ['0'..'9', '-', '$']) then
  begin
    Result := 'Integer';
  end
  else if CharInSet(mLow[1], ['''', '#']) then
  begin
    Result := 'Char';
  end;
end;

/// <summary>Indextyp des Arrays bzw. Strings AShape am Index AArgument; '' sonst.</summary>
function IndexOfShape(const AShape: TResolvedSymbol; AArgument: Integer): string;
var
  mForm: string;
  mBounds: TArray<string>;
begin
  Result := '';
  mForm := AShape.TargetForm;
  if StartsText('array[', mForm) and (LastDelimiter(']', mForm) > 7) then
  begin
    mBounds := Copy(mForm, 7, LastDelimiter(']', mForm) - 7).Split([',']);
    if AArgument < Length(mBounds) then
    begin
      Result := BoundType(Trim(mBounds[AArgument]));
    end;
  end
  else if SameText(mForm, 'array of') or (AShape.Builtin and MatchText(AShape.Name, ['string', 'UnicodeString',
    'AnsiString', 'WideString', 'ShortString', 'RawByteString', 'UTF8String'])) then
  begin
    Result := 'Integer';
  end;
end;

/// <summary>"A[|", "L.Zeilen[|" (T2): bei Index-Properties der Typ des Parameters, bei Arrays der Indextyp
/// (Aufzählung, Bereich, Integer), bei Strings Integer; '' sonst (auch bei Default-Properties).</summary>
function IndexType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  AOpen, ALast: Integer): string;
var
  mNames: TArray<string>;
  mSymbol, mShape: TResolvedSymbol;
  mArgument: Integer;
begin
  Result := '';
  mNames := TargetNames(ATree.Tokens, AOpen);
  if mNames = nil then
  begin
    Exit;
  end;
  mSymbol := AResolver.ResolveChain(ATree, AFileName, mNames, ATree.Tokens[AOpen].Offset);
  if not mSymbol.Found or mSymbol.IsType or (mSymbol.SymbolKind in [TIndexSymbolKind.Routine,
    TIndexSymbolKind.Method]) then
  begin
    Exit;
  end;
  mArgument := CommasBetween(ATree.Tokens, AOpen, ALast);
  if (mSymbol.SymbolKind = TIndexSymbolKind.Property_) and (Length(mSymbol.ParamTypes) > 0) then
  begin
    if mArgument < Length(mSymbol.ParamTypes) then
    begin
      Result := TInterfaceStubs.SubstituteWords(mSymbol.ParamTypes[mArgument], mSymbol.Bindings);
    end;
    Exit;
  end;
  if mSymbol.TargetForm <> '' then
  begin
    mShape := mSymbol;
  end
  else if not AResolver.TypeOf(mSymbol, mShape) then
  begin
    // Eingebaute Typen (string) auch ohne Auflösung.
    mShape := TResolvedSymbol.BuiltinOf(Trim(mSymbol.TypeName));
  end;
  Result := IndexOfShape(mShape, mArgument);
end;

/// <summary>In eckigen Klammern ab AOpen (T2): hinter einem Namen der Indextyp, sonst (Mengen- und
/// Array-Konstruktor) der Elementtyp; '' hinter anderen Ausdrücken ("F(X)[").</summary>
function BracketType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  AOpen, ALast: Integer): string;
var
  mPrevious: Integer;
begin
  Result := '';
  mPrevious := PreviousIndex(ATree.Tokens, AOpen);
  if mPrevious < 0 then
  begin
    Exit;
  end;
  if ATree.Tokens[mPrevious].Kind = TPascalTokenKind.Identifier then
  begin
    Result := IndexType(AResolver, ATree, AFileName, AOpen, ALast);
  end
  else if not IsReceiverEnd(ATree.Tokens[mPrevious]) then
  begin
    Result := ConstructorElement(AResolver, ATree, AFileName, AOpen);
  end;
  Result := Settled(Result);
end;

function ExpectedTypeOf(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
  const APosition: TTextPosition; AWithArgs: Boolean): string;
var
  mTokens: TArray<TPascalToken>;
  mBefore, mOpen, mIndex: Integer;
begin
  Result := '';
  if ATree = nil then
  begin
    Exit;
  end;
  // Wert eines Felds in der Klammer einer Record-Konstanten ("= (X: |"): der Typ des Felds.
  if TCompletionRecordConsts.ValueType(AResolver, ATree, AFileName, APosition, Result) then
  begin
    Exit;
  end;
  mTokens := ATree.Tokens;
  mBefore := OperandBefore(mTokens, APosition);
  if mBefore >= 0 then
  begin
    // Bedingungen, Teilausdrücke in Klammern und Exit(…) (T2): vor dem Aufruf, der sie umschließen kann.
    if IsKeywordIn(mTokens[mBefore], ['if', 'while', 'until', 'not', 'and', 'or', 'xor']) or
      mTokens[mBefore].IsSymbol('(') then
    begin
      Result := ExpectedAfter(AResolver, ATree, AFileName, mBefore, 0, AWithArgs);
      if Result <> '' then
      begin
        Exit;
      end;
    end;
    // In eckigen Klammern: Index bzw. Element (T2).
    mOpen := OpenBracket(mTokens, mBefore);
    if (mOpen >= 0) and mTokens[mOpen].IsSymbol('[') then
    begin
      Exit(BracketType(AResolver, ATree, AFileName, mOpen, LastTokenBefore(mTokens, APosition)));
    end;
  end;
  if ArgumentType(AResolver, ATree, AFileName, APosition, Result) then
  begin
    Exit;
  end;
  mIndex := AssignmentBefore(mTokens, APosition);
  if mIndex = -1 then
  begin
    Result := ComparedType(AResolver, ATree, AFileName, APosition);
    // Weitere Operatoren (T2): in, to/downto, Rechenzeichen, Größenvergleich.
    if (Result = '') and (mBefore >= 0) then
    begin
      Result := OperatorType(AResolver, ATree, AFileName, mBefore);
    end;
    Exit;
  end;
  if mIndex >= 0 then
  begin
    Result := AssignedType(AResolver, ATree, AFileName, mIndex, APosition, AWithArgs);
  end;
end;

{ TCompletionContexts }

class function TCompletionContexts.Analyze(ATree: TSyntaxTree; const APosition: TTextPosition): TCompletionContext;
var
  mTokens: TArray<TPascalToken>;
  mLast: Integer;
  mNames: TArray<string>;
begin
  Result := Default(TCompletionContext);
  Result.Kind := TCompletionContextKind.None;
  if ATree = nil then
  begin
    Exit;
  end;
  mTokens := ATree.Tokens;
  mLast := LastTokenBefore(mTokens, APosition);
  Result.Offset := 0;
  if (mLast >= 0) and not ReadAtCursor(ATree, APosition, mLast, Result) then
  begin
    Exit;
  end;
  if (mLast >= 0) and mTokens[mLast].IsSymbol('.') then
  begin
    if ChainNames(mTokens, mLast, Result, mNames) then
    begin
      SetMember(mTokens, mLast, mNames, Result);
    end;
  end
  else if (mLast >= 0) and InUsesClause(mTokens, mLast) then
  begin
    Result.Kind := TCompletionContextKind.UsesClause;
  end
  else
  begin
    SetScope(ATree, mLast, Result);
  end;
end;

class function TCompletionContexts.ExpectedType(AResolver: TNameResolver; ATree: TSyntaxTree;
  const AFileName: string; const APosition: TTextPosition): string;
begin
  Result := ExpectedTypeOf(AResolver, ATree, AFileName, APosition, False);
end;

class function TCompletionContexts.ExpectedFullType(AResolver: TNameResolver; ATree: TSyntaxTree;
  const AFileName: string; const APosition: TTextPosition): string;
begin
  Result := ExpectedTypeOf(AResolver, ATree, AFileName, APosition, True);
end;

class function TCompletionContexts.AssignmentTarget(ATree: TSyntaxTree; const APosition: TTextPosition;
  out ANames: TArray<string>): Boolean;
var
  mIndex: Integer;
begin
  ANames := nil;
  Result := False;
  if ATree = nil then
  begin
    Exit;
  end;
  mIndex := AssignmentBefore(ATree.Tokens, APosition);
  Result := mIndex >= 0;
  if Result then
  begin
    ANames := TargetNames(ATree.Tokens, mIndex);
  end;
end;

/// <summary>Hängt die Wörter AWords an AList an, die dort noch fehlen.</summary>
procedure AddWords(var AList: TArray<string>; const AWords: array of string);
var
  mWord, mKnown: string;
  mFound: Boolean;
begin
  for mWord in AWords do
  begin
    mFound := False;
    for mKnown in AList do
    begin
      if SameText(mKnown, mWord) then
      begin
        mFound := True;
        Break;
      end;
    end;
    if not mFound then
    begin
      AList := AList + [mWord];
    end;
  end;
end;

class function TCompletionContexts.Keywords(APlace: TCompletionPlace): TArray<string>;
begin
  Result := nil;
  case APlace of
    TCompletionPlace.Statement:
      AddWords(Result, cStatementKeywords);
    TCompletionPlace.Declaration:
      AddWords(Result, cDeclarationKeywords);
    TCompletionPlace.ClassBody:
      AddWords(Result, cClassBodyKeywords);
  else
    // Übrige Werte bewusst ohne Wirkung.
  end;
end;

class function TCompletionContexts.Keywords(APlace: TCompletionPlace; ASpot: TCompletionSpot): TArray<string>;
begin
  Result := nil;
  // In einer property-Deklaration nur ihre Wörter: Ein neues Mitglied beginnt erst nach dem ";".
  case ASpot of
    TCompletionSpot.ClassProperty:
      begin
        AddWords(Result, cClassPropertyKeywords);
        Exit;
      end;
    TCompletionSpot.OtherProperty:
      begin
        AddWords(Result, cOtherPropertyKeywords);
        Exit;
      end;
    TCompletionSpot.DispProperty:
      begin
        AddWords(Result, cDispPropertyKeywords);
        Exit;
      end;
  else
    // Sonst die Wörter der Stelle und dazu die der genaueren Stelle.
  end;
  Result := Keywords(APlace);
  case ASpot of
    TCompletionSpot.StatementStart:
      AddWords(Result, cStatementStartKeywords);
    TCompletionSpot.ClassHead:
      AddWords(Result, cClassHeadKeywords);
    TCompletionSpot.ClassMethod:
      begin
        AddWords(Result, cClassMethodKeywords);
        AddWords(Result, cConventionKeywords);
        AddWords(Result, cHintKeywords);
      end;
    TCompletionSpot.RecordMethod:
      begin
        AddWords(Result, cRecordMethodKeywords);
        AddWords(Result, cConventionKeywords);
        AddWords(Result, cHintKeywords);
      end;
    TCompletionSpot.InterfaceMethod:
      begin
        AddWords(Result, cInterfaceMethodKeywords);
        AddWords(Result, cConventionKeywords);
        AddWords(Result, cHintKeywords);
      end;
    TCompletionSpot.DispMethod:
      AddWords(Result, cDispMethodKeywords);
    TCompletionSpot.InterfaceRoutine:
      begin
        AddWords(Result, cRoutineKeywords);
        AddWords(Result, cConventionKeywords);
        AddWords(Result, cHintKeywords);
      end;
    TCompletionSpot.Routine:
      begin
        AddWords(Result, cRoutineKeywords);
        AddWords(Result, cImplementationRoutineKeywords);
        AddWords(Result, cConventionKeywords);
        AddWords(Result, cHintKeywords);
      end;
  else
    // Plain: nur die Wörter der Stelle.
  end;
end;

class function TCompletionContexts.OnlyKeywords(ASpot: TCompletionSpot): Boolean;
begin
  Result := not (ASpot in [TCompletionSpot.Plain, TCompletionSpot.StatementStart]);
end;

end.
