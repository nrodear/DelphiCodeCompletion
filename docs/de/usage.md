Deutsch | [English](../en/usage.md) | [Français](../fr/usage.md)

# Bedienung

[Übersicht](index.md) › Bedienung

## Tasten im Editor

| Taste | Wirkung |
|---|---|
| Strg+Leertaste | Vervollständigung von dpcc öffnen |
| Strg+Umschalt+Leertaste | Parameterhilfe von dpcc öffnen |
| Alt+Eingabe | Anweisung vervollständigen (siehe [unten](#anweisung-vervollständigen)) |

dpcc belegt diese Tasten mit einer eigenen Tastenbindung („Code Completion - dpcc“). Die ersten zwei nimmt es nur, wenn
es die Datei bedient: Endung `.pas`, `.dpr`, `.dpk` oder `.inc`, Betriebsart Plugin oder Server und die Funktion nicht
von der Sicherung abgeschaltet (siehe [Fehlersuche](troubleshooting.md)). Sonst gehen die Tasten an die IDE. Ebenso
geht ein zweites Strg+Leertaste an die IDE, wenn die Liste von dpcc an derselben Stelle leer blieb, und jedes
Strg+Leertaste, solange die Liste der IDE schon offen ist (siehe [unten](#liste-der-ide-wenn-dpcc-nichts-findet)).
Alt+Eingabe gilt in den Betriebsarten Plugin und Server, in denselben Dateien; in Aus oder mit abgeschaltetem Befehl
bleibt die Taste bei der IDE. In der Standard-Tastaturbelegung von Delphi ist Alt+Eingabe frei.

Weitere Tasten belegt dpcc nicht dauerhaft. Pfeile, Enter, Tab und Esc nimmt es nur, solange eines seiner Fenster
offen ist und die Taste braucht.

## Zusammenspiel mit DelphiLSP

Delphi 12 und 13 leiten automatische Auslöser (Tippen von „.“, „(“, „,“) nur an den Code-Insight-Anbieter weiter,
der in den Optionen der IDE für Delphi gewählt ist. Die Vorgabe der IDE ist DelphiLSP. dpcc arbeitet in einer von
drei Betriebsarten, je Delphi-Version gewählt unter **Tools › Optionen › Drittanbieter › Code Completion - dpcc** (Einzelheiten unter
[Einstellungen](settings.md#betriebsart) und
[Was dpcc an der IDE umstellt](settings.md#was-dpcc-an-der-ide-umstellt)):

- **Plugin** (Vorgabe nur, wenn `dpcc.LspServer.exe` fehlt): Die Liste nach „.“, die Parameterhilfe bei „(“ und „,“,
  Strg+Leertaste, Strg+Umschalt+Leertaste und der Tooltip kommen von dpcc. dpcc stellt die nötigen Schalter der IDE
  selbst; die Liste nach „.“ schaltet „Nach dem Punkt automatisch öffnen“ ab. Der Sprachserver von dpcc läuft in der
  IDE.
  - Delphi 13: dpcc ist der Anbieter. Was dpcc regelt, steht auf der Seite dpcc und ist im Code-Insight-Dialog der
    IDE ausgeblendet (siehe [Code Insight der IDE](settings.md#code-insight-der-ide)).
  - Delphi 12: DelphiLSP bleibt der Anbieter und liefert Error Insight und Strg+Klick. dpcc arbeitet daneben und
    erkennt „.“, „(“ und „,“ im Code selbst (nicht in Kommentar oder Zeichenkette), dazu „<“ und „"“ in XMLDoc (siehe
    [XMLDoc-Kommentare](#xmldoc-kommentare)). Die übrigen Auslöser der IDE („[“, „;“ hinter einem
    übernommenen Konstruktor, „'“ in `FieldByName(`) gibt es dort nicht;
    Strg+Leertaste geht immer. Siehe [Plugin und Server in Delphi 12](settings.md#plugin-und-server-in-delphi-12).
- **Server** (Vorgabe nach der Installation): dieselben Fenster und dieselben Regeln wie Plugin, in Delphi 12 und 13.
  Der Sprachserver läuft aber als eigener Prozess `dpcc.LspServer.exe`, den dpcc selbst startet: Der Index liegt
  außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht mit (siehe
  [LSP-Server](lsp-server.md#betriebsart-server)). Fehlt die EXE, arbeitet der eingebaute Sprachserver. Was diese Doku
  für die Betriebsart Plugin beschreibt, gilt in Server genauso, wenn nichts anderes dabeisteht.
- **Aus**: DelphiLSP ist der Anbieter, dpcc zeigt keine Fenster und startet keinen Sprachserver.
- In Delphi 13 stellt der Wechsel zwischen Aus und Plugin oder Server den Anbieter um. Die Seite dpcc und das Feld
  „Code Insight-Manager“ der IDE (Editor › Sprache › Code Insight) gleichen sich im offenen Dialog ab. Ist das Feld
  mitgegangen, stellt die IDE den Anbieter mit OK sofort um, ohne Neustart. Sonst (die Code-Insight-Seite wurde im
  selben Dialog nicht mit der Sprache Delphi angezeigt) wirkt der Wechsel nach dem Neustart von Delphi; bis dahin gilt
  das Folgende für den alten Anbieter. Zwischen Plugin und Server wechselt Delphi 13 mit OK sofort; an den Optionen
  der IDE ändert dieser Wechsel nichts. Siehe [Beide Stellen im
  Optionsdialog](settings.md#beide-stellen-im-optionsdialog).
- In Delphi 12 bleibt der Anbieter in jeder Betriebsart DelphiLSP; das Feld „Code Insight-Manager“ zeigt dort auch in
  Plugin und Server weiter „Delphi (Sprachserverprotokoll)“. Jeder Wechsel der Betriebsart gilt dort erst nach
  dem Neustart von Delphi 12: OK speichert nur die Wahl, und die Sitzung arbeitet bis dahin vollständig in der
  Betriebsart vom Start weiter. Der Reiter **dpcc** im Meldungsfenster sagt es an („Betriebsart Server gilt nach dem
  Neustart von Delphi 12; bis dahin arbeitet dpcc weiter in der Betriebsart Plugin.“). Siehe
  [Umschalten](settings.md#umschalten).
- Wer gerade antwortet (der eingebaute Sprachserver, `dpcc.LspServer.exe` oder DelphiLSP), sagt ein gemessener Satz
  auf der Seite dpcc und im Reiter **dpcc** (siehe [Einstellungen](settings.md#betriebsart)).
- Die Liste, die beim Tippen eines Namens von selbst aufgeht (nur wenn eingeschaltet, siehe
  [Öffnen beim Tippen](#öffnen-beim-tippen)), kommt von dpcc: Dafür beobachtet dpcc den Editor selbst.

Welcher Anbieter gewählt ist, schreibt dpcc beim Start ins Protokoll (Zeile „Code Insight für Delphi-Dateien:
gewählt …“; in Delphi 12, Betriebsarten Plugin und Server, mit dem Zusatz „so vorgesehen, dpcc arbeitet daneben“).

### Liste der IDE, wenn dpcc nichts findet

Bleibt die Liste nach Strg+Leertaste leer, steht in ihrer Fußzeile „Strg+Leertaste erneut für die Liste der IDE“.
Ein zweites Strg+Leertaste an derselben Stelle öffnet dann die Liste der IDE (DelphiLSP) statt der von dpcc. Leer
heißt hier: nichts gefunden, kein passender Kontext, ein Fehler oder das Zeitlimit des Servers.

- Es gilt nur, wenn der Cursor noch an derselben Stelle steht (Datei, Zeile, Spalte) und dazwischen nichts getippt
  wurde. Esc dazwischen ändert daran nichts, ein Wechsel des Reiters schon.
- Steht die Antwort von dpcc noch aus, fragt ein weiteres Strg+Leertaste wieder dpcc.
- Danach beginnt es von vorn: Das nächste Strg+Leertaste fragt wieder dpcc.
- Von selbst wechselt dpcc nie zur Liste der IDE.
- Ist die Liste der IDE schon offen (etwa nach „.“ von DelphiLSP), gehört Strg+Leertaste ihr. dpcc öffnet dann keine
  zweite Liste daneben.

Die Liste der IDE kommt vom Code-Insight-Anbieter, der in den Optionen der IDE für Delphi gewählt ist (Vorgabe
DelphiLSP). Ist dort dpcc selbst gewählt (Delphi 13, Betriebsarten Plugin und Server), gibt es keine Liste der IDE:
Die IDE ruft auch für ein durchgereichtes Strg+Leertaste wieder dpcc auf, nie DelphiLSP. Der Hinweis in der Fußzeile
entfällt dann, und ein zweites Strg+Leertaste fragt wieder dpcc. In Delphi 12 bleibt DelphiLSP auch in den
Betriebsarten Plugin und Server gewählt; dort öffnet das zweite Strg+Leertaste die Liste von DelphiLSP.

### Wenn dpcc als Anbieter gewählt ist

Ist in den Optionen der IDE dpcc als Code-Insight-Anbieter für Delphi gewählt, fragt die IDE für Strg+Klick und
„Deklaration suchen“ (Alt+↑) nur dpcc. Das ist in den Betriebsarten Plugin und Server unter Delphi 13 der Fall. Mit
DelphiLSP (Vorgabe; in Delphi 12 auch in den Betriebsarten Plugin und Server) springt die IDE wie gewohnt über
DelphiLSP. dpcc ist daran nicht beteiligt; in Delphi 12 hilft es nur nach, wenn die IDE nicht springt (siehe
[Nachhelfen in Delphi 12](#nachhelfen-in-delphi-12)).

- Von einer Verwendung springt dpcc zur Deklaration (bei Methoden die in der Klasse bzw. im interface). Steht die
  Stelle schon auf der Deklaration selbst, geht es zur Implementierung, von dort wieder zurück. Bei Überladungen gilt
  die Variante mit denselben Parametertypen.
- Deklarationen ohne Rumpf (abstrakte Methoden, Methoden eines Interface, `external`): Strg+Klick bleibt dort stehen,
  auch bei Überladungen; es springt nicht zu einer anderen Variante.
- Routinen der Bibliothek (RTL, VCL, zusätzliche Quellordner) bilden Paare wie eigene: vom Aufruf zur Deklaration im
  interface, von dort zum Rumpf im implementation-Teil und zurück, bei Überladungen und Methoden wie `TStringList.Add`
  die passende Variante. Ohne Rumpf (`abstract`, Interface) bleibt es stehen, Units ohne Quelltext haben kein Ziel.
  „Zur Implementierung“ (textDocument/definition) führt von einem Aufruf direkt zum Rumpf, an den Anfang seiner Zeile
  wie bei DelphiLSP.
- `inherited;` ohne Namen springt wie `inherited Name` zur gleichnamigen Methode im Vorfahren.
- Ziele: über Units, Unit-Namen in `uses` (Anfang der Datei), Dateinamen in `{$I …}` bzw. `{$INCLUDE …}` (Anfang der
  eingebundenen Datei; `{$R …}` springt nicht), lokale Variablen und Parameter, Typen, Felder hinter
  Ausdrücken wie `Liste[i].X`, Deklarationen in Include-Dateien und in nicht aktiven Zweigen (`{$IFDEF …}`), Units
  der Bibliothek, die dpcc erst dafür nachlädt (auch Office-Typbibliotheken und WinRT). Bei gleichnamigen Units gilt
  die des eigenen Projekts.
- Kein Ziel, kein Sprung: Units ohne Quelltext (nur aus Packages bekannt), Units, die dpcc nicht findet,
  mehrdeutige Überladungen und `with` mit unbekanntem Typ. Die IDE springt dann nicht; dpcc nennt den Grund im
  Meldungsfenster (Gruppe dpcc), etwa „Unit X liegt nur als Package vor (kein Quelltext)“, „Unit X nicht gefunden“
  oder „„Name“ nicht aufgelöst“. Fehlen Name oder Unit nur, weil der Index noch aufgebaut wird, heißt es statt dessen
  „Kein Sprung: Der Index wird noch aufgebaut. Bitte gleich erneut klicken.“; dpcc wartet dann nicht und springt auch
  nicht nach. Bei anderen Gründen steht während des Aufbaus der Zusatz „Der Index wird noch aufgebaut.“ Dieselbe
  Meldung erscheint nicht mehrfach hintereinander. Jeder Sprung ohne Ziel steht zudem als eine Zeile in `dpcc.log`.
- Bei Strg+Klick gilt die Stelle unter der Maus, bei „Deklaration suchen“ der Cursor.
- Die IDE wartet höchstens 250 ms auf dpcc. Kommt die Antwort später, springt dpcc selbst, sofern dieselbe Datei
  aktiv ist, der Cursor noch im selben Bezeichner steht (dem angeklickten oder dem, in dem er beim Klick stand) und
  die Antwort höchstens 10 Sekunden nach dem Klick eintraf.
- Startet dpcc noch, merkt es sich den Sprung („dpcc startet noch“ im Meldungsfenster) und holt ihn nach, sobald es
  bereit ist, nach denselben Regeln.

Beim ersten Mal je Sitzung nennt das Meldungsfenster, dass dpcc gewählt ist und was dann fehlt: Error Insight
(Fehlermarkierungen im Editor) und die übrigen Dienste von DelphiLSP. Wer sie braucht, wählt die Betriebsart Aus (oder
in den Optionen der IDE wieder DelphiLSP); dpcc ist dann in Delphi 13 mit OK sofort aus, wenn die IDE den Anbieter aus
ihrem Feld „Code Insight-Manager“ übernimmt, sonst ab dem nächsten Start. In Delphi 12 erscheint die Meldung nur
noch in der Sitzung, in der dpcc einen früher eingetragenen Anbieter dpcc auf DelphiLSP zurückstellt; danach kommen
Error Insight und Strg+Klick dort auch in den Betriebsarten Plugin und Server von DelphiLSP.

### Nachhelfen in Delphi 12

In Delphi 12 fragt die IDE für Strg+Klick auch in den Betriebsarten Plugin und Server nur DelphiLSP; kennt DelphiLSP
das Ziel nicht, springt sie nicht. Mit „Strg+Klick: nachhelfen, wenn die IDE nicht springt“ (Seite dpcc, Abschnitt
IDE, Vorgabe an) fragt dpcc bei Strg+Linksklick auf ein Wort im Hintergrund seinen eigenen Sprachserver und springt
selbst, wenn die IDE 0,3 Sekunden nach dem Loslassen der Maustaste noch in derselben Datei an der Klickstelle steht.
Ist die IDE gesprungen, liegt das Ziel an der Klickstelle selbst oder wurde inzwischen neu geklickt oder getippt, tut
dpcc nichts; springt die IDE ausnahmsweise erst nach dpcc, gilt ihr Sprung. „Deklaration suchen“ (Alt+↑) bleibt bei
DelphiLSP. Jeder solche Klick steht mit seinem Ausgang als eine Zeile in `dpcc.log` („Gehe zu Definition: Nachhelfen:
Sprung von dpcc: …“, „… IDE ist selbst gesprungen – nichts getan“, „… kein Ziel (…)“ oder „… verworfen: …“).

## Die Liste

Strg+Leertaste öffnet die Liste am Cursor. Das Wort vor dem Cursor gilt als Anfang des Gesuchten.

Aufbau einer Zeile:

- links die Art als Wort, gedämpft (`procedure`, `function`, `type`, `property` …);
- der Name fett, die getippten Zeichen unterstrichen;
- dahinter die Signatur oder gedämpft ein Detail;
- rechts gedämpft „+“ und der Name der Unit (etwa „+ System.SysUtils“), wenn die Unit noch nicht in `uses` steht,
  und Warnungen als Text, etwa „deprecated“ bei veralteten Deklarationen (`DisposeOf`, `StrLen` aus
  `System.SysUtils`). Bei Überladungen gilt die, deren Signatur die Zeile zeigt.

Die Fußzeile nennt die Tasten oder einen Hinweis.

### Öffnen beim Tippen

Die Einstellung „Beim Tippen öffnen ab Zeichen“ (`completion.autoMinChars`, siehe [Einstellungen](settings.md)) hat
die Vorgabe 0 = aus: Dann öffnet Tippen die Liste nie, wie vor dieser Funktion. Wer sie will, stellt z. B. 5 ein.
Tippt man dann einen Namen ohne Punkt davor, öffnet dpcc die Liste von selbst, sobald das Wort vor dem Cursor so
viele Zeichen hat. Mit weniger Zeichen fragt dpcc den Server gar nicht: Die Liste aller Namen im Gültigkeitsbereich hätte bei kurzem
Anfang oft über tausend Einträge und bräuchte spürbar Rechenzeit.

- Strg+Leertaste öffnet die Liste wie bisher sofort, bei jeder Zahl von Zeichen.
- Ist die Liste offen (auch mit Strg+Leertaste bei weniger Zeichen geöffnet), filtert jedes weitere Zeichen nur;
  Tippen fragt nicht neu.
- Nach „.“ gilt die Schwelle nicht: Die Mitgliederliste kommt wie bisher mit dem Punkt, solange „Nach dem Punkt
  automatisch öffnen“ an ist (Vorgabe). Ist der Schalter aus, öffnet nach „.“ nur Strg+Leertaste die Liste; das wirkt
  nach OK ohne Neustart. Die übrigen Auslöser bleiben unverändert („[“, „(“ hinter einem Namen, „;“ und Enter hinter
  einem übernommenen Konstruktor; in Delphi 12 ohne „[“ und „;“, siehe
  [Zusammenspiel mit DelphiLSP](#zusammenspiel-mit-delphilsp)).
- In Kommentaren (auch `{$…}`), Strings, Zahlen und mitten in einem Wort öffnet Tippen nichts. Findet der Server
  nichts (etwa in einem mehrzeiligen Kommentar), bleibt die Liste ohne Meldung zu.
- In `uses`, nach `raise` und in Attributklammern gilt dieselbe Schwelle; welche Liste kommt, entscheidet wie bei
  Strg+Leertaste der Server. Units, die noch nicht in `uses` stehen („+ Unit“), bietet er weiterhin erst ab
  2 Zeichen an.
- Die feste Verzögerung bis zum Öffnen (150 ms) gilt auch hier: Wer zügig weitertippt, bekommt die Liste erst in
  der Pause, mit dem bis dahin getippten Wort.
- Ist das getippte Wort schon der Name des gewählten Eintrags (etwa `begin`), ist nichts gewählt: Enter bricht die
  Zeile um, statt den Eintrag zu übernehmen. Eine Pfeiltaste wählt den Eintrag.
- Nach Esc öffnet die Liste im selben Wort nicht wieder von selbst.
- In den Platzhaltern einer Vorlage (siehe [Platzhalter](#platzhalter)) und solange die Liste der IDE offen ist,
  öffnet Tippen nichts. In vorbelegten Argumenten öffnet es die Liste wie sonst im Code (siehe
  [Argumente vorbelegen](#argumente-vorbelegen)).
- 0 schaltet das Öffnen beim Tippen ab.

### Tasten in der offenen Liste

| Taste | Wirkung |
|---|---|
| ↑ / ↓ | Auswahl bewegen |
| Bild↑ / Bild↓ | seitenweise bewegen |
| Pos1 / Ende | erster / letzter Eintrag |
| Enter oder Tab | gewählten Eintrag übernehmen |
| Esc | Liste schließen |
| weitertippen | Liste filtern |
| Rücktaste | Filter lockern; ist das Wort kürzer als bei der Anfrage, fragt dpcc neu |
| „(“, „;“, „.“ | übernehmen, wenn der gewählte Eintrag eindeutig trifft; das Zeichen bleibt stehen (Commit-Zeichen, abschaltbar) |
| Strg+D | gewählten Eintrag als Favorit anheften oder lösen |
| Strg+→ | Liste nach Art filtern: Methoden, Eigenschaften, Felder/Variablen/Konstanten, Typen, wieder alle |
| Strg+← oder Strg+Umschalt+→ | Art-Filter rückwärts |
| Leertaste | nur im Mengenmodus: Wert anhaken oder abhaken |

Die Liste schließt auch, wenn der Cursor das Wort oder die Zeile verlässt, der Editor den Fokus verliert, die IDE
inaktiv wird, der Editor scrollt oder die Ansicht wechselt.

Nach dem Schließen mit Esc öffnet ein automatischer Start im selben Wort die Liste nicht wieder. Strg+Leertaste
öffnet sie und hebt diese Sperre auf.

### Mehr zeigen mit Strg+Leertaste

Ein zweites Strg+Leertaste an derselben Stelle, solange die Liste offen ist, zeigt mehr (gestufte Liste):

- Mitglieder, die an der Stelle nicht sichtbar sind (`private`, `protected` einer fremden Klasse), gedämpft und mit
  ihrer Sichtbarkeit markiert, ganz am Ende;
- Bezeichner aus allen Units des Index schon ab dem ersten getippten Zeichen oder ganz ohne (sonst erst ab zwei);
- mehr Einträge, bevor die Liste kürzt;
- wo ein Typ erwartet wird (nach `:=`, als Argument), Ketten zum erwarteten Typ.

Was die Ausschlussliste (`completion.exclude`) nennt, bleibt auch hier weg.

**Ketten zum erwarteten Typ.** Nach `edtCity.Text := ` steht mit einer lokalen Variablen `Customer: TCustomer`, deren
`Address` ein Feld `City: string` hat, auch `Customer.Address.City` in der Liste, mit der Marke „Kette“ und dem
Ergebnistyp daneben. Die Ketten bilden eine eigene Gruppe („Ketten zu string“) hinter den direkt passenden Einträgen;
kürzere stehen vor längeren, lokale Variablen vor Parametern vor Feldern.

- Am Anfang stehen lokale Variablen, Parameter sowie Felder und Eigenschaften der eigenen Klasse, nicht `Self`.
- Weiter geht es über lesbare Felder, Eigenschaften und Funktionen ohne Parameter, höchstens zwei Punkte weit.
- Keine Indexzugriffe, keine Aufrufe mit Parametern, keine Funktionen mit Nebenwirkung (`Free`, `Clear`, `Execute` …)
  und kein Typ zweimal in einer Kette (`Parent.Parent`).
- Typen aus der Bibliothek (RTL, VCL) gehen nur einen Schritt weit und nur von lokalen Variablen und Parametern aus,
  nur über Felder und Eigenschaften und nicht über die von `TObject`, `TPersistent` und `TComponent`. Felder eines
  Formulars (meist Komponenten) führen nur in eigene Typen.

Das Getippte filtert über jedes Glied: `ci` findet `Customer.Address.City`; ein Glied, das damit anfängt, steht vor
einem Treffer mitten im Namen. Enter setzt die ganze Kette ein und ersetzt das Getippte; eine Funktion am Ende bekommt
keine Klammern. Abschaltbar unter „Ketten zum erwarteten Typ vorschlagen“ (`completion.chainProposals`, siehe
[Einstellungen](settings.md)).

Die Fußzeile nennt die Stufe: „Strg+Leertaste: mehr zeigen“ bzw. „Alle Einträge · Strg+Leertaste: weniger“. Ein
drittes Strg+Leertaste zeigt wieder die übliche Liste. Die offene Liste bleibt stehen, bis die Antwort da ist. Tippt
man weiter, gilt die Stufe weiter; eine andere Stelle oder eine geschlossene Liste beginnt mit der üblichen Liste.
Blieb die Liste leer und ist die Liste der IDE erreichbar, geht das zweite Strg+Leertaste wie bisher an die IDE (siehe
[oben](#liste-der-ide-wenn-dpcc-nichts-findet)). Abschaltbar unter „Weiteres Strg+Leertaste zeigt mehr“ (siehe
[Einstellungen](settings.md)).

### Sichtbarkeit am Eintrag

Mitglieder einer Klasse oder eines Records zeigen ihre Sichtbarkeit als kleine Marke direkt vor dem Namen, nach dem
Vorbild von Visual Studio: ein Schloss für `private`, ein Schlüssel für `protected`; bei `strict private` und
`strict protected` ist die Marke gefüllt. `public` und `published` bleiben ohne Marke, damit die übliche Liste ruhig
bleibt. Die Marke steht in der Farbe der Art-Spalte und folgt damit der Darstellung (Intensiv farbig, Dezent und
Unscheinbar gedämpft). In der Liste mit allen Einträgen (zweites Strg+Leertaste) steht sie bei Mitgliedern, die an der
Stelle nicht zugänglich sind, in Warnfarbe (Unscheinbar gedämpft), rechts dazu das Wort der Sichtbarkeit: So ist zu
sehen, warum der Eintrag eigentlich nicht erreichbar ist. Screenreader hören die Sichtbarkeit mit („Sichtbarkeit
protected“ bzw. „private, hier nicht zugänglich“).

### Filtern und Reihenfolge

Beim Weitertippen filtert dpcc die vorhandene Liste selbst, ohne neue Anfrage. Reihenfolge der Treffer:

1. genauer Name,
2. Anfang; bei gleichem Anfang zuerst, was ohne Zutun gilt (lokal, aus eingebundenen Units, Schlüsselwörter der
   Stelle), dann Einträge mit „+ Unit“, erst darin die gleiche Schreibweise (`pr` bringt `Pred` vor `printf` aus
   einer nicht eingebundenen Unit),
3. Wortanfänge (`TSL` findet `TStringList`),
4. Teilstring,
5. Teilfolge.

Wo eine Deklaration beginnt (unter einem Routinenkopf, nach dem `;` einer Deklaration, nach `implementation`), gilt
kein vorhandener Bezeichner. Ein Schlüsselwort der Stelle, dessen Name mit dem Getippten beginnt, steht dort deshalb
vor allen anderen Treffern und ist vorgewählt: `v` wählt `var`, `b` und `be` wählen `begin`. Direkt hinter `var`,
`const` und `type` gilt das nicht, dort folgt ein Name.

In einer Anweisung gilt dasselbe für das Wort, das an der Stelle folgt: hinter einem fertigen Ausdruck das Wort des
Anweisungskopfs (`for item i` wählt `in`, `case Kind o` wählt `of`, `if x = 1 t` wählt `then`) und die Operatoren
(`an` wählt `and`), direkt hinter `then`, `do` und `else` das Schlüsselwort `begin` (`b`). Es steht dann auch vor den
Einträgen des erwarteten Typs. Am Anfang einer gewöhnlichen Anweisung bleibt ein Feld oder eine Komponente, deren Name
mit dem Getippten beginnt, vor `begin`. Passt ein Schlüsselwort nur mitten im Wort, hat es keinen Vorrang. Ein
Schlüsselwort, das einen Wert des erwarteten Typs einleitet, zählt zu den passenden Einträgen: `if n` wählt `not`, nicht
`Enabled`.

Die Antwort des Servers, deren Reihenfolge andere Editoren übernehmen, folgt in Anweisungen derselben Regel. Dazu
stehen dort Namen des eigenen Codes (lokal, Parameter, Felder, eigene Unit) vor gleich beginnenden aus anderen Units
(`Co` bringt die lokale `Count` vor `Cos`), und ab zwei Zeichen steht ein Schlüsselwort gleicher Schreibweise vor
Namen, die nur ohne sie so beginnen (`tr` bringt `try` vor `Trim`).

Dazu kommen, je nach Einstellung:

- **Favoriten** stehen vor allen anderen, wenn sie zum Getippten passen.
- **Häufig und zuletzt gewählte Einträge** bekommen einen Zuschlag. Ein besserer Treffer bleibt trotzdem vorn.
- **Erwarteter Typ**: Passende Einträge stehen oben unter der Überschrift „Passt zu …“, darunter die übrigen.
  Erkannt wird er
  - im Argument eines Aufrufs (Typ des Parameters), bei einer Zuweisung (auch `Result :=`), nach `=` und `<>`, am
    Anfang eines `case`-Zweigs und bei typisierten Konstanten,
  - in Bedingungen: nach `if`, `while`, `until`, nach `not`, `and`, `or` darin und im Bedingungsteil eines
    `if`-Ausdrucks gilt Boolean; passend sind boolesche Variablen, Felder, Properties, Funktionen sowie `True` und
    `False`. In `I := I and |` rechnet `and` mit Ganzzahlen, dort gilt der Typ von `I`,
  - in `Exit(|)`: der Rückgabetyp der Funktion,
  - in Mengen und Arrays: in `[|]` der Elementtyp der erwarteten Menge bzw. des Arrays (Zuweisung, Argument, auch
    offene Arrays wie `array of Integer`), in `X in [|` der Typ von `X`, in `X in |` eine Menge dieses Typs, in
    `A[|` der Indextyp (Aufzählung, Bereich, Integer, bei Strings Integer), bei Index-Properties der Typ des
    Parameters,
  - in `for I := 0 to |` der Typ der Laufvariablen, rechts von `+ - * div mod` und `< > <= >=` der Typ des linken
    Operanden (nach `/` Double).

  Wo der Typ unklar ist, gilt keiner und die Liste bleibt ungruppiert: nach einem Vergleich vor `and`
  (`if X = 1 and |`), bei Überladungen mit verschiedenen Typen für eine Menge oder ein Array im Argument, bei
  Variant, Default-Properties und hinter Ausdrücken wie `F(X)[`. In Bedingungen bietet dpcc keine Umwandlungen an.

  Direkt nach `:=` stehen die Werte des erwarteten Typs ganz oben, schon ohne getippten Buchstaben: bei einer
  Aufzählung ihre Werte, bei Boolean `False` und `True` (mit Buchstaben der Wert, der so beginnt: `t` wählt `True`).
  Die Zielvariable der Zuweisung bleibt in der Liste, steht aber hinter den übrigen passenden Einträgen.
- **Geerbte Member**: Ohne getippten Anfang stehen die eigenen Member zuerst, dann je Vorfahr eine Gruppe
  „Geerbt von …“.
- **Listenmodus**: Wahlweise bleiben in Mitgliederlisten nach „.“ beim Tippen auch Einträge ohne Treffer sichtbar.
  Steht dann kein Treffer oben, ist nichts gewählt; Enter gehört dem Editor, eine Pfeiltaste wählt den ersten
  Eintrag.

Übernimmt man mitten in einem Wort, ersetzt dpcc das ganze Wort.

### Breite und Höhe

- Die Zahl der sichtbaren Zeilen ist einstellbar (5 bis 20).
- Den rechten Rand kann man mit der Maus ziehen. Doppelklick unten rechts stellt die automatische Breite wieder her.
- Ohne gezogene Breite wächst die Liste mit dem breitesten Eintrag. Während einer Sitzung schrumpft sie nicht, damit
  sie beim Filtern nicht springt.
- Gekürzte Zeilen zeigen den vollen Text, wenn die Maus 600 ms darauf verweilt.

### Doku zum gewählten Eintrag

Neben der Liste steht in einem schmalen Bereich, was die Zeile des gewählten Eintrags nicht schon zeigt:

- die volle Deklaration, wenn die Zeile gekürzt ist oder die Deklaration mehr enthält (Direktiven wie `overload`
  oder `virtual`, `read`/`write` einer Eigenschaft, Vorgaben),
- der Hinweis bei `deprecated`, `platform` oder `experimental` samt Text,
- die Zusammenfassung aus der XMLDoc (`<summary>`) bzw. dem Kommentar über der Deklaration, aus derselben Quelle wie
  der [Tooltip](#hover),
- bei Überladungen ihre Zahl und bis zu drei weitere Deklarationen.

Gibt es zu einem Eintrag nichts davon (etwa ein Feld ohne Kommentar, ein Schlüsselwort), bleibt der Bereich weg.
Er erscheint etwa 250 ms nach dem Markieren; wer mit den Pfeiltasten schnell durch die Liste geht, löst nichts aus.
Die Daten kommen im Hintergrund vom Sprachserver von dpcc, die IDE wartet nicht darauf. Beim Weiterblättern bleibt der
Bereich stehen und wechselt nur den Inhalt. Er steht rechts neben der Liste, ohne Platz dort links, nie über dem
Bildschirmrand; Breite und Zeilen sind begrenzt, lange Doku endet mit „…“ (die ganze zeigt der Tooltip). Er nimmt nie
den Fokus, die Tasten der Liste bleiben gleich, und er schließt mit der Liste. Farben und Stufe wie die übrigen
Fenster ([Darstellung der Popups](settings.md#darstellung-der-popups)). Abschalten mit „Doku zum gewählten Eintrag
neben der Liste zeigen“ ([Einstellungen](settings.md#vervollständigung)). Gilt in den Betriebsarten Plugin und
Server.

### Hinweise in der Liste

| Anzeige | Bedeutung |
|---|---|
| „Keine Treffer für „…““ | Nichts passt. Nur Esc gehört der Liste; Pfeile und Enter gehen an den Editor. |
| „Keine Vorschläge an dieser Stelle“ | An dieser Stelle gibt es nichts anzubieten. |
| Fußzeile „Strg+Leertaste erneut für die Liste der IDE“ | Die Liste nach Strg+Leertaste ist leer; ein zweites Strg+Leertaste an derselben Stelle öffnet die Liste der IDE (siehe [oben](#liste-der-ide-wenn-dpcc-nichts-findet)). |
| „eingeschränkt (Index wird aufgebaut)“ | Der Index ist noch nicht fertig; die Liste kann unvollständig sein. |
| Leiste „Ergebnisse möglicherweise unvollständig · Syntaxfehler in Zeile n“ | Vor dem Cursor steht in der aktuellen Routine oder Klasse ein Syntaxfehler. |
| Leiste „Kontext unklar · Syntaxfehler in Zeile n“ | wie oben, und es gibt keine Einträge. |

### Vorschau

Die Vorschau des gewählten Eintrags im Editor (der noch fehlende Teil des Namens kursiv und gedämpft hinter dem
Cursor) gibt es nicht mehr; sie war zuletzt fest ausgeschaltet (siehe
[Einstellungen](settings.md#fest-eingestellte-werte)).

## Was die Liste anbietet

Was erscheint, hängt von der Stelle ab. Der Server prüft die Fälle in fester Reihenfolge; der erste passende
antwortet.

| Stelle | Angebot |
|---|---|
| nach `Ausdruck.` | Mitglieder des Typs samt geerbter; bei Units deren interface-Symbole, dahinter die Units aus `uses`, die mit diesem Namen beginnen (`System.` → `SysUtils`, `Classes` …; nicht, wenn ein gleichnamiger Bezeichner die Unit verdeckt) |
| nach `Ausdruck.` mit bekanntem Typ | zusätzlich Postfix-Vorlagen (siehe unten), sobald der Anfang ihres Kürzels getippt ist |
| sonst | alle sichtbaren Namen: lokal, eigene Klasse, eigene Unit, Units aus `uses`; dazu die Units selbst (die eigene und die aus `uses`, `System.SysUtils` als ein Eintrag) als Einstieg für `Unit.`, auch ab einem späteren Namensteil (`SysU` → `System.SysUtils`), nicht an Typpositionen |
| ab einem getippten Zeichen (nie nach „.“) | dazu Schlüsselwörter passend zur Stelle (`begin`, `if`, `procedure` …): in Anweisungen auch `procedure` und `function` für anonyme Methoden, `goto` und `asm` nur am Anfang einer Anweisung; direkt hinter einem Routinenkopf die dort gültigen Direktiven (im Klassenrumpf `virtual`, `override`, `overload`, `stdcall` …, außerhalb von Typen `external`, `inline` …, im implementation-Teil auch `forward`); in einer property-Deklaration nur `read`, `write`, `default`, `stored`, `index`, `implements`, `nodefault`; im Klassenkopf (`TFoo = class |`) `sealed` und `abstract`; an diesen drei Stellen nur diese Wörter, keine Namen und keine Einträge mit „+ Unit“ (hinter `read` bzw. `write` kommen die Felder und Methoden wie bisher); abschaltbar mit „Reservierte Wörter in der Liste zeigen“ (`completion.keywords`, wirkt nach OK ohne Neustart ab der nächsten Liste) |
| ab zwei getippten Zeichen | auch Symbole aus Units, die noch nicht in `uses` stehen, mit „+“ und dem Namen der Unit; Projekt-Units vor Bibliotheken |
| im `uses`-Abschnitt | bekannte Units in Gruppen: Projekt, RTL/VCL, Drittanbieter; im implementation-Teil ohne die Units des interface-Teils, im interface-Teil mit Hinweis, wenn eine Unit im implementation-Teil steht; nie `System` und `SysInit`; Kennzeichen „Zirkelbezug“; auch Units, die es nur als `.dcu` in den Such- und Bibliothekspfaden gibt (rechts „.dcu“; Gruppe nach Ordner; ohne Zirkelbezug) |
| nach `inherited ` | Methoden der Vorfahren; die gleichnamige Methode zuerst, mit Argumenten aus den eigenen Parametern |
| nach `class(`, `is`, `as`, nach `:` in Deklarationen | nur Typen |
| nach `<` eines generischen Typs | Typargumente, gefiltert nach den Constraints |
| in `[…]` vor einer Deklaration | Attributklassen, ohne die Endung `Attribute` |
| nach `raise ` und `on E: ` | Exception-Klassen; nach `on E:` zuerst die, die der try-Block laut XMLDoc auslösen kann |
| Vergleich, `case`-Zweig, Zuweisung mit Aufzählungstyp | Werte der Aufzählung zuerst; am Anfang eines weiteren `case`-Zweigs nur die noch fehlenden, in der Reihenfolge der Deklaration |
| in einem Mengenkonstruktor `[…]` | Mengenmodus (siehe unten) |
| auf einer leeren Zeile einer Klasse mit Interface | fehlende Methoden des Interface zum Anhaken |
| in einer Klassendeklaration nach `procedure `, `function `, `constructor ` bzw. `destructor ` | überschreibbare Methoden dieser Art; nach `destructor ` der virtuelle `Destroy` (Rumpf mit `inherited;`), nach `constructor ` die virtuellen Konstruktoren (Rumpf mit `inherited Create(AOwner);`), mit getipptem Anfang nur passende Namen, die mit diesem Anfang vorn |
| im implementation-Teil nach `procedure TKlasse.` (auch `function`, `constructor`, `destructor`, `class procedure` …, `class operator`) | die Methoden der Klasse aus dieser Datei, die zum Schlüsselwort passen: zuerst die noch nicht implementierten in der Reihenfolge der Deklaration, dann die schon implementierten; übernommen wird der ganze Kopf wie in der Deklaration (`Button1Click(Sender: TObject);`, ohne Vorgabewerte und Direktiven, in einer Zeile), wenn rechts vom Wort nichts mehr steht, sonst nur der Name; auch für Records, nicht für generische Klassen |
| in der Klammer einer Record-Konstanten oder einer initialisierten Variablen mit Record-Typ (`Origin: TPoint = (`), hinter `(` oder `;` | nur die Felder des Record-Typs, die in dieser Klammer noch fehlen, in der Reihenfolge der Deklaration; keine Variablen, Typen, Routinen und Schlüsselwörter; übernommen wird `Feld: `, vor einem schon vorhandenen `:` nur der Name; sind alle Felder belegt, bleibt die Liste leer; verschachtelt (Record im Record, `array[…] of` Record) gelten die Felder des Typs der innersten Klammer; bei einem varianten Teil entfallen die Felder der anderen Zweige, sobald ein Feld eines Zweigs belegt ist; die Liste kommt mit Strg+Leertaste oder beim Tippen des Namens, `(`, `;` und Enter öffnen sie hier nicht von selbst; nicht für generische Record-Typen, `object`-Typen, Felder mit namenlosem Record-Typ und dynamische Arrays |
| in einer solchen Klammer hinter `Feld: ` | alle sichtbaren Namen, passend zum Typ des Felds zuerst: die Werte der Aufzählung, bei `Boolean` `False` und `True`, in `[…]` eines Mengenfelds die Elemente; nicht nur Typen wie sonst nach `:` in Deklarationen |
| nach `property … read` / `write` | passende Felder und Methoden, das zur Eigenschaft gehörende (`FName`, `GetName` bzw. `SetName`) zuerst und vorgewählt; dahinter die Angebote, Feld oder Zugriffsmethode anzulegen; gibt es nichts Passendes, steht ein solches Angebot vorn und ist vorgewählt |
| nach `Objekt.Ereignis := ` | passende Methoden, zuerst die nach Objekt und Ereignis benannte (`btnOkClick`, beim Formular selbst `FormClick`), die übrigen in der Reihenfolge der Deklaration; dann `nil` (bei `ni` vorgewählt) und zuletzt „Neue Methode …“, benannt wie in Delphi: `btnOkClick` für eine Komponente, `FormClick`, `DataModuleCreate` bzw. `FrameResize` für das Formular, Datenmodul oder Frame selbst (auch nach `Self.`); gibt es den Namen schon, mit Zähler (`btnOkClick2`) |
| wo ein Methodenreferenztyp erwartet wird | Gerüst einer anonymen Methode mit passender Signatur |
| an der Namensposition einer Deklaration | Namensvorschläge |
| nach `{$`, `{$IFDEF ` usw. | Compilerdirektiven und bedingte Symbole |
| nach `{$I ` bzw. `{$INCLUDE ` | Namen der `.inc`-Dateien aus dem Ordner der Datei (bzw. dem getippten Unterordner) und aus den Ordnern der Include-Dateien, die die Unit schon einbindet |
| nach `{$R ` bzw. `{$RESOURCE ` | `*.dfm` und `*.res` (in Programm und Package `*.res` zuerst), dann die `.res`-Dateien aus dem Ordner der Datei bzw. dem getippten Unterordner |
| nach `{$L ` bzw. `{$LINK ` | die `.obj`-Dateien aus dem Ordner der Datei bzw. dem getippten Unterordner |
| direkt hinter `%` im Formattext von `Format`, `Exception.CreateFmt`, `ShowMessageFmt`, `AppendFormat` u. a. | Platzhalter mit kurzer Beschreibung, die zum Typ des nächsten Arguments passenden zuerst |
| in einer anderen Zeichenkette | nichts |
| in einem `///`-Kommentar, dessen Parameter nicht mehr passen | „Parameter abgleichen“ |
| in einem `///`-Kommentar nach `<` und `</`, in `name="…"` und `cref="…"` | XMLDoc-Tags, Parameternamen und Verweise (siehe unten) |
| in der Unit eines Formulars | Komponenten des Formulars wie gewöhnliche Felder der Klasse, mit der Marke „Formular …“: vorn nur, wenn ihr Name mit dem Getippten beginnt, nie vor Schlüsselwörtern, Werten des erwarteten Typs oder Exception-Klassen; ab zwei Buchstaben auch über ihren Typ („button“ findet `btnSave: TButton`), dann hinter den Namenstreffern |
| `Sender.` in einem Ereignisbehandler | Mitglieder des gemeinsamen Typs der Komponenten, denen die Methode im Formular zugewiesen ist |
| in `FieldByName('…')`, `FindField('…')`, `ParamByName('…')`, `FindParam('…')` (auch hinter `.Fields` bzw. `.Params`) | Feld- bzw. Parameternamen der Datenmenge, auch aus SQL im Quelltext der Routine; bei `select *` mit `completion.schemaFiles` auch die Spalten der Tabellen aus `FROM`/`JOIN`, Detail etwa „Spalte von KUNDE: VARCHAR(40)“ (siehe [FieldByName und Formulare](#fieldbyname-und-formulare)) |
| hinter `FieldByName('…').`, `FindField('…').`, `ParamByName('…').`, `FindParam('…').` | Mitglieder des Feldes bzw. Parameters; die `As…`-Eigenschaft zur Feldart vorgewählt (siehe [FieldByName und Formulare](#fieldbyname-und-formulare)) |
| in `DS.FieldValues['…']`, der Kurzform `DS['…']` und `DS.ParamValues['…']`, wenn `DS` eine Datenmenge des Formulars ist | Feld- bzw. Parameternamen der Datenmenge; bei der Kurzform nur mit Strg+Leertaste |
| im ersten Argument von `DS.Locate('…', …)`, im ersten und dritten von `DS.Lookup('…', …, '…')` | Feldnamen; in Listen mit „;“ nur für das Stück am Cursor, ohne die schon genannten |
| rechts von `X.DataField :=`, `X.IndexFieldNames :=`, `X.MasterFields :=`, `X.KeyFields :=`, `X.LookupKeyFields :=`, `X.LookupResultField :=`, `X.KeyField :=`, `X.ListField :=` | Feldnamen der Datenmenge, zu der die Kette in der Formulardatei führt (siehe [FieldByName und Formulare](#fieldbyname-und-formulare)) |
| in `FindComponent('…')` bzw. `FindChildControl('…')` | Komponenten des Formulars bzw. die direkten Steuerelemente |
| im Namensargument eigener Hilfsroutinen aus `completion.fieldNameRoutines` | Feld- bzw. Parameternamen der Datenmenge |
| Name in mehreren Units deklariert | die Variante, die der Compiler wählt, zuerst mit „aktiv“, die übrigen mit ihrer Unit |

### Ausdrücke vor dem Punkt

Hinter dem Punkt kennt die Liste den Typ nicht nur bei Namensketten (`Liste.Items.`), sondern auch nach Ausdrücken:

- Index und Default-Property: `Liste[i].`, `Items[0].`, `FArray[0].`, auch bei `array of T`, statischen Arrays und
  Feldern oder lokalen Variablen mit anonymem Array-Typ
- Klammern, Typumwandlung und `as`: `(Sender as TButton).`, `TButton(Sender).`
- Zeiger: `P^.`, bei einem Zeiger auf einen Record auch `P.`
- Literale: `'abc'.`, `42.` (Mitglieder der Helper von `string` bzw. `Integer`)
- Aufrufe: `Foo(1).` mit der passenden Überladung, Aufrufe über Prozedurtypen und `reference to` (`FOnGet(1).`),
  generische Routinen ohne Typargumente (`Max(A, B).`, `T` aus den Argumenten)
- verschachtelte Typen als Typ eines Mitglieds: `Dict.Values.`, `Liste.GetEnumerator.Current.`

Inline-Variablen ohne Typangabe erhalten den Typ ihres Ausdrucks auch bei Operatoren (`var S := A + IntToStr(1);`
ist ein `string`, `I / 2` ein `Extended`, Vergleiche und `not` ein `Boolean`), bei `class operator` von Records,
bei `@X` (Zeiger auf den Typ von `X`), `P^`, Mengenkonstruktoren und anonymen Methoden. Die Variable einer
`for … in`-Schleife ohne Typangabe hat den Elementtyp: das Element eines Arrays, `Char` bei einem `string`, sonst
`GetEnumerator.Current`.

Nach einem Typnamen (`TFoo.`) zeigt die Liste nur, was über den Typ aufrufbar ist: Klassenmethoden, Konstruktoren,
`class var`, `class property`, Konstanten, verschachtelte Typen und die Werte einer Aufzählung. Nach `TFoo.Create.`,
`TFoo(X).` und `Self.` erscheinen alle Mitglieder.

### „+ Unit“

Steht ein Bezeichner in einer Unit, die noch nicht in `uses` steht, zeigt die Zeile rechts „+“ und den Namen dieser
Unit, etwa „+ System.SysUtils“ bei `FreeAndNil`. „+ Unit“ ist also kein fester Text; „Unit“ steht in dieser Doku für
den Namen. Beim Übernehmen trägt dpcc die Unit in `uses` ein (Einstellung „Unit automatisch in uses eintragen“).
Name und `uses`-Eintrag sind ein einziger Undo-Schritt. Ist die Einstellung aus, bleiben die Einträge, und dpcc fügt
nur den Namen ein.

Steht die Unit nur im `uses` des implementation-Teils und wird der Bezeichner im interface-Teil gebraucht (etwa als
Typ eines Felds), gilt sie dort nicht; der Eintrag kommt ebenfalls mit „+ Unit“. Übernehmen holt die Unit nach oben:
Sie kommt in das `uses` des interface-Teils und fällt aus dem des implementation-Teils heraus, samt Komma; war sie
dort die einzige, mit der ganzen Klausel (eine Unit in beiden übersetzt nicht). Unten wird etwa
`uses System.SysUtils, System.Classes;` zu `uses System.SysUtils;`. Enthält diese Klausel Direktiven (`{$IFDEF}`) oder
`//`-Kommentare, bleibt sie unberührt; das Detail des Servers sagt dann „steht im implementation-uses“, und die Unit
ist dort von Hand zu streichen. RAD Studio bekommt solche Einträge von `dpcc.LspServer.exe` nicht (dort nur Einträge
mit genau einem `uses`-Eintrag).

„+ Unit“ bietet auch Werte von Aufzählungen an (etwa `fsBold` aus `Vcl.Graphics`). Generische Typen zeigen ihre
Typparameter (`TList<T>`), eingefügt wird nur der Name. Steht hinter dem Wort schon ein `<`, kommen sie vor
gleichnamigen Typen ohne Typparameter, sonst danach. Siehe [Index und Cache](index-cache.md#inhalt-je-deklaration).

In der Betriebsart Server gilt dasselbe: Liste und Übernehmen sind die von dpcc. Wie `dpcc.LspServer.exe` den
`uses`-Eintrag an andere Clients schickt, steht unter
[LSP-Server](lsp-server.md#form-der-antworten-für-rad-studio).

### Ausschlussliste

Units und Symbole, die dpcc nie vorschlagen und nie in `uses` eintragen soll, stehen auf der Seite „dpcc“ im Feld
„Nie vorschlagen und nie in uses eintragen“ (Schlüssel `completion.exclude`, siehe
[Einstellungen](settings.md#beim-übernehmen)), Muster mit „;“ getrennt:

```
Winapi.*; Vcl.Imaging.pngimage; System.SysUtils.StrToIntDef; *.TFoo
```

- Jedes Muster gilt für den vollen Unit-Namen samt Namespace. `*` steht für beliebig viele Zeichen, auch Punkte;
  `Winapi.*` trifft alle Units unter `Winapi`, aber nicht eine Unit namens `Winapi`. Ein Name ohne Punkt ist eine
  Unit ohne Namespace (`Windows`).
- Steht nach dem letzten Punkt ein Name ohne `*`, gilt das Muster zusätzlich für ein Symbol: davor die Unit, dahinter
  der Name. `System.SysUtils.StrToIntDef` blendet nur diese Funktion aus, `*.TFoo` den Typ `TFoo` aus jeder Unit.
- Groß-/Kleinschreibung zählt nicht, Leerzeichen um die Muster ebenso wenig.

Die Liste wirkt nur auf Vorschläge, die einen neuen `uses`-Eintrag bräuchten: „+ Unit“-Einträge, gleichnamige
Varianten aus nicht eingebundenen Units, Helper-Mitglieder solcher Units und Typkonvertierungen, die eine Unit
nachziehen. Solche Einträge fehlen, und dpcc trägt die Unit nie von selbst ein. In der `uses`-Klausel fehlen
ausgeschlossene Units ebenfalls. Steht die Unit schon in `uses`, bleibt alles wie bisher, auch in der `uses`-Klausel
des interface-Teils, wenn sie im implementation-Teil steht (dann mit dem Hinweis darauf). Mitglieder nach „.“ sind nie
betroffen. Leer (Vorgabe): wie ohne Liste. Der Sprachserver filtert selbst; Plugin, Server und `dpcc.LspServer.exe`
verhalten sich gleich.

### FieldByName und Formulare

dpcc liest dafür die Formulardatei (DFM) der Unit. Bei offenen Formularen nimmt es den aktuellen Stand aus dem
Designer, auch ungespeichert; Änderungen im Designer gehen nach 500 ms an den Server. Die Umwandlung in Text und das
Senden laufen im Hintergrund; ein unverändertes Formular wird gar nicht erst umgewandelt.

Quellen für Feldnamen, in dieser Reihenfolge:

1. persistente Felder der Datenmenge,
2. Spalten der SQL-Anweisung: aus dem Quelltext der Routine (siehe unten), sonst aus `SQL.Strings` bzw. `CommandText`
   (Aliasnamen gelten; bei `*` Spalten nur über Schema-Dateien, siehe unten),
3. für `ParamByName`: die `:Platzhalter` der Anweisung und die Einträge der Params-Sammlung.

Steht das SQL im Quelltext, gilt es auch: Weist dieselbe Routine der Datenmenge vor der Schreibmarke einen Text zu
(`Q.SQL.Text := '…'`, `Q.SQL.Add('…')` in Reihenfolge, `Q.SQL.Clear` beginnt neu, `Q.CommandText := '…'`, bei FireDAC
`Q.Open('select …')` und `Q.ExecSQL('…')`), nimmt dpcc Spalten und `:Platzhalter` aus der letzten dieser
Zuweisungen. Dieser Text geht dem SQL aus der Formulardatei vor, denn er ersetzt es zur Laufzeit; persistente Felder
bleiben erste Quelle. So bekommen auch zur Laufzeit erzeugte Datenmengen (`Q := TFDQuery.Create(nil)`) Namen. Die
Herkunft zeigt der Eintrag wie beim SQL aus der Formulardatei.

- Literale über mehrere Zeilen mit `+`, `#13#10` oder `sLineBreak` werden zusammengesetzt, einfache
  Zeichenketten-Konstanten der Unit eingesetzt.
- Ein anderes Stück (Variable, `Format(…)`, Funktionsaufruf) ist unbekannt und erscheint in der Herkunft als „…“.
  Spalten gibt es dann nur, wenn die Spaltenliste bis `from` vollständig aus Literalen besteht; Platzhalter gelten
  aus den bekannten Stücken. Im Zweifel zeigt dpcc keine Namen statt falscher.
- dpcc liest nur die eigene Routine, nicht über Aufrufe hinweg, und nur bis 100 000 Zeichen vor der Schreibmarke.
  Bei Verzweigungen gilt die Zuweisung, die im Text zuletzt steht.
- `with Q do`: Im Rumpf eines `with` mit `Q` als einzigem Ziel gilt `FieldByName('…')` ohne Datenmenge davor (auch
  `Fields.FieldByName`, `Params.ParamByName`, `FindField`, `FindParam`) für `Q`, und `SQL.Text := …`, `SQL.Add`,
  `SQL.Clear`, `CommandText`, `Open('…')` ohne `Q.` zählen als Zuweisung an `Q`. Es zählt das innerste `with`.
  Nennt es mehrere Ziele (`with Q, Q2 do`) oder ist sein Ziel kein Name (`with TFDQuery(X) do`), zeigt dpcc nichts;
  eine Zuweisung in einem solchen `with` oder in einem inneren `with` mit anderem Ziel macht den SQL-Text unbekannt.
  Steht vor dem Aufruf ein Punkt, auch am Ende der Zeile davor und über Kommentare hinweg (`X := qryB. // Feld` und
  darunter `FieldByName('`, ebenso `{ … }` und `(* … *)`), gehört der Aufruf zu dieser Kette und nicht zum Ziel des
  `with`; dpcc zeigt dann keine Namen von `Q`.

Ohne Formulardatei mit der Datenmenge und ohne SQL im Quelltext gibt es keine Namen. Für Datenmengen anderer
Datenmodule (`DM.qryOrders`) sucht dpcc die globale Variable im Index und liest die Formulardatei ihrer Unit.

**Schema aus Dateien.** Steht in der SQL-Anweisung der Datenmenge ein Stern (`select * from KUNDE`,
`select k.*, a.NR from KUNDE k join AUFTRAG a …`), kennt dpcc die Spalten zunächst nicht. Mit der Einstellung
`completion.schemaFiles` in `%APPDATA%\dpcc\settings.json` (siehe
[Einstellungen](settings.md#fest-eingestellte-werte)) nennen Sie SQL-Skripte mit `CREATE TABLE`; dpcc liest sie ohne
Datenbankverbindung und schlägt dann die Spalten der Tabellen aus `FROM` bzw. `JOIN` vor – an der Stelle des Sterns,
bei mehreren Tabellen in deren Reihenfolge. Am Eintrag steht die Herkunft, z. B. „Spalte von KUNDE: VARCHAR(40)“.
Gelesen werden `CREATE TABLE [IF NOT EXISTS] [schema.]name (…)`, `ALTER TABLE name ADD [COLUMN] …` und
`CREATE VIEW name (spalten) AS …` (nur mit Spaltenliste) in den Dialekten von Firebird/InterBase, SQL Server,
MySQL/MariaDB, PostgreSQL, SQLite und Oracle; Constraints, Indizes und Unverstandenes werden übersprungen.
Kommt eine Tabelle des Sterns im Schema nicht vor (auch eine Unterabfrage), bleibt es beim Bisherigen: keine Spalten
aus dem Stern, die ausdrücklich genannten Spalten schon. Persistente Felder der Formulardatei bleiben erste Quelle.
dpcc lädt die Dateien im Hintergrund beim ersten Bedarf und danach nur geänderte (Änderungszeit, Größe); bis dahin
verhält es sich wie ohne Einstellung. Grenzen: 4 MB je Datei, 200 Dateien, 3 Sekunden je Ladelauf. Ein Ordner `**`
(einmal je Muster) steht für den Ordner davor und alle Unterordner (`"db/**/*.sql"`); dabei höchstens 2000 Ordner
bis zur Tiefe 16, ohne versteckte Ordner (Name mit „.“ am Anfang), `__history` und `__recovery`. Das Suchen der
Dateien, auch über `**`, braucht höchstens die Hälfte der 3 Sekunden; was bis dahin gefunden ist, liest dpcc. Bei
`**` sucht dpcc Ebene für Ebene und beginnt immer mit dem Ordner vor `**`; bei mehr als 200 Treffern bleiben die zuerst
gefundenen.

```json
{
  "completion": {
    "schemaFiles": ["db/schema/*.sql", "C:/Daten/Firma/kunden.sql"]
  }
}
```

Dieselben Namen kommen an weiteren Stellen, mit Strg+Leertaste und (Delphi 13) nach dem Tippen von „'“:

- `DS.FieldValues['…']` und die Kurzform `DS['…']` (Feldnamen), `DS.ParamValues['…']` (Parameternamen) und
  `FindParam('…')` bzw. `Params.FindParam('…')`. Die Kurzform gilt nur, wenn `DS` eine Datenmenge des Formulars
  ist; in anderen Zeichenketten mit `[` bietet dpcc nichts an. Bei der Kurzform öffnet „'“ die Liste nicht von
  selbst, denn ob `DS` eine Datenmenge ist (und nicht etwa `Dict['…']`), weiß das Plugin an der Stelle nicht; dort
  genügt Strg+Leertaste.
- `DS.Locate('…', …)` im ersten Argument, `DS.Lookup('…', …, '…')` im ersten und dritten. Beide nehmen Listen mit
  „;“ (`'Land;Ort'`): Hinter jedem „;“ kommt die Liste wieder, ein Eintrag ersetzt nur das Stück zwischen den „;“,
  und schon genannte Felder fehlen.
- Zuweisungen an Eigenschaften eines benannten Objekts. dpcc folgt dabei der Kette in der Formulardatei:

  | Zuweisung | Felder von |
  |---|---|
  | `X.DataField := '…'` | `X.DataSource` → `DataSet` |
  | `X.KeyField := '…'`, `X.ListField := '…'` (Liste) | `X.ListSource` → `DataSet` (Lookup-Steuerelemente) |
  | `X.IndexFieldNames := '…'` (Liste) | `X` selbst |
  | `X.MasterFields := '…'` (Liste) | `X.MasterSource` → `DataSet` (Master-Datenmenge) |
  | `X.KeyFields := '…'` (Liste) | der Datenmenge, zu der das persistente Feld `X` gehört |
  | `X.LookupKeyFields := '…'` (Liste), `X.LookupResultField := '…'` | `X.LookupDataSet` |

  Steht ein Glied der Kette nicht in der Formulardatei (etwa `DataSource` erst zur Laufzeit gesetzt), kommen keine
  Namen. Verweise auf ein anderes Datenmodul (`DataSet = DM.qryOrders`) löst dpcc wie bei `DM.qryOrders` über den
  Index auf.
- `FindComponent('…')`: die Komponenten des Formulars, das an der Stelle Besitzer ist (ohne Objekt bzw. `Self` das
  eigene, `frmMain.FindComponent` das Formular `frmMain`), ohne die Inhalte eingebetteter Frames.
  `FindChildControl('…')`: die direkten Steuerelemente von `X` bzw. des Formulars; nicht-visuelle Komponenten fehlen.
- Gespeicherte Prozeduren (`TFDStoredProc`, `TADOStoredProc`, `TSQLStoredProc`): `ParamByName` bringt die Einträge
  der Params-Sammlung aus der Formulardatei.
- Eigene Hilfsroutinen wie `GetStr(DS, 'Name')` oder `DS.Str('Name')` stellt man in `%APPDATA%\dpcc\settings.json`
  ein (nicht auf der Seite dpcc):

      "completion": {
        "fieldNameRoutines": [
          { "name": "GetStr", "nameIndex": 1, "dataSetIndex": 0 },
          { "name": "TDataSetHelper.Str", "nameIndex": 0 },
          { "name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param" }
        ]
      }

  `name` ist der Name der Routine (mit Punkt eine Methode; erkannt wird der Aufruf am letzten Teil), `nameIndex` das
  Argument mit dem Namen (ab 0), `dataSetIndex` das Argument mit der Datenmenge (ab 0; ohne: das Objekt vor dem
  Punkt), `kind` `"field"` (Vorgabe) oder `"param"`. Ungültige Einträge übergeht dpcc ohne Meldung. Vorgabe: leer.

Hinter dem Aufruf, also bei `qryOrders.FieldByName('Preis').`, wählt dpcc die `As…`-Eigenschaft vor, die zur
Feldart passt. Die Feldart kommt aus dem persistenten Feld in der Formulardatei (`TCurrencyField` → `AsCurrency`),
bei `ParamByName` und `FindParam` aus `DataType` der Params-Sammlung (`ftInteger` → `AsInteger`). Das gilt ebenso
für `FindField`, `Fields.FieldByName` und Datenmengen anderer Datenmodule; der Name im Literal wird ohne Rücksicht
auf Groß- und Kleinschreibung verglichen. Das Detail des Eintrags nennt den Grund, etwa „Feld Preis: TCurrencyField“.

| Feldart | vorgewählt |
| --- | --- |
| `TStringField`, `TWideStringField`, `TMemoField`, `TWideMemoField` | `AsString` |
| `TIntegerField`, `TSmallintField`, `TWordField`, `TShortintField`, `TByteField`, `TAutoIncField` | `AsInteger` |
| `TLargeintField` / `TLongWordField` | `AsLargeInt` / `AsLongWord` |
| `TFloatField` / `TSingleField` / `TExtendedField` | `AsFloat` / `AsSingle` / `AsExtended` |
| `TCurrencyField`, `TBCDField` / `TFMTBCDField` | `AsCurrency` / `AsBCD` |
| `TDateField`, `TTimeField`, `TDateTimeField` / `TSQLTimeStampField` | `AsDateTime` / `AsSQLTimeStamp` |
| `TBooleanField` | `AsBoolean` |
| `TBlobField`, `TGraphicField`, `TBytesField`, `TVarBytesField` | `AsBytes` |
| `TGuidField` / `TVariantField` | `AsGuid` / `AsVariant` |

Bei Parametern gelten die Eigenschaften von `TParam`: `ftBCD` → `AsBCD`, `ftFMTBcd` → `AsFMTBCD`, `ftDate` →
`AsDate`, `ftTime` → `AsTime`, `ftSmallint` → `AsSmallInt`, `ftMemo` → `AsMemo`, `ftBlob` → `AsBlob`; die übrigen
wie oben. Gibt es die Eigenschaft in der Liste nicht, nimmt dpcc den Ersatz (`AsSingle` fehlt → `AsFloat`,
`AsDate` fehlt → `AsDateTime`) oder lässt die Liste, wie sie ist.

Spalten aus den Schema-Dateien bekommen ihre Feldart aus dem Typtext: Zeichen-Typen → `AsString`, ganzzahlige →
`AsInteger` bzw. `AsLargeInt`, `DATE`/`TIME`/`TIMESTAMP` → `AsDateTime`, `BOOLEAN`/`BIT` → `AsBoolean`,
`FLOAT`/`DOUBLE`/`REAL` → `AsFloat`, `NUMERIC`/`DECIMAL` → `AsCurrency` bei höchstens 4 Nachkommastellen, sonst
`AsFloat`; bei unbekannten Typen wählt dpcc nichts vor. Das gilt auch für SQL aus dem Quelltext der Routine.

Erwartet die Stelle einen Typ (`I := qryOrders.FieldByName('Preis').`), bleiben die dazu passenden Einträge vorn;
die Eigenschaft zur Feldart steht direkt dahinter und ist nicht vorgewählt. Passt sie selbst, steht sie am Anfang
der passenden.

Die Feldart kennt dpcc nur aus persistenten Feldern, aus der Params-Sammlung und aus dem Typ einer Spalte in den
Schema-Dateien. Steht der Name sonst nur als Spalte in der SQL-Anweisung oder steht statt des Literals eine Variable,
eine Konstante oder ein zusammengesetzter Ausdruck, bleibt die Liste unverändert.

Woher ein Name aus der Formulardatei stammt, zeigt der Hover über dem Namen im String (siehe
[Formularwerte](#formularwerte)).

### Platzhalter und Dateinamen

Direkt hinter `%` im ersten Zeichenkettenargument einer Formatroutine bietet die Liste Platzhalter an (`%s`, `%d`,
`%.2f`, `%f`, `%n`, `%m`, `%x`, `%u`, `%g`, `%e`, `%p`, `%-10s`, `%0:s`, `%%`). Erkannt wird die Stelle an der
Routine und am Parameter, nicht an der Zeichenkette: `Format`, `FmtStr`, `FormatBuf`, `StrFmt`, `StrLFmt`,
`WideFormat`, `WideFmtStr`, `Exception.CreateFmt`, `CreateFmtHelp`, `TStringBuilder.AppendFormat`, `ShowMessageFmt`,
`String.Format` sowie die Formatroutinen aus den Projekteinstellungen. `FormatFloat` gehört nicht dazu. Steht die
Argumentliste `[…]` schon da und ist der Typ des passenden Arguments bekannt, kommen die dazu passenden Platzhalter
zuerst, bei `Currency` `%m`.

Die Liste kommt mit Strg+Leertaste; in Delphi 13 öffnet sie auch das Tippen von `%` an einer solchen Stelle. In
anderen Zeichenketten bietet dpcc nichts an.

Hinter `{$R `, `{$I ` und `{$L ` (auch in der Langform) zeigt die Liste die passenden Dateien relativ zur Unit. Die
Ordner liest der Server, nicht die IDE; je Ordner zählen höchstens 1000 Dateien.

### XMLDoc-Kommentare

In einer `///`-Zeile bietet die Liste nur, was in die XMLDoc passt; in gewöhnlichen Kommentaren (`//`, `{ }`,
`(* *)`) bleibt sie wie bisher leer.

- **Nach `<`:** die Tags `summary`, `param`, `returns`, `remarks`, `exception`, `typeparam`, `value`, `see`,
  `seealso`, `paramref`, `c`, `code`, `para`, `example`, `typeparamref` und `inheritdoc`. Übernommen wird das Paar,
  der Cursor steht dazwischen (`<summary>|</summary>`, `<param name="|"></param>`, `<see cref="|"/>`). Für die noch
  nicht dokumentierten Parameter der folgenden Deklaration gibt es fertige Einträge `param name="ACustomer"` ganz
  vorn; was im Block schon steht und nur einmal vorkommt (`summary`, `returns`, `remarks`, `value`, `inheritdoc`),
  rückt ans Ende, ebenso `returns` vor einer Prozedur. „Parameter abgleichen“ bleibt, wo es passt, der erste
  Eintrag.
- **Nach `</`:** das offene Tag, das innerste zuerst.
- **In `name="…"`** von `param` und `paramref`: die Parameter der Deklaration, bei `param` die noch nicht
  dokumentierten zuerst; bei `typeparam` und `typeparamref` die Typparameter.
- **In `cref="…"`:** die gewöhnliche Liste der Namen, ohne „+ Unit“-Ergänzung und ohne Klammern; nach einem Punkt die
  Mitglieder. Bei `exception` stehen die Exception-Klassen vorn.

Die Liste öffnet sich nach `<` und nach dem `"` hinter `name=` bzw. `cref=` von selbst, sonst mit Strg+Leertaste oder
beim Tippen des Namens.

### Postfix-Vorlagen

Hinter `Ausdruck.` bietet die Liste nach den Mitgliedern Kürzel an, die den Ausdruck umformen. Direkt nach dem Punkt
stehen nur die Mitglieder; eine Vorlage erscheint, sobald der Anfang ihres Kürzels getippt ist (`sl.tr` → `tryf`), und
steht hinter den Mitgliedern, die ebenso gut passen (`sl.fr`: erst `Free`, dann `free`). Angeboten wird nur, was zum
Typ passt. Anweisungen gibt es nur, wenn der Ausdruck die Zeile beginnt. Abschaltbar mit
`completion.postfixTemplates`.

| Kürzel | Ergebnis | Typ |
|---|---|---|
| `for`, `forin` | `for var Item in Liste do` | aufzählbar |
| `tryf` | `try … finally Obj.Free; end;` | Klasse |
| `ifa`, `notnil` | `if Assigned(X) then` | Klasse, Interface, Zeiger |
| `nil` | `if not Assigned(X) then` | Klasse, Interface, Zeiger |
| `not` | `not B` | Boolean |
| `if` | `if B then` | Boolean |
| `fmt` | `Format(S, [])` | String |
| `free` | `FreeAndNil(Obj);` | Klasse |
| `try` | `var Foo := TFoo.Create; try … finally Foo.Free; end;` | Konstruktoraufruf |
| `var` | `var Name := X;` | bekannter Typ |
| `exit` | `Exit(X);` | in einer Funktion |

### Code-Vorlagen der IDE

Die Liste zeigt auch die Code-Vorlagen der IDE (Live Templates wie `for`, `try..finally`, `case`,
samt eigener Vorlagen). Angeboten werden sie nur ab einem getippten Zeichen und nur dort, wo ihre Kontextangabe passt:

| Kontext der Vorlage | Stelle |
|---|---|
| Anweisung (`methodbody`) | am Anfang einer Anweisung in einem Rumpf |
| Typdeklaration (`typedecl`, etwa `class`) | im type-Abschnitt am Anfang einer Deklaration |
| Mitglied (`memberdecl`) | im Klassenrumpf am Anfang eines Mitglieds |
| Deklaration (`decl`, `methoddecl`) | im Deklarationsteil am Anfang einer Deklaration |

Vorlagen ohne Kontextangabe (Kommentare, XMLDoc, `region`, `todo`, `prop` …) bietet dpcc nicht an. Nie nach „.“,
mitten in Ausdrücken, in `uses`, in Kommentaren oder Zeichenketten.

- In der Liste steht die Art `template`, der Name fett, dahinter gedämpft die Beschreibung der Vorlage. Die Doku neben
  der Liste zeigt ihren Code in Kurzform.
- Rangfolge bei gleichem Namensanfang: hinter Schlüsselwörtern und Symbolen, die ohne Zutun gelten, vor Einträgen mit
  „+ Unit“. Ein genauer Namenstreffer (etwa `forb`) steht oben. Heißt eine Vorlage wie ein Schlüsselwort (`for`,
  `try`, `if`, `case`), erscheinen beide, das Schlüsselwort zuerst.
- Enter, Tab oder Doppelklick setzt die Vorlage über die IDE ein: Ihre Punkte und Skripte (etwa Variable deklarieren,
  `case`-Zweige füllen) wirken wie bei der IDE, Tab springt zwischen den Punkten. Die eigene
  Vorlagen-Vervollständigung der IDE löst dabei nicht zusätzlich aus. Kann die IDE eine Vorlage nicht einsetzen,
  setzt dpcc ihren Code mit eigenen [Platzhaltern](#platzhalter) ein (Punkte als Platzhalter, `|end|` als
  Endposition, ohne Skripte).
- Abschaltbar mit „Code-Vorlagen der IDE in der Liste zeigen“ (wirkt nach OK ohne Neustart, siehe
  [Einstellungen](settings.md#vervollständigung)). Die Vorlagen-Optionen im Code-Insight-Dialog der IDE ändert dpcc
  nicht.

## Platzhalter

Manche Einträge setzen Text mit Platzhaltern ein, etwa Postfix-Vorlagen oder das Gerüst einer anonymen Methode.
dpcc führt die Platzhalter selbst:

| Taste | Wirkung |
|---|---|
| tippen | ersetzt die Vorgabe des aktuellen Platzhalters |
| Tab | nächster Platzhalter; nach dem letzten an die Endposition |
| Umschalt+Tab | vorheriger Platzhalter |
| Enter | beenden und an die Endposition springen |
| Esc | an Ort und Stelle beenden |

Der aktuelle Platzhalter ist durchgezogen umrahmt, verknüpfte gestrichelt, die übrigen gepunktet. Hinter der Zeile
steht „Platzhalter 1 / 3 · Tab weiter · Esc fertig“. Verknüpfte Platzhalter mit derselben Nummer gleicht dpcc an.
Eine Änderung außerhalb oder ein Wechsel der Ansicht beendet den Modus.

Das Ende des Modus ändert den Text nicht: Tab nach dem letzten Platzhalter und Enter setzen nur den Cursor an die
Endposition, Esc lässt ihn stehen. Strg+Z nimmt das Einsetzen und die Eingaben in den Schritten der IDE zurück.

### Argumente vorbelegen

Ist „Argumente beim Übernehmen vorbelegen“ an (Vorgabe aus, siehe [Einstellungen](settings.md#beim-übernehmen)),
setzt dpcc beim Übernehmen einer Routine mit Parametern zwischen die ergänzten Klammern je Parameter einen
Platzhalter, etwa `Speichern(Kunde, Index)`:

- Vorbelegt ist eine passende lokale Variable, sonst der Name des Parameters. Für `var`- und `out`-Parameter nimmt
  dpcc nur eine Variable desselben Typs.
- Steht der Name des Parameters im Platzhalter und bezeichnet er an der Stelle noch nichts, öffnet dpcc am markierten
  Platzhalter die Liste; ganz oben steht „var Year: Word anlegen“. Erst das Übernehmen legt die Variable im
  var-Abschnitt der Routine an, der Platzhalter-Modus bleibt, Tab springt weiter. Der nächste Name gleichen Typs
  kommt in dieselbe Zeile: Aus `Year: Word;` wird `Year, Month: Word;`. Esc schließt die Liste ohne Deklaration.
  Einfügestelle und Grenzen wie bei
  [Lokale Variable aus Zuweisung deklarieren](#lokale-variable-aus-zuweisung-deklarieren); nicht bei offenen Arrays,
  untypisierten Parametern und Überladungen und nicht, wenn der Typ an der Stelle erst einen uses-Eintrag bräuchte.
  Den Eintrag zeigt auch Strg+Leertaste an einem Argument, das genau so heißt wie der Parameter. Abschaltbar mit dem
  Registry-Wert `DeclareLocal`.
- Direkt darunter steht „const Year = 0 anlegen“: Der Eintrag legt den Namen als Konstante im const-Abschnitt der
  Routine an, jede weitere in einer eigenen Zeile. Der Wert ist ein neutraler Anfangswert, den du danach einträgst:
  `0` für Ganzzahlen, `0.0` für Gleitkomma- und Datumstypen, `''` für Zeichenketten, `#0` für Zeichen, `False` für
  Boolean. Bei anderen Typen und bei `var`- und `out`-Parametern gibt es nur den var-Eintrag.
- Parameter mit Vorgabewert bleiben weg.
- Nur bei Routinen ohne Überladungen; sonst bleibt es bei `Name()` mit dem Cursor in der Klammer. Ebenso, wenn man
  schon weitergetippt hat, bevor die Platzhalter da sind.
- Der erste Platzhalter ist markiert, die Parameterhilfe ist offen und zeigt seinen Parameter. Tab und Umschalt+Tab
  springen zwischen den Argumenten, die Parameterhilfe folgt. Enter springt hinter die schließende Klammer.
- Anders als in Vorlagen öffnen Tippen und „.“ im Platzhalter die Liste wie sonst im Code (siehe
  [Öffnen beim Tippen](#öffnen-beim-tippen)), Strg+Leertaste ohnehin. Ist die Liste offen, gehören ihr Enter, Tab,
  Esc und die Pfeiltasten; erst ohne Liste springt Tab zum nächsten Platzhalter.
- Übernimmt man aus der Liste, steht der Eintrag im Platzhalter und der Modus läuft weiter. Eine Routine bekommt dort
  nur ihre Klammern, keine weiteren Platzhalter. Ändert das Übernehmen zusätzlich etwas außerhalb des Platzhalters
  (etwa eine Unit in `uses`), endet der Modus; der Text bleibt.
- Ein Esc beendet Parameterhilfe und Platzhalter-Modus zusammen, der Text bleibt, wie er ist. Ist die Liste offen,
  schließt das erste Esc nur sie.
- Das Ende des Modus (Esc, Enter oder Tab nach dem letzten Platzhalter) ändert den Text nicht. Strg+Z nimmt Name,
  Klammern und Argumente in den Schritten der IDE zurück.
- Gilt in den Betriebsarten Plugin und Server.

## Mengenmodus

In einem Mengenkonstruktor (`Anchors := [akLeft, |`) zeigt die Liste alle Werte des Elementtyps mit
Kontrollkästchen. Werte, die schon in der Klammer stehen, sind angehakt. Die Überschrift lautet etwa
„TAnchors · Menge von TAnchorKind“.

| Taste | Wirkung |
|---|---|
| Leertaste | gewählten Wert anhaken oder abhaken |
| Enter oder Tab, nachdem in dieser Liste die Leertaste gedrückt wurde | ganze Klammer neu schreiben: genau die angehakten Werte in Deklarationsreihenfolge, ohne Haken `[]`; bei `{$SCOPEDENUMS ON}` mit Typpräfix |
| Enter oder Tab, ohne dass in dieser Liste die Leertaste gedrückt wurde | den gewählten Wert zusätzlich anhaken und die Klammer wie oben neu schreiben: die vorhandenen Werte und der gewählte |
| Esc | verwerfen |

Die Fußzeile zeigt „Leertaste wählen · Enter einfügen · Esc verwerfen“ und die Zahl der gewählten Werte.

Dieselbe Liste dient für „Interface implementieren“: fehlende Methoden, alle angehakt; Enter fügt die angehakten ein.

## Nach Art filtern

Strg+→ in der offenen Liste zeigt nur noch eine Art von Einträgen; jedes weitere Strg+→ geht reihum weiter:
Alle → Methoden → Eigenschaften → Felder, Variablen, Konstanten → Typen → Alle. Strg+← oder Strg+Umschalt+→ geht
rückwärts.

- Methoden sind function, procedure, constructor und destructor; Eigenschaften auch Ereignisse; zu Feldern,
  Variablen und Konstanten zählen auch Parameter und Werte einer Aufzählung; Typen sind type, Klassen, Interfaces,
  Records, Aufzählungen und Attribute.
- Schlüsselwörter, Vorlagen, Postfix-Vorlagen und Einträge, die Code anlegen („Neue Methode …“, Deklarationen eines
  unbekannten Namens), stehen nur unter „Alle“.
- Eine Gruppe ohne Treffer wird übersprungen. Hat keine Gruppe Treffer, bleibt die Liste, wie sie ist.
- Die Fußzeile nennt den aktiven Filter, etwa „Methoden (12) · Strg+→ weiter“. Ohne Filter bleibt sie wie bisher.
- Die Auswahl springt auf den ersten Eintrag der Gruppe.
- Weitertippen filtert wie gewohnt innerhalb der Gruppe. Passt kein Eintrag der Gruppe zum Getippten, zeigt die Liste
  alle Treffer; passt wieder einer (etwa nach der Rücktaste), gilt der Filter wieder.
- Ein weiteres Strg+Leertaste (mehr zeigen) behält den Filter.
- Beim Schließen der Liste gilt wieder „Alle“. Ist die Liste zu, gehören die Tasten dem Editor.
- Im Mengenmodus und bei „Interface implementieren“ wirken die Tasten nicht.
- Abschaltbar mit „Liste nach Art filtern“ auf der Optionsseite (siehe [Einstellungen](settings.md)); dann gehören
  Strg+→ und Strg+← auch bei offener Liste dem Editor.

## Favoriten

Strg+D in der offenen Liste heftet den gewählten Eintrag an oder löst ihn. Das ist fest eingeschaltet (siehe
[Einstellungen](settings.md#fest-eingestellte-werte)).

- Ein Favorit gilt für ein Paar aus Typ und Member. Der Typ ist die deklarierende Klasse, auf Unit-Ebene die Unit.
  Ein Favorit `TDataSet.Open` gilt damit für jede Datenmenge.
- Höchstens 5 Favoriten je Typ. Ein weiterer ersetzt keinen; die Fußzeile meldet „Schon 5 Favoriten bei …“.
- Angeheftete Einträge stehen oben, wenn sie zum Getippten passen.
- dpcc speichert sofort in `%APPDATA%\dpcc\favorites.json`.
- Eine Liste der Favoriten auf der Optionsseite gibt es nicht mehr; gelöst wird mit Strg+D auf dem Eintrag.

## Übernehmen

Was beim Übernehmen passiert, ist größtenteils einstellbar (Abschnitt „Beim Übernehmen“, siehe
[Einstellungen](settings.md#beim-übernehmen)):

- **Klammern**: Bei Routinen mit Parametern ergänzt dpcc die Klammern, setzt den Cursor dazwischen und öffnet die
  Parameterhilfe. Ohne Parameter (`Clear`) oder wenn schon „(“ folgt, ergänzt dpcc keine Klammern und öffnet die
  Parameterhilfe nicht. Tippt man direkt vor der automatisch eingefügten
  schließenden Klammer ein „)“, überspringt dpcc die automatische, statt „))“ zu erzeugen.
- **Schreibweise**: `showmessage` wird zu `ShowMessage` (fest eingeschaltet).
- **Unit in uses**: siehe „+ Unit“.
- **Commit-Zeichen**: „(“, „;“ und „.“ übernehmen.
- **Mitten im Wort**: Steht rechts vom Cursor noch ein Teil des Bezeichners, ersetzt dpcc ihn nur, wenn der gewählte
  Eintrag mit ihm endet (Groß-/Kleinschreibung egal): `Fo|Bar` und `FooBar` ergibt `FooBar`, `TStringL|ist` und
  `TStringList` ergibt `TStringList`. Sonst fügt dpcc nur ein, und der Rest bleibt stehen: `Fo|Bar` und `Format`
  ergibt `Format|Bar`, dann ohne Klammern. Steht hinter dem ersetzten Wort schon „(“, kommt keine zweite dazu. Gilt
  in den Betriebsarten Plugin und Server, auch für `uses`-Namen, Namensvorschläge und Feldnamen in Strings; keine
  Einstellung.

## Anweisung vervollständigen

Alt+Eingabe stellt die Anweisung fertig, in der die Schreibmarke steht (wo in der Zeile, ist gleich), und setzt die
Schreibmarke dorthin, wo es weitergeht. Alle Änderungen sind ein Rückgängig-Schritt.

| Steht da | Wird daraus |
|---|---|
| `Foo(1, Bar(2` | `Foo(1, Bar(2));`, Schreibmarke in einer neuen Zeile darunter |
| `ShowMessage('Hallo` | `ShowMessage('Hallo');` |
| `X := 1` | `X := 1;` und neue Zeile; ein Kommentar am Zeilenende bleibt hinter dem `;` |
| `if X > 0` | `if X > 0 then`, darunter `begin`, eingerückte leere Zeile mit der Schreibmarke, `end;` |
| `while X`, `for I := 0 to 9`, `for S in L`, `with X` | dasselbe mit `do` |
| `case X` | `case X of`, eingerückte Zeile, `end;` |
| `if X then`, `… do`, `else` ohne Rumpf | `begin`, eingerückte Zeile, `end;` |
| `begin`, `case X of` ohne `end` | eingerückte Zeile, `end;` |
| `try` ohne Abschluss | eingerückte Zeile, `finally`, `end;` |
| `repeat` ohne Abschluss | eingerückte Zeile, `until ;` |
| `Wert := 5` (Name noch unbekannt) | `Wert := 5;` und dazu `Wert: Integer;` im var-Abschnitt der Routine |

- Vor `else` kommt kein `;` (der Block endet dann mit `end`), ebenso nicht nach `begin`, `then`, `do`, `of`, `try`,
  `repeat` und nicht im Klassenkopf oder nach `private`/`public`. Steht unter einem Kopf schon ein eingerückter Rumpf,
  ergänzt der Befehl nur das Wort (`then`, `do`).
- Einrückung und Zeilenende kommen aus der Datei: Die neue Zeile steht unter dem Anfang der Anweisung, eine Stufe
  tiefer um die Blockeinrückung der Editoroptionen bzw. um einen Tab, wenn die Zeile mit Tabs eingerückt ist.
- Ist die Stelle nicht eindeutig, ändert der Befehl nichts: Schreibmarke in einem Kommentar oder einer Zeichenkette,
  die Anweisung geht in der nächsten Zeile weiter (Operator, `then` …), schon vollständige Anweisung, anonyme
  Methoden, Ausdrücke mit `if`, `asm`.
- Gilt in den Betriebsarten Plugin und Server. Abschaltbar mit „Befehl ‚Anweisung vervollständigen‘ (Alt+Eingabe)“
  (siehe [Einstellungen](settings.md#vervollständigung)).

### Lokale Variable aus Zuweisung deklarieren

Steht die Schreibmarke in einer Zeile `Name := Ausdruck;` einer Routine und ist `Name` dort noch unbekannt, legt
Alt+Eingabe zusätzlich `Name: Typ;` im var-Abschnitt der Routine an, im selben Rückgängig-Schritt. Der Typ ist der
der rechten Seite: `5` → `Integer`, `1.5` → `Double`, `'Text'` → `string`, `'a'` → `Char`, `True` → `Boolean`,
`TKunde.Create` → `TKunde`, ein Funktionsaufruf → sein Ergebnistyp, `DS.FieldByName('X').AsString` → `string`.

Mit Strg+Leertaste am Ende einer solchen Zeile oder direkt hinter dem unbekannten Namen vor `:=` steht ganz oben der
Eintrag „var Wert: Integer anlegen“; er fügt nur die Deklaration ein, die Zeile bleibt, wie sie ist. Gleich in den
Betriebsarten Plugin und Server.

- Die Deklaration kommt ans Ende des var-Abschnitts der Routine, eingerückt wie dessen erste Zeile. Ohne
  var-Abschnitt entsteht einer vor `begin` (`var` in der Einrückung von `begin`, die Deklaration eine Stufe tiefer).
  Nie als Inline-Variable.
- Generische Typen nur so, wie sie im Quelltext stehen (`TList<TKunde>.Create` → `TList<TKunde>`) oder wenn alle
  Teile an der Stelle bekannt sind; Arrays und andere Typbeschreibungen nicht.
- Liegt der Typ in einer Unit, die noch nicht in `uses` steht, gibt es die Deklaration nur zusammen mit dem
  uses-Eintrag wie bei „+ Unit“: mit „Unit automatisch in uses eintragen“ und nicht ausgeschlossener Unit.
- Nichts geschieht, wenn der Typ nicht sicher bekannt ist (auch bei `nil` und `[]`), der Name schon etwas bezeichnet
  (Variable, Parameter, Feld, Property, Routine, Typ, Unit; auch bei Klassen mit unbekanntem Vorfahren), bei
  `Result` und `Self`, außerhalb einer Routine (Hauptprogramm, initialization), in `with` und in anonymen Methoden,
  wenn die rechte Seite in der nächsten Zeile weitergeht oder hinter der Anweisung noch Code steht, und solange der
  Index lädt.
- Abschaltbar nur über die Registry: DWORD `DeclareLocal` unter `HKCU\Software\dpcc\IdePlugin`, 0 = aus (siehe
  [Einstellungen](settings.md#ablage)). Wirkt ab dem nächsten Tastendruck bzw. der nächsten Liste.

## Parameterhilfe

Strg+Umschalt+Leertaste in einem Aufruf zeigt die Signaturen der aufgerufenen Routine an der öffnenden Klammer.
Von selbst erscheint sie auch, wenn dpcc beim Übernehmen die Klammern ergänzt (siehe [Übernehmen](#übernehmen)); ist
sie für diesen Aufruf schon offen, bleibt sie stehen.

- Alle Überladungen stehen untereinander. In der gewählten ist der aktive Parameter fett und unterstrichen.
  Überladungen mit zu wenigen Parametern sind gedämpft.
- Vorgewählt ist die erste Überladung, zu der die bisherigen Argumente passen. Dafür zählen Literale, Namen und der
  Typ von Ausdrücken wie `Liefere(1)`, `Liste[i]` oder `A + 1`.
- Ein Klick wählt eine Überladung; Strg+Alt+↑ / Strg+Alt+↓ wechselt sie. Alt+↑ bleibt bei der IDE („Deklaration
  suchen“), die Pfeile allein bewegen den Cursor.
- Bei verschachtelten Aufrufen zeigt eine Pfadzeile oben die äußeren Aufrufe, etwa „ShowMessage › Format“.
- Darunter stehen Name und Beschreibung des aktiven Parameters aus der XMLDoc (ohne `<param>`: „nicht
  dokumentiert“), Standardwerte („optional, Standard …“) und die Beschreibung der Methode.
- Erlaubt keine Überladung so viele Argumente, steht dort „Keine Überladung mit n Parametern.“
- Ist die Vervollständigungsliste offen oder unten kein Platz, steht die Parameterhilfe über der Zeile.
- Esc schließt. Sie schließt auch, wenn der Cursor den Aufruf verlässt (auch durch „)“), bei Fokusverlust, Scrollen
  oder Wechsel des Reiters.
- Wird die schließende Klammer entfernt und steht der Cursor danach in einem Aufruf, erscheint die Hilfe erneut;
  nicht für einen Aufruf, dessen Hilfe mit Esc geschlossen wurde.

### Welche Aufrufe sie kennt

- **Geerbte Überladungen**: Trägt eine Methode der Ableitung `overload`, stehen die gleichnamigen Methoden der
  Vorfahren mit in der Liste (`TAbgeleitet.Add(const S: string)` und das geerbte `Add(A: Integer)`). Ohne
  `overload` verdeckt die Ableitung sie wie beim Compiler.
- **Prozedurtypen**: Aufrufe über Variablen, Felder, Properties und Parameter eines Prozedurtyps zeigen dessen
  Signatur, etwa `FOnChange(Self` (`TNotifyEvent`), `Callback(1` oder `AProc(` mit `AProc: TProc<Integer>`. Bei
  generischen Typen sind die Typargumente eingesetzt (`TProc<Integer> = reference to procedure (Arg1: Integer)`).
- **Typargumente vor der Klammer**: `Foo<Integer>(` zeigt nur die generische Überladung, mit eingesetztem
  Typargument.
- **Index-Properties**: `Liste.Items[` und `Liste[` (default-Property) zeigen die Indexparameter, mit
  Strg+Umschalt+Leertaste oder beim Komma. Steht die eckige Klammer in einem Aufruf (`Foo(Liste[`), bleibt es bei
  dessen Signaturen; bei einem Array statt einer Property erscheint nichts.

### Platzhalter von Format

Bei `Format` und anderen Formatroutinen nennt eine Zeile den Platzhalter zum Argument am Cursor, etwa „Platzhalter 2
von 2 erwartet ganzzahlig“. Sie warnt bei überzähligen Argumenten, ungültigen Platzhaltern und Typkonflikten mit
Literalen. Platzhalter und Argument bekommen im Editor dieselbe Hintergrundfarbe, solange die Parameterhilfe offen
ist. Das ist fest eingeschaltet und entfällt nur mit der ganzen Parameterhilfe („Parameter-Hint bei „(“ und „,““).

## Hover

Verweilt die Maus 500 ms über einem Bezeichner, zeigt dpcc darunter einen Tooltip. Die IDE wartet dabei nie auf
den Server.

Inhalt, von oben nach unten (leere Abschnitte entfallen):

| Abschnitt | Inhalt |
|---|---|
| Wert im Debugger | Ausdruck und Wert bei angehaltenem Programm, bis zur Antwort „wird ausgewertet …“ |
| Kopfzeile | Art und Signatur, auch mehrzeilig vollständig |
| Herkunft, Fundort | Art in Worten, Bibliothek, Herkunft; Datei und Zeile |
| Wert, Veraltung | Wert einer Konstante, auch aus einfachen Ausdrücken; `deprecated`, `platform`, `experimental`; nicht aktiver Zweig |
| Formular | bei Komponenten des Formulars bzw. eines Datenmoduls die Werte aus der Formulardatei (siehe [Formularwerte](#formularwerte)) |
| XMLDoc | Zusammenfassung, Parameter, Rückgabe, Ausnahmen, Hinweise, Beispiel, Siehe auch; `<inheritdoc/>` wird aufgelöst; ohne `///` der normale Kommentar (siehe unten) |
| published-Mitglieder | bei Komponentenklassen Properties und Ereignisse samt geerbter |
| Vererbung | Vererbungskette bzw. Zieltyp einer Klassenreferenz |

Ist der Tooltip höher als der Platz oder als die eingestellte Zeilenzahl, scrollt die XMLDoc mit dem Mausrad.

Der Tooltip schließt 300 ms nachdem die Maus Bezeichner und Tooltip verlassen hat, sofort bei Esc und jeder anderen
Taste (außer Umschalt, Strg, Alt allein), bei Mausklick, Scrollen, Größenänderung und wenn die IDE inaktiv wird.
Ist eine Vervollständigungsliste, eine Parameterhilfe oder ein Menü offen, erscheint kein Tooltip.

Strg+Klick durch den Tooltip: Solange Strg gedrückt ist, gehen Maus und Klick durch den Tooltip an den Editor
darunter. Steht die Maus über dem Tooltip, schließt Strg ihn. So bleibt auch ein Wort, das der Tooltip verdeckt, mit
Strg+Klick erreichbar.

### Signatur, Kommentare und Werte

- **Signatur:** Zieht sich eine Deklaration über mehrere Zeilen, zeigt die Kopfzeile sie vollständig (Parameter,
  Ergebnis und Direktiven wie `virtual` oder `stdcall`) als eine Zeile ohne Kommentare. Bei Klassen, Records und
  Interfaces bleibt es bei der ersten Zeile. Sehr lange Köpfe kürzt dpcc nach 1000 Zeichen mit „…“.
- **Abgeleiteter Typ:** Bei Inline-Variablen ohne Typangabe (`var X := TFoo.Create;`, `for var I := 0 to …`) setzt
  dpcc den Typ ein, der aus dem Ausdruck folgt: `var X: TFoo := TFoo.Create;`. Lässt sich der Typ nicht sicher
  bestimmen, bleibt die Zeile wie im Quelltext.
- **Kommentare als Doku:** XMLDoc mit `///` hat Vorrang. Ohne sie zeigt dpcc den normalen Kommentarblock direkt über
  der Deklaration (`//`, `{ }` oder `(* *)`, ohne Leerzeile dazwischen) und den Kommentar am Ende der Zeile mit dem
  Namen. Nicht als Doku gelten Datei- und Lizenzköpfe (Block am Dateianfang oder mit Wörtern wie Copyright, License,
  Lizenz), Blöcke hinter einer Leerzeile, Trennlinien wie `//-----`, ein einzelner Name wie `{ TFoo }` und
  auskommentierter Code (Zeilen mit `:=`, auf `;` endende Anweisungen, `begin`/`end` …); besteht ein Block
  überwiegend aus Code, entfällt er ganz. Den Kommentar am Zeilenende zeigt die Kopfzeile nicht mehr.
- **Werte:** Konstanten zeigen ihren Wert auch bei einfachen Ausdrücken: Ganzzahlen mit
  `+ - * div mod and or xor not shl shr`, Vorzeichen und Klammern, Texte mit `+` und Verweise auf andere Konstanten
  der Unit oder aus dem Index (`cMax = cBase * 2`). Was dpcc nicht sicher berechnen kann (Gleitkomma, Funktionen wie
  `High` oder `Ord`, Vergleiche, Kreise), zeigt keinen Wert.
- **Nicht aktive Zweige:** Über einer Deklaration in einem Zweig, der unter der aktuellen Konfiguration nicht gilt
  (`{$IFDEF …}`), zeigt der Hover ihren Kopf und Kommentar aus der Datei mit dem Hinweis „Nicht aktiv“ und der
  Bedingung.

Kommentare stehen nicht im Index; der Hover liest sie bei Bedarf aus der einen Datei der Deklaration.

### Formularwerte

Über einer Komponente des Formulars (`qryOrders`, `dsOrders`, `edName`) zeigt der Hover unter der Deklaration einen
Block **Formular** mit dem, was die Formulardatei über ihre Daten sagt; die Überschrift verweist auf die Zeile in
der Formulardatei:

| Komponente | Werte |
|---|---|
| Datenmenge | Klasse (wenn sie von der deklarierten abweicht), SQL-Text umbrochen vor `from`, `where`, `and` … (höchstens 8 Zeilen), Zahl der persistenten Felder und der Parameter, `Connection`/`Database`, `MasterSource` |
| `TDataSource` | `DataSet` |
| Datensensitive Controls | `DataSource` mit der Datenmenge dahinter (`dsOrders → qryOrders`), `DataField`; bei Lookup-Controls `ListSource`, `KeyField`, `ListField` |
| Andere Komponenten | `Caption`, `Text`, `Hint` |

Für Komponenten anderer Datenmodule (`DM.qryOrders`) liest dpcc die Formulardatei der Unit des Datenmoduls. Ohne
Formulardatei oder ohne die Komponente darin bleibt der Hover wie bisher; hat die Komponente keinen der genannten
Werte, zeigt er wie bisher alle Properties aus der Formulardatei.

Über dem Namen an den Stellen, die die Datenmenge selbst nennen (`FieldByName('Preis')`, `FindField('…')`,
`ParamByName('…')`, `FindParam('…')`, `FieldValues['…']`, `Locate`, `Lookup` …), nennt der Hover seine Herkunft:
„Persistentes Feld `qryOrdersPreis: TCurrencyField` von `qryOrders`“, „Spalte der SQL-Anweisung von `qryOrders`“
(mit der Anweisung), „Platzhalter `:ID` der Anweisung von `qryOrders`“ oder „Eintrag der Params-Sammlung von
`qryOrders` (ftInteger)“. Kennt die Formulardatei den Namen nicht, erscheint dort kein Hover. An
`DataField := '…'`, `FindComponent('…')` und verwandten Stellen bleibt der Hover wie bisher. Weist die Routine der
Datenmenge vor der Stelle SQL zu (siehe [FieldByName und Formulare](#fieldbyname-und-formulare), auch im Rumpf von
`with Q do`), gilt wie bei den Vorschlägen diese Anweisung; der Block heißt dann „Quelltext“ und verweist auf die
Zeile der Zuweisung.

### Werte beim Debuggen

Ist das Programm angehalten und die Einstellung „Werte beim Debuggen zeigen“ an, wertet dpcc den Ausdruck unter
der Maus über den Debugger der IDE aus. Die Auswertung ruft nichts im Programm auf. Der Wert steht ganz oben.

### Help Insight

Solange der Tooltip von dpcc an ist, schaltet dpcc Help Insight der IDE ab, damit nicht zwei Tooltips erscheinen.
Details unter [Einstellungen](settings.md#was-dpcc-an-der-ide-umstellt).

## Sprache

Die Texte von dpcc sind deutsch, wenn die IDE deutsch ist, sonst englisch. Bezeichner, Signaturen und XMLDoc werden
nie übersetzt.
