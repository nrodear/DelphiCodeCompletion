Deutsch | [English](../en/installation.md) | [Français](../fr/installation.md)

# Installation

[Übersicht](index.md) › Installation

## Drei Wege

dpcc lässt sich auf drei Wegen einrichten. Die Dateien liegen im
[GitHub-Release](https://github.com/nrodear/DelphiCodeCompletion/releases/latest).

| Weg | Datei | Für wen |
|---|---|---|
| Setup | `dpccSetup-<Version>.exe` | wer dpcc nur benutzen will |
| Fertige Packages | `dpcc.Packages-<Version>.zip` | wer von Hand einträgt, ohne zu bauen |
| Eigener Bau | der Quelltext (Source code des Release oder das Repo) | wer am Code arbeitet oder selbst bauen will |

`dpcc.LspServer-<Version>.zip` enthält nur `dpcc.LspServer.exe` in 32 und 64 Bit, für die Betriebsart Server im
eigenen Bau oder als eigenständiger Sprachserver für andere Editoren, siehe [LSP-Server](#lsp-server).

Für VS Code liegt im Release außerdem die Erweiterung „Code Completion - dpcc“ als VSIX-Datei:
`dpcc.VSCode-<Version>-win32-x64.vsix` mit dem 64-Bit-Server oder `dpcc.VSCode-<Version>.vsix` ohne Server (Pfad
in `dpcc.server.path`). Installiert wird sie in VS Code mit „Erweiterungen: Aus VSIX installieren…“, siehe
[LSP-Server, VS Code](lsp-server.md#vs-code).

### Setup

1. Alle Delphi-Instanzen schließen. Das Setup bricht ab, wenn Delphi läuft.
2. `dpccSetup-<Version>.exe` ausführen. Es installiert je Benutzer nach `%LOCALAPPDATA%\Programs\dpcc`, ohne
   Administratorrechte, und bietet die Delphi-Versionen an, die es findet.
3. Delphi starten.

Das Setup trägt `dpcc.Plugin370.bpl` bzw. `dpcc.Plugin290.bpl` in die IDE ein, stellt seinen Paketordner in die
PATH-Überschreibung der IDE und legt, wenn die Komponente gewählt ist, `dpcc.LspServer.exe` neben das Plugin. Es ist
nicht signiert; Windows kann beim Start warnen. Entfernt wird dpcc über die Apps-Liste von Windows; vorher die
Betriebsart „Aus“ wählen wie unter [Deinstallieren](#deinstallieren).

### Fertige Packages

Das ZIP enthält `d12\` und `d13\` mit je vier BPLs, `server\win32` und `server\win64` mit `dpcc.LspServer.exe` und
`LIESMICH.txt` mit den Schritten. Kurz: den Ordner der Delphi-Version an einen festen Ort kopieren, diesen Ordner
wie unter [PATH der IDE setzen](#path-der-ide-setzen) eintragen und danach `dpcc.Plugin370.bpl` bzw.
`dpcc.Plugin290.bpl` wie unter [Installieren](#installieren) hinzufügen. Für die Betriebsart Server eine
`dpcc.LspServer.exe` neben das Plugin legen.

### Eigener Bau

Die Abschnitte ab [Voraussetzungen](#voraussetzungen) beschreiben den eigenen Bau.

## Voraussetzungen

- Delphi 13 / RAD Studio 37.0 oder Delphi 12 / RAD Studio 23.0. Für den eigenen Bau unter Delphi 12 siehe
  [Bauen für Delphi 12](#bauen-für-delphi-12).
- Plattform Win32. Die IDE ist ein 32-Bit-Prozess, das Plugin ist deshalb ein Win32-Package. Die 64-Bit-IDE von
  Delphi 13 (`bin64\bds.exe`) wird nicht unterstützt.
- Der Quelltext von dpcc. dpcc wird selbst gebaut und von Hand eingetragen; die BPLs entstehen aus der
  Projektgruppe. Wer nicht selbst bauen will, nimmt das Setup oder die fertigen Packages, siehe
  [Drei Wege](#drei-wege).

## Bauen

1. `dpcc_d13.groupproj` in der IDE öffnen.
2. Plattform Win32, Konfiguration Debug.
3. Alle Projekte der Gruppe bauen. Die Reihenfolge ergibt sich aus den Abhängigkeiten der Gruppe.

Die Ausgabe liegt unter `Output\Win32\Debug`:

| Ordner | Inhalt |
|---|---|
| `Bpl` | die vier BPLs mit der Endung `370` (Package-Version von Delphi 13), darunter das Plugin `dpcc.Plugin370.bpl` |
| `Dcp` | die DCP-Dateien der Packages |
| `Dcu` | die DCUs, je Projekt ein Unterordner |
| `Bin` | das Testprogramm `dpcc.Completion.Tests.exe` und der LSP-Server `dpcc.LspServer.exe` (32 Bit) |

Die 64-Bit-EXE des LSP-Servers entsteht nicht im Gruppenbau, siehe [LSP-Server](#lsp-server).

Der Kommandozeilen-Compiler (`dcc32`, MSBuild) ist in den Editionen Community und Starter gesperrt; dort in der IDE
bauen. Mehr dazu unter [Entwicklung](development.md).

### Bauen für Delphi 12

Für Delphi 12 (RAD Studio 23.0) gibt es die Gruppe `dpcc_d12.groupproj` mit denselben vier Packages, ohne das
Testprogramm: Die Tests laufen nur unter Delphi 13.

1. `dpcc_d12.groupproj` in der IDE von Delphi 12 öffnen.
2. Plattform Win32, Konfiguration **D12** für alle vier Projekte (**Projekt › Konfigurationsverwaltung**).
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
| übrige BPLs | `dpcc.Cache370.bpl`, `dpcc.Server370.bpl`, `dpcc.IDE370.bpl` | `dpcc.Cache290.bpl`, `dpcc.Server290.bpl`, `dpcc.IDE290.bpl` |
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
3. Die IDE zeigt das Package mit der Beschreibung „Code Completion - dpcc“.

Installiert wird nur `dpcc.Plugin370.bpl`. Es braucht zur Laufzeit drei weitere BPLs (unter Delphi 12 mit der
Endung `290` statt `370`):

| BPL | Aufgabe |
|---|---|
| `dpcc.Cache370.bpl` | Texthilfen, Parser, Index, Cache, LSP-Teile und Windows-Anbindung, ohne VCL |
| `dpcc.Server370.bpl` | der Completion-Server, läuft im IDE-Prozess |
| `dpcc.IDE370.bpl` | Logik und VCL-Oberfläche des Plugins, ohne ToolsAPI |

Die IDE lädt diese BPLs mit. Windows sucht sie aber nicht im Ordner der Plugin-BPL, sondern über den PATH.
Der Ordner `Output\Win32\Debug\Bpl` muss deshalb im PATH der IDE stehen.

Frühere Stände hießen `dpcc.IDE.Base370.bpl` bzw. `dpcc.IDE.Base290.bpl`. Ist ein solcher Eintrag noch installiert,
ihn unter **Komponenten › Packages installieren** entfernen, bevor `dpcc.Plugin370.bpl` hinzukommt: beide zusammen
ließen die IDE beim Start scheitern.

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

## LSP-Server

`dpcc.LspServer.exe` braucht nur die Betriebsart Server: Das Plugin startet die EXE dort selbst als eigenen Prozess
(siehe [LSP-Server](lsp-server.md)). Fehlt sie, arbeitet der eingebaute Sprachserver. Das Setup
und das ZIP der fertigen Packages bringen die EXE mit; `dpcc.LspServer-<Version>.zip` aus dem GitHub-Release enthält
sie einzeln. Im eigenen Bau entsteht sie so:

- **32 Bit**: Die 32-Bit-EXE entsteht im Gruppenbau `dpcc_d13.groupproj` (Projekt
  `Application\dpcc.LspServer.dproj`, Win32, Debug, Ausgabe `Output\Win32\Debug\Bin`).
- **64 Bit**: Die 64-Bit-EXE entsteht in einem eigenen Schritt in Delphi 13: `Application\dpcc.LspServer.dproj` öffnen, Zielplattform **Windows 64-Bit**,
  Konfiguration Debug, **Erzeugen**. Die Ausgabe liegt unter `Output\Win64\Debug\Bin`. Auf
  64-Bit-Windows kann das Plugin in der 32-Bit-IDE auch die 64-Bit-EXE starten.

In beiden Ausgabeordnern findet das Plugin die EXE von selbst. Liegt sie woanders, gehört sie neben das Plugin (in
den Ordner von `dpcc.Plugin290.bpl` bzw. `dpcc.Plugin370.bpl`).

Wo das Plugin die EXE sucht, steht unter [LSP-Server](lsp-server.md#wo-dpcc-die-exe-sucht). Ob sie gefunden wird,
zeigt die Seite dpcc: Ohne EXE ist „Server“ grau. Plugin und EXE aus demselben Stand installieren; weicht die
Version der EXE ab, nennt eine Zeile im Reiter **dpcc** und in `dpcc.log` beide Versionen, der Server arbeitet
trotzdem.

## Prüfen, ob dpcc geladen ist

- Der Startbildschirm und der Info-Dialog der IDE nennen „dpcc 0.3.1“ (nur Text, ohne Bild).
- Unter **Tools › Optionen › Drittanbieter** steht der Knoten **Code Completion - dpcc**.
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
- Nach der Installation gilt die Betriebsart Server; findet dpcc `dpcc.LspServer.exe` nicht (siehe
  [LSP-Server](#lsp-server)), gilt Plugin. Für die IDE ist beides dasselbe: Gibt es für die Delphi-Version noch keinen
  gespeicherten Wert (auch nicht den früheren Hauptschalter), stellt dpcc in Delphi 13 den Anbieter auf dpcc und die
  nötigen Schalter der IDE (Help Insight, Kurzhinweise, Verzögerung). Das wirkt nach dem Neustart von Delphi; das
  Meldungsfenster nennt es. Bis dahin kommt die Liste nach „.“ noch von DelphiLSP. In Delphi 12 bleibt der Anbieter
  DelphiLSP: Die Fenster von dpcc erscheinen gleich daneben, die Schalter (dort auch „Automatisch aufrufen“ und
  „Code-Parameter“ aus) gelten nach dem Neustart.
- War die frühere Betriebsart Server gespeichert (Umleitung des Starts von `DelphiLSP.exe`), überführt dpcc die
  Optionen der IDE beim ersten Start einmal auf den Stand der Betriebsart Plugin (siehe
  [LSP-Server](lsp-server.md#was-sich-geändert-hat)).
- Eine gespeicherte Betriebsart (auch der frühere Hauptschalter) gilt weiter; ein Update ändert sie nicht.
- Eine andere Betriebsart wählt man unter **Tools › Optionen › Drittanbieter › Code Completion - dpcc**: „Aus“ (Delphi ohne dpcc),
  „Plugin“ (eigene Liste, Tooltip und Parameter-Hint von dpcc; in Delphi 13 ist dpcc dafür der Code-Insight-Anbieter,
  in Delphi 12 arbeitet es neben DelphiLSP) oder „Server“ (dieselben Fenster wie Plugin, der Sprachserver läuft als
  eigener Prozess `dpcc.LspServer.exe`). Siehe [Einstellungen](settings.md#betriebsart) und
  [Was dpcc an der IDE umstellt](settings.md#was-dpcc-an-der-ide-umstellt).

## Aktualisieren

1. Den neuen Stand holen.
2. Die Gruppe neu bauen (siehe oben).
3. Die IDE neu starten.

Baut man die Gruppe in der IDE, in der dpcc installiert ist, entlädt die IDE das Plugin dabei. dpcc meldet sich
dafür Schritt für Schritt ab. Ein Neustart der IDE danach ist der sichere Weg.

Heute entstehen je Version genau vier BPLs: `dpcc.Cache`, `dpcc.Server`, `dpcc.IDE` und `dpcc.Plugin`, jeweils mit
der Endung `370` bzw. `290`. Ein Neubau löscht ältere BPLs nicht; was aus früheren Ständen im BPL-Ordner liegt, lädt
das Plugin nicht mehr, und es kann weg:

- die sieben Laufzeit-Packages ohne Endung aus der Zeit vor `{$LIBSUFFIX AUTO}` (`dpcc.Text.bpl` … `dpcc.UI.bpl`);
- die sechs Laufzeit-Packages vor der Zusammenlegung auf vier Packages (`dpcc.Text370.bpl`, `dpcc.WinBase370.bpl`,
  `dpcc.Common370.bpl`, `dpcc.Windows370.bpl`, `dpcc.Core370.bpl`, `dpcc.UI370.bpl` bzw. `…290.bpl`).

## Deinstallieren

1. Damit dpcc den Anbieter und die Schalter der IDE zurückgibt: unter **Tools › Optionen › Drittanbieter › Code Completion - dpcc**
   die Betriebsart „Aus“ wählen, mit **OK** schließen und Delphi einmal neu starten. dpcc stellt dann den Anbieter
   zurück (Vorgabe DelphiLSP; in Delphi 12 ist er das schon) und dreht seine Schalter zurück. Das gilt je
   Delphi-Version.
2. **Komponenten › Packages installieren** öffnen, „Code Completion - dpcc“ wählen und **Entfernen**.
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
