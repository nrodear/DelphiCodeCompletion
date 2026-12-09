Deutsch | [English](../en/installation.md) | [Français](../fr/installation.md)

# Installation

[Übersicht](index.md) › Installation

## Voraussetzungen

- Delphi 13 / RAD Studio 37.0 oder Delphi 12 / RAD Studio 23.0. Für den eigenen Bau unter Delphi 12 siehe
  [Bauen für Delphi 12](#bauen-für-delphi-12).
- Plattform Win32. Die IDE ist ein 32-Bit-Prozess, das Plugin ist deshalb ein Win32-Package. Die 64-Bit-IDE von
  Delphi 13 (`bin64\bds.exe`) wird nicht unterstützt.
- Am einfachsten ist das fertige Setup aus dem GitHub-Release, siehe
  [Mit dem Setup installieren](#mit-dem-setup-installieren). Dann ist kein Bauen nötig, und die folgenden Abschnitte
  bis dorthin entfallen.
- Für den eigenen Bau: der Quelltext von dpcc. Die BPLs entstehen aus der Projektgruppe; aus ihnen lässt sich auch
  ein Setup erzeugen, siehe [Setup selbst erzeugen](#setup-selbst-erzeugen).

## Bauen

1. `dpcc_d13.groupproj` in der IDE öffnen.
2. Plattform Win32, Konfiguration Debug.
3. Alle Projekte der Gruppe bauen. Die Reihenfolge ergibt sich aus den Abhängigkeiten der Gruppe.

Die Ausgabe liegt unter `Output\Win32\Debug`:

| Ordner | Inhalt |
|---|---|
| `Bpl` | die acht BPLs mit der Endung `370` (Package-Version von Delphi 13), darunter das Plugin `dpcc.Plugin370.bpl` |
| `Dcp` | die DCP-Dateien der Packages |
| `Dcu` | die DCUs, je Projekt ein Unterordner |
| `Bin` | das Testprogramm `dpcc.Completion.Tests.exe` und der LSP-Server `dpcc.LspServer.exe` (32 Bit) |

Die 64-Bit-EXE des LSP-Servers entsteht nicht im Gruppenbau, siehe [LSP-Server](#lsp-server).

Der Kommandozeilen-Compiler (`dcc32`, MSBuild) ist in den Editionen Community und Starter gesperrt; dort in der IDE
bauen. Mehr dazu unter [Entwicklung](development.md).

### Bauen für Delphi 12

Für Delphi 12 (RAD Studio 23.0) gibt es die Gruppe `dpcc_d12.groupproj` mit denselben acht Packages, ohne das
Testprogramm: Die Tests laufen nur unter Delphi 13.

1. `dpcc_d12.groupproj` in der IDE von Delphi 12 öffnen.
2. Plattform Win32, Konfiguration **D12** für alle acht Projekte (**Projekt › Konfigurationsverwaltung**).
3. Alle Projekte der Gruppe bauen.

Die Konfiguration D12 erbt alle Einstellungen von Debug und baut in einen eigenen Ordner (`Output\Win32\D12`). So
überschreiben sich die Dateien der beiden Versionen nicht. Delphi 12 nie mit der Konfiguration Debug bauen: Es
schreibt sonst in die Ordner von Delphi 13 (dann `dpcc_d13.groupproj` unter Delphi 13 neu bauen). Mehr dazu unter
[Entwicklung](development.md).

| | Delphi 13 | Delphi 12 |
|---|---|---|
| Gruppe | `dpcc_d13.groupproj` | `dpcc_d12.groupproj` |
| Konfiguration | Debug | D12 |
| Ausgabe | `Output\Win32\Debug` | `Output\Win32\D12` |
| Plugin | `dpcc.Plugin370.bpl` | `dpcc.Plugin290.bpl` |
| übrige BPLs | `dpcc.Text370.bpl` … `dpcc.UI370.bpl` | `dpcc.Text290.bpl` … `dpcc.UI290.bpl` |
| PATH der IDE | `…\Output\Win32\Debug\Bpl` | `…\Output\Win32\D12\Bpl` |
| Registry der IDE | `HKCU\Software\Embarcadero\BDS\37.0` | `HKCU\Software\Embarcadero\BDS\23.0` |
| `Tools\IdePath.ps1` | ohne `-BdsVersion` | `-BdsVersion 23.0` |
| Tests | ja | nein |

Installieren und PATH wie unten, nur mit den Namen und Ordnern aus der Spalte Delphi 12: In der IDE von Delphi 12
`Output\Win32\D12\Bpl\dpcc.Plugin290.bpl` hinzufügen (die IDE trägt es unter
`HKCU\Software\Embarcadero\BDS\23.0\Known Packages` ein) und `…\Output\Win32\D12\Bpl` in den PATH der
IDE von Delphi 12 setzen.

## Installieren

1. In der IDE **Komponenten › Packages installieren** öffnen.
2. **Hinzufügen** wählen und `Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl` öffnen.
3. Die IDE zeigt das Package mit der Beschreibung „dpcc - Delphi Pascal Code Completion“.

Installiert wird nur `dpcc.Plugin370.bpl`. Es braucht zur Laufzeit sieben weitere BPLs (unter Delphi 12 mit der
Endung `290` statt `370`):

| BPL | Aufgabe |
|---|---|
| `dpcc.Text370.bpl` | Texthilfen, nur RTL |
| `dpcc.WinBase370.bpl` | RTL und Windows-API |
| `dpcc.Common370.bpl` | Parser, Index, LSP-Teile, ohne Windows und VCL |
| `dpcc.Windows370.bpl` | Windows-spezifische Teile, ohne VCL |
| `dpcc.Server370.bpl` | der Completion-Server, läuft im IDE-Prozess |
| `dpcc.Core370.bpl` | Logik des Plugins, ohne VCL und ToolsAPI |
| `dpcc.UI370.bpl` | VCL-Oberfläche des Plugins |

Die IDE lädt diese BPLs mit. Windows sucht sie aber nicht im Ordner der Plugin-BPL, sondern über den PATH.
Der Ordner `Output\Win32\Debug\Bpl` muss deshalb im PATH der IDE stehen.

Frühere Stände hießen `dpcc.IDE.Base370.bpl` bzw. `dpcc.IDE.Base290.bpl`. Ist ein solcher Eintrag noch installiert,
ihn unter **Komponenten › Packages installieren** entfernen, bevor `dpcc.Plugin370.bpl` hinzukommt: beide zusammen
ließen die IDE beim Start scheitern. Das Setup räumt den alten Eintrag selbst ab.

## PATH der IDE setzen

Der Eintrag gehört in die PATH-Überschreibung der IDE, nicht in den PATH von Windows. Die IDE speichert die
Überschreibung in der Registry unter `HKCU\Software\Embarcadero\BDS\37.0\Environment Variables`, Wert `PATH`.

Beispiel, wenn das Repo unter `D:\src\DelphiCodeCompletion` liegt:

```
D:\src\DelphiCodeCompletion\Output\Win32\Debug\Bpl;$(PATH)
```

### Von Hand in der IDE

1. **Tools › Optionen › IDE › Umgebungsvariablen** öffnen.
2. Unter **Benutzerdefinierte Überschreibungen** auf **Neu** klicken oder einen vorhandenen Eintrag `PATH`
   bearbeiten.
3. Variable `PATH`. Wert: der BPL-Ordner vorne, danach `;$(PATH)`. Ein vorhandener Wert bleibt erhalten; der
   BPL-Ordner wird nur vorangestellt.
4. Mit OK schließen und die IDE neu starten.

### Per Skript

`Tools\IdePath.ps1` prüft und setzt denselben Eintrag. Aus dem Repo-Ordner aufrufen. Die IDE vorher schließen;
Änderungen wirken erst beim nächsten Start der IDE.

```powershell
powershell -NoProfile -File Tools\IdePath.ps1                 # Zustand anzeigen
powershell -NoProfile -File Tools\IdePath.ps1 -Action Add     # BPL-Ordner eintragen
powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove  # Eintrag wieder entfernen
```

| Aktion | Wirkung |
|---|---|
| `Status` (Vorgabe) | Zeigt den PATH-Wert, den BPL-Ordner, jede erwartete BPL mit Datum, die installierten dpcc-Packages (Known Packages) und laufende IDE-Instanzen. Ändert nichts. |
| `Check` | Wie `Status`, aber nur die Ergebniszeile. Für Skripte. |
| `Add` | Trägt den BPL-Ordner ein: vor `$(PATH)`, wenn der Wert `$(PATH)` enthält, sonst am Ende; ohne Wert als `<Ordner>;$(PATH)`. Sichert den bisherigen Wert unter `HKCU\Software\dpcc\IdePlugin`, Wert `PathOverrideBackup`. |
| `Remove` | Entfernt den BPL-Ordner aus dem PATH-Wert. Andere Teile des Werts bleiben. Die Sicherung spielt es nicht zurück. |

| Parameter | Vorgabe | Bedeutung |
|---|---|---|
| `-Action` | `Status` | `Status`, `Check`, `Add` oder `Remove` |
| `-BdsVersion` | `37.0` | Version der IDE in der Registry; `23.0` für Delphi 12 |
| `-BplDir` | `Output\Win32\Debug\Bpl` im Repo, mit `-BdsVersion 23.0` `Output\Win32\D12\Bpl` | anderer BPL-Ordner |

Exit-Code von `Status` und `Check`:

| Code | Bedeutung |
|---|---|
| 0 | Eintrag vorhanden, alle BPLs da |
| 1 | Eintrag fehlt; Abhilfe `-Action Add` |
| 2 | BPL-Ordner oder BPLs fehlen; erst die Gruppe bauen |

## Mit dem Setup installieren

Statt dpcc zu bauen und Package und PATH von Hand einzutragen, nimmt man das Setup (Inno Setup). Es installiert dpcc
für den aktuellen Benutzer, ohne Administratorrechte, wahlweise in Delphi 12 und Delphi 13 (jeweils die 32-Bit-IDE).

1. `dpccSetup-<Version>.exe` aus dem neuesten GitHub-Release herunterladen:
   <https://github.com/nrodear/DelphiCodeCompletion/releases/latest> (für 0.1.0 `dpccSetup-0.1.0.0.exe`). Wer das
   Setup selbst erzeugen will: siehe [Setup selbst erzeugen](#setup-selbst-erzeugen).
2. Alle Delphi-Instanzen schließen und `dpccSetup-<Version>.exe` ausführen. Zur Auswahl stehen nur die Delphi-
   Versionen, die das Setup findet, und die Komponente „LSP-Server dpcc.LspServer.exe (für die Betriebsart „Server“,
   32 und 64 Bit)“. Sie ist vorgewählt und lässt sich abwählen.

Das Setup kopiert je Version die acht BPLs nach `%LOCALAPPDATA%\Programs\dpcc\bpl\d12` bzw. `…\bpl\d13`, trägt
`dpcc.Plugin290.bpl` bzw. `dpcc.Plugin370.bpl` unter `Known Packages` der IDE ein und setzt seinen BPL-Ordner
vorn in den PATH der IDE. Mit der Komponente LSP-Server legt es `dpcc.LspServer.exe` nach
`%LOCALAPPDATA%\Programs\dpcc\server\win32` und, nur auf 64-Bit-Windows, nach `…\server\win64`. Wer die Komponente
bei einem erneuten Setup abwählt, wird die EXEs los. Eine Registrierung eines eigenen Baus (etwa aus
`Output\Win32\Debug\Bpl`) ersetzt es nach einem Hinweis: beide zusammen ließen die IDE beim Start scheitern. Läuft
Delphi, bricht es ab.

Nach der Installation gilt die Betriebsart Server (ohne die Komponente LSP-Server Plugin), je Delphi-Version
getrennt; das Setup wählt keine Betriebsart, dpcc stellt sie beim ersten Start.
Siehe [Beim ersten Start](#beim-ersten-start).

Deinstalliert wird über **Apps** von Windows oder den Startmenü-Eintrag
**Delphi Pascal Code Completion › dpcc deinstallieren**. Vorher wie unter [Deinstallieren](#deinstallieren), Schritt 1,
die Betriebsart „Aus“ wählen; ist dpcc noch Code-Insight-Anbieter, fragt der Deinstaller nach. Er entfernt die
Registrierung, sein PATH-Segment und die Dateien, auch `dpcc.LspServer.exe`; Einstellungen, Daten und Cache bleiben.
Einzelheiten: [installer/README_Installer.md](../../installer/README_Installer.md).

### Setup selbst erzeugen

Aus den gebauten BPLs lässt sich das Setup selbst erzeugen (Inno Setup 6):

1. Beide Gruppen bauen: `dpcc_d13.groupproj` (Konfiguration Debug) und `dpcc_d12.groupproj` (Konfiguration D12),
   siehe oben, dazu die 64-Bit-EXE des LSP-Servers (siehe [LSP-Server](#lsp-server)).
2. Das Setup erzeugen, aus dem Repo-Ordner:

   ```powershell
   powershell -NoProfile -File Tools\Build-Setup.ps1 -DryRun   # nur prüfen, nichts anlegen
   powershell -NoProfile -File Tools\Build-Setup.ps1           # installer\Output\dpccSetup-<Version>.exe
   ```

   Neben dem Setup entsteht `installer\Output\dpcc.LspServer-<Version>.zip` (siehe [LSP-Server](#lsp-server)).
3. Das Setup wie oben ausführen.

## LSP-Server

`dpcc.LspServer.exe` braucht nur die Betriebsart Server: Das Plugin startet die EXE dort selbst als eigenen Prozess
(siehe [LSP-Server](lsp-server.md)). Fehlt sie, arbeitet der eingebaute Sprachserver. Es gibt drei Wege zur EXE:

- **Setup**: Komponente „LSP-Server“ (Vorgabe), siehe oben.
- **ZIP**: `dpcc.LspServer-<Version>.zip` (im GitHub-Release neben dem Setup) enthält `win32\dpcc.LspServer.exe`, `win64\dpcc.LspServer.exe` und
  `LIESMICH.txt`. Eine der beiden EXEs neben das Plugin legen (in den Ordner von `dpcc.Plugin290.bpl` bzw.
  `dpcc.Plugin370.bpl`) oder die Ordner `win64` und `win32` nach `%LOCALAPPDATA%\Programs\dpcc\server` entpacken
  (beim Setup-Aufbau). Auf 64-Bit-Windows die 64-Bit-EXE nehmen; das Plugin in der 32-Bit-IDE startet sie.
- **Eigener Bau**: Die 32-Bit-EXE entsteht im Gruppenbau `dpcc_d13.groupproj` (Projekt
  `Application\dpcc.LspServer.dproj`, Win32, Debug, Ausgabe `Output\Win32\Debug\Bin`). Die 64-Bit-EXE in einem
  eigenen Schritt in Delphi 13: `Application\dpcc.LspServer.dproj` öffnen, Zielplattform **Windows 64-Bit**,
  Konfiguration Debug, **Erzeugen**. Die Ausgabe liegt unter `Output\Win64\Debug\Bin`. Dort findet das Plugin sie
  von selbst.

Wo das Plugin die EXE sucht, steht unter [LSP-Server](lsp-server.md#wo-dpcc-die-exe-sucht). Ob sie gefunden wird,
zeigt die Seite dpcc: Ohne EXE ist „Server“ grau. Plugin und EXE aus demselben Stand installieren; weicht die
Version der EXE ab, nennt eine Zeile im Reiter **dpcc** und in `dpcc.log` beide Versionen, der Server arbeitet
trotzdem.

## Prüfen, ob dpcc geladen ist

- Der Startbildschirm und der Info-Dialog der IDE nennen „dpcc 0.1.0“ (nur Text, ohne Bild).
- Unter **Tools › Optionen › Drittanbieter** steht der Knoten **dpcc**.
- Das Protokoll `%LOCALAPPDATA%\dpcc\Logs\dpcc.log` enthält die Zeile „dpcc angemeldet (Code Completion)“.
- In den Betriebsarten Plugin und Server öffnet Strg+Leertaste in einer `.pas`-Datei die Liste von dpcc. Sie zeigt
  je Zeile die Art als Wort, den Namen fett und die Signatur.
- Der Reiter **dpcc** im Meldungsfenster und die Seite dpcc nennen, wer antwortet, etwa „Server gewählt; es antwortet
  dpcc.LspServer.exe (PID 1234, gestartet von dpcc).“ In der Betriebsart Server steht `dpcc.LspServer.exe` zudem im
  Task-Manager als Kindprozess unter `bds.exe`.

## Beim ersten Start

- Den Sprachserver startet dpcc in den Betriebsarten Plugin und Server, sobald eine Quelltextdatei im Editor angezeigt
  wird, im Hintergrund und ohne dass die IDE wartet: in Server den eigenen Prozess `dpcc.LspServer.exe`, in Plugin
  den eingebauten. Danach baut er den Index auf. Der erste Aufbau kann bei großen Installationen einige Minuten
  dauern, weil er auch die Bibliothek einliest. Danach kommt das meiste aus dem Cache. Siehe
  [Index und Cache](index-cache.md).
- Nach der Installation gilt die Betriebsart Server, ohne `dpcc.LspServer.exe` (Komponente „LSP-Server“ abgewählt)
  Plugin. Für die IDE ist beides dasselbe: Gibt es für die Delphi-Version noch keinen gespeicherten Wert (auch nicht
  den früheren Hauptschalter), stellt dpcc in Delphi 13 den Anbieter auf dpcc und die nötigen Schalter der IDE (Help
  Insight, Kurzhinweise, Verzögerung). Das wirkt nach dem Neustart von Delphi; das Meldungsfenster nennt es. Bis
  dahin kommt die Liste nach „.“ noch von DelphiLSP. In Delphi 12 bleibt der Anbieter DelphiLSP: Die Fenster von dpcc
  erscheinen gleich daneben, die Schalter (dort auch „Automatisch aufrufen“ und „Code-Parameter“ aus) gelten nach
  dem Neustart.
- War die frühere Betriebsart Server gespeichert (Umleitung des Starts von `DelphiLSP.exe`), überführt dpcc die
  Optionen der IDE beim ersten Start einmal auf den Stand der Betriebsart Plugin (siehe
  [LSP-Server](lsp-server.md#was-sich-geändert-hat)).
- Eine gespeicherte Betriebsart (auch der frühere Hauptschalter) gilt weiter; ein Update ändert sie nicht.
- Eine andere Betriebsart wählt man unter **Tools › Optionen › Drittanbieter › dpcc**: „Aus“ (Delphi ohne dpcc),
  „Plugin“ (eigene Liste, Tooltip und Parameter-Hint von dpcc; in Delphi 13 ist dpcc dafür der Code-Insight-Anbieter,
  in Delphi 12 arbeitet es neben DelphiLSP) oder „Server“ (dieselben Fenster wie Plugin, der Sprachserver läuft als
  eigener Prozess `dpcc.LspServer.exe`). Siehe [Einstellungen](settings.md#betriebsart) und
  [Was dpcc an der IDE umstellt](settings.md#was-dpcc-an-der-ide-umstellt).

## Aktualisieren

Mit dem Setup installiert: alle Delphi-Instanzen schließen und das Setup der neuen Version ausführen; es installiert
über die vorhandene Installation.

Selbst gebaut:

1. Den neuen Stand holen.
2. Die Gruppe neu bauen (siehe oben).
3. Die IDE neu starten.

Baut man die Gruppe in der IDE, in der dpcc installiert ist, entlädt die IDE das Plugin dabei. dpcc meldet sich
dafür Schritt für Schritt ab. Ein Neustart der IDE danach ist der sichere Weg.

Ältere Stände bauten die sieben Laufzeit-Packages ohne Endung (`dpcc.Text.bpl` … `dpcc.UI.bpl`). Nach dem ersten
Neubau liegen diese Dateien noch im BPL-Ordner; das Plugin lädt sie nicht mehr, sie können weg.

## Deinstallieren

1. Damit dpcc den Anbieter und die Schalter der IDE zurückgibt: unter **Tools › Optionen › Drittanbieter › dpcc**
   die Betriebsart „Aus“ wählen, mit **OK** schließen und Delphi einmal neu starten. dpcc stellt dann den Anbieter
   zurück (Vorgabe DelphiLSP; in Delphi 12 ist er das schon) und dreht seine Schalter zurück. Das gilt je
   Delphi-Version.
2. **Komponenten › Packages installieren** öffnen, „dpcc - Delphi Pascal Code Completion“ wählen und **Entfernen**.
3. Die IDE schließen.
4. Den PATH-Eintrag entfernen: `powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove` oder von Hand unter
   **Tools › Optionen › IDE › Umgebungsvariablen**.

Was danach noch liegt und von Hand gelöscht werden kann:

| Ort | Inhalt |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | Einstellungen (auch `OperatingMode <Version>` und ein früheres `Enabled`), Merker für die IDE-Schalter, `PathOverrideBackup` |
| `%APPDATA%\dpcc` | `settings.json`, `usage.json` (Verlauf), `favorites.json` (Favoriten), aus älteren Versionen `settings-history.json` |
| `%LOCALAPPDATA%\dpcc` | `Logs` (Protokoll), `Index` (Index-Caches) |
| `%LOCALAPPDATA%\dpcc.LspServer` | Caches und Protokoll von `dpcc.LspServer.exe`, falls die Betriebsart Server lief (siehe [LSP-Server](lsp-server.md#ablage)) |
| BPL-Ordner | `dpcc.IDE.Expert370.log`, falls das Diagnoseprotokoll an war |

Hat man Schritt 1 ausgelassen, bleibt eventuell dpcc als Anbieter eingetragen (Delphi 13), und Help Insight, die
Kurzhinweise und der Wert-Tooltip der IDE bleiben aus, in Delphi 12 auch „Automatisch aufrufen“ und
„Code-Parameter“. Dann in den Code-Insight-Optionen der IDE DelphiLSP wählen und die Schalter wieder einschalten.
Die Registry-Orte stehen unter [Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).
