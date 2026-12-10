unit dpcc.Text.DebugDisplay;

// Eigene Wertdarstellung beim Debuggen (#854), Teil für Server und Plugin:
// - Vorlage: Text mit Platzhaltern {Ausdruck} bzw. {Ausdruck:Format}, etwa
//   '{Name}, {Ort} (Nr {Nr})' oder 'Summe {Betrag:0.00}'. {{ und }} stehen für
//   geschweifte Klammern. Ein Ausdruck ist ein Feld, eine Eigenschaft oder ein
//   einfacher Ausdruck relativ zum Wert ({Positionen.Count}, {Liste[0]});
//   Klammern hinter einem Namen gelten als Aufruf (NeedsCall).
// - Regeln im Quelltext, direkt über der Typdeklaration (Kommentar- und
//   Attributzeilen ohne Leerzeile dazwischen):
//     // dpcc-debug: '{Name}, {Ort}'          (auch ohne Anführungszeichen)
//     // dpcc-debug-children: Name, Ort, Saldo
//     [DpccDebugDisplay('{Name}, {Ort}')]
//     [DpccDebugChildren('Name, Ort, Saldo')]
//   Die Attribute stammen aus der mitgelieferten Unit dpcc.Debug.Attributes.
// Spalten und Zeilen sind 0-basiert.

interface

uses
  System.SysUtils;

type

  TDebugDisplayText = class
  public const
    cCommentKey = 'dpcc-debug:';
    cChildrenKey = 'dpcc-debug-children:';
    cAttributeName = 'DpccDebugDisplay';
    cChildrenAttributeName = 'DpccDebugChildren';
  public
    /// <summary>Pascal-Zeichenkette ab AStart (1-basiert, auf dem Anführungszeichen); AEnd hinter dem
    /// schließenden. False ohne gültige Zeichenkette.</summary>
    class function PascalString(const AText: string; AStart: Integer; out AValue: string;
      out AEnd: Integer): Boolean; static;
    /// <summary>Vorlage aus „// dpcc-debug: '…'“; AColumn ist die Spalte des ersten Zeichens der Vorlage.</summary>
    class function CommentTemplate(const ALine: string; out ATemplate: string; out AColumn: Integer): Boolean;
      static;
    /// <summary>Namen aus „// dpcc-debug-children: A, B“.</summary>
    class function CommentChildren(const ALine: string; out ANames: TArray<string>): Boolean; static;
    /// <summary>Vorlage aus [DpccDebugDisplay('…')] (auch mit Unit oder Endung Attribute).</summary>
    class function AttributeTemplate(const ALine: string; out ATemplate: string; out AColumn: Integer): Boolean;
      static;
    /// <summary>Namen aus [DpccDebugChildren('A, B')].</summary>
    class function AttributeChildren(const ALine: string; out ANames: TArray<string>): Boolean; static;
    /// <summary>Kommagetrennte Namen, getrimmt, ohne leere und doppelte.</summary>
    class function SplitNames(const AText: string): TArray<string>; static;
  end;

implementation

uses
  System.StrUtils,
  System.Character;

function IsNameChar(AChar: Char): Boolean;
begin
  Result := (AChar = '_') or AChar.IsLetterOrDigit;
end;

{ TDebugDisplayText }

class function TDebugDisplayText.PascalString(const AText: string; AStart: Integer; out AValue: string;
  out AEnd: Integer): Boolean;
var
  mIndex: Integer;
begin
  AValue := '';
  AEnd := AStart;
  if (AStart < 1) or (AStart > Length(AText)) or (AText[AStart] <> '''') then
  begin
    Exit(False);
  end;
  mIndex := AStart + 1;
  while mIndex <= Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      if (mIndex < Length(AText)) and (AText[mIndex + 1] = '''') then
      begin
        AValue := AValue + '''';
        Inc(mIndex, 2);
        Continue;
      end;
      AEnd := mIndex + 1;
      Exit(True);
    end;
    AValue := AValue + AText[mIndex];
    Inc(mIndex);
  end;
  Result := False;
end;

/// <summary>Text hinter „//“ und dem Schlüssel AKey (ohne Groß-/Kleinschreibung); AStart 1-basiert dahinter.
/// </summary>
function AfterCommentKey(const ALine, AKey: string; out AStart: Integer): Boolean;
var
  mIndex: Integer;
begin
  Result := False;
  AStart := 0;
  mIndex := Pos('//', ALine);
  if (mIndex = 0) or (Trim(Copy(ALine, 1, mIndex - 1)) <> '') then
  begin
    Exit;
  end;
  Inc(mIndex, 2);
  while (mIndex <= Length(ALine)) and (ALine[mIndex] = ' ') do
  begin
    Inc(mIndex);
  end;
  if not SameText(Copy(ALine, mIndex, Length(AKey)), AKey) then
  begin
    Exit;
  end;
  Inc(mIndex, Length(AKey));
  while (mIndex <= Length(ALine)) and (ALine[mIndex] = ' ') do
  begin
    Inc(mIndex);
  end;
  AStart := mIndex;
  Result := True;
end;

class function TDebugDisplayText.CommentTemplate(const ALine: string; out ATemplate: string;
  out AColumn: Integer): Boolean;
var
  mStart, mStop: Integer;
begin
  ATemplate := '';
  AColumn := -1;
  if not AfterCommentKey(ALine, cCommentKey, mStart) then
  begin
    Exit(False);
  end;
  if (mStart <= Length(ALine)) and (ALine[mStart] = '''') then
  begin
    Result := PascalString(ALine, mStart, ATemplate, mStop);
    AColumn := mStart;
  end
  else
  begin
    ATemplate := TrimRight(Copy(ALine, mStart, MaxInt));
    AColumn := mStart - 1;
    Result := ATemplate <> '';
  end;
end;

class function TDebugDisplayText.CommentChildren(const ALine: string; out ANames: TArray<string>): Boolean;
var
  mStart: Integer;
begin
  ANames := nil;
  if not AfterCommentKey(ALine, cChildrenKey, mStart) then
  begin
    Exit(False);
  end;
  ANames := SplitNames(Copy(ALine, mStart, MaxInt));
  Result := Length(ANames) > 0;
end;

/// <summary>Erste Zeichenkette im Attribut AName der Zeile; AColumn 0-basiert auf ihrem ersten Zeichen.</summary>
// Erste Stelle ab AStart, die kein Leerzeichen ist.
function SkipBlanks(const ALine: string; AStart: Integer): Integer;
begin
  Result := AStart;
  while (Result <= Length(ALine)) and (ALine[Result] = ' ') do
  begin
    Inc(Result);
  end;
end;

// Ganzes Wort ALine[AIndex..AStop - 1]: davor kein Namenszeichen (Punkt erlaubt), danach keins.
function IsWholeName(const ALine: string; AIndex, AStop: Integer): Boolean;
begin
  Result := ((AIndex = 1) or not IsNameChar(ALine[AIndex - 1])) and
    ((AStop > Length(ALine)) or not IsNameChar(ALine[AStop]));
end;

// Zeichenkette als erstes Argument hinter dem Namen, der bei AStart endet: Name ('…').
function ArgumentString(const ALine: string; AStart: Integer; out AValue: string; out AColumn: Integer): Boolean;
var
  mStart, mStop: Integer;
begin
  Result := False;
  mStart := SkipBlanks(ALine, AStart);
  if (mStart > Length(ALine)) or (ALine[mStart] <> '(') then
  begin
    Exit;
  end;
  mStart := SkipBlanks(ALine, mStart + 1);
  if TDebugDisplayText.PascalString(ALine, mStart, AValue, mStop) then
  begin
    AColumn := mStart;
    Result := True;
  end;
end;

function AttributeString(const ALine, AName: string; out AValue: string; out AColumn: Integer): Boolean;
var
  mIndex: Integer;
  mLower, mName: string;
begin
  AValue := '';
  AColumn := -1;
  if Pos('[', TrimLeft(ALine)) <> 1 then
  begin
    Exit(False);
  end;
  mLower := LowerCase(ALine);
  // Name, Name mit Endung Attribute oder mit Unit (dpcc.Debug.Attributes.DpccDebugDisplay).
  for mName in TArray<string>.Create(AName + 'Attribute', AName) do
  begin
    mIndex := Pos(LowerCase(mName), mLower);
    while mIndex > 0 do
    begin
      if IsWholeName(ALine, mIndex, mIndex + Length(mName)) and
        ArgumentString(ALine, mIndex + Length(mName), AValue, AColumn) then
      begin
        Exit(True);
      end;
      mIndex := PosEx(LowerCase(mName), mLower, mIndex + 1);
    end;
  end;
  Result := False;
end;

class function TDebugDisplayText.AttributeTemplate(const ALine: string; out ATemplate: string;
  out AColumn: Integer): Boolean;
begin
  Result := AttributeString(ALine, cAttributeName, ATemplate, AColumn);
end;

class function TDebugDisplayText.AttributeChildren(const ALine: string; out ANames: TArray<string>): Boolean;
var
  mText: string;
  mColumn: Integer;
begin
  ANames := nil;
  Result := AttributeString(ALine, cChildrenAttributeName, mText, mColumn);
  if Result then
  begin
    ANames := SplitNames(mText);
    Result := Length(ANames) > 0;
  end;
end;

class function TDebugDisplayText.SplitNames(const AText: string): TArray<string>;
var
  mPart, mName, mKnown: string;
  mSeen: Boolean;
begin
  Result := nil;
  for mPart in AText.Split([',']) do
  begin
    mName := Trim(mPart);
    if mName = '' then
    begin
      Continue;
    end;
    mSeen := False;
    for mKnown in Result do
    begin
      if SameText(mKnown, mName) then
      begin
        mSeen := True;
      end;
    end;
    if not mSeen then
    begin
      Result := Result + [mName];
    end;
  end;
end;

end.
