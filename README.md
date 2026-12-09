Deutsch | [English](README.en.md) | [Français](README.fr.md)

# dpcc – Delphi Pascal Code Completion

Version 0.1.1 · [Versionshinweise](docs/releases/v0.1.1_de.md) · [Setup herunterladen](https://github.com/nrodear/DelphiCodeCompletion/releases/latest)

dpcc ist ein Plugin (Design-Time-Package) für die Delphi-IDE. Es bringt eine eigene Code-Vervollständigung
mit, die einen eigenen Index über Projekt, Suchpfade und Bibliothek aufbaut: im IDE-Prozess oder, in der Betriebsart
Server, in einem eigenen Prozess (`dpcc.LspServer.exe`).

Ausführliche Dokumentation: [docs/de/index.md](docs/de/index.md).

## Funktionen

- **Vervollständigung mit Strg+Leertaste**: schlichte Liste der passenden Bezeichner (Art, Name, Signatur).
  Steht ein Bezeichner in einer Unit, die noch nicht im `uses`-Abschnitt steht, zeigt die Liste „+“ und den Namen
  der Unit (etwa „+ System.SysUtils“) und trägt die Unit beim Übernehmen ein. Passendes zum erwarteten Typ steht
  oben, das folgende Schlüsselwort ist vorgewählt; ein zweites Strg+Leertaste zeigt mehr, auch Ketten wie
  `Customer.Address.City`.
- **Angebote je nach Stelle**: Units im `uses`-Abschnitt, Methoden zum Überschreiben, fehlende Methoden eines
  Interface, der Kopf nach `procedure TKlasse.`, Ereignisbehandler mit „Neue Methode …“, Werte im Mengenmodus,
  Felder in Record-Konstanten, Compilerdirektiven, Dateinamen nach `{$I`/`{$R`, Platzhalter von `Format`,
  XMLDoc-Tags, dazu Code-Vorlagen der IDE und Postfix-Vorlagen.
- **Anweisung vervollständigen mit Alt+Eingabe**: schließt Klammern, ergänzt `then`/`do`/`of`, `begin … end` und
  das fehlende „;“, als ein Rückgängig-Schritt.
- **Parameterhilfe mit Strg+Umschalt+Leertaste**: Signaturen der aufgerufenen Routine, der aktuelle Parameter
  ist hervorgehoben.
- **Hover**: Tooltip über einem Bezeichner mit Deklaration, Fundort und XMLDoc-Kommentar; beim Debuggen
  zusätzlich der Wert der Variablen.
- **Strg+Klick**: in Delphi 13 von dpcc (Deklaration, Implementierung, Bibliothek); in Delphi 12 hilft dpcc nach,
  wenn die IDE nicht springt.
- **Formularwissen in Zeichenketten**: Feldnamen in `FieldByName('…')` und Komponenten aus den Formularen (DFM)
  des Projekts; ebenso in `FieldValues`, `Locate`, `Lookup`, `DataField := '…'`, `FindComponent` und eigenen
  Hilfsroutinen, mit SQL aus dem Quelltext, Spalten aus Schema-Dateien bei `select *` und vorgewählter
  `As…`-Eigenschaft zur Feldart; ohne Datenbankverbindung.

Alles im Einzelnen: [Bedienung](docs/de/usage.md). Was das erste Release enthält und wo seine Grenzen liegen:
[Versionshinweise 0.1.0](docs/releases/v0.1.0_de.md). Was 0.1.1 korrigiert:
[Versionshinweise 0.1.1](docs/releases/v0.1.1_de.md).

dpcc läuft je Delphi-Version in einer von drei Betriebsarten (**Tools › Optionen › Drittanbieter › dpcc**). In der
Betriebsart Plugin kommen auch die Liste nach „.“ und die Parameterhilfe bei „(“ und „,“ von dpcc; sein
Sprachserver läuft in der IDE. Die Betriebsart Server (Vorgabe nach der Installation; ohne `dpcc.LspServer.exe` gilt
Plugin) zeigt dieselben Fenster, der Sprachserver läuft aber als eigener Prozess `dpcc.LspServer.exe`, den dpcc
selbst startet: Der Index liegt außerhalb der IDE, und ein Absturz des Servers reißt die IDE nicht mit. In der
Betriebsart Aus arbeitet Delphi mit DelphiLSP ohne dpcc. In Delphi 13 ist dpcc in Plugin und Server der
Code-Insight-Anbieter; der Wechsel von oder zu Aus stellt ihn um (mit OK sofort oder nach dem Neustart von Delphi),
zwischen Plugin und Server wechselt Delphi 13 mit OK sofort. In Delphi 12 bleibt der Anbieter DelphiLSP, und jeder
Wechsel der Betriebsart gilt erst nach dem Neustart von Delphi 12. Details:
[Bedienung](docs/de/usage.md#zusammenspiel-mit-delphilsp),
[Einstellungen](docs/de/settings.md#betriebsart) und [LSP-Server](docs/de/lsp-server.md#betriebsart-server).

## Voraussetzungen

- Delphi 13 / RAD Studio 37.0 oder Delphi 12 / RAD Studio 23.0, je die 32-Bit-IDE. Die 64-Bit-IDE von Delphi 13
  und Delphi 11 und älter werden nicht unterstützt.
- Für den eigenen Bau gibt es für Delphi 12 eine eigene Projektgruppe ohne Tests
  (siehe [Bauen für Delphi 12](docs/de/installation.md#bauen-für-delphi-12)).

## Installieren

### Setup aus dem GitHub-Release

1. `dpccSetup-0.1.1.0.exe` aus dem [GitHub-Release v0.1.1](https://github.com/nrodear/DelphiCodeCompletion/releases/latest)
   herunterladen.
2. Alle Delphi-Instanzen schließen.
3. Das Setup ausführen und die Delphi-Versionen wählen. Die Komponente „LSP-Server“ (für die Betriebsart Server)
   ist vorgewählt.

Das Setup installiert dpcc für den aktuellen Benutzer in Delphi 12 und/oder 13, ohne Administratorrechte, und setzt
Known Packages und PATH der IDE selbst. Im Release liegt daneben `dpcc.LspServer-0.1.1.zip` mit der EXE in 32 und
64 Bit (auch als eigenständiger LSP-Server für andere Editoren). Siehe
[Mit dem Setup installieren](docs/de/installation.md#mit-dem-setup-installieren).

### Eigener Bau

Die Projektgruppe `dpcc_d13.groupproj` in der IDE öffnen und alle Projekte bauen (Win32, Debug). Die Ausgabe landet
unter `Output\Win32\Debug` (BPLs in `Bpl`, das Testprogramm und der eigenständige LSP-Server `dpcc.LspServer.exe` in `Bin`, siehe [LSP-Server](docs/de/lsp-server.md); die 64-Bit-EXE entsteht in einem eigenen Schritt unter `Output\Win64\Debug\Bin`). Für Delphi 12 ist es
`dpcc_d12.groupproj` mit der Konfiguration D12 (nie Debug) und der Ausgabe unter `Output\Win32\D12`. Mehr dazu:
[Entwicklung](docs/de/development.md).

Danach das Plugin eintragen:

1. In der IDE über **Komponenten › Packages installieren** die Datei
   `Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl` hinzufügen.
2. `dpcc.Plugin370.bpl` braucht zur Laufzeit die sieben BPLs `dpcc.Text370`, `dpcc.WinBase370`,
   `dpcc.Common370`, `dpcc.Windows370`, `dpcc.Server370`, `dpcc.Core370` und `dpcc.UI370`. Windows sucht sie
   über den PATH. Der Ordner `Output\Win32\Debug\Bpl` muss deshalb im PATH der IDE stehen.
3. Unter Delphi 12 heißen die Dateien `…290.bpl` (Plugin `dpcc.Plugin290.bpl`), der Ordner ist
   `Output\Win32\D12\Bpl`.

#### PATH der IDE setzen

Der Eintrag gehört in die PATH-Überschreibung der IDE (**Tools › Optionen › IDE › Umgebungsvariablen ›
Benutzerdefinierte Überschreibungen**), nicht in den Windows-PATH. Beispiel, wenn das Repo unter
`D:\src\DelphiCodeCompletion` liegt:

```
D:\src\DelphiCodeCompletion\Output\Win32\Debug\Bpl;$(PATH)
```

Oder per Skript, aus dem Repo-Ordner und bei geschlossener IDE:

```powershell
powershell -NoProfile -File Tools\IdePath.ps1                 # Zustand anzeigen
powershell -NoProfile -File Tools\IdePath.ps1 -Action Add     # BPL-Ordner eintragen
powershell -NoProfile -File Tools\IdePath.ps1 -Action Remove  # Eintrag wieder entfernen
```

Der Eintrag wirkt beim nächsten Start der IDE. Alle Schritte, Prüfen und Deinstallieren:
[Installation](docs/de/installation.md).

#### Setup selbst erzeugen

Aus den gebauten BPLs beider Gruppen erzeugt `Tools\Build-Setup.ps1` mit Inno Setup 6 das Setup
`installer\Output\dpccSetup-<Version>.exe` und daneben das ZIP mit dem LSP-Server. Siehe
[Setup selbst erzeugen](docs/de/installation.md#setup-selbst-erzeugen).

Die Optionen stehen unter **Tools › Optionen › Drittanbieter › dpcc**: [Einstellungen](docs/de/settings.md).
Wenn etwas nicht geht: [Fehlersuche](docs/de/troubleshooting.md).

## Tests

```
Output\Win32\Debug\Bin\dpcc.Completion.Tests.exe --exclude:Benchmark --exitbehavior:Continue
```

Siehe [Entwicklung](docs/de/development.md#testen). Die Tests gibt es nur für Delphi 13.

## Lizenz

MIT, siehe [LICENSE](LICENSE).
