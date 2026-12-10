unit dpcc.Common.Editing.CreateMethod;

// Methode aus Aufruf anlegen (#472, ARG-073), Teil ohne Namensauflösung:
//   - Site: Aufruf eines Namens am Cursor (auf dem Namen oder direkt hinter
//     seiner "("), mit Qualifizierer, Argumenten und Umgebung: eigene
//     Anweisung (Prozedur), rechte Seite einer Zuweisung, Bedingung (Boolean)
//     oder sonst ein Ausdruck. Fehlt die ")" noch (Auslöser "("), zählen die
//     Argumente bis zum Ende der Zeile bzw. Anweisung.
//   - Parameternamen aus den Argumenten: Variablen ohne F-, A- bzw. L-Präfix,
//     Aufrufe ohne Get, Literale nach ihrem Wert (0.1 → Rate) bzw. Typ (#452).
//   - Literaltypen: Gleitkomma Double, ganze Zahl Integer, String string.
//   - Kopf, Deklaration in der Klasse und Rumpf bzw. freie Routine davor.
// Typen der übrigen Argumente, Rückgabetyp und Zielklasse bringt
// dpcc.Common.Lsp.Refactorings über die Namensauflösung mit.

interface

uses
  System.SysUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree;

type
  {$SCOPEDENUMS ON}
  /// <summary>Umgebung eines Aufrufs.</summary>
  TCallContext = (
    /// <summary>Eigene Anweisung: Prozedur.</summary>
    Statement,
    /// <summary>Ganze rechte Seite einer Zuweisung: Funktion mit dem Typ des Ziels.</summary>
    Assignment,
    /// <summary>Bedingung nach if, while, until, not, and, or: Funktion mit Boolean.</summary>
    Condition,
    /// <summary>Sonst in einem Ausdruck: Funktion mit dem erwarteten Typ.</summary>
    Expression);
  {$SCOPEDENUMS OFF}

  TCallArgument = record
    /// <summary>Erstes und letztes Token des Arguments.</summary>
    First: Integer;
    Last: Integer;
    Text: string;
  end;

  TCreateCallSite = record
    Name: string;
    NameIndex: Integer;
    NameRange: TTextRange;
    /// <summary>Kette vor dem Punkt ("Kunde", "Self.Liste"); '' ohne.</summary>
    Qualifier: string;
    /// <summary>Erstes Token des Aufrufs (Qualifizierer bzw. Name).</summary>
    CallStart: Integer;
    OpenIndex: Integer;
    /// <summary>Token der schließenden Klammer; -1, wenn sie noch fehlt.</summary>
    CloseIndex: Integer;
    Arguments: TArray<TCallArgument>;
    Context: TCallContext;
    /// <summary>Ziel der Zuweisung bei Context = Assignment, sonst ''.</summary>
    Target: string;
    /// <summary>Erstes Token der Anweisung, in der der Aufruf steht (für Probetexte).</summary>
    StatementStart: Integer;
  end;

  TCreateParameter = record
    Name: string;
    TypeName: string;
    IsConst: Boolean;
  end;

  /// <summary>Was entstehen soll.</summary>
  TCreateMethodPlan = record
    Name: string;
    Parameters: TArray<TCreateParameter>;
    /// <summary>Rückgabetyp; '' = Prozedur.</summary>
    ResultType: string;
    /// <summary>Klasse der Methode (auch TAussen.TInnen); '' = freie Routine vor ARoutine.</summary>
    TypeName: string;
    /// <summary>Abschnitt der Deklaration: private, protected oder public.</summary>
    Section: string;
    /// <summary>Klassenmethode (Aufruf aus einer Klassenmethode heraus).</summary>
    IsClassMethod: Boolean;
    /// <summary>"$0" in die leere Zeile des Rumpfs (Cursor dort nach dem Anlegen).</summary>
    CaretInBody: Boolean;
    Style: TFormatStyle;
  end;

  TCreateMethod = class
  public
    /// <summary>Aufruf am Cursor: auf seinem Namen oder direkt hinter "Name(". False sonst, auch bei
    /// Deklarationen und Qualifizierern mit Klammern oder Indizes.</summary>
    class function Site(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition;
      out ASite: TCreateCallSite): Boolean; static;
    /// <summary>Name aus dem Typ (#452): ohne T- bzw. I-Präfix und Typargumente; Value, wenn nichts bleibt.</summary>
    class function NameFromType(const ATypeName: string): string; static;
    /// <summary>"(Customer: TCustomer; Rate: Double)"; '' ohne Parameter.</summary>
    class function ParameterList(const AParameters: TArray<TCreateParameter>): string; static;
    /// <summary>Kopf ohne ";": "function CalcDiscount(…): Currency", mit AQualified "function TFoo.CalcDiscount…".
    /// </summary>
    class function Header(const APlan: TCreateMethodPlan; AQualified: Boolean): string; static;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Text.Lines,
  dpcc.Common.Editing.RoutineBody,
  dpcc.Common.Editing.ClassCompletion;

function Compare(const A, B: TTextPosition): Integer;
begin
  Result := A.Line - B.Line;
  if Result = 0 then
  begin
    Result := A.Character - B.Character;
  end;
end;

/// <summary>Vor diesem Token beginnt eine Anweisung.</summary>
function StartsStatementAfter(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(';') or IsKeywordIn(AToken, ['begin', 'then', 'do', 'else', 'repeat', 'try',
    'finally', 'except', 'initialization', 'finalization']);
end;

/// <summary>Mit diesem Token endet eine Anweisung.</summary>
function EndsStatement(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(';') or IsKeywordIn(AToken, ['end', 'else', 'until', 'except', 'finally']);
end;

function TokensText(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := AFirst to ALast do
  begin
    if not (ATokens[mIndex].Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive]) then
    begin
      if (Result <> '') and (ATokens[mIndex].Offset > ATokens[mIndex - 1].Offset + Length(ATokens[mIndex -
        1].Text)) then
      begin
        Result := Result + ' ';
      end;
      Result := Result + ATokens[mIndex].Text;
    end;
  end;
end;

function IsOpening(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol('(') or AToken.IsSymbol('[');
end;

function IsClosing(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(')') or AToken.IsSymbol(']');
end;

/// <summary>Mit diesem Token auf Klammertiefe 0 endet ein Argument.</summary>
function EndsArgument(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(',') or AToken.IsSymbol(')') or EndsStatement(AToken) or
    IsKeywordIn(AToken, ['then', 'do', 'of', 'begin', 'to', 'downto']);
end;

/// <summary>Letztes Token ohne Kommentare und Direktiven, das vor APosition beginnt; -1 ohne.</summary>
function LastCodeTokenBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mScan: Integer;
begin
  Result := -1;
  mScan := 0;
  while (mScan <= High(ATokens)) and (Compare(ATokens[mScan].StartPos, APosition) < 0) do
  begin
    if not (ATokens[mScan].Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive]) then
    begin
      Result := mScan;
    end;
    Inc(mScan);
  end;
end;

/// <summary>Name am Cursor ausgehend vom Token AIndex: das Token selbst, wenn APosition darauf steht, bzw. das
/// davor bei "Name(|"; -1, wenn dort kein Bezeichner steht.</summary>
function NameIndexAt(const ATokens: TArray<TPascalToken>; AIndex: Integer; const APosition: TTextPosition): Integer;
begin
  Result := AIndex;
  if ATokens[AIndex].IsSymbol('(') and (Compare(ATokens[AIndex].EndPos, APosition) = 0) then
  begin
    Result := TRoutineBody.PreviousToken(ATokens, AIndex);
  end
  else if Compare(ATokens[AIndex].EndPos, APosition) < 0 then
  begin
    Result := -1;
  end;
  if (Result >= 0) and (ATokens[Result].Kind <> TPascalTokenKind.Identifier) then
  begin
    Result := -1;
  end;
end;

type
  /// <summary>Liest den Aufruf am Cursor für TCreateMethod.Site.</summary>
  TCallSiteScan = record
    Tokens: TArray<TPascalToken>;
    Site: TCreateCallSite;
    /// <summary>Token vor dem Aufruf samt Qualifizierer; -1 ohne.</summary>
    Before: Integer;
    function Read(const APosition: TTextPosition): Boolean;
    /// <summary>Name und öffnende Klammer am Cursor.</summary>
    function FindName(const APosition: TTextPosition): Boolean;
    /// <summary>Qualifizierer: nur Bezeichner mit Punkten.</summary>
    function ReadQualifier: Boolean;
    /// <summary>procedure, function, constructor, destructor, property oder operator davor.</summary>
    function IsDeclaration: Boolean;
    /// <summary>Argumente bis zur passenden ")"; mit AOpenLineOnly nur bis zum Ende der Zeile der "(".
    /// True, wenn die ")" gefunden wurde.</summary>
    function ReadArguments(AOpenLineOnly: Boolean): Boolean;
    /// <summary>Behandelt das Token AScan; True, wenn die Argumente dort enden.</summary>
    function ArgumentStep(AScan: Integer; AOpenLineOnly: Boolean; var ADepth, AStart: Integer): Boolean;
    procedure AddArgument(AStart, AScan: Integer);
    /// <summary>Umgebung aus dem Token vor dem Aufruf und dem nach der Klammer.</summary>
    procedure ReadContext;
    procedure ReadAssignmentTarget;
    /// <summary>Anfang der Anweisung: zurück bis zu ";" oder begin auf Klammertiefe 0.</summary>
    function StatementStart: Integer;
  end;

function TCallSiteScan.FindName(const APosition: TTextPosition): Boolean;
var
  mIndex: Integer;
begin
  mIndex := LastCodeTokenBefore(Tokens, APosition);
  if mIndex >= 0 then
  begin
    mIndex := NameIndexAt(Tokens, mIndex, APosition);
  end;
  Result := mIndex >= 0;
  if Result then
  begin
    Site.NameIndex := mIndex;
    Site.Name := Tokens[mIndex].Text;
    Site.NameRange := TTextRange.Create(Tokens[mIndex].StartPos, Tokens[mIndex].EndPos);
    Site.OpenIndex := TRoutineBody.NextToken(Tokens, mIndex);
    Result := (Site.OpenIndex <= High(Tokens)) and Tokens[Site.OpenIndex].IsSymbol('(');
  end;
end;

function TCallSiteScan.ReadQualifier: Boolean;
var
  mScan: Integer;
begin
  Result := True;
  Site.CallStart := Site.NameIndex;
  Before := TRoutineBody.PreviousToken(Tokens, Site.NameIndex);
  while Result and (Before >= 1) and Tokens[Before].IsSymbol('.') do
  begin
    mScan := TRoutineBody.PreviousToken(Tokens, Before);
    Result := (mScan >= 0) and (Tokens[mScan].Kind = TPascalTokenKind.Identifier);
    if Result then
    begin
      Site.CallStart := mScan;
      Before := TRoutineBody.PreviousToken(Tokens, mScan);
    end;
  end;
  if Site.CallStart < Site.NameIndex then
  begin
    Site.Qualifier := TokensText(Tokens, Site.CallStart, TRoutineBody.PreviousToken(Tokens, Site.NameIndex) - 1);
  end;
end;

function TCallSiteScan.IsDeclaration: Boolean;
begin
  Result := (Before >= 0) and IsKeywordIn(Tokens[Before], ['procedure', 'function', 'constructor', 'destructor',
    'property', 'operator']);
end;

procedure TCallSiteScan.AddArgument(AStart, AScan: Integer);
var
  mArgument: TCallArgument;
begin
  if AStart < AScan then
  begin
    mArgument.First := AStart;
    mArgument.Last := TRoutineBody.PreviousToken(Tokens, AScan);
    mArgument.Text := TokensText(Tokens, mArgument.First, mArgument.Last);
    Site.Arguments := Site.Arguments + [mArgument];
  end;
end;

function TCallSiteScan.ArgumentStep(AScan: Integer; AOpenLineOnly: Boolean; var ADepth, AStart: Integer): Boolean;
begin
  Result := (AScan > High(Tokens)) or
    (AOpenLineOnly and (Tokens[AScan].StartPos.Line > Tokens[Site.OpenIndex].StartPos.Line));
  if Result then
  begin
    AddArgument(AStart, AScan);
  end
  else if IsOpening(Tokens[AScan]) then
  begin
    Inc(ADepth);
  end
  else if IsClosing(Tokens[AScan]) and (ADepth > 0) then
  begin
    Dec(ADepth);
  end
  else if (ADepth = 0) and EndsArgument(Tokens[AScan]) then
  begin
    AddArgument(AStart, AScan);
    if Tokens[AScan].IsSymbol(')') then
    begin
      Site.CloseIndex := AScan;
    end;
    Result := not Tokens[AScan].IsSymbol(',');
    AStart := TRoutineBody.NextToken(Tokens, AScan);
  end;
end;

function TCallSiteScan.ReadArguments(AOpenLineOnly: Boolean): Boolean;
var
  mScan, mDepth, mStart: Integer;
begin
  Site.Arguments := nil;
  mDepth := 0;
  mScan := TRoutineBody.NextToken(Tokens, Site.OpenIndex);
  mStart := mScan;
  while (mScan <= High(Tokens) + 1) and not ArgumentStep(mScan, AOpenLineOnly, mDepth, mStart) do
  begin
    mScan := TRoutineBody.NextToken(Tokens, mScan);
  end;
  Result := Site.CloseIndex >= 0;
end;

procedure TCallSiteScan.ReadAssignmentTarget;
var
  mTarget, mPrior: Integer;
begin
  mTarget := TRoutineBody.PreviousToken(Tokens, Before);
  mPrior := TRoutineBody.PreviousToken(Tokens, mTarget);
  while (mPrior >= 0) and not StartsStatementAfter(Tokens[mPrior]) do
  begin
    mTarget := mPrior;
    mPrior := TRoutineBody.PreviousToken(Tokens, mTarget);
  end;
  if mTarget >= 0 then
  begin
    Site.Target := TokensText(Tokens, mTarget, TRoutineBody.PreviousToken(Tokens, Before));
  end;
end;

procedure TCallSiteScan.ReadContext;
var
  mAfter: Integer;
  mEndsHere: Boolean;
begin
  mAfter := Length(Tokens);
  if Site.CloseIndex >= 0 then
  begin
    mAfter := TRoutineBody.NextToken(Tokens, Site.CloseIndex);
  end;
  mEndsHere := (Site.CloseIndex < 0) or (mAfter > High(Tokens)) or EndsStatement(Tokens[mAfter]);
  Site.Context := TCallContext.Expression;
  if (Before >= 0) and Tokens[Before].IsSymbol(':=') then
  begin
    if mEndsHere then
    begin
      Site.Context := TCallContext.Assignment;
      ReadAssignmentTarget;
    end;
  end
  else if (Before >= 0) and IsKeywordIn(Tokens[Before], ['if', 'while', 'until', 'not', 'and', 'or']) then
  begin
    Site.Context := TCallContext.Condition;
  end
  else if ((Before < 0) or StartsStatementAfter(Tokens[Before])) and mEndsHere then
  begin
    Site.Context := TCallContext.Statement;
  end;
end;

/// <summary>Kopf einer Anweisung, der zu ihr gehört.</summary>
function IsStatementHead(const AToken: TPascalToken): Boolean;
begin
  Result := IsKeywordIn(AToken, ['if', 'while', 'until', 'case', 'for', 'with']);
end;

function TCallSiteScan.StatementStart: Integer;
var
  mBefore, mDepth: Integer;
  mDone: Boolean;
begin
  Result := Site.CallStart;
  mDepth := 0;
  mDone := False;
  while not mDone do
  begin
    mBefore := TRoutineBody.PreviousToken(Tokens, Result);
    if mBefore < 0 then
    begin
      mDone := True;
    end
    else if IsClosing(Tokens[mBefore]) then
    begin
      Inc(mDepth);
    end
    else if IsOpening(Tokens[mBefore]) and (mDepth > 0) then
    begin
      Dec(mDepth);
    end
    else if (mDepth = 0) and IsStatementHead(Tokens[mBefore]) then
    begin
      Result := mBefore;
      mDone := True;
    end
    else
    begin
      mDone := (mDepth = 0) and StartsStatementAfter(Tokens[mBefore]);
    end;
    if not mDone then
    begin
      Result := mBefore;
    end;
  end;
end;

function TCallSiteScan.Read(const APosition: TTextPosition): Boolean;
begin
  Result := FindName(APosition) and ReadQualifier and not IsDeclaration;
  if Result then
  begin
    // Fehlt die ")" (gerade getippt), zählt nur der Rest der Zeile: Die nächste Zeile ist dann meist schon die
    // nächste Anweisung.
    if not ReadArguments(False) then
    begin
      ReadArguments(True);
    end;
    ReadContext;
    Site.StatementStart := StatementStart;
  end;
end;

{ TCreateMethod }

class function TCreateMethod.Site(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition;
  out ASite: TCreateCallSite): Boolean;
var
  mScan: TCallSiteScan;
begin
  mScan := Default(TCallSiteScan);
  mScan.Tokens := ATokens;
  mScan.Site.CloseIndex := -1;
  Result := mScan.Read(APosition);
  ASite := mScan.Site;
end;

class function TCreateMethod.NameFromType(const ATypeName: string): string;
begin
  Result := ATypeName;
  if Pos('<', Result) > 0 then
  begin
    Result := Copy(Result, 1, Pos('<', Result) - 1);
  end;
  Result := Result.Substring(Result.LastIndexOf('.') + 1);
  if (Length(Result) > 1) and CharInSet(Result[1], ['T', 'I']) and CharInSet(Result[2], ['A'..'Z']) then
  begin
    Result := Copy(Result, 2, MaxInt);
  end;
  if MatchText(Result, ['string', 'UnicodeString', 'AnsiString', 'WideString', 'RawByteString', 'UTF8String',
    'ShortString']) then
  begin
    Result := 'Text';
  end
  else if MatchText(Result, ['Char', 'WideChar', 'AnsiChar']) then
  begin
    Result := 'Ch';
  end
  else if SameText(Result, 'Boolean') then
  begin
    Result := 'Flag';
  end
  else if MatchText(Result, ['Integer', 'Cardinal', 'Int64', 'UInt64', 'NativeInt', 'NativeUInt', 'Byte', 'Word',
    'SmallInt', 'ShortInt', 'LongInt', 'LongWord', 'Double', 'Single', 'Extended', 'Real', 'Currency', 'Comp',
    'Variant', 'Pointer', '']) or StartsStr('{', Result) then
  begin
    Result := 'Value';
  end;
end;

class function TCreateMethod.ParameterList(const AParameters: TArray<TCreateParameter>): string;
var
  mIndex: Integer;
begin
  Result := '';
  if AParameters = nil then
  begin
    Exit;
  end;
  for mIndex := 0 to High(AParameters) do
  begin
    if mIndex > 0 then
    begin
      Result := Result + '; ';
    end;
    if AParameters[mIndex].IsConst then
    begin
      Result := Result + 'const ';
    end;
    Result := Result + AParameters[mIndex].Name + ': ' + AParameters[mIndex].TypeName;
  end;
  Result := '(' + Result + ')';
end;

class function TCreateMethod.Header(const APlan: TCreateMethodPlan; AQualified: Boolean): string;
begin
  if APlan.ResultType = '' then
  begin
    Result := 'procedure ';
  end
  else
  begin
    Result := 'function ';
  end;
  if APlan.IsClassMethod then
  begin
    Result := 'class ' + Result;
  end;
  if AQualified and (APlan.TypeName <> '') then
  begin
    Result := Result + APlan.TypeName + '.';
  end;
  Result := Result + APlan.Name + ParameterList(APlan.Parameters);
  if APlan.ResultType <> '' then
  begin
    Result := Result + ': ' + APlan.ResultType;
  end;
end;

end.
