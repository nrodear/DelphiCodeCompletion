unit dpcc.Common.Editing.DeclareLocal;

// Lokale Variable aus Zuweisung deklarieren, Teil ohne Namensauflösung: die Stelle "Name := Ausdruck;" in einer
// Routine erkennen und die Deklaration "Name: Typ;" im var-Abschnitt dieser Routine planen. Ob der Name schon bekannt
// ist und welchen Typ der Ausdruck hat, bestimmt dpcc.Common.Lsp.Completion.DeclareLocal über die Namensauflösung.
//
// Stelle (SiteAt):
//   - Der Name ist das erste Code-Token seiner Zeile: ein Bezeichner (kein reserviertes Wort, kein &-Name, weder
//     Result noch Self), direkt dahinter ":=".
//   - Der Baum hat dort eine Zuweisung mit genau diesem Namen als Ziel; ihre rechte Seite ist nicht leer, endet in
//     derselben Zeile und enthält keinen Syntaxfehler. Hinter der Anweisung (samt ";") steht in der Zeile kein weiterer
//     Code.
//   - Sie steht im Rumpf einer Routine (begin … end); zwischen ihr und der Routine liegt weder with noch eine anonyme
//     Methode. Außerhalb von Routinen (initialization, Hauptprogramm) gilt die Stelle nicht.
//   - Line (Befehl „Anweisung vervollständigen“): Schreibmarke irgendwo in der Zeile. List (Liste): Schreibmarke direkt
//     hinter dem Namen oder hinter dem Ende der Anweisung, dazwischen nur Leerraum.
//
// Einfügestelle (DeclarationEdit):
//   - Mit var-Abschnitt (der letzte der Routine vor begin): eine neue Zeile hinter dessen letzter Deklaration,
//     eingerückt wie seine erste Deklaration. Steht hinter dem Abschnitt in derselben Zeile noch Code oder beginnt dort
//     ein mehrzeiliger Kommentar, gibt es keine Einfügestelle.
//   - Ohne var-Abschnitt: vor der Zeile mit begin "var" in der Einrückung von begin, darunter der Eintrag eine Stufe
//     tiefer. Die Stufe ist der Abstand der ersten Anweisung des Rumpfs zu begin; ohne sie ein Tab, wenn begin mit
//     Tabs eingerückt ist, sonst zwei Leerzeichen. begin muss das erste Code-Token seiner Zeile sein.
//   - Kein Inline-var. Zeilenende wie in der Datei: CRLF, wenn sie eines enthält, sonst LF.
//   - NameEdit (Argument eines Aufrufs, Listeneintrag „var Name: Typ anlegen“ von
//     dpcc.Common.Lsp.Completion.DeclareLocal): Hat die letzte Deklaration des var-Abschnitts denselben Typ und besteht
//     sie nur aus Namen und einem Typnamen, kommt der neue Name hinter ihren letzten ("Year: Word;" wird
//     "Year, Month: Word;"), solange die Zeile nicht länger als cMaxDeclarationLine wird; sonst eine neue Zeile wie
//     oben. RoutineAt sucht die Routine zu einer Stelle im Rumpf nach denselben Regeln wie SiteAt (kein with, keine
//     anonyme Methode dazwischen).
//
// Konstante (ConstEdit, Listeneintrag „const Name = Wert anlegen“ am Argument eines Aufrufs): "Name = Wert;" als neue
// Zeile am Ende des letzten const-Abschnitts der Routine vor begin (resourcestring zählt nicht), sonst als neuer
// const-Abschnitt vor der Zeile mit begin; Einrückung und Zeilenende wie beim var-Abschnitt.
//
// Typtexte (IsDeclarableType): ein Name, auch mit Punkten, wahlweise mit Typargumenten aus solchen Namen
// (TList<TKunde>, TDictionary<string, Integer>); keine Typbeschreibungen wie array of, set of, ^T, procedure,
// string[10].

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.SyntaxTree;

type
  /// <summary>Wo die Schreibmarke stehen darf: Line irgendwo in der Zeile der Zuweisung (Befehl „Anweisung
  /// vervollständigen“), List direkt hinter dem Namen vor ":=" oder hinter dem Ende der Zuweisung (Liste).</summary>
  TDeclareLocalMode = (Line, List);

  /// <summary>Zuweisung an einen Namen, der vielleicht noch zu deklarieren ist.</summary>
  TDeclareLocalSite = record
    /// <summary>Name wie im Quelltext.</summary>
    Name: string;
    NameRange: TTextRange;
    /// <summary>Knoten der Zuweisung (AssignStatement), ihrer rechten Seite und der umgebenden Routine (RoutineDecl).
    /// </summary>
    Statement: TSyntaxNode;
    Value: TSyntaxNode;
    Routine: TSyntaxNode;
    /// <summary>Hinter dem letzten Zeichen der Anweisung, samt ";" in derselben Zeile.</summary>
    StatementEnd: TTextPosition;
  end;

  TDeclareLocal = class
  public const
    /// <summary>Längste Zeile, die NameEdit durch einen weiteren Namen entstehen lässt.</summary>
    cMaxDeclarationLine = 120;
  public
    /// <summary>Zuweisung an einen Namen an APosition (0-basiert, UTF-16) nach den Regeln von AMode; False, wenn die
    /// Stelle nicht sicher passt.</summary>
    class function SiteAt(ATree: TSyntaxTree; const AText: string; const APosition: TTextPosition;
      AMode: TDeclareLocalMode; out ASite: TDeclareLocalSite): Boolean; static;
    /// <summary>Einfügung von "Name: ATypeText;" in die Routine von ASite: am Ende des var-Abschnitts bzw. als neuer
    /// var-Abschnitt vor begin. False ohne sichere Einfügestelle.</summary>
    class function DeclarationEdit(ATree: TSyntaxTree; const AText: string; const ASite: TDeclareLocalSite;
      const ATypeText: string; out AEdit: TTextEdit): Boolean; static;
    /// <summary>Wie DeclarationEdit für die Zeilen ADeclarations ("A, B: Word;") in der Routine ARoutine
    /// (RoutineDecl mit Rumpf); False ohne Zeilen oder ohne sichere Einfügestelle.</summary>
    class function DeclarationsEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
      const ADeclarations: TArray<string>; out AEdit: TTextEdit): Boolean; static;
    /// <summary>Routine (RoutineDecl), in deren Rumpf zwischen begin und end AOffset liegt; nil außerhalb einer
    /// Routine (initialization, Hauptprogramm) und wenn dazwischen with oder eine anonyme Methode steht.</summary>
    class function RoutineAt(ATree: TSyntaxTree; AOffset: Integer): TSyntaxNode; static;
    /// <summary>Einfügung des Namens AName vom Typ ATypeText in die Routine ARoutine (RoutineDecl mit Rumpf): hinter
    /// den letzten Namen der letzten var-Deklaration, wenn sie denselben Typ hat ("Year: Word;" wird
    /// "Year, Month: Word;"), sonst als neue Zeile wie DeclarationsEdit. False ohne sichere Einfügestelle.</summary>
    class function NameEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
      const AName, ATypeText: string; out AEdit: TTextEdit): Boolean; static;
    /// <summary>Einfügung der Konstante "AName = AValue;" in die Routine ARoutine (RoutineDecl mit Rumpf): am Ende
    /// ihres const-Abschnitts bzw. als neuer const-Abschnitt vor begin. False ohne sichere Einfügestelle.</summary>
    class function ConstEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
      const AName, AValue: string; out AEdit: TTextEdit): Boolean; static;
    /// <summary>Ist ATypeText ein Typname, den eine Deklaration so übernehmen kann (Name, auch qualifiziert, wahlweise
    /// mit Typargumenten)?</summary>
    class function IsDeclarableType(const ATypeText: string): Boolean; static;
    /// <summary>"AName: ATypeText;"</summary>
    class function Declaration(const AName, ATypeText: string): string; static;
    /// <summary>"AName = AValue;"</summary>
    class function ConstDeclaration(const AName, AValue: string): string; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Character,
  dpcc.Text.Lines,
  dpcc.Common.Pascal.Contract;

const
  /// <summary>Namen, die nie als neue Variable gelten.</summary>
  cReservedNames: array[0..1] of string = ('Result', 'Self');
  /// <summary>Wörter, die in einem Typtext eine Typbeschreibung statt eines Namens bedeuten.</summary>
  cTypeWords: array[0..13] of string = ('array', 'set', 'of', 'record', 'class', 'object', 'interface',
    'procedure', 'function', 'reference', 'packed', 'file', 'nil', 'type');
  /// <summary>Grenze für verschachtelte Typargumente.</summary>
  cMaxTypeDepth = 8;

function IsCode(const AToken: TPascalToken): Boolean;
begin
  Result := not (AToken.Kind in [TPascalTokenKind.Comment, TPascalTokenKind.Directive]);
end;

/// <summary>Erstes Code-Token ab AIndex; Length(ATokens) ohne.</summary>
function NextCode(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex;
  while (Result < Length(ATokens)) and not IsCode(ATokens[Result]) do
  begin
    Inc(Result);
  end;
end;

/// <summary>Letztes Code-Token bis AIndex; -1 ohne.</summary>
function PreviousCode(const ATokens: TArray<TPascalToken>; AIndex: Integer): Integer;
begin
  Result := AIndex;
  while (Result >= 0) and not IsCode(ATokens[Result]) do
  begin
    Dec(Result);
  end;
end;

/// <summary>Text der Zeile ALine ohne Zeilenende.</summary>
function LineOf(const ALines: TLineTable; const AText: string; ALine: Integer): string;
begin
  Result := Copy(AText, ALines.LineStart(ALine) + 1, ALines.LineContentEnd(ALine) - ALines.LineStart(ALine));
end;

/// <summary>Leerraum vor Spalte ACharacter der Zeile ALineText; steht dort anderes, so viele Leerzeichen.</summary>
function IndentBefore(const ALineText: string; ACharacter: Integer): string;
begin
  Result := Copy(ALineText, 1, ACharacter);
  if Trim(Result) <> '' then
  begin
    Result := StringOfChar(' ', ACharacter);
  end;
end;

/// <summary>Zuweisung, die genau an AOffset beginnt; nil ohne.</summary>
function StatementAt(ATree: TSyntaxTree; AOffset: Integer): TSyntaxNode;
begin
  Result := ATree.Root.Search(
    function(ANode: TSyntaxNode): TSyntaxSearchStep
    begin
      if (ANode.Kind = TSyntaxKind.AssignStatement) and (ANode.StartOffset = AOffset) then
      begin
        Result := TSyntaxSearchStep.Found;
      end
      else if (ANode.Parent = nil) or (ANode.EndOffset <= ANode.StartOffset) or
        ((ANode.StartOffset <= AOffset) and (AOffset < ANode.EndOffset)) then
      begin
        Result := TSyntaxSearchStep.Descend;
      end
      else
      begin
        Result := TSyntaxSearchStep.Skip;
      end;
    end);
end;

/// <summary>Steckt in ANode ein Syntaxfehler (Knoten der Art Error)?</summary>
function HasError(ANode: TSyntaxNode): Boolean;
begin
  Result := ANode.Search(
    function(AChild: TSyntaxNode): TSyntaxSearchStep
    begin
      if AChild.Kind = TSyntaxKind.Error then
      begin
        Result := TSyntaxSearchStep.Found;
      end
      else
      begin
        Result := TSyntaxSearchStep.Descend;
      end;
    end) <> nil;
end;

/// <summary>Umgebende Routine der Anweisung AStatement; nil außerhalb einer Routine, bei with oder anonymer Methode
/// dazwischen und bei einer Routine ohne begin … end.</summary>
function RoutineOf(AStatement: TSyntaxNode): TSyntaxNode;
begin
  Result := AStatement.Parent;
  while Result <> nil do
  begin
    if Result.Kind in [TSyntaxKind.WithStatement, TSyntaxKind.AnonymousMethod] then
    begin
      Exit(nil);
    end;
    if Result.Kind = TSyntaxKind.RoutineDecl then
    begin
      Break;
    end;
    Result := Result.Parent;
  end;
  if (Result <> nil) and (Result.FindChild(TSyntaxKind.Block) = nil) then
  begin
    Result := nil;
  end;
end;

/// <summary>Steht in der Zeile ALine ab dem Token AIndex nichts (auch kein Kommentar) vor ACharacter?</summary>
function NothingBefore(const ATokens: TArray<TPascalToken>; AIndex, ALine, ACharacter: Integer): Boolean;
begin
  Result := (AIndex >= Length(ATokens)) or (ATokens[AIndex].StartPos.Line <> ALine) or
    (ATokens[AIndex].StartPos.Character >= ACharacter);
end;

{ TDeclareLocal }

class function TDeclareLocal.SiteAt(ATree: TSyntaxTree; const AText: string; const APosition: TTextPosition;
  AMode: TDeclareLocalMode; out ASite: TDeclareLocalSite): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mLines: TLineTable;
  mName, mAssign, mEnd, mAfter, mEndOffset: Integer;
  mTarget: TSyntaxNode;
  mAtName, mAtEnd: Boolean;
begin
  ASite := Default(TDeclareLocalSite);
  Result := False;
  if (ATree = nil) or (ATree.Root = nil) or (APosition.Line < 0) then
  begin
    Exit;
  end;
  mTokens := ATree.Tokens;
  mLines := TLineTable.Build(AText);
  if APosition.Line >= mLines.LineCount then
  begin
    Exit;
  end;
  // Name am Anfang der Zeile, dahinter ":=".
  mName := NextCode(mTokens, ATree.FirstTokenFrom(mLines.LineStart(APosition.Line)));
  if (mName >= Length(mTokens)) or (mTokens[mName].StartPos.Line <> APosition.Line) or
    (mTokens[mName].Kind <> TPascalTokenKind.Identifier) or StartsStr('&', mTokens[mName].Text) or
    MatchText(mTokens[mName].Text, cReservedNames) then
  begin
    Exit;
  end;
  mAssign := NextCode(mTokens, mName + 1);
  if (mAssign >= Length(mTokens)) or not mTokens[mAssign].IsSymbol(':=') then
  begin
    Exit;
  end;
  // Die Zuweisung im Baum: Ziel ist genau der Name, die rechte Seite in derselben Zeile und ohne Fehler.
  ASite.Statement := StatementAt(ATree, mTokens[mName].Offset);
  if (ASite.Statement = nil) or (ASite.Statement.ChildCount <> 2) then
  begin
    Exit;
  end;
  mTarget := ASite.Statement.Children[0];
  ASite.Value := ASite.Statement.Children[1];
  if (mTarget.Kind <> TSyntaxKind.Identifier) or (mTarget.StartOffset <> mTokens[mName].Offset) or
    (mTarget.EndOffset <> mTokens[mName].Offset + Length(mTokens[mName].Text)) or
    (ASite.Value.EndOffset <= ASite.Value.StartOffset) or (ASite.Value.EndPos.Line <> APosition.Line) or
    HasError(ASite.Value) then
  begin
    Exit;
  end;
  ASite.Routine := RoutineOf(ASite.Statement);
  if ASite.Routine = nil then
  begin
    Exit;
  end;
  // Ende der Anweisung samt ";"; dahinter in der Zeile kein weiterer Code.
  mEnd := NextCode(mTokens, ATree.FirstTokenFrom(ASite.Value.EndOffset));
  ASite.StatementEnd := ASite.Value.EndPos;
  mEndOffset := ASite.Value.EndOffset;
  mAfter := mEnd;
  if (mEnd < Length(mTokens)) and mTokens[mEnd].IsSymbol(';') and (mTokens[mEnd].StartPos.Line = APosition.Line) then
  begin
    ASite.StatementEnd := mTokens[mEnd].EndPos;
    mEndOffset := mTokens[mEnd].Offset + Length(mTokens[mEnd].Text);
    mAfter := NextCode(mTokens, mEnd + 1);
  end;
  if (mAfter < Length(mTokens)) and (mTokens[mAfter].StartPos.Line = APosition.Line) then
  begin
    Exit;
  end;
  ASite.Name := mTokens[mName].Text;
  ASite.NameRange := TTextRange.Create(mTokens[mName].StartPos, mTokens[mName].EndPos);
  if AMode = TDeclareLocalMode.List then
  begin
    mAtName := APosition.Character = mTokens[mName].EndPos.Character;
    mAtEnd := (APosition.Character >= ASite.StatementEnd.Character) and
      NothingBefore(mTokens, ATree.FirstTokenFrom(mEndOffset), APosition.Line, APosition.Character);
    if not (mAtName or mAtEnd) then
    begin
      Exit;
    end;
  end;
  Result := True;
end;

class function TDeclareLocal.DeclarationEdit(ATree: TSyntaxTree; const AText: string;
  const ASite: TDeclareLocalSite; const ATypeText: string; out AEdit: TTextEdit): Boolean;
begin
  AEdit := Default(TTextEdit);
  Result := (ASite.Routine <> nil) and IsDeclarableType(ATypeText) and
    DeclarationsEdit(ATree, AText, ASite.Routine, [Declaration(ASite.Name, ATypeText)], AEdit);
end;

/// <summary>Einfügung der Zeilen ADeclarations in den Abschnitt AKeyword ("var", "const") der Routine ARoutine: hinter
/// die letzte Deklaration (ADeclKind) des letzten solchen Abschnitts (ASectionKind) vor begin, sonst als neuer
/// Abschnitt vor der Zeile mit begin. False ohne Zeilen oder ohne sichere Einfügestelle.</summary>
function SectionEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode; const AKeyword: string;
  ASectionKind, ADeclKind: TSyntaxKind; const ADeclarations: TArray<string>; out AEdit: TTextEdit): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mLines: TLineTable;
  mBreak, mIndent, mStep, mFirstIndent, mDeclaration: string;
  mBlock, mSection, mChild, mFirst, mLast, mStatement: TSyntaxNode;
  mIndex, mLine, mToken: Integer;
  mBegin: TTextPosition;
begin
  AEdit := Default(TTextEdit);
  Result := False;
  if (ATree = nil) or (ARoutine = nil) or (Length(ADeclarations) = 0) then
  begin
    Exit;
  end;
  mTokens := ATree.Tokens;
  mLines := TLineTable.Build(AText);
  mBreak := TTextLines.LineBreakOf(AText);
  mBlock := ARoutine.FindChild(TSyntaxKind.Block);
  if mBlock = nil then
  begin
    Exit;
  end;
  // Letzter Abschnitt AKeyword der Routine vor begin (threadvar und resourcestring zählen nicht).
  mSection := nil;
  for mIndex := 0 to ARoutine.ChildCount - 1 do
  begin
    mChild := ARoutine.Children[mIndex];
    if mChild = mBlock then
    begin
      Break;
    end;
    if (mChild.Kind = ASectionKind) and SameText(mChild.Name, AKeyword) then
    begin
      mSection := mChild;
    end;
  end;
  if mSection <> nil then
  begin
    mFirst := nil;
    mLast := nil;
    for mIndex := 0 to mSection.ChildCount - 1 do
    begin
      if mSection.Children[mIndex].Kind = ADeclKind then
      begin
        if mFirst = nil then
        begin
          mFirst := mSection.Children[mIndex];
        end;
        mLast := mSection.Children[mIndex];
      end;
    end;
    if mLast = nil then
    begin
      Exit;
    end;
    // Hinter der letzten Deklaration (samt ";") in derselben Zeile: höchstens einzeilige Kommentare.
    mLine := mLast.EndPos.Line;
    mToken := ATree.FirstTokenFrom(mLast.EndOffset);
    if (mToken < Length(mTokens)) and mTokens[mToken].IsSymbol(';') then
    begin
      mLine := mTokens[mToken].EndPos.Line;
      Inc(mToken);
    end;
    while (mToken < Length(mTokens)) and (mTokens[mToken].StartPos.Line = mLine) do
    begin
      if IsCode(mTokens[mToken]) or (mTokens[mToken].EndPos.Line <> mLine) then
      begin
        Exit;
      end;
      Inc(mToken);
    end;
    mIndent := IndentBefore(LineOf(mLines, AText, mFirst.StartPos.Line), mFirst.StartPos.Character);
    AEdit.Range := TTextRange.Create(mLine, Length(LineOf(mLines, AText, mLine)), mLine,
      Length(LineOf(mLines, AText, mLine)));
    AEdit.NewText := '';
    for mDeclaration in ADeclarations do
    begin
      AEdit.NewText := AEdit.NewText + mBreak + mIndent + mDeclaration;
    end;
    Exit(True);
  end;
  // Ohne Abschnitt: AKeyword vor der Zeile mit begin.
  mBegin := mBlock.StartPos;
  mIndent := Copy(LineOf(mLines, AText, mBegin.Line), 1, mBegin.Character);
  if Trim(mIndent) <> '' then
  begin
    Exit;
  end;
  mStep := '';
  for mIndex := 0 to mBlock.ChildCount - 1 do
  begin
    mStatement := mBlock.Children[mIndex];
    if mStatement.StartPos.Line > mBegin.Line then
    begin
      mFirstIndent := Copy(LineOf(mLines, AText, mStatement.StartPos.Line), 1, mStatement.StartPos.Character);
      if (Trim(mFirstIndent) = '') and StartsStr(mIndent, mFirstIndent) and
        (Length(mFirstIndent) > Length(mIndent)) then
      begin
        mStep := Copy(mFirstIndent, Length(mIndent) + 1, MaxInt);
      end;
      Break;
    end;
  end;
  if mStep = '' then
  begin
    if Pos(#9, mIndent) > 0 then
    begin
      mStep := #9;
    end
    else
    begin
      mStep := '  ';
    end;
  end;
  AEdit.Range := TTextRange.Create(mBegin.Line, 0, mBegin.Line, 0);
  AEdit.NewText := mIndent + AKeyword + mBreak;
  for mDeclaration in ADeclarations do
  begin
    AEdit.NewText := AEdit.NewText + mIndent + mStep + mDeclaration + mBreak;
  end;
  Result := True;
end;

class function TDeclareLocal.DeclarationsEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
  const ADeclarations: TArray<string>; out AEdit: TTextEdit): Boolean;
begin
  Result := SectionEdit(ATree, AText, ARoutine, 'var', TSyntaxKind.VarSection, TSyntaxKind.VarDecl, ADeclarations,
    AEdit);
end;

class function TDeclareLocal.ConstEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
  const AName, AValue: string; out AEdit: TTextEdit): Boolean;
begin
  AEdit := Default(TTextEdit);
  Result := (AName <> '') and (AValue <> '') and SectionEdit(ATree, AText, ARoutine, 'const',
    TSyntaxKind.ConstSection, TSyntaxKind.ConstDecl, [ConstDeclaration(AName, AValue)], AEdit);
end;

class function TDeclareLocal.RoutineAt(ATree: TSyntaxTree; AOffset: Integer): TSyntaxNode;
var
  mNode, mChild, mBlock: TSyntaxNode;
  mIndex: Integer;
  mDeeper: Boolean;
begin
  Result := nil;
  if (ATree = nil) or (ATree.Root = nil) or (AOffset < 0) then
  begin
    Exit;
  end;
  // Innerster Knoten, der AOffset enthält.
  mNode := ATree.Root;
  repeat
    mDeeper := False;
    for mIndex := 0 to mNode.ChildCount - 1 do
    begin
      mChild := mNode.Children[mIndex];
      if (mChild.StartOffset <= AOffset) and (AOffset < mChild.EndOffset) then
      begin
        mNode := mChild;
        mDeeper := True;
        Break;
      end;
    end;
  until not mDeeper;
  // Nach außen bis zur Routine; with und anonyme Methoden dazwischen schließen aus.
  while (mNode <> nil) and (mNode.Kind <> TSyntaxKind.RoutineDecl) do
  begin
    if mNode.Kind in [TSyntaxKind.WithStatement, TSyntaxKind.AnonymousMethod] then
    begin
      Exit;
    end;
    mNode := mNode.Parent;
  end;
  if mNode = nil then
  begin
    Exit;
  end;
  // Nur im Rumpf: hinter dem Anfang von begin, vor dem Ende von end.
  mBlock := mNode.FindChild(TSyntaxKind.Block);
  if (mBlock <> nil) and (mBlock.StartOffset < AOffset) and (AOffset < mBlock.EndOffset) then
  begin
    Result := mNode;
  end;
end;

/// <summary>Vergleichsschlüssel eines Typtexts: klein, ohne Leerraum.</summary>
function TypeKey(const ATypeText: string): string;
var
  mChar: Char;
begin
  Result := '';
  for mChar in LowerCase(ATypeText) do
  begin
    if not CharInSet(mChar, [' ', #9, #10, #13]) then
    begin
      Result := Result + mChar;
    end;
  end;
end;

class function TDeclareLocal.NameEdit(ATree: TSyntaxTree; const AText: string; ARoutine: TSyntaxNode;
  const AName, ATypeText: string; out AEdit: TTextEdit): Boolean;
var
  mTokens: TArray<TPascalToken>;
  mLines: TLineTable;
  mBlock, mChild, mSection, mLast: TSyntaxNode;
  mIndex, mToken, mColon, mLastName: Integer;
  mType: string;
  mSimple: Boolean;
  mEnd: TTextPosition;
begin
  AEdit := Default(TTextEdit);
  Result := False;
  if (ATree = nil) or (ARoutine = nil) or (AName = '') or not IsDeclarableType(ATypeText) then
  begin
    Exit;
  end;
  // Letzte Deklaration des letzten var-Abschnitts vor begin, wie in DeclarationsEdit.
  mBlock := ARoutine.FindChild(TSyntaxKind.Block);
  mSection := nil;
  for mIndex := 0 to ARoutine.ChildCount - 1 do
  begin
    mChild := ARoutine.Children[mIndex];
    if mChild = mBlock then
    begin
      Break;
    end;
    if (mChild.Kind = TSyntaxKind.VarSection) and SameText(mChild.Name, 'var') then
    begin
      mSection := mChild;
    end;
  end;
  mLast := nil;
  if mSection <> nil then
  begin
    for mIndex := 0 to mSection.ChildCount - 1 do
    begin
      if mSection.Children[mIndex].Kind = TSyntaxKind.VarDecl then
      begin
        mLast := mSection.Children[mIndex];
      end;
    end;
  end;
  if mLast <> nil then
  begin
    // "A, B: Typ" und sonst nichts: Namen und Kommas, ein Doppelpunkt, dahinter der Typ bis zum ";".
    mTokens := ATree.Tokens;
    mColon := -1;
    mLastName := -1;
    mSimple := True;
    mType := '';
    mToken := ATree.FirstTokenFrom(mLast.StartOffset);
    while mSimple and (mToken < Length(mTokens)) and (mTokens[mToken].Offset < mLast.EndOffset) do
    begin
      if not IsCode(mTokens[mToken]) then
      begin
        mSimple := False;
      end
      else if mColon < 0 then
      begin
        if mTokens[mToken].IsSymbol(':') then
        begin
          mColon := mToken;
        end
        else if mTokens[mToken].Kind = TPascalTokenKind.Identifier then
        begin
          mLastName := mToken;
        end
        else if not mTokens[mToken].IsSymbol(',') then
        begin
          mSimple := False;
        end;
      end
      else if not mTokens[mToken].IsSymbol(';') then
      begin
        mType := mType + ' ' + mTokens[mToken].Text;
      end;
      Inc(mToken);
    end;
    if mSimple and (mColon >= 0) and (mLastName >= 0) and IsDeclarableType(Trim(mType)) and
      (TypeKey(mType) = TypeKey(ATypeText)) then
    begin
      mEnd := mTokens[mLastName].EndPos;
      mLines := TLineTable.Build(AText);
      if Length(LineOf(mLines, AText, mEnd.Line)) + Length(AName) + 2 <= cMaxDeclarationLine then
      begin
        AEdit.Range := TTextRange.Create(mEnd.Line, mEnd.Character, mEnd.Line, mEnd.Character);
        AEdit.NewText := ', ' + AName;
        Exit(True);
      end;
    end;
  end;
  Result := DeclarationsEdit(ATree, AText, ARoutine, [Declaration(AName, ATypeText)], AEdit);
end;

/// <summary>Liest ab AIndex einen Typnamen samt Typargumenten (Leerraum dazwischen erlaubt); AIndex steht danach
/// hinter ihm.</summary>
function ReadTypeText(const AText: string; var AIndex: Integer; ADepth: Integer): Boolean;

  procedure SkipBlanks;
  begin
    while (AIndex <= Length(AText)) and (AText[AIndex] = ' ') do
    begin
      Inc(AIndex);
    end;
  end;

  function ReadName: Boolean;
  var
    mStart: Integer;
  begin
    SkipBlanks;
    mStart := AIndex;
    if (AIndex > Length(AText)) or not (AText[AIndex].IsLetter or (AText[AIndex] = '_')) then
    begin
      Exit(False);
    end;
    while (AIndex <= Length(AText)) and (AText[AIndex].IsLetterOrDigit or (AText[AIndex] = '_')) do
    begin
      Inc(AIndex);
    end;
    Result := not MatchText(Copy(AText, mStart, AIndex - mStart), cTypeWords);
  end;

begin
  Result := False;
  if (ADepth > cMaxTypeDepth) or not ReadName then
  begin
    Exit;
  end;
  while (AIndex <= Length(AText)) and (AText[AIndex] = '.') do
  begin
    Inc(AIndex);
    if not ReadName then
    begin
      Exit;
    end;
  end;
  SkipBlanks;
  if (AIndex <= Length(AText)) and (AText[AIndex] = '<') then
  begin
    Inc(AIndex);
    repeat
      if not ReadTypeText(AText, AIndex, ADepth + 1) then
      begin
        Exit;
      end;
      SkipBlanks;
      if (AIndex <= Length(AText)) and (AText[AIndex] = ',') then
      begin
        Inc(AIndex);
      end
      else if (AIndex <= Length(AText)) and (AText[AIndex] = '>') then
      begin
        Inc(AIndex);
        Break;
      end
      else
      begin
        Exit;
      end;
    until False;
  end;
  Result := True;
end;

class function TDeclareLocal.IsDeclarableType(const ATypeText: string): Boolean;
var
  mIndex: Integer;
begin
  mIndex := 1;
  Result := (Trim(ATypeText) <> '') and ReadTypeText(ATypeText, mIndex, 0);
  while Result and (mIndex <= Length(ATypeText)) and (ATypeText[mIndex] = ' ') do
  begin
    Inc(mIndex);
  end;
  Result := Result and (mIndex > Length(ATypeText));
end;

class function TDeclareLocal.Declaration(const AName, ATypeText: string): string;
begin
  Result := AName + ': ' + ATypeText + ';';
end;

class function TDeclareLocal.ConstDeclaration(const AName, AValue: string): string;
begin
  Result := AName + ' = ' + AValue + ';';
end;

end.
