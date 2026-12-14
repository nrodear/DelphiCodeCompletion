unit Shell.Composition.ProjectQuestion;

// Internals-Rolle Shell: Wahl unter mehreren Projektdateien eines Arbeitsbereichsordners für fremde Clients (E3.1,
// Profil Generic; Abnahme M2 „mehrere .dproj führen nicht zu stillem Raten“). Davor gelten die Einstellung
// "projectFile" des Editors und "project" aus dpcc.json (Shell.Workspace.Loader); erst wenn beide fehlen, kommt es
// hierher.
// - Gemerkte Antwort: Die Wahl steht je Ordner in TProjectSelection (projektauswahl.json im Cache-Ordner, über
//   Neustarts); gilt sie, wird nicht gefragt.
// - Rückfrage: window/showMessageRequest mit den Dateinamen als Antworten, einmal je Ordner und Sitzung, nur wenn der
//   Client window.showMessage meldet (TClientCaps.QuestionsAllowed). Der Server wartet nicht: Der Arbeitsbereich lädt
//   sofort die erste Projektdatei (alphabetisch). Wählt der Benutzer, merkt sich dpcc die Wahl; ist es eine andere,
//   laden die Arbeitsbereiche des Ordners neu. Ohne Wahl (null, Fehler) bleibt es bei der ersten.
// - Ohne Rückfrage schreibt der Loader die Wahl als Warnung ins Protokoll; Warnungen gehen als window/logMessage an
//   fremde Clients (E4.2).
// Das Plugin (Projekt über dpcc/projectContext) und RAD Studio (eingefrorener Dialekt) bekommen nichts davon: Active
// ist für sie False, und es bleibt bei der ersten Projektdatei mit Info-Zeile wie bisher.
// E3.3: Dasselbe Objekt meldet fremden Clients (IShellClientNotices), dass keine Delphi-Installation gefunden wurde:
// window/showMessage (Warnung, eine Benachrichtigung ohne Antwort) genau einmal je Sitzung, auch bei mehreren Ordnern
// und jedem Neuladen, erst nach initialize. Plugin und RAD Studio bekommen sie nie (der Dialekt verwürfe sie ohnehin).
// Fehler-Fix nach E3 (gemessen in VS Code am 14.12.2026):
// - Meldet der Client workspace.configuration, wartet die Rückfrage (und die Warnung ohne window.showMessage), bis die
//   erste Pull-Runde seines Ordners endet (Shell.Composition.SettingsPull): Nennt die Antwort "projectFile", wählt
//   die Suchkette damit (Decided), und die Rückfrage entfällt; sonst kommt sie danach (Resume), auch nach einer
//   Fehlerantwort. Geladen wird weiter sofort die erste Datei. Antwortet der Client nicht, kommt sie mit dem ersten
//   Dokumentereignis nach cPullWaitMs: Der Server hat keinen Zeitgeber in der Nachrichtenschleife, und gebraucht wird
//   das Projekt erst, wenn der Benutzer in einer Datei arbeitet.
// - Der Stand je Ordner (zuletzt gewählte Datei, festlegende Einstellung) bestimmt, was die Zeilen zur Antwort nennen.
//   Legt inzwischen "projectFile" oder "project" das Projekt fest, schaltet eine späte Antwort nicht um (die Suchkette
//   stellt beide vor die gemerkte Wahl); gemerkt wird sie trotzdem.

interface

uses
  System.SysUtils,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.Logging.Contract,
  dpcc.Common.Lsp.ClientProfile,
  dpcc.Common.Lsp.ClientRequests,
  dpcc.Common.Projects.Selection,
  Shell.Workspace.Setup;

type
  /// <summary>Was die Rückfrage von der Komposition braucht; die Funktionen fragen erst beim Aufruf.</summary>
  TShellProjectQuestionServices = record
    Logger: ILogger;
    /// <summary>Profil und Fähigkeiten des Clients; gelten ab initialize.</summary>
    ClientCaps: TFunc<TClientCaps>;
    /// <summary>Anfragen an den Client; nil liefern = keine Rückfrage.</summary>
    Requests: TFunc<TLspClientRequests>;
    /// <summary>Gemerkte Wahl (#46); nil liefern = nichts merken.</summary>
    Selection: TFunc<TProjectSelection>;
    /// <summary>Lädt die Arbeitsbereiche des Ordners ohne feste Projektdatei neu; in der Nachrichtenschleife.</summary>
    ReloadFolder: TProc<string>;
    /// <summary>E3.3: Benachrichtigung an den Client (Methode, Parameter; übernimmt die Parameter); nil = keine.
    /// </summary>
    Notify: TProc<string, TJSONObject>;
    /// <summary>E3.3: initialize ist angekommen (vorher ist das Profil unbekannt); nil gilt als ja.</summary>
    Initialized: TFunc<Boolean>;
    /// <summary>Fehler-Fix nach E3: Steht für den Ordner die erste Antwort auf workspace/configuration aus? nil = nie.
    /// </summary>
    PullPending: TFunc<string, Boolean>;
  end;

  /// <summary>Wahl unter mehreren Projektdateien eines Ordners (Profil Generic). Threadsicher; Ask und die Antwort
  /// laufen in der Nachrichtenschleife.</summary>
  TShellProjectQuestion = class(TInterfacedObject, IShellProjectChoice, IShellClientNotices)
  public const
    cMethod = 'window/showMessageRequest';
    /// <summary>E3.3: Meldung ohne Antwort.</summary>
    cNoticeMethod = 'window/showMessage';
    /// <summary>MessageType Info.</summary>
    cInfoType = 3;
    /// <summary>MessageType Warning.</summary>
    cWarningType = 2;
    /// <summary>Fehler-Fix nach E3: so lange wartet eine Rückfrage höchstens auf die erste Antwort auf
    /// workspace/configuration; danach kommt sie mit dem nächsten Dokumentereignis.</summary>
    cPullWaitMs = 10000;
  private type
    /// <summary>Fehler-Fix nach E3: Stand eines Ordners.</summary>
    TFolderState = record
      Folder: string;
      /// <summary>Zuletzt von der Suchkette gewählte Datei; '' unbekannt.</summary>
      Project: string;
      /// <summary>Einstellung, die sie festlegt ("projectFile", "project" in dpcc.json); '' ohne.</summary>
      Setting: string;
      /// <summary>Projektdateien der zurückgestellten Rückfrage.</summary>
      Candidates: TArray<string>;
      /// <summary>Seit wann die Rückfrage zurückgestellt ist (Ticks); 0 = nicht zurückgestellt.</summary>
      DeferredSince: UInt64;
    end;
  private
    FLock: TObject;
    /// <summary>E3.3: 1, sobald die Meldung „keine Delphi-Installation“ in dieser Sitzung gesendet ist.</summary>
    FNoInstallationSent: Integer;
    FServices: TShellProjectQuestionServices;
    /// <summary>Gefragte Ordner (groß geschrieben, ohne Trenner am Ende).</summary>
    FAsked: TDictionary<string, Boolean>;
    /// <summary>Fehler-Fix nach E3: Stand je Ordner (Schlüssel wie FAsked).</summary>
    FStates: TDictionary<string, TFolderState>;
    function Services: TShellProjectQuestionServices;
    /// <summary>Stand zu AKey, sonst ein neuer für AFolder; unter FLock.</summary>
    function StateOf(const AKey, AFolder: string): TFolderState;
    function PullPending(const AServices: TShellProjectQuestionServices; const AFolder: string): Boolean;
    /// <summary>window/showMessageRequest einmal je Ordner und Sitzung, wenn der Client es kann; True, wenn gefragt
    /// ist (jetzt oder früher).</summary>
    function SendQuestion(const AFolder: string; const ACandidates: TArray<string>; const AChosen: string): Boolean;
    procedure Answered(const AFolder, AChosen: string; const ACandidates: TArray<string>; const AResult: TJSONValue;
      const AError: string);
  public
    constructor Create(const AServices: TShellProjectQuestionServices);
    destructor Destroy; override;
    /// <summary>Ende des Servers: danach weder Rückfrage noch Merken noch Neuladen.</summary>
    procedure Detach;
    { IShellProjectChoice }
    function Active: Boolean;
    function Remembered(const AFolder: string; const ACandidates: TArray<string>): string;
    function Ask(const AFolder: string; const ACandidates: TArray<string>; const AChosen: string): Boolean;
    procedure Decided(const AFolder, AProjectFile, ASetting: string);
    /// <summary>Fehler-Fix nach E3: holt zurückgestellte Rückfragen nach, deren erste Pull-Runde vorbei oder deren
    /// Frist (cPullWaitMs) abgelaufen ist; ohne window.showMessage die Warnung. Nach jeder Pull-Runde und bei jedem
    /// Dokumentereignis.</summary>
    procedure Resume;
    /// <summary>Fehler-Fix nach E3: Ordner sind entfernt; ihr Stand (auch der darunter) entfällt.</summary>
    procedure FoldersRemoved(const AFolders: TArray<string>);
    { IShellClientNotices }
    function NoInstallation: Boolean;
    /// <summary>E3.3: Parameter von window/showMessage zur fehlenden Installation: Warnung, was fehlt und welche
    /// Einstellung hilft. Der Aufrufer übernimmt das Objekt.</summary>
    class function NoInstallationParams: TJSONObject; static;
    /// <summary>Schlüssel des Ordners in der gemerkten Wahl: ohne Trenner am Ende.</summary>
    class function FolderKey(const AFolder: string): string; static;
    /// <summary>Parameter von window/showMessageRequest: Info, Text mit Ordner, Anzahl und geladener Datei, je
    /// Projektdatei eine Antwort mit dem Dateinamen. Der Aufrufer übernimmt das Objekt.</summary>
    class function QuestionParams(const AFolder: string; const ACandidates: TArray<string>;
      const AChosen: string): TJSONObject; static;
    /// <summary>Projektdatei zur Antwort (MessageActionItem, title = Dateiname, Groß-/Kleinschreibung egal); '' bei
    /// null oder unbekanntem Titel.</summary>
    class function AnswerOf(const AResult: TJSONValue; const ACandidates: TArray<string>): string; static;
  end;

implementation

uses
  System.Classes,
  System.SyncObjs,
  dpcc.Common.Configuration.Contract,
  dpcc.Common.Localization.Texts,
  dpcc.Text.LogMarks;

{$SCOPEDENUMS ON}

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TProjectQuestionText = (WhichProject, NoInstallationFound);

const
  cTexts: array[TProjectQuestionText] of TDpccText = (
    (De: 'dpcc: Im Ordner %s liegen %d Projektdateien, geladen ist %s. Welches Projekt soll dpcc für diesen Ordner ' +
      'verwenden? Die Wahl wird gemerkt; fest einstellen lässt sie sich mit "projectFile".';
     En: 'dpcc: The folder %s contains %d project files, %s is loaded. Which project should dpcc use for this ' +
      'folder? The choice is remembered; the "projectFile" setting fixes it.'),
    (De: 'dpcc: keine Delphi-Installation gefunden. Ohne sie fehlen RTL und VCL (etwa TStringList), vervollständigt ' +
      'wird nur, was im Projekt steht; die Einstellung "rtlSourcePath" mit dem Ordner source einer ' +
      'Delphi-Installation (auch einer Kopie) ergänzt sie.';
     En: 'dpcc: no Delphi installation found. Without it RTL and VCL (e.g. TStringList) are missing and only what ' +
      'the project contains is completed; the "rtlSourcePath" setting with the source folder of a Delphi ' +
      'installation (a copy will do) adds them.'));

{$SCOPEDENUMS OFF}

{ TShellProjectQuestion }

constructor TShellProjectQuestion.Create(const AServices: TShellProjectQuestionServices);
begin
  inherited Create;
  FLock := TObject.Create;
  FServices := AServices;
  FAsked := TDictionary<string, Boolean>.Create;
  FStates := TDictionary<string, TFolderState>.Create;
end;

destructor TShellProjectQuestion.Destroy;
begin
  FStates.Free;
  FAsked.Free;
  FLock.Free;
  inherited;
end;

procedure TShellProjectQuestion.Detach;
begin
  TMonitor.Enter(FLock);
  try
    FServices := Default(TShellProjectQuestionServices);
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TShellProjectQuestion.Services: TShellProjectQuestionServices;
begin
  TMonitor.Enter(FLock);
  try
    Result := FServices;
  finally
    TMonitor.Exit(FLock);
  end;
end;

class function TShellProjectQuestion.FolderKey(const AFolder: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(AFolder);
end;

function TShellProjectQuestion.Active: Boolean;
var
  mServices: TShellProjectQuestionServices;
begin
  mServices := Services;
  Result := Assigned(mServices.ClientCaps) and (mServices.ClientCaps().Profile = TClientProfile.Generic);
end;

function TShellProjectQuestion.Remembered(const AFolder: string; const ACandidates: TArray<string>): string;
var
  mServices: TShellProjectQuestionServices;
  mSelection: TProjectSelection;
  mStored, mCandidate: string;
begin
  Result := '';
  mServices := Services;
  if not Assigned(mServices.Selection) then
  begin
    Exit;
  end;
  mSelection := mServices.Selection();
  if mSelection = nil then
  begin
    Exit;
  end;
  mStored := mSelection.Project(FolderKey(AFolder));
  if mStored = '' then
  begin
    Exit;
  end;
  // Nur eine Datei, die es noch gibt: sonst gilt die gemerkte Wahl nicht mehr.
  for mCandidate in ACandidates do
  begin
    if SameText(mCandidate, mStored) then
    begin
      Exit(mCandidate);
    end;
  end;
end;

function TShellProjectQuestion.StateOf(const AKey, AFolder: string): TFolderState;
begin
  if not FStates.TryGetValue(AKey, Result) then
  begin
    Result := Default(TFolderState);
    Result.Folder := AFolder;
  end;
end;

function TShellProjectQuestion.PullPending(const AServices: TShellProjectQuestionServices;
  const AFolder: string): Boolean;
begin
  Result := Assigned(AServices.PullPending) and AServices.PullPending(AFolder);
end;

function TShellProjectQuestion.Ask(const AFolder: string; const ACandidates: TArray<string>;
  const AChosen: string): Boolean;
var
  mServices: TShellProjectQuestionServices;
  mKey: string;
  mState: TFolderState;
  mPending, mDefer, mFirst: Boolean;
  mNow: UInt64;
begin
  mServices := Services;
  mKey := AnsiUpperCase(FolderKey(AFolder));
  // Fehler-Fix nach E3: Steht die erste Antwort auf workspace/configuration aus, wartet die Rückfrage (höchstens
  // cPullWaitMs); die Antwort kann "projectFile" nennen.
  mPending := PullPending(mServices, AFolder);
  mNow := TThread.GetTickCount64;
  TMonitor.Enter(FLock);
  try
    mState := StateOf(mKey, AFolder);
    mState.Project := AChosen;
    mState.Setting := '';
    mDefer := mPending and not FAsked.ContainsKey(mKey) and
      ((mState.DeferredSince = 0) or (mNow - mState.DeferredSince < cPullWaitMs));
    mFirst := mDefer and (mState.DeferredSince = 0);
    if mDefer then
    begin
      mState.Candidates := ACandidates;
      if mFirst then
      begin
        mState.DeferredSince := mNow;
      end;
    end
    else
    begin
      mState.Candidates := nil;
      mState.DeferredSince := 0;
    end;
    FStates.AddOrSetValue(mKey, mState);
  finally
    TMonitor.Exit(FLock);
  end;
  if mDefer then
  begin
    if mFirst and (mServices.Logger <> nil) then
    begin
      mServices.Logger.Info(Format('Rückfrage zu %s zurückgestellt, bis der Client auf workspace/configuration ' +
        'antwortet (ohne Antwort mit dem ersten Dokumentereignis nach %d s); vorerst %s',
        [TLogMarks.Path(FolderKey(AFolder)), cPullWaitMs div 1000, TLogMarks.Path(ExtractFileName(AChosen))]));
    end;
    Exit(True);
  end;
  Result := SendQuestion(AFolder, ACandidates, AChosen);
end;

function TShellProjectQuestion.SendQuestion(const AFolder: string; const ACandidates: TArray<string>;
  const AChosen: string): Boolean;
var
  mServices: TShellProjectQuestionServices;
  mRequests: TLspClientRequests;
  mKey: string;
  mKeep: IInterface;
begin
  Result := False;
  mServices := Services;
  if not Assigned(mServices.ClientCaps) or not mServices.ClientCaps().QuestionsAllowed or
    not Assigned(mServices.Requests) then
  begin
    Exit;
  end;
  mRequests := mServices.Requests();
  if mRequests = nil then
  begin
    Exit;
  end;
  mKey := AnsiUpperCase(FolderKey(AFolder));
  TMonitor.Enter(FLock);
  try
    // Einmal je Ordner und Sitzung; die Rückfrage gilt auch, solange sie noch offen ist.
    if FAsked.ContainsKey(mKey) then
    begin
      Exit(True);
    end;
    FAsked.Add(mKey, True);
  finally
    TMonitor.Exit(FLock);
  end;
  // Die Antwort kann nach dem Abbau der Komposition kommen: Der Rückruf hält das Objekt selbst.
  mKeep := Self;
  Result := mRequests.Send(cMethod, QuestionParams(AFolder, ACandidates, AChosen),
    procedure(const AResult: TJSONValue; const AError: string)
    begin
      if mKeep <> nil then
      begin
        Answered(AFolder, AChosen, ACandidates, AResult, AError);
      end;
    end) <> '';
  if Result then
  begin
    mServices.Logger.Info(Format('Rückfrage an den Client: welche der %d Projektdateien in %s',
      [Length(ACandidates), TLogMarks.Path(FolderKey(AFolder))]));
  end
  else
  begin
    TMonitor.Enter(FLock);
    try
      FAsked.Remove(mKey);
    finally
      TMonitor.Exit(FLock);
    end;
  end;
end;

procedure TShellProjectQuestion.Answered(const AFolder, AChosen: string; const ACandidates: TArray<string>;
  const AResult: TJSONValue; const AError: string);
var
  mServices: TShellProjectQuestionServices;
  mAnswer, mHolds: string;
  mSelection: TProjectSelection;
  mState: TFolderState;
begin
  mServices := Services;
  // Nach Detach: Der Server endet, nichts mehr anfassen.
  if mServices.Logger = nil then
  begin
    Exit;
  end;
  // Fehler-Fix nach E3: Seit der Rückfrage kann die Suchkette anders gewählt haben ("projectFile" kam später).
  TMonitor.Enter(FLock);
  try
    mState := StateOf(AnsiUpperCase(FolderKey(AFolder)), AFolder);
  finally
    TMonitor.Exit(FLock);
  end;
  if mState.Project = '' then
  begin
    mState.Project := AChosen;
    mState.Setting := '';
  end;
  if mState.Setting <> '' then
  begin
    mHolds := Format('es gilt %s aus %s', [TLogMarks.Path(ExtractFileName(mState.Project)), mState.Setting]);
  end
  else
  begin
    mHolds := Format('es bleibt %s', [TLogMarks.Path(ExtractFileName(mState.Project))]);
  end;
  if AError <> '' then
  begin
    mServices.Logger.Info(Format('Rückfrage zu %s ohne Antwort (%s); %s', [TLogMarks.Path(FolderKey(AFolder)),
      TLogMarks.Text(AError), mHolds]));
    Exit;
  end;
  mAnswer := AnswerOf(AResult, ACandidates);
  if mAnswer = '' then
  begin
    mServices.Logger.Info(Format('Rückfrage zu %s ohne Wahl; %s', [TLogMarks.Path(FolderKey(AFolder)), mHolds]));
    Exit;
  end;
  mSelection := nil;
  if Assigned(mServices.Selection) then
  begin
    mSelection := mServices.Selection();
  end;
  if mSelection <> nil then
  begin
    mSelection.SetProject(FolderKey(AFolder), mAnswer);
  end;
  if mState.Setting <> '' then
  begin
    // Die Suchkette stellt die Einstellung vor die gemerkte Wahl: Neu laden änderte nichts.
    mServices.Logger.Info(Format('Projekt für %s gewählt: %s (Antwort des Clients, gemerkt); es gilt weiter %s ' +
      'aus %s, das vor der gemerkten Wahl steht', [TLogMarks.Path(FolderKey(AFolder)),
      TLogMarks.Path(ExtractFileName(mAnswer)), TLogMarks.Path(ExtractFileName(mState.Project)), mState.Setting]));
    Exit;
  end;
  mServices.Logger.Info(Format('Projekt für %s gewählt: %s (Antwort des Clients, gemerkt)',
    [TLogMarks.Path(FolderKey(AFolder)), TLogMarks.Path(ExtractFileName(mAnswer))]));
  if not SameText(mAnswer, mState.Project) and Assigned(mServices.ReloadFolder) then
  begin
    mServices.ReloadFolder(AFolder);
  end;
end;

procedure TShellProjectQuestion.Decided(const AFolder, AProjectFile, ASetting: string);
var
  mServices: TShellProjectQuestionServices;
  mKey: string;
  mState: TFolderState;
  mWasDeferred: Boolean;
begin
  mServices := Services;
  mKey := AnsiUpperCase(FolderKey(AFolder));
  TMonitor.Enter(FLock);
  try
    mState := StateOf(mKey, AFolder);
    mWasDeferred := mState.DeferredSince <> 0;
    mState.Project := AProjectFile;
    mState.Setting := ASetting;
    mState.Candidates := nil;
    mState.DeferredSince := 0;
    FStates.AddOrSetValue(mKey, mState);
  finally
    TMonitor.Exit(FLock);
  end;
  if not mWasDeferred or (mServices.Logger = nil) then
  begin
    Exit;
  end;
  if ASetting <> '' then
  begin
    mServices.Logger.Info(Format('Rückfrage zu %s entfällt; es gilt %s aus %s', [TLogMarks.Path(FolderKey(AFolder)),
      TLogMarks.Path(ExtractFileName(AProjectFile)), ASetting]));
  end
  else
  begin
    mServices.Logger.Info(Format('Rückfrage zu %s entfällt; es gilt %s', [TLogMarks.Path(FolderKey(AFolder)),
      TLogMarks.Path(ExtractFileName(AProjectFile))]));
  end;
end;

procedure TShellProjectQuestion.Resume;
var
  mServices: TShellProjectQuestionServices;
  mWaiting: TArray<TFolderState>;
  mPair: TPair<string, TFolderState>;
  mState, mCurrent: TFolderState;
  mKey: string;
  mOverdue, mGo: Boolean;
begin
  mServices := Services;
  // Nach Detach: nichts mehr.
  if mServices.Logger = nil then
  begin
    Exit;
  end;
  mWaiting := nil;
  TMonitor.Enter(FLock);
  try
    for mPair in FStates do
    begin
      if mPair.Value.DeferredSince <> 0 then
      begin
        mWaiting := mWaiting + [mPair.Value];
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  for mState in mWaiting do
  begin
    mOverdue := TThread.GetTickCount64 - mState.DeferredSince >= cPullWaitMs;
    if not mOverdue and PullPending(mServices, mState.Folder) then
    begin
      Continue;
    end;
    mKey := AnsiUpperCase(FolderKey(mState.Folder));
    TMonitor.Enter(FLock);
    try
      // Inzwischen entschieden (Decided) oder schon nachgeholt: nichts mehr zu tun.
      mGo := FStates.TryGetValue(mKey, mCurrent) and (mCurrent.DeferredSince <> 0) and
        (mCurrent.DeferredSince = mState.DeferredSince);
      if mGo then
      begin
        mCurrent.Candidates := nil;
        mCurrent.DeferredSince := 0;
        FStates[mKey] := mCurrent;
      end;
    finally
      TMonitor.Exit(FLock);
    end;
    if not mGo then
    begin
      Continue;
    end;
    if mOverdue then
    begin
      mServices.Logger.Info(Format('workspace/configuration seit %d s ohne erste Antwort; Rückfrage zu %s jetzt',
        [cPullWaitMs div 1000, TLogMarks.Path(FolderKey(mState.Folder))]));
    end
    else
    begin
      mServices.Logger.Info(Format('Erste Antwort auf workspace/configuration legt für %s kein Projekt fest; ' +
        'Rückfrage jetzt', [TLogMarks.Path(FolderKey(mState.Folder))]));
    end;
    if not SendQuestion(mState.Folder, mState.Candidates, mCurrent.Project) then
    begin
      mServices.Logger.Warning(Format(cSeveralProjectsWarning, [Length(mState.Candidates),
        TLogMarks.Path(mState.Folder), TLogMarks.Path(ExtractFileName(mCurrent.Project)), cConfigurationFileName]));
    end;
  end;
end;

procedure TShellProjectQuestion.FoldersRemoved(const AFolders: TArray<string>);
var
  mFolder, mPrefix, mKey: string;
begin
  TMonitor.Enter(FLock);
  try
    for mFolder in AFolders do
    begin
      mPrefix := AnsiUpperCase(FolderKey(mFolder)) + PathDelim;
      for mKey in FStates.Keys.ToArray do
      begin
        if Copy(mKey + PathDelim, 1, Length(mPrefix)) = mPrefix then
        begin
          FStates.Remove(mKey);
        end;
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TShellProjectQuestion.NoInstallation: Boolean;
var
  mServices: TShellProjectQuestionServices;
begin
  Result := False;
  mServices := Services;
  // Nach Detach, vor initialize oder für Plugin und RAD Studio: nichts.
  if not Assigned(mServices.Notify) or not Assigned(mServices.ClientCaps) or
    (Assigned(mServices.Initialized) and not mServices.Initialized()) or
    (mServices.ClientCaps().Profile <> TClientProfile.Generic) then
  begin
    Exit;
  end;
  // Einmal je Sitzung, auch bei mehreren Ordnern und jedem Neuladen (Abnahme M2).
  if TInterlocked.Exchange(FNoInstallationSent, 1) <> 0 then
  begin
    Exit;
  end;
  mServices.Notify(cNoticeMethod, NoInstallationParams);
  if mServices.Logger <> nil then
  begin
    mServices.Logger.Info('Meldung an den Client: keine Delphi-Installation gefunden');
  end;
  Result := True;
end;

class function TShellProjectQuestion.NoInstallationParams: TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('type', TJSONNumber.Create(cWarningType));
  Result.AddPair('message', cTexts[TProjectQuestionText.NoInstallationFound].Text);
end;

class function TShellProjectQuestion.QuestionParams(const AFolder: string; const ACandidates: TArray<string>;
  const AChosen: string): TJSONObject;
var
  mActions: TJSONArray;
  mCandidate: string;
begin
  mActions := TJSONArray.Create;
  for mCandidate in ACandidates do
  begin
    mActions.AddElement(TJSONObject.Create.AddPair('title', ExtractFileName(mCandidate)));
  end;
  Result := TJSONObject.Create;
  Result.AddPair('type', TJSONNumber.Create(cInfoType));
  Result.AddPair('message', cTexts[TProjectQuestionText.WhichProject].Fmt([FolderKey(AFolder), Length(ACandidates),
    ExtractFileName(AChosen)]));
  Result.AddPair('actions', mActions);
end;

class function TShellProjectQuestion.AnswerOf(const AResult: TJSONValue; const ACandidates: TArray<string>): string;
var
  mTitle, mCandidate: string;
begin
  Result := '';
  if not (AResult is TJSONObject) or not TJSONObject(AResult).TryGetValue<string>('title', mTitle) then
  begin
    Exit;
  end;
  for mCandidate in ACandidates do
  begin
    if SameText(ExtractFileName(mCandidate), mTitle) then
    begin
      Exit(mCandidate);
    end;
  end;
end;

initialization
  TDpccTextTables.Add('Shell.Composition.ProjectQuestion', cTexts);

end.
