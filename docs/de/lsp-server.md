Deutsch | [English](../en/lsp-server.md) | [Français](../fr/lsp-server.md)

# LSP-Server (dpcc.LspServer.exe)

[Übersicht](index.md) › LSP-Server

`dpcc.LspServer.exe` ist dpcc als eigenständiger Language Server. Er spricht das Language Server Protocol über
stdin/stdout. Drinnen arbeitet derselbe Server wie im Plugin (Index, Vervollständigung, Hover, Parameterhilfe,
Sprungziele); dazu kommt die Strukturansicht (`textDocument/documentSymbol`).

Es gibt zwei Wege, ihn zu benutzen:

- **In der Delphi-IDE:** In der [Betriebsart Server](#betriebsart-server) startet das Plugin die EXE selbst als
  eigenen Prozess und zeigt Liste, Tooltip und Parameter-Hint von dpcc wie in der Betriebsart Plugin.
- **In anderen Editoren:** als LSP-Server über stdio (siehe [Andere Editoren](#andere-editoren)).

Der eingebaute Sprachserver des Plugins (Betriebsart Plugin) und die EXE arbeiten in einer IDE nie gleichzeitig.

## Was sich geändert hat

Früher hieß „Betriebsart Server“: dpcc lenkte den Start von `DelphiLSP.exe` auf `dpcc.LspServer.exe` um, und die IDE
zeigte ihre eigenen Fenster. Das gibt es nicht mehr. Jetzt ist Server die Betriebsart Plugin, nur läuft der
Sprachserver als eigener Prozess.

| | Früher (Umleitung) | Jetzt |
|---|---|---|
| Wer startet `dpcc.LspServer.exe` | die IDE, weil dpcc ihren Start von `DelphiLSP.exe` umlenkte | das Plugin selbst, als Kindprozess von `bds.exe` |
| Fenster | Liste, Hint und Tooltip der IDE | Liste, Tooltip und Parameter-Hint von dpcc, im selben Aussehen wie in Plugin |
| `DelphiLSP.exe` | durch `dpcc.LspServer.exe` ersetzt | Delphi 12: läuft daneben weiter (Fehlermarkierung, Strukturansicht, Strg+Klick). Delphi 13: dpcc ist der Code-Insight-Anbieter. |
| Feld „Code Insight-Manager“ der IDE | DelphiLSP | Delphi 13: dpcc. Delphi 12: weiter DelphiLSP („Delphi (Sprachserverprotokoll)“) |
| Optionen der Seite dpcc | in Server bis auf drei grau | in Plugin und Server alle bedienbar |
| Optionen der IDE | sechs eigene Code-Insight-Optionen der Betriebsart Server | dieselben Schalter wie in Plugin; ein Wechsel zwischen Plugin und Server schreibt nichts an der IDE |
| Wechsel der Betriebsart | Delphi 13: beim nächsten Öffnen einer Projektgruppe | Delphi 13: zwischen Plugin und Server mit OK sofort. Delphi 12: jeder Wechsel nach dem Neustart von Delphi 12 |
| `dpcc.LspServer.exe` fehlt | es startete das originale DelphiLSP | es arbeitet der eingebaute Sprachserver von dpcc |
| Protokoll | Zeilen „LSP-Umleitung: …“ | Zeilen „Sprachserver: …“ (siehe [Protokoll](#protokoll)) |

Für Umsteiger:

- Wer Server gewählt hatte, muss nichts tun: Die Betriebsart bleibt Server, und dpcc überführt den Stand der
  früheren Betriebsart Server beim ersten Start einmal.
  - **Delphi 12:** dpcc stellt dabei sechs Code-Insight-Optionen der IDE um. Eine Zeile im Reiter **dpcc** des
    Meldungsfensters nennt sie („Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (…). Die IDE liest sie
    erst beim nächsten Start von Delphi 12; bis dahin gelten die bisherigen.“). Sie wirken nach einem weiteren
    Neustart.
  - **Delphi 13:** dpcc wird Code-Insight-Anbieter („dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt;
    wirkt nach dem Neustart von Delphi.“).
  - Einzelheiten: [Einstellungen](settings.md#umschalten).
- „Aus“ stellt die Werte von vor dpcc wieder her.
- **Delphi 12:** Das Feld „Code Insight-Manager“ (Editor › Sprache) zeigt in Plugin und Server weiter „Delphi
  (Sprachserverprotokoll)“. Das ist kein Fehler: Wer antwortet, sagt der Satz auf der Seite dpcc und im Reiter
  **dpcc** (siehe [Wer antwortet](#wer-antwortet)).
- Die Ablage der EXE bleibt `%LOCALAPPDATA%\dpcc.LspServer`; der dort aufgebaute Index gilt weiter.
- `dpcc.LspServer.exe` als LSP-Server für andere Editoren ist unverändert.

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
(für andere Clients als RAD Studio auch `textDocument/implementation`). Es gibt keine Code-Diagnosen und kein
Weiterreichen an DelphiLSP.

## Aufruf

```
dpcc.LspServer.exe [--cache-root <Ordner>] [--log-level debug|info|warning|error] [--no-log] [--version] [--help]
```

Werte gehen auch mit Gleichheitszeichen (`--cache-root=<Ordner>`, `--log-level=debug`); `-h` und `/?` wirken wie
`--help`. Ohne `--log-level` gilt `info`. Weitere Parameter werden übergangen. Der Server antwortet auf `initialize` sofort und lädt Projekt und Index im
Hintergrund; bis der Index steht, sind Antworten leer oder unvollständig, statt auf ihn zu warten. Er endet nach `exit`
(als Benachrichtigung oder als Anfrage mit id), am Ende der Eingabe oder wenn der Prozess aus `processId` von
`initialize` endet. Der Arbeitsordner spielt keine Rolle.

Die EXE gibt es für Win32 und Win64; beide bedienen Delphi 12 und Delphi 13. Sie hängt an keinem BPL. Das Plugin
(32 Bit) startet auch die 64-Bit-EXE.

## Betriebsart Server

In der Betriebsart Server arbeitet dpcc wie in der Betriebsart Plugin: Liste, Tooltip und Parameter-Hint zeigt dpcc
selbst, im selben Aussehen, und alle Optionen der Seite dpcc gelten. Der Unterschied: Der Sprachserver läuft nicht in
der IDE, sondern als eigener Prozess `dpcc.LspServer.exe`. Das Plugin startet ihn selbst, als Kindprozess von
`bds.exe` und ohne Fenster, und spricht mit ihm das Language Server Protocol über stdin/stdout.

- Vorteil: Der Index liegt außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht mit.
- Start: sobald der Editor eine Quelltextdatei zeigt, die dpcc bedient (`.pas`, `.dpr`, `.dpk`, `.inc`), spätestens
  mit der ersten Anfrage; im Hintergrund, ohne dass die IDE wartet.
- Ende: beim Wechsel auf Aus, beim Entladen des Plugins und mit der IDE. Endet die IDE, ohne das Plugin zu entladen,
  beendet Windows den Server mit.
- Endet der Server von selbst, startet dpcc ihn mit der nächsten Anfrage neu; der Satz unter
  [Wer antwortet](#wer-antwortet) sagt es.
- Im Delphi-Programmordner ändert dpcc nichts, Administratorrechte braucht es nicht.

Für die IDE ist Server dasselbe wie Plugin:

| | Delphi 12 | Delphi 13 |
|---|---|---|
| Feld „Code Insight-Manager“ (Editor › Sprache) | bleibt DelphiLSP („Delphi (Sprachserverprotokoll)“) | dpcc |
| `DelphiLSP.exe` | läuft daneben weiter: Fehlermarkierung, Strukturansicht, Strg+Klick | dpcc benutzt es nicht; für Delphi-Dateien fragt die IDE dpcc |
| Liste, Tooltip, Parameter-Hint | dpcc, neben DelphiLSP | dpcc |
| Wechsel zwischen Plugin und Server | nach dem Neustart von Delphi 12 | mit OK sofort |
| Wechsel von oder zu Aus | nach dem Neustart von Delphi 12 | mit OK sofort, wenn das Feld „Code Insight-Manager“ im selben Dialog mitgegangen ist, sonst nach dem Neustart |

Die Optionen der IDE, die dpcc stellt, sind in Plugin und Server dieselben; ein Wechsel zwischen beiden schreibt
nichts an der IDE. „Aus“ stellt die Werte von vor dpcc wieder her. Einzelheiten:
[Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).

### Einschalten

Findet dpcc die EXE, ist Server die Vorgabe: Beim ersten Start ohne gespeicherte Betriebsart
stellt dpcc sie selbst ein (siehe [Einstellungen](settings.md#ablage)). Von Hand, etwa aus einer anderen Betriebsart:

1. Die EXE bereitstellen: sie aus dem ZIP an einen der [Orte](#wo-dpcc-die-exe-sucht) legen oder selbst bauen
   (siehe [Installation](installation.md#lsp-server)).
2. **Tools › Optionen › Drittanbieter › Code Completion - dpcc**, Betriebsart „Server – dpcc.LspServer.exe als eigener Prozess
   (Vorgabe)“ wählen und mit **OK** schließen.
3. Delphi 13: Kam der Wechsel aus Plugin, gilt er mit OK sofort; dpcc beendet den eingebauten Sprachserver und
   startet `dpcc.LspServer.exe`. Kam er aus Aus, wird dpcc Code-Insight-Anbieter: mit OK sofort, wenn das Feld „Code
   Insight-Manager“ der IDE im selben Dialog mitgegangen ist (siehe
   [Einstellungen](settings.md#beide-stellen-im-optionsdialog)), sonst nach dem Neustart von Delphi.
   Delphi 12: Der Wechsel gilt aus jeder Betriebsart erst nach dem Neustart von Delphi 12. OK speichert nur die
   Wahl, die Sitzung arbeitet bis dahin in der Betriebsart vom Start weiter, und der Reiter **dpcc** sagt es an
   („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart
   Plugin.“; siehe [Einstellungen](settings.md#umschalten)).

Die Betriebsart gilt je Delphi-Version (siehe [Einstellungen](settings.md#betriebsart)). Zurück geht es mit „Plugin“
(der eingebaute Sprachserver arbeitet) oder mit „Aus“ (dpcc beendet `dpcc.LspServer.exe` und stellt an der IDE die
Werte von vor dpcc wieder her).

### Wenn die EXE fehlt oder nicht passt

- **Die EXE fehlt:** Auf der Seite ist „Server“ grau, mit dem Hinweis „Nicht wählbar: dpcc.LspServer.exe wurde nicht
  gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen).“ Ist Server schon gewählt, bleibt es gewählt, und es
  arbeitet der eingebaute Sprachserver von dpcc; dpcc bleibt also benutzbar. Der Satz sagt es („Server gewählt;
  dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute Sprachserver von dpcc.“), das Protokoll
  ebenso („Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP
  neben das Plugin legen oder selbst bauen); es arbeitet der eingebaute Sprachserver von dpcc“). Abhilfe: die EXE aus dem ZIP neben das Plugin
  legen oder selbst bauen (siehe [Installation](installation.md#lsp-server)).
- **Die Version passt nicht zum Plugin:** Eine Zeile steht in `dpcc.log` und im Reiter **dpcc** („Sprachserver:
  dpcc.LspServer.exe hat Version …, das Plugin …; er arbeitet trotzdem. Plugin und Server aus demselben Stand
  installieren.“). Der Server arbeitet trotzdem.
- Der Hint am Feld „Server“ nennt den gefundenen Ort („Programm: …“).

### Wo dpcc die EXE sucht

Relativ zum geladenen Plugin; auf 64-Bit-Windows jeweils zuerst die 64-Bit-EXE (`win64`, `Win64`), dann die
32-Bit-EXE. Liegt die EXE an mehreren Orten, nimmt dpcc die neueste Datei; bei gleicher Änderungszeit gilt die
Reihenfolge der Tabelle.

| Aufbau | Plugin | EXE |
|---|---|---|
| eigener Bau | `Output\Win32\<Konfiguration>\Bpl` | `Output\Win64\<Konfiguration>\Bin`, ersatzweise `Output\Win64\Debug\Bin` und `Output\Win64\Release\Bin`, dann dieselben unter `Output\Win32` |
| zuletzt | beliebig | neben dem Plugin, etwa aus dem ZIP dorthin gelegt |

Für den eigenen Bau unter Delphi 12 (Konfiguration D12) heißt das: zuerst `Output\Win64\D12\Bin`, dann
`Output\Win64\Debug\Bin` und `…\Release\Bin`, dann dieselben unter `Output\Win32`.

### Protokoll

Jeder Schritt steht als Zeile in `dpcc.log` (`%LOCALAPPDATA%\dpcc\Logs`):

| Zeile | Bedeutung |
|---|---|
| `Sprachserver von dpcc: startet bei Bedarf (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt es nicht mehr` | Beim Anmelden des Plugins: welchen Sprachserver dpcc in dieser Sitzung startet. Varianten: `… (Betriebsart Plugin, eingebaut); …`, `… (Betriebsart Server, eingebaut, weil dpcc.LspServer.exe nicht gefunden wurde); …`; in der Betriebsart Aus `Sprachserver von dpcc: startet nicht (Betriebsart Aus); die Umleitung von DelphiLSP gibt es nicht mehr`. |
| `Sprachserver: dpcc.LspServer.exe gestartet (PID n), Ablage %LOCALAPPDATA%\dpcc.LspServer; Warnungen und Fehler des Servers stehen in seinem eigenen Protokoll unter %LOCALAPPDATA%\dpcc.LspServer\Logs\LspServer` | Der Server läuft als eigener Prozess mit der Prozessnummer n. In der Betriebsart Plugin: `Sprachserver: eingebaut gestartet`. |
| `Sprachserver: eingebaut gestartet, weil dpcc.LspServer.exe nicht gefunden wurde` | Server ist gewählt, die EXE fehlt; es arbeitet der eingebaute Sprachserver. Dazu `Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen); es arbeitet der eingebaute Sprachserver von dpcc`. |
| `Sprachserver: dpcc.LspServer.exe hat Version x, das Plugin y; er arbeitet trotzdem. Plugin und Server aus demselben Stand installieren.` | Die Version der EXE passt nicht zum Plugin; dieselbe Zeile steht im Reiter **dpcc**. Variante: `Sprachserver: dpcc.LspServer.exe nennt keine Version; das Plugin hat y; …`. |
| `Sprachserver: dpcc.LspServer.exe wird beendet (Betriebsart Aus)` | Beim Wechsel auf Aus beendet dpcc den laufenden Server. |
| `Frühstart: Start des Sprachservers angestoßen (Datei .pas im Editor angezeigt, Betriebsart Server)` | Betriebsarten Plugin und Server: Sobald der Editor eine Quelltextdatei zeigt, die dpcc bedient (`.pas`, `.dpr`, `.dpk`, `.inc`), stößt dpcc den Start seines Sprachservers an, im Hintergrund und ohne dass die IDE wartet. Nicht beim Laden des Plugins, solange keine Datei angezeigt wird, und nicht in der Betriebsart Aus. |
| `Frühstart: angestoßen um 21:15:07, Sprachserver bereit nach 1840 ms` | Ausgang dieses Starts: wann er angestoßen wurde und nach wie vielen Millisekunden der Server bereit war. Varianten: `… Start fehlgeschlagen oder verworfen nach n ms`, `… Start abgebrochen, bevor der Sprachserver bereit war`. |
| `Frühstart: nicht angestoßen (Betriebsart Aus)` | Warum der Start beim Anzeigen einer Datei unterblieb. Weitere Gründe: `Manager abgeschaltet`, `keine Datei von dpcc angezeigt`, `zurückgehalten` (Sperrzeit nach einem Fehlschlag oder nach zwei gleichen Abstürzen angehalten). |
| `Liste: Anfrage fiel in den Start des eingebauten Servers; nachgeholt 1840 ms nach der Anfrage` | Eine Anfrage kam, während der Sprachserver noch startete. dpcc hat sie nach dem Start nachgeholt, weil der Cursor noch an der Stelle stand (Liste: im selben Wort, Parameterhilfe: in der Zeile an oder hinter der Stelle, Tooltip: die Maus auf demselben Wort) und höchstens 10 s vergangen waren. Ebenso `Parameterhilfe: …` und `Tooltip: …`. Sonst `… nicht nachgeholt (<Grund>, n ms nach der Anfrage)` mit den Gründen `Start fehlgeschlagen oder verworfen`, `dpcc nicht mehr zuständig`, `zu spät`, `andere Datei aktiv`, `andere Zeile`, `Text der Zeile geändert`, `Cursor bewegt`, `mit Esc geschlossen`, `anderes Popup offen`. |
| `Sprachserver von dpcc startet nicht: Betriebsart Aus, dort antwortet DelphiLSP` | In der wirksamen Betriebsart Aus startet dpcc keinen Sprachserver. Steht in Delphi 12 ein Wechsel aus, mit dem Zusatz `; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12`. |
| `Betriebsart: Server gewählt; es antwortet dpcc.LspServer.exe (PID n, gestartet von dpcc).` | Der gemessene Satz „wer antwortet“, derselbe wie im Reiter **dpcc** des Meldungsfensters und auf der Seite; einmal nach dem Start und danach bei jeder Änderung (siehe [Wer antwortet](#wer-antwortet)). |
| `IDE-Kontext: Betriebsart Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc startet dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin` | Einmal je Delphi-Version: Der Stand der früheren Betriebsart Server ist überführt (siehe [Was sich geändert hat](#was-sich-geändert-hat)). |

Zeilen „LSP-Umleitung: …“ schreibt dpcc nicht mehr. Das eigene Protokoll der EXE liegt unter ihrer [Ablage](#ablage).

### Wer antwortet

Ob wirklich `dpcc.LspServer.exe` antwortet, sagt ein gemessener Satz: im Reiter **dpcc** des Meldungsfensters
(Ansicht › Tool-Fenster › Meldungen), auf der Seite dpcc unter der Betriebsart und in `dpcc.log`. Er entsteht aus
dem, was läuft (Stand des Sprachservers von dpcc, Prozessnummer und Lebenszeichen von `dpcc.LspServer.exe`,
Lebenszeichen des `DelphiLSP.exe` der IDE), nicht aus der Registry.

| Lage | Satz |
|---|---|
| Der Server läuft (Delphi 13) | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234, gestartet von dpcc).“ |
| Der Server läuft (Delphi 12) | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234, gestartet von dpcc; daneben DelphiLSP von Embarcadero).“ |
| Noch keine Quelltextdatei im Editor angezeigt | „Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet, sobald eine Quelltextdatei im Editor angezeigt wird.“ |
| `dpcc.LspServer.exe` hat sich beendet | „Server gewählt; dpcc.LspServer.exe (PID 1234) ist beendet, dpcc startet es mit der nächsten Anfrage neu.“ |
| `dpcc.LspServer.exe` fehlt | „Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute Sprachserver von dpcc.“ |
| Delphi 13, gleich nach dem Wechsel von Plugin auf Server | „Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc diesen Sprachserver beendet.“ |
| Delphi 12, Server nur gewählt | „Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.“ |

Im Reiter steht der Satz einmal nach dem Start und danach nur, wenn er sich ändert. Die IDE wartet dabei auf nichts.
Im Task-Manager von Windows hängt `dpcc.LspServer.exe` als Kindprozess unter `bds.exe`; der Satz nennt seine
Prozessnummer (PID). In Delphi 12 läuft daneben `DelphiLSP.exe`, ebenfalls unter `bds.exe`.

### Gegenseitiger Ausschluss

- In einer IDE arbeitet immer nur ein Sprachserver von dpcc: in der Betriebsart Plugin der eingebaute, in Server
  `dpcc.LspServer.exe` (ohne die EXE der eingebaute), in Aus keiner.
- Beim Wechsel zwischen Plugin und Server (Delphi 13, mit OK) beendet dpcc den laufenden Sprachserver und startet
  den anderen. Bis dahin lautet der Satz „… es antwortet noch …, bis dpcc diesen Sprachserver beendet.“
- Beim Wechsel auf Aus beendet dpcc ein laufendes `dpcc.LspServer.exe`.
- Das `DelphiLSP.exe` der IDE gehört nicht dazu: dpcc startet, ersetzt und beendet es nicht. In Delphi 12 läuft es in
  jeder Betriebsart neben dpcc.

### Grenzen

- `dpcc.LspServer.exe` liefert keine Code-Diagnosen. Die Fehlermarkierung (Error Insight) kommt in Delphi 12 von
  DelphiLSP; in Delphi 13 fehlt sie in den Betriebsarten Plugin und Server, weil dort dpcc der Anbieter ist. dpcc
  setzt `ErrorInsightLevel` nicht.
- Nicht unterstützt: die 64-Bit-IDE von Delphi 13 (`bin64\bds.exe`, `Known Packages x64`). Das Plugin ist 32 Bit
  und lädt dort nicht.
- Der Absturz von Delphi 12 beim Anzeigen einer Unit mit Gleitkommazahl tritt mit DelphiLSP als Manager nicht auf,
  also in keiner Betriebsart von dpcc (in Delphi 12 bleibt DelphiLSP auch in Plugin und Server Manager); mit einem
  anderen Manager fängt ihn der Gleitkomma-Schutz ab (siehe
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

Startet das Plugin die EXE (Betriebsart Server), übergibt es ihr den Ordner ausdrücklich mit `--cache-root`: den Wert
von `DPCC_LSPSERVER_CACHE_ROOT`, sonst `%LOCALAPPDATA%\dpcc.LspServer`. „Index neu aufbauen“ auf der Seite dpcc leert
in der Betriebsart Server genau diesen Ordner und baut den Index der EXE neu auf.

Caches schreibt der Server über eine Zwischendatei mit anschließendem Umbenennen; ein hartes Ende des Prozesses
hinterlässt deshalb keinen halben Cache.

## Projektdaten aus der IDE

Der LSP-Client der IDE (RAD Studio) meldet das aktive Projekt per `workspace/didChangeConfiguration`. Schickt ein
Client diese Daten, liest der Server daraus:

| Feld | Verwendung |
|---|---|
| `project` | Hauptdatei (.dpr/.dpk); die .dproj daneben wird Arbeitsbereich, wenn die geöffneten Dateien sie nicht schon ergeben |
| `dllname` | Delphi-Version (`dcc32290.dll` → 23.0, `dcc32370.dll` → 37.0) und Plattform (`dcc32` Win32, `dcc64` Win64) |
| `dccOptions` | `-D` Symbole, `-NS` Namespaces, `-U` Pfade: im Installations- oder Studio-Ordner als Bibliothek, sonst als Suchpfad des Projekts |
| `browsingPaths` | Browsing Path der IDE (Quelltexte der Bibliothek) |
| `CommonAppData` | Profil der IDE (`bds -r`), unter dem der Server Variablen und Pfade liest |

Ohne diese Daten (anderer Client) leitet der Server Projekte aus den geöffneten Dateien ab: die .dproj im Ordner der
Datei oder darüber (welche bei mehreren, steht unter [Projektdatei finden](#projektdatei-finden)).

## Wissensdienst für andere Plugins

Stufe 1, unveröffentlicht. dpcc gibt anderen Plugins der 32-Bit-IDE Wissen aus seinem Index weiter, ohne eigene
Meldungen oder Code-Aktionen (Option „Wissen für andere Plugins anbieten“, Registry-Wert `KnowledgeService`, Vorgabe
an; siehe [Einstellungen](settings.md#ide)).

- Plugin: Die Komponente `DpccKnowledgeService` unter `Application` bietet das Interface `IDpccKnowledge1`
  (`{DA1D5481-C0F5-4ACB-AF0C-8D80D154BBA2}`, Unit `dpcc.Knowledge.Contract`, nur RTL). Ein anderes Plugin findet sie
  mit `Application.FindComponent('DpccKnowledgeService')` und `Supports`, ruft sie nur im Hauptthread und hält das
  Interface nur während eines Aufrufs. `DeclaringUnits(Datei, Name, WartenMs, out Text)` wartet höchstens 250 ms und
  liefert `1` (fertig), `0` (später noch einmal fragen) oder `-1` (nichts).
- Text: eine Zeile je Unit, Spalten durch Tabulator getrennt: Unit, Herkunft (`P` Projekt, `S` Suchpfad, `L`
  Bibliothek, `I` Package der IDE), Art, Nutzung, Kurzform (`1`/`0`), Kurzname. Eine erste Zeile `#indexing` sagt,
  dass der Index noch aufgebaut wird.
- Server: Die Anfrage `dpcc/declaringUnits` mit `{"textDocument":{"uri":…},"name":"TStringList"}` antwortet mit
  `available`, `indexing`, `generation`, `total` und `units` (`unit`, `origin`, `kind`, `usage`, `shortForm`,
  `shortName`). Sie wartet nie auf den Index. Unter `experimental.dpcc` steht sie nur für das Plugin; fremde
  Clients sehen sie dort nicht, auch nicht mit `dpccExtensions`.
- Rangfolge: Projekt vor Suchpfad vor Bibliothek vor IDE-Package, dann Scope in den Unit-Namespaces des Projekts,
  dann Typ vor Routine vor Variable vor Konstante, dann Nutzung, dann Name. Die eigene Unit fehlt.

## Clients

Meldet sich der Client in `initialize` als `RAD Studio`, antwortet der Server in der Form des originalen DelphiLSP
und schickt keine eigenen Benachrichtigungen. Jeder andere Client bekommt Standard-LSP. Das Plugin meldet sich als
`dpcc` und bekommt Standard-LSP: Seit dpcc den Start von `DelphiLSP.exe` nicht mehr umlenkt, fragt die Delphi-IDE die
EXE nicht mehr selbst. Die Form für RAD Studio bleibt für Clients, die sich so melden; die folgenden beiden
Abschnitte beschreiben sie.

### Form der Antworten für RAD Studio

Gemessen am 27.11.2026 in Delphi 12 und 13 am originalen DelphiLSP (in der laufenden IDE); die Fenster eines solchen
Clients sehen damit aus wie mit dem Original, nur der Inhalt kann abweichen.

| Anfrage | Form |
|---|---|
| hover | `contents` ist **ein** HTML-String im Gerüst von Help Insight (`HelpInsight.css`): Kopfzeile wie `function TProbe.Twice(const A: Integer): Integer`, Verweis `Datei (Zeile)`, dann Zusammenfassung, Parameter, Rückgabe, Bemerkungen aus dem XMLDoc. Frühere Fassungen schickten hier Klartext, den die IDE als HTML zeigte (Zeilen liefen zusammen). |
| signatureHelp | Kopfzeile mit Klasse bzw. Unit vor dem Namen (`function TProbe.Add(…)`, `function System.SysUtils.IntToStr(…)`; die eigene Unit nicht); je Parameter ein Eintrag mit Typ (`A: Integer`, Gruppen wie `A, B: Integer` aufgelöst), `documentation` als HTML (`kind` html) bzw. je Parameter `kind` xml; ein Standardwert steht wie im Parameter-Hint des Plugins zusätzlich in dessen Doku („optional, Standard 0“) |
| definition, declaration, typeDefinition, implementation | **ein** Location-Objekt (kein Array); geöffnete Dateien mit derselben URI-Schreibweise wie in `didOpen`; definition und implementation auf eine Routine der Bibliothek springen wie DelphiLSP zu ihrem Rumpf |
| completion | `kibitzkind` 2 nach `.`, 7 ohne Punkt, 15 in der uses-Klausel; `sortText` hexadezimal; Überladungen einzeln; `kind`, `detail` und `DCC_Flags` je Symbolart wie DelphiLSP; Zweige nicht aktiver `{$IFDEF}` fehlen; die ganze Liste (bis 5000 Einträge) statt der ersten 1000; in der Bezeichnerliste auch die eigene Unit und die aus `uses` (kind 17, `detail` `;`, `DCC_Flags` 0x4026, laufende Nummer wie DelphiLSP); die zur Stelle passenden Schlüsselwörter (Anweisung, Deklaration, Klassenrumpf, Typ; genauer siehe [Bedienung](usage.md)), auch ohne Eingabe, nie nach `.`, alphabetisch am Ende der Bezeichnerliste (kind 14, `sortText` `k000` …), nur wenn beides gilt: Die IDE meldet `enableKeyWordCompletion` = true (ihre Option „Reservierte Wörter anzeigen“, `Show Reserved Words`, ist an), und `completion.keywords` in `settings.json` ist an („Reservierte Wörter in der Liste zeigen“ auf der Seite dpcc); ist eins von beiden aus, keine |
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
ohne Neustart ab der nächsten Liste. Ist sie aus, schickt er einem Client RAD Studio solche Einträge gar nicht.
Veraltete Einträge zeigt die IDE nur mit `deprecated: true` grau (das Bit
0x10000000 und `tags` ändern nichts); der Server schickt Bit und `deprecated`. `completionItem/resolve` fragt nur
Delphi 13 an (bei jedem Markieren); eine dort gelieferte `documentation`, ein `detail` oder eine Änderung zeigt bzw.
übernimmt keine der beiden Versionen, `labelDetails` ebenso wenig. Die IDE schickt kein `locale`; der Server nimmt für
Texte wie „optional, Standard …“ die Sprache der Windows-Oberfläche, wenn `language` in `settings.json` nichts
anderes sagt.

Delphi-Version: Der Server nimmt die Version der IDE, die ihn startet (aus `processId` in `initialize`), schon vor deren Projektdaten, auch wenn die .dproj zuletzt mit einer anderen Version gespeichert wurde. Units einer anderen Installation nimmt er weder in den Index noch aus einem Cache, ausgenommen Ordner, die das Projekt selbst nennt (wie im Plugin, siehe [Index und Cache](index-cache.md#andere-delphi-installationen)); in früheren Fassungen konnte Delphi 12 so etwa bei `TStringList` in die Quellen von Delphi 13 springen. Den Rumpf einer Bibliotheks-Routine bei definition und implementation liefert der gemeinsame Kern, im Plugin wie im Server.

### Besondere Stellen

Was ein Client RAD Studio an den besonderen Stellen aus
[Bedienung › Was die Liste anbietet](usage.md#was-die-liste-anbietet) bekommt (gemessen am 1.12.2026 direkt an
`dpcc.LspServer.exe` mit dem Handshake der IDE, Win32 und Win64). Einträge,
deren Änderung nur das Wort am Cursor durch eine Zeile Text ersetzt, schickt der Server als `insertText`; das setzt die
IDE selbst ein. Alles, was eine zweite Änderung, Platzhalter, einen Befehl oder das Ersetzen von Text links vom Wort
braucht, gibt es nur in den Fenstern von dpcc (Betriebsarten Plugin und Server).

| Stelle | Antwort an RAD Studio |
|---|---|
| `case X of` mit Aufzählungstyp | Werte der Aufzählung wie in den Fenstern von dpcc |
| alle bzw. die fehlenden Werte als `case`-Zweige einfügen | nur in den Fenstern von dpcc (mehrzeilige Vorlage) |
| erwartete Aufzählung (Zuweisung, Argument, Vergleich) | Werte der Aufzählung wie in den Fenstern von dpcc |
| Mengenkonstruktor `[…]` | Werte der Aufzählung; der Mengenmodus mit Kontrollkästchen nur in den Fenstern von dpcc |
| Attribute `[…]` vor einer Deklaration | Namen ohne die Endung `Attribute` wie in den Fenstern von dpcc |
| nach `{$` | Direktiven mit ihrer Beschreibung, auch wenn „Reservierte Wörter anzeigen“ aus ist (neu; vorher nur als Schlüsselwörter ohne Beschreibung) |
| `{$IFDEF …}` usw. | bedingte Symbole wie in den Fenstern von dpcc |
| `{$I …}`, `{$INCLUDE …}` | Dateinamen (neu), kind 17 mit dem Ordner als `detail` |
| `property … read` / `write` | passende Felder und Methoden; eine neue Zugriffsmethode anlegen nur in den Fenstern von dpcc |
| `inherited` | die gleichnamige Methode mit den eigenen Argumenten als ein Text, etwa `DoIt(A, B)` (neu; vorher fehlte sie ganz), dahinter die übrigen Methoden der Vorfahren |
| `raise`, `on E:` | Exception-Klassen, bei `raise` mit Konstruktoraufruf; aus nicht eingebundenen Units mit „+ Unit“, wenn der Abschnitt schon eine `uses`-Klausel hat |
| `procedure` / `function` im Klassenrumpf (überschreiben) | nur in den Fenstern von dpcc (Rumpf im implementation-Teil) |
| leere Zeile einer Klasse mit Interface | nur in den Fenstern von dpcc (Deklaration und Rumpf) |
| erwarteter Methodenreferenztyp | passende Methoden; „Neue Methode …“ und das Gerüst einer anonymen Methode nur in den Fenstern von dpcc (Zusatzänderungen bzw. Platzhalter) |
| Postfix-Vorlagen | nur in den Fenstern von dpcc (ersetzen den Ausdruck vor dem Punkt) |
| `FieldByName('…')`, `FindField('…')`, `ParamByName('…')` | Feld- bzw. Parameternamen (neu) |
| `uses` hinter einem Namensraum (`uses System.`, `System.Sy`) | die Units mit diesem Anfang, jeweils nur mit dem Rest des Namens (`SysUtils`, `Generics.Collections`), weil die IDE nur das Wort am Cursor hinter dem Punkt ersetzt (neu; vorher der volle Name) |
| nach `<` eines generischen Typs | Typargumente wie in den Fenstern von dpcc |
| Namensposition einer Deklaration | Namensvorschläge (neu), mit dem Typ als `detail` |
| `///`-Block | „Parameter abgleichen“ nur in den Fenstern von dpcc (mehrere Änderungen) |
| Name in mehreren Units deklariert | die Variante, die der Compiler wählt; die übrigen (eingesetzt mit Unit, etwa `System.Classes.TList`) nur in den Fenstern von dpcc |

Nicht in der IDE nachgeprüft: ob ihr LSP-Client die Liste in einer Direktive und in einer Zeichenkette überhaupt
anfragt und ob er hinter `DoIt(A, B)` noch eigene Klammern setzt.

## Client-Profile

Der Server ordnet jeden Client bei `initialize` einem von drei Profilen zu, nach `clientInfo.name` (ohne Leerraum am
Rand, Groß- und Kleinschreibung egal). Was ein fremder Client nicht ausdrücklich meldet, gilt als nicht unterstützt.

| Profil | Client | Was er bekommt |
|---|---|---|
| RadStudio | `RAD Studio` | die Form von DelphiLSP (eingefroren, siehe oben), keine eigenen Benachrichtigungen; beim Zeitlimit `-32800`, bei geändertem Dokument `-32801` |
| DpccPlugin | `dpcc` (das Plugin) | alles wie bisher: Fortschritt (`window/workDoneProgress/create`, `$/progress`), `dpcc/noTarget`, `dpcc/ideMembersWanted`, `experimental.dpcc` in den Capabilities; beim Zeitlimit `-32800`, bei geändertem Dokument `-32801` |
| Generic | jeder andere (VS Code, Neovim, Helix …) | Standard-LSP nach den gemeldeten Fähigkeiten: `positionEncoding: "utf-16"` in den Capabilities (UTF-8 bietet dpcc nicht an); Fortschritt nur mit `window.workDoneProgress: true`, sonst steht er im Protokoll; beim Zeitlimit eine leere Antwort statt eines Fehlers (completion `{"isIncomplete": true, "items": []}`, `completionItem/resolve` der Eintrag unverändert, sonst `null`); `-32801` nur für Methoden aus `general.staleRequestSupport.retryOnContentModified`, sonst dieselbe leere Antwort; Warnungen und Fehler des Servers als `window/logMessage` (siehe [Andere Editoren](#meldungen-des-servers)) |

Die eigenen Meldungen schaltet ein fremder Client mit einem Opt-in in `initializationOptions` frei:

```json
"initializationOptions": { "dpccExtensions": true }
```

Dann bekommt auch ein Client des Profils Generic `dpcc/noTarget` (der Grund vor einer leeren Antwort auf `definition`
oder `declaration`), `dpcc/ideMembersWanted`, die Eigenmethoden unter `experimental.dpcc` und im Hover den Zusatz `dpcc`
(Art, Unit, Deklaration, Fundort mit Dateipfad). Ohne Opt-in enthält die Hover-Antwort nur `contents`. Nur der
Wahrheitswert `true` zählt. Das Profil steht im Protokoll (`Client-Profil: …`); dpcc schickt davon nichts an Dritte.

## Andere Editoren

Jeder Editor mit einem LSP-Client kann `dpcc.LspServer.exe` über stdio starten. Geprüft ist das mit VS Code 1.150
über die Erweiterung aus `Clients/vscode`. Andere Editoren (Neovim, Helix, Sublime Text …) sind nicht gemessen;
Vorlagen für acht Editoren stehen in [Andere Editoren einrichten](editors.md). Der Server läuft unter Windows.

dpcc ist eine Ergänzung für lizenzierte Delphi-Nutzer. Es ersetzt Delphi nicht: Compiler, RTL und VCL kommen aus der
eigenen, lizenzierten Delphi-Installation (Delphi 12 oder 13, auch Community Edition); dpcc liefert nichts davon mit.
dpcc ist kein Produkt von Embarcadero; Delphi und RAD Studio sind Marken von Embarcadero Technologies.

Die folgenden Abschnitte gelten nur für solche Editoren. Für das IDE-Plugin in Delphi 12 und 13 ändert sich nichts:
Dort kommen Projekt, Delphi-Version und Pfade aus der IDE (siehe [Projektdaten aus der IDE](#projektdaten-aus-der-ide)).

### Was der Client einstellt

| Angabe | Wert |
|---|---|
| Befehl | der volle Pfad zu `dpcc.LspServer.exe`. Pflichtparameter gibt es nicht; ein angehängtes `--stdio` übergeht der Server. |
| Parameter | empfohlen `--cache-root <Ordner>`, damit der Editor eine eigene [Ablage](#ablage) bekommt |
| Dateien | `.pas`, `.dpr`, `.dpk`, `.inc` |
| `clientInfo.name` | beliebig, nur nicht `RAD Studio` oder `dpcc` (siehe [Client-Profile](#client-profile)) |
| `initializationOptions` | nicht nötig; `{"dpccExtensions": true}` schaltet die eigenen Meldungen frei, `settings.dpcc` übergibt Einstellungen (siehe [Einstellungen des Editors](#einstellungen-des-editors)) |
| Positionen | UTF-16 |

Ein Projekt muss der Client nicht nennen: Der Server nimmt die `.dproj` im Arbeitsbereichsordner; hat dieser kein
Projekt oder meldet der Client keinen, die im Ordner der geöffneten Datei oder darüber (siehe
[Projektdatei finden](#projektdatei-finden)); ein Ordner ohne `.dproj` lässt
sich in `dpcc.json` beschreiben (siehe [Ordner ohne .dproj](#ordner-ohne-dproj)). Die Bibliothek (RTL, VCL,
FireDAC …) liest er aus der installierten Delphi-Version, die zur `.dproj` passt; siehe
[Delphi-Version und Installation](#delphi-version-und-installation) und
[Index und Cache](index-cache.md#was-im-index-steht). Er lädt sie nach dem Start im Hintergrund. Bis dahin sind
Antworten leer oder unvollständig, und die erste Liste kann im ersten Lauf über zehn Sekunden brauchen.

### Einstellungen des Editors

Ein fremder Client kann dem Server Einstellungen im Abschnitt `dpcc` schicken. Es gelten dieselben Schlüssel wie in
`%APPDATA%\dpcc\settings.json` (siehe [Index und Cache](index-cache.md#einstellungsdateien-des-servers)), dazu
`projectFile`, das nur von hier wirkt. Schlüssel aus `dpcc.json` wirken von hier nicht.

| Weg | Wann |
|---|---|
| `initializationOptions.settings.dpcc` in `initialize` | beim Start, vor dem ersten Laden der Projekte |
| `settings.dpcc` in `workspace/didChangeConfiguration` | wenn der Editor geänderte Einstellungen so schickt |
| Antwort auf `workspace/configuration` | nur wenn der Client `workspace.configuration` meldet: Der Server fragt selbst, je Arbeitsbereichsordner (`scopeUri`, Abschnitt `dpcc`) |

Der Server fragt nach `initialized`, nach jedem `workspace/didChangeConfiguration` (auch einem ohne Inhalt) und für
neue Ordner aus `workspace/didChangeWorkspaceFolders`. Meldet der Client außerdem
`workspace.didChangeConfiguration.dynamicRegistration`, meldet der Server diese Benachrichtigung einmal per
`client/registerCapability` an (Abschnitt `dpcc`); so erfährt er von Änderungen, ohne dass der Editor dafür eigens
eingerichtet sein muss.

Der Server wartet nie auf die Antwort: Die Ordner laden sofort mit dem, was schon da ist, und die Antwort gilt, sobald
sie eintrifft. Ändert sie nichts, lädt nichts neu. `null` und leere Objekte in der Antwort zählen als nicht gesetzt.
Bei einer Fehlerantwort, bei `null` statt der Liste oder bei falscher Anzahl der Einträge bleibt es bei den übrigen
Ebenen; das Protokoll nennt es in einer Info-Zeile.

Rangfolge je Arbeitsbereichsordner, die spätere gewinnt:

1. `settings.json`
2. `initializationOptions` bzw. der Inhalt von `workspace/didChangeConfiguration` (gilt für alle Ordner)
3. die Antwort auf `workspace/configuration` für den Ordner (bei geschachtelten Ordnern für den innersten), sonst die
   Antwort ohne `scopeUri` (wenn der Editor keinen Ordner meldet)

`dpcc.json` steht neben diesen Ebenen: Ihre Schlüssel gibt es dort nicht. Holt der Server die Einstellungen selbst,
löscht ein `workspace/didChangeConfiguration` ohne Inhalt die Werte aus `initializationOptions` nicht. Damit schon die
erste Ladung stimmt, etwa `projectFile` bei mehreren `.dproj`, schickt ein Client die Werte am besten auch in
`initializationOptions.settings.dpcc`; sonst lädt der Server zuerst die erste `.dproj` und wechselt, sobald die
Antwort eintrifft:

```json
"initializationOptions": {
  "settings": {
    "dpcc": { "projectFile": "Source\\Kunden.dproj", "delphiVersion": "13" }
  }
}
```

Das Plugin und RAD Studio fragt der Server nie.

### Projektdatei finden

Für jeden Arbeitsbereichsordner sucht der Server die Projektdatei in dieser Reihenfolge; die erste Stufe, die eine
Datei liefert, gilt:

| Stufe | Quelle | Einzelheiten |
|---|---|---|
| 1 | `projectFile` aus den [Einstellungen des Editors](#einstellungen-des-editors) | relativ zum Arbeitsbereichsordner oder absolut; nur eine `.dproj`, keine `.groupproj`. Fehlt die Datei oder ist sie keine `.dproj`, steht eine Warnung im Protokoll („projectFile nicht gefunden: …“ bzw. „projectFile ist keine .dproj und wird übergangen: …“), und die Suche geht weiter. In `settings.json` und `dpcc.json` wirkt `projectFile` nicht. |
| 2 | `project` aus `dpcc.json` | relativ zum Arbeitsbereichsordner. Fehlt die Datei, warnt das Protokoll („Projektdatei nicht gefunden: …“); die Suche endet dann ohne `.dproj`. |
| 3 | die einzige `.dproj` im Ordner | Unterordner zählen nicht. |
| 4 | bei mehreren `.dproj` die gemerkte Wahl, sonst die erste nach dem Alphabet | mit Rückfrage oder Warnung, siehe unten |
| 5 | keine `.dproj` | Gibt es eine [Projektbeschreibung in `dpcc.json`](#ordner-ohne-dproj), gilt sie; sonst hat der Ordner kein Projekt. |

Hat ein gemeldeter Arbeitsbereichsordner nach diesen Stufen kein Projekt und nennen weder `projectFile` noch
`project` eine Datei, bekommt eine geöffnete Datei darin ihr Projekt wie bei einem Client ohne Arbeitsbereich: den
nächsten Ordner mit einer `.dproj` oder `.groupproj`, vom Ordner der Datei an aufwärts, ohne Grenze. Er kann unter
dem gemeldeten Ordner liegen (der Client meldet die Wurzel des Repositorys, etwa Helix oder VS Code, und das Projekt
liegt in einem Unterordner) oder darüber (der Client meldet den Ordner der Datei, etwa NppLspClient ohne „Folder as
Workspace“). Für diesen abgeleiteten Ordner gelten dieselben Stufen, bei mehreren `.dproj` also die Rückfrage oder
die Warnung; zwei Projekte in zwei Unterordnern bekommen je ihre Dateien. Das Protokoll nennt den Weg
(„Arbeitsbereichsordner … ohne Projekt; Ordner mit Projekt aus der geöffneten Datei abgeleitet: …“). Findet sich
kein solcher Ordner, bleibt die Datei beim gemeldeten Ordner ohne Projekt. Ist die letzte geöffnete Datei eines
abgeleiteten Ordners geschlossen, entfällt er; bekommt der gemeldete Ordner später doch ein Projekt (etwa über
`projectFile`), entfällt er beim nächsten Öffnen oder Schließen einer Datei. Eine Datei außerhalb aller gemeldeten
Ordner bekommt ihr Projekt ebenso. Ein gemeldeter Ordner mit Projekt behält dagegen alle Dateien unter sich, auch
wenn näher an der Datei eine andere `.dproj` liegt. Für das Plugin und RAD Studio ändert sich nichts.

Bei mehreren `.dproj` lädt der Server sofort die erste nach dem Alphabet und wartet nicht auf den Benutzer. Meldet der
Client `window.showMessage` in seinen Capabilities, fragt der Server einmal je Ordner und Sitzung per
`window/showMessageRequest`, mit einer Antwort je `.dproj`:

> dpcc: Im Ordner … liegen 3 Projektdateien, geladen ist A.dproj. Welches Projekt soll dpcc für diesen Ordner
> verwenden? Die Wahl wird gemerkt; fest einstellen lässt sie sich mit "projectFile".

Holt der Server die Einstellungen per `workspace/configuration`, warten Rückfrage und Warnung auf die erste Antwort
für den Ordner. Nennt sie `projectFile`, entfallen beide. Bleibt die Antwort aus, kommen sie, sobald nach zehn
Sekunden eine Datei geöffnet oder geändert wird.

Wählt der Benutzer eine andere Datei, lädt der Ordner neu. Legt inzwischen `projectFile` oder `project` das Projekt
fest, wird die Wahl nur gemerkt, und es bleibt bei dieser Datei. Die Wahl steht in `projektauswahl.json` in der
[Ablage](#ablage) und gilt auch nach einem Neustart; solange die Datei noch da ist, fragt der Server nicht wieder.
Ohne `window.showMessage` fragt er nicht, sondern schreibt eine Warnung ins Protokoll, die als `window/logMessage` auch
beim Client ankommt: „3 Projektdateien in …; gewählt A.dproj (die erste nach dem Alphabet). Eine andere wählt
"projectFile" in den Einstellungen des Editors oder "project" in dpcc.json“.

### Ordner ohne .dproj

Hat ein Arbeitsbereichsordner keine gültige `.dproj` (keine gefunden oder nicht lesbar), kann `dpcc.json` das Projekt
beschreiben:

| Schlüssel | Inhalt | Fehlt er |
|---|---|---|
| `searchPaths` | Liste von Ordnern mit Units des Projekts | nur der Ordner selbst |
| `defines` | Liste bedingter Symbole, wie sie sonst in den Projektoptionen stehen | keine |
| `namespaces` | Liste der Namespaces, mit denen Unit-Namen ohne Präfix aufgelöst werden | die Vorgaben einer neuen VCL-Anwendung: `Winapi`, `System.Win`, `Data.Win`, `System`, `Xml`, `Data`, `Vcl`, `Vcl.Imaging`, `Vcl.Shell` |
| `libraryPaths` | Liste zusätzlicher Bibliothekspfade, hinter denen der Installation | nur die der Installation |
| `platform` | Plattform | `Win32` |
| `config` | Konfiguration | `Debug` |
| `minDelphiVersion` | gewünschte Delphi-Version (siehe [Delphi-Version und Installation](#delphi-version-und-installation)) | die neueste Installation |

Die Beschreibung gilt, sobald einer der Schlüssel `searchPaths`, `defines`, `namespaces` oder `libraryPaths` dasteht,
auch als leere Liste (`"defines": []`). Der Ordner selbst ist immer der erste Suchpfad.

Pfade gelten relativ zum Ordner, in dem die `dpcc.json` liegt. Absolute Pfade gehören nicht in `dpcc.json`, denn die
Datei gilt für alle im Team: Der Server lässt sie mit einer Warnung weg. Erlaubt sind `$(BDS)` (Ordner der gewählten
Installation), `$(Platform)`, `$(Config)` und Umgebungsvariablen als `%NAME%`. Bleibt ein Verweis offen, etwa `$(BDS)`
ohne Installation, übergeht der Server den Pfad mit einer Warnung; ein fehlender Ordner steht ebenfalls als Warnung im
Protokoll.

```json
{
  "searchPaths": ["Source", "Source\\Common", "..\\Shared"],
  "defines": ["USE_LOGGING"],
  "namespaces": ["System", "Vcl", "Winapi", "Data"],
  "libraryPaths": ["ThirdParty\\$(Platform)"],
  "platform": "Win64",
  "config": "Release",
  "minDelphiVersion": "12"
}
```

Grenzen:

- Die Beschreibung gilt nur für fremde Editoren. Das Plugin und RAD Studio übergehen sie (eine Info-Zeile im
  Protokoll sagt es); dort kommen die Projektdaten aus der IDE.
- Mit gültiger `.dproj` wirkt sie nicht; das Protokoll nennt die `.dproj`, die gilt.
- Nicht zu verwechseln mit `index.searchPaths` und `index.libraryPaths` in `settings.json`: Diese älteren Schlüssel
  wirken nicht mehr.

### Delphi-Version und Installation

Die Bibliothek (RTL, VCL …) kommt aus einer installierten Delphi-Version. Der Server wählt:

| Lage | Gewählte Installation |
|---|---|
| mit `.dproj` | `delphiVersion`, wenn sie installiert ist; sonst die zur `ProjectVersion` der `.dproj` passende, sonst die nächsthöhere, sonst die neueste |
| ohne `.dproj`, mit [Projektbeschreibung](#ordner-ohne-dproj) | `delphiVersion`, wenn sie installiert ist; sonst die erste ab `minDelphiVersion` aus `dpcc.json`, sonst die neueste |

`delphiVersion` steht in `settings.json` oder in den [Einstellungen des Editors](#einstellungen-des-editors); der
Editor gewinnt. In `dpcc.json` wirkt der Schlüssel nicht. Werte: `"13"` oder `"37.0"` für Delphi 13, `"12"` oder
`"23.0"` für Delphi 12, ebenso für ältere Versionen. Ist die eingestellte Version nicht installiert, warnt das
Protokoll („delphiVersion … ist nicht installiert; automatisch gewählt: …“), und die Wahl läuft wie ohne Einstellung.
Die Versionen vergleicht der Server nach ihrer Nummer.

Keine Installation gefunden: Findet der Server keine Delphi-Installation, fehlen RTL und VCL; vervollständigt wird nur,
was im Projekt steht. Die Version bestimmt dann nur `CompilerVersion` und die Symbole `VERxxx` für `{$IF}` und
`{$IFDEF}` (`delphiVersion`, sonst die zum Projekt passende, sonst die neueste bekannte). Abhilfe schafft die
Einstellung `rtlSourcePath`:

- Sie nennt den Ordner `source` der eigenen, lizenzierten Delphi-Installation, wenn der Server sie nicht von selbst
  findet (etwa auf einem anderen Laufwerk oder einer Netzfreigabe). Er gilt samt Unterordnern (höchstens 4000) als
  Bibliothek. dpcc liefert keine Quellen von Embarcadero mit; sie dürfen nach der Lizenz von Embarcadero nicht an Dritte
  weitergegeben werden.
- Der Pfad ist absolut; Umgebungsvariablen als `%NAME%` sind erlaubt. Fehlt der Ordner, warnt das Protokoll.
- Sie steht in `settings.json` oder in den Einstellungen des Editors (der Editor gewinnt), nicht in `dpcc.json`.
- Sie gilt nur, wenn keine Installation gefunden wird; sonst bleibt sie unbenutzt (Info-Zeile im Protokoll).

```json
{ "rtlSourcePath": "E:\\Embarcadero\\Studio\\37.0\\source" }
```

Ohne Installation und ohne brauchbares `rtlSourcePath` schickt der Server einem fremden Editor genau einmal je
Sitzung eine Warnung per `window/showMessage`, auch bei mehreren Ordnern:

> dpcc: keine Delphi-Installation gefunden. Ohne sie fehlen RTL und VCL (etwa TStringList), vervollständigt wird nur,
> was im Projekt steht; die Einstellung "rtlSourcePath" mit dem Ordner source der eigenen Delphi-Installation ergänzt
> sie.

Das Plugin und RAD Studio bekommen diese Meldung nie.

### Was ein fremder Client bekommt

Der Server richtet sich nach den Fähigkeiten, die der Client in `initialize` meldet. Die Pfade der Tabelle stehen
unter `capabilities`.

| Der Client meldet | Der Server schickt |
|---|---|
| `textDocument.documentSymbol.hierarchicalDocumentSymbolSupport` | die Gliederung als Baum (`DocumentSymbol[]`), sonst flach als `SymbolInformation[]` mit `containerName`. Der Name steht ohne Signatur und Typ; die stehen in `detail`. |
| `textDocument.signatureHelp.signatureInformation.parameterInformation.labelOffsetSupport` | die Parameter als Bereich im Label der Signatur, sonst als Text |
| `markdown` in `textDocument.signatureHelp.signatureInformation.documentationFormat` | die Doku der Parameterhilfe als Markdown, sonst als Klartext |
| `textDocument.completion.completionItem.labelDetailsSupport` | `labelDetails`: `(…)` hinter Routinen mit Parametern, rechts der Typ oder `+ Unit` bei Einträgen, die ihre Unit in die uses-Klausel eintragen |
| `textDocument.completion.completionItem.insertReplaceSupport` | ein `InsertReplaceEdit`, wenn der Textbereich eines Eintrags am Cursor mitten in einem Wort endet: `insert` bis zum Cursor, `replace` bis zum Wortende |
| `textDocument.completion.completionItemKind.valueSet` | nur die Arten daraus. Ohne `valueSet` nur die Arten 1 bis 18; dann wird ein Enum-Wert `Enum`, eine Konstante `Value`, ein Record `Class`, ein Ereignis `Property`, ein Operator `Function`. |
| `textDocument.completion.completionItem.tagSupport` | `tags` (`1` für veraltete Einträge), sonst keine; mit `deprecatedSupport` dann `deprecated: true` |
| `markdown` in `textDocument.hover.contentFormat` | den Hover als Markdown, sonst als Klartext (`MarkupContent` mit `kind` `plaintext`) |
| `textDocument.documentSymbol.symbolKind.valueSet` | nur die Arten daraus. Ohne `valueSet` nur die Arten 1 bis 18; dann wird ein Record `Class`, ein Operator `Function`. |
| `textDocument.completion.completionItem.snippetSupport` | Einträge mit Platzhaltern als Snippet (`insertTextFormat` 2), etwa Postfix-Vorlagen. `$`, `}` und `\` aus dem Quelltext sind darin maskiert. |
| `window.workDoneProgress` | den Fortschritt des Index (`$/progress`) |
| `window.showMessage` | bei mehreren `.dproj` eine Rückfrage per `window/showMessageRequest`, sonst eine Warnung im Protokoll (siehe [Projektdatei finden](#projektdatei-finden)) |
| `workspace.configuration` | Der Server holt die Einstellungen selbst per `workspace/configuration` (siehe [Einstellungen des Editors](#einstellungen-des-editors)). |
| `workspace.didChangeConfiguration.dynamicRegistration` | zusammen mit `workspace.configuration`: Der Server meldet `workspace/didChangeConfiguration` für den Abschnitt `dpcc` beim Client an. |

Für jeden fremden Client gilt:

- Die Liste öffnet sich nach `.`, `$`, `%`, `<`, `"` und `'`. Nach einem öffnenden Hochkomma kommen die Vorschläge für
  die Zeichenkette, etwa die Feldnamen in `FieldByName('`. Hinter einem schließenden Hochkomma ist die Antwort leer.
- Die Parameterhilfe öffnet sich nach `(` und `,`.
- Eine Liste hat höchstens 1000 Einträge. Gibt es mehr, steht `isIncomplete: true` in der Antwort, und der Client
  fragt beim Weitertippen neu. VS Code tut das von selbst.
- Sprungziele in einem geöffneten Dokument tragen die URI in der Schreibweise, in der der Client es geöffnet hat.
- `filterText` folgt dem getippten Wort: Ein Eintrag, der das Getippte nur enthält, bekommt das Getippte in der
  getippten Schreibweise plus den Rest seines Namens dahinter. Bei `Lower` heißt er für `AnsiLowerCaseFileName`
  `LowerCaseFileName`. Endet der Name mit dem Getippten, folgt der Name selbst (`Lower bsrLower`): Als voller
  Treffer gilt nur ein Name, der genau so heißt. Ein Name, der nur in der Groß- und Kleinschreibung anders beginnt,
  bekommt die getippte Schreibweise. So bewertet der Editor alle Einträge gleich, und die Reihenfolge des Servers (`sortText`) gilt.

### Meldungen des Servers

Warnungen und Fehler stehen im Protokoll der EXE (siehe [Ablage](#ablage)). Einem fremden Client schickt der Server
sie ab `initialize` zusätzlich als `window/logMessage` (`type` 2 für Warnungen, 1 für Fehler). Die Texte sind
deutsch. Mit `--log-level error` kommen nur Fehler; `--no-log` schaltet allein die Datei ab. Das Plugin und RAD Studio
bekommen diese Benachrichtigung nicht.

Zwei Meldungen gehen eigens an den Benutzer: die Rückfrage bei mehreren `.dproj` (`window/showMessageRequest`, siehe
[Projektdatei finden](#projektdatei-finden)) und einmal je Sitzung die Warnung ohne Delphi-Installation
(`window/showMessage`, siehe [Delphi-Version und Installation](#delphi-version-und-installation)). Ihre Texte
folgen `language` aus den Einstellungen, sonst der Sprache des Editors (`locale` in `initialize`), sonst Englisch.

### VS Code

Im Ordner `Clients/vscode` liegt eine Erweiterung, die den Server startet und an `.pas`, `.dpr`, `.dpk` und `.inc`
bindet. Sie ist eine frühe Fassung zum Testen: ohne eigene Syntaxfärbung und nicht im Marketplace. `npm run package`
baut dort zwei Pakete nach `installer\Output`: `dpcc.VSCode-<Version>-win32-x64.vsix` mit dem 64-Bit-Server und
`dpcc.VSCode-<Version>.vsix` ohne Server, bei dem der Pfad in `dpcc.server.path` einzutragen ist. Installiert wird
ein Paket mit „Erweiterungen: Aus VSIX installieren…“.

| Einstellung | Bedeutung |
|---|---|
| `dpcc.server.path` | voller Pfad zu `dpcc.LspServer.exe`; leer: `server\dpcc.LspServer.exe` im Ordner der Erweiterung |
| `dpcc.trace.server` | `messages` oder `verbose`: Umfang der Protokollspur. Sie erscheint im Ausgabekanal „dpcc“, sobald dessen Protokollstufe auf Trace steht. |
| `dpcc.projectFile` | Projektdatei für den Ordner, relativ zu ihm oder absolut (siehe [Projektdatei finden](#projektdatei-finden)); ohne Vorgabe |
| `dpcc.delphiVersion` | Delphi-Version, etwa `13` (siehe [Delphi-Version und Installation](#delphi-version-und-installation)); ohne Vorgabe |
| `dpcc.rtlSourcePath` | Ordner `source` der eigenen Delphi-Installation, für den Fall, dass sie nicht gefunden wird; ohne Vorgabe |

Die drei letzten holt der Server je Ordner per `workspace/configuration` (siehe
[Einstellungen des Editors](#einstellungen-des-editors)).

Der Befehl „dpcc: Projekt wählen“ listet die `.dproj` der Arbeitsbereichsordner auf, auch die in Unterordnern, und
trägt die gewählte in `dpcc.projectFile` ihres Ordners ein (`.vscode/settings.json`). Der Server lädt das Projekt
danach ohne Neustart. Der Eintrag „Den Server wählen lassen“ entfernt die Einstellung wieder.

Der Befehl „dpcc: Sprachserver neu starten“ startet den Server neu. Seine Ablage legt die Erweiterung in ihrem
eigenen Speicherordner an, getrennt von der des Plugins. Warnungen und Fehler des Servers schreibt VS Code in den
Ausgabekanal „dpcc“. Bauen und Ausprobieren beschreibt `Clients/vscode/README.md`.

Endet der Server, ohne dass er gestoppt wurde, startet die Erweiterung ihn neu und meldet das. Nach dem fünften
Ende innerhalb von drei Minuten bleibt er aus; die Meldung bietet dann „Sprachserver neu starten“ an. Jede dieser
Meldungen hat den Knopf „Protokoll öffnen“, der das Protokoll des beendeten Servers öffnet. Der Server schreibt es
unter dem Speicherordner der Erweiterung nach `cache\Logs\LspServer\lsp-<Datum>-<Prozessnummer>.log`. Der
Ausgabekanal „dpcc“ nennt die Datei nach jedem Start, und der Befehl „dpcc: Protokoll des Sprachservers öffnen“
öffnet das Protokoll des Servers dieses Fensters.

Ist neben dpcc die Erweiterung DelphiLSP (`EmbarcaderoTechnologies.delphilsp`) oder OmniPascal (`Wosi.omnipascal`)
eingeschaltet, antworten zwei Sprachserver, und Vorschläge, Hover und Sprungziele können doppelt erscheinen. Die
Erweiterung zeigt dann je Fenster einmal eine Meldung und schreibt eine Zeile in den Ausgabekanal „dpcc“. Sie
schaltet nichts ab: Eine der beiden in der Ansicht „Erweiterungen“ ausschalten, zum Beispiel nur für den
Arbeitsbereich. „Erweiterung anzeigen“ in der Meldung öffnet diese Ansicht mit der anderen Erweiterung, „Nicht mehr
anzeigen“ beendet die Meldung für diese Erweiterung; die Zeile im Ausgabekanal bleibt.

### Noch offen

- Die Vorlagen in [Andere Editoren einrichten](editors.md) sind in keinem dieser Editoren ausprobiert.
- Die Suche nach der Projektdatei, die Rückfrage bei mehreren `.dproj`, die Projektbeschreibung in `dpcc.json`,
  `rtlSourcePath` und die Meldung ohne Installation sind bisher nur mit automatischen Tests geprüft, die den Server
  über Datenströme ansprechen, nicht in einem echten Editor. Das Holen der Einstellungen per
  `workspace/configuration` und `projectFile` bei zwei `.dproj` sind zusätzlich in VS Code ausprobiert, ebenso der
  Wechsel des Projekts im laufenden Fenster über den Befehl „dpcc: Projekt wählen“.
- Nicht geprüft: Rückfrage und Warnung für Ordner, die erst später per `workspace/didChangeWorkspaceFolders`
  hinzukommen; geschachtelte Arbeitsbereichsordner nur in Einheitentests.
- Die Meldung zu einer zweiten Delphi-Erweiterung ist mit einem leeren Stellvertreter geprüft, der nur die Kennung
  von OmniPascal trägt, nicht mit den echten Erweiterungen DelphiLSP und OmniPascal.
- Die beiden Pakete sind in einer Testkopie von VS Code installiert und ausprobiert, nicht in einem VS Code mit
  Benutzerprofil und nicht auf einem zweiten Rechner. Der Neustart ist mit einem von außen beendeten Server geprüft,
  nicht mit einem Absturz des Servers selbst.

## Siehe auch

- [Einstellungen › Betriebsart](settings.md#betriebsart)
- [Architektur](architecture.md): Server, Index und Ablauf einer Anfrage
- [Index und Cache](index-cache.md)
