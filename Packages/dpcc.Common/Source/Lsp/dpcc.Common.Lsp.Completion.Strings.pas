unit dpcc.Common.Lsp.Completion.Strings;

// Vervollständigung in Zeichenketten (K6). Steht der Cursor im Formatstring einer Formatroutine direkt hinter einem
// "%", bietet die Liste nur die Platzhalter an (%s, %d, %.2f …), je mit kurzer Beschreibung. Erkannt wird über den
// Aufruf, nicht über den Inhalt des Strings: Der innerste offene Aufruf (TLspSignatureHelp.CallSiteAt) muss eine
// Routine der Tabelle sein (Routines: Pascal.FormatRoutines, die des Projekts und cExtraRoutines), und der String
// steht in ihrem Argument für den Formatstring (TFormatRoutine.FormatIndex). Mit Namensauflösung zählt der voll
// qualifizierte Name (ein eigenes Format einer anderen Unit ist keine Formatroutine); ohne aufgelöstes Symbol (etwa
// solange der Index lädt) der Name: Methoden wie CreateFmt hinter einem beliebigen Qualifizierer, Routinen ohne
// Qualifizierer oder mit dem Namen ihrer Unit.
// Steht die Liste [a, b] schon da und ist der Typ des Arguments bekannt, das ein Platzhalter am Cursor bekäme,
// stehen die dazu passenden Platzhalter vorn (Fits, der erste vorgewählt). Welches Argument das ist, zählt
// Pascal.FormatStrings wie FormatBuf, auch mit Index (%1:s) und "*" für Breite bzw. Genauigkeit.
// In jedem anderen String-Literal antwortet die Vervollständigung leer statt mit der allgemeinen Liste (InLiteral);
// Feldnamen in FieldByName (#461) kommen vorher ohne Syntaxbaum. FormatFloat fehlt bewusst: Es kennt keine
// %-Platzhalter, sondern Muster wie '#,##0.00'.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.FormatStrings,
  dpcc.Common.Pascal.FormatRoutines,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Stelle eines neuen Platzhalters im Formatstring (K6).</summary>
  TFormatSite = record
    /// <summary>Name der Formatroutine aus der Tabelle, z. B. "System.SysUtils.Format".</summary>
    Routine: string;
    /// <summary>Stelle des "%" direkt vor dem Cursor; ein Eintrag ersetzt von dort bis zum Cursor.</summary>
    PercentPos: TTextPosition;
    /// <summary>Argument (ab 0), das ein Platzhalter am Cursor bekäme; -1, wenn unbekannt (Index "*", Formatstring
    /// mit einer Konstanten davor).</summary>
    Argument: Integer;
    /// <summary>Typ dieses Arguments in der Liste [...] ("Integer", "string", "TDateTime"); '' ohne Liste, ohne
    /// Eintrag an dieser Stelle oder bei unbekanntem Typ.</summary>
    ArgumentType: string;
  end;

  TCompletionStrings = class
  public
    /// <summary>AConfigured (Vorgaben und Formatroutinen des Projekts) und die Routinen, die nur die
    /// Vervollständigung zusätzlich kennt: ShowMessageFmt (VCL, FMX), TStringHelper.Format und
    /// System.AnsiStrings.Format bzw. FmtStr.</summary>
    class function Routines(const AConfigured: TArray<TFormatRoutine>): TArray<TFormatRoutine>; static;
    /// <summary>Steht der Cursor in einem String-Literal (hinter dem öffnenden, vor dem schließenden Hochkomma;
    /// unfertig bis zum Zeilenende)? Braucht ARequest.Tree.</summary>
    class function InLiteral(ARequest: TCompletionRequest): Boolean; static;
    /// <summary>Steht der Cursor direkt hinter einem "%" im Formatstring einer Routine aus ARoutines? ASite nennt
    /// Routine, Stelle des "%", das nächste Argument und seinen Typ. "%%" ist ein Prozentzeichen, dahinter nicht.
    /// </summary>
    class function FormatSite(ARequest: TCompletionRequest; const ARoutines: TArray<TFormatRoutine>;
      out ASite: TFormatSite): Boolean; static;
    /// <summary>Die Platzhalter an der Stelle von FormatSite, die zum Typ des nächsten Arguments passenden zuerst;
    /// False an jeder anderen Stelle.</summary>
    class function FormatItems(ARequest: TCompletionRequest; const ARoutines: TArray<TFormatRoutine>;
      out AItems: TCompletionItems): Boolean; static;
    /// <summary>Art eines Arguments mit dem Typ ATypeName im Sinn von TVarRec; Unknown für Typen, die die Tabelle
    /// nicht kennt (Klassen, Records, Aufzählungen).</summary>
    class function ArgumentClass(const ATypeName: string): TFormatArgumentClass; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Semantics.NameResolver,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Localization.Texts;

type
  /// <summary>Beschreibungen der Platzhalter in beiden Sprachen (#1458).</summary>
  TFormatSpecText = (Str, Int, Fixed2, Fixed, Number, Money, Hex, Unsigned, General, Scientific, Ptr, LeftAligned,
    Indexed, Percent);

  /// <summary>Ein Platzhalter der Liste und seine Beschreibung.</summary>
  TFormatPlaceholder = record
    Text: string;
    Description: TFormatSpecText;
  end;

const
  cTexts: array[TFormatSpecText] of TDpccText = (
    (De: 'Zeichenkette (string, Char, PChar)'; En: 'String (string, Char, PChar)'),
    (De: 'Ganzzahl'; En: 'Integer'),
    (De: 'Gleitkommazahl mit zwei Nachkommastellen'; En: 'Floating-point number with two decimals'),
    (De: 'Gleitkommazahl, Festkomma'; En: 'Floating-point number, fixed-point'),
    (De: 'Zahl mit Tausendertrennzeichen'; En: 'Number with thousand separators'),
    (De: 'Währungsbetrag'; En: 'Currency amount'),
    (De: 'Ganzzahl hexadezimal'; En: 'Integer, hexadecimal'),
    (De: 'Ganzzahl ohne Vorzeichen'; En: 'Unsigned integer'),
    (De: 'Gleitkommazahl, kürzeste Form'; En: 'Floating-point number, shortest form'),
    (De: 'Gleitkommazahl, wissenschaftlich'; En: 'Floating-point number, scientific'),
    (De: 'Zeiger'; En: 'Pointer'),
    (De: 'Zeichenkette linksbündig, Breite 10'; En: 'String, left-aligned, width 10'),
    (De: 'Argument über seinen Index (ab 0)'; En: 'Argument by its index (from 0)'),
    (De: 'Prozentzeichen'; En: 'Percent sign'));

  /// <summary>Die Platzhalter in der Reihenfolge der Liste ohne bekannten Typ.</summary>
  cPlaceholders: array[0..13] of TFormatPlaceholder = (
    (Text: '%s'; Description: TFormatSpecText.Str),
    (Text: '%d'; Description: TFormatSpecText.Int),
    (Text: '%.2f'; Description: TFormatSpecText.Fixed2),
    (Text: '%f'; Description: TFormatSpecText.Fixed),
    (Text: '%n'; Description: TFormatSpecText.Number),
    (Text: '%m'; Description: TFormatSpecText.Money),
    (Text: '%x'; Description: TFormatSpecText.Hex),
    (Text: '%u'; Description: TFormatSpecText.Unsigned),
    (Text: '%g'; Description: TFormatSpecText.General),
    (Text: '%e'; Description: TFormatSpecText.Scientific),
    (Text: '%p'; Description: TFormatSpecText.Ptr),
    (Text: '%-10s'; Description: TFormatSpecText.LeftAligned),
    (Text: '%0:s'; Description: TFormatSpecText.Indexed),
    (Text: '%%'; Description: TFormatSpecText.Percent));

  // Typnamen je Art eines Arguments (ArgumentClass).
  cIntegerTypes: array[0..20] of string = ('Integer', 'Cardinal', 'ShortInt', 'SmallInt', 'LongInt', 'Int64',
    'Byte', 'Word', 'LongWord', 'UInt64', 'NativeInt', 'NativeUInt', 'Int8', 'Int16', 'Int32', 'UInt8', 'UInt16',
    'UInt32', 'DWORD', 'FixedInt', 'FixedUInt');
  cFloatTypes: array[0..9] of string = ('Single', 'Double', 'Extended', 'Real', 'Real48', 'Comp', 'Currency',
    'TDateTime', 'TDate', 'TTime');
  cTextTypes: array[0..10] of string = ('string', 'UnicodeString', 'AnsiString', 'WideString', 'ShortString',
    'RawByteString', 'UTF8String', 'PChar', 'PAnsiChar', 'PWideChar', 'TCaption');
  cCharTypes: array[0..2] of string = ('Char', 'AnsiChar', 'WideChar');
  cBoolTypes: array[0..3] of string = ('Boolean', 'ByteBool', 'WordBool', 'LongBool');
  cVariantTypes: array[0..1] of string = ('Variant', 'OleVariant');
  cPointerTypes: array[0..1] of string = ('Pointer', 'nil');

/// <summary>Formatroutinen, die nur die Vervollständigung kennt (siehe TCompletionStrings.Routines).</summary>
function ExtraRoutines: TArray<TFormatRoutine>;
begin
  Result := TArray<TFormatRoutine>.Create(TFormatRoutine.Create('Vcl.Dialogs.ShowMessageFmt', 0, False),
    TFormatRoutine.Create('FMX.Dialogs.ShowMessageFmt', 0, False),
    TFormatRoutine.Create('System.SysUtils.TStringHelper.Format', 0, True),
    TFormatRoutine.Create('System.AnsiStrings.Format', 0, False),
    TFormatRoutine.Create('System.AnsiStrings.FmtStr', 1, False));
end;

function LastPart(const AName: string): string;
begin
  Result := Copy(AName, LastDelimiter('.', AName) + 1, MaxInt);
end;

function Significant(const AToken: TPascalToken): Boolean;
begin
  Result := not (AToken.Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive]);
end;

/// <summary>Index des String-Literals, in dem AOffset liegt; -1 sonst.</summary>
function LiteralAt(ATree: TSyntaxTree; AOffset: Integer): Integer;
var
  mToken: TPascalToken;
  mEnd: Integer;
begin
  Result := -1;
  if ATree = nil then
  begin
    Exit;
  end;
  // Das letzte Token, das vor AOffset beginnt.
  Result := ATree.FirstTokenFrom(AOffset) - 1;
  if Result < 0 then
  begin
    Exit(-1);
  end;
  mToken := ATree.Tokens[Result];
  mEnd := mToken.Offset + Length(mToken.Text);
  // Hinter dem schließenden Hochkomma steht der Cursor nicht mehr darin, im unfertigen Literal bis zu dessen Ende.
  if (mToken.Kind <> TPascalTokenKind.StringLiteral) or (AOffset > mEnd) or
    ((AOffset = mEnd) and mToken.Terminated) then
  begin
    Result := -1;
  end;
end;

/// <summary>Namenskette des Aufrufs bis zum Token ANameIndex: "EImport.CreateFmt", "System.SysUtils.Format".
/// AParts: Zahl der Glieder.</summary>
function CalleeChain(const ATokens: TArray<TPascalToken>; ANameIndex: Integer; out AParts: Integer): string;
var
  mIndex: Integer;
begin
  Result := ATokens[ANameIndex].Text;
  AParts := 1;
  mIndex := ANameIndex - 1;
  while (mIndex > 0) and ATokens[mIndex].IsSymbol('.') and
    (ATokens[mIndex - 1].Kind = TPascalTokenKind.Identifier) do
  begin
    Result := ATokens[mIndex - 1].Text + '.' + Result;
    Inc(AParts);
    Dec(mIndex, 2);
  end;
end;

/// <summary>Routine aus ARoutines zur Namenskette AChain ohne Namensauflösung: Methoden hinter einem beliebigen
/// Qualifizierer, Routinen ohne oder mit dem Namen ihrer Unit.</summary>
function FindByName(const ARoutines: TArray<TFormatRoutine>; const AChain: string; AParts: Integer;
  out ARoutine: TFormatRoutine): Boolean;
var
  mRoutine: TFormatRoutine;
  mFound: Boolean;
begin
  ARoutine := Default(TFormatRoutine);
  for mRoutine in ARoutines do
  begin
    if mRoutine.IsMethod then
    begin
      mFound := (AParts > 1) and SameText(LastPart(mRoutine.Name), LastPart(AChain));
    end
    else
    begin
      mFound := TFormatRoutines.SameTail(mRoutine.Name, AChain);
    end;
    if mFound then
    begin
      ARoutine := mRoutine;
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>Formatroutine des Aufrufs mit dem Namen an ANameIndex: über die Namensauflösung, ohne aufgelöstes
/// Symbol über den Namen (FindByName).</summary>
function FindRoutine(ARequest: TCompletionRequest; const ARoutines: TArray<TFormatRoutine>; ANameIndex: Integer;
  out ARoutine: TFormatRoutine): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mSymbol: TResolvedSymbol;
  mParts: Integer;
begin
  ARoutine := Default(TFormatRoutine);
  mTokens := ARequest.Tree.Tokens;
  if (ANameIndex < 0) or (ANameIndex > High(mTokens)) or
    (mTokens[ANameIndex].Kind <> TPascalTokenKind.Identifier) then
  begin
    Exit(False);
  end;
  if ARequest.Resolver <> nil then
  begin
    mSymbol := ARequest.Resolver.Resolve(ARequest.Tree, ARequest.FileName, mTokens[ANameIndex].StartPos);
    // Ein eigenes Symbol gleichen Namens (lokal oder aus einer anderen Unit) ist keine Formatroutine.
    if mSymbol.Kind = TResolvedKind.Symbol then
    begin
      Exit(TFormatRoutines.FindQualified(ARoutines, mSymbol.UnitName + '.' + mSymbol.QualifiedName, ARoutine));
    end;
    if mSymbol.Kind = TResolvedKind.Local then
    begin
      Exit(False);
    end;
  end;
  Result := FindByName(ARoutines, CalleeChain(mTokens, ANameIndex, mParts), mParts, ARoutine);
end;

/// <summary>Wert der Literale ATokens[AFirst..ALast], mit + verbunden ('a %d' + #13 + 'b'); False, wenn dort etwas
/// anderes steht (Konstante, Aufruf).</summary>
function PrefixValue(const ATokens: TArray<TPascalToken>; AFirst, ALast: Integer; out AValue: string): Boolean;
var
  mIndex: Integer;
  mPart: string;
begin
  AValue := '';
  for mIndex := AFirst to ALast do
  begin
    if not Significant(ATokens[mIndex]) or ATokens[mIndex].IsSymbol('+') then
    begin
      Continue;
    end;
    if not (ATokens[mIndex].Kind in [TPascalTokenKind.StringLiteral, TPascalTokenKind.CharLiteral]) or
      not TFormatString.LiteralValue(ATokens[mIndex].Text, mPart) then
    begin
      Exit(False);
    end;
    AValue := AValue + mPart;
  end;
  Result := True;
end;

/// <summary>Argument, das ein Platzhalter hinter dem Formatstring-Anfang AText bekäme; -1 nach Index "*".</summary>
function NextArgument(const AText: string): Integer;
var
  mFormat: TFormatString;
  mSpec: TFormatSpec;
begin
  // Ein angehängtes %s nimmt das nächste Argument wie FormatBuf.
  mFormat := TFormatString.Parse(AText + '%s');
  if Length(mFormat.Specs) = 0 then
  begin
    Exit(-1);
  end;
  mSpec := mFormat.Specs[High(mFormat.Specs)];
  Result := mSpec.Argument;
  if mSpec.Dynamic then
  begin
    Result := -1;
  end;
end;

/// <summary>Schlüsselwörter, die einen Ausdruck in der Liste nicht beenden.</summary>
function IsOperatorKeyword(const AToken: TPascalToken): Boolean;
begin
  Result := (AToken.Kind = TPascalTokenKind.Keyword) and MatchText(AToken.Text, ['nil', 'not', 'and', 'or', 'xor',
    'div', 'mod', 'shl', 'shr', 'as', 'is', 'in']);
end;

/// <summary>Hier endet die Anweisung: ";" oder ein Schlüsselwort, das in keinem Ausdruck steht.</summary>
function EndsStatement(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(';') or ((AToken.Kind = TPascalTokenKind.Keyword) and not IsOperatorKeyword(AToken));
end;

function Opens(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol('(') or AToken.IsSymbol('[');
end;

function Closes(const AToken: TPascalToken): Boolean;
begin
  Result := AToken.IsSymbol(')') or AToken.IsSymbol(']');
end;

/// <summary>Index des "[" der Argumentliste hinter dem Formatstring: erstes Argument des Aufrufs ab AFrom, das mit
/// "[" beginnt; -1 ohne.</summary>
function ListOpen(const ATokens: TArray<TPascalToken>; AFrom: Integer): Integer;
var
  mIndex, mDepth: Integer;
  mAfterComma: Boolean;
begin
  Result := -1;
  mDepth := 0;
  mAfterComma := False;
  for mIndex := AFrom to High(ATokens) do
  begin
    if not Significant(ATokens[mIndex]) then
    begin
      Continue;
    end;
    if EndsStatement(ATokens[mIndex]) then
    begin
      Exit;
    end;
    if (mDepth = 0) and mAfterComma and ATokens[mIndex].IsSymbol('[') then
    begin
      Exit(mIndex);
    end;
    if Opens(ATokens[mIndex]) then
    begin
      Inc(mDepth);
    end
    else if Closes(ATokens[mIndex]) then
    begin
      // Ende des Aufrufs.
      if mDepth = 0 then
      begin
        Exit;
      end;
      Dec(mDepth);
    end;
    mAfterComma := (mDepth = 0) and ATokens[mIndex].IsSymbol(',');
  end;
end;

/// <summary>Erstes und letztes Token je Element der Liste ab dem "[" an AOpen bis zum passenden "]" (ohne "]" bis
/// zum Ende der Anweisung); -1 bei einem leeren Element.</summary>
procedure ListElements(const ATokens: TArray<TPascalToken>; AOpen: Integer; out AFirsts, ALasts: TArray<Integer>);
var
  mIndex, mDepth, mFirst, mLast: Integer;
begin
  AFirsts := nil;
  ALasts := nil;
  mDepth := 0;
  mFirst := -1;
  mLast := -1;
  for mIndex := AOpen + 1 to High(ATokens) do
  begin
    if not Significant(ATokens[mIndex]) then
    begin
      Continue;
    end;
    if EndsStatement(ATokens[mIndex]) then
    begin
      Break;
    end;
    if (mDepth = 0) and (ATokens[mIndex].IsSymbol(',') or Closes(ATokens[mIndex])) then
    begin
      AFirsts := AFirsts + [mFirst];
      ALasts := ALasts + [mLast];
      if Closes(ATokens[mIndex]) then
      begin
        Exit;
      end;
      mFirst := -1;
      mLast := -1;
      Continue;
    end;
    if Opens(ATokens[mIndex]) then
    begin
      Inc(mDepth);
    end
    else if Closes(ATokens[mIndex]) then
    begin
      Dec(mDepth);
    end;
    if mFirst < 0 then
    begin
      mFirst := mIndex;
    end;
    mLast := mIndex;
  end;
  AFirsts := AFirsts + [mFirst];
  ALasts := ALasts + [mLast];
end;

/// <summary>Typ des Elements AArgument der Liste hinter dem Literal an ALiteral; '' ohne.</summary>
function ElementType(ARequest: TCompletionRequest; ALiteral, AArgument: Integer): string;
var
  mTokens: TArray<TPascalToken>;
  mOpen: Integer;
  mFirsts, mLasts: TArray<Integer>;
begin
  Result := '';
  mTokens := ARequest.Tree.Tokens;
  mOpen := ListOpen(mTokens, ALiteral + 1);
  if (AArgument < 0) or (mOpen < 0) then
  begin
    Exit;
  end;
  ListElements(mTokens, mOpen, mFirsts, mLasts);
  if (AArgument <= High(mFirsts)) and (mFirsts[AArgument] >= 0) then
  begin
    Result := TLspSignatureHelp.ArgumentType(ARequest.Resolver, ARequest.Tree, ARequest.FileName,
      mFirsts[AArgument], mLasts[AArgument]);
  end;
end;

/// <summary>Typbuchstabe eines Platzhalters der Liste, klein; '%' bei "%%".</summary>
function TypeLetter(const APlaceholder: string): Char;
var
  mText: string;
begin
  mText := LowerCase(APlaceholder);
  Result := mText[Length(mText)];
end;

/// <summary>Passt der Platzhalter APlaceholder zu einem Argument der Art AClass? Nie bei unbekannter Art, bei
/// Variants und bei "%%".</summary>
function PlaceholderFits(const APlaceholder: string; AClass: TFormatArgumentClass): Boolean;
begin
  Result := not (AClass in [TFormatArgumentClass.Unknown, TFormatArgumentClass.Variant_]) and
    (TypeLetter(APlaceholder) <> '%') and TFormatString.Fits(TypeLetter(APlaceholder), AClass);
end;

/// <summary>AItems mit den Platzhaltern, die zu ATypeName passen, vorn (bei Currency %m zuerst); der erste davon
/// vorgewählt. Ohne passenden unverändert.</summary>
function Ranked(const AItems: TArray<TCompletionItem>; const ATypeName: string): TArray<TCompletionItem>;
var
  mClass: TFormatArgumentClass;
  mFits, mRest: TArray<TCompletionItem>;
  mItem: TCompletionItem;
  mIndex: Integer;
begin
  Result := AItems;
  mClass := TCompletionStrings.ArgumentClass(ATypeName);
  mFits := nil;
  mRest := nil;
  for mItem in AItems do
  begin
    if PlaceholderFits(mItem.Name, mClass) then
    begin
      mFits := mFits + [mItem];
    end
    else
    begin
      mRest := mRest + [mItem];
    end;
  end;
  if Length(mFits) = 0 then
  begin
    Exit;
  end;
  if SameText(ATypeName, 'Currency') then
  begin
    for mIndex := 1 to High(mFits) do
    begin
      if mFits[mIndex].Name = '%m' then
      begin
        mItem := mFits[mIndex];
        Delete(mFits, mIndex, 1);
        Insert(mItem, mFits, 0);
        Break;
      end;
    end;
  end;
  for mIndex := 0 to High(mFits) do
  begin
    mFits[mIndex].Expected := ATypeName;
    mFits[mIndex].Fits := True;
  end;
  mFits[0].Preselect := True;
  for mIndex := 0 to High(mRest) do
  begin
    mRest[mIndex].Expected := ATypeName;
  end;
  Result := mFits + mRest;
end;

{ TCompletionStrings }

class function TCompletionStrings.Routines(const AConfigured: TArray<TFormatRoutine>): TArray<TFormatRoutine>;
begin
  Result := AConfigured + ExtraRoutines;
end;

class function TCompletionStrings.InLiteral(ARequest: TCompletionRequest): Boolean;
begin
  Result := LiteralAt(ARequest.Tree, ARequest.OffsetAt(ARequest.Position)) >= 0;
end;

class function TCompletionStrings.FormatSite(ARequest: TCompletionRequest; const ARoutines: TArray<TFormatRoutine>;
  out ASite: TFormatSite): Boolean;
var
  mOffset, mLiteral, mFirst, mPercents: Integer;
  mToken: TPascalToken;
  mRaw, mPrefix: string;
  mCall: TCallSite;
  mRoutine: TFormatRoutine;
begin
  ASite := Default(TFormatSite);
  ASite.Argument := -1;
  Result := False;
  mOffset := ARequest.OffsetAt(ARequest.Position);
  mLiteral := LiteralAt(ARequest.Tree, mOffset);
  if mLiteral < 0 then
  begin
    Exit;
  end;
  mToken := ARequest.Tree.Tokens[mLiteral];
  // Mehrzeilige Literale (''') bleiben außen vor.
  if StartsStr('''''''', mToken.Text) then
  begin
    Exit;
  end;
  // Inhalt bis zum Cursor ohne das öffnende Hochkomma; direkt davor eine ungerade Zahl "%" ("%%" ist ein Zeichen).
  mRaw := Copy(mToken.Text, 2, mOffset - mToken.Offset - 1);
  mPercents := 0;
  while (mPercents < Length(mRaw)) and (mRaw[Length(mRaw) - mPercents] = '%') do
  begin
    Inc(mPercents);
  end;
  if not Odd(mPercents) or (ARequest.Position.Character < 1) then
  begin
    Exit;
  end;
  mCall := TLspSignatureHelp.CallSiteAt(ARequest.Tree, ARequest.Position);
  if not mCall.Found or not FindRoutine(ARequest, ARoutines, mCall.NameIndex, mRoutine) then
  begin
    Exit;
  end;
  // Nur im Argument des Formatstrings; ohne bekannte Stelle (-1) in jedem Argument.
  if (mRoutine.FormatIndex >= 0) and (mCall.ActiveParameter <> mRoutine.FormatIndex) then
  begin
    Exit;
  end;
  ASite.Routine := mRoutine.Name;
  ASite.PercentPos := TTextPosition.Create(ARequest.Position.Line, ARequest.Position.Character - 1);
  // Literale vor diesem im selben Argument ('a %d' + 'b %|') zählen mit; anderes davor (Konstante): unbekannt.
  mFirst := mLiteral;
  if (mCall.ActiveParameter >= 0) and (mCall.ActiveParameter <= High(mCall.ArgumentFirst)) and
    (mCall.ArgumentFirst[mCall.ActiveParameter] >= 0) and (mCall.ArgumentFirst[mCall.ActiveParameter] < mLiteral) then
  begin
    mFirst := mCall.ArgumentFirst[mCall.ActiveParameter];
  end;
  if PrefixValue(ARequest.Tree.Tokens, mFirst, mLiteral - 1, mPrefix) then
  begin
    ASite.Argument := NextArgument(mPrefix + ReplaceStr(Copy(mRaw, 1, Length(mRaw) - 1), '''''', ''''));
  end;
  ASite.ArgumentType := ElementType(ARequest, mLiteral, ASite.Argument);
  Result := True;
end;

class function TCompletionStrings.FormatItems(ARequest: TCompletionRequest; const ARoutines: TArray<TFormatRoutine>;
  out AItems: TCompletionItems): Boolean;
var
  mSite: TFormatSite;
  mPlaceholder: TFormatPlaceholder;
  mItem: TCompletionItem;
  mRange: TTextRange;
begin
  AItems := Default(TCompletionItems);
  Result := FormatSite(ARequest, ARoutines, mSite);
  if not Result then
  begin
    Exit;
  end;
  mRange := TTextRange.Create(mSite.PercentPos, ARequest.Position);
  for mPlaceholder in cPlaceholders do
  begin
    mItem := Default(TCompletionItem);
    mItem.Name := mPlaceholder.Text;
    mItem.Kind := cKindConstant;
    mItem.Detail := cTexts[mPlaceholder.Description].Text;
    // Ersetzt das getippte "%" samt allem bis zum Cursor.
    mItem.HasTextEdit := True;
    mItem.TextEdit := TRuleEdit.Create(mRange, mPlaceholder.Text);
    AItems.Items := AItems.Items + [mItem];
  end;
  if mSite.ArgumentType <> '' then
  begin
    AItems.Items := Ranked(AItems.Items, mSite.ArgumentType);
  end;
end;

class function TCompletionStrings.ArgumentClass(const ATypeName: string): TFormatArgumentClass;
begin
  if MatchText(ATypeName, cIntegerTypes) then
  begin
    Result := TFormatArgumentClass.Integer_;
  end
  else if MatchText(ATypeName, cFloatTypes) then
  begin
    Result := TFormatArgumentClass.Float;
  end
  else if MatchText(ATypeName, cTextTypes) then
  begin
    Result := TFormatArgumentClass.Text;
  end
  else if MatchText(ATypeName, cCharTypes) then
  begin
    Result := TFormatArgumentClass.Character;
  end
  else if MatchText(ATypeName, cBoolTypes) then
  begin
    Result := TFormatArgumentClass.Bool;
  end
  else if MatchText(ATypeName, cVariantTypes) then
  begin
    Result := TFormatArgumentClass.Variant_;
  end
  else if MatchText(ATypeName, cPointerTypes) then
  begin
    Result := TFormatArgumentClass.Pointer_;
  end
  else
  begin
    Result := TFormatArgumentClass.Unknown;
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.Completion.Strings', cTexts);

end.
