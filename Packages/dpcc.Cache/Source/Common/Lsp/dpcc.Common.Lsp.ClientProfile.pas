unit dpcc.Common.Lsp.ClientProfile;

// Client-Profil und Fähigkeiten des Clients aus initialize (E1.1, Konzept „dpcc Sprachserver in fremden Editoren“).
// Statt zweier Weichen nach dem Clientnamen (Dialekt und Host) gibt es drei Profile:
// - RadStudio: clientInfo.name "RAD Studio", der eingefrorene Dialekt der IDE (Shell.LspServer.RadStudio.Dialect);
// - DpccPlugin: clientInfo.name "dpcc", das IDE-Plugin (eingebauter Server oder dpcc.LspServer.exe als Kindprozess);
// - Generic: jeder andere Client (VS Code, Neovim, Helix …).
// RadStudio und DpccPlugin bekommen alles wie vor E1: Fortschritt, die eigenen Meldungen (dpcc/noTarget,
// dpcc/ideMembersWanted, experimental.dpcc), RequestCancelled (-32800) beim Zeitlimit und ContentModified (-32801)
// bei geändertem Dokument. Generic bekommt nur, was er meldet; was er nicht ausdrücklich meldet, gilt als nicht
// unterstützt:
// - Fortschritt (window/workDoneProgress/create, $/progress) nur mit capabilities.window.workDoneProgress = true
//   (E1.3), sonst geht er ins Protokoll;
// - eigene Meldungen und experimental.dpcc nur mit dem Opt-in initializationOptions.dpccExtensions = true (E1.4);
// - positionEncoding "utf-16" ausdrücklich in den Capabilities (E1.2); capabilities.general.positionEncodings wird
//   gelesen, UTF-8 nie angeboten (der Kern zählt in UTF-16-Codeeinheiten wie der Delphi-string);
// - beim Zeitlimit eine leere Antwort statt -32800 (E1.5): completion {"isIncomplete": true, "items": []},
//   completionItem/resolve der Eintrag unverändert, sonst null;
// - ContentModified nur für Methoden aus capabilities.general.staleRequestSupport.retryOnContentModified, sonst
//   dieselbe leere Antwort (E1.6);
// - Rückfragen per window/showMessageRequest (mehrere Projektdateien, E3.1) nur mit capabilities.window.showMessage;
//   das Plugin und RAD Studio fragt dpcc nie;
// - Einstellungen per workspace/configuration (E3.5) nur mit capabilities.workspace.configuration = true, die
//   Anmeldung von workspace/didChangeConfiguration nur mit deren dynamicRegistration = true;
// - CompletionItemKind und SymbolKind nur aus dem valueSet des Clients (ohne valueSet 1 bis 18), tags der Completion
//   nur mit completionItem.tagSupport (sonst deprecated mit deprecatedSupport), Hover als Markdown nur mit
//   "markdown" in hover.contentFormat (sonst Klartext), der Zusatz "dpcc" im Hover nur mit dem Opt-in.
// Gehalten wird das Ergebnis im Lebenszyklus (TLspLifecycle.ClientCaps, nach initialize); Host, Komposition und
// Common-Teile fragen dort. Der Dialekt bestimmt das Profil beim Mitlesen von initialize mit derselben Funktion.
// Keine Telemetrie: Die Fähigkeiten stehen nur im eigenen Protokoll.

interface

uses
  System.JSON;

type
{$SCOPEDENUMS ON}
  /// <summary>Art des Clients. Generic ist die Vorgabe (Default), auch vor initialize.</summary>
  TClientProfile = (Generic, DpccPlugin, RadStudio);
{$SCOPEDENUMS OFF}

  /// <summary>Profil und Fähigkeiten des Clients aus den Parametern von initialize. Default(TClientCaps): Generic
  /// ohne jede Fähigkeit.</summary>
  TClientCaps = record
  public const
    /// <summary>clientInfo.name der RAD-Studio-IDE (DelphiLSP-Client).</summary>
    cRadStudioName = 'RAD Studio';
    /// <summary>clientInfo.name des IDE-Plugins.</summary>
    cPluginName = 'dpcc';
    /// <summary>Die einzige Kodierung der Positionen (LSP 3.17: Pflicht für jeden Client).</summary>
    cUtf16 = 'utf-16';
    /// <summary>Opt-in für fremde Clients: initializationOptions.dpccExtensions = true.</summary>
    cExtensionsOption = 'dpccExtensions';
    cCompletionMethod = 'textDocument/completion';
    cResolveMethod = 'completionItem/resolve';
  public
    Profile: TClientProfile;
    /// <summary>clientInfo.name, wie gemeldet ('' ohne).</summary>
    ClientName: string;
    /// <summary>capabilities.window.workDoneProgress = true.</summary>
    WorkDoneProgress: Boolean;
    /// <summary>capabilities.general.positionEncodings in der Reihenfolge des Clients; nil ohne Angabe.</summary>
    PositionEncodings: TArray<string>;
    /// <summary>capabilities.general.staleRequestSupport.retryOnContentModified; nil ohne Angabe.</summary>
    RetryOnContentModified: TArray<string>;
    /// <summary>initializationOptions.dpccExtensions = true.</summary>
    ExtensionsOptIn: Boolean;
    /// <summary>capabilities.textDocument.documentSymbol.hierarchicalDocumentSymbolSupport = true (E2.2): Der Client
    /// versteht DocumentSymbol[] mit children; sonst bekommt er SymbolInformation[].</summary>
    HierarchicalSymbols: Boolean;
    /// <summary>capabilities.textDocument.signatureHelp.signatureInformation.parameterInformation.labelOffsetSupport
    /// = true (E2.3): Parameter als Bereich [Anfang, Ende] im Label der Signatur; sonst als Text.</summary>
    SignatureLabelOffsets: Boolean;
    /// <summary>"markdown" steht in capabilities.textDocument.signatureHelp.signatureInformation.documentationFormat
    /// (E2.3); sonst bekommt der Client die Doku der Parameterhilfe als Klartext.</summary>
    SignatureMarkdown: Boolean;
    /// <summary>capabilities.textDocument.completion.completionItem.labelDetailsSupport = true (E2.4): Der Client
    /// zeigt labelDetails (Zusatz hinter dem Namen, Beschreibung rechts) in jeder Zeile der Liste.</summary>
    CompletionLabelDetails: Boolean;
    /// <summary>capabilities.textDocument.completion.completionItem.insertReplaceSupport = true (E2.4): Der Client
    /// versteht textEdit als InsertReplaceEdit mit den Bereichen insert und replace.</summary>
    CompletionInsertReplace: Boolean;
    /// <summary>capabilities.window.showMessage ist ein Objekt (E3.1): Der Client beantwortet
    /// window/showMessageRequest mit einer der angebotenen Antworten.</summary>
    ShowMessageRequest: Boolean;
    /// <summary>capabilities.workspace.configuration = true (E3.5): Der Client beantwortet workspace/configuration.
    /// </summary>
    WorkspaceConfiguration: Boolean;
    /// <summary>capabilities.workspace.didChangeConfiguration.dynamicRegistration = true (E3.5): Der Server darf
    /// workspace/didChangeConfiguration per client/registerCapability anmelden.</summary>
    ConfigurationRegistration: Boolean;
    /// <summary>capabilities.textDocument.completion.completionItemKind.valueSet (F2); nil ohne Angabe, dann gelten
    /// nur die Arten 1 bis 18 (Text bis Reference).</summary>
    CompletionKinds: TArray<Integer>;
    /// <summary>capabilities.textDocument.completion.completionItem.tagSupport ist ein Objekt (F3).</summary>
    CompletionTagSupport: Boolean;
    /// <summary>tagSupport.valueSet; nil ohne Angabe.</summary>
    CompletionTags: TArray<Integer>;
    /// <summary>capabilities.textDocument.completion.completionItem.deprecatedSupport = true (F3).</summary>
    CompletionDeprecated: Boolean;
    /// <summary>"markdown" steht in capabilities.textDocument.hover.contentFormat (F4); sonst bekommt ein fremder
    /// Client den Hover als Klartext.</summary>
    HoverMarkdown: Boolean;
    /// <summary>capabilities.textDocument.documentSymbol.symbolKind.valueSet (F5); nil ohne Angabe, dann gelten nur
    /// die Arten 1 bis 18 (File bis Array).</summary>
    SymbolKinds: TArray<Integer>;
    /// <summary>Profil zum Clientnamen (ohne Leerraum am Rand, Groß-/Kleinschreibung egal).</summary>
    class function ProfileOf(const AClientName: string): TClientProfile; static;
    /// <summary>Profil und Fähigkeiten aus den Parametern von initialize; AParams nil: Default.</summary>
    class function FromInitialize(const AParams: TJSONObject): TClientCaps; static;
    /// <summary>Nur das Profil, ohne gemeldete Fähigkeiten (etwa für die Capabilities ohne initialize).</summary>
    class function ForProfile(AProfile: TClientProfile): TClientCaps; static;
    class function ProfileName(AProfile: TClientProfile): string; static;
    /// <summary>RadStudio oder DpccPlugin: alles wie vor E1.</summary>
    function Legacy: Boolean;
    /// <summary>window/workDoneProgress/create und $/progress senden (E1.3).</summary>
    function ProgressAllowed: Boolean;
    /// <summary>dpcc/noTarget, dpcc/ideMembersWanted und experimental.dpcc (E1.4).</summary>
    function OwnMessagesAllowed: Boolean;
    /// <summary>Rückfragen an den Benutzer per window/showMessageRequest (E3.1): nur Generic mit ShowMessageRequest.
    /// </summary>
    function QuestionsAllowed: Boolean;
    /// <summary>Einstellungen per workspace/configuration holen (E3.5): nur Generic mit WorkspaceConfiguration.
    /// </summary>
    function SettingsPullAllowed: Boolean;
    /// <summary>positionEncoding ausdrücklich in den Capabilities (E1.2): nur Generic; Plugin und RAD Studio
    /// bekommen die Capabilities wie bisher.</summary>
    function ReportsPositionEncoding: Boolean;
    /// <summary>Kodierung der Positionen: immer utf-16.</summary>
    function PositionEncoding: string;
    /// <summary>Der Client nennt keine Liste oder utf-16 darin.</summary>
    function OffersUtf16: Boolean;
    /// <summary>AMethod steht in retryOnContentModified.</summary>
    function RetriesOnContentModified(const AMethod: string): Boolean;
    /// <summary>Leere Antwort statt des Fehlers ACode (TJsonRpcErrorCode.cRequestCancelled nach dem Zeitlimit,
    /// cContentModified) für AMethod; nil: der Fehler bleibt (RadStudio, DpccPlugin, ContentModified mit Wunsch nach
    /// Wiederholung, resolve ohne Parameter). Der Aufrufer übernimmt das Ergebnis.</summary>
    function EmptyAnswer(const AMethod: string; ACode: Integer; const AParams: TJSONValue): TJSONValue;
    /// <summary>CompletionItemKind für AKind, die der Client kennt (F2): AKind selbst, wenn sie in seinem valueSet
    /// steht (ohne valueSet: 1 bis 18), sonst die nächstverwandte Art (Folder→File, EnumMember→Enum,
    /// Constant→Value, Struct→Class, Event→Property, Operator→Function, TypeParameter→Class), zuletzt Text.
    /// Plugin und RAD Studio: immer AKind.</summary>
    function CompletionKindFor(AKind: Integer): Integer;
    /// <summary>SymbolKind für AKind, die der Client kennt (F5), wie CompletionKindFor (Object→Class, Key→Field,
    /// Null→Constant, EnumMember→Enum, Struct→Class, Event→Property, Operator→Function, TypeParameter→Class),
    /// zuletzt Variable. Plugin und RAD Studio: immer AKind.</summary>
    function SymbolKindFor(AKind: Integer): Integer;
    /// <summary>Kurzbeschreibung für das Protokoll (ohne Clientnamen).</summary>
    function Describe: string;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract;

const
  cSignatureInformation = 'capabilities.textDocument.signatureHelp.signatureInformation';
  cCompletionItem = 'capabilities.textDocument.completion.completionItem';
  /// <summary>Höchste Art von CompletionItemKind und SymbolKind, die ein Client ohne valueSet kennt (LSP 3.17).
  /// </summary>
  cLegacyKindCount = 18;
  /// <summary>Ersatz für die CompletionItemKind 19 bis 25 (Folder, EnumMember, Constant, Struct, Event, Operator,
  /// TypeParameter): File, Enum, Value (ein Wert, den man nicht zuweist; Variable versprächse das), Class,
  /// Property (Ereignisse sind in Delphi Eigenschaften), Function (class operator), Class (ein Typ).</summary>
  cCompletionKindFallbacks: array[0..6] of Integer = (17, 13, 12, 7, 10, 3, 7);
  /// <summary>Ersatz für die SymbolKind 19 bis 26 (Object, Key, Null, EnumMember, Struct, Event, Operator,
  /// TypeParameter): Class, Field, Constant, Enum, Class, Property, Function, Class.</summary>
  cSymbolKindFallbacks: array[0..7] of Integer = (5, 8, 14, 10, 5, 7, 12, 5);
  cCompletionKindText = 1;
  cSymbolKindVariable = 13;

/// <summary>Wert unter APath, wenn er true ist (nur ein JSON-Wahrheitswert zählt).</summary>
function IsTrue(const AParams: TJSONObject; const APath: string): Boolean;
var
  mValue: TJSONValue;
begin
  mValue := AParams.FindValue(APath);
  Result := (mValue is TJSONBool) and TJSONBool(mValue).AsBoolean;
end;

/// <summary>Zeichenketten der Liste unter APath; nil ohne Liste.</summary>
function StringsAt(const AParams: TJSONObject; const APath: string): TArray<string>;
var
  mValue, mItem: TJSONValue;
begin
  Result := nil;
  mValue := AParams.FindValue(APath);
  if not (mValue is TJSONArray) then
  begin
    Exit;
  end;
  for mItem in TJSONArray(mValue) do
  begin
    if mItem is TJSONString then
    begin
      Result := Result + [mItem.Value];
    end;
  end;
end;

/// <summary>Ganze Zahlen der Liste unter APath; nil ohne Liste.</summary>
function IntegersAt(const AParams: TJSONObject; const APath: string): TArray<Integer>;
var
  mValue, mItem: TJSONValue;
begin
  Result := nil;
  mValue := AParams.FindValue(APath);
  if not (mValue is TJSONArray) then
  begin
    Exit;
  end;
  for mItem in TJSONArray(mValue) do
  begin
    if mItem is TJSONNumber then
    begin
      Result := Result + [TJSONNumber(mItem).AsInt];
    end;
  end;
end;

/// <summary>AKind steht in ASet; ohne Liste gelten 1 bis 18.</summary>
function KindAllowed(AKind: Integer; const ASet: TArray<Integer>): Boolean;
var
  mValue: Integer;
begin
  if ASet = nil then
  begin
    Exit((AKind >= 1) and (AKind <= cLegacyKindCount));
  end;
  for mValue in ASet do
  begin
    if mValue = AKind then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>AKind, wenn erlaubt; sonst der Ersatz aus AFallbacks (ab Art 19), sonst ALast. Ist auch der nicht
/// erlaubt, bleibt AKind: Mit valueSet sichert der Client zu, unbekannte Arten selbst zu ersetzen.</summary>
function AllowedKind(AKind: Integer; const ASet: TArray<Integer>; const AFallbacks: array of Integer;
  ALast: Integer): Integer;
var
  mIndex: Integer;
begin
  if KindAllowed(AKind, ASet) then
  begin
    Exit(AKind);
  end;
  mIndex := AKind - cLegacyKindCount - 1;
  if (mIndex >= 0) and (mIndex <= High(AFallbacks)) and KindAllowed(AFallbacks[mIndex], ASet) then
  begin
    Exit(AFallbacks[mIndex]);
  end;
  if KindAllowed(ALast, ASet) then
  begin
    Exit(ALast);
  end;
  Result := AKind;
end;

function Joined(const AItems: TArray<string>): string;
begin
  Result := '-';
  if AItems <> nil then
  begin
    Result := string.Join(',', AItems);
  end;
end;

{ TClientCaps }

class function TClientCaps.ProfileOf(const AClientName: string): TClientProfile;
begin
  if SameText(Trim(AClientName), cRadStudioName) then
  begin
    Result := TClientProfile.RadStudio;
  end
  else if SameText(Trim(AClientName), cPluginName) then
  begin
    Result := TClientProfile.DpccPlugin;
  end
  else
  begin
    Result := TClientProfile.Generic;
  end;
end;

class function TClientCaps.FromInitialize(const AParams: TJSONObject): TClientCaps;
var
  mValue: TJSONValue;
begin
  Result := Default(TClientCaps);
  if AParams = nil then
  begin
    Exit;
  end;
  mValue := AParams.FindValue('clientInfo.name');
  if mValue is TJSONString then
  begin
    Result.ClientName := mValue.Value;
  end;
  Result.Profile := ProfileOf(Result.ClientName);
  Result.WorkDoneProgress := IsTrue(AParams, 'capabilities.window.workDoneProgress');
  Result.PositionEncodings := StringsAt(AParams, 'capabilities.general.positionEncodings');
  Result.RetryOnContentModified := StringsAt(AParams,
    'capabilities.general.staleRequestSupport.retryOnContentModified');
  Result.ExtensionsOptIn := IsTrue(AParams, 'initializationOptions.' + cExtensionsOption);
  Result.HierarchicalSymbols := IsTrue(AParams,
    'capabilities.textDocument.documentSymbol.hierarchicalDocumentSymbolSupport');
  Result.SignatureLabelOffsets := IsTrue(AParams, cSignatureInformation + '.parameterInformation.labelOffsetSupport');
  Result.SignatureMarkdown := MatchStr('markdown', StringsAt(AParams, cSignatureInformation + '.documentationFormat'));
  Result.CompletionLabelDetails := IsTrue(AParams, cCompletionItem + '.labelDetailsSupport');
  Result.CompletionInsertReplace := IsTrue(AParams, cCompletionItem + '.insertReplaceSupport');
  Result.ShowMessageRequest := AParams.FindValue('capabilities.window.showMessage') is TJSONObject;
  Result.WorkspaceConfiguration := IsTrue(AParams, 'capabilities.workspace.configuration');
  Result.ConfigurationRegistration := IsTrue(AParams,
    'capabilities.workspace.didChangeConfiguration.dynamicRegistration');
  Result.CompletionKinds := IntegersAt(AParams, 'capabilities.textDocument.completion.completionItemKind.valueSet');
  Result.CompletionTagSupport := AParams.FindValue(cCompletionItem + '.tagSupport') is TJSONObject;
  Result.CompletionTags := IntegersAt(AParams, cCompletionItem + '.tagSupport.valueSet');
  Result.CompletionDeprecated := IsTrue(AParams, cCompletionItem + '.deprecatedSupport');
  Result.HoverMarkdown := MatchStr('markdown', StringsAt(AParams, 'capabilities.textDocument.hover.contentFormat'));
  Result.SymbolKinds := IntegersAt(AParams, 'capabilities.textDocument.documentSymbol.symbolKind.valueSet');
end;

class function TClientCaps.ForProfile(AProfile: TClientProfile): TClientCaps;
begin
  Result := Default(TClientCaps);
  Result.Profile := AProfile;
end;

class function TClientCaps.ProfileName(AProfile: TClientProfile): string;
begin
  case AProfile of
    TClientProfile.RadStudio:
      Result := 'RadStudio';
    TClientProfile.DpccPlugin:
      Result := 'DpccPlugin';
  else
    Result := 'Generic';
  end;
end;

function TClientCaps.Legacy: Boolean;
begin
  Result := Profile in [TClientProfile.RadStudio, TClientProfile.DpccPlugin];
end;

function TClientCaps.ProgressAllowed: Boolean;
begin
  // Das Plugin meldet window.workDoneProgress nicht, zeigt den Fortschritt aber im Statusfeld (#591); RAD Studio
  // bekommt ihn wie bisher (der Dialekt verwirft ihn).
  Result := Legacy or WorkDoneProgress;
end;

function TClientCaps.OwnMessagesAllowed: Boolean;
begin
  Result := Legacy or ExtensionsOptIn;
end;

function TClientCaps.QuestionsAllowed: Boolean;
begin
  // Das Plugin wählt das Projekt über dpcc/projectContext, RAD Studio über seinen eingefrorenen Dialekt.
  Result := (Profile = TClientProfile.Generic) and ShowMessageRequest;
end;

function TClientCaps.SettingsPullAllowed: Boolean;
begin
  // Das Plugin schreibt settings.json, RAD Studio schickt didChangeConfiguration mit Inhalt (eingefroren).
  Result := (Profile = TClientProfile.Generic) and WorkspaceConfiguration;
end;

function TClientCaps.ReportsPositionEncoding: Boolean;
begin
  Result := Profile = TClientProfile.Generic;
end;

function TClientCaps.PositionEncoding: string;
begin
  // Auch wenn der Client utf-16 nicht nennt: Es ist die Pflichtkodierung, UTF-8 brächte nur Umrechnungsrisiken.
  Result := cUtf16;
end;

function TClientCaps.OffersUtf16: Boolean;
begin
  Result := (PositionEncodings = nil) or MatchText(cUtf16, PositionEncodings);
end;

function TClientCaps.RetriesOnContentModified(const AMethod: string): Boolean;
begin
  Result := MatchStr(AMethod, RetryOnContentModified);
end;

function TClientCaps.EmptyAnswer(const AMethod: string; ACode: Integer; const AParams: TJSONValue): TJSONValue;
begin
  Result := nil;
  // RAD Studio (eingefroren) und das Plugin behalten die Fehler: Das Plugin wertet sie als Zeitlimit und meldet
  // dann nichts, eine leere Antwort zeigte es als „kein Ziel“ bzw. leere Liste.
  if Profile <> TClientProfile.Generic then
  begin
    Exit;
  end;
  if ACode = TJsonRpcErrorCode.cContentModified then
  begin
    if RetriesOnContentModified(AMethod) then
    begin
      Exit;
    end;
  end
  else if ACode <> TJsonRpcErrorCode.cRequestCancelled then
  begin
    Exit;
  end;
  if AMethod = cCompletionMethod then
  begin
    // isIncomplete: Der Client fragt beim nächsten Zeichen neu.
    Result := TJSONObject.Create.AddPair('isIncomplete', TJSONBool.Create(True)).AddPair('items', TJSONArray.Create);
  end
  else if AMethod = cResolveMethod then
  begin
    // null wäre kein CompletionItem: der Eintrag, wie ihn der Client schickte.
    if AParams is TJSONObject then
    begin
      Result := TJSONValue(AParams.Clone);
    end;
  end
  else
  begin
    Result := TJSONNull.Create;
  end;
end;

function TClientCaps.CompletionKindFor(AKind: Integer): Integer;
begin
  if Legacy then
  begin
    Exit(AKind);
  end;
  Result := AllowedKind(AKind, CompletionKinds, cCompletionKindFallbacks, cCompletionKindText);
end;

function TClientCaps.SymbolKindFor(AKind: Integer): Integer;
begin
  if Legacy then
  begin
    Exit(AKind);
  end;
  Result := AllowedKind(AKind, SymbolKinds, cSymbolKindFallbacks, cSymbolKindVariable);
end;

function TClientCaps.Describe: string;
begin
  Result := Format('%s (workDoneProgress %s, showMessage %s, configuration %s, positionEncodings %s, ' +
    'retryOnContentModified %s, %s %s)', [ProfileName(Profile), BoolToStr(WorkDoneProgress, True),
    BoolToStr(ShowMessageRequest, True), BoolToStr(WorkspaceConfiguration, True), Joined(PositionEncodings),
    Joined(RetryOnContentModified), cExtensionsOption, BoolToStr(ExtensionsOptIn, True)]);
end;

end.
