unit dpcc.Knowledge.Contract;

// Vertrag V1 des Wissensdienstes von dpcc für andere IDE-Plugins. Quelle der Wahrheit ist diese Unit in dpcc.
// Ein anderes Plugin kopiert sie unter EIGENEM Unit-Namen (gleicher Unit-Name in zwei Packages: die IDE lädt das
// zweite nicht) und ändert nur die Kopfzeile; der Teil ab "interface" bleibt byte-gleich.
// Nie ändern. Eine inkompatible Erweiterung ist ein neues Interface IDpccKnowledge2 mit neuer GUID, das die
// Komponente zusätzlich anbietet; IDpccKnowledge1 bleibt. Kleine Ergänzungen melden Capabilities.
//
// Treffpunkt: eine Komponente mit dem Namen DPCC_KNOWLEDGE_COMPONENT unter Application, gefunden mit
// Application.FindComponent(DPCC_KNOWLEDGE_COMPONENT) und Supports(Komponente, IDpccKnowledge1, Dienst). Ohne
// dpcc, mit abgeschaltetem Dienst und in der 64-Bit-IDE gibt es sie nicht.
// Regeln für den Aufrufer:
//   - Alle Aufrufe im Hauptthread.
//   - Das Interface nur in einer lokalen Variablen innerhalb EINES Aufrufs halten, nie in Feldern: Die Komponente
//     zählt keine Referenzen, ihr Code liegt in dpcc und verschwindet beim Entladen von dpcc.
//   - Ein Aufruf löst nie eine Ausnahme aus; Fehler kommen als DPCC_ANSWER_NONE bzw. DPCC_STATE_OFF zurück.
// dpcc liefert nur Wissen (welche Units deklarieren einen Bezeichner), keine Diagnosen und keine Änderungen am
// Quelltext.
//
// Antwort von DeclaringUnits (AResult): je Kandidat eine Zeile, Zeilen mit #13#10 getrennt, ohne Zeilenende am
// Schluss; Spalten mit #9 getrennt. Zeilen, die mit "#" beginnen, sind Zusatzzeilen (zuerst), etwa
// DPCC_LINE_INDEXING. Unbekannte Zusatzzeilen und weitere Spalten am Ende überliest der Aufrufer.
//   1 Unit-Name, voll (System.Classes)
//   2 Herkunft: P = Projekt, S = Suchpfad des Projekts, L = Bibliothek, I = Package der IDE ohne Quelltext
//   3 Art: class, record, interface, type, const, var, routine, enumvalue
//   4 Nutzung: Punkte der Nutzungsstatistik von dpcc (0 = keine)
//   5 Kurzform erlaubt: 1, wenn der Scope-Präfix der Unit in den Unit-Namespaces des Projekts steht (dann übersetzt
//     der Compiler auch die Kurzform), sonst 0 (den Namen wie in Spalte 1 schreiben)
//   6 Kurzform (Classes) bei 1 in Spalte 5, sonst leer
// Reihenfolge = Rangfolge von dpcc: Herkunft (P, S, L, I), Scope im Projekt vor fremdem Scope, Typ vor Routine vor
// Variable vor Konstante/Aufzählungswert, Nutzung, Name. Die eigene Unit der Datei AFileName steht nie darin.

interface

const
  /// <summary>Name der Komponente unter Application.</summary>
  DPCC_KNOWLEDGE_COMPONENT = 'DpccKnowledgeService';
  /// <summary>Stand des Vertrags (ContractVersion).</summary>
  DPCC_KNOWLEDGE_CONTRACT = 1;

  // Fähigkeiten (Capabilities, Bits).
  DPCC_CAP_DECLARING_UNITS = $0001;
  /// <summary>Spalten 5 und 6 der Antwort (Kurzform).</summary>
  DPCC_CAP_SHORT_FORM = $0002;

  // Zustand (State).
  /// <summary>Abgeschaltet, Sprachserver nicht gestartet oder nicht erreichbar.</summary>
  DPCC_STATE_OFF = 0;
  /// <summary>Antworten möglich, aber der Index wird noch aufgebaut (Listen evtl. unvollständig).</summary>
  DPCC_STATE_INDEXING = 1;
  DPCC_STATE_READY = 2;

  // Ergebnis einer Abfrage.
  /// <summary>Nicht verfügbar (Zustand OFF, Fähigkeit fehlt, Fehler); AResult leer.</summary>
  DPCC_ANSWER_NONE = -1;
  /// <summary>Läuft noch; später noch einmal fragen (die Antwort landet im Zwischenspeicher von dpcc).</summary>
  DPCC_ANSWER_PENDING = 0;
  /// <summary>AResult gilt, auch leer (dpcc kennt keine Unit, die den Namen deklariert).</summary>
  DPCC_ANSWER_READY = 1;

  /// <summary>Höchste Wartezeit einer Abfrage im Hauptthread; größere Werte werden gekappt.</summary>
  DPCC_MAX_WAIT_MS = 250;
  /// <summary>Zusatzzeile: Der Index wird noch aufgebaut, die Liste kann unvollständig sein.</summary>
  DPCC_LINE_INDEXING = '#indexing';

type
  IDpccKnowledge1 = interface
    ['{DA1D5481-C0F5-4ACB-AF0C-8D80D154BBA2}']
    /// <summary>= DPCC_KNOWLEDGE_CONTRACT.</summary>
    function ContractVersion: Integer;
    /// <summary>DPCC_CAP_*.</summary>
    function Capabilities: Cardinal;
    /// <summary>DPCC_STATE_*.</summary>
    function State: Integer;
    /// <summary>Ändert sich, wenn sich das Wissen ändert (Index neu, Server neu, Zustand gewechselt). Wer etwas aus
    /// früheren Antworten ableitet (etwa ob eine Hilfe angeboten wird), rechnet bei einer neuen Zahl neu.</summary>
    function Generation: Int64;
    /// <summary>Welche Units deklarieren AName (genau, ohne Groß/Klein) als importierbares Symbol (interface,
    /// oberste Ebene)? AFileName ist die Datei, in der AName fehlt: Sie wählt das Projekt, und ihre eigene Unit fällt
    /// weg. Wartet höchstens AWaitMs (gekappt auf DPCC_MAX_WAIT_MS); 0 = nur anstoßen bzw. Zwischenspeicher lesen.
    /// Liefert DPCC_ANSWER_*; AResult in Zeilenform (siehe Kopf der Unit).</summary>
    function DeclaringUnits(const AFileName, AName: string; AWaitMs: Cardinal; out AResult: string): Integer;
  end;

implementation

end.
