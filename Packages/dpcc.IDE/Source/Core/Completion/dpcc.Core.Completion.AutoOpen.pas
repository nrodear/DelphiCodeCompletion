unit dpcc.Core.Completion.AutoOpen;

// Automatisches Öffnen der Vervollständigung beim Tippen (L5, Einstellung completion.autoMinChars). Ohne IDE und
// ohne Fenster, damit die Regel testbar ist; die IDE-Schicht (dpcc.IDE.Completion.Editor, …EditorOpen) fragt sie
// bei jeder Änderung im Editor und noch einmal vor der Anfrage.
// - Strg+Leertaste (Key) fragt immer, bei jeder Länge des Worts, auch bei offener Liste: wie bisher.
// - Auslösezeichen (Trigger: "." und "[" von der IDE, "(" hinter einem Namen, ";" bzw. Enter hinter einem
//   übernommenen Konstruktor, "{" in einer Wertdarstellung, "'" in FieldByName und an den weiteren Stellen für
//   Feld-, Parameter- und Komponentennamen (TDpccWord.InDataNameString), "<" in XMLDoc) behalten ihre
//   eigenen Regeln und fragen wie bisher. Ausnahme seit CI-OPT: „.“ öffnet nur mit „Nach dem Punkt automatisch
//   öffnen“ (TriggerAllowed; die IDE-Schicht meldet sonst bei GetCodeInsightType('.') keine Code Insight).
// - Tippen (Typing) eines Bezeichners ohne Punkt davor öffnet die Liste erst, wenn das Wort vor dem Cursor
//   AMinChars Zeichen hat (Vorgabe seit NAV 0 = nie wie vor L5; zum Einschalten etwa 5). Darunter keine Anfrage an den Server und
//   kein Popup: Listen des Gültigkeitsbereichs haben bei kurzem Anfang oft über tausend Einträge (bis ~200 ms
//   Rechenzeit im Server). Nach einem Punkt (Mitgliederliste, die kommt wie bisher über "."), in Kommentaren (auch
//   Direktiven "{$"), in Strings, in Zahlen ($FF, #13, 1E5) und mitten in einem Wort öffnet Tippen nie.
//   Welche Liste kommt (Gültigkeitsbereich, uses, raise, Attribut), entscheidet wie bei Strg+Leertaste der Server;
//   seine eigene Grenze bleibt: Units, die noch nicht in uses stehen, erst ab 2 Zeichen.
// - Ist die Liste schon offen (etwa mit Strg+Leertaste bei weniger Zeichen geöffnet), filtert sie beim Tippen
//   weiter (Filter); Tippen startet keine neue Anfrage.
// TDpccTypingTracker erkennt aus zwei aufeinanderfolgenden Ständen einer Zeile, ob genau ein Zeichen eines
// Bezeichners direkt vor dem Cursor dazugekommen ist. Einfügen, das Übernehmen eines Eintrags, Rücktaste und
// Änderungen mit mehreren Zeichen lösen nichts aus.
// Delphi 12, Betriebsart Plugin (der Code-Insight-Manager bleibt DelphiLSP, die IDE fragt dpcc bei „.“, „(“ und „,“
// nicht): TDpccTypingTracker.Added meldet zusätzlich das eine hinzugekommene Zeichen jeder Art; DotTrigger entscheidet
// über den eigenen Auslöser für „.“ (Liste), SignatureTrigger über den für „(“ und „,“ (Parameter-Hint),
// XmlDocTrigger über den für „<“ und „"“ in ///-Zeilen (Liste, K4).

interface

{$SCOPEDENUMS ON}

type
  /// <summary>Woher eine Anfrage der Vervollständigung kommt.</summary>
  TDpccCompletionSource = (
    /// <summary>Strg+Leertaste.</summary>
    Key,
    /// <summary>Automatisch nach einem Auslösezeichen, mit dessen eigenen Regeln.</summary>
    Trigger,
    /// <summary>Automatisch beim Tippen eines Bezeichners ohne Punkt davor (L5).</summary>
    Typing);

  /// <summary>Was eine Eingabe mit der Liste tut.</summary>
  TDpccAutoOpenAction = (
    /// <summary>Keine Anfrage, kein Popup.</summary>
    None,
    /// <summary>Anfragen und die Liste öffnen (bzw. neu öffnen).</summary>
    Query,
    /// <summary>Die offene Liste filtert weiter; keine neue Anfrage.</summary>
    Filter);

  TDpccAutoOpen = record
  public const
    /// <summary>Vorgabe von completion.autoMinChars: 0 = aus, wie vor L5 (Entscheidung des Nutzers nach L5); wer
    /// das Öffnen beim Tippen will, stellt etwa 5 ein.</summary>
    cDefaultMinChars = 0;
    /// <summary>0 = Tippen öffnet nie (wie vor L5).</summary>
    cMinMinChars = 0;
    cMaxMinChars = 10;
  public
    /// <summary>Steht ALine bis vor das Zeichen an AIndex (0-basiert: AIndex Zeichen davor) im Code, nicht in einem
    /// String oder Kommentar dieser Zeile? Kommentare aus früheren Zeilen sieht die Zeile nicht.</summary>
    class function InCode(const ALine: string; AIndex: Integer): Boolean; static;
    /// <summary>Länge des Bezeichners direkt vor dem Cursor (ACharacter Zeichen davor), wenn Tippen dort öffnen
    /// darf; 0 nach einem Punkt, in Kommentar, String oder Zahl, mitten in einem Wort und ohne Wort.</summary>
    class function TypedWord(const ALine: string; ACharacter: Integer): Integer; static;
    /// <summary>Entscheidung für eine Eingabe aus ASource am Cursor (ALine, ACharacter Zeichen davor). AListOpen:
    /// Die Liste ist offen (auch während sie lädt). AMinChars: completion.autoMinChars (0 = Tippen öffnet nie).
    /// </summary>
    class function Action(ASource: TDpccCompletionSource; const ALine: string; ACharacter: Integer;
      AListOpen: Boolean; AMinChars: Integer): TDpccAutoOpenAction; static;
    /// <summary>Darf das Zeichen AChar, das die IDE an GetCodeInsightType gibt, die Liste von selbst öffnen (CI-OPT)?
    /// "." nur mit AOpenAfterDot („Nach dem Punkt automatisch öffnen“); alle übrigen Zeichen, auch #0
    /// (Strg+Leertaste), wie bisher.</summary>
    class function TriggerAllowed(AChar: Char; AOpenAfterDot: Boolean): Boolean; static;
    /// <summary>Delphi 12, Betriebsart Plugin (siehe Kopf): Öffnet ein gerade getippter „.“ die Liste (eigener
    /// Auslöser, weil die IDE dpcc dann nicht fragt)? ALine: Zeile danach, ACharacter: Zeichen vor dem
    /// Cursor, der „.“ ist das letzte davon. Nur mit AOpenAfterDot („Nach dem Punkt automatisch öffnen“), nur im Code
    /// (nicht in Kommentar oder String, InCode), nicht bei „..“ und nicht hinter einer Zahl (1., $FF., #13.).</summary>
    class function DotTrigger(const ALine: string; ACharacter: Integer; AOpenAfterDot: Boolean): Boolean; static;
    /// <summary>Delphi 12, Betriebsart Plugin (siehe Kopf): Öffnet ein gerade getipptes „(“ oder „,“ den
    /// Parameter-Hint (eigener Auslöser wie DotTrigger)? ALine: Zeile danach, ACharacter: Zeichen vor dem Cursor, das
    /// Zeichen ist das letzte davon. Nur mit AParameterHints (Parameter-Hint von dpcc an) und nur im Code (nicht in
    /// Kommentar oder String dieser Zeile, InCode), wie die IDE es für ihren Parameter-Hint hält. Ob dort ein Aufruf
    /// steht, prüft der Parameter-Hint selbst (ohne Aufruf schließt er bzw. öffnet nicht).</summary>
    class function SignatureTrigger(const ALine: string; ACharacter: Integer; AParameterHints: Boolean): Boolean;
      static;
    /// <summary>XMLDoc (K4): Öffnet ein gerade getipptes Zeichen die Liste in einer ///-Zeile? ALine: Zeile danach
    /// (bzw. mit dem Zeichen), ACharacter: Zeichen vor dem Cursor, das getippte ist das letzte davon. "&lt;" hinter
    /// den drei Schrägstrichen (Tags), '"' direkt hinter name= bzw. cref= (Parameter, Verweise). Gilt auch bei
    /// completion.autoMinChars = 0; was kommt, entscheidet der Server.</summary>
    class function XmlDocTrigger(const ALine: string; ACharacter: Integer): Boolean; static;
  end;

  /// <summary>Letzter Stand der Zeile des Cursors, um ein getipptes Zeichen zu erkennen.</summary>
  TDpccTypingTracker = record
  private
    FValid: Boolean;
    FFileName: string;
    FLine: Integer;
    FLineText: string;
    // Zuletzt hinzugekommenes Zeichen (Delphi 12, Betriebsart Plugin: eigene Auslöser, siehe Kopf).
    FAdded: Char;
  public
    /// <summary>Neuer Stand nach einer Änderung im Editor (Zeile ALine, ALineText, Cursor nach ACharacter Zeichen).
    /// True, wenn gegenüber dem vorigen Stand derselben Zeile genau ein Zeichen eines Bezeichners direkt vor dem
    /// Cursor dazugekommen ist und sonst nichts. Merkt sich den neuen Stand.</summary>
    function Typed(const AFileName: string; ALine, ACharacter: Integer; const ALineText: string): Boolean;
    /// <summary>Vergisst den Stand; die nächste Änderung zählt nicht als Tippen.</summary>
    procedure Reset;
    /// <summary>Das eine Zeichen (beliebiger Art, auch „.“, „(“ und „,“), das beim letzten Typed direkt vor dem Cursor
    /// hinzugekommen ist, sonst nichts geändert; #0 ohne (auch ohne vorigen Stand derselben Zeile).</summary>
    property Added: Char read FAdded;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Completion.Word;

type
  TLineState = (Code, Text, Brace, Paren);

{ TDpccAutoOpen }

class function TDpccAutoOpen.InCode(const ALine: string; AIndex: Integer): Boolean;
var
  mIndex, mLast, mParenAt: Integer;
  mState: TLineState;
begin
  mState := TLineState.Code;
  mParenAt := 0;
  mLast := AIndex;
  if mLast > Length(ALine) then
  begin
    mLast := Length(ALine);
  end;
  mIndex := 1;
  while mIndex <= mLast do
  begin
    case mState of
      TLineState.Code:
        if ALine[mIndex] = '''' then
        begin
          mState := TLineState.Text;
        end
        else if ALine[mIndex] = '{' then
        begin
          mState := TLineState.Brace;
        end
        else if (ALine[mIndex] = '(') and (mIndex < Length(ALine)) and (ALine[mIndex + 1] = '*') then
        begin
          mState := TLineState.Paren;
          mParenAt := mIndex;
          Inc(mIndex);
        end
        else if (ALine[mIndex] = '/') and (mIndex < Length(ALine)) and (ALine[mIndex + 1] = '/') then
        begin
          Exit(False);
        end;
      TLineState.Text:
        // '' im String schließt und öffnet gleich wieder.
        if ALine[mIndex] = '''' then
        begin
          mState := TLineState.Code;
        end;
      TLineState.Brace:
        if ALine[mIndex] = '}' then
        begin
          mState := TLineState.Code;
        end;
      TLineState.Paren:
        if (ALine[mIndex] = ')') and (ALine[mIndex - 1] = '*') and (mIndex - 1 > mParenAt + 1) then
        begin
          mState := TLineState.Code;
        end;
    end;
    Inc(mIndex);
  end;
  Result := mState = TLineState.Code;
end;

class function TDpccAutoOpen.TypedWord(const ALine: string; ACharacter: Integer): Integer;
var
  mStart: Integer;
begin
  Result := 0;
  if (ACharacter <= 0) or (ACharacter > Length(ALine)) then
  begin
    Exit;
  end;
  // Mitten in einem Wort (etwa beim Umbenennen): nicht öffnen.
  if (ACharacter < Length(ALine)) and TDpccWord.IsIdentifierChar(ALine[ACharacter + 1]) then
  begin
    Exit;
  end;
  mStart := TDpccWord.StartBefore(ALine, ACharacter);
  if mStart = ACharacter then
  begin
    Exit;
  end;
  // Zahl (1E5) bzw. Zahl mit Vorzeichen ($FF, #13, %101): kein Bezeichner.
  if CharInSet(ALine[mStart + 1], ['0'..'9']) then
  begin
    Exit;
  end;
  // Nach einem Punkt: Mitgliederliste, die kommt wie bisher über "." (auch Bereiche "1..Max").
  if (mStart > 0) and CharInSet(ALine[mStart], ['.', '$', '#', '%']) then
  begin
    Exit;
  end;
  if not InCode(ALine, mStart) then
  begin
    Exit;
  end;
  Result := ACharacter - mStart;
end;

class function TDpccAutoOpen.TriggerAllowed(AChar: Char; AOpenAfterDot: Boolean): Boolean;
begin
  Result := (AChar <> '.') or AOpenAfterDot;
end;

class function TDpccAutoOpen.DotTrigger(const ALine: string; ACharacter: Integer; AOpenAfterDot: Boolean): Boolean;
var
  mStart: Integer;
begin
  // Delphi 12, Betriebsart Plugin (siehe Kopf).
  Result := False;
  if not AOpenAfterDot or (ACharacter <= 0) or (ACharacter > Length(ALine)) or (ALine[ACharacter] <> '.') then
  begin
    Exit;
  end;
  // Bereich „..“ (1..Max): weder der zweite Punkt noch ein Punkt direkt vor einem weiteren.
  if ((ACharacter > 1) and (ALine[ACharacter - 1] = '.')) or
    ((ACharacter < Length(ALine)) and (ALine[ACharacter + 1] = '.')) then
  begin
    Exit;
  end;
  // Hinter einer Zahl (1., 1E5.) bzw. Zahl mit Vorzeichen ($FF., #13., %101.): Dezimalpunkt, keine Mitgliederliste.
  mStart := TDpccWord.StartBefore(ALine, ACharacter - 1);
  if mStart < ACharacter - 1 then
  begin
    if CharInSet(ALine[mStart + 1], ['0'..'9']) or ((mStart > 0) and CharInSet(ALine[mStart], ['$', '#', '%'])) then
    begin
      Exit;
    end;
  end;
  // Der Punkt selbst muss im Code stehen, nicht in Kommentar oder String dieser Zeile.
  Result := InCode(ALine, ACharacter - 1);
end;

class function TDpccAutoOpen.SignatureTrigger(const ALine: string; ACharacter: Integer;
  AParameterHints: Boolean): Boolean;
begin
  // Delphi 12, Betriebsart Plugin (siehe Kopf).
  Result := False;
  if not AParameterHints or (ACharacter <= 0) or (ACharacter > Length(ALine)) or
    not CharInSet(ALine[ACharacter], ['(', ',']) then
  begin
    Exit;
  end;
  // „(*“ beginnt einen Kommentar, keinen Aufruf.
  if (ALine[ACharacter] = '(') and (ACharacter < Length(ALine)) and (ALine[ACharacter + 1] = '*') then
  begin
    Exit;
  end;
  Result := InCode(ALine, ACharacter - 1);
end;

class function TDpccAutoOpen.XmlDocTrigger(const ALine: string; ACharacter: Integer): Boolean;
var
  mSlashes, mBefore: Integer;
  mAttribute: string;
begin
  Result := False;
  mSlashes := Pos('///', ALine);
  // Nur in einer Zeile, die mit "///" beginnt, und hinter den Schrägstrichen.
  if (ACharacter <= 0) or (ACharacter > Length(ALine)) or not TrimLeft(ALine).StartsWith('///') or
    (ACharacter <= mSlashes + 2) then
  begin
    Exit;
  end;
  if ALine[ACharacter] = '<' then
  begin
    Exit(True);
  end;
  if ALine[ACharacter] <> '"' then
  begin
    Exit;
  end;
  // name= bzw. cref= direkt vor dem Anführungszeichen, davor Leerraum (" name=" in "<param name=").
  mBefore := ACharacter - 1;
  mAttribute := LowerCase(Copy(ALine, mBefore - 4, 5));
  Result := (mBefore >= 6) and ((mAttribute = 'name=') or (mAttribute = 'cref=')) and
    CharInSet(ALine[mBefore - 5], [' ', #9]);
end;

class function TDpccAutoOpen.Action(ASource: TDpccCompletionSource; const ALine: string; ACharacter: Integer;
  AListOpen: Boolean; AMinChars: Integer): TDpccAutoOpenAction;
begin
  if ASource <> TDpccCompletionSource.Typing then
  begin
    // Strg+Leertaste und Auslösezeichen: wie bisher.
    Exit(TDpccAutoOpenAction.Query);
  end;
  if AListOpen then
  begin
    Result := TDpccAutoOpenAction.Filter;
  end
  else if (AMinChars > 0) and (TypedWord(ALine, ACharacter) >= AMinChars) then
  begin
    Result := TDpccAutoOpenAction.Query;
  end
  else
  begin
    Result := TDpccAutoOpenAction.None;
  end;
end;

{ TDpccTypingTracker }

function TDpccTypingTracker.Typed(const AFileName: string; ALine, ACharacter: Integer;
  const ALineText: string): Boolean;
var
  mOne: Boolean;
begin
  // Nur der Text zählt, nicht der vorige Cursor: Pfeiltasten und Mausklicks melden keine Änderung, der gemerkte
  // Cursor wäre dann veraltet.
  mOne := FValid and (ALine = FLine) and SameText(AFileName, FFileName) and
    (Length(ALineText) = Length(FLineText) + 1) and (ACharacter >= 1) and (ACharacter <= Length(ALineText)) and
    (Copy(ALineText, 1, ACharacter - 1) + Copy(ALineText, ACharacter + 1, MaxInt) = FLineText);
  // Das hinzugekommene Zeichen jeder Art merken (Added, eigene Auslöser unter Delphi 12).
  FAdded := #0;
  if mOne then
  begin
    FAdded := ALineText[ACharacter];
  end;
  Result := mOne and TDpccWord.IsIdentifierChar(ALineText[ACharacter]);
  FValid := True;
  FFileName := AFileName;
  FLine := ALine;
  FLineText := ALineText;
end;

procedure TDpccTypingTracker.Reset;
begin
  FValid := False;
  FFileName := '';
  FLine := 0;
  FLineText := '';
  FAdded := #0;
end;

end.
