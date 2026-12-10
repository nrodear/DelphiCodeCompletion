unit Shell.Platform;

// Plattformadapter des Servers an einer Stelle (#1109): die Units aus
// dpcc.Windows. Die übrigen Shell-Units binden nur diese Unit ein und kennen
// keine Plattform; was es nur unter Windows gibt, kapselt TShellPlatform.
// Konsolen-Streams, den Wächter des Editor-Prozesses und unter Windows die Stacktraces (TStackTrace.Install) brauchte
// nur der eigene Server-Prozess; sie entfallen seit S1. Im IDE-Prozess liefert Exception.StackTrace, was die IDE
// selbst eingerichtet hat.

interface

uses
  System.SysUtils,
  dpcc.Common.Logging.Contract,
  dpcc.Windows.Documents.FileWatcher,
  dpcc.Windows.Projects.DelphiInstallation,
  dpcc.Windows.Diagnostics.DebugOutput,
  dpcc.Windows.Diagnostics.ProcessInfo;

type
  TFileWatcherChanged = dpcc.Windows.Documents.FileWatcher.TFileWatcherChanged;
  TFileWatcher = dpcc.Windows.Documents.FileWatcher.TFileWatcher;
  TDelphiInstallation = dpcc.Windows.Projects.DelphiInstallation.TDelphiInstallation;
  TDebugOutput = dpcc.Windows.Diagnostics.DebugOutput.TDebugOutput;
  TProcessInfo = dpcc.Windows.Diagnostics.ProcessInfo.TProcessInfo;
  TProcessMemory = dpcc.Windows.Diagnostics.ProcessInfo.TProcessMemory;

  TShellPlatform = record
  public
    /// <summary>Pfad in der Schreibweise des Dateisystems (echte Groß- und Kleinschreibung, langer Name);
    /// unverändert, wenn es ihn nicht gibt.</summary>
    class function CanonicalizePath(const APath: string): string; static;
    /// <summary>Nummer des eigenen Prozesses.</summary>
    class function CurrentProcessId: Cardinal; static;
    /// <summary>Schutz, den Windows braucht: die Schutzseite nach einem Stapelüberlauf (#1094) und Lesen
    /// mit FILE_SHARE_DELETE.</summary>
    class procedure InstallGuards; static;
    /// <summary>Nimmt InstallGuards zurück (In-Process-Modus, Schritt 2b: beim Beenden des Servers im IDE-Prozess).
    /// Beide Haken wirken nur auf dpcc.Common (TStackGuard.Restore, TFileEncoding.Reader), nicht auf die RTL.
    /// </summary>
    class procedure UninstallGuards; static;
    /// <summary>Senke für Debug-Ausgaben an den Debugger (OutputDebugString).</summary>
    class function DebugLogSink: ILogSink; static;
    /// <summary>Aufrufkette der Exception AError bis zum raise.</summary>
    class function StackTraceOf(AError: Exception): string; static;
    // Prozessläufer für git und svn (CreateVcsRunner) seit Schritt 2b in Shell.Platform.Vcs: Er zieht Units des
    // Plugins (dpcc.Core.VersionControl.*), die nicht ins Package dpcc.Server gehören.
  end;

implementation

uses
  Winapi.Windows,
  dpcc.Windows.Documents.PathCanonicalizer,
  dpcc.Windows.Documents.SharedRead,
  dpcc.Windows.Diagnostics.StackGuard,
  dpcc.Windows.Diagnostics.Adapters.DebugOutputSink;

{ TShellPlatform }

class function TShellPlatform.CanonicalizePath(const APath: string): string;
begin
  Result := TWindowsPathCanonicalizer.Canonicalize(APath);
end;

class function TShellPlatform.CurrentProcessId: Cardinal;
begin
  Result := GetCurrentProcessId;
end;

class procedure TShellPlatform.InstallGuards;
begin
  // Ohne neue Schutzseite beendet Windows den Prozess beim nächsten Überlauf (#1094).
  TWindowsStackGuard.Install;
  // Lesen teilt auch Löschen, damit Plugin und zweiter Server Dateien atomar ersetzen können.
  TWindowsSharedRead.Install;
end;

class procedure TShellPlatform.UninstallGuards;
begin
  TWindowsSharedRead.Uninstall;
  TWindowsStackGuard.Uninstall;
end;

class function TShellPlatform.DebugLogSink: ILogSink;
begin
  Result := TDebugOutputLogSink.Create;
end;

class function TShellPlatform.StackTraceOf(AError: Exception): string;
begin
  Result := AError.StackTrace;
end;

end.
