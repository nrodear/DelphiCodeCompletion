unit Shell.Composition.Settings;

// Internals-Rolle Shell: wirksame Einstellungen je Datei. Die Ebenen globale Datei und Editor stehen
// hier; ohne Arbeitsbereich gelten sie allein (FLooseSettings), sonst die Einstellungen des Arbeitsbereichs.
// Liest unter der Sperre des Registers der Arbeitsbereiche, weil Anfrage-Threads fragen.
// E3.5: Über der Editor-Ebene stehen je Ordner die Antworten auf workspace/configuration
// (Shell.Composition.SettingsPull): EditorSettingsFor setzt für einen Arbeitsbereich die Editor-Ebene und die Antwort
// seines innersten Ordners (sonst die ohne scopeUri) zusammen; ohne Antworten ist es genau die Editor-Ebene.

interface

uses
  System.Generics.Collections,
  dpcc.Common.Configuration.Contract,
  Shell.Composition.Workspaces;

type
  /// <summary>Sprachstand zur Datei (für mehrzeilige Zeichenketten).</summary>
  TShellSettingsLanguageFunc = reference to function(const AUri: string): string;

  /// <summary>Einstellungen der Ebenen global und Editor und die wirksamen Einstellungen je Datei.</summary>
  TShellSettings = class
  private
    FWorkspaces: TShellWorkspaceRegistry;
    FLanguageLevelFor: TShellSettingsLanguageFunc;
    /// <summary>Schreibt nur die Nachrichtenschleife, unter der Sperre; der nebenläufige Fehlerbericht (#874)
    /// liest unter derselben Sperre.</summary>
    FEditorSettings: string;
    /// <summary>Globale Benutzerdatei (#227); nur im Thread der Nachrichtenschleife.</summary>
    FGlobalSettings: string;
    /// <summary>Einstellungen für Dateien ohne Arbeitsbereich: global und Editor. Unter der Sperre.</summary>
    FLooseSettings: TServerSettings;
    /// <summary>Sprache des Clients aus initialize (#1458); '' ohne Angabe.</summary>
    FClientLocale: string;
    /// <summary>E3.5: Antworten auf workspace/configuration als Text der Editor-Ebene je Ordner (Schlüssel FolderKey,
    /// '' = ohne scopeUri); nur Einträge mit Text. Unter der Sperre.</summary>
    FFolderEditor: TDictionary<string, string>;
    procedure SetLoose(const ASettings: TServerSettings);
  public
    constructor Create(AWorkspaces: TShellWorkspaceRegistry; const ALanguageLevelFor: TShellSettingsLanguageFunc);
    destructor Destroy; override;
    /// <summary>Einstellungen des Arbeitsbereichs zur Datei, ohne Arbeitsbereich global und Editor. Sperrt
    /// selbst und liefert eine Kopie.</summary>
    function SettingsFor(const AUri: string): TServerSettings;
    /// <summary>Text der Editor-Ebene (unter der Sperre gelesen).</summary>
    function EditorSettings: string;
    /// <summary>Setzt die Editor-Ebene unter der Sperre (#874) und berechnet Loose neu.</summary>
    procedure SetEditorSettings(const AText: string);
    /// <summary>E3.5: Editor-Ebene für den Arbeitsbereich mit der Wurzel ARoot: die Editor-Ebene, darüber die Antwort
    /// des innersten Ordners, der ARoot enthält, sonst die Antwort ohne scopeUri; ohne Antwort genau EditorSettings.
    /// </summary>
    function EditorSettingsFor(const ARoot: string): string;
    /// <summary>E3.5: Antwort für den Ordner AFolder ('' = ohne scopeUri) setzen, '' entfernt sie; True, wenn sie sich
    /// geändert hat. Die Arbeitsbereiche bekommen sie erst mit ApplyEditorSettings.</summary>
    function SetFolderEditorSettings(const AFolder, AText: string): Boolean;
    /// <summary>E3.5: Antwort des Ordners vergessen (Ordner entfernt); True, wenn es eine gab.</summary>
    function RemoveFolderEditorSettings(const AFolder: string): Boolean;
    /// <summary>Gibt jedem Arbeitsbereich seine Editor-Ebene (EditorSettingsFor); bleibt sie gleich, rechnet er nichts
    /// neu. Nur im Thread der Nachrichtenschleife.</summary>
    procedure ApplyEditorSettings;
    /// <summary>E3.5: Schlüssel eines Ordners: groß, mit \ und ohne Trenner am Ende ('' bleibt '').</summary>
    class function FolderKey(const AFolder: string): string; static;
    /// <summary>Setzt die globale Ebene und berechnet Loose neu; False, wenn der Text gleich blieb.</summary>
    function SetGlobalSettings(const AText: string): Boolean;
    /// <summary>Sprache des Clients aus initialize (#1458); gilt ab dem nächsten Berechnen von Loose, daher vor
    /// SetEditorSettings setzen.</summary>
    procedure SetClientLocale(const ALocale: string);
    function Highlight(const AUri: string): THighlightSettings;
    /// <summary>Inlay-Hinweise; die Marke „braucht kein Self“ (#686) hängt an der Umwandlung, nicht an inlayHints.
    /// </summary>
    function InlayHints(const AUri: string): TInlayHintSettings;
    function Hints(const AUri: string): THintSettings;
    function Refactoring(const AUri: string): TRefactoringSettings;
    function Completion(const AUri: string): TCompletionSettings;
    function References(const AUri: string): TReferenceSettings;
    /// <summary>Zeichenketten-Stil; AMultiline, wenn der Sprachstand mehrzeilige Literale kennt.</summary>
    function StringLiteral(const AUri: string; out AMultiline: Boolean): TStringLiteralSettings;
    property GlobalSettings: string read FGlobalSettings;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Configuration.Parser,
  dpcc.Common.Configuration.Scopes,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Editing.StringLiterals,
  dpcc.Common.Localization.Texts,
  Shell.Workspace;

constructor TShellSettings.Create(AWorkspaces: TShellWorkspaceRegistry;
  const ALanguageLevelFor: TShellSettingsLanguageFunc);
begin
  inherited Create;
  FWorkspaces := AWorkspaces;
  FLanguageLevelFor := ALanguageLevelFor;
  FLooseSettings := TServerSettings.Default;
  FFolderEditor := TDictionary<string, string>.Create;
end;

destructor TShellSettings.Destroy;
begin
  FFolderEditor.Free;
  inherited;
end;

class function TShellSettings.FolderKey(const AFolder: string): string;
begin
  Result := AnsiUpperCase(ExcludeTrailingPathDelimiter(StringReplace(Trim(AFolder), '/', '\', [rfReplaceAll])));
end;

function TShellSettings.EditorSettingsFor(const ARoot: string): string;
var
  mRoot, mBest, mFolderText: string;
  mPair: TPair<string, string>;
  mFound: Boolean;
begin
  mRoot := FolderKey(ARoot) + '\';
  mBest := '';
  mFolderText := '';
  mFound := False;
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    Result := FEditorSettings;
    for mPair in FFolderEditor do
    begin
      // Der innerste Ordner, der die Wurzel enthält; die Antwort ohne scopeUri ('') gilt für alle übrigen.
      if ((mPair.Key = '') or (Copy(mRoot, 1, Length(mPair.Key) + 1) = mPair.Key + '\')) and
        (not mFound or (Length(mPair.Key) > Length(mBest))) then
      begin
        mFound := True;
        mBest := mPair.Key;
        mFolderText := mPair.Value;
      end;
    end;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
  if mFound then
  begin
    // Je Schlüssel gewinnt die Antwort des Ordners; Objekte werden je Glied zusammengeführt.
    Result := TConfigurationParser.MergeText(Result, mFolderText);
  end;
end;

function TShellSettings.SetFolderEditorSettings(const AFolder, AText: string): Boolean;
var
  mKey, mOld: string;
begin
  mKey := FolderKey(AFolder);
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    if not FFolderEditor.TryGetValue(mKey, mOld) then
    begin
      mOld := '';
    end;
    Result := mOld <> AText;
    if not Result then
    begin
      Exit;
    end;
    if AText = '' then
    begin
      FFolderEditor.Remove(mKey);
    end
    else
    begin
      FFolderEditor.AddOrSetValue(mKey, AText);
    end;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

function TShellSettings.RemoveFolderEditorSettings(const AFolder: string): Boolean;
var
  mKey: string;
begin
  mKey := FolderKey(AFolder);
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    Result := FFolderEditor.ContainsKey(mKey);
    FFolderEditor.Remove(mKey);
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

procedure TShellSettings.ApplyEditorSettings;
var
  mWorkspace: TShellWorkspace;
begin
  // Nur der Thread der Nachrichtenschleife entfernt Arbeitsbereiche; TLspConfiguration rechnet dort.
  for mWorkspace in FWorkspaces.Items.ToArray do
  begin
    mWorkspace.Configuration.SetEditorSettings(EditorSettingsFor(mWorkspace.Root));
  end;
end;

function TShellSettings.SettingsFor(const AUri: string): TServerSettings;
var
  mWorkspace: TShellWorkspace;
begin
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    mWorkspace := FWorkspaces.Pick(TDocumentUris.ToPath(AUri));
    Result := FLooseSettings;
    if mWorkspace <> nil then
    begin
      Result := mWorkspace.Configuration.Settings;
    end;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

/// <summary>Neue Einstellungen ohne Arbeitsbereich; wählt die Sprache der Texte (#1458): language ist global
/// (settings.json bzw. Editor), sonst die Sprache des Clients.</summary>
procedure TShellSettings.SetLoose(const ASettings: TServerSettings);
begin
  TDpccLocale.Use(TDpccLocale.Resolve(ASettings.Language, FClientLocale));
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    FLooseSettings := ASettings;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

procedure TShellSettings.SetClientLocale(const ALocale: string);
begin
  FClientLocale := ALocale;
end;

function TShellSettings.EditorSettings: string;
begin
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    Result := FEditorSettings;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

procedure TShellSettings.SetEditorSettings(const AText: string);
var
  mSettings: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  mSettings := TConfigurationParser.Parse(TConfigurationScopes.Effective(FGlobalSettings, AText, ''), mIssues);
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    FEditorSettings := AText;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
  SetLoose(mSettings);
end;

function TShellSettings.SetGlobalSettings(const AText: string): Boolean;
var
  mSettings: TServerSettings;
  mIssues: TArray<TConfigurationIssue>;
begin
  Result := AText <> FGlobalSettings;
  if not Result then
  begin
    Exit;
  end;
  FGlobalSettings := AText;
  mSettings := TConfigurationParser.Parse(TConfigurationScopes.Effective(AText, EditorSettings, ''), mIssues);
  SetLoose(mSettings);
end;

function TShellSettings.Highlight(const AUri: string): THighlightSettings;
var
  mWorkspace: TShellWorkspace;
begin
  System.TMonitor.Enter(FWorkspaces.Lock);
  try
    mWorkspace := FWorkspaces.Pick(TDocumentUris.ToPath(AUri));
    Result := THighlightSettings.Default;
    if mWorkspace <> nil then
    begin
      Result := mWorkspace.Configuration.Settings.Highlight;
    end;
  finally
    System.TMonitor.Exit(FWorkspaces.Lock);
  end;
end;

function TShellSettings.InlayHints(const AUri: string): TInlayHintSettings;
var
  mSettings: TServerSettings;
begin
  mSettings := SettingsFor(AUri);
  Result := mSettings.InlayHints;
end;

function TShellSettings.Hints(const AUri: string): THintSettings;
begin
  Result := SettingsFor(AUri).Hints;
end;

function TShellSettings.Refactoring(const AUri: string): TRefactoringSettings;
begin
  Result := SettingsFor(AUri).Refactoring;
end;

function TShellSettings.Completion(const AUri: string): TCompletionSettings;
begin
  Result := SettingsFor(AUri).Completion;
end;

function TShellSettings.References(const AUri: string): TReferenceSettings;
begin
  Result := SettingsFor(AUri).References;
end;

function TShellSettings.StringLiteral(const AUri: string; out AMultiline: Boolean): TStringLiteralSettings;
begin
  Result := SettingsFor(AUri).StringLiteral;
  AMultiline := TStringLiterals.UseMultiline(Result.Style, FLanguageLevelFor(AUri));
end;

end.
