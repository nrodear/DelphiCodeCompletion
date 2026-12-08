unit dpcc.Common.Lsp.Completion.Directives;

// Vervollständigung in Compilerdirektiven (#102): Direktivennamen nach "{$", Warnungen nach "{$WARN " und bedingte
// Symbole nach {$IFDEF , {$IFNDEF , {$DEFINE , {$UNDEF und in Defined(. Aus dpcc.Common.Lsp.Completion.Slash
// herausgelöst (Rückbau R2), damit die Schnellbefehle nach "/" entfallen können.
//
// Dateinamen nach {$I und {$INCLUDE (L3): die *.inc aus dem Ordner der Datei (mit getipptem Unterordner aus diesem)
// und aus den Ordnern der Include-Dateien, die die Unit laut Index schon einbindet (Kopf ohne Nachladen; so kommen
// Include-Ordner der Suchpfade dazu). Kein Lauf über die Bibliothekspfade; höchstens cMaxIncludeFolders Ordner und
// cMaxIncludeFiles Dateien. Eingefügt wird über ein textEdit vom Anfang des Namens bis zum Cursor.
//
// Dazu (K6) nach {$R und {$RESOURCE die *.res aus dem Ordner der Datei (bzw. dem getippten Unterordner) und vorab die
// festen Formen *.dfm und *.res (in .dpr und .dpk *.res zuerst), nach {$L und {$LINK die *.obj. Die Ordner liest
// TCompletionRequest.FilesIn (Abstraktion des Dateisystems, in Tests ohne Platte); die Vervollständigung läuft im
// Server, das Auflisten hält den Hauptthread der IDE also nie auf.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Lsp.ConditionalSymbols,
  dpcc.Common.Lsp.CompletionRequest;

const
  /// <summary>Höchstzahl der Ordner bzw. Dateien für {$I (L3).</summary>
  cMaxIncludeFolders = 8;
  cMaxIncludeFiles = 200;

type
  /// <summary>Direktive mit Dateinamen (K6): {$I/{$INCLUDE (*.inc), {$R/{$RESOURCE (*.res), {$L/{$LINK (*.obj).
  /// </summary>
  TFileDirectiveKind = (Include, Resource, Link);

  TCompletionDirectives = class
  public
    /// <summary>Bedingte Symbole nach {$IFDEF , {$IFNDEF , {$DEFINE , {$UNDEF und in Defined( (#102): Herkunft als
    /// Detail, Symbole, die hier nicht gelten, abgeschwächt am Ende.</summary>
    class function SymbolItems(ARequest: TCompletionRequest; const AContext: TConditionalContext;
      out AItems: TCompletionItems): Boolean; static;
    /// <summary>Vorschläge in einer offenen Direktive (#102), nach {$I, {$R und {$L samt Langform die Dateinamen
    /// (FileItems); False außerhalb.</summary>
    class function DirectiveItems(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean; static;
    /// <summary>Dateinamen nach {$I, {$R und {$L samt Langform (L3, K6, siehe oben); False, wenn der Cursor nicht
    /// im Namen steht.</summary>
    class function FileItems(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean; static;
    /// <summary>Steht der Cursor am Ende von ALineBefore im Dateinamen einer offenen Direktive mit Dateinamen
    /// (TFileDirectiveKind)? APartial: schon Getipptes ohne Anführungszeichen, AStart: Spalte (0-basiert) seines
    /// Anfangs. Die Schalter {$I+}, {$R-}, {$L+} … zählen nicht: Der Name beginnt erst nach einem Leerzeichen.
    /// </summary>
    class function FileNameAt(const ALineBefore: string; out AKind: TFileDirectiveKind; out APartial: string;
      out AStart: Integer): Boolean; static;
    /// <summary>Wie FileNameAt, nur für {$I bzw. {$INCLUDE.</summary>
    class function IncludeNameAt(const ALineBefore: string; out APartial: string; out AStart: Integer): Boolean;
      static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Index.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Lsp.CompilerDirectives,
  dpcc.Common.Lsp.CompletionCollector,
  dpcc.Common.Localization.Texts;

type
  /// <summary>Texte der Direktiven-Vervollständigung in beiden Sprachen (#1458).</summary>
  TDirectivesText = (CompilerWarning, FormFiles, ResourceFiles);

const
  cTexts: array[TDirectivesText] of TDpccText = (
    (De: 'Compiler-Warnung'; En: 'Compiler warning'),
    (De: 'Formulardatei der Unit (gleichnamige .dfm)'; En: 'Form file of the unit (.dfm of the same name)'),
    (De: 'Ressourcendatei (gleichnamige .res)'; En: 'Resource file (.res of the same name)'));

  /// <summary>Dateimaske je Direktive mit Dateinamen (K6).</summary>
  cFileMasks: array[TFileDirectiveKind] of string = ('*.inc', '*.res', '*.obj');

{ TCompletionDirectives }

class function TCompletionDirectives.SymbolItems(ARequest: TCompletionRequest; const AContext: TConditionalContext;
  out AItems: TCompletionItems): Boolean;
var
  mPrefix: string;
  mSymbol: TConditionalSymbol;
  mItem: TCompletionItem;
begin
  AItems := Default(TCompletionItems);
  Result := TConditionalSymbols.IsSymbolContext(ARequest.LineBefore, mPrefix);
  if not Result or not AContext.CompletionEnabled then
  begin
    Exit;
  end;
  for mSymbol in TConditionalSymbols.Candidates(ARequest.Text, AContext) do
  begin
    mItem := Default(TCompletionItem);
    mItem.Name := mSymbol.Name;
    mItem.Kind := cKindConstant;
    mItem.Detail := mSymbol.Detail;
    mItem.Unavailable := not mSymbol.Active;
    AItems.Items := AItems.Items + [mItem];
  end;
end;

class function TCompletionDirectives.DirectiveItems(ARequest: TCompletionRequest;
  out AItems: TCompletionItems): Boolean;
var
  mNames: TArray<string>;
  mIsWarning: Boolean;
  mName: string;
  mItem: TCompletionItem;
  mInfo: TDirectiveInfo;
begin
  if FileItems(ARequest, AItems) then
  begin
    Exit(True);
  end;
  AItems := Default(TCompletionItems);
  Result := TCompilerDirectives.CompletionAt(ARequest.LineBefore, mNames, mIsWarning);
  if not Result then
  begin
    Exit;
  end;
  for mName in mNames do
  begin
    mItem := Default(TCompletionItem);
    mItem.Name := mName;
    mItem.Kind := cKindKeyword;
    if mIsWarning then
    begin
      mItem.Detail := cTexts[TDirectivesText.CompilerWarning].Text;
    end
    else if TCompilerDirectives.Find(mName, mInfo) then
    begin
      mItem.Detail := mInfo.Text;
    end;
    AItems.Items := AItems.Items + [mItem];
  end;
end;

class function TCompletionDirectives.IncludeNameAt(const ALineBefore: string; out APartial: string;
  out AStart: Integer): Boolean;
var
  mKind: TFileDirectiveKind;
begin
  Result := FileNameAt(ALineBefore, mKind, APartial, AStart) and (mKind = TFileDirectiveKind.Include);
  if not Result then
  begin
    APartial := '';
    AStart := 0;
  end;
end;

class function TCompletionDirectives.FileNameAt(const ALineBefore: string; out AKind: TFileDirectiveKind;
  out APartial: string; out AStart: Integer): Boolean;
var
  mOpen, mIndex: Integer;
  mWord: string;
  mQuoted: Boolean;
begin
  Result := False;
  AKind := TFileDirectiveKind.Include;
  APartial := '';
  AStart := 0;
  mOpen := 0;
  // Letzte offene Direktive in der Zeile vor dem Cursor (wie TCompilerDirectives.CompletionAt).
  while PosEx('{$', ALineBefore, mOpen + 1) > 0 do
  begin
    mOpen := PosEx('{$', ALineBefore, mOpen + 1);
  end;
  if (mOpen = 0) or (PosEx('}', ALineBefore, mOpen) > 0) then
  begin
    Exit;
  end;
  mIndex := mOpen + 2;
  while (mIndex <= Length(ALineBefore)) and CharInSet(ALineBefore[mIndex], ['A'..'Z', 'a'..'z']) do
  begin
    Inc(mIndex);
  end;
  mWord := UpperCase(Copy(ALineBefore, mOpen + 2, mIndex - mOpen - 2));
  if (mWord = 'I') or (mWord = 'INCLUDE') then
  begin
    AKind := TFileDirectiveKind.Include;
  end
  else if (mWord = 'R') or (mWord = 'RESOURCE') then
  begin
    AKind := TFileDirectiveKind.Resource;
  end
  else if (mWord = 'L') or (mWord = 'LINK') then
  begin
    AKind := TFileDirectiveKind.Link;
  end
  else
  begin
    Exit;
  end;
  // Erst nach einem Leerzeichen: {$I+}, {$R-} und {$L+} sind Schalter, {$IF …} eine andere Direktive.
  if (mIndex > Length(ALineBefore)) or (ALineBefore[mIndex] <> ' ') then
  begin
    Exit;
  end;
  while (mIndex <= Length(ALineBefore)) and (ALineBefore[mIndex] = ' ') do
  begin
    Inc(mIndex);
  end;
  mQuoted := (mIndex <= Length(ALineBefore)) and (ALineBefore[mIndex] = '''');
  if mQuoted then
  begin
    Inc(mIndex);
  end;
  APartial := Copy(ALineBefore, mIndex, MaxInt);
  // Ohne Anführungszeichen endet der Name am Leerzeichen, mit ihnen am schließenden.
  if (Pos('''', APartial) > 0) or (not mQuoted and (Pos(' ', APartial) > 0)) then
  begin
    APartial := '';
    Exit;
  end;
  AStart := mIndex - 1;
  Result := True;
end;

type
  /// <summary>Sammelt die Dateinamen für {$I (L3), {$R und {$L (K6): je Eintrag der eingefügte Text einmal.</summary>
  TIncludeNames = record
    Request: TCompletionRequest;
    Mask: string;
    Range: TTextRange;
    Seen: TDictionary<string, Boolean>;
    Folders: TDictionary<string, Boolean>;
    Items: TArray<TCompletionItem>;
    Capped: Boolean;
    /// <summary>Dateien zu Mask aus AFolder (über Request.FilesIn); APrefix steht beim Einfügen vor dem Namen
    /// (Unterordner).</summary>
    procedure AddFolder(const AFolder, APrefix: string);
    procedure AddFile(const AFolder, APrefix, AName: string);
    /// <summary>Feste Form wie *.dfm mit ADetail; vor den Dateien.</summary>
    procedure AddFixed(const AText, ADetail: string);
  end;

procedure TIncludeNames.AddFile(const AFolder, APrefix, AName: string);
var
  mItem: TCompletionItem;
  mText: string;
begin
  mText := APrefix + AName;
  if Seen.ContainsKey(UpperCase(mText)) then
  begin
    Exit;
  end;
  if Length(Items) >= cMaxIncludeFiles then
  begin
    Capped := True;
    Exit;
  end;
  Seen.Add(UpperCase(mText), True);
  mItem := Default(TCompletionItem);
  mItem.Name := mText;
  // Gefiltert wird über den Dateinamen: Hinter "" tippt man nur ihn.
  mItem.FilterText := AName;
  mItem.Kind := cKindModule;
  mItem.Detail := ExcludeTrailingPathDelimiter(AFolder);
  mItem.HasTextEdit := True;
  mItem.TextEdit := TRuleEdit.Create(Range, mText);
  Items := Items + [mItem];
end;

procedure TIncludeNames.AddFixed(const AText, ADetail: string);
var
  mItem: TCompletionItem;
begin
  Seen.AddOrSetValue(UpperCase(AText), True);
  mItem := Default(TCompletionItem);
  mItem.Name := AText;
  mItem.Kind := cKindModule;
  mItem.Detail := ADetail;
  mItem.HasTextEdit := True;
  mItem.TextEdit := TRuleEdit.Create(Range, AText);
  Items := Items + [mItem];
end;

procedure TIncludeNames.AddFolder(const AFolder, APrefix: string);
var
  mFolder, mName: string;
begin
  mFolder := IncludeTrailingPathDelimiter(AFolder);
  if (AFolder = '') or Folders.ContainsKey(UpperCase(mFolder)) or (Folders.Count >= cMaxIncludeFolders) then
  begin
    Exit;
  end;
  Folders.Add(UpperCase(mFolder), True);
  for mName in Request.FilesIn(mFolder, Mask) do
  begin
    AddFile(mFolder, APrefix, mName);
    if Capped then
    begin
      Break;
    end;
  end;
end;

/// <summary>Ordner der Include-Dateien, die die Unit schon einbindet (Kopf, lädt nichts nach): unterhalb des eigenen
/// Ordners ABase samt relativem Pfad, sonst (Suchpfad) nur der Name.</summary>
procedure AddKnownIncludeFolders(ARequest: TCompletionRequest; const ABase: string; var ANames: TIncludeNames);
var
  mHeader: TUnitIndex;
  mInclude, mFolder: string;
begin
  if (ARequest.Index = nil) or (ARequest.FileName = '') or
    not ARequest.Index.FindHeader(ARequest.FileName, mHeader) then
  begin
    Exit;
  end;
  for mInclude in mHeader.Includes do
  begin
    mFolder := ExtractFilePath(mInclude);
    if (ABase <> '') and StartsText(ABase, mFolder) then
    begin
      ANames.AddFolder(mFolder, Copy(mFolder, Length(ABase) + 1, MaxInt));
    end
    else
    begin
      ANames.AddFolder(mFolder, '');
    end;
  end;
end;

/// <summary>Die festen Formen von {$R (K6): *.dfm und *.res, in einem Programm oder Package *.res zuerst.</summary>
procedure AddResourceForms(ARequest: TCompletionRequest; var ANames: TIncludeNames);
var
  mExtension: string;
begin
  mExtension := LowerCase(ExtractFileExt(ARequest.FileName));
  if (mExtension = '.dpr') or (mExtension = '.dpk') then
  begin
    ANames.AddFixed('*.res', cTexts[TDirectivesText.ResourceFiles].Text);
    ANames.AddFixed('*.dfm', cTexts[TDirectivesText.FormFiles].Text);
  end
  else
  begin
    ANames.AddFixed('*.dfm', cTexts[TDirectivesText.FormFiles].Text);
    ANames.AddFixed('*.res', cTexts[TDirectivesText.ResourceFiles].Text);
  end;
end;

class function TCompletionDirectives.FileItems(ARequest: TCompletionRequest; out AItems: TCompletionItems): Boolean;
var
  mPartial, mBase, mSubDir: string;
  mStart: Integer;
  mKind: TFileDirectiveKind;
  mNames: TIncludeNames;
begin
  AItems := Default(TCompletionItems);
  Result := FileNameAt(ARequest.LineBefore, mKind, mPartial, mStart);
  if not Result then
  begin
    Exit;
  end;
  // Ohne Datei (neues Dokument) kein Ordner: sonst gälte das Arbeitsverzeichnis des Prozesses.
  mBase := '';
  if ARequest.FileName <> '' then
  begin
    mBase := IncludeTrailingPathDelimiter(ExtractFilePath(ARequest.FileName));
  end;
  mNames := Default(TIncludeNames);
  mNames.Request := ARequest;
  mNames.Mask := cFileMasks[mKind];
  mNames.Range := TTextRange.Create(TTextPosition.Create(ARequest.Position.Line, mStart), ARequest.Position);
  mNames.Seen := TDictionary<string, Boolean>.Create;
  mNames.Folders := TDictionary<string, Boolean>.Create;
  try
    // Getippter Unterordner ("inc\Ve"): nur dort, eingefügt samt Ordner.
    mSubDir := Copy(mPartial, 1, LastDelimiter('\/', mPartial));
    if (mKind = TFileDirectiveKind.Resource) and (mSubDir = '') then
    begin
      AddResourceForms(ARequest, mNames);
    end;
    if (mBase <> '') and (mSubDir <> '') then
    begin
      mNames.AddFolder(mBase + mSubDir, mSubDir);
    end
    else if mBase <> '' then
    begin
      mNames.AddFolder(mBase, '');
    end;
    if (mKind = TFileDirectiveKind.Include) and (mSubDir = '') then
    begin
      AddKnownIncludeFolders(ARequest, mBase, mNames);
    end;
    AItems.Items := mNames.Items;
    AItems.Incomplete := mNames.Capped;
  finally
    mNames.Folders.Free;
    mNames.Seen.Free;
  end;
end;

initialization
  TDpccTextTables.Add('dpcc.Common.Lsp.Completion.Directives', cTexts);

end.
