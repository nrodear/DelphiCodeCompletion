unit dpcc.Core.Completion.Word;

// Wortgrenzen in einer Editorzeile für die Vervollständigung: Anfang des
// Bezeichners vor dem Cursor (Präfix) und sein Ende hinter dem Cursor (Look-ahead,
// Hover). Was das Übernehmen mitten im Wort vom Rest ersetzt, entscheidet seit
// 12.12.2026 TCompletionRest (dpcc.Common.Lsp.CompletionRest): nur, wenn der Eintrag
// mit dem Rest endet ("TStringL|ist" + TStringList → "TStringList"), sonst bleibt er
// stehen ("Fo|Bar" + Format → "Format|Bar").

interface

uses
  System.SysUtils,
  dpcc.Common.Configuration.FieldNameRoutines;

type
  TDpccWord = class
  public
    class function IsIdentifierChar(AChar: Char): Boolean; static;
    /// <summary>Anfang des Bezeichners vor ACharacter (0-basiert, Zeichen vor dem Cursor).</summary>
    class function StartBefore(const ALine: string; ACharacter: Integer): Integer; static;
    /// <summary>Ende des Bezeichners ab ACharacter (0-basiert, exklusiv); ACharacter, wenn dort keiner
    /// weitergeht.</summary>
    class function EndAfter(const ALine: string; ACharacter: Integer): Integer; static;
    /// <summary>Steht der Cursor (ACharacter Zeichen vor ihm) im ersten String-Argument von FieldByName,
    /// FindField oder ParamByName (#461)? Dort öffnet dpcc die Vervollständigung trotz String (#435).</summary>
    class function InDataNameString(const ALine: string; ACharacter: Integer): Boolean; overload; static;
    /// <summary>Wie oben, dazu die weiteren Stellen, die auch der Server kennt (TDataFieldNames.CallAt): FindParam,
    /// DS.FieldValues['…'], DS['…'], Locate, Lookup, X.DataField := '…' und Verwandte, FindComponent,
    /// FindChildControl und die eigenen Hilfsroutinen ARoutines (completion.fieldNameRoutines). Ob dort Namen
    /// kommen, entscheidet der Server.</summary>
    class function InDataNameString(const ALine: string; ACharacter: Integer;
      const ARoutines: TArray<TFieldNameRoutine>): Boolean; overload; static;
    /// <summary>Öffnet ein getipptes "'" hier die Liste von selbst? Wie InDataNameString mit ARoutines, aber ohne
    /// die Kurzform DS['…']: Das Plugin weiß nicht, ob DS eine Datenmenge ist (Dict['…'], Strings['…']), und ein
    /// leeres Fenster soll dort nicht aufgehen. Strg+Leertaste fragt an der Kurzform wie an den anderen
    /// Stellen.</summary>
    class function OpensOnQuote(const ALine: string; ACharacter: Integer;
      const ARoutines: TArray<TFieldNameRoutine>): Boolean; static;
    /// <summary>Steht der Cursor (ACharacter Zeichen vor ihm) direkt hinter einem "%" im String-Argument von
    /// Format, CreateFmt, ShowMessageFmt und Verwandten (K6)? Dort öffnet dpcc die Vervollständigung trotz String
    /// (#435); ob es wirklich der Formatstring ist, entscheidet der Server. "%%" ist ein Prozentzeichen.</summary>
    class function InFormatString(const ALine: string; ACharacter: Integer): Boolean; static;
    /// <summary>Steht der Cursor im ersten String-Argument von FieldByName, FindField, ParamByName oder FindParam
    /// ohne Datenmenge davor (auch hinter Fields. bzw. Params.) im Rumpf von "with Q do" mit Q als einzigem Ziel
    /// (TDataFieldNames.WithCallAt)? ALine ist die Zeile ALineIndex; AText liefert den Text der Unit und wird nur
    /// gerufen, wenn die Zeile nach einem solchen Aufruf aussieht.</summary>
    class function InWithDataNameString(const ALine: string; ACharacter, ALineIndex: Integer;
      const AText: TFunc<string>): Boolean; static;
  end;

implementation

uses
  System.RegularExpressions,
  dpcc.Common.Editing.DataFieldNames;

{ TDpccWord }

class function TDpccWord.IsIdentifierChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) or (Ord(AChar) > 127);
end;

class function TDpccWord.StartBefore(const ALine: string; ACharacter: Integer): Integer;
begin
  Result := ACharacter;
  if Result > Length(ALine) then
  begin
    Result := Length(ALine);
  end;
  while (Result > 0) and IsIdentifierChar(ALine[Result]) do
  begin
    Dec(Result);
  end;
end;

class function TDpccWord.EndAfter(const ALine: string; ACharacter: Integer): Integer;
begin
  Result := ACharacter;
  if Result < 0 then
  begin
    Result := 0;
  end;
  while (Result < Length(ALine)) and IsIdentifierChar(ALine[Result + 1]) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Öffnendes Hochkomma (ab 1) des Strings, in dem der Cursor (ACharacter Zeichen vor ihm) steht; '' zählt
/// als Inhalt. 0 außerhalb eines Strings und hinter "//".</summary>
function OpenQuoteBefore(const ALine: string; ACharacter: Integer): Integer;
var
  mIndex: Integer;
begin
  Result := 0;
  mIndex := 1;
  while (mIndex <= ACharacter) and (mIndex <= Length(ALine)) do
  begin
    if ALine[mIndex] = '''' then
    begin
      if Result = 0 then
      begin
        Result := mIndex;
      end
      else if (mIndex < Length(ALine)) and (mIndex < ACharacter) and (ALine[mIndex + 1] = '''') then
      begin
        Inc(mIndex);
      end
      else
      begin
        Result := 0;
      end;
    end
    else if (Result = 0) and (ALine[mIndex] = '/') and (mIndex < Length(ALine)) and (ALine[mIndex + 1] = '/') then
    begin
      Exit(0);
    end;
    Inc(mIndex);
  end;
end;

class function TDpccWord.InDataNameString(const ALine: string; ACharacter: Integer): Boolean;
begin
  Result := InDataNameString(ALine, ACharacter, nil);
end;

class function TDpccWord.InDataNameString(const ALine: string; ACharacter: Integer;
  const ARoutines: TArray<TFieldNameRoutine>): Boolean;
var
  mOpen: Integer;
  mCall: TDataNameCall;
begin
  mOpen := OpenQuoteBefore(ALine, ACharacter);
  Result := (mOpen > 0) and TRegEx.IsMatch(Copy(ALine, 1, mOpen - 1),
    '\w\s*\.\s*(FieldByName|FindField|ParamByName)\s*\(\s*$', [roIgnoreCase]);
  // Weitere Stellen wie im Server (dpcc.Common.Editing.DataNameSites).
  if not Result and (mOpen > 0) then
  begin
    Result := TDataFieldNames.CallAt(ALine, ACharacter, ARoutines, mCall);
  end;
end;

class function TDpccWord.OpensOnQuote(const ALine: string; ACharacter: Integer;
  const ARoutines: TArray<TFieldNameRoutine>): Boolean;
var
  mCall: TDataNameCall;
begin
  Result := InDataNameString(ALine, ACharacter, ARoutines);
  // Kurzform DS['…']: einzige Stelle ohne Methode (dpcc.Common.Editing.DataNameSites).
  if Result and TDataFieldNames.CallAt(ALine, ACharacter, ARoutines, mCall) and (mCall.Method = '') and
    (mCall.Kind = TDataNameKind.Field) and (mCall.Via = TDataNameVia.DataSet) then
  begin
    Result := False;
  end;
end;

class function TDpccWord.InWithDataNameString(const ALine: string; ACharacter, ALineIndex: Integer;
  const AText: TFunc<string>): Boolean;
var
  mOpen: Integer;
  mCall: TDataNameCall;
begin
  mOpen := OpenQuoteBefore(ALine, ACharacter);
  // Davor wie bei TDataFieldNames.WithCallAt kein Punkt, auch nicht mit Leerraum dazwischen.
  Result := (mOpen > 0) and Assigned(AText) and TRegEx.IsMatch(Copy(ALine, 1, mOpen - 1),
    TDataFieldNames.cBareCallStart +
    '(?:(?:Fields|Params|Parameters|ParamData)\s*\.\s*)?(FieldByName|FindField|ParamByName|FindParam)' +
    '\s*\(\s*$', [roIgnoreCase]) and TDataFieldNames.WithCallAt(ALine, ACharacter, AText(), ALineIndex, mCall);
end;

class function TDpccWord.InFormatString(const ALine: string; ACharacter: Integer): Boolean;
var
  mOpen, mPercents: Integer;
begin
  Result := False;
  mOpen := OpenQuoteBefore(ALine, ACharacter);
  if (mOpen = 0) or (ACharacter > Length(ALine)) then
  begin
    Exit;
  end;
  // Direkt vor dem Cursor eine ungerade Zahl "%".
  mPercents := 0;
  while (ACharacter - mPercents > mOpen) and (ALine[ACharacter - mPercents] = '%') do
  begin
    Inc(mPercents);
  end;
  // Der String steht im innersten offenen Aufruf einer Formatroutine (FmtStr: hinter dem ersten Argument).
  Result := Odd(mPercents) and TRegEx.IsMatch(Copy(ALine, 1, mOpen - 1),
    '\b(Format|FmtStr|FormatBuf|StrFmt|StrLFmt|WideFormat|WideFmtStr|CreateFmt|CreateFmtHelp|AppendFormat|' +
    'ShowMessageFmt)\s*\([^()]*$', [roIgnoreCase]);
end;

end.
