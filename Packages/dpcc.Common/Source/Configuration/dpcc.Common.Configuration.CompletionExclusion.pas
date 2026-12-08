unit dpcc.Common.Configuration.CompletionExclusion;

// Ausschlussliste der Vervollständigung (T6, completion.exclude): Units und Symbole, die dpcc nie aus einer nicht
// eingebundenen Unit vorschlägt und für die es nie selbst einen uses-Eintrag schreibt.
// Syntax der Muster (Groß-/Kleinschreibung egal wie in Pascal; Leerraum am Rand und leere Einträge fallen weg):
// - Jedes Muster gilt für den vollen Unit-Namen samt Namespace: "Vcl.Imaging.pngimage", "Winapi.*", "*.Tests".
//   "*" steht für beliebig viele Zeichen, auch Punkte; andere Platzhalter gibt es nicht.
// - Hat das Muster einen Punkt und nach dem letzten Punkt einen Namen ohne "*", gilt es zusätzlich für ein Symbol
//   oberster Ebene: Der Teil nach dem letzten Punkt ist der Name des Symbols, der Teil davor das Muster seiner Unit.
//   "System.SysUtils.StrToIntDef" schließt nur dieses Symbol aus, "*.TFoo" TFoo aus jeder Unit.
// - Ein Name ohne Punkt ist eine Unit ohne Namespace ("Windows"), kein Symbol.
// Compile übersetzt die Muster einmal beim Lesen der Einstellungen (groß geschrieben, ohne "*" als schlichter
// Vergleich, Symbolmuster nach Name und Unit-Muster getrennt). Danach kostet das Prüfen eines Namens je Muster einen
// Vergleich ohne neue Zeichenketten; Symbolmuster vergleichen zuerst nur den Namen.

interface

type
  /// <summary>Ein übersetztes Muster: groß geschrieben; Wild = enthält "*".</summary>
  TCompletionExclusionPattern = record
    Text: string;
    Wild: Boolean;
  end;

  /// <summary>Übersetzte Ausschlussliste (completion.exclude, T6). Leer (Vorgabe): schließt nichts aus.</summary>
  TCompletionExclusion = record
  private
    FPatterns: TArray<string>;
    FUnits: TArray<TCompletionExclusionPattern>;
    // Je Symbolmuster der Name (groß) und das Muster seiner Unit an derselben Position.
    FSymbolNames: TArray<string>;
    FSymbolUnits: TArray<TCompletionExclusionPattern>;
    class function Pattern(const AText: string): TCompletionExclusionPattern; static;
    class function PatternMatches(const APattern: TCompletionExclusionPattern; const AUpper: string): Boolean;
      static;
  public
    /// <summary>Übersetzt APatterns (Leerraum am Rand entfernt, leere Einträge weg).</summary>
    class function Compile(const APatterns: TArray<string>): TCompletionExclusion; static;
    /// <summary>Einträge eines Texts mit ";" dazwischen (so schreibt ihn die Optionsseite), ohne leere.</summary>
    class function Split(const AText: string): TArray<string>; static;
    /// <summary>Passt AText auf das Muster APattern ("*" = beliebig viele Zeichen, ohne Groß-/Kleinschreibung)?
    /// Reine Funktion, für Tests und einzelne Prüfungen; die Liste nutzt die übersetzte Form.</summary>
    class function Matches(const APattern, AText: string): Boolean; static;
    /// <summary>Keine Muster: Die Vervollständigung verhält sich wie ohne Liste.</summary>
    function IsEmpty: Boolean;
    /// <summary>Schließt ein Muster die Unit AUnitName aus?</summary>
    function ExcludesUnit(const AUnitName: string): Boolean;
    /// <summary>Schließt ein Symbolmuster das Symbol ASymbolName aus AUnitName aus? Prüft zuerst nur den Namen.
    /// </summary>
    function ExcludesSymbol(const AUnitName, ASymbolName: string): Boolean;
    /// <summary>Unit oder Symbol ausgeschlossen; ASymbolName '' prüft nur die Unit.</summary>
    function Excludes(const AUnitName, ASymbolName: string): Boolean;
    /// <summary>Die Muster, wie sie in der Einstellung standen (ohne leere).</summary>
    property Patterns: TArray<string> read FPatterns;
  end;

implementation

uses
  System.SysUtils;

/// <summary>Platzhaltervergleich auf schon groß geschriebenen Texten: "*" passt auf beliebig viele Zeichen. Gierig
/// mit Rücksprung zum letzten "*" (linear bis quadratisch in der Länge, ohne neue Zeichenketten).</summary>
function WildMatches(const APattern, AText: string): Boolean;
var
  mPattern, mText, mStar, mMark: Integer;
begin
  mPattern := 1;
  mText := 1;
  mStar := 0;
  mMark := 0;
  while mText <= Length(AText) do
  begin
    if (mPattern <= Length(APattern)) and (APattern[mPattern] = '*') then
    begin
      mStar := mPattern;
      mMark := mText;
      Inc(mPattern);
    end
    else if (mPattern <= Length(APattern)) and (APattern[mPattern] = AText[mText]) then
    begin
      Inc(mPattern);
      Inc(mText);
    end
    else if mStar > 0 then
    begin
      mPattern := mStar + 1;
      Inc(mMark);
      mText := mMark;
    end
    else
    begin
      Exit(False);
    end;
  end;
  while (mPattern <= Length(APattern)) and (APattern[mPattern] = '*') do
  begin
    Inc(mPattern);
  end;
  Result := mPattern > Length(APattern);
end;

{ TCompletionExclusion }

class function TCompletionExclusion.Pattern(const AText: string): TCompletionExclusionPattern;
begin
  Result.Text := UpperCase(AText);
  Result.Wild := Pos('*', AText) > 0;
end;

class function TCompletionExclusion.PatternMatches(const APattern: TCompletionExclusionPattern;
  const AUpper: string): Boolean;
begin
  if APattern.Wild then
  begin
    Result := WildMatches(APattern.Text, AUpper);
  end
  else
  begin
    Result := APattern.Text = AUpper;
  end;
end;

class function TCompletionExclusion.Compile(const APatterns: TArray<string>): TCompletionExclusion;
var
  mItem, mText, mName, mUnit: string;
  mDot: Integer;
begin
  Result.FPatterns := nil;
  Result.FUnits := nil;
  Result.FSymbolNames := nil;
  Result.FSymbolUnits := nil;
  for mItem in APatterns do
  begin
    mText := Trim(mItem);
    if mText = '' then
    begin
      Continue;
    end;
    Result.FPatterns := Result.FPatterns + [mText];
    Result.FUnits := Result.FUnits + [Pattern(mText)];
    // Symbol: Name nach dem letzten Punkt ohne Platzhalter, davor ein nicht leeres Unit-Muster.
    mDot := LastDelimiter('.', mText);
    if mDot <= 1 then
    begin
      Continue;
    end;
    mName := Copy(mText, mDot + 1, MaxInt);
    mUnit := Copy(mText, 1, mDot - 1);
    if (mName <> '') and (Pos('*', mName) = 0) then
    begin
      Result.FSymbolNames := Result.FSymbolNames + [UpperCase(mName)];
      Result.FSymbolUnits := Result.FSymbolUnits + [Pattern(mUnit)];
    end;
  end;
end;

class function TCompletionExclusion.Split(const AText: string): TArray<string>;
var
  mItem: string;
begin
  Result := nil;
  for mItem in AText.Split([';']) do
  begin
    if Trim(mItem) <> '' then
    begin
      Result := Result + [Trim(mItem)];
    end;
  end;
end;

class function TCompletionExclusion.Matches(const APattern, AText: string): Boolean;
begin
  Result := PatternMatches(Pattern(Trim(APattern)), UpperCase(AText));
end;

function TCompletionExclusion.IsEmpty: Boolean;
begin
  Result := Length(FPatterns) = 0;
end;

function TCompletionExclusion.ExcludesUnit(const AUnitName: string): Boolean;
var
  mUpper: string;
  mIndex: Integer;
begin
  if (Length(FUnits) = 0) or (AUnitName = '') then
  begin
    Exit(False);
  end;
  mUpper := UpperCase(AUnitName);
  for mIndex := 0 to High(FUnits) do
  begin
    if PatternMatches(FUnits[mIndex], mUpper) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function TCompletionExclusion.ExcludesSymbol(const AUnitName, ASymbolName: string): Boolean;
var
  mUpper: string;
  mIndex: Integer;
begin
  Result := False;
  if (Length(FSymbolNames) = 0) or (ASymbolName = '') then
  begin
    Exit;
  end;
  mUpper := '';
  for mIndex := 0 to High(FSymbolNames) do
  begin
    // Erst der Name (ohne neue Zeichenkette), dann die Unit; ihr Großbuchstabentext nur einmal.
    if not SameText(FSymbolNames[mIndex], ASymbolName) then
    begin
      Continue;
    end;
    if mUpper = '' then
    begin
      mUpper := UpperCase(AUnitName);
    end;
    if PatternMatches(FSymbolUnits[mIndex], mUpper) then
    begin
      Exit(True);
    end;
  end;
end;

function TCompletionExclusion.Excludes(const AUnitName, ASymbolName: string): Boolean;
begin
  Result := ExcludesUnit(AUnitName) or ExcludesSymbol(AUnitName, ASymbolName);
end;

end.
