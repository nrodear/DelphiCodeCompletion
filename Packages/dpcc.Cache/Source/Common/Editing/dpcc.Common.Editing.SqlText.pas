unit dpcc.Common.Editing.SqlText;

// SQL-Text für die Datenbank-Schnellbefehle (#302), ohne Befehlsbezug:
// Parameter (:Name) finden, lange Abfragen auf Zeilen verteilen, den SQL-Text
// einer Query aus Unit oder Formulardatei lesen und vorhandene
// ParamByName-Aufrufe sammeln.

interface

uses
  System.SysUtils;

type
  TSqlText = class
  public
    /// <summary>Parameter (:Name) in Reihenfolge, ohne Doppelte; nicht in Strings, Kommentaren
    /// und bei "::" (Typumwandlung in PostgreSQL).</summary>
    class function Params(const ASql: string): TArray<string>; static;
    /// <summary>ASql in Zeilen vor from, where, and, join, order by usw.; bis AMaxLength eine Zeile.</summary>
    class function Layout(const ASql: string; AMaxLength: Integer): TArray<string>; static;
    /// <summary>SQL.Strings bzw. CommandText der Komponente AName in der Formulardatei; '' ohne.</summary>
    class function FromForm(const AFormText, AName: string): string; static;
    /// <summary>Text eines SQL-Werts der Formulardatei: ('Zeile' 'Zeile') bzw. 'Text', lange Zeilen mit "+"
    /// fortgesetzt; False, wenn der Wert etwas anderes als Literale enthält.</summary>
    class function FormValue(const AValue: string; out AText: string): Boolean; static;
    /// <summary>Namen aus AItems, die in AOf fehlen (ohne Groß-/Kleinschreibung).</summary>
    class function Missing(const AItems, AOf: TArray<string>): TArray<string>; static;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Common.Dfm.Contract,
  dpcc.Common.Dfm.Parser,
  dpcc.Text.Chars;

function Contains(const AItems: TArray<string>; const AName: string): Boolean;
begin
  Result := IndexText(AName, AItems) >= 0;
end;

/// <summary>Steht an AIndex ein Anführungszeichen, geht AIndex auf das schließende (bzw. hinter das Ende).
/// </summary>
procedure SkipQuoted(const ASql: string; var AIndex: Integer);
var
  mQuote: Char;
begin
  if not CharInSet(ASql[AIndex], ['''', '"']) then
  begin
    Exit;
  end;
  mQuote := ASql[AIndex];
  Inc(AIndex);
  while (AIndex <= Length(ASql)) and (ASql[AIndex] <> mQuote) do
  begin
    Inc(AIndex);
  end;
end;

/// <summary>Stehen an AIndex zwei gleiche Zeichen AChar (-- bzw. ::)?</summary>
function IsDouble(const ASql: string; AIndex: Integer; AChar: Char): Boolean;
begin
  Result := (ASql[AIndex] = AChar) and (AIndex < Length(ASql)) and (ASql[AIndex + 1] = AChar);
end;

/// <summary>Beginnt an AIndex ein Parameter :Name (nicht mitten in einem Bezeichner)?</summary>
function IsParamStart(const ASql: string; AIndex: Integer): Boolean;
begin
  Result := (ASql[AIndex] = ':') and ((AIndex = 1) or not TTextChars.IsIdentChar(ASql[AIndex - 1])) and
    (AIndex < Length(ASql)) and TTextChars.IsIdentChar(ASql[AIndex + 1]);
end;

/// <summary>Name des Parameters, dessen Doppelpunkt an AIndex steht; AIndex steht danach auf dem letzten Zeichen.
/// </summary>
function ReadParam(const ASql: string; var AIndex: Integer): string;
var
  mStart: Integer;
begin
  mStart := AIndex + 1;
  while (AIndex < Length(ASql)) and TTextChars.IsIdentChar(ASql[AIndex + 1]) do
  begin
    Inc(AIndex);
  end;
  Result := Copy(ASql, mStart, AIndex - mStart + 1);
end;

{ TSqlText }

class function TSqlText.Params(const ASql: string): TArray<string>;
var
  mIndex: Integer;
  mName: string;
begin
  Result := nil;
  mIndex := 1;
  while mIndex <= Length(ASql) do
  begin
    if CharInSet(ASql[mIndex], ['''', '"']) then
    begin
      SkipQuoted(ASql, mIndex);
    end
    else if IsDouble(ASql, mIndex, '-') then
    begin
      while (mIndex <= Length(ASql)) and not CharInSet(ASql[mIndex], [#10, #13]) do
      begin
        Inc(mIndex);
      end;
    end
    else if IsDouble(ASql, mIndex, ':') then
    begin
      Inc(mIndex);
    end
    else if IsParamStart(ASql, mIndex) then
    begin
      mName := ReadParam(ASql, mIndex);
      if not Contains(Result, mName) then
      begin
        Result := Result + [mName];
      end;
    end;
    Inc(mIndex);
  end;
end;

/// <summary>ASql in Wörter teilen; Strings bleiben ein Wort.</summary>
function SqlWords(const ASql: string): TArray<string>;
var
  mIndex, mStart: Integer;
begin
  Result := nil;
  mIndex := 1;
  while mIndex <= Length(ASql) do
  begin
    while (mIndex <= Length(ASql)) and (ASql[mIndex] <= ' ') do
    begin
      Inc(mIndex);
    end;
    if mIndex > Length(ASql) then
    begin
      Break;
    end;
    mStart := mIndex;
    while (mIndex <= Length(ASql)) and (ASql[mIndex] > ' ') do
    begin
      SkipQuoted(ASql, mIndex);
      Inc(mIndex);
    end;
    Result := Result + [Copy(ASql, mStart, mIndex - mStart)];
  end;
end;

const
  cSqlBreaks: array[0..8] of string = ('from', 'where', 'and', 'or', 'having', 'union', 'values', 'set', 'join');
  cJoinKinds: array[0..5] of string = ('inner', 'left', 'right', 'full', 'cross', 'outer');

/// <summary>Folgt auf die Join-Art an AIndex (inner, left outer …) ein join?</summary>
function JoinFollows(const AWords: TArray<string>; AIndex: Integer): Boolean;
var
  mNext: Integer;
begin
  mNext := AIndex + 1;
  while (mNext <= High(AWords)) and MatchText(AWords[mNext], cJoinKinds) do
  begin
    Inc(mNext);
  end;
  Result := (mNext <= High(AWords)) and SameText(AWords[mNext], 'join');
end;

/// <summary>Beginnt mit dem Wort an AIndex eine neue Zeile (from, where, order by, left join …)?</summary>
function BreaksBefore(const AWords: TArray<string>; AIndex: Integer): Boolean;
var
  mWord: string;
  mAfterJoinKind: Boolean;
begin
  mWord := LowerCase(AWords[AIndex]);
  mAfterJoinKind := (AIndex > 0) and MatchText(AWords[AIndex - 1], cJoinKinds);
  Result := MatchStr(mWord, cSqlBreaks) and not ((mWord = 'join') and mAfterJoinKind);
  if MatchStr(mWord, ['order', 'group']) then
  begin
    Result := (AIndex < High(AWords)) and SameText(AWords[AIndex + 1], 'by');
  end;
  if MatchStr(mWord, cJoinKinds) and not mAfterJoinKind then
  begin
    Result := JoinFollows(AWords, AIndex);
  end;
end;

class function TSqlText.Layout(const ASql: string; AMaxLength: Integer): TArray<string>;
var
  mWords: TArray<string>;
  mIndex: Integer;
  mLine, mSql: string;
begin
  mSql := Trim(ASql);
  if Length(mSql) <= AMaxLength then
  begin
    Result := [mSql];
    Exit;
  end;
  mWords := SqlWords(mSql);
  Result := nil;
  mLine := '';
  for mIndex := 0 to High(mWords) do
  begin
    if BreaksBefore(mWords, mIndex) and (mLine <> '') then
    begin
      Result := Result + [mLine];
      mLine := '';
    end;
    if mLine <> '' then
    begin
      mLine := mLine + ' ';
    end;
    mLine := mLine + mWords[mIndex];
  end;
  if mLine <> '' then
  begin
    Result := Result + [mLine];
  end;
end;

function FindObject(AObject: TDfmObject; const AName: string): TDfmObject;
var
  mChild: TDfmObject;
begin
  if SameText(AObject.Name, AName) then
  begin
    Exit(AObject);
  end;
  for mChild in AObject.Children do
  begin
    Result := FindObject(mChild, AName);
    if Result <> nil then
    begin
      Exit;
    end;
  end;
  Result := nil;
end;

class function TSqlText.FormValue(const AValue: string; out AText: string): Boolean;
var
  mValue, mLine, mPlain, mRest: string;
  mContinued: Boolean;
  mSeparator: Integer;
begin
  AText := '';
  mValue := Trim(AValue);
  if StartsStr('(', mValue) and EndsStr(')', mValue) then
  begin
    mValue := Copy(mValue, 2, Length(mValue) - 2);
  end;
  mContinued := True;
  mRest := StringReplace(mValue, #13#10, #10, [rfReplaceAll]) + #10;
  mSeparator := Pos(#10, mRest);
  while mSeparator > 0 do
  begin
    mLine := Trim(Copy(mRest, 1, mSeparator - 1));
    Delete(mRest, 1, mSeparator);
    mSeparator := Pos(#10, mRest);
    if mLine = '' then
    begin
      Continue;
    end;
    if not TStringLiterals.PlainText(mLine, mPlain) then
    begin
      AText := '';
      Exit(False);
    end;
    if not mContinued then
    begin
      AText := AText + #13#10;
    end;
    AText := AText + mPlain;
    // Lange DFM-Zeilen setzen sich mit "+" in der nächsten fort.
    mContinued := EndsStr('+', mLine);
  end;
  Result := True;
end;

class function TSqlText.FromForm(const AFormText, AName: string): string;
var
  mDocument: TDfmDocument;
  mFound: TDfmObject;
  mProp: TDfmProperty;
begin
  Result := '';
  // Name ohne Datenmodul-Präfix: DM.Q steht in der DFM als Q.
  mDocument := TDfmParser.Parse(AFormText);
  try
    if mDocument.Root = nil then
    begin
      Exit;
    end;
    mFound := FindObject(mDocument.Root, Copy(AName, LastDelimiter('.', AName) + 1, MaxInt));
    if mFound = nil then
    begin
      Exit;
    end;
    for mProp in mFound.Properties do
    begin
      if SameText(mProp.Name, 'SQL.Strings') or SameText(mProp.Name, 'CommandText') then
      begin
        FormValue(mProp.Value, Result);
        Exit;
      end;
    end;
  finally
    mDocument.Free;
  end;
end;

class function TSqlText.Missing(const AItems, AOf: TArray<string>): TArray<string>;
var
  mItem: string;
begin
  Result := nil;
  for mItem in AItems do
  begin
    if not Contains(AOf, mItem) then
    begin
      Result := Result + [mItem];
    end;
  end;
end;

end.
