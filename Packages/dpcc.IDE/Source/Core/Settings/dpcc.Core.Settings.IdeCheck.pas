unit dpcc.Core.Settings.IdeCheck;

// Betriebsart von dpcc in der IDE und die Code-Insight-Schalter dazu (Auftrag IDECHECK), ohne VCL und ohne Registry.
// Zwei Betriebsarten, die sich ausschließen:
//   - „IDE“: Ein anderer Code-Insight-Anbieter (Vorgabe DelphiLSP) bedient Delphi-Dateien. dpcc ist aus
//     (Hauptschalter), und dpcc dreht zurück, was es selbst an den Schaltern der IDE geändert hatte.
//   - „dpcc“: dpcc ist der Anbieter. Hauptschalter an; dpcc setzt die Schalter, die es braucht (Targets), an den
//     Orten, die die IDE dieser Version dafür liest (TDpccIdeCheck.DpccKeys, siehe unten), und in
//     InsightGlobalOptions.
// Wer entscheidet: beim Start von Delphi der Wert "Insight Manager" (TDpccIdeContextTrigger.Start); der Hauptschalter
// der Optionsseite mit OK (MasterOn stellt den Anbieter auf dpcc, MasterOff zurück auf den gemerkten bzw. DelphiLSP).
// Jede Änderung hält ein Merker fest (geschriebener Wert und Wert davor, TDpccIdeMarker unter
// HKCU\Software\dpcc\IdePlugin, je Version). Zurückgedreht wird nur, was noch so steht, wie dpcc es geschrieben hat;
// hat der Nutzer oder die IDE den Wert seither geändert, bleibt er, und nur der Merker entfällt.
// Versionsneutral für Delphi 12 (BDS 23.0) und Delphi 13 (BDS 37.0); Orte relativ zum Basisschlüssel der IDE
// (IOTAServices.GetBaseRegistryKey):
//   - Anbieter: Editor\Source Options\Borland.EditOptions.Pascal, Wert "Insight Manager"
//     (Borland.CodeInsight.LSP.Pascal = DelphiLSP, dpcc.CodeInsight = dpcc, die IDString des Managers);
//   - DelphiLSP: Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal, unter 12 und 13 gleich (Delphi 12
//     hatte auf dem Prüfrechner gar kein Borland.EditOptions.Pascal; den früheren Ersatz "Ort der Version"
//     Borland.EditOptions.Pascal unter 23.0 gibt es seit D12-PREP nicht mehr; das gilt nur für die Prüfung in der
//     Betriebsart IDE, nicht für DpccKeys);
//   - dpcc (DpccKeys, Aufträge D12KEY und HI1): unter Delphi 12 (BDS 23.0), Delphi 13 (BDS 37.0) und unbekannter
//       Version gleich. Welcher Ort mit dpcc als Anbieter gilt, ist nicht sicher belegt: Unter 37.0 schreibt die IDE
//       beide Schlüssel voll (je 42 Werte), und coreide/delphicoreide kennen beide Namen ("Borland.EditOptions." +
//       Option Set bzw. "Code Insight\Borland.EditOptions.Pascal"). Unter 23.0 war auf dem Prüfrechner nur der Ort
//       von DelphiLSP gefüllt; die Annahme aus D12KEY, Delphi 12 lese Help Insight nur dort, hat sich nicht
//       bestätigt (Help Insight blieb auch mit False dort an). Deshalb robust und ohne Sonderregel je Version: jeder
//       vorhandene der beiden Orte (Borland.EditOptions.Pascal, dann der Ort von DelphiLSP) wird gesetzt und
//       geprüft; ein fehlender wird nicht angelegt. Nur wenn keiner da ist, gilt der Ort von DelphiLSP, sonst bliebe
//       die Betriebsart dpcc ohne Wirkung. Unabhängig von der Registry verbirgt die IDE-Schicht das Fenster von Help
//       Insight zur Laufzeit (dpcc.Core.Editor.HelpInsightRule, dpcc.IDE.Hover.HelpInsightHide).
//     Merker an einem Ort unter Code Insight, der nicht (mehr) zu DpccKeys gehört, werden beim nächsten Plan an
//     ihrem eigenen Ort zurückgedreht (nur, was noch so steht, wie dpcc es schrieb) und entfallen (CleanedNames).
//     Seit HI1 gehört Borland.EditOptions.Pascal auch unter 23.0 dazu, sobald es den Schlüssel gibt: Die alten
//     Merker dafür (vor D12KEY) gelten dann wieder als eigene Merker der Betriebsart dpcc und werden nicht mehr
//     gegen das neue Schreiben aufgeräumt.
//   - InsightGlobalOptions: AutoInvokeCompletionOnParameterInsight.
// Betriebsart Server (seit dem 04.12.2026, Entscheidung des Nutzers): Das Plugin startet dpcc.LspServer.exe selbst
// und zeigt die Fenster von dpcc; die Umleitung von DelphiLSP gibt es nicht mehr. Für die IDE ist Server damit
// dasselbe wie Plugin: Mode Dpcc mit OperatingMode Server, dieselben Ziele (Targets), derselbe Anbieter (Delphi 13:
// dpcc; Delphi 12: DelphiLSP bleibt), dieselben Merker. Ein Wechsel zwischen Plugin und Server schreibt deshalb
// nichts. Die früheren Ziele der Betriebsart Server (sechs Werte auf True am Ort von DelphiLSP) gibt es nicht mehr;
// ihre Merker verarbeitet der Plan wie alle Merker: Ein Ziel bekommt den neuen Wert und behält im Merker den Wert vor
// dem ersten Eingriff von dpcc (Ensure), was kein Ziel mehr ist, geht auf diesen Wert zurück (Restore).
// ErrorInsightLevel schreibt dpcc nie, Error Insight ebenso wenig.
// Altbestand Server unter Delphi 13 (TDpccIdeDpccState.LegacyServerPending, einmalig je Version und Profil): Eine vor
// diesem Stand gespeicherte Betriebsart Server hat als Anbieter DelphiLSP. Beim ersten Start danach bleibt sie Server,
// und der Plan stellt den Anbieter auf dpcc (wirkt nach dem Neustart von Delphi); ohne die Überführung hieße
// „Anbieter nicht dpcc“ beim Start wie in der Betriebsart Plugin: Aus. Jeder Plan erledigt die Überführung
// (TDpccIdeContextPlan.LegacyServerDone, die IDE-Schicht hält es mit „IdeAdopted <Version> ServerProcess“ fest).
// Ein fehlender Wert gilt mit der Vorgabe der IDE (an bzw. -1); fehlt der geprüfte Schlüssel ganz, ist das kein
// Fehler, sondern ein Hinweis „Schlüssel fehlt (IDE-Vorgabe)“. Evaluate prüft nur und liefert Befunde (für das
// Protokoll und die Optionsseite); TDpccIdeContext.Plan liefert die Schreibaktionen, die die IDE-Schicht
// (dpcc.IDE.Foundation.InsightSwitch) ausführt. Die IDE liest die Werte beim Start; ein Wechsel wirkt nach dem
// nächsten Start von Delphi.
// Seit CI-OPT (Plugin-Betrieb, Messung vom 28.11.2026: Delphi 13 liest für dpcc Borland.EditOptions.Pascal, Delphi 12
// keinen Satz der Registry) zwei Wege neben dem Plan, beide nur im Startweg:
//   - TDpccIdeStartValues: Startwerte der Schalter „Nach dem Punkt automatisch öffnen“ (Auto Code Completions und
//     Auto Invoke) und „Reservierte Wörter in der Liste zeigen“ (Show Reserved Words) einmal aus dem Satz von
//     DelphiLSP; steht ein Merker „IdeSet“, gilt der Wert des Nutzers davor. Danach liest dpcc sie nie wieder aus der
//     IDE.
//   - TDpccIdeContext.FeatureCopies: unter Delphi 13 in der Betriebsart Plugin Blockvervollständigung, Vorlagen und
//     Hinweise der Synchron-Bearbeitung aus dem Satz von DelphiLSP in Borland.EditOptions.Pascal, nur wo der Wert dort
//     fehlt, ohne Merker. Nicht im Plan: Der Plan läuft auch nach OK, nach dem Dialog und beim Beenden und dreht jedes
//     Schreiben über Merker zurück; diese Werte gehören danach dem Nutzer und haben keinen Rückweg.
// Plan, Targets und Evaluate sind dafür unverändert.
// CI-OPT A (Delphi 12, freigegeben am 28.11.2026): Der dpcc-Manager nennt unter Delphi 12 als Optionssatz den von
// DelphiLSP (GetOptionSetName = Borland.EditOptions.Borland.CodeInsight.LSP.Pascal); DpccKeys ist dort nur cLspKey.
// Plugin und Server haben unter Delphi 12 damit denselben Ort und (seit dem 04.12.2026) dieselben Ziele.
// Merker am alten Ort Borland.EditOptions.Pascal unter 23.0 räumt der nächste Plan auf (IsOrphan, CleanedNames).
// Merker gelten je Registry-Profil: Im Standardprofil (BDS) heißen sie wie bisher „IdeSet 23.0 …“, mit eigenem Profil
// (bds -r) „IdeSet <Profil> 23.0 …“ (TDpccCodeInsightKeys.ScopeText); ältere DWORD-Merker nur im Standardprofil.
// Delphi 12 (BDS 23.0, Entscheidung des Nutzers vom 03.12.2026; TDpccIdeCheck.PluginKeepsLsp): In den Betriebsarten
// Plugin und Server bleibt der Code-Insight-Manager der IDE DelphiLSP. Mit jedem anderen Manager läuft dort ein Parser
// der IDE, der abstürzt, und Delphi 12 stellt den Manager zur Laufzeit nur halb um. dpcc zeigt seine Fenster daneben
// und löst Liste und Parameter-Hint selbst aus (dpcc.IDE.Completion.Editor). Der Plan dafür:
//   - Start: Anbieter DelphiLSP (oder ohne Wert) mit gespeicherter Betriebsart Plugin oder Server bleibt dabei;
//     Anbieter dpcc (Altbestand oder im Dialog der IDE gewählt) heißt Plugin (eine gespeicherte Betriebsart Server
//     bleibt Server), der Anbieter geht ausdrücklich zurück auf DelphiLSP (ein Merker „Anbieter = dpcc“ entfällt,
//     kein neuer), wirkt nach dem Neustart; ein fremder Anbieter heißt wie bisher Aus.
//   - Ziele (Targets) am Ort von DelphiLSP: Auto Invoke und Auto Code Parameters = False (sonst öffnet DelphiLSP seine
//     eigene Liste bzw. Parameterhilfe), Auto Invoke Delay = -1, Help Insight, Declaration Information und ToolTip
//     Watches wie bisher, AutoInvokeCompletionOnParameterInsight = False; kein Anbieter-Ziel. Auto Code Completions
//     bleibt (Strg+Leertaste der IDE als zweiter Weg); Error Insight und ErrorInsightLevel fasst dpcc nie an.
//   Merker und Rückweg wie bei allen Zielen (Ensure, Restore); Plugin und Server teilen sich Ort und Ziele.
// Delphi 13 (37.0) und unbekannte Versionen: dpcc ist in den Betriebsarten Plugin und Server der gewählte Manager.
// Auftrag MS, Schritt 3b (Entscheidung des Nutzers vom 03.12.2026, „mit Rückweg“): Help Insight und ToolTip Watches
// gehören zum Plan: Plugin und Server stellen sie mit eigenem Tooltip auf False (Targets), Aus stellt den Wert von
// vor dpcc wieder her. Derselbe Weg wie für alle Ziele (Ensure, Restore).
// Altbestand (TDpccIdeDpccState.LegacyTooltipPending, einmalig je Version und Profil): Vor diesem Stand konnte Help
// Insight bzw. ToolTip Watches ohne Merker auf False stehen bleiben. dpcc hatte den Wert im Plugin-Betrieb gestellt;
// beim Wechsel auf Server drehte der Plan ihn zurück und löschte den Merker, die IDE schrieb danach ihren Stand aus
// dem Speicher bzw. dem Satz von dpcc wieder in die Registry (False), und Ensure legt für einen Wert, der schon passt,
// keinen Merker an (gesehen unter Delphi 12 am 28.11.2026, dpcc.log). Solange die Überführung aussteht, gilt deshalb
// in den Betriebsarten Plugin und Server für jeden der beiden Werte, der an einem Ort von dpcc (DpccKeys und der Ort
// von DelphiLSP) ohne Merker auf False steht, die Vorgabe der IDE (True) als Wert davor: Der Plan ergänzt den Merker
// „False, davor True“ und arbeitet damit wie sonst (ein Ziel bleibt stehen, ein Ort, den die Betriebsart nicht
// braucht, geht zurück auf True). In der Betriebsart Aus geschieht nichts, die Überführung
// bleibt offen. Danach (TDpccIdeContextPlan.LegacyTooltipDone, die IDE-Schicht hält es mit „IdeAdopted <Version>
// TooltipMarkers“ fest; nach einer frischen Installation sofort) gilt ein Wert ohne Merker wieder als der des Nutzers.
// Aufteilung (nur verschoben, Verhalten unverändert): Datentypen und gemeinsame Grundbausteine stehen in
// dpcc.Core.Settings.IdeCheck.Types, TDpccIdeContext und TDpccIdeContextPlan in
// dpcc.Core.Settings.IdeCheck.Context, die zweisprachigen Texte in dpcc.Core.Settings.IdeCheck.Texts.
// Hier stehen Typen und Kontext als Aliasse; Nutzer binden weiter nur diese Unit ein.

interface

uses
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.IdeCheck.Types,
  dpcc.Core.Settings.IdeCheck.Context;

{$SCOPEDENUMS ON}

type
  // Datentypen aus dpcc.Core.Settings.IdeCheck.Types und der Kontext aus
  // dpcc.Core.Settings.IdeCheck.Context (Beschreibung dort); als Aliasse, damit alle Nutzer dieser Unit
  // unverändert übersetzen.
  TDpccIdeProvider = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeProvider;
  TDpccIdeSeverity = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeSeverity;
  TDpccIdeMode = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeMode;
  TDpccIdeContextTrigger = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeContextTrigger;
  TDpccIdeValueKind = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeValueKind;
  TDpccIdeRegValue = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeRegValue;
  TDpccIdeMarker = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeMarker;
  TDpccIdeDpccState = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeDpccState;
  TDpccIdeCheckInput = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeCheckInput;
  TDpccIdeFinding = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeFinding;
  TDpccIdeCheckResult = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeCheckResult;
  TDpccIdeTarget = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeTarget;
  TDpccIdeWrite = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeWrite;
  TDpccIdeUndo = dpcc.Core.Settings.IdeCheck.Types.TDpccIdeUndo;
  TDpccIdeContextPlan = dpcc.Core.Settings.IdeCheck.Context.TDpccIdeContextPlan;

  TDpccIdeCheck = class
  public const
    cSourceOptionsKey = 'Editor\Source Options\Borland.EditOptions.Pascal';
    cProviderValue = 'Insight Manager';
    cDelphiLspId = 'Borland.CodeInsight.LSP.Pascal';
    /// <summary>IDString des dpcc-Managers (cManagerId in dpcc.IDE.CodeInsight.Manager).</summary>
    cDpccId = 'dpcc.CodeInsight';
    cCodeInsightRoot = 'Code Insight';
    cEditOptionsPrefix = 'Borland.EditOptions.';
    cLspKey = 'Code Insight\Borland.EditOptions.Borland.CodeInsight.LSP.Pascal';
    /// <summary>Option Set, das GetOptionSetName des dpcc-Managers nennt; unter Delphi 12 und 13 einer der Orte von
    /// DpccKeys, wenn es den Schlüssel gibt (HI1; die Sonderregel cAllKeysVersion für Delphi 12 ist entfallen).
    /// </summary>
    cPascalKey = 'Code Insight\Borland.EditOptions.Pascal';
    /// <summary>Erste Hauptversion, deren dpcc-Manager den Satz Borland.EditOptions.Pascal nennt (Delphi 13, BDS 37).
    /// Darunter (Delphi 12) nennt GetOptionSetName den Satz von DelphiLSP, und DpccKeys ist nur cLspKey.</summary>
    cPascalSetVersion = 37;
    /// <summary>Einzige Hauptversion, in der die Betriebsart Plugin den Code-Insight-Manager der IDE nicht wechselt
    /// (Delphi 12, BDS 23.0; PluginKeepsLsp).</summary>
    cPluginKeepsLspVersion = 23;
    cGlobalKey = 'InsightGlobalOptions';
    cAutoCodeCompletions = 'Auto Code Completions';
    cAutoInvokeDelay = 'Auto Invoke Delay';
    /// <summary>„Automatisch aufrufen“ der Code-Vervollständigung (REG_SZ True/False); Auto Code Completions ist
    /// „Programmierhilfe“.</summary>
    cAutoInvoke = 'Auto Invoke';
    cAutoCodeParameters = 'Auto Code Parameters';
    cDeclarationInformation = 'Declaration Information';
    cHelpInsight = 'Help Insight';
    cToolTipWatches = 'ToolTip Watches';
    cErrorInsight = 'Error Insight';
    cAutoInvokeOnParameterInsight = 'AutoInvokeCompletionOnParameterInsight';
    /// <summary>„Reservierte Wörter anzeigen“ (Startwert von „Reservierte Wörter in der Liste zeigen“, CI-OPT).
    /// </summary>
    cShowReservedWords = 'Show Reserved Words';
    /// <summary>Funktionen, die die IDE selbst ausführt (Blockvervollständigung, Vorlagen; CI-OPT): dpcc übernimmt sie
    /// unter Delphi 13 einmal aus dem Satz von DelphiLSP in den Satz von dpcc, wo sie dort fehlen.</summary>
    cAutoBlockCompletion = 'Auto-block Completion';
    cBlockWrapStyle = 'Block Wrap Style';
    cCodeTemplates = 'Code Templates';
    cAutoCompleteTemplates = 'Auto Complete Templates';
    cSyncEditHints = 'Sync Edit Hints';
  public
    /// <summary>dpcc arbeitet ohne Managerwechsel: Hauptversion von ABaseKey (Basisschlüssel oder Version wie
    /// "23.0") ist cPluginKeepsLspVersion (Delphi 12), auch mit eigenem Registry-Profil. Dann bleibt der
    /// Code-Insight-Manager der IDE in den Betriebsarten Plugin und Server DelphiLSP; sonst (Delphi 13, unbekannt)
    /// wird es dpcc.</summary>
    class function PluginKeepsLsp(const ABaseKey: string): Boolean; static;
    class function ProviderOf(const AId: string): TDpccIdeProvider; static;
    /// <summary>Ort der Schalter eines Anbieters: Code Insight\Borland.EditOptions.&lt;AId&gt;.</summary>
    class function ProviderKey(const AId: string): string; static;
    /// <summary>Schlüssel, deren Code-Insight-Werte die IDE-Schicht lesen soll (ohne Doppel).</summary>
    class function KeysToRead(const AProviderId: string): TArray<string>; static;
    /// <summary>Wertnamen unter Code Insight\…, die die Regeln, die Startwerte (TDpccIdeStartValues) und die Übernahme
    /// der IDE-Funktionen (TDpccIdeContext.FeatureCopies) brauchen.</summary>
    class function CodeInsightValueNames: TArray<string>; static;
    /// <summary>Die Funktionen der IDE, die dpcc unter Delphi 13 in den Satz von dpcc übernimmt (CI-OPT).</summary>
    class function FeatureValueNames: TArray<string>; static;
    /// <summary>Ort, den die IDE für den gewählten Anbieter liest (siehe Kopf der Unit).</summary>
    class function ActiveKey(const AInput: TDpccIdeCheckInput): string; static;
    /// <summary>Orte der Code-Insight-Schalter in der Betriebsart dpcc (siehe Kopf der Unit): unter Delphi 12 nur
    /// cLspKey (der Satz, den GetOptionSetName dort nennt); unter Delphi 13 und unbekannter Version jeder vorhandene
    /// aus cPascalKey und cLspKey, ohne einen davon nur cLspKey. Nie leer.</summary>
    class function DpccKeys(const AInput: TDpccIdeCheckInput): TArray<string>; static;
    /// <summary>Prüfen ohne zu ändern: in den Betriebsarten Plugin und Server gegen Targets, sonst die Regeln für
    /// DelphiLSP.</summary>
    class function Evaluate(const AInput: TDpccIdeCheckInput): TDpccIdeCheckResult; static;
  end;

  TDpccIdeContext = dpcc.Core.Settings.IdeCheck.Context.TDpccIdeContext;

  /// <summary>Startwerte der Schalter „Nach dem Punkt automatisch öffnen“ und „Reservierte Wörter in der Liste
  /// zeigen“ (CI-OPT): einmal nach dem Update aus dem Satz von DelphiLSP (TDpccIdeCheck.cLspKey) der laufenden Version
  /// unter ihrem Basisschlüssel (auch mit eigenem Profil, bds -r), danach nie wieder.</summary>
  TDpccIdeStartValues = class
  public
    /// <summary>Wert des Nutzers für AName im Satz von DelphiLSP: Steht dafür ein Merker „IdeSet“ und der Wert noch
    /// so, wie dpcc ihn schrieb (oder fehlt er), gilt der gemerkte Wert davor (ohne Wert davor ADefault); sonst der
    /// gelesene Wert; fehlt er, ADefault.</summary>
    class function UserFlag(const AInput: TDpccIdeCheckInput; const AName: string; ADefault: Boolean): Boolean;
      static;
    /// <summary>„Nach dem Punkt“: Auto Code Completions und Auto Invoke (je fehlend = an, Vorgabe der IDE).</summary>
    class function OpenAfterDot(const AInput: TDpccIdeCheckInput): Boolean; static;
    /// <summary>„Reservierte Wörter“: Show Reserved Words (fehlend = an).</summary>
    class function ShowKeywords(const AInput: TDpccIdeCheckInput): Boolean; static;
    /// <summary>Einmalige Übernahme: Für jeden der beiden Schalter ohne Merker „übernommen“ den Startwert aus AInput
    /// setzen (stand schon ein eigener Wert im Speicher, bleibt er) und den Merker setzen. Ohne Basisschlüssel (keine
    /// IDE) nichts. Liefert je übernommenem Schalter eine Angabe fürs Protokoll (nie übersetzt); leer = nichts zu
    /// speichern.</summary>
    class function Adopt(const AInput: TDpccIdeCheckInput; var ASettings: TDpccPluginSettings): TArray<string>;
      static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Core.Editor.CodeInsightKeys,
  dpcc.Core.Settings.IdeCheck.Texts;

{ TDpccIdeCheck }

class function TDpccIdeCheck.PluginKeepsLsp(const ABaseKey: string): Boolean;
begin
  // Nur Delphi 12: Mit einem anderen Manager als DelphiLSP läuft dort ein Parser der IDE, der abstürzt.
  Result := TDpccCodeInsightKeys.MajorVersion(ABaseKey) = cPluginKeepsLspVersion;
end;

class function TDpccIdeCheck.ProviderOf(const AId: string): TDpccIdeProvider;
begin
  if Trim(AId) = '' then
  begin
    Result := TDpccIdeProvider.Unknown;
  end
  else if SameText(Trim(AId), cDelphiLspId) then
  begin
    Result := TDpccIdeProvider.DelphiLsp;
  end
  else if SameText(Trim(AId), cDpccId) then
  begin
    Result := TDpccIdeProvider.Dpcc;
  end
  else
  begin
    Result := TDpccIdeProvider.Other;
  end;
end;

class function TDpccIdeCheck.ProviderKey(const AId: string): string;
begin
  Result := cCodeInsightRoot + '\' + cEditOptionsPrefix + Trim(AId);
end;

class function TDpccIdeCheck.KeysToRead(const AProviderId: string): TArray<string>;
begin
  Result := nil;
  AddName(Result, cLspKey);
  AddName(Result, cPascalKey);
  if ProviderOf(AProviderId) = TDpccIdeProvider.Other then
  begin
    AddName(Result, ProviderKey(AProviderId));
  end;
end;

class function TDpccIdeCheck.CodeInsightValueNames: TArray<string>;
var
  mName: string;
begin
  Result := nil;
  AddName(Result, cAutoCodeCompletions);
  AddName(Result, cAutoInvoke);
  AddName(Result, cAutoInvokeDelay);
  AddName(Result, cAutoCodeParameters);
  AddName(Result, cDeclarationInformation);
  AddName(Result, cHelpInsight);
  AddName(Result, cToolTipWatches);
  AddName(Result, cErrorInsight);
  // CI-OPT: Startwert der reservierten Wörter und die Funktionen der IDE (nur gelesen, Evaluate prüft sie nicht).
  AddName(Result, cShowReservedWords);
  for mName in FeatureValueNames do
  begin
    AddName(Result, mName);
  end;
end;

class function TDpccIdeCheck.FeatureValueNames: TArray<string>;
begin
  Result := [cAutoBlockCompletion, cBlockWrapStyle, cCodeTemplates, cAutoCompleteTemplates, cSyncEditHints];
end;

/// <summary>Orte in der Reihenfolge, in der ActiveKey sie versucht; der erste ist der Ersatz, wenn keiner da ist.
/// </summary>
function KeyCandidates(const AInput: TDpccIdeCheckInput): TArray<string>;
begin
  Result := nil;
  case TDpccIdeCheck.ProviderOf(AInput.ProviderId) of
    TDpccIdeProvider.Dpcc:
      // Die Orte der Betriebsart dpcc (unter 23.0 und 37.0 der erste vorhandene).
      Result := TDpccIdeCheck.DpccKeys(AInput);
    TDpccIdeProvider.Other:
      begin
        AddName(Result, TDpccIdeCheck.ProviderKey(AInput.ProviderId));
        AddName(Result, TDpccIdeCheck.cLspKey);
      end;
  else
    // DelphiLSP, und ohne ermittelten Anbieter dessen Ort (Vorgabe der IDE).
    AddName(Result, TDpccIdeCheck.cLspKey);
  end;
  // Kein Ersatz über die Version mehr: Delphi 12 liest DelphiLSP wie Delphi 13 nur am Ort von DelphiLSP
  // (gelesener Stand von 23.0, D12-PREP).
end;

class function TDpccIdeCheck.DpccKeys(const AInput: TDpccIdeCheckInput): TArray<string>;
var
  mMajor: Integer;
begin
  Result := nil;
  // Delphi 12 (CI-OPT A): Der dpcc-Manager nennt dort als Optionssatz den von DelphiLSP (GetOptionSetName); die IDE
  // liest für dpcc genau diesen Satz. Plugin und Server teilen sich damit einen Ort; Borland.EditOptions.Pascal gehört
  // unter 23.0 nicht mehr dazu (alte Merker dort räumt der Plan auf, IsOrphan).
  mMajor := TDpccCodeInsightKeys.MajorVersion(AInput.BaseKey);
  if (mMajor > 0) and (mMajor < cPascalSetVersion) then
  begin
    AddName(Result, cLspKey);
    Exit;
  end;
  // Delphi 12 wie Delphi 13 (HI1, auch ohne bekannte Version): welcher Ort gilt, ist nicht belegt; jeder vorhandene,
  // keinen anlegen.
  if AInput.HasKey(cPascalKey) then
  begin
    AddName(Result, cPascalKey);
  end;
  if AInput.HasKey(cLspKey) then
  begin
    AddName(Result, cLspKey);
  end;
  if Length(Result) = 0 then
  begin
    // Keiner da (Optionen nie gespeichert): der Ort von DelphiLSP, sonst wirkte dpcc gar nicht.
    AddName(Result, cLspKey);
  end;
end;

class function TDpccIdeCheck.ActiveKey(const AInput: TDpccIdeCheckInput): string;
var
  mCandidates: TArray<string>;
  mKey: string;
begin
  // Versionsneutral (Delphi 12 und 13): der erste Ort, den es gibt; sonst der erste Kandidat (Schlüssel fehlt).
  mCandidates := KeyCandidates(AInput);
  for mKey in mCandidates do
  begin
    if AInput.HasKey(mKey) then
    begin
      Exit(mKey);
    end;
  end;
  Result := mCandidates[0];
end;

/// <summary>Befund zu einem Ziel: gelesener bzw. Vorgabewert gegen ATarget.</summary>
function TargetFinding(const AInput: TDpccIdeCheckInput; const ATarget: TDpccIdeTarget): TDpccIdeFinding;
var
  mValue: TDpccIdeRegValue;
begin
  Result := Default(TDpccIdeFinding);
  Result.Caption := ATarget.Caption;
  Result.Key := ATarget.Key;
  Result.ValueName := ATarget.Name;
  Result.Reason := ATarget.Reason;
  Result.Expected := ATarget.Value;
  Result.Exists := AInput.TryGet(ATarget.Key, ATarget.Name, mValue);
  if Result.Exists then
  begin
    Result.Actual := mValue.Value;
  end;
  case ATarget.Kind of
    TDpccIdeValueKind.Flag:
      begin
        Result.Effective := SwitchText(not Result.Exists or FlagOf(mValue, True));
      end;
    TDpccIdeValueKind.Number:
      begin
        Result.Effective := '-1';
        if Result.Exists then
        begin
          Result.Effective := IntToStr(StrToIntDef(Trim(mValue.Value), -1));
        end;
      end;
  else
    begin
      Result.Effective := TDpccIdeCheck.cDelphiLspId;
      if Result.Exists and (Trim(mValue.Value) <> '') then
      begin
        Result.Effective := Trim(mValue.Value);
      end;
    end;
  end;
  if TDpccIdeContext.Matches(Result.Exists, mValue, ATarget.Value, ATarget.Kind) then
  begin
    Result.Severity := TDpccIdeSeverity.Ok;
  end
  else
  begin
    Result.Severity := TDpccIdeSeverity.Deviation;
  end;
end;

procedure AddFinding(var AResult: TDpccIdeCheckResult; const AFinding: TDpccIdeFinding);
begin
  AResult.Findings := AResult.Findings + [AFinding];
end;

/// <summary>Hinweis ohne Soll.</summary>
function HintFinding(const AKey, AName: string; ACaption: TIdeCheckText; const AActual, AReason: string):
  TDpccIdeFinding;
begin
  Result := Default(TDpccIdeFinding);
  Result.Caption := Txt(ACaption);
  Result.Key := AKey;
  Result.ValueName := AName;
  Result.Exists := True;
  Result.Actual := AActual;
  Result.Effective := AActual;
  Result.Reason := AReason;
  Result.Severity := TDpccIdeSeverity.Hint;
end;

class function TDpccIdeCheck.Evaluate(const AInput: TDpccIdeCheckInput): TDpccIdeCheckResult;
var
  mKey, mProviderText: string;
  mTarget: TDpccIdeTarget;
begin
  Result := Default(TDpccIdeCheckResult);
  Result.BaseKey := AInput.BaseKey;
  Result.ProviderId := Trim(AInput.ProviderId);
  Result.Provider := ProviderOf(AInput.ProviderId);
  if AInput.Dpcc.Works then
  begin
    Result.Mode := TDpccIdeMode.Dpcc;
  end
  else
  begin
    Result.Mode := TDpccIdeMode.Ide;
  end;
  mKey := ActiveKey(AInput);
  Result.ActiveKey := mKey;
  Result.ActiveKeyMissing := not AInput.HasKey(mKey);
  mProviderText := Result.ProviderId;
  if mProviderText = '' then
  begin
    mProviderText := Txt(TIdeCheckText.ProviderNameUnknown);
  end;
  case Result.Provider of
    TDpccIdeProvider.Dpcc:
      if PluginKeepsLsp(AInput.BaseKey) then
      begin
        // Delphi 12: dpcc als Anbieter ist nur ein Übergang, der Plan stellt ihn auf DelphiLSP zurück.
        AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider,
          mProviderText, Txt(TIdeCheckText.ReasonProviderDpccLsp)));
      end
      else
      begin
        AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider,
          mProviderText, Txt(TIdeCheckText.ReasonProviderDpcc)));
      end;
    TDpccIdeProvider.Other:
      AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider, mProviderText,
        Format(Txt(TIdeCheckText.ReasonProviderOther), [Result.ProviderId])));
    TDpccIdeProvider.Unknown:
      AddFinding(Result, HintFinding(cSourceOptionsKey, cProviderValue, TIdeCheckText.CaptionProvider, mProviderText,
        Txt(TIdeCheckText.ReasonProviderUnknown)));
  end;
  // Den geprüften Ort gibt es nicht: kein Fehler, die Regeln gelten mit den Vorgaben der IDE.
  if Result.ActiveKeyMissing then
  begin
    AddFinding(Result, HintFinding(mKey, '', TIdeCheckText.CaptionKey, Txt(TIdeCheckText.KeyMissing),
      Txt(TIdeCheckText.ReasonKeyMissing)));
  end;
  if Result.Mode = TDpccIdeMode.Dpcc then
  begin
    // Plugin oder Server: genau die Werte, die dpcc setzt (der Anbieter selbst steht oben bzw. in StatusText), an
    // allen Orten der Betriebsart dpcc.
    Result.CheckedKeys := DpccKeys(AInput);
    for mTarget in TDpccIdeContext.Targets(AInput) do
    begin
      if not SameText(mTarget.Key, cSourceOptionsKey) then
      begin
        AddFinding(Result, TargetFinding(AInput, mTarget));
      end;
    end;
    // Delphi 12: DelphiLSP bleibt Anbieter und liefert die Fehlermarkierung; nur geprüft, dpcc stellt sie nie.
    if PluginKeepsLsp(AInput.BaseKey) and
      (Result.Provider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown]) then
    begin
      AddFinding(Result, TargetFinding(AInput, NewTarget(cLspKey, cErrorInsight, 'True', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionErrorInsight, TIdeCheckText.ReasonErrorInsight)));
    end;
  end
  else
  begin
    // Betriebsart Aus: was DelphiLSP (bzw. der andere Anbieter) braucht; dpcc ändert hier nichts, nur Protokoll.
    Result.CheckedKeys := [mKey];
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoCodeCompletions, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoCompletions, TIdeCheckText.ReasonAutoCompletions)));
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoInvoke, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoInvoke, TIdeCheckText.ReasonAutoInvoke)));
    AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cAutoCodeParameters, 'True', TDpccIdeValueKind.Flag,
      TIdeCheckText.CaptionAutoParameters, TIdeCheckText.ReasonAutoParameters)));
    // Error Insight liefert nur DelphiLSP; ohne Wert gilt die Vorgabe der IDE: an.
    if Result.Provider in [TDpccIdeProvider.DelphiLsp, TDpccIdeProvider.Unknown] then
    begin
      AddFinding(Result, TargetFinding(AInput, NewTarget(mKey, cErrorInsight, 'True', TDpccIdeValueKind.Flag,
        TIdeCheckText.CaptionErrorInsight, TIdeCheckText.ReasonErrorInsight)));
    end;
  end;
end;

{ TDpccIdeStartValues }

class function TDpccIdeStartValues.UserFlag(const AInput: TDpccIdeCheckInput; const AName: string;
  ADefault: Boolean): Boolean;
var
  mValue, mOriginal: TDpccIdeRegValue;
  mExists: Boolean;
  mMarker: TDpccIdeMarker;
begin
  mExists := AInput.TryGet(TDpccIdeCheck.cLspKey, AName, mValue);
  // Von dpcc gesetzt (Betriebsart Plugin oder Server) und seither nicht geändert: Der Wert gehört dpcc, der des
  // Nutzers steht im Merker. Hat der Nutzer oder die IDE ihn seither geändert, gilt der gelesene Wert.
  if AInput.TryGetMarker(TDpccIdeCheck.cLspKey, AName, mMarker) and
    (not mExists or TDpccIdeContext.Matches(True, mValue, mMarker.Written, TDpccIdeValueKind.Flag)) then
  begin
    if not mMarker.OriginalExists then
    begin
      Exit(ADefault);
    end;
    mOriginal := Default(TDpccIdeRegValue);
    mOriginal.Value := mMarker.Original;
    Exit(FlagOf(mOriginal, ADefault));
  end;
  if not mExists then
  begin
    Exit(ADefault);
  end;
  Result := FlagOf(mValue, ADefault);
end;

class function TDpccIdeStartValues.OpenAfterDot(const AInput: TDpccIdeCheckInput): Boolean;
begin
  // Die IDE öffnet nach „.“ nur, wenn beide an sind.
  Result := UserFlag(AInput, TDpccIdeCheck.cAutoCodeCompletions, True) and
    UserFlag(AInput, TDpccIdeCheck.cAutoInvoke, True);
end;

class function TDpccIdeStartValues.ShowKeywords(const AInput: TDpccIdeCheckInput): Boolean;
begin
  Result := UserFlag(AInput, TDpccIdeCheck.cShowReservedWords, True);
end;

class function TDpccIdeStartValues.Adopt(const AInput: TDpccIdeCheckInput;
  var ASettings: TDpccPluginSettings): TArray<string>;
begin
  Result := nil;
  // Ohne IDE (kein Basisschlüssel) gibt es nichts zu lesen; der nächste Start versucht es erneut.
  if AInput.BaseKey = '' then
  begin
    Exit;
  end;
  if not ASettings.OpenAfterDotAdopted then
  begin
    if ASettings.OpenAfterDotStored then
    begin
      Result := Result + [TDpccPluginSettings.cOpenAfterDotName + ' = ' + SwitchText(ASettings.OpenAfterDot) +
        ' (eigener Wert)'];
    end
    else
    begin
      ASettings.OpenAfterDot := OpenAfterDot(AInput);
      Result := Result + [TDpccPluginSettings.cOpenAfterDotName + ' = ' + SwitchText(ASettings.OpenAfterDot) +
        ' (IDE: ' + TDpccIdeCheck.cAutoCodeCompletions + ' und ' + TDpccIdeCheck.cAutoInvoke + ')'];
    end;
    ASettings.OpenAfterDotAdopted := True;
  end;
  if not ASettings.KeywordsAdopted then
  begin
    // Ein Wert completion.keywords in settings.json stand schon vor dem Schalter: Er gilt weiter.
    if ASettings.KeywordsStored then
    begin
      Result := Result + [TDpccPluginSettings.cKeywordsName + ' = ' + SwitchText(ASettings.ShowKeywords) +
        ' (eigener Wert)'];
    end
    else
    begin
      ASettings.ShowKeywords := ShowKeywords(AInput);
      Result := Result + [TDpccPluginSettings.cKeywordsName + ' = ' + SwitchText(ASettings.ShowKeywords) +
        ' (IDE: ' + TDpccIdeCheck.cShowReservedWords + ')'];
    end;
    ASettings.KeywordsAdopted := True;
  end;
end;

end.
