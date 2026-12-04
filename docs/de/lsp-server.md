Deutsch | [English](../en/lsp-server.md) | [Français](../fr/lsp-server.md)

# LSP-Server (dpcc.LspServer.exe)

[Übersicht](index.md) › LSP-Server

> **Stand 04.12.2026 – neue Bedeutung der Betriebsart Server:** Das Plugin startet `dpcc.LspServer.exe` selbst als
> Kindprozess, spricht mit ihm das Language Server Protocol und zeigt die Fenster von dpcc (Liste, Tooltip,
> Parameter-Hint) wie in der Betriebsart Plugin. Der Server tritt nicht mehr an die Stelle von `DelphiLSP.exe`: Die
> Umleitung gibt es nicht mehr; in Delphi 12 läuft DelphiLSP daneben weiter, in Delphi 13 ist dpcc der
> Code-Insight-Anbieter. Der Server behält seine eigene Ablage `%LOCALAPPDATA%\dpcc.LspServer` (Index-Cache,
> Protokolle); „Index neu aufbauen“ baut in der Betriebsart Server diesen Index neu auf. Fehlt die EXE, arbeitet
> der eingebaute Sprachserver des Plugins. Mit dem Entladen des Plugins und dem Beenden der IDE endet auch der
> Server. Die folgenden Abschnitte beschreiben noch die Umleitung von `DelphiLSP.exe`; sie sind insoweit überholt
> und werden überarbeitet.

`dpcc.LspServer.exe` ist dpcc als eigenständiger Language Server. Er spricht das Language Server Protocol über
stdin/stdout und tritt in der Delphi-IDE an die Stelle von `DelphiLSP.exe`. Drinnen arbeitet derselbe Server wie im
Plugin (Index, Vervollständigung, Hover, Parameterhilfe, Sprungziele); dazu kommen die Strukturansicht und das
Format, das die IDE erwartet.

In die IDE bindet ihn das Plugin ein: in der [Betriebsart Server](#betriebsart-server). Der eingebaute Server des
Plugins (Betriebsart Plugin) und die EXE arbeiten nie gleichzeitig.

## Was er kann

| Anfrage | Ergebnis |
|---|---|
| `textDocument/completion`, `completionItem/resolve` | Liste mit Art, Name und Signatur wie DelphiLSP |
| `textDocument/hover` | Deklaration und Doku; für RAD Studio als HTML wie DelphiLSP (siehe unten) |
| `textDocument/signatureHelp` | Signaturen mit aktuellem Parameter |
| `textDocument/definition`, `declaration`, `typeDefinition` | Sprung zu Implementierung, Deklaration, Typ |
| `textDocument/implementation` | nur für RAD Studio: dasselbe Ziel wie `definition` |
| `textDocument/documentSymbol` | Strukturansicht: Abschnitte, Typen mit Feldern, Properties und Methoden, Routinen |
| `didOpen`, `didChange` (ganzer Text oder Bereiche), `didClose` | Dokumente im Speicher |
| `workspace/didChangeConfiguration` | Projektdaten der IDE, siehe unten |

Was er nicht kann, beantwortet er mit dem Fehler -32601 (Methode nicht gefunden), etwa `textDocument/references`
(für andere Clients als RAD Studio auch `textDocument/implementation`). Es gibt keine Code-Diagnosen (Error Insight bleibt leer) und kein Weiterreichen an
DelphiLSP.

## Aufruf

```
dpcc.LspServer.exe [--cache-root <Ordner>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Weitere Parameter werden übergangen. Der Server antwortet auf `initialize` sofort und lädt Projekt und Index im
Hintergrund; bis der Index steht, sind Antworten leer oder unvollständig, statt auf ihn zu warten. Er endet nach `exit`
(als Benachrichtigung oder als Anfrage mit id), am Ende der Eingabe oder wenn der Prozess aus `processId` von
`initialize` endet. Der Arbeitsordner spielt keine Rolle.

Die EXE gibt es für Win32 und Win64; beide bedienen Delphi 12 und Delphi 13. Sie hängt an keinem BPL. Die 32-Bit-IDE
startet auch die 64-Bit-EXE.

## Betriebsart Server

In der Betriebsart Server bleibt die IDE im LSP-Betrieb (Anbieter DelphiLSP) und zeigt ihre eigenen Fenster: Liste,
Hint, Tooltip beim Verweilen, Strukturansicht und Strg+Klick. Startet sie `DelphiLSP.exe`, startet das Plugin statt
dessen `dpcc.LspServer.exe` mit denselben Parametern; Flags, Handles, Umgebung und Arbeitsordner bleiben, wie die IDE
sie setzt. Dafür biegt das Plugin in der laufenden IDE den Aufruf von `kernel32!CreateProcessW` im Modul
`IDELSP290.bpl` (Delphi 12) bzw. `IDELSP370.bpl` (Delphi 13) um (Hook in der Importtabelle). Im Delphi-Programmordner
ändert es nichts, Administratorrechte braucht es nicht.

### Einschalten

Mit der Komponente „LSP-Server“ des Setups ist Server die Vorgabe: Beim ersten Start ohne gespeicherte Betriebsart
stellt dpcc sie selbst ein, meist ohne Neustart (siehe [Einstellungen](settings.md#ablage)). Von Hand, etwa aus einer
anderen Betriebsart:

1. Die EXE bereitstellen: im Setup die Komponente „LSP-Server“ wählen (Vorgabe), sie aus dem ZIP an einen der
   [Orte](#wo-dpcc-die-exe-sucht) legen oder selbst bauen (siehe [Installation](installation.md#lsp-server)).
2. **Tools › Optionen › Drittanbieter › dpcc**, Betriebsart „Server – dpcc.LspServer.exe an Stelle von DelphiLSP
   (Vorgabe)“ wählen und mit **OK** schließen. dpcc stellt den Code-Insight-Anbieter der IDE dabei auf DelphiLSP und
   schaltet die vier Code-Insight-Optionen ein, ohne die die IDE den Server nicht fragt: Programmierhilfe (`Auto Code
   Completions`), Automatisch aufrufen (`Auto Invoke`), Code-Parameter (`Auto Code Parameters`) und Kurzhinweis
   Symbol-Insight (`Declaration Information`). Dazu schaltet es die Kurzhinweise Hilfe-Insight (`Help Insight`) und
   Ausdrucksauswertung (`ToolTip Watches`) ein, damit die IDE beim Verweilen und beim Debuggen ihre Tooltips zeigt.
   Beim Wechsel nach Aus stellt es alle sechs auf die Werte davor zurück. Im Code-Insight-Dialog der IDE muss für den
   Server nichts abgeschaltet werden. Einzelheiten: [Einstellungen](settings.md#optionen-in-der-betriebsart-server).
3. Kam der Wechsel in Delphi 13 aus Plugin (oder war ein anderer Anbieter gewählt), wechselt der Anbieter. Ist das
   Feld „Code Insight-Manager“ der IDE im selben Dialog mitgegangen, gilt das mit OK sofort: Startet die IDE ihren
   Server dabei neu, ist es gleich `dpcc.LspServer.exe`; ein schon laufendes originales `DelphiLSP.exe` bleibt bis zum
   nächsten Öffnen einer Projektgruppe (siehe [Einstellungen](settings.md#beide-stellen-im-optionsdialog)). Sonst
   Delphi neu starten. Kam er in Delphi 13 aus Aus, die Projektgruppe schließen
   und wieder öffnen: Die IDE startet
   ihren Server, wenn die erste Unit einer Projektgruppe angezeigt wird, einen je Gruppe, und ein laufender Server
   bleibt, bis die Gruppe geschlossen wird. Hat dpcc dabei eine der sechs Optionen eingeschaltet (das Meldungsfenster
   nennt sie), gilt sie erst nach dem nächsten Start von Delphi: Die IDE liest diese Optionen nur beim Start.
   In Delphi 12 gilt der Wechsel aus jeder Betriebsart erst nach dem Neustart von Delphi 12: OK speichert nur die
   Wahl, die Sitzung arbeitet bis dahin in der Betriebsart vom Start weiter, und der Reiter **dpcc** sagt es an
   („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart
   Plugin.“; siehe [Einstellungen](settings.md#umschalten)). Der Anbieter ist dort auch in Plugin schon DelphiLSP.

Die Betriebsart gilt je Delphi-Version (siehe [Einstellungen](settings.md#betriebsart)). In Delphi 13 liest der Hook
sie bei jedem Start von DelphiLSP frisch aus der Registry; zurück auf das originale DelphiLSP geht es dort also mit
„Aus“ und erneutem Öffnen der Projektgruppe. In Delphi 12 entscheidet der Hook die ganze Sitzung nach der Betriebsart
vom Start; zurück geht es dort mit „Aus“ und dem Neustart von Delphi 12.
Fehlt die EXE, ist „Server“ auf der Seite grau mit dem Hinweis „Nicht wählbar:
dpcc.LspServer.exe ist nicht installiert …“. Ist Server schon gewählt, bleibt es gewählt, und der Start fällt auf
das originale DelphiLSP zurück. Der Hint am Feld nennt den gefundenen Ort.

### Wo dpcc die EXE sucht

Relativ zum geladenen Plugin, in dieser Reihenfolge; auf 64-Bit-Windows jeweils zuerst die 64-Bit-EXE (`win64`,
`Win64`), dann die 32-Bit-EXE:

| Aufbau | Plugin | EXE |
|---|---|---|
| Setup | `{app}\bpl\d12` bzw. `{app}\bpl\d13` (`{app}` = `%LOCALAPPDATA%\Programs\dpcc`) | `{app}\server\win64\dpcc.LspServer.exe`, dann `{app}\server\win32\dpcc.LspServer.exe` |
| eigener Bau | `Output\Win32\<Konfiguration>\Bpl` | `Output\Win64\<Konfiguration>\Bin`, ersatzweise `Output\Win64\Debug\Bin` und `Output\Win64\Release\Bin`, dann dieselben unter `Output\Win32` |
| zuletzt | beliebig | neben dem Plugin, etwa aus dem ZIP dorthin gelegt |

Für den eigenen Bau unter Delphi 12 (Konfiguration D12) heißt das: zuerst `Output\Win64\D12\Bin`, dann
`Output\Win64\Debug\Bin` und `…\Release\Bin`, dann dieselben unter `Output\Win32`.

### Protokoll

Jeder Schritt steht als Zeile in `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`):

| Zeile | Bedeutung |
|---|---|
| `LSP-Umleitung: Hook beim Anmelden (37.0): 1 Eintrag/Einträge in IDELSP370.bpl umgebogen; Betriebsart jetzt Server; EXE: …` | Der Hook sitzt. War `IDELSP` beim Anmelden noch nicht geladen, holt dpcc den Einbau nach („Hook nachgeholt nach n ms …“, höchstens 5 Minuten lang). |
| `LSP-Umleitung: #1 DelphiLSP umgeleitet auf <EXE> (PID n)` | Die IDE startete ihren Server; gestartet wurde `dpcc.LspServer.exe`. |
| `LSP-Umleitung: #2 Start von DelphiLSP nicht umgeleitet (<Grund>)` | Das originale DelphiLSP startet. Gründe: `Betriebsart Aus`, `Betriebsart Plugin`, `dpcc.LspServer.exe nicht gefunden`, `dpcc.LspServer.exe fehlt: <Pfad>`. |
| `LSP-Umleitung: #3 Start von dpcc.LspServer.exe fehlgeschlagen (Fehler n), Originalaufruf` | Die EXE ließ sich nicht starten (Windows-Fehlercode n); statt dessen startet das originale DelphiLSP. |
| `LSP-Umleitung: Hook abgebaut: …` | Beim Entladen des Plugins, auch in der laufenden IDE. Danach startet wieder das Original. |
| `Eingebauter Server: startet nicht (Betriebsart Server)` | Beim Anmelden des Plugins: In den Betriebsarten Aus und Server startet der eingebaute Server nicht, solange sie gelten (bei Plugin: `… startet bei Bedarf (Betriebsart Plugin); keine Umleitung von DelphiLSP`). |
| `Eingebauter Server: gestartet` | Der eingebaute Server läuft, etwa gleich nach dem Wechsel auf Plugin, wenn die IDE den Anbieter mit OK sofort umgestellt hat (Delphi 13). |
| `Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Plugin)` | Betriebsart Plugin: Sobald der Editor eine Quelltextdatei zeigt, die dpcc bedient (`.pas`, `.dpr`, `.dpk`, `.inc`), stößt dpcc den Start des eingebauten Servers an, im Hintergrund und ohne dass die IDE wartet. Nicht beim Laden des Plugins, solange keine Datei angezeigt wird, und nicht in den Betriebsarten Aus und Server. |
| `Frühstart: angestoßen um 21:15:07, eingebauter Server bereit nach 1840 ms` | Ausgang dieses Starts: wann er angestoßen wurde und nach wie vielen Millisekunden der Server bereit war. Varianten: `… Start fehlgeschlagen oder verworfen nach n ms`, `… Start abgebrochen, bevor der eingebaute Server bereit war`. |
| `Frühstart: nicht angestoßen (Betriebsart nicht Plugin)` | Warum der Start beim Anzeigen einer Datei unterblieb; je Grund einmal, bis er sich ändert. Weitere Gründe: `Manager abgeschaltet`, `dpcc.LspServer.exe läuft`, `zurückgehalten` (Sperrzeit nach einem Fehlschlag oder nach zwei gleichen Abstürzen angehalten). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | Eine Anfrage kam, während der eingebaute Server noch startete. dpcc hat sie nach dem Start nachgeholt, weil der Cursor noch an der Stelle stand (Liste: im selben Wort, Parameterhilfe: in der Zeile an oder hinter der Stelle, Tooltip: die Maus auf demselben Wort) und höchstens 10 s vergangen waren. Ebenso `Parameterhilfe: …` und `Tooltip: …`. Sonst `… nicht nachgeholt (<Grund>, n ms nach der Anfrage)` mit den Gründen `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Eingebauter Server: gestoppt (Betriebsart Server, nie gleichzeitig mit dpcc.LspServer.exe)` | Delphi 13: Beim Wechsel auf Server mit OK hat dpcc den eingebauten Server gestoppt. In Delphi 12 kommt die Zeile nach einem Wechsel nicht; die Sitzung bleibt dort bis zum Neustart in der Betriebsart vom Start. |
| `Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP` | Der eingebaute Server des Plugins bleibt aus; die Zeile nennt die wirksame Betriebsart und wer an seiner Stelle antwortet (gemessen). Varianten: `… dort antwortet dpcc.LspServer.exe an Stelle von DelphiLSP (Stand: erstes Projekt)`, `… Betriebsart Aus, dort antwortet DelphiLSP`; steht in Delphi 12 ein Wechsel aus, mit dem Zusatz `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. Je Grund einmal. Ersetzt die frühere Zeile `Eingebauter Server nicht gestartet: dpcc.LspServer.exe läuft noch …`. |
| `Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)` | Delphi 13 nach dem Wechsel von Server auf Plugin: Plugin gilt schon, der Server der IDE läuft noch (siehe unten). |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n).` | Der gemessene Satz „wer antwortet“, derselbe wie im Reiter **dpcc** des Meldungsfensters und auf der Seite; einmal nach dem Start und danach bei jeder Änderung (siehe [Wer antwortet](#wer-antwortet)). |

Das eigene Protokoll der EXE liegt unter ihrer [Ablage](#ablage).

### Wer antwortet

Ob wirklich `dpcc.LspServer.exe` antwortet, sagt ein gemessener Satz: im Reiter **dpcc** des Meldungsfensters
(Ansicht › Tool-Fenster › Meldungen), auf der Seite dpcc unter der Betriebsart und in `dpcc.log`. Er entsteht aus
dem, was läuft (Umleitung eingebaut, Zahl der Umleitungen, Prozessnummer und Lebenszeichen von `dpcc.LspServer.exe`
und vom originalen `DelphiLSP.exe`, Stand des eingebauten Servers), nicht aus der Registry.

| Lage | Satz |
|---|---|
| Nach dem Start von Delphi, noch kein Projekt | „Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.“ |
| Die IDE hat ihren Server gestartet | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234).“ |
| `dpcc.LspServer.exe` hat sich beendet | „Server gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 1234) beendet ist; er startet wieder, wenn die Projektgruppe neu geöffnet wird.“ |
| `dpcc.LspServer.exe` fehlt | „Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.“ |
| Der Hook sitzt nicht | „Server gewählt; die Umleitung von dpcc ist nicht eingebaut, deshalb antwortet DelphiLSP von Embarcadero.“ |
| Ein originales DelphiLSP läuft noch (Delphi 13 nach OK) | „Server gewählt; es antwortet noch DelphiLSP von Embarcadero, bis die Projektgruppe neu geöffnet wird.“ |
| Delphi 12, Server nur gewählt | „Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.“ |

Im Reiter steht der Satz einmal nach dem Start und danach nur, wenn er sich ändert. Start und Ende der Prozesse
bemerkt dpcc im Hintergrund innerhalb etwa einer Sekunde; die IDE wartet dabei auf nichts. Grenzen: Gemessen wird
nur, was seit dem Laden des Plugins gestartet wurde, und je Art der zuletzt gestartete Prozess.

### Gegenseitiger Ausschluss

- Der eingebaute Server des Plugins startet nur in der Betriebsart Plugin.
- Solange ein vom Hook gestartetes `dpcc.LspServer.exe` noch läuft, startet der eingebaute Server nicht, auch wenn
  inzwischen Plugin gilt (Protokoll „Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch
  dpcc.LspServer.exe (PID n) an Stelle von DelphiLSP …“). Die IDE beendet den Prozess beim Wechsel auf dpcc bzw. beim
  Schließen der Projektgruppe; danach kann der eingebaute Server starten. In Delphi 12 gilt ein Wechsel der
  Betriebsart erst nach dem Neustart; bis dahin bleibt es bei der Betriebsart vom Start, und die Zeile nennt sie
  („Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von
  DelphiLSP; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12“). Früher galt die Sperre nach einer
  Umleitung bis zum Neustart von Delphi.
- Beim Wechsel auf Server stoppt dpcc in Delphi 13 den eingebauten Server (Protokoll „Eingebauter Server: gestoppt
  …“).
- In der Betriebsart Plugin leitet der Hook nie um. In Delphi 13 ruft die IDE DelphiLSP dann ohnehin nicht. In
  Delphi 12 bleibt DelphiLSP der Anbieter: Die IDE startet das originale `DelphiLSP.exe` (Protokoll „… nicht
  umgeleitet (Betriebsart Plugin)“), das neben dem eingebauten Server von dpcc läuft und Error Insight und Strg+Klick
  liefert.

### Grenzen

- Error Insight bleibt leer: Der Server liefert keine Code-Diagnosen. dpcc setzt `ErrorInsightLevel` nicht.
- Außer den sechs Code-Insight-Optionen aus [Einschalten](#einschalten) stellt die Betriebsart Server an der IDE nichts
  um.
- Nicht unterstützt: die 64-Bit-IDE von Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). Das Plugin ist 32 Bit
  und lädt dort nicht.
- Fehlt die EXE oder schlägt ihr Start fehl, startet das originale DelphiLSP; eine Zeile steht im Protokoll.
- Der Absturz von Delphi 12 beim Anzeigen einer Unit mit Gleitkommazahl tritt mit DelphiLSP als Manager nicht auf,
  also in keiner Betriebsart von dpcc (in Delphi 12 bleibt DelphiLSP auch in Plugin Manager); mit einem anderen
  Manager fängt ihn der Gleitkomma-Schutz ab (siehe
  [Fehlersuche](troubleshooting.md#delphi-12-absturz-beim-anzeigen-einer-unit-mit-gleitkommazahl)).

## Ablage

| Reihenfolge | Ort |
|---|---|
| 1 | `--cache-root <Ordner>` |
| 2 | Umgebungsvariable `DPCC_LSPSERVER_CACHE_ROOT` |
| 3 | `%LOCALAPPDATA%\dpcc.LspServer` |

Darunter liegen wie beim Plugin `Index\<Delphi-Version>\…` (Caches), `projektauswahl.json` und
`Logs\Diagnose` (anonymes Diagnoselog), dazu das Protokoll der EXE unter
`Logs\LspServer\lsp-<Datum>-<Prozess>.log` (eine Datei je Prozess, nach 14 Tagen gelöscht). Der Ordner des Plugins
(`%LOCALAPPDATA%\dpcc`) bleibt unberührt; eine gesetzte Variable `DPCC_CACHE_ROOT` gilt für die EXE nicht. Die
Einstellungen liest sie wie das Plugin aus `%APPDATA%\dpcc\settings.json` und `dpcc.json`, schreibt sie aber nie.

Caches schreibt der Server über eine Zwischendatei mit anschließendem Umbenennen; ein hartes Ende (die IDE beendet den
Prozess nach `shutdown` ohne `exit`) hinterlässt deshalb keinen halben Cache.

## Projektdaten aus der IDE

Die IDE meldet das aktive Projekt per `workspace/didChangeConfiguration`. Der Server liest daraus:

| Feld | Verwendung |
|---|---|
| `project` | Hauptdatei (.dpr/.dpk); die .dproj daneben wird Arbeitsbereich, wenn die geöffneten Dateien sie nicht schon ergeben |
| `dllname` | Delphi-Version (`dcc32290.dll` → 23.0, `dcc32370.dll` → 37.0) und Plattform (`dcc32` Win32, `dcc64` Win64) |
| `dccOptions` | `-D` Symbole, `-NS` Namespaces, `-U` Pfade: im Installations- oder Studio-Ordner als Bibliothek, sonst als Suchpfad des Projekts |
| `browsingPaths` | Browsing Path der IDE (Quelltexte der Bibliothek) |
| `CommonAppData` | Profil der IDE (`bds -r`), unter dem der Server Variablen und Pfade liest |

Ohne diese Daten (anderer Client) leitet der Server Projekte aus den geöffneten Dateien ab: die .dproj im Ordner der
Datei oder darüber.

## Clients

Meldet sich der Client in `initialize` als `RAD Studio`, antwortet der Server in der Form des originalen DelphiLSP
und schickt keine eigenen Benachrichtigungen. Jeder andere Client bekommt Standard-LSP.

### Form der Antworten für RAD Studio

Gemessen am 27.11.2026 in Delphi 12 und 13 am originalen DelphiLSP (in der laufenden IDE); die Fenster der IDE sehen
damit aus wie mit dem Original, nur der Inhalt kann abweichen.

| Anfrage | Form |
|---|---|
| hover | `contents` ist **ein** HTML-String im Gerüst von Help Insight (`HelpInsight.css`): Kopfzeile wie `function TProbe.Twice(const A: Integer): Integer`, Verweis `Datei (Zeile)`, dann Zusammenfassung, Parameter, Rückgabe, Bemerkungen aus dem XMLDoc. Frühere Fassungen schickten hier Klartext, den die IDE als HTML zeigte (Zeilen liefen zusammen). |
| signatureHelp | Kopfzeile mit Klasse bzw. Unit vor dem Namen (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)`; die eigene Unit nicht); je Parameter ein Eintrag mit Typ (`A: Integer`, Gruppen wie `A, B: Integer` aufgelöst), `documentation` als HTML (`kind` html) bzw. je Parameter `kind` xml; ein Standardwert steht wie im Parameter-Hint des Plugins zusätzlich in dessen Doku („optional, Standard 0“) |
| definition, declaration, typeDefinition, implementation | **ein** Location-Objekt (kein Array); geöffnete Dateien mit derselben URI-Schreibweise wie in `didOpen`; definition und implementation auf eine Routine der Bibliothek springen wie DelphiLSP zu ihrem Rumpf |
| completion | `kibitzkind` 2 nach `.`, 7 ohne Punkt, 15 in der uses-Klausel; `sortText` hexadezimal; Überladungen einzeln; `kind`, `detail` und `DCC_Flags` je Symbolart wie DelphiLSP; Zweige nicht aktiver `{$IFDEF}` fehlen; die ganze Liste (bis 5000 Einträge) statt der ersten 1000; in der Bezeichnerliste auch die eigene Unit und die aus `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, laufende Nummer wie DelphiLSP); die zur Stelle passenden Schlüsselwörter (Anweisung, Deklaration, Klassenrumpf, Typ; genauer siehe [Bedienung](usage.md)), auch ohne Eingabe, nie nach `.`, alphabetisch am Ende der Bezeichnerliste (kind 14, `sortText` `k000` …), nur wenn beides gilt: Die IDE meldet `enableKeyWordCompletion` = true (ihre Option „Reservierte Wörter anzeigen“, `Show Reserved Words`, ist an), und `completion.keywords` in `settings.json` ist an („Reservierte Wörter in der Liste zeigen“ auf der Seite dpcc, auch im Server-Betrieb bedienbar); ist eins von beiden aus, keine |
| completionItem/resolve | derselbe Eintrag wie in der Liste, samt `DCC_Flags`, ohne `documentation` |
| documentSymbol | mit uses-Abschnitt und Units; Aufzählungen und Typalias wie Records (kind 23), Konstruktoren wie Methoden (kind 6), Property mit Zugriffsteil als `detail` |

Bekannte Unterschiede im Inhalt: Die Liste der uses-Klausel enthält Units mit Quelltext und Units, die es nur als .dcu in den Such- und Bibliothekspfaden gibt (die Namen liest der Server einmal je Projekt im Hintergrund aus den Ordnern; bis dahin kommen nur die mit Quelltext), aber keine reinen Namespaces wie `System`, `Vcl` oder `System.Generics` und keine Kurzformen ohne einen Namespace des Projekts wie `DBConsts` für `Data.DBConsts` (DelphiLSP nennt beides; dpcc findet eine Unit auch ab einem späteren Namensteil, und hinter `System.` kommen die Units mit diesem Anfang, siehe [Besondere Stellen](#besondere-stellen)), die Bezeichnerliste keine qualifizierten Klassenmitglieder wie `TThread.Queue`. Schlüsselwörter: DelphiLSP schickte an der gemessenen Stelle (Anweisung, ohne Eingabe) dieselben 120 Wörter, auch solche wie `unit`, `program` oder `private`; dpcc nur die zur Stelle passenden, in einer Anweisung auch `procedure` und `function` (anonyme Methoden), am Anfang einer Anweisung `goto` und `asm`, hinter einem Routinenkopf die dort gültigen Direktiven (`overload`, `inline`, `external`, `stdcall`, `cdecl`, `deprecated` …), in einer property-Deklaration deren Wörter (`read`, `write`, `default`, `stored` …) und im Klassenkopf `sealed` und `abstract`; an diesen drei Stellen nur diese Wörter, keine Namen und keine Symbole aus nicht eingebundenen Units. Units in der Bezeichnerliste: DelphiLSP nennt nur den ersten Teil des Namens (`System` für `System.SysUtils` und `System.Classes`, dazu `SysInit`), jeweils am Ende des Bereichs dieser Unit, und die eigene Unit nicht; dpcc nennt jede Unit aus `uses` mit dem ganzen Namen, so wie sie dort steht, gesammelt hinter deren Bezeichnern, und die eigene hinter ihren. Nach `System.` bietet dpcc die Mitglieder der Unit `System` an und dahinter die Units aus `uses`, die mit `System.` beginnen (`SysUtils`, `Classes` …), damit `System.SysUtils.` erreichbar ist; eine Unit aus `uses` passt auch ab einem späteren Namensteil (`SysU` → `System.SysUtils`).

Was die IDE aus der Liste übernimmt (gemessen am 30.11.2026 mit einem Messserver in Delphi 12 und 13): Sie zeigt die
Einträge alphabetisch und übergeht `sortText`, filtert beim Weitertippen nach Teilwort im `label` (keine Wortanfänge
wie „TSL“, kein `filterText`) und fragt dabei nicht neu an, auch nicht mit `isIncomplete`. Übernommen wird mit Enter
oder Tab; Leerzeichen, `.`, `;` und `(` schließen die Liste ohne Übernahme, `commitCharacters` und `preselect`
übergeht sie. Eingesetzt wird `insertText`, sonst `label`; `textEdit`, `command` und Snippets (`insertTextFormat` 2
landet als Rohtext) übergeht sie. Bei Routinen mit Parametern setzt sie die Klammern selbst und öffnet die
Parameterhilfe. `additionalTextEdits` führt sie aus, aber eine Spalte zu weit rechts, ohne den Bereich zu ersetzen
und als eigenen Rückgängig-Schritt. Weiter gemessen in Delphi 12:

- Die Spalte zählt in UTF-8-Bytes, nicht in Zeichen: Umlaute vor der Stelle in derselben Zeile verschieben die
  Einfügung nach links.
- Steht vor der Stelle ein Tabulator, fehlt der Versatz um eine Spalte (vermutlich zählt die IDE dann in
  Tab-Spalten).
- Liegt die Stelle am Zeilenende, füllt die IDE mit einem Leerzeichen auf.
- Eine Einfügung in Spalte 0 zerreißt ein Wort, das ohne Einrückung am Zeilenanfang steht.
- Mehrzeiliger `newText` wirkt nur mit CRLF; ein bloßes LF geht verloren. Die Folgezeile rückt die IDE selbst ein.
- Zwei Änderungen in einer Zeile führt sie nacheinander aus, ohne die Stelle der zweiten um die erste zu verschieben.

Der Server schickt `additionalTextEdits` deshalb nur für Symbole aus nicht eingebundenen Units (ab zwei getippten
Zeichen, wie im Plugin; hinter dem Namen steht „+ Unit“, etwa „+ System.Classes“): Die Unit kommt als erster Eintrag
der passenden `uses`-Klausel (interface oder implementation, je nach Cursor) vor den ersten Namen, vor dem kein
`{$IFDEF}` offen ist, eingefügt vor dem Leerzeichen davor, so dass der Quelltext an der Stelle und eine Spalte weiter
rechts gültig ist. Der `uses`-Eintrag ist ein eigener Rückgängig-Schritt: Bis zum Stand vor dem Übernehmen sind es
drei Schritte, wenn ein Wortanfang getippt war, sonst zwei (erst der `uses`-Eintrag, dann der eingesetzte Name, dann
kommt der getippte Wortanfang zurück; ohne getipptes Zeichen, etwa direkt nach „.“, entfällt der dritte). Kein
solcher Eintrag kommt, wenn der Abschnitt noch keine `uses`-Klausel hat, der erste Name ganz links steht, direkt
davor kein Leerzeichen steht (etwa `uses{Kommentar}A`) oder in seiner Zeile vor ihm ein Tabulator oder ein Zeichen
außerhalb von ASCII steht (etwa ein Umlaut in `{Größe}`): Dort landete die Einfügung mitten im Text.

Geprüft in Delphi 12: Das Übernehmen trägt die Unit in allen genannten Formen ein (eine Unit je Zeile, alles in einer
Zeile, `uses` und erste Unit in einer Zeile), im interface wie in der implementation; nur die Klausel des eigenen
Abschnitts ändert sich. Aus `uses System.SysUtils, System.Math;` wird
`uses  System.Classes,System.SysUtils, System.Math;`: Die IDE fügt eine Spalte weiter rechts ein, das Ergebnis ist
gültig. In Delphi 13 gilt dasselbe gemessene Verhalten der IDE bei Zusatzänderungen; das Übernehmen selbst ist dort
nicht nachgeprüft.

Die Einstellung „Unit automatisch in uses eintragen“ liest der Server als `completion.autoUses` aus `settings.json`,
ohne Neustart ab der nächsten Liste; auf der Seite dpcc ist sie auch im Server-Betrieb bedienbar. Ist sie aus,
schickt er solche Einträge gar nicht. Veraltete Einträge zeigt die IDE nur mit `deprecated: true` grau (das Bit
0x10000000 und `tags` ändern nichts); der Server schickt Bit und `deprecated`. `completionItem/resolve` fragt nur
Delphi 13 an (bei jedem Markieren); eine dort gelieferte `documentation`, ein `detail` oder eine Änderung zeigt bzw.
übernimmt keine der beiden Versionen, `labelDetails` ebenso wenig. Die IDE schickt kein `locale`; der Server nimmt für
Texte wie „optional, Standard …“ die Sprache der Windows-Oberfläche, wenn `language` in `settings.json` nichts
anderes sagt.

Delphi-Version: Der Server nimmt die Version der IDE, die ihn startet (aus `processId` in `initialize`), schon vor deren Projektdaten, auch wenn die .dproj zuletzt mit einer anderen Version gespeichert wurde. Units einer anderen Installation nimmt er weder in den Index noch aus einem Cache, ausgenommen Ordner, die das Projekt selbst nennt (wie im Plugin, siehe [Index und Cache](index-cache.md#andere-delphi-installationen)); in früheren Fassungen konnte Delphi 12 so etwa bei `TStringList` in die Quellen von Delphi 13 springen. Den Rumpf einer Bibliotheks-Routine bei definition und implementation liefert der gemeinsame Kern, im Plugin wie im Server.

### Besondere Stellen

Was die Liste der IDE an den besonderen Stellen aus [Bedienung › Was die Liste anbietet](usage.md#was-die-liste-anbietet)
bekommt (gemessen am 1.12.2026 direkt an `dpcc.LspServer.exe` mit dem Handshake der IDE, Win32 und Win64). Einträge,
deren Änderung nur das Wort am Cursor durch eine Zeile Text ersetzt, schickt der Server als `insertText`; das setzt die
IDE selbst ein. Alles, was eine zweite Änderung, Platzhalter, einen Befehl oder das Ersetzen von Text links vom Wort
braucht, gibt es nur im Plugin-Betrieb.

| Stelle | Server-Betrieb |
|---|---|
| `case X of` mit Aufzählungstyp | Werte der Aufzählung wie im Plugin |
| alle bzw. die fehlenden Werte als `case`-Zweige einfügen | nur im Plugin (mehrzeilige Vorlage) |
| erwartete Aufzählung (Zuweisung, Argument, Vergleich) | Werte der Aufzählung wie im Plugin |
| Mengenkonstruktor `[…]` | Werte der Aufzählung; der Mengenmodus mit Kontrollkästchen nur im Plugin |
| Attribute `[…]` vor einer Deklaration | Namen ohne die Endung `Attribute` wie im Plugin |
| nach `{$` | Direktiven mit ihrer Beschreibung, auch wenn „Reservierte Wörter anzeigen“ aus ist (neu; vorher nur als Schlüsselwörter ohne Beschreibung) |
| `{$IFDEF …}` usw. | bedingte Symbole wie im Plugin |
| `{$I …}`, `{$INCLUDE …}` | Dateinamen (neu), kind 17 mit dem Ordner als `detail` |
| `property … read` / `write` | passende Felder und Methoden; eine neue Zugriffsmethode anlegen nur im Plugin |
| `inherited` | die gleichnamige Methode mit den eigenen Argumenten als ein Text, etwa `DoIt(A, B)` (neu; vorher fehlte sie ganz), dahinter die übrigen Methoden der Vorfahren |
| `raise`, `on E:` | Exception-Klassen, bei `raise` mit Konstruktoraufruf; aus nicht eingebundenen Units mit „+ Unit“, wenn der Abschnitt schon eine `uses`-Klausel hat |
| `procedure` / `function` im Klassenrumpf (überschreiben) | nur im Plugin (Rumpf im implementation-Teil) |
| leere Zeile einer Klasse mit Interface | nur im Plugin (Deklaration und Rumpf) |
| erwarteter Methodenreferenztyp | passende Methoden; „Neue Methode …“ und das Gerüst einer anonymen Methode nur im Plugin (Zusatzänderungen bzw. Platzhalter) |
| Postfix-Vorlagen | nur im Plugin (ersetzen den Ausdruck vor dem Punkt) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | Feld- bzw. Parameternamen (neu) |
| `uses` hinter einem Namensraum (`uses System.`, `System.Sy`) | die Units mit diesem Anfang, jeweils nur mit dem Rest des Namens (`SysUtils`, `Generics.Collections`), weil die IDE nur das Wort am Cursor hinter dem Punkt ersetzt (neu; vorher der volle Name) |
| nach `<` eines generischen Typs | Typargumente wie im Plugin |
| Namensposition einer Deklaration | Namensvorschläge (neu), mit dem Typ als `detail` |
| `///`-Block | „Parameter abgleichen“ nur im Plugin (mehrere Änderungen) |
| Name in mehreren Units deklariert | die Variante, die der Compiler wählt; die übrigen (eingesetzt mit Unit, etwa `System.Classes.TList`) nur im Plugin |

Nicht in der IDE nachgeprüft: ob sie die Liste in einer Direktive und in einer Zeichenkette überhaupt anfragt und ob
sie hinter `DoIt(A, B)` noch eigene Klammern setzt.

## Siehe auch

- [Einstellungen › Betriebsart](settings.md#betriebsart)
- [Architektur](architecture.md): Server, Index und Ablauf einer Anfrage
- [Index und Cache](index-cache.md)
