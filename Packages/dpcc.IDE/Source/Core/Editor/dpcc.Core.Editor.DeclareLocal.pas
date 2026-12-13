unit dpcc.Core.Editor.DeclareLocal;

// Lokale Variable aus Zuweisung deklarieren, Teil des Befehls „Anweisung vervollständigen“ (Alt+Eingabe) ohne Open
// Tools API: die Antwort von dpcc/declareLocal lesen (EditsFromJson) und mit dem Ergebnis von TDpccCompleteStatement
// zu einem Satz Änderungen zusammenführen (Merge), den der Befehl als einen Rückgängig-Schritt schreibt.
// Die Deklaration steht immer vor der Zeile der Schreibmarke (var-Abschnitt, uses); die Änderungen von
// „Anweisung vervollständigen“ stehen dahinter. Die Schreibmarke rückt um die eingefügten Zeilen nach unten.
// Passt das nicht sicher (Überschneidung, falsche Reihenfolge, unlesbare Antwort), bleibt es beim Ergebnis von
// „Anweisung vervollständigen“ allein.
//
// Schalter: DWORD DeclareLocal unter HKCU\Software\dpcc\IdePlugin (TDpccPluginSettings.cDeclareLocalName), Vorgabe
// an, 0 = aus; bei jedem Tastendruck bzw. jeder Liste neu gelesen, ohne Zeile auf der Optionsseite.

interface

uses
  System.JSON,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Editor.CompleteStatement;

type
  TDpccDeclareLocal = class
  public const
    /// <summary>Anfrage an den Server (wie TLspSession.cDeclareLocalMethod).</summary>
    cMethod = 'dpcc/declareLocal';
    /// <summary>data.action des Listeneintrags „var Name: Typ anlegen“.</summary>
    cAction = 'declareLocal';
  public
    /// <summary>Änderungen aus der Antwort {"edits": [{"range", "newText"}]}; nil bei null, ohne edits oder bei
    /// einem unlesbaren Eintrag.</summary>
    class function EditsFromJson(AValue: TJSONValue): TArray<TDpccTextEdit>; static;
    /// <summary>ACompletion (Ergebnis für Zeile ALine, Spalte ACharacter) samt den Deklarations-Änderungen AEdits.
    /// AEdits müssen aufsteigend sein und vor ALine enden, sonst bleibt ACompletion unverändert.</summary>
    class function Merge(const ACompletion: TDpccStatementCompletion; const AEdits: TArray<TDpccTextEdit>;
      ALine, ACharacter: Integer): TDpccStatementCompletion; static;
    /// <summary>Zeilen, um die AEdits den Text danach verschieben (Umbrüche im neuen Text minus ersetzte).</summary>
    class function LineShift(const AEdits: TArray<TDpccTextEdit>): Integer; static;
    /// <summary>Sind AEdits aufsteigend, ohne Überschneidung und enden alle vor Zeile ALine (0-basiert)? Auch für
    /// die Deklarationen aus dpcc/callArguments (nicht bekannte Parameternamen als lokale Variablen).</summary>
    class function OrderedBefore(const AEdits: TArray<TDpccTextEdit>; ALine: Integer): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

/// <summary>Zahl der Zeilenumbrüche in AText (CRLF, LF und CR je einer).</summary>
function LineBreaks(const AText: string): Integer;
var
  mIndex: Integer;
begin
  Result := 0;
  mIndex := 1;
  while mIndex <= Length(AText) do
  begin
    if AText[mIndex] = #13 then
    begin
      Inc(Result);
      if (mIndex < Length(AText)) and (AText[mIndex + 1] = #10) then
      begin
        Inc(mIndex);
      end;
    end
    else if AText[mIndex] = #10 then
    begin
      Inc(Result);
    end;
    Inc(mIndex);
  end;
end;

/// <summary>Liegt A vor B (Zeile, dann Spalte)?</summary>
function Before(ALineA, ACharacterA, ALineB, ACharacterB: Integer): Boolean;
begin
  Result := (ALineA < ALineB) or ((ALineA = ALineB) and (ACharacterA <= ACharacterB));
end;

{ TDpccDeclareLocal }

class function TDpccDeclareLocal.EditsFromJson(AValue: TJSONValue): TArray<TDpccTextEdit>;
var
  mEdits: TJSONArray;
  mItem: TJSONValue;
  mEdit: TDpccTextEdit;
begin
  Result := nil;
  if not (AValue is TJSONObject) or not (TJSONObject(AValue).GetValue('edits') is TJSONArray) then
  begin
    Exit;
  end;
  mEdits := TJSONArray(TJSONObject(AValue).GetValue('edits'));
  for mItem in mEdits do
  begin
    mEdit := Default(TDpccTextEdit);
    if not ((mItem is TJSONObject) and mItem.TryGetValue<Integer>('range.start.line', mEdit.StartLine) and
      mItem.TryGetValue<Integer>('range.start.character', mEdit.StartCharacter) and
      mItem.TryGetValue<Integer>('range.end.line', mEdit.EndLine) and
      mItem.TryGetValue<Integer>('range.end.character', mEdit.EndCharacter) and
      mItem.TryGetValue<string>('newText', mEdit.NewText)) then
    begin
      Exit(nil);
    end;
    Result := Result + [mEdit];
  end;
end;

class function TDpccDeclareLocal.LineShift(const AEdits: TArray<TDpccTextEdit>): Integer;
var
  mEdit: TDpccTextEdit;
begin
  Result := 0;
  for mEdit in AEdits do
  begin
    Result := Result + LineBreaks(mEdit.NewText) - (mEdit.EndLine - mEdit.StartLine);
  end;
end;

class function TDpccDeclareLocal.OrderedBefore(const AEdits: TArray<TDpccTextEdit>; ALine: Integer): Boolean;
var
  mIndex: Integer;
begin
  Result := False;
  for mIndex := 0 to High(AEdits) do
  begin
    if not Before(AEdits[mIndex].StartLine, AEdits[mIndex].StartCharacter, AEdits[mIndex].EndLine,
      AEdits[mIndex].EndCharacter) or (AEdits[mIndex].EndLine >= ALine) or ((mIndex > 0) and
      not Before(AEdits[mIndex - 1].EndLine, AEdits[mIndex - 1].EndCharacter, AEdits[mIndex].StartLine,
      AEdits[mIndex].StartCharacter)) then
    begin
      Exit;
    end;
  end;
  Result := True;
end;

class function TDpccDeclareLocal.Merge(const ACompletion: TDpccStatementCompletion;
  const AEdits: TArray<TDpccTextEdit>; ALine, ACharacter: Integer): TDpccStatementCompletion;
var
  mShift: Integer;
begin
  Result := ACompletion;
  // Aufsteigend, ohne Überschneidung, alle vor der Zeile der Schreibmarke.
  if (Length(AEdits) = 0) or not OrderedBefore(AEdits, ALine) then
  begin
    Exit;
  end;
  // Die Änderungen von „Anweisung vervollständigen“ beginnen hinter der Deklaration.
  if (Length(ACompletion.Edits) > 0) and not (ACompletion.Edits[0].StartLine > AEdits[High(AEdits)].EndLine) then
  begin
    Exit;
  end;
  mShift := LineShift(AEdits);
  Result.Edits := AEdits + ACompletion.Edits;
  if ACompletion.Changed then
  begin
    Result.CursorLine := ACompletion.CursorLine + mShift;
    Result.CursorCharacter := ACompletion.CursorCharacter;
  end
  else
  begin
    Result.CursorLine := ALine + mShift;
    Result.CursorCharacter := ACharacter;
  end;
end;

end.
