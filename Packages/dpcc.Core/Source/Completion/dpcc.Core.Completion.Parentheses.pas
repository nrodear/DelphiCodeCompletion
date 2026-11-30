unit dpcc.Core.Completion.Parentheses;

// Klammern beim Übernehmen (#430): Nach "Add(|)" verfolgt dpcc die
// automatisch eingefügte schließende Klammer in ihrer Zeile. Tippt man ")"
// direkt davor, wird die automatische übersprungen (entfernt), statt dass "))"
// entsteht. Jede Änderung der Zeile wird mit dem Stand davor verglichen:
// Einfügungen und Löschungen vor der Klammer verschieben sie; wird sie selbst
// gelöscht oder ändert sich mehr als ein Zeichen, endet die Verfolgung.
// Setzt dpcc die Klammern (OnCommit), öffnet das Plugin danach den Parameter-Hint auf demselben Weg wie nach
// getipptem "(" (TDpccEditorSignature.Invoke); ist er für diesen Aufruf schon offen, zieht Invoke nur den Parameter
// nach.
// Dazu der Auslöser für „Methode aus Aufruf anlegen“ (#472): "(" direkt
// hinter einem Bezeichner, der kein Schlüsselwort ist.

interface

type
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
    /// <summary>Klammern ergänzen? Nur Routinen mit Parametern, nicht wenn schon "(" folgt.</summary>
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

{ TDpccParentheses }

class function TDpccParentheses.Wanted(AIsRoutine, AHasParameters: Boolean; ANextChar: Char): Boolean;
begin
  Result := AIsRoutine and AHasParameters and (ANextChar <> '(');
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
