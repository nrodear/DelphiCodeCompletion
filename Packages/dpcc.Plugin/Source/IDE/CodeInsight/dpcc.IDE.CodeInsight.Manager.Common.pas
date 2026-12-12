unit dpcc.IDE.CodeInsight.Manager.Common;

// Gemeinsame Bausteine des Code Insight-Managers (dpcc.IDE.CodeInsight.Manager) und seiner Stufe Gehe zu Definition
// (dpcc.IDE.CodeInsight.Manager.Gotos): Name und Kennung des Managers, die Code-Insight-Liste der IDE (L4), die
// Weitergabe von Fehlern an die Sicherung (#493) und Zeilen im Ablaufprotokoll (LOG1). Eigenständig, weil beide Units
// sie brauchen und Hilfsroutinen im Implementierungsteil der einen Unit für die andere nicht sichtbar sind. Ohne
// Zustand; bis zur Aufteilung unverändert im Implementierungsteil des Managers.

interface

uses
  System.SysUtils,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Flow;

const
  // Unterscheidet sich vom gleichnamigen benutzerdefinierten LSP-Eintrag.
  cManagerName = 'dpcc';
  cManagerId = 'dpcc.CodeInsight';
  // Anzeige in den Code-Insight-Optionen der IDE; GetName bleibt cManagerName.
  cManagerDisplayName = 'Code Completion - dpcc';
  cDefinitionMethod = 'textDocument/definition';

/// <summary>Ist die Liste der Code-Insight-Ansicht der IDE gerade sichtbar (L4)? Sucht in den Fenstern des
/// Hauptthreads nach cIdeListClass.</summary>
function IdeCompletionListOpen: Boolean;

/// <summary>Kommt ein durchgereichtes Strg+Leertaste in AFileName bei einem anderen Anbieter an (L4)? Nein, wenn
/// dpcc für die Datei der gewählte Code Insight-Anbieter ist: Dann ruft die IDE mit der Taste wieder dpcc auf.
/// </summary>
function IdeListReachable(const AFileName: string): Boolean;

/// <summary>Fehler eines Einstiegspunkts an die Sicherung (#493); ein beendeter Server oder sein
/// Zeitlimit (ELspClientError) ist erwartbar und zählt nicht.</summary>
procedure ReportFailure(AFeature: TDpccFeature; AE: Exception);

/// <summary>Fehler einer Anfrage im Hintergrund als Teil der Antwort: Der Thread lässt keine Exception hinaus.
/// </summary>
procedure FailAnswer(AE: Exception; var AAnswer: TDpccAnswer);

/// <summary>Zeile AText des Sprungs AFlow im Ablaufprotokoll (LOG1); nichts bei AFlow = 0.</summary>
procedure FlowStep(AFlow: Integer; const AText: string);

/// <summary>Zeile AText der Aktion AFlow im Bereich AArea (Ablaufprotokoll, LOG1); nichts bei AFlow = 0.</summary>
procedure AreaStep(AArea: TDpccFlowArea; AFlow: Integer; const AText: string);

implementation

uses
  ToolsAPI,
  Winapi.Windows,
  dpcc.Core.Lsp.Client;

const
  /// <summary>Fensterklasse der Liste in der Code-Insight-Ansicht der IDE (Name aus coreide370.bpl; L4). In der IDE
  /// nicht geprüft: Fehlt sie, gilt die Liste der IDE als geschlossen, wie bis L3.</summary>
  cIdeListClass = 'TCodeCompleteListView';

/// <summary>Ist AWindow sichtbar und von der Klasse cIdeListClass?</summary>
function IsIdeListWindow(AWindow: HWND): Boolean;
var
  mClass: array[0..63] of Char;
begin
  Result := IsWindowVisible(AWindow) and (GetClassName(AWindow, mClass, Length(mClass)) > 0) and
    SameText(string(PChar(@mClass[0])), cIdeListClass);
end;

function FindIdeListChild(AWindow: HWND; AParam: LPARAM): BOOL; stdcall;
begin
  if IsIdeListWindow(AWindow) then
  begin
    PBoolean(AParam)^ := True;
    Exit(False);
  end;
  Result := True;
end;

function FindIdeListWindow(AWindow: HWND; AParam: LPARAM): BOOL; stdcall;
begin
  if not IsWindowVisible(AWindow) then
  begin
    Exit(True);
  end;
  if IsIdeListWindow(AWindow) then
  begin
    PBoolean(AParam)^ := True;
  end
  else
  begin
    EnumChildWindows(AWindow, @FindIdeListChild, AParam);
  end;
  Result := not PBoolean(AParam)^;
end;

function IdeCompletionListOpen: Boolean;
begin
  Result := False;
  EnumThreadWindows(GetCurrentThreadId, @FindIdeListWindow, LPARAM(@Result));
end;

function IdeListReachable(const AFileName: string): Boolean;
var
  mServices: IOTACodeInsightServices;
begin
  Result := True;
  if Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    Result := not mServices.HandlesFile(AFileName, cManagerId);
  end;
end;

procedure ReportFailure(AFeature: TDpccFeature; AE: Exception);
begin
  if not (AE is ELspClientError) then
  begin
    TDpccGuard.Report(AFeature, AE);
  end;
end;

procedure FailAnswer(AE: Exception; var AAnswer: TDpccAnswer);
begin
  AAnswer.Found := False;
  AAnswer.ErrorText := AE.ClassName + ': ' + AE.Message;
  if AE is ELspMethodNotFound then
  begin
    AAnswer.Error := TDpccAnswerError.MethodNotFound;
  end
  else if AE is ELspClientError then
  begin
    AAnswer.Error := TDpccAnswerError.ClientError;
  end
  else
  begin
    AAnswer.Error := TDpccAnswerError.Other;
  end;
end;

procedure FlowStep(AFlow: Integer; const AText: string);
begin
  if AFlow > 0 then
  begin
    TDpccFlow.Step(AFlow, TDpccFlowArea.Jump, AText);
  end;
end;

procedure AreaStep(AArea: TDpccFlowArea; AFlow: Integer; const AText: string);
begin
  if AFlow > 0 then
  begin
    TDpccFlow.Step(AFlow, AArea, AText);
  end;
end;

end.
