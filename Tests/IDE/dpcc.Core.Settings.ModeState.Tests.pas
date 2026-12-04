unit dpcc.Core.Settings.ModeState.Tests;

// Tests für den Stand der Betriebsart in der laufenden Sitzung (Auftrag MS, dpcc.Core.Settings.ModeState), ohne IDE,
// Registry und Prozesse: wirksame Betriebsart je Version (Delphi 12 bis zum Neustart die vom Start, Delphi 13 die
// gewählte), wer antwortet, Fall und IST-Satz als Tabelle mit allen Fällen (auch Fehlerfälle), Hinweiszeile zum
// Wechsel, alle Kombinationen der Angaben in beiden Sprachen (genau ein Satz, nennt die Wahl), Texttabelle und
// Protokollzeile; die Zeile nach einer geänderten Wahl (ChoiceHint); die Messung (Rohwerte von Hand, Stand des
// Sprachservers aus einer durchgespielten Sitzung), die Ansage „Satz nur bei Änderung“ und die Protokollzeile, warum
// der Sprachserver nicht startet; der Frühstart mit Regel, Protokollzeilen und Satz.
// Seit dem 04.12.2026 arbeitet dpcc in Plugin UND Server; in Server startet das Plugin dpcc.LspServer.exe selbst. Die
// Tests belegen deshalb für beide Betriebsarten dasselbe (Frühstart, Start, Satz) und dazu den Tausch des
// Sprachservers (ServerSwap, SwapNeeded: Delphi 13 sofort, Delphi 12 nie in einer Sitzung), die Regel „in Aus
// antwortet dpcc nie“ und den Rückfall auf den eingebauten Sprachserver ohne dpcc.LspServer.exe. RedirectMode gehört
// zum stillgelegten Hook und bleibt bis zu dessen Ausbau geprüft.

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
    /// <summary>Wer antwortet: der laufende Sprachserver von dpcc (eingebaut oder dpcc.LspServer.exe, mit DelphiLSP
    /// daneben) vor DelphiLSP, sonst niemand; ein startender zählt nicht, in Aus zählt der eigene nie.</summary>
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
    /// Platzhalter übrig; Neustart-Fall genau unter Delphi 12 bei Abweichung; ein antwortendes dpcc.LspServer.exe wird
    /// immer genannt; in der wirksamen Betriebsart Aus antwortet dpcc nie.</summary>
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
    /// <summary>Betriebsart des stillgelegten Hooks: unter Delphi 12 immer die vom Start (weder die gespeicherte noch
    /// die der offenen Seite), unter Delphi 13 die der offenen Seite, ohne sie die gespeicherte.</summary>
    [Test]
    procedure RedirectModePerVersion;
    /// <summary>Texttabelle angemeldet: gleich lang, kein leerer Text, gleiche Platzhalter in beiden Sprachen.
    /// </summary>
    [Test]
    procedure TextTableComplete;
    /// <summary>Protokollzeile nennt alle Angaben und den Fall und ist nie übersetzt.</summary>
    [Test]
    procedure LogLineIsUntranslated;
    /// <summary>Messung: Aus den Rohwerten (von Hand gesetzt) entstehen die Angaben und der Satz für die wichtigen
    /// Lagen (Server wartet auf die erste Datei, läuft, von selbst beendet, EXE fehlt, Aus, Wechsel ausstehend unter
    /// Delphi 12 und dieselbe Messung unter Delphi 13); ein Lebenszeichen ohne Prozessnummer zählt nicht.</summary>
    [Test]
    procedure ReadingGivesFacts;
    /// <summary>Messung: Stand des Sprachservers aus einer durchgespielten Sitzung (TDpccSessionLifecycle), für
    /// Plugin und Server gleich: nicht angefragt, startet, läuft neben DelphiLSP, von selbst beendet, nach Abstürzen
    /// angehalten, Sperrzeit nach einem Fehlschlag, Neuaufbau des Index, abgebaut, ohne Manager.</summary>
    [Test]
    procedure OwnServerFromLifecycle;
    /// <summary>Der Sprachserver von dpcc darf in Plugin und Server starten, nie in Aus; Rangfolge läuft, startet,
    /// gesperrt, nicht angefragt.</summary>
    [Test]
    procedure OwnServerStateRules;
    /// <summary>Welchen Sprachserver die wirksame Betriebsart nimmt und wann getauscht wird: dpcc.LspServer.exe nur
    /// in Server mit gefundener EXE; Tausch genau zwischen Plugin und Server, wenn der laufende nicht der verlangte
    /// ist; ohne EXE kein Neustart; in Aus nie.</summary>
    [Test]
    procedure ServerSwapRules;
    /// <summary>Wechsel Plugin ↔ Server: unter Delphi 13 gilt er sofort (die Sitzung wird getauscht), unter Delphi 12
    /// bleibt die wirksame Betriebsart bis zum Neustart die vom Start (kein Tausch, Hinweiszeile).</summary>
    [Test]
    procedure PluginServerSwitchPerVersion;
    /// <summary>Die Ansage nennt den Satz nur bei einer Änderung (nicht bei gleicher Messung, nicht bei anderer
    /// Sprache, nicht im Übergang „startet gerade“), die Protokollzeile bei jeder Änderung der Angaben; „beendet“ und
    /// ein Neustart mit anderer Prozessnummer sind Änderungen.</summary>
    [Test]
    procedure AnnouncerOnlyOnChange;
    /// <summary>Die Protokollzeile, warum der Sprachserver nicht startet, gibt es nur in der wirksamen Betriebsart Aus;
    /// sie nennt die wirksame Betriebsart und, wenn anders gewählt ist, ab wann die Wahl gilt.</summary>
    [Test]
    procedure StartBlockLineSaysWhatIs;
    /// <summary>Frühstart, Regel „jetzt anstoßen ja/nein“: in den wirksamen Betriebsarten Plugin und Server, nur mit
    /// einer angezeigten Datei von dpcc, nicht bei laufendem oder startendem Server und nicht, solange der Start
    /// zurückgehalten ist; nie in Aus; Rangfolge der Gründe.</summary>
    [Test]
    procedure EarlyStartRule;
    /// <summary>Frühstart mit einer durchgespielten Sitzung (TDpccSessionLifecycle), für Plugin und Server: anstoßen,
    /// während des Starts nicht noch einmal, nach dem Start nicht mehr, nach einem Fehlschlag erst nach der
    /// Sperrzeit, nach dem Ende des Servers wieder.</summary>
    [Test]
    procedure EarlyStartFollowsLifecycle;
    /// <summary>Frühstart, Protokollzeilen: angestoßen (nur die Endung der Datei, kein Pfad, mit der Betriebsart),
    /// bereit nach n ms, fehlgeschlagen, abgebrochen, nicht angestoßen mit Grund; nie übersetzt.</summary>
    [Test]
    procedure EarlyStartLogLines;
    /// <summary>Der Satz für „Sprachserver noch nicht angefordert“ passt zum Frühstart: „startet, sobald eine
    /// Quelltextdatei im Editor angezeigt wird“, deutsch und englisch, für Plugin und Server; die Protokollzeile
    /// nennt den Fall „wartet auf Datei“.</summary>
    [Test]
    procedure FirstRequestSentenceMatchesEarlyStart;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Core.Localization.Language,
  dpcc.Core.Lsp.SessionLifecycle,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Settings.ModeState;

type
  /// <summary>Eine Zeile der Falltabelle: Angaben, erwarteter Fall und Satz (deutsch). Lsp = DelphiLSP der IDE lebt
  /// (Prozessnummer 99).</summary>
  TModeCase = record
    Name: string;
    Version: string;
    Chosen: TDpccOperatingMode;
    Start: TDpccOperatingMode;
    ExeFound: Boolean;
    UsesProcess: Boolean;
    Pid: Integer;
    Alive: Boolean;
    Lsp: Boolean;
    Own: TDpccOwnServerState;
    Expected: TDpccModeSituation;
    Text: string;
  end;

const
  cCases: array[0..32] of TModeCase = (
    // Delphi 13, Server
    (Name: 'D13 Server läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Server; Start: TDpccOperatingMode.Server;
     ExeFound: True; UsesProcess: True; Pid: 1234; Alive: True; Lsp: False; Own: TDpccOwnServerState.Running;
     Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234, gestartet von dpcc).'),
    (Name: 'D13 Server läuft, ohne PID'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe.'),
    (Name: 'D13 Server, noch nicht angefragt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.FirstRequest;
     Text: 'Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet, sobald eine Quelltextdatei im ' +
       'Editor angezeigt wird.'),
    (Name: 'D13 Server startet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Starting; Expected: TDpccModeSituation.ServerStarting;
     Text: 'Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet gerade.'),
    (Name: 'D13 Server gesperrt'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Blocked; Expected: TDpccModeSituation.ServerBlocked;
     Text: 'Server gewählt; es antwortet niemand, weil dpcc.LspServer.exe gesperrt ist.'),
    (Name: 'D13 Server, EXE fehlt, eingebaut läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: False; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute Sprachserver ' +
       'von dpcc.'),
    (Name: 'D13 Server, EXE fehlt, wartet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: False; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb startet der eingebaute Sprachserver ' +
       'von dpcc, sobald eine Quelltextdatei im Editor angezeigt wird.'),
    (Name: 'D13 Server, EXE fehlt, startet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: False; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Starting; Expected: TDpccModeSituation.ServerStarting;
     Text: 'Server gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet gerade.'),
    (Name: 'D13 Server, Prozess von selbst beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 1234; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.Ended;
     Text: 'Server gewählt; dpcc.LspServer.exe (PID 1234) ist beendet, dpcc startet es mit der nächsten Anfrage ' +
       'neu.'),
    (Name: 'D13 Plugin → Server, eingebauter noch da'; Version: '37.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.ServerLeft;
     Text: 'Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc diesen Sprachserver ' +
       'beendet.'),
    // Delphi 13, Plugin
    (Name: 'D13 Plugin läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin; Start: TDpccOperatingMode.Plugin;
     ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False; Own: TDpccOwnServerState.Running;
     Expected: TDpccModeSituation.Matches;
     Text: 'Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.'),
    (Name: 'D13 Plugin, noch nicht angefragt'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.FirstRequest;
     Text: 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald eine ' +
       'Quelltextdatei im Editor angezeigt wird.'),
    (Name: 'D13 Plugin startet'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Starting; Expected: TDpccModeSituation.ServerStarting;
     Text: 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet gerade.'),
    (Name: 'D13 Plugin gesperrt'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Blocked; Expected: TDpccModeSituation.ServerBlocked;
     Text: 'Plugin gewählt; es antwortet niemand, weil der eingebaute Sprachserver von dpcc gesperrt ist.'),
    (Name: 'D13 Plugin ohne EXE'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: False; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.'),
    (Name: 'D13 Server → Plugin, Prozess noch da'; Version: '37.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 4321; Alive: True; Lsp: False;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.ServerLeft;
     Text: 'Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4321, gestartet von dpcc), bis dpcc diesen ' +
       'Sprachserver beendet.'),
    // Delphi 13, Aus
    (Name: 'D13 Aus, DelphiLSP läuft'; Version: '37.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Off;
     ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True; Own: TDpccOwnServerState.Blocked;
     Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; es antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Aus, kein DelphiLSP'; Version: '37.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Off;
     ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False; Own: TDpccOwnServerState.Blocked;
     Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; dpcc antwortet nicht, DelphiLSP von Embarcadero läuft gerade nicht.'),
    (Name: 'D13 Plugin → Aus, eingebauter steht noch bereit'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; es antwortet DelphiLSP von Embarcadero.'),
    (Name: 'D13 Plugin → Aus, eingebauter steht bereit, kein DelphiLSP'; Version: '37.0';
     Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0;
     Alive: False; Lsp: False; Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; dpcc antwortet nicht, DelphiLSP von Embarcadero läuft gerade nicht.'),
    (Name: 'D13 Server → Aus, Prozess noch nicht beendet'; Version: '37.0'; Chosen: TDpccOperatingMode.Off;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 1234; Alive: True; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Aus gewählt; es antwortet DelphiLSP von Embarcadero.'),
    // Delphi 12
    (Name: 'D12 Plugin läuft neben DelphiLSP'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero).'),
    (Name: 'D12 Server läuft neben DelphiLSP'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 77; Alive: True; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.Matches;
     Text: 'Server gewählt; es antwortet dpcc.LspServer.exe (PID 77, gestartet von dpcc; daneben DelphiLSP von ' +
       'Embarcadero).'),
    (Name: 'D12 Plugin, noch nicht angefragt'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.FirstRequest;
     Text: 'Plugin gewählt; es antwortet noch DelphiLSP von Embarcadero, der eingebaute Sprachserver von dpcc ' +
       'startet, sobald eine Quelltextdatei im Editor angezeigt wird.'),
    (Name: 'D12 Server, noch nicht angefragt'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.FirstRequest;
     Text: 'Server gewählt; es antwortet noch DelphiLSP von Embarcadero, dpcc.LspServer.exe startet, sobald eine ' +
       'Quelltextdatei im Editor angezeigt wird.'),
    (Name: 'D12 Server gesperrt neben DelphiLSP'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.Blocked; Expected: TDpccModeSituation.ServerBlocked;
     Text: 'Server gewählt; es antwortet DelphiLSP von Embarcadero, weil dpcc.LspServer.exe gesperrt ist.'),
    (Name: 'D12 Server, Prozess von selbst beendet'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 88; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.NotRequested; Expected: TDpccModeSituation.Ended;
     Text: 'Server gewählt; dpcc.LspServer.exe (PID 88) ist beendet, dpcc startet es mit der nächsten Anfrage neu.'),
    (Name: 'D12 Server → Plugin'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Server; ExeFound: True; UsesProcess: True; Pid: 1234; Alive: True; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.RestartPending;
     Text: 'Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234, gestartet von dpcc; daneben DelphiLSP ' +
       'von Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.'),
    (Name: 'D12 Plugin → Server'; Version: '23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Plugin; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.RestartPending;
     Text: 'Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc (daneben DelphiLSP von ' +
       'Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.'),
    (Name: 'D12 Server → Aus'; Version: '23.0'; Chosen: TDpccOperatingMode.Off; Start: TDpccOperatingMode.Server;
     ExeFound: True; UsesProcess: True; Pid: 1234; Alive: True; Lsp: False; Own: TDpccOwnServerState.Running;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Aus gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234, gestartet von dpcc), die Wahl gilt nach ' +
       'dem Neustart von Delphi 12.'),
    (Name: 'D12 Aus → Server'; Version: '23.0'; Chosen: TDpccOperatingMode.Server; Start: TDpccOperatingMode.Off;
     ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: True; Own: TDpccOwnServerState.Blocked;
     Expected: TDpccModeSituation.RestartPending;
     Text: 'Server gewählt; es antwortet noch DelphiLSP von Embarcadero, die Wahl gilt nach dem Neustart von ' +
       'Delphi 12.'),
    (Name: 'D12 Aus → Plugin, kein DelphiLSP'; Version: '23.0'; Chosen: TDpccOperatingMode.Plugin;
     Start: TDpccOperatingMode.Off; ExeFound: True; UsesProcess: False; Pid: 0; Alive: False; Lsp: False;
     Own: TDpccOwnServerState.Blocked; Expected: TDpccModeSituation.RestartPending;
     Text: 'Plugin gewählt; es antwortet noch niemand, die Wahl gilt nach dem Neustart von Delphi 12.'),
    (Name: 'D12 Server mit Profil, EXE fehlt'; Version: 'dpccSwitchTest 23.0'; Chosen: TDpccOperatingMode.Server;
     Start: TDpccOperatingMode.Server; ExeFound: False; UsesProcess: False; Pid: 0; Alive: False; Lsp: True;
     Own: TDpccOwnServerState.Running; Expected: TDpccModeSituation.ServerExeMissing;
     Text: 'Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute Sprachserver ' +
       'von dpcc (daneben DelphiLSP von Embarcadero).'));

function FactsOf(const ACase: TModeCase): TDpccModeFacts;
begin
  Result := TDpccModeFacts.ForSession(ACase.Chosen, ACase.Start, ACase.Version);
  Result.ServerExeFound := ACase.ExeFound;
  Result.UsesProcess := ACase.UsesProcess;
  Result.ProcessPid := ACase.Pid;
  Result.ProcessAlive := ACase.Alive;
  Result.LspAlive := ACase.Lsp;
  if ACase.Lsp then
  begin
    Result.LspPid := 99;
  end;
  Result.Own := ACase.Own;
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
  mFacts.LspPid := 99;
  Assert.AreEqual(Ord(TDpccModeResponder.Nobody), Ord(TDpccModeState.Responder(mFacts)), 'nur eine Prozessnummer');
  mFacts.LspAlive := True;
  Assert.AreEqual(Ord(TDpccModeResponder.DelphiLsp), Ord(TDpccModeState.Responder(mFacts)), 'DelphiLSP lebt');
  mFacts.Own := TDpccOwnServerState.Starting;
  Assert.AreEqual(Ord(TDpccModeResponder.DelphiLsp), Ord(TDpccModeState.Responder(mFacts)), 'startet zählt nicht');
  mFacts.Own := TDpccOwnServerState.Running;
  Assert.AreEqual(Ord(TDpccModeResponder.BuiltInBesideLsp), Ord(TDpccModeState.Responder(mFacts)),
    'eingebaut, daneben DelphiLSP');
  mFacts.UsesProcess := True;
  Assert.AreEqual(Ord(TDpccModeResponder.LspServerBesideLsp), Ord(TDpccModeState.Responder(mFacts)),
    'dpcc.LspServer.exe, daneben DelphiLSP');
  mFacts.LspAlive := False;
  Assert.AreEqual(Ord(TDpccModeResponder.LspServer), Ord(TDpccModeState.Responder(mFacts)),
    'dpcc.LspServer.exe allein');
  mFacts.UsesProcess := False;
  Assert.AreEqual(Ord(TDpccModeResponder.BuiltIn), Ord(TDpccModeState.Responder(mFacts)), 'eingebaut allein');
  // Ein lebender Prozess allein antwortet nicht: Es zählt die bereite Sitzung.
  mFacts.Own := TDpccOwnServerState.NotRequested;
  mFacts.UsesProcess := True;
  mFacts.ProcessPid := 1234;
  mFacts.ProcessAlive := True;
  Assert.AreEqual(Ord(TDpccModeResponder.Nobody), Ord(TDpccModeState.Responder(mFacts)), 'Prozess ohne Sitzung');
  // In der wirksamen Betriebsart Aus antwortet dpcc nie, auch wenn sein Sprachserver noch bereitsteht.
  mFacts := TDpccModeFacts.ForSession(TDpccOperatingMode.Off, TDpccOperatingMode.Plugin, '37.0');
  mFacts.Own := TDpccOwnServerState.Running;
  Assert.AreEqual(Ord(TDpccModeResponder.Nobody), Ord(TDpccModeState.Responder(mFacts)), 'Aus, eingebaut bereit');
  mFacts.UsesProcess := True;
  mFacts.LspAlive := True;
  Assert.AreEqual(Ord(TDpccModeResponder.DelphiLsp), Ord(TDpccModeState.Responder(mFacts)), 'Aus, DelphiLSP lebt');
  // Delphi 12, Aus gewählt, die Sitzung begann als Server: Bis zum Neustart antwortet weiter dpcc.
  mFacts := TDpccModeFacts.ForSession(TDpccOperatingMode.Off, TDpccOperatingMode.Server, '23.0');
  mFacts.Own := TDpccOwnServerState.Running;
  mFacts.UsesProcess := True;
  Assert.AreEqual(Ord(TDpccModeResponder.LspServer), Ord(TDpccModeState.Responder(mFacts)),
    'Delphi 12: wirksam bleibt Server');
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
  Check('D13 Server läuft', 'Server selected; dpcc.LspServer.exe (PID 1234, started by dpcc) answers.');
  Check('D13 Server, noch nicht angefragt',
    'Server selected; for now nobody answers, dpcc.LspServer.exe starts as soon as a source file is shown in the ' +
    'editor.');
  Check('D13 Server startet', 'Server selected; for now nobody answers, dpcc.LspServer.exe is starting.');
  Check('D13 Server gesperrt', 'Server selected; nobody answers because dpcc.LspServer.exe is blocked.');
  Check('D13 Server, EXE fehlt, eingebaut läuft',
    'Server selected; dpcc.LspServer.exe was not found, so the built-in language server of dpcc answers.');
  Check('D13 Server, EXE fehlt, wartet', 'Server selected; dpcc.LspServer.exe was not found, so the built-in ' +
    'language server of dpcc starts as soon as a source file is shown in the editor.');
  Check('D13 Server, Prozess von selbst beendet',
    'Server selected; dpcc.LspServer.exe (PID 1234) has ended, dpcc restarts it with the next request.');
  Check('D13 Plugin → Server, eingebauter noch da', 'Server selected; for now the built-in language server of dpcc ' +
    'answers, until dpcc stops this language server.');
  Check('D13 Aus, DelphiLSP läuft', 'Off selected; DelphiLSP from Embarcadero answers.');
  Check('D13 Aus, kein DelphiLSP',
    'Off selected; dpcc does not answer, DelphiLSP from Embarcadero is not running at the moment.');
  Check('D12 Server läuft neben DelphiLSP', 'Server selected; dpcc.LspServer.exe (PID 77, started by dpcc; ' +
    'alongside DelphiLSP from Embarcadero) answers.');
  Check('D12 Server → Plugin', 'Plugin selected; for now dpcc.LspServer.exe (PID 1234, started by dpcc; alongside ' +
    'DelphiLSP from Embarcadero) answers, the choice takes effect after restarting Delphi 12.');
  Check('D12 Plugin läuft neben DelphiLSP', 'Plugin selected; the built-in language server of dpcc (alongside ' +
    'DelphiLSP from Embarcadero) answers.');
end;

procedure TDpccModeStateTests.AllCombinationsGiveOneSentence;
var
  mVersion: string;
  mChosen, mStart: TDpccOperatingMode;
  mExe, mUses, mAlive, mLsp: Boolean;
  mPid: Integer;
  mOwn: TDpccOwnServerState;
  mLanguage: TDpccLanguage;
  mFacts: TDpccModeFacts;
  mSituation: TDpccModeSituation;
  mWho: TDpccModeResponder;
  mText, mStartText, mName: string;
  mCount: Integer;
begin
  mCount := 0;
  for mVersion in ['23.0', '37.0'] do
    for mChosen := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
      for mStart := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
        for mExe := False to True do
          for mUses := False to True do
            for mPid := 0 to 1 do
              for mAlive := False to True do
                for mLsp := False to True do
                  for mOwn := Low(TDpccOwnServerState) to High(TDpccOwnServerState) do
                  begin
                    mFacts := TDpccModeFacts.ForSession(mChosen, mStart, mVersion);
                    mFacts.ServerExeFound := mExe;
                    mFacts.UsesProcess := mUses;
                    mFacts.ProcessPid := mPid * 1234;
                    mFacts.ProcessAlive := mAlive and (mPid > 0);
                    mFacts.LspAlive := mLsp;
                    mFacts.Own := mOwn;
                    mSituation := TDpccModeState.Situation(mFacts);
                    mWho := TDpccModeState.Responder(mFacts);
                    mName := TDpccModeState.LogLine(mFacts);
                    if (mSituation = TDpccModeSituation.RestartPending) <>
                      ((mVersion = '23.0') and (mChosen <> mStart)) then
                    begin
                      Assert.Fail('Neustart-Fall falsch: ' + mName);
                    end;
                    if (mFacts.Effective = TDpccOperatingMode.Off) and
                      not (mWho in [TDpccModeResponder.Nobody, TDpccModeResponder.DelphiLsp]) then
                    begin
                      Assert.Fail('in Aus antwortet dpcc: ' + mName);
                    end;
                    if (mFacts.Effective = TDpccOperatingMode.Off) and (mChosen = TDpccOperatingMode.Off) and
                      (mSituation <> TDpccModeSituation.Matches) then
                    begin
                      Assert.Fail('Aus gewählt und wirksam passt immer: ' + mName);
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
                      if (mWho in [TDpccModeResponder.LspServer, TDpccModeResponder.LspServerBesideLsp]) and
                        not ContainsStr(mText, 'dpcc.LspServer.exe') then
                      begin
                        Assert.Fail('antwortendes dpcc.LspServer.exe nicht genannt: ' + mText + ' | ' + mName);
                      end;
                      if ContainsStr(mText, 'Umleitung') or ContainsStr(mText, 'redirect') or
                        ContainsStr(mText, 'Projektgruppe') or ContainsStr(mText, 'project group') then
                      begin
                        Assert.Fail('Wortlaut der früheren Umleitung: ' + mText + ' | ' + mName);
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
  Assert.AreEqual(2 * 9 * 2 * 2 * 2 * 2 * 2 * 4 * 2, mCount, 'alle Kombinationen');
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
  Assert.AreEqual('Betriebsart in Delphi 12 (23.0): gewählt Plugin, wirksam Server; Sprachserver von dpcc läuft ' +
    '(dpcc.LspServer.exe); dpcc.LspServer.exe läuft (PID 1234) (gefunden); DelphiLSP läuft (PID 99); Fall Neustart',
    mGerman);
  // Eingebaut, EXE fehlt, kein DelphiLSP.
  Assert.AreEqual('Betriebsart in Delphi 13 (37.0): gewählt Server, wirksam Server; Sprachserver von dpcc nicht ' +
    'angefragt (eingebaut); dpcc.LspServer.exe nicht gestartet (nicht gefunden); DelphiLSP läuft nicht; Fall EXE ' +
    'fehlt', TDpccModeState.LogLine(FactsOf(CaseByName('D13 Server, EXE fehlt, wartet'))));
  // Von selbst beendet: Die Prozessnummer bleibt genannt.
  Assert.AreEqual('Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam Server; Sprachserver von dpcc nicht ' +
    'angefragt (dpcc.LspServer.exe); dpcc.LspServer.exe beendet (PID 88) (gefunden); DelphiLSP läuft (PID 99); ' +
    'Fall beendet', TDpccModeState.LogLine(FactsOf(CaseByName('D12 Server, Prozess von selbst beendet'))));
end;

/// <summary>Messung von Hand: dpcc.LspServer.exe gefunden (AExeFound), zuletzt gestarteter Sprachserver
/// (AStartedProcess, AProcessPid, AProcessRunning), DelphiLSP der IDE (ALspPid, ALspRunning), Stand der Sitzung AOwn.
/// </summary>
function ReadingOf(const AVersion: string; AChosen, AStart: TDpccOperatingMode; AExeFound, AStartedProcess: Boolean;
  AProcessPid: Integer; AProcessRunning: Boolean; ALspPid: Integer; ALspRunning: Boolean;
  const AOwn: TDpccOwnServerReading): TDpccModeReading;
begin
  Result := Default(TDpccModeReading);
  Result.Version := AVersion;
  Result.Chosen := AChosen;
  Result.StartMode := AStart;
  Result.ServerExeFound := AExeFound;
  Result.StartedProcess := AStartedProcess;
  Result.ProcessPid := AProcessPid;
  Result.ProcessRunning := AProcessRunning;
  Result.LspPid := ALspPid;
  Result.LspRunning := ALspRunning;
  Result.Own := AOwn;
end;

function GermanOf(const AReading: TDpccModeReading): string;
begin
  Result := TDpccModeState.Sentence(AReading.Facts, TDpccLanguage.German);
end;

procedure TDpccModeStateTests.ReadingGivesFacts;
var
  mReading: TDpccModeReading;
  mFacts: TDpccModeFacts;
  mNone, mRunning, mStarting: TDpccOwnServerReading;
begin
  mNone := Default(TDpccOwnServerReading);
  mRunning := Default(TDpccOwnServerReading);
  mRunning.Running := True;
  mStarting := Default(TDpccOwnServerReading);
  mStarting.Starting := True;
  // Delphi 12, Server: noch keine Datei angezeigt, DelphiLSP der IDE läuft noch nicht.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, True, False, 0, False, 0,
    False, mNone);
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mFacts.Effective), 'wirksam');
  Assert.IsTrue(mFacts.ServerExeFound, 'EXE übernommen');
  Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested), Ord(mFacts.Own), 'in Server darf er starten');
  Assert.IsTrue(mFacts.UsesProcess, 'der nächste Start nimmt dpcc.LspServer.exe');
  Assert.AreEqual(Ord(TDpccModeSituation.FirstRequest), Ord(TDpccModeState.Situation(mFacts)), 'Fall');
  Assert.AreEqual('Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet, sobald eine ' +
    'Quelltextdatei im Editor angezeigt wird.', GermanOf(mReading));
  // Der Start läuft (die Wahl des Starts gilt schon als „zuletzt gestartet“).
  mReading.StartedProcess := True;
  mReading.Own := mStarting;
  Assert.AreEqual('Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet gerade.',
    GermanOf(mReading));
  // Gestartet und bereit.
  mReading.ProcessPid := 4711;
  mReading.ProcessRunning := True;
  mReading.Own := mRunning;
  mFacts := mReading.Facts;
  Assert.IsTrue(mFacts.ProcessAlive and mFacts.UsesProcess, 'lebt');
  Assert.AreEqual(4711, mFacts.ProcessPid, 'Prozessnummer');
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711, gestartet von dpcc).',
    GermanOf(mReading));
  // DelphiLSP der IDE läuft daneben (Delphi 12 mit geöffnetem Projekt).
  mReading.LspPid := 99;
  mReading.LspRunning := True;
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711, gestartet von dpcc; daneben ' +
    'DelphiLSP von Embarcadero).', GermanOf(mReading));
  // Von selbst beendet: Die Sitzung ist nicht mehr bereit, die Prozessnummer ist noch bekannt.
  mReading.ProcessRunning := False;
  mReading.Own := mNone;
  Assert.AreEqual(Ord(TDpccModeSituation.Ended), Ord(TDpccModeState.Situation(mReading.Facts)), 'beendet');
  Assert.AreEqual('Server gewählt; dpcc.LspServer.exe (PID 4711) ist beendet, dpcc startet es mit der nächsten ' +
    'Anfrage neu.', GermanOf(mReading));
  // Von dpcc selbst beendet (die Prozessnummer ist vergessen): wieder „startet, sobald …“.
  mReading.ProcessPid := 0;
  Assert.AreEqual(Ord(TDpccModeSituation.FirstRequest), Ord(TDpccModeState.Situation(mReading.Facts)),
    'gewollter Stopp ist kein „beendet“');
  // Ein Lebenszeichen ohne Prozessnummer zählt nicht (es gibt keinen Prozess, nach dem gefragt wurde).
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, True, True, 0, True, 0, True,
    mNone);
  mFacts := mReading.Facts;
  Assert.IsFalse(mFacts.ProcessAlive or mFacts.LspAlive, 'ohne Prozessnummer');
  // EXE fehlt: Es arbeitet der eingebaute Sprachserver, und der Satz sagt es.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, False, False, 0, False, 99,
    True, mNone);
  mFacts := mReading.Facts;
  Assert.IsFalse(mFacts.UsesProcess, 'ohne EXE der eingebaute');
  Assert.IsTrue(mFacts.LspAlive, 'DelphiLSP lebt');
  Assert.AreEqual(99, mFacts.LspPid, 'Prozessnummer DelphiLSP');
  Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested), Ord(mFacts.Own), 'er darf starten');
  Assert.AreEqual('Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb startet der eingebaute ' +
    'Sprachserver von dpcc, sobald eine Quelltextdatei im Editor angezeigt wird.', GermanOf(mReading));
  mReading.Own := mRunning;
  Assert.AreEqual('Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute ' +
    'Sprachserver von dpcc (daneben DelphiLSP von Embarcadero).', GermanOf(mReading));
  // Aus: dpcc startet nichts.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Off, TDpccOperatingMode.Off, True, False, 0, False, 99, True,
    mNone);
  Assert.AreEqual(Ord(TDpccOwnServerState.Blocked), Ord(mReading.Facts.Own), 'in Aus gesperrt');
  Assert.AreEqual('Aus gewählt; es antwortet DelphiLSP von Embarcadero.', GermanOf(mReading));
  // Delphi 12, Wechsel steht aus: Plugin gewählt, die Sitzung begann als Server.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, True, True, 4711, True, 0,
    False, mRunning);
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mFacts.Effective), 'wirksam bleibt Server');
  Assert.AreEqual('Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4711, gestartet von dpcc), die Wahl ' +
    'gilt nach dem Neustart von Delphi 12.', GermanOf(mReading));
  // Dieselbe Messung unter Delphi 13: Plugin gilt schon, dpcc.LspServer.exe läuft noch, bis dpcc es beendet.
  mReading.Version := '37.0';
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mFacts.Effective), 'Delphi 13: wirksam ist die gewählte');
  Assert.IsTrue(mFacts.UsesProcess, 'was läuft, ist der zuletzt gestartete Server');
  Assert.AreEqual(Ord(TDpccModeSituation.ServerLeft), Ord(TDpccModeState.Situation(mFacts)), 'voriger noch da');
  Assert.AreEqual('Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4711, gestartet von dpcc), bis dpcc ' +
    'diesen Sprachserver beendet.', GermanOf(mReading));
  // Danach beendet (Prozessnummer vergessen) und der eingebaute startet: Der Satz nennt den neuen.
  mReading.StartedProcess := False;
  mReading.ProcessPid := 0;
  mReading.ProcessRunning := False;
  mReading.Own := mStarting;
  Assert.AreEqual('Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet gerade.',
    GermanOf(mReading));
  mReading.Own := mRunning;
  Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.', GermanOf(mReading));
end;

procedure TDpccModeStateTests.OwnServerFromLifecycle;
var
  mLife: TDpccSessionLifecycle;
  mGeneration: Cardinal;
  mOwn: TDpccOwnServerReading;
  mMode, mEach: TDpccOperatingMode;
  mName, mServerName: string;

  /// <summary>Delphi 12, Betriebsart mMode, DelphiLSP (PID 99) lebt daneben; Stand der Sitzung aus mLife. In Server
  /// ist der Sprachserver dpcc.LspServer.exe (PID 4711, lebt mit der Sitzung).</summary>
  function ReadNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccModeReading;
  var
    mProcess: Boolean;
  begin
    mProcess := mMode = TDpccOperatingMode.Server;
    Result := ReadingOf('23.0', mMode, mMode, True, mProcess, 0, False, 99, True,
      TDpccOwnServerReading.From(mLife, ASessionAlive, ACrashHeld, ANow));
    if mProcess and ASessionAlive then
    begin
      Result.ProcessPid := 4711;
      Result.ProcessRunning := True;
    end;
  end;

  function StateNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccOwnServerState;
  begin
    Result := ReadNow(ASessionAlive, ACrashHeld, ANow).Facts.Own;
  end;

begin
  for mEach in [TDpccOperatingMode.Plugin, TDpccOperatingMode.Server] do
  begin
    // Eigene Variable: Die verschachtelten Funktionen lesen mMode.
    mMode := mEach;
    mName := TDpccOperatingModes.LogName(mMode);
    if mMode = TDpccOperatingMode.Server then
    begin
      mServerName := 'dpcc.LspServer.exe';
    end
    else
    begin
      mServerName := 'der eingebaute Sprachserver von dpcc';
    end;
    mLife := TDpccSessionLifecycle.Create;
    try
      // Noch keine Datei im Editor angezeigt, noch keine Anfrage.
      Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested), Ord(StateNow(False, False, 1000)), mName + ' Idle');
      Assert.AreEqual(mName + ' gewählt; es antwortet noch DelphiLSP von Embarcadero, ' + mServerName +
        ' startet, sobald eine Quelltextdatei im Editor angezeigt wird.', GermanOf(ReadNow(False, False, 1000)));
      // Start läuft.
      Assert.IsTrue(mLife.TryBeginStart(1000, mGeneration), 'Start beginnt');
      Assert.AreEqual(Ord(TDpccOwnServerState.Starting), Ord(StateNow(False, False, 1100)), mName + ' Starting');
      Assert.AreEqual(mName + ' gewählt; es antwortet noch DelphiLSP von Embarcadero, ' + mServerName +
        ' startet gerade.', GermanOf(ReadNow(False, False, 1100)));
      // Übernommen: läuft neben DelphiLSP.
      Assert.AreEqual(Ord(TDpccStartOutcome.Adopt), Ord(mLife.FinishStart(mGeneration, True, True, 2000)),
        'übernommen');
      Assert.AreEqual(Ord(TDpccOwnServerState.Running), Ord(StateNow(True, False, 2000)), mName + ' Ready und lebt');
      if mMode = TDpccOperatingMode.Server then
      begin
        Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711, gestartet von dpcc; daneben ' +
          'DelphiLSP von Embarcadero).', GermanOf(ReadNow(True, False, 2000)));
      end
      else
      begin
        Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von ' +
          'Embarcadero).', GermanOf(ReadNow(True, False, 2000)));
      end;
      // Bereit, aber der Server lebt nicht mehr: Die nächste Anfrage startet ihn wieder.
      Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested), Ord(StateNow(False, False, 2100)),
        mName + ' von selbst beendet');
      // Zweimal gleich abgestürzt: angehalten.
      mLife.SessionLost;
      Assert.AreEqual(Ord(TDpccOwnServerState.Blocked), Ord(StateNow(False, True, 2200)), mName + ' nach Abstürzen');
      Assert.AreEqual(mName + ' gewählt; es antwortet DelphiLSP von Embarcadero, weil ' + mServerName +
        ' gesperrt ist.', GermanOf(ReadNow(False, True, 2200)));
      // Fehlgeschlagener Start: gesperrt, bis die Sperrzeit abgelaufen ist.
      Assert.IsTrue(mLife.TryBeginStart(3000, mGeneration), 'zweiter Start');
      Assert.AreEqual(Ord(TDpccStartOutcome.Failed), Ord(mLife.FinishStart(mGeneration, False, True, 4000, 'Fehler')),
        'fehlgeschlagen');
      Assert.AreEqual(Ord(TDpccOwnServerState.Blocked), Ord(StateNow(False, False, 5000)), mName + ' Sperrzeit läuft');
      Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested),
        Ord(StateNow(False, False, 4000 + TDpccSessionLifecycle.cRetryBlockMs)), mName + ' Sperrzeit abgelaufen');
      // „Index neu aufbauen“: startet danach neu.
      Assert.IsTrue(mLife.TryBeginRebuild, 'Neuaufbau beginnt');
      Assert.AreEqual(Ord(TDpccOwnServerState.Starting), Ord(StateNow(False, False, 60000)), mName + ' Neuaufbau');
      mLife.EndRebuild;
      Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested), Ord(StateNow(False, False, 60000)),
        mName + ' Neuaufbau fertig');
      // Abgebaut: Es startet nichts mehr.
      mLife.Close;
      Assert.AreEqual(Ord(TDpccOwnServerState.Blocked), Ord(StateNow(False, False, 60000)), mName + ' abgebaut');
    finally
      mLife.Free;
    end;
  end;
  // Ohne Manager.
  mOwn := TDpccOwnServerReading.From(nil, True, False, 0);
  Assert.IsTrue(mOwn.Held and not mOwn.Running and not mOwn.Starting, 'ohne Sitzung zurückgehalten');
  // Server gewählt und wirksam, der eingebaute Sprachserver läuft noch (Delphi 13 gleich nach OK).
  mOwn := Default(TDpccOwnServerReading);
  mOwn.Running := True;
  Assert.AreEqual('Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc diesen ' +
    'Sprachserver beendet.', GermanOf(ReadingOf('37.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, True,
    False, 0, False, 0, False, mOwn)));
end;

procedure TDpccModeStateTests.OwnServerStateRules;
var
  mMode: TDpccOperatingMode;
  mReading: TDpccOwnServerReading;
begin
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    Assert.AreEqual(mMode <> TDpccOperatingMode.Off, TDpccModeState.ServerMayStart(mMode),
      'darf starten: ' + TDpccOperatingModes.LogName(mMode));
    Assert.AreEqual(TDpccOperatingModes.Works(mMode), TDpccModeState.ServerMayStart(mMode),
      'wie „dpcc arbeitet“: ' + TDpccOperatingModes.LogName(mMode));
  end;
  Assert.IsTrue(TDpccOperatingModes.Works(TDpccOperatingMode.Plugin), 'Plugin arbeitet');
  Assert.IsTrue(TDpccOperatingModes.Works(TDpccOperatingMode.Server), 'Server arbeitet');
  Assert.IsFalse(TDpccOperatingModes.Works(TDpccOperatingMode.Off), 'Aus arbeitet nicht');
  mReading := Default(TDpccOwnServerReading);
  Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Plugin, mReading)), 'Plugin, nichts');
  Assert.AreEqual(Ord(TDpccOwnServerState.NotRequested),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Server, mReading)), 'Server, nichts');
  Assert.AreEqual(Ord(TDpccOwnServerState.Blocked),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Off, mReading)), 'Aus');
  mReading.Held := True;
  Assert.AreEqual(Ord(TDpccOwnServerState.Blocked),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Plugin, mReading)), 'Plugin zurückgehalten');
  Assert.AreEqual(Ord(TDpccOwnServerState.Blocked),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Server, mReading)), 'Server zurückgehalten');
  // Ein laufender Start geht vor „gesperrt“, ein laufender Server vor allem (auch wo er nicht mehr starten dürfte).
  mReading.Starting := True;
  Assert.AreEqual(Ord(TDpccOwnServerState.Starting),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Server, mReading)), 'startet');
  mReading.Running := True;
  Assert.AreEqual(Ord(TDpccOwnServerState.Running),
    Ord(TDpccModeState.OwnServerState(TDpccOperatingMode.Off, mReading)), 'läuft');
end;

procedure TDpccModeStateTests.ServerSwapRules;
var
  mFrom, mTo: TDpccOperatingMode;
  mExe, mStarted: Boolean;
begin
  // dpcc.LspServer.exe nur in Server und nur, wenn die EXE gefunden wurde.
  for mFrom := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    for mExe := False to True do
    begin
      Assert.AreEqual((mFrom = TDpccOperatingMode.Server) and mExe, TDpccModeState.ProcessWanted(mFrom, mExe),
        'ProcessWanted ' + TDpccOperatingModes.LogName(mFrom));
    end;
  end;
  // Tausch genau zwischen Plugin und Server.
  for mFrom := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    for mTo := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
    begin
      Assert.AreEqual((mFrom <> mTo) and (mFrom <> TDpccOperatingMode.Off) and (mTo <> TDpccOperatingMode.Off),
        TDpccModeState.ServerSwap(mFrom, mTo), TDpccOperatingModes.LogName(mFrom) + ' nach ' +
        TDpccOperatingModes.LogName(mTo));
    end;
  end;
  // Der laufende bzw. startende Sprachserver wird getauscht, wenn er nicht der verlangte ist.
  Assert.IsTrue(TDpccModeState.SwapNeeded(TDpccOperatingMode.Server, True, False), 'Server verlangt die EXE');
  Assert.IsFalse(TDpccModeState.SwapNeeded(TDpccOperatingMode.Server, True, True), 'Server, EXE läuft schon');
  Assert.IsTrue(TDpccModeState.SwapNeeded(TDpccOperatingMode.Plugin, True, True), 'Plugin verlangt den eingebauten');
  Assert.IsFalse(TDpccModeState.SwapNeeded(TDpccOperatingMode.Plugin, True, False), 'Plugin, eingebaut läuft schon');
  // Ohne dpcc.LspServer.exe verlangen beide den eingebauten: kein Neustart beim Wechsel.
  Assert.IsFalse(TDpccModeState.SwapNeeded(TDpccOperatingMode.Server, False, False), 'Server ohne EXE, eingebaut');
  Assert.IsFalse(TDpccModeState.SwapNeeded(TDpccOperatingMode.Plugin, False, False), 'Plugin ohne EXE, eingebaut');
  // Die EXE ist seit dem Start verschwunden: Der nächste Start nähme den eingebauten.
  Assert.IsTrue(TDpccModeState.SwapNeeded(TDpccOperatingMode.Server, False, True), 'Server, EXE verschwunden');
  // In Aus wird nie getauscht (dort beendet dpcc ein dpcc.LspServer.exe, startet aber nichts).
  for mExe := False to True do
  begin
    for mStarted := False to True do
    begin
      Assert.IsFalse(TDpccModeState.SwapNeeded(TDpccOperatingMode.Off, mExe, mStarted), 'Aus');
    end;
  end;
  // Nie beide zugleich: Nach dem Tausch ist der verlangte der gestartete, dann ist nichts mehr zu tauschen.
  for mFrom in [TDpccOperatingMode.Plugin, TDpccOperatingMode.Server] do
  begin
    for mExe := False to True do
    begin
      Assert.IsFalse(TDpccModeState.SwapNeeded(mFrom, mExe, TDpccModeState.ProcessWanted(mFrom, mExe)),
        'nach dem Tausch ruhig: ' + TDpccOperatingModes.LogName(mFrom));
    end;
  end;
end;

procedure TDpccModeStateTests.PluginServerSwitchPerVersion;
var
  mEffective: TDpccOperatingMode;
begin
  // Delphi 13, Sitzung läuft als Plugin (eingebaut), Server gewählt: wirksam sofort, der Sprachserver wird getauscht.
  mEffective := TDpccModeState.EffectiveMode(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '37.0');
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mEffective), 'Delphi 13: Server gilt sofort');
  Assert.IsTrue(TDpccModeState.ServerSwap(TDpccOperatingMode.Plugin, mEffective), 'Tausch Plugin → Server');
  Assert.IsTrue(TDpccModeState.SwapNeeded(mEffective, True, False), 'eingebaut läuft, EXE verlangt');
  Assert.IsFalse(TDpccModeState.SwitchPending(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '37.0'),
    'nichts steht aus');
  Assert.AreEqual('', TDpccModeState.ChoiceHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, '37.0', TDpccLanguage.German), 'Delphi 13: keine Neustart-Zeile');
  // Und zurück: Server (EXE läuft) → Plugin.
  mEffective := TDpccModeState.EffectiveMode(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, '37.0');
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mEffective), 'Delphi 13: Plugin gilt sofort');
  Assert.IsTrue(TDpccModeState.SwapNeeded(mEffective, True, True), 'EXE läuft, eingebaut verlangt');
  // Delphi 12: wirksam bleibt die Betriebsart vom Start, also wird in der Sitzung nie getauscht.
  mEffective := TDpccModeState.EffectiveMode(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '23.0');
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mEffective), 'Delphi 12: Plugin vom Start bleibt');
  Assert.IsFalse(TDpccModeState.SwapNeeded(mEffective, True, False), 'Delphi 12: kein Tausch Plugin → Server');
  Assert.IsTrue(TDpccModeState.SwitchPending(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin, '23.0'),
    'Delphi 12: Wechsel steht aus');
  Assert.AreEqual('Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Plugin.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server,
    TDpccOperatingMode.Plugin, '23.0', TDpccLanguage.German));
  mEffective := TDpccModeState.EffectiveMode(TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, '23.0');
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mEffective), 'Delphi 12: Server vom Start bleibt');
  Assert.IsFalse(TDpccModeState.SwapNeeded(mEffective, True, True), 'Delphi 12: kein Tausch Server → Plugin');
  Assert.AreEqual('Betriebsart Plugin gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der ' +
    'Betriebsart Server.', TDpccModeState.ChoiceHint(TDpccOperatingMode.Server, TDpccOperatingMode.Plugin,
    TDpccOperatingMode.Server, '23.0', TDpccLanguage.German));
end;

procedure TDpccModeStateTests.AnnouncerOnlyOnChange;
const
  cPluginWaits = 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald ' +
    'eine Quelltextdatei im Editor angezeigt wird.';
var
  mAnnouncer: TDpccModeAnnouncer;
  mOut: TDpccModeAnnouncement;
  mReading, mPlugin: TDpccModeReading;
  mNone: TDpccOwnServerReading;
begin
  mNone := Default(TDpccOwnServerReading);
  mAnnouncer := Default(TDpccModeAnnouncer);
  // Erste Messung nach dem Start: der Zwischenstand „wartet auf die erste Datei“.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, True, False, 0, False, 0,
    False, mNone);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet, sobald eine ' +
    'Quelltextdatei im Editor angezeigt wird.', mOut.Sentence);
  Assert.IsTrue(StartsText('Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam Server;', mOut.LogLine),
    mOut.LogLine);
  Assert.IsTrue(EndsText('Fall wartet auf Datei', mOut.LogLine), mOut.LogLine);
  // Dieselbe Messung noch einmal: nichts, auch nicht in einer anderen Sprache.
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'keine Wiederholung');
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.English);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'andere Sprache ist keine Änderung');
  // Erste Datei angezeigt: Der Übergang „startet gerade“ steht nicht im Reiter, nur im Protokoll.
  mReading.StartedProcess := True;
  mReading.Own.Starting := True;
  Assert.IsFalse(TDpccModeAnnouncer.Settled(mReading.Facts), 'Übergang');
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'Übergang nicht im Reiter');
  Assert.IsTrue(ContainsText(mOut.LogLine, 'Sprachserver von dpcc startet (dpcc.LspServer.exe)'), mOut.LogLine);
  // dpcc.LspServer.exe ist gestartet und bereit (Satz in der verlangten Sprache).
  mReading.Own.Starting := False;
  mReading.Own.Running := True;
  mReading.ProcessPid := 4711;
  mReading.ProcessRunning := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.English);
  Assert.AreEqual('Server selected; dpcc.LspServer.exe (PID 4711, started by dpcc) answers.', mOut.Sentence);
  Assert.IsTrue(ContainsText(mOut.LogLine, 'dpcc.LspServer.exe läuft (PID 4711)'), mOut.LogLine);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'läuft weiter: nichts');
  // DelphiLSP der IDE startet daneben (erstes Projekt): Der Satz nennt es.
  mReading.LspPid := 99;
  mReading.LspRunning := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711, gestartet von dpcc; daneben ' +
    'DelphiLSP von Embarcadero).', mOut.Sentence);
  Assert.IsTrue(ContainsText(mOut.LogLine, 'DelphiLSP läuft (PID 99)'), mOut.LogLine);
  // dpcc.LspServer.exe endet von selbst: „beendet“ erscheint, genau einmal.
  mReading.ProcessRunning := False;
  mReading.Own.Running := False;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; dpcc.LspServer.exe (PID 4711) ist beendet, dpcc startet es mit der nächsten ' +
    'Anfrage neu.', mOut.Sentence);
  Assert.IsTrue(EndsText('Fall beendet', mOut.LogLine), mOut.LogLine);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'beendet nur einmal');
  // Die nächste Anfrage startet es neu: neuer Prozess.
  mReading.ProcessPid := 4812;
  mReading.ProcessRunning := True;
  mReading.Own.Running := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4812, gestartet von dpcc; daneben ' +
    'DelphiLSP von Embarcadero).', mOut.Sentence);
  // Plugin unter Delphi 13: Der Übergang „startet gerade“ steht nicht im Reiter, nur im Protokoll.
  mAnnouncer.Reset;
  mPlugin := ReadingOf('37.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, True, False, 0, False, 0,
    False, mNone);
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual(cPluginWaits, mOut.Sentence);
  mPlugin.Own.Starting := True;
  Assert.IsFalse(TDpccModeAnnouncer.Settled(mPlugin.Facts), 'Übergang');
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'Übergang nicht im Reiter');
  Assert.IsTrue(ContainsText(mOut.LogLine, 'Sprachserver von dpcc startet (eingebaut)'), mOut.LogLine);
  // Start abgebrochen: zurück im schon gezeigten Stand, also nichts Neues im Reiter.
  mPlugin.Own.Starting := False;
  Assert.IsTrue(TDpccModeAnnouncer.Settled(mPlugin.Facts), 'steht fest');
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'derselbe Stand wie gezeigt');
  Assert.IsTrue(mOut.LogLine <> '', 'Protokollzeile zum Rückweg');
  // Nächster Start gelingt.
  mPlugin.Own.Starting := True;
  mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  mPlugin.Own.Starting := False;
  mPlugin.Own.Running := True;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.', mOut.Sentence);
  // Delphi 13, Wechsel auf Server mit OK: erst „voriger noch da“, dann der neue Sprachserver.
  mPlugin.Chosen := TDpccOperatingMode.Server;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc diesen ' +
    'Sprachserver beendet.', mOut.Sentence);
  mPlugin.Own.Running := False;
  mPlugin.Own.Starting := True;
  mPlugin.StartedProcess := True;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'Übergang nach dem Tausch nicht im Reiter');
  mPlugin.Own.Starting := False;
  mPlugin.Own.Running := True;
  mPlugin.ProcessPid := 5000;
  mPlugin.ProcessRunning := True;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 5000, gestartet von dpcc).', mOut.Sentence);
  // Reset (neue Sitzung): Derselbe Stand wird wieder genannt.
  mAnnouncer.Reset;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 5000, gestartet von dpcc).', mOut.Sentence);
  Assert.IsTrue(mOut.LogLine <> '', 'Protokollzeile nach Reset');
end;

procedure TDpccModeStateTests.StartBlockLineSaysWhatIs;
var
  mNone: TDpccOwnServerReading;
  mLine: string;
  mMode: TDpccOperatingMode;
begin
  mNone := Default(TDpccOwnServerReading);
  // Aus.
  mLine := TDpccModeState.StartBlockLine(ReadingOf('37.0', TDpccOperatingMode.Off, TDpccOperatingMode.Off, True,
    False, 0, False, 99, True, mNone).Facts);
  Assert.AreEqual('Sprachserver von dpcc startet nicht: Betriebsart Aus, dort antwortet DelphiLSP', mLine);
  // Delphi 12, Server nur gewählt, die Sitzung begann mit Aus: die wirksame Betriebsart und ab wann die Wahl gilt.
  mLine := TDpccModeState.StartBlockLine(ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Off, True,
    False, 0, False, 99, True, mNone).Facts);
  Assert.AreEqual('Sprachserver von dpcc startet nicht: Betriebsart Aus, dort antwortet DelphiLSP; gewählt ist ' +
    'Server, das gilt nach dem Neustart von Delphi 12', mLine);
  Assert.IsFalse(ContainsText(mLine, 'Umleitung'), mLine);
  // In Plugin und Server darf er starten: keine Zeile, mit und ohne dpcc.LspServer.exe.
  for mMode in [TDpccOperatingMode.Plugin, TDpccOperatingMode.Server] do
  begin
    Assert.AreEqual('', TDpccModeState.StartBlockLine(ReadingOf('23.0', mMode, mMode, True, False, 0, False, 99,
      True, mNone).Facts), 'darf starten: ' + TDpccOperatingModes.LogName(mMode));
    Assert.AreEqual('', TDpccModeState.StartBlockLine(ReadingOf('37.0', mMode, mMode, False, False, 0, False, 0,
      False, mNone).Facts), 'darf ohne EXE starten: ' + TDpccOperatingModes.LogName(mMode));
  end;
  // Delphi 12, Aus gewählt, die Sitzung begann als Server: Er darf bis zum Neustart weiter starten.
  Assert.AreEqual('', TDpccModeState.StartBlockLine(ReadingOf('23.0', TDpccOperatingMode.Off,
    TDpccOperatingMode.Server, True, False, 0, False, 99, True, mNone).Facts), 'Delphi 12: wirksam bleibt Server');
end;

/// <summary>Angaben für den Frühstart: Manager an, Datei von dpcc angezeigt, nichts läuft; die Tests ändern je
/// einen Wert.</summary>
function EarlyFacts(AEffective: TDpccOperatingMode): TDpccEarlyStartFacts;
begin
  Result := Default(TDpccEarlyStartFacts);
  Result.Effective := AEffective;
  Result.ManagerEnabled := True;
  Result.FileHandled := True;
end;

procedure TDpccModeStateTests.EarlyStartRule;
var
  mFacts: TDpccEarlyStartFacts;
  mMode: TDpccOperatingMode;
begin
  for mMode in [TDpccOperatingMode.Plugin, TDpccOperatingMode.Server] do
  begin
    // Datei von dpcc angezeigt, nichts läuft: jetzt anstoßen, in Plugin wie in Server.
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(TDpccModeState.EarlyStart(EarlyFacts(mMode))),
      TDpccOperatingModes.LogName(mMode) + ' mit Datei');
    // Nicht beim Laden des Packages allein: ohne angezeigte Datei von dpcc startet nichts.
    mFacts := EarlyFacts(mMode);
    mFacts.FileHandled := False;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NoFile), Ord(TDpccModeState.EarlyStart(mFacts)), 'keine Datei');
    // Manager von der IDE abgeschaltet oder abgebaut.
    mFacts := EarlyFacts(mMode);
    mFacts.ManagerEnabled := False;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ManagerOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Manager aus');
    // Läuft schon, startet schon, zurückgehalten: kein zweiter Anstoß.
    mFacts := EarlyFacts(mMode);
    mFacts.Own.Running := True;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(TDpccModeState.EarlyStart(mFacts)), 'läuft');
    mFacts := EarlyFacts(mMode);
    mFacts.Own.Starting := True;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(TDpccModeState.EarlyStart(mFacts)), 'startet');
    mFacts := EarlyFacts(mMode);
    mFacts.Own.Held := True;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(TDpccModeState.EarlyStart(mFacts)), 'zurückgehalten');
  end;
  // Aus: nie, was auch sonst gilt.
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ModeOff), Ord(TDpccModeState.EarlyStart(EarlyFacts(
    TDpccOperatingMode.Off))), 'Aus');
  mFacts := EarlyFacts(TDpccOperatingMode.Off);
  mFacts.Own.Running := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ModeOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Aus, steht bereit');
  // Rangfolge: Manager vor Betriebsart vor Datei vor läuft vor startet vor zurückgehalten.
  mFacts := EarlyFacts(TDpccOperatingMode.Off);
  mFacts.ManagerEnabled := False;
  mFacts.FileHandled := False;
  mFacts.Own.Running := True;
  mFacts.Own.Starting := True;
  mFacts.Own.Held := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ManagerOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 1');
  mFacts.ManagerEnabled := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ModeOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 2');
  mFacts.Effective := TDpccOperatingMode.Server;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NoFile), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 3');
  mFacts.FileHandled := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 4');
  mFacts.Own.Running := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 5');
  mFacts.Own.Starting := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 6');
  mFacts.Own.Held := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(TDpccModeState.EarlyStart(mFacts)), 'nichts hindert mehr');
end;

procedure TDpccModeStateTests.EarlyStartFollowsLifecycle;
var
  mLife: TDpccSessionLifecycle;
  mGeneration: Cardinal;
  mMode, mEach: TDpccOperatingMode;
  mName: string;

  /// <summary>Urteil für mMode mit angezeigter Datei beim Stand von mLife.</summary>
  function VerdictNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccEarlyStartVerdict;
  var
    mFacts: TDpccEarlyStartFacts;
  begin
    mFacts := EarlyFacts(mMode);
    mFacts.Own := TDpccOwnServerReading.From(mLife, ASessionAlive, ACrashHeld, ANow);
    Result := TDpccModeState.EarlyStart(mFacts);
  end;

begin
  for mEach in [TDpccOperatingMode.Plugin, TDpccOperatingMode.Server] do
  begin
    // Eigene Variable: Die verschachtelte Funktion liest mMode.
    mMode := mEach;
    mName := TDpccOperatingModes.LogName(mMode) + ': ';
    mLife := TDpccSessionLifecycle.Create;
    try
      // Erste Datei angezeigt, noch nichts gestartet.
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False, 1000)), mName + 'Idle');
      // Der Start läuft: Ein Wechsel des Reiters stößt nicht noch einmal an.
      Assert.IsTrue(mLife.TryBeginStart(1000, mGeneration), mName + 'Start beginnt');
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(VerdictNow(False, False, 1100)), mName + 'Starting');
      // Fehlgeschlagen: zurückgehalten bis zum Ende der Sperrzeit, danach wieder.
      Assert.AreEqual(Ord(TDpccStartOutcome.Failed), Ord(mLife.FinishStart(mGeneration, False, True, 2000, 'Fehler')),
        mName + 'fehlgeschlagen');
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, False, 2100)), mName + 'Sperrzeit');
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False,
        2000 + TDpccSessionLifecycle.cRetryBlockMs + 1)), mName + 'Sperrzeit vorbei');
      // Zweiter Versuch gelingt: läuft, kein weiterer Anstoß.
      Assert.IsTrue(mLife.TryBeginStart(2000 + TDpccSessionLifecycle.cRetryBlockMs + 1, mGeneration),
        mName + 'zweiter Start');
      Assert.AreEqual(Ord(TDpccStartOutcome.Adopt), Ord(mLife.FinishStart(mGeneration, True, True, 40000)),
        mName + 'übernommen');
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(VerdictNow(True, False, 40100)), mName + 'läuft');
      // Der Server endete von selbst: Die nächste angezeigte Datei startet ihn wieder, nach zwei gleichen Abstürzen
      // nicht mehr von selbst.
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False, 41000)),
        mName + 'von selbst beendet');
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, True, 41000)),
        mName + 'nach Abstürzen angehalten');
    finally
      mLife.Free;
    end;
    // Ohne Manager (abgebaut) startet nichts.
    mLife := nil;
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, False, 1000)), mName + 'abgebaut');
  end;
end;

procedure TDpccModeStateTests.EarlyStartLogLines;
var
  mLine: string;
  mVerdict: TDpccEarlyStartVerdict;
begin
  // Angestoßen: nur die Endung der Datei, weder Pfad noch Name; dazu die wirksame Betriebsart.
  mLine := TDpccModeState.EarlyStartLine('C:\Projekte\Geheim\Kunde.PAS', TDpccOperatingMode.Plugin);
  Assert.AreEqual('Frühstart: Start des Sprachservers angestoßen (Datei .pas im Editor angezeigt, Betriebsart ' +
    'Plugin)', mLine);
  Assert.IsFalse(ContainsText(mLine, 'Geheim') or ContainsText(mLine, 'Kunde') or ContainsText(mLine, '\'), mLine);
  Assert.AreEqual('Frühstart: Start des Sprachservers angestoßen (Datei .dpr im Editor angezeigt, Betriebsart ' +
    'Server)', TDpccModeState.EarlyStartLine('Werkzeug.dpr', TDpccOperatingMode.Server));
  // Ausgang: wann angestoßen und nach wie vielen ms bereit.
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, Sprachserver bereit nach 1840 ms',
    TDpccModeState.EarlyStartDoneLine(True, '21:15:07', 1840));
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, Start fehlgeschlagen oder verworfen nach 15020 ms',
    TDpccModeState.EarlyStartDoneLine(False, '21:15:07', 15020));
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, Start abgebrochen, bevor der Sprachserver bereit war',
    TDpccModeState.EarlyStartCancelledLine('21:15:07'));
  // Nicht angestoßen: der Grund; wo es nichts zu melden gibt, keine Zeile.
  Assert.AreEqual('Frühstart: nicht angestoßen (Betriebsart Aus)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.ModeOff));
  Assert.AreEqual('Frühstart: nicht angestoßen (keine Datei von dpcc angezeigt)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.NoFile));
  Assert.AreEqual('Frühstart: nicht angestoßen (Manager abgeschaltet)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.ManagerOff));
  Assert.AreEqual('Frühstart: nicht angestoßen (zurückgehalten)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.Held));
  Assert.AreEqual('', TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.Start), 'angestoßen');
  Assert.AreEqual('', TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.Running), 'läuft');
  Assert.AreEqual('', TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.Starting), 'startet');
  // Jedes Urteil hat einen eigenen Text.
  for mVerdict := Low(TDpccEarlyStartVerdict) to High(TDpccEarlyStartVerdict) do
  begin
    Assert.AreNotEqual('', TDpccModeState.EarlyStartText(mVerdict), IntToStr(Ord(mVerdict)));
  end;
end;

procedure TDpccModeStateTests.FirstRequestSentenceMatchesEarlyStart;
var
  mNone: TDpccOwnServerReading;
  mFacts: TDpccModeFacts;
  mLanguage: TDpccLanguage;
  mSentence: string;
begin
  mNone := Default(TDpccOwnServerReading);
  // Delphi 12, Plugin, DelphiLSP (PID 99) lebt daneben, der Sprachserver ist noch nicht angefordert.
  mFacts := ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, True, False, 0, False, 99, True,
    mNone).Facts;
  Assert.AreEqual(Ord(TDpccModeSituation.FirstRequest), Ord(TDpccModeState.Situation(mFacts)));
  Assert.AreEqual('Plugin gewählt; es antwortet noch DelphiLSP von Embarcadero, der eingebaute Sprachserver von ' +
    'dpcc startet, sobald eine Quelltextdatei im Editor angezeigt wird.',
    TDpccModeState.Sentence(mFacts, TDpccLanguage.German));
  Assert.AreEqual('Plugin selected; for now DelphiLSP from Embarcadero answers, the built-in language server of dpcc ' +
    'starts as soon as a source file is shown in the editor.', TDpccModeState.Sentence(mFacts, TDpccLanguage.English));
  // Der frühere Wortlaut kommt in keiner Sprache mehr vor.
  for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
  begin
    mSentence := TDpccModeState.Sentence(mFacts, mLanguage);
    Assert.IsFalse(ContainsText(mSentence, 'ersten Anfrage') or ContainsText(mSentence, 'first request'), mSentence);
  end;
  // Protokollzeile (nie übersetzt): der Fall heißt nach dem, worauf der Server jetzt wartet.
  Assert.IsTrue(EndsText('Fall wartet auf Datei', TDpccModeState.LogLine(mFacts)), TDpccModeState.LogLine(mFacts));
  // Dasselbe in der Betriebsart Server: Auch dpcc.LspServer.exe startet mit der ersten angezeigten Datei.
  mFacts := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, True, False, 0, False, 99, True,
    mNone).Facts;
  Assert.AreEqual(Ord(TDpccModeSituation.FirstRequest), Ord(TDpccModeState.Situation(mFacts)));
  Assert.AreEqual('Server gewählt; es antwortet noch DelphiLSP von Embarcadero, dpcc.LspServer.exe startet, sobald ' +
    'eine Quelltextdatei im Editor angezeigt wird.', TDpccModeState.Sentence(mFacts, TDpccLanguage.German));
  Assert.AreEqual('Server selected; for now DelphiLSP from Embarcadero answers, dpcc.LspServer.exe starts as soon ' +
    'as a source file is shown in the editor.', TDpccModeState.Sentence(mFacts, TDpccLanguage.English));
  Assert.IsTrue(EndsText('Fall wartet auf Datei', TDpccModeState.LogLine(mFacts)), TDpccModeState.LogLine(mFacts));
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccModeStateTests);

end.
