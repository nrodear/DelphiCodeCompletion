unit dpcc.Common.Editing.DataNameSites;

// Weitere Stellen für Feld-, Parameter- und Komponentennamen neben FieldByName, FindField, ParamByName und FindParam
// (#461); TDataFieldNames.CallAt fragt Recognize, wenn keine dieser vier passt.
// - DS.FieldValues['…'] und die Kurzform DS['…'] (Feldnamen), DS.ParamValues['…'] (Parameternamen). Die Kurzform gilt
//   nur mit einem Namen vor "[" (DS bzw. DM.DS), nicht hinter ".Fields" oder ".Params".
// - DS.Locate('…', …) im ersten, DS.Lookup('…', …, '…') im ersten und dritten Argument; beide nehmen Listen mit ";".
// - Zuweisungen an Eigenschaften eines benannten Objekts X:
//   X.DataField := '…' (über X.DataSource → DataSet), X.IndexFieldNames := '…' (Liste, Felder von X),
//   X.MasterFields := '…' (Liste, über X.MasterSource → DataSet), X.KeyFields := '…' (Liste, Felder der Datenmenge,
//   zu der das persistente Feld X gehört), X.LookupKeyFields := '…' (Liste) und X.LookupResultField := '…' (über
//   X.LookupDataSet), X.KeyField := '…' und X.ListField := '…' (Liste) an Lookup-Steuerelementen (über X.ListSource →
//   DataSet). Steht die Kette nicht in der Formulardatei, gibt es keine Namen.
// - FindComponent('…'): die Komponenten des Formulars, das an der Stelle Besitzer ist (ohne Objekt bzw. Self: das
//   eigene; frmX.FindComponent: das Formular frmX, eigenes Wurzelobjekt oder globale Variable mit Formulardatei); ohne
//   die Inhalte eingebetteter Frames. FindChildControl('…'): die direkten Steuerelemente von X (ohne Objekt: des
//   Formulars; dort zählen nur Objekte mit Width oder Height bzw. geerbte, nicht-visuelle Komponenten entfallen).
// - Eigene Hilfsroutinen aus completion.fieldNameRoutines (dpcc.Common.Configuration.FieldNameRoutines): Erkannt am
//   letzten Teil des Namens, im Argument nameIndex; die Datenmenge ist das Argument dataSetIndex (ein Name oder
//   DM.Name) bzw. das Objekt vor dem Punkt.
// Das Literal muss das ganze Argument bzw. der ganze rechte Teil der Zuweisung sein. In Listen mit ";" gilt nur das
// Stück am Cursor (Narrow): Ein Eintrag ersetzt nur dieses, schon genannte Namen kommen nicht noch einmal.
// Woher die Namen einer Datenmenge kommen, bleibt bei TDataFieldNames.Lookup; Answer folgt vorher nur der Kette in
// der Formulardatei (höchstens zwei Schritte, Formulare über ASource.ReadText, je höchstens cMaxFormLength Zeichen).

interface

uses
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Common.Editing.DataFieldNames;

type
  /// <summary>Namen für eine Stelle (TDataNameSites.Answer).</summary>
  TDataNameAnswer = record
    /// <summary>Namen ohne die in der Liste schon genannten.</summary>
    Names: TArray<TDataName>;
    /// <summary>SQL-Anweisung der Datenmenge; '' ohne bzw. bei Komponenten.</summary>
    Sql: string;
    /// <summary>Die Datenmenge bzw. das Formular steht in einer Formulardatei.</summary>
    Found: Boolean;
    /// <summary>Datenmenge, deren Namen es sind, nach der Kette ("DM.qryOrders"); '' bei Komponenten.</summary>
    DataSet: string;
  end;

  TDataNameSites = class
  public
    /// <summary>Weitere Stelle für das String-Literal, dessen öffnendes Anführungszeichen an AOpen und schließendes
    /// an AClose steht (ab 1; AClose = Length + 1 ohne): setzt in ACall Kind, Method, DataSet, Owner, Via und List.
    /// ARoutines: eigene Hilfsroutinen (completion.fieldNameRoutines).</summary>
    class function Recognize(const ALine: string; AOpen, AClose: Integer; const ARoutines: TArray<TFieldNameRoutine>;
      var ACall: TDataNameCall): Boolean; static;
    /// <summary>Setzt ItemStart, ItemEnd, Item und Taken nach ContentStart, ContentEnd und List; ACharacter: Zeichen
    /// vor dem Cursor.</summary>
    class procedure Narrow(const ALine: string; ACharacter: Integer; var ACall: TDataNameCall); static;
    /// <summary>FieldByName, FindField, ParamByName oder FindParam an der Datenmenge selbst: Dort gilt der String auch
    /// ohne Namen als Stelle für Namen (#461). Alle weiteren Stellen gelten nur, wenn Answer etwas findet.</summary>
    class function IsClassic(const ACall: TDataNameCall): Boolean; static;
    /// <summary>Namen für ACall: Komponenten aus der Formulardatei, sonst die Felder bzw. Parameter der Datenmenge am
    /// Ende der Kette (TDataFieldNames.Lookup); ohne die in der Liste schon genannten (ACall.Taken).</summary>
    class function Answer(const ASource: TDataLookupSource; const ACall: TDataNameCall): TDataNameAnswer; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.RegularExpressions,
  dpcc.Common.Index.Contract,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Common.Dfm.Contract,
  dpcc.Common.Dfm.Parser,
  dpcc.Common.Dfm.FormFiles;

const
  /// <summary>Formulardateien mit mehr Zeichen liest Answer nicht.</summary>
  cMaxFormLength = 4 * 1024 * 1024;
  /// <summary>So viele Units mit einer globalen Variablen des Namens prüft Answer höchstens.</summary>
  cMaxOwnerUnits = 8;
  /// <summary>So tief verschachtelte Klammern verfolgt Recognize in einer Zeile.</summary>
  cMaxDepth = 32;
  cSuffixes: array[0..3] of string = ('.Params', '.Parameters', '.ParamData', '.Fields');
  /// <summary>Methoden, deren erstes Argument wie bei FieldByName ein Name ist (IsClassic).</summary>
  cClassicMethods: array[0..3] of string = ('FieldByName', 'FindField', 'ParamByName', 'FindParam');
  /// <summary>Ein Name oder eine Kette Name.Name … vor "(", "[" bzw. ":=" am Ende des Texts.</summary>
  cChainAtEnd = '(?:^|[^\w.])((?:\w+\s*\.\s*)*\w+)\s*';

type
  /// <summary>Eigenschaft, der ein Feldname bzw. eine Liste zugewiesen wird.</summary>
  TPropertySite = record
    Name: string;
    Via: TDataNameVia;
    List: Boolean;
  end;

  /// <summary>Besucht das Wurzelobjekt einer Formulardatei; True beendet die Suche.</summary>
  TFormVisit = reference to function(ARoot: TDfmObject): Boolean;

const
  cPropertySites: array[0..7] of TPropertySite = (
    (Name: 'DataField'; Via: TDataNameVia.DataSource; List: False),
    (Name: 'IndexFieldNames'; Via: TDataNameVia.DataSet; List: True),
    (Name: 'MasterFields'; Via: TDataNameVia.MasterSource; List: True),
    (Name: 'KeyFields'; Via: TDataNameVia.FieldOwner; List: True),
    (Name: 'LookupKeyFields'; Via: TDataNameVia.LookupDataSet; List: True),
    (Name: 'LookupResultField'; Via: TDataNameVia.LookupDataSet; List: False),
    (Name: 'KeyField'; Via: TDataNameVia.ListSource; List: False),
    (Name: 'ListField'; Via: TDataNameVia.ListSource; List: True));

{ Zeile }

/// <summary>Kette ohne Leerraum.</summary>
function Compact(const AChain: string): string;
begin
  Result := StringReplace(StringReplace(AChain, ' ', '', [rfReplaceAll]), #9, '', [rfReplaceAll]);
end;

/// <summary>Letzter Teil einer Kette ("Str" bei "DS.Str").</summary>
function LastPart(const AChain: string): string;
begin
  Result := Copy(AChain, LastDelimiter('.', AChain) + 1, MaxInt);
end;

/// <summary>AChain ohne den letzten Teil und den Punkt davor; '' bei einem Namen.</summary>
function Qualifier(const AChain: string): string;
begin
  Result := Copy(AChain, 1, LastDelimiter('.', AChain) - 1);
end;

/// <summary>Zerlegt eine Kette in Datenmodul bzw. Formular und Objekt: ohne "Self."; mit AStripSuffix ohne
/// ".Params", ".Parameters", ".ParamData", ".Fields", sonst gilt eine Kette mit diesem Ende nicht. Mehr als zwei Teile
/// und leere Teile liefern False.</summary>
function SplitChain(const AChain: string; AStripSuffix: Boolean; out AOwner, AName: string): Boolean;
var
  mSuffix: string;
  mDot: Integer;
begin
  AOwner := '';
  AName := Compact(AChain);
  if StartsText('Self.', AName) then
  begin
    Delete(AName, 1, 5);
  end;
  for mSuffix in cSuffixes do
  begin
    if EndsText(mSuffix, AName) then
    begin
      if not AStripSuffix then
      begin
        Exit(False);
      end;
      SetLength(AName, Length(AName) - Length(mSuffix));
      Break;
    end;
  end;
  Result := (AName <> '') and not SameText(AName, 'Self');
  mDot := Pos('.', AName);
  if mDot > 0 then
  begin
    AOwner := Copy(AName, 1, mDot - 1);
    Delete(AName, 1, mDot);
    Result := Result and (AOwner <> '') and (AName <> '') and (Pos('.', AName) = 0);
  end;
end;

/// <summary>Position des schließenden Anführungszeichens zum öffnenden an AStart; '' gilt als Zeichen.
/// Length(ALine) + 1, wenn das Literal nicht geschlossen wird.</summary>
function QuoteEnd(const ALine: string; AStart: Integer): Integer;
begin
  Result := AStart + 1;
  while Result <= Length(ALine) do
  begin
    if ALine[Result] <> '''' then
    begin
      Inc(Result);
    end
    else if (Result < Length(ALine)) and (ALine[Result + 1] = '''') then
    begin
      Inc(Result, 2);
    end
    else
    begin
      Exit;
    end;
  end;
end;

/// <summary>Überspringt an AIndex ein String-Literal oder einen Kommentar ({…}, (*…*), // bis zum Zeilenende);
/// AIndex steht danach auf dem letzten Zeichen davon. False, wenn dort keines beginnt.</summary>
function SkipLiteral(const ALine: string; var AIndex: Integer): Boolean;
var
  mEnd: Integer;
begin
  Result := True;
  if ALine[AIndex] = '''' then
  begin
    AIndex := QuoteEnd(ALine, AIndex);
  end
  else if ALine[AIndex] = '{' then
  begin
    mEnd := PosEx('}', ALine, AIndex + 1);
    if mEnd = 0 then
    begin
      mEnd := Length(ALine);
    end;
    AIndex := mEnd;
  end
  else if (ALine[AIndex] = '(') and (AIndex < Length(ALine)) and (ALine[AIndex + 1] = '*') then
  begin
    mEnd := PosEx('*)', ALine, AIndex + 2);
    if mEnd = 0 then
    begin
      AIndex := Length(ALine);
    end
    else
    begin
      AIndex := mEnd + 1;
    end;
  end
  else if (ALine[AIndex] = '/') and (AIndex < Length(ALine)) and (ALine[AIndex + 1] = '/') then
  begin
    AIndex := Length(ALine);
  end
  else
  begin
    Result := False;
  end;
end;

/// <summary>Innerste offene Klammer vor AOpen (dem Literal): Position von "(" in AParen und Nummer des Arguments
/// (ab 0). False, wenn keine offen ist, die innerste "[" ist oder vor dem Literal im Argument noch etwas steht.
/// </summary>
function EnclosingCall(const ALine: string; AOpen: Integer; out AParen, AArgument: Integer): Boolean;
var
  mOpenAt, mCommas, mArgStart: array[0..cMaxDepth - 1] of Integer;
  mDepth, mIndex: Integer;
begin
  AParen := 0;
  AArgument := 0;
  mDepth := 0;
  mIndex := 1;
  while mIndex < AOpen do
  begin
    if not SkipLiteral(ALine, mIndex) then
    begin
      case ALine[mIndex] of
        '(', '[':
          begin
            if mDepth >= cMaxDepth then
            begin
              Exit(False);
            end;
            mOpenAt[mDepth] := mIndex;
            mCommas[mDepth] := 0;
            mArgStart[mDepth] := mIndex + 1;
            Inc(mDepth);
          end;
        ')', ']':
          if mDepth > 0 then
          begin
            Dec(mDepth);
          end;
        ',':
          if mDepth > 0 then
          begin
            Inc(mCommas[mDepth - 1]);
            mArgStart[mDepth - 1] := mIndex + 1;
          end;
      end;
    end;
    Inc(mIndex);
  end;
  Result := (mDepth > 0) and (ALine[mOpenAt[mDepth - 1]] = '(') and
    (Trim(Copy(ALine, mArgStart[mDepth - 1], AOpen - mArgStart[mDepth - 1])) = '');
  if Result then
  begin
    AParen := mOpenAt[mDepth - 1];
    AArgument := mCommas[mDepth - 1];
  end;
end;

/// <summary>Argumente des Aufrufs, dessen "(" an AParen steht, bis zur schließenden Klammer bzw. zum Zeilenende; je
/// ohne Leerraum am Rand.</summary>
function ArgumentsOf(const ALine: string; AParen: Integer): TArray<string>;
var
  mIndex, mDepth, mStart: Integer;
begin
  Result := nil;
  mDepth := 0;
  mStart := AParen + 1;
  mIndex := AParen + 1;
  while mIndex <= Length(ALine) do
  begin
    if not SkipLiteral(ALine, mIndex) then
    begin
      case ALine[mIndex] of
        '(', '[':
          Inc(mDepth);
        ')', ']':
          begin
            if mDepth = 0 then
            begin
              Break;
            end;
            Dec(mDepth);
          end;
        ',':
          if mDepth = 0 then
          begin
            Result := Result + [Trim(Copy(ALine, mStart, mIndex - mStart))];
            mStart := mIndex + 1;
          end;
      end;
    end;
    Inc(mIndex);
  end;
  Result := Result + [Trim(Copy(ALine, mStart, mIndex - mStart))];
end;

/// <summary>Kette direkt vor AEnd (Position von "(", "[" bzw. ":="), ohne Leerraum; False ohne.</summary>
function ChainBefore(const ALine: string; AEnd: Integer; out AChain: string): Boolean;
var
  mMatch: TMatch;
begin
  mMatch := TRegEx.Match(Copy(ALine, 1, AEnd - 1), cChainAtEnd + '$');
  Result := mMatch.Success;
  AChain := '';
  if Result then
  begin
    AChain := Compact(mMatch.Groups[1].Value);
  end;
end;

/// <summary>DS.FieldValues['…'], DS.ParamValues['…'] bzw. DS['…'].</summary>
function IndexSite(const ABefore: string; var ACall: TDataNameCall): Boolean;
var
  mMatch: TMatch;
  mChain, mLast: string;
begin
  mMatch := TRegEx.Match(ABefore, cChainAtEnd + '\[\s*$');
  Result := mMatch.Success;
  if not Result then
  begin
    Exit;
  end;
  mChain := Compact(mMatch.Groups[1].Value);
  mLast := LastPart(mChain);
  ACall.Kind := TDataNameKind.Field;
  if SameText(mLast, 'FieldValues') or SameText(mLast, 'ParamValues') then
  begin
    ACall.Method := mLast;
    if SameText(mLast, 'ParamValues') then
    begin
      ACall.Kind := TDataNameKind.Param;
    end;
    Result := (Qualifier(mChain) <> '') and SplitChain(Qualifier(mChain), True, ACall.Owner, ACall.DataSet);
  end
  else
  begin
    // Kurzform DS['Name'] (Standardeigenschaft FieldValues); Method bleibt leer.
    ACall.Method := '';
    Result := SplitChain(mChain, False, ACall.Owner, ACall.DataSet);
  end;
end;

/// <summary>X.Eigenschaft := '…' für eine Eigenschaft aus cPropertySites.</summary>
function PropertySite(const ABefore: string; var ACall: TDataNameCall): Boolean;
var
  mMatch: TMatch;
  mChain, mProperty: string;
  mSite: TPropertySite;
begin
  Result := False;
  mMatch := TRegEx.Match(ABefore, cChainAtEnd + ':=\s*$');
  if not mMatch.Success then
  begin
    Exit;
  end;
  mChain := Compact(mMatch.Groups[1].Value);
  mProperty := LastPart(mChain);
  // Ohne Objekt davor (etwa in with): keine Namen.
  if Qualifier(mChain) = '' then
  begin
    Exit;
  end;
  for mSite in cPropertySites do
  begin
    if SameText(mSite.Name, mProperty) then
    begin
      ACall.Kind := TDataNameKind.Field;
      ACall.Method := mSite.Name;
      ACall.Via := mSite.Via;
      ACall.List := mSite.List;
      Exit(SplitChain(Qualifier(mChain), False, ACall.Owner, ACall.DataSet));
    end;
  end;
end;

/// <summary>Formular vor FindComponent: ohne bzw. Self das eigene (AOwner = ''), sonst ein einzelner Name.</summary>
function FormOwner(const AQualifier: string; out AOwner: string): Boolean;
begin
  AOwner := '';
  Result := (AQualifier = '') or SameText(AQualifier, 'Self');
  if not Result and IsValidIdent(AQualifier) then
  begin
    AOwner := AQualifier;
    Result := True;
  end;
end;

/// <summary>Eigene Hilfsroutine aus ARoutines für Methode AMethod mit Qualifizierer AQualifier, Literal im Argument
/// AArgument des Aufrufs an AParen.</summary>
function RoutineSite(const ALine: string; AParen, AArgument: Integer; const AMethod, AQualifier: string;
  const ARoutines: TArray<TFieldNameRoutine>; var ACall: TDataNameCall): Boolean;
var
  mRoutine: TFieldNameRoutine;
  mArguments: TArray<string>;
  mFetched: Boolean;
begin
  mArguments := nil;
  mFetched := False;
  for mRoutine in ARoutines do
  begin
    if not SameText(mRoutine.ShortName, AMethod) or (mRoutine.NameIndex <> AArgument) then
    begin
      Continue;
    end;
    ACall.Kind := TDataNameKind.Field;
    if mRoutine.Params then
    begin
      ACall.Kind := TDataNameKind.Param;
    end;
    if mRoutine.FromObject then
    begin
      Result := (AQualifier <> '') and SplitChain(AQualifier, True, ACall.Owner, ACall.DataSet);
    end
    else
    begin
      if not mFetched then
      begin
        mArguments := ArgumentsOf(ALine, AParen);
        mFetched := True;
      end;
      Result := (mRoutine.DataSetIndex <= High(mArguments)) and
        TRegEx.IsMatch(mArguments[mRoutine.DataSetIndex], '^\w+(\s*\.\s*\w+)*$') and
        SplitChain(mArguments[mRoutine.DataSetIndex], True, ACall.Owner, ACall.DataSet);
    end;
    if Result then
    begin
      Exit;
    end;
  end;
  Result := False;
end;

/// <summary>Locate, Lookup, FindComponent, FindChildControl und eigene Hilfsroutinen: das Literal ist ein ganzes
/// Argument des innersten offenen Aufrufs.</summary>
function CallSite(const ALine: string; AOpen: Integer; const ARoutines: TArray<TFieldNameRoutine>;
  var ACall: TDataNameCall): Boolean;
var
  mParen, mArgument: Integer;
  mCallee, mMethod, mQualifier: string;
begin
  Result := EnclosingCall(ALine, AOpen, mParen, mArgument) and ChainBefore(ALine, mParen, mCallee);
  if not Result then
  begin
    Exit;
  end;
  mMethod := LastPart(mCallee);
  mQualifier := Qualifier(mCallee);
  ACall.Method := mMethod;
  if (SameText(mMethod, 'Locate') and (mArgument = 0)) or
    (SameText(mMethod, 'Lookup') and ((mArgument = 0) or (mArgument = 2))) then
  begin
    ACall.Kind := TDataNameKind.Field;
    ACall.List := True;
    Exit((mQualifier <> '') and SplitChain(mQualifier, True, ACall.Owner, ACall.DataSet));
  end;
  if SameText(mMethod, 'FindComponent') and (mArgument = 0) then
  begin
    ACall.Kind := TDataNameKind.Component;
    ACall.Via := TDataNameVia.Components;
    Exit(FormOwner(mQualifier, ACall.Owner));
  end;
  if SameText(mMethod, 'FindChildControl') and (mArgument = 0) then
  begin
    ACall.Kind := TDataNameKind.Component;
    ACall.Via := TDataNameVia.Children;
    if (mQualifier = '') or SameText(mQualifier, 'Self') then
    begin
      Exit(True);
    end;
    Exit(SplitChain(mQualifier, False, ACall.Owner, ACall.DataSet));
  end;
  Result := RoutineSite(ALine, mParen, mArgument, mMethod, mQualifier, ARoutines, ACall);
end;

{ Formulardatei }

/// <summary>Objekt AName unter AObject (auch AObject selbst, keine Collection-Einträge); AParent ist das Objekt, in
/// dem es steht (nil beim Wurzelobjekt).</summary>
function FindNamed(AObject: TDfmObject; const AName: string; out AParent: TDfmObject): TDfmObject;
var
  mChild, mParent: TDfmObject;
begin
  AParent := nil;
  if (AObject.Kind <> TDfmObjectKind.Item) and SameText(AObject.Name, AName) then
  begin
    Exit(AObject);
  end;
  for mChild in AObject.Children do
  begin
    Result := FindNamed(mChild, AName, mParent);
    if Result <> nil then
    begin
      AParent := mParent;
      if AParent = nil then
      begin
        AParent := AObject;
      end;
      Exit;
    end;
  end;
  Result := nil;
end;

/// <summary>Wert der Eigenschaft AName von AObject als Text; False, wenn sie nicht gesetzt ist.</summary>
function PropertyText(AObject: TDfmObject; const AName: string; out AText: string): Boolean;
var
  mProp: TDfmProperty;
begin
  AText := '';
  for mProp in AObject.Properties do
  begin
    if SameText(mProp.Name, AName) then
    begin
      if not TStringLiterals.PlainText(mProp.Value, AText) then
      begin
        AText := Trim(mProp.Value);
      end;
      Exit(True);
    end;
  end;
  Result := False;
end;

function HasProperty(AObject: TDfmObject; const AName: string): Boolean;
var
  mText: string;
begin
  Result := PropertyText(AObject, AName, mText);
end;

/// <summary>Besucht die Formulardateien, in denen Objekte des Formulars AOwner stehen, wie TDataFieldNames.Lookup:
/// ohne AOwner die der eigenen Unit, mit AOwner die eigene, wenn ihr Wurzelobjekt so heißt, sonst die der Units mit
/// einer globalen Variablen AOwner (über den Index). True, sobald AVisit True liefert.</summary>
function ForEachForm(const ASource: TDataLookupSource; const AOwner: string; const AVisit: TFormVisit): Boolean;

  function InUnit(const AUnitFile, AUnitText: string; ARoot: Boolean): Boolean;
  var
    mFormFile, mFormText: string;
    mDocument: TDfmDocument;
  begin
    for mFormFile in TFormFiles.FormFiles(AUnitFile, AUnitText) do
    begin
      if not ASource.ReadText(mFormFile, mFormText) or (Length(mFormText) > cMaxFormLength) then
      begin
        Continue;
      end;
      mDocument := TDfmParser.Parse(mFormText);
      try
        if (mDocument.Root <> nil) and (not ARoot or SameText(mDocument.Root.Name, AOwner)) and
          AVisit(mDocument.Root) then
        begin
          Exit(True);
        end;
      finally
        mDocument.Free;
      end;
    end;
    Result := False;
  end;

var
  mLocation: TSymbolLocation;
  mUnitText: string;
  mUnits: Integer;
begin
  Result := False;
  if not Assigned(ASource.ReadText) then
  begin
    Exit;
  end;
  if InUnit(ASource.FileName, ASource.Text, AOwner <> '') then
  begin
    Exit(True);
  end;
  if (AOwner = '') or (ASource.Index = nil) then
  begin
    Exit;
  end;
  // Globale Variable des Datenmoduls bzw. Formulars: Formulardatei ihrer Unit.
  mUnits := 0;
  for mLocation in ASource.Index.FindSymbols(AOwner) do
  begin
    if (mLocation.Symbol.Kind = TIndexSymbolKind.Variable) and (mLocation.Symbol.Container = '') and
      not SameText(mLocation.FileName, ASource.FileName) then
    begin
      Inc(mUnits);
      if mUnits > cMaxOwnerUnits then
      begin
        Break;
      end;
      if ASource.ReadText(mLocation.FileName, mUnitText) and InUnit(mLocation.FileName, mUnitText, False) then
      begin
        Exit(True);
      end;
    end;
  end;
end;

/// <summary>Wert der Eigenschaft AProperty des Objekts AName im Formular AOwner.</summary>
function PropertyOf(const ASource: TDataLookupSource; const AOwner, AName, AProperty: string;
  out AValue: string): Boolean;
var
  mName, mProperty, mValue: string;
begin
  mName := AName;
  mProperty := AProperty;
  mValue := '';
  Result := ForEachForm(ASource, AOwner,
    function(ARoot: TDfmObject): Boolean
    var
      mObject, mParent: TDfmObject;
    begin
      mObject := FindNamed(ARoot, mName, mParent);
      Result := (mObject <> nil) and PropertyText(mObject, mProperty, mValue);
    end);
  AValue := mValue;
end;

/// <summary>Objekt, in dem das Objekt AName im Formular AOwner steht (beim persistenten Feld die Datenmenge); nicht
/// das Wurzelobjekt.</summary>
function ParentOf(const ASource: TDataLookupSource; const AOwner, AName: string; out AParent: string): Boolean;
var
  mName, mParentName: string;
begin
  mName := AName;
  mParentName := '';
  Result := ForEachForm(ASource, AOwner,
    function(ARoot: TDfmObject): Boolean
    var
      mObject, mParent: TDfmObject;
    begin
      mObject := FindNamed(ARoot, mName, mParent);
      Result := (mObject <> nil) and (mParent <> nil) and (mParent <> ARoot) and (mParent.Name <> '');
      if Result then
      begin
        mParentName := mParent.Name;
      end;
    end);
  AParent := mParentName;
end;

/// <summary>Verweis auf eine Komponente in der Formulardatei ("dsOrders" bzw. "DM.dsOrders"): Name und, mit Punkt,
/// das Formular davor; ohne Punkt bleibt AOwner.</summary>
function SplitReference(const AValue: string; var AOwner: string; out AName: string): Boolean;
var
  mDot: Integer;
begin
  AName := '';
  Result := TRegEx.IsMatch(AValue, '^\w+(\.\w+)?$');
  if not Result then
  begin
    Exit;
  end;
  mDot := Pos('.', AValue);
  AName := AValue;
  if mDot > 0 then
  begin
    AOwner := Copy(AValue, 1, mDot - 1);
    AName := Copy(AValue, mDot + 1, MaxInt);
  end;
end;

/// <summary>Eigenschaften, über die der Weg AVia von X zur Datenmenge führt.</summary>
function StepsOf(AVia: TDataNameVia): TArray<string>;
begin
  case AVia of
    TDataNameVia.DataSource:
      Result := ['DataSource', 'DataSet'];
    TDataNameVia.ListSource:
      Result := ['ListSource', 'DataSet'];
    TDataNameVia.MasterSource:
      Result := ['MasterSource', 'DataSet'];
    TDataNameVia.LookupDataSet:
      Result := ['LookupDataSet'];
  else
    Result := nil;
  end;
end;

/// <summary>Folgt dem Weg von ACall zur Datenmenge in der Formulardatei; ATarget ist dann ein Aufruf an der
/// Datenmenge selbst (Via = DataSet). False, wenn ein Schritt fehlt.</summary>
function Follow(const ASource: TDataLookupSource; const ACall: TDataNameCall; out ATarget: TDataNameCall): Boolean;
var
  mStep, mValue, mOwner, mName: string;
begin
  ATarget := ACall;
  ATarget.Via := TDataNameVia.DataSet;
  case ACall.Via of
    TDataNameVia.DataSet:
      Exit(True);
    TDataNameVia.FieldOwner:
      Exit(ParentOf(ASource, ACall.Owner, ACall.DataSet, ATarget.DataSet));
  end;
  mOwner := ACall.Owner;
  mName := ACall.DataSet;
  for mStep in StepsOf(ACall.Via) do
  begin
    if not PropertyOf(ASource, mOwner, mName, mStep, mValue) or not SplitReference(mValue, mOwner, mName) then
    begin
      Exit(False);
    end;
  end;
  ATarget.Owner := mOwner;
  ATarget.DataSet := mName;
  Result := mName <> '';
end;

procedure AddName(var ANames: TArray<TDataName>; const AName, ATypeName: string);
var
  mItem: TDataName;
begin
  if (AName = '') or TDataFieldNames.Contains(ANames, AName) then
  begin
    Exit;
  end;
  mItem.Name := AName;
  mItem.TypeName := ATypeName;
  ANames := ANames + [mItem];
end;

/// <summary>Alle Komponenten unter AObject (FindComponent); in eingebettete Frames (inline) nicht hinein, sie gehören
/// dem Frame.</summary>
procedure AddComponents(AObject: TDfmObject; var ANames: TArray<TDataName>);
var
  mChild: TDfmObject;
begin
  for mChild in AObject.Children do
  begin
    if mChild.Kind = TDfmObjectKind.Item then
    begin
      Continue;
    end;
    AddName(ANames, mChild.Name, mChild.TypeName);
    if mChild.Kind <> TDfmObjectKind.Inline_ then
    begin
      AddComponents(mChild, ANames);
    end;
  end;
end;

/// <summary>Direkte Steuerelemente von AObject (FindChildControl). Am Wurzelobjekt stehen auch nicht-visuelle
/// Komponenten: Dort zählen nur Objekte mit Width oder Height und geerbte bzw. eingebettete.</summary>
procedure AddControls(AObject: TDfmObject; ARoot: Boolean; var ANames: TArray<TDataName>);
var
  mChild: TDfmObject;
begin
  for mChild in AObject.Children do
  begin
    if (mChild.Kind <> TDfmObjectKind.Item) and (not ARoot or (mChild.Kind <> TDfmObjectKind.Object_) or
      HasProperty(mChild, 'Width') or HasProperty(mChild, 'Height')) then
    begin
      AddName(ANames, mChild.Name, mChild.TypeName);
    end;
  end;
end;

/// <summary>Komponentennamen für ACall (FindComponent, FindChildControl); AFound: Formular bzw. Objekt gefunden.
/// </summary>
function ComponentNames(const ASource: TDataLookupSource; const ACall: TDataNameCall;
  out AFound: Boolean): TArray<TDataName>;
var
  mNames: TArray<TDataName>;
  mName: string;
  mChildren: Boolean;
begin
  mNames := nil;
  mName := ACall.DataSet;
  mChildren := ACall.Via = TDataNameVia.Children;
  AFound := ForEachForm(ASource, ACall.Owner,
    function(ARoot: TDfmObject): Boolean
    var
      mObject, mParent: TDfmObject;
    begin
      mObject := ARoot;
      if mName <> '' then
      begin
        mObject := FindNamed(ARoot, mName, mParent);
      end;
      Result := mObject <> nil;
      if not Result then
      begin
        Exit;
      end;
      if mChildren then
      begin
        AddControls(mObject, mObject = ARoot, mNames);
      end
      else
      begin
        AddComponents(ARoot, mNames);
      end;
    end);
  Result := mNames;
end;

/// <summary>ANames ohne die Namen aus ATaken.</summary>
function WithoutTaken(const ANames: TArray<TDataName>; const ATaken: TArray<string>): TArray<TDataName>;
var
  mName: TDataName;
begin
  if Length(ATaken) = 0 then
  begin
    Exit(ANames);
  end;
  Result := nil;
  for mName in ANames do
  begin
    if IndexText(mName.Name, ATaken) < 0 then
    begin
      Result := Result + [mName];
    end;
  end;
end;

{ TDataNameSites }

class function TDataNameSites.Recognize(const ALine: string; AOpen, AClose: Integer;
  const ARoutines: TArray<TFieldNameRoutine>; var ACall: TDataNameCall): Boolean;
var
  mBefore: string;
begin
  mBefore := Copy(ALine, 1, AOpen - 1);
  Result := IndexSite(mBefore, ACall);
  if not Result then
  begin
    ACall := Default(TDataNameCall);
    Result := PropertySite(mBefore, ACall);
  end;
  if not Result then
  begin
    ACall := Default(TDataNameCall);
    Result := CallSite(ALine, AOpen, ARoutines, ACall);
  end;
end;

/// <summary>Name eines Stücks der Liste: ohne Leerraum und ohne Zusatz hinter ":" (IndexFieldNames "Name:D").
/// </summary>
function ItemName(const APart: string): string;
var
  mColon: Integer;
begin
  Result := Trim(APart);
  mColon := Pos(':', Result);
  if mColon > 0 then
  begin
    Result := Trim(Copy(Result, 1, mColon - 1));
  end;
end;

class procedure TDataNameSites.Narrow(const ALine: string; ACharacter: Integer; var ACall: TDataNameCall);
var
  mRaw, mName: string;
  mCursor, mStart, mEnd, mPartStart, mIndex: Integer;
begin
  ACall.ItemStart := ACall.ContentStart;
  ACall.ItemEnd := ACall.ContentEnd;
  ACall.Item := ACall.Content;
  ACall.Taken := nil;
  if not ACall.List then
  begin
    Exit;
  end;
  // Inhalt wie in der Zeile (Spalten zählen ab ContentStart); der Cursor als Abstand davon.
  mRaw := Copy(ALine, ACall.ContentStart + 1, ACall.ContentEnd - ACall.ContentStart);
  mCursor := ACharacter - ACall.ContentStart;
  if mCursor < 0 then
  begin
    mCursor := 0;
  end;
  if mCursor > Length(mRaw) then
  begin
    mCursor := Length(mRaw);
  end;
  // Stück zwischen den ";" um den Cursor, ohne Leerraum am Rand.
  mStart := mCursor;
  while (mStart > 0) and (mRaw[mStart] <> ';') do
  begin
    Dec(mStart);
  end;
  mEnd := mCursor;
  while (mEnd < Length(mRaw)) and (mRaw[mEnd + 1] <> ';') do
  begin
    Inc(mEnd);
  end;
  while (mStart < mCursor) and CharInSet(mRaw[mStart + 1], [' ', #9]) do
  begin
    Inc(mStart);
  end;
  while (mEnd > mCursor) and CharInSet(mRaw[mEnd], [' ', #9]) do
  begin
    Dec(mEnd);
  end;
  ACall.ItemStart := ACall.ContentStart + mStart;
  ACall.ItemEnd := ACall.ContentStart + mEnd;
  ACall.Item := Copy(mRaw, mStart + 1, mEnd - mStart);
  // Die übrigen Stücke sind schon genannt.
  mPartStart := 0;
  for mIndex := 1 to Length(mRaw) + 1 do
  begin
    if (mIndex > Length(mRaw)) or (mRaw[mIndex] = ';') then
    begin
      // Stück von mPartStart (Abstand) bis vor mIndex; das Stück am Cursor zählt nicht.
      if (mCursor < mPartStart) or (mCursor > mIndex - 1) then
      begin
        mName := ItemName(Copy(mRaw, mPartStart + 1, mIndex - 1 - mPartStart));
        if (mName <> '') and (IndexText(mName, ACall.Taken) < 0) then
        begin
          ACall.Taken := ACall.Taken + [mName];
        end;
      end;
      mPartStart := mIndex;
    end;
  end;
end;

class function TDataNameSites.IsClassic(const ACall: TDataNameCall): Boolean;
begin
  Result := (ACall.Kind <> TDataNameKind.Component) and (ACall.Via = TDataNameVia.DataSet) and
    MatchText(ACall.Method, cClassicMethods);
end;

class function TDataNameSites.Answer(const ASource: TDataLookupSource; const ACall: TDataNameCall): TDataNameAnswer;
var
  mTarget: TDataNameCall;
begin
  Result := Default(TDataNameAnswer);
  if not Assigned(ASource.ReadText) then
  begin
    Exit;
  end;
  if ACall.Kind = TDataNameKind.Component then
  begin
    Result.Names := ComponentNames(ASource, ACall, Result.Found);
  end
  else if Follow(ASource, ACall, mTarget) then
  begin
    Result.Names := TDataFieldNames.Lookup(ASource, mTarget, Result.Sql, Result.Found);
    Result.DataSet := mTarget.DisplayName;
  end;
  Result.Names := WithoutTaken(Result.Names, ACall.Taken);
end;

end.
