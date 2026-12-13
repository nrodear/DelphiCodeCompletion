unit dpcc.Common.Editing.CallArguments;

// Argumente eines Aufrufs vorbelegen (K2, Schritt 1), reine Textlogik ohne
// Index und Resolver:
// - Parse zerlegt einen Routinenkopf ("function TFoo<T>.Bar(const A, B: T;
//   var X; S: string = ''): Boolean; overload;") in Parameter mit Name, Typ,
//   Modifikator und Vorgabewert. Kommentare, Zeilenumbrüche und Attribute im
//   Kopf stören nicht. Ein Kopf, der sich nicht lesen lässt (offene Klammer,
//   Kommentar oder Zeichenkette, Gruppe ohne gültigen Namen), ergibt keine
//   Parameter.
// - Choose wählt je Parameter einen Text aus den Kandidaten der Aufrufstelle:
//   passender Typ nötig; exakt gleicher Typ vor "passt laut Rückruf", dann
//   lokal vor Parameter vor Feld vor sonstigem, darin gleicher Name als
//   Vorrang, sonst der frühere Kandidat. Gleicher Name heißt gleich bis auf
//   Groß/Klein, mit IgnoreNamePrefix auch ohne ein führendes A, F, L oder m
//   vor einem Großbuchstaben (AYear, FYear, LYear, mYear ↔ Year). Ein
//   Kandidat, der nur laut Rückruf passt (Integer für Word), und einer mit
//   NameOnly (vom Aufrufer gesetzt, etwa für geerbte Mitglieder aus einer
//   anderen Unit) gilt nur bei gleichem Namen; ohne ihn bleibt der Rückfall
//   stehen, im Formular also EncodeDate(Year, Month, Day) statt
//   EncodeDate(FClientWidth, FClientHeight, Left). Lokale Namen, Parameter,
//   Felder und Sonstiges ohne NameOnly mit exakt gleichem Typ gelten auch
//   ohne Namensbezug. Die Parameter werden von links nach
//   rechts besetzt, jeder Kandidat höchstens einmal; var und out nur mit
//   zuweisbaren Kandidaten exakt gleichen Typs (Delphi verlangt dort
//   identische Typen, der Rückruf wird für sie nicht gefragt); untypisierte
//   Parameter und array of const bekommen keinen.
// - Snippet baut aus den Texten "${1:a}, ${2:b}" im Platzhalterformat von
//   TDpccPlaceholderText (dpcc.Core.Completion.Placeholders). Dort gilt eine
//   Vorgabe wörtlich bis zur ersten "}": "$" und "\" bleiben darin stehen,
//   "}" und Zeilenumbrüche lassen sich nicht darstellen; solche Texte werden
//   zu einem leeren Platzhalter. "$0" hängt der Aufrufer an.
// Die Zerlegung folgt TClassBodies.ParameterNames, OverrideParamNames und
// den Parametergruppen der Signaturhilfe; diese bleiben vorerst unverändert.

interface

type
  {$SCOPEDENUMS ON}
  /// <summary>Übergabeart eines Parameters; ConstRef steht für constref und const [ref].</summary>
  TCallParameterModifier = (None, Const_, ConstRef, Var_, Out_);
  /// <summary>Herkunft eines Kandidaten in der Reihenfolge des Vorrangs (bewusst unabhängig vom Resolver).
  /// </summary>
  TArgumentScope = (Local, Parameter, Field, Other);
  /// <summary>Text eines Parameters ohne passenden Kandidaten.</summary>
  TArgumentFallback = (ParameterName, Empty);
  {$SCOPEDENUMS OFF}

  /// <summary>Ein Parameter aus dem Kopf einer Routine.</summary>
  TCallParameter = record
    Name: string;
    /// <summary>Typ wie im Kopf, Leerraum zu je einem Leerzeichen zusammengefasst; '' bei untypisiertem
    /// const, var oder out.</summary>
    TypeName: string;
    Modifier: TCallParameterModifier;
    /// <summary>Vorgabewert wie im Kopf; '' ohne.</summary>
    DefaultValue: string;
    function HasDefault: Boolean;
    function IsUntyped: Boolean;
    /// <summary>Offenes Array "array of const".</summary>
    function IsArrayOfConst: Boolean;
  end;

  TCallParameters = TArray<TCallParameter>;

  /// <summary>Möglicher Wert für ein Argument an der Aufrufstelle.</summary>
  TArgumentCandidate = record
    Name: string;
    TypeName: string;
    Scope: TArgumentScope;
    /// <summary>Darf als var- oder out-Argument stehen: Variable, kein const-Parameter, keine Konstante, keine
    /// Property.</summary>
    Assignable: Boolean;
    /// <summary>Nur bei gleichem Namen wie der Parameter wählen, auch bei exakt gleichem Typ (z. B. geerbtes
    /// Mitglied, das in einer anderen Unit deklariert ist).</summary>
    NameOnly: Boolean;
    class function Create(const AName, ATypeName: string; AScope: TArgumentScope;
      AAssignable: Boolean; ANameOnly: Boolean = False): TArgumentCandidate; static;
  end;

  /// <summary>Passt ein Wert vom Typ ACandidateType an einen Parameter vom Typ AParamType? Nur für Parameter ohne
  /// var und out gefragt.</summary>
  TArgumentTypeMatch = reference to function(const AParamType, ACandidateType: string): Boolean;

  TArgumentOptions = record
    Fallback: TArgumentFallback;
    /// <summary>Nur die Parameter bis zum letzten ohne Vorgabewert.</summary>
    OmitDefaults: Boolean;
    /// <summary>Beim Namensvergleich ein führendes A, F, L oder m (Groß/Klein egal) vor einem Großbuchstaben
    /// übergehen (AIndex ↔ Index, FIndex, LIndex, mIndex).</summary>
    IgnoreNamePrefix: Boolean;
    /// <summary>Parametername als Rückfall, Parameter mit Vorgabewert weglassen, A/F/L/m übergehen.</summary>
    class function Default: TArgumentOptions; static;
  end;

  TCallArguments = class
  public const
    cNoCandidate = -1;
  public
    /// <summary>Parameter des Kopfs AHeader in Reihenfolge, je Name einer. Ohne Klammer: True und keine
    /// Parameter. False, wenn sich der Kopf nicht lesen lässt; AParameters ist dann leer.</summary>
    class function TryParse(const AHeader: string; out AParameters: TCallParameters): Boolean; static;
    /// <summary>Wie TryParse; leer, wenn sich der Kopf nicht lesen lässt.</summary>
    class function Parse(const AHeader: string): TCallParameters; static;
    /// <summary>Gleicher Typname bis auf Groß/Klein und Leerraum; nie bei leerem AParamType.</summary>
    class function SameType(const AParamType, ACandidateType: string): Boolean; static;
    /// <summary>Index des gewählten Kandidaten je Parameter, cNoCandidate ohne. Mit AOptions.OmitDefaults nur
    /// bis zum letzten Parameter ohne Vorgabewert. AMatch darf nil sein: Dann passt nur der gleiche Typname. Bei
    /// var- und out-Parametern passt immer nur der gleiche Typname (SameType), AMatch wird für sie nicht gefragt.
    /// Ein Kandidat, der nur über AMatch passt oder NameOnly trägt, gilt nur bei gleichem Namen; AMatch wird ohne
    /// gleichen Namen nicht gefragt.</summary>
    class function ChooseCandidates(const AParameters: TCallParameters;
      const ACandidates: TArray<TArgumentCandidate>; const AOptions: TArgumentOptions;
      const AMatch: TArgumentTypeMatch = nil): TArray<Integer>; static;
    /// <summary>Text je Parameter wie bei ChooseCandidates: Name des Kandidaten, sonst laut AOptions.Fallback.
    /// </summary>
    class function Choose(const AParameters: TCallParameters; const ACandidates: TArray<TArgumentCandidate>;
      const AOptions: TArgumentOptions; const AMatch: TArgumentTypeMatch = nil): TArray<string>; static;
    /// <summary>Text je Parameter zu AChosen (Ergebnis von ChooseCandidates): Name des Kandidaten, sonst laut
    /// AOptions.Fallback.</summary>
    class function TextsOf(const AParameters: TCallParameters; const ACandidates: TArray<TArgumentCandidate>;
      const AChosen: TArray<Integer>; const AOptions: TArgumentOptions): TArray<string>; static;
    /// <summary>"${1:a}, ${2:b}" aus ATexts; '' ohne Texte. Leere Texte und solche mit "}" oder Zeilenumbruch
    /// werden zu "${n}".</summary>
    class function Snippet(const ATexts: TArray<string>): string; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Text.Chars;

const
  /// <summary>Wörter vor dem Namen einer Routine bzw. vor der Klammer eines Routinentyps.</summary>
  cHeaderKeywords: array[0..7] of string = ('class', 'procedure', 'function', 'constructor', 'destructor',
    'operator', 'reference', 'to');
  /// <summary>Reservierte Wörter darunter: Ohne "&amp;" sind sie kein Name ("procedure" allein).</summary>
  cReservedKeywords: array[0..5] of string = ('class', 'procedure', 'function', 'constructor', 'destructor', 'to');
  cModifierWords: array[0..3] of string = ('const', 'var', 'out', 'constref');
  cModifiers: array[0..3] of TCallParameterModifier = (TCallParameterModifier.Const_,
    TCallParameterModifier.Var_, TCallParameterModifier.Out_, TCallParameterModifier.ConstRef);
  cArrayOfConstKey = 'arrayofconst';

function IsBlank(AC: Char): Boolean;
begin
  Result := CharInSet(AC, [' ', #9, #10, #13]);
end;

/// <summary>Vergleichsschlüssel eines Typnamens: klein, ohne Leerraum.</summary>
function TypeKey(const ATypeName: string): string;
var
  mChar: Char;
begin
  Result := '';
  for mChar in LowerCase(ATypeName) do
  begin
    if not IsBlank(mChar) then
    begin
      Result := Result + mChar;
    end;
  end;
end;

{ TCallParameter }

function TCallParameter.HasDefault: Boolean;
begin
  Result := DefaultValue <> '';
end;

function TCallParameter.IsUntyped: Boolean;
begin
  Result := TypeName = '';
end;

function TCallParameter.IsArrayOfConst: Boolean;
begin
  Result := TypeKey(TypeName) = cArrayOfConstKey;
end;

{ TArgumentCandidate }

class function TArgumentCandidate.Create(const AName, ATypeName: string; AScope: TArgumentScope;
  AAssignable: Boolean; ANameOnly: Boolean): TArgumentCandidate;
begin
  Result.Name := AName;
  Result.TypeName := ATypeName;
  Result.Scope := AScope;
  Result.Assignable := AAssignable;
  Result.NameOnly := ANameOnly;
end;

{ TArgumentOptions }

class function TArgumentOptions.Default: TArgumentOptions;
begin
  Result.Fallback := TArgumentFallback.ParameterName;
  Result.OmitDefaults := True;
  Result.IgnoreNamePrefix := True;
end;

{ Zerlegen }

/// <summary>AHeader ohne Kommentare; Leerraum außerhalb von Zeichenketten wird zu je einem Leerzeichen.
/// False bei offenem Kommentar oder offener Zeichenkette.</summary>
function CodeText(const AHeader: string; out AText: string): Boolean;
var
  mIndex, mStop: Integer;
  mGap: Boolean;

  procedure Add(const APart: string);
  begin
    if mGap and (AText <> '') then
    begin
      AText := AText + ' ';
    end;
    mGap := False;
    AText := AText + APart;
  end;

begin
  AText := '';
  mGap := False;
  mIndex := 1;
  while mIndex <= Length(AHeader) do
  begin
    if AHeader[mIndex] = '''' then
    begin
      // Bis zum nächsten Hochkomma derselben Zeile; '' in der Zeichenkette ergibt zwei Stücke ohne Lücke.
      mStop := mIndex + 1;
      while (mStop <= Length(AHeader)) and not CharInSet(AHeader[mStop], ['''', #10, #13]) do
      begin
        Inc(mStop);
      end;
      if (mStop > Length(AHeader)) or (AHeader[mStop] <> '''') then
      begin
        Exit(False);
      end;
      Add(Copy(AHeader, mIndex, mStop - mIndex + 1));
      mIndex := mStop + 1;
    end
    else if AHeader[mIndex] = '{' then
    begin
      mStop := PosEx('}', AHeader, mIndex + 1);
      if mStop = 0 then
      begin
        Exit(False);
      end;
      mGap := True;
      mIndex := mStop + 1;
    end
    else if Copy(AHeader, mIndex, 2) = '(*' then
    begin
      mStop := PosEx('*)', AHeader, mIndex + 2);
      if mStop = 0 then
      begin
        Exit(False);
      end;
      mGap := True;
      mIndex := mStop + 2;
    end
    else if Copy(AHeader, mIndex, 2) = '//' then
    begin
      while (mIndex <= Length(AHeader)) and not CharInSet(AHeader[mIndex], [#10, #13]) do
      begin
        Inc(mIndex);
      end;
      mGap := True;
    end
    else if IsBlank(AHeader[mIndex]) then
    begin
      mGap := True;
      Inc(mIndex);
    end
    else
    begin
      Add(AHeader[mIndex]);
      Inc(mIndex);
    end;
  end;
  Result := True;
end;

procedure SkipSpaces(const AText: string; var AIndex: Integer);
begin
  while (AIndex <= Length(AText)) and (AText[AIndex] = ' ') do
  begin
    Inc(AIndex);
  end;
end;

/// <summary>Von der Klammer AOpen an AIndex bis hinter die passende AClose, verschachtelt, Zeichenketten
/// übergangen. False, wenn sie offen bleibt.</summary>
function SkipBalanced(const AText: string; var AIndex: Integer; AOpen, AClose: Char): Boolean;
var
  mDepth: Integer;
  mQuoted: Boolean;
begin
  mDepth := 0;
  mQuoted := False;
  while AIndex <= Length(AText) do
  begin
    if AText[AIndex] = '''' then
    begin
      mQuoted := not mQuoted;
    end
    else if not mQuoted and (AText[AIndex] = AOpen) then
    begin
      Inc(mDepth);
    end
    else if not mQuoted and (AText[AIndex] = AClose) then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        Inc(AIndex);
        Exit(True);
      end;
    end;
    Inc(AIndex);
  end;
  Result := False;
end;

/// <summary>Bezeichner ab AIndex, auch mit "&amp;" davor; AIndex danach hinter ihm. False (AIndex unverändert),
/// wenn dort keiner beginnt.</summary>
function ReadIdentifier(const AText: string; var AIndex: Integer): Boolean;
var
  mStart: Integer;
begin
  mStart := AIndex;
  if (AIndex <= Length(AText)) and (AText[AIndex] = '&') then
  begin
    Inc(AIndex);
  end;
  Result := (AIndex <= Length(AText)) and TTextChars.IsIdentStart(AText[AIndex]);
  if not Result then
  begin
    AIndex := mStart;
    Exit;
  end;
  while (AIndex <= Length(AText)) and TTextChars.IsIdentChar(AText[AIndex]) do
  begin
    Inc(AIndex);
  end;
end;

function IsIdentifier(const AText: string): Boolean;
var
  mIndex: Integer;
begin
  mIndex := 1;
  Result := ReadIdentifier(AText, mIndex) and (mIndex > Length(AText));
end;

/// <summary>Beginnt an AIndex ein Bezeichner, ein Attribut oder (mit AParenthesis) eine Klammer?</summary>
function StartsName(const AText: string; AIndex: Integer; AParenthesis: Boolean): Boolean;
begin
  Result := (AIndex <= Length(AText)) and ((AText[AIndex] = '&') or TTextChars.IsIdentStart(AText[AIndex]) or
    (AParenthesis and (AText[AIndex] = '(')) or (not AParenthesis and (AText[AIndex] = '[')));
end;

/// <summary>Schlüsselwörter vor dem Namen ab AIndex überspringen (class function, reference to procedure). Ein
/// Wort zählt nur, wenn danach noch ein Name oder die Klammer folgt: "function Reference: Integer".</summary>
procedure SkipKeywords(const AText: string; var AIndex: Integer);
var
  mEnd, mAfter: Integer;
  mKeyword: Boolean;
begin
  repeat
    mEnd := AIndex;
    mKeyword := ReadIdentifier(AText, mEnd) and
      (IndexText(Copy(AText, AIndex, mEnd - AIndex), cHeaderKeywords) >= 0);
    mAfter := mEnd;
    SkipSpaces(AText, mAfter);
    mKeyword := mKeyword and StartsName(AText, mAfter, True);
    if mKeyword then
    begin
      AIndex := mAfter;
    end;
  until not mKeyword;
end;

/// <summary>Name der Routine ab AIndex, auch qualifiziert und generisch (TFoo&lt;T&gt;.Bar&lt;K&gt;); AIndex danach
/// hinter ihm und dem Leerraum. False ohne Namen oder bei offener spitzer Klammer.</summary>
function SkipRoutineName(const AText: string; var AIndex: Integer): Boolean;
var
  mDot: Boolean;
begin
  repeat
    if not ReadIdentifier(AText, AIndex) then
    begin
      Exit(False);
    end;
    SkipSpaces(AText, AIndex);
    if (AIndex <= Length(AText)) and (AText[AIndex] = '<') then
    begin
      if not SkipBalanced(AText, AIndex, '<', '>') then
      begin
        Exit(False);
      end;
      SkipSpaces(AText, AIndex);
    end;
    mDot := (AIndex <= Length(AText)) and (AText[AIndex] = '.');
    if mDot then
    begin
      Inc(AIndex);
      SkipSpaces(AText, AIndex);
    end;
  until not mDot;
  Result := True;
end;

/// <summary>Stelle der Klammer, die die Parameter öffnet; 0, wenn der Kopf keine hat. False, wenn vor ihr kein
/// Name steht oder eine Klammer davor offen bleibt.</summary>
function ListStart(const AText: string; out AOpen: Integer): Boolean;
var
  mIndex, mEnd: Integer;
begin
  AOpen := 0;
  mIndex := 1;
  SkipSpaces(AText, mIndex);
  // Attribute vor dem Kopf: [Test], [TestCase('a', '1,2')].
  while (mIndex <= Length(AText)) and (AText[mIndex] = '[') do
  begin
    if not SkipBalanced(AText, mIndex, '[', ']') then
    begin
      Exit(False);
    end;
    SkipSpaces(AText, mIndex);
  end;
  SkipKeywords(AText, mIndex);
  mEnd := mIndex;
  if (mIndex > Length(AText)) or (ReadIdentifier(AText, mEnd) and
    (IndexText(Copy(AText, mIndex, mEnd - mIndex), cReservedKeywords) >= 0)) then
  begin
    Exit(False);
  end;
  // Routinentyp ("procedure(A: Integer) of object") hat keinen Namen.
  if (AText[mIndex] <> '(') and not SkipRoutineName(AText, mIndex) then
  begin
    Exit(False);
  end;
  if (mIndex <= Length(AText)) and (AText[mIndex] = '(') then
  begin
    AOpen := mIndex;
  end;
  Result := True;
end;

/// <summary>Teile von AText, getrennt an ";" außerhalb von Klammern und Zeichenketten.</summary>
function Groups(const AText: string): TArray<string>;
var
  mIndex, mStart, mDepth: Integer;
  mQuoted: Boolean;
begin
  Result := nil;
  mStart := 1;
  mDepth := 0;
  mQuoted := False;
  for mIndex := 1 to Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      mQuoted := not mQuoted;
    end
    else if not mQuoted and CharInSet(AText[mIndex], ['(', '[']) then
    begin
      Inc(mDepth);
    end
    else if not mQuoted and CharInSet(AText[mIndex], [')', ']']) then
    begin
      Dec(mDepth);
    end
    else if not mQuoted and (mDepth = 0) and (AText[mIndex] = ';') then
    begin
      Result := Result + [Copy(AText, mStart, mIndex - mStart)];
      mStart := mIndex + 1;
    end;
  end;
  Result := Result + [Copy(AText, mStart, MaxInt)];
end;

/// <summary>Erstes AChar außerhalb von Klammern und Zeichenketten; 0 ohne.</summary>
function TopLevelPos(const AText: string; AChar: Char): Integer;
var
  mIndex, mDepth: Integer;
  mQuoted: Boolean;
begin
  mDepth := 0;
  mQuoted := False;
  for mIndex := 1 to Length(AText) do
  begin
    if AText[mIndex] = '''' then
    begin
      mQuoted := not mQuoted;
    end
    else if not mQuoted and CharInSet(AText[mIndex], ['(', '[']) then
    begin
      Inc(mDepth);
    end
    else if not mQuoted and CharInSet(AText[mIndex], [')', ']']) then
    begin
      Dec(mDepth);
    end
    else if not mQuoted and (mDepth = 0) and (AText[mIndex] = AChar) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := 0;
end;

/// <summary>Modifikator am Anfang von AText (const, var, out, constref vor einem Namen oder Attribut); bei Erfolg
/// steht AText danach hinter ihm. "Out: Integer" ist ein Name, kein Modifikator.</summary>
function TakeModifier(var AText: string; var AModifier: TCallParameterModifier): Boolean;
var
  mEnd, mWord: Integer;
begin
  mEnd := 1;
  Result := ReadIdentifier(AText, mEnd);
  if not Result then
  begin
    Exit;
  end;
  mWord := IndexText(Copy(AText, 1, mEnd - 1), cModifierWords);
  Result := (mWord >= 0) and (mEnd <= Length(AText)) and (AText[mEnd] = ' ') and
    StartsName(AText, mEnd + 1, False);
  if Result then
  begin
    AModifier := cModifiers[mWord];
    AText := Trim(Copy(AText, mEnd, MaxInt));
  end;
end;

/// <summary>Attribute und Modifikator vor den Namen in beliebiger Folge ([ref] const A, const [ref] A,
/// [Weak] AOwner); ARef bei [ref]. False bei offener eckiger Klammer.</summary>
function TakePrefixes(var AText: string; var AModifier: TCallParameterModifier; var ARef: Boolean): Boolean;
var
  mIndex: Integer;
  mMore: Boolean;
begin
  repeat
    mMore := False;
    if StartsStr('[', AText) then
    begin
      mIndex := 1;
      if not SkipBalanced(AText, mIndex, '[', ']') then
      begin
        Exit(False);
      end;
      ARef := ARef or SameText(Trim(Copy(AText, 2, mIndex - 3)), 'ref');
      AText := Trim(Copy(AText, mIndex, MaxInt));
      mMore := True;
    end
    else if AModifier = TCallParameterModifier.None then
    begin
      mMore := TakeModifier(AText, AModifier);
    end;
  until not mMore;
  Result := True;
end;

/// <summary>Hängt die Parameter der Gruppe AGroup ("const A, B: Integer = 0") an AParameters an; eine leere
/// Gruppe ergibt keinen. False, wenn sie sich nicht lesen lässt.</summary>
function ParseGroup(const AGroup: string; var AParameters: TCallParameters): Boolean;
var
  mRest, mNames, mName: string;
  mParameter: TCallParameter;
  mColon, mEqual: Integer;
  mRef: Boolean;
begin
  mRest := Trim(AGroup);
  if mRest = '' then
  begin
    Exit(True);
  end;
  mParameter := Default(TCallParameter);
  mRef := False;
  if not TakePrefixes(mRest, mParameter.Modifier, mRef) then
  begin
    Exit(False);
  end;
  if mRef and (mParameter.Modifier in [TCallParameterModifier.None, TCallParameterModifier.Const_]) then
  begin
    mParameter.Modifier := TCallParameterModifier.ConstRef;
  end;
  mNames := mRest;
  mColon := TopLevelPos(mRest, ':');
  if mColon > 0 then
  begin
    mNames := Copy(mRest, 1, mColon - 1);
    mParameter.TypeName := Copy(mRest, mColon + 1, MaxInt);
    mEqual := TopLevelPos(mParameter.TypeName, '=');
    if mEqual > 0 then
    begin
      mParameter.DefaultValue := Trim(Copy(mParameter.TypeName, mEqual + 1, MaxInt));
      mParameter.TypeName := Copy(mParameter.TypeName, 1, mEqual - 1);
    end;
    mParameter.TypeName := Trim(mParameter.TypeName);
    // "A: " bzw. "A: Integer = " ist kein lesbarer Parameter.
    if (mParameter.TypeName = '') or ((mEqual > 0) and (mParameter.DefaultValue = '')) then
    begin
      Exit(False);
    end;
  end;
  for mName in mNames.Split([',']) do
  begin
    if not IsIdentifier(Trim(mName)) then
    begin
      Exit(False);
    end;
    mParameter.Name := Trim(mName);
    AParameters := AParameters + [mParameter];
  end;
  Result := True;
end;

{ Wählen }

/// <summary>Name ohne "&amp;", mit AIgnorePrefix auch ohne A, F, L bzw. m (Groß/Klein egal) vor einem
/// Großbuchstaben.</summary>
function NameStem(const AName: string; AIgnorePrefix: Boolean): string;
begin
  Result := AName;
  if StartsStr('&', Result) then
  begin
    Delete(Result, 1, 1);
  end;
  if AIgnorePrefix and (Length(Result) > 1) and CharInSet(Result[1], ['A', 'F', 'L', 'M', 'a', 'f', 'l', 'm']) and
    CharInSet(Result[2], ['A'..'Z']) then
  begin
    Delete(Result, 1, 1);
  end;
end;

function SameName(const AParameter, ACandidate: string; AIgnorePrefix: Boolean): Boolean;
begin
  Result := SameText(NameStem(AParameter, False), NameStem(ACandidate, False)) or
    (AIgnorePrefix and SameText(NameStem(AParameter, True), NameStem(ACandidate, True)));
end;

/// <summary>Rang von ACandidate für AParameter, kleiner ist besser (Typstufe, Herkunft, Name); -1, wenn er nicht
/// passt. var und out verlangen in Delphi identische Typen: dort nur Stufe 0 (SameType), ohne AMatch. Stufe 1
/// (nur laut AMatch) und Kandidaten mit NameOnly nur bei gleichem Namen; ohne ihn wird AMatch nicht gefragt.
/// </summary>
function RankOf(const AParameter: TCallParameter; const ACandidate: TArgumentCandidate;
  const AOptions: TArgumentOptions; const AMatch: TArgumentTypeMatch): Integer;
var
  mTier: Integer;
  mByReference, mSameName: Boolean;
begin
  Result := -1;
  mByReference := AParameter.Modifier in [TCallParameterModifier.Var_, TCallParameterModifier.Out_];
  if AParameter.IsUntyped or AParameter.IsArrayOfConst or (mByReference and not ACandidate.Assignable) then
  begin
    Exit;
  end;
  mSameName := SameName(AParameter.Name, ACandidate.Name, AOptions.IgnoreNamePrefix);
  // Ohne Namensbezug ergäben fremde Mitglieder und nur verträgliche Typen Werte wie
  // EncodeDate(FClientWidth, FClientHeight, Left).
  if ACandidate.NameOnly and not mSameName then
  begin
    Exit;
  end;
  if TCallArguments.SameType(AParameter.TypeName, ACandidate.TypeName) then
  begin
    mTier := 0;
  end
  else if not mByReference and mSameName and Assigned(AMatch) and
    AMatch(AParameter.TypeName, ACandidate.TypeName) then
  begin
    mTier := 1;
  end
  else
  begin
    Exit;
  end;
  Result := mTier * 8 + Ord(ACandidate.Scope) * 2;
  if not mSameName then
  begin
    Inc(Result);
  end;
end;

/// <summary>Zahl der zu besetzenden Parameter.</summary>
function ParameterCount(const AParameters: TCallParameters; const AOptions: TArgumentOptions): Integer;
var
  mIndex: Integer;
begin
  Result := Length(AParameters);
  if not AOptions.OmitDefaults then
  begin
    Exit;
  end;
  Result := 0;
  for mIndex := 0 to High(AParameters) do
  begin
    if not AParameters[mIndex].HasDefault then
    begin
      Result := mIndex + 1;
    end;
  end;
end;

/// <summary>Platzhalter ANumber mit Vorgabe AText. Die Vorgabe gilt wörtlich bis zur ersten "}" und endet an
/// einem Zeilenumbruch; "$" und "\" stehen darin ohne Maskierung.</summary>
function Placeholder(ANumber: Integer; const AText: string): string;
begin
  if (AText = '') or (Pos('}', AText) > 0) or (Pos(#10, AText) > 0) or (Pos(#13, AText) > 0) then
  begin
    Result := '${' + IntToStr(ANumber) + '}';
  end
  else
  begin
    Result := '${' + IntToStr(ANumber) + ':' + AText + '}';
  end;
end;

{ TCallArguments }

class function TCallArguments.TryParse(const AHeader: string; out AParameters: TCallParameters): Boolean;
var
  mText: string;
  mGroups: TArray<string>;
  mOpen, mClose, mIndex: Integer;
begin
  AParameters := nil;
  Result := CodeText(AHeader, mText) and ListStart(mText, mOpen);
  if not Result or (mOpen = 0) then
  begin
    Exit;
  end;
  mClose := mOpen;
  Result := SkipBalanced(mText, mClose, '(', ')');
  if Result then
  begin
    // mClose steht hinter der schließenden Klammer.
    mGroups := Groups(Copy(mText, mOpen + 1, mClose - mOpen - 2));
    mIndex := 0;
    while Result and (mIndex <= High(mGroups)) do
    begin
      Result := ParseGroup(mGroups[mIndex], AParameters);
      Inc(mIndex);
    end;
  end;
  if not Result then
  begin
    AParameters := nil;
  end;
end;

class function TCallArguments.Parse(const AHeader: string): TCallParameters;
begin
  TryParse(AHeader, Result);
end;

class function TCallArguments.SameType(const AParamType, ACandidateType: string): Boolean;
begin
  Result := (TypeKey(AParamType) <> '') and (TypeKey(AParamType) = TypeKey(ACandidateType));
end;

class function TCallArguments.ChooseCandidates(const AParameters: TCallParameters;
  const ACandidates: TArray<TArgumentCandidate>; const AOptions: TArgumentOptions;
  const AMatch: TArgumentTypeMatch): TArray<Integer>;
var
  mUsed: TArray<Boolean>;
  mParameter, mCandidate, mRank, mBest: Integer;
begin
  SetLength(Result, ParameterCount(AParameters, AOptions));
  SetLength(mUsed, Length(ACandidates));
  for mParameter := 0 to High(Result) do
  begin
    Result[mParameter] := cNoCandidate;
    mBest := MaxInt;
    for mCandidate := 0 to High(ACandidates) do
    begin
      if mUsed[mCandidate] then
      begin
        Continue;
      end;
      mRank := RankOf(AParameters[mParameter], ACandidates[mCandidate], AOptions, AMatch);
      // Bei gleichem Rang bleibt der frühere Kandidat.
      if (mRank >= 0) and (mRank < mBest) then
      begin
        mBest := mRank;
        Result[mParameter] := mCandidate;
      end;
    end;
    if Result[mParameter] <> cNoCandidate then
    begin
      mUsed[Result[mParameter]] := True;
    end;
  end;
end;

class function TCallArguments.Choose(const AParameters: TCallParameters;
  const ACandidates: TArray<TArgumentCandidate>; const AOptions: TArgumentOptions;
  const AMatch: TArgumentTypeMatch): TArray<string>;
begin
  Result := TextsOf(AParameters, ACandidates, ChooseCandidates(AParameters, ACandidates, AOptions, AMatch), AOptions);
end;

class function TCallArguments.TextsOf(const AParameters: TCallParameters;
  const ACandidates: TArray<TArgumentCandidate>; const AChosen: TArray<Integer>;
  const AOptions: TArgumentOptions): TArray<string>;
var
  mIndex: Integer;
begin
  SetLength(Result, Length(AChosen));
  for mIndex := 0 to High(AChosen) do
  begin
    if AChosen[mIndex] <> cNoCandidate then
    begin
      Result[mIndex] := ACandidates[AChosen[mIndex]].Name;
    end
    else if AOptions.Fallback = TArgumentFallback.ParameterName then
    begin
      Result[mIndex] := AParameters[mIndex].Name;
    end
    else
    begin
      Result[mIndex] := '';
    end;
  end;
end;

class function TCallArguments.Snippet(const ATexts: TArray<string>): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to High(ATexts) do
  begin
    if mIndex > 0 then
    begin
      Result := Result + ', ';
    end;
    Result := Result + Placeholder(mIndex + 1, ATexts[mIndex]);
  end;
end;

end.
