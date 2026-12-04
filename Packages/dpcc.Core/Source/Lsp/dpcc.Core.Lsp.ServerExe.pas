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

interface

uses
  System.SysUtils;

type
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
  public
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

{ TDpccLspServerExe }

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
