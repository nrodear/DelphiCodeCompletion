Deutsch | [English](../en/troubleshooting.md) | [Français](../fr/troubleshooting.md)

# Fehlersuche

[Übersicht](index.md) › Fehlersuche

## Das Plugin lädt nicht

Typisch: Die IDE meldet beim Start oder beim Installieren, dass ein Package nicht geladen werden kann.

Ursache ist fast immer der PATH. `dpcc.Plugin370.bpl` braucht sieben weitere BPLs, und Windows sucht sie nur über
den PATH.

1. Die IDE schließen.
2. `powershell -NoProfile -File Tools\IdePath.ps1` aufrufen und die Ausgabe lesen. Die letzte Zeile ist das
   Ergebnis. „…“ steht für den BPL-Ordner, 37.0 ist die BDS-Version von Delphi 13 (Parameter `-BdsVersion`; für
   Delphi 12 `-BdsVersion 23.0`, dann nennt die Meldung die Gruppe dpcc_d12 und den Ordner `Output\Win32\D12\…`):
   - „FEHLT: BPL-Ordner oder BPLs fehlen (…) - erst die Gruppe dpcc_d13 bauen.“ (Exit-Code 2): Die Gruppe ist
     nicht vollständig gebaut. Welche BPL fehlt, zeigt die Liste darüber mit „[fehlt]“. Alle Projekte bauen.
   - „FEHLT: … steht nicht in der PATH-Ueberschreibung der IDE 37.0. Abhilfe: -Action Add“ (Exit-Code 1):
     `-Action Add` aufrufen.
   - „OK: … steht in der PATH-Ueberschreibung der IDE 37.0, alle BPLs vorhanden.“ (Exit-Code 0): PATH und BPLs
     sind in Ordnung.
   - Steht darüber „Hinweis  : n Delphi-Instanz(en) laufen - Aenderungen wirken erst nach einem Neustart.“, läuft
     noch eine IDE. Sie schließen.
3. Die IDE neu starten.

Weitere Ursachen:

- Der PATH steht im PATH von Windows statt in der PATH-Überschreibung der IDE. Siehe
  [Installation](installation.md#path-der-ide-setzen).
- Eine BPL ist älter als die anderen, etwa nach einem abgebrochenen Build. `Tools\IdePath.ps1` zeigt das Datum jeder
  BPL. Die ganze Gruppe neu bauen.
- Gebaut wurde nicht Win32. Die IDE lädt nur Win32-Packages.

## Ist dpcc geladen?

- Startbildschirm und Info-Dialog nennen „dpcc 0.1.0“.
- **Tools › Optionen › Drittanbieter** zeigt den Knoten **dpcc**.
- Im Protokoll steht „dpcc angemeldet (Code Completion)“.

## Strg+Leertaste zeigt die Liste der IDE statt der von dpcc

dpcc gibt die Taste an die IDE weiter, wenn es die Datei nicht bedient:

| Ursache | Abhilfe |
|---|---|
| Die Datei endet nicht auf `.pas`, `.dpr`, `.dpk` oder `.inc`. | Erwartet. |
| Die Betriebsart ist Aus oder Server. | Erwartet: In der Betriebsart Server zeigt die IDE ihre eigene Liste mit Antworten von `dpcc.LspServer.exe`. Für die Liste von dpcc unter **Tools › Optionen › Drittanbieter › dpcc** die Betriebsart „Plugin“ wählen (in Delphi 13 mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist, sonst nach dem Neustart von Delphi, siehe [Einstellungen](settings.md#beide-stellen-im-optionsdialog); in Delphi 12 nach dem Neustart von Delphi 12, siehe [Einstellungen](settings.md#umschalten)). |
| Die Sicherung hat die Vervollständigung abgeschaltet. | Das Meldungsfenster nennt das (siehe unten). Die IDE neu starten. |
| Die Liste von dpcc blieb leer, und Strg+Leertaste kam ein zweites Mal an derselben Stelle. | Erwartet, siehe [Bedienung](usage.md#liste-der-ide-wenn-dpcc-nichts-findet). Nach einer Eingabe oder an einer anderen Stelle fragt Strg+Leertaste wieder dpcc. |

## Nach dem Punkt öffnet keine Liste

Meist steht in den Code-Insight-Optionen der IDE „Programmierhilfe“ aus (Registry-Wert `Auto Code Completions` =
`False`). Dann öffnet nach „.“ weder die Liste der IDE noch die von dpcc. Zweiter möglicher Grund: „Automatisch
aufrufen“ steht aus (`Auto Invoke` = `False`); dann ruft die IDE die Vervollständigung nach „.“ nicht von selbst auf.

- Betriebsart Plugin in Delphi 13: dpcc stellt beide Werte beim Start von Delphi selbst auf `True`; wirkt nach dem
  nächsten Start.
- Betriebsart Plugin in Delphi 12: Die Liste nach „.“ öffnet dpcc selbst. Sie hängt nur an „Nach dem Punkt
  automatisch öffnen“ auf der Seite dpcc und kommt nur im Code (nicht in Kommentar oder Zeichenkette, nicht hinter
  einer Zahl, nicht bei „..“). `Auto Invoke` steht dort absichtlich auf `False`, damit DelphiLSP nicht zusätzlich
  seine Liste öffnet; `Auto Code Completions` fasst dpcc nicht an. Der eigene Auslöser greift nicht, solange die Liste
  der IDE offen ist.
- Betriebsart Server: dpcc stellt beide Werte (dazu `Auto Code Parameters` und `Declaration Information`) selbst auf
  `True`, mit OK und beim Start von Delphi; wirkt nach dem nächsten Start. In den Code-Insight-Optionen der IDE ist
  nichts zu tun. Siehe [Einstellungen](settings.md#optionen-in-der-betriebsart-server).
- Betriebsart Aus (DelphiLSP gewählt): dpcc meldet die Abweichung nur, im Protokoll („IDE-Einstellungen: 1 Abweichung:
  Auto Code Completions“) und auf der Seite dpcc im Abschnitt **IDE**. In den Code-Insight-Optionen der IDE
  „Programmierhilfe“ und „Automatisch aufrufen“ einschalten.

Orte und Soll-Werte für Delphi 12 und 13: [Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).

## Die Liste nach „.“ sieht anders aus als die mit Strg+Leertaste

Erwartet, solange ein Wechsel auf die Betriebsart Plugin auf den Neustart von Delphi wartet (in Delphi 13 wenn das
Feld „Code Insight-Manager“ der IDE im selben Dialog nicht mitging): Die Liste, die nach „.“ von selbst aufgeht,
kommt noch vom bisherigen Anbieter (DelphiLSP). Nach dem Neustart ist dpcc der Anbieter. Ging das Feld in Delphi 13
mit, ist dpcc mit OK sofort der Anbieter. Siehe [Bedienung](usage.md#zusammenspiel-mit-delphilsp).

In Delphi 12 bleibt DelphiLSP der Anbieter. Ein Wechsel auf Plugin gilt dort erst nach dem Neustart von Delphi 12;
bis dahin kommt die Liste nach „.“ aus der Betriebsart vom Start. Nur wenn Delphi 12 schon in der Betriebsart Plugin
startet und dpcc `Auto Invoke` = `False` dabei erst schreiben musste (erster Start ohne `dpcc.LspServer.exe`,
Altbestand), öffnet DelphiLSP bis zum nächsten Neustart daneben noch seine eigene Liste, weil die IDE den Wert erst
beim Start liest. Ist die Liste der IDE schon offen, öffnet dpcc keine zweite.

## Server gewählt, aber es startet das originale DelphiLSP

In `dpcc.log` steht dann „LSP-Umleitung: #n Start von DelphiLSP nicht umgeleitet (<Grund>)“ oder gar keine Zeile
„LSP-Umleitung: #n …“. Die Zeilen sind unter [LSP-Server](lsp-server.md#protokoll) beschrieben.

| Ursache | Abhilfe |
|---|---|
| Die EXE fehlt („dpcc.LspServer.exe nicht gefunden“ bzw. „… fehlt: <Pfad>“) oder ließ sich nicht starten („Start von dpcc.LspServer.exe fehlgeschlagen (Fehler n), Originalaufruf“). | Die EXE an einen der [Orte](lsp-server.md#wo-dpcc-die-exe-sucht) legen, etwa mit der Setup-Komponente „LSP-Server“ oder aus dem ZIP. Die Zeile „Hook beim Anmelden …; EXE: …“ nennt den Ort, den dpcc gefunden hat. |
| Server ist für die andere Delphi-Version gewählt („Betriebsart Aus“ bzw. „Betriebsart Plugin“). | Die Betriebsart gilt je Version (`OperatingMode 23.0` bzw. `OperatingMode 37.0`). In der IDE, die umleiten soll, „Server“ wählen. |
| Der Code-Insight-Anbieter der IDE ist nicht DelphiLSP. Dann startet die IDE gar kein `DelphiLSP.exe`, und es steht keine Zeile „#n …“ im Protokoll. | „Server“ mit OK stellt den Anbieter auf DelphiLSP: in Delphi 13 sofort, wenn das Feld „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist (ein schon laufendes originales DelphiLSP bleibt dann bis zum nächsten Öffnen einer Projektgruppe), sonst (und in Delphi 12 immer) nach dem Neustart von Delphi. War beim Start ein anderer Anbieter gewählt, ist Server zu Aus geworden (Hinweis im Meldungsfenster). |
| Delphi 13: Die Projektgruppe war beim Wechsel schon offen. Die IDE startet ihren Server, wenn die erste Unit einer Gruppe angezeigt wird, und behält ihn, bis die Gruppe geschlossen wird. | Die Projektgruppe schließen und wieder öffnen. |
| Delphi 12: Server wurde erst in dieser Sitzung gewählt. Ein Wechsel der Betriebsart gilt dort erst nach dem Neustart; bis dahin entscheidet die Umleitung nach der Betriebsart vom Start („Betriebsart Aus“ bzw. „Betriebsart Plugin“). Der Reiter **dpcc** sagt es („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Aus.“). | Delphi 12 neu starten. |
| Ein originales DelphiLSP lief schon, als in Delphi 13 mit OK sofort auf Server gewechselt wurde (etwa nach einem Wechsel auf Plugin oder Aus in derselben Sitzung). Der Hinweis im Reiter **dpcc** sagt es („… ein schon laufendes DelphiLSP bleibt bis dahin.“). | Die Projektgruppe schließen und wieder öffnen. |
| Kein Hook („CreateProcessW nicht gefunden, kein Hook“ oder „Einbau fehlgeschlagen: …“). | Das Protokoll mit der Zeile schicken. Ohne Hook startet immer das Original. |
| Die 64-Bit-IDE von Delphi 13 läuft. | Nicht unterstützt; das Plugin lädt dort nicht. Die 32-Bit-IDE verwenden. |

## Plugin gewählt, aber der eingebaute Server startet nicht

Zuerst den Satz im Reiter **dpcc** des Meldungsfensters lesen (derselbe steht auf der Seite dpcc unter der
Betriebsart): Er sagt, was gewählt ist, wer gerade antwortet und ab wann die Wahl gilt.

- „Plugin gewählt; es antwortet noch …, der eingebaute Sprachserver von dpcc startet, sobald eine Quelltextdatei im
  Editor angezeigt wird.“: Der eingebaute Server ist noch nicht angefordert. Er startet von selbst, sobald der Editor
  eine Quelltextdatei zeigt (`.pas`, `.dpr`, `.dpk`, `.inc`), im Hintergrund und ohne dass die IDE wartet; in
  `dpcc.log` steht dann „Frühstart: Start des eingebauten Servers angestoßen (Datei .pas im Editor angezeigt,
  Betriebsart Plugin)“ und danach „Frühstart: angestoßen um hh:mm:ss, eingebauter Server bereit nach n ms“. Bleibt
  der Satz stehen, obwohl eine Quelltextdatei angezeigt wird, nennt die Zeile „Frühstart: nicht angestoßen
  (<Grund>)“ den Grund. Eine Anfrage, die in den Start fällt (Liste, Parameterhilfe, Tooltip), holt dpcc nach, wenn
  Cursor bzw. Maus noch an der Stelle stehen und höchstens 10 s vergangen sind; sonst steht in `dpcc.log` „…:
  Anfrage fiel in den Start des eingebauten Servers; nicht nachgeholt (<Grund>, n ms nach der Anfrage)“.
- **Delphi 12**, „Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID n), die Wahl gilt nach dem Neustart von
  Delphi 12.“: Erwartet. Ein Wechsel der Betriebsart gilt dort erst nach dem Neustart; in `dpcc.log` steht
  „Eingebauter Server startet nicht: Betriebsart Server, es antwortet dpcc.LspServer.exe (PID n) an Stelle von
  DelphiLSP; gewählt ist Plugin, das gilt nach dem Neustart von Delphi 12“. Abhilfe: Delphi 12 neu starten.
- **Delphi 13**, „Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID n), bis die Projektgruppe neu geöffnet
  wird.“: Erwartet. Der eingebaute Server und `dpcc.LspServer.exe` laufen nie gleichzeitig; in `dpcc.log` steht
  „Eingebauter Server wartet: Betriebsart Plugin, es antwortet noch dpcc.LspServer.exe (PID n) an Stelle von
  DelphiLSP, bis die IDE es beendet (Projektgruppe schließen)“. Die Sperre gilt nur, solange der Prozess läuft
  (frühere Fassungen: bis zum Neustart von Delphi). Abhilfe: die Projektgruppe schließen und wieder öffnen.

Frühere Fassungen schrieben statt dessen „Eingebauter Server nicht gestartet: dpcc.LspServer.exe läuft noch an Stelle
von DelphiLSP …“, auch wenn Server die gewollte Betriebsart war. Siehe
[LSP-Server](lsp-server.md#gegenseitiger-ausschluss).

## Delphi 12: Zugriffsverletzung in IDELSP290.bpl beim Wechsel auf DelphiLSP

Erscheinung: Unter Tools › Optionen › Editor › Sprache › Code Insight wird der Code-Insight-Manager auf „Delphi
(Sprachserverprotokoll)“ gestellt und mit OK bestätigt, während kein Projekt offen ist. Delphi 12 meldet dann
„Zugriffsverletzung bei Adresse … in Modul 'IDELSP290.bpl'. Lesen von Adresse 00000000“, der Dialog bleibt offen.
Das ist ein Fehler der IDE, nicht von dpcc: Er tritt genauso auf, wenn dpcc gar nicht geladen ist und vorher der
klassische Anbieter gewählt war (gemessen am 28.11.2026 unter einem Debugger, die Ausnahme entsteht in
`TLSPKibitzManager.ManagerEnabled` beim OK, ohne dpcc im Stapel). Mit offenem Projekt und in Delphi 13 tritt er nicht
auf.

Abhilfe: Die Meldung schließen und den Dialog mit Abbrechen verlassen; die Wahl ist trotzdem gespeichert und gilt nach
dem Neustart von Delphi. Besser vorher ein Projekt öffnen oder die Betriebsart über die Seite dpcc wechseln
(Tools › Optionen › Drittanbieter › dpcc); dort stellt dpcc den Anbieter selbst um (in Delphi 12 immer über die
Registry, wirksam nach dem Neustart; das Feld der IDE setzt es dort nicht).

## „Server“ ist grau

Auf der Seite dpcc steht unter dem Feld „Nicht wählbar: dpcc.LspServer.exe ist nicht installiert (im Setup die
Komponente „LSP-Server“ wählen).“ Das Plugin hat die EXE an keinem seiner [Orte](lsp-server.md#wo-dpcc-die-exe-sucht)
gefunden. Abhilfe: das Setup erneut ausführen und die Komponente „LSP-Server“ wählen, die EXE aus dem ZIP neben das
Plugin legen oder sie selbst bauen (siehe [Installation](installation.md#lsp-server)). Danach die Seite neu öffnen.

## Die Liste ist leer oder unvollständig

- „eingeschränkt (Index wird aufgebaut)“: Der Index ist noch nicht fertig. Warten.
- Warnleiste „Syntaxfehler in Zeile n“: Vor dem Cursor steht ein Syntaxfehler. Ein Klick auf die unterstrichene
  Zeilenangabe schließt die Liste und setzt den Cursor an den Fehler.
- Eine Unit fehlt: Liegt sie in keinem Projekt, keinem Suchpfad und keinem Bibliothekspfad, kennt dpcc sie nicht.
  Siehe [Index und Cache](index-cache.md#was-im-index-steht).
- Eine Unit fehlt, obwohl ihre Datei im Suchpfad liegt: In `dpcc.log` nach „Datei nicht lesbar“ suchen. Eine Datei,
  die sich nicht lesen oder parsen lässt, übergeht der Index.
- Der Index scheint veraltet: **Index neu aufbauen** auf der Seite **dpcc** (Abschnitt **Index**).
- Findet dpcc an einer Stelle nichts, öffnet ein zweites Strg+Leertaste dort die Liste der IDE (siehe
  [Bedienung](usage.md#liste-der-ide-wenn-dpcc-nichts-findet)).

## Im Server-Betrieb fehlt der Vorschlag aus einer nicht eingebundenen Unit

In der Betriebsart Server bietet `dpcc.LspServer.exe` Symbole aus Units, die noch nicht in `uses` stehen („+ Unit“),
nur an, wenn es den `uses`-Eintrag an einer sicheren Stelle mitschicken kann (siehe
[Bedienung](usage.md#unit-in-uses-im-server-betrieb)). Erst ab zwei getippten Zeichen. Kein solcher Vorschlag kommt,
wenn im Abschnitt des Cursors (interface oder implementation):

- es noch keine `uses`-Klausel gibt. Abhilfe: die Klausel mit der ersten Unit von Hand anlegen.
- der erste Unit-Name ganz links in seiner Zeile steht. Abhilfe: ihn einrücken.
- direkt vor dem ersten Unit-Namen kein Leerzeichen steht (etwa `uses{Kommentar}A`). Abhilfe: ein Leerzeichen davor
  setzen.
- in der Zeile des ersten Unit-Namens vor ihm ein Tabulator oder ein Zeichen außerhalb von ASCII steht, etwa ein
  Umlaut in einem Kommentar (`uses {Größe} A`). Die IDE zählt die Spalte einer Zusatzänderung in UTF-8-Bytes bzw. in
  Tab-Spalten; die Einfügung landete sonst mitten im Text. Abhilfe: Umlaut bzw. Tabulator aus dieser Zeile nehmen
  (etwa den Kommentar in eine eigene Zeile, mit Leerzeichen einrücken) oder die Unit von Hand eintragen. Umlaute in
  anderen Zeilen stören nicht.
- jeder Unit-Name der Klausel in einem Zweig von `{$IF …}` bzw. `{$IFDEF …}` steht. Abhilfe: eine Unit außerhalb der
  Zweige nennen, etwa an den Anfang der Klausel.

Fehlen solche Vorschläge immer, ist „Unit automatisch in uses eintragen“ aus (siehe
[Einstellungen](settings.md#beim-übernehmen)). Die Option lässt sich auch in der Betriebsart Server auf der Seite
**dpcc** einschalten; nach OK gilt sie ohne Neustart ab der nächsten Liste. Sie liegt als `completion.autoUses` in
`%APPDATA%\dpcc\settings.json`.

Der `uses`-Eintrag ist ein eigener Rückgängig-Schritt: Bis zum Stand vor dem Übernehmen sind es drei Schritte, wenn
ein Wortanfang getippt war, sonst zwei. Der erste nimmt den `uses`-Eintrag zurück, der zweite den eingesetzten Namen,
der dritte bringt den getippten Wortanfang zurück.

## Für DUnitX gibt es keine Vorschläge

DUnitX, DUnit und FireDAC liegen der Installation nur als `.dcu` bei. Ohne Quelltext kennt dpcc ihre Typen aus den
Packages, die die IDE geladen hat, und ihre Mitglieder erst, wenn ein Projekt die Unit in den `uses` nennt. Konstanten
und Routinen außerhalb von Typen fehlen dann.

- Liegt der Quelltext vor (etwa ein Klon von DUnitX), seinen Ordner auf der Seite **dpcc** unter „Zusätzliche
  Quellordner“ eintragen. Danach schlägt „+ Unit“ etwa `TestFixtureAttribute` und `Assert` vor. Siehe
  [Index und Cache](index-cache.md#zusätzliche-quellordner).
- Ein Verweis wie `$(DUnitX)` in einem Suchpfad wirkt nur, wenn die Variable in den Umgebungsvariablen der IDE oder
  des Systems steht. Sonst nennt `dpcc.log` den Pfad („… mit unaufgelöstem Verweis übergangen“).

## Strg+Klick springt nicht

Strg+Klick und „Deklaration suchen“ (Alt+↑) gehen an den Code-Insight-Anbieter, der in den Optionen der IDE gewählt
ist. Nur wenn dort dpcc gewählt ist (Betriebsart Plugin unter Delphi 13), springt dpcc (siehe
[Bedienung](usage.md#wenn-dpcc-als-anbieter-gewählt-ist)). In Delphi 12 bleibt auch in der Betriebsart Plugin
DelphiLSP gewählt; dann springt DelphiLSP, und die Tabelle unten gilt nicht. In der Betriebsart Server springt die
IDE selbst; das Ziel kommt dann von `dpcc.LspServer.exe`, und die Tabelle unten gilt nur zum Teil.

| Ursache | Abhilfe |
|---|---|
| Das Ziel liegt in einer Unit ohne Quelltext (nur aus einem Package bekannt). Meldung „Unit X liegt nur als Package vor“. | Erwartet: kein Sprung. Liegt der Quelltext vor, seinen Ordner unter „Zusätzliche Quellordner“ eintragen. |
| dpcc findet die Unit nicht oder kann den Namen nicht eindeutig auflösen (mehrdeutige Überladung, `with` mit unbekanntem Typ). Meldung „Unit X nicht gefunden“ bzw. „„Name“ nicht aufgelöst“. | Erwartet. Suchpfade prüfen; siehe [Die Liste ist leer oder unvollständig](#die-liste-ist-leer-oder-unvollständig). |
| Der Index wird noch aufgebaut („Kein Sprung: Der Index wird noch aufgebaut. Bitte gleich erneut klicken.“, bei anderen Gründen der Zusatz „Der Index wird noch aufgebaut.“; dpcc springt dann nicht nach), dpcc startet noch oder die Antwort dauerte länger als 10 Sekunden („keine Antwort binnen 10 s“). Nach 250 ms springt dpcc selbst, aber nur bis dahin und nur, solange der Cursor im selben Bezeichner bleibt. | Warten und noch einmal versuchen. |
| Keine Meldung im Meldungsfenster. | `dpcc.log` nennt jeden Sprung ohne Ziel in einer Zeile `Gehe zu Definition: <Ausgang> nach <n> ms, <Datei> <Zeile>:<Spalte> (Maus\|Cursor)`, auch verworfene späte Antworten („Cursor bewegt“, „andere Datei aktiv“, „neuerer Sprungwunsch“, „zu spät“). |
| Strg+Klick auf eine Verwendung springt zur Deklaration, Strg+Klick auf die Deklaration aber nicht zur Implementierung. | „Ablauf protokollieren (Log)“ einschalten, den Sprung wiederholen und die Kette schicken (siehe [Ablaufprotokoll](#ablaufprotokoll)): Sie zeigt das Urteil von `OnTarget` und ob `definition` gefragt wurde. |
| Ein Parameter-Hint von dpcc mit mehreren Überladungen ist offen. | Seit dieser Fassung wechselt dort Strg+Alt+↑/↓ die Überladung; Alt+↑ geht an die IDE. |
| Der Tooltip von dpcc verdeckt das Wort. | Strg gedrückt halten: Maus und Klick gehen dann durch den Tooltip an den Editor. |

### Sprung in ein anderes Package

Verlangt ein Package (`requires`) ein anderes, sucht dpcc dessen Quelle `<Name>.dpk` und nimmt die Units aus seinem
`contains` in den Index des Projekts auf. Gesucht wird in den Ordnern aller gemeldeten Projekte der Gruppe (auch derer,
die noch geladen werden), im Projektordner, in den Suchpfaden, in den
[zusätzlichen Quellordnern](index-cache.md#zusätzliche-quellordner) und in den Ordnern neben dem Projektordner
(`Packages\<Name>\<Name>.dpk`, eine Ebene). Das andere Package muss dafür kein Projekt der Gruppe sein. Kommt ein
Package-Projekt später zur Gruppe, laden die vorhandenen Packages neu. Gibt es nur das übersetzte Package (`.dcp`,
BPL), gibt es kein Ziel; liegt der Quelltext woanders, seinen Ordner unter „Zusätzliche Quellordner“ eintragen.

Findet dpcc kein Ziel, meldet der Server den Grund (`dpcc/noTarget`) vor der leeren Antwort: `noDocument` (Datei dem
Server unbekannt), `noIdentifier` (kein Bezeichner an der Stelle), `unresolved` (Name nicht aufgelöst),
`unitNotFound` (Unit aus `uses` nicht gefunden), `noSource` (Unit nur als Package ohne Quelltext), `inactiveBranch`
(nicht geltender `$IFDEF`-Zweig), `other`; dazu, ob der Index noch aufgebaut wird. Im Diagnoselog des Servers steht
derselbe Grund in der Zeile der Anfrage (`empty:unitNotFound` …, der Name nur als Kennzahl `name=h…`), vorher eine
Zeile `declaration start` bzw. `definition start`.

## Zwei Tooltips erscheinen

- Die IDE liest ihre Schalter erst beim nächsten Start. dpcc stellt Help Insight, den Kurzhinweis Symbol-Insight und
  beim Debuggen die Ausdrucksauswertung in der Betriebsart Plugin ab (in Delphi 12 im Satz von DelphiLSP, der dort
  Anbieter bleibt). Delphi neu starten.
- Das Fenster von Help Insight (etwa „TQRCustomBand Typ“) verbirgt dpcc zusätzlich zur Laufzeit, sobald es
  erscheint: bei eingeschaltetem eigenem Tooltip immer, sonst solange die Liste von dpcc offen ist. Dafür ist kein
  Neustart nötig; auch unter Delphi 12, wo der Registry-Wert allein nicht sicher wirkt. Ist dpcc aus, bleibt das
  Fenster der IDE. Im Protokoll steht beim ersten Verbergen „Help Insight der IDE: Fenster THelpInsightWindow
  verborgen …“ und beim Start „Help Insight in der Registry (…)“ mit den gelesenen Werten.
- Den Stand zeigt die Seite dpcc im Abschnitt **IDE** („Jetzt prüfen“).
- Wer den Tooltip der IDE behalten will, schaltet „Eigener Tooltip beim Verweilen über Bezeichnern“ bzw. „Werte beim
  Debuggen zeigen“ aus.

## Help Insight fehlt nach der Deinstallation

dpcc gibt den Anbieter und die Schalter der IDE nur zurück, solange es geladen ist. Wurde es entfernt, ohne vorher die
Betriebsart Aus zu wählen und Delphi neu zu starten, in den Code-Insight-Optionen der IDE DelphiLSP wählen und Help
Insight, den Kurzhinweis Symbol-Insight und die Ausdrucksauswertung wieder einschalten, in Delphi 12 auch
„Automatisch aufrufen“ und „Code-Parameter“. Die Registry-Werte stehen unter
[Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).

## Meldungen im Meldungsfenster

Warnungen schreibt dpcc ins Meldungsfenster der IDE und ins Protokoll. Einen Dialog zeigt es von sich aus nur in
einem Fall: Der Server ist zweimal mit derselben Ursache innerhalb von 10 Minuten abgestürzt, und dpcc startet ihn
nicht mehr von selbst neu (siehe [Der Server ist abgestürzt](#der-server-ist-abgestürzt)).

| Meldung | Bedeutung |
|---|---|
| „dpcc: Server wiederholt abgestürzt – Der Server endete zweimal mit … innerhalb von 10 Minuten. dpcc startet ihn nicht mehr von selbst neu …“ | Der Server bleibt beendet, bis er von Hand neu gestartet wird. Dazu erscheint die Rückfrage „Server neu starten?“. |
| „dpcc: … nach 3 Fehlern in 5 Minuten abgeschaltet (zuletzt: …); bis zum Neustart der IDE.“ | Die Sicherung hat eine Funktion abgeschaltet. Sie bleibt bis zum Neustart der IDE aus. Fehler von dpcc erreichen die IDE nie. |
| „dpcc: Quelle „…“ nach 3 Fehlern in 5 Minuten abgeschaltet …“ | Nur diese Datenquelle ist aus; die übrigen laufen weiter. |
| „dpcc: dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt; wirkt nach dem Neustart von Delphi.“ | Nur Delphi 13: nach Betriebsart Plugin und OK, wenn das Feld „Code Insight-Manager“ der IDE nicht mitgehen konnte (die Code-Insight-Seite wurde im selben Dialog nicht mit der Sprache Delphi angezeigt), oder beim ersten Start nach der Installation, wenn `dpcc.LspServer.exe` fehlt und deshalb Plugin gilt; einmal je Sitzung. Bis zum Neustart ruft die IDE den bisherigen Anbieter. Ging das Feld in Delphi 13 mit, erscheint die Meldung nicht: Die IDE stellt mit OK sofort um. Siehe [Einstellungen](settings.md#beide-stellen-im-optionsdialog). |
| „dpcc: dpcc hat den Code-Insight-Anbieter der IDE wieder auf … gestellt; wirkt nach dem Neustart von Delphi …“ | Nach Betriebsart Aus und OK, während Plugin galt, wenn das Feld nicht mitgehen konnte (Code-Insight-Seite nicht mit der Sprache Delphi angezeigt); einmal je Sitzung. Ging das Feld in Delphi 13 mit, gilt der Wechsel sofort, ohne diese Meldung. In Delphi 12 ist der Anbieter in der Betriebsart Plugin schon DelphiLSP; nach einem Wechsel der Betriebsart mit OK steht dort statt dieser Meldung die Zeile zum Neustart (siehe unten). |
| „dpcc: Betriebsart Plugin unter Delphi 12: dpcc hat den Code-Insight-Anbieter der IDE wieder auf DelphiLSP gestellt; wirkt nach dem Neustart von Delphi 12. Liste, Tooltip und Parameter-Hint zeigt dpcc weiter selbst.“ | Delphi 12, Betriebsart Plugin: Beim Start stand noch dpcc als Anbieter (frühere Fassung oder im Code-Insight-Dialog der IDE gewählt), oder Plugin mit OK fand einen anderen Anbieter. dpcc stellt DelphiLSP ein; nach dem nächsten Neustart läuft DelphiLSP (siehe [Einstellungen](settings.md#betriebsart-plugin-in-delphi-12)). |
| „dpcc: Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (…). Die IDE liest sie erst beim nächsten Start von Delphi 12; bis dahin gelten die bisherigen.“ | Delphi 12, wenn dpcc Optionen im Satz von DelphiLSP gesetzt oder zurückgestellt hat (etwa `Auto Invoke`, `Auto Code Parameters`): beim Start (erster Start nach dem Setup, Altbestand) oder nach OK ohne Wechsel der Betriebsart. Startete Delphi 12 in der Betriebsart Plugin, öffnet DelphiLSP bis zum Neustart neben dpcc noch seine eigene Liste und Parameterhilfe. Nach einem Wechsel der Betriebsart mit OK steht statt dessen die Zeile zum Neustart (nächste Zeile). |
| „dpcc: Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Plugin.“ | Delphi 12, nach OK mit geänderter Betriebsart (auch nach einer Wahl im Code-Insight-Dialog der IDE): OK speichert nur die Wahl und stellt die Optionen der IDE für den nächsten Start um; die Sitzung arbeitet bis zum Neustart vollständig in der Betriebsart vom Start weiter. Die Zeile steht bei jeder geänderten Wahl, auch beim Wechsel von und zu Aus, und ersetzt dort die Hinweise, die einen Wechsel in der laufenden Sitzung beschreiben. Wählt man wieder die Betriebsart vom Start, steht dort, dass kein Wechsel mehr aussteht. Siehe [Einstellungen](settings.md#umschalten). |
| „dpcc: Der Code-Insight-Anbieter ist nicht mehr dpcc …; dpcc ist aus (Betriebsart Aus). Zum Einschalten auf der Seite dpcc die Betriebsart Plugin wählen.“ | Beim Start: dpcc hatte sich als Anbieter eingetragen, die IDE startete aber mit einem anderen (in den Optionen der IDE geändert oder von der IDE zurückgeschrieben). Zum Einschalten wieder „Plugin“ wählen. |
| „dpcc: Betriebsart Server: dpcc hat den Code-Insight-Anbieter der IDE auf DelphiLSP gestellt; wirkt nach dem Neustart von Delphi …“ | Nach Betriebsart Server und OK aus Plugin oder einem anderen Anbieter, wenn das Feld nicht mitgehen konnte (wie oben). Erst nach dem Neustart startet die IDE `dpcc.LspServer.exe`. Ging das Feld in Delphi 13 mit, gilt der Wechsel sofort, ohne diese Meldung. In Delphi 12 steht nach einem Wechsel der Betriebsart mit OK statt dessen die Zeile zum Neustart (siehe oben). |
| „dpcc: Betriebsart Server: Beim nächsten Start des Code-Insight-Servers der IDE (nächstes Öffnen einer Projektgruppe) startet dpcc.LspServer.exe an Stelle von DelphiLSP.exe; ein schon laufendes DelphiLSP bleibt bis dahin.“ bzw. „dpcc: Betriebsart Aus: Beim nächsten Öffnen einer Projektgruppe startet die IDE wieder das originale DelphiLSP …“ | Delphi 13: nach einem Wechsel zwischen Aus und Server. Die Meldung zu Server erscheint auch nach einem sofortigen Wechsel auf Server (Delphi 13), wenn schon ein originales DelphiLSP lief (etwa nach einem Wechsel auf Plugin oder Aus in derselben Sitzung). Die Projektgruppe schließen und wieder öffnen. In Delphi 12 erscheinen beide nicht; dort gilt der Wechsel nach dem Neustart (Zeile zum Neustart, siehe oben). |
| „… Für den Server hat dpcc in den Code-Insight-Optionen der IDE eingeschaltet: …. Diese Optionen liest die IDE erst beim nächsten Start von Delphi; bis dahin gelten die bisherigen.“ | Steht hinter einer der beiden Zeilen davor oder allein beim Start (etwa beim ersten Start nach der Installation mit der Vorgabe Server), wenn dpcc für die Betriebsart Server `Auto Code Completions`, `Auto Invoke`, `Auto Code Parameters` oder `Declaration Information` eingeschaltet hat. Delphi neu starten, dann fragt die IDE den Server auch damit. |
| „dpcc: Betriebsart Server ist aus: In den Optionen der IDE ist ein anderer Code-Insight-Anbieter gewählt (…).“ | Beim Start: Server war gewählt, der Anbieter ist aber weder DelphiLSP noch leer. dpcc gilt als Aus. Dort DelphiLSP wählen und auf der Seite dpcc „Server“. |
| „dpcc ist in den Optionen der IDE als Code-Insight-Anbieter für Delphi gewählt …“ | Einmal je Sitzung, wenn dpcc der gewählte Anbieter ist: Strg+Klick läuft über dpcc, Error Insight und die übrigen Dienste von DelphiLSP fehlen. Siehe [Bedienung](usage.md#wenn-dpcc-als-anbieter-gewählt-ist). In Delphi 12 nur noch in der Sitzung, bevor der Anbieter nach dem Neustart wieder DelphiLSP ist. |

## Der Server ist abgestürzt

- Endet der Server unerwartet, startet dpcc ihn neu und schickt die offenen Dateien erneut.
- Endet er zweimal mit derselben Ursache innerhalb von 10 Minuten, startet dpcc ihn nicht mehr von selbst neu, damit
  der Fehler nicht in einer Schleife wiederkehrt. Das Meldungsfenster nennt das („Server wiederholt abgestürzt“), und
  dpcc fragt „Server neu starten?“. Mit **Ja** startet er neu, und die Zählung beginnt von vorn. Mit **Nein** bleibt
  er beendet, bis die IDE neu gestartet wird.
- Die Ursache steht im Protokoll.

## Die IDE stürzt mit Stapelüberlauf in clr.dll ab

Bild: Die IDE beendet sich mit einem Stapelüberlauf (Stack Overflow); das Absturzabbild zeigt `clr.dll` und einen
Hintergrund-Thread der IDE (etwa Error Insight), der .NET-Code aufruft. In einem untersuchten Fall war die
Gleitkomma-Einstellung der Grund: Im x87-Steuerwort war die Ausnahme „Invalid“ nicht maskiert, die Vorgabe
`System.Default8087CW` der gemeinsamen RTL stand auf `$137A` statt auf `$033F` (Vorgabe der Delphi-RTL, alle
Ausnahmen maskiert). Wer sie verstellt (die IDE, ein Experte, ein Package), zeigt das Abbild nicht.

### Delphi 12: Absturz beim Anzeigen einer Unit mit Gleitkommazahl

Bild: Ohne Gegenmittel stürzt Delphi 12 (`bds.exe` 29.0) ab (Stapelüberlauf in `clr.dll`, Ausnahmecode
`0xc00000fd`), sobald eine Unit mit der ersten Gleitkommazahl der Sitzung (etwa `4.90` oder `1e5`) im Editor sichtbar
wird. Ein Strg+Klick, der eine solche Unit öffnet, reicht dafür.

Ursache ist ein Fehler der IDE, nicht dpcc: Der verwaltete Parser der IDE für Code-Faltung und Error Insight scheitert
an dieser Gleitkommazahl, weil im x87-Steuerwort „Invalid“ nicht maskiert ist (siehe oben). Er läuft nur, wenn der
Code-Insight-Manager von Delphi 12 nicht DelphiLSP ist, etwa mit dem klassischen Anbieter oder mit dpcc als Manager.
Mit DelphiLSP als Anbieter tritt der Absturz nicht auf. Delphi 13 ist nicht betroffen. Delphi CE 12.1 Patch 1 behebt
es nicht.

Seit dieser Fassung bleibt DelphiLSP in Delphi 12 in jeder Betriebsart von dpcc der Manager, auch in Plugin (siehe
[Einstellungen](settings.md#betriebsart-plugin-in-delphi-12)); der Parser läuft dann nicht. Übrig bleiben:

- die Sitzung, in der dpcc einen früher eingetragenen Manager dpcc auf DelphiLSP zurückstellt (bis zum Neustart);
- ein von Hand gewählter anderer Manager;
- die Sitzung nach einem Managerwechsel im Code-Insight-Dialog der IDE (bis zum Neustart).

Für diese Fälle bleibt der [Gleitkomma-Schutz](#gleitkomma-schutz-delphi-12) an: Ist dpcc geladen, fängt er den
Fehler in jeder Betriebsart ab, die IDE stürzt nicht ab, `dpcc.log` nennt den Eingriff. An der Vorgabe nach der
Installation ändert das nichts; sie bleibt die Betriebsart Server.

Abhilfe, nur nötig, wenn der Schutz ausgeschaltet ist oder trotzdem ein Absturz auftritt:

1. Unter **Tools › Optionen › Editor › Sprache › Code Insight** wieder „Delphi (Sprachserverprotokoll)“ (DelphiLSP)
   wählen bzw. nach dem Zurückstellen durch dpcc Delphi 12 neu starten; bis dahin keine Unit mit Gleitkommazahl
   anzeigen. Jede Betriebsart von dpcc (Aus, Plugin, Server) arbeitet in Delphi 12 mit DelphiLSP.
2. Nur wenn ein anderer Manager als DelphiLSP gewählt bleiben soll, von Hand eine dieser beiden:
   - Den Text-Wert `ErrorInsightLevel` = `0` unter
     `HKCU\Software\Embarcadero\BDS\23.0\Editor\Source Options\Borland.EditOptions.Pascal` setzen, **bevor** Delphi
     startet. Zur Laufzeit gesetzt wirkt er nicht. Die Fehlermarkierung (Error Insight) entfällt dann.
   - Delphi mit der Umgebungsvariablen `COMPlus_JITMinOpts=1` starten, etwa aus einer Batchdatei:

     ```bat
     set COMPlus_JITMinOpts=1
     start "" "<Delphi-Ordner>\bin\bds.exe"
     ```

dpcc selbst setzt `ErrorInsightLevel` nicht. Code-Faltung aus oder `Error Insight` = `False` verhindern den Absturz
nicht.

### Gleitkomma-Schutz (Delphi 12)

Nur in Delphi 12: dpcc fängt genau diesen Gleitkommafehler im Parser der IDE ab (nicht maskierte x87-Ausnahme in
`clr.dll` bzw. `clrjit.dll`), statt die IDE abstürzen zu lassen. Dazu maskiert es nur im betroffenen Thread die
Ausnahme und lässt ihn weiterlaufen; Gleitkommafehler in anderem Code bleiben unberührt, eine Einstellung der IDE
ändert es nicht. Höchstens 32 Eingriffe je Sitzung, danach gehen weitere Fehler ungehindert weiter.

| Schalter | Werte | Wirkung |
|---|---|---|
| DWORD `FpuGuard` unter `HKCU\Software\dpcc\IdePlugin` | 1 = an, 0 = aus; fehlt er, gilt an (Vorgabe) | gelesen beim Start von Delphi |
| Umgebungsvariable `DPCC_FPUGUARD` | `1` = an, `0` = aus; andere Werte werden übergangen | hat Vorrang vor dem DWORD |

Zeilen im `dpcc.log`:

| Zeile | Bedeutung |
|---|---|
| `Gleitkomma-Schutz an (Delphi 12; Vorgabe dieses Stands), Handler eingebaut: …` | Beim Start: an oder aus und woher der Schalter kommt (`Vorgabe dieses Stands`, `DWORD FpuGuard = 0`, `Umgebungsvariable DPCC_FPUGUARD=1`). In Delphi 13: „nicht aktiv in dieser Delphi-Version“. |
| `Gleitkomma-Schutz hat eingegriffen (1 von höchstens 32): STATUS_FLOAT_INVALID_OPERATION in clrjit.dll+$… …` | Ein abgefangener Absturz. |
| `Gleitkomma-Schutz abgebaut: 1 Eingriff(e); …` | Beim Beenden: Eingriffe der Sitzung. |

### Gleitkomma-Einstellung im Protokoll

Die Vorgabe des Prozesses und das Steuerwort des Hauptthreads ändert dpcc nie (der Gleitkomma-Schutz maskiert nur bei
einem Eingriff den betroffenen Thread, siehe oben). Es liest sie nur und schreibt dazu ins `dpcc.log`:

| Zeile | Bedeutung |
|---|---|
| `Gleitkomma beim Start: Vorgabe $033F (alle maskiert); Hauptthread $033F (alle maskiert); MXCSR Vorgabe $1F80, Hauptthread $1F80` | Stand beim Anmelden von dpcc: Vorgabe des Prozesses und Steuerwort des Hauptthreads mit den nicht maskierten Ausnahmen, dazu die SSE-Einstellung (MXCSR) nur als Hex. |
| `Gleitkomma geändert nach 95 s (Meldung 1 von höchstens 20): Vorgabe $033F (alle maskiert) → $137A (nicht maskiert: Invalid, ZeroDivide); Hauptthread unverändert $033F (alle maskiert)` | Seit dem Anmelden hat jemand die Einstellung geändert; alter → neuer Wert, getrennt für Vorgabe und Hauptthread. „Masken gleich“ heißt: Nur Genauigkeit oder Rundung sind anders. |

Geprüft wird im Takt des Wächters des Hauptthreads (etwa alle 50 ms, zwei Lesezugriffe). Eine Zeile entsteht nur bei
einer Änderung, höchstens 20 je Sitzung; die letzte endet mit „weitere Änderungen werden nicht mehr gemeldet“. Mit
eingeschaltetem [Ablaufprotokoll](#ablaufprotokoll) steht die Änderungszeile auch dort.

Steht in einer dieser Zeilen „nicht maskiert: Invalid“:

1. Die Uhrzeit der Änderungszeile mit dem vergleichen, was gerade geschah (Package geladen, Projekt geöffnet, Tests
   gestartet).
2. Andere Experten und Design-Packages (etwa TestInsight) testweise abschalten, die IDE neu starten und die Startzeile
   erneut ansehen. Bleibt danach alles bei `$033F (alle maskiert)`, kommt die Änderung von einem der abgeschalteten.
3. Die Zeilen zusammen mit dem Absturzabbild an den Hersteller dieses Experten bzw. an Embarcadero geben.

## Protokolle

### dpcc.log

| | |
|---|---|
| Ort | `%LOCALAPPDATA%\dpcc\Logs\dpcc.log` |
| Ältere Dateien | `dpcc.1.log` bis `dpcc.4.log`; höchstens 5 Dateien zu je 1 MB |
| Inhalt | Start und Entladen, gewählter Code-Insight-Anbieter, Sprache, Fehler mit Version, Funktion, Fehlerklasse, Meldung und Aufrufstapel |
| Nie enthalten | Quelltext aus dem Editor |

Namen und Pfade sind im Protokoll unkenntlich gemacht. Klarnamen schreibt dpcc nur, wenn unter
`HKCU\Software\dpcc\IdePlugin` der DWORD-Wert `LogNames` = 1 steht. Das Protokoll ist dann nicht mehr anonym; vor
dem Weitergeben prüfen.

Mehrere IDE-Instanzen teilen sich den Ordner; eine Sperre verhindert, dass sie sich gegenseitig stören.

### Ablaufprotokoll

Für genaue Fehlersuche schreibt dpcc den Ablauf jeder Aktion in ein eigenes Protokoll (früher „Diagnoseprotokoll“):
für Strg+Klick bzw. „Deklaration suchen“, Vervollständigung, Hover und Parameterhilfe je Schritt eine Zeile, vom
Aufruf der IDE bis zum Ergebnis. Alle Zeilen einer Aktion tragen dieselbe Kennung (`#12 Sprung: …`,
`#13 Vervollständigung: …`); die letzte Zeile einer Kette sagt, wo und warum sie endet. Dazu stehen dort wie bisher
die übrigen Aufrufe der IDE an den Code-Insight-Manager.

Einschalten:

1. **Tools › Optionen › Drittanbieter › dpcc**, Abschnitt **IDE**: „Ablauf protokollieren (Log)“ anhaken und mit OK
   bestätigen. Das wirkt sofort, ohne Neustart. Das Meldungsfenster (Gruppe dpcc) nennt die Datei („dpcc: Der Ablauf
   wird protokolliert in …“), der Hint am Schalter ebenso.
2. Oder wie bisher von Hand: unter `HKCU\Software\dpcc\IdePlugin` den DWORD-Wert `Diagnose` = 1 anlegen und die IDE
   neu starten. Es ist derselbe Wert; die Seite zeigt ihn angehakt.

| | |
|---|---|
| Ort | neben der Plugin-BPL: `dpcc.IDE.Expert290.log` (Delphi 12) bzw. `dpcc.IDE.Expert370.log` (Delphi 13), etwa `Output\Win32\Debug\Bpl\dpcc.IDE.Expert370.log` |
| Ältere Dateien | `dpcc.IDE.Expert370.1.log` bis `….4.log`; höchstens 5 Dateien zu je 1 MB |
| Inhalt | je Schritt eine Zeile mit Uhrzeit: Einstieg der IDE, jeder frühe Ausstieg mit Grund, Antworten des Servers, Ergebnis an die IDE. Dateien nur mit Namen, Stellen als Zeile:Spalte |
| Nie enthalten | Ordner und Benutzername (ersetzt), Quelltext außer dem einen Wort an der Stelle |

Beispiel: Strg+Klick auf den Namen einer Methode in der Klasse (Zeile 12), Sprung zur Implementierung (Zeile 40):

```
10:15:02.114 #7 Sprung: Eintritt IOTACodeInsightManager.GotoDefinition(Index -1), Datei Haupt.pas
10:15:02.115 #7 Sprung: Stelle der IDE keine (nur Index), Strg True, Cursor 12:15 (Editorspalte 15), Maus über Bezeichner 12:16, gefragt 12:16 (Maus)
10:15:02.115 #7 Sprung: Stelle Haupt.pas 12:16 (Maus), Wort „Rechne“
10:15:02.118 #7 Sprung: declaration: Haupt.pas 12:15 nach 3 ms
10:15:02.118 #7 Sprung: OnTarget ja (Datei gleich; Zeile ja, 12 | 12; Stelle im Wort ja, Spalte 16, Ziel ab 15)
10:15:02.121 #7 Sprung: definition: Haupt.pas 40:20
10:15:02.121 #7 Sprung: Antwort der Sitzung nach 6 ms: Haupt.pas 40:20
10:15:02.121 #7 Sprung: Ergebnis an die IDE: True, Haupt.pas Zeile 40; gleich der Ausgangsstelle: nein
```

Springt die Deklaration nicht, zeigt die Kette den Schritt, an dem es hängt: `OnTarget nein (Datei verschieden …)`
mit „definition nicht gefragt“ (die IDE und der Server schreiben die Datei verschieden), `definition: leer` oder eine
`definition`, die wieder auf die Deklaration zeigt, und zuletzt `gleich der Ausgangsstelle: ja (die IDE bleibt in
derselben Zeile)`. Ob der Server ein Paar aus Deklaration und Implementierung gefunden hat, steht im
[Diagnoselog des Servers](#diagnoselog-des-servers) in der Zeile `declaration` bzw. `definition` derselben Uhrzeit:
`pair=found pairChosen=implementation` oder `pair=none:<Grund>` mit `pairSame` (Fundstellen der Routine) und
`pairVariant` (davon mit passenden Parametertypen). Gründe: `noUnit` (Unit des Ziels nicht im Index), `noSymbol`
(Routine dort nicht gefunden), `single` (nur eine Fundstelle, keine zweite Hälfte), `params` (mehrere Fundstellen,
aber die Parametertypen passen nicht zusammen).

Was mitschicken:

1. „Ablauf protokollieren (Log)“ einschalten (OK).
2. Die Aktion einmal ausführen, etwa Strg+Klick auf die Deklaration.
3. Die Zeilen dieser Kennung aus dem Ablaufprotokoll schicken, dazu `dpcc.log` und das Diagnoselog des Servers vom
   selben Tag. Vor dem Weitergeben ansehen: Dateinamen und das Wort an der Stelle stehen im Klartext.
4. Den Schalter wieder ausschalten.

Abschalten: Häkchen entfernen und OK (wirkt sofort) bzw. den Registry-Wert löschen oder auf 0 setzen. Die Messung der
langsamsten Aufrufe beim Entladen und die Hänger ohne dpcc-Aktion (siehe unten) folgen dem Schalter erst nach dem
nächsten Start der IDE.

### Hänger und langsame Aktionen

Ein Wächter prüft alle 50 ms, ob der Hauptthread der IDE antwortet. Zusammen mit den Zeiten der dpcc-Aktionen
schreibt er diese Zeilen ins `dpcc.log`:

| Zeile | Bedeutung |
|---|---|
| `Hauptthread hängt seit 260 ms in Vervollständigung öffnen` | Die IDE reagiert seit 250 ms oder länger nicht, während dpcc diese Aktion ausführt. Steht sofort im Protokoll, auch wenn die IDE danach nicht mehr reagiert. |
| `Hauptthread hing 1300 ms in Vervollständigung öffnen` | Die IDE reagiert wieder; Gesamtdauer des Hängers. |
| `Hauptthread: Symbolhinweis: 87 ms` | Eine dpcc-Aktion hielt die IDE 50 ms oder länger auf, ohne dass sie hing. |
| `Hauptthread wartete 340 ms auf Server textDocument/completion: Zeitlimit` | Die IDE wartete 100 ms oder länger auf eine Antwort des Servers; Ausgang: `Antwort`, `Zeitlimit`, `abgebrochen` oder `Fehler`. |
| `Hänger mit dpcc-Aktivität in dieser Sitzung: 3, längster 1300 ms, …` | Zusammenfassung beim Entladen, wenn es Hänger gab. |

Die Zeilen sind gedrosselt: je Aktion höchstens eine Zeile pro Minute (`dazu n weitere …` nennt die übergangenen),
höchstens 5 Hänger pro Minute einzeln (`… nicht einzeln protokolliert, zusammen n ms`). Hängt die IDE ohne
dpcc-Aktion (etwa beim Compilieren), schreibt dpcc nichts. Modale Dialoge zählen nicht als Hänger, ebenso Zeit, in der
die IDE im Debugger angehalten war.

Mit `Diagnose` = 1 bzw. „Ablauf protokollieren (Log)“ beim Start der IDE (siehe oben) stehen zusätzlich Hänger ohne
dpcc-Aktion als `… ohne dpcc-Aktivität` im Ablaufprotokoll, und beim Entladen folgen dort die 10 langsamsten Aufrufe,
Server-Anfragen und Abfragen der Vervollständigung.

### Diagnoselog des Servers

Der Server schreibt ein anonymes Protokoll seiner Anfragen und Indexaufbauten nach
`%LOCALAPPDATA%\dpcc\Logs\Diagnose\diag-<Datum>-<Prozess>.log`, eine Datei je Tag und Prozess, 7 Tage lang
(`diagnostics.log`, `diagnostics.logDays` in `settings.json`).

Den Speicher des IDE-Prozesses meldet es in Zeilen „mem“: beim Start und am Ende jedes Indexaufbaus und spätestens alle
10 Minuten, sobald eine Anfrage endet. Beispiel:

```
14:02:10.521 mem indexDone private 104 MB peak 127 MB ws 118 MB free 2003 MB index 56 MB units 2027 lib 1481 docs 0 trees 0 0 MB dcp 4 27 kb loaded 703 pinned 701 evictable 2 1 MB cold 1324 catalog 13 MB loads 15 evicted 0 loadms 0.2 max 3.6
```

| Feld | Bedeutung |
|---|---|
| `indexStart`, `indexDone`, `periodic` | Anlass: Start bzw. Ende eines Aufbaus, regelmäßige Zeile |
| `private` | Private Bytes des ganzen IDE-Prozesses (zugesagter privater Speicher) |
| `peak` | höchster Stand von `private` seit dem Start der IDE |
| `ws` | Working Set (Speicher im RAM; sinkt beim Auslagern, `private` nicht) |
| `free` | größter zusammenhängender freier Bereich im Adressraum; wird er klein, droht „Out of memory“ trotz freiem RAM |
| `index` | geschätzter Speicher des Symbolindex: geladene Units und Katalog |
| `units`, `lib` | Units im Index, davon aus der Bibliothek |
| `docs` | geöffnete Dokumente beim Server |
| `trees` | Syntaxbäume und ihr geschätzter Speicher |
| `dcp` | gemerkte übersetzte Packages (`.dcp`) und ihre Namen in KB |
| `loaded`, `pinned`, `evictable` | Units mit allen Symbolen im Speicher; davon gepinnt (nie freigegeben) und freigebbar, dazu deren Speicher (Obergrenze 32 MB). Siehe [Bibliothek bei Bedarf](index-cache.md#bibliothek-bei-bedarf) |
| `cold` | Units nur im Katalog |
| `catalog` | geschätzter Speicher des Katalogs aller Units |
| `loads`, `evicted` | seit dem Start des Servers nachgeladene und wieder freigegebene Units |
| `loadms`, `max` | Dauer des Nachladens in ms: Median der letzten Ladevorgänge und Höchstwert |

Auch „run start … mem n MB“ und die Zeilen „index … mem n MB“ nennen die Private Bytes des Prozesses.

## Die IDE braucht viel Speicher

- Das Diagnoselog des Servers zeigt in den Zeilen „mem“, wie viel davon auf den Index entfällt (siehe oben).
- Von der Bibliothek hält der Index nur die Units ständig im Speicher, die die Projekte erreichen oder oft brauchen;
  die übrigen lädt er bei Bedarf und gibt sie wieder frei. Siehe [Index und Cache](index-cache.md#bibliothek-bei-bedarf).
- Die Office-Typbibliotheken und WinRT liegen nur mit ihrem Katalog im Speicher; ihre Symbole lädt dpcc bei Bedarf.
  Siehe [Index und Cache](index-cache.md#office-typbibliotheken-und-winrt).
- Nur die 16 zuletzt benutzten Dateien behalten im Server ihren Syntaxbaum; für ältere baut er ihn beim nächsten Zugriff
  neu auf. Schließt die IDE eine Datei, gibt dpcc sie im Server frei.
- Eine Datei außerhalb der Projektgruppe bekommt einen eigenen Arbeitsbereich. Er verschwindet wieder, wenn die letzte
  seiner Dateien geschlossen ist.
- Endet der Server (Neustart, Ende von Delphi), gibt dpcc den ganzen Index frei. Laufen dabei noch Anfragen, die nicht
  rechtzeitig enden, folgt die Freigabe, sobald sie fertig sind.

## Einstellungen auf Vorgabe

- Eine Option: auf der Seite **dpcc** von Hand auf die Vorgabe stellen; die Vorgaben stehen unter
  [Einstellungen](settings.md).
- Alles: siehe [Einstellungen](settings.md#ablage).
