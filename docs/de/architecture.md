Deutsch | [English](../en/architecture.md) | [Français](../fr/architecture.md)

# Architektur

[Übersicht](index.md) › Architektur

## Überblick

dpcc besteht aus einem Plugin (Design-Time-Package) und einem Completion-Server. Sie sprechen das Language Server
Protocol (LSP) über JSON-RPC. In der Betriebsart Plugin laufen beide im Prozess der IDE; die Verbindung sind zwei
Speicher-Pipes, einen eigenen Server-Prozess gibt es dann nicht. In der Betriebsart Server (Vorgabe) läuft derselbe
Server als eigener Prozess `dpcc.LspServer.exe`, den das Plugin startet; die Verbindung sind dann stdin und stdout
dieses Prozesses (siehe [LSP-Server](lsp-server.md#betriebsart-server)). Was diese Seite über den Server im
IDE-Prozess sagt, gilt für die Betriebsart Plugin.

```
IDE (bds.exe)
 ├─ dpcc.Plugin370.bpl        Plugin: Open Tools API, Tasten, Editor, Optionsseite
 │    └─ dpcc.IDE370.bpl      Logik (LSP-Client, Ablauf, Rangfolge, Einstellungen) und Fenster
 │          │  LSP über JSON-RPC, zwei Speicher-Pipes
 │          ▼
 └─ dpcc.Server370.bpl        Completion-Server auf eigenem Thread
      └─ dpcc.Cache370.bpl    Parser, Namensauflösung, Index, Cache, LSP-Funktionen
```

Der Hauptthread der IDE wartet nie auf den Server. Schreiben legt eine Nachricht nur in die Pipe; ein Lese-Thread
reicht die Antworten an den Client weiter, Ergebnisse kommen über eine eigene Warteschlange in den Hauptthread.

## Packages

| Package | `requires` (außer RTL/VCL) | Aufgabe |
|---|---|---|
| `dpcc.Cache` | – | alles, was Server und Plugin gleich brauchen, ohne VCL: Texthilfen (`Source\Text`), Prozesshilfen über die Windows-API (`Source\WinBase`), Sprachkern mit Parser, Namensauflösung, Index, Cache und LSP-Funktionen (`Source\Common`), Windows-Adapter wie Dateibeobachter, Pfade, Delphi-Installation, Debug-Ausgabe (`Source\Windows`) |
| `dpcc.Server` | Cache | Hülle des Completion-Servers (`Source\Shell`); in `Source\LspServer` der Programmstart von `dpcc.LspServer.exe`, nicht Teil des Packages |
| `dpcc.IDE` | Cache, Server; `vcl` | Logik des Plugins ohne VCL und ToolsAPI (`Source\Core`) und VCL-Oberfläche ohne ToolsAPI (`Source\UI`) |
| `dpcc.Plugin` | alle obigen; `vcl`, `vclwinx`, `designide` | das Plugin; einziges Design-Time-Package |
| `dpcc.Completion.Tests` | linkt die DCUs | DUnitX-Testprogramm |

Alle Packages außer `dpcc.Plugin` sind Laufzeit-Packages (`{$RUNONLY}`). Alle vier tragen die Package-Version als
Endung (`{$LIBSUFFIX AUTO}`: `370` unter Delphi 13, `290` unter Delphi 12), die Namen in `requires` nicht. Die
Reihenfolge in `dpcc_d13.groupproj` (Delphi 12: `dpcc_d12.groupproj`, ohne Tests) folgt den Abhängigkeiten.

### Regeln der Schichten

- Abhängigkeiten zeigen nur nach unten in der Tabelle.
- `dpcc.Cache` braucht keine VCL; seine Units `dpcc.Common.*` und `dpcc.Text.*` brauchen auch keine Windows-Units.
- Die Units `dpcc.Core.*` in `dpcc.IDE` kennen weder VCL noch ToolsAPI. Was sie von der IDE brauchen, bekommen sie
  über Schnittstellen und Haken, die `dpcc.Plugin` setzt.
- Die Units `dpcc.UI.*` in `dpcc.IDE` kennen die VCL, aber nicht die ToolsAPI.
- Nur `dpcc.Plugin` spricht mit der IDE.

## dpcc.Cache

Die Quellen liegen nach Herkunft in `Source\Text`, `Source\WinBase`, `Source\Common` und `Source\Windows`. Die
Tabelle zeigt die Ordner unter `Source\Common`.

| Ordner | Inhalt |
|---|---|
| `Pascal` | Lexer, Parser, Syntaxbaum, Präprozessor, Include-Dateien, XMLDoc, Formatroutinen |
| `Semantics` | Namensauflösung: Typen, Überladungen, Generics, Class Helper, `with`, Sichtbarkeit |
| `Index` | Symbolindex mit Katalog aller Units, bedarfsweisem Laden und Verdrängen der Bibliothek, Nutzungsstatistik; Unit-Suche; Cache auf der Platte (Format 35: Block je Unit, Verzeichnis am Ende); Extractor mit Zieltypen, Attributen, DLL-Angaben und Einschränkungen in den Direktiven; volle Signatur aus der Quelle (`TIndexFiles.SourceSignature`) |
| `Projects` | Lesen von `.dproj`, Projektgruppen und Packages; Unit-Suche |
| `Dfm` | Formulardateien |
| `Lsp` | Vervollständigung, Hover, Parameterhilfe, Dokumentabgleich, Lebenszyklus |
| `JsonRpc` | Nachrichten, Transport, Dispatcher, Worker-Pool, Watchdog |
| `Configuration` | `settings.json` und `dpcc.json`: Lesen, Orte der Schlüssel, Vorgaben |
| `Documents`, `Editing` | Dokumente, Kodierung, Textbausteine wie Postfix-Vorlagen und Feldnamen |

## Server (dpcc.Server)

Die Quellen liegen in `Packages\dpcc.Server\Source\Shell`.

| Unit | Aufgabe |
|---|---|
| `Shell.Composition.InProcess` | startet den Server auf eigenem Thread im IDE-Prozess, verbindet die Speicher-Pipes, baut ihn in fester Reihenfolge ab |
| `Shell.Composition.CompletionServer` | Wurzel des Servers: verdrahtet Protokoll, Sitzung, Dokumente, Index, Vervollständigung, Hover und Parameterhilfe |
| `Shell.Composition.Configuration` | beobachtet `settings.json` und `dpcc.json` |
| `Shell.Workspace.*` | Arbeitsbereiche: Projekte laden, Index aufbauen, Cache sperren und aufräumen |

Der Server hat keine Diagnosen, keinen Compiler, keine Refactorings und keine Befehle; er dient nur der
Vervollständigung, dem Hover und der Parameterhilfe.

Hängt der Server beim Entladen, hält `Shell.Composition.InProcess` den Code von `dpcc.Server` und seinen
Abhängigkeiten bis zum Ende der IDE geladen. So springt kein Thread in entladenen Code.

## dpcc.IDE: Logik (`Source\Core`)

| Ordner | Inhalt |
|---|---|
| `Lsp` | LSP-Client, Sitzung (initialize, Dokumentabgleich, Anfragen), Adapter zum Server im Prozess, Absturzbehandlung |
| `Completion` | Ablauf der Liste (`TDpccCompletionController`), Filtern, Rangfolge, Favoriten, Verlauf, Mengenmodus, Platzhalter |
| `Hover`, `Signature`, `Documentation` | Inhalt von Tooltip und Parameterhilfe, XMLDoc-Darstellung |
| `Settings` | Plugin-Einstellungen (`TDpccPluginSettings`: genau die Werte der Seite, dazu zwei nur gelesene), Ablage in Registry und `settings.json` (`dpcc.Core.Settings.Scopes`), Aufbau der Optionsseite und fest eingestellte Werte (`dpcc.Core.Settings.CompletionView`), Betriebsart Aus/Plugin/Server je Version (`dpcc.Core.Settings.OperatingMode`), wirksame Betriebsart der Sitzung (`dpcc.Core.Settings.ModeState`: in Delphi 12 bis zum Neustart die vom Start), Wechsel der eigenen Fenster ohne Neustart (Delphi 13) |
| `Diagnostics` | Sicherung (`TDpccGuard`), Protokoll, Warteschlange zum Hauptthread, Abbau |
| `Localization` | Sprache der Texte |

## dpcc.IDE: Oberfläche (`Source\UI`)

| Ordner | Inhalt |
|---|---|
| `Completion` | Liste (Popup), Zeichnen, Texte |
| `Hover` | Tooltip |
| `Signature` | Parameterhilfe |
| `Settings` | Optionsseite „dpcc“ |
| `Popup`, `Documentation` | gemeinsame Fensterbasis, Barrierefreiheit, XMLDoc-Ansicht |

## dpcc.Plugin

| Ordner | Inhalt |
|---|---|
| `Completion` | Wurzel `dpcc.IDE.Completion.Register`, Vervollständigung im Editor (Kette State → Open → Commit → Editor), Platzhalter, Favoriten, Verlauf, Speicher-Notifier |
| `CodeInsight` | Code-Insight-Manager (Kette State → Session → Commands → Crashes → Manager) |
| `Hover` | Tooltip im Editor, Werte über den Debugger |
| `Signature` | Parameterhilfe im Editor, Farben der Format-Platzhalter |
| `Forms` | Formulare aus dem Designer an den Server |
| `Projects` | Projektkontext aus der IDE |
| `Settings` | Anmeldung der Optionsseite |
| `Foundation` | Einstellungen in Registry und `settings.json`, IDE-Schalter, Tastatur-Hook, Editorzugriff, Startbildschirm, gemessene Anzeige, wer antwortet (`dpcc.IDE.Foundation.ModeReport`) |

## Anmelden und Abbauen

`dpcc.IDE.Completion.Register` ist die Wurzel. `Register` meldet nacheinander an: Sicherung und Protokoll, Sprache,
Startbildschirm, Betriebsart (IDE-Kontext), Code-Insight-Manager, Tastenbindung, Formulare,
Speicher-Notifier, Wechsel der Betriebsart ohne Neustart (Delphi 13; in Delphi 12 gilt ein Wechsel erst nach
dem Neustart), Optionsseite. Jeder Schritt läuft für sich; ein Fehler kostet nur diesen Schritt und steht im
Protokoll.

Welchen Sprachserver die Sitzung startet, entscheidet `TDpccLspServerChoice.ForMode` (`dpcc.Core.Lsp.ServerExe`): in
der Betriebsart Server den eigenen Prozess `dpcc.LspServer.exe` (`dpcc.Core.Lsp.Adapters.ServerProcess`, Kindprozess
von `bds.exe`), in Plugin und ohne die EXE den Server im IDE-Prozess (`dpcc.Core.Lsp.Adapters.InProcess`). Beide
haben dieselbe Schnittstelle; Manager, Completion und Hover sprechen nur mit `TLspClient`. Siehe
[LSP-Server](lsp-server.md#betriebsart-server).

Den Abgleich der Betriebsart mit dem Code-Insight-Anbieter (Plugin und Server: in Delphi 13 ist dpcc Anbieter, in
Delphi 12 bleibt es DelphiLSP, `TDpccIdeCheck.PluginKeepsLsp`; Aus: DelphiLSP) entscheidet
`dpcc.Core.Settings.IdeCheck` ohne Registry
(`TDpccIdeContext.Plan`: Schreibaktionen und Merker, `TDpccIdeCheck.Evaluate`: Prüfung); gelesen wird in
`dpcc.IDE.Foundation.IdeSettingsCheck`, geschrieben in `dpcc.IDE.Foundation.InsightSwitch` (beim Start vor dem
Manager, nach OK im Optionsdialog, bei der Wahl im Code-Insight-Dialog der IDE über
`IOTACodeInsightManagerEnvOptions` und beim Beenden). Siehe [Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).
Weil die IDE in Delphi 12 dann den Manager von dpcc nicht ruft, erkennt `TDpccEditorCompletion`
(`dpcc.IDE.Completion.Editor`, `CheckDot` und `CheckSignature`) dort „.“ sowie „(“ und „,“ nach dem Tippen selbst
(`TDpccIdeSettings.PluginBesideLsp`).

`Unregister` baut in umgekehrter Reihenfolge ab, ebenfalls Schritt für Schritt. Es läuft beim Zerstören des
Hauptfensters der IDE oder in der Finalisierung, je nachdem, was zuerst kommt. Am Ende steht die Zeile „dpcc entladen
in n ms …“ im Protokoll.

## Ablauf: Strg+Leertaste

1. Die Tastenbindung `TDpccCompletionKeys` fängt Strg+Leertaste ab. Bedient dpcc die Datei nicht, bleibt die Taste
   bei der IDE.
2. `TDpccCodeInsightManager.OpenCompletion` startet bei Bedarf Sitzung und Server.
3. `TDpccEditorCompletion` nimmt das Wort vor dem Cursor als Anfang und das Caret-Rechteck als Anker.
4. Die Sitzung schickt den aktuellen Editortext (beim ersten Mal `didOpen`, danach `didChange` mit dem geänderten
   Bereich) und dann `textDocument/completion`. Das geschieht für alle Quellen (Server, XMLDoc) gleichzeitig auf
   Arbeiter-Threads; der Hauptthread wartet beim Öffnen nicht darauf.
5. Der Server bestimmt den Kontext, prüft die Fälle der Vervollständigung in fester Reihenfolge und liefert Einträge,
   bei großen Listen in Teilen.
6. `TDpccCompletionController` filtert und sortiert lokal; das Popup aus `dpcc.IDE` zeichnet nur die sichtbaren Zeilen.
7. Weitertippen filtert lokal. Gekürzte Listen fragt dpcc im Hintergrund neu an.
8. Übernehmen schreibt Name, `uses`-Eintrag und weitere Änderungen in einem Undo-Schritt. Hat der Eintrag einen
   Befehl, geht er im Hintergrund an den Server.

Hover und Parameterhilfe laufen genauso über die Sitzung (`textDocument/hover`, `textDocument/signatureHelp`). Den
Tooltip löst nicht die IDE aus, sondern die Mausbewegung über die Code-Editor-API.

Strg+Klick und „Deklaration suchen“ erreichen dpcc nur, wenn es der gewählte Code-Insight-Anbieter ist
(Betriebsarten Plugin und Server unter Delphi 13; in Delphi 12 springt DelphiLSP): Die IDE ruft
`GotoDefinition` des Managers. Er gleicht den Puffer ab und fragt in einem Hintergrund-Thread über
`TLspSession.GotoTargetAt` `textDocument/declaration` (auf der Deklaration selbst danach `textDocument/definition`).
Der Hauptthread wartet höchstens 250 ms. Ohne Ziel antwortet er True mit leerem Dateinamen, die IDE bricht dann still
ab; den Grund schickt der Server vor der leeren Antwort als Benachrichtigung `dpcc/noTarget` (reason, name, indexing),
die Sitzung legt ihn im Lese-Thread ab, `GotoTargetAt` holt ihn ab, und dpcc zeigt ihn im Meldungsfenster und
schreibt eine Zeile ins `dpcc.log`. Kommt die Antwort später, antwortet er genauso still; dpcc springt dann selbst,
sofern dieselbe Datei aktiv ist, der Cursor noch im Bezeichner der Klickstelle oder der Ausgangsstelle steht, kein
neuerer Sprungwunsch kam und die Antwort höchstens 10 Sekunden nach dem Klick im Hintergrund-Thread eintraf (das ist
zugleich das Zeitlimit der Anfrage). Startet der Server noch, merkt sich der Manager den Wunsch und fragt nach dem
Start mit denselben Regeln.
Der Symbolhinweis der IDE (`GetHintText`, nur ohne eigenen dpcc-Tooltip) wartet ebenso höchstens 250 ms; eine spätere
Antwort merkt sich dpcc einige Sekunden, damit der nächste Hinweis auf dasselbe Wort sofort erscheint. Die Regeln dazu
stehen in `dpcc.Core.Editor.Navigation` und `dpcc.Core.Lsp.LateAnswers`.

Vorladen beim Öffnen und Aktivieren: Der Editor-Beobachter der Anbindungen (`dpcc.IDE.CodeInsight.Manager.Editors`)
meldet jede aktive Ansicht; nach 0,4 s Ruhe (`dpcc.Core.Editor.Prewarm`) liest der Hauptthread den Puffer, ein
Arbeiter aus `TDpccTimeLimit` gleicht ab und schickt `dpcc/prewarm` (`TLspSession.Prewarm`). Der Server
(`Shell.Composition.Prewarm`) legt Baum und Units der `uses` im eigenen Thread in die Zwischenspeicher der Anfragen,
siehe [Index und Cache](index-cache.md#vorladen-beim-öffnen).

## Robustheit

- **Sicherung** (`dpcc.Core.Diagnostics.Guard`): Jeder Einstiegspunkt aus der IDE läuft über `TDpccGuard.Run`.
  Exceptions verlassen dpcc nie in Richtung IDE. Drei Fehler einer Funktion in fünf Minuten schalten nur diese
  Funktion bis zum Neustart der IDE ab.
- **Warteschlange zum Hauptthread** (`dpcc.Core.Diagnostics.MainThread`): Jeder Eintrag gehört einem eigenen
  Besitzer; beim Entladen werden wartende Einträge verworfen, damit nichts in entladenem Code läuft.
- **Server-Abstürze** (`dpcc.IDE.CodeInsight.Manager.Crashes`): Neustart; nach zwei gleichen Abstürzen in zehn
  Minuten kein automatischer Neustart mehr.
- **Protokoll**: rotierend, anonymisiert, mit Sperre über mehrere IDE-Instanzen. Die Zeilen schreibt ein eigener
  Thread (`dpcc.Core.Diagnostics.LogWriter`); wer protokolliert, wartet nie auf die Datei. Beim Entladen schreibt er
  Ausstehendes noch weg (höchstens 1 s), zuletzt die Zeile „dpcc entladen“.

## Texte und Sprache

Texte stehen in Tabellen `cTexts: array[TDpccLanguage, …]` mit Deutsch und Englisch nebeneinander, in `dpcc.UI.*` je
Feature in eigenen Units (`dpcc.UI.Strings`, `dpcc.UI.Completion.Strings`, `dpcc.UI.Settings.Strings` …). Die Sprache
setzt die IDE-Schicht beim Laden nach der Sprache der IDE; sie geht auch an den Server. Bezeichner, Signaturen,
XMLDoc und Protokollzeilen werden nie übersetzt.
