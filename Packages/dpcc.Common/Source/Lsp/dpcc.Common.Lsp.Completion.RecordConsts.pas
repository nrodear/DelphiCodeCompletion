unit dpcc.Common.Lsp.Completion.RecordConsts;

// Felder in Record-Konstanten: In einer typisierten Konstanten oder initialisierten Variablen eines Record-Typs
// ("const Origin: TPoint = (X: 1; Y: 2)") kommen direkt hinter "(" und hinter ";" in der Klammer nur die Felder des
// Record-Typs, die in dieser Klammer noch nicht belegt sind, in der Reihenfolge der Deklaration. Übernehmen setzt
// "Feld: " ein; steht hinter dem Wort schon ein ":", nur den Namen. Sind alle Felder belegt, ist die Liste leer.
// Verschachtelt gilt der Typ der innersten Klammer: der Wert eines Record-Felds ("(Pos: (X: 1; |") und das Element
// eines Arrays ("array[0..1] of TPoint = ((X: 1; Y: 2), (|"), auch über einen Alias oder ein Feld mit Array-Typ.
// Felder eines varianten Teils sind dabei; ist eines belegt, fehlen die der anderen Zweige.
// Hinter "Feld: " gilt der Typ des Felds als erwarteter Typ (ValueType): Die Liste stellt wie nach ":=" die
// passenden Einträge voran, die Werte einer Aufzählung und False/True zuerst.
//
// Die Stelle wird an den Token vor dem Cursor erkannt, nicht am Baum: Der Text ist beim Tippen unfertig (keine
// schließende Klammer, kein ";"). Rückwärts gelesen wird bis zum Kopf der Deklaration ("Name: Typ =" hinter const,
// var oder threadvar); ein Schlüsselwort, das in einem Initialisierer nicht vorkommt, beendet die Suche ohne
// Treffer. Jede andere Klammer bleibt, wie sie ist: Ausdruck, Aufruf, Parameterliste, Aufzählung, varianter Teil
// einer Record-Deklaration, Mengen und Arrays einfacher Typen.
//
// Nicht dabei und wie bisher beantwortet: Typen mit Typparametern, Objekttypen (object) und ihre geerbten Felder,
// Felder mit einem namenlosen Record-Typ ("Pos: record … end"), ein namenloser Record-Typ in der Deklaration selbst
// und dynamische Arrays ("array of TPoint = [(…)]").

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Stelle in der Klammer einer Record-Konstanten.</summary>
  TRecordConstPlace = (
    /// <summary>Wo ein Feldname steht: hinter "(" oder ";".</summary>
    Field,
    /// <summary>Wo der Wert eines Felds beginnt: hinter "Feld:".</summary>
    Value);
  TRecordConstPlaces = set of TRecordConstPlace;

  /// <summary>Record-Konstante am Cursor, wie sie sich aus den Token ergibt; ob der Typ ein Record ist, sagt erst
  /// die Auflösung.</summary>
  TRecordConstSite = record
    Place: TRecordConstPlace;
    /// <summary>Typ der Deklaration wie geschrieben, auch mit Unit ("uGeometry.TPoint"), ohne "array[…] of".
    /// </summary>
    TypeName: string;
    /// <summary>Offset (ab 0) des Typnamens; dort wird er aufgelöst.</summary>
    TypeOffset: Integer;
    /// <summary>Dimensionen von "array[…] of" vor dem Typnamen; 0 ohne.</summary>
    Dimensions: Integer;
    /// <summary>Weg von der äußersten Klammer zur Klammer am Cursor: je Klammer dazwischen der Name des Felds, dessen
    /// Wert sie ist, oder '' für das Element eines Arrays.</summary>
    Path: TArray<string>;
    /// <summary>Feldstelle: die in der Klammer am Cursor schon belegten Felder, ohne das Wort am Cursor.</summary>
    Present: TArray<string>;
    /// <summary>Wertstelle: das Feld vor dem ":".</summary>
    ValueField: string;
    /// <summary>Anfang des Worts am Cursor; die Cursorstelle, wenn dort kein Wort steht.</summary>
    WordStart: TTextPosition;
    /// <summary>Das Wort bis zum Cursor, ohne "&amp;"; '' ohne Wort.</summary>
    Prefix: string;
    /// <summary>Feldstelle: Hinter dem Wort steht schon ein ":"; dann kommt nur der Name.</summary>
    ColonFollows: Boolean;
  end;

  TCompletionRecordConsts = class
  public
    /// <summary>Steht APosition in der Klammer einer typisierten Konstanten oder initialisierten Variablen an einer
    /// der Stellen APlaces? Nur aus den Token; die Deklaration muss hinter const, var oder threadvar stehen und ihr
    /// Typ ein Name sein, auch mit "array[…] of" davor.</summary>
    class function SiteAt(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition;
      APlaces: TRecordConstPlaces; out ASite: TRecordConstSite): Boolean; static;
    /// <summary>Ist das ":" an AColon das hinter einem Feldnamen in einer solchen Klammer ("= (X: |")? Dort beginnt
    /// ein Wert, kein Typ.</summary>
    class function IsValueColon(const ATokens: TArray<TPascalToken>; AColon: Integer): Boolean; static;
    /// <summary>Beginnt an APosition der Wert eines Felds ("= (X: |", "= (X: An|")?</summary>
    class function IsValuePlace(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Boolean;
      static;
    /// <summary>Typ des Felds, dessen Wert an APosition beginnt, wie in der Deklaration des Records geschrieben
    /// ("TColor", "Boolean"). False, wenn die Stelle keine Wertstelle ist, der Typ der Klammer kein Record ist oder
    /// das Feld keinen benannten Typ hat.</summary>
    class function ValueType(AResolver: TNameResolver; ATree: TSyntaxTree; const AFileName: string;
      const APosition: TTextPosition; out AType: string): Boolean; static;
    /// <summary>Die noch nicht belegten Felder des Record-Typs der Klammer am Cursor in Deklarationsfolge (Ordinal ab
    /// 1), gefiltert mit dem Wort am Cursor; InsertText ist "Feld: ", vor einem ":" bleibt es beim Namen. False, wenn
    /// die Stelle keine Feldstelle einer Record-Konstanten ist; True auch mit leerer Liste (alle Felder belegt).
    /// </summary>
    class function Items(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Common.Index.Contract,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Context;

const
  /// <summary>Wörter, die im Initialisierer einer Konstanten nicht vorkommen: Hier endet jede Suche in der Klammer
  /// ohne Treffer.</summary>
  cInitializerStops: array[0..43] of string = ('begin', 'end', 'type', 'const', 'var', 'threadvar',
    'resourcestring', 'procedure', 'function', 'constructor', 'destructor', 'class', 'record', 'object',
    'interface', 'implementation', 'uses', 'unit', 'program', 'library', 'initialization', 'finalization', 'label',
    'exports', 'asm', 'if', 'then', 'else', 'case', 'of', 'for', 'to', 'downto', 'do', 'while', 'repeat', 'until',
    'try', 'except', 'finally', 'raise', 'with', 'inherited', 'property');
  /// <summary>Abschnitte, in denen eine initialisierte Deklaration steht.</summary>
  cValueSections: array[0..2] of string = ('const', 'var', 'threadvar');
  /// <summary>Köpfe von Routinen; als Typ einer Deklaration davor ("P: procedure(…);") zählen sie nicht.</summary>
  cRoutineWords: array[0..3] of string = ('procedure', 'function', 'constructor', 'destructor');
  /// <summary>Wörter, die zwischen dem Abschnittswort und einer Deklaration des Abschnitts nicht vorkommen.</summary>
  cSectionStops: array[0..29] of string = ('begin', 'type', 'implementation', 'interface', 'uses', 'unit', 'program',
    'library', 'initialization', 'finalization', 'label', 'resourcestring', 'exports', 'asm', 'property', 'if',
    'then', 'else', 'case', 'for', 'while', 'repeat', 'until', 'try', 'except', 'finally', 'raise', 'with', 'do',
    'inherited');
  /// <summary>Wörter, vor denen keine Parameterliste mehr offen sein kann.</summary>
  cListBounds: array[0..19] of string = ('procedure', 'function', 'constructor', 'destructor', 'begin', 'end',
    'implementation', 'interface', 'type', 'class', 'record', 'object', 'uses', 'unit', 'program', 'library', 'label',
    'resourcestring', 'initialization', 'finalization');
  /// <summary>So tief wird eine Klammer höchstens verfolgt.</summary>
  cMaxDepth = 16;
  /// <summary>So oft folgt die Auflösung einem Alias.</summary>
  cMaxAliasSteps = 8;

type
  /// <summary>Typ an einer Stelle des Initialisierers: Dimensions offene Array-Ebenen vor dem Typ.</summary>
  TConstShape = record
    Dimensions: Integer;
    Type_: TResolvedSymbol;
  end;

  /// <summary>Auflösung der Typen einer Record-Konstanten in der Datei FileName mit dem Baum Tree.</summary>
  TConstLookup = record
    Resolver: TNameResolver;
    Tree: TSyntaxTree;
    FileName: string;
    /// <summary>Unit, in der ASymbol deklariert ist; für die Datei der Anfrage aus deren Baum.</summary>
    function OwnerUnit(const ASymbol: TResolvedSymbol; out AUnit: TUnitIndex): Boolean;
    /// <summary>Löst den Typtext AText ("TPoint", "array[0..1] of TPoint") von AOwner aus auf; die Dimensionen
    /// kommen zu AShape dazu.</summary>
    function Named(const AOwner: TUnitIndex; const AText: string; var AShape: TConstShape): Boolean;
    /// <summary>Folgt Aliasen bis zum deklarierten Typ; ein Alias auf ein Array zählt seine Dimensionen dazu.
    /// </summary>
    function Unfold(var AShape: TConstShape): Boolean;
    /// <summary>Feld AName des Records ARecord und die Unit des Records.</summary>
    function FieldOf(const ARecord: TResolvedSymbol; const AName: string; out AField: TIndexSymbol;
      out AOwner: TUnitIndex): Boolean;
    /// <summary>Ein Schritt in die nächste Klammer: '' zum Element des Arrays, sonst zum Typ des Felds AStep.
    /// </summary>
    function Step(const AStep: string; var AShape: TConstShape): Boolean;
    /// <summary>Record-Typ der Klammer am Cursor von ASite.</summary>
    function RecordAt(const ASite: TRecordConstSite; out ARecord: TResolvedSymbol): Boolean;
  end;

function IsWordToken(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword];
end;

/// <summary>Ist AToken das Wort AText, ob als Schlüsselwort oder als Bezeichner gelesen?</summary>
function IsWord(const AToken: TPascalToken; const AText: string): Boolean;
begin
  Result := IsWordToken(AToken) and SameText(AToken.Text, AText);
end;

/// <summary>Letztes Token, das vor APosition beginnt (binäre Suche, die Token sind nach Position sortiert); -1
/// ohne.</summary>
function LastTokenBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mLow, mHigh, mMiddle: Integer;
begin
  Result := -1;
  mLow := 0;
  mHigh := High(ATokens);
  while mLow <= mHigh do
  begin
    mMiddle := (mLow + mHigh) div 2;
    if ComparePositions(ATokens[mMiddle].StartPos, APosition) < 0 then
    begin
      Result := mMiddle;
      mLow := mMiddle + 1;
    end
    else
    begin
      mHigh := mMiddle - 1;
    end;
  end;
end;

/// <summary>"(" oder ";" an AIndex: davor steht in einer Record-Konstanten ein Feldname.</summary>
function IsFieldSeparator(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(ATokens)) and (ATokens[AIndex].IsSymbol('(') or
    ATokens[AIndex].IsSymbol(';'));
end;

/// <summary>Der Bezeichner an AIndex ist ein belegtes Feld: hinter "(" oder ";" und vor ":".</summary>
function IsFieldName(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mNext: Integer;
begin
  mNext := NextCode(ATokens, AIndex + 1);
  Result := (mNext <= High(ATokens)) and ATokens[mNext].IsSymbol(':') and
    IsFieldSeparator(ATokens, PreviousCode(ATokens, AIndex));
end;

/// <summary>Die offene "(" an AIndex gehört zu einem Initialisierer ("= (", "Feld: (", "((", ", ("), nicht zu
/// einer Parameterliste, einem Aufruf oder einem Index.</summary>
function IsInitializerParen(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mBefore: Integer;
begin
  mBefore := PreviousCode(ATokens, AIndex);
  Result := ATokens[AIndex].IsSymbol('(') and (mBefore >= 0) and (ATokens[mBefore].IsSymbol('=') or
    ATokens[mBefore].IsSymbol(':') or ATokens[mBefore].IsSymbol('(') or ATokens[mBefore].IsSymbol(','));
end;

/// <summary>Die "(", in der das Token AFrom steht (AFrom selbst, wenn es diese Klammer ist); -1 ohne, in einer
/// eckigen Klammer und wenn davor etwas steht, das es in einem Initialisierer nicht gibt. Mit ACollect kommen die
/// Felder, die in dieser Klammer vor AFrom belegt sind, zu APresent.</summary>
function EnclosingParen(const ATokens: TArray<TPascalToken>; AFrom: Integer; ACollect: Boolean;
  var APresent: TArray<string>): Integer;
var
  mDepth: Integer;
begin
  mDepth := 0;
  Result := AFrom;
  while Result >= 0 do
  begin
    case ATokens[Result].Kind of
      TPascalTokenKind.Symbol:
        if ATokens[Result].IsSymbol(')') or ATokens[Result].IsSymbol(']') then
        begin
          Inc(mDepth);
        end
        else if ATokens[Result].IsSymbol('(') or ATokens[Result].IsSymbol('[') then
        begin
          if mDepth = 0 then
          begin
            if not ATokens[Result].IsSymbol('(') then
            begin
              Result := -1;
            end;
            Exit;
          end;
          Dec(mDepth);
        end
        else if ATokens[Result].IsSymbol(':=') then
        begin
          Exit(-1);
        end;
      TPascalTokenKind.Keyword:
        if IsKeywordIn(ATokens[Result], cInitializerStops) then
        begin
          Exit(-1);
        end;
      TPascalTokenKind.Identifier:
        if ACollect and (mDepth = 0) and IsFieldName(ATokens, Result) then
        begin
          APresent := APresent + [CleanName(ATokens[Result].Text)];
        end;
    end;
    Dec(Result);
  end;
end;

/// <summary>Felder, die in der Klammer hinter dem Cursor (ab AFrom) belegt sind, zu APresent; nur wenn die Klammer
/// dahinter auch schließt, sonst ist der Text dahinter schon die nächste Deklaration.</summary>
procedure AddFollowing(const ATokens: TArray<TPascalToken>; AFrom: Integer; var APresent: TArray<string>);
var
  mIndex, mDepth: Integer;
  mFound: TArray<string>;
begin
  mDepth := 0;
  mFound := nil;
  for mIndex := AFrom to High(ATokens) do
  begin
    case ATokens[mIndex].Kind of
      TPascalTokenKind.Symbol:
        if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
        begin
          Inc(mDepth);
        end
        else if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
        begin
          if mDepth = 0 then
          begin
            if ATokens[mIndex].IsSymbol(')') then
            begin
              APresent := APresent + mFound;
            end;
            Exit;
          end;
          Dec(mDepth);
        end
        else if ATokens[mIndex].IsSymbol(':=') then
        begin
          Exit;
        end;
      TPascalTokenKind.Keyword:
        if IsKeywordIn(ATokens[mIndex], cInitializerStops) then
        begin
          Exit;
        end;
      TPascalTokenKind.Identifier:
        if (mDepth = 0) and IsFieldName(ATokens, mIndex) then
        begin
          mFound := mFound + [CleanName(ATokens[mIndex].Text)];
        end;
    end;
  end;
end;

/// <summary>"[" zur "]" an AClose und die Zahl der Kommas dazwischen (Dimensionen - 1); -1 ohne.</summary>
function BracketBefore(const ATokens: TArray<TPascalToken>; AClose: Integer; out ACommas: Integer): Integer;
var
  mDepth: Integer;
begin
  ACommas := 0;
  mDepth := 1;
  Result := AClose - 1;
  while Result >= 0 do
  begin
    if ATokens[Result].IsSymbol(')') or ATokens[Result].IsSymbol(']') then
    begin
      Inc(mDepth);
    end
    else if ATokens[Result].IsSymbol('(') or ATokens[Result].IsSymbol('[') then
    begin
      Dec(mDepth);
      if mDepth = 0 then
      begin
        if not ATokens[Result].IsSymbol('[') then
        begin
          Result := -1;
        end;
        Exit;
      end;
    end
    else if (mDepth = 1) and ATokens[Result].IsSymbol(',') then
    begin
      Inc(ACommas);
    end
    else if IsKeywordIn(ATokens[Result], cInitializerStops) then
    begin
      Exit(-1);
    end;
    Dec(Result);
  end;
end;

/// <summary>Steht die Deklaration mit dem Namen an AName in einem const-, var- oder threadvar-Abschnitt und nicht
/// in einer Parameterliste? Davor dürfen Deklarationen desselben Abschnitts stehen, auch eine unfertige mit offener
/// Klammer.</summary>
function InValueSection(const ATokens: TArray<TPascalToken>; AName: Integer): Boolean;
var
  mIndex, mDepth, mBefore: Integer;
  mFound: Boolean;
begin
  // Das Abschnittswort vor der Deklaration.
  mFound := False;
  mDepth := 0;
  mIndex := AName - 1;
  while (mIndex >= 0) and not mFound do
  begin
    case ATokens[mIndex].Kind of
      TPascalTokenKind.Symbol:
        if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
        begin
          Inc(mDepth);
        end
        else if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
        begin
          if mDepth > 0 then
          begin
            Dec(mDepth);
          end
          else if not IsInitializerParen(ATokens, mIndex) then
          begin
            Exit(False);
          end;
        end
        else if ATokens[mIndex].IsSymbol(':=') then
        begin
          Exit(False);
        end;
      TPascalTokenKind.Keyword:
        if mDepth = 0 then
        begin
          if IsKeywordIn(ATokens[mIndex], cValueSections) then
          begin
            mFound := True;
            Break;
          end;
          if IsKeywordIn(ATokens[mIndex], cRoutineWords) then
          begin
            // Als Typ der Deklaration davor ("P: procedure(…);", "reference to function …") geht es weiter.
            mBefore := PreviousCode(ATokens, mIndex);
            if (mBefore < 0) or not (ATokens[mBefore].IsSymbol(':') or IsWord(ATokens[mBefore], 'to')) then
            begin
              Exit(False);
            end;
          end
          else if IsKeywordIn(ATokens[mIndex], cSectionStops) then
          begin
            Exit(False);
          end;
        end;
    end;
    Dec(mIndex);
  end;
  if not mFound then
  begin
    Exit(False);
  end;
  // const und var leiten auch einen Parameter ein: Dann ist davor eine Parameterliste offen.
  mBefore := PreviousCode(ATokens, mIndex);
  if (mBefore < 0) or not ATokens[mBefore].IsSymbol(';') then
  begin
    Exit((mBefore < 0) or not ATokens[mBefore].IsSymbol('('));
  end;
  mDepth := 0;
  for mIndex := mBefore downto 0 do
  begin
    case ATokens[mIndex].Kind of
      TPascalTokenKind.Symbol:
        if ATokens[mIndex].IsSymbol(')') or ATokens[mIndex].IsSymbol(']') then
        begin
          Inc(mDepth);
        end
        else if ATokens[mIndex].IsSymbol('(') or ATokens[mIndex].IsSymbol('[') then
        begin
          if mDepth > 0 then
          begin
            Dec(mDepth);
          end
          else if not IsInitializerParen(ATokens, mIndex) then
          begin
            Exit(False);
          end;
        end;
      TPascalTokenKind.Keyword:
        if (mDepth = 0) and IsKeywordIn(ATokens[mIndex], cListBounds) then
        begin
          Exit(True);
        end;
    end;
  end;
  Result := True;
end;

/// <summary>Kopf der Deklaration vor dem "=" an AEquals: "Name: [packed] [array[…] of] Typ" in einem Abschnitt
/// für Konstanten oder Variablen. Füllt TypeName, TypeOffset und Dimensions.</summary>
function DeclarationBefore(const ATokens: TArray<TPascalToken>; AEquals: Integer;
  var ASite: TRecordConstSite): Boolean;
var
  mIndex, mBefore, mOpen, mCommas: Integer;
begin
  mIndex := PreviousCode(ATokens, AEquals);
  if (mIndex < 0) or (ATokens[mIndex].Kind <> TPascalTokenKind.Identifier) then
  begin
    Exit(False);
  end;
  ASite.TypeName := CleanName(ATokens[mIndex].Text);
  mBefore := PreviousCode(ATokens, mIndex);
  while (mBefore >= 0) and ATokens[mBefore].IsSymbol('.') do
  begin
    mIndex := PreviousCode(ATokens, mBefore);
    if (mIndex < 0) or (ATokens[mIndex].Kind <> TPascalTokenKind.Identifier) then
    begin
      Exit(False);
    end;
    ASite.TypeName := CleanName(ATokens[mIndex].Text) + '.' + ASite.TypeName;
    mBefore := PreviousCode(ATokens, mIndex);
  end;
  ASite.TypeOffset := ATokens[mIndex].Offset;
  // "array[…] of" vor dem Namen, auch mehrfach und mit packed; "array of" (dynamisch) ist nicht dieser Fall.
  while (mBefore >= 0) and IsWord(ATokens[mBefore], 'of') do
  begin
    mBefore := PreviousCode(ATokens, mBefore);
    if (mBefore < 0) or not ATokens[mBefore].IsSymbol(']') then
    begin
      Exit(False);
    end;
    mOpen := BracketBefore(ATokens, mBefore, mCommas);
    if mOpen < 0 then
    begin
      Exit(False);
    end;
    mBefore := PreviousCode(ATokens, mOpen);
    if (mBefore < 0) or not IsWord(ATokens[mBefore], 'array') then
    begin
      Exit(False);
    end;
    Inc(ASite.Dimensions, mCommas + 1);
    mBefore := PreviousCode(ATokens, mBefore);
    if (mBefore >= 0) and IsWord(ATokens[mBefore], 'packed') then
    begin
      mBefore := PreviousCode(ATokens, mBefore);
    end;
  end;
  if (mBefore < 0) or not ATokens[mBefore].IsSymbol(':') then
  begin
    Exit(False);
  end;
  mIndex := PreviousCode(ATokens, mBefore);
  Result := (mIndex >= 0) and (ATokens[mIndex].Kind = TPascalTokenKind.Identifier) and
    InValueSection(ATokens, mIndex);
end;

/// <summary>Von "(" oder ";" an ASeparator aus: die Klammer am Cursor (an der Feldstelle mit ihren belegten
/// Feldern), der Weg nach außen bis zur Klammer hinter "=" und der Kopf der Deklaration davor.</summary>
function Walk(const ATokens: TArray<TPascalToken>; ASeparator: Integer; var ASite: TRecordConstSite): Boolean;
var
  mOpen, mBefore, mName: Integer;
  mUnused: TArray<string>;
begin
  mOpen := EnclosingParen(ATokens, ASeparator, ASite.Place = TRecordConstPlace.Field, ASite.Present);
  mUnused := nil;
  while mOpen >= 0 do
  begin
    mBefore := PreviousCode(ATokens, mOpen);
    if mBefore < 0 then
    begin
      Exit(False);
    end;
    if ATokens[mBefore].IsSymbol('=') then
    begin
      Exit(DeclarationBefore(ATokens, mBefore, ASite));
    end;
    if Length(ASite.Path) >= cMaxDepth then
    begin
      Exit(False);
    end;
    if ATokens[mBefore].IsSymbol(':') then
    begin
      // Wert eines Felds: "Feld: (" hinter "(" oder ";".
      mName := PreviousCode(ATokens, mBefore);
      if (mName < 0) or (ATokens[mName].Kind <> TPascalTokenKind.Identifier) then
      begin
        Exit(False);
      end;
      mBefore := PreviousCode(ATokens, mName);
      if not IsFieldSeparator(ATokens, mBefore) then
      begin
        Exit(False);
      end;
      ASite.Path := [CleanName(ATokens[mName].Text)] + ASite.Path;
    end
    else if ATokens[mBefore].IsSymbol('(') or ATokens[mBefore].IsSymbol(',') then
    begin
      // Element eines Arrays: "((" oder ", (".
      ASite.Path := [''] + ASite.Path;
    end
    else
    begin
      Exit(False);
    end;
    mOpen := EnclosingParen(ATokens, mBefore, False, mUnused);
  end;
  Result := False;
end;

/// <summary>Wertstelle hinter dem ":" an AColon: davor ein Feldname hinter "(" oder ";".</summary>
function ValueSite(const ATokens: TArray<TPascalToken>; AColon: Integer; var ASite: TRecordConstSite): Boolean;
var
  mName, mSeparator: Integer;
begin
  mName := PreviousCode(ATokens, AColon);
  if (mName < 0) or (ATokens[mName].Kind <> TPascalTokenKind.Identifier) then
  begin
    Exit(False);
  end;
  mSeparator := PreviousCode(ATokens, mName);
  if not IsFieldSeparator(ATokens, mSeparator) then
  begin
    Exit(False);
  end;
  ASite.Place := TRecordConstPlace.Value;
  ASite.ValueField := CleanName(ATokens[mName].Text);
  Result := Walk(ATokens, mSeparator, ASite);
end;

/// <summary>Typtext einer Deklaration aus dem Index: der Typname, bei einem namenlosen Array Form und Elementtyp
/// ("array[0..1] of TPoint"); '' bei jeder anderen Form.</summary>
function TypeTextOf(const ATypeName, AForm, ATarget: string): string;
begin
  Result := ATypeName;
  if (Result = '') and StartsText('array[', AForm) then
  begin
    Result := AForm + ' ' + ATarget;
  end;
end;

/// <summary>Zerlegt einen Typtext in die Dimensionen von "array[…] of" davor (auch mehrfach, auch mit packed) und
/// den Namen; False, wenn danach kein schlichter, auch qualifizierter Name bleibt.</summary>
function ParseTypeText(const AText: string; out ADimensions: Integer; out AName: string): Boolean;
var
  mText: string;
  mIndex, mDepth, mCommas, mClose: Integer;
begin
  ADimensions := 0;
  AName := '';
  mText := Trim(AText);
  while True do
  begin
    if StartsText('packed ', mText) then
    begin
      mText := TrimLeft(Copy(mText, 8, MaxInt));
    end;
    if not StartsText('array', mText) or not TrimLeft(Copy(mText, 6, MaxInt)).StartsWith('[') then
    begin
      Break;
    end;
    mDepth := 0;
    mCommas := 0;
    mClose := 0;
    for mIndex := Pos('[', mText) to Length(mText) do
    begin
      if CharInSet(mText[mIndex], ['[', '(']) then
      begin
        Inc(mDepth);
      end
      else if CharInSet(mText[mIndex], [']', ')']) then
      begin
        Dec(mDepth);
        if mDepth = 0 then
        begin
          mClose := mIndex;
          Break;
        end;
      end
      else if (mText[mIndex] = ',') and (mDepth = 1) then
      begin
        Inc(mCommas);
      end;
    end;
    if mClose = 0 then
    begin
      Exit(False);
    end;
    mText := TrimLeft(Copy(mText, mClose + 1, MaxInt));
    if not StartsText('of ', mText) then
    begin
      Exit(False);
    end;
    mText := TrimLeft(Copy(mText, 4, MaxInt));
    Inc(ADimensions, mCommas + 1);
  end;
  AName := mText;
  Result := AName <> '';
  for mIndex := 1 to Length(AName) do
  begin
    Result := Result and (CharInSet(AName[mIndex], ['A'..'Z', 'a'..'z', '0'..'9', '_', '.', '&']) or
      (Ord(AName[mIndex]) > 127));
  end;
end;

function IsRecord(const AType: TResolvedSymbol): Boolean;
begin
  Result := AType.Found and AType.IsType and not AType.Builtin and
    (AType.SymbolKind = TIndexSymbolKind.RecordType) and (AType.TypeParams = '');
end;

{ TConstLookup }

function TConstLookup.OwnerUnit(const ASymbol: TResolvedSymbol; out AUnit: TUnitIndex): Boolean;
begin
  // Die Datei der Anfrage aus ihrem Baum: Der Index kennt sie im Stand der Datei, nicht im getippten.
  if SameText(ASymbol.FileName, FileName) then
  begin
    AUnit := Resolver.ExtractedUnit(Tree, FileName);
    Exit(True);
  end;
  Result := Resolver.DeclaringUnit(ASymbol, AUnit);
end;

function TConstLookup.Named(const AOwner: TUnitIndex; const AText: string; var AShape: TConstShape): Boolean;
var
  mDimensions: Integer;
  mName: string;
begin
  if not ParseTypeText(AText, mDimensions, mName) then
  begin
    Exit(False);
  end;
  Inc(AShape.Dimensions, mDimensions);
  Result := Resolver.ResolveTypeFrom(AOwner, mName, AShape.Type_) and AShape.Type_.Found and AShape.Type_.IsType;
end;

function TConstLookup.Unfold(var AShape: TConstShape): Boolean;
var
  mStep: Integer;
  mOwner: TUnitIndex;
  mText: string;
begin
  for mStep := 1 to cMaxAliasSteps do
  begin
    if not AShape.Type_.Found or not AShape.Type_.IsType or AShape.Type_.Builtin then
    begin
      Exit(False);
    end;
    if AShape.Type_.SymbolKind <> TIndexSymbolKind.TypeAlias then
    begin
      Exit(True);
    end;
    mText := TypeTextOf(AShape.Type_.TypeName, AShape.Type_.TargetForm, AShape.Type_.TargetType);
    if (mText = '') or (AShape.Type_.TypeArgs <> '') or not OwnerUnit(AShape.Type_, mOwner) or
      not Named(mOwner, mText, AShape) then
    begin
      Exit(False);
    end;
  end;
  Result := False;
end;

function TConstLookup.FieldOf(const ARecord: TResolvedSymbol; const AName: string; out AField: TIndexSymbol;
  out AOwner: TUnitIndex): Boolean;
var
  mIndex: Integer;
  mContainer: string;
begin
  AField := Default(TIndexSymbol);
  if not OwnerUnit(ARecord, AOwner) then
  begin
    Exit(False);
  end;
  mContainer := ARecord.QualifiedName;
  for mIndex := 0 to High(AOwner.Symbols) do
  begin
    if (AOwner.Symbols[mIndex].Kind = TIndexSymbolKind.Field) and SameText(AOwner.Symbols[mIndex].Name, AName) and
      SameText(AOwner.Symbols[mIndex].Container, mContainer) then
    begin
      AField := AOwner.Symbols[mIndex];
      Exit(True);
    end;
  end;
  Result := False;
end;

function TConstLookup.Step(const AStep: string; var AShape: TConstShape): Boolean;
var
  mField: TIndexSymbol;
  mOwner: TUnitIndex;
  mText: string;
begin
  if not Unfold(AShape) then
  begin
    Exit(False);
  end;
  if AStep = '' then
  begin
    Result := AShape.Dimensions > 0;
    Dec(AShape.Dimensions);
    Exit;
  end;
  if (AShape.Dimensions > 0) or not IsRecord(AShape.Type_) or not FieldOf(AShape.Type_, AStep, mField, mOwner) then
  begin
    Exit(False);
  end;
  mText := TypeTextOf(mField.TypeName, mField.TargetForm, mField.TargetType);
  Result := (mText <> '') and (mField.TypeArgs = '') and Named(mOwner, mText, AShape);
end;

function TConstLookup.RecordAt(const ASite: TRecordConstSite; out ARecord: TResolvedSymbol): Boolean;
var
  mShape: TConstShape;
  mStep: string;
begin
  ARecord := TResolvedSymbol.Empty;
  mShape := Default(TConstShape);
  mShape.Dimensions := ASite.Dimensions;
  mShape.Type_ := Resolver.ResolveChain(Tree, FileName, ASite.TypeName.Split(['.']), ASite.TypeOffset);
  for mStep in ASite.Path do
  begin
    if not Step(mStep, mShape) then
    begin
      Exit(False);
    end;
  end;
  Result := Unfold(mShape) and (mShape.Dimensions = 0) and IsRecord(mShape.Type_);
  if Result then
  begin
    ARecord := mShape.Type_;
  end;
end;

{ Einträge }

function Contains(const ANames: TArray<string>; const AName: string): Boolean;
var
  mName: string;
begin
  for mName in ANames do
  begin
    if SameText(mName, AName) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Verträgt sich ein Feld im Zweig ABranch mit den belegten Zweigen ATaken? Ein Feld außerhalb des
/// varianten Teils immer; sonst muss sein Zweig der eines belegten Felds sein, ihn enthalten oder in ihm liegen.
/// </summary>
function BranchFits(const ABranch: string; const ATaken: TArray<string>): Boolean;
var
  mTaken: string;
begin
  if (ABranch = '') or (ATaken = nil) then
  begin
    Exit(True);
  end;
  for mTaken in ATaken do
  begin
    if SameText(mTaken, ABranch) or StartsText(mTaken + ' ', ABranch) or StartsText(ABranch + ' ', mTaken) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Eintrag für das Feld AField des Records AContainer aus der Datei AFileName.</summary>
function FieldItem(const AField: TIndexSymbol; const AContainer, AFileName: string;
  AColonFollows: Boolean): TCompletionItem;
var
  mName: string;
begin
  Result := Default(TCompletionItem);
  Result.Name := AField.Name;
  Result.Kind := CompletionKindOf(TIndexSymbolKind.Field);
  Result.Detail := TypeTextOf(AField.TypeName, AField.TargetForm, AField.TargetType);
  Result.Container := AContainer;
  Result.SourceFile := AFileName;
  Result.SourcePosition := AField.SelectionRange.StartPos;
  Result.VariantBranch := AField.VariantBranch;
  Result.Condition := AField.Condition;
  Result.Deprecated := AField.HasDirective('deprecated');
  mName := TPascalLexer.SourceName(AField.Name);
  if not AColonFollows then
  begin
    Result.InsertText := mName + ': ';
  end
  else if mName <> AField.Name then
  begin
    Result.InsertText := mName;
  end;
end;

/// <summary>Die noch nicht belegten Felder von ARecord aus AOwner, die zum Wort am Cursor passen, in der
/// Reihenfolge der Deklaration.</summary>
function FieldItems(ARequest: TCompletionRequest; const ASite: TRecordConstSite; const ARecord: TResolvedSymbol;
  const AOwner: TUnitIndex): TArray<TCompletionItem>;
var
  mContainer: string;
  mTaken: TArray<string>;
  mItem: TCompletionItem;
  mIndex, mCount, mScan: Integer;
begin
  mContainer := ARecord.QualifiedName;
  // Zweige des varianten Teils, aus denen schon ein Feld belegt ist.
  mTaken := nil;
  for mIndex := 0 to High(AOwner.Symbols) do
  begin
    if (AOwner.Symbols[mIndex].Kind = TIndexSymbolKind.Field) and (AOwner.Symbols[mIndex].VariantBranch <> '') and
      SameText(AOwner.Symbols[mIndex].Container, mContainer) and Contains(ASite.Present,
      AOwner.Symbols[mIndex].Name) then
    begin
      mTaken := mTaken + [AOwner.Symbols[mIndex].VariantBranch];
    end;
  end;
  Result := nil;
  mCount := 0;
  for mIndex := 0 to High(AOwner.Symbols) do
  begin
    // Klassenfelder ("class var") gehören nicht in den Initialisierer.
    if (AOwner.Symbols[mIndex].Kind <> TIndexSymbolKind.Field) or
      not SameText(AOwner.Symbols[mIndex].Container, mContainer) or AOwner.Symbols[mIndex].HasDirective('class') or
      Contains(ASite.Present, AOwner.Symbols[mIndex].Name) or
      not BranchFits(AOwner.Symbols[mIndex].VariantBranch, mTaken) or
      (MatchScore(AOwner.Symbols[mIndex].Name, ASite.Prefix, ARequest.Matching) = TFuzzyMatch.cNoMatch) then
    begin
      Continue;
    end;
    mItem := FieldItem(AOwner.Symbols[mIndex], mContainer, AOwner.FileName, ASite.ColonFollows);
    // Nach der Stelle der Deklaration einordnen; der Index liefert die Felder fast immer schon so.
    SetLength(Result, mCount + 1);
    mScan := mCount - 1;
    while (mScan >= 0) and (ComparePositions(Result[mScan].SourcePosition, mItem.SourcePosition) > 0) do
    begin
      Result[mScan + 1] := Result[mScan];
      Dec(mScan);
    end;
    Result[mScan + 1] := mItem;
    Inc(mCount);
  end;
  for mIndex := 0 to High(Result) do
  begin
    Result[mIndex].Ordinal := mIndex + 1;
  end;
end;

{ TCompletionRecordConsts }

class function TCompletionRecordConsts.SiteAt(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition;
  APlaces: TRecordConstPlaces; out ASite: TRecordConstSite): Boolean;
var
  mLast, mWord, mBefore, mNext: Integer;
begin
  ASite := Default(TRecordConstSite);
  mLast := LastTokenBefore(ATokens, APosition);
  if mLast < 0 then
  begin
    Exit(False);
  end;
  mWord := -1;
  if IsWordToken(ATokens[mLast]) and (ComparePositions(APosition, ATokens[mLast].EndPos) <= 0) then
  begin
    mWord := mLast;
  end
  else if (ComparePositions(APosition, ATokens[mLast].EndPos) < 0) or
    ((ComparePositions(APosition, ATokens[mLast].EndPos) = 0) and (not ATokens[mLast].Terminated or
    (IsTrivia(ATokens[mLast]) and ATokens[mLast].Text.StartsWith('//')))) then
  begin
    // Mitten in einem Kommentar, String oder einer Zahl, am Ende eines offenen Strings oder eines Zeilenkommentars.
    Exit(False);
  end;
  if mWord >= 0 then
  begin
    mBefore := PreviousCode(ATokens, mWord);
    mNext := NextCode(ATokens, mWord + 1);
    ASite.WordStart := ATokens[mWord].StartPos;
    ASite.Prefix := CleanName(Copy(ATokens[mWord].Text, 1, APosition.Character - ATokens[mWord].StartPos.Character));
  end
  else
  begin
    mBefore := PreviousCode(ATokens, mLast + 1);
    mNext := mLast + 1;
    ASite.WordStart := APosition;
  end;
  if mBefore < 0 then
  begin
    Exit(False);
  end;
  if IsFieldSeparator(ATokens, mBefore) then
  begin
    if not (TRecordConstPlace.Field in APlaces) then
    begin
      Exit(False);
    end;
    ASite.Place := TRecordConstPlace.Field;
    ASite.ColonFollows := (mWord >= 0) and (mNext <= High(ATokens)) and ATokens[mNext].IsSymbol(':');
    Result := Walk(ATokens, mBefore, ASite);
    if Result then
    begin
      AddFollowing(ATokens, mNext, ASite.Present);
    end;
  end
  else
  begin
    Result := (TRecordConstPlace.Value in APlaces) and ATokens[mBefore].IsSymbol(':') and
      ValueSite(ATokens, mBefore, ASite);
  end;
end;

class function TCompletionRecordConsts.IsValueColon(const ATokens: TArray<TPascalToken>; AColon: Integer): Boolean;
var
  mSite: TRecordConstSite;
begin
  mSite := Default(TRecordConstSite);
  Result := (AColon >= 0) and (AColon <= High(ATokens)) and ATokens[AColon].IsSymbol(':') and
    ValueSite(ATokens, AColon, mSite);
end;

class function TCompletionRecordConsts.IsValuePlace(const ATokens: TArray<TPascalToken>;
  const APosition: TTextPosition): Boolean;
var
  mSite: TRecordConstSite;
begin
  Result := SiteAt(ATokens, APosition, [TRecordConstPlace.Value], mSite);
end;

class function TCompletionRecordConsts.ValueType(AResolver: TNameResolver; ATree: TSyntaxTree;
  const AFileName: string; const APosition: TTextPosition; out AType: string): Boolean;
var
  mSite: TRecordConstSite;
  mLookup: TConstLookup;
  mRecord: TResolvedSymbol;
  mField: TIndexSymbol;
  mOwner: TUnitIndex;
begin
  AType := '';
  if (ATree = nil) or (AResolver = nil) or not SiteAt(ATree.Tokens, APosition, [TRecordConstPlace.Value],
    mSite) then
  begin
    Exit(False);
  end;
  mLookup.Resolver := AResolver;
  mLookup.Tree := ATree;
  mLookup.FileName := AFileName;
  Result := mLookup.RecordAt(mSite, mRecord) and mLookup.FieldOf(mRecord, mSite.ValueField, mField, mOwner) and
    (mField.TypeName <> '') and (mField.TypeArgs = '');
  if Result then
  begin
    AType := mField.TypeName;
  end;
end;

class function TCompletionRecordConsts.Items(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean;
var
  mSite: TRecordConstSite;
  mLookup: TConstLookup;
  mRecord: TResolvedSymbol;
  mOwner: TUnitIndex;
begin
  AItems := Default(TCompletionItems);
  if (ARequest.Tree = nil) or (ARequest.Resolver = nil) or not SiteAt(ARequest.Tree.Tokens, ARequest.Position,
    [TRecordConstPlace.Field], mSite) then
  begin
    Exit(False);
  end;
  mLookup.Resolver := ARequest.Resolver;
  mLookup.Tree := ARequest.Tree;
  mLookup.FileName := ARequest.FileName;
  Result := mLookup.RecordAt(mSite, mRecord) and mLookup.OwnerUnit(mRecord, mOwner);
  if Result then
  begin
    AItems.Items := FieldItems(ARequest, mSite, mRecord, mOwner);
  end;
end;

end.
