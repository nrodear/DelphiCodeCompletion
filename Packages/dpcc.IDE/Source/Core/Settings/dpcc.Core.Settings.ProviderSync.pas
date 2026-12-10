unit dpcc.Core.Settings.ProviderSync;

// Abgleich der beiden Stellen in Tools › Optionen, an denen man dpcc ein- und ausschaltet (ohne VCL, ohne Open Tools
// API, getestet):
//   - Stelle 1: das Feld „Code Insight-Manager“ der IDE (Editor › Sprache › Code Insight, Sprache Delphi). Es kennt nur
//     Anbieter: dpcc (dpcc.CodeInsight), Delphi (Sprachserverprotokoll) = DelphiLSP (Borland.CodeInsight.LSP.Pascal)
//     oder einen anderen.
//   - Stelle 2: die Betriebsart auf der Seite „dpcc“ (Aus, Plugin, Server).
// Beide liegen im selben Optionsdialog. Es gilt die zuletzt gemachte Änderung. Seit dem 04.12.2026 arbeitet dpcc in
// Plugin und Server gleich (in Server startet das Plugin dpcc.LspServer.exe selbst), beide brauchen denselben Anbieter:
//   - Stelle 2 → Stelle 1 (ProviderFor): Plugin und Server → dpcc; Aus → war dpcc gewählt, der gemerkte frühere
//     Anbieter (sonst DelphiLSP), sonst bleibt der Anbieter, wie er ist.
//   - Stelle 1 → Stelle 2 (ModeFor): dpcc → die gewählte Betriebsart bleibt, wenn es Plugin oder Server ist, sonst
//     Plugin; jeder andere Anbieter (auch DelphiLSP) → Aus. Das sind die Regeln von ProviderChosen bzw. vom Start
//     (dpcc.Core.Settings.IdeCheck).
// Delphi 12 (APluginKeepsLsp, TDpccIdeCheck.PluginKeepsLsp): In Plugin und Server bleibt DelphiLSP der Anbieter.
//   - ProviderFor: Plugin und Server → DelphiLSP; Aus wie oben. dpcc ist nie ein Ziel.
//   - ModeFor: dpcc → wie oben (die Wahl gilt als Wunsch nach dpcc, der Anbieter geht nach dem Dialog zurück auf
//     DelphiLSP); DelphiLSP lässt Plugin und Server stehen; jeder andere Anbieter (auch DelphiLSP aus Aus) → Aus.
// TDpccProviderSync hält den Stand eines offenen Dialogs: die Betriebsart, die die Seite zeigt, den zuletzt gesehenen
// bzw. gesetzten Anbieter im Feld und ob die Seite noch etwas an das Feld weitergeben muss (Pending). Die IDE-Schicht
// (dpcc.IDE.Settings.ProviderSync) meldet, was das Feld zeigt (Observe) und womit die IDE gerade arbeitet (ACommitted),
// fragt, ob sie das Feld setzen soll (Target), und meldet das Ergebnis (Pushed, Blocked). Mit dem Dialog verschwindet
// der Stand: Abbrechen verwirft so beide Stellen, OK übernimmt beide (die IDE ihr Feld, die Seite ihre Betriebsart).

interface

uses
  dpcc.Core.Settings.OperatingMode;

type
  TDpccProviderSync = class
  public const
    /// <summary>Kennung von dpcc als Code-Insight-Manager (wie TDpccIdeCheck.cDpccId).</summary>
    cDpccId = 'dpcc.CodeInsight';
    /// <summary>Kennung von DelphiLSP (wie TDpccIdeCheck.cDelphiLspId).</summary>
    cDelphiLspId = 'Borland.CodeInsight.LSP.Pascal';
  private
    FMode: TDpccOperatingMode;
    FRemembered: string;
    FSeen: Boolean;
    FLast: string;
    FPending: Boolean;
    FBlocked: Boolean;
    FWasLive: Boolean;
    FKeepsLsp: Boolean;
    /// <summary>Wahl an Stelle 1 auf die Seite übernehmen; True, wenn sich die Betriebsart dadurch ändert.</summary>
    function Pull(const AField: string): Boolean;
  public
    /// <summary>Anbieter für Stelle 1, wenn an Stelle 2 AMode gewählt ist; ACurrent = was Stelle 1 jetzt zeigt,
    /// ARemembered = gemerkter Anbieter von vor dpcc ('' = keiner). Gleich ACurrent heißt: nichts zu ändern.
    /// APluginKeepsLsp: Delphi 12, Plugin ohne Managerwechsel (siehe Kopf).</summary>
    class function ProviderFor(AMode: TDpccOperatingMode; const ACurrent, ARemembered: string;
      APluginKeepsLsp: Boolean = False): string; static;
    /// <summary>Betriebsart für Stelle 2, wenn an Stelle 1 AProvider gewählt wird, während AMode gilt.</summary>
    class function ModeFor(const AProvider: string; AMode: TDpccOperatingMode;
      APluginKeepsLsp: Boolean = False): TDpccOperatingMode; static;
    /// <summary>Stimmen beide Stellen überein (AProvider an Stelle 1, AMode an Stelle 2)?</summary>
    class function Matches(AMode: TDpccOperatingMode; const AProvider: string;
      APluginKeepsLsp: Boolean = False): Boolean; static;
    class function IsDpcc(const AProvider: string): Boolean; static;
    /// <summary>AMode: Betriebsart, mit der die Seite öffnet; ARemembered: gemerkter Anbieter von vor dpcc;
    /// APluginKeepsLsp: Delphi 12, Plugin ohne Managerwechsel (gilt für alle Regeln dieses Dialogs).</summary>
    constructor Create(AMode: TDpccOperatingMode; const ARemembered: string; APluginKeepsLsp: Boolean = False);
    /// <summary>Der Nutzer hat an Stelle 2 AMode gewählt: Das Feld soll folgen (Pending).</summary>
    procedure PageChanged(AMode: TDpccOperatingMode);
    /// <summary>Stelle 1 zeigt AField (Sprache Delphi), die IDE arbeitet mit ACommitted; ALive = das Feld ist zu sehen
    /// (nur dann kann der Nutzer es ändern). Beim ersten Blick: Weicht das Feld schon von ACommitted ab, hat der Nutzer
    /// es in diesem Dialog geändert (gilt); sonst gilt die Seite, und passt das Feld nicht, wird es gesetzt. Danach zählt
    /// eine Änderung des Felds nur als Wahl an Stelle 1, wenn es jetzt und beim vorigen Blick zu sehen war; sonst hat
    /// die IDE es neu geladen (beim Anzeigen der Seite bzw. beim Wechsel der Sprache), und passt es nicht, wird es
    /// erneut gesetzt. True, wenn die Seite eine andere Betriebsart zeigen muss (Mode).</summary>
    function Observe(const AField, ACommitted: string; ALive: Boolean = True): Boolean;
    /// <summary>Soll das Feld gesetzt werden (AField = was es zeigt)? Dann AProvider = Ziel.</summary>
    function Target(const AField: string; out AProvider: string): Boolean;
    /// <summary>Das Feld zeigt jetzt AProvider (von dpcc gesetzt).</summary>
    procedure Pushed(const AProvider: string);
    /// <summary>Das Feld durfte nicht gesetzt werden (etwa Delphi 12 ohne Projekt): Es bleibt, die Seite gilt beim OK
    /// wie bisher allein über die Registry (wirkt nach dem Neustart).</summary>
    procedure Block;
    /// <summary>Betriebsart, die die Seite zeigen soll.</summary>
    property Mode: TDpccOperatingMode read FMode;
    /// <summary>Die Seite muss noch etwas an das Feld weitergeben.</summary>
    property Pending: Boolean read FPending;
    /// <summary>Das Feld durfte zuletzt nicht gesetzt werden (Block).</summary>
    property Blocked: Boolean read FBlocked;
    /// <summary>Feld schon einmal gesehen.</summary>
    property Seen: Boolean read FSeen;
    /// <summary>Delphi 12: Plugin ohne Managerwechsel.</summary>
    property KeepsLsp: Boolean read FKeepsLsp;
  end;

implementation

uses
  System.SysUtils;

{ TDpccProviderSync }

class function TDpccProviderSync.IsDpcc(const AProvider: string): Boolean;
begin
  Result := SameText(Trim(AProvider), cDpccId);
end;

class function TDpccProviderSync.ProviderFor(AMode: TDpccOperatingMode; const ACurrent, ARemembered: string;
  APluginKeepsLsp: Boolean): string;
begin
  case AMode of
    TDpccOperatingMode.Plugin, TDpccOperatingMode.Server:
      if APluginKeepsLsp then
      begin
        // Delphi 12: Der Anbieter bleibt DelphiLSP, dpcc zeigt seine Fenster daneben.
        Result := cDelphiLspId;
      end
      else
      begin
        Result := cDpccId;
      end;
  else
    // Aus: nur dpcc selbst muss weichen, zurück auf den Anbieter von vorher (wie Aus mit OK).
    if IsDpcc(ACurrent) then
    begin
      Result := Trim(ARemembered);
      if (Result = '') or IsDpcc(Result) then
      begin
        Result := cDelphiLspId;
      end;
    end
    else
    begin
      Result := ACurrent;
    end;
  end;
end;

class function TDpccProviderSync.ModeFor(const AProvider: string; AMode: TDpccOperatingMode;
  APluginKeepsLsp: Boolean): TDpccOperatingMode;
begin
  if IsDpcc(AProvider) then
  begin
    // dpcc bedient Plugin und Server: Eine gewählte Betriebsart Server bleibt.
    if AMode = TDpccOperatingMode.Server then
    begin
      Result := TDpccOperatingMode.Server;
    end
    else
    begin
      Result := TDpccOperatingMode.Plugin;
    end;
  end
  else if APluginKeepsLsp and TDpccOperatingModes.Works(AMode) and SameText(Trim(AProvider), cDelphiLspId) then
  begin
    // Delphi 12: DelphiLSP ist in den Betriebsarten Plugin und Server der Anbieter, kein Grund für Aus.
    Result := AMode;
  end
  else
  begin
    Result := TDpccOperatingMode.Off;
  end;
end;

class function TDpccProviderSync.Matches(AMode: TDpccOperatingMode; const AProvider: string;
  APluginKeepsLsp: Boolean): Boolean;
begin
  Result := SameText(Trim(ProviderFor(AMode, AProvider, '', APluginKeepsLsp)), Trim(AProvider));
end;

constructor TDpccProviderSync.Create(AMode: TDpccOperatingMode; const ARemembered: string; APluginKeepsLsp: Boolean);
begin
  inherited Create;
  FMode := AMode;
  FRemembered := Trim(ARemembered);
  FKeepsLsp := APluginKeepsLsp;
end;

procedure TDpccProviderSync.PageChanged(AMode: TDpccOperatingMode);
begin
  FMode := AMode;
  FPending := True;
  FBlocked := False;
end;

function TDpccProviderSync.Pull(const AField: string): Boolean;
var
  mMode: TDpccOperatingMode;
begin
  FPending := False;
  FBlocked := False;
  mMode := ModeFor(AField, FMode, FKeepsLsp);
  Result := mMode <> FMode;
  FMode := mMode;
end;

function TDpccProviderSync.Observe(const AField, ACommitted: string; ALive: Boolean): Boolean;
var
  mWasLive: Boolean;
begin
  Result := False;
  mWasLive := FWasLive;
  FWasLive := ALive;
  if not FSeen then
  begin
    FSeen := True;
    FLast := Trim(AField);
    if not SameText(FLast, Trim(ACommitted)) then
    begin
      // Vor dem ersten Blick in diesem Dialog geändert: Das war der Nutzer an Stelle 1 (zuletzt geändert).
      Result := Pull(FLast);
    end
    else if not Matches(FMode, FLast, FKeepsLsp) then
    begin
      // Das Feld zeigt, womit die IDE arbeitet, die Seite etwas anderes (etwa nach einem Wechsel, der noch auf den
      // Neustart wartet): Es gilt die Seite.
      FPending := True;
    end;
  end
  else if not SameText(Trim(AField), FLast) then
  begin
    FLast := Trim(AField);
    if ALive and mWasLive then
    begin
      // Am sichtbaren Feld geändert: die Wahl des Nutzers an Stelle 1.
      Result := Pull(FLast);
    end
    else if not Matches(FMode, FLast, FKeepsLsp) then
    begin
      // Von der IDE neu geladen (die Seite der IDE lädt ihre Werte beim Anzeigen, gemessen in Delphi 13): Es gilt
      // weiter die zuletzt gemachte Änderung, also wieder setzen.
      FPending := True;
    end;
  end;
end;

function TDpccProviderSync.Target(const AField: string; out AProvider: string): Boolean;
begin
  AProvider := '';
  if not FPending then
  begin
    Exit(False);
  end;
  AProvider := ProviderFor(FMode, AField, FRemembered, FKeepsLsp);
  Result := not SameText(Trim(AProvider), Trim(AField));
  if not Result then
  begin
    FPending := False;
  end;
end;

procedure TDpccProviderSync.Pushed(const AProvider: string);
begin
  FLast := Trim(AProvider);
  FSeen := True;
  FPending := False;
  FBlocked := False;
end;

procedure TDpccProviderSync.Block;
begin
  FPending := False;
  FBlocked := True;
end;

end.
