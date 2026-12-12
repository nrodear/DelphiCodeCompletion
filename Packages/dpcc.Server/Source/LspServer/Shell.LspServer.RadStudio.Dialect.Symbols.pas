unit Shell.LspServer.RadStudio.Dialect.Symbols;

// Teil von Shell.LspServer.RadStudio.Dialect: kind, detail und DCC_Flags der IDE zu einem Symbol des Index, wie
// DelphiLSP sie liefert (gemessen; die Bits beschreibt der Kopf von Shell.LspServer.RadStudio.Dialect), dazu die
// Arten der IDE. Eigenständig, weil es nur aus der Deklaration eines Symbols und den übrigen Symbolen seiner Unit
// rechnet, ohne JSON und ohne Zustand des Übersetzers. TRadStudioDialect.KindOf, DetailWith und DccFlagsOf rufen
// diese Routinen.

interface

uses
  dpcc.Common.Index.Contract;

const
  // Arten der IDE (gemessen an DelphiLSP).
  cRadKindMethod = 2;
  cRadKindRoutine = 3;
  cRadKindConstructor = 4;
  cRadKindField = 5;
  cRadKindVariable = 6;
  cRadKindClass = 7;
  cRadKindInterface = 8;
  cRadKindProperty = 10;
  cRadKindAlias = 12;
  cRadKindEnum = 13;
  cRadKindKeyword = 14;
  cRadKindUnit = 17;
  cRadKindPointer = 18;
  cRadKindEnumMember = 20;
  cRadKindConstant = 21;
  cRadKindRecord = 22;
  cRadKindEvent = 23;

type
  /// <summary>Ein Symbol des Index in der Form der IDE.</summary>
  TRadSymbolDetails = class
  public
    /// <summary>kind der IDE zu ASymbol.</summary>
    class function KindOf(const ASymbol: TIndexSymbol): Integer; static;
    /// <summary>detail wie DelphiLSP; ASymbols sind die Symbole der Unit (Ordnung und Grenzen von Aufzählungen),
    /// nil ohne.</summary>
    class function DetailWith(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>): string; static;
    /// <summary>DCC_Flags zu ASymbol ohne die Bits des Typs (Klasse, Record, Prozedurtyp); False, wenn für die Art
    /// kein Wert gemessen ist.</summary>
    class function DccFlagsOf(const ASymbol: TIndexSymbol; out AFlags: Int64): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.RegularExpressions,
  Shell.LspServer.RadStudio.Dialect.Syntax;

function IsDestructor(const ASymbol: TIndexSymbol): Boolean;
begin
  Result := ASymbol.HasDirective('destructor') or StartsText('destructor', TrimLeft(ASymbol.Signature));
end;

/// <summary>Typ eines Felds, einer Variablen oder Property als Text: TypeName mit Typargumenten, sonst aus der
/// Signatur ("array of Byte").</summary>
function SymbolTypeText(const ASymbol: TIndexSymbol): string;
var
  mRest: string;
  mPos: Integer;
begin
  Result := ASymbol.TypeName;
  if (Result <> '') and (ASymbol.TypeArgs <> '') and (Pos('<', Result) = 0) then
  begin
    Result := Result + '<' + ASymbol.TypeArgs + '>';
  end;
  if Result <> '' then
  begin
    Exit;
  end;
  mRest := TRadSyntax.AfterName(ASymbol.Signature, ASymbol.Name);
  mPos := TRadSyntax.PosTop(mRest, ':', 1);
  if mPos = 0 then
  begin
    Exit;
  end;
  Result := Trim(Copy(mRest, mPos + 1, MaxInt));
  mPos := TRadSyntax.PosTop(Result, '=', 1);
  if mPos > 0 then
  begin
    Result := Trim(Copy(Result, 1, mPos - 1));
  end;
  mPos := TRadSyntax.WordPosTop(Result, cAccessWords);
  if mPos > 0 then
  begin
    Result := Trim(Copy(Result, 1, mPos - 1));
  end;
end;

/// <summary>": Typ;" bzw. ";" ohne Typ.</summary>
function TypedDetail(const AType: string): string;
begin
  if AType = '' then
  begin
    Result := ';';
  end
  else
  begin
    Result := ': ' + AType + ';';
  end;
end;

/// <summary>"(A: Integer; B: Integer): Integer;" bzw. ": Integer;" oder ";".</summary>
function RoutineDetail(const AHead: TRadRoutineHead): string;
begin
  Result := '';
  if Length(AHead.Parameters) > 0 then
  begin
    Result := '(' + string.Join('; ', AHead.Parameters) + ')';
  end;
  if AHead.ResultType <> '' then
  begin
    Result := Result + ': ' + AHead.ResultType;
  end;
  Result := Result + ';';
end;

/// <summary>Ordnung des Aufzählungswerts ASymbol unter den Werten seines Typs in ASymbols; -1 unbekannt. Werte mit
/// eigener Zahl (A = 5) zählen wie die übrigen.</summary>
function EnumOrdinal(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>): Integer;
var
  mIndex, mCount: Integer;
begin
  Result := -1;
  mCount := 0;
  for mIndex := 0 to High(ASymbols) do
  begin
    if (ASymbols[mIndex].Kind = TIndexSymbolKind.EnumMember) and
      SameText(ASymbols[mIndex].Container, ASymbol.Container) then
    begin
      if ASymbols[mIndex].SelectionRange.StartPos = ASymbol.SelectionRange.StartPos then
      begin
        Exit(mCount);
      end;
      Inc(mCount);
    end;
  end;
end;

/// <summary>Erster und letzter Wert des Aufzählungstyps ASymbol: aus ASymbols, sonst aus der Signatur.</summary>
function EnumBounds(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>; out AFirst,
  ALast: string): Boolean;
var
  mIndex: Integer;
  mRest: string;
  mParts: TArray<string>;
begin
  AFirst := '';
  ALast := '';
  for mIndex := 0 to High(ASymbols) do
  begin
    if (ASymbols[mIndex].Kind = TIndexSymbolKind.EnumMember) and
      SameText(ASymbols[mIndex].Container, ASymbol.Name) then
    begin
      if AFirst = '' then
      begin
        AFirst := ASymbols[mIndex].Name;
      end;
      ALast := ASymbols[mIndex].Name;
    end;
  end;
  if AFirst = '' then
  begin
    mRest := TRadSyntax.TypeRhs(ASymbol.Signature);
    if StartsStr('(', mRest) and EndsStr(')', mRest) then
    begin
      mParts := TRadSyntax.SplitTop(Copy(mRest, 2, Length(mRest) - 2), ',');
      if Length(mParts) > 0 then
      begin
        AFirst := TRadSyntax.LeadingIdentifier(mParts[0]);
        ALast := TRadSyntax.LeadingIdentifier(mParts[High(mParts)]);
      end;
    end;
  end;
  Result := (AFirst <> '') and (ALast <> '');
end;

class function TRadSymbolDetails.KindOf(const ASymbol: TIndexSymbol): Integer;
var
  mRest: string;
begin
  case ASymbol.Kind of
    TIndexSymbolKind.Field:
      Result := cRadKindField;
    TIndexSymbolKind.Variable:
      Result := cRadKindVariable;
    TIndexSymbolKind.Property_:
      Result := cRadKindProperty;
    TIndexSymbolKind.Method:
      Result := cRadKindMethod;
    TIndexSymbolKind.Constructor_:
      begin
        // Wie DelphiLSP: Destruktoren sind Methoden.
        if IsDestructor(ASymbol) then
        begin
          Result := cRadKindMethod;
        end
        else
        begin
          Result := cRadKindConstructor;
        end;
      end;
    TIndexSymbolKind.Routine:
      Result := cRadKindRoutine;
    TIndexSymbolKind.Constant:
      Result := cRadKindConstant;
    TIndexSymbolKind.EnumMember:
      Result := cRadKindEnumMember;
    TIndexSymbolKind.EnumType:
      Result := cRadKindEnum;
    TIndexSymbolKind.ClassType, TIndexSymbolKind.HelperType:
      Result := cRadKindClass;
    TIndexSymbolKind.RecordType, TIndexSymbolKind.ObjectType:
      Result := cRadKindRecord;
    TIndexSymbolKind.InterfaceType:
      Result := cRadKindInterface;
    TIndexSymbolKind.TypeAlias:
      begin
        mRest := TRadSyntax.TypeRhs(ASymbol.Signature);
        if StartsStr('^', mRest) then
        begin
          Result := cRadKindPointer;
        end
        else if StartsText('class of', mRest) then
        begin
          Result := cRadKindClass;
        end
        else if StartsText('reference to', mRest) then
        begin
          Result := cRadKindInterface;
        end
        else
        begin
          Result := cRadKindAlias;
        end;
      end;
  else
    Result := 1;
  end;
end;

/// <summary>AText ohne Hinweis-Direktiven am Ende (deprecated mit oder ohne Text, platform, experimental, library).
/// </summary>
function WithoutHintDirectives(const AText: string): string;
var
  mBefore: string;
begin
  Result := Trim(AText);
  repeat
    mBefore := Result;
    Result := Trim(TRegEx.Replace(Result, '\s+(deprecated(\s+''[^'']*'')?|platform|experimental|library)$', '',
      [roIgnoreCase]));
  until Result = mBefore;
end;

class function TRadSymbolDetails.DetailWith(const ASymbol: TIndexSymbol; const ASymbols: TArray<TIndexSymbol>): string;
var
  mRest, mFirst, mLast: string;
  mHead: TRadRoutineHead;
  mOrdinal, mClose: Integer;
begin
  case ASymbol.Kind of
    TIndexSymbolKind.Field, TIndexSymbolKind.Variable:
      Result := TypedDetail(SymbolTypeText(ASymbol));
    TIndexSymbolKind.Property_:
      begin
        mRest := TRadSyntax.AfterName(ASymbol.Signature, ASymbol.Name);
        mClose := Pos(']', mRest);
        if StartsStr('[', mRest) and (mClose > 0) then
        begin
          // Array-Property: ": [Index: Integer]: string;".
          Result := ': [' + string.Join('; ', TRadSyntax.ResolveParameters(Copy(mRest, 2, mClose - 2))) + ']' +
            TypedDetail(SymbolTypeText(ASymbol));
        end
        else
        begin
          Result := TypedDetail(SymbolTypeText(ASymbol));
        end;
      end;
    TIndexSymbolKind.Method, TIndexSymbolKind.Constructor_, TIndexSymbolKind.Routine:
      begin
        if TRadSyntax.ParseRoutine(ASymbol.Signature, mHead) then
        begin
          Result := RoutineDetail(mHead);
        end
        else
        begin
          mRest := TRadSyntax.AfterName(ASymbol.Signature, ASymbol.Name);
          Result := mRest + ';';
        end;
      end;
    TIndexSymbolKind.Constant:
      begin
        // Hinweis-Direktiven gehören nicht zum Wert (MaxListSize = MaxInt div 16 deprecated).
        mRest := WithoutHintDirectives(TRadSyntax.AfterName(ASymbol.Signature, ASymbol.Name));
        if mRest = '' then
        begin
          Result := ';';
        end
        else if StartsStr('=', mRest) then
        begin
          Result := ' ' + mRest + ';';
        end
        else
        begin
          Result := mRest + ';';
        end;
      end;
    TIndexSymbolKind.EnumMember:
      begin
        mOrdinal := EnumOrdinal(ASymbol, ASymbols);
        if (ASymbol.Container <> '') and (mOrdinal >= 0) then
        begin
          Result := ' = ' + ASymbol.Container + '(' + IntToStr(mOrdinal) + ');';
        end
        else
        begin
          Result := ';';
        end;
      end;
    TIndexSymbolKind.EnumType:
      begin
        if EnumBounds(ASymbol, ASymbols, mFirst, mLast) then
        begin
          Result := ': ' + mFirst + '..' + mLast + ';';
        end
        else
        begin
          Result := ';';
        end;
      end;
    TIndexSymbolKind.ClassType:
      begin
        mRest := TRadSyntax.TypeRhs(ASymbol.Signature);
        if mRest = '' then
        begin
          mRest := 'class';
        end;
        if StartsText('class', mRest) and (Pos('(', mRest) = 0) and not SameText(ASymbol.Name, 'TObject') then
        begin
          mRest := mRest + '(TObject)';
        end;
        Result := ': ' + mRest + ';';
      end;
    TIndexSymbolKind.InterfaceType:
      begin
        mRest := TRadSyntax.TypeRhs(ASymbol.Signature);
        if mRest = '' then
        begin
          mRest := 'interface';
        end;
        if SameText(mRest, 'interface') and not SameText(ASymbol.Name, 'IInterface') and
          not SameText(ASymbol.Name, 'IUnknown') then
        begin
          mRest := mRest + '(IInterface)';
        end;
        Result := ': ' + mRest + ';';
      end;
    TIndexSymbolKind.RecordType:
      Result := ': record;';
    TIndexSymbolKind.ObjectType:
      Result := ': object;';
    TIndexSymbolKind.HelperType, TIndexSymbolKind.TypeAlias:
      Result := TypedDetail(TRadSyntax.TypeRhs(ASymbol.Signature));
  else
    Result := '';
  end;
end;

class function TRadSymbolDetails.DccFlagsOf(const ASymbol: TIndexSymbol; out AFlags: Int64): Boolean;
var
  mRest: string;
begin
  AFlags := 0;
  Result := True;
  case ASymbol.Kind of
    TIndexSymbolKind.Field:
      AFlags := $13;
    TIndexSymbolKind.Variable:
      begin
        if ASymbol.Container <> '' then
        begin
          AFlags := $13;
        end
        else
        begin
          AFlags := $3;
        end;
      end;
    TIndexSymbolKind.Property_:
      begin
        AFlags := $18;
        if TRadSyntax.WordPosTop(ASymbol.Signature, ['write']) > 0 then
        begin
          AFlags := AFlags or $4000;
        end
        else
        begin
          AFlags := AFlags or $8000;
        end;
        if StartsStr('[', TRadSyntax.AfterName(ASymbol.Signature, ASymbol.Name)) then
        begin
          AFlags := AFlags or $200000;
        end;
      end;
    TIndexSymbolKind.Method, TIndexSymbolKind.Constructor_, TIndexSymbolKind.Routine:
      begin
        if ASymbol.TypeName <> '' then
        begin
          AFlags := $35;
        end
        else
        begin
          AFlags := $34;
        end;
        if IsDestructor(ASymbol) then
        begin
          AFlags := AFlags or $40000;
        end
        else if ASymbol.Kind = TIndexSymbolKind.Constructor_ then
        begin
          AFlags := AFlags or $20000;
        end;
        if (ASymbol.Kind = TIndexSymbolKind.Routine) or StartsText('class ', TrimLeft(ASymbol.Signature)) then
        begin
          AFlags := AFlags or $800000;
        end;
        // Globale Routinen sind kein Mitglied (gemessen: 0x800024 bzw. 0x800025 ohne das Bit 0x10).
        if ASymbol.Kind = TIndexSymbolKind.Routine then
        begin
          AFlags := AFlags and not Int64($10);
        end;
        if ASymbol.IsVirtual or ASymbol.HasDirective('virtual') or ASymbol.HasDirective('override') or
          ASymbol.HasDirective('dynamic') then
        begin
          AFlags := AFlags or $200;
        end;
        if ASymbol.HasDirective('overload') then
        begin
          AFlags := AFlags or $4000000;
        end;
      end;
    TIndexSymbolKind.Constant:
      AFlags := $1;
    TIndexSymbolKind.EnumMember:
      AFlags := $11;
    TIndexSymbolKind.EnumType:
      AFlags := $2;
    TIndexSymbolKind.ClassType, TIndexSymbolKind.HelperType:
      AFlags := $E2;
    TIndexSymbolKind.RecordType, TIndexSymbolKind.ObjectType:
      AFlags := $62;
    TIndexSymbolKind.InterfaceType:
      AFlags := $80000E2;
    TIndexSymbolKind.TypeAlias:
      begin
        mRest := TRadSyntax.TypeRhs(ASymbol.Signature);
        if StartsText('class of', mRest) then
        begin
          AFlags := $E2;
        end
        else if StartsText('reference to', mRest) then
        begin
          AFlags := $C0000E2;
        end
        else
        begin
          AFlags := $2;
        end;
      end;
  else
    Exit(False);
  end;
  if ASymbol.HasDirective('deprecated') then
  begin
    AFlags := AFlags or $10000000;
  end;
  if ASymbol.Visibility in [TIndexVisibility.Protected, TIndexVisibility.StrictProtected] then
  begin
    AFlags := AFlags or $400;
  end
  else if ASymbol.Visibility in [TIndexVisibility.Private, TIndexVisibility.StrictPrivate] then
  begin
    AFlags := AFlags or $100;
  end;
end;

end.
