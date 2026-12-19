unit dpcc.Common.Lsp.DeclaringUnits;

// Wissensdienst, Stufe 1 (Server): Anfrage dpcc/declaringUnits. Welche Units deklarieren den Bezeichner "name"
// als importierbares Symbol (interface, oberste Ebene)? Quelle ist derselbe Namensindex wie für die Einträge
// „+ Unit“ der Vervollständigung (TImportNames, dpcc.Common.Index.NameIndex), dazu die Typen aus den Packages der IDE
// ohne Quelltext. Der Server sortiert; das Plugin reicht die Liste über seinen Wissensdienst (dpcc.Core.Knowledge) an
// andere Plugins weiter. Nur Wissen: keine Diagnose, keine Änderung am Quelltext.
// Anfrage:  { "textDocument": { "uri": … }, "name": "TStringList" }
//   Die Datei wählt das Projekt (Suchpfade, Unit-Namespaces) und fällt als eigene Unit weg; sie muss nicht geöffnet
//   sein.
// Antwort:  { "available": true, "indexing": false, "generation": 17, "total": 2, "units": [
//   { "unit": "System.Classes", "origin": "library", "kind": "class", "usage": 12, "shortForm": true,
//     "shortName": "Classes" }, … ] }
//   available: Der Index hat überhaupt Units (sonst ist die leere Liste kein Ergebnis). indexing: Der Index wird noch
//   aufgebaut, die Liste kann unvollständig sein. Die Anfrage wartet nie auf den Index. total: Zahl der Units vor der
//   Kappung auf cMaxUnits.
//   origin: project (Unit der .dproj oder im Projektordner), searchPath, library, ide. kind: class, record, interface, type, const, var, routine,
//   enumvalue. shortForm: Der Scope-Präfix der Unit steht in den Unit-Namespaces des Projekts; shortName ist dann der
//   Name ohne ihn.
// Rangfolge (Entscheid E5 des Konzepts): Herkunft (Projekt, Suchpfad, Bibliothek, IDE-Package), dann Scope im Projekt
// vor fremdem Scope (VCL-Projekt: Vcl.Graphics vor FMX.Graphics), dann Art (Typ vor Routine vor Variable vor Konstante
// und Aufzählungswert), dann Nutzungsstatistik, dann Name. Je Unit ein Eintrag (der beste ihrer Treffer).
// Nicht dabei: Symbole aus Zweigen, die unter der aktiven Konfiguration nicht gelten, und Werte von Aufzählungen unter
// {$SCOPEDENUMS ON} (sie gelten nur mit Typpräfix).

interface

uses
  System.JSON,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.NameIndex,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Lsp.IdeTypes,
  dpcc.Common.Lsp.Completion;

type
  {$SCOPEDENUMS ON}
  /// <summary>Herkunft einer Unit in der Reihenfolge der Rangfolge.</summary>
  TDeclaringOrigin = (Project, SearchPath, Library_, Ide);
  {$SCOPEDENUMS OFF}

  /// <summary>Eine Unit, die den gesuchten Namen deklariert.</summary>
  TDeclaringUnit = record
    UnitName: string;
    FileName: string;
    Origin: TDeclaringOrigin;
    /// <summary>class, record, interface, type, const, var, routine, enumvalue.</summary>
    Kind: string;
    /// <summary>0 = Typ, 1 = Routine, 2 = Variable, 3 = Konstante oder Aufzählungswert.</summary>
    KindRank: Integer;
    /// <summary>0 = Scope-Präfix in den Unit-Namespaces des Projekts, 1 = sonst.</summary>
    ScopeRank: Integer;
    Usage: Integer;
    ShortForm: Boolean;
    ShortName: string;
  end;

  /// <summary>Was die Suche braucht; Felder leer = ohne Projektbezug.</summary>
  TDeclaringUnitsQuery = record
    Name: string;
    /// <summary>Datei der Anfrage: ihre eigene Unit fällt weg.</summary>
    FileName: string;
    Namespaces: TArray<string>;
    /// <summary>Dateien der Projekt-Units (aus der .dproj), absolut.</summary>
    ProjectFiles: TArray<string>;
    /// <summary>Suchpfade des Projekts, absolut.</summary>
    SearchPaths: TArray<string>;
    /// <summary>Ordner des Projekts (der .dproj; ohne .dproj der Arbeitsbereich), absolut; '' ohne.</summary>
    ProjectFolder: string;
    IdeTypes: TArray<TIdeTypeEntry>;
  end;

  /// <summary>Suche und Rangfolge ohne Protokoll; threadsicher, solange die Eingaben es sind.</summary>
  TDeclaringUnitsSearch = class
  public
    /// <summary>Units aus ANames (und AQuery.IdeTypes), die AQuery.Name deklarieren, sortiert nach der Rangfolge;
    /// AUsage darf nil sein.</summary>
    class function Find(const ANames: TImportNameIndex; const AQuery: TDeclaringUnitsQuery;
      const AUsage: IIndexUsage): TArray<TDeclaringUnit>; static;
    /// <summary>Rangfolge: negativ, wenn A vor B steht.</summary>
    class function Compare(const A, B: TDeclaringUnit): Integer; static;
    /// <summary>Art im Format der Antwort.</summary>
    class function KindName(AKind: TIndexSymbolKind): string; static;
    /// <summary>Rang der Art (0 Typ, 1 Routine, 2 Variable, 3 Konstante und Aufzählungswert).</summary>
    class function KindRank(AKind: TIndexSymbolKind): Integer; static;
    /// <summary>Längster Namespace aus ANamespaces, mit dem AUnitName beginnt (Namespace + "."); AShortName ist der
    /// Rest. False ohne.</summary>
    class function ScopeOf(const AUnitName: string; const ANamespaces: TArray<string>; out AShortName: string):
      Boolean; static;
    class function OriginName(AOrigin: TDeclaringOrigin): string; static;
  end;

  /// <summary>Projekt der Datei AFileName; False ohne.</summary>
  TDeclaringUnitsProjectFunc = reference to function(const AFileName: string; out AProject: TProjectInfo): Boolean;

  /// <summary>Anfrage dpcc/declaringUnits am Dispatcher (nebenläufig, wartet nie auf den Index).</summary>
  TLspDeclaringUnits = class
  public const
    cMethod = 'dpcc/declaringUnits';
    /// <summary>Höchstens so viele Units in der Antwort.</summary>
    cMaxUnits = 100;
  private
    FIndex: ISymbolIndex;
    FCompletion: TLspCompletion;
    FProjectFor: TDeclaringUnitsProjectFunc;
    function Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken): TJSONValue;
  public
    /// <summary>ACompletion gehört dem Aufrufer und muss länger leben; von ihr kommen Namespaces, Ladezustand des
    /// Index und die Typen der IDE.</summary>
    constructor Create(const AIndex: ISymbolIndex; ACompletion: TLspCompletion);
    procedure Attach(ADispatcher: TJsonRpcDispatcher);
    /// <summary>Antwort für AFileName und AName (Format siehe Kopf der Unit); gehört dem Aufrufer.</summary>
    function Answer(const AFileName, AName: string): TJSONObject;
    /// <summary>Projekt zur Datei (Suchpfade, Projekt-Units, Namespaces); ohne Zuweisung gelten die Namespaces der
    /// Vervollständigung und jede Unit außerhalb der Bibliothek als Projekt-Unit.</summary>
    property ProjectFor: TDeclaringUnitsProjectFunc read FProjectFor write FProjectFor;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  System.Generics.Defaults,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Localization.Texts;

{$SCOPEDENUMS ON}

type
  TDeclaringUnitsText = (MissingFields);

const
  cTexts: array[TDeclaringUnitsText] of TDpccText = (
    (De: 'Felder "textDocument.uri" und "name" fehlen in ';
     En: 'Fields "textDocument.uri" and "name" missing in '));

  cOriginNames: array[TDeclaringOrigin] of string = ('project', 'searchPath', 'library', 'ide');

{ TDeclaringUnitsSearch }

class function TDeclaringUnitsSearch.OriginName(AOrigin: TDeclaringOrigin): string;
begin
  Result := cOriginNames[AOrigin];
end;

class function TDeclaringUnitsSearch.KindName(AKind: TIndexSymbolKind): string;
begin
  case AKind of
    TIndexSymbolKind.ClassType:
      Result := 'class';
    TIndexSymbolKind.RecordType:
      Result := 'record';
    TIndexSymbolKind.InterfaceType:
      Result := 'interface';
    TIndexSymbolKind.ObjectType, TIndexSymbolKind.HelperType, TIndexSymbolKind.EnumType,
    TIndexSymbolKind.TypeAlias:
      Result := 'type';
    TIndexSymbolKind.EnumMember:
      Result := 'enumvalue';
    TIndexSymbolKind.Constant:
      Result := 'const';
    TIndexSymbolKind.Variable, TIndexSymbolKind.Field, TIndexSymbolKind.Property_:
      Result := 'var';
  else
    Result := 'routine';
  end;
end;

class function TDeclaringUnitsSearch.KindRank(AKind: TIndexSymbolKind): Integer;
begin
  if AKind in [TIndexSymbolKind.ClassType, TIndexSymbolKind.ObjectType, TIndexSymbolKind.RecordType,
    TIndexSymbolKind.InterfaceType, TIndexSymbolKind.HelperType, TIndexSymbolKind.EnumType,
    TIndexSymbolKind.TypeAlias] then
  begin
    Result := 0;
  end
  else if AKind in [TIndexSymbolKind.Routine, TIndexSymbolKind.Method, TIndexSymbolKind.Constructor_] then
  begin
    Result := 1;
  end
  else if AKind in [TIndexSymbolKind.Variable, TIndexSymbolKind.Field, TIndexSymbolKind.Property_] then
  begin
    Result := 2;
  end
  else
  begin
    Result := 3;
  end;
end;

class function TDeclaringUnitsSearch.ScopeOf(const AUnitName: string; const ANamespaces: TArray<string>;
  out AShortName: string): Boolean;
var
  mNamespace, mBest: string;
begin
  mBest := '';
  for mNamespace in ANamespaces do
  begin
    if (mNamespace <> '') and (Length(mNamespace) > Length(mBest)) and
      (Length(AUnitName) > Length(mNamespace) + 1) and AUnitName.StartsWith(mNamespace + '.', True) then
    begin
      mBest := mNamespace;
    end;
  end;
  Result := mBest <> '';
  AShortName := '';
  if Result then
  begin
    AShortName := Copy(AUnitName, Length(mBest) + 2, MaxInt);
  end;
end;

class function TDeclaringUnitsSearch.Compare(const A, B: TDeclaringUnit): Integer;
begin
  Result := Ord(A.Origin) - Ord(B.Origin);
  if Result = 0 then
  begin
    Result := A.ScopeRank - B.ScopeRank;
  end;
  if Result = 0 then
  begin
    Result := A.KindRank - B.KindRank;
  end;
  if Result = 0 then
  begin
    Result := B.Usage - A.Usage;
  end;
  if Result = 0 then
  begin
    Result := CompareText(A.UnitName, B.UnitName);
  end;
end;

/// <summary>Ordner ohne Trenner am Ende, für den Vergleich.</summary>
function FolderOf(const APath: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(APath);
end;

/// <summary>Herkunft einer Unit außerhalb der Bibliothek: Projekt-Unit der .dproj oder Unit im Projektordner, sonst
/// Suchpfad, sonst Projekt (andere Projekte der Gruppe).</summary>
function OriginOf(const AUnitInfo: TCatalogUnit; const AQuery: TDeclaringUnitsQuery): TDeclaringOrigin;
var
  mFile, mFolder, mPath: string;
begin
  if AUnitInfo.Library_ then
  begin
    Exit(TDeclaringOrigin.Library_);
  end;
  for mFile in AQuery.ProjectFiles do
  begin
    if SameText(mFile, AUnitInfo.FileName) then
    begin
      Exit(TDeclaringOrigin.Project);
    end;
  end;
  mFolder := FolderOf(ExtractFileDir(AUnitInfo.FileName));
  if (AQuery.ProjectFolder <> '') and SameText(FolderOf(AQuery.ProjectFolder), mFolder) then
  begin
    Exit(TDeclaringOrigin.Project);
  end;
  for mPath in AQuery.SearchPaths do
  begin
    if (mPath <> '') and SameText(FolderOf(mPath), mFolder) then
    begin
      Exit(TDeclaringOrigin.SearchPath);
    end;
  end;
  Result := TDeclaringOrigin.Project;
end;

/// <summary>Gilt das Katalogsymbol unqualifiziert unter der aktiven Konfiguration?</summary>
function Importable(const ASymbol: TCatalogSymbol): Boolean;
begin
  Result := ((ASymbol.Flags and TCatalogSymbol.cCatalogUnavailable) = 0) and
    not ((ASymbol.Kind = TIndexSymbolKind.EnumMember) and ((ASymbol.Flags and TCatalogSymbol.cCatalogScopedEnum) <> 0));
end;

/// <summary>Trägt AUnit in ABest ein oder ersetzt dort den schlechteren Treffer derselben Unit.</summary>
procedure Keep(ABest: TDictionary<string, TDeclaringUnit>; const AUnit: TDeclaringUnit);
var
  mKey: string;
  mOld: TDeclaringUnit;
begin
  mKey := UpperCase(AUnit.UnitName);
  if not ABest.TryGetValue(mKey, mOld) or (TDeclaringUnitsSearch.Compare(AUnit, mOld) < 0) then
  begin
    ABest.AddOrSetValue(mKey, AUnit);
  end;
end;

function NewUnit(const AUnitName, AFileName: string; AOrigin: TDeclaringOrigin; const AKind: string; AKindRank: Integer;
  const AQuery: TDeclaringUnitsQuery; const AUsage: IIndexUsage): TDeclaringUnit;
begin
  Result := Default(TDeclaringUnit);
  Result.UnitName := AUnitName;
  Result.FileName := AFileName;
  Result.Origin := AOrigin;
  Result.Kind := AKind;
  Result.KindRank := AKindRank;
  Result.ShortForm := TDeclaringUnitsSearch.ScopeOf(AUnitName, AQuery.Namespaces, Result.ShortName);
  Result.ScopeRank := Ord(not Result.ShortForm);
  if AUsage <> nil then
  begin
    Result.Usage := AUsage.Score(AUnitName);
  end;
end;

class function TDeclaringUnitsSearch.Find(const ANames: TImportNameIndex; const AQuery: TDeclaringUnitsQuery;
  const AUsage: IIndexUsage): TArray<TDeclaringUnit>;
var
  mBest: TDictionary<string, TDeclaringUnit>;
  mMask: UInt64;
  mEntry: TImportNameEntry;
  mUnitInfo: TCatalogUnit;
  mSymbol: TCatalogSymbol;
  mOwnName: string;
  mType: TIdeTypeEntry;
  mKind: string;
  mList: TList<TDeclaringUnit>;
begin
  Result := nil;
  if AQuery.Name = '' then
  begin
    Exit;
  end;
  mOwnName := ChangeFileExt(ExtractFileName(AQuery.FileName), '');
  mMask := TImportNameIndex.MaskOf(AQuery.Name);
  mBest := TDictionary<string, TDeclaringUnit>.Create;
  try
    for mEntry in ANames.Entries do
    begin
      // Gleicher Name ohne Groß/Klein hat dieselbe Maske; erst dann der Textvergleich.
      if mEntry.Mask <> mMask then
      begin
        Continue;
      end;
      mUnitInfo := ANames.Units[mEntry.UnitPos];
      mSymbol := mUnitInfo.Symbols[mEntry.SymbolPos];
      if not SameText(mSymbol.Name, AQuery.Name) or not Importable(mSymbol) or (mUnitInfo.UnitName = '') or
        SameText(mUnitInfo.UnitName, mOwnName) or SameText(mUnitInfo.FileName, AQuery.FileName) then
      begin
        Continue;
      end;
      Keep(mBest, NewUnit(mUnitInfo.UnitName, mUnitInfo.FileName, OriginOf(mUnitInfo, AQuery),
        KindName(mSymbol.Kind), KindRank(mSymbol.Kind), AQuery, AUsage));
    end;
    // Typen aus Packages der IDE ohne Quelltext: nur Units, die der Index nicht schon nennt.
    for mType in AQuery.IdeTypes do
    begin
      if not SameText(mType.Name, AQuery.Name) or (mType.UnitName = '') or SameText(mType.UnitName, mOwnName) or
        mBest.ContainsKey(UpperCase(mType.UnitName)) then
      begin
        Continue;
      end;
      mKind := 'type';
      if mType.Parent <> '' then
      begin
        mKind := 'class';
      end;
      Keep(mBest, NewUnit(mType.UnitName, '', TDeclaringOrigin.Ide, mKind, 0, AQuery, AUsage));
    end;
    mList := TList<TDeclaringUnit>.Create(mBest.Values);
    try
      mList.Sort(TComparer<TDeclaringUnit>.Construct(
        function(const A, B: TDeclaringUnit): Integer
        begin
          Result := TDeclaringUnitsSearch.Compare(A, B);
        end));
      Result := mList.ToArray;
    finally
      mList.Free;
    end;
  finally
    mBest.Free;
  end;
end;

{ TLspDeclaringUnits }

constructor TLspDeclaringUnits.Create(const AIndex: ISymbolIndex; ACompletion: TLspCompletion);
begin
  inherited Create;
  FIndex := AIndex;
  FCompletion := ACompletion;
end;

procedure TLspDeclaringUnits.Attach(ADispatcher: TJsonRpcDispatcher);
begin
  ADispatcher.RegisterConcurrentRequest(cMethod, Handle);
end;

function TLspDeclaringUnits.Answer(const AFileName, AName: string): TJSONObject;
var
  mQuery: TDeclaringUnitsQuery;
  mProject: TProjectInfo;
  mProjectUnit: TProjectUnit;
  mNames: TImportNameIndex;
  mUnits: TArray<TDeclaringUnit>;
  mArray: TJSONArray;
  mItem: TJSONObject;
  mIndex: Integer;
  mIndexing: Boolean;
begin
  mQuery := Default(TDeclaringUnitsQuery);
  mQuery.Name := Trim(AName);
  if mQuery.Name.StartsWith('&') then
  begin
    Delete(mQuery.Name, 1, 1);
  end;
  mQuery.FileName := AFileName;
  mQuery.Namespaces := FCompletion.Hooks.Namespaces;
  if Assigned(FProjectFor) and FProjectFor(AFileName, mProject) then
  begin
    if Length(mProject.Namespaces) > 0 then
    begin
      mQuery.Namespaces := mProject.Namespaces;
    end;
    mQuery.SearchPaths := mProject.SearchPaths;
    // Ohne .dproj (Ordner, Beschreibung in dpcc.json) setzt Shell.Workspace.Loader den Arbeitsbereich als ersten
    // Suchpfad; er ist dann der Projektordner.
    if mProject.FileName <> '' then
    begin
      mQuery.ProjectFolder := ExtractFileDir(mProject.FileName);
    end
    else if Length(mProject.SearchPaths) > 0 then
    begin
      mQuery.ProjectFolder := mProject.SearchPaths[0];
    end;
    for mProjectUnit in mProject.Units do
    begin
      mQuery.ProjectFiles := mQuery.ProjectFiles + [mProjectUnit.FileName];
    end;
    if mProject.MainSource <> '' then
    begin
      mQuery.ProjectFiles := mQuery.ProjectFiles + [mProject.MainSource];
    end;
  end;
  if Assigned(FCompletion.Hooks.IdeTypesFor) then
  begin
    mQuery.IdeTypes := FCompletion.Hooks.IdeTypesFor();
  end;
  mIndexing := Assigned(FCompletion.Hooks.IndexingFor) and FCompletion.Hooks.IndexingFor();
  mNames := TImportNames.Current(FIndex);
  mUnits := TDeclaringUnitsSearch.Find(mNames, mQuery, FIndex.Usage);
  Result := TJSONObject.Create;
  Result.AddPair('available', TJSONBool.Create((Length(mNames.Units) > 0) or (Length(mQuery.IdeTypes) > 0)));
  Result.AddPair('indexing', TJSONBool.Create(mIndexing));
  Result.AddPair('generation', TJSONNumber.Create(mNames.Generation));
  Result.AddPair('total', TJSONNumber.Create(Length(mUnits)));
  mArray := TJSONArray.Create;
  Result.AddPair('units', mArray);
  for mIndex := 0 to High(mUnits) do
  begin
    if mIndex >= cMaxUnits then
    begin
      Break;
    end;
    mItem := TJSONObject.Create;
    mItem.AddPair('unit', mUnits[mIndex].UnitName);
    mItem.AddPair('origin', TDeclaringUnitsSearch.OriginName(mUnits[mIndex].Origin));
    mItem.AddPair('kind', mUnits[mIndex].Kind);
    mItem.AddPair('usage', TJSONNumber.Create(mUnits[mIndex].Usage));
    mItem.AddPair('shortForm', TJSONBool.Create(mUnits[mIndex].ShortForm));
    mItem.AddPair('shortName', mUnits[mIndex].ShortName);
    mArray.AddElement(mItem);
  end;
end;

function TLspDeclaringUnits.Handle(const AParams: TJSONValue; const ACancellation: IJsonRpcCancellationToken):
  TJSONValue;
var
  mUri, mName: string;
begin
  if not ((AParams is TJSONObject) and TJSONObject(AParams).TryGetValue<string>('textDocument.uri', mUri) and
    TJSONObject(AParams).TryGetValue<string>('name', mName)) then
  begin
    raise EJsonRpcError.Create(TJsonRpcErrorCode.cInvalidParams,
      cTexts[TDeclaringUnitsText.MissingFields].Text + cMethod);
  end;
  ACancellation.ThrowIfCancellationRequested;
  Result := Answer(TDocumentUris.ToPath(mUri), mName);
end;

end.
