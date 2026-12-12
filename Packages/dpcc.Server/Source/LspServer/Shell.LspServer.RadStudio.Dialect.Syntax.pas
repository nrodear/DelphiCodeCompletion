unit Shell.LspServer.RadStudio.Dialect.Syntax;

// Teil von Shell.LspServer.RadStudio.Dialect (Übersetzer für den LSP-Dialekt der RAD-Studio-IDE): Zerlegung von
// Pascal-Text ohne Lexer – Klammern und Zeichenketten übergehen, Namen und Typen aus Deklarationen und Parametern
// lösen, Routinenköpfe zerlegen und als Kopfzeile wieder zusammensetzen (TRadRoutineHead, TRadSyntax).
// Eigenständig, weil es reine Textarbeit ohne JSON und ohne Zustand ist, die Hover, Parameterhilfe, die Einträge
// der Vervollständigung und kibitzkind gemeinsam brauchen. TRadStudioDialect.ParseRoutine, ResolveParameters und
// RoutineCaption rufen diese Routinen; TRadRoutineHead ist dort als Alias sichtbar.

interface

type
  /// <summary>Routinenkopf, zerlegt aus "function Twice(const A, B: Integer): Integer; overload;".</summary>
  TRadRoutineHead = record
    /// <summary>Schlüsselwörter vor dem Namen: "function", "class procedure", "constructor" …</summary>
    Head: string;
    /// <summary>Name wie geschrieben (auch "TFoo.Bar" oder generisch).</summary>
    Name: string;
    /// <summary>Je Parameter einer mit Typ, Gruppen aufgelöst: "const A: Integer", "const B: Integer".</summary>
    Parameters: TArray<string>;
    /// <summary>Ergebnistyp; '' bei Prozeduren.</summary>
    ResultType: string;
  end;

  /// <summary>Zerlegung von Deklarationen und Routinenköpfen als Text; die Beschreibung steht je Routine im
  /// implementation-Teil.</summary>
  TRadSyntax = class
  public
    class function IsIdentChar(AChar: Char): Boolean; static;
    class function CollapseSpaces(const AText: string): string; static;
    class function LeadingIdentifier(const AText: string): string; static;
    class function StripSemicolons(const AText: string): string; static;
    class function PosTop(const AText: string; AChar: Char; AFrom: Integer): Integer; static;
    class function SplitTop(const AText: string; ADelimiter: Char): TArray<string>; static;
    class function WordPosTop(const AText: string; const AWords: array of string): Integer; static;
    class function AfterName(const ASignature, AName: string): string; static;
    class function TypeRhs(const ASignature: string): string; static;
    class function IsPlainTypeName(const AText: string): Boolean; static;
    class procedure SplitParameter(const AParameter: string; out AName, AType: string); static;
    class function NameAndType(const ADeclaration: string; out AName, AType: string): Boolean; static;
    /// <summary>Zerlegt einen Routinenkopf; False, wenn AText keiner ist.</summary>
    class function ParseRoutine(const AText: string; out AHead: TRadRoutineHead): Boolean; static;
    /// <summary>Parameterliste (Text zwischen den Klammern) einzeln mit Typ: "A, B: Integer" →
    /// ["A: Integer", "B: Integer"], Modifizierer je Name.</summary>
    class function ResolveParameters(const AText: string): TArray<string>; static;
    /// <summary>"function Q.Name(A: Integer; B: Integer): Integer" mit AQualifier ("TProbe." oder '').</summary>
    class function RoutineCaption(const AHead: TRadRoutineHead; const AQualifier: string): string; static;
  end;

const
  /// <summary>Wörter nach dem Typ einer Property (Zugriff), die nicht in die Kopfzeile gehören.</summary>
  cAccessWords: array[0..9] of string = ('read', 'write', 'index', 'default', 'nodefault', 'stored', 'implements',
    'dispid', 'readonly', 'writeonly');

implementation

uses
  System.SysUtils,
  System.StrUtils;

/// <summary>Zeichen eines Bezeichners (auch &amp;-Escape und Unicode-Buchstaben).</summary>
class function TRadSyntax.IsIdentChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '0'..'9', '_', '&']) or (Ord(AChar) > 127);
end;

/// <summary>Leerraum (auch Zeilenumbrüche) als ein Leerzeichen.</summary>
class function TRadSyntax.CollapseSpaces(const AText: string): string;
var
  mIndex: Integer;
  mSpace: Boolean;
  mBuilder: TStringBuilder;
begin
  mBuilder := TStringBuilder.Create;
  try
    mSpace := False;
    for mIndex := 1 to Length(AText) do
    begin
      if CharInSet(AText[mIndex], [' ', #9, #13, #10]) then
      begin
        mSpace := True;
      end
      else
      begin
        if mSpace and (mBuilder.Length > 0) then
        begin
          mBuilder.Append(' ');
        end;
        mSpace := False;
        mBuilder.Append(AText[mIndex]);
      end;
    end;
    Result := mBuilder.ToString;
  finally
    mBuilder.Free;
  end;
end;

/// <summary>Erster Bezeichner von AText (Leerraum davor übergangen); '' ohne.</summary>
class function TRadSyntax.LeadingIdentifier(const AText: string): string;
var
  mIndex, mStart: Integer;
begin
  mIndex := 1;
  while (mIndex <= Length(AText)) and CharInSet(AText[mIndex], [' ', #9, #13, #10]) do
  begin
    Inc(mIndex);
  end;
  mStart := mIndex;
  while (mIndex <= Length(AText)) and IsIdentChar(AText[mIndex]) do
  begin
    Inc(mIndex);
  end;
  Result := Copy(AText, mStart, mIndex - mStart);
end;

/// <summary>Ohne abschließende ";" und Leerraum.</summary>
class function TRadSyntax.StripSemicolons(const AText: string): string;
begin
  Result := TrimRight(AText);
  while EndsStr(';', Result) do
  begin
    Result := TrimRight(Copy(Result, 1, Length(Result) - 1));
  end;
end;

/// <summary>Position des ersten AChar ab AFrom außerhalb von Klammern ( [ &lt; und Zeichenketten; 0 ohne.</summary>
class function TRadSyntax.PosTop(const AText: string; AChar: Char; AFrom: Integer): Integer;
var
  mIndex, mDepth: Integer;
  mQuoted: Boolean;
begin
  Result := 0;
  mDepth := 0;
  mQuoted := False;
  for mIndex := AFrom to Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      mQuoted := not mQuoted;
      Continue;
    end;
    if mQuoted then
    begin
      Continue;
    end;
    if (mDepth <= 0) and (AText[mIndex] = AChar) then
    begin
      Exit(mIndex);
    end;
    case AText[mIndex] of
      '(', '[', '<':
        Inc(mDepth);
      ')', ']', '>':
        Dec(mDepth);
    end;
  end;
end;

/// <summary>AText an ADelimiter außerhalb von Klammern und Zeichenketten geteilt.</summary>
class function TRadSyntax.SplitTop(const AText: string; ADelimiter: Char): TArray<string>;
var
  mStart, mPos: Integer;
begin
  Result := nil;
  mStart := 1;
  while True do
  begin
    mPos := PosTop(AText, ADelimiter, mStart);
    if mPos = 0 then
    begin
      Result := Result + [Copy(AText, mStart, MaxInt)];
      Break;
    end;
    Result := Result + [Copy(AText, mStart, mPos - mStart)];
    mStart := mPos + 1;
  end;
end;

/// <summary>Position der Klammer ")", die die Klammer bei AOpen schließt; 0 ohne.</summary>
function MatchingClose(const AText: string; AOpen: Integer): Integer;
var
  mIndex, mDepth: Integer;
  mQuoted: Boolean;
begin
  Result := 0;
  mDepth := 0;
  mQuoted := False;
  for mIndex := AOpen to Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      mQuoted := not mQuoted;
      Continue;
    end;
    if mQuoted then
    begin
      Continue;
    end;
    if AText[mIndex] = '(' then
    begin
      Inc(mDepth);
    end
    else if AText[mIndex] = ')' then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Exit(mIndex);
      end;
    end;
  end;
end;

/// <summary>Position des ersten ganzen Worts aus AWords außerhalb von Klammern und Zeichenketten; 0 ohne.</summary>
class function TRadSyntax.WordPosTop(const AText: string; const AWords: array of string): Integer;
var
  mIndex, mStart, mDepth: Integer;
  mQuoted: Boolean;
begin
  Result := 0;
  mDepth := 0;
  mQuoted := False;
  mIndex := 1;
  while mIndex <= Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      mQuoted := not mQuoted;
      Inc(mIndex);
      Continue;
    end;
    if mQuoted then
    begin
      Inc(mIndex);
      Continue;
    end;
    if IsIdentChar(AText[mIndex]) then
    begin
      mStart := mIndex;
      while (mIndex <= Length(AText)) and IsIdentChar(AText[mIndex]) do
      begin
        Inc(mIndex);
      end;
      if (mDepth <= 0) and (IndexText(Copy(AText, mStart, mIndex - mStart), AWords) >= 0) then
      begin
        Exit(mStart);
      end;
      Continue;
    end;
    case AText[mIndex] of
      '(', '[', '<':
        Inc(mDepth);
      ')', ']', '>':
        Dec(mDepth);
    end;
    Inc(mIndex);
  end;
end;

/// <summary>Teil der Signatur hinter dem Namen bis zum ersten ";" außerhalb von Klammern, z. B.
/// "(const A: Integer): Integer"; '' ohne Namen.</summary>
class function TRadSyntax.AfterName(const ASignature, AName: string): string;
var
  mUpper, mName: string;
  mPos, mIndex, mDepth: Integer;
  mFound: Boolean;
begin
  Result := '';
  mUpper := UpperCase(ASignature);
  mName := UpperCase(AName);
  mPos := Pos(mName, mUpper);
  mFound := False;
  while mPos > 0 do
  begin
    // Ganzes Wort: davor kein Buchstabe, dahinter keiner.
    if ((mPos = 1) or not CharInSet(mUpper[mPos - 1], ['A'..'Z', '0'..'9', '_', '.'])) and
      ((mPos + Length(mName) > Length(mUpper)) or not CharInSet(mUpper[mPos + Length(mName)], ['A'..'Z', '0'..'9',
      '_'])) then
    begin
      mFound := True;
      Break;
    end;
    mPos := PosEx(mName, mUpper, mPos + 1);
  end;
  if not mFound then
  begin
    Exit;
  end;
  mIndex := mPos + Length(mName);
  mDepth := 0;
  while mIndex <= Length(ASignature) do
  begin
    case ASignature[mIndex] of
      '(', '[', '<':
        Inc(mDepth);
      ')', ']', '>':
        Dec(mDepth);
      ';':
        if mDepth <= 0 then
        begin
          Break;
        end;
    end;
    Result := Result + ASignature[mIndex];
    Inc(mIndex);
  end;
  Result := Trim(Result);
  // Generische Parameter des Namens (Foo<T>(…)) bleiben vorn stehen.
end;

/// <summary>Rechte Seite einer Typdeklaration "TFoo = class(TBar);" ohne ";": "class(TBar)"; '' ohne "=".</summary>
class function TRadSyntax.TypeRhs(const ASignature: string): string;
var
  mPos: Integer;
begin
  Result := '';
  mPos := PosTop(ASignature, '=', 1);
  if mPos = 0 then
  begin
    Exit;
  end;
  Result := Trim(Copy(ASignature, mPos + 1, MaxInt));
  mPos := PosTop(Result, ';', 1);
  if mPos > 0 then
  begin
    Result := Trim(Copy(Result, 1, mPos - 1));
  end;
end;

/// <summary>Nur ein (qualifizierter) Typname ohne Typargumente und Schlüsselwörter.</summary>
class function TRadSyntax.IsPlainTypeName(const AText: string): Boolean;
var
  mChar: Char;
begin
  Result := (AText <> '') and not StartsText('type ', AText);
  for mChar in AText do
  begin
    if not (IsIdentChar(mChar) or (mChar = '.')) then
    begin
      Exit(False);
    end;
  end;
end;

/// <summary>Name und Typ eines Parameters ("const A: Integer = 0" → A, Integer).</summary>
class procedure TRadSyntax.SplitParameter(const AParameter: string; out AName, AType: string);
var
  mText, mWord: string;
  mPos: Integer;
begin
  mText := Trim(AParameter);
  while StartsStr('[', mText) and (Pos(']', mText) > 0) do
  begin
    mText := TrimLeft(Copy(mText, Pos(']', mText) + 1, MaxInt));
  end;
  mWord := LowerCase(LeadingIdentifier(mText));
  if (mWord = 'const') or (mWord = 'var') or (mWord = 'out') or (mWord = 'constref') then
  begin
    mText := TrimLeft(Copy(mText, Length(mWord) + 1, MaxInt));
  end;
  mPos := PosTop(mText, ':', 1);
  if mPos = 0 then
  begin
    AName := Trim(mText);
    AType := '';
    Exit;
  end;
  AName := Trim(Copy(mText, 1, mPos - 1));
  AType := Trim(Copy(mText, mPos + 1, MaxInt));
  mPos := PosTop(AType, '=', 1);
  if mPos > 0 then
  begin
    AType := Trim(Copy(AType, 1, mPos - 1));
  end;
end;

/// <summary>"P: TProbe" bzw. "GCounter: TCount = 0" → Name und Typ; False, wenn es keine solche Deklaration ist.
/// </summary>
class function TRadSyntax.NameAndType(const ADeclaration: string; out AName, AType: string): Boolean;
var
  mText, mBefore: string;
  mPos: Integer;
  mChar: Char;
begin
  Result := False;
  AType := '';
  mText := Trim(ADeclaration);
  AName := LeadingIdentifier(mText);
  mPos := PosTop(mText, ':', 1);
  if (AName = '') or (mPos = 0) then
  begin
    Exit;
  end;
  // Vor dem Doppelpunkt nur Namen ("A, B"), kein Kopf wie "property X" oder "function F".
  mBefore := StringReplace(Trim(Copy(mText, 1, mPos - 1)), ', ', ',', [rfReplaceAll]);
  for mChar in mBefore do
  begin
    if not (IsIdentChar(mChar) or (mChar = ',')) then
    begin
      Exit;
    end;
  end;
  AType := Trim(Copy(mText, mPos + 1, MaxInt));
  mPos := PosTop(AType, '=', 1);
  if mPos > 0 then
  begin
    AType := Trim(Copy(AType, 1, mPos - 1));
  end;
  Result := AType <> '';
end;

class function TRadSyntax.ParseRoutine(const AText: string; out AHead: TRadRoutineHead): Boolean;
var
  mText, mWord, mLower: string;
  mIndex, mStart, mDepth, mClose, mEnd: Integer;
begin
  AHead := Default(TRadRoutineHead);
  Result := False;
  mText := Trim(AText);
  mIndex := 1;
  // Schlüsselwörter vor dem Namen.
  while True do
  begin
    while (mIndex <= Length(mText)) and CharInSet(mText[mIndex], [' ', #9]) do
    begin
      Inc(mIndex);
    end;
    mStart := mIndex;
    while (mIndex <= Length(mText)) and IsIdentChar(mText[mIndex]) do
    begin
      Inc(mIndex);
    end;
    mWord := Copy(mText, mStart, mIndex - mStart);
    mLower := LowerCase(mWord);
    if (mLower <> 'class') and (mLower <> 'procedure') and (mLower <> 'function') and (mLower <> 'constructor') and
      (mLower <> 'destructor') and (mLower <> 'operator') then
    begin
      Exit;
    end;
    if AHead.Head <> '' then
    begin
      AHead.Head := AHead.Head + ' ';
    end;
    AHead.Head := AHead.Head + mLower;
    if mLower <> 'class' then
    begin
      Break;
    end;
  end;
  // Name bis zur Parameterliste, zum Ergebnistyp oder zum Ende des Kopfs.
  while (mIndex <= Length(mText)) and CharInSet(mText[mIndex], [' ', #9]) do
  begin
    Inc(mIndex);
  end;
  mStart := mIndex;
  mDepth := 0;
  while mIndex <= Length(mText) do
  begin
    if mText[mIndex] = '<' then
    begin
      Inc(mDepth);
    end
    else if mText[mIndex] = '>' then
    begin
      Dec(mDepth);
    end
    else if (mDepth <= 0) and CharInSet(mText[mIndex], ['(', ':', ';', '=', ' ', #9]) then
    begin
      Break;
    end;
    Inc(mIndex);
  end;
  AHead.Name := Trim(Copy(mText, mStart, mIndex - mStart));
  if AHead.Name = '' then
  begin
    Exit;
  end;
  while (mIndex <= Length(mText)) and CharInSet(mText[mIndex], [' ', #9]) do
  begin
    Inc(mIndex);
  end;
  if (mIndex <= Length(mText)) and (mText[mIndex] = '(') then
  begin
    mClose := MatchingClose(mText, mIndex);
    if mClose = 0 then
    begin
      mClose := Length(mText) + 1;
    end;
    AHead.Parameters := ResolveParameters(Copy(mText, mIndex + 1, mClose - mIndex - 1));
    mIndex := mClose + 1;
  end;
  while (mIndex <= Length(mText)) and CharInSet(mText[mIndex], [' ', #9]) do
  begin
    Inc(mIndex);
  end;
  if (mIndex <= Length(mText)) and (mText[mIndex] = ':') then
  begin
    mEnd := PosTop(mText, ';', mIndex + 1);
    if mEnd = 0 then
    begin
      mEnd := Length(mText) + 1;
    end;
    AHead.ResultType := Trim(Copy(mText, mIndex + 1, mEnd - mIndex - 1));
  end;
  Result := True;
end;

class function TRadSyntax.ResolveParameters(const AText: string): TArray<string>;
var
  mGroup, mRest, mPrefix, mWord, mNames, mType, mName: string;
  mPos: Integer;
begin
  Result := nil;
  for mGroup in SplitTop(AText, ';') do
  begin
    mRest := Trim(mGroup);
    if mRest = '' then
    begin
      Continue;
    end;
    mPrefix := '';
    // Attribute vor dem Parameter ([ref]).
    while StartsStr('[', mRest) and (Pos(']', mRest) > 0) do
    begin
      mPos := Pos(']', mRest);
      mPrefix := mPrefix + Copy(mRest, 1, mPos) + ' ';
      mRest := TrimLeft(Copy(mRest, mPos + 1, MaxInt));
    end;
    mWord := LeadingIdentifier(mRest);
    if SameText(mWord, 'const') or SameText(mWord, 'var') or SameText(mWord, 'out') or
      SameText(mWord, 'constref') then
    begin
      mPrefix := mPrefix + mWord + ' ';
      mRest := TrimLeft(Copy(mRest, Length(mWord) + 1, MaxInt));
    end;
    mPos := PosTop(mRest, ':', 1);
    if mPos > 0 then
    begin
      mNames := Copy(mRest, 1, mPos - 1);
      mType := Trim(Copy(mRest, mPos + 1, MaxInt));
    end
    else
    begin
      // Untypisiert (var Message).
      mNames := mRest;
      mType := '';
    end;
    for mName in mNames.Split([',']) do
    begin
      if Trim(mName) = '' then
      begin
        Continue;
      end;
      if mType <> '' then
      begin
        Result := Result + [mPrefix + Trim(mName) + ': ' + mType];
      end
      else
      begin
        Result := Result + [mPrefix + Trim(mName)];
      end;
    end;
  end;
end;

class function TRadSyntax.RoutineCaption(const AHead: TRadRoutineHead; const AQualifier: string): string;
begin
  Result := AHead.Head + ' ' + AQualifier + AHead.Name;
  if Length(AHead.Parameters) > 0 then
  begin
    Result := Result + '(' + string.Join('; ', AHead.Parameters) + ')';
  end;
  if AHead.ResultType <> '' then
  begin
    Result := Result + ': ' + AHead.ResultType;
  end;
end;

end.
