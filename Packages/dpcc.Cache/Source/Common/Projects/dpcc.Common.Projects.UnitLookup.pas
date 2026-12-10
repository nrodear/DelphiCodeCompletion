unit dpcc.Common.Projects.UnitLookup;

// Unit-Suche wie beim Compiler für uses-unit-not-found (#1016). Anders als
// TUnitResolver, der Quelltexte für den Index sucht, zählt hier auch die
// übersetzte Unit (.dcu): Viele Units der Installation und fremder Bibliotheken
// gibt es nur so.
//
// Quelle Project (Vorgabe, so sucht dcc):
//   1. mit "in 'Pfad'" nur diese Datei, relativ zur verwendenden Datei (F1026)
//   2. Units des Projekts (DCCReference); System und SysInit werden wie jede
//      Unit gesucht: Fehlt System, fehlt der Bibliothekspfad (F1027)
//   3. Ordner der verwendenden Datei, Projektordner, Suchpfade der .dproj,
//      DCU-Ausgabeordner, Bibliothekspfade der Installation; je Ordner Name.pas
//      oder Name.dcu, auch mit jedem Unit-Namespace davor (SysUtils →
//      System.SysUtils); ein Unit-Alias (WinTypes → Winapi.Windows,
//      TUnitAliases) wird ebenso gesucht
//   3a. Units, die ein anderes Projekt der Projektgruppe in einen dieser Ordner
//      übersetzt (DCC_DcuOutput): Die Gruppe baut es vorher, auch wenn die .dcu
//      für Plattform oder Konfiguration noch fehlt
//   4. bei Packages die Units der requires-Packages (.dpk bzw. .dcp), auch über
//      deren requires: dcc lädt mit dpcc.Server.dcp auch das davon verlangte
//      dpcc.Cache.dcp, dessen Units damit ebenso sichtbar sind
// requires (FindPackage): ein Projekt der Projektgruppe gleichen Namens gilt
// als vorhanden, die Gruppe baut es vor diesem
// Quelle dpcc: Units im Index und in den Quellpfaden (Browsing Path).
//
// Dateien aus {$I} und {$R} (FindFile, #1379): Ordner der einbindenden Datei,
// dann die Ordner aus 3. samt DCC_IncludePath und DCC_ResourcePath.
//
// Sicher fehlend (Missing) ist eine Unit nur, wenn die Bibliothekspfade der
// Installation bekannt sind, kein Suchpfad ein offenes Makro "$(…)" enthält und
// kein requires-Package unbekannt ist; sonst Unknown, die Regel schweigt.
// Dateizugriffe kommen von außen (Tests ohne Platte, im Server geteilte
// Ordnerlisten). Die Klasse ist threadsicher.

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Projects.Contract,
  dpcc.Common.Projects.UnitAliases,
  dpcc.Common.Rules.Contract;

type
  /// <summary>Liest eine Textdatei; False, wenn sie fehlt.</summary>
  TUnitLookupReadText = reference to function(const AFileName: string; out AText: string): Boolean;

  /// <summary>Anderes Projekt der Gruppe: Ordner, in den es übersetzt, und seine Units.</summary>
  TUnitLookupGroupOutput = record
    /// <summary>Name des Projekts ohne Endung (dpcc.Cache): requires dieses Namens baut die Gruppe selbst.</summary>
    ProjectName: string;
    /// <summary>DCU-Ausgabeordner, absolut, mit eingesetzter Plattform und Konfiguration.</summary>
    DcuFolder: string;
    Units: TArray<string>;
  end;

  /// <summary>Was TUnitLookup über Projekt, Installation und Dateisystem wissen muss.</summary>
  TUnitLookupSetup = record
    Project: TProjectInfo;
    /// <summary>Bibliothekspfade der Installation (Library Path) in Suchreihenfolge, absolut.</summary>
    LibraryPaths: TArray<string>;
    /// <summary>Installation bekannt: Ohne gilt keine Unit als sicher fehlend.</summary>
    LibraryKnown: Boolean;
    /// <summary>Quellpfade der Installation (Browsing Path) für die Quelle dpcc.</summary>
    BrowsingPaths: TArray<string>;
    /// <summary>Packages aus requires der Hauptdatei (.dpk); leer bei Programmen.</summary>
    RequiredPackages: TArray<string>;
    /// <summary>Dateien eines Ordners (vollständige Pfade, mindestens .pas und .dcu); leer, wenn es ihn nicht gibt.
    /// </summary>
    ListFiles: TFunc<string, TArray<string>>;
    /// <summary>Unterordner eines Ordners (vollständige Pfade); nil = keine Suche außerhalb der Suchpfade.</summary>
    ListFolders: TFunc<string, TArray<string>>;
    FileExists: TFunc<string, Boolean>;
    /// <summary>Text einer Datei (.dproj); nil = keine Korrektur am Suchpfad.</summary>
    ReadText: TUnitLookupReadText;
    /// <summary>Liefert Package APackage die Unit? nil = keine requires-Prüfung.</summary>
    PackageProvides: TRulePackageProvides;
    /// <summary>requires eines Packages (aus der .dpk); leer ohne Quelle. nil = nur die direkten Packages.</summary>
    PackageRequires: TFunc<string, TArray<string>>;
    /// <summary>Gibt es das Package (.dpk oder .dcp)? nil = unbekannt.</summary>
    PackageExists: TFunc<string, Boolean>;
    /// <summary>Steht die Unit im Index (Quelle dpcc)? nil = Index unbekannt.</summary>
    IndexKnows: TFunc<string, Boolean>;
    /// <summary>Namen der Units im Index für Vorschläge; nil = keine.</summary>
    IndexUnits: TFunc<TArray<string>>;
    /// <summary>Die anderen Projekte der Projektgruppe (3a).</summary>
    GroupOutputs: TArray<TUnitLookupGroupOutput>;
    /// <summary>Wie GroupOutputs, aber bei jeder Suche neu gefragt: Die IDE meldet die Projekte der Gruppe einzeln
    /// und nach diesem an. nil = nur GroupOutputs.</summary>
    GroupOutputsOf: TFunc<TArray<TUnitLookupGroupOutput>>;
  end;

  TUnitLookup = class(TInterfacedObject, IRuleUnitLookup)
  private const
  private
    FSetup: TUnitLookupSetup;
    // Unit-Aliase des Projekts samt Vorgaben von Delphi; nach dem Konstruktor nur gelesen.
    FAliases: TArray<TUnitAlias>;
    FProjectFolders: TArray<string>;
    FUncertain: Boolean;
    // Ordner für FindFile (#1379): FProjectFolders samt Include- und Ressourcenpfaden; nach dem Konstruktor nur
    // gelesen.
    FFileFolders: TArray<string>;
    FLock: TObject;
    // Ordner (klein) -> Unit-Namen (klein) -> Schreibweise. Unter FLock.
    FListings: TObjectDictionary<string, TDictionary<string, string>>;
    // Namen der Projekt-Units (klein); nach dem Konstruktor nur gelesen.
    FProjectUnits: TDictionary<string, Boolean>;
    // Unit-Name (klein) -> in einem der Projektordner gefunden. Unter FLock.
    FFolderAnswers: TDictionary<string, Boolean>;
    // Units (klein), die ein Projekt der Gruppe in einen der Projektordner übersetzt; nach dem Konstruktor nur gelesen.
    FGroupUnits: TDictionary<string, Boolean>;
    // Wie FGroupUnits für GroupOutputsOf: neu gebaut, wenn der Rückruf eine andere Liste liefert. Unter FLock.
    FLateOutputs: TArray<TUnitLookupGroupOutput>;
    FLateUnits: TDictionary<string, Boolean>;
    function InProjectFolders(const AUnitName: string; const ANames: TArray<string>): Boolean;
    function Listing(const AFolder: string): TDictionary<string, string>;
    function InFolder(const AFolder, AName: string): Boolean;
    function Candidates(const AUnitName: string): TArray<string>;
    function FindInProject(const AUnitName, AFromFile: string; out AUnsure: Boolean): Boolean;
    function FindInDpcc(const AUnitName: string): Boolean;
    function BuiltByGroup(const ANames: TArray<string>): Boolean;
    function InFolderAny(const AFolder: string; const ANames: TArray<string>): Boolean;
    /// <summary>Gibt es die Datei neben AFromFile oder in einem der Ordner für FindFile?</summary>
    function ExistsInFileFolders(const AFileName, AFromFile: string): Boolean;
  public
    constructor Create(const ASetup: TUnitLookupSetup);
    destructor Destroy; override;
    function Find(const AUnitName, AInPath, AFromFile: string; ASources: TRuleUnitSources): TRuleUnitAnswer;
    function FindFile(const AFileName, AFromFile: string): TRuleUnitAnswer;
    function ReadProject(out AFileName, AText: string): Boolean;
    /// <summary>DCU-Ausgabeordner (DCC_DcuOutput) mit eingesetzter Plattform und Konfiguration; '' ohne.</summary>
    class function DcuOutputOf(const AProject: TProjectInfo): string; static;
    /// <summary>Ordner, die der Compiler durchsucht (ohne den der verwendenden Datei).</summary>
    property ProjectFolders: TArray<string> read FProjectFolders;
  end;

implementation

uses
  System.StrUtils,
  dpcc.Common.Projects.Paths;

/// <summary>Ordner als Vergleichsschlüssel: "\" als Trenner, ohne Trenner am Ende, klein.</summary>
function FolderKey(const AFolder: string): string;
begin
  Result := LowerCase(StringReplace(AFolder, '/', '\', [rfReplaceAll]));
  while (Length(Result) > 1) and (Result[Length(Result)] = '\') do
  begin
    Delete(Result, Length(Result), 1);
  end;
end;

function SameFolder(const A, B: string): Boolean;
begin
  Result := FolderKey(A) = FolderKey(B);
end;

function HasMacro(const APath: string): Boolean;
begin
  Result := Pos('$(', APath) > 0;
end;

/// <summary>DCU-Ausgabeordner (DCC_DcuOutput) mit eingesetzter Plattform und Konfiguration; '' ohne.</summary>
function DcuOutput(const AProject: TProjectInfo): string;
var
  mPair: TPair<string, string>;
begin
  Result := '';
  for mPair in AProject.Properties do
  begin
    if SameText(mPair.Key, 'DCC_DcuOutput') then
    begin
      Result := mPair.Value;
    end;
  end;
  if Result = '' then
  begin
    Exit;
  end;
  Result := StringReplace(Result, '$(Platform)', AProject.Platform, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '$(Config)', AProject.Config, [rfReplaceAll, rfIgnoreCase]);
  if (AProject.FileName <> '') and not TProjectPaths.IsAbsolute(Result) then
  begin
    Result := TProjectPaths.Combine(TProjectPaths.DirectoryOf(AProject.FileName), Result);
  end;
end;

/// <summary>Ordner aus DCC_IncludePath und DCC_ResourcePath, absolut (#1379).</summary>
function FileSearchPaths(const AProject: TProjectInfo): TArray<string>;
var
  mPair: TPair<string, string>;
  mPath: string;
begin
  Result := nil;
  for mPair in AProject.Properties do
  begin
    if SameText(mPair.Key, 'DCC_IncludePath') or SameText(mPair.Key, 'DCC_ResourcePath') then
    begin
      for mPath in TProjectPaths.SplitList(mPair.Value) do
      begin
        if (AProject.FileName <> '') and not TProjectPaths.IsAbsolute(mPath) and not HasMacro(mPath) then
        begin
          Result := Result + [TProjectPaths.Combine(TProjectPaths.DirectoryOf(AProject.FileName), mPath)];
        end
        else
        begin
          Result := Result + [mPath];
        end;
      end;
    end;
  end;
end;

{ TUnitLookup }

/// <summary>Ordner, die der Compiler durchsucht: Projektordner, Suchpfade, DCU-Ausgabe und Bibliothekspfade.
/// </summary>
function CompilerFolders(const ASetup: TUnitLookupSetup): TArray<string>;
var
  mFolder: string;
begin
  Result := nil;
  if ASetup.Project.FileName <> '' then
  begin
    Result := Result + [TProjectPaths.DirectoryOf(ASetup.Project.FileName)];
  end;
  Result := Result + ASetup.Project.SearchPaths;
  mFolder := TUnitLookup.DcuOutputOf(ASetup.Project);
  if mFolder <> '' then
  begin
    Result := Result + [mFolder];
  end;
  Result := Result + ASetup.LibraryPaths;
end;

function AnyMacro(const AFolders: TArray<string>): Boolean;
var
  mFolder: string;
begin
  Result := False;
  for mFolder in AFolders do
  begin
    if HasMacro(mFolder) then
    begin
      Exit(True);
    end;
  end;
end;

function ContainsFolder(const AFolders: TArray<string>; const AFolder: string): Boolean;
var
  mFolder: string;
begin
  Result := False;
  for mFolder in AFolders do
  begin
    if SameFolder(mFolder, AFolder) then
    begin
      Exit(True);
    end;
  end;
end;

/// <summary>Trägt die Units (klein) der Projekte aus AOutputs in AUnits ein, die in einen der Ordner AFolders
/// übersetzen.</summary>
procedure AddGroupUnits(AUnits: TDictionary<string, Boolean>; const AOutputs: TArray<TUnitLookupGroupOutput>;
  const AFolders: TArray<string>);
var
  mOutput: TUnitLookupGroupOutput;
  mName: string;
begin
  for mOutput in AOutputs do
  begin
    if (mOutput.DcuFolder = '') or not ContainsFolder(AFolders, mOutput.DcuFolder) then
    begin
      Continue;
    end;
    for mName in mOutput.Units do
    begin
      AUnits.AddOrSetValue(LowerCase(mName), True);
    end;
  end;
end;

constructor TUnitLookup.Create(const ASetup: TUnitLookupSetup);
var
  mUnit: TProjectUnit;
  mFileFolders: TArray<string>;
begin
  inherited Create;
  FSetup := ASetup;
  FAliases := TUnitAliases.OfProject(ASetup.Project);
  FLock := TObject.Create;
  FListings := TObjectDictionary<string, TDictionary<string, string>>.Create([doOwnsValues]);
  // Einmal je Projekt statt je uses-Eintrag und Namespace über alle Units (#1342).
  FProjectUnits := TDictionary<string, Boolean>.Create;
  FFolderAnswers := TDictionary<string, Boolean>.Create;
  FGroupUnits := TDictionary<string, Boolean>.Create;
  FLateUnits := TDictionary<string, Boolean>.Create;
  for mUnit in ASetup.Project.Units do
  begin
    FProjectUnits.AddOrSetValue(LowerCase(mUnit.Name), True);
  end;
  FProjectFolders := CompilerFolders(ASetup);
  AddGroupUnits(FGroupUnits, ASetup.GroupOutputs, FProjectFolders);
  // dcc sucht Include- und Ressourcendateien zusätzlich in -I und -R (#1379).
  mFileFolders := FileSearchPaths(ASetup.Project);
  FFileFolders := FProjectFolders + mFileFolders;
  // Ein Ordner mit offenem Makro kann jede Unit enthalten.
  FUncertain := AnyMacro(FProjectFolders) or AnyMacro(mFileFolders);
end;

destructor TUnitLookup.Destroy;
begin
  FLateUnits.Free;
  FGroupUnits.Free;
  FFolderAnswers.Free;
  FProjectUnits.Free;
  FListings.Free;
  FLock.Free;
  inherited;
end;

function TUnitLookup.Listing(const AFolder: string): TDictionary<string, string>;
var
  mKey, mFileName, mExtension: string;
begin
  mKey := FolderKey(AFolder);
  TMonitor.Enter(FLock);
  try
    if FListings.TryGetValue(mKey, Result) then
    begin
      Exit;
    end;
    Result := TDictionary<string, string>.Create;
    FListings.Add(mKey, Result);
    if Assigned(FSetup.ListFiles) and not HasMacro(AFolder) then
    begin
      for mFileName in FSetup.ListFiles(AFolder) do
      begin
        mExtension := LowerCase(TProjectPaths.Extension(mFileName));
        if (mExtension = '.pas') or (mExtension = '.dcu') then
        begin
          Result.AddOrSetValue(LowerCase(TProjectPaths.BaseName(mFileName)), TProjectPaths.BaseName(mFileName));
        end;
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TUnitLookup.InFolder(const AFolder, AName: string): Boolean;
var
  mNames: TDictionary<string, string>;
begin
  mNames := Listing(AFolder);
  TMonitor.Enter(FLock);
  try
    Result := mNames.ContainsKey(LowerCase(AName));
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TUnitLookup.Candidates(const AUnitName: string): TArray<string>;
var
  mNamespace, mTarget: string;
begin
  Result := [AUnitName];
  for mNamespace in FSetup.Project.Namespaces do
  begin
    Result := Result + [mNamespace + '.' + AUnitName];
  end;
  // dcc ersetzt einen Alias durch seine Unit und sucht diese wie jede andere (WinTypes → Winapi.Windows).
  if TUnitAliases.Target(FAliases, AUnitName, mTarget) then
  begin
    Result := Result + [mTarget];
    for mNamespace in FSetup.Project.Namespaces do
    begin
      Result := Result + [mNamespace + '.' + mTarget];
    end;
  end;
end;

function TUnitLookup.InProjectFolders(const AUnitName: string; const ANames: TArray<string>): Boolean;
var
  mKey, mFolder, mName: string;
begin
  // Die Ordnerlisten ändern sich nach dem ersten Lesen nicht: die Antwort je Unit merken statt sie für jeden
  // uses-Eintrag über alle Ordner und Namespaces neu zu suchen (#1342).
  mKey := LowerCase(AUnitName);
  TMonitor.Enter(FLock);
  try
    if FFolderAnswers.TryGetValue(mKey, Result) then
    begin
      Exit;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  Result := False;
  for mFolder in FProjectFolders do
  begin
    for mName in ANames do
    begin
      if InFolder(mFolder, mName) then
      begin
        Result := True;
        Break;
      end;
    end;
    if Result then
    begin
      Break;
    end;
  end;
  TMonitor.Enter(FLock);
  try
    FFolderAnswers.AddOrSetValue(mKey, Result);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function ContainsAnyName(AKeys: TDictionary<string, Boolean>; const ANames: TArray<string>): Boolean;
var
  mName: string;
begin
  Result := False;
  for mName in ANames do
  begin
    if AKeys.ContainsKey(LowerCase(mName)) then
    begin
      Exit(True);
    end;
  end;
end;

/// <summary>Hängt AName an AList, wenn er noch nicht in ASeen steht.</summary>
procedure AddUnseen(AList: TList<string>; ASeen: TDictionary<string, Boolean>; const AName: string);
begin
  if not ASeen.ContainsKey(LowerCase(AName)) then
  begin
    ASeen.Add(LowerCase(AName), True);
    AList.Add(AName);
  end;
end;

/// <summary>Liefert ein requires-Package die Unit (einer der Namen ANames), auch über die Packages, die es selbst
/// verlangt? Eine unbekannte Antwort setzt AUnsure.</summary>
function ProvidedByPackages(const ASetup: TUnitLookupSetup; const ANames: TArray<string>;
  var AUnsure: Boolean): Boolean;
var
  mPackages: TList<string>;
  mSeen: TDictionary<string, Boolean>;
  mPackage, mName: string;
  mPosition: Integer;
begin
  Result := False;
  mPackages := TList<string>.Create;
  mSeen := TDictionary<string, Boolean>.Create;
  try
    for mPackage in ASetup.RequiredPackages do
    begin
      AddUnseen(mPackages, mSeen, mPackage);
    end;
    mPosition := 0;
    while not Result and (mPosition < mPackages.Count) do
    begin
      mPackage := mPackages[mPosition];
      Inc(mPosition);
      for mName in ANames do
      begin
        case ASetup.PackageProvides(mPackage, mName) of
          TRulePackageAnswer.Yes:
            Result := True;
          TRulePackageAnswer.Unknown:
            AUnsure := True;
        end;
      end;
      if not Result and Assigned(ASetup.PackageRequires) then
      begin
        for mName in ASetup.PackageRequires(mPackage) do
        begin
          AddUnseen(mPackages, mSeen, mName);
        end;
      end;
    end;
  finally
    mSeen.Free;
    mPackages.Free;
  end;
end;

function TUnitLookup.InFolderAny(const AFolder: string; const ANames: TArray<string>): Boolean;
var
  mName: string;
begin
  Result := False;
  for mName in ANames do
  begin
    if InFolder(AFolder, mName) then
    begin
      Exit(True);
    end;
  end;
end;

function TUnitLookup.FindInProject(const AUnitName, AFromFile: string; out AUnsure: Boolean): Boolean;
var
  mNames: TArray<string>;
begin
  AUnsure := False;
  mNames := Candidates(AUnitName);
  // Packages: Units der requires-Packages, auch ohne .dcu im Pfad, und die der Packages, die diese verlangen.
  Result := ContainsAnyName(FProjectUnits, mNames) or
    ((AFromFile <> '') and InFolderAny(TProjectPaths.DirectoryOf(AFromFile), mNames)) or
    InProjectFolders(AUnitName, mNames) or BuiltByGroup(mNames) or
    (Assigned(FSetup.PackageProvides) and ProvidedByPackages(FSetup, mNames, AUnsure));
  if not Result and (Length(FSetup.RequiredPackages) > 0) and not Assigned(FSetup.PackageProvides) then
  begin
    AUnsure := True;
  end;
end;

function TUnitLookup.BuiltByGroup(const ANames: TArray<string>): Boolean;
var
  mOutputs: TArray<TUnitLookupGroupOutput>;
begin
  if ContainsAnyName(FGroupUnits, ANames) or not Assigned(FSetup.GroupOutputsOf) then
  begin
    Exit(ContainsAnyName(FGroupUnits, ANames));
  end;
  mOutputs := FSetup.GroupOutputsOf();
  TMonitor.Enter(FLock);
  try
    // Dieselbe Liste (der Rückruf merkt sie sich): das Wörterbuch gilt weiter.
    if Pointer(mOutputs) <> Pointer(FLateOutputs) then
    begin
      FLateOutputs := mOutputs;
      FLateUnits.Clear;
      AddGroupUnits(FLateUnits, mOutputs, FProjectFolders);
    end;
    Result := ContainsAnyName(FLateUnits, ANames);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TUnitLookup.FindInDpcc(const AUnitName: string): Boolean;
var
  mName, mFolder: string;
begin
  Result := True;
  for mName in Candidates(AUnitName) do
  begin
    if Assigned(FSetup.IndexKnows) and FSetup.IndexKnows(mName) then
    begin
      Exit;
    end;
    for mFolder in FSetup.BrowsingPaths do
    begin
      if InFolder(mFolder, mName) then
      begin
        Exit;
      end;
    end;
  end;
  Result := False;
end;

/// <summary>Gibt es die Datei APath? Unbekannt ohne FileExists oder bei relativem Pfad.</summary>
function FileAnswer(const ASetup: TUnitLookupSetup; const APath: string): TRuleUnitAnswer;
begin
  if not Assigned(ASetup.FileExists) or not TProjectPaths.IsAbsolute(APath) then
  begin
    Result := TRuleUnitAnswer.Unknown;
  end
  else if ASetup.FileExists(TProjectPaths.Normalize(APath)) then
  begin
    Result := TRuleUnitAnswer.Found;
  end
  else
  begin
    Result := TRuleUnitAnswer.Missing;
  end;
end;

/// <summary>APath relativ zum Ordner von AFromFile, wenn er nicht absolut ist.</summary>
function BesideFile(const APath, AFromFile: string): string;
begin
  Result := APath;
  if not TProjectPaths.IsAbsolute(Result) and (AFromFile <> '') then
  begin
    Result := TProjectPaths.Combine(TProjectPaths.DirectoryOf(AFromFile), Result);
  end;
end;

function TUnitLookup.Find(const AUnitName, AInPath, AFromFile: string; ASources: TRuleUnitSources): TRuleUnitAnswer;
var
  mUnsure: Boolean;
begin
  if AInPath <> '' then
  begin
    // "in 'Pfad'": nur diese Datei, relativ zur verwendenden Datei. Offene Makros kennt dcc hier nicht.
    Exit(FileAnswer(FSetup, BesideFile(AInPath, AFromFile)));
  end;
  mUnsure := False;
  if ((TRuleUnitSource.Project in ASources) and FindInProject(AUnitName, AFromFile, mUnsure)) or
    ((TRuleUnitSource.Dpcc in ASources) and FindInDpcc(AUnitName)) then
  begin
    Result := TRuleUnitAnswer.Found;
  end
  else if mUnsure or FUncertain or not FSetup.LibraryKnown or not Assigned(FSetup.ListFiles) then
  begin
    Result := TRuleUnitAnswer.Unknown;
  end
  else if (ASources = [TRuleUnitSource.Dpcc]) and not Assigned(FSetup.IndexKnows) then
  begin
    // Nur dpcc ohne Index: Die Units der Installation stehen dann nirgends.
    Result := TRuleUnitAnswer.Unknown;
  end
  else
  begin
    Result := TRuleUnitAnswer.Missing;
  end;
end;

function TUnitLookup.ExistsInFileFolders(const AFileName, AFromFile: string): Boolean;
var
  mFolder: string;
begin
  Result := (AFromFile <> '') and FSetup.FileExists(TProjectPaths.Normalize(
    TProjectPaths.Combine(TProjectPaths.DirectoryOf(AFromFile), AFileName)));
  for mFolder in FFileFolders do
  begin
    if Result then
    begin
      Break;
    end;
    Result := not HasMacro(mFolder) and
      FSetup.FileExists(TProjectPaths.Normalize(TProjectPaths.Combine(mFolder, AFileName)));
  end;
end;

function TUnitLookup.FindFile(const AFileName, AFromFile: string): TRuleUnitAnswer;
begin
  if not Assigned(FSetup.FileExists) or (AFileName = '') then
  begin
    Result := TRuleUnitAnswer.Unknown;
  end
  else if TProjectPaths.IsAbsolute(AFileName) then
  begin
    Result := FileAnswer(FSetup, AFileName);
  end
  else if ExistsInFileFolders(AFileName, AFromFile) then
  begin
    Result := TRuleUnitAnswer.Found;
  end
  else if FUncertain or not FSetup.LibraryKnown then
  begin
    Result := TRuleUnitAnswer.Unknown;
  end
  else
  begin
    Result := TRuleUnitAnswer.Missing;
  end;
end;

class function TUnitLookup.DcuOutputOf(const AProject: TProjectInfo): string;
begin
  Result := DcuOutput(AProject);
end;

function TUnitLookup.ReadProject(out AFileName, AText: string): Boolean;
begin
  AFileName := FSetup.Project.FileName;
  AText := '';
  Result := (AFileName <> '') and Assigned(FSetup.ReadText) and FSetup.ReadText(AFileName, AText);
end;

end.
