Deutsch | [English](../en/settings.md) | [Français](../fr/settings.md)

# Einstellungen

[Übersicht](index.md) › Einstellungen

Die Optionen stehen unter **Tools › Optionen › Drittanbieter › Code Completion - dpcc**. Das ist eine einzige Seite ohne Unterseiten.

## Die Seite

- Oben steht die Betriebsart mit drei Optionsfeldern, darunter folgen die Abschnitte **Vervollständigung**, **Beim
  Übernehmen**, **Parameter-Hint und Tooltip**, **Index** und **IDE**.
- Die Optionen darunter gelten in den Betriebsarten Plugin und Server gleich: dpcc zeigt in beiden dieselben Fenster.
  In der Betriebsart Aus sind sie grau, auch „Zusätzliche Quellordner“ und der Knopf „Verlauf zurücksetzen“.
  Bedienbar bleiben dort nur „Index neu aufbauen“, „Jetzt prüfen“ und „Ablauf protokollieren (Log)“.
- „Unit automatisch in uses eintragen“, „Reservierte Wörter in der Liste zeigen“, „Nie vorschlagen und nie in uses
  eintragen“ und „Zusätzliche Quellordner“ liegen in `%APPDATA%\dpcc\settings.json`. Der Sprachserver von dpcc liest
  die Datei selbst, der eingebaute wie `dpcc.LspServer.exe`; die ersten drei gelten ohne Neustart ab der nächsten
  Liste.
- „Werte beim Debuggen zeigen“ ist grau, solange „Eigener Tooltip beim Verweilen über Bezeichnern“ aus ist.

Gespeichert wird mit **OK**. Ausnahmen: „Verlauf zurücksetzen“ und „Index neu aufbauen“ wirken sofort, „Jetzt
prüfen“ liest nur. „Ablauf protokollieren (Log)“ und „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (nur in
Delphi 12) wirken nach OK ohne Neustart, ebenso „Wissen für andere Plugins anbieten“.

Einige frühere Optionen stehen nicht mehr auf der Seite und gelten fest (siehe
[Fest eingestellte Werte](#fest-eingestellte-werte)).

Die Spalte „Registry-Wert“ nennt den Namen unter `HKCU\Software\dpcc\IdePlugin`, die Spalte „Schlüssel“ den Namen,
den dpcc in Hinweisen und in `settings.json` verwendet. „–“ bei „Registry-Wert“: Die Option liegt nicht in der
Registry, sondern in `settings.json` (siehe [Ablage](#ablage)).

## Betriebsart

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Betriebsart (drei Optionsfelder) | `OperatingMode 23.0` (Delphi 12) bzw. `OperatingMode 37.0` (Delphi 13); mit eigenem Registry-Profil (`bds -r <Profil>`) `OperatingMode <Profil> 23.0` bzw. `… 37.0` | `operatingMode` | Server (ohne `dpcc.LspServer.exe` Plugin) | Je Delphi-Version (und je Registry-Profil) getrennt: `off`, `plugin` oder `server`. Ersetzt den früheren Hauptschalter „Code Insight von dpcc“ (`Enabled`, für alle Versionen gemeinsam). In **Plugin** und **Server** arbeitet dpcc mit denselben eigenen Fenstern (Liste, Tooltip, Parameter-Hint); der Unterschied ist nur, wo der Sprachserver läuft: in Plugin eingebaut in der IDE, in Server als eigener Prozess `dpcc.LspServer.exe`, den das Plugin selbst startet und beendet. Fehlt die EXE, arbeitet auch in Server der eingebaute Sprachserver, und der Satz unter der Betriebsart sagt es. Die frühere Umleitung von `DelphiLSP.exe` gibt es nicht mehr (siehe [LSP-Server](lsp-server.md#was-sich-geändert-hat)). Der eingebaute Sprachserver und `dpcc.LspServer.exe` arbeiten nie gleichzeitig. Für die IDE sind Plugin und Server gleich: In Delphi 13 ist dpcc in beiden der Code-Insight-Anbieter; ein Wechsel von oder zu Aus stellt ihn um, mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist, sonst nach dem Neustart von Delphi. In Delphi 12 bleibt der Anbieter in allen drei Betriebsarten DelphiLSP (siehe [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)); DelphiLSP läuft dort neben dpcc. Ein Wechsel zwischen Plugin und Server ändert an der IDE nichts: In Delphi 13 gilt er mit OK sofort (dpcc beendet den laufenden Sprachserver und startet den anderen). In Delphi 12 gilt jeder Wechsel der Betriebsart erst nach dem Neustart von Delphi 12: OK speichert nur die Wahl, und die Sitzung arbeitet bis dahin in der Betriebsart vom Start weiter. Bei Aus beendet dpcc ein laufendes `dpcc.LspServer.exe`. Siehe [Umschalten](#umschalten) und [Beide Stellen im Optionsdialog](#beide-stellen-im-optionsdialog). |

Die drei Optionsfelder und ihr Text auf der Seite:

| Optionsfeld | Text darunter |
|---|---|
| „Aus – Delphi arbeitet ohne dpcc“ | „Delphi nutzt seinen eigenen Code-Insight-Anbieter (DelphiLSP); dpcc zeigt keine Fenster und startet keinen Sprachserver.“ |
| „Plugin – Code Insight von dpcc im Editor“ | „dpcc zeigt im Editor eigene Liste, Tooltip und Parameter-Hint; sein Sprachserver läuft in der IDE. In Delphi 13 wird dpcc dafür Code-Insight-Anbieter; der Wechsel wirkt mit OK sofort, wenn das Feld „Code Insight-Manager“ der IDE (Editor › Sprache, Sprache Delphi) im selben Dialog mitgegangen ist, sonst nach dem Neustart. In Delphi 12 bleibt DelphiLSP Anbieter (Error Insight, Strg+Klick) und dpcc arbeitet daneben.“ |
| „Server – dpcc.LspServer.exe als eigener Prozess (Vorgabe)“ | „Dieselben Fenster wie Plugin; der Sprachserver läuft aber als eigener Prozess dpcc.LspServer.exe, den dpcc selbst startet. Der Index liegt damit außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht mit. Für die IDE gilt dasselbe wie bei Plugin. Zwischen Plugin und Server wechselt Delphi 13 mit OK sofort; in Delphi 12 gilt jeder Wechsel nach dem Neustart.“ |

Unter den drei Optionsfeldern steht ein Satz, **wer gerade antwortet**. Er ist gemessen, nicht aus der Registry
gelesen: aus dem Stand des Sprachservers von dpcc (der eingebaute oder `dpcc.LspServer.exe` mit Prozessnummer und
Lebenszeichen) und dem Lebenszeichen des `DelphiLSP.exe` der IDE. Der Satz nennt immer die gewählte Betriebsart, wer
antwortet und, wenn das abweicht, ab wann die Wahl gilt oder was als Nächstes startet. Er wird beim Öffnen der Seite
gemessen; „Jetzt prüfen“ misst neu. Die Messung wartet auf nichts und sucht keine Dateien.

| Lage | Satz |
|---|---|
| Server, `dpcc.LspServer.exe` läuft (Delphi 13) | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234, gestartet von dpcc).“ |
| Server, `dpcc.LspServer.exe` läuft (Delphi 12) | „Server gewählt; es antwortet dpcc.LspServer.exe (PID 1234, gestartet von dpcc; daneben DelphiLSP von Embarcadero).“ |
| Server, noch keine Quelltextdatei im Editor angezeigt | „Server gewählt; es antwortet noch niemand, dpcc.LspServer.exe startet, sobald eine Quelltextdatei im Editor angezeigt wird.“ |
| Server, `dpcc.LspServer.exe` hat sich beendet | „Server gewählt; dpcc.LspServer.exe (PID 1234) ist beendet, dpcc startet es mit der nächsten Anfrage neu.“ |
| Server, `dpcc.LspServer.exe` fehlt | „Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb antwortet der eingebaute Sprachserver von dpcc.“ Vor der ersten Quelltextdatei: „Server gewählt; dpcc.LspServer.exe wurde nicht gefunden, deshalb startet der eingebaute Sprachserver von dpcc, sobald eine Quelltextdatei im Editor angezeigt wird.“ |
| Plugin in Delphi 12 | „Plugin gewählt; es antwortet der eingebaute Sprachserver von dpcc (daneben DelphiLSP von Embarcadero).“ |
| Plugin, noch keine Quelltextdatei im Editor angezeigt | „Plugin gewählt; es antwortet noch niemand, der eingebaute Sprachserver von dpcc startet, sobald eine Quelltextdatei im Editor angezeigt wird.“ |
| Delphi 12, Wechsel steht aus | „Plugin gewählt; es antwortet noch dpcc.LspServer.exe (PID 1234, gestartet von dpcc; daneben DelphiLSP von Embarcadero), die Wahl gilt nach dem Neustart von Delphi 12.“ |
| Delphi 13, gleich nach dem Wechsel zwischen Plugin und Server | „Server gewählt; es antwortet noch der eingebaute Sprachserver von dpcc, bis dpcc diesen Sprachserver beendet.“ |
| Der Start des Sprachservers ist zurückgehalten (Sperrzeit nach einem Fehlschlag, zweimal gleich abgestürzt) | „Server gewählt; es antwortet niemand, weil dpcc.LspServer.exe gesperrt ist.“ |
| Aus | „Aus gewählt; es antwortet DelphiLSP von Embarcadero.“ Läuft kein DelphiLSP: „Aus gewählt; dpcc antwortet nicht, DelphiLSP von Embarcadero läuft gerade nicht.“ |

Derselbe Satz steht im Reiter **dpcc** des Meldungsfensters: einmal nach dem Start von Delphi und danach nur, wenn er
sich ändert (etwa wenn der Sprachserver von dpcc startet, wenn `dpcc.LspServer.exe` endet oder nach OK). Siehe
[Umschalten](#umschalten).

- **Aus** (früher „Hauptschalter aus“): Delphi arbeitet mit seinem eigenen Code-Insight-Anbieter (DelphiLSP,
  `Insight Manager` = `Borland.CodeInsight.LSP.Pascal`). dpcc zeigt keine Fenster und startet keinen Sprachserver.
- **Plugin** (früher „Hauptschalter an“; Vorgabe nur, wenn `dpcc.LspServer.exe` fehlt): dpcc zeigt mit eingebautem
  Sprachserver eigene Liste, eigenen Tooltip und Parameter-Hint. In Delphi 13 ist dpcc dafür der Code-Insight-Anbieter
  (`dpcc.CodeInsight`). In Delphi 12 bleibt DelphiLSP der Anbieter, und dpcc arbeitet daneben (siehe
  [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)).
- **Server** (Vorgabe nach der Installation): wie Plugin, nur läuft der Sprachserver als eigener Prozess
  `dpcc.LspServer.exe`, den das Plugin selbst startet. Siehe [Betriebsart Server](#betriebsart-server).

### Plugin und Server in Delphi 12

In Delphi 12 bleibt der Code-Insight-Manager der IDE in den Betriebsarten Plugin und Server DelphiLSP
(`Insight Manager` = `Borland.CodeInsight.LSP.Pascal`), und `DelphiLSP.exe` läuft daneben weiter. Mit jedem anderen
Manager läuft in Delphi 12 ein Parser der IDE, der abstürzen kann (siehe
[Fehlersuche](troubleshooting.md#delphi-12-absturz-beim-anzeigen-einer-unit-mit-gleitkommazahl)), und ein
Managerwechsel mit OK stellt dort nur halb um (siehe [Beide Stellen im Optionsdialog](#beide-stellen-im-optionsdialog)).
dpcc zeigt seine Fenster daneben; die Antworten kommen in Plugin vom eingebauten Sprachserver, in Server von
`dpcc.LspServer.exe`. Dass das Feld „Code Insight-Manager“ (Editor › Sprache) dort weiter „Delphi
(Sprachserverprotokoll)“ zeigt, ist also kein Fehler: Wer antwortet, sagt der Satz unter der
[Betriebsart](#betriebsart) und im Reiter **dpcc** des Meldungsfensters.

| Betriebsarten Plugin und Server | Delphi 12 | Delphi 13 |
|---|---|---|
| Code-Insight-Manager der IDE | DelphiLSP; `DelphiLSP.exe` läuft | dpcc (`dpcc.CodeInsight`) |
| Liste, Doku neben der Liste, Tooltip, Parameter-Hint | dpcc | dpcc |
| Fehlermarkierung (Error Insight) | DelphiLSP | fehlt |
| Strg+Klick, „Deklaration suchen“ (Alt+↑) | DelphiLSP; springt die IDE bei Strg+Klick nicht, hilft dpcc nach (Option „Strg+Klick: nachhelfen, wenn die IDE nicht springt“, siehe [IDE](#ide)) | dpcc |
| Öffnen nach „.“ | eigener Auslöser von dpcc, nur im Code (nicht in Kommentar oder Zeichenkette); „Nach dem Punkt automatisch öffnen“ gilt | die IDE ruft dpcc |
| Parameter-Hint bei „(“ und „,“ | eigener Auslöser von dpcc, nur im Code | die IDE ruft dpcc |
| Übrige Auslöser der IDE („[“, „<“ in XMLDoc, „;“ hinter einem übernommenen Konstruktor, „'“ in `FieldByName(`), Öffnen nach der Tipp-Verzögerung der IDE | gibt es nicht; Strg+Leertaste öffnet die Liste | wie bisher |
| Strg+Leertaste, Strg+Umschalt+Leertaste, Alt+Eingabe | eigene Tastenbindung von dpcc | eigene Tastenbindung von dpcc |
| Zweites Strg+Leertaste nach leerer Liste von dpcc | Liste der IDE (DelphiLSP) | keine Liste der IDE, es fragt wieder dpcc |
| Optionen der IDE, die dpcc stellt | im Satz von DelphiLSP, ohne den Anbieter (siehe [Schalter in den Betriebsarten Plugin und Server](#schalter-in-den-betriebsarten-plugin-und-server)) | an den Orten der Betriebsarten Plugin und Server, dazu den Anbieter |
| Wechsel von oder zu Aus | nach dem Neustart von Delphi 12, wie jeder Wechsel der Betriebsart dort: OK speichert nur die Wahl und stellt die Optionen der IDE für den nächsten Start; bis dahin arbeitet die Sitzung in der Betriebsart vom Start weiter (siehe [Umschalten](#umschalten)) | mit OK sofort, wenn das Feld „Code Insight-Manager“ mitging, sonst nach dem Neustart |
| Wechsel zwischen Plugin und Server | nach dem Neustart von Delphi 12 | mit OK sofort; dpcc tauscht nur den Sprachserver, an der IDE ändert sich nichts |

- **Altbestand**: Stand Delphi 12 bisher auf Plugin oder Server mit `dpcc.CodeInsight` als Manager, stellt dpcc den
  Manager beim nächsten Start auf DelphiLSP zurück. Das wirkt nach einem weiteren Neustart von Delphi 12; bis dahin
  ist dpcc noch der Manager. Das Meldungsfenster sagt es einmal: „Betriebsart Plugin unter Delphi 12: dpcc hat den
  Code-Insight-Anbieter der IDE wieder auf DelphiLSP gestellt; wirkt nach dem Neustart von Delphi 12. Liste, Tooltip
  und Parameter-Hint zeigt dpcc weiter selbst.“
- **dpcc im Dialog der IDE gewählt** (Editor › Sprache › Code Insight, Feld „Code Insight-Manager“): gilt als Wunsch
  „Betriebsart Plugin“ (eine gewählte Betriebsart Server bleibt Server), wie jeder Wechsel der Betriebsart erst nach
  dem Neustart von Delphi 12. dpcc stellt den Manager in der Registry wieder auf DelphiLSP, wirksam nach dem
  Neustart. DelphiLSP dort zu wählen, während Plugin oder Server gilt, ändert nichts. Ein anderer Manager gilt beim
  nächsten Start als Aus.
- Der Abschnitt [IDE](#ide) der Seite zeigt „Betriebsart Plugin (Delphi 12): Der Code-Insight-Anbieter der IDE
  bleibt DelphiLSP (…); Liste, Tooltip und Parameter-Hint zeigt dpcc daneben selbst.“ (in Server „Betriebsart
  Server (Delphi 12): …“). Steht dort noch dpcc als Anbieter, nennt die Prüfung den Grund „Delphi 12: In den
  Betriebsarten Plugin und Server bleibt DelphiLSP der Code-Insight-Anbieter; dpcc stellt ihn wieder auf DelphiLSP
  (wirkt nach dem Neustart von Delphi 12).“
- Delphi 13 ist davon unberührt.

### Betriebsart Server

- Server ist die Betriebsart Plugin mit einem Unterschied: Der Sprachserver läuft nicht in der IDE, sondern als
  eigener Prozess `dpcc.LspServer.exe`. Das Plugin startet ihn selbst (als Kindprozess von `bds.exe`), spricht mit
  ihm das Language Server Protocol und beendet ihn beim Entladen; mit der IDE endet auch er.
- Liste, Tooltip und Parameter-Hint zeigt dpcc selbst, im selben Aussehen wie in Plugin. Alle Optionen der Seite
  gelten in beiden Betriebsarten.
- Vorteil: Der Index liegt außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht mit.
- Für die IDE gilt dasselbe wie in Plugin: In Delphi 13 ist dpcc der Code-Insight-Anbieter, in Delphi 12 bleibt es
  DelphiLSP (siehe [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)). dpcc stellt dieselben Schalter
  der IDE (siehe [Schalter in den Betriebsarten Plugin und Server](#schalter-in-den-betriebsarten-plugin-und-server));
  ein Wechsel zwischen Plugin und Server schreibt nichts an der IDE. `ErrorInsightLevel` setzt dpcc nicht.
- Die EXE hat ihre eigene Ablage `%LOCALAPPDATA%\dpcc.LspServer` (Index-Cache, Protokolle), getrennt von
  `%LOCALAPPDATA%\dpcc`. „Index neu aufbauen“ trifft in der Betriebsart Server den Index der EXE.
- „Server“ ist nur wählbar, wenn dpcc die EXE findet. Sonst ist das Feld grau, darunter steht „Nicht wählbar:
  dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin legen oder selbst bauen).“ Ist Server schon gewählt,
  bleibt es gewählt; dann arbeitet der eingebaute Sprachserver, und der Satz unter der Betriebsart sagt es. Der Hint
  am Feld nennt den gefundenen Ort der EXE („Programm: …“).
- Passt die Version der EXE nicht zum Plugin, steht eine Zeile in `dpcc.log` und im Reiter **dpcc**; der Server
  arbeitet trotzdem.
- Einzelheiten, Orte der EXE und Protokollzeilen: [LSP-Server](lsp-server.md#betriebsart-server). Was sich gegenüber
  der früheren Betriebsart Server (Umleitung von `DelphiLSP.exe`) geändert hat:
  [LSP-Server](lsp-server.md#was-sich-geändert-hat).
- Nicht unterstützt: die 64-Bit-IDE von Delphi 13 (`bin64\bds.exe`). Das Plugin ist 32 Bit.

## Vervollständigung

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Nach dem Punkt automatisch öffnen | `OpenAfterDot` | – | an; Startwert einmal aus der IDE (siehe [Nach dem Update](#nach-dem-update)) | Nach „.“ öffnet die Liste von selbst. Aus: dpcc meldet der IDE nach „.“ keine Code Insight (`GetCodeInsightType('.')` liefert „keine“), es öffnet sich keine Liste; Strg+Leertaste öffnet sie weiter, die übrigen Auslöser („(“, „[“, „<“ in XMLDoc, „;“ hinter einem Konstruktor) bleiben. Wirkt nach OK sofort, ohne Neustart. Unter Delphi 13 öffnet die IDE nach „.“ zudem nur, wenn im Satz von dpcc Programmierhilfe und Automatisch aufrufen an sind; beide stellt dpcc in den Betriebsarten Plugin und Server selbst ein (siehe [Schalter in den Betriebsarten Plugin und Server](#schalter-in-den-betriebsarten-plugin-und-server)). In Delphi 12 öffnet dpcc die Liste nach „.“ selbst (nur im Code, siehe [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)); der Schalter gilt dort genauso. Tritt an die Stelle von „Automatisch aufrufen“ im Dialog der IDE (siehe [Code Insight der IDE](#code-insight-der-ide)). Gesperrt in der Betriebsart Aus. |
| Beim Tippen öffnen ab Zeichen (0 = nie): | `AutoMinChars` | `completion.autoMinChars` | 0 | 0 bis 10; Vorgabe 0 = aus (wie vor dem Öffnen beim Tippen), zum Einschalten z. B. 5 einstellen. Tippt man einen Namen ohne Punkt davor, öffnet die Liste erst, wenn das Wort vor dem Cursor so viele Zeichen hat; darunter fragt dpcc den Server nicht. 0 = Tippen öffnet nie. Strg+Leertaste öffnet bei jeder Länge; nach „.“ und bei den übrigen Auslösern ändert sich nichts. Damit die IDE beim Tippen nicht zusätzlich ihre eigene Liste öffnet, stellt dpcc in den Betriebsarten Plugin und Server `Auto Invoke Delay` = -1 (siehe [unten](#was-dpcc-an-der-ide-umstellt)). Siehe [Bedienung](usage.md#öffnen-beim-tippen). |
| Beim Tippen zeigen: | `CompletionListMode` | `completion.listMode` | Nur Treffer | „Nur Treffer“ (`filter`), „Alle Einträge, Treffer oben“ (`all`), „Treffer, darunter gedämpft der Rest“ (`rest`, unter der Überschrift „Weitere Einträge“). Gilt für Mitgliederlisten nach „.“ (fest eingestellt). |
| Sichtbare Zeilen der Liste: | `VisibleRows` | `completion.visibleRows` | 9 | 5 bis 20 Zeilen. |
| Breite automatisch | `ListWidth` | `completion.listWidth` | an (`ListWidth` = 0) | Steht in derselben Zeile wie „Sichtbare Zeilen der Liste“. An: Die Liste wächst mit dem breitesten Eintrag. Aus: die zuletzt gezogene Breite (240 bis 720). Ziehen am rechten Rand der Liste setzt die Breite ebenfalls. |
| Doku zum gewählten Eintrag neben der Liste zeigen | `CompletionDocs` | `completion.docs` | an | Neben der Liste steht zum gewählten Eintrag, was die Zeile nicht schon zeigt: volle Deklaration, Hinweis bei deprecated, Zusammenfassung aus XMLDoc bzw. Kommentar, Überladungen. Ohne solchen Inhalt bleibt der Bereich weg. Erscheint etwa 250 ms nach dem Markieren, lädt im Hintergrund, nimmt nie den Fokus. Siehe [Bedienung](usage.md#doku-zum-gewählten-eintrag). Wirkt nach OK sofort, ohne Neustart. Gesperrt in der Betriebsart Aus. Die Werte `PanelWidth` und `PanelCollapsed` des früheren Detailpanels liest dpcc nicht. |
| Reservierte Wörter in der Liste zeigen | – | `completion.keywords` | an; Startwert einmal aus der IDE (siehe [Nach dem Update](#nach-dem-update)) | Schlüsselwörter wie `begin`, `if` oder `procedure` in der Liste, passend zur Stelle, nie nach „.“, erst ab einem getippten Zeichen. Aus: Der Server lässt sie weg. Liegt in `%APPDATA%\dpcc\settings.json` unter dem Schlüssel, den der Server liest; ein dort schon gesetzter Wert gilt und erscheint auf der Seite. Wirkt nach OK ohne Neustart ab der nächsten Liste: Der Server liest die Datei neu, sobald sie sich ändert. Die Option tritt an die Stelle von „Reservierte Wörter anzeigen“ im Dialog der IDE. Der eingebaute Sprachserver und `dpcc.LspServer.exe` lesen dieselbe Datei; der Wert gilt in Plugin und Server gleich. Gesperrt in der Betriebsart Aus. |
| Code-Vorlagen der IDE in der Liste zeigen | `IdeTemplates` | – | an | Die Code-Vorlagen der IDE (Live Templates wie `for`, `try..finally`, `case`, samt eigener) erscheinen als Einträge der Liste (Art `template`), nur ab einem getippten Zeichen und nur an passender Stelle, nie nach „.“. Vorlagen ohne Kontextangabe bietet dpcc nicht an. Übernehmen setzt die Vorlage über die IDE ein, mit ihren Punkten und Skripten. Die Vorlagen-Optionen im Code-Insight-Dialog der IDE ändert dpcc nicht (siehe [Code Insight der IDE](#code-insight-der-ide)). Siehe [Bedienung](usage.md#code-vorlagen-der-ide). Wirkt nach OK sofort, ohne Neustart. Gesperrt in der Betriebsart Aus. |
| Häufig und zuletzt gewählte Einträge nach oben | `Learning` | `completion.learning` | an | Lernende Gewichtung: Übernommene Einträge bekommen einen Zuschlag in der Rangfolge. Ab 5 Übernahmen gilt ein Eintrag als „häufig“. Gespeichert in `%APPDATA%\dpcc\usage.json`, höchstens 5.000 Einträge. |
| Knopf „Verlauf zurücksetzen“ | – | – | – | Steht rechts neben „Häufig und zuletzt gewählte Einträge nach oben“. Leert die lernende Gewichtung sofort; danach bleibt der Knopf grau, bis der Dialog schließt. |
| Befehl „Anweisung vervollständigen“ (Alt+Eingabe) | `StatementCommand` | – | an | Alt+Eingabe im Editor ergänzt die Anweisung an der Schreibmarke und setzt die Schreibmarke in die nächste Zeile, als ein Rückgängig-Schritt (siehe [Bedienung](usage.md#anweisung-vervollständigen)). Aus: Alt+Eingabe bleibt bei der IDE. Ändert keine Einstellung der IDE. Wirkt nach OK ohne Neustart. Bedienbar in den Betriebsarten Plugin und Server, gesperrt in Aus. Mit dem Befehl kommt auch „Lokale Variable aus Zuweisung deklarieren“ (Registry-Wert DeclareLocal). |
| Weiteres Strg+Leertaste zeigt mehr | `ListLevels` | – | an | Ein zweites Strg+Leertaste an derselben Stelle, solange die Liste offen ist, zeigt dazu nicht sichtbare Mitglieder (markiert, am Ende) und Bezeichner aller Units des Index ohne Mindestlänge; ein drittes wieder die übliche Liste (siehe [Bedienung](usage.md#mehr-zeigen-mit-strgleertaste)). Aus: Jedes Strg+Leertaste fragt die übliche Liste neu. Nur Plugin-Seite, kein Schlüssel in `settings.json`. Wirkt nach OK ohne Neustart. |
| Ketten zum erwarteten Typ vorschlagen | `ChainProposals` | `completion.chainProposals` | an | Auf der Stufe „mehr“ auch Ketten wie `Customer.Address.City`, deren Ergebnis zum erwarteten Typ passt: höchstens zwei Punkte, eigene Gruppe hinter den direkt passenden Einträgen, Marke „Kette“ (siehe [Bedienung](usage.md#mehr-zeigen-mit-strgleertaste)). Eingerückt unter „Weiteres Strg+Leertaste zeigt mehr“ und nur mit ihm wählbar. Liegt in `settings.json`; der Server liest denselben Wert. Aus: Stufe 2 ohne Ketten. |
| Liste nach Art filtern (Strg+→ / Strg+←) | `KindFilter` | – | an | In der offenen Liste schaltet Strg+→ reihum auf Methoden, Eigenschaften, Felder/Variablen/Konstanten, Typen und wieder alle Einträge, Strg+← oder Strg+Umschalt+→ rückwärts (siehe [Bedienung](usage.md#nach-art-filtern)). Nur Plugin-Seite, Registry-DWORD; wirkt nach OK ohne Neustart. Aus: Die Tasten gehören dem Editor. |

## Beim Übernehmen

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Klammern bei Methoden ergänzen | `AutoParentheses` | `completion.autoParentheses` | an | Ergänzt beim Übernehmen einer Routine mit Parametern die Klammern und öffnet die Parameterhilfe; ein direkt davor getipptes „)“ überspringt die automatische. |
| Argumente beim Übernehmen vorbelegen | `ArgumentPlaceholders` | – | aus | Steht eingerückt unter „Klammern bei Methoden ergänzen“. Übernimmt man eine Routine mit Parametern, setzt dpcc zwischen die Klammern je Parameter einen Platzhalter, vorbelegt mit einer passenden lokalen Variablen, sonst mit dem Parameternamen; Tab springt zum nächsten. Nur bei Routinen ohne Überladungen; Parameter mit Vorgabewert bleiben weg. Wirkt nach OK ohne Neustart. Gesperrt in der Betriebsart Aus und solange „Klammern bei Methoden ergänzen“ aus ist. |
| Übernehmen mit „(“, „;“ und „.“ | `CommitCharacters` | `completion.commitCharacters` | an | Commit-Zeichen: Trifft der gewählte Eintrag eindeutig, übernimmt eines dieser Zeichen ihn; das Zeichen bleibt stehen. Sonst bleibt nur das Zeichen, und die Liste schließt. |
| Unit automatisch in uses eintragen | – (früher `AutoUses`) | `completion.autoUses` | an | Bei Einträgen, die rechts „+“ und den Namen einer Unit zeigen (etwa „+ System.SysUtils“), trägt dpcc diese Unit beim Übernehmen in `uses` ein, im selben Undo-Schritt. Aus: Die Einträge bleiben, eingefügt wird nur der Name. Gilt in den Betriebsarten Plugin und Server gleich. Liegt in `%APPDATA%\dpcc\settings.json` unter dem Schlüssel, den der Sprachserver liest (der eingebaute wie `dpcc.LspServer.exe`); ein dort schon gesetzter Wert gilt und erscheint auf der Seite. Wirkt nach OK ohne Neustart ab der nächsten Liste. Gesperrt in der Betriebsart Aus. |
| Nie vorschlagen und nie in uses eintragen (Muster mit „;“ getrennt): | – | `completion.exclude` | leer | Ausschlussliste: Muster für Units (`Winapi.*`, `Vcl.Imaging.pngimage`) und Symbole (`System.SysUtils.StrToIntDef`, `*.TFoo`), `*` = beliebig viele Zeichen, Groß-/Kleinschreibung egal. Einträge, die nur über einen neuen `uses`-Eintrag erreichbar wären, fehlen in der Liste, ausgeschlossene Units auch in der `uses`-Klausel, und dpcc trägt sie nie selbst ein. Steht die Unit schon in `uses`, bleibt alles wie bisher; Mitglieder nach „.“ ebenso. Feld über die ganze Breite unter der Beschriftung, Hint mit Beispielen. Liegt in `%APPDATA%\dpcc\settings.json` (in der Datei auch als Liste); der Sprachserver übersetzt die Muster beim Lesen. Wirkt nach OK ohne Neustart ab der nächsten Liste. Gesperrt in der Betriebsart Aus. Siehe [Bedienung](usage.md#ausschlussliste). |

## Parameter-Hint und Tooltip

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Parameter-Hint bei „(“ und „,“ | `ParameterHints` | `completion.parameterHints` | an | Aus: keine Parameterhilfe von dpcc, auch nicht über Strg+Umschalt+Leertaste oder nach dem Übernehmen mit Klammern. Das automatische Öffnen bei „(“ und „,“ erreicht dpcc in Delphi 13 nur, wenn die IDE dpcc als Anbieter aufruft (siehe [Bedienung](usage.md#zusammenspiel-mit-delphilsp)); in Delphi 12 erkennt dpcc „(“ und „,“ im Code selbst. |
| Eigener Tooltip beim Verweilen über Bezeichnern | `HoverTooltip` | `editor.hoverTooltip` | an | Tooltip von dpcc. Solange er an ist, schaltet dpcc in den Betriebsarten Plugin und Server Help Insight und den Kurzhinweis Symbol-Insight der IDE ab (`Help Insight`, `Declaration Information`) und verbirgt ein trotzdem erscheinendes Fenster von Help Insight sofort, ohne Neustart. Gesperrt in der Betriebsart Aus. |
| Werte beim Debuggen zeigen (schaltet den Wert-Tooltip der IDE ab) | `DebugHoverValues` | `debug.hoverValues` | an | Steht eingerückt unter dem Tooltip. Bei angehaltenem Programm steht der Wert des Ausdrucks oben im Tooltip; dpcc schaltet dann die Ausdrucksauswertung im Kurzhinweis der IDE ab (`ToolTip Watches`). Wer den Wert-Tooltip der IDE will, schaltet diese Option aus. Gesperrt, solange „Eigener Tooltip …“ aus ist. |
| Darstellung der Popups: | `PopupLook` | `editor.popupLook` | Dezent | „Intensiv“ (`intense`), „Dezent“ (`subtle`), „Unscheinbar“ (`plain`). Bestimmt, wie stark die Fenster von dpcc färben: Vervollständigungsliste, Tooltip und Parameter-Hint, dazu die Platzhalter-Markierungen im Editor. Was jede Stufe ändert, steht unter [Darstellung der Popups](#darstellung-der-popups). Gilt nach OK ab dem nächsten Öffnen eines Fensters. Ein unbekannter Wert in der Registry gilt als Dezent. Gesperrt in der Betriebsart Aus. |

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
| Zusätzliche Quellordner (mit „;“ getrennt, samt Unterordnern): | – | `index.extraSourceFolders` | leer | Ordner mit dem Quelltext von Bibliotheken, die sonst nur als `.dcu` vorliegen (DUnitX, DUnit, FireDAC, Komponenten). Unterordner zählen mit (ohne `.git`, `__history`, `__recovery`); `$(Name)` und `%Name%` werden aufgelöst. Ihre Units schlägt „+ Unit“ vor, geladen werden sie bei Bedarf; sie haben einen eigenen Cache. Liegt in `%APPDATA%\dpcc\settings.json` (in der Datei auch als Liste), nicht in der Registry; der Server baut den Index ohne Neustart um. Ersetzt den früheren Schalter `index.officeAndWinRt`: Office-Typbibliotheken und WinRT stehen immer im Katalog. Gesperrt in der Betriebsart Aus. Siehe [Index und Cache](index-cache.md#zusätzliche-quellordner). |
| Knopf „Index neu aufbauen“ | – | – | – | Fragt nach, löscht alle Index-Caches und baut den Index neu auf. In der Betriebsart Server trifft er die Ablage von `dpcc.LspServer.exe` (`%LOCALAPPDATA%\dpcc.LspServer`), sonst die des Plugins. Der Knopf selbst hängt nicht an der Betriebsart. Siehe [Index und Cache](index-cache.md#index-neu-aufbauen). |

## IDE

| Option | Registry-Wert | Schlüssel | Vorgabe | Wirkung |
|---|---|---|---|---|
| Knopf „Jetzt prüfen“ | – | – | – | Rechts daneben stehen die Statuszeilen: Betriebsart und Anbieter, ob ein Wechsel noch auf den Neustart von Delphi wartet (verglichen mit dem Anbieter, mit dem die laufende IDE arbeitet), was dpcc an der IDE gesetzt hat und das Ergebnis der Prüfung (etwa „1 Abweichung: Auto Code Completions“). Die Zeile wächst mit dem Text; in der Schrift des Dialogs, grau. Steht in Delphi 12 ein Wechsel der Betriebsart aus, sagt die erste Statuszeile das („Betriebsart Server gilt nach dem Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Plugin.“), statt die gewählte Betriebsart als schon wirksam zu beschreiben. Beim Öffnen der Seite gelesen, der Knopf liest neu und misst auch den Satz unter der [Betriebsart](#betriebsart) neu. Liest nur, ändert nichts; hängt nicht an der Betriebsart. Siehe [Was dpcc an der IDE umstellt](#was-dpcc-an-der-ide-umstellt). |
| Strg+Klick: nachhelfen, wenn die IDE nicht springt | `CtrlClickAssist` | – | an | Nur in Delphi 12; in Delphi 13 fehlt die Zeile, ein gespeicherter Wert bleibt erhalten. In Delphi 12 fragt die IDE für Strg+Klick auch in den Betriebsarten Plugin und Server DelphiLSP und nie dpcc. An: dpcc fragt bei Strg+Linksklick auf ein Wort im Hintergrund seinen Sprachserver und springt selbst, wenn die IDE 0,3 Sekunden nach dem Loslassen der Maustaste noch in derselben Datei an der Klickstelle steht. Ist die IDE gesprungen, liegt das Ziel an der Klickstelle selbst oder kam ein neuerer Klick oder eine Eingabe dazwischen, tut dpcc nichts. Den Klick der IDE verändert dpcc nicht. Wirkt nach OK ohne Neustart; in der Betriebsart Aus grau. Siehe [Nachhelfen in Delphi 12](usage.md#nachhelfen-in-delphi-12). |
| Wissen für andere Plugins anbieten | `KnowledgeService` | – | an | An: dpcc meldet unter `Application` die Komponente `DpccKnowledgeService` an. Andere Plugins der 32-Bit-IDE (etwa StaticCodeAnalyser) fragen darüber, welche Units einen Bezeichner deklarieren; dpcc antwortet aus seinem Index und wartet dabei höchstens 0,25 Sekunden. Nur Wissen: keine Meldungen, keine Änderung am Quelltext. Aus: keine Komponente. Wirkt nach OK ohne Neustart. Siehe [Wissensdienst für andere Plugins](lsp-server.md#wissensdienst-für-andere-plugins). |
| Ablauf protokollieren (Log) | `Diagnose` | – | aus | Schreibt für jede Aktion (Strg+Klick bzw. „Deklaration suchen“, Vervollständigung, Hover, Parameterhilfe) jeden Schritt vom Aufruf der IDE bis zum Ergebnis ins Diagnoseprotokoll neben der Plugin-BPL. Ohne Quelltext außer dem Wort an der Stelle. Derselbe DWORD wie das frühere `Diagnose` = 1 von Hand: Ein so gesetzter Wert erscheint angehakt. Wirkt nach OK sofort, ohne Neustart; das Meldungsfenster nennt dann die Datei, der Hint am Schalter ebenso. Hängt nicht an der Betriebsart. Siehe [Fehlersuche](troubleshooting.md#ablaufprotokoll). |

## Fest eingestellte Werte

Diese Optionen stehen nicht mehr auf der Seite. Sie gelten fest mit ihrer bisherigen Vorgabe:

- **Verzögerung bis zum automatischen Öffnen (etwa nach „.“): 150 ms** (`OpenDelayMs`, `completion.openDelayMs`).
  Gilt nur für das automatische Öffnen (nach „.“ und beim Tippen), nicht für Strg+Leertaste. Automatisch öffnet
  dpcc in den Betriebsarten Plugin und Server; in der Betriebsart Aus öffnet dpcc keine Liste (siehe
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

Nur in `%APPDATA%\dpcc\settings.json` einstellbar, nie auf der Seite und nicht in der Registry; dpcc schreibt diese
Schlüssel nie:

- **Eigene Hilfsroutinen für Feld- und Parameternamen: leer** (`completion.fieldNameRoutines`). Liste von Einträgen
  `{ "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 }`: `name` ist die Routine (mit Punkt eine Methode),
  `nameIndex` das Argument mit dem Namen, `dataSetIndex` das mit der Datenmenge (beide ab 0; ohne `dataSetIndex` das
  Objekt vor dem Punkt), `kind` `"field"` (Vorgabe) oder `"param"`. Im Namensargument bietet die Liste dann Feld- bzw.
  Parameternamen an. Ungültige Einträge übergeht dpcc ohne Meldung. Siehe
  [Bedienung](usage.md#fieldbyname-und-formulare).
- **Schema-Dateien für `select *`: leer** (`completion.schemaFiles`). SQL-Skripte mit `CREATE TABLE …` als Schema
  für `FieldByName` u. a. bei `select *`. Pfade oder Muster mit `*` und `?` im Dateinamen, dazu ein Ordner `**` für
  beliebig tiefe Unterordner (`db/**/*.sql`), relativ zum Projektordner (ohne Projekt zur Wurzel des
  Arbeitsbereichs) oder absolut; `/` oder `\` (in JSON als `\\`). Auch ein Text mit `;`
  dazwischen. Bei gleichem Tabellennamen gewinnt die zuletzt gelistete Datei. Wirkt nach dem Speichern von
  `settings.json` ohne Neustart. Siehe [Bedienung](usage.md#fieldbyname-und-formulare).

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
- OK speichert nur noch die Werte der Seite: die Betriebsart der laufenden Delphi-Version, 19 Optionen in der
  Registry und fünf in `settings.json` (`index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`,
  `completion.exclude`, `completion.chainProposals`). Früher schrieb jedes OK rund 600 Registry-Werte (auch versteckte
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
- Neu im Abschnitt **IDE**: „Wissen für andere Plugins anbieten“ (Registry-Wert `KnowledgeService`, Vorgabe an; siehe
  [IDE](#ide)).
- Neu im Abschnitt **IDE**, nur in Delphi 12: „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (Registry-Wert
  `CtrlClickAssist`, Vorgabe an; siehe [IDE](#ide)).
- Neu im Abschnitt **IDE**: „Ablauf protokollieren (Log)“. Er schaltet dasselbe Diagnoseprotokoll wie der bisher nur
  von Hand gesetzte Registry-Wert `Diagnose` = 1, jetzt ohne Neustart. OK schreibt `Diagnose` seitdem mit; wer den
  Wert von Hand gesetzt hat, sieht das Häkchen gesetzt.
- Neu im Abschnitt **Vervollständigung**: „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste
  zeigen“. Die Felder dazu blendet dpcc im Code-Insight-Dialog der IDE aus (siehe
  [Code Insight der IDE](#code-insight-der-ide)).
- Startwerte der beiden Schalter: einmal beim ersten Start nach dem Update, an dem die Betriebsart Plugin oder
  Server gilt (in der Betriebsart Aus liest und schreibt dpcc dafür nichts), aus dem Satz von DelphiLSP der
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
    zuerst in der Betriebsart Plugin oder Server startet, liefert also die Startwerte. Die Zeile im Protokoll lautet
    „Startwerte aus den Code-Insight-Optionen der IDE übernommen (einmalig, …): OpenAfterDot = …; CompletionKeywords =
    …“.
- Funktionen der IDE im Satz von dpcc, nur unter **Delphi 13** und nur in den Betriebsarten Plugin und Server: Fehlen in
  `Code Insight\Borland.EditOptions.Pascal` die Werte `Auto-block Completion`, `Block Wrap Style`, `Code Templates`,
  `Auto Complete Templates` oder `Sync Edit Hints`, übernimmt dpcc beim ersten Start einmal den Wert aus dem Satz von
  DelphiLSP.
  - Nur in Lücken: Vorhandene Werte bleiben, ein fehlender Schlüssel wird nicht angelegt.
  - Ohne Merker `IdeSet`: Der Wert gehört danach dem Nutzer, Aus dreht ihn nicht zurück.
  - Erledigt hält der Merker `IdeAdopted 37.0 IdeFeatures` fest, auch wenn nichts fehlte. In der Regel ist der Satz
    voll belegt; dann steht im Protokoll „IDE-Funktionen: im Satz von dpcc nichts zu übernehmen“.
- **Delphi 12**: Dafür schreibt dpcc nichts. In Delphi 12 bleibt DelphiLSP auch in den Betriebsarten Plugin und Server
  der Manager (und nennt dpcc als Optionssatz den von DelphiLSP); Blockvervollständigung und Vorlagen folgen dort also
  ohne Übernahme den Werten, die man für DelphiLSP eingestellt hat (siehe [Code Insight der
  IDE](#code-insight-der-ide)). Merker, die frühere Fassungen unter Delphi 12 für
  `Code Insight\Borland.EditOptions.Pascal` angelegt haben, räumt dpcc beim nächsten Start auf (Wert zurück bzw.
  gelöscht, wenn es ihn vorher nicht gab; im Protokoll „aufgeräumt (alter Ort)“).
- **Delphi 12, Betriebsarten Plugin und Server**: Seit dieser Fassung bleibt der Code-Insight-Manager DelphiLSP (siehe
  [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)). War bisher `dpcc.CodeInsight` eingetragen,
  stellt dpcc beim nächsten Start auf DelphiLSP zurück (wirkt nach einem weiteren Neustart) und schaltet im Satz von
  DelphiLSP „Automatisch aufrufen“ und „Code-Parameter“ aus. Sein Merker für den Anbieter entfällt.
- **Betriebsart Server**: Seit dieser Fassung startet das Plugin `dpcc.LspServer.exe` selbst und zeigt die Fenster
  von dpcc. Die Umleitung von `DelphiLSP.exe` und die eigenen Code-Insight-Optionen der früheren Betriebsart Server
  gibt es nicht mehr. Den Stand der früheren Betriebsart Server überführt dpcc beim ersten Start einmal (siehe
  [Umschalten](#umschalten) und [LSP-Server](lsp-server.md#was-sich-geändert-hat)).
- `usage.json` liegt seit dieser Fassung nach derselben Regel wie `settings.json` (siehe [Ablage](#ablage)); für
  normale Nutzer ist das derselbe Ort wie bisher, `%APPDATA%\dpcc`.
- „Unit automatisch in uses eintragen“ liegt seit dieser Fassung als `completion.autoUses` in `settings.json` statt
  als Registry-Wert `AutoUses`, weil auch `dpcc.LspServer.exe` sie liest. Einen vorhandenen Registry-Wert überträgt
  dpcc beim ersten Start einmal in die Datei, in jeder Betriebsart und ohne dass man die Seite öffnet (im Protokoll
  „Einstellungen: AutoUses aus der Registry nach settings.json übernommen (completion.autoUses)“). Steht der Schlüssel
  schon in der Datei, gilt er, und dpcc überträgt nichts. Der Registry-Wert bleibt liegen und wird nicht mehr
  geschrieben.
- Alle Optionen der Seite sind seit dieser Fassung in den Betriebsarten Plugin und Server bedienbar (bisher waren
  die meisten in Server grau); in Aus bleiben sie grau (siehe [Die Seite](#die-seite)).
- „Unvollständige Eigenschaften abschließen“ (`Finish properties`) liegt für alle Anbieter gemeinsam unter
  `<Basis>\Class Completion`; dpcc fasst es nicht an.

## Ablage

| Ort | Inhalt |
|---|---|
| `HKCU\Software\dpcc\IdePlugin` | alle Optionen der Seite außer `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` und `completion.chainProposals`, darunter `OpenAfterDot` („Nach dem Punkt automatisch öffnen“). Dazu die Merker der einmaligen Übernahme aus der IDE (`IdeAdopted OpenAfterDot`, `IdeAdopted CompletionKeywords`, `IdeAdopted 37.0 IdeFeatures`, DWORD 1; siehe [Nach dem Update](#nach-dem-update)) und die Merker `IdeAdopted <Version> TooltipMarkers` und `IdeAdopted <Version> ServerProcess` (DWORD 1; siehe [Merker und Rückweg](#merker-und-rückweg)); OK schreibt sie nicht. Schalter und Zahlen als DWORD (Schalter 0/1), Auswahlen als Text (`CompletionListMode`: `filter`, `all`, `rest`; `PopupLook`: `intense`, `subtle`, `plain`; die Betriebsart je Version als `OperatingMode 23.0` bzw. `OperatingMode 37.0`: `off`, `plugin`, `server`). Der frühere Hauptschalter `Enabled` (DWORD, für alle Versionen gemeinsam) wird nur noch gelesen, siehe unten. Dazu die Merker für die IDE-Schalter (unten) und `PathOverrideBackup` von `Tools\IdePath.ps1`. Nur gelesen, nie geschrieben: der Support-Schalter `LogNames` (siehe [Fehlersuche](troubleshooting.md)), `FpuGuard` (DWORD, Gleitkomma-Schutz in Delphi 12: 1 = an, 0 = aus, fehlt = an; die Umgebungsvariable `DPCC_FPUGUARD` hat Vorrang; siehe [Fehlersuche](troubleshooting.md#gleitkomma-schutz-delphi-12)) und `DeclareLocal` (DWORD, „Lokale Variable aus Zuweisung deklarieren“ für Alt+Eingabe und den Listeneintrag „var Name: Typ anlegen“, dazu die Deklaration nicht bekannter Parameternamen bei „Argumente vorbelegen“: 1 = an, 0 = aus, fehlt = an; wirkt ohne Neustart; siehe [Bedienung](usage.md#lokale-variable-aus-zuweisung-deklarieren)). `Diagnose` („Ablauf protokollieren (Log)“) gehört seit dieser Fassung zu den Werten der Seite; OK schreibt ihn als 0 oder 1, ein von Hand gesetzter Wert gilt weiter. Alte Werte der fest eingestellten und der entfernten Optionen bleiben liegen, wirken aber nicht; dpcc schreibt sie nicht mehr. |
| `%APPDATA%\dpcc\settings.json` | `index.extraSourceFolders`, `completion.keywords`, `completion.autoUses`, `completion.exclude` und `completion.chainProposals` (alle von der Seite) und `hints.xmlDocMaxLines`, `completion.fieldNameRoutines`, `completion.schemaFiles` (nur in der Datei einstellbar, siehe [Fest eingestellte Werte](#fest-eingestellte-werte)). Fehlt `completion.keywords` in der Datei, gilt ein Registry-Wert `CompletionKeywords`, sonst an. Fehlt `completion.autoUses`, überträgt dpcc beim Start einen Registry-Wert `AutoUses` einmal in die Datei (siehe [Nach dem Update](#nach-dem-update)); ohne ihn gilt an. Der Sprachserver von dpcc (der eingebaute wie `dpcc.LspServer.exe`) liest die Datei selbst. dpcc liest `hints.xmlDocMaxLines`, `completion.fieldNameRoutines` und `completion.schemaFiles` nur und schreibt die Schlüssel nie; fehlt `hints.xmlDocMaxLines` in der Datei, gilt ein Registry-Wert `XmlDocMaxLines` einer älteren Version, sonst 0. Andere Schlüssel der Datei fasst dpcc nicht an. Ein alter Wert `hints.xmlDocExpand` bzw. `hints.xmlDocFull` bleibt ohne Wirkung. |
| `%APPDATA%\dpcc\settings-history.json` | nur aus älteren Versionen: frühere Stände der Einstellungen. dpcc schreibt und liest die Datei nicht mehr; sie kann gelöscht werden. |
| `%APPDATA%\dpcc\usage.json` | Verlauf der lernenden Gewichtung. Der Ort folgt derselben Regel wie `settings.json` (Umgebungsvariable `APPDATA`); fehlt sie, hält dpcc den Verlauf nur im Speicher. |
| `%APPDATA%\dpcc\favorites.json` | angeheftete Favoriten |

Eine unbrauchbare `usage.json` oder `favorites.json` legt dpcc als `….defekt` daneben und beginnt leer. Eine
gesperrte Datei überschreibt es nicht.

Der Sprachserver von dpcc liest in `settings.json` außerdem `delphiVersion` und `rtlSourcePath`, die vor allem in
anderen Editoren als Delphi zählen (siehe
[LSP-Server › Delphi-Version und Installation](lsp-server.md#delphi-version-und-installation)). Die Seite zeigt sie
nicht, und dpcc schreibt sie nie. Für das Plugin in Delphi 12 und 13 ändert sich nichts: Dort bestimmt die IDE die
Delphi-Version, und `rtlSourcePath` gilt nur, wenn der Server keine Delphi-Installation findet.

Betriebsart beim ersten Start einer Version:

- Hat die Delphi-Version noch keinen eigenen Wert `OperatingMode <Version>`, gilt das frühere `Enabled`: 0 → Aus,
  jeder andere Wert → Plugin. Fehlt auch `Enabled`, gilt Server (siehe unten). Ein unlesbarer Wert zählt wie ein
  fehlender. Ein gespeichertes `OperatingMode <Version>` gilt unverändert; bestehende Installationen behalten ihren
  Stand.
- Das Ergebnis schreibt dpcc beim ersten Start sofort unter dem Namen der Version. `Enabled` bleibt danach
  unverändert liegen und wird nicht mehr geschrieben.
- Gibt es weder einen eigenen Wert noch `Enabled` (erster Start nach der Installation), gilt Server, und dpcc
  richtet die IDE ein wie nach „Server“ mit OK. In Delphi 13 stellt es den Code-Insight-Anbieter der IDE auf dpcc
  (`dpcc.CodeInsight`) und setzt die
  [Schalter](#schalter-in-den-betriebsarten-plugin-und-server); das wirkt nach dem Neustart von Delphi, und der
  Reiter **dpcc** des Meldungsfensters sagt es („dpcc hat den Code-Insight-Anbieter der IDE auf dpcc umgestellt;
  wirkt nach dem Neustart von Delphi.“). In Delphi 12 bleibt der Anbieter DelphiLSP; dpcc stellt nur die Schalter,
  die die IDE erst beim nächsten Start liest („Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (…). Die
  IDE liest sie erst beim nächsten Start von Delphi 12; bis dahin gelten die bisherigen.“). Im Protokoll:
  „Betriebsart für Delphi <Scope>: kein gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server“ und
  „IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe Server“.
- Findet dpcc `dpcc.LspServer.exe` nicht, ist Server nicht wählbar, und es gilt wie bisher Plugin: dpcc stellt den
  Anbieter auf dpcc, das wirkt nach dem Neustart von Delphi (in Delphi 12 bleibt der Anbieter DelphiLSP; dpcc stellt
  nur die Schalter, die ebenfalls nach dem Neustart gelten). Im Protokoll: „Betriebsart für Delphi <Scope>: kein
  gespeicherter Wert und kein früherer Hauptschalter, Vorgabe Server nicht wählbar (dpcc.LspServer.exe nicht
  gefunden), deshalb Plugin“ und „IDE-Kontext: erster Start ohne gespeicherte Betriebsart, Vorgabe Plugin“.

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
| Aus | DelphiLSP (Vorgabe der IDE) oder ein anderer Anbieter | keine Fenster, kein Sprachserver | Es dreht zurück, was es selbst geändert hatte. Die Werte, die DelphiLSP braucht, prüft es nur und schreibt das Ergebnis ins Protokoll. |
| Plugin | Delphi 13: dpcc (`dpcc.CodeInsight`); Delphi 12: DelphiLSP (`Borland.CodeInsight.LSP.Pascal`) | eingebauter Sprachserver, eigene Liste, Tooltip und Parameter-Hint; in Delphi 12 neben DelphiLSP | Es setzt die Schalter aus der Tabelle [Schalter in den Betriebsarten Plugin und Server](#schalter-in-den-betriebsarten-plugin-und-server). In Delphi 12 stellt es einen anderen Anbieter auf DelphiLSP zurück, nie auf dpcc. |
| Server | wie Plugin | `dpcc.LspServer.exe` als eigener Prozess, vom Plugin gestartet (ohne die EXE der eingebaute Sprachserver); dieselben Fenster wie Plugin | Dasselbe wie in Plugin. Ein Wechsel zwischen Plugin und Server schreibt nichts an der IDE. |

Für diese Schalter gibt es keine Open Tools API: Sie stehen in der Registry der IDE und werden beim Start der IDE
gelesen. dpcc liest und schreibt sie dort, versionsneutral über den Basisschlüssel der laufenden IDE.

### Umschalten

- **Plugin** oder **Server** mit OK, während Aus galt: dpcc stellt den Anbieter der IDE auf dpcc (`Insight Manager` =
  `dpcc.CodeInsight`) und setzt die Schalter. Der vorige Anbieter bleibt gemerkt. In Delphi 12 setzt es nur die
  Schalter; der Anbieter bleibt DelphiLSP (ein anderer geht ohne Merker auf DelphiLSP).
- **Aus** mit OK, während Plugin oder Server galt: dpcc stellt den Anbieter zurück (auf den gemerkten, sonst auf
  DelphiLSP) und dreht seine übrigen Änderungen zurück; danach stehen die Werte von vor dpcc wieder. In Delphi 12 ist
  der Anbieter schon DelphiLSP; zurück gehen nur die Schalter. Ein laufendes `dpcc.LspServer.exe` beendet dpcc.
- **Zwischen Plugin und Server**: Für die IDE ändert sich nichts; dpcc schreibt weder Anbieter noch Schalter noch
  Merker. In Delphi 13 gilt der Wechsel mit OK sofort: dpcc beendet den laufenden Sprachserver und startet den
  anderen, ohne dass die IDE wartet. Bis dahin lautet der Satz „… es antwortet noch …, bis dpcc diesen Sprachserver
  beendet.“ In Delphi 12 gilt der Wechsel nach dem Neustart (siehe unten).
- Von oder zu **Aus** wechselt in Delphi 13 der Anbieter. Das wirkt mit OK sofort, wenn das Feld
  „Code Insight-Manager“ der IDE im selben Dialog mitgegangen ist (siehe [Beide Stellen im
  Optionsdialog](#beide-stellen-im-optionsdialog)), sonst nach dem Neustart von Delphi: wenn die Code-Insight-Seite
  der IDE im selben Dialog nicht mit der Sprache Delphi angezeigt wurde.
- In **Delphi 12** gilt jeder Wechsel der Betriebsart erst nach dem Neustart von Delphi 12: Die IDE liest ihre
  Code-Insight-Optionen nur beim Start. OK speichert die Wahl und schreibt die Registry für den nächsten Start; die
  Sitzung arbeitet bis dahin in der Betriebsart weiter, mit der sie begann (Fenster und Sprachserver von dpcc
  bleiben, wie sie sind). Der Reiter **dpcc** sagt es mit einer Zeile („Betriebsart Server gilt nach dem Neustart von
  Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Plugin.“); wählt man wieder die Betriebsart vom
  Start, steht dort, dass kein Wechsel mehr aussteht („Betriebsart Plugin gewählt: Das ist die Betriebsart, in der
  dpcc seit dem Start von Delphi 12 arbeitet; es steht kein Wechsel mehr aus.“). Der Anbieter wechselt in Delphi 12
  nie (immer DelphiLSP).
- **Wer gerade antwortet**, steht als gemessener Satz im Reiter **dpcc** und auf der Seite unter der
  [Betriebsart](#betriebsart): einmal nach dem Start von Delphi, danach nur, wenn sich der Satz ändert: wenn der
  Sprachserver von dpcc läuft, wenn `dpcc.LspServer.exe` von selbst endet („… dpcc.LspServer.exe (PID n) ist beendet,
  dpcc startet es mit der nächsten Anfrage neu.“) oder nach OK. Solange der Sprachserver gerade startet, schreibt
  dpcc den Satz nicht in den Reiter. Es gibt dafür kein Fenster und kein Kennzeichen in der Liste. In `dpcc.log`
  steht derselbe Satz auf Deutsch („Betriebsart: Server gewählt; es antwortet …“); mit „Ablauf protokollieren (Log)“
  steht im Diagnoseprotokoll zusätzlich eine Zeile mit allen Angaben („Betriebsart in Delphi 12 (23.0): gewählt
  Server, wirksam Server; Sprachserver von dpcc läuft (dpcc.LspServer.exe); dpcc.LspServer.exe läuft (PID n)
  (gefunden); DelphiLSP läuft (PID n); Fall passt“).
- Musste dpcc in **Delphi 12** schon beim Start Optionen der IDE schreiben (erster Start nach der Installation,
  Altbestand), hat die IDE sie für diese Sitzung bereits gelesen. Das Meldungsfenster nennt sie dann wie nach OK
  („Delphi 12: dpcc hat Code-Insight-Optionen der IDE umgestellt (…). Die IDE liest sie erst beim nächsten Start von
  Delphi 12; bis dahin gelten die bisherigen.“).
- **Stand der früheren Betriebsart Server** (aus der Zeit der Umleitung von `DelphiLSP.exe`): Beim ersten Start mit
  dieser Fassung überführt dpcc ihn einmal je Delphi-Version und Registry-Profil; die Betriebsart bleibt Server.
  - **Delphi 12**: dpcc stellt die sechs Code-Insight-Optionen um, die die frühere Betriebsart Server eingeschaltet
    hatte: „Automatisch aufrufen“, „Code-Parameter“ und die drei Kurzhinweise gehen auf `False` (die Ziele aus
    [Schalter in den Betriebsarten Plugin und Server](#schalter-in-den-betriebsarten-plugin-und-server)),
    „Programmierhilfe“ geht auf den Wert von vor dpcc zurück. Eine Zeile im Reiter **dpcc** nennt sie („Delphi 12:
    dpcc hat Code-Insight-Optionen der IDE umgestellt (Auto Invoke, Auto Code Parameters, Help Insight, Declaration
    Information, ToolTip Watches, Auto Code Completions). Die IDE liest sie erst beim nächsten Start von Delphi 12;
    bis dahin gelten die bisherigen.“). Sie wirken also nach einem weiteren Neustart; beim zweiten Start kommt die
    Zeile nicht mehr. Passt ein Wert schon, schreibt dpcc ihn nicht, und die Zeile nennt ihn nicht.
  - **Delphi 13**: dpcc stellt den Anbieter auf dpcc („dpcc hat den Code-Insight-Anbieter der IDE auf dpcc
    umgestellt; wirkt nach dem Neustart von Delphi.“) und setzt die Schalter wie in Plugin.
  - Die Merker behalten den Wert von vor dpcc: „Aus“ stellt ihn wieder her.
  - Erledigt hält der Merker `IdeAdopted <Version> ServerProcess` fest. Im Protokoll: „IDE-Kontext: Betriebsart
    Server arbeitet wie Plugin (einmalig geprüft): Die Umleitung von DelphiLSP gibt es nicht mehr, dpcc startet
    dpcc.LspServer.exe selbst; die Optionen der IDE stehen wie in der Betriebsart Plugin“.
- **Beim Start von Delphi** richtet sich die Betriebsart nach dem gewählten Anbieter. Delphi 13: Ist dpcc gewählt,
  gilt Plugin; eine gespeicherte Betriebsart Server bleibt Server. Ist ein anderer Anbieter gewählt (auch DelphiLSP),
  gilt Aus; hatte dpcc den Anbieter gestellt, sagt das Meldungsfenster es („Der Code-Insight-Anbieter ist nicht mehr
  dpcc (in den Optionen der IDE geändert oder von der IDE zurückgeschrieben); dpcc ist aus (Betriebsart Aus). Zum
  Einschalten auf der Seite dpcc die Betriebsart Plugin oder Server wählen.“). Ausnahmen: der erste Start ohne
  gespeicherten Wert (dann gilt, gleich welcher Anbieter gewählt ist, die Vorgabe Server, ohne `dpcc.LspServer.exe`
  Plugin; siehe [Ablage](#ablage)) und die einmalige Überführung der früheren Betriebsart Server (oben). Delphi 12:
  Eine gespeicherte Betriebsart Plugin oder Server bleibt mit DelphiLSP (oder ohne Eintrag) stehen; ist dort dpcc
  eingetragen, gilt Plugin (eine gespeicherte Betriebsart Server bleibt Server), und dpcc stellt den Anbieter zurück
  auf DelphiLSP (wirkt nach dem nächsten Neustart); ein anderer Anbieter heißt Aus.
- **In den Optionen der IDE** (Code Insight) einen Anbieter wählen: dpcc → Plugin (eine gewählte Betriebsart Server
  bleibt Server); ein anderer Anbieter, während Plugin oder Server gilt → Aus. In Delphi 12 gilt dpcc als Wunsch nach
  Plugin bzw. Server (der Anbieter geht nach dem Dialog zurück auf DelphiLSP, wirksam nach dem Neustart), und
  DelphiLSP, während Plugin oder Server gilt → die Betriebsart bleibt. Meldet die IDE die Wahl an dpcc,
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
  Die übrigen Schalter liest sie weiter erst beim nächsten Start.
- Die Hinweise stehen im eigenen Reiter **dpcc** des Meldungsfensters (Ansicht › Tool-Fenster › Meldungen), nicht im
  Reiter „Erzeugen“, den der nächste Build leert.
- Weil die IDE mit OK ihre Editoroptionen aus dem Speicher zurückschreibt, schreibt dpcc erst nach dem Dialog, prüft
  danach gegen und schreibt beim Beenden von Delphi den gewollten Stand noch einmal. Das gilt auch für Rückwege ohne
  Merker (Aus, Tooltip aus): Steht beim Beenden wieder genau der Wert von vor dem Rückweg (die IDE hat
  ihren Speicher zurückgeschrieben; gesehen in Delphi 12 nach einem OK im Optionsdialog), schreibt dpcc den Rückweg
  erneut; im Protokoll „IDE-Kontext beim Beenden: Rückweg erneut geschrieben …“. Steht dort ein anderer Wert, bleibt
  er.
- Dasselbe gilt, wenn man im Code-Insight-Dialog der IDE dpcc oder einen anderen Anbieter wählt und mit OK bestätigt:
  Die IDE schreibt danach ihre Editoroptionen aus dem Speicher zurück und kann Werte von dpcc überschreiben. dpcc prüft
  deshalb nach dem Schließen des Optionsdialogs noch einmal nach (sobald kein modales Fenster mehr offen ist,
  höchstens 10 Minuten lang) und schreibt überschriebene Werte erneut, wie nach OK auf der Seite dpcc. Die Reparatur
  beim Beenden von Delphi bleibt.
- Kommt der Wechsel auf dpcc trotzdem nicht an (die IDE hat ihre Wahl zurückgeschrieben), ist dpcc beim nächsten
  Start aus, und das Meldungsfenster sagt es. Dann die Betriebsart Plugin oder Server erneut wählen oder dpcc in den
  Optionen der IDE wählen.
- Jede Entscheidung steht als eine Zeile im Protokoll, etwa „IDE-Kontext (Start): dpcc.CodeInsight → dpcc an;
  Betriebsart Server; …“ (in der Betriebsart Aus „… → dpcc aus; Betriebsart Aus; …“) bzw. „IDE-Kontext
  (Hauptschalter an): … → dpcc an; Betriebsart Plugin (geändert); Anbieter → dpcc.CodeInsight (wirkt nach dem
  Neustart); gesetzt: …“. Der Anlass in Klammern heißt im Protokoll weiter „Hauptschalter an“ (Plugin),
  „Hauptschalter aus“ (Aus) bzw. „Betriebsart Server“. Ein Wechsel auf der Seite steht zusätzlich als „IDE-Kontext:
  Betriebsart mit OK umgestellt: Aus → Server“ (in Delphi 12 „IDE-Kontext: Betriebsart mit OK gewählt: Aus → Server
  (Delphi 12: gilt nach dem Neustart; die Sitzung arbeitet weiter in der Betriebsart Aus)“), eine Wahl im
  Code-Insight-Dialog als „IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt“ bzw. „… anderer Anbieter …“.
- Welchen Sprachserver dpcc startet, sagt beim Anmelden die Zeile „Sprachserver von dpcc: startet bei Bedarf
  (Betriebsart Server, dpcc.LspServer.exe als eigener Prozess); die Umleitung von DelphiLSP gibt es nicht mehr“
  (siehe [LSP-Server](lsp-server.md#protokoll)).
- In Delphi 12 lauten die Zeilen in den Betriebsarten Plugin und Server „IDE-Kontext (Start):
  Borland.CodeInsight.LSP.Pascal → dpcc an (Delphi 12: Manager bleibt DelphiLSP); Betriebsart Plugin; …“ und „Code
  Insight für Delphi-Dateien: gewählt „Borland.CodeInsight.LSP.Pascal“, dpcc an Index n von m (Delphi 12,
  Betriebsart Plugin: so vorgesehen, dpcc arbeitet daneben)“, in Server mit „Betriebsart Server“. Eine Wahl im
  Code-Insight-Dialog steht dort als „IDE-Kontext: dpcc im Code-Insight-Dialog der IDE gewählt (Delphi 12: dpcc
  arbeitet, der Anbieter bleibt DelphiLSP; wirkt nach dem Neustart von Delphi 12)“ bzw. „IDE-Kontext: Delphi 12,
  Betriebsart Plugin bleibt (DelphiLSP ist dort der Anbieter)“.

### Beide Stellen im Optionsdialog

dpcc lässt sich in Tools › Optionen an zwei Stellen umschalten: im Feld „Code Insight-Manager“ der IDE (Editor ›
Sprache, Sprache Delphi, Reiter Code Insight) und mit der Betriebsart auf der Seite dpcc (Drittanbieter › Code Completion - dpcc).
Solange der Dialog offen ist, gleichen sich beide ab; es gilt die zuletzt gemachte Änderung:

| Änderung | Die andere Stelle zeigt (Delphi 13) | Delphi 12 |
|---|---|---|
| Seite dpcc: Plugin oder Server | Feld: dpcc | Feld bleibt, wie es ist: dpcc setzt das Feld der IDE in Delphi 12 nicht (die Wahl gilt mit OK über die Registry, nach dem Neustart) |
| Seite dpcc: Aus | Feld: war dpcc gewählt, der Anbieter von vor dpcc (gemerkt, sonst Delphi (Sprachserverprotokoll)); sonst bleibt es | Feld bleibt, wie es ist |
| Feld: dpcc | Seite dpcc: Plugin; war Server gewählt, bleibt Server | Seite dpcc: Plugin (Server bleibt Server); nach dem Dialog stellt dpcc den Anbieter zurück auf DelphiLSP (wirkt nach dem Neustart) |
| Feld: Delphi (Sprachserverprotokoll), während auf der Seite Plugin oder Server gewählt ist | Seite dpcc: Aus | Seite dpcc: die Betriebsart bleibt |
| Feld: ein anderer Anbieter (auch DelphiLSP aus Aus) | Seite dpcc: Aus | ebenso |

- Das Feld folgt in Delphi 13, sobald die Sprache Delphi gewählt ist (die IDE öffnet die Seite mit „Vorgabe“). Lädt
  die IDE ihr Feld beim Anzeigen neu, setzt dpcc es sofort wieder auf den Stand der letzten Änderung.
- Mit **OK** übernimmt die IDE ihr Feld; die Seite dpcc speichert dieselbe Betriebsart. Öffnet man den Dialog danach
  wieder, zeigen beide Stellen den gewählten Stand. In **Delphi 13** stellt die IDE den Anbieter damit sofort um, ohne
  Neustart von Delphi; ein Hinweis „… wirkt nach dem Neustart“ erscheint dann nicht. Je Richtung (für Plugin
  gemessen am 30.11.2026 in Delphi 13; Server arbeitet für die IDE gleich):
  - **Von Aus auf Plugin oder Server**: Liste, Parameter-Hint und Tooltip von dpcc gehen sofort, der Sprachserver von
    dpcc startet (Protokoll „Sprachserver: eingebaut gestartet“ bzw. „Sprachserver: dpcc.LspServer.exe gestartet
    (PID n), …“). Ein schon laufendes `DelphiLSP.exe` lässt die IDE weiterlaufen bzw. startet es für das offene
    Projekt noch einmal; dpcc benutzt es nicht, es endet beim Schließen der Projektgruppe bzw. beim Beenden.
  - **Zwischen Plugin und Server**: Das Feld ändert sich nicht. dpcc beendet den laufenden Sprachserver und startet
    den anderen.
  - **Auf Aus**: Liste, Parameter-Hint und Tooltip von dpcc sind sofort aus; die IDE arbeitet mit `DelphiLSP.exe`.
    Ein laufendes `dpcc.LspServer.exe` beendet dpcc (Protokoll „Sprachserver: dpcc.LspServer.exe wird beendet
    (Betriebsart Aus)“).
  - Der eingebaute Sprachserver und `dpcc.LspServer.exe` arbeiten nie gleichzeitig (siehe
    [LSP-Server](lsp-server.md#gegenseitiger-ausschluss)).
- **Delphi 12** übernimmt das Feld mit OK zwar (es zeigt danach den neuen Anbieter), stellt aber nicht vollständig
  um: Nach Aus → Plugin mit OK zeigte es weiter seine
  eigene Liste über DelphiLSP (Fenster `KibitzWindow`), erst nach dem Neustart die Liste von dpcc (gemessen am
  30.11.2026, als dpcc in Delphi 12 noch Manager wurde). Seit dieser Fassung bleibt der Anbieter in Delphi 12 deshalb
  in allen Betriebsarten DelphiLSP (siehe [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12)); ein
  Wechsel der Betriebsart braucht dort keinen Wechsel des Felds. Wählt man im Feld selbst einen anderen Manager und
  OK, stellt Delphi 12 für diese Sitzung halb um (im Protokoll ggf. „Abgleich Code-Insight-Manager: Delphi 12
  übernimmt das Feld „…“ mit OK, stellt aber erst nach dem Neustart vollständig um“); dpcc stellt dpcc wieder auf
  DelphiLSP zurück (nach dem Neustart).
  Weil ein Wechsel der Betriebsart in Delphi 12 erst nach dem Neustart gilt, setzt dpcc das Feld dort im offenen
  Dialog gar nicht mehr (siehe unten); es bleibt die Richtung Feld → Seite. Auch der Sprachserver von dpcc stoppt oder
  startet bei einem Wechsel nicht: Die Sitzung bleibt bis zum Neustart in der Betriebsart vom Start (siehe
  [Umschalten](#umschalten)).
- Konnte das Feld nicht mitgehen, wirkt in Delphi 13 ein Wechsel von oder zu Aus erst nach dem Neustart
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

### Schalter in den Betriebsarten Plugin und Server

Ort, wenn nicht anders genannt: die Orte der Betriebsarten Plugin und Server unter `HKCU\<Basis>\Code Insight` (siehe
[Orte der Schlüssel je Version](#orte-der-schlüssel-je-version)). Unter Delphi 12 ist das der Satz von DelphiLSP
(`Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`), den die IDE dort mit DelphiLSP als Manager liest; unter
Delphi 13 jeder vorhandene aus `Borland.EditOptions.Pascal` und `Borland.EditOptions.Borland.CodeInsight.LSP.Pascal`.

| Option der IDE | Registry-Wert | Soll Delphi 13 | Soll Delphi 12 | Wann | Grund |
|---|---|---|---|---|---|
| Code-Insight-Anbieter für Delphi | `Insight Manager` (unter `Editor\Source Options\Borland.EditOptions.Pascal`) | `dpcc.CodeInsight` | – (bleibt `Borland.CodeInsight.LSP.Pascal`; steht dort `dpcc.CodeInsight`, bei Plugin oder Server mit OK auch ein anderer, stellt dpcc ihn ohne Merker auf DelphiLSP) | immer | Delphi 13: dpcc bedient Delphi-Dateien selbst. Delphi 12: siehe [Plugin und Server in Delphi 12](#plugin-und-server-in-delphi-12). |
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
schreibt, bekommt einen Merker mit dem Wert davor; Aus dreht ihn zurück (siehe
[Merker und Rückweg](#merker-und-rückweg)). Plugin und Server stellen dieselben Werte; ein Wechsel zwischen ihnen
schreibt nichts. Die IDE liest die Werte erst beim nächsten Start von Delphi.
`Error Insight` und `ErrorInsightLevel` fasst dpcc in keiner Version an.

Help Insight zur Laufzeit: Unabhängig vom Registry-Wert verbirgt dpcc das Fenster von Help Insight der IDE, sobald es
sichtbar wird, solange die Betriebsart Plugin oder Server gilt und entweder „Eigener Tooltip …“ an ist (dann immer)
oder das Popup der Vervollständigung von dpcc offen ist (dann auch bei ausgeschaltetem eigenem Tooltip, damit das
Fenster die Liste nicht verdeckt). Das wirkt sofort, ohne Neustart von Delphi; in der Betriebsart Aus verbirgt dpcc
das Fenster nicht. Das erste Verbergen je Sitzung steht im Protokoll („Help Insight der IDE: Fenster
THelpInsightWindow verborgen …“), mit „Ablauf protokollieren (Log)“ jedes mit Grund. Beim Start steht außerdem eine
Zeile „Help Insight in der Registry (…)“ mit dem gelesenen Wert an den Orten von DelphiLSP,
`Borland.EditOptions.Pascal` und `Borland.EditOptions.HTML`.

### Code Insight der IDE

Gilt in den Betriebsarten Plugin und Server, wenn unter **Tools › Optionen › Editor › Sprache › Code Insight** dpcc
als Anbieter gewählt ist (Delphi 13). Was dpcc selbst macht, stellt man auf der Seite dpcc ein; im Dialog der IDE
blendet dpcc diese Felder aus. Was die IDE allein macht, bleibt dort. Die Betriebsart Aus ändert sich dadurch nicht:
Dort ist DelphiLSP gewählt, und der Dialog zeigt dessen Felder.

In Delphi 12 gilt die Tabelle nur, solange dpcc noch als Anbieter eingetragen ist (Altbestand bis zum Neustart). In
den Betriebsarten Plugin und Server ist dort DelphiLSP gewählt, der Dialog zeigt dessen Felder, und dpcc blendet
nichts aus. „Automatisch aufrufen“ und „Code-Parameter“ stehen dann aus (siehe [Schalter in den Betriebsarten Plugin
und Server](#schalter-in-den-betriebsarten-plugin-und-server)); schaltet man sie dort ein, stellt dpcc sie beim
nächsten Abgleich wieder aus. Was der Schalter „Nach dem Punkt automatisch öffnen“ und der Parameter-Hint von dpcc
regeln, stellt man auf der Seite dpcc ein.

| Feld im Dialog der IDE | Registry-Wert | Geregelt von | Im Dialog |
|---|---|---|---|
| Programmierhilfe | `Auto Code Completions` | bleibt IDE; dpcc stellt es in den Betriebsarten Plugin und Server auf an. Die Liste nach „.“ schaltet „Nach dem Punkt automatisch öffnen“ ab. | sichtbar (keine Abfrage in der Open Tools API) |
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
| Code-Vorlagen vervollständigen | `Code Templates` | bleibt IDE; dpcc ändert es nicht. dpcc zeigt die Vorlagen zusätzlich in seiner Liste („Code-Vorlagen der IDE in der Liste zeigen“). | sichtbar (keine Abfrage) |
| Vorlagen automatisch vervollständigen | `Auto Complete Templates` | bleibt IDE; dpcc ändert es nicht. dpcc zeigt die Vorlagen zusätzlich in seiner Liste („Code-Vorlagen der IDE in der Liste zeigen“). | sichtbar (keine Abfrage) |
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
Werte, die dpcc in den Betriebsarten Plugin und Server stellt (in Delphi 12 Automatisch aufrufen, Code-Parameter,
Tooltips), liest die
IDE wie bei Delphi 13 beim Start; was dpcc beim Wechsel schreibt, gilt nach dem nächsten Start von Delphi.

### Prüfung in der Betriebsart Aus

dpcc prüft beim Start. In der Betriebsart Aus ändert es nichts; in den Betriebsarten Plugin und Server prüft es die
[Schalter](#schalter-in-den-betriebsarten-plugin-und-server), die es selbst setzt. Das Ergebnis steht im Protokoll
und im Abschnitt [IDE](#ide) der Seite. Eigene Code-Insight-Optionen für die Betriebsart Server gibt es nicht mehr.

Betriebsart Aus (mit DelphiLSP, nur geprüft):

| Option der IDE | Registry-Wert | Soll | Grund |
|---|---|---|---|
| Programmierhilfe | `Auto Code Completions` | `True` | Aus: Nach „.“ öffnet keine Liste (siehe [Fehlersuche](troubleshooting.md#nach-dem-punkt-öffnet-keine-liste)). |
| Automatisch aufrufen | `Auto Invoke` | `True` | Aus: Die IDE ruft die Vervollständigung nach „.“ nicht von selbst auf (siehe [Fehlersuche](troubleshooting.md#nach-dem-punkt-öffnet-keine-liste)). |
| Code-Parameter: Automatisch aufrufen | `Auto Code Parameters` | `True` | Aus: kein Parameter-Hint von selbst. |
| Error Insight | `Error Insight` | `True` (fehlt = an) | Aus: Die Fehlermarkierungen von DelphiLSP fehlen im Editor. |

#### Orte der Schlüssel je Version

| | Delphi 12 (BDS 23.0) | Delphi 13 (BDS 37.0) |
|---|---|---|
| Betriebsart Aus (DelphiLSP) | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |
| Betriebsarten Plugin und Server | `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` (derselbe Satz wie Aus) | jeder vorhandene aus `Code Insight\Borland.EditOptions.Pascal` und `Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal` |

Delphi 12: DelphiLSP bleibt dort auch in den Betriebsarten Plugin und Server der Manager und liest seinen eigenen Satz
(zuvor nannte dpcc als Manager denselben Satz, siehe [Code Insight der IDE](#code-insight-der-ide)). dpcc setzt und
prüft in beiden Betriebsarten genau diesen Satz; `Borland.EditOptions.Pascal` fasst es unter Delphi 12 nicht mehr an.
Merker früherer Fassungen für `Borland.EditOptions.Pascal` räumt der nächste Abgleich auf („aufgeräumt (alter Ort)“):
Steht der Wert noch so, wie dpcc ihn schrieb, kommt der Wert davor zurück bzw. wird gelöscht, wenn es keinen gab;
sonst bleibt er, und nur der Merker entfällt. Delphi 13: dpcc setzt und prüft jeden der beiden Orte, den es gibt, und
legt keinen fehlenden an; fehlen beide, nimmt es den Ort von DelphiLSP. Das Fenster von Help Insight verbirgt dpcc
zusätzlich zur Laufzeit (siehe [Schalter in den Betriebsarten Plugin und
Server](#schalter-in-den-betriebsarten-plugin-und-server)).

Plugin und Server stellen dieselben Werte am selben Ort; ein Wechsel zwischen ihnen schreibt nichts. Beispiel für
Delphi 12 (Nutzer mit Programmierhilfe und Code-Parametern aus, Automatisch aufrufen und Tooltips an, „Eigener
Tooltip“ und „Werte beim Debuggen zeigen“ an):

| Wechsel | Programmierhilfe | Automatisch aufrufen | Code-Parameter | Symbol-Insight | Help Insight, Ausdrucksauswertung | Merker danach (Wert des Nutzers) |
|---|---|---|---|---|---|---|
| Aus → Plugin oder Server | bleibt `False` (fasst dpcc nicht an) | `False` | bleibt `False` | `False` | `False` | Automatisch aufrufen, Symbol-Insight, Help Insight, Ausdrucksauswertung |
| Plugin ↔ Server | unverändert | unverändert | unverändert | unverändert | unverändert | unverändert |
| Plugin oder Server → Aus | `False` | zurück auf `True` | `False` | zurück auf `True` | zurück auf `True` | keine |

Ein Merker behält dabei den Wert des Nutzers, auch wenn der Wert zwischendurch wieder so steht. Dazu stellen Plugin
und Server `Auto Invoke Delay` (-1) und `AutoInvokeCompletionOnParameterInsight` (`False`); den Anbieter stellen sie
in Delphi 12 nicht. Ein Start von Delphi in derselben Betriebsart ändert nichts.
Fehlt der geprüfte Schlüssel ganz, steht im Ergebnis „Schlüssel fehlt (IDE-Vorgabe)“; das ist kein Fehler. Die
Protokollzeile lautet etwa
„IDE-Einstellungen: 1 Abweichung: Auto Code Completions; Anbieter „Borland.CodeInsight.LSP.Pascal“, geprüft …“.

### Merker und Rückweg

- Jede Änderung hält dpcc unter `HKCU\Software\dpcc\IdePlugin` fest, je Version getrennt:
  `IdeSet <Version> <Schlüssel>\<Wert>` mit dem geschriebenen Wert und dem Wert davor (oder dass es keinen gab).
- Mit eigenem Registry-Profil (`bds -r <Profil>`) heißen die Merker `IdeSet <Profil> <Version> …`, die Betriebsart
  `OperatingMode <Profil> <Version>` und die Merker der einmaligen Übernahme
  `IdeAdopted <Profil> <Version> IdeFeatures`, `IdeAdopted <Profil> <Version> TooltipMarkers` und
  `IdeAdopted <Profil> <Version> ServerProcess`. Eine IDE mit eigenem Profil liest und ändert die Werte des
  Standardprofils (`BDS`) also nicht. Im Standardprofil bleiben die Namen wie bisher; vorhandene Merker gelten weiter.
  Ältere Merker (siehe unten) gelten nur im Standardprofil.
- Zurückgedreht wird nur, was noch so steht, wie dpcc es geschrieben hat. Hat der Nutzer oder die IDE den Wert
  seither geändert, bleibt er; nur der Merker entfällt. Gab es den Wert vorher nicht, löscht dpcc ihn wieder.
- Ein Merker behält immer den Wert von vor dem ersten Eingriff von dpcc. Ein Wechsel zwischen Plugin und Server
  ändert weder Werte noch Merker. Merker aus früheren Fassungen gelten unverändert weiter; stellt dpcc einen solchen
  Wert neu (etwa bei der Überführung aus der früheren Betriebsart Server), schreibt es den neuen Wert in den Merker
  und behält den Wert davor.
- Ältere Merker (`IdeHelpInsightDisabled …`, `IdeTooltipWatchesDisabled …`) gelten weiter: Beim nächsten Abgleich
  dreht dpcc sie zurück bzw. ersetzt sie durch die neuen.
- Altbestand für Help Insight und Ausdrucksauswertung (einmalig je Version und Profil): Fassungen vor dieser konnten
  `Help Insight` oder `ToolTip Watches` ohne Merker auf `False` zurücklassen. dpcc hatte den Wert in der Betriebsart
  Plugin gestellt; nach einem Wechsel auf Server war der Merker gelöscht, und die IDE schrieb `False` aus ihrem
  Speicher zurück.
  - Findet dpcc beim ersten Abgleich mit dieser Fassung in der Betriebsart Plugin oder Server einen der beiden Werte
    ohne Merker auf `False`, gilt als Wert davor die Vorgabe der IDE (`True`). Es schreibt den Merker „`False`, davor
    `True`“ und arbeitet damit wie sonst: Plugin und Server lassen den Wert stehen (mit eigenem Tooltip), Aus stellt
    `True` wieder her.
  - In der Betriebsart Aus geschieht nichts; die Überführung wartet, bis Plugin oder Server gewählt ist.
  - Erledigt hält der Merker `IdeAdopted <Version> TooltipMarkers` (DWORD 1) fest. Danach gilt ein Wert ohne Merker
    wieder als der des Nutzers.
  - Beim ersten Start ohne gespeicherte Betriebsart setzt dpcc diesen Merker sofort: Dort hat kein früherer Stand
    etwas gestellt, und ein `False` ist der Wert des Nutzers.
  - Im Protokoll: „… Altbestand ohne Merker (Wert davor: Vorgabe der IDE, True): Help Insight, ToolTip Watches“ und
    „IDE-Kontext: Altbestand überführt (einmalig) …“.
  - Wer eine der beiden Optionen schon vor dpcc ausgeschaltet hatte, schaltet sie nach dem Wechsel auf Aus im
    Code-Insight-Dialog der IDE wieder aus.
- Stand der früheren Betriebsart Server (einmalig je Version und Profil): siehe [Umschalten](#umschalten). Erledigt
  hält der Merker `IdeAdopted <Version> ServerProcess` (DWORD 1) fest; beim ersten Start ohne gespeicherte
  Betriebsart setzt dpcc ihn sofort.
- Error Insight und die Strukturhervorhebung schaltet dpcc nie.
- `ErrorInsightLevel` setzt dpcc ebenfalls nicht.
- Vor dem Deinstallieren: Betriebsart Aus, OK, Delphi neu starten. Sonst bleiben in Delphi 13 `dpcc.CodeInsight` als
  Anbieter und in beiden Versionen die Schalter von dpcc stehen (in Delphi 12 etwa „Automatisch aufrufen“ und
  „Code-Parameter“ aus).
- Zusätzlich meldet dpcc einen eigenen Code-Insight-Manager und die Tastenbindung „Code Completion - dpcc“ für
  Strg+Leertaste und Strg+Umschalt+Leertaste an (den Manager auch in Delphi 12, dort ist er aber nicht gewählt).
  Beides baut es beim Entladen wieder ab.
