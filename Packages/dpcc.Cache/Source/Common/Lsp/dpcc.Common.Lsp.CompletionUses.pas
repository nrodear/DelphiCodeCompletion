unit dpcc.Common.Lsp.CompletionUses;

// Vervollständigung im uses-Abschnitt (#469, ARG-070), mit completion.usesDetails:
// - Quelle ist der Unit-Index (#180). Reihenfolge nach Gruppen: Projekt-Units, RTL/VCL (Bibliotheks-Units mit
//   Embarcadero-Namespace oder aus dem Installationsordner von RAD Studio), Drittanbieter (übrige
//   Bibliotheks-Units); innerhalb der Gruppe nach Treffer, dann alphabetisch.
// - Das Getippte passt auch ab einem späteren Namensteil: "Gener" findet System.Generics.Collections,
//   "Classes" findet System.Classes. Teile, die einer der Unit-Namespaces des Projekts sind, gehen vor
//   anderen Namensteilen. Übernommen wird immer der volle Name (textEdit vom Anfang des getippten Namens). Den Rest
//   rechts vom Cursor ("Sys|Utils") ersetzt er nur, wenn der Unitname mit ihm endet (TCompletionRest.FitRange,
//   Regel wie Zed replace_suffix); sonst endet das textEdit am Cursor, und der Rest bleibt stehen.
// - Units der Liste am Cursor fehlen, im implementation-Teil auch die des interface-Teils (S5: eine Unit in beiden
//   übersetzt nicht). Im interface-Teil tragen die des implementation-Teils den Hinweis „bereits im
//   implementation-Teil“ (man verschiebt sie gerade nach oben). Welche fehlen, steht für die Fußzeile an jedem
//   Eintrag. System und SysInit fehlen immer: Sie gelten ohne uses und dürfen dort nicht stehen (S5).
// - Im interface-Teil einer Unit: Bindet eine Projekt-Unit die eigene Unit über ihre interface-uses ein
//   (direkt oder über weitere Units, soweit im Index), trägt sie den Zirkelbezug mit der Kette.
// - Detailpanel: Pfad (unter RAD Studio als $(BDS)\…) und die ersten exportierten Typen.
// - Units nur als .dcu (S3, Request.CompiledUnitsFor): aus den Such- und Bibliothekspfaden des Projekts, soweit der
//   Index die Unit nicht schon kennt (dann gilt ihr Eintrag mit Gruppe); Gruppe nach Ordner und Namespace wie oben,
//   Pfad der .dcu als Detail, ohne Typen und ohne Zirkelbezug (ohne Quelltext nicht prüfbar). Solange das
//   Verzeichnis noch sammelt, kommt die Liste wie bisher nur aus dem Index.

interface

{$SCOPEDENUMS ON}

uses
  System.SysUtils,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Pascal.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.CompletionRequest,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Lsp.CompiledUnits;

type
  TUsesGroup = (Project, Rtl, Library_);

  /// <summary>Abschnitt der uses-Liste am Cursor; Other in Programmen, Packages und Bibliotheken.</summary>
  TUsesSection = (Other, Interface_, Implementation_);

  TUsesSite = record
    Section: TUsesSection;
    /// <summary>Units der Liste am Cursor (auch weiterer Listen desselben Abschnitts) ohne den angefangenen
    /// Namen.</summary>
    Here: TArray<string>;
    /// <summary>Units des anderen Abschnitts einer Unit.</summary>
    Other: TArray<string>;
  end;

  TUsesMatch = record
    /// <summary>Trefferwert nach MatchScore, abzüglich der Strafpunkte für einen späteren Namensteil.</summary>
    Score: Integer;
    /// <summary>Teil des Namens, gegen den der Editor das Wort hinter dem letzten Punkt filtert.</summary>
    Filter: string;
  end;

  TCompletionUses = class
  public const
    cGroupNames: array[TUsesGroup] of string = ('project', 'rtl', 'library');
    cSectionNames: array[TUsesSection] of string = ('', 'interface', 'implementation');
    /// <summary>Namespaces der Units, die RAD Studio mitbringt.</summary>
    cRtlNamespaces: array[0..16] of string = ('System', 'Vcl', 'Winapi', 'Data', 'Xml', 'Soap', 'Web',
      'Datasnap', 'FMX', 'REST', 'FireDAC', 'IBX', 'Bde', 'Posix', 'Macapi', 'Androidapi', 'iOSapi');
    /// <summary>Abzug je Gruppe: Projekt vor RTL/VCL vor Drittanbietern, unabhängig vom Treffer.</summary>
    cGroupPenalty = 10000;
    /// <summary>Abzug für einen Treffer ab einem Namensteil, der ein Namespace des Projekts ist, bzw. ab einem
    /// anderen Namensteil.</summary>
    cNamespacePenalty = 5;
    cPartPenalty = 20;
    cMaxTypes = 6;
  public
    class function GroupOf(const AUnit: TUnitIndex): TUsesGroup; static;
    /// <summary>System oder SysInit: gelten ohne uses und dürfen dort nicht stehen, also nie angeboten (S5).
    /// </summary>
    class function AlwaysUsed(const AUnitName: string): Boolean; static;
    /// <summary>Gruppe einer Bibliotheks-Unit nach Datei und Namespace (auch für .dcu).</summary>
    class function LibraryGroupOf(const AUnitName, AFileName: string): TUsesGroup; static;
    /// <summary>Units nur als .dcu aus ARequest.CompiledUnitsFor, die ANames (Großschreibung) nicht enthält; nil
    /// ohne Rückruf oder solange das Verzeichnis sammelt.</summary>
    class function CompiledOnly(ARequest: TCompletionRequest; ANames: TDictionary<string, Boolean>):
      TArray<TCompiledUnit>; static;
    /// <summary>uses-Listen um APosition: Abschnitt, eingebundene Units hier und im anderen Abschnitt. Liest auch
    /// unvollständige Listen (ohne Semikolon) bis zum nächsten Schlüsselwort.</summary>
    class function SiteAt(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): TUsesSite; static;
    /// <summary>Passt APrefix zu AUnitName, ab dem Anfang oder einem späteren Namensteil? ANamespaces sind die
    /// Unit-Namespaces des Projekts.</summary>
    class function Match(const AUnitName, APrefix: string; const ANamespaces: TArray<string>;
      AMatching: TCompletionMatching; out AMatch: TUsesMatch): Boolean; static;
    /// <summary>Pfad für das Detailpanel: unter "…\Embarcadero\Studio\&lt;Version&gt;\" als "$(BDS)\…".</summary>
    class function ShortPath(const AFileName: string): string; static;
    /// <summary>Typen des interface-Teils in Deklarationsreihenfolge, generische mit Typparametern
    /// (TList&lt;T&gt;); höchstens AMax, ACount ist die Gesamtzahl.</summary>
    class function ExportedTypes(const AUnit: TUnitIndex; AMax: Integer; out ACount: Integer): TArray<string>;
      static;
    /// <summary>Projekt-Units, die AOwnUnit über interface-uses einbinden, je mit der Kette bis AOwnUnit
    /// ("uA → uB → Haupt"); Schlüssel in Großschreibung.</summary>
    class function Cycles(const AUnits: TArray<TUnitIndex>; const AOwnUnit: string;
      const ANamespaces: TArray<string>): TDictionary<string, string>; static;
    /// <summary>Eingebundene Units für die Fußzeile: die zum Getippten passenden, sonst alle der Liste.</summary>
    class function Hidden(const ASite: TUsesSite; const APrefix: string; const ANamespaces: TArray<string>;
      AMatching: TCompletionMatching): TArray<string>; static;
    /// <summary>Einträge für den uses-Abschnitt an ACollector.</summary>
    class procedure Collect(ARequest: TCompletionRequest; const AContext: TCompletionContext;
      ACollector: TCompletionCollector); static;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.Generics.Defaults,
  dpcc.Common.Editing.UsesClause,
  dpcc.Common.Configuration.CompletionExclusion,
  dpcc.Common.Lsp.FuzzyMatch,
  dpcc.Common.Lsp.CompletionRest,
  dpcc.Common.Pascal.TokenCursor;

/// <summary>A liegt vor B.</summary>
function Before(const A, B: TTextPosition): Boolean;
begin
  Result := (A.Line < B.Line) or (A.Line = B.Line) and (A.Character < B.Character);
end;

function JoinParts(const AParts: TArray<string>; AFrom: Integer): string;
var
  mIndex: Integer;
begin
  Result := '';
  for mIndex := AFrom to High(AParts) do
  begin
    if Result = '' then
    begin
      Result := AParts[mIndex];
    end
    else
    begin
      Result := Result + '.' + AParts[mIndex];
    end;
  end;
end;

{ TCompletionUses }

class function TCompletionUses.GroupOf(const AUnit: TUnitIndex): TUsesGroup;
begin
  if not AUnit.Library_ then
  begin
    Exit(TUsesGroup.Project);
  end;
  Result := LibraryGroupOf(AUnit.UnitName, AUnit.FileName);
end;

class function TCompletionUses.AlwaysUsed(const AUnitName: string): Boolean;
begin
  Result := SameText(AUnitName, 'System') or SameText(AUnitName, 'SysInit');
end;

class function TCompletionUses.LibraryGroupOf(const AUnitName, AFileName: string): TUsesGroup;
var
  mNamespace, mPath, mKnown: string;
begin
  mPath := LowerCase(AFileName.Replace('/', '\'));
  if Pos('\embarcadero\studio\', mPath) > 0 then
  begin
    Exit(TUsesGroup.Rtl);
  end;
  mNamespace := '';
  if Pos('.', AUnitName) > 0 then
  begin
    mNamespace := Copy(AUnitName, 1, Pos('.', AUnitName) - 1);
  end;
  for mKnown in cRtlNamespaces do
  begin
    if SameText(mNamespace, mKnown) then
    begin
      Exit(TUsesGroup.Rtl);
    end;
  end;
  Result := TUsesGroup.Library_;
end;

type
  /// <summary>Liest eine uses-Liste Token für Token.</summary>
  TClauseReader = record
    Names: TArray<string>;
    Name: string;
    // Der Name, an dem getippt wird, zählt nicht als eingebunden.
    Current: Boolean;
    AfterIn: Boolean;
    procedure Flush;
    /// <summary>Nimmt AToken auf; False am Ende der Liste (Semikolon bzw. fremdes Schlüsselwort).</summary>
    function Take(const AToken: TPascalToken; const APosition: TTextPosition): Boolean;
  end;

  /// <summary>Gelesene uses-Listen je Abschnitt.</summary>
  TSectionLists = record
    Interface_, Implementation_, Others: TArray<string>;
    procedure Add(ASection: TUsesSection; const ANames: TArray<string>);
    function Site(ASection: TUsesSection): TUsesSite;
  end;

procedure TClauseReader.Flush;
begin
  if (Name <> '') and not Current then
  begin
    Names := Names + [Name];
  end;
  Name := '';
  Current := False;
  AfterIn := False;
end;

function TClauseReader.Take(const AToken: TPascalToken; const APosition: TTextPosition): Boolean;
begin
  Result := True;
  if AToken.IsSymbol(',') then
  begin
    Flush;
  end
  else if AToken.IsSymbol(';') or (AToken.Kind = TPascalTokenKind.Keyword) and not AToken.IsKeyword('in') then
  begin
    Result := False;
  end
  else if AToken.IsKeyword('in') then
  begin
    AfterIn := True;
  end
  else if not AfterIn and ((AToken.Kind = TPascalTokenKind.Identifier) or AToken.IsSymbol('.')) then
  begin
    Name := Name + AToken.Text;
    Current := Current or (Before(AToken.StartPos, APosition) and not Before(AToken.EndPos, APosition));
  end;
end;

procedure TSectionLists.Add(ASection: TUsesSection; const ANames: TArray<string>);
begin
  case ASection of
    TUsesSection.Interface_:
      Interface_ := Interface_ + ANames;
    TUsesSection.Implementation_:
      Implementation_ := Implementation_ + ANames;
  else
    Others := Others + ANames;
  end;
end;

function TSectionLists.Site(ASection: TUsesSection): TUsesSite;
begin
  Result := Default(TUsesSite);
  Result.Section := ASection;
  case ASection of
    TUsesSection.Interface_:
      begin
        Result.Here := Interface_;
        Result.Other := Implementation_;
      end;
    TUsesSection.Implementation_:
      begin
        Result.Here := Implementation_;
        Result.Other := Interface_;
      end;
  else
    Result.Here := Others;
  end;
end;

/// <summary>Namen der uses-Liste ab AIndex (hinter "uses"); AIndex steht danach auf ihrem Ende (Semikolon bzw.
/// erstes fremdes Token).</summary>
function ReadClause(const ATokens: TArray<TPascalToken>; var AIndex: Integer;
  const APosition: TTextPosition): TArray<string>;
var
  mReader: TClauseReader;
begin
  mReader := Default(TClauseReader);
  while AIndex <= High(ATokens) do
  begin
    if not IsTrivia(ATokens[AIndex]) and not mReader.Take(ATokens[AIndex], APosition) then
    begin
      Break;
    end;
    Inc(AIndex);
  end;
  mReader.Flush;
  Result := mReader.Names;
end;

/// <summary>Beginnt der Text mit "unit"?</summary>
function IsUnitText(const ATokens: TArray<TPascalToken>): Boolean;
var
  mFirst: Integer;
begin
  mFirst := 0;
  while (mFirst <= High(ATokens)) and IsTrivia(ATokens[mFirst]) do
  begin
    Inc(mFirst);
  end;
  Result := (mFirst <= High(ATokens)) and ATokens[mFirst].IsKeyword('unit');
end;

function ClauseSectionOf(AIsUnit, AInImplementation: Boolean): TUsesSection;
begin
  Result := TUsesSection.Other;
  if AIsUnit and AInImplementation then
  begin
    Result := TUsesSection.Implementation_;
  end
  else if AIsUnit then
  begin
    Result := TUsesSection.Interface_;
  end;
end;

class function TCompletionUses.SiteAt(const ATokens: TArray<TPascalToken>; const APosition: TTextPosition): TUsesSite;
var
  mIndex: Integer;
  mIsUnit, mInImplementation, mAtCursor: Boolean;
  mLists: TSectionLists;
  mSection, mClause: TUsesSection;
  mNames: TArray<string>;
begin
  mLists := Default(TSectionLists);
  mSection := TUsesSection.Other;
  mIsUnit := IsUnitText(ATokens);
  mInImplementation := False;
  mIndex := 0;
  while mIndex <= High(ATokens) do
  begin
    if ATokens[mIndex].IsKeyword('implementation') then
    begin
      mInImplementation := True;
    end
    else if ATokens[mIndex].IsKeyword('uses') or ATokens[mIndex].IsKeyword('contains') then
    begin
      mClause := ClauseSectionOf(mIsUnit, mInImplementation);
      mAtCursor := not Before(APosition, ATokens[mIndex].EndPos);
      Inc(mIndex);
      mNames := ReadClause(ATokens, mIndex, APosition);
      // Cursor in dieser Liste: hinter "uses" und vor dem Ende (Semikolon bzw. erstes fremdes Token).
      if mAtCursor and ((mIndex > High(ATokens)) or not Before(ATokens[mIndex].StartPos, APosition)) then
      begin
        mSection := mClause;
      end;
      mLists.Add(mClause, mNames);
      Continue;
    end;
    Inc(mIndex);
  end;
  Result := mLists.Site(mSection);
end;

/// <summary>Abzug für einen Treffer ab Namensteil APart: keiner am Anfang, wenig hinter einem Namespace des
/// Projekts, sonst mehr.</summary>
function PartPenaltyOf(const AParts: TArray<string>; APart: Integer; const ANamespaces: TArray<string>): Integer;
var
  mLead, mNamespace: string;
begin
  Result := 0;
  if APart = 0 then
  begin
    Exit;
  end;
  Result := TCompletionUses.cPartPenalty;
  mLead := JoinParts(Copy(AParts, 0, APart), 0);
  for mNamespace in ANamespaces do
  begin
    if SameText(mNamespace, mLead) then
    begin
      Result := TCompletionUses.cNamespacePenalty;
    end;
  end;
end;

class function TCompletionUses.Match(const AUnitName, APrefix: string; const ANamespaces: TArray<string>;
  AMatching: TCompletionMatching; out AMatch: TUsesMatch): Boolean;
var
  mParts: TArray<string>;
  mPart, mDots, mScore: Integer;
begin
  AMatch := Default(TUsesMatch);
  AMatch.Score := TFuzzyMatch.cNoMatch;
  mParts := AUnitName.Split(['.']);
  mDots := Length(APrefix) - Length(APrefix.Replace('.', ''));
  Result := False;
  for mPart := 0 to High(mParts) do
  begin
    // Ohne Eingabe nur der volle Name; sonst jede Stelle, an der ein Namensteil beginnt.
    if (APrefix = '') and (mPart > 0) then
    begin
      Break;
    end;
    mScore := MatchScore(JoinParts(mParts, mPart), APrefix, AMatching);
    if mScore = TFuzzyMatch.cNoMatch then
    begin
      Continue;
    end;
    Dec(mScore, PartPenaltyOf(mParts, mPart, ANamespaces));
    if not Result or (mScore > AMatch.Score) then
    begin
      Result := True;
      AMatch.Score := mScore;
      AMatch.Filter := JoinParts(mParts, Min(mPart + mDots, High(mParts)));
    end;
  end;
end;

class function TCompletionUses.ShortPath(const AFileName: string): string;
const
  cMarker = '\embarcadero\studio\';
var
  mPath: string;
  mStart, mStop: Integer;
begin
  Result := AFileName;
  mPath := AFileName.Replace('/', '\');
  mStart := Pos(cMarker, LowerCase(mPath));
  if mStart = 0 then
  begin
    Exit;
  end;
  // Hinter "Studio\" steht die Version ("37.0"), dann der Rest unter $(BDS).
  mStop := PosEx('\', mPath, mStart + Length(cMarker));
  if mStop = 0 then
  begin
    Exit;
  end;
  Result := '$(BDS)' + Copy(mPath, mStop, MaxInt);
end;

class function TCompletionUses.ExportedTypes(const AUnit: TUnitIndex; AMax: Integer;
  out ACount: Integer): TArray<string>;
var
  mSymbol: TIndexSymbol;
  mName: string;
begin
  Result := nil;
  ACount := 0;
  for mSymbol in AUnit.Symbols do
  begin
    if not mSymbol.InInterface or (mSymbol.Container <> '') or not (mSymbol.Kind in cIndexTypeKinds) then
    begin
      Continue;
    end;
    Inc(ACount);
    if Length(Result) >= AMax then
    begin
      Continue;
    end;
    mName := mSymbol.Name;
    if mSymbol.TypeParams <> '' then
    begin
      mName := mName + '<' + mSymbol.TypeParams.Replace(' ', '') + '>';
    end;
    Result := Result + [mName];
  end;
end;

/// <summary>Projekt-Units und AOwnUnit, je Großschreibung der Name. Bibliotheken binden keine Projekt-Units ein.
/// </summary>
function ProjectNames(const AUnits: TArray<TUnitIndex>; const AOwnUnit: string): TDictionary<string, string>;
var
  mUnitInfo: TUnitIndex;
begin
  Result := TDictionary<string, string>.Create;
  for mUnitInfo in AUnits do
  begin
    if not mUnitInfo.Library_ then
    begin
      Result.AddOrSetValue(UpperCase(mUnitInfo.UnitName), mUnitInfo.UnitName);
    end;
  end;
  Result.AddOrSetValue(UpperCase(AOwnUnit), AOwnUnit);
end;

/// <summary>Projekt-Unit zum Namen AName in uses, auch über die Namespaces; '' ohne.</summary>
function ResolveUnit(ANames: TDictionary<string, string>; const ANamespaces: TArray<string>;
  const AName: string): string;
var
  mNamespace: string;
begin
  if ANames.TryGetValue(UpperCase(AName), Result) then
  begin
    Exit;
  end;
  for mNamespace in ANamespaces do
  begin
    if ANames.TryGetValue(UpperCase(mNamespace + '.' + AName), Result) then
    begin
      Exit;
    end;
  end;
  Result := '';
end;

/// <summary>AUser als Nutzer von ATarget in AUsers eintragen.</summary>
procedure AddUser(AUsers: TObjectDictionary<string, TList<string>>; const ATarget, AUser: string);
var
  mList: TList<string>;
begin
  if not AUsers.TryGetValue(UpperCase(ATarget), mList) then
  begin
    mList := TList<string>.Create;
    AUsers.Add(UpperCase(ATarget), mList);
  end;
  mList.Add(AUser);
end;

/// <summary>Rückwärts: Je Projekt-Unit (Großschreibung) die Projekt-Units, die sie im interface-Teil einbinden.
/// </summary>
function InterfaceUsers(const AUnits: TArray<TUnitIndex>; const AOwnUnit: string;
  ANames: TDictionary<string, string>; const ANamespaces: TArray<string>): TObjectDictionary<string, TList<string>>;
var
  mUnitInfo: TUnitIndex;
  mUsed, mTarget: string;
begin
  Result := TObjectDictionary<string, TList<string>>.Create([doOwnsValues]);
  for mUnitInfo in AUnits do
  begin
    if mUnitInfo.Library_ or SameText(mUnitInfo.UnitName, AOwnUnit) then
    begin
      Continue;
    end;
    for mUsed in mUnitInfo.InterfaceUses do
    begin
      mTarget := ResolveUnit(ANames, ANamespaces, mUsed);
      if mTarget <> '' then
      begin
        AddUser(Result, mTarget, mUnitInfo.UnitName);
      end;
    end;
  end;
end;

/// <summary>Breitensuche ab AOwnUnit über AUsers: je erreichter Unit (Großschreibung) die nächste Unit der Kette
/// zurück zu AOwnUnit ('' für AOwnUnit selbst).</summary>
function ReachFrom(AUsers: TObjectDictionary<string, TList<string>>;
  const AOwnUnit: string): TDictionary<string, string>;
var
  mQueue: TQueue<string>;
  mCurrent, mUser: string;
  mList: TList<string>;
begin
  Result := TDictionary<string, string>.Create;
  mQueue := TQueue<string>.Create;
  try
    mQueue.Enqueue(AOwnUnit);
    Result.Add(UpperCase(AOwnUnit), '');
    while mQueue.Count > 0 do
    begin
      mCurrent := mQueue.Dequeue;
      if not AUsers.TryGetValue(UpperCase(mCurrent), mList) then
      begin
        Continue;
      end;
      for mUser in mList do
      begin
        if not Result.ContainsKey(UpperCase(mUser)) then
        begin
          Result.Add(UpperCase(mUser), mCurrent);
          mQueue.Enqueue(mUser);
        end;
      end;
    end;
  finally
    mQueue.Free;
  end;
end;

/// <summary>Kette "uA → uB → Haupt" ab AUser (Großschreibung).</summary>
function ChainOf(ANames, ANext: TDictionary<string, string>; const AUser: string): string;
var
  mStep, mNextStep: string;
begin
  if not ANames.TryGetValue(AUser, Result) then
  begin
    Result := AUser;
  end;
  if not ANext.TryGetValue(AUser, mStep) then
  begin
    mStep := '';
  end;
  while mStep <> '' do
  begin
    Result := Result + ' → ' + mStep;
    if not ANext.TryGetValue(UpperCase(mStep), mNextStep) then
    begin
      mNextStep := '';
    end;
    mStep := mNextStep;
  end;
end;

class function TCompletionUses.Cycles(const AUnits: TArray<TUnitIndex>; const AOwnUnit: string;
  const ANamespaces: TArray<string>): TDictionary<string, string>;
var
  mNames, mNext: TDictionary<string, string>;
  mUsers: TObjectDictionary<string, TList<string>>;
  mUser: string;
begin
  Result := TDictionary<string, string>.Create;
  if AOwnUnit = '' then
  begin
    Exit;
  end;
  mNames := ProjectNames(AUnits, AOwnUnit);
  mUsers := nil;
  mNext := nil;
  try
    mUsers := InterfaceUsers(AUnits, AOwnUnit, mNames, ANamespaces);
    mNext := ReachFrom(mUsers, AOwnUnit);
    for mUser in mNext.Keys do
    begin
      if not SameText(mUser, AOwnUnit) then
      begin
        Result.Add(mUser, ChainOf(mNames, mNext, mUser));
      end;
    end;
  finally
    mNext.Free;
    mUsers.Free;
    mNames.Free;
  end;
end;

class function TCompletionUses.Hidden(const ASite: TUsesSite; const APrefix: string;
  const ANamespaces: TArray<string>; AMatching: TCompletionMatching): TArray<string>;
var
  mName: string;
  mFound: TUsesMatch;
begin
  Result := nil;
  if APrefix <> '' then
  begin
    for mName in ASite.Here do
    begin
      if Match(mName, APrefix, ANamespaces, AMatching, mFound) then
      begin
        Result := Result + [mName];
      end;
    end;
  end;
  if Result = nil then
  begin
    Result := ASite.Here;
  end;
end;

type
  /// <summary>Gemeinsames für die Einträge von TCompletionUses.Collect.</summary>
  TUsesItems = record
    Request: TCompletionRequest;
    Prefix: string;
    Site: TUsesSite;
    Namespaces, HiddenUnits: TArray<string>;
    Own: string;
    // Zirkelbezüge im interface-Teil; sonst nil.
    Cycles: TDictionary<string, string>;
    // Ersetzt wird der ganze getippte Name samt Punkten, auch der Rest hinter dem Cursor; diesen je Eintrag nur, wenn
    // der Unitname mit ihm endet (BaseItem, TCompletionRest.FitRange).
    Range: TTextRange;
    // Ausschlussliste der Anfrage (T6), einmal kopiert.
    Exclude: TCompletionExclusion;
    /// <summary>Soll die Unit AUnitName erscheinen (nicht die eigene, nicht System oder SysInit, nicht schon hier,
    /// im implementation-Teil nicht schon im interface-Teil, passend; nicht auf der Ausschlussliste, außer der
    /// implementation-Teil bindet sie schon ein und getippt wird im interface-Teil, T6)?</summary>
    function Wanted(const AUnitName: string; out AFound: TUsesMatch): Boolean;
    function Item(const AUnitInfo: TCatalogUnit; const AFound: TUsesMatch; AGroup: TUsesGroup): TCompletionItem;
    /// <summary>Eintrag einer Unit nur als .dcu (S3): ohne Typen, ohne Zirkelbezug.</summary>
    function CompiledItem(const AUnit: TCompiledUnit; const AFound: TUsesMatch; AGroup: TUsesGroup): TCompletionItem;
    /// <summary>Gemeinsames beider Arten: Name, Art, Detail, Ersetzen, Filter, Gruppe, Hinweis, Fußzeile.</summary>
    function BaseItem(const AUnitName, AFileName: string; const AFound: TUsesMatch;
      AGroup: TUsesGroup): TCompletionItem;
    /// <summary>Hinweis „bereits im implementation-Teil“, wenn im interface-Teil getippt wird und der
    /// implementation-Teil AUnitName einbindet.</summary>
    function Elsewhere(const AUnitName: string): string;
  end;

function TUsesItems.Wanted(const AUnitName: string; out AFound: TUsesMatch): Boolean;
begin
  Result := not SameText(AUnitName, Own) and not TCompletionUses.AlwaysUsed(AUnitName) and
    not TUsesClauses.IsUsed(Site.Here, AUnitName, Namespaces) and
    TCompletionUses.Match(AUnitName, Prefix, Namespaces, Request.Matching, AFound);
  // S5: Im implementation-Teil fehlt, was der interface-Teil schon einbindet (doppelt übersetzt nicht).
  if Result and (Site.Section = TUsesSection.Implementation_) and
    TUsesClauses.IsUsed(Site.Other, AUnitName, Namespaces) then
  begin
    Result := False;
  end;
  // T6: Eine ausgeschlossene Unit nur, wenn die Datei sie im anderen Abschnitt schon einbindet (Hinweis dort).
  if Result and Exclude.ExcludesUnit(AUnitName) then
  begin
    Result := TUsesClauses.IsUsed(Site.Other, AUnitName, Namespaces);
  end;
end;

function TUsesItems.Elsewhere(const AUnitName: string): string;
begin
  // Nur im interface-Teil: Im implementation-Teil fehlen die Units des interface-Teils ganz (Wanted).
  Result := '';
  if (Site.Section = TUsesSection.Interface_) and TUsesClauses.IsUsed(Site.Other, AUnitName, Namespaces) then
  begin
    Result := TCompletionUses.cSectionNames[TUsesSection.Implementation_];
  end;
end;

function TUsesItems.BaseItem(const AUnitName, AFileName: string; const AFound: TUsesMatch;
  AGroup: TUsesGroup): TCompletionItem;
begin
  Result := Default(TCompletionItem);
  Result.Name := AUnitName;
  Result.Kind := cKindModule;
  Result.Detail := TCompletionUses.ShortPath(AFileName);
  Result.HasTextEdit := True;
  Result.TextEdit := TTextEdit.Create(TCompletionRest.FitRange(Range, Request.Position,
    Request.LineText(Request.Position.Line), AUnitName), AUnitName);
  if (Request.Matching = TCompletionMatching.Fuzzy) and not AUnitName.StartsWith(Prefix, True) then
  begin
    Result.FilterText := Prefix;
  end;
  Result.UsesGroup := TCompletionUses.cGroupNames[AGroup];
  Result.UsesFilter := AFound.Filter;
  Result.UsesElsewhere := Elsewhere(AUnitName);
  Result.UsesHidden := HiddenUnits;
end;

function TUsesItems.Item(const AUnitInfo: TCatalogUnit; const AFound: TUsesMatch;
  AGroup: TUsesGroup): TCompletionItem;
var
  mChain: string;
begin
  Result := BaseItem(AUnitInfo.UnitName, AUnitInfo.FileName, AFound, AGroup);
  if (Cycles <> nil) and Cycles.TryGetValue(UpperCase(AUnitInfo.UnitName), mChain) then
  begin
    Result.UsesCycle := mChain;
  end;
  // Aus dem Katalog (Speicher-Optimierung Phase 3): auch für Units, deren Symbole nicht im Speicher sind.
  Result.UsesTypes := Copy(AUnitInfo.ExportedTypes, 0, TCompletionUses.cMaxTypes);
  Result.UsesTypeCount := AUnitInfo.ExportedTypeCount;
end;

function TUsesItems.CompiledItem(const AUnit: TCompiledUnit; const AFound: TUsesMatch;
  AGroup: TUsesGroup): TCompletionItem;
begin
  // Ohne Quelltext keine uses der Unit: ein Zirkelbezug ist nicht prüfbar, also kein Kennzeichen.
  Result := BaseItem(AUnit.UnitName, AUnit.FileName, AFound, AGroup);
end;

/// <summary>Bereich des ganzen getippten Namens samt Punkten, auch des Rests hinter dem Cursor.</summary>
function NameRange(ARequest: TCompletionRequest; const APrefix: string): TTextRange;
var
  mLine: string;
  mStop: Integer;
begin
  mLine := ARequest.LineText(ARequest.Position.Line);
  mStop := ARequest.Position.Character;
  while (mStop < Length(mLine)) and (CharInSet(mLine[mStop + 1], ['A'..'Z', 'a'..'z', '0'..'9', '_', '.']) or
    (Ord(mLine[mStop + 1]) > 127)) do
  begin
    Inc(mStop);
  end;
  Result := TTextRange.Create(ARequest.Position.Line, Max(0, ARequest.Position.Character - Length(APrefix)),
    ARequest.Position.Line, mStop);
end;

/// <summary>Katalog aller Units nach Namen sortiert (Speicher-Optimierung Phase 3: auch verdrängte Units), als eigene
/// Kopie: CatalogUnits liefert den geteilten Schnappschuss des Index. Ihn an Ort und Stelle zu sortieren, verschob
/// die Units unter allen anderen Lesern; der Namensindex der Import-Vorschläge (TImportNames) zeigte dann mit seinen
/// Positionen in fremde Units (ERangeError in AddHelpersFromOtherUnits, Speicher-Optimierung Phase 2).</summary>
function SortedUnits(const AIndex: ISymbolIndex): TArray<TCatalogUnit>;
begin
  Result := Copy(AIndex.CatalogUnits);
  TArray.Sort<TCatalogUnit>(Result, TComparer<TCatalogUnit>.Construct(
    function(const ALeft, ARight: TCatalogUnit): Integer
    begin
      Result := CompareText(ALeft.UnitName, ARight.UnitName);
    end));
end;

/// <summary>Köpfe der Units (Name, Datei, Bibliothek, interface-uses) für die Zirkelbezüge.</summary>
function HeadersOf(const AUnits: TArray<TCatalogUnit>): TArray<TUnitIndex>;
var
  mIndex: Integer;
begin
  SetLength(Result, Length(AUnits));
  for mIndex := 0 to High(AUnits) do
  begin
    Result[mIndex] := AUnits[mIndex].Header;
  end;
end;

/// <summary>Ausgangswerte für die Einträge: Namespaces, eigene Unit, Liste am Cursor, Fußzeile, Bereich.</summary>
function UsesItemsFor(ARequest: TCompletionRequest; const AContext: TCompletionContext): TUsesItems;
begin
  Result := Default(TUsesItems);
  Result.Request := ARequest;
  Result.Prefix := AContext.Prefix;
  if ARequest.Resolver <> nil then
  begin
    Result.Namespaces := ARequest.Resolver.Namespaces;
  end;
  if ARequest.Tree <> nil then
  begin
    Result.Own := TUsesClauses.OwnName(ARequest.Tree.Tokens);
    Result.Site := TCompletionUses.SiteAt(ARequest.Tree.Tokens, ARequest.Position);
  end;
  Result.HiddenUnits := TCompletionUses.Hidden(Result.Site, AContext.Prefix, Result.Namespaces,
    ARequest.Matching);
  Result.Range := NameRange(ARequest, AContext.Prefix);
  Result.Exclude := ARequest.Settings.Exclude;
end;

class function TCompletionUses.CompiledOnly(ARequest: TCompletionRequest; ANames: TDictionary<string, Boolean>):
  TArray<TCompiledUnit>;
var
  mUnit: TCompiledUnit;
  mList: TList<TCompiledUnit>;
begin
  Result := nil;
  if not Assigned(ARequest.CompiledUnitsFor) then
  begin
    Exit;
  end;
  mList := TList<TCompiledUnit>.Create;
  try
    for mUnit in ARequest.CompiledUnitsFor(ARequest.FileName) do
    begin
      // Mit Quelltext im Index gilt dessen Eintrag (eine Unit erscheint einmal, mit ihrer Gruppe).
      if not ANames.ContainsKey(UpperCase(mUnit.UnitName)) then
      begin
        mList.Add(mUnit);
      end;
    end;
    Result := mList.ToArray;
  finally
    mList.Free;
  end;
end;

/// <summary>Namen der Units in Großschreibung.</summary>
function NamesOf(const AUnits: TArray<TCatalogUnit>): TDictionary<string, Boolean>;
var
  mUnitInfo: TCatalogUnit;
begin
  Result := TDictionary<string, Boolean>.Create(Length(AUnits));
  for mUnitInfo in AUnits do
  begin
    Result.AddOrSetValue(UpperCase(mUnitInfo.UnitName), True);
  end;
end;

class procedure TCompletionUses.Collect(ARequest: TCompletionRequest; const AContext: TCompletionContext;
  ACollector: TCompletionCollector);
var
  mItems: TUsesItems;
  mUnits: TArray<TCatalogUnit>;
  mUnitInfo: TCatalogUnit;
  mHeader: TUnitIndex;
  mFound: TUsesMatch;
  mGroup: TUsesGroup;
  mNames: TDictionary<string, Boolean>;
  mCompiled: TCompiledUnit;
begin
  if ARequest.Index = nil then
  begin
    Exit;
  end;
  mItems := UsesItemsFor(ARequest, AContext);
  mUnits := SortedUnits(ARequest.Index);
  if mItems.Site.Section = TUsesSection.Interface_ then
  begin
    mItems.Cycles := Cycles(HeadersOf(mUnits), mItems.Own, mItems.Namespaces);
  end;
  mNames := nil;
  try
    for mUnitInfo in mUnits do
    begin
      mHeader := mUnitInfo.Header;
      if mItems.Wanted(mHeader.UnitName, mFound) then
      begin
        mGroup := GroupOf(mHeader);
        ACollector.AddItem(mItems.Item(mUnitInfo, mFound, mGroup), mFound.Score - Ord(mGroup) * cGroupPenalty);
      end;
    end;
    // S3: Units nur als .dcu, soweit der Index sie nicht kennt; immer Bibliothek.
    mNames := NamesOf(mUnits);
    for mCompiled in CompiledOnly(ARequest, mNames) do
    begin
      if mItems.Wanted(mCompiled.UnitName, mFound) then
      begin
        mGroup := LibraryGroupOf(mCompiled.UnitName, mCompiled.FileName);
        ACollector.AddItem(mItems.CompiledItem(mCompiled, mFound, mGroup),
          mFound.Score - Ord(mGroup) * cGroupPenalty);
      end;
    end;
  finally
    mNames.Free;
    mItems.Cycles.Free;
  end;
end;

end.
