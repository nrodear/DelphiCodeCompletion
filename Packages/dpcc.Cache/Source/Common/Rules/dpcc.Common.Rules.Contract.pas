unit dpcc.Common.Rules.Contract;

// Typen aus der Grundlage der früheren Prüfregeln, die die Vervollständigung weiter
// braucht: Textersetzung, Package- und Unit-Suche, IDE-Typen und Präfix-Vorgaben.

interface

uses
  dpcc.Common.Documents.Contract;

type

  /// <summary>Eine Textersetzung einer Korrektur. Alias auf TTextEdit aus Documents.Contract,
  /// damit Editing die Textänderung ohne Abhängigkeit von Rules nutzen kann.</summary>
  TRuleEdit = TTextEdit;

  /// <summary>Gehört eine Unit zu einem Package (#46)? Unknown, wenn das Package nicht gefunden wird.</summary>
{$SCOPEDENUMS ON}
  TRulePackageAnswer = (No, Yes, Unknown);
{$SCOPEDENUMS OFF}
  /// <summary>Gehört AUnitName zu Package APackage (aus requires)? Über dessen .dpk bzw. .dcp (#46).</summary>
  TRulePackageProvides = reference to function(const APackage, AUnitName: string): TRulePackageAnswer;
  /// <summary>Antwort der Unit-Suche (#1016): gefunden, sicher nicht gefunden oder ohne Aussage (Pfade der
  /// Installation unbekannt, Makro in einem Pfad offen, Inhalt eines Packages unbekannt).</summary>
{$SCOPEDENUMS ON}
  TRuleUnitAnswer = (Found, Missing, Unknown);
  /// <summary>Wo gesucht wird (#1016): wie der Compiler (Projekt, Suchpfade der .dproj, Bibliothek) bzw. was
  /// dpcc kennt (Index, Quellpfade der Installation).</summary>
  TRuleUnitSource = (Project, Dpcc);
{$SCOPEDENUMS OFF}
  TRuleUnitSources = set of TRuleUnitSource;

  /// <summary>Typen, die die laufende IDE aus ihren geladenen Packages kennt (RTTI der BPLs, über
  /// RegisterComponents angemeldete Komponenten), auch ohne Quelltext. unresolved-type und unresolved-identifier
  /// schweigen für einen solchen Typ, wenn seine Unit im uses steht. nil = ohne IDE (Linter, MCP).</summary>
  IRuleIdeTypes = interface
    ['{5B0E7C42-91D3-4F6A-8E27-C4A1D96B3F05}']
    /// <summary>Units, in denen die IDE einen Typ ATypeName (ohne Unit-Präfix, ohne Groß-/Kleinschreibung)
    /// kennt; nil = unbekannt.</summary>
    function UnitsOf(const ATypeName: string): TArray<string>;
  end;

  /// <summary>Unit-Suche wie beim Compiler für uses-unit-not-found (#1016); nil = unbekannt, die Regel
  /// schweigt bis auf Prüfungen ohne Pfade.</summary>
  IRuleUnitLookup = interface
    ['{7866E50C-6086-4876-A359-8193140A05BD}']
    /// <summary>Findet der Compiler AUnitName, verwendet in AFromFile (absolut)? AInPath ist der Text aus
    /// "in '…'" ('' ohne); dann zählt nur diese Datei.</summary>
    function Find(const AUnitName, AInPath, AFromFile: string; ASources: TRuleUnitSources): TRuleUnitAnswer;
    /// <summary>Datei aus {$I} bzw. {$R} (AFileName so, wie sie dort steht) wie beim Compiler (#1379): Ordner
    /// von AFromFile (absolut), Projektordner, Suchpfade der .dproj (auch DCC_IncludePath und DCC_ResourcePath),
    /// Bibliothekspfade der Installation. Missing nur mit bekannter Installation und ohne offenes Makro.</summary>
    function FindFile(const AFileName, AFromFile: string): TRuleUnitAnswer;
    /// <summary>Pfad und Text der .dproj; False ohne Projekt.</summary>
    function ReadProject(out AFileName, AText: string): Boolean;
  end;

  /// <summary>Art eines Namens mit Präfix-Vorgabe (#1111).</summary>
{$SCOPEDENUMS ON}
  TRuleNamingKind = (Local, Field, Parameter, Constant);
{$SCOPEDENUMS OFF}

  /// <summary>Präfix-Vorgaben der Projektdatei .dpcc (naming, #452, #1111); Known = gesetzt, auch leer (= ohne
  /// Präfix).</summary>
  TRuleNaming = record
    Prefixes: array[TRuleNamingKind] of string;
    Known: array[TRuleNamingKind] of Boolean;
  end;

implementation

end.
