unit dpcc.Core.Lsp.ServerExe;

// dpcc.LspServer.exe als Kindprozess des Plugins: wo die EXE liegt und ob ihre Version zum Plugin passt. Reine
// Funktionen ohne VCL, ohne Registry und ohne Dateizugriff (die Änderungszeit einer Datei kommt als Funktion herein),
// damit alles ohne IDE testbar ist. Den Prozess startet dpcc.Core.Lsp.Adapters.ServerProcess.
// Ort der EXE, relativ zum geladenen Plugin (Candidates); dieselben Orte, die auch die Umleitung von DelphiLSP.exe
// kennt (dpcc.Core.Lsp.ServerRedirect), hier aber unabhängig von ihr:
//   - Setup: Plugin unter {app}\bpl\d12|d13, EXE unter {app}\server\win64 bzw. {app}\server\win32;
//   - Entwicklungsbaum: Plugin unter Output\Win32\<Konfiguration>\Bpl, EXE unter Output\Win64\<Konfiguration>\Bin,
//     ersatzweise Output\Win64\Debug\Bin bzw. Release\Bin, dann dieselben Orte unter Win32;
//   - zuletzt neben dem Plugin (aus dem ZIP dorthin entpackt).
// Auswahl (Newest, Locate): die NEUESTE vorhandene Datei, nicht der erste Ort. Das Plugin spricht über Pipes mit der
// EXE, ihre Bitbreite muss nicht zur IDE passen; mit fester Reihenfolge gewann im Entwicklungsbaum eine ältere
// 64-Bit-EXE gegen eine neuere 32-Bit-EXE. Bei gleicher Änderungszeit bleibt es beim früheren Ort (64 Bit zuerst).
// Version (CheckVersion): serverInfo.version aus der Antwort auf initialize gegen die Version des Plugins
// (dpcc.Text.Product.Version). Weicht sie ab, nennt der Befund beide; angezeigt wird er hier nicht.
// Wahl des Sprachservers einer Sitzung (TDpccLspServerChoice): In der wirksamen Betriebsart Server startet das Plugin
// dpcc.LspServer.exe als eigenen Prozess; fehlt die EXE, arbeitet der eingebaute Sprachserver (ExeMissing), ebenso in
// Plugin. Ablage der EXE (CacheRoot, Arguments): Sie bleibt in ihrem eigenen Ordner %LOCALAPPDATA%\dpcc.LspServer;
// das Plugin übergibt ihn ausdrücklich mit --cache-root, damit „Index neu aufbauen“ denselben Ordner leert, den die
// EXE benutzt. Die Zeilen fürs dpcc.log (StartLine, MissingLine, VersionLine) nennen keinen Pfad des Rechners.

interface

uses
  System.SysUtils,
  dpcc.Core.Settings.OperatingMode;

{$SCOPEDENUMS ON}

type
  /// <summary>Welchen Sprachserver eine Sitzung von dpcc startet: den eingebauten (Threads in der IDE) oder den
  /// eigenen Prozess dpcc.LspServer.exe.</summary>
  TDpccLspServerKind = (BuiltIn, Process);

  /// <summary>Wahl des Sprachservers für eine wirksame Betriebsart.</summary>
  TDpccLspServerChoice = record
    Kind: TDpccLspServerKind;
    /// <summary>Voller Pfad von dpcc.LspServer.exe; nur bei Kind = Process.</summary>
    ExeName: string;
    /// <summary>Server ist gewählt, aber dpcc.LspServer.exe wurde nicht gefunden: Es arbeitet der eingebaute
    /// Sprachserver.</summary>
    ExeMissing: Boolean;
    /// <summary>Wahl für die wirksame Betriebsart AEffective; AExeName = gefundene dpcc.LspServer.exe, '' ohne.
    /// Plugin (und Aus) nehmen immer den eingebauten, Server die EXE, wenn es sie gibt.</summary>
    class function ForMode(AEffective: TDpccOperatingMode; const AExeName: string): TDpccLspServerChoice; static;
  end;

  /// <summary>Wohin „Index neu aufbauen“ greift (TDpccLspServerExe.RebuildTarget).</summary>
  TDpccRebuildTarget = record
    /// <summary>Ordner, dessen Index-Caches gelöscht werden.</summary>
    Root: string;
    /// <summary>Es ist die Ablage von dpcc.LspServer.exe (sonst die des Plugins).</summary>
    OfServerExe: Boolean;
  end;

  /// <summary>Änderungszeit der Datei AFileName; False, wenn es sie nicht gibt.</summary>
  TDpccFileTimeFunc = reference to function(const AFileName: string; out ATime: TDateTime): Boolean;

  /// <summary>Ergebnis des Versionsabgleichs zwischen Plugin und EXE.</summary>
  TDpccServerVersionCheck = record
    PluginVersion: string;
    /// <summary>serverInfo.version; '' wenn der Server keine nennt.</summary>
    ServerVersion: string;
    Matches: Boolean;
    /// <summary>Befund fürs Protokoll (nie übersetzt); '' bei gleicher Version.</summary>
    Finding: string;
  end;

  TDpccLspServerExe = class
  public const
    cServerExe = 'dpcc.LspServer.exe';
    /// <summary>Name des Ordners der EXE unter LOCALAPPDATA (wie Shell.LspServer.Options).</summary>
    cCacheFolder = 'dpcc.LspServer';
    /// <summary>Umgebungsvariable, mit der die EXE einen eigenen Ordner bekommt (wie Shell.LspServer.Options).
    /// </summary>
    cCacheRootVariable = 'DPCC_LSPSERVER_CACHE_ROOT';
    /// <summary>Ablage und Protokollordner der EXE als Text fürs Protokoll, ohne Pfad des Rechners.</summary>
    cCacheRootText = '%LOCALAPPDATA%\dpcc.LspServer';
    cLogFolderText = '%LOCALAPPDATA%\dpcc.LspServer\Logs\LspServer';
  public
    /// <summary>Ablage der EXE nach derselben Regel wie in der EXE: ACacheVariable (Wert von
    /// DPCC_LSPSERVER_CACHE_ROOT), sonst ALocalAppData\dpcc.LspServer; ohne Pfadtrenner am Ende. '' ohne beides.
    /// </summary>
    class function CacheRoot(const ACacheVariable, ALocalAppData: string): string; static;
    /// <summary>Befehlszeile für den Start als Kindprozess: --cache-root "ACacheRoot"; '' ohne Ordner (die EXE
    /// nimmt dann ihre Vorgabe).</summary>
    class function Arguments(const ACacheRoot: string): string; static;
    /// <summary>Ordner, den „Index neu aufbauen“ leert: in der wirksamen Betriebsart Server mit gefundener EXE
    /// (AChoice.Kind = Process) die Ablage der EXE (AServerRoot), sonst die des Plugins (APluginRoot). Ohne
    /// AServerRoot bleibt es bei der des Plugins.</summary>
    class function RebuildTarget(const AChoice: TDpccLspServerChoice; const APluginRoot,
      AServerRoot: string): TDpccRebuildTarget; static;
    /// <summary>Zeile fürs dpcc.log (nie übersetzt, ohne Pfad) zum gestarteten Sprachserver: bei einem Prozess mit
    /// APid und dem Hinweis, wo seine Warnungen stehen.</summary>
    class function StartLine(const AChoice: TDpccLspServerChoice; APid: Cardinal): string; static;
    /// <summary>Zeile fürs dpcc.log und Fehlertext (nie übersetzt, ohne Pfad): dpcc.LspServer.exe nicht gefunden,
    /// es arbeitet der eingebaute Sprachserver.</summary>
    class function MissingLine: string; static;
    /// <summary>Zeile fürs dpcc.log und den Reiter „dpcc“ (nie übersetzt), wenn die Version der EXE nicht zum Plugin
    /// passt; '' bei gleicher Version. Der Server arbeitet trotzdem.</summary>
    class function VersionLine(const ACheck: TDpccServerVersionCheck): string; static;
    /// <summary>Mögliche Orte der EXE zu APluginFile (voller Pfad des geladenen Plugins), 64 Bit zuerst, wenn
    /// Windows 64 Bit ist; ohne Doppel.</summary>
    class function Candidates(const APluginFile: string; AIs64BitWindows: Boolean): TArray<string>; static;
    /// <summary>Die neueste Datei aus ACandidates, die AFileTime kennt; bei gleicher Zeit die frühere der Liste.
    /// '' ohne Treffer oder ohne AFileTime.</summary>
    class function Newest(const ACandidates: TArray<string>; const AFileTime: TDpccFileTimeFunc): string; static;
    /// <summary>Newest über Candidates.</summary>
    class function Locate(const APluginFile: string; AIs64BitWindows: Boolean;
      const AFileTime: TDpccFileTimeFunc): string; static;
    /// <summary>Änderungszeit aus dem Dateisystem, als AFileTime für den Betrieb.</summary>
    class function FileTime(const AFileName: string; out ATime: TDateTime): Boolean; static;
    /// <summary>Vergleicht AServerVersion mit APluginVersion (ohne Rand, ohne Groß-/Kleinschreibung).</summary>
    class function CheckVersion(const AServerVersion, APluginVersion: string): TDpccServerVersionCheck; overload;
      static;
    /// <summary>Wie oben gegen die Version dieses Plugins.</summary>
    class function CheckVersion(const AServerVersion: string): TDpccServerVersionCheck; overload; static;
  end;

implementation

uses
  dpcc.Text.Product.Version;

procedure AddPath(var AList: TArray<string>; const APath: string);
var
  mKnown: string;
begin
  if APath = '' then
  begin
    Exit;
  end;
  for mKnown in AList do
  begin
    if SameText(mKnown, APath) then
    begin
      Exit;
    end;
  end;
  AList := AList + [APath];
end;

{ TDpccLspServerChoice }

class function TDpccLspServerChoice.ForMode(AEffective: TDpccOperatingMode;
  const AExeName: string): TDpccLspServerChoice;
begin
  Result := Default(TDpccLspServerChoice);
  Result.Kind := TDpccLspServerKind.BuiltIn;
  if AEffective <> TDpccOperatingMode.Server then
  begin
    Exit;
  end;
  if Trim(AExeName) = '' then
  begin
    // dpcc bleibt benutzbar: Ohne EXE arbeitet der eingebaute Sprachserver.
    Result.ExeMissing := True;
  end
  else
  begin
    Result.Kind := TDpccLspServerKind.Process;
    Result.ExeName := Trim(AExeName);
  end;
end;

{ TDpccLspServerExe }

class function TDpccLspServerExe.CacheRoot(const ACacheVariable, ALocalAppData: string): string;
begin
  Result := Trim(ACacheVariable);
  if (Result = '') and (Trim(ALocalAppData) <> '') then
  begin
    Result := IncludeTrailingPathDelimiter(Trim(ALocalAppData)) + cCacheFolder;
  end;
  Result := ExcludeTrailingPathDelimiter(Result);
end;

class function TDpccLspServerExe.Arguments(const ACacheRoot: string): string;
var
  mRoot: string;
begin
  // Ohne Pfadtrenner am Ende: „\"“ nähme das schließende Anführungszeichen mit.
  mRoot := ExcludeTrailingPathDelimiter(Trim(ACacheRoot));
  if mRoot = '' then
  begin
    Result := '';
  end
  else
  begin
    Result := '--cache-root "' + mRoot + '"';
  end;
end;

class function TDpccLspServerExe.RebuildTarget(const AChoice: TDpccLspServerChoice; const APluginRoot,
  AServerRoot: string): TDpccRebuildTarget;
begin
  Result.OfServerExe := (AChoice.Kind = TDpccLspServerKind.Process) and (Trim(AServerRoot) <> '');
  if Result.OfServerExe then
  begin
    Result.Root := Trim(AServerRoot);
  end
  else
  begin
    Result.Root := APluginRoot;
  end;
end;

class function TDpccLspServerExe.StartLine(const AChoice: TDpccLspServerChoice; APid: Cardinal): string;
begin
  if AChoice.Kind = TDpccLspServerKind.Process then
  begin
    Result := Format('Sprachserver: %s gestartet (PID %d), Ablage %s; Warnungen und Fehler des Servers stehen in ' +
      'seinem eigenen Protokoll unter %s', [cServerExe, APid, cCacheRootText, cLogFolderText]);
  end
  else if AChoice.ExeMissing then
  begin
    Result := 'Sprachserver: eingebaut gestartet, weil ' + cServerExe + ' nicht gefunden wurde';
  end
  else
  begin
    Result := 'Sprachserver: eingebaut gestartet';
  end;
end;

class function TDpccLspServerExe.MissingLine: string;
begin
  Result := 'Betriebsart Server: ' + cServerExe + ' wurde nicht gefunden (im Setup die Komponente „LSP-Server“ ' +
    'wählen); es arbeitet der eingebaute Sprachserver von dpcc';
end;

class function TDpccLspServerExe.VersionLine(const ACheck: TDpccServerVersionCheck): string;
begin
  if ACheck.Matches then
  begin
    Result := '';
  end
  else
  begin
    Result := 'Sprachserver: ' + ACheck.Finding + '; er arbeitet trotzdem. Plugin und Server aus demselben Stand ' +
      'installieren.';
  end;
end;

class function TDpccLspServerExe.Candidates(const APluginFile: string; AIs64BitWindows: Boolean): TArray<string>;
var
  mPluginDir, mParent, mGrand, mConfig, mOutput: string;
  mDevLayout, mSetupLayout: Boolean;
  mBitness, mConfigs: TArray<string>;
  mBits, mItem: string;
begin
  Result := nil;
  mPluginDir := ExcludeTrailingPathDelimiter(ExtractFileDir(Trim(APluginFile)));
  if mPluginDir = '' then
  begin
    Exit;
  end;
  mParent := ExtractFileDir(mPluginDir);
  mGrand := ExtractFileDir(mParent);
  // Entwicklungsbaum: …\Output\Win32\<Konfiguration>\Bpl\<Plugin>.bpl.
  mConfig := ExtractFileName(mParent);
  mOutput := ExtractFileDir(mGrand);
  mDevLayout := SameText(ExtractFileName(mPluginDir), 'Bpl') and SameText(ExtractFileName(mGrand), 'Win32') and
    (mConfig <> '') and (mOutput <> '');
  // Setup: {app}\bpl\d13\<Plugin>.bpl; {app} ist mGrand.
  mSetupLayout := SameText(ExtractFileName(mParent), 'bpl') and (mGrand <> '');
  if AIs64BitWindows then
  begin
    mBitness := ['64', '32'];
  end
  else
  begin
    mBitness := ['32'];
  end;
  mConfigs := [mConfig, 'Debug', 'Release'];
  for mBits in mBitness do
  begin
    if mSetupLayout then
    begin
      AddPath(Result, mGrand + '\server\win' + mBits + '\' + cServerExe);
    end;
    if mDevLayout then
    begin
      for mItem in mConfigs do
      begin
        if mItem <> '' then
        begin
          AddPath(Result, mOutput + '\Win' + mBits + '\' + mItem + '\Bin\' + cServerExe);
        end;
      end;
    end;
  end;
  // Zuletzt neben dem Plugin; welche Bitbreite, entscheidet die Datei selbst.
  AddPath(Result, mPluginDir + '\' + cServerExe);
end;

class function TDpccLspServerExe.Newest(const ACandidates: TArray<string>;
  const AFileTime: TDpccFileTimeFunc): string;
var
  mPath: string;
  mTime, mBest: TDateTime;
begin
  Result := '';
  if not Assigned(AFileTime) then
  begin
    Exit;
  end;
  mBest := 0;
  for mPath in ACandidates do
  begin
    // Nur echt neuer ersetzt: Bei gleicher Zeit bleibt der frühere Ort.
    if AFileTime(mPath, mTime) and ((Result = '') or (mTime > mBest)) then
    begin
      Result := mPath;
      mBest := mTime;
    end;
  end;
end;

class function TDpccLspServerExe.Locate(const APluginFile: string; AIs64BitWindows: Boolean;
  const AFileTime: TDpccFileTimeFunc): string;
begin
  Result := Newest(Candidates(APluginFile, AIs64BitWindows), AFileTime);
end;

class function TDpccLspServerExe.FileTime(const AFileName: string; out ATime: TDateTime): Boolean;
begin
  ATime := 0;
  Result := (AFileName <> '') and FileAge(AFileName, ATime);
end;

class function TDpccLspServerExe.CheckVersion(const AServerVersion, APluginVersion: string): TDpccServerVersionCheck;
begin
  Result := Default(TDpccServerVersionCheck);
  Result.PluginVersion := Trim(APluginVersion);
  Result.ServerVersion := Trim(AServerVersion);
  Result.Matches := (Result.ServerVersion <> '') and SameText(Result.ServerVersion, Result.PluginVersion);
  if Result.Matches then
  begin
    Exit;
  end;
  if Result.ServerVersion = '' then
  begin
    Result.Finding := Format('%s nennt keine Version; das Plugin hat %s', [cServerExe, Result.PluginVersion]);
  end
  else
  begin
    Result.Finding := Format('%s hat Version %s, das Plugin %s', [cServerExe, Result.ServerVersion,
      Result.PluginVersion]);
  end;
end;

class function TDpccLspServerExe.CheckVersion(const AServerVersion: string): TDpccServerVersionCheck;
begin
  Result := CheckVersion(AServerVersion, TDpccVersion.cVersion);
end;

end.
