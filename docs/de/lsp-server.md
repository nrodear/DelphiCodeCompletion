Deutsch | [English](../en/lsp-server.md) | [Français](../fr/lsp-server.md)

# LSP-Server (dpcc.LspServer.exe)

[Übersicht](index.md) › LSP-Server

`dpcc.LspServer.exe` ist dpcc als eigenständiger Language Server. Er spricht das Language Server Protocol über
stdin/stdout. Drinnen arbeitet derselbe Server wie im Plugin (Index, Vervollständigung, Hover, Parameterhilfe,
Sprungziele); dazu kommt die Strukturansicht (`textDocument/documentSymbol`).

Es gibt zwei Wege, ihn zu benutzen:

- **In der Delphi-IDE:** In der [Betriebsart Server](#betriebsart-server) startet das Plugin die EXE selbst als
  eigenen Prozess und zeigt Liste, Tooltip und Parameter-Hint von dpcc wie in der Betriebsart Plugin.
- **In anderen Editoren:** als LSP-Server über stdio (siehe [Aufruf](#aufruf) und [Clients](#clients)).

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
Datei oder darüber.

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
| Generic | jeder andere (VS Code, Neovim, Helix …) | Standard-LSP nach den gemeldeten Fähigkeiten: `positionEncoding: "utf-16"` in den Capabilities (UTF-8 bietet dpcc nicht an); Fortschritt nur mit `window.workDoneProgress: true`, sonst steht er im Protokoll; beim Zeitlimit eine leere Antwort statt eines Fehlers (completion `{"isIncomplete": true, "items": []}`, `completionItem/resolve` der Eintrag unverändert, sonst `null`); `-32801` nur für Methoden aus `general.staleRequestSupport.retryOnContentModified`, sonst dieselbe leere Antwort |

Die eigenen Meldungen schaltet ein fremder Client mit einem Opt-in in `initializationOptions` frei:

```json
"initializationOptions": { "dpccExtensions": true }
```

Dann bekommt auch ein Client des Profils Generic `dpcc/noTarget` (der Grund vor einer leeren Antwort auf `definition`
oder `declaration`), `dpcc/ideMembersWanted` und die Eigenmethoden unter `experimental.dpcc`. Nur der Wahrheitswert
`true` zählt. Das Profil steht im Protokoll (`Client-Profil: …`); dpcc schickt davon nichts an Dritte.

## Siehe auch

- [Einstellungen › Betriebsart](settings.md#betriebsart)
- [Architektur](architecture.md): Server, Index und Ablauf einer Anfrage
- [Index und Cache](index-cache.md)
