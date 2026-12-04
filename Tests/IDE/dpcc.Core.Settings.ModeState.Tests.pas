unit dpcc.Core.Settings.ModeState.Tests;

// Tests für den Stand der Betriebsart in der laufenden Sitzung (Auftrag MS, Schritt 1, dpcc.Core.Settings.ModeState),
// ohne IDE, Registry und Prozesse: wirksame Betriebsart je Version (Delphi 12 bis zum Neustart die vom Start, Delphi 13
// die gewählte), wer antwortet, Fall und IST-Satz als Tabelle mit allen Fällen (auch Fehlerfälle), Hinweiszeile zum
// Wechsel, alle Kombinationen der Angaben in beiden Sprachen (genau ein Satz, nennt die Wahl), Texttabelle und
// Protokollzeile. Seit Schritt 2: die Zeile nach einer geänderten Wahl (ChoiceHint, auch zurück auf die Betriebsart vom
// Start) und die Betriebsart, nach der die Umleitung entscheidet (RedirectMode). Seit Schritt 3a: die Messung
// (Rohwerte der Umleitung von Hand, Stand des eingebauten Servers aus einer durchgespielten Sitzung), die Ansage „Satz
// nur bei Änderung“ und die Protokollzeile, warum der eingebaute Server nicht startet. Frühstart: die Regel, wann der
// Start des eingebauten Servers beim Anzeigen einer Datei angestoßen wird, ihre Protokollzeilen und der Satz „startet,
// sobald eine Quelltextdatei im Editor angezeigt wird“ in beiden Sprachen.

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
    /// <summary>Schritt 3a, Messung: Aus den Rohwerten der Umleitung (Ersatz: von Hand gesetzt) entstehen die Angaben
    /// und der Satz für die wichtigen Lagen (Server wartet auf das erste Projekt, läuft, beendet, EXE fehlt, Umleitung
    /// fehlt, Aus, Wechsel ausstehend unter Delphi 12 und dieselbe Messung unter Delphi 13); ein Lebenszeichen ohne
    /// Prozessnummer zählt nicht.</summary>
    [Test]
    procedure ReadingFromHookGivesFacts;
    /// <summary>Schritt 3a, Messung: Stand des eingebauten Servers aus einer durchgespielten Sitzung
    /// (TDpccSessionLifecycle): nicht angefragt, startet, läuft neben DelphiLSP, von selbst beendet, nach Abstürzen
    /// angehalten, Sperrzeit nach einem Fehlschlag, Neuaufbau des Index, abgebaut, ohne Manager.</summary>
    [Test]
    procedure BuiltInFromLifecycle;
    /// <summary>Schritt 3a: Der eingebaute Server darf nur in der wirksamen Betriebsart Plugin und nie neben einem
    /// lebenden dpcc.LspServer.exe starten; Rangfolge läuft, startet, gesperrt, nicht angefragt.</summary>
    [Test]
    procedure BuiltInStateRules;
    /// <summary>Schritt 3a: Die Ansage nennt den Satz nur bei einer Änderung (nicht bei gleicher Messung, nicht bei
    /// anderer Sprache, nicht im Übergang „startet gerade“), die Protokollzeile bei jeder Änderung der Angaben;
    /// „beendet“ und ein Neustart mit anderer Prozessnummer sind Änderungen.</summary>
    [Test]
    procedure AnnouncerOnlyOnChange;
    /// <summary>Schritt 3a, ersetzter Text: Die Protokollzeile, warum der eingebaute Server nicht startet, nennt die
    /// wirksame Betriebsart und wer antwortet (nicht mehr „läuft noch“); leer, wenn er starten darf.</summary>
    [Test]
    procedure BuiltInBlockLineSaysWhatIs;
    /// <summary>Frühstart, Regel „jetzt anstoßen ja/nein“: nur in der wirksamen Betriebsart Plugin, nur mit einer
    /// angezeigten Datei von dpcc, nie neben einem lebenden dpcc.LspServer.exe, nicht bei laufendem oder startendem
    /// Server und nicht, solange der Start zurückgehalten ist; Rangfolge der Gründe.</summary>
    [Test]
    procedure EarlyStartRule;
    /// <summary>Frühstart mit einer durchgespielten Sitzung (TDpccSessionLifecycle): anstoßen, während des Starts
    /// nicht noch einmal, nach dem Start nicht mehr, nach einem Fehlschlag erst nach der Sperrzeit, nach dem Ende des
    /// Servers wieder.</summary>
    [Test]
    procedure EarlyStartFollowsLifecycle;
    /// <summary>Frühstart, Protokollzeilen: angestoßen (nur die Endung der Datei, kein Pfad), bereit nach n ms,
    /// fehlgeschlagen, abgebrochen, nicht angestoßen mit Grund; nie übersetzt.</summary>
    [Test]
    procedure EarlyStartLogLines;
    /// <summary>Der Satz für „Plugin, Server noch nicht angefordert“ passt zum Frühstart: „startet, sobald eine
    /// Quelltextdatei im Editor angezeigt wird“, deutsch und englisch; die Protokollzeile nennt den Fall „wartet auf
    /// Datei“.</summary>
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
     Text: 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald eine ' +
       'Quelltextdatei im Editor angezeigt wird.'),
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
       'startet, sobald eine Quelltextdatei im Editor angezeigt wird.'),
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

/// <summary>Messung, wie die Umleitung sie liefert (hier von Hand): Hook eingebaut, dpcc.LspServer.exe gefunden,
/// eingebauter Server ABuiltIn.</summary>
function ReadingOf(const AVersion: string; AChosen, AStart: TDpccOperatingMode; ARedirects, AServerPid: Integer;
  AServerRunning: Boolean; AOriginalPid: Integer; AOriginalRunning: Boolean;
  const ABuiltIn: TDpccBuiltInReading): TDpccModeReading;
begin
  Result := Default(TDpccModeReading);
  Result.Version := AVersion;
  Result.Chosen := AChosen;
  Result.StartMode := AStart;
  Result.HookInstalled := True;
  Result.ServerExeFound := True;
  Result.RedirectCount := ARedirects;
  Result.ServerPid := AServerPid;
  Result.ServerRunning := AServerRunning;
  Result.OriginalPid := AOriginalPid;
  Result.OriginalRunning := AOriginalRunning;
  Result.BuiltIn := ABuiltIn;
end;

function GermanOf(const AReading: TDpccModeReading): string;
begin
  Result := TDpccModeState.Sentence(AReading.Facts, TDpccLanguage.German);
end;

procedure TDpccModeStateTests.ReadingFromHookGivesFacts;
var
  mReading: TDpccModeReading;
  mFacts: TDpccModeFacts;
  mNone: TDpccBuiltInReading;
begin
  mNone := Default(TDpccBuiltInReading);
  // Delphi 12, Server: noch kein Projekt, die IDE hat ihren Sprachserver noch nicht gestartet.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 0, 0, False, 0, False, mNone);
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mFacts.Effective), 'wirksam');
  Assert.IsTrue(mFacts.HookInstalled and mFacts.ServerExeFound, 'Hook und EXE übernommen');
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked), Ord(mFacts.BuiltIn), 'eingebauter Server in Server gesperrt');
  Assert.AreEqual(Ord(TDpccModeSituation.FirstProject), Ord(TDpccModeState.Situation(mFacts)), 'Fall');
  Assert.AreEqual('Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.',
    GermanOf(mReading));
  // Umgeleitet gestartet und lebt.
  mReading.RedirectCount := 1;
  mReading.ServerPid := 4711;
  mReading.ServerRunning := True;
  mFacts := mReading.Facts;
  Assert.IsTrue(mFacts.RedirectedAlive, 'lebt');
  Assert.AreEqual(4711, mFacts.RedirectedPid, 'Prozessnummer');
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4711).', GermanOf(mReading));
  // Nach dem Start beendet.
  mReading.ServerRunning := False;
  Assert.AreEqual(Ord(TDpccModeSituation.Ended), Ord(TDpccModeState.Situation(mReading.Facts)), 'beendet');
  Assert.AreEqual('Server gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 4711) beendet ist; er ' +
    'startet wieder, wenn die Projektgruppe neu geöffnet wird.', GermanOf(mReading));
  // Ein Lebenszeichen ohne Prozessnummer zählt nicht (es gibt keinen Prozess, nach dem gefragt wurde).
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 0, 0, True, 0, True, mNone);
  mFacts := mReading.Facts;
  Assert.IsFalse(mFacts.RedirectedAlive or mFacts.OriginalAlive or mFacts.OriginalStarted, 'ohne Prozessnummer');
  // EXE fehlt: Das originale DelphiLSP antwortet.
  mReading.ServerExeFound := False;
  mReading.OriginalPid := 99;
  mReading.OriginalRunning := True;
  mFacts := mReading.Facts;
  Assert.IsTrue(mFacts.OriginalStarted and mFacts.OriginalAlive, 'DelphiLSP gestartet und lebt');
  Assert.AreEqual(99, mFacts.OriginalPid, 'Prozessnummer DelphiLSP');
  Assert.AreEqual('Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von ' +
    'Embarcadero.', GermanOf(mReading));
  // Umleitung nicht eingebaut.
  mReading.ServerExeFound := True;
  mReading.HookInstalled := False;
  Assert.AreEqual('Server gewählt; die Umleitung von dpcc ist nicht eingebaut, deshalb antwortet DelphiLSP von ' +
    'Embarcadero.', GermanOf(mReading));
  // Aus.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Off, TDpccOperatingMode.Off, 0, 0, False, 99, True, mNone);
  Assert.AreEqual('Aus gewählt; es antwortet DelphiLSP von Embarcadero.', GermanOf(mReading));
  // Delphi 12, Wechsel steht aus: Plugin gewählt, die Sitzung begann als Server.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, 1, 4711, True, 0, False, mNone);
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Server), Ord(mFacts.Effective), 'wirksam bleibt Server');
  Assert.AreEqual('Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4711), die Wahl gilt nach dem Neustart ' +
    'von Delphi 12.', GermanOf(mReading));
  // Dieselbe Messung unter Delphi 13: Plugin gilt schon, der Server der IDE bleibt bis zur nächsten Projektgruppe.
  mReading.Version := '37.0';
  mFacts := mReading.Facts;
  Assert.AreEqual(Ord(TDpccOperatingMode.Plugin), Ord(mFacts.Effective), 'Delphi 13: wirksam ist die gewählte');
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked), Ord(mFacts.BuiltIn), 'eingebauter Server wartet');
  Assert.AreEqual('Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 4711), bis die Projektgruppe neu ' +
    'geöffnet wird.', GermanOf(mReading));
end;

procedure TDpccModeStateTests.BuiltInFromLifecycle;
var
  mLife: TDpccSessionLifecycle;
  mGeneration: Cardinal;
  mBuiltIn: TDpccBuiltInReading;

  /// <summary>Delphi 12, Plugin, DelphiLSP (PID 99) lebt daneben; eingebauter Server aus mLife.</summary>
  function ReadNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccModeReading;
  begin
    Result := ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, 0, 0, False, 99, True,
      TDpccBuiltInReading.From(mLife, ASessionAlive, ACrashHeld, ANow));
  end;

  function StateNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccBuiltInServerState;
  begin
    Result := ReadNow(ASessionAlive, ACrashHeld, ANow).Facts.BuiltIn;
  end;

begin
  mLife := TDpccSessionLifecycle.Create;
  try
    // Noch keine Datei im Editor angezeigt, noch keine Anfrage.
    Assert.AreEqual(Ord(TDpccBuiltInServerState.NotRequested), Ord(StateNow(False, False, 1000)), 'Idle');
    Assert.AreEqual('Plugin gewählt; es antwortet noch DelphiLSP von Embarcadero, der eingebaute Sprachserver von ' +
      'dpcc startet, sobald eine Quelltextdatei im Editor angezeigt wird.', GermanOf(ReadNow(False, False, 1000)));
    // Start läuft.
    Assert.IsTrue(mLife.TryBeginStart(1000, mGeneration), 'Start beginnt');
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Starting), Ord(StateNow(False, False, 1100)), 'Starting');
    Assert.AreEqual('Plugin gewählt; es antwortet noch DelphiLSP von Embarcadero, der eingebaute Sprachserver von ' +
      'dpcc startet gerade.', GermanOf(ReadNow(False, False, 1100)));
    // Übernommen: läuft neben DelphiLSP.
    Assert.AreEqual(Ord(TDpccStartOutcome.Adopt), Ord(mLife.FinishStart(mGeneration, True, True, 2000)), 'übernommen');
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Running), Ord(StateNow(True, False, 2000)), 'Ready und lebt');
    Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von ' +
      'Embarcadero).', GermanOf(ReadNow(True, False, 2000)));
    // Bereit, aber der Prozess lebt nicht mehr: Die nächste Anfrage startet ihn wieder.
    Assert.AreEqual(Ord(TDpccBuiltInServerState.NotRequested), Ord(StateNow(False, False, 2100)), 'von selbst beendet');
    // Zweimal gleich abgestürzt: angehalten.
    mLife.SessionLost;
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked), Ord(StateNow(False, True, 2200)), 'nach Abstürzen');
    Assert.AreEqual('Plugin gewählt; es antwortet DelphiLSP von Embarcadero, weil der eingebaute Sprachserver von ' +
      'dpcc gesperrt ist.', GermanOf(ReadNow(False, True, 2200)));
    // Fehlgeschlagener Start: gesperrt, bis die Sperrzeit abgelaufen ist.
    Assert.IsTrue(mLife.TryBeginStart(3000, mGeneration), 'zweiter Start');
    Assert.AreEqual(Ord(TDpccStartOutcome.Failed), Ord(mLife.FinishStart(mGeneration, False, True, 4000, 'Fehler')),
      'fehlgeschlagen');
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked), Ord(StateNow(False, False, 5000)), 'Sperrzeit läuft');
    Assert.AreEqual(Ord(TDpccBuiltInServerState.NotRequested),
      Ord(StateNow(False, False, 4000 + TDpccSessionLifecycle.cRetryBlockMs)), 'Sperrzeit abgelaufen');
    // „Index neu aufbauen“: startet danach neu.
    Assert.IsTrue(mLife.TryBeginRebuild, 'Neuaufbau beginnt');
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Starting), Ord(StateNow(False, False, 60000)), 'Neuaufbau');
    mLife.EndRebuild;
    Assert.AreEqual(Ord(TDpccBuiltInServerState.NotRequested), Ord(StateNow(False, False, 60000)), 'Neuaufbau fertig');
    // Abgebaut: Es startet nichts mehr.
    mLife.Close;
    Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked), Ord(StateNow(False, False, 60000)), 'abgebaut');
  finally
    mLife.Free;
  end;
  // Ohne Manager.
  mBuiltIn := TDpccBuiltInReading.From(nil, True, False, 0);
  Assert.IsTrue(mBuiltIn.Held and not mBuiltIn.Running and not mBuiltIn.Starting, 'ohne Sitzung zurückgehalten');
  // Server gewählt und wirksam, der eingebaute Server läuft noch (Delphi 13 nach OK).
  mBuiltIn := Default(TDpccBuiltInReading);
  mBuiltIn.Running := True;
  Assert.AreEqual('Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc ihn beendet.',
    GermanOf(ReadingOf('37.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 0, 0, False, 0, False,
    mBuiltIn)));
end;

procedure TDpccModeStateTests.BuiltInStateRules;
var
  mMode: TDpccOperatingMode;
  mReading: TDpccBuiltInReading;
begin
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    Assert.IsTrue((mMode = TDpccOperatingMode.Plugin) = TDpccModeState.BuiltInMayStart(mMode, False),
      'ohne umgeleiteten Prozess: ' + TDpccOperatingModes.LogName(mMode));
    Assert.IsFalse(TDpccModeState.BuiltInMayStart(mMode, True),
      'neben dpcc.LspServer.exe nie: ' + TDpccOperatingModes.LogName(mMode));
  end;
  mReading := Default(TDpccBuiltInReading);
  Assert.AreEqual(Ord(TDpccBuiltInServerState.NotRequested),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Plugin, False, mReading)), 'Plugin, nichts');
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Plugin, True, mReading)), 'Plugin neben dpcc.LspServer.exe');
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Server, False, mReading)), 'Server');
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Off, False, mReading)), 'Aus');
  mReading.Held := True;
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Blocked),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Plugin, False, mReading)), 'zurückgehalten');
  // Ein laufender Start geht vor „gesperrt“, ein laufender Server vor allem (auch wo er nicht mehr starten dürfte).
  mReading.Starting := True;
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Starting),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Plugin, False, mReading)), 'startet');
  mReading.Running := True;
  Assert.AreEqual(Ord(TDpccBuiltInServerState.Running),
    Ord(TDpccModeState.BuiltInState(TDpccOperatingMode.Server, True, mReading)), 'läuft');
end;

procedure TDpccModeStateTests.AnnouncerOnlyOnChange;
const
  cPluginWaits = 'Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald ' +
    'eine Quelltextdatei im Editor angezeigt wird.';
var
  mAnnouncer: TDpccModeAnnouncer;
  mOut: TDpccModeAnnouncement;
  mReading, mPlugin: TDpccModeReading;
  mNone: TDpccBuiltInReading;
begin
  mNone := Default(TDpccBuiltInReading);
  mAnnouncer := Default(TDpccModeAnnouncer);
  // Erste Messung nach dem Start: der Zwischenstand „wartet auf das erste Projekt“.
  mReading := ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 0, 0, False, 0, False, mNone);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.',
    mOut.Sentence);
  Assert.IsTrue(StartsText('Betriebsart in Delphi 12 (23.0): gewählt Server, wirksam Server;', mOut.LogLine),
    mOut.LogLine);
  Assert.IsTrue(EndsText('Fall erstes Projekt', mOut.LogLine), mOut.LogLine);
  // Dieselbe Messung noch einmal: nichts, auch nicht in einer anderen Sprache.
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'keine Wiederholung');
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.English);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'andere Sprache ist keine Änderung');
  // Erstes Projekt: umgeleitet gestartet (Satz in der verlangten Sprache).
  mReading.RedirectCount := 1;
  mReading.ServerPid := 4711;
  mReading.ServerRunning := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.English);
  Assert.AreEqual('Server selected; dpcc.LspServer.exe (PID 4711) answers.', mOut.Sentence);
  Assert.IsTrue(ContainsText(mOut.LogLine, 'dpcc.LspServer.exe läuft (PID 4711)'), mOut.LogLine);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'läuft weiter: nichts');
  // Angaben ändern sich, der Satz nicht (ein DelphiLSP daneben): nur die Protokollzeile.
  mReading.OriginalPid := 99;
  mReading.OriginalRunning := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'Satz unverändert');
  Assert.IsTrue(ContainsText(mOut.LogLine, 'DelphiLSP läuft (PID 99)'), mOut.LogLine);
  // dpcc.LspServer.exe endet nach dem Start: „beendet“ erscheint, genau einmal.
  mReading.ServerRunning := False;
  mReading.OriginalRunning := False;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 4711) beendet ist; er ' +
    'startet wieder, wenn die Projektgruppe neu geöffnet wird.', mOut.Sentence);
  Assert.IsTrue(EndsText('Fall beendet', mOut.LogLine), mOut.LogLine);
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence + mOut.LogLine, 'beendet nur einmal');
  // Projektgruppe neu geöffnet: neuer Prozess.
  mReading.RedirectCount := 2;
  mReading.ServerPid := 4812;
  mReading.ServerRunning := True;
  mOut := mAnnouncer.Update(mReading.Facts, TDpccLanguage.German);
  Assert.AreEqual('Server gewählt; es antwortet dpcc.LspServer.exe (PID 4812).', mOut.Sentence);
  // Plugin unter Delphi 13: Der Übergang „startet gerade“ steht nicht im Reiter, nur im Protokoll.
  mAnnouncer.Reset;
  mPlugin := ReadingOf('37.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, 0, 0, False, 0, False, mNone);
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual(cPluginWaits, mOut.Sentence);
  mPlugin.BuiltIn.Starting := True;
  Assert.IsFalse(TDpccModeAnnouncer.Settled(mPlugin.Facts), 'Übergang');
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'Übergang nicht im Reiter');
  Assert.IsTrue(ContainsText(mOut.LogLine, 'eingebauter Server startet'), mOut.LogLine);
  // Start abgebrochen: zurück im schon gezeigten Stand, also nichts Neues im Reiter.
  mPlugin.BuiltIn.Starting := False;
  Assert.IsTrue(TDpccModeAnnouncer.Settled(mPlugin.Facts), 'steht fest');
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('', mOut.Sentence, 'derselbe Stand wie gezeigt');
  Assert.IsTrue(mOut.LogLine <> '', 'Protokollzeile zum Rückweg');
  // Nächster Start gelingt.
  mPlugin.BuiltIn.Starting := True;
  mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  mPlugin.BuiltIn.Starting := False;
  mPlugin.BuiltIn.Running := True;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.', mOut.Sentence);
  // Reset (neue Sitzung): Derselbe Stand wird wieder genannt.
  mAnnouncer.Reset;
  mOut := mAnnouncer.Update(mPlugin.Facts, TDpccLanguage.German);
  Assert.AreEqual('Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc.', mOut.Sentence);
  Assert.IsTrue(mOut.LogLine <> '', 'Protokollzeile nach Reset');
end;

procedure TDpccModeStateTests.BuiltInBlockLineSaysWhatIs;
var
  mNone: TDpccBuiltInReading;
  mLine: string;
begin
  mNone := Default(TDpccBuiltInReading);
  // Betriebsart Server, dpcc.LspServer.exe antwortet: der Normalfall, kein „läuft noch“.
  mLine := TDpccModeState.BuiltInBlockLine(ReadingOf('23.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 1,
    4711, True, 0, False, mNone).Facts);
  Assert.AreEqual('Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID 4711) ' +
    'an Stelle von DelphiLSP', mLine);
  Assert.IsFalse(ContainsText(mLine, 'läuft noch'), mLine);
  // Delphi 12, Plugin nur gewählt: Die Zeile nennt die wirksame Betriebsart und ab wann die Wahl gilt.
  mLine := TDpccModeState.BuiltInBlockLine(ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, 1,
    4711, True, 0, False, mNone).Facts);
  Assert.AreEqual('Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID 4711) ' +
    'an Stelle von DelphiLSP; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12', mLine);
  // Server, noch kein Projekt.
  mLine := TDpccModeState.BuiltInBlockLine(ReadingOf('37.0', TDpccOperatingMode.Server, TDpccOperatingMode.Server, 0,
    0, False, 0, False, mNone).Facts);
  Assert.AreEqual('Eingebauter Server startet nicht: Betriebsart Server, dort antwortet dpcc.LspServer.exe an Stelle ' +
    'von DelphiLSP (Stand: erstes Projekt)', mLine);
  // Delphi 13, Plugin gilt schon, der Server der IDE lebt noch.
  mLine := TDpccModeState.BuiltInBlockLine(ReadingOf('37.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Server, 1,
    4711, True, 0, False, mNone).Facts);
  Assert.AreEqual('Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID 4711) an ' +
    'Stelle von DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)', mLine);
  // Aus.
  mLine := TDpccModeState.BuiltInBlockLine(ReadingOf('37.0', TDpccOperatingMode.Off, TDpccOperatingMode.Off, 0, 0,
    False, 99, True, mNone).Facts);
  Assert.AreEqual('Eingebauter Server startet nicht: Betriebsart ' +
    TDpccOperatingModes.LogName(TDpccOperatingMode.Off) + ', dort antwortet DelphiLSP', mLine);
  // Plugin ohne umgeleiteten Prozess: Er darf starten, keine Zeile.
  Assert.AreEqual('', TDpccModeState.BuiltInBlockLine(ReadingOf('23.0', TDpccOperatingMode.Plugin,
    TDpccOperatingMode.Plugin, 0, 0, False, 99, True, mNone).Facts), 'darf starten');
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
  // Plugin, Datei von dpcc angezeigt, nichts läuft: jetzt anstoßen.
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(TDpccModeState.EarlyStart(EarlyFacts(
    TDpccOperatingMode.Plugin))), 'Plugin mit Datei');
  // Aus und Server: nie, was auch sonst gilt.
  for mMode := Low(TDpccOperatingMode) to High(TDpccOperatingMode) do
  begin
    if mMode <> TDpccOperatingMode.Plugin then
    begin
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NotPlugin), Ord(TDpccModeState.EarlyStart(EarlyFacts(mMode))),
        TDpccOperatingModes.LogName(mMode));
      mFacts := EarlyFacts(mMode);
      mFacts.BuiltIn.Running := True;
      Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NotPlugin), Ord(TDpccModeState.EarlyStart(mFacts)),
        TDpccOperatingModes.LogName(mMode) + ', läuft noch');
    end;
  end;
  // Nicht beim Laden des Packages allein: ohne angezeigte Datei von dpcc startet nichts.
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.FileHandled := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NoFile), Ord(TDpccModeState.EarlyStart(mFacts)), 'keine Datei');
  // Manager von der IDE abgeschaltet oder abgebaut.
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.ManagerEnabled := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ManagerOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Manager aus');
  // Nie neben einem lebenden dpcc.LspServer.exe (Delphi 13 gleich nach dem Wechsel auf Plugin).
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.RedirectedAlive := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.RedirectAlive), Ord(TDpccModeState.EarlyStart(mFacts)),
    'umgeleiteter Prozess lebt');
  // Läuft schon, startet schon, zurückgehalten: kein zweiter Anstoß.
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.BuiltIn.Running := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(TDpccModeState.EarlyStart(mFacts)), 'läuft');
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.BuiltIn.Starting := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(TDpccModeState.EarlyStart(mFacts)), 'startet');
  mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
  mFacts.BuiltIn.Held := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(TDpccModeState.EarlyStart(mFacts)), 'zurückgehalten');
  // Rangfolge: Manager vor Betriebsart vor Datei vor umgeleitetem Prozess vor läuft vor startet vor zurückgehalten.
  mFacts := EarlyFacts(TDpccOperatingMode.Server);
  mFacts.ManagerEnabled := False;
  mFacts.FileHandled := False;
  mFacts.RedirectedAlive := True;
  mFacts.BuiltIn.Running := True;
  mFacts.BuiltIn.Starting := True;
  mFacts.BuiltIn.Held := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.ManagerOff), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 1');
  mFacts.ManagerEnabled := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NotPlugin), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 2');
  mFacts.Effective := TDpccOperatingMode.Plugin;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.NoFile), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 3');
  mFacts.FileHandled := True;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.RedirectAlive), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 4');
  mFacts.RedirectedAlive := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 5');
  mFacts.BuiltIn.Running := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 6');
  mFacts.BuiltIn.Starting := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(TDpccModeState.EarlyStart(mFacts)), 'Rang 7');
  mFacts.BuiltIn.Held := False;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(TDpccModeState.EarlyStart(mFacts)), 'nichts hindert mehr');
end;

procedure TDpccModeStateTests.EarlyStartFollowsLifecycle;
var
  mLife: TDpccSessionLifecycle;
  mGeneration: Cardinal;

  /// <summary>Urteil für Plugin mit angezeigter Datei beim Stand von mLife.</summary>
  function VerdictNow(ASessionAlive, ACrashHeld: Boolean; ANow: UInt64): TDpccEarlyStartVerdict;
  var
    mFacts: TDpccEarlyStartFacts;
  begin
    mFacts := EarlyFacts(TDpccOperatingMode.Plugin);
    mFacts.BuiltIn := TDpccBuiltInReading.From(mLife, ASessionAlive, ACrashHeld, ANow);
    Result := TDpccModeState.EarlyStart(mFacts);
  end;

begin
  mLife := TDpccSessionLifecycle.Create;
  try
    // Erste Datei angezeigt, noch nichts gestartet.
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False, 1000)), 'Idle');
    // Der Start läuft: Ein Wechsel des Reiters stößt nicht noch einmal an.
    Assert.IsTrue(mLife.TryBeginStart(1000, mGeneration), 'Start beginnt');
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Starting), Ord(VerdictNow(False, False, 1100)), 'Starting');
    // Fehlgeschlagen: zurückgehalten bis zum Ende der Sperrzeit, danach wieder.
    Assert.AreEqual(Ord(TDpccStartOutcome.Failed), Ord(mLife.FinishStart(mGeneration, False, True, 2000, 'Fehler')),
      'fehlgeschlagen');
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, False, 2100)), 'Sperrzeit');
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False,
      2000 + TDpccSessionLifecycle.cRetryBlockMs + 1)), 'Sperrzeit vorbei');
    // Zweiter Versuch gelingt: läuft, kein weiterer Anstoß.
    Assert.IsTrue(mLife.TryBeginStart(2000 + TDpccSessionLifecycle.cRetryBlockMs + 1, mGeneration), 'zweiter Start');
    Assert.AreEqual(Ord(TDpccStartOutcome.Adopt), Ord(mLife.FinishStart(mGeneration, True, True, 40000)),
      'übernommen');
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Running), Ord(VerdictNow(True, False, 40100)), 'läuft');
    // Der Server endete von selbst: Die nächste angezeigte Datei startet ihn wieder, nach zwei gleichen Abstürzen
    // nicht mehr von selbst.
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Start), Ord(VerdictNow(False, False, 41000)), 'von selbst beendet');
    Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, True, 41000)), 'nach Abstürzen angehalten');
  finally
    mLife.Free;
  end;
  // Ohne Manager (abgebaut) startet nichts.
  mLife := nil;
  Assert.AreEqual(Ord(TDpccEarlyStartVerdict.Held), Ord(VerdictNow(False, False, 1000)), 'abgebaut');
end;

procedure TDpccModeStateTests.EarlyStartLogLines;
var
  mLine: string;
  mVerdict: TDpccEarlyStartVerdict;
begin
  // Angestoßen: nur die Endung der Datei, weder Pfad noch Name.
  mLine := TDpccModeState.EarlyStartLine('C:\Projekte\Geheim\Kunde.PAS');
  Assert.AreEqual('Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt, ' +
    'Betriebsart Plugin)', mLine);
  Assert.IsFalse(ContainsText(mLine, 'Geheim') or ContainsText(mLine, 'Kunde') or ContainsText(mLine, '\'), mLine);
  Assert.AreEqual('Frühstart: Start des eingebauten Servers angestoßen (Datei .dpr im Editor angezeigt, ' +
    'Betriebsart Plugin)', TDpccModeState.EarlyStartLine('Werkzeug.dpr'));
  // Ausgang: wann angestoßen und nach wie vielen ms bereit.
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, eingebauter Server bereit nach 1840 ms',
    TDpccModeState.EarlyStartDoneLine(True, '21:15:07', 1840));
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, Start fehlgeschlagen oder verworfen nach 15020 ms',
    TDpccModeState.EarlyStartDoneLine(False, '21:15:07', 15020));
  Assert.AreEqual('Frühstart: angestoßen um 21:15:07, Start abgebrochen, bevor der eingebaute Server bereit war',
    TDpccModeState.EarlyStartCancelledLine('21:15:07'));
  // Nicht angestoßen: der Grund; wo es nichts zu melden gibt, keine Zeile.
  Assert.AreEqual('Frühstart: nicht angestoßen (Betriebsart nicht Plugin)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.NotPlugin));
  Assert.AreEqual('Frühstart: nicht angestoßen (dpcc.LspServer.exe läuft)',
    TDpccModeState.EarlyStartSkipLine(TDpccEarlyStartVerdict.RedirectAlive));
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
  mNone: TDpccBuiltInReading;
  mFacts: TDpccModeFacts;
  mLanguage: TDpccLanguage;
  mSentence: string;
begin
  mNone := Default(TDpccBuiltInReading);
  // Delphi 12, Plugin, DelphiLSP (PID 99) lebt daneben, der eingebaute Server ist noch nicht angefordert.
  mFacts := ReadingOf('23.0', TDpccOperatingMode.Plugin, TDpccOperatingMode.Plugin, 0, 0, False, 99, True,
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
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccModeStateTests);

end.
