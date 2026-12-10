unit dpcc.Common.Editing.SqlInCode;

// SQL einer Datenmenge aus dem Quelltext für FieldByName('…'), FindField('…')
// und ParamByName('…'): Im Rumpf der Routine, in dem die Schreibmarke steht,
// gilt die letzte Zuweisung vor ihr (Q.SQL.Text := …, Q.SQL.Add(…) in
// Reihenfolge, Q.SQL.Clear beginnt neu, Q.CommandText := …, FireDAC
// Q.Open('…') und Q.ExecSQL('…')). Sie geht dem SQL der Formulardatei vor und
// ist für zur Laufzeit erzeugte Datenmengen die einzige Quelle.
//
// Verkettete Literale (+, #13#10, sLineBreak) werden zusammengesetzt, einfache
// Zeichenketten-Konstanten der Unit eingesetzt. Jedes andere Stück (Variable,
// Format(…), Funktionsaufruf) ist unbekannt: Spalten gibt es dann nur, wenn die
// Spaltenliste vor dem ersten unbekannten Stück schon mit from endet;
// Platzhalter gelten aus den bekannten Stücken. Im Zweifel keine Namen.
//
// Grenzen: nur die eigene Routine, keine Analyse über Aufrufe hinweg; der Kopf
// der Routine wird höchstens cMaxRoutineLength Zeichen vor der Schreibmarke
// gesucht.
//
// "with Q do": Im Rumpf eines with, dessen einziges Ziel Q ist, zählen auch
// SQL.Text := …, SQL.Add(…), SQL.Clear, CommandText := …, Open('…') und
// ExecSQL('…') ohne Q davor. Es zählt das innerste with um die Anweisung; nennt
// ein with mehrere Ziele und ist Q darunter, oder steht die Anweisung in einem
// inneren with mit anderem Ziel, ist der Text danach unbekannt (keine Spalten).
// WithTarget liefert das Ziel des innersten with an der Schreibmarke für
// FieldByName('…') ohne Datenmenge davor; mehrere Ziele, ein Ziel, das kein
// Name ist (Aufruf, Typumwandlung), oder kein with: keins.

interface

uses
  System.SysUtils;

type
  /// <summary>SQL-Text einer Datenmenge aus dem Quelltext der Routine an der Schreibmarke.</summary>
  TCodeSql = record
    /// <summary>Vor der Schreibmarke steht eine Zuweisung an die Datenmenge (SQL.Text, SQL.Add, SQL.Clear,
    /// CommandText, Open('…'), ExecSQL('…')).</summary>
    Found: Boolean;
    /// <summary>Text zur Anzeige; ein unbekanntes Stück steht als "…" darin.</summary>
    Text: string;
    /// <summary>Text für die Spalten: ohne unbekanntes Stück der ganze Text, sonst der Teil vor dem ersten, wenn die
    /// Spaltenliste darin schon mit from endet; sonst ''.</summary>
    ColumnSql: string;
    /// <summary>Text für die :Platzhalter: unbekannte Stücke als Leerzeichen; ein Platzhalter, den ein unbekanntes
    /// Stück fortsetzen könnte, fehlt.</summary>
    ParamSql: string;
    /// <summary>Zeile (0-basiert im ganzen Text) der Anweisung, mit der der gültige Text beginnt (SQL.Text :=,
    /// CommandText :=, Open('…'), SQL.Clear, das erste SQL.Add); -1 ohne Fund.</summary>
    Line: Integer;
  end;

  TSqlInCode = class
  public const
    /// <summary>So weit (Zeichen) vor der Schreibmarke wird der Kopf der Routine gesucht.</summary>
    cMaxRoutineLength = 100000;
    /// <summary>Bis zu dieser Länge der Unit werden benannte Konstanten eingesetzt.</summary>
    cMaxUnitLength = 500000;
    /// <summary>So viele Routinenköpfe am Zeilenanfang werden rückwärts versucht (lokale Routinen ohne
    /// Einrückung).</summary>
    cMaxHeaders = 8;
    /// <summary>Anzeige eines unbekannten Stücks.</summary>
    cUnknownPiece = '…';
  public
    /// <summary>Letzte Zuweisung des SQL-Textes an ADataSet ("qryOrders" oder "DM.qryOrders", im Quelltext auch mit
    /// "Self." davor) im Rumpf der Routine, in dem die Schreibmarke (ALine, ACharacter, 0-basiert) steht, vor ihr.
    /// Found = False ohne Zuweisung, außerhalb eines Rumpfs und ohne Routinenkopf in Reichweite.</summary>
    class function Find(const AText: string; ALine, ACharacter: Integer; const ADataSet: string): TCodeSql; static;
    /// <summary>Einziges Ziel des innersten "with … do", in dessen Anweisung die Schreibmarke (ALine, ACharacter,
    /// 0-basiert) im Rumpf einer Routine steht, als Name ("qryOrders", "DM.qryOrders"; ohne "Self."). False ohne
    /// with, bei mehreren Zielen und bei einem Ziel, das kein Name ist (Aufruf, Typumwandlung, Index).</summary>
    class function WithTarget(const AText: string; ALine, ACharacter: Integer; out ATarget: string): Boolean;
      static;
    /// <summary>Endet die SELECT-Liste hinter dem ersten select auf Klammerebene 0 mit from, into oder ";"?
    /// Strings und Kommentare zählen nicht.</summary>
    class function ColumnListClosed(const ASql: string): Boolean; static;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Text.Chars;

type
  TTokens = TArray<TPascalToken>;

  /// <summary>Stück eines verketteten Ausdrucks: bekannter Text oder unbekannt.</summary>
  TPiece = record
    Known: Boolean;
    Text: string;
  end;

  TPieces = TArray<TPiece>;

  /// <summary>Routine beim Durchlaufen: Index ihres begin (-1 im Deklarationsteil) und Tiefe der Blöcke.</summary>
  TFrame = record
    BodyStart: Integer;
    Depth: Integer;
  end;

  /// <summary>Token der ganzen Unit für die Konstanten; erst beim ersten Bedarf gelesen.</summary>
  TConstants = record
    Text: string;
    Loaded: Boolean;
    Tokens: TTokens;
  end;

  {$SCOPEDENUMS ON}
  /// <summary>Bezug einer Anweisung ohne Datenmenge davor auf ADataSet über die offenen with: keiner, sicher (das
  /// innerste with hat nur dieses Ziel) oder unklar (ADataSet ist Ziel eines with, aber nicht das einzige des
  /// innersten).</summary>
  TWithMatch = (None, Same, Unclear);
  {$SCOPEDENUMS OFF}

  /// <summary>Offenes "with … do" beim Durchlaufen: seine Ziele ('' für ein Ziel, das kein Name ist) und der Stand
  /// seiner Anweisung.</summary>
  TWithScope = record
    Targets: TArray<string>;
    /// <summary>Offene Blöcke (begin, case, try, asm, repeat) seit Beginn der Anweisung.</summary>
    Depth: Integer;
    /// <summary>if auf Ebene 0 ohne zugehöriges else.</summary>
    Ifs: Integer;
    /// <summary>Die Anweisung beginnt mit begin, try, case oder asm und endet mit deren end.</summary>
    Block: Boolean;
    /// <summary>Das erste Token der Anweisung ist gelesen.</summary>
    Started: Boolean;
  end;

  /// <summary>Offene with-Anweisungen beim Durchlaufen der Token in Reihenfolge (Step je Token, keins auslassen).
  /// </summary>
  TWithTracker = record
    /// <summary>Offene with, das innerste zuletzt.</summary>
    Scopes: TArray<TWithScope>;
    /// <summary>Gelesener Kopf eines with; seine Anweisung beginnt hinter dem do an Index PendingDo (-1 ohne).
    /// </summary>
    Pending: TWithScope;
    PendingDo: Integer;
    procedure Init;
    procedure Step(const ATokens: TTokens; AIndex: Integer);
    function MatchOf(const ADataSet: string): TWithMatch;
  end;

const
  cRoutineWords: array[0..4] of string = ('procedure', 'function', 'constructor', 'destructor', 'operator');
  /// <summary>Höchste Schachtelung von Konstanten, die aus Konstanten bestehen.</summary>
  cMaxConstantDepth = 4;
  /// <summary>So viele Token liest dpcc höchstens im Kopf eines with (bis zum do).</summary>
  cMaxWithHeader = 64;

function Piece(AKnown: Boolean; const AText: string): TPiece;
begin
  Result.Known := AKnown;
  Result.Text := AText;
end;

/// <summary>Token ohne Kommentare und Direktiven.</summary>
function CodeTokens(const AText: string): TTokens;
var
  mAll: TTokens;
  mToken: TPascalToken;
  mCount: Integer;
begin
  mAll := TPascalLexer.Tokenize(AText);
  SetLength(Result, Length(mAll));
  mCount := 0;
  for mToken in mAll do
  begin
    if not (mToken.Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive]) then
    begin
      Result[mCount] := mToken;
      Inc(mCount);
    end;
  end;
  SetLength(Result, mCount);
end;

/// <summary>Ist ATokens[ACursor] das Wort bzw. Zeichen AText? Dann weiter.</summary>
function Take(const ATokens: TTokens; var ACursor: Integer; const AText: string): Boolean;
begin
  Result := (ACursor <= High(ATokens)) and SameText(ATokens[ACursor].Text, AText);
  if Result then
  begin
    Inc(ACursor);
  end;
end;

/// <summary>Offset (0-basiert) von Zeile ALine, Spalte ACharacter; -1 außerhalb des Texts.</summary>
function OffsetOf(const AText: string; ALine, ACharacter: Integer): Integer;
var
  mIndex, mLine: Integer;
begin
  Result := -1;
  if (ALine < 0) or (ACharacter < 0) then
  begin
    Exit;
  end;
  mLine := 0;
  mIndex := 1;
  while (mLine < ALine) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mIndex);
  end;
  if mLine = ALine then
  begin
    Result := Min(mIndex - 1 + ACharacter, Length(AText));
  end;
end;

/// <summary>Wort aus Buchstaben ab AIndex; AIndex steht danach dahinter.</summary>
function ReadLetters(const AText: string; var AIndex: Integer): string;
var
  mStart: Integer;
begin
  mStart := AIndex;
  while (AIndex <= Length(AText)) and CharInSet(AText[AIndex], ['A'..'Z', 'a'..'z']) do
  begin
    Inc(AIndex);
  end;
  Result := Copy(AText, mStart, AIndex - mStart);
end;

/// <summary>Beginnt an AStart (Zeilenanfang) ohne Einrückung ein Routinenkopf (procedure, class function …)?
/// </summary>
function IsHeaderLine(const AText: string; AStart: Integer): Boolean;
var
  mIndex: Integer;
  mWord: string;
begin
  mIndex := AStart;
  mWord := ReadLetters(AText, mIndex);
  if SameText(mWord, 'class') then
  begin
    while (mIndex <= Length(AText)) and CharInSet(AText[mIndex], [' ', #9]) do
    begin
      Inc(mIndex);
    end;
    mWord := ReadLetters(AText, mIndex);
  end;
  Result := MatchText(mWord, cRoutineWords) and (mIndex <= Length(AText)) and
    CharInSet(AText[mIndex], [' ', #9, #10, #13, ';', '(']);
end;

/// <summary>Anfänge (1-basiert) der Zeilen mit Routinenkopf vor AOffset, der nächste zuerst; höchstens
/// cMaxHeaders und nicht weiter als cMaxRoutineLength Zeichen zurück.</summary>
function HeaderStarts(const AText: string; AOffset: Integer): TArray<Integer>;
var
  mIndex, mLimit: Integer;
begin
  Result := nil;
  mLimit := Max(1, AOffset - TSqlInCode.cMaxRoutineLength);
  mIndex := AOffset;
  while (mIndex >= mLimit) and (Length(Result) < TSqlInCode.cMaxHeaders) do
  begin
    if ((mIndex = 1) or (AText[mIndex - 1] = #10)) and IsHeaderLine(AText, mIndex) then
    begin
      Result := Result + [mIndex];
    end;
    Dec(mIndex);
  end;
end;

/// <summary>Index des ersten Tokens ab AOffset (0-basiert im gelesenen Ausschnitt).</summary>
function TokenIndex(const ATokens: TTokens; AOffset: Integer): Integer;
begin
  Result := 0;
  while (Result <= High(ATokens)) and (ATokens[Result].Offset < AOffset) do
  begin
    Inc(Result);
  end;
end;

function IsRoutineKeyword(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsKeyword('procedure') or AToken.IsKeyword('function') or AToken.IsKeyword('constructor') or
    AToken.IsKeyword('destructor');
end;

/// <summary>Beginnt im Rumpf einen Block, den ein end schließt?</summary>
function OpensBlock(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsKeyword('begin') or AToken.IsKeyword('case') or AToken.IsKeyword('try') or
    AToken.IsKeyword('asm');
end;

/// <summary>Index des begin der innersten Routine, deren Rumpf am Ende von ATokens offen ist, wenn der Kopf an
/// AFirst steht; -1, wenn der Rumpf vorher endet oder das Ende im Deklarationsteil liegt. Lokale Routinen (hinter
/// ";" im Deklarationsteil) haben ihren eigenen Rumpf; anonyme Methoden gehören zur umgebenden Routine.</summary>
function BodyStart(const ATokens: TTokens; AFirst: Integer): Integer;
var
  mStack: TArray<TFrame>;
  mFrame: TFrame;
  mIndex, mTop: Integer;
begin
  mFrame.BodyStart := -1;
  mFrame.Depth := 0;
  mStack := [mFrame];
  for mIndex := AFirst + 1 to High(ATokens) do
  begin
    mTop := High(mStack);
    if mTop < 0 then
    begin
      Exit(-1);
    end;
    if mStack[mTop].BodyStart < 0 then
    begin
      if ATokens[mIndex].IsKeyword('begin') or ATokens[mIndex].IsKeyword('asm') then
      begin
        mStack[mTop].BodyStart := mIndex;
        mStack[mTop].Depth := 1;
      end
      else if IsRoutineKeyword(ATokens[mIndex]) and ATokens[mIndex - 1].IsSymbol(';') then
      begin
        mStack := mStack + [mFrame];
      end
      else if (mTop > 0) and (SameText(ATokens[mIndex].Text, 'forward') or
        SameText(ATokens[mIndex].Text, 'external')) then
      begin
        SetLength(mStack, mTop);
      end;
    end
    else if OpensBlock(ATokens[mIndex]) then
    begin
      Inc(mStack[mTop].Depth);
    end
    else if ATokens[mIndex].IsKeyword('end') then
    begin
      Dec(mStack[mTop].Depth);
      if mStack[mTop].Depth = 0 then
      begin
        SetLength(mStack, mTop);
      end;
    end;
  end;
  Result := -1;
  if Length(mStack) > 0 then
  begin
    Result := mStack[High(mStack)].BodyStart;
  end;
end;

/// <summary>Text eines Literal-Tokens: 'Text', #13#10 oder sLineBreak; False bei allem anderen.</summary>
function LiteralText(const AToken: TPascalToken; out AText: string): Boolean;
begin
  AText := '';
  case AToken.Kind of
    TPascalTokenKind.StringLiteral:
      Result := TStringLiterals.PlainText(AToken.Text, AText);
    TPascalTokenKind.CharLiteral:
      Result := TStringLiterals.PlainText('''''' + AToken.Text, AText);
    TPascalTokenKind.Identifier:
      begin
        Result := SameText(AToken.Text, 'sLineBreak');
        if Result then
        begin
          AText := TStringLiterals.cPlainLineBreak;
        end;
      end;
  else
    Result := False;
  end;
end;

function DepthChange(const AToken: TPascalToken): Integer;
begin
  Result := 0;
  if AToken.IsSymbol('(') or AToken.IsSymbol('[') then
  begin
    Result := 1;
  end
  else if AToken.IsSymbol(')') or AToken.IsSymbol(']') then
  begin
    Result := -1;
  end;
end;

/// <summary>Endet der Ausdruck vor AToken? Ein Argument endet an "," oder ")", eine Zuweisung an ";" oder einem
/// Wort, das die Anweisung abschließt.</summary>
function IsExpressionEnd(const AToken: TPascalToken; ADepth: Integer; AArgument: Boolean): Boolean;
begin
  if ADepth <> 0 then
  begin
    Exit(ADepth < 0);
  end;
  if AArgument then
  begin
    Result := AToken.IsSymbol(',') or AToken.IsSymbol(')');
  end
  else
  begin
    Result := AToken.IsSymbol(';') or AToken.IsKeyword('else') or AToken.IsKeyword('end') or
      AToken.IsKeyword('except') or AToken.IsKeyword('finally') or AToken.IsKeyword('until');
  end;
end;

function Pieces(const ATokens: TTokens; var ACursor: Integer; AArgument: Boolean; var AConstants: TConstants;
  ADepth: Integer): TPieces; forward;

/// <summary>Sind alle Stücke bekannt? AText: ihr Text.</summary>
function AllKnown(const APieces: TPieces; out AText: string): Boolean;
var
  mPiece: TPiece;
begin
  AText := '';
  for mPiece in APieces do
  begin
    if not mPiece.Known then
    begin
      Exit(False);
    end;
    AText := AText + mPiece.Text;
  end;
  Result := True;
end;

/// <summary>Leitet ein Token in einem const- bzw. resourcestring-Abschnitt einen anderen Abschnitt ein?</summary>
function EndsConstSection(const AToken: TPascalToken): Boolean;
const
  cWords: array[0..15] of string = ('var', 'threadvar', 'type', 'begin', 'procedure', 'function', 'constructor',
    'destructor', 'implementation', 'interface', 'initialization', 'finalization', 'end', 'class', 'property',
    'label');
var
  mWord: string;
begin
  for mWord in cWords do
  begin
    if AToken.IsKeyword(mWord) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Text der einfachen Zeichenketten-Konstante AName der Unit (const oder resourcestring, auch mit Typ);
/// False ohne, bei einem Wert, der kein Literal ist, und bei zwei Konstanten gleichen Namens mit verschiedenem
/// Text.</summary>
function ConstantText(var AConstants: TConstants; const AName: string; ADepth: Integer; out AText: string): Boolean;
var
  mIndex, mCursor, mParens: Integer;
  mInConst: Boolean;
  mToken: TPascalToken;
  mValue: string;
begin
  AText := '';
  Result := False;
  if ADepth > cMaxConstantDepth then
  begin
    Exit;
  end;
  if not AConstants.Loaded then
  begin
    AConstants.Loaded := True;
    if Length(AConstants.Text) <= TSqlInCode.cMaxUnitLength then
    begin
      AConstants.Tokens := CodeTokens(AConstants.Text);
    end;
  end;
  mInConst := False;
  mParens := 0;
  for mIndex := 0 to High(AConstants.Tokens) do
  begin
    mToken := AConstants.Tokens[mIndex];
    // In Klammern: const-Parameter mit Vorgabewert sind keine Konstanten.
    mParens := mParens + DepthChange(mToken);
    if mParens > 0 then
    begin
      Continue;
    end;
    if mToken.IsKeyword('const') or mToken.IsKeyword('resourcestring') then
    begin
      mInConst := True;
    end
    else if EndsConstSection(mToken) then
    begin
      mInConst := False;
    end
    else if mInConst and (mIndex > 0) and (mToken.Kind = TPascalTokenKind.Identifier) and
      SameText(mToken.Text, AName) and (AConstants.Tokens[mIndex - 1].IsSymbol(';') or
      AConstants.Tokens[mIndex - 1].IsKeyword('const') or AConstants.Tokens[mIndex - 1].IsKeyword('resourcestring')) then
    begin
      mCursor := mIndex + 1;
      // Typisierte Konstante: "Name: string = '…'".
      if Take(AConstants.Tokens, mCursor, ':') then
      begin
        while (mCursor <= High(AConstants.Tokens)) and not AConstants.Tokens[mCursor].IsSymbol('=') and
          not AConstants.Tokens[mCursor].IsSymbol(';') do
        begin
          Inc(mCursor);
        end;
      end;
      if not Take(AConstants.Tokens, mCursor, '=') then
      begin
        Continue;
      end;
      if not AllKnown(Pieces(AConstants.Tokens, mCursor, False, AConstants, ADepth + 1), mValue) or
        (Result and (mValue <> AText)) then
      begin
        AText := '';
        Exit(False);
      end;
      AText := mValue;
      Result := True;
    end;
  end;
end;

/// <summary>Stück aus den Token AFirst..ALast: verkettete Literale, sonst eine Konstante der Unit, sonst
/// unbekannt.</summary>
function Evaluate(const ATokens: TTokens; AFirst, ALast: Integer; var AConstants: TConstants;
  ADepth: Integer): TPiece;
var
  mIndex: Integer;
  mText: string;
begin
  Result := Piece(True, '');
  if (AFirst = ALast) and (ATokens[AFirst].Kind = TPascalTokenKind.Identifier) and
    not SameText(ATokens[AFirst].Text, 'sLineBreak') then
  begin
    Result.Known := ConstantText(AConstants, ATokens[AFirst].Text, ADepth, Result.Text);
    Exit;
  end;
  for mIndex := AFirst to ALast do
  begin
    if not LiteralText(ATokens[mIndex], mText) then
    begin
      Exit(Piece(False, ''));
    end;
    Result.Text := Result.Text + mText;
  end;
end;

/// <summary>Stücke des Ausdrucks ab ACursor, an "+" auf Klammerebene 0 getrennt; ACursor steht danach auf dem
/// Token hinter dem Ausdruck. AArgument: erstes Argument eines Aufrufs.</summary>
function Pieces(const ATokens: TTokens; var ACursor: Integer; AArgument: Boolean; var AConstants: TConstants;
  ADepth: Integer): TPieces;
var
  mStart, mDepth: Integer;
begin
  Result := nil;
  mStart := ACursor;
  mDepth := 0;
  while (ACursor <= High(ATokens)) and not IsExpressionEnd(ATokens[ACursor], mDepth, AArgument) do
  begin
    if (mDepth = 0) and ATokens[ACursor].IsSymbol('+') then
    begin
      if ACursor > mStart then
      begin
        Result := Result + [Evaluate(ATokens, mStart, ACursor - 1, AConstants, ADepth)];
      end;
      mStart := ACursor + 1;
    end
    else
    begin
      Inc(mDepth, DepthChange(ATokens[ACursor]));
      // ")" der umgebenden Klammer gehört nicht zum Ausdruck.
      if mDepth < 0 then
      begin
        Break;
      end;
    end;
    Inc(ACursor);
  end;
  if ACursor > mStart then
  begin
    Result := Result + [Evaluate(ATokens, mStart, ACursor - 1, AConstants, ADepth)];
  end;
end;

/// <summary>Stehen ab ACursor die Teile von AName, wahlweise mit "Self." davor, und nicht hinter einem anderen
/// Punkt? ACursor steht danach hinter dem Namen.</summary>
function MatchDataSet(const ATokens: TTokens; var ACursor: Integer; const AName: string): Boolean;
var
  mParts: TArray<string>;
  mIndex, mPart: Integer;
begin
  mIndex := ACursor;
  if (mIndex > 0) and ATokens[mIndex - 1].IsSymbol('.') then
  begin
    Exit(False);
  end;
  if SameText(ATokens[mIndex].Text, 'Self') and (mIndex < High(ATokens)) and ATokens[mIndex + 1].IsSymbol('.') then
  begin
    Inc(mIndex, 2);
  end;
  mParts := AName.Split(['.']);
  for mPart := 0 to High(mParts) do
  begin
    if (mPart > 0) and not Take(ATokens, mIndex, '.') then
    begin
      Exit(False);
    end;
    if (mIndex > High(ATokens)) or (ATokens[mIndex].Kind <> TPascalTokenKind.Identifier) or
      not SameText(ATokens[mIndex].Text, mParts[mPart]) then
    begin
      Exit(False);
    end;
    Inc(mIndex);
  end;
  ACursor := mIndex;
  Result := Length(mParts) > 0;
end;

/// <summary>Ist der Ausdruck leer bzw. das leere Literal ('')?</summary>
function IsEmptyText(const APieces: TPieces): Boolean;
var
  mText: string;
begin
  Result := AllKnown(APieces, mText) and (mText = '');
end;

/// <summary>Wertet die Anweisung hinter "Name." ab ACursor aus; False, wenn sie den SQL-Text nicht setzt.</summary>
function Apply(const ATokens: TTokens; var ACursor: Integer; var AConstants: TConstants;
  var APieces: TPieces): Boolean;
var
  mExpression: TPieces;
begin
  Result := True;
  if Take(ATokens, ACursor, 'SQL') then
  begin
    if Take(ATokens, ACursor, ':=') then
    begin
      // Ganze Liste aus einer anderen: unbekannt.
      APieces := [Piece(False, '')];
    end
    else if not Take(ATokens, ACursor, '.') then
    begin
      Result := False;
    end
    else if Take(ATokens, ACursor, 'Text') and Take(ATokens, ACursor, ':=') then
    begin
      APieces := Pieces(ATokens, ACursor, False, AConstants, 0);
    end
    else if Take(ATokens, ACursor, 'Add') and Take(ATokens, ACursor, '(') then
    begin
      mExpression := Pieces(ATokens, ACursor, True, AConstants, 0);
      if APieces <> nil then
      begin
        APieces := APieces + [Piece(True, TStringLiterals.cPlainLineBreak)];
      end;
      APieces := APieces + mExpression;
    end
    else if Take(ATokens, ACursor, 'Clear') then
    begin
      APieces := nil;
    end
    else
    begin
      Result := False;
    end;
  end
  else if Take(ATokens, ACursor, 'CommandText') and Take(ATokens, ACursor, ':=') then
  begin
    APieces := Pieces(ATokens, ACursor, False, AConstants, 0);
  end
  else if (Take(ATokens, ACursor, 'Open') or Take(ATokens, ACursor, 'ExecSQL')) and Take(ATokens, ACursor, '(') then
  begin
    // FireDAC: Open('select …') bzw. ExecSQL('…', […]); Open('') behält die Anweisung.
    mExpression := Pieces(ATokens, ACursor, True, AConstants, 0);
    Result := not IsEmptyText(mExpression);
    if Result then
    begin
      APieces := mExpression;
    end;
  end
  else
  begin
    Result := False;
  end;
end;

/// <summary>ASql ohne den Namen eines Platzhalters am Ende (":Na"), den ein unbekanntes Stück fortsetzen könnte.
/// </summary>
function WithoutOpenParam(const ASql: string): string;
var
  mIndex: Integer;
begin
  Result := ASql;
  mIndex := Length(Result);
  while (mIndex > 0) and TTextChars.IsIdentChar(Result[mIndex]) do
  begin
    Dec(mIndex);
  end;
  if (mIndex > 0) and (mIndex < Length(Result)) and (Result[mIndex] = ':') then
  begin
    SetLength(Result, mIndex);
  end;
end;

/// <summary>Anzeige-, Spalten- und Platzhaltertext aus den Stücken.</summary>
function Compose(const APieces: TPieces): TCodeSql;
var
  mPiece: TPiece;
  mKnown: Boolean;
  mPrefix: string;
begin
  Result := Default(TCodeSql);
  Result.Found := True;
  mKnown := True;
  mPrefix := '';
  for mPiece in APieces do
  begin
    if mPiece.Known then
    begin
      Result.Text := Result.Text + mPiece.Text;
      Result.ParamSql := Result.ParamSql + mPiece.Text;
      if mKnown then
      begin
        mPrefix := mPrefix + mPiece.Text;
      end;
    end
    else
    begin
      Result.Text := Result.Text + TSqlInCode.cUnknownPiece;
      Result.ParamSql := WithoutOpenParam(Result.ParamSql) + ' ';
      mKnown := False;
    end;
  end;
  if mKnown or TSqlInCode.ColumnListClosed(mPrefix) then
  begin
    Result.ColumnSql := mPrefix;
  end;
end;

/// <summary>"Self.Q" → "Q".</summary>
function WithoutSelf(const AName: string): string;
begin
  Result := AName;
  if StartsText('Self.', Result) then
  begin
    Delete(Result, 1, 5);
  end;
end;

/// <summary>Name aus den Token AFirst..ALast ("DM.qryOrders", ohne "Self."); '' bei allem anderen (Aufruf,
/// Typumwandlung, Index, Self allein).</summary>
function ChainText(const ATokens: TTokens; AFirst, ALast: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  if (ALast < AFirst) or ((ALast - AFirst) mod 2 <> 0) then
  begin
    Exit;
  end;
  for mIndex := AFirst to ALast do
  begin
    if (mIndex - AFirst) mod 2 = 0 then
    begin
      if ATokens[mIndex].Kind <> TPascalTokenKind.Identifier then
      begin
        Exit('');
      end;
      Result := Result + ATokens[mIndex].Text;
    end
    else if ATokens[mIndex].IsSymbol('.') then
    begin
      Result := Result + '.';
    end
    else
    begin
      Exit('');
    end;
  end;
  Result := WithoutSelf(Result);
  if SameText(Result, 'Self') then
  begin
    Result := '';
  end;
end;

/// <summary>Liest den Kopf des with an AIndex: Ziele, an "," auf Klammerebene 0 getrennt, bis zum do (ADo). False
/// ohne do in den nächsten cMaxWithHeader Token (etwa die Schreibmarke im Kopf).</summary>
function ReadWithHeader(const ATokens: TTokens; AIndex: Integer; out AScope: TWithScope; out ADo: Integer): Boolean;
var
  mIndex, mStart, mDepth: Integer;
begin
  AScope := Default(TWithScope);
  ADo := -1;
  mStart := AIndex + 1;
  mDepth := 0;
  mIndex := mStart;
  while (mIndex <= High(ATokens)) and (mIndex <= AIndex + cMaxWithHeader) do
  begin
    if (mDepth = 0) and (ATokens[mIndex].IsKeyword('do') or ATokens[mIndex].IsSymbol(',')) then
    begin
      AScope.Targets := AScope.Targets + [ChainText(ATokens, mStart, mIndex - 1)];
      mStart := mIndex + 1;
      if ATokens[mIndex].IsKeyword('do') then
      begin
        ADo := mIndex;
        Exit(True);
      end;
    end
    else
    begin
      Inc(mDepth, DepthChange(ATokens[mIndex]));
    end;
    Inc(mIndex);
  end;
  Result := False;
end;

/// <summary>Beendet AToken die Anweisung von AScope? Sie endet an ";", except und finally auf Ebene 0, an einem
/// end bzw. until, das einen äußeren Block schließt, an einem else ohne eigenes if und mit dem end des Blocks, mit
/// dem sie beginnt.</summary>
function EndsScope(var AScope: TWithScope; const AToken: TPascalToken): Boolean;
var
  mFirst: Boolean;
begin
  Result := False;
  mFirst := not AScope.Started;
  AScope.Started := True;
  if AToken.IsKeyword('begin') or AToken.IsKeyword('case') or AToken.IsKeyword('try') or AToken.IsKeyword('asm') or
    AToken.IsKeyword('repeat') then
  begin
    if mFirst then
    begin
      AScope.Block := not AToken.IsKeyword('repeat');
    end;
    Inc(AScope.Depth);
  end
  else if AToken.IsKeyword('end') or AToken.IsKeyword('until') then
  begin
    if AScope.Depth = 0 then
    begin
      Exit(True);
    end;
    Dec(AScope.Depth);
    Result := (AScope.Depth = 0) and AScope.Block;
  end
  else if AScope.Depth = 0 then
  begin
    if AToken.IsSymbol(';') or AToken.IsKeyword('except') or AToken.IsKeyword('finally') then
    begin
      Result := True;
    end
    else if AToken.IsKeyword('if') then
    begin
      Inc(AScope.Ifs);
    end
    else if AToken.IsKeyword('else') then
    begin
      if AScope.Ifs = 0 then
      begin
        Exit(True);
      end;
      Dec(AScope.Ifs);
    end;
  end;
end;

{ TWithTracker }

procedure TWithTracker.Init;
begin
  Scopes := nil;
  Pending := Default(TWithScope);
  PendingDo := -1;
end;

procedure TWithTracker.Step(const ATokens: TTokens; AIndex: Integer);
var
  mIndex, mCount, mDo: Integer;
  mScope: TWithScope;
begin
  if AIndex = PendingDo then
  begin
    // Hinter dem do beginnt die Anweisung des with.
    Scopes := Scopes + [Pending];
    Pending := Default(TWithScope);
    PendingDo := -1;
    Exit;
  end;
  mCount := 0;
  for mIndex := 0 to High(Scopes) do
  begin
    mScope := Scopes[mIndex];
    if not EndsScope(mScope, ATokens[AIndex]) then
    begin
      Scopes[mCount] := mScope;
      Inc(mCount);
    end;
  end;
  SetLength(Scopes, mCount);
  if (PendingDo < 0) and ATokens[AIndex].IsKeyword('with') and ReadWithHeader(ATokens, AIndex, mScope, mDo) then
  begin
    Pending := mScope;
    PendingDo := mDo;
  end;
end;

function TWithTracker.MatchOf(const ADataSet: string): TWithMatch;
var
  mIndex: Integer;
  mName: string;
begin
  Result := TWithMatch.None;
  if Length(Scopes) = 0 then
  begin
    Exit;
  end;
  mName := WithoutSelf(ADataSet);
  if (Length(Scopes[High(Scopes)].Targets) = 1) and SameText(Scopes[High(Scopes)].Targets[0], mName) then
  begin
    Exit(TWithMatch.Same);
  end;
  for mIndex := 0 to High(Scopes) do
  begin
    if MatchText(mName, Scopes[mIndex].Targets) then
    begin
      Exit(TWithMatch.Unclear);
    end;
  end;
end;

/// <summary>Token vom Kopf der Routine bis zur Schreibmarke (ALine, ACharacter) und Index des begin ihres Rumpfs;
/// False außerhalb eines Rumpfs und ohne Routinenkopf in Reichweite. ABase: Anfang (1-basiert) der Token in AText.
/// </summary>
function RoutineTokens(const AText: string; ALine, ACharacter: Integer; out ATokens: TTokens;
  out ABody, ABase: Integer): Boolean;
var
  mOffset, mStart, mIndex: Integer;
  mStarts: TArray<Integer>;
begin
  ATokens := nil;
  ABody := -1;
  ABase := 0;
  mOffset := OffsetOf(AText, ALine, ACharacter);
  if mOffset <= 0 then
  begin
    Exit(False);
  end;
  mStarts := HeaderStarts(AText, mOffset);
  if mStarts = nil then
  begin
    Exit(False);
  end;
  // Ein Ausschnitt vom entferntesten Kopf bis zur Schreibmarke; der nächste Kopf, dessen Rumpf dort offen ist, gilt.
  ABase := mStarts[High(mStarts)];
  ATokens := CodeTokens(Copy(AText, ABase, mOffset - ABase + 1));
  for mStart in mStarts do
  begin
    mIndex := TokenIndex(ATokens, mStart - ABase);
    if mIndex <= High(ATokens) then
    begin
      ABody := BodyStart(ATokens, mIndex);
    end;
    if ABody >= 0 then
    begin
      Break;
    end;
  end;
  Result := ABody >= 0;
end;

/// <summary>Ist die Anweisung ab AIndex ein SQL.Add(…)?</summary>
function IsAdd(const ATokens: TTokens; AIndex: Integer): Boolean;
begin
  Result := (AIndex + 2 <= High(ATokens)) and SameText(ATokens[AIndex].Text, 'SQL') and
    ATokens[AIndex + 1].IsSymbol('.') and SameText(ATokens[AIndex + 2].Text, 'Add');
end;

/// <summary>Zeile (0-basiert) in AText, in der das Token ATokens[AIndex] eines Ausschnitts ab ABase steht.</summary>
function LineOf(const AText: string; ABase: Integer; const ATokens: TTokens; AIndex: Integer): Integer;
var
  mIndex: Integer;
begin
  Result := ATokens[AIndex].StartPos.Line;
  for mIndex := 1 to ABase - 1 do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(Result);
    end;
  end;
end;

{ TSqlInCode }

class function TSqlInCode.Find(const AText: string; ALine, ACharacter: Integer; const ADataSet: string): TCodeSql;
var
  mBase, mBody, mIndex, mCursor, mStepped, mStatement, mLineToken: Integer;
  mTokens: TTokens;
  mPieces, mBefore: TPieces;
  mConstants: TConstants;
  mFound: Boolean;
  mTracker: TWithTracker;
  mMatch: TWithMatch;
begin
  Result := Default(TCodeSql);
  Result.Line := -1;
  if (ADataSet = '') or not RoutineTokens(AText, ALine, ACharacter, mTokens, mBody, mBase) then
  begin
    Exit;
  end;
  mConstants.Text := AText;
  mConstants.Loaded := False;
  mConstants.Tokens := nil;
  mPieces := nil;
  mFound := False;
  mLineToken := -1;
  mTracker.Init;
  mStepped := mBody;
  mIndex := mBody + 1;
  while mIndex <= High(mTokens) do
  begin
    // Jedes Token geht durch die with-Verfolgung, auch die, die eine Zuweisung überspringt.
    while mStepped < mIndex do
    begin
      Inc(mStepped);
      mTracker.Step(mTokens, mStepped);
    end;
    mCursor := mIndex;
    mMatch := TWithMatch.None;
    if MatchDataSet(mTokens, mCursor, ADataSet) and Take(mTokens, mCursor, '.') then
    begin
      mMatch := TWithMatch.Same;
    end
    else
    begin
      // Ohne Datenmenge davor nur im Rumpf eines with, das sie nennt.
      mCursor := mIndex;
      if (mTokens[mIndex].Kind = TPascalTokenKind.Identifier) and
        ((mIndex = 0) or not mTokens[mIndex - 1].IsSymbol('.')) then
      begin
        mMatch := mTracker.MatchOf(ADataSet);
      end;
    end;
    mStatement := mCursor;
    mBefore := mPieces;
    if (mMatch <> TWithMatch.None) and Apply(mTokens, mCursor, mConstants, mPieces) then
    begin
      mFound := True;
      if mMatch = TWithMatch.Unclear then
      begin
        // Mehrere Ziele oder ein inneres with mit anderem Ziel: Der Text ist danach unbekannt.
        mPieces := [Piece(False, '')];
      end;
      if (mBefore = nil) or not IsAdd(mTokens, mStatement) then
      begin
        mLineToken := mIndex;
      end;
      mIndex := Max(mCursor, mIndex + 1);
    end
    else
    begin
      Inc(mIndex);
    end;
  end;
  if mFound then
  begin
    Result := Compose(mPieces);
    Result.Line := LineOf(AText, mBase, mTokens, mLineToken);
  end;
end;

class function TSqlInCode.WithTarget(const AText: string; ALine, ACharacter: Integer; out ATarget: string): Boolean;
var
  mTokens: TTokens;
  mBody, mBase, mIndex: Integer;
  mTracker: TWithTracker;
begin
  ATarget := '';
  if not RoutineTokens(AText, ALine, ACharacter, mTokens, mBody, mBase) then
  begin
    Exit(False);
  end;
  mTracker.Init;
  for mIndex := mBody + 1 to High(mTokens) do
  begin
    mTracker.Step(mTokens, mIndex);
  end;
  Result := (Length(mTracker.Scopes) > 0) and (Length(mTracker.Scopes[High(mTracker.Scopes)].Targets) = 1);
  if Result then
  begin
    ATarget := mTracker.Scopes[High(mTracker.Scopes)].Targets[0];
    Result := ATarget <> '';
  end;
end;

/// <summary>Position des Zeichens, das den an AStart geöffneten String bzw. Bezeichner schließt; 0 ohne.</summary>
function ClosingPos(const ASql: string; AStart: Integer): Integer;
var
  mClose: Char;
begin
  mClose := ASql[AStart];
  if mClose = '[' then
  begin
    mClose := ']';
  end;
  Result := PosEx(mClose, ASql, AStart + 1);
end;

class function TSqlInCode.ColumnListClosed(const ASql: string): Boolean;
var
  mIndex, mStart, mDepth: Integer;
  mSelect: Boolean;
  mWord: string;
begin
  mIndex := 1;
  mDepth := 0;
  mSelect := False;
  while mIndex <= Length(ASql) do
  begin
    if CharInSet(ASql[mIndex], ['''', '"', '[', '`']) then
    begin
      mIndex := ClosingPos(ASql, mIndex);
      if mIndex = 0 then
      begin
        Exit(False);
      end;
      Inc(mIndex);
    end
    else if StartsStr('--', Copy(ASql, mIndex, 2)) then
    begin
      while (mIndex <= Length(ASql)) and not CharInSet(ASql[mIndex], [#10, #13]) do
      begin
        Inc(mIndex);
      end;
    end
    else if StartsStr('/*', Copy(ASql, mIndex, 2)) then
    begin
      mIndex := PosEx('*/', ASql, mIndex + 2);
      if mIndex = 0 then
      begin
        Exit(False);
      end;
      Inc(mIndex, 2);
    end
    else if TTextChars.IsIdentChar(ASql[mIndex]) then
    begin
      mStart := mIndex;
      while (mIndex <= Length(ASql)) and TTextChars.IsIdentChar(ASql[mIndex]) do
      begin
        Inc(mIndex);
      end;
      mWord := Copy(ASql, mStart, mIndex - mStart);
      if not mSelect then
      begin
        mSelect := SameText(mWord, 'select');
      end
      else if (mDepth = 0) and (SameText(mWord, 'from') or SameText(mWord, 'into')) then
      begin
        Exit(True);
      end;
    end
    else
    begin
      if mSelect and (ASql[mIndex] = '(') then
      begin
        Inc(mDepth);
      end
      else if mSelect and (ASql[mIndex] = ')') then
      begin
        Dec(mDepth);
      end
      else if mSelect and (mDepth = 0) and (ASql[mIndex] = ';') then
      begin
        Exit(True);
      end;
      Inc(mIndex);
    end;
  end;
  Result := False;
end;

end.
