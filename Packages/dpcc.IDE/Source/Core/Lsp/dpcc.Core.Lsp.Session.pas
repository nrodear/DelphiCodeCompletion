unit dpcc.Core.Lsp.Session;

// LSP-Sitzung des IDE-Plugins: initialize, Dokumentabgleich und die
// Anfragen, die die IDE über den Code Insight-Manager stellt.
// Abgleich: Vor jeder Anfrage wird der aktuelle Editortext geschickt, beim
// ersten Mal als didOpen, danach als didChange mit dem geänderten Bereich
// (#395, TLspTextChanges), aber nur, wenn er sich geändert hat. Positionen
// sind 0-basiert in UTF-16-Einheiten (Delphi-String-Indizes), wie LSP sie
// erwartet.
// Projektgruppe (#648): SetProjects vor Initialize schickt die Projekte als
// workspaceFolders (uri ist die .dproj, aktives Projekt zuerst); danach meldet
// es Änderungen als workspace/didChangeWorkspaceFolders.
// Serverneustart (#393): OpenDocuments der alten Sitzung, Reopen in der neuen
// schickt sie sofort wieder als didOpen.
// Änderungen außerhalb der IDE (#395): FilesChanged meldet sie als
// workspace/didChangeWatchedFiles.
// Projektkontext (#396): SetProjectContexts vor Initialize schickt die
// Kontexte in initializationOptions.projectContexts, danach jeden geänderten
// als dpcc/projectContext.
// workspace/applyEdit (#397): Mit OnApplyEdit kündigt die Sitzung applyEdit
// an; die Anfrage geht im Lese-Thread an OnApplyEdit, das später über AReply
// antwortet ({applied, failureReason}). Antwortet der Empfänger nicht (Sitzung
// beendet, Eintrag beim Entladen verworfen), gibt die Sitzung die Id frei
//; nur die erste Antwort zählt.
// Ergebnisfenster (#400): Implementierungen, workspace/symbol sowie Typ- und
// Aufrufhierarchie; der Aufrufer gleicht die Puffer vorher ab.
// Bedienung im Editor (#399): Code-Aktionen, Befehle mit Argumenten,
// onTypeFormatting für Schnellbefehle und ///-Gerüste, selectionRange und
// typeDefinition; auch hier gleicht der Aufrufer vorher ab.
// Formatieren (#43): formatting bzw. rangeFormatting, Abgleich wie oben.

// Aufbau (dpcc-Metriken): TLspSessionJson (dpcc.Core.Lsp.Session.Json, JSON ohne Zustand) <- TLspSessionBase
// (.Base, Zustand und Abgleich) <- TLspSessionRequests (.Requests, Anfragen) <- TLspSession (hier).

interface

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Progress,
  dpcc.Core.Lsp.Contract,
  dpcc.Core.Lsp.DataFlow,
  dpcc.Core.Lsp.AccessChains,
  dpcc.Core.Lsp.WorkspaceEdits,
  dpcc.Core.Lsp.Session.Json,
  dpcc.Core.Lsp.Session.Base,
  dpcc.Core.Lsp.Session.Requests;

type
  // Aliase: Die Typen stehen in dpcc.Core.Lsp.Session.Json; Aufrufer binden weiter nur diese Unit ein.
  TLspLocation = dpcc.Core.Lsp.Session.Json.TLspLocation;
  TLspCodeAction = dpcc.Core.Lsp.Session.Json.TLspCodeAction;
  TLspCodeActionChoice = dpcc.Core.Lsp.Session.Json.TLspCodeActionChoice;
  TLspOpenDocument = dpcc.Core.Lsp.Session.Json.TLspOpenDocument;
  TLspApplyEditReply = dpcc.Core.Lsp.Session.Json.TLspApplyEditReply;
  TLspFormatOptions = dpcc.Core.Lsp.Session.Json.TLspFormatOptions;
  TLspInitializeOptions = dpcc.Core.Lsp.Session.Base.TLspInitializeOptions;

  /// <summary>LSP-Sitzung des Plugins: Zustand und Abgleich aus TLspSessionBase, Anfragen aus
  /// TLspSessionRequests, hier Hierarchien, Auswirkungen, betroffene Tests, Debug-Werte, Diagnosen,
  /// Fortschritt und Befehle.</summary>
  TLspSession = class(TLspSessionRequests)
  public const
    /// <summary>Argumente vorbelegen (K2): Platzhaltertext für die Klammer eines Aufrufs.</summary>
    cCallArgumentsMethod = 'dpcc/callArguments';
    /// <summary>Lokale Variable aus Zuweisung deklarieren (zu „Anweisung vervollständigen“).</summary>
    cDeclareLocalMethod = 'dpcc/declareLocal';
    /// <summary>Wissensdienst: Units, die einen Namen deklarieren (dpcc.Common.Lsp.DeclaringUnits).</summary>
    cDeclaringUnitsMethod = 'dpcc/declaringUnits';
  public
    /// <summary>dpcc/expressionCompletion (#538): Vorschläge für AExpression im Gültigkeitsbereich der Zeile
    /// ALine (0-basiert) von AFileName, Schreibmarke ACharacter im Ausdruck. Ohne Abgleich; gehört dem Aufrufer.
    /// </summary>
    function ExpressionCompletion(const AFileName: string; ALine: Integer; const AExpression: string;
      ACharacter: Integer; ATimeoutMs: Cardinal): TJSONValue;
    /// <summary>dpcc/callArguments (K2): Platzhaltertext für die Klammer, wenn an ALine/ACharacter (0-basiert) von
    /// AFileName die Routine des Listeneintrags mit AData (data wie bei completionItem/resolve) aufgerufen wird;
    /// übernimmt AData (nil wird null). Antwort {"snippet": …} bzw. mit "reason", null ohne geöffnetes Dokument.
    /// Mit ADeclare ("declare": true) dazu "declarable": Nummern der Platzhalter, deren Parametername an der Stelle
    /// noch nichts bezeichnet und sich als lokale Variable anlegen ließe. Ohne Abgleich: Sync vorher. Threadsicher wie Completion; gehört dem Aufrufer.</summary>
    function CallArguments(const AFileName: string; ALine, ACharacter: Integer; AData: TJSONValue;
      ADeclare: Boolean; ATimeoutMs: Cardinal): TJSONValue;
    /// <summary>dpcc/declareLocal: Deklaration "Name: Typ;" für die Zuweisung in Zeile ALine (0-basiert) von
    /// AFileName, Antwort {"name", "type", "edits"} bzw. null. Ohne Abgleich: Sync vorher. Threadsicher wie
    /// Completion; gehört dem Aufrufer.</summary>
    function DeclareLocal(const AFileName: string; ALine, ACharacter: Integer; ATimeoutMs: Cardinal): TJSONValue;
    /// <summary>dpcc/accessChains (#865): Zugriffsketten der Anweisungen in ALine (0-basiert) von AFileName für
    /// einen Prozess mit APointerSize. Ohne Abgleich: Sync vorher im Hauptthread. Found = False ohne Antwort.
    /// </summary>
    function AccessChains(const AFileName: string; ALine, APointerSize: Integer; ATimeoutMs: Cardinal): TDpccAvChains;
    /// <summary>dpcc/declaringUnits (Wissensdienst): Welche Units deklarieren AName? AFileName wählt das Projekt und
    /// fällt als eigene Unit weg; sie muss nicht geöffnet sein. Antwort {"available", "indexing", "generation",
    /// "units"}; gehört dem Aufrufer. Löst bei Fehler, Zeitlimit oder älterem Server (ohne die Methode) aus.
    /// Threadsicher wie Completion.</summary>
    function DeclaringUnits(const AFileName, AName: string; ATimeoutMs: Cardinal): TJSONValue;
    /// <summary>Auswirkungen des Symbols am Fundort bis zur Tiefe ADepth (dpcc/impact, #1120); ohne Symbol leer.
    /// </summary>
    function Impact(const AFileName: string; ALine, ACharacter, ADepth: Integer): TDpccImpact;
    /// <summary>Woher kommt bzw. wohin geht der Wert des Symbols an der Stelle (dpcc/dataFlow, #690).</summary>
    function DataFlow(const ARequest: TDpccDataFlowRequest): TDpccDataFlowResult;
    /// <summary>Statusleiste: "dpcc indiziert … (45 %)"; '' ohne laufenden Vorgang (#492).</summary>
    function IndexingText: string;
    /// <summary>Läuft eine Indizierung? APercent = Fortschritt, -1 = unbekannt (#591).</summary>
    function Indexing(out APercent: Integer): Boolean;
    /// <summary>Beobachter für $/progress, im Lese-Thread (#591).</summary>
    procedure SetOnProgress(const AProc: TProc);
    /// <summary>workspace/executeCommand; Ergebnis gehört dem Aufrufer (nil bei Fehler oder Zeitlimit).</summary>
    function ExecuteCommand(const ACommand: string; ATimeoutMs: Cardinal): TJSONValue; overload;
    /// <summary>Wie oben mit Argumenten; übernimmt AArguments.</summary>
    function ExecuteCommand(const ACommand: string; AArguments: TJSONArray; ATimeoutMs: Cardinal): TJSONValue;
      overload;
  end;

  /// <summary>Laufende Sitzung oder nil; startet nie einen Server. Aus beliebigem Thread
  /// aufgerufen, meist im Zeitlimit-Arbeiter. Steht hier, damit Anbieter verschiedener Features sie ohne
  /// gegenseitigen Import teilen.</summary>
  TDpccSessionFunc = reference to function: TLspSession;

implementation

{ TLspSession }

function TLspSession.AccessChains(const AFileName: string; ALine, APointerSize: Integer;
  ATimeoutMs: Cardinal): TDpccAvChains;
var
  mResponse: TJSONValue;
begin
  mResponse := FClient.Request(TDpccAvJson.cMethod, TDpccAvJson.Params(AFileName, ALine, APointerSize), ATimeoutMs);
  try
    Result := TDpccAvJson.Parse(mResponse);
  finally
    mResponse.Free;
  end;
end;

function TLspSession.DeclaringUnits(const AFileName, AName: string; ATimeoutMs: Cardinal): TJSONValue;
var
  mParams: TJSONObject;
begin
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create(TJSONPair.Create('uri', PathToUri(AFileName))));
  mParams.AddPair('name', AName);
  Result := FClient.Request(cDeclaringUnitsMethod, mParams, ATimeoutMs);
end;

function TLspSession.ExpressionCompletion(const AFileName: string; ALine: Integer; const AExpression: string;
  ACharacter: Integer; ATimeoutMs: Cardinal): TJSONValue;
var
  mParams: TJSONObject;
begin
  mParams := TJSONObject.Create;
  mParams.AddPair('textDocument', TJSONObject.Create(TJSONPair.Create('uri', PathToUri(AFileName))));
  mParams.AddPair('position', TJSONObject.Create.AddPair('line', TJSONNumber.Create(ALine))
    .AddPair('character', TJSONNumber.Create(0)));
  mParams.AddPair('expression', AExpression);
  mParams.AddPair('character', TJSONNumber.Create(ACharacter));
  Result := FClient.Request('dpcc/expressionCompletion', mParams, ATimeoutMs);
end;

function TLspSession.CallArguments(const AFileName: string; ALine, ACharacter: Integer; AData: TJSONValue;
  ADeclare: Boolean; ATimeoutMs: Cardinal): TJSONValue;
var
  mParams: TJSONObject;
begin
  if AData = nil then
  begin
    AData := TJSONNull.Create;
  end;
  mParams := PositionParams(AFileName, ALine, ACharacter);
  mParams.AddPair('data', AData);
  if ADeclare then
  begin
    mParams.AddPair('declare', TJSONBool.Create(True));
  end;
  Result := FClient.Request(cCallArgumentsMethod, mParams, ATimeoutMs);
end;

function TLspSession.DeclareLocal(const AFileName: string; ALine, ACharacter: Integer;
  ATimeoutMs: Cardinal): TJSONValue;
begin
  Result := FClient.Request(cDeclareLocalMethod, PositionParams(AFileName, ALine, ACharacter), ATimeoutMs);
end;

function TLspSession.Impact(const AFileName: string; ALine, ACharacter, ADepth: Integer): TDpccImpact;
var
  mParams: TJSONObject;
  mResponse: TJSONValue;
begin
  mParams := PositionParams(AFileName, ALine, ACharacter);
  mParams.AddPair('depth', TJSONNumber.Create(ADepth));
  // Mehrere Referenzsuchen über das ganze Projekt; der Server begrenzt die Zeit selbst und meldet es.
  mResponse := FClient.Request('dpcc/impact', mParams, FTimeoutMs * 30);
  try
    Result := ImpactFromJson(mResponse);
  finally
    mResponse.Free;
  end;
end;

function TLspSession.DataFlow(const ARequest: TDpccDataFlowRequest): TDpccDataFlowResult;
var
  mResponse: TJSONValue;
begin
  // Projektweit über die Referenzsuche; dafür so viel Zeit wie für die Hierarchien.
  mResponse := FClient.Request(TDpccDataFlowJson.cMethod, TDpccDataFlowJson.Params(ARequest), FTimeoutMs * 10);
  try
    Result := TDpccDataFlowJson.Parse(mResponse);
  finally
    mResponse.Free;
  end;
end;

function TLspSession.IndexingText: string;
begin
  Result := FProgress.IndexingText;
end;

function TLspSession.Indexing(out APercent: Integer): Boolean;
begin
  Result := FProgress.Active(APercent);
end;

procedure TLspSession.SetOnProgress(const AProc: TProc);
begin
  FProgress.SetOnChanged(AProc);
end;

function TLspSession.ExecuteCommand(const ACommand: string; ATimeoutMs: Cardinal): TJSONValue;
begin
  Result := ExecuteCommand(ACommand, TJSONArray.Create, ATimeoutMs);
end;

function TLspSession.ExecuteCommand(const ACommand: string; AArguments: TJSONArray; ATimeoutMs: Cardinal): TJSONValue;
begin
  try
    Result := FClient.Request('workspace/executeCommand',
      TJSONObject.Create.AddPair('command', ACommand).AddPair('arguments', AArguments), ATimeoutMs);
  except
    Result := nil;
  end;
end;

end.
