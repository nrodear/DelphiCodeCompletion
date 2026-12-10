unit dpcc.Core.Completion.Docs;

// Doku zum gewählten Eintrag neben der Liste (P1, Einstellung CompletionDocs, nur Betriebsart Plugin), Teil ohne
// VCL und ohne Open Tools API.
// Der frühere Detailbereich (#424) stand im Fenster der Liste, brachte Überladungen per Alt+Pfeil, Kacheln und eine
// eigene Aufbereitung über completionItem/resolve mit und wuchs in einer Sitzung nur; er fiel mit der schlichten
// Liste (S6, Rückbau S7a) weg. Dieser Bereich ist ein eigenes, schmales Fenster neben der Liste, begrenzt in Breite
// und Zeilen, und zeigt nur, was die Zeile nicht schon zeigt:
//   - Deklaration: die volle Deklaration, wenn die Zeile gekürzt ist oder die Deklaration mehr enthält als Name und
//     Signatur der Zeile (Direktiven, Vorgaben, read/write …);
//   - Hinweis bei deprecated, platform, experimental bzw. inaktivem Zweig, im Wortlaut des Tooltips;
//   - Zusammenfassung: summary der XMLDoc bzw. des Kommentars, aus derselben Antwort wie der dpcc-Tooltip
//     (textDocument/hover am Fundort der Deklaration); ohne strukturierte Doku der erste Absatz des Klartexts;
//   - Überladungen: Zahl und bis zu cMaxOverloads weitere Deklarationen.
// Ist nichts davon da, ist der Inhalt leer (IsEmpty) und der Bereich bleibt weg.
// TDpccDocRequests: Verzögerung nach dem Markieren (cDelayMs), damit schnelles Blättern nichts lädt; jede Anfrage
// hat eine Generation, überholte Antworten werden verworfen.
// TDpccDocPlacement: rechts neben der Liste, ohne Platz links, nie über den Rand des Arbeitsbereichs.
// TDpccDocWrap: Umbruch an Leerzeichen auf höchstens n Zeilen, die letzte mit „…“ gekürzt.

interface

uses
  System.SysUtils,
  System.Types,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Hover.Contract;

type
  /// <summary>Ergebnis der Anfrage im Hauptthread: Hover am Fundort und Deklarationen weiterer Überladungen.
  /// </summary>
  TDpccDescribeCallback = reference to procedure(const AHover: TDpccHoverData; const AOverloads: TArray<string>);

  /// <summary>Quelle, die zu einem Eintrag die Doku wie der Tooltip liefert (Serverquelle).</summary>
  IDpccCompletionDescriber = interface
    ['{3B8E1F56-0C2A-4D7B-9E41-6A5D2C8F0B13}']
    /// <summary>Fragt im Hintergrund textDocument/hover am Fundort von AItem und an bis zu AMaxOverloads Fundorten
    /// weiterer Überladungen; ACallback im Hauptthread, nur für die jüngste Anfrage. False, wenn der Eintrag keinen
    /// Fundort hat oder keine Sitzung läuft (ACallback kommt dann nicht).</summary>
    function Describe(const AItem: TDpccCompletionItem; AMaxOverloads: Integer;
      const ACallback: TDpccDescribeCallback): Boolean;
  end;

  /// <summary>Inhalt des Bereichs neben der Liste.</summary>
  TDpccCompletionDoc = record
  public const
    /// <summary>Höchstzahl weiterer Überladungen, deren Deklaration erscheint.</summary>
    cMaxOverloads = 3;
  public
    /// <summary>Volle Deklaration; '' wenn die Zeile sie schon ganz zeigt.</summary>
    Declaration: string;
    /// <summary>Hinweis bei deprecated, platform, experimental; '' ohne.</summary>
    Deprecation: string;
    /// <summary>Zusammenfassung als ein Absatz; '' ohne.</summary>
    Summary: string;
    /// <summary>Zahl der Überladungen samt dieser; 1 ohne.</summary>
    OverloadCount: Integer;
    /// <summary>Deklarationen weiterer Überladungen, höchstens cMaxOverloads.</summary>
    Overloads: TArray<string>;
    function IsEmpty: Boolean;
    /// <summary>Inhalt zu AItem aus der Hover-Antwort am Fundort; ARowCut: Die Zeile der Liste ist gekürzt.
    /// </summary>
    class function Build(const AItem: TDpccCompletionItem; const AHover: TDpccHoverData;
      const AOverloads: TArray<string>; ARowCut: Boolean): TDpccCompletionDoc; static;
    /// <summary>Zeigt ADeclaration mehr als die Zeile (Name und Signatur von AItem)?</summary>
    class function DeclarationAdds(const AItem: TDpccCompletionItem; const ADeclaration: string;
      ARowCut: Boolean): Boolean; static;
    /// <summary>Vergleichsschlüssel einer Deklaration: ohne Art (procedure, function …), ohne Klasse vor dem
    /// Namen, ohne ";" am Ende, ohne Leerraum, klein.</summary>
    class function KeyOf(const ADeclaration: string): string; static;
    /// <summary>summary der XMLDoc bzw. erster Absatz des Klartexts, Leerraum zusammengefasst.</summary>
    class function SummaryOf(const AHover: TDpccHoverData): string; static;
  end;

  /// <summary>Verzögerung und Abbruch der Anfragen (nur Hauptthread).</summary>
  TDpccDocRequests = class
  public const
    /// <summary>Verweilen auf einem Eintrag, bis seine Doku geladen wird.</summary>
    cDelayMs = 250;
  private
    FKey: string;
    FSince: UInt64;
    FPending: Boolean;
    FGeneration: Integer;
  public
    /// <summary>Schlüssel eines Eintrags: Name, Signatur und Fundort.</summary>
    class function KeyOf(const AItem: TDpccCompletionItem): string; static;
    /// <summary>Eintrag AKey ist gewählt (ANow in ms). True bei einem anderen Eintrag als zuletzt: Die Wartezeit
    /// beginnt neu, laufende Antworten gelten nicht mehr. Derselbe Eintrag ändert nichts.</summary>
    function Select(const AKey: string; ANow: UInt64): Boolean;
    /// <summary>Genau einmal True, sobald seit Select cDelayMs vergangen sind; AGeneration kennzeichnet die Anfrage.
    /// </summary>
    function Due(ANow: UInt64; out AGeneration: Integer): Boolean;
    /// <summary>Gehört eine Antwort der Generation AGeneration noch zum gewählten Eintrag?</summary>
    function Current(AGeneration: Integer): Boolean;
    /// <summary>Liste zu oder Bereich aus: alles vergessen, laufende Antworten verwerfen.</summary>
    procedure Clear;
    property Pending: Boolean read FPending;
    property Key: string read FKey;
  end;

  /// <summary>Lage des Bereichs neben der Liste.</summary>
  TDpccDocPlacement = record
    /// <summary>Rechteck der Breite AWidth (höchstens) und Höhe AHeight neben AList im Arbeitsbereich AWork: rechts,
    /// wenn dort AWidth Platz hat, sonst links, sonst auf der Seite mit mehr Platz, schmaler. Oben bündig mit der
    /// Liste, nach oben verschoben, wenn es unten nicht passt. False, wenn keine Seite AMinWidth Platz hat.
    /// </summary>
    class function Place(const AList, AWork: TRect; AWidth, AHeight, AMinWidth, AGap: Integer;
      out ARect: TRect): Boolean; static;
  end;

  TDpccTextMeasure = reference to function(const AText: string): Integer;

  /// <summary>Umbruch für den Bereich.</summary>
  TDpccDocWrap = record
  public const
    cEllipsis = '…';
  public
    /// <summary>AText an Leerzeichen auf Zeilen bis AWidth umbrochen (zu lange Wörter hart), höchstens AMaxLines;
    /// bleibt Text übrig, endet die letzte Zeile mit cEllipsis.</summary>
    class function Lines(const AText: string; AWidth, AMaxLines: Integer;
      const AMeasure: TDpccTextMeasure): TArray<string>; static;
    /// <summary>AText, gekürzt mit cEllipsis, bis er in AWidth passt.</summary>
    class function Fit(const AText: string; AWidth: Integer; const AMeasure: TDpccTextMeasure): string; static;
  end;

implementation

uses
  System.StrUtils,
  System.Math,
  dpcc.Core.Documentation.Contract;

/// <summary>Leerraum (auch Umbrüche) zu einem Leerzeichen, außen getrimmt.</summary>
function CollapseSpace(const AText: string): string;
var
  mBuilder: TStringBuilder;
  mChar: Char;
  mSpace: Boolean;
begin
  mBuilder := TStringBuilder.Create(Length(AText));
  try
    mSpace := False;
    for mChar in AText do
    begin
      if mChar <= ' ' then
      begin
        mSpace := mBuilder.Length > 0;
      end
      else
      begin
        if mSpace then
        begin
          mBuilder.Append(' ');
          mSpace := False;
        end;
        mBuilder.Append(mChar);
      end;
    end;
    Result := mBuilder.ToString;
  finally
    mBuilder.Free;
  end;
end;

{ TDpccCompletionDoc }

function TDpccCompletionDoc.IsEmpty: Boolean;
begin
  Result := (Declaration = '') and (Deprecation = '') and (Summary = '') and (OverloadCount <= 1);
end;

class function TDpccCompletionDoc.KeyOf(const ADeclaration: string): string;
const
  cHeads: array[0..13] of string = ('class', 'procedure', 'function', 'constructor', 'destructor', 'property',
    'operator', 'const', 'var', 'threadvar', 'type', 'resourcestring', 'field', 'method');
var
  mText, mWord: string;
  mIndex, mDepth, mDot: Integer;
  mFound: Boolean;
begin
  mText := Trim(ADeclaration);
  // Art am Anfang (auch "class function").
  repeat
    mFound := False;
    for mWord in cHeads do
    begin
      if StartsText(mWord + ' ', mText) then
      begin
        mText := TrimLeft(Copy(mText, Length(mWord) + 2, MaxInt));
        mFound := True;
        Break;
      end;
    end;
  until not mFound;
  // Klasse vor dem Namen ("TFoo.Bar", "TList<T>.Add"): bis zum letzten Punkt vor Klammer, Doppelpunkt usw.
  mDepth := 0;
  mDot := 0;
  for mIndex := 1 to Length(mText) do
  begin
    case mText[mIndex] of
      '<':
        Inc(mDepth);
      '>':
        Dec(mDepth);
      '.':
        if mDepth = 0 then
        begin
          mDot := mIndex;
        end;
      '(', ':', '[', ';', '=', ' ':
        if mDepth = 0 then
        begin
          Break;
        end;
    end;
  end;
  if mDot > 0 then
  begin
    mText := Copy(mText, mDot + 1, MaxInt);
  end;
  mText := Trim(mText);
  while EndsText(';', mText) do
  begin
    mText := TrimRight(Copy(mText, 1, Length(mText) - 1));
  end;
  Result := LowerCase(StringReplace(CollapseSpace(mText), ' ', '', [rfReplaceAll]));
end;

/// <summary>KeyOf ohne Doppelpunkte.</summary>
function BareKey(const AText: string): string;
begin
  Result := StringReplace(TDpccCompletionDoc.KeyOf(AText), ':', '', [rfReplaceAll]);
end;

class function TDpccCompletionDoc.DeclarationAdds(const AItem: TDpccCompletionItem; const ADeclaration: string;
  ARowCut: Boolean): Boolean;
var
  mKey: string;
begin
  mKey := KeyOf(ADeclaration);
  if mKey = '' then
  begin
    Exit(False);
  end;
  if ARowCut then
  begin
    Exit(True);
  end;
  // Die Zeile zeigt den Typ ohne Doppelpunkt („FName  string“): Doppelpunkte zählen beim Vergleich nicht.
  mKey := StringReplace(mKey, ':', '', [rfReplaceAll]);
  Result := not SameText(mKey, BareKey(AItem.Name + AItem.Signature)) and
    not SameText(mKey, BareKey(AItem.Signature)) and
    not SameText(mKey, BareKey(AItem.Name + AItem.Signature + AItem.ReturnType)) and
    not SameText(mKey, BareKey(AItem.Name));
end;

class function TDpccCompletionDoc.SummaryOf(const AHover: TDpccHoverData): string;
var
  mSection: TDpccDocSection;
  mText: string;
  mBreak: Integer;
begin
  for mSection in AHover.Doc.Sections do
  begin
    if mSection.Kind = TDpccDocSectionKind.Summary then
    begin
      Result := CollapseSpace(mSection.Text);
      if Result <> '' then
      begin
        Exit;
      end;
    end;
  end;
  Result := '';
  if not AHover.Doc.IsEmpty then
  begin
    Exit;
  end;
  // Ohne strukturierte Doku (fremder Server, Markdown): erster Absatz, ohne Trennlinien und Auszeichnung.
  mText := StringReplace(AHover.Documentation, #13#10, #10, [rfReplaceAll]);
  mText := Trim(StringReplace(mText, '---', '', [rfReplaceAll]));
  mBreak := Pos(#10#10, mText);
  if mBreak > 0 then
  begin
    mText := Copy(mText, 1, mBreak - 1);
  end;
  mText := StringReplace(mText, '**', '', [rfReplaceAll]);
  mText := StringReplace(mText, '`', '', [rfReplaceAll]);
  Result := CollapseSpace(mText);
end;

class function TDpccCompletionDoc.Build(const AItem: TDpccCompletionItem; const AHover: TDpccHoverData;
  const AOverloads: TArray<string>; ARowCut: Boolean): TDpccCompletionDoc;
var
  mDeclaration, mOverload, mKey: string;
  mSeen: TArray<string>;
begin
  Result := Default(TDpccCompletionDoc);
  Result.OverloadCount := Max(1, AItem.OverloadCount);
  if not AHover.Found then
  begin
    Result.OverloadCount := 1;
    Exit;
  end;
  mDeclaration := CollapseSpace(StringReplace(AHover.Declaration, '**', '', [rfReplaceAll]));
  if DeclarationAdds(AItem, mDeclaration, ARowCut) then
  begin
    Result.Declaration := mDeclaration;
  end;
  Result.Deprecation := CollapseSpace(AHover.Deprecation);
  Result.Summary := SummaryOf(AHover);
  // Weitere Überladungen: jede Deklaration einmal, nicht die gewählte.
  mSeen := [KeyOf(mDeclaration)];
  for mOverload in AOverloads do
  begin
    mKey := KeyOf(mOverload);
    if (mKey = '') or MatchText(mKey, mSeen) then
    begin
      Continue;
    end;
    mSeen := mSeen + [mKey];
    if Length(Result.Overloads) < cMaxOverloads then
    begin
      Result.Overloads := Result.Overloads + [CollapseSpace(mOverload)];
    end;
  end;
  Result.OverloadCount := Max(Result.OverloadCount, 1 + Length(Result.Overloads));
end;

{ TDpccDocRequests }

class function TDpccDocRequests.KeyOf(const AItem: TDpccCompletionItem): string;
begin
  Result := AItem.Name + #1 + AItem.Signature + #1 + AItem.ResolveData;
end;

function TDpccDocRequests.Select(const AKey: string; ANow: UInt64): Boolean;
begin
  Result := AKey <> FKey;
  if not Result then
  begin
    Exit;
  end;
  FKey := AKey;
  FSince := ANow;
  FPending := True;
  Inc(FGeneration);
end;

function TDpccDocRequests.Due(ANow: UInt64; out AGeneration: Integer): Boolean;
begin
  AGeneration := FGeneration;
  Result := FPending and (ANow >= FSince + cDelayMs);
  if Result then
  begin
    FPending := False;
  end;
end;

function TDpccDocRequests.Current(AGeneration: Integer): Boolean;
begin
  Result := (AGeneration = FGeneration) and not FPending and (FKey <> '');
end;

procedure TDpccDocRequests.Clear;
begin
  FKey := '';
  FPending := False;
  Inc(FGeneration);
end;

{ TDpccDocPlacement }

class function TDpccDocPlacement.Place(const AList, AWork: TRect; AWidth, AHeight, AMinWidth, AGap: Integer;
  out ARect: TRect): Boolean;
var
  mRight, mLeft, mWidth, mHeight, mTop, mX: Integer;
begin
  ARect := Rect(0, 0, 0, 0);
  mRight := AWork.Right - (AList.Right + AGap);
  mLeft := (AList.Left - AGap) - AWork.Left;
  if mRight >= AWidth then
  begin
    mWidth := AWidth;
    mX := AList.Right + AGap;
  end
  else if mLeft >= AWidth then
  begin
    mWidth := AWidth;
    mX := AList.Left - AGap - mWidth;
  end
  else if Max(mRight, mLeft) >= AMinWidth then
  begin
    mWidth := Max(mRight, mLeft);
    if mRight >= mLeft then
    begin
      mX := AList.Right + AGap;
    end
    else
    begin
      mX := AList.Left - AGap - mWidth;
    end;
  end
  else
  begin
    Exit(False);
  end;
  mHeight := Min(AHeight, AWork.Height);
  mTop := AList.Top;
  if mTop + mHeight > AWork.Bottom then
  begin
    mTop := AWork.Bottom - mHeight;
  end;
  if mTop < AWork.Top then
  begin
    mTop := AWork.Top;
  end;
  ARect := Rect(mX, mTop, mX + mWidth, mTop + mHeight);
  Result := True;
end;

{ TDpccDocWrap }

class function TDpccDocWrap.Fit(const AText: string; AWidth: Integer; const AMeasure: TDpccTextMeasure): string;
var
  mLength: Integer;
begin
  if AMeasure(AText) <= AWidth then
  begin
    Exit(AText);
  end;
  mLength := Length(AText);
  while mLength > 0 do
  begin
    Dec(mLength);
    Result := TrimRight(Copy(AText, 1, mLength)) + cEllipsis;
    if AMeasure(Result) <= AWidth then
    begin
      Exit;
    end;
  end;
  Result := cEllipsis;
end;

class function TDpccDocWrap.Lines(const AText: string; AWidth, AMaxLines: Integer;
  const AMeasure: TDpccTextMeasure): TArray<string>;
var
  mWords: TArray<string>;
  mLine, mWord, mTry, mRest: string;
  mIndex, mCut: Integer;
begin
  Result := nil;
  if (AMaxLines <= 0) or (Trim(AText) = '') then
  begin
    Exit;
  end;
  mWords := CollapseSpace(AText).Split([' ']);
  mLine := '';
  mIndex := 0;
  while mIndex <= High(mWords) do
  begin
    mWord := mWords[mIndex];
    if mLine = '' then
    begin
      mTry := mWord;
    end
    else
    begin
      mTry := mLine + ' ' + mWord;
    end;
    if AMeasure(mTry) <= AWidth then
    begin
      mLine := mTry;
      Inc(mIndex);
      Continue;
    end;
    if mLine = '' then
    begin
      // Wort länger als die Zeile: hart trennen.
      mCut := Length(mWord) - 1;
      while (mCut > 1) and (AMeasure(Copy(mWord, 1, mCut)) > AWidth) do
      begin
        Dec(mCut);
      end;
      mCut := Max(1, mCut);
      mLine := Copy(mWord, 1, mCut);
      mWords[mIndex] := Copy(mWord, mCut + 1, MaxInt);
    end;
    if Length(Result) = AMaxLines - 1 then
    begin
      // Letzte erlaubte Zeile: Rest anhängen und mit Auslassung kürzen.
      mRest := mLine;
      while mIndex <= High(mWords) do
      begin
        mRest := mRest + ' ' + mWords[mIndex];
        Inc(mIndex);
      end;
      // Der Rest passt nicht in die Zeile (sonst wäre das nächste Wort angehängt): Fit kürzt mit Auslassung.
      Result := Result + [Fit(mRest, AWidth, AMeasure)];
      Exit;
    end;
    Result := Result + [mLine];
    mLine := '';
  end;
  if mLine <> '' then
  begin
    Result := Result + [mLine];
  end;
end;

end.
