unit dpcc.Text.Jsonc;

// JSON mit Kommentaren (dpcc.json, settings.json), gemeinsam für Server und
// Plugin: Leerraum und Kommentare überspringen, Kommentare
// entfernen. Zeilenkommentare (//) enden an #10 oder #13, Blockkommentare
// (/* */) an "*/". Ein offener Blockkommentar läuft bis zum Textende; ob das
// ein Fehler ist, entscheidet der Aufrufer (Server: Meldung, Plugin: tolerant).

interface

type
  TJsoncScanner = class
  public
    /// <summary>Überspringt ab APos (1-basiert) Leerraum, // bis #10 oder #13 und /* … */. False bei einem
    /// offenen Blockkommentar; APos steht dann hinter dem Text.</summary>
    class function SkipSpace(const AText: string; var APos: Integer): Boolean; overload; static;
    /// <summary>Wie oben; AOpenComment ist bei False die Position des offenen "/*", sonst 0.</summary>
    class function SkipSpace(const AText: string; var APos: Integer; out AOpenComment: Integer): Boolean;
      overload; static;
    /// <summary>Überspringt einen String ab dem öffnenden Anführungszeichen bei APos; APos steht danach
    /// hinter dem schließenden (oder hinter dem Text).</summary>
    class procedure SkipString(const AText: string; var APos: Integer); static;
    /// <summary>Kommentare durch Leerzeichen ersetzen (Zeilenumbrüche bleiben, Positionen stimmen weiter),
    /// Strings beachten; ein Schlusskomma vor } oder ] wird zum Leerzeichen.</summary>
    class function StripComments(const AText: string): string; static;
  end;

implementation

function IsSpace(ACh: Char): Boolean;
begin
  Result := (ACh = ' ') or (ACh = #9) or (ACh = #10) or (ACh = #13);
end;

// Beginnt bei APos ein Kommentar "/" + AKind ("//" bzw. "/*")?
function StartsComment(const AText: string; APos: Integer; AKind: Char): Boolean;
begin
  Result := (AText[APos] = '/') and (APos < Length(AText)) and (AText[APos + 1] = AKind);
end;

// Erste Stelle ab APos, an der ein Zeilenkommentar endet (#10, #13 oder hinter dem Text).
function LineCommentEnd(const AText: string; APos: Integer): Integer;
begin
  Result := APos;
  while (Result <= Length(AText)) and (AText[Result] <> #10) and (AText[Result] <> #13) do
  begin
    Inc(Result);
  end;
end;

// Stelle hinter dem "*/" des Blockkommentars bei APos; 0, wenn er offen bleibt.
function BlockCommentEnd(const AText: string; APos: Integer): Integer;
begin
  Result := Pos('*/', AText, APos + 2);
  if Result > 0 then
  begin
    Inc(Result, 2);
  end;
end;

// Ersetzt AText[AFrom..ATo - 1] durch Leerzeichen; Zeilenumbrüche bleiben.
procedure Blank(var AText: string; AFrom, ATo: Integer);
var
  mIndex: Integer;
begin
  for mIndex := AFrom to ATo - 1 do
  begin
    if (AText[mIndex] <> #10) and (AText[mIndex] <> #13) then
    begin
      AText[mIndex] := ' ';
    end;
  end;
end;

{ TJsoncScanner }

class function TJsoncScanner.SkipSpace(const AText: string; var APos: Integer; out AOpenComment: Integer): Boolean;
var
  mClose: Integer;
begin
  AOpenComment := 0;
  while APos <= Length(AText) do
  begin
    if IsSpace(AText[APos]) then
    begin
      Inc(APos);
    end
    else if StartsComment(AText, APos, '/') then
    begin
      APos := LineCommentEnd(AText, APos);
    end
    else if StartsComment(AText, APos, '*') then
    begin
      mClose := BlockCommentEnd(AText, APos);
      if mClose = 0 then
      begin
        AOpenComment := APos;
        APos := Length(AText) + 1;
        Exit(False);
      end;
      APos := mClose;
    end
    else
    begin
      Break;
    end;
  end;
  Result := True;
end;

class function TJsoncScanner.SkipSpace(const AText: string; var APos: Integer): Boolean;
var
  mOpenComment: Integer;
begin
  Result := SkipSpace(AText, APos, mOpenComment);
end;

class procedure TJsoncScanner.SkipString(const AText: string; var APos: Integer);
begin
  Inc(APos);
  while (APos <= Length(AText)) and (AText[APos] <> '"') do
  begin
    if AText[APos] = '\' then
    begin
      Inc(APos);
    end;
    Inc(APos);
  end;
  Inc(APos);
end;

// Stelle hinter dem Kommentar bei APos; ein offener Blockkommentar reicht bis zum Textende.
function CommentEnd(const AText: string; APos: Integer): Integer;
begin
  if AText[APos + 1] = '/' then
  begin
    Exit(LineCommentEnd(AText, APos));
  end;
  Result := BlockCommentEnd(AText, APos);
  if Result = 0 then
  begin
    Result := Length(AText) + 1;
  end;
end;

// Schlusskomma bei APos: vor } oder ] (auch mit Kommentaren dazwischen)?
function IsTrailingComma(const AText: string; APos: Integer): Boolean;
var
  mNext: Integer;
begin
  mNext := APos + 1;
  TJsoncScanner.SkipSpace(AText, mNext);
  Result := (mNext <= Length(AText)) and ((AText[mNext] = '}') or (AText[mNext] = ']'));
end;

class function TJsoncScanner.StripComments(const AText: string): string;
var
  mPosition, mEnd: Integer;
begin
  Result := AText;
  mPosition := 1;
  while mPosition <= Length(AText) do
  begin
    if AText[mPosition] = '"' then
    begin
      SkipString(AText, mPosition);
    end
    else if StartsComment(AText, mPosition, '/') or StartsComment(AText, mPosition, '*') then
    begin
      // Genau diesen Kommentar blanken.
      mEnd := CommentEnd(AText, mPosition);
      Blank(Result, mPosition, mEnd);
      mPosition := mEnd;
    end
    else
    begin
      if (AText[mPosition] = ',') and IsTrailingComma(AText, mPosition) then
      begin
        Result[mPosition] := ' ';
      end;
      Inc(mPosition);
    end;
  end;
end;

end.
