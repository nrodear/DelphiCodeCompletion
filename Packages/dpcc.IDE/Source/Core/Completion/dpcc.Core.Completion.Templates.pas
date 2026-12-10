unit dpcc.Core.Completion.Templates;

// Code-Vorlagen der IDE in der Liste (T3, nur Betriebsart Plugin), Teil ohne Open Tools API. Eigene Vorlagen pflegt
// dpcc nicht (seit S2): Die Vorlagen liest die Plugin-Schicht einmal im Hauptthread aus der IDE
// (IOTACodeTemplateServices, auch die eigenen Vorlagen des Nutzers) und legt eine Abschrift in TDpccTemplateStore
// ab; die Quelle der Vervollständigung arbeitet im Hintergrund nur mit dieser Abschrift. Eingesetzt wird eine
// übernommene Vorlage über die IDE selbst (InsertCode: Sync-Edit-Punkte und Skripte wie bei der IDE); nur wenn das
// scheitert, setzt der Editor ihren Code mit den eigenen Platzhaltern ein (ToPlaceholders, Skripte entfallen).
//
// Angeboten wird eine Vorlage nur mit getipptem Namensanfang und an der Stelle, für die ihr Kontext gedacht ist:
//   methodbody            am Anfang einer Anweisung in einem Rumpf
//   memberdecl            im Klassenrumpf am Anfang eines Mitglieds
//   typedecl              im type-Abschnitt am Anfang einer Deklaration
//   decl, methoddecl      im Deklarationsteil am Anfang einer Deklaration (nicht im type-Abschnitt)
// Vorlagen ohne Kontext (Kommentare, XMLDoc, region …) bleiben Sache der IDE. Nie nach ".", nicht in Ausdrücken,
// nicht in uses, nicht in Kommentaren und Zeichenketten (TCompletionContexts des Servers entscheidet die Stelle).
//
// Code einer Vorlage: Punkte stehen zwischen zwei Trennzeichen (Delimiter, meist "|"), etwa |index|. Besondere
// Namen: |end| Cursor am Ende, |*| eine Einrückungsstufe, |selected| der markierte Text (umschließende Vorlagen);
// zwei Trennzeichen hintereinander stehen für das Zeichen selbst.

interface

uses
  System.SysUtils,
  System.SyncObjs,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Internals.Async;

{$SCOPEDENUMS ON}

type
  /// <summary>Stelle, für die eine Vorlage gedacht ist bzw. an der der Cursor steht.</summary>
  TDpccTemplatePlace = (None, Statement, Member, TypeDecl, Declaration);

  /// <summary>Punkt einer Vorlage: Name, Vorgabetext und Hinweis; Editable False: fester Text ohne Platzhalter.
  /// </summary>
  TDpccTemplatePoint = record
    Name: string;
    Text: string;
    Hint: string;
    Editable: Boolean;
  end;

  /// <summary>Abschrift einer Vorlage der IDE (Sprache Delphi).</summary>
  TDpccCodeTemplate = record
    /// <summary>Kürzel, unter dem die IDE sie einsetzt (forb, try …).</summary>
    Name: string;
    Description: string;
    Code: string;
    /// <summary>Trennzeichen der Punkte; '' gilt als "|".</summary>
    Delimiter: string;
    /// <summary>methodbody, memberdecl, typedecl, decl, methoddecl; '' ohne Kontext.</summary>
    Context: string;
    /// <summary>Datei der Vorlage; unterscheidet gleichnamige Vorlagen.</summary>
    FileName: string;
    Points: TArray<TDpccTemplatePoint>;
    /// <summary>Hat Skripte (Variable deklarieren, case füllen …), die nur die IDE ausführt.</summary>
    HasScript: Boolean;
  end;

  TDpccCodeTemplates = class
  public const
    /// <summary>Höchstlänge der Kurzform im Doku-Fenster.</summary>
    cPreviewLength = 160;
  public
    /// <summary>Stelle für den Kontext einer Vorlage; TDpccTemplatePlace.None ohne bzw. bei unbekanntem Kontext.</summary>
    class function PlaceOfContext(const AContext: string): TDpccTemplatePlace; static;
    /// <summary>Stelle des Cursors (Zeile und Zeichen ab 0, hinter dem getippten Namensanfang) in AText; TDpccTemplatePlace.None,
    /// wo keine Vorlage hingehört.</summary>
    class function PlaceAt(const AText: string; ALine, ACharacter: Integer): TDpccTemplatePlace; static;
    /// <summary>Passt die Vorlage an APlace?</summary>
    class function Fits(const ATemplate: TDpccCodeTemplate; APlace: TDpccTemplatePlace): Boolean; static;
    /// <summary>Code im Format von TDpccPlaceholderText: Punkte als ${n:Vorgabe} (gleichnamige verknüpft), |end|
    /// als $0, |*| als zwei Leerzeichen, |selected| entfällt, "$" als "$$"; ohne Leerraum am Ende.</summary>
    class function ToPlaceholders(const ATemplate: TDpccCodeTemplate): string; static;
    /// <summary>Kurzform des Codes für das Doku-Fenster: Punkte mit ihrer Vorgabe, Leerraum zusammengefasst,
    /// höchstens cPreviewLength Zeichen.</summary>
    class function Preview(const ATemplate: TDpccCodeTemplate): string; static;
    /// <summary>Eintrag der Liste zu ATemplate.</summary>
    class function Item(const ATemplate: TDpccCodeTemplate): TDpccCompletionItem; static;
    /// <summary>Einträge der Vorlagen, die an APlace passen und mit APrefix beginnen; nichts ohne APrefix.</summary>
    class function Items(const ATemplates: TArray<TDpccCodeTemplate>; APlace: TDpccTemplatePlace;
      const APrefix: string): TDpccCompletionItems; static;
  end;

  /// <summary>Abschrift der Vorlagen, threadsicher: Die Plugin-Schicht schreibt sie im Hauptthread, die Quelle liest
  /// sie im Hintergrund. Active schaltet die Einträge (Einstellung IdeTemplates, vom Hauptthread bei jedem Öffnen
  /// gesetzt).</summary>
  TDpccTemplateStore = class
  private
    FLock: TCriticalSection;
    FTemplates: TArray<TDpccCodeTemplate>;
    FLoaded: Boolean;
    FActive: Boolean;
    FOnNeeded: TProc;
    function GetActive: Boolean;
    procedure SetActive(AValue: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Assign(const ATemplates: TArray<TDpccCodeTemplate>);
    /// <summary>Beim nächsten Bedarf neu lesen (Vorlagen der IDE geändert).</summary>
    procedure Invalidate;
    function Loaded: Boolean;
    function Snapshot: TArray<TDpccCodeTemplate>;
    /// <summary>Vorlage mit dem Kürzel AName (und, wenn angegeben, aus AFileName).</summary>
    function Find(const AName, AFileName: string; out ATemplate: TDpccCodeTemplate): Boolean;
    property Active: Boolean read GetActive write SetActive;
    /// <summary>Die Quelle braucht die Vorlagen, sie sind aber nicht gelesen; Aufruf aus einem Arbeiter-Thread,
    /// der Empfänger reiht das Lesen in den Hauptthread ein.</summary>
    property OnNeeded: TProc read FOnNeeded write FOnNeeded;
  end;

  TDpccTemplateCompletionProvider = class(TDpccAsyncCompletionProvider)
  private
    FStore: TDpccTemplateStore;
  public
    class function ProviderTitle: string; static;
    /// <summary>AStore gehört dem Aufrufer und lebt länger als die Quelle.</summary>
    constructor Create(AStore: TDpccTemplateStore);
  protected
    function Fetch(const AContext: TDpccContext; AData: TObject; const ACancelled: TDpccCancelledFunc;
      const AEmit: TDpccEmitProc; out AState: TDpccFetchState): TDpccCompletionItems; override;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree,
  dpcc.Common.Pascal.Parser,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.Completion.Context,
  dpcc.Common.Lsp.Completion.RecordConsts,
  dpcc.Core.Localization.Language;

{$SCOPEDENUMS ON}

type
  /// <summary>Benutzertexte dieser Unit.</summary>
  TTemplateText = (CompletionTemplates);
{$SCOPEDENUMS OFF}

const
  cTexts: array[TDpccLanguage, TTemplateText] of string = (
    ('Vervollständigung (Code-Vorlagen der IDE)'),
    ('Completion (IDE code templates)'));
  cDefaultDelimiter = '|';
  /// <summary>Eine Einrückungsstufe für |*|.</summary>
  cIndentStep = '  ';

function UiText(AId: TTemplateText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

{ Lage im Quelltext }

/// <summary>Ist AToken das Wort AWord (Schlüsselwort oder Bezeichner wie private, ohne Groß-/Kleinschreibung)?
/// </summary>
function IsWord(const AToken: TPascalToken; const AWord: string): Boolean;
begin
  Result := (AToken.Kind in [TPascalTokenKind.Identifier, TPascalTokenKind.Keyword]) and SameText(AToken.Text, AWord);
end;

function IsWordIn(const AToken: TPascalToken; const AWords: array of string): Boolean;
var
  mWord: string;
begin
  for mWord in AWords do
  begin
    if IsWord(AToken, mWord) then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function NextIndex(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex + 1;
  while (Result <= High(ATokens)) and IsTrivia(ATokens[Result]) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Letztes Token ohne Kommentare, das vor APosition endet; -1 ohne.</summary>
function TokenBefore(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to High(ATokens) do
  begin
    if ComparePositions(ATokens[mIndex].EndPos, APosition) > 0 then
    begin
      Break;
    end;
    if not IsTrivia(ATokens[mIndex]) then
    begin
      Result := mIndex;
    end;
  end;
end;

/// <summary>Öffnet das Token AIndex einen Typrumpf, der mit end schließt ("= class", "= record", "= interface" …)?
/// Vorwärtsdeklarationen ("class;", "class(TBase);") und Klassenreferenzen ("class of") nicht.</summary>
function OpensTypeBody(const ATokens: TArray<TPascalToken>; AIndex: Integer): Boolean;
var
  mBefore, mNext, mDepth: Integer;
begin
  Result := False;
  if not IsWordIn(ATokens[AIndex], ['class', 'record', 'object', 'interface', 'dispinterface']) then
  begin
    Exit;
  end;
  mBefore := PreviousIndex(ATokens, AIndex);
  if (mBefore >= 0) and IsWord(ATokens[mBefore], 'packed') then
  begin
    mBefore := PreviousIndex(ATokens, mBefore);
  end;
  if (mBefore < 0) or not ATokens[mBefore].IsSymbol('=') then
  begin
    Exit;
  end;
  mNext := NextIndex(ATokens, AIndex);
  if (mNext <= High(ATokens)) and (ATokens[mNext].IsSymbol(';') or IsWord(ATokens[mNext], 'of')) then
  begin
    Exit;
  end;
  // "class(TBase);": Klammer überspringen, dann ";" = ohne Rumpf.
  if (mNext <= High(ATokens)) and ATokens[mNext].IsSymbol('(') then
  begin
    mDepth := 0;
    while mNext <= High(ATokens) do
    begin
      if ATokens[mNext].IsSymbol('(') then
      begin
        Inc(mDepth);
      end
      else if ATokens[mNext].IsSymbol(')') then
      begin
        Dec(mDepth);
        if mDepth = 0 then
        begin
          Break;
        end;
      end;
      mNext := NextIndex(ATokens, mNext);
    end;
    mNext := NextIndex(ATokens, mNext);
    if (mNext <= High(ATokens)) and ATokens[mNext].IsSymbol(';') then
    begin
      Exit;
    end;
  end;
  Result := True;
end;

/// <summary>Abschnitt, in dem das Token AIndex auf oberster Ebene steht: das nächste Abschnittswort davor (type,
/// var, const, procedure, implementation …), klein; Rümpfe bis end werden übersprungen. '' innerhalb eines Rumpfs
/// oder ohne Abschnittswort.</summary>
function SectionOf(const ATokens: TArray<TPascalToken>; AIndex: Integer): string;
const
  cSections: array[0..17] of string = ('type', 'var', 'const', 'threadvar', 'resourcestring', 'label', 'uses',
    'implementation', 'interface', 'program', 'library', 'unit', 'procedure', 'function', 'constructor',
    'destructor', 'operator', 'exports');
var
  mDepth: Integer;
begin
  mDepth := 0;
  while AIndex >= 0 do
  begin
    if IsWord(ATokens[AIndex], 'end') then
    begin
      Inc(mDepth);
    end
    else if IsWordIn(ATokens[AIndex], ['begin', 'case', 'try', 'asm']) or OpensTypeBody(ATokens, AIndex) then
    begin
      if mDepth = 0 then
      begin
        Exit('');
      end;
      Dec(mDepth);
    end
    else if (mDepth = 0) and IsWordIn(ATokens[AIndex], cSections) then
    begin
      Exit(LowerCase(ATokens[AIndex].Text));
    end;
    AIndex := PreviousIndex(ATokens, AIndex);
  end;
  Result := '';
end;

/// <summary>Beginnt hinter dem Token ALast ein Mitglied im Klassenrumpf: nach ";", einem Sichtbarkeitswort oder
/// dem Kopf des Rumpfs ("= class", "class(TBase)")?</summary>
function MemberStartAfter(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
begin
  Result := (ALast >= 0) and (ATokens[ALast].IsSymbol(';') or ATokens[ALast].IsSymbol(')') or
    IsWordIn(ATokens[ALast], ['private', 'protected', 'public', 'published', 'automated']) or
    OpensTypeBody(ATokens, ALast));
end;

/// <summary>Beginnt hinter dem Token ALast eine Deklaration: nach ";" oder direkt nach dem Abschnittswort?</summary>
function DeclarationStartAfter(const ATokens: TArray<TPascalToken>; ALast: Integer): Boolean;
begin
  Result := (ALast >= 0) and (ATokens[ALast].IsSymbol(';') or IsWordIn(ATokens[ALast], ['type', 'var', 'const',
    'threadvar', 'resourcestring', 'implementation', 'interface']));
end;

{ TDpccCodeTemplates }

class function TDpccCodeTemplates.PlaceOfContext(const AContext: string): TDpccTemplatePlace;
begin
  if SameText(AContext, 'methodbody') then
  begin
    Result := TDpccTemplatePlace.Statement;
  end
  else if SameText(AContext, 'memberdecl') then
  begin
    Result := TDpccTemplatePlace.Member;
  end
  else if SameText(AContext, 'typedecl') then
  begin
    Result := TDpccTemplatePlace.TypeDecl;
  end
  else if SameText(AContext, 'decl') or SameText(AContext, 'methoddecl') then
  begin
    Result := TDpccTemplatePlace.Declaration;
  end
  else
  begin
    Result := TDpccTemplatePlace.None;
  end;
end;

class function TDpccCodeTemplates.PlaceAt(const AText: string; ALine, ACharacter: Integer): TDpccTemplatePlace;
var
  mTree: TSyntaxTree;
  mContext: TCompletionContext;
  mTokens: TArray<TPascalToken>;
  mLast: Integer;
  mSection: string;
  mSite: TRecordConstSite;
begin
  Result := TDpccTemplatePlace.None;
  mTree := TPascalParser.Parse(AText);
  try
    mContext := TCompletionContexts.Analyze(mTree, TTextPosition.Create(ALine, ACharacter));
    // Nur Namen im Gültigkeitsbereich: nicht nach ".", nicht in uses, nicht in Kommentaren und Zeichenketten,
    // nicht an Stellen nur für Typen, Attribute, Exceptions oder Typargumente.
    if (mContext.Kind <> TCompletionContextKind.Scope) or (mContext.Filter <> TCompletionFilter.Any) or
      mContext.Attribute or mContext.Exceptions or mContext.Generic then
    begin
      Exit;
    end;
    mTokens := mTree.Tokens;
    // In der Klammer einer Record-Konstanten "(Feld: Wert; …)" beginnt hinter ";" keine Deklaration.
    if TCompletionRecordConsts.SiteAt(mTokens, TTextPosition.Create(ALine, ACharacter), [TRecordConstPlace.Field],
      mSite) then
    begin
      Exit;
    end;
    mLast := TokenBefore(mTokens, TTextPosition.Create(ALine, Max(0, ACharacter - Length(mContext.Prefix))));
    case mContext.Place of
      TCompletionPlace.Statement:
        if mContext.Spot = TCompletionSpot.StatementStart then
        begin
          Result := TDpccTemplatePlace.Statement;
        end;
      TCompletionPlace.ClassBody:
        if (mContext.Spot in [TCompletionSpot.Plain, TCompletionSpot.ClassMethod, TCompletionSpot.RecordMethod]) and
          MemberStartAfter(mTokens, mLast) then
        begin
          Result := TDpccTemplatePlace.Member;
        end;
      TCompletionPlace.Declaration:
        if (mContext.Spot in [TCompletionSpot.Plain, TCompletionSpot.Routine, TCompletionSpot.InterfaceRoutine]) and
          DeclarationStartAfter(mTokens, mLast) then
        begin
          mSection := SectionOf(mTokens, mLast);
          if mSection = 'type' then
          begin
            Result := TDpccTemplatePlace.TypeDecl;
          end
          else if (mSection <> '') and (mSection <> 'uses') and (mSection <> 'exports') and
            (mSection <> 'label') then
          begin
            Result := TDpccTemplatePlace.Declaration;
          end;
        end;
    end;
  finally
    mTree.Free;
  end;
end;

class function TDpccCodeTemplates.Fits(const ATemplate: TDpccCodeTemplate; APlace: TDpccTemplatePlace): Boolean;
begin
  Result := (APlace <> TDpccTemplatePlace.None) and (Trim(ATemplate.Code) <> '') and (Trim(ATemplate.Name) <> '') and
    (PlaceOfContext(ATemplate.Context) = APlace);
end;

/// <summary>Punkt mit dem Namen AName; -1 ohne.</summary>
function PointIndex(const ATemplate: TDpccCodeTemplate; const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(ATemplate.Points) do
  begin
    if SameText(ATemplate.Points[mIndex].Name, AName) then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

type
  /// <summary>Teil des Codes: Text oder Punkt zwischen zwei Trennzeichen.</summary>
  TCodePart = record
    IsPoint: Boolean;
    Text: string;
  end;

/// <summary>Zerlegt den Code an den Trennzeichen; zwei Trennzeichen hintereinander sind das Zeichen selbst, ein
/// Trennzeichen ohne Gegenstück bleibt Text.</summary>
function Parts(const ATemplate: TDpccCodeTemplate): TArray<TCodePart>;
var
  mDelimiter, mCode, mText: string;
  mIndex, mClose: Integer;
  mPart: TCodePart;
begin
  Result := nil;
  mDelimiter := ATemplate.Delimiter;
  if mDelimiter = '' then
  begin
    mDelimiter := cDefaultDelimiter;
  end;
  mCode := ATemplate.Code.Replace(#13#10, #10).Replace(#13, #10);
  mText := '';
  mIndex := 1;
  while mIndex <= Length(mCode) do
  begin
    if Copy(mCode, mIndex, Length(mDelimiter)) <> mDelimiter then
    begin
      mText := mText + mCode[mIndex];
      Inc(mIndex);
      Continue;
    end;
    mClose := PosEx(mDelimiter, mCode, mIndex + Length(mDelimiter));
    if mClose = 0 then
    begin
      mText := mText + Copy(mCode, mIndex, MaxInt);
      Break;
    end;
    if mClose = mIndex + Length(mDelimiter) then
    begin
      // Zwei Trennzeichen: das Zeichen selbst.
      mText := mText + mDelimiter;
      mIndex := mClose + Length(mDelimiter);
      Continue;
    end;
    if mText <> '' then
    begin
      mPart.IsPoint := False;
      mPart.Text := mText;
      Result := Result + [mPart];
      mText := '';
    end;
    mPart.IsPoint := True;
    mPart.Text := Copy(mCode, mIndex + Length(mDelimiter), mClose - mIndex - Length(mDelimiter));
    Result := Result + [mPart];
    mIndex := mClose + Length(mDelimiter);
  end;
  if mText <> '' then
  begin
    mPart.IsPoint := False;
    mPart.Text := mText;
    Result := Result + [mPart];
  end;
end;

/// <summary>Vorgabetext eines Punkts, Leerraum zusammengefasst; der Name, wenn es keinen gibt.</summary>
function PointText(const ATemplate: TDpccCodeTemplate; AIndex: Integer): string;
begin
  Result := Trim(ATemplate.Points[AIndex].Text);
  if Result = '' then
  begin
    Result := ATemplate.Points[AIndex].Name;
  end;
end;

class function TDpccCodeTemplates.ToPlaceholders(const ATemplate: TDpccCodeTemplate): string;
var
  mPart: TCodePart;
  mNames: TArray<string>;
  mPoint, mNumber, mIndex: Integer;
begin
  Result := '';
  mNames := nil;
  for mPart in Parts(ATemplate) do
  begin
    if not mPart.IsPoint then
    begin
      Result := Result + mPart.Text.Replace('$', '$$');
      Continue;
    end;
    if SameText(mPart.Text, 'end') then
    begin
      Result := Result + '$0';
      Continue;
    end;
    if mPart.Text = '*' then
    begin
      Result := Result + cIndentStep;
      Continue;
    end;
    mPoint := PointIndex(ATemplate, mPart.Text);
    // |selected| und andere Namen ohne Punkt: ohne Auswahl leer.
    if mPoint < 0 then
    begin
      Continue;
    end;
    if not ATemplate.Points[mPoint].Editable then
    begin
      Result := Result + PointText(ATemplate, mPoint).Replace('$', '$$');
      Continue;
    end;
    mNumber := 0;
    for mIndex := 0 to High(mNames) do
    begin
      if SameText(mNames[mIndex], mPart.Text) then
      begin
        mNumber := mIndex + 1;
      end;
    end;
    if mNumber = 0 then
    begin
      mNames := mNames + [mPart.Text];
      mNumber := Length(mNames);
    end;
    Result := Result + Format('${%d:%s}', [mNumber, PointText(ATemplate, mPoint).Replace('$', '$$').Replace('}',
      '')]);
  end;
  Result := TrimRight(Result);
end;

/// <summary>Leerraum zu je einem Leerzeichen.</summary>
function CollapseSpace(const AText: string): string;
var
  mChar: Char;
  mSpace: Boolean;
begin
  Result := '';
  mSpace := False;
  for mChar in AText do
  begin
    if CharInSet(mChar, [' ', #9, #10, #13]) then
    begin
      mSpace := True;
      Continue;
    end;
    if mSpace and (Result <> '') then
    begin
      Result := Result + ' ';
    end;
    mSpace := False;
    Result := Result + mChar;
  end;
end;

class function TDpccCodeTemplates.Preview(const ATemplate: TDpccCodeTemplate): string;
var
  mPart: TCodePart;
  mPoint: Integer;
begin
  Result := '';
  for mPart in Parts(ATemplate) do
  begin
    if not mPart.IsPoint then
    begin
      Result := Result + mPart.Text;
      Continue;
    end;
    mPoint := PointIndex(ATemplate, mPart.Text);
    if mPoint >= 0 then
    begin
      Result := Result + PointText(ATemplate, mPoint);
    end
    else
    begin
      Result := Result + ' ';
    end;
  end;
  Result := CollapseSpace(Result);
  if Length(Result) > cPreviewLength then
  begin
    Result := TrimRight(Copy(Result, 1, cPreviewLength - 1)) + '…';
  end;
end;

class function TDpccCodeTemplates.Item(const ATemplate: TDpccCodeTemplate): TDpccCompletionItem;
begin
  Result := Default(TDpccCompletionItem);
  Result.Name := Trim(ATemplate.Name);
  Result.Kind := TDpccItemKind.Snippet;
  Result.Signature := CollapseSpace(ATemplate.Description);
  Result.Documentation := Preview(ATemplate);
  Result.UnitUsed := True;
  Result.CodeTemplate := Result.Name;
  Result.TemplateFile := ATemplate.FileName;
end;

class function TDpccCodeTemplates.Items(const ATemplates: TArray<TDpccCodeTemplate>; APlace: TDpccTemplatePlace;
  const APrefix: string): TDpccCompletionItems;
var
  mTemplate: TDpccCodeTemplate;
begin
  Result := nil;
  if (APrefix = '') or (APlace = TDpccTemplatePlace.None) then
  begin
    Exit;
  end;
  for mTemplate in ATemplates do
  begin
    if Fits(mTemplate, APlace) and StartsText(APrefix, Trim(mTemplate.Name)) then
    begin
      Result := Result + [Item(mTemplate)];
    end;
  end;
end;

{ TDpccTemplateStore }

constructor TDpccTemplateStore.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FActive := True;
end;

destructor TDpccTemplateStore.Destroy;
begin
  FLock.Free;
  inherited;
end;

procedure TDpccTemplateStore.Assign(const ATemplates: TArray<TDpccCodeTemplate>);
begin
  FLock.Enter;
  try
    FTemplates := Copy(ATemplates);
    FLoaded := True;
  finally
    FLock.Leave;
  end;
end;

procedure TDpccTemplateStore.Invalidate;
begin
  FLock.Enter;
  try
    FLoaded := False;
  finally
    FLock.Leave;
  end;
end;

function TDpccTemplateStore.Loaded: Boolean;
begin
  FLock.Enter;
  try
    Result := FLoaded;
  finally
    FLock.Leave;
  end;
end;

function TDpccTemplateStore.Snapshot: TArray<TDpccCodeTemplate>;
begin
  FLock.Enter;
  try
    Result := Copy(FTemplates);
  finally
    FLock.Leave;
  end;
end;

function TDpccTemplateStore.Find(const AName, AFileName: string; out ATemplate: TDpccCodeTemplate): Boolean;
var
  mTemplate: TDpccCodeTemplate;
begin
  ATemplate := Default(TDpccCodeTemplate);
  Result := False;
  for mTemplate in Snapshot do
  begin
    if SameText(Trim(mTemplate.Name), AName) and ((AFileName = '') or SameText(mTemplate.FileName, AFileName)) then
    begin
      ATemplate := mTemplate;
      Exit(True);
    end;
  end;
end;

function TDpccTemplateStore.GetActive: Boolean;
begin
  FLock.Enter;
  try
    Result := FActive;
  finally
    FLock.Leave;
  end;
end;

procedure TDpccTemplateStore.SetActive(AValue: Boolean);
begin
  FLock.Enter;
  try
    FActive := AValue;
  finally
    FLock.Leave;
  end;
end;

{ TDpccTemplateCompletionProvider }

class function TDpccTemplateCompletionProvider.ProviderTitle: string;
begin
  Result := UiText(TTemplateText.CompletionTemplates);
end;

constructor TDpccTemplateCompletionProvider.Create(AStore: TDpccTemplateStore);
begin
  inherited Create;
  Name := ProviderTitle;
  FStore := AStore;
end;

function TDpccTemplateCompletionProvider.Fetch(const AContext: TDpccContext; AData: TObject;
  const ACancelled: TDpccCancelledFunc; const AEmit: TDpccEmitProc; out AState: TDpccFetchState):
  TDpccCompletionItems;
var
  mTemplates: TArray<TDpccCodeTemplate>;
  mPlace: TDpccTemplatePlace;
begin
  AState := Default(TDpccFetchState);
  Result := nil;
  if (FStore = nil) or not FStore.Active or (AContext.Prefix = '') or
    (AContext.Kind = TDpccContextKind.MemberAccess) then
  begin
    Exit;
  end;
  if not FStore.Loaded then
  begin
    // Lesen im Hauptthread einreihen; diese Anfrage bleibt ohne Vorlagen, damit die IDE nie wartet.
    if Assigned(FStore.OnNeeded) then
    begin
      FStore.OnNeeded();
    end;
    Exit;
  end;
  mTemplates := FStore.Snapshot;
  if mTemplates = nil then
  begin
    Exit;
  end;
  mPlace := TDpccCodeTemplates.PlaceAt(AContext.Text, AContext.Line, AContext.Character);
  if ACancelled() then
  begin
    Exit;
  end;
  Result := TDpccCodeTemplates.Items(mTemplates, mPlace, AContext.Prefix);
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Completion.Templates', cTexts[TDpccLanguage.German],
    cTexts[TDpccLanguage.English]);

end.
