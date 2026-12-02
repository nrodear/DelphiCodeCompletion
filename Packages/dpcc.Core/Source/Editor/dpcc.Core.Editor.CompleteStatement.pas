unit dpcc.Core.Editor.CompleteStatement;

// „Anweisung vervollständigen“ (K1, Vorbild „Complete Current Statement“ in IntelliJ), Teil ohne Open Tools API: aus
// Quelltext und Schreibmarke werden Textänderungen und die neue Schreibmarke. Die Plugin-Schicht schreibt sie als
// einen Rückgängig-Schritt (dpcc.IDE.Completion.Statement); der Befehl läuft nur auf Wunsch des Nutzers, nie von
// selbst. Grundlage sind Token und Baum des Servers (TPascalParser; die Stelle Anweisung, Deklaration oder
// Klassenrumpf aus TCompletionContexts.Analyze) und für Blöcke die Paare aus TDpccPairs (begin … end).
//
// Betrachtet wird die Anweisung, deren letztes Code-Token in der Zeile der Schreibmarke steht: rückwärts über
// geschlossene Klammern bis hinter ";", begin, then, else, do, of, repeat, try, finally, except (ein ";" in einer
// offenen runden Klammer gehört zur Parameterliste). Regeln nach dem Ende der Anweisung:
//   - offene "(" und "[" schließen, ein offenes Zeichenketten-Literal mit "'" schließen;
//   - Kopf ohne Schlüsselwort: if X → then; while X, for … to|downto|in …, with X → do; case X → of;
//   - Kopf ohne Rumpf (… then, … do, else, auch gleich nach dem ergänzten Wort): begin / eingerückte Zeile / end;
//     case … of: eingerückte Zeile / end; offenes begin: eingerückte Zeile / end; try: eingerückte Zeile /
//     finally / end; repeat: eingerückte Zeile / until ;
//   - sonst ";" am Ende der Anweisung und die Schreibmarke auf eine neue, eingerückte Zeile dahinter.
// Kein ";" vor else (dann nur die Klammern, ohne neue Zeile), nicht nach begin, then, do, of, try, repeat, nicht in
// Kommentaren und Zeichenketten (ein Kommentar am Zeilenende bleibt hinter dem ";"); im Deklarationsteil nicht in
// Typköpfen (class, record, interface …), nicht nach Sichtbarkeitswörtern.
// Lieber keine Änderung als eine falsche: leer bleibt die Liste bei der Schreibmarke in einem Kommentar oder in einer
// abgeschlossenen Zeichenkette, bei einer Fortsetzung in der nächsten Zeile (Operator, then, Klammer, Zahl …), bei
// schon vollständiger Anweisung (";" am Ende, Rumpf eingerückt darunter, begin mit passendem end), bei anonymen
// Methoden, verschachtelten Köpfen und Ausdrücken mit if, bei asm, mehrzeiligen Zeichenketten, offenen Kommentaren,
// Klammerfehlern und bei on … ohne do.
// Einrückung: die der Zeile, in der die Anweisung beginnt (bei else die Zeile des else); eine Stufe tiefer ein Tab,
// wenn diese Zeile mit Tabs eingerückt ist, sonst ABlockIndent Leerzeichen. Zeilenende wie in der Datei (CRLF, sonst
// LF bzw. CR; ohne Umbruch CRLF). Leerraum am Zeilenende hinter der Anweisung fällt beim Einfügen der neuen Zeile weg.

interface

uses
  dpcc.Core.Completion.Contract;

{$SCOPEDENUMS ON}

type
  /// <summary>Angewandte Regel: Terminate ";" (samt Klammern), Head Schlüsselwort des Kopfs (samt Block), Block
  /// begin … end hinter einem vollständigen Kopf, Closer Abschluss eines offenen begin, try, repeat, case.</summary>
  TDpccStatementRule = (None, Terminate, Head, Block, Closer);

  /// <summary>Ergebnis von TDpccCompleteStatement.Complete.</summary>
  TDpccStatementCompletion = record
    Rule: TDpccStatementRule;
    /// <summary>Änderungen im ursprünglichen Text, aufsteigend und ohne Überlappung (Zeile und Zeichen 0-basiert,
    /// UTF-16 wie im LSP); leer, wenn die Stelle nicht sicher erkannt wird.</summary>
    Edits: TArray<TDpccTextEdit>;
    /// <summary>Schreibmarke im geänderten Text; ohne Änderung die alte.</summary>
    CursorLine: Integer;
    CursorCharacter: Integer;
    function Changed: Boolean;
  end;

  TDpccCompleteStatement = class
  public
    /// <summary>Vervollständigt die Anweisung in der Zeile ALine an der Schreibmarke ACharacter (beides 0-basiert,
    /// UTF-16). ABlockIndent: Leerzeichen einer Einrückungsstufe, wenn die Zeile nicht mit Tabs eingerückt ist.
    /// </summary>
    class function Complete(const AText: string; ALine, ACharacter: Integer;
      ABlockIndent: Integer = 2): TDpccStatementCompletion; static;
    /// <summary>AText mit den Änderungen von ACompletion.</summary>
    class function Apply(const AText: string; const ACompletion: TDpccStatementCompletion): string; static;
    /// <summary>Kurzname der Regel für Protokolle.</summary>
    class function RuleName(ARule: TDpccStatementRule): string; static;
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  dpcc.Text.Lines,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Core.Editor.Pairs;

const
  /// <summary>Vor diesen Wörtern beginnt eine Anweisung (rückwärts gesucht, außerhalb von Klammern).</summary>
  cBoundaryWords: array[0..12] of string = ('begin', 'then', 'else', 'do', 'of', 'repeat', 'try', 'finally', 'except',
    'asm', 'implementation', 'initialization', 'finalization');
  /// <summary>Hier endet die Suche nach einer offenen runden Klammer vor einem ";" (Parameterliste).</summary>
  cParenStops: array[0..20] of string = ('begin', 'end', 'then', 'else', 'do', 'repeat', 'try', 'finally', 'except',
    'implementation', 'interface', 'initialization', 'finalization', 'uses', 'unit', 'program', 'library',
    'procedure', 'function', 'constructor', 'destructor');
  /// <summary>Wörter, die in einer Anweisung außer am Anfang keine sichere Entscheidung zulassen (verschachtelte Köpfe,
  /// Blöcke, anonyme Methoden, Ausdrücke mit if).</summary>
  cStatementStops: array[0..15] of string = ('if', 'case', 'while', 'for', 'with', 'repeat', 'until', 'begin', 'end',
    'try', 'except', 'finally', 'procedure', 'function', 'asm', 'class');
  /// <summary>Wörter, die im Deklarationsteil einen Typrumpf oder Block einleiten: dort kein ";".</summary>
  cDeclarationStops: array[0..9] of string = ('class', 'record', 'object', 'interface', 'dispinterface', 'begin',
    'end', 'case', 'asm', 'then');
  /// <summary>Hinter "class" am Anfang einer Deklaration: Klassenmethode, -feld oder -eigenschaft.</summary>
  cClassMembers: array[0..8] of string = ('procedure', 'function', 'constructor', 'destructor', 'operator',
    'property', 'var', 'threadvar', 'of');
  cVisibilityWords: array[0..5] of string = ('private', 'protected', 'public', 'published', 'strict', 'automated');
  /// <summary>Stehen am Anfang der nächsten Zeile, setzt sich die Anweisung dort fort.</summary>
  cContinueWords: array[0..14] of string = ('and', 'or', 'xor', 'not', 'div', 'mod', 'shl', 'shr', 'in', 'is', 'as',
    'then', 'do', 'of', 'to');
  /// <summary>Schließen einen Block; vor ihnen fehlt ein Rumpf.</summary>
  cCloserWords: array[0..3] of string = ('end', 'until', 'except', 'finally');
  /// <summary>Wörter, die einen Typrumpf öffnen können.</summary>
  cTypeBodyWords: array[0..4] of string = ('class', 'record', 'object', 'interface', 'dispinterface');
  /// <summary>Abschnitts- und Sichtbarkeitswörter vor einer Deklaration; die Einrückung kommt von dem, was folgt.
  /// </summary>
  cLeadWords: array[0..12] of string = ('var', 'const', 'type', 'threadvar', 'resourcestring', 'label', 'uses',
    'private', 'protected', 'public', 'published', 'strict', 'automated');
  cTabWidth = 8;

type
  /// <summary>Geplante Änderung in Offsets des alten Texts; Cursor: Stelle der Schreibmarke in Text, -1 ohne.
  /// </summary>
  TPlannedEdit = record
    Start: Integer;
    Stop: Integer;
    Text: string;
    Cursor: Integer;
  end;

  /// <summary>Ein Lauf von Complete: Text, Token und die erkannte Anweisung.</summary>
  TStatementRun = record
    Text: string;
    Tokens: TArray<TPascalToken>;
    Lines: TLineTable;
    LineBreak: string;
    BlockIndent: Integer;
    Line: Integer;
    /// <summary>Letztes Code-Token der Zeile, letztes Token der Zeile (auch Kommentar), erstes Token der
    /// Anweisung und nächstes Code-Token nach der Zeile (Length(Tokens) am Dateiende).</summary>
    Last: Integer;
    LastOnLine: Integer;
    First: Integer;
    Next: Integer;
    /// <summary>Zu ergänzende schließende Zeichen (' und Klammern), in dieser Reihenfolge.</summary>
    Closers: string;
    Place: TCompletionPlace;
    Edits: TArray<TPlannedEdit>;
    function HasNext: Boolean;
    function NextToken: TPascalToken;
    function LineText(ALine: Integer): string;
    function IndentOfLine(ALine: Integer): string;
    function IndentUnit(const AIndent: string): string;
    function EndOffset(AIndex: Integer): Integer;
    function LineEndOffset: Integer;
    procedure AddEdit(AStart, AStop: Integer; const AText: string; ACursor: Integer);
    /// <summary>ABefore direkt hinter Last, AAfter am Zeilenende (hinter einem Kommentar, Leerraum am Ende ersetzt);
    /// ACursor: Stelle der Schreibmarke in AAfter, -1 ohne (dann hinter ABefore).</summary>
    procedure AddAtEnd(const ABefore, AAfter: string; ACursor: Integer);
  end;

function IsWord(const AToken: TPascalToken; const AWord: string): Boolean;
begin
  Result := (AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) and SameText(AToken.Text, AWord);
end;

function IsWordIn(const AToken: TPascalToken; const AWords: array of string): Boolean;
var
  mWord: string;
begin
  for mWord in AWords do
  begin
    if IsWord(AToken, mWord) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function IsOpener(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol('(') or AToken.IsSymbol('[');
end;

function IsCloser(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(')') or AToken.IsSymbol(']');
end;

/// <summary>Breite der Einrückung, Tabs bis zur nächsten Achterstelle.</summary>
function IndentWidth(const AIndent: string): Integer;
var
  mChar: Char;
begin
  Result := 0;
  for mChar in AIndent do
  begin
    if mChar = #9 then
    begin
      Result := (Result div cTabWidth + 1) * cTabWidth;
    end
    else
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Umbruch der Datei: CRLF, sonst LF, sonst CR; ohne Umbruch CRLF.</summary>
function LineBreakIn(const AText: string): string;
begin
  if Pos(#13#10, AText) > 0 then
  begin
    Result := #13#10;
  end
  else if Pos(#10, AText) > 0 then
  begin
    Result := #10;
  end
  else if Pos(#13, AText) > 0 then
  begin
    Result := #13;
  end
  else
  begin
    Result := #13#10;
  end;
end;

/// <summary>Steht das ";" an AIndex in einer offenen runden Klammer (Parameterliste "procedure P(A: Integer; B")?
/// Rückwärts bis zu einem Wort, das nicht in einer Klammer stehen kann.</summary>
function InOpenParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mDepth, mIndex: Integer;
begin
  mDepth := 0;
  mIndex := PreviousCode(ATokens, AIndex);
  while mIndex >= 0 do
  begin
    if ATokens[mIndex].IsSymbol(')') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol('(') then
    begin
      if mDepth = 0 then
      begin
        Exit(True);
      end;
      Dec(mDepth);
    end
    else if (mDepth = 0) and IsKeywordIn(ATokens[mIndex], cParenStops) then
    begin
      Exit(False);
    end;
    mIndex := PreviousCode(ATokens, mIndex);
  end;
  Result := False;
end;

/// <summary>Öffnet das Wort an AIndex einen Typrumpf ("= class", "= packed record", "= interface" …), ohne
/// Vorfahrenliste dahinter? Vorwärtsdeklarationen ("class;") und Klassenreferenzen ("class of") nicht.</summary>
function OpensTypeBody(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mBefore, mAfter: Integer;
begin
  Result := False;
  if not IsKeywordIn(ATokens[AIndex], cTypeBodyWords) then
  begin
    Exit;
  end;
  mBefore := PreviousCode(ATokens, AIndex);
  if (mBefore >= 0) and ATokens[mBefore].IsKeyword('packed') then
  begin
    mBefore := PreviousCode(ATokens, mBefore);
  end;
  mAfter := NextCode(ATokens, AIndex + 1);
  Result := (mBefore >= 0) and ATokens[mBefore].IsSymbol('=') and ((mAfter > High(ATokens)) or
    not (ATokens[mAfter].IsSymbol('(') or ATokens[mAfter].IsSymbol(';') or IsWordIn(ATokens[mAfter], ['of', 'helper',
    'sealed', 'abstract'])));
end;

/// <summary>Schließt die ")" an AIndex die Vorfahrenliste eines Typrumpfs ("= class(TBase)")?</summary>
function EndsAncestorList(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mDepth, mIndex, mBefore: Integer;
begin
  Result := False;
  if not ATokens[AIndex].IsSymbol(')') then
  begin
    Exit;
  end;
  mDepth := 0;
  mIndex := AIndex;
  while mIndex >= 0 do
  begin
    if ATokens[mIndex].IsSymbol(')') then
    begin
      Inc(mDepth);
    end
    else if ATokens[mIndex].IsSymbol('(') then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Break;
      end;
    end
    else if ATokens[mIndex].IsSymbol(';') then
    begin
      Exit;
    end;
    mIndex := PreviousCode(ATokens, mIndex);
  end;
  if mIndex < 0 then
  begin
    Exit;
  end;
  mIndex := PreviousCode(ATokens, mIndex);
  if (mIndex < 0) or not IsKeywordIn(ATokens[mIndex], cTypeBodyWords) then
  begin
    Exit;
  end;
  mBefore := PreviousCode(ATokens, mIndex);
  Result := (mBefore >= 0) and ATokens[mBefore].IsSymbol('=');
end;

/// <summary>Beginnt hinter dem Token AIndex eine Anweisung bzw. Deklaration?</summary>
function IsBoundary(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mBefore: Integer;
begin
  if ATokens[AIndex].IsSymbol(';') then
  begin
    Exit(not InOpenParen(ATokens, AIndex));
  end;
  // Erstes Mitglied eines Typrumpfs.
  if OpensTypeBody(ATokens, AIndex) or EndsAncestorList(ATokens, AIndex) then
  begin
    Exit(True);
  end;
  if IsKeywordIn(ATokens[AIndex], cBoundaryWords) then
  begin
    Exit(True);
  end;
  // interface als Abschnitt der Unit (nach "unit X;"), nicht als Typ "= interface".
  if ATokens[AIndex].IsKeyword('interface') then
  begin
    mBefore := PreviousCode(ATokens, AIndex);
    Exit((mBefore < 0) or ATokens[mBefore].IsSymbol(';'));
  end;
  Result := False;
end;

/// <summary>Erstes Token der Anweisung, die an ALast endet: rückwärts über geschlossene Klammern, bis davor eine
/// Grenze steht (IsBoundary). Offene Klammern gehören zur Anweisung.</summary>
function StatementStart(const ATokens: TArray<TPascalToken>; ALast: Integer): Integer;
var
  mDepth, mIndex, mBefore: Integer;
begin
  mDepth := 0;
  mIndex := ALast;
  Result := ALast;
  while mIndex >= 0 do
  begin
    Result := mIndex;
    if IsCloser(ATokens[mIndex]) then
    begin
      Inc(mDepth);
    end
    else if IsOpener(ATokens[mIndex]) and (mDepth > 0) then
    begin
      Dec(mDepth);
    end;
    mBefore := PreviousCode(ATokens, mIndex);
    if (mBefore >= 0) and (mDepth = 0) and IsBoundary(ATokens, mBefore) then
    begin
      Break;
    end;
    mIndex := mBefore;
  end;
end;

{ TStatementRun }

function TStatementRun.HasNext: Boolean;
begin
  Result := Next <= High(Tokens);
end;

function TStatementRun.NextToken: TPascalToken;
begin
  Result := Tokens[Next];
end;

function TStatementRun.LineText(ALine: Integer): string;
begin
  Result := Copy(Text, Lines.LineStart(ALine) + 1, Lines.LineContentEnd(ALine) - Lines.LineStart(ALine));
end;

function TStatementRun.IndentOfLine(ALine: Integer): string;
begin
  Result := TTextLines.IndentOf(LineText(ALine));
end;

function TStatementRun.IndentUnit(const AIndent: string): string;
begin
  if Pos(#9, AIndent) > 0 then
  begin
    Result := #9;
  end
  else
  begin
    Result := StringOfChar(' ', Max(1, BlockIndent));
  end;
end;

function TStatementRun.EndOffset(AIndex: Integer): Integer;
begin
  Result := Tokens[AIndex].Offset + Length(Tokens[AIndex].Text);
end;

function TStatementRun.LineEndOffset: Integer;
begin
  Result := Lines.LineContentEnd(Line);
end;

procedure TStatementRun.AddEdit(AStart, AStop: Integer; const AText: string; ACursor: Integer);
var
  mEdit: TPlannedEdit;
begin
  mEdit.Start := AStart;
  mEdit.Stop := AStop;
  mEdit.Text := AText;
  mEdit.Cursor := ACursor;
  Edits := Edits + [mEdit];
end;

procedure TStatementRun.AddAtEnd(const ABefore, AAfter: string; ACursor: Integer);
var
  mLastEnd, mLineEnd: Integer;
begin
  mLastEnd := EndOffset(Last);
  mLineEnd := LineEndOffset;
  if AAfter = '' then
  begin
    AddEdit(mLastEnd, mLastEnd, ABefore, Length(ABefore));
  end
  else if LastOnLine = Last then
  begin
    // Ohne Kommentar dahinter: eine Änderung bis zum Zeilenende (Leerraum am Ende fällt weg).
    AddEdit(mLastEnd, mLineEnd, ABefore + AAfter, IfThen(ACursor >= 0, Length(ABefore) + ACursor, Length(ABefore)));
  end
  else
  begin
    if ABefore <> '' then
    begin
      AddEdit(mLastEnd, mLastEnd, ABefore, IfThen(ACursor >= 0, -1, Length(ABefore)));
    end;
    AddEdit(EndOffset(LastOnLine), mLineEnd, AAfter, ACursor);
  end;
end;

{ Erkennen }

/// <summary>Steht die Schreibmarke in einem Kommentar, einer Direktive oder einer abgeschlossenen Zeichenkette?
/// </summary>
function CursorInside(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Boolean;
var
  mToken: TPascalToken;
begin
  for mToken in ATokens do
  begin
    if ComparePositions(mToken.StartPos, APosition) >= 0 then
    begin
      Break;
    end;
    if ComparePositions(APosition, mToken.EndPos) > 0 then
    begin
      Continue;
    end;
    // Start < Schreibmarke <= Ende
    case mToken.Kind of
      TPascalTokenKind.Comment, TPascalTokenKind.Directive:
        // Hinter "}" bzw. "*)" steht sie nicht mehr darin, hinter einem Zeilenkommentar schon.
        if (ComparePositions(APosition, mToken.EndPos) < 0) or mToken.Text.StartsWith('//') or
          not mToken.Terminated then
        begin
          Exit(True);
        end;
      TPascalTokenKind.StringLiteral, TPascalTokenKind.CharLiteral:
        if mToken.Terminated and (ComparePositions(APosition, mToken.EndPos) < 0) then
        begin
          Exit(True);
        end;
    end;
  end;
  Result := False;
end;

/// <summary>Kann die Anweisung an AToken enden (Name, Literal, schließende Klammer, ^, nil, inherited)?</summary>
function EndsExpression(const AToken: TPascalToken): Boolean;
begin
  Result := ((AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.StringLiteral,
    TPascalTokenKind.CharLiteral]) or (AToken.Kind = TPascalTokenKind.Number) and AToken.Terminated) or
    IsCloser(AToken) or AToken.IsSymbol('^') or IsKeywordIn(AToken, ['nil', 'inherited', 'string']);
end;

/// <summary>Setzt sich die Anweisung mit AToken am Anfang der nächsten Zeile fort?</summary>
function Continues(const AToken: TPascalToken): Boolean;
begin
  Result := (AToken.Kind in [TPascalTokenKind.Symbol, TPascalTokenKind.Number, TPascalTokenKind.StringLiteral,
    TPascalTokenKind.CharLiteral, TPascalTokenKind.Unknown]) or IsKeywordIn(AToken, cContinueWords) or
    AToken.IsKeyword('downto');
end;

/// <summary>Klammern von AFirst bis ALast vorwärts: AClosers die fehlenden schließenden, innen zuerst; False bei
/// einer schließenden ohne passende öffnende.</summary>
function OpenBrackets(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer; out AClosers: string): Boolean;
var
  mStack: string;
  mIndex: Integer;
  mToken: TPascalToken;
begin
  mStack := '';
  AClosers := '';
  for mIndex := AFirst to ALast do
  begin
    mToken := ATokens[mIndex];
    if IsTrivia(mToken) then
    begin
      Continue;
    end;
    if mToken.IsSymbol('(') then
    begin
      mStack := mStack + ')';
    end
    else if mToken.IsSymbol('[') then
    begin
      mStack := mStack + ']';
    end
    else if IsCloser(mToken) then
    begin
      if (mStack = '') or (mStack[Length(mStack)] <> mToken.Text[Length(mToken.Text)]) then
      begin
        Exit(False);
      end;
      Delete(mStack, Length(mStack), 1);
    end;
  end;
  for mIndex := Length(mStack) downto 1 do
  begin
    AClosers := AClosers + mStack[mIndex];
  end;
  Result := True;
end;

/// <summary>Steht von AFirst + 1 bis ALast eines der Wörter AWords?</summary>
function ContainsWord(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer;
  const AWords: array of string): Boolean;
var
  mIndex: Integer;
begin
  for mIndex := AFirst + 1 to ALast do
  begin
    if not IsTrivia(ATokens[mIndex]) and IsKeywordIn(ATokens[mIndex], AWords) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Anzahl der Code-Token von AFirst bis ALast.</summary>
function CodeCount(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer): Integer;
var
  mIndex: Integer;
begin
  Result := 0;
  for mIndex := AFirst to ALast do
  begin
    if not IsTrivia(ATokens[mIndex]) then
    begin
      Inc(Result);
    end;
  end;
end;

/// <summary>Index des Code-Tokens, das AWord ist, zwischen AFirst und ALast; -1 ohne.</summary>
function FindWord(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer; const AWord: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := AFirst to ALast do
  begin
    if not IsTrivia(ATokens[mIndex]) and (ATokens[mIndex].IsKeyword(AWord) or ATokens[mIndex].IsSymbol(AWord)) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

{ Regeln }

/// <summary>Zeile, nach der sich die Einrückung eines Blocks am Token AIndex richtet: nach then bzw. do die Zeile, in
/// der der Kopf beginnt, nach else die des else, sonst die des Tokens selbst.</summary>
function BaseLine(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
var
  mBefore: Integer;
begin
  Result := ATokens[AIndex].StartPos.Line;
  mBefore := PreviousCode(ATokens, AIndex);
  if mBefore < 0 then
  begin
    Exit;
  end;
  if ATokens[mBefore].IsKeyword('then') or ATokens[mBefore].IsKeyword('do') then
  begin
    Result := ATokens[StatementStart(ATokens, mBefore)].StartPos.Line;
  end
  else if ATokens[mBefore].IsKeyword('else') then
  begin
    Result := ATokens[mBefore].StartPos.Line;
  end;
end;

/// <summary>Folgt in der nächsten Zeile schon ein Rumpf: begin, oder tiefer eingerückt als ABase und kein Wort, das
/// einen Block schließt?</summary>
function BodyFollows(const ARun: TStatementRun; const ABase: string): Boolean;
begin
  if not ARun.HasNext then
  begin
    Exit(False);
  end;
  if ARun.NextToken.IsKeyword('begin') then
  begin
    Exit(True);
  end;
  Result := not IsKeywordIn(ARun.NextToken, cCloserWords) and not ARun.NextToken.IsKeyword('else') and
    (IndentWidth(ARun.IndentOfLine(ARun.NextToken.StartPos.Line)) > IndentWidth(ABase));
end;

/// <summary>";" hinter end bzw. dem Block, außer vor else.</summary>
function BlockEnd(const ARun: TStatementRun): string;
begin
  Result := 'end';
  if not (ARun.HasNext and ARun.NextToken.IsKeyword('else')) then
  begin
    Result := Result + ';';
  end;
end;

/// <summary>begin / eingerückte Zeile / end unter ABase; Schreibmarke in der leeren Zeile.</summary>
procedure BlockText(const ARun: TStatementRun; const ABase: string; out AText: string; out ACursor: Integer);
begin
  AText := ARun.LineBreak + ABase + 'begin' + ARun.LineBreak + ABase + ARun.IndentUnit(ABase);
  ACursor := Length(AText);
  AText := AText + ARun.LineBreak + ABase + BlockEnd(ARun);
end;

/// <summary>Kopf mit then bzw. do am Ende (oder else): begin … end anfügen, wenn kein Rumpf folgt.</summary>
function CompleteBlock(var ARun: TStatementRun): TDpccStatementRule;
var
  mBase, mText: string;
  mCursor: Integer;
begin
  Result := TDpccStatementRule.None;
  if ARun.Closers <> '' then
  begin
    Exit;
  end;
  if ARun.Tokens[ARun.Last].IsKeyword('else') then
  begin
    mBase := ARun.IndentOfLine(ARun.Tokens[ARun.Last].StartPos.Line);
  end
  else
  begin
    // then nur hinter if, do nur hinter while, for, with und on; dazwischen keine weiteren Köpfe.
    if ARun.Tokens[ARun.Last].IsKeyword('then') and not ARun.Tokens[ARun.First].IsKeyword('if') or
      ARun.Tokens[ARun.Last].IsKeyword('do') and not IsWordIn(ARun.Tokens[ARun.First], ['while', 'for', 'with', 'on'])
      or (CodeCount(ARun.Tokens, ARun.First, ARun.Last) < 3) or
      ContainsWord(ARun.Tokens, ARun.First, ARun.Last - 1, cStatementStops) then
    begin
      Exit;
    end;
    mBase := ARun.IndentOfLine(ARun.Tokens[ARun.First].StartPos.Line);
  end;
  if BodyFollows(ARun, mBase) or (ARun.HasNext and Continues(ARun.NextToken)) then
  begin
    Exit;
  end;
  BlockText(ARun, mBase, mText, mCursor);
  ARun.AddAtEnd('', mText, mCursor);
  Result := TDpccStatementRule.Block;
end;

/// <summary>Kopf ohne Schlüsselwort: if X → then, while/for/with → do, case X → of; dazu der Block, wenn kein Rumpf
/// folgt.</summary>
function CompleteHead(var ARun: TStatementRun): TDpccStatementRule;
var
  mFirst: TPascalToken;
  mWord, mBase, mText: string;
  mCursor, mAt: Integer;
begin
  Result := TDpccStatementRule.None;
  mFirst := ARun.Tokens[ARun.First];
  if mFirst.IsKeyword('if') then
  begin
    mWord := 'then';
  end
  else if mFirst.IsKeyword('while') or mFirst.IsKeyword('with') then
  begin
    mWord := 'do';
  end
  else if mFirst.IsKeyword('for') then
  begin
    // for I := A to|downto B bzw. for X in L: das Wort und etwas dahinter.
    mAt := FindWord(ARun.Tokens, ARun.First, ARun.Last, 'to');
    if mAt < 0 then
    begin
      mAt := FindWord(ARun.Tokens, ARun.First, ARun.Last, 'downto');
    end;
    if (mAt >= 0) and (FindWord(ARun.Tokens, ARun.First, mAt, ':=') < 0) then
    begin
      Exit;
    end;
    if mAt < 0 then
    begin
      mAt := FindWord(ARun.Tokens, ARun.First, ARun.Last, 'in');
    end;
    if (mAt < 0) or (mAt >= ARun.Last) then
    begin
      Exit;
    end;
    mWord := 'do';
  end
  else if mFirst.IsKeyword('case') then
  begin
    mWord := 'of';
  end
  else
  begin
    Exit;
  end;
  if (CodeCount(ARun.Tokens, ARun.First, ARun.Last) < 2) or
    ContainsWord(ARun.Tokens, ARun.First, ARun.Last, cStatementStops) or
    not (EndsExpression(ARun.Tokens[ARun.Last]) or (ARun.Closers <> '') and IsOpener(ARun.Tokens[ARun.Last])) or
    (ARun.HasNext and (Continues(ARun.NextToken) or ARun.NextToken.IsKeyword('else'))) then
  begin
    Exit;
  end;
  mBase := ARun.IndentOfLine(mFirst.StartPos.Line);
  Result := TDpccStatementRule.Head;
  if BodyFollows(ARun, mBase) then
  begin
    // Rumpf darunter: nur das Wort.
    ARun.AddAtEnd(ARun.Closers + ' ' + mWord, '', -1);
    Exit;
  end;
  if mWord = 'of' then
  begin
    mText := ARun.LineBreak + mBase + ARun.IndentUnit(mBase);
    mCursor := Length(mText);
    mText := mText + ARun.LineBreak + mBase + BlockEnd(ARun);
  end
  else
  begin
    BlockText(ARun, mBase, mText, mCursor);
  end;
  ARun.AddAtEnd(ARun.Closers + ' ' + mWord, mText, mCursor);
end;

/// <summary>Offenes begin, try, repeat bzw. case … of ohne Abschluss: eingerückte Zeile und end (try: finally, end;
/// repeat: until ;). Offen ist der Block, wenn TDpccPairs kein Gegenstück findet oder sein Gegenstück weniger tief
/// eingerückt ist (es gehört dann zu einem äußeren Block).</summary>
function CompleteCloser(var ARun: TStatementRun): TDpccStatementRule;
var
  mOpener, mIndex: Integer;
  mWord, mBase, mText, mClose: string;
  mTokens: TArray<TDpccPairToken>;
  mBlocks: TArray<TDpccPairBlock>;
  mBlock: TDpccPairBlock;
  mFound, mOpen: Boolean;
  mPosition: TTextPosition;
begin
  Result := TDpccStatementRule.None;
  if ARun.Closers <> '' then
  begin
    Exit;
  end;
  if ARun.Tokens[ARun.Last].IsKeyword('of') then
  begin
    // case X of: Kopf ab case, ohne weitere Köpfe dazwischen.
    if not ARun.Tokens[ARun.First].IsKeyword('case') or (CodeCount(ARun.Tokens, ARun.First, ARun.Last) < 3) or
      ContainsWord(ARun.Tokens, ARun.First, ARun.Last - 1, cStatementStops) or
      (ARun.Place <> TCompletionPlace.Statement) then
    begin
      Exit;
    end;
    mOpener := ARun.First;
  end
  else
  begin
    mOpener := ARun.Last;
    if (ARun.First <> ARun.Last) or not ARun.Tokens[mOpener].IsKeyword('begin') and
      (ARun.Place <> TCompletionPlace.Statement) then
    begin
      Exit;
    end;
  end;
  mWord := LowerCase(ARun.Tokens[mOpener].Text);
  mBase := ARun.IndentOfLine(BaseLine(ARun.Tokens, mOpener));
  // Folgt ein eingerückter Rumpf oder setzt sich die Zeile fort, ist nichts sicher.
  if ARun.HasNext and (Continues(ARun.NextToken) or not IsKeywordIn(ARun.NextToken, cCloserWords) and
    (IndentWidth(ARun.IndentOfLine(ARun.NextToken.StartPos.Line)) > IndentWidth(mBase))) then
  begin
    Exit;
  end;
  // Leerer, schon geschlossener Block: Abschluss in gleicher Einrückung direkt darunter.
  if ARun.HasNext and IsKeywordIn(ARun.NextToken, cCloserWords) and
    (IndentWidth(ARun.IndentOfLine(ARun.NextToken.StartPos.Line)) = IndentWidth(mBase)) then
  begin
    Exit;
  end;
  mTokens := TDpccPairs.Analyze(ARun.Text, mBlocks);
  mPosition := ARun.Tokens[mOpener].StartPos;
  mFound := False;
  mOpen := True;
  for mBlock in mBlocks do
  begin
    if (mBlock.OpenLine = mPosition.Line) and (mBlock.OpenCharacter = mPosition.Character) then
    begin
      mFound := True;
      mOpen := IndentWidth(ARun.IndentOfLine(mBlock.CloseLine)) < IndentWidth(mBase);
      Break;
    end;
  end;
  if not mFound then
  begin
    // Kein Gegenstück: nur, wenn TDpccPairs den Öffner kennt und danach noch Text folgt (am Dateiende fehlt
    // vielleicht "end." eines Programms).
    mOpen := False;
    for mIndex := 0 to High(mTokens) do
    begin
      if mTokens[mIndex].IsWord and (mTokens[mIndex].Line = mPosition.Line) and
        (mTokens[mIndex].Character = mPosition.Character) then
      begin
        mOpen := mTokens[mIndex].Unpaired and ARun.HasNext;
      end;
    end;
  end;
  if not mOpen or ARun.HasNext and ARun.NextToken.IsKeyword('else') and (mWord <> 'begin') and (mWord <> 'case') then
  begin
    Exit;
  end;
  if mWord = 'try' then
  begin
    mClose := 'finally' + ARun.LineBreak + mBase + BlockEnd(ARun);
  end
  else if mWord = 'repeat' then
  begin
    mClose := 'until ;';
  end
  else
  begin
    mClose := BlockEnd(ARun);
  end;
  mText := ARun.LineBreak + mBase + ARun.IndentUnit(mBase);
  ARun.AddAtEnd('', mText + ARun.LineBreak + mBase + mClose, Length(mText));
  Result := TDpccStatementRule.Closer;
end;

/// <summary>Im Deklarationsteil: Kein ";" in Typköpfen, Blöcken und nach Sichtbarkeitswörtern.</summary>
function DeclarationAllows(const ARun: TStatementRun): Boolean;
var
  mFirst, mSecond, mIndex: Integer;
begin
  mFirst := ARun.First;
  if ARun.Tokens[ARun.Last].IsKeyword('end') then
  begin
    // end eines Typrumpfs; am Dateiende fehlt vielleicht "end." der Unit.
    Exit((mFirst = ARun.Last) and ARun.HasNext);
  end;
  if IsWordIn(ARun.Tokens[ARun.Last], cVisibilityWords) then
  begin
    Exit(False);
  end;
  for mIndex := mFirst to ARun.Last do
  begin
    if IsTrivia(ARun.Tokens[mIndex]) or not IsKeywordIn(ARun.Tokens[mIndex], cDeclarationStops) then
    begin
      Continue;
    end;
    // class procedure, class var, class of …
    if (mIndex = mFirst) and ARun.Tokens[mIndex].IsKeyword('class') then
    begin
      mSecond := NextCode(ARun.Tokens, mIndex + 1);
      if (mSecond <= ARun.Last) and IsWordIn(ARun.Tokens[mSecond], cClassMembers) then
      begin
        Continue;
      end;
    end;
    if ARun.Tokens[mIndex].IsKeyword('class') then
    begin
      mSecond := NextCode(ARun.Tokens, mIndex + 1);
      if (mSecond <= ARun.Last) and ARun.Tokens[mSecond].IsKeyword('of') then
      begin
        Continue;
      end;
    end;
    Exit(False);
  end;
  Result := EndsExpression(ARun.Tokens[ARun.Last]) or ARun.Tokens[ARun.Last].IsSymbol('>') or
    (ARun.Closers <> '') and IsOpener(ARun.Tokens[ARun.Last]);
end;

/// <summary>In einer Anweisung: am Ende ein Name, Literal, eine schließende Klammer …; keine verschachtelten Köpfe.
/// </summary>
function StatementAllows(const ARun: TStatementRun): Boolean;
var
  mLast: TPascalToken;
begin
  mLast := ARun.Tokens[ARun.Last];
  if mLast.IsKeyword('end') or mLast.IsKeyword('raise') then
  begin
    // "end" bzw. "raise" allein; am Dateiende fehlt vielleicht "end." der Unit.
    Exit((ARun.First = ARun.Last) and ARun.HasNext);
  end;
  // Am Anfang nur until von den Blockwörtern (end, begin … ohne ";" davor bleiben unentschieden).
  if ContainsWord(ARun.Tokens, ARun.First, ARun.Last, cStatementStops) or
    IsKeywordIn(ARun.Tokens[ARun.First], cStatementStops) and not ARun.Tokens[ARun.First].IsKeyword('until') or
    IsWordIn(ARun.Tokens[ARun.First], ['on', 'asm']) then
  begin
    Exit(False);
  end;
  // ">" nur am Ende einer Inline-Deklaration (var L: TList<Integer>).
  Result := EndsExpression(mLast) or (ARun.Closers <> '') and IsOpener(mLast) or
    mLast.IsSymbol('>') and IsKeywordIn(ARun.Tokens[ARun.First], ['var', 'const']);
end;

/// <summary>";" am Ende der Anweisung (samt Klammern) und eine neue Zeile; vor else nur die Klammern.</summary>
function CompleteTerminate(var ARun: TStatementRun; ADeclaration: Boolean): TDpccStatementRule;
var
  mBase: string;
  mAnchor: Integer;
begin
  Result := TDpccStatementRule.None;
  if ADeclaration and not DeclarationAllows(ARun) or not ADeclaration and not StatementAllows(ARun) then
  begin
    Exit;
  end;
  if ARun.HasNext and ARun.NextToken.IsKeyword('else') then
  begin
    if ARun.Closers = '' then
    begin
      Exit;
    end;
    ARun.AddAtEnd(ARun.Closers, '', -1);
    Exit(TDpccStatementRule.Terminate);
  end;
  if ARun.HasNext and Continues(ARun.NextToken) then
  begin
    Exit;
  end;
  // Einrückung der Zeile, in der die Anweisung beginnt; ein Abschnitts- oder Sichtbarkeitswort davor zählt nicht
  // ("var" in einer eigenen Zeile über "X: Integer").
  mAnchor := ARun.First;
  while (mAnchor < ARun.Last) and IsWordIn(ARun.Tokens[mAnchor], cLeadWords) do
  begin
    mAnchor := NextCode(ARun.Tokens, mAnchor + 1);
  end;
  mBase := ARun.IndentOfLine(ARun.Tokens[mAnchor].StartPos.Line);
  ARun.AddAtEnd(ARun.Closers + ';', ARun.LineBreak + mBase, Length(ARun.LineBreak + mBase));
  Result := TDpccStatementRule.Terminate;
end;

/// <summary>Erkennt die Anweisung in der Zeile ARun.Line und wählt die Regel; trägt die Änderungen in ARun ein.
/// </summary>
function Decide(var ARun: TStatementRun; ATree: TSyntaxTree; ACharacter: Integer): TDpccStatementRule;
var
  mIndex, mBefore: Integer;
  mLast: TPascalToken;
  mContext: TCompletionContext;
begin
  Result := TDpccStatementRule.None;
  if CursorInside(ARun.Tokens, TTextPosition.Create(ARun.Line, ACharacter)) then
  begin
    Exit;
  end;
  // Letztes Token und letztes Code-Token der Zeile.
  ARun.Last := -1;
  ARun.LastOnLine := -1;
  for mIndex := 0 to High(ARun.Tokens) do
  begin
    if ARun.Tokens[mIndex].StartPos.Line > ARun.Line then
    begin
      Break;
    end;
    if ARun.Tokens[mIndex].StartPos.Line = ARun.Line then
    begin
      ARun.LastOnLine := mIndex;
      if not IsTrivia(ARun.Tokens[mIndex]) then
      begin
        ARun.Last := mIndex;
      end;
    end;
  end;
  if (ARun.Last < 0) or (ARun.Tokens[ARun.LastOnLine].EndPos.Line <> ARun.Line) or
    not ARun.Tokens[ARun.LastOnLine].Terminated and IsTrivia(ARun.Tokens[ARun.LastOnLine]) then
  begin
    Exit;
  end;
  mLast := ARun.Tokens[ARun.Last];
  // ";" schon da; mehrzeilige oder kaputte Literale.
  if mLast.IsSymbol(';') or (mLast.EndPos.Line <> ARun.Line) or
    not mLast.Terminated and (mLast.Kind <> TPascalTokenKind.StringLiteral) then
  begin
    Exit;
  end;
  ARun.Next := NextCode(ARun.Tokens, ARun.LastOnLine + 1);
  ARun.First := StatementStart(ARun.Tokens, ARun.Last);
  if not OpenBrackets(ARun.Tokens, ARun.First, ARun.Last, ARun.Closers) then
  begin
    Exit;
  end;
  if not mLast.Terminated then
  begin
    // Offenes Zeichenketten-Literal (reicht bis zum Zeilenende): zuerst schließen.
    ARun.Closers := '''' + ARun.Closers;
  end;
  // Stelle am Anfang der Anweisung: Anweisung, Deklaration oder Klassenrumpf.
  mContext := TCompletionContexts.Analyze(ATree, ARun.Tokens[ARun.First].StartPos);
  ARun.Place := mContext.Place;
  mBefore := PreviousCode(ARun.Tokens, ARun.First);
  if ARun.Place = TCompletionPlace.Statement then
  begin
    // Anfang einer Anweisung, auch eines case-Zweigs (nach of).
    if (mContext.Spot <> TCompletionSpot.StatementStart) and not ((mBefore >= 0) and
      ARun.Tokens[mBefore].IsKeyword('of')) or (mBefore >= 0) and ARun.Tokens[mBefore].IsKeyword('asm') then
    begin
      Exit;
    end;
    if mLast.IsKeyword('then') or mLast.IsKeyword('do') or mLast.IsKeyword('else') then
    begin
      Exit(CompleteBlock(ARun));
    end;
    if IsKeywordIn(mLast, ['begin', 'try', 'repeat', 'of']) then
    begin
      Exit(CompleteCloser(ARun));
    end;
    if IsKeywordIn(ARun.Tokens[ARun.First], ['if', 'while', 'for', 'with', 'case']) then
    begin
      Exit(CompleteHead(ARun));
    end;
    Exit(CompleteTerminate(ARun, False));
  end;
  if ARun.Place = TCompletionPlace.Declaration then
  begin
    // Rumpf einer Routine bzw. Hauptblock.
    if mLast.IsKeyword('begin') then
    begin
      Exit(CompleteCloser(ARun));
    end;
    Exit(CompleteTerminate(ARun, True));
  end;
  if ARun.Place = TCompletionPlace.ClassBody then
  begin
    Exit(CompleteTerminate(ARun, True));
  end;
end;

{ TDpccStatementCompletion }

function TDpccStatementCompletion.Changed: Boolean;
begin
  Result := Edits <> nil;
end;

{ TDpccCompleteStatement }

class function TDpccCompleteStatement.Complete(const AText: string; ALine, ACharacter,
  ABlockIndent: Integer): TDpccStatementCompletion;
var
  mRun: TStatementRun;
  mTree: TSyntaxTree;
  mRule: TDpccStatementRule;
  mEdit: TPlannedEdit;
  mTextEdit: TDpccTextEdit;
  mShift, mCursor: Integer;
  mPosition: TTextPosition;
begin
  Result := Default(TDpccStatementCompletion);
  Result.CursorLine := ALine;
  Result.CursorCharacter := ACharacter;
  mRun := Default(TStatementRun);
  mRun.Text := AText;
  mRun.Lines := TLineTable.Build(AText);
  if (ALine < 0) or (ALine >= mRun.Lines.LineCount) or (ACharacter < 0) then
  begin
    Exit;
  end;
  mRun.LineBreak := LineBreakIn(AText);
  mRun.BlockIndent := ABlockIndent;
  mRun.Line := ALine;
  mTree := TPascalParser.Parse(AText);
  try
    mRun.Tokens := mTree.Tokens;
    mRule := Decide(mRun, mTree, ACharacter);
  finally
    mTree.Free;
  end;
  if (mRule = TDpccStatementRule.None) or (mRun.Edits = nil) then
  begin
    Exit;
  end;
  Result.Rule := mRule;
  mShift := 0;
  mCursor := -1;
  for mEdit in mRun.Edits do
  begin
    mPosition := mRun.Lines.PositionAt(mEdit.Start);
    mTextEdit.StartLine := mPosition.Line;
    mTextEdit.StartCharacter := mPosition.Character;
    mPosition := mRun.Lines.PositionAt(mEdit.Stop);
    mTextEdit.EndLine := mPosition.Line;
    mTextEdit.EndCharacter := mPosition.Character;
    mTextEdit.NewText := mEdit.Text;
    Result.Edits := Result.Edits + [mTextEdit];
    if mEdit.Cursor >= 0 then
    begin
      mCursor := mEdit.Start + mShift + mEdit.Cursor;
    end;
    Inc(mShift, Length(mEdit.Text) - (mEdit.Stop - mEdit.Start));
  end;
  if mCursor >= 0 then
  begin
    mPosition := TLineTable.Build(Apply(AText, Result)).PositionAt(mCursor);
    Result.CursorLine := mPosition.Line;
    Result.CursorCharacter := mPosition.Character;
  end;
end;

class function TDpccCompleteStatement.Apply(const AText: string; const ACompletion: TDpccStatementCompletion): string;
var
  mLines: TLineTable;
  mIndex, mStart, mStop: Integer;
begin
  Result := AText;
  mLines := TLineTable.Build(AText);
  // Von hinten, damit die Offsets davor gelten.
  for mIndex := High(ACompletion.Edits) downto 0 do
  begin
    mStart := mLines.OffsetAt(TTextPosition.Create(ACompletion.Edits[mIndex].StartLine,
      ACompletion.Edits[mIndex].StartCharacter));
    mStop := mLines.OffsetAt(TTextPosition.Create(ACompletion.Edits[mIndex].EndLine,
      ACompletion.Edits[mIndex].EndCharacter));
    Result := Copy(Result, 1, mStart) + ACompletion.Edits[mIndex].NewText + Copy(Result, mStop + 1, MaxInt);
  end;
end;

class function TDpccCompleteStatement.RuleName(ARule: TDpccStatementRule): string;
const
  cNames: array[TDpccStatementRule] of string = ('keine', 'Abschluss', 'Kopf', 'Block', 'Blockende');
begin
  Result := cNames[ARule];
end;

end.
