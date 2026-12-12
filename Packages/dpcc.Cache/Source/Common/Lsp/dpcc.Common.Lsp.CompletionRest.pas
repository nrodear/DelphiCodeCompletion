unit dpcc.Common.Lsp.CompletionRest;

// Einfügen oder Ersetzen beim Übernehmen eines Eintrags, wenn rechts vom Cursor noch ein Teil des Bezeichners steht
// ("Fo|oBar", der Cursor steht nach "Fo"). Regel wie Zed (replace_suffix): Der Rest rechts wird nur ersetzt, wenn
// der gewählte Vorschlag mit ihm endet, Groß-/Kleinschreibung egal ("Fo|Bar" + FooBar → "FooBar",
// "TStringL|ist" + TStringList → "TStringList"). Sonst wird nur eingefügt, und der Rest bleibt stehen
// ("Fo|Bar" + Format → "Format|Bar"). Der Fall „Vorschlag = getippter Teil + Rest“ ist darin enthalten (ein solcher
// Vorschlag endet immer mit dem Rest) und braucht keine eigene Regel; er gilt auch bei unscharfem Treffer, wo der
// getippte Teil kein Anfang des Vorschlags ist ("fb|ar" + FooBar → "FooBar").
// Beide Wege rufen dieselbe Regel: das Plugin beim Einsetzen (dpcc.IDE.Completion.EditorCommit, ReplaceEnd über
// Name, Einfügetext und Text des textEdit) und der Server für Einträge, deren textEdit selbst über den Cursor hinaus
// reicht (uses-Namen, Namensvorschläge, Feld- und Parameternamen in Strings; FitRange).

interface

uses
  dpcc.Common.Documents.Contract;

type
  TCompletionRest = class
  public
    /// <summary>Zeichen eines Bezeichners: Buchstaben, Ziffern, "_" und alles über #127 (wie TDpccWord).</summary>
    class function IsNameChar(AChar: Char): Boolean; static;
    /// <summary>Rest des Bezeichners rechts von ACharacter (0-basiert, Zeichen vor dem Cursor) in ALine; '' ohne.
    /// </summary>
    class function After(const ALine: string; ACharacter: Integer): string; static;
    /// <summary>Passt der Rest ARest zum Vorschlag AProposal, endet AProposal also mit ARest (Groß-/Kleinschreibung
    /// egal)? False bei leerem Rest oder leerem Vorschlag.</summary>
    class function Fits(const AProposal, ARest: string): Boolean; static;
    /// <summary>Ende (0-basiert, exklusiv) des Bereichs, den das Übernehmen am Cursor ACharacter in ALine ersetzt:
    /// hinter dem Rest des Bezeichners, wenn einer der Texte in AProposals mit ihm endet (Fits), sonst ACharacter
    /// (nur einfügen). Ohne Rest ACharacter.</summary>
    class function ReplaceEnd(const ALine: string; ACharacter: Integer;
      const AProposals: array of string): Integer; static;
    /// <summary>Bereich eines textEdit, der in der Zeile des Cursors APosition hinter ihm endet: unverändert, wenn
    /// ANewText mit dem Stück zwischen Cursor und Ende endet (Fits); sonst endet er am Cursor, und das Stück bleibt
    /// stehen. Bereiche, die am Cursor enden, nicht über ihn reichen oder in einer anderen Zeile enden, bleiben
    /// unverändert. ALine ist der Text der Zeile des Cursors.</summary>
    class function FitRange(const ARange: TTextRange; const APosition: TTextPosition; const ALine,
      ANewText: string): TTextRange; static;
  end;

implementation

uses
  System.SysUtils;

{ TCompletionRest }

class function TCompletionRest.IsNameChar(AChar: Char): Boolean;
begin
  Result := CharInSet(AChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) or (Ord(AChar) > 127);
end;

class function TCompletionRest.After(const ALine: string; ACharacter: Integer): string;
var
  mStart, mStop: Integer;
begin
  mStart := ACharacter;
  if mStart < 0 then
  begin
    mStart := 0;
  end;
  mStop := mStart;
  while (mStop < Length(ALine)) and IsNameChar(ALine[mStop + 1]) do
  begin
    Inc(mStop);
  end;
  Result := Copy(ALine, mStart + 1, mStop - mStart);
end;

class function TCompletionRest.Fits(const AProposal, ARest: string): Boolean;
begin
  Result := (ARest <> '') and (Length(ARest) <= Length(AProposal)) and
    SameText(Copy(AProposal, Length(AProposal) - Length(ARest) + 1, Length(ARest)), ARest);
end;

class function TCompletionRest.ReplaceEnd(const ALine: string; ACharacter: Integer;
  const AProposals: array of string): Integer;
var
  mRest: string;
  mIndex: Integer;
begin
  Result := ACharacter;
  if Result < 0 then
  begin
    Result := 0;
  end;
  mRest := After(ALine, Result);
  if mRest = '' then
  begin
    Exit;
  end;
  for mIndex := Low(AProposals) to High(AProposals) do
  begin
    if Fits(AProposals[mIndex], mRest) then
    begin
      Exit(Result + Length(mRest));
    end;
  end;
end;

class function TCompletionRest.FitRange(const ARange: TTextRange; const APosition: TTextPosition; const ALine,
  ANewText: string): TTextRange;
var
  mRest: string;
begin
  Result := ARange;
  if (ARange.EndPos.Line <> APosition.Line) or (ARange.EndPos.Character <= APosition.Character) or
    (ARange.StartPos.Line > APosition.Line) or ((ARange.StartPos.Line = APosition.Line) and
    (ARange.StartPos.Character > APosition.Character)) then
  begin
    Exit;
  end;
  mRest := Copy(ALine, APosition.Character + 1, ARange.EndPos.Character - APosition.Character);
  if not Fits(ANewText, mRest) then
  begin
    Result.EndPos := APosition;
  end;
end;

end.
