Deutsch | [English](../en/settings.md) | [Français](../fr/settings.md)

# Einstellungen

[Übersicht](index.md) › Einstellungen

Die Optionen stehen unter **Tools › Optionen › Drittanbieter › dpcc**. Das ist eine einzige Seite ohne Unterseiten.

## Die Seite

- Oben steht die Betriebsart mit drei Optionsfeldern, darunter folgen die Abschnitte **Vervollständigung**, **Beim
  Übernehmen**, **Parameter-Hint und Tooltip**, **Index** und **IDE**.
- Die Optionen darunter gelten nur für die Betriebsart Plugin. In den Betriebsarten Aus und Server sind sie grau,
  auch „Zusätzliche Quellordner“ und der Knopf „Verlauf zurücksetzen“. Bedienbar bleiben nur „Index neu aufbauen“,
  „Jetzt prüfen“ und „Ablauf protokollieren (Log)“.
- Ausnahme: „Unit automatisch in uses eintragen“ und „Reservierte Wörter in der Liste zeigen“ sind in den
  Betriebsarten Plugin und Server bedienbar, nur in Aus grau. `dpcc.LspServer.exe` liest beide aus
  `%APPDATA%\dpcc\settings.json` (ohne Neustart, ab der nächsten Liste); OK schreibt sie auch im Server-Betrieb dorthin.
  Ebenso bedienbar ist der Schalter für den Befehl „Anweisung vervollständigen“: Den Befehl führt das Plugin in
  beiden Betriebsarten aus.
- „Werte beim Debuggen zeigen“ ist grau, solange „Eigener Tooltip beim Verweilen über Bezeichnern“ aus ist.

Gespeichert wird mit **OK**. Ausnahmen: „Verlauf zurücksetzen“ und „Index neu aufbauen“ wirken sofort, „Jetzt
prüfen“ liest nur. „Ablauf protokollieren (Log)“ wirkt nach OK ohne Neustart.

Einige frühere Optionen stehen nicht mehr auf der Seite und gelten fest (siehe
[Fest eingestellte Werte](#fest-eingestellte-werte)).

Die Spalte „Registry-Wert“ nennt den Namen unter `HKCU\Software\dpcc\IdePlugin`, die Spalte „Schlüssel“ den Namen,
den dpcc in Hinweisen und in `settings.json` verwendet. „–“ bei „Registry-Wert“: Die Option liegt nicht in der
Registry, sondern in `settings.json` (siehe [Ablage](#ablage)).

## Betriebsart

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Betriebsart (drei Optionsfelder) | `OperatingMode 23.0` (Delphi 12) bzw. `OperatingMode 37.0` (Delphi 13); mit eigenem Registry-Profil (`bds -r <Profil>`) `OperatingMode <Profil> 23.0` bzw. `… 37.0` | `operatingMode` | Server (ohne `dpcc.LspServer.exe` Plugin) | Je Delphi-Version (und je Registry-Profil) getrennt: `off`, `plugin` oder `server`. Ersetzt den früheren Hauptschalter „Code Insight von dpcc“ (`Enabled`, für alle Versionen gemeinsam). In **Plugin** und **Server** arbeitet dpcc mit denselben eigenen Fenstern (Liste, Tooltip, Parameter-Hint); der Unterschied ist nur, wo der Sprachserver läuft: in Plugin eingebaut in der IDE, in Server als eigener Prozess `dpcc.LspServer.exe`, den das Plugin selbst startet und beendet. Fehlt die EXE, arbeitet auch in Server der eingebaute Sprachserver, und der Satz unter der Betriebsart sagt es. Die frühere Umleitung von `DelphiLSP.exe` gibt es nicht mehr. Der eingebaute Sprachserver und `dpcc.LspServer.exe` arbeiten nie gleichzeitig. Für die IDE sind Plugin und Server gleich: In Delphi 13 ist dpcc in beiden der Code-Insight-Anbieter; ein Wechsel von oder zu Aus stellt ihn um, mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist, sonst nach dem Neustart von Delphi. In Delphi 12 bleibt der Anbieter in allen drei Betriebsarten DelphiLSP (siehe [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12)); DelphiLSP läuft dort neben dpcc. Ein Wechsel zwischen Plugin und Server ändert an der IDE nichts: In Delphi 13 gilt er mit OK sofort (dpcc beendet den laufenden Sprachserver und startet den anderen). In Delphi 12 gilt jeder Wechsel der Betriebsart erst nach dem Neustart von Delphi 12: OK speichert nur die Wahl, und die Sitzung arbeitet bis dahin in der Betriebsart vom Start weiter. Bei Aus beendet dpcc ein laufendes `dpcc.LspServer.exe`. Siehe [Umschalten](#umschalten) und [Beide Stellen im Optionsdialog](#beide-stellen-im-optionsdialog). |

Die drei Optionsfelder und ihr Text auf der Seite:

| Optionsfeld | Text darunter |
|---|---|
| „Aus – Delphi arbeitet ohne dpcc“ | „Delphi nutzt seinen eigenen Code-Insight-Anbieter (DelphiLSP); dpcc zeigt keine Fenster und leitet nichts um.“ |
| „Plugin – Code Insight von dpcc im Editor“ | „dpcc zeigt im Editor eigene Liste, Tooltip und Parameter-Hint. In Delphi 13 wird dpcc dafür Code-Insight-Anbieter; der Wechsel wirkt mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE (Editor › Sprache, Sprache Delphi) im selben Dialog mitgegangen ist, sonst nach dem Neustart. In Delphi 12 bleibt DelphiLSP Anbieter (Error Insight, Strg+Klick) und dpcc arbeitet daneben.“ |
| „Server – dpcc.LspServer.exe an Stelle von DelphiLSP (Vorgabe)“ | „Delphi bleibt im LSP-Betrieb und zeigt seine eigenen Fenster; die Antworten liefert dpcc.LspServer.exe statt DelphiLSP.exe. Error Insight bleibt leer. dpcc schaltet in den Code-Insight-Optionen der IDE Programmierhilfe, Automatisch aufrufen, Code-Parameter und die drei Kurzhinweise ein und stellt sie beim Verlassen von Server zurück; die IDE liest sie erst beim nächsten Start. In Delphi 12 gilt jeder Wechsel nach dem Neustart, in Delphi 13 der zwischen Aus und Server beim nächsten Öffnen einer Projektgruppe.“ |

Unter den drei Optionsfeldern steht ein Satz, **wer gerade antwortet**. Er ist gemessen, nicht aus der Registry
gelesen: aus der Umleitung (eingebaut, Zahl der Umleitungen), den Prozessen (`dpcc.LspServer.exe` bzw. das originale
`DelphiLSP.exe`, je mit Lebenszeichen) und dem Stand des eingebauten Servers. Der Satz nennt immer die gewählte
Betriebsart, wer antwortet und, wenn das abweicht, ab wann die Wahl gilt. Er wird beim Öffnen der Seite gemessen;
„Jetzt prüfen“ misst neu. Die Messung wartet auf nichts und sucht keine Dateien.

| Lage | Satz |
|---|---|
| Server, `dpcc.LspServer.exe` läuft | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234).“ |
| Server, noch kein Projekt offen | „Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.“ |
| Server, `dpcc.LspServer.exe` hat sich beendet | „Server gewählt; es antwortet niemand mehr, weil dpcc.LspServer.exe (PID 1234) beendet ist; er startet wieder, wenn die Projektgruppe neu geöffnet wird.“ |
| Server, `dpcc.LspServer.exe` fehlt | „Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet DelphiLSP von Embarcadero.“ |
| Plugin in Delphi 12 | „Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero).“ |
| Plugin, noch keine Quelltextdatei im Editor angezeigt | „Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald eine Quelltextdatei im Editor angezeigt wird.“ |
| Delphi 12, Wechsel steht aus | „Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234), die Wahl gilt nach dem Neustart von Delphi 12.“ |
| Delphi 13, alter Server der IDE läuft noch | „Server gewählt; es antwortet noch DelphiLSP von Embarcadero, bis die Projektgruppe neu geöffnet wird.“ |
| Aus | „Aus gewählt; es antwortet DelphiLSP von Embarcadero.“ |

Derselbe Satz steht im Reiter **dpcc** des Meldungsfensters: einmal nach dem Start von Delphi und danach nur, wenn er
sich ändert (etwa beim ersten Projekt, wenn `dpcc.LspServer.exe` endet oder nach OK). Siehe
[Umschalten](#umschalten). Die Messung sieht nur, was seit dem Laden des Plugins gestartet wurde.

- **Aus** (früher „Hauptschalter aus“): Delphi arbeitet mit seinem eigenen Code-Insight-Anbieter (DelphiLSP,
  `Insight Manager` = `Borland.CodeInsight.LSP.Pascal`). dpcc zeigt keine Fenster und leitet nichts um.
- **Plugin** (früher „Hauptschalter an“; Vorgabe nur, wenn `dpcc.LspServer.exe` fehlt): dpcc zeigt mit eingebautem
  Server eigene Liste, eigenen Tooltip und Parameter-Hint. In Delphi 13 ist dpcc dafür der Code-Insight-Anbieter
  (`dpcc.CodeInsight`). In Delphi 12 bleibt DelphiLSP der Anbieter, und dpcc arbeitet daneben (siehe
  [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12)).
- **Server** (Vorgabe nach der Installation): Die IDE bleibt im LSP-Betrieb (Anbieter DelphiLSP). Startet sie
  `DelphiLSP.exe`, startet das Plugin an dessen Stelle `dpcc.LspServer.exe`. Eingebauter Server und Fenster von dpcc
  sind aus. Siehe [Betriebsart Server](#betriebsart-server).

### Betriebsart Plugin in Delphi 12

In Delphi 12 bleibt der Code-Insight-Manager der IDE auch in der Betriebsart Plugin DelphiLSP (`Insight Manager` =
`Borland.CodeInsight.LSP.Pascal`), und das originale `DelphiLSP.exe` läuft. Mit jedem anderen Manager läuft in
Delphi 12 ein Parser der IDE, der abstürzen kann (siehe
[Fehlersuche](troubleshooting.md#delphi-12-absturz-beim-anzeigen-einer-unit-mit-gleitkommazahl)), und ein
Managerwechsel mit OK stellt dort nur halb um (siehe [Beide Stellen im Optionsdialog](#beide-stellen-im-optionsdialog)).
dpcc zeigt seine Fenster daneben, aus dem eingebauten Server.

| Betriebsart Plugin | Delphi 12 | Delphi 13 |
|---|---|---|
| Code-Insight-Manager der IDE | DelphiLSP; `DelphiLSP.exe` läuft | dpcc (`dpcc.CodeInsight`) |
| Liste, Doku neben der Liste, Tooltip, Parameter-Hint | dpcc | dpcc |
| Fehlermarkierung (Error Insight) | DelphiLSP | fehlt |
| Strg+Klick, „Deklaration suchen“ (Alt+↑) | DelphiLSP | dpcc |
| Öffnen nach „.“ | eigener Auslöser von dpcc, nur im Code (nicht in Kommentar oder Zeichenkette); „Nach dem Punkt automatisch öffnen“ gilt | die IDE ruft dpcc |
| Parameter-Hint bei „(“ und „,“ | eigener Auslöser von dpcc, nur im Code | die IDE ruft dpcc |
| Übrige Auslöser der IDE („[“, „<“ in XMLDoc, „;“ hinter einem übernommenen Konstruktor, „'“ in `FieldByName(`), Öffnen nach der Tipp-Verzögerung der IDE | gibt es nicht; Strg+Leertaste öffnet die Liste | wie bisher |
| Strg+Leertaste, Strg+Umschalt+Leertaste, Alt+Eingabe | eigene Tastenbindung von dpcc | eigene Tastenbindung von dpcc |
| Zweites Strg+Leertaste nach leerer Liste von dpcc | Liste der IDE (DelphiLSP) | keine Liste der IDE, es fragt wieder dpcc |
| Optionen der IDE, die dpcc stellt | im Satz von DelphiLSP, ohne den Anbieter (siehe [Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin)) | an den Orten der Betriebsart Plugin, dazu den Anbieter |
| Wechsel auf Plugin | nach dem Neustart von Delphi 12, wie jeder Wechsel der Betriebsart dort: OK speichert nur die Wahl und stellt die Optionen der IDE für den nächsten Start; bis dahin arbeitet die Sitzung in der Betriebsart vom Start weiter (siehe [Umschalten](#umschalten)) | mit OK sofort, wenn das Feld „Code Insight-Manager“ mitging, sonst nach dem Neustart |

- **Altbestand**: Stand Delphi 12 bisher auf Plugin mit `dpcc.CodeInsight` als Manager, stellt dpcc den Manager beim
  nächsten Start auf DelphiLSP zurück. Das wirkt nach einem weiteren Neustart von Delphi 12; bis dahin ist dpcc
  noch der Manager. Das Meldungsfenster sagt es einmal: „Betriebsart Plugin unter Delphi 12: dpcc hat den
  Code-Insight-Anbieter der IDE wieder auf DelphiLSP gestellt; wirkt nach dem Neustart von Delphi 12. Liste, Tooltip
  und Parameter-Hint zeigt dpcc weiter selbst.“
- **dpcc im Dialog der IDE gewählt** (Editor › Sprache › Code Insight, Feld „Code Insight-Manager“): gilt als Wunsch
  „Betriebsart Plugin“, wie jeder Wechsel der Betriebsart erst nach dem Neustart von Delphi 12. dpcc stellt den
  Manager in der Registry wieder auf DelphiLSP, wirksam nach dem Neustart. DelphiLSP dort zu wählen, während Plugin
  gilt, ändert nichts. Ein anderer Manager gilt beim nächsten Start als Aus.
- Der Abschnitt [IDE](#ide) der Seite zeigt „Betriebsart Plugin (Delphi 12): Der Code-Insight-Anbieter der IDE
  bleibt DelphiLSP (…); Liste, Tooltip und Parameter-Hint zeigt dpcc daneben selbst.“ Steht dort noch dpcc als
  Anbieter, nennt die Prüfung den Grund „Delphi 12: In der Betriebsart Plugin bleibt DelphiLSP der
  Code-Insight-Anbieter; dpcc stellt ihn wieder auf DelphiLSP (wirkt nach dem Neustart von Delphi 12).“
- Delphi 13 ist davon unberührt.

### Betriebsart Server

- Liste, Hint, Tooltip beim Verweilen, Strukturansicht und Strg+Klick sind die der IDE; die Antworten kommen von
  `dpcc.LspServer.exe`. Liste, Tooltip und Parameter-Hint von dpcc erscheinen nicht, Strg+Leertaste und
  Strg+Umschalt+Leertaste gehen an die IDE.
- Die Fehlermarkierung der IDE (Error Insight) bleibt leer: `dpcc.LspServer.exe` liefert keine Code-Diagnosen. dpcc
  setzt `ErrorInsightLevel` nicht.
- Ohne vier Code-Insight-Optionen der IDE fragt die IDE den Server nicht: Programmierhilfe, Automatisch aufrufen,
  Code-Parameter und Kurzhinweis Symbol-Insight. Ohne die Kurzhinweise Hilfe-Insight und Ausdrucksauswertung zeigt
  sie beim Verweilen keine Symbolbeschreibung und beim Debuggen keinen Wert. dpcc schaltet alle sechs in der
  Betriebsart Server selbst ein und stellt sie beim Wechsel nach Aus wieder auf die Werte davor (siehe
  [Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server)). Im Code-Insight-Dialog der IDE muss
  für den Server nichts abgeschaltet werden. Die IDE liest die Optionen erst beim nächsten Start von Delphi.
- Umgeleitet wird aus dem Plugin heraus (Hook auf `CreateProcessW` im Modul `IDELSP290.bpl` bzw. `IDELSP370.bpl`).
  Im Delphi-Programmordner ändert dpcc nichts, Administratorrechte braucht es nicht. Einzelheiten, Orte der EXE und
  Protokollzeilen: [LSP-Server](lsp-server.md#betriebsart-server).
- „Server“ ist nur wählbar, wenn dpcc die EXE findet. Sonst ist das Feld grau, darunter steht „Nicht wählbar:
  dpcc.LspServer.exe ist nicht installiert (im Setup die Komponente „LSP-Server“ wählen).“ Ist Server schon gewählt,
  bleibt es gewählt; der Start fällt dann auf das originale DelphiLSP zurück. Der Hint am Feld nennt den gefundenen
  Ort der EXE („Programm: …“).
- Nicht unterstützt: die 64-Bit-IDE von Delphi 13 (`bin64\bds.exe`). Das Plugin ist 32 Bit.

## Vervollständigung

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Nach dem Punkt automatisch öffnen | `OpenAfterDot` | – | an; Startwert einmal aus der IDE (siehe [Nach dem Update](#nach-dem-update)) | Nach „.“ öffnet die Liste von selbst. Aus: dpcc meldet der IDE nach „.“ keine Code Insight (`GetCodeInsightType('.')` liefert „keine“), es öffnet sich keine Liste; Strg+Leertaste öffnet sie weiter, die übrigen Auslöser („(“, „[“, „<“ in XMLDoc, „;“ hinter einem Konstruktor) bleiben. Wirkt nach OK sofort, ohne Neustart. Unter Delphi 13 öffnet die IDE nach „.“ zudem nur, wenn im Satz von dpcc Programmierhilfe und Automatisch aufrufen an sind; beide stellt dpcc in der Betriebsart Plugin selbst ein (siehe [Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin)). In Delphi 12 öffnet dpcc die Liste nach „.“ selbst (nur im Code, siehe [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12)); der Schalter gilt dort genauso. Tritt an die Stelle von „Automatisch aufrufen“ im Dialog der IDE (siehe [Code Insight der IDE](#code-insight-der-ide)). Gesperrt außerhalb der Betriebsart Plugin. |
| Beim Tippen öffnen ab Zeichen (0 = nie): | `AutoMinChars` | `completion.autoMinChars` | 0 | 0 bis 10; Vorgabe 0 = aus (wie vor dem Öffnen beim Tippen), zum Einschalten z. B. 5 einstellen. Tippt man einen Namen ohne Punkt davor, öffnet die Liste erst, wenn das Wort vor dem Cursor so viele Zeichen hat; darunter fragt dpcc den Server nicht. 0 = Tippen öffnet nie. Strg+Leertaste öffnet bei jeder Länge; nach „.“ und bei den übrigen Auslösern ändert sich nichts. Damit die IDE beim Tippen nicht zusätzlich ihre eigene Liste öffnet, stellt dpcc in der Betriebsart Plugin `Auto Invoke Delay` = -1 (siehe [unten](#was-dpcc-an-der-ide-umstellt)). Siehe [Bedienung](usage.md#öffnen-beim-tippen). |
| Beim Tippen zeigen: | `CompletionListMode` | `completion.listMode` | Nur Treffer | „Nur Treffer“ (`filter`), „Alle Einträge, Treffer oben“ (`all`), „Treffer, darunter gedämpft der Rest“ (`rest`, unter der Überschrift „Weitere Einträge“). Gilt für Mitgliederlisten nach „.“ (fest eingestellt). |
| Sichtbare Zeilen der Liste: | `VisibleRows` | `completion.visibleRows` | 9 | 5 bis 20 Zeilen. |
| Breite automatisch | `ListWidth` | `completion.listWidth` | an (`ListWidth` = 0) | Steht in derselben Zeile wie „Sichtbare Zeilen der Liste“. An: Die Liste wächst mit dem breitesten Eintrag. Aus: die zuletzt gezogene Breite (240 bis 720). Ziehen am rechten Rand der Liste setzt die Breite ebenfalls. |
| Doku zum gewählten Eintrag neben der Liste zeigen | `CompletionDocs` | `completion.docs` | an | Neben der Liste steht zum gewählten Eintrag, was die Zeile nicht schon zeigt: volle Deklaration, Hinweis bei deprecated, Zusammenfassung aus XMLDoc bzw. Kommentar, Überladungen. Ohne solchen Inhalt bleibt der Bereich weg. Erscheint etwa 250 ms nach dem Markieren, lädt im Hintergrund, nimmt nie den Fokus. Siehe [Bedienung](usage.md#doku-zum-gewählten-eintrag). Wirkt nach OK sofort, ohne Neustart. Gesperrt außerhalb der Betriebsart Plugin. Die Werte `PanelWidth` und `PanelCollapsed` des früheren Detailpanels liest dpcc nicht. |
| Reservierte Wörter in der Liste zeigen | – | `completion.keywords` | an; Startwert einmal aus der IDE (siehe [Nach dem Update](#nach-dem-update)) | Schlüsselwörter wie `begin`, `if` oder `procedure` in der Liste, passend zur Stelle, nie nach „.“; im Plugin erst ab einem getippten Zeichen. Aus: Der Server lässt sie weg. Liegt in `%APPDATA%\dpcc\settings.json` unter dem Schlüssel, den der Server liest; ein dort schon gesetzter Wert gilt und erscheint auf der Seite. Wirkt nach OK ohne Neustart ab der nächsten Liste: Der Server liest die Datei neu, sobald sie sich ändert. Im Plugin tritt die Option an die Stelle von „Reservierte Wörter anzeigen“ im Dialog der IDE. Weil `dpcc.LspServer.exe` dieselbe Datei liest, gilt der Wert auch in der Betriebsart Server. Dort liefert der Server Schlüsselwörter nur, wenn beides an ist: diese Option und „Reservierte Wörter anzeigen“ (`Show Reserved Words`) im Code-Insight-Dialog der IDE (die IDE meldet sie als `enableKeyWordCompletion`); ist eins von beiden aus, kommen keine. Dort kommen sie auch ohne getipptes Zeichen. Bedienbar in den Betriebsarten Plugin und Server, gesperrt in Aus; OK im Server-Betrieb schreibt den Wert in `settings.json`. |
| Code-Vorlagen der IDE in der Liste zeigen | `IdeTemplates` | – | an | Die Code-Vorlagen der IDE (Live Templates wie `for`, `try..finally`, `case`, samt eigener) erscheinen als Einträge der Liste (Art „Vorlage“), nur ab einem getippten Zeichen und nur an passender Stelle, nie nach „.“. Vorlagen ohne Kontextangabe bietet dpcc nicht an. Übernehmen setzt die Vorlage über die IDE ein, mit ihren Punkten und Skripten. Die Vorlagen-Optionen im Code-Insight-Dialog der IDE ändert dpcc nicht (siehe [Code Insight der IDE](#code-insight-der-ide)). Siehe [Bedienung](usage.md#code-vorlagen-der-ide). Wirkt nach OK sofort, ohne Neustart. Nur Betriebsart Plugin, sonst gesperrt; im Server-Betrieb bleiben Vorlagen Sache der IDE. |
| Häufig und zuletzt gewählte Einträge nach oben | `Learning` | `completion.learning` | an | Lernende Gewichtung: Übernommene Einträge bekommen einen Zuschlag in der Rangfolge. Ab 5 Übernahmen gilt ein Eintrag als „häufig“. Gespeichert in `%APPDATA%\dpcc\usage.json`, höchstens 5.000 Einträge. |
| Knopf „Verlauf zurücksetzen“ | – | – | – | Steht rechts neben „Häufig und zuletzt gewählte Einträge nach oben“. Leert die lernende Gewichtung sofort; danach bleibt der Knopf grau, bis der Dialog schließt. |
| Befehl „Anweisung vervollständigen“ (Alt+Eingabe) | `StatementCommand` | – | an | Alt+Eingabe im Editor ergänzt die Anweisung an der Schreibmarke und setzt die Schreibmarke in die nächste Zeile, als ein Rückgängig-Schritt (siehe [Bedienung](usage.md#anweisung-vervollständigen)). Aus: Alt+Eingabe bleibt bei der IDE. Ändert keine Einstellung der IDE. Wirkt nach OK ohne Neustart. Bedienbar in den Betriebsarten Plugin und Server, gesperrt in Aus. |

## Beim Übernehmen

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Klammern bei Methoden ergänzen | `AutoParentheses` | `completion.autoParentheses` | an | Ergänzt beim Übernehmen einer Routine mit Parametern die Klammern und öffnet die Parameterhilfe; ein direkt davor getipptes „)“ überspringt die automatische. |
| Argumente beim Übernehmen vorbelegen | `ArgumentPlaceholders` | – | aus | Steht eingerückt unter „Klammern bei Methoden ergänzen“. Übernimmt man eine Routine mit Parametern, setzt dpcc zwischen die Klammern je Parameter einen Platzhalter, vorbelegt mit einer passenden lokalen Variablen, sonst mit dem Parameternamen; Tab springt zum nächsten. Nur bei Routinen ohne Überladungen; Parameter mit Vorgabewert bleiben weg. Wirkt nach OK ohne Neustart. Nur Betriebsart Plugin, sonst gesperrt; gesperrt auch, solange „Klammern bei Methoden ergänzen“ aus ist. |
| Übernehmen mit „(“, „;“ und „.“ | `CommitCharacters` | `completion.commitCharacters` | an | Commit-Zeichen: Trifft der gewählte Eintrag eindeutig, übernimmt eines dieser Zeichen ihn; das Zeichen bleibt stehen. Sonst bleibt nur das Zeichen, und die Liste schließt. |
| Unit automatisch in uses eintragen | – (früher `AutoUses`) | `completion.autoUses` | an | Bei Einträgen, die rechts „+“ und den Namen einer Unit zeigen (etwa „+ System.SysUtils“), trägt dpcc diese Unit beim Übernehmen in `uses` ein, im Plugin im selben Undo-Schritt. Aus: Im Plugin bleiben diese Einträge, eingefügt wird nur der Name. Gilt auch in der Betriebsart Server: Dort bietet `dpcc.LspServer.exe` Symbole aus nicht eingebundenen Units an (die Angaben hinter dem Namen enden auf „+ Unit“) und schickt den `uses`-Eintrag als zweite Änderung mit (ein eigener Rückgängig-Schritt: bis zum Stand vor dem Übernehmen drei Schritte, wenn ein Wortanfang getippt war, sonst zwei; siehe [Bedienung](usage.md#unit-in-uses-im-server-betrieb)); aus, fehlen solche Einträge dort ganz, weil die IDE sonst nur den Namen einfügte. Liegt in `%APPDATA%\dpcc\settings.json` unter dem Schlüssel, den der Server liest; ein dort schon gesetzter Wert gilt und erscheint auf der Seite. Wirkt nach OK ohne Neustart ab der nächsten Liste. Bedienbar in den Betriebsarten Plugin und Server, gesperrt in Aus; OK im Server-Betrieb schreibt den Wert in `settings.json`. |

## Parameter-Hint und Tooltip

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Parameter-Hint bei „(“ und „,“ | `ParameterHints` | `completion.parameterHints` | an | Aus: keine Parameterhilfe von dpcc, auch nicht über Strg+Umschalt+Leertaste oder nach dem Übernehmen mit Klammern. Das automatische Öffnen bei „(“ und „,“ erreicht dpcc in Delphi 13 nur, wenn die IDE dpcc als Anbieter aufruft (siehe [Bedienung](usage.md#zusammenspiel-mit-delphilsp)); in Delphi 12 erkennt dpcc „(“ und „,“ im Code selbst. |
| Eigener Tooltip beim Verweilen über Bezeichnern | `HoverTooltip` | `editor.hoverTooltip` | an | Tooltip von dpcc. Solange er an ist, schaltet dpcc in der Betriebsart Plugin Help Insight und den Kurzhinweis Symbol-Insight der IDE ab (`Help Insight`, `Declaration Information`) und verbirgt ein trotzdem erscheinendes Fenster von Help Insight sofort, ohne Neustart. Gesperrt außerhalb der Betriebsart Plugin. |
| Werte beim Debuggen zeigen (schaltet den Wert-Tooltip der IDE ab) | `DebugHoverValues` | `debug.hoverValues` | an | Steht eingerückt unter dem Tooltip. Bei angehaltenem Programm steht der Wert des Ausdrucks oben im Tooltip; dpcc schaltet dann die Ausdrucksauswertung im Kurzhinweis der IDE ab (`ToolTip Watches`). Wer den Wert-Tooltip der IDE will, schaltet diese Option aus. Gesperrt, solange „Eigener Tooltip …“ aus ist. |
| Darstellung der Popups: | `PopupLook` | `editor.popupLook` | Dezent | „Intensiv“ (`intense`), „Dezent“ (`subtle`), „Unscheinbar“ (`plain`). Bestimmt, wie stark die Fenster von dpcc färben: Vervollständigungsliste, Tooltip und Parameter-Hint, dazu die Platzhalter-Markierungen im Editor. Was jede Stufe ändert, steht unter [Darstellung der Popups](#darstellung-der-popups). Gilt nach OK ab dem nächsten Öffnen eines Fensters. Ein unbekannter Wert in der Registry gilt als Dezent. Gesperrt außerhalb der Betriebsart Plugin. |

### Darstellung der Popups

| Stufe | Wirkung |
|---|---|
| Intensiv | Markierte Flächen – die gewählte Zeile der Liste, die Kopfzeile des Tooltips und die gewählte Überladung im Parameter-Hint – sehen aus wie in Dezent und bekommen zusätzlich einen dicken Balken in der Akzentfarbe: im Tooltip ganz oben am Fenster, in der Liste links vor der Zeile, im Parameter-Hint am linken Rand. Außerhalb der markierten Flächen zeigt die Art-Spalte eine Farbe je Art-Gruppe, die Marken rechts sind farbig (auch „+ Unit“ für eine fehlende Unit), Typ- und Parameternamen stehen in eigener Farbe, der aktive Parameter liegt auf einer Akzentfläche. |
| Dezent (Vorgabe) | Dieselben Elemente abgeschwächt: schwache Akzentfläche für gewählte Zeile und Kopfzeile, Typ- und Parameternamen in abgeschwächter Farbe. Die Art-Spalte ist gedämpft, farbig sind nur Warnungen und Fehler. |
| Unscheinbar | Fast ohne Farbe: gewählte Zeile und Kopfzeile auf hellgrauer Fläche, Typ- und Parameternamen in Textfarbe, Schlüsselwörter in Signaturen nur fett. Fehler bleiben rot. |

Fehlerzeilen stehen in allen drei Stufen in der Fehlerfarbe. Nicht betroffen sind die Fenster der IDE selbst: der
Symbolhinweis der IDE (wenn der eigene Tooltip aus ist), die Code-Insight-Liste der IDE und das Meldungsfenster. Dort
bestimmt die IDE die Farben.

## Index

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Zusätzliche Quellordner (mit „;“ getrennt, samt Unterordnern): | – | `index.extraSourceFolders` | leer | Ordner mit dem Quelltext von Bibliotheken, die sonst nur als `.dcu` vorliegen (DUnitX, DUnit, FireDAC, Komponenten). Unterordner zählen mit (ohne `.git`, `__history`, `__recovery`); `$(Name)` und `%Name%` werden aufgelöst. Ihre Units schlägt „+ Unit“ vor, geladen werden sie bei Bedarf; sie haben einen eigenen Cache. Liegt in `%APPDATA%\dpcc\settings.json` (in der Datei auch als Liste), nicht in der Registry; der Server baut den Index ohne Neustart um. Ersetzt den früheren Schalter `index.officeAndWinRt`: Office-Typbibliotheken und WinRT stehen immer im Katalog. Gesperrt außerhalb der Betriebsart Plugin. Siehe [Index und Cache](index-cache.md#zusätzliche-quellordner). |
| Knopf „Index neu aufbauen“ | – | – | – | Fragt nach, löscht alle Index-Caches und baut den Index neu auf. Hängt nicht an der Betriebsart. Siehe [Index und Cache](index-cache.md#index-neu-aufbauen). |

## IDE

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Knopf „Jetzt prüfen“ | – | – | – | Rechts daneben stehen die Statuszeilen: Betriebsart und Anbieter, ob ein Wechsel noch auf den Neustart von Delphi wartet (verglichen mit dem Anbieter, mit dem die laufende IDE arbeitet), was dpcc an der IDE gesetzt hat und das Ergebnis der Prüfung (etwa „1 Abweichung: Auto Code Completions“). Die Zeile wächst mit dem Text; in der Schrift des Dialogs, grau. Steht in Delphi 12 ein Wechsel der Betriebsart aus, sagt die erste Statuszeile das („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Plugin.“), statt die gewählte Betriebsart als schon wirksam zu beschreiben. Beim Öffnen der Seite gelesen, der Knopf liest neu und misst auch den Satz unter der [Betriebsart](#betriebsart) neu. Liest nur, ändert nichts; hängt nicht an der Betriebsart. Siehe [Was dpcc an der IDE umstellt](#was-dpcc-an-der-ide-umstellt). |
| Ablauf protokollieren (Log) | `Diagnose` | – | aus | Schreibt für jede Aktion (Strg+Klick bzw. „Deklaration suchen“, Vervollständigung, Hover, Parameterhilfe) jeden Schritt vom Aufruf der IDE bis zum Ergebnis ins Diagnoseprotokoll neben der Plugin-BPL. Ohne Quelltext außer dem Wort an der Stelle. Derselbe DWORD wie das frühere `Diagnose` = 1 von Hand: Ein so gesetzter Wert erscheint angehakt. Wirkt nach OK sofort, ohne Neustart; das Meldungsfenster nennt dann die Datei, der Hint am Schalter ebenso. Hängt nicht an der Betriebsart. Siehe [Fehlersuche](troubleshooting.md#ablaufprotokoll). |

## Fest eingestellte Werte

Diese Optionen stehen nicht mehr auf der Seite. Sie gelten fest mit ihrer bisherigen Vorgabe:

- **Verzögerung bis zum automatischen Öffnen (etwa nach „.“): 150 ms** (`OpenDelayMs`, `completion.openDelayMs`).
  Gilt nur für das automatische Öffnen (nach „.“ und beim Tippen), nicht für Strg+Leertaste. Automatisch öffnet
  dpcc nur in der Betriebsart Plugin; in den Betriebsarten Aus und Server öffnet dpcc keine Liste (siehe
  [Bedienung](usage.md#zusammenspiel-mit-delphilsp)).
- **Favoriten anheften mit Strg+D: an** (`Favorites`, `completion.favorites`). Strg+D in der offenen Liste heftet an
  bzw. löst; die Favoriten liegen weiter in `%APPDATA%\dpcc\favorites.json`. Siehe
  [Bedienung](usage.md#favoriten).
- **Geerbte Member nachrangig und nach Klasse gruppiert: an** (`GroupInherited`, `completion.groupInherited`). Ohne
  getippten Anfang: eigene Member zuerst, dann je Vorfahr eine Gruppe „Geerbt von …“. Mit Anfang steht bei gleicher
  Güte der eigene Member vor dem geerbten.
- **Zweig varianter Record-Felder zeigen: an** (`CompletionVariantBranch`, `completion.variantBranch`). Bei Feldern
  im varianten Teil eines Records (`case … of`) steht die Marke „Zweig 0“, „Zweig 1“ usw.
- **Listenmodus gilt für: Mitgliederlisten nach „.“** (`CompletionListScope`, `completion.listMode.scope` =
  `members`). „Beim Tippen zeigen“ wirkt nur dort.
- **Vorschau des gewählten Eintrags im Editor: entfallen** (früher `Preview`, `completion.preview`, zuletzt fest
  aus). Seit dem Aufräumen der Einstellungen gibt es auch den Code dafür nicht mehr.
- **Schreibweise beim Übernehmen korrigieren (showmessage → ShowMessage): an** (`FixCase`, `completion.fixCase`).
  Ersetzt das getippte Wort durch die Schreibweise der Deklaration.
- **Platzhalter von Format im Parameter-Hint zuordnen und einfärben: an** (`FormatPlaceholders`,
  `completion.formatPlaceholders`). Zeile zum Platzhalter am Cursor, Warnungen, gleiche Farbe für Platzhalter und
  Argument; nur, solange „Parameter-Hint bei „(“ und „,““ an ist.
- **XMLDoc: höchstens Zeilen ohne Scrollen: 0 = Bildschirm** (`XmlDocMaxLines`, `hints.xmlDocMaxLines`). 0 bis 50.
  Mehr Zeilen scrollen im Tooltip mit dem Mausrad. 0: begrenzt nur der Platz auf dem Bildschirm. Nicht mehr auf der
  Seite, aber weiter über `hints.xmlDocMaxLines` in `%APPDATA%\dpcc\settings.json` einstellbar; der Server liest die
  Datei selbst.

## Nach dem Update

- Die frühere Aufteilung in **Allgemein**, **Vervollständigung**, **Einfügen** und **Hints** gibt es nicht mehr,
  ebenso Baum, Suchfeld, die Zeile „Filter:“, die Markierung geänderter Werte mit „Auf Standard zurücksetzen“ per
  Rechtsklick, die Liste „Angeheftete Favoriten“, den Knopf „Breiten zurücksetzen“ und den Schalter „Experimentelle
  Funktionen erlauben“ (der Schlüssel `experimental.enabled` in `settings.json` wirkt weiter).
- „XMLDoc beim Öffnen“ (`hints.xmlDocExpand`, davor `hints.xmlDocFull`) ist entfallen: Der Tooltip zeigt die XMLDoc
  immer aufgeklappt. Ein alter Wert in `settings.json` bleibt stehen und wird ohne Meldung übergangen; dpcc schreibt
  den Schlüssel nicht mehr.
- Wer eine der jetzt [fest eingestellten](#fest-eingestellte-werte) Optionen geändert hatte, verliert die Abweichung
  ohne Meldung. Die alten Werte unter `HKCU\Software\dpcc\IdePlugin` bleiben liegen und werden nicht mehr beachtet.
- Der Hauptschalter „Code Insight von dpcc“ ist der [Betriebsart](#betriebsart) gewichen: an entspricht Plugin, aus
  entspricht Aus; neu ist Server. Die Betriebsart gilt je Delphi-Version; den früheren Wert `Enabled` überführt dpcc
  beim ersten Start (siehe [Ablage](#ablage)).
- OK speichert nur noch die Werte der Seite: die Betriebsart der laufenden Delphi-Version und zwölf Optionen in der
  Registry,
  `index.extraSourceFolders` in `settings.json`. Früher schrieb jedes OK rund 600 Registry-Werte (auch versteckte
  Einstellungen früherer Reiter, Tasten, Modul-Schalter und experimentelle Schalter) und dazu Server-Schlüssel in
  `settings.json`: `slashCommands.enabled`, `codeLens.metrics`, `metrics`, `experimental.enabled`, `compiler.onSave`,
  `architecture.*`, `query.enabled`, `ruleChecks.enabled`, `hotspots.*`, `references.*`, `navigation.*`, `tests.*`,
  `issues.*` und `vcs.*`. Alle diese Werte bleiben liegen: dpcc liest die alten Registry-Werte nicht mehr, und der
  Server liest die Schlüssel in `settings.json` weiter, ohne Meldung. Fehlen sie, gelten seine Vorgaben; sie gleichen
  denen, die das Plugin früher geschrieben hat.
- „Werte beim Debuggen zeigen“ hängt nur noch an der eigenen Option (und auf der Seite am eigenen Tooltip). Der
  frühere versteckte Modul-Schalter `debug.enabled` (Registry-Wert `DebugEnabled`) schaltet sie nicht mehr ab.
- Den Einstellungsverlauf `%APPDATA%\dpcc\settings-history.json` schreibt dpcc nicht mehr. Eine vorhandene Datei
  bleibt liegen und kann gelöscht werden.
- Neu im Abschnitt **IDE**: „Ablauf protokollieren (Log)“. Er schaltet dasselbe Diagnoseprotokoll wie der bisher nur
  von Hand gesetzte Registry-Wert `Diagnose` = 1, jetzt ohne Neustart. OK schreibt `Diagnose` seitdem mit; wer den
  Wert von Hand gesetzt hat, sieht das Häkchen gesetzt.
- Neu im Abschnitt **Vervollständigung**: „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste
  zeigen“. Die Felder dazu blendet dpcc im Code-Insight-Dialog der IDE aus (siehe
  [Code Insight der IDE](#code-insight-der-ide)).
- Startwerte der beiden Schalter: einmal beim ersten Start nach dem Update, an dem die Betriebsart Plugin gilt (in
  den Betriebsarten Aus und Server liest und schreibt dpcc dafür nichts), aus dem Satz von DelphiLSP der
  laufenden Version (`HKCU\<Basis>\Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`; mit eigenem
  Profil, `bds -r`, dessen Basisschlüssel).
  - „Nach dem Punkt automatisch öffnen“ = `Auto Code Completions` und `Auto Invoke` (beide an).
  - „Reservierte Wörter in der Liste zeigen“ = `Show Reserved Words`.
  - Ein fehlender Wert gilt als an.
  - Steht für einen der Werte ein Merker `IdeSet <Version> <Schlüssel>\<Wert>`, gilt der gemerkte Wert davor (der des
    Nutzers), nicht der von dpcc geschriebene; ohne Wert davor gilt an.
  - Stand `completion.keywords` schon in `settings.json`, gilt dieser Wert; dpcc liest dafür nichts aus der IDE.
  - Danach liest dpcc die Werte nie wieder aus der IDE. Das halten die Merker `IdeAdopted OpenAfterDot` und
    `IdeAdopted CompletionKeywords` (DWORD 1, je Schalter, für alle Delphi-Versionen) fest. Die Delphi-Version, die
    zuerst in der Betriebsart Plugin startet, liefert also die Startwerte. Die Zeile im Protokoll lautet „Startwerte aus den
    Code-Insight-Optionen der IDE übernommen (einmalig, …): OpenAfterDot = …; CompletionKeywords = …“.
- Funktionen der IDE im Satz von dpcc, nur unter **Delphi 13** und nur in der Betriebsart Plugin: Fehlen in
  `Code Insight\Borland.EditOptions.Pascal` die Werte `Auto-block Completion`, `Block Wrap Style`, `Code Templates`,
  `Auto Complete Templates` oder `Sync Edit Hints`, übernimmt dpcc beim ersten Start einmal den Wert aus dem Satz von
  DelphiLSP.
  - Nur in Lücken: Vorhandene Werte bleiben, ein fehlender Schlüssel wird nicht angelegt.
  - Ohne Merker `IdeSet`: Der Wert gehört danach dem Nutzer, Aus dreht ihn nicht zurück.
  - Erledigt hält der Merker `IdeAdopted 37.0 IdeFeatures` fest, auch wenn nichts fehlte. In der Regel ist der Satz
    voll belegt; dann steht im Protokoll „IDE-Funktionen: im Satz von dpcc nichts zu übernehmen“.
- **Delphi 12**: Dafür schreibt dpcc nichts. In Delphi 12 bleibt DelphiLSP auch in der Betriebsart Plugin der
  Manager (und nennt dpcc als Optionssatz den von DelphiLSP); Blockvervollständigung und Vorlagen folgen dort also
  ohne Übernahme den Werten, die man für DelphiLSP eingestellt hat (siehe
  [Code Insight der IDE](#code-insight-der-ide)). Merker, die frühere Fassungen unter Delphi 12
  für `Code Insight\Borland.EditOptions.Pascal` angelegt haben, räumt dpcc beim nächsten Start auf (Wert zurück bzw.
  gelöscht, wenn es ihn vorher nicht gab; im Protokoll „aufgeräumt (alter Ort)“).
- **Delphi 12, Betriebsart Plugin**: Seit dieser Fassung bleibt der Code-Insight-Manager DelphiLSP (siehe
  [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12)). War bisher `dpcc.CodeInsight` eingetragen,
  stellt dpcc beim nächsten Start auf DelphiLSP zurück (wirkt nach einem weiteren Neustart) und schaltet im Satz von
  DelphiLSP „Automatisch aufrufen“ und „Code-Parameter“ aus. Sein Merker für den Anbieter entfällt.
- **Betriebsart Server, Tooltips der IDE**: Seit dieser Fassung schaltet die Betriebsart Server auch die Kurzhinweise
  Hilfe-Insight (`Help Insight`) und Ausdrucksauswertung (`ToolTip Watches`) ein, mit Merker und Rückweg (siehe
  [Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server)). Standen sie aus früheren Fassungen ohne
  Merker auf `False`, überführt dpcc das beim ersten Start einmal (siehe [Merker und Rückweg](#merker-und-rückweg)).
- `usage.json` liegt seit dieser Fassung nach derselben Regel wie `settings.json` (siehe [Ablage](#ablage)); für
  normale Nutzer ist das derselbe Ort wie bisher, `%APPDATA%\dpcc`.
- „Unit automatisch in uses eintragen“ liegt seit dieser Fassung als `completion.autoUses` in `settings.json` statt
  als Registry-Wert `AutoUses`, weil auch `dpcc.LspServer.exe` sie liest. Einen vorhandenen Registry-Wert überträgt
  dpcc beim ersten Start einmal in die Datei, in jeder Betriebsart und ohne dass man die Seite öffnet (im Protokoll
  „Einstellungen: AutoUses aus der Registry nach settings.json übernommen (completion.autoUses)“). Steht der Schlüssel
  schon in der Datei, gilt er, und dpcc überträgt nichts. Der Registry-Wert bleibt liegen und wird nicht mehr
  geschrieben.
- „Unit automatisch in uses eintragen“ und „Reservierte Wörter in der Liste zeigen“ sind seit dieser Fassung auch in
  der Betriebsart Server bedienbar (bisher dort grau), weil `dpcc.LspServer.exe` beide aus `settings.json` liest
  (ohne Neustart, ab der nächsten Liste); OK schreibt sie dann dorthin. In Aus bleiben sie grau, alle übrigen
  Optionen der Seite bleiben nur in Plugin bedienbar (siehe [Die Seite](#die-seite)).
- „Unvollständige Eigenschaften abschließen“ (`Finish properties`) liegt für alle Anbieter gemeinsam unter
  `<Basis>\Class Completion`; dpcc fasst es nicht an.

## Ablage

| Ort | Inhalt |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | alle Optionen der Seite außer `index.extraSourceFolders`, `completion.keywords` und `completion.autoUses`, darunter `OpenAfterDot` („Nach dem Punkt automatisch öffnen“). Dazu die Merker der einmaligen Übernahme aus der IDE (`IdeAdopted OpenAfterDot`, `IdeAdopted CompletionKeywords`, `IdeAdopted 37.0 IdeFeatures`, DWORD 1; siehe [Nach dem Update](#nach-dem-update)) und der Merker `IdeAdopted <Version> TooltipMarkers` (DWORD 1; siehe [Merker und Rückweg](#merker-und-rückweg)); OK schreibt sie nicht. Schalter und Zahlen als DWORD (Schalter 0/1), Auswahlen als Text (`CompletionListMode`: `filter`, `all`, `rest`; `PopupLook`: `intense`, `subtle`, `plain`; die Betriebsart je Version als `OperatingMode 23.0` bzw. `OperatingMode 37.0`: `off`, `plugin`, `server`). Der frühere Hauptschalter `Enabled` (DWORD, für alle Versionen gemeinsam) wird nur noch gelesen, siehe unten. Dazu die Merker für die IDE-Schalter (unten) und `PathOverrideBackup` von `Tools\IdePath.ps1`. Nur gelesen, nie geschrieben: der Support-Schalter `LogNames` (siehe [Fehlersuche](troubleshooting.md)) und `FpuGuard` (DWORD, Gleitkomma-Schutz in Delphi 12: 1 = an, 0 = aus, fehlt = an; die Umgebungsvariable `DPCC_FPUGUARD` hat Vorrang; siehe [Fehlersuche](troubleshooting.md#gleitkomma-schutz-delphi-12)). `Diagnose` („Ablauf protokollieren (Log)“) gehört seit dieser Fassung zu den Werten der Seite; OK schreibt ihn als 0 oder 1, ein von Hand gesetzter Wert gilt weiter. Alte Werte der fest eingestellten und der entfernten Optionen bleiben liegen, wirken aber nicht; dpcc schreibt sie nicht mehr. |
| `%APPDATA%\dpcc\settings.json` | `index.extraSourceFolders`, `completion.keywords` und `completion.autoUses` (alle von der Seite) und `hints.xmlDocMaxLines` (nur in der Datei einstellbar). Fehlt `completion.keywords` in der Datei, gilt ein Registry-Wert `CompletionKeywords`, sonst an. Fehlt `completion.autoUses`, überträgt dpcc beim Start einen Registry-Wert `AutoUses` einmal in die Datei (siehe [Nach dem Update](#nach-dem-update)); ohne ihn gilt an. Der Server im IDE-Prozess liest die Datei selbst und beobachtet sie. dpcc liest `hints.xmlDocMaxLines` nur und schreibt den Schlüssel nie; fehlt er in der Datei, gilt ein Registry-Wert `XmlDocMaxLines` einer älteren Version, sonst 0. Andere Schlüssel der Datei fasst dpcc nicht an. Ein alter Wert `hints.xmlDocExpand` bzw. `hints.xmlDocFull` bleibt ohne Wirkung. |
| `%APPDATA%\dpcc\settings-history.json` | nur aus älteren Versionen: frühere Stände der Einstellungen. dpcc schreibt und liest die Datei nicht mehr; sie kann gelöscht werden. |
| `%APPDATA%\dpcc\usage.json` | Verlauf der lernenden Gewichtung. Der Ort folgt derselben Regel wie `settings.json` (Umgebungsvariable `APPDATA`); fehlt sie, hält dpcc den Verlauf nur im Speicher. |
| `%APPDATA%\dpcc\favorites.json` | angeheftete Favoriten |

Eine unbrauchbare `usage.json` oder `favorites.json` legt dpcc als `….defekt` daneben und beginnt leer. Eine
gesperrte Datei überschreibt es nicht.

Betriebsart beim ersten Start einer Version:

- Hat die Delphi-Version noch keinen eigenen Wert `OperatingMode <Version>`, gilt das frühere `Enabled`: 0 → Aus,
  jeder andere Wert → Plugin. Fehlt auch `Enabled`, gilt Server (siehe unten). Ein unlesbarer Wert zählt wie ein
  fehlender. Ein gespeichertes `OperatingMode <Version>` gilt unverändert; bestehende Installationen behalten ihren
  Stand.
- Das Ergebnis schreibt dpcc beim ersten Start sofort unter dem Namen der Version. `Enabled` bleibt danach
  unverändert liegen und wird nicht mehr geschrieben.
- Gibt es weder einen eigenen Wert noch `Enabled` (erster Start nach der Installation), gilt Server: dpcc stellt den
  Code-Insight-Anbieter der IDE auf DelphiLSP (`Borland.CodeInsight.LSP.Pascal`), auch wenn ein anderer Anbieter
  eingetragen ist (wie beim Wechsel auf Server mit OK), schaltet die sechs
  [Optionen für den Server](#optionen-in-der-betriebsart-server) ein (mit Merkern wie dort) und leitet den Start von
  `DelphiLSP.exe` auf `dpcc.LspServer.exe` um. Weil die IDE beim ersten Start ohnehin im LSP-Betrieb ist, braucht es
  meist keinen Neustart. Nur wenn dpcc eine der sechs Optionen erst einschalten musste, gilt sie ab dem nächsten Start
  von Delphi; nur dann steht ein Hinweis im Reiter **dpcc** des Meldungsfensters. Im Protokoll: „Betriebsart für
  Delphi <Scope>: kein gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server“ und „IDE-Kontext: erster
  Start ohne gespeicherte Betriebsart, Vorgabe Server“.
- Findet dpcc `dpcc.LspServer.exe` nicht (etwa weil im Setup die Komponente „LSP-Server“ abgewählt war), ist Server
  nicht wählbar, und es gilt wie bisher Plugin: dpcc stellt den Anbieter auf dpcc, das wirkt nach dem Neustart von
  Delphi (in Delphi 12 bleibt der Anbieter DelphiLSP; dpcc stellt nur die Schalter, die ebenfalls nach dem Neustart
  gelten). Im Protokoll: „Betriebsart für Delphi <Scope>: kein gespeicherter Wert und kein früherer Hauptschalter,
  Vorgabe Server nicht wählbar (dpcc.LspServer.exe nicht gefunden), deshalb Plugin“ und „IDE-Kontext: erster Start
  ohne gespeicherte Betriebsart, Vorgabe Plugin“.

Alles auf Vorgabe: die IDE schließen und den Schlüssel `HKCU\Software\dpcc\IdePlugin` sowie `settings.json`
löschen. Vorher die Betriebsart Aus wählen, mit OK bestätigen und Delphi einmal neu starten, damit dpcc den Anbieter
(Delphi 13) und die IDE-Schalter zurückgibt (siehe unten). Beim nächsten Start gilt dann wieder die Vorgabe Server (ohne
`dpcc.LspServer.exe` Plugin), wie oben beschrieben.

## Was dpcc an der IDE umstellt

dpcc läuft je Delphi-Version in einer von drei [Betriebsarten](#betriebsart), die sich ausschließen. Gewählt wird
sie auf der Seite; beim Start von Delphi gleicht dpcc sie mit dem Code-Insight-Anbieter ab, der in den Optionen der
IDE für Delphi gewählt ist (Wert `Insight Manager` unter
`HKCU\<Basis>\Editor\Source Options\Borland.EditOptions.Pascal`). Das gilt für Delphi 12
(`<Basis>` = `Software\Embarcadero\BDS\23.0`) und Delphi 13 (`…\BDS\37.0`) gleich.

| Betriebsart | Anbieter der IDE | dpcc | Was dpcc an der IDE ändert |
|---|---|---|---|
| Aus | DelphiLSP (Vorgabe der IDE) oder ein anderer Anbieter | keine Fenster, keine Umleitung | Es dreht zurück, was es selbst geändert hatte. Die Werte, die DelphiLSP braucht, prüft es nur und schreibt das Ergebnis ins Protokoll. |
| Plugin | Delphi 13: dpcc (`dpcc.CodeInsight`); Delphi 12: DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | eingebauter Server, eigene Liste, Tooltip und Parameter-Hint; in Delphi 12 neben DelphiLSP | Es setzt die Schalter aus der Tabelle [Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin). In Delphi 12 stellt es einen anderen Anbieter auf DelphiLSP zurück, nie auf dpcc. |
| Server | DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | kein eingebauter Server, keine Fenster; der Start von `DelphiLSP.exe` wird auf `dpcc.LspServer.exe` umgeleitet | Es setzt die sechs Optionen aus [Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server) und dreht alles andere zurück wie bei Aus. Den Anbieter stellt es mit OK (und beim ersten Start ohne gespeicherte Betriebsart) auf DelphiLSP. Die Umleitung sitzt im Prozess der IDE, nicht in der Registry. |

Für diese Schalter gibt es keine Open Tools API: Sie stehen in der Registry der IDE und werden beim Start der IDE
gelesen. dpcc liest und schreibt sie dort, versionsneutral über den Basisschlüssel der laufenden IDE.

### Umschalten

> **Stand 04.12.2026:** Die Betriebsart Server bedeutet seitdem: Das Plugin startet `dpcc.LspServer.exe` selbst als
> eigenen Prozess und zeigt dieselben Fenster wie in der Betriebsart Plugin. Für die IDE gilt in Server dasselbe wie
> in Plugin (Delphi 13: Anbieter dpcc und die Schalter der Betriebsart Plugin; Delphi 12: der Anbieter bleibt
> DelphiLSP, dpcc stellt dieselben Optionen im Satz von DelphiLSP). Ein Wechsel zwischen Plugin und Server schreibt
> deshalb nichts an der IDE; in Delphi 13 gilt er mit OK sofort, in Delphi 12 nach dem Neustart. Aus stellt wie
> bisher die Werte von vor dpcc wieder her. Die Umleitung von `DelphiLSP.exe` und die sechs „Optionen für den
> Server“ gibt es nicht mehr. Was die folgenden Punkte und die Abschnitte [Betriebsart Server](#betriebsart-server)
> und [Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server) dazu sagen, ist überholt und wird
> überarbeitet.

- **Plugin** mit OK: dpcc stellt den Anbieter der IDE auf dpcc (`Insight Manager` = `dpcc.CodeInsight`) und setzt
  die Schalter. Der vorige Anbieter bleibt gemerkt. In Delphi 12 setzt es nur die Schalter; der Anbieter bleibt
  DelphiLSP (ein anderer geht ohne Merker auf DelphiLSP).
- **Aus** mit OK, während Plugin galt: dpcc stellt den Anbieter zurück (auf den gemerkten, sonst auf DelphiLSP) und
  dreht seine übrigen Änderungen zurück. In Delphi 12 ist der Anbieter schon DelphiLSP; zurück gehen nur die
  Schalter.
- **Server** mit OK: dpcc stellt den Anbieter in jedem Fall auf DelphiLSP (auch aus einem anderen Anbieter, nicht auf
  den gemerkten Wert), schaltet die sechs [Optionen für den Server](#optionen-in-der-betriebsart-server) ein und dreht
  seine übrigen Code-Insight-Schalter zurück wie bei Aus.
- **Zwischen Plugin und Server**: Eine Option, die beide Betriebsarten gleich wollen (in Delphi 13 Programmierhilfe,
  Automatisch aufrufen, Code-Parameter), bleibt stehen; dpcc stellt sie nicht kurz zurück und wieder vor, und ihr Merker behält
  den Wert von vor dem ersten Eingriff. Symbol-Insight, Help Insight und Ausdrucksauswertung schaltet Plugin
  aus (mit eigenem Tooltip) und Server ein; ihr Merker bleibt dabei stehen. Was nur Plugin stellt (Verzögerung beim
  Tippen, `AutoInvokeCompletionOnParameterInsight`, Anbieter), geht beim Wechsel auf Server zurück auf den Wert
  davor. In Delphi 12 schaltet Plugin dazu „Automatisch aufrufen“
  und „Code-Parameter“ aus und Server ein, und Programmierhilfe stellt nur Server (siehe
  [Orte der Schlüssel je Version](#orte-der-schlüssel-je-version)).
- Von oder zu **Plugin** wechselt in Delphi 13 der Anbieter. Das wirkt mit OK sofort, wenn das Feld
  „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist (siehe [Beide Stellen im
  Optionsdialog](#beide-stellen-im-optionsdialog)), sonst nach dem Neustart von Delphi: wenn die Code-Insight-Seite
  der IDE im selben Dialog nicht mit der Sprache Delphi angezeigt wurde.
- In **Delphi 12** gilt jeder Wechsel der Betriebsart erst nach dem Neustart von Delphi 12: Die IDE liest ihre
  Code-Insight-Optionen nur beim Start und startet ihren Sprachserver nur je Projektgruppe. OK speichert die Wahl und
  schreibt die Registry für den nächsten Start; die Sitzung arbeitet bis dahin in der Betriebsart weiter, mit der sie
  begann (Fenster von dpcc, eingebauter Server und Umleitung bleiben, wie sie sind). Der Reiter **dpcc** sagt es mit
  einer Zeile („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der
  Betriebsart Plugin.“); wählt man wieder die Betriebsart vom Start, steht dort, dass kein Wechsel mehr aussteht.
  Der Anbieter wechselt in Delphi 12 nie (immer DelphiLSP).
- **Wer gerade antwortet**, steht als gemessener Satz im Reiter **dpcc** und auf der Seite unter der
  [Betriebsart](#betriebsart): einmal nach dem Start von Delphi (in der Betriebsart Server zunächst der Zwischenstand
  „… es antwortet noch niemand, dpcc.LspServer.exe startet mit dem ersten Projekt.“), danach nur, wenn sich der Satz
  ändert: wenn die IDE ihren Sprachserver startet, wenn `dpcc.LspServer.exe` nach dem Start endet („… es antwortet
  niemand mehr, weil dpcc.LspServer.exe (PID n) beendet ist; …“), wenn der eingebaute Server läuft oder nach OK. Es
  gibt dafür keinen Zeitgeber, der den Reiter füllt, kein Fenster und kein Kennzeichen in der Liste. Start und Ende
  der beiden Prozesse bemerkt dpcc im Hintergrund innerhalb etwa einer Sekunde. In `dpcc.log` steht derselbe Satz auf
  Deutsch („Betriebsart: Server gewählt; es antwortet …“); mit „Ablauf protokollieren (Log)“ steht im
  Diagnoseprotokoll zusätzlich eine Zeile mit allen Messwerten („Betriebsart in Delphi 12 (23.0): gewählt Server,
  wirksam Server; Umleitung eingebaut, 1 Umleitung(en), dpcc.LspServer.exe läuft (PID n) (gefunden); DelphiLSP nicht
  gestartet; eingebauter Server gesperrt; Fall passt“).
- Musste dpcc in **Delphi 12** schon beim Start Optionen der IDE schreiben (erster Start nach dem Setup, Altbestand),
  hat die IDE sie für diese Sitzung bereits gelesen. Das Meldungsfenster nennt sie dann wie nach OK („Delphi 12: dpcc
  hat Code-Insight-Optionen der IDE umgestellt (…). Die IDE liest sie erst beim nächsten Start von Delphi 12; bis
  dahin gelten die bisherigen.“).
- **Zwischen Aus und Server** (die IDE ist schon im LSP-Betrieb) braucht es in Delphi 13 keinen Neustart. Die IDE
  startet ihren Server, wenn die erste Unit einer Projektgruppe angezeigt wird, einen je Projektgruppe; ein laufender
  Server bleibt, bis die Gruppe geschlossen wird. Die Umleitung liest die Betriebsart in Delphi 13 bei jedem Start von
  DelphiLSP neu. Also: die Projektgruppe schließen und wieder öffnen. Muss dpcc dabei die sechs Code-Insight-Optionen
  des Servers erst einschalten (siehe [Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server)), gilt
  das erst nach dem Neustart von Delphi (gemessen am 28.11.2026 in Delphi 12 und 13). Das Meldungsfenster sagt es
  einmal („Betriebsart Server: Beim nächsten Start des Code-Insight-Servers …“ bzw. „Betriebsart Aus: Beim nächsten
  Öffnen einer Projektgruppe …“). In Delphi 12 gilt auch dieser Wechsel erst nach dem Neustart (siehe oben): Die
  Umleitung entscheidet dort die ganze Sitzung nach der Betriebsart vom Start, und im Reiter **dpcc** steht statt
  dieser Hinweise die Zeile zum Neustart.
- **Beim Start von Delphi** richtet sich die Betriebsart nach dem gewählten Anbieter: Ist dpcc gewählt, gilt Plugin.
  Ist DelphiLSP gewählt (oder kein Anbieter eingetragen), bleibt eine gespeicherte Betriebsart Server stehen, sonst
  gilt Aus. Ist ein anderer Anbieter gewählt, gilt Aus; war Server gewählt, sagt das Meldungsfenster es. Ausnahme ist
  der erste Start ohne gespeicherten Wert: Dann gilt, gleich welcher Anbieter gewählt ist, die Vorgabe Server (ohne
  `dpcc.LspServer.exe` Plugin; siehe [Ablage](#ablage)). In Delphi 12 bleibt eine gespeicherte Betriebsart Plugin
  auch mit DelphiLSP (oder ohne Eintrag) stehen; ist dort dpcc eingetragen, gilt Plugin, und dpcc stellt den Anbieter
  zurück auf DelphiLSP (wirkt nach dem nächsten Neustart).
- **In den Optionen der IDE** (Code Insight) einen Anbieter wählen: dpcc → Plugin; ein anderer Anbieter, während
  Plugin gilt → Aus (wie bisher); DelphiLSP, während Server gilt → Server bleibt. In Delphi 12 gilt dpcc als Wunsch
  nach Plugin (der Anbieter geht nach dem Dialog zurück auf DelphiLSP, wirksam nach dem Neustart), und DelphiLSP,
  während Plugin gilt → Plugin bleibt. Meldet die IDE die Wahl an dpcc,
  folgt die Betriebsart sofort; sonst gilt die Wahl beim nächsten Start. In Delphi 12 ist auch das nur die Wahl für
  den nächsten Start: Sie gilt nach dem Neustart, mit derselben Zeile im Reiter **dpcc**. Die Wahl übersteht das
  Beenden: Nach OK
  gleicht dpcc mit der Betriebsart ab, die dann gespeichert ist (also schon der gewählten), und beim Beenden schreibt
  es diesen Stand, nicht den von vor der Wahl. Im offenen Dialog gleichen sich beide Stellen ab (siehe
  [Beide Stellen im Optionsdialog](#beide-stellen-im-optionsdialog)); es gilt die zuletzt gemachte Änderung.
- Die IDE liest Anbieter und Schalter aus der Registry nur beim Start. Stellt dpcc den Anbieter nur in der Registry
  um (das Feld „Code Insight-Manager“ ging nicht mit, oder Delphi 12 mit einem Anbieter, der nicht DelphiLSP ist),
  meldet es einmal im Meldungsfenster „… wirkt
  nach dem Neustart von Delphi“; bis dahin ruft die IDE den bisherigen Anbieter, und der Abschnitt [IDE](#ide) der
  Seite zeigt „Der Anbieter wird beim nächsten Start von Delphi …“. Übernimmt die IDE in Delphi 13 den Anbieter
  dagegen mit OK aus ihrem eigenen Feld „Code Insight-Manager“ (auch wenn der Abgleich es gesetzt hat), stellt sie
  ihn sofort um; dann entfällt der Hinweis, die Zeile im Abschnitt IDE zeigt keinen wartenden Wechsel, und im
  Protokoll steht „IDE-Kontext: Die IDE hat den Anbieter mit OK selbst umgestellt: … (gilt sofort, ohne Neustart)“.
  Nur die sechs Code-Insight-Optionen für den Server liest sie weiter erst beim nächsten Start.
- Die Hinweise stehen im eigenen Reiter **dpcc** des Meldungsfensters (Ansicht › Tool-Fenster › Meldungen), nicht im
  Reiter „Erzeugen“, den der nächste Build leert.
- Weil die IDE mit OK ihre Editoroptionen aus dem Speicher zurückschreibt, schreibt dpcc erst nach dem Dialog, prüft
  danach gegen und schreibt beim Beenden von Delphi den gewollten Stand noch einmal. Das gilt auch für Rückwege ohne
  Merker (Aus, Server → Aus, Tooltip aus): Steht beim Beenden wieder genau der Wert von vor dem Rückweg (die IDE hat
  ihren Speicher zurückgeschrieben; gesehen in Delphi 12 nach einem OK im Optionsdialog), schreibt dpcc den Rückweg
  erneut; im Protokoll „IDE-Kontext beim Beenden: Rückweg erneut geschrieben …“. Steht dort ein anderer Wert, bleibt
  er.
- Dasselbe gilt, wenn man im Code-Insight-Dialog der IDE dpcc oder einen anderen Anbieter wählt und mit OK bestätigt:
  Die IDE schreibt danach ihre Editoroptionen aus dem Speicher zurück und kann Werte von dpcc überschreiben. dpcc prüft
  deshalb nach dem Schließen des Optionsdialogs noch einmal nach (sobald kein modales Fenster mehr offen ist,
  höchstens 10 Minuten lang) und schreibt überschriebene Werte erneut, wie nach OK auf der Seite dpcc. Die Reparatur
  beim Beenden von Delphi bleibt.
- Kommt der Wechsel auf dpcc trotzdem nicht an (die IDE hat ihre Wahl zurückgeschrieben), ist dpcc beim nächsten
  Start aus, und das Meldungsfenster sagt es. Dann die Betriebsart Plugin erneut wählen oder dpcc in den Optionen der
  IDE wählen.
- Jede Entscheidung steht als eine Zeile im Protokoll, etwa „IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal →
  Umleitung von DelphiLSP auf dpcc.LspServer.exe (eigene Fenster und eingebauter Server von dpcc aus); Betriebsart
  Server; …“ (in der Betriebsart Aus „… → dpcc aus; Betriebsart Aus; …“; früher stand auch bei Server „dpcc aus“)
  bzw. „IDE-Kontext (Hauptschalter an): … → dpcc an; Betriebsart Plugin (geändert);
  Anbieter → dpcc.CodeInsight (wirkt nach dem Neustart); gesetzt: …“. Der Anlass in Klammern heißt im Protokoll
  weiter „Hauptschalter an“ (Plugin), „Hauptschalter aus“ (Aus) bzw. „Betriebsart Server“. Ein Wechsel auf der Seite
  steht zusätzlich als „IDE-Kontext: Betriebsart mit OK umgestellt: Aus → Server“ (in Delphi 12 „IDE-Kontext:
  Betriebsart mit OK gewählt: Aus → Server (Delphi 12: gilt nach dem Neustart; die Sitzung arbeitet weiter in der
  Betriebsart Aus)“), eine Wahl im Code-Insight-Dialog als „IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt“
  bzw. „… anderer Anbieter …“.
- In Delphi 12, Betriebsart Plugin, lauten die Zeilen „IDE-Kontext (Start): Borland.CodeInsight.LSP.Pascal → dpcc
  an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin; …“ und „Code Insight für Delphi-Dateien: gewählt
  „Borland.CodeInsight.LSP.Pascal“, dpcc an Index n von m (Delphi 12, Betriebsart Plugin: so vorgesehen, dpcc
  arbeitet daneben)“. Eine Wahl im Code-Insight-Dialog steht dort als „IDE-Kontext: dpcc im Code-Insight-Dialog der
  IDE gewählt (Delphi 12: Betriebsart Plugin, der Anbieter bleibt DelphiLSP; wirkt nach dem Neustart von
  Delphi 12)“ bzw. „IDE-Kontext: Delphi 12, Betriebsart Plugin bleibt (DelphiLSP ist dort der Anbieter)“.

### Beide Stellen im Optionsdialog

dpcc lässt sich in Tools › Optionen an zwei Stellen umschalten: im Feld „Code Insight-Manager“ der IDE (Editor ›
Sprache, Sprache Delphi, Reiter Code Insight) und mit der Betriebsart auf der Seite dpcc (Drittanbieter › dpcc).
Solange der Dialog offen ist, gleichen sich beide ab; es gilt die zuletzt gemachte Änderung:

| Änderung | Die andere Stelle zeigt (Delphi 13) | Delphi 12 |
|---|---|---|
| Seite dpcc: Plugin | Feld: dpcc | Feld bleibt, wie es ist: dpcc setzt das Feld der IDE in Delphi 12 nicht (die Wahl gilt mit OK über die Registry, nach dem Neustart) |
| Seite dpcc: Server | Feld: Delphi (Sprachserverprotokoll) | Feld bleibt, wie es ist |
| Seite dpcc: Aus | Feld: war dpcc gewählt, der Anbieter von vor dpcc (gemerkt, sonst Delphi (Sprachserverprotokoll)); sonst bleibt es | Feld bleibt, wie es ist |
| Feld: dpcc | Seite dpcc: Plugin | Seite dpcc: Plugin; nach dem Dialog stellt dpcc den Anbieter zurück auf DelphiLSP (wirkt nach dem Neustart) |
| Feld: Delphi (Sprachserverprotokoll), während auf der Seite Server gewählt ist | Seite dpcc: Server bleibt | ebenso |
| Feld: Delphi (Sprachserverprotokoll), während auf der Seite Plugin gewählt ist | Seite dpcc: Aus | Seite dpcc: Plugin bleibt |
| Feld: ein anderer Anbieter (auch DelphiLSP aus Aus) | Seite dpcc: Aus | ebenso |

- Das Feld folgt in Delphi 13, sobald die Sprache Delphi gewählt ist (die IDE öffnet die Seite mit „Vorgabe“). Lädt
  die IDE ihr Feld beim Anzeigen neu, setzt dpcc es sofort wieder auf den Stand der letzten Änderung.
- Mit **OK** übernimmt die IDE ihr Feld; die Seite dpcc speichert dieselbe Betriebsart. Öffnet man den Dialog danach
  wieder, zeigen beide Stellen den gewählten Stand. In **Delphi 13** stellt die IDE den Anbieter damit sofort um, ohne
  Neustart von Delphi; ein Hinweis „… wirkt nach dem Neustart“ erscheint dann nicht. Je Richtung (gemessen am
  30.11.2026 in Delphi 13):
  - **Auf Plugin**: Liste, Parameter-Hint und Tooltip von dpcc gehen sofort, der eingebaute Server startet
    (Protokoll „Eingebauter Server: gestartet“). Ein schon laufendes `DelphiLSP.exe` lässt die IDE weiterlaufen bzw.
    startet es für das offene Projekt noch einmal; dpcc benutzt es nicht, es endet beim Schließen der Projektgruppe
    bzw. beim Beenden.
  - **Auf Server**: dpcc stoppt den eingebauten Server (Protokoll „Eingebauter Server: gestoppt (Betriebsart Server,
    nie gleichzeitig mit dpcc.LspServer.exe)“). Startet die IDE ihren Server dabei neu, ist es gleich
    `dpcc.LspServer.exe` (die Umleitung kennt die Betriebsart der offenen Seite, bevor sie gespeichert ist). Lief
    schon ein originales `DelphiLSP.exe` (etwa nach einem Wechsel auf Plugin oder Aus in derselben Sitzung), behält
    die IDE es bis zum nächsten Öffnen einer Projektgruppe; das sagt der Hinweis im Reiter **dpcc** („Betriebsart
    Server: Beim nächsten Start des Code-Insight-Servers der IDE (nächstes Öffnen einer Projektgruppe) startet
    dpcc.LspServer.exe an Stelle von DelphiLSP.exe; ein schon laufendes DelphiLSP bleibt bis dahin.“). Die sechs
    [Optionen für den Server](#optionen-in-der-betriebsart-server) liest die IDE weiter erst beim nächsten Start von
    Delphi; musste dpcc sie einschalten, nennt sie der Hinweis.
  - **Auf Aus**: Liste, Parameter-Hint und Tooltip von dpcc sind sofort aus; die IDE arbeitet mit dem originalen
    `DelphiLSP.exe`, ein schon laufendes `dpcc.LspServer.exe` bleibt bis zum nächsten Öffnen einer Projektgruppe.
  - Beide Server von dpcc laufen nie gleichzeitig (siehe
    [LSP-Server](lsp-server.md#gegenseitiger-ausschluss)).
- **Delphi 12** übernimmt das Feld mit OK zwar (es zeigt danach den neuen Anbieter; beim Wechsel auf Server startete es
  teils schon `dpcc.LspServer.exe`), stellt aber nicht vollständig um: Nach Aus → Plugin mit OK zeigte es weiter seine
  eigene Liste über DelphiLSP (Fenster `KibitzWindow`), erst nach dem Neustart die Liste von dpcc (gemessen am
  30.11.2026, als dpcc in Delphi 12 noch Manager wurde). Seit dieser Fassung bleibt der Anbieter in Delphi 12 deshalb
  in allen Betriebsarten DelphiLSP (siehe [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12)); ein
  Wechsel der Betriebsart braucht dort keinen Wechsel des Felds. Wählt man im Feld selbst einen anderen Manager und
  OK, stellt Delphi 12 für diese Sitzung halb um (im Protokoll ggf. „Abgleich Code-Insight-Manager: Delphi 12
  übernimmt das Feld „…“ mit OK, stellt aber erst nach dem Neustart vollständig um“); dpcc stellt dpcc wieder auf
  DelphiLSP zurück (nach dem Neustart).
  Weil ein Wechsel der Betriebsart in Delphi 12 erst nach dem Neustart gilt, setzt dpcc das Feld dort im offenen
  Dialog gar nicht mehr (siehe unten); es bleibt die Richtung Feld → Seite. Auch der eingebaute Server stoppt oder
  startet bei einem Wechsel nicht: Die Sitzung bleibt bis zum Neustart in der Betriebsart vom Start (siehe
  [Umschalten](#umschalten)).
- Konnte das Feld nicht mitgehen, wirkt in Delphi 13 ein Wechsel von oder zu Plugin erst nach dem Neustart
  von Delphi. Grund: Die Code-Insight-Seite der IDE wurde in diesem Dialog nicht mit der Sprache Delphi angezeigt.
  dpcc schreibt den Anbieter dann in die Registry, der Hinweis im
  Reiter **dpcc** sagt „… wirkt nach dem Neustart von Delphi“, und die Zeile im Abschnitt [IDE](#ide) lautet „Der
  Anbieter wird beim nächsten Start von Delphi …“. Öffnet man das Feld vorher wieder, zeigt es sofort den Stand der
  Seite dpcc.
- **Abbrechen** verwirft beide Stellen: Gesetzt wird nur der Inhalt des Dialogs.
- **Delphi 12 ohne geöffnetes Projekt**: Ein Wechsel des Felds auf DelphiLSP mit OK bringt dort eine
  Zugriffsverletzung der IDE (siehe [Fehlersuche](troubleshooting.md)). dpcc setzt das Feld in Delphi 12 inzwischen
  gar nicht mehr, mit oder ohne geöffnetes Projekt: Wählt man auf der Seite eine andere Betriebsart, bleibt das Feld
  stehen, und die Wahl gilt über die Registry nach dem Neustart (Protokoll, wenn das Feld etwas anderes zeigt:
  „Abgleich Code-Insight-Manager: Feld bleibt auf … statt …: Delphi 12: Ein Wechsel der Betriebsart gilt nach dem
  Neustart, dpcc setzt das Feld der IDE in der laufenden Sitzung nicht …“). In Delphi 13 gilt der Abgleich ohne
  Ausnahme.
- Gefunden wird das Feld über die Bedienelemente des Dialogs (Name und Klasse); eine Open Tools API dafür gibt es
  nicht. Findet dpcc es nicht, gleicht es nichts ab; wählt man dann im selben OK an beiden Stellen Verschiedenes, gilt
  wie bisher die Wahl im Code-Insight-Dialog. Jeder Schritt steht als Zeile „Abgleich Code-Insight-Manager: …“ im
  Protokoll.

### Schalter in der Betriebsart Plugin

Ort, wenn nicht anders genannt: die Orte der Betriebsart Plugin unter `HKCU\<Basis>\Code Insight` (siehe
[Orte der Schlüssel je Version](#orte-der-schlüssel-je-version)). Unter Delphi 12 ist das der Satz von DelphiLSP
(`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`), den die IDE dort mit DelphiLSP als Manager liest; unter
Delphi 13 jeder vorhandene aus `Borland.EditOptions.Pascal` und `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`.

| Option der IDE | Registry-Wert | Soll Delphi 13 | Soll Delphi 12 | Wann | Grund |
|---|---|---|---|---|---|
| Code-Insight-Anbieter für Delphi | `Insight Manager` (unter `Editor\Source Options\Borland.EditOptions.Pascal`) | `dpcc.CodeInsight` | – (bleibt `Borland.CodeInsight.LSP.Pascal`; steht dort `dpcc.CodeInsight`, bei Plugin mit OK auch ein anderer, stellt dpcc ihn ohne Merker auf DelphiLSP) | immer | Delphi 13: dpcc bedient Delphi-Dateien selbst. Delphi 12: siehe [Betriebsart Plugin in Delphi 12](#betriebsart-plugin-in-delphi-12). |
| Programmierhilfe | `Auto Code Completions` | `True` | – (fasst dpcc nicht an) | immer | Delphi 13: Aus, nach „.“ öffnet keine Liste. Delphi 12: Die Liste nach „.“ öffnet dpcc selbst; der Wert bleibt für Strg+Leertaste der IDE (zweites Strg+Leertaste). |
| Automatisch aufrufen | `Auto Invoke` | `True` | `False` | immer | Delphi 13: Aus, die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf. Delphi 12: An, DelphiLSP öffnet nach „.“ zusätzlich zur Liste von dpcc seine eigene. |
| Code-Vervollständigung: Verzögerung beim Tippen | `Auto Invoke Delay` | `-1` | `-1` | immer | Ab 0 öffnet die IDE beim Tippen zusätzlich ihre eigene Liste. |
| Code-Parameter: Automatisch aufrufen | `Auto Code Parameters` | `True` | `False` | immer | Delphi 13: Aus, der Parameter-Hint öffnet bei „(“ und „,“ nicht von selbst. Delphi 12: An, DelphiLSP öffnet bei „(“ und „,“ zusätzlich zum Parameter-Hint von dpcc seinen eigenen. |
| Kurzhinweis Hilfe-Insight | `Help Insight` | `False` | `False` | „Eigener Tooltip …“ an | Sonst zeigt die IDE Help Insight neben dem dpcc-Tooltip. Zusätzlich verbirgt dpcc das Fenster zur Laufzeit (siehe unten). |
| Kurzhinweis Symbol-Insight | `Declaration Information` | `False` | `False` | „Eigener Tooltip …“ an | Sonst zeigt die IDE ihren Kurzhinweis neben dem dpcc-Tooltip. |
| Kurzhinweis Ausdrucksauswertung | `ToolTip Watches` | `False` | `False` | Tooltip und „Werte beim Debuggen zeigen“ an | Sonst zwei Wert-Tooltips beim Debuggen. |
| Code-Vervollständigung mit dem Parameter-Insight öffnen | `AutoInvokeCompletionOnParameterInsight` (unter `InsightGlobalOptions`) | `False` | `False` | immer | Sonst öffnet die IDE mit dem Parameter-Hint zusätzlich ihre Liste. |

Ein fehlender Wert gilt mit der Vorgabe der IDE (Schalter an, Verzögerung -1). Passt er schon, schreibt dpcc nichts.
Die Namen der Optionen sind die der deutschen IDE, gekürzt; maßgeblich ist der Registry-Wert. Jeder Wert, den dpcc
schreibt, bekommt einen Merker mit dem Wert davor; Aus dreht ihn zurück, Server ebenso, soweit es die Option nicht
selbst stellt (Symbol-Insight, Help Insight und Ausdrucksauswertung schaltet Server ein; siehe
[Merker und Rückweg](#merker-und-rückweg)). Die IDE liest die Werte erst beim nächsten Start von Delphi.
`Error Insight` und `ErrorInsightLevel` fasst dpcc in keiner Version an.

Help Insight zur Laufzeit: Unabhängig vom Registry-Wert verbirgt dpcc das Fenster von Help Insight der IDE, sobald
es sichtbar wird, solange die Betriebsart Plugin gilt und entweder „Eigener Tooltip …“ an ist (dann immer) oder das Popup der
Vervollständigung von dpcc offen ist (dann auch bei ausgeschaltetem eigenem Tooltip, damit das Fenster die Liste
nicht verdeckt). Das wirkt sofort, ohne Neustart von Delphi; in den Betriebsarten Aus und Server verbirgt dpcc das
Fenster nicht (in der Betriebsart Server schaltet es Help Insight ein, siehe
[Optionen in der Betriebsart Server](#optionen-in-der-betriebsart-server)).
Das erste Verbergen je Sitzung steht im Protokoll („Help Insight der IDE: Fenster THelpInsightWindow verborgen …“),
mit „Ablauf protokollieren (Log)“ jedes mit Grund. Beim Start steht außerdem eine Zeile „Help Insight in der
Registry (…)“ mit dem gelesenen Wert an den Orten von DelphiLSP, `Borland.EditOptions.Pascal` und
`Borland.EditOptions.HTML`.

### Code Insight der IDE

Gilt in der Betriebsart Plugin, wenn unter **Tools › Optionen › Editor › Sprache › Code Insight** dpcc als Anbieter
gewählt ist. Was dpcc selbst macht, stellt man auf der Seite dpcc ein; im Dialog der IDE blendet dpcc diese Felder
aus. Was die IDE allein macht, bleibt dort. Die Betriebsarten Aus und Server ändern sich dadurch nicht: Dort ist
DelphiLSP gewählt, und der Dialog zeigt dessen Felder. Im Server-Betrieb gilt dessen „Reservierte Wörter anzeigen“
zusätzlich zu „Reservierte Wörter in der Liste zeigen“ (siehe [Vervollständigung](#vervollständigung)).

In Delphi 12 gilt die Tabelle nur, solange dpcc noch als Anbieter eingetragen ist (Altbestand bis zum Neustart). In
der Betriebsart Plugin ist dort DelphiLSP gewählt, der Dialog zeigt dessen Felder, und dpcc blendet nichts aus.
„Automatisch aufrufen“ und „Code-Parameter“ stehen dann aus (siehe
[Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin)); schaltet man sie dort ein, stellt dpcc
sie beim nächsten Abgleich wieder aus. Was der Schalter „Nach dem Punkt automatisch öffnen“ und der Parameter-Hint
von dpcc regeln, stellt man auf der Seite dpcc ein.

| Feld im Dialog der IDE | Registry-Wert | Geregelt von | Im Dialog |
|---|---|---|---|
| Programmierhilfe | `Auto Code Completions` | bleibt IDE; dpcc stellt es in der Betriebsart Plugin auf an. Die Liste nach „.“ schaltet „Nach dem Punkt automatisch öffnen“ ab. | sichtbar (keine Abfrage in der Open Tools API) |
| Automatisch aufrufen, samt Verzögerung | `Auto Invoke`, `Auto Invoke Delay` | „Nach dem Punkt automatisch öffnen“; die Verzögerung stellt dpcc auf -1 | ausgeblendet |
| Automatische Klammern | `CodeCompleteAutoParens` | „Klammern bei Methoden ergänzen“ | ausgeblendet |
| Verlauf | `History` | „Häufig und zuletzt gewählte Einträge nach oben“ | ausgeblendet |
| Reservierte Wörter anzeigen | `Show Reserved Words` | „Reservierte Wörter in der Liste zeigen“ | ausgeblendet |
| Unvollständige Eigenschaften abschließen | `Finish properties` (unter `Class Completion`, für alle Anbieter) | bleibt IDE | sichtbar (keine Abfrage) |
| Code-Parameter | `Auto Code Parameters` | „Parameter-Hint bei „(“ und „,““ | ausgeblendet |
| Kurzhinweis Ausdrucksauswertung | `ToolTip Watches` | „Werte beim Debuggen zeigen“ | ausgeblendet |
| Kurzhinweis Symbol-Insight | `Declaration Information` | „Eigener Tooltip beim Verweilen über Bezeichnern“ | ausgeblendet |
| Kurzhinweis Hilfe-Insight | `Help Insight` | „Eigener Tooltip beim Verweilen über Bezeichnern“ | ausgeblendet |
| Blockvervollständigung | `Auto-block Completion` | bleibt IDE | sichtbar |
| Umbruchstil der Blockvervollständigung | `Block Wrap Style` | bleibt IDE | sichtbar |
| Code-Vorlagen vervollständigen | `Code Templates` | bleibt IDE; dpcc ändert es nicht. Im Plugin-Betrieb zeigt dpcc die Vorlagen zusätzlich in seiner Liste („Code-Vorlagen der IDE in der Liste zeigen“). | sichtbar (keine Abfrage) |
| Vorlagen automatisch vervollständigen | `Auto Complete Templates` | bleibt IDE; dpcc ändert es nicht. Im Plugin-Betrieb zeigt dpcc die Vorlagen zusätzlich in seiner Liste („Code-Vorlagen der IDE in der Liste zeigen“). | sichtbar (keine Abfrage) |
| Hinweise | `Sync Edit Hints` | bleibt IDE | sichtbar (keine Abfrage) |
| LSP-Konfiguration generieren | `CodeInsightLSPGenerate` | betrifft nur DelphiLSP, mit dpcc ohne Wirkung | ausgeblendet |
| 64-Bit-Version des Servers verwenden (nur Delphi 13) | `CodeInsightUse64BitBinary` | betrifft nur DelphiLSP, mit dpcc ohne Wirkung | ausgeblendet (in Delphi 13 mit dpcc als Anbieter gesehen am 28.11.2026) |
| Visual Assist verwenden | `CodeCompleteUseVA` | bleibt IDE | wie bisher |
| Error Insight (eigener Reiter) | `Error Insight` | bleibt IDE | sichtbar wie bisher |

- dpcc blendet über `IOTACodeInsightManagerEnvOptions` aus (Delphi 12 und 13 gleich), „LSP-Konfiguration
  generieren“ über `IOTACodeInsightManagerEnvOptions270` (in beiden Versionen gleich deklariert). Für
  Programmierhilfe, die Vorlagen, die Hinweise und die unvollständigen Eigenschaften gibt es keine Abfrage; sie
  bleiben sichtbar. „Blockvervollständigung“ und ihr Umbruchstil haben eine Abfrage, dpcc lässt sie sichtbar.
- Die Namen der Felder sind die der deutschen IDE, gekürzt; maßgeblich ist der Registry-Wert. Ein ausgeblendetes Feld
  behält seinen Wert; die IDE schreibt ihn mit OK wie bisher.

Welchen Satz der Registry die IDE mit dpcc als Anbieter liest (gemessen am 28.11.2026 im Plugin-Betrieb mit
vertauschten Werten in `Code Insight\Borland.EditOptions.Pascal`, im Satz von DelphiLSP,
`Borland.EditOptions.dpcc.CodeInsight`, HTML und StyleSheet; geprüft mit begin+Enter, todo+Leertaste und dem Öffnen
nach „.“):

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Name aus `GetOptionSetName` | `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (seit dieser Fassung; vorher `Borland.EditOptions.Pascal`) | `Borland.EditOptions.Pascal` |
| Satz, den die IDE für dpcc liest | mit dem früheren Namen keinen (Blockvervollständigung, Vorlagen und das Öffnen nach „.“ waren in vier Läufen immer an); mit dem jetzigen den Satz von DelphiLSP: Blockvervollständigung und Vorlagen folgten in zwei vertauschten Läufen genau diesem Satz, der Code-Insight-Dialog zeigt mit Manager dpcc seine Werte | `Code Insight\Borland.EditOptions.Pascal`; Blockvervollständigung, Vorlagen und das Öffnen nach „.“ folgten in zwei vertauschten Läufen genau diesem Satz |
| Beim Beenden | schreibt den Satz nicht zurück (ein entfernter Wert blieb nach dem Beenden weg); mit OK im Optionsdialog schreibt die IDE ihn aus dem Speicher | schreibt `Borland.EditOptions.Pascal` zurück |
| Folge | Plugin und Server teilen sich einen Satz. Blockvervollständigung und Vorlagen gelten wie für DelphiLSP eingestellt; die Liste nach „.“ schaltet „Nach dem Punkt automatisch öffnen“ ab. Seit dpcc in Delphi 12 nicht mehr Manager wird, liest die IDE diesen Satz ohnehin als den von DelphiLSP. | Die Funktionen der IDE übernimmt dpcc einmal in Lücken dieses Satzes (siehe [Nach dem Update](#nach-dem-update)). |

Gemessen am 28.11.2026 im Testprofil: Delphi 12 mit dpcc als Anbieter und dem jetzigen Namen, Blockvervollständigung
und Vorlagen im Satz von DelphiLSP aus (in `Borland.EditOptions.Pascal` an): begin+Enter ergänzte kein `end`,
todo+Leertaste blieb `todo`; mit vertauschten Werten ergänzte die IDE `end` und die Vorlage `{TODO …}`. Die
Werte, die dpcc im Plugin-Betrieb stellt (in Delphi 12 Automatisch aufrufen, Code-Parameter, Tooltips), liest die
IDE wie bei Delphi 13 beim Start; was dpcc beim Wechsel schreibt, gilt nach dem nächsten Start von Delphi.

### Optionen in der Betriebsart Server

Ort: `HKCU\<Basis>\Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (der Ort von DelphiLSP, unter
Delphi 12 und 13 gleich). Werte als Zeichenkette `True`/`False`, wie die IDE sie schreibt.

| Option der IDE | Registry-Wert | Soll | Grund |
|---|---|---|---|
| Programmierhilfe | `Auto Code Completions` | `True` | Aus: Nach „.“ öffnet keine Liste. |
| Automatisch aufrufen | `Auto Invoke` | `True` | Aus: Die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf. |
| Code-Parameter: Automatisch aufrufen | `Auto Code Parameters` | `True` | Aus: Der Parameter-Hint öffnet bei „(“ und „,“ nicht von selbst. |
| Kurzhinweis Symbol-Insight | `Declaration Information` | `True` | Aus: Beim Verweilen über einem Bezeichner fragt die IDE `dpcc.LspServer.exe` nicht. |
| Kurzhinweis Hilfe-Insight | `Help Insight` | `True` | Aus: Die IDE zeigt beim Verweilen keine Symbolbeschreibung (Hilfe-Insight) aus den Antworten von `dpcc.LspServer.exe`; ihr Befehl „Symbolbeschreibung“ (Strg+Umsch+H) ist gesperrt. |
| Kurzhinweis Ausdrucksauswertung | `ToolTip Watches` | `True` | Aus: Die IDE zeigt beim Debuggen keinen Wert im Kurzhinweis. |

- Andere Optionen stellt die Betriebsart Server nicht. `Error Insight` und `ErrorInsightLevel` bleiben unberührt.
- Hilfe-Insight und Ausdrucksauswertung gehören seit dieser Fassung dazu: In der Betriebsart Plugin schaltet dpcc sie
  aus (mit eigenem Tooltip, siehe [Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin)), in der
  Betriebsart Server ein, und Aus stellt den Wert von vor dpcc wieder her. Vorher konnten beide nach einem Wechsel
  von Plugin auf Server aus bleiben; die IDE zeigte dann im Server-Betrieb keinen Tooltip (siehe „Altbestand“ unter
  [Merker und Rückweg](#merker-und-rückweg)).
- Merker und Rückweg wie in der Betriebsart Plugin (siehe [Merker und Rückweg](#merker-und-rückweg)). Gemerkt
  bleibt der Wert von vor dem ersten Eingriff von dpcc, auch wenn dpcc die Option zuvor in der Betriebsart Plugin
  gestellt hatte. Aus stellt diesen Wert wieder her.
- Fehlt ein Wert oder der Schlüssel, gilt die Vorgabe der IDE (an); dpcc schreibt dann nichts und legt nichts an.
- Schaltet man eine der sechs Optionen in der Betriebsart Server im Code-Insight-Dialog der IDE aus, gilt dieselbe
  Regel wie für die Schalter der Betriebsart Plugin: dpcc schaltet sie beim nächsten Abgleich wieder ein (Gegenprüfung
  nach OK auf der Seite dpcc, Beenden oder nächster Start von Delphi). Gab es noch keinen Merker, merkt dpcc den
  ausgeschalteten Wert als Wert davor; Aus stellt ihn dann wieder her.
- Wann es wirkt: dpcc schreibt die Werte in die Registry, prüft nach dem Dialog gegen und schreibt sie beim Beenden
  von Delphi noch einmal, falls die IDE sie aus dem Speicher überschrieben hat (wie in der Betriebsart Plugin). Die
  IDE liest sie erst beim nächsten Start von Delphi; einen Weg, sie in der laufenden IDE umzustellen, nutzt dpcc
  nicht. Hat dpcc Optionen eingeschaltet, sagt das Meldungsfenster es einmal („Für den Server hat dpcc in den
  Code-Insight-Optionen der IDE eingeschaltet: …“).

### Prüfung in den Betriebsarten Aus und Server

dpcc prüft beim Start. In der Betriebsart Aus ändert es nichts; in der Betriebsart Server prüft es die sechs
[Optionen für den Server](#optionen-in-der-betriebsart-server), die es selbst setzt, und dazu `Error Insight`. Das
Ergebnis steht im Protokoll und im Abschnitt [IDE](#ide) der Seite.

Betriebsart Aus (mit DelphiLSP, nur geprüft):

| Option der IDE | Registry-Wert | Soll | Grund |
|---|---|---|---|
| Programmierhilfe | `Auto Code Completions` | `True` | Aus: Nach „.“ öffnet keine Liste (siehe [Fehlersuche](troubleshooting.md#nach-dem-punkt-öffnet-keine-liste)). |
| Automatisch aufrufen | `Auto Invoke` | `True` | Aus: Die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf (siehe [Fehlersuche](troubleshooting.md#nach-dem-punkt-öffnet-keine-liste)). |
| Code-Parameter: Automatisch aufrufen | `Auto Code Parameters` | `True` | Aus: kein Parameter-Hint von selbst. |
| Error Insight | `Error Insight` | `True` (fehlt = an) | Aus: Die Fehlermarkierungen von DelphiLSP fehlen im Editor. In der Betriebsart Server bleiben sie ohnehin leer. |

#### Orte der Schlüssel je Version

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Betriebsarten Aus und Server (DelphiLSP) | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |
| Betriebsart Plugin | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (derselbe Satz wie Aus und Server) | jeder vorhandene aus `Code Insight\Borland.EditOptions.Pascal` und `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |

Delphi 12: DelphiLSP bleibt dort auch in der Betriebsart Plugin der Manager und liest seinen eigenen Satz (zuvor
nannte dpcc als Manager denselben Satz, siehe [Code Insight der IDE](#code-insight-der-ide)). dpcc setzt und prüft in der Betriebsart Plugin genau
diesen Satz; `Borland.EditOptions.Pascal` fasst es unter Delphi 12 nicht mehr an. Merker früherer Fassungen für
`Borland.EditOptions.Pascal` räumt der nächste Abgleich auf („aufgeräumt (alter Ort)“): Steht der Wert noch so, wie
dpcc ihn schrieb, kommt der Wert davor zurück bzw. wird gelöscht, wenn es keinen gab; sonst bleibt er, und nur der
Merker entfällt. Delphi 13: dpcc setzt und prüft jeden der beiden Orte, den es gibt, und legt keinen fehlenden an;
fehlen beide, nimmt es den Ort von DelphiLSP. Das Fenster von Help Insight verbirgt dpcc zusätzlich zur Laufzeit
(siehe [Schalter in der Betriebsart Plugin](#schalter-in-der-betriebsart-plugin)).

Weil Plugin und Server unter Delphi 12 denselben Satz stellen, gilt beim Wechsel (Beispiel: Nutzer mit
Programmierhilfe und Code-Parametern aus, Automatisch aufrufen und Tooltips an, „Eigener Tooltip“ und „Werte beim
Debuggen zeigen“ an):

| Wechsel | Programmierhilfe | Automatisch aufrufen | Code-Parameter | Symbol-Insight | Help Insight, Ausdrucksauswertung | Merker danach (Wert des Nutzers) |
|---|---|---|---|---|---|---|
| Aus → Plugin | bleibt `False` (fasst Plugin nicht an) | `False` | bleibt `False` | `False` | `False` | Automatisch aufrufen, Symbol-Insight, Help Insight, Ausdrucksauswertung |
| Plugin → Server | `True` | `True` | `True` | `True` | `True` | Programmierhilfe, Automatisch aufrufen, Code-Parameter, Symbol-Insight, Help Insight, Ausdrucksauswertung |
| Server → Plugin | zurück auf `False` | `False` | `False` | `False` | `False` | Automatisch aufrufen, Code-Parameter, Symbol-Insight, Help Insight, Ausdrucksauswertung |
| Plugin → Aus, Server → Aus | `False` | zurück auf `True` | `False` | zurück auf `True` | zurück auf `True` | keine |
| Aus → Server | `True` | bleibt `True` | `True` | bleibt `True` | bleiben `True` | Programmierhilfe, Code-Parameter |

Ein Merker behält dabei den Wert des Nutzers, auch wenn der Wert zwischendurch wieder so steht. Nur Plugin stellt
dazu `Auto Invoke Delay` (-1) und `AutoInvokeCompletionOnParameterInsight` (`False`); den Anbieter stellt es in
Delphi 12 nicht. Ein Start von Delphi in derselben Betriebsart ändert nichts.
Fehlt der geprüfte Schlüssel ganz, steht im Ergebnis „Schlüssel fehlt (IDE-Vorgabe)“; das ist kein Fehler. Die
Protokollzeile lautet etwa
„IDE-Einstellungen: 1 Abweichung: Auto Code Completions; Anbieter „Borland.CodeInsight.LSP.Pascal“, geprüft …“.

### Merker und Rückweg

- Jede Änderung hält dpcc unter `HKCU\Software\dpcc\IdePlugin` fest, je Version getrennt:
  `IdeSet <Version> <Schlüssel>\<Wert>` mit dem geschriebenen Wert und dem Wert davor (oder dass es keinen gab).
- Mit eigenem Registry-Profil (`bds -r <Profil>`) heißen die Merker `IdeSet <Profil> <Version> …`, die Betriebsart
  `OperatingMode <Profil> <Version>` und die Merker der einmaligen Übernahme `IdeAdopted <Profil> <Version>
  IdeFeatures` und `IdeAdopted <Profil> <Version> TooltipMarkers`. Eine IDE mit eigenem Profil liest und ändert die Werte des Standardprofils (`BDS`) also nicht. Im
  Standardprofil bleiben die Namen wie bisher; vorhandene Merker gelten weiter. Ältere Merker (siehe unten) gelten nur
  im Standardprofil.
- Zurückgedreht wird nur, was noch so steht, wie dpcc es geschrieben hat. Hat der Nutzer oder die IDE den Wert
  seither geändert, bleibt er; nur der Merker entfällt. Gab es den Wert vorher nicht, löscht dpcc ihn wieder.
- Ein Merker behält immer den Wert von vor dem ersten Eingriff von dpcc, auch über einen Wechsel zwischen Plugin und
  Server. Braucht die neue Betriebsart den Wert ebenfalls, bleibt der Merker stehen; stellt sie ihn anders, schreibt
  dpcc den neuen Wert in den Merker und behält den Wert davor. Merker aus früheren Fassungen gelten unverändert
  weiter.
- Ältere Merker (`IdeHelpInsightDisabled …`, `IdeTooltipWatchesDisabled …`) gelten weiter: Beim nächsten Abgleich
  dreht dpcc sie zurück bzw. ersetzt sie durch die neuen.
- Altbestand für Help Insight und Ausdrucksauswertung (einmalig je Version und Profil): Fassungen vor dieser konnten
  `Help Insight` oder `ToolTip Watches` ohne Merker auf `False` zurücklassen. dpcc hatte den Wert in der Betriebsart
  Plugin gestellt; nach einem Wechsel auf Server war der Merker gelöscht, und die IDE schrieb `False` aus ihrem
  Speicher zurück.
  - Findet dpcc beim ersten Abgleich mit dieser Fassung in der Betriebsart Plugin oder Server einen der beiden Werte
    ohne Merker auf `False`, gilt als Wert davor die Vorgabe der IDE (`True`). Es schreibt den Merker „`False`, davor
    `True`“ und arbeitet damit wie sonst: Plugin lässt den Wert stehen, Server stellt ihn auf `True`, Aus stellt `True`
    wieder her.
  - In der Betriebsart Aus geschieht nichts; die Überführung wartet, bis Plugin oder Server gewählt ist.
  - Erledigt hält der Merker `IdeAdopted <Version> TooltipMarkers` (DWORD 1) fest. Danach gilt ein Wert ohne Merker
    wieder als der des Nutzers.
  - Beim ersten Start ohne gespeicherte Betriebsart setzt dpcc diesen Merker sofort: Dort hat kein früherer Stand
    etwas gestellt, und ein `False` ist der Wert des Nutzers.
  - Im Protokoll: „… Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches“ und
    „IDE-Kontext: Altbestand überführt (einmalig) …“.
  - Wer eine der beiden Optionen schon vor dpcc ausgeschaltet hatte, schaltet sie nach dem Wechsel auf Aus im
    Code-Insight-Dialog der IDE wieder aus.
- Error Insight und die Strukturhervorhebung schaltet dpcc nie.
- `ErrorInsightLevel` setzt dpcc ebenfalls nicht, auch nicht in der Betriebsart Server.
- Vor dem Deinstallieren: Betriebsart Aus, OK, Delphi neu starten. Sonst bleiben in Delphi 13 `dpcc.CodeInsight` als
  Anbieter und in beiden Versionen die Schalter von dpcc stehen (in Delphi 12 etwa „Automatisch aufrufen“ und
  „Code-Parameter“ aus).
- Zusätzlich meldet dpcc einen eigenen Code-Insight-Manager und die Tastenbindung „dpcc Code Completion“ für
  Strg+Leertaste und Strg+Umschalt+Leertaste an (den Manager auch in Delphi 12, dort ist er aber nicht gewählt).
  Beides baut es beim Entladen wieder ab.
