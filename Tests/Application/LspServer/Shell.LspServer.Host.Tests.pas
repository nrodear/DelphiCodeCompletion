unit Shell.LspServer.Host.Tests;

// dpcc.LspServer über Streams (Wiedergabe wie die RAD-Studio-IDE, synthetische Daten nach dem am 27.11.2026
// gemessenen Format): initialize mit clientInfo "RAD Studio", initialized, didOpen, zweimal didChangeConfiguration mit
// Projekt, Compiler-Befehlszeile und DLL-Namen, documentSymbol, completion (DCC_Flags, kibitzkind, sortText
// hexadezimal; ohne Eingabe mit der eigenen Unit und Schlüsselwörtern zur Stelle), resolve mit kind als Zeichenkette
// (Eintrag der Liste zurück), signatureHelp mit Klasse in der Kopfzeile und doppelt maskierter documentation, hover als
// HTML-Gerüst, definition, declaration und implementation als ein Location-Objekt,
// unbekannte Methoden (-32601), Anfrage-IDs negativ und groß, shutdown und exit als Anfrage mit id. Dazu ein Client
// ohne Dialekt (Standard-LSP), der Client "dpcc" (das Plugin als Elternprozess der EXE: Installationen getrennt,
// Nachrichten des Servers kommen an), das harte Ende (Eingabe zu ohne shutdown) und exit als Benachrichtigung.
// Client-Profil (E1): Ein fremder Client (Generic) bekommt positionEncoding und nur, was er meldet (kein Fortschritt
// ohne window.workDoneProgress, kein dpcc/noTarget und kein experimental.dpcc ohne Opt-in dpccExtensions).
// window/logMessage (E4.2): Warnungen und Fehler des Protokolls gehen nur an einen fremden Client, erst ab initialize.
// Projekt je Ordner (E3.1, E3.4): die einzige .dproj, ein Ordner ohne .dproj, der aus der geöffneten Datei abgeleitete
// Ordner, delphiVersion aus initializationOptions, "project" aus dpcc.json, "projectFile" des Editors (auch über
// didChangeConfiguration, nicht aus settings.json), bei mehreren .dproj die Rückfrage window/showMessageRequest mit
// gemerkter Antwort oder die Warnung an den fremden Client; Plugin und RAD Studio wie bisher (erste nach dem Alphabet,
// Info-Zeile, keine Rückfrage).
// Projekt ohne .dproj (E3.2, Abnahme M2): dpcc.json beschreibt Suchpfade und Symbole, Vervollständigung über die
// Unit-Grenze in einen Unterordner, der nur über den Suchpfad erreichbar ist; mit .dproj verschieben die Schlüssel
// nichts; Plugin und RAD Studio wie bisher. Ohne Delphi-Installation (E3.3, TDelphiInstallation.Hidden statt der
// Registry): genau eine window/showMessage bei zwei Ordnern und neuem Laden, keine für Plugin und RAD Studio, mit
// rtlSourcePath (nachgebauter Quellordner) keine Meldung und Vervollständigung aus dem Quellordner als Bibliothek.
// Projekt, Caches, Diagnoselog und globale Einstellungen liegen für die Dauer eines Tests in einem eigenen
// Temp-Ordner (DPCC_CACHE_ROOT und APPDATA nur im Testprozess), nie im Profil des Benutzers.
// Einstellungen per Pull (E3.5): workspace/configuration mit einem Eintrag je Ordner nach initialized, die Antwort
// wählt je Ordner die Projektdatei, didChangeConfiguration ohne Inhalt fragt neu, eine gleiche Antwort rechnet nichts
// neu; Fehlerantwort, null, falsche Anzahl, entfernter Ordner und keine Antwort ohne Absturz; ohne die Fähigkeit,
// Plugin und RAD Studio ohne Anfrage und ohne Anmeldung. dpcc.json schließt
// Such- und Bibliothekspfade aus: Der Test braucht nur die eigene Unit und liest so die RTL nicht ein.
// Erste Ladung und Rückfrage (Fehler-Fix nach E3, gemessen in VS Code am 14.12.2026): Mit einer globalen
// settings.json lief die erste Ladung ohne initializationOptions (Rückfrage trotz "projectFile"); ein Client mit
// workspace.configuration bekommt Rückfrage oder Warnung erst nach der ersten Pull-Antwort (ohne Antwort beim ersten
// Dokumentereignis nach 10 s); eine überholte Rückfrage schaltet nicht um, und das Protokoll nennt, was gilt.
// Gemeldeter Ordner ohne Projekt (G1/G2, E7): Ordner darunter und darüber bekommen den Projektordner der Datei, ein
// Ordner mit eigenem Projekt behält eine Datei mit näherer .dproj, zwei Projekte in zwei Unterordnern, "projectFile"
// geht vor, mehrere .dproj im abgeleiteten Ordner warnen; Plugin und RAD Studio wie bisher.

interface

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  System.Generics.Collections,
  DUnitX.TestFramework,
  dpcc.Common.Logging.Contract,
  Shell.Composition.InProcess,
  Shell.LspServer.Host;

type
  /// <summary>Nachrichten des Servers in der Reihenfolge des Eintreffens; threadsicher.</summary>
  TLspTestLog = class
  private
    FLock: TObject;
    FItems: TList<string>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AText: string);
    function Snapshot: TArray<string>;
  end;

  [TestFixture]
  TLspServerHostTests = class
  private
    FFolder: string;
    FOldCacheRoot: string;
    FOldAppData: string;
    FToServer: IShellMemoryPipe;
    FFromServer: IShellMemoryPipe;
    FHost: TLspServerHost;
    FServerThread: TThread;
    FReader: TThread;
    FLog: TLspTestLog;
    FClientOutput: TStream;
    FExitCode: Integer;
    FUnitFile: string;
    FMainFile: string;
    FLogger: ILogger;
    /// <summary>Protokoll des Servers ab Info (TLspLogCapture), für die Zeilen, die nicht an den Client gehen.
    /// </summary>
    FServerSink: ILogSink;
    procedure WriteProject;
    function ProjectFolder: string;
    /// <summary>E3.2: Ordner ohne .dproj mit ADpccJson, uDemo.pas (uses uTeil) und Teile\uTeil.pas.</summary>
    procedure WriteDescribedFolder(const ADpccJson: string);
    /// <summary>Vervollständigung an APosition, bis ein Eintrag AName erscheint (höchstens cIndexWaitMs); die letzte
    /// Antwort, der Aufrufer gibt sie frei.</summary>
    function CompletionWith(const APosition, AName: string): TJSONObject;
    /// <summary>Anzahl der Nachrichten des Servers mit AMethod.</summary>
    function MessageCount(const AMethod: string): Integer;
    /// <summary>Wartet, bis das Protokoll des Servers AText enthält (höchstens AWaitMs).</summary>
    function WaitServerLog(const AText: string; AWaitMs: Cardinal): Boolean;
    /// <summary>Anzahl der Zeilen des Server-Protokolls mit AText.</summary>
    function ServerLogCount(const AText: string): Integer;
    /// <summary>Symbole des Projekts im einzigen Arbeitsbereich, durch "|" getrennt.</summary>
    function ProjectDefines: string;
    /// <summary>Unit, .dpr und je Name aus ANames eine .dproj (eigene GUID; ohne AWithUnit ohne Verweis auf die
    /// Unit) im Projektordner; ADpccJson '' = ohne dpcc.json.</summary>
    procedure WriteProjects(const ANames: array of string; AWithUnit: Boolean; const ADpccJson: string);
    /// <summary>initialize mit dem Projektordner als rootUri und einzigem workspaceFolders-Eintrag.</summary>
    function FolderParams(const AClientName, ACapabilities, AOptions: string): TJSONObject;
    /// <summary>Dateiname der Projektdatei des Arbeitsbereichs mit der Wurzel ARoot, sobald er AExpected ist und
    /// der Index ruht (höchstens AWaitMs); sonst der letzte Stand ("?" ohne Arbeitsbereich).</summary>
    function WaitProject(const ARoot, AExpected: string; AWaitMs: Cardinal = 30000): string;
    /// <summary>G1/G2: initialize mit ARoot als rootUri, mit AWithFolders auch als einziger workspaceFolders-Eintrag
    /// (sonst null wie NppLspClient), ohne Fähigkeiten.</summary>
    function RootParams(const AClientName, ARoot, AOptions: string; AWithFolders: Boolean): TJSONObject;
    /// <summary>didOpen bzw. didClose für AFileName.</summary>
    procedure OpenDocument(const AFileName, AText: string);
    procedure CloseDocument(const AFileName: string);
    /// <summary>Ordner des Arbeitsbereichs, zu dem AFileName gehört (WorkspaceOf, ohne Trenner am Ende); '' ohne.
    /// Vorher eine Anfrage: Sie beantwortet der Server erst, wenn das didOpen davor verarbeitet ist.</summary>
    function OwnerRoot(const AId, AFileName: string): string;
    /// <summary>Eine .dproj nach cDproj mit eigener GUID (ANumber) als AFileName.</summary>
    procedure WriteDproj(const AFileName: string; ANumber: Integer);
    /// <summary>Erste Nachricht des Servers mit AMethod (höchstens AWaitMs); nil ohne. Der Aufrufer gibt sie frei.
    /// </summary>
    function WaitServerMessage(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
    /// <summary>Texte der window/logMessage beim Client, je Zeile eine.</summary>
    function ClientLogText: string;
    /// <summary>Protokoll des Servers ab Info, je Zeile eine.</summary>
    function ServerLogText: string;
    /// <summary>shutdown, exit; Run endet mit 0.</summary>
    procedure FinishSession;
    /// <summary>E3.5: ANumber-te Nachricht des Servers mit AMethod (ab 1, höchstens AWaitMs); nil ohne. Der Aufrufer
    /// gibt sie frei.</summary>
    function WaitNthServerMessage(const AMethod: string; ANumber: Integer; AWaitMs: Cardinal): TJSONObject;
    /// <summary>E3.5: id der ANumber-ten Anfrage workspace/configuration (muss kommen); ACount: Zahl ihrer Einträge.
    /// </summary>
    function PullRequest(ANumber: Integer; out ACount: Integer): string;
    /// <summary>E3.5: Antwort des Clients auf AId mit AMember ("result":… oder "error":…).</summary>
    procedure AnswerRequest(const AId, AMember: string);
    /// <summary>E3.5: PullRequest und AnswerRequest; liefert die Zahl der Einträge der Anfrage.</summary>
    function AnswerPull(ANumber: Integer; const AMember: string): Integer;
    /// <summary>E3.5: Ordner "Zweit" mit uDemo.pas, DemoProj.dpr, je Name aus ANames eine .dproj und dpcc.json ohne
    /// Bibliothek; liefert den Pfad.</summary>
    function WriteSecondFolder(const ANames: array of string): string;
    /// <summary>E3.5: initialize mit dem Projektordner und ASecond als Arbeitsbereichsordner.</summary>
    function TwoFolderParams(const AClientName, ACapabilities, AOptions, ASecond: string): TJSONObject;
    /// <summary>Fehler-Fix E3: Zeilen des Server-Protokolls mit AFirst und ASecond.</summary>
    function ServerLogLines(const AFirst, ASecond: string): TArray<string>;
    /// <summary>Wartet bis zu 10 s auf die Zeile "Symbolindex für" mit AProject.</summary>
    function WaitBuildLine(const AProject: string): Boolean;
    /// <summary>Fehler-Fix E3: globale settings.json im APPDATA des Tests.</summary>
    procedure WriteGlobalSettings(const AText: string);
    /// <summary>Fehler-Fix E3: Wartet, bis die window/logMessage beim Client AText enthalten (höchstens AWaitMs).
    /// </summary>
    function WaitClientLog(const AText: string; AWaitMs: Cardinal): Boolean;
    procedure StartServer;
    /// <summary>Eine Sitzung mit initialize AParams: eine Warnung davor, danach Info, Warnung und Fehler ins
    /// Protokoll des Servers. Liefert die window/logMessage beim Client als "type:message;" in Folge; AOpen: ob
    /// ClientLog nach initialize offen war.</summary>
    function ClientLogOf(AParams: TJSONObject; out AOpen: Boolean): string;
    /// <summary>Wartet auf das Ende von Run (höchstens ATimeoutMs) und baut ab; True, wenn Run endete.</summary>
    function StopServer(ATimeoutMs: Cardinal): Boolean;
    procedure SendText(const AJson: string);
    procedure Request(const AId, AMethod: string; AParams: TJSONValue);
    procedure Notify(const AMethod: string; AParams: TJSONValue);
    /// <summary>Antwort zu AId (als JSON-Text der id); nil nach ATimeoutMs. Der Aufrufer gibt sie frei.</summary>
    function WaitResponse(const AId: string; ATimeoutMs: Cardinal = 20000): TJSONObject;
    function Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
    function InitializeParams(const AClientName: string): TJSONObject;
    /// <summary>initialize eines fremden Clients "Testclient" mit ACapabilities und AOptions (JSON).</summary>
    function GenericParams(const ACapabilities, AOptions: string): TJSONObject;
    /// <summary>Ein Arbeitsbereich ist da und sein Index fertig (höchstens cIndexWaitMs).</summary>
    function WaitIndexed: Boolean;
    /// <summary>Der Server schrieb eine Nachricht mit der Methode AMethod.</summary>
    function LogHas(const AMethod: string): Boolean;
    function Settings: TJSONObject;
    function DocumentParams(const APosition: string): TJSONObject;
    procedure OpenUnit(const AText: string);
    procedure ChangeUnit(const AText: string; AVersion: Integer);
    function UnitUri: string;
    function IndexIdle: Boolean;
  public
    [SetupFixture]
    procedure WarmUp;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>Ganzer Ablauf wie die IDE: Projektdaten kommen an, Strukturansicht, Vervollständigung,
    /// Parameterhilfe, Hover und Sprung im Format der IDE; shutdown und exit mit id beenden mit 0.</summary>
    [Test]
    procedure ReplayRadStudioSession;
    /// <summary>Negative und große IDs kommen unverändert zurück, unbekannte Methoden mit -32601.</summary>
    [Test]
    procedure IdsAndUnknownMethods;
    /// <summary>Anderer Client: Standard-LSP (Capabilities des Servers plus documentSymbolProvider, Markdown); als
    /// Profil Generic mit positionEncoding und ohne experimental.dpcc (E1).</summary>
    [Test]
    procedure StandardClientKeepsLsp;
    /// <summary>Fremder Client ohne Fähigkeiten (Profil Generic): kein window/workDoneProgress/create, kein
    /// $/progress und kein dpcc/noTarget vor der leeren Antwort auf definition.</summary>
    [Test]
    procedure GenericClientGetsOnlyWhatItReports;
    /// <summary>Fremder Client mit window.workDoneProgress und dem Opt-in dpccExtensions: Fortschritt,
    /// experimental.dpcc und dpcc/noTarget kommen an.</summary>
    [Test]
    procedure GenericClientWithOptIn;
    /// <summary>Client "dpcc" (das Plugin startet die EXE als Kindprozess): kein Dialekt, Installationen anderer
    /// Delphi-Versionen getrennt wie beim eingebauten Server, und Nachrichten des Servers mit "method" kommen an
    /// (im Dialekt der IDE würden sie verworfen).</summary>
    [Test]
    procedure PluginClientGetsServerMessages;
    /// <summary>E4.2: Ein fremder Client (Profil Generic) bekommt Warnungen und Fehler des Protokolls als
    /// window/logMessage (type 2 und 1, Text ohne Kennzeichen), Info nicht und nichts von vor initialize.</summary>
    [Test]
    procedure ClientLogForOtherClients;
    /// <summary>E4.2: Das Plugin als Client der EXE bekommt kein window/logMessage (es liest die Datei).</summary>
    [Test]
    procedure NoClientLogForPlugin;
    /// <summary>E4.2: RAD Studio bekommt kein window/logMessage, und der Dialekt muss dafür nichts verwerfen.
    /// </summary>
    [Test]
    procedure NoClientLogForRadStudio;
    /// <summary>S9: Nach "inherited Ma" kommt die gleichnamige Methode des Vorfahren mit den eigenen Argumenten (und
    /// dem fehlenden ";") als reiner Text (insertText, ohne textEdit), wie ihn die Liste der IDE einsetzen kann.
    /// </summary>
    [Test]
    procedure InheritedCallAsPlainText;
    /// <summary>Eingabe zu ohne shutdown (hartes Ende der IDE): Run endet zügig mit 1.</summary>
    [Test]
    procedure ClosedInputEndsServer;
    /// <summary>exit als Benachrichtigung (ohne id) nach shutdown: Run endet mit 0.</summary>
    [Test]
    procedure ExitNotificationEndsServer;
    /// <summary>Ordner mit genau einer .dproj: sie ist das Projekt, ohne Rückfrage und ohne Warnung.</summary>
    [Test]
    procedure SingleDprojBecomesProject;
    /// <summary>Ordner ohne .dproj: Arbeitsbereich ohne Projekt, der Server antwortet weiter.</summary>
    [Test]
    procedure FolderWithoutDprojWorks;
    /// <summary>delphiVersion aus initializationOptions (Produktnummer 12 = BDS 23.0) kommt im Arbeitsbereich an;
    /// in dpcc.json wirkt der Schlüssel nicht.</summary>
    [Test]
    procedure DelphiVersionFromInitializationOptions;
    /// <summary>Ohne rootUri und workspaceFolders: Der Ordner mit der .dproj über der geöffneten Datei wird der
    /// Arbeitsbereich.</summary>
    [Test]
    procedure FolderDerivedFromOpenedFile;
    /// <summary>Mehrere .dproj, fremder Client ohne window.showMessage: die erste nach dem Alphabet und eine Warnung
    /// als window/logMessage (nicht still, Abnahme M2).</summary>
    [Test]
    procedure SeveralDprojWarnGenericClient;
    /// <summary>"project" in dpcc.json wählt unter mehreren .dproj, ohne Rückfrage.</summary>
    [Test]
    procedure ProjectFromDpccJson;
    /// <summary>"projectFile" aus initializationOptions geht vor "project" in dpcc.json; didChangeConfiguration mit
    /// absolutem Pfad wechselt das Projekt.</summary>
    [Test]
    procedure ProjectFileFromEditorSettings;
    /// <summary>"projectFile" auf eine fehlende Datei: Warnung, dann "project" aus dpcc.json.</summary>
    [Test]
    procedure MissingProjectFileFallsBack;
    /// <summary>"projectFile" in settings.json wirkt nicht und wird gemeldet.</summary>
    [Test]
    procedure ProjectFileIgnoredInSettingsJson;
    /// <summary>Mehrere .dproj, fremder Client mit window.showMessage: Rückfrage mit den Dateinamen, die Antwort lädt
    /// das gewählte Projekt, wird gemerkt und gilt beim nächsten Start ohne neue Rückfrage.</summary>
    [Test]
    procedure SeveralDprojAskGenericClient;
    /// <summary>Abgeleiteter Ordner mit mehreren .dproj ohne die Datei, fremder Client: Suchkette mit Warnung.
    /// </summary>
    [Test]
    procedure DerivedFolderSeveralDprojWarns;
    /// <summary>Plugin (meldet window.showMessage): wie bisher die erste .dproj mit Info-Zeile, keine Rückfrage und
    /// keine Meldung an den Client.</summary>
    [Test]
    procedure SeveralDprojPluginUnchanged;
    /// <summary>RAD Studio (abgeleiteter Ordner, keine .dproj enthält die Datei): wie bisher die erste, keine
    /// Rückfrage und keine Meldung an den Client.</summary>
    [Test]
    procedure SeveralDprojRadStudioUnchanged;
    /// <summary>E3.2, Abnahme M2: Ordner ohne .dproj, dpcc.json mit "searchPaths": Vervollständigung nach "W." findet
    /// die Methode aus der Unit im Unterordner, der nur über den Suchpfad erreichbar ist; ohne "defines" keine
    /// Symbole im Projekt.</summary>
    [Test]
    procedure DescribedFolderCompletesProjectUnits;
    /// <summary>E3.2: "defines" aus dpcc.json wirkt (auch klein geschrieben): Das Symbol steht im Projekt, die
    /// bedingte Methode erscheint.</summary>
    [Test]
    procedure DescribedFolderDefinesApply;
    /// <summary>Wissensdienst (Stufe 1): dpcc/declaringUnits über den Strom, fremder Client mit dpccExtensions
    /// (die Projektbeschreibung aus dpcc.json gilt nur für fremde Clients), Ordner mit Suchpfad Teile. Die Methode
    /// steht nicht in deren Capabilities, antwortet aber; TTeil aus Teile kommt als Suchpfad, eine gleichnamige Unit
    /// im Projektordner als Projekt davor; die eigene Unit fehlt.</summary>
    [Test]
    procedure DeclaringUnitsOverStream;
    /// <summary>E3.2: Mit .dproj verschieben die Schlüssel nichts (Suchpfade, Symbole, Namespaces der .dproj), das
    /// Protokoll sagt, dass sie nicht wirken.</summary>
    [Test]
    procedure DescriptionIgnoredWithDproj;
    /// <summary>E3.2: Plugin: Der Ordner ohne .dproj bleibt ohne Projekt wie bisher, keine Meldung an das Plugin.
    /// </summary>
    [Test]
    procedure DescribedFolderPluginUnchanged;
    /// <summary>E3.2: RAD Studio: Der Ordner ohne .dproj bleibt ohne Projekt wie bisher, keine Meldung.</summary>
    [Test]
    procedure DescribedFolderRadStudioUnchanged;
    /// <summary>E3.3, Abnahme M2: ohne Installation genau eine window/showMessage (Warnung, mit "rtlSourcePath") bei
    /// zwei Ordnern und neuem Laden; der Server läuft weiter.</summary>
    [Test]
    procedure NoInstallationOneMessage;
    /// <summary>E3.3: Plugin ohne Installation: Info-Zeile wie bisher, keine Meldung.</summary>
    [Test]
    procedure NoInstallationPluginUnchanged;
    /// <summary>E3.3: RAD Studio ohne Installation: Info-Zeile wie bisher, keine Meldung (auch nicht gesendet).
    /// </summary>
    [Test]
    procedure NoInstallationRadStudioUnchanged;
    /// <summary>E3.3: rtlSourcePath aus den Einstellungen des Editors auf einen nachgebauten Quellordner: keine
    /// Meldung, Vervollständigung aus dem Quellordner, seine Dateien gelten als Bibliothek.</summary>
    [Test]
    procedure RtlSourcePathStandsInForInstallation;
    /// <summary>E3.5: Nach initialized genau eine Anfrage workspace/configuration mit einem Eintrag je Ordner
    /// (scopeUri wie gemeldet, section dpcc); bis zur Antwort gilt die erste .dproj, danach wählt projectFile der
    /// Antwort je Ordner seine eigene; didChangeConfiguration wird mit dem Abschnitt dpcc angemeldet.</summary>
    [Test]
    procedure PullAsksEachFolderOnce;
    /// <summary>E3.5: null-Werte und ein leeres Objekt ändern nichts; didChangeConfiguration ohne Inhalt fragt neu und
    /// lässt initializationOptions stehen; dieselbe Antwort noch einmal rechnet nichts neu.</summary>
    [Test]
    procedure PullAgainAfterEmptyChange;
    /// <summary>E3.5: Ohne workspace.configuration keine Anfrage und keine Anmeldung; initializationOptions und
    /// didChangeConfiguration wirken wie bisher (ohne Inhalt ist die Editor-Ebene leer).</summary>
    [Test]
    procedure NoPullWithoutCapability;
    /// <summary>E3.5: Fehlerantwort, null, falsche Anzahl, Antwort nach dem Entfernen eines Ordners und keine Antwort:
    /// kein Absturz, es bleibt beim Rückfall, nur Info-Zeilen, keine Meldung an den Benutzer.</summary>
    [Test]
    procedure PullFailuresFallBack;
    /// <summary>E3.5: Das Plugin meldet workspace.configuration und wird trotzdem nie gefragt.</summary>
    [Test]
    procedure PullPluginUnchanged;
    /// <summary>E3.5: RAD Studio meldet workspace.configuration und wird trotzdem nie gefragt.</summary>
    [Test]
    procedure PullRadStudioUnchanged;
    /// <summary>Fehler-Fix E3: "projectFile" aus initializationOptions gilt schon bei der ersten Ladung, auch mit
    /// globaler settings.json: keine Rückfrage, die erste Zeile „Symbolindex für“ nennt die gewählte Datei, die
    /// andere wird nie geladen.</summary>
    [Test]
    procedure FirstLoadUsesInitializationOptions;
    /// <summary>Fehler-Fix E3: Das Plugin startet mit globaler settings.json und mehreren .dproj wie bisher (zwei
    /// Berechnungen der Einstellungen, die erste .dproj mit Info-Zeile, keine Rückfrage).</summary>
    [Test]
    procedure FirstLoadPluginUnchanged;
    /// <summary>Fehler-Fix E3: Die erste Pull-Antwort nennt "projectFile": keine Rückfrage, keine Warnung.</summary>
    [Test]
    procedure PullProjectFileSkipsQuestion;
    /// <summary>Fehler-Fix E3: Die erste Pull-Antwort ohne "projectFile": die Rückfrage kommt erst danach, genau
    /// einmal, auch nach einer weiteren Pull-Runde.</summary>
    [Test]
    procedure PullWithoutProjectFileAsksAfterwards;
    /// <summary>Fehler-Fix E3: Fehlerantwort auf den ersten Pull: die Rückfrage kommt danach.</summary>
    [Test]
    procedure PullErrorAsksAfterwards;
    /// <summary>Fehler-Fix E3: Client ohne window.showMessage: die Warnung kommt erst nach der Pull-Antwort.</summary>
    [Test]
    procedure PullDefersWarning;
    /// <summary>Fehler-Fix E3: Der Client antwortet nie auf den Pull: die Rückfrage kommt beim ersten
    /// Dokumentereignis nach 10 s, nicht früher.</summary>
    [Test]
    procedure PullNoAnswerAsksAfterDeadline;
    /// <summary>Fehler-Fix E3: Die Antwort auf eine Rückfrage, die "projectFile" inzwischen überholt hat, schaltet
    /// nicht um; das Protokoll sagt, dass "projectFile" weiter gilt.</summary>
    [Test]
    procedure OutdatedAnswerKeepsProjectFile;
    /// <summary>Fehler-Fix E3: Fehlerantwort auf eine überholte Rückfrage: die Zeile nennt das geltende Projekt.
    /// </summary>
    [Test]
    procedure OutdatedQuestionNamesCurrentProject;
    /// <summary>G1/G2: Der gemeldete Ordner ist der Ordner der Datei unter dem Projektordner (NppLspClient,
    /// workspaceFolders null): Der Ordner mit der .dproj darüber wird abgeleitet und bekommt die Datei; das Protokoll
    /// nennt den Weg, der gemeldete bleibt ohne Projekt.</summary>
    [Test]
    procedure FolderBelowProjectGetsProject;
    /// <summary>G1/G2: Der gemeldete Ordner liegt über dem Projektordner (Helix, VS Code mit der Wurzel des Repos):
    /// Der Projektordner wird abgeleitet und bekommt die Datei; nach dem Schließen der letzten Datei ist er wieder
    /// weg.</summary>
    [Test]
    procedure FolderAboveProjectGetsProject;
    /// <summary>G1/G2: Ein gemeldeter Ordner mit eigenem Projekt behält eine Datei aus einem Unterordner mit einer
    /// anderen .dproj wie bisher; kein abgeleiteter Ordner.</summary>
    [Test]
    procedure FolderWithProjectKeepsNestedFile;
    /// <summary>G1/G2: Zwei Projekte in zwei Unterordnern eines gemeldeten Ordners ohne Projekt: je Datei ihr
    /// Projekt.</summary>
    [Test]
    procedure TwoProjectsInSubfolders;
    /// <summary>G1/G2: "projectFile" des Editors legt das Projekt des gemeldeten Ordners fest; nichts wird
    /// abgeleitet.</summary>
    [Test]
    procedure ProjectFileWinsOverDerivedFolder;
    /// <summary>G1/G2: Mehrere .dproj im abgeleiteten Ordner, keine enthält die Datei: Suchkette mit Warnung wie beim
    /// Ableiten ohne Arbeitsbereich.</summary>
    [Test]
    procedure DerivedBelowReportedSeveralDprojWarns;
    /// <summary>G1/G2: Das Plugin mit einem gemeldeten Ordner ohne Projekt: wie bisher kein abgeleiteter Ordner.
    /// </summary>
    [Test]
    procedure FolderAbovePluginUnchanged;
    /// <summary>G1/G2: RAD Studio mit einem gemeldeten Ordner ohne Projekt: wie bisher kein abgeleiteter Ordner.
    /// </summary>
    [Test]
    procedure FolderAboveRadStudioUnchanged;
  end;

  /// <summary>Stufe 4: Im Server-Betrieb kommen Units nie aus der Installation einer anderen Delphi-Version
  /// (gemessen 27.11.2026: Delphi 12 sprang bei TStringList in die Quellen von Delphi 13, weil der Index vor den
  /// Projektdaten der IDE nach der ProjectVersion der .dproj mit 37.0 begann und die gelesenen Units behielt).
  /// </summary>
  [TestFixture]
  TLspServerVersionTests = class
  private
    /// <summary>Aufbau wie ein Arbeitsbereich mit der Installation ARoot (System.Classes darunter); AForeign wie
    /// TIndexRequest.ForeignRoots.</summary>
    procedure Build(AService: TObject; const ARoot, ACacheFile: string; const AForeign: TArray<string>);
  public
    /// <summary>Version der IDE aus dem Pfad von bds.exe: der Installationsordner über bin.</summary>
    [Test]
    procedure IdeVersionFromExe;
    /// <summary>Reihenfolge wie im Server: Start ohne Version der IDE, falsche Vermutung 37.0, dann die richtige
    /// 23.0 aus den Projektdaten: Mit ForeignRoots bleibt keine Unit von 37.0 im Index; ohne (wie früher) bleibt sie.
    /// </summary>
    [Test]
    procedure WrongGuessLeavesNoForeignUnits;
    /// <summary>Ein früher gemischter Projekt-Cache (Units von 37.0 im Cache eines Laufs mit 23.0) gibt sie nicht
    /// mehr weiter; System.Classes kommt aus 23.0.</summary>
    [Test]
    procedure ForeignCacheEntriesAreIgnored;
    /// <summary>Der eingebaute Server des Plugins trennt die Installationen wie dpcc.LspServer.exe (Plugin-Cache
    /// von Delphi 12 vom 17.11.2026 hielt 3746 Units aus Studio\37.0).</summary>
    [Test]
    procedure PluginSeparatesInstallations;
    /// <summary>Ordner der anderen Installation, die das Projekt selbst nennt, bleiben zugelassen; alles andere
    /// darunter ist fremd.</summary>
    [Test]
    procedure KeptFoldersAreNotForeign;
    /// <summary>Wie am 17.11.2026: Ein Projekt aus Studio\37.0 in Delphi 12. Seine Units sind Projektdateien
    /// (ForeignKept) und bleiben samt Cache; nichts wird entfernt oder neu gelesen.</summary>
    [Test]
    procedure ProjectInForeignInstallationKeepsItsUnits;
    /// <summary>Ein gemischter Projekt-Cache wird beim nächsten Aufbau mit ForeignRoots ohne die fremden Units neu
    /// geschrieben, auch wenn keine Unit neu zu lesen war; das Ereignis nennt die Zahl.</summary>
    [Test]
    procedure PollutedCacheIsRewrittenClean;
  end;

  /// <summary>Dateiänderungen des Servers unter Nebenläufigkeit (Review der Packages vom 13.12.2026): Lebensdauer
  /// der Arbeitsbereiche während der Übernahme nach der Tipp-Pause, Ende des Prüflaufs der Ordner vor dem Abbau,
  /// verworfene Editor-Stände nach dem Schließen. Die Tests halten die Threads an festen Stellen an.</summary>
  [TestFixture]
  TShellFileChangesTests = class
  public
    /// <summary>Ein als Nutzer angemeldeter Arbeitsbereich (HoldAll) wird beim Entfernen erst nach Release
    /// freigegeben.</summary>
    [Test]
    procedure HeldWorkspaceIsFreedOnlyAfterRelease;
    /// <summary>Die Übernahme hält an, nachdem sie die Liste kopiert hat; parallel werden beide Ordner entfernt.
    /// Freigegeben wird erst nach der Übernahme, auch wenn sie im zweiten Projekt mit einer Ausnahme endet.
    /// </summary>
    [Test]
    procedure TypedTextHoldsWorkspacesEvenOnException;
    /// <summary>Der Prüflauf hält vor dem Zugriff auf das Register; Stop wartet auf ihn, danach reiht er nichts
    /// ein, ein zweites Stop schadet nicht und kein neuer Lauf beginnt.</summary>
    [Test]
    procedure StopWaitsForRunningScan;
    /// <summary>Der Prüflauf hält beim Einreihen seines Ergebnisses; Stop wartet. Das eingereihte Ergebnis läuft
    /// nach Stop und fasst nichts mehr an.</summary>
    [Test]
    procedure QueuedScanResultDoesNothingAfterStop;
    /// <summary>Schließen während einer laufenden Übernahme: Der Stand der Platte kommt danach, nicht davor.
    /// </summary>
    [Test]
    procedure ClosedWaitsForRunningApply;
    /// <summary>Eine vom Timer schon entnommene Übernahme, deren Datei inzwischen geschlossen ist, wird verworfen;
    /// nach erneutem Ändern gilt die Datei wieder.</summary>
    [Test]
    procedure TakenApplyOfClosedFileIsDiscarded;
    /// <summary>Messung zu den Array-Kopien bei 1.000, 5.000 und 10.000 Änderungen: Anhängen an Arrays gegen Liste
    /// und SetLength. Schreibt dpcc-filechanges-bench.txt in den Temp-Ordner.</summary>
    [Test]
    [Category('Benchmark')]
    procedure CollectingChangesScales;
  end;

implementation

uses
  System.IOUtils,
  System.StrUtils,
  System.SyncObjs,
  Winapi.Windows,
  dpcc.Common.Documents.Uris,
  dpcc.Common.Logging.Providers.Logger,
  dpcc.Text.LogMarks,
  dpcc.Common.Index.Adapters.CacheDirectory,
  dpcc.Common.Index.Contract,
  dpcc.Common.Index.SymbolIndex,
  dpcc.Common.Index.Service,
  dpcc.Common.Memory.Phase1.Tests,
  dpcc.Common.Lsp.ClientProfile,
  System.Diagnostics,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Documents.Providers.DocumentStore,
  dpcc.Common.Lsp.IndexRefresh,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Lsp.Configuration,
  dpcc.Common.Projects.DelphiVersions,
  dpcc.Common.Projects.Contract,
  dpcc.Windows.Projects.DelphiInstallation,
  Shell.Workspace,
  Shell.Workspace.Setup,
  Shell.Workspace.State,
  Shell.Composition.FileChanges,
  Shell.Composition.Workspaces,
  Shell.Composition.CompletionServer;

const
  cIndexWaitMs = 60000;
  cNoLibrary = '{"index": {"exclude": ["**"]}}';
  cUnit =
    'unit uDemo;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'type'#10 +
    '  TDemo = class'#10 +
    '  public'#10 +
    '    FWert: Integer;'#10 +
    '    function Doppelt(const A: Integer): Integer;'#10 +
    '    procedure Leeren;'#10 +
    '  end;'#10 +
    ''#10 +
    'procedure Starte;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'function TDemo.Doppelt(const A: Integer): Integer;'#10 +
    'begin'#10 +
    '  Result := A * 2;'#10 +
    'end;'#10 +
    ''#10 +
    'procedure TDemo.Leeren;'#10 +
    'begin'#10 +
    '  FWert := 0;'#10 +
    'end;'#10 +
    ''#10 +
    'procedure Starte;'#10 +
    'var'#10 +
    '  D: TDemo;'#10 +
    'begin'#10 +
    '  D := TDemo.Create;'#10 +
    '  D.Leeren;'#10 +
    '%s' +
    '  D.Free;'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  /// <summary>Zeile der Einfügestelle %s in cUnit (0-basiert).</summary>
  cInsertLine = 32;
  cDpr = 'program DemoProj;'#13#10#13#10'uses'#13#10'  uDemo in ''uDemo.pas'';'#13#10#13#10'begin'#13#10'end.'#13#10;
  cDproj =
    '<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">'#13#10 +
    '    <PropertyGroup>'#13#10 +
    '        <ProjectGuid>{7D2E8A41-3B6C-4F19-9E07-1C5A2B8D4F60}</ProjectGuid>'#13#10 +
    '        <MainSource>DemoProj.dpr</MainSource>'#13#10 +
    '        <Base>True</Base>'#13#10 +
    '        <Config Condition="''$(Config)''==''''">Debug</Config>'#13#10 +
    '        <Platform Condition="''$(Platform)''==''''">Win32</Platform>'#13#10 +
    '        <TargetedPlatforms>1</TargetedPlatforms>'#13#10 +
    '        <AppType>Console</AppType>'#13#10 +
    '    </PropertyGroup>'#13#10 +
    '    <ItemGroup>'#13#10 +
    '        <DelphiCompile Include="$(MainSource)">'#13#10 +
    '            <MainSource>MainSource</MainSource>'#13#10 +
    '        </DelphiCompile>'#13#10 +
    '        <DCCReference Include="uDemo.pas"/>'#13#10 +
    '    </ItemGroup>'#13#10 +
    '</Project>'#13#10;

type
  TServerThread = class(TThread)
  private
    FHost: TLspServerHost;
    FResult: PInteger;
  protected
    procedure Execute; override;
  public
    constructor Create(AHost: TLspServerHost; AResult: PInteger);
  end;

  TReaderThread = class(TThread)
  private
    FInput: TStream;
    FLog: TLspTestLog;
  protected
    procedure Execute; override;
  public
    constructor Create(AInput: TStream; ALog: TLspTestLog);
    destructor Destroy; override;
  end;

  /// <summary>Hält die Zeilen des Server-Protokolls (Text mit Kennzeichen); gibt sie mit sich selbst frei.</summary>
  TLspLogCapture = class(TInterfacedObject, ILogSink)
  private
    FLines: TLspTestLog;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Write(const AEntry: TLogEntry);
    property Lines: TLspTestLog read FLines;
  end;

constructor TLspLogCapture.Create;
begin
  inherited Create;
  FLines := TLspTestLog.Create;
end;

destructor TLspLogCapture.Destroy;
begin
  FLines.Free;
  inherited;
end;

procedure TLspLogCapture.Write(const AEntry: TLogEntry);
begin
  FLines.Add(AEntry.Text);
end;

procedure SetProcessVariable(const AName, AValue: string);
begin
  if AValue = '' then
  begin
    Winapi.Windows.SetEnvironmentVariable(PChar(AName), nil);
  end
  else
  begin
    Winapi.Windows.SetEnvironmentVariable(PChar(AName), PChar(AValue));
  end;
end;

{ TLspTestLog }

constructor TLspTestLog.Create;
begin
  inherited Create;
  FLock := TObject.Create;
  FItems := TList<string>.Create;
end;

destructor TLspTestLog.Destroy;
begin
  FItems.Free;
  FLock.Free;
  inherited;
end;

procedure TLspTestLog.Add(const AText: string);
begin
  TMonitor.Enter(FLock);
  try
    FItems.Add(AText);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TLspTestLog.Snapshot: TArray<string>;
begin
  TMonitor.Enter(FLock);
  try
    Result := FItems.ToArray;
  finally
    TMonitor.Exit(FLock);
  end;
end;

{ TServerThread }

constructor TServerThread.Create(AHost: TLspServerHost; AResult: PInteger);
begin
  FHost := AHost;
  FResult := AResult;
  inherited Create(False);
end;

procedure TServerThread.Execute;
begin
  try
    FResult^ := FHost.Run;
  except
    on Exception do
      FResult^ := -1;
  end;
end;

{ TReaderThread }

constructor TReaderThread.Create(AInput: TStream; ALog: TLspTestLog);
begin
  FInput := AInput;
  FLog := ALog;
  inherited Create(False);
end;

destructor TReaderThread.Destroy;
begin
  inherited;
  FInput.Free;
end;

/// <summary>Nimmt einen vollständigen Rahmen vom Anfang von ABuffer; False, solange er nicht ganz da ist.</summary>
function TakeFrame(var ABuffer: TBytes; out AText: string): Boolean;
var
  mHeaderEnd, mIndex, mLength, mTotal: Integer;
  mLine: string;
begin
  AText := '';
  mHeaderEnd := -1;
  for mIndex := 0 to Length(ABuffer) - 4 do
  begin
    if (ABuffer[mIndex] = 13) and (ABuffer[mIndex + 1] = 10) and (ABuffer[mIndex + 2] = 13) and
      (ABuffer[mIndex + 3] = 10) then
    begin
      mHeaderEnd := mIndex;
      Break;
    end;
  end;
  if mHeaderEnd < 0 then
  begin
    Exit(False);
  end;
  mLength := -1;
  for mLine in TEncoding.ASCII.GetString(ABuffer, 0, mHeaderEnd).Split([#13#10]) do
  begin
    if StartsText('Content-Length:', mLine) then
    begin
      mLength := StrToInt(Trim(Copy(mLine, Length('Content-Length:') + 1, MaxInt)));
    end;
  end;
  mTotal := mHeaderEnd + 4 + mLength;
  if (mLength < 0) or (Length(ABuffer) < mTotal) then
  begin
    Exit(False);
  end;
  AText := TEncoding.UTF8.GetString(ABuffer, mHeaderEnd + 4, mLength);
  ABuffer := Copy(ABuffer, mTotal, MaxInt);
  Result := True;
end;

procedure TReaderThread.Execute;
var
  mChunk: array[0..8191] of Byte;
  mBuffer: TBytes;
  mRead, mStart: Integer;
  mText: string;
begin
  mBuffer := nil;
  while True do
  begin
    mRead := FInput.Read(mChunk, SizeOf(mChunk));
    if mRead <= 0 then
    begin
      Break;
    end;
    mStart := Length(mBuffer);
    SetLength(mBuffer, mStart + mRead);
    Move(mChunk[0], mBuffer[mStart], mRead);
    while TakeFrame(mBuffer, mText) do
    begin
      FLog.Add(mText);
    end;
  end;
end;

function Parse(const AText: string): TJSONObject;
var
  mValue: TJSONValue;
begin
  mValue := TJSONObject.ParseJSONValue(AText);
  if not (mValue is TJSONObject) then
  begin
    mValue.Free;
    raise Exception.Create('Kein JSON-Objekt: ' + AText);
  end;
  Result := TJSONObject(mValue);
end;

{ TLspServerHostTests }

procedure TLspServerHostTests.WarmUp;
begin
  // Einmal ungemessen: Server-Thread, Texttabellen, Parser und Index belegen ihre Einmal-Speicher.
  Setup;
  try
    try
      ReplayRadStudioSession;
    except
      // Scheitert der Lauf, meldet das der Test selbst.
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
  // G1/G2: Zwei abgeleitete Ordner neben dem gemeldeten belegen beim ersten Mal im Prozess 48 Byte, die bleiben; beim
  // zweiten Lauf im selben Prozess nicht mehr (Einmal-Belegung, nicht je Lauf).
  Setup;
  try
    try
      TwoProjectsInSubfolders;
    except
      on Exception do
        ;
    end;
  finally
    TearDown;
  end;
end;

procedure TLspServerHostTests.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, Format('dpcc-lspserver-%d-%d', [GetCurrentProcessId,
    TThread.GetTickCount64]));
  ForceDirectories(TPath.Combine(FFolder, 'Cache'));
  ForceDirectories(TPath.Combine(FFolder, 'AppData'));
  ForceDirectories(TPath.Combine(FFolder, 'Projekt'));
  FOldCacheRoot := System.SysUtils.GetEnvironmentVariable(TIndexCacheDirectory.cRootVariable);
  FOldAppData := System.SysUtils.GetEnvironmentVariable('APPDATA');
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, TPath.Combine(FFolder, 'Cache'));
  SetProcessVariable('APPDATA', TPath.Combine(FFolder, 'AppData'));
  FUnitFile := TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'uDemo.pas');
  FMainFile := TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'DemoProj.dpr');
  FExitCode := -2;
end;

procedure TLspServerHostTests.TearDown;
begin
  StopServer(20000);
  // E3.3: Tests ohne Installation stellen sie über Hidden nach.
  TDelphiInstallation.Hidden := False;
  SetProcessVariable(TIndexCacheDirectory.cRootVariable, FOldCacheRoot);
  SetProcessVariable('APPDATA', FOldAppData);
  try
    TDirectory.Delete(FFolder, True);
  except
    // Ein Rest im Temp-Ordner stört keinen Test.
    on Exception do
      ;
  end;
end;

procedure TLspServerHostTests.WriteProject;
var
  mDir: string;
begin
  mDir := TPath.Combine(FFolder, 'Projekt');
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(FMainFile, cDpr, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mDir, 'DemoProj.dproj'), cDproj, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mDir, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

procedure TLspServerHostTests.StartServer;
var
  mLogger: TLogger;
begin
  FLog := TLspTestLog.Create;
  FToServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 0);
  FFromServer := TShellMemoryPipe.Create(TShellMemoryPipe.cDefaultCapacity, 10000);
  FClientOutput := TShellMemoryPipe.WriteStream(FToServer);
  mLogger := TLogger.Create;
  FLogger := mLogger;
  FServerSink := TLspLogCapture.Create;
  mLogger.AddSink(FServerSink, TLogLevel.Info);
  FHost := TLspServerHost.Create(TShellMemoryPipe.ReadStream(FToServer), TShellMemoryPipe.WriteStream(FFromServer),
    True, FLogger);
  // Wie TLspServerMain.Run (E4.2).
  mLogger.AddSink(FHost.ClientLog, TLspServerHost.cClientLogLevel);
  FReader := TReaderThread.Create(TShellMemoryPipe.ReadStream(FFromServer), FLog);
  FServerThread := TServerThread.Create(FHost, @FExitCode);
end;

function TLspServerHostTests.StopServer(ATimeoutMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  Result := True;
  if FServerThread = nil then
  begin
    Exit;
  end;
  // Erst abbauen, wenn kein Aufbau mehr läuft (wie Shell.Composition.PackageJump.Tests).
  mStarted := TThread.GetTickCount64;
  while not IndexIdle and (TThread.GetTickCount64 - mStarted < cIndexWaitMs) do
  begin
    TThread.Sleep(50);
  end;
  mStarted := TThread.GetTickCount64;
  while not FServerThread.Finished and (TThread.GetTickCount64 - mStarted < ATimeoutMs) do
  begin
    TThread.Sleep(20);
  end;
  Result := FServerThread.Finished;
  // Ende der Eingabe, falls Run noch läuft; dann auf den Thread warten.
  FToServer.Close;
  FServerThread.WaitFor;
  FreeAndNil(FServerThread);
  FreeAndNil(FHost);
  // Der Logger hält die Senke und sie den Transport.
  FLogger := nil;
  FServerSink := nil;
  TLspServerHost.ReleaseProcessState;
  FFromServer.Close;
  FReader.WaitFor;
  FreeAndNil(FReader);
  FreeAndNil(FClientOutput);
  FToServer := nil;
  FFromServer := nil;
  FreeAndNil(FLog);
end;

function TLspServerHostTests.IndexIdle: Boolean;
begin
  Result := (FHost = nil) or (FHost.Root = nil) or ((FHost.Root.Parts.Core.Workspaces.IndexLoading < 0) and
    not FHost.Root.Parts.Core.Workspaces.ProjectIndexPending);
end;

procedure TLspServerHostTests.SendText(const AJson: string);
var
  mBody, mBytes: TBytes;
begin
  mBody := TEncoding.UTF8.GetBytes(AJson);
  mBytes := TEncoding.ASCII.GetBytes(Format('Content-Length: %d'#13#10#13#10, [Length(mBody)])) + mBody;
  FClientOutput.WriteBuffer(mBytes[0], Length(mBytes));
end;

procedure TLspServerHostTests.Request(const AId, AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  if AParams = nil then
  begin
    mText := 'null';
  end
  else
  begin
    try
      mText := AParams.ToJSON;
    finally
      AParams.Free;
    end;
  end;
  SendText(Format('{"jsonrpc":"2.0","id":%s,"method":"%s","params":%s}', [AId, AMethod, mText]));
end;

procedure TLspServerHostTests.Notify(const AMethod: string; AParams: TJSONValue);
var
  mText: string;
begin
  try
    mText := AParams.ToJSON;
  finally
    AParams.Free;
  end;
  SendText(Format('{"jsonrpc":"2.0","method":"%s","params":%s}', [AMethod, mText]));
end;

function TLspServerHostTests.WaitResponse(const AId: string; ATimeoutMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if (mMessage.GetValue('method') = nil) and (mMessage.GetValue('id') <> nil) and
        (mMessage.GetValue('id').ToJSON = AId) then
      begin
        Exit(mMessage);
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > ATimeoutMs;
  Result := nil;
end;

function TLspServerHostTests.Call(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
begin
  Request(AId, AMethod, AParams);
  Result := WaitResponse(AId);
  Assert.IsNotNull(Result, 'Antwort auf ' + AMethod + ' (id ' + AId + ')');
end;

function TLspServerHostTests.InitializeParams(const AClientName: string): TJSONObject;
var
  mCapabilities: string;
begin
  // Wie die IDE: rootUri "file:///", Hover und Doku nur als Klartext.
  mCapabilities := '{"textDocument":{"hover":{"contentFormat":["plaintext"]},"completion":{"completionItem":' +
    '{"snippetSupport":false,"documentationFormat":["plaintext"]}},"signatureHelp":{"signatureInformation":' +
    '{"documentationFormat":["plaintext"]}},"documentSymbol":{"hierarchicalDocumentSymbolSupport":true}}}';
  if AClientName <> 'RAD Studio' then
  begin
    mCapabilities := '{}';
  end;
  Result := Parse(Format('{"processId":0,"rootUri":"file:///","clientInfo":{"name":"%s"},' +
    '"initializationOptions":{"serverType":"controller","agentCount":2,"returnDccFlags":true,' +
    '"returnHoverModel":true,"storeProjectSettings":false},"capabilities":%s}', [AClientName, mCapabilities]));
end;

function TLspServerHostTests.GenericParams(const ACapabilities, AOptions: string): TJSONObject;
begin
  Result := Parse(Format('{"processId":0,"rootUri":"file:///","clientInfo":{"name":"Testclient"},' +
    '"initializationOptions":%s,"capabilities":%s}', [AOptions, ACapabilities]));
end;

function TLspServerHostTests.WaitIndexed: Boolean;
var
  mStarted: UInt64;
  mRegistry: TShellWorkspaceRegistry;
  mCount: Integer;
begin
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  mStarted := TThread.GetTickCount64;
  repeat
    System.TMonitor.Enter(mRegistry.Lock);
    try
      mCount := mRegistry.Items.Count;
    finally
      System.TMonitor.Exit(mRegistry.Lock);
    end;
    if (mCount > 0) and IndexIdle then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > cIndexWaitMs;
  Result := False;
end;

function TLspServerHostTests.LogHas(const AMethod: string): Boolean;
var
  mItem: string;
  mMessage: TJSONObject;
begin
  Result := False;
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Exit(True);
      end;
    finally
      mMessage.Free;
    end;
  end;
end;

function TLspServerHostTests.Settings: TJSONObject;
var
  mFiles, mBrowsing: TJSONArray;
  mInner: TJSONObject;
begin
  // Synthetisch nach dem gemessenen Format (Delphi 13): Pfade der Bibliothek im Studio-Ordner, ein Suchpfad des
  // Projekts, Defines, Namespaces, Aliase.
  mInner := TJSONObject.Create;
  mInner.AddPair('project', TDocumentUris.FromPath(FMainFile));
  mInner.AddPair('dllname', 'dcc32370.dll');
  mInner.AddPair('dccOptions', '-$O- --no-config -Q -TX.exe -AWinTypes=Winapi.Windows;WinProcs=Winapi.Windows ' +
    '-DDEBUG;DEMO -E.\out -I"c:\programme\embarcadero\studio\37.0\lib\Win32\release" -NU.\out\dcu ' +
    '-NSWinapi;System.Win;System; -U"c:\programme\embarcadero\studio\37.0\lib\Win32\release";.\extra -LU');
  mFiles := TJSONArray.Create;
  mFiles.AddElement(TJSONObject.Create.AddPair('name', 'uDemo').AddPair('file', TDocumentUris.FromPath(FUnitFile)));
  mInner.AddPair('projectFiles', mFiles);
  mInner.AddPair('includeDCUsInUsesCompletion', TJSONBool.Create(True));
  mInner.AddPair('enableKeyWordCompletion', TJSONBool.Create(True));
  mBrowsing := TJSONArray.Create;
  mBrowsing.Add('file:///c%3A/programme/embarcadero/studio/37.0/source/rtl/sys');
  mInner.AddPair('browsingPaths', mBrowsing);
  mInner.AddPair('CommonAppData', 'file:///C%3A/Benutzer/Test/AppData/Roaming/Embarcadero/BDS/37.0/');
  Result := TJSONObject.Create(TJSONPair.Create('settings', mInner));
end;

function TLspServerHostTests.UnitUri: string;
begin
  Result := TDocumentUris.FromPath(FUnitFile);
end;

function TLspServerHostTests.DocumentParams(const APosition: string): TJSONObject;
begin
  Result := Parse(Format('{"textDocument":{"uri":"%s"},"position":%s}', [UnitUri, APosition]));
end;

procedure TLspServerHostTests.OpenUnit(const AText: string);
var
  mDocument: TJSONObject;
begin
  mDocument := TJSONObject.Create;
  mDocument.AddPair('uri', UnitUri);
  mDocument.AddPair('languageId', 'pascal');
  mDocument.AddPair('version', TJSONNumber.Create(1));
  mDocument.AddPair('text', AText);
  Notify('textDocument/didOpen', TJSONObject.Create(TJSONPair.Create('textDocument', mDocument)));
end;

procedure TLspServerHostTests.ChangeUnit(const AText: string; AVersion: Integer);
var
  mParams: TJSONObject;
  mChanges: TJSONArray;
begin
  // Wie die IDE: der ganze Text ohne range.
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create.AddPair('uri', UnitUri).AddPair('version',
    TJSONNumber.Create(AVersion)));
  mChanges := TJSONArray.Create;
  mChanges.AddElement(TJSONObject.Create.AddPair('text', AText));
  mParams.AddPair('contentChanges', mChanges);
  Notify('textDocument/didChange', mParams);
end;

/// <summary>Eintrag mit label ALabel aus den items von AResponse; nil ohne.</summary>
function ItemNamed(AResponse: TJSONObject; const ALabel: string): TJSONObject;
var
  mItems: TJSONArray;
  mItem: TJSONValue;
begin
  Result := nil;
  if not AResponse.TryGetValue<TJSONArray>('result.items', mItems) then
  begin
    Exit;
  end;
  for mItem in mItems do
  begin
    if (mItem is TJSONObject) and (TJSONObject(mItem).GetValue<string>('label', '') = ALabel) then
    begin
      Exit(TJSONObject(mItem));
    end;
  end;
end;

procedure TLspServerHostTests.ReplayRadStudioSession;
var
  mResponse, mItem, mResolve: TJSONObject;
  mStarted: UInt64;
  mSymbols, mChildren, mItems: TJSONArray;
  mValue: TJSONValue;
  mId, mCount, mWidth: Integer;
  mText, mContents: string;
begin
  WriteProject;
  StartServer;
  mResponse := Call('33554434', 'initialize', InitializeParams('RAD Studio'));
  try
    // Capabilities wie DelphiLSP, aber nur, was der Server kann.
    Assert.AreEqual(1, mResponse.GetValue<Integer>('result.capabilities.textDocumentSync'), 'ganzer Text');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.documentSymbolProvider'), 'documentSymbol');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.completionProvider.resolveProvider'), 'resolve');
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.implementationProvider'),
      'implementation über definition');
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'keine dpcc-Eigenmethoden');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Notify('workspace/didChangeConfiguration', Settings);
  Notify('workspace/didChangeConfiguration', Settings);
  // Strukturansicht: Abschnitte, Klasse mit Feld und Methoden, Rümpfe im implementation-Teil.
  mResponse := Call('67108867', 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":"%s"}}',
    [UnitUri])));
  try
    mSymbols := mResponse.GetValue('result') as TJSONArray;
    Assert.AreEqual(2, mSymbols.Count, 'interface und implementation');
    Assert.AreEqual('interface', mSymbols.Items[0].GetValue<string>('name'));
    Assert.AreEqual('section', mSymbols.Items[0].GetValue<string>('detail'));
    mChildren := mSymbols.Items[0].GetValue<TJSONArray>('children');
    Assert.AreEqual('TDemo', mChildren.Items[0].GetValue<string>('name'));
    Assert.AreEqual(5, mChildren.Items[0].GetValue<Integer>('kind'));
    Assert.AreEqual('FWert: Integer', mChildren.Items[0].GetValue<string>('children[0].name'));
    Assert.AreEqual('Doppelt(const A: Integer): Integer', mChildren.Items[0].GetValue<string>('children[1].name'));
    Assert.AreEqual('declaration', mChildren.Items[0].GetValue<string>('children[1].detail'));
    Assert.AreEqual('TDemo.Doppelt(const A: Integer): Integer',
      mSymbols.Items[1].GetValue<string>('children[0].name'));
    Assert.AreEqual('implementation', mSymbols.Items[1].GetValue<string>('children[0].detail'));
  finally
    mResponse.Free;
  end;
  // Projektdaten der IDE sind angekommen: Projekt mit Delphi-Version und Symbolen der Befehlszeile.
  mStarted := TThread.GetTickCount64;
  while not FHost.Root.Parts.Core.Workspaces.HasProject(ChangeFileExt(FMainFile, '.dproj')) and
    not FHost.Root.Parts.Ide.Project.ActiveProject.EndsWith('DemoProj.dproj', True) and
    (TThread.GetTickCount64 - mStarted < 5000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(SameText(FHost.Root.Parts.Ide.Project.ActiveProject, ChangeFileExt(FMainFile, '.dproj')),
    'Projektkontext aus didChangeConfiguration');
  // Vervollständigung nach "D." im Format der IDE; der Index braucht einen Moment.
  ChangeUnit(Format(cUnit, ['  D.'#10]), 2);
  mResponse := nil;
  mId := -2147483640;
  mStarted := TThread.GetTickCount64;
  repeat
    FreeAndNil(mResponse);
    mResponse := Call(IntToStr(mId), 'textDocument/completion',
      DocumentParams(Format('{"line":%d,"character":4}', [cInsertLine])));
    mItem := ItemNamed(mResponse, 'Doppelt');
    Inc(mId);
    if mItem = nil then
    begin
      TThread.Sleep(200);
    end;
  until (mItem <> nil) or (TThread.GetTickCount64 - mStarted > cIndexWaitMs);
  try
    Assert.IsNotNull(mItem, 'Doppelt in der Liste');
    Assert.AreEqual(2, mResponse.GetValue<Integer>('result.kibitzkind'), 'kibitzkind nach D.');
    Assert.AreEqual('(const A: Integer): Integer;', mItem.GetValue<string>('detail'), 'detail wie DelphiLSP');
    Assert.AreEqual(Int64($35), mItem.GetValue<Int64>('DCC_Flags'), 'Funktion');
    Assert.IsNull(mItem.GetValue('data'), 'kein data');
    mItems := mResponse.GetValue<TJSONArray>('result.items');
    mCount := 0;
    for mValue in mItems do
    begin
      if not StartsStr('k', mValue.GetValue<string>('sortText', '')) then
      begin
        Inc(mCount);
      end;
    end;
    mWidth := Length(IntToHex(mCount - 1, 1));
    Assert.AreEqual(StringOfChar('0', mWidth), mItems.Items[0].GetValue<string>('sortText'),
      'sortText hexadezimal, Breite nach der Anzahl');
    Assert.AreEqual(IntToHex(mCount - 1, mWidth), mItems.Items[mCount - 1].GetValue<string>('sortText'),
      'letzte Nummer');
    mItem := ItemNamed(mResponse, 'FWert');
    Assert.IsNotNull(mItem, 'FWert in der Liste');
    Assert.AreEqual(': Integer;', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($13), mItem.GetValue<Int64>('DCC_Flags'), 'Feld');
    mItem := ItemNamed(mResponse, 'Leeren');
    Assert.AreEqual(';', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($34), mItem.GetValue<Int64>('DCC_Flags'), 'Prozedur');
    // resolve wie die IDE: kind als Zeichenkette, ohne data.
    mText := Format('{"label":"Doppelt","kind":"2","detail":"%s","DCC_Flags":53,"sortText":"%s",' +
      '"insertTextFormat":"1"}', [ItemNamed(mResponse, 'Doppelt').GetValue<string>('detail'),
      ItemNamed(mResponse, 'Doppelt').GetValue<string>('sortText')]);
  finally
    mResponse.Free;
  end;
  mResolve := Call('2147483000', 'completionItem/resolve', Parse(mText));
  try
    Assert.AreEqual('Doppelt', mResolve.GetValue<string>('result.label'), 'resolve beantwortet');
    Assert.AreEqual(2, mResolve.GetValue<Integer>('result.kind'), 'kind als Zahl');
    Assert.AreEqual('(const A: Integer): Integer;', mResolve.GetValue<string>('result.detail'));
    Assert.AreEqual(Int64($35), mResolve.GetValue<Int64>('result.DCC_Flags'), 'DCC_Flags wie in der Liste');
    Assert.IsNull(mResolve.FindValue('result.documentation'), 'ohne documentation wie DelphiLSP');
  finally
    mResolve.Free;
  end;
  // Bezeichnerliste ohne Eingabe wie DelphiLSP: die eigene Unit als kind 17 mit laufender Nummer, hinten die
  // Schlüsselwörter passend zur Stelle (hier einer Anweisung) mit k000 …
  ChangeUnit(Format(cUnit, ['  '#10]), 3);
  mResponse := Call('9', 'textDocument/completion', DocumentParams(Format('{"line":%d,"character":2}',
    [cInsertLine])));
  try
    Assert.AreEqual(7, mResponse.GetValue<Integer>('result.kibitzkind'), 'Bezeichner ohne Punkt');
    Assert.IsNotNull(ItemNamed(mResponse, 'D'), 'lokale Variable: ' + mResponse.ToJSON);
    mItem := ItemNamed(mResponse, 'uDemo');
    Assert.IsNotNull(mItem, 'eigene Unit in der Liste');
    Assert.AreEqual(17, mItem.GetValue<Integer>('kind'), 'Unit');
    Assert.AreEqual(';', mItem.GetValue<string>('detail'));
    Assert.AreEqual(Int64($4026), mItem.GetValue<Int64>('DCC_Flags'));
    Assert.IsFalse(StartsStr('k', mItem.GetValue<string>('sortText')), 'laufende Nummer');
    mItem := ItemNamed(mResponse, 'begin');
    Assert.IsNotNull(mItem, 'Schlüsselwort auch ohne Eingabe');
    Assert.AreEqual(14, mItem.GetValue<Integer>('kind'));
    Assert.IsTrue(StartsStr('k', mItem.GetValue<string>('sortText')), 'Schlüsselwörter hinten');
    Assert.IsNull(ItemNamed(mResponse, 'program'), 'nur zur Stelle passende');
    // Wie DelphiLSP auch procedure und function (anonyme Methoden), am Anfang einer Anweisung goto und asm; die
    // Direktiven der Routinen nicht.
    Assert.IsNotNull(ItemNamed(mResponse, 'function'), 'anonyme Methode');
    Assert.IsNotNull(ItemNamed(mResponse, 'goto'), 'Anfang einer Anweisung');
    Assert.IsNotNull(ItemNamed(mResponse, 'asm'), 'Anfang einer Anweisung');
    Assert.IsNull(ItemNamed(mResponse, 'overload'), 'keine Direktive in einer Anweisung');
  finally
    mResponse.Free;
  end;
  // Parameterhilfe: documentation in Signatur und Parameter, Parameter einzeln mit Typ.
  ChangeUnit(Format(cUnit, ['  D.Doppelt('#10]), 4);
  mResponse := Call('536870922', 'textDocument/signatureHelp',
    DocumentParams(Format('{"line":%d,"character":12}', [cInsertLine])));
  try
    Assert.AreEqual('function TDemo.Doppelt(const A: Integer): Integer',
      mResponse.GetValue<string>('result.signatures[0].label'), 'label mit Klasse, ohne ";" und Direktiven');
    Assert.AreEqual('html', mResponse.GetValue<string>('result.signatures[0].documentation.kind'));
    // Wörtlich \r\n und \" wie DelphiLSP (doppelt maskiert).
    Assert.IsTrue(StartsStr('<html>\r\n<head>\r\n<META http-equiv=\"Content-Type\"',
      mResponse.GetValue<string>('result.signatures[0].documentation.value')), 'Gerüst doppelt maskiert');
    Assert.AreEqual('const A: Integer', mResponse.GetValue<string>('result.signatures[0].parameters[0].label'));
    Assert.AreEqual('xml', mResponse.GetValue<string>('result.signatures[0].parameters[0].documentation.kind'));
  finally
    mResponse.Free;
  end;
  // Hover als HTML-Gerüst in einem String, Sprung zur Implementierung bzw. Deklaration.
  mResponse := Call('5', 'textDocument/hover', DocumentParams(Format('{"line":%d,"character":5}', [cInsertLine])));
  try
    Assert.IsTrue(mResponse.FindValue('result.contents') is TJSONString, 'contents als String: ' + mResponse.ToJSON);
    mContents := mResponse.GetValue<string>('result.contents');
    Assert.IsTrue(StartsStr('<html>'#13#10'<head>'#13#10'<META http-equiv="Content-Type" content="text/html">',
      mContents), 'HTML mit CRLF: ' + mContents);
    Assert.IsTrue(ContainsStr(mContents, '<div class="maincaption">function TDemo.Doppelt(const A: Integer): ' +
      'Integer'#13#10#9#9#9#9#9'-'#13#10#9#9'<a class="codelink" href="helpinsight:/filelink:'),
      'Kopfzeile mit Klasse und Verweis: ' + mContents);
    Assert.IsTrue(ContainsText(mContents, '">uDemo.pas ('), 'Verweis mit Dateiname');
    Assert.IsTrue(ContainsStr(mContents, '<DT><I>A</I></DT>'#13#10'<DD>Integer</DD>'#13#10'<DD></DD>'#13#10),
      'Parameter auch ohne Doku');
    Assert.IsTrue(EndsStr('</div>'#13#10'</body>'#13#10'</html>'#13#10, mContents), 'Ende des Gerüsts');
    Assert.IsNull(mResponse.FindValue('result.range'), 'ohne range');
    Assert.IsNull(mResponse.FindValue('result.dpcc'), 'ohne dpcc-Teile');
  finally
    mResponse.Free;
  end;
  mResponse := Call('6', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.IsTrue(mResponse.GetValue('result') is TJSONObject, 'ein Location-Objekt: ' + mResponse.ToJSON);
    Assert.AreEqual(16, mResponse.GetValue<Integer>('result.range.start.line'), 'Rumpf von TDemo.Doppelt');
    Assert.AreEqual(UnitUri, mResponse.GetValue<string>('result.uri'), 'URI wie von der IDE geöffnet');
  finally
    mResponse.Free;
  end;
  mResponse := Call('7', 'textDocument/declaration', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.AreEqual(8, mResponse.GetValue<Integer>('result.range.start.line'), 'Deklaration in der Klasse');
  finally
    mResponse.Free;
  end;
  mResponse := Call('8', 'textDocument/implementation', DocumentParams(Format('{"line":%d,"character":5}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'implementation beantwortet: ' + mResponse.ToJSON);
    Assert.AreEqual(16, mResponse.GetValue<Integer>('result.range.start.line'), 'dasselbe Ziel wie definition');
  finally
    mResponse.Free;
  end;
  mResponse := Call('11', 'shutdown', nil);
  mResponse.Free;
  mResponse := Call('12', 'exit', nil);
  try
    Assert.IsTrue(mResponse.GetValue('result') is TJSONNull, 'exit mit id beantwortet');
  finally
    mResponse.Free;
  end;
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode, 'Exit-Code nach shutdown');
end;

procedure TLspServerHostTests.IdsAndUnknownMethods;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('-2147483648', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mResponse := Call('2147483647', 'dpccprobe/unknownRequest', DocumentParams('{"line":0,"character":0}'));
  try
    Assert.AreEqual(-32601, mResponse.GetValue<Integer>('error.code'), 'nicht unterstützt');
    Assert.AreEqual('2147483647', mResponse.GetValue('id').ToJSON, 'große id unverändert');
  finally
    mResponse.Free;
  end;
  mResponse := Call('-7', 'textDocument/references', DocumentParams('{"line":0,"character":0}'));
  try
    Assert.AreEqual(-32601, mResponse.GetValue<Integer>('error.code'));
    Assert.AreEqual('-7', mResponse.GetValue('id').ToJSON, 'negative id unverändert');
  finally
    mResponse.Free;
  end;
  // Unbekannte Benachrichtigung: still verworfen, der Server antwortet weiter.
  Notify('dpccprobe/unknown', TJSONObject.Create);
  mResponse := Call('8', 'shutdown', nil);
  mResponse.Free;
  mResponse := Call('9', 'exit', nil);
  mResponse.Free;
  Assert.IsTrue(StopServer(10000), 'Run endet');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.StandardClientKeepsLsp;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('Testclient'));
  try
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.capabilities.documentSymbolProvider'), 'documentSymbol dazu');
    // E1: Profil Generic; experimental.dpcc nur mit Opt-in, positionEncoding ausdrücklich.
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'kein experimental.dpcc ohne Opt-in');
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsTrue(FHost.Dialect.Profile = TClientProfile.Generic, 'Profil Generic');
    Assert.IsFalse(FHost.Dialect.Active, 'kein Dialekt');
    Assert.IsFalse(FHost.Root.Parts.Ide.Project.SeparateInstallations, 'fremder Client: Vorgabe der Wurzel');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  mResponse := Call('2', 'textDocument/hover', DocumentParams('{"line":8,"character":15}'));
  try
    // Ohne Angabe zum Format Klartext als MarkupContent (F4: Vorgabe des LSP), ohne Zusatz dpcc (F1).
    Assert.IsTrue((mResponse.GetValue('result') is TJSONNull) or (mResponse.GetValue<string>('result.contents.kind',
      '') = 'plaintext'), 'MarkupContent als Klartext: ' + mResponse.ToJSON);
    Assert.IsNull(mResponse.FindValue('result.dpcc'), 'ohne Opt-in kein Zusatz dpcc');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.GenericClientGetsOnlyWhatItReports;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', GenericParams('{}', '{}'));
  try
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsNull(mResponse.FindValue('result.capabilities.experimental'), 'kein experimental.dpcc');
    Assert.IsTrue(FHost.Dialect.Profile = TClientProfile.Generic, 'Profil im Dialekt');
    Assert.IsTrue(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.Profile = TClientProfile.Generic,
      'Profil im Lebenszyklus');
    Assert.IsFalse(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.ProgressAllowed, 'kein Fortschritt');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['  Unbekannt;'#10]));
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  mResponse := Call('2', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":4}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'leere Antwort, kein Fehler');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  // Alles, was der Server vor der Antwort auf shutdown schrieb, steht im Protokoll.
  Assert.IsFalse(LogHas('window/workDoneProgress/create'), 'kein create');
  Assert.IsFalse(LogHas('$/progress'), 'kein $/progress');
  Assert.IsFalse(LogHas('dpcc/noTarget'), 'kein dpcc/noTarget');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.GenericClientWithOptIn;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', GenericParams('{"window":{"workDoneProgress":true}}',
    '{"dpccExtensions":true}'));
  try
    Assert.AreEqual('utf-16', mResponse.GetValue<string>('result.capabilities.positionEncoding'), 'positionEncoding');
    Assert.IsNotNull(mResponse.FindValue('result.capabilities.experimental.dpcc'), 'experimental.dpcc mit Opt-in');
    Assert.IsTrue(FHost.Root.Parts.Protocol.Lifecycle.ClientCaps.Profile = TClientProfile.Generic, 'Profil');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['  Unbekannt;'#10]));
  // Der Arbeitsbereich entsteht aus der geöffneten Datei; sein Index meldet den Fortschritt.
  mStarted := TThread.GetTickCount64;
  while not LogHas('window/workDoneProgress/create') and (TThread.GetTickCount64 - mStarted < 20000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(LogHas('window/workDoneProgress/create'), 'create mit window.workDoneProgress');
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  mResponse := Call('2', 'textDocument/definition', DocumentParams(Format('{"line":%d,"character":4}',
    [cInsertLine])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'leere Antwort, kein Fehler');
  finally
    mResponse.Free;
  end;
  // Der Grund kommt im Thread der Anfrage vor ihrer Antwort.
  Assert.IsTrue(LogHas('dpcc/noTarget'), 'dpcc/noTarget mit Opt-in');
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PluginClientGetsServerMessages;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
  mItem: string;
  mSeen: Boolean;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams(TLspServerHost.cPluginClientName));
  try
    Assert.IsFalse(FHost.Dialect.Active, 'kein Dialekt');
    Assert.IsTrue(FHost.Root.Parts.Ide.Project.SeparateInstallations, 'Installationen getrennt wie im Plugin');
    Assert.IsNotNull(mResponse.FindValue('result.capabilities.experimental.dpcc'), 'Capabilities des Servers');
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  // Der Arbeitsbereich entsteht aus der geöffneten Datei; der Index meldet seinen Fortschritt an den Client.
  mSeen := False;
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mSeen := mSeen or ContainsText(mItem, '"method"');
    end;
    if not mSeen then
    begin
      TThread.Sleep(20);
    end;
  until mSeen or (TThread.GetTickCount64 - mStarted > 20000);
  Assert.IsTrue(mSeen, 'Nachricht des Servers beim Client');
  Assert.AreEqual(0, FHost.Dialect.Dropped, 'nichts verworfen');
  mResponse := Call('2', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

function TLspServerHostTests.ClientLogOf(AParams: TJSONObject; out AOpen: Boolean): string;
var
  mResponse, mMessage: TJSONObject;
  mItem: string;
begin
  StartServer;
  FLogger.Warning('zu früh');
  mResponse := Call('1', 'initialize', AParams);
  mResponse.Free;
  AOpen := FHost.ClientLogOpen;
  FLogger.Info('nur Datei');
  FLogger.Warning('Warnung zu ' + TLogMarks.Name('uDemo'));
  FLogger.Error('Fehler');
  // Die Senke schreibt im Thread des Aufrufers: Alles steht vor der Antwort auf shutdown beim Client.
  mResponse := Call('2', 'shutdown', nil);
  mResponse.Free;
  Result := '';
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = 'window/logMessage' then
      begin
        Result := Result + Format('%d:%s;', [mMessage.GetValue<Integer>('params.type'),
          mMessage.GetValue<string>('params.message')]);
      end;
    finally
      mMessage.Free;
    end;
  end;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.ClientLogForOtherClients;
var
  mSeen: string;
  mOpen: Boolean;
begin
  mSeen := ClientLogOf(GenericParams('{}', '{}'), mOpen);
  Assert.IsTrue(mOpen, 'Senke offen nach initialize');
  Assert.IsTrue(ContainsStr(mSeen, '2:Warnung zu uDemo;'), 'Warnung als type 2 ohne Kennzeichen: ' + mSeen);
  Assert.IsTrue(ContainsStr(mSeen, '1:Fehler;'), 'Fehler als type 1: ' + mSeen);
  Assert.IsFalse(ContainsStr(mSeen, 'nur Datei'), 'Info bleibt in der Datei: ' + mSeen);
  Assert.IsFalse(ContainsStr(mSeen, 'zu früh'), 'nichts von vor initialize: ' + mSeen);
end;

procedure TLspServerHostTests.NoClientLogForPlugin;
var
  mSeen: string;
  mOpen: Boolean;
begin
  mSeen := ClientLogOf(InitializeParams(TLspServerHost.cPluginClientName), mOpen);
  Assert.IsFalse(mOpen, 'Senke bleibt zu');
  Assert.AreEqual('', mSeen, 'kein window/logMessage an das Plugin');
end;

procedure TLspServerHostTests.NoClientLogForRadStudio;
var
  mSeen: string;
  mOpen: Boolean;
begin
  mSeen := ClientLogOf(InitializeParams('RAD Studio'), mOpen);
  Assert.IsFalse(mOpen, 'Senke bleibt zu');
  Assert.AreEqual('', mSeen, 'kein window/logMessage an RAD Studio');
end;

procedure TLspServerHostTests.InheritedCallAsPlainText;
const
  cInherited =
    'unit uDemo;'#10 +                                                  // 0
    ''#10 +                                                             // 1
    'interface'#10 +                                                    // 2
    ''#10 +                                                             // 3
    'type'#10 +                                                         // 4
    '  TBasis = class'#10 +                                             // 5
    '  public'#10 +                                                     // 6
    '    procedure Mache(A: Integer; const B: string); virtual;'#10 +   // 7
    '  end;'#10 +                                                       // 8
    '  TKind = class(TBasis)'#10 +                                      // 9
    '  public'#10 +                                                     // 10
    '    procedure Mache(A: Integer; const B: string); override;'#10 +  // 11
    '  end;'#10 +                                                       // 12
    ''#10 +                                                             // 13
    'implementation'#10 +                                               // 14
    ''#10 +                                                             // 15
    'procedure TBasis.Mache(A: Integer; const B: string);'#10 +         // 16
    'begin'#10 +                                                        // 17
    'end;'#10 +                                                         // 18
    ''#10 +                                                             // 19
    'procedure TKind.Mache(A: Integer; const B: string);'#10 +          // 20
    'begin'#10 +                                                        // 21
    '  inherited Ma'#10 +                                               // 22
    'end;'#10 +                                                         // 23
    ''#10 +                                                             // 24
    'end.'#10;
var
  mResponse, mItem: TJSONObject;
  mStarted: UInt64;
  mId: Integer;
begin
  WriteProject;
  TFile.WriteAllText(FUnitFile, cInherited, TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(cInherited);
  Notify('workspace/didChangeConfiguration', Settings);
  mResponse := nil;
  mId := 10;
  mStarted := TThread.GetTickCount64;
  repeat
    FreeAndNil(mResponse);
    mResponse := Call(IntToStr(mId), 'textDocument/completion', DocumentParams('{"line":22,"character":14}'));
    mItem := ItemNamed(mResponse, 'Mache(A, B)');
    Inc(mId);
    if mItem = nil then
    begin
      TThread.Sleep(200);
    end;
  until (mItem <> nil) or (TThread.GetTickCount64 - mStarted > cIndexWaitMs);
  try
    Assert.IsNotNull(mItem, 'Mache(A, B) in der Liste: ' + mResponse.ToJSON);
    // Ohne ";" dahinter setzt der Kern ihn mit ein.
    Assert.AreEqual('Mache(A, B);', mItem.GetValue<string>('insertText'), 'Aufruf mit den eigenen Argumenten');
    Assert.IsNull(mItem.GetValue('textEdit'), 'ohne textEdit');
    Assert.IsNull(mItem.GetValue('additionalTextEdits'), 'ohne Zusatzänderung');
    Assert.AreEqual(2, mItem.GetValue<Integer>('kind'), 'Methode');
    Assert.AreEqual('TBasis', mItem.GetValue<string>('detail'), 'Klasse des Vorfahren');
  finally
    mResponse.Free;
  end;
  mResponse := Call('3', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
end;

procedure TLspServerHostTests.ClosedInputEndsServer;
var
  mResponse: TJSONObject;
  mStarted: UInt64;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  // Die IDE beendet hart: Die Eingabe endet ohne shutdown und exit.
  mStarted := TThread.GetTickCount64;
  FToServer.Close;
  while not FServerThread.Finished and (TThread.GetTickCount64 - mStarted < 15000) do
  begin
    TThread.Sleep(20);
  end;
  Assert.IsTrue(FServerThread.Finished, 'Run endet beim Ende der Eingabe');
  Assert.AreEqual(1, FExitCode, 'ohne shutdown Exit-Code 1');
end;

procedure TLspServerHostTests.ExitNotificationEndsServer;
var
  mResponse: TJSONObject;
begin
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  mResponse := Call('2', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

const
  cShowMessageCaps = '{"window":{"showMessage":{"messageActionItem":{"additionalPropertiesSupport":true}}}}';

function TLspServerHostTests.ProjectFolder: string;
begin
  Result := TPath.Combine(FFolder, 'Projekt');
end;

procedure TLspServerHostTests.WriteProjects(const ANames: array of string; AWithUnit: Boolean;
  const ADpccJson: string);
var
  mIndex: Integer;
  mText: string;
begin
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(FMainFile, cDpr, TEncoding.UTF8);
  for mIndex := 0 to High(ANames) do
  begin
    mText := StringReplace(cDproj, '4F60}', Format('4F6%d}', [mIndex]), []);
    if not AWithUnit then
    begin
      mText := StringReplace(mText, '        <DCCReference Include="uDemo.pas"/>'#13#10, '', []);
    end;
    TFile.WriteAllText(TPath.Combine(ProjectFolder, ANames[mIndex] + '.dproj'), mText, TEncoding.UTF8);
  end;
  if ADpccJson <> '' then
  begin
    TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), ADpccJson, TEncoding.UTF8);
  end;
end;

function TLspServerHostTests.FolderParams(const AClientName, ACapabilities, AOptions: string): TJSONObject;
var
  mUri: string;
begin
  mUri := TDocumentUris.FromPath(ProjectFolder);
  Result := Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":[{"uri":"%s","name":"Projekt"}],' +
    '"clientInfo":{"name":"%s"},"initializationOptions":%s,"capabilities":%s}', [mUri, mUri, AClientName, AOptions,
    ACapabilities]));
end;

function TLspServerHostTests.WaitProject(const ARoot, AExpected: string; AWaitMs: Cardinal): string;
var
  mStarted: UInt64;
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
begin
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  mStarted := TThread.GetTickCount64;
  repeat
    Result := '?';
    System.TMonitor.Enter(mRegistry.Lock);
    try
      for mWorkspace in mRegistry.Items do
      begin
        if SameText(ExcludeTrailingPathDelimiter(mWorkspace.Root), ExcludeTrailingPathDelimiter(ARoot)) then
        begin
          Result := ExtractFileName(mWorkspace.State.ProjectFileName);
        end;
      end;
    finally
      System.TMonitor.Exit(mRegistry.Lock);
    end;
    if SameText(Result, AExpected) and IndexIdle then
    begin
      Exit;
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
end;

function TLspServerHostTests.WaitServerMessage(const AMethod: string; AWaitMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Exit(mMessage);
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := nil;
end;

function TLspServerHostTests.ClientLogText: string;
var
  mItem: string;
  mMessage: TJSONObject;
begin
  Result := '';
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = 'window/logMessage' then
      begin
        Result := Result + mMessage.GetValue<string>('params.message') + #10;
      end;
    finally
      mMessage.Free;
    end;
  end;
end;

function TLspServerHostTests.ServerLogText: string;
begin
  Result := string.Join(#10, (FServerSink as TLspLogCapture).Lines.Snapshot);
end;

procedure TLspServerHostTests.FinishSession;
var
  mResponse: TJSONObject;
begin
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.SingleDprojBecomesProject;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die einzige .dproj');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.IsFalse(ContainsText(ClientLogText, 'Projektdateien'), 'keine Warnung: ' + ClientLogText);
  FinishSession;
end;

procedure TLspServerHostTests.FolderWithoutDprojWorks;
var
  mResponse: TJSONObject;
begin
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  Assert.AreEqual('', WaitProject(ProjectFolder, ''), 'ohne Projekt');
  mResponse := Call('2', 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":"%s"}}', [UnitUri])));
  try
    Assert.IsNull(mResponse.FindValue('error'), 'Antwort ohne Fehler: ' + mResponse.ToJSON);
    Assert.IsTrue(ContainsText(mResponse.ToJSON, 'TDemo'), 'Symbole der Unit: ' + mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  FinishSession;
end;

procedure TLspServerHostTests.DelphiVersionFromInitializationOptions;
var
  mResponse: TJSONObject;
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
  mConfigured, mUsed: string;
begin
  WriteProject;
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'),
    '{"delphiVersion": "11", "index": {"exclude": ["**"]}}', TEncoding.ASCII);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}',
    '{"settings":{"dpcc":{"delphiVersion":"12"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Projekt');
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  mConfigured := '';
  mUsed := '';
  System.TMonitor.Enter(mRegistry.Lock);
  try
    for mWorkspace in mRegistry.Items do
    begin
      mConfigured := mWorkspace.Configuration.Settings.DelphiVersion;
      mUsed := mWorkspace.State.DelphiVersion;
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
  Assert.AreEqual('23.0', mConfigured, 'Editor "12" als BDS 23.0; "11" aus dpcc.json wirkt nicht');
  if TDelphiVersions.IsInstalled('23.0', TDelphiInstallation.Versions) then
  begin
    Assert.AreEqual('23.0', mUsed, 'Delphi 12 installiert: wird verwendet');
  end;
  FinishSession;
end;

procedure TLspServerHostTests.FolderDerivedFromOpenedFile;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  ForceDirectories(TPath.Combine(ProjectFolder, 'Quellen'));
  // Das Feld bekommt am Ende wieder seinen Wert aus Setup: Ein längerer Text bliebe sonst als Leck gezählt.
  FUnitFile := TPath.Combine(TPath.Combine(ProjectFolder, 'Quellen'), 'uDemo.pas');
  try
    TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
    StartServer;
    mResponse := Call('1', 'initialize', GenericParams('{}', '{}'));
    mResponse.Free;
    Notify('initialized', TJSONObject.Create);
    OpenUnit(Format(cUnit, ['']));
    Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'),
      'Ordner mit der .dproj über der Datei');
    Assert.AreEqual('?', WaitProject(TPath.Combine(ProjectFolder, 'Quellen'), '?', 0),
      'kein Arbeitsbereich darunter');
    FinishSession;
  finally
    FUnitFile := TPath.Combine(TPath.Combine(FFolder, 'Projekt'), 'uDemo.pas');
  end;
end;

procedure TLspServerHostTests.SeveralDprojWarnGenericClient;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste nach dem Alphabet');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'ohne window.showMessage keine Rückfrage');
  Assert.IsTrue(ContainsText(ClientLogText, '2 Projektdateien') and ContainsText(ClientLogText, 'DemoProj.dproj') and
    ContainsText(ClientLogText, '"projectFile"'), 'Warnung beim Client: ' + ClientLogText);
  FinishSession;
end;

procedure TLspServerHostTests.ProjectFromDpccJson;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, '{"project": "ZweitProj.dproj", "index": {"exclude": ["**"]}}');
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), '"project" aus dpcc.json');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  FinishSession;
end;

procedure TLspServerHostTests.ProjectFileFromEditorSettings;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['DemoProj', 'DrittProj', 'ZweitProj'], True,
    '{"project": "DemoProj.dproj", "index": {"exclude": ["**"]}}');
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps,
    '{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'),
    '"projectFile" vor "project" aus dpcc.json');
  // Absoluter Pfad über didChangeConfiguration (Abschnitt dpcc): wirkt sofort.
  Notify('workspace/didChangeConfiguration', TJSONObject.Create(TJSONPair.Create('settings',
    TJSONObject.Create(TJSONPair.Create('dpcc', TJSONObject.Create.AddPair('projectFile',
    TPath.Combine(ProjectFolder, 'DrittProj.dproj')))))));
  Assert.AreEqual('DrittProj.dproj', WaitProject(ProjectFolder, 'DrittProj.dproj'), 'nach didChangeConfiguration');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.IsTrue(ContainsText(ServerLogText, 'Projekt aus projectFile'), 'Info-Zeile: ' + ServerLogText);
  FinishSession;
end;

procedure TLspServerHostTests.MissingProjectFileFallsBack;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, '{"project": "ZweitProj.dproj", "index": {"exclude": ["**"]}}');
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}',
    '{"settings":{"dpcc":{"projectFile":"Fehlt.dproj"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'weiter mit "project"');
  Assert.IsTrue(ContainsText(ClientLogText, 'projectFile nicht gefunden') and ContainsText(ClientLogText,
    'Fehlt.dproj'), 'Warnung beim Client: ' + ClientLogText);
  FinishSession;
end;

procedure TLspServerHostTests.ProjectFileIgnoredInSettingsJson;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  ForceDirectories(TPath.Combine(TPath.Combine(FFolder, 'AppData'), 'dpcc'));
  TFile.WriteAllText(TPath.Combine(TPath.Combine(TPath.Combine(FFolder, 'AppData'), 'dpcc'), 'settings.json'),
    '{"projectFile": "ZweitProj.dproj"}', TEncoding.ASCII);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'settings.json wirkt nicht');
  mLog := ServerLogText;
  Assert.IsTrue(ContainsText(mLog, 'nur aus den Einstellungen des Editors') or
    ContainsText(mLog, 'only applies from the editor settings'), 'Meldung zu settings.json: ' + mLog);
  FinishSession;
end;

procedure TLspServerHostTests.SeveralDprojAskGenericClient;
var
  mResponse, mQuestion: TJSONObject;
  mId: string;
  mSelection: TArray<string>;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mQuestion := WaitServerMessage('window/showMessageRequest', 30000);
  Assert.IsNotNull(mQuestion, 'Rückfrage');
  try
    mId := mQuestion.GetValue<string>('id');
    Assert.AreEqual(3, mQuestion.GetValue<Integer>('params.type'), 'Info');
    Assert.AreEqual(2, mQuestion.GetValue<TJSONArray>('params.actions').Count, 'je .dproj eine Antwort');
    Assert.AreEqual('DemoProj.dproj', mQuestion.GetValue<string>('params.actions[0].title'));
    Assert.AreEqual('ZweitProj.dproj', mQuestion.GetValue<string>('params.actions[1].title'));
  finally
    mQuestion.Free;
  end;
  // Der Server wartet nicht: Bis zur Antwort gilt die erste.
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  Assert.IsFalse(ContainsText(ClientLogText, 'Projektdateien'), 'keine Warnung neben der Rückfrage: ' + ClientLogText);
  SendText(Format('{"jsonrpc":"2.0","id":"%s","result":{"title":"ZweitProj.dproj"}}', [mId]));
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'nach der Antwort');
  FinishSession;
  mSelection := TDirectory.GetFiles(TPath.Combine(FFolder, 'Cache'), 'projektauswahl.json',
    TSearchOption.soAllDirectories);
  Assert.AreEqual(1, Integer(Length(mSelection)), 'gemerkt im Cache-Ordner des Tests');
  Assert.IsTrue(ContainsText(TFile.ReadAllText(mSelection[0]), 'ZweitProj.dproj'), 'die gewählte Datei');
  // Neuer Start: die gemerkte Antwort, ohne Rückfrage.
  FExitCode := -2;
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'gemerkt über den Neustart');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine neue Rückfrage');
  FinishSession;
end;

procedure TLspServerHostTests.DerivedFolderSeveralDprojWarns;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], False, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', GenericParams('{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste nach dem Alphabet');
  Assert.IsTrue(ContainsText(ClientLogText, '2 Projektdateien'), 'Warnung beim Client: ' + ClientLogText);
  Assert.IsTrue(ContainsText(ServerLogText, 'die Suchkette des Arbeitsbereichs'), 'Weg im Protokoll');
  FinishSession;
end;

procedure TLspServerHostTests.SeveralDprojPluginUnchanged;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams(TLspServerHost.cPluginClientName, cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste wie bisher');
  mLog := ServerLogText;
  Assert.IsTrue(ContainsText(mLog, '("project" in dpcc.json wählt eine andere)'), 'Info-Zeile wie bisher: ' + mLog);
  Assert.IsFalse(ContainsText(mLog, 'Rückfrage'), 'keine Rückfrage im Protokoll');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an das Plugin');
  FinishSession;
end;

procedure TLspServerHostTests.SeveralDprojRadStudioUnchanged;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], False, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste wie bisher');
  mLog := ServerLogText;
  Assert.IsTrue(ContainsText(mLog, 'keine enthält die Datei, die erste'), 'Info-Zeile wie bisher: ' + mLog);
  Assert.IsFalse(ContainsText(mLog, 'Rückfrage'), 'keine Rückfrage im Protokoll');
  Assert.IsFalse(ContainsText(mLog, 'Suchkette'), 'Ableitung wie bisher');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an RAD Studio');
  FinishSession;
end;

const
  /// <summary>E3.2/E3.3: Unit mit "uses %s", einer Variablen vom Typ %s und der Zeile %s (Zeile 13; "  W." für die
  /// Vervollständigung an Spalte 4).</summary>
  cUsingUnit =
    'unit uDemo;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'uses'#10 +
    '  %s;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'procedure Starte;'#10 +
    'var'#10 +
    '  W: %s;'#10 +
    'begin'#10 +
    '%s'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  cUsingPosition = '{"line":13,"character":4}';
  /// <summary>E3.2: Unit im Unterordner Teile, eine Methode nur mit dem Symbol DPCCTEST.</summary>
  cTeilUnit =
    'unit uTeil;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'type'#10 +
    '  TTeil = class'#10 +
    '  public'#10 +
    '    procedure Schraube;'#10 +
    '{$IFDEF DPCCTEST}'#10 +
    '    procedure NurMitSymbol;'#10 +
    '{$ENDIF}'#10 +
    '  end;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'procedure TTeil.Schraube;'#10 +
    'begin'#10 +
    'end;'#10 +
    ''#10 +
    '{$IFDEF DPCCTEST}'#10 +
    'procedure TTeil.NurMitSymbol;'#10 +
    'begin'#10 +
    'end;'#10 +
    '{$ENDIF}'#10 +
    ''#10 +
    'end.';
  /// <summary>E3.3: Unit des nachgebauten Quellordners (rtlSourcePath).</summary>
  cWerkzeugUnit =
    'unit Werkzeuge;'#10 +
    ''#10 +
    'interface'#10 +
    ''#10 +
    'type'#10 +
    '  TWerkzeug = class'#10 +
    '  public'#10 +
    '    procedure Hammer;'#10 +
    '  end;'#10 +
    ''#10 +
    'implementation'#10 +
    ''#10 +
    'procedure TWerkzeug.Hammer;'#10 +
    'begin'#10 +
    'end;'#10 +
    ''#10 +
    'end.';
  /// <summary>E3.2: Beschreibung, die mit .dproj, im Plugin und in RAD Studio nichts verschieben darf.</summary>
  cDescriptionNoLibrary = '{"searchPaths": ["Teile"], "defines": ["DPCCTEST"], "namespaces": ["Fremd"], ' +
    '"index": {"exclude": ["**"]}}';

/// <summary>Steht ein Eintrag AName (label gleich oder mit Klammer dahinter) in der Antwort einer Vervollständigung
/// (CompletionList oder Liste)?</summary>
function HasItem(AResponse: TJSONObject; const AName: string): Boolean;
var
  mValue, mItem: TJSONValue;
  mLabel: string;
begin
  Result := False;
  if AResponse = nil then
  begin
    Exit;
  end;
  mValue := AResponse.FindValue('result.items');
  if not (mValue is TJSONArray) then
  begin
    mValue := AResponse.FindValue('result');
  end;
  if not (mValue is TJSONArray) then
  begin
    Exit;
  end;
  for mItem in TJSONArray(mValue) do
  begin
    mLabel := mItem.GetValue<string>('label', '');
    if SameText(mLabel, AName) or StartsText(AName + '(', mLabel) then
    begin
      Exit(True);
    end;
  end;
end;

procedure TLspServerHostTests.WriteDescribedFolder(const ADpccJson: string);
var
  mParts: string;
begin
  mParts := TPath.Combine(ProjectFolder, 'Teile');
  ForceDirectories(mParts);
  TFile.WriteAllText(TPath.Combine(mParts, 'uTeil.pas'), cTeilUnit, TEncoding.UTF8);
  TFile.WriteAllText(FUnitFile, Format(cUsingUnit, ['uTeil', 'TTeil', '  W := nil;']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), ADpccJson, TEncoding.ASCII);
end;

function TLspServerHostTests.CompletionWith(const APosition, AName: string): TJSONObject;
var
  mId: Integer;
  mStarted: UInt64;
begin
  Result := nil;
  mId := 100;
  mStarted := TThread.GetTickCount64;
  repeat
    FreeAndNil(Result);
    Result := Call(IntToStr(mId), 'textDocument/completion', DocumentParams(APosition));
    Inc(mId);
    if HasItem(Result, AName) then
    begin
      Exit;
    end;
    TThread.Sleep(200);
  until TThread.GetTickCount64 - mStarted > cIndexWaitMs;
end;

function TLspServerHostTests.MessageCount(const AMethod: string): Integer;
var
  mItem: string;
  mMessage: TJSONObject;
begin
  Result := 0;
  for mItem in FLog.Snapshot do
  begin
    mMessage := Parse(mItem);
    try
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Inc(Result);
      end;
    finally
      mMessage.Free;
    end;
  end;
end;

function TLspServerHostTests.WaitServerLog(const AText: string; AWaitMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    if ContainsText(ServerLogText, AText) then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := False;
end;

function TLspServerHostTests.ProjectDefines: string;
var
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
  mInfo: TProjectInfo;
begin
  Result := '?';
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    for mWorkspace in mRegistry.Items do
    begin
      if mWorkspace.State.Project(mInfo) then
      begin
        Result := string.Join('|', mInfo.Defines);
      end;
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
end;

function TLspServerHostTests.ServerLogCount(const AText: string): Integer;
var
  mLine: string;
begin
  Result := 0;
  for mLine in (FServerSink as TLspLogCapture).Lines.Snapshot do
  begin
    if ContainsText(mLine, AText) then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TLspServerHostTests.DescribedFolderCompletesProjectUnits;
var
  mResponse: TJSONObject;
begin
  // Ohne Installation: kein Einlesen der RTL, und die Unit im Suchpfad ist die einzige Quelle für TTeil.
  TDelphiInstallation.Hidden := True;
  WriteDescribedFolder('{"searchPaths": ["Teile"]}');
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUsingUnit, ['uTeil', 'TTeil', '  W.']));
  mResponse := CompletionWith(cUsingPosition, 'Schraube');
  try
    Assert.IsTrue(HasItem(mResponse, 'Schraube'), 'Methode aus der Unit im Suchpfad: ' + mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  Assert.AreEqual('', ProjectDefines, 'ohne "defines" keine Symbole (auch kein DEBUG)');
  Assert.IsTrue(WaitServerLog('ohne .dproj, Projekt aus dpcc.json', 5000), 'Info-Zeile: ' + ServerLogText);
  FinishSession;
end;

procedure TLspServerHostTests.DeclaringUnitsOverStream;
var
  mResponse: TJSONObject;
  mUnits: TJSONArray;
  mStarted: UInt64;
  mId, mIndex, mTeil, mEigen: Integer;
begin
  TDelphiInstallation.Hidden := True;
  WriteDescribedFolder('{"searchPaths": ["Teile"]}');
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'uEigen.pas'), 'unit uEigen;'#10'interface'#10'type'#10 +
    '  TTeil = record'#10'  end;'#10'implementation'#10'end.'#10, TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{"dpccExtensions":true}'));
  try
    Assert.IsNotNull(mResponse.FindValue('result.capabilities.experimental.dpcc'), 'Opt-in: ' + mResponse.ToJSON);
    Assert.IsFalse(ContainsText(mResponse.ToJSON, '"dpcc/declaringUnits"'), 'nicht für fremde Clients: ' +
      mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUsingUnit, ['uTeil', 'TTeil', '  W := nil;']));
  mResponse := nil;
  mId := 100;
  mStarted := TThread.GetTickCount64;
  try
    repeat
      FreeAndNil(mResponse);
      mResponse := Call(IntToStr(mId), 'dpcc/declaringUnits',
        Parse(Format('{"textDocument":{"uri":"%s"},"name":"tteil"}', [UnitUri])));
      Inc(mId);
      Assert.IsNotNull(mResponse.FindValue('result.units'), mResponse.ToJSON);
      mUnits := mResponse.GetValue<TJSONArray>('result.units');
      mTeil := -1;
      mEigen := -1;
      for mIndex := 0 to mUnits.Count - 1 do
      begin
        if SameText(mUnits.Items[mIndex].GetValue<string>('unit'), 'uTeil') then
        begin
          mTeil := mIndex;
        end
        else if SameText(mUnits.Items[mIndex].GetValue<string>('unit'), 'uEigen') then
        begin
          mEigen := mIndex;
        end;
      end;
      if (mTeil >= 0) and (mEigen >= 0) and not mResponse.GetValue<Boolean>('result.indexing') then
      begin
        Break;
      end;
      TThread.Sleep(200);
    until TThread.GetTickCount64 - mStarted > cIndexWaitMs;
    Assert.IsTrue(mTeil >= 0, 'uTeil aus dem Suchpfad: ' + mResponse.ToJSON);
    Assert.AreEqual('searchPath', mUnits.Items[mTeil].GetValue<string>('origin'), 'Herkunft uTeil');
    Assert.IsTrue(mEigen >= 0, 'uEigen aus dem Projektordner: ' + mResponse.ToJSON);
    Assert.AreEqual('project', mUnits.Items[mEigen].GetValue<string>('origin'), 'Herkunft uEigen');
    Assert.IsTrue(mEigen < mTeil, 'Projekt vor Suchpfad: ' + mResponse.ToJSON);
    Assert.IsTrue(mResponse.GetValue<Boolean>('result.available'), 'available');
    for mIndex := 0 to mUnits.Count - 1 do
    begin
      Assert.IsFalse(SameText(mUnits.Items[mIndex].GetValue<string>('unit'), 'uDemo'), 'eigene Unit');
    end;
  finally
    mResponse.Free;
  end;
  FinishSession;
end;

procedure TLspServerHostTests.DescribedFolderDefinesApply;
var
  mResponse: TJSONObject;
begin
  TDelphiInstallation.Hidden := True;
  WriteDescribedFolder('{"searchPaths": ["Teile"], "defines": ["DpccTest"]}');
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUsingUnit, ['uTeil', 'TTeil', '  W.']));
  mResponse := CompletionWith(cUsingPosition, 'NurMitSymbol');
  try
    Assert.IsTrue(HasItem(mResponse, 'NurMitSymbol'), 'Symbol aus dpcc.json wirkt: ' + mResponse.ToJSON);
    Assert.IsTrue(HasItem(mResponse, 'Schraube'), 'die übrige Methode');
  finally
    mResponse.Free;
  end;
  Assert.AreEqual('DPCCTEST', ProjectDefines, 'Symbol im Projekt, groß geschrieben');
  FinishSession;
end;

procedure TLspServerHostTests.DescriptionIgnoredWithDproj;
var
  mResponse: TJSONObject;
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
  mInfo: TProjectInfo;
  mFound: Boolean;
begin
  WriteProject;
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), cDescriptionNoLibrary, TEncoding.ASCII);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die .dproj gilt');
  mFound := False;
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    for mWorkspace in mRegistry.Items do
    begin
      mFound := mWorkspace.State.Project(mInfo);
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
  Assert.IsTrue(mFound, 'Projekt geladen');
  Assert.IsFalse(ContainsText(string.Join(';', mInfo.SearchPaths), 'Teile'), 'kein Suchpfad aus dpcc.json: ' +
    string.Join(';', mInfo.SearchPaths));
  Assert.IsTrue(IndexText('DPCCTEST', mInfo.Defines) < 0, 'kein Symbol aus dpcc.json');
  Assert.IsTrue(IndexText('Fremd', mInfo.Namespaces) < 0, 'kein Namespace aus dpcc.json');
  Assert.IsTrue(WaitServerLog('wirken nur ohne .dproj', 5000), 'Protokoll nennt es: ' + ServerLogText);
  Assert.IsFalse(ContainsText(ServerLogText, 'ohne .dproj, Projekt aus'), 'keine Beschreibung geladen');
  FinishSession;
end;

procedure TLspServerHostTests.DescribedFolderPluginUnchanged;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), cDescriptionNoLibrary, TEncoding.ASCII);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams(TLspServerHost.cPluginClientName, '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.IsTrue(WaitServerLog('gilt nur für andere Editoren als Delphi', 30000), 'Info-Zeile: ' + ServerLogText);
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  Assert.AreEqual('', WaitProject(ProjectFolder, ''), 'ohne Projekt wie bisher');
  mLog := ServerLogText;
  Assert.IsFalse(ContainsText(mLog, 'ohne .dproj, Projekt aus'), 'keine Beschreibung geladen');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an das Plugin');
  FinishSession;
end;

procedure TLspServerHostTests.DescribedFolderRadStudioUnchanged;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  TFile.WriteAllText(FUnitFile, Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(ProjectFolder, 'dpcc.json'), cDescriptionNoLibrary, TEncoding.ASCII);
  StartServer;
  // Mit Arbeitsbereichsordner: Ohne ihn hinge die Ableitung an .dproj-Dateien über dem Temp-Ordner des Tests.
  mResponse := Call('1', 'initialize', FolderParams('RAD Studio', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.IsTrue(WaitServerLog('gilt nur für andere Editoren als Delphi', 30000), 'Info-Zeile: ' + ServerLogText);
  Assert.IsTrue(WaitIndexed, 'Arbeitsbereich mit fertigem Index');
  Assert.AreEqual('', WaitProject(ProjectFolder, ''), 'ohne Projekt wie bisher');
  mLog := ServerLogText;
  Assert.IsFalse(ContainsText(mLog, 'ohne .dproj, Projekt aus'), 'keine Beschreibung geladen');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an RAD Studio');
  FinishSession;
end;

procedure TLspServerHostTests.NoInstallationOneMessage;
var
  mResponse, mMessage: TJSONObject;
  mSecond, mUri, mSecondUri: string;
  mLoads: Integer;
  mStarted: UInt64;
begin
  TDelphiInstallation.Hidden := True;
  WriteProject;
  mSecond := TPath.Combine(FFolder, 'Zweit');
  ForceDirectories(mSecond);
  TFile.WriteAllText(TPath.Combine(mSecond, 'uDemo.pas'), Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mSecond, 'DemoProj.dpr'), cDpr, TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mSecond, 'ZweitProj.dproj'), StringReplace(cDproj, '4F60}', '4F61}', []),
    TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(mSecond, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  StartServer;
  mUri := TDocumentUris.FromPath(ProjectFolder);
  mSecondUri := TDocumentUris.FromPath(mSecond);
  mResponse := Call('1', 'initialize', Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":[' +
    '{"uri":"%s","name":"Projekt"},{"uri":"%s","name":"Zweit"}],"clientInfo":{"name":"Testclient"},' +
    '"initializationOptions":{},"capabilities":{}}', [mUri, mUri, mSecondUri])));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'erster Ordner');
  Assert.AreEqual('ZweitProj.dproj', WaitProject(mSecond, 'ZweitProj.dproj'), 'zweiter Ordner');
  // Neue Einstellungen des Editors laden beide Ordner noch einmal.
  mLoads := ServerLogCount('kein Delphi installiert');
  Notify('workspace/didChangeConfiguration', Parse('{"settings":{"dpcc":{"language":"de"}}}'));
  mStarted := TThread.GetTickCount64;
  while (ServerLogCount('kein Delphi installiert') < mLoads + 2) and
    (TThread.GetTickCount64 - mStarted < cIndexWaitMs) do
  begin
    TThread.Sleep(50);
  end;
  Assert.IsTrue(ServerLogCount('kein Delphi installiert') >= 4, 'vier Ladevorgänge: ' + ServerLogText);
  mMessage := WaitServerMessage('window/showMessage', 10000);
  Assert.IsNotNull(mMessage, 'Meldung');
  try
    Assert.AreEqual(2, mMessage.GetValue<Integer>('params.type'), 'Warnung');
    Assert.IsTrue(ContainsText(mMessage.GetValue<string>('params.message'), 'Delphi') and
      ContainsText(mMessage.GetValue<string>('params.message'), '"rtlSourcePath"'), mMessage.ToJSON);
  finally
    mMessage.Free;
  end;
  // Nach der Antwort auf shutdown steht alles, was der Server davor schrieb, im Protokoll.
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(1, MessageCount('window/showMessage'), 'genau eine Meldung je Sitzung');
  Assert.IsTrue(ContainsText(ServerLogText, 'Meldung an den Client: keine Delphi-Installation'), 'im Protokoll');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.NoInstallationPluginUnchanged;
var
  mResponse: TJSONObject;
begin
  TDelphiInstallation.Hidden := True;
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams(TLspServerHost.cPluginClientName, cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Projekt');
  Assert.IsTrue(WaitServerLog('kein Delphi installiert', 10000), 'Info-Zeile wie bisher: ' + ServerLogText);
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('window/showMessage'), 'keine Meldung');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an das Plugin');
  Assert.IsFalse(ContainsText(ServerLogText, 'Meldung an den Client'), 'nicht gesendet');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.NoInstallationRadStudioUnchanged;
var
  mResponse: TJSONObject;
begin
  TDelphiInstallation.Hidden := True;
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', InitializeParams('RAD Studio'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Projekt');
  Assert.IsTrue(WaitServerLog('kein Delphi installiert', 10000), 'Info-Zeile wie bisher: ' + ServerLogText);
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('window/showMessage'), 'keine Meldung');
  Assert.IsFalse(ContainsText(ServerLogText, 'Meldung an den Client'), 'nicht einmal gesendet');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.RtlSourcePathStandsInForInstallation;
var
  mResponse: TJSONObject;
  mSource, mToolFile: string;
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
  mLibrary: Boolean;
  mRoots: string;
begin
  TDelphiInstallation.Hidden := True;
  mSource := TPath.Combine(TPath.Combine(FFolder, 'Rtl'), 'source');
  mToolFile := TPath.Combine(TPath.Combine(TPath.Combine(mSource, 'rtl'), 'common'), 'Werkzeuge.pas');
  ForceDirectories(ExtractFileDir(mToolFile));
  TFile.WriteAllText(mToolFile, cWerkzeugUnit, TEncoding.UTF8);
  WriteProjects(['DemoProj'], True, '');
  TFile.WriteAllText(FUnitFile, Format(cUsingUnit, ['Werkzeuge', 'TWerkzeug', '  W := nil;']), TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}',
    Format('{"settings":{"dpcc":{"rtlSourcePath":"%s"}}}', [StringReplace(mSource, '\', '\\', [rfReplaceAll])])));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUsingUnit, ['Werkzeuge', 'TWerkzeug', '  W.']));
  mResponse := CompletionWith(cUsingPosition, 'Hammer');
  try
    Assert.IsTrue(HasItem(mResponse, 'Hammer'), 'Methode aus dem Quellordner: ' + mResponse.ToJSON);
  finally
    mResponse.Free;
  end;
  mLibrary := False;
  mRoots := '';
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    mLibrary := mLibrary or mRegistry.IsLibrarySource(mToolFile);
    for mWorkspace in mRegistry.Items do
    begin
      mRoots := mRoots + mWorkspace.State.BdsRoot + ';';
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
  Assert.IsTrue(mLibrary, 'als Bibliothek markiert');
  Assert.IsTrue(ContainsText(mRoots, mSource), 'steht für den Installationsordner: ' + mRoots);
  Assert.IsTrue(ContainsText(ServerLogText, 'gelten die Quellen aus rtlSourcePath als Bibliothek'), ServerLogText);
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('window/showMessage'), 'mit Quellordner keine Meldung');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

const
  /// <summary>E3.5: Client mit workspace/configuration und dynamischer Anmeldung von didChangeConfiguration.
  /// </summary>
  cPullCaps = '{"workspace":{"configuration":true,"didChangeConfiguration":{"dynamicRegistration":true}}}';

function TLspServerHostTests.WaitNthServerMessage(const AMethod: string; ANumber: Integer;
  AWaitMs: Cardinal): TJSONObject;
var
  mStarted: UInt64;
  mItem: string;
  mMessage: TJSONObject;
  mCount: Integer;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    mCount := 0;
    for mItem in FLog.Snapshot do
    begin
      mMessage := Parse(mItem);
      if mMessage.GetValue<string>('method', '') = AMethod then
      begin
        Inc(mCount);
        if mCount = ANumber then
        begin
          Exit(mMessage);
        end;
      end;
      mMessage.Free;
    end;
    TThread.Sleep(20);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := nil;
end;

function TLspServerHostTests.PullRequest(ANumber: Integer; out ACount: Integer): string;
var
  mRequest: TJSONObject;
begin
  mRequest := WaitNthServerMessage('workspace/configuration', ANumber, 30000);
  Assert.IsNotNull(mRequest, Format('Anfrage workspace/configuration Nr. %d', [ANumber]));
  try
    Result := mRequest.GetValue<string>('id');
    ACount := mRequest.GetValue<TJSONArray>('params.items').Count;
  finally
    mRequest.Free;
  end;
end;

procedure TLspServerHostTests.AnswerRequest(const AId, AMember: string);
begin
  SendText(Format('{"jsonrpc":"2.0","id":"%s",%s}', [AId, AMember]));
end;

function TLspServerHostTests.AnswerPull(ANumber: Integer; const AMember: string): Integer;
begin
  AnswerRequest(PullRequest(ANumber, Result), AMember);
end;

function TLspServerHostTests.WriteSecondFolder(const ANames: array of string): string;
var
  mIndex: Integer;
begin
  Result := TPath.Combine(FFolder, 'Zweit');
  ForceDirectories(Result);
  TFile.WriteAllText(TPath.Combine(Result, 'uDemo.pas'), Format(cUnit, ['']), TEncoding.UTF8);
  TFile.WriteAllText(TPath.Combine(Result, 'DemoProj.dpr'), cDpr, TEncoding.UTF8);
  for mIndex := 0 to High(ANames) do
  begin
    TFile.WriteAllText(TPath.Combine(Result, ANames[mIndex] + '.dproj'),
      StringReplace(cDproj, '4F60}', Format('4F7%d}', [mIndex]), []), TEncoding.UTF8);
  end;
  TFile.WriteAllText(TPath.Combine(Result, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
end;

function TLspServerHostTests.TwoFolderParams(const AClientName, ACapabilities, AOptions,
  ASecond: string): TJSONObject;
var
  mUri, mSecondUri: string;
begin
  mUri := TDocumentUris.FromPath(ProjectFolder);
  mSecondUri := TDocumentUris.FromPath(ASecond);
  Result := Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":[{"uri":"%s","name":"Projekt"},' +
    '{"uri":"%s","name":"Zweit"}],"clientInfo":{"name":"%s"},"initializationOptions":%s,"capabilities":%s}',
    [mUri, mUri, mSecondUri, AClientName, AOptions, ACapabilities]));
end;

procedure TLspServerHostTests.PullAsksEachFolderOnce;
var
  mResponse, mRequest, mRegistration: TJSONObject;
  mSecond: string;
  mItems: TJSONArray;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], True, cNoLibrary);
  mSecond := WriteSecondFolder(['DemoProj', 'DrittProj']);
  StartServer;
  mResponse := Call('1', 'initialize', TwoFolderParams('Testclient', cPullCaps, '{}', mSecond));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mRequest := WaitServerMessage('workspace/configuration', 30000);
  Assert.IsNotNull(mRequest, 'Anfrage nach initialized');
  try
    mItems := mRequest.GetValue<TJSONArray>('params.items');
    Assert.AreEqual(2, mItems.Count, 'ein Eintrag je Ordner');
    Assert.AreEqual(TDocumentUris.FromPath(ProjectFolder), mItems.Items[0].GetValue<string>('scopeUri'), 'erster');
    Assert.AreEqual(TDocumentUris.FromPath(mSecond), mItems.Items[1].GetValue<string>('scopeUri'), 'zweiter');
    Assert.AreEqual('dpcc', mItems.Items[0].GetValue<string>('section'), 'Abschnitt');
    Assert.AreEqual('dpcc', mItems.Items[1].GetValue<string>('section'), 'Abschnitt');
  finally
    mRequest.Free;
  end;
  // Der Server wartet nicht: Bis zur Antwort gilt in beiden Ordnern die erste nach dem Alphabet.
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  Assert.AreEqual('DemoProj.dproj', WaitProject(mSecond, 'DemoProj.dproj'), 'vorerst die erste (Zweit)');
  AnswerPull(1, '"result":[{"projectFile":"ZweitProj.dproj"},{"projectFile":"DrittProj.dproj"}]');
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'Antwort des ersten Ordners');
  Assert.AreEqual('DrittProj.dproj', WaitProject(mSecond, 'DrittProj.dproj'), 'Antwort des zweiten Ordners');
  mRegistration := WaitServerMessage('client/registerCapability', 5000);
  Assert.IsNotNull(mRegistration, 'didChangeConfiguration angemeldet');
  try
    Assert.AreEqual('workspace/didChangeConfiguration',
      mRegistration.GetValue<string>('params.registrations[0].method'), 'Methode');
    Assert.AreEqual('dpcc', mRegistration.GetValue<string>('params.registrations[0].registerOptions.section'),
      'Abschnitt');
  finally
    mRegistration.Free;
  end;
  // Nach der Antwort auf shutdown steht alles, was der Server davor schrieb, im Protokoll.
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(1, MessageCount('workspace/configuration'), 'genau eine Anfrage');
  Assert.AreEqual(1, MessageCount('client/registerCapability'), 'eine Anmeldung');
  Assert.IsTrue(ContainsText(ServerLogText, 'aus workspace/configuration übernommen'), ServerLogText);
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullAgainAfterEmptyChange;
var
  mResponse: TJSONObject;
  mLoads: Integer;
  mStarted: UInt64;
begin
  WriteProjects(['DemoProj', 'DrittProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cPullCaps,
    '{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'initializationOptions');
  // null-Werte und leere Objekte: keine Einstellung des Ordners.
  Assert.AreEqual(1, AnswerPull(1, '"result":[{"projectFile":null,"index":{}}]'), 'ein Eintrag');
  Assert.IsTrue(WaitServerLog('unverändert (workspace/configuration)', 10000), ServerLogText);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'weiter initializationOptions');
  // Pull-Modell: ohne Inhalt neu fragen, die Editor-Ebene bleibt.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  AnswerPull(2, '"result":[{"projectFile":"DrittProj.dproj"}]');
  Assert.AreEqual('DrittProj.dproj', WaitProject(ProjectFolder, 'DrittProj.dproj'), 'Antwort des Ordners');
  // Dieselbe Antwort noch einmal: nichts neu zu rechnen.
  mLoads := ServerLogCount('Regeleinstellungen');
  Notify('workspace/didChangeConfiguration', TJSONObject.Create);
  AnswerPull(3, '"result":[{"projectFile":"DrittProj.dproj"}]');
  mStarted := TThread.GetTickCount64;
  while (ServerLogCount('unverändert (workspace/configuration)') < 2) and
    (TThread.GetTickCount64 - mStarted < 10000) do
  begin
    TThread.Sleep(50);
  end;
  Assert.AreEqual(2, ServerLogCount('unverändert (workspace/configuration)'), ServerLogText);
  Assert.AreEqual('DrittProj.dproj', WaitProject(ProjectFolder, 'DrittProj.dproj'), 'bleibt');
  Assert.AreEqual(mLoads, ServerLogCount('Regeleinstellungen'), 'keine neue Berechnung: ' + ServerLogText);
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(3, MessageCount('workspace/configuration'), 'je Anlass eine Anfrage');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.NoPullWithoutCapability;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['DemoProj', 'DrittProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient',
    '{"workspace":{"didChangeConfiguration":{"dynamicRegistration":true}}}',
    '{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'initializationOptions');
  Notify('workspace/didChangeConfiguration', Parse('{"settings":{"dpcc":{"projectFile":"DrittProj.dproj"}}}'));
  Assert.AreEqual('DrittProj.dproj', WaitProject(ProjectFolder, 'DrittProj.dproj'), 'Push mit Inhalt');
  // Wie bisher: ohne Inhalt ist die Editor-Ebene leer, es gilt die erste nach dem Alphabet.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Push ohne Inhalt');
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('workspace/configuration'), 'keine Anfrage');
  Assert.IsFalse(LogHas('client/registerCapability'), 'keine Anmeldung');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullFailuresFallBack;
var
  mResponse: TJSONObject;
  mSecond, mId: string;
  mCount: Integer;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  mSecond := WriteSecondFolder(['DemoProj']);
  StartServer;
  mResponse := Call('1', 'initialize', TwoFolderParams('Testclient', cPullCaps,
    '{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}', mSecond));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'initializationOptions');
  // Fehlerantwort (Methode unbekannt).
  Assert.AreEqual(2, AnswerPull(1, '"error":{"code":-32601,"message":"Unhandled method workspace/configuration"}'),
    'zwei Ordner');
  Assert.IsTrue(WaitServerLog('workspace/configuration ohne Antwort', 10000), ServerLogText);
  // null statt einer Liste.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  AnswerPull(2, '"result":null');
  Assert.IsTrue(WaitServerLog('Antwort ohne Liste', 10000), ServerLogText);
  // Falsche Anzahl: ganz verworfen.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  AnswerPull(3, '"result":[{"projectFile":"DemoProj.dproj"}]');
  Assert.IsTrue(WaitServerLog('1 Einträge statt 2', 10000), ServerLogText);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'weiter initializationOptions');
  // Antwort nach dem Entfernen eines Ordners: gilt nur für den verbliebenen.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  mId := PullRequest(4, mCount);
  Notify('workspace/didChangeWorkspaceFolders', Parse(Format('{"event":{"added":[],"removed":[{"uri":"%s",' +
    '"name":"Zweit"}]}}', [TDocumentUris.FromPath(mSecond)])));
  Assert.IsTrue(WaitServerLog('Arbeitsbereich entfernt', 10000), ServerLogText);
  AnswerRequest(mId, '"result":[{"projectFile":"DemoProj.dproj"},{"projectFile":"DemoProj.dproj"}]');
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'verbliebener Ordner');
  Assert.IsTrue(WaitServerLog('gilt nicht mehr', 10000), ServerLogText);
  // Keine Antwort: Die letzte Anfrage bleibt offen, das Ende kommt trotzdem.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  PullRequest(5, mCount);
  Assert.AreEqual(1, mCount, 'nur noch ein Ordner');
  Assert.IsFalse(LogHas('window/showMessage'), 'keine Meldung an den Benutzer');
  Assert.IsFalse(ContainsText(ClientLogText, 'workspace/configuration'), 'nur Info-Zeilen: ' + ClientLogText);
  FinishSession;
end;

procedure TLspServerHostTests.PullPluginUnchanged;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams(TLspServerHost.cPluginClientName, cPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Projekt');
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('workspace/configuration'), 'keine Anfrage');
  Assert.IsFalse(LogHas('client/registerCapability'), 'keine Anmeldung');
  Assert.IsFalse(ContainsText(ServerLogText, 'workspace/configuration'), 'nichts im Protokoll');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullRadStudioUnchanged;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  // Mit Arbeitsbereichsordner: Ohne ihn hinge die Ableitung an .dproj-Dateien über dem Temp-Ordner des Tests.
  mResponse := Call('1', 'initialize', FolderParams('RAD Studio', cPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'Projekt');
  Notify('workspace/didChangeConfiguration', Parse('{"settings":{}}'));
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.IsFalse(LogHas('workspace/configuration'), 'keine Anfrage');
  Assert.IsFalse(LogHas('client/registerCapability'), 'keine Anmeldung');
  Assert.IsFalse(ContainsText(ServerLogText, 'workspace/configuration'), 'nichts im Protokoll');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

const
  /// <summary>Fehler-Fix E3: eine harmlose globale Einstellung; schon eine nicht leere settings.json änderte die
  /// Reihenfolge der ersten Ladung.</summary>
  cGlobalSettings = '{"completion": {"keywords": true}}';
  /// <summary>Fehler-Fix E3: Client mit window.showMessage und workspace/configuration.</summary>
  cAskPullCaps = '{"window":{"showMessage":{"messageActionItem":{"additionalPropertiesSupport":true}}},' +
    '"workspace":{"configuration":true,"didChangeConfiguration":{"dynamicRegistration":true}}}';

function TLspServerHostTests.ServerLogLines(const AFirst, ASecond: string): TArray<string>;
var
  mLine: string;
begin
  Result := nil;
  for mLine in (FServerSink as TLspLogCapture).Lines.Snapshot do
  begin
    if ContainsText(mLine, AFirst) and ContainsText(mLine, ASecond) then
    begin
      Result := Result + [mLine];
    end;
  end;
end;

function TLspServerHostTests.WaitBuildLine(const AProject: string): Boolean;
var
  mStarted: UInt64;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    if Length(ServerLogLines('Symbolindex für', AProject)) > 0 then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > 10000;
  Result := False;
end;

procedure TLspServerHostTests.WriteGlobalSettings(const AText: string);
var
  mDir: string;
begin
  mDir := TPath.Combine(TPath.Combine(FFolder, 'AppData'), 'dpcc');
  ForceDirectories(mDir);
  TFile.WriteAllText(TPath.Combine(mDir, 'settings.json'), AText, TEncoding.ASCII);
end;

function TLspServerHostTests.WaitClientLog(const AText: string; AWaitMs: Cardinal): Boolean;
var
  mStarted: UInt64;
begin
  mStarted := TThread.GetTickCount64;
  repeat
    if ContainsText(ClientLogText, AText) then
    begin
      Exit(True);
    end;
    TThread.Sleep(50);
  until TThread.GetTickCount64 - mStarted > AWaitMs;
  Result := False;
end;

procedure TLspServerHostTests.FirstLoadUsesInitializationOptions;
var
  mResponse: TJSONObject;
  mLines: TArray<string>;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  // Wie auf jedem Rechner mit dpcc: Die globale Datei ist nicht leer.
  WriteGlobalSettings(cGlobalSettings);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps,
    '{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'projectFile');
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  mLines := ServerLogLines('Symbolindex für', '.dproj');
  Assert.IsTrue(Length(mLines) > 0, 'Index aufgebaut: ' + ServerLogText);
  Assert.IsTrue(ContainsText(mLines[0], 'ZweitProj.dproj'), 'erste Ladung mit projectFile: ' + ServerLogText);
  Assert.AreEqual(0, Integer(Length(ServerLogLines('Symbolindex für', 'DemoProj.dproj'))),
    'DemoProj.dproj nie geladen: ' + ServerLogText);
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.AreEqual(0, ServerLogCount('Projektdateien in'), 'keine Wahl unter mehreren: ' + ServerLogText);
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.FirstLoadPluginUnchanged;
var
  mResponse: TJSONObject;
  mLog: string;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], True, cNoLibrary);
  WriteGlobalSettings(cGlobalSettings);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams(TLspServerHost.cPluginClientName, cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste wie bisher');
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  mLog := ServerLogText;
  // Wie vor dem Fehler-Fix: einmal nach settings.json, einmal nach dpcc.json (gemessen vor der Reparatur).
  Assert.AreEqual(2, ServerLogCount('Regeleinstellungen'), 'Berechnungen der Einstellungen: ' + mLog);
  Assert.IsTrue(ContainsText(mLog, '("project" in dpcc.json wählt eine andere)'), 'Info-Zeile wie bisher: ' + mLog);
  Assert.IsFalse(ContainsText(mLog, 'Rückfrage'), 'keine Rückfrage im Protokoll');
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage');
  Assert.IsFalse(LogHas('window/logMessage'), 'keine Meldung an das Plugin');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullProjectFileSkipsQuestion;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cAskPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  AnswerPull(1, '"result":[{"projectFile":"ZweitProj.dproj"}]');
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'projectFile der Antwort');
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(0, MessageCount('window/showMessageRequest'), 'keine Rückfrage: ' + ServerLogText);
  Assert.IsFalse(ContainsText(ClientLogText, 'Projektdateien'), 'keine Warnung: ' + ClientLogText);
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullWithoutProjectFileAsksAfterwards;
var
  mResponse, mQuestion: TJSONObject;
  mId: string;
  mCount: Integer;
  mStarted: UInt64;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cAskPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  // Die erste Ladung läuft vor dem Pull; eine Rückfrage stünde vor der Anfrage im Protokoll.
  mId := PullRequest(1, mCount);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  Assert.AreEqual(0, MessageCount('window/showMessageRequest'), 'keine Rückfrage vor der Antwort');
  AnswerRequest(mId, '"result":[{"delphiVersion":null}]');
  mQuestion := WaitServerMessage('window/showMessageRequest', 10000);
  Assert.IsNotNull(mQuestion, 'Rückfrage nach der Antwort: ' + ServerLogText);
  mQuestion.Free;
  // Eine weitere Pull-Runde ohne projectFile fragt nicht noch einmal.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":null}'));
  AnswerPull(2, '"result":[{}]');
  mStarted := TThread.GetTickCount64;
  while (ServerLogCount('Einstellungen des Editors für') < 2) and (TThread.GetTickCount64 - mStarted < 10000) do
  begin
    TThread.Sleep(50);
  end;
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(2, ServerLogCount('Einstellungen des Editors für'), 'zwei Antworten: ' + ServerLogText);
  Assert.AreEqual(1, MessageCount('window/showMessageRequest'), 'genau eine Rückfrage');
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.PullErrorAsksAfterwards;
var
  mResponse, mQuestion: TJSONObject;
  mId: string;
  mCount: Integer;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cAskPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mId := PullRequest(1, mCount);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  Assert.AreEqual(0, MessageCount('window/showMessageRequest'), 'keine Rückfrage vor der Antwort');
  AnswerRequest(mId, '"error":{"code":-32601,"message":"Unhandled method workspace/configuration"}');
  mQuestion := WaitServerMessage('window/showMessageRequest', 10000);
  Assert.IsNotNull(mQuestion, 'Rückfrage nach der Fehlerantwort: ' + ServerLogText);
  mQuestion.Free;
  FinishSession;
end;

procedure TLspServerHostTests.PullDefersWarning;
var
  mResponse: TJSONObject;
  mId: string;
  mCount: Integer;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cPullCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mId := PullRequest(1, mCount);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  Assert.IsFalse(ContainsText(ClientLogText, 'Projektdateien'), 'keine Warnung vor der Antwort: ' + ClientLogText);
  AnswerRequest(mId, '"result":[{}]');
  Assert.IsTrue(WaitClientLog('Projektdateien', 10000), 'Warnung nach der Antwort: ' + ServerLogText);
  Assert.IsFalse(LogHas('window/showMessageRequest'), 'keine Rückfrage ohne window.showMessage');
  FinishSession;
end;

procedure TLspServerHostTests.PullNoAnswerAsksAfterDeadline;
var
  mResponse, mQuestion: TJSONObject;
  mCount, mVersion: Integer;
  mStarted, mAsked: UInt64;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cAskPullCaps, '{}'));
  mResponse.Free;
  mStarted := TThread.GetTickCount64;
  Notify('initialized', TJSONObject.Create);
  // Die Anfrage bleibt ohne Antwort.
  PullRequest(1, mCount);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  OpenUnit(Format(cUnit, ['']));
  mQuestion := WaitServerMessage('window/showMessageRequest', 500);
  try
    Assert.IsTrue(mQuestion = nil, 'keine Rückfrage vor der Frist');
  finally
    mQuestion.Free;
  end;
  // Jede Änderung ist ein Dokumentereignis; die Rückfrage kommt mit dem ersten nach der Frist.
  mVersion := 2;
  mAsked := 0;
  while (mAsked = 0) and (TThread.GetTickCount64 - mStarted < 30000) do
  begin
    ChangeUnit(Format(cUnit, ['']), mVersion);
    Inc(mVersion);
    mQuestion := WaitServerMessage('window/showMessageRequest', 300);
    if mQuestion <> nil then
    begin
      mAsked := TThread.GetTickCount64;
      mQuestion.Free;
    end;
  end;
  Assert.IsTrue(mAsked > 0, 'Rückfrage nach der Frist: ' + ServerLogText);
  Assert.IsTrue(mAsked - mStarted >= 9500, Format('nicht vor der Frist (%d ms)', [Int64(mAsked - mStarted)]));
  FinishSession;
end;

procedure TLspServerHostTests.OutdatedAnswerKeepsProjectFile;
var
  mResponse, mQuestion: TJSONObject;
  mId: string;
  mLoads: Integer;
  mLines: TArray<string>;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mQuestion := WaitServerMessage('window/showMessageRequest', 30000);
  Assert.IsNotNull(mQuestion, 'Rückfrage');
  try
    mId := mQuestion.GetValue<string>('id');
  finally
    mQuestion.Free;
  end;
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'vorerst die erste');
  // Während die Rückfrage offen ist, legt projectFile das Projekt fest.
  Notify('workspace/didChangeConfiguration', Parse('{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'projectFile');
  // Die Zeile des Aufbaus folgt dem Wechsel des Projekts; vorher gezählt, käme sie scheinbar nach der Antwort.
  Assert.IsTrue(WaitBuildLine('ZweitProj.dproj'), 'Aufbau mit projectFile: ' + ServerLogText);
  mLoads := Length(ServerLogLines('Symbolindex für', '.dproj'));
  AnswerRequest(mId, '"result":{"title":"DemoProj.dproj"}');
  Assert.IsTrue(WaitServerLog('es gilt weiter', 10000), 'Zeile zur überholten Antwort: ' + ServerLogText);
  mLines := ServerLogLines('es gilt weiter', 'projectFile');
  Assert.AreEqual(1, Integer(Length(mLines)), 'nennt projectFile: ' + ServerLogText);
  Assert.IsTrue(ContainsText(mLines[0], 'ZweitProj.dproj'), 'nennt die geltende Datei: ' + mLines[0]);
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'bleibt bei projectFile');
  mResponse := Call('99', 'shutdown', nil);
  mResponse.Free;
  Assert.AreEqual(mLoads, Integer(Length(ServerLogLines('Symbolindex für', '.dproj'))),
    'kein neuer Aufbau nach der Antwort: ' + ServerLogText);
  Notify('exit', TJSONObject.Create);
  Assert.IsTrue(StopServer(10000), 'Run endet nach exit');
  Assert.AreEqual(0, FExitCode);
end;

procedure TLspServerHostTests.OutdatedQuestionNamesCurrentProject;
var
  mResponse, mQuestion: TJSONObject;
  mId: string;
  mLines: TArray<string>;
begin
  WriteProjects(['DemoProj', 'ZweitProj'], True, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', cShowMessageCaps, '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  mQuestion := WaitServerMessage('window/showMessageRequest', 30000);
  Assert.IsNotNull(mQuestion, 'Rückfrage');
  try
    mId := mQuestion.GetValue<string>('id');
  finally
    mQuestion.Free;
  end;
  Notify('workspace/didChangeConfiguration', Parse('{"settings":{"dpcc":{"projectFile":"ZweitProj.dproj"}}}'));
  Assert.AreEqual('ZweitProj.dproj', WaitProject(ProjectFolder, 'ZweitProj.dproj'), 'projectFile');
  // Wie VS Code beim Beenden: Die offene Rückfrage endet mit einem Fehler.
  AnswerRequest(mId, '"error":{"code":-32800,"message":"Canceled"}');
  Assert.IsTrue(WaitServerLog('ohne Antwort', 10000), ServerLogText);
  mLines := ServerLogLines('ohne Antwort', 'es gilt');
  Assert.AreEqual(1, Integer(Length(mLines)), 'nennt, was gilt: ' + ServerLogText);
  Assert.IsTrue(ContainsText(mLines[0], 'ZweitProj.dproj') and ContainsText(mLines[0], 'projectFile'),
    'die geltende Datei und ihre Herkunft: ' + mLines[0]);
  Assert.AreEqual(0, Integer(Length(ServerLogLines('ohne Antwort', 'es bleibt'))),
    'nicht „es bleibt“ die erste: ' + ServerLogText);
  FinishSession;
end;

const
  /// <summary>G1/G2: Zeile des Protokolls, wenn ein gemeldeter Ordner ohne Projekt einem abgeleiteten Platz macht.
  /// </summary>
  cGivesWayLine = 'ohne Projekt; Ordner mit Projekt aus der geöffneten Datei abgeleitet';

/// <summary>Ist AActual (Ordner aus OwnerRoot) der Ordner AExpected? Ohne Rücksicht auf die Schreibweise, denn der
/// Server rechnet mit dem Pfad aus der URI.</summary>
procedure CheckOwner(const AExpected, AActual, AMessage: string);
begin
  Assert.IsTrue(SameText(ExcludeTrailingPathDelimiter(AExpected), AActual), AMessage + ': ' + AActual);
end;

function TLspServerHostTests.RootParams(const AClientName, ARoot, AOptions: string;
  AWithFolders: Boolean): TJSONObject;
var
  mUri, mFolders: string;
begin
  mUri := TDocumentUris.FromPath(ARoot);
  mFolders := 'null';
  if AWithFolders then
  begin
    mFolders := Format('[{"uri":"%s","name":"%s"}]', [mUri, ExtractFileName(ARoot)]);
  end;
  Result := Parse(Format('{"processId":0,"rootUri":"%s","workspaceFolders":%s,"clientInfo":{"name":"%s"},' +
    '"initializationOptions":%s,"capabilities":{}}', [mUri, mFolders, AClientName, AOptions]));
end;

procedure TLspServerHostTests.OpenDocument(const AFileName, AText: string);
var
  mDocument: TJSONObject;
begin
  mDocument := TJSONObject.Create;
  mDocument.AddPair('uri', TDocumentUris.FromPath(AFileName));
  mDocument.AddPair('languageId', 'pascal');
  mDocument.AddPair('version', TJSONNumber.Create(1));
  mDocument.AddPair('text', AText);
  Notify('textDocument/didOpen', TJSONObject.Create(TJSONPair.Create('textDocument', mDocument)));
end;

procedure TLspServerHostTests.CloseDocument(const AFileName: string);
begin
  Notify('textDocument/didClose', TJSONObject.Create(TJSONPair.Create('textDocument',
    TJSONObject.Create(TJSONPair.Create('uri', TDocumentUris.FromPath(AFileName))))));
end;

function TLspServerHostTests.OwnerRoot(const AId, AFileName: string): string;
var
  mResponse: TJSONObject;
  mRegistry: TShellWorkspaceRegistry;
  mWorkspace: TShellWorkspace;
begin
  mResponse := Call(AId, 'textDocument/documentSymbol', Parse(Format('{"textDocument":{"uri":"%s"}}',
    [TDocumentUris.FromPath(AFileName)])));
  mResponse.Free;
  Result := '';
  mRegistry := FHost.Root.Parts.Core.Workspaces;
  System.TMonitor.Enter(mRegistry.Lock);
  try
    mWorkspace := mRegistry.WorkspaceOf(AFileName);
    if mWorkspace <> nil then
    begin
      Result := ExcludeTrailingPathDelimiter(mWorkspace.Root);
    end;
  finally
    System.TMonitor.Exit(mRegistry.Lock);
  end;
end;

procedure TLspServerHostTests.WriteDproj(const AFileName: string; ANumber: Integer);
begin
  ForceDirectories(ExtractFileDir(AFileName));
  TFile.WriteAllText(AFileName, StringReplace(cDproj, '4F60}', Format('4F7%d}', [ANumber]), []), TEncoding.UTF8);
end;

procedure TLspServerHostTests.FolderBelowProjectGetsProject;
var
  mResponse: TJSONObject;
  mSources, mFile: string;
begin
  WriteProject;
  mSources := TPath.Combine(ProjectFolder, 'Quellen');
  ForceDirectories(mSources);
  mFile := TPath.Combine(mSources, 'uQuelle.pas');
  TFile.WriteAllText(mFile, Format(cUnit, ['']), TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('Testclient', mSources, '{}', False));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenDocument(mFile, Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'),
    'Ordner mit der .dproj über dem gemeldeten');
  CheckOwner(ProjectFolder, OwnerRoot('70', mFile), 'die Datei gehört zum Projekt');
  Assert.AreEqual('', WaitProject(mSources, '', 0), 'der gemeldete Ordner bleibt ohne Projekt');
  Assert.IsTrue(ContainsText(ServerLogText, cGivesWayLine), 'Zeile im Protokoll: ' + ServerLogText);
  FinishSession;
end;

procedure TLspServerHostTests.FolderAboveProjectGetsProject;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('Testclient', FFolder, '{}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'),
    'Projektordner unter dem gemeldeten');
  CheckOwner(ProjectFolder, OwnerRoot('70', FUnitFile), 'die Datei gehört zum Projekt');
  Assert.AreEqual('', WaitProject(FFolder, '', 0), 'der gemeldete Ordner bleibt ohne Projekt');
  Assert.IsTrue(ContainsText(ServerLogText, cGivesWayLine), 'Zeile im Protokoll: ' + ServerLogText);
  // Wie ein abgeleiteter Ordner ohne Arbeitsbereich: Mit der letzten Datei geht er wieder.
  CloseDocument(FUnitFile);
  Assert.AreEqual('?', WaitProject(ProjectFolder, '?'), 'abgeleiteter Ordner nach dem Schließen entfernt');
  Assert.AreEqual('', WaitProject(FFolder, ''), 'der gemeldete bleibt');
  FinishSession;
end;

procedure TLspServerHostTests.FolderWithProjectKeepsNestedFile;
var
  mResponse: TJSONObject;
  mInner, mFile, mText: string;
begin
  WriteProject;
  mInner := TPath.Combine(ProjectFolder, 'Innen');
  WriteDproj(TPath.Combine(mInner, 'InnenProj.dproj'), 1);
  mFile := TPath.Combine(mInner, 'uInnen.pas');
  mText := StringReplace(Format(cUnit, ['']), 'unit uDemo;', 'unit uInnen;', []);
  TFile.WriteAllText(mFile, mText, TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', FolderParams('Testclient', '{}', '{}'));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenDocument(mFile, mText);
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'eigenes Projekt');
  CheckOwner(ProjectFolder, OwnerRoot('70', mFile), 'die Datei bleibt beim gemeldeten');
  Assert.AreEqual('?', WaitProject(mInner, '?', 0), 'kein abgeleiteter Ordner');
  Assert.IsFalse(ContainsText(ServerLogText, cGivesWayLine), 'keine Zeile im Protokoll');
  FinishSession;
end;

procedure TLspServerHostTests.TwoProjectsInSubfolders;
var
  mResponse: TJSONObject;
  mRepo, mFirst, mSecond, mFirstFile, mSecondFile, mFirstText, mSecondText: string;
begin
  mRepo := TPath.Combine(FFolder, 'Repo');
  mFirst := TPath.Combine(mRepo, 'Erst');
  mSecond := TPath.Combine(mRepo, 'Zweit');
  WriteDproj(TPath.Combine(mFirst, 'ErstProj.dproj'), 1);
  WriteDproj(TPath.Combine(mSecond, 'ZweitProj.dproj'), 2);
  TFile.WriteAllText(TPath.Combine(mRepo, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  // Die abgeleiteten Ordner lesen ihre eigene dpcc.json: ohne Bibliothek wie die übrigen Tests.
  TFile.WriteAllText(TPath.Combine(mFirst, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  TFile.WriteAllText(TPath.Combine(mSecond, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  // Verschiedene Unit-Namen: Der gemeldete Ordner ohne Projekt liest beide Unterordner mit.
  mFirstFile := TPath.Combine(mFirst, 'uErst.pas');
  mSecondFile := TPath.Combine(mSecond, 'uZweit.pas');
  mFirstText := StringReplace(Format(cUnit, ['']), 'unit uDemo;', 'unit uErst;', []);
  mSecondText := StringReplace(Format(cUnit, ['']), 'unit uDemo;', 'unit uZweit;', []);
  TFile.WriteAllText(mFirstFile, mFirstText, TEncoding.UTF8);
  TFile.WriteAllText(mSecondFile, mSecondText, TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('Testclient', mRepo, '{}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenDocument(mFirstFile, mFirstText);
  OpenDocument(mSecondFile, mSecondText);
  Assert.AreEqual('ErstProj.dproj', WaitProject(mFirst, 'ErstProj.dproj'), 'erstes Projekt');
  Assert.AreEqual('ZweitProj.dproj', WaitProject(mSecond, 'ZweitProj.dproj'), 'zweites Projekt');
  CheckOwner(mFirst, OwnerRoot('70', mFirstFile), 'erste Datei');
  CheckOwner(mSecond, OwnerRoot('71', mSecondFile), 'zweite Datei');
  Assert.AreEqual('', WaitProject(mRepo, '', 0), 'der gemeldete Ordner bleibt ohne Projekt');
  FinishSession;
end;

procedure TLspServerHostTests.ProjectFileWinsOverDerivedFolder;
var
  mResponse: TJSONObject;
  mRepo, mSub, mFile: string;
begin
  mRepo := TPath.Combine(FFolder, 'Repo');
  mSub := TPath.Combine(mRepo, 'Sub');
  WriteDproj(TPath.Combine(mSub, 'DemoProj.dproj'), 1);
  TFile.WriteAllText(TPath.Combine(mRepo, 'dpcc.json'), cNoLibrary, TEncoding.ASCII);
  mFile := TPath.Combine(mSub, 'uDemo.pas');
  TFile.WriteAllText(mFile, Format(cUnit, ['']), TEncoding.UTF8);
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('Testclient', mRepo,
    '{"settings":{"dpcc":{"projectFile":"Sub/DemoProj.dproj"}}}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  Assert.AreEqual('DemoProj.dproj', WaitProject(mRepo, 'DemoProj.dproj'), 'Projekt aus projectFile');
  OpenDocument(mFile, Format(cUnit, ['']));
  CheckOwner(mRepo, OwnerRoot('70', mFile), 'die Datei gehört zum gemeldeten Ordner');
  Assert.AreEqual('?', WaitProject(mSub, '?', 0), 'kein abgeleiteter Ordner');
  Assert.IsFalse(ContainsText(ServerLogText, cGivesWayLine), 'keine Zeile im Protokoll');
  FinishSession;
end;

procedure TLspServerHostTests.DerivedBelowReportedSeveralDprojWarns;
var
  mResponse: TJSONObject;
begin
  WriteProjects(['ZweitProj', 'DemoProj'], False, cNoLibrary);
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('Testclient', FFolder, '{}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  Assert.AreEqual('DemoProj.dproj', WaitProject(ProjectFolder, 'DemoProj.dproj'), 'die erste nach dem Alphabet');
  Assert.IsTrue(ContainsText(ClientLogText, '2 Projektdateien'), 'Warnung beim Client: ' + ClientLogText);
  Assert.IsTrue(ContainsText(ServerLogText, 'die Suchkette des Arbeitsbereichs'), 'Weg im Protokoll');
  FinishSession;
end;

procedure TLspServerHostTests.FolderAbovePluginUnchanged;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', RootParams(TLspServerHost.cPluginClientName, FFolder, '{}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  CheckOwner(FFolder, OwnerRoot('70', FUnitFile), 'die Datei bleibt beim gemeldeten');
  Assert.AreEqual('?', WaitProject(ProjectFolder, '?', 0), 'kein abgeleiteter Ordner');
  Assert.IsFalse(ContainsText(ServerLogText, cGivesWayLine), 'keine Zeile im Protokoll');
  FinishSession;
end;

procedure TLspServerHostTests.FolderAboveRadStudioUnchanged;
var
  mResponse: TJSONObject;
begin
  WriteProject;
  StartServer;
  mResponse := Call('1', 'initialize', RootParams('RAD Studio', FFolder, '{}', True));
  mResponse.Free;
  Notify('initialized', TJSONObject.Create);
  OpenUnit(Format(cUnit, ['']));
  CheckOwner(FFolder, OwnerRoot('70', FUnitFile), 'die Datei bleibt beim gemeldeten');
  Assert.AreEqual('?', WaitProject(ProjectFolder, '?', 0), 'kein abgeleiteter Ordner');
  Assert.IsFalse(ContainsText(ServerLogText, cGivesWayLine), 'keine Zeile im Protokoll');
  FinishSession;
end;

{ TLspServerVersionTests }

const
  cRoot12 = 'C:\Studio\23.0';
  cRoot13 = 'C:\Studio\37.0';

function VersionFiles: TCountingIndexFileSystem;
const
  cClasses = 'unit System.Classes;'#10'interface'#10'type TStringList = class end;'#10'implementation'#10'end.';
begin
  Result := TCountingIndexFileSystem.Create;
  Result.Put('C:\P\P.dpr', 'program P;'#10'uses System.Classes;'#10'begin end.', 1);
  Result.Put(cRoot12 + '\source\rtl\common\System.Classes.pas', cClasses, 1);
  Result.Put(cRoot13 + '\source\rtl\common\System.Classes.pas', cClasses, 1);
end;

function UnitsUnder(const AIndex: ISymbolIndex; const ARoot: string): Integer;
var
  mUnit: TUnitIndex;
begin
  Result := 0;
  for mUnit in AIndex.Units do
  begin
    if StartsText(ARoot + '\', mUnit.FileName) then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TLspServerVersionTests.Build(AService: TObject; const ARoot, ACacheFile: string;
  const AForeign: TArray<string>);
var
  mRequest: TIndexRequest;
  mFile: string;
begin
  mFile := ARoot + '\source\rtl\common\System.Classes.pas';
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  mRequest.Files := ['C:\P\P.dpr'];
  mRequest.LibraryFiles := [mFile];
  mRequest.LibraryRoots := [ARoot];
  mRequest.ResolveUnit :=
    function(const AUnitName: string): string
    begin
      Result := '';
      if SameText(AUnitName, 'System.Classes') then
      begin
        Result := mFile;
      end;
    end;
  mRequest.CacheFile := ACacheFile;
  mRequest.ForeignRoots := AForeign;
  TIndexService(AService).Start(mRequest);
  TIndexService(AService).WaitFor;
end;

procedure TLspServerVersionTests.IdeVersionFromExe;
var
  mInstalled: TArray<TPair<string, string>>;
begin
  mInstalled := [TPair<string, string>.Create('37.0', cRoot13), TPair<string, string>.Create('23.0', cRoot12 + '\')];
  Assert.AreEqual('23.0', TLspServerHost.BdsVersionOfIde(cRoot12 + '\bin\bds.exe', mInstalled));
  Assert.AreEqual('37.0', TLspServerHost.BdsVersionOfIde('c:\studio\37.0\BIN\BDS.EXE', mInstalled));
  Assert.AreEqual('', TLspServerHost.BdsVersionOfIde('C:\Andere\bin\bds.exe', mInstalled), 'fremder Ordner');
  Assert.AreEqual('', TLspServerHost.BdsVersionOfIde('', mInstalled), 'ohne Pfad');
end;

procedure TLspServerVersionTests.WrongGuessLeavesNoForeignUnits;
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mUnit: TUnitIndex;
begin
  mFiles := VersionFiles;
  // Wie früher ohne ForeignRoots: Die Unit der falschen Vermutung bleibt neben der richtigen im Index.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, '', nil);
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), 'Vermutung 37.0 eingelesen');
    Build(mService, cRoot12, '', nil);
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), 'ohne ForeignRoots bleibt 37.0 (der alte Fehler)');
  finally
    mService.Free;
  end;
  // Mit ForeignRoots wie im Server: nach dem Wechsel auf 23.0 nichts mehr von 37.0.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, '', [cRoot12]);
    Build(mService, cRoot12, '', [cRoot13]);
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'keine Unit von 37.0');
    Assert.AreEqual(1, UnitsUnder(mIndex, cRoot12), 'System.Classes von 23.0');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit), 'System.Classes bekannt');
    Assert.IsTrue(StartsText(cRoot12 + '\', mUnit.FileName), mUnit.FileName);
  finally
    mService.Free;
  end;
end;

procedure TLspServerVersionTests.ForeignCacheEntriesAreIgnored;
const
  cCache = 'C:\Cache\23.0\Gemischt\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mUnit: TUnitIndex;
begin
  mFiles := VersionFiles;
  // Gemischter Stand wie aus einem früheren Lauf: System.Classes von 37.0 im Projekt-Cache.
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot13, cCache, nil);
  finally
    mService.Free;
  end;
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    Build(mService, cRoot12, cCache, [cRoot13]);
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'nichts von 37.0 aus dem Cache');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit), 'System.Classes bekannt');
    Assert.IsTrue(StartsText(cRoot12 + '\', mUnit.FileName), mUnit.FileName);
  finally
    mService.Free;
  end;
end;

/// <summary>Unit-Suche ohne Treffer (Aufträge der Tests zu ForeignKept).</summary>
function NoUnit: TUnitFileResolver;
begin
  Result :=
    function(const AUnitName: string): string
    begin
      Result := '';
    end;
end;

procedure TLspServerVersionTests.PluginSeparatesInstallations;
var
  mServer: TShellCompletionServer;
  mLogger: ILogger;
begin
  mLogger := TLogger.Create;
  mServer := TShellCompletionServer.CreateForStreams(TMemoryStream.Create, TMemoryStream.Create, True, mLogger);
  try
    Assert.IsFalse(mServer.Parts.Ide.Project.SeparateInstallations, 'Vorgabe der Wurzel (CLI): aus');
    TShellInProcessServer.PrepareForIde(mServer);
    Assert.IsTrue(mServer.Parts.Ide.Project.SeparateInstallations, 'eingebauter Server des Plugins: an');
  finally
    mServer.Free;
  end;
end;

procedure TLspServerVersionTests.KeptFoldersAreNotForeign;
var
  mKept: TArray<string>;
begin
  mKept := TIndexForeignRoots.InUse([cRoot13], ['C:\P', cRoot13 + '\source\rtl\', cRoot12 + '\lib',
    'c:\studio\37.0\SOURCE\RTL', '']);
  Assert.AreEqual(1, Length(mKept), 'nur der Ordner unter 37.0, ohne Doppel');
  Assert.AreEqual(cRoot13 + '\source\rtl', mKept[0]);
  Assert.IsTrue(TIndexForeignRoots.IsForeign(cRoot13 + '\source\vcl\Vcl.Forms.pas', [cRoot13], mKept), 'VCL von 37.0');
  Assert.IsFalse(TIndexForeignRoots.IsForeign(cRoot13 + '\source\rtl\common\System.Classes.pas', [cRoot13], mKept),
    'vom Projekt genannt, mit Unterordnern');
  Assert.IsFalse(TIndexForeignRoots.IsForeign(cRoot12 + '\source\rtl\common\System.Classes.pas', [cRoot13], mKept),
    'eigene Installation');
  Assert.IsFalse(TIndexForeignRoots.IsForeign('C:\Studio\37.0x\a.pas', [cRoot13], nil), 'nur ganze Ordnernamen');
  Assert.AreEqual(0, Length(TIndexForeignRoots.InUse(nil, [cRoot13])), 'ohne ForeignRoots nichts');
end;

procedure TLspServerVersionTests.ProjectInForeignInstallationKeepsItsUnits;
const
  cCache = 'C:\Cache\23.0\Rtl37\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mRequest: TIndexRequest;
  mRemoved, mSkipped, mPass: Integer;
  mOwn: string;
begin
  mFiles := VersionFiles;
  mOwn := cRoot13 + '\source\rtl\common\System.Classes.pas';
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  // BuildAndroidRTL.dproj aus Studio\37.0 in Delphi 12: die RTL-Units sind Projektdateien, die Bibliothek ist 23.0.
  mRequest.Files := [mOwn];
  mRequest.ResolveUnit := NoUnit();
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12];
  mRequest.CacheFile := cCache;
  mRequest.ForeignRoots := [cRoot13];
  mRequest.ForeignKept := TIndexForeignRoots.InUse(mRequest.ForeignRoots, [ExtractFileDir(mOwn)]);
  for mPass := 1 to 2 do
  begin
    mRemoved := -1;
    mSkipped := -1;
    mIndex := TSymbolIndex.Create;
    mService := TIndexService.Create(mIndex, mFiles);
    try
      mService.OnForeignUnits :=
        procedure(ARemoved, ACacheSkipped: Integer)
        begin
          mRemoved := ARemoved;
          mSkipped := ACacheSkipped;
        end;
      mService.Start(mRequest);
      mService.WaitFor;
      Assert.AreEqual(1, UnitsUnder(mIndex, cRoot13), Format('Lauf %d: die Projektdatei aus 37.0 bleibt', [mPass]));
      Assert.AreEqual(0, mRemoved, Format('Lauf %d: nichts entfernt', [mPass]));
      Assert.AreEqual(0, mSkipped, Format('Lauf %d: alles aus dem Cache übernommen', [mPass]));
    finally
      mService.Free;
    end;
  end;
end;

procedure TLspServerVersionTests.PollutedCacheIsRewrittenClean;
const
  cCache = 'C:\Cache\23.0\Gemischt2\index.dpccidx';
var
  mFiles: IIndexFileSystem;
  mIndex: ISymbolIndex;
  mService: TIndexService;
  mRequest: TIndexRequest;
  mSkipped: Integer;
  mBytes: TBytes;
  mStampBefore, mStampAfter: Int64;
  mUnit: TUnitIndex;

  // Byteweise suchen: Der Cache ist binär, als UTF-8-Text gelesen bricht er ab.
  function CacheHolds37: Boolean;
  var
    mNeedle: TBytes;
    mAt, mPos: Integer;
  begin
    Assert.IsTrue(mFiles.ReadBytes(cCache, mBytes), 'Cache geschrieben');
    mNeedle := TEncoding.UTF8.GetBytes(cRoot13 + '\');
    for mAt := 0 to Length(mBytes) - Length(mNeedle) do
    begin
      mPos := 0;
      while (mPos < Length(mNeedle)) and (mBytes[mAt + mPos] = mNeedle[mPos]) do
      begin
        Inc(mPos);
      end;
      if mPos = Length(mNeedle) then
      begin
        Exit(True);
      end;
    end;
    Result := False;
  end;

begin
  mFiles := VersionFiles;
  mRequest := Default(TIndexRequest);
  mRequest.Defines := ['DEBUG', 'MSWINDOWS'];
  mRequest.LibraryDefines := ['MSWINDOWS', 'WIN32'];
  mRequest.Files := ['C:\P\P.dpr'];
  mRequest.ResolveUnit := NoUnit();
  mRequest.CacheFile := cCache;
  // Gemischter Stand wie aus einem früheren Lauf: System.Classes von 23.0 UND 37.0 im Projekt-Cache.
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas',
    cRoot13 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12, cRoot13];
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    mService.Start(mRequest);
    mService.WaitFor;
  finally
    mService.Free;
  end;
  Assert.IsTrue(CacheHolds37, 'Gegenprobe: der Cache hält 37.0');
  Assert.IsTrue(mFiles.FileStamp(cCache, mStampBefore), 'Stand des Caches');
  // Jetzt nur 23.0 mit ForeignRoots: nichts neu zu lesen (alles im Cache), der Cache wird trotzdem bereinigt.
  mRequest.LibraryFiles := [cRoot12 + '\source\rtl\common\System.Classes.pas'];
  mRequest.LibraryRoots := [cRoot12];
  mRequest.ForeignRoots := [cRoot13];
  mSkipped := -1;
  mIndex := TSymbolIndex.Create;
  mService := TIndexService.Create(mIndex, mFiles);
  try
    mService.OnForeignUnits :=
      procedure(ARemoved, ACacheSkipped: Integer)
      begin
        mSkipped := ACacheSkipped;
      end;
    mService.Start(mRequest);
    mService.WaitFor;
    Assert.AreEqual(1, mSkipped, 'eine Unit von 37.0 nicht übernommen');
    Assert.AreEqual(0, UnitsUnder(mIndex, cRoot13), 'nichts von 37.0 im Index');
    Assert.IsTrue(mIndex.FindUnit('System.Classes', mUnit) and StartsText(cRoot12 + '\', mUnit.FileName),
      'System.Classes von 23.0');
  finally
    mService.Free;
  end;
  Assert.IsTrue(mFiles.FileStamp(cCache, mStampAfter), 'Stand des Caches danach');
  Assert.IsTrue(mStampBefore <> mStampAfter, 'Cache neu geschrieben');
  Assert.IsFalse(CacheHolds37, 'bereinigter Cache ohne 37.0');
end;

{ TShellFileChangesTests }

const
  cPauseMs = 300;
  cLongMs = 10000;

type
  /// <summary>TShellFileChanges mit Haltepunkten: in der Übernahme je Arbeitsbereich und im Prüflauf vor dem
  /// Zugriff auf das Register.</summary>
  TPausedFileChanges = class(TShellFileChanges)
  protected
    function ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean; override;
    function ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean; override;
  public
    ApplyEntered, ApplyContinue, ScanEntered, ScanContinue: TEvent;
    /// <summary>Aufrufe von ApplyTextTo; der erste hält an, jeder weitere löst eine Ausnahme aus.</summary>
    ApplyCalls: Integer;
    BlockScan: Boolean;
    ScanFolder: string;
    ScanIndex: ISymbolIndex;
    constructor Create(const AServices: TShellFileChangesServices);
    destructor Destroy; override;
  end;

constructor TPausedFileChanges.Create(const AServices: TShellFileChangesServices);
begin
  ApplyEntered := TEvent.Create(nil, True, False, '');
  ApplyContinue := TEvent.Create(nil, True, False, '');
  ScanEntered := TEvent.Create(nil, True, False, '');
  ScanContinue := TEvent.Create(nil, True, False, '');
  inherited Create(AServices);
end;

destructor TPausedFileChanges.Destroy;
begin
  // Erst die Threads beenden (inherited), dann ihre Ereignisse freigeben.
  ApplyContinue.SetEvent;
  ScanContinue.SetEvent;
  inherited Destroy;
  ApplyEntered.Free;
  ApplyContinue.Free;
  ScanEntered.Free;
  ScanContinue.Free;
end;

function TPausedFileChanges.ScanTargets(out AFolders: TArray<string>; out AIndex: ISymbolIndex): Boolean;
begin
  ScanEntered.SetEvent;
  if BlockScan then
  begin
    ScanContinue.WaitFor(cLongMs);
  end;
  AFolders := [ScanFolder];
  AIndex := ScanIndex;
  Result := True;
end;

function TPausedFileChanges.ApplyTextTo(AWorkspace: TShellWorkspace; const AFileName, AText: string): Boolean;
begin
  Inc(ApplyCalls);
  if ApplyCalls > 1 then
  begin
    raise Exception.Create('Testfehler in der Übernahme');
  end;
  ApplyEntered.SetEvent;
  ApplyContinue.WaitFor(cLongMs);
  Result := False;
end;

function NewTestRegistry: TShellWorkspaceRegistry;
var
  mServices: TShellWorkspaceRegistryServices;
begin
  mServices.Logger := TLogger.Create;
  mServices.SelectedProject :=
    function(const AOrigin: string): string
    begin
      Result := '';
    end;
  mServices.ActiveProject :=
    function: string
    begin
      Result := '';
    end;
  Result := TShellWorkspaceRegistry.Create(mServices);
end;

/// <summary>Arbeitsbereich ohne Projekt und ohne Aufbau, nur für Liste und Lebensdauer.</summary>
function NewTestWorkspace(const AOrigin: string): TShellWorkspace;
var
  mStore: IDocumentStore;
  mIndex: ISymbolIndex;
  mLogger: ILogger;
begin
  mStore := TDocumentStore.Create;
  mIndex := TSymbolIndex.Create;
  mLogger := TLogger.Create;
  Result := TShellWorkspace.Create('', AOrigin, TShellWorkspaceServices.Create(mStore, nil, mLogger, mIndex, 'test'));
  Result.Setup.Origin := AOrigin;
end;

function TestFileChangesServices(ARegistry: TShellWorkspaceRegistry;
  const AQueue: TFunc<TProc, Boolean>): TShellFileChangesServices;
begin
  Result := Default(TShellFileChangesServices);
  Result.Logger := TLogger.Create;
  Result.Workspaces := ARegistry;
  Result.RefreshLater :=
    procedure
    begin
    end;
  Result.Typed :=
    procedure
    begin
    end;
  Result.Affected :=
    procedure(const AFiles: TArray<string>)
    begin
    end;
  Result.Queue := AQueue;
end;

/// <summary>Entfernt wie TShellFolders.Remove die Arbeitsbereiche der Ursprünge in einem eigenen Thread; ADone
/// meldet das Ende.</summary>
function RemoveInThread(ARegistry: TShellWorkspaceRegistry; const AOrigins: TArray<string>; ADone: TEvent): TThread;
var
  mOrigins: TArray<string>;
begin
  mOrigins := AOrigins;
  Result := TThread.CreateAnonymousThread(
    procedure
    var
      mOrigin: string;
      mRemoved, mRemaining: TArray<TShellWorkspace>;
      mWorkspace: TShellWorkspace;
    begin
      for mOrigin in mOrigins do
      begin
        mRemoved := ARegistry.Extract(mOrigin, mRemaining);
        for mWorkspace in mRemoved do
        begin
          ARegistry.FreeWhenUnused(mWorkspace);
        end;
      end;
      ADone.SetEvent;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

/// <summary>Ruft AWork in einem eigenen Thread; ADone meldet das Ende.</summary>
function RunInThread(const AWork: TProc; ADone: TEvent): TThread;
var
  mWork: TProc;
begin
  mWork := AWork;
  Result := TThread.CreateAnonymousThread(
    procedure
    begin
      mWork();
      ADone.SetEvent;
    end);
  Result.FreeOnTerminate := False;
  Result.Start;
end;

/// <summary>Wartet auf das Ende des Threads, wenn ADone es gemeldet hat, und gibt ihn frei; ein hängender bleibt
/// stehen, der Test ist dann ohnehin rot.</summary>
function Finished(var AThread: TThread; ADone: TEvent): Boolean;
begin
  Result := ADone.WaitFor(cLongMs) = wrSignaled;
  if Result then
  begin
    AThread.WaitFor;
    FreeAndNil(AThread);
  end;
end;

procedure TShellFileChangesTests.HeldWorkspaceIsFreedOnlyAfterRelease;
var
  mRegistry: TShellWorkspaceRegistry;
  mHeld: TArray<TShellWorkspace>;
  mDone: TEvent;
  mThread: TThread;
  mBlocked, mFreed: Boolean;
begin
  mRegistry := NewTestRegistry;
  mDone := TEvent.Create(nil, True, False, '');
  try
    mRegistry.Add(NewTestWorkspace('A'));
    mRegistry.Add(NewTestWorkspace('B'));
    mHeld := mRegistry.HoldAll;
    Assert.AreEqual(2, Integer(Length(mHeld)), 'beide angemeldet');
    mThread := RemoveInThread(mRegistry, ['A'], mDone);
    mBlocked := mDone.WaitFor(cPauseMs) = wrTimeout;
    mRegistry.Release(mHeld);
    mFreed := Finished(mThread, mDone);
    Assert.IsTrue(mBlocked, 'angemeldet: Entfernen wartet');
    Assert.IsTrue(mFreed, 'nach Release freigegeben');
    mHeld := mRegistry.HoldAll;
    mRegistry.Release(mHeld);
    Assert.AreEqual(1, Integer(Length(mHeld)), 'B bleibt');
  finally
    mDone.Free;
    mRegistry.Free;
  end;
end;

procedure TShellFileChangesTests.TypedTextHoldsWorkspacesEvenOnException;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mDone: TEvent;
  mThread: TThread;
  mBlocked, mFreed: Boolean;
begin
  mRegistry := NewTestRegistry;
  mDone := TEvent.Create(nil, True, False, '');
  mChanges := TPausedFileChanges.Create(TestFileChangesServices(mRegistry, nil));
  try
    mRegistry.Add(NewTestWorkspace('A'));
    mRegistry.Add(NewTestWorkspace('B'));
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\uTipp.pas', 'unit uTipp;');
    Assert.IsTrue(mChanges.ApplyEntered.WaitFor(cLongMs) = wrSignaled, 'Übernahme läuft, die Liste ist kopiert');
    mThread := RemoveInThread(mRegistry, ['A', 'B'], mDone);
    mBlocked := mDone.WaitFor(cPauseMs) = wrTimeout;
    mChanges.ApplyContinue.SetEvent;
    mFreed := Finished(mThread, mDone);
    Assert.IsTrue(mBlocked, 'während der Übernahme wird nichts freigegeben');
    Assert.IsTrue(mFreed, 'nach der Übernahme freigegeben, trotz Ausnahme im zweiten Projekt');
    Assert.AreEqual(2, mChanges.ApplyCalls, 'beide Projekte erreicht');
  finally
    mChanges.Free;
    mDone.Free;
    mRegistry.Free;
  end;
end;

procedure TShellFileChangesTests.StopWaitsForRunningScan;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mStopped: TEvent;
  mThread: TThread;
  mFolder: string;
  mQueued: Integer;
  mBlocked, mDone: Boolean;
begin
  mFolder := TPath.Combine(TPath.GetTempPath, 'dpcc-scan-stop-' + IntToStr(GetCurrentThreadId));
  ForceDirectories(mFolder);
  mRegistry := NewTestRegistry;
  mStopped := TEvent.Create(nil, True, False, '');
  mQueued := 0;
  mChanges := TPausedFileChanges.Create(TestFileChangesServices(mRegistry,
    function(AWork: TProc): Boolean
    begin
      Inc(mQueued);
      Result := True;
    end));
  try
    mChanges.BlockScan := True;
    mChanges.ScanFolder := mFolder;
    mChanges.ScanIndex := TSymbolIndex.Create;
    // Nach Beginn der Beobachtung angelegt: Ohne Stop meldete der Prüflauf die Datei als neu.
    Sleep(60);
    TFile.WriteAllText(TPath.Combine(mFolder, 'Frisch.pas'), 'unit Frisch;');
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mChanges.ScanEntered.WaitFor(cLongMs) = wrSignaled, 'Prüflauf steht vor dem Register');
    mThread := RunInThread(
      procedure
      begin
        mChanges.Stop;
      end, mStopped);
    mBlocked := mStopped.WaitFor(cPauseMs) = wrTimeout;
    mChanges.ScanContinue.SetEvent;
    mDone := Finished(mThread, mStopped);
    Assert.IsTrue(mBlocked, 'Stop wartet auf den laufenden Prüflauf');
    Assert.IsTrue(mDone, 'Stop endet, sobald der Prüflauf weiterläuft');
    Assert.AreEqual(0, mQueued, 'nach Stop reiht der Prüflauf nichts ein');
    mChanges.Stop;
    mChanges.ScanEntered.ResetEvent;
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mChanges.ScanEntered.WaitFor(cPauseMs) = wrTimeout, 'nach Stop beginnt kein Prüflauf');
  finally
    mChanges.Free;
    mStopped.Free;
    mRegistry.Free;
    TDirectory.Delete(mFolder, True);
  end;
end;

procedure TShellFileChangesTests.QueuedScanResultDoesNothingAfterStop;
var
  mRegistry: TShellWorkspaceRegistry;
  mChanges: TPausedFileChanges;
  mServices: TShellFileChangesServices;
  mStopped, mQueueEntered, mQueueContinue: TEvent;
  mThread: TThread;
  mFolder: string;
  mWork: TProc;
  mAffected: Integer;
  mBlocked, mDone: Boolean;
begin
  mFolder := TPath.Combine(TPath.GetTempPath, 'dpcc-scan-queue-' + IntToStr(GetCurrentThreadId));
  ForceDirectories(mFolder);
  mRegistry := NewTestRegistry;
  mStopped := TEvent.Create(nil, True, False, '');
  mQueueEntered := TEvent.Create(nil, True, False, '');
  mQueueContinue := TEvent.Create(nil, True, False, '');
  mAffected := 0;
  mWork := nil;
  mServices := TestFileChangesServices(mRegistry,
    function(AWork: TProc): Boolean
    begin
      mWork := AWork;
      mQueueEntered.SetEvent;
      mQueueContinue.WaitFor(cLongMs);
      Result := True;
    end);
  mServices.Affected :=
    procedure(const AFiles: TArray<string>)
    begin
      Inc(mAffected);
    end;
  mChanges := TPausedFileChanges.Create(mServices);
  try
    mChanges.ScanFolder := mFolder;
    mChanges.ScanIndex := TSymbolIndex.Create;
    Sleep(60);
    TFile.WriteAllText(TPath.Combine(mFolder, 'Frisch.pas'), 'unit Frisch;');
    mChanges.DocumentEvent(TDocumentEventKind.Changed, 'C:\T\notiz.txt', '');
    Assert.IsTrue(mQueueEntered.WaitFor(cLongMs) = wrSignaled, 'Prüflauf reiht sein Ergebnis ein');
    mThread := RunInThread(
      procedure
      begin
        mChanges.Stop;
      end, mStopped);
    mBlocked := mStopped.WaitFor(cPauseMs) = wrTimeout;
    mQueueContinue.SetEvent;
    mDone := Finished(mThread, mStopped);
    Assert.IsTrue(mBlocked, 'Stop wartet auf den Prüflauf beim Einreihen');
    Assert.IsTrue(mDone, 'Stop endet');
    Assert.IsTrue(Assigned(mWork), 'Ergebnis eingereiht');
    // Die Nachrichtenschleife arbeitet es nach Stop ab: ohne Einstellungen, Ordner oder Index anzufassen.
    mWork();
    Assert.AreEqual(0, mAffected, 'nach Stop wird nichts übernommen');
  finally
    mQueueContinue.SetEvent;
    mChanges.Free;
    mWork := nil;
    mStopped.Free;
    mQueueEntered.Free;
    mQueueContinue.Free;
    mRegistry.Free;
    TDirectory.Delete(mFolder, True);
  end;
end;

procedure TShellFileChangesTests.ClosedWaitsForRunningApply;
var
  mRefresh: TLspIndexRefresh;
  mLog: TLspTestLog;
  mEntered, mContinue, mClosed: TEvent;
  mThread: TThread;
  mBlocked, mDone: Boolean;
begin
  mLog := TLspTestLog.Create;
  mEntered := TEvent.Create(nil, True, False, '');
  mContinue := TEvent.Create(nil, True, False, '');
  mClosed := TEvent.Create(nil, True, False, '');
  mRefresh := TLspIndexRefresh.Create(20,
    procedure(const AFileName, AText: string)
    begin
      mLog.Add('apply:' + AText);
      mEntered.SetEvent;
      mContinue.WaitFor(cLongMs);
    end);
  try
    mRefresh.Changed('C:\T\a.pas', 'alt');
    Assert.IsTrue(mEntered.WaitFor(cLongMs) = wrSignaled, 'Übernahme läuft');
    mThread := RunInThread(
      procedure
      begin
        mRefresh.Closed('C:\T\a.pas',
          procedure
          begin
            mLog.Add('restore');
          end);
      end, mClosed);
    mBlocked := mClosed.WaitFor(cPauseMs) = wrTimeout;
    mContinue.SetEvent;
    mDone := Finished(mThread, mClosed);
    Assert.IsTrue(mBlocked, 'Schließen wartet auf die laufende Übernahme');
    Assert.IsTrue(mDone, 'Schließen endet');
    Assert.AreEqual('apply:alt|restore', string.Join('|', mLog.Snapshot), 'der Stand der Platte kommt zuletzt');
  finally
    mContinue.SetEvent;
    mRefresh.Free;
    mClosed.Free;
    mContinue.Free;
    mEntered.Free;
    mLog.Free;
  end;
end;

procedure TShellFileChangesTests.TakenApplyOfClosedFileIsDiscarded;
var
  mRefresh: TLspIndexRefresh;
  mLog: TLspTestLog;
  mEntered, mContinue, mClosed, mApplied: TEvent;
  mThread: TThread;
  mDone: Boolean;
begin
  mLog := TLspTestLog.Create;
  mEntered := TEvent.Create(nil, True, False, '');
  mContinue := TEvent.Create(nil, True, False, '');
  mClosed := TEvent.Create(nil, True, False, '');
  mApplied := TEvent.Create(nil, True, False, '');
  mRefresh := TLspIndexRefresh.Create(20,
    procedure(const AFileName, AText: string)
    begin
      mLog.Add('apply:' + AText);
      mApplied.SetEvent;
    end);
  try
    // Ein Wiederherstellen hält die Sperre: Der Timer entnimmt die fällige Übernahme von b und wartet davor.
    mThread := RunInThread(
      procedure
      begin
        mRefresh.Closed('C:\T\x.pas',
          procedure
          begin
            mEntered.SetEvent;
            mContinue.WaitFor(cLongMs);
          end);
      end, mClosed);
    Assert.IsTrue(mEntered.WaitFor(cLongMs) = wrSignaled, 'Wiederherstellen läuft');
    mRefresh.Changed('C:\T\b.pas', 'b1');
    Sleep(cPauseMs);
    // Geschlossen, ohne Wiederherstellen: Cancel erreicht die entnommene Aktion nicht mehr, ihre Nummer gilt nicht.
    mRefresh.Closed('C:\T\b.pas');
    mContinue.SetEvent;
    mDone := Finished(mThread, mClosed);
    Assert.IsTrue(mDone, 'Wiederherstellen endet');
    Assert.IsTrue(mApplied.WaitFor(cPauseMs) = wrTimeout, 'Stand der geschlossenen Datei verworfen');
    mRefresh.Changed('C:\T\b.pas', 'b2');
    Assert.IsTrue(mApplied.WaitFor(cLongMs) = wrSignaled, 'neu geändert: gilt wieder');
    Assert.AreEqual('apply:b2', string.Join('|', mLog.Snapshot), 'nur der neue Stand');
  finally
    mContinue.SetEvent;
    mRefresh.Free;
    mApplied.Free;
    mClosed.Free;
    mContinue.Free;
    mEntered.Free;
    mLog.Free;
  end;
end;

procedure TShellFileChangesTests.CollectingChangesScales;
const
  cSizes: array[0..2] of Integer = (1000, 5000, 10000);
  cRepeats = 20;
var
  mSize, mIndex, mRepeat: Integer;
  mChanges, mAppended: TArray<TFileChange>;
  mChange: TFileChange;
  mNames: TArray<string>;
  mList: TList<TFileChange>;
  mWatch: TStopwatch;
  mAppendMs, mListMs: Double;
  mReport: string;
begin
  mReport := '';
  for mSize in cSizes do
  begin
    SetLength(mChanges, mSize);
    for mIndex := 0 to mSize - 1 do
    begin
      mChanges[mIndex] := TFileChange.Create(Format('C:\Repo\Quellen\Unit%d.pas', [mIndex]), TFileChangeKind.Changed);
    end;
    // Bisher: Quelltexte und Namen je Änderung an ein Array angehängt.
    mWatch := TStopwatch.StartNew;
    for mRepeat := 1 to cRepeats do
    begin
      mAppended := nil;
      mNames := nil;
      for mChange in mChanges do
      begin
        mAppended := mAppended + [mChange];
      end;
      for mChange in mAppended do
      begin
        mNames := mNames + [mChange.FileName];
      end;
    end;
    mAppendMs := mWatch.Elapsed.TotalMilliseconds / cRepeats;
    // Jetzt: Liste mit Kapazität, Namen mit SetLength.
    mWatch := TStopwatch.StartNew;
    for mRepeat := 1 to cRepeats do
    begin
      mList := TList<TFileChange>.Create;
      try
        mList.Capacity := Length(mChanges);
        for mChange in mChanges do
        begin
          mList.Add(mChange);
        end;
        mAppended := mList.ToArray;
      finally
        mList.Free;
      end;
      SetLength(mNames, Length(mAppended));
      for mIndex := 0 to High(mAppended) do
      begin
        mNames[mIndex] := mAppended[mIndex].FileName;
      end;
    end;
    mListMs := mWatch.Elapsed.TotalMilliseconds / cRepeats;
    Assert.AreEqual(mSize, Integer(Length(mNames)), 'gleiche Menge');
    mReport := mReport + Format('%d Aenderungen: Anhaengen %.3f ms, Liste %.3f ms'#13#10, [mSize, mAppendMs, mListMs]);
  end;
  TFile.WriteAllText(TPath.Combine(TPath.GetTempPath, 'dpcc-filechanges-bench.txt'), mReport);
end;

initialization
  TDUnitX.RegisterTestFixture(TLspServerHostTests);
  TDUnitX.RegisterTestFixture(TLspServerVersionTests);
  TDUnitX.RegisterTestFixture(TShellFileChangesTests);

end.
