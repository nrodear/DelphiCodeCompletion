unit dpcc.Common.Editing.RoutineBody;

// Gemeinsame Bausteine der Refactorings im Rumpf einer Routine (#50): Routine
// und Anweisung an einer Stelle finden, Anweisungslisten erkennen (nur dort
// darf eine neue Anweisung davor stehen), Text eines Knotens, Einrückung,
// eindeutige Namen und neue Einträge im var- bzw. const-Abschnitt der Routine,
// Mitglieder und Felder einer Klasse.
// Ohne Namensauflösung; die Aufrufer bringen sie bei Bedarf mit.

interface

uses
  System.SysUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Pascal.SyntaxTree;

type
  TRoutineBody = class
  public
    /// <summary>Innerste Routine, deren Rumpf (begin … end) AOffset enthält; nil sonst.</summary>
    class function RoutineAt(ATree: TSyntaxTree; AOffset: Integer): TSyntaxNode; static;
    /// <summary>Anweisungsblock einer Routine; nil ohne.</summary>
    class function BodyOf(ARoutine: TSyntaxNode): TSyntaxNode; static;
    /// <summary>Innerster Knoten unter ARoot, der AFirst..ALast (Offsets) ganz enthält.</summary>
    class function Enclosing(ARoot: TSyntaxNode; AFirst, ALast: Integer): TSyntaxNode; static;
    /// <summary>ANode liegt in AAncestor (oder ist es).</summary>
    class function Within(ANode, AAncestor: TSyntaxNode): Boolean; static;
    /// <summary>Quelltext eines Knotens.</summary>
    class function TextOf(const AText: string; ANode: TSyntaxNode): string; static;
    /// <summary>Eine Einrückungsstufe nach AStyle.</summary>
    class function IndentUnit(const AStyle: TFormatStyle): string; static;
    /// <summary>ABase, sonst ABase2, ABase3 …, bis kein Bezeichner im Text so heißt (Mitglieder hinter einem Punkt
    /// zählen nicht).</summary>
    class function UniqueName(const ATokens: TArray<TPascalToken>; const ABase: string): string; static;
    /// <summary>Index des ersten Tokens ab AOffset; Length(ATokens) dahinter.</summary>
    class function TokenAt(const ATokens: TArray<TPascalToken>; AOffset: Integer): Integer; static;
    /// <summary>Nächstes bzw. vorheriges Token ohne Kommentare und Direktiven; -1 bzw. Length ohne.</summary>
    class function NextToken(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer; static;
    class function PreviousToken(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer; static;
    /// <summary>Text, dessen Zeilen ab der zweiten um ARemove gekürzt (soweit vorhanden) und um AAdd ergänzt
    /// sind; die erste Zeile bekommt nur AAdd.</summary>
    class function Reindent(const ABlock, ARemove, AAdd, ALineBreak: string): string; static;
    /// <summary>Rumpf (class, record oder object) des Typs AName in der Datei; nil ohne.</summary>
    class function TypeBody(ARoot: TSyntaxNode; const AName: string): TSyntaxNode; static;
    /// <summary>Namen der Mitglieder (Felder, Methoden, Properties) der Typdeklaration ABody.</summary>
    class function MemberNames(ABody: TSyntaxNode): TArray<string>; static;
    /// <summary>Sichtbarkeit des Mitglieds AMember in ABody klein geschrieben ('' ohne Abschnitt).</summary>
    class function VisibilityOf(ABody, AMember: TSyntaxNode): string; static;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Common.Pascal.TokenCursor,
  dpcc.Text.Lines;

{ TRoutineBody }

class function TRoutineBody.BodyOf(ARoutine: TSyntaxNode): TSyntaxNode;
begin
  Result := nil;
  if ARoutine <> nil then
  begin
    Result := ARoutine.FindChild(TSyntaxKind.Block);
  end;
end;

/// <summary>Kind von ANode, das AOffset enthält (Ende eingeschlossen); nil ohne.</summary>
function ChildAt(ANode: TSyntaxNode; AOffset: Integer): TSyntaxNode;
var
  mIndex: Integer;
begin
  for mIndex := 0 to ANode.ChildCount - 1 do
  begin
    if (ANode[mIndex].StartOffset <= AOffset) and (AOffset <= ANode[mIndex].EndOffset) then
    begin
      Exit(ANode[mIndex]);
    end;
  end;
  Result := nil;
end;

/// <summary>Liegt AOffset im Rumpf der Routine ARoutine?</summary>
function InRoutineBody(ARoutine: TSyntaxNode; AOffset: Integer): Boolean;
var
  mBody: TSyntaxNode;
begin
  mBody := TRoutineBody.BodyOf(ARoutine);
  Result := (mBody <> nil) and (mBody.StartOffset <= AOffset) and (AOffset <= mBody.EndOffset);
end;

class function TRoutineBody.RoutineAt(ATree: TSyntaxTree; AOffset: Integer): TSyntaxNode;
var
  mNode: TSyntaxNode;
begin
  Result := nil;
  if (ATree = nil) or (ATree.Root = nil) then
  begin
    Exit;
  end;
  mNode := ChildAt(ATree.Root, AOffset);
  while mNode <> nil do
  begin
    if (mNode.Kind = TSyntaxKind.RoutineDecl) and InRoutineBody(mNode, AOffset) then
    begin
      Result := mNode;
    end;
    mNode := ChildAt(mNode, AOffset);
  end;
end;

class function TRoutineBody.Enclosing(ARoot: TSyntaxNode; AFirst, ALast: Integer): TSyntaxNode;
var
  mNode: TSyntaxNode;
  mIndex: Integer;
  mDescended: Boolean;
begin
  Result := ARoot;
  mNode := ARoot;
  repeat
    mDescended := False;
    for mIndex := 0 to mNode.ChildCount - 1 do
    begin
      if (mNode[mIndex].StartOffset <= AFirst) and (ALast <= mNode[mIndex].EndOffset) then
      begin
        mNode := mNode[mIndex];
        Result := mNode;
        mDescended := True;
        Break;
      end;
    end;
  until not mDescended;
end;

class function TRoutineBody.Within(ANode, AAncestor: TSyntaxNode): Boolean;
begin
  while ANode <> nil do
  begin
    if ANode = AAncestor then
    begin
      Exit(True);
    end;
    ANode := ANode.Parent;
  end;
  Result := False;
end;

class function TRoutineBody.TextOf(const AText: string; ANode: TSyntaxNode): string;
begin
  Result := Copy(AText, ANode.StartOffset + 1, ANode.EndOffset - ANode.StartOffset);
end;

class function TRoutineBody.IndentUnit(const AStyle: TFormatStyle): string;
begin
  if AStyle.UseTabs then
  begin
    Result := #9;
  end
  else if AStyle.IndentSize > 0 then
  begin
    Result := StringOfChar(' ', AStyle.IndentSize);
  end
  else
  begin
    Result := '  ';
  end;
end;

class function TRoutineBody.UniqueName(const ATokens: TArray<TPascalToken>; const ABase: string): string;

  function Taken(const AName: string): Boolean;
  var
    mIndex, mBefore: Integer;
  begin
    // Namen hinter einem Punkt (Liste.Count) sind Mitglieder und kollidieren nicht.
    for mIndex := 0 to High(ATokens) do
    begin
      if (ATokens[mIndex].Kind = TPascalTokenKind.Identifier) and SameText(ATokens[mIndex].Text, AName) then
      begin
        mBefore := PreviousToken(ATokens, mIndex);
        if (mBefore < 0) or not ATokens[mBefore].IsSymbol('.') then
        begin
          Exit(True);
        end;
      end;
    end;
    Result := False;
  end;

var
  mNumber: Integer;
begin
  Result := ABase;
  mNumber := 1;
  while Taken(Result) do
  begin
    Inc(mNumber);
    Result := ABase + IntToStr(mNumber);
  end;
end;

class function TRoutineBody.TokenAt(const ATokens: TArray<TPascalToken>; AOffset: Integer): Integer;
begin
  Result := TSyntaxTree.FirstTokenOf(ATokens, AOffset);
end;

class function TRoutineBody.NextToken(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex + 1;
  while (Result <= High(ATokens)) and IsTrivia(ATokens[Result]) do
  begin
    Inc(Result);
  end;
end;

class function TRoutineBody.PreviousToken(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex - 1;
  while (Result >= 0) and IsTrivia(ATokens[Result]) do
  begin
    Dec(Result);
  end;
end;

class function TRoutineBody.Reindent(const ABlock, ARemove, AAdd, ALineBreak: string): string;
var
  mLines: TArray<string>;
  mIndex: Integer;
  mLine: string;
begin
  mLines := TTextLines.SplitLines(ABlock);
  Result := '';
  for mIndex := 0 to High(mLines) do
  begin
    mLine := mLines[mIndex];
    if mIndex > 0 then
    begin
      Result := Result + ALineBreak;
      if StartsStr(ARemove, mLine) then
      begin
        mLine := Copy(mLine, Length(ARemove) + 1, MaxInt);
      end
      else
      begin
        mLine := TrimLeft(mLine);
      end;
    end;
    if Trim(mLine) <> '' then
    begin
      Result := Result + AAdd + mLine;
    end;
  end;
end;

/// <summary>Rumpf einer Typdeklaration: class, record oder object; nil ohne.</summary>
function BodyOfType(ADecl: TSyntaxNode): TSyntaxNode;
begin
  Result := ADecl.FindChild(TSyntaxKind.ClassType);
  if Result = nil then
  begin
    Result := ADecl.FindChild(TSyntaxKind.RecordType);
  end;
  if Result = nil then
  begin
    Result := ADecl.FindChild(TSyntaxKind.ObjectType);
  end;
end;

class function TRoutineBody.TypeBody(ARoot: TSyntaxNode; const AName: string): TSyntaxNode;
var
  mName: string;
  mFound: TSyntaxNode;
begin
  Result := nil;
  if ARoot = nil then
  begin
    Exit;
  end;
  mName := AName;
  // Search statt Rekursion.
  mFound := ARoot.Search(
    function(ANode: TSyntaxNode): TSyntaxSearchStep
    begin
      Result := TSyntaxSearchStep.Descend;
      if (ANode.Kind = TSyntaxKind.TypeDecl) and (SameText(ANode.Name, mName) or StartsText(mName + '<', ANode.Name)) and
        (BodyOfType(ANode) <> nil) then
      begin
        Result := TSyntaxSearchStep.Found;
      end;
    end);
  if mFound <> nil then
  begin
    Result := BodyOfType(mFound);
  end;
end;

class function TRoutineBody.MemberNames(ABody: TSyntaxNode): TArray<string>;
var
  mIndex: Integer;
  mName: string;
begin
  Result := nil;
  for mIndex := 0 to ABody.ChildCount - 1 do
  begin
    if ABody[mIndex].Kind in [TSyntaxKind.RoutineHeader, TSyntaxKind.Field, TSyntaxKind.PropertyDecl] then
    begin
      for mName in ABody[mIndex].Name.Split([',']) do
      begin
        Result := Result + [Trim(mName)];
      end;
    end;
  end;
end;

class function TRoutineBody.VisibilityOf(ABody, AMember: TSyntaxNode): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := 0 to ABody.ChildCount - 1 do
  begin
    if ABody[mIndex] = AMember then
    begin
      Exit;
    end;
    if ABody[mIndex].Kind = TSyntaxKind.Visibility then
    begin
      Result := LowerCase(ABody[mIndex].Name);
    end;
  end;
end;

end.
