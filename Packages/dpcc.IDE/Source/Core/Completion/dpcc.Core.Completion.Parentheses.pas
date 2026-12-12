unit dpcc.Core.Completion.Parentheses;

// Klammern beim Übernehmen (#430): Nach "Add(|)" verfolgt dpcc die
// automatisch eingefügte schließende Klammer in ihrer Zeile. Tippt man ")"
// direkt davor, wird die automatische übersprungen (entfernt), statt dass "))"
// entsteht. Jede Änderung der Zeile wird mit dem Stand davor verglichen:
// Einfügungen und Löschungen vor der Klammer verschieben sie; wird sie selbst
// gelöscht oder ändert sich mehr als ein Zeichen, endet die Verfolgung.
// Keine Klammern, wenn direkt ein Bezeichner folgt: Beim Übernehmen mitten im Wort bleibt ein Rest stehen, der
// nicht zum Eintrag passt (TCompletionRest, "Fo|Bar" + Format → "Format|Bar"); "Format(|)Bar" wäre falsch.
// Setzt dpcc die Klammern (OnCommit), öffnet das Plugin danach den Parameter-Hint auf demselben Weg wie nach
// getipptem "(" (TDpccEditorSignature.Invoke); ist er für diesen Aufruf schon offen, zieht Invoke nur den Parameter
// nach.
// Dazu der Auslöser für „Methode aus Aufruf anlegen“ (#472): "(" direkt
// hinter einem Bezeichner, der kein Schlüsselwort ist.
// Argumente vorbelegen (K2, Schritt 4a): Hat das Übernehmen "Name(|)" gesetzt und ist der Schalter
// ArgumentPlaceholders an, fragt das Plugin den Server nach Platzhaltern für das Innere der Klammer. Die Antwort
// kommt später; TDpccArgumentSpot merkt sich die Stelle gleich nach dem Übernehmen und entscheidet (Check), ob der
// Text noch eingesetzt wird: dieselbe Ansicht, dieselbe Zeile unverändert (also nichts zwischen den Klammern), der
// Cursor noch dazwischen, kein anderer Platzhalter-Modus, keine Liste. Body ist der Text mit Platzhaltern, der die
// automatische ")" ersetzt: Platzhalter, ")" und dahinter die Endposition $0.

interface

{$SCOPEDENUMS ON}

type
  /// <summary>Argumente vorbelegen (K2): Platzhalter einsetzen oder der Grund, warum nicht.</summary>
  TDpccArgumentsVerdict = (Insert, NoSnippet, OtherView, OtherLine, LineChanged, CaretMoved, PlaceholdersRunning,
    ListOpen);

  /// <summary>Argumente vorbelegen (K2): Stelle der automatisch gesetzten "()" gleich nach dem Übernehmen.</summary>
  TDpccArgumentSpot = record
    /// <summary>Zeile (1-basiert wie in der IDE).</summary>
    Line: Integer;
    /// <summary>Zeile, wie sie gleich nach dem Übernehmen aussah.</summary>
    Text: string;
    /// <summary>0-basierter Index der "(" in der Zeile; die ")" steht direkt dahinter.</summary>
    Open: Integer;
    /// <summary>Steht der Cursor (0-basiert ACharacter in AText) direkt zwischen "(" und ")"? Dann True und ASpot
    /// mit dieser Stelle.</summary>
    class function At(ALine: Integer; const AText: string; ACharacter: Integer;
      out ASpot: TDpccArgumentSpot): Boolean; static;
    /// <summary>Zeichen (0-basiert) zwischen den Klammern, zugleich Index der ")".</summary>
    function Inside: Integer;
    /// <summary>Darf ASnippet jetzt eingesetzt werden? ASameView: dieselbe Ansicht mit derselben Datei ist vorn;
    /// ALine, AText, ACharacter: Zeile, Zeilentext und Cursor (0-basiert) jetzt; APlaceholders: ein Platzhalter-Modus
    /// läuft; AListOpen: eine Liste ist offen oder wird gerade geholt. Geprüft in dieser Reihenfolge.</summary>
    function Check(const ASnippet: string; ASameView: Boolean; ALine: Integer; const AText: string;
      ACharacter: Integer; APlaceholders, AListOpen: Boolean): TDpccArgumentsVerdict;
    /// <summary>Text mit Platzhaltern an Stelle der automatischen ")": ASnippet, ")" und dahinter $0.</summary>
    class function Body(const ASnippet: string): string; static;
    /// <summary>Kurzer Grund fürs Diagnoselog.</summary>
    class function Name(AVerdict: TDpccArgumentsVerdict): string; static;
  end;

  TDpccAutoParen = record
    /// <summary>Zeile (1-basiert wie in der IDE); 0 = keine Verfolgung.</summary>
    Line: Integer;
    /// <summary>0-basierter Index der automatischen ")" in der Zeile.</summary>
    Close: Integer;
    /// <summary>Zeile, wie sie nach der letzten bekannten Änderung aussah.</summary>
    Text: string;
    class function Start(ALine, AClose: Integer; const AText: string): TDpccAutoParen; static;
    function Active: Boolean;
    procedure Stop;
    /// <summary>Neue Fassung ANew der Zeile: Lage nachführen. ARemoveAt: 0-basierter Index einer zu
    /// entfernenden ")" (die automatische nach einer getippten), sonst -1.</summary>
    procedure Update(const ANew: string; out ARemoveAt: Integer);
  private
    function FirstDifference(const ANew: string): Integer;
    /// <summary>Ein Zeichen an AIndex eingefügt: Lage nachführen; False beendet die Verfolgung (ARemoveAt: zu
    /// entfernende ")" oder -1).</summary>
    function Inserted(const ANew: string; AIndex: Integer; out ARemoveAt: Integer): Boolean;
    /// <summary>Ein Zeichen an AIndex gelöscht: Lage nachführen; False beendet die Verfolgung.</summary>
    function Deleted(const ANew: string; AIndex: Integer): Boolean;
  end;

  TDpccParentheses = class
  public
    /// <summary>Klammern ergänzen? Nur Routinen mit Parametern, nicht wenn schon "(" oder direkt ein Bezeichner
    /// folgt (stehen gebliebener Rest beim Übernehmen mitten im Wort).</summary>
    class function Wanted(AIsRoutine, AHasParameters: Boolean; ANextChar: Char): Boolean; static;
    /// <summary>Setzt dpcc beim Übernehmen eines Eintrags "(|)" und öffnet danach den Parameter-Hint (#430)?
    /// AEnabled: Option „Klammern bei Methoden ergänzen“; nicht über ein Commit-Zeichen (es bleibt stehen), nicht
    /// wenn der Einfügetext den Cursor selbst setzt ("$0") oder einen Bereich ersetzt (textEdit); sonst wie Wanted.
    /// Ohne gesetzte Klammern öffnet dpcc den Hint nach dem Übernehmen nicht.</summary>
    class function OnCommit(AEnabled, AByCommitChar, AOwnCaret, AHasTextEdit, AIsRoutine, AHasParameters: Boolean;
      ANextChar: Char): Boolean; static;
    /// <summary>Steht vor dem Cursor (0-basiert ACharacter in ALine) ein "(" direkt hinter einem Bezeichner, der
    /// kein Schlüsselwort ist? Dann fragt dpcc, ob es die Methode anlegen soll (#472).</summary>
    class function CallOpened(const ALine: string; ACharacter: Integer): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

/// <summary>Anfang (0-basiert) der Folge gleicher Zeichen, die an AIndex (0-basiert) in AText endet.</summary>
function RunStart(const AText: string; AIndex: Integer): Integer;
begin
  Result := AIndex;
  while (Result > 0) and (AText[Result] = AText[AIndex + 1]) do
  begin
    Dec(Result);
  end;
end;
{ TDpccAutoParen }

class function TDpccAutoParen.Start(ALine, AClose: Integer; const AText: string): TDpccAutoParen;
begin
  Result.Line := ALine;
  Result.Close := AClose;
  Result.Text := AText;
end;

function TDpccAutoParen.Active: Boolean;
begin
  Result := Line > 0;
end;

procedure TDpccAutoParen.Stop;
begin
  Line := 0;
  Close := -1;
  Text := '';
end;

function TDpccAutoParen.FirstDifference(const ANew: string): Integer;
begin
  Result := 0;
  while (Result < Length(Text)) and (Result < Length(ANew)) and (Text[Result + 1] = ANew[Result + 1]) do
  begin
    Inc(Result);
  end;
end;

function TDpccAutoParen.Inserted(const ANew: string; AIndex: Integer; out ARemoveAt: Integer): Boolean;
var
  mRunStart: Integer;
begin
  ARemoveAt := -1;
  // Ein Zeichen eingefügt; nur gültig, wenn der Rest gleich ist.
  if Copy(ANew, AIndex + 2, MaxInt) <> Copy(Text, AIndex + 1, MaxInt) then
  begin
    Exit(False);
  end;
  // Gleiche Zeichen davor: Die Einfügung kann irgendwo in dieser Folge liegen ("()" + ")" = "())").
  mRunStart := RunStart(ANew, AIndex);
  if (ANew[AIndex + 1] = ')') and (Close >= mRunStart) and (Close <= AIndex) then
  begin
    // ")" direkt vor der automatischen: eine der Klammern hinter dem Cursor entfernen.
    ARemoveAt := Close + 1;
    Exit(False);
  end;
  if AIndex <= Close then
  begin
    Inc(Close);
  end;
  Result := True;
end;

function TDpccAutoParen.Deleted(const ANew: string; AIndex: Integer): Boolean;
var
  mRunStart: Integer;
begin
  if Copy(ANew, AIndex + 1, MaxInt) <> Copy(Text, AIndex + 2, MaxInt) then
  begin
    Exit(False);
  end;
  // Gelöscht in einer Folge gleicher Zeichen, zu der die automatische Klammer gehört: nicht eindeutig, aufhören.
  mRunStart := RunStart(Text, AIndex);
  if (Close >= mRunStart) and (Close <= AIndex) and (Text[AIndex + 1] = ')') then
  begin
    Exit(False);
  end;
  if AIndex < Close then
  begin
    Dec(Close);
  end;
  Result := True;
end;

procedure TDpccAutoParen.Update(const ANew: string; out ARemoveAt: Integer);
var
  mIndex: Integer;
  mKeep: Boolean;
begin
  ARemoveAt := -1;
  if not Active then
  begin
    Exit;
  end;
  // Erste Abweichung (0-basiert).
  mIndex := FirstDifference(ANew);
  if Length(ANew) = Length(Text) + 1 then
  begin
    mKeep := Inserted(ANew, mIndex, ARemoveAt);
  end
  else if Length(ANew) = Length(Text) - 1 then
  begin
    mKeep := Deleted(ANew, mIndex);
  end
  else
  begin
    mKeep := ANew = Text;
  end;
  if mKeep then
  begin
    Text := ANew;
  end;
  if not mKeep or (Close < 0) or (Close >= Length(Text)) or (Text[Close + 1] <> ')') then
  begin
    Stop;
  end;
end;

{ TDpccArgumentSpot }

class function TDpccArgumentSpot.At(ALine: Integer; const AText: string; ACharacter: Integer;
  out ASpot: TDpccArgumentSpot): Boolean;
begin
  ASpot := Default(TDpccArgumentSpot);
  Result := (ACharacter >= 1) and (ACharacter < Length(AText)) and (AText[ACharacter] = '(') and
    (AText[ACharacter + 1] = ')');
  if Result then
  begin
    ASpot.Line := ALine;
    ASpot.Text := AText;
    ASpot.Open := ACharacter - 1;
  end;
end;

function TDpccArgumentSpot.Inside: Integer;
begin
  Result := Open + 1;
end;

function TDpccArgumentSpot.Check(const ASnippet: string; ASameView: Boolean; ALine: Integer; const AText: string;
  ACharacter: Integer; APlaceholders, AListOpen: Boolean): TDpccArgumentsVerdict;
begin
  if Trim(ASnippet) = '' then
  begin
    Result := TDpccArgumentsVerdict.NoSnippet;
  end
  else if not ASameView then
  begin
    Result := TDpccArgumentsVerdict.OtherView;
  end
  else if ALine <> Line then
  begin
    Result := TDpccArgumentsVerdict.OtherLine;
  end
  // Unveränderte Zeile: Zwischen den Klammern steht noch nichts, auch die ")" ist noch da.
  else if AText <> Text then
  begin
    Result := TDpccArgumentsVerdict.LineChanged;
  end
  else if ACharacter <> Inside then
  begin
    Result := TDpccArgumentsVerdict.CaretMoved;
  end
  else if APlaceholders then
  begin
    Result := TDpccArgumentsVerdict.PlaceholdersRunning;
  end
  else if AListOpen then
  begin
    Result := TDpccArgumentsVerdict.ListOpen;
  end
  else
  begin
    Result := TDpccArgumentsVerdict.Insert;
  end;
end;

class function TDpccArgumentSpot.Body(const ASnippet: string): string;
begin
  Result := ASnippet + ')$0';
end;

class function TDpccArgumentSpot.Name(AVerdict: TDpccArgumentsVerdict): string;
const
  cNames: array[TDpccArgumentsVerdict] of string = ('einsetzen', 'kein Platzhaltertext', 'andere Ansicht',
    'andere Zeile', 'Zeile geändert', 'Cursor nicht mehr zwischen den Klammern', 'Platzhalter-Modus läuft schon',
    'Liste offen');
begin
  Result := cNames[AVerdict];
end;

{ TDpccParentheses }

class function TDpccParentheses.Wanted(AIsRoutine, AHasParameters: Boolean; ANextChar: Char): Boolean;
begin
  Result := AIsRoutine and AHasParameters and (ANextChar <> '(') and
    not (CharInSet(ANextChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) or (Ord(ANextChar) > 127));
end;

class function TDpccParentheses.OnCommit(AEnabled, AByCommitChar, AOwnCaret, AHasTextEdit, AIsRoutine,
  AHasParameters: Boolean; ANextChar: Char): Boolean;
begin
  Result := AEnabled and not AByCommitChar and not AOwnCaret and not AHasTextEdit and
    Wanted(AIsRoutine, AHasParameters, ANextChar);
end;

class function TDpccParentheses.CallOpened(const ALine: string; ACharacter: Integer): Boolean;
const
  cKeywords: array[0..22] of string = ('if', 'while', 'until', 'not', 'and', 'or', 'xor', 'then', 'do', 'of', 'in',
    'case', 'div', 'mod', 'procedure', 'function', 'array', 'set', 'record', 'with', 'is', 'as', 'inherited');
var
  mStart, mIndex: Integer;
  mWord: string;
begin
  Result := False;
  if (ACharacter < 2) or (ACharacter > Length(ALine)) or (ALine[ACharacter] <> '(') then
  begin
    Exit;
  end;
  mStart := ACharacter - 1;
  while (mStart >= 1) and CharInSet(ALine[mStart], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
  begin
    Dec(mStart);
  end;
  mWord := Copy(ALine, mStart + 1, ACharacter - 1 - mStart);
  if (mWord = '') or CharInSet(mWord[1], ['0'..'9']) then
  begin
    Exit;
  end;
  for mIndex := Low(cKeywords) to High(cKeywords) do
  begin
    if SameText(mWord, cKeywords[mIndex]) then
    begin
      Exit;
    end;
  end;
  // Kein Kommentar und kein String davor in der Zeile.
  if (Pos('//', Copy(ALine, 1, mStart)) > 0) or Odd(Length(Copy(ALine, 1, mStart)) -
    Length(StringReplace(Copy(ALine, 1, mStart), '''', '', [rfReplaceAll]))) then
  begin
    Exit;
  end;
  Result := True;
end;

end.
