unit dpcc.Core.Completion.Presentation;

// Darstellung eines Eintrags in der Liste (#420, #421), ohne Fenster:
//   - Art als Wort (KindWord) wie in der Code-Insight-Liste der IDE; Funktion oder Prozedur nach der Signatur,
//     solange der Server beides als Methode meldet. Attribute nach "[" (#465) gelten als type. Die farbigen
//     Badges der früheren Liste gibt es seit S7a nicht mehr.
//   - Detail: gedämpfter Text rechts (Typ, Klasse, Unit-Datei).
//   - Tags: "+ Unit" für Einträge aus nicht eingebundenen Units (#180),
//     "deprecated", "constructor"/"destructor", "+2" bei drei Überladungen
//     (#425), "Helper" (#456), "zuletzt"/"häufig" (#418), Anzahl fehlender
//     Werte bei „Alle Werte einfügen“ (#449), "Vorlage" bei Einträgen mit Platzhaltern (#51),
//     "Zweig 0" bei Feldern varianter Records (#846, Id VariantBranch, abschaltbar im Popup).
//   - Sichtbarkeit von Mitgliedern (VisibilityMark, Vorbild Visual Studio): Schlüssel für protected, Schloss für
//     private, die strict-Formen gefüllt; public und published ohne Marke. Für Screenreader AccessibleVisibility
//     („Sichtbarkeit protected“, „private, hier nicht zugänglich“) und AccessibleStatus (Zustand für UI Automation).
//   - Geerbte Member (#419): Detail beginnt mit der deklarierenden Klasse.
//   - uses-Abschnitt (#469): kein Dateiname; „bereits im interface-Teil“ bzw. „… implementation-Teil“ für Units
//     aus dem anderen Abschnitt, Marke „Zirkelbezug“ (Fehlerfarbe) für Units, die diese Unit im interface-Teil
//     einbinden. UsesHidden liefert die schon eingebundenen Units für die Fußzeile.
//   - Treffer: Positionen der getippten Zeichen im Namen zum Hervorheben,
//     nach denselben Regeln wie TDpccCompletionMatcher.
//   - Schlichte Zeile (S6, TDpccPlainRow): Art als Wort wie in der Code-Insight-Liste der IDE, Rest der Signatur
//     hinter dem Namen, sonst das Detail; rechts nur „+ Unit“ und Warnungen als Text (PlainTags).

interface

uses
  System.SysUtils,
  dpcc.Core.Completion.Contract;

type
  TDpccTagKind = (Neutral, Accent, Add, Warn, Error);

  /// <summary>Übersetzbare Marken (#446); Plain = Text unverändert zeigen; Cycle = Zirkelbezug im uses-Abschnitt
  /// (#469); Chain = Kettenvorschlag zum erwarteten Typ (K7).</summary>
  TDpccTagId = (Plain, Recent, Frequent, Cycle, SameParams, Overload, Active, VariantBranch, Chain);

  TDpccTag = record
    Text: string;
    Kind: TDpccTagKind;
    Id: TDpccTagId;
    /// <summary>Einzusetzender Wert übersetzbarer Marken, bei VariantBranch die Zweigmarken ("0").</summary>
    Arg: string;
    /// <summary>Mit Fläche in der weichen Farbe der Art (Warnfläche bei „verdeckt …“, #481).</summary>
    Filled: Boolean;
  end;

  TDpccTags = TArray<TDpccTag>;

  /// <summary>Schlichte Zeile der Liste (S6), wie die Code-Insight-Liste der IDE und der Hover-Tooltip: Art als
  /// Wort, Name, direkt dahinter der Rest der Signatur (Parameter, Ergebnistyp) bzw. abgesetzt das Detail, rechts
  /// gedämpft „+ Unit“ und Warnungen als Text.</summary>
  TDpccPlainRow = record
    /// <summary>Art als Wort: procedure, function, type, var, keyword, …; '' ohne.</summary>
    Kind: string;
    /// <summary>Rest der Signatur direkt hinter dem Namen ("(Sender: TObject)", ": Integer"); '' ohne.</summary>
    Params: string;
    /// <summary>Detail abgesetzt hinter dem Namen (Typ, Klasse, Unit), wenn die Signatur nichts liefert.</summary>
    Detail: string;
    /// <summary>Rechts gedämpft: „+ Unit“, deprecated, …; '' ohne.</summary>
    Trailer: string;
  end;

{$SCOPEDENUMS ON}
  /// <summary>Marke der Sichtbarkeit vor dem Namen (Vorbild Visual Studio): Schlüssel für protected, Schloss für
  /// private, die strict-Formen gefüllt; None bei public, published und Einträgen ohne Sichtbarkeit.</summary>
  TDpccVisibilityMark = (None, Key, KeyStrict, Lock, LockStrict);
{$SCOPEDENUMS OFF}

  TDpccItemPresentation = class
  public
    /// <summary>Art des Eintrags als Wort wie in der Code-Insight-Liste der IDE (procedure, function, type, …);
    /// bei Methoden nach dem Anfang der Signatur.</summary>
    class function KindWord(const AItem: TDpccCompletionItem): string; static;
    /// <summary>Rest der Signatur ASignature hinter dem Namen AName, ohne führendes procedure/function/…;
    /// False, wenn die Signatur nicht mit dem Namen beginnt (dann ist sie Typ, Klasse oder Unit).</summary>
    class function SignatureTail(const AName, ASignature: string; out ATail: string): Boolean; static;
    /// <summary>Tags, die die schlichte Zeile als Text zeigt: „+ Unit“ und Warnungen bzw. Fehler.</summary>
    class function PlainTags(const ATags: TDpccTags): TDpccTags; static;
    /// <summary>Schlichte Zeile (S6) zu AItem; ADetail ist das Detail der Liste, ATrailer der Text rechts.</summary>
    class function PlainRow(const AItem: TDpccCompletionItem; const ADetail, ATrailer: string): TDpccPlainRow;
      static;
    class function Detail(const AItem: TDpccCompletionItem): string; static;
    /// <summary>Ansage für Screenreader (#447): "Name, Art, Position von Anzahl. Kurzbeschreibung";
    /// AOf ist das Format von "Position von Anzahl" (z. B. "%d von %d").</summary>
    class function Announcement(const AItem: TDpccCompletionItem; const AKind, AOf: string;
      APosition, ACount: Integer): string; static;
    class function Tags(const AItem: TDpccCompletionItem): TDpccTags; static;
    /// <summary>Texte der Tags durch Komma getrennt („deprecated, Helper“): Zustand für UI Automation (#447).
    /// </summary>
    class function TagText(const AItem: TDpccCompletionItem): string; static;
    /// <summary>Sichtbarkeit als Wort wie im Quelltext ("strict private", "private", "strict protected",
    /// "protected"); '' bei public, published und ohne Angabe. Pascal-Wörter, daher ohne Übersetzung.</summary>
    class function VisibilityWord(AVisibility: TDpccVisibility): string; static;
    /// <summary>Marke der Sichtbarkeit von AItem vor dem Namen; None ohne Marke.</summary>
    class function VisibilityMark(const AItem: TDpccCompletionItem): TDpccVisibilityMark; static;
    /// <summary>Sichtbarkeit für Screenreader (UI Automation, Ansage): „Sichtbarkeit protected“, bei an der Stelle
    /// nicht sichtbaren Mitgliedern (K5) „private, hier nicht zugänglich“; '' ohne Marke.</summary>
    class function AccessibleVisibility(const AItem: TDpccCompletionItem): string; static;
    /// <summary>Zustand eines Eintrags für UI Automation (#447), durch Komma getrennt: AFavorite (angeheftet, ''
    /// sonst), die Sichtbarkeit (AccessibleVisibility), dann die Texte von ATags. Das Wort der Sichtbarkeit nicht
    /// sichtbarer Mitglieder steht nur einmal darin.</summary>
    class function AccessibleStatus(const AItem: TDpccCompletionItem; const ATags: TDpccTags;
      const AFavorite: string): string; static;
    /// <summary>Unit, die beim Übernehmen in uses ergänzt wird; '' wenn eingebunden.</summary>
    class function MissingUnit(const AItem: TDpccCompletionItem): string; static;
    /// <summary>1-basierte Positionen in AName, die APattern trifft; leer ohne Treffer.</summary>
    class function Highlights(const APattern, AName: string): TArray<Integer>; static;
    /// <summary>SQL-Anweisung, aus der die Feld- oder Parameternamen der Liste stammen (#461), für die
    /// Fußzeile; '' bei anderen Listen.</summary>
    class function DataSource(const AItems: TDpccCompletionItems): string; static;
    /// <summary>Ausgeblendete Arten der Typargumente (#450), "records,enums"; '' ohne.</summary>
    class function HiddenKinds(const AItems: TDpccCompletionItems): string; static;
    /// <summary>Detailpanel einer Unit im uses-Abschnitt (#469): "unit Name", Pfad, exportierte Typen,
    /// Zirkelbezug und anderer Abschnitt, ohne Anfrage beim Server.</summary>
    class function UsesDetails(const AItem: TDpccCompletionItem): TDpccItemDetails; static;
    /// <summary>Schon eingebundene Units für die Fußzeile im uses-Abschnitt (#469); leer sonst.</summary>
    class function UsesHidden(const AItems: TDpccCompletionItems): TArray<string>; static;
    /// <summary>Ausgelassene abstrakte Vorfahrmethoden für die Fußzeile nach "inherited " (#482); leer sonst.
    /// </summary>
    class function InheritedAbstract(const AItems: TDpccCompletionItems): TArray<string>; static;
    /// <summary>Ausgeblendete FMX-Varianten aller Einträge für die Fußzeile (#475), ohne Doppelte; leer sonst.
    /// </summary>
    class function SameNameHidden(const AItems: TDpccCompletionItems): TArray<string>; static;
    /// <summary>AItem mit den Angaben zu gleichnamigen Bezeichnern für das Detailpanel (#475).</summary>
    class procedure AddSameName(const AItem: TDpccCompletionItem; var ADetails: TDpccItemDetails); static;
    /// <summary>Nur das Angebot „Mit try…finally absichern“ (#489) in der Liste?</summary>
    class function Guarding(const AItems: TDpccCompletionItems): Boolean; static;
  end;

implementation

uses
  System.Character,
  System.Math,
  System.StrUtils,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Localization.Language;

{$SCOPEDENUMS ON}

type
  /// <summary>Benutzertexte dieser Unit (#1458).</summary>
  TPresentationText = (NeverReached, Before, CircularReference, Active, SameParameters, Overload, PropertyText,
    Field, From, Hides, Local, Parameter, Only, Branch, AsText, Recent, Frequent, FormOf, Chain, VisibilityOf,
    NotAccessible);
{$SCOPEDENUMS OFF}

const
  cTexts: array[TDpccLanguage, TPresentationText] of string = (
    ('nie erreicht: ',
     ' davor',
     'Zirkelbezug',
     'aktiv',
     'gleiche Parameter',
     'Überladung',
     'Eigenschaft',
     'Feld',
     'aus ',
     'verdeckt ',
     'lokal',
     'Parameter',
     'nur ',
     'Zweig ',
     'als ',
     'zuletzt',
     'häufig',
     'Formular ',
     'Kette',
     'Sichtbarkeit %s',
     '%s, hier nicht zugänglich'),
    ('never reached: ',
     ' before',
     'circular reference',
     'active',
     'same parameters',
     'overload',
     'property',
     'field',
     'from ',
     'hides ',
     'local',
     'parameter',
     'only ',
     'branch ',
     'as ',
     'recent',
     'frequent',
     'form ',
     'chain',
     'visibility %s',
     '%s, not accessible here'));

/// <summary>Text AId in der Sprache der Oberfläche.</summary>
function UiText(AId: TPresentationText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

const
  /// <summary>Endung des Details, mit der der Server die Unit nennt, je Sprache der Servertexte (#1458).</summary>
  cUsesSuffixes: array[0..1] of string = (' (uses ergänzen)', ' (add to uses)'); // german-ok: Text des Servers

function MakeTag(const AText: string; AKind: TDpccTagKind): TDpccTag;
begin
  // Alle Felder auf den Ausgangswert, auch die später hinzugekommenen (Filled, #481).
  Result := Default(TDpccTag);
  Result.Text := AText;
  Result.Kind := AKind;
  Result.Id := TDpccTagId.Plain;
  Result.Arg := '';
end;

function IsWordStart(const AName: string; AIndex: Integer): Boolean;
begin
  Result := TDpccCompletionMatcher.IsWordStart(AName, AIndex);
end;

function SameChar(A, B: Char): Boolean;
begin
  Result := UpCase(A) = UpCase(B);
end;

function Range(AStart, ACount: Integer): TArray<Integer>;
var
  mIndex: Integer;
begin
  SetLength(Result, ACount);
  for mIndex := 0 to ACount - 1 do
  begin
    Result[mIndex] := AStart + mIndex;
  end;
end;

function WordStartPositions(const APattern, AName: string): TArray<Integer>;
var
  mPatternIndex, mNameIndex: Integer;
begin
  Result := nil;
  mPatternIndex := 1;
  for mNameIndex := 1 to Length(AName) do
  begin
    if (mPatternIndex <= Length(APattern)) and IsWordStart(AName, mNameIndex) and
      SameChar(AName[mNameIndex], APattern[mPatternIndex]) then
    begin
      Result := Result + [mNameIndex];
      Inc(mPatternIndex);
    end;
  end;
  if mPatternIndex <= Length(APattern) then
  begin
    Result := nil;
  end;
end;

/// <summary>Reached[p][n]: Die ersten p Zeichen von APattern passen und enden bei AName[n] (wie
/// MatchesSubsequence, aber mit allen Zwischenständen, um den Weg zurückzuverfolgen).</summary>
function ReachedTable(const APattern, AName: string): TArray<TArray<Boolean>>;
var
  mPatternIndex, mNameIndex: Integer;
  mBefore: Boolean;
begin
  SetLength(Result, Length(APattern) + 1, Length(AName) + 1);
  for mNameIndex := 1 to Length(AName) do
  begin
    Result[1][mNameIndex] := IsWordStart(AName, mNameIndex) and SameChar(AName[mNameIndex], APattern[1]);
  end;
  for mPatternIndex := 2 to Length(APattern) do
  begin
    mBefore := False;
    for mNameIndex := 1 to Length(AName) do
    begin
      Result[mPatternIndex][mNameIndex] := SameChar(AName[mNameIndex], APattern[mPatternIndex]) and
        (Result[mPatternIndex - 1][mNameIndex - 1] or (mBefore and IsWordStart(AName, mNameIndex)));
      mBefore := mBefore or Result[mPatternIndex - 1][mNameIndex - 1];
    end;
  end;
end;

/// <summary>Frühestes Ende des ganzen Musters (Länge APatternLength); 0 ohne.</summary>
function FirstEnd(const AReached: TArray<TArray<Boolean>>; APatternLength: Integer): Integer;
var
  mNameIndex: Integer;
begin
  for mNameIndex := 1 to High(AReached[APatternLength]) do
  begin
    if AReached[APatternLength][mNameIndex] then
    begin
      Exit(mNameIndex);
    end;
  end;
  Result := 0;
end;

/// <summary>Stelle des Zeichens APatternIndex - 1 vor dem Zeichen APatternIndex bei ANameIndex: bevorzugt direkt
/// davor.</summary>
function PreviousEnd(const AReached: TArray<TArray<Boolean>>; APatternIndex, ANameIndex: Integer): Integer;
begin
  if AReached[APatternIndex - 1][ANameIndex - 1] then
  begin
    Exit(ANameIndex - 1);
  end;
  Result := ANameIndex - 2;
  while (Result >= 1) and not AReached[APatternIndex - 1][Result] do
  begin
    Dec(Result);
  end;
end;

function SubsequencePositions(const APattern, AName: string): TArray<Integer>;
var
  mReached: TArray<TArray<Boolean>>;
  mPatternIndex, mNameIndex: Integer;
begin
  Result := nil;
  mReached := ReachedTable(APattern, AName);
  // Frühestes Ende des ganzen Musters, dann rückwärts.
  mNameIndex := FirstEnd(mReached, Length(APattern));
  if mNameIndex = 0 then
  begin
    Exit;
  end;
  SetLength(Result, Length(APattern));
  for mPatternIndex := Length(APattern) downto 1 do
  begin
    Result[mPatternIndex - 1] := mNameIndex;
    if mPatternIndex > 1 then
    begin
      mNameIndex := PreviousEnd(mReached, mPatternIndex, mNameIndex);
    end;
  end;
end;

{ TDpccItemPresentation }

/// <summary>Routinenwort am Anfang von ASignature (auch nach „class “); ARest ist der Text dahinter.</summary>
function LeadingRoutineWord(const ASignature: string; out AWord, ARest: string): Boolean;
const
  cWords: array[0..5] of string = ('procedure', 'function', 'constructor', 'destructor', 'operator', 'property');
var
  mText, mWord: string;
begin
  AWord := '';
  mText := Trim(ASignature);
  if StartsText('class ', mText) then
  begin
    mText := TrimLeft(Copy(mText, Length('class ') + 1, MaxInt));
  end;
  ARest := mText;
  for mWord in cWords do
  begin
    if StartsText(mWord + ' ', mText) or SameText(mWord, mText) then
    begin
      AWord := mWord;
      ARest := TrimLeft(Copy(mText, Length(mWord) + 1, MaxInt));
      Exit(True);
    end;
  end;
  Result := False;
end;

class function TDpccItemPresentation.KindWord(const AItem: TDpccCompletionItem): string;
const
  // Methode und Funktion ohne Signatur gelten als function.
  cWords: array[TDpccItemKind] of string = ('', 'function', 'function', 'procedure', 'constructor', 'destructor',
    'property', 'field', 'event', 'var', 'var', 'const', 'type', 'type', 'type', 'type', 'type', 'const', 'unit',
    'keyword', 'snippet', 'xmldoc');
var
  mWord, mRest: string;
begin
  if AItem.Attribute then
  begin
    Exit('type');
  end;
  // Code-Vorlage der IDE (T3).
  if AItem.CodeTemplate <> '' then
  begin
    Exit('template');
  end;
  if (AItem.Kind in [TDpccItemKind.Method, TDpccItemKind.Function_, TDpccItemKind.Procedure_]) and
    LeadingRoutineWord(AItem.Signature, mWord, mRest) and (mWord <> 'property') and (mWord <> 'operator') then
  begin
    Exit(mWord);
  end;
  Result := cWords[AItem.Kind];
end;

class function TDpccItemPresentation.SignatureTail(const AName, ASignature: string; out ATail: string): Boolean;
var
  mWord, mText: string;
  mLength: Integer;
begin
  ATail := '';
  LeadingRoutineWord(ASignature, mWord, mText);
  mLength := Length(AName);
  if (mLength = 0) or not StartsText(AName, mText) then
  begin
    Exit(False);
  end;
  // Nur der ganze Name: "Add" passt nicht zu "AddPair(…)".
  if (Length(mText) > mLength) and (mText[mLength + 1].IsLetterOrDigit or (mText[mLength + 1] = '_')) then
  begin
    Exit(False);
  end;
  ATail := TrimRight(Copy(mText, mLength + 1, MaxInt));
  Result := True;
end;

class function TDpccItemPresentation.PlainTags(const ATags: TDpccTags): TDpccTags;
var
  mTag: TDpccTag;
begin
  Result := nil;
  for mTag in ATags do
  begin
    if mTag.Kind in [TDpccTagKind.Add, TDpccTagKind.Warn, TDpccTagKind.Error] then
    begin
      Result := Result + [mTag];
    end;
  end;
end;

class function TDpccItemPresentation.PlainRow(const AItem: TDpccCompletionItem; const ADetail,
  ATrailer: string): TDpccPlainRow;
begin
  Result := Default(TDpccPlainRow);
  Result.Kind := KindWord(AItem);
  Result.Trailer := ATrailer;
  // Signatur mit Namen: Parameter bzw. Typ direkt hinter dem Namen wie in der Liste der IDE; sonst das Detail.
  // Code-Vorlagen der IDE (T3): Die Beschreibung ist nie eine Signatur, auch wenn sie mit dem Kürzel beginnt
  // ("for (ohne begin/end)"); sie steht gedämpft als Detail.
  if (AItem.CodeTemplate <> '') or not SignatureTail(AItem.Name, AItem.Signature, Result.Params) then
  begin
    Result.Detail := Trim(ADetail);
  end;
  // Doppeltes weglassen: Detail gleich Name oder Art.
  if SameText(Result.Detail, AItem.Name) or SameText(Result.Detail, Result.Kind) then
  begin
    Result.Detail := '';
  end;
end;

class function TDpccItemPresentation.MissingUnit(const AItem: TDpccCompletionItem): string;
var
  mEdit: TDpccTextEdit;
  mSuffix: string;
  mText: string;
begin
  Result := '';
  if AItem.UnitUsed then
  begin
    Exit;
  end;
  // Der Server nennt die Unit im Detail ("System.Classes (uses ergänzen)" bzw. "System.Classes (add to uses)").
  for mSuffix in cUsesSuffixes do
  begin
    if EndsText(mSuffix, AItem.Signature) then
    begin
      Exit(Copy(AItem.Signature, 1, Length(AItem.Signature) - Length(mSuffix)));
    end;
  end;
  // Sonst aus der Ergänzung selbst (", System.Classes" bzw. "uses System.Classes;").
  for mEdit in AItem.AdditionalEdits do
  begin
    mText := Trim(mEdit.NewText.Replace(',', ' ').Replace(';', ' '));
    if StartsText('uses', mText) and ((Length(mText) = 4) or not mText[5].IsLetter) then
    begin
      mText := Trim(Copy(mText, 5, MaxInt));
    end;
    if mText <> '' then
    begin
      Exit(mText);
    end;
  end;
end;

class function TDpccItemPresentation.Announcement(const AItem: TDpccCompletionItem; const AKind, AOf: string;
  APosition, ACount: Integer): string;
var
  mShort: string;
begin
  Result := AItem.Name;
  if AKind <> '' then
  begin
    Result := Result + ', ' + AKind;
  end;
  Result := Result + ', ' + Format(AOf, [APosition, ACount]) + '.';
  mShort := Detail(AItem);
  if (mShort <> '') and not SameText(mShort, AItem.Name) then
  begin
    Result := Result + ' ' + mShort;
  end;
end;

class function TDpccItemPresentation.Detail(const AItem: TDpccCompletionItem): string;
begin
  if MissingUnit(AItem) <> '' then
  begin
    Exit('');
  end;
  // uses-Abschnitt (#469): der Pfad steht im Detailpanel, rechts nur der Hinweis auf den anderen Abschnitt.
  if AItem.UsesGroup <> '' then
  begin
    if AItem.UsesElsewhere <> '' then
    begin
      Exit('bereits im ' + AItem.UsesElsewhere + '-Teil');
    end;
    // Unit nur als .dcu (S3): Der Server nennt die .dcu als Pfad.
    if SameText(ExtractFileExt(AItem.Signature), '.dcu') then
    begin
      Exit('.dcu');
    end;
    Exit('');
  end;
  Result := AItem.Signature;
  // Units: nur der Dateiname statt des ganzen Pfads.
  if AItem.Kind = TDpccItemKind.Unit_ then
  begin
    Result := ExtractFileName(Result);
  end;
  // Geerbt (#419): Herkunft vorn, damit sie beim Kürzen bleibt.
  if (AItem.Depth > 0) and (AItem.DeclaringClass <> '') then
  begin
    if (Result <> '') and not SameText(Result, AItem.DeclaringClass) then
    begin
      Result := AItem.DeclaringClass + ' · ' + Result;
    end
    else
    begin
      Result := AItem.DeclaringClass;
    end;
  end;
end;

class function TDpccItemPresentation.TagText(const AItem: TDpccCompletionItem): string;
var
  mTag: TDpccTag;
begin
  Result := '';
  for mTag in Tags(AItem) do
  begin
    if Result = '' then
    begin
      Result := mTag.Text;
    end
    else
    begin
      Result := Result + ', ' + mTag.Text;
    end;
  end;
end;

const
  /// <summary>Wörter der Sichtbarkeiten mit Marke; public, published und Unknown ohne.</summary>
  cVisibilityWords: array[TDpccVisibility] of string = ('', 'strict private', 'private', 'strict protected',
    'protected', '', '');

class function TDpccItemPresentation.VisibilityWord(AVisibility: TDpccVisibility): string;
begin
  Result := cVisibilityWords[AVisibility];
end;

class function TDpccItemPresentation.VisibilityMark(const AItem: TDpccCompletionItem): TDpccVisibilityMark;
begin
  case AItem.Visibility of
    TDpccVisibility.StrictPrivate: Result := TDpccVisibilityMark.LockStrict;
    TDpccVisibility.Private_: Result := TDpccVisibilityMark.Lock;
    TDpccVisibility.StrictProtected: Result := TDpccVisibilityMark.KeyStrict;
    TDpccVisibility.Protected_: Result := TDpccVisibilityMark.Key;
  else
    // public, published und ohne Angabe: keine Marke.
    Result := TDpccVisibilityMark.None;
  end;
end;

class function TDpccItemPresentation.AccessibleVisibility(const AItem: TDpccCompletionItem): string;
var
  mWord: string;
begin
  mWord := VisibilityWord(AItem.Visibility);
  if mWord = '' then
  begin
    Result := '';
  end
  else if AItem.Hidden then
  begin
    Result := Format(UiText(TPresentationText.NotAccessible), [mWord]);
  end
  else
  begin
    Result := Format(UiText(TPresentationText.VisibilityOf), [mWord]);
  end;
end;

class function TDpccItemPresentation.AccessibleStatus(const AItem: TDpccCompletionItem; const ATags: TDpccTags;
  const AFavorite: string): string;
var
  mParts: TArray<string>;
  mTag: TDpccTag;
  mVisibility, mHiddenWord, mPart: string;
begin
  mParts := nil;
  if AFavorite <> '' then
  begin
    mParts := mParts + [AFavorite];
  end;
  mVisibility := AccessibleVisibility(AItem);
  if mVisibility <> '' then
  begin
    mParts := mParts + [mVisibility];
  end;
  // Die Marke „private“ nicht sichtbarer Mitglieder (K5) nennt mVisibility schon.
  mHiddenWord := '';
  if AItem.Hidden then
  begin
    mHiddenWord := VisibilityWord(AItem.Visibility);
  end;
  for mTag in ATags do
  begin
    if (mHiddenWord <> '') and (mTag.Kind = TDpccTagKind.Warn) and (mTag.Text = mHiddenWord) then
    begin
      Continue;
    end;
    mParts := mParts + [mTag.Text];
  end;
  Result := '';
  for mPart in mParts do
  begin
    if Result = '' then
    begin
      Result := mPart;
    end
    else
    begin
      Result := Result + ', ' + mPart;
    end;
  end;
end;

/// <summary>Hängt einen Tag an ATags an und liefert seine Stelle.</summary>
function AddTag(var ATags: TDpccTags; const AText: string; AKind: TDpccTagKind): Integer;
begin
  ATags := ATags + [MakeTag(AText, AKind)];
  Result := High(ATags);
end;

/// <summary>Hängt einen Tag mit der Kennung AId an.</summary>
procedure AddIdTag(var ATags: TDpccTags; const AText: string; AKind: TDpccTagKind; AId: TDpccTagId);
var
  mIndex: Integer;
begin
  mIndex := AddTag(ATags, AText, AKind);
  ATags[mIndex].Id := AId;
end;

/// <summary>Hängt einen Tag mit Fläche an.</summary>
procedure AddFilledTag(var ATags: TDpccTags; const AText: string; AKind: TDpccTagKind);
var
  mIndex: Integer;
begin
  mIndex := AddTag(ATags, AText, AKind);
  ATags[mIndex].Filled := True;
end;

/// <summary>Anonyme Methode, unerreichbarer Zweig, Anzahl, Zirkelbezug, aktive Variante.</summary>
procedure AddLeadTags(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  // Gerüst einer anonymen Methode (#468): der erwartete Typ.
  if AItem.MethodRef <> '' then
  begin
    AddTag(ATags, AItem.MethodRef, TDpccTagKind.Accent);
  end;
  // Exception-Klassen (#483): Ein früherer Zweig fängt die Klasse schon, dieser würde nie erreicht.
  if AItem.Unreachable <> '' then
  begin
    AddFilledTag(ATags, UiText(TPresentationText.NeverReached) + AItem.Unreachable + UiText(TPresentationText.Before),
      TDpccTagKind.Warn);
  end;
  if AItem.Count > 0 then
  begin
    AddTag(ATags, IntToStr(AItem.Count), TDpccTagKind.Accent);
  end;
  // Zirkelbezug im uses-Abschnitt (#469).
  if AItem.UsesCycle <> '' then
  begin
    AddIdTag(ATags, UiText(TPresentationText.CircularReference), TDpccTagKind.Error, TDpccTagId.Cycle);
  end;
  // Gleichnamige Bezeichner (#475): die Variante, die der Compiler wählt.
  if AItem.SameNameActive then
  begin
    AddIdTag(ATags, UiText(TPresentationText.Active), TDpccTagKind.Accent, TDpccTagId.Active);
  end;
end;

/// <summary>Vollständiger inherited-Aufruf (#482): gleiche Parameter, andere Überladung, sonst die Klasse.</summary>
procedure AddInheritedTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  if AItem.InheritedMatch = 'same' then
  begin
    AddIdTag(ATags, UiText(TPresentationText.SameParameters), TDpccTagKind.Accent, TDpccTagId.SameParams);
  end
  else if AItem.InheritedMatch = 'overload' then
  begin
    AddIdTag(ATags, UiText(TPresentationText.Overload), TDpccTagKind.Neutral, TDpccTagId.Overload);
  end
  else if (AItem.InheritedMatch = 'other') and (AItem.DeclaringClass <> '') then
  begin
    AddTag(ATags, AItem.DeclaringClass, TDpccTagKind.Neutral);
  end;
end;

/// <summary>Fehlende Unit, Konstruktor bzw. Destruktor, deprecated.</summary>
procedure AddKindTags(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
var
  mMissing, mDirective: string;
begin
  mMissing := TDpccItemPresentation.MissingUnit(AItem);
  if mMissing <> '' then
  begin
    AddTag(ATags, '+ ' + mMissing, TDpccTagKind.Add);
  end;
  case AItem.Kind of
    TDpccItemKind.Constructor_: AddTag(ATags, 'constructor', TDpccTagKind.Neutral);
    TDpccItemKind.Destructor_: AddTag(ATags, 'destructor', TDpccTagKind.Neutral);
  else
    // Übrige Werte bewusst ohne Wirkung.
  end;
  for mDirective in AItem.Directives do
  begin
    if SameText(mDirective, 'deprecated') then
    begin
      AddTag(ATags, 'deprecated', TDpccTagKind.Warn);
    end;
  end;
end;

/// <summary>Mitglied von Self (#488): Eigenschaft, Feld (Komponente des Formulars: „Formular frmMain“, #455) oder
/// die Klasse, die die Methode deklariert.</summary>
procedure AddMemberTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  if AItem.Kind = TDpccItemKind.Property_ then
  begin
    AddTag(ATags, UiText(TPresentationText.PropertyText), TDpccTagKind.Neutral);
  end
  else if (AItem.Kind = TDpccItemKind.Field) and (AItem.Form <> '') then
  begin
    // Die Komponente zählt wie ein Feld (kein Vorrang, keine Gruppe); die Marke nennt nur ihre Herkunft.
    AddTag(ATags, UiText(TPresentationText.FormOf) + AItem.Form, TDpccTagKind.Neutral);
  end
  else if AItem.Kind = TDpccItemKind.Field then
  begin
    AddTag(ATags, UiText(TPresentationText.Field), TDpccTagKind.Neutral);
  end
  else if AItem.DeclaringClass <> '' then
  begin
    AddTag(ATags, AItem.DeclaringClass, TDpccTagKind.Neutral);
  end;
end;

/// <summary>with-Objekt (#481): Herkunft und, was das Mitglied verdeckt, als Warnung mit Fläche.</summary>
procedure AddWithTags(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
var
  mShadow: string;
begin
  if AItem.WithOrigin = '' then
  begin
    Exit;
  end;
  AddTag(ATags, UiText(TPresentationText.From) + AItem.WithOrigin, TDpccTagKind.Accent);
  for mShadow in AItem.WithShadows do
  begin
    AddFilledTag(ATags, UiText(TPresentationText.Hides) + mShadow, TDpccTagKind.Warn);
  end;
end;

/// <summary>Herkunft (#488): woher ein Name ohne Punkt davor stammt.</summary>
procedure AddScopeTags(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  case AItem.Scope of
    1: AddTag(ATags, UiText(TPresentationText.Local), TDpccTagKind.Accent);
    2: AddTag(ATags, UiText(TPresentationText.Parameter), TDpccTagKind.Accent);
    3: AddMemberTag(AItem, ATags);
    4: AddTag(ATags, 'Unit', TDpccTagKind.Neutral);
    5:
      if AItem.DeclaringUnit <> '' then
      begin
        AddTag(ATags, AItem.DeclaringUnit, TDpccTagKind.Neutral);
      end;
    6: AddWithTags(AItem, ATags);
  end;
end;

/// <summary>Bedingte Deklarationen (#476): "nur WIN64"; in der aktiven Konfiguration nicht vorhanden als
/// Warnung.</summary>
procedure AddConditionTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  if SameText(AItem.Condition, 'platform') then
  begin
    AddTag(ATags, 'platform', TDpccTagKind.Warn);
  end
  else if AItem.Condition <> '' then
  begin
    if AItem.Unavailable then
    begin
      AddTag(ATags, UiText(TPresentationText.Only) + AItem.Condition, TDpccTagKind.Warn);
    end
    else
    begin
      AddTag(ATags, UiText(TPresentationText.Only) + AItem.Condition, TDpccTagKind.Neutral);
    end;
  end;
end;

/// <summary>Zweig, Überladungen, Helper, Vorlagen, Sender, Typkonvertierung.</summary>
procedure AddDetailTags(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
var
  mIndex: Integer;
begin
  // Felder varianter Records (#846): „Zweig 0“.
  if AItem.VariantBranch <> '' then
  begin
    mIndex := AddTag(ATags, UiText(TPresentationText.Branch) + AItem.VariantBranch, TDpccTagKind.Neutral);
    ATags[mIndex].Id := TDpccTagId.VariantBranch;
    ATags[mIndex].Arg := AItem.VariantBranch;
  end;
  if AItem.OverloadCount > 1 then
  begin
    AddTag(ATags, '+' + IntToStr(AItem.OverloadCount - 1), TDpccTagKind.Neutral);
  end;
  if AItem.IsHelper then
  begin
    AddTag(ATags, 'Helper', TDpccTagKind.Accent);
  end;
  // Postfix-Vorlagen (#188) und übrige Einträge mit Platzhaltern (#51, LSP-Art Snippet).
  if AItem.Postfix then
  begin
    AddTag(ATags, 'Postfix', TDpccTagKind.Neutral);
  end
  else if AItem.PlaceholderText <> '' then
  begin
    AddTag(ATags, 'Vorlage', TDpccTagKind.Neutral);
  end;
  // Sender mit Typumwandlung (#480).
  if AItem.Sender <> '' then
  begin
    AddTag(ATags, UiText(TPresentationText.AsText) + AItem.Sender, TDpccTagKind.Accent);
  end;
  // Typkonvertierung (#490).
  if AItem.Conversion <> '' then
  begin
    AddTag(ATags, '→ ' + AItem.Conversion, TDpccTagKind.Accent);
  end;
end;

/// <summary>Stufe 2 der Liste (K5): Nicht sichtbares Mitglied mit seiner Sichtbarkeit als Warnung ("private",
/// "strict protected"); Pascal-Wörter, daher ohne Übersetzung.</summary>
procedure AddHiddenTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
var
  mWord: string;
begin
  mWord := TDpccItemPresentation.VisibilityWord(AItem.Visibility);
  if AItem.Hidden and (mWord <> '') then
  begin
    AddTag(ATags, mWord, TDpccTagKind.Warn);
  end;
end;

/// <summary>Stufe 2 der Liste (K7): Kettenvorschlag zum erwarteten Typ als kurze Marke „Kette“.</summary>
procedure AddChainTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  if AItem.Chain then
  begin
    AddIdTag(ATags, UiText(TPresentationText.Chain), TDpccTagKind.Accent, TDpccTagId.Chain);
  end;
end;

/// <summary>Lernende Gewichtung (#418): zuletzt bzw. häufig gewählt.</summary>
procedure AddUsageTag(const AItem: TDpccCompletionItem; var ATags: TDpccTags);
begin
  case AItem.Usage of
    TDpccUsageMark.Recent: AddIdTag(ATags, UiText(TPresentationText.Recent), TDpccTagKind.Accent, TDpccTagId.Recent);
    TDpccUsageMark.Frequent: AddIdTag(ATags, UiText(TPresentationText.Frequent), TDpccTagKind.Neutral,
      TDpccTagId.Frequent);
  else
    // Übrige Werte bewusst ohne Wirkung.
  end;
end;

class function TDpccItemPresentation.Tags(const AItem: TDpccCompletionItem): TDpccTags;
begin
  Result := nil;
  AddHiddenTag(AItem, Result);
  AddChainTag(AItem, Result);
  AddLeadTags(AItem, Result);
  AddInheritedTag(AItem, Result);
  AddKindTags(AItem, Result);
  AddScopeTags(AItem, Result);
  AddConditionTag(AItem, Result);
  AddDetailTags(AItem, Result);
  AddUsageTag(AItem, Result);
end;

class function TDpccItemPresentation.Highlights(const APattern, AName: string): TArray<Integer>;
var
  mScore, mFound: Integer;
begin
  Result := nil;
  mScore := TDpccCompletionMatcher.Score(APattern, AName);
  if (APattern = '') or (mScore = TDpccCompletionMatcher.cNoMatch) then
  begin
    Exit;
  end;
  if mScore >= TDpccCompletionMatcher.cScorePrefix then
  begin
    Exit(Range(1, Length(APattern)));
  end;
  if mScore = TDpccCompletionMatcher.cScoreWordStarts then
  begin
    Exit(WordStartPositions(APattern, AName));
  end;
  if mScore = TDpccCompletionMatcher.cScoreSubstring then
  begin
    mFound := Pos(APattern.ToUpper, AName.ToUpper);
    Exit(Range(mFound, Length(APattern)));
  end;
  Result := SubsequencePositions(APattern, AName);
end;

class function TDpccItemPresentation.HiddenKinds(const AItems: TDpccCompletionItems): string;
var
  mItem: TDpccCompletionItem;
begin
  for mItem in AItems do
  begin
    if mItem.HiddenKinds <> '' then
    begin
      Exit(mItem.HiddenKinds);
    end;
  end;
  Result := '';
end;

class function TDpccItemPresentation.DataSource(const AItems: TDpccCompletionItems): string;
var
  mItem: TDpccCompletionItem;
begin
  for mItem in AItems do
  begin
    if mItem.DataSource <> '' then
    begin
      Exit(mItem.DataSource);
    end;
  end;
  Result := '';
end;

class function TDpccItemPresentation.UsesDetails(const AItem: TDpccCompletionItem): TDpccItemDetails;
begin
  Result := Default(TDpccItemDetails);
  Result.Declaration := 'unit ' + AItem.Name;
  Result.UnitPath := AItem.Signature;
  Result.UnitTypes := AItem.UsesTypes;
  Result.UnitTypeCount := Max(AItem.UsesTypeCount, Length(AItem.UsesTypes));
  Result.UsesCycle := AItem.UsesCycle;
  Result.UsesElsewhere := AItem.UsesElsewhere;
end;

class function TDpccItemPresentation.UsesHidden(const AItems: TDpccCompletionItems): TArray<string>;
var
  mItem: TDpccCompletionItem;
begin
  for mItem in AItems do
  begin
    if Length(mItem.UsesHidden) > 0 then
    begin
      Exit(mItem.UsesHidden);
    end;
  end;
  Result := nil;
end;

class function TDpccItemPresentation.InheritedAbstract(const AItems: TDpccCompletionItems): TArray<string>;
var
  mItem: TDpccCompletionItem;
begin
  for mItem in AItems do
  begin
    if Length(mItem.InheritedAbstract) > 0 then
    begin
      Exit(mItem.InheritedAbstract);
    end;
  end;
  Result := nil;
end;

class function TDpccItemPresentation.SameNameHidden(const AItems: TDpccCompletionItems): TArray<string>;
var
  mItem: TDpccCompletionItem;
  mName: string;
begin
  Result := nil;
  for mItem in AItems do
  begin
    for mName in mItem.SameNameHidden do
    begin
      if not MatchText(mName, Result) then
      begin
        Result := Result + [mName];
      end;
    end;
  end;
end;

class procedure TDpccItemPresentation.AddSameName(const AItem: TDpccCompletionItem;
  var ADetails: TDpccItemDetails);
begin
  ADetails.SameNameUnits := AItem.SameNameUnits;
  ADetails.SameNameHidden := AItem.SameNameHidden;
  if Length(AItem.SameNameUnits) = 0 then
  begin
    ADetails.SameNameThis := '';
  end
  else
  begin
    ADetails.SameNameThis := AItem.DeclaringUnit;
  end;
  ADetails.SameNameInsert := AItem.SameNameInsert;
end;

class function TDpccItemPresentation.Guarding(const AItems: TDpccCompletionItems): Boolean;
var
  mItem: TDpccCompletionItem;
begin
  Result := Length(AItems) > 0;
  for mItem in AItems do
  begin
    if not mItem.Guard then
    begin
      Exit(False);
    end;
  end;
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Completion.Presentation', cTexts[TDpccLanguage.German], cTexts[TDpccLanguage.English]);

end.
