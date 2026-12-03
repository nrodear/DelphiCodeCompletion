unit dpcc.Core.Settings.ModeState.Tests;

// Tests für den Stand der Betriebsart in der laufenden Sitzung (Auftrag MS, Schritt 1, dpcc.Core.Settings.ModeState),
// ohne IDE, Registry und Prozesse: wirksame Betriebsart je Version (Delphi 12 bis zum Neustart die vom Start, Delphi 13
// die gewählte), wer antwortet, Fall und IST-Satz als Tabelle mit allen Fällen (auch Fehlerfälle), Hinweiszeile zum
// Wechsel, alle Kombinationen der Angaben in beiden Sprachen (genau ein Satz, nennt die Wahl), Texttabelle und
// Protokollzeile. Seit Schritt 2: die Zeile nach einer geänderten Wahl (ChoiceHint, auch zurück auf die Betriebsart vom
// Start) und die Betriebsart, nach der die Umleitung entscheidet (RedirectMode).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccModeStateTests = class
  public
    /// <summary>Wirksame Betriebsart für alle gewählten und Start-Betriebsarten: unter Delphi 12 (auch mit Profil oder
    /// als Basisschlüssel) immer die vom Start, unter Delphi 13, neueren und unbekannten Versionen die gewählte;
    /// „Wechsel steht aus“ genau bei Abweichung.</summary>
    [Test]
    procedure EffectiveModePerVersion;
    /// <summary>Wer antwortet: umgeleiteter Prozess vor eingebautem Server vor DelphiLSP, sonst niemand; eingebauter
    /// Server mit lebendem DelphiLSP daneben.</summary>
    [Test]
    procedure ResponderOrder;
    /// <summary>Tabelle aller Fälle (Delphi 12 und 13, alle Betriebsarten, Fehlerfälle): Fall und deutscher Satz.
    /// </summary>
    [Test]
    procedure SituationTable;
    /// <summary>Dieselben Fälle auf Englisch, stichprobenartig wörtlich.</summary>
    [Test]
    procedure EnglishSentences;
    /// <summary>Alle Kombinationen der Angaben in beiden Sprachen: genau ein Satz, beginnt mit der Wahl, keine
    /// Platzhalter übrig; Neustart-Fall genau unter Delphi 12 bei Abweichung; ein lebender umgeleiteter Prozess wird
    /// immer genannt.</summary>
    [Test]
    procedure AllCombinationsGiveOneSentence;
    /// <summary>Hinweiszeile zum Wechsel nur unter Delphi 12 bei ausstehendem Wechsel, wörtlich in beiden Sprachen;
    /// sonst leer.</summary>
    [Test]
    procedure SwitchHintOnlyWhenPending;
    /// <summary>Zeile nach einer geänderten Wahl: unter Delphi 12 bei ausstehendem Wechsel die Hinweiszeile, zurück
    /// auf die Betriebsart vom Start „kein Wechsel mehr ausstehend“ (wörtlich in beiden Sprachen); ohne geänderte Wahl
    /// und unter Delphi 13 leer. Alle sechs Wechsel und ihre Rückwege.</summary>
    [Test]
    procedure ChoiceHintAfterChangedChoice;
    /// <summary>Betriebsart der Umleitung: unter Delphi 12 immer die vom Start (weder die gespeicherte noch die der
    /// offenen Seite), unter Delphi 13 die der offenen Seite, ohne sie die gespeicherte.</summary>
    [Test]
    procedure RedirectModePerVersion;
    /// <summary>Texttabelle angemeldet: gleich lang, kein leerer Text, gleiche Platzhalter in beiden Sprachen.
    /// </summary>
    [Test]
    procedure TextTableComplete;
    /// <summary>Protokollzeile nennt alle Angaben und den Fall und ist nie übersetzt.</summary>
    [Test]
    procedure LogLineIsUntranslated;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Core.Localization.Language,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ModeState;

type
  /// <summary>Eine Zeile der Falltabelle: Angaben, erwarteter Fall und Satz (deutsch).</summary>
  TModeCase = record
    Name: string;
    Version: string;
    Chosen: TDpccOperatingMode;
    Start: TDpccOperatingMode;
    Hook: Boolean;
    ExeFound: Boolean;
    Redirects: Integer;
    RedirectedAlive: Boolean;
    RedirectedPid: Integer;
    OriginalStarted: Boolean;
    OriginalAlive: Boolean;
    BuiltIn: TDpccBuiltInServerState;
    Expected: TDpccModeSituation;
    Text: string;
  end;

const
  cCases: array[0..31] of TModeCase = (
    // Delphi 13, Server
    (Name: 'D13 Server läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Server; Start: TDpccOperatingMode.Server;
     Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True; RedirectedPid: 1234; OriginalStarted: False;
     OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked; Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234).'),
    (Name: 'D13 Server, DelphiLSP läuft noch'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Off; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False; RedirectedPid: 0;
     OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.ProjectGroup;
     Text: 'Server gewählt; es antwortet noch DelphiLSP von Embarcadero, bis die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Server, EXE fehlt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: False; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Server, EXE fehlt, kein Projekt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: False; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Server, Hook fehlt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: False; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.RedirectMissing;
     Text: 'Server gewählt; die Umleitung von dpcc ist nicht eingebaut, deshalb antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Server, umgeleiteter Prozess beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: False;
     RedirectedPid: 1234; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.Ended;
     Text: 'Server gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 1234) beendet ist; er startet ' +
       'wieder, wenn die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Server, noch kein Projekt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.FirstProject;
     Text: 'Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.'),
    (Name: 'D13 Server, DelphiLSP beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.Ended;
     Text: 'Server gewählt; es antwortet niemand mehr, weil DelphiLSP von Embarcadero beendet ist; ' +
       'dpcc.LspServer.exe startet, wenn die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Server, eingebauter Server noch da'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Running;
     Expected: TDpccModeSituation.BuiltInLeft;
     Text: 'Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc ihn beendet.'),
    (Name: 'D13 Server läuft, ohne PID'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe.'),
    // Delphi 13, Plugin
    (Name: 'D13 Plugin läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin; Start: TDpccOperatingMode.Plugin;
     Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False; RedirectedPid: 0; OriginalStarted: False;
     OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.'),
    (Name: 'D13 Plugin, noch nicht angefragt'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.FirstRequest;
     Text: 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet mit der ersten ' +
       'Anfrage im Editor.'),
    (Name: 'D13 Plugin startet'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Starting;
     Expected: TDpccModeSituation.BuiltInStarting;
     Text: 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet gerade.'),
    (Name: 'D13 Server → Plugin, Prozess läuft noch'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True;
     RedirectedPid: 4321; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.ProjectGroup;
     Text: 'Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4321), bis die Projektgruppe neu geöffnet ' +
       'wird.'),
    (Name: 'D13 Plugin gesperrt'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.BuiltInBlocked;
     Text: 'Plugin gewählt; es antwortet niemand, weil der eingebaute Sprachserver von dpcc gesperrt ist.'),
    // Delphi 13, Aus
    (Name: 'D13 Aus, DelphiLSP läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Off;
     Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False; RedirectedPid: 0; OriginalStarted: True;
     OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.NotRequested; Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; es antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Server → Aus, Prozess läuft noch'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True;
     RedirectedPid: 1234; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.ProjectGroup;
     Text: 'Aus gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234), bis die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Aus, noch kein Projekt'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Off; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.FirstProject;
     Text: 'Aus gewählt; es antwortet noch niemand, DelphiLSP von Embarcadero startet mit dem ersten Projekt.'),
    (Name: 'D13 Aus, DelphiLSP beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Off; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.Ended;
     Text: 'Aus gewählt; es antwortet niemand mehr, weil DelphiLSP von Embarcadero beendet ist; er startet wieder, ' +
       'wenn die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Aus, Hook fehlt'; Version: '37.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Off;
     Hook: False; ExeFound: True; Redirects: 0; RedirectedAlive: False; RedirectedPid: 0; OriginalStarted: False;
     OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.NotRequested; Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; es antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Aus, umgeleiteter Prozess beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: False;
     RedirectedPid: 1234; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.Ended;
     Text: 'Aus gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 1234) beendet ist; DelphiLSP von ' +
       'Embarcadero startet, wenn die Projektgruppe neu geöffnet wird.'),
    (Name: 'D13 Plugin → Aus, eingebauter Server noch da'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Starting;
     Expected: TDpccModeSituation.BuiltInLeft;
     Text: 'Aus gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc ihn beendet.'),
    // Delphi 12
    (Name: 'D12 Plugin läuft neben DelphiLSP'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.Running;
     Expected: TDpccModeSituation.Matches;
     Text: 'Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero).'),
    (Name: 'D12 Plugin, noch nicht angefragt'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.FirstRequest;
     Text: 'Plugin gewählt; es antwortet noch DelphiLSP von Embarcadero, der eingebaute Sprachserver von dpcc ' +
       'startet mit der ersten Anfrage im Editor.'),
    (Name: 'D12 Server → Plugin'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True;
     RedirectedPid: 1234; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234), die Wahl gilt nach dem Neustart von ' +
       'Delphi 12.'),
    (Name: 'D12 Plugin → Server'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.Running;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc (daneben DelphiLSP von ' +
       'Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.'),
    (Name: 'D12 Server → Aus'; Version: '23.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Server;
     Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True; RedirectedPid: 1234; OriginalStarted: False;
     OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked; Expected: TDpccModeSituation.RestartPending;
     Text: 'Aus gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234), die Wahl gilt nach dem Neustart von ' +
       'Delphi 12.'),
    (Name: 'D12 Aus → Server'; Version: '23.0'; Chosen: TDpccOperatingMode.Server; Start: TDpccOperatingMode.Off;
     Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False; RedirectedPid: 0; OriginalStarted: True;
     OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.NotRequested;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Server gewählt; es antwortet noch DelphiLSP von Embarcadero, die Wahl gilt nach dem Neustart von ' +
       'Delphi 12.'),
    (Name: 'D12 Aus → Plugin, noch kein Projekt'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Off; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Plugin gewählt; es antwortet noch niemand, die Wahl gilt nach dem Neustart von Delphi 12.'),
    (Name: 'D12 Server läuft'; Version: '23.0'; Chosen: TDpccOperatingMode.Server; Start: TDpccOperatingMode.Server;
     Hook: True; ExeFound: True; Redirects: 1; RedirectedAlive: True; RedirectedPid: 77; OriginalStarted: False;
     OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Blocked; Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe (PID 77).'),
    (Name: 'D12 Server mit Profil, EXE fehlt'; Version: 'dpccSwitchTest 23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; Hook: True; ExeFound: False; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: True; OriginalAlive: True; BuiltIn: TDpccBuiltInServerState.Blocked;
     Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D12 mit Profil, Plugin → Server'; Version: 'dpccSwitchTest 23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Plugin; Hook: True; ExeFound: True; Redirects: 0; RedirectedAlive: False;
     RedirectedPid: 0; OriginalStarted: False; OriginalAlive: False; BuiltIn: TDpccBuiltInServerState.Running;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, die Wahl gilt nach dem Neustart ' +
       'von Delphi 12.'));

function FactsOf(const ACase: TModeCase): TDpccModeFacts;
begin
  Result := TDpccModeFacts.ForSession(ACase.Chosen, ACase.Start, ACase.Version);
  Result.HookInstalled := ACase.Hook;
  Result.ServerExeFound := ACase.ExeFound;
  Result.RedirectCount := ACase.Redirects;
  Result.RedirectedAlive := ACase.RedirectedAlive;
  Result.RedirectedPid := ACase.RedirectedPid;
  Result.OriginalStarted := ACase.OriginalStarted;
  Result.OriginalAlive := ACase.OriginalAlive;
  Result.BuiltIn := ACase.BuiltIn;
end;

function CaseByName(const AName: string): TModeCase;
var
  mCase: TModeCase;
begin
  for mCase in cCases do
  begin
    if mCase.Name = AName then
    begin
      Exit(mCase);
    end;
  end;
  raise Exception.Create('Fall fehlt: ' + AName);
end;

/// <summary>Folge der Platzhalter (%s, %d …) eines Texts.</summary>
function Placeholders(const AText: string): string;
var
  mIndex: Integer;
begin
  Result := '';
  mIndex := 1;
  while mIndex < Length(AText) do
  begin
    if AText[mIndex] = '%' then
    begin
      Result := Result + AText[mIndex + 1];
      Inc(mIndex);
    end;
    Inc(mIndex);
  end;
end;

{ TDpccModeStateTests }

procedure TDpccModeStateTests.EffectiveModePerVersion;
var
  mChosen, mStart, mExpected: TDpccOperatingMode;
  mVersion, mName: string;
  mRestart: Boolean;
begin
  for mVersion in ['23.0', 'dpccSwitchTest 23.0', 'Software\Embarcadero\BDS\23.0', ' 23.0 ', '37.0',
    'dpccSwitchTest 37.0', '38.0', '22.0', '', 'unbekannt'] do
  begin
    mRestart := (mVersion = '23.0') or (mVersion = 'dpccSwitchTest 23.0') or
      (mVersion = 'Software\Embarcadero\BDS\23.0') or (mVersion = ' 23.0 ');
    Assert.AreEqual(mRestart, TDpccModeState.SwitchNeedsRestart(mVersion), 'Neustart nötig: ' + mVersion);
    for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      begin
        mName := Format('%s: gewählt %s, Start %s', [mVersion, TDpccOperatingModes.LogName(mChosen),
          TDpccOperatingModes.LogName(mStart)]);
        if mRestart then
        begin
          mExpected := mStart;
        end
        else
        begin
          mExpected := mChosen;
        end;
        Assert.AreEqual(Ord(mExpected), Ord(TDpccModeState.EffectiveMode(mChosen, mStart, mVersion)), mName);
        Assert.AreEqual(mRestart and (mChosen <> mStart), TDpccModeState.SwitchPending(mChosen, mStart, mVersion),
          mName + ' aussteht');
        Assert.AreEqual(Ord(mExpected), Ord(TDpccModeFacts.ForSession(mChosen, mStart, mVersion).Effective),
          mName + ' ForSession');
      end;
    end;
  end;
  Assert.AreEqual(23, TDpccModeState.MajorVersion('dpccSwitchTest 23.0'), 'Profil');
  Assert.AreEqual(37, TDpccModeState.MajorVersion('Software\Embarcadero\BDS\37.0'), 'Basisschlüssel');
  Assert.AreEqual(0, TDpccModeState.MajorVersion(''), 'leer');
  Assert.AreEqual('Delphi 12', TDpccModeState.DelphiName('23.0'));
  Assert.AreEqual('Delphi 13', TDpccModeState.DelphiName('dpccSwitchTest 37.0'));
  Assert.AreEqual('Delphi', TDpccModeState.DelphiName('38.0'));
end;

procedure TDpccModeStateTests.ResponderOrder;
var
  mFacts: TDpccModeFacts;
begin
  mFacts := TDpccModeFacts.ForSession(TDpccOperatingMode.Server, TDpccOperatingMode.Server, '37.0');
  Assert.AreEqual(Ord(TDpccModeResponder.Nobody), Ord(TDpccModeState.Responder(mFacts)), 'nichts gemessen');
  mFacts.OriginalStarted := True;
  Assert.AreEqual(Ord(TDpccModeResponder.Nobody), Ord(TDpccModeState.Responder(mFacts)), 'nur gestartet');
  mFacts.OriginalAlive := True;
  Assert.AreEqual(Ord(TDpccModeResponder.DelphiLsp), Ord(TDpccModeState.Responder(mFacts)), 'DelphiLSP lebt');
  mFacts.BuiltIn := TDpccBuiltInServerState.Starting;
  Assert.AreEqual(Ord(TDpccModeResponder.DelphiLsp), Ord(TDpccModeState.Responder(mFacts)), 'startet zählt nicht');
  mFacts.BuiltIn := TDpccBuiltInServerState.Running;
  Assert.AreEqual(Ord(TDpccModeResponder.BuiltInBesideLsp), Ord(TDpccModeState.Responder(mFacts)), 'daneben');
  mFacts.OriginalAlive := False;
  Assert.AreEqual(Ord(TDpccModeResponder.BuiltIn), Ord(TDpccModeState.Responder(mFacts)), 'eingebaut allein');
  mFacts.RedirectedAlive := True;
  Assert.AreEqual(Ord(TDpccModeResponder.LspServer), Ord(TDpccModeState.Responder(mFacts)), 'Umleitung zuerst');
end;

procedure TDpccModeStateTests.SituationTable;
var
  mCase: TModeCase;
  mFacts: TDpccModeFacts;
begin
  for mCase in cCases do
  begin
    mFacts := FactsOf(mCase);
    Assert.AreEqual(Ord(mCase.Expected), Ord(TDpccModeState.Situation(mFacts)), mCase.Name + ': Fall');
    Assert.AreEqual(mCase.Text, TDpccModeState.Sentence(mFacts, TDpccLanguage.German), mCase.Name);
  end;
end;

procedure TDpccModeStateTests.EnglishSentences;

  procedure Check(const AName, AExpected: string);
  begin
    Assert.AreEqual(AExpected, TDpccModeState.Sentence(FactsOf(CaseByName(AName)), TDpccLanguage.English), AName);
  end;

begin
  Check('D13 Server läuft', 'Server selected; dpcc.LspServer.exe (PID 1234) answers.');
  Check('D13 Server, DelphiLSP läuft noch',
    'Server selected; for now DelphiLSP from Embarcadero answers, until the project group is reopened.');
  Check('D13 Server, EXE fehlt',
    'Server selected; dpcc.LspServer.exe was not found, so DelphiLSP from Embarcadero answers.');
  Check('D13 Server, noch kein Projekt',
    'Server selected; for now nobody answers, dpcc.LspServer.exe starts with the first project.');
  Check('D13 Server, umgeleiteter Prozess beendet', 'Server selected; nobody answers any more because ' +
    'dpcc.LspServer.exe (PID 1234) has ended; it starts again when the project group is reopened.');
  Check('D13 Aus, DelphiLSP läuft', 'Off selected; DelphiLSP from Embarcadero answers.');
  Check('D12 Server → Plugin', 'Plugin selected; for now dpcc.LspServer.exe (PID 1234) answers, the choice takes ' +
    'effect after restarting Delphi 12.');
  Check('D12 Plugin läuft neben DelphiLSP', 'Plugin selected; the built-in language server of dpcc (alongside ' +
    'DelphiLSP from Embarcadero) answers.');
end;

procedure TDpccModeStateTests.AllCombinationsGiveOneSentence;
var
  mVersion: string;
  mChosen, mStart: TDpccOperatingMode;
  mHook, mExe, mAlive, mOrigStarted, mOrigAlive: Boolean;
  mRedirects: Integer;
  mBuiltIn: TDpccBuiltInServerState;
  mLanguage: TDpccLanguage;
  mFacts: TDpccModeFacts;
  mSituation: TDpccModeSituation;
  mText, mStartText, mName: string;
  mCount: Integer;
begin
  mCount := 0;
  for mVersion in ['23.0', '37.0'] do
    for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mHook := False to True do
          for mExe := False to True do
            for mRedirects := 0 to 1 do
              for mAlive := False to True do
                for mOrigStarted := False to True do
                  for mOrigAlive := False to True do
                    for mBuiltIn := Low(TDpccBuiltInServerState) to High(TDpccBuiltInServerState) do
                    begin
                      mFacts := TDpccModeFacts.ForSession(mChosen, mStart, mVersion);
                      mFacts.HookInstalled := mHook;
                      mFacts.ServerExeFound := mExe;
                      mFacts.RedirectCount := mRedirects;
                      mFacts.RedirectedAlive := mAlive;
                      if mRedirects > 0 then
                      begin
                        mFacts.RedirectedPid := 1234;
                      end;
                      mFacts.OriginalStarted := mOrigStarted;
                      mFacts.OriginalAlive := mOrigAlive;
                      mFacts.BuiltIn := mBuiltIn;
                      mSituation := TDpccModeState.Situation(mFacts);
                      mName := TDpccModeState.LogLine(mFacts);
                      if (mSituation = TDpccModeSituation.RestartPending) <>
                        ((mVersion = '23.0') and (mChosen <> mStart)) then
                      begin
                        Assert.Fail('Neustart-Fall falsch: ' + mName);
                      end;
                      for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
                      begin
                        Inc(mCount);
                        mText := TDpccModeState.Sentence(mFacts, mLanguage);
                        if mLanguage = TDpccLanguage.German then
                        begin
                          mStartText := TDpccModeState.ModeName(mChosen, mLanguage) + ' gewählt; ';
                        end
                        else
                        begin
                          mStartText := TDpccModeState.ModeName(mChosen, mLanguage) + ' selected; ';
                        end;
                        if not StartsStr(mStartText, mText) then
                        begin
                          Assert.Fail('beginnt nicht mit der Wahl: ' + mText + ' | ' + mName);
                        end;
                        if not EndsStr('.', mText) or ContainsStr(mText, '. ') or ContainsStr(mText, '%') then
                        begin
                          Assert.Fail('nicht genau ein Satz: ' + mText + ' | ' + mName);
                        end;
                        if mAlive and not ContainsStr(mText, 'dpcc.LspServer.exe') then
                        begin
                          Assert.Fail('umgeleiteter Prozess nicht genannt: ' + mText + ' | ' + mName);
                        end;
                        if (mSituation = TDpccModeSituation.RestartPending) and
                          not ContainsStr(mText, 'Delphi 12.') then
                        begin
                          Assert.Fail('Neustart nicht genannt: ' + mText + ' | ' + mName);
                        end;
                        if (mSituation <> TDpccModeSituation.RestartPending) and ContainsStr(mText, 'Delphi 12') then
                        begin
                          Assert.Fail('Neustart ohne Abweichung: ' + mText + ' | ' + mName);
                        end;
                      end;
                    end;
  Assert.AreEqual(2 * 9 * 2 * 2 * 2 * 2 * 2 * 2 * 4 * 2, mCount, 'alle Kombinationen');
end;

procedure TDpccModeStateTests.SwitchHintOnlyWhenPending;
var
  mVersion: string;
  mChosen, mStart: TDpccOperatingMode;
  mLanguage: TDpccLanguage;
begin
  Assert.AreEqual('Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Plugin.', TDpccModeState.SwitchHint(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '23.0',
    TDpccLanguage.German));
  Assert.AreEqual('Betriebsart Aus gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Server.', TDpccModeState.SwitchHint(TDpccOperatingMode.Off, TDpccOperatingMode.Server,
    'dpccSwitchTest 23.0', TDpccLanguage.German));
  Assert.AreEqual('Mode Off takes effect after restarting Delphi 12; until then dpcc keeps working in mode Server.',
    TDpccModeState.SwitchHint(TDpccOperatingMode.Off, TDpccOperatingMode.Server, '23.0', TDpccLanguage.English));
  for mVersion in ['23.0', '37.0', ''] do
    for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
        begin
          Assert.AreEqual(TDpccModeState.SwitchPending(mChosen, mStart, mVersion),
            TDpccModeState.SwitchHint(mChosen, mStart, mVersion, mLanguage) <> '',
            Format('%s: %s nach %s', [mVersion, TDpccOperatingModes.LogName(mStart),
            TDpccOperatingModes.LogName(mChosen)]));
        end;
end;

procedure TDpccModeStateTests.ChoiceHintAfterChangedChoice;
var
  mVersion, mText: string;
  mPrevious, mChosen, mStart: TDpccOperatingMode;
  mLanguage: TDpccLanguage;
  mCount: Integer;
begin
  // Wechsel steht aus: dieselbe Zeile wie SwitchHint.
  Assert.AreEqual('Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Plugin.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, '23.0', TDpccLanguage.German));
  // Von einer ausstehenden Wahl auf eine andere ausstehende: die neue Wahl, weiter die Betriebsart vom Start.
  Assert.AreEqual('Betriebsart Aus gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Plugin.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Server, TDpccOperatingMode.Off,
    TDpccOperatingMode.Plugin, '23.0', TDpccLanguage.German));
  // Zurück auf die Betriebsart vom Start: kein Wechsel mehr ausstehend.
  Assert.AreEqual('Betriebsart Plugin gewählt: Das ist die Betriebsart, in der dpcc seit dem Start von Delphi 12 ' +
    'arbeitet; es steht kein Wechsel mehr aus.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, 'dpccSwitchTest 23.0', TDpccLanguage.German));
  Assert.AreEqual('Mode Off selected: this is the mode dpcc has been working in since Delphi 12 started; no switch ' +
    'is pending any more.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Off,
    TDpccOperatingMode.Off, '23.0', TDpccLanguage.English));
  mCount := 0;
  for mVersion in ['23.0', '37.0', ''] do
    for mPrevious := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
          for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
          begin
            Inc(mCount);
            mText := TDpccModeState.ChoiceHint(mPrevious, mChosen, mStart, mVersion, mLanguage);
            if (mVersion <> '23.0') or (mChosen = mPrevious) then
            begin
              // Delphi 13 wechselt sofort; ohne geänderte Wahl keine Zeile.
              Assert.AreEqual('', mText, Format('%s: %s nach %s (Start %s)', [mVersion,
                TDpccOperatingModes.LogName(mPrevious), TDpccOperatingModes.LogName(mChosen),
                TDpccOperatingModes.LogName(mStart)]));
            end
            else if mChosen <> mStart then
            begin
              Assert.AreEqual(TDpccModeState.SwitchHint(mChosen, mStart, mVersion, mLanguage), mText,
                'ausstehend: wie SwitchHint');
              Assert.IsTrue(ContainsStr(mText, TDpccModeState.ModeName(mStart, mLanguage) + '.'),
                'nennt die Betriebsart vom Start: ' + mText);
            end
            else
            begin
              Assert.IsTrue(StartsStr(IfThen(mLanguage = TDpccLanguage.German, 'Betriebsart ', 'Mode ') +
                TDpccModeState.ModeName(mChosen, mLanguage), mText), 'nennt die Wahl: ' + mText);
              Assert.IsTrue(ContainsStr(mText, 'Delphi 12') and not ContainsStr(mText, '%'), 'vollständig: ' + mText);
              Assert.IsFalse(ContainsStr(mText, 'Neustart') or ContainsStr(mText, 'restarting'),
                'kein Neustart mehr angesagt: ' + mText);
            end;
          end;
  Assert.AreEqual(3 * 3 * 3 * 3 * 2, mCount, 'alle Kombinationen');
  Assert.AreEqual(TDpccModeState.ChoiceHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, '23.0', TDpccTextLanguage.Current), TDpccModeState.ChoiceHint(
    TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '23.0'), 'aktuelle Sprache');
end;

procedure TDpccModeStateTests.RedirectModePerVersion;
var
  mVersion: string;
  mStored, mStart, mPage: TDpccOperatingMode;
  mOpen: Boolean;
begin
  // Der belegte Mischzustand (03.12., Plugin → Server mit OK): Delphi 12 leitet weiter nicht um.
  Assert.AreEqual(TDpccOperatingMode.Plugin, TDpccModeState.RedirectMode(TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, True, TDpccOperatingMode.Server, '23.0'), 'Delphi 12: Plugin vom Start bleibt');
  // Server → Plugin bzw. Aus: Delphi 12 leitet bis zum Neustart weiter um.
  Assert.AreEqual(TDpccOperatingMode.Server, TDpccModeState.RedirectMode(TDpccOperatingMode.Off,
    TDpccOperatingMode.Server, False, TDpccOperatingMode.Off, 'dpccSwitchTest 23.0'), 'Delphi 12: Server vom Start');
  // Delphi 13 wie bisher: offene Seite vor gespeichert.
  Assert.AreEqual(TDpccOperatingMode.Server, TDpccModeState.RedirectMode(TDpccOperatingMode.Plugin,
    TDpccOperatingMode.Plugin, True, TDpccOperatingMode.Server, '37.0'), 'Delphi 13: offene Seite');
  Assert.AreEqual(TDpccOperatingMode.Off, TDpccModeState.RedirectMode(TDpccOperatingMode.Off,
    TDpccOperatingMode.Server, False, TDpccOperatingMode.Server, '37.0'), 'Delphi 13: gespeichert');
  for mVersion in ['23.0', 'Software\Embarcadero\BDS\23.0', '37.0', ''] do
    for mStored := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mPage := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
          for mOpen := False to True do
          begin
            if TDpccModeState.SwitchNeedsRestart(mVersion) then
            begin
              Assert.AreEqual(mStart, TDpccModeState.RedirectMode(mStored, mStart, mOpen, mPage, mVersion),
                'Delphi 12: immer die Betriebsart vom Start');
            end
            else if mOpen then
            begin
              Assert.AreEqual(mPage, TDpccModeState.RedirectMode(mStored, mStart, mOpen, mPage, mVersion),
                'sonst: offene Seite');
            end
            else
            begin
              Assert.AreEqual(mStored, TDpccModeState.RedirectMode(mStored, mStart, mOpen, mPage, mVersion),
                'sonst: gespeichert');
            end;
          end;
end;

procedure TDpccModeStateTests.TextTableComplete;
var
  mTable: TDpccTextTableEntry;
  mFound: Boolean;
  mIndex: Integer;
begin
  mFound := False;
  for mTable in TDpccTextLanguage.Tables do
  begin
    if mTable.Name <> 'dpcc.Core.Settings.ModeState' then
    begin
      Continue;
    end;
    mFound := True;
    Assert.AreEqual(Length(mTable.German), Length(mTable.English), 'gleich lang');
    for mIndex := 0 to High(mTable.German) do
    begin
      Assert.IsTrue(Trim(mTable.German[mIndex]) <> '', 'deutsch leer: ' + IntToStr(mIndex));
      Assert.IsTrue(Trim(mTable.English[mIndex]) <> '', 'englisch leer: ' + IntToStr(mIndex));
      Assert.AreEqual(Placeholders(mTable.German[mIndex]), Placeholders(mTable.English[mIndex]),
        'Platzhalter: ' + mTable.German[mIndex]);
    end;
  end;
  Assert.IsTrue(mFound, 'Tabelle angemeldet');
  Assert.AreEqual('Aus', TDpccModeState.ModeName(TDpccOperatingMode.Off, TDpccLanguage.German));
  Assert.AreEqual('Off', TDpccModeState.ModeName(TDpccOperatingMode.Off, TDpccLanguage.English));
  Assert.AreEqual('Server', TDpccModeState.ModeName(TDpccOperatingMode.Server, TDpccLanguage.English));
end;

procedure TDpccModeStateTests.LogLineIsUntranslated;
var
  mFacts: TDpccModeFacts;
  mGerman, mEnglish, mSentence: string;
  mBefore: TDpccLanguage;
begin
  mFacts := FactsOf(CaseByName('D12 Server → Plugin'));
  mFacts.OriginalStarted := True;
  mFacts.OriginalPid := 99;
  mBefore := TDpccTextLanguage.Current;
  try
    TDpccTextLanguage.Current := TDpccLanguage.German;
    mGerman := TDpccModeState.LogLine(mFacts);
    mSentence := TDpccModeState.Sentence(mFacts);
    Assert.AreEqual(TDpccModeState.Sentence(mFacts, TDpccLanguage.German), mSentence, 'aktuelle Sprache deutsch');
    TDpccTextLanguage.Current := TDpccLanguage.English;
    mEnglish := TDpccModeState.LogLine(mFacts);
    Assert.AreEqual(TDpccModeState.Sentence(mFacts, TDpccLanguage.English), TDpccModeState.Sentence(mFacts),
      'aktuelle Sprache englisch');
    Assert.AreEqual(TDpccModeState.SwitchHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, '23.0',
      TDpccLanguage.English), TDpccModeState.SwitchHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, '23.0'),
      'Hinweis in aktueller Sprache');
  finally
    TDpccTextLanguage.Current := mBefore;
  end;
  Assert.AreEqual(mGerman, mEnglish, 'nie übersetzt');
  Assert.AreEqual('Betriebsart in Delphi 12 (23.0): gewählt Plugin, wirksam Server; Umleitung eingebaut, ' +
    '1 Umleitung(en), dpcc.LspServer.exe läuft (PID 1234) (gefunden); DelphiLSP beendet (PID 99); eingebauter ' +
    'Server gesperrt; Fall Neustart', mGerman);
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccModeStateTests);

end.
