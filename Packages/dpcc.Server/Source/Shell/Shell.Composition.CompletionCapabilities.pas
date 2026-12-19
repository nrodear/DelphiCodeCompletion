unit Shell.Composition.CompletionCapabilities;

// Capabilities der Wurzel der Completion (Schritt 2): Sie folgen aus dem, was am Verteiler hängt. Gemeldet werden nur
// Synchronisation, Ordner des Arbeitsbereichs, Vervollständigung samt resolve, Hover, Parameterhilfe und die
// Sprungziele (definition, declaration, typeDefinition; Auftrag NAV); dazu unter experimental.dpcc die Eigenmethoden
// (dpcc/…), die der Server versteht. Kein executeCommand, keine Diagnosen,
// keine Code-Aktionen. Die Capabilities der alten Wurzel stehen weiter in Shell.Composition.Capabilities.
// Client-Profil (E1.2, E1.4): Fremde Clients (Generic) bekommen positionEncoding "utf-16" ausdrücklich und
// experimental.dpcc nur mit dem Opt-in initializationOptions.dpccExtensions; das Plugin (DpccPlugin) und RAD Studio
// bekommen die Capabilities wie bisher.
// Wissensdienst (Stufe 1): dpcc/declaringUnits ist für das Plugin gedacht und steht nie in den Capabilities fremder
// Clients (auch nicht mit Opt-in); aufrufen können sie es trotzdem.

interface

uses
  System.JSON,
  dpcc.Common.Lsp.ClientProfile;

type
  /// <summary>Baut die Capabilities für initialize aus den angemeldeten Anfragen.</summary>
  TShellCompletionCapabilities = class
  public
    /// <summary>Neue Capabilities; der Aufrufer gibt sie frei. ARequests: die Anfragen am Verteiler
    /// (TJsonRpcDispatcher.Methods); ANotifications: die angemeldeten Eigen-Benachrichtigungen (dpcc/…).</summary>
    class function Build(const ARequests, ANotifications: TArray<string>): TJSONObject; overload; static;
    /// <summary>Wie oben für den Client ACaps (Profil und Opt-in aus initialize); ohne ACaps gelten die
    /// Capabilities des Plugins.</summary>
    class function Build(const ARequests, ANotifications: TArray<string>; const ACaps: TClientCaps): TJSONObject;
      overload; static;
    /// <summary>Vervollständigung ohne das Auslösezeichen "/" der Schnellbefehle (#293), die hier fehlen. Fremde
    /// Clients (Profil Generic, E2.4) bekommen zusätzlich "'": Ihr Editor fragt in Zeichenketten sonst nicht von
    /// selbst, und dort stehen Feld- und Parameternamen.</summary>
    class function CompletionCapability(const ACaps: TClientCaps): TJSONObject; static;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Lsp.TextDocumentSync,
  dpcc.Common.Lsp.Completion,
  dpcc.Common.Lsp.Hover,
  dpcc.Common.Lsp.SignatureHelp,
  dpcc.Common.Lsp.Definition,
  dpcc.Common.Lsp.WorkspaceFolders,
  dpcc.Common.Lsp.DeclaringUnits;

/// <summary>Liste der Methoden mit dem Präfix "dpcc/" als JSON.</summary>
function DpccMethods(const AMethods: TArray<string>; const AHidden: string = ''): TJSONArray;
var
  mMethod: string;
begin
  Result := TJSONArray.Create;
  for mMethod in AMethods do
  begin
    if StartsText('dpcc/', mMethod) and not SameText(mMethod, AHidden) then
    begin
      Result.Add(mMethod);
    end;
  end;
end;

class function TShellCompletionCapabilities.CompletionCapability(const ACaps: TClientCaps): TJSONObject;
var
  mTriggers: TJSONArray;
  mKept: TJSONArray;
  mTrigger: TJSONValue;
begin
  Result := TLspCompletion.Capability;
  if not Result.TryGetValue<TJSONArray>('triggerCharacters', mTriggers) then
  begin
    Exit;
  end;
  mKept := TJSONArray.Create;
  for mTrigger in mTriggers do
  begin
    if mTrigger.Value <> '/' then
    begin
      mKept.Add(mTrigger.Value);
    end;
  end;
  if not ACaps.Legacy then
  begin
    mKept.Add('''');
  end;
  Result.RemovePair('triggerCharacters').Free;
  Result.AddPair('triggerCharacters', mKept);
end;

class function TShellCompletionCapabilities.Build(const ARequests, ANotifications: TArray<string>): TJSONObject;
begin
  Result := Build(ARequests, ANotifications, TClientCaps.ForProfile(TClientProfile.DpccPlugin));
end;

class function TShellCompletionCapabilities.Build(const ARequests, ANotifications: TArray<string>;
  const ACaps: TClientCaps): TJSONObject;
var
  mExperimental: TJSONObject;
  mHidden: string;
begin
  Result := TJSONObject.Create;
  // LSP 3.17: Ohne Angabe gilt utf-16; ausdrücklich schützt es Clients, die mehrere Kodierungen anbieten.
  if ACaps.ReportsPositionEncoding then
  begin
    Result.AddPair('positionEncoding', ACaps.PositionEncoding);
  end;
  Result.AddPair('textDocumentSync', TLspTextDocumentSync.Capability);
  if MatchText(TLspCompletion.cMethod, ARequests) then
  begin
    Result.AddPair('completionProvider', CompletionCapability(ACaps));
  end;
  if MatchText(TLspHover.cMethod, ARequests) then
  begin
    Result.AddPair('hoverProvider', TJSONBool.Create(True));
  end;
  if MatchText(TLspSignatureHelp.cMethod, ARequests) then
  begin
    Result.AddPair('signatureHelpProvider', TLspSignatureHelp.Capability);
  end;
  // Sprungziele (NAV): Ohne definitionProvider fragt die IDE-Seite (Strg+Klick) gar nicht erst.
  if MatchText(TLspDefinition.cDefinitionMethod, ARequests) then
  begin
    Result.AddPair('definitionProvider', TJSONBool.Create(True));
  end;
  if MatchText(TLspDefinition.cDeclarationMethod, ARequests) then
  begin
    Result.AddPair('declarationProvider', TJSONBool.Create(True));
  end;
  if MatchText(TLspDefinition.cTypeDefinitionMethod, ARequests) then
  begin
    Result.AddPair('typeDefinitionProvider', TJSONBool.Create(True));
  end;
  Result.AddPair('workspace', TLspWorkspaceFolders.Capability);
  // Eigenmethoden für das IDE-Plugin (und fremde Clients mit Opt-in, E1.4).
  if not ACaps.OwnMessagesAllowed then
  begin
    Exit;
  end;
  mExperimental := TJSONObject.Create;
  mHidden := '';
  if ACaps.Profile = TClientProfile.Generic then
  begin
    mHidden := TLspDeclaringUnits.cMethod;
  end;
  mExperimental.AddPair('requests', DpccMethods(ARequests, mHidden));
  mExperimental.AddPair('notifications', DpccMethods(ANotifications));
  Result.AddPair('experimental', TJSONObject.Create(TJSONPair.Create('dpcc', mExperimental)));
end;

end.
