unit Shell.LspServer.RadStudio.Dialect.Completion;

// Teil von Shell.LspServer.RadStudio.Dialect: die Einträge der Vervollständigung für die IDE. Je Eintrag des
// Servers kind, detail und DCC_Flags aus den Symbolen des Index (TRadCompletionBuilder, Überladungen einzeln),
// uses-Einträge an einer Einfügestelle im Leerraum (TRadUsesGaps, S1), reine Wort-Ersetzungen als insertText und
// Namen von Direktiven (S9), Units hinter einem Namensraum (S3) und Schlüsselwörter (TRadCompletionItems).
// Eigenständig, weil es eine Antwort des Servers ohne Zustand des Übersetzers umformt: Text des Dokuments und
// Zugriff auf den Index kommen als Parameter herein. TRadStudioDialect.CompletionAnswer setzt daraus die Liste
// zusammen; TRadUnitSymbols und TRadTypeLookup sind dort als Alias sichtbar.

interface

uses
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Index.Contract,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract;

const
  // Arten des Servers (LSP), die eigens übersetzt werden.
  cServerKindField = 5;
  cServerKindVariable = 6;
  cServerKindModule = 9;
  cServerKindKeyword = 14;

type
  /// <summary>Symbole der Unit, die in AFileName steht (wie TUnitIndex.Symbols); False, wenn der Index die Datei
  /// nicht kennt. Das Feld wird nur gelesen.</summary>
  TRadUnitSymbols = reference to function(const AFileName: string; out ASymbols: TArray<TIndexSymbol>): Boolean;
  /// <summary>Deklaration des Typs ATypeName auf Unit-Ebene (irgendeine Unit des Index); False ohne Treffer.
  /// </summary>
  TRadTypeLookup = reference to function(const ATypeName: string; out ASymbol: TIndexSymbol): Boolean;

  /// <summary>Einzelne Schritte von TRadStudioDialect.CompletionAnswer an den Einträgen des Servers; die
  /// Beschreibung steht je Routine im implementation-Teil.</summary>
  TRadCompletionItems = class
  public
    class function NeedsEdits(AItem: TJSONObject; ANameEdit: Boolean): Boolean; static;
    class function IsUnavailable(AItem: TJSONObject): Boolean; static;
    class procedure AddUsesEdit(ARadItem, AServer: TJSONObject; const AUnit: string); static;
    class function QualifierAt(const AText: string; ALine, ACharacter: Integer): string; static;
    class procedure KeepRestAfterQualifier(const AQualifier: string; ARadItems: TObjectList<TJSONObject>;
      ASources: TList<TJSONObject>); static;
    class function IsWordEdit(AItem: TJSONObject; const AText: string; ALine, ACharacter: Integer;
      out ANewText: string): Boolean; static;
    class function WordEditItem(AServer: TJSONObject; const ANewText: string): TJSONObject; static;
    class function InDirectiveAt(const AText: string; ALine, ACharacter: Integer): Boolean; static;
    class function DirectiveItem(AServer: TJSONObject): TJSONObject; static;
    class procedure SortKeywords(AKeywords: TObjectList<TJSONObject>; ASources: TList<TJSONObject>); static;
  end;

  /// <summary>uses-Einträge einer Antwort an der Einfügestelle im Leerraum (S1): Die IDE fügt additionalTextEdits
  /// eine Spalte zu weit rechts ein; TUsesClauses.AddUnitInGap wählt Stelle und Text so, dass beides gültig ist.
  /// Der Text wird je Antwort einmal zerlegt, die Stelle je Abschnitt einmal bestimmt.</summary>
  TRadUsesGaps = class
  private
    FText: string;
    FLineBreak: string;
    FTokens: TArray<TPascalToken>;
    FTokenized: Boolean;
    // Je Offset des Edits des Kerns: gefunden und der Edit mit #1 statt der Unit.
    FGaps: TDictionary<Integer, TTextEdit>;
    FMissing: TDictionary<Integer, Boolean>;
  public
    constructor Create(const AText: string);
    destructor Destroy; override;
    /// <summary>AItem mit dem uses-Edit im Leerraum (neues Objekt, gehört dem Aufrufer); nil, wenn AItem kein
    /// uses-Eintrag ist oder es keine sichere Stelle gibt. AUnit: die Unit.</summary>
    function Adjust(AItem: TJSONObject; out AUnit: string): TJSONObject;
  end;

  /// <summary>Symbole einer Datei mit Nachschlagen über den Anfang des Namens, für eine Antwort.</summary>
  TRadFileSymbols = class
  private
    FSymbols: TArray<TIndexSymbol>;
    FPositions: TDictionary<Int64, Integer>;
  public
    constructor Create(const ASymbols: TArray<TIndexSymbol>);
    destructor Destroy; override;
    /// <summary>Index des Symbols, dessen Name bei ALine/ACharacter beginnt; -1 ohne.</summary>
    function IndexAt(ALine, ACharacter: Integer): Integer;
    property Symbols: TArray<TIndexSymbol> read FSymbols;
  end;

  /// <summary>Bits des Typs einer Variablen, eines Felds oder einer Property.</summary>
  TRadTypeInfo = record
    /// <summary>0xE0 Klasse (auch class of), 0x60 Record, 0x80000E0 Interface.</summary>
    Bits: Int64;
    /// <summary>Prozedurtyp (Methodenzeiger, Ereignis): kind 23 und 0x20.</summary>
    Procedural: Boolean;
  end;

  /// <summary>Baut die Einträge der IDE zu den Einträgen des Servers; merkt sich Symbole, Typen und gelieferte
  /// Einträge für eine Antwort.</summary>
  TRadCompletionBuilder = class
  private
    FUnitSymbols: TRadUnitSymbols;
    FTypeLookup: TRadTypeLookup;
    FFiles: TObjectDictionary<string, TRadFileSymbols>;
    FTypes: TDictionary<string, TRadTypeInfo>;
    FEmitted: TDictionary<string, Boolean>;
    function FileSymbols(const AFileName: string): TRadFileSymbols;
    function TypeInfoOf(const ATypeName: string; ADepth: Integer): TRadTypeInfo;
    function SymbolItem(const ALabel: string; AFiles: TRadFileSymbols; AIndex: Integer;
      AServer: TJSONObject): TJSONObject;
    function FallbackItem(AServer: TJSONObject; out AKeyword: Boolean): TJSONObject;
    procedure AddSymbol(const ALabel, AFileName: string; AFiles: TRadFileSymbols; AIndex: Integer;
      AServer: TJSONObject; AItems, ASources: TList<TJSONObject>);
  public
    constructor Create(const AUnitSymbols: TRadUnitSymbols; const ATypeLookup: TRadTypeLookup);
    destructor Destroy; override;
    /// <summary>Einträge der IDE zu AServer (mehrere bei Überladungen, keiner bei schon gelieferten) an AItems bzw.
    /// AKeywords; die Listen der Quellen bekommen je Eintrag AServer.</summary>
    procedure Add(AServer: TJSONObject; AItems, ASources, AKeywords, AKeywordSources: TList<TJSONObject>);
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Pascal.Lexer,
  dpcc.Common.Editing.UsesClause,
  Shell.LspServer.RadStudio.Dialect.Syntax,
  Shell.LspServer.RadStudio.Dialect.Symbols;

const
  /// <summary>DCC_Flags einer Unit in der Liste (wie DelphiLSP).</summary>
  cFlagsUnit = $4026;

/// <summary>Braucht der Eintrag mehr als seinen Namen (Änderungen, Vorlage, Befehl)? Mit ANameEdit zählt ein
/// textEdit, das nur label einsetzt, nicht dazu (uses-Klausel: Der Server ersetzt so den ganzen getippten Namen samt
/// Punkten, die IDE übernimmt den Namen selbst).</summary>
class function TRadCompletionItems.NeedsEdits(AItem: TJSONObject; ANameEdit: Boolean): Boolean;
var
  mEdits: TJSONArray;
  mEdit: TJSONValue;
  mText: string;
begin
  mEdit := AItem.GetValue('textEdit');
  if ANameEdit and (mEdit is TJSONObject) and TJSONObject(mEdit).TryGetValue<string>('newText', mText) and
    (mText <> '') and (mText = AItem.GetValue<string>('label', '')) then
  begin
    mEdit := nil;
  end;
  Result := (mEdit <> nil) or (AItem.GetValue('command') <> nil) or
    (AItem.GetValue<Integer>('insertTextFormat', 1) = 2) or
    (AItem.TryGetValue<TJSONArray>('additionalTextEdits', mEdits) and (mEdits.Count > 0));
end;

/// <summary>Deklaration aus einem nicht geltenden Zweig ({$IFDEF}); DelphiLSP zeigt sie nicht.</summary>
class function TRadCompletionItems.IsUnavailable(AItem: TJSONObject): Boolean;
begin
  Result := (AItem.GetValue('data') is TJSONObject) and
    TJSONObject(AItem.GetValue('data')).GetValue<Boolean>('unavailable', False);
end;

/// <summary>Unit eines uses-Edits des Kerns (", X", "," + Umbruch + Einrückung + "X" oder ein neues "uses … X;");
/// '' bei anderer Form.</summary>
function UnitOfUsesEdit(const ANewText: string): string;
var
  mText: string;
  mIndex: Integer;
begin
  Result := '';
  mText := Trim(ANewText);
  if not (mText.StartsWith(',') or mText.StartsWith('uses', True)) then
  begin
    Exit;
  end;
  if mText.EndsWith(';') then
  begin
    mText := TrimRight(Copy(mText, 1, Length(mText) - 1));
  end;
  mIndex := Length(mText);
  while (mIndex > 0) and not CharInSet(mText[mIndex], [',', ' ', #9, #10, #13]) do
  begin
    Dec(mIndex);
  end;
  Result := Copy(mText, mIndex + 1, MaxInt);
  for mIndex := 1 to Length(Result) do
  begin
    if not (CharInSet(Result[mIndex], ['A'..'Z', 'a'..'z', '0'..'9', '_', '.']) or (Ord(Result[mIndex]) > 127)) then
    begin
      Exit('');
    end;
  end;
end;

/// <summary>Eintrag aus einer nicht eingebundenen Unit (#180): genau ein uses-Edit, sonst nur der Name. AUnit
/// ist die Unit, AStart die Stelle des Edits des Kerns.</summary>
function IsUsesImport(AItem: TJSONObject; out AUnit: string; out AStart: TTextPosition): Boolean;
var
  mEdits: TJSONArray;
  mEdit: TJSONObject;
begin
  Result := False;
  AUnit := '';
  if (AItem.GetValue('textEdit') <> nil) or (AItem.GetValue('command') <> nil) or
    (AItem.GetValue<Integer>('insertTextFormat', 1) = 2) or
    not AItem.TryGetValue<TJSONArray>('additionalTextEdits', mEdits) or (mEdits.Count <> 1) or
    not (mEdits.Items[0] is TJSONObject) then
  begin
    Exit;
  end;
  mEdit := TJSONObject(mEdits.Items[0]);
  AUnit := UnitOfUsesEdit(mEdit.GetValue<string>('newText', ''));
  AStart.Line := mEdit.GetValue<Integer>('range.start.line', -1);
  AStart.Character := mEdit.GetValue<Integer>('range.start.character', -1);
  Result := (AUnit <> '') and (AStart.Line >= 0) and (AStart.Character >= 0);
end;

/// <summary>Offset ab 0 der Position ALine/ACharacter in AText; -1, wenn es die Zeile nicht gibt.</summary>
function OffsetOfPosition(const AText: string; ALine, ACharacter: Integer): Integer;
var
  mIndex, mLine: Integer;
begin
  mLine := 0;
  mIndex := 1;
  while (mLine < ALine) and (mIndex <= Length(AText)) do
  begin
    if AText[mIndex] = #10 then
    begin
      Inc(mLine);
    end;
    Inc(mIndex);
  end;
  if mLine < ALine then
  begin
    Exit(-1);
  end;
  Result := mIndex - 1 + ACharacter;
end;

function TextEditJson(const AEdit: TTextEdit): TJSONObject;

  function PositionJson(const APosition: TTextPosition): TJSONObject;
  begin
    Result := TJSONObject.Create;
    Result.AddPair('line', TJSONNumber.Create(APosition.Line));
    Result.AddPair('character', TJSONNumber.Create(APosition.Character));
  end;

var
  mRange: TJSONObject;
begin
  mRange := TJSONObject.Create;
  mRange.AddPair('start', PositionJson(AEdit.Range.StartPos));
  mRange.AddPair('end', PositionJson(AEdit.Range.EndPos));
  Result := TJSONObject.Create;
  Result.AddPair('range', mRange);
  Result.AddPair('newText', AEdit.NewText);
end;

constructor TRadUsesGaps.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  if Pos(#13#10, AText) > 0 then
  begin
    FLineBreak := #13#10;
  end
  else
  begin
    FLineBreak := #10;
  end;
  FGaps := TDictionary<Integer, TTextEdit>.Create;
  FMissing := TDictionary<Integer, Boolean>.Create;
end;

destructor TRadUsesGaps.Destroy;
begin
  FMissing.Free;
  FGaps.Free;
  inherited;
end;

function TRadUsesGaps.Adjust(AItem: TJSONObject; out AUnit: string): TJSONObject;
var
  mStart: TTextPosition;
  mOffset: Integer;
  mEdit: TTextEdit;
  mEdits: TJSONArray;
begin
  Result := nil;
  if (FText = '') or not IsUsesImport(AItem, AUnit, mStart) then
  begin
    Exit;
  end;
  mOffset := OffsetOfPosition(FText, mStart.Line, mStart.Character);
  if (mOffset < 0) or FMissing.ContainsKey(mOffset) then
  begin
    Exit;
  end;
  if not FGaps.TryGetValue(mOffset, mEdit) then
  begin
    if not FTokenized then
    begin
      FTokens := TPascalLexer.Tokenize(FText);
      FTokenized := True;
    end;
    if not TUsesClauses.AddUnitInGap(FTokens, FText, mOffset, #1, FLineBreak, mEdit) then
    begin
      FMissing.Add(mOffset, True);
      Exit;
    end;
    FGaps.Add(mOffset, mEdit);
  end;
  mEdit.NewText := StringReplace(mEdit.NewText, #1, AUnit, []);
  Result := TJSONObject(AItem.Clone);
  Result.RemovePair('additionalTextEdits').Free;
  mEdits := TJSONArray.Create;
  mEdits.AddElement(TextEditJson(mEdit));
  Result.AddPair('additionalTextEdits', mEdits);
end;

/// <summary>Überträgt den uses-Edit von AServer auf den Eintrag der IDE und zeigt hinter dem Namen „+ Unit“ (die IDE
/// stellt detail direkt hinter label).</summary>
class procedure TRadCompletionItems.AddUsesEdit(ARadItem, AServer: TJSONObject; const AUnit: string);
var
  mDetail: string;
begin
  ARadItem.RemovePair('additionalTextEdits').Free;
  ARadItem.AddPair('additionalTextEdits', TJSONArray(AServer.GetValue('additionalTextEdits').Clone));
  mDetail := ARadItem.GetValue<string>('detail', '');
  ARadItem.RemovePair('detail').Free;
  if mDetail = '' then
  begin
    mDetail := '+ ' + AUnit;
  end
  else
  begin
    mDetail := mDetail + ' + ' + AUnit;
  end;
  ARadItem.AddPair('detail', mDetail);
end;

/// <summary>Spalte (ab 0), an der das Wort vor ACharacter in Zeile ALine von AText beginnt (Zeichen eines
/// Bezeichners, wie die IDE es beim Übernehmen ersetzt); ACharacter ohne Wort, -1 ohne diese Stelle.</summary>
function WordStartAt(const AText: string; ALine, ACharacter: Integer): Integer;
var
  mLineStart, mOffset, mIndex: Integer;
begin
  Result := -1;
  if (ALine < 0) or (ACharacter < 0) then
  begin
    Exit;
  end;
  mLineStart := OffsetOfPosition(AText, ALine, 0);
  if mLineStart < 0 then
  begin
    Exit;
  end;
  mOffset := mLineStart + ACharacter;
  if mOffset > Length(AText) then
  begin
    Exit;
  end;
  for mIndex := mLineStart + 1 to mOffset do
  begin
    if CharInSet(AText[mIndex], [#13, #10]) then
    begin
      Exit;
    end;
  end;
  mIndex := mOffset;
  while (mIndex > mLineStart) and TRadSyntax.IsIdentChar(AText[mIndex]) do
  begin
    Dec(mIndex);
  end;
  Result := mIndex - mLineStart;
end;

/// <summary>Getippter Namensraum samt Punkt vor dem Wort am Cursor ("System." in "System.Sy|", "System.Generics." in
/// "System.Generics.|"); '' ohne Punkt davor (S3).</summary>
class function TRadCompletionItems.QualifierAt(const AText: string; ALine, ACharacter: Integer): string;
var
  mLineStart, mWordStart, mIndex: Integer;
begin
  Result := '';
  mWordStart := WordStartAt(AText, ALine, ACharacter);
  if mWordStart <= 0 then
  begin
    Exit;
  end;
  mLineStart := OffsetOfPosition(AText, ALine, 0);
  // Zeichen direkt vor dem Wort.
  mIndex := mLineStart + mWordStart;
  if AText[mIndex] <> '.' then
  begin
    Exit;
  end;
  while (mIndex > mLineStart) and (TRadSyntax.IsIdentChar(AText[mIndex]) or (AText[mIndex] = '.')) do
  begin
    Dec(mIndex);
  end;
  Result := Copy(AText, mIndex + 1, mLineStart + mWordStart - mIndex);
end;

/// <summary>Rest von AUnitName hinter AQualifier, wenn der Name damit beginnt ("SysUtils" für System.SysUtils hinter
/// "System.", "Generics.Collections" für System.Generics.Collections); '' sonst (S3). Nur am Anfang: Ein späterer
/// Namensteil ergäbe mit dem Getippten einen anderen Namen (hinter "System." aus Vendor.System.Utils System.Utils).
/// </summary>
function RestAfterQualifier(const AUnitName, AQualifier: string): string;
begin
  Result := '';
  if (Length(AUnitName) > Length(AQualifier)) and StartsText(AQualifier, AUnitName) then
  begin
    Result := Copy(AUnitName, Length(AQualifier) + 1, MaxInt);
  end;
end;

/// <summary>uses-Klausel hinter einem Namensraum mit Punkt (S3): Die IDE ersetzt beim Übernehmen nur das Wort am
/// Cursor hinter dem Punkt (wie in jeder Liste). Jeder Eintrag heißt deshalb nur wie der Rest hinter dem getippten
/// Namensraum (hinter "System." SysUtils statt System.SysUtils, sonst stünde System.System.SysUtils da). Units, die
/// nicht mit dem Namensraum beginnen, und doppelte Reste fallen weg. ASources läuft mit.</summary>
class procedure TRadCompletionItems.KeepRestAfterQualifier(const AQualifier: string;
  ARadItems: TObjectList<TJSONObject>; ASources: TList<TJSONObject>);
var
  mIndex: Integer;
  mRest: string;
  mSeen: TDictionary<string, Boolean>;
  mItem: TJSONObject;
  mPair: TJSONPair;
begin
  if AQualifier = '' then
  begin
    Exit;
  end;
  mSeen := TDictionary<string, Boolean>.Create;
  try
    mIndex := 0;
    while mIndex < ARadItems.Count do
    begin
      mRest := RestAfterQualifier(ARadItems[mIndex].GetValue<string>('label', ''), AQualifier);
      if (mRest = '') or mSeen.ContainsKey(UpperCase(mRest)) then
      begin
        ARadItems.Delete(mIndex);
        ASources.Delete(mIndex);
        Continue;
      end;
      mSeen.Add(UpperCase(mRest), True);
      // Neues Objekt in derselben Reihenfolge der Felder; das alte gibt die Liste frei.
      mItem := TJSONObject.Create;
      for mPair in ARadItems[mIndex] do
      begin
        if mPair.JsonString.Value = 'label' then
        begin
          mItem.AddPair('label', mRest);
        end
        else
        begin
          mItem.AddPair(mPair.JsonString.Value, TJSONValue(mPair.JsonValue.Clone));
        end;
      end;
      ARadItems[mIndex] := mItem;
      Inc(mIndex);
    end;
  finally
    mSeen.Free;
  end;
end;

/// <summary>Ersetzt das textEdit von AItem nur das Wort am Cursor (ALine/ACharacter) durch einen Text in einer Zeile,
/// ohne weitere Änderung, Vorlage oder Befehl? Dann setzt die IDE mit diesem Text als insertText dasselbe ein (sie
/// ersetzt das Wort am Cursor selbst). ANewText ist der Text. Dateinamen in {$I …}, inherited mit Argumenten,
/// Namensvorschläge, Feldnamen in FieldByName('…') (S9).</summary>
class function TRadCompletionItems.IsWordEdit(AItem: TJSONObject; const AText: string; ALine, ACharacter: Integer;
  out ANewText: string): Boolean;
var
  mEdit: TJSONObject;
  mEdits: TJSONArray;
  mLabel: string;
begin
  Result := False;
  ANewText := '';
  if (AText = '') or (ALine < 0) or (ACharacter < 0) or not (AItem.GetValue('textEdit') is TJSONObject) or
    (AItem.GetValue('command') <> nil) or (AItem.GetValue<Integer>('insertTextFormat', 1) = 2) or
    (AItem.TryGetValue<TJSONArray>('additionalTextEdits', mEdits) and (mEdits.Count > 0)) then
  begin
    Exit;
  end;
  mEdit := TJSONObject(AItem.GetValue('textEdit'));
  if not mEdit.TryGetValue<string>('newText', ANewText) or (ANewText = '') or
    (ANewText.IndexOfAny([#13, #10]) >= 0) then
  begin
    ANewText := '';
    Exit;
  end;
  // Die qualifizierte Variante eines gleichnamigen Symbols ("System.Classes.TList" neben TList aus
  // System.Generics.Collections) bleibt weg: In der IDE stünde sie als zweites "TList" ohne Art des Symbols.
  mLabel := AItem.GetValue<string>('label', '');
  if (mLabel <> '') and not SameText(ANewText, mLabel) and EndsText('.' + mLabel, ANewText) then
  begin
    ANewText := '';
    Exit;
  end;
  Result := (mEdit.GetValue<Integer>('range.start.line', -1) = ALine) and
    (mEdit.GetValue<Integer>('range.end.line', -1) = ALine) and
    (mEdit.GetValue<Integer>('range.end.character', -1) = ACharacter) and
    (mEdit.GetValue<Integer>('range.start.character', -2) = WordStartAt(AText, ALine, ACharacter));
end;

/// <summary>Eintrag der IDE zu einem Eintrag aus IsWordEdit: label wie beim Server, insertText der Text. Name mit
/// Typ (Feld bzw. Variable, Parameter) wie eine lokale Variable (": TStringList;", DCC_Flags 0x13 bzw. 0x3); ohne Typ
/// (Feld bzw. Parameter einer Datenmenge) detail leer. Include-Datei als kind 17 mit dem Ordner als detail. Sonst
/// kind und detail des Servers (inherited: die Klasse).</summary>
class function TRadCompletionItems.WordEditItem(AServer: TJSONObject; const ANewText: string): TJSONObject;
var
  mKind: Integer;
  mDetail: string;
begin
  mKind := AServer.GetValue<Integer>('kind', 1);
  mDetail := AServer.GetValue<string>('detail', '');
  Result := TJSONObject.Create;
  Result.AddPair('label', AServer.GetValue<string>('label', ''));
  if (mKind = cServerKindField) or (mKind = cServerKindVariable) then
  begin
    if mKind = cServerKindField then
    begin
      Result.AddPair('kind', TJSONNumber.Create(cRadKindField));
    end
    else
    begin
      Result.AddPair('kind', TJSONNumber.Create(cRadKindVariable));
    end;
    if mDetail <> '' then
    begin
      Result.AddPair('detail', ': ' + mDetail + ';');
      if mKind = cServerKindField then
      begin
        Result.AddPair('DCC_Flags', TJSONNumber.Create($13));
      end
      else
      begin
        Result.AddPair('DCC_Flags', TJSONNumber.Create($3));
      end;
    end
    else
    begin
      Result.AddPair('detail', '');
    end;
  end
  else if mKind = cServerKindModule then
  begin
    Result.AddPair('kind', TJSONNumber.Create(cRadKindUnit));
    Result.AddPair('detail', mDetail);
  end
  else
  begin
    Result.AddPair('kind', TJSONNumber.Create(mKind));
    Result.AddPair('detail', mDetail);
  end;
  Result.AddPair('insertText', ANewText);
end;

/// <summary>Steht ALine/ACharacter in einer Compilerdirektive ("{$" davor in der Zeile, ohne "}" dazwischen)?
/// </summary>
class function TRadCompletionItems.InDirectiveAt(const AText: string; ALine, ACharacter: Integer): Boolean;
var
  mLineStart, mStart: Integer;
  mBefore: string;
begin
  Result := False;
  mStart := WordStartAt(AText, ALine, ACharacter);
  if mStart < 0 then
  begin
    Exit;
  end;
  mLineStart := OffsetOfPosition(AText, ALine, 0);
  mBefore := Copy(AText, mLineStart + 1, ACharacter);
  mStart := mBefore.LastIndexOf('{$');
  Result := (mStart >= 0) and (mBefore.IndexOf('}', mStart) < 0);
end;

/// <summary>Name einer Compilerdirektive (kind 14 des Servers nach "{$"): kein Schlüsselwort, also auch ohne
/// „Reservierte Wörter anzeigen“ in der Liste, mit der Beschreibung des Servers als detail (S9).</summary>
class function TRadCompletionItems.DirectiveItem(AServer: TJSONObject): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('label', AServer.GetValue<string>('label', ''));
  Result.AddPair('kind', TJSONNumber.Create(cRadKindKeyword));
  Result.AddPair('detail', AServer.GetValue<string>('detail', ''));
  Result.AddPair('DCC_Flags', TJSONNumber.Create(0));
  if AServer.GetValue('insertText') <> nil then
  begin
    Result.AddPair('insertText', AServer.GetValue<string>('insertText', ''));
  end;
end;

/// <summary>Schlüsselwörter alphabetisch wie DelphiLSP (sortText k000 … in dieser Folge); ASources wird
/// mitgetauscht. Die Listen sind kurz (höchstens einige Dutzend Wörter).</summary>
class procedure TRadCompletionItems.SortKeywords(AKeywords: TObjectList<TJSONObject>; ASources: TList<TJSONObject>);
var
  mIndex, mBack: Integer;
begin
  for mIndex := 1 to AKeywords.Count - 1 do
  begin
    mBack := mIndex;
    while (mBack > 0) and (CompareText(AKeywords[mBack - 1].GetValue<string>('label', ''),
      AKeywords[mBack].GetValue<string>('label', '')) > 0) do
    begin
      AKeywords.Exchange(mBack - 1, mBack);
      ASources.Exchange(mBack - 1, mBack);
      Dec(mBack);
    end;
  end;
end;

/// <summary>insertText des Servers (Bezeichner mit &amp;) übernehmen.</summary>
procedure AddInsertText(AServer, ATarget: TJSONObject);
begin
  if AServer.GetValue('insertText') <> nil then
  begin
    ATarget.AddPair('insertText', AServer.GetValue<string>('insertText', ''));
  end;
end;

function PositionKey(ALine, ACharacter: Integer): Int64;
begin
  Result := (Int64(ALine) shl 32) or Int64(Cardinal(ACharacter));
end;

function IsRoutineKind(AKind: TIndexSymbolKind): Boolean;
begin
  Result := AKind in [TIndexSymbolKind.Method, TIndexSymbolKind.Constructor_, TIndexSymbolKind.Routine];
end;

{ TRadFileSymbols }

constructor TRadFileSymbols.Create(const ASymbols: TArray<TIndexSymbol>);
var
  mIndex: Integer;
  mKey: Int64;
begin
  inherited Create;
  FSymbols := ASymbols;
  FPositions := TDictionary<Int64, Integer>.Create;
  for mIndex := 0 to High(FSymbols) do
  begin
    mKey := PositionKey(FSymbols[mIndex].SelectionRange.StartPos.Line,
      FSymbols[mIndex].SelectionRange.StartPos.Character);
    if not FPositions.ContainsKey(mKey) then
    begin
      FPositions.Add(mKey, mIndex);
    end;
  end;
end;

destructor TRadFileSymbols.Destroy;
begin
  FPositions.Free;
  inherited;
end;

function TRadFileSymbols.IndexAt(ALine, ACharacter: Integer): Integer;
begin
  if not FPositions.TryGetValue(PositionKey(ALine, ACharacter), Result) then
  begin
    Result := -1;
  end;
end;

{ TRadCompletionBuilder }

constructor TRadCompletionBuilder.Create(const AUnitSymbols: TRadUnitSymbols; const ATypeLookup: TRadTypeLookup);
begin
  inherited Create;
  FUnitSymbols := AUnitSymbols;
  FTypeLookup := ATypeLookup;
  FFiles := TObjectDictionary<string, TRadFileSymbols>.Create([doOwnsValues]);
  FTypes := TDictionary<string, TRadTypeInfo>.Create;
  FEmitted := TDictionary<string, Boolean>.Create;
end;

destructor TRadCompletionBuilder.Destroy;
begin
  FEmitted.Free;
  FTypes.Free;
  FFiles.Free;
  inherited;
end;

function TRadCompletionBuilder.FileSymbols(const AFileName: string): TRadFileSymbols;
var
  mKey: string;
  mSymbols: TArray<TIndexSymbol>;
  mFound: Boolean;
begin
  mKey := LowerCase(AFileName);
  if FFiles.TryGetValue(mKey, Result) then
  begin
    Exit;
  end;
  Result := nil;
  mSymbols := nil;
  mFound := False;
  if Assigned(FUnitSymbols) then
  begin
    try
      mFound := FUnitSymbols(AFileName, mSymbols);
    except
      // Ohne Symbole bleibt der Eintrag des Servers.
      on Exception do
        mFound := False;
    end;
  end;
  if mFound then
  begin
    Result := TRadFileSymbols.Create(mSymbols);
  end;
  // Auch "unbekannt" merken: jede Datei wird je Antwort einmal gefragt.
  FFiles.AddOrSetValue(mKey, Result);
end;

function TRadCompletionBuilder.TypeInfoOf(const ATypeName: string; ADepth: Integer): TRadTypeInfo;
var
  mName, mKey, mRest: string;
  mSymbol: TIndexSymbol;
  mFound: Boolean;
begin
  Result := Default(TRadTypeInfo);
  mName := Trim(ATypeName);
  if LastDelimiter('.', mName) > 0 then
  begin
    mName := Copy(mName, LastDelimiter('.', mName) + 1, MaxInt);
  end;
  if mName = '' then
  begin
    Exit;
  end;
  mKey := LowerCase(mName);
  if FTypes.TryGetValue(mKey, Result) then
  begin
    Exit;
  end;
  mFound := False;
  if Assigned(FTypeLookup) then
  begin
    try
      mFound := FTypeLookup(mName, mSymbol);
    except
      on Exception do
        mFound := False;
    end;
  end;
  if mFound then
  begin
    case mSymbol.Kind of
      TIndexSymbolKind.ClassType:
        Result.Bits := $E0;
      TIndexSymbolKind.RecordType, TIndexSymbolKind.ObjectType:
        Result.Bits := $60;
      TIndexSymbolKind.InterfaceType:
        Result.Bits := $80000E0;
      TIndexSymbolKind.TypeAlias:
        begin
          mRest := TRadSyntax.TypeRhs(mSymbol.Signature);
          if StartsText('class of', mRest) then
          begin
            Result.Bits := $E0;
          end
          else if StartsText('reference to', mRest) then
          begin
            Result.Bits := $80000E0;
          end
          else if StartsText('procedure', mRest) or StartsText('function', mRest) then
          begin
            Result.Procedural := True;
          end
          else if (ADepth < 3) and TRadSyntax.IsPlainTypeName(mRest) and not SameText(mRest, mName) then
          begin
            // Alias eines anderen Typs (TMREWSync = TMultiReadExclusiveWriteSynchronizer).
            Result := TypeInfoOf(mRest, ADepth + 1);
          end;
        end;
    else
      // Aufzählungen, Helfer und übrige Typen tragen keine eigenen Bits.
    end;
  end
  else if SameText(mName, 'TNotifyEvent') or EndsText('Event', mName) then
  begin
    // Ohne Index: sparsam nach dem Namen.
    Result.Procedural := True;
  end;
  FTypes.AddOrSetValue(mKey, Result);
end;

function TRadCompletionBuilder.SymbolItem(const ALabel: string; AFiles: TRadFileSymbols; AIndex: Integer;
  AServer: TJSONObject): TJSONObject;
var
  mSymbol: TIndexSymbol;
  mKind: Integer;
  mFlags: Int64;
  mHasFlags: Boolean;
  mInfo: TRadTypeInfo;
begin
  mSymbol := AFiles.Symbols[AIndex];
  mKind := TRadSymbolDetails.KindOf(mSymbol);
  mHasFlags := TRadSymbolDetails.DccFlagsOf(mSymbol, mFlags);
  if mSymbol.Kind in [TIndexSymbolKind.Field, TIndexSymbolKind.Variable, TIndexSymbolKind.Property_] then
  begin
    mInfo := Default(TRadTypeInfo);
    if mSymbol.TypeName <> '' then
    begin
      mInfo := TypeInfoOf(mSymbol.TypeName, 0);
    end
    else if (mSymbol.TargetForm = 'procedure') or (mSymbol.TargetForm = 'function') then
    begin
      mInfo.Procedural := True;
    end
    else if mSymbol.TargetForm = 'class of' then
    begin
      mInfo.Bits := $E0;
    end;
    mFlags := mFlags or mInfo.Bits;
    if mInfo.Procedural then
    begin
      // Ereignis-Property (TNotifyEvent) bzw. Variable eines Prozedurtyps.
      mKind := cRadKindEvent;
      mFlags := mFlags or $20;
      if mSymbol.Kind = TIndexSymbolKind.Property_ then
      begin
        mFlags := mFlags or $10000;
      end;
    end;
  end;
  Result := TJSONObject.Create;
  Result.AddPair('label', ALabel);
  Result.AddPair('kind', TJSONNumber.Create(mKind));
  Result.AddPair('detail', TRadSymbolDetails.DetailWith(mSymbol, AFiles.Symbols));
  if mHasFlags then
  begin
    Result.AddPair('DCC_Flags', TJSONNumber.Create(mFlags));
  end;
  // Die IDE zeigt veraltete Einträge nur mit deprecated grau, das Bit 0x10000000 allein ändert die Zeile nicht
  // (gemessen am 30.11.2026 in Delphi 12 und 13).
  if mHasFlags and ((mFlags and $10000000) <> 0) then
  begin
    Result.AddPair('deprecated', TJSONTrue.Create);
  end;
  AddInsertText(AServer, Result);
end;

function TRadCompletionBuilder.FallbackItem(AServer: TJSONObject; out AKeyword: Boolean): TJSONObject;
var
  mKind, mRadKind: Integer;
  mDetail: string;
  mFlags: Int64;
  mInfo: TRadTypeInfo;
begin
  AKeyword := False;
  mKind := AServer.GetValue<Integer>('kind', 1);
  mDetail := AServer.GetValue<string>('detail', '');
  Result := TJSONObject.Create;
  Result.AddPair('label', AServer.GetValue<string>('label', ''));
  if mKind = cServerKindKeyword then
  begin
    AKeyword := True;
    Result.AddPair('kind', TJSONNumber.Create(cRadKindKeyword));
    Result.AddPair('detail', '');
    Result.AddPair('DCC_Flags', TJSONNumber.Create(0));
  end
  else if mKind = cServerKindModule then
  begin
    Result.AddPair('kind', TJSONNumber.Create(cRadKindUnit));
    Result.AddPair('detail', ';');
    Result.AddPair('DCC_Flags', TJSONNumber.Create(cFlagsUnit));
  end
  else if (mKind = cServerKindVariable) and (mDetail <> '') and not CharInSet(mDetail[1], [':', '(', ';', ' ']) then
  begin
    // Lokale Variable oder Parameter (kein Index-Symbol): detail des Servers ist der Typ.
    mInfo := TypeInfoOf(mDetail, 0);
    mRadKind := cRadKindVariable;
    mFlags := $3 or mInfo.Bits;
    if mInfo.Procedural then
    begin
      mRadKind := cRadKindEvent;
      mFlags := mFlags or $20;
    end;
    Result.AddPair('kind', TJSONNumber.Create(mRadKind));
    Result.AddPair('detail', ': ' + mDetail + ';');
    Result.AddPair('DCC_Flags', TJSONNumber.Create(mFlags));
  end
  else
  begin
    Result.AddPair('kind', TJSONNumber.Create(mKind));
    Result.AddPair('detail', mDetail);
  end;
  AddInsertText(AServer, Result);
end;

procedure TRadCompletionBuilder.AddSymbol(const ALabel, AFileName: string; AFiles: TRadFileSymbols; AIndex: Integer;
  AServer: TJSONObject; AItems, ASources: TList<TJSONObject>);
var
  mItem: TJSONObject;
  mKey: string;
begin
  mItem := SymbolItem(ALabel, AFiles, AIndex, AServer);
  // Dieselbe Deklaration nur einmal (Überladungen kommen beim ersten Namen, Rümpfe im implementation-Teil gleichen
  // ihrer Deklaration).
  mKey := LowerCase(AFileName) + #1 + LowerCase(ALabel) + #1 + mItem.GetValue<string>('detail', '') + #1 +
    IntToStr(mItem.GetValue<Integer>('kind', 0));
  if FEmitted.ContainsKey(mKey) then
  begin
    mItem.Free;
    Exit;
  end;
  FEmitted.Add(mKey, True);
  AItems.Add(mItem);
  ASources.Add(AServer);
end;

procedure TRadCompletionBuilder.Add(AServer: TJSONObject; AItems, ASources, AKeywords,
  AKeywordSources: TList<TJSONObject>);
var
  mData: TJSONObject;
  mFile, mLabel: string;
  mFiles: TRadFileSymbols;
  mIndex, mSibling: Integer;
  mSymbol: TIndexSymbol;
  mItem: TJSONObject;
  mKeyword: Boolean;
begin
  mLabel := AServer.GetValue<string>('label', '');
  mFile := '';
  mFiles := nil;
  mIndex := -1;
  if AServer.GetValue('data') is TJSONObject then
  begin
    mData := TJSONObject(AServer.GetValue('data'));
    mFile := mData.GetValue<string>('file', '');
    if mFile <> '' then
    begin
      mFiles := FileSymbols(mFile);
      if mFiles <> nil then
      begin
        mIndex := mFiles.IndexAt(mData.GetValue<Integer>('line', -1), mData.GetValue<Integer>('character', -1));
      end;
    end;
  end;
  if mIndex < 0 then
  begin
    mItem := FallbackItem(AServer, mKeyword);
    if mKeyword then
    begin
      AKeywords.Add(mItem);
      AKeywordSources.Add(AServer);
    end
    else
    begin
      AItems.Add(mItem);
      ASources.Add(AServer);
    end;
    Exit;
  end;
  mSymbol := mFiles.Symbols[mIndex];
  if not (IsRoutineKind(mSymbol.Kind) and mSymbol.HasDirective('overload')) then
  begin
    AddSymbol(mLabel, mFile, mFiles, mIndex, AServer, AItems, ASources);
    Exit;
  end;
  // Überladungen einzeln wie DelphiLSP: alle gleichnamigen Routinen desselben Typs in der Unit.
  for mSibling := 0 to High(mFiles.Symbols) do
  begin
    if IsRoutineKind(mFiles.Symbols[mSibling].Kind) and SameText(mFiles.Symbols[mSibling].Name, mSymbol.Name) and
      SameText(mFiles.Symbols[mSibling].Container, mSymbol.Container) then
    begin
      AddSymbol(mLabel, mFile, mFiles, mSibling, AServer, AItems, ASources);
    end;
  end;
end;

end.
