unit dpcc.IDE.Foundation.ModeReport;

// Der gemessene Satz „wer antwortet“ in der IDE (Auftrag MS, Schritt 3a): Regeln und Texte stehen in
// dpcc.Core.Settings.ModeState; hier nur die Messung und die Ausgabe.
//   - Messen (TakeReading, Measure): gewählte Betriebsart und Betriebsart vom Start aus dem Speicher
//     (TDpccIdeSettings), von der Umleitung Einbau, Zähler und die beiden Prozessnummern (TDpccLspRedirectHook), je
//     Prozess ein Lebenszeichen
//     (Handle öffnen, Wartezeit 0), der gemerkte Stand der Suche nach dpcc.LspServer.exe (kein Dateizugriff) und der
//     Stand des eingebauten Servers über BuiltInProbe (setzt die Anmeldung auf den Manager; liest nur den Zustand der
//     Sitzung). Nichts davon wartet, sucht Dateien oder liest die Registry: Die IDE hängt daran nie.
//   - Ansagen (Check): reiht genau eine Prüfung in den Hauptthread ein (mehrere Anstöße fallen zusammen). Sie misst
//     und gibt den Satz nur aus, wenn er feststeht und sich gegenüber dem zuletzt gezeigten geändert hat
//     (TDpccModeAnnouncer): eine Zeile im Reiter „dpcc“ des Meldungsfensters, derselbe Satz auf Deutsch in dpcc.log,
//     die Zeile mit allen Angaben (TDpccModeState.LogLine) im Diagnoseprotokoll, wenn „Ablauf protokollieren“ an ist.
//     Kein Fenster, kein Kennzeichen in der Liste, kein Zeitgeber, der den Reiter füllt.
//   - Anstöße: das Ende der Anmeldung (Start), jeder Phasenwechsel des eingebauten Servers (Manager, SetPhase), OK im
//     Optionsdialog und die Wahl im Code-Insight-Dialog der IDE (dpcc.IDE.Completion.Register, SettingsChanged), ein
//     geänderter Grund, warum der eingebaute Server nicht startet (Manager, StartAllowed), und Poll.
//   - Poll: Start und Ende von DelphiLSP.exe bzw. dpcc.LspServer.exe sind keine Ereignisse der IDE. Der ohnehin
//     laufende Wächter-Thread (dpcc.IDE.Foundation.Watchdog) vergleicht deshalb etwa einmal je Sekunde im Hintergrund
//     Zähler, Prozessnummern und Lebenszeichen mit dem Stand davor und stößt nur bei einer Änderung Check an. So
//     erscheint auch „beendet“, wenn dpcc.LspServer.exe nach dem Start endet.
// Grenzen der Messung: Die Umleitung kennt nur, was seit ihrem Einbau gestartet wurde, und je Art nur den zuletzt
// gestarteten Prozess.

interface

uses
  System.SysUtils,
  dpcc.Core.Settings.ModeState;

type
  TDpccModeReport = class
  private class var
    FBuiltInProbe: TFunc<TDpccBuiltInReading>;
  public const
    /// <summary>Poll vergleicht in jedem so vielten Takt des Wächter-Threads (50 ms), also etwa einmal je Sekunde.
    /// </summary>
    cPollEveryTicks = 20;
  public
    /// <summary>Rohwerte jetzt messen, ohne Wartezeit und ohne Dateizugriff (Hauptthread).</summary>
    class function TakeReading: TDpccModeReading; static;
    /// <summary>Angaben für den Satz aus einer frischen Messung (Hauptthread).</summary>
    class function Measure: TDpccModeFacts; static;
    /// <summary>Der Satz „wer antwortet“ aus einer frischen Messung, in der Sprache der Oberfläche (Optionsseite;
    /// Hauptthread). '' bei einem Fehler.</summary>
    class function Sentence: string; static;
    /// <summary>Am Ende der Anmeldung: Ansagen freigeben und den ersten Satz einreihen.</summary>
    class procedure Start; static;
    /// <summary>Beim Abmelden: nichts mehr ansagen; BuiltInProbe leeren.</summary>
    class procedure Stop; static;
    /// <summary>Etwas kann sich geändert haben: eine Prüfung in den Hauptthread einreihen (aus jedem Thread; mehrere
    /// Aufrufe vor der Prüfung fallen zusammen). Vor Start und nach Stop nichts.</summary>
    class procedure Check; static;
    /// <summary>Im Wächter-Thread: Zähler, Prozessnummern und Lebenszeichen der Umleitung mit dem Stand davor
    /// vergleichen, bei einer Änderung Check. Fasst weder VCL noch Open Tools API an.</summary>
    class procedure Poll; static;
    /// <summary>Stand des eingebauten Servers (setzt die Anmeldung auf den Manager; nur im Hauptthread gerufen). Ohne
    /// gilt er als nicht angefragt.</summary>
    class property BuiltInProbe: TFunc<TDpccBuiltInReading> read FBuiltInProbe write FBuiltInProbe;
  end;

implementation

uses
  ToolsAPI,
  dpcc.Core.Localization.Language,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Flow,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.LspRedirect,
  dpcc.IDE.CodeInsight.Manager.Paths;

const
  cMessageGroup = 'dpcc';

type
  /// <summary>Was Poll vergleicht: alles, was sich ohne Ereignis der IDE ändert.</summary>
  THookStamp = record
    Redirects: Integer;
    ServerPid: Integer;
    OriginalPid: Integer;
    ServerRunning: Boolean;
    OriginalRunning: Boolean;
    class function Take: THookStamp; static;
    function Same(const AOther: THookStamp): Boolean;
  end;

var
  /// <summary>1 zwischen Start und Stop.</summary>
  Active: Integer;
  /// <summary>1, solange eine Prüfung eingereiht ist.</summary>
  Pending: Integer;
  /// <summary>Zuletzt gezeigter Satz und zuletzt geschriebene Zeile (nur Hauptthread).</summary>
  Announcer: TDpccModeAnnouncer;
  /// <summary>Stand der Umleitung beim letzten Poll (nur Wächter-Thread).</summary>
  LastStamp: THookStamp;

{ THookStamp }

class function THookStamp.Take: THookStamp;
begin
  Result.Redirects := TDpccLspRedirectHook.RedirectCount;
  Result.ServerPid := TDpccLspRedirectHook.ServerPid;
  Result.OriginalPid := TDpccLspRedirectHook.OriginalPid;
  // Ohne Prozessnummer gibt es nichts zu fragen.
  Result.ServerRunning := (Result.ServerPid <> 0) and TDpccLspRedirectHook.ServerRunning;
  Result.OriginalRunning := (Result.OriginalPid <> 0) and TDpccLspRedirectHook.OriginalRunning;
end;

function THookStamp.Same(const AOther: THookStamp): Boolean;
begin
  Result := (Redirects = AOther.Redirects) and (ServerPid = AOther.ServerPid) and
    (OriginalPid = AOther.OriginalPid) and (ServerRunning = AOther.ServerRunning) and
    (OriginalRunning = AOther.OriginalRunning);
end;

/// <summary>Zeile in den Reiter „dpcc“ des Meldungsfensters; nur im Hauptthread.</summary>
procedure ShowLine(const AText: string);
var
  mMessages: IOTAMessageServices;
  mGroup: IOTAMessageGroup;
begin
  if Supports(BorlandIDEServices, IOTAMessageServices, mMessages) then
  begin
    mGroup := mMessages.GetGroup(cMessageGroup);
    if mGroup = nil then
    begin
      mGroup := mMessages.AddMessageGroup(cMessageGroup);
    end;
    mMessages.AddTitleMessage('dpcc: ' + AText, mGroup);
  end;
end;

/// <summary>Die eingereihte Prüfung: messen und ausgeben, was sich geändert hat (Hauptthread).</summary>
procedure Announce;
var
  mFacts: TDpccModeFacts;
  mResult: TDpccModeAnnouncement;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  mFacts := TDpccModeReport.Measure;
  mResult := Announcer.Update(mFacts);
  if (mResult.LogLine <> '') and TDpccFlow.Enabled then
  begin
    // Diagnoseprotokoll: jede Änderung der Angaben, auch die Übergänge.
    TDpccCodeInsightPaths.Append(mResult.LogLine);
  end;
  if mResult.Sentence <> '' then
  begin
    // dpcc.log nie übersetzt; der Reiter in der Sprache der Oberfläche.
    TDpccGuard.Log('Betriebsart: ' + TDpccModeState.Sentence(mFacts, TDpccLanguage.German));
    ShowLine(mResult.Sentence);
  end;
end;

{ TDpccModeReport }

class function TDpccModeReport.TakeReading: TDpccModeReading;
var
  mProbe: TFunc<TDpccBuiltInReading>;
begin
  Result := Default(TDpccModeReading);
  Result.Chosen := TDpccIdeSettings.Current.Mode;
  Result.StartMode := TDpccIdeSettings.StartMode;
  Result.Version := TDpccIdeSettings.IdeVersion;
  Result.HookInstalled := TDpccLspRedirectHook.Installed;
  Result.RedirectCount := TDpccLspRedirectHook.RedirectCount;
  Result.ServerPid := TDpccLspRedirectHook.ServerPid;
  Result.ServerRunning := (Result.ServerPid <> 0) and TDpccLspRedirectHook.ServerRunning;
  Result.OriginalPid := TDpccLspRedirectHook.OriginalPid;
  Result.OriginalRunning := (Result.OriginalPid <> 0) and TDpccLspRedirectHook.OriginalRunning;
  Result.ServerExeFound := TDpccLspRedirectHook.ServerExeFound;
  mProbe := FBuiltInProbe;
  if Assigned(mProbe) then
  begin
    Result.BuiltIn := mProbe();
  end;
end;

class function TDpccModeReport.Measure: TDpccModeFacts;
begin
  Result := TakeReading.Facts;
end;

class function TDpccModeReport.Sentence: string;
begin
  try
    Result := TDpccModeState.Sentence(Measure);
  except
    on E: Exception do
    begin
      TDpccGuard.Log('Betriebsart: Satz nicht gemessen: ' + TDpccGuard.ErrorText(E));
      Result := '';
    end;
  end;
end;

class procedure TDpccModeReport.Start;
begin
  Announcer.Reset;
  AtomicExchange(Pending, 0);
  AtomicExchange(Active, 1);
  Check;
end;

class procedure TDpccModeReport.Stop;
begin
  AtomicExchange(Active, 0);
  FBuiltInProbe := nil;
end;

class procedure TDpccModeReport.Check;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  // Schon eingereiht: Die wartende Prüfung misst ohnehin erst, wenn sie läuft.
  if AtomicExchange(Pending, 1) <> 0 then
  begin
    Exit;
  end;
  try
    TDpccMainThread.ForceQueue(TDpccFeature.Settings,
      procedure
      begin
        AtomicExchange(Pending, 0);
        TDpccGuard.Run(TDpccFeature.Settings,
          procedure
          begin
            Announce;
          end);
      end);
  except
    // Nicht eingereiht (Abbau): Der nächste Anstoß versucht es wieder.
    AtomicExchange(Pending, 0);
  end;
end;

class procedure TDpccModeReport.Poll;
var
  mStamp: THookStamp;
begin
  if AtomicCmpExchange(Active, 0, 0) = 0 then
  begin
    Exit;
  end;
  mStamp := THookStamp.Take;
  if not mStamp.Same(LastStamp) then
  begin
    LastStamp := mStamp;
    Check;
  end;
end;

end.
