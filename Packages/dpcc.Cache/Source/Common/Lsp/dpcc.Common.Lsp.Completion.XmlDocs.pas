unit dpcc.Common.Lsp.Completion.XmlDocs;

// Vervollständigung in XMLDoc-Kommentaren (K4). Nur in Zeilen, die mit "///" beginnen und laut Token ein
// Zeilenkommentar sind (nicht in "{ }" oder "(* *)"); in gewöhnlichen Kommentaren bleibt es wie bisher. Der Block
// sind die ///-Zeilen um den Cursor; seine Deklaration beginnt in der Zeile darunter (Attributzeilen dazwischen
// zählen nicht).
// - Hinter "<": die Tags in fester Reihenfolge, häufige zuerst, eingesetzt als Paar mit dem Cursor dazwischen
//   ("<summary>|</summary>"); mit snippetSupport als Snippet ($0, bei einem Attribut erst $1 darin), sonst als
//   Klartext. Je noch nicht dokumentiertem Parameter bzw. Typparameter der Deklaration ein eigener Eintrag
//   ('param name="Kunde"'). Nach hinten rücken: Tags, die im Block nur einmal stehen und schon stehen (summary,
//   returns, remarks, value, inheritdoc), returns ohne Ergebnis und das allgemeine param bzw. typeparam, wenn die
//   Deklaration bekannt ist. Steht hinter dem Wort schon ">", "/" oder ein Attribut, kommt nur der Name.
// - Hinter "</": die offenen Tags des Blocks bis zum Cursor, das innerste zuerst.
// - In name="…" von param und paramref die Parameter der Deklaration (bei param die noch nicht dokumentierten
//   zuerst), von typeparam und typeparamref ihre Typparameter (Routine oder generischer Typ).
// - In cref="…" (see, seealso, exception, jedes Tag) Typen und Symbole wie in der allgemeinen Liste an dieser
//   Stelle, nach "A.B." die Mitglieder bzw. Units; ohne Schlüsselwörter, uses-Ergänzung und Klammern. Bei exception
//   stehen die Exception-Klassen vorn.
// Ordinal hält die Reihenfolge im Plugin (vor den übrigen, ohne Eingabe in dieser Folge).

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.CompletionRequest;

type
  /// <summary>Stelle in einer ///-Zeile.</summary>
  TXmlDocPlace = (
    /// <summary>Hinter "&lt;": Name eines Tags.</summary>
    Tag,
    /// <summary>Hinter "&lt;/": das zu schließende Tag.</summary>
    Closing,
    /// <summary>In name="…" von param bzw. paramref.</summary>
    ParamName,
    /// <summary>In name="…" von typeparam bzw. typeparamref.</summary>
    TypeParamName,
    /// <summary>In cref="…".</summary>
    Reference);

  /// <summary>XMLDoc-Stelle am Cursor.</summary>
  TXmlDocSite = record
    Place: TXmlDocPlace;
    /// <summary>Tag, in dem das Attribut steht, klein ("param", "exception"); '' bei Tag und Closing.</summary>
    Element: string;
    /// <summary>Das Wort bis zum Cursor, bei Reference hinter dem letzten Punkt.</summary>
    Prefix: string;
    /// <summary>Reference: Namen vor dem letzten Punkt ("System", "SysUtils"); nil ohne Punkt.</summary>
    Qualifier: TArray<string>;
    /// <summary>Reference: Anfang des Verweises und Stelle des letzten Punkts (nur mit Qualifier).</summary>
    ChainStart: TTextPosition;
    DotPos: TTextPosition;
    /// <summary>Anfang des Worts am Cursor.</summary>
    WordStart: TTextPosition;
    /// <summary>Spalte (ab 0) des "&lt;" bei Tag und Closing, des öffnenden Anführungszeichens sonst.</summary>
    Mark: Integer;
    /// <summary>Tag und Closing: Hinter dem Wort steht schon "&gt;", "/" oder ein Attribut; dann nur der Name.
    /// </summary>
    NameOnly: Boolean;
    /// <summary>Erste und letzte Zeile des ///-Blocks.</summary>
    FirstLine: Integer;
    LastLine: Integer;
  end;

  TCompletionXmlDocs = class
  public
    /// <summary>Steht APosition in ALines an einer der Stellen? Nur aus dem Text der Zeilen; ob die Zeile wirklich
    /// ein Zeilenkommentar ist, prüft die Überladung mit der Anfrage.</summary>
    class function SiteAt(const ALines: TArray<string>; const APosition: TTextPosition;
      out ASite: TXmlDocSite): Boolean; overload; static;
    /// <summary>Wie oben an der Position von ARequest; mit Baum muss das Token dort ein ///-Kommentar sein.
    /// </summary>
    class function SiteAt(ARequest: TCompletionRequest; out ASite: TXmlDocSite): Boolean; overload; static;
    /// <summary>Einträge für ASite, gefiltert mit dem Wort am Cursor; ASnippets: snippetSupport des Clients.
    /// Leer, wo nichts passt.</summary>
    class function Items(ARequest: TCompletionRequest; const ASite: TXmlDocSite;
      ASnippets: Boolean): TCompletionItems; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Editing.DocComments,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.Lists;

type
  /// <summary>Was beim Übernehmen eines Tags entsteht.</summary>
  TXmlDocTagForm = (
    /// <summary>"&lt;X&gt;|&lt;/X&gt;".</summary>
    Pair,
    /// <summary>"&lt;X name="|"&gt;&lt;/X&gt;".</summary>
    NamedPair,
    /// <summary>"&lt;X cref="|"&gt;&lt;/X&gt;".</summary>
    ReferencePair,
    /// <summary>"&lt;X name="|"/&gt;".</summary>
    NamedEmpty,
    /// <summary>"&lt;X cref="|"/&gt;".</summary>
    ReferenceEmpty,
    /// <summary>"&lt;X/&gt;".</summary>
    Empty);

  TXmlDocTag = record
    Name: string;
    Form: TXmlDocTagForm;
    /// <summary>Steht in einem Block nur einmal.</summary>
    Once: Boolean;
  end;

  /// <summary>Deklaration unter dem Block.</summary>
  TXmlDocTarget = record
    /// <summary>Unter dem Block (und seinen Attributen) steht eine nicht leere Zeile.</summary>
    Known: Boolean;
    Routine: Boolean;
    HasResult: Boolean;
    Params: TArray<string>;
    TypeParams: TArray<string>;
  end;

const
  cDetail = 'XMLDoc';
  /// <summary>Die Tags in der Reihenfolge der Liste; alle wertet der Tooltip von dpcc aus
  /// (dpcc.Common.Pascal.XmlDoc).</summary>
  cTags: array[0..15] of TXmlDocTag = (
    (Name: 'summary'; Form: TXmlDocTagForm.Pair; Once: True),
    (Name: 'param'; Form: TXmlDocTagForm.NamedPair; Once: False),
    (Name: 'returns'; Form: TXmlDocTagForm.Pair; Once: True),
    (Name: 'remarks'; Form: TXmlDocTagForm.Pair; Once: True),
    (Name: 'exception'; Form: TXmlDocTagForm.ReferencePair; Once: False),
    (Name: 'typeparam'; Form: TXmlDocTagForm.NamedPair; Once: False),
    (Name: 'value'; Form: TXmlDocTagForm.Pair; Once: True),
    (Name: 'see'; Form: TXmlDocTagForm.ReferenceEmpty; Once: False),
    (Name: 'seealso'; Form: TXmlDocTagForm.ReferenceEmpty; Once: False),
    (Name: 'paramref'; Form: TXmlDocTagForm.NamedEmpty; Once: False),
    (Name: 'c'; Form: TXmlDocTagForm.Pair; Once: False),
    (Name: 'code'; Form: TXmlDocTagForm.Pair; Once: False),
    (Name: 'para'; Form: TXmlDocTagForm.Pair; Once: False),
    (Name: 'example'; Form: TXmlDocTagForm.Pair; Once: False),
    (Name: 'typeparamref'; Form: TXmlDocTagForm.NamedEmpty; Once: False),
    (Name: 'inheritdoc'; Form: TXmlDocTagForm.Empty; Once: True));

function IsDocLine(const ALine: string): Boolean;
begin
  Result := StartsStr('///', TrimLeft(ALine));
end;

function IsAttributeLine(const ALine: string): Boolean;
begin
  Result := StartsStr('[', Trim(ALine)) and EndsStr(']', Trim(ALine));
end;

/// <summary>Zeichen eines Namens (Tag, Attribut, Bezeichner).</summary>
function IsNameChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) or (Ord(AChar) > 127);
end;

function IsBlank(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, [' ', #9]);
end;

/// <summary>Letztes Token, das vor APosition beginnt (binäre Suche); -1 ohne.</summary>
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

/// <summary>Steht APosition in einem Zeilenkommentar "///", der in ihrer Zeile beginnt? Ohne Baum True (dann
/// entscheidet die Zeile allein).</summary>
function InDocComment(ATree: TSyntaxTree; const APosition: TTextPosition): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mLast: Integer;
begin
  if ATree = nil then
  begin
    Exit(True);
  end;
  mTokens := ATree.Tokens;
  mLast := LastTokenBefore(mTokens, APosition);
  Result := (mLast >= 0) and (mTokens[mLast].Kind = TPascalTokenKind.Comment) and
    StartsStr('///', mTokens[mLast].Text) and (mTokens[mLast].StartPos.Line = APosition.Line);
end;

/// <summary>Folgt in AText ab AFrom (ab 1, nach Leerraum) ein Attribut "name="?</summary>
function AttributeFollows(const AText: string; AFrom: Integer): Boolean;
var
  mIndex, mStart: Integer;
begin
  mIndex := AFrom;
  while (mIndex <= Length(AText)) and IsBlank(AText[mIndex]) do
  begin
    Inc(mIndex);
  end;
  mStart := mIndex;
  while (mIndex <= Length(AText)) and IsNameChar(AText[mIndex]) do
  begin
    Inc(mIndex);
  end;
  Result := (mIndex > mStart) and (mIndex <= Length(AText)) and (AText[mIndex] = '=');
end;

/// <summary>Attribut und Tag zum öffnenden Anführungszeichen an AQuote (ab 1) in ABefore, etwa ' name="' in
/// "&lt;param name=""; False, wenn davor kein "=" mit Attributnamen in einem offenen Tag steht.</summary>
function AttributeAt(const ABefore: string; AQuote: Integer; out AAttribute, AElement: string): Boolean;
var
  mIndex, mStop, mOpen: Integer;
begin
  AAttribute := '';
  AElement := '';
  Result := False;
  mIndex := AQuote - 1;
  while (mIndex > 0) and IsBlank(ABefore[mIndex]) do
  begin
    Dec(mIndex);
  end;
  if (mIndex = 0) or (ABefore[mIndex] <> '=') then
  begin
    Exit;
  end;
  Dec(mIndex);
  while (mIndex > 0) and IsBlank(ABefore[mIndex]) do
  begin
    Dec(mIndex);
  end;
  mStop := mIndex;
  while (mIndex > 0) and IsNameChar(ABefore[mIndex]) do
  begin
    Dec(mIndex);
  end;
  // Vor dem Attributnamen steht Leerraum, davor das offene Tag: das letzte "<" ohne ">" dazwischen.
  if (mIndex = mStop) or (mIndex = 0) or not IsBlank(ABefore[mIndex]) then
  begin
    Exit;
  end;
  AAttribute := LowerCase(Copy(ABefore, mIndex + 1, mStop - mIndex));
  mOpen := mIndex;
  while (mOpen > 0) and not CharInSet(ABefore[mOpen], ['<', '>']) do
  begin
    Dec(mOpen);
  end;
  if (mOpen = 0) or (ABefore[mOpen] <> '<') then
  begin
    Exit;
  end;
  mStop := mOpen + 1;
  while (mStop <= mIndex) and IsNameChar(ABefore[mStop]) do
  begin
    Inc(mStop);
  end;
  AElement := LowerCase(Copy(ABefore, mOpen + 1, mStop - mOpen - 1));
  Result := (AElement <> '') and (mStop <= mIndex) and IsBlank(ABefore[mStop]);
end;

/// <summary>Typparameter eines generischen Typs in der Zeile ALine ("TCache&lt;TKey; TValue: class&gt; = class");
/// nil ohne.</summary>
function TypeHeadParams(const ALine: string): TArray<string>;
var
  mText, mInner, mGroup, mNames, mName: string;
  mLess, mGreater, mEqual: Integer;
begin
  Result := nil;
  mText := Trim(ALine);
  mEqual := Pos('=', mText);
  mLess := Pos('<', mText);
  if (mEqual = 0) or (mLess = 0) or (mLess > mEqual) then
  begin
    Exit;
  end;
  mGreater := LastDelimiter('>', Copy(mText, 1, mEqual - 1));
  if mGreater < mLess then
  begin
    Exit;
  end;
  // Gruppen trennt ";", in einer Gruppe stehen die Namen vor dem ":" des Constraints.
  mInner := Copy(mText, mLess + 1, mGreater - mLess - 1);
  for mGroup in mInner.Split([';']) do
  begin
    mNames := Copy(mGroup, 1, Pos(':', mGroup + ':') - 1);
    for mName in mNames.Split([',']) do
    begin
      if IsValidIdent(Trim(mName)) then
      begin
        Result := Result + [Trim(mName)];
      end;
    end;
  end;
end;

/// <summary>Die Deklaration unter dem Block, der in Zeile ALastLine endet.</summary>
function TargetOf(const ALines: TArray<string>; ALastLine: Integer): TXmlDocTarget;
var
  mLine: Integer;
  mSignature: TDocSignature;
begin
  Result := Default(TXmlDocTarget);
  mLine := ALastLine + 1;
  while (mLine <= High(ALines)) and IsAttributeLine(ALines[mLine]) do
  begin
    Inc(mLine);
  end;
  if (mLine > High(ALines)) or (Trim(ALines[mLine]) = '') then
  begin
    Exit;
  end;
  Result.Known := True;
  mSignature := TDocComments.Signature(ALines, mLine);
  Result.Routine := mSignature.IsRoutine;
  Result.HasResult := mSignature.HasResult;
  Result.Params := mSignature.Params;
  Result.TypeParams := mSignature.TypeParams;
  if not Result.Routine then
  begin
    Result.TypeParams := TypeHeadParams(ALines[mLine]);
  end;
end;

/// <summary>Werte von name="…" in den Tags AElement des Blocks, ohne den an der Stelle ASite (sein eigenes
/// Attribut).</summary>
function DocumentedNames(const ALines: TArray<string>; const ASite: TXmlDocSite;
  const AElement: string): TArray<string>;
var
  mLine, mAt, mQuote, mClose: Integer;
  mText, mLower, mMarker: string;
begin
  Result := nil;
  mMarker := '<' + AElement + ' ';
  for mLine := ASite.FirstLine to ASite.LastLine do
  begin
    mText := ALines[mLine];
    mLower := LowerCase(mText);
    mAt := Pos(mMarker, mLower);
    while mAt > 0 do
    begin
      mQuote := PosEx('name="', mLower, mAt);
      mClose := PosEx('>', mLower, mAt);
      if (mQuote > 0) and ((mClose = 0) or (mQuote < mClose)) then
      begin
        // Stelle (ab 1) des Anführungszeichens.
        mQuote := mQuote + Length('name="') - 1;
        mClose := PosEx('"', mText, mQuote + 1);
        if not ((mLine = ASite.WordStart.Line) and (mQuote - 1 = ASite.Mark)) and (mClose > mQuote + 1) then
        begin
          Result := Result + [Trim(Copy(mText, mQuote + 1, mClose - mQuote - 1))];
        end;
      end;
      mAt := PosEx(mMarker, mLower, mAt + 1);
    end;
  end;
end;

/// <summary>Steht das Tag AName im Block, außer am Cursor?</summary>
function HasTag(const ALines: TArray<string>; const ASite: TXmlDocSite; const AName: string): Boolean;
var
  mLine, mAt, mNext: Integer;
  mLower: string;
begin
  Result := False;
  for mLine := ASite.FirstLine to ASite.LastLine do
  begin
    mLower := LowerCase(ALines[mLine]);
    mAt := Pos('<' + AName, mLower);
    while mAt > 0 do
    begin
      mNext := mAt + Length(AName) + 1;
      if not ((mLine = ASite.WordStart.Line) and (mAt - 1 = ASite.Mark)) and
        ((mNext > Length(mLower)) or CharInSet(mLower[mNext], ['>', '/', ' ', #9])) then
      begin
        Exit(True);
      end;
      mAt := PosEx('<' + AName, mLower, mAt + 1);
    end;
  end;
end;

/// <summary>Offene Tags des Blocks vor dem "&lt;/" am Cursor, das innerste zuerst; jedes einmal.</summary>
function OpenTags(const ALines: TArray<string>; const ASite: TXmlDocSite): TArray<string>;
var
  mText, mPart, mName: string;
  mLine, mIndex, mStart, mStop, mEnd, mFound: Integer;
  mClosing: Boolean;
  mStack: TArray<string>;
begin
  // Text des Blocks bis vor das "</" am Cursor, je Zeile ohne "///".
  mText := '';
  for mLine := ASite.FirstLine to ASite.WordStart.Line do
  begin
    mPart := ALines[mLine];
    if mLine = ASite.WordStart.Line then
    begin
      mPart := Copy(mPart, 1, ASite.Mark);
    end;
    mText := mText + Copy(mPart, Pos('///', mPart) + 3, MaxInt) + ' ';
  end;
  mStack := nil;
  mIndex := 1;
  while mIndex <= Length(mText) do
  begin
    if mText[mIndex] <> '<' then
    begin
      Inc(mIndex);
      Continue;
    end;
    if Copy(mText, mIndex, 4) = '<!--' then
    begin
      mEnd := PosEx('-->', mText, mIndex + 4);
      if mEnd = 0 then
      begin
        Break;
      end;
      mIndex := mEnd + 3;
      Continue;
    end;
    mClosing := (mIndex < Length(mText)) and (mText[mIndex + 1] = '/');
    mStart := mIndex + 1 + Ord(mClosing);
    mStop := mStart;
    while (mStop <= Length(mText)) and IsNameChar(mText[mStop]) do
    begin
      Inc(mStop);
    end;
    mName := Copy(mText, mStart, mStop - mStart);
    if mName = '' then
    begin
      // "<" im Fließtext ("a < b").
      Inc(mIndex);
      Continue;
    end;
    mEnd := PosEx('>', mText, mStop);
    if mClosing then
    begin
      // Bis zum passenden offenen Tag schließen; ohne passendes bleibt der Stapel.
      mFound := High(mStack);
      while (mFound >= 0) and not SameText(mStack[mFound], mName) do
      begin
        Dec(mFound);
      end;
      if mFound >= 0 then
      begin
        SetLength(mStack, mFound);
      end;
    end
    else if (mEnd > 0) and (mText[mEnd - 1] <> '/') then
    begin
      mStack := mStack + [mName];
    end;
    if mEnd = 0 then
    begin
      Break;
    end;
    mIndex := mEnd + 1;
  end;
  Result := nil;
  for mIndex := High(mStack) downto 0 do
  begin
    if IndexText(mStack[mIndex], Result) < 0 then
    begin
      Result := Result + [mStack[mIndex]];
    end;
  end;
end;

function NewItem(const AName: string; AKind: Integer): TCompletionItem;
begin
  Result := Default(TCompletionItem);
  Result.Name := AName;
  Result.Kind := AKind;
  Result.Detail := cDetail;
end;

/// <summary>Einfügetext des Tags ATag hinter "&lt;", AName als Wert von name="…" ('' = offen). Mit ASnippets
/// Platzhalter: $1 im leeren Attribut eines Paars, $0 zwischen den Tags bzw. im Attribut eines leeren Tags.
/// </summary>
function TagText(const ATag: TXmlDocTag; const AName: string; ASnippets: Boolean): string;
var
  mValue, mBody: string;
begin
  mBody := '';
  mValue := AName;
  if ASnippets then
  begin
    mBody := '$0';
    if (mValue = '') and (ATag.Form in [TXmlDocTagForm.NamedPair, TXmlDocTagForm.ReferencePair]) then
    begin
      mValue := '$1';
    end
    else if mValue = '' then
    begin
      mValue := '$0';
    end;
  end;
  case ATag.Form of
    TXmlDocTagForm.Pair:
      Result := Format('%s>%s</%s>', [ATag.Name, mBody, ATag.Name]);
    TXmlDocTagForm.NamedPair:
      Result := Format('%s name="%s">%s</%s>', [ATag.Name, mValue, mBody, ATag.Name]);
    TXmlDocTagForm.ReferencePair:
      Result := Format('%s cref="%s">%s</%s>', [ATag.Name, mValue, mBody, ATag.Name]);
    TXmlDocTagForm.NamedEmpty:
      Result := Format('%s name="%s"/>', [ATag.Name, mValue]);
    TXmlDocTagForm.ReferenceEmpty:
      Result := Format('%s cref="%s"/>', [ATag.Name, mValue]);
  else
    Result := ATag.Name + '/>';
  end;
end;

/// <summary>Eintrag für das Tag ATag; mit AName ('param name="Kunde"') schon mit dem Namen.</summary>
function TagItem(const ATag: TXmlDocTag; const AName: string; const ASite: TXmlDocSite;
  ASnippets: Boolean): TCompletionItem;
begin
  if AName = '' then
  begin
    Result := NewItem(ATag.Name, cKindKeyword);
  end
  else
  begin
    Result := NewItem(Format('%s name="%s"', [ATag.Name, AName]), cKindKeyword);
  end;
  // Vor "&gt;", "/" oder einem Attribut nur der Name (das label).
  if ASite.NameOnly then
  begin
    Exit;
  end;
  Result.InsertText := TagText(ATag, AName, ASnippets);
  Result.Snippet := ASnippets and (Pos('$', Result.InsertText) > 0);
end;

/// <summary>AItems, die zu APrefix passen, mit Ordinal ab 1 in dieser Folge.</summary>
function Ranked(const AItems: TArray<TCompletionItem>; const APrefix: string;
  AMatching: TCompletionMatching): TArray<TCompletionItem>;
var
  mItem: TCompletionItem;
begin
  Result := nil;
  for mItem in AItems do
  begin
    if MatchScore(mItem.Name, APrefix, AMatching) <> TFuzzyMatch.cNoMatch then
    begin
      Result := Result + [mItem];
      Result[High(Result)].Ordinal := Length(Result);
    end;
  end;
end;

function TagItems(ARequest: TCompletionRequest; const ASite: TXmlDocSite;
  ASnippets: Boolean): TArray<TCompletionItem>;
var
  mLines, mNames, mDone: TArray<string>;
  mTarget: TXmlDocTarget;
  mFront, mBack: TArray<TCompletionItem>;
  mTag: TXmlDocTag;
  mName: string;
  mBehind: Boolean;
begin
  mLines := ARequest.Lines;
  mTarget := TargetOf(mLines, ASite.LastLine);
  mFront := nil;
  mBack := nil;
  for mTag in cTags do
  begin
    mBehind := mTag.Once and HasTag(mLines, ASite, mTag.Name);
    if (mTag.Name = 'param') or (mTag.Name = 'typeparam') then
    begin
      // Je noch nicht dokumentiertem Namen ein Eintrag; das allgemeine Tag nur ohne bekannte Deklaration vorn.
      if mTag.Name = 'param' then
      begin
        mNames := mTarget.Params;
      end
      else
      begin
        mNames := mTarget.TypeParams;
      end;
      mDone := DocumentedNames(mLines, ASite, mTag.Name);
      for mName in mNames do
      begin
        if IndexText(mName, mDone) < 0 then
        begin
          mFront := mFront + [TagItem(mTag, mName, ASite, ASnippets)];
        end;
      end;
      mBehind := mTarget.Known;
    end
    else if mTag.Name = 'returns' then
    begin
      mBehind := mBehind or (mTarget.Known and not mTarget.HasResult);
    end;
    if mBehind then
    begin
      mBack := mBack + [TagItem(mTag, '', ASite, ASnippets)];
    end
    else
    begin
      mFront := mFront + [TagItem(mTag, '', ASite, ASnippets)];
    end;
  end;
  Result := Ranked(mFront + mBack, ASite.Prefix, ARequest.Matching);
end;

function ClosingItems(ARequest: TCompletionRequest; const ASite: TXmlDocSite): TArray<TCompletionItem>;
var
  mItems: TArray<TCompletionItem>;
  mItem: TCompletionItem;
  mName: string;
begin
  mItems := nil;
  for mName in OpenTags(ARequest.Lines, ASite) do
  begin
    mItem := NewItem(mName, cKindKeyword);
    if not ASite.NameOnly then
    begin
      mItem.InsertText := mName + '>';
    end;
    mItems := mItems + [mItem];
  end;
  Result := Ranked(mItems, ASite.Prefix, ARequest.Matching);
end;

/// <summary>Parameter bzw. Typparameter für name="…"; bei param und typeparam die noch nicht dokumentierten zuerst.
/// </summary>
function NameItems(ARequest: TCompletionRequest; const ASite: TXmlDocSite): TArray<TCompletionItem>;
var
  mLines, mNames, mDone, mOrdered: TArray<string>;
  mTarget: TXmlDocTarget;
  mItems: TArray<TCompletionItem>;
  mName: string;
begin
  mLines := ARequest.Lines;
  mTarget := TargetOf(mLines, ASite.LastLine);
  if ASite.Place = TXmlDocPlace.ParamName then
  begin
    mNames := mTarget.Params;
  end
  else
  begin
    mNames := mTarget.TypeParams;
  end;
  mOrdered := mNames;
  if (ASite.Element = 'param') or (ASite.Element = 'typeparam') then
  begin
    mDone := DocumentedNames(mLines, ASite, ASite.Element);
    mOrdered := nil;
    for mName in mNames do
    begin
      if IndexText(mName, mDone) < 0 then
      begin
        mOrdered := mOrdered + [mName];
      end;
    end;
    for mName in mNames do
    begin
      if IndexText(mName, mDone) >= 0 then
      begin
        mOrdered := mOrdered + [mName];
      end;
    end;
  end;
  mItems := nil;
  for mName in mOrdered do
  begin
    mItems := mItems + [NewItem(mName, cKindVariable)];
  end;
  Result := Ranked(mItems, ASite.Prefix, ARequest.Matching);
end;

/// <summary>Eintrag der allgemeinen Liste als Verweis: ohne uses-Ergänzung, Klammern, Platzhalter und Aktion.
/// </summary>
function AsReference(const AItem: TCompletionItem): TCompletionItem;
begin
  Result := AItem;
  Result.AdditionalEdits := nil;
  Result.HasParameters := False;
  Result.HasTextEdit := False;
  Result.Action := '';
  Result.Command := '';
  Result.SameNameInsert := '';
  if Result.Snippet then
  begin
    Result.InsertText := '';
    Result.Snippet := False;
  end;
end;

/// <summary>cref="…": die allgemeine Liste an der Stelle des Verweises, bei exception die Exception-Klassen vorn.
/// </summary>
function ReferenceItems(ARequest: TCompletionRequest; const ASite: TXmlDocSite): TCompletionItems;
var
  mContext: TCompletionContext;
  mFirst, mAll: TCompletionItems;
  mSeen: TDictionary<string, Boolean>;
  mItem: TCompletionItem;
begin
  Result := Default(TCompletionItems);
  if (ARequest.Tree = nil) or (ARequest.Resolver = nil) then
  begin
    Exit;
  end;
  mContext := Default(TCompletionContext);
  mContext.Prefix := ASite.Prefix;
  if Length(ASite.Qualifier) > 0 then
  begin
    // "System.SysUtils.|" bzw. "TKunde.|" wie nach einem Punkt im Code.
    mContext.Kind := TCompletionContextKind.Member;
    mContext.Names := ASite.Qualifier;
    mContext.Offset := ARequest.OffsetAt(ASite.DotPos);
    mContext.ChainStart := ASite.ChainStart;
    mContext.DotPos := ASite.DotPos;
  end
  else
  begin
    mContext.Kind := TCompletionContextKind.Scope;
    mContext.Offset := ARequest.OffsetAt(ASite.WordStart);
  end;
  mFirst := Default(TCompletionItems);
  if (ASite.Element = 'exception') and (mContext.Kind = TCompletionContextKind.Scope) and
    ARequest.Settings.ExceptionClasses then
  begin
    // Wie nach "raise ", aber ohne Übernahme mit Create: kein Token davor.
    mContext.Exceptions := True;
    mContext.ExceptionToken := -1;
    mContext.Filter := TCompletionFilter.Types;
    mFirst := TCompletionLists.CollectAt(ARequest, mContext);
    mContext.Exceptions := False;
    mContext.Filter := TCompletionFilter.Any;
  end;
  mAll := TCompletionLists.CollectAt(ARequest, mContext);
  Result.Incomplete := mFirst.Incomplete or mAll.Incomplete;
  mSeen := TDictionary<string, Boolean>.Create;
  try
    for mItem in mFirst.Items do
    begin
      if mItem.Kind <> cKindKeyword then
      begin
        mSeen.AddOrSetValue(LowerCase(mItem.Name), True);
        Result.Items := Result.Items + [AsReference(mItem)];
        Result.Items[High(Result.Items)].Ordinal := Length(Result.Items);
      end;
    end;
    for mItem in mAll.Items do
    begin
      if (mItem.Kind <> cKindKeyword) and not mSeen.ContainsKey(LowerCase(mItem.Name)) then
      begin
        Result.Items := Result.Items + [AsReference(mItem)];
        Result.Items[High(Result.Items)].Ordinal := 0;
      end;
    end;
  finally
    mSeen.Free;
  end;
end;

{ TCompletionXmlDocs }

class function TCompletionXmlDocs.SiteAt(const ALines: TArray<string>; const APosition: TTextPosition;
  out ASite: TXmlDocSite): Boolean;
var
  mLine, mBefore, mWord, mAttribute, mChain, mPart: string;
  mStart, mDot, mIndex: Integer;
begin
  ASite := Default(TXmlDocSite);
  Result := False;
  if (APosition.Line < 0) or (APosition.Line > High(ALines)) then
  begin
    Exit;
  end;
  mLine := ALines[APosition.Line];
  // Hinter den drei Schrägstrichen, nicht hinter dem Zeilenende.
  if not IsDocLine(mLine) or (APosition.Character < Pos('///', mLine) + 2) or
    (APosition.Character > Length(mLine)) then
  begin
    Exit;
  end;
  mBefore := Copy(mLine, 1, APosition.Character);
  // Wort am Cursor, bei Verweisen mit Punkten; mStart: Zeichen davor (ab 1).
  mStart := Length(mBefore);
  while (mStart > 0) and (IsNameChar(mBefore[mStart]) or (mBefore[mStart] = '.')) do
  begin
    Dec(mStart);
  end;
  if mStart = 0 then
  begin
    Exit;
  end;
  mWord := Copy(mBefore, mStart + 1, MaxInt);
  ASite.Prefix := mWord;
  ASite.WordStart := TTextPosition.Create(APosition.Line, mStart);
  ASite.Mark := mStart - 1;
  if mBefore[mStart] = '"' then
  begin
    if not AttributeAt(mBefore, mStart, mAttribute, ASite.Element) then
    begin
      Exit;
    end;
    if mAttribute = 'cref' then
    begin
      ASite.Place := TXmlDocPlace.Reference;
    end
    else if (mAttribute = 'name') and MatchText(ASite.Element, ['param', 'paramref']) then
    begin
      ASite.Place := TXmlDocPlace.ParamName;
    end
    else if (mAttribute = 'name') and MatchText(ASite.Element, ['typeparam', 'typeparamref']) then
    begin
      ASite.Place := TXmlDocPlace.TypeParamName;
    end
    else
    begin
      Exit;
    end;
    mDot := LastDelimiter('.', mWord);
    if (mDot > 0) and (ASite.Place <> TXmlDocPlace.Reference) then
    begin
      Exit;
    end;
    if mDot > 0 then
    begin
      mChain := Copy(mWord, 1, mDot - 1);
      ASite.Qualifier := mChain.Split(['.']);
      for mPart in ASite.Qualifier do
      begin
        if mPart = '' then
        begin
          Exit;
        end;
      end;
      ASite.ChainStart := ASite.WordStart;
      ASite.DotPos := TTextPosition.Create(APosition.Line, mStart + mDot - 1);
      ASite.WordStart := TTextPosition.Create(APosition.Line, mStart + mDot);
      ASite.Prefix := Copy(mWord, mDot + 1, MaxInt);
    end;
  end
  else if (Pos('.', mWord) > 0) or ((mWord <> '') and not CharInSet(mWord[1], ['A'..'Z', 'a'..'z'])) then
  begin
    Exit;
  end
  else if mBefore[mStart] = '<' then
  begin
    ASite.Place := TXmlDocPlace.Tag;
  end
  else if (mBefore[mStart] = '/') and (mStart > 1) and (mBefore[mStart - 1] = '<') then
  begin
    ASite.Place := TXmlDocPlace.Closing;
    ASite.Mark := mStart - 2;
  end
  else
  begin
    Exit;
  end;
  // Was hinter dem Wort steht: ">" bzw. "/" oder (nur bei Tag) ein Attribut.
  mIndex := APosition.Character + 1;
  while (mIndex <= Length(mLine)) and IsNameChar(mLine[mIndex]) do
  begin
    Inc(mIndex);
  end;
  if ASite.Place = TXmlDocPlace.Tag then
  begin
    ASite.NameOnly := ((mIndex <= Length(mLine)) and CharInSet(mLine[mIndex], ['>', '/'])) or
      ((mIndex <= Length(mLine)) and IsBlank(mLine[mIndex]) and AttributeFollows(mLine, mIndex));
  end
  else if ASite.Place = TXmlDocPlace.Closing then
  begin
    ASite.NameOnly := (mIndex <= Length(mLine)) and (mLine[mIndex] = '>');
  end;
  ASite.FirstLine := APosition.Line;
  while (ASite.FirstLine > 0) and IsDocLine(ALines[ASite.FirstLine - 1]) do
  begin
    Dec(ASite.FirstLine);
  end;
  ASite.LastLine := APosition.Line;
  while (ASite.LastLine < High(ALines)) and IsDocLine(ALines[ASite.LastLine + 1]) do
  begin
    Inc(ASite.LastLine);
  end;
  Result := True;
end;

class function TCompletionXmlDocs.SiteAt(ARequest: TCompletionRequest; out ASite: TXmlDocSite): Boolean;
begin
  ASite := Default(TXmlDocSite);
  Result := InDocComment(ARequest.Tree, ARequest.Position) and SiteAt(ARequest.Lines, ARequest.Position, ASite);
end;

class function TCompletionXmlDocs.Items(ARequest: TCompletionRequest; const ASite: TXmlDocSite;
  ASnippets: Boolean): TCompletionItems;
begin
  Result := Default(TCompletionItems);
  case ASite.Place of
    TXmlDocPlace.Tag:
      Result.Items := TagItems(ARequest, ASite, ASnippets);
    TXmlDocPlace.Closing:
      Result.Items := ClosingItems(ARequest, ASite);
    TXmlDocPlace.ParamName, TXmlDocPlace.TypeParamName:
      Result.Items := NameItems(ARequest, ASite);
    TXmlDocPlace.Reference:
      Result := ReferenceItems(ARequest, ASite);
  end;
end;

end.
