Deutsch | [English](../en/index.md) | [Français](../fr/index.md)

# dpcc – Dokumentation

dpcc (Delphi Pascal Code Completion) ist ein Plugin für die Delphi-IDE. Es bringt eine eigene
Code-Vervollständigung, eine Parameterhilfe und einen Tooltip über Bezeichnern mit. Dafür baut es einen eigenen
Index über Projekt, Suchpfade und Bibliothek auf: im IDE-Prozess oder, in der Betriebsart Server, in einem eigenen
Prozess (`dpcc.LspServer.exe`).

Version 0.3.1, für Delphi 13 (RAD Studio 37.0) und Delphi 12 (RAD Studio 23.0), je die 32-Bit-IDE. Eingerichtet wird
dpcc mit dem Setup, mit den fertigen Packages oder durch eigenen Bau, siehe [Installation](installation.md); die
Dateien liegen im [GitHub-Release](https://github.com/nrodear/DelphiCodeCompletion/releases/latest). Für
den eigenen Bau unter Delphi 12 gibt es eine eigene Projektgruppe ohne Tests, siehe
[Bauen für Delphi 12](installation.md#bauen-für-delphi-12).

dpcc ist eine Ergänzung für lizenzierte Delphi-Nutzer. Es ersetzt Delphi nicht: Compiler, RTL und VCL kommen aus der
eigenen, lizenzierten Delphi-Installation (Delphi 12 oder 13, auch Community Edition); dpcc liefert nichts davon mit.
dpcc ist kein Produkt von Embarcadero; Delphi und RAD Studio sind Marken von Embarcadero Technologies.

## Für Anwender

| Seite | Inhalt |
|---|---|
| [Versionshinweise 0.3.1](../releases/v0.3.1_de.md) | Was seit 0.3.0 anders ist: dpcc als Ergänzung für lizenzierte Delphi-Nutzer, geänderte Texte, keine neuen Funktionen |
| [Versionshinweise 0.3.0](../releases/v0.3.0_de.md) | Was seit 0.2.0 neu ist: VS Code, Sprachserver in anderen Editoren, Aktualisieren von 0.2.0, bekannte Grenzen |
| [Versionshinweise 0.2.0](../releases/v0.2.0_de.md) | Was seit 0.1.0 neu ist, Aktualisieren von 0.1.0, bekannte Grenzen |
| [Versionshinweise 0.1.0](../releases/v0.1.0_de.md) | Was das erste Release enthält, Installation, unterstützte Versionen, bekannte Grenzen |
| [Installation](installation.md) | Voraussetzungen, Bauen, Installieren, PATH der IDE, Aktualisieren, Deinstallieren |
| [Bedienung](usage.md) | Tasten, die Liste, was sie anbietet, Hover, Parameterhilfe, Platzhalter, Mengenmodus, Favoriten |
| [Einstellungen](settings.md) | Jede Option der Seite Tools › Optionen › Drittanbieter › Code Completion - dpcc, Ablage, was dpcc an der IDE umstellt |
| [Index und Cache](index-cache.md) | Was im Index steht, wo der Cache liegt, Neuaufbau, Aufräumen |
| [Fehlersuche](troubleshooting.md) | Plugin lädt nicht, Liste fehlt, doppelte Tooltips, Protokolle |
| [LSP-Server](lsp-server.md) | dpcc.LspServer.exe: eigenständiger Language Server über stdio, Betriebsart Server, Aufruf, Ablage, was er kann |
| [Andere Editoren](editors.md) | Vorlagen für Neovim, Helix, Sublime Text, Emacs, Kate, Qt Creator, Notepad++ und JetBrains-IDEs |

## Für Entwickler

| Seite | Inhalt |
|---|---|
| [Architektur](architecture.md) | Packages, Schichten, Server im IDE-Prozess, Ablauf einer Anfrage |
| [Entwicklung](development.md) | Bauen in der IDE, Tests, Konventionen, Beitragen |

## Kurz: was dpcc übernimmt

| Funktion | Auslöser | Von wem |
|---|---|---|
| Vervollständigung | Strg+Leertaste | dpcc |
| Parameterhilfe | Strg+Umschalt+Leertaste | dpcc |
| Tooltip über Bezeichnern | Maus verweilt über einem Bezeichner | dpcc |
| Liste, die nach „.“ von selbst aufgeht | Tippen von „.“ | dpcc in den Betriebsarten Plugin und Server (Delphi 13 als Code-Insight-Anbieter, Delphi 12 mit eigenem Auslöser neben DelphiLSP); sonst DelphiLSP (IDE), dann ist dpcc aus |
| Gehe zu Definition, Fehlermarkierung (Error Insight) | Strg+Klick, Alt+↑; beim Tippen | Delphi 13: Sprung von dpcc, Error Insight fehlt; Delphi 12: beides DelphiLSP |

Die Tabelle gilt für die Betriebsarten Plugin und Server. dpcc bedient Dateien mit den Endungen `.pas`, `.dpr`,
`.dpk` und `.inc`. In allen anderen Dateien und in der Betriebsart Aus bleibt die IDE zuständig. In der Betriebsart
Server (Vorgabe nach der Installation; ohne `dpcc.LspServer.exe` gilt Plugin) zeigt dpcc dieselben Fenster wie in
Plugin; der Sprachserver läuft dann als eigener Prozess `dpcc.LspServer.exe`, den dpcc selbst startet (siehe
[LSP-Server](lsp-server.md#betriebsart-server)).

## Lizenz

MIT, siehe [LICENSE](../../LICENSE).
